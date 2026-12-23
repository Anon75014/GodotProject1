# Game design

Long-term vision. **This is not the build list.** For what to build now, see `PROTOTYPE.md`.

Status labels:
- **[Decided]** agreed by the designer
- **[Proposed]** suggested, not confirmed; ask before building on it

## Pitch

A single-player space opera roguelite autobattler made in Godot. You arrange a small fleet before each battle, then the two fleets fly at each other, clash and cross. Damage, experience and escaped enemies carry through the run.

Main influences: Mechabellum (placement, counters), Slay the Spire (run structure), FTL (lasting damage).

What makes it different: **fleets cross**, so passing beside an enemy matters as much as facing it, and **enemies that escape come back**.

## Principles

- Mobile is the target platform, for short sessions such as train rides. [Decided]
- Portrait, touch only, playable offline, and a run can be stopped and resumed at any time. [Proposed]
- PvE only. The player should be favored in most fights; the question is how cleanly they win. [Decided]
- Placement decides most of a fight. Active weapons swing the close ones. [Proposed]
- Fights should feel punchy: fast ships, short reloads, and shots from the first seconds. [Decided]
- Large battles need room, so the fleets keep a wide starting gap. [Decided]
- Each ship's behavior fits in one sentence. [Proposed]
- No randomness inside combat (no misses, no crits). Randomness belongs in the map, rewards and enemy fleets. [Proposed]
- The enemy formation is visible before placement. [Proposed]
- Counters come from visible physical rules, not a damage type vs armor type table. [Proposed]

## Combat

- The player's fleet flies up the screen, the enemy's flies down. Combat is automatic. [Decided]
- All ships fly straight at constant speed. Circling and chasing were considered and dropped for now. [Decided]
- Each ship type fires first at the type it counters, when one is in range. [Decided] This keeps a Bulwark in front from absorbing every Railgun shot.
- A shield absorbs damage before HP, and the hit that breaks it does nothing more. [Decided] Railguns break shields but are weak against armor. Torpedoes ignore armor but are weak against shields. [Decided]
- Ships never collide. When they overlap, one passes above the other. This is visual only. [Decided]
- Combat ends when every ship is destroyed or has left the field. [Proposed]
- Each weapon covers its own shape, so where a ship can fire depends on the ship. [Decided] Shapes: cone, circle in front, line, side arcs.
- Only the Railgun can fire behind it, with a weak gun. Frontal armor does not help once two ships are level or have passed each other. [Proposed]
- Front, side and rear armor can differ. [Proposed]
- Torpedoes have a medium range and explode. [Decided] The explosion also damages nearby enemies, which punishes tight groups. [Proposed]
- Damage appears as small numbers above the ship that was hit. [To test]
- HP is an arc behind the ship, shown once it is damaged. [To test]

A battle has three phases: **approach**, **crossing**, **aftermath**.

## Placement

- No grid: ships are dragged freely onto the player's side, in the style of Mechabellum. [Decided]
- While a ship is being placed, its attack range appears at low opacity. [Decided]
- Ships keep a minimum distance from each other, positions snap to small invisible steps, and enemies the ship will sweep past are highlighted. [Proposed]
- About 10 ships per side at most. [To test in large battles]

## Ship families

Core triangle: snipers beat breakers, breakers beat armored ships, armored ships beat snipers. [Decided]

The former tank and crosser roles are combined in the Bulwark: heavy front armor, a weak long-range front gun, and a volley on each side that hits what it passes. A ship exactly straight ahead only faces the front gun. [Decided]

| Family | Ship | Idea |
|---|---|---|
| Snipers (approach) | Railgun | Slow, heavy shot; breaks shields, weak against armor |
| | Missile ship | Salvo flies over the front line |
| | Flak cannon | Long-range area damage; clears drones |
| Breakers (medium range) | Torpedo ship | Fragile hull behind a shield; torpedoes explode and ignore armor, but are weak against shields |
| Armored (crossing) | Bulwark | Heavy front armor; weak long-range gun; volley at each enemy it passes on either side |
| Support (protection) | Carrier | Launches drones that absorb shots and intercept missiles |
| | Aegis | Shield over itself and its neighbors |
| Special crossers | Pulsar | Shockwave around itself; answers swarms up close |
| | Stasis | Slows enemies so other ships deal more damage |
| Closers (aftermath) | Stinger | Fires backwards at ships about to escape |
| | Minelayer | Leaves mines behind it |
| | Raider | Earns extra scrap by reaching the far edge |

- Snipers, breakers and armored ships are [Decided]. How the support and special ships fit around the triangle is [Proposed].
- Closers are a later addition. They sit outside the triangle and trade fighting strength for more resources and fewer escapees. [Decided in principle]
- Ramming ships and stealing enemy ships were rejected. [Decided] A kamikaze upgrade is being considered instead (see Fleet styles).
- The Pulsar now overlaps with the Bulwark, which also hits everything close to it. It needs a new idea.
- The Stinger must stay clearly better at rear fire than the Railgun's small rear gun.

## Active weapons

The player picks a weapon, then a ship, then aims (for example a laser in a straight line) and clicks to fire. [Decided in principle]

Proposed details: time slows while aiming, each weapon belongs to a ship and is lost with it, and weapons share one energy pool.

## Run structure

- A run ends only when every ship is lost, including the reserve. Losing one battle does not end it. There is no flagship. [Decided]
- Even a single damaged ship can still win a run if it is managed well. [Decided]
- Branching map in the style of Slay the Spire. A version already exists in the Godot project. [Proposed to keep]
- After each fight, pick one of three rewards or take scrap instead. [Proposed]
- Nodes: fight, elite, shipyard (repair or upgrade), shop, event. [Proposed]
- Fights of increasing difficulty come first; unique bosses can come later. [Decided]
- Final fight: the Admiral, a handmade fleet reinforced by ships that escaped earlier. [Proposed]

### Between and before battles

- Recruitment is its own screen between battles. [Decided]
- Before a battle, the inventory lists every ship the player owns, and they drag in the ones they want to use. The rest stay in reserve. [Decided]
- Choosing who fights is a strategy, for example to give certain ships XP. [Decided]
- Reserve ships earn no XP and do not heal for free. [Proposed]

### Fleet styles

- A player can build a small fleet of strong ships or a large fleet of weaker ones. Both must be able to win. [Decided]
- Upgrade offers lean towards the player's fleet size: a small fleet sees more upgrades suited to a few high-quality ships. [Decided in principle]
- Kamikaze upgrade: a ship explodes when destroyed, which suits large, cheap fleets. [Idea]

### Escaped enemies

- Surviving enemies reinforce a later fight. [Decided]
- Sacrificing one ship to avoid a fight is allowed. Its price is facing almost the whole enemy fleet again later. [Decided]
- They keep their damage, appear on the map and pay a bounty when destroyed. [Proposed]
- Only a limited number join each fight; the others wait for later ones. This avoids a death spiral without erasing enemies for free. [Proposed]

## Persistence

- Ships gain XP and level up, raising HP and damage. [Decided]
- A destroyed ship can be rebuilt for less than a new one, but returns to level 1. [Decided]
- Passive or active upgrades are bought for individual ships as they level. [Decided]
- Hull damage carries over between fights. [Proposed]
- XP is shared equally by every ship that fought and survived, plus a small role bonus. Rebuilt ships keep purchased upgrades. [Proposed]
- Maximum level 3. [Proposed, but probably too low for a small elite fleet]
- Scrap is the single currency for repairs, ships and upgrades. [Proposed]

## Open questions

- How many ships fight at once (about 10?), and how many can wait in reserve?
- How does a lone ship survive the ship type that counters it?
- How many active weapons per fight, and how strong?
- What unlocks between runs?
- Is the aftermath phase fun enough for its own family?
