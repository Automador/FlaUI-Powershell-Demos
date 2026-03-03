# Recording generee par Record-UI.ps1 le 2026-03-03 23:08:05
# Editez BeforeAll pour adapter le lancement de votre application.

Describe 'Recorded Test' {

    BeforeAll {
        . "$PSScriptRoot\common.ps1"
        $deps = @{
            'Interop.UIAutomationClient' = '10.19041.0'
            'FlaUI.Core'                 = '4.0.0'
            'FlaUI.UIA3'                 = '4.0.0'
        }
        Add-NuGetDependencies -NugetPackages $deps

        $uia = New-Object FlaUI.UIA3.UIA3Automation
        $cf  = $uia.ConditionFactory
        # TODO : remplacer par le lancement de votre application
        # $process = [Diagnostics.Process]::Start('MonApp.exe')
        # $mw = $uia.GetDesktop().FindFirstDescendant($cf.ByProcessId($process.Id))
    }

    It 'Scenario enregistre' {

        # [Pane] Name=''
        (Get-AutomationElement $mw -ControlType 'Pane' -Id '').Click()

        # [Button] Name='Effacer'
        (Get-AutomationButton $mw -Id 'clearButton').Click()

        # [Button] Name='Quatre'
        (Get-AutomationButton $mw -Id 'num4Button').Click()

        # [Button] Name='Plus'
        (Get-AutomationButton $mw -Id 'plusButton').Click()

        # [Button] Name='Neuf'
        (Get-AutomationButton $mw -Id 'num9Button').Click()

        # [Button] Name='Est égal à'
        (Get-AutomationButton $mw -Id 'equalButton').Click()

    }

    AfterAll { $uia.Dispose() }
}

