# Run modes: Nuzlocke, Soul Link, randomizer

Every Pokémon game the engine runs (Red/Blue/Yellow, Gold/Silver/Crystal,
Emerald/FireRed/LeafGreen, Platinum, HeartGold/SoulSilver, Black/White) asks
at **NEW GAME** what kind of run this is:

| Row | What it does |
|---|---|
| NUZLOCKE | First POKéMON met in each area only; fainted = dead; the run ends when the whole party is gone. Needs the bundled NUZLOCKE mod. |
| SOUL LINK | Nuzlocke with a friend online: encounters per area are paired, and when one dies, its partner dies too. |
| RANDOM WILD | Wild encounters are randomized, seeded per save. |
| RANDOM STARTERS | The starter is randomized, seeded per save. |

The choice is stored in the save as `save.runModes` (`src/runmodes/RunModes.lua`).
A save without that field, which includes every save made before this
feature, plays with every mode off. Nothing in the run modes ever deletes or
wipes a save: a dead POKéMON moves to the run's graveyard
(`save.runModes.graveyard`), and a finished run can be played on with the
rules off and every POKéMON back.

**The randomizer is a game setting, not a mod.** RANDOM WILD and RANDOM
STARTERS are rows in every game's own OPTIONS menu
(`OptionsMenu.buildRows`, which the Gen 3 and DS options screens append) and
on the NEW GAME screen. They work with no mod installed. Turning one on gives
the save its seed. Turning it off and on again keeps that seed, so the same
species come back.

On a Nuzlocke or Soul Link save, OPTIONS also has a **NUZLOCKE** row, which
opens the run's modes and record. Those rules come from the bundled
NUZLOCKE mod.

## Where it lives

- `src/runmodes/RunModes.lua`: the save field, the seed and hashing, the dead and
  Soul Link flags, the hello summary.
- `src/runmodes/Randomizer.lua`: the seeded picks.
  - **Wild:** every encounter is its own pick, from (seed, map, species, the
    save's encounter counter `wildCount`). Two Zigzagoon in a row become two
    different species, and the same species never comes up twice running
    (`lastWild`). The counter is saved, so a reload replays the same sequence.
  - **Starters:** one stable pick per starter.
  - **Strength:** a pick keeps the original's strength band (base stat
    total), widened until it holds at least 40 candidates for wild mons.
- `src/runmodes/RunHooks.lua`: the engine seams, called from shared code:
  - `BattleState.newWild` (randomizer, and the Nuzlocke catch verdict through
    `battle.noCatch`)
  - `Commands.give_pokemon` (starters: the first mon of a randomized-starters
    save, when it is one of the game's starters)
  - `BattleState:onFaint` / `storeCaughtMon` / `finish`
  - `OverworldState:update`

  Scripted single battles (`Commands.start_battle`) are statics: never
  randomized, and they never use up an area. Catch tutorials, link battles
  and Pal Park run quiet.
- `src/runmodes/NewGameGate.lua` + `src/ui/RunSetup.lua`: the NEW GAME screen,
  pushed from `Game:makeTitleState`'s NEW GAME for every family.
  `POKEPORT_RUNMODES=skip` skips it for harnesses that script the title.
- `mods/NUZLOCKE`: the rules (`lib/Rules.lua`), Soul Link (`lib/SoulLink.lua`)
  and the RECORD / RUN OVER screens. It is bundled with every release
  (`scripts/bundled_mods.txt`) and declares `run_rules`.
  `Handshake.onlineBlockers` lets such a mod through after checking it: no
  registry writes, and only `runmodes.*` / menu seams.
- `src/online/SoulLinkService.lua`: the `soullink` relay on every hosted world
  and the Link Hub world.

## Online

- **Link battles:** `Protocol.packParty` never packs a dead mon.
- **Trades:** `TradeSession:_runGate` greys out dead and Soul Link mons.
- **GTS:** `GtsRules.depositBlocker` refuses them.
- **Transfers:** `TransferSession` refuses them.
- **The hello:** it carries `runModes` (the summary), so a peer can see what
  kind of run it is linking with.

These filters are engine-side, so they hold even with the mod switched off.

## Tests

```
python tools/run_lua_check.py tests/runmodes_test.lua
python tools/run_lua_check.py mods/NUZLOCKE/tests/nuzlocke_test.lua
```

Set `POKEPORT_DATA_DIR=<install>/data/generated` to run on a real dataset.
Both suites pass on the Red, Crystal, Emerald, FireRed, Platinum, HeartGold
and Black caches.

## The full randomizer

RUN MODES -> **RANDOMIZER...** (NEW GAME) and OPTIONS -> **RANDOMIZER** (live
save) open `src/ui/RandomizerSetup.lua`: every option with its own switch,
grouped POKéMON / MOVES / ITEMS & SHOPS / TRAINERS, plus **FULL (EVERYTHING)**,
**ALL OFF** and (OPTIONS only) **WRITE SPOILER LOG** (`randomizer/spoiler_<seed>.txt`
in the save directory). Options that do nothing on the loaded generation are
greyed out.

- `src/runmodes/RandomOptions.lua`: the catalog (keys, labels, generations,
  FULL values). Options live in `save.runModes.random`; `randomWild` /
  `randomStarters` stay at the top of `save.runModes`.
- `src/runmodes/RandomData.lua`: the data-side options (move power / accuracy /
  PP / type / category, learnsets, TM and tutor compatibility, types,
  abilities, base stats, evolutions, wild held items, prices, trainer names,
  field items) are written into the loaded dataset IN MEMORY through a journal
  and taken off again when another save is live (`RandomData.sync`, from
  `RunHooks.tick` and every pick). Nothing is written to disk.
- `src/runmodes/RunHooks.lua`: the picks made when they happen: statics and
  gifts, trainer teams and their held items, starting moves, marts
  (`ShopMenu.new`, `Gen3ShopMenu.new`, `Gen4ShopMenu` `Shop.new`), item gifts
  (`Commands.give_item`, `g2_giveitem`, `g4_give_item`) and the relearner
  (`Gen2Specials`, `Gen3Commands.relearnableMoves`, `Gen4Commands.reminderMoves`).

Safety: level 1 always has an attack and every other later move is one; HM
(and tutor) compatibility is kept; key items, HMs and story items are never
replaced or handed out; prices stay between half and double and balls never
get dearer; marts keep their POKé BALLS and POTIONS; legends (BST 580+) keep
their species as statics and gifts.

```
python tools/run_lua_check.py tests/randomizer_full_test.lua   # POKEPORT_DATA_DIR=<game>/data/generated
```

## Randomized starters and the rival

The starter scripts and their vars stay vanilla. Only the species changes:

- **Your starter:** `RunHooks.giftSpecies` swaps it at give time.
- **Rival and trainers:** `RunHooks.trainerParty` (in `BattleState.newTrainer`)
  replaces every starter-line mon in a trainer's party with the randomized
  counterpart at the same evolution stage, so the rival still counters your
  pick.
- **Starter screens:** the Gen 3/4/5 select screens draw the randomized
  species (`RunHooks.shownStarter`). The Gen 1 dex entry and received text
  and the Gen 2 pokepic and name buffer use `RunHooks.introShown`, which only
  applies while the party holds at most the starter.
- **Fixed text:** ROM dialogue that names a species outright ("So! You want
  CHARMANDER?") stays as written.

## Soul Link pairing

- **Same game:** encounters pair by area.
- **Different games:** they pair by encounter order, the n-th counted
  encounter of each run, caught or missed. A miss breaks a pair across games
  too.
- **Unpaired catches:** statics and catches made before the first Poké Ball
  are free and never paired.

## Scripted runs

`POKEPORT_DRIVER` / `POKEPORT_AUTOPILOT` skip the RUN MODES screen. Their NEW
GAME mashes A, which would toggle a row forever. Set `POKEPORT_RUNMODES=show`
to drive the screen.

## Known gaps

- Rental mons (Battle Factory) are skipped by the faint rule, but frontier
  battles with your own party count like any other trainer battle.

## Pokémon Colosseum

Colosseum does not run on the Gen 1-5 engine (no OverworldController,
BattleState or SaveData), so it has its own seams in `src/colosseum/runmodes/`.
The record has the same shape as `save.runModes` and lives in the Colosseum
save: `colosseum_field_state.lua` field `runModes` (a COLOSSEUM+ slot has its
own copy of that file through PlusSave's path map). A save without it, which
includes every Colosseum save made before this, plays with every mode off,
and an all-off NEW GAME writes nothing, so a vanilla save stays byte-for-byte
the same.

### Opting in

- **Front end:** NEW GAME, then YES, opens **NEW GAME: RUN MODES**
  (`ColoRunSetup`, drawn with the game's own window art and menu font through
  `ColoPanel`) before the opening movie. B goes back to the top menu.
- **No front end:** the launcher's quick start (front end skipped) and a
  COLOSSEUM+ NEW GAME slot show the same panel on the field's first frame of
  a new game (no field state on disk yet). It has no B: you choose, then START.
- The cursor starts on START. Keys: arrows/WASD, Enter/Space/Z = A, Esc/X =
  B. Pad: D-pad, A, B, START, and LB/RB to toggle. Touch: tap a row.
- `POKEPORT_RUNMODES=skip` skips the panel. Scripted runs (`FIELDSTEPS`,
  `POKEPORT_DRIVER`, `POKEPORT_AUTOPILOT`) skip it unless
  `POKEPORT_RUNMODES=show`.

### Nuzlocke rules (Colosseum)

Colosseum has no wild POKéMON. What you can catch is a Shadow POKéMON
snagged from a trainer. The rules below were decided by the user on 2026-12-15.

| Rule | What it does |
|---|---|
| **One per area, your choice** | In each area you may keep ANY ONE POKéMON. The first snag that succeeds there uses the area. A failed snag (the POKéMON fainted, or the battle ended) does not use it. |
| **Used area** | Every later snag there is **refused**: the ball is not thrown and not used up, and the battle says *"NUZLOCKE: AREA M2 already gave you X. The snag is refused."* When a Shadow POKéMON appears, the battle first says whether the area is open or used. |
| **GIFTS COUNT TOWARD THE AREA** (option, default ON) | ON: a gift POKéMON uses its area like a snag. A gift received in an area that is already used is **set aside**: it is kept in the record (`released` list), is never usable, and is never deleted. OFF: gifts are free. Espeon and Umbreon, the new game's two POKéMON, are always free. |
| **Fainted = dead** | A party POKéMON at 0 HP when a battle ends is flagged `nuzDead`. This happens at write-back, before the whiteout heals the party. On the next field frame it moves to the run's GRAVEYARD and is never deleted. It can't be sent out, traded or linked. A dead Shadow POKéMON can never be purified, because it is in neither the party nor the PC. |
| **RUN OVER** | Shown when no usable POKéMON is left in the party or the PC. KEEP PLAYING brings every fallen POKéMON back healed and turns the rules off for this save. END RUN saves and goes back to the launcher. |
| **NICKNAMES** (option) | Each kept snag opens the game's name entry (`field/Name31`) back on the field. |
| **LEVEL CAP** (option) | EXP never lifts a POKéMON above the highest level on the foe's side of the battle being fought. The battle shows "LEVEL CAP: n". |
| **NO ITEMS IN BATTLE** (option) | The battle bag's items are refused. Snag balls still work. |
| Set mode | Colosseum never offers a switch after a KO, so every run is set mode. |

**Areas:** a room's archive name starts with its place group, and every room
of a group is one area. For example, `M2_out`, `M2_cave_1F_1` and
`M2_earth_colo` are all area `M2`. The panels name areas by that group code
("AREA M2"), because the place names are disc text and are not written into
the repo.

**Status:** the P*DA gets a **RUN RULES** entry, but only on a save that has a
record. It shows the area you are in (OPEN/USED), every used area with what
used it, the fallen, the set-aside gifts and the randomizer's options. It also
offers RUN OPTIONS... (every switch; the Nuzlocke ones are shown fixed, the
randomizer's can still be changed), WRITE SPOILER LOG and, after deaths, KEEP
PLAYING (rules off). LEFT and RIGHT scroll a long record.

### Randomizer (Colosseum)

Options, on the same panel and in the P*DA's RUN RULES page (a running save
can switch them; the picks follow the save's seed):

| Option | What it randomizes |
|---|---|
| SHADOW POKéMON | The Shadow POKéMON's species. They stay Shadow: snagging, the heart gauge, Hyper Mode and purification follow the trainer row's Shadow id, not the species. |
| TRAINER POKéMON | Every other trainer POKéMON (story, Mt. Battle, the Colosseums). |
| GIFT POKéMON | The new game's two POKéMON and the script gifts (native 217). |
| RANDOM MOVES | Trainer and gift POKéMON get a random move set (one attack at least, never Struggle). Without it, a re-specied POKéMON gets its own level-up moves. |
| FIELD ITEMS | Treasure boxes and script item gifts (native 119), within the same pocket. Key items and e-files never change. |
| MART STOCK | Shops sell random items of the same pocket. POKé BALLS stay. |
| SIMILAR STRENGTH | A pick keeps the original's base-stat-total band (±10%, widened until at least 20 candidates). |
| KEEP LEGENDS | Species with a base stat total of 580 or more keep their species and are never picked. |

FULL turns them all on, and ALL OFF turns them all off.

- **How it works:** every pick is `RunModes.hash(seed, kind, where, species)`.
  Nothing is written to the cache or the disc. `ColosseumTables.battle`,
  `Box25.give`, `FieldShop:martList` and natives 217/119 hand the game a
  randomized **copy** of the disc rows, made at run time. A reload replays the
  same picks.
- **Models:** the species pool holds only species the cache's POKéMON model
  table names. Unown counts when its form list exists. On the USA disc almost
  every species has a model, so a pick never needs the model fallback
  (`pkx_bursyamo`).
- **Online:** dead and set-aside POKéMON can't be entered or traded
  (`ColoLink.eligible`). The `c_hello` carries `rm = { nuz, rnd }`, where `rnd`
  is a digest of the seed and options. A **battle** link is cancelled unless
  both sides have the same `rnd`, or both have none. Trades are not gated.
  For co-op, `ColoRun.isDead(mon)`, `ColoRun.usable(mon)`,
  `ColoRun.usableParty(list)`, `ColoRun.linkSummary()` and
  `ColoRun.linkAllowed(a, b)`. A dead mon carries `nuzDead = true`, the same
  flag `RunModes.isDead` reads, so the engine-side filters agree.
- **Spoiler log:** RUN RULES -> WRITE SPOILER LOG writes
  `colosseum_spoiler_<seed>.txt` in the save folder: every story battle's
  original and randomized species.

### Shiny odds (Colosseum)

OPTIONS (field menu OPTIONS, or F10) > TEXT & GAMEPLAY > **SHINY ODDS**: the
same dial as the other ports (DEFAULT, 1/4096 ... 1/2, ALWAYS), saved in
`colosseum_options.lua` (`shinyOdds`, 0 = DEFAULT). DEFAULT adds nothing:
no personality, flag or OT changes. Any other setting is an extra roll for the
POKéMON you can get: a Shadow POKéMON when its battle starts (it stays shiny
when snagged and after purification), the new game's two, script gifts,
COLOSSEUM+ wild POKéMON and gifts, and each co-op player's own Shadow copy.
A hit makes the personality shiny by the game's own test against the OT ids,
keeping the gender byte and the nature. The model uses the game's shiny model
or recolour, and the send-out plays the shiny sparkle
(`src/colosseum/runmodes/Shiny1.lua`, `battle/Shiny1Look.lua`,
`Shiny1Import.lua`; hook lines commented `-- shiny`).

```
python tools/run_lua_check.py tests/colosseum_shiny1_test.lua
```

### Where it lives

- `src/colosseum/runmodes/ColoNuzRules.lua`: the rules (pure).
- `src/colosseum/runmodes/ColoRandom.lua`: the picks (pure).
- `src/colosseum/runmodes/ColoRunSetup.lua` + `ColoPanel.lua`: the panels.
- `src/colosseum/runmodes/ColoRun.lua`: the seams. There are four hook lines,
  each commented `-- nuz`:
  - `field/FieldScripts.lua` installs it with the room's natives.
  - `field/FieldShop.lua` save and load carry the record.
  - `front/FrontEnd.lua` adds the panel after NEW GAME.

  Everything else is a wrap of a module function, re-checked at every battle
  start so ours stays outermost: Battle19 `doBall`/`snagged`/`applyExp`/`doItem`,
  BattleApp `new`/`writeBack`/`line` (plain-text lines), `ColosseumTables.battle`,
  Box25 `give`, FieldShop `martList`, FieldPdaScreen `rows` and ColoLink
  `eligible`/`send`/`handle`.

### Known gaps (Colosseum)

- Area names are group codes, not the place names.
- A gift that is set aside is taken out of the party after native 217 returns
  its slot. A script that then reads that slot sees the next member.
- Soul Link is not wired for Colosseum.
- The randomizer leaves abilities, types, base stats and evolutions alone.
  These would be data randomization through a journal like `RandomData`,
  which also needs the link-battle data check. The Snag List page and the
  P*DA show the disc's species for Shadow POKéMON that have not been snagged yet.
- The Colosseum front end's OPTIONS page has no RUN MODES row. The settings
  live on the P*DA's RUN RULES page.

```
python tools/run_lua_check.py tests/colosseum_nuzlocke1_test.lua
```
