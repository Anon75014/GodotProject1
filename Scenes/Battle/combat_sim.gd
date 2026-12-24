extends RefCounted
# The combat rules from docs/COMBAT.md. No nodes, no graphics, no randomness.
# The game and the simulations must both use this file.
#
# Distances are in units. The player moves up (y decreases), the enemy moves down.
# y = 0 is the enemy front line, y = front_distance the player front line.

const PrototypeShipData = preload("res://Custom_Ressources/PrototypeShipData.gd")
const WeaponShape = preload("res://Scenes/Battle/weapon_shape.gd")

const FIXED_DT := 1.0 / 60.0
const FIELD_WIDTH := 750.0
const FRONT_DISTANCE := 1000.0
# run_to_end() gives up after this long, in case a ship is given no speed.
const MAX_BATTLE_TIME := 300.0
# The former grid, still used as a short way to write positions in tests.
const GRID_COLUMN_GAP := 150.0
const GRID_ROW_GAP := 110.0

enum WeaponType { GUN, TORPEDO, VOLLEY }


class Weapon:
	var type: WeaponType
	var look: String
	var damage: float
	var shield_multiplier: float
	var reload: float
	var reload_timer := 0.0
	var shape: Dictionary
	var spans := {} # WeaponShape.span() for each enemy, by ship id. It never changes during a battle.
	var ignores_front_armor: bool
	var already_hit: Array[int] = [] # Ship ids. Volleys hit each enemy once.
	var torpedo_speed: float
	var splash_damage: float
	var splash_radius: float


class Ship:
	var id: int
	var type: String
	var priority: String # The ship type to target first.
	var is_player: bool
	var x: float
	var y: float
	var velocity: float
	var hp: float
	var max_hp: float
	var front_armor_multiplier: float
	var weapons: Array[Weapon] = []
	var alive := true
	var escaped := false
	var shield := 0.0
	var max_shield := 0.0
	var pending_hits: Array[Hit] = []
	var has_active := false # An unused active upgrade.

	func is_active() -> bool:
		return alive and not escaped

	# How far ahead of this ship an enemy is. Negative once they have passed each other.
	func distance_ahead(enemy: Ship) -> float:
		return y - enemy.y if is_player else enemy.y - y


# One ship damaged by one weapon. A hit damages either the shield or the HP, never both.
class Hit:
	var source: Ship
	var target: Ship
	var weapon: Weapon
	var damage: float # To HP, after armor.
	var shield_damage: float


class Torpedo:
	var source: Ship
	var target: Ship
	var weapon: Weapon
	var x: float
	var y: float
	# Where the target is, or was last seen.
	var target_x: float
	var target_y: float
	# Only for those the player aims: no target, and seconds left before they explode at that point.
	var is_aimed := false
	var time_left := 0.0


class Explosion:
	var torpedo: Torpedo
	var hits: Array[Hit] = []


# An active upgrade used during a step. aim: from the ship, in units (see clamp_aim).
class ActiveShot:
	var source: Ship
	var aim: Vector2
	var shielded: Array[Ship] = []


var ships: Array[Ship] = []
var torpedoes: Array[Torpedo] = [] # In flight.
# Set before adding ships. Only tests need to change it here.
var pace := PrototypeShipData.BATTLE_PACE
# Between the two front lines. Crossfire uses a longer field.
var front_distance := FRONT_DISTANCE
# How far past the opposing front line ships leave the field. Negative to leave before it (Crossfire bases).
var exit_depth := 0.0

# What happened during the last step, for the display.
var hits: Array[Hit] = [] # Guns and volleys.
var launches: Array[Torpedo] = []
var explosions: Array[Explosion] = []
var active_shots: Array[ActiveShot] = []

var _ordered_shots: Array[ActiveShot] = [] # Fired during the next step.
# Once two ships are further past each other than this, neither can hit the other.
var _rear_reach := 0.0
var _next_id := 0


# "31" is column 3, row 1 of the former grid. "225:50" is 225 units from the left, 50 behind the front line.
static func read_place(text: String) -> Vector2:
	if text.contains(":"):
		var numbers := text.split(":")
		return Vector2(float(numbers[0]), float(numbers[1]))
	return Vector2((int(text[0]) - 0.5) * GRID_COLUMN_GAP, (int(text[1]) - 1) * GRID_ROW_GAP)


static func start_y(is_player: bool, behind: float) -> float:
	return FRONT_DISTANCE + behind if is_player else -behind


# place: units from the left edge, then units behind the ship's own front line.
# upgraded: with the passive upgrade of its type (Crossfire).
func add_ship(is_player: bool, type: String, place: Vector2, upgraded := false) -> Ship:
	var stats: Dictionary = PrototypeShipData.SHIP_STATS[type]
	var ship := Ship.new()
	ship.id = _next_id
	_next_id += 1
	ship.type = type
	ship.priority = stats.get("priority", "")
	ship.is_player = is_player
	ship.x = place.x
	ship.y = front_distance + place.y if is_player else -place.y
	var speed: float = stats.get("speed", PrototypeShipData.SHIP_SPEED) * pace
	ship.velocity = -speed if is_player else speed
	ship.hp = stats["hp"]
	ship.max_hp = stats["hp"]
	ship.shield = stats.get("shield", 0.0)
	ship.max_shield = ship.shield
	ship.front_armor_multiplier = stats.get("front_armor_multiplier", 1.0)
	for weapon_stats in PrototypeShipData.weapons_of(type, upgraded):
		var weapon := _create_weapon(weapon_stats)
		_rear_reach = maxf(_rear_reach, WeaponShape.max_behind(weapon.shape))
		ship.weapons.append(weapon)
	ships.append(ship)
	return ship


# Drops ships that are destroyed or gone, so that long matches stay fast. Changes no result.
func forget_inactive_ships() -> void:
	ships = ships.filter(func(ship): return ship.is_active())


# Advances one fixed step: move everything, choose every shot and explosion, then apply all damage together.
func step() -> void:
	hits = []
	launches = []
	explosions = []
	active_shots = []

	for ship in ships:
		if ship.is_active():
			ship.y += ship.velocity * FIXED_DT
			ship.escaped = ship.y <= -exit_depth if ship.is_player else ship.y >= front_distance + exit_depth
	if not torpedoes.is_empty():
		_move_torpedoes()

	for shot in _ordered_shots:
		if shot.source.is_active():
			_fire_active(shot)
	_ordered_shots.clear()
	for ship in ships:
		if not ship.is_active():
			continue
		for weapon in ship.weapons:
			if weapon.type == WeaponType.VOLLEY:
				_fire_volley(ship, weapon)
			else:
				_fire_gun(ship, weapon)
	torpedoes.append_array(launches)

	for hit in hits:
		hit.target.pending_hits.append(hit)
	for explosion in explosions:
		for hit in explosion.hits:
			hit.target.pending_hits.append(hit)
	for ship in ships:
		if not ship.pending_hits.is_empty():
			for hit in ship.pending_hits:
				_apply_hit(ship, hit)
			ship.pending_hits.clear()
			if ship.hp <= 0.0:
				ship.alive = false


# The hit that breaks a shield is fully absorbed: nothing carries over to HP.
func _apply_hit(ship: Ship, hit: Hit) -> void:
	if ship.shield > 0.0:
		hit.shield_damage = minf(ship.shield, hit.shield_damage)
		hit.damage = 0.0
		ship.shield -= hit.shield_damage
	else:
		hit.shield_damage = 0.0
		ship.hp -= hit.damage


func give_shield(ship: Ship, amount: float) -> void:
	ship.shield += amount
	ship.max_shield = maxf(ship.max_shield, ship.shield)


# --- Active upgrades ---

# The closest allowed aim. Aims are offsets from the ship, in units: towards where to fire,
# and for a circle, exactly where it explodes.
static func clamp_aim(ship: Ship, aim: Vector2) -> Vector2:
	var stats: Dictionary = PrototypeShipData.ACTIVES[ship.type]
	var ahead := Vector2(0.0, -1.0 if ship.is_player else 1.0)
	if aim.is_zero_approx():
		aim = ahead
	match stats["shape"]:
		"circle":
			return aim.limit_length(stats["range"])
		"line":
			var limit := deg_to_rad(stats["angle"])
			return ahead.rotated(clampf(ahead.angle_to(aim), -limit, limit)) * stats["range"]
	return aim.normalized() * stats["range"]


# The ships an active upgrade touches: enemies, or allies for a shield. For a circle, those inside
# once the delay has passed, if they are still there.
func active_targets(ship: Ship, aim: Vector2) -> Array[Ship]:
	var stats: Dictionary = PrototypeShipData.ACTIVES[ship.type]
	aim = clamp_aim(ship, aim)
	var found: Array[Ship] = []
	for target in ships:
		if not target.is_active() or target == ship or (target.is_player == ship.is_player) != (stats["shape"] == "shield"):
			continue
		var offset := Vector2(target.x - ship.x, target.y - ship.y)
		var is_inside := false
		match stats["shape"]:
			"line":
				var along := offset.dot(aim.normalized())
				is_inside = along >= 0.0 and along <= stats["range"] and absf(offset.cross(aim.normalized())) <= stats["half_width"]
			"circle":
				var later := offset + Vector2(0.0, target.velocity * stats["delay"])
				is_inside = later.distance_to(aim) <= stats["radius"]
			"shield":
				is_inside = offset.length() <= stats["range"] and absf(aim.angle_to(offset)) <= deg_to_rad(stats["angle"])
		if is_inside:
			found.append(target)
	return found


# Uses the active upgrade of a ship during the next step. False if it has none left.
func use_active(ship: Ship, aim: Vector2) -> bool:
	if not ship.has_active or not ship.is_active():
		return false
	ship.has_active = false
	var shot := ActiveShot.new()
	shot.source = ship
	shot.aim = clamp_aim(ship, aim)
	_ordered_shots.append(shot)
	return true


func _fire_active(shot: ActiveShot) -> void:
	var ship := shot.source
	var stats: Dictionary = PrototypeShipData.ACTIVES[ship.type]
	active_shots.append(shot)
	match stats["shape"]:
		"line":
			var weapon := _create_weapon(stats["weapon"])
			for target in active_targets(ship, shot.aim):
				hits.append(_create_hit(ship, target, weapon, weapon.damage))
		"circle":
			var torpedo := Torpedo.new()
			torpedo.source = ship
			torpedo.weapon = _create_weapon(stats["weapon"])
			torpedo.x = ship.x
			torpedo.y = ship.y
			torpedo.target_x = ship.x + shot.aim.x
			torpedo.target_y = ship.y + shot.aim.y
			torpedo.is_aimed = true
			torpedo.time_left = stats["delay"]
			launches.append(torpedo)
		"shield":
			shot.shielded = active_targets(ship, shot.aim)
			for ally in shot.shielded:
				give_shield(ally, stats["shield"])


func no_more_shots_possible() -> bool:
	if not torpedoes.is_empty():
		return false
	var last_player_y := -INF # Player ship furthest behind.
	var last_enemy_y := INF # Enemy ship furthest behind.
	for ship in ships:
		if ship.is_active():
			if ship.is_player:
				last_player_y = maxf(last_player_y, ship.y)
			else:
				last_enemy_y = minf(last_enemy_y, ship.y)
	return last_player_y < last_enemy_y - _rear_reach


# Plays the whole battle at once. Returns its duration in seconds.
# Gives exactly the same result as calling step() repeatedly, only faster:
# steps in which ships can only move are done without looking for targets.
func run_to_end() -> float:
	var steps := 0
	while not no_more_shots_possible() and steps * FIXED_DT < MAX_BATTLE_TIME:
		var quiet_steps := count_quiet_steps(true)
		if quiet_steps > 0:
			move_only(quiet_steps)
			steps += quiet_steps
		else:
			step()
			steps += 1
	return steps * FIXED_DT


func result() -> Dictionary:
	var destroyed := 0
	var survived := 0
	var player_hp := 0.0
	for ship in ships:
		if ship.is_player:
			player_hp += ship.hp if ship.alive else 0.0
		elif ship.alive:
			survived += 1
		else:
			destroyed += 1
	return {"enemies_destroyed": destroyed, "enemies_survived": survived, "player_hp": player_hp}


func _create_weapon(stats: Dictionary) -> Weapon:
	var weapon := Weapon.new()
	weapon.type = {"gun": WeaponType.GUN, "torpedo": WeaponType.TORPEDO, "volley": WeaponType.VOLLEY}[stats["type"]]
	weapon.look = stats["look"]
	weapon.damage = stats["damage"]
	weapon.shield_multiplier = stats.get("shield_multiplier", 1.0)
	weapon.reload = stats.get("reload", 0.0) / pace
	weapon.shape = stats["shape"]
	weapon.ignores_front_armor = stats.get("ignores_front_armor", false)
	weapon.torpedo_speed = stats.get("speed", 0.0) * pace
	weapon.splash_damage = stats.get("splash_damage", 0.0)
	weapon.splash_radius = stats.get("splash_radius", 0.0)
	return weapon


# Torpedoes follow their target. If it is gone, they fly to where it was last seen.
func _move_torpedoes() -> void:
	var still_flying: Array[Torpedo] = []
	for torpedo in torpedoes:
		if torpedo.is_aimed:
			if torpedo.time_left <= FIXED_DT * 1.5:
				torpedo.x = torpedo.target_x
				torpedo.y = torpedo.target_y
				explosions.append(_explode(torpedo))
			else:
				torpedo.x += (torpedo.target_x - torpedo.x) * FIXED_DT / torpedo.time_left
				torpedo.y += (torpedo.target_y - torpedo.y) * FIXED_DT / torpedo.time_left
				torpedo.time_left -= FIXED_DT
				still_flying.append(torpedo)
			continue
		if torpedo.target.is_active():
			torpedo.target_x = torpedo.target.x
			torpedo.target_y = torpedo.target.y
		var dx := torpedo.target_x - torpedo.x
		var dy := torpedo.target_y - torpedo.y
		var distance := sqrt((dx * dx) + (dy * dy))
		var travel := torpedo.weapon.torpedo_speed * FIXED_DT
		if distance <= travel:
			torpedo.x = torpedo.target_x
			torpedo.y = torpedo.target_y
			explosions.append(_explode(torpedo))
		else:
			torpedo.x += dx * travel / distance
			torpedo.y += dy * travel / distance
			still_flying.append(torpedo)
	torpedoes = still_flying


# Full damage to the target, splash damage to the other enemies nearby. Never hurts allies.
func _explode(torpedo: Torpedo) -> Explosion:
	var explosion := Explosion.new()
	explosion.torpedo = torpedo
	var weapon := torpedo.weapon
	for ship in ships:
		if ship.is_player == torpedo.source.is_player or not ship.is_active():
			continue
		var dx := ship.x - torpedo.x
		var dy := ship.y - torpedo.y
		if ship == torpedo.target:
			explosion.hits.append(_create_hit(torpedo.source, ship, weapon, weapon.damage))
		elif (dx * dx) + (dy * dy) <= weapon.splash_radius * weapon.splash_radius:
			explosion.hits.append(_create_hit(torpedo.source, ship, weapon, weapon.splash_damage))
	return explosion


# Guns and torpedo launchers.
func _fire_gun(ship: Ship, weapon: Weapon) -> void:
	weapon.reload_timer = maxf(0.0, weapon.reload_timer - FIXED_DT)
	if weapon.reload_timer > 0.0:
		return
	var target := _find_target(ship, weapon)
	if target == null:
		return
	weapon.reload_timer = weapon.reload
	if weapon.type == WeaponType.TORPEDO:
		var torpedo := Torpedo.new()
		torpedo.source = ship
		torpedo.target = target
		torpedo.weapon = weapon
		torpedo.x = ship.x
		torpedo.y = ship.y
		torpedo.target_x = target.x
		torpedo.target_y = target.y
		launches.append(torpedo)
	else:
		hits.append(_create_hit(ship, target, weapon, weapon.damage))


# Nearest enemy of the priority type inside the weapon's shape, or else the nearest enemy of any type.
# On a tie, the leftmost.
func _find_target(ship: Ship, weapon: Weapon) -> Ship:
	var best: Ship = null
	var best_distance := INF # Squared.
	var best_has_priority := false
	for target in ships:
		if target.is_player == ship.is_player or not target.is_active() or not _covers(ship, weapon, target):
			continue
		var has_priority := target.type == ship.priority
		if best_has_priority and not has_priority:
			continue
		var dx := target.x - ship.x
		var dy := target.y - ship.y
		var distance := (dx * dx) + (dy * dy)
		if has_priority and not best_has_priority:
			best = null
			best_distance = INF
			best_has_priority = true
		var is_tie := best != null and is_equal_approx(distance, best_distance)
		if (is_tie and target.x < best.x) or (not is_tie and distance < best_distance):
			best = target
			best_distance = distance
	return best


func _covers(ship: Ship, weapon: Weapon, target: Ship) -> bool:
	var span := _span(ship, weapon, target)
	var ahead := ship.distance_ahead(target)
	return ahead >= span.x and ahead <= span.y


func _span(ship: Ship, weapon: Weapon, target: Ship) -> Vector2:
	if not weapon.spans.has(target.id):
		weapon.spans[target.id] = WeaponShape.span(weapon.shape, absf(target.x - ship.x))
	return weapon.spans[target.id]


func _fire_volley(ship: Ship, weapon: Weapon) -> void:
	for target in ships:
		if target.is_player == ship.is_player or not target.is_active():
			continue
		if weapon.already_hit.has(target.id) or not _covers(ship, weapon, target):
			continue
		weapon.already_hit.append(target.id)
		hits.append(_create_hit(ship, target, weapon, weapon.damage))


func _create_hit(source: Ship, target: Ship, weapon: Weapon, damage: float) -> Hit:
	var hit := Hit.new()
	hit.source = source
	hit.target = target
	hit.weapon = weapon
	hit.shield_damage = damage * weapon.shield_multiplier
	# Once two ships are level or past each other, frontal armor no longer helps.
	var is_armored := not weapon.ignores_front_armor and source.distance_ahead(target) > 0.0
	hit.damage = damage * target.front_armor_multiplier if is_armored else damage
	return hit


# How many steps can pass before any ship could fire or leave the field. With stop_at_end, also before
# the battle is over (see no_more_shots_possible).
func count_quiet_steps(stop_at_end: bool) -> int:
	if not torpedoes.is_empty():
		return 0
	var next_event := MAX_BATTLE_TIME
	var battle_end := 0.0
	for ship in ships:
		if not ship.is_active():
			continue
		if ship.velocity != 0.0:
			var distance_to_line := exit_depth + (ship.y if ship.is_player else front_distance - ship.y)
			next_event = minf(next_event, distance_to_line / absf(ship.velocity))
		for target in ships:
			if target.is_player == ship.is_player or not target.is_active():
				continue
			var ahead := ship.distance_ahead(target)
			var closing_speed := absf(ship.velocity) + absf(target.velocity)
			if closing_speed == 0.0:
				continue # Two turrets, never in range of each other.
			battle_end = maxf(battle_end, (ahead + _rear_reach) / closing_speed)

			for weapon in ship.weapons:
				var span := _span(ship, weapon, target)
				if span.x > span.y or ahead < span.x:
					continue # Never covered, or not any more.
				var time_to_range := (ahead - span.y) / closing_speed
				if weapon.type != WeaponType.VOLLEY:
					next_event = minf(next_event, maxf(time_to_range, weapon.reload_timer))
				elif not weapon.already_hit.has(target.id):
					next_event = minf(next_event, time_to_range)
	# Stop two steps early so rounding can never skip an event.
	return maxi(0, int((minf(next_event, battle_end) if stop_at_end else next_event) / FIXED_DT) - 2)


# Repeats the same additions as step(), so positions stay identical to the last digit.
func move_only(step_count: int) -> void:
	for ship in ships:
		if not ship.is_active():
			continue
		for i in range(step_count):
			ship.y += ship.velocity * FIXED_DT
		for weapon in ship.weapons:
			for i in range(step_count):
				if weapon.reload_timer <= 0.0:
					break
				weapon.reload_timer = maxf(0.0, weapon.reload_timer - FIXED_DT)
