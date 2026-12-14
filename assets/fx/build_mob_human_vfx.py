#!/usr/bin/env python3
"""Street fighters. Draw on the boss art grid, with a smaller footprint."""

import math
from pathlib import Path

from PIL import Image

from build_market_vfx import (
    CELL_H, CELL_W, FIRE_RAMP, bayer, new_grid, render_grid, set_px,
)

WIND = {1: (37, 69, 132, 255), 2: (24, 172, 201, 255),
        3: (109, 255, 237, 255), 4: FIRE_RAMP[4]}


def stroke(grid, start, end, bend, width):
    """A tapered, hooked streak with the brightest edge toward its head."""
    x0, y0 = start
    x1, y1 = end
    for step in range(65):
        t = step / 64
        bow = 4 * t * (1 - t)
        cx = x0 + (x1 - x0) * t + bend[0] * bow
        cy = y0 + (y1 - y0) * t + bend[1] * bow
        radius = 0.48 + width * bow * (0.3 + t)
        for x in range(round(cx) - 4, round(cx) + 5):
            for y in range(round(cy) - 4, round(cy) + 5):
                d = math.hypot(x - cx, y - cy) / radius
                if d <= 1:
                    light = 3.7 + t * 2.1 - d * 2.8 + bayer(x, y)
                    set_px(grid, x + 64, y + 48, max(1, min(4, int(light))))


def glint(grid, x, y, size):
    for i in range(-size, size + 1):
        tone = max(1, 4 - abs(i))
        set_px(grid, 64 + x, 48 + y + i, tone)
        if abs(i) < size:
            set_px(grid, 64 + x + i, 48 + y, tone)


def strike(phase, heavy=False):
    # The leading edge stops at the knuckles. Split into chips on recoil.
    grid = new_grid()
    gap = (11 if heavy else 7) + phase
    length = (28, 24, 15, 6)[phase] + (7 if heavy else 0)
    width = (1.9, 1.6, 1.1, 0.5)[phase] * (1.45 if heavy else 1)
    for side in (-1, 1):
        tail = -length + side * 2
        y = gap * side
        stroke(grid, (tail, y - side * 2), (-3, y // 2), (4, side * 3), width)
        if phase < 3:
            stroke(grid, (tail - 4, y + side * 4), (tail + 8, y + side * 3),
                   (0, side), width * 0.38)
        if heavy:
            stroke(grid, (-10, y + side * 7), (-3, y + side), (2, side), width * 0.6)
    glint(grid, -7 - phase, -gap - 3, 3 if phase < 2 else 2)
    return render_grid(grid, FIRE_RAMP)


def windup(phase):
    grid = new_grid()
    # Sparks converge on the pulled-back hand, leaving the glove visible.
    radius = 16 - phase * 3
    for side in (-1, 1):
        stroke(grid, (-radius - 4, side * 8), (-2, side * 2),
               (2, side * (phase + 1)), 0.6 + phase * 0.38)
    glint(grid, -radius + 1, 0, 2 + phase)
    return render_grid(grid, FIRE_RAMP)


def charge(phase):
    grid = new_grid()
    # Loose wheel sparks and a low, swept-back slipstream.
    for i in range(3):
        shift = (phase + i) % 4
        tail = -25 - shift * 3 + i * 5
        stroke(grid, (tail, -i * 6 - shift), (-i * 4, -i * 3),
               (-2, 2 - i), 1.8 - i * 0.5)
        glint(grid, tail + 7, -i * 5 - shift - 4, 2)
    return render_grid(grid, WIND)


if __name__ == "__main__":
    sheet = Image.new("RGBA", (CELL_W * 4, CELL_H * 4))
    for col in range(4):
        frames = (strike(col), strike(col, True), windup(col), charge(col))
        for row, frame in enumerate(frames):
            sheet.paste(frame, (col * CELL_W, row * CELL_H))
    sheet.save(Path(__file__).with_name("mob_human_vfx.png"))
