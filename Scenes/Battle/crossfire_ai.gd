extends RefCounted
# A scripted Crossfire opponent. It plays by the same rules as the player and knows no more:
# the last enemy wave, or the next one if one of its ships has scouted it (known_ships()).
#
# A style is a set of numbers, so that a program can tune them later:
#   mix               share of each ship type it wants when it knows nothing
#   counter           how strongly it shifts towards the counters of what it saw (0: never)
#   max_upgrades      income upgrades it wants
#   upgrade_at_fleet  ships it wants before each of these upgrades
#   sells             whether it replaces ships it has too many of
#   passives          passive upgrades it wants, most common ship type first
#   passive_at_fleet  ships it wants before them
#   turrets           turrets it buys in the whole match, once its fleet has turret_at_fleet ships
#   actives           active upgrades it loads for each wave, once its fleet is full

const PrototypeShipData = preload("res://Custom_Ressources/PrototypeShipData.gd")
const CombatSim = preload("res://Scenes/Battle/combat_sim.gd")
const Placement = preload("res://Scenes/Battle/placement.gd")

const STYLES := {
	# Ships first, no investment.
	"Aggressor": {"mix": {"Railgun": 0.4, "Torpedo": 0.2, "Bulwark": 0.4}, "counter": 0.5, "max_upgrades": 0, "upgrade_at_fleet": 10, "sells": false, "passives": 3, "passive_at_fleet": 10, "turrets": 0, "turret_at_fleet": 10, "actives": 2},
	# Invests early, then outspends you.
	"Builder": {"mix": {"Railgun": 0.3, "Torpedo": 0.3, "Bulwark": 0.4}, "counter": 0.5, "max_upgrades": 4, "upgrade_at_fleet": 2, "sells": false, "passives": 3, "passive_at_fleet": 8, "turrets": 2, "turret_at_fleet": 10, "actives": 1},
	# Answers what it sees, and sells what no longer works.
	"Adapter": {"mix": {"Railgun": 0.33, "Torpedo": 0.33, "Bulwark": 0.33}, "counter": 0.6, "max_upgrades": 1, "upgrade_at_fleet": 5, "sells": true, "passives": 3, "passive_at_fleet": 10, "turrets": 1, "turret_at_fleet": 10, "actives": 2}
}
# When it shops, in seconds after a launch. It shops again as soon as it scouts the next wave.
const SHOPPING_TIME := 8.0
# Preferred distances behind the front line: Bulwarks in front, the others behind.
const DEPTHS := {"Bulwark": [0.0, 25.0], "Torpedo": [100.0, 125.0], "Railgun": [150.0, 200.0]}
# Beyond this distance, allies no longer make a place less attractive.
const COMFORT_DISTANCE := 175.0
# How often it looks for a good moment to use an active upgrade, in steps.
const AIM_STEPS := 30
# It only reacts to enemies this close: further away, the player would not see them in the fog either.
const AIM_DISTANCE := 650.0

var is_player: bool
var style: Dictionary
var random := RandomNumberGenerator.new()

var _shopped_wave := -1
var _scouted_wave := -1
var _turrets_bought := 0


func _init(for_player: bool, with_style: Dictionary, random_seed: int) -> void:
	is_player = for_player
	style = with_style
	random.seed = random_seed


# Called at the start of every step.
func act(game) -> void:
	var side = game.player if is_player else game.enemy
	if game.wave != _shopped_wave and (game.wave == 0 or game.time_in_wave() >= SHOPPING_TIME):
		_shopped_wave = game.wave
		_shop(game, side)
	elif side.has_scouted and game.wave != _scouted_wave:
		_scouted_wave = game.wave
		_shop(game, side)
	if game.step_count() % AIM_STEPS == 0:
		_use_actives(game.sim)


# Steps that can be skipped without missing an action. Scouting is watched by the match itself.
func steps_to_next_action(game) -> int:
	var side = game.player if is_player else game.enemy
	if side.has_scouted and game.wave != _scouted_wave:
		return 0
	var steps := 1000000
	if game.sim.ships.any(func(ship): return ship.is_player == is_player and ship.has_active and ship.is_active()):
		steps = posmod(-game.step_count(), AIM_STEPS)
	if game.wave == _shopped_wave:
		return steps
	return mini(steps, int((SHOPPING_TIME - game.time_in_wave()) / CombatSim.FIXED_DT) - 2)


func _shop(game, side) -> void:
	var wanted := wanted_shares(game.known_ships(side))
	while true:
		var upgrades: int = (side.income - game.START_INCOME) / game.INCOME_UPGRADE
		if upgrades < style["max_upgrades"] and side.ships.size() >= style["upgrade_at_fleet"]:
			if not game.buy_income(side):
				return # Saves for it.
			continue
		var passive := _next_passive(side)
		if passive != "":
			if not game.buy_passive(side, passive):
				return
			continue
		if _turrets_bought < style.get("turrets", 0) and side.turrets.size() < game.MAX_TURRETS and side.ships.size() >= style["turret_at_fleet"]:
			if not _buy_turret(game, side):
				return
			continue
		if side.ships.size() < game.MAX_SHIPS:
			if not game.can_buy_ship(side) or not _buy(game, side, _most_missing(side.ships, wanted)):
				break
		elif not _replace(game, side, wanted):
			break
	if style["sells"]:
		_replace(game, side, wanted)
	_form_escorts(game, side)
	if side.ships.size() >= game.MAX_SHIPS:
		_load_actives(game, side)


# The next ship type to upgrade, or "" for none.
func _next_passive(side) -> String:
	if side.passives.size() >= style.get("passives", 0) or side.ships.size() < style["passive_at_fleet"]:
		return ""
	var best := ""
	var most := 0
	for type in PrototypeShipData.SHIP_TYPE_ORDER:
		var count: int = side.ships.filter(func(ship): return ship.type == type).size()
		if type not in side.passives and count > most:
			best = type
			most = count
	return best


func _buy_turret(game, side) -> bool:
	if not game.can_buy_turret(side):
		return false
	var places := []
	for x in range(150, 601, 50):
		for depth in [250, 300, 350]:
			if game.can_place_turret(side, Vector2(x, -depth)):
				places.append(Vector2(x, -depth))
	_turrets_bought += 1
	return game.buy_turret(side, places[random.randi_range(0, places.size() - 1)]) != null


# With Escort shield, puts ships that have no escort right behind Bulwarks that protect nobody.
func _form_escorts(game, side) -> void:
	if "Bulwark" not in side.passives:
		return
	for bulwark in side.ships:
		var pairs: Dictionary = game.escorts(side)
		if bulwark.type != "Bulwark" or pairs.has(bulwark):
			continue
		for ship in side.ships:
			if ship.type != "Bulwark" and ship not in pairs.values():
				if game.move(side, ship, Placement.snap(bulwark.place + Vector2(0.0, 125.0))):
					break


func _load_actives(game, side) -> void:
	while game.count_actives(side) < style.get("actives", 0):
		var free: Array = side.ships.filter(func(ship): return game.can_load_active(side, ship))
		if free.is_empty():
			return
		game.load_active(side, free[random.randi_range(0, free.size() - 1)])


# Fires at the place that touches the most ships: as soon as there are two of them,
# or one if this ship may not get another chance.
func _use_actives(sim) -> void:
	for ship in sim.ships:
		if ship.is_player != is_player or not ship.has_active or not ship.is_active():
			continue
		var stats: Dictionary = PrototypeShipData.ACTIVES[ship.type]
		var is_shield: bool = stats["shape"] == "shield"
		var closest := INF
		var best_aim := Vector2.ZERO
		var most := 0
		for other in sim.ships:
			if other == ship or not other.is_active():
				continue
			if other.is_player != is_player and ship.distance_ahead(other) > 0.0:
				closest = minf(closest, ship.distance_ahead(other))
			if (other.is_player == is_player) != is_shield:
				continue
			if not is_shield and absf(ship.distance_ahead(other)) > AIM_DISTANCE:
				continue
			var aim := Vector2(other.x - ship.x, other.y - ship.y)
			if stats["shape"] == "circle":
				aim.y += other.velocity * stats["delay"]
			var count: int = sim.active_targets(ship, aim).size()
			if count > most:
				most = count
				best_aim = aim
		if is_shield and closest > AIM_DISTANCE:
			continue
		if most >= 2 or (most == 1 and (closest < 250.0 or ship.hp < ship.max_hp)):
			sim.use_active(ship, best_aim)


# The share of each type it wants, given the enemy ships it knows. Adds up to 1.
func wanted_shares(enemy_ships: Array) -> Dictionary:
	var shares := {}
	var total := 0.0
	for type in PrototypeShipData.SHIP_TYPE_ORDER:
		var beaten: String = PrototypeShipData.SHIP_STATS[type]["priority"]
		var good := 0.0
		var bad := 0.0
		for ship in enemy_ships:
			if ship.type == beaten:
				good += 1.0
			elif PrototypeShipData.SHIP_STATS[ship.type]["priority"] == type:
				bad += 1.0
		var count := maxf(1.0, enemy_ships.size())
		shares[type] = maxf(0.0, style["mix"][type] + (style["counter"] * (good - bad) / count))
		total += shares[type]
	for type in shares:
		shares[type] /= total
	return shares


func _most_missing(fleet: Array, wanted: Dictionary) -> String:
	var best := ""
	for type in wanted:
		if best == "" or _excess(fleet, wanted, type) < _excess(fleet, wanted, best):
			best = type
	return best


# How many ships of a type it has beyond what it wants. Negative when some are missing.
func _excess(fleet: Array, wanted: Dictionary, type: String) -> float:
	return fleet.filter(func(ship): return ship.type == type).size() - (wanted[type] * fleet.size())


# Sells one ship it has too many of and buys the type it misses most. At most one per visit unless the fleet is full.
func _replace(game, side, wanted: Dictionary) -> bool:
	var missing := _most_missing(side.ships, wanted)
	if _excess(side.ships, wanted, missing) > -1.0:
		return false
	var sold = null
	for ship in side.ships:
		if sold == null or _excess(side.ships, wanted, ship.type) > _excess(side.ships, wanted, sold.type):
			sold = ship
	if sold == null or sold.type == missing or side.scrap + game.sell_price(sold) < game.SHIP_COST:
		return false
	game.sell(side, sold)
	return _buy(game, side, missing)


func _buy(game, side, type: String) -> bool:
	var place = _find_place(game, side, type)
	return place != null and game.buy(side, type, place) != null


# A free place at a depth that suits the ship, away from its allies. Null when there is none.
func _find_place(game, side, type: String):
	for depths in [DEPTHS[type], range(0, int(Placement.ZONE_DEPTH) + 1, int(Placement.SNAP))]:
		var best = null
		var best_score := -INF
		for depth in depths:
			var x := Placement.EDGE_MARGIN
			while x <= CombatSim.FIELD_WIDTH - Placement.EDGE_MARGIN:
				var place := Placement.snap(Vector2(x, depth))
				x += Placement.SNAP
				if not game.can_place(side, place):
					continue
				var nearest := COMFORT_DISTANCE
				for ship in side.ships:
					nearest = minf(nearest, ship.place.distance_to(place))
				var score := nearest + random.randf_range(0.0, 40.0)
				if score > best_score:
					best = place
					best_score = score
		if best != null:
			return best
	return null
