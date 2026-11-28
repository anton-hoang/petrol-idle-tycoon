class_name PrestigePanel
extends PanelContainer
## Unified Art Bible "Đế Chế / Mở Rộng Thương Hiệu" slide-up sheet:
## Gold-orange strictly for Gold Badge prestige & badge skill buttons, >=44px touch targets,
## dark burgundy skill cards, swipe-down & tap-scene dismiss.

signal close_requested()

var prestige_system: PrestigeSystem = null
var _confirming: bool = false

@onready var handle_area: Control = $VBox/HandleArea
@onready var title_label: Label = $VBox/HeaderRow/TitleLabel
@onready var btn_close: Button = $VBox/HeaderRow/BtnClose
@onready var summary_label: Label = $VBox/Scroll/ContentVBox/SummaryCard/SummaryVBox/SummaryLabel
@onready var warn_label: Label = $VBox/Scroll/ContentVBox/SummaryCard/SummaryVBox/WarnLabel
@onready var btn_prestige: Button = $VBox/Scroll/ContentVBox/SummaryCard/SummaryVBox/PrestigeBtnRow/BtnPrestige
@onready var btn_cancel_confirm: Button = $VBox/Scroll/ContentVBox/SummaryCard/SummaryVBox/PrestigeBtnRow/BtnCancelConfirm
@onready var skills_header: Label = $VBox/Scroll/ContentVBox/SkillsHeader
@onready var branches_container: VBoxContainer = $VBox/Scroll/ContentVBox/BranchesContainer


func _ready() -> void:
	theme = UIThemeHelper.get_pixel_theme()
	for b: Button in [btn_close, btn_prestige, btn_cancel_confirm]:
		UIFeedbackHelper.wire_tactile_button(b, 12)
	UIFeedbackHelper.wire_swipe_to_close(handle_area, self, func() -> void:
		_confirming = false
		close_requested.emit()
	)

	btn_close.pressed.connect(func() -> void:
		_confirming = false
		AudioManager.play_sfx("click", 0.05)
		close_requested.emit()
	)
	btn_prestige.pressed.connect(_on_prestige_pressed)
	btn_cancel_confirm.pressed.connect(func() -> void:
		_confirming = false
		AudioManager.play_sfx("click", 0.05)
		refresh_all()
	)

	EventBus.badges_changed.connect(func(_b: int, _d: int) -> void:
		if visible:
			refresh_all()
	)
	EventBus.prestige_completed.connect(func(_e: int, _t: int) -> void:
		_confirming = false
		refresh_all()
	)
	EventBus.prestige_skill_purchased.connect(func(_sid: String, _lvl: int) -> void:
		if visible:
			refresh_all()
	)
	EventBus.language_changed.connect(func(_l: String) -> void:
		if visible:
			refresh_all()
	)


func bind_system(ps: PrestigeSystem) -> void:
	prestige_system = ps
	refresh_all()


func refresh_all() -> void:
	if prestige_system == null:
		return
	title_label.text = "%s (%d HH)" % [Localization.tr_key("prestige_title"), GameState.gold_badges]
	warn_label.text = Localization.tr_key("prestige_warn")
	skills_header.text = Localization.tr_key("prestige_skills_title")

	var preview: Dictionary = prestige_system.get_prestige_preview()
	var unlocked: bool = bool(preview.get("unlocked", false))
	var badges_earn: int = int(preview.get("badges_to_earn", 0))
	var cur_pct: int = int(preview.get("current_bonus_pct", 0))
	var after_pct: int = int(preview.get("after_bonus_pct", 0))

	if not unlocked:
		summary_label.text = Localization.tr_key("prestige_locked", {
			"req": NumberFormatter.format_currency(float(preview.get("threshold", 1000000.0))),
			"cur": NumberFormatter.format_currency(float(preview.get("run_revenue", 0.0)))
		}) + "\n" + Localization.tr_key("prestige_bonus_now", {"now": cur_pct})
		btn_prestige.disabled = true
		btn_prestige.theme_type_variation = &"BtnBuyGray"
		btn_prestige.text = Localization.tr_key("prestige_btn")
		btn_cancel_confirm.visible = false
	else:
		summary_label.text = "%s\n%s → %s" % [
			Localization.tr_key("prestige_will_earn", {"badges": badges_earn}),
			Localization.tr_key("prestige_bonus_now", {"now": cur_pct}),
			Localization.tr_key("prestige_bonus_after", {"after": after_pct})
		]
		btn_prestige.disabled = false
		if _confirming:
			btn_prestige.text = Localization.tr_key("btn_confirm")
			btn_prestige.theme_type_variation = &"BtnDangerRed"
			btn_cancel_confirm.text = Localization.tr_key("btn_cancel")
			btn_cancel_confirm.visible = true
		else:
			btn_prestige.text = Localization.tr_key("prestige_btn")
			btn_prestige.theme_type_variation = &"BtnGoldAd"
			btn_cancel_confirm.visible = false

	_rebuild_skill_tree()


func _rebuild_skill_tree() -> void:
	for child: Node in branches_container.get_children():
		child.queue_free()

	for br: Dictionary in EconomyManager.skill_branches:
		var br_box: VBoxContainer = VBoxContainer.new()
		br_box.add_theme_constant_override("separation", 6)
		branches_container.add_child(br_box)

		var br_title: Label = Label.new()
		br_title.text = "• %s" % Localization.tr_key(str(br.get("name_key", br.get("id", ""))))
		br_title.theme_type_variation = &"LabelGoldValue"
		br_box.add_child(br_title)

		var nodes: Array = br.get("nodes", []) as Array
		for nd_raw: Variant in nodes:
			if typeof(nd_raw) != TYPE_DICTIONARY:
				continue
			var nd: Dictionary = nd_raw as Dictionary
			var sid: String = str(nd.get("id", ""))
			var cur_lvl: int = GameState.get_skill_level(sid)
			var max_lvl: int = int(nd.get("max_level", 1))
			var check: Dictionary = prestige_system.can_buy_skill(sid)
			var cost: int = prestige_system.get_skill_cost(sid)
			var can_buy: bool = bool(check.get("ok", false))

			var card: PanelContainer = PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.theme_type_variation = &"CardRecommended" if can_buy else &"CardUpgrade"
			br_box.add_child(card)

			var row: HBoxContainer = HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			card.add_child(row)

			var info: VBoxContainer = VBoxContainer.new()
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.add_theme_constant_override("separation", 2)
			row.add_child(info)

			var n_lbl: Label = Label.new()
			n_lbl.text = "%s (%d/%d)" % [Localization.tr_key(str(nd.get("name_key", sid))), cur_lvl, max_lvl]
			n_lbl.clip_text = true
			n_lbl.theme_type_variation = &"LabelTitle"
			info.add_child(n_lbl)

			var d_lbl: Label = Label.new()
			d_lbl.text = Localization.tr_key(str(nd.get("desc_key", "")))
			d_lbl.theme_type_variation = &"LabelMuted"
			d_lbl.clip_text = true
			info.add_child(d_lbl)

			var btn: Button = Button.new()
			btn.custom_minimum_size = Vector2(78, 44)
			btn.focus_mode = Control.FOCUS_NONE
			UIFeedbackHelper.wire_tactile_button(btn, 12)
			if cur_lvl >= max_lvl:
				btn.text = Localization.tr_key("btn_maxed")
				btn.theme_type_variation = &"BtnBuyGray"
				btn.disabled = true
			else:
				btn.text = "%d HH" % cost
				btn.disabled = not can_buy
				btn.theme_type_variation = &"BtnGoldAd" if can_buy else &"BtnBuyGray"
				btn.pressed.connect(func() -> void:
					if prestige_system.buy_skill(sid):
						AudioManager.play_sfx("upgrade", 0.06)
						refresh_all()
				)
			row.add_child(btn)


func _on_prestige_pressed() -> void:
	if prestige_system == null or not prestige_system.can_prestige():
		return
	if not _confirming:
		_confirming = true
		AudioManager.play_sfx("click", 0.05)
		refresh_all()
	else:
		_confirming = false
		prestige_system.execute_prestige()
		refresh_all()
