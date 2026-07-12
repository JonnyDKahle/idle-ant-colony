"""Generate pixel-art illustrations: summary art, game-over art, app icon,
and launch artwork. Icons/launch are drawn small and upscaled with
nearest-neighbour so they stay crisp pixel art at any size.
"""
from __future__ import annotations

import os
from PIL import Image, ImageDraw

from palette import (
    SKY_TOP, SKY_BOTTOM, STAR, MOON, DIRT_BASE, DIRT_DARK, CAVE_AIR_TOP,
    QUEEN_BODY, QUEEN_BODY_DARK, QUEEN_HEAD, QUEEN_CROWN, ANT_BODY,
    ANT_HEAD, ANT_LEG, TERMITE_BODY, TERMITE_HEAD, MUSH_CAP, MUSH_STEM,
    MUSH_GLOW, EGG, ACCENT, DANGER, PARCHMENT, UI_DARK,
)

IMAGES_DIR = os.path.join(os.path.dirname(__file__), "..", "..",
                          "assets", "images")
MISC = os.path.join(IMAGES_DIR, "illustrations")
ICON_DIR = os.path.join(os.path.dirname(__file__), "..", "..",
                        "ios", "Runner", "Assets.xcassets", "AppIcon.appiconset")
LAUNCH_DIR = os.path.join(os.path.dirname(__file__), "..", "..",
                          "ios", "Runner", "Assets.xcassets",
                          "LaunchImage.imageset")


def _ant(d, cx, cy, body, head, leg, scale=1):
    d.ellipse([cx - 6, cy - 3, cx - 1, cy + 3], fill=body)
    d.ellipse([cx - 2, cy - 2, cx + 2, cy + 2], fill=body)
    d.ellipse([cx + 2, cy - 2, cx + 5, cy + 2], fill=head)
    for x in (cx - 3, cx, cx + 3):
        d.line([(x, cy + 2), (x, cy + 5)], fill=leg)


def gen_summary():
    os.makedirs(MISC, exist_ok=True)
    W, H = 200, 120
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for y in range(H):
        t = y / H
        col = tuple(int(CAVE_AIR_TOP[i] + (DIRT_DARK[i] - CAVE_AIR_TOP[i]) * t)
                    for i in range(3))
        d.line([(0, y), (W, y)], fill=col)
    # mushrooms
    for mx in (30, 60, 150, 175):
        d.line([(mx, 96), (mx, 88)], fill=MUSH_STEM)
        d.ellipse([mx - 5, 82, mx + 5, 90], fill=MUSH_CAP)
        d.point((mx - 1, 85), fill=MUSH_GLOW)
    # queen centre
    d.ellipse([92, 60, 118, 78], fill=QUEEN_BODY, outline=QUEEN_BODY_DARK)
    d.ellipse([112, 62, 124, 74], fill=QUEEN_HEAD)
    d.line([(114, 60), (122, 60)], fill=QUEEN_CROWN)
    # busy workers
    for (x, y) in [(40, 100), (70, 104), (130, 100), (160, 102), (55, 70),
                   (150, 68), (100, 106)]:
        _ant(d, x, y, ANT_BODY, ANT_HEAD, ANT_LEG)
    # eggs near nursery
    for ex in (80, 86, 92):
        d.ellipse([ex, 92, ex + 3, 97], fill=EGG)
    img.save(os.path.join(MISC, "summary.png"))
    print("  illustrations/summary.png")


def gen_game_over():
    W, H = 200, 120
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for y in range(H):
        t = y / H
        col = tuple(int((20, 10, 10)[i] + (DIRT_DARK[i] - (20, 10, 10)[i]) * t)
                    for i in range(3))
        d.line([(0, y), (W, y)], fill=col)
    # fallen queen (on her side)
    d.ellipse([84, 78, 116, 92], fill=QUEEN_BODY_DARK)
    d.ellipse([108, 80, 120, 90], fill=QUEEN_HEAD)
    d.line([(110, 78), (118, 76)], fill=QUEEN_CROWN)
    # X eye
    d.line([(112, 83), (116, 87)], fill=(0, 0, 0))
    d.line([(116, 83), (112, 87)], fill=(0, 0, 0))
    # victorious termites around
    for (x, y) in [(50, 100), (70, 96), (140, 100), (160, 96), (40, 80)]:
        _ant(d, x, y, TERMITE_BODY, TERMITE_HEAD, (96, 78, 54))
    # dust
    for dx in range(0, W, 9):
        d.point((dx, 110 + (dx // 9 % 3)), fill=DIRT_BASE)
    img.save(os.path.join(MISC, "game_over.png"))
    print("  illustrations/game_over.png")


def _icon_base(size=64):
    img = Image.new("RGBA", (size, size), (0, 0, 0, 255))
    d = ImageDraw.Draw(img)
    for y in range(size):
        t = y / size
        col = tuple(int(SKY_TOP[i] + (DIRT_BASE[i] - SKY_TOP[i]) * t)
                    for i in range(3))
        d.line([(0, y), (size, y)], fill=col)
    cx, cy = size // 2, size // 2
    # big stylised queen ant
    d.ellipse([cx - 20, cy - 8, cx - 2, cy + 8], fill=QUEEN_BODY,
              outline=QUEEN_BODY_DARK)
    d.ellipse([cx - 6, cy - 6, cx + 6, cy + 6], fill=QUEEN_BODY)
    d.ellipse([cx + 4, cy - 7, cx + 16, cy + 5], fill=QUEEN_HEAD)
    d.point((cx + 11, cy - 2), fill=(0, 0, 0))
    d.line([(cx + 6, cy - 8), (cx + 14, cy - 8)], fill=QUEEN_CROWN)
    d.point((cx + 8, cy - 11), fill=QUEEN_CROWN)
    d.point((cx + 12, cy - 11), fill=QUEEN_CROWN)
    for x in (cx - 12, cx - 4, cx + 4):
        d.line([(x, cy + 6), (x - 3, cy + 14)], fill=ANT_LEG)
        d.line([(x, cy + 6), (x + 3, cy + 14)], fill=ANT_LEG)
    d.line([(cx + 15, cy - 6), (cx + 22, cy - 12)], fill=QUEEN_HEAD)
    return img


def gen_icon():
    import re
    base = _icon_base(64)
    os.makedirs(ICON_DIR, exist_ok=True)
    # Fill EVERY size the iOS AppIcon set references, parsed from the existing
    # filenames (e.g. Icon-App-20x20@3x.png -> 60px). Nearest upscale keeps
    # the pixel art crisp at all sizes.
    pat = re.compile(r"Icon-App-([\d.]+)x[\d.]+@(\d)x\.png")
    count = 0
    for name in os.listdir(ICON_DIR):
        m = pat.match(name)
        if not m:
            continue
        px = int(round(float(m.group(1)) * int(m.group(2))))
        img = base.resize((px, px), Image.NEAREST).convert("RGB")
        img.save(os.path.join(ICON_DIR, name))
        count += 1
    print(f"  ios AppIcon: {count} sizes written")
    # also keep a copy in assets for in-app use
    base.resize((256, 256), Image.NEAREST).save(
        os.path.join(IMAGES_DIR, "illustrations", "icon.png"))


def gen_launch():
    W, H = 160, 320
    img = Image.new("RGBA", (W, H), (0, 0, 0, 255))
    d = ImageDraw.Draw(img)
    for y in range(H):
        t = y / H
        col = tuple(int(SKY_TOP[i] + (UI_DARK[i] - SKY_TOP[i]) * t)
                    for i in range(3))
        d.line([(0, y), (W, y)], fill=col)
    for i in range(30):
        d.point(((i * 37) % W, (i * 19) % (H // 2)), fill=STAR)
    icon = _icon_base(64)
    img.paste(icon, (W // 2 - 32, H // 2 - 48), icon)
    big = img.resize((W * 3, H * 3), Image.NEAREST).convert("RGB")
    big.save(os.path.join(MISC, "launch.png"))
    print("  illustrations/launch.png")

    # iOS LaunchImage set: a crisp centred ant on transparent, sized so the
    # storyboard (which centres it on our dark background) looks right.
    if os.path.isdir(LAUNCH_DIR):
        base = _icon_base(64)
        for name, px in [("LaunchImage.png", 96),
                         ("LaunchImage@2x.png", 192),
                         ("LaunchImage@3x.png", 288)]:
            base.resize((px, px), Image.NEAREST).save(
                os.path.join(LAUNCH_DIR, name))
        print("  ios LaunchImage set written")


def main():
    print("Generating illustrations / icon / launch...")
    gen_summary()
    gen_game_over()
    gen_icon()
    gen_launch()
    print("Illustrations done.")


if __name__ == "__main__":
    main()
