#!/usr/bin/env python3
"""
High-Angle ~60-Degree Top-Down RPG Pixel Art World Generator (480x270)
Inspired directly by the user's top-down gas station reference layout
combined with the "XĂNG ĐẠI GIA" royal-blue & bright-orange brand identity.
Zero sky strip — 100% rich playable top-down gas station, parking plaza,
T-shaped station complex (Store + Pump Canopy + Wash/Repair Bay),
freestanding LED price totem pylon, zebra crosswalk, and lush forest border!
"""
import math
import random
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SPRITES = ROOT / "assets/sprites"

# Cohesive GBA/SNES top-down RPG palette (selective dark-navy/slate outlines, warm cream plaza, dark asphalt)
P = {
    "out": (34, 36, 52, 255),           # Selective dark slate-navy outline
    "out_soft": (58, 62, 82, 255),
    "asphalt_m": (84, 86, 98, 255),     # Main parking lot / road asphalt
    "asphalt_d": (68, 70, 82, 255),     # Road wear / shade
    "asphalt_h": (98, 100, 112, 255),   # Subtle light grit
    "paint_w": (236, 240, 246, 255),    # Crosswalk / road lines / arrows
    "paint_ws": (196, 202, 214, 255),
    "sidewalk_h": (228, 214, 188, 255), # Warm cream/tan sidewalk tiles
    "sidewalk_m": (212, 196, 168, 255),
    "sidewalk_d": (176, 160, 134, 255), # Tile seams & curb shade
    "curb_top": (234, 224, 206, 255),
    "curb_front": (146, 136, 122, 255),
    "dirt_m": (184, 140, 96, 255),      # Village trail entrance at top
    "dirt_d": (148, 108, 72, 255),
    "grass_d": (38, 92, 54, 255),       # Top lush forest tree line
    "grass_m": (58, 134, 66, 255),
    "grass_h": (98, 178, 78, 255),
    "grass_hi": (144, 208, 96, 255),
    "trunk": (122, 76, 52, 255),
    "trunk_d": (84, 50, 34, 255),
    "roof_w": (222, 222, 230, 255),     # Flat station concrete rooftop
    "roof_s": (198, 198, 210, 255),
    "roof_hi": (240, 240, 246, 255),
    "wall_m": (184, 190, 204, 255),     # Station facade walls
    "wall_d": (140, 146, 162, 255),
    "blue_d": (20, 56, 132, 255),       # XĂNG ĐẠI GIA Royal Blue
    "blue_m": (32, 88, 196, 255),
    "blue_h": (74, 138, 232, 255),
    "orange_d": (186, 74, 22, 255),     # XĂNG ĐẠI GIA Bright Orange
    "orange_m": (236, 114, 32, 255),
    "orange_h": (255, 166, 72, 255),
    "red_rim": (214, 58, 46, 255),      # Accent red for pump/sign detail
    "red_d": (154, 38, 34, 255),
    "glass_d": (68, 94, 122, 255),
    "glass_m": (118, 158, 192, 255),
    "glass_h": (182, 218, 240, 255),
    "yellow": (246, 204, 54, 255),
    "yellow_d": (198, 146, 26, 255),
    "led_bg": (30, 32, 42, 255),
    "led_green": (98, 226, 118, 255),
    "led_orange": (255, 158, 62, 255),
    "dump_g": (64, 126, 86, 255),       # Dumpster green
    "dump_d": (44, 88, 62, 255),
    "dump_lid": (72, 82, 98, 255),
    "wood_m": (178, 132, 86, 255),
    "wood_d": (128, 86, 52, 255),
    "amber_fuel": (234, 156, 36, 255),
    "amber_hi": (255, 212, 84, 255),
    "shadow": (28, 30, 44, 90),
    "clear": (0, 0, 0, 0),
}


def new_img(w: int, h: int, bg=P["clear"]) -> Image.Image:
    return Image.new("RGBA", (w, h), bg)


def save_sprite(im: Image.Image, rel: str) -> None:
    out = SPRITES / rel
    out.parent.mkdir(parents=True, exist_ok=True)
    im.save(out, "PNG")


def rect(im: Image.Image, x0: int, y0: int, x1: int, y1: int, col: tuple) -> None:
    ImageDraw.Draw(im).rectangle([x0, y0, x1, y1], fill=col)


def box(im: Image.Image, x0: int, y0: int, x1: int, y1: int, fill: tuple, outline=P["out"]) -> None:
    ImageDraw.Draw(im).rectangle([x0, y0, x1, y1], fill=fill, outline=outline)


def px(im: Image.Image, x: int, y: int, col: tuple) -> None:
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), col)


def line(im: Image.Image, x0: int, y0: int, x1: int, y1: int, col: tuple) -> None:
    ImageDraw.Draw(im).line([x0, y0, x1, y1], fill=col)


def ellipse(im: Image.Image, x0: int, y0: int, x1: int, y1: int, fill: tuple, outline=None) -> None:
    ImageDraw.Draw(im).ellipse([x0, y0, x1, y1], fill=fill, outline=outline)


# Tiny crisp 3x5 pixel letters for signs ("XĂNG ĐẠI GIA", "RỬA XE", "P")
MINI_FONT = {
    "A": [".#.", "#.#", "###", "#.#", "#.#"],
    "C": [".##", "#..", "#..", "#..", ".##"],
    "D": ["##.", "#.#", "#.#", "#.#", "##."],
    "E": ["###", "#..", "##.", "#..", "###"],
    "G": [".##", "#..", "#.#", "#.#", ".##"],
    "H": ["#.#", "#.#", "###", "#.#", "#.#"],
    "I": ["###", ".#.", ".#.", ".#.", "###"],
    "L": ["#..", "#..", "#..", "#..", "###"],
    "N": ["#.#", "###", "###", "#.#", "#.#"],
    "P": ["##.", "#.#", "##.", "#..", "#.."],
    "R": ["##.", "#.#", "##.", "#.#", "#.#"],
    "S": [".##", "#..", ".#.", "..#", "##."],
    "T": ["###", ".#.", ".#.", ".#.", ".#."],
    "U": ["#.#", "#.#", "#.#", "#.#", "###"],
    "V": ["#.#", "#.#", "#.#", ".#.", ".#."],
    "W": ["#.#", "#.#", "###", "###", "#.#"],
    "X": ["#.#", "#.#", ".#.", "#.#", "#.#"],
    " ": ["...", "...", "...", "...", "..."],
}


def draw_mini_text(im: Image.Image, x: int, y: int, text: str, col: tuple) -> None:
    cx = x
    for ch in text:
        base = ch
        accent = ""
        if ch == "Ă":
            base, accent = "A", "breve"
        elif ch == "Đ":
            base, accent = "D", "bar"
        elif ch == "Ạ":
            base, accent = "A", "dot"
        elif ch == "Ử":
            base, accent = "U", "horn"
        rows = MINI_FONT.get(base, MINI_FONT[" "])
        for ry, rstr in enumerate(rows):
            for rx, b in enumerate(rstr):
                if b == "#":
                    px(im, cx + rx, y + ry, col)
        if accent == "breve":
            px(im, cx, y - 2, col); px(im, cx + 1, y - 1, col); px(im, cx + 2, y - 2, col)
        elif accent == "bar":
            rect(im, cx - 1, y + 2, cx + 1, y + 2, col)
        elif accent == "dot":
            px(im, cx + 1, y + 6, col)
        elif accent == "horn":
            px(im, cx + 3, y, col); px(im, cx + 1, y - 2, col)
        cx += 4 if ch != " " else 3


def draw_droplet_badge(im: Image.Image, x0: int, y0: int, size: int = 16) -> None:
    x1, y1 = x0 + size - 1, y0 + size - 1
    box(im, x0, y0, x1, y1, P["blue_m"], P["out"])
    box(im, x0 + 2, y0 + 2, x1 - 2, y1 - 2, P["orange_m"], P["blue_d"])
    rect(im, x0 + 3, y0 + 3, x1 - 3, y0 + 4, P["orange_h"])
    cx, cy = (x0 + x1) // 2, (y0 + y1) // 2 + 1
    r = max(2, size // 4 - 1)
    for dy in range(-r - 2, r + 2):
        for dx in range(-r, r + 1):
            inside = (abs(dx) <= max(0, int((r + 2 + dy) * r / max(1, r + 1)))) if dy < 0 else (dx * dx + dy * dy <= r * r)
            if inside:
                px(im, cx + dx, cy + dy, P["glass_h"] if (dx <= 0 and dy <= 0) else P["blue_m"])
    px(im, cx, cy - r - 2, P["blue_d"])
    px(im, cx - 1, cy, P["roof_hi"])


def generate_topdown_ground() -> Image.Image:
    """
    Generates the complete 480x270 high-angle top-down ground base:
      - Top lush forest tree line + fence + wooden trail gate
      - Left marked parking lot (P stalls + bus bay + zebra crosswalk + shelter sidewalk)
      - Center-right tan paved plaza around the station complex
      - Wide dark-gray asphalt forecourt + bottom dashed road + directional arrows + manhole
    """
    random.seed(2026)
    im = new_img(480, 270, P["asphalt_m"])
    d = ImageDraw.Draw(im)

    # 1. Asphalt subtle texture patches across entire playable ground
    for _ in range(360):
        ax = random.randint(0, 476)
        ay = random.randint(44, 266)
        aw = random.randint(2, 8)
        ah = random.randint(2, 5)
        col = P["asphalt_d"] if random.random() < 0.55 else P["asphalt_h"]
        rect(im, ax, ay, ax + aw, ay + ah, col)

    # 2. Top grass strip & lush RPG forest canopy (y = 0..56)
    rect(im, 0, 0, 479, 54, P["grass_m"])
    for _ in range(120):
        px(im, random.randint(0, 479), random.randint(0, 52), P["grass_h"])

    # Village dirt trail entrance at top-left (x = 128..178, y = 0..64)
    rect(im, 128, 0, 178, 62, P["dirt_m"])
    line(im, 128, 0, 128, 62, P["dirt_d"])
    line(im, 178, 0, 178, 62, P["dirt_d"])
    for _ in range(35):
        px(im, random.randint(132, 174), random.randint(4, 58), P["dirt_d"])

    # Organic multi-cluster RPG forest canopies left & right of trail
    tree_xs = [12, 38, 66, 94, 114, 194, 224, 254, 284, 314, 344, 374, 404, 434, 464]
    for i_t, tx in enumerate(tree_xs):
        jitter_y = (i_t % 3) * 2
        box(im, tx - 5, 34 + jitter_y, tx + 5, 50, P["trunk"], P["out"])
        rect(im, tx + 1, 35 + jitter_y, tx + 4, 49, P["trunk_d"])
        # Organic clustered foliage bumps instead of uniform ovals
        puffs = [
            (tx - 10, 14 + jitter_y, 13), (tx + 10, 16 + jitter_y, 13),
            (tx, 6 + jitter_y, 15), (tx - 6, 24 + jitter_y, 12), (tx + 7, 24 + jitter_y, 12),
        ]
        for px_c, py_c, r in puffs:
            ellipse(im, px_c - r, py_c - r, px_c + r, py_c + r, P["grass_d"], P["out"])
        for px_c, py_c, r in puffs:
            ellipse(im, px_c - r + 2, py_c - r + 1, px_c + r - 2, py_c + r - 3, P["grass_m"])
        for px_c, py_c, r in [(tx - 8, 9 + jitter_y, 9), (tx + 4, 6 + jitter_y, 9), (tx - 2, 16 + jitter_y, 8)]:
            ellipse(im, px_c - r, py_c - r, px_c + r, py_c + r, P["grass_h"])
        for px_c, py_c, r in [(tx - 6, 6 + jitter_y, 5), (tx + 2, 4 + jitter_y, 4)]:
            ellipse(im, px_c - r, py_c - r, px_c + r, py_c + r, P["grass_hi"])

    # Iron park fence along bottom edge of forest (y = 50..58)
    for fx in range(0, 480, 10):
        if 126 <= fx <= 178:
            continue
        box(im, fx, 48, fx + 2, 57, P["out_soft"], P["out"])
    line(im, 0, 50, 126, 50, P["out"])
    line(im, 0, 54, 126, 54, P["out_soft"])
    line(im, 180, 50, 479, 50, P["out"])
    line(im, 180, 54, 479, 54, P["out_soft"])

    # Wooden Village Gate Arch over dirt trail ("XĂNG ĐẠI GIA" / "LÀNG VIỆT")
    box(im, 124, 14, 130, 58, P["wood_d"], P["out"])
    box(im, 176, 14, 182, 58, P["wood_d"], P["out"])
    box(im, 118, 12, 188, 30, P["wood_m"], P["out"])
    rect(im, 120, 14, 186, 17, P["sidewalk_h"])
    draw_mini_text(im, 126, 18, "XĂNG ĐẠI GIA", P["out"])

    # 3. Raised Cream-Tan Sidewalk Plazas (with 16x16 paving grid & 3D front curb!)
    def draw_sidewalk(x0: int, y0: int, x1: int, y1: int) -> None:
        # Drop shadow under curb
        rect(im, x0 + 2, y1 + 1, x1 + 2, y1 + 5, P["shadow"])
        # Main paved top
        box(im, x0, y0, x1, y1 - 4, P["sidewalk_m"], P["out"])
        rect(im, x0 + 1, y0 + 1, x1 - 1, y0 + 3, P["sidewalk_h"])
        # Paving tile grid lines
        for gx in range(x0 + 16, x1, 16):
            line(im, gx, y0 + 1, gx, y1 - 5, P["sidewalk_d"])
        for gy in range(y0 + 16, y1 - 4, 16):
            line(im, x0 + 1, gy, x1 - 1, gy, P["sidewalk_d"])
        # Crisp 3/4 vertical front curb lip
        box(im, x0, y1 - 4, x1, y1, P["curb_front"], P["out"])
        line(im, x0 + 1, y1 - 4, x1 - 1, y1 - 4, P["curb_top"])

    # Left bus-stop sidewalk
    draw_sidewalk(2, 58, 122, 114)
    # Center plaza connecting trail -> station -> fuel pylon!
    draw_sidewalk(182, 58, 250, 190)
    # Station foundation pad
    draw_sidewalk(248, 58, 454, 164)

    # 4. Zebra Crosswalk connecting left sidewalk & center plaza (x=126..178, y=82..110)
    for zx in range(128, 178, 8):
        rect(im, zx, 82, zx + 4, 108, P["paint_w"])
        rect(im, zx, 106, zx + 4, 108, P["paint_ws"])

    # 5. Left Marked Parking Lot Stalls ("P" painted on asphalt!)
    # Upper row (3 stalls: Bus bay + 2 car stalls)
    line(im, 4, 118, 118, 118, P["paint_w"])
    for px_line in [4, 42, 80, 118]:
        line(im, px_line, 118, px_line, 184, P["paint_w"])
    # Painted "P" boxes in stalls 2 & 3
    for pbx in [56, 94]:
        box(im, pbx, 144, pbx + 10, 156, P["paint_w"], P["asphalt_d"])
        draw_mini_text(im, pbx + 4, 148, "P", P["asphalt_d"])
    # Lower parking row (bottom left)
    for px_line in [4, 42, 80, 118]:
        line(im, px_line, 224, px_line, 268, P["paint_w"])
    line(im, 4, 224, 118, 224, P["paint_w"])

    # 6. Main Foreground Road Markings & Directional White Arrows
    # Dashed horizontal lane divider along bottom road (y = 246)
    line(im, 148, 246, 148, 268, P["paint_w"])
    for dx in range(148, 476, 14):
        rect(im, dx, 245, min(478, dx + 8), 247, P["paint_w"])

    # White painted directional arrows near Drive-Through Wash/Repair Bay (right side)
    # Left-pointing arrow at x=464, y=132
    rect(im, 464, 131, 472, 133, P["paint_w"])
    d.polygon([(460, 132), (465, 128), (465, 136)], fill=P["paint_w"])
    # Down-pointing exit arrow at x=414, y=178
    rect(im, 413, 172, 415, 179, P["paint_w"])
    d.polygon([(414, 183), (409, 178), (419, 178)], fill=P["paint_w"])

    # Manhole cover on asphalt (x=190, y=214)
    ellipse(im, 184, 210, 196, 220, P["out_soft"], P["out"])
    ellipse(im, 186, 212, 194, 218, P["asphalt_d"])
    line(im, 187, 215, 193, 215, P["out"])

    # Bus stop shelter & 2 parking ticket kiosks on top-left sidewalk
    box(im, 6, 54, 58, 92, P["glass_m"], P["out"])          # Shelter glass back
    box(im, 4, 50, 60, 72, P["wood_m"], P["out"])           # Flat shelter roof
    rect(im, 6, 52, 58, 56, P["sidewalk_h"])
    line(im, 6, 62, 58, 62, P["wood_d"])
    for kmx in [68, 94]:
        box(im, kmx, 58, kmx + 12, 82, P["blue_m"], P["out"])
        rect(im, kmx + 2, 60, kmx + 10, 66, P["paint_w"])
        draw_mini_text(im, kmx + 5, 61, "P", P["blue_d"])
        rect(im, kmx + 3, 69, kmx + 9, 75, P["glass_h"])

    # Green dumpsters + dark trash bags on center-top sidewalk (just like reference!)
    for dx in [186, 212]:
        box(im, dx, 62, dx + 22, 84, P["dump_g"], P["out"])
        box(im, dx - 1, 56, dx + 23, 66, P["dump_lid"], P["out"])
        rect(im, dx + 2, 68, dx + 20, 70, P["dump_d"])
        rect(im, dx + 2, 76, dx + 20, 82, P["dump_d"])
    for bx, by in [(204, 86), (222, 88)]:
        ellipse(im, bx - 5, by - 4, bx + 5, by + 4, P["out_soft"], P["out"])
        px(im, bx - 1, by - 2, P["wall_m"])

    # Blue "P" arrow street sign near plaza corner
    box(im, 186, 172, 198, 184, P["blue_m"], P["out"])
    draw_mini_text(im, 191, 176, "P", P["paint_w"])
    ellipse(im, 187, 186, 197, 196, P["blue_h"], P["out"])
    line(im, 190, 191, 194, 191, P["paint_w"])

    # Pump Island Raised Concrete Curb under the T-Canopy (x=286..404, y=156..190)
    box(im, 286, 162, 402, 190, P["sidewalk_m"], P["out"])
    box(im, 286, 186, 402, 191, P["curb_front"], P["out"])
    # Hazard stripe accent along pump island front edge
    for hx in range(288, 400, 8):
        rect(im, hx, 187, hx + 3, 189, P["yellow"])

    save_sprite(im, "buildings/bg_topdown_plaza_01.png")
    return im


def generate_topdown_station_buildings() -> None:
    # 1. Station Ground-Level Facade Wall (Store on left + Pump Bay back wall + Drive-Through Wash/Repair Bay on right)
    # Positioned at x=236, y=82 (width=216, height=96)
    for tier in range(1, 3):
        fac = new_img(216, 96)
        # Left wing: Convenience Store ("TẠP HÓA") glass storefront (x=4..76, y=12..62)
        box(fac, 4, 12, 76, 62, P["wall_m"], P["out"])
        rect(fac, 5, 54, 75, 61, P["wall_d"])
        # Glass shop windows + central door + welcome mat
        box(fac, 10, 20, 32, 50, P["glass_m"], P["out"])
        line(fac, 14, 24, 22, 32, P["glass_h"])
        box(fac, 36, 20, 52, 58, P["wall_d"], P["out"])
        box(fac, 39, 24, 49, 46, P["glass_d"], P["out"])
        box(fac, 56, 20, 72, 50, P["glass_m"], P["out"])
        # Welcome mat with droplet/bolt symbol
        box(fac, 38, 60, 50, 68, P["wood_d"], P["out"])
        rect(fac, 42, 62, 46, 66, P["orange_h"])

        # Center wing back wall behind pumps (x=66..160, y=50..88)
        box(fac, 66, 48, 162, 86, P["wall_d"], P["out"])
        # Red/orange pump bay header trims inside canopy
        for bx in (72, 100, 128):
            box(fac, bx, 56, bx + 22, 64, P["orange_m"], P["out"])
            rect(fac, bx + 2, 58, bx + 20, 60, P["orange_h"])

        # Right wing: Drive-Through Service Bay ("RỬA XE" / Car Wash & Tire Repair!) (x=152..212, y=12..66)
        box(fac, 152, 12, 212, 66, P["wall_m"], P["out"])
        box(fac, 158, 22, 206, 64, P["asphalt_d"], P["out"])
        # Dark interior + blue wash brushes if tier >= 2 (unlocked!)
        rect(fac, 160, 24, 204, 58, P["out"])
        if tier >= 2:
            # Glowing blue car-wash rollers inside bay!
            box(fac, 162, 28, 170, 54, P["blue_h"], P["blue_d"])
            box(fac, 194, 28, 202, 54, P["blue_h"], P["blue_d"])
            # Top-down car being washed inside!
            box(fac, 174, 30, 190, 54, P["glass_m"], P["out"])
            rect(fac, 176, 36, 188, 46, P["glass_h"])
        # Crisp signboard header "RỬA XE"
        box(fac, 158, 14, 206, 24, P["blue_m"], P["out"])
        draw_mini_text(im=fac, x=169, y=17, text="RỬA XE", col=P["paint_w"])
        # Drainage grate at bay exit
        for gx in range(160, 204, 4):
            line(fac, gx, 62, gx, 65, P["wall_m"])

        save_sprite(fac, f"buildings/bld_topdown_facade_lv{tier}_01.png")

    # 2. Iconic T-Shaped Flat Station Roof (Overhangs Store + Pumps + Wash Bay!) — 3 upgrade tiers!
    # Dimensions: 224x124, placed at x=232, y=34 so roof covers top wall & protrudes down over pumps!
    for tier in range(1, 4):
        rf = new_img(224, 124)
        rim_main = P["blue_m"] if tier >= 2 else P["orange_m"]
        rim_acc = P["orange_m"] if tier >= 2 else P["red_rim"]

        # Drop shadow cast down-right onto ground
        rect(rf, 6, 66, 222, 72, P["shadow"])
        rect(rf, 68, 118, 174, 123, P["shadow"])

        # Main T-shape outer border & bright colored parapet rim
        # Top horizontal wing (x=2..220, y=2..64)
        box(rf, 2, 2, 220, 64, rim_main, P["out"])
        # Protruding center canopy wing over pumps (x=64..170, y=54..116)
        box(rf, 64, 54, 170, 116, rim_main, P["out"])

        # Crisp light-gray flat concrete rooftop interior
        rect(rf, 8, 8, 214, 58, P["roof_w"])
        rect(rf, 70, 56, 164, 110, P["roof_w"])
        # Subtle top-left bevel highlight & bottom-right shade inside parapet
        line(rf, 8, 8, 214, 8, P["roof_hi"])
        line(rf, 8, 8, 8, 58, P["roof_hi"])
        line(rf, 8, 58, 70, 58, P["roof_s"])
        line(rf, 164, 58, 214, 58, P["roof_s"])
        line(rf, 70, 110, 164, 110, P["roof_s"])

        # Orange brand stripe along the front vertical parapet face (3/4 thickness!)
        rect(rf, 4, 60, 66, 64, rim_acc)
        rect(rf, 168, 60, 218, 64, rim_acc)
        rect(rf, 66, 112, 168, 116, rim_acc)

        # Rooftop AC vent units + maintenance ladder (just like reference!)
        for vx, vy in [(24, 22), (186, 22)]:
            box(rf, vx, vy, vx + 16, vy + 14, P["wall_d"], P["out"])
            rect(rf, vx + 2, vy + 2, vx + 14, vy + 12, P["wall_m"])
            for gx in range(vx + 4, vx + 13, 3):
                line(rf, gx, vy + 4, gx, vy + 10, P["out_soft"])
        # Ladder at top-right roof edge
        box(rf, 138, 0, 148, 8, P["wall_m"], P["out"])
        line(rf, 140, 3, 146, 3, P["out"])
        line(rf, 140, 6, 146, 6, P["out"])

        # Branded "XĂNG ĐẠI GIA" roof emblem & bold signage painted/mounted cleanly on canopy!
        draw_droplet_badge(rf, 84, 18, 20)
        box(rf, 108, 20, 170, 36, P["blue_m"], P["out"])
        draw_mini_text(rf, 115, 26, "XĂNG ĐẠI GIA", P["paint_w"])

        if tier == 3:
            # Tier 3: Solar roof panels + bright glowing LED parapet rim!
            for sx in (52, 152):
                box(rf, sx, 42, sx + 20, 52, P["blue_d"], P["out"])
                line(rf, sx + 1, 47, sx + 19, 47, P["blue_h"])
                line(rf, sx + 10, 43, sx + 10, 51, P["blue_h"])
            line(rf, 66, 115, 168, 115, P["amber_hi"])

        save_sprite(rf, f"buildings/bld_topdown_roof_lv{tier}_01.png")

    # 3. Tall Freestanding Fuel Price Totem Pylon (just like the red/white pylon in the reference, branded XĂNG ĐẠI GIA!)
    # Dimensions: 44x86, placed on center plaza at x=212, y=108
    py = new_img(44, 86)
    ellipse(py, 4, 78, 38, 85, P["shadow"])
    # Main vertical royal-blue pillar (left side)
    box(py, 4, 4, 16, 80, P["blue_m"], P["out"])
    rect(py, 5, 5, 8, 79, P["blue_h"])
    rect(py, 13, 5, 15, 79, P["blue_d"])
    # Top angled cap
    box(py, 5, 2, 15, 8, P["paint_w"], P["out"])
    # Attached white/orange price board panel (right side)
    box(py, 16, 14, 42, 66, P["paint_w"], P["out"])
    box(py, 18, 16, 40, 42, P["orange_m"], P["blue_d"])
    draw_droplet_badge(py, 21, 21, 16)
    # 2 Digital LED fuel price rows (glowing green & orange digits like reference!)
    box(py, 18, 45, 40, 54, P["led_bg"], P["out"])
    rect(py, 20, 47, 24, 52, P["orange_h"])  # Tiny pump icon
    rect(py, 27, 48, 38, 51, P["led_orange"])
    box(py, 18, 56, 40, 64, P["led_bg"], P["out"])
    rect(py, 20, 58, 24, 62, P["led_green"]) # Tiny eco leaf icon
    rect(py, 27, 59, 38, 62, P["led_green"])
    save_sprite(py, "props/prop_price_totem_01.png")

    # 4. Compact Top-Down Fuel Pumps (22x30) tucked right under the protruding T-canopy!
    for tier in range(1, 4):
        for st in ("idle", "active"):
            pm = new_img(22, 30)
            box(pm, 3, 24, 18, 28, P["wall_d"], P["out"])
            frame_c = P["blue_m"] if tier >= 2 else P["orange_m"]
            box(pm, 3, 3, 18, 25, frame_c, P["out"])
            box(pm, 5, 5, 16, 23, P["paint_w"], P["out_soft"])
            box(pm, 6, 6, 15, 12, P["glass_h"] if st == "active" else P["glass_m"], P["blue_d"])
            if st == "active":
                rect(pm, 7, 8, 14, 10, P["led_green"])
            # Orange-blue mini badge
            rect(pm, 7, 15, 14, 21, P["orange_m"])
            rect(pm, 9, 17, 12, 20, P["blue_m"])
            # Rubber hoses on sides
            line(pm, 2, 10, 1, 21, P["out"])
            line(pm, 19, 10, 20, 21, P["out"])
            save_sprite(pm, f"buildings/bld_td_pump_lv{tier}_{st}_01.png")


def generate_parked_vertical_vehicles() -> None:
    """Top-down vertical (facing down) parked vehicles for the left 'P' parking stalls!"""
    # 1. Yellow Minibus / School Bus (30x64) parked in stall 1 (leftmost, matching reference!)
    bus = new_img(30, 64)
    ellipse(bus, 2, 56, 27, 63, P["shadow"])
    box(bus, 3, 4, 26, 58, P["yellow"], P["out"])
    rect(bus, 5, 6, 24, 42, P["amber_hi"])       # Bright flat bus roof seen from above!
    # 2 Rooftop AC hatches
    for hy in (14, 30):
        box(bus, 10, hy, 19, hy + 8, P["yellow"], P["yellow_d"])
        rect(bus, 12, hy + 2, 17, hy + 6, P["amber_hi"])
    # Wide front windshield & hood
    box(bus, 5, 43, 24, 51, P["glass_d"], P["out"])
    rect(bus, 7, 45, 22, 48, P["glass_m"])
    box(bus, 6, 52, 23, 57, P["orange_m"], P["out"])  # Grille
    rect(bus, 5, 55, 8, 57, P["paint_w"])             # Headlights
    rect(bus, 21, 55, 24, 57, P["paint_w"])
    save_sprite(bus, "vehicles/vehicle_parked_bus_01.png")

    # 2. Vertical Top-Down Teal Sedan (24x40) for parking / approaching vertically
    car = new_img(24, 40)
    ellipse(car, 2, 33, 21, 39, P["shadow"])
    box(car, 3, 3, 20, 36, (56, 148, 134, 255), P["out"])
    rect(car, 5, 10, 18, 24, (92, 188, 172, 255))     # Roof top
    box(car, 5, 24, 18, 30, P["glass_d"], P["out"])   # Windshield
    rect(car, 7, 25, 16, 28, P["glass_h"])
    box(car, 5, 6, 18, 10, P["glass_d"], P["out"])    # Rear window
    rect(car, 4, 34, 7, 36, P["yellow"])              # Headlights
    rect(car, 16, 34, 19, 36, P["yellow"])
    save_sprite(car, "vehicles/vehicle_parked_sedan_01.png")


def render_topdown_preview() -> None:
    canvas = Image.open(SPRITES / "buildings/bg_topdown_plaza_01.png").convert("RGBA")

    def paste_at(rel: str, x: int, y: int) -> None:
        im = Image.open(SPRITES / rel).convert("RGBA")
        canvas.alpha_composite(im, (x, y))

    # Ground-level station facade (Store + Pump Back + Wash Bay)
    paste_at("buildings/bld_topdown_facade_lv2_01.png", 236, 94)

    # 4 Top-down pumps centered symmetrically under the protruding T-canopy!
    for px_x in [299, 323, 347, 371]:
        paste_at("buildings/bld_td_pump_lv2_idle_01.png", px_x, 158)

    # Cutaway amber fuel tank on center plaza (x=186, y=104)
    paste_at("buildings/bld_tank_cutaway_01.png", 184, 100)
    rect(canvas, 191, 112, 228, 124, P["amber_fuel"])
    rect(canvas, 191, 112, 228, 114, P["amber_hi"])

    # Parked vertical bus & sedan in the left P parking lot (just like reference!)
    paste_at("vehicles/vehicle_parked_bus_01.png", 8, 124)
    paste_at("vehicles/vehicle_parked_sedan_01.png", 88, 226)

    # Tall XĂNG ĐẠI GIA Price Totem Pylon on center plaza
    paste_at("props/prop_price_totem_01.png", 214, 128)

    # Overhanging T-Shaped Flat Station Roof (covers upper wall + protrudes over pumps!)
    paste_at("buildings/bld_topdown_roof_lv2_01.png", 232, 34)

    # Active vehicles & chibi staff/guests on the forecourt (Y-sorted!)
    entities = [
        ("characters/char_guest_02_idle_01.png", 166, 78),
        ("characters/char_guest_01_walk_02.png", 92, 100),
        ("characters/char_attendant_lv3_pump_02.png", 312, 200),
        ("characters/char_attendant_lv3_cash_01.png", 364, 200),
        ("vehicles/vehicle_taxi_run_01.png", 336, 212),
        ("vehicles/vehicle_motorbike_cargo_run_01.png", 286, 210),
        ("vehicles/vehicle_truck_tet_run_01.png", 374, 260),
    ]
    entities.sort(key=lambda e: e[2])
    for rel, cx, fy in entities:
        im = Image.open(SPRITES / rel).convert("RGBA")
        canvas.alpha_composite(im, (cx - im.width // 2, fy - im.height))

    out_art = Path(r"C:\Users\Acer\.gemini\antigravity\brain\ae85c10f-dc1a-47ff-8ae5-c4bb875d2c3d\topdown_60deg_preview.png")
    canvas.resize((960, 540), Image.Resampling.NEAREST).save(out_art, "PNG")
    canvas.save(ROOT / "docs/topdown_station_preview_480x270.png", "PNG")
    print("[OK] Rendered 60-degree top-down preview to", out_art)


def main() -> None:
    generate_topdown_ground()
    generate_topdown_station_buildings()
    generate_parked_vertical_vehicles()
    render_topdown_preview()
    print("[OK] Generated all high-angle 60-degree top-down world assets!")


if __name__ == "__main__":
    main()
