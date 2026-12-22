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
- Each ship's behavior fits in one sentence. [Proposed]
- No randomness inside combat (no misses, no crits). Randomness belongs in the map, rewards and enemy fleets. [Proposed]
- The enemy formation is visible before placement. [Proposed]
- Counters come from visible physical rules, not a damage type vs armor type table. [Proposed]

## Combat

- The player's fleet flies up the screen, the enemy's flies down. Combat is automatic. [Decided]
- All ships fly straight at constant speed. Circling and chasing were considered and dropped for now. [Decided]
- Ships never collide. When they overlap, one passes above the other. This is visual only. [Decided]
- Combat ends when every ship is destroyed or has left the field. [Proposed]
- Front, side and rear armor can differ. With straight flight, forward guns never hit a rear, so rear armor only matters once backward guns, turrets or mines exist. [Proposed]

A battle has three phases: **approach**, **crossing**, **aftermath**.

## Ship families

Core triangle: snipers beat crossers, crossers beat tanks, tanks beat snipers. [Decided]

| Family | Ship | Idea |
|---|---|---|
| Snipers (approach) | Railgun | Slow, heavy shot; pierces shields |
| | Missile ship | Salvo flies over the front line |
| | Flak cannon | Long-range area damage; clears drones |
| Tanks (protection) | Bulwark | Heavy frontal armor |
| | Carrier | Launches drones that absorb shots and intercept missiles |
| | Aegis | Shield over itself and its neighbors |
| Crossers (crossing) | Broadsider | One heavy side volley per enemy passed |
| | Pulsar | Shockwave around itself; answers swarms up close |
| | Stasis | Slows enemies so other ships deal more damage |
| Closers (aftermath) | Stinger | Fires backwards at ships about to escape |
| | Minelayer | Leaves mines behind it |
| | Raider | Earns extra scrap by reaching the far edge |

- The first three families and their roles are [Decided]. Individual details are [Proposed].
- Closers are a later addition. They sit outside the triangle and trade fighting strength for more resources and fewer escapees. [Decided in principle]
- Ramming ships and stealing enemy ships were rejected. [Decided]

## Active weapons

The player picks a weapon, then a ship, then aims (for example a laser in a straight line) and clicks to fire. [Decided in principle]

Proposed details: time slows while aiming, each weapon belongs to a ship and is lost with it, and weapons share one energy pool.

## Run structure

- Branching map in the style of Slay the Spire. A version already exists in the Godot project. [Proposed to keep]
- After each fight, pick one of three rewards or take scrap instead. [Proposed]
- Nodes: fight, elite, shipyard (repair or upgrade), shop, event. [Proposed]
- Fights of increasing difficulty come first; unique bosses can come later. [Decided]
- Final fight: the Admiral, a handmade fleet reinforced by ships that escaped earlier. [Proposed]

### Escaped enemies

- Surviving enemies reinforce a later fight. [Decided]
- They keep their damage, appear on the map, pay a bounty when destroyed, and are capped in number to avoid a death spiral. [Proposed]

## Persistence

- Ships gain XP and level up, raising HP and damage. [Decided]
- A destroyed ship can be rebuilt for less than a new one, but returns to level 1. [Decided]
- Passive or active upgrades are bought for individual ships as they level. [Decided]
- Hull damage carries over between fights. [Proposed]
- XP is shared equally by every ship that fought and survived, plus a small role bonus. Maximum level 3. Rebuilt ships keep purchased upgrades. [Proposed]
- Scrap is the single currency for repairs, ships and upgrades. [Proposed]

## Open questions

- Fleet size in a full run
- How losing a battle works: end of the run, or damage to a flagship?
- How many active weapons per fight, and how strong?
- What unlocks between runs?
- Is the aftermath phase fun enough for its own family?
