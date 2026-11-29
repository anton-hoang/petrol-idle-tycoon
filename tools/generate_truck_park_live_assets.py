"""Update Truck Park bay sprites (empty concrete bays ready for live moving trucks!)
and generate 2 crisp 60-degree top-down heavy truck sprites (26x56px, vertical facing UP/DOWN):
  - assets/sprites/buildings/bld_land_truck_lv1_01.png (clean empty bays + cones)
  - assets/sprites/buildings/bld_land_truck_lv2_01.png (clean empty 2-bay logistics hub + boom gate)
  - assets/sprites/vehicles/vehicle_heavy_truck_01_up.png / _down.png (blue cargo truck)
  - assets/sprites/vehicles/vehicle_heavy_truck_02_up.png / _down.png (red container truck)
"""

from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
BLD_DIR = ROOT / "assets" / "sprites" / "buildings"
VEH_DIR = ROOT / "assets" / "sprites" / "vehicles"

OUTLINE = (37, 33, 48, 255)
GOLD = (248, 206, 72, 255)
RED = (218, 66, 56, 255)
RED_DK = (146, 38, 36, 255)
BLUE = (58, 126, 212, 255)
BLUE_DK = (36, 76, 142, 255)
CREAM = (242, 229, 205, 255)
ASPHALT = (84, 86, 98, 255)
ASPHALT_LT = (104, 108, 122, 255)
SLATE = (66, 74, 98, 255)
SLATE_LT = (98, 108, 136, 255)
CYAN = (66, 232, 224, 255)


def box(d: ImageDraw.ImageDraw, x0: int, y0: int, x1: int, y1: int, fill, outline=OUTLINE):
    d.rectangle([x0, y0, x1, y1], fill=fill, outline=outline)


def draw_pixel_t(d: ImageDraw.ImageDraw, x: int, y: int, col):
    d.rectangle([x, y, x + 8, y + 2], fill=col)
    d.rectangle([x + 3, y + 2, x + 5, y + 10], fill=col)


def make_truck_park_lv1_empty() -> Image.Image:
    w, h = 104, 114
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    box(d, 2, 4, w - 3, h - 4, ASPHALT)
    d.rectangle([5, 7, w - 6, h - 7], fill=ASPHALT_LT)
    # 2 wide yellow-striped heavy truck bays (centers x=30 & x=70)
    for lx in [10, 50, 90]:
        d.rectangle([lx, 20, lx + 2, 94], fill=GOLD)
    d.rectangle([10, 20, 92, 22], fill=GOLD)
    # Concrete wheel stops & painted "T" (TRUCK ONLY) in bay 1; cones closing bay 2 until Lv.2
    d.rectangle([18, 25, 42, 28], fill=GOLD)
    draw_pixel_t(d, 26, 52, (236, 230, 216, 130))
    for cy in [34, 58, 80]:
        d.ellipse([66, cy, 73, cy + 7], fill=(242, 118, 36, 255), outline=OUTLINE)
    # Weigh-in / ticket booth at top
    box(d, 12, 4, 46, 16, CREAM)
    box(d, 10, 2, 48, 8, RED)
    return img


def make_truck_park_lv2_empty() -> Image.Image:
    w, h = 104, 114
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    box(d, 2, 4, w - 3, h - 4, (74, 78, 92, 255))
    d.rectangle([5, 7, w - 6, h - 7], fill=(92, 98, 114, 255))
    for lx in [10, 50, 90]:
        d.rectangle([lx, 20, lx + 2, 94], fill=GOLD)
    d.rectangle([10, 20, 92, 22], fill=CYAN)
    # Both heavy truck bays open with wheel-stops & painted "T"
    for cx in [30, 70]:
        d.rectangle([cx - 12, 25, cx + 12, 28], fill=GOLD)
        draw_pixel_t(d, cx - 4, 52, (236, 230, 216, 130))
    # Logistics dispatch shelter + floodlight bar at top
    box(d, 8, 3, w - 9, 17, SLATE)
    d.rectangle([10, 5, w - 11, 13], fill=SLATE_LT)
    d.rectangle([10, 14, w - 11, 16], fill=GOLD)
    # Striped boom gate post on bottom-left
    box(d, 6, h - 14, 14, h - 6, RED)
    return img


def make_heavy_truck(body_c, shade_c, facing_down: bool) -> Image.Image:
    w, h = 28, 58
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Ground shadow
    d.rectangle([3, 4, 26, 56], fill=(37, 33, 48, 85))
    # Cargo trailer (y=17..53)
    box(d, 2, 17, 25, 54, body_c)
    d.rectangle([5, 20, 22, 51], fill=shade_c)
    for ry in range(23, 50, 6):
        d.line([(5, ry), (22, ry)], fill=body_c)
    # Hitch gap + tractor cab (y=2..17)
    box(d, 4, 2, 23, 17, CREAM)
    box(d, 6, 5, 21, 11, (112, 198, 236, 255))
    # Yellow headlights at top, red taillights at rear
    d.rectangle([5, 2, 9, 4], fill=GOLD)
    d.rectangle([18, 2, 22, 4], fill=GOLD)
    d.rectangle([4, 52, 8, 54], fill=RED)
    d.rectangle([19, 52, 23, 54], fill=RED)
    if facing_down:
        return img.transpose(Image.FLIP_TOP_BOTTOM)
    return img


def main() -> None:
    BLD_DIR.mkdir(parents=True, exist_ok=True)
    VEH_DIR.mkdir(parents=True, exist_ok=True)
    make_truck_park_lv1_empty().save(BLD_DIR / "bld_land_truck_lv1_01.png")
    make_truck_park_lv2_empty().save(BLD_DIR / "bld_land_truck_lv2_01.png")
    make_heavy_truck(BLUE, BLUE_DK, False).save(VEH_DIR / "vehicle_heavy_truck_01_up.png")
    make_heavy_truck(BLUE, BLUE_DK, True).save(VEH_DIR / "vehicle_heavy_truck_01_down.png")
    make_heavy_truck(RED, RED_DK, False).save(VEH_DIR / "vehicle_heavy_truck_02_up.png")
    make_heavy_truck(RED, RED_DK, True).save(VEH_DIR / "vehicle_heavy_truck_02_down.png")
    print("Generated empty Truck Park bays + 4 top-down heavy truck sprites!")


if __name__ == "__main__":
    main()
