"""K2: montaža store videa (ffmpeg) iz AVI-ja koji snimi scripts/store-media/record.ps1.

Čita oznake „REC <ime> IN|OUT <s>“ iz work/store_video.log, reže kadrove po scenariju iz
docs/06-production/build-23/featuring-store-paket.md § 5.2, dodaje natpise (pilula kao u CD paketu),
završni kadar (k3/endcard.png iz build_k3.py) i zvuk: muzika iz igre (game/assets/audio/music) +
efekti iz samog snimka (bus SFX). Nema tuđih traka.

    python scripts/store-media/edit_video.py            # trailer 1080x1920 (≤ 30 s) i varijanta 15 s
    python scripts/store-media/edit_video.py --list     # samo ispiše kadrove i vremena

Izlaz: marketing/store-media/merge_meadow_trailer_1080x1920.mp4 i ..._15s_1080x1920.mp4 (ne commitaju se).
"""
from __future__ import annotations

import argparse
import re
import subprocess
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

REPO = Path(__file__).resolve().parents[2]
MEDIA = REPO / "marketing" / "store-media"
FONT = REPO / "marketing" / "store" / "design" / "source" / "fonts" / "Nunito-Variable.ttf"
MUSIC = REPO / "game" / "assets" / "audio" / "music" / "country_bloom_run.ogg"

# (kadar, dio iz loga, početak u sekundama od REC IN, dužina, natpis ili None)
# Natpis koji važi za više kadrova zaredom piše se samo na prvom (prefiks „+“ = nastavak prethodnog).
SHOTS = [
    ("k01", "run", 0.0, 4.0, "Run for seeds"),
    ("k02", "run", 4.0, 2.0, None),
    ("k03", "finish", 1.7, 2.2, None),
    ("k04", "arena", 0.3, 4.5, "Merge two of a kind"),
    ("k05", "arena", 4.8, 2.0, None),
    ("k06", "field", 0.0, 4.0, "Watch your meadow bloom"),
    ("k07a", "meadow_frost_orchard", 0.3, 1.0, "8 meadows to explore"),
    ("k07b", "meadow_lantern_meadow", 0.3, 1.0, "+"),
    ("k07c", "meadow_starfall_glade", 0.3, 1.0, "+"),
    ("k07d", "meadow_ember_fen", 0.3, 1.5, "+"),
    ("k08", "endless", 0.0, 3.0, "Beat your best"),
    ("k09", "endcard", 0.0, 2.0, None),
]
# Varijanta za Shorts/TikTok: isti kadrovi, kraće trajanje (id, sekundi) → ~14 s.
SHORT = [("k01", 3.0), ("k04", 3.5), ("k06", 2.5), ("k07a", 0.75), ("k07b", 0.75), ("k07c", 0.75),
         ("k07d", 1.0), ("k09", 1.5)]
FADE = 0.2


def ff(*args: str) -> None:
    cmd = ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", *args]
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode != 0:
        sys.exit("ffmpeg pao:\n" + " ".join(cmd) + "\n" + r.stderr[-3000:])


def probe(path: Path, entries: str) -> str:
    r = subprocess.run(["ffprobe", "-v", "error", "-show_entries", entries, "-of", "default=nw=1", str(path)],
                       capture_output=True, text=True)
    return r.stdout.strip()


def markers(work: Path) -> dict[str, dict]:
    """Oznake iz svih <ime>.log u work/ (uz <ime>.avi); za svaki dio važi najnoviji log koji ga ima."""
    out: dict[str, dict] = {}
    for log in sorted(work.glob("*.log"), key=lambda p: p.stat().st_mtime):
        avi = log.with_suffix(".avi")
        if log.name.endswith(".err.log") or not avi.exists():
            continue
        found: dict[str, dict] = {}
        for line in log.read_text(encoding="utf-8", errors="replace").splitlines():
            m = re.match(r"^REC (\S+) (IN|OUT) ([0-9.]+)", line.strip())
            if m:
                found.setdefault(m.group(1), {"avi": avi})[m.group(2)] = float(m.group(3))
        out.update(found)
    return out


def plate(text: str, path: Path) -> None:
    """Providna 1080x1920 pločica: tamna pilula, topla bijela slova, gornja trećina (ispod HUD-a)."""
    img = Image.new("RGBA", (1080, 1920), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    font = ImageFont.truetype(str(FONT), 76)
    try:
        font.set_variation_by_axes([800])
    except OSError:
        pass
    box = d.textbbox((0, 0), text, font=font)
    tw, th = box[2] - box[0], box[3] - box[1]
    pw, ph = tw + 2 * 56, th + 2 * 34
    x0, y0 = (1080 - pw) // 2, 300 - ph // 2
    d.rounded_rectangle((x0, y0 + 10, x0 + pw, y0 + ph + 10), radius=ph // 2, fill=(45, 52, 54, 70))
    d.rounded_rectangle((x0, y0, x0 + pw, y0 + ph), radius=ph // 2, fill=(45, 52, 54, 235))
    d.text((x0 + 56 - box[0], y0 + 34 - box[1]), text, font=font, fill=(255, 248, 240, 255))
    img.save(path)


def build(plan: list[tuple[str, float | None]], out: Path, work: Path, rec: dict, endcard: Path) -> None:
    """plan = [(id kadra, trajanje ili None za ono iz SHOTS)], redom."""
    cut = work / "cut"
    cut.mkdir(parents=True, exist_ok=True)
    by_id = {s[0]: s for s in SHOTS}
    shots = []
    for sid, d in plan:
        _, part, off, dur, cap = by_id[sid]
        shots.append((sid, part, off, d if d is not None else dur, cap))
    t = 0.0
    caps: list[list] = []  # [tekst, od, do]
    vids, auds = [], []
    for sid, part, off, dur, cap in shots:
        v, a = cut / f"{sid}_{dur:g}.mp4", cut / f"{sid}_{dur:g}.wav"
        if part == "endcard":
            ff("-loop", "1", "-t", f"{dur}", "-i", str(endcard), "-vf", "fps=30,format=yuv420p,fade=t=in:st=0:d=0.3",
               "-c:v", "libx264", "-preset", "slow", "-crf", "18", "-r", "30", str(v))
            ff("-f", "lavfi", "-t", f"{dur}", "-i", "anullsrc=r=48000:cl=stereo", "-c:a", "pcm_s16le", str(a))
        else:
            if part not in rec or "IN" not in rec[part]:
                sys.exit(f"{sid}: u logu nema „REC {part} IN“ — snimi taj dio (record.ps1 -Parts …)")
            avi = rec[part]["avi"]
            start = rec[part]["IN"] + off
            end = rec[part].get("OUT", start + dur)
            if start + dur > end + 0.05:
                print(f"UPOZORENJE {sid}: traži do {start + dur:.2f} s, a dio {part} završava na {end:.2f} s")
            ff("-ss", f"{start:.3f}", "-i", str(avi), "-t", f"{dur}", "-vf", "fps=30,format=yuv420p",
               "-c:v", "libx264", "-preset", "slow", "-crf", "18", "-r", "30", "-an", str(v))
            ff("-ss", f"{start:.3f}", "-i", str(avi), "-t", f"{dur}", "-vn", "-ac", "2", "-ar", "48000",
               "-af", f"apad=whole_dur={dur}", "-c:a", "pcm_s16le", str(a))
        vids.append(v)
        auds.append(a)
        if cap == "+" and caps:
            caps[-1][2] = t + dur
        elif cap:
            caps.append([cap, t, t + dur])
        t += dur
    total = t
    lst = work / f"{out.stem}_concat.txt"
    lst.write_text("".join(f"file '{p.as_posix()}'\n" for p in vids), encoding="utf-8")
    video = work / f"{out.stem}_video.mp4"
    ff("-f", "concat", "-safe", "0", "-i", str(lst), "-c", "copy", str(video))
    alst = work / f"{out.stem}_concat_audio.txt"
    alst.write_text("".join(f"file '{p.as_posix()}'\n" for p in auds), encoding="utf-8")
    sfx = work / f"{out.stem}_sfx.wav"
    ff("-f", "concat", "-safe", "0", "-i", str(alst), "-c", "copy", str(sfx))

    # Natpisi (fade 0,2 s) + muzika (fade in 0,3 s, out 1,5 s) i efekti ispod nje.
    inputs = ["-i", str(video), "-i", str(sfx), "-i", str(MUSIC)]
    chain = "[0:v]null[v0]"
    for i, (text, a, b) in enumerate(caps):
        p = work / f"{out.stem}_plate_{i}.png"
        plate(text, p)
        inputs += ["-loop", "1", "-t", f"{total}", "-i", str(p)]
        k = 3 + i
        chain += (f";[{k}:v]format=rgba,fade=t=in:st={a:.3f}:d={FADE}:alpha=1,"
                  f"fade=t=out:st={b - FADE:.3f}:d={FADE}:alpha=1[p{i}];"
                  f"[v{i}][p{i}]overlay=0:0:enable='between(t,{a:.3f},{b:.3f})'[v{i + 1}]")
    vlast = f"v{len(caps)}"
    chain += (f";[2:a]atrim=0:{total:.3f},asetpts=N/SR/TB,volume=0.8,afade=t=in:st=0:d=0.3,"
              f"afade=t=out:st={total - 1.5:.3f}:d=1.5[m];[1:a]volume=0.6[s];"
              f"[m][s]amix=inputs=2:normalize=0:duration=first[a]")
    ff(*inputs, "-filter_complex", chain, "-map", f"[{vlast}]", "-map", "[a]", "-t", f"{total:.3f}",
       "-c:v", "libx264", "-preset", "slow", "-crf", "18", "-pix_fmt", "yuv420p", "-r", "30",
       "-c:a", "aac", "-b:a", "160k", "-ar", "48000", "-movflags", "+faststart", str(out))
    info = probe(out, "format=duration:stream=width,height,codec_name")
    print(f"{out.relative_to(REPO)}  ({total:.1f} s planirano)\n  " + info.replace("\n", " · "))
    for text, a, b in caps:
        print(f"  natpis {a:5.2f}–{b:5.2f} s  {text}")


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--work", default=str(MEDIA / "work"))
    ap.add_argument("--list", action="store_true")
    a = ap.parse_args()
    work = Path(a.work).resolve()
    rec = markers(work)
    if a.list:
        for name, m in rec.items():
            print(f"{name:28s} IN {m.get('IN', -1):8.3f}  OUT {m.get('OUT', -1):8.3f}  "
                  f"({m.get('OUT', 0) - m.get('IN', 0):.2f} s)  {m['avi'].name}")
        return
    endcard = MEDIA / "k3" / "endcard.png"
    for p in (endcard, MUSIC):
        if not p.exists():
            sys.exit(f"Nema {p}")
    build([(s[0], None) for s in SHOTS], MEDIA / "merge_meadow_trailer_1080x1920.mp4", work, rec, endcard)
    build(SHORT, MEDIA / "merge_meadow_trailer_15s_1080x1920.mp4", work, rec, endcard)


if __name__ == "__main__":
    main()
