"""Merge Meadow — 3D Pip app icon renderer.

Renders scripts/art/pip_icon_3d.glsl on the GPU through a hidden OpenGL context (moderngl, no window),
sums jittered passes in numpy, then blooms, tone maps and downsamples with Pillow.

    python scripts/art/pip_icon_3d.py preview --size 512 --samples 8 --out <png>
    python scripts/art/pip_icon_3d.py icons [--variant 0]   # writes the icon master set

Needs: pip install --user numpy pillow moderngl
"""
from __future__ import annotations

import argparse
import os
import sys
import time

import moderngl
import numpy as np
from PIL import Image, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
SHADER = os.path.join(HERE, "pip_icon_3d.glsl")
ICON_DIR = os.path.join(ROOT, "marketing", "store", "design", "source", "icon3d")

VS = """
#version 330
in vec2 in_pos;
void main() { gl_Position = vec4(in_pos, 0.0, 1.0); }
"""

# Adaptive icon: 108 dp canvas, the launcher shows the middle 72 dp -> store framing * 1.5.
ADAPTIVE_ZOOM = 1.5
# Chosen store framing (close-up: face + flower). Adaptive layers use the same framing * ADAPTIVE_ZOOM.
STORE_ZOOM = 0.86
STORE_SHIFT = (-0.02, -0.16)
SATURATION = 1.10
CONTRAST = 0.10


class Renderer:
	def __init__(self) -> None:
		self.ctx = moderngl.create_standalone_context()
		with open(SHADER, encoding="utf-8") as f:
			src = f.read()
		self.prog = self.ctx.program(vertex_shader=VS, fragment_shader=src)
		vbo = self.ctx.buffer(np.array([-1, -1, 3, -1, -1, 3], dtype="f4").tobytes())
		self.vao = self.ctx.vertex_array(self.prog, [(vbo, "2f", "in_pos")])
		self.contour = 0.0

	def _set(self, name: str, value) -> None:
		if name in self.prog:
			self.prog[name].value = value

	def render(self, size: int, samples: int, mode: int, variant: int = 0, zoom: float = 1.0,
			shift: tuple[float, float] = (0.0, 0.0), tile: int = 512) -> np.ndarray:
		"""Average of `samples` jittered passes, linear HDR, shape (size, size, 4), row 0 = top."""
		tex = self.ctx.texture((size, size), 4, dtype="f4")
		fbo = self.ctx.framebuffer([tex])
		fbo.use()
		self._set("uRes", (float(size), float(size)))
		self._set("uMode", mode)
		self._set("uVariant", variant)
		self._set("uZoom", zoom)
		self._set("uShift", shift)
		self._set("uContour", self.contour)
		acc = np.zeros((size, size, 4), dtype=np.float64)
		for s in range(samples):
			self._set("uFrame", s)
			# Tiles keep each draw short (Windows resets the GPU on draws over ~2 s).
			for ty in range(0, size, tile):
				for tx in range(0, size, tile):
					self.ctx.scissor = (tx, ty, min(tile, size - tx), min(tile, size - ty))
					self.vao.render(moderngl.TRIANGLES)
					self.ctx.finish()
			self.ctx.scissor = None
			acc += np.frombuffer(tex.read(), dtype="f4").reshape(size, size, 4)
		fbo.release()
		tex.release()
		return (acc / samples)[::-1].astype(np.float32)


# ---------------------------------------------------------------- post

def _box_blur(img: np.ndarray, r: int) -> np.ndarray:
	if r < 1:
		return img
	out = img
	for axis in (0, 1):
		c = np.cumsum(np.pad(out, [(r + 1, r) if a == axis else (0, 0) for a in range(out.ndim)], mode="edge"), axis=axis)
		hi = np.take(c, np.arange(2 * r + 1, c.shape[axis]), axis=axis)
		lo = np.take(c, np.arange(0, c.shape[axis] - 2 * r - 1), axis=axis)
		out = (hi - lo) / (2 * r + 1)
	return out


def gaussian(img: np.ndarray, sigma: float) -> np.ndarray:
	# three box blurs ~ gaussian
	r = max(1, int(round(sigma * 0.95)))
	out = img
	for _ in range(3):
		out = _box_blur(out, r)
	return out


def bloom(rgb: np.ndarray, threshold: float = 1.0, strength: float = 0.22) -> np.ndarray:
	lum = rgb @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
	bright = rgb * (np.clip(lum - threshold, 0.0, None) / np.maximum(lum, 1e-4))[..., None]
	s = rgb.shape[0]
	b = gaussian(bright, s * 0.008) * 0.55 + gaussian(bright, s * 0.025) * 0.45
	return rgb + b * strength


def aces(x: np.ndarray) -> np.ndarray:
	a, b, c, d, e = 2.51, 0.03, 2.43, 0.59, 0.14
	return np.clip((x * (a * x + b)) / (x * (c * x + d) + e), 0.0, 1.0)


def tonemap(rgb: np.ndarray, exposure: float = 0.85) -> np.ndarray:
	x = rgb * exposure
	# keep saturation in highlights: tone map luminance, rescale colour, blend with per-channel ACES
	lum = x @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
	tl = aces(lum)
	scaled = x * (tl / np.maximum(lum, 1e-5))[..., None]
	out = 0.6 * np.clip(scaled, 0.0, 1.0) + 0.4 * aces(x)
	out = np.power(np.clip(out, 0.0, 1.0), 1.0 / 2.2)
	# gentle saturation + contrast lift (display space)
	g = out @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
	out = g[..., None] + (out - g[..., None]) * SATURATION
	out = out + (out - 0.5) * CONTRAST * (1.0 - np.abs(out - 0.5) * 2.0)
	return np.clip(out, 0.0, 1.0)


def to_image(hdr: np.ndarray, out_size: int, alpha: bool = False, do_bloom: bool = True) -> Image.Image:
	rgb = hdr[..., :3]
	a = np.clip(hdr[..., 3], 0.0, 1.0)
	if alpha:
		# premultiplied coverage -> straight colour
		rgb = rgb / np.maximum(a, 1e-4)[..., None]
	if do_bloom:
		rgb = bloom(rgb)
	ldr = tonemap(rgb)
	if alpha:
		arr = np.dstack([ldr, a])
		img = Image.fromarray((arr * 255.0 + 0.5).astype(np.uint8), "RGBA")
	else:
		img = Image.fromarray((ldr * 255.0 + 0.5).astype(np.uint8), "RGB")
	if img.size[0] != out_size:
		img = img.resize((out_size, out_size), Image.LANCZOS)
	return img


def premultiplied_cover(hdr: np.ndarray) -> np.ndarray:
	"""Character-only pass: colour is already weighted by coverage (miss = 0)."""
	return hdr


def render_badge(r: "Renderer", samples: int, variant: int) -> None:
	"""Splash badge master: the adaptive icon as one picture (background + Pip), 1024 px.
	make_app_icons.gd cuts the circle out of it for the Android system splash and the boot splash."""
	hdr = r.render(2048, samples, 0, variant, STORE_ZOOM * ADAPTIVE_ZOOM, STORE_SHIFT)
	to_image(hdr, 1024).save(os.path.join(ICON_DIR, "icon_badge_1024.png"))


def main() -> int:
	ap = argparse.ArgumentParser()
	ap.add_argument("what", choices=["preview", "icons", "badge", "bg", "char", "mono"])
	ap.add_argument("--size", type=int, default=512)
	ap.add_argument("--samples", type=int, default=8)
	ap.add_argument("--variant", type=int, default=0)
	ap.add_argument("--zoom", type=float, default=1.0)
	ap.add_argument("--shift", type=float, nargs=2, default=(0.0, 0.0))
	ap.add_argument("--out", default="")
	ap.add_argument("--ss", type=int, default=2, help="supersampling factor before downsample")
	ap.add_argument("--contour", type=float, default=0.0)
	args = ap.parse_args()

	r = Renderer()
	r.contour = args.contour
	t0 = time.time()
	if args.what == "preview":
		hdr = r.render(args.size * args.ss, args.samples, 0, args.variant, args.zoom, tuple(args.shift))
		to_image(hdr, args.size).save(args.out)
	elif args.what == "bg":
		hdr = r.render(args.size, 1, 3, args.variant, args.zoom)
		to_image(hdr, args.size, do_bloom=False).save(args.out)
	elif args.what == "char":
		hdr = r.render(args.size * args.ss, args.samples, 1, args.variant, args.zoom)
		to_image(hdr, args.size, alpha=True).save(args.out)
	elif args.what == "mono":
		hdr = r.render(args.size * args.ss, args.samples, 2, args.variant, args.zoom)
		a = Image.fromarray((np.clip(hdr[..., 3], 0, 1) * 255 + 0.5).astype(np.uint8), "L")
		a = a.resize((args.size, args.size), Image.LANCZOS)
		white = Image.new("RGBA", a.size, (255, 255, 255, 0))
		white.putalpha(a)
		white.save(args.out)
	elif args.what == "icons":
		os.makedirs(ICON_DIR, exist_ok=True)
		v = args.variant
		# Store icon master 1024 + Play 512
		hdr = r.render(2048, args.samples, 0, v, STORE_ZOOM, STORE_SHIFT)
		big = to_image(hdr, 1024)
		big.save(os.path.join(ICON_DIR, "icon_1024.png"))
		big.resize((512, 512), Image.LANCZOS).save(os.path.join(ICON_DIR, "icon_512.png"))
		# Adaptive layers (432): same framing as the store icon inside the visible 72 dp
		fg_hdr = r.render(1728, args.samples, 1, v, STORE_ZOOM * ADAPTIVE_ZOOM, STORE_SHIFT)
		to_image(fg_hdr, 432, alpha=True).save(os.path.join(ICON_DIR, "icon_adaptive_fg_432.png"))
		bg_hdr = r.render(864, 4, 3, v, STORE_ZOOM * ADAPTIVE_ZOOM, STORE_SHIFT)
		to_image(bg_hdr, 432, do_bloom=False).save(os.path.join(ICON_DIR, "icon_adaptive_bg_432.png"))
		m_hdr = r.render(1728, 8, 2, v, STORE_ZOOM * ADAPTIVE_ZOOM, STORE_SHIFT)
		a = Image.fromarray((np.clip(m_hdr[..., 3], 0, 1) * 255 + 0.5).astype(np.uint8), "L").resize((432, 432), Image.LANCZOS)
		mono = Image.new("RGBA", (432, 432), (255, 255, 255, 0))
		mono.putalpha(a)
		mono.save(os.path.join(ICON_DIR, "icon_mono_432.png"))
		render_badge(r, args.samples, v)
	elif args.what == "badge":
		os.makedirs(ICON_DIR, exist_ok=True)
		render_badge(r, args.samples, args.variant)
	print("done in %.1f s" % (time.time() - t0))
	return 0


if __name__ == "__main__":
	sys.exit(main())
