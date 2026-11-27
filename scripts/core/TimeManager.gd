class_name TimeManager
extends RefCounted
## Handles real wall-clock timestamps, debug time offsets, and day/night cycle state.

var debug_time_offset_sec: float = 0.0
var cycle_duration_sec: float = 180.0
var night_start: float = 0.72
var night_end: float = 0.22
var time_of_day: float = 0.30 # Start in sunny morning


func configure(cycle_sec: float, n_start: float, n_end: float) -> void:
	cycle_duration_sec = maxf(10.0, cycle_sec)
	night_start = n_start
	night_end = n_end


func get_unix_time() -> float:
	return Time.get_unix_time_from_system() + debug_time_offset_sec


func advance_cycle(delta: float) -> void:
	time_of_day = fmod(time_of_day + delta / cycle_duration_sec, 1.0)


func is_night() -> bool:
	if night_start > night_end:
		return time_of_day >= night_start or time_of_day < night_end
	return time_of_day >= night_start and time_of_day < night_end


func get_night_factor() -> float:
	## Smooth 0.0 (day) to 1.0 (deep night) factor for lighting & lamps.
	if time_of_day >= 0.62 and time_of_day < 0.78:
		return clampf((time_of_day - 0.62) / 0.16, 0.0, 1.0)
	if time_of_day >= 0.78 or time_of_day < 0.16:
		return 1.0
	if time_of_day >= 0.16 and time_of_day < 0.30:
		return clampf(1.0 - (time_of_day - 0.16) / 0.14, 0.0, 1.0)
	return 0.0


static func compute_safe_elapsed_seconds(last_saved_unix: float, now_unix: float) -> float:
	## Anti-cheat: if system clock moved backwards, return 0.
	if last_saved_unix <= 0.0:
		return 0.0
	var diff: float = now_unix - last_saved_unix
	if diff < 0.0:
		return 0.0
	return diff
