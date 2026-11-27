#!/usr/bin/env python3
"""
Generates Car Wash pixel art assets (480x270 top-down 60-degree):
  - Opens up the "RỬA XE" bay inside bld_topdown_facade_lv1..2_01.png (removes static car)
    so live CarWashCar entities drive right through!
  - Spinning blue wash roller brushes (fx_wash_roller_01..02.png, 44x28)
  - Soapy foam bubble particle (fx_soap_bubble_01.png, 6x6)
  - Clean sparkle star (fx_clean_sparkle_01.png, 10x10)
  - 16x16 Car Wash UI icon (ui_icon_carwash_0.png)
"""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SPRITES = ROOT / "assets/sprites"

P = {
    "out": (34, 36, 52, 255),
    "blue_d": (20, 56, 132, 255),
    "blue_m": (32, 88, 196, 255),
    "blue_h": (74, 138, 232, 255),
    "cyan": (136, 224, 248, 255),
    "white": (244, 247, 250, 255),
    "yellow": (246, 204, 54, 255),
    "foam": (222, 246, 255, 220),
    "clear": (0, 0, 0, 0),
}


def save_sprite(im: Image.Image, rel: str) -> None:
    out = SPRITES / rel
    out.parent.mkdir(parents=True, exist_ok=True)
    im.save(out, "PNG")


def open_car_wash_bay_in_facades() -> None:
    """Clears the static decorative car out of bld_topdown_facade_lv2_01.png so live cars drive in."""
    for tier in (1, 2):
        path = SPRITES / f"buildings/bld_topdown_facade_lv{tier}_01.png"
        if not path.exists():
            continue
        im = Image.open(path).convert("RGBA")
        d = ImageDraw.Draw(im)
        # Clean dark-asphalt wash floor inside bay (x=160..204, y=58..95)
        d.rectangle([160, 58, 204, 94], fill=(42, 46, 62, 255))
        # Wet blue floor puddle sheen
        d.rectangle([164, 62, 200, 90], fill=(50, 62, 84, 255))
        # Side guide rails
        d.rectangle([162, 60, 165, 92], fill=(116, 126, 144, 255))
        d.rectangle([199, 60, 202, 92], fill=(116, 126, 144, 255))
        # Drainage grate at exit
        for gx in range(160, 204, 4):
            d.line([gx, 95, gx, 98], fill=(184, 190, 204, 255))
        im.save(path, "PNG")


def generate_car_wash_fx() -> None:
    # 1. Animated Twin Blue Wash Rollers (44x30, 2 frames alternating bristle bands)
    for f in (1, 2):
        im = Image.new("RGBA", (44, 30), P["clear"])
        d = ImageDraw.Draw(im)
        for rx0, rx1 in [(1, 10), (33, 42)]:
            d.rectangle([rx0, 2, rx1, 27], fill=P["blue_m"], outline=P["out"])
            for by in range(4, 26, 4):
                oy = 0 if f == 1 else 2
                col = P["cyan"] if ((by // 4 + f) % 2 == 0) else P["blue_h"]
                d.rectangle([rx0 + 1, min(26, by + oy), rx1 - 1, min(26, by + oy + 1)], fill=col)
            # Foam flecks along inner bristle edge
            fx = rx1 if rx0 < 20 else rx0
            for sy in range(5, 25, 6):
                d.rectangle([fx - 1, sy + (f - 1), fx + 1, sy + 1 + (f - 1)], fill=P["foam"])
        # Overhead blue sprayer bar
        d.rectangle([8, 0, 35, 3], fill=P["blue_d"], outline=P["out"])
        if f == 2:
            for sx in range(12, 33, 5):
                d.point((sx, 4), fill=P["cyan"])
        save_sprite(im, f"fx/fx_wash_roller_0{f}.png")

    # 2. Soapy Bubble Particle (6x6)
    bub = Image.new("RGBA", (6, 6), P["clear"])
    d = ImageDraw.Draw(bub)
    d.ellipse([0, 0, 5, 5], fill=P["foam"], outline=P["cyan"])
    bub.putpixel((2, 1), P["white"])
    save_sprite(bub, "fx/fx_soap_bubble_01.png")

    # 3. Clean Sparkle Star (10x10)
    sp = Image.new("RGBA", (10, 10), P["clear"])
    d = ImageDraw.Draw(sp)
    d.line([4, 1, 4, 8], fill=P["cyan"])
    d.line([1, 4, 8, 4], fill=P["cyan"])
    d.rectangle([3, 3, 5, 5], fill=P["white"])
    sp.putpixel((2, 2), P["yellow"])
    sp.putpixel((6, 6), P["yellow"])
    save_sprite(sp, "fx/fx_clean_sparkle_01.png")

    # 4. 16x16 Car Wash UI Icon
    ic = Image.new("RGBA", (16, 16), P["clear"])
    d = ImageDraw.Draw(ic)
    d.rectangle([2, 2, 13, 13], fill=P["blue_m"], outline=P["out"])
    d.rectangle([3, 3, 12, 5], fill=P["cyan"])
    # Mini car silhouette + bubbles
    d.rectangle([4, 8, 11, 12], fill=P["white"], outline=P["out"])
    d.rectangle([5, 6, 10, 8], fill=P["cyan"])
    d.point((4, 5), fill=P["white"])
    d.point((11, 5), fill=P["yellow"])
    save_sprite(ic, "ui/ui_icon_carwash_0.png")


def main() -> None:
    open_car_wash_bay_in_facades()
    generate_car_wash_fx()
    print("[OK] Generated Car Wash rollers, soap bubbles, sparkle, UI icon & opened RỬA XE bay.")


if __name__ == "__main__":
    main()
