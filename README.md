# Ponyo In Space

A single-player space opera autobattler made in Godot. You arrange a fleet, then two fleets fly at each other, clash and cross. Nobody stops or turns around, so **passing beside an enemy matters as much as facing it.**

Main influences: Mechabellum (placement, counters), Direct Strike (waves and bases), Slay the Spire and FTL (for the roguelite run).

## The modes

**Crossfire is the main game for now.** [Decided] This can change later.

| | Crossfire | Roguelite run | Combat Test |
|---|---|---|---|
| State | **Main focus**, playable and fun | On hold, not built | Playable, used for balancing |
| One game | One match, with a new wave at a fixed interval | A series of separate fights | One fight |
| Your fleet | The whole fleet launches again with each wave | Damage and losses carry over | Up to 4 ships, free |
| Between fights | Buy ships while the battle runs | Repair, recruit or upgrade, then choose the next fight | Retry with the same formation |
| Ships that cross | Damage the enemy base | Escape, and may return later | Leave the field |
| You lose when | Your base reaches 0 HP | You have no ships left | |
| Main fun | Growing an army and countering the enemy | Surviving with what is left | Finding a better formation |
| Main risk | Matches feel passive or one-sided | Wear feels like a punishment | |

All modes share the ships, the combat rules and free placement. The two main modes could merge later: a run where each fight is a short base battle, with an upgrade between them. [Proposed]

## Where to find things

| File | What it holds |
|---|---|
| [STATUS.md](STATUS.md) | One page: the current goal, the playtest table and known problems |
| [LOG.md](LOG.md) | What was raised, tried, decided and rejected, newest first |
| [docs/COMBAT.md](docs/COMBAT.md) | A single battle: ships, weapons, placement, rules, visuals, branches |
| [docs/BALANCE.md](docs/BALANCE.md) | Targets, simulations, latest results, reference fights |
| [docs/CROSSFIRE.md](docs/CROSSFIRE.md) | Waves, bases, scrap, shop, fog of war, opponents |
| [docs/ROGUELITE.md](docs/ROGUELITE.md) | Run structure, escaped enemies, levels and repairs |
| [docs/archive](docs/archive) | Finished work, kept for reference only |
| [CLAUDE.md](CLAUDE.md) | Instructions for the coding agent |

The four area files in `docs` have the same three parts:

- **Built now:** what the game does today. It must match the code.
- **Next:** what to build or test next.
- **Later and ideas:** everything else. An idea moves up when it is built, so it is written only once.

Labels show how firm a point is:

- **[Decided]** agreed by the designer
- **[Decided in principle]** the direction is agreed, the details are not
- **[Proposed]** suggested, not confirmed; ask before building on it
- **[Idea]** raised by the designer, still open
- **[To test]** only playing or simulating can answer it

All numbers can still change after a playtest, even without a label.

## Principles

**For the player**

- **Placement decides most of a fight.** Ships fly straight and fight automatically. Active weapons, if they come, swing the close ones. [Proposed]
- **Fights are punchy.** Fast ships, short reloads, and shots from the first seconds. [Decided]
- **Counters are visible.** They come from physical rules the player can see, not from a table of damage and armor types. [Proposed]
- **No luck in combat.** The same formations always give the same result. Randomness belongs in the map, rewards and enemy fleets. [Proposed]
- **Each ship's behavior fits in one sentence.** [Proposed]
- **No ship is the best answer everywhere.** Its value depends on its allies, its position and its enemies. A counter is a good idea, not an automatic win. [Proposed]
- **Against the computer only.** The player should be favored in most fights; the question is how cleanly they win. [Decided]
- **Computer first, for now.** Landscape, 1920 x 1080, played with a mouse. [Decided] The phone version comes later, for short sessions such as train rides: touch only, playable offline, and a game can be stopped and resumed at any time. [Proposed] So nothing important should depend on hovering or on the keyboard.

**For the code**

- **One set of rules.** The game and the simulations run the same combat code. Never write a second version for testing.
- **Combat never depends on visuals.** Visuals display the result; they never decide it.
- **Ships and weapons are data.** Changing a stat, or adding a ship that uses an existing weapon type, needs no change to combat code.

## Commands

Run them from the project folder, with `godot --headless --path . --script` followed by:

| Script | What it does | Time |
|---|---|---|
| `res://Tests/reference_fights.gd` | Tests the combat rules | |
| `res://Tests/crossfire_tests.gd` | Tests the Crossfire rules | 15 s |
| `res://Simulations/run_simulation.gd` | Every fleet of 4 against every other one | 30 s |
| `res://Simulations/run_simulation.gd -- --fleets` | Likely formations against the eight enemy fleets | |
| `res://Simulations/run_crossfire.gd` | Scripted plans play Crossfire against each other | 2 min |
| `res://Simulations/run_crossfire.gd -- --upgrades` | What each upgrade and Sentry is worth in one wave | 40 s |
| `res://Simulations/run_crossfire.gd -- --fleets` | Balance with 8 ships per side | 35 s |
| `res://Simulations/run_skirmish.gd -- --set=income` | Proposed skirmish rules: also `--set=costs`, `types` or `second`, and `--worth` | 1 to 4 min |
| `res://Simulations/update_docs.gd` | Writes ship stats, prices and results into the docs | 1 s |
| `res://Simulations/update_docs.gd -- --check` | Only says which of these tables are out of date | 1 s |

To watch one battle against each enemy fleet, run `res://Tests/watch_battles.gd` without `--headless`.
