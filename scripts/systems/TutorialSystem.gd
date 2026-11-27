class_name TutorialSystem
extends Node
## Short 4-step beginner onboarding tutorial leading the player to their first upgrade.

const TOTAL_STEPS: int = 4

var overlay: Control = null


func initialize(tut_overlay: Control) -> void:
	overlay = tut_overlay
	EventBus.cash_collected.connect(_on_cash_collected)
	EventBus.upgrade_purchased.connect(_on_upgrade_purchased)
	refresh_tutorial()


func refresh_tutorial() -> void:
	if overlay == null:
		return
	if GameState.tutorial_completed or GameState.tutorial_step >= TOTAL_STEPS:
		GameState.tutorial_completed = true
		overlay.visible = false
		return
	overlay.visible = true
	if overlay.has_method("show_step"):
		overlay.call("show_step", GameState.tutorial_step)
	EventBus.tutorial_step_changed.emit(GameState.tutorial_step)


func advance_step() -> void:
	if GameState.tutorial_completed:
		return
	GameState.tutorial_step += 1
	if GameState.tutorial_step >= TOTAL_STEPS:
		GameState.tutorial_completed = true
		SaveManager.save_game()
	refresh_tutorial()


func _on_cash_collected(_amount: float, _pos: Vector2) -> void:
	if not GameState.tutorial_completed and GameState.tutorial_step <= 1:
		GameState.tutorial_step = 2
		refresh_tutorial()


func _on_upgrade_purchased(_id: String, _lvl: int, _added: int, _cost: float) -> void:
	if not GameState.tutorial_completed and GameState.tutorial_step <= 2:
		GameState.tutorial_step = 3
		refresh_tutorial()
