#!/usr/bin/env python3
"""Compact mechanical attack accents. Run python3 -B build_mob_machine_vfx.py."""

from math import cos, pi, sin
from pathlib import Path

from build_ch1_extra_vfx import assemble_sheet, paint_poly, render_grid_ink
from build_chapter_vfx import INK, glint, ribbon
from build_market_vfx import new_grid

# Brass, electric mint and exhaust. Preserve the loader's pale smoke highlight.
COLORS = "9c3825 f16a26 ffba38 fff5bd 155976 129ca6 52f9de efffff 584358 93777a c5a594 eee0be"
RAMP = {i: (*bytes.fromhex(rgb), 255) for i, rgb in enumerate(COLORS.split(), 1)}


def thrust(g, f):
    # Three tapered jets split off the piston and break up into hot filings.
    tip = [72, 78, 80, 81][f]
    root = 46 + 7 * f
    ribbon(g, lambda t: (root + (tip - root) * t, 48 - 2 * t), 3.5 - f * 0.95)
    for side in (-1, 1):
        ribbon(g, lambda t: (root - 2 + (tip - root - 4) * t,
                             47 + side * (3 + (7 + f) * t * t)), 2.1 - f * 0.5)
        glint(g, tip - 9 + side * 3, 47 + side * (9 + f * 2), 2)
    glint(g, tip - 3, 46, 7 - f * 2, 0)


def signal(g, f):
    # Stagger two concentric pressure fronts, leaving the cone visible.
    for i in range(2):
        r = 9 + i * 8 + 4 * f
        def arc(t):
            angle = (t - 0.5) * 2.1
            return 58 + r * cos(angle), 48 + r * sin(angle)
        ribbon(g, arc, (2.6 - f * 0.5) if i else 1.25, 4 if i else 0)
    glint(g, 74 + 4 * f, 45 - 4 * f, 4 - f)


def windup(g, f):
    for i in range(5):
        angle = i * 2 * pi / 5 + 0.38 * f
        ribbon(g, lambda t: (64 + (14 - 6 * t - 3 * f) * cos(angle),
                             48 + (14 - 6 * t - 3 * f) * sin(angle)), 1.15, 4 if i % 2 else 0)
    glint(g, 64, 48, 4 + f * 3, 0)


def exhaust(g, f):
    for i in range(3):
        x = 50 + 7 * i + 5 * f
        y = 54 - 7 * i - 2 * f
        ribbon(g, lambda t: (x + 16 * t, y - 3 * t * t), 2.3 - 0.4 * f, 8)
    glint(g, 78 + 3 * f, 51, 3, 0)


def wake(g, f):
    for i, length in enumerate([21, 33, 16]):
        y = 39 + i * 9 + 2 * f
        x = 80 - (i * 5 + 9 * f) % 13
        ribbon(g, lambda t: (x - length * (1 - t), y + 2 * sin(t * pi)),
               1.4 + 0.8 * (i == 1), 4 if i == 1 else 0)
        glint(g, x - length - 3, y, 2, 4 if i == 1 else 0)


def quake(g, f):
    # Ascending shards at the impact point, separate from the moving ground wave.
    for i, height in enumerate([13, 23, 17, 9]):
        x = 51 + 8 * i + f * 3
        y = 48 - f * 4
        lean = 3 + i * 2
        for j in range(4):
            h = height - 3 * j + 2 * f
            paint_poly(g, [(x - 4 + j, y), (x + lean, y - h),
                           (x + 5 - j, y - h * 0.28), (x + 4 - j, y)], j + 1)
        glint(g, x + lean - 2, y - height - 3 - f * 4, 2, 0)
    ribbon(g, lambda t: (44 + 44 * t, 48 - f - 2 * sin(pi * t)), 2)


if __name__ == "__main__":
    cells = []
    for paint, frames in [(thrust, 4), (signal, 4), (windup, 2), (exhaust, 2), (wake, 2), (quake, 2)]:
        for frame in range(frames):
            grid = new_grid()
            paint(grid, frame)
            cells.append(render_grid_ink(grid, RAMP, INK))
    assemble_sheet(cells, Path(__file__).with_name("mob_machine_vfx.png"))
