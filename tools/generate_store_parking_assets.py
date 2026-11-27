#!/usr/bin/env python3
"""
Generates high-craft Top-Down 60-degree assets for:
  1. Cutaway Convenience Store ("TẠP HÓA") interior with stocked snack/drink shelves,
     wooden checkout counter, cash register, and Cashier space behind the counter!
  2. Matching T-Shaped Roof with a clean cutaway view window over the Tạp Hóa interior
     so players can see customers shopping & the Cashier ringing up purchases live!
  3. 4 Vertical Top-Down Parking Cars (facing UP entering & facing DOWN parked/exiting)
     for the Hourly Paid Car Parking Lot (sedan, SUV, hatchback, yellow minibus).
  4. Parking Meter Coin / Clock icon (12x12) + Shopping Bag icon (8x8).
"""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SPRITES = ROOT / "assets/sprites"

P = {
    "out": (34, 36, 52, 255),
    "out_soft": (58, 62, 82, 255),
    "floor_a": (236, 226, 204, 255),
    "floor_b": (222, 210, 186, 255),
    "wall_m": (184, 190, 204, 255),
    "wall_d": (140, 146, 162, 255),
    "wood_h": (204, 152, 98, 255),
    "wood_m": (166, 114, 68, 255),
    "wood_d": (118, 76, 44, 255),
    "blue_d": (20, 56, 132, 255),
    "blue_m": (32, 88, 196, 255),
    "blue_h": (74, 138, 232, 255),
    "orange_d": (186, 74, 22, 255),
    "orange_m": (236, 114, 32, 255),
    "orange_h": (255, 166, 72, 255),
    "roof_w": (222, 222, 230, 255),
    "roof_s": (198, 198, 210, 255),
    "roof_hi": (240, 240, 246, 255),
    "glass_d": (68, 94, 122, 255),
    "glass_m": (118, 158, 192, 255),
    "glass_h": (182, 218, 240, 255),
    "red": (218, 58, 48, 255),
    "green": (62, 158, 72, 255),
    "yellow": (246, 204, 54, 255),
    "yellow_d": (198, 146, 26, 255),
    "amber_hi": (255, 222, 102, 255),
    "white": (244, 247, 250, 255),
    "teal": (54, 152, 138, 255),
    "teal_h": (92, 194, 178, 255),
    "navy_car": (48, 78, 142, 255),
    "navy_car_h": (88, 128, 198, 255),
    "red_car": (198, 58, 58, 255),
    "red_car_h": (236, 104, 96, 255),
    "silver_car": (186, 196, 210, 255),
    "silver_car_h": (228, 234, 242, 255),
    "shadow": (28, 30, 44, 90),
    "clear": (0, 0, 0, 0),
}

MINI_FONT = {
    "A": [".#.", "#.#", "###", "#.#", "#.#"],
    "D": ["##.", "#.#", "#.#", "#.#", "##."],
    "E": ["###", "#..", "##.", "#..", "###"],
    "G": [".##", "#..", "#.#", "#.#", ".##"],
    "H": ["#.#", "#.#", "###", "#.#", "#.#"],
    "I": ["###", ".#.", ".#.", ".#.", "###"],
    "N": ["#.#", "###", "###", "#.#", "#.#"],
    "O": [".#.", "#.#", "#.#", "#.#", ".#."],
    "P": ["##.", "#.#", "##.", "#..", "#.."],
    "R": ["##.", "#.#", "##.", "#.#", "#.#"],
    "T": ["###", ".#.", ".#.", ".#.", ".#."],
    "U": ["#.#", "#.#", "#.#", "#.#", "###"],
    "X": ["#.#", "#.#", ".#.", "#.#", "#.#"],
    " ": ["...", "...", "...", "...", "..."],
}


def new_img(w: int, h: int, bg=P["clear"]) -> Image.Image:
    return Image.new("RGBA", (w, h), bg)


def save_sprite(im: Image.Image, rel: str) -> None:
    out = SPRITES / rel
    out.parent.mkdir(parents=True, exist_ok=True)
    im.save(out, "PNG")


def rect(im: Image.Image, x0: int, y0: int, x1: int, y1: int, col: tuple) -> None:
    ImageDraw.Draw(im).rectangle([x0, y0, x1, y1], fill=col)


def box(im: Image.Image, x0: int, y0: int, x1: int, y1: int, fill: tuple, outline=P["out"]) -> None:
    ImageDraw.Draw(im).rectangle([x0, y0, x1, y1], fill=fill, outline=outline)


def px(im: Image.Image, x: int, y: int, col: tuple) -> None:
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), col)


def line(im: Image.Image, x0: int, y0: int, x1: int, y1: int, col: tuple) -> None:
    ImageDraw.Draw(im).line([x0, y0, x1, y1], fill=col)


def ellipse(im: Image.Image, x0: int, y0: int, x1: int, y1: int, fill: tuple, outline=None) -> None:
    ImageDraw.Draw(im).ellipse([x0, y0, x1, y1], fill=fill, outline=outline)


def draw_mini_text(im: Image.Image, x: int, y: int, text: str, col: tuple) -> None:
    cx = x
    for ch in text:
        base, acc = ch, ""
        if ch == "Ă":
            base, acc = "A", "breve"
        elif ch == "Đ":
            base, acc = "D", "bar"
        elif ch == "Ạ":
            base, acc = "A", "dot"
        elif ch == "Ó":
            base, acc = "O", "acute"
        elif ch == "Ử":
            base, acc = "U", "horn"
        rows = MINI_FONT.get(base, MINI_FONT[" "])
        for ry, rstr in enumerate(rows):
            for rx, b in enumerate(rstr):
                if b == "#":
                    px(im, cx + rx, y + ry, col)
        if acc == "breve":
            px(im, cx, y - 2, col); px(im, cx + 1, y - 1, col); px(im, cx + 2, y - 2, col)
        elif acc == "bar":
            rect(im, cx - 1, y + 2, cx + 1, y + 2, col)
        elif acc == "dot":
            px(im, cx + 1, y + 6, col)
        elif acc == "acute":
            px(im, cx + 2, y - 2, col); px(im, cx + 1, y - 1, col)
        elif acc == "horn":
            px(im, cx + 3, y, col); px(im, cx + 1, y - 2, col)
        cx += 4 if ch != " " else 3


def generate_cutaway_store_facade() -> None:
    """
    Creates an unobstructed OPEN CUTAWAY TOP-DOWN CONVENIENCE STORE ("TẠP HÓA")
    spanning cleanly from right under the TẠP HÓA header beam down to the entrance door
    (left of x=62 in local coords -> world x=236..296, ZERO overlap with pump canopy at x=298!).
    """
    for tier in range(1, 3):
        fac = new_img(216, 128) # Placed at (236, 60) -> spans y=60..188!

        # --- LEFT WING: FULL UNOBSTRUCTED CUTAWAY TẠP HÓA (x=2..62, y=0..100) ---
        box(fac, 2, 0, 62, 98, P["wall_d"], P["out"])
        # Warm checkered tile floor (x=5..59, y=4..94)
        for ty in range(4, 95, 8):
            for tx in range(5, 60, 8):
                col = P["floor_a"] if ((tx // 8 + ty // 8) % 2 == 0) else P["floor_b"]
                rect(fac, tx, ty, min(59, tx + 7), min(94, ty + 7), col)

        # Back wall cold drink fridge & snack shelf (y=4..18)
        box(fac, 6, 4, 32, 16, P["blue_m"], P["out"])
        rect(fac, 8, 6, 30, 14, P["glass_h"])
        for dx, dcol in [(9, P["red"]), (14, P["orange_m"]), (19, P["green"]), (24, P["yellow"])]:
            rect(fac, dx, 7, dx + 3, 13, dcol)

        box(fac, 35, 4, 58, 16, P["wood_m"], P["out"])
        rect(fac, 37, 6, 56, 8, P["wood_h"])
        for sx, scol in [(38, P["yellow"]), (43, P["red"]), (48, P["green"]), (53, P["orange_h"])]:
            rect(fac, sx, 9, sx + 3, 14, scol)

        # Left side stocked snack shelves (x=6..15, y=22..78)
        box(fac, 6, 22, 16, 78, P["wood_m"], P["out"])
        for sy, scol in [(25, P["orange_m"]), (33, P["green"]), (41, P["red"]), (49, P["yellow"]), (57, P["blue_h"]), (65, P["orange_h"])]:
            rect(fac, 8, sy, 14, sy + 5, scol)

        # Center snack rack when upgraded (tier >= 2)
        if tier >= 2:
            box(fac, 22, 26, 34, 46, P["wood_m"], P["out"])
            rect(fac, 24, 28, 32, 33, P["red"])
            rect(fac, 24, 36, 32, 42, P["yellow"])

        # Open front glass doorway (x=22..44) + welcome mat
        box(fac, 2, 92, 22, 98, P["wall_m"], P["out"])
        rect(fac, 5, 93, 20, 96, P["glass_m"])
        box(fac, 44, 92, 62, 98, P["wall_m"], P["out"])
        rect(fac, 46, 93, 59, 96, P["glass_m"])
        box(fac, 24, 94, 42, 101, P["orange_d"], P["out"])
        rect(fac, 27, 96, 39, 99, P["orange_h"])

        # --- CENTER WING BACK WALL BEHIND PUMPS (x=64..162, y=82..120) ---
        box(fac, 64, 82, 162, 120, P["wall_d"], P["out"])
        for bx in (70, 98, 126):
            box(fac, bx, 90, bx + 22, 98, P["orange_m"], P["out"])
            rect(fac, bx + 2, 92, bx + 20, 94, P["orange_h"])

        # --- RIGHT WING: DRIVE-THROUGH CAR WASH BAY ("RỬA XE") (y=46..100) ---
        box(fac, 152, 46, 212, 100, P["wall_m"], P["out"])
        box(fac, 158, 56, 206, 98, P["out_soft"], P["out"])
        rect(fac, 160, 58, 204, 92, P["out"])
        if tier >= 2:
            box(fac, 162, 62, 170, 88, P["blue_h"], P["blue_d"])
            box(fac, 194, 62, 202, 88, P["blue_h"], P["blue_d"])
            box(fac, 174, 64, 190, 88, P["teal"], P["out"])
            rect(fac, 176, 70, 188, 80, P["teal_h"])
        box(fac, 158, 48, 206, 58, P["blue_m"], P["out"])
        draw_mini_text(fac, 169, 51, "RỬA XE", P["white"])
        for gx in range(160, 204, 4):
            line(fac, gx, 96, gx, 99, P["wall_m"])

        save_sprite(fac, f"buildings/bld_topdown_facade_lv{tier}_01.png")

    # Separate Y-Sorted Checkout Counter + Cash Register (28x16)
    ctr = new_img(28, 16)
    box(ctr, 1, 2, 26, 14, P["wood_m"], P["out"])
    rect(ctr, 2, 3, 25, 7, P["wood_h"])
    rect(ctr, 2, 11, 25, 13, P["wood_d"])
    box(ctr, 14, 0, 23, 8, P["wall_d"], P["out"])
    rect(ctr, 16, 1, 21, 4, P["green"])
    rect(ctr, 16, 5, 21, 7, P["white"])
    save_sprite(ctr, "props/prop_store_counter_01.png")


def generate_cutaway_roof() -> None:
    """
    T-Shaped Roof leaving x=2..66 (world x=234..298) cleanly OPEN for the Tạp Hóa interior
    below the slim top "TẠP HÓA" sign header (y=2..28)!
    """
    for tier in range(1, 4):
        rf = new_img(224, 124)
        rim_main = P["blue_m"] if tier >= 2 else P["orange_m"]
        rim_acc = P["orange_m"] if tier >= 2 else P["red"]

        rect(rf, 68, 66, 222, 72, P["shadow"])
        rect(rf, 68, 118, 174, 123, P["shadow"])

        # Top cutaway sign header over Tạp Hóa (x=2..66, y=2..28 -> joins flush with room y=60!)
        box(rf, 2, 2, 66, 28, rim_main, P["out"])
        rect(rf, 6, 6, 62, 23, P["roof_w"])
        box(rf, 10, 8, 58, 21, P["orange_m"], P["out"])
        draw_mini_text(rf, 18, 12, "TẠP HÓA", P["white"])
        rect(rf, 4, 24, 64, 27, rim_acc)

        # Center + Right roof (x=66..220, y=2..64) + Protruding Pump Canopy (x=66..170, y=54..116)
        box(rf, 66, 2, 220, 64, rim_main, P["out"])
        box(rf, 66, 54, 170, 116, rim_main, P["out"])

        rect(rf, 72, 8, 214, 58, P["roof_w"])
        rect(rf, 72, 56, 164, 110, P["roof_w"])
        line(rf, 72, 8, 214, 8, P["roof_hi"])
        line(rf, 72, 8, 72, 58, P["roof_hi"])
        line(rf, 164, 58, 214, 58, P["roof_s"])
        line(rf, 72, 110, 164, 110, P["roof_s"])

        rect(rf, 168, 60, 218, 64, rim_acc)
        rect(rf, 68, 112, 168, 116, rim_acc)

        box(rf, 186, 22, 202, 36, P["wall_d"], P["out"])
        rect(rf, 188, 24, 200, 34, P["wall_m"])
        for gx in range(190, 199, 3):
            line(rf, gx, 26, gx, 32, P["out_soft"])
        box(rf, 138, 0, 148, 8, P["wall_m"], P["out"])
        line(rf, 140, 3, 146, 3, P["out"])
        line(rf, 140, 6, 146, 6, P["out"])

        box(rf, 84, 18, 164, 36, P["blue_m"], P["out"])
        rect(rf, 87, 21, 96, 33, P["orange_m"])
        rect(rf, 90, 24, 93, 30, P["blue_h"])
        draw_mini_text(rf, 102, 25, "XĂNG ĐẠI GIA", P["white"])

        if tier == 3:
            box(rf, 152, 42, 176, 52, P["blue_d"], P["out"])
            line(rf, 153, 47, 175, 47, P["blue_h"])
            line(rf, 68, 115, 168, 115, P["amber_hi"])

        save_sprite(rf, f"buildings/bld_topdown_roof_lv{tier}_01.png")


def generate_vertical_parking_cars() -> None:
    """4 crisp vertical top-down cars (24x42) for the Hourly Paid Car Parking Lot."""
    palettes = [
        ("teal", P["teal"], P["teal_h"]),
        ("navy", P["navy_car"], P["navy_car_h"]),
        ("red", P["red_car"], P["red_car_h"]),
        ("silver", P["silver_car"], P["silver_car_h"]),
    ]
    for idx, (cname, body, roof) in enumerate(palettes, start=1):
        # Facing UP (driving into stall) & facing DOWN (parked / exiting)
        for facing in ("up", "down"):
            im = new_img(24, 42)
            ellipse(im, 2, 35, 21, 41, P["shadow"])
            box(im, 3, 4, 20, 37, body, P["out"])
            if facing == "down":
                rect(im, 5, 11, 18, 24, roof)
                box(im, 5, 24, 18, 30, P["glass_d"], P["out"])
                rect(im, 7, 25, 16, 28, P["glass_h"])
                box(im, 5, 7, 18, 11, P["glass_d"], P["out"])
                rect(im, 4, 35, 7, 37, P["yellow"])
                rect(im, 16, 35, 19, 37, P["yellow"])
                rect(im, 4, 4, 7, 5, P["red"])
                rect(im, 16, 4, 19, 5, P["red"])
            else:
                rect(im, 5, 15, 18, 28, roof)
                box(im, 5, 10, 18, 16, P["glass_d"], P["out"])
                rect(im, 7, 11, 16, 14, P["glass_h"])
                box(im, 5, 28, 18, 32, P["glass_d"], P["out"])
                rect(im, 4, 4, 7, 6, P["yellow"])
                rect(im, 16, 4, 19, 6, P["yellow"])
                rect(im, 4, 36, 7, 37, P["red"])
                rect(im, 16, 36, 19, 37, P["red"])
            save_sprite(im, f"vehicles/vehicle_park_0{idx}_{facing}.png")

    # Parking UI icon (16x16) for UpgradePanel!
    ic = new_img(16, 16)
    box(ic, 2, 2, 13, 13, P["blue_m"], P["out"])
    rect(ic, 3, 3, 12, 4, P["blue_h"])
    draw_mini_text(ic, 6, 6, "P", P["white"])
    save_sprite(ic, "ui/ui_icon_parking_0.png")

    # Tiny pixel shopping bag (8x8) carried by customers leaving Tạp Hóa!
    bag = new_img(8, 8)
    box(bag, 1, 2, 6, 7, P["orange_m"], P["out"])
    rect(bag, 2, 3, 5, 4, P["orange_h"])
    line(bag, 2, 1, 5, 1, P["white"])
    save_sprite(bag, "fx/fx_shopping_bag_01.png")


def render_preview() -> None:
    canvas = Image.open(SPRITES / "buildings/bg_topdown_plaza_01.png").convert("RGBA")

    def paste_at(rel: str, x: int, y: int) -> None:
        im = Image.open(SPRITES / rel).convert("RGBA")
        canvas.alpha_composite(im, (x, y))

    # Cutaway Tạp Hóa + Pump Back + Rửa Xe (y=60!)
    paste_at("buildings/bld_topdown_facade_lv2_01.png", 236, 60)

    # Cashier INSIDE Tạp Hóa behind checkout counter (100% unobstructed!)
    paste_at("characters/char_cashier_idle_01.png", 272, 92)
    # Checkout counter right in front of Cashier (Y-sorted!)
    paste_at("props/prop_store_counter_01.png", 268, 114)
    # Customers browsing shelves & paying at the checkout counter!
    paste_at("characters/char_guest_03_idle_01.png", 252, 84)
    paste_at("characters/char_guest_06_walk_02.png", 272, 124)
    paste_at("fx/fx_emote_money_01.png", 274, 80)

    # 4 Top-down pumps + tank + price totem
    for px_x in [299, 323, 347, 371]:
        paste_at("buildings/bld_td_pump_lv2_idle_01.png", px_x, 158)
    paste_at("buildings/bld_tank_cutaway_01.png", 184, 100)
    rect(canvas, 191, 112, 228, 124, (234, 156, 36, 255))
    paste_at("props/prop_price_totem_01.png", 214, 128)

    # Live Paid Car Parking Lot (multiple cars parked with hourly meters!)
    paste_at("vehicles/vehicle_parked_bus_01.png", 8, 124)
    paste_at("vehicles/vehicle_park_01_down.png", 49, 134)
    paste_at("vehicles/vehicle_park_03_down.png", 87, 134)
    paste_at("vehicles/vehicle_park_02_up.png", 49, 226)
    paste_at("vehicles/vehicle_park_04_up.png", 87, 226)

    # Cutaway T-Roof (leaves Tạp Hóa interior clearly visible!)
    paste_at("buildings/bld_topdown_roof_lv2_01.png", 232, 34)

    # Active vehicles & staff at pumps
    paste_at("characters/char_attendant_lv3_pump_02.png", 304, 168)
    paste_at("vehicles/vehicle_taxi_run_01.png", 308, 182)
    paste_at("vehicles/vehicle_truck_tet_run_01.png", 336, 226)

    out_art = Path(r"C:\Users\Acer\.gemini\antigravity\brain\ae85c10f-dc1a-47ff-8ae5-c4bb875d2c3d\store_parking_preview.png")
    canvas.resize((960, 540), Image.Resampling.NEAREST).save(out_art, "PNG")
    print("[OK] Rendered Store Cutaway & Paid Parking preview:", out_art)


def main() -> None:
    generate_cutaway_store_facade()
    generate_cutaway_roof()
    generate_vertical_parking_cars()
    render_preview()
    print("[OK] Generated cutaway Tạp Hóa interior, roof, and vertical parking car assets.")


if __name__ == "__main__":
    main()
