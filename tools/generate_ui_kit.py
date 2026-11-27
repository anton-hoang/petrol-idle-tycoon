#!/usr/bin/env python3
"""
High-Craft Mobile Pixel Art UI Kit Generator (Strixel warm ribbon + tactile 3D pixel buttons).
Generates 9-slice panels, red ribbon title banners, HUD pills, tactile pressed/normal/disabled
buttons (green/gold/blue/red/gray/dock), and crisp 16x16 icons.
"""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
UI_DIR = ROOT / "assets/sprites/ui"

C = {
    "out": (32, 22, 28, 255),          # Warm espresso outline
    "shadow": (20, 14, 20, 175),       # Hard pixel shadow
    "panel_bg": (96, 40, 42, 255),     # Warm brown-red modal panel
    "panel_hi": (128, 56, 52, 255),
    "panel_d": (68, 26, 30, 255),
    "cream": (246, 232, 202, 255),     # Cream trim / card fill
    "cream_hi": (254, 246, 224, 255),
    "cream_d": (214, 194, 158, 255),
    "ribbon": (196, 58, 50, 255),      # Festive red ribbon
    "ribbon_hi": (232, 94, 72, 255),
    "ribbon_d": (132, 34, 34, 255),
    "navy": (36, 44, 68, 255),         # Top HUD dark pill
    "navy_hi": (56, 68, 102, 255),
    "navy_d": (22, 28, 44, 255),
    "green": (66, 152, 74, 255),
    "green_hi": (112, 198, 94, 255),
    "green_d": (40, 102, 48, 255),
    "gold": (238, 180, 44, 255),
    "gold_hi": (255, 224, 104, 255),
    "gold_d": (182, 118, 24, 255),
    "blue": (36, 96, 198, 255),
    "blue_hi": (84, 148, 238, 255),
    "blue_d": (22, 58, 134, 255),
    "red": (204, 60, 52, 255),
    "red_hi": (240, 104, 84, 255),
    "red_d": (140, 36, 34, 255),
    "gray": (106, 112, 128, 255),
    "gray_hi": (138, 144, 160, 255),
    "gray_d": (70, 74, 88, 255),
    "dock_bg": (46, 34, 42, 255),
    "dock_hi": (72, 52, 60, 255),
    "orange": (236, 116, 34, 255),
    "white": (248, 248, 252, 255),
    "clear": (0, 0, 0, 0),
}


def new_img(w: int, h: int) -> Image.Image:
    return Image.new("RGBA", (w, h), C["clear"])


def save_ui(im: Image.Image, name: str) -> None:
    UI_DIR.mkdir(parents=True, exist_ok=True)
    im.save(UI_DIR / name, "PNG")


def rect(im: Image.Image, x0: int, y0: int, x1: int, y1: int, col: tuple) -> None:
    ImageDraw.Draw(im).rectangle([x0, y0, x1, y1], fill=col)


def box(im: Image.Image, x0: int, y0: int, x1: int, y1: int, fill: tuple, outline=C["out"]) -> None:
    ImageDraw.Draw(im).rectangle([x0, y0, x1, y1], fill=fill, outline=outline)


def make_button_9slice(mid: tuple, hi: tuple, dark: tuple, pressed: bool) -> Image.Image:
    # 28x24 tactile 3D pixel button with 2px espresso outline & bottom lip
    im = new_img(28, 24)
    oy = 2 if pressed else 0
    if not pressed:
        rect(im, 2, 4, 27, 23, C["shadow"])          # Hard drop shadow
    # Outer 2px border
    rect(im, 0, oy, 25, 21 + (2 if pressed else 0), C["out"])
    # Main face
    top_y = 2 + oy
    bot_y = 19 + (2 if pressed else 0)
    rect(im, 2, top_y, 23, bot_y, mid)
    # Crisp 2px top highlight bevel
    rect(im, 2, top_y, 23, top_y + 1, hi)
    # Corner shine dots
    im.putpixel((3, top_y + 2), hi)
    # 3px tactile bottom lip (1px when pressed!)
    lip = 1 if pressed else 3
    rect(im, 2, bot_y - lip + 1, 23, bot_y, dark)
    return im


def generate_panels_and_buttons() -> None:
    # 1. Warm Terracotta/Brown-Red Modal Panel (32x32, 9-slice margin 6)
    pan = new_img(32, 32)
    rect(pan, 3, 3, 31, 31, C["shadow"])             # Hard drop shadow
    rect(pan, 0, 0, 29, 29, C["out"])                # 2px outer outline
    rect(pan, 2, 2, 27, 27, C["cream"])              # Bright cream inner frame
    rect(pan, 3, 3, 26, 26, C["cream_d"])            # Frame bevel
    rect(pan, 4, 4, 25, 25, C["panel_bg"])           # Warm brown-red interior
    rect(pan, 4, 4, 25, 5, C["panel_hi"])
    rect(pan, 4, 24, 25, 25, C["panel_d"])
    save_ui(pan, "ui_panel_warm_01.png")

    # 2. Warm Cream Content Card (24x24, 9-slice margin 5)
    card = new_img(24, 24)
    rect(card, 1, 2, 23, 23, C["shadow"])
    rect(card, 0, 0, 22, 21, C["out"])
    rect(card, 2, 2, 20, 19, C["cream"])
    rect(card, 2, 2, 20, 3, C["cream_hi"])
    rect(card, 2, 18, 20, 19, C["cream_d"])
    save_ui(card, "ui_card_cream_01.png")

    # 3. Red Ribbon Title Banner (64x22, 9-slice margin L=14, R=14, T=5, B=5)
    rib = new_img(64, 22)
    # Left & Right folded ribbon tails
    rect(rib, 0, 4, 12, 20, C["out"])
    rect(rib, 2, 6, 11, 18, C["ribbon_d"])
    rect(rib, 0, 10, 4, 14, C["clear"])              # V-notch left tail
    rect(rib, 51, 4, 63, 20, C["out"])
    rect(rib, 52, 6, 61, 18, C["ribbon_d"])
    rect(rib, 59, 10, 63, 14, C["clear"])            # V-notch right tail
    # Center bright red banner
    rect(rib, 9, 2, 54, 19, C["shadow"])
    rect(rib, 8, 0, 55, 17, C["out"])
    rect(rib, 10, 2, 53, 15, C["ribbon"])
    rect(rib, 10, 2, 53, 3, C["ribbon_hi"])
    rect(rib, 10, 14, 53, 15, C["ribbon_d"])
    # Gold stitching trim
    rect(rib, 11, 4, 52, 4, C["gold_hi"])
    rect(rib, 11, 13, 52, 13, C["gold"])
    save_ui(rib, "ui_ribbon_red_01.png")

    # 4. Dark Navy HUD Pill (24x20, 9-slice margin 4)
    pill = new_img(24, 20)
    rect(pill, 1, 2, 23, 19, C["shadow"])
    rect(pill, 0, 0, 22, 18, C["out"])
    rect(pill, 2, 2, 20, 16, C["navy"])
    rect(pill, 2, 2, 20, 3, C["navy_hi"])
    rect(pill, 2, 15, 20, 16, C["navy_d"])
    save_ui(pill, "ui_hud_pill_01.png")

    # 5. Mobile Bottom Dock Bar Background (24x24)
    dock = new_img(24, 24)
    rect(dock, 0, 0, 23, 23, C["dock_bg"])
    rect(dock, 0, 0, 23, 1, C["out"])
    rect(dock, 0, 2, 23, 3, C["cream_d"])
    rect(dock, 0, 4, 23, 5, C["dock_hi"])
    save_ui(dock, "ui_dock_bar_01.png")

    # 6. Tactile 3D Buttons (Green / Gold / Blue / Red / Gray / Nav)
    variants = [
        ("green", C["green"], C["green_hi"], C["green_d"]),
        ("gold", C["gold"], C["gold_hi"], C["gold_d"]),
        ("blue", C["blue"], C["blue_hi"], C["blue_d"]),
        ("red", C["red"], C["red_hi"], C["red_d"]),
        ("dark", C["navy"], C["navy_hi"], C["navy_d"]),
    ]
    for name, mid, hi, dark in variants:
        save_ui(make_button_9slice(mid, hi, dark, False), f"ui_btn_{name}_normal_01.png")
        save_ui(make_button_9slice(mid, hi, dark, True), f"ui_btn_{name}_pressed_01.png")
    save_ui(make_button_9slice(C["gray"], C["gray_hi"], C["gray_d"], False), "ui_btn_gray_disabled_01.png")

    # 7. New Crisp 16x16 Mobile Icons (Map, Zoom, Ad, Prestige Star)
    # Map icon
    ic_map = new_img(16, 16)
    box(ic_map, 1, 3, 14, 13, C["cream"], C["out"])
    rect(ic_map, 2, 4, 6, 12, C["green"])
    rect(ic_map, 7, 4, 10, 12, C["green_hi"])
    rect(ic_map, 11, 4, 13, 12, C["blue_hi"])
    rect(ic_map, 2, 8, 13, 9, C["gray_d"])
    box(ic_map, 6, 5, 9, 8, C["orange"], C["out"])
    save_ui(ic_map, "ui_icon_map_0.png")

    # Zoom / Overview icon
    ic_z = new_img(16, 16)
    ImageDraw.Draw(ic_z).ellipse([2, 2, 10, 10], fill=C["blue_hi"], outline=C["out"])
    ImageDraw.Draw(ic_z).ellipse([4, 4, 8, 8], fill=C["cream_hi"])
    ImageDraw.Draw(ic_z).line([9, 9, 13, 13], fill=C["out"], width=3)
    ImageDraw.Draw(ic_z).line([10, 10, 13, 13], fill=C["gold"], width=1)
    save_ui(ic_z, "ui_icon_zoom_0.png")

    # Ad play icon
    ic_ad = new_img(16, 16)
    box(ic_ad, 1, 3, 14, 12, C["gold"], C["out"])
    ImageDraw.Draw(ic_ad).polygon([(6, 5), (6, 10), (11, 7)], fill=C["red"], outline=C["out"])
    save_ui(ic_ad, "ui_icon_ad_0.png")

    # Prestige crown/medal icon
    ic_pr = new_img(16, 16)
    ImageDraw.Draw(ic_pr).polygon([(2, 11), (2, 5), (5, 8), (8, 3), (11, 8), (14, 5), (14, 11)], fill=C["gold"], outline=C["out"])
    rect(ic_pr, 3, 10, 12, 12, C["orange"])
    save_ui(ic_pr, "ui_icon_prestige_0.png")

    print("[OK] Generated warm pixel UI kit (panels, red ribbon, tactile 3D buttons, mobile icons).")


if __name__ == "__main__":
    generate_panels_and_buttons()
