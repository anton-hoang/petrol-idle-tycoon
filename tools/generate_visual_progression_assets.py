#!/usr/bin/env python3
"""
Generates 3-tier Visual Progression pixel art assets for Gas Empire: Idle Tycoon:
  1. Pumps (3 distinct silhouettes/materials):
     - Tier 1 (Lv.1-5  Startup): Rusty vintage mechanical pump with analog dial
     - Tier 2 (Lv.6-15 Mid-tier): Clean blue-white electronic pump with LED screen
     - Tier 3 (Lv.16+  Tycoon):  Modern twin-nozzle obsidian/gold pump with dual neon screens
  2. Canopy Roofs (220x132 matching branch roof geometry):
     - Tier 1 (Lv.1-5  Startup): Corrugated galvanized tin roof with rust & patina
     - Tier 3 (Lv.16+  Tycoon):  Modern dark-navy & gold glass skylight roof with solar trim
     (Tier 2 Lv.6-15 uses the clean freshly painted branch-themed roof sprites!)
  3. Price Totem Pylons (44x86 with clean dark LED screen recess for dynamic live digits):
     - prop_price_totem_lv1_01.png (Old gray steel pole + humble board)
     - prop_price_totem_lv2_01.png (Modern royal-blue & orange brand pylon)
     - prop_price_totem_lv3_01.png (Luxury gold-trimmed neon crown pylon)
  4. Construction FX:
     - fx_hammer_01.png (16x16 pixel-art carpenter hammer for unlock celebration)
"""
import random
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SPRITES = ROOT / "assets/sprites"

OUT = (34, 36, 52, 255)
OUT_SOFT = (58, 62, 82, 255)
CLEAR = (0, 0, 0, 0)
SHADOW = (28, 30, 44, 92)
WHITE = (240, 244, 250, 255)
WHITE_S = (196, 204, 218, 255)
BLUE_D = (20, 56, 132, 255)
BLUE_M = (32, 88, 196, 255)
BLUE_H = (74, 138, 232, 255)
ORANGE_D = (182, 72, 22, 255)
ORANGE_M = (236, 114, 32, 255)
ORANGE_H = (255, 168, 72, 255)
RUST_D = (122, 46, 36, 255)
RUST_M = (176, 68, 48, 255)
RUST_H = (212, 106, 68, 255)
TIN_D = (112, 118, 128, 255)
TIN_M = (146, 152, 162, 255)
TIN_H = (182, 188, 198, 255)
GOLD_D = (176, 122, 24, 255)
GOLD_M = (242, 192, 54, 255)
GOLD_H = (255, 236, 132, 255)
NAVY_D = (20, 26, 46, 255)
NAVY_M = (34, 44, 74, 255)
NAVY_H = (56, 72, 112, 255)
GLASS_D = (52, 92, 136, 255)
GLASS_M = (92, 158, 208, 255)
GLASS_H = (168, 224, 250, 255)
GLASS_SHINE = (228, 248, 255, 255)
CYAN_M = (44, 218, 224, 255)
CYAN_H = (152, 252, 250, 255)
LED_BG = (22, 24, 34, 255)
LED_GREEN = (98, 236, 124, 255)
LED_AMBER = (255, 186, 68, 255)
CONCRETE_D = (118, 116, 112, 255)
CONCRETE_M = (158, 154, 146, 255)
WOOD_D = (106, 66, 38, 255)
WOOD_M = (164, 108, 62, 255)
WOOD_H = (206, 152, 96, 255)


def new_img(w: int, h: int, bg=CLEAR) -> Image.Image:
    return Image.new("RGBA", (w, h), bg)


def save_sprite(im: Image.Image, rel: str) -> None:
    out = SPRITES / rel
    out.parent.mkdir(parents=True, exist_ok=True)
    im.save(out, "PNG")


def rect(im: Image.Image, x0: int, y0: int, x1: int, y1: int, col: tuple) -> None:
    ImageDraw.Draw(im).rectangle([x0, y0, x1, y1], fill=col)


def box(im: Image.Image, x0: int, y0: int, x1: int, y1: int, fill: tuple, outline=OUT) -> None:
    ImageDraw.Draw(im).rectangle([x0, y0, x1, y1], fill=fill, outline=outline)


def px(im: Image.Image, x: int, y: int, col: tuple) -> None:
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), col)


def line(im: Image.Image, x0: int, y0: int, x1: int, y1: int, col: tuple) -> None:
    ImageDraw.Draw(im).line([x0, y0, x1, y1], fill=col)


def ellipse(im: Image.Image, x0: int, y0: int, x1: int, y1: int, fill: tuple, outline=None) -> None:
    ImageDraw.Draw(im).ellipse([x0, y0, x1, y1], fill=fill, outline=outline)


def draw_droplet_badge(im: Image.Image, x0: int, y0: int, size: int = 16, frame_col=BLUE_M) -> None:
    x1, y1 = x0 + size - 1, y0 + size - 1
    box(im, x0, y0, x1, y1, frame_col, OUT)
    box(im, x0 + 2, y0 + 2, x1 - 2, y1 - 2, ORANGE_M, BLUE_D)
    rect(im, x0 + 3, y0 + 3, x1 - 3, y0 + 4, ORANGE_H)
    cx, cy = (x0 + x1) // 2, (y0 + y1) // 2 + 1
    r = max(2, size // 4 - 1)
    for dy in range(-r - 2, r + 2):
        for dx in range(-r, r + 1):
            inside = (abs(dx) <= max(0, int((r + 2 + dy) * r / max(1, r + 1)))) if dy < 0 else (dx * dx + dy * dy <= r * r)
            if inside:
                px(im, cx + dx, cy + dy, GLASS_H if (dx <= 0 and dy <= 0) else BLUE_M)
    px(im, cx, cy - r - 2, BLUE_D)
    px(im, cx - 1, cy, WHITE)


def generate_3tier_pumps() -> None:
    # -------------------------------------------------------------------------
    # TIER 1 (Lv.1-5 Startup): Old mechanical hand-crank / analog dial pump (22x30)
    # -------------------------------------------------------------------------
    for st in ("idle", "active"):
        pm = new_img(22, 30)
        # Weathered cement base
        box(pm, 4, 24, 17, 28, CONCRETE_M, OUT)
        rect(pm, 5, 26, 16, 27, CONCRETE_D)
        # Narrow old rusty brick-red cylindrical-ish body
        box(pm, 5, 6, 16, 25, RUST_M, OUT)
        rect(pm, 6, 7, 8, 24, RUST_H)
        rect(pm, 14, 7, 15, 24, RUST_D)
        # Rounded vintage metal dome cap
        box(pm, 6, 3, 15, 7, TIN_M, OUT)
        rect(pm, 7, 4, 12, 5, TIN_H)
        # Analog round mechanical meter face (white dial + black/red hand)
        box(pm, 7, 9, 14, 15, WHITE, OUT)
        rect(pm, 8, 10, 13, 14, (236, 228, 206, 255))
        if st == "active":
            line(pm, 10, 12, 13, 10, RUST_M)
            px(pm, 11, 12, OUT)
        else:
            line(pm, 10, 12, 8, 13, OUT)
        # Scuff/rust dots on lower body
        px(pm, 7, 19, RUST_D)
        px(pm, 13, 21, RUST_D)
        px(pm, 9, 22, TIN_D)
        # Mechanical crank handle on left + single rubber hose on right
        rect(pm, 3, 14, 4, 16, TIN_D)
        line(pm, 17, 11, 19, 13, OUT)
        line(pm, 19, 13, 19, 22, OUT)
        line(pm, 18, 22, 17, 21, OUT)
        save_sprite(pm, f"buildings/bld_td_pump_lv1_{st}_01.png")

    # -------------------------------------------------------------------------
    # TIER 2 (Lv.6-15 Mid-tier): Clean Electronic LED Pump (22x30)
    # -------------------------------------------------------------------------
    for st in ("idle", "active"):
        pm = new_img(22, 30)
        # Crisp concrete curb plinth
        box(pm, 3, 24, 18, 28, WHITE_S, OUT)
        rect(pm, 4, 26, 17, 27, TIN_D)
        # Clean royal-blue outer frame & glossy white face
        box(pm, 3, 3, 18, 25, BLUE_M, OUT)
        rect(pm, 4, 4, 17, 5, BLUE_H)
        box(pm, 5, 6, 16, 23, WHITE, OUT_SOFT)
        # Electronic dark LED screen
        box(pm, 6, 7, 15, 13, LED_BG, BLUE_D)
        if st == "active":
            rect(pm, 7, 8, 14, 10, LED_GREEN)
            rect(pm, 8, 11, 13, 12, LED_AMBER)
        else:
            rect(pm, 7, 9, 13, 10, (56, 144, 92, 255))
        # Brand orange/blue panel badge
        rect(pm, 7, 15, 14, 21, ORANGE_M)
        rect(pm, 7, 15, 14, 16, ORANGE_H)
        rect(pm, 9, 17, 12, 20, BLUE_M)
        # Dual neat hoses on left & right
        line(pm, 2, 10, 1, 21, OUT)
        line(pm, 19, 10, 20, 21, OUT)
        px(pm, 2, 10, ORANGE_M)
        px(pm, 19, 10, ORANGE_M)
        save_sprite(pm, f"buildings/bld_td_pump_lv2_{st}_01.png")

    # -------------------------------------------------------------------------
    # TIER 3 (Lv.16+ Tycoon): Modern Twin-Dispenser Luxury Pump (24x32)
    # -------------------------------------------------------------------------
    for st in ("idle", "active"):
        pm = new_img(24, 32)
        # Wide metallic base with subtle gold trim
        box(pm, 2, 26, 21, 30, NAVY_M, OUT)
        rect(pm, 3, 27, 20, 27, GOLD_M)
        # Twin sleek obsidian/navy arch housing + gold top crown
        box(pm, 2, 4, 21, 27, NAVY_D, OUT)
        box(pm, 3, 2, 20, 5, GOLD_M, OUT)
        rect(pm, 4, 3, 19, 3, GOLD_H)
        # Top status beacon light (glows bright cyan when active!)
        rect(pm, 9, 1, 14, 2, CYAN_H if st == "active" else CYAN_M)
        # Glowing cyan vertical LED edge strips
        led_edge = CYAN_H if st == "active" else CYAN_M
        line(pm, 3, 6, 3, 25, led_edge)
        line(pm, 20, 6, 20, 25, led_edge)
        # Dual twin LED screens side-by-side!
        box(pm, 5, 7, 11, 14, LED_BG, NAVY_H)
        box(pm, 12, 7, 18, 14, LED_BG, NAVY_H)
        if st == "active":
            rect(pm, 6, 8, 10, 10, LED_GREEN)
            rect(pm, 6, 11, 9, 12, GOLD_H)
            rect(pm, 13, 8, 17, 10, CYAN_H)
            rect(pm, 13, 11, 16, 12, LED_GREEN)
        else:
            rect(pm, 6, 9, 10, 10, CYAN_M)
            rect(pm, 13, 9, 17, 10, CYAN_M)
        # Twin modern dispenser lower panels + gold emblem
        box(pm, 5, 16, 18, 24, NAVY_M, NAVY_H)
        rect(pm, 9, 18, 14, 22, GOLD_M)
        rect(pm, 10, 19, 13, 21, ORANGE_M)
        px(pm, 11, 20, CYAN_H)
        # Twin reinforced hoses hanging left & right
        line(pm, 1, 9, 0, 23, OUT)
        line(pm, 22, 9, 23, 23, OUT)
        px(pm, 1, 9, GOLD_M)
        px(pm, 22, 9, GOLD_M)
        save_sprite(pm, f"buildings/bld_td_pump_lv3_{st}_01.png")


def generate_tier1_and_tier3_roofs() -> None:
    # -------------------------------------------------------------------------
    # TIER 1 ROOF (Lv.1-5 Startup): Simple corrugated tin roof with rust patches (220x132)
    # -------------------------------------------------------------------------
    random.seed(105)
    rf1 = new_img(220, 132)
    # Drop shadow
    rect(rf1, 6, 74, 218, 82, SHADOW)
    rect(rf1, 68, 124, 166, 130, SHADOW)
    # Rusty iron outer frame (T-shape)
    box(rf1, 2, 4, 216, 74, RUST_D, OUT)
    box(rf1, 64, 68, 164, 124, RUST_D, OUT)
    rect(rf1, 66, 66, 162, 76, RUST_D)
    rect(rf1, 4, 6, 214, 8, RUST_M)
    # Corrugated galvanized metal sheets interior
    box(rf1, 8, 10, 210, 68, TIN_M, OUT)
    box(rf1, 70, 66, 158, 118, TIN_M, OUT)
    rect(rf1, 71, 64, 157, 72, TIN_M)
    # Corrugated vertical ribs across the tin roof!
    for rx in range(10, 209, 5):
        line(rf1, rx, 11, rx, 67, TIN_H)
        line(rf1, rx + 2, 11, rx + 2, 67, TIN_D)
    for rx in range(72, 157, 5):
        line(rf1, rx, 66, rx, 117, TIN_H)
        line(rf1, rx + 2, 66, rx + 2, 117, TIN_D)
    # Sheet seam horizontal lines & screws
    line(rf1, 8, 38, 210, 38, OUT_SOFT)
    line(rf1, 70, 92, 158, 92, OUT_SOFT)
    # Subtle rust & weathered patina patches
    for rx, ry, rw, rh in [
        (22, 16, 16, 9), (168, 44, 18, 10), (88, 76, 14, 8),
        (132, 98, 16, 9), (48, 52, 12, 8), (186, 18, 12, 7)
    ]:
        rect(rf1, rx, ry, rx + rw, ry + rh, (152, 96, 72, 155))
        rect(rf1, rx + 3, ry + 2, rx + rw - 3, ry + rh - 2, (128, 68, 52, 175))
    # Old patched metal square
    box(rf1, 18, 44, 38, 60, TIN_H, OUT_SOFT)
    px(rf1, 20, 46, OUT); px(rf1, 36, 46, OUT); px(rf1, 20, 58, OUT); px(rf1, 36, 58, OUT)
    # Simple weathered wooden/orange hand-painted signboard on canopy
    box(rf1, 78, 22, 150, 44, WOOD_M, OUT)
    rect(rf1, 80, 24, 148, 26, WOOD_H)
    rect(rf1, 84, 30, 144, 38, RUST_M)
    rect(rf1, 88, 33, 140, 35, WHITE_S)
    # Faded orange strip on front edge
    rect(rf1, 74, 110, 154, 115, RUST_H)
    save_sprite(rf1, "buildings/bld_roof_tier1_rustic_01.png")

    # -------------------------------------------------------------------------
    # TIER 3 ROOF (Lv.16+ Tycoon): Luxury Glass Skylight + Gold/Navy Trim (220x132)
    # -------------------------------------------------------------------------
    rf3 = new_img(220, 132)
    # Drop shadow
    rect(rf3, 6, 74, 218, 82, SHADOW)
    rect(rf3, 68, 124, 166, 130, SHADOW)
    # Sleek obsidian-navy outer fascia with gleaming gold parapet trim
    box(rf3, 2, 4, 216, 74, NAVY_M, OUT)
    box(rf3, 64, 68, 164, 124, NAVY_M, OUT)
    rect(rf3, 66, 66, 162, 76, NAVY_M)
    # Gold inner metallic rim around the entire T-canopy
    rect(rf3, 4, 6, 214, 8, GOLD_H)
    rect(rf3, 4, 71, 64, 73, GOLD_M)
    rect(rf3, 164, 71, 214, 73, GOLD_M)
    rect(rf3, 66, 121, 162, 123, GOLD_H)
    line(rf3, 4, 6, 4, 73, GOLD_M)
    line(rf3, 214, 6, 214, 73, GOLD_M)
    line(rf3, 66, 72, 66, 123, GOLD_M)
    line(rf3, 162, 72, 162, 123, GOLD_M)

    # Modern dark-steel roof deck
    box(rf3, 9, 11, 209, 67, NAVY_D, OUT)
    box(rf3, 71, 67, 157, 117, NAVY_D, OUT)
    rect(rf3, 72, 65, 156, 73, NAVY_D)

    # Translucent Glass Skylight Panels with crisp diagonal specular sky reflections!
    def draw_glass_skylight(x0: int, y0: int, x1: int, y1: int) -> None:
        box(rf3, x0, y0, x1, y1, GLASS_D, OUT)
        rect(rf3, x0 + 2, y0 + 2, x1 - 2, y1 - 2, GLASS_M)
        # Diagonal sky reflection bands
        w_s = x1 - x0
        h_s = y1 - y0
        for s in range(-h_s, w_s, 14):
            for k in range(3):
                for dy in range(2, h_s - 2):
                    sx = x0 + 2 + s + dy + k
                    if x0 + 2 <= sx <= x1 - 2:
                        px(rf3, sx, y0 + dy, GLASS_SHINE if k == 0 else GLASS_H)
        # Aluminum mullion grid bars
        mid_x = (x0 + x1) // 2
        mid_y = (y0 + y1) // 2
        line(rf3, mid_x, y0 + 1, mid_x, y1 - 1, NAVY_H)
        line(rf3, x0 + 1, mid_y, x1 - 1, mid_y, NAVY_H)

    # Left & Right wing skylights + Big dramatic center glass canopy skylight!
    draw_glass_skylight(15, 16, 62, 60)
    draw_glass_skylight(158, 16, 203, 60)
    draw_glass_skylight(77, 68, 151, 108)

    # Premium glowing brand header plaque in center of upper wing
    box(rf3, 68, 16, 152, 54, NAVY_M, GOLD_M)
    draw_droplet_badge(rf3, 74, 24, 20, GOLD_M)
    box(rf3, 98, 22, 146, 46, BLUE_D, CYAN_M)
    rect(rf3, 102, 27, 142, 31, GOLD_H)
    rect(rf3, 102, 35, 134, 38, CYAN_H)
    # Glowing cyan front accent bar
    rect(rf3, 76, 111, 152, 114, CYAN_H)
    save_sprite(rf3, "buildings/bld_roof_tier3_luxury_01.png")


def generate_3tier_price_totems() -> None:
    """
    44x86 Price Totem Pylons across 3 visual tiers.
    All 3 tiers share an identical dark LED screen recess at (x=18..41, y=45..64)
    so PriceTotemDisplay.gd can draw live crisp $X.X price digits & trend arrows on all tiers!
    """
    # TIER 1 (Lv.1-5 Startup): Humble weathered steel pole + faded orange sign
    t1 = new_img(44, 86)
    ellipse(t1, 4, 78, 38, 85, SHADOW)
    box(t1, 6, 10, 14, 80, TIN_M, OUT)
    rect(t1, 7, 11, 9, 79, TIN_H)
    rect(t1, 12, 11, 13, 79, TIN_D)
    box(t1, 5, 8, 15, 12, TIN_D, OUT)
    # Modest signboard panel
    box(t1, 15, 18, 42, 67, CONCRETE_M, OUT)
    box(t1, 17, 20, 40, 41, RUST_M, RUST_D)
    rect(t1, 19, 22, 38, 24, RUST_H)
    draw_droplet_badge(t1, 21, 23, 15, RUST_D)
    # Recessed dark price board box (x=17..41, y=44..65)
    box(t1, 17, 44, 41, 65, LED_BG, OUT)
    line(t1, 18, 54, 40, 54, OUT_SOFT)
    save_sprite(t1, "props/prop_price_totem_lv1_01.png")

    # TIER 2 (Lv.6-15 Mid-tier): Clean modern royal-blue & white pylon
    t2 = new_img(44, 86)
    ellipse(t2, 4, 78, 38, 85, SHADOW)
    box(t2, 4, 4, 16, 80, BLUE_M, OUT)
    rect(t2, 5, 5, 8, 79, BLUE_H)
    rect(t2, 13, 5, 15, 79, BLUE_D)
    box(t2, 5, 2, 15, 8, WHITE, OUT)
    box(t2, 16, 14, 42, 67, WHITE, OUT)
    box(t2, 18, 16, 40, 41, ORANGE_M, BLUE_D)
    draw_droplet_badge(t2, 21, 20, 16, BLUE_M)
    # Clean dark LED screen recess (empty inside so live digits shine!)
    box(t2, 17, 44, 41, 65, LED_BG, OUT)
    line(t2, 18, 54, 40, 54, (42, 48, 62, 255))
    save_sprite(t2, "props/prop_price_totem_lv2_01.png")

    # TIER 3 (Lv.16+ Tycoon): Luxury navy-gold pylon with neon cyan trim & crown beacon
    t3 = new_img(44, 86)
    ellipse(t3, 3, 78, 40, 85, SHADOW)
    box(t3, 4, 4, 16, 80, NAVY_M, OUT)
    rect(t3, 5, 5, 7, 79, GOLD_M)
    rect(t3, 14, 5, 15, 79, CYAN_M)
    # Glowing gold crown cap
    box(t3, 3, 1, 17, 7, GOLD_M, OUT)
    rect(t3, 5, 2, 15, 4, GOLD_H)
    # Luxury framed board with gold border
    box(t3, 16, 12, 43, 69, GOLD_M, OUT)
    box(t3, 17, 13, 42, 68, NAVY_D, GOLD_D)
    box(t3, 18, 15, 41, 41, BLUE_D, CYAN_M)
    draw_droplet_badge(t3, 21, 19, 16, GOLD_M)
    # Glossy dual LED recess
    box(t3, 17, 44, 41, 65, LED_BG, CYAN_M)
    line(t3, 18, 54, 40, 54, (36, 74, 92, 255))
    save_sprite(t3, "props/prop_price_totem_lv3_01.png")


def generate_hammer_fx() -> None:
    """16x16 pixel-art construction hammer icon for unlock celebration FX."""
    hm = new_img(16, 16)
    # Wooden handle (diagonal bottom-left to center)
    for i in range(9):
        x = 2 + i
        y = 13 - i
        rect(hm, x, y - 1, x + 1, y, WOOD_M)
        px(hm, x, y - 1, WOOD_H)
        px(hm, x + 1, y + 1, OUT)
        px(hm, x - 1, y - 1, OUT)
    # Steel hammer head (top-right)
    box(hm, 7, 2, 14, 6, TIN_M, OUT)
    rect(hm, 8, 3, 13, 4, TIN_H)
    rect(hm, 11, 5, 13, 5, TIN_D)
    # Claw notch on left of head
    box(hm, 5, 3, 7, 5, TIN_D, OUT)
    # Gold collar ring
    rect(hm, 9, 6, 11, 7, GOLD_M)
    save_sprite(hm, "fx/fx_hammer_01.png")


def main() -> None:
    generate_3tier_pumps()
    generate_tier1_and_tier3_roofs()
    generate_3tier_price_totems()
    generate_hammer_fx()
    print("[OK] Generated all 3-tier Visual Progression sprites & hammer FX!")


if __name__ == "__main__":
    main()
