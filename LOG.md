# Log

What was raised, tried, decided and rejected, newest first. Short summaries only.

It starts on 24 December 2026, with Crossfire. Before that, all the work was on a single battle: see the [archive](docs/archive/2026-12-22-single-battle.md).

**Types:** *Playtest* is something noticed while playing. *Request* and *Question* come from the designer. *Decision* is settled. *Rejected* keeps the reason, so that we do not repeat the debate. *Test* is a simulation result.

## 25 December 2026

### Shorter skirmishes, on paper

| Area | Type | What was raised | Outcome |
|---|---|---|---|
| Crossfire | Request | Simulate an income that rises each wave, a growing fleet limit (2, 3, 4, 6, 8, 10), a base around 250 HP and several prices of active weapons, for the player only. | Simulated with a new script. The game itself has not changed. |
| Crossfire | Test | Income. | 100 scrap +20 per wave pays for the ships and nothing else until wave 7. 160 +10 leaves room for about two weapons before the fleet is full. Matches last 9 or 10 waves, 4 or 5 of them with 10 ships. |
| Crossfire | Test | Price of active weapons. | With a full fleet, the player buys two per wave at almost any price up to 125. Proposed: Piercing beam 75, Big torpedo 100, Shield wave 50, and double for the second one in a wave. See [the results](docs/BALANCE.md#shorter-skirmishes-income-and-active-weapons). |

## 24 December 2026

### Different bases

| Area | Type | What was raised | Outcome |
|---|---|---|---|
| Crossfire | Request | Many station pictures were added. Some should be picked at random for each side's base. | Four pictures for each side, a new pair for each match. The others are kept for turrets or later uses. |
| Project | Decision | The licence of the station pictures forbids sharing the files. | They stay out of Git. `Base_1.png`, the free sample, stays in and replaces them when they are missing. |

### Night instead of fog

| Area | Type | What was raised | Outcome |
|---|---|---|---|
| Crossfire | Playtest | The fog hides the background, which feels wrong. In Warcraft the map stays visible but dark, and only enemy units are hidden. | Done the same way. The enemy base is part of the map, so it stays visible in the dark. |
| Crossfire | Request | Use the random backgrounds of the battle test. | A new one for each match. Both modes share the same list. |

### More fog

| Area | Type | What was raised | Outcome |
|---|---|---|---|
| Crossfire | Playtest | The game feels good for an early version, and active upgrades are really cool. | No change. |
| Crossfire | Request | The fog only covers the enemy base. It should cover at least half of the map at first. | It now begins just before the middle. Ships see as far as Sentries, so that they do not fight targets in the fog. |

### A softer fog

| Area | Type | What was raised | Outcome |
|---|---|---|---|
| Crossfire | Playtest | The rhythm is great: choosing when a wave starts feels much better. | The button stays. |
| Crossfire | Request | The fog should start closer to the base, with a smoother fade, and lift progressively. The enemy's HP should be fainter in the fog. | Done. Each ship clears a soft circle around it. |
| Crossfire | Request | Turrets could push the fog back, which could matter for future long-range weapons. | Sentries clear the fog and see enemy Sentries. The link with long-range weapons is kept as an idea. |

### The player starts each wave

| Area | Type | What was raised | Outcome |
|---|---|---|---|
| Crossfire | Playtest | Fun, and the opponents are not bad: they win so far. | |
| Crossfire | Playtest | Too fast: hard to watch the fight and plan the next wave at the same time. | A button starts each wave, at least for playtests. Opponents shop as soon as the fight is over, so waiting gives them nothing more. |
| Crossfire | Request | Pay the income at the end of the fight. | Done. |
| Crossfire | Request | Try the base inside the spawn area, with a picture as background. | Done, to test. |
| Crossfire | Request | Show both bases whole and at the same size, with their HP at the top and no thick bar at the edge. | Done. The battlefield is now symmetrical, and the edge is a soft shade. |

### First playtest of the third version

| Area | Type | What was raised | Outcome |
|---|---|---|---|
| Crossfire | Playtest | Lost a match, but the overall feeling is decent. | |
| Crossfire | Playtest | 25 s feels long for the first wave, and fine once there are decisions to make. | Likely cause: after spending the starting scrap, the first income does not pay for a ship. |
| Crossfire | Playtest | Active upgrades are fun. The laser feels underwhelming, because everything goes fast again as soon as it is fired. | Time stays slow until the damage is done, and the laser charges before a bigger ray. |
| Crossfire | Request | Income should grow with the fleet, to buy more upgrades. | First proposal: 60 per wave, plus 10 per ship, keeping base upgrades. Replaced, see below. |
| Crossfire | Request | Like Tower Wars: ships bring income each time they launch, defense does not. | Proposed: 60 per wave, plus 10 per ship, active upgrades at 75, and no more base upgrades. Accepted and built. The Builder becomes the Defender, which relies on Sentries. |
| Crossfire | Test | Income per ship, with and without base upgrades. | With both, investing in the base became a trap: "Income first" won 32%. Without base upgrades, matches keep their length of 14 waves. |
| Crossfire | Test | Upgrades or Sentries before the fleet is full. | They lose almost every match, because ships bring strength and income. The Defender fills its fleet first, then buys two Sentries before any upgrade. |

### Third version of Crossfire

| Area | Type | What was raised | Outcome |
|---|---|---|---|
| Crossfire | Decision | Build it all for playtesting: 25 s waves, the new base damage, passive and active upgrades, the Sentry. | Built. The longest match is now 10 minutes. |
| Crossfire | Decision | Passive upgrades should be real upgrades, not trade-offs. | Long barrels keeps its cone, and Heavy warheads its reload. |
| Crossfire | Test | Long barrels with a range of 800. | It alone won 99% of waves, against about 60% for the other two. Reduced to 700, which wins 68%. |
| Crossfire | Test | Opponents that bought upgrades before their fleet was full, or kept replacing Sentries, lost to those that bought nothing. | They now fill their fleet first (the Builder upgrades from 8 ships), and buy a fixed number of Sentries. |
| Crossfire | Test | What each purchase is worth in one wave between equal full fleets. | Passive upgrades are close to each other. Active ones are very strong for their price, above all Big torpedoes. Kept as they are for the playtest. |

### Upgrades, a turret and base damage

| Area | Type | What was raised | Outcome |
|---|---|---|---|
| Crossfire | Request | Two kinds of upgrades: passive for a whole ship type, active for one ship in the next wave, aimed by the player while time slows. | Three of each proposed, one per ship. Built, see above. |
| Crossfire | Request | A turret for defense only, which stays until destroyed and then pays the enemy. | The Sentry is proposed. Built, see above. |
| Crossfire | Request | A full Bulwark should hit the base hard by its weight, a Torpedo ship by its warheads, and a damaged ship only a little. | New formula proposed: full HP plus explosives, times the share of HP left. In simulations, matches last about 15 waves. |
| Crossfire | Rejected | Half of the base damage guaranteed, however damaged the ship is. | It feels bad when an almost destroyed ship still hurts. |

### First playtests of the second Crossfire version

| Area | Type | What was raised | Outcome |
|---|---|---|---|
| Crossfire | Playtest | Waves come too fast to think about placement. | 25 s proposed, perhaps 30 s once there are upgrades. Built, see above. |
| Crossfire | Playtest | Hits on the base are too weak; letting ships through should feel punishing. | First proposal: 15 damage, half of it guaranteed however damaged the ship is. Replaced, see above. |
| Crossfire | Test | Base damage from HP left plus weapon damage. | Bulwarks would hit almost twice as hard as the others, and matches would be decided earlier. Not recommended. |
| Crossfire | Playtest | The shop is a bit empty. | Order proposed: upgrades, new ships, turrets, technology tree. Every addition should change where ships are placed. |
| Crossfire | Test | Each ship earns scrap at every launch, instead of base upgrades. | A useful balancing tool, kept for when there is more to buy. |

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
