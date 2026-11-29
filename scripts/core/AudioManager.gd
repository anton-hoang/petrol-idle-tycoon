extends Node
## Autoload: AudioManager
## Manages pooled SFX playback and dynamic 3-track looping BGM with smooth crossfading:
##   - "main"   (bgm_main.mp3):   Upbeat sunny daytime station theme
##   - "rain"   (bgm_rain.mp3):   Cozy piano lo-fi theme during Rainstorm events
##   - "sunset" (bgm_sunset.mp3): Warm golden-hour/evening chillout theme at dusk & night

const SFX_POOL_SIZE: int = 8
const SFX_PATHS: Dictionary = {
	"coin": "res://assets/audio/sfx/sfx_coin.wav",
	"pump": "res://assets/audio/sfx/sfx_pump.wav",
	"upgrade": "res://assets/audio/sfx/sfx_upgrade.wav",
	"horn": "res://assets/audio/sfx/sfx_horn.wav",
	"event": "res://assets/audio/sfx/sfx_event.wav",
	"click": "res://assets/audio/sfx/sfx_click.wav",
	"angry": "res://assets/audio/sfx/sfx_angry.wav",
	"prestige": "res://assets/audio/sfx/sfx_prestige.wav",
	"wash_spray": "res://assets/audio/sfx/sfx_wash_spray.wav",
	"wrench": "res://assets/audio/sfx/sfx_wrench.wav",
	"door_chime": "res://assets/audio/sfx/sfx_door_chime.wav",
	"hammer": "res://assets/audio/sfx/sfx_hammer.wav"
}
const RAIN_AMBIENCE_PATH: String = "res://assets/audio/sfx/sfx_rain_ambience.wav"
const BGM_PATHS: Dictionary = {
	"main": "res://assets/audio/music/bgm_main.mp3",
	"rain": "res://assets/audio/music/bgm_rain.mp3",
	"sunset": "res://assets/audio/music/bgm_sunset.mp3"
}
const BGM_FALLBACK_PATH: String = "res://assets/audio/music/bgm_stage1.wav"
const BGM_CROSSFADE_SEC: float = 1.8
const SUNSET_NIGHT_FACTOR_THRESHOLD: float = 0.18

var _sfx_players: Array[AudioStreamPlayer] = []
var _rain_ambience_player: AudioStreamPlayer = null
var _rain_ambience_active: bool = false
var _rain_tween: Tween = null
var _sfx_last_played_ms: Dictionary = {} # sfx_name -> int msec
var _bgm_channels: Array[AudioStreamPlayer] = []
var _active_bgm_idx: int = 0
var _current_bgm_key: String = ""
var _bgm_started: bool = false
var _bgm_cache: Dictionary = {}
var _sfx_cache: Dictionary = {}
var _sfx_index: int = 0
var _sfx_volume: float = 0.85
var _music_volume: float = 0.65
var _sfx_muted: bool = false
var _music_muted: bool = false
var _rush_hour_active: bool = false
var _crossfade_tween: Tween = null


func _ready() -> void:
	for i: int in range(SFX_POOL_SIZE):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.name = "SfxPlayer_%d" % i
		add_child(player)
		_sfx_players.append(player)

	for ch: int in range(2):
		var bgm_p: AudioStreamPlayer = AudioStreamPlayer.new()
		bgm_p.name = "BgmPlayer_%d" % ch
		add_child(bgm_p)
		bgm_p.finished.connect(_on_bgm_channel_finished.bind(ch))
		_bgm_channels.append(bgm_p)

	_rain_ambience_player = AudioStreamPlayer.new()
	_rain_ambience_player.name = "RainAmbiencePlayer"
	_rain_ambience_player.finished.connect(func() -> void:
		if _rain_ambience_active and not _sfx_muted and _sfx_volume > 0.001:
			_rain_ambience_player.play()
	)
	add_child(_rain_ambience_player)

	if EventBus != null:
		EventBus.event_started.connect(_on_event_started)
		EventBus.event_ended.connect(_on_event_ended)
		EventBus.day_night_updated.connect(_on_day_night_updated)
		EventBus.game_loaded.connect(func(_ok: bool) -> void:
			apply_settings_from_state()
			if _bgm_started:
				_sync_dynamic_bgm(true)
		)

	apply_settings_from_state()


static func compute_target_bgm_key(active_event_id: String, night_factor: float) -> String:
	## Track priority:
	##   1. Rainstorm event -> "rain"
	##   2. Sunset / Dusk / Night (night_factor >= 0.18) -> "sunset"
	##   3. Sunny daytime -> "main"
	if active_event_id == "rainstorm":
		return "rain"
	if night_factor >= SUNSET_NIGHT_FACTOR_THRESHOLD:
		return "sunset"
	return "main"


func get_current_bgm_key() -> String:
	return _current_bgm_key


func apply_settings_from_state() -> void:
	if GameState != null:
		_sfx_volume = GameState.sfx_volume
		_music_volume = GameState.music_volume
		_sfx_muted = GameState.sfx_muted
		_music_muted = GameState.music_muted
	_update_volumes()


func set_sfx_volume(vol: float) -> void:
	_sfx_volume = clampf(vol, 0.0, 1.0)
	if GameState != null:
		GameState.sfx_volume = _sfx_volume
	_update_volumes()


func set_music_volume(vol: float) -> void:
	_music_volume = clampf(vol, 0.0, 1.0)
	if GameState != null:
		GameState.music_volume = _music_volume
	_update_volumes()


func set_sfx_muted(muted: bool) -> void:
	_sfx_muted = muted
	if GameState != null:
		GameState.sfx_muted = muted
	_update_volumes()


func set_music_muted(muted: bool) -> void:
	_music_muted = muted
	if GameState != null:
		GameState.music_muted = muted
	_update_volumes()


func play_sfx(sfx_name: String, pitch_variation: float = 0.06) -> void:
	if _sfx_muted or _sfx_volume <= 0.001:
		return
	var stream: AudioStream = _load_sfx(sfx_name)
	if stream == null or _sfx_players.is_empty():
		return
	var player: AudioStreamPlayer = _sfx_players[_sfx_index]
	_sfx_index = (_sfx_index + 1) % _sfx_players.size()
	player.stream = stream
	player.volume_db = linear_to_db(maxf(0.0001, _sfx_volume))
	player.pitch_scale = randf_range(1.0 - pitch_variation, 1.0 + pitch_variation)
	player.play()


func play_sfx_throttled(sfx_name: String, min_interval_sec: float = 1.5, pitch_variation: float = 0.05) -> void:
	var now_ms: int = Time.get_ticks_msec()
	var last_ms: int = int(_sfx_last_played_ms.get(sfx_name, -999999))
	if float(now_ms - last_ms) < min_interval_sec * 1000.0:
		return
	_sfx_last_played_ms[sfx_name] = now_ms
	play_sfx(sfx_name, pitch_variation)


func set_rain_ambience(active: bool) -> void:
	_rain_ambience_active = active
	if _rain_ambience_player == null:
		return
	if _rain_tween != null and _rain_tween.is_valid():
		_rain_tween.kill()
	if not active or _sfx_muted or _sfx_volume <= 0.001:
		if _rain_ambience_player.playing:
			_rain_tween = create_tween()
			_rain_tween.tween_property(_rain_ambience_player, "volume_db", -46.0, 1.0)
			_rain_tween.tween_callback(func() -> void:
				if is_instance_valid(_rain_ambience_player) and not _rain_ambience_active:
					_rain_ambience_player.stop()
			)
		return
	if _rain_ambience_player.stream == null and ResourceLoader.exists(RAIN_AMBIENCE_PATH):
		var rs: AudioStream = load(RAIN_AMBIENCE_PATH) as AudioStream
		if rs is AudioStreamWAV:
			(rs as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		_rain_ambience_player.stream = rs
	if _rain_ambience_player.stream == null:
		return
	var target_db: float = linear_to_db(maxf(0.0001, _sfx_volume * 0.42))
	if not _rain_ambience_player.playing:
		_rain_ambience_player.volume_db = -42.0
		_rain_ambience_player.play()
	_rain_tween = create_tween()
	_rain_tween.tween_property(_rain_ambience_player, "volume_db", target_db, 1.2)


func start_bgm() -> void:
	if _bgm_channels.is_empty():
		return
	_bgm_started = true
	_sync_dynamic_bgm(false)


func switch_bgm(track_key: String, crossfade: bool = true) -> void:
	if _bgm_channels.size() < 2:
		return
	var stream: AudioStream = _load_bgm(track_key)
	if stream == null:
		return
	var active_p: AudioStreamPlayer = _bgm_channels[_active_bgm_idx]
	if _current_bgm_key == track_key and active_p.stream == stream:
		if not _music_muted and _music_volume > 0.001 and not active_p.playing:
			active_p.volume_db = _get_target_bgm_db()
			active_p.play()
		return

	_current_bgm_key = track_key
	var target_db: float = _get_target_bgm_db()
	var target_pitch: float = _get_target_bgm_pitch()

	if _crossfade_tween != null and _crossfade_tween.is_valid():
		_crossfade_tween.kill()

	# Immediate switch on first start or while muted
	if not crossfade or not active_p.playing or _music_muted or _music_volume <= 0.001:
		var other_p: AudioStreamPlayer = _bgm_channels[1 - _active_bgm_idx]
		other_p.stop()
		active_p.stream = stream
		active_p.pitch_scale = target_pitch
		active_p.volume_db = target_db
		if not _music_muted and _music_volume > 0.001:
			active_p.play()
		return

	# Smooth dual-channel crossfade from active_p -> next_p
	var prev_p: AudioStreamPlayer = active_p
	var next_idx: int = 1 - _active_bgm_idx
	var next_p: AudioStreamPlayer = _bgm_channels[next_idx]
	_active_bgm_idx = next_idx

	next_p.stop()
	next_p.stream = stream
	next_p.pitch_scale = target_pitch
	next_p.volume_db = -42.0
	next_p.play()

	_crossfade_tween = create_tween().set_parallel(true)
	_crossfade_tween.tween_property(next_p, "volume_db", target_db, BGM_CROSSFADE_SEC).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_crossfade_tween.tween_property(prev_p, "volume_db", -48.0, BGM_CROSSFADE_SEC).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_crossfade_tween.chain().tween_callback(func() -> void:
		if is_instance_valid(prev_p):
			prev_p.stop()
	)


func set_rush_hour_mode(active: bool) -> void:
	_rush_hour_active = active
	var pitch: float = _get_target_bgm_pitch()
	for ch: AudioStreamPlayer in _bgm_channels:
		ch.pitch_scale = pitch
	_update_volumes()


func _sync_dynamic_bgm(crossfade: bool) -> void:
	var active_evt: String = GameState.active_event_id if GameState != null else ""
	var nf: float = GameState.time_manager.get_night_factor() if GameState != null else 0.0
	var target_key: String = compute_target_bgm_key(active_evt, nf)
	if target_key != _current_bgm_key or not _bgm_channels[_active_bgm_idx].playing:
		switch_bgm(target_key, crossfade)


func _on_event_started(event_id: String, _dur: float) -> void:
	if event_id == "rainstorm":
		set_rain_ambience(true)
		if _bgm_started:
			switch_bgm("rain", true)


func _on_event_ended(event_id: String) -> void:
	if event_id == "rainstorm":
		set_rain_ambience(false)
		if _bgm_started:
			_sync_dynamic_bgm(true)


func _on_day_night_updated(_tod: float, _is_night: bool) -> void:
	if not _bgm_started:
		return
	var active_evt: String = GameState.active_event_id if GameState != null else ""
	var nf: float = GameState.time_manager.get_night_factor() if GameState != null else 0.0
	var target_key: String = compute_target_bgm_key(active_evt, nf)
	if target_key != _current_bgm_key:
		switch_bgm(target_key, true)


func _on_bgm_channel_finished(channel_idx: int) -> void:
	if channel_idx != _active_bgm_idx or _music_muted or _music_volume <= 0.001:
		return
	var ch: AudioStreamPlayer = _bgm_channels[channel_idx]
	if ch != null and ch.stream != null:
		ch.play()


func _load_bgm(track_key: String) -> AudioStream:
	if _bgm_cache.has(track_key):
		return _bgm_cache[track_key] as AudioStream
	var path: String = str(BGM_PATHS.get(track_key, BGM_FALLBACK_PATH))
	if not ResourceLoader.exists(path):
		path = BGM_FALLBACK_PATH
	if not ResourceLoader.exists(path):
		return null
	var res: AudioStream = load(path) as AudioStream
	if res is AudioStreamMP3:
		(res as AudioStreamMP3).loop = true
	if res != null:
		_bgm_cache[track_key] = res
	return res


func _load_sfx(sfx_name: String) -> AudioStream:
	if _sfx_cache.has(sfx_name):
		return _sfx_cache[sfx_name] as AudioStream
	var path: String = str(SFX_PATHS.get(sfx_name, ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var res: AudioStream = load(path) as AudioStream
	if res != null:
		_sfx_cache[sfx_name] = res
	return res


func _get_target_bgm_pitch() -> float:
	if _rush_hour_active and _current_bgm_key == "main":
		return 1.12
	if _rush_hour_active:
		return 1.06
	return 1.0


func _get_target_bgm_db() -> float:
	if _music_muted or _music_volume <= 0.001:
		return -80.0
	var rush_gain: float = 0.72 if _rush_hour_active else 0.58
	return linear_to_db(maxf(0.0001, _music_volume * rush_gain))


func _update_volumes() -> void:
	var sfx_db: float = -80.0 if (_sfx_muted or _sfx_volume <= 0.001) else linear_to_db(_sfx_volume)
	for p: AudioStreamPlayer in _sfx_players:
		p.volume_db = sfx_db
	if _rain_ambience_player != null:
		if _sfx_muted or _sfx_volume <= 0.001:
			_rain_ambience_player.stop()
		elif _rain_ambience_active:
			_rain_ambience_player.volume_db = linear_to_db(maxf(0.0001, _sfx_volume * 0.42))
			if not _rain_ambience_player.playing and _rain_ambience_player.stream != null:
				_rain_ambience_player.play()

	if _bgm_channels.is_empty():
		return
	var active_p: AudioStreamPlayer = _bgm_channels[_active_bgm_idx]
	var inactive_p: AudioStreamPlayer = _bgm_channels[1 - _active_bgm_idx]
	if _music_muted or _music_volume <= 0.001:
		if _crossfade_tween != null and _crossfade_tween.is_valid():
			_crossfade_tween.kill()
		for ch: AudioStreamPlayer in _bgm_channels:
			ch.volume_db = -80.0
			if ch.playing:
				ch.stop()
	else:
		var target_db: float = _get_target_bgm_db()
		if _crossfade_tween == null or not _crossfade_tween.is_valid():
			active_p.volume_db = target_db
			inactive_p.volume_db = -80.0
		if _bgm_started and not active_p.playing:
			if active_p.stream == null:
				_sync_dynamic_bgm(false)
			else:
				active_p.volume_db = target_db
				active_p.play()
