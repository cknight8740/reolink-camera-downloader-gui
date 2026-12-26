# Runs one README block in a brand-new Windows PowerShell with the PATH a new window would have.
param($Heading,[int]$N,[string]$From='',[string]$To='')
$b=(python .github/verify/x.py README.md $Heading $N) -join "`r`n"
if ($From) { if (!$b.Contains($From)) { throw "no $From" }; $b=$b.Replace($From,$To) }
Write-Host "----- $Heading [$N]"; Write-Host $b; Write-Host "-----"
$env:Path=[Environment]::GetEnvironmentVariable('Path','Machine')+';'+[Environment]::GetEnvironmentVariable('Path','User')
$f="$env:TEMP\block.ps1"; Set-Content $f $b -Encoding UTF8
if ($env:BLOCK_CWD) { cd (Join-Path $HOME $env:BLOCK_CWD) }
powershell.exe -NoProfile -ExecutionPolicy Bypass -File $f 2>&1 | ForEach-Object { "$_" } | Select-Object -Last 45
Write-Host "exit $LASTEXITCODE"; $global:LASTEXITCODE=0
