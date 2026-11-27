class_name DebugPanel
extends PanelContainer
## Mobile-portrait QA & Developer Debug Panel: add money, fast-forward time, trigger events,
## spawn stress-test vehicle wave, unlock Manager, or reset save.

signal close_requested()
signal add_money_requested(amount: float)
signal simulate_offline_requested(hours: float)
signal trigger_event_requested(event_id: String)
signal stress_spawn_requested(count: int)
signal unlock_manager_requested()
signal reset_save_requested()

@onready var header_ribbon: PanelContainer = $VBox/HeaderRibbon
@onready var title_label: Label = $VBox/HeaderRibbon/Header/TitleLabel
@onready var btn_close: Button = $VBox/HeaderRibbon/Header/BtnClose
@onready var btn_add_10k: Button = $VBox/Grid/BtnAdd10k
@onready var btn_add_1m: Button = $VBox/Grid/BtnAdd1m
@onready var btn_ff_1h: Button = $VBox/Grid/BtnFf1h
@onready var btn_ff_8h: Button = $VBox/Grid/BtnFf8h
@onready var btn_evt_oil: Button = $VBox/Grid/BtnEvtOil
@onready var btn_evt_rain: Button = $VBox/Grid/BtnEvtRain
@onready var btn_evt_vip: Button = $VBox/Grid/BtnEvtVip
@onready var btn_evt_insp: Button = $VBox/Grid/BtnEvtInsp
@onready var btn_stress: Button = $VBox/Grid/BtnStress
@onready var btn_mgr: Button = $VBox/Grid/BtnMgr
@onready var btn_empty: Button = $VBox/Grid/BtnEmpty
@onready var btn_reset: Button = $VBox/Grid/BtnReset
@onready var fps_label: Label = $VBox/FpsLabel


func _ready() -> void:
	theme = UIThemeHelper.get_pixel_theme()
	UIThemeHelper.style_ribbon_header(header_ribbon)
	UIThemeHelper.style_button_variant(btn_close, "red")
	UIThemeHelper.style_button_variant(btn_reset, "red")
	UIThemeHelper.style_button_variant(btn_add_1m, "gold")

	btn_close.pressed.connect(func() -> void: close_requested.emit())
	btn_add_10k.pressed.connect(func() -> void: add_money_requested.emit(10000.0))
	btn_add_1m.pressed.connect(func() -> void: add_money_requested.emit(1000000.0))
	btn_ff_1h.pressed.connect(func() -> void: simulate_offline_requested.emit(1.0))
	btn_ff_8h.pressed.connect(func() -> void: simulate_offline_requested.emit(8.0))
	btn_evt_oil.pressed.connect(func() -> void: trigger_event_requested.emit("oil_crisis"))
	btn_evt_rain.pressed.connect(func() -> void: trigger_event_requested.emit("rainstorm"))
	btn_evt_vip.pressed.connect(func() -> void: trigger_event_requested.emit("vip_visit"))
	btn_evt_insp.pressed.connect(func() -> void: trigger_event_requested.emit("inspector"))
	btn_empty.pressed.connect(func() -> void:
		GameState.fuel_liters = 0.0
		EventBus.fuel_changed.emit(0.0, EconomyManager.get_tank_capacity())
		EventBus.fuel_empty.emit()
	)
	btn_stress.pressed.connect(func() -> void: stress_spawn_requested.emit(15))
	btn_mgr.pressed.connect(func() -> void: unlock_manager_requested.emit())
	btn_reset.pressed.connect(func() -> void: reset_save_requested.emit())


func _process(_delta: float) -> void:
	if visible:
		fps_label.text = "FPS: %d | Rev: %s | HH: %d" % [
			Engine.get_frames_per_second(),
			NumberFormatter.format_currency(GameState.run_revenue),
			GameState.gold_badges
		]
