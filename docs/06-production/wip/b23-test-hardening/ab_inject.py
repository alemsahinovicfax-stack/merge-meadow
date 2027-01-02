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
    # upgrade_sheet_v2: let cvjetica traje 0,6 s duze nego sto kartica javlja (flight_time)
    "flight_slow": ("ui/popup/upgrade_card.gd",
                    "_scatter.fly_time = FLY_TIME",
                    "_scatter.fly_time = FLY_TIME + 0.6"),
    # upgrade_sheet_v2: let cvjetica stigne 0,25 s prerano (flight_slow test NE hvata: rezervni tajmer
    # u igri, flight_time + 0,3 s, ugasi is_flying prije sporih komada — ograničenje i stare provjere)
    "flight_fast": ("ui/popup/upgrade_card.gd",
                    "_scatter.fly_time = FLY_TIME",
                    "_scatter.fly_time = 0.05"),
    # audio: duck ne stisa muziku
    "duck_flat": ("autoload/audio_manager.gd",
                  "_duck_tween.tween_method(_set_duck, _duck_db, amount_db, 0.06)",
                  "_duck_tween.tween_method(_set_duck, _duck_db, 0.0, 0.06)"),
    # arena_session_end: Pip mijenja tacku pogleda svaki frejm (ne najvise 10x u s)
    "look_every_zero": ("camp/merge_arena_controller.gd",
                        "const PIP_LOOK_EVERY := 0.1",
                        "const PIP_LOOK_EVERY := 0.0"),
    # run_revive_resume: poslije Revive nema ubrzanja (odmah puna brzina)
    "ramp_none": ("run/run_controller.gd",
                  "const REVIVE_K0 := 0.4",
                  "const REVIVE_K0 := 1.0"),
    # settings_screen / hub_chrome: X ne zatvara Settings
    "settings_no_close": ("ui/settings_screen.gd",
                          "func close() -> void:\n\tif _closing:",
                          "func close() -> void:\n\tif true:"),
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
