"""Review sheet: old vs new app icon (Play sizes, launcher crop, themed mono, splash), for the owner.

    python scripts/art/icon_review_sheet.py <old_icon_512.png> <out.png>
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, "marketing", "store", "design", "source", "icon3d")
BRAND = os.path.join(ROOT, "game", "assets", "branding")
GREY = (150, 150, 150)
MUTED = (120, 110, 110)


def font(size: int, bold: bool = False) -> ImageFont.ImageFont:
	for name in (("arialbd.ttf" if bold else "arial.ttf"), "DejaVuSans.ttf"):
		try:
			return ImageFont.truetype(name, size)
		except OSError:
			pass
	return ImageFont.load_default()


def rounded(img: Image.Image, size: int, frac: float = 0.2) -> Image.Image:
	img = img.convert("RGBA").resize((size, size), Image.LANCZOS)
	m = Image.new("L", (size * 4, size * 4), 0)
	ImageDraw.Draw(m).rounded_rectangle([0, 0, size * 4 - 1, size * 4 - 1], radius=int(size * 4 * frac), fill=255)
	out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
	out.paste(img, (0, 0), m.resize((size, size), Image.LANCZOS))
	return out


def adaptive_crop(fg: Image.Image, bg: Image.Image) -> Image.Image:
	"""What a launcher shows: the middle 72 dp of the 108 dp layers."""
	comp = bg.convert("RGBA").copy()
	comp.alpha_composite(fg.convert("RGBA"))
	return comp.crop((72, 72, 360, 360))


def themed(mono: Image.Image) -> Image.Image:
	base = Image.new("RGBA", mono.size, (214, 228, 255, 255))
	ink = Image.new("RGBA", mono.size, (40, 60, 110, 255))
	ink.putalpha(mono.getchannel("A"))
	base.alpha_composite(ink)
	return base.crop((72, 72, 360, 360))


def main() -> int:
	old = Image.open(sys.argv[1]).convert("RGBA")
	out_path = sys.argv[2]
	new = Image.open(os.path.join(SRC, "icon_512.png")).convert("RGBA")
	fg = Image.open(os.path.join(SRC, "icon_adaptive_fg_432.png"))
	bg = Image.open(os.path.join(SRC, "icon_adaptive_bg_432.png"))
	mono = Image.open(os.path.join(SRC, "icon_mono_432.png")).convert("RGBA")
	splash = Image.open(os.path.join(BRAND, "splash_pip.png")).convert("RGBA")

	sheet = Image.new("RGBA", (1600, 1180), (255, 248, 240, 255))
	d = ImageDraw.Draw(sheet)
	d.text((40, 28), "Merge Meadow — nova 3D ikona (2026-12-11)", fill=(60, 52, 56), font=font(34, True))

	d.text((40, 92), "Sada (2D, Claude Design)", fill=MUTED, font=font(22))
	d.text((470, 92), "Nova (3D render)", fill=MUTED, font=font(22, True))
	sheet.alpha_composite(rounded(old, 380), (40, 126))
	sheet.alpha_composite(rounded(new, 380), (470, 126))

	d.text((900, 92), "Splash pri pokretanju", fill=MUTED, font=font(22))
	sheet.alpha_composite(splash.resize((300, 300), Image.LANCZOS), (900, 126))
	d.text((1240, 92), "Launcher (krug / zaobljeno)", fill=MUTED, font=font(22))
	ac = adaptive_crop(fg, bg)
	sheet.alpha_composite(rounded(ac, 150, 0.5), (1240, 126))
	sheet.alpha_composite(rounded(ac, 150, 0.25), (1400, 126))
	d.text((1240, 300), "Tema (Android 13+)", fill=MUTED, font=font(22))
	sheet.alpha_composite(rounded(themed(mono), 150, 0.5), (1240, 334))

	y0 = 560
	panels = [((255, 255, 255), (32, 33, 36), "Play (svijetla tema)"), ((32, 33, 36), (232, 234, 237), "Play (tamna tema)")]
	for i, (bgc, fgc, label) in enumerate(panels):
		x0 = 40 + i * 780
		d.rounded_rectangle([x0, y0, x0 + 740, y0 + 580], radius=24, fill=bgc)
		d.text((x0 + 24, y0 + 18), label, fill=fgc, font=font(22, True))
		for j, (img, name) in enumerate(((old, "Merge Meadow (sada)"), (new, "Merge Meadow: Cozy Flower Run"))):
			yy = y0 + 70 + j * 120
			sheet.alpha_composite(rounded(img, 96), (x0 + 24, yy))
			d.text((x0 + 140, yy + 18), name, fill=fgc, font=font(22))
			d.text((x0 + 140, yy + 52), "Casual · Merge · Runner", fill=GREY, font=font(18))
		d.text((x0 + 24, y0 + 300), "sada", fill=GREY, font=font(18))
		d.text((x0 + 24, y0 + 440), "nova", fill=GREY, font=font(18))
		for j, img in enumerate((old, new)):
			xx = x0 + 80
			base = y0 + 300 + j * 140
			for s in (128, 96, 72, 56, 48):
				sheet.alpha_composite(rounded(img, s), (xx, base + (128 - s)))
				xx += s + 16
	sheet.convert("RGB").save(out_path)
	return 0


if __name__ == "__main__":
	sys.exit(main())
