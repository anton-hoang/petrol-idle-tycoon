#!/usr/bin/env python3
"""
Master 48-Color Palette Generator for Gas Empire: Idle Tycoon (3/4 Top-Down Art Direction).
Outputs:
  - assets/palettes/master.png (visual 8-group x 6-color swatch sheet)
  - assets/palettes/master.gpl (GIMP / Aseprite palette)
  - assets/palettes/stage2_town.png & stage2_town.gpl (Stage 2 Town sub-palette scaffold)
  - assets/palettes/palette_data.json (machine-readable palette map for asset generator scripts)
"""
import json
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
PAL_DIR = ROOT / "assets/palettes"

# 8 thematic groups x 6 colors = 48 cohesive colors
# Selective outlines use deep warm espresso/plum (#24171d, #362026, #2c2233) — never harsh #000000
MASTER_GROUPS: list[tuple[str, list[tuple[str, str]]]] = [
    ("01_Earth_Ground", [
        ("#24171d", "Outline Espresso"),
        ("#422a24", "Deep Soil"),
        ("#664432", "Warm Dirt Dark"),
        ("#875e42", "Warm Dirt Mid"),
        ("#ad7f58", "Warm Dirt Light"),
        ("#d4ab7d", "Sandy Highlight"),
    ]),
    ("02_Wall_Concrete", [
        ("#2c252b", "Asphalt Shadow"),
        ("#463f47", "Asphalt Mid"),
        ("#665d63", "Concrete Dark"),
        ("#8a7e7d", "Wall Plaster Mid"),
        ("#b0a198", "Wall Plaster Light"),
        ("#d6c7b8", "Chalk / Road Line"),
    ]),
    ("03_Dusk_Sky", [
        ("#1d1630", "Deep Night Sky"),
        ("#33234a", "Twilight Violet"),
        ("#523663", "Dusk Purple"),
        ("#784c75", "Dusk Mauve"),
        ("#ab6a7c", "Horizon Rose"),
        ("#de9478", "Sunset Peach"),
    ]),
    ("04_Lamp_Gold", [
        ("#75391c", "Burnt Amber"),
        ("#ad5c21", "Warm Copper"),
        ("#db8a27", "Amber Fuel"),
        ("#f2ba3d", "Lamp Gold"),
        ("#ffe066", "Bright Yellow"),
        ("#fff6bd", "Star / Glow Core"),
    ]),
    ("05_Lantern_Red_UI", [
        ("#3b171e", "Ribbon Shadow"),
        ("#632429", "Panel Brown-Red"),
        ("#8f322f", "Terracotta Panel"),
        ("#bf3f34", "Lantern Red"),
        ("#e3644b", "Warm Coral"),
        ("#f7e7c6", "UI Cream Trim"),
    ]),
    ("06_Foliage_Paddy", [
        ("#1c3329", "Deep Canopy Green"),
        ("#2e5436", "Palm Dark"),
        ("#49783e", "Leaf Mid"),
        ("#6da147", "Paddy Green"),
        ("#9ac456", "Sunlit Grass"),
        ("#60c99a", "Eco Mint / LED"),
    ]),
    ("07_Skin_Hair", [
        ("#362026", "Hair Dark Brown"),
        ("#613c32", "Hair Chestnut"),
        ("#996548", "Skin Tan"),
        ("#c98b65", "Skin Warm"),
        ("#e6ae85", "Skin Medium"),
        ("#fad0ad", "Skin Fair"),
    ]),
    ("08_Vehicle_Clothes", [
        ("#213459", "Deep Cobalt"),
        ("#365f96", "Vehicle Blue"),
        ("#5c97cc", "Sky / Glass Blue"),
        ("#a6dbe6", "Glass Highlight"),
        ("#c74242", "Key Paint Primary"),   # Palette swap key 1
        ("#85262c", "Key Paint Shade"),     # Palette swap key 2
    ]),
]

STAGE2_TOWN_SUBPALETTE: list[tuple[str, str]] = [
    ("#181629", "Town Night Outline"),
    ("#2a2942", "Town Asphalt Dark"),
    ("#434563", "Town Asphalt Mid"),
    ("#6d718f", "Town Concrete"),
    ("#9fa5bf", "Town Curb"),
    ("#261c42", "Town Sky Top"),
    ("#452b69", "Town Sky Mid"),
    ("#7d407d", "Town Sky Dusk"),
    ("#cc5a82", "Town Neon Pink"),
    ("#ff8fb8", "Town Neon Pink Glow"),
    ("#2196a6", "Town Neon Cyan"),
    ("#73f0eb", "Town Neon Cyan Glow"),
    ("#f2b63d", "Town Street Gold"),
    ("#fff09e", "Town Highlight"),
    ("#3c6e47", "Town Park Tree"),
    ("#66a658", "Town Bush Light"),
]


def hex_to_rgb(h: str) -> tuple[int, int, int]:
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


def write_gpl(path: Path, title: str, entries: list[tuple[str, str]], cols: int = 6) -> None:
    lines = ["GIMP Palette", f"Name: {title}", f"Columns: {cols}", "#"]
    for hx, name in entries:
        r, g, b = hex_to_rgb(hx)
        lines.append(f"{r:3d} {g:3d} {b:3d}\t{name} ({hx})")
    path.write_text("\n".join(lines) + "\n", encoding="utf-8")


def main() -> None:
    PAL_DIR.mkdir(parents=True, exist_ok=True)

    # 1. Master 48-color palette PNG (6 cols x 8 rows, 20x20 per swatch + 2px border)
    cell = 20
    pad = 2
    cols = 6
    rows = len(MASTER_GROUPS)
    w = cols * (cell + pad) + pad
    h = rows * (cell + pad) + pad
    img = Image.new("RGBA", (w, h), (36, 23, 29, 255))
    draw = ImageDraw.Draw(img)

    flat_entries: list[tuple[str, str]] = []
    json_map: dict[str, dict[str, str]] = {}
    for r_idx, (gname, colors) in enumerate(MASTER_GROUPS):
        json_map[gname] = {}
        for c_idx, (hx, cname) in enumerate(colors):
            flat_entries.append((hx, f"{gname}: {cname}"))
            json_map[gname][cname] = hx
            x0 = pad + c_idx * (cell + pad)
            y0 = pad + r_idx * (cell + pad)
            rgb = hex_to_rgb(hx)
            draw.rectangle([x0, y0, x0 + cell - 1, y0 + cell - 1], fill=(*rgb, 255))

    img.save(PAL_DIR / "master.png", "PNG")
    write_gpl(PAL_DIR / "master.gpl", "Gas Empire Master Palette (48 colors)", flat_entries, cols=6)
    (PAL_DIR / "palette_data.json").write_text(json.dumps(json_map, indent=2), encoding="utf-8")

    # 2. Stage 2 Town Sub-Palette scaffold (4x4 = 16 core colors)
    s2_img = Image.new("RGBA", (4 * (cell + pad) + pad, 4 * (cell + pad) + pad), (24, 22, 41, 255))
    s2_draw = ImageDraw.Draw(s2_img)
    for idx, (hx, _) in enumerate(STAGE2_TOWN_SUBPALETTE):
        cx = idx % 4
        cy = idx // 4
        x0 = pad + cx * (cell + pad)
        y0 = pad + cy * (cell + pad)
        s2_draw.rectangle([x0, y0, x0 + cell - 1, y0 + cell - 1], fill=(*hex_to_rgb(hx), 255))
    s2_img.save(PAL_DIR / "stage2_town.png", "PNG")
    write_gpl(PAL_DIR / "stage2_town.gpl", "Gas Empire Stage 2 Town Sub-Palette", STAGE2_TOWN_SUBPALETTE, cols=4)

    print(f"[OK] Generated 48-color master palette ({len(flat_entries)} colors) and Stage 2 town sub-palette.")


if __name__ == "__main__":
    main()
