# Pravila kapije za izdanje koja ne trebaju Godot (release-check.ps1; proba: release-gate-test.ps1 -Only rules).
#   N-07  zvukovi s "pending" u data\audio\sounds.json (igra ih ne pušta, a idu u AAB)
#   N-31  version code i ime verzije naspram uploadanih i već izgrađenih AAB-ova
#   N-32  veličina AAB-a: granica i rast naspram prošlog builda
#   bina  ocjena smokea bine na pravom rendereru (stage-render-smokes.ps1, review krug 10)
#
#   . "$PSScriptRoot\release\release-rules.ps1"
#
# Istorija AAB-ova koji su prošli kapiju: docs\06-production\release-history.json (kapija dopiše red
# na RELEASE OK; commitaj ga uz red u play-uploads.md). Granice: scripts\release\release-limits.json.
# Veličine su u decimalnim MB (1 MB = 1 000 000 B, kao Play Console); ranije bilješke kapije su
# pisale MiB („69,4 MB" = 72,8 MB).

# ── N-07: zvukovi s "pending" ────────────────────────────────────────────────────────────────────
# Vraća listu "sekcija/id (vrijednost)" za svaki unos s nepraznim poljem "pending", bilo gdje u JSON-u.
function Get-PendingSounds([string]$JsonText) {
    $root = $JsonText | ConvertFrom-Json
    $out = New-Object System.Collections.Generic.List[string]
    $walk = {
        param($node, [string]$path)
        if ($null -eq $node) { return }
        if ($node -is [System.Management.Automation.PSCustomObject]) {
            foreach ($prop in $node.PSObject.Properties) {
                if ($prop.Name -eq "pending") {
                    if ("$($prop.Value)".Trim() -ne "" -and "$($prop.Value)" -ne "False") { $out.Add("$($path.TrimStart('/')) ($($prop.Value))") }
                } else {
                    & $walk $prop.Value "$path/$($prop.Name)"
                }
            }
        } elseif ($node -is [System.Array]) {
            for ($i = 0; $i -lt $node.Count; $i++) { & $walk $node[$i] "$path[$i]" }
        }
    }
    & $walk $root ""
    return ,$out.ToArray()
}

# ── N-31: verzija ────────────────────────────────────────────────────────────────────────────────
# Redovi tablice u play-uploads.md: { Date; Code; Version } (red s tekstom poslije datuma se broji).
function Get-PlayUploads([string]$MdText) {
    $rows = @()
    foreach ($m in [regex]::Matches($MdText, '(?m)^\|\s*(\d{4}-\d{2}-\d{2})[^|\r\n]*\|\s*(\d+)\s*\|(?:\s*([^|\r\n]*?)\s*\|)?')) {
        $rows += [pscustomobject]@{ Date = $m.Groups[1].Value; Code = [int]$m.Groups[2].Value; Version = $m.Groups[3].Value.Trim() }
    }
    return ,$rows
}

# Istorija AAB-ova koji su prošli kapiju: { builds: [ { date, code, version, bytes, sha256, commit, flags } ] }.
function Read-ReleaseHistory([string]$Path) {
    if (-not (Test-Path $Path)) { return ,@() }
    $raw = Get-Content $Path -Raw -Encoding UTF8
    if ("$raw".Trim() -eq "") { return ,@() }
    $obj = $raw | ConvertFrom-Json
    if ($null -eq $obj.builds) { throw "$Path nema niz 'builds'." }
    return ,@($obj.builds)
}

# Dopiše (ili zamijeni, za isti code + commit) red i snimi fajl (UTF-8 bez BOM-a).
function Add-ReleaseHistoryEntry([string]$Path, [pscustomobject]$Entry) {
    $note = "Kapija (scripts\release-check.ps1) dopiše red kad AAB prođe (RELEASE OK). Commitaj ga uz red u play-uploads.md. bytes = tačna veličina AAB-a; MB su decimalni (1 MB = 1 000 000 B)."
    # Prvo u varijablu: Read-ReleaseHistory vraća ,@(...), pa bi ga cijev (Read | Where) dala kao JEDAN
    # objekt (cijeli niz), $_.code bi bio niz i Sort-Object { [int]$_.code } pao na 2+ builda (katalog #539).
    $existing = Read-ReleaseHistory $Path
    $builds = @($existing | Where-Object { -not ($_.code -eq $Entry.code -and $_.commit -eq $Entry.commit) })
    $builds += $Entry
    $builds = @($builds | Sort-Object { [int]$_.code }, { "$($_.date)" })
    $json = ConvertTo-Json -InputObject ([ordered]@{ _napomena = $note; builds = $builds }) -Depth 5
    [IO.File]::WriteAllText($Path, $json + "`n", (New-Object Text.UTF8Encoding($false)))
}

# Šta je ušlo u AAB: kratki hash HEAD-a; uz necommitane izmjene u game\ (ono što ide u paket) još
# "-dirty." + otisak tih izmjena, pa isti necommitani sadržaj daje isti ID, a drugi sadržaj drugi.
# Izmjene van game\ (docs, sama kapija upiše release-history.json) i razlike samo u krajevima redova
# (CRLF / LF poslije Godot importa) se ne broje. "" van git repoa.
function Get-GateCommit([string]$Repo) {
    $old = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
        $h = & git -C $Repo rev-parse --short HEAD 2>$null
        if ($LASTEXITCODE -ne 0 -or -not $h) { return "" }
        $diff = @(& git -C $Repo -c core.safecrlf=false diff --ignore-cr-at-eol HEAD -- game 2>$null)
        if ($LASTEXITCODE -ne 0) { return "" }
        if ($diff.Count -eq 0) { return "$h" }
        $sha = [Security.Cryptography.SHA256]::Create()
        try { $sum = $sha.ComputeHash([Text.Encoding]::UTF8.GetBytes(($diff -join "`n"))) } finally { $sha.Dispose() }
        return "$h-dirty." + (-join ($sum[0..3] | ForEach-Object { $_.ToString("x2") }))
    } catch {
        return ""
    } finally {
        $ErrorActionPreference = $old
    }
}

# Poredi imena verzija po brojevima ("1.1" = "1.1.0" < "1.1.1" < "1.10"). -1, 0 ili 1.
function Compare-VersionName([string]$A, [string]$B) {
    $pa = @([regex]::Matches($A, '\d+') | ForEach-Object { [int]$_.Value })
    $pb = @([regex]::Matches($B, '\d+') | ForEach-Object { [int]$_.Value })
    $n = [math]::Max($pa.Count, $pb.Count)
    for ($i = 0; $i -lt $n; $i++) {
        $x = if ($i -lt $pa.Count) { $pa[$i] } else { 0 }
        $y = if ($i -lt $pb.Count) { $pb[$i] } else { 0 }
        if ($x -lt $y) { return -1 }
        if ($x -gt $y) { return 1 }
    }
    return 0
}

# Pravila (review N-31): code veći od svakog uploadanog i od svakog AAB-a koji je već prošao kapiju
# iz drugog commita (taj AAB je možda na Playu: interni test je upload); isti commit = ponovljena
# kapija, smije. Ime verzije veće od imena najnovijeg uploadanog / izgrađenog builda (isto ime za
# drugi code pada - igrači u Playu vide samo ime).
# Vraća { Fail = "" ili poruka; Line = ispis }.
function Test-ReleaseVersion([int]$Code, [string]$VersionName, $Uploads, $History, [string]$Commit) {
    $Uploads = @($Uploads); $History = @($History)
    $lastUp = 0
    foreach ($u in $Uploads) { $lastUp = [math]::Max($lastUp, [int]$u.Code) }
    if ($Code -le $lastUp) {
        return [pscustomobject]@{ Fail = "version/code $Code nije veći od zadnjeg uploadanog ($lastUp, docs\06-production\play-uploads.md). Podigni ga u export_presets.cfg (sva tri Android preseta: Debug, Release AAB, Release APK) i u project.godot."; Line = "" }
    }
    $taken = @($History | Where-Object { [int]$_.code -gt $Code -or ([int]$_.code -eq $Code -and ("$Commit" -eq "" -or "$($_.commit)" -ne $Commit)) } | Sort-Object { [int]$_.code } -Descending)
    if ($taken.Count -gt 0) {
        $t = $taken[0]
        $maxCode = [int]$t.code
        return [pscustomobject]@{ Fail = "version/code $Code je već dobio AAB koji je prošao kapiju: code $($t.code), verzija $($t.version), $($t.date), commit $($t.commit) (docs\06-production\release-history.json). Taj AAB je možda na Playu - podigni code iznad $maxCode (sva tri Android preseta i project.godot)."; Line = "" }
    }
    # Najnoviji build prije ovoga: uploadan (tablica) ili izgrađen kroz kapiju (istorija), po code-u.
    $prev = @(@($Uploads | ForEach-Object { [pscustomobject]@{ Code = [int]$_.Code; Version = "$($_.Version)"; From = "play-uploads.md" } }) +
        @($History | Where-Object { [int]$_.code -lt $Code } | ForEach-Object { [pscustomobject]@{ Code = [int]$_.code; Version = "$($_.version)"; From = "release-history.json" } }) |
        Where-Object { $_.Version -ne "" } | Sort-Object Code -Descending)
    if ($prev.Count -gt 0) {
        $p = $prev[0]
        $cmp = Compare-VersionName $VersionName $p.Version
        if ($cmp -lt 0) {
            return [pscustomobject]@{ Fail = "ime verzije '$VersionName' je manje od '$($p.Version)' (code $($p.Code), $($p.From)). Podigni version/name u tri Android preseta i config/version u project.godot."; Line = "" }
        }
        if ($cmp -eq 0) {
            return [pscustomobject]@{ Fail = "ime verzije '$VersionName' je isto kao kod code $($p.Code) ($($p.From)). Igrači u Playu vide samo ime - podigni version/name (npr. '$VersionName' -> sljedeće) u tri Android preseta i config/version u project.godot."; Line = "" }
        }
        return [pscustomobject]@{ Fail = ""; Line = "verzija $VersionName, code $Code (zadnji uploadan: $lastUp; prethodni build: code $($p.Code) / $($p.Version), $($p.From))" }
    }
    return [pscustomobject]@{ Fail = ""; Line = "verzija $VersionName, code $Code (zadnji uploadan: $lastUp)" }
}

# ── N-32: veličina AAB-a ─────────────────────────────────────────────────────────────────────────
function Get-ReleaseLimits([string]$Path) {
    if (-not (Test-Path $Path)) { throw "Nema $Path (granice kapije)." }
    $l = Get-Content $Path -Raw -Encoding UTF8 | ConvertFrom-Json
    if (-not ($l.aab_max_mb -gt 0)) { throw "$Path`: aab_max_mb mora biti broj > 0." }
    if (-not ($l.aab_warn_growth_pct -gt 0)) { throw "$Path`: aab_warn_growth_pct mora biti broj > 0." }
    return $l
}

function Format-Mb([double]$Bytes) { return ([math]::Round($Bytes / 1e6, 1)).ToString("0.0", [Globalization.CultureInfo]::InvariantCulture) }

# Pada iznad aab_max_mb; upozori kad AAB naraste više od aab_warn_growth_pct % od prethodnog builda
# (najveći code ispod ovog u istoriji). Vraća { Fail; Warn; Line }.
function Test-AabSize([long]$Bytes, $Limits, $History, [int]$Code) {
    $mb = $Bytes / 1e6
    $limit = [double]$Limits.aab_max_mb
    $line = "AAB $(Format-Mb $Bytes) MB ($Bytes B), granica $limit MB"
    if ($mb -gt $limit) {
        return [pscustomobject]@{ Fail = "AAB ima $(Format-Mb $Bytes) MB, a granica je $limit MB (scripts\release\release-limits.json: $($Limits.aab_max_mb_razlog)). Smanji paket (art, zvuk, exclude_filter) ili svjesno podigni granicu u tom fajlu."; Warn = ""; Line = $line }
    }
    $prev = @(@($History) | Where-Object { [int]$_.code -lt $Code -and [long]$_.bytes -gt 0 } | Sort-Object { [int]$_.code } -Descending)
    if ($prev.Count -eq 0) {
        return [pscustomobject]@{ Fail = ""; Warn = ""; Line = "$line; prethodni build: nema veličine u release-history.json" }
    }
    $p = $prev[0]
    $growth = ($Bytes - [double]$p.bytes) / [double]$p.bytes * 100.0
    $gtxt = ([math]::Round($growth, 1)).ToString("+0.0;-0.0;0.0", [Globalization.CultureInfo]::InvariantCulture)
    $line = "$line; prethodni build code $($p.code): $(Format-Mb $p.bytes) MB ($gtxt %)"
    $warn = ""
    if ($growth -gt [double]$Limits.aab_warn_growth_pct) {
        $warn = "AAB je narastao $gtxt % od builda code $($p.code) ($(Format-Mb $p.bytes) -> $(Format-Mb $Bytes) MB; upozorenje iznad $($Limits.aab_warn_growth_pct) %). Provjeri šta je ušlo (art, zvuk, biblioteke) prije uploada."
    }
    return [pscustomobject]@{ Fail = ""; Warn = $warn; Line = $line }
}

# ── Bina na pravom rendereru (review krug 10, 2027-01-02) ─────────────────
# Ocjena jednog pokretanja smokea bine u prozoru (scripts\stage-render-smokes.ps1). Vraća { Ok; Why }.
# Redom: ubijen (cap / timeout), tekstura iz niti bez teksture ("t" is null), pad Godota, exit kod,
# greška skripte, bina s 0 dijelova, bez OK linije, a smoke dijelova mora javiti put s niti.
function Test-StageRenderOutput([string]$Name, [string]$Text, [int]$ExitCode, [bool]$TimedOut = $false, [bool]$Capped = $false, [int]$CapMB = 50) {
    $why = ""
    $partsZero = [regex]::Matches($Text, '(?m)^' + [regex]::Escape($Name) + ':.*\bparts 0\b').Count -gt 0
    if ($Capped) { $why = "izlaz preko $CapMB MB, proces ubijen" }
    elseif ($TimedOut) { $why = "timeout, proces ubijen" }
    elseif ($Text -match 'Parameter "t" is null') { $why = 'Parameter "t" is null (tekstura iz niti)' }
    elseif ($Text -match 'CrashHandlerException|Program crashed|Segmentation fault|signal 11') { $why = "pad Godota" }
    elseif ($ExitCode -ne 0) { $why = "exit $ExitCode" }
    elseif ($Text -match 'SCRIPT ERROR|Parse Error') { $why = "greška skripte" }
    elseif ($partsZero) { $why = "prazna bina (0 dijelova)" }
    elseif ($Text -notmatch ('(?m)^(' + [regex]::Escape($Name) + '|' + [regex]::Escape(($Name -replace '_', ' ')) + ') OK\s*$')) { $why = "nema linije '$Name OK'" }
    elseif ($Name -eq "looks_wardrobe_stage_parts_smoke" -and $Text -notmatch 'stage art PriorityLoad thread job') { $why = "bina nije išla putem s niti (PriorityLoad) - telefonski put nije provjeren" }
    return [pscustomobject]@{ Ok = ($why -eq ""); Why = $why }
}
