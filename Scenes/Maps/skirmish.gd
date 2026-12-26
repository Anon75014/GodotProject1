extends Node2D
# The skirmish screen, for Skirmish test and for the campaign. The player's fleet flies from left to right.
# The rules, prices and scouting are in skirmish_match.gd, the opponents in skirmish_ai.gd.
#
#   base (spawn) | turrets     combat area     enemy turrets | enemy base (spawn)
#                |                                      (in the fog)
#   -------------+--------------------------------------+----------------
#   fleet layout | shop                                 | menu
#
# The fleet layout shows the next wave, seen from above at a smaller scale. Next to it is what the player
# knows of the enemy fleet, facing it. The spawn area shows the same next wave at full size. Ships can be moved in
# either place. A click on a ship of the shop buys it. The selected ship shows its range, until the next click.
# During a fight, the next wave is only shown in the layout. Turrets are bought between fights.
#
# When a fight is over, the match waits until the player starts the next wave.
#
# The campaign (campaign.gd) fills "campaign" before it opens this screen, and waits for the "left" signal.
#
# Ships with an active upgrade glow in the combat area. Dragging from one slows time and aims; releasing fires.

const PrototypeShipData = preload("res://Custom_Ressources/PrototypeShipData.gd")
const CombatSim = preload("res://Scenes/Battle/combat_sim.gd")
const SkirmishMatch = preload("res://Scenes/Battle/skirmish_match.gd")
const SkirmishAI = preload("res://Scenes/Battle/skirmish_ai.gd")
const BattleBackground = preload("res://Scenes/Battle/battle_background.gd")
const BattleView = preload("res://Scenes/Battle/battle_view.gd")
const ShipView = preload("res://Scenes/Battle/ship_view.gd")
const Placement = preload("res://Scenes/Battle/placement.gd")
const WeaponShape = preload("res://Scenes/Battle/weapon_shape.gd")

const SCREEN_SIZE := Vector2(1920, 1080)
const BOTTOM_TOP := 730.0
const FIELD_SCALE := BOTTOM_TOP / CombatSim.FIELD_WIDTH # Pixels per unit.
# Both sides have the same space behind their front line. From the enemy front line to the left of the screen, in units.
const LEFT_EDGE := (SkirmishMatch.FRONT_DISTANCE + (SCREEN_SIZE.x / FIELD_SCALE)) * 0.5
# Space drawn around the zones so that ships on their edge fit inside.
const ZONE_PADDING := 55.0
const SPAWN_WIDTH := (LEFT_EDGE - SkirmishMatch.FRONT_DISTANCE + ZONE_PADDING) * FIELD_SCALE
const MENU_LEFT := 1480.0

# The bases fill the spawn areas, behind the ships.
# Each match picks one picture for each side. The number makes them equally bright: 1 is unchanged.
const BASE_FOLDER := "res://Assets/Bases/"
const BASE_PICTURES := {
	"player": {
		"Base_1.png": 1.0,
		"advanced_research_complex.png": 1.0,
		"luxury_space_colony.png": 0.7,
		"giant_interstellar_headquarters.png": 1.0
	},
	"enemy": {
		"cargo_trading_station.png": 1.4,
		"industrial_mining_station.png": 1.4,
		"deep_space_outpost.png": 1.3,
		"orbital_command_station.png": 1.0
	}
}
# Most pictures are not in Git, because of their licence. This one is, and replaces them when they are missing.
const OTHER_BRIGHTNESS := {"military_defence_station.png": 1.1, "massive_shipyard_station.png": 1.5} # Only in the campaign.
const DEFAULT_BASE_PICTURE := "Base_1.png"
const SAME_PICTURE := ["Base_1.png", "orbital_command_station.png"] # Two copies of one picture: never both in a match.
const BASE_SIZE := SPAWN_WIDTH - 6.0 # In pixels. The whole picture fits.
const BASE_TINTS := {"player": Color(0.42, 0.46, 0.5), "enemy": Color(0.6, 0.32, 0.32)}
const BASE_EDGE_FADE := 70.0 # The areas have a soft edge.
const BASE_BAR := Rect2(50.0, 50.0, SPAWN_WIDTH - 100.0, 14.0) # HP, for the player. The enemy's is mirrored.
const BASE_COLORS := {"player": Color(0.35, 0.9, 0.5), "enemy": Color(1.0, 0.4, 0.4)}
const BASE_BLAST_RADIUS := 50.0
const BASE_SHOT_TIME := 0.35
# The fog begins on the player's half of the map. Past the middle, it is night on the map and enemy units are hidden.
const NIGHT_SHADER := preload("res://Scenes/Maps/fog_of_war.gdshader")
const HIDE_UNITS_SHADER := preload("res://Scenes/Maps/fog_units.gdshader")
const NIGHT_COLOR := Color(0.03, 0.04, 0.1, 0.62)
const FOG_START := (SCREEN_SIZE.x / 2.0) - 220.0
const FOG_THICK := (SCREEN_SIZE.x / 2.0) + 80.0
# Ships and Sentries clear a circle around them, in units. Its edge is soft.
const SIGHT := SkirmishMatch.TURRET_SIGHT
const FOG_CLEAR_SHARE := 0.6
const FOG_SPEED := 1.2 # How fast circles open and close, per second.
const HIDDEN_HP_OPACITY := 0.45

# The two small fleet layouts.
const LAYOUT_SCALE := 0.41
const LAYOUT_TOP := BOTTOM_TOP + 36.0
const LAYOUT_MARGIN := 12.0
const PICK_DISTANCE := 60.0
const UNSCOUTED_OPACITY := 0.45

const PANEL_COLOR := Color(0.05, 0.07, 0.12, 0.92)
const FLEET_COLOR := Color(0.1, 0.24, 0.16, 0.95)
const SHOP_COLOR := Color(0.07, 0.11, 0.17, 0.95)
const MENU_COLOR := Color(0.02, 0.02, 0.04, 0.97)
const GOLD := Color(1.0, 0.85, 0.3)

const CARD_TOP := 838.0
const CARD_LEFT := SPAWN_WIDTH + 186.0
const CARD_SIZE := Vector2(304, 226)
const SHIP_TEXTS := {
	"Railgun": "Heavy shots from far away\nBeats Torpedo ships",
	"Torpedo": "Explosions that ignore armor\nBeats Bulwarks",
	"Bulwark": "Front armor, side volleys\nBeats Railguns"
}
# After a slow frame, the battle slows down instead of jumping ahead.
const MAX_FRAME_TIME := 0.1
# Aiming slows time down, but only for a few real seconds.
const AIM_SPEED := 0.2
const AIM_TIME := 3.0
# After the player fires, time stays slow until the damage is done: how fast it runs, and how long
# it stays slow in battle time. Then it returns to normal little by little.
const FIRE_SPEED := {"line": 0.25, "circle": 0.4, "shield": 0.25}
const FIRE_TIME := {"line": 0.5, "circle": 1.2, "shield": 0.35}
const SPEED_UP_TIME := 0.5 # Real seconds.
const AIM_PICK_DISTANCE := 70.0 # In units.
const AIM_CANCEL_DISTANCE := 40.0
const NOTICE_TIME := 1.5
const CLICK_DISTANCE := 6.0 # Below this distance in pixels, a press is a click and not a drag.
# After a fight, the next wave appears in the spawn area once the last explosions and damage numbers are gone.
const FLEET_DELAY := 0.25
const FLEET_FADE := 0.4
const ANY_OPPONENT := "Surprise me"

enum Phase { SETUP, COMBAT, BETWEEN_WAVES, RESULT }
enum Shop { SHIPS, PASSIVES, ACTIVES, DEFENSE }
# The tabs of the shop, in order. Passive upgrades are kept for the campaign: skirmishes do not sell them.
const SHOP_TABS := {Shop.SHIPS: "Ships", Shop.ACTIVES: "Active", Shop.DEFENSE: "Defense"}

# In a campaign only. NONE if the player leaves before the first wave.
signal left(result: SkirmishMatch.Result)

# Empty in Skirmish test. {"stations": {"player", "enemy"}, "opponent", "title", "outcomes": a text for each result}
var campaign := {}
var phase := Phase.SETUP
var paused := false
var accumulator := 0.0
var game: SkirmishMatch
var opponent_choice := ANY_OPPONENT
var opponent_style := ""
# What the player had bought when the match started, restored by "Play again".
var starting_ships: Array = [] # {"type", "place"}
var starting_passives: Array = []
var starting_turrets: Array = [] # Places.

# The ship being dragged: {"type", "ship", "from", "at", "offset", "has_moved", "was_selected"}. "ship" is null when it
# comes from the shop. "from" and "at" are on screen, "offset" is from the mouse to the ship, in units.
var drag := {}
var selected: SkirmishMatch.OwnedShip = null # Its range is shown.
var drag_view: ShipView
var ghost: ShipView # The dragged ship, where it will spawn.
var ghost_type := ""

# The turret being placed: {"turret", "from", "at", "has_moved", "was_selected"}. "turret" is null when it comes from the shop.
var turret_drag := {}
var selected_turret: SkirmishMatch.Turret = null # Its range is shown.
var active_drag := {} # The active upgrade being dragged to a ship: {"type", "at"}.
var aim := {} # The active upgrade being aimed: {"ship", "at", "elapsed"}.

var time_speed := 1.0 # Of the battle, on screen only. 1 is normal.
var slow_speed := 1.0 # While a shot of the player lands.
var slow_left := 0.0 # In battle time.

var battle_view: BattleView
var ghost_layer: Node2D
var fleet_layer: Node2D # The next wave, in the spawn area.
var fleet_views := {} # ShipView for each OwnedShip of the player.
var quiet_time := 0.0 # Since the last effects of the fight.
var layout_layers := {} # For "player" and "enemy": turned like the battle view, but small.
var layout_views := {} # ShipView for each OwnedShip shown in a layout.
var turret_views := {} # Turrets that will appear with the next wave.
var notices: Array = [] # Floating texts: {"at", "text", "elapsed"}.
var base_shots: Array = [] # {"from", "to", "side", "elapsed"}, on screen.
var overlay: Node2D # Drawn above the ships: shots at bases.
var night_layer: ColorRect # Darkens the map, under the ships.
var base_pictures := {} # The file shown for each side.
var base_textures := {}
var units_layer: CanvasGroup # Everything that the fog hides.
var top_layer: Node2D # Drawn above the fog.
var fog := 1.0 # 0 once the match is over: nothing is hidden any more.
var viewers := {} # The player's ships and Sentries that clear the fog, by ship id: {"at", "radius", "opening"}, in pixels.

var shop := Shop.SHIPS
var shop_tabs := {}
var tab_nodes := {} # For each tab, the nodes to show.
var price_labels := {} # For each tab, the price of each ship type.
var wave_label: Label
var base_labels := {}
var layout_labels := {}
var scrap_label: Label
var income_label: Label
var hint_label: Label
var opponent_select: OptionButton
var leave_button: Button
var give_up_dialog: ConfirmationDialog
var start_button: Button
var result_panel: PanelContainer
var result_title: Label
var result_label: Label


func _ready() -> void:
	_build_layers()
	_build_ui()
	_new_match()


# --- Layers ---

func _build_layers() -> void:
	battle_view = BattleView.new()
	battle_view.place_landscape(Vector2(LEFT_EDGE * FIELD_SCALE, 0.0), FIELD_SCALE)
	night_layer = ColorRect.new()
	night_layer.size = Vector2(SCREEN_SIZE.x, BOTTOM_TOP)
	night_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	night_layer.material = _fog_material(NIGHT_SHADER)
	night_layer.material.set_shader_parameter("night_color", NIGHT_COLOR)
	add_child(night_layer)
	fleet_layer = _add_ship_layer(battle_view.transform)
	ghost_layer = _add_ship_layer(battle_view.transform)
	units_layer = CanvasGroup.new()
	units_layer.material = _fog_material(HIDE_UNITS_SHADER)
	add_child(units_layer)
	units_layer.add_child(battle_view)

	overlay = Node2D.new()
	overlay.draw.connect(_draw_overlay)
	units_layer.add_child(overlay)
	top_layer = Node2D.new()
	top_layer.draw.connect(_draw_top_layer)
	add_child(top_layer)

	for side in ["player", "enemy"]:
		var front = _layout_rect(side == "player")
		var padding = ZONE_PADDING * LAYOUT_SCALE
		var x = front.end.x - padding if side == "player" else front.position.x + padding
		layout_layers[side] = _add_ship_layer(Transform2D(PI * 0.5, Vector2.ONE * LAYOUT_SCALE / BattleView.ART_SCALE, 0.0, Vector2(x, LAYOUT_TOP)))


func _fog_material(shader: Shader) -> ShaderMaterial:
	var fog_material = ShaderMaterial.new()
	fog_material.shader = shader
	fog_material.set_shader_parameter("start_x", FOG_START)
	fog_material.set_shader_parameter("thick_x", FOG_THICK)
	fog_material.set_shader_parameter("clear_share", FOG_CLEAR_SHARE)
	return fog_material


func _add_ship_layer(with_transform: Transform2D) -> Node2D:
	var layer = Node2D.new()
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	layer.transform = with_transform
	add_child(layer)
	return layer


# A side's place, in units of the battlefield.
func _place_to_unit(place: Vector2) -> Vector2:
	return Vector2(place.x, SkirmishMatch.FRONT_DISTANCE + place.y)


# A place inside a layout layer. The enemy fleet faces the player's.
func _place_to_layout(is_player: bool, place: Vector2) -> Vector2:
	return Vector2(place.x, place.y if is_player else -place.y) * BattleView.ART_SCALE


func _layout_to_screen(is_player: bool, place: Vector2) -> Vector2:
	return layout_layers["player" if is_player else "enemy"].transform * _place_to_layout(is_player, place)


func _place_to_field(place: Vector2) -> Vector2:
	return battle_view.unit_to_screen(_place_to_unit(place))


# The place under a point of the player's layout or of the spawn area.
func _screen_to_place(point: Vector2) -> Vector2:
	if _is_in_spawn_area(point):
		return battle_view.screen_to_unit(point) - Vector2(0.0, SkirmishMatch.FRONT_DISTANCE)
	return (layout_layers["player"].transform.affine_inverse() * point) / BattleView.ART_SCALE


func _is_in_spawn_area(point: Vector2) -> bool:
	return _is_preparing() and point.y < BOTTOM_TOP and point.x < SPAWN_WIDTH + CLICK_DISTANCE


# Before the first wave, and between fights.
func _is_preparing() -> bool:
	return phase in [Phase.SETUP, Phase.BETWEEN_WAVES]


# --- Interface ---

func _build_ui() -> void:
	wave_label = _add_label(Rect2(660, 6, 600, 44), 26, HORIZONTAL_ALIGNMENT_CENTER)
	base_labels["player"] = _add_label(Rect2(0, 6, SPAWN_WIDTH, 44), 32, HORIZONTAL_ALIGNMENT_CENTER)
	base_labels["enemy"] = _add_label(Rect2(SCREEN_SIZE.x - SPAWN_WIDTH, 6, SPAWN_WIDTH, 44), 32, HORIZONTAL_ALIGNMENT_CENTER)
	layout_labels["player"] = _add_label(Rect2(LAYOUT_MARGIN, BOTTOM_TOP + 2.0, 180, 32), 17)
	layout_labels["enemy"] = _add_label(Rect2(SPAWN_WIDTH - 192.0, BOTTOM_TOP + 2.0, 180, 32), 17, HORIZONTAL_ALIGNMENT_RIGHT)
	for side in ["player", "enemy"]:
		for labels in [base_labels, layout_labels]:
			labels[side].modulate = BASE_COLORS[side].lightened(0.3)

	# Shop: tabs on the left, what they sell on the right.
	scrap_label = _add_label(Rect2(SPAWN_WIDTH + 16.0, 742, 180, 44), 34)
	scrap_label.modulate = GOLD
	income_label = _add_label(Rect2(SPAWN_WIDTH + 16.0, 784, 180, 30), 18)
	hint_label = _add_label(Rect2(CARD_LEFT + 60.0, 742, 820, 76), 18)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for tab in Shop.values():
		tab_nodes[tab] = []
		price_labels[tab] = {}
	for tab in SHOP_TABS:
		var button = _add_button(Rect2(SPAWN_WIDTH + 16.0, CARD_TOP + (shop_tabs.size() * 58.0), 156, 52), 20, _open_shop.bind(tab))
		button.text = SHOP_TABS[tab]
		button.toggle_mode = true
		shop_tabs[tab] = button
	for i in range(PrototypeShipData.SHIP_TYPE_ORDER.size()):
		var type = PrototypeShipData.SHIP_TYPE_ORDER[i]
		var passive = PrototypeShipData.PASSIVES[type]
		var active = PrototypeShipData.ACTIVES[type]
		_build_card(Shop.SHIPS, i, type, type, SHIP_TEXTS[type], SkirmishMatch.SHIP_COST)
		_build_card(Shop.PASSIVES, i, type, passive["name"], passive["text"], SkirmishMatch.PASSIVE_COST)
		_build_card(Shop.ACTIVES, i, type, active["name"], active["text"], SkirmishMatch.ACTIVE_COSTS[type])
	_build_card(Shop.DEFENSE, 0, "Turret", "Sentry", "Defends until destroyed\nThen pays the enemy %d scrap" % SkirmishMatch.TURRET_BOUNTY, SkirmishMatch.TURRET_COST)

	# Menu
	var menu = Rect2(MENU_LEFT + 20.0, BOTTOM_TOP + 20.0, SCREEN_SIZE.x - MENU_LEFT - 40.0, 0.0)
	opponent_select = OptionButton.new()
	for choice in [ANY_OPPONENT] + SkirmishAI.STYLES.keys():
		opponent_select.add_item("Opponent: %s" % choice)
	opponent_select.position = menu.position
	opponent_select.size = Vector2(menu.size.x, 60)
	opponent_select.focus_mode = Control.FOCUS_NONE
	opponent_select.add_theme_font_size_override("font_size", 20)
	opponent_select.get_popup().add_theme_font_size_override("font_size", 20)
	opponent_select.item_selected.connect(_on_opponent_selected)
	add_child(opponent_select)
	start_button = _add_button(Rect2(menu.position.x, menu.position.y + 76.0, menu.size.x, 150), 34, _on_start_pressed)
	leave_button = _add_button(Rect2(menu.position.x, menu.position.y + 242.0, menu.size.x, 68), 22, _leave)
	if not campaign.is_empty():
		opponent_choice = campaign["opponent"]
		opponent_select.visible = false
		var title = _add_label(Rect2(menu.position, Vector2(menu.size.x, 60)), 20, HORIZONTAL_ALIGNMENT_CENTER)
		title.text = "%s\nOpponent: %s" % [campaign["title"], opponent_choice]
		give_up_dialog = ConfirmationDialog.new()
		give_up_dialog.title = "Give up"
		give_up_dialog.dialog_text = "Giving up counts as a defeat.\n" + campaign["outcomes"][SkirmishMatch.Result.ENEMY]
		give_up_dialog.ok_button_text = "Give up"
		give_up_dialog.cancel_button_text = "Keep fighting"
		give_up_dialog.confirmed.connect(func(): left.emit(SkirmishMatch.Result.ENEMY))
		give_up_dialog.theme = Theme.new()
		give_up_dialog.theme.default_font_size = 24
		add_child(give_up_dialog)
	_build_result_panel()


func _build_card(tab: Shop, index: int, type: String, name_text: String, details: String, cost: int) -> void:
	var card = _card_rect(index)
	var icon = _create_ship_view(type, "player")
	icon.position = card.position + Vector2(card.size.x * 0.5, 58.0)
	icon.scale = Vector2.ONE * 1.1
	add_child(icon)
	var title = _add_label(Rect2(card.position.x, card.position.y + 104.0, card.size.x, 30), 22, HORIZONTAL_ALIGNMENT_CENTER)
	title.text = name_text
	var text = _add_label(Rect2(card.position.x, card.position.y + 134.0, card.size.x, 50), 16, HORIZONTAL_ALIGNMENT_CENTER)
	text.text = details
	var price = _add_label(Rect2(card.position.x, card.position.y + 188.0, card.size.x, 30), 20, HORIZONTAL_ALIGNMENT_CENTER)
	price.text = "%d scrap" % cost
	price.add_theme_color_override("font_color", GOLD)
	tab_nodes[tab].append_array([icon, title, text, price])
	price_labels[tab][type] = price


func _add_label(rect: Rect2, font_size: int, alignment := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label = Label.new()
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	add_child(label)
	return label


# Buttons take no focus, so that Space only pauses.
func _add_button(rect: Rect2, font_size: int, action: Callable) -> Button:
	var button = Button.new()
	button.position = rect.position
	button.size = rect.size
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", font_size)
	button.pressed.connect(action)
	add_child(button)
	return button


func _build_result_panel() -> void:
	result_panel = PanelContainer.new()
	result_panel.size = Vector2(520, 420)
	result_panel.position = Vector2(SCREEN_SIZE.x, BOTTOM_TOP) * 0.5 - (result_panel.size * 0.5)
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.07, 0.12, 0.95)
	style.border_color = Color(0.7, 0.85, 1.0, 0.8)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(24)
	result_panel.add_theme_stylebox_override("panel", style)
	add_child(result_panel)

	var content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 16)
	result_panel.add_child(content)
	result_title = Label.new()
	result_title.add_theme_font_size_override("font_size", 36)
	result_label = Label.new()
	result_label.add_theme_font_size_override("font_size", 20)
	result_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for label in [result_title, result_label]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		content.add_child(label)
	var retry_button = Button.new()
	retry_button.text = "Play again" if campaign.is_empty() else "Back to the map"
	retry_button.custom_minimum_size = Vector2(0, 60)
	retry_button.add_theme_font_size_override("font_size", 24)
	retry_button.pressed.connect(_on_retry_pressed)
	content.add_child(retry_button)


func _create_ship_view(type: String, side: String) -> ShipView:
	var view = ShipView.new()
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.setup(type, side)
	return view


func _card_rect(index: int) -> Rect2:
	return Rect2(Vector2(CARD_LEFT + (index * (CARD_SIZE.x + 14.0)), CARD_TOP), CARD_SIZE)


func _shop_rect() -> Rect2:
	return Rect2(SPAWN_WIDTH, BOTTOM_TOP, MENU_LEFT - SPAWN_WIDTH, SCREEN_SIZE.y - BOTTOM_TOP)


func _layout_rect(is_player: bool) -> Rect2:
	var size = Vector2(Placement.ZONE_DEPTH + (ZONE_PADDING * 2.0), CombatSim.FIELD_WIDTH) * LAYOUT_SCALE
	return Rect2(Vector2(LAYOUT_MARGIN if is_player else SPAWN_WIDTH - LAYOUT_MARGIN - size.x, LAYOUT_TOP), size)


# The picture of a base, in the middle of its spawn area.
func _base_rect(is_player: bool) -> Rect2:
	var area = _spawn_rect(is_player)
	return Rect2(area.get_center() - (Vector2.ONE * BASE_SIZE * 0.5), Vector2.ONE * BASE_SIZE)


func _spawn_rect(is_player: bool) -> Rect2:
	return Rect2(0.0 if is_player else SCREEN_SIZE.x - SPAWN_WIDTH, 0.0, SPAWN_WIDTH, BOTTOM_TOP)


# --- Match ---

func _new_match() -> void:
	game = SkirmishMatch.new()
	phase = Phase.SETUP
	paused = false
	accumulator = 0.0
	time_speed = 1.0
	slow_left = 0.0
	fog = 1.0
	viewers.clear()
	BattleBackground.randomize_image($Background)
	_pick_bases()
	base_shots.clear()
	notices.clear()
	_cancel_drag()
	_deselect()
	battle_view.clear()
	result_panel.visible = false
	opponent_select.disabled = false
	for ship in starting_ships:
		var bought = game.buy(game.player, ship["type"], ship["place"])
		if bought != null and ship["has_active"]:
			game.load_active(game.player, bought)
	for type in starting_passives:
		game.buy_passive(game.player, type)
	for place in starting_turrets:
		game.buy_turret(game.player, place)
	_open_shop(Shop.SHIPS)


func _pick_bases() -> void:
	if not campaign.is_empty():
		for side in campaign["stations"]:
			var file = campaign["stations"][side] + ".png"
			_set_base_picture(side, file if ResourceLoader.exists(BASE_FOLDER + file) else DEFAULT_BASE_PICTURE)
		return
	for side in ["player", "enemy"]:
		var choices = BASE_PICTURES[side].keys().filter(func(file): return ResourceLoader.exists(BASE_FOLDER + file))
		if side == "enemy" and base_pictures["player"] in SAME_PICTURE:
			choices = choices.filter(func(file): return file not in SAME_PICTURE)
		_set_base_picture(side, DEFAULT_BASE_PICTURE if choices.is_empty() else choices.pick_random())


func _set_base_picture(side: String, file: String) -> void:
	base_pictures[side] = file
	base_textures[side] = load(BASE_FOLDER + file)


func _open_shop(tab: Shop) -> void:
	shop = tab
	_refresh()


func _on_opponent_selected(index: int) -> void:
	opponent_choice = ([ANY_OPPONENT] + SkirmishAI.STYLES.keys())[index]


func _on_start_pressed() -> void:
	_deselect()
	if _is_preparing():
		_cancel_drag()
	if phase == Phase.COMBAT:
		paused = not paused
	elif phase == Phase.BETWEEN_WAVES:
		phase = Phase.COMBAT
	elif phase == Phase.SETUP and not game.player.ships.is_empty():
		starting_ships = game.player.ships.map(func(ship): return {"type": ship.type, "place": ship.place, "has_active": ship.has_active})
		starting_passives = game.player.passives.duplicate()
		starting_turrets = game.player.turrets.map(func(turret): return turret.place)
		opponent_style = SkirmishAI.STYLES.keys().pick_random() if opponent_choice == ANY_OPPONENT else opponent_choice
		game.controllers = [SkirmishAI.new(false, SkirmishAI.STYLES[opponent_style], randi())]
		opponent_select.disabled = true
		phase = Phase.COMBAT
	_refresh()


func _on_retry_pressed() -> void:
	if campaign.is_empty():
		_new_match()
	else:
		_leave()


# In a campaign, leaving a skirmish that has started is a defeat. Before that, it costs nothing.
func _leave() -> void:
	if campaign.is_empty():
		_go_to_menu()
	elif phase in [Phase.SETUP, Phase.RESULT]:
		left.emit(game.result)
	else:
		paused = phase == Phase.COMBAT
		_refresh()
		give_up_dialog.popup_centered()
		give_up_dialog.get_cancel_button().grab_focus() # So that Space, which pauses, never gives up.


func _go_to_menu() -> void:
	get_tree().change_scene_to_file("res://Scenes/Menus/start_screen.tscn")


func _process(delta: float) -> void:
	if not paused:
		if not aim.is_empty():
			aim["elapsed"] += delta
		delta *= _update_time_speed(delta)
		slow_left = maxf(0.0, slow_left - delta)
		if phase == Phase.COMBAT:
			accumulator += minf(delta, MAX_FRAME_TIME)
			while accumulator >= CombatSim.FIXED_DT and phase == Phase.COMBAT:
				accumulator -= CombatSim.FIXED_DT
				_step_match()
		battle_view.advance(delta)
		quiet_time = 0.0 if phase == Phase.COMBAT or battle_view.effects.is_busy() else quiet_time + delta
		_hide_unseen_turrets()
		for notice in notices:
			notice["elapsed"] += delta
		notices = notices.filter(func(notice): return notice["elapsed"] < NOTICE_TIME)
		for shot in base_shots:
			shot["elapsed"] += delta
		base_shots = base_shots.filter(func(shot): return shot["elapsed"] < BASE_SHOT_TIME)
		_update_fog(delta)
	_refresh()


# The fog lifts little by little as ships come closer, and closes again behind them.
func _update_fog(delta: float) -> void:
	fog = move_toward(fog, 0.0 if phase == Phase.RESULT else 1.0, delta * FOG_SPEED)
	for id in viewers:
		viewers[id]["is_active"] = false
	for ship in game.sim.ships:
		if ship.is_player and ship.is_active():
			var viewer = viewers.get_or_add(ship.id, {"opening": 0.0})
			viewer["at"] = battle_view.unit_to_screen(Vector2(ship.x, ship.y))
			viewer["radius"] = SIGHT * FIELD_SCALE
			viewer["is_active"] = true
	var circles = PackedVector3Array()
	for id in viewers.keys():
		var viewer = viewers[id]
		viewer["opening"] = move_toward(viewer["opening"], 1.0 if viewer["is_active"] else 0.0, delta * FOG_SPEED)
		if viewer["opening"] <= 0.0 and not viewer["is_active"]:
			viewers.erase(id)
		elif viewer["at"].x + viewer["radius"] > FOG_START and circles.size() < 24:
			circles.append(Vector3(viewer["at"].x, viewer["at"].y, _circle_radius(viewer)))
	var count = circles.size()
	circles.resize(24) # The size the shaders expect.
	for layer in [night_layer, units_layer]:
		layer.material.set_shader_parameter("strength", fog)
		layer.material.set_shader_parameter("viewer_count", count)
		layer.material.set_shader_parameter("viewers", circles)


func _circle_radius(viewer: Dictionary) -> float:
	return viewer["radius"] * smoothstep(0.0, 1.0, viewer["opening"])


# How thick the fog is at a point of the screen: the formula of fog.gdshaderinc, without its clouds.
func _fog_at(point: Vector2) -> float:
	var thickness = fog * smoothstep(FOG_START, FOG_THICK, point.x)
	for viewer in viewers.values():
		var radius = maxf(_circle_radius(viewer), 1.0)
		thickness *= smoothstep(radius * FOG_CLEAR_SHARE, radius, point.distance_to(viewer["at"]))
	return thickness


# The enemy's HP is always shown, but fainter while its base is in the fog.
func _enemy_hp_opacity() -> float:
	return lerpf(1.0, HIDDEN_HP_OPACITY, _fog_at(_spawn_rect(false).get_center()))


# Slows down at once, and speeds up smoothly.
func _update_time_speed(real_delta: float) -> float:
	var wanted = slow_speed if slow_left > 0.0 else 1.0
	if not aim.is_empty() and aim["elapsed"] < AIM_TIME:
		wanted = minf(wanted, AIM_SPEED)
	time_speed = wanted if wanted < time_speed else move_toward(time_speed, wanted, real_delta / SPEED_UP_TIME)
	return time_speed


func _step_match() -> void:
	game.step()
	for ship in game.launched:
		battle_view.add_ship(ship)
	battle_view.show_step(game.sim)
	for hit in game.base_hits:
		_show_base_hit(hit)
	for turret in game.destroyed_turrets:
		var is_mine = turret.ship.is_player
		notices.append({"at": battle_view.unit_to_screen(Vector2(turret.ship.x, turret.ship.y)), "text": "%s +%d scrap" % ["Enemy" if is_mine else "You:", SkirmishMatch.TURRET_BOUNTY], "elapsed": 0.0})
	if not aim.is_empty() and not aim["ship"].is_active():
		aim = {}
	if game.result == SkirmishMatch.Result.NONE and game.is_wave_over():
		_finish_wave()
	if game.result != SkirmishMatch.Result.NONE:
		_finish_match()


func _finish_wave() -> void:
	notices.append({"at": Vector2(SPAWN_WIDTH + 130.0, BOTTOM_TOP - 10.0), "text": "+%d scrap" % SkirmishMatch.income_after(game.wave), "elapsed": 0.0})
	game.skip_to_launch()
	accumulator = 0.0
	quiet_time = 0.0
	_deselect()
	phase = Phase.BETWEEN_WAVES


func _hide_unseen_turrets() -> void:
	for turret in game.enemy.turrets:
		if turret.ship != null and not turret.is_seen and battle_view.displays.has(turret.ship.id):
			battle_view.displays[turret.ship.id]["node"].visible = false


# The ship leaves with a last shot at the base, from wherever it crosses the line.
func _show_base_hit(hit: SkirmishMatch.BaseHit) -> void:
	var side = "player" if hit.ship.is_player else "enemy"
	var from = battle_view.unit_to_screen(Vector2(hit.ship.x, hit.ship.y))
	var base = _base_rect(not hit.ship.is_player).grow(-90.0)
	var to = from.clamp(base.position, base.end)
	base_shots.append({"from": from, "to": to, "side": side, "elapsed": 0.0})
	var target = battle_view.screen_to_unit(to)
	battle_view.effects.blast(target, BASE_BLAST_RADIUS, side)
	battle_view.effects.show_damage({"side": "enemy" if hit.ship.is_player else "player", "shown_pos": target}, hit.damage, false)


func _finish_match() -> void:
	phase = Phase.RESULT
	_cancel_drag()
	result_title.text = {
		SkirmishMatch.Result.PLAYER: "VICTORY",
		SkirmishMatch.Result.ENEMY: "DEFEAT",
		SkirmishMatch.Result.DRAW: "DRAW"
	}[game.result]
	result_label.text = "Opponent: %s\nYour base: %d HP\nEnemy base: %d HP\nEnemy fleet: %s\nWaves: %d\n\n%s: %d" % [
		opponent_style, _shown_hp(game.player), _shown_hp(game.enemy), _describe(game.enemy.ships),
		game.wave, "Scrap saved for the campaign" if campaign.is_empty() else "Unspent scrap", game.player.scrap
	]
	if not campaign.is_empty():
		result_label.text += "\n\n" + campaign["outcomes"][game.result]
	result_panel.visible = true


# --- Refresh ---

func _refresh() -> void:
	base_labels["player"].text = str(_shown_hp(game.player))
	base_labels["enemy"].text = str(_shown_hp(game.enemy))
	base_labels["enemy"].modulate.a = _enemy_hp_opacity()
	if phase == Phase.SETUP:
		wave_label.text = "Prepare your first wave"
	elif phase == Phase.BETWEEN_WAVES:
		wave_label.text = "Prepare wave %d of %d" % [game.wave + 1, SkirmishMatch.MAX_WAVES]
	else:
		wave_label.text = "Wave %d of %d%s" % [game.wave, SkirmishMatch.MAX_WAVES, " (paused)" if paused else ""]
	layout_labels["player"].text = "Your fleet: %d" % game.player.ships.size()
	layout_labels["enemy"].text = "Enemy: hidden" if game.wave == 0 else ("Enemy: next wave" if game.player.has_scouted else "Enemy: last wave")

	scrap_label.text = "%d scrap" % game.player.scrap
	income_label.text = "+%d after the fight" % game.income()
	hint_label.text = _hint()
	for tab in shop_tabs:
		shop_tabs[tab].set_pressed_no_signal(tab == shop)
	for tab in tab_nodes:
		for node in tab_nodes[tab]:
			node.visible = tab == shop
			node.modulate = Color.WHITE if tab == Shop.PASSIVES or _can_afford(tab) else Color(1, 1, 1, 0.35)
	for type in price_labels[Shop.PASSIVES]:
		var is_owned = type in game.player.passives
		price_labels[Shop.PASSIVES][type].text = "Owned" if is_owned else "%d scrap" % SkirmishMatch.PASSIVE_COST
		price_labels[Shop.PASSIVES][type].modulate.a = 1.0 if is_owned or game.can_buy_passive(game.player, type) else 0.35
	for type in price_labels[Shop.ACTIVES]: # Their prices differ, so some may be too expensive.
		var can_load = game.player.ships.any(func(ship): return ship.type == type and game.can_load_active(game.player, ship))
		price_labels[Shop.ACTIVES][type].modulate.a = 1.0 if can_load else 0.35
	if _is_preparing():
		start_button.text = "Start wave %d" % (game.wave + 1)
	else:
		start_button.text = "Resume" if paused else "Pause"
	leave_button.text = "Main menu" if campaign.is_empty() else "Back to the map" if phase in [Phase.SETUP, Phase.RESULT] else "Give up"
	start_button.disabled = phase == Phase.RESULT or (phase == Phase.SETUP and game.player.ships.is_empty())
	_refresh_layouts()
	_refresh_ghost()
	_refresh_turrets()
	queue_redraw()
	overlay.queue_redraw()
	top_layer.queue_redraw()


func _hint() -> String:
	if not drag.is_empty() and drag["ship"] != null:
		return "Drop the ship here to sell it for %d scrap." % game.sell_price(drag["ship"])
	if not turret_drag.is_empty() and turret_drag["turret"] != null:
		return "Drop the Sentry here to cancel it."
	match shop:
		Shop.PASSIVES:
			var known = game.enemy.last_passives.map(func(type): return PrototypeShipData.PASSIVES[type]["name"])
			return "Improves every ship of a type, from the next wave to the end of the match.\nThe enemy has: %s" % (", ".join(known) if known else "none that you have seen")
		Shop.ACTIVES:
			return "Click one of your ships to load its active weapon for the next wave: %d of %d. In combat, drag from a glowing ship to aim, and release to fire." % [game.count_actives(game.player), SkirmishMatch.MAX_ACTIVES]
		Shop.DEFENSE:
			if not _is_preparing():
				return "Sentries can only be bought between fights."
			return "Sentries protect your base until they are destroyed.\nClick to buy one, then drag it where you want in front of your base: %d of %d." % [game.player.turrets.size(), SkirmishMatch.MAX_TURRETS]
	return "Buy as many ships as you can pay and place. Click a ship to buy it, then drag it where you want. Drag it back here to sell it."


func _can_afford(tab: Shop) -> bool:
	match tab:
		Shop.SHIPS:
			return game.can_buy_ship(game.player)
		Shop.ACTIVES:
			return game.player.ships.any(func(ship): return game.can_load_active(game.player, ship))
		Shop.DEFENSE:
			return _is_preparing() and game.can_buy_turret(game.player)
	return true


func _describe(ships: Array) -> String:
	var parts = []
	for type in PrototypeShipData.SHIP_TYPE_ORDER:
		var count = ships.filter(func(ship): return ship.type == type).size()
		if count > 0:
			parts.append("%d %s" % [count, type])
	return "no ships" if parts.is_empty() else ", ".join(parts)


# Rounded up, so that a base never shows 0 HP while it stands.
func _shown_hp(side: SkirmishMatch.Fleet) -> int:
	return ceili(maxf(side.base_hp, 0.0))


# The player's next wave, and what the player knows of the enemy fleet.
func _refresh_layouts() -> void:
	var shown = {}
	for ship in game.player.ships:
		shown[ship] = true
	for ship in game.known_ships(game.player):
		shown[ship] = false
	for ship in layout_views.keys():
		if not shown.has(ship):
			layout_views[ship].queue_free()
			layout_views.erase(ship)
	for ship in shown:
		var is_player = shown[ship]
		var side = "player" if is_player else "enemy"
		if not layout_views.has(ship):
			layout_views[ship] = _create_ship_view(ship.type, side)
			layout_layers[side].add_child(layout_views[ship])
		var view = layout_views[ship]
		view.position = _place_to_layout(is_player, ship.place)
		view.modulate = Color(1, 1, 1, 1.0 if is_player or game.player.has_scouted else UNSCOUTED_OPACITY)
		view.visible = drag.is_empty() or drag["ship"] != ship or not drag["has_moved"]
	_refresh_fleet()


# The same fleet in the spawn area, at full size.
func _refresh_fleet() -> void:
	if selected not in game.player.ships:
		selected = null
	for ship in fleet_views.keys():
		if ship not in game.player.ships:
			fleet_views[ship].queue_free()
			fleet_views.erase(ship)
	for ship in game.player.ships:
		if not fleet_views.has(ship):
			fleet_views[ship] = _create_ship_view(ship.type, "player")
			fleet_layer.add_child(fleet_views[ship])
		fleet_views[ship].position = battle_view.to_px(_place_to_unit(ship.place))
		fleet_views[ship].visible = layout_views[ship].visible
	fleet_layer.modulate.a = _fleet_opacity()


func _fleet_opacity() -> float:
	if phase == Phase.BETWEEN_WAVES:
		return clampf((quiet_time - FLEET_DELAY) / FLEET_FADE, 0.0, 1.0)
	return 1.0 if phase == Phase.SETUP else 0.0


# The dragged ship, at full size in the spawn area.
func _refresh_ghost() -> void:
	var shown = _shown_ship() if _is_preparing() and not drag.is_empty() and drag["has_moved"] else {}
	if ghost and (shown.is_empty() or shown["type"] != ghost_type):
		ghost.queue_free()
		ghost = null
	if shown.is_empty():
		return
	if ghost == null:
		ghost_type = shown["type"]
		ghost = _create_ship_view(ghost_type, "player")
		ghost_layer.add_child(ghost)
	ghost.modulate = Color(1, 1, 1, 0.8) if shown["is_valid"] else Color(1.0, 0.35, 0.35, 0.8)
	ghost.position = battle_view.to_px(_place_to_unit(shown["place"]))


# The player's turrets that have not appeared yet, and the one being placed.
func _refresh_turrets() -> void:
	var shown = {}
	for turret in game.player.turrets:
		if turret.ship == null:
			shown[turret] = turret.place
	if not turret_drag.is_empty():
		var key = turret_drag["turret"] if turret_drag["turret"] != null else "new"
		shown.erase(key)
		if _turret_place() != null:
			shown[key] = _turret_place()
	for key in turret_views.keys():
		if not shown.has(key):
			turret_views[key].queue_free()
			turret_views.erase(key)
	for key in shown:
		if not turret_views.has(key):
			turret_views[key] = _create_ship_view("Turret", "player")
			turret_views[key].modulate = Color(1, 1, 1, 0.55)
			ghost_layer.add_child(turret_views[key])
		turret_views[key].position = battle_view.to_px(_place_to_unit(shown[key]))


# {"type", "place", "is_valid"} for the dragged ship or else the selected one, or empty.
func _shown_ship() -> Dictionary:
	if not drag.is_empty():
		var place = _dragged_place()
		return {} if place == null else {"type": drag["type"], "place": place, "is_valid": _is_valid(place)}
	if selected != null:
		return {"type": selected.type, "place": selected.place, "is_valid": true}
	return {}


# --- Dragging ---

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if aim.is_empty():
				_leave()
			aim = {}
		elif event.keycode == KEY_SPACE and phase in [Phase.COMBAT, Phase.BETWEEN_WAVES]:
			_on_start_pressed()
	elif phase == Phase.RESULT:
		return
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		aim = {}
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_begin_drag(event.position)
		else:
			_finish_drag(event.position)
	elif event is InputEventMouseMotion:
		_move_drag(event.position)


func _begin_drag(point: Vector2) -> void:
	if _is_dragging():
		return
	var was_selected = selected
	var was_selected_turret = selected_turret
	_deselect()
	if point.y < BOTTOM_TOP and _begin_field_drag(point):
		if not turret_drag.is_empty():
			turret_drag["was_selected"] = selected_turret == was_selected_turret
		return
	var ship = _ship_at(point)
	if ship != null:
		drag = _new_drag(ship.type, ship, point)
		drag["was_selected"] = ship == was_selected
		selected = ship
	elif point.y < BOTTOM_TOP:
		return
	elif shop == Shop.DEFENSE:
		if _card_rect(0).has_point(point) and _can_afford(Shop.DEFENSE):
			turret_drag = _new_turret_drag(null, point)
	else:
		for i in range(PrototypeShipData.SHIP_TYPE_ORDER.size()):
			if _card_rect(i).has_point(point):
				_press_card(PrototypeShipData.SHIP_TYPE_ORDER[i], point)
	if not drag.is_empty():
		drag_view = _create_ship_view(drag["type"], "player")
		layout_layers["player"].add_child(drag_view)
		_move_drag(point)


func _new_drag(type: String, ship: SkirmishMatch.OwnedShip, point: Vector2) -> Dictionary:
	var offset = Vector2.ZERO if ship == null else ship.place - _screen_to_place(point)
	return {"type": type, "ship": ship, "from": point, "at": point, "offset": offset, "has_moved": false, "was_selected": false}


func _new_turret_drag(turret: SkirmishMatch.Turret, point: Vector2) -> Dictionary:
	return {"turret": turret, "from": point, "at": point, "has_moved": false, "was_selected": false}


func _deselect() -> void:
	selected = null
	selected_turret = null


func _is_dragging() -> bool:
	return not (drag.is_empty() and turret_drag.is_empty() and active_drag.is_empty() and aim.is_empty())


func _press_card(type: String, point: Vector2) -> void:
	match shop:
		Shop.SHIPS:
			if game.can_buy_ship(game.player):
				drag = _new_drag(type, null, point)
		Shop.PASSIVES:
			game.buy_passive(game.player, type)
		Shop.ACTIVES:
			active_drag = {"type": type, "at": point}


# In the combat area: a turret that has not appeared yet, or a ship with an active upgrade. False if there is none.
func _begin_field_drag(point: Vector2) -> bool:
	var at = battle_view.screen_to_unit(point)
	for turret in game.player.turrets:
		if turret.ship == null and _place_to_unit(turret.place).distance_to(at) <= PICK_DISTANCE:
			turret_drag = _new_turret_drag(turret, point)
			selected_turret = turret
			return true
	if phase != Phase.COMBAT:
		return false
	var closest = AIM_PICK_DISTANCE
	for ship in game.sim.ships:
		var distance = Vector2(ship.x, ship.y).distance_to(at)
		if ship.is_player and ship.has_active and ship.is_active() and distance <= closest:
			closest = distance
			aim = {"ship": ship, "at": point, "elapsed": 0.0}
	return not aim.is_empty()


# From the aiming ship to the mouse, in units.
func _aim_offset() -> Vector2:
	return battle_view.screen_to_unit(aim["at"]) - Vector2(aim["ship"].x, aim["ship"].y)


# Where the dragged turret would stand, or null away from its zone.
func _turret_place():
	if not turret_drag["has_moved"]:
		return null if turret_drag["turret"] == null else turret_drag["turret"].place
	if turret_drag["at"].y >= BOTTOM_TOP:
		return null
	var at = battle_view.screen_to_unit(turret_drag["at"])
	var ahead = SkirmishMatch.FRONT_DISTANCE - at.y
	var zone = SkirmishMatch.TURRET_DEPTHS
	if ahead < zone.x - PICK_DISTANCE or ahead > zone.y + PICK_DISTANCE:
		return null
	return Vector2(
		clampf(snappedf(at.x, Placement.SNAP), Placement.EDGE_MARGIN, CombatSim.FIELD_WIDTH - Placement.EDGE_MARGIN),
		-clampf(snappedf(ahead, Placement.SNAP), zone.x, zone.y)
	)


func _finish_other_drags(point: Vector2) -> void:
	if not turret_drag.is_empty():
		var turret = turret_drag["turret"]
		var place = _turret_place()
		if not turret_drag["has_moved"]:
			if turret == null:
				var zone = SkirmishMatch.TURRET_DEPTHS
				place = Placement.find_free(game.player.turrets.map(func(other): return other.place), -zone.y, -zone.x)
				selected_turret = null if place == null else game.buy_turret(game.player, place)
			elif turret_drag["was_selected"]:
				selected_turret = null
		elif place != null and turret == null:
			selected_turret = game.buy_turret(game.player, place)
		elif place != null:
			game.move_turret(game.player, turret, place)
		elif turret != null and _shop_rect().has_point(point):
			game.cancel_turret(game.player, turret)
			selected_turret = null
		turret_drag = {}
	elif not active_drag.is_empty():
		var ship = _ship_at(point)
		if ship != null and ship.type == active_drag["type"]:
			game.load_active(game.player, ship)
		active_drag = {}
	elif not aim.is_empty():
		if _aim_offset().length() >= AIM_CANCEL_DISTANCE:
			if game.sim.use_active(aim["ship"], _aim_offset()):
				var shape = PrototypeShipData.ACTIVES[aim["ship"].type]["shape"]
				slow_speed = FIRE_SPEED[shape]
				slow_left = FIRE_TIME[shape]
		aim = {}


func _move_drag(point: Vector2) -> void:
	for other in [turret_drag, active_drag, aim]:
		if not other.is_empty():
			other["at"] = point
	if not turret_drag.is_empty() and point.distance_to(turret_drag["from"]) >= CLICK_DISTANCE:
		turret_drag["has_moved"] = true
	if drag.is_empty():
		return
	drag["at"] = point
	drag["has_moved"] = drag["has_moved"] or point.distance_to(drag["from"]) >= CLICK_DISTANCE
	# In the spawn area, the large ship is under the mouse and the small one shows the same place in the layout.
	var place = _dragged_place() if _is_in_spawn_area(point) else _screen_to_place(point) + drag["offset"]
	drag_view.position = place * BattleView.ART_SCALE
	drag_view.visible = drag["has_moved"]
	drag_view.modulate = Color.WHITE if _is_valid(_dragged_place()) or _is_over_shop() else Color(1.0, 0.35, 0.35, 0.8)
	_refresh()


func _finish_drag(point: Vector2) -> void:
	_move_drag(point)
	if drag.is_empty():
		_finish_other_drags(point)
		_refresh()
		return
	var place = _dragged_place()
	var ship = drag["ship"]
	if not drag["has_moved"]:
		if ship == null:
			_buy_in_free_place(drag["type"])
		else:
			_click_ship(ship)
	elif _is_valid(place):
		if ship == null:
			selected = game.buy(game.player, drag["type"], place)
		else:
			game.move(game.player, ship, place)
	elif ship != null and _is_over_shop():
		game.sell(game.player, ship)
	_cancel_drag()
	_refresh()


func _buy_in_free_place(type: String) -> void:
	var place = Placement.find_free(game.player.ships.map(func(ship): return ship.place))
	if place == null:
		notices.append({"at": Vector2(SPAWN_WIDTH * 0.5, BOTTOM_TOP - 20.0), "text": "No free place", "elapsed": 0.0})
	else:
		selected = game.buy(game.player, type, place)


func _click_ship(ship: SkirmishMatch.OwnedShip) -> void:
	if drag["was_selected"]:
		selected = null
	if shop == Shop.ACTIVES:
		if ship.has_active:
			game.unload_active(game.player, ship)
		else:
			game.load_active(game.player, ship)


func _cancel_drag() -> void:
	drag = {}
	turret_drag = {}
	active_drag = {}
	aim = {}
	if drag_view:
		drag_view.queue_free()
		drag_view = null


# Where the dragged ship would land, or null outside the player's layout and spawn area.
func _dragged_place():
	if not drag["has_moved"] and drag["ship"] != null:
		return drag["ship"].place
	if not _layout_rect(true).has_point(drag["at"]) and not _is_in_spawn_area(drag["at"]):
		return null
	return Placement.snap(_screen_to_place(drag["at"]) + drag["offset"])


func _is_valid(place) -> bool:
	return place != null and game.can_place(game.player, place, drag["ship"])


func _is_over_shop() -> bool:
	return drag["ship"] != null and _shop_rect().has_point(drag["at"])


# The closest ship of the player's next wave within reach, in the layout or in the spawn area, or null.
func _ship_at(point: Vector2):
	var is_in_field = point.y < BOTTOM_TOP
	if is_in_field and _fleet_opacity() <= 0.0:
		return null
	var best = null
	var best_distance = PICK_DISTANCE * (FIELD_SCALE if is_in_field else LAYOUT_SCALE)
	for ship in game.player.ships:
		var distance = (_place_to_field(ship.place) if is_in_field else _layout_to_screen(true, ship.place)).distance_to(point)
		if distance <= best_distance:
			best = ship
			best_distance = distance
	return best


# --- Drawing ---

func _draw() -> void:
	# Combat area
	_draw_base("player", true)
	_draw_base("enemy", false)
	_draw_attack_range()
	_draw_turret_zone()

	# Bottom panels
	draw_rect(Rect2(0, BOTTOM_TOP, SPAWN_WIDTH, SCREEN_SIZE.y - BOTTOM_TOP), FLEET_COLOR, true)
	draw_rect(_shop_rect(), SHOP_COLOR, true)
	draw_rect(Rect2(MENU_LEFT, BOTTOM_TOP, SCREEN_SIZE.x - MENU_LEFT, SCREEN_SIZE.y - BOTTOM_TOP), MENU_COLOR, true)
	draw_line(Vector2(0, BOTTOM_TOP), Vector2(SCREEN_SIZE.x, BOTTOM_TOP), Color(0.7, 0.85, 1.0, 0.5), 2.0)
	for side in ["player", "enemy"]:
		var layout = _layout_rect(side == "player")
		draw_rect(layout, Color(0.02, 0.05, 0.05, 0.85), true)
		draw_rect(layout, Color(BASE_COLORS[side], 0.7), false, 2.0)
	if game.wave == 0:
		var hidden = _layout_rect(false)
		draw_string(ThemeDB.fallback_font, Vector2(hidden.position.x, hidden.get_center().y + 24.0), "?", HORIZONTAL_ALIGNMENT_CENTER, hidden.size.x, 70, Color(1, 1, 1, 0.3))
	for i in ([0] if shop == Shop.DEFENSE else [0, 1, 2]):
		var is_owned = shop == Shop.PASSIVES and PrototypeShipData.SHIP_TYPE_ORDER[i] in game.player.passives
		draw_rect(_card_rect(i), Color(0.08, 0.22, 0.16, 0.7), true)
		draw_rect(_card_rect(i), Color(GOLD, 0.9) if is_owned else Color(0.7, 1.0, 0.82, 0.55), false, 3.0 if is_owned else 2.0)
	_draw_layout_upgrades()
	if not drag.is_empty() and drag["ship"] != null:
		draw_rect(_shop_rect().grow(-3.0), Color(GOLD, 0.2 if _is_over_shop() else 0.05), true)
		draw_rect(_shop_rect().grow(-3.0), Color(GOLD, 0.9), false, 3.0)
	_draw_swept_enemies()


# The base behind its ships. The enemy's is mirrored. The area fades out towards the battlefield.
func _draw_base(side: String, is_player: bool) -> void:
	var area = _spawn_rect(is_player)
	var color = Color(BASE_COLORS[side].darkened(0.75), 0.5)
	var clear = Color(color, 0.0)
	var edge = area.end.x if is_player else area.position.x
	var outside = edge + (BASE_EDGE_FADE if is_player else -BASE_EDGE_FADE)
	draw_rect(area, color, true)
	draw_polygon(
		PackedVector2Array([Vector2(edge, 0), Vector2(outside, 0), Vector2(outside, BOTTOM_TOP), Vector2(edge, BOTTOM_TOP)]),
		PackedColorArray([color, clear, clear, color])
	)
	var picture = _base_rect(is_player)
	draw_set_transform(picture.get_center(), 0.0, Vector2(1.0 if is_player else -1.0, 1.0))
	var brightness: float = BASE_PICTURES["player"].merged(BASE_PICTURES["enemy"]).merged(OTHER_BRIGHTNESS).get(base_pictures[side], 1.0)
	var tint = Color(BASE_TINTS[side] * brightness, 1.0)
	draw_texture_rect(base_textures[side], Rect2(-picture.size * 0.5, picture.size), false, tint)
	draw_set_transform(Vector2.ZERO)


# Under the number at the top. It empties towards the edge of the screen, and stays above the fog.
func _draw_base_bar(side: String, fleet: SkirmishMatch.Fleet) -> void:
	var bar = BASE_BAR
	var filled = bar.size.x * maxf(fleet.base_hp, 0.0) / SkirmishMatch.BASE_HP
	var left = bar.position.x
	var opacity = 1.0 if fleet.is_player else _enemy_hp_opacity()
	if not fleet.is_player:
		bar.position.x = SCREEN_SIZE.x - bar.end.x
		left = bar.end.x - filled
	top_layer.draw_rect(bar, Color(0.03, 0.03, 0.05, 0.9 * opacity), true)
	top_layer.draw_rect(Rect2(left, bar.position.y, filled, bar.size.y), Color(BASE_COLORS[side].darkened(0.1), opacity), true)
	top_layer.draw_rect(bar, Color(BASE_COLORS[side], 0.8 * opacity), false, 2.0)


# For the dragged ship: the area each weapon covers when it spawns.
func _draw_attack_range() -> void:
	var shown = _shown_ship()
	if shown.is_empty() or not _is_preparing():
		return
	var color = Color(0.45, 0.85, 1.0) if shown["is_valid"] else Color(1.0, 0.3, 0.3)
	var at = _place_to_unit(shown["place"])
	var field = PackedVector2Array([Vector2.ZERO, Vector2(SCREEN_SIZE.x, 0), Vector2(SCREEN_SIZE.x, BOTTOM_TOP), Vector2(0, BOTTOM_TOP)])
	for weapon in _weapons_of(shown["type"]):
		var opacity = 0.4 if weapon.get("minor", false) else 1.0
		for outline in WeaponShape.outlines(weapon["shape"]):
			var points = PackedVector2Array()
			for point in outline:
				points.append(battle_view.unit_to_screen(at + point))
			for piece in Geometry2D.intersect_polygons(points, field):
				draw_colored_polygon(piece, Color(color, 0.14 * opacity))
				piece.append(piece[0])
				draw_polyline(piece, Color(color, 0.5 * opacity), 1.5, true)


# In the layouts: where the ship lands, and the known enemies it will sweep past.
func _draw_swept_enemies() -> void:
	var shown = _shown_ship()
	if shown.is_empty():
		return
	var color = Color(0.45, 0.85, 1.0) if shown["is_valid"] else Color(1.0, 0.3, 0.3)
	var radius = Placement.MIN_SPACING * 0.5 * LAYOUT_SCALE
	draw_arc(_layout_to_screen(true, shown["place"]), radius, 0.0, TAU, 32, Color(color, 0.9), 2.0)
	var weapons = _weapons_of(shown["type"])
	for ship in game.known_ships(game.player):
		if weapons.any(func(w): return WeaponShape.covers(w["shape"], absf(ship.place.x - shown["place"].x))):
			draw_arc(_layout_to_screen(false, ship.place), radius, 0.0, TAU, 32, Color(GOLD, 0.9), 2.0)


func _weapons_of(type: String) -> Array:
	return PrototypeShipData.weapons_of(type, type in game.player.passives)


# Where turrets can go, and how far the one being placed or selected shoots.
func _draw_turret_zone() -> void:
	if not _is_preparing():
		return
	if shop == Shop.DEFENSE or not turret_drag.is_empty():
		var zone = SkirmishMatch.TURRET_DEPTHS
		var from = battle_view.unit_to_screen(Vector2(0.0, SkirmishMatch.FRONT_DISTANCE - zone.x))
		var to = battle_view.unit_to_screen(Vector2(CombatSim.FIELD_WIDTH, SkirmishMatch.FRONT_DISTANCE - zone.y))
		draw_rect(Rect2(from, to - from).abs(), Color(0.45, 0.85, 1.0, 0.1), true)
		draw_rect(Rect2(from, to - from).abs(), Color(0.45, 0.85, 1.0, 0.6), false, 2.0)
	var turret = selected_turret if turret_drag.is_empty() else turret_drag["turret"]
	var place = _turret_place() if not turret_drag.is_empty() else (null if turret == null else turret.place)
	if place != null:
		var color = Color(0.45, 0.85, 1.0) if game.can_place_turret(game.player, place, turret) else Color(1.0, 0.3, 0.3)
		var reach = PrototypeShipData.SHIP_STATS["Turret"]["weapons"][0]["shape"]["range"] * FIELD_SCALE
		var at = battle_view.unit_to_screen(_place_to_unit(place))
		draw_circle(at, reach, Color(color, 0.12))
		draw_arc(at, reach, 0.0, TAU, 64, Color(color, 0.6), 2.0, true)


# In the layouts and the spawn area: who is escorted, and which ships have an active upgrade ready.
func _draw_layout_upgrades() -> void:
	_draw_fleet_upgrades(func(place): return _layout_to_screen(true, place), 20.0, 1.0)
	if _fleet_opacity() > 0.0:
		_draw_fleet_upgrades(_place_to_field, 44.0, _fleet_opacity())
	if game.player.has_scouted:
		for ship in game.enemy.ships:
			if ship.has_active:
				_draw_ready(self, _layout_to_screen(false, ship.place), 20.0, BASE_COLORS["enemy"])


func _draw_fleet_upgrades(to_screen: Callable, radius: float, opacity: float) -> void:
	var pairs = game.escorts(game.player)
	for bulwark in pairs:
		draw_line(to_screen.call(bulwark.place), to_screen.call(pairs[bulwark].place), Color(PrototypeShipData.SHIELD_COLOR, 0.8 * opacity), 3.0)
	for ship in game.player.ships:
		if ship.has_active:
			_draw_ready(self, to_screen.call(ship.place), radius, Color(GOLD, opacity))
		elif shop == Shop.ACTIVES and game.can_load_active(game.player, ship) and (active_drag.is_empty() or active_drag["type"] == ship.type):
			draw_arc(to_screen.call(ship.place), radius, 0.0, TAU, 32, Color(GOLD, 0.35 * opacity), 1.5)


# The glow of a ship with an active upgrade.
func _draw_ready(canvas: Node2D, at: Vector2, radius: float, color: Color) -> void:
	var pulse = 0.5 + (0.5 * sin(Time.get_ticks_msec() / 150.0))
	canvas.draw_circle(at, radius, Color(color, color.a * (0.1 + (0.1 * pulse))))
	canvas.draw_arc(at, radius, 0.0, TAU, 40, Color(color, color.a * (0.6 + (0.4 * pulse))), 3.0, true)


# What the active upgrade would hit. For a Big torpedo, circles show where enemies will be when it explodes.
func _draw_aim() -> void:
	var ship = aim["ship"]
	var stats = PrototypeShipData.ACTIVES[ship.type]
	var offset = _aim_offset()
	var is_ready = offset.length() >= AIM_CANCEL_DISTANCE
	offset = CombatSim.clamp_aim(ship, offset)
	var from = Vector2(ship.x, ship.y)
	var color = PrototypeShipData.SHIELD_COLOR if stats["shape"] == "shield" else GOLD
	var points = PackedVector2Array()
	match stats["shape"]:
		"line":
			var side = offset.normalized().orthogonal() * stats["half_width"]
			points = PackedVector2Array([from + side, from + offset + side, from + offset - side, from - side])
		"circle":
			for i in range(48):
				points.append(from + offset + (Vector2.from_angle(TAU * i / 48.0) * stats["radius"]))
			top_layer.draw_line(battle_view.unit_to_screen(from), battle_view.unit_to_screen(from + offset), Color(color, 0.6), 2.0)
		"shield":
			points.append(from)
			for i in range(25):
				points.append(from + offset.rotated(deg_to_rad(lerpf(-stats["angle"], stats["angle"], i / 24.0))))
	for i in range(points.size()):
		points[i] = battle_view.unit_to_screen(points[i])
	top_layer.draw_colored_polygon(points, Color(color, 0.25 if is_ready else 0.06))
	points.append(points[0])
	top_layer.draw_polyline(points, Color(color, 0.95 if is_ready else 0.3), 2.5, true)
	var unseen = game.enemy.turrets.filter(func(turret): return not turret.is_seen).map(func(turret): return turret.ship)
	for target in game.sim.active_targets(ship, offset):
		if target in unseen:
			continue
		var at = Vector2(target.x, target.y)
		if stats["shape"] == "circle":
			at.y += target.velocity * stats["delay"]
		top_layer.draw_arc(battle_view.unit_to_screen(at), 34.0, 0.0, TAU, 40, Color(1, 1, 1, 0.95), 3.0, true)
	var left = clampf(1.0 - (aim["elapsed"] / AIM_TIME), 0.0, 1.0)
	top_layer.draw_arc(battle_view.unit_to_screen(from), 48.0, -PI * 0.5, (-PI * 0.5) + (TAU * left), 48, Color.WHITE, 4.0, true)


# Above the ships, and hidden by the fog like them: ships with an active upgrade, and shots at the bases.
func _draw_overlay() -> void:
	for ship in game.sim.ships:
		if ship.has_active and ship.is_active():
			_draw_ready(overlay, battle_view.unit_to_screen(Vector2(ship.x, ship.y)), 44.0, GOLD if ship.is_player else BASE_COLORS["enemy"])
	for shot in base_shots:
		var fade = 1.0 - (shot["elapsed"] / BASE_SHOT_TIME)
		var color: Color = PrototypeShipData.SHOT_COLORS[shot["side"]]
		overlay.draw_line(shot["from"], shot["to"], Color(color, 0.35 * fade), 12.0)
		overlay.draw_line(shot["from"], shot["to"], Color(1, 1, 1, fade), 4.0)


# Above the fog: what the player always sees.
func _draw_top_layer() -> void:
	_draw_base_bar("player", game.player)
	_draw_base_bar("enemy", game.enemy)
	# A turret that has been seen stays marked in the fog.
	for turret in game.enemy.turrets:
		if turret.is_seen:
			var at = battle_view.unit_to_screen(Vector2(turret.ship.x, turret.ship.y))
			top_layer.draw_arc(at, 30.0, 0.0, TAU, 32, Color(BASE_COLORS["enemy"], _fog_at(at)), 3.0, true)
			top_layer.draw_string(ThemeDB.fallback_font, at + Vector2(-60.0, 7.0), str(ceili(turret.ship.hp)), HORIZONTAL_ALIGNMENT_CENTER, 120.0, 18, Color(1, 1, 1, _fog_at(at)))
	if not aim.is_empty():
		_draw_aim()
	if not active_drag.is_empty():
		_draw_ready(top_layer, active_drag["at"], 18.0, GOLD)
	for notice in notices:
		var fade = 1.0 - (notice["elapsed"] / NOTICE_TIME)
		top_layer.draw_string(ThemeDB.fallback_font, notice["at"] + Vector2(-120.0, -40.0 - (30.0 * (1.0 - fade))), notice["text"], HORIZONTAL_ALIGNMENT_CENTER, 240.0, 26, Color(GOLD, fade))
