# Balance

How ship and weapon numbers are tuned, with evidence and not only by feel. The current stats are in [COMBAT.md](COMBAT.md#ships).

Simulation finds broken numbers. It does not tell us whether a fight is fun or readable; only playing does.

## Built now

### Targets

- The triangle holds: each ship type beats the one it counters. [Decided] At least 90% of the time. [Proposed]
- The average win rate of every fleet is between 30 and 70%. [Decided]
- The three fleets of a single ship type have the lowest win rates: they crush a few fleets and lose to the rest. [Decided]
- The best fleets do not all rely on the same ship. [Proposed]
- Between mixed fleets, few battles are almost decided before they start. [Proposed]

### How we measure

Tables between `generated` comments are written by `Simulations/update_docs.gd`, from the code and the latest results. Do not edit them by hand.

Simulations run in Godot without graphics, with the same combat code and ship data as the game. The commands are in the [README](../README.md#commands). Results are CSV files in `Simulations/results`, which are not committed. `Simulations/analysis.ipynb` draws three charts from them: the triangle, the win matrix, and whether placement matters.

Every fleet of 4 ships fights every other one. The side that loses fewer ships wins, and a draw counts as half a win. This definition is only for balancing; what the player calls winning depends on the mode. The formations are ones a player is likely to try, not purely random ones:

- All 15 ship combinations have 100 formations each.
- Bulwarks are in front and the others 100 to 150 units behind. Without Bulwarks, Torpedo ships are in front of Railguns.
- Rows are evenly spaced, with varying width and side position. Fleets of one ship type may keep one or two ships behind.
- The enemy fleets are included as player formations.
- The sample is always the same, so that runs can be compared.

### Results: one ship type against another

400 battles per pair. Each number is the win rate of the fleet on the left.

<!-- generated: triangle -->
Measured on 2026-12-24.

| Your fleet | Against 4 Railguns | Against 4 Torpedo ships | Against 4 Bulwarks |
|---|---|---|---|
| 4 Railguns | 50% | 99% | 2% |
| 4 Torpedo ships | 1% | 50% | 99% |
| 4 Bulwarks | 98% | 1% | 50% |
<!-- end -->

### Results: average win rates

Against the 14 other ship combinations, with 100 battles per pair. Fleets of a single ship type are in bold. The win rate is all wins plus half of the draws.

<!-- generated: fleets -->
Measured on 2026-12-24.

| Rank | Your fleet | Win rate | Wipeout | Clear | Close | Pyrrhic | Draw |
|---|---|---|---|---|---|---|---|
| 1 | 3 Railguns + 1 Bulwark | **59%** | 11% | 19% | 10% | 11% | 17% |
| 2 | 2 Railguns + 2 Bulwarks | **57%** | 7% | 18% | 12% | 8% | 23% |
| 3 | 2 Railguns + 1 Torpedo ship + 1 Bulwark | **55%** | 2% | 13% | 8% | 18% | 27% |
| 4 | 1 Railgun + 2 Torpedo ships + 1 Bulwark | **55%** | 1% | 9% | 8% | 21% | 32% |
| 5 | 3 Torpedo ships + 1 Bulwark | **50%** | 5% | 9% | 5% | 18% | 26% |
| 6 | 1 Railgun + 3 Torpedo ships | **49%** | 4% | 9% | 6% | 18% | 23% |
| 7 | 2 Torpedo ships + 2 Bulwarks | **49%** | 2% | 8% | 7% | 19% | 27% |
| 8 | 1 Railgun + 3 Bulwarks | **49%** | 8% | 13% | 11% | 6% | 22% |
| 9 | **4 Torpedo ships** | **49%** | 6% | 9% | 4% | 20% | 20% |
| 10 | 2 Railguns + 2 Torpedo ships | **48%** | 2% | 12% | 8% | 15% | 23% |
| 11 | 1 Railgun + 1 Torpedo ship + 2 Bulwarks | **48%** | 3% | 10% | 10% | 11% | 28% |
| 12 | **4 Bulwarks** | **47%** | 6% | 14% | 11% | 7% | 18% |
| 13 | 3 Railguns + 1 Torpedo ship | **46%** | 6% | 10% | 6% | 15% | 19% |
| 14 | **4 Railguns** | **46%** | 11% | 13% | 4% | 11% | 13% |
| 15 | 1 Torpedo ship + 3 Bulwarks | **43%** | 5% | 9% | 9% | 9% | 24% |
<!-- end -->

- **Wipeout:** all 4 enemies destroyed, at most 1 ship lost. **Clear:** at least 2 more destroyed than lost. **Close:** 1 more. **Pyrrhic:** a win that cost 2 or 3 ships.
- **Every fleet is in the target range.** The three single-type fleets all win less than half of their battles, but some mixed fleets are weaker.
- **Railguns with Bulwarks are the strongest mix.** The three best fleets all have both.
- **Wipeouts are rare.** Most often, some ships cross the field alive.

### Results: does placement matter between mixed fleets?

<!-- generated: placement -->
Measured on 2026-12-24.

| How often the favorite wins | Matchups, out of 66 |
|---|---|
| 50 to 65% (open) | 24 (36%) |
| 65 to 80% (advantage) | 24 (36%) |
| 80 to 90% (hard) | 11 (17%) |
| 90 to 100% (almost decided) | 7 (11%) |
<!-- end -->

Most of the almost decided matchups are Railguns with Bulwarks against a mixed fleet that has no Bulwark.

### Crossfire results

The opponents and five simple plans play each other. Each number is the win rate against the 7 other plans.

<!-- generated: crossfire plans -->
Measured on 2026-12-24. 6 matches per pair of plans.

| Plan | Win rate |
|---|---|
| Even mix of the three ships, never adapts | 88% |
| Adapter | 71% |
| Builder | 69% |
| Aggressor | 67% |
| Income first (8 upgrades before any other ship) | 60% |
| Only Torpedo ships | 17% |
| Only Bulwarks | 14% |
| Only Railguns | 14% |

- **Typical match:** 4 min 38. 17% reach the time limit.
- **The side ahead after 5 waves** wins 61% of the time.
<!-- end -->

- **A single ship type does not work,** and both investing early and buying only ships are playable.
- **The even mix is too good against these opponents,** but a fleet built against it usually wins.
- **Both fleets are full before the end.** After that, scrap only pays for replacements. Ship upgrades should fix this.

**With 8 ships per side,** the balance holds:

<!-- generated: crossfire fleets -->
Measured on 2026-12-24. The 15 fleets win 40% to 59% of their battles. Railguns beat Torpedo ships 100% of the time, Torpedo ships beat Bulwarks 100% of the time, Bulwarks beat Railguns 100% of the time.
<!-- end -->

### Reference fights

These fights are automated tests in `Tests/reference_fights.gd`. Each is tested at battle pace 0.75, 1 and 1.25, along with the example solutions of the [enemy fleets](COMBAT.md#enemy-fleets).

Ships are written as column and row of a **former grid**: `B31` is a Bulwark in column 3, row 1. The 5 columns are centered at 75, 225, 375, 525 and 675 units from the left, and rows are 110 units apart. Row 1 is on the front line.

HP is listed in the order of the ships, and rounded; 0 means destroyed.

<!-- generated: reference fights -->
| Player | Enemy | HP left: player / enemy |
|---|---|---|
| R31 | T31 | 80 / 0 |
| T31 | B31 | 45 / 0 |
| T31 | B41 | 45 / 0 |
| B31 | R41 | 100 / 0 |
| B31 | R31 | 63 / 50 |
| B31 | B41 | 70 / 70 |
| B31 | B31 | 135 / 135 |
| R31 | R31 | 0 / 0 |
| B31 T32 | R21 R41 | 95, 0 / 0, 0 |
| T21 T31 | R21 R41 | 0, 0 / 80, 80 |
| T21 T31 | R31 | 45, 0 / 0 |
<!-- end -->

Four more tests check that the shot that breaks a shield does not touch HP, that a Torpedo ship destroys a Bulwark before its volley, that one volley hits both sides, and that it only misses a Railgun exactly straight ahead.

### What a win matrix can and cannot say

The fleet matrix in `Simulations/analysis.ipynb` is a good way to find broken numbers. Players of Mechabellum made a similar one, unit against unit, and the discussion around it shows how such a table can mislead. The same limits apply here.

| Limit | What it means for us |
|---|---|
| **It looks at one matchup at a time.** A unit that beats many others alone is not always the best in a real army. | Our matrix compares whole fleets, so it already includes some teamwork. A real run or match still asks for more: one fleet must face several different enemies. |
| **Beating a counter is not the same as being strong.** | A single-type fleet crushes the fleet it counters, but wins less than half of its battles on average. Read whole rows, not single cells. |
| **It ignores speed.** Winning slowly can be much worse than winning fast. | Ships cross once, so time matters even more. Also report how long the winner needs. |
| **It mixes killing and holding.** Some ships are useful because they absorb shots, not because they destroy enemies. | Report damage dealt and damage taken for each ship type, separately. |
| **It needs equal costs.** Their table matches armies of similar cost. | Every ship counts as one for now. Once ships have prices, compare fleets of equal price, not equal size. |
| **Placement can reverse a result.** | Each of our cells is an average over 100 formations. A cell near 50% can mean an even fight, or one decided by placement. |
| **The average treats every enemy as equally common.** | In the game, some fleets will appear more often. Once that is known, give them more weight. |

A good or bad cell is a reason to look closer, not a reason to change a stat.

## Next

All on hold while Crossfire is the focus. In a base battle or a run, ships and HP lost matter more than a simple win rate.

### How hard is each enemy fleet?

1. **Measure it.** Run the simulation with `-- --fleets` and show the results in the notebook. For each fleet: the share of formations that win, the share that win losing at most one ship, and which ships win most often.
2. **Play all eight fleets.** Up to five tries each. Fill in the table below.
3. **Tune the enemy formations,** not the ships. Compare steps 1 and 2, change one fleet at a time, then measure again.
4. **Check for fragile wins.** Take formations that win, move one ship by one step (25 units) in each direction, and see how often the win is lost. If it happens often, results will feel random to the player.

Do not change the stats of the three ships during these steps, unless a playtest shows a clear problem.

Targets, proposed and not confirmed:

- 15 to 25% of likely formations beat a normal fleet. Easier fleets can come first, harder ones later.
- Every fleet can also be beaten while losing at most one ship, because losses will carry over between fights.
- Every fleet can be beaten by at least three different ship combinations.

| Enemy fleet | Formations that win | Win losing at most 1 ship | Tries before my first win | Ships lost in my best win | Did I know why I lost? | Did I want to retry? |
|---|---|---|---|---|---|---|
| 4 Railguns | | | | | | |
| 4 Torpedo ships | | | | | | |
| 4 Bulwarks | | | | | | |
| 2 Bulwarks + 2 Railguns | | | | | | |
| 2 Bulwarks + 2 Torpedo ships | | | | | | |
| 1 Bulwark + 3 Railguns | | | | | | |
| 2 Torpedo ships + 2 Railguns | | | | | | |
| 2 Bulwarks + 1 Railgun + 1 Torpedo ship | | | | | | |

**How to read it**

| What you see | What to do |
|---|---|
| Few formations win, and it felt unfair | Make the formation easier |
| Few formations win, but you found one and enjoyed it | Keep it, as a harder fight for later in a run |
| Many formations win, and you won at the first try | Make the formation harder, or use it early in a run |
| You lost without knowing why | Improve what the screen shows before changing numbers |
| You win, but always lose 2 or 3 ships | Look for the ship that causes it, then try the formation wider or further back |

**Also watch for**

- Does moving one ship change the result in a way you expected?
- Do you always use the same ships? The simulation says Railguns with Bulwarks are the safest choice.
- Are torpedoes, volleys and damage numbers readable when all eight ships fire?
- Does the end of a battle still drag?

### Large battles

With 8 ships per side, the [balance holds](#crossfire-results). Still to check, with up to about 10 ships per side:

- whether battles stay readable, and whether placing 10 ships is fun or a chore
- whether single battles need new, larger enemy fleets

## Later and ideas

### When there are more ship types

The full fleet matrix grows too fast. With fleets of 4 ships:

| Ship types | Different fleets | Matchups |
|---|---|---|
| 3 (now) | 15 | 105 |
| 6 | 126 | 7,875 |
| 12 (three ships and their nine branches) | 1,365 | 930,930 |

Larger fleets make it worse: with 10 ships and only 3 types, there are already 66 fleets. So, from the first subclass on:

1. **Keep the full fleet matrix for the three base ships only.**
2. **Add a ship matrix:** each type against each other type, at equal cost. With 12 types, that is 66 matchups. Use it to check counters, not overall strength. Grade each result by HP left, as well as win or loss.
3. **Use a fixed set of about 20 reference fleets** for overall strength. Swap one ship for the new type and see what changes.

These three points are proposals.

### Comparing branches

For each [branch](COMBAT.md#branches), all at the same level:

1. **Same fleet, one ship changed.** Replace one ship with each of its three branches and compare win rates. All three should beat the base ship.
2. **A reason to exist.** Each branch should be the best choice in some fleets. Veteran should not be the best choice in most of them.
3. **The triangle still holds.** Each branch still beats the type its class counters, and still loses to the type that counters it.
4. **Placement changes.** The best positions for a subclass should differ from those of the base ship.

| Branch | Should do well | Should struggle |
|---|---|---|
| Reaver | Between two enemy ships | Against Torpedo ships, or with nobody beside it |
| Guardian | With allies close to it | Alone, or when explosions hit its tight group |
| Lancer | Against a few valuable ships | Against drones and many small ships |
| Flak | Against tight groups and drones | Against a few spread-out ships |
| Siege | Against Bulwarks close together | Against shields and spread-out ships |
| Carrier | In front of ships that need time to fire | Against Flak |
