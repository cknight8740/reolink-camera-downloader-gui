# Requires Windows PowerShell 5.1 and reolink-downloader installed for this user.

# Camera inventory: edit these addresses to match your environment.
$CameraIPs = @('192.168.1.101','192.168.1.102','192.168.1.103')

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()
$f = New-Object Windows.Forms.Form
$f.Text = 'Reolink Camera Bulk Downloader v3'
$f.AutoScaleMode = 'None'
$f.Font = New-Object Drawing.Font('Segoe UI',10)
$f.StartPosition = 'CenterScreen'
$f.FormBorderStyle = 'Sizable'
$f.MaximizeBox = $true
$f.AutoScroll = $true
$f.ClientSize = New-Object Drawing.Size(850,790)
$f.MinimumSize = New-Object Drawing.Size(540,420)
$f.SuspendLayout()
$layout = New-Object Windows.Forms.TableLayoutPanel
$layout.Dock = 'Top'; $layout.AutoSize = $true; $layout.AutoSizeMode = 'GrowAndShrink'
$layout.ColumnCount = 2; $layout.RowCount = 0; $layout.Padding = New-Object Windows.Forms.Padding(12)
$layout.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle('Percent',50))) | Out-Null
$layout.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle('Percent',50))) | Out-Null
$f.Controls.Add($layout)
function New-Control($type,$text) {
    $c = New-Object "System.Windows.Forms.$type"
    $c.Text=$text; $c.AutoSize=$true
    $c.Margin=New-Object Windows.Forms.Padding(5)
    return $c
}
function Add-Row($left,$right=$null) {
    $index=$layout.RowCount; $layout.RowCount++
    $layout.RowStyles.Add((New-Object Windows.Forms.RowStyle('AutoSize'))) | Out-Null
    $left.Dock='Fill'; $layout.Controls.Add($left,0,$index)
    if ($null -eq $right) { $layout.SetColumnSpan($left,2) }
    else { $right.Dock='Fill'; $layout.Controls.Add($right,1,$index) }
}
function New-Flow {
    $panel=New-Object Windows.Forms.FlowLayoutPanel
    $panel.AutoSize=$true; $panel.AutoSizeMode='GrowAndShrink'; $panel.WrapContents=$true
    return $panel
}
function New-Button($text) {
    $b=New-Control Button $text; $b.MinimumSize=New-Object Drawing.Size(115,34); return $b
}
Add-Row (New-Control Label 'Select cameras')
$cameraPanel=New-Flow; $checks=@()
foreach ($ip in $CameraIPs) {
    $c=New-Control CheckBox $ip; $c.Checked=$true; $cameraPanel.Controls.Add($c); $checks += $c
}
Add-Row $cameraPanel
Add-Row (New-Control Label 'Start date') (New-Control Label 'End date (inclusive)')
$start=New-Control DateTimePicker ''; $end=New-Control DateTimePicker ''
foreach ($d in @($start,$end)) { $d.Format='Custom'; $d.CustomFormat='yyyy-MM-dd' }
$start.Value=(Get-Date).Date.AddDays(-1); $end.Value=(Get-Date).Date
Add-Row $start $end
Add-Row (New-Control Label 'Username') (New-Control Label 'Password')
$user=New-Control TextBox ''; $pass=New-Control TextBox ''; $pass.UseSystemPasswordChar=$true
Add-Row $user $pass
Add-Row (New-Control Label 'Destination (separate folder per camera)')
$dest=New-Control TextBox 'C:\CameraFTP'; $browse=New-Button 'Browse...'
Add-Row $dest $browse
$buttons=New-Flow; $go=New-Button 'Download'; $open=New-Button 'Open folder'; $cancel=New-Button 'Cancel All'; $cancel.Enabled=$false
foreach ($button in @($go,$open,$cancel)) { $buttons.Controls.Add($button) }
Add-Row $buttons
$status=New-Control Label 'Ready'; Add-Row $status
$bar=New-Object Windows.Forms.ProgressBar; $bar.Height=18; Add-Row $bar
$script:rows=@()
foreach ($ip in $CameraIPs) {
    $label=New-Control Label "$ip - Ready"; $folderButton=New-Button 'Open folder'; $folderButton.Tag=$ip
    $folderButton.Add_Click({ param($sender,$e)
        Open-Folder $sender.Tag 'Folder does not exist yet.'
    })
    Add-Row $label $folderButton
    $activity=New-Object Windows.Forms.ProgressBar; $activity.Height=16; Add-Row $activity
    $detail=New-Control Label 'No files counted yet'; Add-Row $detail
    $script:rows += [pscustomobject]@{IP=$ip; Label=$label; Bar=$activity; Detail=$detail; Folder=''; Proc=$null; OutTask=$null; ErrTask=$null; OutClosed=$false; ErrClosed=$false; State='Ready'; CancelRequested=$false; CancelledAt=$null; Scan=$null; ScanHandle=$null; ScanFolder=''}
}
Add-Row (New-Control Label 'Download activity')
$log=New-Object Windows.Forms.TextBox
$log.Multiline=$true; $log.ReadOnly=$true; $log.ScrollBars='Both'; $log.WordWrap=$false
$log.Font=New-Object Drawing.Font('Consolas',10); $log.Height=150; $log.MinimumSize=New-Object Drawing.Size(0,150)
Add-Row $log
$f.ResumeLayout($true)
$script:busy=$false; $script:ticks=0; $script:selected=@()
$timer=New-Object Windows.Forms.Timer; $timer.Interval=150
function Log-Line($s) {
    if ($log.TextLength -gt 100000) { $log.Clear() }
    $log.AppendText("$s`r`n")
}
function Quote-Argument([string]$s) {
    return '"' + [regex]::Replace([regex]::Replace($s,'(\\*)"','$1$1\"'),'(\\+)$','$1$1') + '"'
}

function Test-Folder([string]$path) {
    if ([string]::IsNullOrWhiteSpace($path)) { return $false }
    try { return [bool](Test-Path -LiteralPath $path -PathType Container -ErrorAction Stop) } catch { return $false }
}
function Open-Folder([string]$child,[string]$missing) {
    if ([string]::IsNullOrWhiteSpace($dest.Text)) { [Windows.Forms.MessageBox]::Show('Choose a destination folder first.') | Out-Null; return }
    try { $path=[IO.Path]::Combine($dest.Text,$child) } catch { $path='' }
    if (Test-Folder $path) { Invoke-Item -LiteralPath $path }
    else { [Windows.Forms.MessageBox]::Show($missing) | Out-Null }
}

function Set-Busy([bool]$busy) {
    $script:busy=$busy
    foreach ($c in ($checks + @($start,$end,$user,$pass,$dest,$browse,$go))) { $c.Enabled=(!$busy) }
    $cancel.Enabled=$busy
}
function Set-State($r,[string]$state) {
    $r.State=$state; $r.Label.Text="$($r.IP) - $state"
    if ($state -eq 'Downloading') { $r.Bar.Style='Marquee'; $r.Bar.MarqueeAnimationSpeed=30 }
    else { $r.Bar.Style='Blocks'; if ($state -eq 'Completed') { $r.Bar.Value=100 } else { $r.Bar.Value=0 } }
}
# Folder totals are counted on a background thread, one count per camera at a time, so a
# large folder or a slow network drive cannot freeze the window.
$countFiles={
    param($folder)
    if (!(Test-Path -LiteralPath $folder)) { return }
    $m=Get-ChildItem -LiteralPath $folder -File -Recurse -ErrorAction Stop | Measure-Object -Property Length -Sum
    [pscustomobject]@{Count=$m.Count; Bytes=[long]$m.Sum}
}
function Start-Count($r) {
    if (!$r.Folder -or $r.Scan) { return }
    $r.ScanFolder=$r.Folder
    $r.Scan=[PowerShell]::Create().AddScript($countFiles).AddArgument($r.Folder)
    $r.ScanHandle=$r.Scan.BeginInvoke()
}
function Receive-Count($r) {
    if (!$r.Scan -or !$r.ScanHandle.IsCompleted) { return }
    try {
        $m=$r.Scan.EndInvoke($r.ScanHandle) | Select-Object -First 1
        $text=if ($m) { '{0:N0} files in folder | {1:N2} GB on disk' -f $m.Count,($m.Bytes / 1GB) } else { '' }
    } catch { $text='Folder totals temporarily unavailable' }
    $r.Scan.Dispose(); $r.Scan=$null; $r.ScanHandle=$null
    # A count of an earlier destination, or of a camera no longer selected, is out of date.
    if ($text -and $r.ScanFolder -eq $r.Folder -and $r -in $script:selected) { $r.Detail.Text=$text }
}

# The downloader accepts its password only as an argument, which other programs on this PC can
# read. Its own Python can start it instead and add the password after reading it from standard
# input, so it never appears on a command line.
$launchCode="import sys; sys.argv[0]='reolink-downloader'; sys.argv.append('--password=' + sys.stdin.buffer.readline().decode('utf-8-sig').rstrip('\r\n')); from reolink_downloader import main; sys.exit(main())"
function Find-BackendPython([string]$exe) {
    $toolDirs=@($env:UV_TOOL_DIR)
    $uv=Get-Command uv.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($uv) { try { $toolDirs+=(& $uv.Source tool dir 2>$null | Select-Object -First 1) } catch {} }
    $toolDirs+="$env:APPDATA\uv\tools","$env:APPDATA\uv\data\tools"
    $scripts=Split-Path -Parent $exe
    $envs=@($toolDirs | Where-Object { $_ } | ForEach-Object { [IO.Path]::Combine($_,'reolink-downloader') }) + @(Split-Path -Parent $scripts)
    foreach ($dir in $envs) {
        if (!$dir -or !(Test-Folder ([IO.Path]::Combine($dir,'Lib\site-packages\reolink_downloader')))) { continue }
        foreach ($python in @([IO.Path]::Combine($dir,'Scripts\python.exe'),[IO.Path]::Combine($dir,'python.exe'))) {
            if (Test-Path -LiteralPath $python -PathType Leaf) { return $python }
        }
    }
    return $null
}
function Start-Camera($r,$exe,$python,$root,$username,$password,$from,$to) {
    try {
        $r.Folder=Join-Path $root $r.IP
        New-Item -ItemType Directory -Path $r.Folder -Force -ErrorAction Stop | Out-Null
        $argsList=@('--ip',$r.IP,'--username',$username,'--start-time',$from,'--end-time',$to,'--output',$r.Folder)
        $psi=New-Object Diagnostics.ProcessStartInfo
        if ($python) { $psi.FileName=$python; $argsList=@('-P','-c',$launchCode)+$argsList; $psi.RedirectStandardInput=$true }
        else { $psi.FileName=$exe; $argsList+=@('--password',$password) }
        $psi.Arguments=(($argsList | ForEach-Object { Quote-Argument $_ }) -join ' ')
        $psi.WorkingDirectory=$r.Folder
        $psi.UseShellExecute=$false; $psi.CreateNoWindow=$true
        $psi.RedirectStandardOutput=$true; $psi.RedirectStandardError=$true
        $psi.EnvironmentVariables['PYTHONUNBUFFERED']='1'
        $r.Proc=New-Object Diagnostics.Process; $r.Proc.StartInfo=$psi
        if (!$r.Proc.Start()) { throw 'Could not start downloader.' }
        if ($python) {
            $bytes=[Text.Encoding]::UTF8.GetBytes("$password`n")
            $r.Proc.StandardInput.BaseStream.Write($bytes,0,$bytes.Length); $r.Proc.StandardInput.Close()
        }
        $r.OutClosed=$false; $r.ErrClosed=$false
        $r.OutTask=$r.Proc.StandardOutput.ReadLineAsync(); $r.ErrTask=$r.Proc.StandardError.ReadLineAsync()
        Set-State $r 'Downloading'; Log-Line "[$($r.IP)] Started -> $($r.Folder)"
    } catch {
        if ($r.Proc) { try { if (!$r.Proc.HasExited) { $r.Proc.Kill() } } catch {}; $r.Proc.Dispose(); $r.Proc=$null }
        Set-State $r 'Failed'; Log-Line "[$($r.IP)] Could not start downloader or create folder."
    }
}
function Stop-Tree($proc) {
    $taskkill="$env:SystemRoot\System32\taskkill.exe"
    if (!$proc.HasExited) {
        # uv launchers may spawn a child Python process; terminate the tree.
        & $taskkill /PID $proc.Id /T /F 2>&1 | Out-Null
        if (!$proc.HasExited) { $proc.Kill() }
        return
    }
    # The launcher is gone but something it started still holds its output open. Windows reuses
    # process IDs, so only processes started while the launcher was running are stopped.
    Get-CimInstance Win32_Process -Filter "ParentProcessId=$($proc.Id)" -ErrorAction Stop |
        Where-Object { $_.CreationDate -ge $proc.StartTime.AddSeconds(-1) -and $_.CreationDate -le $proc.ExitTime.AddSeconds(1) } |
        ForEach-Object { & $taskkill /PID $_.ProcessId /T /F 2>&1 | Out-Null }
}
function Stop-Downloads {
    foreach ($r in $script:selected) {
        if (!$r.Proc) { continue }
        $r.CancelRequested=$true
        if (!$r.CancelledAt) { $r.CancelledAt=Get-Date }
        try { Stop-Tree $r.Proc }
        catch { Log-Line "[$($r.IP)] Cancellation failed. Press Cancel All to try again." }
    }
}
$cancel.Add_Click({
    if ([Windows.Forms.MessageBox]::Show('Stop all active downloads? Partial files may remain.','Cancel downloads','YesNo','Warning') -eq 'Yes') { Stop-Downloads }
})
$timer.Add_Tick({
    $script:ticks++
    foreach ($r in $script:rows) { Receive-Count $r }
    foreach ($r in $script:selected) {
        if (!$r.Proc) { continue }
        for ($n=0; $n -lt 60 -and !$r.OutClosed -and $r.OutTask.IsCompleted; $n++) {
            try { $line=$r.OutTask.GetAwaiter().GetResult(); if ($null -eq $line) { $r.OutClosed=$true } else { Log-Line "[$($r.IP)] $line"; $r.OutTask=$r.Proc.StandardOutput.ReadLineAsync() } } catch { $r.OutClosed=$true }
        }
        for ($n=0; $n -lt 60 -and !$r.ErrClosed -and $r.ErrTask.IsCompleted; $n++) {
            try { $line=$r.ErrTask.GetAwaiter().GetResult(); if ($null -eq $line) { $r.ErrClosed=$true } else { Log-Line "[$($r.IP)] $line"; $r.ErrTask=$r.Proc.StandardError.ReadLineAsync() } } catch { $r.ErrClosed=$true }
        }
        if ($script:ticks % 40 -eq 0) { Start-Count $r }
        # After a cancel, don't wait more than a few seconds for output that never ends.
        if ($r.Proc.HasExited -and $r.CancelledAt -and ((Get-Date)-$r.CancelledAt).TotalSeconds -gt 5 -and !($r.OutClosed -and $r.ErrClosed)) {
            $r.OutClosed=$true; $r.ErrClosed=$true
            Log-Line "[$($r.IP)] Stopped waiting for output. A process started by the downloader may still be running; check Task Manager."
        }
        if ($r.Proc.HasExited -and $r.OutClosed -and $r.ErrClosed) {
            $code=$r.Proc.ExitCode; $r.Proc.Dispose(); $r.Proc=$null
            if ($r.CancelRequested) { Set-State $r 'Cancelled' }
            elseif ($code -eq 0) { Set-State $r 'Completed' }
            else { Set-State $r "Failed ($code)" }
            Start-Count $r; Log-Line "[$($r.IP)] $($r.State)"
        }
    }
    $running=@($script:selected | Where-Object { $_.Proc }).Count
    if (!$script:busy) {
        # Finished; only the last folder counts were still running.
        if (!@($script:rows | Where-Object { $_.Scan }).Count) { $timer.Stop() }
        return
    }
    $bar.Value=$script:selected.Count-$running
    $status.Text="Active downloads: $running of $($script:selected.Count)"
    if ($running -eq 0) {
        Set-Busy $false
        $ok=@($script:selected | Where-Object State -eq 'Completed').Count
        $stopped=@($script:selected | Where-Object State -eq 'Cancelled').Count
        $failed=$script:selected.Count-$ok-$stopped
        $status.Text="Finished: $ok completed, $failed failed, $stopped cancelled"
        Log-Line $status.Text
    }
})
$browse.Add_Click({
    $dlg=New-Object Windows.Forms.FolderBrowserDialog
    if (Test-Folder $dest.Text) { $dlg.SelectedPath=$dest.Text }
    if ($dlg.ShowDialog($f) -eq 'OK') { $dest.Text=$dlg.SelectedPath }; $dlg.Dispose()
})
$open.Add_Click({
    Open-Folder '' 'The destination does not exist yet.'
})

$go.Add_Click({
    $selectedIPs=@($checks | Where-Object Checked | ForEach-Object Text)
    if (!$selectedIPs.Count -or !$user.Text.Trim() -or !$pass.Text -or !$dest.Text.Trim() -or $start.Value.Date -gt $end.Value.Date) { [Windows.Forms.MessageBox]::Show('Select a camera, enter credentials and destination, and choose a valid date range.') | Out-Null; return }
    $cmd=Get-Command reolink-downloader.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (!$cmd) { [Windows.Forms.MessageBox]::Show('reolink-downloader.exe not found on PATH. Run as the user who installed it and restart PowerShell.') | Out-Null; return }
    try { $root=[IO.Path]::GetFullPath($dest.Text); New-Item -ItemType Directory -Path $root -Force -ErrorAction Stop | Out-Null; $dest.Text=$root } catch { [Windows.Forms.MessageBox]::Show('Cannot create destination folder.') | Out-Null; return }
    $script:selected=@($script:rows | Where-Object { $_.IP -in $selectedIPs })
    foreach ($r in $script:rows) { Set-State $r 'Not selected'; $r.Detail.Text=''; $r.CancelRequested=$false; $r.CancelledAt=$null }
    $from=$start.Value.ToString('yyyy-MM-dd')+' 00:00:00'; $to=$end.Value.ToString('yyyy-MM-dd')+' 23:59:59'
    $bar.Value=0; $bar.Maximum=$script:selected.Count; $log.Clear(); Set-Busy $true; $script:ticks=0
    $python=Find-BackendPython $cmd.Source
    if (!$python) { Log-Line "Note: the downloader's Python was not found, so the password is passed on its command line, where other programs on this PC can read it while the download runs." }
    foreach ($r in $script:selected) { Start-Camera $r $cmd.Source $python $root $user.Text.Trim() $pass.Text $from $to }
    $pass.Clear(); $timer.Start()
})
$f.Add_FormClosing({ param($sender,$e) if ($script:busy) { $e.Cancel=$true; [Windows.Forms.MessageBox]::Show('Cancel active downloads or wait for them to finish before closing.') | Out-Null } })
[void]$f.ShowDialog(); $timer.Dispose(); $f.Dispose()
