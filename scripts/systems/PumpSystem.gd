class_name PumpSystem
extends Node
## Manages all fuel pumps, unlocking bays on upgrade, automatic fuel tanker dispatch,
## and emergency fuel refills.

var pumps: Array[Pump] = []
var tanker: TankerTruck = null
var _check_timer: float = 0.0


func initialize(pump_nodes: Array[Pump], tanker_node: TankerTruck) -> void:
	pumps = pump_nodes
	tanker = tanker_node
	refresh_pumps()
	EventBus.upgrade_purchased.connect(_on_upgrade_purchased)
	EventBus.staff_updated.connect(_on_staff_updated)
	EventBus.prestige_completed.connect(_on_prestige_completed)


func refresh_pumps() -> void:
	var unlocked_count: int = maxi(1, GameState.get_upgrade_level("pump_count"))
	var attendant_lvl: int = GameState.get_upgrade_level("attendants")
	for i: int in range(pumps.size()):
		var p: Pump = pumps[i]
		p.pump_index = i
		p.set_unlocked(i < unlocked_count)
		# Level 1 unlocks attendant for pump 1, level 2 for pump 2, etc. (or all pumps once lvl >= unlocked)
		p.has_attendant = attendant_lvl > i


func get_free_pump() -> Pump:
	for p: Pump in pumps:
		if p.is_free():
			return p
	return null


func _process(delta: float) -> void:
	_check_timer += delta
	if _check_timer >= 0.5:
		_check_timer = 0.0
		_check_auto_tanker()


func _check_auto_tanker() -> void:
	if tanker == null or tanker.is_busy():
		return
	var max_cap: float = EconomyManager.get_tank_capacity()
	var threshold: float = float(EconomyManager.economy_config.get("base_tanker_threshold", 0.25))
	if GameState.fuel_liters <= max_cap * threshold:
		var refill_l: float = minf(EconomyManager.get_tanker_refill_liters(), max_cap - GameState.fuel_liters)
		if refill_l <= 1.0:
			return
		var cost: float = EconomyManager.get_restock_cost(refill_l, false)
		if GameState.spend_money(cost):
			tanker.dispatch_delivery(refill_l, cost, EconomyManager.get_tanker_delivery_time())
		elif GameState.fuel_liters <= 0.01 and GameState.has_manager():
			# Manager auto-orders affordable partial batch so station never stalls forever
			var partial_l: float = minf(25.0, max_cap)
			var partial_cost: float = EconomyManager.get_restock_cost(partial_l, false)
			if GameState.money >= partial_cost and GameState.spend_money(partial_cost):
				tanker.dispatch_delivery(partial_l, partial_cost, EconomyManager.get_tanker_delivery_time())


func dispatch_manual_tanker_order() -> bool:
	## Player-initiated fuel restock from the HUD FuelPopup (uses exact same cost/batch math).
	if tanker == null or tanker.is_busy():
		return false
	var max_cap: float = EconomyManager.get_tank_capacity()
	var refill_l: float = minf(EconomyManager.get_tanker_refill_liters(), maxf(0.0, max_cap - GameState.fuel_liters))
	if refill_l <= 2.0:
		return false
	var cost: float = EconomyManager.get_restock_cost(refill_l, false)
	if not GameState.spend_money(cost):
		return false
	tanker.dispatch_delivery(refill_l, cost, EconomyManager.get_tanker_delivery_time())
	return true


func trigger_emergency_refill(free_from_ad: bool = false) -> bool:
	var max_cap: float = EconomyManager.get_tank_capacity()
	var emerg_ratio: float = float(EconomyManager.economy_config.get("emergency_refill_ratio", 0.35))
	var refill_l: float = maxf(20.0, max_cap * emerg_ratio)
	var cost: float = 0.0 if free_from_ad else EconomyManager.get_restock_cost(refill_l, true)

	if not free_from_ad:
		if GameState.money >= cost:
			GameState.spend_money(cost)
		else:
			# Anti-softlock rescue batch if player has 0 cash and 0 fuel
			refill_l = float(EconomyManager.economy_config.get("emergency_rescue_liters", 20.0))
			GameState.force_deduct_money(GameState.money * 0.5)

	GameState.add_fuel(refill_l, cost)
	EventBus.floating_text_requested.emit(
		"+%dL!" % int(roundf(refill_l)),
		Vector2(58.0, 92.0),
		Color("#63d4a3")
	)
	AudioManager.play_sfx("upgrade", 0.05)
	return true


func _on_upgrade_purchased(_id: String, _lvl: int, _added: int, _cost: float) -> void:
	refresh_pumps()


func _on_staff_updated() -> void:
	refresh_pumps()


func _on_prestige_completed(_earned: int, _total: int) -> void:
	refresh_pumps()
