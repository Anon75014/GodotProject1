extends SceneTree
# Writes the tables of the docs that come from the code or from simulation results.
# Run from the project folder:
#   godot --headless --path . --script res://Simulations/update_docs.gd
#
# Add "-- --check" to change nothing, and exit with 1 if a table is out of date.
#
# A table goes between two comments in a doc, for example:
#   <!-- generated: ships -->  ...  <!-- end -->
# Everything between them is replaced. Text outside them is never touched.
#
# Results come from Simulations/results, which is not committed. If a file is missing, its table is
# left as it is. The simulations themselves are run by run_simulation.gd and run_skirmishes.gd.

const CombatSim = preload("res://Scenes/Battle/combat_sim.gd")
const SkirmishMatch = preload("res://Scenes/Battle/skirmish_match.gd")
const SkirmishAI = preload("res://Scenes/Battle/skirmish_ai.gd")
const PrototypeShipData = preload("res://Custom_Ressources/PrototypeShipData.gd")
const Placement = preload("res://Scenes/Battle/placement.gd")
const ReferenceFights = preload("res://Tests/reference_fights.gd")
const RunSkirmishes = preload("res://Simulations/run_skirmishes.gd")

const RESULTS_DIR := "res://Simulations/results/"
# For each doc, its tables: name, function, and the result file it needs, if any.
const TABLES := {
	"res://docs/BATTLE.md": [["ships", "_ships", ""], ["enemy fleets", "_enemy_fleets", ""]],
	"res://docs/SKIRMISH.md": [["match", "_match_rules", ""], ["prices", "_prices", ""], ["base damage", "_base_damage", ""], ["actives", "_actives", ""], ["turret", "_turret", ""]],
	"res://docs/CAMPAIGN.md": [["passives", "_passives", ""]],
	"res://docs/BALANCE.md": [
		["triangle", "_triangle", "duels"],
		["fleets", "_fleets", "duels"],
		["placement", "_placement", "duels"],
		["skirmish plans", "_skirmish_plans", "skirmish_matches"],
		["skirmish opponents", "_skirmish_opponents", "skirmish_matches"],
		["skirmish upgrades", "_skirmish_upgrades", "skirmish_upgrades"],
		["skirmish fleets", "_skirmish_fleets", "skirmish_fleets"],
		["reference fights", "_reference_fights", ""]
	]
}
# A result file older than one of these may no longer match the game.
const RULES := {
	"duels": ["res://Custom_Ressources/PrototypeShipData.gd", "res://Scenes/Battle/combat_sim.gd", "res://Scenes/Battle/weapon_shape.gd"],
	"skirmish": ["res://Custom_Ressources/PrototypeShipData.gd", "res://Scenes/Battle/combat_sim.gd", "res://Scenes/Battle/weapon_shape.gd", "res://Scenes/Battle/skirmish_match.gd", "res://Scenes/Battle/skirmish_ai.gd"]
}

# The names used in the docs.
const SHIP_NAMES := {"Railgun": "Railgun", "Torpedo": "Torpedo ship", "Bulwark": "Bulwark"}
const WEAPON_NAMES := {"Railgun": ["Railgun", "Small gun"], "Torpedo": ["Torpedo"], "Bulwark": ["Light gun", "Volley"]}
const LETTERS := {"R": "Railgun", "T": "Torpedo", "B": "Bulwark"}
const PLAN_NAMES := {
	"Never adapts": "Even mix of the three ships, never adapts"
}
# How a battle can be won, from the best win to the worst.
const WINS := ["Wipeout", "Clear", "Close", "Pyrrhic"]


func _initialize() -> void:
	var check := "--check" in OS.get_cmdline_user_args()
	var changed := 0
	var failed := false
	for path in TABLES:
		var before := FileAccess.get_file_as_string(path)
		var text := before
		for table in TABLES[path]:
			var opening := "<!-- generated: %s -->" % table[0]
			var start := text.find(opening)
			var end := text.find("<!-- end -->", start)
			if start < 0 or end < 0:
				printerr("%s: no place for the table \"%s\"" % [path, table[0]])
				failed = true
				continue
			if table[2] != "" and not _has_results(table[2]):
				continue
			var content: String = call(table[1])
			var updated := text.substr(0, start) + opening + "\n" + content.strip_edges() + "\n" + text.substr(end)
			if updated != text:
				changed += 1
				print("%s: \"%s\" %s" % [path, table[0], "is out of date" if check else "updated"])
			text = updated
		if text != before and not check:
			FileAccess.open(path, FileAccess.WRITE).store_string(text)
	if changed == 0 and not failed:
		print("All tables are up to date")
	quit(1 if failed or (check and changed > 0) else 0)


func _has_results(name: String) -> bool:
	var path := RESULTS_DIR + name + ".csv"
	if not FileAccess.file_exists(path):
		print("No %s.csv: its tables are left as they are" % name)
		return false
	for rules in RULES["duels" if name == "duels" else "skirmish"]:
		if FileAccess.get_modified_time(rules) > FileAccess.get_modified_time(path):
			print("Warning: %s changed after %s.csv was made. Run that simulation again." % [rules.get_file(), name])
	return true


# --- From the code ---

func _ships() -> String:
	var types := PrototypeShipData.SHIP_TYPE_ORDER
	var stats := PrototypeShipData.SHIP_STATS
	var rows := [["", "HP", "Shield, absorbed before HP", "Damage taken from the front", "Speed (units/s)", "Beats, and targets first"]]
	for type in types:
		var ship: Dictionary = stats[type]
		rows.append([
			SHIP_NAMES[type], _number(ship["hp"]), _number(ship["shield"]) if ship.has("shield") else "None",
			_percent(100.0 * ship.get("front_armor_multiplier", 1.0)), _number(PrototypeShipData.SHIP_SPEED), SHIP_NAMES[ship["priority"]]
		])
	var weapons := [["Weapon", "Ship", "Damage", "Against shields", "Reload", "Ignores frontal armor", "Area it covers"]]
	for type in types:
		for i in range(stats[type]["weapons"].size()):
			var weapon: Dictionary = stats[type]["weapons"][i]
			var damage := _number(weapon["damage"])
			if weapon.has("splash_damage"):
				damage += ", and %s to other enemies within %s units" % [_number(weapon["splash_damage"]), _number(weapon["splash_radius"])]
			weapons.append([
				WEAPON_NAMES[type][i], SHIP_NAMES[type], damage, "x %s" % _number(weapon.get("shield_multiplier", 1.0)),
				"%s s" % _number(weapon["reload"]) if weapon.has("reload") else "Once per enemy passed",
				"Yes" if weapon.get("ignores_front_armor", false) else "No", _area(weapon["shape"])
			])
	return "%s\n\n%s" % [_table(_transposed(rows)), _table(weapons)]


func _area(shape: Dictionary) -> String:
	match shape["type"]:
		"line":
			return "Line ahead: %s wide, %s long" % [_number(shape["half_width"] * 2.0), _number(shape["range"])]
		"cone":
			return "Cone ahead: %s degrees either side, %s long" % [_number(shape["angle"]), _number(shape["range"])]
		"side_rear":
			return "Sides and rear: a circle of radius %s, without the %s degrees either side of straight ahead" % [_number(shape["range"]), _number(shape["angle"])]
		"circle":
			return "Circle ahead: radius %s, touching the ship, so %s at most" % [_number(shape["radius"]), _number(shape["radius"] * 2.0)]
		"broadside":
			return "An arc on each side: %s degrees either side of straight sideways, radius %s" % [_number(shape["angle"]), _number(shape["range"])]
	return str(shape)


func _enemy_fleets() -> String:
	var rows := [["Fleet", "Formation", "Example solution"]]
	for fleet in PrototypeShipData.FLEET_ORDER:
		var ships := []
		for ship in PrototypeShipData.ENEMY_FLEETS[fleet]:
			ships.append("%s%d:%d" % [LETTERS.find_key(ship["type"]), ship["place"].x, ship["place"].y])
		rows.append([fleet, " ".join(ships), ReferenceFights.SOLUTIONS.get(fleet, "")])
	return _table(rows)


func _match_rules() -> String:
	return _table([
		["Rule", "Value"],
		["Base HP", _number(SkirmishMatch.BASE_HP)],
		["Time between waves", "The player decides, once the fight is over"],
		["Damage to a base", "%s%% of (full HP + explosives), x share of HP left" % _number(SkirmishMatch.BASE_DAMAGE_RATE * 100.0)],
		["Longest match", "%d waves" % SkirmishMatch.MAX_WAVES],
		["Distance between the two front lines", "%s units (Battle test: %s)" % [_number(SkirmishMatch.FRONT_DISTANCE), _number(CombatSim.FRONT_DISTANCE)]],
		["Distance from a base to the front line behind it", "%s units" % _number(SkirmishMatch.BASE_DISTANCE)],
		["Distance from the enemy front line at which a ship scouts", "%s units" % _number(SkirmishMatch.SCOUT_DISTANCE)]
	])


func _prices() -> String:
	return _table([
		["Rule", "Value"],
		["Starting scrap", str(SkirmishMatch.START_SCRAP)],
		["Income, when a fight is over", "%d after the first, then %d more each time. The same for both sides" % [SkirmishMatch.FIRST_INCOME, SkirmishMatch.INCOME_RISE]],
		["Any ship", str(SkirmishMatch.SHIP_COST)],
		["Selling a ship that has fought", str(roundi(SkirmishMatch.SHIP_COST * SkirmishMatch.REFUND))],
		["Selling a ship bought since the last wave", "%d, so that a mistake costs nothing" % SkirmishMatch.SHIP_COST],
		["Largest fleet", "No limit but scrap and space: ships stand at least %s units apart" % _number(Placement.MIN_SPACING)]
	])


func _base_damage() -> String:
	var rows := [["Ship", "Full HP", "Explosives", "Damage with full HP", "With 10% of its HP"]]
	for type in PrototypeShipData.SHIP_TYPE_ORDER:
		var stats: Dictionary = PrototypeShipData.SHIP_STATS[type]
		rows.append([SHIP_NAMES[type], _number(stats["hp"]), _number(stats.get("explosives", 0.0)), "%.0f" % SkirmishMatch.base_damage(type, 1.0), "%.1f" % SkirmishMatch.base_damage(type, 0.1)])
	return _table(rows)


func _passives() -> String:
	var rows := [["Upgrade", "Ship", "Effect"]]
	for type in PrototypeShipData.SHIP_TYPE_ORDER:
		var passive: Dictionary = PrototypeShipData.PASSIVES[type]
		var effect: String = passive["text"].replace("\n", " ")
		if passive.has("escort_distance"):
			effect += ", at most %s units away" % _number(passive["escort_distance"])
		rows.append([passive["name"], SHIP_NAMES[type], effect])
	return _table(rows)


func _actives() -> String:
	var rows := [["Weapon", "Ship", "Price", "Aim", "Effect"]]
	for type in PrototypeShipData.SHIP_TYPE_ORDER:
		var active: Dictionary = PrototypeShipData.ACTIVES[type]
		var row := [active["name"], SHIP_NAMES[type], str(SkirmishMatch.ACTIVE_COSTS[type])]
		match active["shape"]:
			"line":
				row.append_array(["Line: %s long, %s wide, up to %s degrees from straight ahead" % [_number(active["range"]), _number(active["half_width"] * 2.0), _number(active["angle"])],
					"%s damage to every enemy on it" % _number(active["weapon"]["damage"])])
			"circle":
				row.append_array(["Circle: radius %s, up to %s units away" % [_number(active["radius"]), _number(active["range"])],
					"Explodes after %s s: %s damage to every enemy inside" % [_number(active["delay"]), _number(active["weapon"]["damage"])]])
			"shield":
				row.append_array(["Cone: %s long, %s degrees either side, any direction" % [_number(active["range"]), _number(active["angle"])],
					"Gives a %s shield to every ally inside, Sentries included" % _number(active["shield"])])
		rows.append(row)
	return "At most %d per wave.\n\n%s" % [SkirmishMatch.MAX_ACTIVES, _table(rows)]


func _turret() -> String:
	var stats: Dictionary = PrototypeShipData.SHIP_STATS["Turret"]
	var weapon: Dictionary = stats["weapons"][0]
	return _table([
		["Rule", "Value"],
		["Price", "%d. At most %d at a time" % [SkirmishMatch.TURRET_COST, SkirmishMatch.MAX_TURRETS]],
		["Place", "%s to %s units in front of its own front line" % [_number(SkirmishMatch.TURRET_DEPTHS.x), _number(SkirmishMatch.TURRET_DEPTHS.y)]],
		["HP", _number(stats["hp"])],
		["Weapon", "%s damage every %s s, up to %s units all around" % [_number(weapon["damage"]), _number(weapon["reload"]), _number(weapon["shape"]["range"])]],
		["Paid to the enemy when destroyed", "%d scrap" % SkirmishMatch.TURRET_BOUNTY],
		["Seen by the enemy", "Once a ship or a Sentry is within %s units" % _number(SkirmishMatch.TURRET_SIGHT)]
	])


func _reference_fights() -> String:
	var rows := [["Player", "Enemy", "HP left: player / enemy"]]
	for fight in ReferenceFights.REFERENCE_FIGHTS:
		var hp := func(list): return ", ".join(list.map(func(value): return str(roundi(value))))
		rows.append([fight[0], fight[1], "%s / %s" % [hp.call(fight[2]), hp.call(fight[3])]])
	return _table(rows)


# --- From the simulations ---

func _triangle() -> String:
	var rates := _win_rates(_read("duels"))
	var single := ["RRRR", "TTTT", "BBBB"]
	var rows := [["Your fleet"] + single.map(func(fleet): return "Against %s" % _fleet_name(fleet))]
	for fleet in single:
		rows.append([_fleet_name(fleet)] + single.map(func(enemy): return "50%" if enemy == fleet else _percent(rates[fleet][enemy])))
	return "%s\n\n%s" % [_measured("duels"), _table(rows)]


func _fleets() -> String:
	var ends := {} # fleet -> enemy -> how the battles end
	for battle in _read("duels"):
		for side in [["fleet_a", "fleet_b", "lost_a", "lost_b"], ["fleet_b", "fleet_a", "lost_b", "lost_a"]]:
			var against: Dictionary = ends.get_or_add(battle[side[0]], {}).get_or_add(battle[side[1]], {"battles": 0})
			var end := _end(int(battle[side[2]]), int(battle[side[3]]))
			against["battles"] += 1
			against[end] = against.get(end, 0) + 1
	var results := []
	for fleet in ends:
		var shares := {}
		for end in WINS + ["Draw"]:
			shares[end] = 0.0
			for enemy in ends[fleet]:
				shares[end] += 100.0 * ends[fleet][enemy].get(end, 0) / ends[fleet][enemy]["battles"] / ends[fleet].size()
		var rate: float = shares["Draw"] / 2.0
		for end in WINS:
			rate += shares[end]
		results.append({"fleet": fleet, "rate": rate, "shares": shares})
	results.sort_custom(func(a, b): return a["rate"] > b["rate"])
	var rows := [["Rank", "Your fleet", "Win rate"] + WINS + ["Draw"]]
	for i in range(results.size()):
		var name := _fleet_name(results[i]["fleet"])
		if results[i]["fleet"] in ["RRRR", "TTTT", "BBBB"]:
			name = "**%s**" % name
		rows.append([str(i + 1), name, "**%s**" % _percent(results[i]["rate"])] + (WINS + ["Draw"]).map(func(end): return _percent(results[i]["shares"][end])))
	return "%s\n\n%s" % [_measured("duels"), _table(rows)]


func _end(lost: int, destroyed: int) -> String:
	if destroyed < lost:
		return "Loss"
	if destroyed == lost:
		return "Draw"
	if lost >= 2:
		return "Pyrrhic"
	if destroyed == 4:
		return "Wipeout"
	return "Clear" if destroyed - lost >= 2 else "Close"


func _placement() -> String:
	var rates := _win_rates(_read("duels"))
	var mixed := rates.keys().filter(func(fleet): return fleet.count(fleet[0]) < fleet.length())
	var groups := [["50 to 65% (open)", 65.0, 0], ["65 to 80% (advantage)", 80.0, 0], ["80 to 90% (hard)", 90.0, 0], ["90 to 100% (almost decided)", INF, 0]]
	var total := 0
	for i in range(mixed.size()):
		for j in range(i):
			var favorite: float = maxf(rates[mixed[i]][mixed[j]], rates[mixed[j]][mixed[i]])
			for group in groups:
				if favorite < group[1]:
					group[2] += 1
					break
			total += 1
	var rows := [["How often the favorite wins", "Matchups, out of %d" % total]]
	for group in groups:
		rows.append([group[0], "%d (%s)" % [group[2], _percent(100.0 * group[2] / total)]])
	return "%s\n\n%s" % [_measured("duels"), _table(rows)]


func _skirmish_plans() -> String:
	var points := {} # plan -> [points, matches], against the other plans
	var durations := []
	var mixed := [] # Between plans that use several ship types.
	var at_limit := 0
	var with_lead := 0
	var lead_wins := 0
	var matches := _read("skirmish_matches").filter(func(row): return row["test"] == "plans")
	var pair_matches := 0
	for row in matches:
		pair_matches = maxi(pair_matches, int(row["seed"]) + 1)
		if row["plan_a"] == row["plan_b"]:
			continue
		var score: float = {"a": 1.0, "b": 0.0}.get(row["result"], 0.5)
		for side in [[row["plan_a"], score], [row["plan_b"], 1.0 - score]]:
			var record: Array = points.get_or_add(side[0], [0.0, 0])
			record[0] += side[1]
			record[1] += 1
		durations.append(int(row["waves"]))
		if not row["plan_a"].begins_with("Only") and not row["plan_b"].begins_with("Only"):
			mixed.append(int(row["waves"]))
		at_limit += int(float(row["duration"]) >= SkirmishMatch.MAX_TIME)
		var lead := float(row["base_a_half"]) - float(row["base_b_half"])
		if absf(lead) > 1.0:
			with_lead += 1
			lead_wins += int(row["result"] == ("a" if lead > 0.0 else "b"))
	durations.sort()
	mixed.sort()
	var usual: int = mixed[mixed.size() / 2]
	var middle := durations.size() / 2
	var typical := roundi((durations[middle] + durations[durations.size() - 1 - middle]) / 2.0)
	var plans := points.keys()
	plans.sort_custom(func(a, b): return points[a][0] / points[a][1] > points[b][0] / points[b][1])
	var rows := [["Plan", "Win rate"]]
	for plan in plans:
		rows.append([PLAN_NAMES.get(plan, plan), _percent(100.0 * points[plan][0] / points[plan][1])])
	return "%s %d matches per pair of plans.\n\n%s\n\n- **Typical match:** %d waves. %s reach the longest match. Between plans that mix ship types: %d waves.\n- **The side ahead after 5 waves** wins %s of the time." % [
		_measured("skirmish_matches"), pair_matches, _table(rows), typical,
		_percent(100.0 * at_limit / durations.size()), usual, _percent(100.0 * lead_wins / with_lead)
	]


# A simulated player against each opponent, for each way to buy active weapons.
func _skirmish_opponents() -> String:
	var tests := [] # In the order of the simulation.
	var points := {} # opponent -> test -> [points, matches, waves]
	var details := {} # test -> what it owned: weapons and waves from the 4th wave on, scrap left, fleets of waves 4 and 8
	for row in _read("skirmish_matches"):
		if row["test"] == "plans":
			continue
		var record: Array = points.get_or_add(row["plan_b"], {}).get_or_add(row["test"], [0.0, 0, 0])
		record[0] += {"a": 1.0, "b": 0.0}.get(row["result"], 0.5)
		record[1] += 1
		record[2] += int(row["waves"])
		var owned: Dictionary = details.get_or_add(row["test"], {"weapons": 0, "waves": 0, "scrap": [], "fleet_4": [], "fleet_8": []})
		var bought: PackedStringArray = row["actives"].split("/")
		var fleets: PackedStringArray = row["fleets"].split("/")
		for i in range(3, bought.size()):
			owned["weapons"] += int(bought[i])
			owned["waves"] += 1
		owned["scrap"].append(int(row["scrap_a"]))
		for wave in [4, 8]:
			if fleets.size() >= wave:
				owned["fleet_%d" % wave].append(int(fleets[wave - 1]))
	for test in RunSkirmishes.PLAYER_TESTS:
		tests.append(test)
	var titles := tests.map(func(test): return test.capitalize().substr(0, 1) + test.substr(1))
	var rows := [["Win rate against"] + titles]
	var lengths := []
	for opponent in SkirmishAI.STYLES:
		rows.append([opponent] + tests.map(func(test): return _percent(100.0 * points[opponent][test][0] / points[opponent][test][1])))
		var sums := [0, 0]
		for test in tests:
			sums[0] += points[opponent][test][2]
			sums[1] += points[opponent][test][1]
		lengths.append("%s %.1f" % [opponent, float(sums[0]) / sums[1]])
	var owned_rows := [["The simulated player has"] + titles]
	for line in [["Ships in wave 4", "fleet_4"], ["Ships in wave 8", "fleet_8"], ["Scrap left at the end", "scrap"]]:
		owned_rows.append([line[0]] + tests.map(func(test): return _typical(details[test][line[1]])))
	owned_rows.append(["Active weapons per wave, from wave 4"] + tests.map(func(test): return "%.1f" % (float(details[test]["weapons"]) / maxi(1, details[test]["waves"]))))
	return "%s %d matches per win rate.\n\n%s\n\n%s\n\nAverage number of waves: %s." % [
		_measured("skirmish_matches"), points.values()[0].values()[0][1], _table(rows), _table(owned_rows), ", ".join(lengths)
	]


# The middle value.
func _typical(values: Array) -> String:
	values.sort()
	return "-" if values.is_empty() else str(values[values.size() / 2])


func _skirmish_upgrades() -> String:
	var purchases := {} # purchase -> [battles, wins, lost, destroyed, damage taken, damage dealt]
	for row in _read("skirmish_upgrades"):
		var sums: Array = purchases.get_or_add(row["purchase"], [0, 0.0, 0.0, 0.0, 0.0, 0.0])
		var lost := int(row["lost"])
		var destroyed := int(row["destroyed"])
		sums[0] += 1
		sums[1] += 1.0 if destroyed > lost else (0.5 if destroyed == lost else 0.0)
		var values := [lost, destroyed, float(row["damage_taken"]), float(row["damage_dealt"])]
		for i in range(4):
			sums[i + 2] += values[i]
	var rows := [["Your side has", "Win rate", "Ships lost", "Ships destroyed", "Damage to your base", "Damage to the enemy base"]]
	for purchase in purchases:
		var sums: Array = purchases[purchase]
		rows.append([purchase, _percent(100.0 * sums[1] / sums[0])] + [2, 3].map(func(i): return "%.1f" % (sums[i] / sums[0])) + [4, 5].map(func(i): return "%.0f" % (sums[i] / sums[0])))
	return "%s %d waves per row.\n\n%s" % [_measured("skirmish_upgrades"), purchases["Nothing"][0], _table(rows)]


func _skirmish_fleets() -> String:
	var rates := _win_rates(_read("skirmish_fleets"))
	var single := {}
	var averages := []
	for fleet in rates:
		averages.append(rates[fleet].values().reduce(func(sum, rate): return sum + rate, 0.0) / rates[fleet].size())
		var parts := RegEx.create_from_string("(\\d+)R(\\d+)T(\\d+)B").search(fleet)
		for i in range(3):
			if parts.get_string(i + 1) != "0" and fleet.count("0") == 2:
				single["RTB"[i]] = fleet
	var counters := []
	for pair in ["RT", "TB", "BR"]:
		counters.append("%ss beat %ss %s of the time" % [SHIP_NAMES[LETTERS[pair[0]]], SHIP_NAMES[LETTERS[pair[1]]], _percent(rates[single[pair[0]]][single[pair[1]]])])
	return "%s The %d fleets win %s to %s of their battles. %s." % [
		_measured("skirmish_fleets"), rates.size(), _percent(averages.min()), _percent(averages.max()), ", ".join(counters)
	]


# fleet -> enemy fleet -> win rate in percent. A draw counts as half a win.
func _win_rates(battles: Array) -> Dictionary:
	var sums := {}
	for battle in battles:
		var difference := int(battle["lost_b"]) - int(battle["lost_a"])
		var score := 50.0 + (50.0 * signi(difference))
		for side in [[battle["fleet_a"], battle["fleet_b"], score], [battle["fleet_b"], battle["fleet_a"], 100.0 - score]]:
			var record: Array = sums.get_or_add(side[0], {}).get_or_add(side[1], [0.0, 0])
			record[0] += side[2]
			record[1] += 1
	var rates := {}
	for fleet in sums:
		rates[fleet] = {}
		for enemy in sums[fleet]:
			rates[fleet][enemy] = sums[fleet][enemy][0] / sums[fleet][enemy][1]
	return rates


# --- Helpers ---

# One dictionary per row of a result file.
func _read(name: String) -> Array:
	var lines := FileAccess.get_file_as_string(RESULTS_DIR + name + ".csv").strip_edges().split("\n")
	var header := lines[0].strip_edges().split(",")
	var rows := []
	for i in range(1, lines.size()):
		var values := lines[i].strip_edges().split(",")
		var row := {}
		for j in range(header.size()):
			row[header[j]] = values[j]
		rows.append(row)
	return rows


func _measured(name: String) -> String:
	return "Measured on %s." % Time.get_date_string_from_unix_time(FileAccess.get_modified_time(RESULTS_DIR + name + ".csv"))


# TTBB -> 2 Torpedo ships + 2 Bulwarks
func _fleet_name(fleet: String) -> String:
	var parts := []
	for letter in LETTERS:
		var count := fleet.count(letter)
		if count > 0:
			parts.append("%d %s%s" % [count, SHIP_NAMES[LETTERS[letter]], "s" if count > 1 else ""])
	return " + ".join(parts)


func _number(value: float) -> String:
	return String.num(value, 2).trim_suffix(".0")


func _percent(value: float) -> String:
	return "%d%%" % roundi(value)


func _transposed(rows: Array) -> Array:
	var result := []
	for i in range(rows[0].size()):
		result.append(rows.map(func(row): return row[i]))
	return result


func _table(rows: Array) -> String:
	var lines := []
	for row in rows:
		lines.append("| %s |" % " | ".join(row))
	lines.insert(1, "|%s" % "---|".repeat(rows[0].size()))
	return "\n".join(lines)
