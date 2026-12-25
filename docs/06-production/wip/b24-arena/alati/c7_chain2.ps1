$s = "C:\Users\Alem\AppData\Local\Temp\claude\s\876434688425\scratchpad"
$env:MM_SEC = "4"; $env:MM_ROUNDS = "6"
& "$s\cap.ps1" -Tag c7_bench3 -TimeoutSec 900 -s res://scripts/dev/arena_seed_lean_bench.gd
Select-String -Path "$s\c7_bench3.log" -Pattern "BENCH|SCRIPT ERROR|Parse Error" | ForEach-Object { $_.Line }
Remove-Item Env:MM_SEC, Env:MM_ROUNDS
& "$s\gut.ps1" -Tag c7_gut3
& "$s\gd.ps1" -Tag c7_smoke5 -TimeoutSec 300 --headless -s res://scripts/dev/arena_seed_lean_smoke.gd
Select-String -Path "$s\c7_smoke5.log" -Pattern "arena_seed_lean_smoke|SCRIPT ERROR|Parse Error" | Select-Object -First 20 | ForEach-Object { $_.Line }
& "$s\cap.ps1" -Tag c7_cap2 -TimeoutSec 300 -s res://scripts/dev/arena_seed_lean_capture.gd
Select-String -Path "$s\c7_cap2.log" -Pattern "captured|leaning|OK|SCRIPT ERROR|Parse Error|ERROR" | Select-Object -First 20 | ForEach-Object { $_.Line }
