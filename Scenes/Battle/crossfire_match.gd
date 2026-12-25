extends RefCounted
# One skirmish (called Crossfire in the code): waves, bases, scrap, shop and scouting. No nodes, no graphics, no randomness.
# The combat itself is CombatSim, unchanged. The game and the simulations must both use this file.
#
# Both sides play by the same rules, except that only the player has active weapons. The player's screen and
# the scripted enemies call the same functions: buy(), sell(), move(), load_active(), buy_turret() and
# sim.use_active(). Passive upgrades (buy_passive()) are kept for the campaign: skirmishes do not sell them.

const PrototypeShipData = preload("res://Custom_Ressources/PrototypeShipData.gd")
const CombatSim = preload("res://Scenes/Battle/combat_sim.gd")
const Placement = preload("res://Scenes/Battle/placement.gd")

# Between two launches, on the clock of the match. Every fight is over before that. In the game, the clock
# stops once the fight is over, until the player starts the next wave (see skip_to_launch).
const WAVE_INTERVAL := 25.0
const MAX_WAVES := 24
const MAX_TIME := MAX_WAVES * WAVE_INTERVAL
const BASE_HP := 200.0
# Damage to a base: this share of the ship's full HP and explosives, times its share of HP left.
const BASE_DAMAGE_RATE := 0.12
# Between the two front lines. Longer than in Battle test, but too far for any weapon: fights are the same.
const FRONT_DISTANCE := 1400.0
# A base stands in front of its side's front line. Enemy ships hit it at this distance from the line.
const BASE_DISTANCE := 100.0
# A ship this close to the enemy front line reveals the enemy base and next wave.
const SCOUT_DISTANCE := 500.0

# The largest fleet for each wave. The last number is for all later waves.
const FLEET_LIMITS := [2, 3, 4, 6, 8, 10]
const MAX_SHIPS := 10
const SHIP_COST := 100
const START_SCRAP := 300
# Scrap received when a fight is over, the same for both sides and for any fleet.
const FIRST_INCOME := 160
const INCOME_RISE := 10 # Added after each later fight.
# Share of the price given back for a ship that has already fought.
const REFUND := 0.7
const PASSIVE_COST := 200
const ACTIVE_COSTS := {"Railgun": 75, "Torpedo": 100, "Bulwark": 50} # By ship type. The same for the second one in a wave.
const MAX_ACTIVES := 2 # Per wave.
const TURRET_COST := 150
const TURRET_BOUNTY := 75 # Paid to the opponent when it is destroyed.
const MAX_TURRETS := 2
# Where turrets go: how far in front of their own front line, in units.
const TURRET_DEPTHS := Vector2(200.0, 400.0)
# An enemy turret is hidden until a ship or a turret is this close to it.
const TURRET_SIGHT := 800.0

enum Result { NONE, PLAYER, ENEMY, DRAW }


# A ship in a fleet. It launches again with every wave.
class OwnedShip:
	var type: String
	var place: Vector2
	var is_new := true # Bought since the last wave: selling it gives back the full price.
	var has_active := false # Its active upgrade is ready for the next wave.


# Appears with the next wave, then stays until destroyed.
class Turret:
	var place: Vector2 # Like ships, so y is negative: in front of the front line.
	var ship: CombatSim.Ship # Null until it has appeared.
	var is_seen := false # By the opponent.


class Fleet:
	var is_player: bool
	var scrap := START_SCRAP
	var base_hp := BASE_HP
	var ships: Array[OwnedShip] = []
	var passives: Array[String] = [] # The ship types with their passive upgrade.
	var last_passives: Array[String] = [] # Those of the last wave. The opponent knows them.
	var turrets: Array[Turret] = []
	var last_wave: Array[OwnedShip] = [] # Copies of the ships of the last wave. The opponent saw them.
	# True once one of its ships has come close to the opposing base during this wave.
	# Until the next launch, this side then sees the opponent's next wave.
	var has_scouted := false


# A ship that reached the opposing base.
class BaseHit:
	var ship: CombatSim.Ship
	var damage: float


var sim := CombatSim.new()
var player := Fleet.new()
var enemy := Fleet.new()
# Scripted opponents (crossfire_ai.gd). Each one acts at the start of every step.
var controllers: Array = []

var fleet_limits: Array = FLEET_LIMITS # Tests and simulations can replace it.
var wave := 0 # Waves launched so far.
var result := Result.NONE

# What happened during the last step, for the display.
var launched: Array[CombatSim.Ship] = []
var base_hits: Array[BaseHit] = []
var destroyed_turrets: Array[Turret] = []

var _steps := 0
var _paid_wave := 0 # The last wave that has paid its income.
var _wave_steps := roundi(WAVE_INTERVAL / CombatSim.FIXED_DT)
var _arrived := {} # Ids of the ships that already hit a base.


func _init() -> void:
	player.is_player = true
	sim.front_distance = FRONT_DISTANCE
	sim.exit_depth = -BASE_DISTANCE


func opponent(side: Fleet) -> Fleet:
	return enemy if side.is_player else player


func time() -> float:
	return _steps * CombatSim.FIXED_DT


# --- Shop ---

func can_place(side: Fleet, place: Vector2, moved: OwnedShip = null) -> bool:
	var others := side.ships.filter(func(ship): return ship != moved).map(func(ship): return ship.place)
	return Placement.is_far_enough(place, others)


# The most ships a side can have in a wave. By default in the next one, which is the one being prepared.
func fleet_limit(for_wave := wave + 1) -> int:
	return fleet_limits[clampi(for_wave - 1, 0, fleet_limits.size() - 1)]


func can_buy_ship(side: Fleet) -> bool:
	return side.scrap >= SHIP_COST and side.ships.size() < fleet_limit()


# Returns the new ship, or null if it is not possible.
func buy(side: Fleet, type: String, place: Vector2) -> OwnedShip:
	if not can_buy_ship(side) or not can_place(side, place):
		return null
	side.scrap -= SHIP_COST
	var ship := OwnedShip.new()
	ship.type = type
	ship.place = place
	side.ships.append(ship)
	return ship


func sell_price(ship: OwnedShip) -> int:
	return SHIP_COST if ship.is_new else roundi(SHIP_COST * REFUND)


func sell(side: Fleet, ship: OwnedShip) -> void:
	unload_active(side, ship)
	side.scrap += sell_price(ship)
	side.ships.erase(ship)


func move(side: Fleet, ship: OwnedShip, place: Vector2) -> bool:
	if not can_place(side, place, ship):
		return false
	ship.place = place
	return true


# Paid to each side when the fight of this wave is over.
static func income_after(for_wave: int) -> int:
	return FIRST_INCOME + (INCOME_RISE * (for_wave - 1))


# What the current fight will pay. Between waves: what the next one will pay.
func income() -> int:
	return income_after(wave + 1 if is_wave_over() else wave)


func can_buy_passive(side: Fleet, type: String) -> bool:
	return side.scrap >= PASSIVE_COST and type not in side.passives


func buy_passive(side: Fleet, type: String) -> bool:
	if not can_buy_passive(side, type):
		return false
	side.scrap -= PASSIVE_COST
	side.passives.append(type)
	return true


func count_actives(side: Fleet) -> int:
	return side.ships.filter(func(ship): return ship.has_active).size()


func can_load_active(side: Fleet, ship: OwnedShip) -> bool:
	return side.is_player and side.scrap >= ACTIVE_COSTS[ship.type] and not ship.has_active and count_actives(side) < MAX_ACTIVES


# Buys the active weapon of a ship, for the next wave only. Opponents have none.
func load_active(side: Fleet, ship: OwnedShip) -> bool:
	if not can_load_active(side, ship):
		return false
	side.scrap -= ACTIVE_COSTS[ship.type]
	ship.has_active = true
	return true


# Cancels it before the launch, for its full price.
func unload_active(side: Fleet, ship: OwnedShip) -> void:
	if ship.has_active:
		ship.has_active = false
		side.scrap += ACTIVE_COSTS[ship.type]


func can_place_turret(side: Fleet, place: Vector2, moved: Turret = null) -> bool:
	var others := side.turrets.filter(func(turret): return turret != moved).map(func(turret): return turret.place)
	return -place.y >= TURRET_DEPTHS.x and -place.y <= TURRET_DEPTHS.y and Placement.is_far_enough(place, others)


func can_buy_turret(side: Fleet) -> bool:
	return side.scrap >= TURRET_COST and side.turrets.size() < MAX_TURRETS


func buy_turret(side: Fleet, place: Vector2) -> Turret:
	if not can_buy_turret(side) or not can_place_turret(side, place):
		return null
	side.scrap -= TURRET_COST
	var turret := Turret.new()
	turret.place = place
	side.turrets.append(turret)
	return turret


# Only before it has appeared.
func move_turret(side: Fleet, turret: Turret, place: Vector2) -> bool:
	if turret.ship != null or not can_place_turret(side, place, turret):
		return false
	turret.place = place
	return true


func cancel_turret(side: Fleet, turret: Turret) -> void:
	if turret.ship == null:
		side.scrap += TURRET_COST
		side.turrets.erase(turret)


# Which ship each Bulwark protects with its Escort shield: {Bulwark: ship}. From left to right,
# each takes the nearest ship behind it that has no escort yet.
func escorts(side: Fleet) -> Dictionary:
	var pairs := {}
	if "Bulwark" not in side.passives:
		return pairs
	var bulwarks := side.ships.filter(func(ship): return ship.type == "Bulwark")
	bulwarks.sort_custom(func(a, b): return a.place.x < b.place.x or (a.place.x == b.place.x and a.place.y < b.place.y))
	for bulwark in bulwarks:
		var best: OwnedShip = null
		for ship in side.ships:
			var distance: float = ship.place.distance_to(bulwark.place)
			if ship.place.y <= bulwark.place.y or distance > PrototypeShipData.PASSIVES["Bulwark"]["escort_distance"] or ship in pairs.values():
				continue
			if best == null or distance < best.place.distance_to(bulwark.place) or (distance == best.place.distance_to(bulwark.place) and ship.place.x < best.place.x):
				best = ship
		if best != null:
			pairs[bulwark] = best
	return pairs


# What a side knows of the opposing fleet: the next wave if it has scouted, the last one otherwise.
func known_ships(side: Fleet) -> Array[OwnedShip]:
	var other := opponent(side)
	return other.ships if side.has_scouted else other.last_wave


# --- Match ---

# True once every ship of the wave is destroyed or gone, and before the first wave.
func is_wave_over() -> bool:
	return sim.torpedoes.is_empty() and not sim.ships.any(func(ship): return ship.is_active() and ship.velocity != 0.0)


# Once the fight is over: goes straight to the moment of the next launch. Opponents shop on the way.
# The result is the same as waiting.
func skip_to_launch() -> void:
	while result == Result.NONE and not is_launch_due():
		_advance()


func step_count() -> int:
	return _steps


func is_launch_due() -> bool:
	return _steps % _wave_steps == 0


func step() -> void:
	launched = []
	base_hits = []
	destroyed_turrets = []
	for controller in controllers: # They all look before anyone buys, so that none sees more.
		controller.look(self)
	for controller in controllers:
		controller.act(self)
	if is_launch_due():
		_launch_wave()
	sim.step()
	_steps += 1

	for ship in sim.ships:
		if not ship.alive:
			continue
		if ship.escaped:
			_hit_base(ship)
		elif distance_left(ship) <= SCOUT_DISTANCE:
			(player if ship.is_player else enemy).has_scouted = true
	for side in [player, enemy]:
		if not side.turrets.is_empty():
			_check_turrets(side)
	if _paid_wave < wave and is_wave_over():
		_paid_wave = wave
		for side in [player, enemy]:
			side.scrap += income_after(wave)
	_check_end()


func _check_turrets(side: Fleet) -> void:
	for turret in side.turrets.duplicate():
		if turret.ship == null:
			continue
		if not turret.ship.alive:
			side.turrets.erase(turret)
			opponent(side).scrap += TURRET_BOUNTY
			destroyed_turrets.append(turret)
		elif not turret.is_seen:
			turret.is_seen = sim.ships.any(func(ship): return ship.is_player != side.is_player and ship.is_active() and Vector2(ship.x, ship.y).distance_to(Vector2(turret.ship.x, turret.ship.y)) <= TURRET_SIGHT)


# From a ship to the opposing front line.
static func distance_left(ship: CombatSim.Ship) -> float:
	return ship.y if ship.is_player else FRONT_DISTANCE - ship.y


# True while one of its ships is close enough to see the opposing base.
func is_near_enemy_base(side: Fleet) -> bool:
	return sim.ships.any(func(ship): return ship.is_player == side.is_player and ship.is_active() and distance_left(ship) <= SCOUT_DISTANCE)


# Plays the whole match at once, for simulations. Same result as calling step() repeatedly, only faster:
# steps in which ships can only move are done without looking for targets.
# With until_wave, it stops as soon as that wave has launched.
func run_to_end(until_wave := 0) -> void:
	while result == Result.NONE and (until_wave == 0 or wave < until_wave):
		_advance()


func _advance() -> void:
	var quiet := _count_quiet_steps()
	if quiet > 0:
		sim.move_only(quiet)
		_steps += quiet
	else:
		step()


func _count_quiet_steps() -> int:
	if is_launch_due():
		return 0
	var limit := _wave_steps - (_steps % _wave_steps)
	limit = mini(limit, roundi(MAX_TIME / CombatSim.FIXED_DT) - _steps - 1)
	for controller in controllers:
		limit = mini(limit, controller.steps_to_next_action(self))
	# A ship that comes close to the opposing base must scout it at once.
	for ship in sim.ships:
		if ship.is_active() and ship.velocity != 0.0:
			var distance := distance_left(ship) - SCOUT_DISTANCE
			if distance > 0.0:
				limit = mini(limit, int(distance / absf(ship.velocity) / CombatSim.FIXED_DT) - 2)
	return 0 if limit <= 0 else mini(limit, sim.count_quiet_steps(false))


func _launch_wave() -> void:
	wave += 1
	sim.forget_inactive_ships()
	for side in [player, enemy]:
		side.has_scouted = false
		side.last_wave.clear()
		side.last_passives = side.passives.duplicate()
		var in_flight := {}
		for ship in side.ships:
			ship.is_new = false
			in_flight[ship] = sim.add_ship(side.is_player, ship.type, ship.place, ship.type in side.passives)
			in_flight[ship].has_active = ship.has_active
			ship.has_active = false
			launched.append(in_flight[ship])
			var copy := OwnedShip.new()
			copy.type = ship.type
			copy.place = ship.place
			side.last_wave.append(copy)
		var pairs := escorts(side)
		for bulwark in pairs:
			sim.give_shield(in_flight[pairs[bulwark]], PrototypeShipData.PASSIVES["Bulwark"]["escort_shield"])
		for turret in side.turrets:
			if turret.ship == null:
				turret.ship = sim.add_ship(side.is_player, "Turret", turret.place)
				launched.append(turret.ship)


# What a ship with this share of its HP left does to a base.
static func base_damage(type: String, hp_share: float) -> float:
	var stats: Dictionary = PrototypeShipData.SHIP_STATS[type]
	return BASE_DAMAGE_RATE * (stats["hp"] + stats.get("explosives", 0.0)) * hp_share


func _hit_base(ship: CombatSim.Ship) -> void:
	if _arrived.has(ship.id):
		return
	_arrived[ship.id] = true
	var hit := BaseHit.new()
	hit.ship = ship
	hit.damage = base_damage(ship.type, ship.hp / ship.max_hp)
	base_hits.append(hit)
	opponent(player if ship.is_player else enemy).base_hp -= hit.damage


func _check_end() -> void:
	if result != Result.NONE:
		return
	if player.base_hp > 0.0 and enemy.base_hp > 0.0 and time() < MAX_TIME:
		return
	var player_left := maxf(player.base_hp, 0.0)
	var enemy_left := maxf(enemy.base_hp, 0.0)
	if is_equal_approx(player_left, enemy_left):
		result = Result.DRAW
	else:
		result = Result.PLAYER if player_left > enemy_left else Result.ENEMY
