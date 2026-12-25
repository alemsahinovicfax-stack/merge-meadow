"""Build 24 integration: renumber the build 24 error catalog entries #118-#126 and their references."""
import re

ROOT = "C:/Users/Alem/Desktop/Mobilna igra/.claude/worktrees/quizzical-boyd-46890b/"


def rw(path, fn):
    raw = open(ROOT + path, "rb").read()
    bom = raw.startswith(b"\xef\xbb\xbf")
    s = raw.decode("utf-8-sig")
    crlf = "\r\n" in s
    s = s.replace("\r\n", "\n")
    s = fn(s)
    if crlf:
        s = s.replace("\n", "\r\n")
    out = s.encode("utf-8")
    if bom:
        out = b"\xef\xbb\xbf" + out
    open(ROOT + path, "wb").write(out)


# Zaglavlja iza #117 (integracija build 23), redom pojavljivanja: (stari broj, početak naslova, novi).
HEADS = [
    ("#112", "model `b24_economy_sim`", "#118"),
    ("#110", "Android plugin ne prevodi", "#119"),
    ("#117", "vremenski prozor provjeren", "#120"),
    ("#119", "natpis u FlyLayeru", "#121"),
    ("#110", "Nibbs pojede sjemenku", "#122"),
    ("#119", "smoke u Areni: stanje", "#123"),
    ("#115", "smoke: potez prstom", "#124"),
    ("#118", "smoke provjerava položaj", "#125"),
    ("#120", "Shop u hubu pravi atlas", "#126"),
]


def catalog(s):
    for old, title, new in HEADS:
        a = "## %s — %s" % (old, title)
        assert s.count(a) == 1, a
        s = s.replace(a, "## %s — %s" % (new, title))
    return s


rw("docs/05-technical/godot/greske-katalog.md", catalog)

# Reference: (fajl, tekst koji mora postojati tačno jednom, zamjena).
REFS = [
    ("docs/07-meta/changelog.md", "40 MB. Katalog #120.", "40 MB. Katalog #126."),
    ("docs/07-meta/changelog.md", "(provjera početka puta, katalog #118)", "(provjera početka puta, katalog #125)"),
    ("docs/07-meta/changelog.md", "sam prolazi). Katalog #115.", "sam prolazi). Katalog #124."),
    ("docs/07-meta/changelog.md", "ni kao zaštita u dubinu. Katalog #110.", "ni kao zaštita u dubinu. Katalog #122."),
    ("docs/07-meta/changelog.md", "#119 (smoke u Areni", "#123 (smoke u Areni"),
    ("docs/07-meta/changelog.md", "Katalog #117 i #119. Odluke za vlasnika (8)", "Katalog #120 i #121. Odluke za vlasnika (8)"),
    ("docs/07-meta/changelog.md", "[[greske-katalog]] #110: WorkManager", "[[greske-katalog]] #119: WorkManager"),
    ("docs/06-production/build-24/arena.md", "ispravka + katalog #110 |", "ispravka + katalog #122 |"),
    ("docs/06-production/build-24/journal-sezona.md", "katalog grešaka #115 (potez prstom", "katalog grešaka #124 (potez prstom"),
    ("docs/06-production/build-24/kozmetika-2.md", "čeka do 3 s, katalog #120)", "čeka do 3 s, katalog #126)"),
    ("docs/06-production/build-24/kozmetika-2.md", "(§ 5, katalog #120)", "(§ 5, katalog #126)"),
    ("docs/06-production/build-24/notifikacije.md", "[[greske-katalog]] #110)", "[[greske-katalog]] #119)"),
    ("docs/06-production/build-24/pip-polje.md", "Katalog #118.", "Katalog #125."),
    ("docs/06-production/build-24/run.md", "(katalog #117)", "(katalog #120)"),
    ("docs/06-production/build-24/run.md", "provjereno smokeom; katalog #119.", "provjereno smokeom; katalog #121."),
    ("game/scripts/dev/season_home_smoke.gd", "nasumičnog cilja (katalog #118)", "nasumičnog cilja (katalog #125)"),
]

for path, old, new in REFS:
    def fn(s, old=old, new=new, path=path):
        assert s.count(old) == 1, (path, old, s.count(old))
        return s.replace(old, new)
    rw(path, fn)
print("ok", len(HEADS), "headings,", len(REFS), "refs")
