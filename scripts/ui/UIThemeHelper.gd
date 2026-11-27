class_name UIThemeHelper
extends RefCounted
## Builds warm pixel-art 9-slice StyleBoxes, red-ribbon headers, dark HUD pills,
## tactile 3D pressed buttons, and Vietnamese BMFont theme for mobile screens.

const SHARED_THEME_PATH: String = "res://assets/ui/gas_empire_theme.tres"

static var _cached_theme: Theme = null


static func get_pixel_theme() -> Theme:
	if _cached_theme != null:
		return _cached_theme
	if ResourceLoader.exists(SHARED_THEME_PATH):
		var loaded: Theme = load(SHARED_THEME_PATH) as Theme
		if loaded != null:
			_cached_theme = loaded
			return _cached_theme
	_cached_theme = Theme.new()
	return _cached_theme


static func get_safe_area_insets(vp: Viewport) -> Dictionary:
	## Converts DisplayServer.get_display_safe_area() into logical viewport pixels
	## for stretch/aspect="expand" across 9:16, 9:19.5, 9:20, and 3:4 tablets.
	var insets: Dictionary = {"left": 0, "top": 4, "right": 0, "bottom": 0}
	if vp == null:
		return insets
	var vp_size: Vector2 = vp.get_visible_rect().size
	var win_size: Vector2i = DisplayServer.window_get_size()
	var safe_rect: Rect2i = DisplayServer.get_display_safe_area()
	var screen_size: Vector2i = DisplayServer.screen_get_size()
	# Only apply OS screen safe area insets when window fills the screen (mobile / fullscreen).
	# On windowed desktop tests, DisplayServer.get_display_safe_area() returns taskbar margins of the monitor.
	if OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios"):
		if screen_size.x > 0 and screen_size.y > 0 and safe_rect.size.x > 0 and safe_rect.size.y > 0:
			var sx: float = vp_size.x / float(screen_size.x)
			var sy: float = vp_size.y / float(screen_size.y)
			insets["left"] = maxi(0, int(roundf(float(safe_rect.position.x) * sx)))
			insets["top"] = maxi(4, int(roundf(float(safe_rect.position.y) * sy)))
			insets["right"] = maxi(0, int(roundf(float(screen_size.x - safe_rect.end.x) * sx)))
			insets["bottom"] = maxi(0, int(roundf(float(screen_size.y - safe_rect.end.y) * sy)))
	elif win_size.x > 0 and win_size.y > 0 and screen_size.x > 0 and screen_size.y > 0:
		if win_size.x >= screen_size.x - 4 and win_size.y >= screen_size.y - 4 and safe_rect.size.x > 0:
			var sx2: float = vp_size.x / float(screen_size.x)
			var sy2: float = vp_size.y / float(screen_size.y)
			insets["left"] = maxi(0, int(roundf(float(safe_rect.position.x) * sx2)))
			insets["top"] = maxi(4, int(roundf(float(safe_rect.position.y) * sy2)))
			insets["right"] = maxi(0, int(roundf(float(screen_size.x - safe_rect.end.x) * sx2)))
			insets["bottom"] = maxi(0, int(roundf(float(screen_size.y - safe_rect.end.y) * sy2)))
	return insets


static func make_9slice(tex_path: String, left: int, top: int, right: int, bottom: int) -> StyleBoxTexture:
	var sb: StyleBoxTexture = StyleBoxTexture.new()
	sb.texture = load(tex_path) as Texture2D
	sb.texture_margin_left = float(left)
	sb.texture_margin_top = float(top)
	sb.texture_margin_right = float(right)
	sb.texture_margin_bottom = float(bottom)
	sb.content_margin_left = float(maxi(4, left))
	sb.content_margin_top = float(maxi(3, top - 1))
	sb.content_margin_right = float(maxi(4, right))
	sb.content_margin_bottom = float(maxi(3, bottom - 2))
	return sb


static func style_card_cream(panel: PanelContainer) -> void:
	var sb: StyleBoxTexture = make_9slice("res://assets/sprites/ui/ui_card_cream_01.png", 5, 5, 6, 6)
	panel.add_theme_stylebox_override("panel", sb)


static func style_ribbon_header(panel: PanelContainer) -> void:
	var sb: StyleBoxTexture = make_9slice("res://assets/sprites/ui/ui_ribbon_red_01.png", 14, 5, 14, 5)
	panel.add_theme_stylebox_override("panel", sb)


static func style_hud_pill(panel: PanelContainer) -> void:
	var sb: StyleBoxTexture = make_9slice("res://assets/sprites/ui/ui_hud_pill_01.png", 4, 4, 5, 5)
	panel.add_theme_stylebox_override("panel", sb)


static func style_dock_bar(panel: PanelContainer) -> void:
	var sb: StyleBoxTexture = make_9slice("res://assets/sprites/ui/ui_dock_dark_01.png", 4, 5, 4, 4)
	sb.content_margin_left = 3.0
	sb.content_margin_right = 3.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	panel.add_theme_stylebox_override("panel", sb)


static func style_parchment_modal(panel: PanelContainer) -> void:
	var sb: StyleBoxTexture = make_9slice("res://assets/sprites/ui/ui_parchment_modal_01.png", 7, 7, 7, 7)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	panel.add_theme_stylebox_override("panel", sb)


static func style_currency_pill(panel: PanelContainer) -> void:
	var sb: StyleBoxTexture = make_9slice("res://assets/sprites/ui/ui_currency_pill_cream_01.png", 5, 4, 5, 5)
	sb.content_margin_left = 4.0
	sb.content_margin_right = 3.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	panel.add_theme_stylebox_override("panel", sb)


static func style_title_badge_red(panel: PanelContainer) -> void:
	var sb: StyleBoxTexture = make_9slice("res://assets/sprites/ui/ui_title_badge_red_01.png", 14, 5, 14, 5)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 3.0
	panel.add_theme_stylebox_override("panel", sb)


static func style_build_slot(panel: PanelContainer) -> void:
	var sb: StyleBoxTexture = make_9slice("res://assets/sprites/ui/ui_build_slot_01.png", 4, 4, 4, 4)
	sb.content_margin_left = 3.0
	sb.content_margin_right = 3.0
	sb.content_margin_top = 3.0
	sb.content_margin_bottom = 3.0
	panel.add_theme_stylebox_override("panel", sb)


static func style_price_pill_dark(panel: PanelContainer) -> void:
	var sb: StyleBoxTexture = make_9slice("res://assets/sprites/ui/ui_price_pill_dark_01.png", 6, 3, 6, 3)
	sb.content_margin_left = 6.0
	sb.content_margin_right = 6.0
	sb.content_margin_top = 1.0
	sb.content_margin_bottom = 1.0
	panel.add_theme_stylebox_override("panel", sb)


static func style_dialogue_box(panel: PanelContainer) -> void:
	var sb: StyleBoxTexture = make_9slice("res://assets/sprites/ui/ui_dialogue_box_01.png", 6, 8, 6, 6)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 8.0
	panel.add_theme_stylebox_override("panel", sb)


static func style_nameplate_blue(panel: PanelContainer) -> void:
	var sb: StyleBoxTexture = make_9slice("res://assets/sprites/ui/ui_nameplate_blue_01.png", 10, 4, 10, 4)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 1.0
	sb.content_margin_bottom = 2.0
	panel.add_theme_stylebox_override("panel", sb)


static func style_coral_plus(btn: Button) -> void:
	var n: StyleBoxTexture = make_9slice("res://assets/sprites/ui/ui_btn_plus_coral_normal_01.png", 4, 4, 4, 4)
	var p: StyleBoxTexture = make_9slice("res://assets/sprites/ui/ui_btn_plus_coral_pressed_01.png", 4, 4, 4, 4)
	n.content_margin_left = 0.0; n.content_margin_right = 0.0; n.content_margin_top = 0.0; n.content_margin_bottom = 0.0
	p.content_margin_left = 0.0; p.content_margin_right = 0.0; p.content_margin_top = 0.0; p.content_margin_bottom = 0.0
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", n)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_stylebox_override("disabled", n)


static func style_green_plus(btn: Button) -> void:
	var n: StyleBoxTexture = make_9slice("res://assets/sprites/ui/ui_btn_plus_green_normal_01.png", 5, 5, 5, 6)
	var p: StyleBoxTexture = make_9slice("res://assets/sprites/ui/ui_btn_plus_green_pressed_01.png", 5, 6, 5, 5)
	var d: StyleBoxTexture = make_9slice("res://assets/sprites/ui/ui_btn_gray_disabled_01.png", 5, 5, 6, 7)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", n)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_stylebox_override("disabled", d)


static func style_folder_tab(btn: Button, active: bool) -> void:
	var tex_p: String = "res://assets/sprites/ui/ui_tab_active_gold_01.png" if active else "res://assets/sprites/ui/ui_tab_inactive_wood_01.png"
	var sb: StyleBoxTexture = make_9slice(tex_p, 5, 5, 5, 3)
	sb.content_margin_left = 3.0
	sb.content_margin_right = 3.0
	sb.content_margin_top = 3.0
	sb.content_margin_bottom = 2.0
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)
	var col: Color = Color("#2a1c18") if active else Color("#fff4dc")
	btn.add_theme_color_override("font_color", col)
	btn.add_theme_color_override("font_hover_color", col)
	btn.add_theme_color_override("font_pressed_color", col)


static func style_dock_item_flat(btn: Button) -> void:
	var empty: StyleBoxEmpty = StyleBoxEmpty.new()
	var hov: StyleBoxFlat = StyleBoxFlat.new()
	hov.bg_color = Color(1, 1, 1, 0.08)
	hov.set_corner_radius_all(4)
	btn.add_theme_stylebox_override("normal", empty)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", hov)
	btn.add_theme_color_override("font_color", Color("#fff6e0"))
	btn.add_theme_color_override("font_hover_color", Color("#ffe068"))
	btn.add_theme_color_override("font_pressed_color", Color("#ffe068"))


static func style_dock_center_hero(btn: Button) -> void:
	var n: StyleBoxTexture = make_9slice("res://assets/sprites/ui/ui_dock_center_blue_normal_01.png", 6, 6, 6, 7)
	var p: StyleBoxTexture = make_9slice("res://assets/sprites/ui/ui_dock_center_blue_pressed_01.png", 6, 7, 6, 6)
	n.content_margin_left = 3.0; n.content_margin_right = 3.0; n.content_margin_top = 3.0; n.content_margin_bottom = 3.0
	p.content_margin_left = 3.0; p.content_margin_right = 3.0; p.content_margin_top = 4.0; p.content_margin_bottom = 2.0
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", n)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_color_override("font_color", Color("#fffbe8"))
	btn.add_theme_color_override("font_hover_color", Color("#ffe068"))
	btn.add_theme_color_override("font_pressed_color", Color("#fffbe8"))


static func style_button_variant(btn: Button, variant: String) -> void:
	var key: String = "green"
	var text_col: Color = Color("#fff8e6")
	match variant:
		"gold":
			key = "gold"
			text_col = Color("#24171d")
		"blue":
			key = "blue"
			text_col = Color("#fff8e6")
		"red":
			key = "red"
			text_col = Color("#fff8e6")
		"dark":
			key = "dark"
			text_col = Color("#f6e8ca")
		_:
			key = "green"
			text_col = Color("#fff8e6")

	var normal_sb: StyleBoxTexture = make_9slice("res://assets/sprites/ui/ui_btn_%s_normal_01.png" % key, 5, 5, 6, 7)
	var pressed_sb: StyleBoxTexture = make_9slice("res://assets/sprites/ui/ui_btn_%s_pressed_01.png" % key, 5, 7, 6, 5)
	var disabled_sb: StyleBoxTexture = make_9slice("res://assets/sprites/ui/ui_btn_gray_disabled_01.png", 5, 5, 6, 7)
	btn.add_theme_stylebox_override("normal", normal_sb)
	btn.add_theme_stylebox_override("hover", normal_sb)
	btn.add_theme_stylebox_override("pressed", pressed_sb)
	btn.add_theme_stylebox_override("disabled", disabled_sb)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_disabled_color", Color("#bfc5d4"))
