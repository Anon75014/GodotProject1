extends Node2D
# Shows a battle: ships, shots, HP and explosions. Used by Combat Test and Crossfire. Never affects combat.
#
# The combat rules have the player flying up. On screen, place_landscape() turns this node so that the
# player flies right. Texts stay upright.

const PrototypeShipData = preload("res://Custom_Ressources/PrototypeShipData.gd")
const CombatSim = preload("res://Scenes/Battle/combat_sim.gd")
const ShipView = preload("res://Scenes/Battle/ship_view.gd")
const BattleEffects = preload("res://Scenes/Battle/battle_effects.gd")

# How long a ship that is gone is kept, so that the last shots can still land on it.
const KEEP_TIME := 2.0

# Pixels per unit at which ships and effects are drawn, before the node is scaled.
const ART_SCALE := 0.68

var displays := {} # What is shown for each ship, by ship id.
var ship_layer: Node2D
var effects: BattleEffects


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ship_layer = Node2D.new()
	add_child(ship_layer)
	effects = BattleEffects.new()
	effects.unit_to_screen = to_px
	effects.shot_landed.connect(_on_shot_landed)
	add_child(effects)


func to_px(unit_pos: Vector2) -> Vector2:
	return unit_pos * ART_SCALE


# origin: where unit (0, 0), one end of the enemy front line, goes on screen.
func place_landscape(origin: Vector2, pixels_per_unit: float) -> void:
	rotation = PI * 0.5
	scale = Vector2.ONE * pixels_per_unit / ART_SCALE
	position = origin


func unit_to_screen(unit_pos: Vector2) -> Vector2:
	return transform * to_px(unit_pos)


func screen_to_unit(point: Vector2) -> Vector2:
	return (transform.affine_inverse() * point) / ART_SCALE


func clear() -> void:
	displays.clear()
	for view in ship_layer.get_children():
		view.queue_free()
	effects.clear()


func add_ship(ship: CombatSim.Ship) -> void:
	var side = "player" if ship.is_player else "enemy"
	var view = ShipView.new()
	view.setup(ship.type, side)
	ship_layer.add_child(view)
	if ship.shield > 0.0:
		view.set_shield(ship.shield, ship.max_shield)

	# shown_pos, shown_hp and shown_shield lag behind the simulation until shots visibly land.
	displays[ship.id] = {
		"ship": ship,
		"type": ship.type,
		"side": side,
		"node": view,
		"shown_pos": Vector2(ship.x, ship.y),
		"shown_hp": ship.hp,
		"shown_shield": ship.shield,
		"exploded": false,
		"gone_time": 0.0
	}


# Shows the shots and explosions of the last simulation step.
func show_step(sim: CombatSim) -> void:
	for shot in sim.active_shots:
		_show_active(shot)
	for hit in sim.hits:
		var source = displays[hit.source.id]
		if hit.weapon.look == "pierce":
			_on_shot_landed(displays[hit.target.id], hit)
			continue
		if hit.weapon.look != "bullet":
			source["node"].play_fire(BattleEffects.CHARGE_TIME)
		effects.fire(source, displays[hit.target.id], hit)
	for torpedo in sim.launches:
		displays[torpedo.source.id]["node"].play_fire(BattleEffects.CHARGE_TIME)
	for explosion in sim.explosions:
		var torpedo = explosion.torpedo
		effects.blast(Vector2(torpedo.x, torpedo.y), torpedo.weapon.splash_radius, "player" if torpedo.source.is_player else "enemy")
		for hit in explosion.hits:
			_on_shot_landed(displays[hit.target.id], hit)
	effects.torpedoes = sim.torpedoes


# An active upgrade, at the moment it is used. A Big torpedo is shown like any other torpedo.
func _show_active(shot: CombatSim.ActiveShot) -> void:
	var side = "player" if shot.source.is_player else "enemy"
	var from = Vector2(shot.source.x, shot.source.y)
	var stats = PrototypeShipData.ACTIVES[shot.source.type]
	match stats["shape"]:
		"line":
			effects.pierce(from, from + shot.aim, stats["half_width"], side)
		"shield":
			effects.shield_wave(from, shot.aim, stats["angle"])
			for ally in shot.shielded:
				var target = displays[ally.id]
				target["shown_shield"] = maxf(target["shown_shield"], 0.0) + stats["shield"]
				target["node"].set_shield(target["shown_shield"], ally.max_shield)


func advance(delta: float) -> void:
	for id in displays.keys():
		var d = displays[id]
		var ship: CombatSim.Ship = d["ship"]
		if ship.alive:
			d["shown_pos"].y = ship.y
		elif not d["exploded"]:
			# Already destroyed in the simulation, but the shot has not visibly landed yet.
			d["shown_pos"].y += ship.velocity * delta
		if d["shown_hp"] <= 0.0 and not d["exploded"] and not effects.is_charging(d):
			d["exploded"] = true
			effects.explode(d)
		d["node"].visible = not d["exploded"] and not ship.escaped
		d["node"].position = to_px(d["shown_pos"])
		if not d["node"].visible:
			d["gone_time"] += delta
			if d["gone_time"] > KEEP_TIME:
				d["node"].queue_free()
				displays.erase(id)
	effects.advance(delta)


func _on_shot_landed(target: Dictionary, hit: CombatSim.Hit) -> void:
	if hit.shield_damage > 0.0:
		target["shown_shield"] -= hit.shield_damage
		target["node"].set_shield_ratio(target["shown_shield"] / target["ship"].max_shield)
		if target["shown_shield"] <= 0.0:
			effects.break_shield(target)
		effects.show_damage(target, hit.shield_damage, true)
	else:
		target["shown_hp"] -= hit.damage
		target["node"].set_hp_ratio(target["shown_hp"] / target["ship"].max_hp)
		effects.show_damage(target, hit.damage, false)
