# Instructions for the coding agent

Ponyo In Space is a space autobattler made in Godot 4.4. `README.md` explains the modes, the principles, the labels such as [Decided], and the commands.

## Before starting

- Read `README.md`, `STATUS.md` and the file of the area you work on, in `docs`. Read `LOG.md` when a choice may have been discussed before. `docs/archive` is only for old history.
- Build only what is under **Next** in the area file. If a rule is missing or unclear, ask.
- Work on one item at a time, then stop so it can be tested.

## After a change

1. If combat, stats or skirmish rules changed, run the battle and skirmish test scripts. If campaign rules changed, run `campaign_tests.gd`. If a result changes on purpose, update the expected results in the script.
2. If stats or rules changed, run the simulations they affect. `update_docs.gd` warns when results are older than the rules.
3. Run `Simulations/update_docs.gd`. Never edit a table between `generated` comments by hand.
4. Update **Built now** in the area file, then `STATUS.md` and `LOG.md`. No approval needed.

**Ask before changing** anything under **Next**, or any point marked [Decided].

## Writing the docs

- **Write each fact and number once,** in the file of its area. Elsewhere, link to it. Only `LOG.md` and the archive may repeat numbers, because they are history.
- **`STATUS.md` stays on one page:** the current goal, the playtest table and known problems. Once a playtest is done, move its conclusions to `LOG.md` and clear the table.
- **`LOG.md` is short:** one or two sentences per point, newest first. Say what was raised, what was done and why. Include rejected ideas. No quotes.
- When the log gets long, move its oldest finished part to `docs/archive`.
- Use plain language and simple tables.

## Code

- The game and the simulations share the same rules. Rules never depend on visuals.
- Ship and weapon stats are data, in `Custom_Ressources/PrototypeShipData.gd`.
