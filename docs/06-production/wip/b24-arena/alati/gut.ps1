param([string]$Tag = "gut")
$s = "C:\Users\Alem\AppData\Local\Temp\claude\s\876434688425\scratchpad"
$wt = "C:\Users\Alem\Desktop\Mobilna igra\.claude\worktrees\b24-arena-c9892b"
& "$s\wait_godot.ps1"
$appdata = "$s\appdata_$Tag"
if (Test-Path $appdata) { Remove-Item -Recurse -Force $appdata }
New-Item -ItemType Directory -Force "$appdata\Godot\app_userdata\Merge Meadow" | Out-Null
$env:APPDATA = $appdata
# cmd preusmjeri na nivou OS-a: stderr Godota ne postane PowerShell greška (gut-run ima ErrorAction Stop).
& cmd.exe /c "powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$wt\scripts\gut-run.ps1`" > `"$s\$Tag.log`" 2>&1"
Write-Host "[gut] $Tag exit $LASTEXITCODE"
Select-String -Path "$s\$Tag.log" -Pattern "^Tests|^Passing|^Failing|failing tests|Parse Error|SCRIPT ERROR" | Select-Object -First 30 | ForEach-Object { Write-Host $_.Line }
