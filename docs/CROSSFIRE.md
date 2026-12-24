# Crossfire

The base battle, and the main game for now. The player builds an army that fights on its own, wave after wave. Inspired by Direct Strike.

The question to answer: **does the player have an interesting choice at almost every wave?**

Ships and combat rules are in [COMBAT.md](COMBAT.md). Simulation results are in [BALANCE.md](BALANCE.md#crossfire-results).

## Built now

Both sides play by exactly the same rules.

### Waves and bases

Combat rules and ship stats are the same as in Combat Test, except for these:

1. Each side has a base, standing just in front of its spawn area. The front lines are further apart than in Combat Test, to make room for the bases. Fights are the same, only a little later.
2. The whole fleet launches at the start, then again with every wave, with full HP and shield.
3. A ship that reaches the enemy base hits it once and leaves the field.
4. Damage to a base is multiplied by the share of HP the ship has left: a ship with half its HP does half the damage. Shields do not count.
5. The match ends when a base reaches 0 HP. If both do in the same step, it is a draw. If the match reaches its longest duration, the base with more HP wins.

<!-- generated: match -->
| Rule | Value |
|---|---|
| Base HP | 400 |
| Time between waves | 20 s |
| Damage to a base by a ship with full HP | 10 |
| Longest match | 8 min |
| Distance between the two front lines | 1400 units (Combat Test: 1000) |
| Distance from a base to the front line behind it | 100 units |
| Distance from the enemy front line at which a ship scouts | 500 units |
<!-- end -->

### Scrap and shop

<!-- generated: prices -->
| Rule | Value |
|---|---|
| Starting scrap | 400 |
| Income, each time a wave launches | 75 |
| Any ship | 100 |
| Base upgrade | 100, for +25 income per wave. No limit |
| Selling a ship that has fought | 70 |
| Selling a ship bought since the last wave | 100, so that a mistake costs nothing |
| Largest fleet | 10 ships |
<!-- end -->

- Everything can be done at any time, also during a pause. It applies from the next wave.
- Moving a ship is free.
- Destroying ships gives no scrap. The winning side already gains base damage and information.

### Fog of war

- The enemy's next wave is hidden, including the first one.
- Every ship is visible once it has launched, so each side always knows the opponent's last wave.
- When one of its ships gets close enough to the enemy's front line, a side sees the enemy's next wave, until it launches. This happens 11 to 14 s after a launch and leaves 6 to 9 s to react.
- The enemy base and its surroundings are hidden, unless one of the player's ships is that close. Its HP is always shown.

### Opponents

Scripted, in `Scenes/Battle/crossfire_ai.gd`. They follow the same rules and the same fog as the player. They shop 8 s after each launch, and again if they scout. Each one is a small set of numbers, so that a program can tune them later.

| Opponent | Style |
|---|---|
| Aggressor | Buys only ships |
| Builder | Upgrades its base four times, starting with 2 ships |
| Adapter | Counters what it saw, and sells ships that no longer work |

### Screen

| | Left | Middle | Right |
|---|---|---|---|
| **Top** | Spawn area | Combat area, with the player's base | Enemy base, hidden by fog |
| **Bottom** | Fleet layout | Shop | Menu: opponent, Start or Pause, Main menu |

- The **fleet layout** is where the next wave is prepared. It moves to the spawn area when the wave launches. Beside it, a second small layout shows what is known of the enemy: its last wave, or its next one after scouting.
- Drag a ship from the shop to the fleet layout to buy it, inside the layout to move it, and back onto the shop to sell it.
- While a ship is held with the mouse, the spawn area shows where it will start, with its range.
- The shop has two tabs: **Ships** and **Base**. More can be added for upgrades and branches.
- Space or the button pauses.
- "Play again" restores the starting purchases. "Surprise me" picks an opponent at random and names it at the end.

### Why it works this way

- The player's army is kept and launched again with every wave. [Decided]
- Ships never stop: they cross, as in the rest of the game. This way, advantages do not pile up as they do in Direct Strike. [Decided]
- Ships that get through damage the enemy base. A base at 0 HP loses. [Decided]
- A ship hits the base once, then is gone. If ships stayed there and kept firing, advantages would pile up again. [Proposed]
- Both sides earn scrap over time and buy ships while the battle runs. The base can be upgraded to earn more. [Decided]
- Ships can be sold for part of their price. [Decided]
- Fleets are bigger than in Combat Test. [Decided in principle]
- The enemy's next wave is hidden. Ships that get through reveal it. [Decided]
- The enemy base is hidden unless a player ship is close. [Decided]
- The fleet is prepared in its own area, separate from the combat area. [Decided]
- The opponent is scripted at first, with the same rules and information as the player. [Decided in principle]
- One match lasts 4 to 5 minutes. [To test]

**Why a wave every 20 s.** The time between waves decides what kind of game it is:

| Time between waves | What happens |
|---|---|
| 20 s | Waves never meet. Each wave is a separate fight, and with the same two fleets it always gives the same result. |
| 10 s | Survivors meet the next wave, already damaged. More than half of the pairs of different fleets then never damage a base. |

### In the code

| File | What it does |
|---|---|
| `Scenes/Battle/crossfire_match.gd` | Waves, bases, prices and scouting, with no graphics |
| `Scenes/Battle/crossfire_ai.gd` | The opponents. They use the same functions as the player and see no more |
| `Scenes/Maps/crossfire.gd` | The screen |
| `Scenes/Battle/battle_view.gd` | Ships and shots on screen, shared with Combat Test |

## Next

In this order:

1. **Playtest** the second version. The table and the questions are in [STATUS.md](../STATUS.md#crossfire-playtest).
2. **Ship upgrades:** one simple upgrade per ship first, bought in the shop, then the [branches](COMBAT.md#branches). Discuss prices and effects before building. [Decided in principle]
3. **Trained opponent,** once the rules stop changing. It must beat the scripted ones. [Decided in principle]

## Later and ideas

**What to watch**

- Tension must come from the two base HP bars and from adapting to the enemy, since there is no front line.
- Some equal fleets destroy each other completely, so neither base is ever hit.
- If the army never changes, there is nothing to do.

**Open questions**

- What is scrap for once a fleet is full? Ship upgrades are the first answer to try.
- Do ships gain levels and branches here, or are branches bought?
- Is the [kamikaze](COMBAT.md#kamikaze) useful here, when ships come back with every wave?
