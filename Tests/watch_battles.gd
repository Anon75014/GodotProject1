extends SceneTree
# Plays one battle against each enemy fleet on screen, at normal speed. Run from the project folder:
#   godot --path . --script res://Tests/watch_battles.gd
# The player ships are the example solutions of PROTOTYPE.md.

const CombatSim = preload("res://Scenes/Battle/combat_sim.gd")

const TYPES := {"R": "Railgun", "T": "Torpedo", "B": "Bulwark"}
const BATTLES := {
	"4 Railguns": "B150:0 B350:0 B550:0 R350:100",
	"4 Torpedo ships": "B100:25 B200:25 R450:150 R700:150",
	"4 Bulwarks": "T225:0 T375:0 T525:0 T675:0",
	"2 Bulwarks + 2 Railguns behind": "B175:25 B575:25 T200:125 T450:125",
	"2 Bulwarks + 2 Torpedo ships behind": "B625:25 T100:125 T400:125 T700:125",
	"1 Bulwark + 3 Railguns behind": "B75:0 B375:0 B675:0 T425:100",
	"2 Torpedo ships + 2 Railguns behind": "B175:50 B575:50 R150:150 R400:150",
	"2 Bulwarks + 1 Railgun + 1 Torpedo ship behind": "B150:25 B300:25 R50:175 T450:175"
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
