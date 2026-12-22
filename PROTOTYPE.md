# Prototype 1: three ships

This is the only thing to build now. `DESIGN.md` is background.

## Goal

Find out whether arranging ships that fly straight is fun, using a sniper / tank / crosser triangle.

**It succeeds if** the player loses, understands why, and wants to move one ship and try again.

## Instructions for the coding agent

- Look at the existing Godot project first. Ships already move, fire, take damage and die. Reuse what fits, and check the Godot version before writing code.
- Build only what is listed here. If a rule is missing or unclear, ask.
- Keep combat logic separate from visuals. Visuals display the result and never decide it.
- Keep all ship stats in one easily edited place.
- Work in the order given under "Build order" and stop after each step so it can be tested.

## Platform: phone first

The target is a phone, for short sessions such as train rides. Development and testing can happen on PC.

- Portrait layout. The whole battlefield fits on screen without scrolling.
- Everything works with tap and drag only. No required hover, right-click or keyboard.
- Ships, grid cells and buttons are large enough for a finger.
- No internet connection needed.

## Out of scope

Map, XP, scrap, shops, repairs, upgrades, active weapons, escaped enemies returning, rear armor, drones, shields, missiles, any other ship, final art, sound.

## Ships

| | Railgun | Bulwark | Broadsider |
|---|---|---|---|
| Shape | Triangle | Square | Long rectangle |
| HP | 70 | 260 | 110 |
| Speed (px/s) | 35 | 40 | 50 |
| Weapon | Forward gun | Forward gun | Side volley |
| Damage | 45 | 12 | 130 |
| Reload | 3 s | 1 s | Once per enemy passed |
| Range (px) | 650 | 220 | Neighboring columns |
| Damage taken from forward guns | 100% | 35% | 100% |

These are starting values, meant to be tuned.

## Field

- 5 columns (1 to 5, left to right) and 2 rows per side. Row 1 is the front.
- The front rows start 1000 px apart. Row 2 starts 110 px behind row 1.
- Column width is only visual. Combat uses column numbers.
- The player moves up, the enemy moves down.
- A ship leaves the field when it reaches the opposing side's row 1 starting line.

## Combat rules

1. Ships move straight at constant speed and never collide or block movement.
2. **Forward guns** target the nearest enemy ahead, in the same column or one column either side, within range. "Nearest" and range use vertical distance only. On a tie, pick the leftmost column.
3. Forward guns hit instantly. The first shot fires as soon as a target is in range.
4. **Side volleys** trigger when an enemy in a neighboring column (exactly one column away) is within 20 px vertically. Each Broadsider hits each enemy at most once. There is no reload, so it can hit several enemies at the same moment.
5. Side volleys ignore the Bulwark's frontal armor. They never hit an enemy in the same column.
6. A ship at 0 HP or less is destroyed.
7. Combat ends when every ship is destroyed or has left the field.

### Determinism

- Use a fixed time step of 1/60 s.
- In each step: move every ship, then choose all targets and shots, then apply all damage together. Identical ships that fire at the same moment must be able to destroy each other.
- No randomness. The same formations always give the same result.

## Player flow

1. The enemy formation is visible.
2. The player places 4 ships of any type on the grid, freely.
3. Start runs the battle.
4. A result screen shows enemies destroyed, enemies escaped and HP left.
5. **Retry** restores the same formation instantly, ready to edit.

Show an HP bar on each ship and a simple line for each shot. Side volleys should look clearly different.

## Reference fights

Notation: `R` Railgun, `B` Bulwark, `S` Broadsider, then column, then row. `B31` is a Bulwark in column 3, row 1. Results are HP left, rounded; 0 means destroyed. They come from a small simulation of the rules above. Allow small differences, but the outcome should match.

| Player | Enemy | Player HP left | Enemy HP left |
|---|---|---|---|
| R31 | S41 | 70 | 0 |
| S31 | B41 | 74 | 130 |
| S31 | B31 | 74 | 260 |
| B31 | R31 | 213 | 34 |
| S21 S41 | B31 | 74, 110 | 0 |
| S21 S31 | R21 R41 | 0, 0 | 70, 70 |
| B31 S32 | R21 R41 | 166, 110 | 0, 0 |
| S31 | S41 | 0 | 0 |

## Enemy fleets

The last column is the share of all possible 4-ship formations that destroy every enemy.

| Fleet | Formation | Example solution | Full clears |
|---|---|---|---|
| Snipers | R11 R31 R51 | B11 R21 B41 R51 | about 11% |
| Tanks | B21 B41 | B31 S12 S32 S52 | about 2% |
| Mixed | B31 S32 R41 | S41 R51 S22 R52 | about 1% |

Letting an enemy escape is a partial success, not a defeat.

## Build order

1. The three ships and their stats
2. Combat rules, checked against the reference fights
3. Placement, Start, result and Retry
4. The three enemy fleets
5. Tuning by playing

## Questions to answer by playing

- Can you tell why you lost?
- Do you find clearly different solutions to the same fleet?
- Is any ship always, or never, worth taking?
- Is the crossing the most exciting moment?
- Is a battle of about 25 to 30 seconds too slow?
