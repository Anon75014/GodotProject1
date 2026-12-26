# Ponyo In Space

A single-player space opera autobattler made in Godot. You arrange a fleet, then two fleets fly at each other, clash and cross. Nobody stops or turns around, so **passing beside an enemy matters as much as facing it.**

Main influences: Mechabellum (placement, counters), Direct Strike (waves and bases), Total War and Slay the Spire (for the campaign).

## The modes

The game has three levels. [Decided] Skirmishes are the focus for now.

1. **Battle:** two fleets cross once. In a skirmish, each wave is a battle.
2. **Skirmish:** a match between two bases, wave after wave.
3. **Campaign:** a series of skirmishes on a map, with upgrades between them.

| | Skirmish test | Campaign test | Battle test |
|---|---|---|---|
| State | **Main focus**, playable and fun | First version playable: conquer the ring, against an Easy opponent | Playable, used for balancing |
| One game | One match, wave after wave | Conquering a ring of territories, one skirmish at a time | One battle |
| Your fleet | The whole fleet launches again with each wave | As in a skirmish. Later, it grows over the campaign | Up to 4 ships, free |
| Between fights | Buy and move ships, load active weapons | Choose the next fight. Later, spend scrap on research | Retry with the same formation |
| Ships that cross | Damage the enemy base | As in a skirmish | Leave the field |
| You lose when | Your base reaches 0 HP | You have no territories left | |
| Main fun | Placing ships and countering the enemy | Choosing the next fight, between greedy and aggressive | Finding a better formation |
| Main risk | Matches feel passive or one-sided | Rewards that push to farm or hoard scrap | |

All modes share the ships, the combat rules and free placement.

## Where to find things

| File | What it holds |
|---|---|
| [STATUS.md](STATUS.md) | One page: the current goal, the playtest table and known problems |
| [LOG.md](LOG.md) | What was raised, tried, decided and rejected, newest first |
| [docs/BATTLE.md](docs/BATTLE.md) | A single battle: ships, weapons, placement, rules, visuals, branches |
| [docs/BALANCE.md](docs/BALANCE.md) | Targets, simulations, latest results, reference fights |
| [docs/SKIRMISH.md](docs/SKIRMISH.md) | Skirmishes: waves, bases, scrap, shop, fog of war, opponents |
| [docs/CAMPAIGN.md](docs/CAMPAIGN.md) | The campaign: the ring map, lore, factions, passive upgrades, and older ideas to review |
| [docs/campaign-map](docs/campaign-map/README.md) | The visual reference of the ring map, to open in a browser |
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

- **Placement decides most of a fight.** Ships fly straight and fight automatically. Active weapons swing the close ones. [Proposed]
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
| `res://Tests/skirmish_tests.gd` | Tests the skirmish rules. With `-- --part=1/10`, one share out of 10: run them all at once to finish in 30 s | 2 min |
| `res://Tests/campaign_tests.gd` | Tests the campaign map | 1 s |
| `res://Simulations/run_simulation.gd` | Every fleet of 4 against every other one | 30 s |
| `res://Simulations/run_simulation.gd -- --fleets` | Likely formations against the eight enemy fleets | |
| `res://Simulations/run_skirmishes.gd` | Scripted plans play skirmishes against each other, and a simulated player faces each opponent | 4 min |
| `res://Simulations/run_skirmishes.gd -- --upgrades` | What each active weapon, passive upgrade and Sentry is worth in one wave | 40 s |
| `res://Simulations/run_skirmishes.gd -- --fleets` | Balance with 8 ships per side | 35 s |
| `res://Simulations/update_docs.gd` | Writes ship stats, prices and results into the docs | 1 s |
| `res://Simulations/update_docs.gd -- --check` | Only says which of these tables are out of date | 1 s |

To watch one battle against each enemy fleet, run `res://Tests/watch_battles.gd` without `--headless`.
