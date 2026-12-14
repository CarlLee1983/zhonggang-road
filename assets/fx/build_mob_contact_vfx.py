#!/usr/bin/env python3
"""Build right-facing skid, rising rubble, quake and milk-tea spray frames."""

from pathlib import Path

from PIL import Image

from build_ch1_extra_vfx import ROCK_RAMP
from build_market_vfx import (
    ART_H, ART_W, CELL_H, CELL_W, COLS, FIRE_RAMP, INK, SHEET_H, SHEET_W,
    bayer, new_grid, paint_blob, paint_curved_tongue, render_grid, validate_sheet,
)

X, Y = ART_W // 2, ART_H // 2
TEA = {
    1: (168, 92, 70, 255), 2: (214, 146, 88, 255),
    3: (255, 223, 169, 255), 4: (255, 243, 213, 255),
    5: INK, 6: (62, 32, 48, 255), 7: (98, 55, 72, 255),
}

# Hard facets stay readable on tiny chips. Coordinates below are in art pixels.
CHIPS = (
    ("32", "1."),
    (".33.", "3221", ".11."),
    (".433.", "33221", "22211", ".111."),
)
BEADS = (
    (".55.", "5475", "5765", ".55."),
    (".555.", "54775", "57765", "56615", ".555."),
    ("..555..", ".53777.", "5447765", "5777665", "5766115", ".56665.", "..555.."),
)


def stamp(grid, x, y, tile):
    for j, row in enumerate(tile):
        for i, value in enumerate(row):
            if value != ".":
                grid[Y + y + j - len(tile) // 2][X + x + i - len(row) // 2] = int(value)


def skid(frame):
    grid = new_grid()
    # Billows roll backwards as another puff forms at the heel.
    for i in range(4):
        age = (i * 4 + frame) % 16
        x, y = -6 - age * 1.55, -1 - age * 0.29
        radius = (2.6, 3.6, 3.0, 1.6)[age // 4]
        for j in range(-8, 2):
            for k in range(-33, -2):
                d = ((k - x - (j - y) * 0.65) / (1.45 * radius)) ** 2 + ((j - y) / radius) ** 2
                if d <= 1:
                    light = (y - j) / radius + bayer(k, j)
                    grid[Y+j][X+k] = 1 + int(light > -0.5) + int(light > 0.15) + int(light > 0.7)
    for i, (x, y) in enumerate(((-30, -7), (-20, -7), (-27, -1))):
        stamp(grid, x - (frame + i) % 4, y - frame % 2, CHIPS[i % 2])
    for j, start in enumerate((-14, -24, -19)):
        for x in range(start - (frame * 3 + j) % 7, -1):
            grid[Y+j-1][X+x] = (3, 4, 2)[j]
    return render_grid(grid, {**ROCK_RAMP, 3: FIRE_RAMP[3]})


def rubble(frame):
    grid = new_grid()
    for i, (x, lift, size) in enumerate((
        (-30, 8, 0), (-23, 15, 2), (-16, 6, 1), (-10, 12, 0),
        (12, 8, 1), (18, 14, 0), (23, 11, 2), (30, 15, 1),
    )):
        y = -5 - round((lift - 4) * (frame / 3) ** 1.4)
        x += (1 if x > 0 else -1) * (frame - 2)
        if frame and size:
            for j in range(y + 2, -3):
                if bayer(x, j) > 0 or j > -6:
                    grid[Y+j][X+x] = 5 + (j + i) % 2
        stamp(grid, x, y, CHIPS[size])
        if i % 2 == frame % 2:
            grid[Y+y-2][X+x+(3 if x < 0 else -3)] = 4
    return render_grid(grid, ROCK_RAMP)


def quake(frame):
    grid = new_grid()
    # The broken crest runs across the lane. Its ends stay pinned to the floor.
    knots = [(-4, -31), (-5, -25), (2, -18), (0, -13), (6, -7), (3, -2),
             (8, 5), (3, 10), (4, 18), (-2, 24), (-4, 30)]
    for (x0, y0), (x1, y1) in zip(knots, knots[1:]):
        for y in range(y0, y1 + 1):
            t = (y - y0) / (y1 - y0)
            pulse = (frame + (y + 32) // 5) % 4
            x = round(x0 + (x1 - x0) * t) + (0, 1, 0, -1)[pulse] * (abs(y) < 24)
            width = min(8, 1 + (30 - abs(y) + 1) // 3)
            for j in range(width):
                heat = j / width + bayer(x-j, y) * 0.6
                grid[Y+y][X+x-j] = 4 - int(heat > 0.16) - int(heat > 0.42) - int(heat > 0.69)
    for i, (x, y) in enumerate(((-2, -19), (3, -8), (5, 4), (1, 15), (-2, 23))):
        age = (i + frame) % 4
        for j in range(5 + age):
            grid[Y+y-j//2][X+x-j] = max(1, 3 - j // 3)
        stamp(grid, -6 - age, y - age * 2, CHIPS[i % 2])
        grid[Y+y+2][X+x+4] = 3
    return render_grid(grid, FIRE_RAMP)


def spray(frame):
    grid = new_grid()
    # A foamy jet splits into curls, then breaks into falling pearls and droplets.
    for i, (x, y, size) in enumerate((
        (-29, 1, 1), (-19, -4, 2), (-12, 3, 1), (-4, -1, 2),
        (4, 7, 0), (9, -8, 1), (15, 1, 2), (22, 9, 1),
        (26, -5, 2), (32, -12, 0), (34, 7, 1), (39, 0, 2),
    )):
        x += frame * 5
        y += frame * (frame - 1) - (i % 3) * frame
        if x > 39 or abs(y) > 12 or (frame == 3 and i % 2):
            continue
        at_nozzle = frame == 0 and i < 4
        length = x + 43 if at_nozzle else (18, 13, 7, 3)[frame]
        tail_y = 0 if at_nozzle else y * 0.45
        for tone, radius in ((2, 3.1), (3, 2.5), (4, 1.5)):
            paint_curved_tongue(grid, X+x, Y+y, X+x-length, Y+tail_y,
                                0, (-1 if i % 2 else 1) * (5-frame),
                                radius * (1 - frame * 0.23), 0.5, lambda t: tone)
        if i % 2:
            paint_blob(grid, X+x-6, Y+y+(4 if y > 0 else -3), 1.5, 0.9, 4)
        stamp(grid, x, y, BEADS[max(0, size - frame // 2)])
    return render_grid(grid, TEA)


if __name__ == "__main__":
    sheet = Image.new("RGBA", (SHEET_W, SHEET_H))
    # Native pixel limits, including ink. The lower and right edges are exclusive.
    rows = (
        (skid, (-70, -20, 0, 6)),
        (rubble, (-68, -38, 68, -4)),
        (quake, (-24, -64, 24, 64)),
        (spray, (-88, -34, 88, 34)),
    )
    for row, (effect, (left, top, right, bottom)) in enumerate(rows):
        for frame in range(COLS):
            cell = effect(frame)
            x0, y0, x1, y1 = cell.getbbox()
            assert left <= x0 - ART_W and x1 - ART_W <= right, (effect.__name__, frame)
            assert top <= y0 - ART_H and y1 - ART_H <= bottom, (effect.__name__, frame)
            if effect is spray and frame == 0:
                assert (x0 - ART_W, x1 - ART_W) == (left, right)
            sheet.paste(cell, (CELL_W * frame, CELL_H * row))
    print(validate_sheet(sheet))
    sheet.save(Path(__file__).with_name("mob_contact_vfx.png"))
