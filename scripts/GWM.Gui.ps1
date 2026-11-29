# Optional WPF interface for GWM. Keep this source ASCII-only for Windows PowerShell 5.1.
[CmdletBinding()]
param([string]$ProjectRoot)
$ErrorActionPreference='Stop'
$script:Root=if([string]::IsNullOrWhiteSpace($ProjectRoot)){Split-Path -Parent $PSScriptRoot}else{[IO.Path]::GetFullPath($ProjectRoot)}
$script:Job=$null
$script:Scanned=$false
$script:ReportMode='Scan'
$script:LastSyncResults=@{}
try{
 Add-Type -AssemblyName PresentationFramework
 Add-Type -AssemblyName PresentationCore
 Add-Type -AssemblyName WindowsBase
 Import-Module (Join-Path $PSScriptRoot '..\src\GWM.Core.psm1') -Force
 $script:Config=Get-GwmConfiguration -ProjectRoot $script:Root
}catch{
 [System.Windows.MessageBox]::Show(("GWM startup failed: "+$_.Exception.Message),"Git Workspace Manager")|Out-Null
 exit 2
}
$xaml=@'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="Git Workspace Manager" Height="760" Width="1200" MinHeight="620" MinWidth="950" WindowStartupLocation="CenterScreen" Background="#F3F5F8" FontFamily="Segoe UI">
<Grid Margin="20"><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="125"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
<Grid Grid.Row="0" Margin="0,0,0,14"><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><StackPanel><TextBlock Text="Git Workspace Manager" FontSize="25" FontWeight="SemiBold"/><TextBlock Text="Inspect repositories. Synchronize only when explicitly requested." Foreground="#657084" Margin="0,4,0,0"/></StackPanel><StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Center"><Button x:Name="ReportButton" Content="Open report" Padding="12,8" Margin="0,0,8,0"/><Button x:Name="SettingsButton" Content="Settings" Padding="12,8"/></StackPanel></Grid>
<Border Grid.Row="1" Background="White" CornerRadius="8" Padding="14" Margin="0,0,0,12"><StackPanel><TextBlock Text="WORKSPACE" FontSize="10" FontWeight="Bold" Foreground="#657084"/><TextBlock x:Name="Workspace" FontSize="14" FontWeight="SemiBold" Margin="0,4,0,0" TextWrapping="Wrap"/></StackPanel></Border>
<Grid Grid.Row="2" Margin="0,0,0,12"><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="*"/><ColumnDefinition Width="*"/><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
<Border Grid.Column="0" Background="White" CornerRadius="8" Padding="12" Margin="0,0,7,0"><StackPanel><TextBlock Text="Repositories" Foreground="#657084"/><TextBlock x:Name="Total" Text="-" FontSize="24" FontWeight="SemiBold"/></StackPanel></Border>
<Border Grid.Column="1" Background="White" CornerRadius="8" Padding="12" Margin="0,0,7,0"><StackPanel><TextBlock Text="Up to date" Foreground="#657084"/><TextBlock x:Name="UpToDate" Text="-" FontSize="24" FontWeight="SemiBold"/></StackPanel></Border>
<Border Grid.Column="2" Background="White" CornerRadius="8" Padding="12" Margin="0,0,7,0"><StackPanel><TextBlock Text="Attention" Foreground="#657084"/><TextBlock x:Name="Attention" Text="-" FontSize="24" FontWeight="SemiBold"/></StackPanel></Border>
<Border Grid.Column="3" Background="White" CornerRadius="8" Padding="12" Margin="0,0,10,0"><StackPanel><TextBlock Text="Failed" Foreground="#657084"/><TextBlock x:Name="Failed" Text="-" FontSize="24" FontWeight="SemiBold"/></StackPanel></Border>
<StackPanel Grid.Column="4" Orientation="Horizontal" VerticalAlignment="Center"><Button x:Name="Scan" Content="Scan" Padding="18,11" Margin="0,0,8,0" FontWeight="SemiBold"/><Button x:Name="Sync" Content="Sync..." Padding="18,11" FontWeight="SemiBold" IsEnabled="False"/></StackPanel></Grid>
<Border Grid.Row="3" Background="White" CornerRadius="8" Padding="10"><Grid><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions><DockPanel Margin="3,2,3,9"><TextBlock Text="Repositories" FontSize="16" FontWeight="SemiBold"/><TextBlock x:Name="Status" Text="Run Scan to inspect this workspace." Foreground="#657084" HorizontalAlignment="Right"/></DockPanel>
<DataGrid x:Name="Repos" Grid.Row="1" AutoGenerateColumns="False" IsReadOnly="True" CanUserAddRows="False" CanUserDeleteRows="False" HeadersVisibility="Column" GridLinesVisibility="Horizontal" RowHeaderWidth="0" AlternatingRowBackground="#F7F9FB" BorderThickness="0"><DataGrid.Columns>
<DataGridTextColumn Header="Repository" Binding="{Binding Name}" Width="130"/><DataGridTextColumn Header="Branch" Binding="{Binding Branch}" Width="100"/><DataGridTextColumn Header="State" Binding="{Binding State}" Width="115"/><DataGridTextColumn Header="Ahead" Binding="{Binding Ahead}" Width="50"/><DataGridTextColumn Header="Behind" Binding="{Binding Behind}" Width="55"/><DataGridTextColumn Header="Sync" Binding="{Binding Eligibility}" Width="85"/><DataGridTextColumn Header="Last Sync" Binding="{Binding LastSync}" Width="105"/><DataGridTextColumn Header="Sync detail" Binding="{Binding LastSyncReason}" Width="2*"/><DataGridTextColumn Header="Last commit" Binding="{Binding Commit}" Width="2*"/><DataGridTextColumn Header="Committed" Binding="{Binding CommitAt}" Width="145"/><DataGridTextColumn Header="Reason" Binding="{Binding Reason}" Width="2*"/>
</DataGrid.Columns></DataGrid></Grid></Border>
<Border Grid.Row="4" Background="White" CornerRadius="8" Padding="12" Margin="0,11,0,0"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><StackPanel><TextBlock Text="Recent operation history" FontWeight="SemiBold" Margin="0,0,0,6"/><ListBox x:Name="History" Height="75" BorderThickness="0"/></StackPanel><Button x:Name="OpenHistory" Grid.Column="1" Content="Open selected" Padding="12,8" VerticalAlignment="Center" Margin="12,0,0,0"/></Grid></Border>
<Grid Grid.Row="5" Margin="3,9,3,0"><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><TextBlock x:Name="Footer" Text="Ready" Foreground="#657084" VerticalAlignment="Center"/><TextBlock Grid.Column="1" Text="Scan is read-only. Sync is explicit and fast-forward-only." Foreground="#657084" VerticalAlignment="Center"/></Grid>
</Grid></Window>
'@
try{$reader=New-Object System.Xml.XmlNodeReader ([xml]$xaml);$window=[Windows.Markup.XamlReader]::Load($reader)}catch{[System.Windows.MessageBox]::Show($_.Exception.Message,"GWM GUI")|Out-Null;exit 2}
$workspace=$window.FindName('Workspace');$total=$window.FindName('Total');$upToDate=$window.FindName('UpToDate');$attention=$window.FindName('Attention');$failed=$window.FindName('Failed')
$scan=$window.FindName('Scan');$sync=$window.FindName('Sync');$settings=$window.FindName('SettingsButton');$reportButton=$window.FindName('ReportButton');$repos=$window.FindName('Repos');$history=$window.FindName('History');$openHistory=$window.FindName('OpenHistory');$status=$window.FindName('Status');$footer=$window.FindName('Footer')
$workspace.Text=$script:Config.WorkspaceRoot;$repos.ItemsSource=New-Object 'System.Collections.ObjectModel.ObservableCollection[object]'
function Get-ReportPath {
 param([string]$Mode,[string]$Extension='json')
 Join-Path $script:Root (Join-Path $script:Config.Reporting.OutputDirectory ("latest-{0}.{1}" -f $Mode.ToLowerInvariant(),$Extension))}
function Update-History{
 $history.Items.Clear();if(-not $script:Config.Reporting.KeepHistory){return}
 $dir=Join-Path $script:Root (Join-Path $script:Config.Reporting.OutputDirectory 'history')
 if([IO.Directory]::Exists($dir)){foreach($item in @(Get-ChildItem -LiteralPath $dir -File -Filter 'gwm-*.json'|Sort-Object LastWriteTimeUtc -Descending|Select-Object -First 8)){[void]$history.Items.Add($item.Name)}}
 $openHistory.IsEnabled=$history.Items.Count -gt 0 -and $null -eq $script:Job
}
function Set-Busy {
 param([bool]$Busy,[string]$Message)
 $scan.IsEnabled=-not $Busy;$sync.IsEnabled=(-not $Busy)-and $script:Scanned;$settings.IsEnabled=-not $Busy
 $reportButton.IsEnabled=(-not $Busy)-and [IO.File]::Exists((Get-ReportPath $script:ReportMode 'html'))
 $openHistory.IsEnabled=(-not $Busy)-and $history.Items.Count -gt 0;$status.Text=$Message;$footer.Text=$Message
}
function Show-Report {
 param([string]$Mode)
 $path=Get-ReportPath $Mode
 if(-not [IO.File]::Exists($path)){throw "Expected report not found: $path"}
 $r=ConvertFrom-Json -InputObject ([IO.File]::ReadAllText($path,[Text.Encoding]::UTF8)) -ErrorAction Stop
 if($r.Mode -ne $Mode -or $r.WorkspaceRoot -ne $script:Config.WorkspaceRoot){throw 'Report mode or workspace does not match current configuration.'}
 if($Mode -eq 'Sync'){
  $script:LastSyncResults=@{}
  foreach($syncItem in @($r.Results)){$script:LastSyncResults[[string]$syncItem.Name]=[pscustomobject]@{Status=[string]$syncItem.SyncStatus;Reason=[string]$syncItem.Reason;GeneratedAt=[string]$r.GeneratedAt}}
 }
 $rows=New-Object 'System.Collections.ObjectModel.ObservableCollection[object]'
 foreach($item in @($r.Results)){
  $eligibility=if($item.SyncEligible){'Eligible'}else{'No'}
  $reason=[string]$item.Reason
  if($Mode -eq 'Scan' -and $item.SyncEligibilityReason -and $reason -ne $item.SyncEligibilityReason){$reason=($reason+' | Sync: '+$item.SyncEligibilityReason).Trim(' ','|')}
  $lastSync=if($script:LastSyncResults.ContainsKey([string]$item.Name)){$script:LastSyncResults[[string]$item.Name]}else{$null}
  $rows.Add([pscustomobject]@{Name=[string]$item.Name;Branch=if($item.Branch){$item.Branch}else{'-'};State=if($Mode -eq 'Scan'){$item.Classification}else{$item.SyncStatus};Ahead=if($null -ne $item.Ahead){$item.Ahead}else{'-'};Behind=if($null -ne $item.Behind){$item.Behind}else{'-'};Eligibility=$eligibility;LastSync=if($lastSync){$lastSync.Status}else{'-'};LastSyncReason=if($lastSync){$lastSync.Reason}else{''};Commit=if($item.LastCommitSubject){$item.LastCommitSubject}else{'-'};CommitAt=if($item.LastCommitAt){$item.LastCommitAt}else{'-'};Reason=$reason})
 }
 $repos.ItemsSource=$rows;$total.Text=[string]$r.RepositoryCount;$upToDate.Text=[string]$r.Summary.UpToDate;$attention.Text=[string]$r.Summary.NeedsAttention;$failed.Text=[string]$r.Summary.Failed
 $script:Scanned=$Mode -eq 'Scan';$script:ReportMode=$Mode;$sync.IsEnabled=$script:Scanned -and $null -eq $script:Job
 $reportButton.IsEnabled=[IO.File]::Exists((Get-ReportPath $Mode 'html'));$status.Text=("$Mode completed at "+$r.GeneratedAt);Update-History
}
function Start-Operation {
 param([string]$Mode)
 if($null -ne $script:Job){return}
 if($Mode -eq 'Sync'){
  if(-not $script:Scanned){[System.Windows.MessageBox]::Show('Run Scan first and review the current repository state.','Scan required')|Out-Null;return}
  $message="Sync will process all repositories in this workspace ("+$total.Text+"). Only safe fast-forward updates will be applied. Dirty, ahead, diverged, detached, or ambiguous repositories will be skipped."+[Environment]::NewLine+[Environment]::NewLine+"No merge, rebase, reset, clean, stash, commit, or push will be performed."+[Environment]::NewLine+[Environment]::NewLine+"Continue?"
  $answer=[System.Windows.MessageBox]::Show($message,'Confirm Sync',[System.Windows.MessageBoxButton]::YesNo,[System.Windows.MessageBoxImage]::Warning)
  if($answer -ne [System.Windows.MessageBoxResult]::Yes){return}
 }
 $script:Scanned=$false;$script:Mode=$Mode;Set-Busy $true "$Mode running..."
 $root=$script:Root
 $script:Job=Start-Job -ArgumentList $root,$Mode -ScriptBlock {
  param($Root,$Operation)
  function Invoke-Child {
   param([string]$Project,[string]$RunMode)
   $entry=Join-Path $Project 'scripts\GWM.ps1';$exe=Join-Path $PSHOME 'powershell.exe';$token=[guid]::NewGuid().ToString('N')
   $out=Join-Path $env:TEMP ('gwm-gui-'+$token+'.out');$err=Join-Path $env:TEMP ('gwm-gui-'+$token+'.err')
   $command="[Console]::OutputEncoding = New-Object System.Text.UTF8Encoding -ArgumentList `$false; & '"+$entry.Replace("'","''")+"' -ProjectRoot '"+$Project.Replace("'","''")+"' -Mode '"+$RunMode+"'; exit `$LASTEXITCODE"
   $encoded=[Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($command))
   try{
    $p=Start-Process -FilePath $exe -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-EncodedCommand',$encoded) -Wait -PassThru -WindowStyle Hidden -RedirectStandardOutput $out -RedirectStandardError $err
    [pscustomobject]@{ExitCode=[int]$p.ExitCode;Out=if([IO.File]::Exists($out)){[IO.File]::ReadAllText($out,[Text.Encoding]::UTF8)}else{''};Err=if([IO.File]::Exists($err)){[IO.File]::ReadAllText($err,[Text.Encoding]::UTF8)}else{''}}
   }catch{[pscustomobject]@{ExitCode=2;Out='';Err=$_.Exception.Message}}
   finally{foreach($f in @($out,$err)){if([IO.File]::Exists($f)){try{[IO.File]::Delete($f)}catch{}}}}
  }
  $first=Invoke-Child $Root $Operation;$refresh=$null
  if($Operation -eq 'Sync' -and $first.ExitCode -lt 2){$refresh=Invoke-Child $Root 'Scan'}
  [pscustomobject]@{Mode=$Operation;ExitCode=$first.ExitCode;Out=$first.Out;Err=$first.Err;RefreshExit=if($null -ne $refresh){$refresh.ExitCode}else{$null};RefreshErr=if($null -ne $refresh){$refresh.Err}else{''}}
 }
 $script:Timer.Start()
}
$script:Timer=New-Object System.Windows.Threading.DispatcherTimer;$script:Timer.Interval=[TimeSpan]::FromMilliseconds(500)
$script:Timer.Add_Tick({
 if($null -eq $script:Job){$script:Timer.Stop();return}
 $j=Get-Job -Id $script:Job.Id -ErrorAction SilentlyContinue
 if($null -eq $j -or $j.State -notin @('Completed','Failed','Stopped')){return}
 $result=@(Receive-Job -Job $j -ErrorAction SilentlyContinue|Select-Object -Last 1);Remove-Job -Job $j -Force -ErrorAction SilentlyContinue
 $script:Job=$null;$script:Timer.Stop();Set-Busy $false 'Ready'
 if($result.Count -eq 0){[System.Windows.MessageBox]::Show('The operation ended without a result. Run the CLI for diagnostics.','GWM operation')|Out-Null;return}
 $op=$result[0]
 if($op.ExitCode -ge 2){$msg=[string]$op.Err;if([string]::IsNullOrWhiteSpace($msg)){$msg=[string]$op.Out};[System.Windows.MessageBox]::Show($msg,'GWM operation failed')|Out-Null;$script:Scanned=$false;$sync.IsEnabled=$false;Update-History;return}
 try{
  if($op.Mode -eq 'Sync'){
   if($null -ne $op.RefreshExit -and $op.RefreshExit -lt 2){Show-Report 'Sync';Show-Report 'Scan';$status.Text='Sync completed; repository state refreshed.'}
   else{Show-Report 'Sync';$script:Scanned=$false;$sync.IsEnabled=$false;$status.Text='Sync completed; follow-up Scan failed. Run Scan before another Sync.';if($op.RefreshErr){[System.Windows.MessageBox]::Show([string]$op.RefreshErr,'Follow-up Scan failed')|Out-Null}}
  }else{Show-Report 'Scan'}
  $displayExitCode=if($op.Mode -eq 'Sync' -and $null -ne $op.RefreshExit){$op.RefreshExit}else{$op.ExitCode}
  $footer.Text=if($displayExitCode -eq 1){'Completed with repositories requiring attention.'}else{'Operation completed.'}
 }catch{[System.Windows.MessageBox]::Show($_.Exception.Message,'Unable to load report')|Out-Null;$status.Text='Report unavailable'}
})
$scan.Add_Click({Start-Operation 'Scan'});$sync.Add_Click({Start-Operation 'Sync'})
$settings.Add_Click({$p=Join-Path $script:Root 'config\settings.json';if([IO.File]::Exists($p)){Invoke-Item -LiteralPath $p}else{[System.Windows.MessageBox]::Show('Run Start-GWM.cmd -Initialize first.','Settings')|Out-Null}})
$reportButton.Add_Click({$p=Get-ReportPath $script:ReportMode 'html';if([IO.File]::Exists($p)){Invoke-Item -LiteralPath $p}})
$openHistory.Add_Click({if($null -ne $history.SelectedItem){$dir=Join-Path $script:Root (Join-Path $script:Config.Reporting.OutputDirectory 'history');$p=Join-Path $dir ([string]$history.SelectedItem);if([IO.File]::Exists($p)){Invoke-Item -LiteralPath $p}}})
$window.Add_Closing({param($sender,$e)if($null -ne $script:Job){$e.Cancel=$true;[System.Windows.MessageBox]::Show('Wait for the current operation to finish before closing GWM.','Operation in progress')|Out-Null}})
Update-History
[void]$window.ShowDialog()
