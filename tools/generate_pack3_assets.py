#!/usr/bin/env python3
"""
Generates crisp pixel-art sprites for Update Pack 3 ("Chiều Sâu Kinh Doanh & Tình Huống Bất Ngờ"):
1. 4 Vietnamese Convenience Store Shelf Icons (20x20):
   - ui_shelf_energy_01.png  (Nước tăng lực)
   - ui_shelf_coffee_01.png  (Cà phê phin)
   - ui_shelf_banhmi_01.png  (Bánh mì nóng)
   - ui_shelf_cargear_01.png (Phụ kiện ô tô)
2. Sneaky Burglar / Thief 16x32 (4 walk frames):
   - char_thief_walk_01..04.png
3. Active Event & Rush Hour FX/UI:
   - fx_smoke_01.png, fx_alert_red_01.png, fx_neon_glow_01.png
   - ui_icon_rush_0.png, ui_icon_convoy_0.png
"""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
UI_DIR = ROOT / "assets/sprites/ui"
CHAR_DIR = ROOT / "assets/sprites/characters"
FX_DIR = ROOT / "assets/sprites/fx"

for p in (UI_DIR, CHAR_DIR, FX_DIR):
    p.mkdir(parents=True, exist_ok=True)

OUT = (34, 26, 30, 255)
WHITE = (252, 248, 238, 255)
CLEAR = (0, 0, 0, 0)
SHADOW = (28, 28, 42, 92)
SKIN = (242, 198, 166, 255)
RED = (224, 58, 52, 255)
RED_HI = (252, 122, 108, 255)
GOLD = (250, 206, 56, 255)
GOLD_D = (196, 142, 26, 255)
GREEN = (62, 196, 86, 255)
GREEN_HI = (144, 244, 134, 255)
CYAN = (68, 224, 238, 255)
MAGENTA = (246, 88, 196, 255)
COFFEE = (96, 52, 30, 255)
MILK = (246, 236, 212, 255)
SILVER = (196, 208, 222, 255)
SILVER_D = (138, 152, 170, 255)
BREAD = (224, 158, 72, 255)
BREAD_HI = (250, 206, 122, 255)
BREAD_D = (168, 98, 38, 255)


def rect(im, x0, y0, x1, y1, col):
    ImageDraw.Draw(im).rectangle([x0, y0, x1, y1], fill=col)


def box(im, x0, y0, x1, y1, fill, outline=OUT):
    ImageDraw.Draw(im).rectangle([x0, y0, x1, y1], fill=fill, outline=outline)


def px(im, x, y, col):
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), col)


def gen_shelf_icons() -> None:
    # 1. Nước tăng lực (Energy Drink Can 20x20)
    im = Image.new("RGBA", (20, 20), CLEAR)
    box(im, 5, 3, 14, 17, (36, 136, 222, 255), OUT)
    box(im, 6, 2, 13, 4, SILVER, OUT)
    rect(im, 6, 5, 13, 16, (44, 168, 92, 255))
    rect(im, 6, 5, 8, 15, GREEN_HI)
    # Yellow lightning bolt on can
    d = ImageDraw.Draw(im)
    d.polygon([(11, 6), (8, 10), (10, 10), (9, 15), (12, 10), (10, 10)], fill=GOLD)
    im.save(UI_DIR / "ui_shelf_energy_01.png", "PNG")

    # 2. Cà phê phin (Vietnamese Phin Coffee 20x20)
    im = Image.new("RGBA", (20, 20), CLEAR)
    # Glass cup with white condensed milk at bottom & rich brown coffee
    box(im, 5, 9, 14, 18, WHITE, OUT)
    rect(im, 6, 10, 13, 15, COFFEE)
    rect(im, 6, 15, 13, 17, MILK)
    # Silver stainless phin filter perched on top of glass
    box(im, 4, 8, 15, 10, SILVER, OUT)
    box(im, 6, 3, 13, 8, SILVER, OUT)
    rect(im, 7, 4, 11, 5, WHITE)
    box(im, 8, 1, 11, 3, SILVER_D, OUT)
    im.save(UI_DIR / "ui_shelf_coffee_01.png", "PNG")

    # 3. Bánh mì nóng (Crusty Vietnamese Banh Mi 20x20)
    im = Image.new("RGBA", (20, 20), CLEAR)
    d = ImageDraw.Draw(im)
    d.ellipse([2, 6, 17, 15], fill=BREAD, outline=OUT)
    d.ellipse([4, 7, 15, 11], fill=BREAD_HI)
    # Fresh green herbs + red chili peeking out
    rect(im, 5, 9, 14, 11, GREEN)
    px(im, 7, 10, RED); px(im, 11, 9, RED); px(im, 13, 10, WHITE)
    # Diagonal crust score marks
    d.line([(6, 7), (8, 9)], fill=BREAD_D)
    d.line([(10, 7), (12, 9)], fill=BREAD_D)
    # Warm steam wisps on top
    px(im, 7, 4, WHITE); px(im, 8, 3, WHITE)
    px(im, 12, 4, WHITE); px(im, 13, 3, WHITE)
    im.save(UI_DIR / "ui_shelf_banhmi_01.png", "PNG")

    # 4. Phụ kiện ô tô (Car Gear / Steering Wheel + Oil Bottle 20x20)
    im = Image.new("RGBA", (20, 20), CLEAR)
    d = ImageDraw.Draw(im)
    d.ellipse([2, 4, 15, 17], fill=(56, 60, 74, 255), outline=OUT)
    d.ellipse([5, 7, 12, 14], fill=CLEAR, outline=OUT)
    rect(im, 4, 10, 13, 11, SILVER)
    rect(im, 8, 10, 9, 15, SILVER)
    # Mini red motor-oil bottle on right
    box(im, 12, 7, 18, 17, RED, OUT)
    rect(im, 14, 5, 16, 7, GOLD)
    rect(im, 13, 10, 17, 13, GOLD)
    im.save(UI_DIR / "ui_shelf_cargear_01.png", "PNG")


def gen_thief_frames() -> None:
    """16x32 sneaky burglar with black beanie, eye mask, striped shirt & loot bag."""
    for f in range(4):
        im = Image.new("RGBA", (16, 32), CLEAR)
        d = ImageDraw.Draw(im)
        bob = 1 if f % 2 == 1 else 0
        leg_l = -1 if f == 1 else (1 if f == 3 else 0)
        leg_r = -leg_l
        d.ellipse([3, 28, 12, 31], fill=SHADOW)

        # Dark pants & sneakers
        box(im, 4, 23 + leg_l, 7, 29 + min(0, leg_l), (42, 44, 56, 255), OUT)
        box(im, 8, 23 + leg_r, 11, 29 + min(0, leg_r), (42, 44, 56, 255), OUT)

        # Striped burglar shirt
        ty = 15 + bob
        box(im, 3, ty, 12, ty + 8, WHITE, OUT)
        rect(im, 4, ty + 1, 11, ty + 2, OUT)
        rect(im, 4, ty + 4, 11, ty + 5, OUT)
        rect(im, 4, ty + 7, 11, ty + 7, OUT)

        # Tan loot sack slung over shoulder
        d.ellipse([10, ty - 1, 15, ty + 6], fill=(198, 156, 98, 255), outline=OUT)

        # Arms
        box(im, 2, ty + 1, 4, ty + 5, OUT, OUT)

        # Head with black bandit mask & black beanie
        hy = 4 + bob
        box(im, 2, hy, 13, hy + 11, SKIN, OUT)
        box(im, 2, hy - 2, 13, hy + 3, (36, 36, 46, 255), OUT)
        rect(im, 4, hy - 1, 11, hy, (68, 68, 84, 255))
        # Black domino eye mask!
        rect(im, 3, hy + 4, 12, hy + 7, (32, 32, 42, 255))
        px(im, 5, hy + 5, WHITE)
        px(im, 10, hy + 5, WHITE)
        im.save(CHAR_DIR / f"char_thief_walk_0{f + 1}.png", "PNG")


def gen_fx_and_ui_icons() -> None:
    # 1. Engine Smoke Puff (12x12)
    sm = Image.new("RGBA", (12, 12), CLEAR)
    d = ImageDraw.Draw(sm)
    d.ellipse([2, 3, 9, 10], fill=(92, 96, 108, 210), outline=(54, 56, 68, 220))
    d.ellipse([4, 1, 10, 7], fill=(138, 142, 156, 200))
    sm.save(FX_DIR / "fx_smoke_01.png", "PNG")

    # 2. Pulsing Red Alert Badge '!' (16x16)
    al = Image.new("RGBA", (16, 16), CLEAR)
    d = ImageDraw.Draw(al)
    d.ellipse([1, 1, 14, 14], fill=RED, outline=OUT)
    d.ellipse([3, 2, 12, 6], fill=RED_HI)
    rect(al, 7, 4, 8, 9, WHITE)
    rect(al, 7, 11, 8, 12, WHITE)
    al.save(FX_DIR / "fx_alert_red_01.png", "PNG")

    # 3. Vibrant Rush Hour Neon Glow (32x32)
    ng = Image.new("RGBA", (32, 32), CLEAR)
    d = ImageDraw.Draw(ng)
    d.ellipse([1, 1, 30, 30], fill=(246, 88, 196, 65))
    d.ellipse([6, 6, 25, 25], fill=(68, 224, 238, 105))
    d.ellipse([11, 11, 20, 20], fill=(255, 246, 178, 165))
    ng.save(FX_DIR / "fx_neon_glow_01.png", "PNG")

    # 4. Rush Hour Flame/Lightning Icon (16x16)
    ri = Image.new("RGBA", (16, 16), CLEAR)
    d = ImageDraw.Draw(ri)
    d.polygon([(9, 1), (3, 9), (8, 9), (6, 15), (13, 7), (8, 7)], fill=GOLD, outline=OUT)
    px(ri, 8, 4, WHITE)
    ri.save(UI_DIR / "ui_icon_rush_0.png", "PNG")

    # 5. Convoy Pennant Icon (16x16)
    ci = Image.new("RGBA", (16, 16), CLEAR)
    d = ImageDraw.Draw(ci)
    rect(ci, 2, 2, 3, 14, GOLD_D)
    d.polygon([(4, 2), (14, 6), (4, 10)], fill=RED, outline=OUT)
    px(ci, 7, 5, GOLD)
    px(ci, 8, 6, GOLD)
    ci.save(UI_DIR / "ui_icon_convoy_0.png", "PNG")


def main() -> None:
    gen_shelf_icons()
    gen_thief_frames()
    gen_fx_and_ui_icons()
    print("Generated all Pack 3 sprites (4 store shelves, thief walk frames, smoke, alert, neon glow)!")


if __name__ == "__main__":
    main()
