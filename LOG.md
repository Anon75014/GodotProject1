# Log

What was raised, tried, decided and rejected, newest first. Short summaries only.

It starts on 24 December 2026, with Crossfire. Before that, all the work was on a single battle: see the [archive](docs/archive/2026-12-22-single-battle.md).

**Types:** *Playtest* is something noticed while playing. *Request* and *Question* come from the designer. *Decision* is settled. *Rejected* keeps the reason, so that we do not repeat the debate. *Test* is a simulation result.

## 24 December 2026

### Keeping the documents true

| Area | Type | What was raised | Outcome |
|---|---|---|---|
| Documents | Request | The files may slowly stop matching the game. | Each number is written once. Ship stats, prices and results are written into the docs by a script, which can also check them. |
| Documents | Request | The agent's instructions belong in a file it loads by itself. | Moved from the README to `CLAUDE.md`. |
| Documents | Request | The combat file carries too much history, and the status should stay on one page. | History moved to `docs/archive`. The status keeps the goal, the playtest table and known problems. |

### Documents by area, and a leftover ship

| Area | Type | What was raised | Outcome |
|---|---|---|---|
| Crossfire | Playtest | The second version is already fun, and the direction looks promising. | Crossfire becomes the main game for now. |
| Crossfire | Playtest | A ship dropped in the fleet layout stays visible in the spawn area forever. | Fixed. It now shows only while the mouse button is held. |
| Documents | Request | Reorganize the documents by game mode, with single battles and balancing apart, and keep a log. | One file per area in `docs`, a short status, and this log. |
| Documents | Decision | How much the agent may change alone. | "Built now", the status and the log are updated freely. "Next" and [Decided] points need approval. |
| Documents | Rejected | Separate design, prototype and status files for each area. | Nine files would soon contradict each other. |

### A computer screen for the whole game

| Area | Type | What was raised | Outcome |
|---|---|---|---|
| All | Playtest | The menu is still at phone size, so Crossfire looks tiny. | The whole game is now designed for 1920 x 1080, in landscape. The phone version comes later. |
| Crossfire | Request | An inventory area separate from the combat area, with a drawing of the layout. | Built as drawn: spawn and combat areas above; fleet layout, shop and menu below. |
| Crossfire | Decision | The enemy base is invisible unless a player ship is close. | Fog covers it until a ship is within 500 units of the enemy's front line. |
| Crossfire | Decision | The bases did not fit in the combat area. | Fleets start 1400 units apart instead of 1000. Fights play out the same, 2.5 s later. |
| Crossfire | Test | Do win rates change on the longer field? | No. The typical match lasts 4 min 38, and 17% reach the time limit. |

### Crossfire, second version

| Area | Type | What was raised | Outcome |
|---|---|---|---|
| Crossfire | Playtest | The first version is fun, but the enemy fleet is easy to anticipate. | Fog of war: the next enemy wave is hidden until a ship gets close enough to scout it. |
| Crossfire | Request | Resources, a shop, bigger fleets and a way to resell ships. | Scrap, base upgrades and fleets of up to 10 ships. They replace the one swap per wave. |
| Crossfire | Question | The mode needs an enemy AI. Should we train one? | Scripted opponents first, with the same rules and information as the player. A trained one comes later, once the rules stop changing. |
| Crossfire | Request | Upgrades for ships in the shop. | Agreed in principle. It is the next step after the playtest. |
| Crossfire | Request | Use the full computer screen. | Built for Crossfire only at first, then for the whole game. |
| Crossfire | Rejected | An income of 100 per wave. | Fleets were full after about 6 waves, and base upgrades were useless. It is 75. |
| Crossfire | Rejected | Bases with 300 HP. | Matches ended in about 3 minutes. They have 400. |
| Crossfire | Test | Does the balance hold with bigger fleets? | Yes. With 8 ships per side, the 15 fleets win 40 to 59%, and each ship beats the one it counters every time. |
| Crossfire | Test | Which plans win? | Single-type fleets win 14 to 17%. An even mix that never adapts wins 88%, which is too much, but 3 Railguns + 5 Torpedo ships + 2 Bulwarks beat it in 7 of 8 formations. |

### Crossfire, first version

| Area | Type | What was raised | Outcome |
|---|---|---|---|
| All | Question | "Winning" so far was only a measure for balancing. For the player, the real loss is losing every ship, including the reserve. | Two directions to explore: a roguelite run and a base battle. |
| All | Decision | Which direction first, and under which names? | The base battle, called Crossfire for now. The old map test becomes the Roguelite Test, with five fights, later. |
| Crossfire | Decision | First rules. | A wave every 20 s, bases with 150 HP, 4 ships. The player changes one ship per wave, the enemy one every two waves. |
| Crossfire | Decision | Should ships stop at the enemy base and keep firing? | No, they keep crossing and hit it once, so that advantages do not pile up. |
| Crossfire | Rejected | A wave every 10 s. | Damaged survivors meet a fresh wave, and more than half of the fleet pairs never damage a base. |
| Crossfire | Rejected | A wave every 15 s, as a compromise. | Survivors would be inside the enemy zone just as new ships appear there. |
| Crossfire | Test | Do changes between waves matter? | Yes. A simple player who changes one ship per wave wins 75% of matches, against 28% without changes. |
| Balance | Decision | Can the fleet matrix grow with every new ship type? | No, it would become too big. It stays for the three base ships. What replaces it is a [proposal](docs/BALANCE.md#when-there-are-more-ship-types). |
