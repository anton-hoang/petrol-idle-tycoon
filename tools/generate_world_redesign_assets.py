"""Generate the complete 48-color Master Palette World Redesign asset pack for Gas Empire:
  1. TileSet Atlas (16x16 tiles, 8x10 = 80 tiles):
     - assets/tilesets/world_ground_atlas.png
     - assets/tilesets/world_ground_tileset.tres
  2. Multi-variant Pixel-Art World Props (strictly obeying docs/SCENE_LAYOUT.md scale):
     - Village houses (4 distinct 80x64 variants)
     - Village gate "LANG QUE" (84x44)
     - Tropical palms/areca (3 variants), banana cluster (2 variants), bamboo fence
     - Street corner cafe (2 variants), food cart, utility pole, bus stop shelter
     - Pastel tube houses (4 distinct heights/colors) & lotus pond
     - 4-state Construction Site props (scaffolding, worker hammer 2-frame, cones)
     - Ambient boulevard vehicles: bicycle (2 frames) & city bus (2 frames)
  3. Construction hammer SFX:
     - assets/audio/sfx/sfx_hammer.wav
"""

import math
import random
import struct
import wave
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
TILESET_DIR = ROOT / "assets" / "tilesets"
PROP_DIR = ROOT / "assets" / "sprites" / "props"
VEH_DIR = ROOT / "assets" / "sprites" / "vehicles"
SFX_DIR = ROOT / "assets" / "audio" / "sfx"


def hex_rgba(h: str, a: int = 255) -> tuple[int, int, int, int]:
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


# Master 48-color palette from docs/SCENE_LAYOUT.md
P = {
    # Sky & Hills (cool, low contrast)
    "sky0": hex_rgba("#95bed9"), "sky1": hex_rgba("#b2d3e6"), "sky2": hex_rgba("#d2e6f0"), "sky3": hex_rgba("#eef5f2"),
    "hill0": hex_rgba("#6b9694"), "hill1": hex_rgba("#7ea89a"), "hill2": hex_rgba("#95ba9c"), "hill3": hex_rgba("#aec7a2"),
    # 5 hue-shifted grass shades (warm yellow-green -> cool teal-green)
    "g0": hex_rgba("#a6c963"), "g1": hex_rgba("#86b554"), "g2": hex_rgba("#669c4e"), "g3": hex_rgba("#4d824d"), "g4": hex_rgba("#36684f"),
    # Pastel tube houses
    "pas0": hex_rgba("#d9b4b0"), "pas1": hex_rgba("#c4cedb"), "pas2": hex_rgba("#dfd2a8"),
    # Dirt road
    "d0": hex_rgba("#cba97e"), "d1": hex_rgba("#b08d63"), "d2": hex_rgba("#91704d"), "d3": hex_rgba("#6f533a"),
    # Sidewalk & concrete
    "c0": hex_rgba("#d9cdb9"), "c1": hex_rgba("#c2b49f"), "c2": hex_rgba("#a19688"), "c3": hex_rgba("#7d7670"),
    # Asphalt & road lines
    "a0": hex_rgba("#525766"), "a1": hex_rgba("#434857"), "a2": hex_rgba("#353947"), "line": hex_rgba("#ece6d8"),
    # Water & wood
    "w0": hex_rgba("#7cc2be"), "w1": hex_rgba("#589ea0"), "wood0": hex_rgba("#9c663e"), "wood1": hex_rgba("#78492c"),
    # Focal Player Station
    "p_blue": hex_rgba("#1d6fd6"), "p_sky": hex_rgba("#3898f2"), "p_org": hex_rgba("#f27a24"), "p_gold": hex_rgba("#ffba38"), "p_wht": hex_rgba("#fff8e8"),
    # Focal Rival Station
    "r_red": hex_rgba("#cc2b2b"), "r_hi": hex_rgba("#f04b3e"), "r_gold": hex_rgba("#f5c430"), "r_crm": hex_rgba("#ffe484"),
    # Accents
    "terra": hex_rgba("#b86349"), "f_dk": hex_rgba("#3c593c"), "lotus": hex_rgba("#e68aa2"),
    # Blueprint, green, outline, shadow
    "cyan": hex_rgba("#54d8f2"), "ok": hex_rgba("#58cf7a"), "out": hex_rgba("#252130"), "sh": hex_rgba("#1c1a29", 95),
}


def box(d: ImageDraw.ImageDraw, x0: int, y0: int, x1: int, y1: int, fill, outline=None):
    d.rectangle([x0, y0, x1, y1], fill=fill, outline=outline if outline is not None else P["out"])


def make_tileset_atlas() -> Image.Image:
    T = 16
    cols, rows = 8, 10
    atlas = Image.new("RGBA", (cols * T, rows * T), (0, 0, 0, 0))
    rng = random.Random(2026)

    def put_tile(cx: int, cy: int, tile: Image.Image):
        atlas.paste(tile, (cx * T, cy * T))

    # Row 0: 6 Hue-Shifted Grass Variants
    for v in range(6):
        im = Image.new("RGBA", (T, T), P["g2"])
        px = im.load()
        for y in range(T):
            for x in range(T):
                r = rng.random()
                if v in (0, 1) and r < 0.22:
                    px[x, y] = P["g1"]
                elif v in (2, 3) and r < 0.24:
                    px[x, y] = P["g3"]
                elif r < 0.14:
                    px[x, y] = P["g1"] if (x + y + v) % 2 == 0 else P["g3"]
        # Pixel grass blade tufts & sunlit flecks
        for _ in range(3 + (v % 3)):
            bx, by = rng.randint(1, T - 3), rng.randint(2, T - 2)
            px[bx, by] = P["g0"] if v < 3 else P["g1"]
            px[bx, by - 1] = P["g1"]
            if rng.random() < 0.5:
                px[bx + 1, by] = P["g4"]
        if v == 4:
            px[4, 6] = P["r_crm"]
            px[11, 11] = P["p_wht"]
        elif v == 5:
            px[10, 4] = P["lotus"]
        put_tile(v, 0, im)

    # Row 1: 6 Dirt Road Variants
    for v in range(6):
        im = Image.new("RGBA", (T, T), P["d1"])
        px = im.load()
        for y in range(T):
            for x in range(T):
                r = rng.random()
                if r < 0.22:
                    px[x, y] = P["d0"]
                elif r < 0.40:
                    px[x, y] = P["d2"]
                elif r < 0.44:
                    px[x, y] = P["d3"]
        if v in (2, 4):
            for x in range(T):
                px[x, 5] = P["d2"]
                px[x, 11] = P["d2"]
        put_tile(v, 1, im)

    # Row 2: 6 Organic Rice Paddy Variants (NO straight uniform stripes!)
    for v in range(6):
        im = Image.new("RGBA", (T, T), P["g1"] if v % 2 == 0 else P["g2"])
        px = im.load()
        for y in range(T):
            for x in range(T):
                if (x * 3 + y * 2 + v) % 11 == 0:
                    px[x, y] = P["w0"] if v in (1, 4) else P["g3"]
                elif rng.random() < 0.28:
                    px[x, y] = P["g0"]
                elif rng.random() < 0.20:
                    px[x, y] = P["g3"]
        # Organic staggered rice stalk tufts
        for _ in range(5):
            rx, ry = rng.randint(1, T - 3), rng.randint(2, T - 2)
            px[rx, ry] = P["g3"]
            px[rx, ry - 1] = P["g0"]
            px[rx + 1, ry - 1] = P["g1"]
        put_tile(v, 2, im)

    # Row 3: 6 Sidewalk Stone Paver Variants
    for v in range(6):
        im = Image.new("RGBA", (T, T), P["c0"] if v < 3 else P["c1"])
        d = ImageDraw.Draw(im)
        # Subtle brick/paver mortar seams
        d.line([(0, 0), (T - 1, 0)], fill=P["c2"])
        d.line([(0, 8), (T - 1, 8)], fill=P["c2"])
        off = 4 if v % 2 == 0 else 10
        d.line([(off, 0), (off, 8)], fill=P["c2"])
        d.line([((off + 8) % T, 8), ((off + 8) % T, T - 1)], fill=P["c2"])
        px = im.load()
        for _ in range(6):
            px[rng.randint(1, T - 2), rng.randint(1, T - 2)] = P["c1"] if v < 3 else P["c0"]
        if v == 5:
            # Tiny weed peeking out of sidewalk crack
            px[off, 7] = P["g2"]
            px[off + 1, 7] = P["g1"]
        put_tile(v, 3, im)

    # Row 4: 6 Stained Station Concrete Variants
    for v in range(6):
        im = Image.new("RGBA", (T, T), P["c1"] if v % 2 == 0 else P["c2"])
        d = ImageDraw.Draw(im)
        d.line([(0, 15), (15, 15)], fill=P["c3"])
        if v in (0, 3):
            d.line([(15, 0), (15, 15)], fill=P["c3"])
        px = im.load()
        for _ in range(10):
            px[rng.randint(0, 14), rng.randint(0, 14)] = P["c0"] if rng.random() < 0.45 else P["c3"]
        if v == 4:
            # Subtle warm tire stain
            d.rectangle([3, 5, 11, 10], fill=P["c3"])
        put_tile(v, 4, im)

    # Row 5: 6 Boulevard Asphalt Variants
    for v in range(6):
        im = Image.new("RGBA", (T, T), P["a1"])
        px = im.load()
        for y in range(T):
            for x in range(T):
                r = rng.random()
                if r < 0.16:
                    px[x, y] = P["a0"]
                elif r < 0.30:
                    px[x, y] = P["a2"]
        if v == 5:
            d = ImageDraw.Draw(im)
            d.line([(2, 4), (7, 6), (11, 12)], fill=P["a2"])
        put_tile(v, 5, im)

    # Row 6: 6 Canal/Pond Water Variants
    for v in range(6):
        im = Image.new("RGBA", (T, T), P["w1"])
        px = im.load()
        for y in range(T):
            for x in range(T):
                if (x + y * 2 + v) % 7 == 0:
                    px[x, y] = P["w0"]
        d = ImageDraw.Draw(im)
        wy = 4 + (v * 2) % 9
        d.line([(2 + v % 4, wy), (7 + v % 4, wy)], fill=P["sky3"])
        put_tile(v, 6, im)

    # Row 7 & 8: Organic Autotile / Transition Edges (no hard straight borders!)
    def make_edge_tile(top_col, bot_col, tuft_col, vertical=False) -> Image.Image:
        im = Image.new("RGBA", (T, T), bot_col)
        px = im.load()
        offsets = [6, 7, 9, 8, 6, 7, 10, 9, 7, 6, 8, 9, 7, 8, 6, 7]
        for i in range(T):
            cut = offsets[i]
            for j in range(T):
                if (j < cut) if not vertical else (i < cut):
                    px[i, j] = top_col
                elif (j == cut) if not vertical else (i == cut):
                    px[i, j] = tuft_col
        return im

    put_tile(0, 7, make_edge_tile(P["g2"], P["d1"], P["g3"], False))  # grass -> dirt (N->S)
    put_tile(1, 7, make_edge_tile(P["d1"], P["g2"], P["g1"], False))  # dirt -> grass (N->S)
    put_tile(2, 7, make_edge_tile(P["g2"], P["d1"], P["g3"], True))   # grass -> dirt (W->E)
    put_tile(3, 7, make_edge_tile(P["d1"], P["g2"], P["g1"], True))   # dirt -> grass (W->E)
    # Grass creeping onto sidewalk
    t_gs = make_edge_tile(P["g2"], P["c0"], P["g3"], False)
    d_gs = ImageDraw.Draw(t_gs)
    for gx in [2, 6, 11, 14]:
        d_gs.rectangle([gx, 8, gx + 1, 10], fill=P["g1"])
    put_tile(4, 7, t_gs)
    # Sidewalk -> Asphalt curb with crisp drop shadow
    t_sa = Image.new("RGBA", (T, T), P["a1"])
    d_sa = ImageDraw.Draw(t_sa)
    d_sa.rectangle([0, 0, 15, 7], fill=P["c0"])
    d_sa.rectangle([0, 8, 15, 10], fill=P["c2"])
    d_sa.rectangle([0, 11, 15, 12], fill=P["a2"])
    put_tile(5, 7, t_sa)
    # Concrete -> Asphalt lip
    t_ca = Image.new("RGBA", (T, T), P["a1"])
    d_ca = ImageDraw.Draw(t_ca)
    d_ca.rectangle([0, 0, 15, 9], fill=P["c1"])
    d_ca.rectangle([0, 10, 15, 11], fill=P["c3"])
    d_ca.rectangle([0, 12, 15, 13], fill=P["a2"])
    put_tile(6, 7, t_ca)
    # Grass -> Water canal bank
    put_tile(7, 7, make_edge_tile(P["g3"], P["w1"], P["d2"], False))

    # Row 8: South edges & road lane tiles
    put_tile(0, 8, make_edge_tile(P["w1"], P["g2"], P["d1"], False))  # water -> grass
    # Asphalt -> South Sidewalk curb
    t_as = Image.new("RGBA", (T, T), P["c0"])
    d_as = ImageDraw.Draw(t_as)
    d_as.rectangle([0, 0, 15, 5], fill=P["a1"])
    d_as.rectangle([0, 6, 15, 7], fill=P["a2"])
    d_as.rectangle([0, 8, 15, 10], fill=P["c2"])
    put_tile(1, 8, t_as)
    # Sidewalk -> South Park grass edge
    put_tile(2, 8, make_edge_tile(P["c1"], P["g2"], P["g1"], False))
    # South Park grass -> Lower Street Sidewalk
    put_tile(3, 8, make_edge_tile(P["g3"], P["c0"], P["g1"], False))
    # Asphalt Double Yellow Centerline
    t_yl = Image.new("RGBA", (T, T), P["a1"])
    d_yl = ImageDraw.Draw(t_yl)
    d_yl.rectangle([0, 6, 15, 7], fill=P["r_gold"])
    d_yl.rectangle([0, 9, 15, 10], fill=P["r_gold"])
    put_tile(4, 8, t_yl)
    # Asphalt Dashed White Divider
    t_dw = Image.new("RGBA", (T, T), P["a1"])
    d_dw = ImageDraw.Draw(t_dw)
    d_dw.rectangle([2, 7, 10, 8], fill=P["line"])
    put_tile(5, 8, t_dw)
    # Crosswalk vertical stripe on asphalt
    t_cw = Image.new("RGBA", (T, T), P["a1"])
    d_cw = ImageDraw.Draw(t_cw)
    d_cw.rectangle([3, 1, 12, 5], fill=P["line"])
    d_cw.rectangle([3, 9, 12, 13], fill=P["line"])
    put_tile(6, 8, t_cw)
    # Grass -> Water left/right bank
    put_tile(7, 8, make_edge_tile(P["g2"], P["c1"], P["g4"], True))

    # Row 9: 8 Transparent Decal Tiles (for GroundDecalLayer!)
    # 0: Weeds
    t0 = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    d0 = ImageDraw.Draw(t0)
    for wx, wy in [(3, 11), (6, 12), (9, 10), (11, 12)]:
        d0.line([(wx, wy), (wx - 1, wy - 4)], fill=P["g4"])
        d0.line([(wx + 1, wy), (wx + 2, wy - 3)], fill=P["g0"])
    put_tile(0, 9, t0)
    # 1: Wildflowers
    t1 = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    d1 = ImageDraw.Draw(t1)
    for fx, fy, fc in [(4, 6, P["r_crm"]), (10, 4, P["lotus"]), (8, 11, P["p_wht"]), (13, 10, P["r_gold"])]:
        d1.point((fx, fy + 1), fill=P["g4"])
        d1.rectangle([fx, fy, fx + 1, fy], fill=fc)
    put_tile(1, 9, t1)
    # 2: Pebbles
    t2 = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    d2 = ImageDraw.Draw(t2)
    for sx, sy in [(3, 5), (9, 4), (6, 11), (12, 9)]:
        d2.rectangle([sx, sy, sx + 2, sy + 1], fill=P["c2"])
        d2.point((sx, sy), fill=P["c0"])
    put_tile(2, 9, t2)
    # 3: Fallen leaves
    t3 = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    d3 = ImageDraw.Draw(t3)
    for lx, ly, lc in [(3, 4, P["p_org"]), (10, 6, P["d0"]), (6, 11, P["terra"]), (12, 12, P["p_gold"])]:
        d3.rectangle([lx, ly, lx + 1, ly + 1], fill=lc)
    put_tile(3, 9, t3)
    # 4: Crack
    t4 = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    d4 = ImageDraw.Draw(t4)
    d4.line([(2, 3), (6, 7), (10, 6), (14, 12)], fill=P["a2"])
    d4.line([(6, 7), (5, 12)], fill=P["a2"])
    put_tile(4, 9, t4)
    # 5: Oil slick
    t5 = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    d5 = ImageDraw.Draw(t5)
    d5.ellipse([2, 4, 14, 12], fill=(28, 26, 40, 145))
    d5.ellipse([4, 6, 11, 10], fill=(84, 180, 196, 85))
    d5.point((7, 7), fill=(230, 138, 162, 120))
    put_tile(5, 9, t5)
    # 6: Reflective puddle
    t6 = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    d6 = ImageDraw.Draw(t6)
    d6.ellipse([1, 4, 15, 12], fill=(92, 150, 178, 130))
    d6.line([(4, 7), (10, 7)], fill=(210, 230, 240, 165))
    put_tile(6, 9, t6)
    # 7: Manhole cover
    t7 = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    d7 = ImageDraw.Draw(t7)
    d7.ellipse([2, 2, 13, 13], fill=P["c3"], outline=P["out"])
    d7.ellipse([4, 4, 11, 11], fill=P["a2"], outline=P["c2"])
    d7.line([(5, 7), (10, 7)], fill=P["c2"])
    d7.line([(7, 5), (7, 10)], fill=P["c2"])
    put_tile(7, 9, t7)

    return atlas


def write_tileset_tres(path: Path) -> None:
    lines = [
        "[gd_resource type=\"TileSet\" load_steps=3 format=3]",
        "",
        "[ext_resource type=\"Texture2D\" path=\"res://assets/tilesets/world_ground_atlas.png\" id=\"1\"]",
        "",
        "[sub_resource type=\"TileSetAtlasSource\" id=\"TileSetAtlasSource_1\"]",
        "texture = ExtResource(\"1\")",
        "texture_region_size = Vector2i(16, 16)",
    ]
    for cy in range(10):
        for cx in range(8):
            lines.append(f"{cx}:{cy}/0 = 0")
    lines += [
        "",
        "[resource]",
        "tile_size = Vector2i(16, 16)",
        "sources/0 = SubResource(\"TileSetAtlasSource_1\")",
        "",
    ]
    path.write_text("\n".join(lines), encoding="utf-8")


def make_village_house(variant: int) -> Image.Image:
    # 5x4 tiles = 80x64 px (4 distinct Vietnamese countryside houses)
    w, h = 80, 64
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # 60-deg cast shadow
    d.rectangle([10, 48, 76, 61], fill=P["sh"])

    if variant == 0:
        # Terracotta tile roof cottage with front veranda
        box(d, 8, 26, 68, 56, P["c0"])
        box(d, 6, 10, 70, 32, P["terra"])
        d.rectangle([8, 12, 68, 22], fill=P["r_hi"])
        for rx in range(10, 68, 6):
            d.line([(rx, 11), (rx, 31)], fill=P["wood1"])
        # Wooden door & shuttered windows
        box(d, 31, 38, 43, 56, P["wood0"])
        box(d, 14, 36, 25, 46, P["w1"])
        box(d, 50, 36, 61, 46, P["w1"])
        d.rectangle([10, 52, 66, 56], fill=P["c2"])
    elif variant == 1:
        # Blue-grey corrugated tin roof countryside house
        box(d, 10, 28, 70, 56, P["pas2"])
        box(d, 6, 12, 74, 30, P["a0"])
        for rx in range(8, 73, 4):
            d.line([(rx, 13), (rx, 29)], fill=P["sky0"] if rx % 8 == 0 else P["a1"])
        box(d, 16, 38, 28, 56, P["wood1"])
        box(d, 36, 36, 50, 46, P["sky1"])
        box(d, 55, 36, 65, 46, P["sky1"])
        # Small porch awning
        box(d, 14, 32, 32, 37, P["p_org"])
    elif variant == 2:
        # Two-story wooden attic house (nha gac)
        box(d, 12, 22, 66, 56, P["c1"])
        box(d, 14, 14, 64, 32, P["wood0"])
        box(d, 8, 4, 70, 20, P["terra"])
        for rx in range(10, 68, 6):
            d.line([(rx, 5), (rx, 19)], fill=P["wood1"])
        # Upper balcony rail + windows
        box(d, 22, 22, 56, 32, P["wood1"])
        d.rectangle([24, 24, 35, 30], fill=P["sky1"])
        d.rectangle([42, 24, 53, 30], fill=P["sky1"])
        box(d, 32, 40, 46, 56, P["wood1"])
        box(d, 17, 40, 27, 48, P["sky1"])
        box(d, 51, 40, 61, 48, P["sky1"])
    else:
        # Cream courtyard cottage with red-trim roof & side annex
        box(d, 6, 28, 52, 56, P["p_wht"])
        box(d, 50, 34, 72, 56, P["c0"])
        box(d, 4, 12, 54, 30, P["r_red"])
        d.rectangle([6, 14, 52, 20], fill=P["terra"])
        box(d, 48, 22, 74, 36, P["hill0"])
        box(d, 22, 39, 34, 56, P["wood0"])
        box(d, 10, 37, 18, 46, P["w0"])
        box(d, 38, 37, 46, 46, P["w0"])
        box(d, 56, 40, 66, 50, P["w0"])
    return img


def make_village_gate() -> Image.Image:
    w, h = 84, 44
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([10, 34, 22, 42], fill=P["sh"])
    d.rectangle([64, 34, 78, 42], fill=P["sh"])
    # Brick pillars
    box(d, 8, 12, 20, 40, P["c0"])
    box(d, 64, 12, 76, 40, P["c0"])
    d.rectangle([10, 32, 18, 39], fill=P["terra"])
    d.rectangle([66, 32, 74, 39], fill=P["terra"])
    # Arch signboard + terracotta tile eaves
    box(d, 4, 4, 80, 14, P["terra"])
    d.rectangle([6, 6, 78, 10], fill=P["r_hi"])
    box(d, 12, 12, 72, 24, P["r_red"])
    d.rectangle([14, 14, 70, 22], fill=P["wood1"])
    d.rectangle([16, 15, 68, 21], fill=P["r_red"])
    # Gold decorative end caps
    d.rectangle([16, 17, 20, 19], fill=P["r_gold"])
    d.rectangle([64, 17, 68, 19], fill=P["r_gold"])
    return img


def make_palm_tree(variant: int) -> Image.Image:
    w, h = 34, 46
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([10, 38, 26, 44], fill=P["sh"])
    # Slightly curved segmented trunk
    lean = -2 if variant == 0 else (2 if variant == 1 else 0)
    cx = 17
    for step in range(8):
        ty = 39 - step * 3
        tx = cx + int(round(lean * (step / 7.0)))
        box(d, tx - 2, ty - 2, tx + 2, ty + 1, P["wood0"] if step % 2 == 0 else P["wood1"])
    top_x, top_y = cx + lean, 14
    # Palm fronds radiating in 6 directions (chunky stepped pixel clusters)
    fronds = [
        (-12, -4), (-11, 4), (-6, -9),
        (12, -4), (11, 4), (6, -9),
    ]
    c_main = P["g2"] if variant != 2 else P["g1"]
    c_hi = P["g0"]
    c_dk = P["g4"]
    for dx, dy in fronds:
        x1, y1 = top_x + dx, top_y + dy
        d.line([(top_x, top_y), (x1, y1)], fill=P["out"], width=5)
    for dx, dy in fronds:
        x1, y1 = top_x + dx, top_y + dy
        d.line([(top_x, top_y), (x1, y1)], fill=c_dk, width=3)
        d.line([(top_x, top_y - 1), (x1, y1 - 1)], fill=c_main, width=2)
        d.point(((top_x + x1) // 2, (top_y + y1) // 2 - 1), fill=c_hi)
    # Coconuts / areca cluster under crown
    for bx, by in [(top_x - 2, top_y + 2), (top_x + 2, top_y + 2), (top_x, top_y + 4)]:
        d.rectangle([bx - 1, by - 1, bx + 1, by + 1], fill=P["d2"], outline=P["out"])
    return img


def make_banana_cluster(variant: int) -> Image.Image:
    w, h = 28, 30
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([6, 22, 24, 28], fill=P["sh"])
    box(d, 11, 16, 16, 25, P["g3"])
    leaves = [(-9, -6), (-8, 1), (9, -6), (8, 1), (0, -10)]
    for dx, dy in leaves:
        d.line([(14, 16), (14 + dx, 14 + dy)], fill=P["out"], width=5)
    for dx, dy in leaves:
        col = P["g0"] if (dy < -4 or variant == 1) else P["g1"]
        d.line([(14, 16), (14 + dx, 14 + dy)], fill=col, width=3)
    return img


def make_street_cafe(variant: int) -> Image.Image:
    w, h = 44, 28
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Low Vietnamese sidewalk plastic table + 3 low plastic stools + iced coffee cups
    d.ellipse([10, 14, 34, 26], fill=P["sh"])
    stool_c = P["p_sky"] if variant == 0 else P["r_hi"]
    for sx, sy in [(6, 14), (32, 14), (19, 20)]:
        box(d, sx, sy, sx + 6, sy + 6, stool_c)
        d.rectangle([sx + 1, sy + 1, sx + 5, sy + 2], fill=P["p_wht"])
    box(d, 14, 8, 30, 18, P["p_wht"] if variant == 0 else P["r_crm"])
    # 2 tiny iced coffee glasses on table
    d.rectangle([17, 10, 19, 13], fill=P["wood1"])
    d.rectangle([25, 11, 27, 14], fill=P["wood0"])
    if variant == 1:
        # Small striped umbrella shade
        d.ellipse([12, 1, 32, 13], fill=P["p_org"], outline=P["out"])
        d.rectangle([13, 6, 31, 8], fill=P["p_wht"])
    return img


def make_food_cart() -> Image.Image:
    w, h = 34, 32
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([6, 25, 30, 30], fill=P["sh"])
    # Wheels
    box(d, 7, 23, 12, 28, P["a2"])
    box(d, 22, 23, 27, 28, P["a2"])
    # Cart body + glass display
    box(d, 6, 11, 28, 25, P["p_gold"])
    box(d, 8, 12, 26, 18, P["sky2"])
    d.rectangle([10, 14, 16, 17], fill=P["terra"])
    d.rectangle([18, 14, 24, 17], fill=P["g0"])
    # Striped umbrella canopy
    box(d, 3, 2, 31, 9, P["r_red"])
    for sx in range(5, 29, 6):
        d.rectangle([sx, 3, sx + 2, 8], fill=P["p_wht"])
    return img


def make_utility_pole() -> Image.Image:
    w, h = 16, 52
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([7, 45, 14, 50], fill=P["sh"])
    box(d, 6, 4, 10, 48, P["c2"])
    d.line([(7, 5), (7, 47)], fill=P["c0"])
    # Crossarms + ceramic insulators
    box(d, 1, 8, 15, 11, P["a0"])
    box(d, 2, 15, 14, 17, P["a0"])
    for ix in [3, 12]:
        d.rectangle([ix, 6, ix + 1, 8], fill=P["sky3"])
    return img


def make_bus_stop() -> Image.Image:
    w, h = 54, 30
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([6, 22, 52, 28], fill=P["sh"])
    # Bench & glass back panel
    box(d, 6, 10, 42, 24, P["sky1"])
    box(d, 9, 17, 39, 22, P["p_org"])
    # Slanted blue transit roof
    box(d, 4, 3, 44, 12, P["p_blue"])
    d.rectangle([6, 5, 42, 8], fill=P["p_sky"])
    # Round bus sign pole on right
    box(d, 46, 10, 49, 25, P["c2"])
    d.ellipse([43, 3, 52, 12], fill=P["p_gold"], outline=P["out"])
    return img


def make_tube_house(variant: int) -> Image.Image:
    # Lower-street pastel Vietnamese tube houses (low contrast under bottom sheet!)
    heights = [68, 78, 62, 74]
    w, h = 54, heights[variant % 4]
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    wall_cols = [P["pas0"], P["pas1"], P["pas2"], P["hill3"]]
    roof_cols = [P["hill0"], P["c2"], P["d1"], P["hill1"]]
    wc = wall_cols[variant % 4]
    rc = roof_cols[variant % 4]

    box(d, 4, 12, w - 5, h - 4, wc, outline=P["a0"])
    box(d, 2, 4, w - 3, 18, rc, outline=P["a0"])
    # Subtle soft pastel windows + ground shutter door
    for wy in range(22, h - 22, 15):
        for wx in [10, 29]:
            box(d, wx, wy, wx + 13, wy + 10, P["sky1"], outline=P["a0"])
            d.line([(wx + 6, wy), (wx + 6, wy + 10)], fill=P["a0"])
    box(d, 16, h - 20, 38, h - 4, P["c2"], outline=P["a0"])
    for gy in range(h - 17, h - 5, 3):
        d.line([(17, gy), (37, gy)], fill=P["c3"])
    return img


def make_lotus_pond() -> Image.Image:
    w, h = 96, 54
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Natural curved organic pond bank
    d.ellipse([2, 4, w - 3, h - 3], fill=P["d2"], outline=P["g4"])
    d.ellipse([6, 8, w - 7, h - 7], fill=P["w1"])
    d.ellipse([12, 12, w - 14, h - 12], fill=P["w0"])
    # Lily pads & pink lotus blossoms
    pads = [(22, 20, True), (36, 30, False), (54, 18, True), (68, 28, True), (46, 36, False), (76, 20, False)]
    for lx, ly, has_flower in pads:
        d.ellipse([lx - 6, ly - 4, lx + 6, ly + 4], fill=P["g2"], outline=P["g4"])
        d.line([(lx, ly), (lx + 5, ly - 2)], fill=P["w0"])
        if has_flower:
            d.ellipse([lx - 3, ly - 3, lx + 3, ly + 2], fill=P["lotus"], outline=P["terra"])
            d.point((lx, ly - 1), fill=P["r_crm"])
    return img


def make_bicycle_frame(frame: int) -> Image.Image:
    w, h = 30, 20
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([3, 11, 11, 19], fill=P["a2"], outline=P["out"])
    d.ellipse([19, 11, 27, 19], fill=P["a2"], outline=P["out"])
    d.line([(7, 15), (14, 10), (23, 15)], fill=P["p_sky"], width=2)
    d.line([(20, 8), (23, 15)], fill=P["c0"], width=2)
    # Rider with conical hat (non la)!
    dy = 0 if frame == 0 else -1
    box(d, 11, 6 + dy, 17, 13 + dy, P["p_org"])
    d.polygon([(9, 6 + dy), (15, 1 + dy), (21, 6 + dy)], fill=P["r_crm"], outline=P["out"])
    return img


def make_citybus_frame(frame: int) -> Image.Image:
    w, h = 86, 36
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    dy = 0 if frame == 0 else -1
    d.rectangle([4, 29, 82, 35], fill=P["sh"])
    # Bus body (classic Vietnamese blue-white-yellow city bus!)
    box(d, 3, 5 + dy, 83, 28 + dy, P["p_blue"])
    d.rectangle([5, 7 + dy, 81, 13 + dy], fill=P["p_wht"])
    d.rectangle([5, 22 + dy, 81, 25 + dy], fill=P["p_gold"])
    # Panoramic side windows
    for wx in range(8, 70, 12):
        box(d, wx, 9 + dy, wx + 9, 18 + dy, P["sky1"])
    # Front windshield & headlights
    box(d, 74, 9 + dy, 82, 20 + dy, P["sky2"])
    d.rectangle([80, 21 + dy, 83, 24 + dy], fill=P["r_crm"])
    # Wheels
    for wx in [14, 62]:
        d.ellipse([wx, 24, wx + 10, 34], fill=P["a2"], outline=P["out"])
        d.ellipse([wx + 3, 27, wx + 7, 31], fill=P["c1"])
    return img


def make_hammer_sfx(path: Path) -> None:
    sr = 22050
    dur = 0.34
    n = int(sr * dur)
    samples = [0.0] * n
    rng = random.Random(303)
    for t0, pitch in [(0.0, 1.0), (0.16, 1.12)]:
        s0 = int(t0 * sr)
        for i in range(s0, n):
            dt = (i - s0) / float(sr)
            if dt > 0.14:
                break
            thud = math.sin(2.0 * math.pi * 240.0 * pitch * dt) * math.exp(-dt / 0.022) * 0.55
            clink = (
                math.sin(2.0 * math.pi * 1650.0 * pitch * dt) * 0.35
                + math.sin(2.0 * math.pi * 3100.0 * pitch * dt) * 0.22
            ) * math.exp(-dt / 0.018)
            snap = rng.uniform(-1.0, 1.0) * math.exp(-dt / 0.004) * 0.35
            samples[i] += (thud + clink + snap) * 0.65
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        buf = bytearray()
        for s in samples:
            buf.extend(struct.pack("<h", int(max(-0.98, min(0.98, s)) * 32767.0)))
        wf.writeframes(bytes(buf))


def main() -> None:
    TILESET_DIR.mkdir(parents=True, exist_ok=True)
    PROP_DIR.mkdir(parents=True, exist_ok=True)
    VEH_DIR.mkdir(parents=True, exist_ok=True)
    SFX_DIR.mkdir(parents=True, exist_ok=True)

    make_tileset_atlas().save(TILESET_DIR / "world_ground_atlas.png")
    write_tileset_tres(TILESET_DIR / "world_ground_tileset.tres")

    for i in range(4):
        make_village_house(i).save(PROP_DIR / f"prop_village_house_0{i+1}.png")
    make_village_gate().save(PROP_DIR / "prop_village_gate_01.png")
    for i in range(3):
        make_palm_tree(i).save(PROP_DIR / f"prop_palm_0{i+1}.png")
    for i in range(2):
        make_banana_cluster(i).save(PROP_DIR / f"prop_banana_0{i+1}.png")
    for i in range(2):
        make_street_cafe(i).save(PROP_DIR / f"prop_street_cafe_0{i+1}.png")
    make_food_cart().save(PROP_DIR / "prop_food_cart_01.png")
    make_utility_pole().save(PROP_DIR / "prop_utility_pole_01.png")
    make_bus_stop().save(PROP_DIR / "prop_bus_stop_01.png")
    for i in range(4):
        make_tube_house(i).save(PROP_DIR / f"prop_tubehouse_0{i+1}.png")
    make_lotus_pond().save(PROP_DIR / "prop_lotus_pond_01.png")

    for i in range(2):
        make_bicycle_frame(i).save(VEH_DIR / f"vehicle_bicycle_run_0{i+1}.png")
        make_citybus_frame(i).save(VEH_DIR / f"vehicle_citybus_run_0{i+1}.png")

    make_hammer_sfx(SFX_DIR / "sfx_hammer.wav")
    print("Generated World Redesign TileSet, 24 pixel-art props/vehicles, and sfx_hammer.wav!")


if __name__ == "__main__":
    main()
