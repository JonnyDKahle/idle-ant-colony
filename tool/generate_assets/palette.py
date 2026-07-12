"""Shared pixel-art palette for the Idle Ant Colony asset generator.

Colours are chosen for a dark, atmospheric, underground look. Every asset
script imports from here so the whole set stays cohesive.

All values are (R, G, B) or (R, G, B, A) tuples.
"""

# --- Surface / sky --------------------------------------------------------
SKY_TOP = (8, 11, 22)
SKY_BOTTOM = (16, 20, 38)
STAR = (58, 70, 120)
STAR_DIM = (34, 42, 74)
MOON = (150, 160, 190)
GRASS_DARK = (30, 46, 30)
GRASS_LIGHT = (48, 70, 44)
SURFACE_SOIL = (42, 33, 24)

# --- Dirt (unexcavated foreground) ---------------------------------------
DIRT_BASE = (58, 42, 28)
DIRT_DARK = (44, 32, 21)
DIRT_LIGHT = (74, 54, 38)
DIRT_SPECK_LIGHT = (90, 70, 48)
DIRT_SPECK_DARK = (34, 24, 15)
PEBBLE = (74, 74, 84)
PEBBLE_DARK = (48, 48, 56)

# --- Excavated air / cave background -------------------------------------
CAVE_AIR_TOP = (26, 20, 16)
CAVE_AIR_BOTTOM = (16, 12, 9)
CHAMBER_FLOOR = (36, 26, 18)
CHAMBER_WALL = (30, 22, 15)

# --- Decorations ----------------------------------------------------------
ROOT = (74, 58, 38)
ROOT_DARK = (54, 42, 27)
MUSH_CAP = (125, 107, 158)
MUSH_CAP_DARK = (92, 78, 120)
MUSH_STEM = (217, 203, 176)
MUSH_GLOW = (74, 96, 150)
ROCK = (74, 74, 84)
ROCK_DARK = (51, 51, 58)
ROCK_LIGHT = (98, 98, 110)
PILE_FOOD = (150, 138, 74)
PILE_FOOD_DARK = (110, 100, 52)

# --- Queen ----------------------------------------------------------------
QUEEN_BODY = (122, 47, 47)
QUEEN_BODY_DARK = (86, 32, 32)
QUEEN_BODY_LIGHT = (162, 68, 68)
QUEEN_HEAD = (74, 30, 24)
QUEEN_LEG = (58, 22, 22)
QUEEN_WING = (180, 150, 140, 90)
QUEEN_CROWN = (214, 180, 90)

# --- Worker ant -----------------------------------------------------------
ANT_BODY = (107, 63, 36)
ANT_BODY_DARK = (74, 44, 24)
ANT_BODY_LIGHT = (140, 88, 52)
ANT_HEAD = (58, 36, 20)
ANT_LEG = (44, 28, 16)
ANT_CARRY = (110, 84, 52)  # tiny dirt speck carried

# --- Termite --------------------------------------------------------------
TERMITE_BODY = (201, 183, 154)
TERMITE_BODY_DARK = (160, 144, 118)
TERMITE_HEAD = (106, 80, 48)
TERMITE_JAW = (70, 52, 30)
TERMITE_LEG = (96, 78, 54)

# --- Eggs -----------------------------------------------------------------
EGG = (230, 221, 196)
EGG_LIGHT = (242, 234, 210)
EGG_SHADOW = (196, 186, 160)

# --- Effects --------------------------------------------------------------
DUST = (106, 82, 54)
DUST_LIGHT = (140, 112, 78)
FLASH = (242, 228, 176)
FLASH_HOT = (255, 255, 255)
IMPACT = (214, 120, 70)

# --- UI / text ------------------------------------------------------------
PARCHMENT = (217, 203, 176)
PARCHMENT_DIM = (150, 140, 120)
UI_DARK = (18, 14, 11)
UI_PANEL = (32, 25, 19)
ACCENT = (214, 180, 90)
DANGER = (176, 68, 52)

TRANSPARENT = (0, 0, 0, 0)
