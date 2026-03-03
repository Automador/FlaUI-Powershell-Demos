<#
.SYNOPSIS
    Application WPF de demo avec formulaire de connexion et calculatrice.
    Tous les controles ont des AutomationId pour etre testes avec FlaUI.

.EXAMPLE
    .\DemoWpfApp.ps1
#>

Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase

$xaml = @"
<Window
    xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
    xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
    xmlns:automation="clr-namespace:System.Windows.Automation;assembly=UIAutomationTypes"
    Title="FlaUI Demo WPF App"
    Width="420" Height="560"
    ResizeMode="CanMinimize"
    WindowStartupLocation="CenterScreen">

    <Window.Resources>
        <Style TargetType="Button">
            <Setter Property="Margin" Value="4"/>
            <Setter Property="Padding" Value="8,4"/>
        </Style>
        <Style TargetType="TextBox">
            <Setter Property="Margin" Value="4"/>
            <Setter Property="Padding" Value="4"/>
            <Setter Property="Height" Value="28"/>
        </Style>
        <Style TargetType="Label">
            <Setter Property="VerticalAlignment" Value="Center"/>
        </Style>
    </Window.Resources>

    <TabControl AutomationProperties.AutomationId="MainTabs" Margin="8">

        <!-- ═══════════════════════ ONGLET LOGIN ═══════════════════════ -->
        <TabItem Header="Connexion" AutomationProperties.AutomationId="TabLogin">
            <StackPanel Margin="16">
                <TextBlock Text="Formulaire de connexion" FontSize="16" FontWeight="Bold"
                           Margin="0,0,0,16"/>

                <Label Content="Nom d'utilisateur"/>
                <TextBox AutomationProperties.AutomationId="UsernameField"
                         AutomationProperties.Name="Nom d'utilisateur"
                         x:Name="UsernameField"/>

                <Label Content="Mot de passe"/>
                <PasswordBox AutomationProperties.AutomationId="PasswordField"
                             AutomationProperties.Name="Mot de passe"
                             x:Name="PasswordField"
                             Margin="4" Padding="4" Height="28"/>

                <CheckBox AutomationProperties.AutomationId="RememberMeCheckbox"
                          AutomationProperties.Name="Se souvenir de moi"
                          x:Name="RememberMeCheckbox"
                          Content="Se souvenir de moi" Margin="4,8"/>

                <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,8,0,0">
                    <Button AutomationProperties.AutomationId="ClearButton"
                            AutomationProperties.Name="Effacer"
                            x:Name="ClearButton" Content="Effacer"/>
                    <Button AutomationProperties.AutomationId="LoginButton"
                            AutomationProperties.Name="Se connecter"
                            x:Name="LoginButton" Content="Se connecter"
                            Background="#0078D4" Foreground="White"/>
                </StackPanel>

                <Border BorderBrush="#CCCCCC" BorderThickness="1" Margin="0,16,0,0" Padding="12">
                    <TextBlock AutomationProperties.AutomationId="LoginStatus"
                               AutomationProperties.Name="Statut connexion"
                               x:Name="LoginStatus"
                               Text="En attente..."
                               TextWrapping="Wrap"/>
                </Border>
            </StackPanel>
        </TabItem>

        <!-- ═══════════════════════ ONGLET CALCULATRICE ═════════════════ -->
        <TabItem Header="Calculatrice" AutomationProperties.AutomationId="TabCalc">
            <StackPanel Margin="16">
                <TextBlock Text="Calculatrice simple" FontSize="16" FontWeight="Bold"
                           Margin="0,0,0,12"/>

                <Border Background="#F0F0F0" BorderBrush="#CCCCCC" BorderThickness="1"
                        Padding="8" Margin="0,0,0,8">
                    <TextBlock AutomationProperties.AutomationId="CalcDisplay"
                               AutomationProperties.Name="Affichage calculatrice"
                               x:Name="CalcDisplay"
                               Text="0"
                               FontSize="24" FontWeight="Bold"
                               HorizontalAlignment="Right"/>
                </Border>

                <Grid>
                    <Grid.ColumnDefinitions>
                        <ColumnDefinition/><ColumnDefinition/>
                        <ColumnDefinition/><ColumnDefinition/>
                    </Grid.ColumnDefinitions>
                    <Grid.RowDefinitions>
                        <RowDefinition Height="52"/>
                        <RowDefinition Height="52"/>
                        <RowDefinition Height="52"/>
                        <RowDefinition Height="52"/>
                        <RowDefinition Height="52"/>
                    </Grid.RowDefinitions>

                    <!-- Row 0 -->
                    <Button Grid.Row="0" Grid.Column="0"
                            AutomationProperties.AutomationId="CalcClear"
                            x:Name="CalcClear" Content="C" Background="#E81123" Foreground="White"/>
                    <Button Grid.Row="0" Grid.Column="1"
                            AutomationProperties.AutomationId="CalcNegate"
                            x:Name="CalcNegate" Content="+/-"/>
                    <Button Grid.Row="0" Grid.Column="2"
                            AutomationProperties.AutomationId="CalcPercent"
                            x:Name="CalcPercent" Content="%"/>
                    <Button Grid.Row="0" Grid.Column="3"
                            AutomationProperties.AutomationId="CalcDivide"
                            x:Name="CalcDivide" Content="÷" Background="#F0F0F0"/>

                    <!-- Row 1 -->
                    <Button Grid.Row="1" Grid.Column="0"
                            AutomationProperties.AutomationId="CalcBtn7"
                            x:Name="CalcBtn7" Content="7"/>
                    <Button Grid.Row="1" Grid.Column="1"
                            AutomationProperties.AutomationId="CalcBtn8"
                            x:Name="CalcBtn8" Content="8"/>
                    <Button Grid.Row="1" Grid.Column="2"
                            AutomationProperties.AutomationId="CalcBtn9"
                            x:Name="CalcBtn9" Content="9"/>
                    <Button Grid.Row="1" Grid.Column="3"
                            AutomationProperties.AutomationId="CalcMultiply"
                            x:Name="CalcMultiply" Content="×" Background="#F0F0F0"/>

                    <!-- Row 2 -->
                    <Button Grid.Row="2" Grid.Column="0"
                            AutomationProperties.AutomationId="CalcBtn4"
                            x:Name="CalcBtn4" Content="4"/>
                    <Button Grid.Row="2" Grid.Column="1"
                            AutomationProperties.AutomationId="CalcBtn5"
                            x:Name="CalcBtn5" Content="5"/>
                    <Button Grid.Row="2" Grid.Column="2"
                            AutomationProperties.AutomationId="CalcBtn6"
                            x:Name="CalcBtn6" Content="6"/>
                    <Button Grid.Row="2" Grid.Column="3"
                            AutomationProperties.AutomationId="CalcMinus"
                            x:Name="CalcMinus" Content="−" Background="#F0F0F0"/>

                    <!-- Row 3 -->
                    <Button Grid.Row="3" Grid.Column="0"
                            AutomationProperties.AutomationId="CalcBtn1"
                            x:Name="CalcBtn1" Content="1"/>
                    <Button Grid.Row="3" Grid.Column="1"
                            AutomationProperties.AutomationId="CalcBtn2"
                            x:Name="CalcBtn2" Content="2"/>
                    <Button Grid.Row="3" Grid.Column="2"
                            AutomationProperties.AutomationId="CalcBtn3"
                            x:Name="CalcBtn3" Content="3"/>
                    <Button Grid.Row="3" Grid.Column="3"
                            AutomationProperties.AutomationId="CalcPlus"
                            x:Name="CalcPlus" Content="+" Background="#F0F0F0"/>

                    <!-- Row 4 -->
                    <Button Grid.Row="4" Grid.Column="0" Grid.ColumnSpan="2"
                            AutomationProperties.AutomationId="CalcBtn0"
                            x:Name="CalcBtn0" Content="0"/>
                    <Button Grid.Row="4" Grid.Column="2"
                            AutomationProperties.AutomationId="CalcDecimal"
                            x:Name="CalcDecimal" Content=","/>
                    <Button Grid.Row="4" Grid.Column="3"
                            AutomationProperties.AutomationId="CalcEqual"
                            x:Name="CalcEqual" Content="=" Background="#0078D4" Foreground="White"/>
                </Grid>
            </StackPanel>
        </TabItem>

        <!-- ═══════════════════════ ONGLET LISTE ════════════════════════ -->
        <TabItem Header="Liste" AutomationProperties.AutomationId="TabList">
            <StackPanel Margin="16">
                <TextBlock Text="Gestion de liste" FontSize="16" FontWeight="Bold"
                           Margin="0,0,0,12"/>

                <StackPanel Orientation="Horizontal">
                    <TextBox AutomationProperties.AutomationId="ItemInput"
                             AutomationProperties.Name="Nouvel element"
                             x:Name="ItemInput" Width="260"/>
                    <Button  AutomationProperties.AutomationId="AddItemButton"
                             AutomationProperties.Name="Ajouter"
                             x:Name="AddItemButton" Content="Ajouter"/>
                </StackPanel>

                <ListBox AutomationProperties.AutomationId="ItemList"
                         AutomationProperties.Name="Liste des elements"
                         x:Name="ItemList"
                         Height="200" Margin="4,8"/>

                <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
                    <Button  AutomationProperties.AutomationId="RemoveItemButton"
                             AutomationProperties.Name="Supprimer"
                             x:Name="RemoveItemButton" Content="Supprimer la selection"/>
                    <Button  AutomationProperties.AutomationId="ClearListButton"
                             AutomationProperties.Name="Vider la liste"
                             x:Name="ClearListButton" Content="Vider"/>
                </StackPanel>

                <TextBlock AutomationProperties.AutomationId="ItemCount"
                           AutomationProperties.Name="Nombre d elements"
                           x:Name="ItemCount"
                           Text="0 element(s)"
                           Margin="4,8" Foreground="#666"/>
            </StackPanel>
        </TabItem>

    </TabControl>
</Window>
"@

# ── Charger le XAML ───────────────────────────────────────────────────────────
$reader = [System.Xml.XmlReader]::Create([System.IO.StringReader]$xaml)
$window = [System.Windows.Markup.XamlReader]::Load($reader)

# ── References aux controles ──────────────────────────────────────────────────
$usernameField   = $window.FindName('UsernameField')
$passwordField   = $window.FindName('PasswordField')
$rememberMe      = $window.FindName('RememberMeCheckbox')
$clearButton     = $window.FindName('ClearButton')
$loginButton     = $window.FindName('LoginButton')
$loginStatus     = $window.FindName('LoginStatus')

$calcDisplay     = $window.FindName('CalcDisplay')

$itemInput       = $window.FindName('ItemInput')
$addItemButton   = $window.FindName('AddItemButton')
$itemList        = $window.FindName('ItemList')
$removeItemButton= $window.FindName('RemoveItemButton')
$clearListButton = $window.FindName('ClearListButton')
$itemCount       = $window.FindName('ItemCount')

# ── Logique LOGIN ─────────────────────────────────────────────────────────────
$clearButton.Add_Click({
    $usernameField.Clear()
    $passwordField.Clear()
    $rememberMe.IsChecked = $false
    $loginStatus.Text = 'En attente...'
})

$loginButton.Add_Click({
    $user = $usernameField.Text.Trim()
    $pass = $passwordField.Password

    if ([string]::IsNullOrEmpty($user)) {
        $loginStatus.Text = "Erreur : nom d'utilisateur requis."
        return
    }
    if ([string]::IsNullOrEmpty($pass)) {
        $loginStatus.Text = "Erreur : mot de passe requis."
        return
    }
    if ($user -eq 'admin' -and $pass -eq 'secret') {
        $loginStatus.Text = "Connexion reussie ! Bienvenue, $user."
    } else {
        $loginStatus.Text = "Echec : identifiants incorrects."
    }
})

# ── Logique CALCULATRICE ──────────────────────────────────────────────────────
$calcState = @{
    Display    = '0'
    Operand1   = $null
    Operator   = $null
    NewEntry   = $true
}

function Update-Display {
    param([string]$value)
    $calcState.Display = $value
    $calcDisplay.Text  = $value
}

$digitHandler = {
    param($sender, $e)
    $digit = $sender.Content
    if ($calcState.NewEntry -or $calcState.Display -eq '0') {
        Update-Display $digit
        $calcState.NewEntry = $false
    } else {
        Update-Display ($calcState.Display + $digit)
    }
}

foreach ($name in @('CalcBtn0','CalcBtn1','CalcBtn2','CalcBtn3','CalcBtn4',
                     'CalcBtn5','CalcBtn6','CalcBtn7','CalcBtn8','CalcBtn9')) {
    $window.FindName($name).Add_Click($digitHandler)
}

$window.FindName('CalcDecimal').Add_Click({
    if ($calcState.NewEntry) { Update-Display '0,'; $calcState.NewEntry = $false }
    elseif ($calcState.Display -notlike '*,*') { Update-Display ($calcState.Display + ',') }
})

$opHandler = {
    param($sender, $e)
    $calcState.Operand1 = [double]($calcState.Display -replace ',','.')
    $calcState.Operator = $sender.Content
    $calcState.NewEntry = $true
}
foreach ($name in @('CalcPlus','CalcMinus','CalcMultiply','CalcDivide')) {
    $window.FindName($name).Add_Click($opHandler)
}

$window.FindName('CalcEqual').Add_Click({
    if ($null -eq $calcState.Operator) { return }
    $op2 = [double]($calcState.Display -replace ',','.')
    $result = switch ($calcState.Operator) {
        '+'  { $calcState.Operand1 + $op2 }
        '−'  { $calcState.Operand1 - $op2 }
        '×'  { $calcState.Operand1 * $op2 }
        '÷'  { if ($op2 -eq 0) { 'Erreur : div/0' } else { $calcState.Operand1 / $op2 } }
    }
    $calcState.Operator = $null
    $calcState.NewEntry = $true
    if ($result -is [double]) {
        $formatted = if ($result -eq [Math]::Floor($result)) {
            [string][long]$result
        } else {
            ($result.ToString('G10')) -replace '\.',','
        }
        Update-Display $formatted
    } else {
        Update-Display $result
    }
})

$window.FindName('CalcClear').Add_Click({
    $calcState.Operand1 = $null
    $calcState.Operator = $null
    $calcState.NewEntry = $true
    Update-Display '0'
})

$window.FindName('CalcNegate').Add_Click({
    $val = [double]($calcState.Display -replace ',','.')
    Update-Display (($val * -1).ToString('G10') -replace '\.',',')
})

$window.FindName('CalcPercent').Add_Click({
    $val = [double]($calcState.Display -replace ',','.')
    Update-Display (($val / 100).ToString('G10') -replace '\.',',')
})

# ── Logique LISTE ─────────────────────────────────────────────────────────────
function Refresh-Count {
    $itemCount.Text = "$($itemList.Items.Count) element(s)"
}

$addItemButton.Add_Click({
    $text = $itemInput.Text.Trim()
    if ($text) {
        $itemList.Items.Add($text) | Out-Null
        $itemInput.Clear()
        Refresh-Count
    }
})

$itemInput.Add_KeyDown({
    param($sender, $e)
    if ($e.Key -eq 'Return') { $addItemButton.RaiseEvent([System.Windows.RoutedEventArgs]::new([System.Windows.Controls.Button]::ClickEvent)) }
})

$removeItemButton.Add_Click({
    if ($null -ne $itemList.SelectedItem) {
        $itemList.Items.Remove($itemList.SelectedItem)
        Refresh-Count
    }
})

$clearListButton.Add_Click({
    $itemList.Items.Clear()
    Refresh-Count
})

# ── Lancement ─────────────────────────────────────────────────────────────────
Write-Host "Lancement de la FlaUI Demo WPF App..." -ForegroundColor Cyan
Write-Host "Process : $PID" -ForegroundColor DarkCyan
$window.ShowDialog() | Out-Null
