extends RefCounted
# The campaign map: territories, who holds them, who borders whom, and what the fog hides.
# No nodes and no graphics. The screen (Scenes/Maps/campaign.gd) only displays it.
#
# Nothing here depends on the shape of a ring: neighbors are a list, so that the map can change shape later.

# The first version has two factions. Colors are placeholders.
const FACTIONS := {
	"Junta": {"language": "Spanish", "color": Color("4cc3ff")},
	"Baraza": {"language": "Swahili", "color": Color("55d68b")}
}

# In order around the ring. "angle" is only for the screen: degrees clockwise from the top.
const TERRITORIES := [
	{"name": "Mine", "station": "industrial_mining_station", "owner": "Junta", "angle": -22.5, "neighbors": [7, 1]},
	{"name": "Fortress", "station": "military_defence_station", "owner": "Junta", "angle": 22.5, "neighbors": [0, 2]},
	{"name": "Shipyard", "station": "massive_shipyard_station", "owner": "Junta", "angle": 67.5, "neighbors": [1, 3]},
	{"name": "Laboratory", "station": "advanced_research_complex", "owner": "Baraza", "angle": 112.5, "neighbors": [2, 4]},
	{"name": "Mine", "station": "industrial_mining_station", "owner": "Baraza", "angle": 157.5, "neighbors": [3, 5]},
	{"name": "Fortress", "station": "military_defence_station", "owner": "Baraza", "angle": 202.5, "neighbors": [4, 6]},
	{"name": "Shipyard", "station": "massive_shipyard_station", "owner": "Baraza", "angle": 247.5, "neighbors": [5, 7]},
	{"name": "Laboratory", "station": "advanced_research_complex", "owner": "Junta", "angle": 292.5, "neighbors": [6, 0]}
]

# The opponent of every skirmish, in skirmish_ai.gd. Factions have no style of their own yet.
const OPPONENT := "Easy"

# HIDDEN: under the fog, owner unknown. BORDER: next to a territory of the player. OWN: held by the player.
enum Sight { HIDDEN, BORDER, OWN }


class Territory:
	var id: int
	var name: String
	var station: String # Its picture, without the folder and the extension.
	var owner: String # The faction that holds it.
	var angle: float
	var neighbors: Array[int] = []


var territories: Array[Territory] = []
var player_faction: String # Empty until the player has chosen: then they hold and see nothing.


func _init(faction := "") -> void:
	player_faction = faction
	for data in TERRITORIES:
		var territory := Territory.new()
		territory.id = territories.size()
		territory.name = data["name"]
		territory.station = data["station"]
		territory.owner = data["owner"]
		territory.angle = data["angle"]
		territory.neighbors.assign(data["neighbors"])
		territories.append(territory)


func held_by(faction: String) -> Array[Territory]:
	return territories.filter(func(territory): return territory.owner == faction)


func neighbors_of(territory: Territory) -> Array[Territory]:
	var result: Array[Territory] = []
	for id in territory.neighbors:
		result.append(territories[id])
	return result


func sight(territory: Territory) -> Sight:
	if territory.owner == player_faction:
		return Sight.OWN
	for neighbor in neighbors_of(territory):
		if neighbor.owner == player_faction:
			return Sight.BORDER
	return Sight.HIDDEN


# The player's territories from which this one can be attacked. Empty if it cannot be.
func attack_origins(target: Territory) -> Array[Territory]:
	if target.owner == player_faction:
		return []
	return neighbors_of(target).filter(func(neighbor): return neighbor.owner == player_faction)


# The winner takes the territory of the other side: attacking is a risk. After a draw ("" as winner), nothing changes.
func finish_attack(from: Territory, target: Territory, winner: String) -> void:
	if winner != "":
		from.owner = winner
		target.owner = winner


# The campaign ends when one faction holds the whole ring.
func is_over() -> bool:
	return territories.all(func(territory): return territory.owner == territories[0].owner)
