extends "res://Scenes/Maps/Fight_node_2_portrait.gd"
# Crossfire: two fleets launch wave after wave, and ships that get through damage the enemy base.
# The rules are in crossfire_match.gd. This is the Combat Test screen, with the formation still
# editable during the battle: the faint ships in each zone are the next wave.

const CrossfireMatch = preload("res://Scenes/Battle/crossfire_match.gd")

const INTERVALS := [20.0, 10.0]
# Ship types the player can change between two waves.
const CHANGES_PER_WAVE := 1
const NEXT_WAVE_OPACITY := 0.45
const BASE_BAR_HEIGHT := 18.0
const BASE_COLORS := {"player": Color(0.35, 0.9, 0.5), "enemy": Color(1.0, 0.4, 0.4)}
const BASE_BLAST_RADIUS := 50.0

var game: CrossfireMatch
var interval: float = INTERVALS[0]
var paused := false
# Type of each player ship in the last wave, by loadout id. Compared to count the changes made since.
var launched_types := {}

var interval_button: Button
var news_label: Label # At the top during a match: what the enemy changes.


func _build_layout() -> void:
	enemy_zone_depth = CrossfireMatch.BASE_DEPTH
	super()


func _build_ui() -> void:
	super()
	# The Start button makes room for the interval above it. During a match, it pauses.
	interval_button = Button.new()
	interval_button.position = start_button.position
	interval_button.size = Vector2(start_button.size.x, 48.0)
	interval_button.pressed.connect(_on_interval_pressed)
	ui_layer.add_child(interval_button)
	start_button.position.y += 56.0
	start_button.size.y -= 56.0

	news_label = Label.new()
	news_label.position = fleet_select.position
	news_label.size = fleet_select.size
	news_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	news_label.clip_text = true
	ui_layer.add_child(news_label)


func _set_phase(new_phase: Phase) -> void:
	super(new_phase)
	var in_setup = phase == Phase.SETUP
	paused = false
	setup_layer.modulate = Color.WHITE if in_setup else Color(1, 1, 1, NEXT_WAVE_OPACITY)
	interval_button.visible = in_setup
	fleet_select.visible = in_setup
	news_label.visible = not in_setup
	start_button.visible = phase != Phase.RESULT
	_refresh_setup_state()


func _refresh_setup_state() -> void:
	super()
	interval_button.text = "Wave: %d s" % interval
	if phase == Phase.COMBAT:
		start_button.disabled = false
		start_button.text = "Resume" if paused else "Pause"
		_refresh_status()
	else:
		start_button.text = "Start"


func _can_edit() -> bool:
	return phase != Phase.RESULT


func _process(delta: float) -> void:
	if paused:
		return
	super(delta)
	if phase == Phase.COMBAT:
		_refresh_status()


func _refresh_status() -> void:
	if game == null:
		return
	var change = "Drag a ship from here onto yours to swap it" if _can_take_from_tray() else "Ship already changed for this wave"
	status_label.text = "Wave %d, next in %d s. %s" % [game.wave, ceili(game.time_to_next_wave()), change]


func _on_interval_pressed() -> void:
	interval = INTERVALS[(INTERVALS.find(interval) + 1) % INTERVALS.size()]
	_refresh_setup_state()


func _on_start_pressed() -> void:
	if phase == Phase.COMBAT:
		paused = not paused
		_refresh_setup_state()
		return
	super()


# --- Match ---

func _spawn_sim_battle() -> void:
	game = CrossfireMatch.new(interval, _formation(), enemy_roster)
	sim = game.sim
	launched_types.clear()
	news_label.text = "Next enemy wave: no change"


func _step_combat() -> void:
	if game.is_launch_due():
		game.player_formation = _formation()
	game.step()
	if not game.launched.is_empty():
		_on_wave_launched()
	_show_combat_step()

	for hit in game.base_hits:
		_show_base_hit(hit)
	if game.result != CrossfireMatch.Result.NONE:
		_finish_combat()


func _on_wave_launched() -> void:
	for ship in game.launched:
		_add_display(ship)
	launched_types.clear()
	for s in loadout_ships:
		if _is_committed(s):
			launched_types[s["id"]] = s["type"]

	enemy_roster = game.enemy_formation
	_refresh_enemy_preview()
	if game.enemy_change.is_empty():
		news_label.text = "Next enemy wave: no change"
	else:
		news_label.text = "Next enemy wave: %s becomes %s" % [game.enemy_change["from"], game.enemy_change["to"]]
	_refresh_setup_state()


# The player's next wave. A ship being moved still counts where it was.
func _formation() -> Array:
	var formation = []
	for s in loadout_ships:
		if _is_committed(s):
			formation.append({"type": s["type"], "place": s["place"] if s["place"] != null else dragging_from_place})
	return formation


# False only for a ship still being dragged from the tray.
func _is_committed(s: Dictionary) -> bool:
	return s["place"] != null or dragging_from_place != null


func _show_base_hit(hit: CrossfireMatch.BaseHit) -> void:
	var target = "enemy" if hit.ship.is_player else "player"
	var forward = -1.0 if hit.ship.is_player else 1.0
	effects.blast(Vector2(hit.ship.x, hit.ship.y), BASE_BLAST_RADIUS, "player" if hit.ship.is_player else "enemy")
	# The number floats up from inside the field, so that it stays on screen.
	effects.show_damage({"side": target, "shown_pos": Vector2(hit.ship.x, hit.ship.y - (forward * 70.0))}, hit.damage, false)
	queue_redraw()


func _finish_combat() -> void:
	var title = {
		CrossfireMatch.Result.PLAYER: "VICTORY",
		CrossfireMatch.Result.ENEMY: "DEFEAT",
		CrossfireMatch.Result.DRAW: "DRAW"
	}[game.result]
	result_label.text = "%s\n\nYour base: %d HP\nEnemy base: %d HP\nWaves: %d\nTime: %d min %02d s" % [
		title, _shown_base_hp("player"), _shown_base_hp("enemy"), game.wave, int(game.time()) / 60, int(game.time()) % 60
	]
	_cancel_drag()
	selected_ship_id = -1
	news_label.text = ""
	_set_phase(Phase.RESULT)


# Rounded up, so that a base never shows 0 HP while it stands.
func _shown_base_hp(side: String) -> int:
	if game == null or phase == Phase.SETUP:
		return int(CrossfireMatch.BASE_HP)
	return ceili(maxf(game.player_base_hp if side == "player" else game.enemy_base_hp, 0.0))


# --- Changing the formation ---

# In setup, everything is free. During a match, one ship can change type before each wave.
func _can_take_from_tray() -> bool:
	return phase == Phase.SETUP or _changed_ids().size() < CHANGES_PER_WAVE


func _changed_ids() -> Array:
	return loadout_ships.filter(func(s): return _is_committed(s) and launched_types.get(s["id"], "") != s["type"]).map(func(s): return s["id"])


# The ship that a ship dragged from the tray would replace, or null.
func _swap_target():
	if dragging_ship_id == -1 or dragging_from_place != null:
		return null
	return _ship_at(_loadout_ship(dragging_ship_id)["node"].global_position)


func _dragged_place():
	var target = _swap_target()
	return target["place"] if target != null else super()


func _is_valid_place(place) -> bool:
	if _swap_target() != null:
		return true
	if loadout_ships.size() > MAX_PLAYER_SHIPS:
		return false # The fleet is full: a new ship can only replace another.
	return super(place)


func _finish_drag(point: Vector2) -> void:
	if dragging_ship_id == -1:
		return
	_move_dragged_ship(point)
	var target = _swap_target()
	if target != null:
		# The new ship takes the place and the identity of the old one.
		var s = _loadout_ship(dragging_ship_id)
		var id = target["id"]
		_place_ship(dragging_ship_id, target["place"])
		_remove_ship_from_setup(id)
		s["id"] = id
		selected_ship_id = id
		dragging_ship_id = -1
		_refresh_setup_state()
	elif phase == Phase.COMBAT and dragging_from_place != null and not _is_valid_place(_dragged_place()):
		_cancel_drag() # Ships cannot be removed during a match.
	else:
		super(point)


# Puts a moved ship back, or drops a ship taken from the tray.
func _cancel_drag() -> void:
	if dragging_ship_id == -1:
		return
	if dragging_from_place != null:
		_place_ship(dragging_ship_id, dragging_from_place)
	else:
		_remove_ship_from_setup(dragging_ship_id)
		selected_ship_id = -1
	dragging_ship_id = -1
	_refresh_setup_state()


# --- Drawing ---

func _draw() -> void:
	super()
	for side in ["player", "enemy"]:
		_draw_base(side)
	if phase == Phase.COMBAT and not game.enemy_change.is_empty():
		var place = enemy_roster[game.enemy_change["index"]]["place"]
		draw_arc(_place_to_screen("enemy", place), 40.0, 0.0, TAU, 32, Color(1.0, 0.6, 0.2), 3.0)


# The base is its own HP bar, along the back edge of the zone.
func _draw_base(side: String) -> void:
	var zone = _zone_rect(side)
	var top = zone.position.y if side == "enemy" else zone.end.y - BASE_BAR_HEIGHT
	var bar = Rect2(zone.position.x, top, zone.size.x, BASE_BAR_HEIGHT)
	var hp = _shown_base_hp(side)
	var color: Color = BASE_COLORS[side]
	draw_rect(bar, Color(0.03, 0.03, 0.05, 0.9), true)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * hp / CrossfireMatch.BASE_HP, bar.size.y)), color.darkened(0.35), true)
	draw_rect(bar, color, false, 2.0)
	var text = "%s: %d HP" % ["Your base" if side == "player" else "Enemy base", hp]
	draw_string(ThemeDB.fallback_font, Vector2(bar.position.x, bar.end.y - 4.0), text, HORIZONTAL_ALIGNMENT_CENTER, bar.size.x, 14)
