#!/usr/bin/env python3
"""Generate 16-bit Neo-Geo pixel-art VFX atlases for Ch1 Bosses (1024x768, 4x4)."""

from __future__ import annotations

import math
from pathlib import Path

from PIL import Image

from build_market_vfx import (
    ART_H,
    ART_W,
    CELL_H,
    CELL_W,
    COLS,
    DUST_RAMP,
    FIRE_RAMP,
    INK as MARKET_INK,
    ROWS,
    SHEET_H,
    SHEET_W,
    bayer,
    hex_dist,
    new_grid,
    paint_blob,
    paint_curved_tongue,
    set_px,
    validate_sheet,
)

MUSEUM_INK = (23, 22, 37, 255)

MINT_RAMP = {
    1: (62, 168, 178, 255),
    2: (147, 255, 240, 255),
    3: (244, 255, 252, 255),
}

VOLCANIC_RAMP = {
    1: (142, 62, 46, 255),
    2: (236, 121, 60, 255),
    3: (255, 195, 97, 255),
    4: (255, 244, 217, 255),
}

ROCK_RAMP = {
    1: (84, 70, 88, 255),
    2: (166, 118, 86, 255),
    3: (213, 173, 135, 255),
    4: (255, 244, 217, 255),
    5: (236, 121, 60, 255),   # Lava fissure orange
    6: (255, 195, 97, 255),   # Lava fissure gold
}

STEAM_RAMP = {
    1: (118, 114, 136, 255),
    2: (198, 200, 214, 255),
    3: (255, 250, 240, 255),
}


def render_grid_ink(
    grid: list[list[int]],
    ramp: dict[int, tuple[int, int, int, int]],
    ink: tuple[int, int, int, int],
) -> Image.Image:
    """Apply 1-art-px morphological ink outline and upscale 2x NEAREST."""
    img = Image.new("RGBA", (ART_W, ART_H), (0, 0, 0, 0))
    px = img.load()
    for y in range(1, ART_H - 1):
        for x in range(1, ART_W - 1):
            if grid[y][x] > 0:
                px[x, y] = ramp[grid[y][x]]
                continue
            adj4 = (
                grid[y - 1][x] > 0
                or grid[y + 1][x] > 0
                or grid[y][x - 1] > 0
                or grid[y][x + 1] > 0
            )
            diag_count = (
                int(grid[y - 1][x - 1] > 0)
                + int(grid[y - 1][x + 1] > 0)
                + int(grid[y + 1][x - 1] > 0)
                + int(grid[y + 1][x + 1] > 0)
            )
            if adj4 or diag_count >= 2:
                px[x, y] = ink
    return img.resize((CELL_W, CELL_H), Image.Resampling.NEAREST)


def paint_poly(grid: list[list[int]], pts: list[tuple[float, float]], val: int) -> None:
    """Scanline-fill an integer polygon onto the art-pixel grid."""
    if len(pts) < 3:
        return
    min_y = max(2, int(math.floor(min(p[1] for p in pts))))
    max_y = min(ART_H - 3, int(math.ceil(max(p[1] for p in pts))))
    for y in range(min_y, max_y + 1):
        xs: list[float] = []
        n = len(pts)
        for i in range(n):
            x0, y0 = pts[i]
            x1, y1 = pts[(i + 1) % n]
            if (y0 <= y < y1) or (y1 <= y < y0):
                t = (y - y0) / (y1 - y0)
                xs.append(x0 + t * (x1 - x0))
        xs.sort()
        for j in range(0, len(xs) - 1, 2):
            x_start = max(2, int(math.ceil(xs[j])))
            x_end = min(ART_W - 3, int(math.floor(xs[j + 1])))
            for x in range(x_start, x_end + 1):
                set_px(grid, x, y, val)


def assemble_sheet(cells: list[Image.Image], out_path: Path) -> None:
    sheet = Image.new("RGBA", (SHEET_W, SHEET_H), (0, 0, 0, 0))
    for idx, cell in enumerate(cells):
        cx = (idx % COLS) * CELL_W
        cy = (idx // COLS) * CELL_H
        sheet.paste(cell, (cx, cy), cell)
    stats = validate_sheet(sheet)
    sheet.save(out_path, "PNG", optimize=True)
    print(f"OK {out_path}: {stats}")


# =============================================================================
# ATLAS A: market_vfx_heavy.png (sidekick, tornado, enrage, recover, hit)
# =============================================================================

def build_sidekick_frame(stage: int) -> Image.Image:
    """Row 0 (frames 0..3): Piercing Flame-Cone & Comet Jet facing RIGHT."""
    g = new_grid()
    cx, cy = 68.0, 48.0
    if stage == 0:
        # Takeoff ignition flare & rearward burst tongues
        paint_curved_tongue(g, cx + 10, cy, cx - 34, cy - 12, -10, -6, 5.5, 1.0,
                            lambda t: 4 if t < 0.25 else (3 if t < 0.6 else 1))
        paint_curved_tongue(g, cx + 10, cy, cx - 38, cy + 12, -10, 6, 5.5, 1.0,
                            lambda t: 4 if t < 0.25 else (3 if t < 0.6 else 1))
        paint_curved_tongue(g, cx + 14, cy, cx - 44, cy, -12, 0, 6.5, 1.2,
                            lambda t: 4 if t < 0.3 else (3 if t < 0.65 else 2))
        paint_blob(g, cx + 8, cy, 8.0, 9.5, 4)
        for sx, sy in [(cx - 42, cy - 16), (cx - 46, cy + 16), (cx + 18, cy)]:
            paint_blob(g, sx, sy, 1.8, 1.5, 3)
        return render_grid_ink(g, FIRE_RAMP, MARKET_INK)

    if stage == 1:
        # Blazing hexagonal piercing Mach-cone + horizontal roaring jet
        # Trailing jet first
        for dy, length in [(-12, 46), (-5, 58), (0, 64), (5, 56), (12, 44)]:
            paint_curved_tongue(g, cx + 4, cy + dy * 0.6, cx - length, cy + dy,
                                -length * 0.3, dy * 0.2, 3.8 if dy == 0 else 2.6, 0.8,
                                lambda t: 3 if t < 0.3 else (2 if t < 0.68 else 1))
        # Hexagonal Mach shock-cone at nose
        rx, ry = 15.0, 23.0
        for y in range(4, ART_H - 4):
            for x in range(4, ART_W - 4):
                dx = x - (cx + 10)
                dy = y - cy
                d = hex_dist(dx, dy, rx, ry)
                local_wall = 4.6 if dx > 0 else 3.0
                norm_wall = local_wall / ((rx + ry) * 0.5)
                ring_d = abs(d - 1.0)
                if ring_d <= norm_wall:
                    heat = 1.0 - (ring_d / norm_wall) + max(-0.3, min(0.5, dx / rx * 0.5)) + bayer(x, y)
                    val = 4 if heat >= 0.98 else (3 if heat >= 0.68 else (2 if heat >= 0.34 else 1))
                    set_px(g, x, y, val)
        paint_blob(g, cx + 24, cy, 5.5, 7.0, 4)
        for sx, sy, sv in [(cx + 34, cy - 7, 4), (cx + 34, cy + 7, 3), (cx - 48, cy - 18, 2), (cx - 52, cy + 18, 1)]:
            paint_blob(g, sx, sy, 1.6, 1.4, sv)
        return render_grid_ink(g, FIRE_RAMP, MARKET_INK)

    if stage == 2:
        # Streaking horizontal flame-jet comet tail (for trailing behind body)
        for dy, x_start, x_end, r0 in [(-14, 92, 16, 2.8), (-4, 108, 10, 4.5), (4, 106, 14, 4.2), (14, 90, 22, 2.8)]:
            paint_curved_tongue(g, x_start, cy + dy * 0.5, x_end, cy + dy,
                                -10, dy * 0.25, r0, 1.15,
                                lambda t: 4 if t < 0.22 else (3 if t < 0.52 else (2 if t < 0.8 else 1)), steps=28)
        for sx, sy, sv in [(112, cy - 3, 4), (48, cy - 18, 2), (32, cy + 17, 1)]:
            paint_blob(g, sx, sy, 1.6, 1.4, sv)
        return render_grid_ink(g, FIRE_RAMP, MARKET_INK)

    # Frame 3: dispersing horizontal wisps
    for bx, by, ex, ey in [(98, 36, 56, 32), (88, 48, 32, 48), (94, 60, 52, 64), (50, 42, 16, 40)]:
        paint_curved_tongue(g, bx, by, ex, ey, -5, 0, 2.6, 0.8,
                            lambda t: 3 if t < 0.35 else (2 if t < 0.7 else 1))
    return render_grid_ink(g, FIRE_RAMP, MARKET_INK)


def build_tornado_frame(stage: int) -> Image.Image:
    """Row 1 (frames 4..7): Firestorm cyclone ribbons & 2.5D perspective hex ring."""
    g = new_grid()
    cx, cy = 64.0, 48.0

    if stage in (0, 1, 3):
        # Wide sweeping cyclone ribbon (0=wide A, 1=wide B counter-bend, 3=compact core)
        span = 52.0 if stage in (0, 1) else 34.0
        bend = 16.0 if stage == 0 else (-14.0 if stage == 1 else 10.0)
        thick = 5.2 if stage in (0, 1) else 4.2
        samples = 46
        for i in range(samples + 1):
            t = i / samples
            px = cx - span + t * (2.0 * span)
            py = cy + bend * math.sin(t * math.pi) + (4.0 if stage == 1 else -4.0) * math.cos(t * math.pi)
            belly = math.sin(t * math.pi)
            r = 0.9 + thick * (belly ** 0.65)
            paint_blob(g, px, py + 1.5, r * 1.15, r * 0.82, 1)
            paint_blob(g, px, py, r * 0.98, r * 0.68, 2)
            if 0.15 < t < 0.85:
                paint_blob(g, px, py - 1.0, r * 0.72, r * 0.48, 3)
            if 0.30 < t < 0.70:
                paint_blob(g, px, py - 1.5, r * 0.45, r * 0.28, 4)
            if i in (8, 18, 28, 38):
                dir_x = -1.0 if i < 23 else 1.0
                paint_curved_tongue(g, px, py, px + dir_x * 11.0, py - 7.0,
                                    dir_x * 3.0, -3.0, 2.6, 0.7,
                                    lambda lt: 3 if lt < 0.25 else (2 if lt < 0.6 else 1))
        for sx, sy, sv in [(cx - span + 6, cy - 10, 3), (cx + span - 6, cy + 9, 2), (cx, cy - 16, 3)]:
            paint_blob(g, sx, sy, 1.6, 1.4, sv)
        return render_grid_ink(g, FIRE_RAMP, MARKET_INK)

    # Frame 6 (stage == 2): 2.5D perspective fiery hexagonal ground vortex ring
    rx, ry = 52.0, 18.0
    for y in range(4, ART_H - 4):
        for x in range(4, ART_W - 4):
            dx = x - cx
            dy = y - cy
            d = hex_dist(dx, dy, rx, ry, rot=0.18)
            norm_wall = 3.8 / ((rx + ry) * 0.5)
            ring_d = abs(d - 1.0)
            if ring_d <= norm_wall:
                heat = 1.0 - (ring_d / norm_wall) + 0.18 * math.sin(math.atan2(dy, dx) * 3.0) + bayer(x, y)
                val = 4 if heat >= 0.95 else (3 if heat >= 0.66 else (2 if heat >= 0.34 else 1))
                set_px(g, x, y, val)
    for i in range(6):
        ang = i * math.pi / 3.0 - 0.18
        kx = cx + math.cos(ang) * rx
        ky = cy + math.sin(ang) * ry
        tang_x = -math.sin(ang) * 10.0
        tang_y = math.cos(ang) * 4.5
        paint_curved_tongue(g, kx, ky, kx + tang_x, ky + tang_y, 0, -2, 2.8, 0.8,
                            lambda t: 3 if t < 0.3 else (2 if t < 0.68 else 1))
    return render_grid_ink(g, FIRE_RAMP, MARKET_INK)


def build_enrage_frame(stage: int) -> Image.Image:
    """Row 2 (frames 8..11): Rising fiery aura A/B, 2.5D hex shock ring, rising embers."""
    g = new_grid()
    cx, cy = 64.0, 52.0
    if stage in (0, 1):
        # Connected KOF/arcade fiery aura base + curving flame tongues
        shift = 0 if stage == 0 else 1
        paint_blob(g, cx, cy + 20, 42.0, 9.0, 2)
        paint_blob(g, cx, cy + 21, 36.0, 6.5, 3)
        paint_blob(g, cx, cy + 22, 28.0, 4.5, 4)
        flames = [
            (-36, 20, -45 + shift * 4, -14 - shift * 6, -6, 6.0),
            (-21, 22, -26 - shift * 3, -28 + shift * 5, -3, 6.8),
            (-5, 22, -3 + shift * 3, -22 - shift * 7, 2, 5.5),
            (11, 22, 13 - shift * 3, -29 + shift * 6, -2, 6.2),
            (25, 21, 31 + shift * 3, -20 - shift * 5, 4, 6.4),
            (38, 19, 46 - shift * 4, -10 + shift * 4, 6, 5.2),
        ]
        for bx, by, tx, ty, b_x, r0 in flames:
            paint_curved_tongue(g, cx + bx, cy + by, cx + tx, cy + ty,
                                b_x, -5.0, r0, 1.1,
                                lambda t: 4 if t < 0.22 else (3 if t < 0.52 else (2 if t < 0.82 else 1)), steps=26)
        for sx, sy, sv in [(cx - 34, cy - 28, 3), (cx + 32, cy - 32, 4), (cx + 4, cy - 36, 3)]:
            paint_blob(g, sx, sy, 1.7, 1.5, sv)
        return render_grid_ink(g, FIRE_RAMP, MARKET_INK)

    if stage == 2:
        # 2.5D perspective hex aura shockwave ring
        rx, ry = 54.0, 20.0
        for y in range(4, ART_H - 4):
            for x in range(4, ART_W - 4):
                d = hex_dist(x - cx, y - cy, rx, ry)
                norm_wall = 4.2 / ((rx + ry) * 0.5)
                ring_d = abs(d - 1.0)
                if ring_d <= norm_wall:
                    heat = 1.0 - (ring_d / norm_wall) + bayer(x, y)
                    val = 4 if heat >= 0.92 else (3 if heat >= 0.62 else (2 if heat >= 0.30 else 1))
                    set_px(g, x, y, val)
        return render_grid_ink(g, FIRE_RAMP, MARKET_INK)

    # Frame 11 (stage == 3): clean rising ember sparks
    for i in range(9):
        sx = cx - 36.0 + i * 9.0
        sy = cy + 16.0 - ((i * 19) % 30)
        paint_curved_tongue(g, sx, sy, sx + ((i % 3) - 1) * 2.0, sy - 10.0, 0, -2, 2.2, 1.0,
                            lambda t: 4 if t < 0.35 else (3 if t < 0.68 else 1))
    return render_grid_ink(g, FIRE_RAMP, MARKET_INK)


def build_recover_hit_frame(stage: int) -> Image.Image:
    """Row 3 (frames 12..15): Dizzy star, sweat drop, hit starburst A & scatter B."""
    g = new_grid()
    cx, cy = 64.0, 48.0

    if stage == 0:
        # Frame 12: Chunky 5-point golden dizzy star
        pts: list[tuple[float, float]] = []
        for i in range(10):
            ang = -math.pi * 0.5 + i * math.pi / 5.0
            rad = 22.0 if i % 2 == 0 else 9.5
            pts.append((cx + math.cos(ang) * rad, cy + math.sin(ang) * rad))
        paint_poly(g, pts, 3)
        paint_blob(g, cx - 1.5, cy - 1.5, 8.5, 8.5, 4)
        return render_grid_ink(g, FIRE_RAMP, MARKET_INK)

    if stage == 1:
        # Frame 13: Chunky cyan/white pixel sweat drop
        paint_curved_tongue(g, cx, cy - 22, cx, cy + 12, 0, 0, 2.0, 11.0, lambda t: 1 if t > 0.72 else 2)
        paint_blob(g, cx, cy + 10, 10.5, 10.5, 2)
        paint_blob(g, cx - 3.0, cy + 5.0, 4.2, 6.0, 3)
        return render_grid_ink(g, MINT_RAMP, MARKET_INK)

    if stage == 2:
        # Frame 14: Heavy arcade hit-confirm starburst A
        spikes = [(0.0, 34, 6.2), (0.62, 22, 4.0), (1.35, 31, 5.6), (2.05, 19, 3.8),
                  (2.85, 33, 5.8), (3.55, 20, 3.8), (4.35, 30, 5.4), (5.25, 21, 4.0)]
        for ang, length, r0 in spikes:
            paint_curved_tongue(g, cx, cy, cx + math.cos(ang) * length, cy + math.sin(ang) * length,
                                0, 0, r0, 0.9, lambda t: 4 if t < 0.4 else (3 if t < 0.7 else (2 if t < 0.88 else 1)))
        paint_blob(g, cx, cy, 10.5, 10.5, 4)
        return render_grid_ink(g, FIRE_RAMP, MARKET_INK)

    # Frame 15: Heavy hit-confirm expanding scatter B
    for i in range(8):
        ang = i * math.pi / 4.0 + 0.25
        sx = cx + math.cos(ang) * 18.0
        sy = cy + math.sin(ang) * 18.0
        ex = cx + math.cos(ang) * 34.0
        ey = cy + math.sin(ang) * 34.0
        paint_curved_tongue(g, sx, sy, ex, ey, 0, 0, 3.5, 0.9,
                            lambda t: 4 if t < 0.3 else (3 if t < 0.65 else 1))
    paint_blob(g, cx, cy, 5.0, 5.0, 4)
    return render_grid_ink(g, FIRE_RAMP, MARKET_INK)


# =============================================================================
# ATLAS B: museum_vfx.png (tail, stomp, pounce, meteors, enrage, recover, hit)
# =============================================================================

def build_museum_row0(stage: int) -> Image.Image:
    """Row 0 (frames 0..3): tail coil, tail heavy whip, pounce triple claw slash, follow-through."""
    g = new_grid()
    if stage == 0:
        # Tail coil windup arc
        paint_curved_tongue(g, 84, 58, 30, 42, -12, 18, 4.8, 1.0,
                            lambda t: 3 if t < 0.28 else (2 if t < 0.68 else 1))
        for sx, sy in [(28, 38), (44, 62), (76, 66)]:
            paint_blob(g, sx, sy, 1.6, 1.4, 3)
        return render_grid_ink(g, VOLCANIC_RAMP, MUSEUM_INK)

    if stage == 1:
        # Heavy sweeping bone-amber tail whip crescent
        samples = 50
        for i in range(samples + 1):
            t = i / samples
            px = 18.0 + t * 92.0
            py = 62.0 - 24.0 * math.sin(t * math.pi * 0.85) - t * 6.0
            belly = math.sin(t * math.pi)
            tip_taper = max(0.0, 1.0 - max(0.0, (t - 0.68) / 0.32) ** 1.2)
            r = 0.7 + 9.2 * (belly ** 0.72) * tip_taper
            paint_blob(g, px - 1.5 * tip_taper, py + 2.2 * tip_taper, max(0.6, r * 1.08), max(0.6, r * 0.85), 1)
            paint_blob(g, px, py + 0.4 * tip_taper, max(0.6, r * 0.90), max(0.6, r * 0.72), 2)
            if t > 0.16:
                paint_blob(g, px + 1.0 * tip_taper, py - 1.0 * tip_taper, max(0.5, r * 0.66), max(0.5, r * 0.50), 3)
            if t > 0.40:
                paint_blob(g, px + 1.4 * tip_taper, py - 1.6 * tip_taper, max(0.5, r * 0.42), max(0.5, r * 0.30), 4)
            if i in (9, 18, 28, 37):
                paint_curved_tongue(g, px - 2, py + 2, px - 14, py + 10, -4, 3, 2.8, 0.7,
                                    lambda lt: 2 if lt < 0.5 else 1)
        for sx, sy, sv in [(114, 36, 4), (102, 28, 3), (62, 29, 3), (28, 66, 1)]:
            paint_blob(g, sx, sy, 1.7, 1.4, sv)
        return render_grid_ink(g, VOLCANIC_RAMP, MUSEUM_INK)

    if stage == 2:
        # Pounce ferocious triple parallel claw-slash rends (solid continuous tips)
        for idx, dy in enumerate([-16.0, 0.0, 16.0]):
            x0, y0 = 20.0 - idx * 4.0, 56.0 + dy
            x1, y1 = 108.0 - idx * 3.0, 34.0 + dy
            paint_curved_tongue(g, x0, y0, x1, y1, 4.0, -10.0, 3.8, 1.15,
                                lambda t: 1 if t < 0.22 else (2 if t < 0.52 else (3 if t < 0.78 else 4)), steps=28)
            paint_curved_tongue(g, x0 + 18, y0 - 4, x1 - 4, y1 - 1, 2.0, -7.0, 1.9, 0.9,
                                lambda t: 3 if t < 0.5 else 4, steps=22)
        for sx, sy, sv in [(112, 32, 4), (108, 48, 4), (104, 64, 3), (30, 38, 2)]:
            paint_blob(g, sx, sy, 1.6, 1.4, sv)
        return render_grid_ink(g, VOLCANIC_RAMP, MUSEUM_INK)

    # Frame 3: follow-through dispersing amber wisps
    for bx, by, ex, ey in [(40, 58, 22, 64), (72, 42, 50, 50), (100, 34, 82, 40)]:
        paint_curved_tongue(g, bx, by, ex, ey, -3, -3, 2.8, 0.8,
                            lambda t: 3 if t < 0.35 else (2 if t < 0.7 else 1))
    return render_grid_ink(g, VOLCANIC_RAMP, MUSEUM_INK)


def build_museum_row1(stage: int) -> Image.Image:
    """Row 1 (frames 4..7): Stomp seismic pillar, jagged rock spike A, spire B, flying rock chips."""
    g = new_grid()
    cx = 64.0
    if stage == 0:
        # Frame 4: Vertical seismic/volcanic eruption pillar
        paint_curved_tongue(g, cx, 86, cx, 10, 0, 0, 15.0, 2.2,
                            lambda t: 1 if t > 0.82 else (2 if t > 0.52 else (3 if t > 0.25 else 4)))
        for side in (-1.0, 1.0):
            paint_curved_tongue(g, cx + side * 8, 84, cx + side * 14, 24, side * 4, -8, 6.2, 1.2,
                                lambda t: 2 if t < 0.6 else 1)
            paint_curved_tongue(g, cx + side * 14, 86, cx + side * 24, 52, side * 6, -4, 4.5, 1.0,
                                lambda t: 2 if t < 0.5 else 1)
        paint_blob(g, cx, 78, 20.0, 7.0, 3)
        paint_blob(g, cx, 72, 11.0, 12.0, 4)
        for sx, sy, sv in [(cx - 26, 40, 3), (cx + 26, 36, 4), (cx - 18, 18, 2), (cx + 20, 22, 2)]:
            paint_blob(g, sx, sy, 1.8, 1.6, sv)
        return render_grid_ink(g, VOLCANIC_RAMP, MUSEUM_INK)

    if stage in (1, 2):
        # Frames 5 & 6: Craggy asymmetrical pixel volcanic rock spires with lava fissures
        if stage == 1:
            spires = [(40, 82, 26, 32, -3), (64, 82, 62, 14, 4), (90, 82, 102, 36, 3)]
        else:
            spires = [(36, 84, 28, 40, -4), (62, 84, 60, 10, 3), (88, 84, 98, 32, 4)]
        for bx, by, tx, ty, jag in spires:
            w = 13.5 if abs(tx - 62) < 6 else 10.5
            mid_y = (by + ty) * 0.55
            paint_poly(g, [
                (bx - w, by), (bx - w * 0.62 + jag * 0.4, mid_y + 4),
                (tx - 2, mid_y - 10), (tx, ty),
                (tx + 3, mid_y - 4), (bx + w * 0.65, mid_y + 6), (bx + w, by),
            ], 2)
            paint_poly(g, [(bx + 1, by), (tx, ty), (tx + 3, mid_y - 4), (bx + w * 0.65, mid_y + 6), (bx + w, by)], 1)
            paint_poly(g, [(bx - w * 0.7, by), (bx - w * 0.62 + jag * 0.4, mid_y + 4), (tx, ty), (bx - 1, by)], 3)
            paint_curved_tongue(g, bx - w * 0.4, by - 4, tx, ty + 2, jag * 0.5, 0, 1.6, 0.9, lambda t: 4)
            paint_curved_tongue(g, bx, by - 3, tx + (bx - tx) * 0.42, mid_y,
                                2.0, 0.0, 2.0, 0.9, lambda t: 6 if t < 0.5 else 5)
        paint_blob(g, cx, 82, 36.0, 5.0, 1)
        return render_grid_ink(g, ROCK_RAMP, MUSEUM_INK)

    # Frame 7: Angular flying rock chips & gravel scatter
    chips = [
        (30, 62, 5.0), (44, 36, 6.2), (60, 22, 5.5), (76, 30, 6.5),
        (92, 50, 5.2), (54, 64, 4.5), (80, 66, 4.8),
    ]
    for i, (x, y, sz) in enumerate(chips):
        pts = [
            (x - sz, y + sz * 0.2), (x - sz * 0.3, y - sz * 0.9),
            (x + sz * 0.9, y - sz * 0.4), (x + sz * 0.5, y + sz * 0.7),
        ]
        paint_poly(g, pts, 2 if i % 2 == 0 else 1)
        paint_blob(g, x - sz * 0.25, y - sz * 0.3, sz * 0.38, sz * 0.32, 3 if i % 2 else 6)
    return render_grid_ink(g, ROCK_RAMP, MUSEUM_INK)


def build_museum_row2(stage: int) -> Image.Image:
    """Row 2 (frames 8..11): Roar shockwave A, twin roar B, reactor flare, meteor flame plume."""
    g = new_grid()
    cx, cy = 64.0, 48.0

    if stage in (0, 1):
        # Frames 8 & 9: Tapered directional mechanical roar shockwave arcs facing RIGHT
        rings = [36.0] if stage == 0 else [26.0, 46.0]
        for r_idx, rx in enumerate(rings):
            ry = rx * 0.92
            for y in range(4, ART_H - 4):
                for x in range(4, ART_W - 4):
                    dx = x - (cx - 14.0)
                    dy = y - cy
                    if dx <= 0:
                        continue
                    ang = math.atan2(dy, dx)
                    if abs(ang) > 0.98:
                        continue
                    taper = math.cos(ang / 0.98 * math.pi * 0.5) ** 0.55
                    dist = math.hypot(dx / rx, dy / ry)
                    wall = (0.16 if r_idx == 0 else 0.12) * taper
                    if wall > 0.02 and abs(dist - 1.0) <= wall:
                        heat = 1.0 - abs(dist - 1.0) / wall + bayer(x, y)
                        val = 4 if heat >= 0.88 else (3 if heat >= 0.58 else (2 if heat >= 0.28 else 1))
                        set_px(g, x, y, val)
            for end_ang in (-0.98, 0.98):
                sx = (cx - 14.0) + math.cos(end_ang) * rx * 1.08
                sy = cy + math.sin(end_ang) * ry * 1.08
                paint_blob(g, sx, sy, 1.5, 1.4, 3)
        return render_grid_ink(g, VOLCANIC_RAMP, MUSEUM_INK)

    if stage == 2:
        # Frame 10: Blazing amber reactor core flare
        for i in range(8):
            ang = i * math.pi / 4.0
            length = 30.0 if i % 2 == 0 else 19.0
            paint_curved_tongue(g, cx, cy, cx + math.cos(ang) * length, cy + math.sin(ang) * length,
                                0, 0, 4.4 if i % 2 == 0 else 3.0, 0.8,
                                lambda t: 4 if t < 0.4 else (3 if t < 0.72 else 2))
        paint_blob(g, cx, cy, 11.0, 11.0, 3)
        paint_blob(g, cx, cy, 7.2, 7.2, 4)
        return render_grid_ink(g, VOLCANIC_RAMP, MUSEUM_INK)

    # Frame 11: Blazing meteor fire-tail plume (vertical comet)
    paint_curved_tongue(g, cx, 78, cx, 10, -4, 0, 10.5, 1.5,
                        lambda t: 4 if t < 0.25 else (3 if t < 0.55 else (2 if t < 0.82 else 1)))
    for side in (-1.0, 1.0):
        paint_curved_tongue(g, cx + side * 7, 72, cx + side * 14, 24, side * 4, -6, 4.8, 0.9,
                            lambda t: 3 if t < 0.3 else (2 if t < 0.65 else 1))
    paint_blob(g, cx, 72, 9.5, 7.5, 4)
    for sx, sy, sv in [(cx - 18, 34, 3), (cx + 18, 28, 3), (cx - 14, 16, 1)]:
        paint_blob(g, sx, sy, 1.6, 1.4, sv)
    return render_grid_ink(g, VOLCANIC_RAMP, MUSEUM_INK)


def build_museum_row3(stage: int) -> Image.Image:
    """Row 3 (frames 12..15): Hydraulic steam A/B, heavy seismic dust, bone-gold impact starburst."""
    g = new_grid()
    cx, cy = 64.0, 48.0

    if stage in (0, 1):
        # Hydraulic steam clouds
        lobes = [(-8, 4, 7.5, 6.8), (2, -3, 9.2, 8.2), (11, 4, 7.5, 6.5)] if stage == 0 else [
            (-16, 4, 8.5, 7.5), (-3, -8, 10.0, 8.8), (14, -4, 8.8, 7.8), (18, 8, 6.5, 5.5)
        ]
        for lx, ly, rx, ry in lobes:
            paint_blob(g, cx + lx, cy + ly, rx, ry, 1)
        for lx, ly, rx, ry in lobes:
            paint_blob(g, cx + lx - 0.8, cy + ly - 1.5, rx * 0.85, ry * 0.80, 2)
        for lx, ly, rx, ry in lobes:
            paint_blob(g, cx + lx - 2.0, cy + ly - 2.6, rx * 0.48, ry * 0.42, 3)
        return render_grid_ink(g, STEAM_RAMP, MUSEUM_INK)

    if stage == 2:
        # Heavy wide seismic ground dust cloud
        lobes = [(-22, 6, 9.5, 8.0), (-8, -4, 12.5, 10.5), (10, -2, 11.5, 9.5), (24, 6, 9.0, 7.5), (2, 8, 12.0, 7.5)]
        for lx, ly, rx, ry in lobes:
            paint_blob(g, cx + lx, cy + ly, rx, ry, 1)
        for lx, ly, rx, ry in lobes:
            paint_blob(g, cx + lx - 1.0, cy + ly - 1.8, rx * 0.86, ry * 0.80, 2)
        for lx, ly, rx, ry in lobes:
            paint_blob(g, cx + lx - 2.4, cy + ly - 3.2, rx * 0.48, ry * 0.42, 3)
        return render_grid_ink(g, DUST_RAMP, MUSEUM_INK)

    # Frame 15: Bone-gold impact starburst / dizzy glint
    spikes = [(0.0, 29, 5.2), (0.78, 18, 3.5), (1.57, 26, 4.8), (2.35, 17, 3.4),
              (3.14, 27, 4.8), (3.92, 18, 3.5), (4.71, 26, 4.8), (5.50, 19, 3.5)]
    for ang, length, r0 in spikes:
        paint_curved_tongue(g, cx, cy, cx + math.cos(ang) * length, cy + math.sin(ang) * length,
                            0, 0, r0, 0.9, lambda t: 4 if t < 0.35 else (3 if t < 0.65 else (2 if t < 0.85 else 1)))
    paint_blob(g, cx, cy, 8.8, 8.8, 3)
    paint_blob(g, cx, cy, 6.0, 6.0, 4)
    return render_grid_ink(g, VOLCANIC_RAMP, MUSEUM_INK)


def main() -> None:
    fx_dir = Path(__file__).resolve().parent

    market_heavy = [
        build_sidekick_frame(0), build_sidekick_frame(1), build_sidekick_frame(2), build_sidekick_frame(3),
        build_tornado_frame(0), build_tornado_frame(1), build_tornado_frame(2), build_tornado_frame(3),
        build_enrage_frame(0), build_enrage_frame(1), build_enrage_frame(2), build_enrage_frame(3),
        build_recover_hit_frame(0), build_recover_hit_frame(1), build_recover_hit_frame(2), build_recover_hit_frame(3),
    ]
    assemble_sheet(market_heavy, fx_dir / "market_vfx_heavy.png")

    museum_cells = [
        build_museum_row0(0), build_museum_row0(1), build_museum_row0(2), build_museum_row0(3),
        build_museum_row1(0), build_museum_row1(1), build_museum_row1(2), build_museum_row1(3),
        build_museum_row2(0), build_museum_row2(1), build_museum_row2(2), build_museum_row2(3),
        build_museum_row3(0), build_museum_row3(1), build_museum_row3(2), build_museum_row3(3),
    ]
    assemble_sheet(museum_cells, fx_dir / "museum_vfx.png")


if __name__ == "__main__":
    main()
