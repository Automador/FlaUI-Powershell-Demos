# Recording generee par Record-UI.ps1 le 2026-03-03 23:15:45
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

        # [Edit] Name='Nom d'utilisateur'
        (Get-AutomationTextBox $mw -Id 'UsernameField').Enter('test')

        # [Edit] Name='Mot de passe'
        (Get-AutomationTextBox $mw -Id 'PasswordField').Enter('test')

        # [Tab] Name=''
        (Get-AutomationElement $mw -ControlType 'Tab' -Id 'MainTabs').Click()

        # [Button] Name='1'
        (Get-AutomationButton $mw -Id 'CalcBtn1').Click()

        # [Button] Name='2'
        (Get-AutomationButton $mw -Id 'CalcBtn2').Click()

        # [Button] Name='+'
        (Get-AutomationButton $mw -Id 'CalcPlus').Click()

        # [Button] Name='7'
        (Get-AutomationButton $mw -Id 'CalcBtn7').Click()

        # [Button] Name='9'
        (Get-AutomationButton $mw -Id 'CalcBtn9').Click()

        # [Button] Name='='
        (Get-AutomationButton $mw -Id 'CalcEqual').Click()

        # [Edit] Name='Nouvel element'
        (Get-AutomationTextBox $mw -Id 'ItemInput').Enter('test')

    }

    AfterAll { $uia.Dispose() }
}

