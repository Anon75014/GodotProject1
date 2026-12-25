extends SceneTree
# Plays many battles without graphics and saves one CSV row per battle.
# Run from the project folder:
#   godot --headless --path . --script res://Simulations/run_simulation.gd
#
# By default, every ship combination fights every other one, to check the balance.
#
# Options, after a "--":
#   --battles=100   battles per matchup (default 100; fleets of a single ship type get 4 times more)
#   --fleets        likely formations against the enemy fleets of the game instead, to check their difficulty
#   --out=name      file name in Simulations/results (default "duels", or "fleets" with --fleets)
#   --workers=8     Godot processes to run at once (default: half the logical cores; more was slower)
#
# Formations are ones a player is likely to try, not purely random ones: see _likely_formation().
# There are 100 for each ship combination, including the enemy fleets.
# Ships are written B225:50 (Bulwark, 225 units from the left, 50 behind the front line).
# The formations and matchups are always the same, so two runs can be compared.
# Work is split between processes because threads were slower: they compete for shared data.
# Open Simulations/analysis.ipynb to plot the results.

const CombatSim = preload("res://Scenes/Battle/combat_sim.gd")
const PrototypeShipData = preload("res://Custom_Ressources/PrototypeShipData.gd")
const Placement = preload("res://Scenes/Battle/placement.gd")

const FLEET_SIZE := 4
const FORMATIONS_PER_COMBINATION := 100
# The three matchups between fleets of a single ship type matter most, so they are measured more precisely.
const SINGLE_TYPE_FACTOR := 4
const SAMPLE_SEED := 20261222
const RESULTS_DIR := "res://Simulations/results/"
const DUELS_HEADER := "fleet_a,fleet_b,formation_a,formation_b,lost_a,lost_b,duration"
const FLEETS_HEADER := "fleet,formation,railguns,torpedoes,bulwarks,enemies_destroyed,enemies_survived,player_hp,duration"

# Ship letters as in docs/BATTLE.md, in the order of the CSV count columns.
const LETTERS := ["R", "T", "B"]
const TYPES := {"R": "Railgun", "T": "Torpedo", "B": "Bulwark"}

# Likely formations, in units. The back row is far enough to respect the minimum spacing.
const FRONT_ROW_DEPTHS := [0, 25, 50]
const ROW_GAPS := [100, 125, 150]
const SHIP_GAPS := [100, 125, 150, 175, 200, 225, 250, 300, 350, 400]

var formations: Array[PackedStringArray] = []
var duels: Array[Array] = [] # Pairs of formations. Empty with --fleets.


func _initialize() -> void:
	var options := _read_options()
	if options.is_empty():
		quit(1)
		return

	formations = _likely_sample(_all_combinations().size() * FORMATIONS_PER_COMBINATION)
	if not options["fleets"]:
		duels = _all_duels(options["battles"])

	if options["worker"] >= 0:
		quit(0 if _run_share(options) else 1)
	else:
		quit(0 if _run_all(options) else 1)


# Returns an empty dictionary if an option is wrong.
func _read_options() -> Dictionary:
	var options := {"battles": 100, "fleets": false, "out": "", "workers": maxi(1, int(OS.get_processor_count() / 2.0)), "worker": -1}
	for argument in OS.get_cmdline_user_args():
		var parts := argument.split("=")
		var name := parts[0].trim_prefix("--")
		var value := parts[1] if parts.size() == 2 else ""
		if name == "fleets" and value == "":
			options["fleets"] = true
		elif name in ["battles", "workers"] and value.is_valid_int() and int(value) > 0:
			options[name] = int(value)
		elif name == "worker" and value.is_valid_int(): # Internal: set by _run_all().
			options[name] = int(value)
		elif name == "out" and value.is_valid_filename():
			options["out"] = value.trim_suffix(".csv")
		else:
			printerr("Unknown or invalid option: ", argument)
			return {}
	if options["out"] == "":
		options["out"] = "fleets" if options["fleets"] else "duels"
	return options


# Every matchup between two different combinations, `count` battles each.
func _all_duels(count: int) -> Array[Array]:
	var pools := {}
	for formation in formations:
		pools.get_or_add(_combination(formation), []).append(formation)
	var combinations := _all_combinations()
	var all: Array[Array] = []
	for i in range(combinations.size()):
		for j in range(i + 1, combinations.size()):
			var a: Array = pools[combinations[i]]
			var b: Array = pools[combinations[j]]
			var is_single_type := _is_single_type(combinations[i]) and _is_single_type(combinations[j])
			for k in range(count * (SINGLE_TYPE_FACTOR if is_single_type else 1)):
				# Formations of A in order; those of B shift each time A starts over, so pairs do not repeat.
				all.append([a[k % a.size()], b[(k + (37 * int(k / float(a.size())))) % b.size()]])
	return all


func _is_single_type(combination: String) -> bool:
	return combination.count(combination[0]) == FLEET_SIZE


# The enemy fleets, then likely formations of each ship combination in turn. All different, always the same.
func _likely_sample(count: int) -> Array[PackedStringArray]:
	var rng := RandomNumberGenerator.new()
	rng.seed = SAMPLE_SEED
	var sample: Array[PackedStringArray] = []
	var known := {}
	for fleet_name in PrototypeShipData.FLEET_ORDER:
		var ships := PackedStringArray()
		for enemy in PrototypeShipData.ENEMY_FLEETS[fleet_name]:
			ships.append(_code(TYPES.find_key(enemy["type"]), enemy["place"]))
		sample.append(ships)
		known[" ".join(ships)] = true

	var combinations := _all_combinations()
	var made := {}
	for ships in sample: # The enemy fleets count towards their combination.
		var combination := _combination(ships)
		made[combination] = made.get(combination, 0) + 1
	while sample.size() < count:
		var next: String = combinations[0]
		for combination in combinations:
			if made.get(combination, 0) < made.get(next, 0):
				next = combination
		var formation := _likely_formation(next, rng)
		while known.has(" ".join(formation)):
			formation = _likely_formation(next, rng)
		known[" ".join(formation)] = true
		made[next] = made.get(next, 0) + 1
		sample.append(formation)
	return sample.slice(0, count)


# "RRRR", "RRRT"... to "BBBB".
func _all_combinations() -> Array[String]:
	var all: Array[String] = []
	for railguns in range(FLEET_SIZE, -1, -1):
		for torpedoes in range(FLEET_SIZE - railguns, -1, -1):
			all.append("R".repeat(railguns) + "T".repeat(torpedoes) + "B".repeat(FLEET_SIZE - railguns - torpedoes))
	return all


func _combination(ships: PackedStringArray) -> String:
	var letters := ""
	for letter in LETTERS:
		for ship in ships:
			letters += letter if ship[0] == letter else ""
	return letters


# Two evenly spaced rows. Bulwarks go in front of the others; without them, Torpedo ships go in front of
# Railguns because of their shorter range. Fleets of a single type keep 0 to 2 ships in the back row.
func _likely_formation(combination: String, rng: RandomNumberGenerator) -> PackedStringArray:
	var front_letter := "B" if combination.contains("B") else ("T" if combination.contains("T") else "R")
	var front := combination.count(front_letter)
	if front == FLEET_SIZE:
		front -= rng.randi_range(0, 2)
	var back_ships: Array[String] = []
	for letter in combination.replace(front_letter, ""):
		back_ships.append(letter)
	while front + back_ships.size() < FLEET_SIZE:
		back_ships.append(front_letter)
	for i in range(back_ships.size() - 1, 0, -1): # Any order from left to right.
		var other := rng.randi_range(0, i)
		var swapped := back_ships[i]
		back_ships[i] = back_ships[other]
		back_ships[other] = swapped

	var depth: int = FRONT_ROW_DEPTHS[rng.randi_range(0, FRONT_ROW_DEPTHS.size() - 1)]
	var row_gap: int = ROW_GAPS[rng.randi_range(0, ROW_GAPS.size() - 1)]
	var ships := PackedStringArray()
	for x in _row(front, rng):
		ships.append(_code(front_letter, Vector2(x, depth)))
	var back_row := _row(back_ships.size(), rng)
	for i in range(back_ships.size()):
		ships.append(_code(back_ships[i], Vector2(back_row[i], depth + row_gap)))
	return ships


# Sideways positions of evenly spaced ships, anywhere they fit.
func _row(count: int, rng: RandomNumberGenerator) -> Array[float]:
	var room := CombatSim.FIELD_WIDTH - (2.0 * Placement.EDGE_MARGIN)
	var gaps := SHIP_GAPS.filter(func(gap): return gap * (count - 1) <= room)
	var gap: float = gaps[rng.randi_range(0, gaps.size() - 1)]
	var free_steps := int((room - (gap * maxi(0, count - 1))) / Placement.SNAP)
	var left := Placement.EDGE_MARGIN + (rng.randi_range(0, free_steps) * Placement.SNAP)
	var row: Array[float] = []
	for i in range(count):
		row.append(left + (i * gap))
	return row


func _code(letter: String, place: Vector2) -> String:
	return "%s%d:%d" % [letter, place.x, place.y]



# Starts the worker processes, waits for them, then merges their results into one CSV.
func _run_all(options: Dictionary) -> bool:
	var started := Time.get_ticks_msec()
	var workers: int = options["workers"]
	var battle_count := _battle_count()
	print("%d battles in %d processes" % [battle_count, workers])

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

	var rows := PackedStringArray([FLEETS_HEADER if options["fleets"] else DUELS_HEADER])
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
		if options["fleets"]:
			var fleet_name: String = PrototypeShipData.FLEET_ORDER[int(battle / float(formations.size()))]
			rows.append(_run_against_fleet(fleet_name, formations[battle % formations.size()]))
		else:
			rows.append(_run_duel(duels[battle][0], duels[battle][1]))
	return _save_rows(_part_path(options, options["worker"]), rows)


func _battle_count() -> int:
	return duels.size() if not duels.is_empty() else formations.size() * PrototypeShipData.FLEET_ORDER.size()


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


func _run_duel(a: PackedStringArray, b: PackedStringArray) -> String:
	var sim := CombatSim.new()
	for code in a:
		sim.add_ship(true, TYPES[code[0]], CombatSim.read_place(code.substr(1)))
	for code in b:
		sim.add_ship(false, TYPES[code[0]], CombatSim.read_place(code.substr(1)))
	var duration := sim.run_to_end()
	var lost_a := 0
	var lost_b := 0
	for ship in sim.ships:
		if not ship.alive:
			if ship.is_player:
				lost_a += 1
			else:
				lost_b += 1
	return "%s,%s,%s,%s,%d,%d,%.2f" % [_combination(a), _combination(b), " ".join(a), " ".join(b), lost_a, lost_b, duration]


func _run_against_fleet(fleet_name: String, formation: PackedStringArray) -> String:
	var sim := CombatSim.new()
	var counts := {"R": 0, "T": 0, "B": 0}
	for code in formation:
		counts[code[0]] += 1
		sim.add_ship(true, TYPES[code[0]], CombatSim.read_place(code.substr(1)))
	for enemy in PrototypeShipData.ENEMY_FLEETS[fleet_name]:
		sim.add_ship(false, enemy["type"], enemy["place"])

	var duration := sim.run_to_end()
	var result := sim.result()
	return "%s,%s,%d,%d,%d,%d,%d,%.1f,%.2f" % [
		fleet_name, " ".join(formation), counts["R"], counts["T"], counts["B"],
		result["enemies_destroyed"], result["enemies_survived"], result["player_hp"], duration
	]
