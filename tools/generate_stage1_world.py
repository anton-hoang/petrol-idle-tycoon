#!/usr/bin/env python3
"""
High-Craft 3/4 Top-Down Pixel Art World Generator for Gas Empire: Idle Tycoon (480x270).
Faithfully translates the approved "XĂNG ĐẠI GIA" architectural concept
into clean, modular 16-bit pixel art sprites & 16x16 tiles for Godot 4 Y-Sort.
"""
import math
import random
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "assets"
SPRITES = ASSETS / "sprites"

P = {
    "out": (26, 33, 52, 255),            # Selective dark-navy outline (NOT pure black)
    "out_soft": (46, 56, 82, 255),
    "blue_dark": (19, 54, 130, 255),
    "blue_mid": (28, 82, 186, 255),
    "blue_hi": (64, 126, 224, 255),
    "blue_screen": (148, 212, 240, 255),
    "blue_screen_hi": (205, 238, 250, 255),
    "orange_dark": (194, 78, 18, 255),
    "orange_mid": (237, 114, 28, 255),
    "orange_hi": (255, 162, 66, 255),
    "white": (244, 247, 250, 255),
    "white_shade": (214, 222, 232, 255),
    "conc_hi": (204, 212, 222, 255),
    "conc_mid": (184, 193, 204, 255),
    "conc_dark": (152, 162, 175, 255),
    "conc_deep": (116, 125, 140, 255),
    "metal_mid": (142, 152, 166, 255),
    "metal_dark": (96, 104, 118, 255),
    "asphalt_mid": (66, 72, 86, 255),
    "asphalt_dark": (50, 56, 70, 255),
    "haz_yellow": (240, 200, 48, 255),
    "haz_gold": (212, 158, 28, 255),
    "led_bg": (26, 28, 36, 255),
    "led_red": (242, 58, 48, 255),
    "led_glow": (255, 136, 94, 255),
    "bin_green": (46, 156, 76, 255),
    "bin_green_d": (30, 110, 54, 255),
    "leaf_deep": (28, 72, 42, 255),
    "leaf_dark": (46, 108, 54, 255),
    "leaf_mid": (74, 148, 66, 255),
    "leaf_hi": (124, 194, 86, 255),
    "hill_far": (94, 146, 112, 255),
    "hill_mid": (66, 120, 80, 255),
    "sky_top": (210, 228, 242, 255),
    "sky_mid": (230, 240, 248, 255),
    "sky_bot": (244, 248, 252, 255),
    "dusk_0": (29, 22, 48, 255),
    "dusk_1": (51, 35, 74, 255),
    "dusk_2": (82, 54, 99, 255),
    "dusk_3": (120, 76, 117, 255),
    "dusk_4": (171, 106, 124, 255),
    "dusk_5": (222, 148, 120, 255),
    "roof_red": (192, 82, 58, 255),
    "roof_red_d": (140, 54, 40, 255),
    "wall_cream": (228, 218, 178, 255),
    "wall_cream_d": (188, 176, 138, 255),
    "wood_mid": (134, 90, 56, 255),
    "wood_dark": (88, 56, 36, 255),
    "glass_dark": (54, 72, 92, 255),
    "glass_mid": (88, 116, 142, 255),
    "glass_hi": (152, 190, 214, 255),
    "tire_mid": (74, 80, 92, 255),
    "tire_dark": (46, 50, 60, 255),
    "pot_terra": (178, 98, 62, 255),
    "pot_dark": (126, 66, 42, 255),
    "lantern_red": (208, 52, 42, 255),
    "lantern_hi": (248, 126, 72, 255),
    "lamp_glow": (255, 228, 124, 255),
    "amber_fuel": (232, 152, 34, 255),
    "amber_hi": (252, 204, 76, 255),
    "shadow": (28, 36, 56, 86),
    "clear": (0, 0, 0, 0),
}

BAYER_4 = [
    [0, 8, 2, 10],
    [12, 4, 14, 6],
    [3, 11, 1, 9],
    [15, 7, 13, 5],
]


def new_img(w: int, h: int, bg=P["clear"]) -> Image.Image:
    return Image.new("RGBA", (w, h), bg)


def save_sprite(img: Image.Image, rel_path: str) -> None:
    out = SPRITES / rel_path
    out.parent.mkdir(parents=True, exist_ok=True)
    img.save(out, "PNG")


def rect(img: Image.Image, x0: int, y0: int, x1: int, y1: int, col: tuple) -> None:
    ImageDraw.Draw(img).rectangle([x0, y0, x1, y1], fill=col)


def box(img: Image.Image, x0: int, y0: int, x1: int, y1: int, fill: tuple, outline=P["out"]) -> None:
    ImageDraw.Draw(img).rectangle([x0, y0, x1, y1], fill=fill, outline=outline)


def px(img: Image.Image, x: int, y: int, col: tuple) -> None:
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), col)


def line(img: Image.Image, x0: int, y0: int, x1: int, y1: int, col: tuple) -> None:
    ImageDraw.Draw(img).line([x0, y0, x1, y1], fill=col)


def draw_droplet_logo(img: Image.Image, x0: int, y0: int, size: int = 16) -> None:
    """Original fictional square orange-and-blue fuel droplet emblem for XĂNG ĐẠI GIA."""
    x1 = x0 + size - 1
    y1 = y0 + size - 1
    box(img, x0, y0, x1, y1, P["blue_mid"], P["out"])
    for cx, cy in [(x0, y0), (x1, y0), (x0, y1), (x1, y1)]:
        px(img, cx, cy, P["clear"])
    box(img, x0 + 2, y0 + 2, x1 - 2, y1 - 2, P["orange_mid"], P["blue_dark"])
    rect(img, x0 + 3, y0 + 3, x1 - 3, y0 + 4, P["orange_hi"])
    cx = (x0 + x1) // 2
    cy = (y0 + y1) // 2 + 1
    r = max(2, size // 4 - 1)
    for dy in range(-r - 2, r + 2):
        for dx in range(-r, r + 1):
            if dy < 0:
                max_w = max(0, int((r + 2 + dy) * r / max(1, r + 1)))
                inside = abs(dx) <= max_w
            else:
                inside = (dx * dx + dy * dy) <= r * r
            if inside:
                c = P["blue_screen"] if (dx <= 0 and dy <= 0) else P["blue_mid"]
                px(img, cx + dx, cy + dy, c)
    px(img, cx, cy - r - 2, P["blue_dark"])
    px(img, cx - 1, cy, P["white"])


# Bold 6x8 pixel uppercase letters for crisp "XĂNG ĐẠI GIA" station signage
BOLD_SIGN_FONT = {
    "X": ["##..##", "##..##", ".####.", "..##..", ".####.", "##..##", "##..##", "##..##"],
    "A": [".####.", "##..##", "##..##", "######", "######", "##..##", "##..##", "##..##"],
    "N": ["##..##", "###.##", "######", "##.###", "##..##", "##..##", "##..##", "##..##"],
    "G": [".#####", "##....", "##....", "##.###", "##..##", "##..##", "##..##", ".####."],
    "D": ["#####.", "##..##", "##..##", "##..##", "##..##", "##..##", "##..##", "#####."],
    "I": ["####", ".##.", ".##.", ".##.", ".##.", ".##.", ".##.", "####"],
    " ": ["...", "...", "...", "...", "...", "...", "...", "..."],
}


def draw_bold_sign_text(img: Image.Image, x: int, y: int, text: str, col: tuple) -> None:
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
        rows = BOLD_SIGN_FONT.get(base, BOLD_SIGN_FONT[" "])
        w_ch = len(rows[0])
        for ry, rstr in enumerate(rows):
            for rx, bit in enumerate(rstr):
                if bit == "#":
                    px(img, cx + rx, y + ry, col)
        if accent == "breve":
            rect(img, cx + 1, y - 3, cx + 1, y - 2, col)
            rect(img, cx + 4, y - 3, cx + 4, y - 2, col)
            rect(img, cx + 2, y - 2, cx + 3, y - 1, col)
        elif accent == "bar":
            rect(img, cx - 1, y + 3, cx + 2, y + 4, col)
        elif accent == "dot":
            rect(img, cx + 2, y + 9, cx + 3, y + 10, col)
        cx += w_ch + 2


def generate_tiles() -> None:
    random.seed(101)
    # 4 clean cool-gray concrete forecourt 16x16 tiles (no repetitive dark squares!)
    for v in range(1, 5):
        img = new_img(16, 16, P["conc_mid"])
        for _ in range(7):
            sx, sy = random.randint(1, 14), random.randint(1, 14)
            px(img, sx, sy, P["conc_hi"] if random.random() < 0.6 else P["conc_dark"])
        if v == 2:
            # Horizontal expansion seam
            line(img, 0, 15, 15, 15, P["conc_dark"])
            line(img, 0, 0, 15, 0, P["conc_hi"])
        elif v == 3:
            # Subtle hairline crack
            line(img, 3, 6, 7, 9, P["conc_dark"])
            line(img, 7, 9, 11, 8, P["conc_dark"])
        elif v == 4:
            # Soft pale patch
            rect(img, 4, 5, 11, 10, P["conc_hi"])
        save_sprite(img, f"tiles/tile_concrete_clean_0{v}.png")

    # Asphalt road 16x16 (2 variants: plain + crisp white road dash)
    for v in range(1, 3):
        img = new_img(16, 16, P["asphalt_mid"])
        for _ in range(9):
            px(img, random.randint(0, 15), random.randint(0, 15), P["asphalt_dark"])
        if v == 2:
            rect(img, 2, 7, 13, 9, P["white_shade"])
            rect(img, 3, 7, 12, 8, P["white"])
        save_sprite(img, f"tiles/tile_asphalt_road_0{v}.png")

    # Mossy stone retaining wall 16x16 (2 variants)
    for v in range(1, 3):
        img = new_img(16, 16, P["conc_deep"])
        stones = [(1, 1, 6, 6), (8, 1, 14, 5), (1, 8, 8, 14), (10, 7, 14, 14)] if v == 1 else [(1, 1, 8, 6), (10, 1, 14, 7), (1, 8, 5, 14), (7, 9, 14, 14)]
        for x0, y0, x1, y1 in stones:
            box(img, x0, y0, x1, y1, P["metal_mid"], P["out_soft"])
            rect(img, x0 + 1, y0 + 1, x1 - 1, y0 + 1, P["conc_hi"])
        for mx, my in [(6, 5), (7, 6), (2, 13), (12, 6)]:
            px(img, mx, my, P["leaf_dark"])
            px(img, mx + 1, my, P["leaf_mid"])
        save_sprite(img, f"tiles/tile_stone_wall_0{v}.png")

    for v in range(1, 3):
        g = new_img(16, 16, P["leaf_mid"])
        for _ in range(12):
            px(g, random.randint(1, 14), random.randint(1, 14), P["leaf_hi"] if random.random() < 0.5 else P["leaf_dark"])
        save_sprite(g, f"tiles/tile_grass_0{v}.png")

        pd = new_img(16, 16, P["leaf_hi"])
        for ry in range(2, 16, 4):
            line(pd, 0, ry, 15, ry, P["leaf_mid"])
        save_sprite(pd, f"tiles/tile_paddy_0{v}.png")


def generate_sky_and_backgrounds() -> None:
    # 1. Daytime soft overcast sky (480x110) with Bayer 4x4 dithering
    sky_day = new_img(480, 110)
    bands_day = [P["sky_top"], P["sky_mid"], P["sky_bot"]]
    for y in range(110):
        t = y / 109.0 * (len(bands_day) - 1)
        idx = min(len(bands_day) - 2, int(t))
        frac = t - idx
        for x in range(480):
            thr = BAYER_4[y % 4][x % 4] / 16.0
            px(sky_day, x, y, bands_day[idx + 1] if frac > thr else bands_day[idx])
    save_sprite(sky_day, "buildings/bg_sky_dither_day_01.png")

    # 2. Dusk / Twilight Bayer-dithered sky (480x110)
    sky_dusk = new_img(480, 110)
    bands_dusk = [P["dusk_0"], P["dusk_1"], P["dusk_2"], P["dusk_3"], P["dusk_4"], P["dusk_5"]]
    for y in range(110):
        t = y / 109.0 * (len(bands_dusk) - 1)
        idx = min(len(bands_dusk) - 2, int(t))
        frac = t - idx
        for x in range(480):
            thr = BAYER_4[y % 4][x % 4] / 16.0
            px(sky_dusk, x, y, bands_dusk[idx + 1] if frac > thr else bands_dusk[idx])
    save_sprite(sky_dusk, "buildings/bg_sky_dither_dusk_01.png")

    # 3. Layered green countryside hills (480x78)
    hills = new_img(480, 78)
    for x in range(480):
        y_far = int(28 - 14 * math.sin(x * 0.013 + 0.5) - 8 * math.cos(x * 0.029))
        y_mid = int(42 - 11 * math.sin(x * 0.019 + 2.1) - 5 * math.sin(x * 0.055))
        for y in range(max(0, y_far), 78):
            px(hills, x, y, P["hill_far"])
        for y in range(max(0, y_mid), 78):
            col = P["hill_mid"] if ((x + y) % 7 != 0) else P["leaf_dark"]
            px(hills, x, y, col)
    save_sprite(hills, "buildings/bg_hills_01.png")

    # 4. Village backdrop (480x112)
    bg = new_img(480, 112)

    def draw_coconut(cx: int, base_y: int, h: int, lean: int = 4) -> None:
        for i in range(h):
            t = i / max(1, h)
            tx = cx + int(lean * math.sin(t * 1.5))
            ty = base_y - i
            col = P["wood_mid"] if (i % 4 != 0) else P["wood_dark"]
            rect(bg, tx - 1, ty, tx + 1, ty, col)
            px(bg, tx - 2, ty, P["out"])
            px(bg, tx + 2, ty, P["out"])
        top_x = cx + int(lean * math.sin(1.5))
        top_y = base_y - h
        for angle_deg, flen in [(-160, 24), (-130, 22), (-60, 20), (-20, 24), (10, 20), (165, 18)]:
            rad = math.radians(angle_deg)
            for step in range(flen):
                fx = top_x + int(math.cos(rad) * step)
                fy = top_y + int(math.sin(rad) * step + (step * step) * 0.025)
                px(bg, fx, fy - 1, P["leaf_hi"])
                px(bg, fx, fy, P["leaf_mid"])
                px(bg, fx, fy + 1, P["leaf_deep"])
                if step % 3 == 0:
                    px(bg, fx, fy + 2, P["leaf_dark"])
        rect(bg, top_x - 2, top_y + 1, top_x, top_y + 3, P["wood_dark"])
        rect(bg, top_x + 1, top_y + 1, top_x + 3, top_y + 3, P["wood_mid"])

    def draw_banana(cx: int, base_y: int) -> None:
        rect(bg, cx - 2, base_y - 34, cx + 2, base_y, P["leaf_dark"])
        for ang, flen in [(-148, 30), (-118, 28), (-78, 28), (-38, 30), (-168, 24), (-18, 24)]:
            rad = math.radians(ang)
            for s in range(4, flen):
                fx = cx + int(math.cos(rad) * s)
                fy = (base_y - 28) + int(math.sin(rad) * s + (s * s) * 0.018)
                w_leaf = 3 if 7 < s < flen - 4 else 1
                rect(bg, fx - w_leaf, fy - 1, fx + w_leaf, fy + 1, P["leaf_mid"])
                px(bg, fx, fy - 1, P["leaf_hi"])
                px(bg, fx, fy + 2, P["leaf_deep"])

    # Dense lush tree line
    for tx in range(0, 480, 18):
        r = 14 + (tx * 7) % 10
        cy = 72 + (tx * 5) % 10
        ImageDraw.Draw(bg).ellipse([tx - r, cy - r, tx + r, cy + r], fill=P["leaf_deep"], outline=P["out"])
        ImageDraw.Draw(bg).ellipse([tx - r + 2, cy - r + 2, tx + r - 3, cy + r - 4], fill=P["leaf_dark"])
        ImageDraw.Draw(bg).ellipse([tx - r + 4, cy - r + 3, tx + r - 6, cy - 1], fill=P["leaf_mid"])

    # Left village tin house
    box(bg, 44, 62, 114, 96, P["wood_dark"], P["out"])
    box(bg, 40, 50, 118, 64, P["metal_dark"], P["out"])
    for rx in range(44, 116, 4):
        line(bg, rx, 51, rx, 63, P["metal_mid"])

    # Iconic Vietnamese red-tile roof house peeking cleanly above left canopy!
    box(bg, 128, 32, 200, 68, P["wall_cream"], P["out"])
    poly_roof = [(120, 36), (154, 10), (202, 16), (208, 36)]
    ImageDraw.Draw(bg).polygon(poly_roof, fill=P["roof_red"], outline=P["out"])
    for ry in range(16, 35, 4):
        line(bg, 130, ry, 200, ry, P["roof_red_d"])

    # Right village tin roofs
    box(bg, 382, 46, 456, 80, P["metal_mid"], P["out"])
    for rx in range(386, 454, 5):
        line(bg, rx, 47, rx, 78, P["metal_dark"])

    # Banana trees on left & coconut palms on right
    draw_banana(38, 96)
    draw_banana(64, 92)
    draw_coconut(16, 94, 64, -3)
    draw_coconut(338, 88, 68, 5)
    draw_coconut(372, 84, 76, 4)
    draw_coconut(454, 80, 74, -4)

    # Cream plaster wall behind left pump yard
    box(bg, 112, 80, 232, 108, P["wall_cream"], P["out"])
    rect(bg, 113, 81, 231, 84, P["wall_cream_d"])

    save_sprite(bg, "buildings/bg_village_back_01.png")

    # 5. Concrete electricity utility pole + power wires across sky (480x110)
    pole = new_img(480, 110)
    px_pole = 122
    box(pole, px_pole - 3, 12, px_pole + 3, 108, P["conc_hi"], P["out"])
    rect(pole, px_pole + 1, 13, px_pole + 2, 107, P["conc_dark"])
    box(pole, px_pole - 12, 18, px_pole + 12, 21, P["conc_mid"], P["out"])
    box(pole, px_pole - 10, 27, px_pole + 10, 29, P["conc_mid"], P["out"])
    box(pole, px_pole + 2, 32, px_pole + 8, 46, P["conc_mid"], P["out"])
    rect(pole, px_pole + 3, 33, px_pole + 5, 45, P["conc_hi"])
    for wy_l, wy_c, wy_r, sag in [(26, 19, 16, 7), (32, 27, 23, 9)]:
        for x in range(0, px_pole):
            t = x / float(px_pole)
            y = int((1 - t) * wy_l + t * wy_c + math.sin(t * math.pi) * sag)
            px(pole, x, y, P["out"])
        for x in range(px_pole, 480):
            t = (x - px_pole) / float(480 - px_pole)
            y = int((1 - t) * wy_c + t * wy_r + math.sin(t * math.pi) * (sag + 5))
            px(pole, x, y, P["out"])
    save_sprite(pole, "props/prop_utility_pole_01.png")


def generate_station_architecture() -> None:
    # 1. Canopy 3 tiers (284x84) — bold "XĂNG ĐẠI GIA" + smooth curved blue-orange-white wave!
    for tier in range(1, 4):
        img = new_img(284, 84)
        roof_poly = [(0, 40), (26, 22), (258, 22), (283, 40)]
        ImageDraw.Draw(img).polygon(roof_poly, fill=P["conc_hi"], outline=P["out"])
        inner_poly = [(6, 38), (28, 24), (256, 24), (277, 38)]
        ImageDraw.Draw(img).polygon(inner_poly, fill=P["white"])

        # Top roof signboard box (tier >= 2)
        if tier >= 2:
            box(img, 70, 3, 214, 33, P["white"], P["out"])
            box(img, 96, 6, 211, 30, P["blue_mid"], P["blue_dark"])
            draw_droplet_logo(img, 74, 8, 19)
            draw_bold_sign_text(img, 108, 14, "XĂNG ĐẠI GIA", P["white"])

        # White ceiling underside strip (3/4 depth)
        ceil_poly = [(2, 68), (26, 80), (258, 80), (281, 68)]
        ImageDraw.Draw(img).polygon(ceil_poly, fill=P["white_shade"], outline=P["out"])
        for lx in range(36, 254, 28):
            line(img, lx, 69, lx, 79, P["conc_mid"])
            if tier >= 2:
                rect(img, lx + 10, 74, lx + 16, 77, P["lamp_glow"] if tier == 3 else P["white"])

        # Main front fascia (y=40..68)
        box(img, 0, 40, 283, 68, P["white"], P["out"])
        if tier == 1:
            rect(img, 1, 41, 282, 46, P["orange_mid"])
            rect(img, 1, 47, 282, 63, P["blue_mid"])
            rect(img, 1, 64, 282, 67, P["orange_dark"])
            draw_bold_sign_text(img, 96, 51, "XĂNG ĐẠI GIA", P["white"])
        else:
            # Smooth continuous wavy orange ribbon over royal-blue left swoop & crisp white right sign!
            for x in range(1, 283):
                # Continuous smooth S-curve across left half transitioning into bottom orange trim
                s_curve = 1.0 / (1.0 + math.exp(-(x - 98) * 0.042))
                wave_top = int(41 + 21 * s_curve)
                wave_bot = int(47 + 19 * s_curve)
                for y in range(41, 68):
                    if y < wave_top:
                        px(img, x, y, P["white"])
                    elif y <= wave_bot:
                        px(img, x, y, P["orange_mid"] if y < wave_bot else P["orange_dark"])
                    else:
                        if x < 156:
                            px(img, x, y, P["blue_mid"] if y < 65 else P["blue_dark"])
                        else:
                            px(img, x, y, P["orange_mid"])
            # Front fascia square droplet emblem + bold royal-blue "XĂNG ĐẠI GIA"
            draw_droplet_logo(img, 148, 43, 22)
            draw_bold_sign_text(img, 176, 49, "XĂNG ĐẠI GIA", P["blue_dark"])
            if tier == 3:
                line(img, 1, 41, 282, 41, P["lamp_glow"])
                line(img, 1, 67, 282, 67, P["orange_hi"])

        save_sprite(img, f"buildings/bld_canopy_lv{tier}_01.png")

    # 2. Square Royal-Blue Support Column with white band & yellow-black hazard base (18x102)
    col_img = new_img(18, 102)
    box(col_img, 1, 0, 16, 100, P["blue_mid"], P["out"])
    rect(col_img, 2, 1, 4, 99, P["blue_hi"])
    rect(col_img, 13, 1, 15, 99, P["blue_dark"])
    rect(col_img, 2, 34, 15, 56, P["white"])
    rect(col_img, 13, 34, 15, 56, P["white_shade"])
    line(col_img, 2, 34, 15, 34, P["out_soft"])
    line(col_img, 2, 56, 15, 56, P["out_soft"])
    line(col_img, 2, 87, 15, 87, P["out"])
    for y in range(88, 100):
        for x in range(2, 16):
            stripe = ((x + y) // 3) % 2 == 0
            px(col_img, x, y, P["haz_yellow"] if stripe else P["out"])
    save_sprite(col_img, "buildings/bld_column_01.png")

    # 3. Rear shaded blue column (narrower/darker for 3/4 depth — 4 columns total!)
    col_back = new_img(14, 90)
    box(col_back, 1, 0, 12, 88, P["blue_dark"], P["out"])
    rect(col_back, 2, 28, 11, 46, P["white_shade"])
    for y in range(78, 88):
        for x in range(2, 12):
            stripe = ((x + y) // 3) % 2 == 0
            px(col_back, x, y, P["haz_gold"] if stripe else P["out"])
    save_sprite(col_back, "buildings/bld_column_back_01.png")

    # 4. Central Office Back Wall (148x78) + Blank Banner + High-Visibility LED Price Board
    off = new_img(148, 78)
    box(off, 2, 18, 145, 76, P["conc_mid"], P["out"])
    rect(off, 3, 19, 144, 22, P["conc_dark"])
    # Office window & glass door
    box(off, 28, 34, 62, 56, P["glass_dark"], P["out"])
    rect(off, 30, 36, 44, 54, P["glass_mid"])
    rect(off, 47, 36, 60, 54, P["glass_mid"])
    line(off, 32, 38, 37, 43, P["glass_hi"])
    box(off, 64, 34, 84, 75, P["wood_dark"], P["out"])
    rect(off, 66, 36, 82, 58, P["glass_dark"])
    # High-visibility LED Fuel Price Board with glowing red digits (upper right, clear above pumps!)
    box(off, 96, 20, 120, 44, P["led_bg"], P["out"])
    for row_y in [23, 28, 33, 38]:
        for dx in [99, 104, 110, 115]:
            rect(off, dx, row_y, dx + 2, row_y + 2, P["led_red"])
            px(off, dx + 1, row_y, P["led_glow"])
    # Blank white-and-blue horizontal promotional banner hanging above
    box(off, 10, 2, 137, 19, P["white"], P["out"])
    rect(off, 11, 3, 136, 5, P["blue_mid"])
    rect(off, 11, 16, 136, 18, P["blue_mid"])
    save_sprite(off, "buildings/bld_office_back_01.png")

    # 5. Raised Concrete Pump Island with Yellow-Black Striped Curb (208x22)
    isl = new_img(208, 22)
    box(isl, 4, 2, 203, 14, P["conc_hi"], P["out"])
    rect(isl, 6, 4, 201, 12, P["conc_mid"])
    box(isl, 2, 14, 205, 20, P["out"], P["out"])
    for y in range(15, 20):
        for x in range(3, 205):
            stripe = ((x + y) // 4) % 2 == 0
            px(isl, x, y, P["haz_yellow"] if stripe else P["out"])
    save_sprite(isl, "buildings/bld_island_curb_01.png")

    # 6. White-and-Blue Dual-Nozzle Fuel Pump (28x44)
    for tier in range(1, 4):
        for state_name in ("idle", "active"):
            p_img = new_img(28, 44)
            box(p_img, 4, 38, 23, 42, P["conc_deep"], P["out"])
            frame_col = P["blue_dark"] if tier >= 2 else P["metal_dark"]
            box(p_img, 4, 4, 23, 39, frame_col, P["out"])
            box(p_img, 6, 6, 21, 38, P["white"], P["out_soft"])
            scr_col = P["blue_screen_hi"] if state_name == "active" else P["blue_screen"]
            box(p_img, 8, 8, 19, 16, scr_col, P["blue_dark"])
            if state_name == "active":
                rect(p_img, 10, 10, 17, 11, P["blue_dark"])
                rect(p_img, 10, 13, 15, 14, P["orange_mid"])
            rect(p_img, 9, 18, 13, 21, P["conc_dark"])
            px(p_img, 16, 19, P["bin_green"] if state_name == "active" else P["led_red"])
            draw_droplet_logo(p_img, 8, 24, 12)
            # Left & Right hanging nozzles with curved black rubber hoses
            line(p_img, 3, 14, 1, 24, P["out"])
            line(p_img, 1, 24, 3, 35, P["out"])
            box(p_img, 1, 22, 4, 28, P["led_red"], P["out"])
            line(p_img, 24, 14, 26, 24, P["out"])
            line(p_img, 26, 24, 24, 35, P["out"])
            box(p_img, 23, 22, 26, 28, P["bin_green"], P["out"])
            if tier == 3:
                box(p_img, 5, 1, 22, 4, P["orange_mid"], P["out"])
                rect(p_img, 7, 2, 20, 3, P["lamp_glow"])
            save_sprite(p_img, f"buildings/bld_pump_lv{tier}_{state_name}_01.png")

    # 7. Cutaway Steel Fuel Tank (52x32)
    tk = new_img(52, 32)
    box(tk, 2, 6, 49, 28, P["metal_mid"], P["out"])
    rect(tk, 4, 7, 47, 9, P["white_shade"])
    rect(tk, 4, 24, 47, 27, P["metal_dark"])
    box(tk, 6, 9, 45, 25, (28, 34, 48, 190), P["out"])
    box(tk, 10, 1, 16, 6, P["conc_hi"], P["out"])
    box(tk, 36, 2, 40, 6, P["orange_mid"], P["out"])
    save_sprite(tk, "buildings/bld_tank_cutaway_01.png")

    # 8. Left Corrugated Metal Kiosk + Upper Utility Building (96x96)
    kiosk = new_img(96, 96)
    box(kiosk, 12, 22, 90, 62, P["conc_hi"], P["out"])
    for sx in range(15, 89, 3):
        line(kiosk, sx, 23, sx, 61, P["conc_mid"])
    for wx in [20, 36, 52, 72]:
        box(kiosk, wx, 28, wx + 10, 38, P["glass_dark"], P["out"])
        rect(kiosk, wx + 1, 29, wx + 6, 33, P["glass_mid"])
    box(kiosk, 8, 12, 93, 23, P["white"], P["out"])
    for x in range(9, 93):
        wy = 15 + int(5 * (x / 84.0))
        for y in range(13, 22):
            if y < wy:
                px(kiosk, x, y, P["orange_mid"] if y < wy - 2 else P["blue_mid"])
    box(kiosk, 20, 2, 32, 12, P["white_shade"], P["out"])
    rect(kiosk, 22, 3, 26, 11, P["white"])
    line(kiosk, 21, 6, 31, 6, P["blue_mid"])
    box(kiosk, 20, 50, 74, 92, P["conc_hi"], P["out"])
    for sx in range(23, 73, 3):
        line(kiosk, sx, 51, sx, 91, P["conc_mid"])
    box(kiosk, 68, 54, 78, 90, P["metal_dark"], P["out"])
    box(kiosk, 70, 60, 76, 89, P["glass_dark"], P["out"])
    box(kiosk, 16, 40, 79, 51, P["white"], P["out"])
    for x in range(17, 79):
        wy = 43 + int(5 * (x - 17) / 62.0)
        for y in range(41, 50):
            if y < wy:
                px(kiosk, x, y, P["orange_mid"])
            elif y < wy + 2:
                px(kiosk, x, y, P["blue_mid"])
    save_sprite(kiosk, "buildings/bld_kiosk_left_01.png")

    # 9. Right White Shop Building (132x104)
    for tier in range(1, 3):
        shop = new_img(132, 104)
        box(shop, 4, 24, 127, 84, P["white"], P["out"])
        rect(shop, 5, 25, 126, 29, P["white_shade"])
        box(shop, 2, 6, 129, 25, P["white"], P["out"])
        rect(shop, 3, 7, 128, 14, P["blue_mid"])
        for x in range(3, 129):
            wy = 15 + int(7 * math.sin((x - 3) / 126.0 * 1.6))
            for y in range(wy, min(25, wy + 5)):
                px(shop, x, y, P["orange_mid"])
        box(shop, 18, 34, 62, 76, P["out"], P["out"])
        for dx0, dx1 in [(20, 29), (31, 49), (51, 60)]:
            rect(shop, dx0, 36, dx1, 74, P["glass_dark"])
            rect(shop, dx0 + 1, 38, dx0 + 4, 52, P["glass_mid"])
            px(shop, dx0 + 2, 40, P["glass_hi"])
        box(shop, 86, 36, 108, 76, P["out"], P["out"])
        rect(shop, 88, 38, 106, 74, P["glass_dark"])
        rect(shop, 90, 40, 96, 56, P["glass_mid"])
        box(shop, 2, 76, 129, 86, P["conc_hi"], P["out"])
        box(shop, 2, 86, 129, 102, P["metal_dark"], P["out"])
        for sx in range(6, 124, 12):
            box(shop, sx, 88, sx + 9, 94, P["metal_mid"], P["out_soft"])
            box(shop, sx + 3, 95, sx + 11, 100, P["conc_dark"], P["out_soft"])
            px(shop, sx + 1, 90, P["leaf_dark"])
        line(shop, 4, 64, 126, 64, P["blue_mid"])
        line(shop, 4, 65, 126, 65, P["blue_dark"])
        for rx in range(6, 126, 7):
            line(shop, rx, 65, rx, 76, P["blue_mid"])
        for step in range(8):
            stx = 76 - step * 5
            sty = 72 + step * 3
            box(shop, stx, sty, stx + 12, sty + 4, P["conc_hi"], P["out"])
            line(shop, stx, sty - 10, stx, sty, P["blue_mid"])
        line(shop, 78, 62, 40, 84, P["blue_mid"])
        line(shop, 78, 63, 40, 85, P["blue_dark"])
        if tier == 2:
            for lx in range(18, 114, 16):
                rect(shop, lx, 27, lx + 4, 29, P["lamp_glow"])
        save_sprite(shop, f"buildings/bld_shop_right_lv{tier}_01.png")


def generate_props() -> None:
    bins = new_img(28, 22)
    box(bins, 2, 4, 12, 20, P["bin_green"], P["out"])
    rect(bins, 3, 5, 11, 7, P["leaf_hi"])
    rect(bins, 9, 8, 11, 19, P["bin_green_d"])
    box(bins, 15, 4, 25, 20, P["haz_yellow"], P["out"])
    rect(bins, 16, 5, 24, 7, P["lamp_glow"])
    rect(bins, 22, 8, 24, 19, P["haz_gold"])
    save_sprite(bins, "props/prop_bins_01.png")

    para = new_img(48, 52)
    rect(para, 23, 20, 25, 48, P["metal_dark"])
    box(para, 18, 46, 30, 50, P["conc_dark"], P["out"])
    poly = [(2, 20), (24, 4), (45, 20), (36, 25), (12, 25)]
    ImageDraw.Draw(para).polygon(poly, fill=P["glass_mid"], outline=P["out"])
    ImageDraw.Draw(para).polygon([(6, 19), (24, 6), (24, 24), (12, 24)], fill=P["glass_hi"])
    line(para, 24, 5, 12, 24, P["out_soft"])
    line(para, 24, 5, 36, 24, P["out_soft"])
    save_sprite(para, "props/prop_parasol_01.png")

    bol = new_img(22, 28)
    for bx in [3, 15]:
        box(bol, bx, 6, bx + 3, 26, P["haz_yellow"], P["out"])
        for sy in range(8, 25, 4):
            rect(bol, bx + 1, sy, bx + 2, sy + 1, P["out"])
    box(bol, 3, 9, 18, 12, P["haz_yellow"], P["out"])
    box(bol, 3, 18, 18, 21, P["haz_yellow"], P["out"])
    for sx in range(5, 17, 4):
        rect(bol, sx, 10, sx + 1, 11, P["out"])
        rect(bol, sx, 19, sx + 1, 20, P["out"])
    save_sprite(bol, "props/prop_bollards_01.png")

    plant = new_img(20, 28)
    box(plant, 5, 18, 14, 26, P["pot_terra"], P["out"])
    box(plant, 4, 16, 15, 19, P["pot_terra"], P["out"])
    rect(plant, 11, 19, 13, 25, P["pot_dark"])
    for lx, ly, lr in [(10, 10, 6), (6, 12, 4), (14, 12, 4), (10, 6, 4)]:
        ImageDraw.Draw(plant).ellipse([lx - lr, ly - lr, lx + lr, ly + lr], fill=P["leaf_mid"], outline=P["out"])
        ImageDraw.Draw(plant).ellipse([lx - lr + 1, ly - lr + 1, lx + lr - 2, ly], fill=P["leaf_hi"])
    save_sprite(plant, "props/prop_plant_pot_01.png")

    tire = new_img(22, 24)
    ImageDraw.Draw(tire).ellipse([2, 8, 19, 23], fill=P["tire_mid"], outline=P["out"])
    ImageDraw.Draw(tire).ellipse([6, 12, 15, 19], fill=P["tire_dark"], outline=P["out"])
    for lx, ly, lr in [(10, 8, 5), (6, 9, 4), (15, 9, 4)]:
        ImageDraw.Draw(tire).ellipse([lx - lr, ly - lr, lx + lr, ly + lr], fill=P["leaf_mid"], outline=P["out"])
        px(tire, lx - 1, ly - 1, P["leaf_hi"])
    save_sprite(tire, "props/prop_tire_planter_01.png")

    lamp = new_img(18, 60)
    box(lamp, 7, 14, 10, 58, P["metal_dark"], P["out"])
    rect(lamp, 8, 15, 8, 57, P["metal_mid"])
    box(lamp, 4, 6, 13, 15, P["lamp_glow"], P["out"])
    box(lamp, 3, 4, 14, 7, P["out_soft"], P["out"])
    save_sprite(lamp, "props/prop_street_lamp_01.png")

    for f in range(1, 3):
        lan = new_img(14, 20)
        dx = -1 if f == 1 else 1
        line(lan, 7, 0, 7 + dx, 4, P["out"])
        box(lan, 3 + dx, 4, 10 + dx, 14, P["lantern_red"], P["out"])
        rect(lan, 5 + dx, 6, 8 + dx, 12, P["lantern_hi"])
        rect(lan, 5 + dx, 3, 8 + dx, 4, P["haz_yellow"])
        rect(lan, 5 + dx, 14, 8 + dx, 15, P["haz_yellow"])
        line(lan, 7 + dx, 16, 7 + dx, 19, P["lantern_red"])
        save_sprite(lan, f"props/prop_lantern_red_0{f}.png")

    glow = new_img(48, 48)
    for y in range(48):
        for x in range(48):
            dist = math.hypot(x - 23.5, y - 23.5) / 23.5
            if dist < 1.0:
                a = int(((1.0 - dist) ** 2) * 165)
                px(glow, x, y, (255, 206, 102, a))
    save_sprite(glow, "fx/fx_glow_warm_01.png")


def render_a2_scene_preview() -> None:
    canvas = new_img(480, 270, P["asphalt_mid"])

    def paste_at(rel: str, x: int, y: int) -> None:
        im = Image.open(SPRITES / rel).convert("RGBA")
        canvas.alpha_composite(im, (x, y))

    # 1. Sky + Hills + Village + Utility pole
    paste_at("buildings/bg_sky_dither_day_01.png", 0, 0)
    paste_at("buildings/bg_hills_01.png", 0, 24)
    paste_at("buildings/bg_village_back_01.png", 0, 26)
    paste_at("props/prop_utility_pole_01.png", 0, 10)

    # 2. Clean Concrete Forecourt (y=134..216) + Full-height Asphalt Road (y=216..270)
    t_conc = [Image.open(SPRITES / f"tiles/tile_concrete_clean_0{i}.png").convert("RGBA") for i in range(1, 5)]
    t_road1 = Image.open(SPRITES / "tiles/tile_asphalt_road_01.png").convert("RGBA")
    t_road2 = Image.open(SPRITES / "tiles/tile_asphalt_road_02.png").convert("RGBA")
    t_stone1 = Image.open(SPRITES / "tiles/tile_stone_wall_01.png").convert("RGBA")
    t_stone2 = Image.open(SPRITES / "tiles/tile_stone_wall_02.png").convert("RGBA")

    for gy in range(134, 218, 16):
        for gx in range(0, 480, 16):
            idx = 1 if (gy == 182 or gy == 198) else ((gx // 16 + gy // 16 * 5) % 4)
            canvas.alpha_composite(t_conc[idx], (gx, gy))
    # Subtle large concrete slab expansion joints
    for sx in [84, 168, 252, 336, 420]:
        line(canvas, sx, 168, sx - 16, 216, P["conc_dark"])
    line(canvas, 0, 198, 480, 198, P["conc_dark"])

    # Road extending cleanly to bottom edge y=270!
    for gx in range(0, 480, 16):
        canvas.alpha_composite(t_road1, (gx, 216))
        canvas.alpha_composite(t_road2 if (gx // 16) % 2 == 0 else t_road1, (gx, 232))
        canvas.alpha_composite(t_road1, (gx, 248))
        canvas.alpha_composite(t_road1, (gx, 264))
        if gx < 170 or gx > 320:
            canvas.alpha_composite(t_stone1 if (gx // 16) % 2 == 0 else t_stone2, (gx, 122))
    line(canvas, 0, 216, 480, 216, P["out_soft"])

    # Soft directional ground shadow under canopy
    sh = new_img(480, 270)
    ImageDraw.Draw(sh).polygon([(108, 198), (144, 174), (374, 174), (344, 198)], fill=P["shadow"])
    canvas.alpha_composite(sh, (0, 0))

    # 3. Y-Sorted architectural buildings & station core
    paste_at("buildings/bld_kiosk_left_01.png", 14, 96)
    paste_at("buildings/bld_shop_right_lv1_01.png", 344, 88)
    paste_at("buildings/bld_office_back_01.png", 166, 114)
    paste_at("props/prop_parasol_01.png", 104, 134)

    # Rear shaded pair of columns (4 columns total!)
    paste_at("buildings/bld_column_back_01.png", 168, 86)
    paste_at("buildings/bld_column_back_01.png", 298, 86)

    # Concrete pump island & 4 fuel pumps
    paste_at("buildings/bld_island_curb_01.png", 136, 174)
    paste_at("buildings/bld_column_01.png", 154, 86)
    paste_at("buildings/bld_column_01.png", 308, 86)
    for px_x in [180, 214, 248, 282]:
        paste_at("buildings/bld_pump_lv2_idle_01.png", px_x, 140)
    paste_at("props/prop_bollards_01.png", 136, 166)
    paste_at("props/prop_bollards_01.png", 322, 166)

    # Dedicated clear Cutaway Fuel Tank with amber fuel level visible on left yard!
    paste_at("buildings/bld_tank_cutaway_01.png", 10, 184)
    rect(canvas, 17, 196, 54, 208, P["amber_fuel"])
    rect(canvas, 17, 196, 54, 198, P["amber_hi"])

    # Foreground props
    paste_at("props/prop_bins_01.png", 44, 168)
    paste_at("props/prop_plant_pot_01.png", 364, 166)
    paste_at("props/prop_plant_pot_01.png", 404, 168)
    paste_at("props/prop_tire_planter_01.png", 450, 166)

    # 4. Overhanging Canopy roof on top
    paste_at("buildings/bld_canopy_lv2_01.png", 98, 26)

    out_art = Path(r"C:\Users\Acer\.gemini\antigravity\brain\ae85c10f-dc1a-47ff-8ae5-c4bb875d2c3d\a2_scene_preview.png")
    canvas.resize((960, 540), Image.Resampling.NEAREST).save(out_art, "PNG")
    canvas.save(ROOT / "docs/a2_station_preview_480x270.png", "PNG")
    print("[OK] Rendered polished A2 480x270 composite preview.")


def main() -> None:
    generate_tiles()
    generate_sky_and_backgrounds()
    generate_station_architecture()
    generate_props()
    render_a2_scene_preview()
    print("[OK] Regenerated polished A2 world assets.")


if __name__ == "__main__":
    main()
