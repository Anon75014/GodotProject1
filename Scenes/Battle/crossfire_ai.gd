extends RefCounted
# A scripted opponent for skirmishes. It plays by the same rules as the player, without active weapons, and
# knows no more: the last enemy wave, or the next one if one of its ships has scouted it (known_ships()).
#
# A style is a set of numbers, so that a program can tune them later. Those marked * can be left out:
#   mix               share of each ship type it wants when it knows nothing
#   main_share *      instead of mix: the share of one main type, picked at random. The others share the rest
#   main_waves *      waves before it picks another main type
#   grouped *         puts its ships close together, in one area picked at random, instead of spreading them
#   max_ships *       the most ships it ever has, on top of the fleet limit of each wave
#   patience *        with a full fleet, waves between two replaced ships. The new ship takes the same place
#   moves *           ships it moves in each wave, towards the ships they counter among those it knows
#   counter           how strongly it shifts towards the counters of what it saw (0: never)
#   sells             whether it replaces ships it has too many of
#   passives *        passive upgrades it wants, most common ship type first. None in skirmishes
#   passive_at_fleet  ships it wants before them
#   turrets           turrets it buys in the whole match, once its fleet has turret_at_fleet ships
#   turrets_first *   whether it buys turrets before passive upgrades
#   actives *         active weapons it loads for each wave, with scrap that no later ship needs. Only for a
#                     simulated player: the match refuses them to opponents

const PrototypeShipData = preload("res://Custom_Ressources/PrototypeShipData.gd")
const CombatSim = preload("res://Scenes/Battle/combat_sim.gd")
const Placement = preload("res://Scenes/Battle/placement.gd")

const STYLES := {
	# For a new player: a few ships, mostly of one type, close together. It ignores the player and changes slowly.
	"Easy": {"main_share": 0.75, "main_waves": 4, "grouped": true, "max_ships": 6, "patience": 2, "counter": 0.0, "sells": false, "turrets": 0, "turret_at_fleet": 10},
	# Answers what it sees, with new ships and by moving some of the others.
	"Normal": {"mix": {"Railgun": 0.33, "Torpedo": 0.33, "Bulwark": 0.33}, "counter": 0.5, "sells": false, "moves": 2, "turrets": 0, "turret_at_fleet": 10},
	# Ships only.
	"Aggressor": {"mix": {"Railgun": 0.4, "Torpedo": 0.2, "Bulwark": 0.4}, "counter": 0.5, "sells": false, "turrets": 0, "turret_at_fleet": 10},
	# Protects its base with Sentries, once its fleet is full.
	"Defender": {"mix": {"Railgun": 0.4, "Torpedo": 0.2, "Bulwark": 0.4}, "counter": 0.5, "sells": false, "turrets": 2, "turret_at_fleet": 10},
	# Answers what it sees, and sells what no longer works.
	"Adapter": {"mix": {"Railgun": 0.33, "Torpedo": 0.33, "Bulwark": 0.33}, "counter": 0.6, "sells": true, "turrets": 1, "turret_at_fleet": 10}
}
# Preferred distances behind the front line: Bulwarks in front, the others behind.
const DEPTHS := {"Bulwark": [0.0, 25.0], "Torpedo": [100.0, 125.0], "Railgun": [150.0, 200.0]}
# Beyond this distance, allies no longer make a place less attractive.
const COMFORT_DISTANCE := 175.0
# For a grouped fleet: where the middle of the group can be, from the left edge.
const GROUP_PLACES := [200.0, 375.0, 550.0]
# A Bulwark fires sideways, so it aims to pass this far beside its target. The others go straight at it.
const PASSING_DISTANCE := 100.0
# A ship faces a target when it is at most this far from that column. It then has no reason to move.
const FACING_DISTANCE := 25.0
# How often it looks for a good moment to use an active upgrade, in steps.
const AIM_STEPS := 30
# It only reacts to enemies this close: further away, the player would not see them in the fog either.
const AIM_DISTANCE := 650.0

var is_player: bool
var style: Dictionary
var random := RandomNumberGenerator.new()

var _seen: Array = [] # The enemy ships it knows of when it shops.
var _shopped_wave := -1
var _scouted_wave := -1
var _turrets_bought := 0
var _main_type := "" # For styles with a main type.
var _group_place := 0.0 # For grouped styles.
var _last_replaced := 0 # The wave after which a patient style last replaced a ship.


func _init(for_player: bool, with_style: Dictionary, random_seed: int) -> void:
	is_player = for_player
	style = with_style
	random.seed = random_seed
	if style.has("main_share"):
		_main_type = PrototypeShipData.SHIP_TYPE_ORDER[random.randi_range(0, 2)]
	if style.get("grouped", false):
		_group_place = GROUP_PLACES[random.randi_range(0, GROUP_PLACES.size() - 1)]


# It shops when a fight is over, and as soon as it scouts the next wave.
func _wants_to_shop(game) -> bool:
	if game.wave != _shopped_wave and game.is_wave_over():
		return true
	return (game.player if is_player else game.enemy).has_scouted and game.wave != _scouted_wave


# Called at the start of every step, before anyone acts.
func look(game) -> void:
	if _wants_to_shop(game):
		_seen = game.known_ships(game.player if is_player else game.enemy).duplicate()


# Called at the start of every step.
func act(game) -> void:
	var side = game.player if is_player else game.enemy
	if _wants_to_shop(game):
		if game.is_wave_over():
			_shopped_wave = game.wave
		if side.has_scouted:
			_scouted_wave = game.wave
		_shop(game, side)
	if game.step_count() % AIM_STEPS == 0:
		_use_actives(game.sim)


# Steps that can be skipped without missing an action. Scouting is watched by the match itself.
func steps_to_next_action(game) -> int:
	if _wants_to_shop(game):
		return 0
	if game.sim.ships.any(func(ship): return ship.is_player == is_player and ship.has_active and ship.is_active()):
		return posmod(-game.step_count(), AIM_STEPS)
	return 1000000


func _shop(game, side) -> void:
	if style.has("main_waves") and game.is_wave_over() and game.wave > 0 and game.wave % int(style["main_waves"]) == 0:
		var others := PrototypeShipData.SHIP_TYPE_ORDER.filter(func(type): return type != _main_type)
		_main_type = others[random.randi_range(0, others.size() - 1)]
	var wanted := wanted_shares(_seen)
	var most_ships: int = style.get("max_ships", game.MAX_SHIPS)
	while true:
		var wants_turret: bool = _turrets_bought < style.get("turrets", 0) and side.turrets.size() < game.MAX_TURRETS and side.ships.size() >= style["turret_at_fleet"]
		var passive := _next_passive(side)
		if passive != "" and not (wants_turret and style.get("turrets_first", false)):
			if not game.buy_passive(side, passive):
				return
			continue
		if wants_turret:
			if not _buy_turret(game, side):
				return
			continue
		if side.ships.size() < most_ships:
			if not game.can_buy_ship(side) or not _buy(game, side, _most_missing(side.ships, wanted)):
				break
		elif style.has("patience"):
			if game.is_wave_over() and game.wave - _last_replaced >= style["patience"] and _replace(game, side, wanted, true):
				_last_replaced = game.wave
			break
		elif not _replace(game, side, wanted):
			break
	if style["sells"]:
		_replace(game, side, wanted)
	if game.is_wave_over(): # Only once per wave, and after the income of the fight.
		_move_towards_targets(game, side)
		_load_actives(game, side)
	_form_escorts(game, side)


# The next ship type to upgrade, or "" for none.
func _next_passive(side) -> String:
	if side.passives.size() >= style.get("passives", 0) or side.ships.size() < style.get("passive_at_fleet", 0):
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


# Moves ships towards the ones they counter, among those it knows, starting with the one that gains the most.
# Each goes to a target that the fewest ships of its type face, and keeps about the same depth. A ship stays
# when it already faces a target, unless another ship faces it too and some other target has nobody.
func _move_towards_targets(game, side) -> void:
	for i in range(style.get("moves", 0)):
		var best_ship = null
		var best_place = null
		var best_gain := FACING_DISTANCE
		for ship in side.ships:
			var targets := _seen.filter(func(other): return other.type == PrototypeShipData.SHIP_STATS[ship.type]["priority"])
			if targets.is_empty():
				continue
			var hunters := func(target): return side.ships.filter(func(other): return other.type == ship.type and _miss(ship.type, other.place.x, target.place.x) <= FACING_DISTANCE).size()
			var fewest: int = targets.map(hunters).min()
			var faced := targets.filter(func(target): return _miss(ship.type, ship.place.x, target.place.x) <= FACING_DISTANCE)
			if faced.any(func(target): return fewest > 0 or hunters.call(target) == 1):
				continue
			for target in targets.filter(func(other): return hunters.call(other) == fewest):
				var place = _place_near(game, side, ship, target)
				if place == null:
					continue
				var gain := _miss(ship.type, ship.place.x, target.place.x) - _miss(ship.type, place.x, target.place.x)
				if gain > best_gain:
					best_ship = ship
					best_place = place
					best_gain = gain
		if best_ship == null:
			return
		game.move(side, best_ship, best_place)


# How far a ship is, sideways, from the best column to attack a target.
func _miss(type: String, x: float, target_x: float) -> float:
	var distance := absf(x - target_x)
	return absf(distance - PASSING_DISTANCE) if type == "Bulwark" else distance


# The free place closest to the best column to attack a target, without changing depth much. Null when none is free.
func _place_near(game, side, ship, target):
	var best = null
	var best_score := INF
	for depth in range(0, int(Placement.ZONE_DEPTH) + 1, int(Placement.SNAP)):
		var x := Placement.EDGE_MARGIN
		while x <= CombatSim.FIELD_WIDTH - Placement.EDGE_MARGIN:
			var place := Vector2(x, depth)
			x += Placement.SNAP
			var score := _miss(ship.type, place.x, target.place.x) + absf(depth - ship.place.y)
			if score < best_score and game.can_place(side, place, ship):
				best = place
				best_score = score
	return best


# What must stay in the bank so that every later wave can reach its fleet limit.
func _scrap_for_later_ships(game, side) -> int:
	var most := 0
	var received := 0
	for next in range(game.wave + 2, game.fleet_limits.size() + 1):
		received += game.income_after(next - 1)
		most = maxi(most, ((game.fleet_limit(next) - side.ships.size()) * game.SHIP_COST) - received)
	return most


func _load_actives(game, side) -> void:
	if style.get("actives", 0) == 0 or side.ships.size() < game.fleet_limit():
		return
	var keep := _scrap_for_later_ships(game, side)
	while game.count_actives(side) < style["actives"]:
		var free: Array = side.ships.filter(func(ship): return game.can_load_active(side, ship) and side.scrap - game.ACTIVE_COSTS[ship.type] >= keep)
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
		shares[type] = maxf(0.0, _usual_share(type) + (style["counter"] * (good - bad) / count))
		total += shares[type]
	for type in shares:
		shares[type] /= total
	return shares


# What it wants when it knows nothing.
func _usual_share(type: String) -> float:
	if _main_type == "":
		return style["mix"][type]
	return style["main_share"] if type == _main_type else (1.0 - style["main_share"]) * 0.5


func _most_missing(fleet: Array, wanted: Dictionary) -> String:
	var best := ""
	for type in wanted:
		if best == "" or _excess(fleet, wanted, type) < _excess(fleet, wanted, best):
			best = type
	return best


# How many ships of a type it has beyond what it wants. Negative when some are missing.
func _excess(fleet: Array, wanted: Dictionary, type: String) -> float:
	return fleet.filter(func(ship): return ship.type == type).size() - (wanted[type] * fleet.size())


# Sells one ship it has too many of and buys the type it misses most, in the same place if asked to.
# At most one per visit unless the fleet is full.
func _replace(game, side, wanted: Dictionary, same_place := false) -> bool:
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
	return game.buy(side, missing, sold.place) != null if same_place else _buy(game, side, missing)


func _buy(game, side, type: String) -> bool:
	var place = _find_place(game, side, type)
	return place != null and game.buy(side, type, place) != null


# A free place at a depth that suits the ship, away from its allies. Null when there is none.
func _find_place(game, side, type: String):
	if style.get("grouped", false):
		return _find_group_place(game, side, type)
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


# The free place closest to the middle of the group, at about the depth that suits the ship.
func _find_group_place(game, side, type: String):
	var middle := Vector2(_group_place, DEPTHS[type][0])
	var best = null
	for depth in range(0, int(Placement.ZONE_DEPTH) + 1, int(Placement.SNAP)):
		var x := Placement.EDGE_MARGIN
		while x <= CombatSim.FIELD_WIDTH - Placement.EDGE_MARGIN:
			var place := Vector2(x, depth)
			x += Placement.SNAP
			if game.can_place(side, place) and (best == null or place.distance_to(middle) < best.distance_to(middle)):
				best = place
	return best
