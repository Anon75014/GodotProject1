# Campaign

A roguelite series of [skirmishes](CROSSFIRE.md). [Decided] Fleets grow over the campaign, and the greedy or aggressive choices are made here, not in skirmishes. [Decided]

Not started: skirmishes come first. Ships and combat rules are in [COMBAT.md](COMBAT.md).

## Built now

Nothing playable. **Campaign test** is listed in the start menu but disabled. The files of an old branching map are kept in the project, and are no longer in the menu.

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

Nothing before the [playtest of skirmishes](../STATUS.md#skirmish-playtest).

## Later and ideas

### Campaign test

- **Three skirmishes in a row,** choosing one of three passive upgrades after each, without a map. [Proposed]
- **Unspent scrap carries over,** to an extent. To prevent farming and hoarding: a fixed victory reward (200), plus half of the unspent scrap, up to 100. [Numbers proposed]
- **Later skirmishes start with 3 or 4 ships** instead of 2. [Proposed]
- **Harder fights with better rewards.** [Proposed]
- Another passive upgrade to try: a ship type changes which type it targets first.

The rest of this file was written for a run of separate fights, before skirmishes became part of the campaign. Labels there date from that time. To review before building anything.

### Run of separate fights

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

### Run structure

- A run ends only when every ship is lost, including the reserve. Losing one battle does not end it. There is no flagship. [Decided]
- Even a single damaged ship can still win a run if it is managed well. [Decided]
- The choice between fights is still open. A branching map exists in the Godot project, but the game should not be a copy of Slay the Spire, and a complex map may not be a good direction. [Decided in principle]
- Ideas raised for it: optional paths that give XP or bonuses but cost damage, and going back to a shop. [Idea]
- Start without a map: after each fight, pick one bonus, then choose between a normal fight and a harder one with a better reward. [Proposed] See the run test above.
- After each fight, pick one of three rewards or take scrap instead. [Proposed]
- Nodes: fight, elite, shipyard (repair or upgrade), shop, event. [Proposed]
- Fights of increasing difficulty come first; unique bosses can come later. [Decided]
- Final fight: the Admiral, a handmade fleet reinforced by ships that escaped earlier. [Proposed]

### Between and before battles

- Recruitment is its own screen between battles. [Decided]
- Before a battle, the inventory lists every ship the player owns, and they drag in the ones they want to use. The rest stay in reserve. [Decided]
- Choosing who fights is a strategy, for example to give certain ships XP. [Decided]
- Reserve ships earn no XP and do not heal for free. [Proposed]

### Fleet styles

- A player can build a small fleet of strong ships or a large fleet of weaker ones. Both must be able to win. [Decided]
- Upgrade offers lean towards the player's fleet size: a small fleet sees more upgrades suited to a few high-quality ships. [Decided in principle]
- Sacrificing a high-level ship that is no longer needed is a valid strategy: a kamikaze passes on part of its XP, which helps a player change fleet style during a run. [Decided in principle]

### What the map shows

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

### Escaped enemies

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

### Levels and branches

- Ships gain XP and level up, raising HP and damage. [Decided]
- XP is shared equally by every ship that fought and survived, plus a small role bonus. [Proposed]
- The XP of a fight depends on how strong the destroyed enemies were. Escaped enemies give nothing until they are destroyed. [Proposed]
- Branches unlock by leveling up. [Decided] At level 2, the player makes one free, permanent choice between the three. Later levels improve that branch. [Proposed]
- Level 2 comes early, after about two fights for a ship that fights often. [Proposed]
- Shops can offer free level-ups, for example to turn a level 1 ship into the drone ship needed for the next fight. [Idea] To keep XP useful: one per shop, for some scrap. [Proposed]
- Recruitment sometimes offers a ship that already has its branch, for more scrap, so that large fleets can buy specialists. [Proposed]
- Maximum level 3. [Proposed, but probably too low for a small elite fleet]

### Losses, repairs and scrap

- A destroyed ship can be rebuilt for less than a new one, but returns to level 1. [Decided]
- It also loses its branch, and chooses again at level 2. [Proposed]
- Passive or active upgrades are bought for individual ships as they level. [Decided] Rebuilt ships keep them. [Proposed]
- Hull damage carries over between fights. [Proposed]
- Scrap is the single currency for repairs, ships and upgrades. [Proposed]

### Open questions

- How many ships can wait in reserve?
- How does a lone ship survive the ship type that counters it?
- What unlocks between runs?
- Do the escapee limits stop beginners from spiraling, without making escapees harmless?
- What counts as skipping a fight with a sacrifice, and what as a real fight that was lost?
