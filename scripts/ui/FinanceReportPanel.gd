class_name FinanceReportPanel
extends PanelContainer
## Unified Art Bible slide-up sheet with 2 tabs:
## 1. "Doanh Thu" (Finance Report): Donut + Stacked Bar Chart showing $/s & % share across
##    all 8 income streams so players see which business unit carries the station.
## 2. "Đất Bản Đồ" (Map Land Plots): Purchase & upgrade the 3 expandable 800x960 map landmarks
##    (Highway Billboard, Long-Haul Truck Park, Driver Rest Stop).

signal close_requested()

var _active_tab: String = "finance" # "finance" or "land"
var _chart: RevenueChartWidget = null

@onready var handle_area: Control = $VBox/HandleArea
@onready var title_label: Label = $VBox/HeaderRow/TitleCol/TitleLabel
@onready var subtitle_label: Label = $VBox/HeaderRow/TitleCol/SubtitleLabel
@onready var btn_close: Button = $VBox/HeaderRow/BtnClose
@onready var btn_tab_finance: Button = $VBox/TabRow/BtnTabFinance
@onready var btn_tab_land: Button = $VBox/TabRow/BtnTabLand
@onready var content_box: VBoxContainer = $VBox/Scroll/ContentBox


func _ready() -> void:
	theme = UIThemeHelper.get_pixel_theme()
	UIFeedbackHelper.wire_tactile_button(btn_close, 10)
	UIFeedbackHelper.wire_tactile_button(btn_tab_finance, 10)
	UIFeedbackHelper.wire_tactile_button(btn_tab_land, 10)
	UIFeedbackHelper.wire_swipe_to_close(handle_area, self, func() -> void: close_requested.emit())

	btn_close.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		close_requested.emit()
	)
	btn_tab_finance.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		set_tab("finance")
	)
	btn_tab_land.pressed.connect(func() -> void:
		AudioManager.play_sfx("click", 0.05)
		set_tab("land")
	)

	EventBus.money_changed.connect(func(_n: float, _d: float) -> void:
		if visible:
			refresh_all()
	)
	EventBus.map_land_upgraded.connect(func(_p: String, _l: int, _c: float) -> void:
		if visible:
			refresh_all()
	)
	EventBus.language_changed.connect(func(_l: String) -> void:
		if visible:
			refresh_all()
	)


func set_tab(tab_name: String) -> void:
	_active_tab = "land" if tab_name == "land" else "finance"
	refresh_all()


func refresh_all() -> void:
	title_label.text = Localization.tr_key("fin_panel_title") if _active_tab == "finance" else Localization.tr_key("land_panel_title")
	var owned: int = GameState.get_map_plots_owned_count()
	var total_plots: int = EconomyManager.get_map_plot_ids().size()
	btn_tab_finance.text = Localization.tr_key("fin_tab_revenue")
	btn_tab_land.text = Localization.tr_key("fin_tab_land", {"cur": owned, "max": total_plots})
	btn_tab_finance.theme_type_variation = &"BtnBuyGreen" if _active_tab == "finance" else &"BtnNavBlue"
	btn_tab_land.theme_type_variation = &"BtnBuyGreen" if _active_tab == "land" else &"BtnNavBlue"

	for child: Node in content_box.get_children():
		child.queue_free()
	_chart = null

	if _active_tab == "finance":
		_build_finance_view()
	else:
		_build_land_view()


func _build_finance_view() -> void:
	var rows: Array[Dictionary] = EconomyManager.get_revenue_breakdown()
	var total_ips: float = EconomyManager.get_analytical_income_per_sec()
	subtitle_label.text = Localization.tr_key("fin_panel_subtitle", {
		"ips": NumberFormatter.format_currency(total_ips),
		"run": NumberFormatter.format_currency(GameState.run_revenue)
	})

	_chart = RevenueChartWidget.new()
	_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_box.add_child(_chart)

	var slices: Array[Dictionary] = []
	var top_txt: String = ""
	for i: int in range(rows.size()):
		var r: Dictionary = rows[i]
		var lname: String = Localization.tr_key(str(r["name_key"]))
		var share: float = float(r["projected_share"])
		slices.append({
			"color": Color(str(r["color"])),
			"share": share,
			"label": lname
		})
		if i == 0 and float(r["projected_ips"]) > 0.001:
			top_txt = Localization.tr_key("fin_top_earner", {
				"name": lname,
				"pct": int(roundf(share * 100.0))
			})
	_chart.set_chart_data(slices, "+%s/s" % NumberFormatter.format_currency(total_ips), top_txt)

	for r: Dictionary in rows:
		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var ips: float = float(r["projected_ips"])
		card.theme_type_variation = &"CardUpgrade"
		content_box.add_child(card)

		var v: VBoxContainer = VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		card.add_child(v)

		var top_h: HBoxContainer = HBoxContainer.new()
		top_h.add_theme_constant_override("separation", 6)
		top_h.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(top_h)

		var swatch: ColorRect = ColorRect.new()
		swatch.custom_minimum_size = Vector2(10, 10)
		swatch.color = Color(str(r["color"]))
		top_h.add_child(swatch)

		var name_lbl: Label = Label.new()
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.theme_type_variation = &"LabelTitle"
		name_lbl.text = Localization.tr_key(str(r["name_key"]))
		name_lbl.clip_text = true
		top_h.add_child(name_lbl)

		var val_lbl: Label = Label.new()
		val_lbl.theme_type_variation = &"LabelGainGreen" if ips > 0.01 else &"LabelMuted"
		var pct_i: int = int(roundf(float(r["projected_share"]) * 100.0))
		val_lbl.text = "+%s/s (%d%%)" % [NumberFormatter.format_currency(ips), pct_i]
		top_h.add_child(val_lbl)

		var bar: ProgressBar = ProgressBar.new()
		bar.custom_minimum_size = Vector2(0, 8)
		bar.max_value = 1.0
		bar.value = float(r["projected_share"])
		bar.show_percentage = false
		v.add_child(bar)

		var act_lbl: Label = Label.new()
		act_lbl.theme_type_variation = &"LabelMuted"
		act_lbl.text = Localization.tr_key("fin_run_earned", {
			"val": NumberFormatter.format_currency(float(r["actual_total"]))
		})
		v.add_child(act_lbl)


func _build_land_view() -> void:
	var land_ips: float = EconomyManager.get_map_land_passive_income_per_sec()
	var land_fame: int = EconomyManager.get_map_land_fame_bonus()
	subtitle_label.text = Localization.tr_key("land_panel_subtitle", {
		"ips": NumberFormatter.format_currency(land_ips),
		"fame": land_fame
	})

	for pid: String in EconomyManager.get_map_plot_ids():
		var pdef: Dictionary = EconomyManager.get_map_plot_def(pid)
		var cur_lvl: int = GameState.get_map_land_level(pid)
		var max_lvl: int = EconomyManager.get_map_plot_max_level(pid)
		var can_buy: bool = EconomyManager.can_upgrade_map_plot(pid)

		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.theme_type_variation = &"CardRecommended" if can_buy else &"CardUpgrade"
		content_box.add_child(card)

		var root_v: VBoxContainer = VBoxContainer.new()
		root_v.add_theme_constant_override("separation", 6)
		card.add_child(root_v)

		var top_h: HBoxContainer = HBoxContainer.new()
		top_h.add_theme_constant_override("separation", 8)
		top_h.alignment = BoxContainer.ALIGNMENT_CENTER
		root_v.add_child(top_h)

		var thumb: TextureRect = TextureRect.new()
		thumb.custom_minimum_size = Vector2(54, 42)
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var sp_key: String = "sprite_lv2" if cur_lvl >= 2 else ("sprite_lv1" if cur_lvl == 1 else "sprite_vacant")
		var sp_path: String = str(pdef.get(sp_key, ""))
		if ResourceLoader.exists(sp_path):
			thumb.texture = load(sp_path) as Texture2D
		top_h.add_child(thumb)

		var info_v: VBoxContainer = VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_v.add_theme_constant_override("separation", 2)
		top_h.add_child(info_v)

		var title_row: HBoxContainer = HBoxContainer.new()
		title_row.add_theme_constant_override("separation", 6)
		info_v.add_child(title_row)

		var name_lbl: Label = Label.new()
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.clip_text = true
		name_lbl.theme_type_variation = &"LabelTitle"
		name_lbl.text = Localization.tr_key(str(pdef.get("name_key", pid)))
		title_row.add_child(name_lbl)

		var lvl_lbl: Label = Label.new()
		lvl_lbl.theme_type_variation = &"LabelGoldValue"
		lvl_lbl.text = "Lv.%d/%d" % [cur_lvl, max_lvl]
		title_row.add_child(lvl_lbl)

		var preview_lvl: int = mini(max_lvl, cur_lvl + 1)
		var ldef: Dictionary = EconomyManager.get_map_plot_level_def(pid, preview_lvl)
		var desc_lbl: Label = Label.new()
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.theme_type_variation = &"LabelMuted"
		desc_lbl.text = Localization.tr_key(str(pdef.get("desc_key", "")), {
			"ips": NumberFormatter.format_currency(float(ldef.get("passive_income_per_sec", 0.0)) * EconomyManager.get_global_income_multiplier()),
			"fame": int(ldef.get("fame_bonus", 0)),
			"brand": int(roundf(float(ldef.get("brand_bonus", 0.0)) * 100.0)),
			"pat": int(roundf(float(ldef.get("patience_bonus", 0.0)) * 100.0)),
			"tip": int(roundf(float(ldef.get("tip_bonus", 0.0)) * 100.0)),
			"truck": "%.0f" % ((float(ldef.get("truck_weight_mult", 1.0)) - 1.0) * 100.0)
		})
		info_v.add_child(desc_lbl)

		var btn_buy: Button = Button.new()
		btn_buy.custom_minimum_size = Vector2(0, 44)
		btn_buy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_buy.focus_mode = Control.FOCUS_NONE
		UIFeedbackHelper.wire_tactile_button(btn_buy, 12)
		if cur_lvl >= max_lvl:
			btn_buy.text = Localization.tr_key("btn_maxed")
			btn_buy.theme_type_variation = &"BtnBuyGray"
			btn_buy.disabled = true
		else:
			var cost: float = EconomyManager.get_map_plot_next_cost(pid)
			if can_buy:
				var btn_key: String = "land_btn_buy" if cur_lvl == 0 else "land_btn_upgrade"
				btn_buy.text = Localization.tr_key(btn_key, {"cost": NumberFormatter.format_currency(cost)})
				btn_buy.theme_type_variation = &"BtnBuyGreen"
				btn_buy.disabled = false
			else:
				btn_buy.text = Localization.tr_key("card_missing_btn", {"cost": NumberFormatter.format_currency(maxf(1.0, cost - GameState.money))}).replace("\n", " ")
				btn_buy.theme_type_variation = &"BtnBuyGray"
				btn_buy.disabled = true
			btn_buy.pressed.connect(func() -> void:
				if EconomyManager.buy_or_upgrade_map_plot(pid):
					AudioManager.play_sfx("upgrade", 0.06)
					SaveManager.save_game()
					refresh_all()
			)
		root_v.add_child(btn_buy)
