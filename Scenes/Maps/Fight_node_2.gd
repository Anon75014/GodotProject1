extends Node2D

const PrototypeShipData = preload("res://Custom_Ressources/PrototypeShipData.gd")

const GRID_COLUMNS := 5
const GRID_ROWS_PER_SIDE := 2
const FIXED_DT := 1.0 / 60.0
const PLAYER_FRONT_LINE_MARGIN := 70.0
const ENEMY_FRONT_LINE_MARGIN := 70.0
const ROW_OFFSET := 110.0
const SETUP_SHIP_SCALE := 0.45

enum Phase { SETUP, COMBAT, RESULT }

var phase: Phase = Phase.SETUP
var accumulator: float = 0.0

var enemy_roster: Array = PrototypeShipData.ENEMY_ROSTER_SNIPERS.duplicate(true)
var inventory_slots: Array = []
var selected_slot_index: int = 0
var cell_assignments: Dictionary = {}

var ships: Array = []
var shots: Array = []
var ship_by_id: Dictionary = {}
var next_ship_id: int = 1

var left_x: float = 0.0
var right_x: float = 0.0
var top_y: float = 0.0
var bottom_y: float = 0.0
var player_row1_y: float = 0.0
var enemy_row1_y: float = 0.0

var ui_layer: CanvasLayer
var info_label: Label
var hint_label: Label
var result_label: Label
var start_button: Button
var retry_button: Button
var slot_buttons: Array[Button] = []
var type_buttons: Dictionary = {}

var preview_layer: Node2D
var combat_layer: Node2D
var effects_layer: Node2D

func setup(_root_node: Node, _alliesVal: int, _ennemiesVal: int = -1):
	return self


func _ready():
	var rect = get_viewport_rect()
	left_x = rect.position.x
	right_x = rect.end.x
	top_y = rect.position.y
	bottom_y = rect.end.y

	player_row1_y = bottom_y - PLAYER_FRONT_LINE_MARGIN
	enemy_row1_y = top_y + ENEMY_FRONT_LINE_MARGIN

	preview_layer = Node2D.new()
	preview_layer.name = "PreviewLayer"
	add_child(preview_layer)

	combat_layer = Node2D.new()
	combat_layer.name = "CombatLayer"
	add_child(combat_layer)

	effects_layer = Node2D.new()
	effects_layer.name = "EffectsLayer"
	add_child(effects_layer)

	_initialize_inventory()
	_build_ui()
	_refresh_setup_preview()


func _process(delta: float):
	if phase == Phase.COMBAT:
		accumulator += delta
		while accumulator >= FIXED_DT:
			_step_combat(FIXED_DT)
			if phase != Phase.COMBAT:
				break
			accumulator -= FIXED_DT

	_update_effects(delta)
	_update_ship_nodes()


func _draw():
	_draw_grid()


func _unhandled_input(event: InputEvent):
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_tree().change_scene_to_file("res://Scenes/Menus/start_screen.tscn")
		queue_free()
		return

	if phase != Phase.SETUP:
		return

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_try_place_from_point(event.position)
	if event is InputEventScreenTouch and event.pressed:
		_try_place_from_point(event.position)


func _initialize_inventory():
	inventory_slots.clear()
	cell_assignments.clear()

	var defaults: Array = PrototypeShipData.INVENTORY_DEFAULT
	for i in range(defaults.size()):
		inventory_slots.append({
			"slot": i,
			"type": defaults[i],
			"cell": null
		})


func _build_ui():
	ui_layer = CanvasLayer.new()
	ui_layer.name = "UILayer"
	add_child(ui_layer)

	var root_margin = MarginContainer.new()
	root_margin.anchor_right = 1.0
	root_margin.anchor_bottom = 1.0
	root_margin.offset_left = 16
	root_margin.offset_top = 16
	root_margin.offset_right = -16
	root_margin.offset_bottom = -16
	ui_layer.add_child(root_margin)

	var root_vbox = VBoxContainer.new()
	root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_margin.add_child(root_vbox)

	info_label = Label.new()
	info_label.text = "Setup phase"
	root_vbox.add_child(info_label)

	hint_label = Label.new()
	hint_label.text = "Pick a slot, choose type, then tap a player cell to place."
	root_vbox.add_child(hint_label)

	var slot_row = HBoxContainer.new()
	slot_row.name = "SlotRow"
	root_vbox.add_child(slot_row)

	slot_buttons.clear()
	for i in range(inventory_slots.size()):
		var b = Button.new()
		b.custom_minimum_size = Vector2(210, 0)
		var slot_index = i
		b.pressed.connect(func(): _select_slot(slot_index))
		slot_row.add_child(b)
		slot_buttons.append(b)

	var type_row = HBoxContainer.new()
	type_row.name = "TypeRow"
	root_vbox.add_child(type_row)

	type_buttons.clear()
	for ship_type in PrototypeShipData.SHIP_TYPE_ORDER:
		var type_button = Button.new()
		type_button.text = "Set type: %s" % ship_type
		type_button.custom_minimum_size = Vector2(190, 0)
		var target_type = ship_type
		type_button.pressed.connect(func(): _set_selected_slot_type(target_type))
		type_row.add_child(type_button)
		type_buttons[ship_type] = type_button

	start_button = Button.new()
	start_button.text = "Start Combat"
	start_button.custom_minimum_size = Vector2(220, 44)
	start_button.pressed.connect(_on_start_pressed)
	root_vbox.add_child(start_button)

	result_label = Label.new()
	result_label.visible = false
	result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_vbox.add_child(result_label)

	retry_button = Button.new()
	retry_button.text = "Retry"
	retry_button.custom_minimum_size = Vector2(150, 44)
	retry_button.visible = false
	retry_button.pressed.connect(_on_retry_pressed)
	root_vbox.add_child(retry_button)

	_refresh_inventory_ui()


func _refresh_inventory_ui():
	for i in range(slot_buttons.size()):
		var slot_data = inventory_slots[i]
		var placement_text = "(unplaced)"
		if slot_data["cell"] != null:
			placement_text = "(C%s R%s)" % [slot_data["cell"]["column"], slot_data["cell"]["row"]]
		slot_buttons[i].text = "Slot %s: %s %s" % [i + 1, slot_data["type"], placement_text]
		slot_buttons[i].modulate = Color(1, 1, 1, 1)

	if selected_slot_index >= 0 and selected_slot_index < slot_buttons.size():
		slot_buttons[selected_slot_index].modulate = Color(1.0, 0.9, 0.55, 1.0)

	start_button.disabled = not _all_slots_placed()
	if start_button.disabled:
		start_button.text = "Start Combat (place all 4 ships)"
	else:
		start_button.text = "Start Combat"


func _all_slots_placed() -> bool:
	for slot_data in inventory_slots:
		if slot_data["cell"] == null:
			return false
	return true


func _select_slot(index: int):
	selected_slot_index = index
	_refresh_inventory_ui()


func _set_selected_slot_type(ship_type: String):
	inventory_slots[selected_slot_index]["type"] = ship_type
	_refresh_inventory_ui()
	_refresh_setup_preview()


func _on_start_pressed():
	if not _all_slots_placed():
		return

	phase = Phase.COMBAT
	accumulator = 0.0
	start_button.visible = false
	retry_button.visible = false
	result_label.visible = false
	hint_label.text = "Combat running..."
	info_label.text = "Combat phase"

	preview_layer.visible = false
	_clear_children(combat_layer)
	_clear_children(effects_layer)

	ships.clear()
	ship_by_id.clear()
	next_ship_id = 1

	_spawn_combat_ships()


func _on_retry_pressed():
	phase = Phase.SETUP
	start_button.visible = true
	retry_button.visible = false
	result_label.visible = false
	hint_label.text = "Pick a slot, choose type, then tap a player cell to place."
	info_label.text = "Setup phase"

	ships.clear()
	ship_by_id.clear()
	shots.clear()
	_clear_children(combat_layer)
	_clear_children(effects_layer)
	preview_layer.visible = true
	_refresh_inventory_ui()
	_refresh_setup_preview()


func _spawn_combat_ships():
	for slot_data in inventory_slots:
		var cell = slot_data["cell"]
		_create_ship("player", slot_data["type"], cell["column"], cell["row"])

	for enemy_data in enemy_roster:
		_create_ship("enemy", enemy_data["type"], enemy_data["column"], enemy_data["row"])


func _create_ship(side: String, ship_type: String, column: int, row: int):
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
		"node": _create_ship_node(ship_type, side)
	}
	next_ship_id += 1

	combat_layer.add_child(ship["node"])
	ships.append(ship)
	ship_by_id[ship["id"]] = ship


func _create_ship_node(ship_type: String, side: String) -> Node2D:
	var ship_node = Node2D.new()
	ship_node.name = "%s_%s" % [side, ship_type]

	var stats: Dictionary = PrototypeShipData.SHIP_STATS[ship_type]
	var sprite = Sprite2D.new()
	var texture = load(stats["texture"])
	if texture:
		sprite.texture = texture
	sprite.scale = stats["scale"]
	sprite.modulate = stats["tint"]
	if side == "enemy":
		sprite.rotation = PI
	ship_node.add_child(sprite)

	var hp_bg = ColorRect.new()
	hp_bg.name = "HPBg"
	hp_bg.color = Color(0.08, 0.08, 0.08, 0.9)
	hp_bg.position = Vector2(-24, -34)
	hp_bg.size = Vector2(48, 6)
	ship_node.add_child(hp_bg)

	var hp_bar = ColorRect.new()
	hp_bar.name = "HPBar"
	hp_bar.color = Color(0.2, 1.0, 0.3, 0.95)
	hp_bar.position = Vector2(-24, -34)
	hp_bar.size = Vector2(48, 6)
	ship_node.add_child(hp_bar)

	return ship_node


func _step_combat(dt: float):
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
			if ship["reload_timer"] > 0.0:
				continue

			var forward_target = _find_forward_target(ship)
			if forward_target != null:
				events.append({
					"source": ship,
					"target": forward_target,
					"damage": ship["damage"],
					"kind": "forward"
				})
				ship["reload_timer"] = ship["reload"]

		if ship["weapon"] == "side":
			var side_targets = _find_broadside_targets(ship)
			for target in side_targets:
				events.append({
					"source": ship,
					"target": target,
					"damage": ship["damage"],
					"kind": "side"
				})
				ship["hit_registry"][target["id"]] = true

	var pending_damage: Dictionary = {}
	for event_data in events:
		var source_ship = event_data["source"]
		var target_ship = event_data["target"]
		if not target_ship["alive"] or target_ship["escaped"]:
			continue

		var damage_amount = event_data["damage"]
		if event_data["kind"] == "forward":
			damage_amount *= target_ship["forward_damage_multiplier"]

		var target_id = target_ship["id"]
		if not pending_damage.has(target_id):
			pending_damage[target_id] = 0.0
		pending_damage[target_id] += damage_amount

		_add_shot_effect(source_ship["position"], target_ship["position"], event_data["kind"])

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

		var col_diff = abs(source_ship["column"] - target_ship["column"])
		if col_diff > 1:
			continue

		var y_diff = target_ship["position"].y - source_ship["position"].y
		if source_ship["side"] == "player" and y_diff >= 0:
			continue
		if source_ship["side"] == "enemy" and y_diff <= 0:
			continue

		var vertical_distance = abs(y_diff)
		if vertical_distance > source_ship["range"]:
			continue

		candidates.append({
			"ship": target_ship,
			"distance": vertical_distance
		})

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


func _check_end_of_combat():
	var player_active = false
	var enemy_active = false

	for ship in ships:
		if ship["side"] == "player" and ship["alive"] and not ship["escaped"]:
			player_active = true
		if ship["side"] == "enemy" and ship["alive"] and not ship["escaped"]:
			enemy_active = true

	if player_active and enemy_active:
		return

	phase = Phase.RESULT
	info_label.text = "Result phase"
	hint_label.text = "Adjust placement, then retry."

	var enemies_destroyed = 0
	var enemies_escaped = 0
	var player_hp_left = 0.0

	for ship in ships:
		if ship["side"] == "enemy":
			if ship["alive"] and ship["escaped"]:
				enemies_escaped += 1
			if not ship["alive"]:
				enemies_destroyed += 1
		if ship["side"] == "player" and ship["alive"] and not ship["escaped"]:
			player_hp_left += maxf(0.0, ship["hp"])

	result_label.text = "Enemies destroyed: %s\nEnemies escaped: %s\nPlayer HP left: %s" % [
		enemies_destroyed,
		enemies_escaped,
		round(player_hp_left)
	]
	result_label.visible = true
	retry_button.visible = true


func _update_ship_nodes():
	for ship in ships:
		var node = ship["node"]
		node.visible = ship["alive"] and not ship["escaped"]
		if not node.visible:
			continue

		node.global_position = ship["position"]
		var hp_ratio = clampf(ship["hp"] / ship["max_hp"], 0.0, 1.0)
		var hp_bar: ColorRect = node.get_node("HPBar")
		hp_bar.size.x = 48.0 * hp_ratio


func _add_shot_effect(from_pos: Vector2, to_pos: Vector2, kind: String):
	var line = Line2D.new()
	line.width = 3.0
	line.default_color = Color(1.0, 0.95, 0.3, 0.95)
	if kind == "side":
		line.default_color = Color(1.0, 0.4, 0.2, 0.95)
		line.width = 5.0
	line.add_point(from_pos)
	line.add_point(to_pos)
	effects_layer.add_child(line)
	shots.append({"line": line, "ttl": 0.09})


func _update_effects(delta: float):
	for i in range(shots.size() - 1, -1, -1):
		var shot_data = shots[i]
		shot_data["ttl"] -= delta
		if shot_data["ttl"] <= 0.0:
			shot_data["line"].queue_free()
			shots.remove_at(i)
		else:
			shots[i] = shot_data


func _refresh_setup_preview():
	_clear_children(preview_layer)

	for enemy_data in enemy_roster:
		var enemy_ship = _create_preview_ship(enemy_data["type"], "enemy")
		enemy_ship.global_position = _cell_center("enemy", enemy_data["column"], enemy_data["row"])
		preview_layer.add_child(enemy_ship)

	for slot_data in inventory_slots:
		if slot_data["cell"] == null:
			continue
		var ship = _create_preview_ship(slot_data["type"], "player")
		ship.global_position = _cell_center("player", slot_data["cell"]["column"], slot_data["cell"]["row"])
		preview_layer.add_child(ship)

	queue_redraw()


func _create_preview_ship(ship_type: String, side: String) -> Node2D:
	var node = Node2D.new()
	var stats: Dictionary = PrototypeShipData.SHIP_STATS[ship_type]

	var sprite = Sprite2D.new()
	var texture = load(stats["texture"])
	if texture:
		sprite.texture = texture
	sprite.scale = stats["scale"] * SETUP_SHIP_SCALE
	sprite.modulate = stats["tint"]
	if side == "enemy":
		sprite.rotation = PI
	node.add_child(sprite)

	return node


func _draw_grid():
	var grid_color = Color(0.7, 0.7, 0.9, 0.33)
	var row_colors = {
		"player": Color(0.2, 1.0, 0.25, 0.1),
		"enemy": Color(1.0, 0.25, 0.2, 0.1)
	}

	for side in ["player", "enemy"]:
		for row in range(1, GRID_ROWS_PER_SIDE + 1):
			for col in range(1, GRID_COLUMNS + 1):
				var center = _cell_center(side, col, row)
				var rect = Rect2(center - Vector2(38, 28), Vector2(76, 56))
				draw_rect(rect, row_colors[side], true)
				draw_rect(rect, grid_color, false, 2.0)


func _try_place_from_point(point: Vector2):
	var player_cell = _cell_from_point("player", point)
	if player_cell == null:
		return

	var key = _cell_key(player_cell["column"], player_cell["row"])
	var previous_cell = inventory_slots[selected_slot_index]["cell"]
	if previous_cell != null:
		cell_assignments.erase(_cell_key(previous_cell["column"], previous_cell["row"]))

	if cell_assignments.has(key) and cell_assignments[key] != selected_slot_index:
		var other_slot = int(cell_assignments[key])
		inventory_slots[other_slot]["cell"] = null

	inventory_slots[selected_slot_index]["cell"] = player_cell
	cell_assignments[key] = selected_slot_index

	_refresh_inventory_ui()
	_refresh_setup_preview()


func _cell_from_point(side: String, point: Vector2):
	for row in range(1, GRID_ROWS_PER_SIDE + 1):
		for col in range(1, GRID_COLUMNS + 1):
			var center = _cell_center(side, col, row)
			var rect = Rect2(center - Vector2(40, 30), Vector2(80, 60))
			if rect.has_point(point):
				return {"column": col, "row": row}
	return null


func _cell_center(side: String, column: int, row: int) -> Vector2:
	var x = _column_to_x(column)
	if side == "player":
		return Vector2(x, player_row1_y + ((row - 1) * ROW_OFFSET))
	return Vector2(x, enemy_row1_y - ((row - 1) * ROW_OFFSET))


func _column_to_x(column: int) -> float:
	var margin = 90.0
	var clamped_column = clampi(column, 1, GRID_COLUMNS)
	var usable_width = (right_x - left_x) - (2.0 * margin)
	var step = usable_width / float(GRID_COLUMNS - 1)
	return left_x + margin + ((clamped_column - 1) * step)


func _cell_key(column: int, row: int) -> String:
	return "%s_%s" % [column, row]


func _clear_children(parent_node: Node):
	for child in parent_node.get_children():
		child.queue_free()
