"""Generate crisp 60-degree top-down pixel-art sprites for Convenience Store Land Expansion:
  - assets/sprites/buildings/bld_store_land_vacant_01.png  (124x58: vacant fenced plot)
  - assets/sprites/buildings/bld_store_land_lv1_01.png     (124x58: outdoor cafe patio annex)
  - assets/sprites/buildings/bld_store_land_lv2_01.png     (124x58: full Mini-Mart 24H wing)
  - assets/sprites/ui/ui_icon_store_land_01.png            (24x24: UI card icon)
"""

from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
BLD_DIR = ROOT / "assets" / "sprites" / "buildings"
UI_DIR = ROOT / "assets" / "sprites" / "ui"

OUTLINE = (37, 33, 48, 255)
WOOD_DARK = (112, 70, 42, 255)
WOOD_MID = (158, 104, 62, 255)
WOOD_LIGHT = (206, 152, 98, 255)
GOLD = (248, 206, 72, 255)
GOLD_DARK = (196, 146, 36, 255)
CREAM = (242, 229, 205, 255)
CREAM_SHADE = (208, 190, 162, 255)
RED_BRIGHT = (220, 68, 56, 255)
RED_DARK = (154, 42, 38, 255)
TEAL = (54, 178, 164, 255)
TEAL_DARK = (34, 126, 120, 255)
GLASS_LIGHT = (164, 232, 250, 255)
GLASS_MID = (92, 178, 214, 255)
GLASS_DARK = (52, 114, 152, 255)
ROOF_SLATE = (74, 82, 108, 255)
ROOF_SLATE_LT = (108, 118, 148, 255)
ROOF_SLATE_DK = (48, 54, 76, 255)


def draw_rect_outlined(d: ImageDraw.ImageDraw, x0: int, y0: int, x1: int, y1: int, fill, outline=OUTLINE):
    d.rectangle([x0, y0, x1, y1], fill=fill, outline=outline)


def make_vacant_plot() -> Image.Image:
    w, h = 124, 58
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    # Cleared warm earth & patchy turf foundation
    d.rectangle([3, 4, w - 4, h - 4], fill=(124, 108, 78, 235))
    d.rectangle([6, 7, w - 7, h - 7], fill=(142, 124, 88, 235))
    # Subtle soil / grass pixel mottling
    for px in range(10, w - 10, 9):
        for py in range(10, h - 10, 8):
            if (px + py) % 3 == 0:
                d.rectangle([px, py, px + 3, py + 2], fill=(94, 138, 72, 220))
            elif (px * 3 + py) % 5 == 0:
                d.rectangle([px, py, px + 2, py + 1], fill=(166, 146, 104, 220))

    # Dashed golden plot boundary inside fence
    for x in range(6, w - 6, 8):
        d.rectangle([x, 5, min(x + 4, w - 7), 6], fill=GOLD)
        d.rectangle([x, h - 7, min(x + 4, w - 7), h - 6], fill=GOLD)
    for y in range(6, h - 6, 7):
        d.rectangle([5, y, 6, min(y + 3, h - 7)], fill=GOLD)
        d.rectangle([w - 7, y, w - 6, min(y + 3, h - 7)], fill=GOLD)

    # Wooden perimeter posts & rope rails
    posts = [(3, 3), (40, 3), (82, 3), (w - 7, 3), (3, h - 8), (40, h - 8), (82, h - 8), (w - 7, h - 8)]
    for px, py in posts:
        draw_rect_outlined(d, px, py, px + 4, py + 5, WOOD_MID)
        d.point((px + 1, py + 1), fill=WOOD_LIGHT)

    # Center wooden "FOR SALE" real-estate signboard
    sx, sy = 44, 14
    # Shadow
    d.rectangle([sx + 2, sy + 24, sx + 38, sy + 28], fill=(37, 33, 48, 120))
    # Twin legs
    draw_rect_outlined(d, sx + 7, sy + 16, sx + 10, sy + 26, WOOD_DARK)
    draw_rect_outlined(d, sx + 26, sy + 16, sx + 29, sy + 26, WOOD_DARK)
    # Sign plank
    draw_rect_outlined(d, sx, sy, sx + 36, sy + 18, WOOD_LIGHT)
    d.rectangle([sx + 2, sy + 2, sx + 34, sy + 16], fill=CREAM)
    # Small red ribbon banner + "+" expansion icon
    d.rectangle([sx + 3, sy + 3, sx + 33, sy + 7], fill=RED_BRIGHT)
    # Pixel "+" and house silhouette on board
    d.rectangle([sx + 15, sy + 9, sx + 21, sy + 14], fill=GOLD_DARK)
    d.rectangle([sx + 17, sy + 9, sx + 19, sy + 14], fill=GOLD)
    d.rectangle([sx + 15, sy + 11, sx + 21, sy + 12], fill=GOLD)

    return img


def make_lv1_cafe_patio() -> Image.Image:
    w, h = 124, 58
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    # Warm tiled patio floor with dark border
    draw_rect_outlined(d, 2, 4, w - 3, h - 2, (206, 188, 158, 255))
    # Checkerboard terracotta/cream tiles
    for tx in range(4, w - 4, 8):
        for ty in range(6, h - 3, 8):
            c = (218, 200, 170, 255) if ((tx // 8 + ty // 8) % 2 == 0) else (194, 174, 142, 255)
            d.rectangle([tx, ty, min(tx + 7, w - 5), min(ty + 7, h - 4)], fill=c)

    # Back snack & iced-coffee bar counter along north edge
    draw_rect_outlined(d, 6, 4, w - 7, 22, CREAM)
    # Striped red-white cafe awning over back bar
    for i, ax in enumerate(range(8, w - 8, 8)):
        col = RED_BRIGHT if i % 2 == 0 else CREAM
        shade = RED_DARK if i % 2 == 0 else CREAM_SHADE
        d.rectangle([ax, 5, min(ax + 7, w - 9), 15], fill=col)
        d.rectangle([ax, 16, min(ax + 7, w - 9), 19], fill=shade)
    d.line([(6, 20), (w - 7, 20)], fill=OUTLINE)
    # Cold drink display cooler on left of counter
    draw_rect_outlined(d, 10, 18, 26, 27, GLASS_MID)
    d.rectangle([12, 20, 24, 24], fill=GLASS_LIGHT)
    # Coffee machine & snack jar on counter
    draw_rect_outlined(d, 32, 18, 44, 25, ROOF_SLATE)
    d.rectangle([34, 20, 42, 22], fill=GOLD)
    draw_rect_outlined(d, 92, 18, 112, 26, WOOD_MID)
    d.rectangle([94, 20, 110, 23], fill=GOLD)

    # 3 Outdoor Cafe Tables with colorful pixel umbrellas
    umbrellas = [(26, 40, RED_BRIGHT, CREAM), (62, 40, TEAL, CREAM), (98, 40, GOLD, RED_BRIGHT)]
    for ux, uy, c1, c2 in umbrellas:
        # Shadow
        d.ellipse([ux - 10, uy - 5, ux + 12, uy + 10], fill=(37, 33, 48, 85))
        # Chairs (left & right)
        draw_rect_outlined(d, ux - 13, uy - 2, ux - 8, uy + 4, WOOD_MID)
        draw_rect_outlined(d, ux + 8, uy - 2, ux + 13, uy + 4, WOOD_MID)
        # Umbrella canopy
        d.ellipse([ux - 9, uy - 9, ux + 9, uy + 7], fill=c1, outline=OUTLINE)
        d.rectangle([ux - 8, uy - 2, ux + 8, uy + 1], fill=c2)
        d.rectangle([ux - 2, uy - 8, ux + 2, uy + 6], fill=c2)
        d.ellipse([ux - 2, uy - 3, ux + 2, uy + 1], fill=WOOD_DARK)

    # Potted corner plants
    for px, py in [(6, 46), (w - 13, 46)]:
        draw_rect_outlined(d, px, py, px + 7, py + 7, WOOD_DARK)
        d.ellipse([px - 1, py - 3, px + 8, py + 4], fill=(64, 158, 72, 255), outline=OUTLINE)
        d.point((px + 2, py - 1), fill=(122, 214, 102, 255))

    return img


def make_lv2_minimart_wing() -> Image.Image:
    w, h = 124, 58
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    # Modern dark-granite plaza apron
    draw_rect_outlined(d, 1, 2, w - 2, h - 1, (164, 168, 180, 255))
    d.rectangle([3, h - 10, w - 4, h - 3], fill=(196, 200, 210, 255))

    # Main 24/7 Mini-Supermarket building footprint
    draw_rect_outlined(d, 4, 3, w - 5, h - 9, CREAM)
    # Sleek navy/slate flat modern roof with bright LED cyan+gold trim
    draw_rect_outlined(d, 4, 3, w - 5, 29, ROOF_SLATE)
    d.rectangle([6, 5, w - 7, 27], fill=ROOF_SLATE_LT)
    d.rectangle([8, 7, w - 9, 25], fill=ROOF_SLATE)
    # Glowing cyan-gold LED fascia strip along front roof lip
    d.rectangle([5, 26, w - 6, 29], fill=(56, 232, 224, 255))
    d.rectangle([5, 29, w - 6, 31], fill=GOLD)

    # Rooftop AC vents & solar panels
    draw_rect_outlined(d, 10, 9, 28, 21, GLASS_DARK)
    d.line([(10, 15), (28, 15)], fill=GLASS_LIGHT)
    d.line([(19, 9), (19, 21)], fill=GLASS_LIGHT)
    draw_rect_outlined(d, 96, 9, 114, 21, GLASS_DARK)
    d.line([(96, 15), (114, 15)], fill=GLASS_LIGHT)
    d.line([(105, 9), (105, 21)], fill=GLASS_LIGHT)

    # Glowing Rooftop "24H MINI" Signboard Plaque
    draw_rect_outlined(d, 36, 7, 88, 23, RED_DARK)
    d.rectangle([38, 9, 86, 21], fill=RED_BRIGHT)
    d.rectangle([39, 10, 85, 20], fill=(42, 24, 38, 255))
    # Crisp pixel "24H" emblem in gold + cyan
    # '2'
    d.rectangle([45, 12, 51, 13], fill=GOLD)
    d.rectangle([50, 13, 51, 15], fill=GOLD)
    d.rectangle([45, 15, 51, 16], fill=GOLD)
    d.rectangle([45, 16, 46, 18], fill=GOLD)
    d.rectangle([45, 18, 51, 19], fill=GOLD)
    # '4'
    d.rectangle([54, 12, 55, 16], fill=GOLD)
    d.rectangle([54, 15, 60, 16], fill=GOLD)
    d.rectangle([58, 12, 59, 19], fill=GOLD)
    # 'H'
    d.rectangle([63, 12, 64, 19], fill=(82, 242, 236, 255))
    d.rectangle([68, 12, 69, 19], fill=(82, 242, 236, 255))
    d.rectangle([63, 15, 69, 16], fill=(82, 242, 236, 255))
    # Star accent
    d.rectangle([74, 14, 79, 17], fill=GOLD)
    d.rectangle([76, 12, 77, 19], fill=GOLD)

    # Full-width panoramic glass storefront with glowing warm interior shelves
    draw_rect_outlined(d, 8, 32, w - 9, h - 10, GLASS_DARK)
    # Left & right glass showcase windows with colorful products visible inside
    for wx0, wx1 in [(10, 44), (80, 114)]:
        d.rectangle([wx0, 34, wx1, h - 12], fill=(248, 234, 186, 255))
        # Shelf rows inside window
        d.rectangle([wx0 + 2, 37, wx1 - 2, 39], fill=RED_BRIGHT)
        d.rectangle([wx0 + 2, 41, wx1 - 2, 43], fill=TEAL)
        d.rectangle([wx0 + 2, 45, wx1 - 2, 46], fill=GOLD)
        # Diagonal glass specular highlight
        d.line([(wx0 + 3, 35), (wx0 + 11, 45)], fill=(255, 255, 255, 180))
        d.line([(wx0 + 15, 35), (wx0 + 23, 45)], fill=(255, 255, 255, 130))

    # Double automatic glass sliding doors in center
    draw_rect_outlined(d, 48, 33, 76, h - 10, GLASS_MID)
    d.rectangle([50, 35, 61, h - 12], fill=GLASS_LIGHT)
    d.rectangle([63, 35, 74, h - 12], fill=GLASS_LIGHT)
    d.line([(62, 33), (62, h - 10)], fill=OUTLINE)
    # Welcome mat
    d.rectangle([52, h - 9, 72, h - 5], fill=RED_DARK)

    # Luxury potted trees flanking the entrance
    for px in [12, w - 19]:
        draw_rect_outlined(d, px, h - 12, px + 7, h - 5, CREAM_SHADE)
        d.ellipse([px - 1, h - 16, px + 8, h - 9], fill=(54, 168, 86, 255), outline=OUTLINE)
        d.point((px + 2, h - 14), fill=(138, 236, 126, 255))

    return img


def make_ui_icon() -> Image.Image:
    w, h = 24, 24
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Ground plot with gold dashed frame + mini expanding store + green '+' badge
    draw_rect_outlined(d, 2, 11, 21, 21, (132, 178, 88, 255))
    d.rectangle([4, 13, 19, 19], fill=(166, 206, 108, 255))
    # Mini store building on left-center
    draw_rect_outlined(d, 4, 6, 15, 16, CREAM)
    draw_rect_outlined(d, 3, 4, 16, 8, RED_BRIGHT)
    d.rectangle([6, 10, 13, 15], fill=GLASS_LIGHT)
    # Bright gold/green '+' expansion badge on right
    d.ellipse([13, 11, 22, 20], fill=(64, 188, 96, 255), outline=OUTLINE)
    d.rectangle([17, 13, 18, 18], fill=CREAM)
    d.rectangle([15, 15, 20, 16], fill=CREAM)
    return img


def main():
    BLD_DIR.mkdir(parents=True, exist_ok=True)
    UI_DIR.mkdir(parents=True, exist_ok=True)
    make_vacant_plot().save(BLD_DIR / "bld_store_land_vacant_01.png")
    make_lv1_cafe_patio().save(BLD_DIR / "bld_store_land_lv1_01.png")
    make_lv2_minimart_wing().save(BLD_DIR / "bld_store_land_lv2_01.png")
    make_ui_icon().save(UI_DIR / "ui_icon_store_land_01.png")
    print("Generated 4 store land expansion sprites successfully!")


if __name__ == "__main__":
    main()
