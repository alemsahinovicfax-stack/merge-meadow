param([int]$MinFreeMB = 1024)
# Pravilo glavne sesije (2026-12-25): JEDAN vlastiti Godot proces odjednom (skripte idu redom),
# pokreni kad je slobodno >= 1 GB RAM-a bez obzira na druge Godot procese; ispod toga čekaj 2–3 min.
while ($true) {
    $free = [int]((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1024)
    $g = @(Get-Process *godot* -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -notmatch 'console' }).Count
    if ($free -ge $MinFreeMB) { Write-Host "[wait] go: free=$free MB (other godot=$g)"; exit 0 }
    Write-Host "[wait] free=$free MB < $MinFreeMB, waiting 150 s"
    Start-Sleep -Seconds 150
}
