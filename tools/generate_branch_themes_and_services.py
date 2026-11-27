#!/usr/bin/env python3
"""
Generates high-craft pixel art assets for:
1. 5 distinct City Branch Plazas (560x270) & Themed Canopy Roofs:
   - branch_village  (Làng Quê: lush forest, dirt trail, wooden gate, royal-blue/orange canopy)
   - branch_town     (Thị Trấn: terracotta brick plaza, clipped hedges, red-gold town canopy)
   - branch_highway  (Quốc Lộ 1A: concrete expressway, cypress/barriers, industrial steel-orange canopy)
   - branch_downtown (Ngã Tư Trung Tâm: slate-marble metro plaza, luxury navy-gold canopy)
   - branch_ecoport  (Cảng Xanh: coastal eco-mint plaza, palm trees, solar-panel teal-green canopy)
2. 4 Brand-New 3/4 Vehicles (4 run frames + 1 idle frame each):
   - vehicle_coach     (Xe khách đường dài 88x38)
   - vehicle_container (Xe container 92x40)
   - vehicle_supercar  (Siêu xe 62x26)
   - vehicle_ev        (Xe điện thông minh 56x28)
3. New Station Services (Top-Down 60 deg):
   - Tire & Oil Garage (bld_tire_garage_01.png, bld_tire_garage_locked_01.png, fx_wrench_01.png, ui_icon_garage_0.png)
   - EV Supercharger Station (bld_ev_station_01.png, bld_ev_station_locked_01.png, fx_ev_bolt_01.png, ui_icon_ev_0.png)
   - Vertical top-down EV cars (vehicle_ev_park_01_up.png, vehicle_ev_park_02_up.png)
"""
import math
import random
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SPRITES = ROOT / "assets/sprites"

OUT = (34, 36, 52, 255)
OUT_SOFT = (58, 62, 82, 255)
CLEAR = (0, 0, 0, 0)
SHADOW = (28, 30, 44, 92)
WHITE = (240, 244, 250, 255)
WHITE_S = (196, 204, 218, 255)
GLASS_D = (62, 92, 126, 255)
GLASS_M = (114, 162, 200, 255)
GLASS_H = (188, 226, 248, 255)
TIRE = (36, 38, 46, 255)
TIRE_H = (74, 78, 92, 255)
YELLOW = (248, 206, 56, 255)
YELLOW_D = (198, 146, 26, 255)
CYAN_H = (128, 248, 242, 255)
CYAN_M = (44, 204, 212, 255)
CYAN_D = (24, 132, 152, 255)
GREEN_HI = (126, 236, 132, 255)
GREEN_M = (54, 178, 86, 255)
GREEN_D = (30, 114, 58, 255)
ORANGE_H = (255, 168, 72, 255)
ORANGE_M = (236, 114, 32, 255)
ORANGE_D = (182, 72, 22, 255)
RED_H = (244, 92, 82, 255)
RED_M = (212, 54, 46, 255)
RED_D = (146, 34, 32, 255)


def new_img(w: int, h: int, bg=CLEAR) -> Image.Image:
    return Image.new("RGBA", (w, h), bg)


def save_sprite(im: Image.Image, rel: str) -> None:
    out = SPRITES / rel
    out.parent.mkdir(parents=True, exist_ok=True)
    im.save(out, "PNG")


def rect(im: Image.Image, x0: int, y0: int, x1: int, y1: int, col: tuple) -> None:
    ImageDraw.Draw(im).rectangle([x0, y0, x1, y1], fill=col)


def box(im: Image.Image, x0: int, y0: int, x1: int, y1: int, fill: tuple, outline=OUT) -> None:
    ImageDraw.Draw(im).rectangle([x0, y0, x1, y1], fill=fill, outline=outline)


def px(im: Image.Image, x: int, y: int, col: tuple) -> None:
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), col)


def line(im: Image.Image, x0: int, y0: int, x1: int, y1: int, col: tuple) -> None:
    ImageDraw.Draw(im).line([x0, y0, x1, y1], fill=col)


def ellipse(im: Image.Image, x0: int, y0: int, x1: int, y1: int, fill: tuple, outline=None) -> None:
    ImageDraw.Draw(im).ellipse([x0, y0, x1, y1], fill=fill, outline=outline)


MINI_FONT = {
    "A": [".#.", "#.#", "###", "#.#", "#.#"],
    "C": [".##", "#..", "#..", "#..", ".##"],
    "D": ["##.", "#.#", "#.#", "#.#", "##."],
    "E": ["###", "#..", "##.", "#..", "###"],
    "G": [".##", "#..", "#.#", "#.#", ".##"],
    "H": ["#.#", "#.#", "###", "#.#", "#.#"],
    "I": ["###", ".#.", ".#.", ".#.", "###"],
    "L": ["#..", "#..", "#..", "#..", "###"],
    "M": ["#.#", "###", "###", "#.#", "#.#"],
    "N": ["#.#", "###", "###", "#.#", "#.#"],
    "O": [".#.", "#.#", "#.#", "#.#", ".#."],
    "P": ["##.", "#.#", "##.", "#..", "#.."],
    "Q": [".#.", "#.#", "#.#", ".##", "..#"],
    "R": ["##.", "#.#", "##.", "#.#", "#.#"],
    "S": [".##", "#..", ".#.", "..#", "##."],
    "T": ["###", ".#.", ".#.", ".#.", ".#."],
    "U": ["#.#", "#.#", "#.#", "#.#", "###"],
    "V": ["#.#", "#.#", "#.#", ".#.", ".#."],
    "X": ["#.#", "#.#", ".#.", "#.#", "#.#"],
    "1": [".#.", "##.", ".#.", ".#.", "###"],
    " ": ["...", "...", "...", "...", "..."],
}


def draw_mini_text(im: Image.Image, x: int, y: int, text: str, col: tuple) -> None:
    cx = x
    for ch in text:
        rows = MINI_FONT.get(ch.upper(), MINI_FONT[" "])
        for ry, rstr in enumerate(rows):
            for rx, b in enumerate(rstr):
                if b == "#":
                    px(im, cx + rx, y + ry, col)
        cx += 4 if ch != " " else 3


# =============================================================================
# 1. 5 DISTINCT BRANCH THEMES (560x270 Plaza + Themed Canopy Roof)
# =============================================================================
BRANCH_THEMES = {
    "branch_village": {
        "asphalt_m": (84, 86, 98, 255),
        "asphalt_d": (68, 70, 82, 255),
        "asphalt_h": (98, 100, 112, 255),
        "sidewalk_h": (228, 214, 188, 255),
        "sidewalk_m": (212, 196, 168, 255),
        "sidewalk_d": (176, 160, 134, 255),
        "curb_front": (146, 136, 122, 255),
        "grass_d": (38, 92, 54, 255),
        "grass_m": (58, 134, 66, 255),
        "grass_h": (98, 178, 78, 255),
        "grass_hi": (144, 208, 96, 255),
        "trail": (184, 140, 96, 255),
        "trail_d": (148, 108, 72, 255),
        "gate_fill": (178, 132, 86, 255),
        "gate_post": (128, 86, 52, 255),
        "gate_text": "LANG QUE",
        "tree_style": "forest",
        "roof_main": (222, 224, 232, 255),
        "roof_shade": (196, 200, 212, 255),
        "trim_main": (32, 88, 196, 255),
        "trim_hi": (74, 138, 232, 255),
        "trim_dark": (20, 56, 132, 255),
        "accent": (236, 114, 32, 255),
        "accent_hi": (255, 168, 72, 255),
        "solar_panels": False,
    },
    "branch_town": {
        "asphalt_m": (82, 82, 92, 255),
        "asphalt_d": (66, 66, 76, 255),
        "asphalt_h": (96, 96, 108, 255),
        "sidewalk_h": (224, 184, 154, 255),
        "sidewalk_m": (202, 152, 122, 255),
        "sidewalk_d": (162, 114, 88, 255),
        "curb_front": (136, 94, 72, 255),
        "grass_d": (46, 98, 56, 255),
        "grass_m": (72, 142, 74, 255),
        "grass_h": (112, 182, 90, 255),
        "grass_hi": (156, 212, 112, 255),
        "trail": (194, 144, 114, 255),
        "trail_d": (154, 108, 82, 255),
        "gate_fill": (198, 74, 58, 255),
        "gate_post": (136, 44, 38, 255),
        "gate_text": "THI TRAN",
        "tree_style": "hedge",
        "roof_main": (234, 224, 210, 255),
        "roof_shade": (208, 194, 178, 255),
        "trim_main": (204, 58, 48, 255),
        "trim_hi": (242, 96, 78, 255),
        "trim_dark": (142, 34, 32, 255),
        "accent": (246, 194, 52, 255),
        "accent_hi": (255, 228, 112, 255),
        "solar_panels": False,
    },
    "branch_highway": {
        "asphalt_m": (74, 78, 88, 255),
        "asphalt_d": (58, 62, 72, 255),
        "asphalt_h": (92, 96, 108, 255),
        "sidewalk_h": (202, 206, 212, 255),
        "sidewalk_m": (176, 182, 190, 255),
        "sidewalk_d": (140, 146, 156, 255),
        "curb_front": (118, 124, 134, 255),
        "grass_d": (56, 86, 52, 255),
        "grass_m": (82, 116, 64, 255),
        "grass_h": (118, 148, 80, 255),
        "grass_hi": (152, 180, 102, 255),
        "trail": (132, 136, 146, 255),
        "trail_d": (98, 102, 114, 255),
        "gate_fill": (36, 96, 168, 255),
        "gate_post": (94, 102, 116, 255),
        "gate_text": "QL 1A",
        "tree_style": "pine",
        "roof_main": (196, 204, 214, 255),
        "roof_shade": (166, 174, 188, 255),
        "trim_main": (232, 114, 28, 255),
        "trim_hi": (255, 164, 68, 255),
        "trim_dark": (168, 68, 18, 255),
        "accent": (36, 98, 188, 255),
        "accent_hi": (88, 154, 238, 255),
        "solar_panels": False,
    },
    "branch_downtown": {
        "asphalt_m": (62, 66, 82, 255),
        "asphalt_d": (48, 52, 66, 255),
        "asphalt_h": (78, 84, 102, 255),
        "sidewalk_h": (194, 204, 222, 255),
        "sidewalk_m": (158, 170, 192, 255),
        "sidewalk_d": (122, 134, 156, 255),
        "curb_front": (96, 106, 128, 255),
        "grass_d": (36, 56, 74, 255),
        "grass_m": (52, 82, 104, 255),
        "grass_h": (76, 116, 142, 255),
        "grass_hi": (118, 166, 194, 255),
        "trail": (140, 150, 172, 255),
        "trail_d": (106, 116, 138, 255),
        "gate_fill": (44, 52, 78, 255),
        "gate_post": (224, 178, 54, 255),
        "gate_text": "TRUNG TAM",
        "tree_style": "metro",
        "roof_main": (216, 224, 238, 255),
        "roof_shade": (182, 192, 212, 255),
        "trim_main": (38, 48, 82, 255),
        "trim_hi": (72, 92, 142, 255),
        "trim_dark": (24, 30, 54, 255),
        "accent": (244, 196, 56, 255),
        "accent_hi": (255, 234, 126, 255),
        "solar_panels": False,
    },
    "branch_ecoport": {
        "asphalt_m": (70, 82, 92, 255),
        "asphalt_d": (56, 68, 78, 255),
        "asphalt_h": (86, 100, 112, 255),
        "sidewalk_h": (214, 238, 228, 255),
        "sidewalk_m": (184, 218, 206, 255),
        "sidewalk_d": (144, 182, 170, 255),
        "curb_front": (110, 148, 138, 255),
        "grass_d": (24, 104, 86, 255),
        "grass_m": (42, 150, 116, 255),
        "grass_h": (78, 196, 148, 255),
        "grass_hi": (132, 236, 186, 255),
        "trail": (166, 214, 198, 255),
        "trail_d": (122, 174, 158, 255),
        "gate_fill": (34, 148, 126, 255),
        "gate_post": (24, 96, 86, 255),
        "gate_text": "CANG XANH",
        "tree_style": "palm",
        "roof_main": (224, 242, 238, 255),
        "roof_shade": (192, 218, 214, 255),
        "trim_main": (28, 158, 124, 255),
        "trim_hi": (72, 216, 168, 255),
        "trim_dark": (18, 104, 82, 255),
        "accent": (46, 206, 220, 255),
        "accent_hi": (146, 248, 246, 255),
        "solar_panels": True,
    },
}


def generate_branch_plaza(branch_id: str, cfg: dict) -> Image.Image:
    """
    Full-vertical mobile portrait plaza (560x540) placed at y = -135 in StationView:
      - Upper backdrop (img y = 0..135  => world y = -135..0): rich branch-specific horizon
        (village rice paddies & hills / town rooftops / highway mountain viaduct /
        downtown skyscrapers / eco-port turquoise harbor & wind turbines) — ZERO flat color bars!
      - Core playable plaza (img y = 135..405 => world y = 0..270): exact station coordinates!
      - Lower foreground boulevard (img y = 405..540 => world y = 270..405): multi-lane avenue,
        curb, opposite sidewalk with trees, streetlamps & benches — 100% full-bleed on tall 20:9 phones!
    """
    random.seed(hash(branch_id) & 0xFFFF)
    W, H = 560, 540
    Y0 = 135  # Offset so world y=0 maps to image y=135
    im = new_img(W, H, cfg["asphalt_m"])
    d = ImageDraw.Draw(im)

    # -------------------------------------------------------------------------
    # A. FULL-SCREEN UPPER BACKDROP (img y = 0..135, world y = -135..0)
    # -------------------------------------------------------------------------
    rect(im, 0, 0, W - 1, Y0 + 54, cfg["grass_m"])
    if branch_id == "branch_village":
        # Lush terraced rice paddies + distant village houses + dirt lane connecting to gate!
        for py in range(0, Y0, 18):
            col_p = (74, 152, 72, 255) if (py // 18) % 2 == 0 else (92, 170, 78, 255)
            rect(im, 0, py, W - 1, py + 17, col_p)
            line(im, 0, py + 17, W - 1, py + 17, (52, 114, 58, 255))
        # Winding stream on right + rice field bunds
        for bx in range(36, W, 88):
            if 116 <= bx <= 192:
                continue
            rect(im, bx, 0, bx + 4, Y0, (124, 96, 66, 255))
        # Cozy red-tile countryside cottages nestled above the treeline
        for hx in (42, 238, 356, 468):
            box(im, hx, 56, hx + 44, 102, (232, 218, 186, 255), OUT)
            d.polygon([(hx - 5, 62), (hx + 22, 36), (hx + 49, 62)], fill=RED_M, outline=OUT)
            d.polygon([(hx - 1, 60), (hx + 22, 40), (hx + 45, 60)], fill=RED_H)
            box(im, hx + 16, 78, hx + 28, 102, (128, 82, 48, 255), OUT)
            box(im, hx + 5, 72, hx + 13, 82, GLASS_M, OUT)
            box(im, hx + 31, 72, hx + 39, 82, GLASS_M, OUT)
        # Village dirt road extending smoothly upward from trail gate (x=128..178)
        rect(im, 128, 0, 178, Y0 + 10, cfg["trail"])
        line(im, 128, 0, 128, Y0 + 10, cfg["trail_d"])
        line(im, 178, 0, 178, Y0 + 10, cfg["trail_d"])
        for _ in range(90):
            px(im, random.randint(0, W - 1), random.randint(0, Y0), cfg["grass_hi"])

    elif branch_id == "branch_town":
        # Terracotta town avenue + rows of Vietnamese shophouses with balconies & tiled roofs
        rect(im, 0, 0, W - 1, Y0, cfg["sidewalk_m"])
        for gy in range(0, Y0, 16):
            line(im, 0, gy, W - 1, gy, cfg["sidewalk_d"])
        for gx in range(0, W, 16):
            line(im, gx, 0, gx, Y0, cfg["sidewalk_d"])
        # Town street connecting to gate
        rect(im, 122, 0, 184, Y0 + 10, cfg["asphalt_m"])
        for dy in range(6, Y0, 16):
            rect(im, 152, dy, 154, dy + 8, WHITE)
        # Rows of warm town houses on left & right of street
        for hx in (12, 66, 202, 260, 318, 376, 434, 492):
            w_h = 46
            col_wall = (242, 224, 186, 255) if (hx // 50) % 2 == 0 else (232, 202, 168, 255)
            col_roof = RED_M if (hx // 50) % 2 == 0 else ORANGE_D
            box(im, hx, 24, hx + w_h, 114, col_wall, OUT)
            box(im, hx - 2, 16, hx + w_h + 2, 46, col_roof, OUT)
            for ry in range(22, 44, 6):
                line(im, hx, ry, hx + w_h, ry, RED_D)
            for wx in (hx + 6, hx + 26):
                box(im, wx, 56, wx + 14, 72, GLASS_M, OUT)
                box(im, wx, 82, wx + 14, 98, GLASS_M, OUT)
                rect(im, wx + 1, 57, wx + 6, 61, GLASS_H)

    elif branch_id == "branch_highway":
        # Multi-lane National Highway 1A expressway running across upper screen + mountain ridge!
        # Distant hills (y=0..46)
        rect(im, 0, 0, W - 1, 52, (98, 128, 86, 255))
        for mx in range(-20, W + 40, 90):
            d.polygon([(mx, 54), (mx + 50, 8), (mx + 105, 54)], fill=(72, 102, 68, 255), outline=OUT)
            d.polygon([(mx + 14, 54), (mx + 50, 16), (mx + 86, 54)], fill=(86, 118, 76, 255))
        # Upper 4-lane expressway concrete deck (y=48..112)
        box(im, 0, 48, W - 1, 112, (66, 70, 82, 255), OUT)
        rect(im, 0, 50, W - 1, 54, (148, 154, 166, 255))
        rect(im, 0, 106, W - 1, 110, (148, 154, 166, 255))
        # Double yellow median + white dashed lanes
        rect(im, 0, 78, W - 1, 79, YELLOW)
        rect(im, 0, 81, W - 1, 82, YELLOW)
        for dx in range(6, W, 22):
            rect(im, dx, 64, dx + 11, 66, WHITE)
            rect(im, dx, 94, dx + 11, 96, WHITE)
        # Highway off-ramp curving down into gate (x=126..180)
        rect(im, 126, 98, 180, Y0 + 12, (74, 78, 88, 255))
        line(im, 126, 104, 126, Y0 + 12, WHITE)
        line(im, 180, 104, 180, Y0 + 12, WHITE)
        # Green overhead highway gantry sign
        box(im, 260, 32, 396, 56, (28, 122, 72, 255), OUT)
        rect(im, 262, 34, 394, 36, WHITE)
        draw_mini_text(im, 286, 42, "QUOC LO 1A", WHITE)

    elif branch_id == "branch_downtown":
        # Sleek metropolitan avenue + towering illuminated glass skyscrapers (y=0..135)
        rect(im, 0, 0, W - 1, Y0, (44, 52, 68, 255))
        # Upper cross-street boulevard (y=96..134)
        rect(im, 0, 96, W - 1, Y0, (58, 62, 78, 255))
        for dx in range(8, W, 20):
            rect(im, dx, 114, dx + 10, 116, YELLOW)
        # Tall skyscraper blocks across top (y=0..104)
        bldg_specs = [
            (6, 4, 62, 102, (52, 68, 96, 255)),
            (72, 14, 122, 102, (64, 78, 108, 255)),
            (188, 2, 254, 102, (46, 62, 92, 255)),
            (260, 12, 324, 102, (58, 76, 106, 255)),
            (330, 0, 404, 102, (44, 58, 86, 255)),
            (410, 10, 474, 102, (62, 78, 110, 255)),
            (480, 4, 552, 102, (48, 66, 94, 255)),
        ]
        for bx0, by0, bx1, by1, bcol in bldg_specs:
            box(im, bx0, by0, bx1, by1, bcol, OUT)
            rect(im, bx0 + 2, by0 + 2, bx1 - 2, by0 + 5, YELLOW)
            for wy in range(by0 + 10, by1 - 8, 10):
                for wx in range(bx0 + 6, bx1 - 8, 12):
                    wcol = (255, 232, 138, 255) if (wx + wy) % 5 == 0 else GLASS_M
                    rect(im, wx, wy, wx + 7, wy + 5, wcol)
        # Central downtown avenue joining the gate
        rect(im, 126, 0, 182, Y0 + 10, (62, 66, 82, 255))
        for dy in range(6, Y0, 16):
            rect(im, 153, dy, 155, dy + 8, YELLOW)

    elif branch_id == "branch_ecoport":
        # Sparkling turquoise ocean bay + coastal promenade + solar array & wind turbines!
        rect(im, 0, 0, W - 1, 78, (34, 136, 158, 255))
        for wy in range(6, 74, 10):
            for wx in range((wy * 7) % 28, W, 38):
                rect(im, wx, wy, wx + 14, wy + 2, (98, 212, 224, 255))
        # White seawall & coastal bike promenade (y=76..135)
        box(im, 0, 76, W - 1, 86, WHITE, OUT)
        rect(im, 0, 86, W - 1, Y0, (176, 216, 202, 255))
        # Eco solar farm panels along promenade
        for sx in (18, 64, 212, 266, 390, 444, 498):
            box(im, sx, 94, sx + 38, 122, (26, 62, 122, 255), OUT)
            for gx in range(sx + 9, sx + 38, 9):
                line(im, gx, 95, gx, 121, CYAN_M)
            line(im, sx + 1, 108, sx + 37, 108, CYAN_M)
        # Clean spinning-style white wind turbines on coastal piers
        for tx in (94, 336, 486):
            box(im, tx - 2, 18, tx + 2, 76, WHITE, OUT)
            d.line([(tx, 20), (tx - 18, 8)], fill=WHITE, width=3)
            d.line([(tx, 20), (tx + 18, 12)], fill=WHITE, width=3)
            d.line([(tx, 20), (tx, 42)], fill=WHITE, width=3)
            ellipse(im, tx - 3, 17, tx + 3, 23, CYAN_H, OUT)
        rect(im, 128, 78, 178, Y0 + 10, cfg["trail"])

    # -------------------------------------------------------------------------
    # B. CORE PLAYABLE STATION PLAZA (img y = Y0..Y0+270 => world y = 0..270)
    # -------------------------------------------------------------------------
    # 1. Asphalt texture patches across playable ground + lower boulevard
    for _ in range(560):
        ax = random.randint(0, W - 5)
        ay = random.randint(Y0 + 44, H - 5)
        aw = random.randint(2, 8)
        ah = random.randint(2, 5)
        col = cfg["asphalt_d"] if random.random() < 0.55 else cfg["asphalt_h"]
        rect(im, ax, ay, ax + aw, ay + ah, col)

    # 2. Top border band of core plaza (world y = 0..54)
    rect(im, 0, Y0, W - 1, Y0 + 54, cfg["grass_m"])
    for _ in range(140):
        px(im, random.randint(0, W - 1), random.randint(Y0, Y0 + 52), cfg["grass_h"])

    # Top trail / entrance road (x = 128..178)
    rect(im, 128, Y0, 178, Y0 + 62, cfg["trail"])
    line(im, 128, Y0, 128, Y0 + 62, cfg["trail_d"])
    line(im, 178, Y0, 178, Y0 + 62, cfg["trail_d"])

    # Tree / skyline border along world y = 0..50
    tree_xs = [12, 38, 66, 94, 114, 194, 224, 254, 284, 314, 344, 374, 404, 434, 464, 494, 524, 548]
    tstyle = cfg["tree_style"]
    for i_t, tx in enumerate(tree_xs):
        jy = Y0 + (i_t % 3) * 2
        if tstyle == "metro":
            box(im, tx - 11, 2 + jy, tx + 11, 48 + Y0, cfg["grass_d"], OUT)
            rect(im, tx - 9, 4 + jy, tx + 9, 44 + Y0, cfg["grass_m"])
            for wy in range(8 + jy, 40 + Y0, 8):
                rect(im, tx - 7, wy, tx - 2, wy + 4, GLASS_H if (i_t + wy) % 2 == 0 else GLASS_M)
                rect(im, tx + 2, wy, tx + 7, wy + 4, GLASS_M)
            rect(im, tx - 11, 2 + jy, tx + 11, 4 + jy, cfg["accent"])
        elif tstyle == "pine":
            box(im, tx - 3, 36 + jy, tx + 3, 49 + Y0, (108, 72, 48, 255), OUT)
            d.polygon([(tx, 3 + jy), (tx - 11, 38 + jy), (tx + 11, 38 + jy)], fill=cfg["grass_d"], outline=OUT)
            d.polygon([(tx, 6 + jy), (tx - 8, 34 + jy), (tx + 8, 34 + jy)], fill=cfg["grass_m"])
            d.polygon([(tx - 1, 9 + jy), (tx - 5, 24 + jy), (tx + 3, 24 + jy)], fill=cfg["grass_h"])
        elif tstyle == "palm":
            box(im, tx - 3, 26 + jy, tx + 3, 49 + Y0, (142, 98, 62, 255), OUT)
            for dx_f, dy_f in [(-12, -4), (12, -4), (-10, 4), (10, 4), (0, -9)]:
                ellipse(im, tx + dx_f - 7, 22 + jy + dy_f - 5, tx + dx_f + 7, 22 + jy + dy_f + 5, cfg["grass_d"], OUT)
                ellipse(im, tx + dx_f - 5, 22 + jy + dy_f - 3, tx + dx_f + 5, 22 + jy + dy_f + 3, cfg["grass_h"])
            ellipse(im, tx - 3, 18 + jy, tx + 3, 24 + jy, cfg["grass_hi"])
        elif tstyle == "hedge":
            box(im, tx - 12, 16 + jy, tx + 12, 44 + Y0, cfg["grass_d"], OUT)
            rect(im, tx - 10, 18 + jy, tx + 10, 40 + Y0, cfg["grass_m"])
            rect(im, tx - 8, 20 + jy, tx + 6, 28 + jy, cfg["grass_h"])
            if i_t % 2 == 0:
                ellipse(im, tx - 5, 24 + jy, tx - 1, 28 + jy, YELLOW)
                ellipse(im, tx + 3, 28 + jy, tx + 7, 32 + jy, RED_H)
        else:
            box(im, tx - 5, 34 + jy, tx + 5, 50 + Y0, (122, 76, 52, 255), OUT)
            for pcx, pcy, r in [(tx - 10, 14 + jy, 13), (tx + 10, 16 + jy, 13), (tx, 6 + jy, 15), (tx - 6, 24 + jy, 12), (tx + 7, 24 + jy, 12)]:
                ellipse(im, pcx - r, pcy - r, pcx + r, pcy + r, cfg["grass_d"], OUT)
            for pcx, pcy, r in [(tx - 10, 14 + jy, 11), (tx + 10, 16 + jy, 11), (tx, 6 + jy, 13), (tx - 6, 24 + jy, 10), (tx + 7, 24 + jy, 10)]:
                ellipse(im, pcx - r, pcy - r, pcx + r, pcy + r, cfg["grass_m"])
            for pcx, pcy, r in [(tx - 8, 9 + jy, 8), (tx + 4, 6 + jy, 8)]:
                ellipse(im, pcx - r, pcy - r, pcx + r, pcy + r, cfg["grass_h"])

    # Fence / guardrail along world y = 48..57
    if branch_id == "branch_highway":
        for fx in range(0, W, 12):
            if 124 <= fx <= 180:
                continue
            col_b = YELLOW if (fx // 12) % 2 == 0 else OUT
            box(im, fx, Y0 + 50, fx + 11, Y0 + 56, col_b, OUT)
    else:
        for fx in range(0, W, 10):
            if 126 <= fx <= 178:
                continue
            box(im, fx, Y0 + 48, fx + 2, Y0 + 57, OUT_SOFT, OUT)
        line(im, 0, Y0 + 50, 126, Y0 + 50, OUT)
        line(im, 0, Y0 + 54, 126, Y0 + 54, OUT_SOFT)
        line(im, 180, Y0 + 50, W - 1, Y0 + 50, OUT)
        line(im, 180, Y0 + 54, W - 1, Y0 + 54, OUT_SOFT)

    # Entrance Gate Arch over trail (x = 118..188)
    box(im, 124, Y0 + 14, 130, Y0 + 58, cfg["gate_post"], OUT)
    box(im, 176, Y0 + 14, 182, Y0 + 58, cfg["gate_post"], OUT)
    box(im, 118, Y0 + 12, 188, Y0 + 30, cfg["gate_fill"], OUT)
    rect(im, 120, Y0 + 14, 186, Y0 + 17, cfg["sidewalk_h"])
    txt = cfg["gate_text"]
    tw = len(txt) * 4
    draw_mini_text(im, 153 - tw // 2, Y0 + 19, txt, WHITE if branch_id in ("branch_highway", "branch_downtown", "branch_town", "branch_ecoport") else OUT)

    # 3. Raised Sidewalk Plazas
    def draw_sidewalk(x0: int, y0: int, x1: int, y1: int) -> None:
        rect(im, x0 + 2, y1 + 1, x1 + 2, y1 + 5, SHADOW)
        box(im, x0, y0, x1, y1 - 4, cfg["sidewalk_m"], OUT)
        rect(im, x0 + 1, y0 + 1, x1 - 1, y0 + 3, cfg["sidewalk_h"])
        for gx in range(x0 + 16, x1, 16):
            line(im, gx, y0 + 1, gx, y1 - 5, cfg["sidewalk_d"])
        for gy in range(y0 + 16, y1 - 4, 16):
            line(im, x0 + 1, gy, x1 - 1, gy, cfg["sidewalk_d"])
        box(im, x0, y1 - 4, x1, y1, cfg["curb_front"], OUT)
        line(im, x0 + 1, y1 - 4, x1 - 1, y1 - 4, cfg["sidewalk_h"])

    draw_sidewalk(2, Y0 + 58, 122, Y0 + 114)
    draw_sidewalk(182, Y0 + 58, 250, Y0 + 190)
    draw_sidewalk(248, Y0 + 58, 454, Y0 + 164)
    draw_sidewalk(462, Y0 + 58, 554, Y0 + 112)

    # 4. Zebra Crosswalk (world y = 82..108)
    for zx in range(128, 178, 8):
        rect(im, zx, Y0 + 82, zx + 4, Y0 + 108, WHITE)
        rect(im, zx, Y0 + 106, zx + 4, Y0 + 108, WHITE_S)

    # 5. Left Parking Lot Stalls (6 bays)
    line(im, 4, Y0 + 118, 118, Y0 + 118, WHITE)
    for px_line in [4, 42, 80, 118]:
        line(im, px_line, Y0 + 118, px_line, Y0 + 184, WHITE)
    for pbx in [56, 94]:
        box(im, pbx, Y0 + 144, pbx + 10, Y0 + 156, WHITE, cfg["asphalt_d"])
        draw_mini_text(im, pbx + 4, Y0 + 148, "P", cfg["asphalt_d"])
    for px_line in [4, 42, 80, 118]:
        line(im, px_line, Y0 + 224, px_line, Y0 + 268, WHITE)
    line(im, 4, Y0 + 224, 118, Y0 + 224, WHITE)

    # 6. Bottom Road Markings (world y = 246)
    line(im, 148, Y0 + 246, 148, Y0 + 268, WHITE)
    dash_col = YELLOW if branch_id == "branch_highway" else WHITE
    for dx in range(148, W - 4, 14):
        rect(im, dx, Y0 + 245, min(W - 2, dx + 8), Y0 + 247, dash_col)

    # Car wash exit arrow
    rect(im, 413, Y0 + 172, 415, Y0 + 179, WHITE)
    d.polygon([(414, Y0 + 183), (409, Y0 + 178), (419, Y0 + 178)], fill=WHITE)

    # EV Charging Bay Asphalt Markings
    ev_line_col = CYAN_M if branch_id == "branch_ecoport" else GREEN_HI
    line(im, 468, Y0 + 118, 548, Y0 + 118, ev_line_col)
    for ex in [468, 508, 548]:
        line(im, ex, Y0 + 118, ex, Y0 + 184, ev_line_col)
    for ecx in [482, 522]:
        box(im, ecx, Y0 + 146, ecx + 12, Y0 + 158, (28, 66, 74, 255), ev_line_col)
        draw_mini_text(im, ecx + 2, Y0 + 150, "EV", CYAN_H)

    # Bus stop shelter & ticket kiosks
    box(im, 6, Y0 + 54, 58, Y0 + 92, GLASS_M, OUT)
    box(im, 4, Y0 + 50, 60, Y0 + 72, cfg["gate_fill"], OUT)
    rect(im, 6, Y0 + 52, 58, Y0 + 56, cfg["sidewalk_h"])
    for kmx in [68, 94]:
        box(im, kmx, Y0 + 58, kmx + 12, Y0 + 82, cfg["trim_main"], OUT)
        rect(im, kmx + 2, Y0 + 60, kmx + 10, Y0 + 66, WHITE)

    if branch_id == "branch_ecoport":
        line(im, 250, Y0 + 160, 452, Y0 + 160, CYAN_H)
        line(im, 464, Y0 + 108, 552, Y0 + 108, CYAN_H)

    # -------------------------------------------------------------------------
    # C. FULL-SCREEN LOWER FOREGROUND BOULEVARD (img y = Y0+270..540)
    # -------------------------------------------------------------------------
    # Lower opposing traffic lane + solid double yellow divider + roadside park sidewalk!
    rect(im, 0, Y0 + 270, W - 1, Y0 + 271, YELLOW)
    rect(im, 0, Y0 + 273, W - 1, Y0 + 274, YELLOW)
    # Opposing lane dashed white center stripe
    for dx in range(12, W - 4, 18):
        rect(im, dx, Y0 + 294, min(W - 2, dx + 9), Y0 + 296, WHITE)
    # White roadside edge line
    rect(im, 0, Y0 + 314, W - 1, Y0 + 315, WHITE_S)
    # Opposite-side pedestrian sidewalk & lush roadside greenery strip (img y = 452..540)
    draw_sidewalk(0, Y0 + 318, W - 1, Y0 + 354)
    # Park greenery & boulevard trees along very bottom edge (img y = 490..540)
    rect(im, 0, Y0 + 355, W - 1, H - 1, cfg["grass_m"])
    for _ in range(110):
        px(im, random.randint(0, W - 1), random.randint(Y0 + 356, H - 1), cfg["grass_h"])
    for bx in range(28, W, 68):
        # Cozy park bench & streetlamp along lower boulevard sidewalk
        box(im, bx, Y0 + 324, bx + 22, Y0 + 334, cfg["gate_fill"], OUT)
        rect(im, bx + 2, Y0 + 326, bx + 20, Y0 + 328, cfg["sidewalk_h"])
        # Boulevard shade bush/tree
        ellipse(im, bx + 32, Y0 + 344, bx + 58, Y0 + 368, cfg["grass_d"], OUT)
        ellipse(im, bx + 35, Y0 + 346, bx + 55, Y0 + 362, cfg["grass_h"])
        # Streetlamp post
        box(im, bx + 26, Y0 + 320, bx + 28, Y0 + 338, OUT_SOFT, OUT)
        ellipse(im, bx + 24, Y0 + 316, bx + 30, Y0 + 322, YELLOW, OUT)

    return im


def generate_branch_roof(branch_id: str, cfg: dict) -> Image.Image:
    """220x132 T-shaped top-down station roof themed per branch."""
    im = new_img(220, 132)
    # Drop shadow
    rect(im, 6, 74, 218, 82, SHADOW)
    rect(im, 68, 124, 166, 130, SHADOW)

    # Outer colored rim (T-shape)
    box(im, 2, 4, 216, 74, cfg["trim_main"], OUT)
    box(im, 64, 68, 164, 124, cfg["trim_main"], OUT)
    rect(im, 66, 66, 162, 76, cfg["trim_main"])
    # Rim highlights & bottom bevel
    rect(im, 4, 6, 214, 8, cfg["trim_hi"])
    rect(im, 4, 71, 64, 73, cfg["trim_dark"])
    rect(im, 164, 71, 214, 73, cfg["trim_dark"])
    rect(im, 66, 121, 162, 123, cfg["trim_dark"])

    # Inner flat rooftop
    box(im, 8, 10, 210, 68, cfg["roof_main"], OUT)
    box(im, 70, 66, 158, 118, cfg["roof_main"], OUT)
    rect(im, 71, 64, 157, 72, cfg["roof_main"])
    rect(im, 10, 12, 208, 15, WHITE)
    rect(im, 10, 64, 70, 67, cfg["roof_shade"])
    rect(im, 158, 64, 208, 67, cfg["roof_shade"])
    rect(im, 72, 114, 156, 117, cfg["roof_shade"])

    # Accent brand stripes on roof
    rect(im, 76, 86, 152, 92, cfg["accent"])
    rect(im, 76, 86, 152, 88, cfg["accent_hi"])

    # Rooftop details: Solar Panels for Eco-Port, HVAC units for others
    if cfg["solar_panels"]:
        for sx in (18, 52, 138, 172):
            box(im, sx, 20, sx + 28, 52, (26, 62, 122, 255), OUT)
            for gx in range(sx + 7, sx + 28, 7):
                line(im, gx, 21, gx, 51, CYAN_M)
            for gy in range(28, 52, 8):
                line(im, sx + 1, gy, sx + 27, gy, CYAN_M)
            rect(im, sx + 2, 22, sx + 10, 24, CYAN_H)
    else:
        for hx in (22, 176):
            box(im, hx, 24, hx + 22, 42, (152, 160, 174, 255), OUT)
            rect(im, hx + 2, 26, hx + 20, 30, (194, 202, 216, 255))
            for vx in range(hx + 4, hx + 20, 3):
                line(im, vx, 32, vx, 40, OUT_SOFT)

    # Rooftop brand nameplate
    box(im, 74, 22, 154, 42, cfg["trim_main"], OUT)
    rect(im, 76, 24, 152, 26, cfg["trim_hi"])
    box(im, 78, 26, 88, 38, cfg["accent"], OUT)
    draw_mini_text(im, 93, 29, cfg["gate_text"][:9], WHITE)

    return im


# =============================================================================
# 2. 4 BRAND-NEW 3/4 VEHICLES (4 run frames + 1 idle frame)
# =============================================================================
# Use reference primary (#c74242) and shade (#85262c) so palette_swap.gdshader works!
REF_PRI = (199, 66, 66, 255)
REF_SHD = (133, 38, 44, 255)
REF_HI = (232, 112, 108, 255)


def draw_wheel(im: Image.Image, cx: int, cy: int, r: int, phase: int) -> None:
    ellipse(im, cx - r, cy - r, cx + r, cy + r, TIRE, OUT)
    ellipse(im, cx - r + 2, cy - r + 2, cx + r - 2, cy + r - 2, TIRE_H)
    spoke_dx = [0, 1, 0, -1][phase % 4]
    px(im, cx + spoke_dx, cy, WHITE)


def gen_coach_bus(frame: int, is_idle: bool) -> Image.Image:
    """88x38 long-haul highway tour bus (Xe Khách Đường Dài)."""
    im = new_img(88, 38)
    bob = 0 if is_idle else (frame % 2)
    ellipse(im, 6, 31, 82, 37, SHADOW)
    # Main tall coach body
    box(im, 4, 8 + bob, 82, 31 + bob, REF_PRI, OUT)
    rect(im, 6, 10 + bob, 80, 12 + bob, REF_HI)
    rect(im, 6, 25 + bob, 80, 30 + bob, REF_SHD)
    # White swoosh stripe along side
    rect(im, 6, 22 + bob, 78, 24 + bob, WHITE)
    # Rooftop AC pod
    box(im, 26, 4 + bob, 56, 9 + bob, WHITE, OUT)
    rect(im, 28, 6 + bob, 54, 7 + bob, WHITE_S)
    # Panoramic passenger windows + front windshield
    for wx in range(10, 62, 11):
        box(im, wx, 13 + bob, wx + 8, 20 + bob, GLASS_M, OUT)
        line(im, wx + 1, 14 + bob, wx + 4, 14 + bob, GLASS_H)
    box(im, 66, 12 + bob, 81, 21 + bob, GLASS_M, OUT)
    line(im, 68, 13 + bob, 78, 13 + bob, GLASS_H)
    # Headlights & tail lights
    rect(im, 80, 24 + bob, 83, 28 + bob, YELLOW)
    rect(im, 3, 23 + bob, 5, 28 + bob, RED_H)
    # Luggage door seams
    for lx in (28, 42, 56):
        line(im, lx, 25 + bob, lx, 30 + bob, OUT)
    # Twin wheels
    draw_wheel(im, 20, 31, 5, frame)
    draw_wheel(im, 66, 31, 5, frame)
    return im


def gen_container_truck(frame: int, is_idle: bool) -> Image.Image:
    """92x40 heavy shipping container truck (Xe Container)."""
    im = new_img(92, 40)
    bob = 0 if is_idle else (frame % 2)
    ellipse(im, 4, 33, 88, 39, SHADOW)
    # Big ribbed shipping container trailer (left x=4..60)
    box(im, 4, 6 + bob, 60, 29 + bob, REF_PRI, OUT)
    rect(im, 6, 8 + bob, 58, 10 + bob, REF_HI)
    rect(im, 6, 25 + bob, 58, 28 + bob, REF_SHD)
    for rx in range(10, 58, 6):
        line(im, rx, 9 + bob, rx, 27 + bob, REF_SHD)
        line(im, rx + 1, 9 + bob, rx + 1, 27 + bob, REF_HI)
    # Chassis rail connecting trailer & cab
    box(im, 6, 29 + bob, 84, 33 + bob, OUT_SOFT, OUT)
    # Heavy tractor cab (right x=63..86)
    box(im, 63, 12 + bob, 85, 31 + bob, WHITE, OUT)
    rect(im, 65, 14 + bob, 83, 16 + bob, WHITE)
    rect(im, 65, 25 + bob, 84, 30 + bob, WHITE_S)
    # Cab windshield + orange visor
    box(im, 72, 15 + bob, 84, 22 + bob, GLASS_M, OUT)
    line(im, 74, 16 + bob, 81, 16 + bob, GLASS_H)
    rect(im, 65, 23 + bob, 84, 24 + bob, ORANGE_M)
    # Chrome exhaust stack
    box(im, 60, 8 + bob, 63, 28 + bob, WHITE_S, OUT)
    # Headlight & grille
    rect(im, 84, 25 + bob, 87, 29 + bob, YELLOW)
    # Heavy 3-axle wheels
    draw_wheel(im, 15, 33, 5, frame)
    draw_wheel(im, 27, 33, 5, frame)
    draw_wheel(im, 74, 33, 5, frame)
    return im


def gen_supercar(frame: int, is_idle: bool) -> Image.Image:
    """62x26 low-slung luxury sports supercar (Siêu Xe)."""
    im = new_img(62, 26)
    bob = 0 if is_idle else (frame % 2)
    ellipse(im, 4, 20, 58, 25, SHADOW)
    # Rear GT spoiler wing
    box(im, 4, 8 + bob, 11, 12 + bob, OUT_SOFT, OUT)
    line(im, 7, 12 + bob, 7, 15 + bob, OUT)
    # Sleek wedge body
    d = ImageDraw.Draw(im)
    d.polygon([
        (6, 13 + bob), (22, 11 + bob), (38, 11 + bob),
        (56, 15 + bob), (58, 20 + bob), (6, 20 + bob)
    ], fill=REF_PRI, outline=OUT)
    rect(im, 10, 17 + bob, 55, 19 + bob, REF_SHD)
    # Gold racing accent stripe
    line(im, 10, 15 + bob, 54, 16 + bob, YELLOW)
    # Aerodynamic cockpit canopy
    d.polygon([(20, 12 + bob), (28, 7 + bob), (42, 8 + bob), (48, 13 + bob)], fill=GLASS_D, outline=OUT)
    d.polygon([(23, 11 + bob), (29, 8 + bob), (40, 9 + bob), (44, 12 + bob)], fill=GLASS_H)
    # Side air intake
    rect(im, 18, 15 + bob, 24, 18 + bob, OUT)
    # Glowing LED headlights & red tail bar
    rect(im, 54, 16 + bob, 58, 18 + bob, CYAN_H)
    rect(im, 5, 15 + bob, 8, 17 + bob, RED_H)
    # Sport alloy wheels
    draw_wheel(im, 16, 20, 4, frame)
    draw_wheel(im, 46, 20, 4, frame)
    return im


def gen_ev_car(frame: int, is_idle: bool) -> Image.Image:
    """56x28 futuristic aerodynamic smart EV sedan (Xe Điện Thông Minh)."""
    im = new_img(56, 28)
    bob = 0 if is_idle else (frame % 2)
    ellipse(im, 4, 21, 52, 27, SHADOW)
    # Smooth rounded EV chassis
    box(im, 6, 12 + bob, 50, 22 + bob, REF_PRI, OUT)
    rect(im, 8, 13 + bob, 48, 15 + bob, REF_HI)
    rect(im, 8, 19 + bob, 48, 21 + bob, REF_SHD)
    # Panoramic glass dome roof
    d = ImageDraw.Draw(im)
    d.polygon([(14, 12 + bob), (22, 6 + bob), (38, 6 + bob), (45, 12 + bob)], fill=GLASS_M, outline=OUT)
    line(im, 23, 7 + bob, 37, 7 + bob, GLASS_H)
    # Signature glowing cyan EV trim & LED bar
    rect(im, 10, 17 + bob, 46, 18 + bob, CYAN_H)
    rect(im, 48, 15 + bob, 51, 18 + bob, CYAN_H)
    rect(im, 5, 15 + bob, 7, 18 + bob, CYAN_M)
    draw_wheel(im, 15, 22, 4, frame)
    draw_wheel(im, 41, 22, 4, frame)
    return im


# =============================================================================
# 3. NEW STATION SERVICES: TIRE GARAGE & EV SUPERCHARGER
# =============================================================================
def generate_tire_garage(unlocked: bool) -> Image.Image:
    """54x64 top-down Tire & Oil Garage shelter (x=125..179, y=114..178)."""
    im = new_img(54, 64)
    if not unlocked:
        # Clean paved construction pad with cones & "GARA" outline
        box(im, 2, 8, 51, 58, (76, 78, 90, 220), WHITE_S)
        rect(im, 4, 10, 49, 56, (68, 70, 82, 220))
        draw_mini_text(im, 16, 30, "GARA", YELLOW)
        for cx, cy in [(8, 14), (42, 14), (8, 50), (42, 50)]:
            box(im, cx, cy, cx + 4, cy + 4, ORANGE_M, OUT)
            px(im, cx + 2, cy + 2, WHITE)
        return im

    # Drop shadow
    rect(im, 4, 58, 52, 63, SHADOW)
    # Concrete bay floor with yellow safety borders
    box(im, 2, 18, 51, 60, (118, 122, 132, 255), OUT)
    rect(im, 4, 20, 49, 58, (104, 108, 118, 255))
    # Hydraulic floor lift tracks (vertical bars for cars pulling in)
    box(im, 14, 24, 20, 54, (74, 80, 92, 255), OUT)
    box(im, 34, 24, 40, 54, (74, 80, 92, 255), OUT)
    rect(im, 15, 26, 19, 28, YELLOW)
    rect(im, 35, 26, 39, 28, YELLOW)
    # Spare tire stack on left & oil drums on right
    for ty in (24, 34, 44):
        ellipse(im, 4, ty, 12, ty + 8, TIRE, OUT)
        ellipse(im, 6, ty + 2, 10, ty + 6, TIRE_H)
    box(im, 42, 24, 49, 34, ORANGE_M, OUT)
    rect(im, 43, 26, 48, 28, YELLOW)
    box(im, 42, 38, 49, 48, (32, 92, 188, 255), OUT)
    rect(im, 43, 40, 48, 42, WHITE)

    # Top striped garage awning roof ("GARA")
    box(im, 1, 2, 52, 22, RED_M, OUT)
    for sx in range(3, 50, 8):
        rect(im, sx, 4, min(50, sx + 3), 20, WHITE)
    box(im, 8, 6, 45, 18, (38, 44, 62, 255), OUT)
    rect(im, 10, 8, 43, 9, ORANGE_H)
    draw_mini_text(im, 19, 10, "GARA", YELLOW)
    return im


def generate_ev_station(unlocked: bool) -> Image.Image:
    """92x56 top-down Solar EV Supercharger Canopy & 2 Charger Pillars (x=462..554, y=58..114)."""
    im = new_img(92, 56)
    if not unlocked:
        box(im, 4, 8, 88, 48, (54, 72, 82, 210), CYAN_D)
        draw_mini_text(im, 30, 25, "EV SOON", CYAN_H)
        return im

    # Twin glowing EV Supercharger Pillars (at x=22 and x=62)
    for px0 in (18, 58):
        box(im, px0, 32, px0 + 16, 54, WHITE, OUT)
        rect(im, px0 + 2, 34, px0 + 14, 52, (220, 232, 240, 255))
        box(im, px0 + 4, 36, px0 + 12, 44, (22, 36, 52, 255), OUT)
        rect(im, px0 + 6, 38, px0 + 10, 42, CYAN_H)
        # Green charging status LED bar on top
        rect(im, px0 + 3, 33, px0 + 13, 35, GREEN_HI)

    # Solar-panel Eco Overhang Roof above pillars
    rect(im, 4, 34, 90, 38, SHADOW)
    box(im, 2, 2, 90, 34, GREEN_D, OUT)
    rect(im, 4, 4, 88, 6, GREEN_HI)
    box(im, 6, 8, 86, 30, (24, 58, 114, 255), OUT)
    for gx in range(16, 86, 10):
        line(im, gx, 9, gx, 29, CYAN_M)
    for gy in (15, 22):
        line(im, 7, gy, 85, gy, CYAN_M)
    # Center glowing EV badge on solar canopy
    box(im, 32, 11, 60, 25, (20, 38, 54, 255), CYAN_H)
    draw_mini_text(im, 38, 16, "EV+", CYAN_H)
    return im


def generate_ev_vertical_car(primary: tuple, shade: tuple) -> Image.Image:
    """24x34 top-down vertical EV car facing UP into the charging pillar."""
    im = new_img(24, 34)
    ellipse(im, 2, 2, 22, 33, SHADOW)
    box(im, 3, 3, 20, 31, primary, OUT)
    rect(im, 5, 5, 18, 29, primary)
    rect(im, 16, 5, 19, 29, shade)
    # Panoramic dark-glass roof
    box(im, 6, 9, 17, 24, GLASS_D, OUT)
    rect(im, 7, 10, 15, 14, GLASS_H)
    rect(im, 7, 15, 15, 22, GLASS_M)
    # Glowing cyan front LED lightbar & rear charging light
    rect(im, 5, 3, 18, 5, CYAN_H)
    rect(im, 6, 29, 17, 31, RED_H)
    return im


def generate_service_fx_and_icons() -> None:
    # 1. FX Wrench Spark (16x16) for Garage tap-to-repair
    wr = new_img(16, 16)
    box(wr, 2, 2, 13, 13, (255, 226, 112, 255), OUT)
    rect(wr, 4, 4, 11, 11, ORANGE_M)
    # Wrench silhouette in cream/white
    line(wr, 5, 10, 10, 5, WHITE)
    line(wr, 6, 10, 10, 6, WHITE)
    box(wr, 9, 3, 12, 6, WHITE, OUT)
    px(wr, 11, 4, ORANGE_M)
    save_sprite(wr, "fx/fx_wrench_01.png")

    # 2. FX EV Lightning Bolt (12x12) for EV Charging particles
    bolt = new_img(12, 12)
    d = ImageDraw.Draw(bolt)
    d.polygon([(7, 1), (3, 6), (6, 6), (4, 11), (9, 5), (6, 5)], fill=CYAN_H, outline=OUT)
    save_sprite(bolt, "fx/fx_ev_bolt_01.png")

    # 3. UI Icon EV Charger (16x16)
    ic_ev = new_img(16, 16)
    box(ic_ev, 3, 2, 11, 14, GREEN_M, OUT)
    rect(ic_ev, 4, 3, 10, 5, GREEN_HI)
    box(ic_ev, 5, 5, 9, 9, (22, 36, 52, 255), OUT)
    # Tiny cyan bolt
    px(ic_ev, 7, 6, CYAN_H); px(ic_ev, 6, 7, CYAN_H); px(ic_ev, 7, 7, CYAN_H); px(ic_ev, 7, 8, CYAN_H)
    line(ic_ev, 11, 6, 13, 6, CYAN_H)
    line(ic_ev, 13, 6, 13, 11, CYAN_H)
    box(ic_ev, 12, 10, 14, 12, CYAN_H, OUT)
    save_sprite(ic_ev, "ui/ui_icon_ev_0.png")

    # 4. UI Icon Tire & Oil Garage (16x16)
    ic_g = new_img(16, 16)
    ellipse(ic_g, 2, 2, 13, 13, TIRE, OUT)
    ellipse(ic_g, 5, 5, 10, 10, WHITE_S, OUT)
    ellipse(ic_g, 7, 7, 8, 8, ORANGE_M)
    # Mini wrench overlay bottom-right
    line(ic_g, 9, 13, 14, 8, YELLOW)
    box(ic_g, 12, 7, 14, 9, YELLOW, OUT)
    save_sprite(ic_g, "ui/ui_icon_garage_0.png")


def main() -> None:
    print("Generating 5 distinct Branch Plazas (560x270) & Themed Roofs...")
    for bid, cfg in BRANCH_THEMES.items():
        plaza = generate_branch_plaza(bid, cfg)
        save_sprite(plaza, f"buildings/bg_plaza_{bid}_01.png")
        roof = generate_branch_roof(bid, cfg)
        save_sprite(roof, f"buildings/bld_roof_{bid}_01.png")
        # Keep default bg_topdown_plaza_01.png synced with village 560x270 so StationView starts seamlessly
        if bid == "branch_village":
            save_sprite(plaza, "buildings/bg_topdown_plaza_01.png")

    print("Generating 4 Brand-New 3/4 Vehicles (4 run + 1 idle each)...")
    veh_gens = {
        "vehicle_coach": gen_coach_bus,
        "vehicle_container": gen_container_truck,
        "vehicle_supercar": gen_supercar,
        "vehicle_ev": gen_ev_car,
    }
    for prefix, fn in veh_gens.items():
        for i in range(4):
            save_sprite(fn(i, False), f"vehicles/{prefix}_run_0{i + 1}.png")
        save_sprite(fn(0, True), f"vehicles/{prefix}_idle_01.png")

    print("Generating Tire & Oil Garage + EV Supercharger sprites...")
    save_sprite(generate_tire_garage(True), "buildings/bld_tire_garage_01.png")
    save_sprite(generate_tire_garage(False), "buildings/bld_tire_garage_locked_01.png")
    save_sprite(generate_ev_station(True), "buildings/bld_ev_station_01.png")
    save_sprite(generate_ev_station(False), "buildings/bld_ev_station_locked_01.png")
    save_sprite(generate_ev_vertical_car((236, 244, 248, 255), (186, 202, 214, 255)), "vehicles/vehicle_ev_park_01_up.png")
    save_sprite(generate_ev_vertical_car((64, 204, 178, 255), (36, 146, 128, 255)), "vehicles/vehicle_ev_park_02_up.png")
    generate_service_fx_and_icons()
    print("DONE! All branch themes, new vehicles, EV Charger, and Tire Garage sprites generated.")


if __name__ == "__main__":
    main()
