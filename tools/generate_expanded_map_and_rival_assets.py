#!/usr/bin/env python3
"""
Expands all 5 Gas Empire branch plaza maps to 800x960 (world x=-120..680, y=-260..700)
for full 2D pan (up/down/left/right) and wide pinch/wheel zoom-out, AND generates
real full-size 60-degree top-down pixel-art Rival Gas Station sprites matching
the player station's exact art quality:
  - bld_rival_facade_01.png (188x84)
  - bld_rival_roof_{tanphat,quoclo,hoanggia,novagreen,acquired}_01.png (196x110)
  - bld_rival_pump_{idle,active}_01.png (22x30)
  - prop_rival_totem_01.png (38x76)
  - char_rival_attendant_{idle,walk_01,walk_02}.png (18x24)
"""
import random
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SPRITES = ROOT / "assets/sprites"

# Import existing branch themes & core plaza generator so core x=0..560, y=0..270 stays pixel-identical!
import sys
sys.path.insert(0, str(ROOT / "tools"))
import generate_branch_themes_and_services as gb

OUT = (34, 36, 52, 255)
OUT_SOFT = (58, 62, 82, 255)
CLEAR = (0, 0, 0, 0)
SHADOW = (28, 30, 44, 92)
WHITE = (240, 244, 250, 255)
WHITE_S = (196, 204, 218, 255)
WALL_M = (186, 192, 206, 255)
WALL_D = (138, 144, 160, 255)
GLASS_D = (62, 92, 126, 255)
GLASS_M = (114, 162, 200, 255)
GLASS_H = (188, 226, 248, 255)
YELLOW = (248, 206, 56, 255)
LED_BG = (24, 26, 36, 255)
LED_GREEN = (98, 236, 124, 255)
LED_AMBER = (255, 186, 68, 255)
SKIN_M = (248, 208, 172, 255)
SKIN_D = (218, 170, 134, 255)
HAIR_D = (48, 38, 44, 255)
PANTS_D = (46, 52, 68, 255)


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


def draw_sidewalk(im: Image.Image, cfg: dict, x0: int, y0: int, x1: int, y1: int) -> None:
    rect(im, x0 + 2, y1 + 1, x1 + 2, y1 + 5, SHADOW)
    box(im, x0, y0, x1, y1 - 4, cfg["sidewalk_m"], OUT)
    rect(im, x0 + 1, y0 + 1, x1 - 1, y0 + 3, cfg["sidewalk_h"])
    for gx in range(x0 + 16, x1, 16):
        line(im, gx, y0 + 1, gx, y1 - 5, cfg["sidewalk_d"])
    for gy in range(y0 + 16, y1 - 4, 16):
        line(im, x0 + 1, gy, x1 - 1, gy, cfg["sidewalk_d"])
    box(im, x0, y1 - 4, x1, y1, cfg["curb_front"], OUT)
    line(im, x0 + 1, y1 - 4, x1 - 1, y1 - 4, cfg["sidewalk_h"])


def draw_tree_cluster(im: Image.Image, cfg: dict, tx: int, ty: int) -> None:
    box(im, tx - 4, ty + 14, tx + 4, ty + 28, (118, 74, 48, 255), OUT)
    for ox, oy, r in [(-8, 4, 11), (8, 5, 11), (0, -3, 13), (-4, 12, 10), (5, 12, 10)]:
        ellipse(im, tx + ox - r, ty + oy - r, tx + ox + r, ty + oy + r, cfg["grass_d"], OUT)
    for ox, oy, r in [(-8, 3, 9), (8, 4, 9), (0, -4, 11), (-4, 10, 8), (5, 10, 8)]:
        ellipse(im, tx + ox - r, ty + oy - r, tx + ox + r, ty + oy + r, cfg["grass_m"])
    for ox, oy, r in [(-5, -2, 6), (3, -4, 6)]:
        ellipse(im, tx + ox - r, ty + oy - r, tx + ox + r, ty + oy + r, cfg["grass_h"])


def expand_branch_plaza(branch_id: str, cfg: dict) -> Image.Image:
    """
    Creates an expanded 800x960 world map placed at world (-120, -260):
      - World x = -120..680 (image x = 0..800, so world x=0 maps to img_x = 120)
      - World y = -260..700 (image y = 0..960, so world y=0 maps to img_y = 260)
      - Preserves the core 560x540 plaza (world x=0..560, y=-135..405) at (120, 125)
      - Adds rich North panorama, West & East street/tree extensions, a spacious
        South Commercial Rival Station Lot (world y=320..495), and a lush South Park!
    """
    random.seed((hash(branch_id) & 0xFFFF) + 77)
    W, H = 800, 960
    OX = 120  # world x=0 -> img x=120
    OY = 260  # world y=0 -> img y=260

    core = gb.generate_branch_plaza(branch_id, cfg)  # 560x540 covering world y=-135..405
    im = new_img(W, H, cfg["grass_m"])
    d = ImageDraw.Draw(im)

    # 1. Fill base background bands across full width (0..800)
    # North landscape band (world y = -260..54 => img y = 0..314)
    rect(im, 0, 0, W - 1, OY + 54, cfg["grass_m"])
    # Rolling hills / fields / town blocks in far north (img y = 0..128)
    for py in range(0, 130, 22):
        tint = cfg["grass_h"] if (py // 22) % 2 == 0 else cfg["grass_m"]
        rect(im, 0, py, W - 1, py + 21, tint)
        line(im, 0, py + 21, W - 1, py + 21, cfg["grass_d"])
    # Distant ridge / cottages / skyline silhouette along the very top (img y = 18..112)
    for hx in range(24, W - 54, 118):
        if OX + 110 <= hx <= OX + 190:
            continue
        if branch_id in ("branch_downtown", "branch_ecoport"):
            bh = 52 + (hx % 3) * 14
            box(im, hx, 116 - bh, hx + 48, 116, (76, 94, 122, 255), OUT)
            for wy in range(122 - bh, 108, 12):
                for wx in (hx + 6, hx + 20, hx + 34):
                    rect(im, wx, wy, wx + 8, wy + 7, GLASS_H if (wx + wy) % 3 == 0 else GLASS_M)
        else:
            box(im, hx, 62, hx + 46, 104, (232, 218, 186, 255), OUT)
            d.polygon([(hx - 5, 68), (hx + 23, 42), (hx + 51, 68)], fill=cfg["trim_main"], outline=OUT)
            box(im, hx + 17, 82, hx + 29, 104, (124, 78, 48, 255), OUT)
            box(im, hx + 6, 74, hx + 14, 84, GLASS_M, OUT)
            box(im, hx + 32, 74, hx + 40, 84, GLASS_M, OUT)
    # Continuation of north entrance trail up to y = -260
    rect(im, OX + 128, 0, OX + 178, 132, cfg["trail"])
    line(im, OX + 128, 0, OX + 128, 132, cfg["trail_d"])
    line(im, OX + 178, 0, OX + 178, 132, cfg["trail_d"])

    # Main asphalt road band across full 800px width (world y = 55..320 => img y = 315..580)
    rect(im, 0, OY + 55, W - 1, OY + 324, cfg["asphalt_m"])
    for _ in range(260):
        ax = random.randint(0, W - 8)
        ay = random.randint(OY + 58, OY + 318)
        rect(im, ax, ay, ax + random.randint(3, 9), ay + random.randint(2, 5),
             cfg["asphalt_d"] if random.random() < 0.55 else cfg["asphalt_h"])

    # West & East continuation of upper forest treeline & sidewalks (x = 0..120 & x = 680..800)
    for tx in (22, 56, 90, 704, 738, 772):
        draw_tree_cluster(im, cfg, tx, OY + 14)
    draw_sidewalk(im, cfg, 0, OY + 58, OX - 2, OY + 114)
    draw_sidewalk(im, cfg, OX + 562, OY + 58, W - 1, OY + 114)
    # Cozy neighboring shops/trees on West & East margins
    for wx in (14, 64, 696, 746):
        box(im, wx, OY + 64, wx + 38, OY + 102, (226, 212, 184, 255), OUT)
        box(im, wx - 2, OY + 58, wx + 40, OY + 76, cfg["trim_main"], OUT)
        box(im, wx + 12, OY + 84, wx + 24, OY + 102, GLASS_D, OUT)

    # 2. Paste core 560x540 plaza seamlessly at (OX, OY - 135) = (120, 125)!
    im.alpha_composite(core, (OX, OY - 135))

    # 3. Seamless full-width Main Boulevard Road Lines (world y = 246, 270..274, 294, 314)
    # Upper dashed lane
    for dx in list(range(8, OX - 4, 14)) + list(range(OX + 560, W - 6, 14)):
        rect(im, dx, OY + 245, min(W - 2, dx + 8), OY + 247, WHITE)
    # Double yellow boulevard center divider (full width!)
    rect(im, 0, OY + 270, W - 1, OY + 271, YELLOW)
    rect(im, 0, OY + 273, W - 1, OY + 274, YELLOW)
    # Lower opposing lane dashed white stripe (full width!)
    for dx in range(10, W - 6, 18):
        rect(im, dx, OY + 294, min(W - 2, dx + 9), OY + 296, WHITE)
    # South curb white edge line
    rect(im, 0, OY + 314, W - 1, OY + 315, WHITE_S)

    # 4. SPACIOUS SOUTH COMMERCIAL LOT & RIVAL GAS STATION PLAZA (world y = 318..510 => img y = 578..770)
    # Full-width south paved sidewalk promenade
    draw_sidewalk(im, cfg, 0, OY + 318, W - 1, OY + 344)

    # Clean asphalt commercial forecourt for the Rival Petrol Station (world x = 180..495, y = 318..486)
    riv_x0 = OX + 178
    riv_x1 = OX + 496
    riv_y0 = OY + 318
    riv_y1 = OY + 486
    box(im, riv_x0, riv_y0, riv_x1, riv_y1, cfg["asphalt_m"], OUT)
    for _ in range(110):
        rx = random.randint(riv_x0 + 4, riv_x1 - 10)
        ry = random.randint(riv_y0 + 4, riv_y1 - 8)
        rect(im, rx, ry, rx + random.randint(3, 8), ry + random.randint(2, 4),
             cfg["asphalt_d"] if random.random() < 0.5 else cfg["asphalt_h"])
    # Driveway curb cutouts connecting south boulevard into rival station forecourt!
    rect(im, riv_x0 + 14, riv_y0 - 2, riv_x0 + 62, riv_y0 + 6, cfg["asphalt_m"])
    rect(im, riv_x1 - 62, riv_y0 - 2, riv_x1 - 14, riv_y0 + 6, cfg["asphalt_m"])
    # Rival station raised concrete pad (under rival pumps & storefront: world x=224..446, y=354..470)
    draw_sidewalk(im, cfg, OX + 224, OY + 354, OX + 448, OY + 472)
    # Rival pump island hazard curb (world x=262..406, y=356..374)
    box(im, OX + 262, OY + 356, OX + 406, OY + 372, cfg["sidewalk_h"], OUT)
    for hx in range(OX + 266, OX + 402, 10):
        rect(im, hx, OY + 357, hx + 4, OY + 359, YELLOW)
    # Clean entry/exit white lane arrows on rival forecourt
    rect(im, OX + 216, OY + 334, OX + 226, OY + 336, WHITE)
    d.polygon([(OX + 230, OY + 335), (OX + 225, OY + 331), (OX + 225, OY + 339)], fill=WHITE)
    rect(im, OX + 452, OY + 334, OX + 462, OY + 336, WHITE)
    d.polygon([(OX + 466, OY + 335), (OX + 461, OY + 331), (OX + 461, OY + 339)], fill=WHITE)

    # Flanking lush park & neighborhood yards left & right of rival lot (world y = 345..495)
    rect(im, 0, OY + 345, riv_x0 - 1, OY + 495, cfg["grass_m"])
    rect(im, riv_x1 + 1, OY + 345, W - 1, OY + 495, cfg["grass_m"])
    for tx in (32, 92, 154, 224, 650, 712, 764):
        draw_tree_cluster(im, cfg, tx, OY + 382)
        draw_tree_cluster(im, cfg, tx + 10, OY + 448)

    # 5. SOUTH NEIGHBORHOOD PARK, POND & RESIDENTIAL STREET (world y = 490..700 => img y = 750..960)
    rect(im, 0, OY + 490, W - 1, H - 1, cfg["grass_m"])
    for _ in range(320):
        px(im, random.randint(0, W - 1), random.randint(OY + 492, H - 1), cfg["grass_h"])
    # Paved park walking path & benches
    draw_sidewalk(im, cfg, 0, OY + 516, W - 1, OY + 548)
    for bx in range(36, W - 40, 88):
        box(im, bx, OY + 522, bx + 24, OY + 532, cfg["gate_fill"], OUT)
        rect(im, bx + 2, OY + 524, bx + 22, OY + 526, cfg["sidewalk_h"])
        box(im, bx + 32, OY + 518, bx + 35, OY + 536, OUT_SOFT, OUT)
        ellipse(im, bx + 30, OY + 514, bx + 37, OY + 520, YELLOW, OUT)

    # Decorative neighborhood pond in south-center park
    ellipse(im, OX + 220, OY + 568, OX + 356, OY + 634, (44, 126, 168, 255), OUT)
    ellipse(im, OX + 228, OY + 574, OX + 348, OY + 626, (76, 168, 206, 255))
    ellipse(im, OX + 246, OY + 584, OX + 294, OY + 602, (132, 214, 236, 255))

    # South residential cottages/houses flanking the park
    for hx in (26, 108, 194, 540, 624, 706):
        box(im, hx, OY + 572, hx + 54, OY + 628, (236, 222, 194, 255), OUT)
        d.polygon([(hx - 5, OY + 578), (hx + 27, OY + 548), (hx + 59, OY + 578)], fill=cfg["trim_main"], outline=OUT)
        box(im, hx + 20, OY + 602, hx + 34, OY + 628, (124, 78, 48, 255), OUT)
        box(im, hx + 7, OY + 588, hx + 16, OY + 598, GLASS_M, OUT)
        box(im, hx + 38, OY + 588, hx + 47, OY + 598, GLASS_M, OUT)

    # Bottom tree treeline frame
    for tx in range(28, W, 62):
        draw_tree_cluster(im, cfg, tx, OY + 658)

    return im


def draw_droplet_badge(im: Image.Image, x0: int, y0: int, size: int, primary: tuple, accent: tuple) -> None:
    x1, y1 = x0 + size - 1, y0 + size - 1
    box(im, x0, y0, x1, y1, primary, OUT)
    box(im, x0 + 2, y0 + 2, x1 - 2, y1 - 2, accent, OUT_SOFT)
    cx, cy = (x0 + x1) // 2, (y0 + y1) // 2 + 1
    r = max(2, size // 4 - 1)
    for dy in range(-r - 1, r + 2):
        for dx in range(-r, r + 1):
            if dx * dx + dy * dy <= r * r:
                px(im, cx + dx, cy + dy, WHITE if (dx <= 0 and dy <= 0) else primary)


def generate_rival_station_assets() -> None:
    # -------------------------------------------------------------------------
    # 1. Rival Storefront Facade (188x84) — matching bld_topdown_facade quality!
    # -------------------------------------------------------------------------
    fac = new_img(188, 84)
    # Main station building block (storefront + central pump bay wall + office wing)
    box(fac, 4, 8, 183, 76, WALL_M, OUT)
    rect(fac, 6, 66, 181, 75, WALL_D)
    # Left convenience shop glass windows + entrance door + welcome mat
    box(fac, 12, 16, 46, 52, GLASS_M, OUT)
    line(fac, 16, 20, 28, 32, GLASS_H)
    line(fac, 26, 20, 38, 32, GLASS_H)
    box(fac, 52, 18, 72, 66, WALL_D, OUT)
    box(fac, 55, 22, 69, 50, GLASS_D, OUT)
    box(fac, 54, 68, 70, 76, (132, 86, 52, 255), OUT)
    rect(fac, 58, 70, 66, 74, YELLOW)
    # Center glass office window + counter silhouettes inside
    box(fac, 80, 16, 124, 52, GLASS_M, OUT)
    line(fac, 86, 20, 100, 34, GLASS_H)
    rect(fac, 84, 42, 120, 50, (164, 126, 86, 255))
    # Right service bay shutter door
    box(fac, 134, 16, 176, 66, (68, 72, 84, 255), OUT)
    for sy in range(22, 62, 6):
        line(fac, 136, sy, 174, sy, (96, 102, 118, 255))
    # Subtle drop shadow along base
    rect(fac, 6, 77, 184, 82, SHADOW)
    save_sprite(fac, "buildings/bld_rival_facade_01.png")

    # -------------------------------------------------------------------------
    # 2. Full-Size T-Shaped Pixel-Art Rival Canopy Roofs (196x110) — 5 Brand Skins!
    #    Faces UP toward the main road (protruding pump wing extends north over pumps!)
    # -------------------------------------------------------------------------
    brand_palettes = {
        "tanphat": ((214, 54, 46, 255), (246, 104, 82, 255), (146, 32, 30, 255), (246, 198, 52, 255)),
        "quoclo": ((116, 68, 226, 255), (156, 116, 248, 255), (72, 38, 154, 255), (218, 228, 244, 255)),
        "hoanggia": ((28, 148, 102, 255), (66, 196, 142, 255), (18, 96, 66, 255), (246, 204, 68, 255)),
        "novagreen": ((24, 168, 188, 255), (86, 224, 236, 255), (16, 108, 126, 255), (176, 108, 252, 255)),
        "acquired": ((32, 88, 196, 255), (74, 138, 232, 255), (20, 56, 132, 255), (236, 114, 32, 255)),
    }
    for bkey, (trim_m, trim_h, trim_d, acc) in brand_palettes.items():
        rf = new_img(196, 110)
        # Drop shadow
        rect(rf, 6, 100, 193, 108, SHADOW)
        rect(rf, 48, 44, 150, 50, SHADOW)
        # Inverted-T gas station canopy (north protruding canopy over pumps + south main building roof!)
        box(rf, 46, 4, 148, 52, trim_m, OUT)
        box(rf, 4, 44, 191, 102, trim_m, OUT)
        rect(rf, 48, 42, 146, 52, trim_m)
        # Bevel highlights & parapet shade
        rect(rf, 48, 6, 146, 8, trim_h)
        rect(rf, 6, 46, 189, 48, trim_h)
        rect(rf, 6, 98, 189, 100, trim_d)
        # Bright brand accent stripe along north canopy fascia & south rim
        rect(rf, 48, 9, 146, 12, acc)
        rect(rf, 6, 94, 189, 97, acc)
        # Clean concrete rooftop interior
        box(rf, 52, 14, 142, 50, (226, 224, 230, 255), OUT)
        box(rf, 10, 50, 185, 92, (226, 224, 230, 255), OUT)
        rect(rf, 53, 48, 141, 56, (226, 224, 230, 255))
        rect(rf, 54, 16, 140, 19, WHITE)
        rect(rf, 12, 88, 183, 91, WHITE_S)
        # Rooftop AC vent units
        for vx, vy in [(20, 62), (156, 62)]:
            box(rf, vx, vy, vx + 18, vy + 14, WALL_D, OUT)
            rect(rf, vx + 2, vy + 2, vx + 16, vy + 12, WALL_M)
            for gx in range(vx + 4, vx + 15, 3):
                line(rf, gx, vy + 4, gx, vy + 10, OUT_SOFT)
        # Central brand signboard housing on canopy
        box(rf, 46, 56, 148, 84, trim_d, OUT)
        box(rf, 48, 58, 146, 82, trim_m, acc)
        draw_droplet_badge(rf, 52, 62, 16, trim_d, acc)
        save_sprite(rf, f"buildings/bld_rival_roof_{bkey}_01.png")

    # -------------------------------------------------------------------------
    # 3. Real Pixel-Art Rival Fuel Pumps (22x30) — idle & active
    # -------------------------------------------------------------------------
    for st in ("idle", "active"):
        pm = new_img(22, 30)
        box(pm, 3, 24, 18, 28, WHITE_S, OUT)
        box(pm, 3, 3, 18, 25, (214, 54, 46, 255), OUT)
        rect(pm, 4, 4, 17, 5, (248, 108, 86, 255))
        box(pm, 5, 6, 16, 23, WHITE, OUT_SOFT)
        box(pm, 6, 7, 15, 13, LED_BG, OUT)
        if st == "active":
            rect(pm, 7, 8, 14, 10, LED_GREEN)
            rect(pm, 8, 11, 13, 12, LED_AMBER)
        else:
            rect(pm, 7, 9, 13, 10, (198, 144, 44, 255))
        rect(pm, 7, 15, 14, 21, (246, 198, 52, 255))
        rect(pm, 9, 17, 12, 20, (214, 54, 46, 255))
        line(pm, 2, 10, 1, 21, OUT)
        line(pm, 19, 10, 20, 21, OUT)
        save_sprite(pm, f"buildings/bld_rival_pump_{st}_01.png")

    # -------------------------------------------------------------------------
    # 4. Real Freestanding Rival Price Totem Pylon (38x76)
    # -------------------------------------------------------------------------
    py = new_img(38, 76)
    ellipse(py, 4, 68, 34, 75, SHADOW)
    box(py, 4, 4, 13, 71, (214, 54, 46, 255), OUT)
    rect(py, 5, 5, 7, 70, (248, 108, 86, 255))
    box(py, 4, 2, 13, 7, YELLOW, OUT)
    box(py, 13, 12, 36, 56, WHITE, OUT)
    box(py, 15, 14, 34, 34, (214, 54, 46, 255), OUT)
    draw_droplet_badge(py, 17, 16, 15, (146, 32, 30, 255), YELLOW)
    # Dark LED screen recess for live rival price
    box(py, 15, 37, 34, 53, LED_BG, OUT)
    save_sprite(py, "props/prop_rival_totem_01.png")

    # -------------------------------------------------------------------------
    # 5. Real Chibi Pixel-Art Rival Attendant (18x24 — idle + 2 walk frames)
    # -------------------------------------------------------------------------
    for fname, step in [("idle_01", 0), ("walk_01", -1), ("walk_02", 1)]:
        ch = new_img(18, 24)
        ellipse(ch, 4, 20, 13, 23, SHADOW)
        # Shoes / legs
        box(ch, 5, 17 + max(0, step), 7, 21 + max(0, step), PANTS_D, OUT)
        box(ch, 10, 17 + max(0, -step), 12, 21 + max(0, -step), PANTS_D, OUT)
        # Uniform jacket (crimson & gold stripe)
        box(ch, 4, 11, 13, 18, (214, 54, 46, 255), OUT)
        rect(ch, 5, 14, 12, 15, YELLOW)
        # Arms
        box(ch, 2, 12, 4, 16, (186, 44, 38, 255), OUT)
        box(ch, 13, 12, 15, 16, (186, 44, 38, 255), OUT)
        # Chibi head + eyes
        box(ch, 4, 4, 13, 11, SKIN_M, OUT)
        rect(ch, 5, 10, 12, 10, SKIN_D)
        px(ch, 7, 8, OUT); px(ch, 10, 8, OUT)
        # Brand cap with gold visor trim
        box(ch, 3, 2, 14, 5, (214, 54, 46, 255), OUT)
        rect(ch, 5, 3, 12, 3, (248, 108, 86, 255))
        rect(ch, 4, 5, 13, 5, YELLOW)
        save_sprite(ch, f"characters/char_rival_attendant_{fname}.png")


def main() -> None:
    for bid, cfg in gb.BRANCH_THEMES.items():
        short_id = bid.replace("branch_", "")
        im = expand_branch_plaza(bid, cfg)
        save_sprite(im, f"buildings/bg_plaza_branch_{short_id}_01.png")
        if bid == "branch_village":
            save_sprite(im, "buildings/bg_topdown_plaza_01.png")
        print(f"[OK] Expanded {bid} plaza to {im.size}")
    generate_rival_station_assets()
    print("[OK] Generated all real pixel-art Rival Gas Station assets!")


if __name__ == "__main__":
    main()
