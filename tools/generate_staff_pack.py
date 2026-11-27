#!/usr/bin/env python3
"""
Generates pixel-art sprites for Update Pack 1 ("Đời Sống Nhân Viên & Quản Lý"):
- 5 Named Vietnamese Chibi Staff (16x32, 4 idle + 4 walk frames each) + 28x28 portraits:
    1. staff_bac_ba   (Bác Ba Bơm Xăng: blue cap, orange vest, mustache)
    2. staff_chi_lan  (Chị Lan Thu Ngân: hair bun + red hairpin, pink-cream apron)
    3. staff_anh_tung (Anh Tùng Thợ Gara: red headband, blue overalls, silver wrench)
    4. staff_be_na    (Bé Na Rửa Xe: teal bucket hat, yellow apron/boots, spray nozzle)
    5. staff_chu_tu   (Chú Tư Bảo Vệ: security peaked cap, sky-blue shirt, gold badge)
- Iced Tea Bubble FX (fx_tea_bubble_01.png), Golden Fever Aura (fx_fever_aura_01.png)
- Speech Bubble 9-slice (ui_speech_bubble_01.png), Iced Tea Icon (ui_icon_tea_0.png),
  and Staff Roster Icon (ui_icon_staff_roster_0.png).
"""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
CHAR_DIR = ROOT / "assets/sprites/characters"
FX_DIR = ROOT / "assets/sprites/fx"
UI_DIR = ROOT / "assets/sprites/ui"

for d_p in (CHAR_DIR, FX_DIR, UI_DIR):
    d_p.mkdir(parents=True, exist_ok=True)

OUT = (34, 26, 30, 255)
SKIN = (248, 206, 174, 255)
SKIN_S = (224, 168, 134, 255)
BLUSH = (242, 138, 140, 255)
WHITE = (252, 248, 238, 255)
CLEAR = (0, 0, 0, 0)
SHADOW = (28, 28, 42, 92)
GOLD = (250, 208, 62, 255)
GOLD_D = (196, 140, 28, 255)
SILVER = (198, 210, 224, 255)
TEA_AMBER = (212, 134, 48, 255)
TEA_HI = (244, 184, 86, 255)
ICE = (212, 246, 255, 255)
CYAN = (76, 206, 216, 255)


def rect(im, x0, y0, x1, y1, col):
    ImageDraw.Draw(im).rectangle([x0, y0, x1, y1], fill=col)


def box(im, x0, y0, x1, y1, fill, outline=OUT):
    ImageDraw.Draw(im).rectangle([x0, y0, x1, y1], fill=fill, outline=outline)


def px(im, x, y, col):
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), col)


STAFF_SPECS = {
    "bac_ba": {
        "hat_type": "cap",
        "hat_col": (34, 92, 196, 255),
        "hat_hi": (84, 148, 238, 255),
        "hair": (92, 86, 94, 255),
        "shirt": (238, 122, 34, 255),
        "shirt_d": (182, 76, 22, 255),
        "pants": (48, 62, 94, 255),
        "shoes": (54, 42, 36, 255),
        "mustache": True,
        "tool": "nozzle",
        "bg_card": (252, 228, 188, 255),
    },
    "chi_lan": {
        "hat_type": "bun",
        "hat_col": (222, 62, 68, 255),
        "hat_hi": (252, 138, 136, 255),
        "hair": (54, 34, 32, 255),
        "shirt": (244, 132, 152, 255),
        "shirt_d": (198, 86, 112, 255),
        "pants": (86, 62, 74, 255),
        "shoes": (162, 62, 74, 255),
        "mustache": False,
        "tool": "apron",
        "bg_card": (254, 224, 230, 255),
    },
    "anh_tung": {
        "hat_type": "headband",
        "hat_col": (218, 52, 46, 255),
        "hat_hi": (248, 108, 92, 255),
        "hair": (42, 34, 38, 255),
        "shirt": (46, 112, 196, 255),
        "shirt_d": (28, 72, 138, 255),
        "pants": (36, 54, 88, 255),
        "shoes": (48, 42, 40, 255),
        "mustache": False,
        "tool": "wrench",
        "bg_card": (214, 232, 252, 255),
    },
    "be_na": {
        "hat_type": "bucket",
        "hat_col": (46, 184, 176, 255),
        "hat_hi": (122, 234, 224, 255),
        "hair": (98, 56, 38, 255),
        "shirt": (248, 206, 56, 255),
        "shirt_d": (202, 148, 28, 255),
        "pants": (58, 132, 176, 255),
        "shoes": (246, 196, 48, 255),
        "mustache": False,
        "tool": "spray",
        "bg_card": (210, 246, 242, 255),
    },
    "chu_tu": {
        "hat_type": "peaked",
        "hat_col": (44, 62, 98, 255),
        "hat_hi": (250, 208, 62, 255),
        "hair": (74, 72, 78, 255),
        "shirt": (132, 188, 232, 255),
        "shirt_d": (86, 136, 186, 255),
        "pants": (38, 46, 68, 255),
        "shoes": (36, 34, 40, 255),
        "mustache": True,
        "tool": "badge",
        "bg_card": (220, 236, 248, 255),
    },
}


def draw_chibi_staff(spec: dict, frame: int, walking: bool) -> Image.Image:
    im = Image.new("RGBA", (16, 32), CLEAR)
    d = ImageDraw.Draw(im)
    bob = (1 if frame % 2 == 1 else 0) if walking else (1 if frame == 2 else 0)
    leg_l = -1 if (walking and frame == 1) else (1 if (walking and frame == 3) else 0)
    leg_r = -leg_l

    # Ground shadow
    d.ellipse([3, 28, 12, 31], fill=SHADOW)

    # Legs & Shoes
    box(im, 4, 23 + leg_l, 7, 29 + min(0, leg_l), spec["pants"], OUT)
    box(im, 8, 23 + leg_r, 11, 29 + min(0, leg_r), spec["pants"], OUT)
    rect(im, 4, 27 + min(0, leg_l), 7, 29 + min(0, leg_l), spec["shoes"])
    rect(im, 8, 27 + min(0, leg_r), 11, 29 + min(0, leg_r), spec["shoes"])

    # Torso & Uniform
    ty = 15 + bob
    box(im, 3, ty, 12, ty + 8, spec["shirt"], OUT)
    rect(im, 4, ty + 1, 11, ty + 2, WHITE if spec["tool"] == "apron" else spec["shirt"])
    rect(im, 4, ty + 6, 11, ty + 7, spec["shirt_d"])

    # Role signature clothing/tool detail
    if spec["tool"] == "apron":
        box(im, 5, ty + 2, 10, ty + 7, WHITE, spec["shirt_d"])
    elif spec["tool"] == "badge":
        rect(im, 9, ty + 2, 10, ty + 3, GOLD)
        rect(im, 4, ty + 5, 11, ty + 6, OUT)
        rect(im, 7, ty + 5, 8, ty + 6, GOLD)
    elif spec["tool"] == "wrench":
        # Silver wrench held on right side
        box(im, 12, ty + 1, 15, ty + 4, SILVER, OUT)
        rect(im, 13, ty + 4, 14, ty + 8, SILVER)
    elif spec["tool"] == "spray":
        box(im, 12, ty + 2, 15, ty + 5, CYAN, OUT)
        px(im, 15, ty + 2, WHITE)
    elif spec["tool"] == "nozzle":
        rect(im, 5, ty + 1, 10, ty + 2, GOLD)
        box(im, 12, ty + 3, 14, ty + 7, (224, 62, 52, 255), OUT)

    # Arms
    arm_dy = 1 if (walking and frame % 2 == 1) else 0
    box(im, 2, ty + 1 + arm_dy, 4, ty + 6 + arm_dy, SKIN, OUT)
    box(im, 11, ty + 1 - arm_dy, 13, ty + 6 - arm_dy, SKIN, OUT)

    # Big cute Chibi Head (y = 4..15)
    hy = 4 + bob
    box(im, 2, hy, 13, hy + 11, SKIN, OUT)
    rect(im, 3, hy + 9, 12, hy + 10, SKIN_S)
    # Eyes & rosy cheeks
    rect(im, 5, hy + 5, 5, hy + 7, OUT)
    rect(im, 10, hy + 5, 10, hy + 7, OUT)
    px(im, 4, hy + 7, BLUSH)
    px(im, 11, hy + 7, BLUSH)
    if spec["mustache"]:
        rect(im, 6, hy + 8, 9, hy + 8, spec["hair"])
    else:
        rect(im, 7, hy + 8, 8, hy + 8, (186, 98, 92, 255))

    # Hair & Signature Hat
    ht = spec["hat_type"]
    if ht == "cap":
        box(im, 2, hy - 1, 13, hy + 3, spec["hat_col"], OUT)
        rect(im, 3, hy, 11, hy + 1, spec["hat_hi"])
        box(im, 8, hy + 2, 15, hy + 3, spec["hat_col"], OUT)
    elif ht == "bun":
        box(im, 2, hy - 1, 13, hy + 4, spec["hair"], OUT)
        box(im, 5, hy - 3, 10, hy, spec["hair"], OUT)
        rect(im, 9, hy - 2, 11, hy, spec["hat_col"])  # Red hairpin!
        px(im, 10, hy - 2, spec["hat_hi"])
    elif ht == "headband":
        box(im, 2, hy - 2, 13, hy + 3, spec["hair"], OUT)
        rect(im, 2, hy + 1, 13, hy + 2, spec["hat_col"])
        rect(im, 4, hy + 1, 10, hy + 1, spec["hat_hi"])
    elif ht == "bucket":
        box(im, 1, hy + 1, 14, hy + 3, spec["hat_col"], OUT)
        box(im, 3, hy - 2, 12, hy + 2, spec["hat_col"], OUT)
        rect(im, 4, hy - 1, 11, hy, spec["hat_hi"])
        rect(im, 2, hy + 4, 3, hy + 8, spec["hair"])
        rect(im, 12, hy + 4, 13, hy + 8, spec["hair"])
    elif ht == "peaked":
        box(im, 2, hy - 2, 13, hy + 3, spec["hat_col"], OUT)
        rect(im, 6, hy, 9, hy + 1, spec["hat_hi"])  # Gold cap crest
        rect(im, 2, hy + 2, 13, hy + 3, OUT)

    return im


def draw_portrait(name_id: str, spec: dict) -> Image.Image:
    """Crisp 28x28 framed portrait for StaffPanel cards."""
    im = Image.new("RGBA", (28, 28), CLEAR)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([0, 0, 27, 27], radius=4, fill=spec["bg_card"], outline=OUT, width=1)
    d.rectangle([2, 2, 25, 4], fill=WHITE)
    chibi = draw_chibi_staff(spec, 0, False).crop((0, 0, 16, 20)).resize((24, 30), Image.NEAREST)
    im.alpha_composite(chibi.crop((0, 0, 24, 24)), (2, 3))
    d.rounded_rectangle([0, 0, 27, 27], radius=4, outline=OUT, width=1)
    return im


def gen_fx_and_ui() -> None:
    # 1. Iced Tea Thirsty Bubble (20x22)
    tb = Image.new("RGBA", (20, 22), CLEAR)
    d = ImageDraw.Draw(tb)
    d.rounded_rectangle([1, 1, 18, 17], radius=5, fill=WHITE, outline=OUT, width=1)
    d.polygon([(7, 17), (10, 21), (13, 17)], fill=WHITE, outline=OUT)
    rect(tb, 8, 16, 12, 17, WHITE)
    # Cute glass of Vietnamese Iced Tea (Trà Đá) inside bubble!
    box(tb, 6, 6, 13, 15, TEA_AMBER, OUT)
    rect(tb, 7, 7, 12, 9, TEA_HI)
    rect(tb, 7, 7, 9, 9, ICE)   # Ice cube 1
    rect(tb, 10, 9, 12, 11, ICE) # Ice cube 2
    # Green drinking straw
    d.line([(10, 3), (12, 7)], fill=(58, 186, 92, 255), width=2)
    tb.save(FX_DIR / "fx_tea_bubble_01.png", "PNG")

    # 2. Golden Fever Aura (24x24)
    au = Image.new("RGBA", (24, 24), CLEAR)
    d = ImageDraw.Draw(au)
    d.ellipse([2, 2, 21, 21], fill=(255, 224, 86, 86), outline=(255, 214, 62, 185), width=2)
    d.ellipse([6, 6, 17, 17], fill=(255, 248, 186, 110))
    for sx, sy in [(4, 5), (19, 6), (5, 18), (18, 19)]:
        px(au, sx, sy, WHITE)
        px(au, sx + 1, sy, GOLD)
    au.save(FX_DIR / "fx_fever_aura_01.png", "PNG")

    # 3. 9-Slice Speech Bubble (24x20)
    sb = Image.new("RGBA", (24, 20), CLEAR)
    d = ImageDraw.Draw(sb)
    d.rounded_rectangle([0, 0, 23, 19], radius=5, fill=WHITE, outline=OUT, width=1)
    d.rectangle([3, 17, 20, 18], fill=(236, 224, 200, 255))
    sb.save(UI_DIR / "ui_speech_bubble_01.png", "PNG")

    # 4. UI Icon Iced Tea (16x16)
    ic_t = Image.new("RGBA", (16, 16), CLEAR)
    d = ImageDraw.Draw(ic_t)
    box(ic_t, 4, 4, 11, 14, TEA_AMBER, OUT)
    rect(ic_t, 5, 5, 10, 7, TEA_HI)
    rect(ic_t, 5, 5, 7, 7, ICE)
    rect(ic_t, 8, 7, 10, 9, ICE)
    d.line([(8, 1), (10, 5)], fill=(58, 186, 92, 255), width=2)
    ic_t.save(UI_DIR / "ui_icon_tea_0.png", "PNG")

    # 5. UI Icon Staff Roster (16x16)
    ic_s = Image.new("RGBA", (16, 16), CLEAR)
    d = ImageDraw.Draw(ic_s)
    d.rounded_rectangle([1, 1, 14, 14], radius=3, fill=(252, 228, 188, 255), outline=OUT, width=1)
    box(ic_s, 4, 3, 11, 9, SKIN, OUT)
    box(ic_s, 4, 2, 11, 4, (238, 122, 34, 255), OUT)
    px(ic_s, 6, 6, OUT); px(ic_s, 9, 6, OUT)
    box(ic_s, 3, 10, 12, 13, (46, 112, 196, 255), OUT)
    ic_s.save(UI_DIR / "ui_icon_staff_roster_0.png", "PNG")


def main() -> None:
    for sid, spec in STAFF_SPECS.items():
        for i in range(4):
            draw_chibi_staff(spec, i, False).save(CHAR_DIR / f"char_hero_{sid}_idle_0{i + 1}.png", "PNG")
            draw_chibi_staff(spec, i, True).save(CHAR_DIR / f"char_hero_{sid}_walk_0{i + 1}.png", "PNG")
        draw_portrait(sid, spec).save(UI_DIR / f"ui_portrait_{sid}_01.png", "PNG")
    gen_fx_and_ui()
    print("Generated all 5 Named Staff Chibi sprites, portraits, Iced Tea bubble, Fever aura, and Speech Bubble!")


if __name__ == "__main__":
    main()
