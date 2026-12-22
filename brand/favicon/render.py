"""Render personal orbit-mark favicon kit (SVG / PNG / ICO).

No letterforms — circular disc + tilted orbital ring + satellite node.
Tuned for 16×16 readability. Showcase palette (slate + amber).

Run:

    python brand/favicon/render.py
"""

from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent
SHOWCASE_PUBLIC = ROOT.parents[1] / "showcase" / "public"

SIZE = 32
CIRCLE_INSET = 0.05

DARK = {
    "bg": "#0b1017",
    "ring": "#e0a045",
    "node": "#e6edf5",
}
LIGHT = {
    "bg": "#f2f5f8",
    "ring": "#c4852e",
    "node": "#0b1017",
}

ORBIT_CX, ORBIT_CY = 16.0, 16.0
ORBIT_RX, ORBIT_RY = 11.0, 7.2
ORBIT_ROT = math.radians(-28)
# Small gap so the ring feels open / in motion (not a flat O)
ORBIT_GAP_START = math.radians(48)
ORBIT_GAP_END = math.radians(78)
NODE_T = math.radians(210)
NODE_R = 2.1
STROKE_W = 2.2


def _hex_to_rgb(color: str) -> tuple[int, int, int]:
    c = color.lstrip("#")
    return int(c[0:2], 16), int(c[2:4], 16), int(c[4:6], 16)


def _orbit_point(t: float, cx: float, cy: float, rx: float, ry: float, rot: float) -> tuple[float, float]:
    x = rx * math.cos(t)
    y = ry * math.sin(t)
    cos_r, sin_r = math.cos(rot), math.sin(rot)
    return cx + x * cos_r - y * sin_r, cy + x * sin_r + y * cos_r


def _orbit_path_d(samples: int = 72) -> str:
    segments: list[list[tuple[float, float]]] = []
    current: list[tuple[float, float]] = []
    for i in range(samples + 1):
        t = -math.pi + (2 * math.pi) * i / samples
        tn = (t + 2 * math.pi) % (2 * math.pi)
        if ORBIT_GAP_START <= tn <= ORBIT_GAP_END:
            if len(current) >= 2:
                segments.append(current)
            current = []
            continue
        current.append(_orbit_point(t, ORBIT_CX, ORBIT_CY, ORBIT_RX, ORBIT_RY, ORBIT_ROT))
    if len(current) >= 2:
        segments.append(current)
    if not segments:
        segments = [
            [
                _orbit_point(-math.pi + (2 * math.pi) * i / samples, ORBIT_CX, ORBIT_CY, ORBIT_RX, ORBIT_RY, ORBIT_ROT)
                for i in range(samples + 1)
            ]
        ]
    parts: list[str] = []
    for seg in segments:
        parts.append(f"M {seg[0][0]:.2f} {seg[0][1]:.2f}")
        for x, y in seg[1:]:
            parts.append(f"L {x:.2f} {y:.2f}")
    return " ".join(parts)


def build_svg(palette: dict[str, str]) -> str:
    nx, ny = _orbit_point(NODE_T, ORBIT_CX, ORBIT_CY, ORBIT_RX, ORBIT_RY, ORBIT_ROT)
    c = SIZE / 2
    r = c - CIRCLE_INSET
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {SIZE} {SIZE}" role="img" aria-label="Orbit mark">
  <title>Orbit</title>
  <defs>
    <clipPath id="disc"><circle cx="{c}" cy="{c}" r="{r:.2f}"/></clipPath>
  </defs>
  <circle cx="{c}" cy="{c}" r="{r:.2f}" fill="{palette["bg"]}"/>
  <g clip-path="url(#disc)">
    <path d="{_orbit_path_d()}" fill="none" stroke="{palette["ring"]}" stroke-width="{STROKE_W:.2f}" stroke-linecap="round" stroke-linejoin="round"/>
    <circle cx="{nx:.2f}" cy="{ny:.2f}" r="{NODE_R}" fill="{palette["node"]}"/>
  </g>
</svg>
"""


def render_raster(palette: dict[str, str], px: int) -> Image.Image:
    ss = 4
    big = px * ss
    img = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    def sx(x: float) -> float:
        return x * big / SIZE

    def sy(y: float) -> float:
        return y * big / SIZE

    bg = _hex_to_rgb(palette["bg"]) + (255,)
    ring = _hex_to_rgb(palette["ring"]) + (255,)
    node = _hex_to_rgb(palette["node"]) + (255,)

    pad = CIRCLE_INSET * big / SIZE
    draw.ellipse([pad, pad, big - 1 - pad, big - 1 - pad], fill=bg)

    samples = 96
    stroke_w = max(2, round(STROKE_W * big / SIZE))
    orbit_pts: list[tuple[float, float]] = []
    for i in range(samples + 1):
        t = -math.pi + (2 * math.pi) * i / samples
        tn = (t + 2 * math.pi) % (2 * math.pi)
        if ORBIT_GAP_START <= tn <= ORBIT_GAP_END:
            if len(orbit_pts) >= 2:
                draw.line(orbit_pts, fill=ring, width=stroke_w, joint="curve")
            orbit_pts = []
            continue
        ox, oy = _orbit_point(t, ORBIT_CX, ORBIT_CY, ORBIT_RX, ORBIT_RY, ORBIT_ROT)
        orbit_pts.append((sx(ox), sy(oy)))
    if len(orbit_pts) >= 2:
        draw.line(orbit_pts, fill=ring, width=stroke_w, joint="curve")

    nx, ny = _orbit_point(NODE_T, ORBIT_CX, ORBIT_CY, ORBIT_RX, ORBIT_RY, ORBIT_ROT)
    nr = NODE_R * big / SIZE
    draw.ellipse([sx(nx) - nr, sy(ny) - nr, sx(nx) + nr, sy(ny) + nr], fill=node)

    mask = Image.new("L", (big, big), 0)
    ImageDraw.Draw(mask).ellipse([pad, pad, big - 1 - pad, big - 1 - pad], fill=255)
    img.putalpha(mask)

    return img.resize((px, px), Image.Resampling.LANCZOS)


def write_ico(path: Path, images: list[Image.Image]) -> None:
    images[0].save(
        path,
        format="ICO",
        sizes=[(im.width, im.height) for im in images],
        append_images=images[1:],
    )


def write_webmanifest(path: Path) -> None:
    path.write_text(
        """{
  "name": "Path & Approach Autopilot",
  "short_name": "AER1202",
  "icons": [
    { "src": "/android-chrome-192x192.png", "sizes": "192x192", "type": "image/png" },
    { "src": "/android-chrome-512x512.png", "sizes": "512x512", "type": "image/png" }
  ],
  "theme_color": "#0b1017",
  "background_color": "#0b1017",
  "display": "standalone"
}
""",
        encoding="utf-8",
    )


def main() -> None:
    dark_svg = build_svg(DARK)
    light_svg = build_svg(LIGHT)

    (ROOT / "favicon-dark.svg").write_text(dark_svg, encoding="utf-8")
    (ROOT / "favicon-light.svg").write_text(light_svg, encoding="utf-8")

    img16 = render_raster(DARK, 16)
    img32 = render_raster(DARK, 32)
    img48 = render_raster(DARK, 48)
    img180 = render_raster(DARK, 180)
    img192 = render_raster(DARK, 192)
    img512 = render_raster(DARK, 512)

    img16.save(ROOT / "favicon-16.png")
    img32.save(ROOT / "favicon-32.png")
    img48.save(ROOT / "favicon-48.png")
    img180.save(ROOT / "apple-touch-icon.png")
    img192.save(ROOT / "favicon-192.png")
    img512.save(ROOT / "favicon-512.png")
    write_ico(ROOT / "favicon.ico", [img16, img32, img48])
    write_webmanifest(ROOT / "site.webmanifest")

    # Showcase public
    SHOWCASE_PUBLIC.mkdir(parents=True, exist_ok=True)
    (SHOWCASE_PUBLIC / "favicon.svg").write_text(dark_svg, encoding="utf-8")
    img16.save(SHOWCASE_PUBLIC / "favicon-16.png")
    img32.save(SHOWCASE_PUBLIC / "favicon-32.png")
    img180.save(SHOWCASE_PUBLIC / "apple-touch-icon.png")
    img192.save(SHOWCASE_PUBLIC / "android-chrome-192x192.png")
    img512.save(SHOWCASE_PUBLIC / "android-chrome-512x512.png")
    write_ico(SHOWCASE_PUBLIC / "favicon.ico", [img16, img32, img48])
    write_webmanifest(SHOWCASE_PUBLIC / "site.webmanifest")

    print(f"Wrote kit to {ROOT}")
    print(f"Updated showcase public: {SHOWCASE_PUBLIC}")


if __name__ == "__main__":
    main()
