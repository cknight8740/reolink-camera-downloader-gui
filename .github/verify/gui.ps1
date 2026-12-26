$p="$HOME\ReolinkDownloader\CameraDownloader.ps1"
$want="`$CameraIPs = @('192.168.1.50')"
$t=[IO.File]::ReadAllText($p); $old="`$CameraIPs = @('192.168.1.101','192.168.1.102','192.168.1.103')"
if (!$t.Contains($old)) { throw 'the line in step 4 is not in the script' }
[IO.File]::WriteAllText($p,$t.Replace($old,$want),(New-Object Text.UTF8Encoding $true))
$env:Path=[Environment]::GetEnvironmentVariable('Path','Machine')+';'+[Environment]::GetEnvironmentVariable('Path','User')
Get-Command reolink-downloader.exe | Select-Object -Expand Source
Write-Host '--- without the bypass:'
cmd /c "powershell.exe -NoProfile -ExecutionPolicy Restricted -File `"$p`" 2>&1" | Select-Object -First 3
$b=(python .github/verify/x.py README.md '### Step 5' 0) -join "`r`n"; Write-Host "--- $b"
$f="$env:TEMP\s5.ps1"; Set-Content $f $b
$o=Start-Process powershell.exe -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File',$f -PassThru
$w=$null; for ($i=0;$i -lt 40 -and !$w;$i++) { Start-Sleep 1; $w=Get-Process powershell | Where-Object MainWindowTitle -like 'Reolink Camera*' }
Get-Process powershell | Select-Object Id,MainWindowTitle | Out-String
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
try { $r=[Windows.Forms.Screen]::PrimaryScreen.Bounds; $bm=New-Object Drawing.Bitmap $r.Width,$r.Height; [Drawing.Graphics]::FromImage($bm).CopyFromScreen(0,0,0,0,$bm.Size); $bm.Save("$PWD\shot.png") } catch { "no screenshot: $_" }
if (!$w) { throw 'window did not open' }
"WINDOW OPENED: $($w.MainWindowTitle)"; $w | Stop-Process -Force
exit 0
