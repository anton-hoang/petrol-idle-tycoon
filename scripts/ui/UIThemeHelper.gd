class_name UIThemeHelper
extends RefCounted
## Builds pixel-art 9-slice StyleBoxes, tactile 2px-border buttons, and Vietnamese BMFont theme.

static var _cached_theme: Theme = null


static func get_pixel_theme() -> Theme:
	if _cached_theme != null:
		return _cached_theme

	var theme: Theme = Theme.new()
	var font: FontFile = load("res://assets/fonts/pixel_vi.fnt") as FontFile
	if font != null:
		theme.default_font = font
		theme.default_font_size = 11

	var panel_sb: StyleBoxTexture = make_9slice("res://assets/sprites/ui/ui_panel_9slice_0.png", 5, 5, 6, 6)
	theme.set_stylebox("panel", "PanelContainer", panel_sb)
	theme.set_stylebox("panel", "Panel", panel_sb)

	var btn_normal: StyleBoxTexture = make_9slice("res://assets/sprites/ui/ui_btn_normal_0.png", 4, 4, 5, 5)
	var btn_pressed: StyleBoxTexture = make_9slice("res://assets/sprites/ui/ui_btn_pressed_0.png", 4, 5, 5, 4)
	var btn_disabled: StyleBoxTexture = make_9slice("res://assets/sprites/ui/ui_btn_disabled_0.png", 4, 4, 5, 5)

	theme.set_stylebox("normal", "Button", btn_normal)
	theme.set_stylebox("hover", "Button", btn_normal)
	theme.set_stylebox("pressed", "Button", btn_pressed)
	theme.set_stylebox("disabled", "Button", btn_disabled)
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())

	theme.set_color("font_color", "Label", Color("#141013"))
	theme.set_color("font_color", "Button", Color("#f5f0dc"))
	theme.set_color("font_hover_color", "Button", Color("#ffeb85"))
	theme.set_color("font_pressed_color", "Button", Color("#f5f0dc"))
	theme.set_color("font_disabled_color", "Button", Color("#878c99"))

	_cached_theme = theme
	return theme


static func make_9slice(tex_path: String, left: int, top: int, right: int, bottom: int) -> StyleBoxTexture:
	var sb: StyleBoxTexture = StyleBoxTexture.new()
	sb.texture = load(tex_path) as Texture2D
	sb.texture_margin_left = float(left)
	sb.texture_margin_top = float(top)
	sb.texture_margin_right = float(right)
	sb.texture_margin_bottom = float(bottom)
	sb.content_margin_left = float(left)
	sb.content_margin_top = float(top - 1)
	sb.content_margin_right = float(right)
	sb.content_margin_bottom = float(bottom - 1)
	return sb


static func style_button_variant(btn: Button, variant: String) -> void:
	var path: String = "res://assets/sprites/ui/ui_btn_normal_0.png"
	var text_col: Color = Color("#f5f0dc")
	match variant:
		"gold":
			path = "res://assets/sprites/ui/ui_btn_gold_0.png"
			text_col = Color("#141013")
		"red":
			path = "res://assets/sprites/ui/ui_btn_red_0.png"
			text_col = Color("#f5f0dc")
		"dark":
			path = "res://assets/sprites/ui/ui_panel_dark_0.png"
			text_col = Color("#f5f0dc")
	var normal_sb: StyleBoxTexture = make_9slice(path, 4, 4, 5, 5)
	btn.add_theme_stylebox_override("normal", normal_sb)
	btn.add_theme_stylebox_override("hover", normal_sb)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
