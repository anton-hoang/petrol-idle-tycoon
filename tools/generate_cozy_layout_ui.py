#!/usr/bin/env python3
"""
Generates cozy mobile pixel-art UI kit matching the 3 user reference images:
1. Blue scalloped awning header + red emblem title badge ("Xây")
2. Warm cream parchment modal with wooden frame & folder tabs (gold active / wood inactive)
3. Cream currency pills + coral "+" button + dark 5-slot dock + elevated blue center "Xây" card
4. Big tactile green "+" build button + gray locked slot frame + lock icon
5. Character dialogue box + blue speaker nameplate (Reference Image 2)
6. 270x480 vertical cozy pixel-art Splash / Loading Screen illustration (Reference Image 3)
"""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
UI_DIR = ROOT / "assets/sprites/ui"
UI_DIR.mkdir(parents=True, exist_ok=True)

OUT = (42, 28, 24, 255)          # Warm espresso dark brown outline
OUT_SOFT = (86, 56, 40, 255)
CREAM_BG = (255, 247, 223, 255)  # Warm cream parchment
CREAM_SH = (238, 224, 192, 255)
WOOD_HI = (206, 146, 98, 255)
WOOD_M = (168, 108, 66, 255)
WOOD_D = (122, 74, 44, 255)
BLUE_AWN_HI = (118, 198, 244, 255)
BLUE_AWN_M = (74, 162, 224, 255)
BLUE_AWN_D = (44, 114, 178, 255)
RED_HI = (248, 112, 102, 255)
RED_M = (224, 72, 66, 255)
RED_D = (168, 42, 42, 255)
GOLD_HI = (255, 232, 126, 255)
GOLD_M = (246, 200, 74, 255)
GOLD_D = (198, 142, 36, 255)
GREEN_HI = (154, 234, 118, 255)
GREEN_M = (106, 198, 76, 255)
GREEN_D = (62, 144, 46, 255)
CORAL_HI = (252, 152, 114, 255)
CORAL_M = (232, 108, 74, 255)
CORAL_D = (176, 66, 44, 255)
DOCK_BG = (48, 38, 36, 255)
DOCK_TOP = (86, 68, 60, 255)
SLOT_BG = (152, 142, 126, 255)
SLOT_IN = (172, 162, 144, 255)
WHITE = (255, 252, 244, 255)
CLEAR = (0, 0, 0, 0)


def save_ui(im: Image.Image, name: str) -> None:
    im.save(UI_DIR / name, "PNG")


def rect(im, x0, y0, x1, y1, col):
    ImageDraw.Draw(im).rectangle([x0, y0, x1, y1], fill=col)


def box(im, x0, y0, x1, y1, fill, outline=OUT):
    ImageDraw.Draw(im).rectangle([x0, y0, x1, y1], fill=fill, outline=outline)


def rbox(im, x0, y0, x1, y1, radius, fill, outline=OUT, width=1):
    ImageDraw.Draw(im).rounded_rectangle([x0, y0, x1, y1], radius=radius, fill=fill, outline=outline, width=width)


def gen_awning_blue() -> None:
    """240x28 striped blue scalloped shop awning (Reference Image 1 top)."""
    w, h = 240, 28
    im = Image.new("RGBA", (w, h), CLEAR)
    d = ImageDraw.Draw(im)
    # 8 rounded scalloped awning panels
    seg_w = w // 8
    for i in range(8):
        x0 = i * seg_w
        x1 = x0 + seg_w - 1
        col_m = BLUE_AWN_M if i % 2 == 0 else BLUE_AWN_HI
        col_top = BLUE_AWN_HI if i % 2 == 0 else WHITE
        # Main flap
        box(im, x0, 2, x1, 20, col_m, OUT)
        rect(im, x0 + 1, 3, x1 - 1, 5, col_top)
        # Bottom rounded white trim + blue scallop
        d.pieslice([x0, 12, x1, 26], 0, 180, fill=BLUE_AWN_D, outline=OUT)
        d.pieslice([x0 + 1, 10, x1 - 1, 24], 0, 180, fill=col_m)
        d.arc([x0 + 2, 11, x1 - 2, 23], 15, 165, fill=WHITE, width=2)
    # Top wooden ridge bar
    box(im, 0, 0, w - 1, 4, WOOD_M, OUT)
    rect(im, 1, 1, w - 2, 2, WOOD_HI)
    save_ui(im, "ui_awning_blue_01.png")


def gen_title_badge_red() -> None:
    """72x24 festive red rounded emblem sitting on the blue awning."""
    im = Image.new("RGBA", (72, 24), CLEAR)
    rbox(im, 1, 2, 70, 22, 6, OUT, OUT)
    rbox(im, 1, 1, 70, 20, 6, WHITE, OUT)
    rbox(im, 3, 3, 68, 18, 4, RED_M, RED_D)
    rect(im, 6, 4, 65, 6, RED_HI)
    # Cute swirl accents left & right
    ImageDraw.Draw(im).ellipse([5, 7, 11, 13], outline=GOLD_HI)
    ImageDraw.Draw(im).ellipse([60, 7, 66, 13], outline=GOLD_HI)
    save_ui(im, "ui_title_badge_red_01.png")


def gen_parchment_modal() -> None:
    """36x36 warm cream parchment modal with brown wooden border (9-slice)."""
    im = Image.new("RGBA", (36, 36), CLEAR)
    box(im, 0, 0, 35, 35, WOOD_M, OUT)
    rect(im, 1, 1, 34, 2, WOOD_HI)
    rect(im, 1, 33, 34, 34, WOOD_D)
    box(im, 4, 4, 31, 31, CREAM_BG, OUT)
    rect(im, 5, 5, 30, 6, WHITE)
    rect(im, 5, 29, 30, 30, CREAM_SH)
    save_ui(im, "ui_parchment_modal_01.png")


def gen_folder_tabs() -> None:
    """32x20 folder tabs: active gold vs inactive terracotta wood."""
    # Active gold tab
    act = Image.new("RGBA", (32, 20), CLEAR)
    rbox(act, 0, 0, 31, 19, 4, GOLD_M, OUT)
    rect(act, 2, 2, 29, 4, GOLD_HI)
    rect(act, 1, 17, 30, 19, GOLD_M)  # open bottom blends into body
    save_ui(act, "ui_tab_active_gold_01.png")

    # Inactive wood tab
    inact = Image.new("RGBA", (32, 20), CLEAR)
    rbox(inact, 0, 2, 31, 19, 4, WOOD_M, OUT)
    rect(inact, 2, 4, 29, 5, WOOD_HI)
    rect(inact, 1, 17, 30, 18, WOOD_D)
    save_ui(inact, "ui_tab_inactive_wood_01.png")


def gen_currency_pill_and_plus() -> None:
    """Cream top-right currency pill + coral '+' button (Reference Image 1 & 2)."""
    pill = Image.new("RGBA", (28, 20), CLEAR)
    rbox(pill, 0, 1, 27, 19, 4, OUT, OUT)
    rbox(pill, 0, 0, 27, 18, 4, CREAM_BG, OUT)
    rect(pill, 2, 2, 25, 3, WHITE)
    rect(pill, 2, 16, 25, 17, CREAM_SH)
    save_ui(pill, "ui_currency_pill_cream_01.png")

    for state, dy in [("normal", 0), ("pressed", 1)]:
        btn = Image.new("RGBA", (18, 18), CLEAR)
        rbox(btn, 0, 1 + dy, 17, 17, 4, OUT, OUT)
        rbox(btn, 0, dy, 17, 16, 4, CORAL_M, OUT)
        rect(btn, 2, 2 + dy, 15, 3 + dy, CORAL_HI)
        rect(btn, 2, 14, 15, 15, CORAL_D)
        # White "+" sign
        rect(btn, 7, 4 + dy, 10, 12 + dy, WHITE)
        rect(btn, 4, 7 + dy, 13, 10 + dy, WHITE)
        save_ui(btn, f"ui_btn_plus_coral_{state}_01.png")


def gen_green_plus_and_slot() -> None:
    """Reference Image 1 build card 3-slot frame, price pill, lock icon & big green '+' buy button."""
    # Gray preview slot frame (24x24 9-slice)
    slot = Image.new("RGBA", (24, 24), CLEAR)
    box(slot, 0, 0, 23, 23, SLOT_BG, OUT)
    box(slot, 2, 2, 21, 21, SLOT_IN, OUT_SOFT)
    save_ui(slot, "ui_build_slot_01.png")

    # Dark translucent price pill (24x16 9-slice)
    pp = Image.new("RGBA", (24, 16), CLEAR)
    rbox(pp, 0, 0, 23, 15, 6, (34, 26, 24, 224), OUT)
    save_ui(pp, "ui_price_pill_dark_01.png")

    # Big tactile green '+' button (28x28 normal & pressed)
    for state, dy in [("normal", 0), ("pressed", 2)]:
        g = Image.new("RGBA", (28, 28), CLEAR)
        rbox(g, 0, 2, 27, 27, 5, OUT, OUT)
        rbox(g, 0, dy, 27, 25, 5, GREEN_M, OUT)
        rect(g, 2, 2 + dy, 25, 4 + dy, GREEN_HI)
        rect(g, 2, 22, 25, 24, GREEN_D)
        # Bold white "+" cross
        box(g, 11, 6 + dy, 16, 20 + dy, WHITE, GREEN_D)
        box(g, 6, 11 + dy, 21, 16 + dy, WHITE, GREEN_D)
        rect(g, 12, 7 + dy, 15, 19 + dy, WHITE)
        rect(g, 7, 12 + dy, 20, 15 + dy, WHITE)
        save_ui(g, f"ui_btn_plus_green_{state}_01.png")

    # Tiny crisp lock icon (14x14)
    lk = Image.new("RGBA", (14, 14), CLEAR)
    d = ImageDraw.Draw(lk)
    d.arc([3, 1, 10, 8], 180, 360, fill=OUT, width=2)
    rbox(lk, 2, 6, 11, 13, 2, (58, 48, 44, 255), OUT)
    rect(lk, 6, 8, 7, 11, CREAM_BG)
    save_ui(lk, "ui_icon_lock_0.png")


def gen_dock_and_center_hero() -> None:
    """Reference Image 1 & 2 dark 5-slot bottom dock + elevated blue center 'Xây' card."""
    dock = Image.new("RGBA", (24, 24), CLEAR)
    rect(dock, 0, 0, 23, 23, DOCK_BG)
    rect(dock, 0, 0, 23, 1, OUT)
    rect(dock, 0, 2, 23, 3, DOCK_TOP)
    save_ui(dock, "ui_dock_dark_01.png")

    for state, dy in [("normal", 0), ("pressed", 2)]:
        hero = Image.new("RGBA", (32, 32), CLEAR)
        rbox(hero, 0, 2, 31, 31, 6, OUT, OUT)
        rbox(hero, 0, dy, 31, 29, 6, BLUE_AWN_D, OUT)
        rbox(hero, 2, 2 + dy, 29, 27, 4, BLUE_AWN_M, BLUE_AWN_HI)
        rect(hero, 4, 3 + dy, 27, 5 + dy, BLUE_AWN_HI)
        save_ui(hero, f"ui_dock_center_blue_{state}_01.png")


def gen_dialogue_and_nameplate() -> None:
    """Reference Image 2 warm cream dialogue box + blue beveled speaker nameplate."""
    dlg = Image.new("RGBA", (36, 36), CLEAR)
    rbox(dlg, 0, 0, 35, 35, 5, WOOD_M, OUT)
    rect(dlg, 2, 2, 33, 5, WOOD_HI)
    box(dlg, 3, 6, 32, 32, CREAM_BG, OUT)
    rect(dlg, 4, 7, 31, 8, WHITE)
    rect(dlg, 4, 30, 31, 31, CREAM_SH)
    save_ui(dlg, "ui_dialogue_box_01.png")

    np = Image.new("RGBA", (48, 18), CLEAR)
    d = ImageDraw.Draw(np)
    d.polygon([(5, 0), (42, 0), (47, 8), (42, 17), (5, 17), (0, 8)], fill=WHITE, outline=OUT)
    d.polygon([(6, 2), (41, 2), (45, 8), (41, 15), (6, 15), (2, 8)], fill=BLUE_AWN_M, outline=BLUE_AWN_D)
    rect(np, 8, 3, 39, 5, BLUE_AWN_HI)
    save_ui(np, "ui_nameplate_blue_01.png")


def gen_splash_art() -> None:
    """270x480 cozy vertical pixel-art Splash / Loading screen inspired by Reference Image 3."""
    W, H = 270, 480
    im = Image.new("RGBA", (W, H), (54, 42, 38, 255))
    d = ImageDraw.Draw(im)

    # 1. Warm evening sunset sky & station roof canopy at top (y = 0..145)
    for y in range(0, 150):
        t = y / 150.0
        r = int(252 - t * 38)
        g = int(208 - t * 48)
        b = int(136 - t * 44)
        rect(im, 0, y, W - 1, y, (r, g, b, 255))

    # Cozy tile canopy eaves (top arch inspired by Image 3)
    d.polygon([(0, 44), (36, 14), (234, 14), (270, 44), (270, 108), (0, 108)], fill=(66, 72, 88, 255), outline=OUT)
    rect(im, 0, 46, W - 1, 96, RED_M)
    rect(im, 0, 46, W - 1, 52, RED_HI)
    rect(im, 0, 92, W - 1, 96, RED_D)
    # Corrugated roof overhang ridges (y = 98..122)
    box(im, 0, 98, W - 1, 120, (78, 86, 104, 255), OUT)
    for rx in range(0, W, 14):
        box(im, rx, 98, rx + 12, 118, (96, 106, 126, 255), OUT)
        rect(im, rx + 2, 100, rx + 10, 104, (132, 142, 162, 255))

    # Hanging royal-blue noren / shop flags + glowing warm lanterns!
    for i in range(6):
        fx = 8 + i * 43
        box(im, fx, 120, fx + 36, 154, (44, 72, 146, 255), OUT)
        rect(im, fx + 4, 126, fx + 32, 130, (74, 112, 198, 255))
        box(im, fx + 12, 134, fx + 24, 144, GOLD_M, OUT)

    # Warm glowing shop interior window (y = 154..284)
    rect(im, 0, 154, W - 1, 286, (254, 224, 134, 255))
    # Window shoji / warm glass grid
    for gx in range(0, W, 30):
        rect(im, gx, 154, gx + 3, 286, (186, 122, 62, 255))
    for gy in range(154, 286, 30):
        rect(im, 0, gy, W - 1, gy + 3, (186, 122, 62, 255))

    # Two warm hanging lanterns left & right (proper alpha-blended warm glow!)
    glow_layer = Image.new("RGBA", (W, H), CLEAR)
    gd = ImageDraw.Draw(glow_layer)
    for lx in (42, 228):
        gd.ellipse([lx - 26, 130, lx + 26, 186], fill=(255, 240, 170, 95))
    im.alpha_composite(glow_layer)
    for lx in (42, 228):
        rbox(im, lx - 14, 138, lx + 14, 174, 6, WHITE, OUT, 2)
        rect(im, lx - 10, 144, lx + 10, 168, (255, 246, 200, 255))
        box(im, lx - 10, 134, lx + 10, 140, OUT, OUT)
        box(im, lx - 10, 172, lx + 10, 178, OUT, OUT)

    # Wooden service counter (y = 246..306)
    box(im, 0, 246, W - 1, 266, WOOD_HI, OUT)
    box(im, 0, 266, W - 1, 310, WOOD_M, OUT)
    rect(im, 0, 298, W - 1, 310, WOOD_D)

    # Cozy tiled station floor (y = 310..480)
    rect(im, 0, 310, W - 1, H - 1, (164, 124, 88, 255))
    for fy in range(310, H, 18):
        rect(im, 0, fy, W - 1, fy + 1, (132, 94, 64, 255))
    for fx in range(0, W, 38):
        rect(im, fx, 310, fx + 1, H - 1, (132, 94, 64, 255))

    # Paste actual upscaled game sprites into the splash illustration for 100% art-style unity!
    staff_path = ROOT / "assets/sprites/characters/char_attendant_lv1_idle_01.png"
    if staff_path.exists():
        st = Image.open(staff_path).convert("RGBA").resize((64, 128), Image.NEAREST)
        im.alpha_composite(st, (103, 152))

    # Cute red-blue pump on left counter & golden coin stack on right counter
    pump_path = ROOT / "assets/sprites/buildings/bld_td_pump_lv2_active_01.png"
    if pump_path.exists():
        pmp = Image.open(pump_path).convert("RGBA").resize((48, 60), Image.NEAREST)
        im.alpha_composite(pmp, (28, 206))

    car_path = ROOT / "assets/sprites/vehicles/vehicle_taxi_run_01.png"
    if car_path.exists():
        car = Image.open(car_path).convert("RGBA").resize((124, 64), Image.NEAREST)
        im.alpha_composite(car, (16, 316))

    ev_path = ROOT / "assets/sprites/vehicles/vehicle_ev_run_01.png"
    if ev_path.exists():
        ev = Image.open(ev_path).convert("RGBA").resize((112, 56), Image.NEAREST)
        im.alpha_composite(ev, (142, 336))

    # Foreground dark gradient vignette at bottom for loading bar legibility (y = 390..480)
    for y in range(386, H):
        a = int(min(225, (y - 386) * 3.0))
        rect(im, 0, y, W - 1, y, (32, 22, 18, a))

    # Golden emblem plaque behind title text on the canopy (y = 32..90)
    rbox(im, 32, 32, 238, 88, 12, GOLD_D, OUT, 2)
    rbox(im, 36, 36, 234, 84, 10, (44, 72, 146, 255), GOLD_HI, 2)
    rect(im, 42, 40, 228, 44, BLUE_AWN_HI)
    # Fuel droplet icon inside plaque
    ic_fuel = UI_DIR / "ui_icon_fuel_0.png"
    if ic_fuel.exists():
        f_im = Image.open(ic_fuel).convert("RGBA").resize((24, 24), Image.NEAREST)
        im.alpha_composite(f_im, (46, 48))

    save_ui(im, "ui_splash_art_01.png")


def main() -> None:
    gen_awning_blue()
    gen_title_badge_red()
    gen_parchment_modal()
    gen_folder_tabs()
    gen_currency_pill_and_plus()
    gen_green_plus_and_slot()
    gen_dock_and_center_hero()
    gen_dialogue_and_nameplate()
    gen_splash_art()
    print("Generated all reference-matched cozy UI kit sprites + 270x480 Splash Art!")


if __name__ == "__main__":
    main()
