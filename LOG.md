# Log

What was raised, tried, decided and rejected, newest first. Short summaries only.

It starts on 24 December 2026, with Crossfire, the former name of the skirmish. Before that, all the work was on a single battle: see the [archive](docs/archive/2026-12-22-single-battle.md).

**Types:** *Playtest* is something noticed while playing. *Request* and *Question* come from the designer. *Decision* is settled. *Rejected* keeps the reason, so that we do not repeat the debate. *Test* is a simulation result.

## 26 December 2026

### The ring map becomes playable

| Area | Type | What was raised | Outcome |
|---|---|---|---|
| Campaign | Decision | Build the ring map with the suggested steps. | The three steps are built, one at a time: the map, choosing a faction, then skirmishes from the map. |
| Campaign | Request | Two factions in the first version, while the visual reference shows four. | Junta and Baraza with 4 territories each, and the colors of the reference as placeholders. Its bonuses are left out, because what territories give is still open. |
| Campaign | Request | Choose between two factions, which decides the player's part of the ring and what the fog hides. | Built. The ring stays the same for both: Junta plays from the top, Baraza from the bottom. |
| Campaign | Request | Start skirmishes from the map. The first opponent is Easy, the others will be chosen later. | Built, with Easy every time for now. The skirmish shows the stations of the two territories. |
| Campaign | Question | What happens when an attack fails? | Not answered yet. Built with the rule already written for the ring: the defender takes the territory the attack came from. To test. |
| Campaign | Question | Can a player avoid a defeat by leaving the skirmish? | No. Leaving is free before the first wave, and counts as a defeat after it, with a warning. |
| Campaign | Question | When does the campaign end? | For now, when one faction holds the whole ring. How influence wins is still open. |
| Project | Request | Document what has been done. | Finished points left the plan of the campaign, and the campaign has its own playtest table. |

## 25 December 2026

### The ring map comes next, with a world around it

| Area | Type | What was raised | Outcome |
|---|---|---|---|
| Campaign | Request | Build the ring map for Campaign test, from an approved visual reference. | Recorded in [CAMPAIGN.md](docs/CAMPAIGN.md#next), with a plan in 3 steps. Not started. It replaces the idea of testing three skirmishes in a row without a map. |
| Campaign | Decision | Scrap is the only resource. Research is instant, done at the main building and chosen by the player. | Recorded. It replaces the choice of one upgrade out of three after a win. Conquering a faction does not unlock its technology. |
| Campaign | Decision | Lore: colony ships, disputes settled by machines only, and 8 factions that are language spheres. | Recorded in its own section. It replaces the idea of countries at war. |
| Skirmish | Decision | Skirmish test is the first skirmish of the game, with a hard limit of 8 ships. | Recorded, not built. This one is fixed, unlike the limit of each wave, which was removed because it felt annoying. |
| Battle | Decision | Battle test should be a screen like the skirmish, with unlimited scrap and all technologies. | Recorded, not built. |
| Skirmish | Request | A Bulwark push, and a one-time scan of the enemy's planned fleet. | Liked, kept for later. |

### No more fleet limit, one set of names, and a plan for the campaign

| Area | Type | What was raised | Outcome |
|---|---|---|---|
| Skirmish | Playtest | The fleet limit of each wave feels annoying. | Removed for both sides, along with the maximum of 10 ships. Only scrap, space and other things to buy limit a fleet. Easy still stops at 6 ships. |
| Skirmish | Test | Without the limit, is a ship better than an active weapon? | Almost always. Two weapons per wave from 5 ships on lose every match except against Easy. The limit is what made weapons worth buying. Nothing changed yet: to confirm by playing. |
| Skirmish | Test | Length and early lead. | Matches last 6 or 7 waves. The side ahead after 5 waves wins 79% of the time between good plans, against 58% with the limit. |
| All | Decision | Use one set of names: a battle is part of a skirmish, which is part of a campaign. | Crossfire became skirmish in the code, files, scenes and documents. Older entries of this log keep the former name. `COMBAT.md`, `CROSSFIRE.md` and `ROGUELITE.md` are now `BATTLE.md`, `SKIRMISH.md` and `CAMPAIGN.md`. |
| Campaign | Request | A ring of territories held by factions, where every fight is a skirmish. | Written in [CAMPAIGN.md](docs/CAMPAIGN.md), with suggested changes. Nothing is built: skirmishes come first. |
| Campaign | Rejected | Escaped enemies return in later fights. | A skirmish ends when a base falls, and ships come back with every wave, so nobody escapes. |
| Campaign | Rejected | A branching map. | Replaced by the ring as the main direction. |
| Campaign | Question | Do permanent losses, repairs, a reserve and ship XP still fit? | Not clearly, because fleets are rebuilt in each skirmish. Listed as "to review". |

### Shorter skirmishes, as part of a campaign

After two full playtests with a new player.

| Area | Type | What was raised | Outcome |
|---|---|---|---|
| Skirmish | Playtest | The feedback of a new player is positive. | |
| All | Decision | Crossfire becomes a skirmish: one battle in a larger roguelite campaign, where fleets grow. | Menu: Battle test, Skirmish test, Campaign test (disabled for now). Files and code keep the name Crossfire. |
| Campaign | Decision | Passive upgrades, and the choice between greedy and aggressive, belong to the campaign. | Passive upgrades left the shop. Their code and tests stay. |
| Skirmish | Decision | Only the player has active weapons, at flat prices. | Built: Shield wave 50, Piercing beam 75, Big torpedo 100. |
| Skirmish | Rejected | Double price for the second active weapon in a wave. | Prices stay flat. |
| Skirmish | Decision | Ships no longer earn income: it made building them the obvious best choice. | The same income for both sides: 160, then 10 more after each fight, with 300 to start. |
| Skirmish | Decision | A fleet limit for each wave: 2, 3, 4, 6, 8, 10. | Built, with bases of 200 HP instead of 400, so that 3 or 4 fights with full fleets decide the match. |
| Skirmish | Test | Income of 100, then 20 more each wave (branch `claude/project-thread-jgrwsk`, not merged). | Too tight: it only paid for ships until wave 7. |
| Skirmish | Request | An Easy AI that a new player can counter: few ships, of specific types, in specific places. | Built: at most 6 ships, mostly one type, close together, never moved. |
| Skirmish | Question | Do opponents react to where the player's ships are? | They did not, only to their types. A Normal AI now moves up to two ships per wave towards ships they counter. |
| Skirmish | Test | Normal moved only ships that could not reach any target. | It moved almost nothing. It now also moves ships that do not directly face one, about one per wave. |
| Campaign | Request | Show the scrap saved at the end of a match, to see whether players feel like saving. | Built. It has no effect yet. |
| Skirmish | Test | How hard is each opponent? | Without active weapons, a simulated player wins 100% against Easy, 31% against Normal and about half against the others. With them, 81% against Normal and 89% or more against the others. Matches last 8 waves, and 6 against Easy. |
| Project | Test | The skirmish tests took 2 minutes on one core. | They can now run in parts at the same time, in under 30 s. |

## 24 December 2026

### The next wave waits for the end of the fight

| Area | Type | What was raised | Outcome |
|---|---|---|---|
| Crossfire | Playtest | Ships of the next wave appear in the spawn area too early. | They now appear once the fight is over and its last effects are gone. During a fight, buying, moving and loading upgrades happen in the small layout. |
| Crossfire | Request | Sentries should be bought between fights only, with a click or by dragging. | Done. This is a limit of the screen, not a rule: opponents already shop after the fight. |

### Buying with a click

| Area | Type | What was raised | Outcome |
|---|---|---|---|
| Crossfire | Request | Dragging a ship from its icon to the small layout is not intuitive. A click should send it to the middle of the spawn area, or to the closest free place. | Done. Dragging from the shop still works. |
| Crossfire | Request | Ships should be movable in the spawn area as well as in the layout, and a click anywhere should hide the range. | Done. The next wave is now always shown in the spawn area, faint during a fight. |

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
