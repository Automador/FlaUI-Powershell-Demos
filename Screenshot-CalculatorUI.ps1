<#
.SYNOPSIS
    Capture des screenshots de la Calculatrice via FlaUI.Core.Capturing.Capture

.DESCRIPTION
    Trois modes disponibles :
      -Mode Window    => capture la fenêtre principale
      -Mode Element   => capture un élément par son AutomationId
      -Mode Screen    => capture l'écran entier

.PARAMETER Mode
    'Window' (défaut) | 'Element' | 'Screen'

.PARAMETER ElementId
    AutomationId de l'élément à capturer (requis si Mode = 'Element')

.PARAMETER OutputPath
    Chemin du fichier PNG de sortie (défaut : .\screenshots\)

.EXAMPLE
    .\Screenshot-CalculatorUI.ps1
    .\Screenshot-CalculatorUI.ps1 -Mode Element -ElementId 'NumberPad'
    .\Screenshot-CalculatorUI.ps1 -Mode Screen
#>
[CmdletBinding()]
param (
    [ValidateSet('Window', 'Element', 'Screen')]
    [string] $Mode = 'Window',

    [string] $ElementId = '',

    [string] $OutputPath = ''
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

# ── Dossier de sortie ──────────────────────────────────────────────────────────
$screenshotDir = if ($OutputPath) { $OutputPath } else { Join-Path $PSScriptRoot 'screenshots' }
if (-not (Test-Path $screenshotDir)) {
    New-Item -Path $screenshotDir -ItemType Directory | Out-Null
}
$timestamp = Get-Date -Format 'yyyyMMdd_HHmmss'

# ── Initialisation FlaUI ───────────────────────────────────────────────────────
$uia = New-Object FlaUI.UIA3.UIA3Automation
$cf  = $uia.ConditionFactory

# ── Capture écran entier (pas besoin de fenêtre) ───────────────────────────────
if ($Mode -eq 'Screen') {
    $outFile = Join-Path $screenshotDir "screen_${timestamp}.png"
    $capture = [FlaUI.Core.Capturing.Capture]::Screen()
    $capture.ToFile($outFile)
    Write-Host "[OK] Screenshot ecran complet => $outFile" -ForegroundColor Green
    $uia.Dispose()
    return
}

# ── Localiser la fenêtre Calculatrice ─────────────────────────────────────────
$hostPid = (Get-Process ApplicationFrameHost -ErrorAction SilentlyContinue |
            Select-Object -First 1).Id
if (-not $hostPid) { throw 'ApplicationFrameHost introuvable.' }

$mw = ($uia.GetDesktop()).FindFirstChild($cf.ByProcessId($hostPid))
if (-not $mw) { throw 'Fenetre Calculatrice introuvable.' }

# ── Mode Window ───────────────────────────────────────────────────────────────
if ($Mode -eq 'Window') {
    $outFile = Join-Path $screenshotDir "window_${timestamp}.png"
    $capture = [FlaUI.Core.Capturing.Capture]::Element($mw)
    $capture.ToFile($outFile)
    Write-Host "[OK] Screenshot fenetre => $outFile" -ForegroundColor Green
}

# ── Mode Element ──────────────────────────────────────────────────────────────
if ($Mode -eq 'Element') {
    if ([string]::IsNullOrWhiteSpace($ElementId)) {
        throw "Parametre -ElementId requis pour le mode 'Element'."
    }

    $element = $mw.FindFirstDescendant($cf.ByAutomationId($ElementId))
    if (-not $element) {
        throw "Element avec AutomationId '$ElementId' introuvable."
    }

    $safeName = $ElementId -replace '[^a-zA-Z0-9_]', '_'
    $outFile  = Join-Path $screenshotDir "element_${safeName}_${timestamp}.png"
    $capture  = [FlaUI.Core.Capturing.Capture]::Element($element)
    $capture.ToFile($outFile)
    Write-Host "[OK] Screenshot element '$ElementId' => $outFile" -ForegroundColor Green
}

$uia.Dispose()
