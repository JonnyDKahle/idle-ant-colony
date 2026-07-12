"""Generate original pixel-art sprite sheets for the Idle Ant Colony app.

Every animation is exported as a single horizontal strip PNG at its BASE
pixel resolution (1 image pixel == 1 art pixel). Flutter upscales at runtime
with nearest-neighbour filtering, keeping the pixels crisp.

Run via ``tool/generate_assets/build_all.py`` (or directly). Output goes to
``assets/images/sprites/``.

Side-view profile art: ants/termites face RIGHT by default; the app flips
horizontally for the left-facing walk cycle.
"""
from __future__ import annotations

import os
from PIL import Image, ImageDraw

from palette import (
    ANT_BODY, ANT_BODY_DARK, ANT_BODY_LIGHT, ANT_HEAD, ANT_LEG, ANT_CARRY,
    TERMITE_BODY, TERMITE_BODY_DARK, TERMITE_HEAD, TERMITE_JAW, TERMITE_LEG,
    QUEEN_BODY, QUEEN_BODY_DARK, QUEEN_BODY_LIGHT, QUEEN_HEAD, QUEEN_LEG,
    QUEEN_WING, QUEEN_CROWN,
    EGG, EGG_LIGHT, EGG_SHADOW,
    DUST, DUST_LIGHT, FLASH, FLASH_HOT, IMPACT,
    TRANSPARENT,
)

SPRITES_DIR = os.path.join(
    os.path.dirname(__file__), "..", "..", "assets", "images", "sprites"
)


def _new(w: int, h: int) -> Image.Image:
    return Image.new("RGBA", (w, h), TRANSPARENT)


def _strip(frames: list[Image.Image]) -> Image.Image:
    fw, fh = frames[0].size
    sheet = Image.new("RGBA", (fw * len(frames), fh), TRANSPARENT)
    for i, f in enumerate(frames):
        sheet.paste(f, (i * fw, 0))
    return sheet


def _save(sheet: Image.Image, name: str) -> None:
    os.makedirs(SPRITES_DIR, exist_ok=True)
    path = os.path.join(SPRITES_DIR, name)
    sheet.save(path)
    print(f"  sprites/{name}  {sheet.size[0]}x{sheet.size[1]}")


# --------------------------------------------------------------------------
# Worker ant (16x16) — side profile facing right
# --------------------------------------------------------------------------
def _draw_ant_body(d: ImageDraw.ImageDraw, cx: int, cy: int, body, dark,
                   light, head, tint_shift: int = 0):
    # gaster (rear, left) — big ellipse
    d.ellipse([cx - 6, cy - 3, cx - 1, cy + 3], fill=body, outline=dark)
    d.point((cx - 4, cy - 1), fill=light)
    # thorax (middle)
    d.ellipse([cx - 2, cy - 2, cx + 2, cy + 2], fill=body, outline=dark)
    # head (front, right)
    d.ellipse([cx + 2, cy - 2, cx + 5, cy + 2], fill=head, outline=dark)
    # eye
    d.point((cx + 4, cy - 1), fill=(0, 0, 0))
    # antennae
    d.point((cx + 5, cy - 3), fill=head)
    d.point((cx + 6, cy - 4), fill=head)


def _draw_legs(d: ImageDraw.ImageDraw, cx: int, cy: int, leg, phase: int):
    # three pairs of legs, animated by phase (0..3)
    swing = [(-1, 0, 1), (0, 1, 0), (1, 0, -1), (0, -1, 0)][phase % 4]
    xs = [cx - 3, cx, cx + 3]
    for i, x in enumerate(xs):
        dx = swing[i]
        d.line([(x, cy + 2), (x + dx, cy + 5)], fill=leg)


def gen_worker():
    W = H = 16
    cx, cy = 8, 9

    def frame(leg_phase, *, dig=False, fight=False, dead=0, carry=False):
        img = _new(W, H)
        d = ImageDraw.Draw(img)
        if dead:  # 1..3 collapse
            oy = dead
            d.ellipse([cx - 6, cy + oy - 1, cx + 4, cy + oy + 2],
                      fill=ANT_BODY_DARK)
            if dead < 3:
                d.point((cx + 4, cy + oy), fill=ANT_HEAD)
            return img
        _draw_legs(d, cx, cy, ANT_LEG, leg_phase)
        _draw_ant_body(d, cx, cy, ANT_BODY, ANT_BODY_DARK, ANT_BODY_LIGHT,
                       ANT_HEAD)
        if carry:
            d.rectangle([cx + 5, cy - 4, cx + 7, cy - 2], fill=ANT_CARRY)
        if dig:
            # dirt bits flying off the mandibles
            d.point((cx + 7, cy - 1), fill=ANT_CARRY)
            d.point((cx + 8, cy + 1 + (leg_phase % 2)), fill=DUST_LIGHT)
        if fight:
            # rear up: head raised, mandibles open
            d.point((cx + 6, cy - 3), fill=ANT_HEAD)
            d.point((cx + 6, cy + 1), fill=ANT_HEAD)
        return img

    _save(_strip([frame(0), frame(2)]), "worker_idle.png")
    _save(_strip([frame(0), frame(1), frame(2), frame(3)]), "worker_walk.png")
    _save(_strip([frame(0, carry=True), frame(1, carry=True),
                  frame(2, carry=True), frame(3, carry=True)]),
          "worker_carry.png")
    _save(_strip([frame(0, dig=True), frame(1, dig=True),
                  frame(2, dig=True), frame(1, dig=True)]), "worker_dig.png")
    _save(_strip([frame(0, fight=True), frame(2, fight=True),
                  frame(1, fight=True)]), "worker_fight.png")
    _save(_strip([frame(0), frame(0, dead=1), frame(0, dead=2),
                  frame(0, dead=3)]), "worker_death.png")


# --------------------------------------------------------------------------
# Termite (16x16) — paler, bulkier, ominous
# --------------------------------------------------------------------------
def gen_termite():
    W = H = 16
    cx, cy = 8, 9

    def frame(leg_phase, *, fight=False, dead=0):
        img = _new(W, H)
        d = ImageDraw.Draw(img)
        if dead:
            oy = dead
            d.ellipse([cx - 6, cy + oy - 1, cx + 4, cy + oy + 2],
                      fill=TERMITE_BODY_DARK)
            return img
        _draw_legs(d, cx, cy, TERMITE_LEG, leg_phase)
        # fat pale gaster
        d.ellipse([cx - 7, cy - 4, cx, cy + 4], fill=TERMITE_BODY,
                  outline=TERMITE_BODY_DARK)
        d.ellipse([cx - 5, cy - 2, cx - 2, cy + 1], fill=(220, 205, 180))
        # dark head with jaws
        d.ellipse([cx, cy - 3, cx + 5, cy + 2], fill=TERMITE_HEAD,
                  outline=TERMITE_JAW)
        d.point((cx + 3, cy - 1), fill=(0, 0, 0))
        jaw = 1 if fight else 0
        d.line([(cx + 5, cy - 2 - jaw), (cx + 7, cy - 3 - jaw)],
               fill=TERMITE_JAW)
        d.line([(cx + 5, cy + 1 + jaw), (cx + 7, cy + 2 + jaw)],
               fill=TERMITE_JAW)
        return img

    _save(_strip([frame(0), frame(1), frame(2), frame(3)]),
          "termite_walk.png")
    _save(_strip([frame(0, fight=True), frame(2, fight=True),
                  frame(1, fight=True)]), "termite_fight.png")
    _save(_strip([frame(0), frame(0, dead=1), frame(0, dead=2),
                  frame(0, dead=3)]), "termite_death.png")


# --------------------------------------------------------------------------
# Queen (32x32) — regal, large, crowned
# --------------------------------------------------------------------------
def gen_queen():
    W = H = 32
    cx, cy = 16, 18

    def frame(leg_phase, *, lay=0, dead=0):
        img = _new(W, H)
        d = ImageDraw.Draw(img)
        if dead:
            oy = dead * 2
            d.ellipse([cx - 12, cy + oy - 2, cx + 8, cy + oy + 4],
                      fill=QUEEN_BODY_DARK)
            if dead < 3:
                d.ellipse([cx + 4, cy + oy - 2, cx + 9, cy + oy + 2],
                          fill=QUEEN_HEAD)
            return img
        # translucent wings
        d.polygon([(cx - 2, cy - 4), (cx + 8, cy - 12), (cx + 2, cy - 3)],
                  fill=QUEEN_WING)
        d.polygon([(cx - 4, cy - 4), (cx + 2, cy - 14), (cx, cy - 3)],
                  fill=QUEEN_WING)
        # legs
        for x in (cx - 6, cx - 1, cx + 4):
            dx = -1 if leg_phase % 2 else 1
            d.line([(x, cy + 4), (x + dx, cy + 9)], fill=QUEEN_LEG)
        # huge gaster
        d.ellipse([cx - 13, cy - 5, cx + 1, cy + 6], fill=QUEEN_BODY,
                  outline=QUEEN_BODY_DARK)
        d.ellipse([cx - 10, cy - 3, cx - 3, cy + 2], fill=QUEEN_BODY_LIGHT)
        # thorax
        d.ellipse([cx, cy - 4, cx + 6, cy + 3], fill=QUEEN_BODY,
                  outline=QUEEN_BODY_DARK)
        # head + crown
        d.ellipse([cx + 5, cy - 4, cx + 11, cy + 3], fill=QUEEN_HEAD,
                  outline=QUEEN_BODY_DARK)
        d.point((cx + 9, cy - 1), fill=(0, 0, 0))
        d.line([(cx + 6, cy - 5), (cx + 10, cy - 5)], fill=QUEEN_CROWN)
        d.point((cx + 7, cy - 6), fill=QUEEN_CROWN)
        d.point((cx + 9, cy - 6), fill=QUEEN_CROWN)
        # antennae
        d.line([(cx + 11, cy - 3), (cx + 14, cy - 6)], fill=QUEEN_HEAD)
        if lay:  # abdomen contracts + egg emerges beneath rear
            d.ellipse([cx - 13, cy + 4, cx - 9, cy + 4 + lay], fill=EGG)
        return img

    _save(_strip([frame(0), frame(1)]), "queen_idle.png")
    _save(_strip([frame(0, lay=1), frame(1, lay=2), frame(0, lay=3),
                  frame(1, lay=2)]), "queen_lay.png")
    _save(_strip([frame(0, dead=1), frame(0, dead=2), frame(0, dead=3)]),
          "queen_death.png")


# --------------------------------------------------------------------------
# Egg (10x10)
# --------------------------------------------------------------------------
def gen_egg():
    W = H = 10
    cx, cy = 5, 5

    def frame(sq=0, crack=0):
        img = _new(W, H)
        d = ImageDraw.Draw(img)
        d.ellipse([cx - 3, cy - 4 + sq, cx + 3, cy + 4], fill=EGG,
                  outline=EGG_SHADOW)
        d.point((cx - 1, cy - 2 + sq), fill=EGG_LIGHT)
        if crack:
            d.line([(cx - 1, cy - 1), (cx + 1, cy + 1)], fill=EGG_SHADOW)
            if crack > 1:
                d.line([(cx, cy - 2), (cx - 1, cy + 2)], fill=EGG_SHADOW)
        return img

    _save(_strip([frame(0), frame(1)]), "egg_idle.png")
    _save(_strip([frame(0, crack=1), frame(1, crack=2), frame(0, crack=2),
                  frame(1, crack=1)]), "egg_hatch.png")


# --------------------------------------------------------------------------
# Effects (12x12): dust puff + combat impact
# --------------------------------------------------------------------------
def gen_effects():
    W = H = 12
    cx, cy = 6, 6

    def dust(step):
        img = _new(W, H)
        d = ImageDraw.Draw(img)
        r = 1 + step
        col = DUST if step < 2 else DUST_LIGHT
        for a in range(0, 360, 60):
            import math
            x = int(cx + r * math.cos(math.radians(a)))
            y = int(cy + r * math.sin(math.radians(a)))
            d.point((x, y), fill=col)
        return img

    def impact(step):
        img = _new(W, H)
        d = ImageDraw.Draw(img)
        if step == 0:
            d.ellipse([cx - 2, cy - 2, cx + 2, cy + 2], fill=FLASH_HOT)
        elif step == 1:
            d.ellipse([cx - 3, cy - 3, cx + 3, cy + 3], outline=FLASH)
            d.line([(cx, cy - 4), (cx, cy + 4)], fill=IMPACT)
            d.line([(cx - 4, cy), (cx + 4, cy)], fill=IMPACT)
        else:
            for a in range(0, 360, 45):
                import math
                r = 3 + step
                x = int(cx + r * math.cos(math.radians(a)))
                y = int(cy + r * math.sin(math.radians(a)))
                d.point((x, y), fill=IMPACT if step == 2 else DUST)
        return img

    _save(_strip([dust(0), dust(1), dust(2), dust(3)]), "fx_dust.png")
    _save(_strip([impact(0), impact(1), impact(2), impact(3)]),
          "fx_impact.png")


def main():
    print("Generating sprite sheets...")
    gen_worker()
    gen_termite()
    gen_queen()
    gen_egg()
    gen_effects()
    print("Sprite sheets done.")


if __name__ == "__main__":
    main()
