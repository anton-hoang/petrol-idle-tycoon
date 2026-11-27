class_name AdService
extends Node
## Abstract Ad service interface.
## Replace MockAdService with an AdMob/IronSource adapter without changing game logic.


func is_rewarded_ready(_placement: String) -> bool:
	return false


func show_rewarded_ad(_placement: String, on_complete: Callable) -> void:
	if on_complete.is_valid():
		on_complete.call(false)
