"""Koliko će ljudi igrati — retencija → DAU (RET-01).

    python scripts/analytics/retention_forecast.py scenarios
    python scripts/analytics/retention_forecast.py scenarios --d1 0.28 --d7 0.07
    python scripts/analytics/retention_forecast.py forecast --d1 0.25 --d7 0.06 --installs 20
    python scripts/analytics/retention_forecast.py forecast --d1 25% --d7 6% --d30 1.5% \\
        --launch 200 --decay 0.9 --floor 5 --days 180 --out prognoza.md --csv dau.csv
    python scripts/analytics/retention_forecast.py cohort --csv testeri.csv --today 2026-11-20
    python scripts/analytics/retention_forecast.py cohort --csv testeri.csv --forecast --installs 20
    python scripts/analytics/retention_forecast.py aptabase --csv export.csv --out izvjestaj.md
    python scripts/analytics/retention_forecast.py aptabase --csv export.csv --since 2026-12-17 \\
        --forecast --installs 20
    python -m unittest discover scripts/analytics

Udio se piše kao 0.25, 0,25, 25% ili 25 (veće od 1 = posto). Ispis je markdown, UTF-8; u fajl ide
preko --out (PowerShell 5.1 `>` pokvari slova; za pipe postavi $env:PYTHONIOENCODING = "utf-8").

Model: R(t) = a·t^(−b) je udio instalacija aktivan na dan t, R(0) = 1. Iz D1 i D7 zatvorena forma
b = ln(D1/D7)/ln 7, a = D1; s D14/D30 najmanji kvadrati u log-log. Očekivani aktivni dani po
instalaciji za H dana = 1 + Σ R(t), t = 1…H. DAU(d) = Σ instalacije(i)·R(d − i).

Red testera (mm1) je dugme Copy na skrivenom ekranu statistike (Settings → 5 dodira na verziju);
format i značenje polja: game/scripts/economy/activity_log.gd (CSV_HEADER, csv_row). Jedan red po
testeru (najnoviji). Strategija: docs/06-production/procjena-igraca.md.

`aptabase` čita export iz Aptabase dashboarda (Export → CSV: timestamp, event_name, string_props,
numeric_props, country_code, app_version …) i ispiše retenciju po kohorti iz `day` događaja, lijevak,
prihod reklama po zemlji i mjestu, ekonomiju, levele 10–25, tutorijal (T16), greške i budžet
događaja. Događaji i svojstva: game/scripts/analytics/analytics_events.gd;
plan: docs/06-production/build-23/analitika-v2.md.
"""
import argparse
import ast
import csv
import io
import json
import math
import statistics
import sys
from collections import Counter, defaultdict
from dataclasses import dataclass, field
from datetime import date, datetime, timedelta, timezone
from itertools import accumulate

Z95 = 1.959963984540054
HEADER = ["mm1", "version", "first_day", "days", "sessions", "minutes", "runs", "season", "level",
          "tut_day", "end_day", "merge_sec", "late_days", "last_day"]
INT_FIELDS = ("sessions", "minutes", "runs", "level", "tut_day", "end_day", "merge_sec",
              "late_days", "last_day")
TRACKED_DAYS = 31
RETENTION_DAYS = (1, 3, 7, 14, 30)
CURVE_DAYS = (1, 7, 14, 30, 60, 90)
HORIZONS = (30, 90, 180)
SCENARIOS = (("slaba", 0.15, 0.025), ("prosječna", 0.22, 0.04), ("dobra", 0.25, 0.06))
SCENARIO_INSTALLS = (5, 20, 50)
SCENARIO_HORIZON = 90
# KPI prvog iskustva (docs/03-content/ideje-prvo-iskustvo.md).
MERGE_GOAL_SEC = 240
DEFAULT_DECAY = 0.9
# Stepenica Second winda u igri (levels.json "second_wind_steps", #411); build 24 je imao 3.
SECOND_WIND_STEPS = 4
DEFAULT_FLOOR = 5.0

NOTE_D30 = ("Napomena: kriva iz samo D1 i D7 obično precijeni D30 i dalje (stvarne kohorte poslije "
            "druge sedmice padaju strmije), pa je DAU poslije prvog mjeseca gornja granica. Kad imaš "
            "pravi D14/D30, dodaj --d14/--d30 i kriva se ispravi.")
NOTE_FITTED = ("Napomena: kriva je ispravljena s D14/D30; sve poslije zadnje izmjerene tačke je i dalje "
               "ekstrapolacija.")


# --- formatiranje ------------------------------------------------------------

def pct(x: float, nd: int = 1) -> str:
    return f"{x * 100:.{nd}f} %".replace(".", ",")


def num(x: float, nd: int = 2) -> str:
    return f"{x:.{nd}f}".replace(".", ",")


def whole(x: float) -> str:
    return f"{round(x):,}".replace(",", " ")


def qty(x: float) -> str:
    """Cijeli broj bez decimala, inače jedna decimala."""
    return whole(x) if float(x).is_integer() else num(x, 1)


def mmss(sec: float) -> str:
    s = round(sec)
    return f"{s // 60}:{s % 60:02d}"


def table(headers: list, rows: list, left: int = 1) -> list:
    """Markdown tabela; prvih `left` kolona lijevo, ostale desno."""
    out = ["| " + " | ".join(headers) + " |",
           "|" + "|".join("---" if i < left else "---:" for i in range(len(headers))) + "|"]
    out += ["| " + " | ".join(str(c) for c in row) + " |" for row in rows]
    return out


# --- kriva -------------------------------------------------------------------

@dataclass(frozen=True)
class Curve:
    a: float
    b: float
    method: str

    def r(self, t: int) -> float:
        if t <= 0:
            return 1.0
        return min(1.0, self.a * t ** -self.b)

    def active_days(self, horizon: int) -> float:
        """Očekivani aktivni dani po instalaciji: dan 0 (= 1) + dani 1…horizon."""
        return 1.0 + sum(self.r(t) for t in range(1, horizon + 1))


def fit_d1_d7(d1: float, d7: float) -> tuple:
    """Zatvorena forma kroz D1 i D7 → (a, b)."""
    if not 0 < d7 < d1 <= 1:
        raise ValueError(f"treba 0 < D7 < D1 ≤ 100 % (D1 = {pct(d1)}, D7 = {pct(d7)})")
    return d1, math.log(d1 / d7) / math.log(7)


def fit_power(points: list) -> tuple:
    """Najmanji kvadrati za ln R = ln a − b·ln t; points = [(dan, udio), …] → (a, b)."""
    for t, r in points:
        if t < 1 or not 0 < r <= 1:
            raise ValueError(f"tačka D{t} = {pct(r)} ne valja (dan ≥ 1, udio između 0 i 100 %)")
    if len({t for t, _ in points}) < 2:
        raise ValueError("treba bar dva različita dana")
    xs = [math.log(t) for t, _ in points]
    ys = [math.log(r) for _, r in points]
    mx, my = statistics.fmean(xs), statistics.fmean(ys)
    slope = (sum((x - mx) * (y - my) for x, y in zip(xs, ys))
             / sum((x - mx) ** 2 for x in xs))
    a, b = math.exp(my - slope * mx), -slope
    if b <= 0:
        raise ValueError("kriva ne pada (b ≤ 0) — provjeri unose")
    return a, b


def make_curve(d1: float, d7: float, d14: float = None, d30: float = None) -> Curve:
    extra = [(t, r) for t, r in ((14, d14), (30, d30)) if r is not None]
    if not extra:
        a, b = fit_d1_d7(d1, d7)
        return Curve(a, b, "D1 + D7, zatvorena forma")
    a, b = fit_power([(1, d1), (7, d7)] + extra)
    return Curve(a, b, f"najmanji kvadrati u log-log, {2 + len(extra)} tačke")


def install_schedule(days: int, installs: float = None, launch: float = None,
                     decay: float = DEFAULT_DECAY, floor: float = DEFAULT_FLOOR) -> list:
    """Instalacije po danu: stalno `installs`, ili `launch` na dan 0 pa ×decay dnevno do `floor`."""
    if installs is not None:
        return [float(installs)] * days
    return [max(launch * decay ** i, floor) for i in range(days)]


def simulate_dau(curve: Curve, schedule: list) -> list:
    r = [curve.r(t) for t in range(len(schedule))]
    return [sum(schedule[i] * r[d - i] for i in range(d + 1)) for d in range(len(schedule))]


def wilson(k: int, n: int, z: float = Z95) -> tuple:
    """Wilsonov interval (95 %) za udio k/n."""
    if n <= 0:
        raise ValueError("n mora biti > 0")
    p = k / n
    z2 = z * z
    den = 1 + z2 / n
    center = (p + z2 / (2 * n)) / den
    half = z * math.sqrt(p * (1 - p) / n + z2 / (4 * n * n)) / den
    return max(0.0, center - half), min(1.0, center + half)


# --- izvještaji --------------------------------------------------------------

def forecast_lines(curve: Curve, schedule: list, schedule_text: str, measured: dict = None,
                   fitted: bool = False) -> tuple:
    """Markdown prognoze (kriva, aktivni dani, DAU svakih 7 dana) → (linije, DAU po danu)."""
    measured = measured or {}
    days = len(schedule)
    dau = simulate_dau(curve, schedule)
    out = ["## Kriva zadržavanja", "",
           f"R(t) = a·t^(−b), R(0) = 1 · a = {num(curve.a, 3)} · b = {num(curve.b, 3)} · {curve.method}", ""]
    out += table(["Dan", "R(t) kriva", "ulaz / izmjereno"],
                 [[f"D{t}", pct(curve.r(t)), pct(measured[t]) if t in measured else "—"]
                  for t in CURVE_DAYS])
    out += ["", "## Očekivani aktivni dani po instalaciji", ""]
    out += table(["Horizont", "aktivnih dana"],
                 [[f"{h} dana", num(curve.active_days(h))] for h in HORIZONS])
    out += ["", "Dan 0 se broji kao 1 (svaka instalacija igra prvi dan). Uz stalni priliv N instalacija "
            "dnevno DAU poslije H dana = N × aktivnih dana za H.", ""]
    cum = list(accumulate(schedule))
    shown = list(range(0, days, 7))
    if shown[-1] != days - 1:
        shown.append(days - 1)
    out += [f"## DAU po danu — {schedule_text}", ""]
    out += table(["Dan", "instalacije tog dana", "ukupno instalacija", "DAU", "od toga povratni"],
                 [[d, qty(round(schedule[d], 1)), whole(cum[d]), whole(dau[d]), whole(dau[d] - schedule[d])]
                  for d in shown])
    peak = max(range(days), key=dau.__getitem__)
    out += ["", f"Ukupno instalacija za {days} dana: {whole(cum[-1])} · najveći DAU {whole(dau[peak])} "
            f"(dan {peak}) · DAU zadnjeg dana (dan {days - 1}): {whole(dau[-1])}", "",
            "> " + (NOTE_FITTED if fitted else NOTE_D30)]
    return out, dau


def scenarios_lines(d1: float = None, d7: float = None) -> list:
    items = list(SCENARIOS)
    if d1 is not None:
        items.append(("tvoja", d1, d7))
    rows = []
    for name, s1, s7 in items:
        c = make_curve(s1, s7)
        m = c.active_days(SCENARIO_HORIZON)
        rows.append([name, pct(s1), pct(s7), pct(c.r(30)), num(m)]
                    + [whole(n * m) for n in SCENARIO_INSTALLS])
    out = ["# Scenariji retencije", ""]
    out += table(["Scenarij", "D1", "D7", "D30 (kriva)", f"aktivnih dana / instalaciji ({SCENARIO_HORIZON} d)"]
                 + [f"DAU uz {n}/dan" for n in SCENARIO_INSTALLS], rows)
    out += ["", f"DAU uz N/dan = stanje na dan {SCENARIO_HORIZON} kad od lansiranja svaki dan stigne N "
            f"novih instalacija (= N × aktivnih dana po instalaciji). Za drugi priliv ili lansiranje: "
            f"`forecast`.", "", "> " + NOTE_D30]
    return out


# --- kohorta -----------------------------------------------------------------

@dataclass
class Tester:
    line: int
    version: str
    first_day: date
    days: str
    sessions: int
    minutes: int
    runs: int
    season: str
    level: int
    tut_day: int
    end_day: int
    merge_sec: int
    late_days: int
    last_day: int

    @property
    def copy_day(self) -> int:
        """Dan kopiranja reda: igra je tada bila otvorena, pa je to zadnji dan s aktivnošću."""
        if self.last_day >= 0:
            return self.last_day
        known = [i for i, ch in enumerate(self.days) if ch != "-"]
        return known[-1] if known else -1

    @property
    def fresh(self) -> bool:
        """Brojač radi od prvog pokretanja (dan 0 poznat); stari save ne zna prvo iskustvo."""
        return self.days[0] != "-"

    def active_days(self) -> int:
        return self.days.count("1") + max(0, self.late_days)

    def day_status(self, n: int, today: date, count_copy_day: bool = False):
        """'1' / '0' za dan n, ili None kad se ne broji (nije prošao, nepoznat, dan kopiranja)."""
        if n >= len(self.days) or (today - self.first_day).days < n:
            return None
        ch = self.days[n]
        if ch == "-" or (n == self.copy_day and not count_copy_day):
            return None
        return ch


def parse_row(cells: list, line: int) -> Tester:
    if len(cells) != len(HEADER):
        raise ValueError(f"{len(cells)} polja, treba {len(HEADER)}")
    v = dict(zip(HEADER, cells))
    try:
        first = date.fromisoformat(v["first_day"])
    except ValueError:
        raise ValueError(f"first_day nije datum YYYY-MM-DD: {v['first_day']!r}") from None
    days = v["days"]
    if not days or set(days) - set("01-"):
        hint = " (Excel ga je pretvorio u broj? otvori CSV kao tekst)" if set(days) & set("Ee+.,") else ""
        raise ValueError(f"days mora biti niz znakova 0/1/-{hint}: {days!r}")
    if len(days) != TRACKED_DAYS:
        raise ValueError(f"days ima {len(days)} znakova, treba {TRACKED_DAYS}")
    ints = {}
    for name in INT_FIELDS:
        try:
            ints[name] = int(v[name])
        except ValueError:
            raise ValueError(f"{name} nije cijeli broj: {v[name]!r}") from None
    return Tester(line=line, version=v["version"], first_day=first, days=days, season=v["season"], **ints)


def parse_csv_text(text: str) -> tuple:
    """Redovi mm1 → (testeri, upozorenja). Preskače zaglavlje, prazne redove i redove s #; red može
    biti i jedna ćelija `mm1,…` (npr. kolona iz Google Forms exporta)."""
    testers, warnings = [], []
    for line, row in enumerate(csv.reader(text.lstrip("﻿").splitlines()), start=1):
        cells = [c.strip() for c in row]
        if not any(cells) or cells[0].startswith("#"):
            continue
        if cells[0] != HEADER[0]:
            embedded = next((c for c in cells if c.startswith(HEADER[0] + ",")), None)
            if embedded is None:
                warnings.append(f"red {line}: nije {HEADER[0]} red — preskočen")
                continue
            cells = [c.strip() for c in next(csv.reader([embedded]))]
        if cells[2:3] == ["first_day"]:
            continue
        try:
            testers.append(parse_row(cells, line))
        except ValueError as e:
            warnings.append(f"red {line}: {e} — preskočen")
    return testers, warnings


def read_testers(path: str) -> tuple:
    with open(path, encoding="utf-8-sig", newline="") as f:
        return parse_csv_text(f.read())


def cohort_retention(testers: list, today: date, count_copy_day: bool = False) -> dict:
    """Dan N → (k, n): koliko je igralo dan N od testera kod kojih se taj dan broji."""
    out = {}
    for n in RETENTION_DAYS:
        known = [s for s in (t.day_status(n, today, count_copy_day) for t in testers) if s is not None]
        out[n] = (known.count("1"), len(known))
    return out


def _day(x: int) -> str:
    return str(x) if x >= 0 else "—"


def _stat(x: float) -> str:
    return whole(x) if float(x).is_integer() else num(x, 1)


def cohort_lines(testers: list, warnings: list, today: date, source: str,
                 count_copy_day: bool = False) -> tuple:
    """Markdown kohorte → (linije, retencija)."""
    ret = cohort_retention(testers, today, count_copy_day)
    out = ["# Kohorta testera", "",
           f"Fajl: `{source}` · danas: {today.isoformat()} · testera: {len(testers)}"
           + (f" · preskočeno redova: {len(warnings)}" if warnings else ""), ""]
    if warnings:
        out += ["**Upozorenja**", ""] + [f"- {w}" for w in warnings] + [""]
    if not testers:
        return out + ["Nema ispravnih redova."], ret

    out += ["## Retencija", ""]
    rows = []
    for n, (k, m) in ret.items():
        if m == 0:
            rows.append([f"D{n}", "0/0", "—", "—"])
            continue
        lo, hi = wilson(k, m)
        rows.append([f"D{n}", f"{k}/{m}", pct(k / m), f"{num(lo * 100, 1)}–{num(hi * 100, 1)} %"])
    out += table(["Dan", "k/n", "udio", "Wilson 95 %"], rows)
    copy_rule = ("dan kopiranja se broji (--count-copy-day)" if count_copy_day else
                 "dan kopiranja reda se ne broji (tester je tada otvorio igru zbog reda; "
                 "--count-copy-day ga uključi)")
    out += ["", f"Dan N se broji kad je prošao (danas − prvi dan ≥ N), u redu nije `-`, a {copy_rule}. "
            "Mali uzorak: gledaj interval, ne samo udio; prijatelji igraju više od stranaca.", ""]

    out += ["## Testeri", ""]
    rows = []
    for i, t in enumerate(testers, start=1):
        rows.append([i, t.version, t.first_day.isoformat(), _day(t.copy_day), f"`{t.days}`",
                     t.active_days(), t.sessions, t.minutes, t.runs,
                     f"{t.season} {t.level}" if t.season else "—", _day(t.tut_day), _day(t.end_day),
                     mmss(t.merge_sec) if t.merge_sec >= 0 else "—"])
    out += table(["#", "verzija", "prvi dan", "dan kopiranja", "dani 0–30", "aktivnih dana", "sesije",
                  "minute", "runovi", "sezona / nivo", "tutorijal (dan)", "Endless (dan)", "prvi merge"],
                 rows, left=5)
    out += ["", "`dani 0–30`: 1 igrao, 0 nije, - nepoznato (prije brojača ili poslije kopiranja). "
            "Aktivni dani uključuju i dane poslije 30. (late_days).", ""]

    out += ["## Prosjek po testeru", ""]
    metrics = [("sesije", [t.sessions for t in testers]),
               ("minute", [t.minutes for t in testers]),
               ("runovi", [t.runs for t in testers]),
               ("aktivni dani", [t.active_days() for t in testers]),
               ("minuta po aktivnom danu", [t.minutes / t.active_days() for t in testers if t.active_days()]),
               ("nivo u najdaljoj sezoni", [t.level for t in testers])]
    out += table(["Metrika", "prosjek", "medijan", "min", "max"],
                 [[name, _stat(round(statistics.fmean(xs), 1)), _stat(statistics.median(xs)),
                   _stat(round(min(xs), 1)), _stat(round(max(xs), 1))]
                  for name, xs in metrics if xs])

    fresh = [t for t in testers if t.fresh]
    out += ["", "## Lijevak prvog iskustva", ""]
    if not fresh:
        return out + ["Nijedan tester nema brojač od prvog pokretanja (svi su sa starim saveom)."], ret
    steps = [("prvi merge", [t for t in fresh if t.merge_sec >= 0]),
             ("tutorijal završen", [t for t in fresh if t.tut_day >= 0]),
             ("Endless otključan", [t for t in fresh if t.end_day >= 0])]
    out += table(["Korak", "k/n", "udio"],
                 [[name, f"{len(xs)}/{len(fresh)}", pct(len(xs) / len(fresh))] for name, xs in steps])
    out.append("")
    merged = [t.merge_sec for t in steps[0][1]]
    if merged:
        out.append(f"Medijan do prvog mergea: {mmss(statistics.median(merged))} igre (n = {len(merged)}, "
                   f"cilj < {mmss(MERGE_GOAL_SEC)}).")
    endless = [t.end_day for t in steps[2][1]]
    if endless:
        out.append(f"Medijan dana do Endlessa: {_stat(statistics.median(endless))} (n = {len(endless)}).")
    if len(fresh) < len(testers):
        out.append(f"Lijevak broji samo testere s brojačem od prvog pokretanja ({len(fresh)}/{len(testers)}); "
                   "stari save ne zna prvo iskustvo.")
    return out, ret


def cohort_forecast_lines(ret: dict, schedule: list, schedule_text: str) -> list:
    out = ["", "# Prognoza s izmjerenim D1/D7", ""]
    (k1, n1), (k7, n7) = ret[1], ret[7]
    if not (n1 and n7 and k7):
        return out + ["Prognoza nije moguća: treba izmjereni D1 i D7 > 0 "
                      f"(D1 {k1}/{n1}, D7 {k7}/{n7}). Probaj `forecast` s pretpostavljenim D7."]
    d1, d7 = k1 / n1, k7 / n7
    try:
        curve = make_curve(d1, d7)
    except ValueError as e:
        return out + [f"Prognoza nije moguća: {e} — uzorak je premali ili šarolik."]
    measured = {n: k / m for n, (k, m) in ret.items() if m}
    body, dau = forecast_lines(curve, schedule, schedule_text, measured)
    out += body
    rows = [[f"D{n}", f"{ret[n][0]}/{ret[n][1]}", pct(measured[n]), pct(curve.r(n))]
            for n in RETENTION_DAYS if n not in (1, 7) and n in measured]
    if rows:
        out += ["", "## Izmjereno vs kriva", ""]
        out += table(["Dan", "k/n", "izmjereno", "kriva"], rows)
    bounds = []
    for pick in (0, 1):
        try:
            c = make_curve(wilson(k1, n1)[pick], wilson(k7, n7)[pick])
        except ValueError:
            return out
        bounds.append((c.active_days(SCENARIO_HORIZON), simulate_dau(c, schedule)[-1]))
    (m_lo, dau_lo), (m_hi, dau_hi) = bounds
    out += ["", f"Grubi raspon (donje pa gornje Wilson granice D1 i D7): aktivnih dana / instalaciji "
            f"({SCENARIO_HORIZON} d) {num(m_lo)}–{num(m_hi)}, DAU zadnjeg dana {whole(dau_lo)}–{whole(dau_hi)}."]
    return out


# --- Aptabase export (analitika v2, build 23) --------------------------------

APTA_REQUIRED = ("timestamp", "event_name", "string_props", "numeric_props")
# Iste liste kao game/scripts/analytics/analytics_events.gd.
FUNNEL = ("tutorial_done", "level_1", "first_merge", "level_5", "level_10", "level_15", "level_25",
          "season_2")
COIN_SOURCES = ("run", "ad", "field", "chest", "path", "camp", "arena", "journal", "goals", "streak",
                "other")
COIN_SINKS = ("season", "upgrade", "look", "shop", "seed", "other")
AD_PLACEMENTS = ("double_loot", "revive", "loot_retry", "free_coins", "chest_double")
# Build 24 (J2): igračevi rewarded zahtjevi po mjestu (`q_`/`x_`/`w_`/`o_` u summary).
REWARDED_PLACEMENTS = ("double_loot", "revive", "free_coins", "chest_double")
# Mjesta koja postoje od prije J2 — po njima se mjeri dolazak reklame prije uključivanja novih.
REWARDED_BASE = ("double_loot", "revive")
# Prag za uključivanje (docs/06-production/build-24/rewarded-mjesta.md § 6).
REWARDED_MIN_REQUESTS = 300
REWARDED_MIN_DAYS = 7
REWARDED_ON = 0.70
REWARDED_CHEST_ONLY = 0.50
# ad_fail razlozi koji znače grešku podešavanja AdMoba (katalog #93), ne manjak reklama.
AD_CONFIG_ERRORS = ("http_403", "invalid_request")
LEVEL_TALLY = range(10, 26)
# Build 24 · BAL-01 (docs/06-production/build-24/tezina-levela.md § 6): kad uključiti pomoć za zid levela.
# Mjera je „padova po prelazu" (f / p) na kamenu na kojem igrač stoji, svi igrači zajedno.
WALL_MIN_ENDS = {15: 200, 16: 100, 17: 100, 18: 100, 19: 100, 20: 100}  # najmanje pokušaja po levelu
WALL_NONE = (3.0, 5.0)   # L15 ≤ 3 i najgori od 16–20 ≤ 5 → nema zida, prekidači ostaju isključeni
WALL_HARD = (5.0, 8.0)   # L15 > 5 ili najgori od 16–20 > 8 → blaža kriva + Second wind
ERROR_EVENTS = ("err_unclean", "err_save_restored", "err_save_unreadable")
PRECISION = {0: "nepoznata", 1: "procjena", 2: "od izdavača", 3: "tačna"}
APTA_FREE_MONTH = 20000  # besplatni Aptabase: događaja mjesečno
MAX_WARNINGS = 20


@dataclass
class Event:
    line: int
    when: datetime
    name: str
    props: dict = field(default_factory=dict)
    country: str = "??"
    version: str = "?"

    def num(self, key: str, default: float = 0) -> float:
        v = self.props.get(key, default)
        if isinstance(v, bool):
            return float(v)
        if isinstance(v, (int, float)):
            return v
        try:
            return float(str(v).replace(",", "."))
        except ValueError:
            return default

    def inum(self, key: str, default: int = 0) -> int:
        return round(self.num(key, default))

    def text(self, key: str) -> str:
        v = self.props.get(key, "")
        return "" if v is None else str(v)


def parse_props(text: str) -> dict:
    """Svojstva iz exporta: JSON, ili JSON s jednostrukim navodnicima (Aptabase export zamijeni `"`
    s `'` u string_props)."""
    s = (text or "").strip()
    if not s:
        return {}
    v = None
    for attempt in (s, s.replace("'", '"')):
        try:
            v = json.loads(attempt)
            break
        except ValueError:
            continue
    else:
        try:
            v = ast.literal_eval(s)
        except (ValueError, SyntaxError):
            raise ValueError(f"svojstva nisu JSON: {s[:40]!r}") from None
    if not isinstance(v, dict):
        raise ValueError(f"svojstva nisu objekt: {s[:40]!r}")
    return v


def parse_when(text: str) -> datetime:
    """`2026-12-20 10:11:12`, `2026-12-20T10:11:12.123Z` … → naivni UTC."""
    s = (text or "").strip()
    try:
        d = datetime.fromisoformat(s.replace("Z", "+00:00"))
    except ValueError:
        raise ValueError(f"timestamp nije datum: {s[:30]!r}") from None
    return d if d.tzinfo is None else d.astimezone(timezone.utc).replace(tzinfo=None)


def parse_aptabase_text(text: str) -> tuple:
    """Aptabase CSV export → (događaji po vremenu, upozorenja)."""
    reader = csv.DictReader(io.StringIO(text.lstrip("\ufeff"), newline=""))
    fields = [f.strip().lower() for f in (reader.fieldnames or [])]
    missing = [c for c in APTA_REQUIRED if c not in fields]
    if missing:
        return [], [f"nema kolona {', '.join(missing)} — je li ovo Aptabase export (Export → CSV)?"]
    reader.fieldnames = fields
    events, warnings = [], []
    for r in reader:
        line = reader.line_num
        name = (r.get("event_name") or "").strip()
        if not name:
            warnings.append(f"red {line}: nema event_name — preskočen")
            continue
        try:
            when = parse_when(r.get("timestamp"))
            props = parse_props(r.get("string_props"))
            props.update(parse_props(r.get("numeric_props")))
        except ValueError as e:
            warnings.append(f"red {line}: {e} — preskočen")
            continue
        events.append(Event(line, when, name, props,
                            (r.get("country_code") or "").strip().upper() or "??",
                            (r.get("app_version") or "").strip() or "?"))
    events.sort(key=lambda e: e.when)
    return events, warnings


def read_aptabase(path: str) -> tuple:
    with open(path, encoding="utf-8-sig", newline="") as f:
        return parse_aptabase_text(f.read())


def apta_cohorts(events: list, since: date = None) -> dict:
    """`day` događaji → {datum instalacije (c): Counter(dan od instalacije (d) → broj)}."""
    cohorts = defaultdict(Counter)
    for e in events:
        if e.name != "day":
            continue
        try:
            c = date.fromisoformat(e.text("c")[:10])
        except ValueError:
            continue
        d = e.inum("d", -1)
        if d >= 0 and (since is None or c >= since):
            cohorts[c][d] += 1
    return dict(cohorts)


def _cohort_passed(c: date, n: int, today: date) -> bool:
    """Dan N kohorte je cijeli prošao (instalacija + N < dan računanja)."""
    return (today - c).days > n


def apta_retention(cohorts: dict, today: date) -> dict:
    """Dan N → (k, n): `day` s d = N prema `day` s d = 0 u kohortama kojima je dan N prošao. Bez ID-a
    igrača k se ograniči na n (kohorta s igračima starijim od analitike bi inače prešla 100 %)."""
    out = {}
    for n in RETENTION_DAYS:
        k = m = 0
        for c, days in cohorts.items():
            if days[0] and _cohort_passed(c, n, today):
                k += min(days[n], days[0])
                m += days[0]
        out[n] = (k, m)
    return out


def _median(xs: list) -> str:
    return _stat(statistics.median(xs)) if xs else "—"


def _share(k: float, n: float) -> str:
    return pct(k / n) if n else "—"


def _kn(k: int, n: int) -> str:
    return f"{pct(k / n)} ({k}/{n})" if n else "—"


def _ci(k: int, n: int) -> str:
    lo, hi = wilson(k, n)
    return f"{num(lo * 100, 1)}–{num(hi * 100, 1)} %"


def money(x: float) -> str:
    return num(x, 4) if abs(x) < 1 else num(x, 2)


def _per(x: float, days: int) -> str:
    return num(x / days, 1) if days else "—"


def _apta_overview(events: list, warnings: list, source: str, today: date, since: date) -> list:
    first, last = events[0].when.date(), events[-1].when.date()
    span = (last - first).days + 1
    counts = Counter(e.name for e in events)
    out = ["# Aptabase izvještaj", "",
           f"Fajl: `{source}` · događaja: {whole(len(events))} · od {first} do {last} ({span} d) · "
           f"računa se do: {today}" + (f" · kohorte od {since}" if since else "")
           + (f" · preskočeno redova: {len(warnings)}" if warnings else ""), ""]
    if warnings:
        out += ["**Upozorenja**", ""] + [f"- {w}" for w in warnings[:MAX_WARNINGS]]
        if len(warnings) > MAX_WARNINGS:
            out.append(f"- … još {len(warnings) - MAX_WARNINGS}")
        out.append("")
    out += ["## Budžet događaja", ""]
    out += table(["Događaj", "broj", "udio", "dnevno"],
                 [[f"`{n}`", whole(c), pct(c / len(events)), num(c / span, 1)] for n, c in counts.most_common()])
    per_day = len(events) / span
    active = counts["day"]
    out += ["", f"Prosjek {num(per_day, 1)} događaja dnevno → ~{whole(per_day * 30)} mjesečno (besplatni "
            f"Aptabase: {whole(APTA_FREE_MONTH)})"
            + (f"; {num(len(events) / active, 1)} po aktivnom danu igrača (`day`)." if active else "."), ""]
    return out


def _apta_retention(cohorts: dict, ret: dict, today: date) -> list:
    out = ["## Retencija (kohorta = datum instalacije, iz `day`)", ""]
    if not any(days[0] for days in cohorts.values()):
        return out + ["Nema `day` s d = 0 (nove instalacije) — retencija se ne može računati.", ""]
    out += table(["Dan", "k/n", "udio", "Wilson 95 %"],
                 [[f"D{n}", f"{k}/{m}", pct(k / m), _ci(k, m)] if m else [f"D{n}", "0/0", "—", "—"]
                  for n, (k, m) in ret.items()])
    weeks = defaultdict(Counter)
    for c, days in cohorts.items():
        if not days[0]:
            continue
        w = weeks[c - timedelta(days=c.weekday())]
        w["i"] += days[0]
        for n in RETENTION_DAYS:
            if _cohort_passed(c, n, today):
                w[f"k{n}"] += min(days[n], days[0])
                w[f"n{n}"] += days[0]
    out += ["", "### Po sedmici instalacije", ""]
    out += table(["sedmica od", "instalacija"] + [f"D{n}" for n in RETENTION_DAYS],
                 [[wk.isoformat(), w["i"]] + [_kn(w[f"k{n}"], w[f"n{n}"]) for n in RETENTION_DAYS]
                  for wk, w in sorted(weeks.items())])
    skipped = sum(sum(days.values()) for days in cohorts.values() if not days[0])
    out += ["", "Dan N se broji kad je cijeli prošao (instalacija + N < dan računanja). Bez ID-a igrača: "
            "k = `day` s d = N, n = `day` s d = 0 iste kohorte (k najviše n)."
            + (f" Kohorte bez d = 0 (instalirano prije analitike ili prije exporta) preskočene: {skipped} "
               "`day` događaja; za čist uzorak daj --since." if skipped else ""), ""]
    return out


def _apta_funnel(events: list, installs: int) -> list:
    by = defaultdict(list)
    for e in events:
        if e.name in FUNNEL or e.name == "first_fail":
            by[e.name].append(e)
    out = ["## Lijevak (jednom po instalaciji)", ""]
    out += table(["Korak", "broj", "od instalacija", "medijan dana", "medijan minuta"],
                 [[f"`{name}`", len(by[name]), _share(len(by[name]), installs),
                   _median([e.num("d") for e in by[name]]), _median([e.num("m") for e in by[name]])]
                  for name in FUNNEL + ("first_fail",)])
    out += ["", f"Instalacija u exportu (`day` s d = 0): {installs}. Korak igrača instaliranog prije početka "
            "exporta se broji, pa je udio na kratkom exportu gornja granica.", ""]
    return out


def _apta_revenue(summaries: list) -> list:
    out = ["## Prihod reklama (AdMob paid event, iz `summary`)", ""]
    rev = defaultdict(lambda: [0, 0.0])
    prec = Counter()
    for e in summaries:
        cur = e.text("rc") or "UNK"
        had = False
        for p in AD_PLACEMENTS:
            n, r = e.inum("n_" + p), e.num("r_" + p)
            if n or r:
                rev[(e.country, p, cur)][0] += n
                rev[(e.country, p, cur)][1] += r / 1e6
                had = True
        if had and "rp" in e.props:
            prec[e.inum("rp")] += 1
    if not rev:
        return out + ["Nema prikaza s procjenom zarade (build 23+ s uključenim AdMobom).", ""]

    def row(key: tuple, n: int, r: float) -> list:
        return list(key) + [n, money(r), money(r / n * 1000) if n else "—"]

    out += table(["Zemlja", "Mjesto", "Valuta", "prikaza", "zarada", "eCPM"],
                 [row(k, n, r) for k, (n, r) in sorted(rev.items(), key=lambda kv: (-kv[1][1], kv[0]))],
                 left=3)
    tot = defaultdict(lambda: [0, 0.0])
    for (_, p, cur), (n, r) in rev.items():
        tot[(p, cur)][0] += n
        tot[(p, cur)][1] += r
    out += ["", "### Ukupno po mjestu", ""]
    out += table(["Mjesto", "Valuta", "prikaza", "zarada", "eCPM"],
                 [row(k, n, r) for k, (n, r) in sorted(tot.items(), key=lambda kv: (-kv[1][1], kv[0]))], left=2)
    out += ["", "Zarada je Googleova procjena po prikazu (micros / 10⁶ u valuti `rc`; MIX = više valuta u "
            "jednom zbiru, ne sabiraj ga s drugima). Najslabija preciznost u zbiru: "
            + ", ".join(f"{PRECISION.get(k, k)} {v}" for k, v in sorted(prec.items()))
            + ". Tačan obračun je u AdMob izvještaju.", ""]
    return out


def _apta_economy(summaries: list, active_days: int) -> list:
    out = ["## Ekonomija (coini, iz `summary`)", ""]
    if not summaries:
        return out + ["Nema `summary` događaja (build 23+).", ""]
    earn, spend, camp, bal = Counter(), Counter(), Counter(), []
    for e in summaries:
        for k in e.props:
            if k.startswith("e_") and k[2:] in COIN_SOURCES:
                earn[k[2:]] += e.num(k)
            elif k.startswith("s_") and k[2:] in COIN_SINKS:
                spend[k[2:]] += e.num(k)
            elif k in ("cf", "cx"):
                camp[k] += e.num(k)
        if "bal" in e.props:
            bal.append(e.num("bal"))

    def rows(c: Counter) -> list:
        total = sum(c.values())
        return ([[k, whole(v), _share(v, total), _per(v, active_days)] for k, v in c.most_common()]
                + [["**ukupno**", whole(total), "", _per(total, active_days)]])

    out += ["### Zarada po izvoru", ""] + table(["Izvor", "coini", "udio", "po aktivnom danu"], rows(earn))
    out += ["", "### Potrošnja po namjeni", ""] + table(["Namjena", "coini", "udio", "po aktivnom danu"],
                                                         rows(spend))
    out += ["", f"Camp: prodano {whole(camp['cf'])} cvjetova i {whole(camp['cx'])} sjemenki. Novčanik pri "
            f"slanju zbira: medijan {_median(bal)} (n = {len(bal)}). „Po aktivnom danu“ dijeli s brojem `day` "
            f"događaja ({active_days}) — gruba mjera jer zbir stiže sa zakašnjenjem.", ""]
    return out


def level_wall_verdict(f: Counter, p: Counter) -> tuple:
    """Presuda za pomoć na zidu levela 15–25 → (kod, rečenica). Kod: "data" (premalo pokušaja),
    "none" (prekidači ostaju isključeni), "second_wind" (samo Second wind), "both" (kriva + Second wind)."""
    def ratio(lv: int) -> float:
        return f[lv] / p[lv] if p[lv] else math.inf

    def fmt(x: float) -> str:
        return "∞" if math.isinf(x) else num(x, 1)

    if f[15] + p[15] < WALL_MIN_ENDS[15]:
        return "data", (f"Premalo podataka: level 15 ima {f[15] + p[15]} pokušaja, treba "
                        f"{WALL_MIN_ENDS[15]}. Prekidači ostaju isključeni.")
    l15 = ratio(15)
    enough = [lv for lv in range(16, 21) if f[lv] + p[lv] >= WALL_MIN_ENDS[lv]]
    worst_lv = max(enough, key=ratio) if enough else 0
    worst = ratio(worst_lv) if worst_lv else 0.0
    where = (f"L15 {fmt(l15)}, najgori od 16–20 L{worst_lv} {fmt(worst)} padova po prelazu" if worst_lv
             else f"L15 {fmt(l15)} padova po prelazu (16–20: premalo pokušaja, gleda se samo L15)")
    if l15 > WALL_HARD[0] or worst > WALL_HARD[1]:
        return "both", f"Zid: {where} → uključiti blažu krivu i Second wind."
    if l15 <= WALL_NONE[0] and worst <= WALL_NONE[1]:
        return "none", f"Nema zida: {where} → prekidači ostaju isključeni."
    return "second_wind", f"Na granici: {where} → uključiti samo Second wind."


def _apta_levels(summaries: list, events: list = ()) -> list:
    out = ["## Leveli 10–25 (BAL-01, iz `summary`)", ""]
    f, p = Counter(), Counter()
    for e in summaries:
        for lv in LEVEL_TALLY:
            f[lv] += e.inum(f"f{lv}")
            p[lv] += e.inum(f"p{lv}")
    rows = [[lv, p[lv], f[lv], pct(p[lv] / (p[lv] + f[lv])), _ci(p[lv], p[lv] + f[lv]),
             num(f[lv] / p[lv], 1) if p[lv] else "—"] for lv in LEVEL_TALLY if p[lv] + f[lv]]
    if not rows:
        return out + ["Nema runova na levelima 10–25.", ""]
    out += table(["Level", "prelaza", "padova", "prolaz", "Wilson 95 %", "padova po prelazu"], rows)
    out += ["", "Broji se samo level na kojem igrač stoji (ne ponavljanje pređenog), sve sezone zajedno; "
            "pad poslije Revivea se ne broji dvaput.", ""]
    # Build 24 · Second wind: `sw` broji i kad je pomoć isključena (koliko često bi pomogla).
    sw = sum(e.inum("sw") for e in summaries)
    swr = sum(e.inum("swr") for e in summaries)
    swp = sum(e.inum("swp") for e in summaries)
    steps = Counter((e.inum("l"), e.inum("st")) for e in events if e.name == "second_wind")
    out += ["### Second wind i prag za uključivanje (build 24, tezina-levela § 6)", ""]
    fails = sum(f.values())
    out.append(f"- Niz padova stigao do nove stepenice (`sw`; build 24: 3 / 6 / 9, od #411: 2 / 3 / 5 / 7 "
               f"padova zaredom): {sw}" + (f" — {num(100 * sw / fails, 1)} na 100 padova." if fails else "."))
    if swr:
        out.append(f"- Pokušaja s manje prepreka (`swr`): {swr}, prelaza (`swp`): {swp} "
                   f"({pct(swp / swr)} po pokušaju).")
    if steps:
        out.append("")
        cols = range(1, max([SECOND_WIND_STEPS] + [k[1] for k in steps]) + 1)
        out += table(["Level"] + [f"stepenica {st}" for st in cols],
                     [[lv] + [steps[(lv, st)] for st in cols] for lv in sorted({k[0] for k in steps})])
    code, text = level_wall_verdict(f, p)
    out += ["", f"**Presuda ({code}):** {text}", ""]
    return out


def rewarded_verdict(q: int, x: int, days: int, config_errors: int = 0) -> tuple:
    """Presuda za J2 prekidače iz igračevih zahtjeva na postojećim mjestima → (kod, tekst)."""
    if config_errors:
        return "fix", ("`ad_fail` ima grešku podešavanja (http_403 / invalid_request) — prvo popraviti AdMob "
                       "(katalog #93), pa mjeriti ponovo")
    if q < REWARDED_MIN_REQUESTS or days < REWARDED_MIN_DAYS:
        return "data", (f"premalo podataka ({q} zahtjeva u {days} dana; treba ≥ {REWARDED_MIN_REQUESTS} "
                        f"u ≥ {REWARDED_MIN_DAYS} dana) — čekati")
    fill = 1.0 - min(x, q) / q
    if fill >= REWARDED_ON:
        return "on", f"dolazak {pct(fill)} ≥ {pct(REWARDED_ON, 0)} — uključiti oba mjesta"
    if fill >= REWARDED_CHEST_ONLY:
        return "chest", (f"dolazak {pct(fill)} (između {pct(REWARDED_CHEST_ONLY, 0)} i {pct(REWARDED_ON, 0)}) "
                         "— uključiti samo `chest_double`")
    return "off", f"dolazak {pct(fill)} < {pct(REWARDED_CHEST_ONLY, 0)} — ne uključivati; prvo medijacija (J5)"


def _apta_rewarded(summaries: list, events: list) -> list:
    out = ["## Rewarded po mjestu (J2, iz `summary`)", ""]
    t = {p: Counter() for p in REWARDED_PLACEMENTS}
    days = set()
    for e in summaries:
        had = False
        for p in REWARDED_PLACEMENTS:
            for k in ("q", "x", "w", "o"):
                v = e.inum(f"{k}_{p}")
                t[p][k] += v
                had = had or (k == "q" and v > 0)
        if had:
            days.add(e.when.date())
    if not any(sum(c.values()) for c in t.values()):
        return out + ["Nema rewarded brojača (`q_`/`x_`/`w_`/`o_` stižu od builda 24).", ""]

    def fill(c: Counter) -> str:
        return f"{_kn(c['q'] - min(c['x'], c['q']), c['q'])} · {_ci(c['q'] - min(c['x'], c['q']), c['q'])}" \
            if c["q"] else "—"

    rows = []
    for p in REWARDED_PLACEMENTS:
        c = t[p]
        if not sum(c.values()):
            continue
        rows.append([p, c["o"] if p not in REWARDED_BASE else "—", c["q"], c["x"], fill(c), c["w"],
                     _kn(c["w"], c["o"]) if p not in REWARDED_BASE else "—"])
    out += table(["Mjesto", "ponuda", "zahtjeva", "nije stigla", "dolazak (Wilson 95 %)", "nagrada",
                  "prihvat"], rows)
    q = sum(t[p]["q"] for p in REWARDED_BASE)
    x = sum(t[p]["x"] for p in REWARDED_BASE)
    cfg = sum(1 for e in events if e.name == "ad_fail" and e.text("r") in AD_CONFIG_ERRORS)
    code, text = rewarded_verdict(q, x, len(days), cfg)
    out += ["", f"**Presuda (`{code}`):** {text}. Mjeri se na Revive i duplom plijenu (postoje i kad su nova "
            f"mjesta isključena): {_kn(q - min(x, q), q)} zahtjeva dočekalo reklamu, {len(days)} dana s "
            "podacima.", "",
            "Zahtjev = igrač je tapnuo; „nije stigla“ = no_fill / mreža / timeout / greška prikaza (zatvaranje "
            "prije kraja se ne broji); prihvat = nagrada / ponuda na ekranu (samo nova mjesta). Uputstvo: "
            "`docs/06-production/build-24/rewarded-mjesta.md` § 6.", ""]
    return out


def _apta_progress(events: list) -> list:
    boosts = Counter((e.text("b"), e.inum("lv")) for e in events if e.name == "boost_up")
    seasons = defaultdict(list)
    for e in events:
        if e.name == "season_unlock":
            seasons[e.text("se")].append(e)
    out = ["## Boostovi i sezone", ""]
    out += (table(["Boost", "nivo", "kupljeno"], [[b, lv, n] for (b, lv), n in sorted(boosts.items())])
            if boosts else ["Nema `boost_up`."])
    out.append("")
    out += (table(["Sezona", "otključano", "plaćeno", "medijan dana", "medijan minuta"],
                  [[se, len(xs), sum(1 for e in xs if e.inum("paid")), _median([e.num("d") for e in xs]),
                    _median([e.num("m") for e in xs])] for se, xs in sorted(seasons.items())])
            if seasons else ["Nema `season_unlock`."])
    return out + [""]


def _apta_tutorial(events: list, installs: int) -> list:
    out = ["## Tutorijal (T16)", "", "### Prvi pad (`first_fail`)", ""]
    ff = [e for e in events if e.name == "first_fail"]
    by_level = defaultdict(list)
    for e in ff:
        by_level[e.inum("l")].append(e)
    if ff:
        out += table(["Level", "igrača", "udio", "medijan runova prije", "medijan minuta"],
                     [[lv, len(xs), _share(len(xs), len(ff)), _median([e.num("r") for e in xs]),
                       _median([e.num("m") for e in xs])] for lv, xs in sorted(by_level.items())])
        out += ["", f"Prvi pad ima {len(ff)} od {installs} instalacija ({_share(len(ff), installs)})."]
    else:
        out.append("Nema `first_fail`.")

    out += ["", "### Skip u vodiču (`guide_skip`, jednom po lekciji)", ""]
    skips = defaultdict(list)
    for e in events:
        if e.name == "guide_skip":
            skips[e.text("g")].append(e)
    if skips:
        out += table(["Lekcija", "skipova", "na koraku", "koraka u lekciji"],
                     [[g, len(xs), " · ".join(f"{st}: {n}" for st, n in
                                             sorted(Counter(e.inum("st") for e in xs).items())),
                       _median([e.num("n") for e in xs])]
                      for g, xs in sorted(skips.items(), key=lambda kv: (-len(kv[1]), kv[0]))])
    else:
        out.append("Nema `guide_skip`.")

    out += ["", "### Pristanak (UMP, `consent`)", ""]
    consent = Counter((e.text("o"), e.inum("ok"), e.inum("f")) for e in events if e.name == "consent")
    total = sum(consent.values())
    if consent:
        out += table(["Ishod", "reklame smiju", "forma prikazana", "broj", "udio"],
                     [[o, "da" if ok else "ne", "da" if f else "ne", n, _share(n, total)]
                      for (o, ok, f), n in consent.most_common()], left=3)
        out += ["", "Šalje se kad se ishod promijeni, pa jedan igrač može imati dva reda (npr. required → obtained)."]
    else:
        out.append("Nema `consent`.")
    return out + [""]


def _apta_errors(events: list) -> list:
    out = ["## Greške (`err_*`)", ""]
    errs = [e for e in events if e.name in ERROR_EVENTS]
    if not errs:
        return out + ["Nema događaja o greškama (šalju se tek kad je ERROR_EVENTS_ENABLED = true).", ""]
    active = Counter(e.version for e in events if e.name == "day")
    agg = defaultdict(lambda: [0, 0])
    for e in errs:
        agg[(e.name, e.version)][0] += 1
        agg[(e.name, e.version)][1] += max(1, e.inum("n", 1))
    out += table(["Greška", "verzija", "dana s greškom", "slučajeva", "na 100 aktivnih dana"],
                 [[f"`{name}`", ver, days, n, num(100 * days / active[ver], 1) if active[ver] else "—"]
                  for (name, ver), (days, n) in sorted(agg.items())], left=2)
    unclean = [e for e in errs if e.name == "err_unclean"]
    restored = Counter(e.text("src") for e in errs if e.name == "err_save_restored")
    unreadable = [e for e in errs if e.name == "err_save_unreadable"]
    notes = []
    if unclean:
        notes.append(f"prekid isti build kao prošla sesija {sum(1 for e in unclean if e.inum('sb'))}/{len(unclean)} "
                     "(ostalo = prekid oko ažuriranja)")
    if restored:
        notes.append("save vraćen iz " + ", ".join(f"{k or '?'} {v}" for k, v in sorted(restored.items())))
    if unreadable:
        notes.append(f"nečitljiv save sklonjen u karantin {sum(1 for e in unreadable if e.inum('q'))}/{len(unreadable)}")
    out += ["", "„Dana s greškom“ = događaja (najviše jedan dnevno po vrsti), „slučajeva“ = zbir `n`. "
            "„Na 100 aktivnih dana“ dijeli s `day` iste verzije."]
    if notes:
        out += [""] + [f"- {n}" for n in notes]
    return out + [""]


def _apta_other(events: list) -> list:
    out = ["## Ostalo", ""]
    fails = Counter((e.text("r"), e.text("p")) for e in events if e.name == "ad_fail")
    if fails:
        out += ["### Reklama nije stigla (`ad_fail`, jednom dnevno po razlogu)", ""]
        out += table(["Razlog", "mjesto", "dana"], [[r, p or "—", n] for (r, p), n in fails.most_common()], left=2)
        out.append("")
    updates = Counter(e.name for e in events if e.name.startswith("update_"))
    if updates:
        out += ["### Ažuriranje iz Playa (`update_*`)", ""]
        out += table(["Događaj", "broj"], [[f"`{n}`", c] for n, c in sorted(updates.items())])
        out.append("")
    late = [e for e in events if "late" in e.props]
    if late:
        out.append(f"Zakašnjelih događaja (`late`, poslano > 20 h poslije nastanka, vrijeme = slanje): {len(late)}, "
                   f"medijan kašnjenja {_median([e.num('late') for e in late])} h.")
    if len(out) == 2:
        out.append("Nema `ad_fail`, `update_*` ni zakašnjelih događaja.")
    return out + [""]


def aptabase_lines(events: list, warnings: list, source: str, today: date = None,
                   since: date = None) -> tuple:
    """Markdown izvještaj iz Aptabase exporta → (linije, retencija za prognozu)."""
    empty = {n: (0, 0) for n in RETENTION_DAYS}
    if not events:
        return (["# Aptabase izvještaj", "", f"Fajl: `{source}`", ""] + [f"- {w}" for w in warnings]
                + ["", "Nema ispravnih redova."]), empty
    today = today or events[-1].when.date()
    cohorts = apta_cohorts(events, since)
    ret = apta_retention(cohorts, today)
    installs = sum(1 for e in events if e.name == "day" and e.inum("d", -1) == 0)
    summaries = [e for e in events if e.name == "summary"]
    out = _apta_overview(events, warnings, source, today, since)
    out += _apta_retention(cohorts, ret, today)
    out += _apta_funnel(events, installs)
    out += _apta_revenue(summaries)
    out += _apta_rewarded(summaries, events)
    out += _apta_economy(summaries, sum(1 for e in events if e.name == "day"))
    out += _apta_levels(summaries, events)
    out += _apta_progress(events)
    out += _apta_tutorial(events, installs)
    out += _apta_errors(events)
    out += _apta_other(events)
    return out, ret


# --- CLI ---------------------------------------------------------------------

def rate(text: str) -> float:
    s = str(text).strip().replace(",", ".")
    percent = s.endswith("%")
    try:
        v = float(s.rstrip("%").strip())
    except ValueError:
        raise argparse.ArgumentTypeError(f"nije broj: {text!r}") from None
    if percent or v > 1:
        v /= 100
    if not 0 < v <= 1:
        raise argparse.ArgumentTypeError(f"udio mora biti između 0 i 1 (ili 0–100 %): {text!r}")
    return v


def iso_date(text: str) -> date:
    try:
        return date.fromisoformat(text)
    except ValueError:
        raise argparse.ArgumentTypeError(f"datum mora biti YYYY-MM-DD: {text!r}") from None


def add_install_args(p: argparse.ArgumentParser, required: bool) -> None:
    g = p.add_mutually_exclusive_group(required=required)
    g.add_argument("--installs", type=float, metavar="N", help="stalno N instalacija dnevno")
    g.add_argument("--launch", type=float, metavar="N", help="N instalacija na dan 0, pa pada")
    p.add_argument("--decay", type=float, help=f"uz --launch: dnevni množilac (default {DEFAULT_DECAY})")
    p.add_argument("--floor", type=float, help=f"uz --launch: najmanje dnevno (default {qty(DEFAULT_FLOOR)})")
    p.add_argument("--days", type=int, default=180, help="koliko dana simulirati (default 180)")


def schedule_from_args(parser: argparse.ArgumentParser, args) -> tuple:
    if args.days < 1:
        parser.error("--days mora biti ≥ 1")
    if args.installs is not None:
        if args.decay is not None or args.floor is not None:
            parser.error("--decay i --floor idu samo uz --launch")
        if args.installs < 0:
            parser.error("--installs ne može biti negativan")
        return install_schedule(args.days, installs=args.installs), \
            f"stalno {qty(args.installs)} instalacija dnevno"
    decay = DEFAULT_DECAY if args.decay is None else args.decay
    floor = DEFAULT_FLOOR if args.floor is None else args.floor
    if args.launch <= 0 or not 0 < decay <= 1 or floor < 0:
        parser.error("treba --launch > 0, 0 < --decay ≤ 1, --floor ≥ 0")
    return install_schedule(args.days, launch=args.launch, decay=decay, floor=floor), \
        f"lansiranje {qty(args.launch)} na dan 0, pa ×{num(decay)} dnevno, najmanje {qty(floor)}"


def build_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(prog="retention_forecast.py",
                                description="Retencija → aktivni dani po instalaciji → DAU (RET-01).")
    sub = p.add_subparsers(dest="cmd", required=True)

    f = sub.add_parser("forecast", help="kriva iz D1/D7 (+D14/D30) i DAU po danu")
    f.add_argument("--d1", type=rate, required=True)
    f.add_argument("--d7", type=rate, required=True)
    f.add_argument("--d14", type=rate)
    f.add_argument("--d30", type=rate)
    add_install_args(f, required=True)
    f.add_argument("--out", help="zapiši markdown i u ovaj fajl")
    f.add_argument("--csv", help="DAU za sve dane u CSV")

    s = sub.add_parser("scenarios", help="slaba / prosječna / dobra retencija (+ tvoja)")
    s.add_argument("--d1", type=rate)
    s.add_argument("--d7", type=rate)
    s.add_argument("--out", help="zapiši markdown i u ovaj fajl")

    c = sub.add_parser("cohort", help="retencija i lijevak iz mm1 redova testera")
    c.add_argument("--csv", required=True, help="fajl s mm1 redovima (prvi red zaglavlje)")
    c.add_argument("--today", type=iso_date, default=date.today(), help="YYYY-MM-DD (default danas)")
    c.add_argument("--count-copy-day", action="store_true",
                   help="broji i dan kopiranja reda (inače se ne broji)")
    c.add_argument("--forecast", action="store_true", help="prognoza s izmjerenim D1/D7")
    add_install_args(c, required=False)
    c.add_argument("--out", help="zapiši markdown i u ovaj fajl")

    a = sub.add_parser("aptabase", help="izvještaj iz Aptabase CSV exporta (retencija, prihod, ekonomija, "
                                        "leveli, tutorijal, greške)")
    a.add_argument("--csv", required=True, help="Aptabase export (Export → CSV)")
    a.add_argument("--today", type=iso_date, help="računaj do ovog datuma (default: dan zadnjeg događaja)")
    a.add_argument("--since", type=iso_date, help="retencija samo za kohorte instalirane od ovog datuma")
    a.add_argument("--forecast", action="store_true", help="prognoza s izmjerenim D1/D7")
    add_install_args(a, required=False)
    a.add_argument("--out", help="zapiši markdown i u ovaj fajl")
    return p


def emit(lines: list, out_path: str = None) -> None:
    text = "\n".join(lines) + "\n"
    sys.stdout.write(text)
    if out_path:
        with open(out_path, "w", encoding="utf-8", newline="\n") as f:
            f.write(text)
        print(f"Zapisano: {out_path}", file=sys.stderr)


def write_dau_csv(path: str, schedule: list, dau: list, curve: Curve) -> None:
    with open(path, "w", encoding="utf-8", newline="") as f:
        w = csv.writer(f)
        w.writerow(["dan", "instalacije", "ukupno_instalacija", "dau", "r"])
        for d, (n, cum, x) in enumerate(zip(schedule, accumulate(schedule), dau)):
            w.writerow([d, f"{n:.2f}", f"{cum:.2f}", f"{x:.2f}", f"{curve.r(d):.5f}"])
    print(f"Zapisano: {path}", file=sys.stderr)


def main(argv: list = None) -> None:
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(encoding="utf-8")
    parser = build_parser()
    args = parser.parse_args(argv)

    if args.cmd == "forecast":
        try:
            curve = make_curve(args.d1, args.d7, args.d14, args.d30)
        except ValueError as e:
            parser.error(str(e))
        schedule, text = schedule_from_args(parser, args)
        measured = {t: v for t, v in ((1, args.d1), (7, args.d7), (14, args.d14), (30, args.d30))
                    if v is not None}
        head = ["# Prognoza igrača", "",
                "Ulaz: " + " · ".join(f"D{t} {pct(v)}" for t, v in measured.items())
                + f" · {text} · {args.days} dana", ""]
        body, dau = forecast_lines(curve, schedule, text, measured,
                                   fitted=args.d14 is not None or args.d30 is not None)
        emit(head + body, args.out)
        if args.csv:
            write_dau_csv(args.csv, schedule, dau, curve)

    elif args.cmd == "scenarios":
        if (args.d1 is None) != (args.d7 is None):
            parser.error("--d1 i --d7 idu zajedno")
        try:
            lines = scenarios_lines(args.d1, args.d7)
        except ValueError as e:
            parser.error(str(e))
        emit(lines, args.out)

    elif args.cmd == "cohort":
        if args.forecast and args.installs is None and args.launch is None:
            parser.error("--forecast traži --installs N ili --launch N")
        try:
            testers, warnings = read_testers(args.csv)
        except OSError as e:
            parser.error(f"ne mogu pročitati {args.csv}: {e}")
        lines, ret = cohort_lines(testers, warnings, args.today, args.csv, args.count_copy_day)
        if args.forecast and testers:
            schedule, text = schedule_from_args(parser, args)
            lines += cohort_forecast_lines(ret, schedule, text)
        emit(lines, args.out)

    elif args.cmd == "aptabase":
        if args.forecast and args.installs is None and args.launch is None:
            parser.error("--forecast traži --installs N ili --launch N")
        try:
            events, warnings = read_aptabase(args.csv)
        except OSError as e:
            parser.error(f"ne mogu pročitati {args.csv}: {e}")
        lines, ret = aptabase_lines(events, warnings, args.csv, args.today, args.since)
        if args.forecast and events:
            schedule, text = schedule_from_args(parser, args)
            lines += cohort_forecast_lines(ret, schedule, text)
        emit(lines, args.out)


if __name__ == "__main__":
    main()
