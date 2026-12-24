extends SceneTree
# Plays one battle against each enemy fleet on screen, at normal speed. Run from the project folder:
#   godot --path . --script res://Tests/watch_battles.gd
# The player ships are the example solutions of docs/COMBAT.md.

const CombatSim = preload("res://Scenes/Battle/combat_sim.gd")

const TYPES := {"R": "Railgun", "T": "Torpedo", "B": "Bulwark"}
const BATTLES := {
	"4 Railguns": "B150:0 B350:0 B550:0 R350:100",
	"4 Torpedo ships": "R50:0 R250:0 R450:0 R650:0",
	"4 Bulwarks": "T200:25 T350:25 T500:25 T650:25",
	"2 Bulwarks + 2 Railguns behind": "B250:25 T125:125 T325:125 T525:125",
	"2 Bulwarks + 2 Torpedo ships behind": "T225:50 T525:50 R100:150 R400:150",
	"1 Bulwark + 3 Railguns behind": "B75:50 B300:50 B525:50 B475:150",
	"2 Torpedo ships + 2 Railguns behind": "B700:50 R100:175 R275:175 R450:175",
	"2 Bulwarks + 1 Railgun + 1 Torpedo ship behind": "B300:0 T125:125 R325:125 T525:125"
}
const RANGE_TIME := 1.5 # How long the range of each ship is shown before the battle.
const RESULT_TIME := 3.0


func _initialize() -> void:
	_play_all()


func _play_all() -> void:
	await process_frame
	for fleet_name in BATTLES:
		var battle = load("res://Scenes/Maps/Fight_node_2.tscn").instantiate()
		root.add_child(battle)
		battle._on_fleet_selected(fleet_name)
		for code in BATTLES[fleet_name].split(" "):
			battle._add_loadout_ship(TYPES[code[0]], CombatSim.read_place(code.substr(1)))
		for ship in battle.loadout_ships:
			battle.selected_ship_id = ship["id"]
			battle._refresh_setup_state()
			await create_timer(RANGE_TIME).timeout

		battle._on_start_pressed()
		while battle.phase == battle.Phase.COMBAT:
			await process_frame
		print("%s vs %s: %s" % [BATTLES[fleet_name], fleet_name, battle.result_label.text.replace("\n", ", ")])
		await create_timer(RESULT_TIME).timeout
		battle.queue_free()
		await process_frame
	quit()
