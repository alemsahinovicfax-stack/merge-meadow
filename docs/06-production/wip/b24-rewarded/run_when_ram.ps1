param(
    [ValidateSet("gut", "smoke")] [string]$Mode = "gut",
    [string]$Arg = "",
    [string]$Log = "",
    [int]$MaxWaitMin = 40
)
# Peer rule: one Godot process per session, start only with >= 1 GB free RAM.
$deadline = (Get-Date).AddMinutes($MaxWaitMin)
while ($true) {
    $free = (Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1KB
    if ($free -ge 1024) { break }
    if ((Get-Date) -gt $deadline) { "GAVE UP: free RAM {0:N0} MB after {1} min" -f $free, $MaxWaitMin; exit 3 }
    Start-Sleep -Seconds 30
}
"start with free RAM {0:N0} MB at {1}" -f $free, (Get-Date -Format HH:mm:ss)
$root = "C:\Users\Alem\Desktop\Mobilna igra\.claude\worktrees\analytics-v2-a41dcb"
$godot = "C:\Users\Alem\Downloads\Godot_v4.7-stable_win64.exe\Godot_v4.7-stable_win64_console.exe"
if ($Mode -eq "gut") {
    $env:APPDATA = "C:\Users\Alem\AppData\Local\Temp\claude\s\453962141814\scratchpad\appdata_gut_j2"
    New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
    $gargs = @("--headless", "--audio-driver", "Dummy", "--rendering-driver", "opengl3", "--path", "$root\game",
        "-s", "res://addons/gut/gut_cmdln.gd", "-gconfig=", "-gdir=res://test/unit", "-gexit")
    if ($Arg) { $gargs += "-gprefix=$Arg" }
    & $godot @gargs *> $Log
    "exit $LASTEXITCODE"
    Select-String -Path $Log -Pattern "^(Scripts|Tests|Passing Tests|Failing Tests|Asserts)\s|\[Failed\]|SCRIPT ERROR|Parse Error" |
        Select-Object -First 40 | ForEach-Object { $_.Line }
} else {
    & powershell -NoProfile -ExecutionPolicy Bypass -File "$root\scripts\smoke-all.ps1" -Workers 1 -CleanSave -Filter $Arg *> $Log
    "exit $LASTEXITCODE"
    Get-Content $Log | Select-Object -Last 40
}
