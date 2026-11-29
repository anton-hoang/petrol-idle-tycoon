"""Generate crisp 60-degree top-down pixel-art sprites for 3 expandable 800x960 Map Land Plots:
  1. Highway Billboard (108x78): vacant, Lv.1 Painted Steel, Lv.2 Giant LED Billboard
  2. Long-Haul Truck Park (104x114): vacant, Lv.1 Concrete Truck Bays, Lv.2 Logistics Hub
  3. Driver Rest Stop (132x76): vacant, Lv.1 Cozy Rest Pavilion, Lv.2 Premium Rest Plaza
"""

from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
BLD_DIR = ROOT / "assets" / "sprites" / "buildings"

OUTLINE = (37, 33, 48, 255)
GOLD = (248, 206, 72, 255)
GOLD_DK = (196, 146, 36, 255)
RED = (218, 66, 56, 255)
RED_DK = (146, 38, 36, 255)
CREAM = (242, 229, 205, 255)
CREAM_SH = (204, 186, 158, 255)
WOOD = (156, 102, 60, 255)
WOOD_DK = (106, 66, 38, 255)
WOOD_LT = (204, 150, 96, 255)
ASPHALT = (84, 86, 98, 255)
ASPHALT_LT = (108, 112, 126, 255)
CONCRETE = (176, 180, 190, 255)
CONCRETE_DK = (138, 142, 154, 255)
CYAN = (66, 232, 224, 255)
BLUE = (58, 126, 212, 255)
BLUE_DK = (36, 76, 142, 255)
GREEN = (68, 166, 84, 255)
GREEN_LT = (118, 212, 108, 255)
SLATE = (66, 74, 98, 255)
SLATE_LT = (98, 108, 136, 255)


def box(d: ImageDraw.ImageDraw, x0: int, y0: int, x1: int, y1: int, fill, outline=OUTLINE):
    d.rectangle([x0, y0, x1, y1], fill=fill, outline=outline)


def make_vacant(w: int, h: int, accent_color) -> Image.Image:
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([3, 4, w - 4, h - 4], fill=(122, 108, 78, 230))
    d.rectangle([6, 7, w - 7, h - 7], fill=(140, 124, 90, 230))
    for px in range(10, w - 10, 10):
        for py in range(10, h - 10, 9):
            if (px + py) % 3 == 0:
                d.rectangle([px, py, px + 3, py + 2], fill=(92, 138, 72, 220))
    # Dashed gold border
    for x in range(6, w - 6, 8):
        d.rectangle([x, 5, min(x + 4, w - 7), 6], fill=GOLD)
        d.rectangle([x, h - 7, min(x + 4, w - 7), h - 6], fill=GOLD)
    for y in range(6, h - 6, 8):
        d.rectangle([5, y, 6, min(y + 4, h - 7)], fill=GOLD)
        d.rectangle([w - 7, y, w - 6, min(y + 4, h - 7)], fill=GOLD)
    # Corner fence posts
    for px, py in [(3, 3), (w // 2 - 2, 3), (w - 8, 3), (3, h - 8), (w // 2 - 2, h - 8), (w - 8, h - 8)]:
        box(d, px, py, px + 4, py + 5, WOOD)
        d.point((px + 1, py + 1), fill=WOOD_LT)
    # Center wooden plot board
    sx = w // 2 - 18
    sy = h // 2 - 13
    d.rectangle([sx + 2, sy + 23, sx + 38, sy + 27], fill=(37, 33, 48, 115))
    box(d, sx + 7, sy + 16, sx + 10, sy + 25, WOOD_DK)
    box(d, sx + 26, sy + 16, sx + 29, sy + 25, WOOD_DK)
    box(d, sx, sy, sx + 36, sy + 18, WOOD_LT)
    d.rectangle([sx + 2, sy + 2, sx + 34, sy + 16], fill=CREAM)
    d.rectangle([sx + 3, sy + 3, sx + 33, sy + 7], fill=accent_color)
    d.rectangle([sx + 16, sy + 9, sx + 20, sy + 14], fill=GOLD_DK)
    d.rectangle([sx + 17, sy + 9, sx + 19, sy + 14], fill=GOLD)
    d.rectangle([sx + 15, sy + 11, sx + 21, sy + 12], fill=GOLD)
    return img


def make_billboard_lv1() -> Image.Image:
    w, h = 108, 78
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Paved base pad + grass trim
    box(d, 4, 46, w - 5, h - 4, CONCRETE)
    d.rectangle([7, 49, w - 8, h - 7], fill=CONCRETE_DK)
    # Ground shadow
    d.rectangle([14, 54, w - 12, 68], fill=(37, 33, 48, 95))
    # Twin steel support pillars
    box(d, 26, 36, 33, 62, SLATE)
    box(d, w - 34, 36, w - 27, 62, SLATE)
    # Main steel billboard frame facing road
    box(d, 8, 6, w - 9, 40, SLATE_LT)
    box(d, 11, 9, w - 12, 37, RED_DK)
    d.rectangle([13, 11, w - 14, 35], fill=RED)
    # Bold gold emblem & stripes
    d.rectangle([15, 13, w - 16, 17], fill=GOLD)
    d.rectangle([15, 30, w - 16, 33], fill=GOLD)
    # Center star + gas drop icon
    cx = w // 2
    box(d, cx - 10, 18, cx + 10, 29, CREAM)
    d.rectangle([cx - 3, 20, cx + 3, 27], fill=GOLD)
    d.rectangle([cx - 6, 22, cx + 6, 25], fill=GOLD)
    # Two top floodlight lamps
    for lx in [24, w - 32]:
        box(d, lx, 2, lx + 8, 6, SLATE)
        d.rectangle([lx + 1, 5, lx + 7, 7], fill=GOLD)
    # Bushes at base
    for bx in [10, w - 22]:
        d.ellipse([bx, 58, bx + 12, 68], fill=GREEN, outline=OUTLINE)
        d.point((bx + 4, 61), fill=GREEN_LT)
    return img


def make_billboard_lv2() -> Image.Image:
    w, h = 108, 78
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Premium landscaped stone plinth
    box(d, 3, 44, w - 4, h - 3, (152, 158, 174, 255))
    d.rectangle([6, 47, w - 7, h - 6], fill=(184, 190, 204, 255))
    d.rectangle([12, 54, w - 10, 68], fill=(37, 33, 48, 110))
    # Heavy metallic truss towers
    box(d, 22, 36, 31, 63, SLATE_LT)
    box(d, w - 32, 36, w - 23, 63, SLATE_LT)
    # Giant curved-top LED Digital Billboard
    box(d, 5, 4, w - 6, 42, SLATE)
    d.rectangle([7, 6, w - 8, 40], fill=CYAN)
    box(d, 9, 8, w - 10, 38, (28, 22, 46, 255))
    # Bright LED neon graphics: Crown + "VIP" golden bars + cyan wave
    d.rectangle([12, 11, w - 13, 14], fill=GOLD)
    d.rectangle([12, 33, w - 13, 35], fill=CYAN)
    # Glowing gold crown icon in center
    cx = w // 2
    d.polygon([(cx - 14, 29), (cx - 14, 18), (cx - 7, 23), (cx, 16), (cx + 7, 23), (cx + 14, 18), (cx + 14, 29)], fill=GOLD, outline=OUTLINE)
    # Animated LED sparkle dots left/right
    for sx, sy in [(18, 20), (24, 26), (w - 22, 20), (w - 28, 26)]:
        d.rectangle([sx, sy, sx + 3, sy + 3], fill=CYAN)
    # 3 Bright spotlight trusses on top
    for lx in [18, cx - 4, w - 26]:
        box(d, lx, 1, lx + 8, 5, SLATE_LT)
        d.rectangle([lx + 1, 4, lx + 7, 6], fill=CYAN)
    # Ornamental glowing planters
    for bx in [8, 46, w - 20]:
        d.ellipse([bx, 58, bx + 13, 69], fill=GREEN, outline=OUTLINE)
        d.rectangle([bx + 4, 60, bx + 8, 63], fill=GOLD)
    return img


def draw_topdown_truck(d: ImageDraw.ImageDraw, x: int, y: int, body_c, shade_c):
    # Shadow
    d.rectangle([x + 2, y + 3, x + 28, y + 66], fill=(37, 33, 48, 95))
    # Cargo trailer
    box(d, x, y + 18, x + 26, y + 62, body_c)
    d.rectangle([x + 3, y + 21, x + 23, y + 59], fill=shade_c)
    for ry in range(y + 24, y + 58, 7):
        d.line([(x + 3, ry), (x + 23, ry)], fill=body_c)
    # Truck cab at front (-Y)
    box(d, x + 2, y + 2, x + 24, y + 18, CREAM)
    box(d, x + 5, y + 5, x + 21, y + 11, (112, 198, 236, 255))
    # Yellow headlights
    d.rectangle([x + 3, y + 2, x + 7, y + 4], fill=GOLD)
    d.rectangle([x + 19, y + 2, x + 23, y + 4], fill=GOLD)


def make_truck_park_lv1() -> Image.Image:
    w, h = 104, 114
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Heavy-duty concrete truck yard
    box(d, 2, 4, w - 3, h - 4, ASPHALT)
    d.rectangle([5, 7, w - 6, h - 7], fill=ASPHALT_LT)
    # Yellow wide truck bay stripes (2 lanes)
    for lx in [10, 50, 90]:
        d.rectangle([lx, 18, lx + 2, 92], fill=GOLD)
    d.rectangle([10, 18, 92, 20], fill=GOLD)
    # Parked cargo truck in Bay 1
    draw_topdown_truck(d, 17, 24, BLUE, BLUE_DK)
    # Traffic cones in Bay 2
    for cy in [30, 56, 80]:
        d.ellipse([66, cy, 73, cy + 7], fill=(242, 118, 36, 255), outline=OUTLINE)
    # Small weigh-in / ticket booth at top
    box(d, 12, 4, 44, 16, CREAM)
    box(d, 10, 2, 46, 8, RED)
    return img


def make_truck_park_lv2() -> Image.Image:
    w, h = 104, 114
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Reinforced luxury logistics yard
    box(d, 2, 4, w - 3, h - 4, (74, 78, 92, 255))
    d.rectangle([5, 7, w - 6, h - 7], fill=(92, 98, 114, 255))
    # Crisp painted truck lanes + cyan safety border
    for lx in [10, 50, 90]:
        d.rectangle([lx, 20, lx + 2, 94], fill=GOLD)
    d.rectangle([10, 20, 92, 22], fill=CYAN)
    # 2 Parked heavy-haul trucks!
    draw_topdown_truck(d, 17, 26, BLUE, BLUE_DK)
    draw_topdown_truck(d, 57, 26, RED, RED_DK)
    # Logistics dispatch shelter + floodlight mast at top
    box(d, 8, 3, w - 9, 17, SLATE)
    d.rectangle([10, 5, w - 11, 13], fill=SLATE_LT)
    d.rectangle([10, 14, w - 11, 16], fill=GOLD)
    # Boom gate at bottom exit
    box(d, 8, h - 14, 16, h - 6, RED)
    d.rectangle([16, h - 11, 46, h - 9], fill=CREAM)
    for rx in range(18, 44, 8):
        d.rectangle([rx, h - 11, rx + 3, h - 9], fill=RED)
    return img


def make_rest_stop_lv1() -> Image.Image:
    w, h = 132, 76
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Warm stone courtyard surrounded by grass border
    box(d, 2, 4, w - 3, h - 3, GREEN)
    box(d, 8, 8, w - 9, h - 7, CREAM_SH)
    for tx in range(10, w - 10, 10):
        for ty in range(10, h - 9, 10):
            if (tx // 10 + ty // 10) % 2 == 0:
                d.rectangle([tx, ty, min(tx + 9, w - 10), min(ty + 9, h - 8)], fill=CREAM)
    # Cozy terracotta-roof driver rest pavilion on left
    box(d, 14, 12, 74, 54, WOOD_LT)
    box(d, 12, 10, 76, 36, (196, 86, 52, 255))
    d.rectangle([15, 13, 73, 33], fill=(224, 106, 66, 255))
    for rx in range(18, 72, 8):
        d.line([(rx, 12), (rx, 34)], fill=(166, 68, 42, 255))
    # Driver hammocks / rest benches under pavilion
    box(d, 20, 40, 40, 48, (72, 178, 166, 255))
    box(d, 46, 40, 66, 48, GOLD)
    # Iced tea & snack kiosk on right
    box(d, 84, 16, 116, 46, CREAM)
    box(d, 82, 14, 118, 26, BLUE)
    d.rectangle([86, 17, 114, 22], fill=GOLD)
    # Shade trees in corners
    for cx, cy in [(8, 56), (112, 56), (114, 8)]:
        d.ellipse([cx - 4, cy - 4, cx + 12, cy + 10], fill=GREEN, outline=OUTLINE)
        d.point((cx + 2, cy), fill=GREEN_LT)
    return img


def make_rest_stop_lv2() -> Image.Image:
    w, h = 132, 76
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Lush resort-style highway rest plaza
    box(d, 2, 3, w - 3, h - 2, GREEN)
    box(d, 6, 7, w - 7, h - 6, (216, 212, 202, 255))
    # Modern glass Driver Lounge building across upper half
    box(d, 10, 6, w - 11, 44, SLATE)
    d.rectangle([13, 9, w - 14, 30], fill=SLATE_LT)
    d.rectangle([11, 29, w - 12, 32], fill=CYAN)
    d.rectangle([11, 32, w - 12, 34], fill=GOLD)
    # Panoramic lounge windows
    box(d, 16, 35, 52, 44, (152, 224, 248, 255))
    box(d, 80, 35, 116, 44, (152, 224, 248, 255))
    # Double entrance doors
    box(d, 56, 35, 76, 44, GOLD)
    # Rooftop glowing "REST" plaque
    box(d, 42, 11, 90, 25, BLUE_DK)
    d.rectangle([44, 13, 88, 23], fill=BLUE)
    d.rectangle([48, 16, 84, 20], fill=GOLD)
    # Central water fountain in courtyard
    d.ellipse([54, 48, 78, 66], fill=CONCRETE, outline=OUTLINE)
    d.ellipse([58, 51, 74, 63], fill=(82, 204, 238, 255), outline=BLUE_DK)
    d.ellipse([63, 55, 69, 59], fill=CREAM)
    # Outdoor umbrellas flanking fountain
    for ux, c1 in [(28, RED), (104, (54, 178, 164, 255))]:
        d.ellipse([ux - 9, 49, ux + 9, 65], fill=c1, outline=OUTLINE)
        d.rectangle([ux - 8, 56, ux + 8, 58], fill=CREAM)
        d.rectangle([ux - 1, 50, ux + 1, 64], fill=CREAM)
    return img


def main():
    BLD_DIR.mkdir(parents=True, exist_ok=True)
    make_vacant(108, 78, RED).save(BLD_DIR / "bld_land_billboard_vacant_01.png")
    make_billboard_lv1().save(BLD_DIR / "bld_land_billboard_lv1_01.png")
    make_billboard_lv2().save(BLD_DIR / "bld_land_billboard_lv2_01.png")

    make_vacant(104, 114, BLUE).save(BLD_DIR / "bld_land_truck_vacant_01.png")
    make_truck_park_lv1().save(BLD_DIR / "bld_land_truck_lv1_01.png")
    make_truck_park_lv2().save(BLD_DIR / "bld_land_truck_lv2_01.png")

    make_vacant(132, 76, GREEN).save(BLD_DIR / "bld_land_rest_vacant_01.png")
    make_rest_stop_lv1().save(BLD_DIR / "bld_land_rest_lv1_01.png")
    make_rest_stop_lv2().save(BLD_DIR / "bld_land_rest_lv2_01.png")
    print("Generated 9 map land expansion sprites successfully!")


if __name__ == "__main__":
    main()
