#!/usr/bin/env python3
"""Normalize generated 4x4 baseball sprite sheets to 16-bit pixel art (1216x960)."""

from __future__ import annotations

import argparse
from collections import deque
from pathlib import Path
import statistics
import sys

from PIL import Image

CELL_W = 304
CELL_H = 240
COLS = 4
ROWS = 4
SHEET_W = CELL_W * COLS
SHEET_H = CELL_H * ROWS
FEET_X = 144
FEET_Y = 224
MAX_SPRITE_W = 296
MAX_SPRITE_H = 220
MAX_PALETTE_COLORS = 96
MIN_SPECK_PIXELS = 20


def _is_chroma_green(r: int, g: int, b: int) -> bool:
    return g > 130 and (g - max(r, b)) > 38


def _is_interior_chroma_green(r: int, g: int, b: int) -> bool:
    return g > 150 and (g - max(r, b)) > 55 and r < 150 and b < 150


def remove_chroma_background(im: Image.Image) -> Image.Image:
    """Remove solid chroma-key green background (or normalize existing alpha) with binary alpha."""
    rgba = im.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()

    # Check if input already has a transparent border.
    border_coords = (
        [(x, 0) for x in range(w)]
        + [(x, h - 1) for x in range(w)]
        + [(0, y) for y in range(1, h - 1)]
        + [(w - 1, y) for y in range(1, h - 1)]
    )
    transparent_border = sum(1 for x, y in border_coords if px[x, y][3] < 32)
    if transparent_border > len(border_coords) * 0.25:
        out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        opx = out.load()
        for y in range(h):
            for x in range(w):
                r, g, b, a = px[x, y]
                if a >= 128 and not _is_interior_chroma_green(r, g, b):
                    opx[x, y] = (r, g, b, 255)
        return _despill_edges(out)

    bg_mask = bytearray(w * h)
    queue: deque[tuple[int, int]] = deque()

    def try_seed(x: int, y: int) -> None:
        idx = y * w + x
        if bg_mask[idx]:
            return
        r, g, b, a = px[x, y]
        if a < 64 or _is_chroma_green(r, g, b):
            bg_mask[idx] = 1
            queue.append((x, y))

    for x, y in border_coords:
        try_seed(x, y)

    while queue:
        cx, cy = queue.popleft()
        for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
            if 0 <= nx < w and 0 <= ny < h:
                try_seed(nx, ny)

    # Also clear enclosed pockets of bright neon chroma-green (e.g. between arm & torso).
    for y in range(h):
        row_off = y * w
        for x in range(w):
            if not bg_mask[row_off + x]:
                r, g, b, a = px[x, y]
                if a < 64 or _is_interior_chroma_green(r, g, b):
                    bg_mask[row_off + x] = 1

    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    opx = out.load()
    for y in range(h):
        row_off = y * w
        for x in range(w):
            if not bg_mask[row_off + x]:
                r, g, b, _ = px[x, y]
                opx[x, y] = (r, g, b, 255)

    return _despill_edges(out)


def _despill_edges(im: Image.Image) -> Image.Image:
    """Remove green fringe on opaque pixels adjacent to transparent pixels."""
    w, h = im.size
    px = im.load()
    out = im.copy()
    opx = out.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            touches_transparent = False
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                nx, ny = x + dx, y + dy
                if not (0 <= nx < w and 0 <= ny < h) or px[nx, ny][3] == 0:
                    touches_transparent = True
                    break
            if touches_transparent and g > max(r, b):
                opx[x, y] = (r, max(r, b), b, 255)
    return out


def _find_cuts(densities: list[int], total: int, parts: int) -> list[int]:
    cuts = [0]
    margin = round(total * 0.08)
    for k in range(1, parts):
        target = round(total * k / parts)
        lo = max(cuts[-1] + 8, target - margin)
        hi = min(total - 8, target + margin)
        best_pos = min(range(lo, hi + 1), key=lambda pos: (densities[pos], abs(pos - target)))
        cuts.append(best_pos)
    cuts.append(total)
    return cuts


def slice_4x4(im: Image.Image) -> list[Image.Image]:
    """Slice sheet into 16 cells along minimum-density seams near 1/4, 2/4, 3/4."""
    w, h = im.size
    px = im.load()
    col_counts = [0] * w
    row_counts = [0] * h
    for y in range(h):
        rc = 0
        for x in range(w):
            if px[x, y][3] > 0:
                col_counts[x] += 1
                rc += 1
        row_counts[y] = rc

    x_cuts = _find_cuts(col_counts, w, COLS)
    y_cuts = _find_cuts(row_counts, h, ROWS)

    cells: list[Image.Image] = []
    for r in range(ROWS):
        for c in range(COLS):
            cell = im.crop((x_cuts[c], y_cuts[r], x_cuts[c + 1], y_cuts[r + 1]))
            cells.append(_remove_small_specks(cell, MIN_SPECK_PIXELS))
    return cells


def _remove_small_specks(cell: Image.Image, min_pixels: int) -> Image.Image:
    w, h = cell.size
    px = cell.load()
    visited = bytearray(w * h)
    out = cell.copy()
    opx = out.load()

    for y in range(h):
        for x in range(w):
            idx = y * w + x
            if visited[idx] or px[x, y][3] == 0:
                continue
            comp: list[tuple[int, int]] = []
            q: deque[tuple[int, int]] = deque([(x, y)])
            visited[idx] = 1
            while q:
                cx, cy = q.popleft()
                comp.append((cx, cy))
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, -1), (-1, 1), (1, 1)):
                    nx, ny = cx + dx, cy + dy
                    if 0 <= nx < w and 0 <= ny < h:
                        nidx = ny * w + nx
                        if not visited[nidx] and px[nx, ny][3] > 0:
                            visited[nidx] = 1
                            q.append((nx, ny))
            if len(comp) < min_pixels:
                for sx, sy in comp:
                    opx[sx, sy] = (0, 0, 0, 0)
    return out


def _bleed_rgb_for_downscale(im: Image.Image, passes: int = 3) -> Image.Image:
    """Copy nearest opaque RGB into adjacent transparent pixels to avoid dark fringes on downscale."""
    w, h = im.size
    cur = im.copy()
    for _ in range(passes):
        src = cur.load()
        nxt = cur.copy()
        dst = nxt.load()
        for y in range(h):
            for x in range(w):
                if src[x, y][3] > 0:
                    continue
                rs = gs = bs = cnt = 0
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h:
                        nr, ng, nb, na = src[nx, ny]
                        if na > 0:
                            rs += nr
                            gs += ng
                            bs += nb
                            cnt += 1
                if cnt > 0:
                    dst[x, y] = (rs // cnt, gs // cnt, bs // cnt, 0)
        cur = nxt
    return cur


def crunch_pixel_art(cell: Image.Image, scale: float) -> Image.Image:
    """Crop, scale, crunch to crisp 2x2 pixel clusters, and enforce binary alpha."""
    bbox = cell.getbbox()
    if bbox is None:
        raise ValueError("Encountered empty cell while normalizing sprite sheet.")
    cropped = cell.crop(bbox)
    bw, bh = cropped.size
    half_w = max(1, round(bw * scale / 2.0))
    half_h = max(1, round(bh * scale / 2.0))

    bled = _bleed_rgb_for_downscale(cropped, passes=3)
    rgb_small = bled.convert("RGB").resize((half_w, half_h), Image.Resampling.BOX)
    alpha_small = cropped.getchannel("A").resize((half_w, half_h), Image.Resampling.BILINEAR)

    rgb_up = rgb_small.resize((half_w * 2, half_h * 2), Image.Resampling.NEAREST)
    alpha_up = alpha_small.resize((half_w * 2, half_h * 2), Image.Resampling.NEAREST)

    out = Image.new("RGBA", rgb_up.size, (0, 0, 0, 0))
    rpx = rgb_up.load()
    apx = alpha_up.load()
    opx = out.load()
    for y in range(out.height):
        for x in range(out.width):
            if apx[x, y] >= 128:
                r, g, b = rpx[x, y]
                opx[x, y] = (r, g, b, 255)
    return out


def quantize_frames_palette(frames: list[Image.Image], max_colors: int) -> list[Image.Image]:
    """Quantize all opaque pixels across all frames to a single crisp palette."""
    total_w = sum(f.width for f in frames)
    max_h = max(f.height for f in frames)
    strip = Image.new("RGB", (total_w, max_h), (16, 18, 38))
    x_off = 0
    for f in frames:
        strip.paste(f.convert("RGB"), (x_off, 0), f.getchannel("A"))
        x_off += f.width

    paletted = strip.quantize(colors=max_colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    quantized_rgb = paletted.convert("RGB")

    result: list[Image.Image] = []
    x_off = 0
    for f in frames:
        q_crop = quantized_rgb.crop((x_off, 0, x_off + f.width, f.height))
        x_off += f.width
        out = Image.new("RGBA", f.size, (0, 0, 0, 0))
        qpx = q_crop.load()
        fpx = f.load()
        opx = out.load()
        for y in range(f.height):
            for x in range(f.width):
                if fpx[x, y][3] == 255:
                    r, g, b = qpx[x, y]
                    opx[x, y] = (r, g, b, 255)
        result.append(out)
    return result


def anchor_frame(frame: Image.Image) -> tuple[int, int]:
    """Compute (paste_x, paste_y) inside 304x240 cell aligning feet to (144, 224)."""
    bbox = frame.getbbox()
    if bbox is None:
        raise ValueError("Frame became empty after quantization.")
    px = frame.load()
    bottom_y = bbox[3] - 1
    foot_band_top = max(bbox[1], bottom_y - max(2, round((bbox[3] - bbox[1]) * 0.20)))
    xs: list[int] = []
    for y in range(foot_band_top, bottom_y + 1):
        for x in range(bbox[0], bbox[2]):
            if px[x, y][3] > 0:
                xs.append(x)
    feet_x = statistics.mean(xs) if xs else (bbox[0] + bbox[2]) * 0.5

    paste_x = round(FEET_X - feet_x)
    paste_y = round(FEET_Y - (bottom_y + 1))

    # Clamp with >= 2px transparent cell margin so nothing touches cell seams.
    min_x = 2 - bbox[0]
    max_x = CELL_W - 2 - bbox[2]
    min_y = 2 - bbox[1]
    max_y = CELL_H - 2 - bbox[3]
    if min_x <= max_x:
        paste_x = max(min_x, min(max_x, paste_x))
    if min_y <= max_y:
        paste_y = max(min_y, min(max_y, paste_y))
    return paste_x, paste_y


def validate_sheet(sheet: Image.Image, max_colors: int = 128) -> dict[str, object]:
    """Run strict QA assertions matching game sprite standards."""
    assert sheet.size == (SHEET_W, SHEET_H), f"Expected {SHEET_W}x{SHEET_H}, got {sheet.size}"
    px = sheet.load()
    opaque_colors: set[tuple[int, int, int]] = set()
    partial_alpha = 0
    lingering_green = 0

    for y in range(SHEET_H):
        for x in range(SHEET_W):
            r, g, b, a = px[x, y]
            if 0 < a < 255:
                partial_alpha += 1
            elif a == 255:
                opaque_colors.add((r, g, b))
                if _is_interior_chroma_green(r, g, b):
                    lingering_green += 1

    assert partial_alpha == 0, f"Expected hard binary alpha, found {partial_alpha} semi-transparent pixels"
    assert len(opaque_colors) <= max_colors, f"Too many colors: {len(opaque_colors)} > {max_colors}"
    assert lingering_green == 0, f"Found {lingering_green} lingering neon green pixels"

    heights: list[int] = []
    for idx in range(COLS * ROWS):
        cx = (idx % COLS) * CELL_W
        cy = (idx // COLS) * CELL_H
        cell = sheet.crop((cx, cy, cx + CELL_W, cy + CELL_H))
        bbox = cell.getbbox()
        assert bbox is not None, f"Cell {idx} is empty"
        assert bbox[0] >= 1 and bbox[1] >= 1 and bbox[2] <= CELL_W - 1 and bbox[3] <= CELL_H - 1, (
            f"Cell {idx} touches or clips edge: bbox={bbox}"
        )
        heights.append(bbox[3] - bbox[1])

    return {
        "size": f"{sheet.width}x{sheet.height}",
        "colors": len(opaque_colors),
        "partial_alpha": partial_alpha,
        "row0_heights": heights[:4],
        "all_heights": heights,
    }


def normalize_sheet(input_path: Path, output_path: Path, target_height: int) -> dict[str, object]:
    raw = Image.open(input_path)
    clean = remove_chroma_background(raw)
    cells = slice_4x4(clean)

    bboxes = [c.getbbox() for c in cells]
    for i, b in enumerate(bboxes):
        if b is None:
            raise ValueError(f"{input_path}: sliced cell {i} is empty")

    row0_heights = [bboxes[i][3] - bboxes[i][1] for i in range(4)]
    ref_h = statistics.median(row0_heights)
    scale = target_height / ref_h

    max_w = max(b[2] - b[0] for b in bboxes)
    max_h = max(b[3] - b[1] for b in bboxes)
    if max_w * scale > MAX_SPRITE_W:
        scale = min(scale, MAX_SPRITE_W / max_w)
    if max_h * scale > MAX_SPRITE_H:
        scale = min(scale, MAX_SPRITE_H / max_h)

    crunched = [crunch_pixel_art(c, scale) for c in cells]
    quantized = quantize_frames_palette(crunched, MAX_PALETTE_COLORS)

    sheet = Image.new("RGBA", (SHEET_W, SHEET_H), (0, 0, 0, 0))
    for idx, frame in enumerate(quantized):
        px, py = anchor_frame(frame)
        cx = (idx % COLS) * CELL_W
        cy = (idx // COLS) * CELL_H
        sheet.paste(frame, (cx + px, cy + py), frame)

    stats = validate_sheet(sheet)
    output_path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(output_path, "PNG", optimize=True)
    return stats


def build_street_preview(
    sheet_paths: list[Path],
    bg_path: Path,
    hero_path: Path,
    out_path: Path,
) -> None:
    """Composite sample frames from normalized sheets onto station.png beside Ah-Hao."""
    bg = Image.open(bg_path).convert("RGBA").resize((1280, 720), Image.Resampling.NEAREST)
    hero_atlas = Image.open(hero_path).convert("RGBA")
    # Guard pose in hero_view.gd: Rect2(64, 651, 192, 266), pivot (155, 914), scale 0.61
    guard = hero_atlas.crop((64, 651, 64 + 192, 651 + 266))
    gw = round(192 * 0.61)
    gh = round(266 * 0.61)
    guard_scaled = guard.resize((gw, gh), Image.Resampling.BILINEAR)
    hero_foot = (220, 585)
    hx = round(hero_foot[0] - (155 - 64) * 0.61)
    hy = round(hero_foot[1] - (914 - 651) * 0.61)
    bg.paste(guard_scaled, (hx, hy), guard_scaled)

    # Show up to 3 players across 3 poses (run 0, windup/coil 7, contact/release 10)
    sample_frames = [0, 7, 10]
    x_cursor = 420
    for sp in sheet_paths:
        sheet = Image.open(sp).convert("RGBA")
        for f_idx in sample_frames:
            cx = (f_idx % COLS) * CELL_W
            cy = (f_idx // COLS) * CELL_H
            cell = sheet.crop((cx, cy, cx + CELL_W, cy + CELL_H))
            bg.paste(cell, (x_cursor - FEET_X, 585 - FEET_Y), cell)
            x_cursor += 140
        x_cursor += 20

    out_path.parent.mkdir(parents=True, exist_ok=True)
    bg.save(out_path, "PNG")


def main() -> int:
    parser = argparse.ArgumentParser(description="Normalize 4x4 baseball pixel sprite sheets.")
    parser.add_argument("--input", type=Path, required=True, help="Raw input PNG path")
    parser.add_argument("--output", type=Path, required=True, help="Normalized output PNG path")
    parser.add_argument("--target-height", type=int, required=True, help="Target Row-0 median sprite height (px)")
    parser.add_argument("--preview-bg", type=Path, help="Optional street background PNG for scale preview")
    parser.add_argument("--preview-hero", type=Path, help="Optional hero-actions.png for scale comparison")
    parser.add_argument("--preview-out", type=Path, help="Optional preview output PNG path")
    args = parser.parse_args()

    stats = normalize_sheet(args.input, args.output, args.target_height)
    print(f"OK {args.output}: {stats}")

    if args.preview_bg and args.preview_hero and args.preview_out:
        build_street_preview([args.output], args.preview_bg, args.preview_hero, args.preview_out)
        print(f"Preview saved to {args.preview_out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
