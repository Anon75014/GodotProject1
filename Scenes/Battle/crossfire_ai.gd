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

const PrototypeShipData = preload("res://Custom_Ressources/PrototypeShipData.gd")
const CombatSim = preload("res://Scenes/Battle/combat_sim.gd")
const Placement = preload("res://Scenes/Battle/placement.gd")

const STYLES := {
	# Ships first, no investment.
	"Aggressor": {"mix": {"Railgun": 0.4, "Torpedo": 0.2, "Bulwark": 0.4}, "counter": 0.5, "max_upgrades": 0, "upgrade_at_fleet": 10, "sells": false},
	# Invests early, then outspends you.
	"Builder": {"mix": {"Railgun": 0.3, "Torpedo": 0.3, "Bulwark": 0.4}, "counter": 0.5, "max_upgrades": 4, "upgrade_at_fleet": 2, "sells": false},
	# Answers what it sees, and sells what no longer works.
	"Adapter": {"mix": {"Railgun": 0.33, "Torpedo": 0.33, "Bulwark": 0.33}, "counter": 0.6, "max_upgrades": 1, "upgrade_at_fleet": 5, "sells": true}
}
# When it shops, in seconds after a launch. It shops again as soon as it scouts the next wave.
const SHOPPING_TIME := 8.0
# Preferred distances behind the front line: Bulwarks in front, the others behind.
const DEPTHS := {"Bulwark": [0.0, 25.0], "Torpedo": [100.0, 125.0], "Railgun": [150.0, 200.0]}
# Beyond this distance, allies no longer make a place less attractive.
const COMFORT_DISTANCE := 175.0

var is_player: bool
var style: Dictionary
var random := RandomNumberGenerator.new()

var _shopped_wave := -1
var _scouted_wave := -1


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


# Steps that can be skipped without missing an action. Scouting is watched by the match itself.
func steps_to_next_action(game) -> int:
	var side = game.player if is_player else game.enemy
	if side.has_scouted and game.wave != _scouted_wave:
		return 0
	if game.wave == _shopped_wave:
		return 1000000
	return int((SHOPPING_TIME - game.time_in_wave()) / CombatSim.FIXED_DT) - 2


func _shop(game, side) -> void:
	var wanted := wanted_shares(game.known_ships(side))
	while true:
		var upgrades: int = (side.income - game.START_INCOME) / game.INCOME_UPGRADE
		if upgrades < style["max_upgrades"] and side.ships.size() >= style["upgrade_at_fleet"]:
			if not game.buy_income(side):
				return # Saves for it.
			continue
		if side.ships.size() < game.MAX_SHIPS:
			if not game.can_buy_ship(side) or not _buy(game, side, _most_missing(side.ships, wanted)):
				break
		elif not _replace(game, side, wanted):
			break
	if style["sells"]:
		_replace(game, side, wanted)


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
