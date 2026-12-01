class_name ToastBanner
extends Control
## Crisp non-blocking top Toast notification docked cleanly right below HUD:
## - Colored left pixel accent stripe + dark burgundy card
## - Bold title + concise buff/effect detail line
## - Smooth slide-in/fade-out, auto-queues up to 3 messages, tap to dismiss early.

const MAX_QUEUE: int = 3
const SHOW_DURATION_SEC: float = 2.8

var _queue: Array[Dictionary] = []
var _is_showing: bool = false
var _hold_timer: float = 0.0
var _base_top_y: float = 92.0
var _tween: Tween = null

var _card: PanelContainer = null
var _accent_bar: ColorRect = null
var _title_lbl: Label = null
var _detail_lbl: Label = null


func _ready() -> void:
	theme = UIThemeHelper.get_pixel_theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	anchor_left = 0.03
	anchor_right = 0.78
	offset_left = 0.0
	offset_right = 0.0
	z_index = 120
	_build_ui()
	_recompute_top_y()
	visible = false

	if EventBus != null:
		EventBus.ui_toast_requested.connect(show_toast)
	get_viewport().size_changed.connect(_recompute_top_y)


func _build_ui() -> void:
	_card = PanelContainer.new()
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.theme_type_variation = &"CardUpgrade"
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_card.gui_input.connect(func(ev: InputEvent) -> void:
		if (ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed) or (ev is InputEventScreenTouch and (ev as InputEventScreenTouch).pressed):
			_dismiss_current()
	)
	add_child(_card)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(hb)

	_accent_bar = ColorRect.new()
	_accent_bar.custom_minimum_size = Vector2(5.0, 32.0)
	_accent_bar.color = Color("#ffe066")
	_accent_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(_accent_bar)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 1)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(vb)

	_title_lbl = Label.new()
	_title_lbl.theme_type_variation = &"LabelTitle"
	_title_lbl.clip_text = true
	_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_title_lbl)

	_detail_lbl = Label.new()
	_detail_lbl.theme_type_variation = &"LabelMuted"
	_detail_lbl.clip_text = true
	_detail_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_detail_lbl)


func _recompute_top_y() -> void:
	var insets: Dictionary = UIThemeHelper.get_safe_area_insets(get_viewport())
	_base_top_y = 90.0 + float(int(insets.get("top", 4)))
	if not _is_showing:
		offset_top = _base_top_y
		offset_bottom = _base_top_y + 46.0


func show_toast(title: String, detail: String = "", accent_color: Color = Color("#ffe066")) -> void:
	if title.is_empty():
		return
	var item: Dictionary = {"title": title, "detail": detail, "color": accent_color}
	if _is_showing:
		# Replace duplicate title in queue or append up to MAX_QUEUE
		for i: int in range(_queue.size()):
			if str(_queue[i].get("title", "")) == title:
				_queue[i] = item
				return
		if _queue.size() >= MAX_QUEUE:
			_queue.pop_front()
		_queue.append(item)
		return
	_display_item(item)


func _display_item(item: Dictionary) -> void:
	_is_showing = true
	_hold_timer = SHOW_DURATION_SEC
	var col: Color = item.get("color", Color("#ffe066")) as Color
	var detail: String = str(item.get("detail", ""))
	_accent_bar.color = col
	_title_lbl.text = str(item.get("title", ""))
	_title_lbl.add_theme_color_override("font_color", col.lerp(Color.WHITE, 0.35))
	_detail_lbl.visible = not detail.is_empty()
	_detail_lbl.text = detail

	var h: float = 48.0 if not detail.is_empty() else 34.0
	if _tween != null and _tween.is_valid():
		_tween.kill()
	visible = true
	modulate.a = 0.0
	offset_top = _base_top_y - 14.0
	offset_bottom = offset_top + h
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "offset_top", _base_top_y, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "offset_bottom", _base_top_y + h, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "modulate:a", 1.0, 0.16)


func _process(delta: float) -> void:
	if not _is_showing:
		return
	_hold_timer -= delta
	if _hold_timer <= 0.0:
		_dismiss_current()


func _dismiss_current() -> void:
	if not _is_showing:
		return
	_is_showing = false
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var h: float = offset_bottom - offset_top
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "offset_top", _base_top_y - 12.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(self, "offset_bottom", _base_top_y - 12.0 + h, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(self, "modulate:a", 0.0, 0.14)
	_tween.chain().tween_callback(func() -> void:
		visible = false
		if not _queue.is_empty():
			var nxt: Dictionary = _queue.pop_front() as Dictionary
			_display_item(nxt)
	)
