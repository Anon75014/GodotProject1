extends Node2D

const PrototypeShipData = preload("res://Custom_Ressources/PrototypeShipData.gd")
const CombatSim = preload("res://Scenes/Battle/combat_sim.gd")
const Placement = preload("res://Scenes/Battle/placement.gd")
const WeaponShape = preload("res://Scenes/Battle/weapon_shape.gd")
const ShipView = preload("res://Scenes/Battle/ship_view.gd")
const BattleEffects = preload("res://Scenes/Battle/battle_effects.gd")

const MAX_PLAYER_SHIPS := 4

# Space drawn around the zones so that ships on their edge fit inside.
const ZONE_PADDING := 55.0
# How far from a ship's center a touch still picks it up.
const PICK_DISTANCE := 60.0
# Time between the moment no more shots are possible and the result screen.
const END_DELAY := 1.0

const TOP_BAR_HEIGHT := 50.0
const TRAY_HEIGHT := 170.0
const UI_MARGIN := 10.0

const BACKGROUND_TEXTURES := [
	"res://Assets/Background/Starfield_background.png",
	"res://Assets/Background/stars_texture.png",
	"res://Assets/Background/galaxy.png"
]
const NEBULA_TEXTURES := [
	"res://Assets/Background/dark-nebula_nx.png",
	"res://Assets/Background/dark-nebula_ny.png",
	"res://Assets/Background/dark-nebula_nz.png",
	"res://Assets/Background/dark-nebula_px.png",
	"res://Assets/Background/dark-nebula_py.png",
	"res://Assets/Background/dark-nebula_pz.png"
]
# Chance of a nebula background; otherwise one of BACKGROUND_TEXTURES.
const NEBULA_CHANCE := 0.8
# Backgrounds too bright for the shots to stand out: 1 is unchanged, 0 is black.
const BACKGROUND_BRIGHTNESS := {"res://Assets/Background/dark-nebula_nz.png": 0.45}

enum Phase { SETUP, COMBAT, RESULT }

var phase: Phase = Phase.SETUP
var enemy_zone_depth := 110.0
var accumulator := 0.0
var end_timer := 0.0

var battle_rect: Rect2
var top_bar_rect: Rect2
var tray_rect: Rect2
var unit_to_px := 1.0
var unit_origin_px := Vector2.ZERO

var selected_fleet_name: String = PrototypeShipData.FLEET_ORDER[0]
var enemy_roster: Array = []

var next_loadout_id := 1
# "place" is a Placement place, or null while the ship is being dragged.
var loadout_ships: Array = []
var last_setup_snapshot: Dictionary = {}

var dragging_ship_id := -1
var dragging_offset := Vector2.ZERO
var dragging_from_place = null # Where the dragged ship came from, or null if it came from the tray.
var selected_ship_id := -1 # Its attack range is shown.

var sim: CombatSim
var displays: Array = [] # What is shown for each ship. The index is the ship id.

var setup_layer: Node2D
var tray_layer: Node2D
var combat_layer: Node2D
var effects: BattleEffects

var ui_layer: CanvasLayer
var tray_labels: Control
var status_label: Label
var result_panel: PanelContainer
var result_label: Label
var fleet_select: OptionButton
var start_button: Button


func setup(_root_node: Node, _allies_val: int, _enemies_val: int = -1):
	return self


func _ready() -> void:
	_randomize_background()
	_build_layout()
	_create_layers()
	_build_ui()
	_set_enemy_fleet(selected_fleet_name)
	_set_phase(Phase.SETUP)


func _randomize_background() -> void:
	if not has_node("TextureRect"):
		return
	var bg: TextureRect = $"TextureRect"
	var choices = NEBULA_TEXTURES if randf() < NEBULA_CHANCE else BACKGROUND_TEXTURES
	var path: String = choices.pick_random()
	var tex = load(path)
	if tex:
		bg.texture = tex
		var brightness: float = BACKGROUND_BRIGHTNESS.get(path, 1.0)
		bg.self_modulate = Color(brightness, brightness, brightness)


func _build_layout() -> void:
	var screen = get_viewport_rect()
	top_bar_rect = Rect2(screen.position, Vector2(screen.size.x, TOP_BAR_HEIGHT))
	tray_rect = Rect2(screen.position.x, screen.end.y - TRAY_HEIGHT, screen.size.x, TRAY_HEIGHT)
	battle_rect = Rect2(screen.position.x, top_bar_rect.end.y, screen.size.x, tray_rect.position.y - top_bar_rect.end.y)

	var field_height = CombatSim.FRONT_DISTANCE + enemy_zone_depth + Placement.ZONE_DEPTH + (ZONE_PADDING * 2.0)
	unit_to_px = minf(
		(battle_rect.size.x - (UI_MARGIN * 2.0)) / CombatSim.FIELD_WIDTH,
		battle_rect.size.y / field_height
	)

	# Unit (0, 0) is the left end of the enemy front line.
	var field_top_left = battle_rect.get_center() - (Vector2(CombatSim.FIELD_WIDTH, field_height) * unit_to_px * 0.5)
	unit_origin_px = field_top_left + (Vector2(0.0, enemy_zone_depth + ZONE_PADDING) * unit_to_px)


func _create_layers() -> void:
	tray_layer = _create_layer("TrayLayer")
	setup_layer = _create_layer("SetupLayer")
	combat_layer = _create_layer("CombatLayer")
	effects = BattleEffects.new()
	effects.name = "Effects"
	effects.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	effects.unit_to_screen = _unit_to_screen
	effects.shot_landed.connect(_on_shot_landed)
	add_child(effects)


func _create_layer(layer_name: String) -> Node2D:
	var layer = Node2D.new()
	layer.name = layer_name
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(layer)
	return layer


func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)

	fleet_select = OptionButton.new()
	fleet_select.position = top_bar_rect.position + Vector2(UI_MARGIN, 3.0)
	fleet_select.size = Vector2(400.0, TOP_BAR_HEIGHT - 6.0)
	for fleet_name in PrototypeShipData.FLEET_ORDER:
		fleet_select.add_item("Enemy: %s" % fleet_name)
	fleet_select.get_popup().add_theme_font_size_override("font_size", 20)
	fleet_select.get_popup().add_theme_constant_override("v_separation", 24)
	fleet_select.item_selected.connect(func(index): _on_fleet_selected(PrototypeShipData.FLEET_ORDER[index]))
	ui_layer.add_child(fleet_select)

	var menu_button = Button.new()
	menu_button.text = "Menu"
	menu_button.size = Vector2(100.0, TOP_BAR_HEIGHT - 6.0)
	menu_button.position = Vector2(top_bar_rect.end.x - UI_MARGIN - 100.0, top_bar_rect.position.y + 3.0)
	menu_button.pressed.connect(_go_to_menu)
	ui_layer.add_child(menu_button)

	status_label = Label.new()
	status_label.position = tray_rect.position + Vector2(UI_MARGIN, 6.0)
	ui_layer.add_child(status_label)

	tray_labels = Control.new()
	tray_labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(tray_labels)
	for i in range(PrototypeShipData.SHIP_TYPE_ORDER.size()):
		var ship_type = PrototypeShipData.SHIP_TYPE_ORDER[i]
		var slot = _tray_slot_rect(i)

		var icon = _create_setup_ship_node(ship_type, "player")
		icon.position = slot.get_center() - Vector2(0.0, 12.0)
		tray_layer.add_child(icon)

		var name_label = Label.new()
		name_label.text = ship_type
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.position = Vector2(slot.position.x, slot.end.y - 26.0)
		name_label.size = Vector2(slot.size.x, 24.0)
		tray_labels.add_child(name_label)

	var slot = _tray_slot_rect(0)
	start_button = Button.new()
	start_button.text = "Start"
	start_button.add_theme_font_size_override("font_size", 24)
	start_button.size = Vector2(150.0, slot.size.y)
	start_button.position = Vector2(tray_rect.end.x - UI_MARGIN - 150.0, slot.position.y)
	start_button.pressed.connect(_on_start_pressed)
	ui_layer.add_child(start_button)

	_build_result_panel()


func _build_result_panel() -> void:
	result_panel = PanelContainer.new()
	result_panel.size = Vector2(360.0, 280.0)
	result_panel.position = battle_rect.get_center() - (result_panel.size * 0.5)
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.07, 0.12, 0.95)
	style.border_color = Color(0.7, 0.85, 1.0, 0.8)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(20)
	result_panel.add_theme_stylebox_override("panel", style)
	ui_layer.add_child(result_panel)

	var content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 16)
	result_panel.add_child(content)

	var title = Label.new()
	title.text = "End of battle"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	content.add_child(title)

	result_label = Label.new()
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	result_label.add_theme_font_size_override("font_size", 20)
	content.add_child(result_label)

	var retry_button = Button.new()
	retry_button.text = "Retry"
	retry_button.custom_minimum_size = Vector2(0.0, 64.0)
	retry_button.add_theme_font_size_override("font_size", 24)
	retry_button.pressed.connect(_on_retry_pressed)
	content.add_child(retry_button)


# When ships can be dragged.
func _can_edit() -> bool:
	return phase == Phase.SETUP


func _set_phase(new_phase: Phase) -> void:
	phase = new_phase
	var in_setup = phase == Phase.SETUP
	setup_layer.visible = _can_edit()
	tray_layer.visible = _can_edit()
	tray_labels.visible = _can_edit()
	start_button.visible = in_setup
	fleet_select.disabled = not in_setup
	result_panel.visible = phase == Phase.RESULT

	if phase == Phase.COMBAT:
		status_label.text = "Battle in progress"
	elif phase == Phase.RESULT:
		status_label.text = "Battle over"
	_refresh_setup_state()


func _process(delta: float) -> void:
	if phase == Phase.COMBAT:
		accumulator += delta
		while accumulator >= CombatSim.FIXED_DT:
			_step_combat()
			if phase != Phase.COMBAT:
				break
			accumulator -= CombatSim.FIXED_DT

	_update_displays(delta)
	effects.advance(delta)


func _draw() -> void:
	_draw_panels()
	_draw_zones()
	if _can_edit():
		_draw_tray_slots()
		_draw_attack_range()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_go_to_menu()
		return

	if not _can_edit():
		return

	# Touch arrives here as mouse events (Godot's "emulate mouse from touch", on by default).
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_try_begin_drag(event.position)
		else:
			_finish_drag(event.position)
	elif event is InputEventMouseMotion:
		_move_dragged_ship(event.position)


func _go_to_menu() -> void:
	get_tree().change_scene_to_file("res://Scenes/Menus/start_screen.tscn")
	queue_free()


func _on_fleet_selected(fleet_name: String) -> void:
	if phase != Phase.SETUP:
		return
	selected_fleet_name = fleet_name
	_set_enemy_fleet(fleet_name)
	_refresh_setup_state()


func _set_enemy_fleet(fleet_name: String) -> void:
	enemy_roster = PrototypeShipData.ENEMY_FLEETS[fleet_name].duplicate(true)
	_refresh_enemy_preview()


func _add_loadout_ship(ship_type: String, place) -> int:
	var node = _create_setup_ship_node(ship_type, "player")
	setup_layer.add_child(node)
	var ship_id = next_loadout_id
	next_loadout_id += 1
	loadout_ships.append({"id": ship_id, "type": ship_type, "place": null, "node": node})
	if place != null:
		_place_ship(ship_id, place)
	return ship_id


func _place_ship(ship_id: int, place: Vector2) -> void:
	var s = _loadout_ship(ship_id)
	s["place"] = place
	s["node"].modulate = Color.WHITE
	s["node"].global_position = _place_to_screen("player", place)


func _on_start_pressed() -> void:
	if not _can_start():
		return

	last_setup_snapshot = _capture_setup_snapshot()
	selected_ship_id = -1
	accumulator = 0.0
	end_timer = 0.0
	_set_phase(Phase.COMBAT)
	_clear_children(combat_layer)
	effects.clear()
	displays.clear()
	_spawn_sim_battle()


func _on_retry_pressed() -> void:
	if last_setup_snapshot.is_empty():
		return
	_restore_setup_snapshot(last_setup_snapshot)
	displays.clear()
	_clear_children(combat_layer)
	effects.clear()
	_set_phase(Phase.SETUP)


func _can_start() -> bool:
	return dragging_ship_id == -1 and not loadout_ships.is_empty()


func _refresh_setup_state() -> void:
	fleet_select.select(PrototypeShipData.FLEET_ORDER.find(selected_fleet_name))
	if phase == Phase.SETUP:
		status_label.text = "Drag ships into your zone (%d/%d)" % [_placed_positions().size(), MAX_PLAYER_SHIPS]

	# Dim the tray when no ship can be taken from it.
	var tray_tint = Color.WHITE if _can_take_from_tray() else Color(1, 1, 1, 0.35)
	tray_layer.modulate = tray_tint
	tray_labels.modulate = tray_tint

	for s in loadout_ships:
		s["node"].set_selected(s["id"] == selected_ship_id)
	start_button.disabled = not _can_start()
	queue_redraw()


func _capture_setup_snapshot() -> Dictionary:
	var ships_snapshot: Array = []
	for s in loadout_ships:
		ships_snapshot.append({"type": s["type"], "place": s["place"]})
	return {
		"fleet": selected_fleet_name,
		"ships": ships_snapshot
	}


func _restore_setup_snapshot(snapshot: Dictionary) -> void:
	_clear_player_setup_ships()
	loadout_ships.clear()
	next_loadout_id = 1

	selected_fleet_name = snapshot["fleet"]
	_set_enemy_fleet(selected_fleet_name)

	for ship_data in snapshot.get("ships", []):
		_add_loadout_ship(ship_data["type"], ship_data["place"])


func _clear_player_setup_ships() -> void:
	for s in loadout_ships:
		if is_instance_valid(s["node"]):
			s["node"].queue_free()


func _refresh_enemy_preview() -> void:
	for c in setup_layer.get_children():
		if c.is_in_group("enemy_preview"):
			c.queue_free()

	for e in enemy_roster:
		var node = _create_setup_ship_node(e["type"], "enemy")
		node.add_to_group("enemy_preview")
		node.global_position = _place_to_screen("enemy", e["place"])
		setup_layer.add_child(node)


func _create_setup_ship_node(ship_type: String, side: String) -> Node2D:
	var view = ShipView.new()
	view.setup(ship_type, side)
	return view


func _tray_slot_rect(index: int) -> Rect2:
	return Rect2(tray_rect.position + Vector2(UI_MARGIN + (index * 120.0), 36.0), Vector2(112.0, 124.0))


func _try_begin_drag(point: Vector2) -> void:
	if dragging_ship_id != -1:
		return

	# Pick up a placed ship.
	var s = _ship_at(point)
	if s != null:
		dragging_ship_id = s["id"]
		selected_ship_id = s["id"]
		dragging_from_place = s["place"]
		dragging_offset = s["node"].global_position - point
		s["place"] = null
		s["node"].move_to_front()
		_refresh_setup_state()
		return

	# Touching anything else hides the attack range and HP.
	selected_ship_id = -1
	_refresh_setup_state()

	# Take a new ship from the tray.
	if not _can_take_from_tray():
		return
	for i in range(PrototypeShipData.SHIP_TYPE_ORDER.size()):
		if _tray_slot_rect(i).has_point(point):
			dragging_ship_id = _add_loadout_ship(PrototypeShipData.SHIP_TYPE_ORDER[i], null)
			selected_ship_id = dragging_ship_id
			dragging_from_place = null
			dragging_offset = Vector2.ZERO
			_move_dragged_ship(point)
			_refresh_setup_state()
			return


func _can_take_from_tray() -> bool:
	return loadout_ships.size() < MAX_PLAYER_SHIPS


func _move_dragged_ship(point: Vector2) -> void:
	if dragging_ship_id == -1:
		return
	var s = _loadout_ship(dragging_ship_id)
	s["node"].global_position = point + dragging_offset
	s["node"].modulate = Color.WHITE if _is_valid_place(_dragged_place()) else Color(1.0, 0.35, 0.35, 0.8)
	queue_redraw()


func _finish_drag(point: Vector2) -> void:
	if dragging_ship_id == -1:
		return

	_move_dragged_ship(point)
	var place = _dragged_place()
	if not _is_valid_place(place):
		# On the field: go back to where the ship came from. Off the field: remove it.
		var is_on_field = battle_rect.has_point(_loadout_ship(dragging_ship_id)["node"].global_position)
		place = dragging_from_place if is_on_field else null

	if place != null:
		_place_ship(dragging_ship_id, place)
	else:
		_remove_ship_from_setup(dragging_ship_id)
		selected_ship_id = -1

	dragging_ship_id = -1
	_refresh_setup_state()


# Where the dragged ship would land, or null outside the player zone.
func _dragged_place():
	var at: Vector2 = _loadout_ship(dragging_ship_id)["node"].global_position
	if not _zone_rect("player").has_point(at):
		return null
	var unit_pos = (at - unit_origin_px) / unit_to_px
	return Placement.snap(Vector2(unit_pos.x, unit_pos.y - CombatSim.FRONT_DISTANCE))


func _is_valid_place(place) -> bool:
	return place != null and Placement.is_far_enough(place, _placed_positions())


func _placed_positions() -> Array:
	return loadout_ships.filter(func(s): return s["place"] != null).map(func(s): return s["place"])


# The closest placed ship within reach of a touch, or null.
func _ship_at(point: Vector2):
	var best = null
	var best_distance = PICK_DISTANCE * unit_to_px
	for s in loadout_ships:
		var distance = s["node"].global_position.distance_to(point)
		if s["place"] != null and distance <= best_distance:
			best = s
			best_distance = distance
	return best


func _remove_ship_from_setup(ship_id: int) -> void:
	var s = _loadout_ship(ship_id)
	s["node"].queue_free()
	loadout_ships.remove_at(_loadout_index_by_id(ship_id))


func _loadout_ship(ship_id: int) -> Dictionary:
	return loadout_ships[_loadout_index_by_id(ship_id)]


func _loadout_index_by_id(ship_id: int) -> int:
	for i in range(loadout_ships.size()):
		if loadout_ships[i]["id"] == ship_id:
			return i
	return -1


func _spawn_sim_battle() -> void:
	sim = CombatSim.new()
	for s in loadout_ships:
		_add_combat_ship("player", s["type"], s["place"])
	for e in enemy_roster:
		_add_combat_ship("enemy", e["type"], e["place"])


func _add_combat_ship(side: String, ship_type: String, place: Vector2) -> void:
	_add_display(sim.add_ship(side == "player", ship_type, place))


func _add_display(ship: CombatSim.Ship) -> void:
	var side = "player" if ship.is_player else "enemy"
	var view = ShipView.new()
	view.setup(ship.type, side)
	combat_layer.add_child(view)

	# shown_pos, shown_hp and shown_shield lag behind the simulation until shots visibly land.
	displays.append({
		"ship": ship,
		"type": ship.type,
		"side": side,
		"node": view,
		"shown_pos": Vector2(ship.x, ship.y),
		"shown_hp": ship.hp,
		"shown_shield": ship.shield,
		"exploded": false
	})


func _step_combat() -> void:
	sim.step()
	_show_combat_step()

	# Survivors keep flying for a moment so the player can see how it ended.
	if sim.no_more_shots_possible():
		end_timer += CombatSim.FIXED_DT
		if end_timer >= END_DELAY:
			_finish_combat()


# Shows the shots and explosions of the last simulation step.
func _show_combat_step() -> void:
	for hit in sim.hits:
		var source = displays[hit.source.id]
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


func _finish_combat() -> void:
	var result = sim.result()
	result_label.text = "Enemies destroyed: %d\nEnemies survived: %d\nYour HP left: %d" % [
		result["enemies_destroyed"],
		result["enemies_survived"],
		roundi(result["player_hp"])
	]
	_set_phase(Phase.RESULT)


func _update_displays(delta: float) -> void:
	for d in displays:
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
		d["node"].global_position = _unit_to_screen(d["shown_pos"])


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


func _draw_panels() -> void:
	draw_rect(top_bar_rect, Color(0.05, 0.07, 0.12, 0.85), true)
	draw_rect(tray_rect, Color(0.05, 0.07, 0.12, 0.85), true)


func _draw_zones() -> void:
	draw_rect(_zone_rect("enemy"), Color(0.23, 0.08, 0.11, 0.35), true)
	draw_rect(_zone_rect("player"), Color(0.07, 0.2, 0.12, 0.35), true)
	draw_rect(_zone_rect("enemy"), Color(1.0, 0.5, 0.5, 0.5), false, 2.0)
	draw_rect(_zone_rect("player"), Color(0.5, 1.0, 0.6, 0.5), false, 2.0)


# For the dragged or selected ship: the area each weapon covers, and the enemies it will sweep past.
func _draw_attack_range() -> void:
	if selected_ship_id == -1:
		return
	var s = _loadout_ship(selected_ship_id)
	var place = _dragged_place() if dragging_ship_id != -1 else s["place"]
	if place == null:
		return

	var is_valid = dragging_ship_id == -1 or _is_valid_place(place)
	var color = Color(0.45, 0.85, 1.0) if is_valid else Color(1.0, 0.3, 0.3)
	var at = Vector2(place.x, CombatSim.start_y(true, place.y))
	var weapons = PrototypeShipData.SHIP_STATS[s["type"]]["weapons"]
	for weapon in weapons:
		var opacity = 0.4 if weapon.get("minor", false) else 1.0
		for outline in WeaponShape.outlines(weapon["shape"]):
			_draw_range_shape(at, outline, color, opacity)

	# Where the ship will land, as wide as the minimum spacing.
	draw_arc(_unit_to_screen(at), Placement.MIN_SPACING * 0.5 * unit_to_px, 0.0, TAU, 32, Color(color, 0.8), 2.0)
	for e in enemy_roster:
		var side = absf(e["place"].x - place.x)
		if weapons.any(func(w): return WeaponShape.covers(w["shape"], side)):
			draw_arc(_place_to_screen("enemy", e["place"]), 36.0, 0.0, TAU, 32, Color(1.0, 0.85, 0.3, 0.9), 2.5)


# One outline around a ship at `at`, in units, cut at the edges of the battlefield.
func _draw_range_shape(at: Vector2, outline: PackedVector2Array, color: Color, opacity: float) -> void:
	var points = PackedVector2Array()
	for point in outline:
		points.append(_unit_to_screen(at + point))
	var field = PackedVector2Array([
		battle_rect.position, Vector2(battle_rect.end.x, battle_rect.position.y),
		battle_rect.end, Vector2(battle_rect.position.x, battle_rect.end.y)
	])
	for piece in Geometry2D.intersect_polygons(points, field):
		draw_colored_polygon(piece, Color(color, 0.14 * opacity))
		piece.append(piece[0])
		draw_polyline(piece, Color(color, 0.5 * opacity), 1.5, true)


func _draw_tray_slots() -> void:
	for i in range(PrototypeShipData.SHIP_TYPE_ORDER.size()):
		var rect = _tray_slot_rect(i)
		draw_rect(rect, Color(0.08, 0.22, 0.16, 0.6), true)
		draw_rect(rect, Color(0.7, 1.0, 0.82, 0.55), false, 1.8)


func _zone_rect(side: String) -> Rect2:
	var top = CombatSim.FRONT_DISTANCE if side == "player" else -enemy_zone_depth
	var depth = Placement.ZONE_DEPTH if side == "player" else enemy_zone_depth
	return Rect2(
		_unit_to_screen(Vector2(0.0, top - ZONE_PADDING)),
		Vector2(CombatSim.FIELD_WIDTH, depth + (ZONE_PADDING * 2.0)) * unit_to_px
	)


func _place_to_screen(side: String, place: Vector2) -> Vector2:
	return _unit_to_screen(Vector2(place.x, CombatSim.start_y(side == "player", place.y)))


func _unit_to_screen(unit_pos: Vector2) -> Vector2:
	return Vector2(
		unit_origin_px.x + (unit_pos.x * unit_to_px),
		unit_origin_px.y + (unit_pos.y * unit_to_px)
	)


func _clear_children(parent_node: Node) -> void:
	for c in parent_node.get_children():
		c.queue_free()
