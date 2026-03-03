<#
.SYNOPSIS
    Inspecte l'arbre UI d'une application via FlaUI (UIA3).
    Fonctionne avec WPF, WinForms, Win32, UWP.

.PARAMETER ProcessName
    Nom du process (ex: 'notepad', 'MyWpfApp'). Mutuellement exclusif avec -ProcessId.

.PARAMETER ProcessId
    PID du process. Mutuellement exclusif avec -ProcessName.

.PARAMETER OutputPath
    Chemin du fichier texte de sortie (defaut : .\<ProcessName>-UITree.txt)

.PARAMETER Depth
    Profondeur maximale de l'arbre (0 = illimite). Defaut : 0

.EXAMPLE
    .\Inspect-UI.ps1 -ProcessName notepad
    .\Inspect-UI.ps1 -ProcessId 1234
    .\Inspect-UI.ps1 -ProcessName MyWpfApp -Depth 5
#>
[CmdletBinding(DefaultParameterSetName = 'ByName')]
param (
    [Parameter(ParameterSetName = 'ByName', Mandatory = $true)]
    [string] $ProcessName,

    [Parameter(ParameterSetName = 'ById', Mandatory = $true)]
    [int]    $ProcessId,

    [string] $OutputPath = '',
    [int]    $Depth      = 0
)

Set-StrictMode -Off
$ErrorActionPreference = 'Stop'
$InformationPreference = 'Continue'

. "$PSScriptRoot\common.ps1"

$deps = @{
    'Interop.UIAutomationClient' = '10.19041.0'
    'FlaUI.Core'                 = '4.0.0'
    'FlaUI.UIA3'                 = '4.0.0'
}
Add-NuGetDependencies -NugetPackages $deps

$uia = New-Object FlaUI.UIA3.UIA3Automation
$cf  = $uia.ConditionFactory

# ── Résoudre le PID ───────────────────────────────────────────────────────────
if ($PSCmdlet.ParameterSetName -eq 'ByName') {
    $procs = Get-Process -Name $ProcessName -ErrorAction SilentlyContinue
    if (-not $procs) { throw "Aucun process nomme '$ProcessName' trouve." }

    # Prefers process with a visible window
    $target = $procs | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
    if (-not $target) { $target = $procs | Select-Object -First 1 }

    $ProcessId   = $target.Id
    $ProcessName = $target.Name
    Write-Host "Process : $ProcessName (PID $ProcessId)" -ForegroundColor DarkCyan
} else {
    $target = Get-Process -Id $ProcessId -ErrorAction SilentlyContinue
    if (-not $target) { throw "Aucun process avec le PID $ProcessId." }
    $ProcessName = $target.Name
    Write-Host "Process : $ProcessName (PID $ProcessId)" -ForegroundColor DarkCyan
}

# ── Trouver la fenetre principale ─────────────────────────────────────────────
$desktop = $uia.GetDesktop()

# WPF / Win32 / WinForms : la fenetre appartient directement au process
$mw = $desktop.FindFirstChild($cf.ByProcessId($ProcessId))

# UWP : hebergee dans ApplicationFrameHost - chercher parmi tous les enfants du desktop
if (-not $mw) {
    Write-Host "  Fenetre directe introuvable, tentative via tous les enfants du desktop..." -ForegroundColor Yellow
    foreach ($win in $desktop.FindAllChildren()) {
        try {
            $winPid = $win.Properties.ProcessId.Value
            if ($winPid -eq $ProcessId) { $mw = $win; break }
        } catch {}
    }
}

if (-not $mw) { throw "Aucune fenetre trouvee pour le process $ProcessName (PID $ProcessId)." }

Write-Host "Fenetre : '$($mw.Name)' [ControlType=$($mw.ControlType)]`n" -ForegroundColor Cyan

# ── Arbre UI ──────────────────────────────────────────────────────────────────
$outputLines = [System.Collections.Generic.List[string]]::new()
$outputLines.Add("Process   : $ProcessName (PID $ProcessId)")
$outputLines.Add("Fenetre   : $($mw.Name)")
$outputLines.Add("Generated : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
$outputLines.Add("")

$nodeCount = 0

function Show-UITree {
    param($element, [int] $currentDepth = 0)

    $script:nodeCount++

    $indent = '  ' * $currentDepth
    $name   = if ($element.Name)         { $element.Name }         else { '(empty)' }
    $id     = if ($element.AutomationId) { $element.AutomationId } else { '(none)'  }
    $type   = $element.ControlType
    $class  = try { $element.Properties.ClassName.Value } catch { '' }
    $enabled = $element.IsEnabled

    $line = "{0}[{1,-18}] Id='{2,-35}' Class='{3,-30}' Name='{4}'" -f `
            $indent, $type, $id, $class, $name

    $script:outputLines.Add($line)
    Write-Host $line

    if ($Depth -gt 0 -and $currentDepth -ge $Depth) { return }

    foreach ($child in $element.FindAllChildren()) {
        Show-UITree -element $child -currentDepth ($currentDepth + 1)
    }
}

Show-UITree -element $mw

$outputLines.Add("")
$outputLines.Add("Total : $nodeCount noeuds")

# ── Sauvegarde ────────────────────────────────────────────────────────────────
$outFile = if ($OutputPath) {
    $OutputPath
} else {
    $safeName = $ProcessName -replace '[^a-zA-Z0-9_]', '_'
    Join-Path $PSScriptRoot "${safeName}-UITree.txt"
}

$outputLines | Set-Content -Path $outFile -Encoding UTF8

Write-Host ""
Write-Host "Total : $nodeCount noeuds." -ForegroundColor DarkCyan
Write-Host "Resultat sauvegarde dans : $outFile" -ForegroundColor Green

$uia.Dispose()
