#!/usr/bin/env python3
"""Build the executive's pinstripes, gilt arcs and cut-gem flashes."""

from math import cos, pi, sin, tau
from pathlib import Path

from build_market_vfx import bayer, new_grid, set_px
from build_ch1_extra_vfx import assemble_sheet, paint_poly, render_grid_ink

INK = (27, 23, 40, 255)
VIOLET, ROSE, MINT, GOLD = 0, 4, 8, 12
PALETTE = {
    i: (*bytes.fromhex(color), 255)
    for i, color in enumerate("""
        492a74 894fba df9fff fff0ff
        932956 e35077 ff9b9d fff1d4
        14656c 24b199 9af4db f2fff0
        a04a36 ee872d ffd361 fffad9
    """.split(), 1)
}


def jewel(g, x, y, r, color=GOLD):
    for size, level in [(r, 1), (r * .78, 3), (r * .46, 4)]:
        paint_poly(g, [(x, y-size), (x+size*.68, y), (x, y+size), (x-size*.68, y)], color+level)
    set_px(g, round(x), round(y), color+4)


def flash(g, x, y, r, color=GOLD):
    for i in range(8):
        angle = i * pi / 4
        length = r if i % 2 == 0 else r * .52
        dx, dy = cos(angle), sin(angle)
        for width, tone in [(.18, 2), (.09, 4)]:
            paint_poly(g, [(x+dy*r*width, y-dx*r*width), (x+dx*length, y+dy*length),
                           (x-dy*r*width, y+dx*r*width)], color+tone)
    jewel(g, x, y, r*.44, color)


def ribbon(g, x, y, rx, ry, start, end, width, color):
    # A sharp leading ridge and a dithered, scalloped inner edge.
    for i in range(181):
        t = i / 180
        angle = start + t * (end-start)
        half = width * sin(pi*t)**.7 * (.52 + .75*t)
        for j in range(-int(half*2), int(half*2)+1):
            u = round(x + (rx + j*.5)*cos(angle))
            v = round(y + (ry + j*.5)*sin(angle))
            heat = 1 - abs(j*.5 / max(half, 1) - .32) + bayer(u, v)*.68
            set_px(g, u, v, color+max(1, min(4, int(heat*4)+1)))


def swing(stage, kick):
    g = new_grid()
    sign = 1 if kick else -1
    x, y = 44, 48 - sign*24
    end = (1.03, .44, -.05)[stage] if kick else (.91, .17)[stage]
    start = 2.32 - stage*.38
    for offset, width, color in [(0, 9-stage, VIOLET if kick else ROSE), (13, 2.4, GOLD), (-13, 1.6, GOLD)]:
        ribbon(g, x, y, 57+offset, 48+offset, sign*start, sign*end, width, color)
    flash(g, x+57*cos(end), y+sign*48*sin(end), (10, 16, 9)[stage])
    for i in range(6):
        jewel(g, 24+i*13+stage*3, y+sign*(38-i*4+(i%2)*7), 2+i%3)
    return g


def slam(stage):
    g = new_grid()
    for i in range(-4, 5):
        reach = 65 - abs(i)*10 + (i%2)*12 - stage*13
        x, y = 64+i*13, 74-reach
        base = 64+i*(4+stage*5)
        for w, tone in [(10, 1), (7, 2), (4, 3), (2, 4)]:
            paint_poly(g, [(base-w, 74), (x, y+tone*3), (base+w, 74)], ROSE+tone)
        jewel(g, x, y-2, 3+i%2)
    ribbon(g, 64, 73, 43+stage*14, 9, .02, pi, 4, GOLD)
    flash(g, 64, 68, 18-stage*7)
    return g


def trail(note):
    g = new_grid()
    for i, length in enumerate([29, 44, 60, 38, 48]):
        dy = (i-2)*3
        for w, tone in [(2, 1 + i % 2), (1, 3 + i % 2)]:
            points = [(64-length, 48+dy*1.6), (62, 48+dy-w), (65, 48+dy+w)]
            if note:
                points = [(64+y-48+(x-64)*.17, 48+(x-64)*.69) for x, y in points]
            paint_poly(g, points, (MINT if note else GOLD)+tone)
    jewel(g, 52 if note else 24, 23 if note else 37, 4)
    return g


def charge(stage):
    g = new_grid()
    radius = 23-stage*9
    for i in range(4):
        a = (i+stage*.5)*pi/2
        ribbon(g, 64, 48, radius, radius, a-1.3, a, 2.5, VIOLET)
        jewel(g, 64+radius*cos(a), 48+radius*sin(a), 4+stage)
    flash(g, 64, 48, 7+stage*5)
    return g


def enrage(stage):
    g = new_grid()
    for sign in (-1, 1):
        for i in range(4):
            x = 64+sign*(26+9*i)
            y = 7+(i*17+stage*19)%37
            for w, tone in [(6, 1), (4, 2), (2, 3), (1, 4)]:
                paint_poly(g, [(x-sign*14, 84), (x-w, y+17), (x+sign*5, y), (x+w, y+19)], ROSE+tone)
            jewel(g, x, y-4, 4)
    for i in range(3):
        ribbon(g, 64, 69-i*9-stage*5, 58-i*4, 17, pi-i*.47, .2+i*.16, 4-i, GOLD)
    return g


def main():
    splash, star, hit = new_grid(), new_grid(), new_grid()
    for i in range(7):
        a = (i+.5)*pi/7
        jewel(splash, 64+cos(a)*12, 50-sin(a)*(7+i%2*4), 3, MINT)
    flash(splash, 64, 48, 6, MINT)
    flash(star, 64, 48, 8)
    for i in range(9):
        a = (i+.5)*tau/9
        reach = 22+i%3*8
        paint_poly(hit, [(64+sin(a)*8, 48-cos(a)*8), (64+cos(a)*reach, 48+sin(a)*reach),
                         (64-sin(a)*8, 48+cos(a)*8)], ROSE+1+i%3)
    flash(hit, 64, 48, 28, GOLD)
    for i in range(11):
        a = i*tau/11
        jewel(hit, 64+cos(a)*(33+i%3*6), 48+sin(a)*30, 3+i%3)
    grids = [
        swing(0, True), swing(1, True), swing(2, True), swing(0, False),
        swing(1, False), slam(0), slam(1), trail(False),
        trail(True), splash, charge(0), charge(1),
        enrage(0), enrage(1), star, hit,
    ]
    cells = [render_grid_ink(grid, PALETTE, INK) for grid in grids]
    assemble_sheet(cells, Path(__file__).with_name("executive_vfx.png"))


if __name__ == "__main__":
    main()
