extends Node2D

const PrototypeShipData = preload("res://Custom_Ressources/PrototypeShipData.gd")

const GRID_COLUMNS := 5
const PLAYER_GRID_TOTAL_ROWS := 4
const PLAYER_DROPPABLE_ROWS := 3
const ENEMY_GRID_ROWS := 2
const MAX_PLAYER_SHIPS := 4
const FIXED_DT := 1.0 / 60.0
const CELL_SIZE := Vector2(72, 72)
const ROW_OFFSET := 72.0
const CELL_PICK_RADIUS := Vector2(44, 44)
const SETUP_SHIP_SCALE_MULT := 1.65
const COMBAT_SHIP_SCALE_MULT := 2.0
const BACKGROUND_TEXTURES := [
	"res://Assets/Background/Starfield_background.png",
	"res://Assets/Background/stars_texture.png",
	"res://Assets/Background/galaxy.png"
]
const SHOT_STYLE_BY_TYPE := {
	"Railgun": "beam",
	"Bulwark": "cannon",
	"Broadsider": "missile"
}
const SHOT_TEXTURE_BY_STYLE := {
	"beam": "res://Assets/Nairan/Weapon Effects - Projectiles/PNGs/Nairan - Ray.png",
	"cannon": "res://Assets/Nairan/Weapon Effects - Projectiles/PNGs/Nairan - Bolt.png",
	"missile": "res://Assets/Nairan/Weapon Effects - Projectiles/PNGs/Nairan - Rocket.png"
}

enum Phase { SETUP, COMBAT, RESULT }

var phase: Phase = Phase.SETUP
var accumulator := 0.0

var battle_zone: Rect2
var inventory_zone: Rect2
var recruit_zone: Rect2

var left_x := 0.0
var right_x := 0.0
var top_y := 0.0
var bottom_y := 0.0
var player_row1_y := 0.0
var enemy_row1_y := 0.0
var grid_left_x := 0.0

var enemy_roster: Array = PrototypeShipData.ENEMY_ROSTER_SNIPERS.duplicate(true)

var next_loadout_id := 1
var player_loadout: Array = []
var cell_assignments: Dictionary = {}

var dragging_ship_id: int = -1
var dragging_offset: Vector2 = Vector2.ZERO

var ships: Array = []
var next_ship_id := 1
var shots: Array = []

var setup_layer: Node2D
var combat_layer: Node2D
var effects_layer: Node2D

var ui_layer: CanvasLayer
var phase_label: Label
var setup_hint_label: Label
var inventory_count_label: Label
var start_button: Button
var retry_button: Button
var result_label: Label
var recruit_buttons: Dictionary = {}


func setup(_root_node: Node, _allies_val: int, _enemies_val: int = -1):
	return self


func _ready() -> void:
	_apply_random_background()

	var rect = get_viewport_rect()
	left_x = rect.position.x
	right_x = rect.end.x
	top_y = rect.position.y
	bottom_y = rect.end.y

	var width = right_x - left_x
	var height = bottom_y - top_y

	var battle_width = minf(width * 0.56, height * 0.82)
	battle_zone = Rect2(left_x + 14, top_y + 14, battle_width, height - 28)

	var side_zone_x = battle_zone.end.x + 12
	var side_zone_width = right_x - side_zone_x - 14
	inventory_zone = Rect2(side_zone_x, top_y + 72, side_zone_width * 0.48, height - 90)
	recruit_zone = Rect2(inventory_zone.end.x + 12, top_y + 72, right_x - (inventory_zone.end.x + 26), height - 90)

	grid_left_x = battle_zone.position.x + ((battle_zone.size.x - (CELL_SIZE.x * GRID_COLUMNS)) * 0.5)

	enemy_row1_y = battle_zone.position.y + 130.0
	var player_back_row_y = battle_zone.end.y - 60.0
	player_row1_y = player_back_row_y - ((PLAYER_GRID_TOTAL_ROWS - 1) * ROW_OFFSET)

	setup_layer = Node2D.new()
	setup_layer.name = "SetupLayer"
	add_child(setup_layer)

	combat_layer = Node2D.new()
	combat_layer.name = "CombatLayer"
	add_child(combat_layer)

	effects_layer = Node2D.new()
	effects_layer.name = "EffectsLayer"
	add_child(effects_layer)

	_build_ui()
	_spawn_enemy_setup_preview()
	_refresh_setup_state()


func _apply_random_background() -> void:
	if not has_node("TextureRect"):
		return

	var background_rect: TextureRect = $"TextureRect"
	var random_index = randi() % BACKGROUND_TEXTURES.size()
	var texture_path: String = BACKGROUND_TEXTURES[random_index]
	var texture_resource = load(texture_path)
	if texture_resource:
		background_rect.texture = texture_resource


func _process(delta: float) -> void:
	if phase == Phase.COMBAT:
		accumulator += delta
		while accumulator >= FIXED_DT:
			_step_combat(FIXED_DT)
			if phase != Phase.COMBAT:
				break
			accumulator -= FIXED_DT

	_update_effects(delta)
	_update_ship_nodes()


func _draw() -> void:
	_draw_layout_zones()
	_draw_grid_cells()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_tree().change_scene_to_file("res://Scenes/Menus/start_screen.tscn")
		queue_free()
		return

	if phase != Phase.SETUP:
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_try_begin_drag(event.position)
		else:
			_finish_drag(event.position)
	elif event is InputEventMouseMotion and dragging_ship_id != -1:
		_move_dragged_ship(event.position)
	elif event is InputEventScreenTouch:
		if event.pressed:
			_try_begin_drag(event.position)
		else:
			_finish_drag(event.position)
	elif event is InputEventScreenDrag and dragging_ship_id != -1:
		_move_dragged_ship(event.position)


func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.name = "UILayer"
	add_child(ui_layer)

	var root = Control.new()
	root.anchor_right = 1.0
	root.anchor_bottom = 1.0
	ui_layer.add_child(root)

	phase_label = Label.new()
	phase_label.position = Vector2(24, 16)
	phase_label.text = "Battle test - Setup"
	root.add_child(phase_label)

	setup_hint_label = Label.new()
	setup_hint_label.position = Vector2(24, 40)
	setup_hint_label.text = "Recruit 4 ships, drag onto first 3 player rows. Drop on recruitment zone to remove."
	root.add_child(setup_hint_label)

	var battle_title = Label.new()
	battle_title.position = Vector2(battle_zone.position.x + 8, battle_zone.position.y + 8)
	battle_title.text = "Battle Zone"
	root.add_child(battle_title)

	var inventory_title = Label.new()
	inventory_title.position = Vector2(inventory_zone.position.x + 8, top_y + 44)
	inventory_title.text = "Inventory"
	root.add_child(inventory_title)

	inventory_count_label = Label.new()
	inventory_count_label.position = Vector2(inventory_zone.position.x + 8, top_y + 64)
	root.add_child(inventory_count_label)

	var recruit_title = Label.new()
	recruit_title.position = Vector2(recruit_zone.position.x + 8, top_y + 44)
	recruit_title.text = "Recruitment"
	root.add_child(recruit_title)

	var recruit_vbox = VBoxContainer.new()
	recruit_vbox.position = Vector2(recruit_zone.position.x + 8, recruit_zone.position.y + 8)
	recruit_vbox.custom_minimum_size = Vector2(recruit_zone.size.x - 16, 280)
	root.add_child(recruit_vbox)

	for ship_type in PrototypeShipData.SHIP_TYPE_ORDER:
		var button = Button.new()
		button.custom_minimum_size = Vector2(recruit_zone.size.x - 22, 42)
		button.text = "+ %s" % ship_type
		var ship_stats: Dictionary = PrototypeShipData.SHIP_STATS[ship_type]
		if ship_stats.has("icon"):
			var icon_texture = load(ship_stats["icon"])
			if icon_texture:
				button.icon = icon_texture
				button.expand_icon = true
				button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var local_type = ship_type
		button.pressed.connect(func(): _on_recruit_pressed(local_type))
		recruit_vbox.add_child(button)
		recruit_buttons[ship_type] = button

	start_button = Button.new()
	start_button.position = Vector2(recruit_zone.position.x + 8, recruit_zone.position.y + 310)
	start_button.custom_minimum_size = Vector2(recruit_zone.size.x - 16, 46)
	start_button.text = "Start Battle"
	start_button.pressed.connect(_on_start_pressed)
	root.add_child(start_button)

	result_label = Label.new()
	result_label.position = Vector2(recruit_zone.position.x + 8, recruit_zone.position.y + 366)
	result_label.custom_minimum_size = Vector2(recruit_zone.size.x - 16, 130)
	result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_label.visible = false
	root.add_child(result_label)

	retry_button = Button.new()
	retry_button.position = Vector2(recruit_zone.position.x + 8, recruit_zone.position.y + 510)
	retry_button.custom_minimum_size = Vector2(recruit_zone.size.x - 16, 46)
	retry_button.text = "Retry"
	retry_button.visible = false
	retry_button.pressed.connect(_on_retry_pressed)
	root.add_child(retry_button)


func _refresh_setup_state() -> void:
	inventory_count_label.text = "%s / %s ships" % [player_loadout.size(), MAX_PLAYER_SHIPS]

	for ship_type in recruit_buttons.keys():
		recruit_buttons[ship_type].disabled = player_loadout.size() >= MAX_PLAYER_SHIPS

	start_button.disabled = not _can_start_battle()
	if start_button.disabled:
		start_button.text = "Start Battle (place all 4)"
	else:
		start_button.text = "Start Battle"

	queue_redraw()


func _on_recruit_pressed(ship_type: String) -> void:
	if phase != Phase.SETUP:
		return
	if player_loadout.size() >= MAX_PLAYER_SHIPS:
		return

	var node = _create_setup_ship_node(ship_type, "player")
	setup_layer.add_child(node)

	var loadout_ship = {
		"id": next_loadout_id,
		"type": ship_type,
		"cell": null,
		"node": node,
		"inventory_index": player_loadout.size()
	}
	next_loadout_id += 1
	player_loadout.append(loadout_ship)

	_relayout_inventory_icons()
	_refresh_setup_state()


func _on_start_pressed() -> void:
	if not _can_start_battle():
		return

	phase = Phase.COMBAT
	accumulator = 0.0
	phase_label.text = "Battle test - Running"
	setup_hint_label.text = "Combat is deterministic."
	start_button.visible = false
	result_label.visible = false
	retry_button.visible = false

	setup_layer.visible = false
	_clear_children(combat_layer)
	_clear_children(effects_layer)
	ships.clear()
	shots.clear()
	next_ship_id = 1

	_spawn_combat_ships()


func _on_retry_pressed() -> void:
	phase = Phase.SETUP
	phase_label.text = "Battle test - Setup"
	setup_hint_label.text = "Recruit 4 ships, drag onto first 3 player rows. Drop on recruitment zone to remove."
	start_button.visible = true
	retry_button.visible = false
	result_label.visible = false

	ships.clear()
	shots.clear()
	_clear_children(combat_layer)
	_clear_children(effects_layer)

	setup_layer.visible = true
	_spawn_enemy_setup_preview()
	_relayout_inventory_icons()
	_refresh_setup_state()


func _can_start_battle() -> bool:
	if player_loadout.size() != MAX_PLAYER_SHIPS:
		return false
	for data in player_loadout:
		if data["cell"] == null:
			return false
	return true


func _spawn_enemy_setup_preview() -> void:
	for child in setup_layer.get_children():
		if child.is_in_group("setup_enemy_preview"):
			child.queue_free()

	for enemy_data in enemy_roster:
		var node = _create_setup_ship_node(enemy_data["type"], "enemy")
		node.add_to_group("setup_enemy_preview")
		node.global_position = _cell_center("enemy", enemy_data["column"], enemy_data["row"])
		setup_layer.add_child(node)


func _create_setup_ship_node(ship_type: String, side: String) -> Node2D:
	var stats: Dictionary = PrototypeShipData.SHIP_STATS[ship_type]
	var n = Node2D.new()
	var sprite = Sprite2D.new()
	var texture = load(stats["texture"])
	if texture:
		sprite.texture = texture
	sprite.scale = stats["scale"] * SETUP_SHIP_SCALE_MULT
	sprite.modulate = stats["tint"]
	if side == "enemy":
		sprite.rotation = PI
	n.add_child(sprite)

	var border = Line2D.new()
	border.width = 2.0
	border.default_color = Color(1, 1, 1, 0.65)
	border.points = PackedVector2Array([
		Vector2(-20, -14), Vector2(20, -14), Vector2(20, 14), Vector2(-20, 14), Vector2(-20, -14)
	])
	n.add_child(border)
	return n


func _relayout_inventory_icons() -> void:
	for i in range(player_loadout.size()):
		var data = player_loadout[i]
		data["inventory_index"] = i
		if data["cell"] == null:
			data["node"].global_position = _inventory_anchor_position(i)
		else:
			data["node"].global_position = _cell_center("player", data["cell"]["column"], data["cell"]["row"])
		player_loadout[i] = data


func _inventory_anchor_position(index: int) -> Vector2:
	var y = inventory_zone.position.y + 48 + (index * 74)
	return Vector2(inventory_zone.position.x + (inventory_zone.size.x * 0.5), y)


func _try_begin_drag(point: Vector2) -> void:
	for i in range(player_loadout.size() - 1, -1, -1):
		var data = player_loadout[i]
		var node_pos: Vector2 = data["node"].global_position
		if abs(point.x - node_pos.x) <= CELL_PICK_RADIUS.x and abs(point.y - node_pos.y) <= CELL_PICK_RADIUS.y:
			dragging_ship_id = data["id"]
			dragging_offset = node_pos - point
			if data["cell"] != null:
				cell_assignments.erase(_cell_key(data["cell"]["column"], data["cell"]["row"]))
				data["cell"] = null
				player_loadout[i] = data
			_refresh_setup_state()
			break


func _move_dragged_ship(point: Vector2) -> void:
	var idx = _loadout_index_by_id(dragging_ship_id)
	if idx == -1:
		return
	player_loadout[idx]["node"].global_position = point + dragging_offset


func _finish_drag(point: Vector2) -> void:
	if dragging_ship_id == -1:
		return

	var idx = _loadout_index_by_id(dragging_ship_id)
	if idx == -1:
		dragging_ship_id = -1
		return

	if _is_in_remove_zone(point):
		_remove_loadout_ship_at(idx)
		dragging_ship_id = -1
		_refresh_setup_state()
		return

	var cell = _cell_from_point("player", point)
	if cell != null:
		var key = _cell_key(cell["column"], cell["row"])
		if not cell_assignments.has(key) or cell_assignments[key] == dragging_ship_id:
			cell_assignments[key] = dragging_ship_id
			player_loadout[idx]["cell"] = cell
			player_loadout[idx]["node"].global_position = _cell_center("player", cell["column"], cell["row"])
		else:
			player_loadout[idx]["cell"] = null
			player_loadout[idx]["node"].global_position = _inventory_anchor_position(player_loadout[idx]["inventory_index"])
	else:
		player_loadout[idx]["cell"] = null
		player_loadout[idx]["node"].global_position = _inventory_anchor_position(player_loadout[idx]["inventory_index"])

	dragging_ship_id = -1
	_refresh_setup_state()


func _is_in_remove_zone(point: Vector2) -> bool:
	return recruit_zone.has_point(point)


func _remove_loadout_ship_at(index: int) -> void:
	if index < 0 or index >= player_loadout.size():
		return

	var data = player_loadout[index]
	if data["cell"] != null:
		cell_assignments.erase(_cell_key(data["cell"]["column"], data["cell"]["row"]))

	if is_instance_valid(data["node"]):
		data["node"].queue_free()

	player_loadout.remove_at(index)
	_relayout_inventory_icons()


func _loadout_index_by_id(ship_id: int) -> int:
	for i in range(player_loadout.size()):
		if player_loadout[i]["id"] == ship_id:
			return i
	return -1


func _spawn_combat_ships() -> void:
	for data in player_loadout:
		var cell = data["cell"]
		_create_combat_ship("player", data["type"], cell["column"], cell["row"])

	for enemy_data in enemy_roster:
		_create_combat_ship("enemy", enemy_data["type"], enemy_data["column"], enemy_data["row"])


func _create_combat_ship(side: String, ship_type: String, column: int, row: int) -> void:
	var stats: Dictionary = PrototypeShipData.SHIP_STATS[ship_type]
	var ship = {
		"id": next_ship_id,
		"side": side,
		"type": ship_type,
		"column": column,
		"row": row,
		"position": _cell_center(side, column, row),
		"speed": stats["speed"],
		"hp": stats["hp"],
		"max_hp": stats["hp"],
		"reload": stats["reload"],
		"reload_timer": 0.0,
		"weapon": stats["weapon"],
		"damage": stats["damage"],
		"range": stats["range"],
		"forward_damage_multiplier": stats["forward_damage_multiplier"],
		"alive": true,
		"escaped": false,
		"hit_registry": {},
		"node": _create_combat_ship_node(ship_type, side)
	}
	next_ship_id += 1

	combat_layer.add_child(ship["node"])
	ships.append(ship)


func _create_combat_ship_node(ship_type: String, side: String) -> Node2D:
	var stats: Dictionary = PrototypeShipData.SHIP_STATS[ship_type]
	var n = Node2D.new()
	var sprite = Sprite2D.new()
	var texture = load(stats["texture"])
	if texture:
		sprite.texture = texture
	sprite.scale = stats["scale"] * COMBAT_SHIP_SCALE_MULT
	sprite.modulate = stats["tint"]
	if side == "enemy":
		sprite.rotation = PI
	n.add_child(sprite)

	var hp_bg = ColorRect.new()
	hp_bg.name = "HPBg"
	hp_bg.color = Color(0.06, 0.06, 0.06, 0.9)
	hp_bg.position = Vector2(-24, -34)
	hp_bg.size = Vector2(48, 6)
	n.add_child(hp_bg)

	var hp_bar = ColorRect.new()
	hp_bar.name = "HPBar"
	hp_bar.color = Color(0.2, 1.0, 0.3, 0.95)
	hp_bar.position = Vector2(-24, -34)
	hp_bar.size = Vector2(48, 6)
	n.add_child(hp_bar)

	return n


func _step_combat(dt: float) -> void:
	for ship in ships:
		if not ship["alive"] or ship["escaped"]:
			continue
		var direction = -1.0
		if ship["side"] == "enemy":
			direction = 1.0
		ship["position"].y += direction * ship["speed"] * dt

		if ship["side"] == "player" and ship["position"].y <= enemy_row1_y:
			ship["escaped"] = true
		if ship["side"] == "enemy" and ship["position"].y >= player_row1_y:
			ship["escaped"] = true

	var events: Array = []
	for ship in ships:
		if not ship["alive"] or ship["escaped"]:
			continue

		if ship["weapon"] == "forward":
			ship["reload_timer"] = maxf(0.0, ship["reload_timer"] - dt)
			if ship["reload_timer"] <= 0.0:
				var target = _find_forward_target(ship)
				if target != null:
					events.append({"source": ship, "target": target, "damage": ship["damage"], "kind": "forward"})
					ship["reload_timer"] = ship["reload"]
		elif ship["weapon"] == "side":
			var side_targets = _find_broadside_targets(ship)
			for target in side_targets:
				events.append({"source": ship, "target": target, "damage": ship["damage"], "kind": "side"})
				ship["hit_registry"][target["id"]] = true

	var pending_damage: Dictionary = {}
	for event_data in events:
		var target_ship = event_data["target"]
		if not target_ship["alive"] or target_ship["escaped"]:
			continue

		var dmg = float(event_data["damage"])
		if event_data["kind"] == "forward":
			dmg *= target_ship["forward_damage_multiplier"]

		if not pending_damage.has(target_ship["id"]):
			pending_damage[target_ship["id"]] = 0.0
		pending_damage[target_ship["id"]] += dmg

		_add_shot_effect(event_data["source"], target_ship, event_data["kind"])

	for ship in ships:
		if not ship["alive"]:
			continue
		if pending_damage.has(ship["id"]):
			ship["hp"] -= pending_damage[ship["id"]]
			if ship["hp"] <= 0.0:
				ship["alive"] = false

	_check_end_of_combat()


func _find_forward_target(source_ship: Dictionary):
	var candidates: Array = []
	for target_ship in ships:
		if not target_ship["alive"] or target_ship["escaped"]:
			continue
		if target_ship["side"] == source_ship["side"]:
			continue

		if abs(source_ship["column"] - target_ship["column"]) > 1:
			continue

		var y_diff = target_ship["position"].y - source_ship["position"].y
		if source_ship["side"] == "player" and y_diff >= 0:
			continue
		if source_ship["side"] == "enemy" and y_diff <= 0:
			continue

		var vertical_distance = abs(y_diff)
		if vertical_distance > source_ship["range"]:
			continue

		candidates.append({"ship": target_ship, "distance": vertical_distance})

	if candidates.is_empty():
		return null

	candidates.sort_custom(func(a, b):
		if not is_equal_approx(a["distance"], b["distance"]):
			return a["distance"] < b["distance"]
		return a["ship"]["column"] < b["ship"]["column"]
	)
	return candidates[0]["ship"]


func _find_broadside_targets(source_ship: Dictionary) -> Array:
	var targets: Array = []
	for target_ship in ships:
		if not target_ship["alive"] or target_ship["escaped"]:
			continue
		if target_ship["side"] == source_ship["side"]:
			continue
		if source_ship["hit_registry"].has(target_ship["id"]):
			continue
		if abs(source_ship["column"] - target_ship["column"]) != 1:
			continue
		if abs(source_ship["position"].y - target_ship["position"].y) > 20.0:
			continue
		targets.append(target_ship)
	return targets


func _check_end_of_combat() -> void:
	var player_active := false
	var enemy_active := false
	for ship in ships:
		if ship["side"] == "player" and ship["alive"] and not ship["escaped"]:
			player_active = true
		if ship["side"] == "enemy" and ship["alive"] and not ship["escaped"]:
			enemy_active = true

	if player_active and enemy_active:
		return

	phase = Phase.RESULT
	phase_label.text = "Battle test - Result"
	setup_hint_label.text = "You can retry with the same recruited ships."
	retry_button.visible = true
	result_label.visible = true

	var enemies_destroyed := 0
	var enemies_escaped := 0
	var hp_left := 0.0
	for ship in ships:
		if ship["side"] == "enemy":
			if ship["alive"] and ship["escaped"]:
				enemies_escaped += 1
			elif not ship["alive"]:
				enemies_destroyed += 1
		elif ship["side"] == "player" and ship["alive"] and not ship["escaped"]:
			hp_left += maxf(0.0, ship["hp"])

	result_label.text = "Enemies destroyed: %s\nEnemies escaped: %s\nPlayer HP left: %s" % [
		enemies_destroyed,
		enemies_escaped,
		round(hp_left)
	]


func _update_ship_nodes() -> void:
	for ship in ships:
		var n = ship["node"]
		n.visible = ship["alive"] and not ship["escaped"]
		if not n.visible:
			continue
		n.global_position = ship["position"]
		var hp_ratio = clampf(ship["hp"] / ship["max_hp"], 0.0, 1.0)
		var hp_bar: ColorRect = n.get_node("HPBar")
		hp_bar.size.x = 48.0 * hp_ratio


func _add_shot_effect(source_ship: Dictionary, target_ship: Dictionary, kind: String) -> void:
	var from_pos: Vector2 = source_ship["position"]
	var to_pos: Vector2 = target_ship["position"]
	var shot_style: String = SHOT_STYLE_BY_TYPE.get(source_ship["type"], "beam")

	if kind == "side" or shot_style == "missile":
		_add_muzzle_flash(from_pos, Color(1.0, 0.55, 0.35, 0.95), 0.12)
		_add_projectile_shot_effect(from_pos, to_pos, SHOT_TEXTURE_BY_STYLE["missile"], 360.0, 0.65, true)
		return

	if shot_style == "cannon":
		_add_muzzle_flash(from_pos, Color(1.0, 0.85, 0.45, 0.95), 0.10)
		_add_line_shot_effect(from_pos, from_pos.lerp(to_pos, 0.35), Color(1.0, 0.9, 0.45, 0.9), 2.0, 0.10)
		_add_projectile_shot_effect(from_pos, to_pos, SHOT_TEXTURE_BY_STYLE["cannon"], 640.0, 0.55, false)
		return

	_add_beam_shot_effect(from_pos, to_pos)
	_add_muzzle_flash(from_pos, Color(0.75, 0.95, 1.0, 0.8), 0.08)


func _add_beam_shot_effect(from_pos: Vector2, to_pos: Vector2) -> void:
	var beam = Sprite2D.new()
	var beam_texture = load(SHOT_TEXTURE_BY_STYLE["beam"])
	if beam_texture:
		beam.texture = beam_texture

	var distance = from_pos.distance_to(to_pos)
	beam.global_position = from_pos.lerp(to_pos, 0.5)
	beam.rotation = from_pos.angle_to_point(to_pos)

	if beam_texture:
		var tex_size = beam_texture.get_size()
		if tex_size.x > 0 and tex_size.y > 0:
			beam.scale = Vector2(distance / tex_size.x, 0.18)

	beam.modulate = Color(0.75, 0.95, 1.0, 0.95)
	beam.z_index = 50
	effects_layer.add_child(beam)
	shots.append({"node": beam, "ttl": 0.22, "elapsed": 0.0, "mode": "beam"})


func _add_projectile_shot_effect(from_pos: Vector2, to_pos: Vector2, texture_path: String, speed: float, scale_factor: float, spin: bool) -> void:
	var sprite = Sprite2D.new()
	var texture = load(texture_path)
	if texture:
		sprite.texture = texture
	sprite.global_position = from_pos
	sprite.rotation = from_pos.angle_to_point(to_pos)
	sprite.scale = Vector2(scale_factor, scale_factor)
	sprite.modulate = Color(1.0, 1.0, 1.0, 0.95)
	sprite.z_index = 55

	var distance = from_pos.distance_to(to_pos)
	var ttl = clampf(distance / speed, 0.18, 0.8)

	effects_layer.add_child(sprite)
	shots.append({
		"node": sprite,
		"ttl": ttl,
		"elapsed": 0.0,
		"mode": "projectile",
		"from": from_pos,
		"to": to_pos,
		"spin": spin
	})


func _add_line_shot_effect(from_pos: Vector2, to_pos: Vector2, color: Color, width: float, ttl: float) -> void:
	var line = Line2D.new()
	line.default_color = color
	line.width = width
	line.z_index = 52
	line.add_point(from_pos)
	line.add_point(to_pos)
	effects_layer.add_child(line)
	shots.append({"node": line, "ttl": ttl, "elapsed": 0.0, "mode": "line"})


func _add_muzzle_flash(at_pos: Vector2, color: Color, ttl: float) -> void:
	var flash = ColorRect.new()
	flash.color = color
	flash.position = at_pos - Vector2(6, 6)
	flash.size = Vector2(12, 12)
	flash.z_index = 56
	effects_layer.add_child(flash)
	shots.append({"node": flash, "ttl": ttl, "elapsed": 0.0, "mode": "flash"})


func _update_effects(delta: float) -> void:
	for i in range(shots.size() - 1, -1, -1):
		var shot_data = shots[i]
		shot_data["elapsed"] += delta
		shot_data["ttl"] -= delta

		if shot_data["mode"] == "projectile" and is_instance_valid(shot_data["node"]):
			var t = clampf(shot_data["elapsed"] / maxf(shot_data["ttl"] + shot_data["elapsed"], 0.0001), 0.0, 1.0)
			shot_data["node"].global_position = shot_data["from"].lerp(shot_data["to"], t)
			if shot_data["spin"]:
				shot_data["node"].rotation += delta * 9.0

		if shot_data["mode"] == "beam" and is_instance_valid(shot_data["node"]):
			var alpha = clampf(shot_data["ttl"] / 0.22, 0.0, 1.0)
			shot_data["node"].modulate.a = alpha

		if shot_data["ttl"] <= 0.0:
			if is_instance_valid(shot_data["node"]):
				shot_data["node"].queue_free()
			shots.remove_at(i)
		else:
			shots[i] = shot_data


func _draw_layout_zones() -> void:
	draw_rect(battle_zone, Color(0.1, 0.18, 0.3, 0.15), true)
	draw_rect(battle_zone, Color(0.45, 0.7, 1.0, 0.7), false, 2.0)
	draw_rect(inventory_zone, Color(0.12, 0.22, 0.16, 0.15), true)
	draw_rect(inventory_zone, Color(0.5, 1.0, 0.6, 0.65), false, 2.0)
	draw_rect(recruit_zone, Color(0.2, 0.15, 0.2, 0.15), true)
	draw_rect(recruit_zone, Color(1.0, 0.6, 0.9, 0.65), false, 2.0)


func _draw_grid_cells() -> void:
	var player_droppable_fill = Color(0.2, 1.0, 0.25, 0.16)
	var player_non_droppable_fill = Color(0.2, 1.0, 0.25, 0.05)
	var enemy_fill = Color(1.0, 0.25, 0.2, 0.11)
	var border = Color(0.72, 0.72, 0.9, 0.6)
	var board_border = Color(0.9, 0.95, 1.0, 0.75)

	var player_board = _grid_rect("player", PLAYER_GRID_TOTAL_ROWS)
	var enemy_board = _grid_rect("enemy", ENEMY_GRID_ROWS)
	draw_rect(player_board, Color(0.08, 0.15, 0.11, 0.35), true)
	draw_rect(enemy_board, Color(0.18, 0.08, 0.09, 0.35), true)
	draw_rect(player_board, board_border, false, 2.0)
	draw_rect(enemy_board, board_border, false, 2.0)

	for row in range(1, PLAYER_GRID_TOTAL_ROWS + 1):
		for col in range(1, GRID_COLUMNS + 1):
			var p_center = _cell_center("player", col, row)
			var p_rect = Rect2(p_center - (CELL_SIZE * 0.5), CELL_SIZE)
			var fill = player_non_droppable_fill
			if row <= PLAYER_DROPPABLE_ROWS:
				fill = player_droppable_fill
			draw_rect(p_rect, fill, true)
			draw_rect(p_rect, border, false, 2.0)

	for row in range(1, ENEMY_GRID_ROWS + 1):
		for col in range(1, GRID_COLUMNS + 1):
			var e_center = _cell_center("enemy", col, row)
			var e_rect = Rect2(e_center - (CELL_SIZE * 0.5), CELL_SIZE)
			draw_rect(e_rect, enemy_fill, true)
			draw_rect(e_rect, border, false, 2.0)


func _cell_from_point(side: String, point: Vector2):
	var max_rows = ENEMY_GRID_ROWS
	if side == "player":
		max_rows = PLAYER_DROPPABLE_ROWS

	for row in range(1, max_rows + 1):
		for col in range(1, GRID_COLUMNS + 1):
			var center = _cell_center(side, col, row)
			var rect = Rect2(center - (CELL_SIZE * 0.5), CELL_SIZE)
			if rect.has_point(point):
				return {"column": col, "row": row}
	return null


func _cell_center(side: String, column: int, row: int) -> Vector2:
	var x = _column_to_x(column)
	if side == "player":
		return Vector2(x, player_row1_y + ((row - 1) * ROW_OFFSET))
	return Vector2(x, enemy_row1_y - ((row - 1) * ROW_OFFSET))


func _column_to_x(column: int) -> float:
	var clamped_column = clampi(column, 1, GRID_COLUMNS)
	return grid_left_x + ((clamped_column - 1) * CELL_SIZE.x) + (CELL_SIZE.x * 0.5)


func _grid_rect(side: String, rows: int) -> Rect2:
	var width = GRID_COLUMNS * CELL_SIZE.x
	var height = rows * CELL_SIZE.y
	var x = grid_left_x
	if side == "player":
		var y = player_row1_y - (CELL_SIZE.y * 0.5)
		return Rect2(x, y, width, height)

	var top_y = enemy_row1_y - ((rows - 1) * ROW_OFFSET) - (CELL_SIZE.y * 0.5)
	return Rect2(x, top_y, width, height)


func _cell_key(column: int, row: int) -> String:
	return "%s_%s" % [column, row]


func _clear_children(parent_node: Node) -> void:
	for child in parent_node.get_children():
		child.queue_free()
