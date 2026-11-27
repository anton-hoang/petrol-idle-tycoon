extends Node
## Autoload: AudioManager
## Manages pooled SFX playback and looping chiptune BGM with persisted volume/mute settings.

const SFX_POOL_SIZE: int = 8
const SFX_PATHS: Dictionary = {
	"coin": "res://assets/audio/sfx/sfx_coin.wav",
	"pump": "res://assets/audio/sfx/sfx_pump.wav",
	"upgrade": "res://assets/audio/sfx/sfx_upgrade.wav",
	"horn": "res://assets/audio/sfx/sfx_horn.wav",
	"event": "res://assets/audio/sfx/sfx_event.wav",
	"click": "res://assets/audio/sfx/sfx_click.wav",
	"angry": "res://assets/audio/sfx/sfx_angry.wav",
	"prestige": "res://assets/audio/sfx/sfx_prestige.wav"
}
const BGM_PATH: String = "res://assets/audio/music/bgm_stage1.wav"

var _sfx_players: Array[AudioStreamPlayer] = []
var _bgm_player: AudioStreamPlayer = null
var _sfx_cache: Dictionary = {}
var _sfx_index: int = 0
var _sfx_volume: float = 0.85
var _music_volume: float = 0.65
var _sfx_muted: bool = false
var _music_muted: bool = false
var _rush_hour_active: bool = false


func _ready() -> void:
	for i: int in range(SFX_POOL_SIZE):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.name = "SfxPlayer_%d" % i
		add_child(player)
		_sfx_players.append(player)

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.name = "BgmPlayer"
	add_child(_bgm_player)
	_bgm_player.finished.connect(_on_bgm_finished)

	apply_settings_from_state()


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


func start_bgm() -> void:
	if _bgm_player == null:
		return
	if not ResourceLoader.exists(BGM_PATH):
		return
	var stream: AudioStream = load(BGM_PATH) as AudioStream
	if stream == null:
		return
	if _bgm_player.stream != stream:
		_bgm_player.stream = stream
	_update_volumes()
	if not _bgm_player.playing and not _music_muted:
		_bgm_player.play()


func set_rush_hour_mode(active: bool) -> void:
	_rush_hour_active = active
	if _bgm_player != null:
		_bgm_player.pitch_scale = 1.16 if active else 1.0
	_update_volumes()


func _on_bgm_finished() -> void:
	if not _music_muted and _bgm_player != null and _bgm_player.stream != null:
		_bgm_player.play()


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


func _update_volumes() -> void:
	var sfx_db: float = -80.0 if (_sfx_muted or _sfx_volume <= 0.001) else linear_to_db(_sfx_volume)
	for p: AudioStreamPlayer in _sfx_players:
		p.volume_db = sfx_db
	if _bgm_player != null:
		if _music_muted or _music_volume <= 0.001:
			_bgm_player.volume_db = -80.0
			if _bgm_player.playing:
				_bgm_player.stop()
		else:
			var rush_gain: float = 0.72 if _rush_hour_active else 0.55
			_bgm_player.volume_db = linear_to_db(_music_volume * rush_gain)
			if _bgm_player.stream != null and not _bgm_player.playing:
				_bgm_player.play()
