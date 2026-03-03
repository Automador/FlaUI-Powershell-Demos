Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$DebugPreference       = 'SilentlyContinue'
$InformationPreference = 'Continue'

Describe 'Calculatrice - Standard' {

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

        $hostProcess = Get-Process ApplicationFrameHost -ErrorAction SilentlyContinue |
                       Select-Object -First 1
        if (-not $hostProcess) { throw 'ApplicationFrameHost introuvable.' }

        $deadline = (Get-Date).AddSeconds(15)
        $mw = $null
        while (-not $mw -and (Get-Date) -lt $deadline) {
            Start-Sleep -Milliseconds 500
            $mw = ($uia.GetDesktop()).FindFirstChild($cf.ByProcessId($hostProcess.Id))
        }
        if (-not $mw) { throw 'Fenetre Calculatrice introuvable.' }

        # Helper : extrait la valeur numerique depuis le Name de CalculatorResults
        # Ex: "L'affichage est 14" => "14"  |  "L'affichage est -8" => "-8"
        function Get-CalcResult {
            param($Window)
            $raw = (Get-AutomationTextBox $Window -Id 'CalculatorResults').Name
            return ($raw -replace ".*\s+([,\-\d]+)$", '$1') -replace ',', '.'
        }
    }

    BeforeEach {
        (Get-AutomationButton $mw -Id 'clearButton').Click()
    }

    # ---------------------------------------------------------
    Context 'Operations de base' {

        It 'Addition : 5 + 9 = 14' {
            (Get-AutomationButton $mw -Id 'num5Button').Click()
            (Get-AutomationButton $mw -Id 'plusButton').Click()
            (Get-AutomationButton $mw -Id 'num9Button').Click()
            (Get-AutomationButton $mw -Id 'equalButton').Click()
            Get-CalcResult $mw | Should -Be '14'
        }

        It 'Soustraction : 14 - 9 = 5' {
            (Get-AutomationButton $mw -Id 'num1Button').Click()
            (Get-AutomationButton $mw -Id 'num4Button').Click()
            (Get-AutomationButton $mw -Id 'minusButton').Click()
            (Get-AutomationButton $mw -Id 'num9Button').Click()
            (Get-AutomationButton $mw -Id 'equalButton').Click()
            Get-CalcResult $mw | Should -Be '5'
        }

        It 'Multiplication : 5 x 9 = 45' {
            (Get-AutomationButton $mw -Id 'num5Button').Click()
            (Get-AutomationButton $mw -Id 'multiplyButton').Click()
            (Get-AutomationButton $mw -Id 'num9Button').Click()
            (Get-AutomationButton $mw -Id 'equalButton').Click()
            Get-CalcResult $mw | Should -Be '45'
        }

        It 'Division : 45 / 9 = 5' {
            (Get-AutomationButton $mw -Id 'num4Button').Click()
            (Get-AutomationButton $mw -Id 'num5Button').Click()
            (Get-AutomationButton $mw -Id 'divideButton').Click()
            (Get-AutomationButton $mw -Id 'num9Button').Click()
            (Get-AutomationButton $mw -Id 'equalButton').Click()
            Get-CalcResult $mw | Should -Be '5'
        }

    }

    # ---------------------------------------------------------
    Context 'Fonctions standard' {

        It 'Racine carree : sqrt(144) = 12' {
            (Get-AutomationButton $mw -Id 'num1Button').Click()
            (Get-AutomationButton $mw -Id 'num4Button').Click()
            (Get-AutomationButton $mw -Id 'num4Button').Click()
            (Get-AutomationButton $mw -Id 'squareRootButton').Click()
            Get-CalcResult $mw | Should -Be '12'
        }

        It 'Carre : 7^2 = 49' {
            (Get-AutomationButton $mw -Id 'num7Button').Click()
            (Get-AutomationButton $mw -Id 'xpower2Button').Click()
            Get-CalcResult $mw | Should -Be '49'
        }

        It 'Reciproque : 1/4 = 0.25' {
            (Get-AutomationButton $mw -Id 'num4Button').Click()
            (Get-AutomationButton $mw -Id 'invertButton').Click()
            [double](Get-CalcResult $mw) | Should -Be 0.25
        }

        It 'Pourcentage : 50 + 10% = 55' {
            (Get-AutomationButton $mw -Id 'num5Button').Click()
            (Get-AutomationButton $mw -Id 'num0Button').Click()
            (Get-AutomationButton $mw -Id 'plusButton').Click()
            (Get-AutomationButton $mw -Id 'num1Button').Click()
            (Get-AutomationButton $mw -Id 'num0Button').Click()
            (Get-AutomationButton $mw -Id 'percentButton').Click()
            (Get-AutomationButton $mw -Id 'equalButton').Click()
            Get-CalcResult $mw | Should -Be '55'
        }

        It 'Positif/Negatif : 8 => -8' {
            (Get-AutomationButton $mw -Id 'num8Button').Click()
            (Get-AutomationButton $mw -Id 'negateButton').Click()
            [double](Get-CalcResult $mw) | Should -Be -8
        }

    }

    # ---------------------------------------------------------
    Context 'Decimales' {

        It '1.5 + 2.5 = 4' {
            (Get-AutomationButton $mw -Id 'num1Button').Click()
            (Get-AutomationButton $mw -Id 'decimalSeparatorButton').Click()
            (Get-AutomationButton $mw -Id 'num5Button').Click()
            (Get-AutomationButton $mw -Id 'plusButton').Click()
            (Get-AutomationButton $mw -Id 'num2Button').Click()
            (Get-AutomationButton $mw -Id 'decimalSeparatorButton').Click()
            (Get-AutomationButton $mw -Id 'num5Button').Click()
            (Get-AutomationButton $mw -Id 'equalButton').Click()
            Get-CalcResult $mw | Should -Be '4'
        }

        It '0.1 + 0.2 ~ 0.3' {
            (Get-AutomationButton $mw -Id 'num0Button').Click()
            (Get-AutomationButton $mw -Id 'decimalSeparatorButton').Click()
            (Get-AutomationButton $mw -Id 'num1Button').Click()
            (Get-AutomationButton $mw -Id 'plusButton').Click()
            (Get-AutomationButton $mw -Id 'num0Button').Click()
            (Get-AutomationButton $mw -Id 'decimalSeparatorButton').Click()
            (Get-AutomationButton $mw -Id 'num2Button').Click()
            (Get-AutomationButton $mw -Id 'equalButton').Click()
            [double](Get-CalcResult $mw) | Should -BeGreaterThan 0.29
            [double](Get-CalcResult $mw) | Should -BeLessThan    0.31
        }

    }

    # ---------------------------------------------------------
    Context 'Effacement' {

        It 'CE efface l entree (affiche 0)' {
            (Get-AutomationButton $mw -Id 'num7Button').Click()
            (Get-AutomationButton $mw -Id 'num7Button').Click()
            (Get-AutomationButton $mw -Id 'clearEntryButton').Click()
            Get-CalcResult $mw | Should -Be '0'
        }

        It 'C remet a zero' {
            (Get-AutomationButton $mw -Id 'num9Button').Click()
            (Get-AutomationButton $mw -Id 'plusButton').Click()
            (Get-AutomationButton $mw -Id 'num3Button').Click()
            (Get-AutomationButton $mw -Id 'clearButton').Click()
            Get-CalcResult $mw | Should -Be '0'
        }

        It 'Retour arriere : 42 => 4' {
            (Get-AutomationButton $mw -Id 'num4Button').Click()
            (Get-AutomationButton $mw -Id 'num2Button').Click()
            (Get-AutomationButton $mw -Id 'backSpaceButton').Click()
            Get-CalcResult $mw | Should -Be '4'
        }

    }

    # ---------------------------------------------------------
    Context 'Memoire' {

        It 'MS puis MR restitue la valeur : 66' {
            (Get-AutomationButton $mw -Id 'num6Button').Click()
            (Get-AutomationButton $mw -Id 'num6Button').Click()
            (Get-AutomationButton $mw -Id 'memButton').Click()
            (Get-AutomationButton $mw -Id 'clearButton').Click()
            (Get-AutomationButton $mw -Id 'MemRecall').Click()
            Get-CalcResult $mw | Should -Be '66'
        }

        It 'M+ accumule : MS(10) + M+(5) => MR = 15' {
            (Get-AutomationButton $mw -Id 'num1Button').Click()
            (Get-AutomationButton $mw -Id 'num0Button').Click()
            (Get-AutomationButton $mw -Id 'memButton').Click()
            (Get-AutomationButton $mw -Id 'clearButton').Click()
            (Get-AutomationButton $mw -Id 'num5Button').Click()
            (Get-AutomationButton $mw -Id 'MemPlus').Click()
            (Get-AutomationButton $mw -Id 'clearButton').Click()
            (Get-AutomationButton $mw -Id 'MemRecall').Click()
            Get-CalcResult $mw | Should -Be '15'
        }

        It 'M- soustrait : MS(10) M-(3) => MR = 7' {
            (Get-AutomationButton $mw -Id 'num1Button').Click()
            (Get-AutomationButton $mw -Id 'num0Button').Click()
            (Get-AutomationButton $mw -Id 'memButton').Click()
            (Get-AutomationButton $mw -Id 'clearButton').Click()
            (Get-AutomationButton $mw -Id 'num3Button').Click()
            (Get-AutomationButton $mw -Id 'MemMinus').Click()
            (Get-AutomationButton $mw -Id 'clearButton').Click()
            (Get-AutomationButton $mw -Id 'MemRecall').Click()
            Get-CalcResult $mw | Should -Be '7'
        }

    }

    # ---------------------------------------------------------
    Context 'Cas limites' {

        It 'Division par zero affiche une erreur' {
            (Get-AutomationButton $mw -Id 'num5Button').Click()
            (Get-AutomationButton $mw -Id 'divideButton').Click()
            (Get-AutomationButton $mw -Id 'num0Button').Click()
            (Get-AutomationButton $mw -Id 'equalButton').Click()
            $raw = (Get-AutomationTextBox $mw -Id 'CalculatorResults').Name
            $raw | Should -Not -BeNullOrEmpty
            $raw | Should -Not -Match '^\D*\d+$'
        }

        It '0 + 0 = 0' {
            (Get-AutomationButton $mw -Id 'num0Button').Click()
            (Get-AutomationButton $mw -Id 'plusButton').Click()
            (Get-AutomationButton $mw -Id 'num0Button').Click()
            (Get-AutomationButton $mw -Id 'equalButton').Click()
            Get-CalcResult $mw | Should -Be '0'
        }

        It 'Grand nombre : 999 x 999 = 998001' {
            for ($i = 0; $i -lt 3; $i++) { (Get-AutomationButton $mw -Id 'num9Button').Click() }
            (Get-AutomationButton $mw -Id 'multiplyButton').Click()
            for ($i = 0; $i -lt 3; $i++) { (Get-AutomationButton $mw -Id 'num9Button').Click() }
            (Get-AutomationButton $mw -Id 'equalButton').Click()
            $raw = (Get-AutomationTextBox $mw -Id 'CalculatorResults').Name
            $raw -replace '[^\d]' | Should -Be '998001'
        }

    }

    # ---------------------------------------------------------
    Context 'Operations chainees' {

        It '(3 + 4) x 2 = 14 en chaine' {
            (Get-AutomationButton $mw -Id 'num3Button').Click()
            (Get-AutomationButton $mw -Id 'plusButton').Click()
            (Get-AutomationButton $mw -Id 'num4Button').Click()
            (Get-AutomationButton $mw -Id 'multiplyButton').Click()
            (Get-AutomationButton $mw -Id 'num2Button').Click()
            (Get-AutomationButton $mw -Id 'equalButton').Click()
            Get-CalcResult $mw | Should -Be '14'
        }

        It 'Appuyer = repete la derniere op : 2+3=5, =8, =11' {
            (Get-AutomationButton $mw -Id 'num2Button').Click()
            (Get-AutomationButton $mw -Id 'plusButton').Click()
            (Get-AutomationButton $mw -Id 'num3Button').Click()
            (Get-AutomationButton $mw -Id 'equalButton').Click()
            (Get-AutomationButton $mw -Id 'equalButton').Click()
            (Get-AutomationButton $mw -Id 'equalButton').Click()
            Get-CalcResult $mw | Should -Be '11'
        }

    }

    AfterAll {
        $uia.Dispose()
    }

}
