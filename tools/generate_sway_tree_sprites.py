"""Generate crisp 1px-outlined pixel-art tree sprites matching the exact palette & style
of Gas Empire: Idle Tycoon (32x36px, trunk base centered at x=16, y=33):
  - assets/sprites/props/prop_sway_tree_01.png (round leafy pixel tree)
  - assets/sprites/props/prop_sway_tree_02.png (lush golden-flecked pixel tree)
"""

from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
PROP_DIR = ROOT / "assets" / "sprites" / "props"

OUTLINE = (37, 33, 48, 255)
TRUNK_DK = (96, 58, 34, 255)
TRUNK_MD = (138, 86, 48, 255)
TRUNK_LT = (176, 118, 70, 255)
SHADOW = (30, 44, 34, 95)


def make_pixel_tree(pal: tuple, flowers: bool = False) -> Image.Image:
    w, h = 32, 36
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c_dk, c_md, c_lt, c_hi = pal

    # Subtle stepped ground shadow under trunk
    d.rectangle([8, 31, 24, 34], fill=SHADOW)
    d.rectangle([10, 30, 22, 35], fill=SHADOW)

    # Pixel trunk with 1px dark outline
    d.rectangle([13, 21, 18, 33], fill=OUTLINE)
    d.rectangle([14, 22, 17, 32], fill=TRUNK_MD)
    d.rectangle([14, 22, 15, 32], fill=TRUNK_LT)
    d.rectangle([17, 23, 17, 32], fill=TRUNK_DK)

    # Blocky stepped pixel-art canopy clusters (outline first, then layered foliage)
    blobs = [
        (6, 10, 25, 22),
        (8, 6, 23, 24),
        (10, 4, 21, 14),
        (4, 13, 14, 21),
        (17, 13, 27, 21),
    ]
    # 1px outline silhouette
    for x0, y0, x1, y1 in blobs:
        d.rectangle([x0 - 1, y0, x1 + 1, y1], fill=OUTLINE)
        d.rectangle([x0, y0 - 1, x1, y1 + 1], fill=OUTLINE)
    # Dark shade base
    for x0, y0, x1, y1 in blobs:
        d.rectangle([x0, y0, x1, y1], fill=c_dk)
    # Mid foliage body (shifted slightly up-left)
    for x0, y0, x1, y1 in [(6, 9, 23, 19), (9, 5, 21, 20), (5, 13, 14, 18), (16, 12, 25, 18)]:
        d.rectangle([x0, y0, x1, y1], fill=c_md)
    # Bright sunlit upper-left pixel tufts
    for x0, y0, x1, y1 in [(9, 6, 18, 12), (7, 10, 14, 15), (15, 8, 21, 12)]:
        d.rectangle([x0, y0, x1, y1], fill=c_lt)
    # Crisp pixel leaf highlights
    for px, py in [(10, 6), (11, 6), (13, 7), (15, 6), (8, 11), (9, 10), (17, 9)]:
        d.point((px, py), fill=c_hi)
    # Pixel leaf shadow crevices for texture
    for px, py in [(12, 18), (18, 19), (22, 16), (9, 17), (15, 15)]:
        d.rectangle([px, py, px + 1, py + 1], fill=c_dk)

    if flowers:
        for fx, fy, fc in [(11, 10, (248, 212, 76, 255)), (19, 12, (238, 96, 86, 255)), (15, 16, (248, 212, 76, 255))]:
            d.rectangle([fx, fy, fx + 1, fy + 1], fill=fc)

    return img


def main() -> None:
    PROP_DIR.mkdir(parents=True, exist_ok=True)
    pal1 = ((42, 108, 56, 255), (64, 148, 72, 255), (96, 184, 88, 255), (144, 218, 116, 255))
    pal2 = ((36, 96, 60, 255), (56, 136, 76, 255), (86, 174, 96, 255), (132, 210, 124, 255))
    make_pixel_tree(pal1, flowers=False).save(PROP_DIR / "prop_sway_tree_01.png")
    make_pixel_tree(pal2, flowers=True).save(PROP_DIR / "prop_sway_tree_02.png")
    print("Generated crisp pixel-art swaying tree sprites!")


if __name__ == "__main__":
    main()
