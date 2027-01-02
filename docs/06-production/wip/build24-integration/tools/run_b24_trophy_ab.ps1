$ErrorActionPreference = 'Continue'
. "C:\Users\Alem\Desktop\Mobilna igra\.claude\worktrees\quizzical-boyd-46890b\scripts\godot-lib.ps1"
$g = Get-GodotConsoleExecutable
$wt = "C:\Users\Alem\Desktop\Mobilna igra\.claude\worktrees\quizzical-boyd-46890b"
$sp = "C:\Users\Alem\AppData\Local\Temp\claude\s\278255353012\scratchpad"
$env:APPDATA = "$sp\appdata_b24"
$shots = "$wt\docs\06-production\build-24\integracija-slike"
$env:MM_OUT = $shots

function Wait-Ram([string]$what) {
    $t0 = Get-Date
    while ($true) {
        $free = [math]::Round((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1MB, 2)
        if ($free -ge 1.0) { Write-Output "[$what] start, $free GB free, waited $([int]((Get-Date) - $t0).TotalSeconds) s"; return }
        if (((Get-Date) - $t0).TotalMinutes -gt 40) { Write-Output "[$what] RAM under 1 GB for 40 min, going on"; return }
        Start-Sleep -Seconds 15
    }
}

function Run-Headless([string]$tag, [string]$script) {
    Wait-Ram $tag
    $log = "$sp\ab_$tag.log"
    & $g --headless --audio-driver Dummy --path "$wt\game" -s "res://scripts/dev/$script" *> $log
    Write-Output "== $tag exit $LASTEXITCODE"
    Select-String -Path $log -Pattern 'FAIL|tagline|OK$|SCRIPT ERROR|Parse Error' | Select-Object -First 12 | ForEach-Object { $_.Line }
}

# A: s popravkom.
Run-Headless "trophy_fixed" "meadow_trophy_smoke.gd"
# B: stari main_menu.gd (vijenac na fiksnih 104) — smoke mora pasti na taglineu.
$mm = "$wt\game\scripts\ui\main_menu.gd"
Copy-Item $mm "$sp\main_menu.fixed.gd" -Force
# main_menu.head.gd je izvučen bajt-tačno (git show u Bashu) prije pokretanja.
Copy-Item "$sp\main_menu.head.gd" $mm -Force
try {
    Run-Headless "trophy_old" "meadow_trophy_smoke.gd"
} finally {
    Copy-Item "$sp\main_menu.fixed.gd" $mm -Force
}
$same = (Get-FileHash $mm).Hash -eq (Get-FileHash "$sp\main_menu.fixed.gd").Hash
Write-Output "main_menu restored: $same"

# Home na 3 omjera (s popravkom).
foreach ($r in @(@{ tag = "home_16x9"; res = "506x900" }, @{ tag = "home_19.5x9"; res = "415x900" }, @{ tag = "home_21x9"; res = "386x900" })) {
    Wait-Ram $r.tag
    $env:MM_TAG = $r.tag
    $log = "$sp\cap2_$($r.tag).log"
    & $g --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 --resolution $r.res --path "$wt\game" -s "res://scripts/dev/build24_home_capture.gd" *> $log
    Write-Output "== $($r.tag) exit $LASTEXITCODE"
    Select-String -Path $log -Pattern 'FAIL|OVERLAP|NOTE|reasons|tab \d dot|visible:|OK$|SCRIPT ERROR|Parse Error' | ForEach-Object { $_.Line }
}
Write-Output "ALL DONE"
