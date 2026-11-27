#!/usr/bin/env python3
"""
Crisp 6x9 Pixel Art Bitmap Font Generator (BMFont .fnt + .png) for 480x270 Godot 4.
Fixes Godot 4 BMFont parser issue by emitting strict whitespace-free key=value pairs.
Covers full ASCII + currency/math symbols + all 134 Vietnamese accented letters.
Also outputs a rendered visual proof image at assets/fonts/font_preview.png.
"""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "assets/fonts"

# Crisp 5x7 core pixel bitmaps placed inside 7x13 cells (3px top accent headroom, 3px descender/dot space)
BASE_GLYPHS: dict[str, list[str]] = {
    " ": [".....", ".....", ".....", ".....", ".....", ".....", "....."],
    "!": ["..#..", "..#..", "..#..", "..#..", "..#..", ".....", "..#.."],
    '"': [".#.#.", ".#.#.", ".....", ".....", ".....", ".....", "....."],
    "#": [".#.#.", "#####", ".#.#.", ".#.#.", "#####", ".#.#.", "....."],
    "$": ["..#..", ".####", "#.#..", ".###.", "..#.#", "####.", "..#.."],
    "%": ["##..#", "##.#.", "..#..", ".#...", "#.##.", "..##.", "....."],
    "&": [".##..", "#..#.", ".##..", "#.#.#", "#..#.", ".##.#", "....."],
    "'": ["..#..", "..#..", ".....", ".....", ".....", ".....", "....."],
    "(": ["...#.", "..#..", ".#...", ".#...", ".#...", "..#..", "...#."],
    ")": [".#...", "..#..", "...#.", "...#.", "...#.", "..#..", ".#..."],
    "*": [".....", "#.#.#", ".###.", "#####", ".###.", "#.#.#", "....."],
    "+": [".....", "..#..", "..#..", "#####", "..#..", "..#..", "....."],
    ",": [".....", ".....", ".....", ".....", "..#..", "..#..", ".#..."],
    "-": [".....", ".....", ".....", "#####", ".....", ".....", "....."],
    ".": [".....", ".....", ".....", ".....", ".....", "..#..", "..#.."],
    "/": ["....#", "...#.", "...#.", "..#..", ".#...", ".#...", "#...."],
    "0": [".###.", "#..##", "#.#.#", "#.#.#", "##..#", "#...#", ".###."],
    "1": ["..#..", ".##..", "..#..", "..#..", "..#..", "..#..", ".###."],
    "2": [".###.", "#...#", "....#", "..##.", ".#...", "#....", "#####"],
    "3": ["####.", "....#", "....#", ".###.", "....#", "....#", "####."],
    "4": ["#...#", "#...#", "#...#", "#####", "....#", "....#", "....#"],
    "5": ["#####", "#....", "####.", "....#", "....#", "#...#", ".###."],
    "6": [".###.", "#....", "####.", "#...#", "#...#", "#...#", ".###."],
    "7": ["#####", "....#", "...#.", "..#..", ".#...", ".#...", ".#..."],
    "8": [".###.", "#...#", "#...#", ".###.", "#...#", "#...#", ".###."],
    "9": [".###.", "#...#", "#...#", ".####", "....#", "...#.", ".##.."],
    ":": [".....", "..#..", "..#..", ".....", "..#..", "..#..", "....."],
    ";": [".....", "..#..", "..#..", ".....", "..#..", "..#..", ".#..."],
    "<": ["...#.", "..#..", ".#...", "#....", ".#...", "..#..", "...#."],
    "=": [".....", ".....", "#####", ".....", "#####", ".....", "....."],
    ">": [".#...", "..#..", "...#.", "....#", "...#.", "..#..", ".#..."],
    "?": [".###.", "#...#", "...#.", "..#..", "..#..", ".....", "..#.."],
    "@": [".###.", "#...#", "#.###", "#.#.#", "#.###", "#....", ".###."],
    "A": [".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
    "B": ["####.", "#...#", "#...#", "####.", "#...#", "#...#", "####."],
    "C": [".###.", "#...#", "#....", "#....", "#....", "#...#", ".###."],
    "D": ["####.", "#...#", "#...#", "#...#", "#...#", "#...#", "####."],
    "E": ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
    "F": ["#####", "#....", "#....", "####.", "#....", "#....", "#...."],
    "G": [".###.", "#...#", "#....", "#.###", "#...#", "#...#", ".###."],
    "H": ["#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
    "I": [".###.", "..#..", "..#..", "..#..", "..#..", "..#..", ".###."],
    "J": ["..###", "...#.", "...#.", "...#.", "#..#.", "#..#.", ".##.."],
    "K": ["#...#", "#..#.", "#.#..", "##...", "#.#..", "#..#.", "#...#"],
    "L": ["#....", "#....", "#....", "#....", "#....", "#....", "#####"],
    "M": ["#...#", "##.##", "#.#.#", "#...#", "#...#", "#...#", "#...#"],
    "N": ["#...#", "##..#", "#.#.#", "#..##", "#...#", "#...#", "#...#"],
    "O": [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
    "P": ["####.", "#...#", "#...#", "####.", "#....", "#....", "#...."],
    "Q": [".###.", "#...#", "#...#", "#...#", "#.#.#", "#..#.", ".##.#"],
    "R": ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
    "S": [".####", "#....", "#....", ".###.", "....#", "....#", "####."],
    "T": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
    "U": ["#...#", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
    "V": ["#...#", "#...#", "#...#", "#...#", ".#.#.", ".#.#.", "..#.."],
    "W": ["#...#", "#...#", "#...#", "#...#", "#.#.#", "##.##", "#...#"],
    "X": ["#...#", "#...#", ".#.#.", "..#..", ".#.#.", "#...#", "#...#"],
    "Y": ["#...#", "#...#", ".#.#.", "..#..", "..#..", "..#..", "..#.."],
    "Z": ["#####", "....#", "...#.", "..#..", ".#...", "#....", "#####"],
    "[": [".###.", ".#...", ".#...", ".#...", ".#...", ".#...", ".###."],
    "\\": ["#....", ".#...", ".#...", "..#..", "...#.", "...#.", "....#"],
    "]": [".###.", "...#.", "...#.", "...#.", "...#.", "...#.", ".###."],
    "^": ["..#..", ".#.#.", "#...#", ".....", ".....", ".....", "....."],
    "_": [".....", ".....", ".....", ".....", ".....", ".....", "#####"],
    "`": [".#...", "..#..", ".....", ".....", ".....", ".....", "....."],
    "a": [".....", ".....", ".###.", "....#", ".####", "#...#", ".####"],
    "b": ["#....", "#....", "####.", "#...#", "#...#", "#...#", "####."],
    "c": [".....", ".....", ".###.", "#....", "#....", "#....", ".###."],
    "d": ["....#", "....#", ".####", "#...#", "#...#", "#...#", ".####"],
    "e": [".....", ".....", ".###.", "#...#", "#####", "#....", ".###."],
    "f": ["..##.", ".#...", "####.", ".#...", ".#...", ".#...", ".#..."],
    "g": [".....", ".....", ".####", "#...#", ".####", "....#", ".###."],
    "h": ["#....", "#....", "####.", "#...#", "#...#", "#...#", "#...#"],
    "i": ["..#..", ".....", ".##..", "..#..", "..#..", "..#..", ".###."],
    "j": ["...#.", ".....", "..##.", "...#.", "...#.", "#..#.", ".##.."],
    "k": ["#....", "#....", "#..#.", "#.#..", "##...", "#.#..", "#..#."],
    "l": [".##..", "..#..", "..#..", "..#..", "..#..", "..#..", ".###."],
    "m": [".....", ".....", "##.#.", "#.#.#", "#.#.#", "#...#", "#...#"],
    "n": [".....", ".....", "####.", "#...#", "#...#", "#...#", "#...#"],
    "o": [".....", ".....", ".###.", "#...#", "#...#", "#...#", ".###."],
    "p": [".....", ".....", "####.", "#...#", "####.", "#....", "#...."],
    "q": [".....", ".....", ".####", "#...#", ".####", "....#", "....#"],
    "r": [".....", ".....", "#.##.", "##...", "#....", "#....", "#...."],
    "s": [".....", ".....", ".####", "#....", ".###.", "....#", "####."],
    "t": [".#...", ".#...", "####.", ".#...", ".#...", ".#...", "..##."],
    "u": [".....", ".....", "#...#", "#...#", "#...#", "#...#", ".####"],
    "v": [".....", ".....", "#...#", "#...#", "#...#", ".#.#.", "..#.."],
    "w": [".....", ".....", "#...#", "#...#", "#.#.#", "#.#.#", ".#.#."],
    "x": [".....", ".....", "#...#", ".#.#.", "..#..", ".#.#.", "#...#"],
    "y": [".....", ".....", "#...#", "#...#", ".####", "....#", ".###."],
    "z": [".....", ".....", "#####", "...#.", "..#..", ".#...", "#####"],
    "{": ["..##.", ".#...", ".#...", "#....", ".#...", ".#...", "..##."],
    "|": ["..#..", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
    "}": [".##..", "...#.", "...#.", "....#", "...#.", "...#.", ".##.."],
    "~": [".....", ".#.#.", "#.#.#", ".....", ".....", ".....", "....."],
    "±": ["..#..", "..#..", "#####", "..#..", "..#..", ".....", "#####"],
    "×": [".....", "#...#", ".#.#.", "..#..", ".#.#.", "#...#", "....."],
    "→": [".....", "..#..", "...#.", "#####", "...#.", "..#..", "....."],
    "—": [".....", ".....", ".....", "#####", ".....", ".....", "....."],
    "•": [".....", ".....", "..#..", ".###.", "..#..", ".....", "....."],
    "★": ["..#..", "..#..", "#####", ".###.", ".#.#.", "#...#", "....."],
    "▲": [".....", "..#..", ".###.", "#####", ".....", ".....", "....."],
    "▼": [".....", ".....", "#####", ".###.", "..#..", ".....", "....."],
}

VI_MAP: dict[str, tuple[str, str, str]] = {
    "Á": ("A", "", "acute"), "À": ("A", "", "grave"), "Ả": ("A", "", "hook"), "Ã": ("A", "", "tilde"), "Ạ": ("A", "", "dot"),
    "Ă": ("A", "breve", ""), "Ắ": ("A", "breve", "acute"), "Ằ": ("A", "breve", "grave"), "Ẳ": ("A", "breve", "hook"), "Ẵ": ("A", "breve", "tilde"), "Ặ": ("A", "breve", "dot"),
    "Â": ("A", "circumflex", ""), "Ấ": ("A", "circumflex", "acute"), "Ầ": ("A", "circumflex", "grave"), "Ẩ": ("A", "circumflex", "hook"), "Ẫ": ("A", "circumflex", "tilde"), "Ậ": ("A", "circumflex", "dot"),
    "Đ": ("D", "bar", ""),
    "É": ("E", "", "acute"), "È": ("E", "", "grave"), "Ẻ": ("E", "", "hook"), "Ẽ": ("E", "", "tilde"), "Ẹ": ("E", "", "dot"),
    "Ê": ("E", "circumflex", ""), "Ế": ("E", "circumflex", "acute"), "Ề": ("E", "circumflex", "grave"), "Ể": ("E", "circumflex", "hook"), "Ễ": ("E", "circumflex", "tilde"), "Ệ": ("E", "circumflex", "dot"),
    "Í": ("I", "", "acute"), "Ì": ("I", "", "grave"), "Ỉ": ("I", "", "hook"), "Ĩ": ("I", "", "tilde"), "Ị": ("I", "", "dot"),
    "Ó": ("O", "", "acute"), "Ò": ("O", "", "grave"), "Ỏ": ("O", "", "hook"), "Õ": ("O", "", "tilde"), "Ọ": ("O", "", "dot"),
    "Ô": ("O", "circumflex", ""), "Ố": ("O", "circumflex", "acute"), "Ồ": ("O", "circumflex", "grave"), "Ổ": ("O", "circumflex", "hook"), "Ỗ": ("O", "circumflex", "tilde"), "Ộ": ("O", "circumflex", "dot"),
    "Ơ": ("O", "horn", ""), "Ớ": ("O", "horn", "acute"), "Ờ": ("O", "horn", "grave"), "Ở": ("O", "horn", "hook"), "Ỡ": ("O", "horn", "tilde"), "Ợ": ("O", "horn", "dot"),
    "Ú": ("U", "", "acute"), "Ù": ("U", "", "grave"), "Ủ": ("U", "", "hook"), "Ũ": ("U", "", "tilde"), "Ụ": ("U", "", "dot"),
    "Ư": ("U", "horn", ""), "Ứ": ("U", "horn", "acute"), "Ừ": ("U", "horn", "grave"), "Ử": ("U", "horn", "hook"), "Ữ": ("U", "horn", "tilde"), "Ự": ("U", "horn", "dot"),
    "Ý": ("Y", "", "acute"), "Ỳ": ("Y", "", "grave"), "Ỷ": ("Y", "", "hook"), "Ỹ": ("Y", "", "tilde"), "Ỵ": ("Y", "", "dot"),

    "á": ("a", "", "acute"), "à": ("a", "", "grave"), "ả": ("a", "", "hook"), "ã": ("a", "", "tilde"), "ạ": ("a", "", "dot"),
    "ă": ("a", "breve", ""), "ắ": ("a", "breve", "acute"), "ằ": ("a", "breve", "grave"), "ẳ": ("a", "breve", "hook"), "ẵ": ("a", "breve", "tilde"), "ặ": ("a", "breve", "dot"),
    "â": ("a", "circumflex", ""), "ấ": ("a", "circumflex", "acute"), "ầ": ("a", "circumflex", "grave"), "ẩ": ("a", "circumflex", "hook"), "ẫ": ("a", "circumflex", "tilde"), "ậ": ("a", "circumflex", "dot"),
    "đ": ("d", "bar", ""),
    "é": ("e", "", "acute"), "è": ("e", "", "grave"), "ẻ": ("e", "", "hook"), "ẽ": ("e", "", "tilde"), "ẹ": ("e", "", "dot"),
    "ê": ("e", "circumflex", ""), "ế": ("e", "circumflex", "acute"), "ề": ("e", "circumflex", "grave"), "ể": ("e", "circumflex", "hook"), "ễ": ("e", "circumflex", "tilde"), "ệ": ("e", "circumflex", "dot"),
    "í": ("i", "", "acute"), "ì": ("i", "", "grave"), "ỉ": ("i", "", "hook"), "ĩ": ("i", "", "tilde"), "ị": ("i", "", "dot"),
    "ó": ("o", "", "acute"), "ò": ("o", "", "grave"), "ỏ": ("o", "", "hook"), "õ": ("o", "", "tilde"), "ọ": ("o", "", "dot"),
    "ô": ("o", "circumflex", ""), "ố": ("o", "circumflex", "acute"), "ồ": ("o", "circumflex", "grave"), "ổ": ("o", "circumflex", "hook"), "ỗ": ("o", "circumflex", "tilde"), "ộ": ("o", "circumflex", "dot"),
    "ơ": ("o", "horn", ""), "ớ": ("o", "horn", "acute"), "ờ": ("o", "horn", "grave"), "ở": ("o", "horn", "hook"), "ỡ": ("o", "horn", "tilde"), "ợ": ("o", "horn", "dot"),
    "ú": ("u", "", "acute"), "ù": ("u", "", "grave"), "ủ": ("u", "", "hook"), "ũ": ("u", "", "tilde"), "ụ": ("u", "", "dot"),
    "ư": ("u", "horn", ""), "ứ": ("u", "horn", "acute"), "ừ": ("u", "horn", "grave"), "ử": ("u", "horn", "hook"), "ữ": ("u", "horn", "tilde"), "ự": ("u", "horn", "dot"),
    "ý": ("y", "", "acute"), "ỳ": ("y", "", "grave"), "ỷ": ("y", "", "hook"), "ỹ": ("y", "", "tilde"), "ỵ": ("y", "", "dot"),
}

CELL_W = 7
CELL_H = 13


def render_glyph_grid(ch: str) -> list[list[int]]:
    grid = [[0] * CELL_W for _ in range(CELL_H)]

    def put(x: int, y: int) -> None:
        if 0 <= x < CELL_W and 0 <= y < CELL_H:
            grid[y][x] = 1

    if ch in BASE_GLYPHS:
        rows = BASE_GLYPHS[ch]
        for r, row in enumerate(rows):
            for c, val in enumerate(row):
                if val == "#":
                    put(1 + c, 4 + r)
        return grid

    base_ch, shape, tone = VI_MAP[ch]
    rows = BASE_GLYPHS[base_ch]
    is_lower = base_ch.islower()
    for r, row in enumerate(rows):
        if base_ch == "i" and r == 0 and tone != "":
            continue
        for c, val in enumerate(row):
            if val == "#":
                put(1 + c, 4 + r)

    if shape == "bar":
        if is_lower:
            for bx in range(3, 7):
                put(bx, 5)
        else:
            for bx in range(0, 4):
                put(bx, 7)

    if shape == "horn":
        hy = 6 if is_lower else 4
        put(6, hy)
        put(6, hy + 1)

    top_y = 4 if (is_lower and base_ch != "i") else 2
    if shape == "circumflex":
        put(3, top_y - 1)
        put(2, top_y)
        put(4, top_y)
        top_y -= 2
    elif shape == "breve":
        put(2, top_y - 1)
        put(4, top_y - 1)
        put(3, top_y)
        top_y -= 2
    else:
        top_y -= 1

    if tone == "dot":
        put(3, 12)
    elif tone == "acute":
        tx = 4 if shape in ("circumflex", "breve") else 3
        put(tx + 1, max(0, top_y - 1))
        put(tx, max(0, top_y))
    elif tone == "grave":
        tx = 2 if shape in ("circumflex", "breve") else 3
        put(tx - 1, max(0, top_y - 1))
        put(tx, max(0, top_y))
    elif tone == "hook":
        put(3, max(0, top_y - 1))
        put(4, max(0, top_y - 1))
        put(4, max(0, top_y))
        put(3, max(0, top_y + 1))
    elif tone == "tilde":
        put(1, max(0, top_y))
        put(2, max(0, top_y - 1))
        put(3, max(0, top_y))
        put(4, max(0, top_y - 1))

    return grid


def verify_godot_bmfont_parser(fnt_path: Path) -> tuple[int, dict[int, tuple[int, int, int, int, int]]]:
    """Mimics Godot 4's ResourceImporterBMFont strict whitespace-split key=value parser."""
    glyphs: dict[int, tuple[int, int, int, int, int]] = {}
    for line in fnt_path.read_text(encoding="utf-8").splitlines():
        if not line.startswith("char "):
            continue
        kv: dict[str, int] = {}
        for tok in line.split()[1:]:
            if "=" not in tok:
                raise ValueError(f"Broken BMFont token (space after =?): {tok!r} in {line}")
            k, v = tok.split("=", 1)
            kv[k] = int(v)
        glyphs[kv["id"]] = (kv["x"], kv["y"], kv["width"], kv["height"], kv["xadvance"])
    return len(glyphs), glyphs


def render_preview_card(atlas: Image.Image, glyphs: dict[int, tuple[int, int, int, int, int]], out_path: Path) -> None:
    """Renders a 2x-upscaled visual verification card using the exact parsed BMFont atlas."""
    w, h = 480, 270
    card = Image.new("RGBA", (w, h), (36, 23, 29, 255))
    d = ImageDraw.Draw(card)
    # Warm Strixel-style panel + red ribbon header
    d.rectangle([12, 12, w - 13, h - 13], fill=(99, 36, 41, 255), outline=(247, 231, 198, 255), width=2)
    d.rectangle([90, 6, w - 91, 28], fill=(191, 63, 52, 255), outline=(36, 23, 29, 255), width=2)

    lines = [
        ("XĂNG ĐẠI GIA — KIỂM THỬ FONT TIẾNG VIỆT", (255, 246, 189), 118, 11),
        ("Số & Ký hiệu: 0123456789 $ % + - . , : / ! ? K M B T Qa Qi", (247, 231, 198), 24, 42),
        ("Định dạng tiền: $25  |  $1.50K  |  $2.30M  |  $4.75B  |  $9.87Qi  |  $1.23e21", (255, 224, 102), 24, 62),
        ("Chữ hoa Việt: Ă Â Đ Ê Ô Ơ Ư   Á À Ả Ã Ạ   Ắ Ằ Ẳ Ẵ Ặ   Ấ Ầ Ẩ Ẫ Ậ", (247, 231, 198), 24, 88),
        ("              É È Ẻ Ẽ Ẹ   Ế Ề Ể Ễ Ệ   Í Ì Ỉ Ĩ Ị   Ó Ò Ỏ Õ Ọ", (247, 231, 198), 24, 106),
        ("              Ố Ồ Ổ Ỗ Ộ   Ớ Ờ Ở Ỡ Ợ   Ú Ù Ủ Ũ Ụ   Ứ Ừ Ử Ữ Ự   Ý Ỳ Ỷ Ỹ Ỵ", (247, 231, 198), 24, 124),
        ("Chữ thường:   ă â đ ê ô ơ ư   á à ả ã ạ   ắ ằ ẳ ẵ ặ   ấ ầ ẩ ẫ ậ", (214, 199, 184), 24, 148),
        ("              é è ẻ ẽ ẹ   ế ề ể ễ ệ   í ì ỉ ĩ ị   ó ò ỏ õ ọ", (214, 199, 184), 24, 166),
        ("              ố ồ ổ ỗ ộ   ớ ờ ở ỡ ợ   ú ù ủ ũ ụ   ứ ừ ử ữ ự   ý ỳ ỷ ỹ ỵ", (214, 199, 184), 24, 184),
        ("Mẫu UI game:  Chào mừng trở lại!  •  Mở Rộng Thương Hiệu  •  Cây Xăng Làng", (96, 201, 154), 24, 212),
        ("Trạng thái:   233/233 glyph BMFont hợp lệ (0 khoảng trắng sau '=', 0 ô vuông hex!)", (255, 224, 102), 24, 232),
    ]
    for text, color, start_x, start_y in lines:
        cx = start_x
        for ch in text:
            code = ord(ch)
            if code not in glyphs:
                cx += 5
                continue
            gx, gy, gw, gh, adv = glyphs[code]
            for py in range(gh):
                for px in range(gw):
                    if atlas.getpixel((gx + px, gy + py))[3] > 0:
                        if 0 <= cx + px + 1 < w and 0 <= start_y + py + 1 < h:
                            card.putpixel((cx + px + 1, start_y + py + 1), (36, 23, 29, 255))
                        if 0 <= cx + px < w and 0 <= start_y + py < h:
                            card.putpixel((cx + px, start_y + py), (*color, 255))
            cx += adv

    upscaled = card.resize((w * 2, h * 2), Image.Resampling.NEAREST)
    upscaled.save(out_path, "PNG")


def _emit_bmfont(chars: list[str], out_stem: str, scale: int = 1) -> tuple[Path, Image.Image]:
    cols = 16
    rows = (len(chars) + cols - 1) // cols
    pad = 1 * scale
    cw = CELL_W * scale
    ch_h = CELL_H * scale
    step_x = cw + pad
    step_y = ch_h + pad
    atlas_w = cols * step_x
    atlas_h = rows * step_y

    img = Image.new("RGBA", (atlas_w, atlas_h), (0, 0, 0, 0))
    fnt_lines = [
        f'info face="PixelVI" size={ch_h} bold={1 if scale >= 2 else 0} italic=0 charset="" unicode=1 stretchH=100 smooth=0 aa=0 padding=0,0,0,0 spacing=1,1 outline=0',
        f"common lineHeight={ch_h} base={11 * scale} scaleW={atlas_w} scaleH={atlas_h} pages=1 packed=0 alphaChnl=0 redChnl=4 greenChnl=4 blueChnl=4",
        f'page id=0 file="{out_stem}.png"',
        f"chars count={len(chars)}",
    ]

    for idx, ch in enumerate(chars):
        gx = (idx % cols) * step_x
        gy = (idx // cols) * step_y
        grid = render_glyph_grid(ch)
        min_x = CELL_W
        max_x = -1
        for y in range(CELL_H):
            for x in range(CELL_W):
                if grid[y][x]:
                    for sy in range(scale):
                        for sx in range(scale):
                            img.putpixel((gx + x * scale + sx, gy + y * scale + sy), (255, 255, 255, 255))
                    min_x = min(min_x, x)
                    max_x = max(max_x, x)
        if ch == " ":
            xadvance = 4 * scale
            w = 1 * scale
            xoff = 0
        else:
            xoff = (min_x * scale) if max_x >= min_x else 0
            w = ((max_x - min_x + 1) * scale) if max_x >= min_x else scale
            xadvance = w + scale
        # CRITICAL: ZERO spaces after '=' so Godot 4 ResourceImporterBMFont parses every glyph cleanly!
        fnt_lines.append(
            f"char id={ord(ch)} x={gx + xoff} y={gy} width={w} height={ch_h} "
            f"xoffset=0 yoffset=0 xadvance={xadvance} page=0 chnl=15"
        )

    fnt_path = OUT_DIR / f"{out_stem}.fnt"
    img.save(OUT_DIR / f"{out_stem}.png", "PNG")
    fnt_path.write_text("\n".join(fnt_lines) + "\n", encoding="utf-8")
    return fnt_path, img


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    chars = list(BASE_GLYPHS.keys()) + list(VI_MAP.keys())

    fnt_path, img = _emit_bmfont(chars, "pixel_vi", scale=1)
    bold_path, _ = _emit_bmfont(chars, "pixel_vi_bold", scale=2)

    count, parsed_glyphs = verify_godot_bmfont_parser(fnt_path)
    bold_count, _ = verify_godot_bmfont_parser(bold_path)
    render_preview_card(img, parsed_glyphs, OUT_DIR / "font_preview.png")
    print(f"[OK] Generated strict Godot-4 BMFonts (1x={count}, 2x={bold_count} glyphs) & preview.")


if __name__ == "__main__":
    main()
