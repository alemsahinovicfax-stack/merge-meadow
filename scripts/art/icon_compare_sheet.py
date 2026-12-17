"""Side-by-side icon check at Play / launcher sizes, on light and dark backgrounds.

    python scripts/art/icon_compare_sheet.py out.png label1=icon1.png label2=icon2.png ...

Each icon gets Play's rounded square (corner radius 20 % of the size) and the launcher circle,
at 192, 128, 96, 64 and 48 px.
"""
import sys

from PIL import Image, ImageDraw, ImageFont

SIZES = [192, 128, 96, 64, 48]


def mask_round(size: int, radius_frac: float) -> Image.Image:
	m = Image.new("L", (size * 4, size * 4), 0)
	ImageDraw.Draw(m).rounded_rectangle([0, 0, size * 4 - 1, size * 4 - 1], radius=int(size * 4 * radius_frac), fill=255)
	return m.resize((size, size), Image.LANCZOS)


def mask_circle(size: int) -> Image.Image:
	m = Image.new("L", (size * 4, size * 4), 0)
	ImageDraw.Draw(m).ellipse([0, 0, size * 4 - 1, size * 4 - 1], fill=255)
	return m.resize((size, size), Image.LANCZOS)


def main() -> int:
	out = sys.argv[1]
	items = []
	for arg in sys.argv[2:]:
		label, path = arg.split("=", 1)
		items.append((label, Image.open(path).convert("RGBA")))
	pad = 24
	row_h = max(SIZES) + 40
	col_w = sum(SIZES) + pad * (len(SIZES) + 1)
	w = col_w * 2 + pad
	h = row_h * len(items) * 2 + pad * 2
	sheet = Image.new("RGB", (w, h), (255, 255, 255))
	dark = Image.new("RGB", (col_w, h), (32, 33, 36))
	sheet.paste(dark, (col_w + pad, 0))
	draw = ImageDraw.Draw(sheet)
	try:
		font = ImageFont.truetype("arial.ttf", 18)
	except OSError:
		font = ImageFont.load_default()
	y = pad
	for label, img in items:
		for shape in ("round", "circle"):
			for side in (0, 1):
				x = pad + side * (col_w + pad)
				draw.text((x, y), "%s (%s)" % (label, "Play" if shape == "round" else "launcher"), fill=(120, 120, 120) if side == 0 else (200, 200, 200), font=font)
				for s in SIZES:
					ic = img.resize((s, s), Image.LANCZOS)
					m = mask_round(s, 0.20) if shape == "round" else mask_circle(s)
					sheet.paste(ic, (x, y + 26 + (max(SIZES) - s)), m)
					x += s + pad
			y += row_h
	sheet.save(out)
	return 0


if __name__ == "__main__":
	sys.exit(main())
