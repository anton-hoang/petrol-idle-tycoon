class_name FamePopup
extends Control
## Compact non-fullscreen Reputation ("Độ Nổi Tiếng") breakdown popup below HUD.
## Shows current star rank, progress toward next tier, live customer traffic/VIP/tip bonuses,
## and a quick CTA to open Upgrades.

signal close_requested()

var _tween: Tween = null
var _base_top_y: float = 88.0

@onready var title_label: Label = $PopupMargin/PopupPanel/VBox/HeaderRow/TitleLabel
@onready var btn_close: Button = $PopupMargin/PopupPanel/VBox/HeaderRow/BtnClose
@onready var rank_label: Label = $PopupMargin/PopupPanel/VBox/RankLabel
@onready var next_label: Label = $PopupMargin/PopupPanel/VBox/NextLabel
@onready var progress_bar: ProgressBar = $PopupMargin/PopupPanel/VBox/ProgressBar
@onready var stats_label: Label = $PopupMargin/PopupPanel/VBox/StatsLabel
@onready var tip_label: Label = $PopupMargin/PopupPanel/VBox/TipLabel
@onready var btn_open_upgrades: Button = $PopupMargin/PopupPanel/VBox/BtnOpenUpgrades


func _ready() -> void:
	theme = UIThemeHelper.get_pixel_theme()
	UIFeedbackHelper.wire_tactile_button(btn_close, 10)
	UIFeedbackHelper.wire_tactile_button(btn_open_upgrades, 12)

	btn_close.pressed.connect(close_popup)
	btn_open_upgrades.pressed.connect(func() -> void:
		close_popup()
		EventBus.ui_tab_selected.emit("upgrades")
	)

	EventBus.reputation_changed.connect(func(_s: int, _t: int, _lu: bool) -> void:
		if visible:
			refresh_ui()
	)
	EventBus.ui_scene_tapped.connect(func() -> void:
		if visible:
			close_popup()
	)
	EventBus.language_changed.connect(func(_l: String) -> void:
		if visible:
			refresh_ui()
	)
	get_viewport().size_changed.connect(_apply_safe_offset)
	_apply_safe_offset()


func open_popup() -> void:
	_apply_safe_offset()
	refresh_ui()
	visible = true
	if _tween != null and _tween.is_valid():
		_tween.kill()
	modulate.a = 0.0
	offset_top = _base_top_y - 18.0
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "offset_top", _base_top_y, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "modulate:a", 1.0, 0.16)


func close_popup() -> void:
	if not visible:
		return
	AudioManager.play_sfx("click", 0.05)
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "offset_top", _base_top_y - 14.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(self, "modulate:a", 0.0, 0.14)
	_tween.chain().tween_callback(func() -> void:
		visible = false
		close_requested.emit()
	)


func refresh_ui() -> void:
	var info: Dictionary = EconomyManager.get_reputation_info()
	var score: int = int(info.get("score", 0))
	var tier_idx: int = int(info.get("tier_index", 0))
	var stars: int = int(info.get("stars", 1))
	var tname: String = Localization.tr_key(str(info.get("name_key", "fame_tier_0")))
	var is_max: bool = bool(info.get("is_max_tier", false))

	var star_str: String = "★".repeat(clampi(stars, 1, 5))
	title_label.text = Localization.tr_key("fame_popup_title")
	rank_label.text = "%s  %s" % [star_str, Localization.tr_key("fame_popup_rank", {"tier": tname, "score": score})]

	if is_max:
		next_label.text = Localization.tr_key("fame_popup_max")
		progress_bar.value = 1.0
	else:
		var next_def: Dictionary = EconomyManager.REPUTATION_TIERS[mini(tier_idx + 1, EconomyManager.REPUTATION_TIERS.size() - 1)]
		var next_name: String = Localization.tr_key(str(next_def.get("name_key", "fame_tier_1")))
		next_label.text = Localization.tr_key("fame_popup_next", {
			"next_tier": next_name,
			"cur": score,
			"target": int(info.get("next_min", 20))
		})
		progress_bar.value = float(info.get("progress_ratio", 0.0))

	stats_label.text = Localization.tr_key("fame_popup_stats", {
		"spawn": "%.2f" % float(info.get("spawn_mult", 0.42)),
		"ped": int(info.get("pedestrians", 2)),
		"vip": "%.2f" % float(info.get("vip_mult", 0.30)),
		"tip": int(roundf(float(info.get("tip_bonus", 0.0)) * 100.0))
	})
	tip_label.text = Localization.tr_key("fame_popup_tip")
	btn_open_upgrades.text = Localization.tr_key("fame_popup_btn_upgrade")


func _apply_safe_offset() -> void:
	var insets: Dictionary = UIThemeHelper.get_safe_area_insets(get_viewport())
	_base_top_y = 86.0 + float(int(insets.get("top", 4)))
	if visible:
		offset_top = _base_top_y
