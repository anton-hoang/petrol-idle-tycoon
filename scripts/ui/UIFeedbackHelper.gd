class_name UIFeedbackHelper
extends RefCounted
## Shared tactile feel helpers: button squash/sink tween, gentle haptic feedback,
## money/number pop flash, and smooth slide animations.


static func wire_tactile_button(btn: BaseButton, haptic_ms: int = 12) -> void:
	if btn == null or btn.has_meta("_tactile_wired"):
		return
	btn.set_meta("_tactile_wired", true)
	btn.pivot_offset = btn.size * 0.5
	btn.resized.connect(func() -> void:
		btn.pivot_offset = btn.size * 0.5
	)
	btn.button_down.connect(func() -> void:
		if btn.disabled:
			return
		btn.pivot_offset = btn.size * 0.5
		var tw: Tween = btn.create_tween()
		tw.tween_property(btn, "scale", Vector2(0.94, 0.92), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		trigger_haptic(haptic_ms)
	)
	btn.button_up.connect(func() -> void:
		var tw: Tween = btn.create_tween()
		tw.tween_property(btn, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	btn.mouse_exited.connect(func() -> void:
		if btn.scale != Vector2.ONE:
			var tw: Tween = btn.create_tween()
			tw.tween_property(btn, "scale", Vector2.ONE, 0.08)
	)


static func pop_label(lbl: Control, flash_color: Color = Color("#ffe066")) -> void:
	if lbl == null or not is_instance_valid(lbl):
		return
	lbl.pivot_offset = lbl.size * 0.5
	var base_mod: Color = Color.WHITE
	var tw: Tween = lbl.create_tween().set_parallel(true)
	tw.tween_property(lbl, "scale", Vector2(1.12, 1.12), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate", flash_color, 0.08)
	tw.chain().set_parallel(true)
	tw.tween_property(lbl, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate", base_mod, 0.18)


static func trigger_haptic(duration_ms: int = 14) -> void:
	if OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios"):
		Input.vibrate_handheld(maxi(8, duration_ms))


static func animate_sheet_open(panel: Control) -> void:
	if panel == null or not is_instance_valid(panel):
		return
	if not panel.has_meta("_base_offset_top"):
		panel.set_meta("_base_offset_top", panel.offset_top)
		panel.set_meta("_base_offset_bottom", panel.offset_bottom)
	var base_top: float = float(panel.get_meta("_base_offset_top"))
	var base_bot: float = float(panel.get_meta("_base_offset_bottom"))
	if panel.has_meta("_sheet_tween"):
		var old_tw: Tween = panel.get_meta("_sheet_tween") as Tween
		if old_tw != null and old_tw.is_valid():
			old_tw.kill()
	panel.visible = true
	panel.offset_top = base_top + 36.0
	panel.offset_bottom = base_bot + 36.0
	panel.modulate.a = 0.0
	var tw: Tween = panel.create_tween().set_parallel(true)
	panel.set_meta("_sheet_tween", tw)
	tw.tween_property(panel, "offset_top", base_top, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "offset_bottom", base_bot, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "modulate:a", 1.0, 0.16)


static func animate_sheet_close(panel: Control, on_done: Callable = Callable()) -> void:
	if panel == null or not is_instance_valid(panel) or not panel.visible:
		if on_done.is_valid():
			on_done.call()
		return
	var base_top: float = float(panel.get_meta("_base_offset_top", panel.offset_top))
	var base_bot: float = float(panel.get_meta("_base_offset_bottom", panel.offset_bottom))
	if panel.has_meta("_sheet_tween"):
		var old_tw: Tween = panel.get_meta("_sheet_tween") as Tween
		if old_tw != null and old_tw.is_valid():
			old_tw.kill()
	var tw: Tween = panel.create_tween().set_parallel(true)
	panel.set_meta("_sheet_tween", tw)
	tw.tween_property(panel, "offset_top", base_top + 32.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(panel, "offset_bottom", base_bot + 32.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(panel, "modulate:a", 0.0, 0.14)
	tw.chain().tween_callback(func() -> void:
		panel.visible = false
		panel.offset_top = base_top
		panel.offset_bottom = base_bot
		panel.modulate.a = 1.0
		if on_done.is_valid():
			on_done.call()
	)


static func wire_swipe_to_close(handle: Control, sheet: Control, on_close: Callable) -> void:
	## Lets players drag a sheet's top handle downward (>36px) to dismiss it smoothly.
	if handle == null or sheet == null or handle.has_meta("_swipe_wired"):
		return
	handle.set_meta("_swipe_wired", true)
	var state: Dictionary = {"dragging": false, "drag_dy": 0.0, "base_top": 0.0, "base_bot": 0.0}
	handle.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			var st: InputEventScreenTouch = event as InputEventScreenTouch
			if st.index == 0:
				if st.pressed:
					state["dragging"] = true
					state["drag_dy"] = 0.0
					state["base_top"] = float(sheet.get_meta("_base_offset_top", sheet.offset_top))
					state["base_bot"] = float(sheet.get_meta("_base_offset_bottom", sheet.offset_bottom))
				elif bool(state["dragging"]):
					_finish_swipe(sheet, state, on_close)
		elif event is InputEventScreenDrag and bool(state["dragging"]):
			var sd: InputEventScreenDrag = event as InputEventScreenDrag
			if sd.index == 0:
				state["drag_dy"] = maxf(0.0, float(state["drag_dy"]) + sd.relative.y)
				sheet.offset_top = float(state["base_top"]) + float(state["drag_dy"])
				sheet.offset_bottom = float(state["base_bot"]) + float(state["drag_dy"])
		elif event is InputEventMouseButton:
			var mb: InputEventMouseButton = event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					state["dragging"] = true
					state["drag_dy"] = 0.0
					state["base_top"] = float(sheet.get_meta("_base_offset_top", sheet.offset_top))
					state["base_bot"] = float(sheet.get_meta("_base_offset_bottom", sheet.offset_bottom))
				elif bool(state["dragging"]):
					_finish_swipe(sheet, state, on_close)
		elif event is InputEventMouseMotion and bool(state["dragging"]):
			var mm: InputEventMouseMotion = event as InputEventMouseMotion
			state["drag_dy"] = maxf(0.0, float(state["drag_dy"]) + mm.relative.y)
			sheet.offset_top = float(state["base_top"]) + float(state["drag_dy"])
			sheet.offset_bottom = float(state["base_bot"]) + float(state["drag_dy"])
	)


static func _finish_swipe(sheet: Control, state: Dictionary, on_close: Callable) -> void:
	state["dragging"] = false
	var dy: float = float(state["drag_dy"])
	var bt: float = float(state["base_top"])
	var bb: float = float(state["base_bot"])
	if dy >= 36.0:
		animate_sheet_close(sheet, on_close)
	else:
		var tw: Tween = sheet.create_tween().set_parallel(true)
		tw.tween_property(sheet, "offset_top", bt, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(sheet, "offset_bottom", bb, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
