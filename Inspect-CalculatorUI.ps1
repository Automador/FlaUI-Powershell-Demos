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

$desktop = $uia.GetDesktop()

# Cibler strictement la fenêtre du ApplicationFrameHost (PID 8100) qui héberge la Calculatrice UWP
$hostPid = (Get-Process ApplicationFrameHost -ErrorAction SilentlyContinue | Select-Object -First 1).Id
if (-not $hostPid) { throw "ApplicationFrameHost non trouve." }

Write-Host "ApplicationFrameHost PID: $hostPid"

# FindAllChildren filtré par ProcessId du host - retourne uniquement ses fenêtres directes
$mw = $desktop.FindFirstChild($cf.ByProcessId($hostPid))

if (-not $mw) { throw "Fenetre Calculator introuvable." }

Write-Host ""
Write-Host "=== UI Tree: '$($mw.Name)' [Type=$($mw.ControlType)] ===" -ForegroundColor Cyan
Write-Host ""

$outputLines = [System.Collections.Generic.List[string]]::new()
$outputLines.Add("=== UI Tree: '$($mw.Name)' [Type=$($mw.ControlType)] ===")
$outputLines.Add("")

function Show-UITree {
    param(
        $element,
        [int] $depth = 0
    )
    $indent  = '  ' * $depth
    $name    = if ($element.Name) { $element.Name } else { '(empty)' }
    $id      = if ($element.AutomationId) { $element.AutomationId } else { '(none)' }
    $type    = $element.ControlType
    $enabled = $element.IsEnabled

    $line = "{0}[{1,-20}] AutomationId='{2,-38}' Name='{3}'" -f $indent, $type, $id, $name
    $outputLines.Add($line)
    Write-Host $line

    foreach ($child in $element.FindAllChildren()) {
        Show-UITree -element $child -depth ($depth + 1)
    }
}

Show-UITree -element $mw

$outFile = Join-Path $PSScriptRoot "Calculator-UITree.txt"
$outputLines | Set-Content -Path $outFile -Encoding UTF8

Write-Host ""
Write-Host "=== Inspection terminee. Resultat sauvegarde dans: $outFile ===" -ForegroundColor Cyan
$uia.Dispose()
