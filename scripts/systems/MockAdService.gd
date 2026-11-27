class_name MockAdService
extends AdService
## Mock rewarded ad implementation with a 2-second simulated playback overlay.

signal mock_ad_started(placement: String, duration_sec: float)
signal mock_ad_tick(remaining_sec: float)
signal mock_ad_finished(placement: String, rewarded: bool)

const MOCK_AD_DURATION_SEC: float = 2.0

var _is_playing: bool = false
var _remaining: float = 0.0
var _active_placement: String = ""
var _pending_callback: Callable = Callable()


func is_rewarded_ready(_placement: String) -> bool:
	return not _is_playing


func show_rewarded_ad(placement: String, on_complete: Callable) -> void:
	if _is_playing:
		return
	_is_playing = true
	_active_placement = placement
	_remaining = MOCK_AD_DURATION_SEC
	_pending_callback = on_complete
	mock_ad_started.emit(placement, MOCK_AD_DURATION_SEC)


func _process(delta: float) -> void:
	if not _is_playing:
		return
	_remaining -= delta
	mock_ad_tick.emit(maxf(0.0, _remaining))
	if _remaining <= 0.0:
		_is_playing = false
		var cb: Callable = _pending_callback
		var pl: String = _active_placement
		_pending_callback = Callable()
		_active_placement = ""
		mock_ad_finished.emit(pl, true)
		if cb.is_valid():
			cb.call(true)
