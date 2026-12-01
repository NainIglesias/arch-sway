#!/usr/bin/python3 -I
"""Draws wallpaper/night.svg (tokyonight night: stars, a crescent moon, misty mountains) and renders
night.png, which sway shows (swaybg reads PNG, not SVG). Same seed, same picture: change SEED or
the layers and run it again. Needs rsvg-convert (librsvg)."""
import random
import subprocess
from pathlib import Path

W, H = 1920, 1080
SEED = 480
HERE = Path(__file__).resolve().parent
# far to near: base height, how high the peaks go, how jagged (0.5 smooth .. 0.7 rough), colour
LAYERS = [
    (600, 220, 0.56, "#2e3150"),
    (705, 160, 0.55, "#252840"),
    (810, 110, 0.55, "#1d2032"),
    (935, 70, 0.5, "#15151d"),
]
MOON = (1480, 250, 62)  # x, y, radius


def ridge(base: float, amp: float, rough: float, seed: int) -> str:
    """A mountain line by midpoint displacement, closed along the bottom of the picture."""
    rnd = random.Random(seed)
    n = 257
    ys = [0.0] * n
    ys[0], ys[-1] = rnd.uniform(-1, 1) * amp, rnd.uniform(-1, 1) * amp
    step, a = n - 1, amp
    while step > 1:
        half = step // 2
        for i in range(half, n - 1, step):
            ys[i] = (ys[i - half] + ys[i + half]) / 2 + rnd.uniform(-1, 1) * a
        a *= rough
        step = half
    line = " ".join(f"L{i * W / (n - 1):.1f},{base + y:.1f}" for i, y in enumerate(ys))
    return f"M0,{H} {line} L{W},{H} Z"


def stars(rnd: random.Random) -> str:
    out = []
    for _ in range(280):
        x = rnd.uniform(0, W)
        y = H * 0.6 * rnd.random() ** 1.6  # thicker high up
        r = rnd.choice([0.6, 0.8, 0.9, 1.1, 1.3, 1.7])
        colour = rnd.choice(["#c0caf5"] * 6 + ["#7aa2f7", "#bb9af7"])
        out.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r}" fill="{colour}" '
                   f'opacity="{rnd.uniform(0.25, 0.9):.2f}"/>')
    return "\n  ".join(out)


def main() -> None:
    rnd = random.Random(SEED)
    mx, my, mr = MOON
    mountains = "\n  ".join(f'<path d="{ridge(b, a, ro, SEED + i)}" fill="{c}"/>'
                            for i, (b, a, ro, c) in enumerate(LAYERS))
    svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">
  <!-- arch-sway wallpaper, drawn by make-night.py: tokyonight night -->
  <defs>
    <linearGradient id="sky" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#16161e"/>
      <stop offset="0.55" stop-color="#1a1b26"/>
      <stop offset="1" stop-color="#2a2550"/>
    </linearGradient>
    <radialGradient id="glow" cx="0.5" cy="0.6" r="0.55">
      <stop offset="0" stop-color="#bb9af7" stop-opacity="0.30"/>
      <stop offset="0.5" stop-color="#7aa2f7" stop-opacity="0.08"/>
      <stop offset="1" stop-color="#7aa2f7" stop-opacity="0"/>
    </radialGradient>
    <radialGradient id="halo" cx="0.5" cy="0.5" r="0.5">
      <stop offset="0" stop-color="#c0caf5" stop-opacity="0.22"/>
      <stop offset="1" stop-color="#c0caf5" stop-opacity="0"/>
    </radialGradient>
    <linearGradient id="mist" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#bb9af7" stop-opacity="0"/>
      <stop offset="1" stop-color="#bb9af7" stop-opacity="0.07"/>
    </linearGradient>
    <mask id="crescent">
      <circle cx="{mx}" cy="{my}" r="{mr}" fill="#fff"/>
      <circle cx="{mx + 28}" cy="{my - 18}" r="{mr - 6}" fill="#000"/>
    </mask>
  </defs>
  <rect width="{W}" height="{H}" fill="url(#sky)"/>
  <rect width="{W}" height="{H}" fill="url(#glow)"/>
  {stars(rnd)}
  <circle cx="{mx}" cy="{my}" r="{mr * 3}" fill="url(#halo)"/>
  <rect x="{mx - mr}" y="{my - mr}" width="{2 * mr}" height="{2 * mr}" fill="#e0e4f8" mask="url(#crescent)"/>
  {mountains}
  <rect y="{H * 0.55:.0f}" width="{W}" height="{H * 0.45:.0f}" fill="url(#mist)"/>
</svg>
'''
    (HERE / "night.svg").write_text(svg)
    subprocess.run(["rsvg-convert", "-w", str(W), "-h", str(H), str(HERE / "night.svg"),
                    "-o", str(HERE / "night.png")], check=True)


if __name__ == "__main__":
    main()
