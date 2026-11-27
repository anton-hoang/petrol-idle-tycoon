class_name UpgradePanel
extends PanelContainer
## Scrollable data-driven upgrade panel supporting x1 / x10 / x100 / MAX bulk buying,
## disabled state when unaffordable, and "Recommended" highlight.

signal close_requested()

var bulk_mode: int = 1 # 1, 10, 100, -1 (MAX)
var _row_widgets: Dictionary = {} # upgrade_id -> Dictionary of child controls
var _bulk_buttons: Dictionary = {} # int -> Button

@onready var title_label: Label = $VBox/Header/TitleLabel
@onready var btn_x1: Button = $VBox/Header/BulkBox/BtnX1
@onready var btn_x10: Button = $VBox/Header/BulkBox/BtnX10
@onready var btn_x100: Button = $VBox/Header/BulkBox/BtnX100
@onready var btn_max: Button = $VBox/Header/BulkBox/BtnMax
@onready var btn_close: Button = $VBox/Header/BtnClose
@onready var list_container: VBoxContainer = $VBox/Scroll/ListContainer


func _ready() -> void:
	theme = UIThemeHelper.get_pixel_theme()
	_bulk_buttons = {
		1: btn_x1,
		10: btn_x10,
		100: btn_x100,
		-1: btn_max
	}
	btn_x1.pressed.connect(func() -> void: _set_bulk_mode(1))
	btn_x10.pressed.connect(func() -> void: _set_bulk_mode(10))
	btn_x100.pressed.connect(func() -> void: _set_bulk_mode(100))
	btn_max.pressed.connect(func() -> void: _set_bulk_mode(-1))
	btn_close.pressed.connect(_on_close_pressed)
	UIThemeHelper.style_button_variant(btn_close, "red")

	EventBus.money_changed.connect(_on_money_changed)
	EventBus.upgrade_purchased.connect(_on_upgrade_purchased)
	EventBus.prestige_completed.connect(_on_prestige_completed)
	EventBus.language_changed.connect(_on_language_changed)
	EventBus.game_loaded.connect(_on_game_loaded)

	_build_rows()
	_set_bulk_mode(1)
	refresh_all()


func _build_rows() -> void:
	for child: Node in list_container.get_children():
		child.queue_free()
	_row_widgets.clear()

	for uid: String in EconomyManager.get_stage_upgrade_ids():
		var def: Dictionary = EconomyManager.get_upgrade_def(uid)
		var row_panel: PanelContainer = PanelContainer.new()
		row_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var row_sb: StyleBoxFlat = StyleBoxFlat.new()
		row_sb.bg_color = Color("#ede4c8")
		row_sb.border_color = Color("#7d5b3b")
		row_sb.set_border_width_all(1)
		row_sb.set_content_margin_all(3)
		row_panel.add_theme_stylebox_override("panel", row_sb)

		var hbox: HBoxContainer = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 4)
		row_panel.add_child(hbox)

		var icon_rect: TextureRect = TextureRect.new()
		icon_rect.custom_minimum_size = Vector2(16, 16)
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		var icon_name: String = str(def.get("icon", "ui_icon_pump_0"))
		icon_rect.texture = load("res://assets/sprites/ui/%s.png" % icon_name) as Texture2D
		hbox.add_child(icon_rect)

		var info_vbox: VBoxContainer = VBoxContainer.new()
		info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vbox.add_theme_constant_override("separation", 0)
		hbox.add_child(info_vbox)

		var top_line: HBoxContainer = HBoxContainer.new()
		top_line.add_theme_constant_override("separation", 4)
		info_vbox.add_child(top_line)

		var name_lbl: Label = Label.new()
		name_lbl.add_theme_color_override("font_color", Color("#141013"))
		top_line.add_child(name_lbl)

		var lvl_lbl: Label = Label.new()
		lvl_lbl.add_theme_color_override("font_color", Color("#34639e"))
		top_line.add_child(lvl_lbl)

		var rec_lbl: Label = Label.new()
		rec_lbl.add_theme_color_override("font_color", Color("#b86b24"))
		rec_lbl.visible = false
		top_line.add_child(rec_lbl)

		var desc_lbl: Label = Label.new()
		desc_lbl.add_theme_color_override("font_color", Color("#543824"))
		desc_lbl.clip_text = true
		desc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vbox.add_child(desc_lbl)

		var buy_btn: Button = Button.new()
		buy_btn.custom_minimum_size = Vector2(68, 22)
		buy_btn.focus_mode = Control.FOCUS_NONE
		buy_btn.pressed.connect(func() -> void: _on_buy_pressed(uid))
		hbox.add_child(buy_btn)

		list_container.add_child(row_panel)
		_row_widgets[uid] = {
			"name_lbl": name_lbl,
			"lvl_lbl": lvl_lbl,
			"rec_lbl": rec_lbl,
			"desc_lbl": desc_lbl,
			"buy_btn": buy_btn
		}


func refresh_all() -> void:
	title_label.text = Localization.tr_key("btn_upgrades")
	btn_close.text = "X"
	var rec_id: String = EconomyManager.get_recommended_upgrade_id()

	for uid: String in _row_widgets.keys():
		var def: Dictionary = EconomyManager.get_upgrade_def(uid)
		var w: Dictionary = _row_widgets[uid] as Dictionary
		var name_lbl: Label = w["name_lbl"] as Label
		var lvl_lbl: Label = w["lvl_lbl"] as Label
		var rec_lbl: Label = w["rec_lbl"] as Label
		var desc_lbl: Label = w["desc_lbl"] as Label
		var buy_btn: Button = w["buy_btn"] as Button

		var lvl: int = GameState.get_upgrade_level(uid)
		var quote: Dictionary = EconomyManager.get_upgrade_bulk_quote(uid, bulk_mode)
		var is_maxed: bool = bool(quote.get("is_maxed", false))
		var can_afford: bool = bool(quote.get("can_afford", false))
		var count: int = int(quote.get("count", 1))
		var cost: float = float(quote.get("cost", 0.0))

		name_lbl.text = Localization.tr_key(str(def.get("name_key", uid)))
		lvl_lbl.text = Localization.tr_key("lvl_short", {"lvl": lvl})
		desc_lbl.text = Localization.tr_key(str(def.get("desc_key", "")))
		rec_lbl.text = "[" + Localization.tr_key("badge_recommended") + "]"
		rec_lbl.visible = (uid == rec_id) and not is_maxed

		if is_maxed:
			buy_btn.text = Localization.tr_key("btn_maxed")
			buy_btn.disabled = true
		else:
			var prefix: String = ("+%d " % count) if count > 1 else ""
			buy_btn.text = prefix + NumberFormatter.format_currency(cost)
			buy_btn.disabled = not can_afford


func _set_bulk_mode(mode: int) -> void:
	bulk_mode = mode
	for key: Variant in _bulk_buttons.keys():
		var btn: Button = _bulk_buttons[key] as Button
		if int(key) == mode:
			UIThemeHelper.style_button_variant(btn, "gold")
		else:
			UIThemeHelper.style_button_variant(btn, "dark")
	AudioManager.play_sfx("click", 0.05)
	refresh_all()


func _on_buy_pressed(uid: String) -> void:
	if EconomyManager.buy_upgrade(uid, bulk_mode):
		AudioManager.play_sfx("upgrade", 0.06)
		refresh_all()


func _on_close_pressed() -> void:
	AudioManager.play_sfx("click", 0.05)
	close_requested.emit()


func _on_money_changed(_new: float, _delta: float) -> void:
	if visible:
		refresh_all()


func _on_upgrade_purchased(_id: String, _lvl: int, _added: int, _cost: float) -> void:
	if visible:
		refresh_all()


func _on_prestige_completed(_e: int, _t: int) -> void:
	refresh_all()


func _on_language_changed(_lang: String) -> void:
	refresh_all()


func _on_game_loaded(_ok: bool) -> void:
	refresh_all()
