<#
.SYNOPSIS
    Enregistre les interactions UI et genere du code Pester / FlaUI PowerShell.

.DESCRIPTION
    - Clic gauche  => enregistre un .Click() sur l element detecte
    - Clic droit   => ajoute un Should -Be sur la valeur actuelle de l element
    - Frappe clavier sur un champ texte => enregistre un .Enter('...')
    - Echap        => arrete l enregistrement et genere le code

.PARAMETER ProcessName
    Filtre optionnel : seuls les elements appartenant a ce process sont enregistres.
    Si omis, tous les elements de tous les process sont enregistres.

.PARAMETER OutputPath
    Fichier .ps1 de sortie (defaut : .\Recording_<timestamp>.ps1)

.EXAMPLE
    .\Record-UI.ps1
    .\Record-UI.ps1 -ProcessName MyWpfApp
    .\Record-UI.ps1 -ProcessName notepad -OutputPath C:\tmp\test.ps1
#>
[CmdletBinding()]
param (
    [string] $ProcessName = '',
    [string] $OutputPath  = ''
)

Set-StrictMode -Off
$ErrorActionPreference = 'Stop'

# ── Assemblies ────────────────────────────────────────────────────────────────
Add-Type -AssemblyName UIAutomationClient  -ErrorAction SilentlyContinue
Add-Type -AssemblyName UIAutomationTypes   -ErrorAction SilentlyContinue
Add-Type -AssemblyName System.Windows.Forms

# ── P/Invoke : etat clavier/souris + position curseur ────────────────────────
Add-Type @'
using System;
using System.Runtime.InteropServices;
public static class Win32 {
    [DllImport("user32.dll")]
    public static extern short GetAsyncKeyState(int vKey);
    [DllImport("user32.dll")]
    public static extern bool GetCursorPos(out POINT pt);
    [StructLayout(LayoutKind.Sequential)]
    public struct POINT { public int X; public int Y; }
}
'@

# Virtual key codes
$VK_LBUTTON = 0x01
$VK_RBUTTON = 0x02
$VK_ESCAPE   = 0x1B
$VK_SHIFT    = 0x10
$VK_CAPITAL  = 0x14
$VK_BACK     = 0x08
$VK_RETURN   = 0x0D
$VK_SPACE    = 0x20
$VK_CONTROL  = 0x11

# Virtualkey => char mapping (alphanumerique + symboles courants)
$vkToChar = @{}
foreach ($c in [char[]]([char]'A'..[char]'Z')) { $vkToChar[[byte]$c] = $c }      # A-Z (0x41-0x5A)
foreach ($c in [char[]]([char]'0'..[char]'9')) { $vkToChar[[byte]$c] = $c }      # 0-9 (0x30-0x39)
$vkToChar[0xBE] = '.'; $vkToChar[0xBC] = ','; $vkToChar[0xBD] = '-'
$vkToChar[0xBA] = ':'; $vkToChar[0xBF] = '/'

# ── Helpers UIA ───────────────────────────────────────────────────────────────
function Get-ElementAtCursor {
    $pt = New-Object Win32+POINT
    [Win32]::GetCursorPos([ref]$pt) | Out-Null
    $point = New-Object System.Windows.Point($pt.X, $pt.Y)
    try {
        return [System.Windows.Automation.AutomationElement]::FromPoint($point)
    } catch { return $null }
}

function Get-ElementInfo {
    param($element)
    if (-not $element) { return $null }
    try {
        $id      = $element.GetCurrentPropertyValue([System.Windows.Automation.AutomationElement]::AutomationIdProperty)
        $name    = $element.GetCurrentPropertyValue([System.Windows.Automation.AutomationElement]::NameProperty)
        $value   = try { $element.GetCurrentPropertyValue([System.Windows.Automation.AutomationElement]::ValueProperty) } catch { '' }
        $typeObj = $element.GetCurrentPropertyValue([System.Windows.Automation.AutomationElement]::ControlTypeProperty)
        $type    = $typeObj.ProgrammaticName -replace 'ControlType\.',''
        $class   = $element.GetCurrentPropertyValue([System.Windows.Automation.AutomationElement]::ClassNameProperty)
        $pid_    = $element.GetCurrentPropertyValue([System.Windows.Automation.AutomationElement]::ProcessIdProperty)
        return [PSCustomObject]@{ Id=$id; Name=$name; Value=$value; Type=$type; Class=$class; Pid=$pid_ }
    } catch { return $null }
}

function Is-InputElement {
    param($info)
    return ($info.Type -in @('Edit','Document','Text')) -or
           ($info.Class -match 'TextBox|RichEdit|Edit|InputField')
}

# ── Filtrage par process ───────────────────────────────────────────────────────
$targetPids = @()
if ($ProcessName) {
    $procs = Get-Process -Name $ProcessName -ErrorAction SilentlyContinue
    if (-not $procs) { throw "Aucun process '$ProcessName' trouve." }
    $targetPids = $procs.Id
    Write-Host "Filtre actif : process '$ProcessName' (PIDs: $($targetPids -join ', '))" -ForegroundColor DarkCyan
}

# ── UI ────────────────────────────────────────────────────────────────────────
Write-Host ""
Write-Host "╔══════════════════════════════════════════════════════╗" -ForegroundColor Green
Write-Host "║            FlaUI UI Recorder - Pret                  ║" -ForegroundColor Green
Write-Host "╠══════════════════════════════════════════════════════╣" -ForegroundColor Green
Write-Host "║  Clic gauche  → enregistre un clic / saisie          ║" -ForegroundColor Yellow
Write-Host "║  Clic droit   → ajoute une assertion (Should -Be)    ║" -ForegroundColor Magenta
Write-Host "║  [Echap]      → arreter et generer le code           ║" -ForegroundColor Red
Write-Host "╚══════════════════════════════════════════════════════╝" -ForegroundColor Green
Write-Host ""

# ── Boucle d enregistrement ───────────────────────────────────────────────────
$actions      = [System.Collections.Generic.List[hashtable]]::new()
$lastLeft     = $false
$lastRight    = $false
$lastFocusId  = ''
$typedBuffer  = ''
$typedTarget  = $null
$prevKeys     = @{}
$recording    = $true

function Flush-TypedBuffer {
    if ($typedBuffer -and $typedTarget) {
        $actions.Add(@{
            Action  = 'Type'
            Info    = $typedTarget
            Text    = $typedBuffer
        })
        Write-Host "  [TYPE  ] [$($typedTarget.Type)] Id='$($typedTarget.Id)' => '$typedBuffer'" -ForegroundColor White
    }
    $script:typedBuffer = ''
    $script:typedTarget = $null
}

while ($recording) {
    # Echap => stop
    if ([Win32]::GetAsyncKeyState($VK_ESCAPE) -band 0x8000) {
        Flush-TypedBuffer
        $recording = $false
        break
    }

    # ── Lecture clics ──────────────────────────────────────────────────────────
    $leftDown  = ([Win32]::GetAsyncKeyState($VK_LBUTTON) -band 0x8000) -ne 0
    $rightDown = ([Win32]::GetAsyncKeyState($VK_RBUTTON) -band 0x8000) -ne 0

    # Clic gauche (front)
    if ($leftDown -and -not $lastLeft) {
        Start-Sleep -Milliseconds 80   # laisser l app traiter le clic
        $elem = Get-ElementAtCursor
        $info = Get-ElementInfo $elem

        if ($info -and ($targetPids.Count -eq 0 -or $info.Pid -in $targetPids)) {
            # Si on quittait un champ texte, flush le buffer
            if ($typedTarget -and $typedTarget.Id -ne $info.Id) { Flush-TypedBuffer }

            if (Is-InputElement $info) {
                # Champ texte : on commence a capter les touches
                $script:typedTarget = $info
                Write-Host "  [FOCUS ] [$($info.Type)] Id='$($info.Id)' Name='$($info.Name)'" -ForegroundColor DarkYellow
            } else {
                $actions.Add(@{ Action='Click'; Info=$info })
                Write-Host "  [CLICK ] [$($info.Type)] Id='$($info.Id)' Name='$($info.Name)'" -ForegroundColor Cyan
            }
        }
    }

    # Clic droit => assertion
    if ($rightDown -and -not $lastRight) {
        Start-Sleep -Milliseconds 80
        $elem = Get-ElementAtCursor
        $info = Get-ElementInfo $elem

        if ($info -and ($targetPids.Count -eq 0 -or $info.Pid -in $targetPids)) {
            Flush-TypedBuffer
            $actions.Add(@{ Action='Assert'; Info=$info })
            Write-Host "  [ASSERT] [$($info.Type)] Id='$($info.Id)' Name='$($info.Name)' Value='$($info.Value)'" -ForegroundColor Magenta
        }
    }

    $lastLeft  = $leftDown
    $lastRight = $rightDown

    # ── Capture clavier (si focus sur un champ texte) ─────────────────────────
    if ($typedTarget) {
        $shift   = ([Win32]::GetAsyncKeyState($VK_SHIFT)   -band 0x8000) -ne 0
        $caps    = ([Win32]::GetAsyncKeyState($VK_CAPITAL) -band 0x0001) -ne 0
        $ctrl    = ([Win32]::GetAsyncKeyState($VK_CONTROL) -band 0x8000) -ne 0

        # Backspace
        $bsDown = ([Win32]::GetAsyncKeyState($VK_BACK) -band 0x8000) -ne 0
        if ($bsDown -and -not $prevKeys[$VK_BACK]) {
            if ($typedBuffer.Length -gt 0) {
                $script:typedBuffer = $typedBuffer.Substring(0, $typedBuffer.Length - 1)
            }
        }
        $prevKeys[$VK_BACK] = $bsDown

        # Espace
        $spDown = ([Win32]::GetAsyncKeyState($VK_SPACE) -band 0x8000) -ne 0
        if ($spDown -and -not $prevKeys[$VK_SPACE]) { $script:typedBuffer += ' ' }
        $prevKeys[$VK_SPACE] = $spDown

        # Entree => flush
        $retDown = ([Win32]::GetAsyncKeyState($VK_RETURN) -band 0x8000) -ne 0
        if ($retDown -and -not $prevKeys[$VK_RETURN]) { Flush-TypedBuffer }
        $prevKeys[$VK_RETURN] = $retDown

        # Caracteres alphanumeriques
        if (-not $ctrl) {
            foreach ($vk in $vkToChar.Keys) {
                $down = ([Win32]::GetAsyncKeyState($vk) -band 0x8000) -ne 0
                if ($down -and -not $prevKeys[$vk]) {
                    $ch = $vkToChar[$vk]
                    $upper = $shift -xor $caps
                    $script:typedBuffer += if ($upper) { [char]::ToUpper($ch) } else { [char]::ToLower($ch) }
                }
                $prevKeys[$vk] = $down
            }
        }
    }

    Start-Sleep -Milliseconds 30
}

# ── Generation du code ────────────────────────────────────────────────────────
Write-Host ""
Write-Host "=== Generation du code ($($actions.Count) actions) ===" -ForegroundColor Green

$ts      = Get-Date -Format 'yyyyMMdd_HHmmss'
$outFile = if ($OutputPath) { $OutputPath } else { Join-Path $PSScriptRoot "Recording_${ts}.ps1" }

$sb = [System.Text.StringBuilder]::new()
$sb.AppendLine("# Recording generee par Record-UI.ps1 le $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')") | Out-Null
$sb.AppendLine("# Editez BeforeAll pour adapter le lancement de votre application.") | Out-Null
$sb.AppendLine("") | Out-Null

$sb.AppendLine("Describe 'Recorded Test' {") | Out-Null
$sb.AppendLine("") | Out-Null
$sb.AppendLine("    BeforeAll {") | Out-Null
$sb.AppendLine("        . `"`$PSScriptRoot\common.ps1`"") | Out-Null
$sb.AppendLine("        `$deps = @{") | Out-Null
$sb.AppendLine("            'Interop.UIAutomationClient' = '10.19041.0'") | Out-Null
$sb.AppendLine("            'FlaUI.Core'                 = '4.0.0'") | Out-Null
$sb.AppendLine("            'FlaUI.UIA3'                 = '4.0.0'") | Out-Null
$sb.AppendLine("        }") | Out-Null
$sb.AppendLine("        Add-NuGetDependencies -NugetPackages `$deps") | Out-Null
$sb.AppendLine("") | Out-Null
$sb.AppendLine("        `$uia = New-Object FlaUI.UIA3.UIA3Automation") | Out-Null
$sb.AppendLine("        `$cf  = `$uia.ConditionFactory") | Out-Null
$sb.AppendLine("        # TODO : remplacer par le lancement de votre application") | Out-Null
$sb.AppendLine("        # `$process = [Diagnostics.Process]::Start('MonApp.exe')") | Out-Null
$sb.AppendLine("        # `$mw = `$uia.GetDesktop().FindFirstDescendant(`$cf.ByProcessId(`$process.Id))") | Out-Null
$sb.AppendLine("    }") | Out-Null
$sb.AppendLine("") | Out-Null
$sb.AppendLine("    It 'Scenario enregistre' {") | Out-Null
$sb.AppendLine("") | Out-Null

foreach ($a in $actions) {
    $info = $a.Info
    $id   = $info.Id
    $name = $info.Name
    $type = $info.Type

    # Choisir la methode helper selon le type de controle
    $getter = switch -Regex ($type) {
        'Button'                          { "Get-AutomationButton `$mw -Id '$id'" }
        'Edit|Document'                   { "Get-AutomationTextBox `$mw -Id '$id'" }
        'Text'                            { "Get-AutomationTextBox `$mw -Id '$id'" }
        default                           { "Get-AutomationElement `$mw -ControlType '$type' -Id '$id'" }
    }

    switch ($a.Action) {
        'Click'  {
            $comment = "# [$type] Name='$name'"
            $sb.AppendLine("        $comment") | Out-Null
            $sb.AppendLine("        ($getter).Click()") | Out-Null
        }
        'Type'   {
            $text    = $a.Text -replace "'", "''"
            $comment = "# [$type] Name='$name'"
            $sb.AppendLine("        $comment") | Out-Null
            $sb.AppendLine("        ($getter).Enter('$text')") | Out-Null
        }
        'Assert' {
            $val     = ($info.Name -replace "'", "''")
            $comment = "# [ASSERTION] [$type] Name='$name'"
            $sb.AppendLine("        $comment") | Out-Null
            $sb.AppendLine("        ($getter).Name | Should -Be '$val'") | Out-Null
        }
    }
    $sb.AppendLine("") | Out-Null
}

$sb.AppendLine("    }") | Out-Null
$sb.AppendLine("") | Out-Null
$sb.AppendLine("    AfterAll { `$uia.Dispose() }") | Out-Null
$sb.AppendLine("}") | Out-Null

$sb.ToString() | Set-Content -Path $outFile -Encoding UTF8

Write-Host "Code genere dans : $outFile" -ForegroundColor Green
Write-Host ""
Write-Host "--- Apercu ---" -ForegroundColor DarkCyan
Get-Content $outFile | Write-Host
