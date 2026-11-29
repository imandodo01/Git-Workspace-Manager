# Optional WPF interface for GWM. Keep this source ASCII-only for Windows PowerShell 5.1.
[CmdletBinding()]
param(
    [string]$ProjectRoot
)

$ErrorActionPreference = 'Stop'
$script:GwmGuiRoot = if ([string]::IsNullOrWhiteSpace($ProjectRoot)) {
    Split-Path -Parent $PSScriptRoot
}
else {
    [System.IO.Path]::GetFullPath($ProjectRoot)
}
$script:GwmGuiJob = $null
$script:GwmGuiLastScanAvailable = $false
$script:GwmGuiLastReportMode = 'Scan'
$script:GwmGuiLastSyncResults = @{}
$script:GwmGuiOperationContext = $null

try {
    Add-Type -AssemblyName PresentationFramework
    Add-Type -AssemblyName PresentationCore
    Add-Type -AssemblyName WindowsBase
    Import-Module -Name (Join-Path $PSScriptRoot '..\src\GWM.Core.psm1') -Force -ErrorAction Stop
    Import-Module -Name (Join-Path $PSScriptRoot '..\src\GWM.GuiReports.psm1') -Force -ErrorAction Stop
    $script:GwmGuiConfiguration = Get-GwmConfiguration -ProjectRoot $script:GwmGuiRoot
}
catch {
    [Console]::Error.WriteLine(("GWM startup failed: {0}" -f $_.Exception.Message))
    exit 2
}

$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Git Workspace Manager"
        Height="760" Width="1200" MinHeight="620" MinWidth="950"
        WindowStartupLocation="CenterScreen"
        Background="#F3F5F8" FontFamily="Segoe UI">
    <Grid Margin="20">
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="125"/>
            <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>

        <Grid Grid.Row="0" Margin="0,0,0,14">
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <StackPanel>
                <TextBlock Text="Git Workspace Manager" FontSize="25" FontWeight="SemiBold"/>
                <TextBlock Text="Inspect repositories. Synchronize only when explicitly requested."
                           Foreground="#657084" Margin="0,4,0,0"/>
            </StackPanel>
            <StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Center">
                <Button x:Name="ReportButton" Content="Open report" Padding="12,8" Margin="0,0,8,0"/>
                <Button x:Name="SettingsButton" Content="Settings" Padding="12,8"/>
            </StackPanel>
        </Grid>

        <Border Grid.Row="1" Background="White" CornerRadius="8" Padding="14" Margin="0,0,0,12">
            <StackPanel>
                <TextBlock Text="WORKSPACE" FontSize="10" FontWeight="Bold" Foreground="#657084"/>
                <TextBlock x:Name="Workspace" FontSize="14" FontWeight="SemiBold"
                           Margin="0,4,0,0" TextWrapping="Wrap"/>
            </StackPanel>
        </Border>

        <Grid Grid.Row="2" Margin="0,0,0,12">
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <Border Grid.Column="0" Background="White" CornerRadius="8" Padding="12" Margin="0,0,7,0">
                <StackPanel>
                    <TextBlock Text="Repositories" Foreground="#657084"/>
                    <TextBlock x:Name="Total" Text="-" FontSize="24" FontWeight="SemiBold"/>
                </StackPanel>
            </Border>
            <Border Grid.Column="1" Background="White" CornerRadius="8" Padding="12" Margin="0,0,7,0">
                <StackPanel>
                    <TextBlock Text="Up to date" Foreground="#657084"/>
                    <TextBlock x:Name="UpToDate" Text="-" FontSize="24" FontWeight="SemiBold"/>
                </StackPanel>
            </Border>
            <Border Grid.Column="2" Background="White" CornerRadius="8" Padding="12" Margin="0,0,7,0">
                <StackPanel>
                    <TextBlock Text="Attention" Foreground="#657084"/>
                    <TextBlock x:Name="Attention" Text="-" FontSize="24" FontWeight="SemiBold"/>
                </StackPanel>
            </Border>
            <Border Grid.Column="3" Background="White" CornerRadius="8" Padding="12" Margin="0,0,10,0">
                <StackPanel>
                    <TextBlock Text="Failed" Foreground="#657084"/>
                    <TextBlock x:Name="Failed" Text="-" FontSize="24" FontWeight="SemiBold"/>
                </StackPanel>
            </Border>
            <StackPanel Grid.Column="4" Orientation="Horizontal" VerticalAlignment="Center">
                <Button x:Name="ScanButton" Content="Scan" Padding="18,11" Margin="0,0,8,0" FontWeight="SemiBold"/>
                <Button x:Name="SyncButton" Content="Sync..." Padding="18,11" FontWeight="SemiBold" IsEnabled="False"/>
            </StackPanel>
        </Grid>

        <Border Grid.Row="3" Background="White" CornerRadius="8" Padding="10">
            <Grid>
                <Grid.RowDefinitions>
                    <RowDefinition Height="Auto"/>
                    <RowDefinition Height="*"/>
                </Grid.RowDefinitions>
                <DockPanel Margin="3,2,3,9">
                    <TextBlock Text="Repositories" FontSize="16" FontWeight="SemiBold"/>
                    <TextBlock x:Name="Status" Text="Run Scan to inspect this workspace."
                               Foreground="#657084" HorizontalAlignment="Right"/>
                </DockPanel>
                <DataGrid x:Name="RepositoryGrid" Grid.Row="1"
                          AutoGenerateColumns="False" IsReadOnly="True"
                          CanUserAddRows="False" CanUserDeleteRows="False"
                          HeadersVisibility="Column" GridLinesVisibility="Horizontal"
                          RowHeaderWidth="0" AlternatingRowBackground="#F7F9FB" BorderThickness="0">
                    <DataGrid.Columns>
                        <DataGridTextColumn Header="Repository" Binding="{Binding Name}" Width="130"/>
                        <DataGridTextColumn Header="Branch" Binding="{Binding Branch}" Width="100"/>
                        <DataGridTextColumn Header="State" Binding="{Binding State}" Width="115"/>
                        <DataGridTextColumn Header="Ahead" Binding="{Binding Ahead}" Width="50"/>
                        <DataGridTextColumn Header="Behind" Binding="{Binding Behind}" Width="55"/>
                        <DataGridTextColumn Header="Sync" Binding="{Binding Eligibility}" Width="85"/>
                        <DataGridTextColumn Header="Last Sync" Binding="{Binding LastSync}" Width="105"/>
                        <DataGridTextColumn Header="Sync detail" Binding="{Binding LastSyncReason}" Width="2*"/>
                        <DataGridTextColumn Header="Last commit" Binding="{Binding Commit}" Width="2*"/>
                        <DataGridTextColumn Header="Committed" Binding="{Binding CommitAt}" Width="145"/>
                        <DataGridTextColumn Header="Reason" Binding="{Binding Reason}" Width="2*"/>
                    </DataGrid.Columns>
                </DataGrid>
            </Grid>
        </Border>

        <Border Grid.Row="4" Background="White" CornerRadius="8" Padding="12" Margin="0,11,0,0">
            <Grid>
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>
                <StackPanel>
                    <TextBlock Text="Recent operation history" FontWeight="SemiBold" Margin="0,0,0,6"/>
                    <ListBox x:Name="HistoryList" Height="75" BorderThickness="0"/>
                </StackPanel>
                <Button x:Name="OpenHistoryButton" Grid.Column="1" Content="Open selected"
                        Padding="12,8" VerticalAlignment="Center" Margin="12,0,0,0"/>
            </Grid>
        </Border>

        <Grid Grid.Row="5" Margin="3,9,3,0">
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <TextBlock x:Name="Footer" Text="Ready" Foreground="#657084" VerticalAlignment="Center"/>
            <TextBlock Grid.Column="1" Text="Scan is read-only. Sync is explicit and fast-forward-only."
                       Foreground="#657084" VerticalAlignment="Center"/>
        </Grid>
    </Grid>
</Window>
'@

try {
    $reader = New-Object System.Xml.XmlNodeReader ([xml]$xaml)
    $window = [Windows.Markup.XamlReader]::Load($reader)
}
catch {
    [Console]::Error.WriteLine(("GWM window could not be created: {0}" -f $_.Exception.Message))
    exit 2
}

$workspaceText = $window.FindName('Workspace')
$totalCount = $window.FindName('Total')
$upToDateCount = $window.FindName('UpToDate')
$attentionCount = $window.FindName('Attention')
$failedCount = $window.FindName('Failed')
$scanButton = $window.FindName('ScanButton')
$syncButton = $window.FindName('SyncButton')
$settingsButton = $window.FindName('SettingsButton')
$reportButton = $window.FindName('ReportButton')
$repositoryGrid = $window.FindName('RepositoryGrid')
$historyList = $window.FindName('HistoryList')
$openHistoryButton = $window.FindName('OpenHistoryButton')
$statusText = $window.FindName('Status')
$footerText = $window.FindName('Footer')

$workspaceText.Text = $script:GwmGuiConfiguration.WorkspaceRoot
$repositoryGrid.ItemsSource = New-Object 'System.Collections.ObjectModel.ObservableCollection[object]'
$syncButton.IsEnabled = $false

function Get-GwmGuiReportPath {
    param(
        [ValidateSet('Scan', 'Sync')][string]$Mode,
        [ValidateSet('json', 'html')][string]$Extension = 'json'
    )

    $fileName = "latest-{0}.{1}" -f $Mode.ToLowerInvariant(), $Extension
    $relativePath = Join-Path $script:GwmGuiConfiguration.Reporting.OutputDirectory $fileName
    return Join-Path $script:GwmGuiRoot $relativePath
}

function Update-GwmGuiHistory {
    $historyList.Items.Clear()
    if (-not $script:GwmGuiConfiguration.Reporting.KeepHistory) {
        $openHistoryButton.IsEnabled = $false
        return
    }

    $historyDirectory = Join-Path $script:GwmGuiRoot (
        Join-Path $script:GwmGuiConfiguration.Reporting.OutputDirectory 'history'
    )
    if (-not [System.IO.Directory]::Exists($historyDirectory)) {
        $openHistoryButton.IsEnabled = $false
        return
    }

    $items = @(
        Get-ChildItem -LiteralPath $historyDirectory -File -Filter 'gwm-*.json' -ErrorAction SilentlyContinue |
            Sort-Object LastWriteTimeUtc -Descending |
            Select-Object -First 8
    )
    foreach ($item in $items) {
        [void]$historyList.Items.Add($item.Name)
    }
    $openHistoryButton.IsEnabled = ($historyList.Items.Count -gt 0) -and ($null -eq $script:GwmGuiJob)
}

function Set-GwmGuiBusy {
    param(
        [bool]$Busy,
        [string]$Message
    )

    $scanButton.IsEnabled = -not $Busy
    $syncButton.IsEnabled = (-not $Busy) -and $script:GwmGuiLastScanAvailable
    $settingsButton.IsEnabled = -not $Busy
    $reportButton.IsEnabled = (-not $Busy) -and [System.IO.File]::Exists(
        (Get-GwmGuiReportPath -Mode $script:GwmGuiLastReportMode -Extension 'html')
    )
    $openHistoryButton.IsEnabled = (-not $Busy) -and ($historyList.Items.Count -gt 0)
    $statusText.Text = $Message
    $footerText.Text = $Message
}

function Show-GwmGuiReport {
    param(
        [ValidateSet('Scan', 'Sync')][string]$Mode,
        [Parameter(Mandatory = $true)][DateTimeOffset]$StartedAt,
        [Parameter(Mandatory = $true)]$PreviousSnapshot
    )

    $reportPath = Get-GwmGuiReportPath -Mode $Mode
    $report = Read-GwmGuiOperationReport -Path $reportPath -Mode $Mode -WorkspaceRoot $script:GwmGuiConfiguration.WorkspaceRoot -StartedAt $StartedAt -PreviousSnapshot $PreviousSnapshot

    if ($Mode -eq 'Sync') {
        $script:GwmGuiLastSyncResults = @{}
        foreach ($syncItem in @($report.Results)) {
            $script:GwmGuiLastSyncResults[[string]$syncItem.Name] = [pscustomobject]@{
                Status = [string]$syncItem.SyncStatus
                Reason = [string]$syncItem.Reason
                GeneratedAt = [string]$report.GeneratedAt
            }
        }
    }

    $rows = New-Object 'System.Collections.ObjectModel.ObservableCollection[object]'
    foreach ($item in @($report.Results)) {
        $eligibility = if ($item.SyncEligible) { 'Eligible' } else { 'No' }
        $reason = [string]$item.Reason
        if ($Mode -eq 'Scan' -and $item.SyncEligibilityReason -and $reason -ne $item.SyncEligibilityReason) {
            $reason = ($reason + ' | Sync: ' + $item.SyncEligibilityReason).Trim()
        }

        $lastSync = $null
        if ($script:GwmGuiLastSyncResults.ContainsKey([string]$item.Name)) {
            $lastSync = $script:GwmGuiLastSyncResults[[string]$item.Name]
        }

        $row = [pscustomobject]@{
            Name = [string]$item.Name
            Branch = if ($item.Branch) { [string]$item.Branch } else { '-' }
            State = if ($Mode -eq 'Scan') { [string]$item.Classification } else { [string]$item.SyncStatus }
            Ahead = if ($null -ne $item.Ahead) { [string]$item.Ahead } else { '-' }
            Behind = if ($null -ne $item.Behind) { [string]$item.Behind } else { '-' }
            Eligibility = $eligibility
            LastSync = if ($null -ne $lastSync) { $lastSync.Status } else { '-' }
            LastSyncReason = if ($null -ne $lastSync) { $lastSync.Reason } else { '' }
            Commit = if ($item.LastCommitSubject) { [string]$item.LastCommitSubject } else { '-' }
            CommitAt = if ($item.LastCommitAt) { [string]$item.LastCommitAt } else { '-' }
            Reason = $reason
        }
        $rows.Add($row)
    }

    $repositoryGrid.ItemsSource = $rows
    $totalCount.Text = [string]$report.RepositoryCount
    $upToDateCount.Text = [string]$report.Summary.UpToDate
    $attentionCount.Text = [string]$report.Summary.NeedsAttention
    $failedCount.Text = [string]$report.Summary.Failed

    $script:GwmGuiLastScanAvailable = $Mode -eq 'Scan'
    $script:GwmGuiLastReportMode = $Mode
    $syncButton.IsEnabled = $script:GwmGuiLastScanAvailable -and ($null -eq $script:GwmGuiJob)
    $reportButton.IsEnabled = [System.IO.File]::Exists(
        (Get-GwmGuiReportPath -Mode $Mode -Extension 'html')
    )
    $statusText.Text = "{0} completed at {1}" -f $Mode, $report.GeneratedAt
    Update-GwmGuiHistory
}

function Start-GwmGuiOperation {
    param(
        [ValidateSet('Scan', 'Sync')][string]$Mode
    )

    if ($null -ne $script:GwmGuiJob) {
        return
    }

    if ($Mode -eq 'Sync') {
        if (-not $script:GwmGuiLastScanAvailable) {
            [System.Windows.MessageBox]::Show(
                'Run Scan first and review the current repository state.',
                'Scan required'
            ) | Out-Null
            return
        }

        $message = "Sync will process all repositories in this workspace ({0}). Only safe fast-forward updates will be applied. Dirty, ahead, diverged, detached, or ambiguous repositories will be skipped." -f $totalCount.Text
        $message += [Environment]::NewLine + [Environment]::NewLine
        $message += 'No merge, rebase, reset, clean, stash, commit, or push will be performed.'
        $message += [Environment]::NewLine + [Environment]::NewLine + 'Continue?'
        $answer = [System.Windows.MessageBox]::Show(
            $message,
            'Confirm Sync',
            [System.Windows.MessageBoxButton]::YesNo,
            [System.Windows.MessageBoxImage]::Warning
        )
        if ($answer -ne [System.Windows.MessageBoxResult]::Yes) {
            return
        }
    }

    try {
        $startedAt = [DateTimeOffset]::Now
        $reportSnapshot = Get-GwmGuiReportSnapshot -Path (Get-GwmGuiReportPath -Mode $Mode)
        $refreshSnapshot = if ($Mode -eq 'Sync') {
            Get-GwmGuiReportSnapshot -Path (Get-GwmGuiReportPath -Mode 'Scan')
        }
        else {
            $null
        }
        $script:GwmGuiOperationContext = [pscustomobject]@{
            Mode = $Mode
            StartedAt = $startedAt
            ReportSnapshot = $reportSnapshot
            RefreshSnapshot = $refreshSnapshot
        }
    }
    catch {
        [System.Windows.MessageBox]::Show(
            ("Unable to establish report baseline: {0}" -f $_.Exception.Message),
            'Unable to start operation'
        ) | Out-Null
        return
    }

    $script:GwmGuiLastScanAvailable = $false
    Set-GwmGuiBusy -Busy $true -Message ("{0} running..." -f $Mode)
    $projectRoot = $script:GwmGuiRoot

    $script:GwmGuiJob = Start-Job -ArgumentList $projectRoot, $Mode -ScriptBlock {
        param(
            [string]$Root,
            [string]$Operation
        )

        function Invoke-GwmGuiChildProcess {
            param(
                [string]$Project,
                [string]$RunMode
            )

            $entryPoint = Join-Path $Project 'scripts\GWM.ps1'
            $powerShellExe = Join-Path $PSHOME 'powershell.exe'
            $token = [guid]::NewGuid().ToString('N')
            $stdoutPath = Join-Path $env:TEMP ('gwm-gui-' + $token + '.out')
            $stderrPath = Join-Path $env:TEMP ('gwm-gui-' + $token + '.err')
            $escapedEntryPoint = $entryPoint.Replace("'", "''")
            $escapedProjectRoot = $Project.Replace("'", "''")
            $command = '[Console]::OutputEncoding = New-Object System.Text.UTF8Encoding -ArgumentList $false; & ''{0}'' -ProjectRoot ''{1}'' -Mode ''{2}''; exit $LASTEXITCODE' -f $escapedEntryPoint, $escapedProjectRoot, $RunMode
            $encodedCommand = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($command))

            try {
                $process = Start-Process -FilePath $powerShellExe -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-EncodedCommand', $encodedCommand) -Wait -PassThru -WindowStyle Hidden -RedirectStandardOutput $stdoutPath -RedirectStandardError $stderrPath
                $stdout = if ([System.IO.File]::Exists($stdoutPath)) {
                    [System.IO.File]::ReadAllText($stdoutPath, [System.Text.Encoding]::UTF8)
                }
                else {
                    ''
                }
                $stderr = if ([System.IO.File]::Exists($stderrPath)) {
                    [System.IO.File]::ReadAllText($stderrPath, [System.Text.Encoding]::UTF8)
                }
                else {
                    ''
                }

                return [pscustomobject]@{
                    ExitCode = [int]$process.ExitCode
                    StandardOutput = $stdout
                    StandardError = $stderr
                }
            }
            catch {
                return [pscustomobject]@{
                    ExitCode = 2
                    StandardOutput = ''
                    StandardError = $_.Exception.Message
                }
            }
            finally {
                foreach ($path in @($stdoutPath, $stderrPath)) {
                    if ([System.IO.File]::Exists($path)) {
                        try {
                            [System.IO.File]::Delete($path)
                        }
                        catch {
                        }
                    }
                }
            }
        }

        $operationResult = Invoke-GwmGuiChildProcess -Project $Root -RunMode $Operation
        $refreshResult = $null
        if ($Operation -eq 'Sync' -and $operationResult.ExitCode -lt 2) {
            $refreshResult = Invoke-GwmGuiChildProcess -Project $Root -RunMode 'Scan'
        }

        [pscustomobject]@{
            Mode = $Operation
            ExitCode = $operationResult.ExitCode
            StandardOutput = $operationResult.StandardOutput
            StandardError = $operationResult.StandardError
            RefreshExitCode = if ($null -ne $refreshResult) { $refreshResult.ExitCode } else { $null }
            RefreshStandardError = if ($null -ne $refreshResult) { $refreshResult.StandardError } else { '' }
        }
    }

    $script:GwmGuiTimer.Start()
}

$script:GwmGuiTimer = New-Object System.Windows.Threading.DispatcherTimer
$script:GwmGuiTimer.Interval = [TimeSpan]::FromMilliseconds(500)
$script:GwmGuiTimer.Add_Tick({
    if ($null -eq $script:GwmGuiJob) {
        $script:GwmGuiTimer.Stop()
        return
    }

    $job = Get-Job -Id $script:GwmGuiJob.Id -ErrorAction SilentlyContinue
    if ($null -eq $job -or $job.State -notin @('Completed', 'Failed', 'Stopped')) {
        return
    }

    $results = @(Receive-Job -Job $job -ErrorAction SilentlyContinue | Select-Object -Last 1)
    Remove-Job -Job $job -Force -ErrorAction SilentlyContinue
    $script:GwmGuiJob = $null
    $script:GwmGuiTimer.Stop()
    Set-GwmGuiBusy -Busy $false -Message 'Ready'

    if ($results.Count -eq 0) {
        $script:GwmGuiOperationContext = $null
        [System.Windows.MessageBox]::Show(
            'The operation ended without a result. Run the CLI for diagnostics.',
            'GWM operation'
        ) | Out-Null
        return
    }

    $operation = $results[0]
    $operationContext = $script:GwmGuiOperationContext
    $script:GwmGuiOperationContext = $null
    if ($null -eq $operationContext -or $operationContext.Mode -ne $operation.Mode) {
        [System.Windows.MessageBox]::Show(
            'The operation context is missing or does not match the completed operation. Run Scan again.',
            'GWM operation'
        ) | Out-Null
        return
    }

    if ($operation.ExitCode -ge 2) {
        try {
            Show-GwmGuiReport -Mode $operation.Mode -StartedAt $operationContext.StartedAt -PreviousSnapshot $operationContext.ReportSnapshot
            $script:GwmGuiLastScanAvailable = $false
            $syncButton.IsEnabled = $false
        }
        catch {
            $message = [string]$_.Exception.Message
            if (-not [string]::IsNullOrWhiteSpace([string]$operation.StandardError)) {
                $message += [Environment]::NewLine + [string]$operation.StandardError
            }
            elseif (-not [string]::IsNullOrWhiteSpace([string]$operation.StandardOutput)) {
                $message += [Environment]::NewLine + [string]$operation.StandardOutput
            }
            [System.Windows.MessageBox]::Show($message, 'GWM operation failed') | Out-Null
        }
        Update-GwmGuiHistory
        return
    }

    try {
        if ($operation.Mode -eq 'Sync') {
            if ($null -ne $operation.RefreshExitCode -and $operation.RefreshExitCode -lt 2) {
                Show-GwmGuiReport -Mode 'Sync' -StartedAt $operationContext.StartedAt -PreviousSnapshot $operationContext.ReportSnapshot
                Show-GwmGuiReport -Mode 'Scan' -StartedAt $operationContext.StartedAt -PreviousSnapshot $operationContext.RefreshSnapshot
                $statusText.Text = 'Sync completed; repository state refreshed.'
            }
            else {
                Show-GwmGuiReport -Mode 'Sync' -StartedAt $operationContext.StartedAt -PreviousSnapshot $operationContext.ReportSnapshot
                $script:GwmGuiLastScanAvailable = $false
                $syncButton.IsEnabled = $false
                $statusText.Text = 'Sync completed; follow-up Scan failed. Run Scan before another Sync.'
                if ($operation.RefreshStandardError) {
                    [System.Windows.MessageBox]::Show(
                        [string]$operation.RefreshStandardError,
                        'Follow-up Scan failed'
                    ) | Out-Null
                }
            }
        }
        else {
            Show-GwmGuiReport -Mode 'Scan' -StartedAt $operationContext.StartedAt -PreviousSnapshot $operationContext.ReportSnapshot
        }

        $displayExitCode = if ($operation.Mode -eq 'Sync' -and $null -ne $operation.RefreshExitCode) {
            $operation.RefreshExitCode
        }
        else {
            $operation.ExitCode
        }
        if ($displayExitCode -eq 1) {
            $footerText.Text = 'Completed with repositories requiring attention.'
        }
        else {
            $footerText.Text = 'Operation completed.'
        }
    }
    catch {
        [System.Windows.MessageBox]::Show($_.Exception.Message, 'Unable to load report') | Out-Null
        $statusText.Text = 'Report unavailable'
    }
})

$scanButton.Add_Click({
    Start-GwmGuiOperation -Mode 'Scan'
})
$syncButton.Add_Click({
    Start-GwmGuiOperation -Mode 'Sync'
})
$settingsButton.Add_Click({
    $settingsPath = Join-Path $script:GwmGuiRoot 'config\settings.json'
    if ([System.IO.File]::Exists($settingsPath)) {
        Invoke-Item -LiteralPath $settingsPath
    }
    else {
        [System.Windows.MessageBox]::Show(
            'Run Start-GWM.cmd -Initialize first.',
            'Settings'
        ) | Out-Null
    }
})
$reportButton.Add_Click({
    $reportPath = Get-GwmGuiReportPath -Mode $script:GwmGuiLastReportMode -Extension 'html'
    if ([System.IO.File]::Exists($reportPath)) {
        Invoke-Item -LiteralPath $reportPath
    }
})
$openHistoryButton.Add_Click({
    if ($null -eq $historyList.SelectedItem) {
        return
    }
    $historyDirectory = Join-Path $script:GwmGuiRoot (
        Join-Path $script:GwmGuiConfiguration.Reporting.OutputDirectory 'history'
    )
    $historyPath = Join-Path $historyDirectory ([string]$historyList.SelectedItem)
    if ([System.IO.File]::Exists($historyPath)) {
        Invoke-Item -LiteralPath $historyPath
    }
})
$window.Add_Closing({
    param($sender, $eventArgs)
    if ($null -ne $script:GwmGuiJob) {
        $eventArgs.Cancel = $true
        [System.Windows.MessageBox]::Show(
            'Wait for the current operation to finish before closing GWM.',
            'Operation in progress'
        ) | Out-Null
    }
})

Update-GwmGuiHistory
[void]$window.ShowDialog()
