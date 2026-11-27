#!/usr/bin/env python3
"""
Milestone A3 High-Craft Pixel Art Generator:
  - 6 x 3/4 Top-Down Vehicles (32x22 -> 84x38), 4 run frames + 1 idle frame,
    plus cargo motorbike & Tet kumquat truck variants, spritesheets + JSON metadata.
  - Staff (16x32 chibi): Attendant (3 uniform tiers x 5 states x 4 frames),
    Cashier, Manager, Guard.
  - 12 Diverse Chibi Guests (16x32): 4 skin tones, varied Vietnamese hairstyles
    (including non la), colorful outfits, walk (4f) & idle (2f).
  - 5 Emote Bubbles (12x12): happy, angry, wait, money, heart + elliptical ground shadow.
  - Renders an A3 full showcase + live-station preview for visual inspection!
"""
import json
import math
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SPRITES = ROOT / "assets/sprites"

# Selective dark-navy / warm-espresso outlines (NEVER pure black #000000)
C = {
    "out": (26, 33, 52, 255),
    "out_char": (42, 26, 34, 255),
    "tire": (44, 50, 64, 255),
    "tire_hi": (78, 86, 102, 255),
    "rim": (182, 192, 206, 255),
    "glass_d": (56, 86, 122, 255),
    "glass_m": (106, 162, 206, 255),
    "glass_h": (196, 232, 248, 255),
    "white": (244, 247, 250, 255),
    "white_s": (206, 214, 226, 255),
    "gray_m": (136, 146, 162, 255),
    "gray_d": (88, 96, 112, 255),
    "blue_d": (19, 54, 130, 255),
    "blue_m": (28, 82, 186, 255),
    "blue_h": (78, 136, 232, 255),
    "blue_pale": (152, 198, 236, 255),
    "orange_d": (194, 78, 18, 255),
    "orange_m": (237, 114, 28, 255),
    "orange_h": (255, 168, 72, 255),
    "yellow": (245, 204, 48, 255),
    "yellow_d": (198, 146, 22, 255),
    "yellow_h": (255, 238, 126, 255),
    "red_key": (199, 66, 66, 255),       # Palette swap KEY 1 (#c74242)
    "red_key_s": (133, 38, 44, 255),     # Palette swap KEY 2 (#85262c)
    "red_bright": (224, 58, 52, 255),
    "green_d": (36, 98, 48, 255),
    "green_m": (66, 148, 66, 255),
    "green_h": (124, 196, 86, 255),
    "mint": (88, 204, 154, 255),
    "wood_m": (154, 104, 62, 255),
    "wood_d": (104, 66, 38, 255),
    "burlap": (208, 174, 118, 255),
    "burlap_d": (162, 128, 82, 255),
    "vip_dark": (36, 42, 58, 255),
    "vip_mid": (58, 68, 92, 255),
    "vip_hi": (124, 140, 172, 255),
    "pink": (224, 108, 136, 255),
    "purple": (128, 76, 158, 255),
    "teal": (42, 148, 148, 255),
    "brown_d": (74, 46, 34, 255),
    "shadow": (26, 33, 52, 92),
    "clear": (0, 0, 0, 0),
}


def new_img(w: int, h: int) -> Image.Image:
    return Image.new("RGBA", (w, h), C["clear"])


def px(im: Image.Image, x: int, y: int, col: tuple) -> None:
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), col)


def rect(im: Image.Image, x0: int, y0: int, x1: int, y1: int, col: tuple) -> None:
    ImageDraw.Draw(im).rectangle([x0, y0, x1, y1], fill=col)


def box(im: Image.Image, x0: int, y0: int, x1: int, y1: int, fill: tuple, outline=C["out"]) -> None:
    ImageDraw.Draw(im).rectangle([x0, y0, x1, y1], fill=fill, outline=outline)


def ellipse(im: Image.Image, x0: int, y0: int, x1: int, y1: int, fill: tuple, outline=None) -> None:
    ImageDraw.Draw(im).ellipse([x0, y0, x1, y1], fill=fill, outline=outline)


def save_png(im: Image.Image, rel: str) -> None:
    out = SPRITES / rel
    out.parent.mkdir(parents=True, exist_ok=True)
    im.save(out, "PNG")


def save_sheet_and_json(frames: list[Image.Image], sheet_rel: str, state_map: dict[str, list[int]]) -> None:
    if not frames:
        return
    fw, fh = frames[0].size
    sheet = new_img(fw * len(frames), fh)
    frame_meta = []
    for i, fr in enumerate(frames):
        sheet.alpha_composite(fr, (i * fw, 0))
        frame_meta.append({"index": i, "x": i * fw, "y": 0, "w": fw, "h": fh})
    out_png = SPRITES / sheet_rel
    out_png.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out_png, "PNG")
    meta = {
        "image": out_png.name,
        "frame_width": fw,
        "frame_height": fh,
        "frames": frame_meta,
        "states": state_map,
    }
    out_png.with_suffix(".json").write_text(json.dumps(meta, indent=2), encoding="utf-8")


def draw_wheel_34(im: Image.Image, cx: int, cy: int, r: int, phase: int) -> None:
    ellipse(im, cx - r, cy - r, cx + r, cy + r, C["tire"], C["out"])
    if r >= 3:
        ellipse(im, cx - r + 2, cy - r + 2, cx + r - 2, cy + r - 2, C["rim"])
        # Rotating spoke highlight
        ox = [-1, 0, 1, 0][phase % 4]
        oy = [0, -1, 0, 1][phase % 4]
        px(im, cx + ox, cy + oy, C["tire"])
    else:
        px(im, cx, cy, C["rim"])
        px(im, cx + (1 if phase % 2 == 0 else -1), cy, C["tire_hi"])


# =============================================================================
# 1. SIX 3/4 TOP-DOWN VEHICLES (+ Cargo Motorbike & Tet Kumquat Truck variants)
# =============================================================================

def make_motorbike(frame: int, cargo: bool = False) -> Image.Image:
    im = new_img(32, 22)
    bob = 1 if frame in (1, 3) else 0
    # Ground shadow
    ellipse(im, 4, 17, 27, 21, C["shadow"])
    # Rider with helmet (Vietnamese everyday scooter rider!)
    ellipse(im, 10, 1 + bob, 16, 7 + bob, C["blue_m"], C["out"])  # Helmet
    rect(im, 14, 3 + bob, 16, 5 + bob, C["glass_h"])             # Visor
    rect(im, 11, 5 + bob, 14, 7 + bob, (238, 184, 142, 255))     # Face
    box(im, 10, 7 + bob, 16, 13 + bob, C["teal"] if not cargo else C["green_m"], C["out"])  # Jacket
    rect(im, 15, 8 + bob, 20, 10 + bob, C["teal"] if not cargo else C["green_m"])  # Arm
    # Scooter body (3/4 top + side face using palette swap key colors!)
    box(im, 6, 11 + bob, 23, 16 + bob, C["red_key"], C["out"])
    rect(im, 7, 14 + bob, 22, 15 + bob, C["red_key_s"])
    # Front leg shield + handlebars + front basket
    box(im, 19, 7 + bob, 24, 15 + bob, C["red_key"], C["out"])
    box(im, 23, 9 + bob, 28, 13 + bob, C["wood_m"], C["out"])    # Front basket!
    px(im, 25, 10 + bob, C["burlap"])
    rect(im, 24, 13 + bob, 26, 14 + bob, C["yellow_h"])          # Headlight
    rect(im, 4, 14 + bob, 8, 15 + bob, C["gray_m"])              # Exhaust
    if cargo:
        # Bulky strapped burlap sacks & cardboard box on rear rack!
        box(im, 2, 5 + bob, 11, 12 + bob, C["burlap"], C["out"])
        rect(im, 3, 9 + bob, 10, 11 + bob, C["burlap_d"])
        box(im, 4, 2 + bob, 10, 6 + bob, C["wood_m"], C["out"])
        rect(im, 6, 2 + bob, 7, 12 + bob, C["red_bright"])       # Bungee strap
    draw_wheel_34(im, 9, 17, 3, frame)
    draw_wheel_34(im, 23, 17, 3, frame)
    return im


def make_threewheeler(frame: int) -> Image.Image:
    im = new_img(44, 26)
    bob = 1 if frame in (1, 3) else 0
    ellipse(im, 4, 20, 39, 25, C["shadow"])
    # Wooden cargo flatbed loaded with boxes & rice sacks (3/4 angled)
    box(im, 3, 10 + bob, 25, 19 + bob, C["wood_m"], C["out"])
    rect(im, 4, 16 + bob, 24, 18 + bob, C["wood_d"])
    for sx in (8, 14, 20):
        rect(im, sx, 11 + bob, sx, 18 + bob, C["wood_d"])
    # Cargo stacked on bed
    box(im, 5, 5 + bob, 14, 11 + bob, C["burlap"], C["out"])
    rect(im, 6, 8 + bob, 13, 10 + bob, C["burlap_d"])
    box(im, 14, 6 + bob, 23, 11 + bob, C["orange_m"], C["out"])
    rect(im, 15, 7 + bob, 22, 8 + bob, C["orange_h"])
    # Front cab (uses key colors)
    box(im, 25, 6 + bob, 37, 19 + bob, C["red_key"], C["out"])
    rect(im, 26, 6 + bob, 36, 8 + bob, C["white_s"])             # 3/4 cab roof top
    rect(im, 26, 16 + bob, 36, 18 + bob, C["red_key_s"])
    box(im, 30, 9 + bob, 36, 14 + bob, C["glass_m"], C["out"])   # Windshield
    px(im, 32, 10 + bob, C["glass_h"])
    rect(im, 36, 15 + bob, 38, 17 + bob, C["yellow_h"])          # Headlight
    draw_wheel_34(im, 10, 20, 4, frame)
    draw_wheel_34(im, 33, 20, 4, frame)
    return im


def make_taxi(frame: int) -> Image.Image:
    im = new_img(54, 30)
    bob = 1 if frame in (1, 3) else 0
    ellipse(im, 4, 22, 49, 29, C["shadow"])
    # High-angle ~60° top-down 3/4 car body (visible hood + wide roof + front windshield + side)
    box(im, 4, 13 + bob, 49, 23 + bob, C["red_key"], C["out"])
    rect(im, 5, 20 + bob, 48, 22 + bob, C["red_key_s"])
    # Wide 60-degree top-down hood & trunk surface
    rect(im, 36, 13 + bob, 48, 17 + bob, C["yellow_h"])
    rect(im, 5, 13 + bob, 13, 16 + bob, C["red_key"])
    # Broad angled cabin roof + wrap-around top-down windshield
    box(im, 12, 4 + bob, 38, 15 + bob, C["red_key"], C["out"])
    rect(im, 14, 5 + bob, 35, 9 + bob, C["white"])               # Wide top-down roof surface!
    box(im, 15, 10 + bob, 24, 14 + bob, C["glass_m"], C["out"])  # Rear side glass
    box(im, 26, 10 + bob, 37, 14 + bob, C["glass_m"], C["out"])  # Front windshield
    rect(im, 28, 11 + bob, 33, 12 + bob, C["glass_h"])
    # Blinking roof TAXI sign
    sign_col = C["yellow_h"] if frame % 2 == 0 else C["orange_h"]
    box(im, 21, 2 + bob, 29, 5 + bob, sign_col, C["out"])
    for cx in range(10, 40, 4):
        rect(im, cx, 17 + bob, cx + 1, 18 + bob, C["out"])
        rect(im, cx + 2, 17 + bob, cx + 3, 18 + bob, C["white"])
    rect(im, 47, 16 + bob, 49, 19 + bob, C["yellow_h"])
    rect(im, 4, 16 + bob, 6, 19 + bob, C["red_bright"])
    draw_wheel_34(im, 13, 23, 4, frame)
    draw_wheel_34(im, 39, 23, 4, frame)
    return im


def make_truck(frame: int, tet_kumquat: bool = False) -> Image.Image:
    im = new_img(80, 36)
    bob = 1 if frame in (1, 3) else 0
    ellipse(im, 6, 28, 73, 35, C["shadow"])
    # Exhaust smoke puff animating behind truck
    if frame % 2 == 0:
        ellipse(im, 1, 24, 6, 28, (186, 194, 208, 170))
    else:
        ellipse(im, 3, 22, 8, 26, (186, 194, 208, 130))

    if tet_kumquat:
        # Open-bed truck carrying festive Tet kumquat trees loaded with bright orange fruits!
        box(im, 8, 16 + bob, 50, 26 + bob, C["wood_m"], C["out"])
        rect(im, 9, 23 + bob, 49, 25 + bob, C["wood_d"])
        for kx in (18, 32, 44):
            box(im, kx - 4, 12 + bob, kx + 4, 17 + bob, C["orange_d"], C["out"])  # Terracotta pot
            ellipse(im, kx - 7, 2 + bob, kx + 7, 14 + bob, C["green_m"], C["out"])
            ellipse(im, kx - 5, 3 + bob, kx + 5, 11 + bob, C["green_h"])
            for fx, fy in [(-3, 5), (2, 4), (0, 8), (4, 9), (-4, 9)]:
                rect(im, kx + fx, fy + bob, kx + fx + 1, fy + 1 + bob, C["orange_h"])
    else:
        # Clean 3/4 cargo box with roof top & corrugated ribs
        box(im, 8, 5 + bob, 51, 26 + bob, C["white"], C["out"])
        rect(im, 9, 6 + bob, 50, 9 + bob, C["white_s"])          # 3/4 top roof
        rect(im, 9, 23 + bob, 50, 25 + bob, C["gray_m"])
        for rx in range(14, 48, 6):
            rect(im, rx, 10 + bob, rx, 22 + bob, C["white_s"])
        rect(im, 9, 15 + bob, 50, 17 + bob, C["blue_m"])         # Accent stripe

    # Chassis bar
    box(im, 10, 26 + bob, 72, 29 + bob, C["gray_d"], C["out"])
    # 3/4 Cab (key colors)
    box(im, 52, 9 + bob, 74, 27 + bob, C["red_key"], C["out"])
    rect(im, 53, 10 + bob, 71, 12 + bob, C["white_s"])           # Cab roof highlight
    rect(im, 53, 23 + bob, 73, 26 + bob, C["red_key_s"])
    box(im, 60, 13 + bob, 72, 20 + bob, C["glass_m"], C["out"])  # Big windshield
    rect(im, 62, 14 + bob, 66, 17 + bob, C["glass_h"])
    rect(im, 72, 21 + bob, 74, 24 + bob, C["yellow_h"])          # Headlight
    draw_wheel_34(im, 18, 29, 5, frame)
    draw_wheel_34(im, 62, 29, 5, frame)
    return im


def make_vip(frame: int) -> Image.Image:
    im = new_img(60, 28)
    bob = 1 if frame in (1, 3) else 0
    ellipse(im, 4, 21, 55, 27, C["shadow"])
    # Sleek luxury 3/4 sedan (uses key colors; dark obsidian / burgundy / gold via palette swap)
    box(im, 4, 12 + bob, 55, 21 + bob, C["red_key"], C["out"])
    rect(im, 5, 18 + bob, 54, 20 + bob, C["red_key_s"])
    rect(im, 8, 15 + bob, 52, 16 + bob, C["yellow"])             # Gold luxury trim line!
    # Sleek tinted cabin
    box(im, 14, 5 + bob, 42, 13 + bob, C["red_key"], C["out"])
    rect(im, 16, 6 + bob, 40, 7 + bob, C["vip_hi"])              # Glossy roof reflection
    box(im, 17, 8 + bob, 39, 12 + bob, C["vip_dark"], C["out"])
    rect(im, 19, 9 + bob, 24, 10 + bob, C["glass_h"])
    rect(im, 31, 9 + bob, 35, 10 + bob, C["glass_h"])
    rect(im, 53, 14 + bob, 55, 17 + bob, C["yellow_h"])
    rect(im, 4, 14 + bob, 6, 17 + bob, C["red_bright"])
    # Animated VIP sparkle star!
    sp_x = 12 + (frame * 12) % 36
    sp_y = 3 + (frame % 2) * 2
    rect(im, sp_x - 2, sp_y, sp_x + 2, sp_y, C["yellow_h"])
    rect(im, sp_x, sp_y - 2, sp_x, sp_y + 2, C["yellow_h"])
    px(im, sp_x, sp_y, C["white"])
    draw_wheel_34(im, 14, 21, 4, frame)
    draw_wheel_34(im, 45, 21, 4, frame)
    return im


def make_tanker(frame: int) -> Image.Image:
    im = new_img(84, 38)
    bob = 1 if frame in (1, 3) else 0
    ellipse(im, 6, 30, 77, 37, C["shadow"])
    # Cylindrical fuel tank with metallic 3/4 shading + XĂNG ĐẠI GIA orange-blue stripe!
    box(im, 6, 7 + bob, 56, 26 + bob, C["white"], C["out"])
    rect(im, 8, 8 + bob, 54, 10 + bob, C["white"])
    rect(im, 7, 11 + bob, 55, 14 + bob, C["white_s"])
    rect(im, 7, 15 + bob, 55, 18 + bob, C["orange_m"])           # Orange stripe
    rect(im, 7, 19 + bob, 55, 22 + bob, C["blue_m"])             # Royal blue stripe
    rect(im, 7, 23 + bob, 55, 25 + bob, C["gray_m"])
    # Top intake domes & hose tube
    for dx in (14, 28, 42):
        box(im, dx, 4 + bob, dx + 6, 7 + bob, C["gray_m"], C["out"])
    box(im, 14, 25 + bob, 48, 28 + bob, C["gray_d"], C["out"])   # Side fuel hose tube
    # Chassis & royal-blue cab
    box(im, 8, 27 + bob, 78, 30 + bob, C["tire"], C["out"])
    box(im, 58, 10 + bob, 79, 28 + bob, C["blue_m"], C["out"])
    rect(im, 59, 11 + bob, 76, 13 + bob, C["blue_h"])
    rect(im, 59, 24 + bob, 78, 27 + bob, C["blue_d"])
    box(im, 66, 14 + bob, 77, 21 + bob, C["glass_m"], C["out"])
    rect(im, 68, 15 + bob, 72, 18 + bob, C["glass_h"])
    # Flashing amber warning beacon on roof!
    beacon = C["yellow_h"] if frame % 2 == 0 else C["orange_m"]
    box(im, 64, 7 + bob, 68, 10 + bob, beacon, C["out"])
    rect(im, 77, 22 + bob, 79, 25 + bob, C["yellow_h"])
    draw_wheel_34(im, 16, 30, 5, frame)
    draw_wheel_34(im, 31, 30, 5, frame)
    draw_wheel_34(im, 67, 30, 5, frame)
    return im


def generate_all_vehicles() -> None:
    specs = [
        ("vehicle_motorbike", lambda f: make_motorbike(f, False)),
        ("vehicle_motorbike_cargo", lambda f: make_motorbike(f, True)),
        ("vehicle_threewheeler", make_threewheeler),
        ("vehicle_taxi", make_taxi),
        ("vehicle_truck", lambda f: make_truck(f, False)),
        ("vehicle_truck_tet", lambda f: make_truck(f, True)),
        ("vehicle_vip", make_vip),
        ("vehicle_tanker", make_tanker),
    ]
    for prefix, fn in specs:
        idle = fn(0)
        save_png(idle, f"vehicles/{prefix}_idle_01.png")
        run_frames = [fn(i) for i in range(4)]
        for i, fr in enumerate(run_frames):
            save_png(fr, f"vehicles/{prefix}_run_0{i + 1}.png")
        # Backwards-compatible legacy aliases (_0.png, _1.png)
        save_png(run_frames[0], f"vehicles/{prefix}_0.png")
        save_png(run_frames[1], f"vehicles/{prefix}_1.png")
        save_sheet_and_json([idle] + run_frames, f"vehicles/sheets/{prefix}_sheet.png", {"idle": [0], "run": [1, 2, 3, 4]})


# =============================================================================
# 2. CHIBI CHARACTERS (16x32 Strixel proportions: Staff 3 tiers + 12 Guests!)
# =============================================================================

SKINS = [
    ((250, 212, 178, 255), (222, 174, 138, 255)),  # Fair
    ((236, 184, 142, 255), (198, 144, 106, 255)),  # Warm medium
    ((204, 142, 102, 255), (164, 106, 74, 255)),   # Warm tan
    ((162, 104, 72, 255), (124, 76, 52, 255)),     # Deep tan
]

HAIR_COLORS = [
    (44, 30, 36, 255),    # Soft dark espresso
    (92, 56, 40, 255),    # Chestnut brown
    (152, 98, 54, 255),   # Warm light brown
    (194, 168, 112, 255), # Dyed blonde
    (138, 144, 156, 255), # Elder gray
]


def draw_chibi_16x32(
    skin_idx: int,
    hair_style: str,
    hair_col: tuple,
    shirt_col: tuple,
    shirt_accent: tuple | None,
    pants_col: tuple,
    hat_type: str = "none",
    hat_col: tuple = C["blue_m"],
    state: str = "idle",
    frame: int = 0,
) -> Image.Image:
    im = new_img(16, 32)
    skin, skin_s = SKINS[skin_idx % len(SKINS)]
    out = C["out_char"]
    bob = 1 if (state == "walk" and frame in (1, 3)) or (state == "idle" and frame == 2) else 0
    if state == "celebrate" and frame in (1, 3):
        bob = -2

    # Soft elliptical shadow under feet
    ellipse(im, 3, 28, 12, 31, C["shadow"])

    # --- LEGS (y = 22..29) ---
    if state == "walk":
        step = frame % 4
        if step == 0:
            box(im, 4, 22, 7, 28, pants_col, out); box(im, 8, 22, 11, 28, pants_col, out)
        elif step == 1:
            box(im, 3, 22, 6, 28, pants_col, out); box(im, 9, 22, 12, 27, pants_col, out)
        elif step == 2:
            box(im, 4, 22, 7, 28, pants_col, out); box(im, 8, 22, 11, 28, pants_col, out)
        else:
            box(im, 4, 22, 7, 27, pants_col, out); box(im, 8, 22, 12, 28, pants_col, out)
    else:
        box(im, 4, 22 + bob, 7, 28 + bob, pants_col, out)
        box(im, 8, 22 + bob, 11, 28 + bob, pants_col, out)
    # Shoes
    rect(im, 4, 28 + min(0, bob), 7, 29 + min(0, bob), out)
    rect(im, 8, 28 + min(0, bob), 11, 29 + min(0, bob), out)

    # --- TORSO (y = 14..22) ---
    box(im, 3, 14 + bob, 12, 22 + bob, shirt_col, out)
    if shirt_accent is not None:
        # Uniform shoulder/collar/tie accent (e.g. XĂNG ĐẠI GIA orange shoulders!)
        rect(im, 4, 15 + bob, 11, 16 + bob, shirt_accent)
        rect(im, 7, 17 + bob, 8, 20 + bob, shirt_accent)
    rect(im, 4, 21 + bob, 11, 21 + bob, out)  # Belt

    # --- ARMS ---
    if state == "pump":
        # Holding fuel nozzle rightwards with pulsing fuel drops
        box(im, 2, 15 + bob, 3, 20 + bob, shirt_col, out)
        box(im, 11, 15 + bob, 14, 18 + bob, shirt_col, out)
        px(im, 15, 16 + bob, C["out"])  # Nozzle tip
        if frame % 2 == 1:
            px(im, 15, 18 + bob, C["orange_h"])
    elif state == "cash":
        # Reaching forward holding glowing banknote/coin
        box(im, 2, 15 + bob, 3, 20 + bob, shirt_col, out)
        box(im, 11, 14 + bob, 14, 17 + bob, skin, out)
        rect(im, 13, 12 + bob, 15, 14 + bob, C["yellow"] if frame % 2 == 0 else C["green_h"])
    elif state == "celebrate":
        # Both arms raised in celebration!
        box(im, 1, 9 + bob, 3, 16 + bob, shirt_col, out)
        box(im, 12, 9 + bob, 14, 16 + bob, shirt_col, out)
        px(im, 2, 8 + bob, skin)
        px(im, 13, 8 + bob, skin)
        if frame % 2 == 1:
            px(im, 1, 6 + bob, C["yellow_h"])
            px(im, 14, 6 + bob, C["yellow_h"])
    else:
        swing = 1 if (state == "walk" and frame == 1) else (-1 if (state == "walk" and frame == 3) else 0)
        box(im, 2, 15 + bob + swing, 3, 20 + bob + swing, shirt_col, out)
        box(im, 12, 15 + bob - swing, 13, 20 + bob - swing, shirt_col, out)
        px(im, 2, 21 + bob + swing, skin)
        px(im, 13, 21 + bob - swing, skin)

    # --- CHIBI HEAD (y = 4..14, expressive big 10x10 head!) ---
    box(im, 3, 5 + bob, 12, 14 + bob, skin, out)
    rect(im, 4, 13 + bob, 11, 13 + bob, skin_s)  # Chin shade
    # Cute expressive Strixel eyes & rosy cheeks
    px(im, 5, 10 + bob, out)
    px(im, 5, 11 + bob, out)
    px(im, 10, 10 + bob, out)
    px(im, 10, 11 + bob, out)
    px(im, 4, 12 + bob, C["pink"])
    px(im, 11, 12 + bob, C["pink"])

    # --- HAIRSTYLES ---
    if hair_style == "short":
        rect(im, 3, 4 + bob, 12, 7 + bob, hair_col)
        px(im, 3, 8 + bob, hair_col); px(im, 12, 8 + bob, hair_col)
    elif hair_style == "bun":
        rect(im, 3, 4 + bob, 12, 7 + bob, hair_col)
        box(im, 6, 1 + bob, 9, 4 + bob, hair_col, out)
    elif hair_style == "bob":
        rect(im, 2, 4 + bob, 13, 8 + bob, hair_col)
        rect(im, 2, 8 + bob, 3, 13 + bob, hair_col)
        rect(im, 12, 8 + bob, 13, 13 + bob, hair_col)
    elif hair_style == "spiky":
        rect(im, 3, 5 + bob, 12, 7 + bob, hair_col)
        for sx in (4, 7, 10):
            rect(im, sx, 2 + bob, sx + 1, 5 + bob, hair_col)
    elif hair_style == "ponytail":
        rect(im, 3, 4 + bob, 12, 7 + bob, hair_col)
        box(im, 1, 6 + bob, 3, 12 + bob, hair_col, out)
    elif hair_style == "beard":
        rect(im, 4, 13 + bob, 11, 14 + bob, hair_col)
        rect(im, 6, 12 + bob, 9, 12 + bob, hair_col)

    # --- HATS (Cap / Guard Kepi / Vietnamese Nón Lá!) ---
    if hat_type == "cap":
        box(im, 3, 3 + bob, 12, 6 + bob, hat_col, out)
        rect(im, 5, 6 + bob, 14, 7 + bob, hat_col)  # Cap brim
    elif hat_type == "kepi":
        box(im, 2, 2 + bob, 13, 6 + bob, hat_col, out)
        rect(im, 7, 3 + bob, 8, 4 + bob, C["yellow"])  # Guard emblem
        rect(im, 3, 6 + bob, 13, 7 + bob, out)
    elif hat_type == "nonla":
        # Iconic conical Vietnamese straw hat (Nón Lá)!
        poly = [(0, 7 + bob), (7, 1 + bob), (8, 1 + bob), (15, 7 + bob)]
        ImageDraw.Draw(im).polygon(poly, fill=C["burlap"], outline=out)
        rect(im, 3, 5 + bob, 12, 5 + bob, C["yellow_h"])
        rect(im, 2, 6 + bob, 13, 6 + bob, C["burlap_d"])

    return im


def generate_all_characters() -> None:
    # 1. Pump Attendant — 3 uniform tiers x 5 states x 4 frames!
    att_tiers = [
        ("lv1", C["white"], None, C["gray_d"], "cap", C["red_bright"]),          # Áo ba lỗ giản dị
        ("lv2", C["blue_pale"], C["white"], C["blue_d"], "cap", C["blue_m"]),    # Áo sơ mi gọn gàng
        ("lv3", C["blue_m"], C["orange_m"], C["blue_d"], "cap", C["blue_m"]),    # Đồng phục XĂNG ĐẠI GIA!
    ]
    for tier_name, shirt, acc, pants, hat, hcol in att_tiers:
        all_frames = []
        state_map = {}
        idx = 0
        for st in ("idle", "walk", "pump", "cash", "celebrate"):
            state_map[st] = []
            for f in range(4):
                im = draw_chibi_16x32(1, "short", HAIR_COLORS[0], shirt, acc, pants, hat, hcol, st, f)
                save_png(im, f"characters/char_attendant_{tier_name}_{st}_0{f + 1}.png")
                if tier_name == "lv3" and f < 2:
                    # Also keep clean default filenames
                    save_png(im, f"characters/char_attendant_{st}_{f}.png")
                all_frames.append(im)
                state_map[st].append(idx)
                idx += 1
        save_sheet_and_json(all_frames, f"characters/sheets/char_attendant_{tier_name}_sheet.png", state_map)

    # 2. Cashier, Manager, Security Guard
    special_staff = [
        ("cashier", 0, "bun", HAIR_COLORS[0], C["white"], C["orange_m"], C["blue_d"], "none", C["blue_m"], ("idle", "celebrate")),
        ("manager", 1, "short", HAIR_COLORS[1], C["white"], C["orange_m"], C["vip_dark"], "none", C["blue_m"], ("idle", "walk")),
        ("guard", 2, "short", HAIR_COLORS[4], C["blue_pale"], C["yellow"], C["blue_d"], "kepi", C["blue_d"], ("idle", "walk")),
    ]
    for role, skin, hstyle, hcol, shirt, acc, pants, hat, hatc, states in special_staff:
        all_f = []
        smap = {}
        idx = 0
        for st in states:
            smap[st] = []
            for f in range(4):
                im = draw_chibi_16x32(skin, hstyle, hcol, shirt, acc, pants, hat, hatc, st, f)
                save_png(im, f"characters/char_{role}_{st}_0{f + 1}.png")
                if f < 2:
                    save_png(im, f"characters/char_{role}_{st}_{f}.png")
                all_f.append(im)
                smap[st].append(idx)
                idx += 1
        save_sheet_and_json(all_f, f"characters/sheets/char_{role}_sheet.png", smap)

    # 3. 12 Diverse Chibi Guests / Pedestrians!
    guest_recipes = [
        (0, "bob",      HAIR_COLORS[0], C["pink"],       None, C["blue_d"],    "none",  C["white"]),
        (1, "short",    HAIR_COLORS[0], C["yellow"],     None, C["gray_d"],    "cap",   C["orange_m"]),
        (2, "ponytail", HAIR_COLORS[1], C["mint"],       None, C["blue_d"],    "nonla", C["burlap"]),
        (0, "spiky",    HAIR_COLORS[3], C["purple"],     None, C["vip_dark"],  "none",  C["white"]),
        (3, "short",    HAIR_COLORS[0], C["orange_m"],   None, C["wood_d"],    "none",  C["white"]),
        (1, "bun",      HAIR_COLORS[0], C["red_bright"], None, C["blue_d"],    "none",  C["white"]),
        (2, "beard",    HAIR_COLORS[4], C["white"],      C["blue_m"], C["gray_d"], "none", C["white"]),
        (0, "bob",      HAIR_COLORS[2], C["green_m"],    None, C["wood_d"],    "nonla", C["burlap"]),
        (1, "spiky",    HAIR_COLORS[0], C["blue_h"],     None, C["vip_dark"],  "cap",   C["green_m"]),
        (3, "bun",      HAIR_COLORS[0], C["yellow_h"],   None, C["purple"],    "none",  C["white"]),
        (2, "short",    HAIR_COLORS[1], C["teal"],       None, C["gray_d"],    "none",  C["white"]),
        (0, "ponytail", HAIR_COLORS[0], C["orange_h"],   None, C["blue_d"],    "none",  C["white"]),
    ]
    for g_idx, (skin, hstyle, hcol, shirt, acc, pants, hat, hatc) in enumerate(guest_recipes, start=1):
        gid = f"{g_idx:02d}"
        frames = []
        for f in range(2):
            im_i = draw_chibi_16x32(skin, hstyle, hcol, shirt, acc, pants, hat, hatc, "idle", f)
            save_png(im_i, f"characters/char_guest_{gid}_idle_0{f + 1}.png")
            frames.append(im_i)
        for f in range(4):
            im_w = draw_chibi_16x32(skin, hstyle, hcol, shirt, acc, pants, hat, hatc, "walk", f)
            save_png(im_w, f"characters/char_guest_{gid}_walk_0{f + 1}.png")
            frames.append(im_w)
        save_sheet_and_json(frames, f"characters/sheets/char_guest_{gid}_sheet.png", {"idle": [0, 1], "walk": [2, 3, 4, 5]})


# =============================================================================
# 3. 12x12 EMOTE BUBBLES (happy, angry, wait, money, heart)
# =============================================================================

def generate_emotes() -> None:
    def bubble() -> Image.Image:
        im = new_img(12, 12)
        box(im, 1, 0, 10, 9, C["white"], C["out"])
        px(im, 5, 10, C["white"]); px(im, 6, 10, C["white"])
        px(im, 5, 11, C["out"]); px(im, 4, 10, C["out"]); px(im, 7, 10, C["out"])
        return im

    # Happy (smiley face)
    h = bubble()
    ellipse(h, 3, 2, 8, 7, C["yellow"], C["out"])
    px(h, 4, 4, C["out"]); px(h, 7, 4, C["out"])
    rect(h, 4, 6, 7, 6, C["out"])
    save_png(h, "fx/fx_emote_happy_01.png")

    # Angry (red scowl)
    a = bubble()
    rect(a, 2, 1, 9, 8, C["red_bright"])
    px(a, 3, 3, C["white"]); px(a, 4, 4, C["white"])
    px(a, 8, 3, C["white"]); px(a, 7, 4, C["white"])
    rect(a, 4, 6, 7, 6, C["white"])
    save_png(a, "fx/fx_emote_angry_01.png")

    # Wait (hourglass / clock dots)
    w = bubble()
    rect(w, 3, 2, 8, 2, C["orange_m"])
    rect(w, 4, 3, 7, 4, C["yellow"])
    rect(w, 5, 5, 6, 5, C["orange_d"])
    rect(w, 4, 6, 7, 7, C["yellow"])
    rect(w, 3, 8, 8, 8, C["orange_m"])
    save_png(w, "fx/fx_emote_wait_01.png")

    # Money (gold $)
    m = bubble()
    rect(m, 4, 2, 7, 2, C["green_d"])
    rect(m, 4, 4, 7, 4, C["green_d"])
    rect(m, 4, 6, 7, 6, C["green_d"])
    px(m, 4, 3, C["green_d"]); px(m, 7, 5, C["green_d"])
    rect(m, 5, 1, 6, 7, C["yellow"])
    save_png(m, "fx/fx_emote_money_01.png")

    # Heart
    ht = bubble()
    rect(ht, 3, 3, 4, 5, C["red_bright"])
    rect(ht, 7, 3, 8, 5, C["red_bright"])
    rect(ht, 4, 4, 7, 6, C["red_bright"])
    rect(ht, 5, 7, 6, 7, C["red_bright"])
    px(ht, 4, 3, C["pink"])
    save_png(ht, "fx/fx_emote_heart_01.png")


def render_a3_showcase() -> None:
    """Renders 2 visual proofs: (1) Sprite Sheet Showcase + (2) Live Station populated with cars, staff & guests."""
    # 1. Clean Showcase Sheet (480x270 upscaled 2x)
    sc = Image.new("RGBA", (480, 270), (42, 50, 68, 255))
    d = ImageDraw.Draw(sc)
    d.rectangle([6, 6, 473, 263], fill=(64, 74, 96, 255), outline=C["white"], width=2)

    def paste_rel(rel: str, x: int, y: int) -> None:
        im = Image.open(SPRITES / rel).convert("RGBA")
        sc.alpha_composite(im, (x, y))

    # Row 1: All 6 Vehicles + Cargo & Tet variants!
    veh_list = [
        ("vehicles/vehicle_motorbike_run_01.png", 18, 26),
        ("vehicles/vehicle_motorbike_cargo_run_01.png", 62, 26),
        ("vehicles/vehicle_threewheeler_run_01.png", 108, 22),
        ("vehicles/vehicle_taxi_run_01.png", 166, 20),
        ("vehicles/vehicle_vip_run_01.png", 232, 20),
        ("vehicles/vehicle_truck_run_01.png", 304, 14),
        ("vehicles/vehicle_truck_tet_run_01.png", 390, 14),
    ]
    for rel, vx, vy in veh_list:
        paste_rel(rel, vx, vy)
    paste_rel("vehicles/vehicle_tanker_run_01.png", 24, 68)

    # Row 2: Staff (3 uniform tiers of Attendant + Cashier + Manager + Guard) + 5 Emotes
    staff_row = [
        "characters/char_attendant_lv1_pump_02.png",
        "characters/char_attendant_lv2_pump_02.png",
        "characters/char_attendant_lv3_pump_02.png",
        "characters/char_attendant_lv3_cash_01.png",
        "characters/char_attendant_lv3_celebrate_02.png",
        "characters/char_cashier_idle_01.png",
        "characters/char_manager_walk_02.png",
        "characters/char_guard_walk_02.png",
    ]
    for i, rel in enumerate(staff_row):
        paste_rel(rel, 140 + i * 28, 76)

    for i, emo in enumerate(["happy", "angry", "wait", "money", "heart"]):
        paste_rel(f"fx/fx_emote_{emo}_01.png", 384 + i * 16, 86)

    # Row 3: All 12 Chibi Guests!
    for g in range(1, 13):
        paste_rel(f"characters/char_guest_{g:02d}_walk_02.png", 20 + (g - 1) * 37, 134)

    # Row 4: Populated Live Station Strip preview on bottom half? Better: render separate full populated 480x270 scene!
    out_sheet = Path(r"C:\Users\Acer\.gemini\antigravity\brain\ae85c10f-dc1a-47ff-8ae5-c4bb875d2c3d\a3_sprites_showcase.png")
    sc.crop((0, 0, 480, 184)).resize((960, 368), Image.Resampling.NEAREST).save(out_sheet, "PNG")

    # 2. Full populated 480x270 StationView with Y-sorted vehicles, staff & 12 guests!
    base_station = Image.open(ROOT / "docs/a2_station_preview_480x270.png").convert("RGBA")
    entities: list[tuple[int, Image.Image, int, int]] = []

    def add_ent(rel: str, cx: int, foot_y: int) -> None:
        im = Image.open(SPRITES / rel).convert("RGBA")
        entities.append((foot_y, im, cx - im.width // 2, foot_y - im.height))

    # Staff working at pumps, shop & patrolling
    add_ent("characters/char_attendant_lv3_pump_02.png", 180, 186)
    add_ent("characters/char_attendant_lv3_cash_01.png", 248, 186)
    add_ent("characters/char_cashier_idle_01.png", 358, 194)
    add_ent("characters/char_manager_walk_02.png", 296, 196)
    add_ent("characters/char_guard_idle_01.png", 118, 198)

    # Vehicles at pump bays & road (3/4 top-down!)
    add_ent("vehicles/vehicle_motorbike_cargo_run_01.png", 196, 206)
    add_ent("vehicles/vehicle_taxi_run_01.png", 268, 208)
    add_ent("vehicles/vehicle_truck_tet_run_01.png", 374, 248)
    add_ent("vehicles/vehicle_vip_run_01.png", 104, 232)
    add_ent("vehicles/vehicle_threewheeler_run_01.png", 218, 250)

    # Lively pedestrians & guests strolling!
    guest_spots = [
        (1, 78, 198), (2, 132, 204), (3, 336, 206), (4, 392, 206),
        (5, 434, 208), (6, 24, 212), (8, 318, 212), (9, 456, 214),
    ]
    for gid, gx, gy in guest_spots:
        add_ent(f"characters/char_guest_{gid:02d}_walk_02.png", gx, gy)

    entities.sort(key=lambda item: item[0])
    for _, im, px_x, px_y in entities:
        base_station.alpha_composite(im, (px_x, px_y))

    # Add a couple floating emotes above characters
    base_station.alpha_composite(Image.open(SPRITES / "fx/fx_emote_happy_01.png").convert("RGBA"), (242, 144))
    base_station.alpha_composite(Image.open(SPRITES / "fx/fx_emote_heart_01.png").convert("RGBA"), (352, 152))

    out_live = Path(r"C:\Users\Acer\.gemini\antigravity\brain\ae85c10f-dc1a-47ff-8ae5-c4bb875d2c3d\a3_live_station_preview.png")
    base_station.resize((960, 540), Image.Resampling.NEAREST).save(out_live, "PNG")
    print("[OK] Rendered A3 sprite showcase & live populated station preview.")


def main() -> None:
    generate_all_vehicles()
    generate_all_characters()
    generate_emotes()
    render_a3_showcase()
    print("[OK] Generated all A3 3/4 vehicles, 3-tier staff, 12 chibi guests, and 5 emotes.")


if __name__ == "__main__":
    main()
