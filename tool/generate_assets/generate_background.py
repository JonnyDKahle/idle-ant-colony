"""Generate the cave scene: finished background, dirt overlay, and the
authoritative cave layout JSON (ordered excavation cells + decorations +
ambient waypoint graph).

This is the SINGLE SOURCE OF TRUTH for cave geometry. The Flutter app loads
``assets/data/cave_layout.json`` so the simulation's excavation cells line up
exactly with the painted background.

Coordinate system (scene / logical pixels): 200 wide x 432 tall (~9:19.5).
Underground grid: cell size 12px, origin y = SURFACE_Y.
"""
from __future__ import annotations

import json
import math
import os

from PIL import Image, ImageDraw

from palette import (
    SKY_TOP, SKY_BOTTOM, STAR, STAR_DIM, MOON, GRASS_DARK, GRASS_LIGHT,
    SURFACE_SOIL, DIRT_BASE, DIRT_DARK, DIRT_LIGHT, DIRT_SPECK_LIGHT,
    DIRT_SPECK_DARK, PEBBLE, PEBBLE_DARK, CAVE_AIR_TOP, CAVE_AIR_BOTTOM,
    CHAMBER_FLOOR, ROOT, ROOT_DARK, MUSH_CAP, MUSH_CAP_DARK, MUSH_STEM,
    MUSH_GLOW, ROCK, ROCK_DARK, ROCK_LIGHT, PILE_FOOD, PILE_FOOD_DARK,
    EGG, EGG_SHADOW, TRANSPARENT,
)

SCENE_W = 200
SCENE_H = 432
SURFACE_Y = 72
CELL = 12
COLS = SCENE_W // CELL + 1       # 0..16
UROWS = (SCENE_H - SURFACE_Y) // CELL + 1

IMAGES_DIR = os.path.join(os.path.dirname(__file__), "..", "..",
                          "assets", "images", "backgrounds")
DATA_DIR = os.path.join(os.path.dirname(__file__), "..", "..",
                        "assets", "data")


def cell_rect(col: int, row: int):
    return (col * CELL, SURFACE_Y + row * CELL, CELL, CELL)


# --------------------------------------------------------------------------
# Layout builder — appends UNIQUE cells in reveal order.
# --------------------------------------------------------------------------
class Layout:
    def __init__(self):
        self.cells: list[tuple[int, int]] = []
        self._seen: set[tuple[int, int]] = set()

    def room(self, c0, c1, r0, r1):
        for r in range(r0, r1 + 1):
            for c in range(c0, c1 + 1):
                self._add(c, r)

    def htunnel(self, c0, c1, row):
        step = 1 if c1 >= c0 else -1
        for c in range(c0, c1 + step, step):
            self._add(c, row)

    def vtunnel(self, col, r0, r1):
        step = 1 if r1 >= r0 else -1
        for r in range(r0, r1 + step, step):
            self._add(col, r)

    def _add(self, c, r):
        if 0 <= c < COLS and 0 <= r < UROWS and (c, r) not in self._seen:
            self._seen.add((c, r))
            self.cells.append((c, r))


def build_layout() -> Layout:
    lay = Layout()
    # A. Queen chamber (tiny start, mid-screen)
    lay.room(6, 9, 6, 8)
    # B. Entrance shaft up to the surface hole
    lay.vtunnel(8, 5, 0)
    # C. Left branch tunnel + food chamber
    lay.htunnel(6, 2, 7)
    lay.room(1, 3, 8, 10)
    # D. Right branch tunnel + mushroom chamber
    lay.htunnel(9, 13, 7)
    lay.room(13, 15, 8, 10)
    # E. Nursery just below the queen
    lay.room(5, 7, 9, 10)
    # F. Central shaft down to the great chamber
    lay.vtunnel(8, 9, 12)
    # G. Great central colony chamber
    lay.room(5, 11, 12, 15)
    # H. Root chamber (lower left)
    lay.htunnel(5, 2, 14)
    lay.room(1, 3, 13, 15)
    # I. Stone chamber (lower right)
    lay.htunnel(11, 14, 14)
    lay.room(13, 15, 13, 15)
    # J. Deep shaft + deep lower chamber
    lay.vtunnel(8, 15, 18)
    lay.room(4, 12, 18, 21)
    # K. A couple of deep offshoot pockets
    lay.htunnel(4, 1, 20)
    lay.htunnel(12, 15, 20)
    return lay


DECOR = [
    # type, col, row (anchored to a chamber cell; painted in background)
    ("food", 2, 9), ("food", 3, 10),
    ("mushroom", 14, 9), ("mushroom", 13, 10), ("mushroom", 15, 10),
    ("egg", 6, 10), ("egg", 6, 9),
    ("root", 2, 14), ("root", 1, 13), ("root", 3, 15),
    ("rock", 14, 14), ("rock", 13, 15), ("rock", 15, 13),
    ("food", 7, 14), ("mushroom", 9, 15), ("rock", 6, 15),
    ("root", 5, 19), ("mushroom", 10, 19), ("rock", 7, 20),
    ("food", 11, 20), ("root", 8, 21),
]

# Ambient waypoint graph (chamber centres + junctions), in scene pixels.
def _c(col, row):
    x, y, w, h = cell_rect(col, row)
    return [x + w // 2, y + h // 2]


WAYPOINTS = {
    "queen": _c(7, 7),
    "shaft_top": _c(8, 1),
    "junction": _c(8, 7),
    "food": _c(2, 9),
    "mushroom": _c(14, 9),
    "nursery": _c(6, 9),
    "mid": _c(8, 11),
    "great": _c(8, 13),
    "root": _c(2, 14),
    "stone": _c(14, 14),
    "deep": _c(8, 19),
}
EDGES = [
    ["queen", "junction"], ["junction", "shaft_top"], ["junction", "food"],
    ["junction", "mushroom"], ["queen", "nursery"], ["nursery", "mid"],
    ["junction", "mid"], ["mid", "great"], ["great", "root"],
    ["great", "stone"], ["great", "deep"],
]


# --------------------------------------------------------------------------
# Painting
# --------------------------------------------------------------------------
def _hash(x, y):
    return (x * 73856093 ^ y * 19349663) & 0xFFFF


def paint_background(lay: Layout) -> Image.Image:
    img = Image.new("RGBA", (SCENE_W, SCENE_H), (0, 0, 0, 255))
    d = ImageDraw.Draw(img)

    # Sky gradient
    for y in range(SURFACE_Y):
        t = y / SURFACE_Y
        col = tuple(int(SKY_TOP[i] + (SKY_BOTTOM[i] - SKY_TOP[i]) * t)
                    for i in range(3))
        d.line([(0, y), (SCENE_W, y)], fill=col)
    # Stars + moon
    for i in range(40):
        sx = (i * 53) % SCENE_W
        sy = (i * 29) % (SURFACE_Y - 14)
        d.point((sx, sy), fill=STAR if i % 3 else STAR_DIM)
    d.ellipse([150, 12, 170, 32], fill=MOON)
    d.ellipse([155, 10, 172, 27], fill=SKY_TOP)  # crescent bite

    # Grass surface strip
    for x in range(SCENE_W):
        gh = 2 + (_hash(x, 1) % 3)
        d.line([(x, SURFACE_Y - gh), (x, SURFACE_Y)],
               fill=GRASS_DARK if x % 2 else GRASS_LIGHT)
    d.rectangle([0, SURFACE_Y, SCENE_W, SURFACE_Y + 2], fill=SURFACE_SOIL)
    # entrance hole rim on the surface
    d.ellipse([88, SURFACE_Y - 4, 112, SURFACE_Y + 4], fill=(12, 9, 7))

    # Underground base earth (what shows if unexpectedly exposed)
    for y in range(SURFACE_Y, SCENE_H):
        for x in range(0, SCENE_W, 1):
            h = _hash(x, y)
            col = DIRT_BASE
            if h % 7 == 0:
                col = DIRT_DARK
            elif h % 11 == 0:
                col = DIRT_LIGHT
            d.point((x, y), fill=col)

    # Carve cave air pockets for every excavation cell
    cave_cells = set(lay.cells)
    for (col, row) in lay.cells:
        x, y, w, h = cell_rect(col, row)
        t = row / UROWS
        air = tuple(int(CAVE_AIR_TOP[i] + (CAVE_AIR_BOTTOM[i] - CAVE_AIR_TOP[i]) * t)
                    for i in range(3))
        d.rectangle([x, y, x + w, y + h], fill=air)
    # Chamber floors + soft wall shading around cave edges
    for (col, row) in lay.cells:
        x, y, w, h = cell_rect(col, row)
        if (col, row + 1) not in cave_cells:  # floor
            d.line([(x, y + h - 1), (x + w, y + h - 1)], fill=CHAMBER_FLOOR)
        if (col, row - 1) not in cave_cells:  # ceiling shade
            d.line([(x, y), (x + w, y)], fill=CAVE_AIR_BOTTOM)

    _paint_decor(d)
    return img


def _paint_decor(d: ImageDraw.ImageDraw):
    for kind, col, row in DECOR:
        x, y, w, h = cell_rect(col, row)
        cx, cy = x + w // 2, y + h - 2
        if kind == "mushroom":
            d.line([(cx, cy), (cx, cy - 4)], fill=MUSH_STEM)
            d.ellipse([cx - 3, cy - 7, cx + 3, cy - 3], fill=MUSH_CAP)
            d.arc([cx - 3, cy - 7, cx + 3, cy - 3], 180, 360,
                  fill=MUSH_CAP_DARK)
            d.point((cx - 1, cy - 5), fill=MUSH_GLOW)
            d.point((cx + 1, cy - 6), fill=MUSH_GLOW)
        elif kind == "root":
            d.line([(x, y), (cx, cy)], fill=ROOT)
            d.line([(cx, y + 1), (cx - 2, cy)], fill=ROOT_DARK)
            d.line([(x + w, y), (cx + 1, cy - 2)], fill=ROOT)
        elif kind == "rock":
            d.polygon([(cx - 4, cy), (cx - 2, cy - 4), (cx + 3, cy - 3),
                       (cx + 4, cy)], fill=ROCK)
            d.line([(cx - 2, cy - 4), (cx + 3, cy - 3)], fill=ROCK_LIGHT)
            d.point((cx, cy - 1), fill=ROCK_DARK)
        elif kind == "food":
            for i in range(5):
                px = cx - 3 + (i * 3) % 6
                py = cy - (i % 3)
                d.rectangle([px, py, px + 1, py + 1],
                            fill=PILE_FOOD if i % 2 else PILE_FOOD_DARK)
        elif kind == "egg":
            d.ellipse([cx - 2, cy - 3, cx + 1, cy + 1], fill=EGG,
                      outline=EGG_SHADOW)


def paint_dirt() -> Image.Image:
    """Opaque dirt overlay for the underground region."""
    h = SCENE_H - SURFACE_Y
    img = Image.new("RGBA", (SCENE_W, h), (0, 0, 0, 255))
    d = ImageDraw.Draw(img)
    for y in range(h):
        for x in range(SCENE_W):
            hh = _hash(x, y + 7)
            col = DIRT_BASE
            if hh % 5 == 0:
                col = DIRT_DARK
            elif hh % 9 == 0:
                col = DIRT_LIGHT
            elif hh % 97 == 0:
                col = DIRT_SPECK_LIGHT
            elif hh % 53 == 0:
                col = DIRT_SPECK_DARK
            d.point((x, y), fill=col)
    # scattered pebbles
    for i in range(60):
        px = (i * 37) % (SCENE_W - 3)
        py = (i * 71) % (h - 3)
        d.ellipse([px, py, px + 2, py + 1],
                  fill=PEBBLE if i % 2 else PEBBLE_DARK)
    return img


def write_layout_json(lay: Layout):
    cells = [{"x": c * CELL, "y": SURFACE_Y + r * CELL, "w": CELL, "h": CELL,
              "col": c, "row": r} for (c, r) in lay.cells]
    ex, ey, ew, eh = cell_rect(8, 0)
    data = {
        "sceneW": SCENE_W,
        "sceneH": SCENE_H,
        "surfaceY": SURFACE_Y,
        "cellSize": CELL,
        "cellCount": len(cells),
        "queenAnchor": _c(7, 7),
        "entranceHole": [ex + ew // 2, SURFACE_Y],
        "entranceInside": _c(8, 1),
        "cells": cells,
        "decorations": [{"type": k, "x": cell_rect(c, r)[0] + CELL // 2,
                         "y": cell_rect(c, r)[1] + CELL // 2}
                        for (k, c, r) in DECOR],
        "waypoints": WAYPOINTS,
        "edges": EDGES,
    }
    os.makedirs(DATA_DIR, exist_ok=True)
    path = os.path.join(DATA_DIR, "cave_layout.json")
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1)
    print(f"  data/cave_layout.json  ({len(cells)} excavation cells)")


def main():
    os.makedirs(IMAGES_DIR, exist_ok=True)
    lay = build_layout()
    print(f"Generating background... ({len(lay.cells)} cave cells)")
    bg = paint_background(lay)
    bg.save(os.path.join(IMAGES_DIR, "background.png"))
    print(f"  backgrounds/background.png  {bg.size[0]}x{bg.size[1]}")
    dirt = paint_dirt()
    dirt.save(os.path.join(IMAGES_DIR, "dirt.png"))
    print(f"  backgrounds/dirt.png  {dirt.size[0]}x{dirt.size[1]}")
    write_layout_json(lay)


if __name__ == "__main__":
    main()
