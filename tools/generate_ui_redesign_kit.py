#!/usr/bin/env python3
"""Generates Art Bible dark-burgundy 9-slice UI textures and the shared
Godot 4 Theme resource (assets/ui/gas_empire_theme.tres) for Gas Empire's
portrait mobile UI redesign.

Strict semantic color rules:
- Dark reddish-brown panels/cards (Art Bible): #3b171e, #542228, #632429, #24171d outline
- Green (#49783e / #6da147): Affordable / Buy buttons, positive gains, healthy fuel
- Blue (#2b578f / #3e78ba): Navigation, active tab, active chip, active bulk mode, Map
- Gold-Orange (#db8a27 / #f2ba3d): EXCLUSIVELY Rewarded Ads & Gold Badges
- Pink/Purple (#784c75 / #a8469e): Events & Rush Hour banner
- Red (#bf3f34 / #e04842): Warnings, low fuel, notification badges
- Gray (#5c555c / #665d63): Unavailable / Disabled states
"""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
UI_DIR = ROOT / "assets/sprites/ui"
THEME_PATH = ROOT / "assets/ui/gas_empire_theme.tres"


def hex_rgba(h: str, a: int = 255) -> tuple[int, int, int, int]:
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def draw_bevel_box(
    w: int,
    h: int,
    fill: str,
    outline: str,
    top_hl: str,
    bot_sh: str,
    inner_rim: str | None = None,
    corner_cut: int = 2,
    lip_h: int = 0,
    alpha: int = 255,
) -> Image.Image:
    """Draws a crisp pixel-art 9-sliceable box with selective #24171d outline."""
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    c_fill = hex_rgba(fill, alpha)
    c_out = hex_rgba(outline, min(255, alpha + 20))
    c_hl = hex_rgba(top_hl, alpha)
    c_sh = hex_rgba(bot_sh, alpha)
    c_rim = hex_rgba(inner_rim, alpha) if inner_rim else None

    for y in range(h):
        for x in range(w):
            # Rounded pixel corners
            dx = min(x, w - 1 - x)
            dy = min(y, h - 1 - y)
            if corner_cut >= 2 and dx + dy < 2:
                continue
            if corner_cut == 1 and dx == 0 and dy == 0:
                continue

            # 2px dark outline
            is_outer = (
                x < 2
                or x >= w - 2
                or y < 2
                or y >= h - 2
                or (corner_cut >= 2 and dx + dy < 4)
                or (corner_cut == 1 and dx + dy < 3)
            )
            if is_outer:
                px[x, y] = c_out
                continue

            # Bottom 3D lip
            if lip_h > 0 and y >= h - 2 - lip_h:
                px[x, y] = c_sh
                continue

            # Inner rim (optional highlight border)
            if c_rim and (x == 2 or x == w - 3 or y == 2 or y == h - 3 - lip_h):
                px[x, y] = c_rim
                continue

            # Top highlight & bottom shadow bands
            hl_y = 3 if c_rim else 2
            sh_y = h - 4 - lip_h if c_rim else h - 3 - lip_h
            if y == hl_y or (y == hl_y + 1 and h >= 22):
                px[x, y] = c_hl
            elif y >= sh_y:
                px[x, y] = c_sh
            else:
                px[x, y] = c_fill

    return img


def make_button_pair(
    stem: str,
    fill: str,
    top_hl: str,
    bot_sh: str,
    rim: str | None = None,
    w: int = 36,
    h: int = 32,
) -> None:
    normal = draw_bevel_box(
        w, h, fill=fill, outline="#24171d", top_hl=top_hl, bot_sh=bot_sh, inner_rim=rim, corner_cut=2, lip_h=3
    )
    pressed = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    body = draw_bevel_box(
        w, h - 2, fill=bot_sh, outline="#24171d", top_hl=fill, bot_sh=bot_sh, inner_rim=rim, corner_cut=2, lip_h=1
    )
    pressed.paste(body, (0, 2))
    normal.save(UI_DIR / f"{stem}_normal_01.png", "PNG")
    pressed.save(UI_DIR / f"{stem}_pressed_01.png", "PNG")


def generate_textures() -> None:
    UI_DIR.mkdir(parents=True, exist_ok=True)

    # 1. HUD top bar (dark translucent burgundy, crisp bottom trim)
    hud = Image.new("RGBA", (32, 24), hex_rgba("#2b1117", 236))
    d = ImageDraw.Draw(hud)
    d.line([(0, 21), (31, 21)], fill=hex_rgba("#632429"))
    d.line([(0, 22), (31, 22)], fill=hex_rgba("#24171d"))
    d.line([(0, 23), (31, 23)], fill=hex_rgba("#24171d"))
    hud.save(UI_DIR / "ui_hud_bar_01.png", "PNG")

    # 2. BottomSheet panel (Art Bible dark reddish-brown with warm top rim)
    sheet = draw_bevel_box(
        40, 40, fill="#3b171e", outline="#24171d", top_hl="#632429", bot_sh="#2b1016", inner_rim="#8f322f", corner_cut=2
    )
    sheet.save(UI_DIR / "ui_panel_burgundy_01.png", "PNG")

    # 3. TabBar dark base
    tabbar = Image.new("RGBA", (32, 24), hex_rgba("#2b1016", 252))
    d = ImageDraw.Draw(tabbar)
    d.line([(0, 0), (31, 0)], fill=hex_rgba("#24171d"))
    d.line([(0, 1), (31, 1)], fill=hex_rgba("#24171d"))
    d.line([(0, 2), (31, 2)], fill=hex_rgba("#8f322f"))
    d.line([(0, 3), (31, 3)], fill=hex_rgba("#4f1c23"))
    tabbar.save(UI_DIR / "ui_tabbar_burgundy_01.png", "PNG")

    # 4. Standard Upgrade Card (elevated warm burgundy)
    card = draw_bevel_box(
        36, 36, fill="#542228", outline="#24171d", top_hl="#733036", bot_sh="#3d171d", inner_rim="#8f322f", corner_cut=2
    )
    card.save(UI_DIR / "ui_card_burgundy_01.png", "PNG")

    # 5. "NÊN MUA TIẾP" Featured Card (rich burgundy + crisp emerald-cream highlight rim)
    rec = draw_bevel_box(
        36, 36, fill="#632429", outline="#24171d", top_hl="#873838", bot_sh="#42181e", inner_rim="#6da147", corner_cut=2
    )
    rec.save(UI_DIR / "ui_card_recommended_01.png", "PNG")

    # 6. Popup panel (FuelPopup, compact modals)
    popup = draw_bevel_box(
        40, 40, fill="#4a1b22", outline="#24171d", top_hl="#752c31", bot_sh="#331218", inner_rim="#d4ab7d", corner_cut=2
    )
    popup.save(UI_DIR / "ui_popup_burgundy_01.png", "PNG")

    # 7. Gold Badge pill (EXCLUSIVELY gold-orange)
    badge_gold = draw_bevel_box(
        36, 28, fill="#6e3619", outline="#24171d", top_hl="#ad5c21", bot_sh="#4f2411", inner_rim="#f2ba3d", corner_cut=2
    )
    badge_gold.save(UI_DIR / "ui_badge_pill_gold_01.png", "PNG")

    # 8. EventBanner pills: Pink/Purple (Events/Rush) & Red (Alerts)
    ev_purple = draw_bevel_box(
        40, 28, fill="#66326e", outline="#24171d", top_hl="#a8469e", bot_sh="#441f4d", inner_rim="#e078d0", corner_cut=2
    )
    ev_purple.save(UI_DIR / "ui_pill_event_purple_01.png", "PNG")

    ev_red = draw_bevel_box(
        40, 28, fill="#8f2926", outline="#24171d", top_hl="#bf3f34", bot_sh="#5e191b", inner_rim="#e3644b", corner_cut=2
    )
    ev_red.save(UI_DIR / "ui_pill_event_red_01.png", "PNG")

    # 9. Fuel track groove
    track = draw_bevel_box(
        28, 16, fill="#1c0d12", outline="#24171d", top_hl="#15090d", bot_sh="#361a21", corner_cut=1
    )
    track.save(UI_DIR / "ui_fuel_track_01.png", "PNG")

    # 10. Red notification badge
    red_b = draw_bevel_box(
        18, 18, fill="#e04842", outline="#24171d", top_hl="#ff7a6b", bot_sh="#a82828", corner_cut=2
    )
    red_b.save(UI_DIR / "ui_badge_red_01.png", "PNG")

    # 11. Drag handle pill
    handle = Image.new("RGBA", (44, 8), (0, 0, 0, 0))
    hd = ImageDraw.Draw(handle)
    hd.rounded_rectangle([2, 1, 41, 6], radius=3, fill=hex_rgba("#d4ab7d"), outline=hex_rgba("#24171d"))
    handle.save(UI_DIR / "ui_drag_handle_01.png", "PNG")

    # 12. Semantic 3D tactile button pairs
    # Green: Affordable buy
    make_button_pair("ui_btn_buy_green", fill="#49783e", top_hl="#6da147", bot_sh="#2e5436", rim="#9ac456")
    # Gray: Unaffordable / disabled
    make_button_pair("ui_btn_buy_gray", fill="#574f57", top_hl="#6e656c", bot_sh="#3b353c", rim="#82787d")
    # Soft Gold-Orange: Watch Ad to Buy / x2 QC (EXCLUSIVELY for rewarded ads)
    make_button_pair("ui_btn_ad_gold", fill="#e3a02d", top_hl="#ffe066", bot_sh="#ad5c21", rim="#fff6bd")
    # Blue: Navigation / Active tab / Active chip / Active bulk / Map
    make_button_pair("ui_btn_nav_blue", fill="#2b578f", top_hl="#4a89d6", bot_sh="#1f3b66", rim="#7db6eb")
    # Dark Burgundy-Neutral: Inactive chips, Settings, inactive bulk
    make_button_pair("ui_btn_nav_dark", fill="#472026", top_hl="#632f36", bot_sh="#2e1318", rim="#7d4349")
    # Red: Danger / Urgent event action / Close
    make_button_pair("ui_btn_danger_red", fill="#bf3f34", top_hl="#e3644b", bot_sh="#7d2224", rim="#f7a086")
    # Hero Center "BƠM" button (vibrant royal blue, taller lip)
    make_button_pair("ui_btn_pump_hero", fill="#2d64ad", top_hl="#5c97cc", bot_sh="#1d3d6e", rim="#a6dbe6", w=48, h=42)

    print("[OK] Generated Art Bible UI redesign 9-slice textures in assets/sprites/ui/.")


def build_shared_theme_tres() -> None:
    """Writes assets/ui/gas_empire_theme.tres with zero hardcoded inline styles needed."""
    ext_resources: list[tuple[str, str, str]] = [
        ("FontFile", "res://assets/fonts/pixel_vi.fnt", "font_base"),
        ("FontFile", "res://assets/fonts/pixel_vi_bold.fnt", "font_bold"),
        ("Texture2D", "res://assets/sprites/ui/ui_hud_bar_01.png", "tex_hud_bar"),
        ("Texture2D", "res://assets/sprites/ui/ui_panel_burgundy_01.png", "tex_sheet"),
        ("Texture2D", "res://assets/sprites/ui/ui_tabbar_burgundy_01.png", "tex_tabbar"),
        ("Texture2D", "res://assets/sprites/ui/ui_card_burgundy_01.png", "tex_card"),
        ("Texture2D", "res://assets/sprites/ui/ui_card_recommended_01.png", "tex_card_rec"),
        ("Texture2D", "res://assets/sprites/ui/ui_popup_burgundy_01.png", "tex_popup"),
        ("Texture2D", "res://assets/sprites/ui/ui_badge_pill_gold_01.png", "tex_badge_gold"),
        ("Texture2D", "res://assets/sprites/ui/ui_pill_event_purple_01.png", "tex_ev_purple"),
        ("Texture2D", "res://assets/sprites/ui/ui_pill_event_red_01.png", "tex_ev_red"),
        ("Texture2D", "res://assets/sprites/ui/ui_fuel_track_01.png", "tex_fuel_track"),
        ("Texture2D", "res://assets/sprites/ui/ui_badge_red_01.png", "tex_badge_red"),
        ("Texture2D", "res://assets/sprites/ui/ui_btn_buy_green_normal_01.png", "tex_green_n"),
        ("Texture2D", "res://assets/sprites/ui/ui_btn_buy_green_pressed_01.png", "tex_green_p"),
        ("Texture2D", "res://assets/sprites/ui/ui_btn_buy_gray_normal_01.png", "tex_gray_n"),
        ("Texture2D", "res://assets/sprites/ui/ui_btn_buy_gray_pressed_01.png", "tex_gray_p"),
        ("Texture2D", "res://assets/sprites/ui/ui_btn_ad_gold_normal_01.png", "tex_gold_n"),
        ("Texture2D", "res://assets/sprites/ui/ui_btn_ad_gold_pressed_01.png", "tex_gold_p"),
        ("Texture2D", "res://assets/sprites/ui/ui_btn_nav_blue_normal_01.png", "tex_blue_n"),
        ("Texture2D", "res://assets/sprites/ui/ui_btn_nav_blue_pressed_01.png", "tex_blue_p"),
        ("Texture2D", "res://assets/sprites/ui/ui_btn_nav_dark_normal_01.png", "tex_dark_n"),
        ("Texture2D", "res://assets/sprites/ui/ui_btn_nav_dark_pressed_01.png", "tex_dark_p"),
        ("Texture2D", "res://assets/sprites/ui/ui_btn_danger_red_normal_01.png", "tex_red_n"),
        ("Texture2D", "res://assets/sprites/ui/ui_btn_danger_red_pressed_01.png", "tex_red_p"),
        ("Texture2D", "res://assets/sprites/ui/ui_btn_pump_hero_normal_01.png", "tex_hero_n"),
        ("Texture2D", "res://assets/sprites/ui/ui_btn_pump_hero_pressed_01.png", "tex_hero_p"),
    ]

    # (sub_id, tex_id, tm_l, tm_t, tm_r, tm_b, cm_l, cm_t, cm_r, cm_b)
    sb_textures: list[tuple[str, str, int, int, int, int, int, int, int, int]] = [
        ("sb_hud_bar", "tex_hud_bar", 2, 2, 2, 4, 8, 4, 8, 6),
        ("sb_sheet", "tex_sheet", 8, 8, 8, 8, 10, 6, 10, 8),
        ("sb_tabbar", "tex_tabbar", 2, 5, 2, 2, 4, 4, 4, 4),
        ("sb_card", "tex_card", 6, 6, 6, 6, 8, 6, 8, 6),
        ("sb_card_rec", "tex_card_rec", 6, 6, 6, 6, 8, 6, 8, 6),
        ("sb_popup", "tex_popup", 8, 8, 8, 8, 12, 10, 12, 10),
        ("sb_badge_gold", "tex_badge_gold", 6, 6, 6, 6, 8, 4, 8, 4),
        ("sb_ev_purple", "tex_ev_purple", 8, 6, 8, 6, 10, 5, 10, 5),
        ("sb_ev_red", "tex_ev_red", 8, 6, 8, 6, 10, 5, 10, 5),
        ("sb_fuel_track", "tex_fuel_track", 4, 4, 4, 4, 2, 2, 2, 2),
        ("sb_badge_red", "tex_badge_red", 5, 5, 5, 5, 4, 1, 4, 1),
        ("sb_green_n", "tex_green_n", 6, 6, 6, 8, 8, 4, 8, 6),
        ("sb_green_p", "tex_green_p", 6, 8, 6, 6, 8, 6, 8, 4),
        ("sb_gray_n", "tex_gray_n", 6, 6, 6, 8, 8, 4, 8, 6),
        ("sb_gray_p", "tex_gray_p", 6, 8, 6, 6, 8, 6, 8, 4),
        ("sb_gold_n", "tex_gold_n", 6, 6, 6, 8, 8, 4, 8, 6),
        ("sb_gold_p", "tex_gold_p", 6, 8, 6, 6, 8, 6, 8, 4),
        ("sb_blue_n", "tex_blue_n", 6, 6, 6, 8, 8, 4, 8, 6),
        ("sb_blue_p", "tex_blue_p", 6, 8, 6, 6, 8, 6, 8, 4),
        ("sb_dark_n", "tex_dark_n", 6, 6, 6, 8, 8, 4, 8, 6),
        ("sb_dark_p", "tex_dark_p", 6, 8, 6, 6, 8, 6, 8, 4),
        ("sb_red_n", "tex_red_n", 6, 6, 6, 8, 8, 4, 8, 6),
        ("sb_red_p", "tex_red_p", 6, 8, 6, 6, 8, 6, 8, 4),
        ("sb_hero_n", "tex_hero_n", 7, 7, 7, 9, 6, 4, 6, 6),
        ("sb_hero_p", "tex_hero_p", 7, 9, 7, 7, 6, 6, 6, 4),
    ]

    # Plus StyleBoxEmpty + StyleBoxFlat for tab idle/active hover & progress fills
    # load_steps = len(ext_resources) + len(sb_textures) + 5 + 1
    extra_subs = 6
    load_steps = len(ext_resources) + len(sb_textures) + extra_subs + 1

    lines: list[str] = [f"[gd_resource type=\"Theme\" load_steps={load_steps} format=3]", ""]

    for rtype, rpath, rid in ext_resources:
        lines.append(f'[ext_resource type="{rtype}" path="{rpath}" id="{rid}"]')
    lines.append("")

    for sid, tid, tml, tmt, tmr, tmb, cml, cmt, cmr, cmb in sb_textures:
        lines.extend([
            f'[sub_resource type="StyleBoxTexture" id="{sid}"]',
            f'content_margin_left = {cml}.0',
            f'content_margin_top = {cmt}.0',
            f'content_margin_right = {cmr}.0',
            f'content_margin_bottom = {cmb}.0',
            f'texture = ExtResource("{tid}")',
            f'texture_margin_left = {tml}.0',
            f'texture_margin_top = {tmt}.0',
            f'texture_margin_right = {tmr}.0',
            f'texture_margin_bottom = {tmb}.0',
            "",
        ])

    lines.extend([
        '[sub_resource type="StyleBoxEmpty" id="sb_empty"]',
        "",
        '[sub_resource type="StyleBoxFlat" id="sb_tab_idle"]',
        "content_margin_left = 2.0",
        "content_margin_top = 4.0",
        "content_margin_right = 2.0",
        "content_margin_bottom = 4.0",
        "bg_color = Color(0, 0, 0, 0)",
        "",
        '[sub_resource type="StyleBoxFlat" id="sb_tab_active"]',
        "content_margin_left = 2.0",
        "content_margin_top = 4.0",
        "content_margin_right = 2.0",
        "content_margin_bottom = 4.0",
        "bg_color = Color(0.168627, 0.341176, 0.560784, 0.92)",
        "border_width_left = 1",
        "border_width_top = 2",
        "border_width_right = 1",
        "border_width_bottom = 1",
        "border_color = Color(0.490196, 0.713725, 0.921569, 1)",
        "corner_radius_top_left = 4",
        "corner_radius_top_right = 4",
        "corner_radius_bottom_right = 4",
        "corner_radius_bottom_left = 4",
        "",
        '[sub_resource type="StyleBoxFlat" id="sb_pb_bg"]',
        "bg_color = Color(0.12549, 0.0627451, 0.0862745, 0.95)",
        "border_width_left = 1",
        "border_width_top = 1",
        "border_width_right = 1",
        "border_width_bottom = 1",
        "border_color = Color(0.141176, 0.0901961, 0.113725, 1)",
        "corner_radius_top_left = 3",
        "corner_radius_top_right = 3",
        "corner_radius_bottom_right = 3",
        "corner_radius_bottom_left = 3",
        "",
        '[sub_resource type="StyleBoxFlat" id="sb_pb_fill_green"]',
        "bg_color = Color(0.427451, 0.631373, 0.278431, 1)",
        "corner_radius_top_left = 2",
        "corner_radius_top_right = 2",
        "corner_radius_bottom_right = 2",
        "corner_radius_bottom_left = 2",
        "",
        '[sub_resource type="StyleBoxFlat" id="sb_pb_fill_blue"]',
        "bg_color = Color(0.243137, 0.470588, 0.729412, 1)",
        "corner_radius_top_left = 2",
        "corner_radius_top_right = 2",
        "corner_radius_bottom_right = 2",
        "corner_radius_bottom_left = 2",
        "",
    ])

    def btn_block(vname: str, base_type: str, sb_n: str, sb_p: str, sb_d: str, fc: str, fdc: str = "Color(0.75, 0.76, 0.8, 1)", fsize: int = 13) -> list[str]:
        out = []
        if vname != "Button":
            out.append(f'{vname}/base_type = "{base_type}"')
        out.extend([
            f'{vname}/colors/font_color = {fc}',
            f'{vname}/colors/font_disabled_color = {fdc}',
            f'{vname}/colors/font_focus_color = {fc}',
            f'{vname}/colors/font_hover_color = {fc}',
            f'{vname}/colors/font_pressed_color = {fc}',
            f'{vname}/font_sizes/font_size = {fsize}',
            f'{vname}/fonts/font = ExtResource("font_base")',
            f'{vname}/styles/disabled = SubResource("{sb_d}")',
            f'{vname}/styles/focus = SubResource("sb_empty")',
            f'{vname}/styles/hover = SubResource("{sb_n}")',
            f'{vname}/styles/normal = SubResource("{sb_n}")',
            f'{vname}/styles/pressed = SubResource("{sb_p}")',
        ])
        return out

    cream = "Color(0.968627, 0.905882, 0.776471, 1)"
    white_warm = "Color(1, 0.972549, 0.901961, 1)"
    dark_ink = "Color(0.141176, 0.0901961, 0.113725, 1)"
    muted = "Color(0.839216, 0.780392, 0.721569, 1)"
    green_txt = "Color(0.458824, 0.878431, 0.596078, 1)"
    gold_txt = "Color(1, 0.878431, 0.4, 1)"
    shadow = "Color(0.141176, 0.0901961, 0.113725, 0.9)"

    lines.extend([
        "[resource]",
        'default_font = ExtResource("font_base")',
        "default_font_size = 13",
        "",
        # Default Button = Green Buy
        *btn_block("Button", "Button", "sb_green_n", "sb_green_p", "sb_gray_n", white_warm, fsize=13),
        "",
        # Semantic Button Variations
        *btn_block("BtnBuyGreen", "Button", "sb_green_n", "sb_green_p", "sb_gray_n", white_warm, fsize=13),
        "",
        *btn_block("BtnBuyGray", "Button", "sb_gray_n", "sb_gray_p", "sb_gray_n", muted, fsize=12),
        "",
        *btn_block("BtnBuyAd", "Button", "sb_gold_n", "sb_gold_p", "sb_gray_n", dark_ink, fsize=12),
        "",
        *btn_block("BtnGoldAd", "Button", "sb_gold_n", "sb_gold_p", "sb_gray_n", dark_ink, fsize=13),
        "",
        *btn_block("BtnNavBlue", "Button", "sb_blue_n", "sb_blue_p", "sb_gray_n", white_warm, fsize=13),
        "",
        *btn_block("BtnNavDark", "Button", "sb_dark_n", "sb_dark_p", "sb_gray_n", cream, fsize=13),
        "",
        *btn_block("BtnIconDark", "Button", "sb_dark_n", "sb_dark_p", "sb_gray_n", cream, fsize=13),
        "",
        *btn_block("BtnDangerRed", "Button", "sb_red_n", "sb_red_p", "sb_gray_n", white_warm, fsize=13),
        "",
        *btn_block("BtnChipActive", "Button", "sb_blue_n", "sb_blue_p", "sb_gray_n", white_warm, fsize=13),
        "",
        *btn_block("BtnChipInactive", "Button", "sb_dark_n", "sb_dark_p", "sb_gray_n", muted, fsize=13),
        "",
        *btn_block("BtnTabIdle", "Button", "sb_tab_idle", "sb_tab_active", "sb_tab_idle", muted, fsize=12),
        "",
        *btn_block("BtnTabActive", "Button", "sb_tab_active", "sb_tab_active", "sb_tab_active", white_warm, fsize=12),
        "",
        *btn_block("BtnTabHeroPump", "Button", "sb_hero_n", "sb_hero_p", "sb_gray_n", white_warm, fsize=13),
        "",
        # Panel / PanelContainer base & variations
        'Panel/styles/panel = SubResource("sb_sheet")',
        'PanelContainer/styles/panel = SubResource("sb_sheet")',
        'PanelHUD/base_type = "PanelContainer"',
        'PanelHUD/styles/panel = SubResource("sb_hud_bar")',
        'PanelBottomSheet/base_type = "PanelContainer"',
        'PanelBottomSheet/styles/panel = SubResource("sb_sheet")',
        'PanelTabBar/base_type = "PanelContainer"',
        'PanelTabBar/styles/panel = SubResource("sb_tabbar")',
        'PanelPopup/base_type = "PanelContainer"',
        'PanelPopup/styles/panel = SubResource("sb_popup")',
        'CardUpgrade/base_type = "PanelContainer"',
        'CardUpgrade/styles/panel = SubResource("sb_card")',
        'CardRecommended/base_type = "PanelContainer"',
        'CardRecommended/styles/panel = SubResource("sb_card_rec")',
        'PillBadgeGold/base_type = "PanelContainer"',
        'PillBadgeGold/styles/panel = SubResource("sb_badge_gold")',
        'PillEventPurple/base_type = "PanelContainer"',
        'PillEventPurple/styles/panel = SubResource("sb_ev_purple")',
        'PillEventRed/base_type = "PanelContainer"',
        'PillEventRed/styles/panel = SubResource("sb_ev_red")',
        'FuelTrack/base_type = "PanelContainer"',
        'FuelTrack/styles/panel = SubResource("sb_fuel_track")',
        "",
        # ProgressBar
        'ProgressBar/styles/background = SubResource("sb_pb_bg")',
        'ProgressBar/styles/fill = SubResource("sb_pb_fill_green")',
        'ProgressBarBlue/base_type = "ProgressBar"',
        'ProgressBarBlue/styles/background = SubResource("sb_pb_bg")',
        'ProgressBarBlue/styles/fill = SubResource("sb_pb_fill_blue")',
        "",
        # Label base & semantic variations
        f"Label/colors/font_color = {cream}",
        f"Label/colors/font_shadow_color = {shadow}",
        "Label/constants/shadow_offset_x = 1",
        "Label/constants/shadow_offset_y = 1",
        'Label/fonts/font = ExtResource("font_base")',
        "Label/font_sizes/font_size = 13",
        "",
        'LabelMoneyHero/base_type = "Label"',
        "LabelMoneyHero/colors/font_color = Color(1, 0.964706, 0.741176, 1)",
        f"LabelMoneyHero/colors/font_shadow_color = {shadow}",
        "LabelMoneyHero/constants/shadow_offset_x = 2",
        "LabelMoneyHero/constants/shadow_offset_y = 2",
        'LabelMoneyHero/fonts/font = ExtResource("font_bold")',
        "LabelMoneyHero/font_sizes/font_size = 26",
        "",
        'LabelIncomeRate/base_type = "Label"',
        f"LabelIncomeRate/colors/font_color = {green_txt}",
        f"LabelIncomeRate/colors/font_shadow_color = {shadow}",
        "LabelIncomeRate/constants/shadow_offset_x = 1",
        "LabelIncomeRate/constants/shadow_offset_y = 1",
        'LabelIncomeRate/fonts/font = ExtResource("font_base")',
        "LabelIncomeRate/font_sizes/font_size = 13",
        "",
        'LabelTitle/base_type = "Label"',
        f"LabelTitle/colors/font_color = {white_warm}",
        f"LabelTitle/colors/font_shadow_color = {shadow}",
        "LabelTitle/constants/shadow_offset_x = 1",
        "LabelTitle/constants/shadow_offset_y = 1",
        'LabelTitle/fonts/font = ExtResource("font_base")',
        "LabelTitle/font_sizes/font_size = 15",
        "",
        'LabelMuted/base_type = "Label"',
        f"LabelMuted/colors/font_color = {muted}",
        f"LabelMuted/colors/font_shadow_color = {shadow}",
        "LabelMuted/constants/shadow_offset_x = 1",
        "LabelMuted/constants/shadow_offset_y = 1",
        'LabelMuted/fonts/font = ExtResource("font_base")',
        "LabelMuted/font_sizes/font_size = 13",
        "",
        'LabelGainGreen/base_type = "Label"',
        f"LabelGainGreen/colors/font_color = {green_txt}",
        f"LabelGainGreen/colors/font_shadow_color = {shadow}",
        "LabelGainGreen/constants/shadow_offset_x = 1",
        "LabelGainGreen/constants/shadow_offset_y = 1",
        'LabelGainGreen/fonts/font = ExtResource("font_base")',
        "LabelGainGreen/font_sizes/font_size = 13",
        "",
        'LabelGoldValue/base_type = "Label"',
        f"LabelGoldValue/colors/font_color = {gold_txt}",
        f"LabelGoldValue/colors/font_shadow_color = {shadow}",
        "LabelGoldValue/constants/shadow_offset_x = 1",
        "LabelGoldValue/constants/shadow_offset_y = 1",
        'LabelGoldValue/fonts/font = ExtResource("font_base")',
        "LabelGoldValue/font_sizes/font_size = 14",
        "",
        'LabelBadgeRed/base_type = "Label"',
        f"LabelBadgeRed/colors/font_color = {white_warm}",
        "LabelBadgeRed/colors/font_shadow_color = Color(0, 0, 0, 0)",
        'LabelBadgeRed/fonts/font = ExtResource("font_base")',
        "LabelBadgeRed/font_sizes/font_size = 12",
        'LabelBadgeRed/styles/normal = SubResource("sb_badge_red")',
        "",
        'RichTextLabel/fonts/normal_font = ExtResource("font_base")',
        "RichTextLabel/font_sizes/normal_font_size = 13",
    ])

    THEME_PATH.parent.mkdir(parents=True, exist_ok=True)
    THEME_PATH.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"[OK] Wrote shared Godot 4 Theme resource: {THEME_PATH.relative_to(ROOT)}")


def main() -> None:
    generate_textures()
    build_shared_theme_tres()


if __name__ == "__main__":
    main()
