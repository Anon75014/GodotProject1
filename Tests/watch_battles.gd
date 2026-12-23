extends SceneTree
# Plays one battle against each enemy fleet on screen, at normal speed. Run from the project folder:
#   godot --path . --script res://Tests/watch_battles.gd
# The player ships are the example solutions of PROTOTYPE.md.

const CombatSim = preload("res://Scenes/Battle/combat_sim.gd")

const TYPES := {"R": "Railgun", "T": "Torpedo", "B": "Bulwark"}
const BATTLES := {
	"Snipers": "B21 R31 R41 B51",
	"Wall": "R11 T21 T31 T51",
	"Torpedoes": "R11 T21 R31 R51",
	"Mixed": "B31 T22 T32 T23"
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
			battle._add_loadout_ship(TYPES[code[0]], CombatSim.grid_place(int(code[1]), int(code[2])))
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
