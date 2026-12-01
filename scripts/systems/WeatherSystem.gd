class_name WeatherSystem
extends Node
## Dynamic Weather System coupled with TimeManager's day/night cycle:
##   sunny -> rain (day) or storm (night/heavy) -> after_rain (muddy car wash boom!) -> sunny
## Rain/Storm boosts Mini-Mart & Seating income (sheltering guests), while After-Rain
## surges muddy cars into the Car Wash bay at x2.2 fee and 2x spawn speed!

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	if EventBus != null:
		EventBus.event_started.connect(_on_event_started)
		EventBus.game_loaded.connect(_on_game_loaded)
	if GameState != null:
		if not (GameState.current_weather in ["sunny", "rain", "storm", "after_rain"]):
			GameState.current_weather = "sunny"
		if GameState.weather_remaining_sec <= 1.0:
			GameState.weather_remaining_sec = 75.0
	call_deferred("_emit_current_weather")


func _process(delta: float) -> void:
	if GameState == null:
		return
	GameState.weather_remaining_sec -= delta
	if GameState.weather_remaining_sec <= 0.0:
		_advance_next_weather()


func set_weather(weather_id: String, duration_sec: float = -1.0, silent: bool = false) -> void:
	if GameState == null:
		return
	var target: String = weather_id if weather_id in ["sunny", "rain", "storm", "after_rain"] else "sunny"
	var prev: String = GameState.current_weather
	GameState.current_weather = target
	GameState.weather_remaining_sec = duration_sec if duration_sec > 0.0 else _roll_duration(target)
	if EventBus != null:
		EventBus.weather_changed.emit(target, GameState.weather_remaining_sec)
		if not silent and prev != target:
			_emit_weather_toast(target)


func _advance_next_weather() -> void:
	var cur: String = GameState.current_weather
	var nxt: String = "sunny"
	match cur:
		"sunny":
			var is_night: bool = GameState.time_manager != null and GameState.time_manager.is_night()
			var storm_chance: float = 0.62 if is_night else 0.24
			nxt = "storm" if _rng.randf() < storm_chance else "rain"
		"rain", "storm":
			# Always reward the player with an After-Rain muddy car wash boom!
			nxt = "after_rain"
		"after_rain":
			nxt = "sunny"
		_:
			nxt = "sunny"
	set_weather(nxt, _roll_duration(nxt), false)


func _roll_duration(weather_id: String) -> float:
	match weather_id:
		"rain":
			return _rng.randf_range(42.0, 58.0)
		"storm":
			return _rng.randf_range(34.0, 48.0)
		"after_rain":
			return _rng.randf_range(40.0, 52.0)
		_:
			return _rng.randf_range(65.0, 92.0)


func _emit_current_weather() -> void:
	if GameState != null and EventBus != null:
		EventBus.weather_changed.emit(GameState.current_weather, GameState.weather_remaining_sec)


func _emit_weather_toast(weather_id: String) -> void:
	if EventBus == null or Localization == null or EconomyManager == null:
		return
	var info: Dictionary = EconomyManager.get_weather_info(weather_id)
	var title: String = Localization.tr_key(str(info.get("name_key", "weather_sunny")))
	var eff: String = Localization.tr_key(str(info.get("effect_key", "weather_sunny_effect")))
	var col: Color = info.get("color", Color("#ffe066")) as Color
	EventBus.floating_text_requested.emit("%s: %s" % [title, eff], Vector2(288.0, 126.0), col)


func _on_event_started(event_id: String, duration_sec: float) -> void:
	if event_id == "rainstorm":
		set_weather("storm", maxf(25.0, duration_sec), true)


func _on_game_loaded(_ok: bool) -> void:
	_emit_current_weather()
