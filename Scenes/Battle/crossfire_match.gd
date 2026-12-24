extends RefCounted
# One Crossfire match: waves, bases, scrap, shop and scouting. No nodes, no graphics, no randomness.
# The combat itself is CombatSim, unchanged. The game and the simulations must both use this file.
#
# Both sides play by the same rules. The player's screen and the scripted enemies call the same
# functions: buy(), sell(), move() and buy_income().

const PrototypeShipData = preload("res://Custom_Ressources/PrototypeShipData.gd")
const CombatSim = preload("res://Scenes/Battle/combat_sim.gd")
const Placement = preload("res://Scenes/Battle/placement.gd")

const WAVE_INTERVAL := 20.0
const MAX_TIME := 480.0
const BASE_HP := 400.0
# Damage to a base by a ship with all its HP left.
const BASE_DAMAGE := 10.0
# Between the two front lines. Longer than in Combat Test, but too far for any weapon: fights are the same.
const FRONT_DISTANCE := 1400.0
# A base stands in front of its side's front line. Enemy ships hit it at this distance from the line.
const BASE_DISTANCE := 100.0
# A ship this close to the enemy front line reveals the enemy base and next wave.
const SCOUT_DISTANCE := 500.0

const MAX_SHIPS := 10
const SHIP_COST := 100
const START_SCRAP := 400
# Scrap received each time a wave launches.
const START_INCOME := 75
const INCOME_UPGRADE := 25
const INCOME_UPGRADE_COST := 100
# Share of the price given back for a ship that has already fought.
const REFUND := 0.7

enum Result { NONE, PLAYER, ENEMY, DRAW }


# A ship in a fleet. It launches again with every wave.
class OwnedShip:
	var type: String
	var place: Vector2
	var is_new := true # Bought since the last wave: selling it gives back the full price.


class Fleet:
	var is_player: bool
	var scrap := START_SCRAP
	var income := START_INCOME
	var base_hp := BASE_HP
	var ships: Array[OwnedShip] = []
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

var wave := 0 # Waves launched so far.
var result := Result.NONE

# What happened during the last step, for the display.
var launched: Array[CombatSim.Ship] = []
var base_hits: Array[BaseHit] = []

var _steps := 0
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


func time_to_next_wave() -> float:
	return posmod(-_steps, _wave_steps) * CombatSim.FIXED_DT


# Seconds since the last wave launched. 0 before the first one.
func time_in_wave() -> float:
	return ((_steps - 1) % _wave_steps) * CombatSim.FIXED_DT if _steps > 0 else 0.0


# --- Shop ---

func can_place(side: Fleet, place: Vector2, moved: OwnedShip = null) -> bool:
	var others := side.ships.filter(func(ship): return ship != moved).map(func(ship): return ship.place)
	return Placement.is_far_enough(place, others)


func can_buy_ship(side: Fleet) -> bool:
	return side.scrap >= SHIP_COST and side.ships.size() < MAX_SHIPS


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
	side.scrap += sell_price(ship)
	side.ships.erase(ship)


func move(side: Fleet, ship: OwnedShip, place: Vector2) -> bool:
	if not can_place(side, place, ship):
		return false
	ship.place = place
	return true


func can_buy_income(side: Fleet) -> bool:
	return side.scrap >= INCOME_UPGRADE_COST


func buy_income(side: Fleet) -> bool:
	if not can_buy_income(side):
		return false
	side.scrap -= INCOME_UPGRADE_COST
	side.income += INCOME_UPGRADE
	return true


# What a side knows of the opposing fleet: the next wave if it has scouted, the last one otherwise.
func known_ships(side: Fleet) -> Array[OwnedShip]:
	var other := opponent(side)
	return other.ships if side.has_scouted else other.last_wave


# --- Match ---

func is_launch_due() -> bool:
	return _steps % _wave_steps == 0


func step() -> void:
	launched = []
	base_hits = []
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
	_check_end()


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
		if ship.is_active():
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
		for ship in side.ships:
			ship.is_new = false
			launched.append(sim.add_ship(side.is_player, ship.type, ship.place))
			var copy := OwnedShip.new()
			copy.type = ship.type
			copy.place = ship.place
			side.last_wave.append(copy)
		side.scrap += side.income


func _hit_base(ship: CombatSim.Ship) -> void:
	if _arrived.has(ship.id):
		return
	_arrived[ship.id] = true
	var hit := BaseHit.new()
	hit.ship = ship
	hit.damage = BASE_DAMAGE * ship.hp / ship.max_hp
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
