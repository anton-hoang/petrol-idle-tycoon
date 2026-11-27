class_name MissionSystem
extends Node
## Data-driven starter missions and persistent achievements with cash/badge rewards.

var missions: Array[Dictionary] = []
var achievements: Array[Dictionary] = []


func _ready() -> void:
	load_missions()


func load_missions() -> void:
	var doc: Dictionary = DataLoader.load_json("res://data/missions/missions.json")
	missions.clear()
	achievements.clear()
	for m: Variant in (doc.get("missions", []) as Array):
		if typeof(m) == TYPE_DICTIONARY:
			missions.append(m as Dictionary)
	for a: Variant in (doc.get("achievements", []) as Array):
		if typeof(a) == TYPE_DICTIONARY:
			achievements.append(a as Dictionary)


func get_item_status(item: Dictionary) -> Dictionary:
	var mid: String = str(item.get("id", ""))
	var stat_key: String = str(item.get("target_stat", ""))
	var target: float = maxf(1.0, float(item.get("target_value", 1.0)))
	var current: float = GameState.get_stat_value(stat_key)
	var claimed: bool = bool(GameState.claimed_missions.get(mid, false))
	var completed: bool = current >= target
	return {
		"id": mid,
		"current": minf(current, target),
		"target": target,
		"completed": completed,
		"claimed": claimed,
		"can_claim": completed and not claimed
	}


func claim_reward(item_id: String) -> bool:
	var found: Dictionary = {}
	for m: Dictionary in missions:
		if str(m.get("id", "")) == item_id:
			found = m
			break
	if found.is_empty():
		for a: Dictionary in achievements:
			if str(a.get("id", "")) == item_id:
				found = a
				break
	if found.is_empty():
		return false

	var st: Dictionary = get_item_status(found)
	if not bool(st.get("can_claim", false)):
		return false

	GameState.claimed_missions[item_id] = true
	var rtype: String = str(found.get("reward_type", "money"))
	var ramount: float = float(found.get("reward_amount", 0.0))

	if rtype == "badges":
		GameState.add_badges(int(roundf(ramount)))
	else:
		GameState.add_money(ramount, Vector2(160.0, 90.0), "mission", true)
		EventBus.coin_burst_requested.emit(Vector2(160.0, 90.0), 5)

	AudioManager.play_sfx("upgrade", 0.05)
	EventBus.mission_claimed.emit(item_id, rtype, ramount)
	SaveManager.save_game()
	return true


func count_claimable() -> int:
	var c: int = 0
	for m: Dictionary in missions:
		if bool(get_item_status(m).get("can_claim", false)):
			c += 1
	for a: Dictionary in achievements:
		if bool(get_item_status(a).get("can_claim", false)):
			c += 1
	return c
