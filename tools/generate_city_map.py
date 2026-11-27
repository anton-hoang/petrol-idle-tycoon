#!/usr/bin/env python3
"""
16-Bit Pixel Art City Map & Gas Station Branch Pin Generator (420x154).
Matches the XĂNG ĐẠI GIA royal-blue/orange/tropical palette with selective dark-navy outlines.
"""
import math
import random
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
UI_DIR = ROOT / "assets/sprites/ui"

C = {
    "out": (26, 33, 52, 255),
    "grass_d": (54, 114, 58, 255),
    "grass_m": (82, 152, 68, 255),
    "grass_h": (122, 190, 84, 255),
    "paddy": (146, 204, 96, 255),
    "water_d": (44, 112, 168, 255),
    "water_m": (72, 154, 208, 255),
    "water_h": (148, 212, 240, 255),
    "road_d": (62, 68, 82, 255),
    "road_m": (88, 96, 112, 255),
    "road_line": (244, 247, 250, 255),
    "town_roof": (196, 86, 62, 255),
    "town_roof_d": (144, 58, 44, 255),
    "city_wall": (218, 224, 234, 255),
    "city_shade": (166, 176, 194, 255),
    "city_glass": (96, 158, 212, 255),
    "eco_mint": (88, 204, 154, 255),
    "eco_solar": (42, 92, 178, 255),
    "blue_m": (28, 82, 186, 255),
    "blue_d": (19, 54, 130, 255),
    "orange_m": (237, 114, 28, 255),
    "orange_h": (255, 166, 72, 255),
    "gold": (245, 206, 54, 255),
    "white": (244, 247, 250, 255),
    "lock_gray": (116, 124, 138, 255),
    "lock_dark": (72, 78, 92, 255),
    "bridge": (194, 158, 114, 255),
    "clear": (0, 0, 0, 0),
}


def box(im: Image.Image, x0: int, y0: int, x1: int, y1: int, fill: tuple, outline=C["out"]) -> None:
    ImageDraw.Draw(im).rectangle([x0, y0, x1, y1], fill=fill, outline=outline)


def rect(im: Image.Image, x0: int, y0: int, x1: int, y1: int, fill: tuple) -> None:
    ImageDraw.Draw(im).rectangle([x0, y0, x1, y1], fill=fill)


def generate_city_map() -> Image.Image:
    random.seed(77)
    w, h = 420, 154
    im = Image.new("RGBA", (w, h), C["grass_m"])
    d = ImageDraw.Draw(im)

    # 1. Ground biome zones (West: rural paddies, Mid: town & highway, East: downtown & coastal eco port)
    # Rural rice paddies (west)
    for py in range(12, 142, 18):
        for px_x in range(8, 108, 26):
            box(im, px_x, py, px_x + 22, py + 13, C["paddy"], C["grass_d"])
            d.line([px_x + 2, py + 5, px_x + 20, py + 5], fill=C["grass_h"])
            d.line([px_x + 2, py + 9, px_x + 20, py + 9], fill=C["grass_h"])

    # Winding river separating Town/Highway from Downtown/Eco-Port + Eastern Bay
    for y in range(h):
        river_cx = int(268 + 18 * math.sin(y * 0.045))
        for x in range(river_cx - 12, river_cx + 13):
            if 0 <= x < w:
                if abs(x - river_cx) == 12:
                    im.putpixel((x, y), C["out"])
                elif abs(x - river_cx) > 9:
                    im.putpixel((x, y), C["water_d"])
                else:
                    im.putpixel((x, y), C["water_h"] if ((x + y * 3) % 19 == 0) else C["water_m"])
        # Eastern bay coast
        coast_x = int(398 + 8 * math.sin(y * 0.06))
        for x in range(coast_x, w):
            im.putpixel((x, y), C["water_d"] if x == coast_x + 1 else (C["out"] if x == coast_x else C["water_m"]))

    # 2. Road Network connecting all 5 branch locations:
    # (52,108) Village -> (136,72) Town -> (224,112) Highway -> (306,56) Downtown -> (376,102) Eco-Port
    roads = [
        ((10, 112), (52, 108), 8),
        ((52, 108), (136, 72), 9),
        ((136, 72), (224, 112), 11),
        ((52, 108), (224, 112), 8),
        ((224, 112), (306, 56), 12),
        ((224, 112), (376, 102), 11),
        ((306, 56), (376, 102), 10),
        ((136, 72), (136, 14), 8),
        ((306, 56), (306, 10), 10),
    ]
    for p0, p1, rw in roads:
        d.line([p0, p1], fill=C["out"], width=rw + 2)
    for p0, p1, rw in roads:
        d.line([p0, p1], fill=C["road_m"], width=rw)
    # Dashed white centerlines
    for p0, p1, _ in roads:
        dist = math.hypot(p1[0] - p0[0], p1[1] - p0[1])
        steps = max(2, int(dist / 8))
        for s in range(0, steps, 2):
            t0 = s / steps
            t1 = min(1.0, (s + 0.8) / steps)
            ax = int(p0[0] + (p1[0] - p0[0]) * t0)
            ay = int(p0[1] + (p1[1] - p0[1]) * t0)
            bx = int(p0[0] + (p1[0] - p0[0]) * t1)
            by = int(p0[1] + (p1[1] - p0[1]) * t1)
            d.line([(ax, ay), (bx, by)], fill=C["road_line"], width=1)

    # Bridges over river
    for bx, by in [(266, 84), (274, 108)]:
        box(im, bx - 16, by - 7, bx + 16, by + 7, C["road_m"], C["out"])
        rect(im, bx - 15, by - 8, bx + 15, by - 6, C["bridge"])
        rect(im, bx - 15, by + 6, bx + 15, by + 8, C["bridge"])

    # 3. District Landmark Mini-Buildings
    # Village houses (west)
    for hx, hy in [(24, 82), (76, 126), (18, 128)]:
        box(im, hx, hy + 5, hx + 14, hy + 13, C["white"], C["out"])
        box(im, hx - 2, hy, hx + 16, hy + 6, C["town_roof"], C["out"])

    # Town district red-roof shophouses (around 136, 72)
    for hx, hy in [(108, 34), (126, 28), (154, 42), (168, 56), (104, 84)]:
        box(im, hx, hy + 6, hx + 16, hy + 16, C["city_wall"], C["out"])
        box(im, hx - 1, hy, hx + 17, hy + 7, C["town_roof"], C["out"])
        rect(im, hx + 3, hy + 9, hx + 6, hy + 13, C["city_glass"])
        rect(im, hx + 10, hy + 9, hx + 13, hy + 13, C["city_glass"])

    # Highway warehouses (around 224, 112)
    for hx, hy in [(190, 128), (222, 130), (196, 66)]:
        box(im, hx, hy + 4, hx + 22, hy + 15, C["city_shade"], C["out"])
        box(im, hx - 1, hy, hx + 23, hy + 5, C["blue_m"], C["out"])

    # Downtown skyscrapers & glass towers (around 306, 56)
    towers = [(286, 14, 16, 28), (324, 12, 18, 34), (346, 24, 16, 26), (294, 70, 16, 22), (334, 62, 16, 24)]
    for tx, ty, tw, th in towers:
        box(im, tx, ty, tx + tw, ty + th, C["city_wall"], C["out"])
        rect(im, tx + tw - 4, ty + 1, tx + tw - 1, ty + th - 1, C["city_shade"])
        for wy in range(ty + 3, ty + th - 3, 5):
            for wx in range(tx + 3, tx + tw - 5, 4):
                rect(im, wx, wy, wx + 2, wy + 2, C["city_glass"])

    # Green Eco Tech Park & Solar Arrays (around 376, 102)
    for sx, sy in [(352, 118), (370, 122), (366, 68)]:
        box(im, sx, sy, sx + 16, sy + 11, C["eco_solar"], C["out"])
        d.line([sx + 1, sy + 5, sx + 15, sy + 5], fill=C["water_h"])
        d.line([sx + 8, sy + 1, sx + 8, sy + 10], fill=C["water_h"])
    # Eco dome
    d.ellipse([348, 80, 366, 96], fill=C["eco_mint"], outline=C["out"])

    # Scattered lush trees for cozy Vietnamese feel
    for tx, ty in [(34, 54), (86, 56), (92, 114), (176, 28), (206, 44), (242, 34), (244, 134), (330, 118), (390, 56)]:
        d.ellipse([tx - 5, ty - 5, tx + 5, ty + 5], fill=C["grass_d"], outline=C["out"])
        d.ellipse([tx - 3, ty - 4, tx + 3, ty + 1], fill=C["grass_h"])

    # Clean outer map border
    d.rectangle([0, 0, w - 1, h - 1], outline=C["out"], width=2)
    UI_DIR.mkdir(parents=True, exist_ok=True)
    im.save(UI_DIR / "ui_city_map_bg_01.png", "PNG")
    return im


def generate_pins() -> None:
    specs = [
        ("ui_map_pin_locked_01.png", C["lock_gray"], C["lock_dark"], False, False),
        ("ui_map_pin_owned_01.png", C["blue_m"], C["orange_m"], True, False),
        ("ui_map_pin_active_01.png", C["gold"], C["orange_m"], True, True),
    ]
    for fname, outer_c, inner_c, has_droplet, is_gold in specs:
        pin = Image.new("RGBA", (22, 26), C["clear"])
        d = ImageDraw.Draw(pin)
        # Pin drop pointer
        d.polygon([(7, 17), (14, 17), (11, 24)], fill=outer_c, outline=C["out"])
        # Rounded badge head
        d.rectangle([2, 2, 19, 18], fill=outer_c, outline=C["out"])
        d.rectangle([4, 4, 17, 16], fill=inner_c, outline=C["blue_d"] if has_droplet else C["out"])
        if has_droplet:
            # Tiny crisp blue droplet
            d.rectangle([9, 7, 12, 13], fill=C["blue_m"])
            d.rectangle([8, 9, 13, 13], fill=C["blue_m"])
            pin.putpixel((10, 6), C["blue_m"])
            pin.putpixel((9, 10), C["water_h"])
            if is_gold:
                # Top crown sparkle
                pin.putpixel((10, 0), C["gold"])
                pin.putpixel((11, 0), C["white"])
        else:
            # Tiny padlock
            d.rectangle([8, 9, 13, 14], fill=C["white"], outline=C["out"])
            d.arc([8, 5, 13, 10], 180, 360, fill=C["white"])
        pin.save(UI_DIR / fname, "PNG")


def render_preview(map_im: Image.Image) -> None:
    prev = map_im.copy()
    p_active = Image.open(UI_DIR / "ui_map_pin_active_01.png").convert("RGBA")
    p_owned = Image.open(UI_DIR / "ui_map_pin_owned_01.png").convert("RGBA")
    p_locked = Image.open(UI_DIR / "ui_map_pin_locked_01.png").convert("RGBA")
    pins = [
        (52, 108, p_active),
        (136, 72, p_owned),
        (224, 112, p_owned),
        (306, 56, p_locked),
        (376, 102, p_locked),
    ]
    for x, y, p in pins:
        prev.alpha_composite(p, (x - p.width // 2, y - p.height + 2))
    out = Path(r"C:\Users\Acer\.gemini\antigravity\brain\ae85c10f-dc1a-47ff-8ae5-c4bb875d2c3d\city_map_preview.png")
    prev.resize((840, 308), Image.Resampling.NEAREST).save(out, "PNG")
    print("[OK] Generated City Map & 3 branch pins + preview:", out)


def main() -> None:
    m = generate_city_map()
    generate_pins()
    render_preview(m)


if __name__ == "__main__":
    main()
