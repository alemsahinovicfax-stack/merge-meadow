# A/B: ubaci jedan pravi bug u kod igre (apply IME) ili vrati sve (restore). Kopije bajt-tacno.
# Rezervne kopije idu u %TEMP%\mm_ab_backup (ne u repo).
import sys, os, shutil, tempfile
HERE = os.path.dirname(os.path.abspath(__file__))
WT = os.path.normpath(os.path.join(HERE, "..", "..", "..", "..", "game", "scripts")) + os.sep
BK = os.path.join(tempfile.gettempdir(), "mm_ab_backup") + os.sep
INJ = {
    # journal_claim: kristal se nikad ne ljulja
    "wobble_flat": ("ui/journal_claim_fx.gd",
                    "const WOBBLE_DEG := 5.0",
                    "const WOBBLE_DEG := 0.0"),
    # journal_claim: zaglavlje skoci na novi zbir odmah na tap (coini u zraku se ne zadrzavaju)
    "header_jump": ("meta/meta_hub_controller.gd",
                    "_harvest_air[\"coin\"] = int(_harvest_air[\"coin\"]) + coins",
                    "_harvest_air[\"coin\"] = int(_harvest_air[\"coin\"]) + 0 * coins"),
    # muncher_rig: odmrzavanje samo zadnjih 0,1 s
    "thaw_short": ("camp/arena_pest.gd",
                   "const FREEZE_OUT_SEC := 0.25",
                   "const FREEZE_OUT_SEC := 0.1"),
    # muncher_rig: prvo budjenje preskoci m_awake
    "no_awake": ("camp/arena_pest.gd",
                 "_rig.play(\"m_awake\")",
                 "pass"),
}


def apply(name):
    rel, old, new = INJ[name]
    p = WT + rel
    raw = open(p, "rb").read()
    crlf = b"\r\n" in raw
    s = raw.decode("utf-8").replace("\r\n", "\n")
    if s.count(old) != 1:
        sys.exit("%s: pattern count %d" % (name, s.count(old)))
    os.makedirs(BK, exist_ok=True)
    bk = BK + rel.replace("/", "__")
    if not os.path.exists(bk):
        shutil.copyfile(p, bk)
    s = s.replace(old, new)
    if crlf:
        s = s.replace("\n", "\r\n")
    open(p, "wb").write(s.encode("utf-8"))
    print("applied", name, "->", rel)


def restore():
    if not os.path.isdir(BK):
        print("nothing to restore")
        return
    for f in os.listdir(BK):
        rel = f.replace("__", "/")
        shutil.copyfile(BK + f, WT + rel)
        os.remove(BK + f)
        print("restored", rel)


if sys.argv[1] == "restore":
    restore()
elif sys.argv[1] == "apply":
    for n in sys.argv[2:]:
        apply(n)
