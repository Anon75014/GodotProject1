# Campaign map: visual reference

A clickable draft of the map for **Campaign test**. Open `index.html` in a browser: drag, zoom, tap a territory, switch the fog off. The designer approved its look. It is a picture of the goal, not code to port. The Godot version is built: what it does, and how it differs, is in [CAMPAIGN.md](../CAMPAIGN.md#the-map).

**Station pictures** load from `Assets/Bases`. Most are not in Git, because of their licence: never copy them here or embed them in the page. A missing picture is replaced by the station's initial.

## Agreed by the designer

- An artificial ring around the planet, split into 8 territories held by 4 factions. The natural ring of rocks turns slowly behind it.
- The map opens zoomed in on the player's arc, and zooms out to the whole ring. It has fog of war.
- A skirmish started from the map shows two station pictures: the base of the attacking territory and the base of the attacked one. Never random pictures.

## Only in this draft [Proposed]

Clockwise from the top left. The last territory borders the first.

| Territory | Faction | Gives | Picture |
|---|---|---|---|
| 1. Mine | Junta (player) | More scrap after each fight | `industrial_mining_station` |
| 2. Fortress | Junta (player) | More base HP | `military_defence_station` |
| 3. Shipyard | Yuan | An extra starting ship | `massive_shipyard_station` |
| 4. Laboratory | Yuan | Cheaper research | `advanced_research_complex` |
| 5. Mine | Commune | As 1 | As 1 |
| 6. Fortress | Commune | As 2 | As 2 |
| 7. Shipyard | Baraza | As 3 | As 3 |
| 8. Laboratory | Baraza | As 4 | As 4 |

- **Factions:** which four are on the map, their places, colors and fighting styles.
- **Main stations,** between the two territories of each faction: `orbital_command_station` (Junta), `giant_interstellar_headquarters` (Yuan), `luxury_space_colony` (Commune), `communications_relay_station` (Baraza).
- **Other stations** are scenery, and could become territories later. The list `S` in the page has their places and pictures.
- **Fog:** the player's territories are clear and their neighbors slightly darker. Everything else stays visible but dark, with stations as shadows and a "?".

## For the Godot version

- Store territories as data, with a list of who borders whom. Shapes and neighbors can then change without touching the rules. [Proposed]
- The three tracks of the ring and the bridges between them are only drawn. They have no rules.
- Distances from the planet's center, if the planet's radius is 1000: artificial ring 1275 to 1745, natural ring 2010 to 2830. The artificial ring is drawn about 3 times wider than it would really be.
- Positions in the page are angles from the top, clockwise. Each territory covers 45°.
