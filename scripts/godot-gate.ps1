# Kapija čuvara laptopa za Godot koji pokreću skripte (env MM_GODOT_GATE = putanja do state.json čuvara,
# npr. C:\Users\Alem\mm-watchdog\state.json). Bez env-a kapije nema (drugi računar, CI) i Godot kreće odmah.
#
#   . "$PSScriptRoot\godot-gate.ps1"
#   $state = Wait-GodotGate "$env:MM_GODOT_GATE" $progressFile   # vraća JSON stanja kad pusti
#
# Kapija je zatvorena kad nešto nije jasno (review N-36): Godot kreće samo kad je stanje pročitano i
# ok_godot = true i niko nije rezervisao laptop (reserved_for prazno). Fajl koji fali, prazan ili pola
# JSON-a (čuvar ga upravo zamjenjuje) znači „čekaj i pokušaj opet", nikad dozvolu.
# Proba: scripts\godot-gate-test.ps1

# Odluka za jedno čitanje: { Go = $true/$false; Why = razlog čekanja }.
function Test-GodotGateState([string]$Raw) {
    if ("$Raw".Trim() -eq "") { return [pscustomobject]@{ Go = $false; Why = "stanje čuvara nije pročitano (fajl fali ili je prazan)" } }
    try { $st = $Raw | ConvertFrom-Json -ErrorAction Stop } catch { $st = $null }
    if ($null -eq $st) { return [pscustomobject]@{ Go = $false; Why = "stanje čuvara nije ispravan JSON" } }
    # Samo pravi JSON true: PowerShell bi tekst "true" proglasio jednakim $true.
    if (-not ($st.ok_godot -is [bool] -and $st.ok_godot)) {
        return [pscustomobject]@{ Go = $false; Why = "ok_godot nije true" }
    }
    if ($st.PSObject.Properties.Name -contains "reserved_for" -and "$($st.reserved_for)".Trim() -ne "") {
        return [pscustomobject]@{ Go = $false; Why = "laptop je rezervisan za $($st.reserved_for)" }
    }
    return [pscustomobject]@{ Go = $true; Why = "" }
}

# Čeka dok kapija ne pusti; vraća pročitani JSON (za .meta). Bez kapije vraća "" odmah.
function Wait-GodotGate([string]$GateFile, [string]$Progress = "", [int]$MaxWaitSec = 7200, [int]$PollSec = 15) {
    if ("$GateFile" -eq "") { return "" }
    $waited = 0
    $lastWhy = ""
    while ($true) {
        $raw = ""
        try { if (Test-Path -LiteralPath $GateFile) { $raw = (Get-Content -LiteralPath $GateFile -Raw -ErrorAction Stop) } } catch { $raw = "" }
        $d = Test-GodotGateState $raw
        if ($d.Go) { return "$raw".Trim() }
        if ($waited -ge $MaxWaitSec) { throw "Kapija $GateFile ne pušta Godot ni poslije $MaxWaitSec s: $($d.Why). Zadnje stanje: $("$raw".Trim())" }
        if ($Progress -ne "" -and ($d.Why -ne $lastWhy -or $waited % 300 -eq 0)) {
            "$(Get-Date -Format o) čekam kapiju ($GateFile): $($d.Why). $("$raw".Trim())" | Out-File $Progress -Append -Encoding utf8
        }
        $lastWhy = $d.Why
        Start-Sleep -Seconds $PollSec
        $waited += [Math]::Max(1, $PollSec)
    }
}
