extends SceneTree
# Plays Crossfire matches without graphics. Run from the project folder:
#   godot --headless --path . --script res://Simulations/run_crossfire.gd
#
# Prints the base damage between the enemy fleets, then plays full matches against each of them
# and saves one CSV row per match.
#
# Options, after a "--":
#   --interval=20   seconds between waves (default 20)
#   --table         only the base damage table
#   --fixed         only the matches of a player who never changes ships
#   --changing      only the matches of a player who changes one ship per wave
#
# Each run uses one core. To go faster, run --table, --fixed and --changing at the same time.

const CombatSim = preload("res://Scenes/Battle/combat_sim.gd")
const CrossfireMatch = preload("res://Scenes/Battle/crossfire_match.gd")
const PrototypeShipData = preload("res://Custom_Ressources/PrototypeShipData.gd")

const TABLE_WAVES := 10
const SHORT_NAMES := ["4R", "4T", "4B", "2B2R", "2B2T", "1B3R", "2T2R", "2B1R1T"]
const TYPES := {"R": "Railgun", "T": "Torpedo", "B": "Bulwark"}
# The example solutions of PROTOTYPE.md, in the order of FLEET_ORDER.
const SOLUTIONS := [
	"B150:0 B350:0 B550:0 R350:100", "R50:0 R250:0 R450:0 R650:0",
	"T200:25 T350:25 T500:25 T650:25", "B250:25 T125:125 T325:125 T525:125",
	"T225:50 T525:50 R100:150 R400:150", "B75:50 B300:50 B525:50 B475:150",
	"B700:50 R100:175 R275:175 R450:175", "B300:0 T125:125 R325:125 T525:125"
]
const CSV_HEADER := "interval,player_changes,enemy_fleet,start,result,waves,duration,player_base,enemy_base"


func _initialize() -> void:
	var interval := 20.0
	var parts := []
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--interval="):
			interval = float(argument.trim_prefix("--interval="))
		elif argument in ["--table", "--fixed", "--changing"]:
			parts.append(argument)
		else:
			printerr("Unknown option: %s" % argument)
			quit(1)
			return
	if interval <= 0.0:
		printerr("--interval must be above 0")
		quit(1)
		return
	if parts.is_empty() or parts.has("--table"):
		_print_damage_table(interval)
	if parts.is_empty() or parts.has("--fixed"):
		_play_matches(interval, false)
	if parts.is_empty() or parts.has("--changing"):
		_play_matches(interval, true)
	quit()


# Fixed fleets, 10 waves, bases that never fall. The last wave meets no wave behind it,
# so its damage is counted apart: in a real match, waves keep coming.
func _print_damage_table(interval: float) -> void:
	print("Base damage after %d waves, one every %d s: row fleet's / column fleet's (without the last wave)" % [TABLE_WAVES, interval])
	for a in range(PrototypeShipData.FLEET_ORDER.size()):
		var cells := []
		for b in range(a, PrototypeShipData.FLEET_ORDER.size()):
			var damage := _fixed_damage(_fleet(a), _fleet(b), interval)
			cells.append("%s %d/%d (%d/%d)" % [SHORT_NAMES[b], roundi(damage[0]), roundi(damage[1]), roundi(damage[2]), roundi(damage[3])])
		print("%s: %s" % [SHORT_NAMES[a], "  ".join(cells)])


func _fixed_damage(player: Array, enemy: Array, interval: float) -> Array:
	var game := CrossfireMatch.new(interval, player, enemy)
	game.enemy_adapts = false
	game.max_waves = TABLE_WAVES
	var ship_count := player.size() + enemy.size()
	var damage := [0.0, 0.0, 0.0, 0.0]
	while game.time() < (interval * (TABLE_WAVES - 1)) + 20.0:
		game.step()
		for hit in game.base_hits:
			var side := 0 if hit.ship.is_player else 1
			damage[side] += hit.damage
			if hit.ship.id < ship_count * (TABLE_WAVES - 1):
				damage[side + 2] += hit.damage
	return damage


func _play_matches(interval: float, player_changes: bool) -> void:
	var path := "res://Simulations/results/crossfire_%d_%s.csv" % [interval, "changing" if player_changes else "fixed"]
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		printerr("Cannot write %s" % path)
		return
	file.store_line(CSV_HEADER)
	var results := {"win": 0, "loss": 0, "draw": 0}
	var durations := []
	for enemy in range(PrototypeShipData.FLEET_ORDER.size()):
		var starts := {"solution": _formation(SOLUTIONS[enemy])}
		for i in range(SHORT_NAMES.size()):
			starts[SHORT_NAMES[i]] = _fleet(i)
		for start in starts:
			var game := _play(starts[start], _fleet(enemy), interval, player_changes)
			var result: String = {CrossfireMatch.Result.PLAYER: "win", CrossfireMatch.Result.ENEMY: "loss", CrossfireMatch.Result.DRAW: "draw"}[game.result]
			results[result] += 1
			durations.append(game.time())
			file.store_line("%d,%s,%s,%s,%s,%d,%.1f,%.1f,%.1f" % [
				interval, player_changes, SHORT_NAMES[enemy], start, result, game.wave, game.time(),
				maxf(game.player_base_hp, 0.0), maxf(game.enemy_base_hp, 0.0)
			])
	durations.sort()
	print("%d s, player %s: %s. Duration: half under %d s, 90%% under %d s, %d of %d reach the time limit" % [
		interval, "changes one ship per wave" if player_changes else "never changes", results,
		durations[durations.size() / 2], durations[int(durations.size() * 0.9)],
		durations.filter(func(d): return d >= CrossfireMatch.MAX_TIME).size(), durations.size()
	])
	print("Saved %s" % path)


func _play(player: Array, enemy: Array, interval: float, player_changes: bool) -> CrossfireMatch:
	var game := CrossfireMatch.new(interval, player.duplicate(true), enemy)
	while game.result == CrossfireMatch.Result.NONE:
		if player_changes and game.wave > 0 and game.is_launch_due():
			_counter_enemy(game)
		game.step()
	return game


# A simple player: one ship becomes the counter to the type the next enemy wave uses most.
func _counter_enemy(game: CrossfireMatch) -> void:
	var enemy_type: String = CrossfireMatch.types_by_count(game.enemy_formation)[0]
	var index := CrossfireMatch.find_change(game.player_formation, enemy_type, 4)
	if index != -1:
		game.player_formation[index]["type"] = CrossfireMatch.counter_to(enemy_type)


func _fleet(index: int) -> Array:
	return PrototypeShipData.ENEMY_FLEETS[PrototypeShipData.FLEET_ORDER[index]].duplicate(true)


func _formation(text: String) -> Array:
	var formation := []
	for code in text.split(" "):
		formation.append({"type": TYPES[code[0]], "place": CombatSim.read_place(code.substr(1))})
	return formation
