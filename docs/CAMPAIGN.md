# Campaign

A ring-shaped map of territories held by several factions. The player chooses the next fight, and every fight is a [skirmish](SKIRMISH.md). Inspired by Total War, but with one army per faction and no recruiting on the map.

The question to answer: **is choosing the next fight interesting?**

Ships and combat rules are in [BATTLE.md](BATTLE.md). The world behind the campaign is in [Lore](#lore).

## Built now

**Campaign test** lets the player choose a faction, then opens the ring map. They attack from it, territory by territory, until one faction holds the whole ring. The other faction only defends for now. Scrap, research and bonuses are not built, and a campaign is not saved: leaving it for the main menu ends it. The files of an old branching map are kept in the project, and are no longer in the menu.

### The map

- An artificial ring of 8 territories around a planet. The natural ring of rocks turns slowly behind it. [Decided]
- It follows the [visual reference](campaign-map/README.md), a clickable draft approved by the designer, with three differences: 2 factions instead of 4, no territory bonuses, and the panel over the planet.
- Two factions with 4 territories each, in one piece: Junta at the top, and Baraza at the bottom. The factions and their colors are placeholders. [Proposed]
- Each faction holds one Mine, one Fortress, one Shipyard and one Laboratory. The names have no effect yet.
- **Choosing a faction:** the whole ring is shown without fog, with a card for each faction. A click on a card starts the campaign. The choice decides which part of the ring is the player's, and which part the fog hides. Factions have no other difference yet.
- The view then moves to the player's arc. Drag to move, use the wheel or the + and - buttons to zoom. "Your arc" and "Whole ring" move the view by themselves.
- **Fog of war:** the player's territories are clear, and their neighbors slightly darker. Everything else is dark, with a "?" and an unknown owner. A button turns the fog off, for testing.
- Click a territory or its station to see its name, its owner and its neighbors. White arrows mark the borders between factions: a click on one shows the territory behind it.
- The other stations are scenery, except the main building of each faction. They have no effect yet.
- Pictures come from `Assets/Bases`. They stay out of Git, because of their licence. [Decided] A missing one is replaced by the station's initial.
- Territories are stored as a list of neighbors, so that the map can change shape later. [Proposed]

### Attacking

- Select an enemy territory on the border, then "Attack from" one of its neighbors. The last enemy territory can be attacked from both sides.
- The fight is a normal [skirmish](SKIRMISH.md), always with the same starting scrap. It shows the stations of the two territories, never random ones. [Decided] The player's is on the left, the enemy's on the right.
- The opponent is always Easy for now (`OPPONENT` in `campaign_map.gd`). [Decided for the first one, open for the others]
- **If the attacker wins, it takes the territory. If the defender wins, it takes the territory the attack came from.** After a draw, nothing changes. [To test]
- Before the first wave, the player can go back to the map at no cost. After that, giving up counts as a defeat, after a warning.
- The campaign ends when one faction holds all 8 territories. [Proposed] At least 4 skirmishes are needed.

### In the code

| File | What it does |
|---|---|
| `Scenes/Campaign/campaign_map.gd` | Factions, territories, neighbors, attacks and what the fog hides, with no graphics |
| `Scenes/Maps/campaign.gd` | The screen: view, stations, names, panel and buttons. It opens the skirmish and gets its result |
| `Scenes/Maps/skirmish.gd` | The skirmish screen, the same as in Skirmish test |
| `Scenes/Campaign/map_world.gd` | The planet, both rings and the fog, drawn at a low resolution |
| `Tests/campaign_tests.gd` | Tests of the map |

### Passive upgrades

They belong to the campaign. [Decided] Their code works and is tested, but skirmishes no longer sell them. For a whole ship type. They only have advantages. [Decided]

<!-- generated: passives -->
| Upgrade | Ship | Effect |
|---|---|---|
| Long barrels | Railgun | Its main gun reaches 700 units instead of 650 |
| Heavy warheads | Torpedo ship | Its explosions are wider: 160 units instead of 120 |
| Escort shield | Bulwark | Gives a 25 shield to the nearest ship right behind it, at most 150 units away |
<!-- end -->

- **Escort shield:** each Bulwark protects one ship, and no ship is protected twice. The fleet layout links the two with a blue line.

## Next

1. **Playtest** the ring map. The table and the questions are in [STATUS.md](../STATUS.md#campaign-playtest).
2. **What comes after is not decided.** Two candidates [Proposed]: other opponents than Easy, or scrap and research between skirmishes. Scrap, research and territory bonuses first need answers to the [open questions](#open-questions).

## Later and ideas

### What is decided

- A fight is always a skirmish. Ships are still bought inside it. [Decided]
- The campaign is about choosing the next fight, with light resource management. It can set, for example, the starting scrap, the starting fleet and the base HP. [Decided]
- Passive upgrades belong to the campaign. [Decided]
- There is one resource: scrap. [Decided]
- Research is instant, and done at the main building. The player chooses what to research. [Decided]
- Conquering a faction does not unlock its technology. [Decided]
- The final game has 8 [factions](#factions). [Decided in principle]
- Territories boost different parts of the economy. [Decided] The details are open.
- The greedy or aggressive choices are made here, not in skirmishes. [Decided]
- Fleets grow over the campaign. [Decided]
- Unspent skirmish scrap carries over, to an extent. [Decided]

### The ring

The main direction. It replaces the branching map. [To test]

- The map is a ring, with several factions to fight.
- Each faction has one army, which teleports to any of its borders. If the player attacks on the left and is attacked on the right, the army can defend there.
- If an attacker wins, it takes the territory. If the defender wins, it takes the territory the attack came from. This makes the campaign faster and attacking risky.
- Rival factions can move, attack and conquer by themselves.

So each faction always holds one unbroken piece of the ring, with two borders at most.

### First rules to try [Proposed]

- **Territories:** 4 factions with 2 each, as in the visual reference. Conquering everything then takes at least 6 won skirmishes.
- **Turn:** a faction attacks left, attacks right, or fortifies. The player acts first, then each rival.
- **Attacks:** a faction can be attacked only once per turn, and the player defends about once every 2 or 3 turns.
- **Fights between rivals** are decided by a strength roll, not simulated.
- **Each territory gives one bonus:** starting scrap, income, base HP or an extra starting ship.
- **End:** a faction without territories is out. For the player, the campaign is over.
- **Carried-over scrap:** a fixed victory reward (200), plus half of the unspent scrap, up to 100.

### Steps [Proposed]

1. **Ring map where rivals never move,** like Mechabellum's solo mode. Built, against an Easy opponent.
2. **Scrap and research** between skirmishes.
3. **Rivals attack and conquer.**
4. **Three tracks, with up to 24 territories,** for more choices. Then perhaps alliances.

Each step reuses the previous one, and we can stop at any of them. Keep the campaign rules separate from the graphics, as in `skirmish_match.gd`, so that campaigns can be simulated.

### Suggested changes to these rules [Proposed]

- **More to research before step 2.** Only three passive upgrades exist, which is too few for a real choice. About 6 are needed.
- **A reason to attack.** Winning gives one territory to the attacker or the defender alike, so waiting for rivals can be the best plan. An attacker could, for example, choose which bonus is at stake.
- **Rivals that grow from step 1.** See the table below: with today's win rates, the campaign is almost always won.
- **One opponent style per rival.** Aggressor, Defender and Adapter already exist. Left or right is then a choice between two kinds of fights, and not only two bonuses.
- **A larger starting fleet later in the campaign.** It also shortens the later skirmishes.
- **No base damage carried over at first.** Losing a territory is enough of a punishment.

How the odds of one skirmish add up, from 2 territories to all 8, if every fight has the same odds. Calculated, not simulated:

| Chance to win a skirmish | Chance to win the campaign | Skirmishes, on average |
|---|---|---|
| 50% | 25% | 12 |
| 60% | 58% | 13 |
| 80% | 94% | 9 |
| 90% | 99% | 7 |

### Risks to watch

- **Few choices:** on a simple ring, a faction has two neighbors at most, and only one once a single rival is left.
- **Snowballing:** a growing player still has only two borders, so the end may be too easy. Rivals must grow too, or unite against the leader.
- **Too many defenses:** the player would no longer choose their fights.
- **Total length:** every extra skirmish adds a lot.

### Open questions

- Does base damage carry over to the next fight?
- What does each territory give, and how much?
- Is research a tree, random bonuses, or a mix?
- Are the specialists of other factions available from the start, or only after taking one of their stations?
- Which opponents come after the first one, and in which order?
- What happens when a faction loses its main building?
- How much influence wins the campaign? Until now, the goal was to conquer the whole ring.
- How do rivals get stronger over time?
- Does each skirmish restart with the same scrap, or with more ships later in the campaign?
- How long should a full campaign last?

### Other ideas

- **Harder fights with better rewards.** [Proposed]
- Another passive upgrade: a ship type changes which type it targets first.

### Lore

Background only: keep it light in the game. [Decided]

- **Arrival:** colony ships from Earth reach a planet with a natural ring, rich in metal and fuel. The ships become the start of the artificial ring. People form councils by language.
- **Ships were tools first:** Railguns were moving turrets that destroyed rocks, Bulwarks were cargo ships, and torpedoes cleared big rocks and small moons.
- **The agreement:** some people used these tools to settle disputes, and some disputes got bloody. Before it escalated, everyone agreed that only machines would settle them.
- **Today:** the planet is colonized, and the ring is mostly uninhabited. Ships are flown by AI. Battles are a political tool: winning gives influence. The player is a general and a politician.
- **A base at 0 HP has lost the game.** It is not destroyed. Its lights go out, then come back in the winner's color. [The lights are proposed]
- **No aliens for now.** They may come later, as a discovery.

### Factions

Language spheres, not countries. Each one is made of many councils that do not always agree. [Decided]

| Faction | Language |
|---|---|
| Council | English |
| Commune | French |
| Yuan | Mandarin |
| Junta | Spanish |
| Sabai | Tamil |
| Baraza | Swahili |
| Soviet | Russian |
| Diwan | Arabic |

- Differences between factions are small. [Decided]
- Junta and Soviet have their original meaning, "council": no military or dictatorship imagery. [Decided]
- The first two factions: Junta, with torpedo ships that attack all at once, and Baraza, with Bulwark convoys. [Proposed]
- Factions have specialists that make sense historically. [Decided] They are the passive upgrades: named people recruited with scrap, 3 or 4 at most. [Proposed]

### Escaped enemies [Rejected]

**Why:** a skirmish ends when a base falls, and ships come back with every wave, so no enemy ever escapes from a fight. Kept here for reference:

- Surviving enemies join later fleets on the map, and can spread over several of them. [Decided]
- Sacrificing one ship to avoid a fight is allowed. Its price is facing almost the whole enemy fleet again later. [Decided]
- The player sees which fights they joined. [Proposed]

**Main risk:** good players snowball, while beginners quickly face very hard fights. Ways to limit it, all [Proposed]:

- After a real fight, at most two escapees are added to any later fight. The others wait for later ones, so enemies are never erased for free.
- A fleet skipped with a sacrifice stays together and comes back as one fight.
- They keep their damage and pay a bounty when destroyed. The bounty is worth less than a clean win, so that letting enemies escape on purpose is never the best plan.
- Because they are visible, the player can choose a path that avoids them.
- Escapees from the first fights only return much later.
- Strong players find their challenge in optional harder nodes with better rewards.

### To review: ideas from before the ring

Written for a run of separate fights, with a branching map, permanent ship losses, repairs, a reserve and ship XP. These rules no longer clearly fit, because fleets are rebuilt in each skirmish. **Their labels date from that time:** nothing here is decided for the campaign until it is reviewed.

#### Run of separate fights

The question: **how worn down is a fleet after several fights, and are the choices between fights interesting?** All numbers are proposals.

- **Start:** 4 ships, one of each type plus one the player chooses.
- **Five fights,** against 2, 3, 3, 4 and 4 enemy ships. Up to 4 ships fight at once.
- **Between fights:** HP carries over, destroyed ships are gone, shields recharge.
- **After each fight, pick one bonus:** repair every ship by 40% of its maximum HP, recruit one basic ship, or give one ship 25% more HP and damage.
- **Then pick the next fight:** a normal one, or one with one more enemy ship that gives two bonuses. Both fleets are visible.
- **End:** the run is won after the fifth fight, and lost when no ship is left. Escaped enemies do not come back yet, but count them.
- **Record after each fight:** ships alive, total HP left, enemies escaped, bonus chosen.

**Step 1, simulate runs of five fights.** Play thousands of runs that always repair, then runs that never repair. For each fight, try 1, 10 or 50 formations and keep the best, to imitate a weak, an average and a strong player.

**Step 2, make it playable,** with one simple choice screen and no map.

First target: an average player wins 50 to 60% of runs, with about half the fleet left. If everyone always picks repair, wear is too high. If nobody does, it is too low.

#### Run structure

- A run ends only when every ship is lost, including the reserve. Losing one battle does not end it. There is no flagship. [Decided]
- Even a single damaged ship can still win a run if it is managed well. [Decided]
- The choice between fights is still open. A branching map exists in the Godot project, but the game should not be a copy of Slay the Spire, and a complex map may not be a good direction. [Decided in principle]
- Ideas raised for it: optional paths that give XP or bonuses but cost damage, and going back to a shop. [Idea]
- Start without a map: after each fight, pick one bonus, then choose between a normal fight and a harder one with a better reward. [Proposed] See the run test above.
- After each fight, pick one of three rewards or take scrap instead. [Proposed]
- Nodes: fight, elite, shipyard (repair or upgrade), shop, event. [Proposed]
- Fights of increasing difficulty come first; unique bosses can come later. [Decided]
- Final fight: the Admiral, a handmade fleet reinforced by ships that escaped earlier. [Proposed]

#### Between and before battles

- Recruitment is its own screen between battles. [Decided]
- Before a battle, the inventory lists every ship the player owns, and they drag in the ones they want to use. The rest stay in reserve. [Decided]
- Choosing who fights is a strategy, for example to give certain ships XP. [Decided]
- Reserve ships earn no XP and do not heal for free. [Proposed]

#### Fleet styles

- A player can build a small fleet of strong ships or a large fleet of weaker ones. Both must be able to win. [Decided]
- Upgrade offers lean towards the player's fleet size: a small fleet sees more upgrades suited to a few high-quality ships. [Decided in principle]
- Sacrificing a high-level ship that is no longer needed is a valid strategy: a kamikaze passes on part of its XP, which helps a player change fleet style during a run. [Decided in principle]

#### What the map shows

These rules apply if the run has a map. With a simple choice of fights, the same idea holds: a general picture, not every detail.

- The map gives a general idea of the fleets on each path, without full detail, so the player can plan a build towards the boss. [Decided]
- Some surprises and blind choices remain, so that experienced players do not get bored. [Decided]
- Paid scouting: spend scrap to learn more about a node or path. For later, aimed at experienced players. [Decided in principle]

The closer the fight, the more the player sees [Proposed]:

| When | What the player sees |
|---|---|
| Start of the run | The boss and its main class |
| Whole map | For each fight, an icon for the main class and a threat level from 1 to 3 |
| Next fights within reach | Number of ships, and which classes |
| Before placement | The full formation and its subclasses |

- Icons are true but incomplete: "Snipers" means mostly snipers, with other ships mixed in. [Proposed]
- Some nodes show only "?" and give better rewards. [Proposed]
- The boss and the richest path often call for different builds. [Proposed]
- Higher difficulties hide more. [Proposed]

#### Levels and branches

- Ships gain XP and level up, raising HP and damage. [Decided]
- XP is shared equally by every ship that fought and survived, plus a small role bonus. [Proposed]
- The XP of a fight depends on how strong the destroyed enemies were. Escaped enemies give nothing until they are destroyed. [Proposed]
- Branches unlock by leveling up. [Decided] At level 2, the player makes one free, permanent choice between the three. Later levels improve that branch. [Proposed]
- Level 2 comes early, after about two fights for a ship that fights often. [Proposed]
- Shops can offer free level-ups, for example to turn a level 1 ship into the drone ship needed for the next fight. [Idea] To keep XP useful: one per shop, for some scrap. [Proposed]
- Recruitment sometimes offers a ship that already has its branch, for more scrap, so that large fleets can buy specialists. [Proposed]
- Maximum level 3. [Proposed, but probably too low for a small elite fleet]

#### Losses, repairs and scrap

- A destroyed ship can be rebuilt for less than a new one, but returns to level 1. [Decided]
- It also loses its branch, and chooses again at level 2. [Proposed]
- Passive or active upgrades are bought for individual ships as they level. [Decided] Rebuilt ships keep them. [Proposed]
- Hull damage carries over between fights. [Proposed]
- Scrap is the single currency for repairs, ships and upgrades. [Proposed]

#### Older open questions

- How many ships can wait in reserve?
- How does a lone ship survive the ship type that counters it?
- What unlocks between runs?
- Do the escapee limits stop beginners from spiraling, without making escapees harmless?
- What counts as skipping a fight with a sacrifice, and what as a real fight that was lost?
