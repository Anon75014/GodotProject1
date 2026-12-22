extends SceneTree
# Plays many battles without graphics and saves one CSV row per battle.
# Run from the project folder:
#   godot --headless --path . --script res://Simulations/run_simulation.gd
#
# Options, after a "--":
#   --sample=3000   formations tested against each fleet (default 3000)
#   --full          every possible formation of the grid instead of a sample
#   --free          a sample of free positions instead of the grid
#   --out=name      file name in Simulations/results (default "sample", "full" or "free")
#   --workers=8     Godot processes to run at once (default: half the logical cores; more was slower)
#
# Formations stand on the former 5 x 3 grid, written B21 (Bulwark, column 2, row 1), so that runs stay
# comparable. Free positions are written B225:50 (225 units from the left, 50 behind the front line).
# The sample always contains the same formations, so two runs can be compared.
# Work is split between processes because threads were slower: they compete for shared data.
# Open Simulations/analysis.ipynb to plot the results.

const CombatSim = preload("res://Scenes/Battle/combat_sim.gd")
const PrototypeShipData = preload("res://Custom_Ressources/PrototypeShipData.gd")
const Placement = preload("res://Scenes/Battle/placement.gd")

const FLEET_SIZE := 4
const COLUMNS := 5
const ROWS := 3
const SAMPLE_SEED := 20261222
const RESULTS_DIR := "res://Simulations/results/"
const HEADER := "fleet,formation,railguns,torpedoes,bulwarks,enemies_destroyed,enemies_survived,player_hp,duration"

# Ship letters as in PROTOTYPE.md, in the order of the CSV count columns.
const LETTERS := ["R", "T", "B"]
const TYPES := {"R": "Railgun", "T": "Torpedo", "B": "Bulwark"}

var formations: Array[PackedStringArray] = []


func _initialize() -> void:
	var options := _read_options()
	if options.is_empty():
		quit(1)
		return

	if options["free"]:
		formations = _free_sample(options["sample"])
	else:
		formations = _all_formations()
		if not options["full"]:
			formations = _fixed_sample(formations, options["sample"])

	if options["worker"] >= 0:
		quit(0 if _run_share(options) else 1)
	else:
		quit(0 if _run_all(options) else 1)


# Returns an empty dictionary if an option is wrong.
func _read_options() -> Dictionary:
	var options := {"full": false, "free": false, "sample": 3000, "out": "", "workers": maxi(1, int(OS.get_processor_count() / 2.0)), "worker": -1}
	for argument in OS.get_cmdline_user_args():
		var parts := argument.split("=")
		var name := parts[0].trim_prefix("--")
		var value := parts[1] if parts.size() == 2 else ""
		if name in ["full", "free"] and value == "":
			options[name] = true
		elif name in ["sample", "workers"] and value.is_valid_int() and int(value) > 0:
			options[name] = int(value)
		elif name == "worker" and value.is_valid_int(): # Internal: set by _run_all().
			options[name] = int(value)
		elif name == "out" and value.is_valid_filename():
			options["out"] = value.trim_suffix(".csv")
		else:
			printerr("Unknown or invalid option: ", argument)
			return {}
	if options["full"] and options["free"]:
		printerr("Choose either --full or --free: free positions are always a sample.")
		return {}
	if options["out"] == "":
		options["out"] = "full" if options["full"] else ("free" if options["free"] else "sample")
	return options


# Every way to put 4 ships on the player grid, each written as ["B21", "R31", ...].
func _all_formations() -> Array[PackedStringArray]:
	var all: Array[PackedStringArray] = []
	_extend_formation(PackedStringArray(), 0, all)
	return all


func _extend_formation(ships: PackedStringArray, first_cell: int, all: Array[PackedStringArray]) -> void:
	if ships.size() == FLEET_SIZE:
		all.append(ships)
		return
	for cell in range(first_cell, COLUMNS * ROWS):
		for letter in LETTERS:
			var extended := ships.duplicate()
			extended.append("%s%d%d" % [letter, (cell % COLUMNS) + 1, int(cell / float(COLUMNS)) + 1])
			_extend_formation(extended, cell + 1, all)


# Picks `count` different formations, always the same ones for a given count.
func _fixed_sample(all: Array[PackedStringArray], count: int) -> Array[PackedStringArray]:
	var rng := RandomNumberGenerator.new()
	rng.seed = SAMPLE_SEED
	count = mini(count, all.size())
	for i in range(count):
		var other := rng.randi_range(i, all.size() - 1)
		var swapped := all[i]
		all[i] = all[other]
		all[other] = swapped
	return all.slice(0, count)


# Random ships on random free positions that respect the placement rules, always the same ones.
func _free_sample(count: int) -> Array[PackedStringArray]:
	var rng := RandomNumberGenerator.new()
	rng.seed = SAMPLE_SEED
	var sample: Array[PackedStringArray] = []
	for i in range(count):
		var places: Array[Vector2] = []
		var ships := PackedStringArray()
		while ships.size() < FLEET_SIZE:
			var place := Placement.snap(Vector2(rng.randf() * CombatSim.FIELD_WIDTH, rng.randf() * Placement.ZONE_DEPTH))
			if Placement.is_far_enough(place, places):
				places.append(place)
				ships.append("%s%d:%d" % [LETTERS[rng.randi_range(0, LETTERS.size() - 1)], place.x, place.y])
		sample.append(ships)
	return sample


func _place(code: String) -> Vector2:
	if code.contains(":"):
		var numbers := code.substr(1).split(":")
		return Vector2(float(numbers[0]), float(numbers[1]))
	return CombatSim.grid_place(int(code[1]), int(code[2]))


# Starts the worker processes, waits for them, then merges their results into one CSV.
func _run_all(options: Dictionary) -> bool:
	var started := Time.get_ticks_msec()
	var workers: int = options["workers"]
	var battle_count := _battle_count()
	print("%d formations x %d fleets = %d battles in %d processes" % [formations.size(), PrototypeShipData.FLEET_ORDER.size(), battle_count, workers])

	var pids: Array[int] = []
	for i in range(workers):
		var arguments := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://Simulations/run_simulation.gd", "--"]
		arguments.append_array(OS.get_cmdline_user_args())
		arguments.append_array(["--workers=%d" % workers, "--worker=%d" % i])
		pids.append(OS.create_process(OS.get_executable_path(), arguments))
	while pids.any(func(pid): return pid > 0 and OS.is_process_running(pid)):
		OS.delay_msec(100)

	# Merge in battle order, so the file does not depend on the number of processes.
	var parts: Array[PackedStringArray] = []
	var row_count := 0
	for i in range(workers):
		var part_path := _part_path(options, i)
		parts.append(FileAccess.get_file_as_string(part_path).split("\n", false))
		row_count += parts[i].size()
		DirAccess.remove_absolute(part_path)
	if row_count != battle_count:
		printerr("A process failed: %d results out of %d. Nothing was saved." % [row_count, battle_count])
		return false

	var rows := PackedStringArray([HEADER])
	for battle in range(battle_count):
		rows.append(parts[battle % workers][int(battle / float(workers))])
	var path := _output_path(options) + ".csv"
	if not _save_rows(path, rows):
		return false
	var seconds := (Time.get_ticks_msec() - started) / 1000.0
	print("Saved %s in %.1f s (%.0f battles per second)" % [path, seconds, battle_count / seconds])
	return true


# One worker: plays every Nth battle.
func _run_share(options: Dictionary) -> bool:
	var rows := PackedStringArray()
	for battle in range(options["worker"], _battle_count(), options["workers"]):
		var fleet_name: String = PrototypeShipData.FLEET_ORDER[int(battle / float(formations.size()))]
		rows.append(_run_battle(fleet_name, formations[battle % formations.size()]))
	return _save_rows(_part_path(options, options["worker"]), rows)


func _battle_count() -> int:
	return formations.size() * PrototypeShipData.FLEET_ORDER.size()


func _output_path(options: Dictionary) -> String:
	return ProjectSettings.globalize_path(RESULTS_DIR + options["out"])


func _part_path(options: Dictionary, worker: int) -> String:
	return "%s.part%d" % [_output_path(options), worker]


func _save_rows(path: String, rows: PackedStringArray) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		printerr("Cannot write %s: %s" % [path, error_string(FileAccess.get_open_error())])
		return false
	file.store_string("\n".join(rows) + "\n")
	return true


func _run_battle(fleet_name: String, formation: PackedStringArray) -> String:
	var sim := CombatSim.new()
	var counts := {"R": 0, "T": 0, "B": 0}
	for code in formation:
		counts[code[0]] += 1
		sim.add_ship(true, TYPES[code[0]], _place(code))
	for enemy in PrototypeShipData.ENEMY_FLEETS[fleet_name]:
		sim.add_ship(false, enemy["type"], enemy["place"])

	var duration := sim.run_to_end()
	var result := sim.result()
	return "%s,%s,%d,%d,%d,%d,%d,%.1f,%.2f" % [
		fleet_name, " ".join(formation), counts["R"], counts["T"], counts["B"],
		result["enemies_destroyed"], result["enemies_survived"], result["player_hp"], duration
	]
