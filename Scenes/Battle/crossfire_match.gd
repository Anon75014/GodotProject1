extends RefCounted
# One Crossfire match: waves, bases and enemy changes. No nodes, no graphics, no randomness.
# The combat itself is CombatSim, unchanged. The game and the simulations must both use this file.
#
# A formation is a list of {"type": ship type, "place": Vector2}. Both can be changed at any time:
# they are read when a wave launches.

const PrototypeShipData = preload("res://Custom_Ressources/PrototypeShipData.gd")
const CombatSim = preload("res://Scenes/Battle/combat_sim.gd")

const BASE_HP := 150.0
# Damage to a base by a ship with all its HP left.
const BASE_DAMAGE := 10.0
# From a side's front line back to its base.
const BASE_DEPTH := 220.0
const MAX_TIME := 480.0
# The enemy changes one ship every this many waves, and never has more than this many of the type it adds.
const ENEMY_CHANGE_WAVES := 2
const ENEMY_MAX_SAME_TYPE := 3

enum Result { NONE, PLAYER, ENEMY, DRAW }


# A ship that reached the opposing base.
class BaseHit:
	var ship: CombatSim.Ship
	var damage: float


var sim := CombatSim.new()
var player_formation: Array = []
var enemy_formation: Array = [] # Always the next wave.
var enemy_adapts := true
# The ship that changes in the next enemy wave: {"index", "from", "to"}, or empty.
var enemy_change := {}

var wave := 0 # Waves launched so far.
var max_waves := 0 # 0 for no limit. Only simulations set it.
var player_base_hp := BASE_HP
var enemy_base_hp := BASE_HP
var result := Result.NONE

# What happened during the last step, for the display.
var launched: Array[CombatSim.Ship] = []
var base_hits: Array[BaseHit] = []

var _steps := 0
var _wave_steps := 0
var _arrived := {} # Ids of the ships that already hit a base.


func _init(interval: float, player: Array, enemy: Array) -> void:
	_wave_steps = roundi(interval / CombatSim.FIXED_DT)
	player_formation = player
	enemy_formation = enemy.duplicate(true)
	sim.exit_depth = BASE_DEPTH


func time() -> float:
	return _steps * CombatSim.FIXED_DT


func time_to_next_wave() -> float:
	return posmod(-_steps, _wave_steps) * CombatSim.FIXED_DT


func is_launch_due() -> bool:
	return _steps % _wave_steps == 0 and (max_waves == 0 or wave < max_waves)


func step() -> void:
	launched = []
	base_hits = []
	if is_launch_due():
		_launch_wave()
	sim.step()
	_steps += 1

	for ship in sim.ships:
		if ship.alive and ship.escaped and not _arrived.has(ship.id):
			_arrived[ship.id] = true
			var hit := BaseHit.new()
			hit.ship = ship
			hit.damage = BASE_DAMAGE * ship.hp / ship.max_hp
			base_hits.append(hit)
			if ship.is_player:
				enemy_base_hp -= hit.damage
			else:
				player_base_hp -= hit.damage
	_check_end()


func _launch_wave() -> void:
	wave += 1
	sim.forget_inactive_ships()
	for ship in player_formation:
		launched.append(sim.add_ship(true, ship["type"], ship["place"]))
	for ship in enemy_formation:
		launched.append(sim.add_ship(false, ship["type"], ship["place"]))
	enemy_change = {}
	if enemy_adapts and wave % ENEMY_CHANGE_WAVES == 0:
		_plan_enemy_change()


func _check_end() -> void:
	if result != Result.NONE:
		return
	if player_base_hp > 0.0 and enemy_base_hp > 0.0 and time() < MAX_TIME:
		return
	var player_left := maxf(player_base_hp, 0.0)
	var enemy_left := maxf(enemy_base_hp, 0.0)
	if is_equal_approx(player_left, enemy_left):
		result = Result.DRAW
	else:
		result = Result.PLAYER if player_left > enemy_left else Result.ENEMY


# Adds a counter to the ship type the player uses most. If the enemy already has enough of it,
# tries the player's next type.
func _plan_enemy_change() -> void:
	for player_type in types_by_count(player_formation):
		var index := find_change(enemy_formation, player_type, ENEMY_MAX_SAME_TYPE)
		if index != -1:
			var to := counter_to(player_type)
			enemy_change = {"index": index, "from": enemy_formation[index]["type"], "to": to}
			enemy_formation[index]["type"] = to
			return


# Which ship of `formation` to replace with a counter to `opposing_type`, or -1.
# First choice: a ship that `opposing_type` beats.
static func find_change(formation: Array, opposing_type: String, max_same_type: int) -> int:
	var to := counter_to(opposing_type)
	var beaten: String = PrototypeShipData.SHIP_STATS[opposing_type]["priority"]
	var same := 0
	var best := -1
	for i in range(formation.size()):
		var type: String = formation[i]["type"]
		if type == to:
			same += 1
		elif best == -1 or (type == beaten and formation[best]["type"] != beaten):
			best = i
	return best if same < max_same_type else -1


# The ship type that fires first at `type`, because it beats it.
static func counter_to(type: String) -> String:
	for other in PrototypeShipData.SHIP_TYPE_ORDER:
		if PrototypeShipData.SHIP_STATS[other]["priority"] == type:
			return other
	return ""


# The ship types of a formation, most common first. Ties keep the order of SHIP_TYPE_ORDER.
static func types_by_count(formation: Array) -> Array:
	var types := []
	for count in range(formation.size(), 0, -1):
		for type in PrototypeShipData.SHIP_TYPE_ORDER:
			if formation.filter(func(ship): return ship["type"] == type).size() == count:
				types.append(type)
	return types
