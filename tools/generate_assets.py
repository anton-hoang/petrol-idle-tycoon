#!/usr/bin/env python3
"""
Procedural Pixel Art Asset Generator for Gas Empire: Idle Tycoon (Stage 1).
Generates a strict 32-color palette (.png + .gpl) and crisp pixel sprites
following the naming convention: <loai>_<ten>_<frame>.png.
"""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "assets"

# 32-color Stage 1 palette (earthy village browns, paddy greens, sunny yellows, crisp darks)
PALETTE_HEX = [
    ("#141013", "Ink Black"),         # 0  outline / deep shadow
    ("#261f24", "Charcoal"),          # 1  tire / dark metal
    ("#3d3f47", "Asphalt Dark"),      # 2  road dark
    ("#585b66", "Asphalt Mid"),       # 3  road mid
    ("#878c99", "Steel Light"),       # 4  chrome / rim
    ("#d4d8e0", "Highlight White"),   # 5  glass shine / white
    ("#f5f0dc", "Warm Cream"),        # 6  UI panel bg / light
    ("#d9c89e", "Sand Beige"),        # 7  UI border / dry dirt
    ("#a88b5d", "Earth Light"),       # 8  dirt path
    ("#7d5b3b", "Earth Mid"),         # 9  wood / village soil
    ("#543824", "Earth Dark"),        # 10 dark wood / trunk
    ("#382116", "Deep Brown"),        # 11 shadow wood
    ("#f2d152", "Sun Gold"),          # 12 coin / VIP gold / lamp
    ("#d99a2b", "Amber Fuel"),        # 13 fuel / warm orange
    ("#b86b24", "Rust Orange"),       # 14 terracotta roof
    ("#c93a3a", "Key Red Primary"),   # 15 KEY COLOR 1 for palette swap!
    ("#8a2222", "Key Red Shade"),     # 16 KEY COLOR 2 for palette swap!
    ("#e86a73", "Soft Coral"),        # 17 alert / awning stripe
    ("#94d158", "Paddy Bright"),      # 18 sunlit rice field
    ("#5fa343", "Leaf Green"),        # 19 palm leaf / grass
    ("#387034", "Jungle Green"),      # 20 shaded foliage
    ("#234729", "Deep Green"),        # 21 distant trees
    ("#96d4e0", "Sky Horizon"),       # 22 window / morning sky
    ("#5b9bd5", "Sky Day"),           # 23 day sky / uniform
    ("#34639e", "Cobalt Blue"),       # 24 uniform shade / pump blue
    ("#1e3661", "Night Blue"),        # 25 night sky / deep uniform
    ("#f0c29e", "Skin Light"),        # 26 character skin
    ("#cc9168", "Skin Shade"),        # 27 character skin shade
    ("#8f6299", "Dusk Purple"),       # 28 distant mountain
    ("#5c3f6b", "Mountain Shadow"),   # 29 mountain shade
    ("#63d4a3", "Mint Eco"),          # 30 green energy / ok status
    ("#ffeb85", "Lamp Glow"),         # 31 warm bulb glow
]


def hex_to_rgba(h: str, a: int = 255) -> tuple[int, int, int, int]:
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


C = [hex_to_rgba(h) for h, _ in PALETTE_HEX]
T = (0, 0, 0, 0)  # transparent


def new_img(w: int, h: int) -> Image.Image:
    return Image.new("RGBA", (w, h), T)


def save_img(img: Image.Image, rel_path: str) -> None:
    out = ASSETS / rel_path
    out.parent.mkdir(parents=True, exist_ok=True)
    img.save(out, "PNG")


def rect(img: Image.Image, x0: int, y0: int, x1: int, y1: int, col: tuple) -> None:
    d = ImageDraw.Draw(img)
    d.rectangle([x0, y0, x1, y1], fill=col)


def px(img: Image.Image, x: int, y: int, col: tuple) -> None:
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), col)


def generate_palette() -> None:
    # 32x8 PNG swatch
    img = Image.new("RGBA", (32 * 4, 16), T)
    for i, col in enumerate(C):
        rect(img, i * 4, 0, i * 4 + 3, 15, col)
    save_img(img, "palettes/stage1.png")

    # GIMP .gpl file
    gpl_lines = [
        "GIMP Palette",
        "Name: Gas Empire Stage 1 (32 colors)",
        "Columns: 8",
        "#",
    ]
    for (h, name), (r, g, b, _) in zip(PALETTE_HEX, C):
        gpl_lines.append(f"{r:3d} {g:3d} {b:3d}\t{name} ({h})")
    gpl_path = ASSETS / "palettes/stage1.gpl"
    gpl_path.parent.mkdir(parents=True, exist_ok=True)
    gpl_path.write_text("\n".join(gpl_lines) + "\n", encoding="utf-8")


def draw_wheel(img: Image.Image, cx: int, cy: int, r: int, frame: int) -> None:
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            d2 = dx * dx + dy * dy
            if d2 <= r * r:
                col = C[1] if d2 > (r - 1) * (r - 1) else C[4]
                px(img, cx + dx, cy + dy, col)
    # Rotating hub dot
    hx = cx + (1 if frame % 2 == 0 else -1) if r >= 2 else cx
    px(img, hx, cy, C[0])


def generate_vehicles() -> None:
    # 1. Motorbike (24x18) - uses C[15] & C[16] for palette swap
    for f in range(2):
        img = new_img(24, 18)
        bob = 0 if f == 0 else 1
        # Rider
        rect(img, 8, 2 + bob, 12, 5 + bob, C[24])   # helmet
        rect(img, 9, 4 + bob, 12, 5 + bob, C[26])   # face
        rect(img, 8, 6 + bob, 13, 10 + bob, C[23])  # shirt
        rect(img, 12, 7 + bob, 16, 8 + bob, C[26])  # arm to handlebar
        # Bike body (key colors)
        rect(img, 5, 10 + bob, 17, 13 + bob, C[15])
        rect(img, 5, 12 + bob, 17, 13 + bob, C[16])
        rect(img, 15, 7 + bob, 17, 11 + bob, C[15]) # front shield
        px(img, 18, 9 + bob, C[12])                 # headlight
        rect(img, 3, 12 + bob, 6, 13 + bob, C[4])   # exhaust
        # Wheels
        draw_wheel(img, 6, 15, 2, f)
        draw_wheel(img, 18, 15, 2, f)
        save_img(img, f"sprites/vehicles/vehicle_motorbike_{f}.png")

    # 2. Three-wheeler / Xe ba gac (32x22)
    for f in range(2):
        img = new_img(32, 22)
        bob = 0 if f == 0 else 1
        # Cargo bed back
        rect(img, 2, 8 + bob, 17, 16 + bob, C[16])
        rect(img, 3, 9 + bob, 16, 14 + bob, C[15])
        rect(img, 4, 6 + bob, 15, 8 + bob, C[8])    # cargo boxes
        rect(img, 8, 5 + bob, 13, 8 + bob, C[9])
        # Cab front
        rect(img, 18, 5 + bob, 26, 16 + bob, C[15])
        rect(img, 18, 14 + bob, 27, 16 + bob, C[16])
        rect(img, 21, 7 + bob, 25, 11 + bob, C[22]) # windshield
        rect(img, 19, 8 + bob, 21, 11 + bob, C[26]) # driver
        px(img, 27, 13 + bob, C[12])                # headlight
        # Wheels
        draw_wheel(img, 7, 18, 3, f)
        draw_wheel(img, 24, 18, 3, f)
        save_img(img, f"sprites/vehicles/vehicle_threewheeler_{f}.png")

    # 3. Taxi (38x20)
    for f in range(2):
        img = new_img(38, 20)
        bob = 0 if f == 0 else 1
        # Lower body
        rect(img, 2, 9 + bob, 35, 15 + bob, C[15])
        rect(img, 2, 13 + bob, 35, 15 + bob, C[16])
        # Roof & windows
        rect(img, 9, 4 + bob, 26, 9 + bob, C[15])
        rect(img, 11, 5 + bob, 17, 8 + bob, C[22])
        rect(img, 19, 5 + bob, 25, 8 + bob, C[22])
        # Taxi roof sign
        rect(img, 15, 2 + bob, 20, 3 + bob, C[12])
        px(img, 16, 2 + bob, C[0])
        px(img, 18, 2 + bob, C[0])
        # Checkered stripe & lights
        for sx in range(5, 32, 4):
            px(img, sx, 11 + bob, C[0])
            px(img, sx + 1, 11 + bob, C[6])
        rect(img, 34, 10 + bob, 35, 12 + bob, C[31])
        rect(img, 2, 10 + bob, 3, 12 + bob, C[17])
        # Wheels
        draw_wheel(img, 9, 16, 3, f)
        draw_wheel(img, 28, 16, 3, f)
        save_img(img, f"sprites/vehicles/vehicle_taxi_{f}.png")

    # 4. Small Truck / Xe tai nho (48x26)
    for f in range(2):
        img = new_img(48, 26)
        bob = 0 if f == 0 else 1
        # Cargo box
        rect(img, 2, 3 + bob, 30, 18 + bob, C[6])
        rect(img, 2, 16 + bob, 30, 18 + bob, C[7])
        rect(img, 3, 4 + bob, 29, 5 + bob, C[4])
        for rx in range(6, 28, 5):
            rect(img, rx, 6 + bob, rx, 15 + bob, C[7])
        # Chassis
        rect(img, 4, 18 + bob, 44, 20 + bob, C[1])
        # Cab (key colors)
        rect(img, 31, 6 + bob, 44, 19 + bob, C[15])
        rect(img, 31, 16 + bob, 45, 19 + bob, C[16])
        rect(img, 36, 8 + bob, 43, 13 + bob, C[22])
        rect(img, 43, 14 + bob, 45, 16 + bob, C[31])
        # Wheels
        draw_wheel(img, 10, 21, 4, f)
        draw_wheel(img, 37, 21, 4, f)
        save_img(img, f"sprites/vehicles/vehicle_truck_{f}.png")

    # 5. VIP Car (44x20)
    for f in range(2):
        img = new_img(44, 20)
        bob = 0 if f == 0 else 1
        # Sleek sedan body
        rect(img, 2, 9 + bob, 41, 15 + bob, C[15])
        rect(img, 2, 13 + bob, 41, 15 + bob, C[16])
        # Gold trim line
        rect(img, 4, 11 + bob, 39, 11 + bob, C[12])
        # Sleek tinted cabin
        rect(img, 10, 5 + bob, 30, 9 + bob, C[15])
        rect(img, 12, 6 + bob, 28, 8 + bob, C[25])
        px(img, 14, 6 + bob, C[5])
        px(img, 22, 6 + bob, C[5])
        # Hood ornament & headlights
        px(img, 40, 8 + bob, C[12])
        rect(img, 40, 10 + bob, 41, 12 + bob, C[31])
        rect(img, 2, 10 + bob, 3, 12 + bob, C[17])
        draw_wheel(img, 10, 16, 3, f)
        draw_wheel(img, 33, 16, 3, f)
        save_img(img, f"sprites/vehicles/vehicle_vip_{f}.png")

    # 6. Fuel Tanker Truck (56x28)
    for f in range(2):
        img = new_img(56, 28)
        bob = 0 if f == 0 else 1
        # Cylindrical fuel tank
        rect(img, 3, 5 + bob, 36, 18 + bob, C[6])
        rect(img, 5, 4 + bob, 34, 5 + bob, C[5])
        rect(img, 3, 15 + bob, 36, 18 + bob, C[4])
        rect(img, 3, 10 + bob, 36, 12 + bob, C[13])  # amber fuel stripe
        # Tank cap hatches
        rect(img, 10, 3 + bob, 14, 4 + bob, C[3])
        rect(img, 24, 3 + bob, 28, 4 + bob, C[3])
        # Chassis & Cab
        rect(img, 4, 19 + bob, 52, 22 + bob, C[1])
        rect(img, 38, 7 + bob, 52, 20 + bob, C[24])
        rect(img, 38, 17 + bob, 53, 20 + bob, C[25])
        rect(img, 44, 9 + bob, 51, 14 + bob, C[22])
        rect(img, 51, 15 + bob, 53, 17 + bob, C[31])
        draw_wheel(img, 10, 23, 4, f)
        draw_wheel(img, 23, 23, 4, f)
        draw_wheel(img, 45, 23, 4, f)
        save_img(img, f"sprites/vehicles/vehicle_tanker_{f}.png")


def draw_character_base(img: Image.Image, shirt: tuple, hat: tuple, pants: tuple, arm_pose: str, leg_pose: int) -> None:
    # 16x24 sprite
    # Hat & head
    rect(img, 5, 2, 10, 4, hat)
    rect(img, 5, 4, 11, 4, hat)       # brim
    rect(img, 5, 5, 10, 9, C[26])     # face
    px(img, 7, 7, C[0])
    px(img, 9, 7, C[0])
    # Torso
    rect(img, 4, 10, 11, 16, shirt)
    rect(img, 4, 15, 11, 16, C[0])    # belt
    # Arms
    if arm_pose == "idle":
        rect(img, 3, 10, 3, 15, shirt)
        rect(img, 12, 10, 12, 15, shirt)
        px(img, 3, 16, C[26])
        px(img, 12, 16, C[26])
    elif arm_pose == "pump_0":
        rect(img, 11, 11, 14, 12, shirt)
        px(img, 15, 12, C[1])         # nozzle
        rect(img, 3, 10, 3, 15, shirt)
    elif arm_pose == "pump_1":
        rect(img, 11, 10, 14, 11, shirt)
        px(img, 15, 10, C[1])
        px(img, 15, 11, C[13])        # fuel drop
        rect(img, 3, 11, 3, 15, shirt)
    elif arm_pose == "celebrate_0":
        rect(img, 2, 6, 3, 11, shirt)
        rect(img, 12, 6, 13, 11, shirt)
        px(img, 2, 5, C[26])
        px(img, 13, 5, C[26])
    elif arm_pose == "celebrate_1":
        rect(img, 2, 4, 3, 10, shirt)
        rect(img, 12, 4, 13, 10, shirt)
        px(img, 2, 3, C[12])          # star sparkle
        px(img, 13, 3, C[12])
    # Legs
    if leg_pose == 0:
        rect(img, 5, 17, 7, 21, pants)
        rect(img, 8, 17, 10, 21, pants)
        rect(img, 5, 22, 7, 23, C[0])
        rect(img, 8, 22, 10, 23, C[0])
    elif leg_pose == 1:
        rect(img, 4, 17, 6, 21, pants)
        rect(img, 9, 17, 11, 20, pants)
        rect(img, 3, 22, 6, 23, C[0])
        rect(img, 9, 21, 11, 22, C[0])
    else:
        rect(img, 5, 17, 7, 20, pants)
        rect(img, 9, 17, 11, 21, pants)
        rect(img, 5, 21, 7, 22, C[0])
        rect(img, 9, 22, 12, 23, C[0])


def generate_characters() -> None:
    # Attendant (blue uniform, red cap)
    att_states = [
        ("idle", 0, "idle", 0),
        ("walk", 0, "idle", 1),
        ("walk", 1, "idle", 2),
        ("pump", 0, "pump_0", 0),
        ("pump", 1, "pump_1", 0),
        ("celebrate", 0, "celebrate_0", 0),
        ("celebrate", 1, "celebrate_1", 0),
    ]
    for st, f, ap, lp in att_states:
        img = new_img(16, 24)
        draw_character_base(img, C[23], C[15], C[25], ap, lp)
        save_img(img, f"sprites/characters/char_attendant_{st}_{f}.png")

    # Cashier (green vest, gold visor)
    for st, f, ap, lp in [("idle", 0, "idle", 0), ("celebrate", 0, "celebrate_0", 0)]:
        img = new_img(16, 24)
        draw_character_base(img, C[19], C[12], C[1], ap, lp)
        save_img(img, f"sprites/characters/char_cashier_{st}_{f}.png")

    # Manager (dark suit, gold tie/hat)
    for st, f, ap, lp in [("idle", 0, "idle", 0), ("walk", 0, "idle", 1), ("walk", 1, "idle", 2)]:
        img = new_img(16, 24)
        draw_character_base(img, C[1], C[12], C[2], ap, lp)
        rect(img, 7, 10, 8, 14, C[12])  # gold tie
        save_img(img, f"sprites/characters/char_manager_{st}_{f}.png")


def generate_buildings_and_env() -> None:
    # 16x16 Tiles
    road = new_img(16, 16)
    rect(road, 0, 0, 15, 15, C[2])
    rect(road, 0, 0, 15, 1, C[4])
    rect(road, 2, 7, 10, 8, C[6])
    save_img(road, "sprites/buildings/bld_tile_road_0.png")

    grass = new_img(16, 16)
    rect(grass, 0, 0, 15, 15, C[19])
    for gx, gy in [(2, 3), (7, 9), (12, 4), (4, 13), (11, 12)]:
        px(grass, gx, gy, C[18])
        px(grass, gx, gy + 1, C[20])
    save_img(grass, "sprites/buildings/bld_tile_grass_0.png")

    paddy = new_img(16, 16)
    rect(paddy, 0, 0, 15, 15, C[18])
    for ry in range(2, 16, 4):
        rect(paddy, 0, ry, 15, ry, C[19])
    save_img(paddy, "sprites/buildings/bld_tile_paddy_0.png")

    # Fuel Pump (18x28)
    for f in range(2):
        img = new_img(18, 28)
        rect(img, 2, 24, 15, 27, C[3])    # concrete base
        rect(img, 3, 4, 14, 24, C[15])    # red pump body
        rect(img, 3, 20, 14, 24, C[16])   # shade
        rect(img, 4, 3, 13, 5, C[6])      # top cap
        rect(img, 5, 7, 12, 12, C[0])     # meter frame
        rect(img, 6, 8, 11, 11, C[30] if f == 1 else C[6])  # digital screen
        rect(img, 5, 14, 12, 17, C[12])   # yellow emblem
        # Hose
        rect(img, 14, 10, 16, 18, C[0])
        if f == 1:
            px(img, 16, 12, C[13])        # active nozzle indicator
        save_img(img, f"sprites/buildings/bld_pump_{f}.png")

    # Night pump lamp glow (24x24)
    glow = new_img(24, 24)
    for y in range(24):
        for x in range(24):
            d = ((x - 11.5) ** 2 + (y - 11.5) ** 2) ** 0.5
            if d < 11.0:
                alpha = int(max(0.0, 1.0 - d / 11.0) * 140)
                px(glow, x, y, (255, 235, 133, alpha))
    save_img(glow, "sprites/buildings/bld_pump_lamp_0.png")

    # Cutaway Fuel Tank (44x26)
    tank = new_img(44, 26)
    rect(tank, 1, 3, 42, 24, C[1])        # dark steel shell
    rect(tank, 3, 5, 40, 22, C[2])        # interior cavity
    rect(tank, 5, 7, 38, 20, (20, 16, 19, 160))  # cutaway window
    rect(tank, 8, 0, 14, 3, C[4])         # intake valve
    rect(tank, 30, 0, 34, 3, C[4])        # vent pipe
    # Steel rivets
    for rx in (3, 14, 29, 40):
        px(tank, rx, 4, C[4])
        px(tank, rx, 23, C[4])
    save_img(tank, "sprites/buildings/bld_tank_frame_0.png")

    # Canopy 3 visual tiers (164x36)
    for tier in range(3):
        img = new_img(164, 36)
        if tier == 0:
            # Simple wooden village shelter (small)
            rect(img, 10, 14, 152, 20, C[9])
            rect(img, 10, 19, 152, 21, C[10])
            for px_x in (20, 82, 144):
                rect(img, px_x, 21, px_x + 3, 35, C[10])
        elif tier == 1:
            # Corrugated metal canopy with red stripe
            rect(img, 4, 10, 159, 18, C[4])
            rect(img, 4, 15, 159, 18, C[15])
            rect(img, 4, 19, 159, 20, C[1])
            for px_x in (14, 62, 108, 150):
                rect(img, px_x, 20, px_x + 4, 35, C[3])
        else:
            # Upgraded bright branded canopy with ceiling lights
            rect(img, 0, 6, 163, 18, C[6])
            rect(img, 0, 8, 163, 11, C[15])
            rect(img, 0, 12, 163, 14, C[12])
            rect(img, 0, 17, 163, 19, C[24])
            for lx in range(18, 152, 26):
                rect(img, lx, 19, lx + 7, 20, C[31])
            for px_x in (12, 58, 104, 148):
                rect(img, px_x, 20, px_x + 4, 35, C[4])
                rect(img, px_x + 1, 20, px_x + 2, 35, C[6])
        save_img(img, f"sprites/buildings/bld_canopy_{tier}.png")

    # Convenience Store (52x38) — 2 tiers
    for tier in range(2):
        img = new_img(52, 38)
        wall = C[7] if tier == 0 else C[6]
        roof = C[14] if tier == 0 else C[24]
        rect(img, 2, 10, 49, 37, wall)
        rect(img, 0, 4, 51, 10, roof)
        rect(img, 0, 10, 51, 12, C[12] if tier == 1 else C[10])
        # Door & shop window
        rect(img, 6, 18, 17, 37, C[10])
        rect(img, 8, 20, 15, 29, C[22])
        rect(img, 22, 16, 45, 29, C[1])
        rect(img, 23, 17, 44, 28, C[22])
        # Colorful shelves inside
        rect(img, 25, 21, 42, 22, C[15])
        rect(img, 25, 24, 42, 25, C[19])
        # Awning stripes
        for ax in range(4, 48, 6):
            rect(img, ax, 12, ax + 2, 15, C[15])
            rect(img, ax + 3, 12, ax + 5, 15, C[6])
        save_img(img, f"sprites/buildings/bld_store_{tier}.png")

    # Roadside Signage & Lights (20x44) — 3 tiers
    for tier in range(3):
        img = new_img(20, 44)
        rect(img, 8, 18, 11, 43, C[3] if tier > 0 else C[10])  # pole
        if tier == 0:
            rect(img, 2, 8, 17, 18, C[9])
            rect(img, 3, 9, 16, 17, C[6])
            rect(img, 5, 12, 14, 14, C[15])
        elif tier == 1:
            rect(img, 1, 4, 18, 20, C[15])
            rect(img, 2, 5, 17, 19, C[12])
            rect(img, 4, 8, 15, 10, C[0])
            rect(img, 4, 13, 15, 15, C[15])
        else:
            rect(img, 0, 2, 19, 22, C[24])
            rect(img, 1, 3, 18, 21, C[31])
            rect(img, 3, 6, 16, 9, C[15])
            rect(img, 3, 12, 16, 15, C[30])
            rect(img, 3, 17, 16, 19, C[12])
        save_img(img, f"sprites/buildings/bld_sign_{tier}.png")

    # Coconut Palm Tree (24x38)
    tree = new_img(24, 38)
    for ty in range(12, 38):
        tx = 11 + int((ty - 12) * 0.12)
        rect(tree, tx, ty, tx + 2, ty, C[9] if ty % 3 != 0 else C[10])
    # Fronds
    fronds = [
        (3, 10, 11, 12), (12, 10, 21, 12), (5, 6, 12, 10),
        (11, 6, 19, 10), (7, 12, 12, 15), (12, 12, 18, 15)
    ]
    for x0, y0, x1, y1 in fronds:
        rect(tree, x0, y0, x1, y1, C[19])
        rect(tree, x0 + 1, y0, x1 - 1, y0 + 1, C[18])
    # Coconuts
    rect(tree, 10, 12, 11, 13, C[10])
    rect(tree, 12, 12, 13, 13, C[11])
    save_img(tree, "sprites/buildings/bld_tree_coconut_0.png")

    # Distant Mountain strip (160x44)
    mtn = new_img(160, 44)
    peaks = [(25, 10, 50), (75, 4, 64), (130, 12, 55)]
    for cx, top_y, half_w in peaks:
        for y in range(top_y, 44):
            span = int((y - top_y) * half_w / max(1, (44 - top_y)))
            for x in range(max(0, cx - span), min(160, cx + span + 1)):
                col = C[28] if x < cx else C[29]
                px(mtn, x, y, col)
    save_img(mtn, "sprites/buildings/bld_mountain_0.png")

    # Rice paddy strip (160x22)
    ps = new_img(160, 22)
    rect(ps, 0, 0, 159, 21, C[19])
    for y in range(2, 22, 4):
        rect(ps, 0, y, 159, y + 1, C[18])
    for bx in range(0, 160, 32):
        rect(ps, bx, 0, bx + 2, 21, C[8])  # paddy bunds
    save_img(ps, "sprites/buildings/bld_paddy_strip_0.png")


def generate_ui_and_fx() -> None:
    # 9-slice Panel (24x24, 2px border, hard shadow)
    panel = new_img(24, 24)
    rect(panel, 2, 2, 23, 23, C[0])        # hard drop shadow
    rect(panel, 0, 0, 21, 21, C[0])        # 2px outer outline
    rect(panel, 2, 2, 19, 19, C[7])        # inner trim
    rect(panel, 3, 3, 18, 18, C[6])        # warm cream interior
    save_img(panel, "sprites/ui/ui_panel_9slice_0.png")

    # 9-slice Dark Panel for HUD (24x24)
    hud_p = new_img(24, 24)
    rect(hud_p, 1, 1, 23, 23, C[0])
    rect(hud_p, 0, 0, 22, 22, C[0])
    rect(hud_p, 2, 2, 20, 20, C[25])
    rect(hud_p, 2, 2, 20, 3, C[24])
    save_img(hud_p, "sprites/ui/ui_panel_dark_0.png")

    # Buttons (24x20, 9-slice)
    btn_specs = [
        ("ui_btn_normal_0", C[19], C[18], C[20], False),
        ("ui_btn_pressed_0", C[20], C[20], C[21], True),
        ("ui_btn_disabled_0", C[3], C[4], C[2], False),
        ("ui_btn_gold_0", C[12], C[31], C[13], False),
        ("ui_btn_red_0", C[15], C[17], C[16], False),
    ]
    for name, mid, top, bot, pressed in btn_specs:
        b = new_img(24, 20)
        oy = 2 if pressed else 0
        if not pressed:
            rect(b, 2, 2, 23, 19, C[0])   # hard shadow
        rect(b, 0, oy, 21, 17 + (0 if not pressed else 2), C[0])
        rect(b, 2, 2 + oy, 19, 15 + (0 if not pressed else 2), mid)
        rect(b, 2, 2 + oy, 19, 3 + oy, top)
        rect(b, 2, 14 + oy, 19, 15 + oy, bot)
        save_img(b, f"sprites/ui/{name}.png")

    # 16x16 UI Icons
    def make_icon(filename: str, draw_fn) -> None:
        ic = new_img(16, 16)
        draw_fn(ic)
        save_img(ic, f"sprites/ui/{filename}.png")

    make_icon("ui_icon_coin_0", lambda i: (
        rect(i, 3, 2, 12, 13, C[0]), rect(i, 4, 3, 11, 12, C[12]),
        rect(i, 6, 5, 9, 10, C[13]), px(i, 6, 4, C[31])
    ))
    make_icon("ui_icon_fuel_0", lambda i: (
        rect(i, 4, 4, 11, 14, C[0]), rect(i, 5, 5, 10, 13, C[13]),
        rect(i, 6, 2, 9, 5, C[13]), rect(i, 6, 6, 7, 10, C[12])
    ))
    make_icon("ui_icon_badge_0", lambda i: (
        rect(i, 3, 2, 12, 11, C[0]), rect(i, 4, 3, 11, 10, C[12]),
        rect(i, 5, 11, 10, 14, C[15]), rect(i, 6, 5, 9, 8, C[31])
    ))
    make_icon("ui_icon_pump_0", lambda i: (
        rect(i, 3, 2, 11, 14, C[0]), rect(i, 4, 3, 10, 13, C[15]),
        rect(i, 5, 4, 9, 7, C[22]), rect(i, 11, 5, 13, 12, C[1])
    ))
    make_icon("ui_icon_speed_0", lambda i: (
        rect(i, 2, 7, 13, 9, C[12]), rect(i, 7, 2, 10, 7, C[12]),
        rect(i, 5, 9, 8, 14, C[13])
    ))
    make_icon("ui_icon_tank_0", lambda i: (
        rect(i, 2, 4, 13, 12, C[0]), rect(i, 3, 5, 12, 11, C[4]),
        rect(i, 4, 8, 11, 10, C[13])
    ))
    make_icon("ui_icon_tanker_0", lambda i: (
        rect(i, 1, 5, 10, 11, C[6]), rect(i, 10, 6, 14, 11, C[24]),
        rect(i, 2, 11, 4, 13, C[0]), rect(i, 11, 11, 13, 13, C[0])
    ))
    make_icon("ui_icon_sign_0", lambda i: (
        rect(i, 7, 9, 8, 14, C[3]), rect(i, 2, 2, 13, 9, C[15]),
        rect(i, 3, 3, 12, 8, C[31]), rect(i, 5, 5, 10, 6, C[15])
    ))
    make_icon("ui_icon_canopy_0", lambda i: (
        rect(i, 1, 3, 14, 7, C[15]), rect(i, 1, 6, 14, 7, C[12]),
        rect(i, 3, 8, 4, 14, C[4]), rect(i, 11, 8, 12, 14, C[4])
    ))
    make_icon("ui_icon_worker_0", lambda i: (
        rect(i, 5, 2, 10, 4, C[15]), rect(i, 5, 5, 10, 8, C[26]),
        rect(i, 4, 9, 11, 14, C[23])
    ))
    make_icon("ui_icon_cashier_0", lambda i: (
        rect(i, 5, 2, 10, 4, C[12]), rect(i, 5, 5, 10, 8, C[26]),
        rect(i, 4, 9, 11, 14, C[19])
    ))
    make_icon("ui_icon_manager_0", lambda i: (
        rect(i, 4, 2, 11, 4, C[12]), rect(i, 5, 5, 10, 8, C[26]),
        rect(i, 3, 9, 12, 14, C[1]), rect(i, 7, 9, 8, 13, C[12])
    ))
    make_icon("ui_icon_store_0", lambda i: (
        rect(i, 2, 3, 13, 6, C[14]), rect(i, 3, 7, 12, 14, C[6]),
        rect(i, 5, 9, 10, 12, C[22])
    ))
    make_icon("ui_icon_settings_0", lambda i: (
        rect(i, 4, 4, 11, 11, C[4]), rect(i, 6, 2, 9, 13, C[4]),
        rect(i, 2, 6, 13, 9, C[4]), rect(i, 6, 6, 9, 9, C[25])
    ))
    make_icon("ui_icon_mission_0", lambda i: (
        rect(i, 3, 2, 12, 14, C[0]), rect(i, 4, 3, 11, 13, C[6]),
        rect(i, 5, 5, 10, 6, C[19]), rect(i, 5, 8, 10, 9, C[15]), rect(i, 5, 11, 9, 12, C[24])
    ))
    make_icon("ui_icon_hand_0", lambda i: (
        rect(i, 4, 4, 11, 12, C[12]), rect(i, 6, 2, 9, 6, C[12]),
        rect(i, 5, 7, 10, 11, C[13])
    ))
    make_icon("ui_icon_event_oil_0", lambda i: (
        rect(i, 3, 2, 12, 14, C[0]), rect(i, 4, 3, 11, 13, C[15]),
        rect(i, 5, 6, 10, 9, C[12])
    ))
    make_icon("ui_icon_event_rain_0", lambda i: (
        rect(i, 3, 3, 12, 8, C[4]), rect(i, 5, 9, 6, 13, C[23]),
        rect(i, 9, 10, 10, 14, C[23])
    ))
    make_icon("ui_icon_event_vip_0", lambda i: (
        rect(i, 2, 6, 13, 12, C[12]), rect(i, 2, 3, 4, 7, C[12]),
        rect(i, 7, 2, 8, 7, C[31]), rect(i, 11, 3, 13, 7, C[12])
    ))
    make_icon("ui_icon_event_inspector_0", lambda i: (
        rect(i, 3, 2, 12, 14, C[24]), rect(i, 5, 4, 10, 10, C[31]),
        rect(i, 7, 5, 8, 8, C[15]), px(i, 7, 10, C[15])
    ))
    make_icon("ui_icon_event_empty_0", lambda i: (
        rect(i, 3, 2, 12, 14, C[15]), rect(i, 7, 4, 8, 9, C[31]),
        rect(i, 7, 11, 8, 12, C[31])
    ))

    # FX Sprites
    for f in range(2):
        coin = new_img(8, 8)
        if f == 0:
            rect(coin, 1, 1, 6, 6, C[0])
            rect(coin, 2, 2, 5, 5, C[12])
            px(coin, 3, 2, C[31])
        else:
            rect(coin, 2, 1, 5, 6, C[0])
            rect(coin, 3, 2, 4, 5, C[31])
        save_img(coin, f"sprites/fx/fx_coin_{f}.png")

    drop = new_img(6, 6)
    rect(drop, 2, 1, 3, 4, C[13])
    rect(drop, 1, 3, 4, 4, C[13])
    px(drop, 2, 2, C[12])
    save_img(drop, "sprites/fx/fx_drop_0.png")

    angry = new_img(10, 10)
    rect(angry, 1, 1, 8, 8, C[0])
    rect(angry, 2, 2, 7, 7, C[15])
    rect(angry, 4, 3, 5, 5, C[6])
    px(angry, 4, 7, C[6])
    save_img(angry, "sprites/fx/fx_angry_0.png")

    star = new_img(10, 10)
    rect(star, 4, 1, 5, 8, C[12])
    rect(star, 1, 4, 8, 5, C[12])
    rect(star, 3, 3, 6, 6, C[31])
    save_img(star, "sprites/fx/fx_vip_star_0.png")

    bag = new_img(12, 12)
    rect(bag, 2, 4, 9, 10, C[0])
    rect(bag, 3, 5, 8, 9, C[12])
    rect(bag, 4, 2, 7, 4, C[13])
    rect(bag, 5, 6, 6, 8, C[19])
    save_img(bag, "sprites/fx/fx_cash_bag_0.png")

    rain = new_img(2, 6)
    rect(rain, 0, 0, 1, 5, (150, 212, 224, 180))
    save_img(rain, "sprites/fx/fx_rain_0.png")


def main() -> None:
    generate_palette()
    generate_vehicles()
    generate_characters()
    generate_buildings_and_env()
    generate_ui_and_fx()
    print("[OK] Generated Stage 1 palette (32 colors) and all placeholder pixel sprites.")


if __name__ == "__main__":
    main()
