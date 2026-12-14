#!/usr/bin/env python3
"""Generate 16-bit Neo-Geo pixel-art VFX atlas for 六角霸主 (1024x768, 4x4)."""

from __future__ import annotations

import math
from pathlib import Path

from PIL import Image

ART_W = 128
ART_H = 96
SCALE = 2
CELL_W = ART_W * SCALE
CELL_H = ART_H * SCALE
COLS = 4
ROWS = 4
SHEET_W = CELL_W * COLS
SHEET_H = CELL_H * ROWS

INK = (29, 20, 41, 255)

FIRE_RAMP = {
    1: (164, 34, 52, 255),   # Deep crimson shadow
    2: (235, 98, 36, 255),   # Vivid ember orange
    3: (255, 202, 64, 255),  # Blazing gold
    4: (255, 248, 214, 255), # Hot ivory core
}

DUST_RAMP = {
    1: (122, 86, 102, 255),  # Warm plum shadow
    2: (216, 173, 126, 255), # Warm sand midtone
    3: (255, 240, 206, 255), # Bright cream highlight
}

BAYER_2X2 = ((0, 2), (3, 1))


def new_grid() -> list[list[int]]:
    return [[0] * ART_W for _ in range(ART_H)]


def bayer(x: int, y: int) -> float:
    return (BAYER_2X2[y & 1][x & 1] - 1.5) * 0.14


def set_px(grid: list[list[int]], x: int, y: int, val: int) -> None:
    if 2 <= x < ART_W - 2 and 2 <= y < ART_H - 2 and val > grid[y][x]:
        grid[y][x] = val


def paint_blob(grid: list[list[int]], cx: float, cy: float, rx: float, ry: float, val: int) -> None:
    x0 = max(2, int(math.floor(cx - rx - 1)))
    x1 = min(ART_W - 3, int(math.ceil(cx + rx + 1)))
    y0 = max(2, int(math.floor(cy - ry - 1)))
    y1 = min(ART_H - 3, int(math.ceil(cy + ry + 1)))
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            dx = (x - cx) / max(0.45, rx)
            dy = (y - cy) / max(0.45, ry)
            if dx * dx + dy * dy <= 1.0:
                set_px(grid, x, y, val)


def paint_curved_tongue(
    grid: list[list[int]],
    x0: float,
    y0: float,
    x1: float,
    y1: float,
    bend_x: float,
    bend_y: float,
    r0: float,
    r1: float,
    val_fn,
    steps: int = 22,
) -> None:
    """Quadratic Bezier flame/slash tongue with per-step radius & tone."""
    cx = (x0 + x1) * 0.5 + bend_x
    cy = (y0 + y1) * 0.5 + bend_y
    for i in range(steps + 1):
        t = i / steps
        u = 1.0 - t
        x = u * u * x0 + 2 * u * t * cx + t * t * x1
        y = u * u * y0 + 2 * u * t * cy + t * t * y1
        r = r0 + (r1 - r0) * t
        paint_blob(grid, x, y, r, r, val_fn(t))


def render_grid(grid: list[list[int]], ramp: dict[int, tuple[int, int, int, int]]) -> Image.Image:
    """Apply 1-art-px morphological INK outline and upscale 2x NEAREST."""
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
                px[x, y] = INK

    return img.resize((CELL_W, CELL_H), Image.Resampling.NEAREST)


def hex_dist(dx: float, dy: float, rx: float, ry: float, rot: float = 0.0) -> float:
    ang = math.atan2(dy / ry, dx / rx) + rot
    sector = math.pi / 3.0
    local = ((ang % sector) + sector) % sector - sector * 0.5
    r_ell = math.hypot(dx / rx, dy / ry)
    hex_scale = math.cos(sector * 0.5) / max(0.25, math.cos(local))
    return r_ell / hex_scale


def build_palms_frame(stage: int) -> Image.Image:
    """Row 0: Fiery Hex-Chi Blast (frames 0..3), aerodynamic forward-facing hex shockwave."""
    g = new_grid()
    cx, cy = 62.0 + stage * 5.0, 48.0

    if stage == 0:
        # Ignition: sharp 6-pointed blazing hex-starburst
        for i in range(6):
            ang = i * math.pi / 3.0
            tx = cx + math.cos(ang) * 16.0
            ty = cy + math.sin(ang) * 20.0
            paint_curved_tongue(g, cx, cy, tx, ty, -2.0, math.sin(ang) * 2.0, 5.0, 1.0,
                                lambda t: 4 if t < 0.35 else (3 if t < 0.7 else 1))
        paint_blob(g, cx + 1.0, cy, 8.5, 10.5, 4)
        for sx, sy in [(cx + 18, cy - 10), (cx + 19, cy + 10), (cx - 15, cy - 14), (cx - 15, cy + 14)]:
            paint_blob(g, sx, sy, 1.5, 1.4, 3)
        return render_grid(g, FIRE_RAMP)

    if stage in (1, 2):
        rx = 16.0 if stage == 1 else 21.0
        ry = 26.0 if stage == 1 else 32.0
        half_wall = 5.4 if stage == 1 else 4.2
        for y in range(4, ART_H - 4):
            for x in range(4, ART_W - 4):
                dx = x - cx
                dy = y - cy
                d = hex_dist(dx, dy, rx, ry)
                ang = math.atan2(dy, dx)
                if stage == 2 and dx < -rx * 0.25 and abs(math.sin(ang * 4.0)) < 0.50:
                    continue
                # Crisp hexagon walls (stronger thickness on leading right face)
                local_wall = half_wall * (1.25 if dx > 0 else 0.78)
                norm_wall = local_wall / ((rx + ry) * 0.5)
                ring_d = abs(d - 1.0)
                if ring_d <= norm_wall:
                    front_bias = max(-0.45, min(0.55, dx / max(1.0, rx) * 0.52))
                    heat = 1.0 - (ring_d / norm_wall) + front_bias + bayer(x, y)
                    if heat >= 1.00:
                        val = 4
                    elif heat >= 0.68:
                        val = 3
                    elif heat >= 0.34:
                        val = 2
                    else:
                        val = 1
                    set_px(g, x, y, val)

        # Sweeping aerodynamic flame tongues curving back from top/bottom/rear corners
        for i in range(6):
            ang = i * math.pi / 3.0
            kx = cx + math.cos(ang) * rx
            ky = cy + math.sin(ang) * ry
            if math.cos(ang) > 0.6:
                continue  # Keep leading right nose clean & sharp
            back_len = (14.0 if stage == 1 else 18.0) + (i % 2) * 4.0
            bend_y = -4.5 if ky < cy else (4.5 if ky > cy else 0.0)
            paint_curved_tongue(
                g, kx, ky, kx - back_len, ky + bend_y * 0.8,
                -back_len * 0.25, -bend_y * 0.6,
                3.6 if stage == 1 else 2.8, 0.9,
                lambda t: 3 if t < 0.22 else (2 if t < 0.62 else 1),
            )

        if stage == 1:
            paint_blob(g, cx + rx * 0.92, cy, 4.5, 11.0, 4)

        sparks = [
            (cx + rx + 8, cy - 7, 4), (cx + rx + 10, cy + 6, 3),
            (cx - rx - 11, cy - 17, 2), (cx - rx - 14, cy + 16, 1),
            (cx + 2, cy - ry - 6, 3), (cx + 2, cy + ry + 6, 2),
        ]
        for sx, sy, sv in sparks:
            paint_blob(g, sx, sy, 1.6, 1.4, sv)
        return render_grid(g, FIRE_RAMP)

    # Frame 3: breaking flame wisps
    for i in range(6):
        ang = i * math.pi / 3.0 + 0.12
        kx = cx + math.cos(ang) * 23.0
        ky = cy + math.sin(ang) * 32.0
        paint_curved_tongue(g, kx + 4.0, ky, kx - 12.0, ky + (4.0 if ky > cy else -4.0),
                            -2.0, 2.0 if ky < cy else -2.0, 2.6, 0.8,
                            lambda t: 3 if t < 0.35 else (2 if t < 0.7 else 1))
    for sx, sy, sv in [(cx + 27, cy - 10, 3), (cx + 25, cy + 14, 2), (cx - 26, cy - 18, 1), (cx - 30, cy + 15, 2)]:
        paint_blob(g, sx, sy, 1.6, 1.4, sv)
    return render_grid(g, FIRE_RAMP)


def build_roundhouse_frame(stage: int) -> Image.Image:
    """Row 1: Sharp 16-bit Neo-Geo Fiery Kick Crescent (frames 4..7)."""
    g = new_grid()

    if stage == 0:
        # Curved emerging flame whip
        paint_curved_tongue(g, 34, 65, 92, 36, 10, 12, 5.2, 0.9,
                            lambda t: 1 if t < 0.2 else (2 if t < 0.55 else (3 if t < 0.8 else 4)))
        paint_curved_tongue(g, 52, 59, 88, 37, 8, 8, 3.0, 0.7,
                            lambda t: 3 if t < 0.5 else 4)
        paint_curved_tongue(g, 42, 63, 22, 68, -4, 3, 2.8, 0.8, lambda t: 2 if t < 0.5 else 1)
        for sx, sy in [(96, 33), (84, 30), (26, 70)]:
            paint_blob(g, sx, sy, 1.5, 1.4, 3)
        return render_grid(g, FIRE_RAMP)

    if stage in (1, 2):
        # Sweeping sharp-tipped crescent with bold curling trailing flame licks
        samples = 52
        base_x = 18.0 if stage == 1 else 26.0
        tip_x = 112.0 if stage == 1 else 110.0
        y_shift = 0.0 if stage == 1 else -7.0

        def arc_pt(t: float) -> tuple[float, float]:
            px = base_x + (tip_x - base_x) * t
            py = 67.0 + y_shift - 34.0 * math.sin(t * math.pi * 0.74) - 6.0 * t
            return px, py

        for i in range(samples + 1):
            t = i / samples
            if stage == 2 and t < 0.34 and (i % 5 < 2):
                continue
            px, py = arc_pt(t)
            belly = math.sin(t * math.pi)
            tip_taper = max(0.0, 1.0 - max(0.0, (t - 0.65) / 0.35) ** 1.2)
            r = (0.6 + 8.8 * (belly ** 0.7) * tip_taper) if stage == 1 else (0.5 + 6.4 * (belly ** 0.75) * tip_taper)

            paint_blob(g, px - 1.5 * tip_taper, py + 2.0 * tip_taper, max(0.6, r * 1.06), max(0.6, r * 0.85), 1)
            paint_blob(g, px, py + 0.3 * tip_taper, max(0.6, r * 0.90), max(0.6, r * 0.74), 2)
            if t > 0.16:
                paint_blob(g, px + 1.0 * tip_taper, py - 1.0 * tip_taper, max(0.5, r * 0.65), max(0.5, r * 0.52), 3)
            if t > 0.42:
                paint_blob(g, px + 1.4 * tip_taper, py - 1.6 * tip_taper, max(0.5, r * 0.42), max(0.5, r * 0.32), 4)

            # Outward-curling flame licks peeling backward off the crescent
            if i in (8, 16, 24, 32, 40):
                lick_len = 13.0 + (i % 3) * 4.0
                up = i in (24, 40)
                paint_curved_tongue(
                    g, px - 2.0, py + (-3.0 if up else 3.0),
                    px - lick_len * 1.25, py + (-lick_len * 0.65 if up else lick_len * 0.75),
                    -lick_len * 0.3, -2.5 if up else 2.5,
                    3.2 if stage == 1 else 2.4, 0.7,
                    lambda lt: 3 if lt < 0.18 else (2 if lt < 0.55 else 1),
                )

        # Sharp blazing leading edge streaks near tip
        for sx, sy, sv in [
            (tip_x + 5, 34 + y_shift, 4), (tip_x - 7, 25 + y_shift, 3),
            (68, 25 + y_shift, 3), (40, 70 + y_shift, 2), (24, 61 + y_shift, 1),
        ]:
            paint_blob(g, sx, sy, 1.7, 1.4, sv)
        return render_grid(g, FIRE_RAMP)

    # Frame 7: dissipating curling flame ribbons
    for bx, by, ex, ey in [(46, 54, 28, 63), (72, 40, 52, 50), (96, 31, 78, 39)]:
        paint_curved_tongue(g, bx, by, ex, ey, -3, -3, 3.0, 0.8,
                            lambda t: 3 if t < 0.35 else (2 if t < 0.7 else 1))
    for sx, sy, sv in [(105, 29, 3), (85, 23, 2), (56, 58, 2), (32, 68, 1)]:
        paint_blob(g, sx, sy, 1.5, 1.4, sv)
    return render_grid(g, FIRE_RAMP)


def build_charge_frame(stage: int) -> Image.Image:
    """Row 2: Pixel Chi-Charge Aura (frames 8..11), clean converging starburst."""
    g = new_grid()
    cx, cy = 64.0, 48.0

    mote_dist = [29.0, 21.0, 14.0, 18.0][stage]
    for i in range(6):
        ang = i * math.pi / 3.0 + stage * 0.26
        mx = cx + math.cos(ang) * mote_dist
        my = cy + math.sin(ang) * mote_dist
        tail_x = mx + math.cos(ang) * (5.0 + stage * 1.4)
        tail_y = my + math.sin(ang) * (5.0 + stage * 1.4)
        paint_curved_tongue(g, mx, my, tail_x, tail_y, 0.0, 0.0, 2.3 if stage >= 2 else 1.8, 0.8,
                            lambda t: 4 if (stage >= 2 and t < 0.35) else (3 if t < 0.6 else 1))

    arm = [7.0, 12.0, 18.0, 25.0][stage]
    thick = [2.2, 3.0, 4.0, 4.8][stage]
    for dx, dy in [(1, 0), (-1, 0), (0, 1), (0, -1)]:
        paint_curved_tongue(g, cx, cy, cx + dx * arm, cy + dy * arm, 0.0, 0.0, thick, 0.8,
                            lambda t: 4 if t < 0.45 else (3 if t < 0.8 else 2))
    if stage >= 2:
        diag_arm = arm * 0.68
        for dx, dy in [(0.707, 0.707), (-0.707, 0.707), (0.707, -0.707), (-0.707, -0.707)]:
            paint_curved_tongue(g, cx, cy, cx + dx * diag_arm, cy + dy * diag_arm, 0.0, 0.0, 2.6, 0.8,
                                lambda t: 3 if t < 0.55 else 1)
    paint_blob(g, cx, cy, 3.6 + stage * 1.1, 3.6 + stage * 1.1, 4)
    return render_grid(g, FIRE_RAMP)


def build_dust_frame(stage: int) -> Image.Image:
    """Row 3 cols 0..2: Metal-Slug chunky billowing pixel dust cloud (frames 12..14)."""
    g = new_grid()
    cx, cy = 64.0, 50.0

    if stage == 0:
        lobes = [(-9, 3, 8.5, 7.5), (0, -2, 10.5, 9.5), (10, 3, 8.8, 7.5), (2, 7, 8.5, 6.2)]
    elif stage == 1:
        lobes = [(-14, 2, 8.5, 7.5), (-3, -5, 10.5, 9.2), (10, -1, 9.5, 8.0), (17, 5, 7.5, 6.2), (1, 6, 9.5, 6.8)]
    else:
        lobes = [(-22, 3, 5.5, 5.0), (-7, -8, 6.5, 5.5), (14, -5, 6.0, 5.0), (24, 5, 4.5, 4.0)]

    for lx, ly, rx, ry in lobes:
        paint_blob(g, cx + lx, cy + ly, rx, ry, 1)
    for lx, ly, rx, ry in lobes:
        paint_blob(g, cx + lx - 0.8, cy + ly - 1.6, rx * 0.86, ry * 0.80, 2)
    for lx, ly, rx, ry in lobes:
        paint_blob(g, cx + lx - 2.0, cy + ly - 2.8, rx * 0.50, ry * 0.44, 3)
    return render_grid(g, DUST_RAMP)


def build_starburst_frame() -> Image.Image:
    """Row 3 col 3: Chunky 8-spike 16-bit impact starburst (frame 15)."""
    g = new_grid()
    cx, cy = 64.0, 48.0
    spikes = [
        (0.0, 28.0, 5.2), (0.72, 18.0, 3.6), (1.55, 25.0, 4.8), (2.32, 16.0, 3.4),
        (3.14, 24.0, 4.8), (3.92, 17.0, 3.4), (4.71, 25.0, 4.8), (5.52, 19.0, 3.6),
    ]
    for ang, length, root_r in spikes:
        tx = cx + math.cos(ang) * length
        ty = cy + math.sin(ang) * length
        paint_curved_tongue(g, cx, cy, tx, ty, 0.0, 0.0, root_r, 0.9,
                            lambda t: 4 if t < 0.35 else (3 if t < 0.65 else (2 if t < 0.85 else 1)))
    paint_blob(g, cx, cy, 8.5, 8.5, 3)
    paint_blob(g, cx, cy, 5.8, 5.8, 4)
    return render_grid(g, FIRE_RAMP)


def validate_sheet(sheet: Image.Image) -> dict[str, object]:
    assert sheet.size == (SHEET_W, SHEET_H), f"Expected {SHEET_W}x{SHEET_H}, got {sheet.size}"
    px = sheet.load()
    colors: set[tuple[int, int, int]] = set()
    partial = 0
    for y in range(SHEET_H):
        for x in range(SHEET_W):
            r, g, b, a = px[x, y]
            if 0 < a < 255:
                partial += 1
            elif a == 255:
                colors.add((r, g, b))
    assert partial == 0, f"Found {partial} semi-transparent pixels"
    for idx in range(COLS * ROWS):
        cx = (idx % COLS) * CELL_W
        cy = (idx // COLS) * CELL_H
        cell = sheet.crop((cx, cy, cx + CELL_W, cy + CELL_H))
        bbox = cell.getbbox()
        assert bbox is not None, f"Cell {idx} is empty"
        assert bbox[0] >= 2 and bbox[1] >= 2 and bbox[2] <= CELL_W - 2 and bbox[3] <= CELL_H - 2, (
            f"Cell {idx} too close to edge: {bbox}"
        )
    return {"size": f"{sheet.width}x{sheet.height}", "colors": len(colors), "partial_alpha": partial}


def main() -> None:
    out_path = Path(__file__).resolve().parent / "market_vfx.png"
    cells = [
        build_palms_frame(0), build_palms_frame(1), build_palms_frame(2), build_palms_frame(3),
        build_roundhouse_frame(0), build_roundhouse_frame(1), build_roundhouse_frame(2), build_roundhouse_frame(3),
        build_charge_frame(0), build_charge_frame(1), build_charge_frame(2), build_charge_frame(3),
        build_dust_frame(0), build_dust_frame(1), build_dust_frame(2), build_starburst_frame(),
    ]
    sheet = Image.new("RGBA", (SHEET_W, SHEET_H), (0, 0, 0, 0))
    for idx, cell in enumerate(cells):
        cx = (idx % COLS) * CELL_W
        cy = (idx // COLS) * CELL_H
        sheet.paste(cell, (cx, cy), cell)

    stats = validate_sheet(sheet)
    sheet.save(out_path, "PNG", optimize=True)
    print(f"OK {out_path}: {stats}")


if __name__ == "__main__":
    main()
