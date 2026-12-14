#!/usr/bin/env python3
"""Chapter 3–8 skill sheets. Run with python3 -B build_chapter_vfx.py."""

from math import cos, hypot, pi, sin, tau
from pathlib import Path

from build_ch1_extra_vfx import assemble_sheet, paint_poly, render_grid_ink
from build_market_vfx import bayer, new_grid, paint_blob, set_px

# Two four-step ramps, with the accent sitting above the main ribbon.
RAMPS = {
    "skater": "882768 e53e86 ff96b5 fff6dc e86737 ffa73d ffe87b fffce5",
    "mechanic": "913530 e16127 ffad36 fff1ad 2661ad 409eed 9de6ff f5ffff",
    "boxer": "512c99 8855e8 d7a1ff fff7fe bc336b f85a8c ffbbcb fff9d6",
    "spirit": "12616c 15aa9a 64facc edfff2 44944a 9eda4f e3ff91 fffde2",
    "captain": "19438c 188cda 56ddfa f1ffff 207da1 47d9d2 b1fff3 fffff8",
    "crane": "9a4226 ea6c22 ffb735 fff0a3 116697 19bcca 77f6ff f1ffff",
}
INK = (29, 20, 41, 255)


def ribbon(grid, path, width, tone=0):
    """Taper both ends and bias the specular edge to one side of the stroke."""
    prev = path(0)
    for step in range(1, 241):
        t = step / 240
        x, y = path(t)
        dx, dy = x - prev[0], y - prev[1]
        prev = x, y
        length = max(0.001, hypot(dx, dy))
        radius = width * sin(t * pi) ** 0.73 * (0.65 + 0.55 * t)
        for i in range(-int(radius * 2), int(radius * 2) + 1):
            u = round(x - dy / length * i / 2)
            v = round(y + dx / length * i / 2)
            band = abs(i / (radius * 2 + 0.01) + 0.32)
            shade = max(1, min(4, int(4.6 - 3.7 * band + bayer(u, v))))
            set_px(grid, u, v, tone + shade)


def glint(g, x, y, size, tone=4):
    for i in range(-size, size + 1):
        r = int(size / 3 * (1 - abs(i) / size) ** 3)
        for j in range(-r, r + 1):
            shade = tone + (4 if abs(i) < size / 2 else 2)
            set_px(g, round(x) + i, round(y) + j, shade)
            set_px(g, round(x) + j, round(y) + i, shade)


def burst(g, x, y, f, radius):
    for i in range(12):
        a = i * tau / 12 + 0.062 * f
        r = radius * (1 if i % 2 else 0.68)
        root = r * (0.09 + 0.19 * f)
        for inset in range(3):
            def point(d, w):
                return x + d * cos(a) - w * sin(a), y + d * sin(a) + w * cos(a)
            w = (4 - inset) * (1 - f * 0.16)
            paint_poly(g, [point(root, -w), point(r - inset * 3, 0), point(root, w)],
                       (4 if i % 3 == 0 else 0) + 2 + inset)
    glint(g, x, y, 13 - f * 3)


def skater(g, f, second):
    if second:  # Wheel trails and gold sparks
        for i in range(3):
            ribbon(g, lambda t: (8 + t * (87 - i * 9), 40 + 9 * i + 7 * sin(pi * t + f * 0.55)),
                   3 - i * 0.6, 4 if i == 1 else 0)
        for i in range(6):
            glint(g, 91 - (i * 17 + f * 9) % 82, 63 + i * 4 % 13, 2 + i % 3)
    else:
        for i in range(3):
            def blade(t):
                a = 2.72 - t * 3.28 - f * 0.19
                return 53 + (55 - 8 * i) * cos(a), 38 + (42 - 7 * i) * sin(a)
            ribbon(g, blade, [6, 1.4, 2][i], 4 if i == 2 else 0)
        glint(g, 103 - 3 * f, 39 - 9 * f, 9 - f)
        glint(g, 26 + 9 * f, 82, 4)


def mechanic(g, f, second):
    if second:  # Shattered asphalt and hot filings
        for side in (-1, 1):
            for i in range(6):
                x = 64 + side * (5 + 8 * i + f * 3)
                y = 73 - (1 + i * 5 % 8) * (3 + f) + 2 * f * f
                paint_poly(g, [(x, y), (x + 4, y + 2), (x + 2, y + 6), (x - 3, y + 4)], 1)
                paint_poly(g, [(x, y), (x + 4, y + 2), (x - 3, y + 3)], 3)
                ribbon(g, lambda t: (64 + (x - 64) * t, 78 + (y - 76) * t * t), 1.7, 4 if i % 3 == 0 else 0)
        ribbon(g, lambda t: (12 + 104 * t, 76 + 4 * sin(tau * t + f)), 3)
    else:
        for i in range(3):
            def swing(t):
                a = -2.4 + t * 2.95 + f * 0.15
                return 48 + (58 - i * 9) * cos(a), 59 + (47 - i * 7) * sin(a)
            ribbon(g, swing, [7, 2, 2][i], 4 if i == 2 else 0)
        for i in range(8):
            a = i * 0.34 - 2.43 + f * 0.18
            paint_poly(g, [(48 + r * cos(a + da), 59 + r * 0.77 * sin(a + da))
                           for r, da in [(56, 0), (67, 0), (67, 0.14), (56, 0.19)]], 3)


def boxer(g, f, second):
    if second:
        burst(g, 70, 48, f, 40)
    else:
        for i in range(5):
            ribbon(g, lambda t: (7 + i % 2 * 20 + t * (87 - i % 2 * 16),
                                 48 + (i - 2) * (13 - 7 * t) + sin(pi * t + f) * 3),
                   5 if i == 2 else 2, 4 if i % 2 else 0)
        for i in range(2):
            ribbon(g, lambda t: (74 + 15 * i + 20 * sin(pi * t), 14 + 68 * t + f - 2),
                   5 - 3 * i, 4 if i else 0)
        glint(g, 100 + f * 3, 43 + f * 3, 9 - f)


def spirit(g, f, second):
    if second:
        for i in range(4):
            def funnel(t):
                a = t * pi * 1.4 + f * pi / 2 + i
                return 64 + (19 + 10 * i) * cos(a), 84 - 18 * i - 14 * t + 6 * sin(a)
            ribbon(g, funnel, 3 + i * 0.65)
    else:
        for i in range(3):
            ribbon(g, lambda t: (42 + (49 - 12 * i) * sin(t * pi) + f * 2,
                                 88 - 80 * t + 4 * i * sin(t * pi)), 8 - i * 3)
    for i in range(7):
        a = i * 2.4 + f * pi / 2
        x, y = 64 + 45 * cos(a), 79 - i * 11 + 6 * sin(a)
        paint_poly(g, [(x - 5, y + 4), (x, y - 3), (x + 6, y - 3), (x + 2, y + 2)], 6)
        paint_poly(g, [(x - 5, y + 4), (x + 6, y - 3), (x + 2, y + 2)], 7)


def captain(g, f, second):
    if second:  # Hollow curling breaker
        for i in range(5):
            def crest(t):
                a = t * pi * 1.37 + f * 0.1
                return 72 - (37 - 5 * i) * cos(a) - 21 * (1 - t)**5, 84 - (64 - i * 6) * sin(a * 0.63)
            ribbon(g, crest, 10 - i * 1.8, 4 if i == 4 else 0)
        for i in range(11):
            x = 49 + 6 * i
            y = 18 + (i - 4) ** 2 * 0.86 + 3 * sin(i * 3 + f * pi / 2)
            paint_blob(g, x, y, 6, 5, 7)
            paint_blob(g, x, y - 2, 5, 3, 8)
        ribbon(g, lambda t: (15 + 90 * t, 83 + 3 * sin(12 * t + f)), 5)
    else:
        for i in range(3):
            ribbon(g, lambda t: (10 + 99 * t, 53 + 8 * i - 24 * t + 16 * sin(pi * t + f * 0.4)),
                   6 - 2 * i, 4 if i == 2 else 0)
    for i in range(10):
        x = 12 + (i * 37 + 9 * f) % 102
        y = 7 + (i * 13 + f * 5) % 34
        paint_blob(g, x, y, 2, 3, 6)
        paint_blob(g, x, y - 1, 1, 1, 8)


def crane(g, f, second):
    if second:
        mechanic(g, f, True)
        for i in range(2):
            glint(g, 29 + i * 70, 66 - 8 * f, 8 - f)
    else:  # Broken electrical arcs
        for i in range(3):
            for j in range(5):
                x = 13 + 19 * j
                y = 29 + i * 18 + 3 * sin(f * 3 + j)
                h = 7 + 6 * sin(j + f + i)
                paint_poly(g, [(x, y), (x + 16, y - h), (x + 12, y), (x + 21, y - 2),
                               (x + 6, y + 6), (x + 9, y - h / 2)], 6 if i == 1 else 2)
                paint_poly(g, [(x, y), (x + 16, y - h), (x + 10, y - 1)], 8 if i == 1 else 4)
        glint(g, 94 + f * 4, 46, 12 - f)


def phase(g, name, f):
    if f < 2:  # Charge
        for i in range(4):
            a = i * pi / 2 + f * 0.6
            ribbon(g, lambda t: (64 + (29 - t * 21) * cos(a + t), 48 + (29 - t * 21) * sin(a + t)),
                   2 + f, 4 if i % 2 else 0)
        glint(g, 64, 48, 7 + f * 4)
    elif f == 2:  # Recovery
        paint_poly(g, [(64, 41), (66, 46), (72, 46), (67, 50), (69, 56),
                       (64, 52), (59, 56), (61, 50), (56, 46), (62, 46)], 6)
        glint(g, 63, 48, 4)
    elif f == 3:
        burst(g, 64, 48, 0, 27)
    else:
        # Leave negative space around the face and the silhouette.
        for side in (-1, 1):
            for i in range(4):
                height = 34 + 34 * sin((i + f) * 1.57) + 14
                ribbon(g, lambda t: (64 + side * (18 + 8 * i + 11 * t + 5 * sin(7 * t + f)),
                                     82 - t * height), 4 - i * 0.62, 4 if i == 2 else 0)
            x, y = 64 + side * 45, 14 + (f * 13 + side * 12) % 41
            if name == "spirit":
                paint_poly(g, [(x - 6, y + 5), (x, y - 4), (x + 6, y - 5), (x + 3, y + 1)], 7)
            elif name == "captain":
                for i in range(3):
                    paint_blob(g, x + 5 * i * side, y - i * 5, 3 - i, 4 - i, 7)
            elif name == "crane":
                paint_poly(g, [(x, y - 11), (x - 6, y + 2), (x, y), (x - 2, y + 10),
                               (x + 6, y - 4), (x, y - 2)], 7)
            elif name == "boxer":
                burst(g, x, y, f - 4, 14)
            else:
                glint(g, x, y, 5)
        ribbon(g, lambda t: (8 + 112 * t, 77 + 11 * sin(pi * t) + 2 * cos(9 * t + f)), 3)


if __name__ == "__main__":
    for attack in (skater, mechanic, boxer, spirit, captain, crane):
        name = attack.__name__
        ramp = {i: (*bytes.fromhex(rgb), 255) for i, rgb in enumerate(RAMPS[name].split(), 1)}
        cells = []
        for frame in range(16):
            grid = new_grid()
            if frame < 8:
                attack(grid, frame % 4, frame >= 4)
            else:
                phase(grid, name, frame - 8)
            cells.append(render_grid_ink(grid, ramp, INK))
        assemble_sheet(cells, Path(__file__).with_name(f"{name}_vfx.png"))
