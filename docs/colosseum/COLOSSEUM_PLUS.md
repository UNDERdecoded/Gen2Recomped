# COLOSSEUM+ : the plan (revision 3)

**Summary.** COLOSSEUM+ is an opt-in expansion of the native Pokemon
Colosseum port. It keeps the original story exactly as the disc runs it and
builds a much larger game around it:

* **26 chapters**: 2 prologue chapters (including a playable stretch as Wes
  inside the gang's hideout), 8 interludes slotted between the original
  story beats, and a 16-chapter post-game. The post-game includes a
  **Celebi time journey** to Orre's past and a brief glimpse of its future.
* **60 catalogued side quests**, plus a repeating purification-request
  board and a **quest journal** on the P*DA.
* An **Agate Day-Care**: EXP while away, breeding and eggs (egg data
  borrowed from the player's imported Gen 3 games if the disc lacks it).
* **Light and Radiant POKeMON**, the opposite pole of Shadow. A Shadow
  POKeMON is snagged and purified as before. After that, a long further
  bond, several times longer than the purification, raises it to **Light**
  and then to **Radiant**. Light POKeMON boost purification, and their
  ritual opens the "sealed hearts" of three Shadow legendaries. They can be
  traded and battled everywhere, including with vanilla Colosseum and the
  Gen 3 games: there they show as ordinary POKeMON, and their Light data
  comes back when they return.
* **13 new legendaries**, each at the end of a dungeon journey with puzzles
  and a boss chain. Mewtwo now has its own journey.
* About **382 of 386** species in one save. Lugia and the three Kanto birds
  stay cross-play only because they belong to XD's story. With cross-play,
  all 386.

Nothing from the game ships. The disc's models, rooms, music and text are
read at run time from the player's own imported disc, as the port does now.
COLOSSEUM+ is **built into the launcher and the core**, not a mod: a
COLOSSEUM+ mode on the Colosseum card with its own save, shipped as core
code (`src/colosseum/plus/`) plus original data in the repo and the
packages (`src/colosseum/plus/data/`). It depends on no mod API. Everything
new is original work. The foundation (mode entry, separate save, + flag
namespace, content loader, Lua scripts, overlays and + rooms, an internal
room editor) landed in COLOSSEUM+ round 1; see section 11.4.

Estimate: **about 56-82 agent rounds** after the base story reaches the
credits, or roughly 33-45 rounds at two agents per round.

Status words used below: **exists** (in the port today), **partial**,
**missing**.

> **The sequel is on hold.** `SEQUEL_PLAN.md` is kept as written. Per the
> user's decision, no sequel or XD work starts until the user rips their XD
> disc. This file is the only one these revisions edit.

---

## 0. What's new in this revision

**Revision 3.3** (COLOSSEUM+ round 7, 2026-12-16): new **section 16, Gyms,
badges and HMs** (the user's request of 2026-12-16): the Orre Gym Circuit
(8 gyms after the credits), 8 HMs in badge order, the world-gating map, the
obstacle art and data formats, and the decisions D-G1..D-G5 (16.12). The
framework and gym 1 exist (16.11).

**Revision 3.2** (COLOSSEUM+ round 4, 2026-12-15): the open-road addition is
renumbered **15** (it clashed with "12. Phased roadmap"; old anchors kept)
and carries the user's open-road decisions OR1-OR7 (fast travel or drive,
no random encounters on the bike, full network, clean remaster look,
dismount anywhere, real-clock day / night); OR-D5..D8 stay as changeable
defaults. The Blender `.glb` asset pipeline exists (15.12).

**Revision 3.1** (user decision, COLOSSEUM+ round 1): COLOSSEUM+ is **built
into the launcher and the core**, not a mod. The shipping and technical
sections (summary, 1, 2 "opting in", 11, 12 P1, 13) now say: built-in mode,
original data in the repo / packages, disc assets imported at run time.
Story content starts after the base story is finished; round 1 built only
the foundation (11.4). Everything else is unchanged.

**Revision 3** (the user's answers to revision 2, plus two additions):

| Area | Revision 2 | Revision 3 (this file) |
|---|---|---|
| Light POKeMON | a separate kind found in the wild, with a short in-battle Radiant Mode | **Redesigned**: Light is never a Shadow state. The core path is: purified POKeMON -> long bonding -> **Light** -> **Radiant** (two earned tiers). It takes several times longer than a purification, with stated rates and time spans. Wild Light POKeMON still exist in relic places. The in-battle mode is now **Light Burst** (section 7). |
| Online | Light only between COLOSSEUM+ players | **Allowed everywhere**. Vanilla and Gen 3 peers see an ordinary POKeMON, and a **Light ledger** restores the Light data when the POKeMON returns (section 7.8). |
| Prologue | proposed | **Accepted**: the playable Wes-in-Snagem prologue (P1). |
| Egg data | open question | **Accepted**: borrow egg groups and egg moves from the player's imported Gen 3 data if the disc lacks them. |
| Mewtwo | cross-play only | **Own post-game journey**: E14 The Glass Labyrinth. |
| Celebi | bonded in the Time Grove | **E10 Echoes of Orre**: Celebi takes Wes and Rui through time to Orre's green past, to its founding years, and for one glimpse of the near future. Closed time loops only (section 3.6). |
| Chapters / quests / areas | 23 / 54 / 20 | **26 / 60 / 24** (about 85-120 rooms) |
| Legendaries | 12 new | **13 new** (+ Mewtwo) |
| Dex | ~381 in-game | **~382 in-game**, 386 with cross-play; era-only species in the past |
| Roadmap | ~51-78 rounds | **~56-82 rounds** (new: time-period edit layers, era encounters, Light progression, Light ledger) |

**Revision 2** (kept): the full chapter list, side-quest catalogue, journal,
Day-Care, Light mechanic, legendary journeys, 20 areas.

---

## 1. Hard constraints (apply to every line of this plan)

1. **No game data in the repo or in any package.** No disc files, models,
   textures, text, music, scripts or maps, and no extracted tables or
   offsets copied into the + data. Anything COLOSSEUM+ takes from Colosseum is
   referenced **by name** (archive + entry, room id, song row, model id,
   message id). The port's importer resolves it at run time from the cache
   it built from the player's own disc. The same holds for Gen 3 data
   borrowed for eggs: it is read at run time from the player's own
   imported Gen 3 cache, never copied into the repo or a package.
2. **New content is original or user-made**: rooms, terrain, scripts,
   dialogue, characters, quests, cutscene direction, music (if any) and
   models. COLOSSEUM+ never re-uses the game's dialogue for new scenes.
   New and returning characters speak only original lines. Disc message
   ids are shown only where the original game would show them (an
   unchanged original scene).
3. **Narrative consistency** with the official timeline: Colosseum first,
   then Pokemon XD five years later. No optional content may contradict
   Orre's geography, the characters' arcs, Cipher's history, Shadow
   POKeMON, purification or the Snag Machine. Light POKeMON (section 7.1)
   and the time journey (section 3.6) are designed so that neither game
   ever needed to mention them.
4. **Separate save.** A COLOSSEUM+ run never writes to a vanilla Colosseum
   save, and a vanilla run never reads or writes a COLOSSEUM+ save.
5. Docs and in-game material describe the official story only at a high
   level, in our own words.

---

## 2. Vision, pillars, opting in

COLOSSEUM+ is "the same Orre, much more of it". A player of the original
recognises it beat for beat, with a prologue before it, quests all through
it, and a long journey after it.

| Pillar | Meaning | Test |
|---|---|---|
| **Never break the original** | Every main-story scene, battle and flag runs as the disc wrote it. COLOSSEUM+ adds rooms, NPC rows, quests, chapters and post-game, and never edits a main-story script. | A COLOSSEUM+ save with every optional chapter skipped reaches the credits with the same milestone flags as vanilla. |
| **Lore first** | Every new POKeMON, place, person and mechanic has an in-world reason to be in Orre in that year (or that era). | Each chapter and legendary names the lore fact it rests on. |
| **A world worth exploring** | Quests everywhere: deliveries, rescues, cells to raid, dungeons, eras to visit. | Every town has at least 4 side quests and every chapter at least 2. |
| **A fuller Pokedex** | Orre has almost no wild POKeMON, so species arrive through Cipher, people, the Day-Care, Light encounters, tournaments and the past. | Section 10. |
| **Second chances** | Missed snags come back later. | The re-snag arc (chapter E2). |
| **Light is earned** | The reward for purifying is not the end: a purified friend can grow toward Light over many hours. | Section 7. |
| **The port's own tech** | Everything runs on the same VM, natives, battle rules, models and renderer. | Systems table (section 11). |

**How a player opts in**

* **Launcher**: the Colosseum card always shows a **COLOSSEUM+** button
  (built in; enabled once the disc is imported). It opens the + slot list:
  CONTINUE / NEW GAME per slot, with pad, keyboard and touch. The NEW GAME
  options below will sit on that screen, styled like the RUN MODES screen
  (`src/runmodes`, `docs/run-modes.md`).
* **Save**: the run gets its own slot, e.g. `colosseum_plus/<slot>/`,
  holding `save.plus = { version, options, flags, quests, daycare, light,
  lightLedger, eras }`. CONTINUE shows a "+" chip. A + run that cannot
  start shows an error screen; it never falls back to a silent vanilla
  load (which would write the vanilla save).
* **NEW GAME options** (defaults in brackets):
  * PROLOGUE [on]
  * SIDE CHAPTERS [on]
  * NEW AREAS [on]
  * EXPANDED DEX [on]
  * LIGHT POKeMON [on]
  * RE-SNAG ARC [on]
  * PLUS BALANCE [off]: raises a few original fights' levels so they stay
    fair against larger parties; teams are never changed.
  * NUZLOCKE-COMPATIBLE [off]: each cell, trail, dungeon floor and era
    counts as an "area".
* **Shape**: built-in mode. Core code in `src/colosseum/plus/` and
  `src/ui/colosseum/plus/`; original data in `src/colosseum/plus/data/`
  (shipped in the repo and every package); disc assets imported at run
  time from the player's Colosseum cache (11.3). The disc file is never
  copied.

---

## 3. The chapter list

### 3.1 The original line, at a high level (our words)

A former member of a Pokemon-stealing gang turns on them. He wrecks their
hideout and takes their portable Snag Machine. In the desert he rescues a
young woman who can see the darkness in Shadow POKeMON. Together they cross
Orre: Phenac's stadium city, the mining town of Pyrite and its underground,
the elders' village of Agate with its Relic Stone, Mt. Battle, the
subterranean town of The Under, a hidden research lab, and finally Realgam
Tower, where a respected public figure is exposed as Cipher's regional
leader. The post-game opens harder challenges at the tower and on
Mt. Battle.

The port tracks this line with its own story milestones (`StoryFlags`
986..1165 plus named flags in `PROGRESS.md`). COLOSSEUM+ reads those
milestones **only as gates** and never sets or clears a main-story flag.

### 3.2 Rules every chapter follows

* A chapter starts after its gate milestone. It ends before the next
  milestone it could conflict with, or runs entirely after the credits.
* It changes only COLOSSEUM+ flags (the + namespace, section 11.4).
* Main-plot characters keep their original arcs. No chapter kills,
  recruits, unmasks or redeems one early. Returning characters get only
  original lines, in their established roles.
* New Cipher members are new characters. Original admins appear only where
  the disc already places them.
* XD-era facts stay in the future:
  * no Shadow Lugia and no Kanto legendary birds; **(lifted by the user's 2026-12-16 decision: all
    legendaries are Shadow quests, section 8; they are other individuals than the later game's)**
  * no visit to XD's island stronghold;
  * no purification chamber (XD's lab's invention);
  * Snagem survives into XD;
  * the future glimpse in E10 shows no XD event.
* Interludes are **optional**; the main story never waits for one. A
  missed interlude moves to an "after the tower" version where that makes
  sense, or else closes with a journal note.

### 3.3 Overview

| # | Chapter (original names) | When | Gate -> must close before | Main new area(s) |
|---|---|---|---|---|
| P1 | **Last Job** | before the opening | new game -> the opening scene | Snagem hideout (as it was) |
| P2 | **The Long Road** | after the opening, before Phenac | first Outskirt Stand battle -> Phenac arrival (992) | Sable Flats, Outskirt Stand trailer |
| I1 | **Dust Trail** | early Phenac | Rui joins -> Pyrite police (1020) | Phenac outskirts |
| I2 | **The Old Waterworks** | Phenac | mayor scene (2468) + stadium (1015) -> Realgam (1117) | Phenac Waterworks |
| I3 | **Rustgate** | Pyrite | Pyrite Colosseum won (1033) -> Mt. Battle (1071) | Rustgate Mine |
| I4 | **The First Glow** | Agate | first Relic Stone purification -> lab chain (1086) | Relic Hollow, Agate Day-Care |
| I5 | **Valley Echoes** | Mt. Battle | Dakim beaten (2678) -> lab chain (1086) | Mt. Battle side trails |
| I6 | **Signal at the Mesa** | The Under | Under lab chain (1101) -> Realgam (1117) | Watchtower Mesa |
| I7 | **Freight Line** | The Under | subway ride -> Realgam (1117) | Ironhollow Rail Depot, Under B4 |
| I8 | **Eve of the Tower** | before Realgam | Realgam opens (1117) -> first dome battle | all towns |
| E1 | **After the Tower** | post-game | credits | all towns |
| E2 | **Recovery Squad** | post-game | E1 | Cipher cells across Orre |
| E3 | **Snagem Regroups** | post-game | E2 part 1 | Snagem hideout (rebuilt) |
| E4 | **The Dry Season** | post-game | E2 done | Sunscar Caldera |
| E5 | **Saltwind** | post-game | E4 part 1 | Saltwind Cove + Isles, Saltwind Deep |
| E6 | **Highmesa** | post-game | E4 done | Highmesa plateau, Highmesa Spire |
| E7 | **The Golem Vaults** | post-game | E3 done | three vaults |
| E8 | **Star Watch** | post-game | E6 part 1 | Mesa Observatory, Starfall Basin |
| E9 | **Relic Depths** | post-game | 3 sealed legendaries purified | Relic Depths (upper), Time Grove |
| E10 | **Echoes of Orre** | post-game | E9 (the Time Grove reached) | Green Age valley, Founding-era Phenac / Pyrite, the future ridge |
| E11 | **The Deepest Light** | post-game | E10 done | Relic Depths (lower) |
| E12 | **Summit and Cups** | post-game | credits (tiers unlock later) | Mt. Battle Summit, Realgam Cups |
| E13 | **The Collector** | post-game | E2-E8 major beats **+ E17 done** (UMBRAL r3: THANE's SHIPPING LEDGER is the lead - `e17.done` / `e17.ledger`) | the Collector's sand-crawler |
| E14 | **The Glass Labyrinth** | post-game | E13 done | Glass Labyrinth |
| E15 | **Foreshadow** | post-game | E13 done | Saltwind lighthouse (a hint only) |
| E16 | **Orre Survey** | post-game, open-ended | credits | everywhere |
| E17 | **The Umbral Works** (UMBRAL r1, 2026-12-18; MAIN; played between E8 and E13 - numbered last so no chapter moves) | post-game | credits + E2 done + 1 RADIANT and 2 more LIGHT POKeMON (party or PC) -> before E13 (it feeds E13) | The Umbral Works under the Cipher Lab's mesa (3 floors, 8 rooms; section 21) |

Counts: **2 prologue + 8 interludes + 17 post-game = 27 chapters** (E17 added by UMBRAL r1; it plays between E8 and E13, see 21.1).

### 3.4 Prologue and interludes

Each chapter lists: **Main quest**, **Side quests** (ids from section 4),
**Areas**, **Characters**, and **Rewards / POKeMON**.

**P1 Last Job** (accepted: playable as Wes inside Snagem)
* *Lore*: Wes already distrusts the gang when the original opens. P1 shows
  a few days of that and ends exactly where the disc's opening begins, so
  nothing in the original changes.
* **Main quest**: the gang's boss sends Wes on one last "collection". Wes
  goes, sees what it means for the POKeMON, fails the job on purpose, and
  returns to the hideout. The disc's opening follows.
* **Side**: SQ01, SQ02.
* **Areas**: the disc's hideout rooms in their state before the opening
  (an edit layer: props, NPC rows and lights by reference), plus a new
  canyon road.
* **Characters**: **Jory** (original), a young gang member who looks up to
  Wes. He returns in E3.
* **Rewards / POKeMON**: none kept (the party is the opening's Espeon and
  Umbreon). P1 unlocks a journal page and a bike paint.
* *As built (PLUS r17, 2026-12-18; 16.22)*: an OPT-IN start - a COLOSSEUM+ NEW GAME's start row "PROLOGUE: LAST JOB"
  (beside "THE OPENING"); a vanilla run, THE OPENING start and every + CONTINUE of a save past the opening never run it.
  The name entry comes first; the field then opens the prologue's first room instead of the opening's (only the start
  ROOM of a fresh new game changes; the new game's own bag / floor / party are the game's) and the opening movie waits.
  No save is made while it runs. Its last beat (Wes reaching for the SNAG MACHINE) hands over to the game's OWN opening:
  the + state is written (`p1.state` = "done", the P1 / SQ01 / SQ02 flags, the journal), the prologue's field is closed
  without a save, the slot's run files go (the player's name and settings stay), and the front end plays the opening
  movie and starts the story with its own NEW GAME - a fresh field, so the opening's flags, party, bag and first room are
  a vanilla new game's (proved by a state dump against a + NEW GAME with THE OPENING, 16.22). Quitting in the middle
  plays the prologue again from its start next time (it is short and keeps nothing).
  Rooms: the disc's hideout BY REFERENCE (`plus:p1_bunks` = S2_building_1F_2, `plus:p1_lounge` = S2_building_2F_2 - its
  lounge, `plus:p1_yard` = S2_out_2) with the "before" layer (the gang living there: JORY, GONZAP at his desk, the cook,
  hands, CASK and the caged MARILL, BRISK at the gate, bunks, locker, lamps, the truck; the floor's own swing doors stand
  open - `discDoors`, the game's door rows / props / collision objects by reference) plus ONE new room, `plus:p1_canyon`
  THE CANYON ROAD (Pyrite's red rock, worn dirt road, two spurs, OSKER's homestead: hut, pen, water tank, the old well,
  bushes). The disc's own opening rooms (S2_hallway_1, S2_snatchroom_1, S2_bossroom_1, S2_out_1 / 3) carry no collision
  and cannot be walked: not used. Story beats: JORY wakes Wes -> GONZAP's "collection" (the homestead's water-finding
  ZIGZAGOON) -> BRISK rides along -> the homestead: MIRA, OLD OSKER, the choice (reach for it / don't - either way Wes
  sends it down the old well) -> BRISK does not buy it (a battle; lost or won, the story goes on) -> GONZAP sends Wes away
  -> JORY's whisper: the new portable SNAG MACHINE in a crate behind the boss's desk -> Wes reaches for it -> the opening.
  No first snag (3.4 asks none). Trainers: three gang hands (optional sparring, Lv 18-21), BRISK (22-23). SQ01 / SQ02
  built. The BIKE PAINT unlock is recorded (+ var `p1.paint` = "snagem_red"); drawing it on the journey bike is not built
  (the disc rider model has no tint path yet).

**P2 The Long Road**
* **Main quest**: a sandstorm closes the road to Phenac. Wes digs out the
  stranded drivers, crosses Sable Flats to a relay hut, and meets the
  courier **Corra Vell**.
* **Side**: SQ03-SQ06.
* **Areas**: Sable Flats (outdoor + 2 huts), Outskirt Stand trailer.
* **Characters**: Corra Vell (courier); **Pell** (rancher).
* **Rewards / POKeMON**: a first wild-trail encounter (Zigzagoon or
  Sandshrew), 2 Poke Balls, a trail map, and the journal.
* *As built (PLUS r17, 2026-12-18; 16.22)*: main quest `p2` (gate: disc flag 986, the first Stand battle; optional,
  open after Phenac too). ROAD WARDEN TESS at the Stand's road out (`overlays/S1_out_p2`) has closed R1 -> the SABLE
  DRIFT on R1 (z ~2500, west of the road): a convoy half buried - HALE's truck, NESS's van, TOMAS's water cart - while
  the WEATHER system's sandstorm blows over that stretch until the lead truck is dug out -> dig (walk up + YES) -> the
  SABLE FLATS RELAY HUT (ROAD's keeper stop; the hut itself, generator, radio mast, water tank, lamps, bench, fence and
  CORRA's cart are new here) -> CORRA VELL (her first meeting; I1's "I'm CORRA" line still introduces her again - a
  LEGENDS line to adjust if wanted) -> the OLD WILD TRAIL behind the hut: the first wild-trail encounter (ZIGZAGOON or
  SANDSHREW, Lv 14-16) -> CORRA's 2 POKe BALLS. All placed by `prologue/P2Road` (a content pass over the loaded R1 room,
  road units, ground heights read from the terrain, two new flats). Trainers: DRIFT RIDER JUNO (sight), SAND HIKER OREN.
  No + Shadow (10.6 has none). The rancher is BRIGG: PELL's name already belongs to the HM05 surveyor (PLUS r11).
  Side: SQ03 Dig Them Out (the van + the cart -> POTION x3), SQ04 Relay Hut Fuel (the generator, HALE's fuel can ->
  the radio back, a NUGGET), SQ05 Brigg's Fence (three posts on the ranch flats -> ZIGZAGOON or SANDSHREW Lv 15), SQ06
  Trail Marks (three old drivers' cairns along R1 -> the TRAIL MAP, + flag `sq06.done`).

**I1 Dust Trail**
* **Main quest**: Corra's crate of POKeMON Eggs is stolen by a Cipher peon.
  Wes and Rui track him across the Phenac outskirts and recover two eggs.
  The third returns in E2.
* **Side**: SQ07-SQ11.
* **Areas**: Phenac outskirts trail, a peon's camp.
* **Characters**: Corra; **Dace** (comic Cipher peon, recurring).
* **Rewards / POKeMON**: 2 Eggs (Azurill, Pichu); Shadow Houndour.

**I2 The Old Waterworks**
* *Lore*: Phenac is a water city in the desert, so its water has to come
  from somewhere.
* **Main quest**: the fountains run dry. A Cipher cell below the city is
  draining the pumps' power for a transfer machine. Wes and the engineer
  **Ilka** restart three pumps (a puzzle) and beat the cell boss, who
  escapes. The mayor's reveal stays in the main story. On the oldest pump
  Ilka points out a strange maker's mark nobody can explain; E10 closes
  that loop.
* **Side**: SQ12-SQ16.
* **Areas**: Phenac Waterworks (5 rooms), stadium side wing.
* **Characters**: **Ilka** (tag partner in one scripted double).
* **Rewards / POKeMON**: Shadow Electrike and Shadow Magnemite; rescued
  Psyduck and Lotad; a Water Stone.

**I3 Rustgate**
* **Main quest**: POKeMON vanish from Pyrite before they reach The Under.
  Duking's people point to the abandoned Rustgate Mine, which holds a
  holding cell, a mine-cart ride, and the cell boss **Brask**, who escapes.
* **Side**: SQ17-SQ23.
* **Areas**: Rustgate Mine (7 rooms), Pyrite back alleys.
* **Characters**: Brask (recurring); **Mara Quill** (retired miner).
* **Rewards / POKeMON**: Shadow Trapinch, Baltoy, Skarmory; rescued Geodude,
  Numel.

**I4 The First Glow**
* *Lore*: Agate guards the Relic Stone. This chapter introduces Light
  (section 7).
* **Main quest**:
  * After Wes's first purification, Rui sees a **warm gold** shimmer on the
    newly purified POKeMON for a moment. The elder-archivist **Sefa**
    explains the old idea: a heart that has been reopened can, with long
    care, grow brighter than an ordinary one.
  * The elders open **Relic Hollow** under the stone. Its trial ends at
    the **Relic Circle**, where a wild, naturally Light Natu chooses to
    join.
  * The Glow gauge appears on every purified POKeMON from now on.
  * An archive page mentions a "traveller in a long coat with a girl who
    saw hearts", from long ago. E10 closes that loop.
  * *As built (LIGHT r2, 2026-12-18)*: the gate is the first purification at the stone (+ flag `light.first_purify`);
    Sefa waits on the stone's dais; the way down is a carved slab between two standing stones at the dais's north rim.
    The Hollow is four rooms (HOLLOW STAIR with Sefa's verse, ROOT GALLERY, ECHO HALL with the three stones to wake in
    the verse's order SUN / HEART / BIRD and the carving of the traveller and the girl, RELIC CIRCLE); the Natu is met in
    a BOND battle (7.4); the chapter's end beat is Sefa's lesson at the Circle, which sets `light.unlocked` (Glow starts
    for every POKeMON, R2) and opens the Circle's stones (the Radiant trial, the Light ritual, the IRIDESCENT "PRISM",
    the Light-move teaching).
* **Side**: SQ24-SQ29, SQ57 (First Light: guiding your first purified
  POKeMON toward Light; a long-running quest). *Built (LIGHT r2)*: SQ24 Elder's Tea (ELDER MAUDE at the stone; the
  Root Gallery's spring), SQ26 Healing Herbs (LIO; three GLOWCAP patches), SQ27 Grandmother's Wish (GRANDMOTHER WYNNE at
  the Relic Cave's mouth; show a purified POKeMON -> her ABRA), SQ28 Archive Gaps (ODA; three lost pages -> the Light
  lore and Glow), SQ57 (ribbons at the first LIGHT / RADIANT / IRIDESCENT POKeMON). *Built (LIGHT r3, 7.11)*: SQ25 Fence for the
  Yard (CARPENTER BRAM; three SOUND PLANKS -> the Day-Care's second pen early) and SQ29 Night Glow (LAMPLIGHTER NOOR; four
  NIGHTBLOOMS at night -> the LIGHT TRAIL MAP); the elders' board's LIGHT REQUESTS.
* **Areas**: Relic Hollow (4 rooms), Agate Day-Care (interior + yard).
* **Characters**: **Orwin and Della** (Day-Care keepers); **Sefa**; (LIGHT r2) Lio, Oda, Elder Maude, Grandmother Wynne;
  Cipher peon Vante (a 3.7 re-issue holder), a ruin maniac, a scholar and a relic hunter in the Hollow.
* **Rewards / POKeMON**: Light Natu (wild, bonded); Day-Care opens; Abra,
  Ralts (rescued).

**I5 Valley Echoes**
* **Main quest**: a hermit asks for help mapping Mt. Battle's old side
  trails. Three trail battles end in a second wild Light bonding (Light
  Phanpy) and a vista toward Highmesa.
* **Side**: SQ30-SQ33.
* **Areas**: Mt. Battle side trails (2 outdoor).
* **Characters**: **Old Tobin** (hermit tracker).
* **Rewards / POKeMON**: Light Phanpy; Taillow and Swablu trails; Protein x2.

**I6 Signal at the Mesa**
* **Main quest**: a desert relay mast carries Cipher's coded messages. Wes
  climbs the mast tower (a power-junction puzzle), beats the signals
  officer **Sable**, and cuts a Shadow supply line.
* **Side**: SQ34-SQ37.
* **Areas**: Watchtower Mesa (4 rooms + roof).
* **Characters**: Sable, who becomes an informant afterwards.
* **Rewards / POKeMON**: Shadow Porygon, Voltorb, Absol; the observatory key
  (used in E8).

**I7 Freight Line**
* **Main quest**: a Cipher officer moves Shadow POKeMON out by freight train
  from a disused depot. Wes boards, fights through the cars, and stops the
  train.
* **Side**: SQ38-SQ41.
* **Areas**: Ironhollow Rail Depot (4 rooms), Under B4, train cars (the
  disc's train-ride event rooms reused).
* **Characters**: **Old Hennick** (caretaker); **Vesk** (Cipher officer,
  escapes).
* **Rewards / POKeMON**: Shadow Sableye, Mawile, Grimer; fast travel on the
  freight line.

**I8 Eve of the Tower**
* **Main quest**: no forced quest. Each town has a farewell scene, and the
  journal lists every unfinished quest. The chapter ends when the first
  dome battle starts.
* **Side**: SQ42-SQ43.
* **Rewards / POKeMON**: Rare Candy x2; a Light trail hint.

### 3.5 Post-game

**E1 After the Tower**
* **Main quest**: Orre reacts to Cipher's fall. Sable sends a mail: the
  survivors are collecting every Shadow POKeMON Wes missed.
* **Side**: SQ44.
* **Rewards**: the journal's post-game tab; the Day-Care's second pen.
* *As built (POSTGAME r1, 2026-12-18)*: quest `e1` (MAIN, gate `{ credits = true }`), giver SABLE (I6's signals officer turned
  informant, char 113; his lines never assume I6 was played). Beats: SABLE's MAIL "Not all of it fell" arrives after the credits
  (PlusMail); at the OUTSKIRT STAND the diner RADIO (a walk-in trigger, `e1.radio`) and RUI's reaction; SABLE by the new pump shed:
  the RECOVERY SQUAD, BRASK, his real count of Wes's missing + Shadows (`p.pgMissing`, plus/postgame/Recovery), ULTRA BALL x5,
  `e1.done`. Not built: SQ44, the Day-Care's second pen as an E1 reward (the pen exists through LIGHT r3's SQ25), a separate
  journal tab (the journal's MAIN tab carries E1 / E2).

**E2 Recovery Squad**
* **Main quest**: 8 hidden cells, revealed one by one by Sable's intel and
  led by Brask. Every missed Shadow returns here (3.7), plus the third egg
  from I1.
* **Side**: SQ45-SQ47.
* **Areas**: 8 small cells (disc kits).
* **Rewards / POKeMON**: missed Shadows; post-game Shadows (Dratini, Bagon,
  Beldum lines, Scyther, Heracross, Pinsir).
* *As built (POSTGAME r1, 2026-12-18)*: quest `e2` (MAIN, gate `e1.done`, giver SABLE; 10 steps: the ask, eight cells, the end).
  BRASK's eight CELLS (4 town buildings + 4 road mouths: R5 x2, R2, R1), each a compact hall (`plus:e2_*`, disc materials and pieces by reference, dressed dense by
  plus/postgame/CellKit: wall clusters, floor islands, wall lamps + light pools, wear, dust) with ONE layout - the door + the
  squad's FIRST-AID KIT, a CELL HAND (sight), the PUZZLE in the gap of the low cage-block rail, the CELL BOSS, the cage (its
  POKeMON as the disc model until freed) + the LEDGER desk (the next cell, a reward):

  | # | Cell | Way in | Puzzle | Hand / boss (Shadow) |
  |---|---|---|---|---|
  | 1 | THE FUEL CELLAR | Outskirt Stand: a pump shed between the old tanks (S1_out_e2) | STEEL plates the sump pit | LIDA / RUSK (SCYTHER sh77) |
  | 2 | THE COLD STORE | Pyrite's north yard: the old ice house (M2_out_e2) | FIRE melts the chillers' ice wall | NOLA / VOSS (DRATINI sh20) |
  | 3 | THE ROOT CELLAR | R5 just out of Agate: a root arch (road mouth) | PSYCHIC lifts the fallen slabs | FERN / HOLLE (HERACROSS sh78) |
  | 4 | THE QUARRY HUT | R5 below Mt. Battle: a rock-arch adit (road mouth) | ROCK shoulders the rockfall | TOBE / GARNET (BAGON sh21) |
  | 5 | THE PUMP ROOM | Pyrite's north yard: the old sump house over the Under's drains (M2_out_e2c5; the Under's own plaza had no free, reachable spot) | the SUMP VALVES + pump (inlet SHUT, drain OPEN) | IRA / MOTT (SHELGON sh79; 2 recovery slots) |
  | 6 | THE ROAD DEPOT | R2 just out of Pyrite: a crew depot door in the bank (road mouth; Phenac had no free, reachable spot, and the harness could not DRIVE R8) | ELECTRIC starts the shutter generator | WYN / ESKER (BELDUM sh22) |
  | 7 | DACE's SCRAP SHACK | R1 just outside Phenac: a scrap door (road mouth) | DARK swallows the shadow tarp | SKIV / DACE (METANG sh80; the THIRD EGG: TOGEPI) |
  | 8 | BRASK's PIT | the Cipher Lab's mesa, north apron (D1_out_e2) | the SQUAD CODE 4-7-2 (one digit in each ledger of cells 3 / 5 / 7; RUI repeats it on a wrong try) | ROLF / BRASK (SCIZOR sh23; a double, 2 recovery slots; escapes through a floor hatch) |

  Cells open one after another (`e2.asked`, then `e2.c<n-1>`); SABLE's mail confirms each next place (7 mails). Cell 4's ledger
  sets `e2.part1` (**E3 SNAGEM REGROUPS' gate**: it names Snagem's hideout lit again). THE END: SABLE outside BRASK's pit on the
  mesa - his remaining count, the three LEADS (THE WORKS = E17's pump house east of the gate, SNAGEM = E3, the failing wells =
  E4), RARE CANDY x2, **`e2.done`** (E17 and E4 read it). The RECOVERY rule: every cell boss carries
  `reissue = { slots, chapter = "E2", recover = true }` - the 3.7 rows still owed AND the gone ones (re-issued, knocked out
  again) come back in front of his team, cell after cell, until snagged - and, E2 being the catch-all, a Shadow of an EARLIER
  E2 cell knocked out there comes back with a later cell boss too (plus/postgame/Recovery; one hook line in
  PlusShadow.reissueExpand). The disc's own 48 Shadows (and the three beasts' set pieces) are NOT fielded here: the + battle path
  only carries + roster ids (an open item: a disc-Shadow re-issue needs the disc's met / snagged state through Shadow22Import).
  Road mouths: plus/postgame/CellKit.applyMarks (legends/LegendRoad's roadMark per cell, on the road's +x side) with their way-back
  entries RESERVED at the end of R1's / R5's lists (one hook line in legends/LegendEntries). Not built: SQ45-SQ47.

**E3 Snagem Regroups**
* *Lore*: in XD the gang is active again, so COLOSSEUM+ must leave it alive.
* **Main quest**: the hideout is being rebuilt. Jory (P1) is inside and
  wants out. Wes frees him and pushes the gang back, but cannot finish
  them.
* **Side**: SQ48-SQ49.
* **Areas**: Snagem hideout, rebuilt state (5 rooms).
* **Rewards / POKeMON**: the gang's ledger (leads to E7); Shadow Larvitar.

**E4 The Dry Season**
* **Main quest**: wells fail across Orre. A remnant engineer, **Dr.
  Kessit**, has made a sleeping **Groudon** under a volcanic caldera into a
  Shadow to bake the land and sell the water. Wes crosses Sunscar Caldera
  (heat vents, lava timing), beats three lieutenants and Kessit, and snags
  **Shadow Groudon**. Its heart is **sealed** (7.7).
* **Side**: SQ50-SQ52.
* **Areas**: Sunscar Caldera (6 rooms).
* **Rewards / POKeMON**: Shadow Groudon; Shadow Torkoal, Slugma.

**E5 Saltwind**
* **Main quest**: off Orre's west coast, a great Light presence stirs in
  answer to the drought. Wes reaches the fishing hamlet Saltwind Cove (not
  XD's port city) and the Saltwind Isles. There he bonds **Latias** and
  **Latios** (both in one save) in two Light trials. Then he dives
  **Saltwind Deep**, a tide-timing sea cave, where **Light Kyogre** waits
  to be bonded.
* **Side**: SQ53, plus the Cove's quests.
* **Areas**: Saltwind Cove (3), Saltwind Isles (3), Saltwind Deep (5).
* **Rewards / POKeMON**: Light Latias, Light Latios, Light Kyogre; Feebas
  quest; Corphish, Wingull, Clamperl, Spheal.

**E6 Highmesa**
* **Main quest**: the nomad trainers' plateau north of Agate. The three
  elders test Wes (a battle, a Light trial, a wind-cave puzzle). He then
  climbs **Highmesa Spire** (6 floors of wind currents). At the top is
  **Light Rayquaza**. It can be bonded only after Groudon is purified and
  Kyogre bonded.
* **Areas**: Highmesa plateau (3), Highmesa Spire (6).
* **Characters**: the **Three Elders of the Wind**.
* **Rewards / POKeMON**: Light Rayquaza; Altaria line, Tropius; the Ice
  Vault entry.

**E7 The Golem Vaults**
* **Main quest**: the gang's ledger records three vaults the gang once
  robbed, each sealed by a glyph puzzle in an original symbol script.
  **Regirock** waits under Sable Flats and **Regice** in Highmesa's cold
  caves. **Registeel** was already taken: the remnant made it a Shadow and
  keeps it in Rustgate's deep lab. Its heart is sealed.
* **Areas**: Rock Vault (3), Ice Vault (3), Rustgate Deep Lab (4).
* **Rewards / POKeMON**: Regirock, Regice (normal battles); Shadow
  Registeel.

**E8 Star Watch**
* **Main quest**: the Mesa observatory tracks a meteor shower. On an event
  night, **Light Jirachi** is bonded there. The fragment that falls in
  **Starfall Basin** carries a strange POKeMON. The remnant's signals team
  captures it and makes it **Shadow Deoxys** (sealed heart). Two bosses
  stand in the way: Sable's former commander, then Vesk.
* **Areas**: Mesa Observatory (2), Starfall Basin (3).
* **Rewards / POKeMON**: Light Jirachi, Shadow Deoxys; Lunatone, Solrock.

**E9 Relic Depths**
* **Main quest**: once the three sealed hearts (Groudon, Registeel, Deoxys)
  are opened by Light purification, the Relic Stone shows a way down. The
  upper Depths hold shifting rooms and light-beam puzzles carried by Light
  POKeMON. At the halfway point lies the **Time Grove**, where **Celebi**
  appears and E10 begins.
* **Areas**: Relic Depths upper (3), Time Grove (2).
* **Rewards / POKeMON**: Misdreavus, Shuppet, Duskull, Chimecho (Light
  trails).
* **As built (LIGHT r4, 7.12)**: the upper Depths' three rooms - the SEALED
  STAIR (the hearts' carvings, the keepers' warning), the BEAM HALL (mirror
  stones that turn only for a LIGHT lead, a prism for an IRIDESCENT one), the
  SHIFTING HALL (a RADIANT lead sees the way) - reached down the RELIC
  CIRCLE's opened drum; the Time Grove's door closes the chapter for now.

**E10 Echoes of Orre** (the Celebi time journey; section 3.6)
* **Main quest**: Celebi carries Wes and Rui to the Green Age, to the
  Founding years, and for a moment into the near future. They return to
  the Time Grove, where Celebi bonds.
* **Side**: SQ58-SQ60.
* **Areas**: Green Age valley (4), Founding-era Phenac and Pyrite (3), the
  future ridge (1).
* **Rewards / POKeMON**: **Light Celebi**; era-only encounters (section 10).

**E11 The Deepest Light**
* **Main quest**: below the Time Grove, the lower Depths. Wes needs a
  Radiant POKeMON to carry the light through. At the bottom waits **Light
  Mew**, the oldest Light presence in Orre. Afterwards the elders seal
  the Light archive (7.1).
* **Areas**: Relic Depths lower (3).
* **Rewards / POKeMON**: Light Mew.

**E12 Summit and Cups**
* **Main quest**: tournament tiers through the post-game: Mt. Battle Summit
  and the Realgam Cups, run by **Nine Tournament Masters**.
* **Side**: SQ45, SQ46.
* **Areas**: Mt. Battle Summit (3).
* **Rewards / POKeMON**: prizes (Aerodactyl, Lapras, Eevee); the Fossil
  Reviver.

**E13 The Collector**
* **Gate** (UMBRAL r3): E2-E8 major beats **+ E17 done** - DIRECTOR THANE escaped the Umbral Works down its shipping
  chute with the SHIPPING LEDGER (flags `e17.done`, `e17.ledger`); the ledger names the crawler, and the prototype master
  tank's empty cradle in his chamber reads CONSIGNEE: THE COLLECTOR.
* **Main quest**: the remnant's leader, **the Collector** (Cipher
  admin-rank, original), runs it from a desert sand-crawler fortress. Vesk
  and Brask fight one last time. The Collector is beaten but escapes,
  leaving room for XD's Cipher. In the crawler's vault Wes finds an
  empty, shattered containment tank. That leads to E14.
* **Areas**: the sand-crawler (6).
* **Rewards**: a Master Ball; an outfit.

**E14 The Glass Labyrinth** (Mewtwo)
* *Lore*: Mewtwo comes from far away in Kanto, so it needs a reason to be
  in Orre. The Collector bought it from an overseas black market and tried
  to make it a Shadow. The process failed against its will. When the
  crawler fell, it broke out and fled into the deep desert.
* **Main quest**: in a stretch of desert where lightning has fused the sand
  into glass, Mewtwo's power has raised a **Glass Labyrinth**. Its rooms
  bend and repeat (psychic mirror puzzles). The Collector's **retrieval
  team** is hunting it: three bosses, a tracker, a psychic and their
  captain. At the centre, Mewtwo trusts no one. Only a trainer who brings a
  **Radiant POKeMON** is given a fair battle; then Mewtwo is caught
  normally. It is never a Shadow.
* **Side**: SQ55, SQ56.
* **Areas**: Glass Labyrinth (5).
* **Rewards / POKeMON**: Mewtwo (normal).

**E15 Foreshadow**
* **Main quest**: a short epilogue at the Saltwind lighthouse: a storm at
  sea and rumours of a Shadow "that cannot be opened". There is nothing to
  fight or catch, and no XD event is shown.

**E16 Orre Survey**
* **Main quest**: the Phenac historian **Linde** runs an open-ended survey
  of species seen and owned, quests done, POKeMON purified, and Light and
  Radiant reached. Ribbons mark milestones.
* **Side**: SQ54.
* **Rewards**: the **Survey Lens** (an original item that raises shiny odds
  for eggs and trails); ribbons.

**E17 The Umbral Works** (UMBRAL r1, 2026-12-18; user request: "an enemy's dark laboratory with tanks of darkness
that they're pumping into the Pokemon in tubes that the player has to take over ... requires the use of radiant Pokemon
and light Pokemon ... multiple rooms and puzzles and enemies that have shadow Pokemon ... a difficult area and part of a
main quest"; full design in **section 21**)
* *Lore*: the Cipher remnant (the Collector's people) has reopened the sealed sub-levels under the Cipher Lab's mesa as
  THE UMBRAL WORKS. Its chemists distil DARKNESS CONCENTRATE from the residue of the old Shadow machines, keep it in
  glass TANKS and pump it through TUBES into captive POKeMON in PODS - Shadow POKeMON made in weeks instead of a year,
  for the Collector. Darkness made thick yields only to LIGHT: the Works can be taken only with LIGHT and RADIANT
  POKeMON (section 7).
* **Main quest** (MAIN, 3 floors): TAMSIN ROE, a junior distiller who walked out, waits at the WATER BOARD pump house
  that hides the Works' freight lift. Wes goes down and TAKES THE SYSTEM OVER floor by floor: B1 (intake bay, tank farm,
  pump hall - the UMBRAL SEAL, the VALVE ROUTING, the RADIANT PURGE, ADMIN HARROW, the pumps reversed), B2 (the TUBE WARD,
  the DARK SETTLING GALLERIES that only a Light lead can see through, the guarded CONTROL ROOM), B3 (the CONTAINMENT
  CORE, where a RADIANT and a LIGHT POKeMON together flood the master tank with light, and DIRECTOR THANE's chamber).
  Thane escapes with the shipping ledger: the Collector's sand-crawler and its CONTAINMENT TANK (E13's vault) were fed
  from here.
* **Side**: SQ61-SQ63 (21.8).
* **Areas**: the Umbral Works (8 rooms on 3 floors + the pump house on the mesa; section 9 #37).
* **Characters**: **TAMSIN ROE** (ally), **ADMIN HARROW** (B1), **ADMIN LISETTE GRAYE** (B2), **DIRECTOR MORIKO THANE**
  (B3, escapes), works hands, distillers.
* **Rewards / POKeMON** (as built, UMBRAL r1-r3): the freed captives (EEVEE stays, B1; the core's VULPIX / MARILL /
  SNUBBULL go home - SQ62), the UMBRAL LENS (key item, B2), TM22 SOLARBEAM, FULL RESTOREs, the ASSAY VAULT's LANSAT + STARF
  BERRY (IRIDESCENT only), RARE CANDY x3 + PP MAX at the end; 23 + Shadows (10.6, sh47-sh63 + sh66-sh71).

### 3.6 E10 Echoes of Orre: the Celebi time journey

**Trigger**
* In the Time Grove, Celebi appears once three conditions hold: E9 is
  done, Rui is with Wes, and the party holds at least one **Light or
  Radiant POKeMON**.
* A Light POKeMON's glow lets Celebi "see" the trainer. With a Radiant one
  in the party, Celebi also opens the Founding era on the first trip;
  otherwise that era opens on a second visit.
* A green flash (a new particle effect plus the disc's white-fade path)
  carries Wes and Rui away.

**Era 1: the Green Age** (thousands of years ago)
* *Setting*: Orre before the desert, a river valley where Agate now stands.
  It is green, with wild POKeMON everywhere and a small community of
  caretakers.
* *Story*: a great POKeMON's heart has closed in grief after a flood. This
  is a natural closing, not Cipher's work, but it shows the same darkness
  Rui knows. The caretakers have no way to reopen it. Wes and Rui help them
  raise a standing stone at the spot where a **Radiant** POKeMON's light
  is strongest. The stone holds that light. Together they perform the
  **first purification**.
* *Payoff*: this is how the Relic Stone began, and why Light and the Relic
  belong together.
* *Quests*:
  * SQ58 The Caretakers' Request (PUR): help purify the grieving
    POKeMON at the new stone.
  * SQ60 Seeds for Tomorrow (COL): carry seeds Celebi chooses; they
    become the Time Grove of the present.
  * Era battles against caretaker trainers (original teams of era
    species).
* *POKeMON*: era-only wild encounters and bond encounters (section 10.3,
  "Green Age"): grassland and river species that are rare or absent in the
  present-day desert.
* *Rooms*: the disc's Agate village and Relic Stone shrine rooms, with a
  **"past" edit layer** (village buildings hidden, a new river and forest
  terrain, a greener material tint, a new sky colour, era NPC rows), plus
  two new forest rooms.

**Era 2: the Founding** (about sixty years ago)
* *Setting*: Phenac being built around its oasis, and Pyrite's first mine
  shaft opening.
* *Story*: the young engineer laying Phenac's first pumps (Ilka's
  grandparent, original) is stuck. Wes fixes the valve and, at the
  engineer's request, leaves his own mark on the pump. That is the
  unexplained mark from I2.
* *Quests*: SQ59 Pump Signature (DEL). The first Pyrite mine boss (an
  original rough-and-tumble trainer); ranch battles.
* *POKeMON*: ranch and frontier species (section 10.3, "Founding").
* *Rooms*: the disc's Phenac outdoor room and Pyrite's cave entry with a
  "past" layer (unbuilt plazas, scaffolding, older signage), plus one new
  ranch room.
* *Not shown*: Cipher's founding era. XD reveals Cipher's origins, so
  COLOSSEUM+ does not depict them, in order not to contradict that game.

**Era 3: the near-future glimpse** (a few years ahead)
* Celebi's flash slips once. For one scene, Wes and Rui stand on a dark
  ridge and see:
  * new lights near the coast, where a research building now stands;
  * a huge storm turning over the sea.

  Nobody is met, nothing can be touched, and no line of dialogue names a
  person or event. Celebi pulls them back at once ("not yet").
* This hints at XD without showing or changing it.
* *Rooms*: one new ridge room (terrain + skybox).

**Return**
* Celebi brings Wes and Rui back to the Time Grove a moment after they
  left, then offers its bond (a bond encounter, 7.4). Light Celebi joins.

**Consequences: closed loops only**
* Everything Wes does in the past is something the present already
  contains:
  * the Relic Stone;
  * the Agate legend of the "traveller in a long coat" (the I4 archive
    page);
  * the pump mark (I2);
  * the Time Grove (SQ60).
* Nothing in a main-story room changes, and no canon character is met in
  the past.
* **What comes back**: Light Celebi, era POKeMON that chose to come
  (bonded or caught; lore: Celebi lets only willing POKeMON pass), and
  journal pages.
* **Revisits**: after E10, Celebi can take Wes back to the Green Age and
  the Founding once per in-game day for era encounters and rematches.
  There is no return to the future.

### 3.7 Missed snags (the re-snag rules)

* The port already records each Shadow row's met / snagged state
  (`Shadow22Import`).
* A Shadow POKeMON knocked out instead of snagged returns **once** in a
  later interlude cell, about 5 levels higher. Anything still missing at
  the credits joins **E2**.
* The three beasts return only in E2, each at the end of its own cell with
  a set-piece battle.
* A Shadow that was snagged and later traded or released never respawns.
* **Shared rows (LEGENDS r9): one Shadow, one POKeMON.** A roster row may stand in more than one holder's team
  (sh01 HOUNDOUR / sh02 TRAPINCH: DACE at I1's camp and ROAD's Wash Depot on R2). The first battle decides: snagged
  there, it is Wes's; knocked out there, it is owed to the re-issue above - every OTHER ordinary holder leaves it out of
  his team from then on (`PlusShadow.dropShared`; a team never goes empty, legendary rows keep their quests' scripts,
  re-issued rows are not dropped). Tests: `colosseum_legends9_test`.
* New Shadow rows (ids above the disc's 48) and re-issue rows (pointing at
  a disc Shadow id) use flags in the + namespace.

---

## 4. Side-quest catalogue

Types: **DEL** delivery, **RES** rescue, **INV** investigation, **TRN**
trainer challenge, **COL** collection, **PUR** purification request,
**NPC** NPC story. Rewards are illustrative and get set during balancing.

| ID | Quest (original) | Type | Chapter | Where | Reward |
|---|---|---|---|---|---|
| SQ01 | Bunk Inspection | NPC | P1 | hideout | Jory's trust (E3) |
| SQ02 | The Quiet Cage | RES | P1 | hideout | journal lore |
| SQ03 | Dig Them Out | RES | P2 | Sable Flats | Potion x3 |
| SQ04 | Relay Hut Fuel | DEL | P2 | Sable Flats -> hut | money |
| SQ05 | Pell's Fence | COL | P2 | ranch | Zigzagoon or Sandshrew |
| SQ06 | Trail Marks | COL | P2 | Sable Flats | trail map |
| SQ07 | Courier's Errand | DEL | I1 | Outskirt Stand -> Phenac | Corra's route |
| SQ08 | The Busker's Tune | NPC | I1 | Phenac | TM |
| SQ09 | Lost Purse | INV | I1 | Phenac | coupons |
| SQ10 | Dace Again | TRN | I1 | Phenac outskirts | Soothe Bell |
| SQ11 | Second Egg | RES | I1 | peon camp | Egg |
| SQ12 | Pump Codes | INV | I2 | Waterworks | pump key |
| SQ13 | Ilka's Brother | NPC | I2 | Phenac | trade: Wingull |
| SQ14 | Fountain Coins | COL | I2 | Phenac | EXP-boost item |
| SQ15 | Exhibition Night | TRN | I2 | stadium wing | coupons, TM |
| SQ16 | Pipe Dreams | RES | I2 | Waterworks | Lotad |
| SQ17 | Miner's Lament | NPC | I3 | Pyrite | trade: Onix |
| SQ18 | Cart Time Trial | TRN | I3 | Rustgate | bike part |
| SQ19 | Ore Samples | COL | I3 | Rustgate | evolution stones |
| SQ20 | Missing Officer | RES | I3 | Rustgate | police favour |
| SQ21 | Duking's Ledger | INV | I3 | Pyrite | re-snag map |
| SQ22 | Alley Rumble | TRN | I3 | Pyrite alleys | money, Black Belt |
| SQ23 | Quill's Lamp | NPC | I3 | Pyrite | Geodude |
| SQ24 | Elder's Tea | DEL | I4 | Agate | Soothe Bell |
| SQ25 | Fence for the Yard | COL | I4 | Day-Care | second pen early |
| SQ26 | Healing Herbs | COL | I4 | Relic Hollow | herbs |
| SQ27 | Grandmother's Wish | PUR | I4 | Agate | gift Abra |
| SQ28 | Archive Gaps | INV | I4 | Agate | Light lore page |
| SQ29 | Night Glow | COL | I4 | Agate outskirts | Light trail map |
| SQ30 | Tobin's Trails | INV | I5 | Mt. Battle | Light Phanpy route |
| SQ31 | Zone Breaker | TRN | I5 | Mt. Battle | Protein |
| SQ32 | Lost Climber | RES | I5 | Mt. Battle | escape item |
| SQ33 | Valley Mail | DEL | I5 | Mt. Battle -> Agate | money |
| SQ34 | Static on the Line | INV | I6 | Mesa | radio codes |
| SQ35 | Lost Hiker | RES | I6 | Mesa | Swablu |
| SQ36 | Sable's Bargain | NPC | I6 | Mesa / Pyrite | informant intel |
| SQ37 | Signal Boost | COL | I6 | Mesa | observatory key |
| SQ38 | Under Market Debts | NPC | I7 | The Under | discount card |
| SQ39 | Missing Manifest | INV | I7 | depot | Shadow location |
| SQ40 | Last Locomotive | COL | I7 | depot | fast travel |
| SQ41 | B4 Lights | RES | I7 | Under B4 | Light Chinchou (wild, bonded) |
| SQ42 | Farewells | NPC | I8 | all towns | Rare Candy |
| SQ43 | Corra's Last Run | DEL | I8 | all towns | Day-Care courier link |
| SQ44 | Rebuilding Phenac | DEL | E1 | Phenac / Pyrite | money |
| SQ45 | Tournament Ladder | TRN | E2 / E12 | Realgam | prizes |
| SQ46 | Master Rematches | TRN | E12 | all towns | items |
| SQ47 | Cove Nets / Feebas | COL | E2 / E5 | Saltwind Cove | Feebas -> Milotic route |
| SQ48 | Jory's Way Out | NPC | E3 | hideout | ledger |
| SQ49 | Scaffold Sabotage | INV | E3 | hideout | Shadow Larvitar |
| SQ50 | Dry Wells | DEL | E4 | three towns | money |
| SQ51 | Heat Shimmer | INV | E4 | Caldera | Groudon path |
| SQ52 | Kessit's Notes | COL | E4 | Caldera | sealed-heart lore |
| SQ53 | Lighthouse Keeper | NPC | E5 | Saltwind Isles | Lati trial hint |
| SQ54 | Orre Survey | COL | E16 | everywhere | ribbons, Survey Lens |
| SQ55 | Glass Shards | INV | E14 | desert | Labyrinth map |
| SQ56 | Hunter's Bounty | TRN | E14 | desert camps | retrieval team intel |
| SQ57 | First Light | NPC | I4 -> post-game | everywhere | Glow bonuses; a ribbon when the first POKeMON turns Light, another at Radiant |
| SQ58 | The Caretakers' Request | PUR | E10 | Green Age | era bond; lore |
| SQ59 | Pump Signature | DEL | E10 | Founding Phenac | closes the I2 loop; a rare item |
| SQ60 | Seeds for Tomorrow | COL | E10 | Green Age -> Time Grove | Time Grove blooms; era revisits |

**The purification-request board** (repeating): the Agate elders' board.
It has at least 20 requests in rotation, such as "purify a Shadow of type
X", "bring a Light POKeMON to bless a newborn", or "walk a Radiant
POKeMON through Phenac". It unlocks in I4. Board requests are one of the
Glow sources (7.3).

**Totals**: **60 numbered side quests** plus 20+ board requests. 6 are
prologue (P1: 2, P2: 4), 38 interlude and 16 post-game. Every town has at
least 4.

---

## 5. Quest journal

* **Where**: a **JOURNAL** row on the P*DA (the same seam the online layer
  uses for its row, `FieldPdaScreen.rows`), reached through the field menu
  as the disc does.
* **Look**: the disc's P*DA window art by reference; the layout is
  COLOSSEUM+'s own.
* **Tabs**: MAIN, SIDE, BOARD, LIGHT, ERAS, LORE.
  * LIGHT shows each purified POKeMON's Glow and tier.
  * ERAS shows the eras visited and the encounters seen in each.
* **Entries**: title, giver (face from the disc), place, 1-3 ticked steps,
  a hint written by Rui (original), and the rewards.
* **Tracking**: one tracked quest gets a world-map marker (`World34`) and a
  banner on room entry.
* **Mails**: quest givers send mails through the P*DA e-mail system
  (`Mail27` / `Mail28`), using new rows with original text.
* **Data**: `quests/<id>.lua` = `{ id, type, chapter, giver, steps,
  rewards, gate }`; progress is kept in `save.plus.quests`.
* **Input**: full pad / keyboard / touch parity. D-pad or stick move, LB/RB
  change tab, A tracks a quest.

---

## 6. The Agate Day-Care

### 6.1 Lore and location

Agate is a village of retired trainers and caretakers. It sits in Orre's
only real green, beside the Relic Stone, and Cipher has mostly left it
alone. It is the one place where a stranger would trust someone else with
their POKeMON. **Orwin and Della** open the Day-Care in I4. **DEX round 2
(built):** the Day-Care is a NEW SECTION of the village, **Agate Hillside**
(`plus:agate_daycare`, section 9 #6), a meadow above the village reached by a
new gate arch on Agate's lower green (see 6.4).

### 6.2 What it does

| Feature | Rule |
|---|---|
| Deposit | 2 POKeMON (a second pen opens in E1: 4 in all) |
| EXP while away | Gen 3 rule: +1 EXP per step. Each world-map bike journey counts as **250 steps** (accepted). DEX r2: on the open road a step is a RIDE STEP (1 per 120 u ridden, OR-D8; ~300 a segment), see 6.4 |
| Moves | learns level-up moves while away (oldest replaced, as in Gen 3) |
| Fee | 100 + 100 per level gained |
| Refused | Shadow POKeMON (closed hearts; Della explains why); Eggs |
| Glow while away | a purified POKeMON earns Glow at half the walking rate (7.3) |
| Breeding | compatible pairs make an Egg every 256 steps, by chance (Gen 3 odds by compatibility). Rules come from the repo's Gen 3 breeding code (`src/pokemon/DayCare.lua`). |
| Egg groups, egg cycles, egg moves | from the disc's species rows if they are found there; **else borrowed at run time from the player's imported Gen 3 cache** (accepted). If neither exists, eggs still work without egg moves, and egg groups fall back to "same species line or Ditto" with a notice. |
| Inheritance | Gen 3 rules (species line, incense babies, IVs, Everstone nature) |
| Hatching | egg cycles, with bike journeys counting as steps; an original hatch scene (DEX r2: the disc's own egg model `pkx_egg` by reference + the hatched species' disc model, 6.4) |
| Light / Radiant parent | the Egg starts with a **Glow head start** (10% toward Light from a Light parent, 20% from a Radiant one). It is not born Light. |
| Courier link | after SQ43, Corra's counter at Outskirt Stand can deposit and withdraw for a fee |

### 6.3 Missing in the port

* ~~The egg columns in the disc's species rows (to find).~~ Found (DEX round 2, 6.4).
* ~~An egg record in party and PC data, the egg model, the egg summary page,
  and the hatch scene.~~ Built (DEX round 2, 6.4). Still missing: the second pen pair (E1), the Glow head start
  (Light parents, 7.3), Corra's courier counter (SQ43), nicknaming after the hatch, the fast-travel credit (6.4).

### 6.4 DEX round 2: the Day-Care as built (user request 2026-12-16)

**The section.** `plus:agate_daycare` "AGATE HILLSIDE": an open meadow ASSEMBLED in Agate's look (hm/HmGround
outdoor ground wearing M3_out's own grass and mossy cliff faces by reference, the Agate building kit `bk_agate`,
the village's spire trees / roots / stumps / decks from the asset catalog, kit fences). The way in: an Agate-style
gate ARCH (`overlays/M3_out_dex2.lua`, one overlay file) on the lower green south-west of Agate's POKeMON Center,
facing the default camera (spot from a collision-fit pass: clean disc floor, no NPC / entry / trigger, reachable;
the best-scored spot sat on the village's main path and was refused). The meadow's south edge is the way back
(camera side). Buildings: the **Day-Care house** at the top of the path (Della inside: deposit / withdraw; a
visitor), the **herb keeper's cottage** (enterable), a **feed shed**; the fenced **yard** east of the path where
the two residents walk as their **disc battle models** (.pkx by reference, idle motion, scaled to field size)
and **Orwin** stands at its west gate; the village's own field POKeMON (the disc's Marill / Skitty / Zigzagoon
character rows) graze in the meadow; a breeder and a boy explain eggs and riding. Every interior keeps the south
side open with its exit there (16.4a). Day-care couple = the disc's old man / old woman characters.

**Rules: from which repo module** (Colosseum is Gen 3; adapter `plus/daycare/DayCareRules` maps the party records
- species index, pid, IVs in HP Atk Def SpA SpD Spe order, otId / otSid, item ids - to the repo's mon shape):

| Rule | Source |
|---|---|
| Compatibility 0 / 20 / 50 / 70 % (egg groups 15 = no eggs, Ditto, genders, same OT / species) | `src/pokemon/DayCare.lua` gen3Score (called) |
| Which parent is mother / father; the base form (evolution chain walked back) | DayCare.parents / eggSpecies / baseForm (called) |
| Egg moves (father's), TM / HM moves (father's), level-up moves both parents know; a full egg drops its first | DayCare.inheritMoves (called) |
| Wynaut / Azurill need Lax / Sea Incense; Nidoran F / Illumise by the personality's bit 15 | Gen3Breeding.species (called) |
| IVs: Emerald's three picks (its repeated-stat quirk kept); Everstone: half the time the mother's / Ditto's nature | Gen3Breeding.inheritIVs / inheritNature (called) |
| The egg roll: on the second resident's steps % 256 == 255, floor(rand16 x 100 / 65535) < score | DayCare.step's Emerald branch (rule re-stated: the module branches on the game version) |
| Egg cycles: every 256th step one cycle off each egg, 2 with FLAME BODY / MAGMA ARMOR in the party (not an egg's own), a 0-cycle egg hatches at the next 255 | Gen3EggCycles (rule re-stated on Colosseum ability numbers 49 / 40: its Abilities lookup needs the repo's own battle data) |
| EXP while away +1 per step, levels + level-up moves (oldest dropped) on withdrawal, fee 100 + 100 per level | Gen 3 rule, written in DayCareRules.grown (no repo module covers Colosseum's growth tables; SummaryImport.expFor) |
| Volt Tackle for a Pichu egg with a Light Ball | Gen3Breeding.voltTackle's rule by move number 344 |
| The egg's first moves (level 5) | field/Gift27 (the game's own constructor loop) |
| Hatch: level 5, friendship 120, met at 0, stats from the disc's base stats | Gen 3 rule; Battle20.statsFor |
| Refused: Shadow POKeMON (closed hearts), EGGS, the last POKeMON | design (section 6.2) |

**The disc data it needs** (import piece `plus/daycare/EggImport`, hooked by one `-- dex2` line in FieldImport):
the species rows hold every breeding column of the GBA games - **egg cycles** (name-id anchor -0x01), **egg groups**
(+0x56 / +0x57), **egg moves** (+0x5C, 8 x u16), held items (+0x58 / +0x5A), **TM / HM compatibility** (+0x1C,
58 bytes) - and start.dol keeps the **TM / HM move table** (58 rows of 8 bytes: byte +0 HM flag, u16 move at +6).
Checked on the USA disc: 387 rows; Bulbasaur 20 cycles, groups 1 / 7, egg moves Light Screen, Skull Bash,
Safeguard, Charm, Petal Dance, Magical Leaf, GrassWhistle, Curse; Ditto 13 / 13; Treecko 1 / 14. Written to
`colosseum_dex2.lua` at the next import (**needs a cacheVersion bump**); a cache without it falls back (same line
or Ditto, 20 cycles, no egg / TM moves) and Orwin says so. The section-6.2 "borrow from an imported Gen 3 cache"
fallback is not needed.

**Steps (OR-D8 applied):** on foot one step per **7.0 u** walked (the game's own step, field/Heart44); on the open
road's bike one step per **ride step** (road/RoadPatch: 1 per 120 u ridden). At cruising speed that is ~2 steps a
second on the bike vs ~2.7 walking, and ~300 per road segment (close to N7's 250 per journey), so riding hatches
eggs at about walking pace. No steps while a battle, a scene, a menu or the hatch runs. FAST TRAVEL (no riding) does
not count yet (proposal: credit 250 steps per journey, N7 - a decision, 14.3).

**Eggs in the game:** an egg is a party / PC record (`egg = true`, name EGG, the species it will be, pid, IVs,
nature, gender, moves, cycles, OT = the player). The party slot hides level / HP / gender / face and shows the disc's
**egg model** (`pkx_egg`, by reference) in the face corner; SUMMARY opens an EGG page (the egg model turning, one
of four stage lines by the cycles left); battles never send an egg (BattleApp gets the party without them); the PC
stores eggs as any member. **The hatch scene** (RECONSTRUCTED - Colosseum has none): "Oh? The EGG is moving!", the
egg model wobbling three times, each stronger (3.0 s), a white flash (0.5 s in, 0.5 s out) with the disc's item
jingle, the hatched species' own disc model with its idle motion and its cry, "<NAME> hatched from the EGG!"; A or
the pad's A advances, the player is held still.

**Code / hooks:** `plus/daycare/EggImport.lua`, `DayCareRules.lua` (pure), `DayCarePlus.lua` (run time);
PlusBoot.lua 4 `-- dex2` lines (tick, draw, keypressed, gamepadpressed); PlusSave.lua 1 `-- dex2` line (the store keeps `doc.daycare` through DayCareRules.cleanStore - PlusSave drops unknown keys); FieldImport 1 `-- dex2` line; manifest 6
`-- dex2` lines; the Day-Care people's API `p.dc` is injected into quest `daycare` (`dayCareApi = true`) the way
assets/Buildings injects `p.mart`. Data: `rooms/agate_daycare.lua`, `overlays/M3_out_dex2.lua`,
`quests/daycare.lua`, `text/en/daycare.lua`. State: the + store (`doc.daycare`: slots, the egg Orwin holds, the egg
counter). Test `tests/colosseum_dex2_test.lua`.

**Played in the real app (DEX round 2 kit `colosseum/dex2`, slot 3 CONTINUE, walking at SPEED 8, scenes at SPEED 1):**
Agate Hillside loaded, Orwin met, Della took ESPEON and a DITTO through her menus, both walked the yard as their disc
models, Emerald's roll gave an EGG after 238 steps (the second resident's 256-step boundary), Orwin handed it over
(EEVEE egg: Tackle, Tail Whip, Helping Hand + Return inherited as a TM move), the party page / EGG summary showed the
disc's egg model, the egg HATCHED ON FOOT (scene shot: Oh? / wobble / flash / EEVEE) into an EEVEE Lv 5 in the party,
the meadow's south door led to Agate next to the arch and the arch back into the meadow, and on R4's bike a second
egg hatched after 5 RIDE STEPS. A reload kept both residents (the + store) and Della returned ESPEON for the 100 fee.
AIDS (logged): a DITTO given to the party; direct room loads into the meadow / onto R4; the first egg's cycles cut to
1 and the second egg placed with 0 cycles and the counter at 250 (the full cycle count is the unit test's: a 20-cycle
egg hatches on step 21 x 256 - 1, 11 x 256 - 1 with Magma Armor); the party page opened / closed directly; camera
turned for the yard shots.

---

## 7. Light and Radiant POKeMON

### 7.1 Lore: the opposite pole

* **Shadow** (canon): Cipher shuts a POKeMON's heart artificially. The
  Relic Stone opens it again once it has thawed enough. That is
  purification, and the POKeMON goes back to being an ordinary, healthy
  POKeMON.
* **Light** (new): the **opposite pole** of Shadow. **It is never a Shadow
  state, and a Light POKeMON is never any kind of Shadow POKeMON.** A
  heart can open beyond ordinary when trainer and POKeMON keep building
  trust for a long time. It then resonates with the same old energy as the
  Relic Stone. Rui sees this as warm gold, where a Shadow shows dark
  violet.
* **Radiant** is the higher tier: a Light heart that has kept growing
  until its glow reaches other POKeMON around it.
* **Origins**:
  * Most Light POKeMON are former Shadows. A heart that was forced shut and
    then reopened has been stretched, and with care it can open further
    than one that was never closed. This is the hopeful answer to Cipher.
  * A very few wild POKeMON in relic places are naturally Light.
  * E10 shows the Relic Stone itself was raised on a Radiant POKeMON's
    light.
* **Why neither game mentions it**:
  * Light takes many hours of deliberate care after a purification, so it
    is extremely rare in ordinary life.
  * Only people who see auras can recognise it.
  * At the end of E11 the Agate elders seal the Light archive in the Relic
    Depths, so that no one can turn the heart into a weapon again. Five
    years later, nobody in XD's story knows of it.

### 7.2 The progression: purified -> Light -> Radiant

| Stage | How it is reached | Shown as |
|---|---|---|
| Purified (canon) | heart gauge emptied, Relic Stone purification | a normal POKeMON; a **Glow gauge** appears in its summary (after I4) |
| **Light** | Glow reaches **4,500** points **and** friendship is at maximum | Rui comments, gold aura (subtle), a "LIGHT" mark in the summary, two Light moves become learnable |
| **Radiant** | Glow reaches **13,500** total **and** it has won 50 battles since turning Light **and** it has passed the **Radiant trial** at the Relic Circle (a short ritual scene) | a stronger aura with soft light on nearby surfaces (remaster pipeline), a "RADIANT" mark, all five Light moves |
| **Iridescent** (user request 2026-12-18; the numbers are the coordinator's **proposed defaults - the user may adjust them**, all in `LightData`) | RADIANT already **and** Glow **40,500** (3 x Radiant) **and** **150 wins** since turning Radiant **and** **10 Shadow POKeMON snagged or purified** while it was in the party **and** the **IRIDESCENT trial** ("the PRISM", a gauntlet of three strong Shadow echoes at the Relic Circle, won with it leading; post-game: after E9) **and** at most **one IRIDESCENT POKeMON per 7 days of play time** | an opalescent shifting-rainbow aura and floor ring, an "IRIDESCENT" mark and a rainbow GLOW bar, the sixth Light move (OPAL LANCE), SQ57's third ribbon; it counts as RADIANT for every Radiant check (the ritual, R6's "3 Radiant", puzzles: `tier >= 2`) |

The Glow gauge is drawn as 5 bars toward Light, then 5 gold bars toward
Radiant. **Glow never drops**, except a small loss when the POKeMON
faints (below). Nothing is ever taken away.

### 7.3 Glow sources and rates (stated, tunable)

| Source | Glow |
|---|---|
| Walking in the party | 1 per 8 steps; a bike journey (250 steps) = 31 |
| In the Day-Care | 1 per 16 steps (half rate) |
| A battle it took part in and did not faint in | 20; against Cipher / Shadow foes 30; boss battles 100 |
| Relic Stone visit (it is in the party) | 150, at most once per 2 hours of play |
| Relic Circle visit (after I4) | 250, at most once per 2 hours of play |
| Board requests and Light quests (SQ57 and others) | 300-1,000 each |
| Light POKeMON in the party | +20% for each Light, +40% for each Radiant, capped at +80% in total |
| Fainting | -20 (never below the current tier's floor) |

**Expected time spans.** These assume about 2,400 steps and 10 battles per
hour of ordinary play, and a Relic Stone visit every 2 hours, which gives
roughly 600 Glow per hour.

* A typical mid-game Shadow purifies in about **1-2 hours** of play in the
  port. The heart gauge empties through walking, battles and the Relic
  Stone.
* **Light**: 4,500 Glow takes about **7-8 hours** of play with that
  POKeMON in the party: **about 4-6 times a purification**. With the
  Day-Care alone it takes about twice that.
* **Radiant**: a further 9,000 Glow plus the battle and trial gates takes
  about **10-15 more hours** (faster with other Light POKeMON in the
  party): **about 12-18 times a purification** in total.
* So a dedicated player reaches the first Light POKeMON around the end of
  the main story (I4 opens Glow; the main story then lasts many hours),
  and the first Radiant one in the early post-game. The wild Light Natu,
  Phanpy and Chinchou make the Light-gated content reachable earlier.

### 7.4 Wild Light POKeMON (secondary path)

* A few naturally Light POKeMON live only in COLOSSEUM+ relic places
  (Relic Hollow, Mt. Battle side trails, Under B4, Saltwind, Highmesa, the
  Relic Depths, the Green Age). They are **wild and never Shadow**.
* **Bond encounter**: a calm battle where the aim is **not** to knock it
  out. The player fills a Bond meter with:
  * CALL;
  * a "Show" action (present a party member it likes);
  * holding back attacks;
  * driving off any Shadow attacker that comes with it.

  At a full meter it joins on its own, and a ball throw is a formality.
  The Snag Machine does not apply: there is no trainer, and nothing to
  snag.
* If it faints or the player flees, it leaves and returns after a rest.
* Wild Light POKeMON start at **Light** and can grow to Radiant with Glow
  like any other.
* **The Light legendaries** (Kyogre, Latias, Latios, Rayquaza, Jirachi,
  Celebi, Mew) are naturally Light beings found this way at the end of
  their journeys. **None of them is, or ever was, a Shadow.**

### 7.5 Battle mechanics

| Shadow side (canon, in the port) | Light side (new) |
|---|---|
| Heart gauge drains toward purification | Glow gauge fills toward Light / Radiant (7.2), outside battle |
| Shadow moves (strong vs non-Shadow) | **Light moves**: super effective against Shadow POKeMON, neutral against others; they **cannot knock out a Shadow POKeMON** (they stop at 1 HP), which helps snagging |
| Hyper Mode (out of control) | **Light Burst** (once per battle): starts when a Light / Radiant POKeMON takes a heavy hit or its partner faints. **Light**: 2 turns of +1 to all stat stages and no misses. **Radiant**: 3 turns, the same plus Light moves x1.5, and a CALL during the Burst snaps an adjacent **foe** Shadow out of Hyper Mode. |
| Shadow aura | gold aura (a remaster shader colour table) |

**Stat bonus**: Light +5% to every stat except HP. Radiant +10%, plus a
one-time +5 to each IV (cap 31) on becoming Radiant. **Iridescent** (proposed): +15%, +5 to each IV once more (cap 31),
and an **IRIDESCENT BURST** with all of the Radiant Burst's effects that may start **twice** in one battle. These are small on
purpose: the reward is earned over many hours and must not trivialise
fights.

**Light moves** (original names; a new move-id range in the + data):

| Move | Tier | Effect |
|---|---|---|
| GLEAM RUSH | Light | physical, one target, no recoil |
| KINDLE | Light | heals the partner 1/4 HP; lowers a Shadow foe's Hyper Mode chance for 3 turns |
| DAWN WAVE | Radiant | special, hits all foes |
| HALO GUARD | Radiant | protects the user; a Shadow foe that hit it loses a little heart gauge |
| CLEAR SKY | Radiant | ends weather and Shadow-made field effects |
| OPAL LANCE | Iridescent | special, one target, never misses (LIGHT r2; + move 0x215, TRI ATTACK's sequence by reference; proposed) |

Light moves take normal move slots (the player chooses), and the moves
they replace are remembered in the ledger (7.8). Original foes never have
Light POKeMON or Light moves.

### 7.6 Light and purification strength

* **Party boost**: each Light POKeMON in the party speeds the heart-gauge
  drain of party Shadows by x1.15, each Radiant by x1.3 (cap x2). It also
  lowers their Hyper Mode chance.
* **Light purification ritual**: at the Relic Circle, or at the Relic
  Stone after E4.
  * It needs **one Radiant POKeMON, or three Light POKeMON together**.
  * A Shadow POKeMON's heart gauge drops by 40% at once, and **sealed
    hearts are unsealed** (7.7).
  * The ritual can be repeated after 2 hours of play.
  * It costs the Light POKeMON no Glow.
* Normal Relic Stone purification is unchanged and still completes the
  process. Light extends the canon method; it never replaces it.

### 7.7 Sealed hearts (Shadow legendaries only)

* Shadow Groudon, Shadow Registeel and Shadow Deoxys have a **seal**:
  walking, battling and the Relic Stone take the heart gauge only down to
  the seal line (1 bar left). Only a Light purification ritual breaks the
  seal. After that, the normal Relic Stone purification finishes the job,
  and they become ordinary purified POKeMON. Like any other purified
  POKeMON, they can later grow toward Light with Glow.
* **Lore**: the remnant's engineers tried to imitate a later Cipher idea of
  an unopenable Shadow. They failed, but they made hearts too deep for the
  Relic Stone alone. It reads as an early, failed attempt at XD's goal and
  contradicts nothing.
* **Reachability**: the Natu (I4), Phanpy (I5) and Chinchou (SQ41) wild
  Light POKeMON make a three-Light ritual possible by E4. A Radiant does it
  alone.

### 7.8 Light POKeMON online and in other games (the Light ledger)

Light and Radiant POKeMON may be traded and battled **everywhere**
(accepted): with other COLOSSEUM+ players, vanilla Colosseum port players,
and the Gen 3 ports.

| Peer | What the peer sees | How the Light data travels |
|---|---|---|
| COLOSSEUM+ | Light / Radiant, Glow, Light moves | sent in full in a `plus` block of `ColoMonCodec` (the same allowlist style the codec uses for Shadow data) |
| Vanilla Colosseum port | an **ordinary POKeMON** | before sending, Light moves are swapped back to the moves they replaced (from the ledger) and the stat bonus is removed. The `plus` block goes in an optional field the vanilla codec ignores (if its allowlist drops it, nothing breaks). |
| Gen 3 ports (Emerald / FireRed) | an **ordinary POKeMON** | same swap. The Gen 3 record has no room, so only the ledger keeps the data. |

* **The Light ledger** (`save.plus.lightLedger`): on every send, the
  sender's save records a key with the POKeMON's Light data. The key is
  `(personality value, OT id, OT secret id, species line)`, values that
  survive trades in all these games.
* **Restoring**: when a POKeMON arrives in a COLOSSEUM+ save, its tier,
  Glow and Light moves are restored from:
  1. its `plus` block if present (it came straight from COLOSSEUM+, or
     through a vanilla Colosseum save that kept the field); else
  2. the receiving save's own ledger, if the POKeMON once left this save.

  On restore, the moves it learned elsewhere are kept and the Light moves
  are offered back (a forget-move choice).
* **Limitation**: a Light POKeMON that passes through a Gen 3 game and then
  reaches a **different** COLOSSEUM+ save arrives as an ordinary purified
  POKeMON, because there is no record to restore from. The journal tells
  the sender this before trading to Gen 3.
* **Battles**: when the link peer is vanilla or Gen 3, the Light layer
  (moves, stat bonus, Light Burst) is **off for both sides**. Both
  machines then compute the same battle, so the lockstep hash stays equal.
  Between COLOSSEUM+ players it is on by default. A room rule can switch
  it off for "classic" battles.

### 7.9 As built (LIGHT round 1, 2026-12-18)

Code: `src/colosseum/plus/light/` (LightData = every number below, original data; LightRules = the pure rules;
LightField = Glow in the field; LightBattle = the battle layer; LightFx = the look; LightUi = summary / party / journal;
LightRitual = the trial and the ritual; LightLink = links). Hooks (single anchored `-- light1` lines): PlusBoot x3
(install, tick, the tier-up bloom), PlusJournal x1 (the LIGHT tab), ColoLink x2 (the ledger row on a send, the battle
layer on a link). Everything runs in + runs only; a vanilla run never marks a battler or sets a record.

* **The record** lives ON THE MEMBER: `member.light = { tier, glow, wins, trial, swaps = { {slot, light, orig} }, ... }`
  (online round 9's ColoLight9 shape + this round's fields). It is saved with the member in the + slot's own party / PC /
  Day-Care files; nothing is written outside the + slot.
* **Unlock**: + flag `light.unlocked`. I4 "The First Glow" sets it (LIGHT r2: Sefa's lesson at the Relic Circle, 7.10). From then on ANY POKeMON grows
  Glow (R2), never a Shadow one, never an egg.
* **Sources (7.3, all in LightData.rates)**: walking 1 / 8 steps (a step = Heart44's 7 units; on the bike the road's ride
  steps); the Day-Care 1 / 16 of the resident's steps; a battle it took part in and did not faint in 20 / 30 (a foe with a
  Shadow id) / 100 (a + boss: spec boss / gym / phase rules / a legendary Shadow); the Relic Stone room (`M3_shrine_1F`)
  150 and the Relic Circle (`plus:relic_circle`, not built) 250, each once per 2 hours of play per POKeMON; quests through
  `LightField.award(session, n, who, why)` (clamped 300-1,000); +20 % per other LIGHT and +40 % per other RADIANT party
  member, at most +80 % (a member does not count itself); fainting -20, never below the tier's floor.
* **Walking friendship** (new for + runs): the port had none, and the LIGHT gate needs friendship 255. The Gen 3 rule,
  +1 every 128 steps for each party POKeMON (`friendshipWalk`).
* **Gates (R1)**: LIGHT = 4,500 Glow + friendship 255. RADIANT = 13,500 Glow + 50 battles WON since turning LIGHT + the
  RADIANT trial. Tiers never drop. RADIANT gives +5 to each IV once (cap 31).
* **The tier-up moment**: when the gate is met in the field (nothing else running) a gold bloom with rays and motes plays
  over the field (LightFx, original), then a + script: the lines (Rui comments), the moves now learnable, and the
  Light-move teaching (YES / NO, which move, which move to forget; the forgotten move is remembered in `swaps`).
* **Stat bonus (battle only)**: LIGHT +5 %, RADIANT +10 % on every stat but HP. It is taken off before Stats47's
  write-back stores the record and put back after a level-up's recompute, so no record (and no peer) ever sees it.
* **Light moves**: + move numbers 0x210-0x214 (GLEAM RUSH, KINDLE = LIGHT; DAWN WAVE, HALO GUARD, CLEAR SKY = RADIANT),
  each a copy of a disc move's battle row by reference (its sequence / sound) with the + values; typeless (-2); x2 and
  "super effective" against a battler with a Shadow id, neutral otherwise; against a Shadow they stop at 1 HP. KINDLE
  heals the partner 1/4 and calms Shadow foes for 3 turns (a Hyper Mode battler may come to its senses before acting);
  HALO GUARD blocks hits for the turn (twice in a row may fail) and a Shadow attacker's heart loss is counted (applied to
  its heart if it is snagged in that battle: 5 % of the gauge per hit); CLEAR SKY ends the weather. The rows are put into
  the field's battle data on the first tick (before any battle: a battler drops a move with no row).
* **LIGHT BURST**: once per battle per POKeMON, on a hit of at least 1/3 of its maximum HP or its partner's faint; +1 to
  every stat stage and no misses for 2 turns (LIGHT) / 3 turns (RADIANT: Light moves x1.5; a CALL snaps the foe side's
  Shadows out of Hyper Mode); the stages are taken back when it ends. A flare (ring + flash) and the lines.
* **Aura**: a warm gold glow behind a LIGHT / RADIANT battler with rising motes (the opposite of the Shadow aura's dark
  violet smoke); RADIANT adds a light ring on the floor and a stronger pulse; doubled during the Burst. Original foes
  never have Light POKeMON or Light moves (only side 1 members are marked).
* **Hearts**: sealed + Shadows (roster `purify = "sealed" | "sealed_radiant"`) never go below the seal line (1 bar of 5;
  clamped every frame in the field and after a snag). The LIGHT RITUAL (R3: 1 RADIANT or 3 LIGHT, no Glow spent, again
  after 2 hours of play, + var `light.ritualAt`): every party Shadow's heart drops by 40 % of its gauge (down to its seal
  line while sealed); a sealed heart opens (`member.plusUnsealed`); **GROUDON (LQ04), KYOGRE (LQ05), RAYQUAZA (LQ09) and
  MEWTWO (LQ18) open only with 3 RADIANT POKeMON** (R6: `ritual.multiRadiant.count`). The party boost (7.6) multiplies
  each drop of a party Shadow's heart counter in the field by 1 + 0.15 per LIGHT + 0.30 per RADIANT (at most x2).
* **The trial and the ritual scenes** are + scripts (`LightRitual.trial(p)` / `.ritual(p)`, or `LightRitual.start(session,
  kind)`): simple this round (lines, the bloom, choices). Where they stand is I4's job (the Relic Circle; the Relic Stone
  after E4: `ritual.relicStoneAfter`).
* **Menus**: the summary's INFO page shows the GLOW gauge in the left panel under ITEM (window 0x55's heart frame from the
  disc, its five boxes filled white toward LIGHT, gold toward RADIANT) and the tier mark; the party list puts a gold glow
  and L / R on the face picture; the P*DA JOURNAL's LIGHT tab lists each member's tier, Glow bar and what the next tier
  still needs, Shadows (sealed ones marked) and the ritual's power.
* **Links (7.8, R7)**: ColoLight9.ENABLED in + runs; every send of a member with a record writes the sender's ledger row;
  a link battle marks the battlers from both packets' `lx` blocks only when ColoLight9.battleLight is true (R7 default ON
  between + players, a `classic` room rule turns it off, OFF for both sides against vanilla / Gen 3 peers); the Light
  moves go back into their slots from `lx.sw` for that battle. Not played over a real two-machine link this round (tests).
* **Not built** (round 1; LIGHT r2 built the bond encounter, the Relic Hollow / Circle, the I4 scenes and SQ57's ribbons -
  7.10): wild Light POKeMON and bond encounters (7.4), the Relic Circle / Relic Hollow and the I4 scenes, the
  SQ57 ribbons, the remaster pipeline's lit floor (the ring is a 2D glow), KINDLE's effect on the + AI's own Hyper Mode
  rolls (foes have none in the port).

### 7.10 As built (LIGHT round 2, 2026-12-18): I4's places, the BOND encounter, IRIDESCENT

New code `src/colosseum/plus/light/`: **LightBond** (7.4's bond battle), **LightHollow** (the Hollow's original carvings,
light shafts, motes), **LightScript** (the Light calls for + scripts). No new shared-file hook lines except one
`-- light2` line in `plus/data/manifest.lua`: the runner, LegendLook's 3D pass and ColoLight9's wire checks are wrapped
from LightField.install at run time (no edit of PlusScript / LegendLook / ColoLight9). The public reads UMBRAL uses are
unchanged (`LightRules.tier` / `rec` / `radiantsNeeded` / `ritualOk`, `LightField.award`, `LightRitual.trial` / `.ritual`).

* **The unlock and the gate**: the + flag `light.first_purify` is set by LightField when any of the disc's purification
  flags (field/Relic29's table) is set or a party member carries `purified` - I4's offer. **`light.unlocked` is set by
  I4's end beat** (Sefa at the Relic Circle, `p.lightUnlock()`).
* **LightScript** (`p.*` in every + script): `lightUnlocked`, `lightUnlock`, `lightAward(n, why, who)` (LightField.award,
  300-1,000), `lightPower`, `lightBest`, `lightStart("trial" | "ritual" | "iridescent")`, `lightTeach`, `purifiedAny`,
  `purifiedIn`, `lightCircleVisits`.
* **The Relic Circle's stones** (`plus:relic_circle`): the RADIANT TRIAL (west, sun), the LIGHT RITUAL (east, cupped hands),
  the PRISM (north, star: the IRIDESCENT trial), the teaching stone (north-west: the Light-move teaching for any LIGHT+
  member); cold until `light.unlocked`. The visit (+250, once per 2 h per POKeMON) is this room; visits counted in
  `light.circleVisits`.
* **The BOND encounter (7.4)**: an encounter table with a `bond` block (`plus/data/encounters/i4.lua`: liked types, the
  + flag set on joining, the friendship it arrives with). The meter (0-100, LightBond.DEFAULT): CALL +34, showing a liked
  type +30 (another +10), a turn without a damaging move +20, driving off a Shadow beside it +25, a damaging hit on it
  -15. Full: it **joins on its own** (the game's "Gotcha!" line and snag event; a LIGHT POKeMON at 4,500 Glow, `wild =
  true`); a ball before that is refused (none spent); knocked out or fled: it flies off and comes back after a rest
  (leaving the Circle and coming back). The BOND bar sits under the foe's HP box; the NATU wears the gold aura.
* **SQ57 "First Light"**: ACTIVE when I4 is done; the save's first LIGHT, RADIANT and IRIDESCENT POKeMON each get a
  ribbon (`member.ribbons + 1`, the record's `rib`, + flags `sq57.ribbon1..3`) and the party +500 Glow (LightData.sq57);
  DONE with all three.
* **Shadows saved** (IRIDESCENT's gate): a snag in a + battle and a party Shadow purified (its Shadow id gone) count +1 for
  every RADIANT (or better) member in the party (`LightRules.noteShadow`, the record's `sh`).
* **IRIDESCENT (tier 3; user request 2026-12-18, numbers PROPOSED - the user may adjust them, all in LightData)**: gates
  RADIANT + Glow 40,500 + 150 wins since RADIANT (`rwins`) + 10 Shadows saved (`sh`) + the PRISM (`trial3`) + at most
  one per 7 days of play (+ var `light.iridAt`); the PRISM needs `e9.done` (post-game). The PRISM (`LightRitual.iridescent`):
  pick a ready RADIANT member, it LEADS, three ECHOES (+ trainers `light.echo1..3`, Lv 70-76: TYRANITAR / HOUNDOOM, GYARADOS
  / ABSOL, METAGROSS / SALAMENCE) fight as Shadows (a disc Shadow row by reference, Hyper Mode rows) but are never snagged
  (the ball is refused with a line) and a loss never whites out; three wins in a row pass it. Bonuses: +15 %, +5 IVs once
  more (cap 31), the IRIDESCENT BURST (RADIANT's effects, may start twice per battle: `burst.uses`), OPAL LANCE (+ move
  0x215, special 100, never misses, TRI ATTACK's sequence by reference). Look: an opal aura (six hue lobes turning round the
  body, a pearl core, a turning hue ring on the floor, a rising sheen band, motes of every colour), a longer tier-up
  moment (pearl bloom, hue rays, three colour rings, a pearl flash), the summary's "IRIDESCENT" mark letter by letter in
  sliding hues and a rainbow GLOW bar, the party's "I" with three turning hue lobes, the journal's opal mark and bar.
  **Everywhere a RADIANT counts, an IRIDESCENT counts** (`tier >= 2`: the ritual, R6's three RADIANT, the multiplier,
  the party boost, puzzles). Link (R7, same rule): ColoLight9's `t` field carries 3 (its pack / check are wrapped in
  LightLink: a pre-LIGHT-r2 peer drops a `t = 3` block as a bad block and the POKeMON arrives ordinary; the ledger
  restores it at home).
* **The summary's tier mark (round-1 gap)**: moved from the ITEM row (y 262) to the model panel's header strip, right of
  the four markings (x 120-206, centred on y 100), scaled to fit (IRIDESCENT is the longest word), a soft glow behind it.
* **Not built**: SQ25 / SQ29; the board's Light requests; the Relic Depths (E9 sets `e9.done`); a two-machine link test.

### 7.11 As built (LIGHT round 3, 2026-12-18): the Hollow's sculpted rock, SQ25 / SQ29, the board, the link test, day / night tables

New code `src/colosseum/plus/light/`: **LightCave** (the sculpted rock, the round dais, the standing stones, the pool rims),
**LightWild** (day / night tables for + room zones), **LightQuests** (SQ25's second pen, the `light.night` flag). Installed
from LightField / LightHollow at run time (LegendLook.extend, PolishRelief.floorH, PlusField.startWild, DayCareRules.canDeposit
and ColoLink's handle / onCommit / onDone are wrapped once - no shared file edited); one `-- light3` manifest line. The
signatures UMBRAL reads are unchanged.

* **The Relic Hollow to the disc's look** (the coordinator's critique of `li2_c11_circle_lit`): every room's box walls are
  now collision only (`wallH` below the floor) and LightCave builds the rock into the dressed mesh (lit by the room's own
  lights; pictures = disc atlas rectangles by reference, mirrored folds so they repeat seamlessly):
  * `look.cave = { pts, h, over | open, amp, scale, tex, crownTex, drips, lip, apron }`: a SCULPTED FACE along an open foot
    line round the room (value-noise relief, a belly, the foot curled in over the floor's edge, flat where a carving is cut);
    a cave's top leans in as a ROOF lip with hanging roots / rock teeth, an open hollow's top rolls back into the forest
    floor; a crown carries the top outward (dark for a cave, the sanctuary's grass under the pines for the Circle); a LOW
    ROCKY LIP on the camera's side with the doorway left open; an APRON beyond it (the floor running on into the dark, or
    the forest floor falling away) - no void, also from a zoomed-out phone-portrait camera;
  * `look.dais = { x, z, steps = { { r, h } }, pedestal, top, side, ring }`: the sanctuary's carved SUN-DAIS rebuilt as a
    ROUND STEPPED platform (three 1.4 u steps, walked over: its height is added to the relief's walked floor), the NATU's
    drum in the middle; no square decal edge;
  * `look.stones = { { x, z, w, d, h, f, lean, g, gy, gs, lit } }`: TAPERED, WEATHERED STANDING STONES (a rounded section,
    noise on the sides, an off-centre weathered top, moss toward the foot); the glyph is cut into the face that looks
    toward `f` (LightHollow draws it as a groove + lit lip + the wake glow); collision = `ground.blocks`;
  * `look.rims = { { water, s } }`: low stones round a pool's waterline (the Root Gallery's three pools).
  Rooms: HOLLOW STAIR (the landing, the flight between rock shoulders, the slab's niche), ROOT GALLERY (bays, roots from the
  roof, rimmed pools, the elders' paving path), ECHO HALL (carved panels kept flat, the three stones as standing stones),
  RELIC CIRCLE (a sunken bowl: mossy rock faces rolling back into the forest floor, the pines up on the rim, uneven grass,
  the stepped dais, seven stones with glyphs toward the camera; nothing tall south of the play space).
* **Day / night wild tables (10.5)**: a + room zone may name `night` (and `dawn` / `dusk`) tables; the road's clock decides
  (dawn / dusk roll the day table unless named). The ROOT GALLERY rolls `relic_hollow_day` / `relic_hollow_night`.
* **SQ25 "Fence for the Yard"** (CARPENTER BRAM on Agate's village road): three SOUND PLANKS (the road, the stair's landing,
  the Root Gallery's fallen log) -> the fence; until then (or chapter I5 / the credits) the Day-Care takes ONE POKeMON
  (DELLA's new line `daycare.no_pen`); a save that already has two keeps them. +400 Glow.
* **SQ29 "Night Glow"** (LAMPLIGHTER NOOR on the village road, after `light.unlocked`): four NIGHTBLOOMS that show and
  answer only at night (+ flag `light.night`, kept by LightField.tick from the clock): two by the road, one in the Root
  Gallery, one at the Circle's rim -> the **LIGHT TRAIL MAP** (key item row 0x7E70, LegendKeys' item pattern: the Natu at
  the Circle, the Phanpy valley, the Chinchou lights under the city) + 500 Glow.
* **The elders' board** (`quests/lboard`, journal BOARD tab "Light Requests"; a board on the village road): requests taken
  and handed in at the board, Glow through `LightField.award`, each back two hours of play after it was handed in:
  R1 BLESS A NEWBORN (a LIGHT POKeMON + an EGG, 500), R2 WALK THE OLD PATH (reach the Circle with a LIGHT lead, 400),
  R3 A CALM HEART (purify a Shadow with a LIGHT POKeMON along, 800).
* **Links, played on two machines' worth of code (two LOVE processes on loopback, the real ColoLink sessions)**: a + -> +
  trade of an IRIDESCENT ESPEON and a LIGHT NATU (both arrive with tier, Glow and Light moves), a + vs + battle with the
  Light layer ON (the marks, the stat bonus, the Light moves in their slots; 8 turns, hashes equal), the NATU to a VANILLA
  player (ordinary there, a ledger row at home) and back (restored from the ledger, the row used up), a + vs vanilla battle
  with the layer OFF for both (hashes equal). **Two bugs found and fixed** (LightLink): the HOST of a trade took the guest's
  POKeMON from its escrow copy and lost the Light block (restored again from the packet); a POKeMON coming home WITHOUT a
  block (from a vanilla / Gen 3 game) was never looked up in the ledger (now: a peek at c_party, the row used up when the
  trade completes). Known: every link's party send writes a ledger row for each member with a record (r1's rule) - harmless
  (keys are per POKeMON, LEDGER_MAX caps it), a later round may write only the traded one.
* **Trainers**: RUIN MANIAC DOLAN, SCHOLAR MAVE and RELIC HUNTER RENNA moved beside the walk (facing it, in sight) and
  played.

### 7.12 As built (LIGHT round 4, 2026-12-18): room fullness, the ledger per POKeMON sent, chapter E9 RELIC DEPTHS (upper)

New code `src/colosseum/plus/light/`: **LightDress4** (room fullness: built into the dressed mesh from LightCave.extend, so
the room's own lights light it; pictures = disc atlas rectangles by reference) and **LightDepths** (E9's rules); LightCave,
LightHollow, LightField, LightScript, LightLink extended (the signatures UMBRAL reads unchanged). One `-- light4` manifest line.

* **LightDress4 keys** (a room's `look`): `flags` (WORN, HEAVED, CRACKED FLAGSTONES: each slab its own height / tilt, some
  split, some missing so the earth / moss under them shows, darker toward the walls, `cell` = one stone of a paving sheet;
  `keep` / `annulus` leave plinths and a ring bare; one field or a list), `ring` (a carved ring of fitted stones with kerbs,
  `gaps` in degrees), `plinths` (round worn bases), `alcoves` (carved niches cut into a wall: jambs, a stepped lintel, a
  dark back, a sill; `open` = an arch; the sculpted rock is kept flat behind them), `rubble` (clusters of fallen stone),
  `roots` (surface roots: tapered tubes half sunk in the floor), `steps` (stepping stones along a path), `basins` (a
  cut-stone coping round a pool whose inner face goes under the waterline), `wells` (an opened shaft with a spiral stair,
  built only while its + flag holds), `walls` (low cut-stone screens). LightHollow adds `flies` (glow-moths wandering low
  over the floor, blinking), the `leaf` glyph (a leaf in a ring of hours) and `beam` (below).
* **The four I4 rooms to the fullness bar**: the ECHO HALL's flat tiled floor -> heaved, cracked flagstones on moss and
  earth, a carved ring round the three stones, plinths under them, six lamp-lit alcoves in both walls, fallen stone at the
  walls' feet, roots, ferns, a fallen column, moths, two light shafts on the ring; the HOLLOW STAIR's landing and flight
  flagged, rubble at the shoulders, roots out of the rock; the ROOT GALLERY's surface roots from the walls and the great
  trunks, the elders' stepping-stone path between the pools, leaf litter and wet moss patches, rubble, fern / flower
  clusters, gentle mounds, fireflies; the RELIC CIRCLE's pilgrims' stepping stones to the dais, plinths under the seven
  stones, tall grass behind each stone, bushes and ferns at the bowl's foot, roots from the rim's pines, butterflies.
* **The CLEAR SPRING** (POLISH r9's HIGH row: the bank poked through / z-fought the water disc at 110,40): its `shore` is gone;
  a relief hollow (-12 u) is its bed and a cut-stone BASIN its rim - the water sits under the coping, above the bed.
* **The Light ledger** (7.8): r1-r3 wrote a row for every Light member of every link's party list (battles too). Now
  `LightLink.onSend` only counts; the row is written for the member that LEAVES - right before the host's escrow step
  (`tryCommit`) / the guest's swap (`onCommit`), both of which save - and taken back when that step does not go through.

**E9 RELIC DEPTHS - the upper Depths** (3.5; areas Relic Depths upper; the Time Grove is the end hook):
* **Gate**: the three SEALED HEARTS (7.7: Shadow GROUDON / REGISTEEL / DEOXYS, roster `purify = "sealed"`) opened by a Light
  ritual and purified. LightDepths watches the party: each one seen purified / unsealed sets `light.sealed_<groudon|registeel|
  deoxys>` (kept), all three set `e9.gate` (the quest's offer). LQ04 / LQ12 / LQ14 are not built yet: until they are, a
  save reaches E9 only through those quests' later rounds (tests and the play used the three flags as a logged fixture).
* **Story** (`quests/e9`, MAIN, journal steps + map pins): the walk up to the RELIC STONE wakes it (it sings; SEFA reads it:
  the hearts the stone could not reach gave back what it drank, "the sun-dais will open too") -> the RELIC CIRCLE: the drum
  in the middle of the dais has slid aside (its pedestal not drawn, a coping round a black mouth and a spiral stair) ->
  **THE SEALED STAIR** (`plus:e9_well`): the three hearts' carvings on the north wall, gold where each was opened, the
  keepers' late warning (7.7's lore: the remnant's machines, hearts too deep for the stone alone), REMNANT DELVER ISKAR ->
  **THE BEAM HALL** (`plus:e9_beams`): a shaft of daylight on the SUN STONE throws a beam north; five MIRROR STONES on a grid
  send it on the way each faces, a DARK STONE drinks it, the CRYSTAL takes it only side-on; **tier >= 1**: a mirror turns
  only for a LIGHT lead ("it wants Light, not hands"); the crystal lit sinks the north slab; the PRISM ALCOVE answers only an
  **IRIDESCENT lead (tier >= 3)**: TM29 PSYCHIC + 600 Glow; REMNANT DELVER BRENN -> **THE SHIFTING HALL** (`plus:e9_shift`):
  three arches in a low carved screen; one is the way on (rolled per stage from `e9.shift_seed`), a wrong one turns the hall
  back to its start (and re-rolls it); three right in a row open the middle arch for good; a **RADIANT lead (tier >= 2)
  SEES** the right arch (its eye carving lights), a LIGHT lead feels it (a faint warmth), without Light the hall is walked by
  guess; SCHOLAR OMA -> the TIME GROVE's great door (a leaf in a ring of hours, roots and ferns through from the far side):
  closed - "(The TIME GROVE lies beyond: chapter E10.)" - quest DONE, +1000 Glow.
* **Trainers / + Shadows** (10.6, appended after sh71): ISKAR (sh72 Shadow XATU 63 + CLAYDOL / GOLBAT), BRENN (sh73 Shadow
  WOBBUFFET 64 + DUSCLOPS / HYPNO), OMA (KADABRA / BANETTE / UNOWN). Wild: DEX's `dex_post.depths_up_floor` in all three.

---

## 8. Legendaries in COLOSSEUM+

> **Revised by DEX round 1 (user decision 2026-12-16).** Every legendary in COLOSSEUM+ is a **SHADOW POKeMON
> held by one of the game's villains** (new Cipher remnant admins and peons, the Snagem gang's remnants, the
> Collector's crew), won through **its own main quest in its own area**: snag it in the quest's boss battle,
> then purify it. This replaces the earlier per-legendary methods (Light bond encounters, normal catches,
> cross-play only) wherever they conflict; the areas, chapters and most of the lore stay.

**What changed** (against revision 3 of this section):

* **Light legendaries -> Shadow.** Kyogre, Latias, Latios, Rayquaza, Jirachi, Celebi and Mew are no longer
  bonded as wild Light POKeMON. Each is caught by a villain first and snagged back. After purification each
  can still grow Light and Radiant by the normal path (7.2), so the Light system loses nothing; wild Light
  bonding (7.4) stays for ordinary species only.
* **Regirock, Regice** (were normal battles): Shadows of two Snagem vault diggers, still behind E7's glyph vaults.
* **Mewtwo** (was 'never a Shadow'): the Collector's process held after all; the retrieval team's captain
  keeps it. The old rule 'a fair battle only with a Radiant POKeMON' (R6) moves to its **purification**: its
  heart opens only for a Radiant POKeMON.
* **Lugia, Articuno, Zapdos, Moltres** (were cross-play only; **kept by the user, D-DEX2 2026-12-16**): now in-game quests. Section 3.2's bullet 'no
  Shadow Lugia and no Kanto legendary birds' is lifted for these four. Lore guard: they are *other individuals*
  than the later game's (a young Lugia; three birds that Cipher's short-lived Weather Unit caught and lost);
  nothing names or shows the later game's events.
* **Three new quests come before the credits** (the D-G1 spirit: gyms 1-4 before, 5-8 after): Articuno (I5),
  Zapdos (I6) and Moltres (I7), with the three beasts the disc already has. The other 15 are post-game.
* **Ho-Oh**: vanilla saves keep the disc's gift exactly as it is. In a + save the gift's moment starts LQ16
  (the Collector's crew strikes first) - **decided by the user (D-DEX1, 2026-12-16)**: + saves run LQ16, the gift is not given.
* **Celebi**: E10's time journey now starts after Celebi is snagged and purified (LQ15); E10 itself is unchanged.
* **Sealed hearts** (7.7): Groudon, Kyogre, Lugia, Rayquaza, Registeel, Deoxys, Mew (Light ritual first);
  Mewtwo (a Radiant POKeMON only). The others purify normally with very large heart gauges.
* E11 (Relic Depths lower) keeps its puzzles but no longer holds Mew; Mew is the Collector's ace (E13).

| LQ | Legendary | Holder (villain) | Area | Chapter, gate | Boss battle | Purification | Credits |
|---|---|---|---|---|---|---|---|
| LQ01 | **Articuno** (Lv 44) | Admin Halvard of Cipher's WEATHER UNIT (new character) | NEW: an ice cave above the Mt. Battle side trails (I5's valley); entered by a STRENGTH boulder at the trail's end | I5 Valley Echoes; Dakim beaten (2678) + badge 2 (STRENGTH) | Halvard (double battle on the ice floor): Shadow Articuno Lv 44 + Glalie / Piloswine / Dewgong (trainer mons); phase rule: at half HP he vents the plant (hail for 5 turns) | normal heart (Relic Stone); large gauge | before |
| LQ02 | **Zapdos** (Lv 46) | Liesel, the Weather Unit's storm lead (new) | Watchtower Mesa (section 9 #9): the relay mast the signals team raised (I6) | I6 Signal at the Mesa; the Under's lab chain (1101) + badge 3 | Liesel: Shadow Zapdos Lv 46 + Magneton / Electabuzz / Manectric; phase rule: Rain at the start (the mast's cloud seeding) | normal heart; large gauge | before |
| LQ03 | **Moltres** (Lv 48) | Kilner, a Snagem smuggler boss (new) who ships stolen POKeMON on the freight line | Ironhollow Rail Depot + Under B4 (section 9 #10): a sealed freight car in the depot's kiln yard | I7 Freight Line; the subway ride + badge 3 (FLASH for B4) | Kilner: Shadow Moltres Lv 48 + Weezing / Houndoom / Magcargo; phase rule: Sunny Day when the car's doors open | normal heart; large gauge | before |
| LQ04 | **Groudon** (Lv 65) | Dr. Kessit (the remnant engineer of E4) | Sunscar Caldera (section 9 #13), E4's 6 rooms | E4 The Dry Season; E2 done | Kessit: Shadow Groudon Lv 65 (Drought) + Camerupt / Magcargo / Weezing / Claydol | SEALED heart (7.7): the Light ritual (1 Radiant or 3 Light) before the Relic Stone works | after |
| LQ05 | **Kyogre** (Lv 66) | Captain Ondra, leader of the remnant divers (new) | Saltwind Deep (section 9 #15) | E5 Saltwind; Groudon snagged + DIVE (badge 7) | Ondra: Shadow Kyogre Lv 66 (Drizzle) + Sharpedo / Lanturn / Walrein / Kingdra | SEALED heart (7.7) | after |
| LQ06 | **Latias** (Lv 64) | Hask, a Snagem poacher (new) | Saltwind Isles (section 9 #14): the lighthouse isle | E5 Saltwind; E4 part 1 + SURF | Hask: Shadow Latias Lv 64 + Pelipper / Sharpedo / Crawdaunt | normal heart; very large gauge | after |
| LQ07 | **Latios** (Lv 64) | Rell, Hask's partner (new) | NEW: the Wreck Reef, a half-sunk poacher ship on the Isles' outer reef (3 rooms) | E5 Saltwind; Latias snagged | Rell: Shadow Latios Lv 64 + Gyarados / Octillery / Mightyena | normal heart; very large gauge | after |
| LQ08 | **Lugia** (Lv 70) | Captain Morrow, the gang's ship captain (new), who means to sell it to Cipher | NEW: the Whirl Shoals beyond the Isles (sea + a sunken grotto, 4 rooms) | E5 (after it); E5 done + DIVE | Morrow: Shadow Lugia Lv 70 + Tentacruel / Sharpedo / Mantine / Lapras (trainer) | SEALED heart (7.7). Lore: a young Lugia, not the later game's XD001 | after |
| LQ09 | **Rayquaza** (Lv 72) | Skell, chief of the Collector's sky crew (new) | Highmesa Spire (section 9 #16), 6 floors | E6 Highmesa; Groudon purified + Kyogre snagged | Skell: Shadow Rayquaza Lv 72 + Altaria / Skarmory / Salamence (trainer) / Flygon | SEALED heart (7.7) | after |
| LQ10 | **Regirock** (Lv 66) | Crag, a Snagem vault digger (new) | Rock Vault under Sable Flats (section 9 #17, off R1) | E7 The Golem Vaults; E3 done + STRENGTH | Crag: Shadow Regirock Lv 66 + Golem / Steelix / Aggron | normal heart; large gauge | after |
| LQ11 | **Regice** (Lv 66) | Rime, Crag's sister (new) | Ice Vault in Highmesa's cold caves (section 9 #17, off R12) | E7 The Golem Vaults; E3 done + STRENGTH | Rime: Shadow Regice Lv 66 + Walrein / Glalie / Jynx | normal heart; large gauge | after |
| LQ12 | **Registeel** (Lv 68) | Vossler, remnant engineer (new) | Rustgate Deep Lab (section 9 #5) | E7 The Golem Vaults; E3 done + STRENGTH + FLASH | Vossler: Shadow Registeel Lv 68 + Magneton / Metang / Forretress / Aggron | SEALED heart (7.7) | after |
| LQ13 | **Jirachi** (Lv 66) | Vesk, the remnant's signals chief | Mesa Observatory (section 9 #9) | E8 Star Watch; E6 part 1; an event night | Vesk: Shadow Jirachi Lv 66 + Porygon2 / Magneton / Claydol / Lunatone | normal heart; very large gauge | after |
| LQ14 | **Deoxys** (Lv 70) | Marrick, Sable's former commander | Starfall Basin (section 9 #18) | E8 Star Watch; Jirachi snagged | Marrick: Shadow Deoxys Lv 70 + Solrock / Metang / Absol / Tyranitar | SEALED heart (7.7) | after |
| LQ15 | **Celebi** (Lv 68) | Fenn, the Collector's tracker (new) | Time Grove (section 9 #19) | E9 Relic Depths; 3 sealed hearts opened | Fenn: Shadow Celebi Lv 68 + Shiftry / Breloom / Ninjask | normal heart; very large gauge (E10 needs it purified) | after |
| LQ16 | **Ho-Oh** (Lv 72) | Cinder of the Collector's crew (new) | Mt. Battle Summit (section 9 #23) | E12 Summit and Cups; + saves: the moment the disc's Ho-Oh gift would come (all 48 disc Shadows purified) | Cinder: Shadow Ho-Oh Lv 72 + Houndoom / Camerupt / Ninetales / Magmar | normal heart; very large gauge. VANILLA saves keep the disc's gift unchanged | after |
| LQ17 | **Mew** (Lv 74) | the Collector (remnant leader) | the Collector's sand-crawler (section 9 #23), its vault | E13 The Collector; E2-E8 major beats | the Collector: Shadow Mew Lv 74 + Gengar / Metagross / Salamence / Tyranitar / Kangaskhan; he escapes after the battle (as E13) | SEALED heart (7.7) | after |
| LQ18 | **Mewtwo** (Lv 78) | Captain Vane of the retrieval team (new) | Glass Labyrinth (section 9 #24) | E14 The Glass Labyrinth; E13 done | Vane: Shadow Mewtwo Lv 78 + Alakazam / Gardevoir / Hypno / Mr. Mime | SEALED heart that needs a RADIANT POKeMON (the earlier R6 rule moves from the fight to the purification) | after |
| - | **Raikou** | the disc's own holder | main story | vanilla | the disc's battle | the disc's (Relic Stone) | before |
| - | **Entei** | the disc's own holder | main story | vanilla | the disc's battle | the disc's (Relic Stone) | before |
| - | **Suicune** | the disc's own holder | main story | vanilla | the disc's battle | the disc's (Relic Stone) | before |

**Quest steps** (each quest is a MAIN quest in the P*DA JOURNAL, opened by its gate):

* **LQ01 Frostvein Hollow** (Articuno): Tobin's lookout reports the valley springs freezing in summer; follow the frost line up the side trails; a Weather Unit scout (Shadow Snorunt) guards the boulder; inside: three ice-slide rooms, each with a frozen cooling pipe the unit laid into the rock; Halvard's chamber: the bird is chained to a cold-plant that pumps its chill into the valley.
* **LQ02 The Storm Mast** (Zapdos): the mast is the I6 relay: it is powered by a caged Shadow Zapdos; climb the mesa's three tiers; cut the mast's power junctions in order (gym 4 style power routing); a signals tech (Shadow Voltorb, Shadow Porygon) at each junction; the storm platform at the top.
* **LQ03 The Kiln Car** (Moltres): the freight line's night train carries a car that is hot to the touch; search the depot yard; Kilner's smugglers (Shadow Absol) hold the switch tower; B4's dark tunnels (FLASH) lead under the kiln yard; the kiln car: Moltres is its furnace.
* **LQ04 The Dry Season** (Groudon): as E4: the wells fail; vents and lava timing over six rooms; three lieutenants (Shadow Torkoal, Shadow Slugma); Kessit's pump hall over the magma.
* **LQ05 The Tide Cave** (Kyogre): the divers' pack (Shadow Sharpedo) raids the Cove's nets; tide-timing over 5 rooms (DIVE patches open at low tide); the drowned chamber: Kyogre held by a pressure cage.
* **LQ06 Nets over the Isles** (Latias): the lighthouse keeper's light shows a red shape caught in the poachers' nets; island hopping by SURF; Hask's crew on each isle; the netting yard on the last isle.
* **LQ07 The Wreck Reef** (Latios): purified-or-not, Latias calls to its partner across the reef; a chase over 3 rooms of the tilted wreck (the old 'chase' becomes boarding the ship); Rell's cabin.
* **LQ08 Silver in the Storm** (Lugia): the lighthouse storm (former E15 hint) is real: a ship sits inside the shoals' whirlpools; SURF between whirlpools; DIVE into the grotto under the ship; the ship's hold.
* **LQ09 Tethered Sky** (Rayquaza): the elders' three trials (as E6) open the Spire; 6 floors of wind currents; Collector scouts as minibosses; the roof: Rayquaza tethered to the crew's airship anchor.
* **LQ10 The Rock Vault** (Regirock): the gang's ledger (E3) names the vault; glyph puzzle (original script) + boulder rooms; Crag has already woken it with a Shadow brand.
* **LQ11 The Ice Vault** (Regice): glyph puzzle + ice-slide floors; Rime's camp in the vault.
  *(ICE r1, 2026-12-17, PROPOSED: the vault lies under THE NORTHREACH's glacier north of Agate - its sealed entrance is
  built in THE DEEP RIME with the RIME KEY (row 0x7E3B) from the key quest "The Rime Seal"; see 15.23. R12 / Highmesa are not built.)*
* **LQ12 The Deep Lab** (Registeel): security puzzles (as E7); Brask's guard (E2's leader) in the lab's upper floor; Vossler's test chamber.
* **LQ13 The Wishing Night** (Jirachi): the astronomers' star chart (as E8); on the event night Vesk's team (Shadow Porygon2) traps the falling star in the dome; the dome's catwalks.
* **LQ14 The Fallen Star** (Deoxys): the crater approach over 3 rooms (as E8); Vesk again at the rim; Marrick at the impact site.
* **LQ15 The Grove Hunt** (Celebi): the Relic Depths' upper rooms (as E9); Fenn has tracked Celebi to the grove and branded it; snag it; once purified Celebi carries Wes and Rui to the past (E10 is unchanged after that).
* **LQ16 Ashes on the Summit** (Ho-Oh): in a + save the summit's rainbow draws the Collector's crew first; climb the summit's 3 rooms; tournament masters help hold the stairs; Cinder's brand on the summit.
* **LQ17 The Collector's Prize** (Mew): board the crawler where it parks (R10 / R13 / R14); 6 rooms; the vault keepers (trainer POKeMON - the Hoenn starters moved to their own main quest MQH, D-DEX4 / 10.6a); the Collector's ace is a Shadow Mew from an overseas deal.
* **LQ18 The Glass Labyrinth** (Mewtwo): the labyrinth's mirror rooms (as E14); tracker -> psychic -> captain; the Collector's Shadow process did hold: Vane has recaptured it.

**Common rules for every legendary quest**

* **Boss scripting**: each boss is a + trainer row (new id) with an AI profile index into the disc's 261
  profiles, held items, scripted pre / mid / post scenes and optional **phase rules** (a team or field change at
  an HP threshold, the weather calls above) run by a ColoScript battle hook. The legendary is the boss's lead
  or ace; the snag is thrown in that battle (a knocked-out legendary follows 3.7: it returns once, about 5
  levels higher, in the quest area's revisit).
* **Moves**: SHADOW RUSH in slot 1 plus the species' level-up moves at its level (hidden until purified, as the
  disc does); a hand-picked boss set may replace them in balancing (P11). Nature and shiny: rolled as the disc's
  Shadow builder does (Nature46, then the SHINY ODDS roll of runmodes/Shiny1).
* **Co-op**: one Shadow copy per player (user decision 2026-12-15); each snags their own.
* **Nuzlocke**: the quest area is one area (any one POKeMON of the player's choice per area); the legendary may
  be that area's choice. The gift option does not apply (it is a snag).
* **Randomizer**: legendaries are kept (as the disc's), quest bosses' other POKeMON go through the trainer pass.
* **Data**: `plus/data/shadow/legendaries.lua` (quests) and `plus/data/shadow/roster.lua` (the Shadow rows).
* **Keys (user, 2026-12-17: "The LEGENDARY AREAS should be LOCKED behind KEYS received via NEW MAIN QUESTS")** - LEGENDS r5,
  `plus/legends/LegendKeys.lua`. Every legendary area's entrance (trail gate, door, road turn-off) stays shut until Wes
  holds that area's **KEY ITEM**, and each key comes from **its own MAIN quest** (journal entry, steps with map places,
  at least one battle and one TYPE PUZZLE with its no-soft-lock alternative) that **opens at the legendary area's own story
  gate** - so the legendary quest's gate is unchanged, the key quest sits in front of it. The pattern, for all 18:
  * the LEGENDARY quest declares `legendKey = { item, row, quest, keep, locks }`: `item` = the key item's key (name /
    description in `text/en/legend_keys.lua`, ns `items`); `row` = its + item row **0x7E30 + the LQ number** (0x7E31 ..
    0x7E42 reserved for LQ01-LQ18; plus/items/PlusItems' way: owned by a + flag, lent to the KEY ITEMS pocket while the
    bag is open, never in the slot's bag data); `quest` = the KEY QUEST's id (its own file; it sets `<quest>.key` when it
    hands the key over); `keep` = the **migration rule**; `locks` = entrances in overlays / + rooms (door, obstacle or
    trigger ids). A road turn-off's `roadMark.open` (legends/LegendRoad) gets the key too.
  * HAVE = `{ any = { <quest>.key, keep... } }` is ANDed into every lock (pure flags: the doors, gates and lines all agree).
  * **Migration**: a save that already went through the gate (any `keep` flag: the legendary quest started inside the area,
    or done) keeps access; on load it is given the key flag once and the key quest is marked done (so the journal does
    not offer a quest it no longer needs). A save that finished a legendary **always** keeps access (`<lq>.done` is in
    every `keep`).
  * A key quest on a road uses `roadAdds = { room, npcs, obstacles, triggers, props, legendSkins }` (road units; joined to
    ROAD's room at load, the road files stay ROAD's). A road gate with `block = { x, z0, z1, depth }` holds Wes on the
    road side of its fence line while shut (LegendField.roadBlocks; the hm gate's collider does not reach the road).
  * The shut entrance says why: the legendary's NOT YET reasons first, then who to ask (the key quest's giver), then which
    key it wants.

  | LQ | Key item (row) | Key quest | Giver (where) | Steps |
  |---|---|---|---|---|
  | LQ01 | WEATHER PASS (0x7E31) | lq01k "A Pass in the Ice" | RANGER CALLA (new; Mt. Battle's west lawn, at the old trail's chained gate) | CALLA -> the WEATHER UNIT COURIER (battle) -> his frozen cold case (FIRE `ice_wall`; loan GROWLITHE) -> CALLA reads the card |
  | LQ02 | MAST KEY (0x7E32) | lq02k "The Lineworkers' Key" | LINEWORKER TEO (new; R3 at the WATCHTOWER MESA trail mouth) | TEO -> the dead relay box (ELECTRIC `generator`, the disc's generator unit; loan) names the thief -> the WEATHER UNIT SIGNAL RUNNER (battle) -> TEO |
  | LQ03 | YARD KEY (0x7E33) | lq03k "The Yard Key" | SWITCHWOMAN DORRIT (new; R4 at the IRONHOLLOW DEPOT SPUR) | DORRIT -> the yard's key box under a Snagem crate (FIGHTING `heavy_crate`; loan) -> the SNAGEM LOOKOUT (battle) -> DORRIT |
  | LQ04-LQ18 | rows 0x7E34-0x7E42 reserved | one key quest each, same pattern | - | designed with each quest's own round; r5: key item rows 0x7E34-0x7E42 reserved, the key pattern in section 8 (keys) |

**Totals**: **21 legendaries in-game, all Shadow**: the disc's three beasts + 18 quests (3 before the credits,
15 after). None is cross-play only any more.

---

## 9. New and expanded areas

Every new destination gets a world-map row and a journey-clip choice
(`World34`). "Disc kit" means models, textures, props or rooms referenced
from the player's cache and arranged anew. An **edit layer** is a set of
changes (props hidden, added or moved; tint; lights; fog; NPC rows; music
row) applied over a referenced disc room. The disc geometry is never
copied. "New" means original assets in the + data (repo / packages).

| # | Area (original names) | Chapters | Rooms | Connection | Assets |
|---|---|---|---|---|---|
| 1 | Snagem hideout, before the opening | P1 | 4-5 (layer) + 1 new road | prologue only | disc hideout rooms + "before" layer |
| 2 | Sable Flats, relay huts, ranch | P2, E7 | 1 large + 3 | world map | new terrain, disc props |
| 3 | Phenac outskirts trail | I1 | 1 + camp | Phenac gate | new terrain, disc props |
| 4 | Phenac Waterworks | I2 | 5 | new door in Phenac | Under corridors, Phenac water material |
| 5 | Rustgate Mine + Deep Lab | I3, E7 | 7 + 4 | world map; mine-cart ride | Pyrite cave, Under tunnels, lab; new track |
| 6 | **Agate Hillside** (Agate Day-Care; DEX r2, built: `plus:agate_daycare`) | I4 | 1 meadow + 2 interiors + yard | a gate arch on Agate's lower green | Agate kit (bk_agate), M3_out atlas by reference, catalog trees / roots, disc characters + field POKeMON rows, residents' .pkx |
| 7 | Relic Hollow (Relic Circle) | I4 | 4 | behind the shrine | shrine + Agate cave kit; new carvings |
| 8 | Mt. Battle side trails | I5 | 2 | valley | valley kit, new terrain |
| 9 | Watchtower Mesa + Observatory | I6, E8 | 5 + 2 | world map | lab / garage kit; new mast and dome |
| 10 | Ironhollow Rail Depot, Under B4 | I7 | 4 + 1 | train; world map | subway / train / garage kit |
| 11 | Recovery cells (8) (POSTGAME r1: built, `plus:e2_*`, 3.5 E2 as built) | E2 | 8 | 4 town buildings (S1, M2 x2, D1) + 4 road mouths (R1, R2, R5 x2); map pins per step | disc kits by reference + postgame/CellKit's dressing |
| 12 | Snagem hideout, rebuilt | E3 | 5 | world map | disc kit + new scaffolding |
| 13 | Sunscar Caldera | E4 | 6 | world map | crater stage kit + Mt. Battle rocks; new lava |
| 14 | Saltwind Cove + Isles | E5 | 6 | world map; boat ride | mostly new; disc water material |
| 15 | Saltwind Deep | E5 | 5 | isles | new sea cave + disc cave kit |
| 16 | Highmesa plateau + Spire | E6 | 3 + 6 | world map | new terrain; Realgam / shrine pieces |
| 17 | Golem Vaults (Rock, Ice) | E7 | 6 | Sable Flats; Highmesa | cave kit + new glyph walls |
| 18 | Starfall Basin | E8 | 3 | world map | new crater terrain |
| 19 | Relic Depths (upper + lower) + Time Grove | E9, E11 | 6 + 2 | below Relic Hollow | shrine kit + new grove |
| 20 | **Green Age valley** (past) | E10 | 2 (layer: Agate + Relic Stone) + 2 new forest | Celebi (Time Grove) | disc Agate rooms + "Green Age" layer (village hidden, river / forest terrain, green tint, era NPCs, sky) |
| 21 | **Founding-era Phenac and Pyrite** (past) | E10 | 2 (layer) + 1 new ranch | Celebi | disc Phenac outdoor and Pyrite cave entry + "Founding" layer (unbuilt plazas, scaffolding, old signs) |
| 22 | **The future ridge** | E10 | 1 | Celebi (once) | new terrain + sky |
| 23 | Mt. Battle Summit; the Collector's sand-crawler | E12, E13 | 3; 6 | above zone 3; moving pin | valley kit; new crawler + lab kit |
| 24 | **Glass Labyrinth** | E14 | 5 | world map (after E13) | new glass terrain; disc crystal / lab props; mirror-room portals |
| 25 | **Frostvein Hollow** (DEX r1, LQ01 Articuno) | I5 | 4 | a STRENGTH boulder at the end of the Mt. Battle side trails | Mt. Battle cave / valley kit; ice-slide floors; the Weather Unit's cold-plant pipes |
| 26 | **Wreck Reef** (DEX r1, LQ07 Latios) | E5 | 3 | SURF from the Saltwind Isles | a tilted, half-sunk ship (lab / garage kit + Phenac water material) |
| 27 | **Whirl Shoals** + grotto (DEX r1, LQ08 Lugia) | E5 (after) | 4 | SURF past the Isles; DIVE into the grotto | open sea with whirlpools; sea-cave kit; the gang's ship |
| 28 | **The Brood Works** (DEX r2, D-DEX4: the Hoenn starters, main quest MQH) | I5 | 5 | a dry gully off R5 east of the Tobin River (STRENGTH rockfall) | Cipher lab / garage kit + Mt. Battle rock walls; original incubator racks and the Shadow lamp |
| 29 | **Bloomvale Basin** (DEX r2, D-DEX3: evolved forms) | E6 | 1 + pond | ROCK CLIMB down from the Highmesa's north rim (off R12) | new green basin terrain; Agate / relic forest pieces |
| 30 | **Ember Steppe** (DEX r2, D-DEX3) | E4 | 1 + springs | off R10 before the caldera | new scorched-grass terrain; Mt. Battle rocks; hot-spring pools (disc water) |
| 31 | **Tidewrack Atoll** (DEX r2, D-DEX3) | E5 (after) | 2 | SURF beyond the Whirl Shoals | reef ring + wreckage; Saltwind kit; a lighthouse stump |
| 32 | **Dragonspine Rift** (DEX r2, D-DEX3) | after E14 | 2 | past the Glass Flats (R14) | crystal fault terrain; disc crystal / lab props |
| 33 | **THE NORTHREACH** (ICE r1, 15.23; user 2026-12-17) | after the credits | 1 road + 3 interiors + 2 caverns | AGATE's map edge (FROSTLINE ROAD) / FLY / FAST TRAVEL | original terrain / ice / snow / aurora; disc pieces, kits, characters, stages by reference |
| 37 | **The Umbral Works** (UMBRAL r1, chapter E17; section 21) | E17 | 8 + pump house | the WATER BOARD pump house east of the Cipher Lab's gate (D1_out), its freight lift | the Cipher lab's panels (D1_labo_B1) and machinery, the Under kit, terminals as animated sets (DiscSets); ORIGINAL tanks / tubes / pods / trenches / film / darkness (plus/umbral, built in code) |
| 36 | **The Glass Annex** (DISC HUNT r1, side quest "The Annex Line"; 17.21) | I6b (1101 + 3 badges) | 3 | TALLO's freight UFO from the Under (M4_out) with the ANNEX DISK | Realgam's glass tubes / tube hubs / entrance plaza, the tower hall's look, the Cipher lab; the disc's UFO, tube-lift capsule, shutters, pistons, glass doors, terminals as animated sets (plus/dischunt/DiscSets) |

**Expanded existing places** (new doors, NPC rows and props only):

* Outskirt Stand: Corra's counter.
* Phenac: stadium wing; the historian's office.
* Pyrite: alleys and a quest board.
* Agate: the request board and the trading club.
* The Under: the freight platform.
* Realgam: the cups lobby.

**Totals**: **24 areas**, about **85-120 new rooms**, roughly 60% disc kit
or edit layers and 40% new.

---

## 10. POKeMON availability

> **Rewritten by DEX round 1 (2026-12-16)** from the user's request: wild POKeMON differ on every road that
> leads to another area; ALL species are catchable in COLOSSEUM+, either Shadow or wild; legendaries are
> Shadows with their own main quests (section 8). The plan below is also DATA: `plus/data/encounters/dex_plan.lua`
> (areas, routes, every species' method), the tables `dex_roads / dex_areas / dex_post.lua`, the Shadow roster
> `plus/data/shadow/roster.lua`; `tests/colosseum_dex1_test.lua` checks that the doc's claims hold.

### 10.1 What the disc already has

* **Models**: battle models for **all 386 species** (FRONT r2c: every species row maps to its own pkx archive;
  Unown's letters count as one). The Pokedex / Strategy Memo shows the 386 (user decision: dex = species with
  disc models). No stand-ins are needed.
* Species, moves, learnsets, evolutions, gender and catch data for all 386 come from the player's own disc at
  run time. The data files name species by the disc's **species index** (Gen 1-2 = national number; Hoenn = the
  GBA games' internal order, 277-411) with the national number beside it (`dex`); no disc table is copied.
* The disc's own sources: the starter pair (Espeon, Umbreon), its 48 Shadow POKeMON (main story, canon holders),
  the story gift (Plusle) and the Mt. Battle Ho-Oh gift (vanilla saves).

### 10.2 Rules (user, 2026-12-16)

1. **Every one of the 386 is obtainable in one COLOSSEUM+ save**, by a method the plan names: WILD (which road
   segment / area, method, time of day), SHADOW (holder, chapter, level), or GIFT / EGG / EVOLUTION-ONLY (the
   catchable base form is named).
2. **Every road segment and every area has its OWN tables** fitting its biome, with at least one **signature
   species** found nowhere else, and no two areas share the same species set.
3. **Levels follow the story** (10.4): the chapter's band, the gyms' levels (16.2), the post-game bands above 50.
4. **Version-style rarity**: each table has common / uncommon / rare weights (the % column in 10.5); evolved
   stages and rare entries sit 1-4 levels above the band's floor.
5. **No species only by trading**: the twelve GBA trade evolutions (Alakazam, Machamp, Golem, Gengar, Steelix,
   Scizor, Politoed, Slowking, Kingdra, Porygon2, Huntail, Gorebyss) are each wild or Shadow somewhere.
6. **Legendaries are all Shadow** (section 8).
7. Off the bike only (OR3): road tables roll on foot, by the biome zone under Wes (15.4) and the clock's phase.

### 10.3 Methods and counts

| Method | Lore reason | Port pieces | Species (primary method) |
|---|---|---|---|
| **Wild** (walk by biome / time, SURF, DIVE, ROCK SMASH, fishing, swarm, one static) | Orre's hardy desert, shore, mountain and relic species; the past eras (E10) | PlusBattle wild + PlusCatch; RoadZones biomes; HmSurf water; DexRoute | **251** |
| **+ Shadow** | Cipher's remnant, the Snagem gang's remnants and the Collector steal POKeMON (and the legendaries) | + Shadow rows (roster), snag, purification | **28** (18 legendaries) |
| **Disc Shadow** | the main story's 48 | the disc's rows (by reference) | **30** (incl. the beasts; the other 18 disc Shadows are also wild) |
| **Gift / fossil** | the starter pair, the story gift, fossils revived by the E12 Fossil Reviver | Gift27 / ColoMake; Reviver (missing) | **8** |
| **Egg** (Agate Day-Care, I4) | babies and the Johto starters from their snagged / caught parents | section 6.4 (built, DEX r2) | **13** |
| **Evolution only** | the base form is obtainable | Evo30 (level / stone / friendship) | **56** |
| **Total** | | | **386** |

Species that have a second source are listed in 10.9 ('also'): e.g. 18 of the disc's 48 Shadows are also wild,
and several wild species are also + Shadows of an interlude cell.

### 10.4 Level curve (bands per chapter)

| Stage of the story | Areas | Wild band | Shadows | For reference (16.2) |
|---|---|---|---|---|
| P2 / I1 (to Phenac, Phenac) | R1, R2, Wash-Bend Oasis | 16-26 | 24 | the starter pair ~Lv 25 |
| I2 / I3 (Phenac, Pyrite) | R3, R4, RU, Waterworks, Rustgate, quarry trail, Old Well | 22-34 | 27-34 | gym 1: 29-31 / ace 34 (round 9) |
| I4 / I5 (Agate, Mt. Battle) | R5, Relic Hollow, Mt. Battle trails, Frostvein Hollow | 28-44 | 40-44 | gym 2: 28-31 / ace 34 (round 9 playtest) |
| I6 / I7 (the Under, the lab) | R6, R7, Watchtower Mesa, Ironhollow | 30-44 | 41-48 | gym 3: 39-42 / ace 45 (round 9) |
| I8 (before Realgam) | R8, R9, slot cave, Saltwind Cove, sea route, Driftwood Isle | 40-50 | 42-44 | gym 4: 44-47 / ace 50 (round 9) |
| E2-E5 | R10, R11, caldera, isles, Saltwind Deep, Whirl Shoals | 50-66 | 55-70 | gym 5: 62-65 / 68 |
| E6-E9 | R12, R13, Highmesa, Spire, vaults, deep lab, Starfall, Relic Depths, Time Grove | 56-66 | 62-72 | gyms 6-7: 65-71 / 71-74 |
| E10 (eras) | Green Age valley, Founding ranch | 50-58 | - | revisits daily |
| E11-E14 | Relic Depths lower, Summit, R14, Glass Labyrinth | 66-75 | 72-78 | gym 8: 71-75 / 78 |

### 10.5 Every road segment and area

`status`: **built** = the road / room exists now (its older table refs are routed to these tables at the wild
start, `plus/dex/DexRoute`); **planned** = data ready, the segment / room comes with ROAD / later rounds (they
reference `dex_<file>.<area>_<table>` directly). Percentages are the table weights. **Signature** = species no
other area has.

| Area (id) | Chapter | Lv | Status | Tables (method, time: species %) | Signature |
|---|---|---|---|---|---|
| **R1 The Long Road** (`r1`) | P2 | 16-22 | built | `sand` (walk, day): Sandshrew 44%, Trapinch 33%, Diglett 22%<br>`hardpan` (walk, day): Zigzagoon 40%, Taillow 30%, Natu 20%, Phanpy 10%<br>`rock` (walk, any): Geodude 62%, Cubone 25%, Onix 12%<br>`night` (walk, night): Zubat 44%, Poochyena 33%, Sandshrew 22%<br>`spring` (surf, any): Marill 44%, Wooper 33%, Psyduck 22% | Natu, Poochyena, Taillow, Trapinch, Zigzagoon |
| **R2 The Wash Road** (`r2`) | I1 | 20-26 | built | `sand` (walk, day): Vulpix 38%, Cacnea 38%, Sandshrew 25%<br>`hardpan` (walk, day): Growlithe 33%, Doduo 22%, Linoone 22%, Diglett 22%<br>`rock` (walk, any): Geodude 50%, Baltoy 25%, Gligar 25%<br>`night` (walk, night): Houndour 38%, Murkrow 38%, Zubat 25%<br>`pool` (surf, any): Wooper 38%, Psyduck 38%, Barboach 25% | Cacnea, Growlithe, Vulpix |
| **Wash-Bend Oasis (R2)** (`oasis_r2`) | I1 | 20-26 | built | `shore` (walk, day): Surskit 33%, Oddish 33%, Lotad 33%<br>`night` (walk, night): Hoothoot 38%, Spinarak 38%, Oddish 25%<br>`surf` (surf, any): Lotad 44%, Psyduck 33%, Goldeen 22%<br>`fish` (fish, any): Magikarp 60%, Goldeen 30%, Barboach 10% | Surskit |
| **Wash-Bend Spring (DIVE)** (`oasis_r2_deep`) | I1 | 24-30 | built | `dive` (dive, any): Barboach 50%, Poliwag 38%, Whiscash 12% | Whiscash |
| **R3 The Dust Road** (`r3`) | I3 | 22-28 | planned | `sand` (walk, day): Spinda 38%, Ekans 38%, Sandshrew 25%<br>`hardpan` (walk, day): Spearow 50%, Sentret 38%, Doduo 12%<br>`rock` (walk, any): Spoink 38%, Baltoy 38%, Geodude 25%<br>`night` (walk, night): Gastly 38%, Hoothoot 38%, Zubat 25% | Sentret, Spearow, Spinda, Spoink |
| **The Train Wreck (R3 stop)** (`wreck`) | I3 | 24-30 | planned | `day` (walk, day): Rattata 57%, Magnemite 29%, Voltorb 14%<br>`night` (walk, night): Shuppet 44%, Duskull 33%, Gastly 22% | Duskull, Shuppet |
| **RU The Under Spur** (`ru`) | I7 | 26-30 | built | `sand` (walk, day): Diglett 38%, Koffing 38%, Meowth 25%<br>`rock` (walk, any): Geodude 43%, Whismur 29%, Magnemite 29%<br>`night` (walk, night): Raticate 43%, Gastly 29%, Zubat 29% | Whismur |
| **R4 The Mine Road** (`r4`) | I3 | 24-30 | built | `sand` (walk, day): Cubone 38%, Ponyta 38%, Sandshrew 25%<br>`hardpan` (walk, day): Machop 43%, Nincada 29%, Phanpy 29%<br>`rock` (walk, any): Geodude 43%, Rhyhorn 43%, Larvitar 14%<br>`night` (walk, night): Gastly 43%, Houndour 29%, Murkrow 29%<br>`green` (walk, day): Oddish 30%, Seedot 30%, Sunkern 20%, Hoppip 20%<br>`green_night` (walk, night): Spinarak 43%, Oddish 29%, Hoothoot 29%<br>`well` (surf, any): Poliwag 38%, Goldeen 38%, Marill 25%<br>`fish` (fish, any): Magikarp 50%, Poliwag 30%, Goldeen 20% | Hoppip, Larvitar, Machop, Rhyhorn, Seedot, Sunkern |
| **Old Well Cave (R4 stop)** (`oldwell_cave`) | I3 | 28-32 | planned | `floor` (walk, any): Paras 38%, Zubat 38%, Geodude 25% | Paras |
| **Quarry Trail (behind gym 1)** (`quarry`) | I3 | 28-32 | planned | `rock` (walk, any): Geodude 57%, Nosepass 29%, Shuckle 14%<br>`smash` (smash, any): Geodude 62%, Shuckle 25%, Nosepass 12% | Shuckle |
| **Phenac Waterworks** (`waterworks`) | I2 | 28-32 | planned | `floor` (walk, any): Grimer 30%, Gulpin 30%, Koffing 20%, Rattata 20%<br>`surf` (surf, any): Corphish 38%, Psyduck 38%, Goldeen 25%<br>`fish` (fish, any): Magikarp 71%, Corphish 29% | Grimer, Gulpin |
| **Rustgate Mine** (`rustgate`) | I3 | 30-34 | planned | `floor` (walk, any): Aron 33%, Sableye 22%, Zubat 22%, Geodude 22%<br>`deep` (walk, any): Graveler 38%, Dugtrio 25%, Onix 25%, Loudred 12%<br>`smash` (smash, any): Graveler 60%, Geodude 40% | Aron |
| **Relic Hollow** (`relic_hollow`) | I4 | 32-36 | built (LIGHT r2 / r3: the Root Gallery's zone, day / night) | `day` (walk, day): Unown 40%, Abra 20%, Ralts 20%, Baltoy 20%<br>`night` (walk, night): Unown 38%, Drowzee 38%, Misdreavus 25% | Abra, Ralts |
| **R5 The Valley Road** (`r5`) | I5 | 28-34 | built | `sand` (walk, day): Teddiursa 33%, Mankey 33%, Jigglypuff 22%, Yanma 11%<br>`hardpan` (walk, day): Nidoran F 33%, Nidoran M 33%, Phanpy 22%, Girafarig 11%<br>`rock` (walk, any): Geodude 50%, Graveler 33%, Skarmory 17%<br>`night` (walk, night): Hoothoot 33%, Spinarak 33%, Oddish 22%, Misdreavus 11%<br>`shore` (walk, day): Psyduck 33%, Wooper 33%, Slowpoke 22%, Lombre 11%<br>`river` (surf, any): Goldeen 33%, Poliwhirl 22%, Marill 22%, Lombre 22%<br>`fish` (fish, any): Magikarp 50%, Barboach 30%, Seaking 10%, Feebas 10%<br>`spring` (surf, any): Roselia 43%, Marill 43%, Politoed 14% | Feebas, Girafarig, Jigglypuff, Mankey, Nidoran F, Nidoran M, Politoed, Roselia, Slowpoke, Teddiursa, Yanma |
| **Mt. Battle side trails** (`mtb_trails`) | I5 | 34-40 | planned | `day` (walk, day): Pidgeotto 27%, Primeape 18%, Machoke 18%, Vigoroth 18%, Hitmonlee 9%, Hitmonchan 9%<br>`night` (walk, night): Golbat 33%, Nidorina 22%, Nidorino 22%, Misdreavus 22% | Hitmonchan, Hitmonlee, Machoke, Nidorina, Nidorino, Pidgeotto, Vigoroth |
| **Frostvein Hollow (Articuno)** (`frostvein`) | I5 | 38-44 | planned | `floor` (walk, any): Swinub 33%, Snorunt 33%, Sneasel 22%, Jynx 11% | Snorunt, Swinub |
| **R6 The Lab Track** (`r6`) | I6 | 30-35 | built | `sand` (walk, day): Electrike 43%, Ekans 29%, Magnemite 29%<br>`rock` (walk, any): Voltorb 43%, Gligar 29%, Geodude 29%<br>`night` (walk, night): Drowzee 33%, Murkrow 33%, Houndour 33% | Electrike |
| **Watchtower Mesa (Zapdos)** (`mesa`) | I6 | 38-44 | planned | `day` (walk, day): Pikachu 25%, Minun 25%, Xatu 25%, Grumpig 25%<br>`night` (walk, night): Clefairy 50%, Magnemite 33%, Electabuzz 17%<br>`rock` (walk, any): Graveler 50%, Magneton 33%, Electabuzz 17% | Electabuzz, Minun, Pikachu |
| **R7 The Rail Line** (`r7`) | I7 | 36-42 | planned | `hardpan` (walk, day): Raticate 50%, Linoone 33%, Manectric 17%<br>`rock` (walk, any): Graveler 43%, Loudred 29%, Onix 29%<br>`night` (walk, night): Golbat 43%, Haunter 29%, Mightyena 29% | Manectric |
| **Ironhollow Rail Depot + Under B4 (Moltres)** (`ironhollow`) | I7 | 38-44 | planned | `yard` (walk, any): Meowth 33%, Weezing 22%, Magneton 22%, Muk 11%, Electrode 11%<br>`b4` (walk, any): Swalot 25%, Loudred 25%, Golbat 25%, Raticate 25% | Swalot |
| **R8 The Tower Road** (`r8`) | I8 | 40-44 | built | `sand` (walk, day): Sandslash 38%, Snubbull 38%, Arbok 25%<br>`rock` (walk, any): Graveler 50%, Gligar 33%, Lairon 17%<br>`night` (walk, night): Persian 33%, Haunter 33%, Golbat 33% | Persian, Snubbull |
| **R9 The Canyon Road** (`r9`) | I8 | 40-45 | built | `sand` (walk, day): Fearow 43%, Marowak 29%, Sandslash 29%<br>`rock` (walk, any): Graveler 50%, Onix 33%, Pupitar 17%<br>`night` (walk, night): Mightyena 50%, Golbat 33%, Misdreavus 17% | Marowak, Pupitar |
| **Canyon Slot Cave (R9 stop)** (`slot_cave`) | I8 | 40-45 | planned | `floor` (walk, any): Mawile 25%, Sableye 25%, Lairon 25%, Dugtrio 25% | Mawile |
| **Saltwind Cove** (`cove`) | I8 | 40-46 | built | `beach` (walk, day): Wingull 44%, Krabby 33%, Corphish 22%<br>`night` (walk, night): Staryu 50%, Krabby 33%, Wingull 17%<br>`surf` (surf, any): Tentacool 44%, Horsea 22%, Wingull 22%, Corsola 11%<br>`fish` (fish, any): Magikarp 40%, Tentacool 20%, Horsea 20%, Remoraid 20% | Horsea |
| **Saltwind Sea Route** (`sea1`) | I8 | 42-50 | planned | `surf` (surf, any): Tentacool 30%, Pelipper 20%, Carvanha 20%, Wailmer 20%, Mantine 10%<br>`fish` (fish, any): Magikarp 33%, Qwilfish 17%, Shellder 17%, Luvdisc 17%, Remoraid 17%<br>`dive` (dive, any): Chinchou 43%, Corsola 29%, Luvdisc 29%<br>`swarm` (swarm, any): Lapras 100% | Carvanha, Lapras, Luvdisc, Qwilfish, Shellder, Wailmer |
| **Driftwood Isle (the island town's isle)** (`isle1`) | I8 | 42-50 | planned | `land` (walk, day): Exeggcute 38%, Kingler 25%, Wingull 25%, Squirtle 12%<br>`night` (walk, night): Staryu 50%, Krabby 33%, Hoothoot 17% | Exeggcute, Squirtle |
| **R10 The Caldera Road** (`r10`) | E4 | 52-58 | planned | `sand` (walk, day): Numel 43%, Donphan 29%, Torkoal 29%<br>`rock` (walk, any): Graveler 43%, Rhydon 29%, Slugma 29%<br>`night` (walk, night): Houndoom 20%, Mightyena 40%, Golbat 40% | Donphan, Houndoom, Numel, Rhydon, Slugma |
| **Sunscar Caldera (Groudon)** (`caldera`) | E4 | 56-62 | planned | `vents` (walk, any): Magmar 18%, Magcargo 18%, Camerupt 18%, Torkoal 18%, Golem 18%, Charmander 9%<br>`smash` (smash, any): Golem 67%, Magcargo 33% | Camerupt, Charmander, Magcargo, Magmar |
| **R11 The Coast Road** (`r11`) | E5 | 50-56 | planned | `sand` (walk, day): Farfetch'd 40%, Linoone 40%, Castform 20%<br>`shore` (walk, day): Crawdaunt 25%, Masquerain 25%, Quagsire 25%, Lombre 25%<br>`night` (walk, night): Volbeat 40%, Illumise 40%, Noctowl 20%<br>`lagoon` (surf, any): Golduck 29%, Seaking 29%, Lombre 29%, Barboach 14%<br>`static` (static, any): Snorlax 100% | Castform, Crawdaunt, Farfetch'd, Illumise, Quagsire, Snorlax, Volbeat |
| **Saltwind Isles (Latias, Latios)** (`isles`) | E5 | 52-58 | planned | `land` (walk, day): Exeggutor 25%, Slowbro 25%, Kingler 25%, Spheal 25%<br>`night` (walk, night): Seel 29%, Sealeo 29%, Staryu 29%, Golduck 14%<br>`surf` (surf, any): Tentacruel 33%, Pelipper 22%, Sealeo 22%, Mantine 22%<br>`fish` (fish, any): Gyarados 14%, Sharpedo 29%, Seaking 29%, Octillery 29% | Exeggutor, Gyarados, Sealeo, Seel, Slowbro, Spheal |
| **Saltwind Deep (Kyogre)** (`deep`) | E5 | 56-62 | planned | `dive` (dive, any): Clamperl 30%, Chinchou 20%, Lanturn 20%, Huntail 10%, Gorebyss 10%, Relicanth 10%<br>`cave` (walk, any): Golbat 33%, Seadra 33%, Slowking 17%, Dewgong 17%<br>`surf` (surf, any): Seadra 33%, Kingdra 17%, Milotic 17%, Lanturn 33% | Clamperl, Gorebyss, Huntail, Kingdra, Milotic, Seadra, Slowking |
| **Whirl Shoals (Lugia)** (`whirl`) | E5 | 60-66 | planned | `surf` (surf, any): Tentacruel 25%, Wailord 25%, Sharpedo 25%, Mantine 25%<br>`dive` (dive, any): Relicanth 17%, Lanturn 33%, Octillery 33%, Dragonair 17% | Dragonair, Wailord |
| **R12 The Highmesa Climb** (`r12`) | E6 | 56-62 | planned | `rock` (walk, any): Zangoose 29%, Swellow 29%, Primeape 29%, Skarmory 14%<br>`night` (walk, night): Absol 20%, Noctowl 40%, Golbat 40% | Absol, Swellow, Zangoose |
| **Highmesa plateau** (`highmesa`) | E6 | 58-64 | planned | `grass` (walk, day): Tropius 22%, Altaria 22%, Kangaskhan 11%, Grumpig 22%, Dodrio 22%<br>`night` (walk, night): Noctowl 40%, Xatu 40%, Clefable 20% | Dodrio, Kangaskhan, Tropius |
| **Highmesa Spire (Rayquaza)** (`spire`) | E6 | 62-66 | planned | `floors` (walk, any): Chimecho 38%, Altaria 25%, Fearow 25%, Pidgeot 12% | Chimecho, Pidgeot |
| **Ice Vault (Regice)** (`icevault`) | E7 | 62-66 | planned | `floor` (walk, any): Piloswine 20%, Glalie 20%, Dewgong 20%, Jynx 20%, Sneasel 20% | Glalie, Piloswine |
| **Rock Vault (Regirock)** (`rockvault`) | E7 | 60-64 | planned | `floor` (walk, any): Lairon 29%, Nosepass 29%, Claydol 29%, Steelix 14%<br>`smash` (smash, any): Graveler 75%, Golem 25% | Steelix |
| **Rustgate Deep Lab (Registeel)** (`deeplab`) | E7 | 62-66 | planned | `floor` (walk, any): Magneton 22%, Electrode 22%, Muk 22%, Weezing 22%, Aggron 11% | Aggron |
| **R13 The Star Trail** (`r13`) | E8 | 58-63 | planned | `sand` (walk, day): Seviper 33%, Arbok 33%, Sandslash 33%<br>`night` (walk, night): Cacturne 43%, Mightyena 29%, Golbat 29% | Seviper |
| **Starfall Basin (Deoxys)** (`starfall`) | E8 | 60-65 | planned | `day` (walk, day): Solrock 43%, Claydol 29%, Graveler 29%<br>`night` (walk, night): Lunatone 50%, Clefairy 33%, Clefable 17% | Lunatone, Solrock |
| **Relic Depths, upper** (`depths_up`) | E9 | 60-65 | planned | `floor` (walk, any): Unown 25%, Kadabra 17%, Wobbuffet 17%, Banette 17%, Dusclops 17%, Parasect 8% | Kadabra, Parasect |
| **Time Grove (Celebi)** (`timegrove`) | E9 | 62-66 | planned | `grove` (walk, day): Kirlia 25%, Kecleon 25%, Slakoth 25%, Chansey 12%, Bellossom 12%<br>`night` (walk, night): Hoothoot 33%, Venomoth 33%, Dustox 17%, Beautifly 17% | Beautifly, Bellossom, Chansey, Dustox, Kecleon, Kirlia, Slakoth, Venomoth |
| **Green Age valley (past)** (`greenage`) | E10 | 50-58 | planned | `forest` (walk, day): Caterpie 20%, Weedle 20%, Wurmple 20%, Shroomish 13%, Pineco 13%, Bulbasaur 7%, Scyther 7%<br>`meadow` (walk, day): Bellsprout 23%, Ledyba 23%, Gloom 15%, Nuzleaf 15%, Tangela 15%, Lickitung 8%<br>`night` (walk, night): Venonat 33%, Nincada 22%, Spinarak 22%, Kakuna 11%, Metapod 11%<br>`pond` (walk, day): Lotad 43%, Masquerain 29%, Poliwag 29%<br>`river` (surf, any): Poliwhirl 29%, Azumarill 14%, Goldeen 29%, Psyduck 29% | Azumarill, Bellsprout, Bulbasaur, Caterpie, Gloom, Kakuna, Ledyba, Lickitung, Metapod, Nuzleaf, Pineco, Scyther, Shroomish, Tangela, Venonat, Weedle, Wurmple |
| **Founding-era ranch (past)** (`founding`) | E10 | 50-58 | planned | `ranch` (walk, day): Pidgey 23%, Tauros 15%, Mareep 15%, Ponyta 15%, Skitty 15%, Rapidash 8%, Eevee 8%<br>`night` (walk, night): Rattata 33%, Meowth 33%, Hoothoot 33% | Eevee, Mareep, Pidgey, Rapidash, Skitty, Tauros |
| **Relic Depths, lower** (`depths_low`) | E11 | 66-70 | planned | `floor` (walk, any): Gengar 22%, Dusclops 22%, Banette 22%, Hypno 22%, Wobbuffet 11% | Gengar |
| **Mt. Battle Summit (Ho-Oh)** (`summit`) | E12 | 66-72 | planned | `ridge` (walk, any): Machamp 25%, Hariyama 25%, Medicham 25%, Primeape 25% | Hariyama, Machamp, Medicham |
| **R14 The Glass Flats** (`r14`) | E14 | 66-72 | planned | `sand` (walk, day): Flygon 33%, Vibrava 33%, Sandslash 33%<br>`night` (walk, night): Cacturne 33%, Banette 33%, Golbat 33% | Flygon, Vibrava |
| **Glass Labyrinth (Mewtwo)** (`glasslab`) | E14 | 70-75 | planned | `floor` (walk, any): Ditto 29%, Mr. Mime 29%, Hypno 29%, Alakazam 14% | Alakazam, Ditto, Mr. Mime |

### 10.5a The evolved-form areas (DEX round 2, user decision D-DEX3)

The 56 evolution-only species keep evolution as their PRIMARY method (10.8), but 33 of them ALSO roam wild in four
new late, harder areas (section 9 #29-#32), each grown form in ONE area (its signature). Data:
`plus/data/encounters/dex_evo.lua`; plan species carry `wildToo = { area }` (DexCheck: listed <-> in the tables).
The starter lines, the fossil lines, the Eevee stones and Shedinja stay evolution-only (raising them is the point).

| Area (id) | Chapter | Lv | Status | Tables (method, time: species %) |
|---|---|---|---|---|
| **Ember Steppe** (`embersteppe`) | E4 | 54-60 | planned | `flats` (walk, day): Arcanine 25%, Ninetales 25%, Nidoking 12%, Nidoqueen 12%, Slaking 12%<br>`night` (walk, night): Raichu 33%, Exploud 33%, Nidoking 17%, Nidoqueen 17%<br>`springs` (surf): Poliwrath 100% |
| **Bloomvale Basin** (`bloomvale`) | E6 | 58-64 | planned | `meadow` (walk, day): Butterfree 17%, Vileplume 17%, Jumpluff 17%, Breloom 17%, Weepinbell 17%, Victreebel 8%, Silcoon 8%<br>`canopy` (walk, night): Beedrill 29%, Shiftry 29%, Ninjask 29%, Cascoon 14%<br>`pond` (surf): Ludicolo 100% |
| **Tidewrack Atoll** (`tidewrack`) | E5 (after) | 60-66 | planned | `beach` (walk, day): Wigglytuff 29%, Delcatty 29%, Ampharos 29%, Blissey 14%<br>`night` (walk, night): Starmie 50%, Crobat 50%<br>`surf` (surf): Cloyster 40%, Walrein 40%, Starmie 20% |
| **Dragonspine Rift** (`dragonspine`) | after E14 | 68-74 | planned | `floor` (walk, any): Shelgon 30%, Metang 30%, Gardevoir 20%, Salamence 10%, Dragonite 10% |
### 10.6 The + Shadow roster

New Shadow POKeMON (the disc's 48 are unchanged). Holders are new characters (3.2). Moves: SHADOW RUSH + the
level-up moves at that level; purification `relic` = heart gauge + Relic Stone, `sealed` = 7.7 first. Co-op:
one copy per player; Nuzlocke: the snag uses the area named.

| Species | Lv | Holder | Area | Chapter, gate | Purification |
|---|---|---|---|---|---|
| Houndour | 24 | Peon Dace | r2 | I1; Rui joins | relic |
| Trapinch | 24 | Peon Dace | r2 | I1; Rui joins | relic |
| Doduo | 27 | Checkpoint #1 patrol | r3 | I3; Pyrite's marker | relic |
| Grimer | 29 | Peon Sluice (waterworks foreman) | waterworks | I2; the stadium won | relic |
| Koffing | 29 | Peon Sluice (waterworks foreman) | waterworks | I2; the stadium won | relic |
| Magnemite | 30 | Peon Sluice (waterworks foreman) | waterworks | I2; the stadium won | relic |
| Numel | 32 | Gravel (Snagem mine boss) | rustgate | I3; Pyrite Colosseum won | relic |
| Baltoy | 32 | Gravel (Snagem mine boss) | rustgate | I3; Pyrite Colosseum won | relic |
| Onix | 34 | Gravel (Snagem mine boss) | rustgate | I3; Pyrite Colosseum won | relic |
| Electrike | 32 | Checkpoint #2 patrol | r6 | I6; the lab's marker | relic |
| Snorunt | 40 | Weather Unit scout | frostvein | I5; Dakim beaten + badge 2 | relic |
| **Articuno** | 44 | Admin Halvard (Cipher Weather Unit) | frostvein | I5; Dakim beaten + badge 2 | relic |
| Voltorb | 41 | Signals tech | mesa | I6; the Under's lab chain + badge 3 | relic |
| Porygon | 42 | Signals tech | mesa | I6; the Under's lab chain + badge 3 | relic |
| **Zapdos** | 46 | Liesel (Weather Unit storm lead) | mesa | I6; the Under's lab chain + badge 3 | relic |
| Absol | 44 | Kilner's smugglers | ironhollow | I7; the subway ride + badge 3 | relic |
| **Moltres** | 48 | Kilner (Snagem smuggler boss) | ironhollow | I7; the subway ride + badge 3 | relic |
| Pinsir | 44 | Checkpoint #3 patrol | r8 | I8; Realgam's marker | relic |
| Mawile | 42 | the gang's old lookout | r9 | I8; the hideout's marker | relic |
| Dratini | 55 | Brask's cell 2 | cells | E2; E1 | relic |
| Bagon | 55 | Brask's cell 4 | cells | E2; E1 | relic |
| Beldum | 55 | Brask's cell 6 | cells | E2; E1 | relic |
| Scizor | 58 | Brask | cells | E2; E1 (cell 8) | relic |
| Scyther | 54 | Cell boss Rusk (cell 1, the Outskirt Stand's fuel cellar; sh77, POSTGAME r1) | cells | E2; E1 | relic |
| Heracross | 55 | Cell boss Holle (cell 3, the root cellar off R5; sh78) | cells | E2; E1 | relic |
| Shelgon | 56 | Squad clerk Mott (cell 5, the Under's pump room; sh79) | cells | E2; E1 | relic |
| Metang | 57 | Dace (cell 7, his scrap shack off R1; sh80) | cells | E2; E1 | relic |
| Larvitar | 55 | the rebuilt hideout's guard | hideout2 | E3; E2 part 1 | relic |
| Torkoal | 58 | Kessit's lieutenant | caldera | E4; E2 done | relic |
| Slugma | 56 | Kessit's lieutenant | caldera | E4; E2 done | relic |
| **Groudon** | 65 | Dr. Kessit | caldera | E4; E2 done | sealed |
| Sharpedo | 58 | Ondra's divers | deep | E5; E4 part 1 + DIVE | relic |
| **Kyogre** | 66 | Captain Ondra (remnant divers) | deep | E5; Groudon snagged + DIVE | sealed |
| **Latias** | 64 | Hask (Snagem poacher) | isles | E5; E4 part 1 | relic |
| **Latios** | 64 | Rell (Snagem poacher) | reef_wreck | E5; Latias snagged | relic |
| **Lugia** | 70 | Captain Morrow (Snagem ship) | whirl | E5; E5 done + DIVE | sealed |
| **Rayquaza** | 72 | Skell (the Collector's sky crew) | spire | E6; Groudon purified + Kyogre snagged | sealed |
| **Regirock** | 66 | Crag (Snagem vault digger) | rockvault | E7; E3 done + STRENGTH | relic |
| **Regice** | 66 | Rime (Snagem vault digger) | icevault | E7; E3 done + STRENGTH | relic |
| **Registeel** | 68 | Vossler (remnant engineer) | deeplab | E7; E3 done + STRENGTH + FLASH | sealed |
| Porygon2 | 62 | Vesk's signals team | observatory | E8; E6 part 1 | relic |
| **Jirachi** | 66 | Vesk | observatory | E8; E6 part 1 (event night) | relic |
| **Deoxys** | 70 | Marrick (Sable's former commander) | starfall | E8; Jirachi snagged | sealed |
| **Celebi** | 68 | Fenn (the Collector's tracker) | timegrove | E9; 3 sealed hearts opened | relic |
| **Ho-Oh** | 72 | Cinder (the Collector's crew) | summit | E12; all 48 disc Shadows purified (the vanilla gift's moment) | relic |
| Treecko | 36 | Brood keeper Iska (MQH) | broodworks | I5; Dakim beaten + the Day-Care open | relic |
| Torchic | 36 | Brood keeper Dorne (MQH) | broodworks | I5; Dakim beaten + the Day-Care open | relic |
| Mudkip | 38 | Admin Thessaly, Cipher Brood Unit (MQH) | broodworks | I5; Dakim beaten + the Day-Care open | relic |
| **Mew** | 74 | the Collector | crawler | E13; E2-E8 major beats | sealed |
| **Mewtwo** | 78 | Captain Vane (the retrieval team) | glasslab | E14; E13 done | sealed_radiant |
| Sneasel | 60 | Works hand Ivo (intake bay) | umbral | E17; credits + E2 done + 1 RADIANT and 2 more LIGHT | relic |
| Murkrow | 60 | Works hand Petra (intake bay) | umbral | E17; credits + E2 done + 1 RADIANT and 2 more LIGHT | relic |
| Gligar | 61 | Distiller Orsk (tank farm) | umbral | E17; credits + E2 done + 1 RADIANT and 2 more LIGHT | relic |
| Qwilfish | 61 | Distiller Wenna (tank farm) | umbral | E17; credits + E2 done + 1 RADIANT and 2 more LIGHT | relic |
| Granbull | 62 | Pump hand Drey (pump hall) | umbral | E17; credits + E2 done + 1 RADIANT and 2 more LIGHT | relic |
| Stantler | 64 | Admin Harrow (pump hall) | umbral | E17; credits + E2 done + 1 RADIANT and 2 more LIGHT | relic |
| Skarmory | 64 | Admin Harrow (pump hall) | umbral | E17; credits + E2 done + 1 RADIANT and 2 more LIGHT | relic |
| Misdreavus | 63 | Dosing tech Merrit (tube ward, B2; sh54, UMBRAL r2) | umbral | E17 | relic |
| Golbat | 63 | Distiller Keste (settling galleries, B2; sh55) | umbral | E17 | relic |
| Haunter | 64 | Distiller Bram (settling galleries, B2; sh56) | umbral | E17 | relic |
| Medicham | 65 | Warden Ossian (control room, B2; sh57; also a 3.7 re-issue holder, `reissue = { slots = 2, chapter = "E17" }`) | umbral | E17 | relic |
| Sableye, Seviper, Zangoose | 65 | Admin Lisette Graye (control room, B2; sh58-sh60) | umbral | E17 | relic |
| Banette, Mightyena, Crawdaunt | 66 | Admin Lisette Graye (control room, B2; sh61-sh63; a double, six Shadows) | umbral | E17 | relic |
| Dusclops | 66 | Core tech Vale (containment core, B3; sh66, UMBRAL r3) | umbral | E17 | relic |
| Houndoom | 67 | Core tech Corvin (containment core, B3; sh67) | umbral | E17 | relic |
| Cacturne, Aggron | 68 | Director Moriko Thane (director's chamber, B3; sh68 / sh69 - phase 1, a double with the vents rule) | umbral | E17 | relic |
| Shiftry 69, **Aerodactyl** 70 | 69-70 | Director Moriko Thane (his reserve, the second phase; sh70 / sh71 - appended after LEGENDS r10's sh64 / sh65) | umbral | E17 | relic |
| Mareep | 38 | Signals tech Holt (the relay station yard; sh64, LEGENDS r10) | mesa | I6; the Under's lab chain (1101) | relic |
| Elekid | 41 | Signals officer Sable (the relay station roof; sh65, LEGENDS r10; SABLE is also a 3.7 re-issue holder, `reissue = { slots = 2, chapter = "I6" }`) | mesa | I6; the Under's lab chain (1101) | relic |
| Xatu | 63 | Remnant delver Iskar (the Relic Depths' sealed stair; sh72, LIGHT r4) | depths_up | E9; the three sealed hearts opened | relic |
| Wobbuffet | 64 | Remnant delver Brenn (the Relic Depths' beam hall; sh73, LIGHT r4) | depths_up | E9; the three sealed hearts opened | relic |
| Grimer | 36 | Loader Drew (the Ironhollow freight platform; sh74, LEGENDS r11) | ironhollow | I7; the Under's lab chain (1101) | relic |
| Sableye | 38 | Signalwoman Tess (the Ironhollow signal box; sh75, LEGENDS r11) | ironhollow | I7; the Under's lab chain (1101) | relic |
| Mawile | 40 | Cipher officer Vesk (the freight cars; sh76, LEGENDS r11; VESK is also a 3.7 re-issue holder, `reissue = { slots = 1, chapter = "I7" }`) | ironhollow | I7; the Under's lab chain (1101) | relic |

Areas not in 10.5: `umbral` (E17's Umbral Works, section 21; UMBRAL r1), `cells` (E2's eight recovery cells), `hideout2` (E3's rebuilt hideout), `observatory` (E8's
dome), `crawler` (E13's sand-crawler), `reef_wreck` (LQ07) - Shadow-only places with no wild tables.

### 10.6a The Hoenn starters' main quest MQH (DEX round 2, user decision D-DEX4)

**Treecko, Torchic and Mudkip** are Shadows held by Cipher's **Brood Unit** in a special new area, **the Brood Works**
(section 9 #28), through the main quest **MQH "Shadow from the Shell"** (chapter **I5**, before the credits; gate:
Dakim beaten (2678) + the Day-Care open (I4) + badge 2 STRENGTH). Data: `plus/data/shadow/starters.lua`; roster
rows sh42-44 now point there (they were E13 vault keepers' Lv 62 Shadows; LQ17 keeps only its own trainers).

* **Lore**: a Hoenn professor sends the Agate Day-Care three EGGS for Orre's trainers; the courier is hijacked on R5.
  The Brood Unit hatches stolen eggs under a **Shadow lamp** so the POKeMON are "born closed".
* **Villains**: Admin **Thessaly** (head of the Brood Unit), Brood keepers **Iska** and **Dorne**, peons (Shadow-free
  trainer POKeMON: Poochyena, Spinarak).
* **Rooms (5)**: Intake Yard (the courier's truck; a STRENGTH crate), Incubator Hall (HEAT-VENT valve puzzle), Records
  Office (the ledger, a PC log), Nursery (Iska: snag **Shadow Treecko Lv 36**; Dorne: snag **Shadow Torchic Lv 36**),
  The Shadow Lamp (boss).
* **Boss**: Thessaly - **Shadow Mudkip Lv 38** (snag) + Golbat 37, Mightyena 37, Ariados 38; phase rule: at half HP the
  lamp flares (her Shadow moves stronger for 2 turns, a ColoScript battle hook). After it the lamp is switched off and
  the empty shells go back to Della (she waives the first Day-Care fee).
* **Purification**: normal hearts (Relic Stone) with SMALL gauges (born closed, never hurt): about one road journey
  each. Grovyle / Combusken / Marshtomp and their finals stay evolution-only.
* **Co-op**: one copy per player; **Nuzlocke**: the Brood Works is one area (one of the three); **randomizer**: the
  starters kept, the other trainer POKeMON randomized.
### 10.7 Gifts, fossils and eggs

| Species | Method | How / parent |
|---|---|---|
| Omanyte | gift | fossil (Helix) from the Rock Vault, revived by the E12 Fossil Reviver |
| Kabuto | gift | fossil (Dome) from Rustgate Mine's deep shaft, revived in E12 |
| Aerodactyl | gift | Old Amber from the Highmesa Spire top, revived in E12 |
| Espeon | gift | the starter pair (disc) |
| Umbreon | gift | the starter pair (disc) |
| Plusle | gift | the disc's story gift |
| Lileep | gift | Root Fossil from Starfall Basin, revived in E12 |
| Anorith | gift | Claw Fossil from the Glass Flats, revived in E12 |
| Chikorita | egg (Agate Day-Care) | from Bayleef (obtainable: Shadow) |
| Cyndaquil | egg (Agate Day-Care) | from Quilava (obtainable: Shadow) |
| Totodile | egg (Agate Day-Care) | from Croconaw (obtainable: Shadow) |
| Pichu | egg (Agate Day-Care) | from Pikachu (obtainable: wild) |
| Cleffa | egg (Agate Day-Care) | from Clefairy (obtainable: wild) |
| Igglybuff | egg (Agate Day-Care) | from Jigglypuff (obtainable: wild) |
| Togepi | egg (Agate Day-Care) | from Togetic (obtainable: Shadow) |
| Tyrogue | egg (Agate Day-Care) | from Hitmonlee (obtainable: wild) |
| Smoochum | egg (Agate Day-Care) | from Jynx (obtainable: wild) |
| Elekid | egg (Agate Day-Care) | from Electabuzz (obtainable: wild) |
| Magby | egg (Agate Day-Care) | from Magmar (obtainable: wild) |
| Azurill | egg (Agate Day-Care) | from Marill (obtainable: wild) |
| Wynaut | egg (Agate Day-Care) | from Wobbuffet (obtainable: wild) |

### 10.8 Evolution-only species

DEX round 2 (D-DEX3): kept as they are; 33 of them are ALSO wild in the evolved-form areas (10.5a; 10.9 'also wild').

Ivysaur (from Bulbasaur), Venusaur (from Ivysaur), Charmeleon (from Charmander), Charizard (from Charmeleon), Wartortle (from Squirtle), Blastoise (from Wartortle), Butterfree (from Metapod), Beedrill (from Kakuna), Raichu (from Pikachu), Nidoqueen (from Nidorina), Nidoking (from Nidorino), Ninetales (from Vulpix), Wigglytuff (from Jigglypuff), Vileplume (from Gloom), Arcanine (from Growlithe), Poliwrath (from Poliwhirl), Weepinbell (from Bellsprout), Victreebel (from Weepinbell), Cloyster (from Shellder), Starmie (from Staryu), Vaporeon (from Eevee), Jolteon (from Eevee), Flareon (from Eevee), Omastar (from Omanyte), Kabutops (from Kabuto), Dragonite (from Dragonair), Meganium (from Bayleef), Typhlosion (from Quilava), Feraligatr (from Croconaw), Crobat (from Golbat), Ampharos (from Flaaffy), Jumpluff (from Skiploom), Blissey (from Chansey), Grovyle (from Treecko), Sceptile (from Grovyle), Combusken (from Torchic), Blaziken (from Combusken), Marshtomp (from Mudkip), Swampert (from Marshtomp), Silcoon (from Wurmple), Cascoon (from Wurmple), Ludicolo (from Lombre), Shiftry (from Nuzleaf), Gardevoir (from Kirlia), Breloom (from Shroomish), Slaking (from Vigoroth), Ninjask (from Nincada), Shedinja (from Nincada), Exploud (from Loudred), Delcatty (from Skitty), Cradily (from Lileep), Armaldo (from Anorith), Walrein (from Sealeo), Shelgon (from Bagon), Salamence (from Shelgon), Metang (from Beldum).

### 10.9 Coverage: all 386

`W` wild, `S+` + Shadow, `S` disc Shadow, `G` gift / fossil, `E` egg, `V` evolution only.

| # | Species | Method | Where |
|---|---|---|---|
| 1 | Bulbasaur | W | greenage walk/day |
| 2 | Ivysaur | V | evolves from Bulbasaur |
| 3 | Venusaur | V | evolves from Ivysaur |
| 4 | Charmander | W | caldera walk |
| 5 | Charmeleon | V | evolves from Charmander |
| 6 | Charizard | V | evolves from Charmeleon |
| 7 | Squirtle | W | isle1 walk/day |
| 8 | Wartortle | V | evolves from Squirtle |
| 9 | Blastoise | V | evolves from Wartortle |
| 10 | Caterpie | W | greenage walk/day |
| 11 | Metapod | W | greenage walk/night |
| 12 | Butterfree | V | evolves from Metapod; also wild: Bloomvale Basin (DEX r2) |
| 13 | Weedle | W | greenage walk/day |
| 14 | Kakuna | W | greenage walk/night |
| 15 | Beedrill | V | evolves from Kakuna; also wild: Bloomvale Basin (DEX r2) |
| 16 | Pidgey | W | founding walk/day |
| 17 | Pidgeotto | W | mtb_trails walk/day |
| 18 | Pidgeot | W | spire walk |
| 19 | Rattata | W | wreck walk/day; waterworks walk; founding walk/night |
| 20 | Raticate | W | ru walk/night; r7 walk/day; ironhollow walk |
| 21 | Spearow | W | r3 walk/day |
| 22 | Fearow | W | r9 walk/day; spire walk |
| 23 | Ekans | W | r3 walk/day; r6 walk/day |
| 24 | Arbok | W | r8 walk/day; r13 walk/day |
| 25 | Pikachu | W | mesa walk/day |
| 26 | Raichu | V | evolves from Pikachu; also wild: Ember Steppe (DEX r2) |
| 27 | Sandshrew | W | r1 walk/day; r1 walk/night; r2 walk/day; r3 walk/day; r4 walk/day |
| 28 | Sandslash | W | r8 walk/day; r9 walk/day; r13 walk/day; r14 walk/day |
| 29 | Nidoran F | W | r5 walk/day |
| 30 | Nidorina | W | mtb_trails walk/night |
| 31 | Nidoqueen | V | evolves from Nidorina; also wild: Ember Steppe (DEX r2) |
| 32 | Nidoran M | W | r5 walk/day |
| 33 | Nidorino | W | mtb_trails walk/night |
| 34 | Nidoking | V | evolves from Nidorino; also wild: Ember Steppe (DEX r2) |
| 35 | Clefairy | W | mesa walk/night; starfall walk/night |
| 36 | Clefable | W | highmesa walk/night; starfall walk/night |
| 37 | Vulpix | W | r2 walk/day |
| 38 | Ninetales | V | evolves from Vulpix; also wild: Ember Steppe (DEX r2) |
| 39 | Jigglypuff | W | r5 walk/day |
| 40 | Wigglytuff | V | evolves from Jigglypuff; also wild: Tidewrack Atoll (DEX r2) |
| 41 | Zubat | W | r1 walk/night; r2 walk/night; r3 walk/night; ru walk/night; oldwell_cave walk; rustgate walk |
| 42 | Golbat | W | mtb_trails walk/night; r7 walk/night; ironhollow walk; r8 walk/night; r9 walk/night; r10 walk/night; deep walk; r12 walk/night; r13 walk/night; r14 walk/night |
| 43 | Oddish | W | oasis_r2 walk/day; oasis_r2 walk/night; r4 walk/day; r4 walk/night; r5 walk/night |
| 44 | Gloom | W | greenage walk/day |
| 45 | Vileplume | V | evolves from Gloom; also wild: Bloomvale Basin (DEX r2) |
| 46 | Paras | W | oldwell_cave walk |
| 47 | Parasect | W | depths_up walk |
| 48 | Venonat | W | greenage walk/night |
| 49 | Venomoth | W | timegrove walk/night |
| 50 | Diglett | W | r1 walk/day; r2 walk/day; ru walk/day |
| 51 | Dugtrio | W | rustgate walk; slot_cave walk |
| 52 | Meowth | W | ru walk/day; ironhollow walk; founding walk/night |
| 53 | Persian | W | r8 walk/night |
| 54 | Psyduck | W | r1 surf; r2 surf; oasis_r2 surf; waterworks surf; r5 walk/day; greenage surf |
| 55 | Golduck | W | r11 surf; isles walk/night |
| 56 | Mankey | W | r5 walk/day |
| 57 | Primeape | W | mtb_trails walk/day; r12 walk; summit walk |
| 58 | Growlithe | W | r2 walk/day |
| 59 | Arcanine | V | evolves from Growlithe; also wild: Ember Steppe (DEX r2) |
| 60 | Poliwag | W | oasis_r2_deep dive; r4 surf; r4 fish; greenage walk/day |
| 61 | Poliwhirl | W | r5 surf; greenage surf |
| 62 | Poliwrath | V | evolves from Poliwhirl; also wild: Ember Steppe (DEX r2) |
| 63 | Abra | W | relic_hollow walk/day |
| 64 | Kadabra | W | depths_up walk |
| 65 | Alakazam | W | glasslab walk |
| 66 | Machop | W | r4 walk/day |
| 67 | Machoke | W | mtb_trails walk/day |
| 68 | Machamp | W | summit walk |
| 69 | Bellsprout | W | greenage walk/day |
| 70 | Weepinbell | V | evolves from Bellsprout; also wild: Bloomvale Basin (DEX r2) |
| 71 | Victreebel | V | evolves from Weepinbell; also wild: Bloomvale Basin (DEX r2) |
| 72 | Tentacool | W | cove surf; cove fish; sea1 surf |
| 73 | Tentacruel | W | isles surf; whirl surf |
| 74 | Geodude | W | r1 walk; r2 walk; r3 walk; ru walk; r4 walk; oldwell_cave walk; quarry walk; quarry smash; rustgate walk; rustgate smash; r5 walk; r6 walk |
| 75 | Graveler | W | rustgate walk; rustgate smash; r5 walk; mesa walk; r7 walk; r8 walk; r9 walk; r10 walk; rockvault smash; starfall walk/day |
| 76 | Golem | W | caldera walk; caldera smash; rockvault smash |
| 77 | Ponyta | W | r4 walk/day; founding walk/day |
| 78 | Rapidash | W | founding walk/day |
| 79 | Slowpoke | W | r5 walk/day |
| 80 | Slowbro | W | isles walk/day |
| 81 | Magnemite | W | wreck walk/day; ru walk; r6 walk/day; mesa walk/night; also + Shadow (Peon Sluice (waterworks foreman), I2) |
| 82 | Magneton | W | mesa walk; ironhollow walk; deeplab walk |
| 83 | Farfetch'd | W | r11 walk/day |
| 84 | Doduo | W | r2 walk/day; r3 walk/day; also + Shadow (Checkpoint #1 patrol, I3) |
| 85 | Dodrio | W | highmesa walk/day |
| 86 | Seel | W | isles walk/night |
| 87 | Dewgong | W | deep walk; icevault walk |
| 88 | Grimer | W | waterworks walk; also + Shadow (Peon Sluice (waterworks foreman), I2) |
| 89 | Muk | W | ironhollow walk; deeplab walk |
| 90 | Shellder | W | sea1 fish |
| 91 | Cloyster | V | evolves from Shellder; also wild: Tidewrack Atoll (DEX r2) |
| 92 | Gastly | W | r3 walk/night; wreck walk/night; ru walk/night; r4 walk/night |
| 93 | Haunter | W | r7 walk/night; r8 walk/night |
| 94 | Gengar | W | depths_low walk |
| 95 | Onix | W | r1 walk; rustgate walk; r7 walk; r9 walk; also + Shadow (Gravel (Snagem mine boss), I3) |
| 96 | Drowzee | W | relic_hollow walk/night; r6 walk/night |
| 97 | Hypno | W | depths_low walk; glasslab walk |
| 98 | Krabby | W | cove walk/day; cove walk/night; isle1 walk/night |
| 99 | Kingler | W | isle1 walk/day; isles walk/day |
| 100 | Voltorb | W | wreck walk/day; r6 walk; also + Shadow (Signals tech, I6) |
| 101 | Electrode | W | ironhollow walk; deeplab walk |
| 102 | Exeggcute | W | isle1 walk/day |
| 103 | Exeggutor | W | isles walk/day |
| 104 | Cubone | W | r1 walk; r4 walk/day |
| 105 | Marowak | W | r9 walk/day |
| 106 | Hitmonlee | W | mtb_trails walk/day |
| 107 | Hitmonchan | W | mtb_trails walk/day |
| 108 | Lickitung | W | greenage walk/day |
| 109 | Koffing | W | ru walk/day; waterworks walk; also + Shadow (Peon Sluice (waterworks foreman), I2) |
| 110 | Weezing | W | ironhollow walk; deeplab walk |
| 111 | Rhyhorn | W | r4 walk |
| 112 | Rhydon | W | r10 walk |
| 113 | Chansey | W | timegrove walk/day |
| 114 | Tangela | W | greenage walk/day |
| 115 | Kangaskhan | W | highmesa walk/day |
| 116 | Horsea | W | cove surf; cove fish |
| 117 | Seadra | W | deep walk; deep surf |
| 118 | Goldeen | W | oasis_r2 surf; oasis_r2 fish; r4 surf; r4 fish; waterworks surf; r5 surf; greenage surf |
| 119 | Seaking | W | r5 fish; r11 surf; isles fish |
| 120 | Staryu | W | cove walk/night; isle1 walk/night; isles walk/night |
| 121 | Starmie | V | evolves from Staryu; also wild: Tidewrack Atoll (DEX r2) |
| 122 | Mr. Mime | W | glasslab walk |
| 123 | Scyther | W | greenage walk/day |
| 124 | Jynx | W | frostvein walk; icevault walk |
| 125 | Electabuzz | W | mesa walk/night; mesa walk |
| 126 | Magmar | W | caldera walk |
| 127 | Pinsir | S+ | Checkpoint #3 patrol, r8, I8, Lv 44 |
| 128 | Tauros | W | founding walk/day |
| 129 | Magikarp | W | oasis_r2 fish; r4 fish; waterworks fish; r5 fish; cove fish; sea1 fish |
| 130 | Gyarados | W | isles fish |
| 131 | Lapras | W | sea1 swarm |
| 132 | Ditto | W | glasslab walk |
| 133 | Eevee | W | founding walk/day |
| 134 | Vaporeon | V | evolves from Eevee |
| 135 | Jolteon | V | evolves from Eevee |
| 136 | Flareon | V | evolves from Eevee |
| 137 | Porygon | S+ | Signals tech, mesa, I6, Lv 42 |
| 138 | Omanyte | G | fossil (Helix) from the Rock Vault, revived by the E12 Fossil Reviver |
| 139 | Omastar | V | evolves from Omanyte |
| 140 | Kabuto | G | fossil (Dome) from Rustgate Mine's deep shaft, revived in E12 |
| 141 | Kabutops | V | evolves from Kabuto |
| 142 | Aerodactyl | G | Old Amber from the Highmesa Spire top, revived in E12 |
| 143 | Snorlax | W | r11 static |
| 144 | Articuno | S+ | Admin Halvard (Cipher Weather Unit), frostvein, I5, Lv 44 |
| 145 | Zapdos | S+ | Liesel (Weather Unit storm lead), mesa, I6, Lv 46 |
| 146 | Moltres | S+ | Kilner (Snagem smuggler boss), ironhollow, I7, Lv 48 |
| 147 | Dratini | S+ | Brask's cell 2, cells, E2, Lv 55 |
| 148 | Dragonair | W | whirl dive |
| 149 | Dragonite | V | evolves from Dragonair; also wild: Dragonspine Rift (DEX r2) |
| 150 | Mewtwo | S+ | Captain Vane (the retrieval team), glasslab, E14, Lv 78 |
| 151 | Mew | S+ | the Collector, crawler, E13, Lv 74 |
| 152 | Chikorita | E | egg from Bayleef |
| 153 | Bayleef | S | the disc's Shadow (main story) |
| 154 | Meganium | V | evolves from Bayleef |
| 155 | Cyndaquil | E | egg from Quilava |
| 156 | Quilava | S | the disc's Shadow (main story) |
| 157 | Typhlosion | V | evolves from Quilava |
| 158 | Totodile | E | egg from Croconaw |
| 159 | Croconaw | S | the disc's Shadow (main story) |
| 160 | Feraligatr | V | evolves from Croconaw |
| 161 | Sentret | W | r3 walk/day |
| 162 | Furret | S | the disc's Shadow (main story) |
| 163 | Hoothoot | W | oasis_r2 walk/night; r3 walk/night; r4 walk/night; r5 walk/night; isle1 walk/night; timegrove walk/night; founding walk/night |
| 164 | Noctowl | W | r11 walk/night; r12 walk/night; highmesa walk/night; also disc Shadow |
| 165 | Ledyba | W | greenage walk/day |
| 166 | Ledian | S | the disc's Shadow (main story) |
| 167 | Spinarak | W | oasis_r2 walk/night; r4 walk/night; r5 walk/night; greenage walk/night |
| 168 | Ariados | S | the disc's Shadow (main story) |
| 169 | Crobat | V | evolves from Golbat; also wild: Tidewrack Atoll (DEX r2) |
| 170 | Chinchou | W | sea1 dive; deep dive |
| 171 | Lanturn | W | deep dive; deep surf; whirl dive |
| 172 | Pichu | E | egg from Pikachu |
| 173 | Cleffa | E | egg from Clefairy |
| 174 | Igglybuff | E | egg from Jigglypuff |
| 175 | Togepi | E | egg from Togetic |
| 176 | Togetic | S | the disc's Shadow (main story) |
| 177 | Natu | W | r1 walk/day |
| 178 | Xatu | W | mesa walk/day; highmesa walk/night |
| 179 | Mareep | W | founding walk/day |
| 180 | Flaaffy | S | the disc's Shadow (main story) |
| 181 | Ampharos | V | evolves from Flaaffy; also wild: Tidewrack Atoll (DEX r2) |
| 182 | Bellossom | W | timegrove walk/day |
| 183 | Marill | W | r1 surf; r4 surf; r5 surf |
| 184 | Azumarill | W | greenage surf |
| 185 | Sudowoodo | S | the disc's Shadow (main story) |
| 186 | Politoed | W | r5 surf |
| 187 | Hoppip | W | r4 walk/day |
| 188 | Skiploom | S | the disc's Shadow (main story) |
| 189 | Jumpluff | V | evolves from Skiploom; also wild: Bloomvale Basin (DEX r2) |
| 190 | Aipom | S | the disc's Shadow (main story) |
| 191 | Sunkern | W | r4 walk/day |
| 192 | Sunflora | S | the disc's Shadow (main story) |
| 193 | Yanma | W | r5 walk/day; also disc Shadow |
| 194 | Wooper | W | r1 surf; r2 surf; r5 walk/day |
| 195 | Quagsire | W | r11 walk/day; also disc Shadow |
| 196 | Espeon | G | the starter pair (disc) |
| 197 | Umbreon | G | the starter pair (disc) |
| 198 | Murkrow | W | r2 walk/night; r4 walk/night; r6 walk/night; also disc Shadow |
| 199 | Slowking | W | deep walk |
| 200 | Misdreavus | W | relic_hollow walk/night; r5 walk/night; mtb_trails walk/night; r9 walk/night; also disc Shadow |
| 201 | Unown | W | relic_hollow walk/day; relic_hollow walk/night; depths_up walk |
| 202 | Wobbuffet | W | depths_up walk; depths_low walk |
| 203 | Girafarig | W | r5 walk/day |
| 204 | Pineco | W | greenage walk/day |
| 205 | Forretress | S | the disc's Shadow (main story) |
| 206 | Dunsparce | S | the disc's Shadow (main story) |
| 207 | Gligar | W | r2 walk; r6 walk; r8 walk; also disc Shadow |
| 208 | Steelix | W | rockvault walk |
| 209 | Snubbull | W | r8 walk/day |
| 210 | Granbull | S | the disc's Shadow (main story) |
| 211 | Qwilfish | W | sea1 fish; also disc Shadow |
| 212 | Scizor | S+ | Brask, cells, E2, Lv 58 |
| 213 | Shuckle | W | quarry walk; quarry smash; also disc Shadow |
| 214 | Heracross | S | the disc's Shadow (main story) |
| 215 | Sneasel | W | frostvein walk; icevault walk; also disc Shadow |
| 216 | Teddiursa | W | r5 walk/day |
| 217 | Ursaring | S | the disc's Shadow (main story) |
| 218 | Slugma | W | r10 walk; also disc Shadow, + Shadow (Kessit's lieutenant, E4) |
| 219 | Magcargo | W | caldera walk; caldera smash |
| 220 | Swinub | W | frostvein walk |
| 221 | Piloswine | W | icevault walk; also disc Shadow |
| 222 | Corsola | W | cove surf; sea1 dive |
| 223 | Remoraid | W | cove fish; sea1 fish; also disc Shadow |
| 224 | Octillery | W | isles fish; whirl dive |
| 225 | Delibird | S | the disc's Shadow (main story) |
| 226 | Mantine | W | sea1 surf; isles surf; whirl surf; also disc Shadow |
| 227 | Skarmory | W | r5 walk; r12 walk; also disc Shadow |
| 228 | Houndour | W | r2 walk/night; r4 walk/night; r6 walk/night; also + Shadow (Peon Dace, I1) |
| 229 | Houndoom | W | r10 walk/night; also disc Shadow |
| 230 | Kingdra | W | deep surf |
| 231 | Phanpy | W | r1 walk/day; r4 walk/day; r5 walk/day |
| 232 | Donphan | W | r10 walk/day |
| 233 | Porygon2 | S+ | Vesk's signals team, observatory, E8, Lv 62 |
| 234 | Stantler | S | the disc's Shadow (main story) |
| 235 | Smeargle | S | the disc's Shadow (main story) |
| 236 | Tyrogue | E | egg from Hitmonlee |
| 237 | Hitmontop | S | the disc's Shadow (main story) |
| 238 | Smoochum | E | egg from Jynx |
| 239 | Elekid | E | egg from Electabuzz |
| 240 | Magby | E | egg from Magmar |
| 241 | Miltank | S | the disc's Shadow (main story) |
| 242 | Blissey | V | evolves from Chansey; also wild: Tidewrack Atoll (DEX r2) |
| 243 | Raikou | S | the disc's Shadow (main story) |
| 244 | Entei | S | the disc's Shadow (main story) |
| 245 | Suicune | S | the disc's Shadow (main story) |
| 246 | Larvitar | W | r4 walk; also + Shadow (the rebuilt hideout's guard, E3) |
| 247 | Pupitar | W | r9 walk |
| 248 | Tyranitar | S | the disc's Shadow (main story) |
| 249 | Lugia | S+ | Captain Morrow (Snagem ship), whirl, E5, Lv 70 |
| 250 | Ho-Oh | S+ | Cinder (the Collector's crew), summit, E12, Lv 72 |
| 251 | Celebi | S+ | Fenn (the Collector's tracker), timegrove, E9, Lv 68 |
| 252 | Treecko | S+ | Brood keeper Iska, broodworks (MQH), I5, Lv 36 |
| 253 | Grovyle | V | evolves from Treecko |
| 254 | Sceptile | V | evolves from Grovyle |
| 255 | Torchic | S+ | Brood keeper Dorne, broodworks (MQH), I5, Lv 36 |
| 256 | Combusken | V | evolves from Torchic |
| 257 | Blaziken | V | evolves from Combusken |
| 258 | Mudkip | S+ | Admin Thessaly (Cipher Brood Unit), broodworks (MQH), I5, Lv 38 |
| 259 | Marshtomp | V | evolves from Mudkip |
| 260 | Swampert | V | evolves from Marshtomp |
| 261 | Poochyena | W | r1 walk/night |
| 262 | Mightyena | W | r7 walk/night; r9 walk/night; r10 walk/night; r13 walk/night |
| 263 | Zigzagoon | W | r1 walk/day |
| 264 | Linoone | W | r2 walk/day; r7 walk/day; r11 walk/day |
| 265 | Wurmple | W | greenage walk/day |
| 266 | Silcoon | V | evolves from Wurmple; also wild: Bloomvale Basin (DEX r2) |
| 267 | Beautifly | W | timegrove walk/night |
| 268 | Cascoon | V | evolves from Wurmple; also wild: Bloomvale Basin (DEX r2) |
| 269 | Dustox | W | timegrove walk/night |
| 270 | Lotad | W | oasis_r2 walk/day; oasis_r2 surf; greenage walk/day |
| 271 | Lombre | W | r5 walk/day; r5 surf; r11 walk/day; r11 surf |
| 272 | Ludicolo | V | evolves from Lombre; also wild: Bloomvale Basin (DEX r2) |
| 273 | Seedot | W | r4 walk/day |
| 274 | Nuzleaf | W | greenage walk/day |
| 275 | Shiftry | V | evolves from Nuzleaf; also wild: Bloomvale Basin (DEX r2) |
| 276 | Taillow | W | r1 walk/day |
| 277 | Swellow | W | r12 walk |
| 278 | Wingull | W | cove walk/day; cove walk/night; cove surf; isle1 walk/day |
| 279 | Pelipper | W | sea1 surf; isles surf |
| 280 | Ralts | W | relic_hollow walk/day |
| 281 | Kirlia | W | timegrove walk/day |
| 282 | Gardevoir | V | evolves from Kirlia; also wild: Dragonspine Rift (DEX r2) |
| 283 | Surskit | W | oasis_r2 walk/day |
| 284 | Masquerain | W | r11 walk/day; greenage walk/day |
| 285 | Shroomish | W | greenage walk/day |
| 286 | Breloom | V | evolves from Shroomish; also wild: Bloomvale Basin (DEX r2) |
| 287 | Slakoth | W | timegrove walk/day |
| 288 | Vigoroth | W | mtb_trails walk/day |
| 289 | Slaking | V | evolves from Vigoroth; also wild: Ember Steppe (DEX r2) |
| 290 | Nincada | W | r4 walk/day; greenage walk/night |
| 291 | Ninjask | V | evolves from Nincada; also wild: Bloomvale Basin (DEX r2) |
| 292 | Shedinja | V | evolves from Nincada |
| 293 | Whismur | W | ru walk |
| 294 | Loudred | W | rustgate walk; r7 walk; ironhollow walk |
| 295 | Exploud | V | evolves from Loudred; also wild: Ember Steppe (DEX r2) |
| 296 | Makuhita | S | the disc's Shadow (main story) |
| 297 | Hariyama | W | summit walk |
| 298 | Azurill | E | egg from Marill |
| 299 | Nosepass | W | quarry walk; quarry smash; rockvault walk |
| 300 | Skitty | W | founding walk/day |
| 301 | Delcatty | V | evolves from Skitty; also wild: Tidewrack Atoll (DEX r2) |
| 302 | Sableye | W | rustgate walk; slot_cave walk |
| 303 | Mawile | W | slot_cave walk; also + Shadow (the gang's old lookout, I8) |
| 304 | Aron | W | rustgate walk |
| 305 | Lairon | W | r8 walk; slot_cave walk; rockvault walk |
| 306 | Aggron | W | deeplab walk |
| 307 | Meditite | S | the disc's Shadow (main story) |
| 308 | Medicham | W | summit walk |
| 309 | Electrike | W | r6 walk/day; also + Shadow (Checkpoint #2 patrol, I6) |
| 310 | Manectric | W | r7 walk/day |
| 311 | Plusle | G | the disc's story gift |
| 312 | Minun | W | mesa walk/day |
| 313 | Volbeat | W | r11 walk/night |
| 314 | Illumise | W | r11 walk/night |
| 315 | Roselia | W | r5 surf |
| 316 | Gulpin | W | waterworks walk |
| 317 | Swalot | W | ironhollow walk |
| 318 | Carvanha | W | sea1 surf |
| 319 | Sharpedo | W | isles fish; whirl surf; also + Shadow (Ondra's divers, E5) |
| 320 | Wailmer | W | sea1 surf |
| 321 | Wailord | W | whirl surf |
| 322 | Numel | W | r10 walk/day; also + Shadow (Gravel (Snagem mine boss), I3) |
| 323 | Camerupt | W | caldera walk |
| 324 | Torkoal | W | r10 walk/day; caldera walk; also + Shadow (Kessit's lieutenant, E4) |
| 325 | Spoink | W | r3 walk |
| 326 | Grumpig | W | mesa walk/day; highmesa walk/day |
| 327 | Spinda | W | r3 walk/day |
| 328 | Trapinch | W | r1 walk/day; also + Shadow (Peon Dace, I1) |
| 329 | Vibrava | W | r14 walk/day; also disc Shadow |
| 330 | Flygon | W | r14 walk/day |
| 331 | Cacnea | W | r2 walk/day |
| 332 | Cacturne | W | r13 walk/night; r14 walk/night |
| 333 | Swablu | S | the disc's Shadow (main story) |
| 334 | Altaria | W | highmesa walk/day; spire walk |
| 335 | Zangoose | W | r12 walk |
| 336 | Seviper | W | r13 walk/day |
| 337 | Lunatone | W | starfall walk/night |
| 338 | Solrock | W | starfall walk/day |
| 339 | Barboach | W | r2 surf; oasis_r2 fish; oasis_r2_deep dive; r5 fish; r11 surf |
| 340 | Whiscash | W | oasis_r2_deep dive |
| 341 | Corphish | W | waterworks surf; waterworks fish; cove walk/day |
| 342 | Crawdaunt | W | r11 walk/day |
| 343 | Baltoy | W | r2 walk; r3 walk; relic_hollow walk/day; also + Shadow (Gravel (Snagem mine boss), I3) |
| 344 | Claydol | W | rockvault walk; starfall walk/day |
| 345 | Lileep | G | Root Fossil from Starfall Basin, revived in E12 |
| 346 | Cradily | V | evolves from Lileep |
| 347 | Anorith | G | Claw Fossil from the Glass Flats, revived in E12 |
| 348 | Armaldo | V | evolves from Anorith |
| 349 | Feebas | W | r5 fish |
| 350 | Milotic | W | deep surf |
| 351 | Castform | W | r11 walk/day |
| 352 | Kecleon | W | timegrove walk/day |
| 353 | Shuppet | W | wreck walk/night |
| 354 | Banette | W | depths_up walk; depths_low walk; r14 walk/night |
| 355 | Duskull | W | wreck walk/night |
| 356 | Dusclops | W | depths_up walk; depths_low walk |
| 357 | Tropius | W | highmesa walk/day; also disc Shadow |
| 358 | Chimecho | W | spire walk |
| 359 | Absol | W | r12 walk/night; also disc Shadow, + Shadow (Kilner's smugglers, I7) |
| 360 | Wynaut | E | egg from Wobbuffet |
| 361 | Snorunt | W | frostvein walk; also + Shadow (Weather Unit scout, I5) |
| 362 | Glalie | W | icevault walk |
| 363 | Spheal | W | isles walk/day |
| 364 | Sealeo | W | isles walk/night; isles surf |
| 365 | Walrein | V | evolves from Sealeo; also wild: Tidewrack Atoll (DEX r2) |
| 366 | Clamperl | W | deep dive |
| 367 | Huntail | W | deep dive |
| 368 | Gorebyss | W | deep dive |
| 369 | Relicanth | W | deep dive; whirl dive |
| 370 | Luvdisc | W | sea1 fish; sea1 dive |
| 371 | Bagon | S+ | Brask's cell 4, cells, E2, Lv 55 |
| 372 | Shelgon | V | evolves from Bagon; also wild: Dragonspine Rift (DEX r2) |
| 373 | Salamence | V | evolves from Shelgon; also wild: Dragonspine Rift (DEX r2) |
| 374 | Beldum | S+ | Brask's cell 6, cells, E2, Lv 55 |
| 375 | Metang | V | evolves from Beldum; also wild: Dragonspine Rift (DEX r2) |
| 376 | Metagross | S | the disc's Shadow (main story) |
| 377 | Regirock | S+ | Crag (Snagem vault digger), rockvault, E7, Lv 66 |
| 378 | Regice | S+ | Rime (Snagem vault digger), icevault, E7, Lv 66 |
| 379 | Registeel | S+ | Vossler (remnant engineer), deeplab, E7, Lv 68 |
| 380 | Latias | S+ | Hask (Snagem poacher), isles, E5, Lv 64 |
| 381 | Latios | S+ | Rell (Snagem poacher), reef_wreck, E5, Lv 64 |
| 382 | Kyogre | S+ | Captain Ondra (remnant divers), deep, E5, Lv 66 |
| 383 | Groudon | S+ | Dr. Kessit, caldera, E4, Lv 65 |
| 384 | Rayquaza | S+ | Skell (the Collector's sky crew), spire, E6, Lv 72 |
| 385 | Jirachi | S+ | Vesk, observatory, E8, Lv 66 |
| 386 | Deoxys | S+ | Marrick (Sable's former commander), starfall, E8, Lv 70 |

### 10.10 Checks, data and code (DEX round 1)

* **Counts**: wild 251, + Shadow 28, disc Shadow 30, gift 8, egg 13,
  evolution-only 56 = **386**; nothing missing; all 21 legendaries Shadow (18 quests + the
  3 beasts). **48 areas** (15 road segments, 2 sea areas, the rest stops, caves, areas and eras), **129 tables**, every area
  with a signature species.
* **Validator**: `plus/dex/DexCheck.lua` (pure) - the rules of 10.2 (species once, method valid, wild in a table
  and listed where it is, Shadow in the roster, egg / evolution bases obtainable, no trade-only species,
  legendaries Shadow with a quest, tables in their area's band (+4), signature per area, distinct species sets,
  route targets exist). `tests/colosseum_dex1_test.lua`: invented data + the repo's data + the content loading
  clean + the routing of every built road's biome refs.
* **Routing**: `plus/dex/DexRoute.lua`, one `-- dex` line in `PlusField:startWild` (the one place every wild start
  passes: RoadZones' biomes, room zones, HmSurf's water, smashed rocks). The older tables of road_r1 / road_r2 /
  roads / oasis_r2 / towns2 stay in the files (other rounds own them) but built rooms now roll the dex tables;
  a ref with no dex table loaded passes untouched. `DexRoute.ENABLED = false` turns it off.
* **Not built yet** (tables ready): fishing (`fish`, decision OR-D6), swarms (`swarm`: one species of the day),
  the static Snorlax (`static`), DIVE tables outside the oasis (`dive`), ROCK SMASH tables (`smash`; the room
  obstacle's `wild` can name them), the Day-Care eggs (section 6), the Fossil Reviver (E12), + Shadow battles from
  the roster (the trainer rows that field them are written with their chapters).

### 10.10a Checks, data and code (DEX round 2)

* **Counts unchanged**: wild 251, + Shadow 28, disc Shadow 30, gift 8, egg 13, evolution-only 56 = 386; plus **33
  evolution-only species also wild** (10.5a) in **4 new areas** (52 areas, 139 tables); the Hoenn starters are
  still + Shadow (now MQH, I5).
* **Validator**: DexCheck adds the `wildToo` rule (a species of another method found in a table must list that area;
  every listed area must hold it). `tests/colosseum_dex2_test.lua`: the import piece on invented bytes, the breeding
  rules (compatibility, egg species incl. Ditto / incense / Nidoran, IVs, Everstone, egg / TM / shared moves, Volt
  Tackle, the Emerald roll, cycles + Flame Body, growth + fee, refusals, the hatch), steps on foot and on the bike in a
  fake field, the Day-Care content, the evolved-form areas, MQH against the roster, LQ16's decision, R1's spring.
* **Eggs work** (6.4): carried eggs hatch by the Gen 3 egg-cycle rule on foot (7.0 u steps) and on the bike (ride
  steps, OR-D8), Flame Body / Magma Armor halve it; the hatch scene shows the disc's egg and species models.
* **D-DEX5**: ROAD round 2 already pointed R1's `relay_spring` zone at the walk table `roads2.r1_spring_shore`
  (road_r1.lua's own line) - nothing for DEX to add; the test holds it.

### 10.11 Decisions for the user (DEX round 1) - ANSWERED by the user, 2026-12-16

* D-DEX1 Ho-Oh: **LQ16 in + saves** (as proposed); vanilla keeps the gift. D-DEX2: **kept** (other individuals).
  D-DEX3: **kept, plus evolved-form wild areas and working eggs** (10.5a, 6.4). D-DEX4: **a special new area + main
  quest** (10.6a, MQH). D-DEX5: R1's spring walk table (done by ROAD r2).
#### The round-1 wording (kept for the record)

* **D-DEX1 Ho-Oh in + saves**: proposed: the disc's gift moment starts LQ16 (Shadow Ho-Oh held by the
  Collector's crew) and the disc's gift is not given a second time; vanilla saves unchanged. Alternative: keep the
  gift in + saves too (Ho-Oh would be the one non-Shadow legendary).
* **D-DEX2 the later game's legendaries** (Lugia, the three birds): proposed as other individuals with no named link
  to the later game (8). Alternative: keep them post-game only (Articuno / Zapdos / Moltres moved after the credits).
* **D-DEX3 eggs and evolution-only**: 13 species come only from eggs and 56 only by evolution. Proposed as is;
  alternative: give each Johto starter and baby a rare wild slot too.
* **D-DEX4 the Hoenn starters** as Shadows of the Collector's vault keepers (E13, Lv 62): proposed; alternative:
  wild rare in the Green Age valley.

---

## 11. Systems needed

### 11.1 Status

| System | Status | Missing for COLOSSEUM+ |
|---|---|---|
| Script VM + natives | **exists** | **ColoScript**: a Lua API over the native implementations - **foundation exists** (`PlusScript`, round 1: messages, choices, items, POKeMON, battles by disc id, + flags, warps, camera, waits, fades, NPC walk / face, movement lock) |
| Story flags | **exists** | the + flag / var namespace, saved separately - **exists** (`PlusSave`, round 1) |
| Rooms from the disc | **exists** | a **room registry** that adds rooms and **edit layers** - **foundation exists** (overlays + "plus:" rooms by reference, `PlusField`, round 1) |
| **Time-period edit layers** | **missing** | per-room era variants (props, tint, fog, lights, sky, NPC rows, music) chosen by an era flag; era state in the save; a transition effect |
| Room editor | **partial** (round 1: an internal, gated in-field editor for + NPCs / triggers / doors / props, `PlusEditor`) | Colosseum 3D mode: disc models by reference, collision, entities, terrain, edit layers, glTF / OBJ, no-disc-bytes validator |
| NPC rows, doors, triggers, boxes | **exists** for the disc | + rows in the same shapes (NPCs, triggers, doors, props: round 1) |
| Trainers / battles / Shadow rows / AI | **exists** for the disc | registries for new ids; re-issue rows |
| Quest journal | **missing** | section 5 |
| Day-Care + eggs | **missing** for Colosseum (Gen 3 rules exist) | section 6; the **Gen 3 cache reader for egg data** |
| **Glow gauge + Light / Radiant tiers** | **built** (LIGHT r1, 7.9) | per-POKeMON Glow, sources and rates, the friendship / battle / trial gates, summary marks, aura tiers |
| Light moves + Light Burst | **built** (LIGHT r1, 7.9) | new move ids, the "can't KO a Shadow" rule, Light Burst in BattleRules |
| Bond encounters (wild Light) | **missing** | wild battle start + Bond meter + Show action |
| Light purification + sealed hearts | **built** (LIGHT r1: rules, seal floor, party boost, simple ritual scene; LIGHT r2: the trial / ritual / PRISM placed on the Relic Circle's stones) | ritual scene, seal floor, party boost |
| **Light ledger + codec** | **built** (online r9 design + LIGHT r1: on in + runs, ledger on send, battle layer; not played over a link) | the `plus` block in `ColoMonCodec`, the move swap-back, the ledger and restore, the Light layer turned off against vanilla / Gen 3 peers |
| Dungeon puzzle kit | **missing** | switches, beams, tides, wind, lava timing, mirror rooms, as ColoScript modules with saved state |
| Boss scripting | **partial** | phase rules, mid-battle scenes, team swap |
| Legendary encounters | **partial** (snag, catch) | bond / seal / Radiant gates, set-piece cameras, once-only locks |
| **Era-specific encounters** | **missing** | encounter tables keyed by era; daily revisits; era trainers |
| Wild battles (trails) | **missing** | battle start without a trainer |
| In-field NPC trades | **missing** (online trade scene exists) | local trade + trade evolutions |
| Text | **exists** (disc fonts) | + text tables (`data/text/<lang>/`, round 1); glyph fallback |
| Cutscenes | **exists** (camera / move natives, event rooms) | authoring: an editor timeline or ColoScript scenes; the time-flash effect |
| World map + journey | **exists** (`World34`, `Mail27`) | new rows, a moving pin, fast travel, Celebi travel (not on the map) |
| PC storage | **exists** (3 x 30) | extra boxes |
| Battle rules | **partial** | abilities / items audit before the bigger dex |
| Online | **exists** | COLOSSEUM+ compatibility; the Light ledger (above); new Shadow rows and + items mapped or refused per peer |
| Graphics | **exists** | aura tiers; era grading (warmer and greener past, a cold future ridge) |
| Input | **exists** (`PadInput41`) | every new menu with pad / keyboard / touch |

### 11.2 Content pipeline (for authors)

1. **Room**: clone a disc room as references + edits, add an **edit layer**
   (including era layers), or build from terrain; place disc models and
   original glTF models (+ data); paint collision.
2. **Entities**: NPC rows, doors, press-A planes, boxes, sight lines,
   puzzle props.
3. **Scripts**: ColoScript (messages, choices, gifts, battles, flags,
   camera, moves, fades, sounds, quest steps, Glow / bond / seal / era
   calls).
4. **Text**: `text/<lang>/<area>.lua`, original only.
5. **Battles**: trainers, teams, Shadow rows, boss phases, era trainers.
6. **Quests**: `quests/<id>.lua`.
7. **Export**: the validator refuses any file whose bytes match a cached
   disc asset (or a cached Gen 3 asset).

### 11.3 Cache dependency instead of a disc copy

COLOSSEUM+ is built in, so it needs no mod manifest: it runs on the
Colosseum cache the launcher already imported (the COLOSSEUM+ button is
enabled when that cache is ready; `src/colosseum/init.lua`'s
`cacheVersion` is the one gate). Nothing is copied from the disc. Egg data
will read an optional Emerald / FireRed cache when present.

### 11.4 The built-in foundation (COLOSSEUM+ round 1)

* **Mode entry**: the Colosseum card's tool row has a **COLOSSEUM+**
  button (`src/ui/colosseum/plus/PlusLauncher.lua`; keyboard P, pad Y, or
  click / tap). It lists 3 slots, then CONTINUE / NEW GAME (a used slot
  asks before it is started over). The choice is filed with `PlusMode` and
  Play starts the game.
* **Its own launcher page** (LAUNCHER round 1, 2026-12-18): the sidebar's
  GameCube console has a **Pokemon ROM hacks** series with a COLOSSEUM+ tile
  and page (`src/ui/colosseum/plus/PlusPage.lua`, one `-- launcher1` line in
  `RomImporter.lua`). COLOSSEUM+ is not a GameVersion: the page's readiness
  IS Colosseum's (`ready.colosseum`, the one disc marker); its IMPORT runs
  Colosseum's import (`ColosseumLauncher.choose`), so either page's import
  lights both Play buttons; its Play opens the slot list above; it lists the
  + slots (the vanilla save stays on the Colosseum page). Test
  `tests/colosseum_launcher1_test.lua`.
* **Separate save**: `PlusBoot.preBoot` (one line in
  `ColosseumRuntime.boot`) maps the port's root save files
  (`colosseum_*.lua`) into `colosseum_plus/slot<N>/` for the run
  (`PlusSave`); shared settings (graphics, options, textures) stay at the
  root. With no + request nothing changes: vanilla runs on the vanilla
  files.
* **+ flags / vars / quests**: `plus_state.lua` in the slot; keys are
  `"<quest>.<name>"` strings, so they cannot collide with the disc's
  numbered flags; only + scripts reach them, and a quest writes only its
  own namespace. Disc flags and the story point are readable as gates,
  never writable.
* **Content**: `src/colosseum/plus/data/manifest.lua` lists the files;
  kinds chapter, quest, text, overlay, room, trainers, encounters
  (`PlusContent`: sandboxed loading, validation with file / path
  messages, cross-references, hot reload in development).
* **Scripts**: Lua functions in quest files, run as coroutines with a small
  safe api (`PlusScript`), a step cap and a frame cap.
* **Placement**: overlays add + NPCs, triggers, doors and props to disc
  rooms; `"plus:<name>"` rooms reuse a disc room's geometry and collision
  by reference (`PlusField`).
* **Editor**: `PlusEditor`, a developer tool gated by
  `colosseum_plus/dev/editor.txt`; it writes overlays / rooms in the same
  data format to `colosseum_plus/dev/overlays/`.

### 11.5 Foundation round 2

* **Sandbox safety** (`PlusSandbox`): every + data file is instrumented
  when it loads (a small Lua lexer; strings and comments untouched, no line
  added): a tick after every `do` / `repeat`, after every function's
  parameter list and before every `goto`. Each script resume gets a budget
  (ticks and CPU time); a script that loops without waiting is stopped with
  an error and the game goes on. No debug hook (round 1's count hook did not
  work under LuaJIT in the app). The sandbox's `pcall` cannot swallow a
  stopped budget; scripts get copies of `math` / `string` / `table`.
* **+ battles** (`PlusBattle`): + trainers (`trainers` files: party,
  levels, moves or the species' own level-up moves, natures; the stage, the
  battle model and an AI profile by reference) and wild encounters
  (`encounters` files + `zones` in overlays / + rooms) run through the port's
  own battle code. For one battle, synthetic rows (ids above every disc row)
  stand in the in-memory battle tables, so every round's battle code reads
  one consistent battle; they go away when it ends. Won: `<ns>.beat_<id>` and
  the + prize. Lost: `lose = "continue"` heals, else the whiteout (money
  halved, healed, the restart place). Wild: an original "appeared" line, RUN
  on B at the first command. + trainer NPCs (`trainer`, `sight`) talk and
  see Wes; scripts call `p.trainer` / `p.wild`.
* **NEW GAME options**: the game's own opening, or (developers, the editor's
  gate) a test start in Phenac (`PlusStart`).
* **Speakers** (`PlusDialogue`): a name plate and a live 3D head portrait of
  the speaking NPC's own model (or a POKeMON's battle model) in the game's
  window art, over the game's message box. `p.speaker(id)`, quest
  `speakers`, NPC `name`.
* **Journal** (`PlusJournal`): a JOURNAL entry on the P*DA (before Cancel);
  tabs MAIN / SIDE / BOARD, steps ticked from + flags, the hint, one tracked
  quest (`plus.tracked`).
* **Save rules** (`PlusSaveRules`): the port's autosave is held while a +
  script or + battle runs; + state is written with a real save or at rest;
  the PC's SAVE always saves both; every write still lands in the slot.
* **Editor**: layers (ALL / NPC / TRIGGER / DOOR / PROP / ZONE), a picker
  (an NPC's script or + trainer, a trigger's script, a zone's table, a
  door's target), export into `src/colosseum/plus/data` + the manifest
  (validated, ids / references only), both input layouts on screen (F1 /
  pad BACK).

### 11.6 Foundation round 3

* **+ people always shown where placed** (the user could not see Corwin):
  the editor's saved overlays (`colosseum_plus/dev/overlays/`, read only with
  the developer gate) used to REPLACE the repo overlay of their room, so a
  file saved before a newer repo NPC existed hid that NPC. They are now
  MERGED by entity id (`PlusContent.mergeOverlay`): the editor's entities win
  for their ids, repo entities stay unless the file's `removed` list names
  them, and the editor saves only its changes + `removed` (a diff). + NPCs are
  exempt from CHARACTER DISTANCE (`PlusField.installLod`), an entity whose
  model was not ready is retried each second, and a condition that flips
  (a quest flag, the story) shows / hides the entity without a room change.
  Why an entity is absent (condition / model) is kept per id
  (`PlusField.why`, `statusList`) and shown in the editor's PEOPLE list (F2)
  and the journal (each quest's people: here / in <place> / absent: needs
  ...). A quest with `offer = cond` is listed in the journal before it starts
  (NEW, or NOT YET with the reason); a NEW GAME shows a one-time notice.
* **Catching** (`PlusCatch`): in a + wild battle a ball thrown at a non-Shadow
  POKeMON goes through the port's own Snag throw (Battle19 / Catch39-40's
  formula / front Snag1's ball sequences) on a stand-in Shadow id whose row
  holds the SPECIES' catch rate (`PlusImport`: common_rel's species rows,
  name id - 0x17, read at import; one "-- plus" line in FieldImport; caches
  from before have none -> the encounter entry's `catch`, else 45). The
  caught POKeMON joins the party or the PC box (in the + slot) with
  `plus = { caught = room, bond = 0 }`; the + state lists catches.
* **RUN**: B / Esc / Backspace / X and pad B / BACK at the first command; the
  Gen 3 engine rule (pokeemerald TryRunFromBattle; the Colosseum routine was
  not located): escape when as fast, else speed x 128 / foe + 30 per earlier
  try against a random byte; a failed run spends the turn ("Can't escape!").
* **Trainers**: `rematch = { when?, daily?, levels?, mons?, max?, prize?, intro
  / after / beaten? }` (talk to a beaten trainer); wins / rematches counted in
  + vars; trainer lines take `{player} {trainer} {wins} {rematches} {prize}
  {level}` (`p.trainerVars`). `lose = "whiteout"` was played for real.
* **Journal / map / mail**: tabs MAIN / SIDE / BOARD + LIGHT / ERAS / LORE
  placeholders; quest / step `where = { room, x, z, label }` -> a gold marker
  on the world map place of the room's area (`PlusMap`); quest `mails` arrive
  through the P*DA's own e-mail code (`PlusMail`: Mail27 list + Mail28
  notice; + ids 0xF000.. kept per slot).
* **Editor**: undo (Ctrl+Z / LB+B), model picker for props and battle-stage
  picker for zones (G / LB+L3), + room entry points (E / Shift+E / LB+A), the
  PEOPLE list (F2 / LB+BACK), the diff save above.

### 11.7 Foundation round 4

* **Open road decisions** folded into section 15 (renumbered from the
  clashing "12."; old anchors kept): OR1-OR7 taken, OR-D5..D8 defaults.
* **Blender asset pipeline** (15.12): headless Blender export of original
  test assets -> `.glb` in `data/models/` -> `PlusModelImport` -> `.cmdl` /
  `.canm` in the save folder, limits, the disc guard, hot reload in the
  editor, `plus:<id>` models for props and people; the + room
  `plus:model_lab`.
* **Drivable test patch** (15.10.1): `road/Terrain`, `road/TerrainCollision`,
  `road/RoadPatch`; the + room `plus:road_test`.
* No new hook lines in shared files: everything hangs off PlusBoot /
  PlusField / PlusContent / PlusEditor (all COLOSSEUM+ files).

### 11.8 Round 5 (open road OR-R1)

* The first real road segment R1 (Outskirt Stand <-> Phenac), DRIVE / FAST
  TRAVEL with the first-visit rule, ride feel, textured streamed terrain,
  real-clock light + fog through the gfx pipeline, biome encounters off the
  bike, one stop, save / continue on the road: 15.10.2.
* Still no hook lines in shared files; new modules `road/RoadNet`,
  `road/RoadStream`, `road/RideFx`, `road/RoadZones`, `road/TerrainTex`;
  edits only in COLOSSEUM+ files (PlusSave, PlusSaveRules, PlusScript,
  PlusField, RoadPatch, Terrain, TerrainCollision). The gfx light record is a
  runtime wrapper on `GfxLights.forOwner` that answers only while a road room
  is up.

---

## 12. Phased roadmap

Rounds are this project's agent rounds; the estimates are honest but wide.

| Phase | Builds | Needs first | Rounds |
|---|---|---|---|
| **P0 Base** | the port's story to the credits + post-game; species-to-model count; abilities / items audit; egg columns searched | port story rounds | (port's own, ~3-6) |
| **P1 Built-in seams** | registries (rooms, edit layers, rows, doors, triggers, trainers, battles, Shadow rows, items, moves, text, world map, quests); flag namespace; separate save + NEW GAME options (round 1 laid the mode entry, save, namespace, loader, scripts, overlays and + rooms) | P0 | 3-4 |
| **P2 ColoScript + journal** | the Lua script API; the journal; I1 in disc rooms | P1 | 3-4 |
| **P3 Dex without new maps** | new Shadow rows, NPC trades, trade evolutions, re-snag rows, PC boxes, prize hooks | P1, P2 | 3-4 |
| **P4 Room editor** (PLAN Phase 6) | Colosseum mode, disc models by reference, collision, entities, terrain, **edit layers incl. eras**, glTF / OBJ, validator | P1 | 5-8 |
| **P5 Day-Care + wild battles** | Day-Care, eggs, Gen 3 egg-data reader, hatching, courier; wild battle start; trails | P3 | 3-4 |
| **P6 Light system** | Glow progression (sources, rates, gates), Light / Radiant tiers, Light moves, Light Burst, wild bond encounters, Light purification, seals, aura tiers, **Light ledger + codec** | P5, P2 | 5-7 |
| **P7 Dungeon + boss kit** | puzzle props (incl. mirror rooms), boss phases, set-piece cameras, legendary locks, **era encounter tables**, time-flash effect | P2, P4 | 3-5 |
| **P8 Areas** | the 24 areas (85-120 rooms), incl. the 3 era areas and the Glass Labyrinth; lights, music rows, map rows, rides | P4 | 12-18 |
| **P9 Prologue + interludes** | P1-P2, I1-I8 and their 44 quests; cutscenes | P2, P5, P6, P8 | 6-9 |
| **P10 Post-game** | E1-E16, legendary journeys (incl. E10's time journey and E14), 16 quests, the board | P6, P7, P8 | 10-14 |
| **P11 Balance, online, polish** | Glow rates measured in real play, level curves, PLUS BALANCE; online checks with vanilla / Gen 3 peers (ledger round trips); input audit; phone performance | all | 4-6 |
| **Total after P0** | | | **~56-82** |

**Parallel plan** (two agents per round beside the port's own agents):
* Agent A: P1 -> P2 -> P3 -> P5 -> P6 -> P9.
* Agent B: P4 -> P7 -> P8 -> P10.
* Both: P11.

That comes to about **33-45 rounds** of calendar time. The first visible
milestone (journal + I1 + more Shadows in disc rooms) lands about 9-12
rounds in. The first Light POKeMON reachable in play lands about 20-25
rounds in.

---

## 13. Risks

* **Size.** COLOSSEUM+ is now larger than the remaining port work.
  Mitigation: ship in waves (interludes, then post-game chapters); every
  phase leaves a playable state.
* **Editor on the critical path** (edit layers and eras included).
  Mitigation: P1-P3, P5 and P6 run without it; eras reuse the same
  edit-layer system as the "before / after" hideout.
* **The Light grind feels too long or too short.** Mitigation: rates and
  thresholds are data. P11 measures real hours in play. Day-Care, party
  boosts and quests give passive and active routes. Glow never drops.
* **Light balance.** Small stat bonuses, one Light Burst per battle,
  original foes never Light, and the layer off against vanilla / Gen 3
  peers.
* **Ledger mismatches online**: a POKeMON returning through several saves
  may not be restored. Mitigation: two restore sources; a clear journal
  warning before a Gen 3 trade; nothing is ever lost from the POKeMON
  itself (only the tier needs restoring).
* **Lockstep desync** if one side applies the Light layer. Mitigation: the
  layer's on / off state is in the battle hello and covered by the hash.
* **Time-travel lore**: paradox or canon drift. Mitigation: closed loops
  only, no canon characters in the past, no Cipher founding shown, the
  future is one silent glimpse. A lore check in review.
* **Era layers on phones**: extra terrain and foliage in the Green Age.
  Mitigation: LOD and merging at export; a LOW preset check.
* **Egg data**: the disc may lack it, and the player may have no Gen 3
  import. Mitigation: the accepted Gen 3 borrowing plus a
  same-line-or-Ditto fallback.
* **Main-story regressions.** Mitigation: guarded seams; an "all options
  off" test reaching the vanilla milestones; story flags read only.
* **The model count may not be 386.** Mitigation: the P0 count; fallbacks.
* **New puzzle tech** (tides, beams, wind, mirror rooms). Mitigation: a
  small kit with saved state; harness tests per puzzle.
* **Id and flag collisions.** Mitigation: the + namespaces (string keys).
* **Save size** (boxes, journal, Day-Care, Glow, ledger, eras). Mitigation:
  COLOSSEUM+'s own save files; the ledger is pruned when a POKeMON is
  restored.
* **Text glyphs.** Mitigation: a fallback font.
* **Legal**: disc text or geometry pasted into the + data. Mitigation: the
  validator, docs, review.

---

## 14. Decisions

### 14.1 Taken by the user

* COLOSSEUM+ goes ahead. The sequel (`SEQUEL_PLAN.md`) is **on hold** until
  the user rips their XD disc; no XD work.
* **N1** - YES: the playable Wes-in-Snagem prologue (P1).
* **N2** - YES: borrow egg moves / groups from the player's imported Gen 3
  data if the disc lacks them.
* **N3 / N8 redesigned** - Light is the opposite pole of Shadow, never a
  Shadow state. The core path is purified -> Light -> Radiant over a long
  bond, several times longer than a purification. Wild Light POKeMON stay
  as a secondary path. Numbers are in section 7.
* **N4** - Mewtwo gets its own journey (E14).
* **N5** - Latias and Latios both in one save.
* **N6** - Light / Radiant POKeMON are allowed everywhere online, shown as
  ordinary POKeMON to vanilla and Gen 3 peers, and restored by the ledger.
* **N7** - 250 steps per bike journey.
* **N9** - only this file is edited; the sequel note stays as it is.
* **Addition** - a Celebi time journey (E10).

### 14.2 Earlier proposals: proposed default, accepted

1. Opt-in: a COLOSSEUM+ row, NEW GAME options, separate save -
   **proposed default, accepted**.
2. As much of the dex in-game as lore allows - **proposed default,
   accepted**.
3. Lugia and the Kanto birds cross-play only (XD-tied) - **proposed
   default, accepted**; nothing in the additions requires otherwise.
4. Wild trails - **proposed default, accepted**.
5. Re-snag once in the story plus the post-game - **proposed default,
   accepted**.
6. ColoScript (Lua) for new scripts - **proposed default, accepted**.
7. Editor in parallel (agent B) - **proposed default, accepted**.
8. PLUS BALANCE off by default - **proposed default, accepted**.
9. One COLOSSEUM+ agent per round before the credits, two after -
   **proposed default, accepted**.
10. Existing characters may get original lines in their roles -
    **proposed default, accepted**.
11. Original music allowed alongside disc songs by reference - **proposed
    default, accepted**.

### 14.3 Remaining decisions

> **ANSWERED by the user, 2026-12-18:**
> * **R1** - the Light timing is accepted (Light at 4,500 Glow + max friendship, about 7-8 h; Radiant at 13,500 + 50 wins + the trial, about 10-15 h more; +5% / +10%; rates as in 7.3).
> * **R2** - ANY POKeMON can grow Glow (once Glow unlocks).
> * **R3** - the Light ritual costs ONE RADIANT or THREE LIGHT POKeMON (no Glow spent).
> * **R4** - era POKeMON CAN come back to the present; the past can be REVISITED ANY TIME.
> * **R6 (changed)** - MEWTWO's purification needs MULTIPLE RADIANT POKeMON, and so do RAYQUAZA, GROUDON and KYOGRE (their sealed hearts open only with several Radiant POKeMON; set the count in data, proposed 3).
> * **R5** (the future glimpse) and **R7** (Light in + link battles) - not answered yet; keep the proposed defaults until the user decides.

* **R1 Light numbers**:
  * Light at 4,500 Glow plus maximum friendship (about 7-8 h);
  * Radiant at 13,500 plus 50 wins plus the trial (about 10-15 h more);
  * stat bonuses +5% / +10%;
  * rates as in 7.3.

  Accept as starting values, to be measured in P11?
* **R2 Who can grow Glow**: every POKeMON once Glow unlocks (proposed),
  or only purified POKeMON (plus wild Light ones)?
* **R3 Ritual cost**: one Radiant **or** three Light POKeMON (proposed),
  with no Glow spent. OK?
* **R4 Era POKeMON**: may they come back to the present (proposed: yes,
  if they bond or are caught there)? And may the eras be revisited daily
  (proposed: yes)?
* **R5 The future glimpse**: keep the one silent scene (proposed), or drop
  it to stay fully clear of XD?
* **R6 Mewtwo's gate**: require a Radiant POKeMON for the fair battle
  (proposed), or open it to any party?
* **R7 Light in link battles between COLOSSEUM+ players**: on by default
  with a "classic" room rule (proposed), or off by default?

---

<a id="12-open-road-orre-drivable-bike"></a>

## 15. Open-road Orre (drivable bike)

> **Numbering note.** This section was first written as "12. Open-road
> Orre", which clashed with the plan's existing section 12 (Phased roadmap).
> COLOSSEUM+ round 4 renumbered it to **15** (subsections 15.1-15.12). The
> old anchors (`#12-open-road-orre-drivable-bike`, `#121-...` to
> `#1211-...`) are kept as explicit `<a id>` tags in front of each heading,
> so old links still land here. Plan written 2026-12-15; **user decisions
> of 2026-12-15 folded in by round 4** (15.1). Code: the asset pipeline
> (15.12) and the drivable test patch (15.10.1) exist; the rest is a plan.

**Summary.** In COLOSSEUM+, travel between places can be **driven**: Wes
rides his bike in real time across an original, streamed desert between the
disc's towns. Along the roads are **stops** (camps, ruins, caves, an oasis,
a train wreck, outposts, Cipher checkpoints) and Wes can **get off anywhere**
and explore the open desert on foot, with **wild POKeMON**, trainers, items
and quests. The new terrain has a **clean remaster** look, the sky follows
the **real clock**, and the **full network** (14 segments) is built in phases. On the bike there
are **no random encounters**, only story encounters (Cipher roadblocks,
thugs, scripted chases). When leaving a place the player **chooses FAST
TRAVEL or DRIVE**; fast travel (the vanilla journey cutscene) is offered only
to places already reached once. Vanilla Colosseum is untouched.

<a id="121-decisions-already-taken-user-2026-12-15"></a>

### 15.1 Decisions already taken (user, 2026-12-15)

| # | Decision |
|---|---|
| **OR1** | **Leaving a place, the player chooses FAST TRAVEL or DRIVE.** FAST TRAVEL is offered only for a destination Wes has **already been to once**; the **first visit to any place must be driven**. FAST TRAVEL plays the game's own journey cutscene (`World34`) exactly as vanilla does. |
| **OR2** | **No random encounters while ON THE BIKE.** The only battles on the road itself are **story encounters**: thugs or Cipher stopping Wes, a roadblock that must be cleared, scripted chases. |
| **OR3** | **OFF THE BIKE** (anywhere on foot: open desert, stops, caves and areas) there are **normal wild POKeMON encounters**, as in other POKeMON games (zones of the existing `PlusBattle` wild path, with `PlusCatch`). |
| **OR4** (was OR-D1) | **FULL road network**: all **14 segments, ~40 stops** (15.3), built in phases (main story R1-R9 first, post-game R10-R14 after; 15.10). |
| **OR5** (was OR-D2) | **CLEAN REMASTER look** for every new piece of terrain, prop and building: not a GameCube match. The art direction (materials, palette, lighting, and how it sits next to the disc's towns under the port's REMASTER mode) is in **15.9.2**. |
| **OR6** (was OR-D3) | **DISMOUNT ANYWHERE** in the desert. The open terrain is walkable everywhere it is drawn; encounters, zones, collision, POIs and saving work off-road, not only at stops. Streaming, collision and zones are redesigned for that (15.4, 15.5, 15.6). |
| **OR7** (was OR-D4) | **REAL-CLOCK day / night** on the road and the open desert (the device's local time), 15.2. |

**Defaults the user can still change** (the plan's proposals, kept as
defaults; each is data or one rule, so a change later costs little):

| # | Default (proposed, in force until the user changes it) |
|---|---|
| **OR-D5** Urgent story legs | **Yes**: a story moment the disc itself treats as an immediate warp keeps that warp even on a first visit (only where the disc warps; the place then counts as visited). |
| **OR-D6** Fishing | **Later / TBD**: water species come from shore zones (oasis, coast) for now; fishing is an optional later add-on (it fits OR3) and needs no design change. |
| **OR-D7** Ghost riders online | **On** by default in shared worlds (presence only, no collisions), with an option to limit them to friends / co-op parties. |
| **OR-D8** Ride steps | **1 step per 120 u** ridden (`ROAD_STEP_U = 120`, about 300 per segment, close to N7's 250 per journey). |

Everything below is built around these rules.

<a id="122-player-experience"></a>

### 15.2 Player experience

**The loop.** Wes leaves a town by its edge (the same edge that opens the
world map in vanilla). A small choice window offers **DRIVE** and **FAST
TRAVEL** (15.6):

* **DRIVE** opens the world map in "route" mode: pick a destination; places
  never visited are marked with an original "?" badge and can only be
  driven to. Wes appears on the bike at the town's road end, with a short
  fade, and rides off. A thin route line on the HUD compass points the way.
* **FAST TRAVEL** opens the world map as vanilla; only visited places are
  choosable; the disc's journey cutscene plays (unchanged `World34`), and
  the day-care / Glow step rule N7 (250 steps per journey) applies.

**Why keep fast travel.** Driving is the content; repeating it for every
errand is not. The story asks Wes to cross Orre many times (back-and-forth
quests, Day-Care, the Relic Stone, E2's cells). Requiring the first visit by
road makes every place a discovery once, and keeps fast travel lore-honest
(Wes knows the road). It also keeps the vanilla cutscene in the game.

**Feel.** Arcade-light, weighty, readable from the chase camera:

| Quantity | Value (tunable data) | Note |
|---|---|---|
| Cruise speed | ~300 u/s | the port's Wes walks 19 u/s and runs 51 u/s |
| Top speed (boost) | ~420 u/s for 3 s; refills in ~8 s at cruise | "kick-down", a dust plume, no nitro fiction |
| Off-road (sand) | top speed x0.7, grip x0.6, heavier dust | dunes have crests with short airtime |
| Hardpan / rock | top speed x0.9, grip x0.9 | |
| Shallow water (oasis edges) | top speed x0.5, splash particles | deep water blocks |
| Uphill | speed loss by slope; > ~35 deg cannot be climbed (slides back) | no crashes, no damage |
| Neighbour-to-neighbour ride | about **90-180 s** at cruise without stops | a full first crossing with stops: 10-40 min |

Nothing can kill Wes on the road: hitting a rock or wall bounces the bike
and costs speed. Falling off a mesa edge is prevented by soft invisible
walls at authored drops, never by a death plane.

**Controls** (full parity, `PadInput41` rules; all remappable later):

| Action | Pad | Keyboard / mouse | Touch |
|---|---|---|---|
| Steer | left stick / D-pad | A / D or Left / Right | left virtual stick (x) |
| Accelerate | RT (analogue) | W / Up | left stick pushed up, or AUTO toggle |
| Brake / reverse | LT (analogue) | S / Down | BRAKE button |
| Boost | A (hold) | Shift | BOOST button |
| Get off / talk / interact | X (anywhere, once slowed below ~40 u/s; OR6) | E / Enter | OFF button (shown when slow enough) |
| Horn (cosmetic; also online "hi") | L3 | H | tap the bike icon |
| Camera orbit | right stick | mouse drag / J L I K | drag on the right half |
| Recentre / look back | R3 tap / hold | C / V | double-tap right half |
| Route map | BACK | M / Tab | MAP button |
| Pause / field menu (P*DA etc.) | START | Esc | menu button |

* **Road assist** (option, default ON on phones): the bike follows the
  road's spline while the stick only nudges it, and the throttle holds
  cruise. This makes the road playable one-thumbed and with JIT off.
* The field menu, P*DA, party and bag open normally while stopped on the
  bike (they pause the ride). Saving: see 15.7.

**Day and night (OR7: real clock).** Vanilla Colosseum has none, and the
disc's towns stay exactly as the disc lights them. The open desert gets an
**original time-of-day light set** driven by the **device's local clock**
(`os.date("*t")`, read once a second; no in-game clock):

| Phase | Local time | Sun / sky (see 15.9.2 for values) |
|---|---|---|
| Dawn | 05:00-07:00 | low warm sun from the east, pink-to-blue sky, long shadows |
| Day | 07:00-17:00 | high neutral-warm sun, pale blue sky, short shadows |
| Dusk | 17:00-19:30 | low orange sun from the west, violet zenith |
| Night | 19:30-05:00 | moonlight (cool, 0.25 of day), star dome, lamps at camps and outposts lit |

Phases cross-fade over 20 minutes of real time, so a ride never pops.
Near a road end the light is **blended to the destination town's own disc
light and fog** over the last ~800 u (15.6), and the town itself is never
re-lit, so a night ride arrives in the disc's (day-lit) town through a
short fade; that is the accepted seam. Night changes which wild POKeMON
appear (15.4) and drives E8's event nights. A clock change by the player
just moves the phase (no penalty, no save-time check). A developer override
(`colosseum_plus/dev/clock.txt` = `HH:MM`) exists only behind the dev gate,
for screenshots and tests.

**Story timeline.** A road end opens when its place's **world map marker
shows** (the place row's own flag, read at run time from the disc's world
map rows, `WmapImport`), so the road network grows in exactly the order
vanilla unlocks places. New + places open on their chapter gates
(section 3.3). The opening (P1, the hideout escape, the first ride to
Outskirt Stand) stays the disc's own opening and movie; the first drivable
ride is **Outskirt Stand -> Phenac** in P2, which already has a road story
(the sandstorm and Sable Flats).

**Vanilla untouched.** All road code is in `src/colosseum/plus/road/` and is
reached only through `PlusMode.active()`. The world map's vanilla screen,
`World34`, `Rider35`, `Bike35` and every disc room are not edited; the road
wraps the world-map pick through one + seam (15.6). A NEW GAME option **OPEN
ROAD [on]** lets a + player keep the vanilla cutscene travel only (then OR1's
first-visit rule is off too).

<a id="123-the-world-orres-road-network"></a>

### 15.3 The world: Orre's road network

**Shape, not copied coordinates.** The road graph is stored as abstract
nodes. Each node that is a disc place names its world map place by
reference (place row index); its position on the overview is taken at run
time from the marker position on the player's own world map picture, so the
road always agrees with the map screen. New + places carry their own map
positions (original data). Distances in the terrain are design values,
not a survey of the map picture.

**Terrain types** (all original art): sand sea and **dunes**; cracked
**hardpan flats**; red-rock **canyons** with slot narrows; flat-topped
**mesas** and buttes; dry riverbeds (washes) that flood in story beats;
**oases** with palms and reeds; scrub steppe toward Agate's green; old
**rail lines** (embankments, trestles, a tunnel); salt pans; **ruins**
(pre-founding stone, never Cipher-era); lava rock and vent fields near the
caldera; fused **glass sand** (E14).

**Segments** (schematic; R-ids are road segments; "Opens" = when both ends
are open):

| Seg | From -> to | Opens | Terrain | Stops on it (15.3 POI table) |
|---|---|---|---|---|
| **R1** The Long Road | Outskirt Stand -> Phenac | P2 (first + ride) | hardpan, dunes, a dry wash | Sable Flats relay hut, Pell's ranch, Corra's camp, Rock Vault seal (E7) |
| **R2** Phenac Outskirts loop | Phenac gate -> back | I1 | dunes, palms | Dace's peon camp, a rider's cafe |
| **R3** The Dust Road | Outskirt Stand -> Pyrite | Pyrite's marker | canyon, mesa | the Train Wreck, Cipher checkpoint #1, Watchtower Mesa turn-off (I6) |
| **R4** The Mine Road | Pyrite -> Agate | Agate's marker | canyon to scrub | Rustgate Mine (I3), the Old Well oasis, a hermit's arch |
| **R5** The Valley Road | Agate -> Mt. Battle | Mt. Battle's marker | scrub, foothills | Tobin's lookout (I5), a climbers' hut |
| **R6** The Lab Track | (nearest open town) -> Laboratory | the lab's marker (story 3535) | salt pan, wire fences | an abandoned research outpost, Cipher checkpoint #2 |
| **R7** The Rail Line | Pyrite -> Ironhollow Rail Depot | I7 | rail embankment, trestle, tunnel | a signal box, the depot yard |
| **R8** The Tower Road | (nearest open town) -> Realgam | Realgam's marker (1117) | wide paved desert highway | a tour-bus stop, Cipher checkpoint #3 (story roadblock before the tower) |
| **R9** The Canyon Road | Outskirt Stand -> Snagem hideout | the hideout's marker (or E3 for the + rebuilt state) | deep canyon | the gang's lookout post, a crashed truck |
| **R10** The Caldera Road | (east) -> Sunscar Caldera | E4 | lava rock, vents | a geologist's camp, a dry well |
| **R11** The Coast Road | (west) -> Saltwind Cove | E5 | dunes to salt marsh to beach | a fishing shack, a stranded boat |
| **R12** The Highmesa Climb | Agate -> Highmesa plateau | E6 | switchbacks up a mesa | the wind gap, the Ice Vault door (E7) |
| **R13** The Star Trail | Watchtower Mesa -> Starfall Basin | E8 | open desert under the sky | the meteor scar, an astronomer's van |
| **R14** The Glass Flats | (deep desert) -> Glass Labyrinth | E14 | glass sand | shard fields, the retrieval team camp (SQ56) |

* **The Under** keeps its vanilla link with Pyrite (no journey, no road):
  it is underground. I7's freight line ties it to the Rail Line (R7).
* **Agate's relic grounds**: the Relic Stone and Relic Hollow stay inside
  Agate's disc rooms and the + rooms of section 9. "Relic Forest" is a name
  from the later game, so COLOSSEUM+ does not use it; R4 and R12 reach
  Agate's edges only.
* **Gateon** belongs to the later game's era and story; to stay clear of it
  (section 3.2), no road reaches a port city. The Coast Road ends at
  Saltwind Cove (a fishing hamlet, as decided in E5).
* **The Collector's sand-crawler** (E13) is a **moving stop**: it drives a
  loop over R10 / R13 / R14 and can be boarded where it parks.
* **Recovery cells** (E2): 8 cells; about half become road stops (a sealed
  bunker under a mesa, a hollow train car at the wreck, a cave behind a
  waterfall at the oasis, a pump house), the rest stay in towns.

Size (**OR4: the full network**): **14 segments, about 40 road stops**
(main story R1-R9: ~25; post-game R10-R14: ~15). Roughly 300,000-450,000 u
of drivable road, plus off-road desert about 3,000-6,000 u wide around each
road. **All of it is walkable** (OR6): the drawn terrain is the on-foot
ground, not a backdrop. The band's outer edge is a natural barrier (dune
sea that turns the bike back with deep sand and wind, cliff lines, salt
crust) with soft walls, never an invisible wall in open flat ground.

Phases (15.10): main-story segments first (R1, then R3 / R4 / R5 / R2,
then R6-R9), post-game R10-R14 with their chapters. A segment that is not
built yet simply has no DRIVE entry (its places stay fast-travel / vanilla
journey), so every phase ships playable.

**Points of interest (stops).** A stop is a named, authored **place in the
open terrain** around a marker by the road (a camp, a ruin, a cave mouth):
its props, NPCs, zones and save point live in the open world, not in a
separate room. Riding into its marker circle shows its name and **X: GET
OFF**, but Wes can get off anywhere (OR6); the stop only adds content.
Caves, building interiors and the train-wreck cars are separate + rooms
entered through a door, as anywhere else in the port.

| Kind | Example (original) | What it offers |
|---|---|---|
| **Camp** (rest stop) | Corra's camp (R1), the climbers' hut (R5) | rest (heal the party), **save point**, Day-Care courier box after SQ43, a vendor, rumour NPCs that reveal nearby stops |
| **Ruins** | the hermit's arch (R4), the glyph wall (R1, E7) | wild zones (rock / ghost / psychic), glyph lore pages, Light trail hints (section 7.4), items |
| **Cave** | the Old Well cave (R4), the canyon slot (R9) | multi-room + rooms (FieldCollision-style), wild zones, trainers, puzzles from the dungeon kit (P7) |
| **Building / outpost** | the abandoned research outpost (R6), the signal box (R7) | indoor + rooms, Cipher remnant fights, e-files and quest items |
| **Oasis** | the Old Well oasis (R4) | the most varied wild zone of the main story (water and grass species), fishing later (decision OR-D6), a picnic NPC |
| **Train wreck** | on R3 | a crawl-through of three cars (on-foot), Shadow cell in E2, Ghost-type night zone |
| **Cipher checkpoint** | #1 on R3, #2 on R6, #3 on R8 | **story road encounters** (OR2): Wes is stopped, battles a patrol (+ trainers), clears the barrier; a Shadow to snag; after it is cleared it becomes a scrap-yard stop |
| **Rider's cafe** | on R2 | bikers' trainers, rematches (the existing `rematch` rule), races (below), bike paint shop (P1's paint) |
| **Overlook** | Tobin's lookout (R5) | a vista camera, a quest step, a photo spot for the journal |
| **Relay hut** | Sable Flats (R1) | P2's main quest; SQ04 fuel delivery |

Every stop declares in its data: its footprint in the open world (centre +
radius or polygon), its interior + rooms if any, zones (wild tables by
time of day), + trainers, items, quest hooks (`where = { room, ... }` already
works for journal markers; a road place uses `room = "plus:road/<seg>"` plus
x / z), Day-Care courier yes / no, save yes / no, and a Light / Glow hook (a
Glow source such as a shrine visit, 7.3).

**Between stops (OR6).** The open desert is not empty filler: each chunk
also carries sparse **minor finds** (an item glint, a lone trainer camp, a
rock arch with a Light hint, a visible herd) and every walkable cell has an
encounter zone (15.4), so stopping anywhere is worth it without authoring a
stop there.

**How disc towns connect.** Road ends never stitch geometry into a disc
room (the disc rooms are references and cannot be edited). Each town has a
**road end** in the + data: a short original terrain approach that ends at a
gate, with a distant **impostor** of the town on the horizon (original art
in the town's shape and colours, not a disc render). Crossing the gate fades
and loads the town's disc room at the **same entry point the world map's
arrival uses**; leaving a town by its area-edge trigger (the edge planes the
disc already routes to the world map) shows the DRIVE / FAST TRAVEL choice.
So a town is entered and left exactly as vanilla does, and the road sits
between those two moments.

<a id="124-encounters"></a>

### 15.4 Encounters

**On the bike: story encounters only (OR2).** Lore: Orre's wild POKeMON
avoid roads and engines; they shelter where there is shade, water or stone.
So nothing jumps out at a moving bike. What can happen on the road:

* **Roadblocks**: a Cipher checkpoint, a gang barricade, a rockslide that a
  POKeMON's field move clears in a scripted scene. Wes must stop; the scene
  runs on foot at the block; the road reopens after.
* **Stopped by thugs / patrols**: scripted triggers on a road stretch (by
  chapter and flag); a rider pulls alongside, both bikes stop, a + trainer
  battle starts (`PlusBattle`), loss rules as + trainers (`lose =`).
* **Scripted chases**: Wes chases a fleeing courier or peon (I1's egg thief,
  E13's crawler scout), or is chased (I6's signals team). A chase uses the
  road controller with a target path; caught = a battle, lost = retry from
  the chase start.
* **Rider races** (story-gated side content at the cafe): a timed run to a
  flag; win = a battle or a prize. Not random: started by talking.
* **Dynamic set-pieces** (scheduled, never random battles): a sandstorm
  that drops visibility (story weather on P2 and E4), a flash flood in a wash
  (E4), the meteor shower on event nights (E8).

**Off the bike: normal wild encounters (OR3), anywhere on foot (OR6).**
Wes can dismount anywhere, so encounters cannot be tied to stop rooms. The
design is a **two-level zone map** using the + wild path that already
exists (`PlusBattle` wild + `PlusCatch` + RUN):

* **Biome zones (everywhere)**: each terrain chunk carries a coarse **zone
  grid** (16 x 16 cells of 128 u, one byte each = an index into the
  segment's zone table), painted at export from the splat / surface kind
  (sand sea, hardpan, scrub, rock, wash, shore) and hand-tweaked in the
  editor's ROAD layer. Every walkable cell has a zone; the road surface
  itself and its 64 u shoulder are **zone 0 = none** (Wes walking along the
  road meets nothing, matching OR2's lore). Looking up a zone is one table
  read per step, so it works with JIT off.
* **Stop zones (authored)**: a stop's own `zones` (circles / polygons, the
  existing `PlusContent` zone shape) override the biome zone inside them:
  the oasis' shore table, the ruin's ghost table at night.
* Encounter rate per zone (grass / scrub / sand / cave floor / water's edge),
  the Gen 3 style step check every few steps inside a zone, a repel-like
  item later. Steps here use the field's own step (7.0 u, the rule
  `Heart44` reads), so heart gauge and Glow count on foot as anywhere else.
  A grace of 8 steps after dismounting prevents a battle the instant Wes
  steps off. Remounting is always allowed (no "can't ride here" except
  inside + rooms).
* **Tables** by zone and time of day (OR7's phase); the species come from section 10.3's
  groups (prologue trails, desert / mine, water near the oasis and coast,
  relic / Light trails, mountain / plateau). The open road moves most of the
  "wild trails" species (~8 + ~20 + part of ~40 water) from separate trail
  rooms to stops; their counts in 10.3 do not change.
* **Wild Light POKeMON** (7.4) appear as **visible, unique** encounters at
  relic stops (bond encounters), never as random table rolls.
* **Visible sightings**: a few wild POKeMON models graze near stops and can
  be seen from the bike (a herd of Phanpy at the valley, Swablu over the
  mesa). They are scenery and hints, never a battle from the bike; walking
  up to one on foot starts that zone's battle with that species.

**Trainers.** Stop trainers are + trainers (`trainer`, `sight`, rematches).
Bikers at cafes, hikers in caves, ranchers, Cipher remnants at outposts.
Cipher checkpoints and chase riders are the **only** on-road trainers.

**Run modes.**

* **Nuzlocke** (`ColoNuzRules`): each **stop** is an area (first encounter
  per stop), and the open desert of each segment is **one more area per
  segment** ("R1 desert"); the road itself is never an area (no encounters
  there). Story
  road battles are trainer battles (their Shadow is that checkpoint's snag
  under the first-snag-per-area rule, with the checkpoint as the area).
  NUZLOCKE-COMPATIBLE (section 2) already counts cells and trails as areas.
* **Randomizer** (`ColoRandom`): stop tables and stop trainers go through
  the same randomization as other + zones; road length and stops never
  change.
* **Co-op online**: in a shared world (the Colosseum online worlds), other
  players on the same segment appear as **ghost riders** (presence: segment,
  position, heading, speed, lean at 5-10 Hz, interpolated; no collisions).
  **Ride together**: party members can join the host's road; each rides
  freely; at a stop, the existing co-op battle path lets partners join a
  wild or trainer battle. Story road encounters run for each player's own
  save only. The horn is the online "hi". A player who fast-travels simply
  leaves the road room.

<a id="125-technical-design-terrain"></a>

### 15.5 Technical design: terrain

**Representation: hybrid.**

* **Heightmap chunks** for the ground: square chunks of **2,048 u**, a
  **65 x 65** height grid (32 u spacing, u16 heights with a per-chunk base
  and scale), a 4-channel **splat** (sand / hardpan / rock / road-or-green)
  at 64 x 64, a **surface-kind** grid (for grip, dust and footstep sound)
  and a hole mask (for cave mouths and building pads).
* **Authored meshes** (Blender) for anything a heightmap cannot do:
  mesas, arches, canyon overhangs, ruins, buildings, the train wreck,
  rail trestles. Placed as instances per chunk.
* **Road spline** per segment (cubic Bezier, with width, banking, and an
  "s" distance): the road is painted into the splat at export and drives
  the road assist, the HUD route line, chase paths and AI riders.
* **Horizon**: one ring of impostor cards per region (distant mesas, the
  towns' impostors, Mt. Battle's silhouette), baked from the original
  meshes in Blender, plus the sky dome.

**LOD and draw distance.**

| Ring | Distance | Terrain | Props |
|---|---|---|---|
| Near | <= 1 chunk (3 x 3) | full 65 x 65 | full meshes, shadows |
| Mid | 2-4 chunks | 33 x 33 (skirted) | low meshes, no shadows |
| Far | 5-8 chunks (desktop) / 5 (LOW) | 17 x 17 | billboards only |
| Horizon | beyond | impostor ring | - |

Fog closes the far ring (the road's light set carries fog colour by time of
day, matching the town's disc fog at the road end).

**Streaming.** Chunks are decoded on a `love.thread` worker (plain file
reads + unpacking into ByteData; no GPU work off the main thread), with a
prefetch cone along the bike's velocity and the road spline. Mesh upload is
spread over frames (at most 2 chunk uploads per frame). Unloading is LRU
with a hysteresis ring. A missing chunk renders as flat sand and logs; the
bike never falls through (height falls back to the chunk's base).

**Collision.**

* The bike samples heights bilinearly from the grid (four contact points),
  so it costs a few table reads per tick and works with JIT off.
* Props carry **primitive colliders** (circles / capsules / boxes, named
  `col_*` empties in Blender), queried through a per-chunk spatial hash.
* **On foot anywhere (OR6)**: the open world is one **road room**
  (`plus:road/<seg>`) whose collision object is a `road/TerrainCollision`
  with the **same methods the field actor already calls on
  `FieldCollision`** (`floorAt(x, z, yFrom, up)`, `pushWalls(x, y, z, r, h,
  slots)`, `triggers`, `triggerList`, `nearestFloor`). `floorAt` samples the
  resident chunk's height grid (bilinear, its normal from the four
  neighbours, so `FC.walkable`'s slope rule applies unchanged); `pushWalls`
  pushes out of the per-chunk prop colliders and the soft walls; triggers
  come from the chunk's instance list (stop markers, doors to + rooms, road
  events). So the port's field actor, camera, NPC spawning, `PlusField`
  overlays and zones work in the open world without a generated stop room.
  Props that must be walked on (a ruin floor, a ramp) carry `walk_*` meshes
  that are added as real floor slots in that chunk (a small `FieldCollision`
  built from the mesh at load), checked before the heightfield.
* **Streaming on foot**: the same rings, centred on Wes; on foot the near
  ring is 3 x 3 chunks plus the chunk ahead of the camera, and the far ring
  shrinks to 3 (walking is slow, so less prefetch). A dismount triggers no
  load: the chunks under a stopped bike are already resident.
* **Interiors** (caves, buildings, the wreck cars) stay ordinary + rooms
  (disc geometry by reference or a `.glb` room), entered by a door trigger
  in the chunk; leaving puts Wes back at that door in the open world, with
  the parked bike where he left it.

<a id="126-technical-design-bike-rider-camera-seams"></a>

### 15.6 Technical design: bike, rider, camera, seams

**Bike controller** (`road/RideController.lua`, data-driven):

* State: position, heading, speed, vertical speed, pitch / roll from the
  contact points, lean (from steer x speed), boost meter.
* Fixed step 60 Hz (30 Hz on LOW) with render interpolation.
* Forces: throttle and brake curves, rolling drag by surface, slope
  gravity along the ground normal, a grip-limited lateral velocity (slide on
  sand), short airtime off crests with a landing squash, soft walls.
* Prop hits: reflect velocity, lose 40-60% speed, camera shake and a sound.
* Steps: the road counts **ride steps = distance / ROAD_STEP_U** (proposed
  120 u, so a 2-minute segment gives about 300 steps, in line with N7's 250
  per journey). Ride steps feed the heart gauge, the Day-Care and Glow
  (7.3: 1 Glow per 8 steps) through the same step callback the field uses.

**Wes and the bike.** The same models `World34` uses, by reference: the
rider model chosen by the same flag rule as the journey, the bike set, the
rider clip looping. The controller drives the **path joint** that the
journey's clip drives in vanilla, so `Rider35`'s seat constraint and leg IK
work as they do in the cutscene. Added on top (procedural, original): body
lean into turns, a crouch at boost, a look-over-shoulder at chases, the
**dismount / mount** blend (a short fade-cut in R1; a real blend once the
clips are understood, risk below). Dust: the journey's own particle bank
(`Bike35` / `Ps35`) emitted from the rear wheel, rate and size from speed
and surface; splash and glass-sparkle banks are original.

**Camera** (`road/RideCamera.lua`): a spring chase camera behind and above
the bike, look-ahead along the road spline, FOV widening with speed (+8 deg
at boost), auto-recentre after 1.5 s of no input, terrain clearance by a
heightfield ray, a cinematic cut at story encounters (the existing
`EventCamera` / `FieldEventCam` for authored shots).

**Seams.**

1. **Town -> road**: in + mode, the world-map pick (the place where the
   world-map hook decides "journey") is wrapped by one + seam: DRIVE loads
   the road room `plus:road/<seg>` at the town's road end; FAST TRAVEL calls
   the vanilla path. Vanilla mode never reaches the seam.
2. **Road -> town**: the gate trigger at a road end sets the destination
   floor and entry point and uses the same room-change path the world map
   uses after a journey (fade, arrival scene if the disc has one, music).
   The place is then marked **visited** (OR1).
3. **Bike <-> on foot (anywhere, OR6)**: GET OFF (slow enough, not in a
   soft-wall band, not on the road's live event stretch) swaps the bike
   controller for the field actor **in the same road room, at the same
   spot** (no room change: the same Field, camera, `PlusField` overlays,
   NPCs, zones). GET ON within 24 u of the parked bike swaps back. The bike
   stays parked as a prop where it was left; if Wes walks more than ~3
   chunks away (or enters an interior and leaves by another door) a
   "whistle" puts the bike back at his side when he next asks to ride.
   Fast travel / quitting while on foot stores the parked spot.
4. **Story events**: road triggers are + triggers with a `when` gate; they
   run ColoScript (`PlusScript`) scenes with a new `p.ride.*` api (stop
   the bike, spawn a rider, start a chase, open a barrier).

<a id="127-save-data"></a>

### 15.7 Save data

`save.plus.road = { visited = { [place] = true }, segments = { [seg] =
{ discovered, stopsSeen } }, stops = { [id] = { visited, cleared } },
checkpoints = { ... }, odometer, rideSteps, parked = { seg, x, y, z, heading },
onFoot = { seg, x, y, z } | nil, paint }`.

* **Saving** is allowed at camps (save points) and in towns, not while
  riding (the save is held while the bike moves, the way `PlusSaveRules`
  holds autosave during + scripts). Because Wes can stop anywhere (OR6),
  the START menu's SAVE also works **anywhere on foot in the open desert
  and while stopped on the bike**, outside a story road event; the spot is
  stored (`onFoot` / `parked`). CONTINUE puts Wes back there (the chunks
  around it load first behind the fade). Quitting while riding resumes at
  the last stop-or-save point.
* The first-visit flag (OR1) is written the moment the town loads, so a
  crash right after arrival never loses fast travel.
* Places the vanilla story already visited before COLOSSEUM+'s road
  existed in a save (an old + slot) count as visited.

<a id="128-performance-and-memory-budgets"></a>

### 15.8 Performance and memory budgets

| | Desktop (MEDIUM, 60 fps) | LOW / phone (JIT off, 30 fps) |
|---|---|---|
| Lua CPU for road (physics, streaming, LOD) | <= 3 ms | <= 6 ms |
| Frame CPU total | <= 10 ms | <= 25 ms |
| Draw calls | <= 250 | <= 120 |
| Triangles | <= 400k | <= 120k |
| Far ring | 8 chunks | 5 chunks, closer fog |
| Shadows | 2 cascades near ring | blob shadow only |
| Dust particles | full | half rate, half count |
| Resident road memory | <= 128 MB | <= 48 MB |
| On foot (OR6) | near 3 x 3 + 1 ahead, far 3 chunks; zone lookup 1 read / step | same, far 2 |
| Chunk decode | worker thread | worker thread; pre-decoded `.bin` (no Lua parsing of text) |

The gfx presets (`GfxSettings` LOW / MEDIUM / HIGH, next-gen) apply to the
road through the same shader patches and post chain as rooms, so the road's
light and fog look like the game's outdoor rooms. A F9 overlay line shows
road ms, chunks resident and uploads per frame. A real phone measurement is
required before R3 closes (the port has never had one).

<a id="129-content-pipeline-blender---game"></a>

### 15.9 Content pipeline (Blender -> game)

1. **Source**: one `.blend` per region (e.g. `south_flats.blend`,
   `canyons.blend`) under the proposed `assets/colosseum_plus/src/` (Git LFS
   for `.blend` is proposed, not set up: the user decides),
   with collections: `terrain` (a displaced grid per region), `road`
   (curves), `props`, `col_*` colliders, `stops` (empties with a stop id),
   `impostor` sources.
2. **Generation helpers** (Blender Python, headless with TEMP / config on
   G:): noise-based dunes and erosion for bulk desert, mesa / canyon kit
   pieces, road carving along curves, splat painting by slope and height.
   Designers then sculpt by hand.
3. **Export** (`tools/colosseum_plus/road_export.py`, headless
   `blender -b --factory-startup`): chunks (`.bin`: heights, splat, kinds,
   holes, instance lists), road splines, stop rooms' collision, impostor
   atlases, and POI meshes as `.glb` (the r3 proposal: <= 2 MB per model,
   1024 textures, 64 joints) into `src/colosseum/plus/data/road/` and
   `.../models/`.
4. **Import at run time**: `PlusModelImport` (**built in round 4**, 15.12)
   turns `.glb` into `.cmdl` / `.canm` in the save folder; terrain chunks are
   read directly. References to disc models (Wes, the bike, POKeMON, NPC
   trainers, disc props) are by name only.
5. **Validation** (on export and in tests): refuse any file whose bytes
   match a cached disc asset (the existing rule), any texture whose
   downscaled perceptual hash is near a cached disc texture, and any data
   file holding disc ids outside the allowed reference fields. A manifest
   records the tool and seed for generated content.
6. **Hot reload**: the PlusEditor gets a **ROAD** layer (gated as now):
   stops, zones, triggers, road-end gates and spawn points are edited live;
   when an exported chunk's timestamp changes, the road reloads it in place.

#### 15.9.1 The asset pipeline as built (COLOSSEUM+ round 4)

See "15.12 Asset pipeline (round 4)" at the end of this section for what
exists, where files live and the limits it enforces.

#### 15.9.2 Art direction: CLEAN REMASTER (OR5)

> **Superseded by the user's decision of 2026-12-16 (ORRE LOOK).** Every new
> COLOSSEUM+ area (gyms, HM obstacle areas, caves, roads and stops, new
> towns and rooms) follows the **same art, texture and decoration themes as
> the original game**, and **reuses the disc's own assets where they fit**:
> room kits, props, textures, materials, skies, decorations, NPC and trainer
> models, always **by reference at run time** from the player's own import,
> never copied into the repo. What must be original (terrain, a missing prop)
> is made to **match Orre's look**: its palette, materials, texture style,
> wear and decoration density, so it sits seamlessly next to disc rooms. The
> port's REMASTER graphics mode applies on top, as for vanilla rooms. The
> "clean remaster" text below is kept for the record; where it differs, the
> ORRE LOOK wins. Follow-up list for the open road: 15.13.
>
> **New rooms are ASSEMBLED, not borrowed** (user, 2026-12-16): every gym and
> new area is a NEWLY CREATED room with its own layout (floor plan, walls,
> collision, doors, camera, puzzle, people) built from the game's assets by
> reference - individual props, wall / floor pieces, textures, materials,
> decorations, lights, skies - and original geometry textured with disc
> textures where no piece fits. Loading a whole existing disc room and
> repopulating it is allowed only as a temporary stand-in while building,
> and is never presented as the finished place.

The user chose a **clean remaster** look for all new terrain, props and
buildings, not a GameCube match. "Clean remaster" here means: the shapes
and colour story of Orre as the disc tells it, drawn the way a modern
remaster would draw it, and **designed to be seen through the port's
REMASTER mode** (NEXT-GEN STYLE = REMASTER: per-pixel light, shadow maps,
SSAO low, probe low, bloom on highlights only, tone map; GRAPHICS.md
"Remaster"). The rule is **"cleaner than the disc, never louder than it"**:
the player crosses from a disc town to our desert in one fade, and the two
must read as one game at a higher finish.

**Shapes and density.**

* Mid poly: silhouettes smooth enough for REMASTER's per-pixel light (no
  visible facets on rocks within 300 u), bevelled edges (one 2-4 u bevel on
  every hard edge so the key light catches it), but no sculpt noise:
  large calm planes, a few strong breaks. Rock = stacked strata blocks
  with chamfered edges, not lumpy blobs.
* Budgets per prop: small 300-1,500 tris, medium (arch, hut) 2-6 k, hero
  (train wreck, outpost) <= 20 k; terrain from the heightmap (15.5).
* Real-world scale against the disc's Wes (about 17.5 u tall in field
  units): a door 1.15 x Wes, a camp tent 1.4 x.

**Materials** (PBR-lite, the port's shader inputs: base colour, a
packed "ORM"-style map read as roughness + AO, optional normal map; no
metal except on Cipher / rail / vehicle props):

| Material | Base colour (linear-ish sRGB) | Roughness | Notes |
|---|---|---|---|
| Desert sand | #D9B98A, dune shadows tinted #B98F66 | 0.92 | soft macro ripples in the normal map only; no baked shadow |
| Hardpan | #C7A27A with crack lines #9C7656 | 0.85 | crack decal tiles, 2 scales to hide repeats |
| Red rock / mesa | #B2603E, strata bands #C9805A / #8E4A33 | 0.78 | horizontal banding from the export (world-space Y), crisp bevels |
| Scrub / dry grass | #9C9A5A -> #C2B479 | 0.8 | alpha-cut cards with a soft fade, wind sway in the vertex shader |
| Oasis green | #5E8F4B, water #3E8FA0 -> #9FD3D0 shallows | 0.5 / water via the port's water kind | |
| Weathered wood | #8A6A4C | 0.75 | |
| Painted metal (Cipher, rail) | #5A6470 / Cipher accent #6B3FA0 | 0.45, metal 0.6 | chipped edges, one clean accent stripe |
| Old stone (ruins) | #CDBB9B | 0.7 | engraved glyphs as normal-map detail, never text |
| Glass sand (E14) | #E8E2D6 + sparkle | 0.2 | |

* Textures: **painted, low-frequency, de-lit** (no baked light or AO in
  the base colour; AO lives in its own channel so SSAO and the bake do not
  double). Texel density 2 texels / u near the road (about 2x the disc's
  outdoor density, so REMASTER's upscale and the texture agent's
  enhancement are not needed on our art), 1 texel / u far.
* At most ~60% saturation on any large surface (the disc's towns are
  sun-bleached); strong colour only on small accents (signs, flags,
  Cipher purple, oasis green).

**Palette and value.** Value range of large surfaces 0.35-0.85 (so a
noon desert never clips white under the tone map and bloom stays on true
highlights: metal glints, water). The palette is measured against the
disc's outdoor rooms **at run time** (a dev histogram of the player's own
rendered frames, numbers only, nothing saved but the means) and the
light set (below) is tuned so our sand's mean under REMASTER is within
~10 levels of the disc towns' ground; GRAPHICS.md's notes on REMASTER's
warm sand (blue channel low) are the known bias to correct for.

**Lighting** (the road's light set, 15.2; same light model as REMASTER
rooms, so no new shader path):

| Phase | Sun dir (elev.) | Sun colour / intensity | Sky ambient (top / bottom) | Fog colour, start-end |
|---|---|---|---|---|
| Dawn | 8-15 deg, east | #FFB98A x 0.8 | #8FA4C8 / #D8A88A | #E3BFA3, 1,500-9,000 u |
| Day | 35-65 deg | #FFF1DC x 1.0 | #9EC3E6 / #D9C3A0 | #D9D2C4, 3,000-14,000 u |
| Dusk | 8-15 deg, west | #FF9B5E x 0.75 | #6E6FA8 / #D08A66 | #C99A86, 1,500-9,000 u |
| Night | moon 40 deg | #9FB4E0 x 0.25 | #1C2340 / #2E2A35 | #20263A, 800-6,000 u |

* Shadows: one sun shadow (cascades as 15.8); props and terrain **cast**
  (unlike disc rooms, our art has no baked shadows, so ROOM SHADOWS = GAME
  does not apply to road chunks).
* Night: point lights only at camps / outposts (warm #FFB46B), max 4
  resident; no other light on the open desert.
* Sky: an original gradient dome + a cloud layer per phase + stars at
  night; the sun disc blooms (the one sanctioned bloom source).
* **Next to the disc's towns**: over the last ~800 u of a road end the
  light set, fog and exposure blend to the town's own disc light / fog (read
  from the room at load, `GfxLightsImport`), and the town impostor is
  painted in that town's measured palette. Under the classic (non-next-gen)
  presets the road falls back to vertex-lit terrain with the same base
  colours; it is designed for REMASTER, but must still read correctly on
  LOW (phones).

<a id="1210-phased-roadmap-agent-rounds"></a>

### 15.10 Phased roadmap (agent rounds)

| Phase | Builds | Needs first | Rounds |
|---|---|---|---|
| **OR-R1 Prototype** | one generated segment Outskirt Stand -> Phenac (R1), flat-ish heightmap, bike controller v0, chase camera, **dismount / mount anywhere with `TerrainCollision`** (OR6), DRIVE / FAST TRAVEL choice and first-visit rule, road end -> Phenac arrival, one test stop + biome zone grid with a wild table, `plus:road` room. Round 4 started it with a flat test patch (15.10.1) | + foundation r1-r3 (exists) | 2-3 |
| **OR-R2 Controller + camera polish** | surfaces, slopes, airtime, boost, lean, rider seat via `Rider35`, dust via `Bike35`, full pad / keyboard / touch, road assist, HUD compass | R1 | 2 |
| **OR-R3 Streaming + 3 POIs** | chunk format (incl. zone grid, `walk_*` floors), worker decode, LOD rings for bike **and on foot**, impostors, collision hash, camp + cave + ruin stops, open-world save / continue anywhere, budgets measured (desktop + LOW, phone if available) | R2 | 3-4 |
| **OR-R4 Blender pipeline** | terrain / road / chunk export scripts, generation helpers, editor ROAD layer. (**`.glb` -> game, validator and hot reload already built in round 4**, 15.12) | R3; editor P4 partly | 2 |
| **OR-R5 Story encounters** | `p.ride.*` api, roadblocks, Cipher checkpoints, thugs pull-over, chases, races, weather set-pieces | R2, PlusBattle (exists) | 2-3 |
| **OR-R6 Systems integration** | save, resume rules, ride steps -> heart gauge / Day-Care / Glow, journal + map markers on the road, Nuzlocke / randomizer areas, real-clock time of day (OR7 light set) | R3, R5 | 2 |
| **OR-R7 Main-story network** | R1-R9 terrain and ~25 stops (incl. P2, I1, I3, I5, I6, I7 approaches), minor finds between stops, biome zone painting for the whole walkable band (OR6), clean-remaster prop kit (OR5) | R4, R6; base story at credits for content | 7-10 |
| **OR-R8 Post-game network** | R10-R14 and ~15 stops, the moving crawler, E2 road cells | R7; P10 chapters | 4-6 |
| **OR-R9 Online** | ghost riders, ride together, co-op battles at stops | R6; online worlds + co-op battles (exist) | 2 |
| **OR-R10 Look + performance polish** | palette match pass, phone tuning, night lighting, sound pass (engine loop original; music rows by reference) | all | 2-3 |
| **Total** | | | **~29-40** (OR6's walkable band adds ~2-3) |

* **Overlap with the main roadmap**: Sable Flats, the Phenac outskirts
  trail and the Mt. Battle side trails move into the road (P8 shrinks by
  about 2-3 rounds); the "wild trails" part of P5 is reused, not rebuilt.
  Net cost added to COLOSSEUM+: **about 24-34 rounds**, which fits agent B's
  line (P4 -> OR-R1..R4 -> P7 -> OR-R7/R8 with P8 / P10).
* **Dependencies on remaining port work**: the base story to the credits
  (for content, not for R1-R6); `PlusModelImport` (proposed, not built);
  the room editor P4 for stop rooms; the gfx pipeline's shader patch sites
  for a new terrain material; a real phone run; the dismount / mount clips
  (which disc clips exist for Wes getting on the bike is unknown).

#### 15.10.1 Round 4: the drivable test patch (OR-R1 feasibility)

Built as a proof, not content (`src/colosseum/plus/road/`, data
`rooms/road_test.lua` with `road = "test_patch"`, reached from the model
lab's side door `lab_road`; dev content):

* `Terrain.lua`: original generated desert in the 15.5 chunk shape (2,048 u,
  65 x 65 heights at 32 u, seeded value noise, a flattened S-shaped road
  strip, surface kinds sand / hardpan / road as vertex colours in the 15.9.2
  palette), built as ordinary `.cmdl` meshes (6 chunks, 4,096 x 6,144 u:
  ~160 ms to build on this PC, 8,192 triangles per chunk).
* `TerrainCollision.lua`: the open terrain as a **field collision object**
  with `FieldCollision`'s methods (`floorAt` bilinear height + normal,
  `pushWalls` soft walls + circle colliders, no triggers yet). Getting off
  hands Wes to the port's own field movement, camera and clips on this
  collision: **dismount anywhere works with no stop room** (OR6).
* `RoadPatch.lua`: swaps the + room's base mesh / collision for the terrain,
  draws the real-clock sky and light set (OR7; `colosseum_plus/dev/clock.txt`
  "HH:MM" overrides behind the dev gate), and runs a RIDE mode: the disc's
  journey rider model (`bike_hizuki` / `bike_pokemon` by World34's flag
  rule, by reference) seated by `Rider35`, steering / throttle / brake /
  boost from keyboard (A D / W S / Shift) and pad (stick + D-pad / RT / LT /
  A), the field's own camera as a chase camera, surface top speeds (sand x0.7,
  hardpan x0.9), slope drag, bounce on prop colliders, ride steps (1 per
  120 u). GET OFF when slower than 40 u/s (E / Enter / pad X), GET ON within
  24 u of the parked bike. Leaving the room by any room load restores the
  field (the next room load releases the terrain).
* Played in the real app (launcher -> COLOSSEUM+ -> CONTINUE; the harness
  loads the room and feeds the ride input through `RoadPatch.inject`, since a
  harness cannot hold a key down): 60 fps on this PC, ride, turns, boost,
  off-road onto sand, brake, get off, walk on the terrain, get on refused far
  away, get on at the bike, dusk and night skies, and the field restored on
  leaving.
* **Gaps found**: the disc has no bike-only model (`bike_hizuki` = Wes +
  Rui + bike, `bike_pokemon` = Wes + bike), so the PARKED bike still shows
  its riders while Wes walks beside it (next: hide the rider joints by
  skin weights, or a clean-remaster bike model); no pitch / roll on slopes
  yet; no streaming (all chunks resident); the base room's props still load
  (not drawn); the chunk meshes are vertex-coloured, not textured yet.

#### 15.10.2 Round 5: OR-R1, the first real road segment (R1)

Built and played in the real app (launcher -> COLOSSEUM+ -> CONTINUE, keys
held / pushed, no teleport on the road):

| Piece | Where | What it does |
|---|---|---|
| Segment data | `data/rooms/road_r1.lua` (`plus:road_r1`, base `S1_out` by reference) | `segment = { seed, grade, chunks (4 x 10 = 8,192 x 20,480 u), curve (road centre, Catmull-Rom), a = Outskirt Stand entry 1, b = Phenac City entry 1, stage, biomes, stops }`; ~68 s at cruise end to end |
| Network + travel seam | `road/RoadNet.lua` | the network = + rooms with a `segment`; leaving a place by its map edge offers **DRIVE / FAST TRAVEL / STAY** when a built road starts there; FAST TRAVEL = the game's world map with OR1's rule (a road place can be picked only once visited; places no built road reaches keep the vanilla journey); DRIVE = the same map limited to places a road from here reaches, the pick loads the road room at the right end (no journey cutscene; the map's POST script still runs); **visited** = written the moment a place's room loads; old + slots: places whose marker shows count as visited (once), NEW GAME: none |
| Terrain v2 | `road/Terrain.lua` (`segment`, `grid`, `mesh`, `zoneAt`) | dunes + hills + flat-topped rock outcrops kept away from the road, a road grade along z (0 at both gates), kinds sand / hardpan / road / ROCK (outcrops + steeper than ~31 deg), the 16 x 16 zone grid per chunk (0 = road + 120 u shoulder), textured meshes (one part per kind, palette blended per vertex over the 3 x 3 kinds), 3 levels of detail with skirts |
| Original textures | `road/TerrainTex.lua` | four tileable detail maps generated from code (sand ripples, hardpan crust cracks, road gravel, rock strata), de-lit, near-neutral; colour from the blended vertex palette (15.9.2) |
| Streaming | `road/RoadStream.lua` | grids on demand; meshes in rings around the bike / Wes pushed 1.4 s ahead along the velocity: ring <= 1 full, 2 step 2, 3 step 4, release beyond 4; 1 build per frame (3-30 ms each), 16 warm behind the enter fade (~0.3-0.5 s) |
| Ride feel | `road/RideFx.lua` | four contact points -> pitch / roll + lean into turns (max 0.32 rad) on the bike's model matrix; the parked bike drawn WITHOUT riders (palette slots of every character subtree - joints whose flags' low byte is 0x86 - collapsed per instance); the journey's dust (Bike35 bank) behind the bike while moving; camera keeps clear of the terrain, FOV +8 deg at boost |
| Light | `RoadPatch.gfxRec` + `GfxLights.forOwner` wrapper (only while a road is up) | the real clock's light set and FOG handed to the gfx pipeline as the road room's light record, so REMASTER lights and fogs the road by the clock, not the base room |
| Encounters + stops | `road/RoadZones.lua` | on the bike never a roll (OR2); on foot the zone grid -> `segment.biomes` (sand / hardpan / rock tables, a night table by the clock), PlusBattle.roll per 8 u, 8 steps grace after getting off, calm inside a stop circle (only the stop's own + zones roll); a stop banner (name, GET OFF) on entering its circle |
| Stop | R1's Sable Flats relay hut (z 9,000) | the keeper (+ NPC, disc character by reference) rests the party (`p.heal`) and saves (`p.save` = an explicit save, the PC's rules); a spring zone (its own table) |
| Save | `PlusSave.cleanRoad` + `store.doc.road` | visited, odometer, ride steps, stops seen, the SPOT (parked bike + Wes on foot, or stopped on the bike) once a second when not moving; a moving bike holds both saves (`PlusSaveRules`); CONTINUE restores the spot; leaving by a gate clears it |

Played: Outskirt Stand edge -> choice; FAST TRAVEL listed only Outskirt Stand
(Phenac never visited: harness fixture); DRIVE -> Phenac -> road at end a;
ride 8.5 k u to the relay hut (banner), get off (rider-less bike), keeper rest
+ save, walk into the dunes -> wild NATU / DIGLETT (RUN), back on the bike,
dusk / night (dev clock), on to Phenac's arrival entry 1 (Phenac marked
visited); Phenac edge -> FAST TRAVEL now lists Outskirt Stand; DRIVE back ->
road end b; get off, quit on foot -> CONTINUE on foot at the spot; ride, hard
turn (roll 0.26 rad), stop on the bike, quit -> CONTINUE on the bike -> ride
to Outskirt Stand's arrival. 60 fps on this PC except the enter frame.

**Gaps (next OR rounds)**: the road's map direction does not follow the world
map picture (Phenac is west of the Stand there; the road runs +z); no town
impostor / gate model at the ends (a fade only); no worker-thread decode;
hardpan cracks still read as regular plates; the lean is bones-free (the
whole model rolls); the parked bike keeps the sidecar empty (Rui walks);
no ROAD layer in the editor; music = the world map's song. (Round 6 closed
all of these except the sidecar, below.)

#### 15.10.3 Round 6: R1 polish, worker terrain, the ROAD layer, R2 and the first road event

Built and played in the real app (launcher -> COLOSSEUM+ -> slot 3 CONTINUE,
keys held / pushed):

| Piece | Where | What it does |
|---|---|---|
| Road frame | `road/RoadFrame.lua` | a segment is AUTHORED in road units (z along the road from end a, x across, +x = the rider's LEFT riding a -> b); the world heading a -> b is read at run time from the two places' MARKER positions on the player's own world map screen (window 0xBD's layout elements) and snapped to 5 deg; map x -> world +x (east), map y (down) -> world +z (south), so north = -z and the clock's sun rises in +x as before. `segment.dir` is only the fallback (no map). R1 now heads WEST (-90 deg from the markers: Phenac lies west of the Stand); R2 Phenac -> Pyrite -85 deg. Spots are saved in road units, so a re-read heading never strands a save |
| Turned terrain | `road/Terrain.lua` (`segment(def, frame)`), `RoadStream`, `TerrainCollision` | the road's shape (curve, grade, shoulder) in road units, the desert noise at WORLD points; world chunk range = the turned rectangle's bounding box, only chunks touching the rectangle are meshed (`chunkUsed`), soft walls clamp in road units, UVs in road units (the road's grain runs along it) |
| `roomSet` in world | `PlusField.roomSet` -> `RoadFrame.worldSet` | a road room's people / zones / triggers / doors are world copies of its road-unit data (cached per frame); the data is never rewritten |
| Gates + impostors | `road/RoadGate.lua` | at R.GATE = 1,000 u from each end: two sandstone pillars, beam, sign board and pennants in the town's colour (original boxes, CmdlFormat vertex colours, the 15.9.2 palette; pillar colliders); beyond it on a flat PLAZA (Terrain.PLAZA 1,300 x 1,800 u) the town IMPOSTOR, `segment.a/b.impostor = { style }`: "stand" (diner car, water tower, fuel canopy), "city" (pale wall with towers, domed halls, a spire), "mine" (rust sheds, chimneys, a head frame). Seen from ~7,000 u through the fog. Wes starts 150 u outside the gate, riding away from the town |
| Hand-off | `RoadGate.begin / tick / draw` (+ one draw line in `PlusBoot`) | crossing the gate freezes the road's last 3D frame into a canvas, loads the town at the world map's arrival entry at once (the field's black fade is skipped) and dissolves from the road frame into the town over 0.8 s |
| Music | `RoadGate.installMusic` | the road keeps the world_map script's song (sound function 1, native 138 = `WorldMap.MUSIC`): the disc's journey is played from the map floor and runs under that song; the map floor's post (0x800255A4) fades the music over 2,000 ms after a journey, so the town's song request in the hand-off window gets that 2,000 ms fade |
| Choice box | `RoadNet.fitMenu` (wraps the skinned `E:skinMenu` once) | DRIVE / FAST TRAVEL / STAY widen the game's 150-wide YES / NO box to the longest label, growing left (the right edge stays on the message box's edge) |
| Map walk | `RoadNet.hopNeighbour` (wraps `WorldMap.neighbour` in + map modes) | a filtered map (DRIVE / FAST TRAVEL hide places) stays walkable with the disc's links: a press whose link reaches a hidden marker goes on through it in the same direction (Phenac -left-> the hidden Under -left-> Pyrite) |
| Hardpan | `road/TerrainTex.lua` | two crack networks of different plate size, each shown only where its own noise mask is high (big plates here, small there, cracks that stop), a crack width that varies along a crack, a three-scale warp, hairlines in patches; hardpan tiles over 352 u (sand / road 128, rock 192) |
| Rider lean | `road/RideFx.lua` | the turn lean is put on the RIDERS' BONES: every character subtree's palette entries (joints whose flags' low byte is 0x86 and below) turn about the model's forward axis through a seat pivot (the subtree's lower-quarter joint height under its root); the sidecar bike itself only banks 20 % (`BIKE_LEAN`). Played: 0.256 rad on the riders, 0.105 on the bike in a hard turn |
| Worker terrain | `road/RoadWorker.lua`, `RoadStream:useWorker / collect / nearReady` | one `love.thread` per road visit runs `Terrain.grid + Terrain.mesh` in its own Lua state (the segment record serialised + the frame); the main thread only uploads (CmdlMesh.fromBytes, 2 a frame, 0.7-2.5 ms once the terrain textures exist). The enter holds the field's black fade until the near ring is up (115-300 ms, cap 2 s) instead of building 16 chunks in one frame. Without threads (tests) the round-5 main-thread path runs |
| Editor ROAD layer | `PlusEditor` (layers 6 STOP, 7 ROAD EVENT) | in a road room the editor works in the world and writes road units back (`dataOf`); N makes a stop / road event at Wes, [ ] its radius, P picks a stop's kind / an event's + trainer; the panel shows the selection in road units and the heading. Fixed: an export of a road room kept only base / title / entries (round 5 would have dropped `segment`) - every other key now survives |
| R2 | `data/rooms/road_r2.lua` (+ encounters / trainers / quests / text) | "The Wash Road", Phenac City (M1_out entry 1) -> Pyrite Town (M2_out entry 1), 8,192 x 26,624 u (52 chunks, ~90 s at cruise), seed 23, a canyon-wash curve; biome tables dunes / wash / rocks / night; a stop (DRY WASH CAMP: rest + save) with a pool zone; impostors city -> mine |
| Road event | `road/RoadEvents.lua`, `segment.events` | the OR-R5 prototype, a ROADBLOCK: a barricade (striped sawhorses + cones, colliders) across the road and its guard (a disc Cipher peon character by reference, shown while the event's + flag is unset). Riding into z +- (r + 220) forces the brake (a banner), Wes gets off, the event's + script runs on foot: lines with the guard's name plate and head, `p.trainer` -> PlusBattle (`pkx_agent_m_a1` on `M2_out_bf`), the + flag on a win; the barricade, its colliders and the guard go. A loss (`lose = "continue"`) heals and sets Wes back on the bike 700 u before the block, facing away; walking into it starts it too |

Played: Outskirt Stand edge -> the fitted choice box -> DRIVE -> R1 heading W
(HUD compass) -> looking back at the Stand's gate + impostor -> Phenac's
domes and spire on the horizon 3,200 u out -> through the gate, the road frame
dissolving into Phenac's arrival (song with the 2,000 ms fade); a hard turn
(riders lean on their bones); back through the Stand's gate. Phenac -> DRIVE
-> Pyrite (the cursor hops over the hidden Under) -> R2 -> the bike stopped by
the CIPHER ROADBLOCK -> CIPHER PEON lines -> trainer battle (HOUNDOUR, KOFFING)
won -> prize 640, block and guard gone -> back on the bike -> through Pyrite's
gate into its arrival entry 1. Editor on R2: layer 6 STOP, a new stop at Wes,
its radius widened, layer 7 lists the roadblock, Ctrl+E exported the room to a
scratch copy of the data folder (COLOPLUS_REPO): stops, people and the curve
in road units, `segment` intact. Harness fixture:
Pyrite's world-map marker flag (1016) set in the test slot (story 997 has not
shown Pyrite yet; roads open with markers).

**Frame times** (this PC, MEDIUM / REMASTER): riding 60 fps (3,823 frames, 3
over 33 ms: three chunk uploads with the first textures); the DRIVE enter's
main-thread road work is 106-275 ms (frame + spawn grid + worker start, gates,
rocks + rider); no terrain mesh is built on the main thread. The load frame is
still long (0.8-2.8 s) because of the + room's DISC people: loading the relay
keeper's model (`FieldActor.model`, its textures) costs 0.5-2.3 s - the same
cost a disc room pays for its people on load; it happens behind the black fade.
Next: load + people of a road room in the background or near their stops.

**Gaps**: the sidecar stays empty when parked (Rui walks); the enter frame's
disc NPC model loads (above); impostors are block art (a Blender kit later,
OR-R4); the road event is one kind (roadblock; chases, races and set pieces
are OR-R5's rest); the brief named Phenac -> Pyrite "R2" while the table above
lists R2 as the Phenac outskirts loop and R3 as Outskirt Stand -> Pyrite - the
data id is R2 as briefed; the network table should be renumbered once the user
confirms the order.

**Risks.**

* **Scale of original art**: 14 segments of believable desert is a lot.
  Mitigation: generated terrain + a reusable kit of rocks, mesas and ruins;
  ship the main-story network first; stops reuse disc props by reference.
* **Phones with JIT off**: streaming, Lua physics and draw calls. Mitigation:
  binary chunks, worker decode, fixed 30 Hz on LOW, the budgets in 15.8
  measured from R3 on, road assist.
* **Matching the game's look**: original terrain next to disc towns may
  clash. Mitigation: road ends are impostor + fade seams, not geometry
  joins; light and fog blend to the town's disc values; palette pass.
* **Rider animation**: the disc only has a riding loop; turning, stopping
  and dismounting are procedural. Mitigation: lean / crouch on bones, a
  fade-cut dismount until better clips are found.
* **Story pacing**: a mandatory first drive could slow urgent story beats.
  Mitigation: the first drive between two neighbours is short (~2 min
  without stops); urgent story travel that the disc forces (scripted
  warps) stays a warp.
* **Legal**: disc geometry or textures creeping into chunks. Mitigation: the
  validator, perceptual hash, and the original-only manifest.
* **Save bloat** and old saves: small road block; old + slots get
  "visited" from story flags.

<a id="1211-decisions-needed-from-the-user"></a>

### 15.11 Decisions (status after the user's answers, 2026-12-15)

| # | Question | Status |
|---|---|---|
| OR-D1 | Road network size | **Decided: FULL network** (14 segments, ~40 stops, in phases) -> OR4 |
| OR-D2 | Art style for new terrain | **Decided: CLEAN REMASTER** -> OR5, 15.9.2 |
| OR-D3 | Getting off | **Decided: ANYWHERE in the desert** -> OR6 (15.4 zones, 15.5 TerrainCollision, 15.6 seam 3, 15.7 save) |
| OR-D4 | Day and night | **Decided: REAL CLOCK** -> OR7 (15.2) |
| OR-D5 | Urgent story legs keep the disc's warp | **Default (proposal): yes**, only where the disc itself warps. User can change. |
| OR-D6 | Fishing at the oasis and coast | **Default: later / TBD**; shore zones meanwhile. User can change. |
| OR-D7 | Ghost riders online | **Default: on** in shared worlds (option: friends / co-op only). User can change. |
| OR-D8 | Ride steps | **Default: 1 per 120 u** (~300 per segment). User can change. |

### 15.12 Asset pipeline (round 4): Blender -> .glb -> the port's formats

This is the plan's step 3-6 of 15.9 for **models**, built and played in the
real app (terrain chunk export is still OR-R4):

| Piece | Where | What it does |
|---|---|---|
| Headless export script | `tools/colosseum_plus/make_test_assets.py` (+ `run_blender.ps1`) | Blender 4.2 LTS, `-b --factory-startup --python`, TEMP / TMP and `BLENDER_USER_CONFIG / SCRIPTS / DATAFILES / EXTENSIONS` pointed at a scratch folder (nothing written to the system drive); builds ORIGINAL assets from code (a cube, a strata rock with a 64 x 64 painted texture, a 5-joint skinned figure with one 60-frame clip) and exports `.glb` (1 Blender unit = 1 field unit; Wes is ~17.5 u) plus an export manifest (tool, script, seed) |
| Source / exports in the repo | `src/colosseum/plus/data/models/*.glb` + `models/models.lua` (kind `models`) | the three test models are 2-18 KB each (33 KB total). No `.blend` sources yet (the test assets are generated by the script); `.blend` files, when there are some, go to `assets/colosseum_plus/src/` - **no Git LFS change was made**; adding LFS for `.blend` is the user's call |
| Data | `models = { { id, file = "models/<x>.glb", scale?, loop?, title? } }`; a prop or npc uses `model = "plus:<id>"` | validated (file pattern, scale range), cross-checked (a `plus:` model not listed is an error), the `.glb`'s mtime joins the hot-reload set |
| `PlusModelImport.convert` | `src/colosseum/plus/PlusModelImport.lua` | glTF 2.0 binary: meshes (POSITION, NORMAL, TEXCOORD_0, COLOR_0, JOINTS_0 / WEIGHTS_0, triangles), materials (base colour factor linear -> sRGB, base colour texture PNG / JPEG embedded, wrap, BLEND), node TRS / matrix (static meshes baked to model space), one skin (depth-first joints, rest TRS as HSD Euler `T * Rz * Ry * Rx * S`, inverse binds 3x4), animations resampled at 60 fps into HSD LIN float keys (collinear keys dropped) -> `.cmdl` (CmdlFormat.build) + `.canm` (CanmFormat.build), so `FieldActor` / `Skeleton` / `HsdAnim` / the gfx paths treat it like a disc model |
| Limits | `PlusModelImport.LIMITS` | .glb <= 2 MB, textures <= 1024 px and <= 8 per model, <= 64 joints, <= 60,000 vertices / triangles, <= 16 clips of <= 1,200 frames; external buffers / images, Draco and other required extensions, non-triangle primitives are refused with a reason |
| Disc guard | `PlusModelImport.guard` | geometry: disc models and rooms whose triangle count is within 2 % are read from the player's cache and compared as sets of vertex positions normalised to their bounds (scale-invariant); >= 90 % shared -> REFUSED (models under 24 triangles are primitives and are not compared). Textures: same-size disc textures decoded and compared as 8 x 8 colour thumbnails. Nothing from the disc is kept. Proven: an in-memory `.glb` built from the disc's `t_box_00` was refused (100 % of positions); the three test models passed (rock: 538 same-size textures compared in ~115 ms) |
| Save-folder cache | `colosseum_plus/models/<id>.cmdl / .canm / .meta.lua`, textures `plus<28 hex>.png` | keyed by the `.glb` SHA-1 + options (scale / loop) + cacheVersion; a hit skips conversion and the guard; textures go straight into the field's TexCache (`plus...` names cannot collide with disc hashes) |
| Hot reload | `PlusEditor` (gate as before) + the content watcher | a re-exported `.glb` (mtime change) converts again and every actor using it is rebuilt in place, also while the editor is open; the editor's model picker (G) lists `plus:` models first. Proven in the real app: a re-exported green cube swapped in 2.1 s with the editor open, and back |
| The + room | `rooms/model_lab.lua` (`plus:model_lab`, base `M1_houseA_1F` by reference) | the cube and rock as props, the figure as an npc playing its clip, lit by the port's renderer (MEDIUM preset, NEXT-GEN STYLE REMASTER on this kit) |


<a id="1513-orre-look-follow-ups-and-oases"></a>

### 15.13 ORRE LOOK follow-ups and OASES (user, 2026-12-16)

**Follow-ups for the open road (to match the ORRE LOOK, next OR rounds):**

1. `road/TerrainTex`: replace the four generated detail maps by the disc's
   own outdoor ground textures by reference (the sand / cracked-ground
   textures of the Outskirt Stand, Phenac outskirts and Pyrite outdoor
   rooms, picked by name from the cache at run time); the generated maps
   stay only as a fallback.
2. Terrain palette: sampled from those disc textures' means at run time
   instead of the 15.9.2 hex values.
3. `road/RoadGate` gates and town impostors: rebuilt from disc props and
   room pieces by reference (the Stand's fences and signs, Phenac's wall
   and dome pieces, Pyrite's sheds and head frame); box art only where
   nothing fits.
4. Rocks and outcrops: the disc's rock and cliff props first.
5. Sky: the disc's own outdoor sky domes and cloud textures by reference,
   tinted by the real-clock light set.
6. Stop props (camps, relay hut, barricades): disc crates, barrels, tents,
   Cipher barricade pieces and vehicles first.
7. The field-move test canyon (`plus:hm_lab`) still stands on original
   geometry (developer content): move it onto a disc outdoor kit.

**OASES** (user request 2026-12-16). Off the bike the desert has **oases**
where the land allows it: a pool with palms, reeds and rocks, walkable
around, built from the disc's water material, plants and rocks by
reference (Phenac's water and palms, Agate's greenery, the Stand's rocks).

* **What one is**: a POI stop of kind `oasis` with its own biome zone: a
  **shore table** (water and grass species: Lotad, Psyduck, Marill,
  Oddish, Seedot, Wingull lines; a night table with Hoothoot, Spinarak), a
  **water table** used once SURF exists (16.3), a DIVE patch where the pool
  is deep; a rest place (heal + save like a camp), items, a trainer or two,
  quest hooks (board requests, Light trail hints).
* **Placement rules**: never on the road (>= 600 u off its centre, reached
  on foot); in low ground (a basin, a mesa foot, a wash bend), never on a
  dune crest; at most one per segment, none within 4,000 u of a town or of
  another water stop; the terrain under it is flattened and its zone grid
  painted `shore`.
* **Which segments**: R1 (a spring in Sable Flats' side valley), R2 (a pool
  in the wash bend past Dry Wash Camp), R4 (the Old Well oasis), R5 (a
  foothill spring below Tobin's lookout), R11 (a lagoon before the salt
  marsh); none on R3 / R6 / R8 and none in the glass flats.
* **Build**: not in round 7 (gym / HM goals first); next OR round: R2's
  wash-bend oasis first, then R1's spring.

<a id="1514-road-round-1"></a>

### 15.14 ROAD round 1: the full network, rivers, the disc's animated water (2026-12-16)

User (2026-12-16): "We also need the ability to DRIVE between ALL towns and areas, RIVERS, and more; also the
water in the oasis isn't animated at all." Built and played in the real app (launcher -> COLOSSEUM+ -> slot 3
CONTINUE, held keys, the towns' map edges WALKED to; kit `scratch_claude/colosseum/road1`).

**The network (every disc place by road).** The disc's world map has nine places (read from the player's own
world map rows: Outskirt Stand S1_out, Phenac M1_out, Pyrite M2_out, Agate M3_out, the Under M4_out_2, the
Laboratory D1_out, Mt. Battle D2_out, Realgam D4_out, the Snagem hideout S2_out_2). There is no Gateon Port and
no Relic Forest in Colosseum (both are the later game's: 15.3 already keeps them out); Agate's relic grounds stay
inside Agate. Seven segments now join all nine places (the Under counts with Pyrite: the disc's own map rule
`WorldMap.SAME` makes Pyrite <-> the Under "no journey" - they are one place on the map; FROM CODE, 0x80025730). The
segment ids follow the 15.3 table where the ends match:

| Seg | From -> to | Length (u) | Heading (markers) | Terrain | Stops / events |
|---|---|---|---|---|---|
| R1 The Long Road | Outskirt Stand -> Phenac | 20,480 | -90 (W) | dunes, hardpan, a dry wash dip | Sable Flats relay hut (camp), SABLE SPRING (pool), Sable Ranch Track (+ town signpost) |
| R2 The Wash Road | Phenac -> Pyrite | 26,624 | -85 (W) | wash curve, a dry wash dip | Dry Wash Camp, Wash-Bend Oasis (room), SALTWIND COVE TRACK (door to ASSETS r2's hamlet), Cipher roadblock |
| R4 The Mine Road | Pyrite -> Agate | 22,528 | -165 (NNW) | a canyon out of Pyrite, mesas, a dry wash | Rustgate Mine Camp, OLD WELL OASIS (pool + keeper), a rock arch |
| R5 The Valley Road | Agate -> Mt. Battle | 26,624 | 105 (E) | green scrub foothills, the TOBIN RIVER | Riverbend Camp (river-side), Foothill Spring (pool), Tobin Rapids |
| R6 The Lab Track | Phenac -> the Laboratory | 14,336 | -140 (NW) | a salt pan, wire fences | Abandoned Research Outpost (camp), CIPHER CHECKPOINT #2 (road event) |
| R8 The Tower Road | Phenac -> Realgam Tower | 12,288 | -105 (W) | a wide paved highway (roadHalf 80, asphalt, lamps) | Tower Road Bus Stop (camp) |
| R9 The Canyon Road | Outskirt Stand -> Snagem hideout | 14,336 | -170 (N) | a deep canyon (walls beside the road), a side dry wash | the gang's old lookout (camp), a crashed truck |

* Data-driven as before: each is a `rooms/road_*.lua` with a `segment`; the heading comes from the two places'
  world-map markers (`RoadFrame`); shared stop / checkpoint data in `encounters/roads.lua`, `trainers/roads.lua`,
  `quests/roads.lua`, `text/en/roads.lua`.
* **Road ends with aliases**: `segment.b = { place = "S2_out_2", also = { "S2_out_1", "S2_out_3" } }` - a map edge
  in any yard of an area starts its road (`RoadNet.isEnd`). `RoadNet.graph / reachable` (tests, the report).
* **FLY / entries**: a road room entry past the two ends (3+: FLY to a camp, back from a stop's room) now puts Wes
  ON FOOT at that entry, the bike waiting where it was parked (the saved spot) or beside him (round 9's FLY to a
  camp landed him at the road's start).
* **+ towns**: a stop with `town = { room, entry, x, z }` gets a door to that + room only once the room exists in
  the content (`RoadFrame.worldSet`), so a town another round is building is a signpost until it lands. R2's
  SALTWIND COVE TRACK leads to `plus:saltwind_cove` entry 1 (its east road gate); R2's entry 5 is the way back
  (the cove's `to_road` door now points at `{ room = "plus:road_r2", entry = 5 }`, one "-- road1" line). R1's Sable Ranch Track
  waits for a `plus:sable_ranch`.

* A first build had an RU "Under Spur" Pyrite -> the Under; played, the disc's map refuses that pick (same place,
  no journey), so it was removed: from any other town the Under stays a FAST TRAVEL / vanilla journey place, and from
  Pyrite it is the vanilla walk down.

**Rivers, washes, pools** (`road/RoadRiver.lua`, pure - the terrain worker uses it). A segment's `rivers` (road
units, upstream -> downstream, Catmull-Rom smoothed, a spatial hash for distance queries) carve a channel (bed
`depth` below a water `level` that runs from source to mouth), banks and an eased valley into the generated land;
`dry = true` is a DRY WASH (a pale sandy bed, no water). Where a river meets the road the crossing is found
automatically: a **bridge** (the road ramps up to clear the water by 20 u; a deck of planks, stringers, rails,
posts, stone piers and abutments - original geometry in the Orre palette - is the floor there for the bike and
for Wes), a **ford** inside a `fords` range (the road dips to the water: shallow, speed x0.5) or a **dip** across
a wash (the road keeps its own surface across the bed). `rapids` ranges run shallower with the disc's stream
tracks played faster; `surf` ranges become hm/HmSurf `water` circles (generated, never written into the data:
walking into them asks SURF; surfing rides ON the water - the floor is its surface - and rolls the section's own
table). Deep water outside a SURF section BLOCKS walking and riding (a soft push to the near bank, or back onto a
deck). `pools` (oases in the open terrain) sit in a flattened basin in low ground with an oasis-green ring, a
pool of the disc's water, a SURF circle with its table. New terrain kinds 5 water / 6 shallow / 7 wash bed /
8 oasis green (zones: water / shore / wash / green, the last three falling back to the segment's sand / hardpan
tables). Also new per segment: `terrain = { relief, dunes, outcrop, outcropH, hardpan, tint, road }`, `roadHalf`,
`canyons = { { z0, z1, wall, half } }`.

**The disc's animated water** (`plus/water/DiscWater.lua`, a SHARED helper - every + water). Read from the player's
cache (FROM DATA, not guessed): Phenac's pools / canal (M1_out material 3) and Agate's stream (M3_out material 12)
are each ONE material with TWO layers of the same 128 x 128 ripple texture - the base map and an extra TObj (the
.cmdl GXL2 trailer: MODULATE, its own UV set, offset -0.5 / +0.5) - translucent (alpha 128 / 178) with an ADDITIVE
PE blend; no environment map, no specular bit: the shine is the moving interference of the two layers added over
the bed below. The motion is the room's material animation (.cman): per layer a TRAU / TRAV track pair looping
over 299 frames (Phenac: base 0 -> +2 / +2, the layer -0.5 -> -2.5 / +0.5 -> +2.5; Agate's stream: 0 -> -3 / -4,
the layer the other way); floors 3 and 36 run their material layer at 0.35 frames a tick (models/RoomAnim): one
loop = 14.2 s. `DiscWater` builds + water with that material copied in memory (texture, colour, alpha, PE, the
extra layer and its ops: BY REFERENCE) and attaches the disc's own TObj targets to it (`MatAnim.attachDoc`; the
port's MatAnim / GfxLayers play them as they play the disc room) at the source floor's rate; `SPECS` pool
(Phenac), river (Agate), rapids (Agate's, x2.6 - RECONSTRUCTED: the disc has no rapids). hm/HmModels' SURF / DIVE
pools (the oasis) are wrapped from outside (`DiscWater.installHm`, no edit of HmModels): the oasis water now moves
as Phenac's does. API: `DiscWater.source(f, spec)`, `meshRecord(src, verts)`, `animate(cm, src, matIndex, rateMul)`,
`build(f, parts)`, `discVerts(r, y, tile)`.

**ORRE LOOK** (`road/RoadDecor.lua`, 15.13 follow-ups 3, 4, 6). Town impostors beyond each gate are now composed of
that town's own library pieces (Phenac wall blocks / houses / mart tower / palms, Pyrite's ore works / tank / sheds,
the Stand's locomotive / generator / drums, Agate's root houses and spire trees, Mt. Battle's peaks and hedges,
Realgam's columns / domes / tanks, the lab's truck / tanks, the hideout's engine block and wreck, the Under's girder
tower); the round-6 box impostors stay only as the fallback. Gates get the Stand's fence runs and a signpost; the
round-4 test rock gave way to a seeded roadside scatter of the Snagem desert's hoodoos / boulders / ledges (green
segments: Mt. Battle's bushes and ferns; salt pan: flat stones) kept out of water, pools, stops and the road, with
colliders; stops carry their own decor (tents, campfires, crates, palms, reeds, lily pads, lanterns). Pieces are lit
by the clock's light set (as in assembled rooms) and hidden beyond 5,200 u (LOW: 3,200). The terrain's detail maps
were already the disc's ground textures (TerrainTex.DISC, round 9).

**The road surface is a ribbon** (`road/RoadRibbon.lua`): rounds 5-6 drew the road as the grid's road triangles, so
its edge was a saw-tooth of 32 u road / sand triangles. The grid keeps its road cells for collision, grip and zones
but draws them with the land's own material underneath (`grid.under`); the visible road is a ribbon along the curve
at exactly +-roadHalf (left edge / crown / right edge), 1.1 u over the terrain's own height (it follows the grade
and dips into fords and washes), with the road's detail map and the segment's road colour; none over a bridge
deck. The vertex-colour centre dashes are gone with it. The flat band under the road reaches one grid step past
its edge (`Terrain.FLAT_PAD` 36 u) so no shoulder triangle covers the ribbon.

**Played** (real app, slot 3, cache 64 then 65 from the shared copies; FIXTURES: the world-map marker flags of the
places the slot's story has not shown yet; SPEED 4 for travel, 1 for judged shots / water / performance): every leg
DRIVEN end to end from a town's map edge (walked to by a BFS over the room's collision, no teleport) to the far
town's arrival - R9 Stand -> hideout -> Stand, R1 Stand -> Phenac (and back), R8 Phenac -> Realgam -> Phenac, R6
Phenac -> Lab (CIPHER CHECKPOINT #2 stopped the bike, the + battle won, cleared) -> Phenac, R2 Phenac -> Pyrite (the
round-6 roadblock fought again) and back, R4 Pyrite -> Agate, R5 Agate -> Mt. Battle (over the bridge, through the
ford at x0.5). CONTINUE resumed on R2 at the saved spot and on foot by the Tobin River; the spot record was written on
every segment; FLY-style entry 3 landed Wes on foot at Riverbend Camp, the ferryman rested + saved, walking into the
river asked SURF (fixture: badge 4, HM04, a SURF user), Wes surfed the Tobin and a river battle started. The FAST
TRAVEL map from Mt. Battle then listed every place. Frame times (this PC, MEDIUM classic, other agents' LÖVE runs
alongside): riding at SPEED 1 16.8 ms mean (60 fps), 2 of 1,748 frames over 33 ms, 177 draw calls mean / 230 max;
LOW + JIT off: 30 fps cap held (33.6 ms mean), 51 / 67 draw calls. The road enter frame stays 0.3-2 s behind the
held fade (decor pieces cut on first use of a theme + the room's disc people; JIT off: 2.3 s). Tests:
`tests/colosseum_road1_test.lua` (198 checks).

**Left for the next road rounds** (user requests of 2026-12-16 received during this round): a SEA route of islands
crossed by SURF to an island town (ASSETS builds the town; Saltwind Cove's shore is the start), roadside POIs on every
road (enterable caves - dark ones for FLASH -, huts / ruins / outposts from the building kit, visible and hidden
items, trainers), and per-road wild tables from the DEX agent (`plus/data/encounters/<segment>.lua`; every road
already has its own table ids: `road_r1.*`, `road_r2.*`, `roads.r4_*`, `roads.r5_*`, `roads.r6_*`, `roads.r8_*`,
`roads.r9_*`).

### 15.15 WEATHER round 1: blowing sand, dust bunnies, area sandstorms, battle weather (2026-12-16)

User (2026-12-16): "SAND BLOWING effects over the road and in the deserts, DUST BUNNIES rolling over the road and
in the deserts; beyond that SANDSTORMS in some areas which also carry over to the WILD BATTLES in the area,
intermittent, lasting around 10 MINUTES, in different areas." Code: `src/colosseum/plus/weather/` (WeatherSchedule,
Weather, Ambience) and `src/colosseum/battle/Weather1.lua`; test `tests/colosseum_weather1_test.lua`; kit
`scratch_claude/colosseum/weather1`.

**Areas** (`WeatherSchedule.AREAS`, by road segment id; a + room joins one with `weather = { area = "R2" }`, the
R2 oasis room already does):

| Area | Sand (streak density) | Prevailing wind (road units) | Dust bunnies | SANDSTORMS |
|---|---|---|---|---|
| R1 The Long Road | 1.0 | 70 | up to 3 | yes: 60 % of 45-min slots (P2's sandstorm road) |
| R2 The Wash Road | 0.85 | 105 | up to 3 | yes: 50 % of 50-min slots |
| R4 The Mine Road | 0.55 | 80 | up to 2 | no (canyon dust) |
| R5 The Valley Road | 0.12 | 60 | none | no (green foothills) |
| R6 The Lab Track | 0.8 | 120 | up to 2 | yes: 45 % of 55-min slots (the salt pan) |
| R8 The Tower Road | 0.6 | 95 | up to 2 | no (the paved highway near the tower) |
| R9 The Canyon Road | 0.7 | 10 | up to 2 | yes: 35 % of 60-min slots |

**Schedule rules** (pure, `WeatherSchedule.at / list / window`): the clock is the + save's PLAY TIME (`doc.time`,
saved, runs only while the + game runs); the seed is the + var `weather.seed` (made once per save). Time is cut in
per-area slots; slot k holds at most one storm (hash of seed, area, k): 540-660 s long (~10 min), at a random offset,
the slot's last 900 s kept clear (storms are never closer than 15 min, gaps vary); a storm fades in over 40-45 s and
out over 50-60 s; a battle starts in the storm from strength 0.5. Same save, same storms (fair, reproducible); a new
save, other storms. Areas storm independently.

**Field ambience** (`Ambience`, drawn in the road's 3D pass from one `-- weather` line in `road/RoadPatch.draw3d`):
sand STREAKS (camera-facing ribbons stretched along the wind) and SHEETS (wide faint quads sliding on the ground) in
the disc's own dust sprite (world_map's `bike_effect` bank = the journey bike's dust, by reference; an original soft
dot if absent), centred ahead of the camera, faded near the eye; DUST BUNNIES = an ORIGINAL twig-ball sprite made at
run time, rolling (turning by distance / radius), bouncing, puffing dust where they land, with a soft shadow, spawned
upwind and gone past the view. Wind direction / strength per area and play clock (swing + gusts). Density by graphics
quality: LOW / phones about a third and one bunny. One draw call per texture, depth-tested, no depth write.

**A sandstorm**: three times the streaks, longer and higher, faster bunnies; the road's clock light set turns dusty
(sky, horizon, ambient, a dimmed sun, fog pulled to 220-2,600 u: `RoadPatch.lightAt` wrapped); a screen haze (dust
gradient heavier at the horizon + two wind-scrolled ORIGINAL noise layers); the disc's wind ambience (sound-table song
row 0x22 `wind_atmos_loop_song`, the loop Outskirt Stand plays) replaces the road's song while it blows, plus the
battle sandstorm's gust (sound 1136) now and then (NOT LISTENED); a toast at the start / end; the road HUD shows
"SANDSTORM m:ss left, wind from X n" (calm: the wind). `Weather.journalText()` is the forecast for every storm area -
not a journal tab yet: the journal's tab bar is full (7 tabs end at ~632 of 640 px; an 8th ran to 692).

**Battles**: a battle started while the area's storm blows (wild, + trainer, road event - anything through
`BattleApp.new` in that field) starts in a PERMANENT sandstorm ("A sandstorm is raging.", the disc's battle-start line
for a field weather) with the battle weather rules (battle/Weather1, FROM CODE: see its header -
5-turn moves, the end-of-turn 1/16 with ROCK / STEEL / GROUND / SAND VEIL / DIG-DIVE immunity, rain / sun damage,
Solar Beam, Weather Ball, Thunder, Swift Swim / Chlorophyll, Morning Sun & co., Drizzle / Sand Stream / Drought,
Rain Dish, Cloud Nine / Air Lock). Vanilla battles get the same rules for the four weather moves (they failed before).

**DEX hook**: during a storm an encounter table with `weather = "sand"` replaces its base table: name it `<id>_sand`
or give it `base = "<id>"` (after DexRoute's routing); a road biome entry may also name one as `sand = "<table id>"`.


### 15.16 ROAD round 2: the sea route, roadside content, outposts, the real destination ahead (2026-12-16)

User (2026-12-16): a SEA ROUTE of islands crossed by SURF to an island town reachable only by sea; roadside CAVES,
BUILDINGS, ITEMS and TRAINERS on every segment; distinct wild POKeMON per road; CITY-LIKE OUTPOSTS (some of them
ENEMY OUTPOSTS with Shadow POKeMON); FORCED road battles; the ACTUAL destination seen beyond each road end; three
bugs. Played in the real app (launcher -> COLOSSEUM+ -> slot 3 CONTINUE; kit `scratch_claude/colosseum/road2`,
FIXTURES: the world-map marker flags as round 1, badges 1-8 + the HMs + a Lv70 Feraligatr / Ampharos for the field
moves - test slot restored after the round).

**The real destination beyond each road end** (`road/RoadVista.lua`). At both ends of every segment the place's OWN
room (the disc room the hand-off loads, `segment.a/b.place`) is loaded from the player's cache BY REFERENCE
(`CmdlMesh.load` of its .cmdl with the road's TexCache) and drawn inside the road's scene, turned and placed so its
ARRIVAL ENTRY (`segment.a/b.entry` of that room's own entry table) stands just inside the gate facing the riding
direction: world = gate point + Ry(heading - entry facing) (q - entry). What is seen ahead is the town Wes arrives
in, from the spot and heading he arrives at (the hand-off frame and the town match: Phenac's wall and fountain gate
ahead on R1 -> Phenac's arrival). Render only (no NPCs / scripts / props / collision of that room), the clock's light
set, drawn while the camera is within 7,000 u. The round-1 box / piece impostor of that end is skipped when the room
loaded; LOW / phone (GfxSettings low or draw distance <= 0.6) or a failed load keep the impostor. Cost (this PC,
cache 65): 3-10 ms and 0-1.5 MiB texture memory per end (Realgam D4_out the largest: 3.2 s on its first load, cached
after), +25-35 draw calls near an end, frame time unchanged at 60 fps (16.7 ms mean at SPEED 1 approaching each gate).
Shots: `rd2_v_<road>_<end>_before/after.png` (all 14 ends), `rd2_v_road_r1_b_arrive_*.png` (the hand-off).

**The sea route** (`road/RoadSea.lua`, `rooms/sea_s1.lua`). A segment with `sea = { level, bed, shelf, wade,
islands = { { id, x, z, r, h } }, wild, rate, marks }` is open water with islands instead of a road (Terrain /
RoadRiver hooks: heights = island domes with ragged coasts + a shelf down to the bed; classes deep / shallow (wading
edge) / land; no road, no gates, no ends, `bike = false`; RoadNet keeps it out of DRIVE). Deep water blocks on foot
(pushed in toward the nearest island) and is SURFed: hm/HmSurf / HmObstacles are wrapped from OUTSIDE (no edit of the
hm files, like DiscWater): "in the water" = deep sea, walking into deep water or A facing it asks SURF, SURF starts
on the water ahead; the sea's `water` obstacles (one per `mark`) are where doors / light shafts bring Wes in surfing.
The open water wears the disc's animated pool water (DiscWater "pool", one quad grid at the level). SALTWIND SEA:
Saltwind Cove's sea door (ASSETS r2b's `to_sea`, now -> `plus:sea_s1` entry 3, surfing) -> GULL ROCK (islet, beach
trainers, a crate, a SEA CAVE: ROCK SMASH + items), the CORAL BAR (a sandbar with a wreck, a hidden item, two DIVE
spots -> `plus:sea_reef_deep`, an underwater reef with light shafts back up), LOOKOUT ISLET (a fisher, a crate),
the TWINS (a fisher, a hidden item) -> DRIFTWOOD ISLE (a 1,250 u island; quay flat, palms, pier) -> its town
`plus:driftwood_town` (a new assembled layout like the Cove: rest house heal + save, island store (mart), the elder's
house (side quest: the captain's treasure on the Coral Bar), lighthouse, net loft, cottage, boat shed, a sailor
trainer; its own sea door back out surfing, its quay gate back to the island on foot). Wild: the sea = DEX
`dex_roads.sea1_surf`, the reef = `sea1_dive`, Driftwood's land = `dex_areas.isle1_land/night`, the islets
`roads2.sea_gull` / `roads2.sea_lookout`, the sea cave `roads2.sea_cave`.

**Outposts** (city-like waystations: kit buildings of ASSETS' BuildKit through the Buildings assembler on a FLAT -
`segment.flats = { { x, z, r, ramp, y, road = false } }` levels the land at a known height so data can place
buildings; each a stop with `fly` (FLY destination), its own wild zone (DEX area id = the outpost id), signage, lamps,
props, 2-3 disc-character townsfolk with lines, a trainer, item boxes + a hidden item, and south-open interiors:
| Road | Outpost | Style | Buildings (enterable) | Notes |
|---|---|---|---|---|
| R1 | SABLE RANCH (replaces the ranch signpost) | outskirt | 7 (rest house, supply store, rancher's house) | side quest: the lucky spur (hidden by the relay hut) |
| R4 | RUSTGATE | pyrite | 7 (miners' rest, stores, foreman's house) | side quest: the mining lamp (by the Old Well) |
| R5 | RIVERBEND | agate | 7 (inn, river trader, ferry family house) | side quest: the river charm (by the spring) |
| R6 | RESEARCH OUTPOST | realgam | 7 (field station, supply, quarters) | side quest: the data disk (by the checkpoint) |
| R8 | TOWER ROAD STOP | phenac | 7 (lodge, mart, stationmaster's house) | side quest: the gold ticket (by the culvert) |
| R2 | CIPHER WASH DEPOT (ENEMY) | under | 6 (barracks, office, store) | fenced compound, 2 gate guards + a yard peon + a bunk peon, ADMIN SKARN in the office; cleared -> guards gone, freed workers, a ranger (rest + save), the store opens |
| R9 | SNAGEM SCRAPYARD (ENEMY) | snagem | 6 (bunkhouse, boss's shack, store) | as above, BOSS GRIT; the canyon now starts at z 2,900 |
Rest houses: heal + SAVE; marts: the disc's mart lists by reference (`p.mart(n)`); interiors generated (16.4a).

**Roadside content on every segment**: an enterable CAVE (new HmGround layouts from three plans, the disc's sand / rock
textures by reference, each with its own wild area): R1 SABLE HOLLOW (items), R2 WASH GROTTO (ROCK SMASH), R4 OLD WELL
CAVE (pitch dark: FLASH; DEX oldwell_cave), R5 TOBIN BANK CAVE (STRENGTH: boulder -> switch -> gate), R6 SALT MINE
SHAFT (pitch dark), R8 HIGHWAY CULVERT (a punk trainer), R9 CANYON SLOT CAVE (ROCK SMASH; DEX slot_cave); two
ROADSIDE TRAINERS per segment (sight lines; `PlusField.updateSight` now skips while Wes RIDES - a road trainer spots him
on foot, never the moving bike - one "-- road2" line); item FINDS (`road/RoadFinds.lua`: `finds = { { id, x, z, item,
n, hidden?, piece? } }` - a visible box is a library crate piece placed on the terrain, A in front opens it once; a
hidden item is found by A on its spot; taken = + flag `roads2._find_<id>`; PlusField.pressA asks it after the field
obstacles, one "-- road2" line); FORCED ROAD EVENTS (RoadEvents roadblocks, data only: R1 SNAGEM BIKER PATROL, R4
CANYON AMBUSH, R5 CIPHER RIVER PATROL, R8 CIPHER CONVOY, R9 SNAGEM CHASE; each stops the bike, a + battle, the flag
on a win, never again after).

**Wild POKeMON per road**: DEX's router (`dex/DexRoute`) gives every segment its own tables; the round-2 places with
no DEX table have their own (`encounters/roads2.lua`, area ids in the report). R1's relay-spring walk zone rolled
the spring's SURF table - it now rolls `roads2.r1_spring_shore`.

**Bugs fixed**: (1) the raw key "plus_wild" (every + wild battle, not only SURF): runmodes/ColoRun wraps
`BattleApp:line` and returned ANY string id as literal text (its Nuzlocke notices) - PlusBattle's text keys
("plus_wild", "plus_fled", "plus_norun", lines put in ctx.fight) were shown raw; a string id that is a key of the
battle's text is now formatted (one "road2" line). (2) leaving a road through a stop door saved the next room's
coordinates: `R.exit` runs after the next room's load put Wes at its entry; the spot now keeps the last position seen
ON the road (outside a warp fade, inside the road rectangle), and the periodic spot save skips warp fades. (3) the
round-1 pcall-wrapped road draw error: a load of the SAME road room (FLY to a camp on the road Wes is on, a door back
into it) keeps `f.rec` but releases the room's TexCache - the road state was kept and drew its meshes with released
images; a new TexCache now leaves and re-enters the road (`RoadPatch.stats.sameRoomReloads`).

**Found, not fixed (not this round's code)**: a battle drawn after a room change crashed once in the stage draw
(`StageAnim.draw -> Gfx -> GfxSurface:571 Cannot use object after it has been released`, then "present cannot be
called while a Canvas is active" - FieldBattle18.fail leaves the battle canvas bound). Seen twice on road rooms after
interior visits. Owner: models / gfx.

**Played** (real app, slot 3, cache 65 from shared_cache65, SPEED 4 travel / SPEED 1 for judged shots): the vista at
all 14 ends (before / after on R1 + R4, after on the others; R1 -> Phenac hand-off frames); the sea route end to end
(Saltwind Cove's shore -> SURF -> the cove's sea door -> arrival surfing -> past Gull Rock, the Coral Bar, mid-sea ->
landing on Driftwood's coast -> the quay -> the island town; wild sea battles fled); outposts RUSTGATE, RIVERBEND and
the RESEARCH OUTPOST entered on foot through their rest house and mart doors and back out (south-open interiors);
road events firing (R8's convoy stopped the bike); the three bug fixes (the first battle line, the spot after the R2
oasis door, a same-room reload: re-entered, no draw error). NOT completed in the harness this round: SABLE RANCH's
doors (the harness walk was boxed in at the FLY spot - unexplained), the depot's gate fights / boss (zone battles kept
interrupting the walk), the DIVE at the reef (the walk stopped short of the patch), cave puzzles (the R4 door walk did
not enter; the R5 cave loaded but the STRENGTH push was not seen), finds / roadside trainer checks (part F not reached).
Tests: `tests/colosseum_road2_test.lua` (132 checks); all 124 colosseum tests pass.

**Not built / open**: + trainers' `shadow` roster ids are DATA only - PlusBattle does not yet make a + trainer mon a
Shadow (snag / heart gauge need a + Shadow row path in PlusBattle / Battle19 - the battle owners); DEX tables for the
round-2 areas listed in the report.

### 15.17 ROAD round 3: ONE seabed map, world-map biomes, the volcano, desert / underwater detail (2026-12-16)

User (2026-12-16): (A) "The SEA should have MANY different DIVE locations, with UNDERWATER sea areas all on the SAME MAP
for the sea, with some areas only accessible from other dive locations, similar to how Hoenn does it." (B) "More DETAIL
and DECORATIONS for the DESERT and UNDERWATER." (C) round 2's leftovers proven in play. (D, coordinator) "roads between
some towns must have NON-DESERT BIOMES that REFLECT THE WORLD MAP ... FORESTS ... RIVERS ... mountain / foothill biomes
toward Mt. Battle ... an actual VOLCANO ... LAVA flows / pools (animated, glowing, blocking walking, heat shimmer) ...
transitions should blend over distance." Kit `scratch_claude/colosseum/road3`; CAMERA RULE (the field camera barely
turns): every new piece is oriented for the camera it is seen from (below).

**The SALTWIND SEABED** (`rooms/sea_s1_deep.lua`, `road/RoadSeabed.lua`). ONE underwater road room under the whole
sea: the same segment frame, chunks, curve and seed as `plus:sea_s1`, so a sea point (x, z) is the same (x, z) on the
seabed. `segment.seabed = { level, floor, regions, shapes, tunnels, islands, rings }`: open water is a union of
capsules (`shapes`, each naming a region); everything else is rock climbing to 14 u under the surface (the walls
between regions, `WALL_RISE` 170 u); the sea's islands stand as rock pillars (their roots) and a cliff ring's root is a
wall too, unless a `tunnel` capsule cuts through. Rock BLOCKS (the segment's `biomePush`, called from
TerrainCollision.pushWalls: the nearest open point); swimming is walking on the floor (hm/HmUnderwater's swim pose,
which already keys on `underwater = true`). Regions (each its own wild table, `region.biomes.all`, rolled by
road/RoadZones through `seg.regionAt`):

| Region | Shapes | Reached by | Notes |
|---|---|---|---|
| COVE SHELF | cove_shelf + cove_pass | DIVE 1 Cove Shallows (500, 1500) | joins the coral gardens by a channel; a sunk rowboat, a box |
| CORAL GARDENS | coral_gardens | DIVE 2 / 3 at the Coral Bar (round 2's reef: merged) | coral field, the bar's root pillar, box + hidden |
| GULL TRENCH | gull_trench (90 u deeper) | DIVE 4 Gull Deep only (walled off) | hidden item |
| KELP FOREST | kelp_forest + kelp_pass | DIVE 5 Lookout Kelp | kelp stands, the Lookout's root pillar, a diver; runs north into the shelf |
| DRIFTWOOD SHELF | drift_shelf | DIVE 7 Driftwood Shelf (or from the kelp forest) | box |
| WRECK FIELD | wreck_field | DIVE 6 Twins Wreck | a ship's bow + hull + anchor, the hold's box, a diver |
| SUNKEN RUINS | ruins_pass, sunken_ruins, lagoon_under | NO dive of its own: through the wreck field | colonnade, tablet, a diver, box + hidden; the TUNNEL under the cliff ring |

Every DIVE spot (`sea_s1` obstacles kind `deep`, a buoy above each) lands at the seabed entry with its own x / z; every
LIGHT SHAFT (`shaft`, one under every dive spot) surfaces at the `sea_s1` entry with its own x / z, surfacing (hm/HmSurf),
with a brighter ray column drawn over it. THE HIDDEN LAGOON (`sea.rings`, road/RoadSea): a ring of sheer cliffs
(inner 300, outer 470, 150 u high) around a lagoon and an islet (a shrine stone, a box, a hidden item, its own walk table)
- the cliffs block walking and surfing (`RoadSea.ringPush`), no door or FLY leads in: the only way is the tunnel under the
ring from the SUNKEN RUINS and the lagoon's shaft; its own dark water dives back down. Round 2's `sea_reef_deep` room is
retired (its finds moved to the coral gardens). The seabed draws: the disc's pool water as the surface seen from below
(plus/water/DiscWater, animated), slanting sun RAYS around the camera, SCHOOLS of fish circling each region (an original
sprite), hm/HmUnderwater's screen pass (blue hue, caustics, bubbles) and an underwater light set (`RoadPatch.lightAt`
wrapped while a seabed road is up: blue, fog 180-1,500 u, darker at night). Decor (road/RoadBiomeDecor.seabedSpots):
kelp stands, seaweed, coral rocks, barnacle rocks, ruins blocks by each shape's flags, kept off entries / shafts / finds /
divers and out of the rock, facing the region's way in (its dive landing); sand ripples and shell decals.

**World-map BIOMES** (`road/RoadBiome.lua`, pure - the terrain worker runs it). Read from the disc's own world map screen
(the DRIVE map): Agate sits in green forest (A1-A2), the middle of the island is brown foothills cut by blue streams with a
small lake, Mt. Battle sits on the map's dark, highest peak (C1), Outskirt Stand has a green patch, the south is yellow
plain. A segment's `regions = { { id, kind, z0, z1, blend, biomes } }` (kinds forest, grass, foothill, volcanic + the
desert flavours dunes / mesa / salt / desert): each region's weight eases in and out over `blend` u along the road, its
edge bent by a slow world noise - no straight seam; weights change the land's relief (extra hills / ridges, never on the
road, rivers, pools, flats, plazas or stops), its kind (forest floor 9 / grass 8 / volcanic ash 10 where it was sand,
hardpan - the forest also covers outcrops - dithered over the blend) and its palette (Terrain.mesh blends each vertex's
colour toward the biome palette by weight: `seg.biomeTint`). New Terrain kinds 9 forest, 10 ash, 11 lava (RoadZones
names them; a region's own tables win, else the segment's). Applied:

| Road | Regions (road z) | Extra |
|---|---|---|
| R4 Pyrite -> Agate | foothills 10,200-14,200, meadow (grass) 14,800-16,600, FOREST 17,400-end | AGATE BROOK (a real river, bridge at z ~19,200, SURF reach) out of MIRROR MERE (a lake pool, SURF); flavour mesa |
| R5 Agate -> Mt. Battle | FOREST start-7,200, foothills 9,000-19,800, VOLCANIC 22,600-end | THE VOLCANO behind Mt. Battle; 2 lava pools + 2 lava flows; flavour desert |
| R1 | grass by the Stand (start-1,600) | flavour dunes |
| R9 | foothills 10,400-end (by the hideout) | flavour mesa |
| R2 / R6 / R8 | - | flavours desert / salt / desert |

The map shows no coast by R4 / R5 (its edges are brown ranges), so no shore was added there.

**THE VOLCANO and LAVA** (`road/RoadBiomeFx.lua`). `segment.volcano = { x, z, r, h, crater }` (R5: 5,200 / 4,300 u at road
z 35,400, beyond Mt. Battle, 2,600 u to the left): an original cone mesh (56 x 19 rings, ash-streaked flanks, glowing lava
rivulets in its vertex alpha, a crater going down) drawn BEHIND the land with its own far projection (220,000 u - seen ahead
for the whole drive) and an aerial haze toward the clock's horizon colour; a crater glow billboard and a SMOKE PLUME
(puffs rising, drifting, growing, lit orange at the base at night). `segment.lava = { pools, flows }`: pools sit in a
basin with an ash rim, flows run in a shallow channel; kind 11 (rock-dark crust under the glow), BLOCKING (walking and the
bike: `seg.biomePush`), drawn as an unlit animated surface (three scrolling layers of an original noise: hot core, dark
crust plates, a pulse) with HEAT SHIMMER bands over it (not on LOW) and steam from cinder vents (`original3.lava_vent`).
All RECONSTRUCTED (the disc has no lava or volcano surface).

**Decor and detail** (`road/RoadBiomeDecor.lua`): CLUSTERS of library pieces along every road by the biome / desert flavour
at that point (forest: the round-3 conifers and broadleaf trees, Agate's spire trees, Relic Forest plants, ferns, logs,
stumps; grass: Mt. Battle's flowers and bushes; foothill: boulders, ledges, conifers, crags; volcanic: basalt, darkened
desert rocks, cinder vents; desert / dunes / mesa / salt: cacti, dry grass, shrubs, hoodoos, mushroom rocks, stones, bones,
ruins) + rare desert LANDMARKS (a wreck with a wheel and crates, a ruined colonnade, a weathered signpost, bones by a
cactus, rusted drums) and ground DECALS (cracks, tyre tracks along the shoulder, scattered stones, ripples, leaf litter,
ash; one batch). CAMERA RULE: the road's camera rides behind the bike looking along the road, so every piece faces the
road and the oncoming rider (+-20 deg; no back or edge shown to it); seabed pieces face their region's dive landing.
LOW / phones: half the clusters, fewer pieces each, 60 % of the draw reach (biome decor 2,600-3,600 u, LOW 1,560-2,160),
fewer decals, fish and rays, no shimmer. 15 new ORIGINAL models (`tools/colosseum_plus/assets/make_library_models3.py`,
headless Blender 4.2.1, 64-524 tris, 4-37 KB each, `data/models/library3.lua`, `assets/catalog/original3.lua`): column
cactus, barrel cactus, paddle cactus, dry grass, bones, ruin column, old signpost, conifer, broadleaf tree, fallen log,
basalt rock, cinder vent, tall kelp, barnacle rock, a ship's bow. Originals keep their own size in the library; the decor
scales their actor.

Hooks (all one line, "road3"): Terrain.segment -> RoadBiome.apply, Terrain.mesh -> seg.biomeTint, TerrainCollision ->
seg.biomePush, RoadZones (region tables, kind names), RoadPatch (build / release / draw behind / draw / screen pass /
update; no ribbon / gates / ends on the seabed), RoadDecor (biome decor, per-actor reach), RoadNet / RoadVista (the seabed
is no DRIVE road), assets/Catalog (the original3 theme).

**Fixes found on the way** (all road code): (1) the gfx CHARACTER DISTANCE (`GfxSettings.lod`, 600 u MEDIUM / 300 u LOW)
skipped EVERY field actor past it - the roadside decor of rounds 1-3 (marked `lodKeep`, with its own reach) was never drawn
past 600 u; `Gfx.lodSkip` is wrapped from outside (RoadBiomeFx.install): a `lodKeep` actor on a road keeps drawing (its
reach is RoadDecor's DRAW_FAR / per-piece `drawFar`). (2) A disc piece is cut per distinct scale (Pieces' cache key): the
first biome build gave every piece its own scale and spent ~95 s cutting (the "R4 warp HUNG" INTERIORS saw) and memory; every
biome piece is now cut once at scale 1 and the ACTOR is scaled; decor reads the pure height function (no chunk grid on the
main thread). (3) OUTPOST door rows (INTERIORS 17.14): every outpost's three door buildings now stand along the outpost's north
edge at x = cx - 150 / cx / cx + 150, z = cz - 170, f 1 (doors facing the camera), the north side buildings moved to the
west / east edges (cx -+ 300, cz - 20, f 1) - R1 Sable Ranch, R2 Wash Depot, R4 Rustgate, R5 Riverbend, R6 Research Outpost,
R8 Tower Road Stop, R9 Scrapyard; the door `back` spots follow (Buildings). (4) The sea / seabed HUD: the region, the way up
or down (no road ends / bike lines).

**User bugs (2026-12-16), fixed**: (1) WILD POKeMON TOO OFTEN: every road biome / region rate is scaled x0.15
(`RoadZones.RATE_SCALE`: 0.05-0.08 per 8 u was a battle every ~3 s of walking, now ~15-25 s), the grace after getting off is
40 steps (~280 u, was 8), the road rooms' own zone boxes (outposts, islets) and SURF reaches x0.3 in their data. And NEVER ON
THE BIKE: PlusField's zone boxes rolled per distance while Wes rode (the field moves him with the bike) - `PlusField:startWild`
refuses while a road's bike is ridden or moving (one "-- road3" line; covers zones, water, biomes alike). (2) YELLOW PLANES over
the road by Sable Ranch: round 3's first ground decals were 50-220 u squares (R1 = "dunes": bright ripple bands) centred 76 u
from the road - they lay across it; decals are now 36-114 u and wholly off the road (near edge 14 u past it), the ripple cell
toned down to the sand's value. (3) FLOATING planes / people: a decal whose corners differ > 4 u from its centre (a slope, a
ridge) is not drawn; + people on a road are snapped to the terrain twice a second (`npcSnaps`: a person re-added at the data's y
after a battle / condition stood above the new relief). (4) The road HUD lines are DEBUG: drawn only with the field's dev HUD
(H, `Field.showHud`); players get a 3.5 s title toast on entering a road and the stop banners.

**Played** (real app, launcher -> COLOSSEUM+ -> slot 3 CONTINUE; caches 67 / 68 (imported by this round under the lock,
published as shared_cache68) / 69 from the shared copies; FIXTURES as round 2; travel at SPEED 4-8, judged shots and frame
times at SPEED 1; kit `scratch_claude/colosseum/road3`): the SEA's dark water -> A -> "Use DIVE?" -> FERALIGATR dived -> the
seabed map at the matching point (Cove Shallows, the Coral Bar, the Twins wreck), regions named in the HUD, wild battles of
the region's table (`roads3.seabed_cove`), the walls pushing back (95 / 1,202 pushes in two runs); from the wreck field
through the ruins pass, the sunken ruins and the TUNNEL under the cliff ring to the lagoon's shaft -> surfaced IN THE HIDDEN
LAGOON surfing (no other way in), landed on its islet, the cliffs held (Wes stopped at the ring, 296 u from its centre);
a shaft back up from the cove (surfing again). R4 / R5 ridden end to end at SPEED 8 with before / after shots (forest with
pines, oaks and Agate's spire trees, the Agate Brook bridge, foothills, the VOLCANO ahead with its glowing rivulet and plume,
lava flows glowing beside the road, black ash ground), the lava up close (a 3-frame sequence, the bike pushed back at its
edge), the desert flavours on R1 / R2 / R6 / R8 / R9. Round-2 leftovers: Wash Depot / Scrapyard gate guards and yard peons
beaten (6 battles), the depot HQ entered and ADMIN SKARN beaten -> `roads2.wash_depot_cleared` set (the Scrapyard's HQ door
walk did not enter: not cleared in play); ROCK SMASH puzzles (R2 grotto 2 cracks, R9 slot 2 cracks smashed); STRENGTH (R5
bank cave boulder moved 24 u, `pushes` 1); SABLE RANCH's three doors in and out (rest house / supply / rancher's house). The
world map vs road comparison sheet: `shots/rd3_worldmap_vs_road_sheet.png`. Frame times (MEDIUM, JIT on, SPEED 1, this PC):
R5 forest 17.1 ms mean (8 of 949 frames > 33 ms), R5 volcanic 17.3 ms, R4 forest 17.3 ms (444-503 draw calls - the roadside
decor is drawn past 600 u now); LOW + JIT off: the 30 fps cap held on all three (33.3 ms mean). The SEABED swim: 95 % of
frames under 33 ms but update spikes up to 4 s (unexplained; mean 76 ms) - open. Item BOXES: the crate's cut collider (r 27)
kept Wes outside the 16 u reach (round 2's boxes could never be opened): boxes now carry a 7 u collider (RoadFinds.BOX_R) -
not re-proven in play (the last harness walk did not reach the R1 box in a sandstorm). Not proven: the R4 Old Well cave door
(FLASH) walk, the roadside hiker's sight (a wild battle came first). Tests:
`tests/colosseum_road3_test.lua`.

### 15.18 ROAD round 4: the seabed's spikes, draw calls, R3 The Dust Road, item boxes that open (2026-12-16)

Kit `scratch_claude/colosseum/road4` (caches 69, then 70 from the shared copies; no import). Judged numbers and shots at
SPEED 1; travel / tours at SPEED 4-8.

**The seabed's 0.3-4 s update spikes - the cause.** Per-system timers on every road / hm / + module found nothing (every
wrapped system ~0 ms in a 1.4 s frame); a sampling hook on the MAIN thread (round 3's profiler hooked only the harness's
coroutine) showed spike frames running almost no Lua: the time was in C. The + state was being WRITTEN TO DISK about once a
second: `RoadPatch.saveSpot` (the road's spot record, once a second whenever Wes stands or walks / swims on a road) set
`store.dirty`, and `PlusSaveRules` writes a dirty + state at rest every `PLUS_EVERY` (1 s) through a synced
`love.filesystem.write` - a 2 KB file that took 0.3-16 s on this (heavily shared) disk. Swimming on the seabed is walking, so
it wrote every second (148 writes in a 48 s swim). A second writer: the Day-Care's per-step counter (`DayCarePlus.step`,
dirty every step while POKeMON are in the Day-Care: 75 writes in the same swim). Fix: SOFT changes - the spot record and the
Day-Care's step counters set `store.softDirty` instead (kept in memory, read there by RoadNet / the Day-Care; written with
the next real + write - a save, a flag, leaving or clearing the road, a new egg, the 255 counter - or at quit:
`PlusSaveRules:quit` writes on softDirty). And the at-rest write itself left the main thread: `plus/PlusSaveAsync.lua` (new)
serialises the doc and hands { path, data } to one writer love.thread (in order); every synchronous Store:save (explicit
SAVE, quit, the held save, PlusField / PlusScript) first waits for that queue to drain, so an older background write never
lands after a newer one; tests / platforms without threads write synchronously as before. Seabed swim, MEDIUM, SPEED 1, same path: BEFORE 97.8 ms mean, worst 16.0 s,
194 / 2,891 frames over 33 ms, 148 + writes -> spot fix only 41.4 ms / 3.7 s / 142, 98 writes -> both soft fixes + the writer thread 24.9 ms mean, 26 frames over
33 ms, 5 + writes (all on the thread), mean update 7.3 ms (was 82.8). The worst frame left (14-19 s, twice a swim) is the
PORT's own field autosave (SaveRules43 -> FieldShop.save: the vanilla field state written synchronously, then the + state):
its + half now goes to the writer thread too; the field half is the port's (noted for STORY / core). Draw calls on the
seabed 189 -> 55. LOW + JIT off: 43 draws, 64 ms mean (update 32 ms with the JIT off: the seabed's rock / capsule tests per
move step - a candidate for a grid lookup next round).
(Repel steps - `PlusItems.onStep` - still dirty every step while a repel lasts: noted for ITEMS.)

**Draw calls.** Where they went (one frame's CmdlMesh draws by owner, `PART=K`): terrain chunks (up to 11 kind parts each),
one draw per roadside piece, the outposts' + props and kit buildings (exempt from the CHARACTER DISTANCE, so every outpost drew
from anywhere on its road; a kit building is 20-48 parts), the destination room behind the rider. Changes:
* `road/RoadMerge.lua` (new): static decor BAKED at the road's enter into one mesh per (cell, model, reach) - the static
  path of models' Instance12 (JOBJ_INSTANCE copies baked into the material's mesh): each copy's vertices moved by its
  actor's world matrix (facing, actor scale), normals by its 3 x 3; one draw per material part per group, through
  CmdlMesh:draw and all its wrappers. Cells = terrain chunks (2,048 u); a model alone in its cell is grouped again over
  8,192 u cells. Not baked: item boxes, skinned / billboard / material-animated / layered meshes. The outposts' static +
  props / kit buildings (f.npcs) are baked the same way and re-baked when PlusField re-places them (a signature of models +
  spots). Bake 7-15 ms at the enter, behind the held fade.
* terrain chunks: kinds wearing the same detail map share ONE part (`Terrain.mesh`: at most 4 a chunk, colours per vertex);
  chunks wholly behind or beside the camera are not drawn (`RoadStream.visible`, the scene pass only - never the shadow
  pass).
* the destination room (RoadVista) is not drawn while wholly behind the chase camera (riding away from it).
* + people / props / kit buildings on a road stop at 3,400 u (LOW 2,200) from the camera's target.
| Road (leg, SPEED 1, MEDIUM, JIT on) | calls BEFORE | calls AFTER | frame mean before / after | of which after: terrain, vista, + people |
|---|---|---|---|---|
| R1 z 6,000-8,500 | 383 | **168** | 21.1 / 17.2 ms | 46, 0, 36 |
| R2 z 8,000-10,500 | 488 | **172** | 17.5 / 17.2 ms | 55, 0, 84 |
| R3 z 6,000-8,500 (new) | 327 | **218** | 17.2 / 17.2 ms | 53, 0, 7 |
| R4 z 17,500-20,000 (forest) | 455 | **194** | 22.0 / 25.7 ms (battles on the leg) | 26, 29, 126 |
| R5 z 10,500-13,000 (Riverbend outpost) | 434 | 290 | 20.2 / 17.4 ms | 54, 0, 162 |
| R6 z 5,000-7,500 (research outpost) | 430 | 263 | 22.3 / 18.4 ms | 53, 9, 32 |
| R8 z 5,000-7,500 (Realgam ahead) | 500 | 334 | 22.1 / 21.3 ms | 52, 77, 33 |
| R9 z 2,000-4,500 (scrapyard) | 307 | 244 | 23.9 / 17.5 ms | 60, 16, 24 |
| the seabed (kelp swim) | 189 | **55** | 36.2 / 22.8 ms | - |

BEFORE = the same harness with RoadMerge, chunk culling, vista culling and the people reach switched off (the terrain's
shared parts are built by the worker and stay on). Open road is now 170-220 draws; at an outpost (kit buildings of distinct
models: 20-48 parts each, not mergeable across models yet) or with a whole destination town ahead it is 245-335. The bike
and its riders alone are 32 draws. Worst frames over 1 s in these legs are + state disk writes / road-event battles on a
disk shared with other runs (the R4 leg's 19 s frame followed a battle's result write) - the reason for PlusSaveAsync.
LOW + JIT off (the LOW preset, `jit.off()` - the phone path), SPEED 1: R1 116 draws / 33.3 ms (the 30 fps cap), R2 115 /
33.3, R3 141 / 34.0, R4 123 / 35.4, R5 171 / 33.3, R6 205 / 36.8, R8 215 / 33.3, R9 200 / 40.5 (worst frames there: writes).

**R3 THE DUST ROAD** (`rooms/road_r3.lua`, Outskirt Stand <-> Pyrite Town, 18,432 u, the one segment between two disc towns
rounds 1-3 left unbuilt; 15.3: canyon, mesa, the Train Wreck, Cipher checkpoint #1, the Watchtower Mesa turn-off). A canyon
out of the Stand, mesa country (region `mesa` 5,200-13,800), a dry wash the road dips through, a second canyon before
Pyrite; THE TRAIN WRECK camp (the Stand's locomotive / rust blocks / wheels cut from the disc; WRECK WATCHER: rest + save;
FLY entry 3); CIPHER CHECKPOINT #1 (a road event at z 4,900: the bike stops, a Cipher peon's battle, `roads4.r3_block_cleared`);
the WATCHTOWER MESA TURN-OFF (a signpost + a sign obstacle: the trail is washed out - a later chapter's place); the DUST
HOLLOW (`rooms/r3_hollow.lua`: a dog-leg cave, a ROCK SMASH choke into the back chamber, a box + a hidden find, south side
open, back to entry 4 in front of its mouth); two roadside trainers (spot Wes on foot); four finds. Wild POKeMON: DEX's own R3
tables (`dex_roads.r3_sand / hardpan / rock / night`: Spinda, Ekans, Spearow, Sentret, Spoink, Baltoy, Gastly, Hoothoot ...).
Scripts / lines / trainers: `quests/roads4.lua`, `text/en/roads4.lua`, `trainers/roads4.lua` (manifest "-- road4").

**Network status.** DRIVE now joins S1_out-M1_out (R1), M1_out-M2_out (R2), S1_out-M2_out (R3), M2_out-M3_out (R4),
M3_out-Mt. Battle (R5), M1_out-the Lab (R6), M1_out-Realgam (R8), S1_out-the hideout (R9). Still missing, each waiting for
its destination: R7 The Rail Line (Ironhollow Rail Depot, I7), R10 (Sunscar Caldera, E4), R11 The Coast Road (Saltwind Cove
exists - it is reached by R2's track door; a DRIVE segment needs a world-map place), R12 (Highmesa, E6), R13 (Watchtower Mesa
/ Starfall, E8), R14 (Glass Labyrinth, E14). Wild tables after DexRoute: no table is shared by two roads.

**Item boxes open.** Road boxes are now the disc's own item box (Box25 kind 1, `t_box_00`, character file 0x377 by
reference) with its clips: shut (clip 0) / taken = held open (clip 2); A plays models/BoxOpen11's open sequence (clip 1 at
0.5 a tick, sound 0x3C2, Wes facing it and held still until the clip ends), then the find's lines and item. Their clips step
on `RoadFinds.update` (decor is not a field person). A crate piece stays the fallback (a find's own `piece`).

**The GfxSurface.lua:571 "released object" crash** (round 2's note): hunted with a release tracker (every Image / Mesh /
Canvas `release` records its traceback; a setTexture on a released object logs both stacks) over two scripted runs: road ->
battle -> ride into Phenac's gate -> battle in town -> R2 -> seabed -> sea -> Phenac -> R5 -> the same road again (x2);
outpost rest house in / out, the cave, the R1 patrol's road-event trainer battle, FLY to the same road (same-room reload),
DIVE / surface, Pyrite (x2) - 30 wild / road-event battles after room changes, 0 hits. Not reproduced with cache 69 / 70 and this round's code.

**Played** (real app, launcher -> COLOSSEUM+ -> slot 3 CONTINUE, caches 69 / 70; tours at SPEED 8, proofs at SPEED 4 with
judged shots at SPEED 1): EVERY DRIVE segment ridden a -> b, the destination's real room ahead shot at 2,400 u before the end,
arrived in the right place - R1 -> M1_out, R2 -> M2_out, R3 -> M2_out, R4 -> M3_out, R5 -> D2_out, R6 -> D1_out, R8 -> D4_out,
R9 -> S2_out_2 (road events met on the way fought; R8's convoy / R9's chase skipped as already-proven setup flags in the second
pass: a double battle's target step stalls the harness's fight loop, not the game). R3's CIPHER CHECKPOINT #1 stopped the bike
at z 4,536 and its peon was beaten (`roads4.r3_block_cleared`). The R3 item box (the disc's chest) OPENED with its clip and
sound and gave a SUPER POTION (`roads2._find_r3_box1`, box held open after); the DUST HOLLOW: walked in from the road, ROCK
SMASH opened the choke, the crate's HYPER POTION taken, walked back out in front of the door. DRIFTWOOD ISLE by SURF: Saltwind Cove's sea door (a wild battle on the cove's water fled) -> the SALTWIND SEA surfing ->
Driftwood's shore at (0, 9,593), landed -> the town's door -> `plus:driftwood_town`. Shots: `shots/rd4_b_box_sheet.png`
(the box opening), `rd4_b_island_sheet.png`, `rd4_t_<road>_vista.png` / `_arrived.png`, `rd4_s_seabed*.png`.
Tests: `tests/colosseum_road4_test.lua` (49 checks).

### 15.19 ROAD round 5: the sea surface, draw calls across models, the rock / collider grids, soft repel steps (2026-12-16)

Kit `scratch_claude/colosseum/road5` (cache 70: the runs used round 4's appdata copy while round 5's own copy was still
being written - same cache, slot 3 restored before every run; cache 71 from `shared_cache71` afterwards; no import). Judged
shots and every number at SPEED 1; travel at SPEED 4.

**THE SEA SURFACE** (user: "the open sea shows flat hexagonal tiles in the distance"). What the "tiles" were: the SALTWIND
SEA's water (round 2) was the disc's POOL material (Phenac's: two layers of one ripple texture, added over what lies under
it - 15.14 / plus/water/DiscWater) on 512 u quads. Over a 30 u pool with a painted floor that is the disc's look; over open
sea the additive layer has no body of its own, so what showed was the SEABED 60 u down - its terrain wearing the hardpan
crack detail map, whose cells read as flat hexagons - with the 24 u ripple tile on top aliasing toward the horizon (no mip
levels). A second bug in the same shots: arriving SURFING (the cove's sea door, a light shaft) left Wes standing on the sea
floor, 60 u under the water, until he moved (the floor rule only ran on a move step).
New `plus/water/SeaSurface.lua` draws the open sea as ONE water body (one draw call, its own shader):
* the DISC'S RIPPLE by reference: the same DiscWater "pool" source (Phenac's material copied from the player's cache at run
  time) is built as a one-quad CmdlMesh that is never drawn - only its material animation runs (the disc's TObj tracks at the
  source floor's clock); each frame its texture and both layers' current texture matrices go to the shader, which multiplies
  the two layers (the TObj MODULATE) exactly where the disc's would be - the disc's shimmer, now ON a water colour, as a soft
  share (0.22) and as fine slope detail, faded out by 700 u (LOW 420) before it can alias;
* the BODY from a DEPTH MAP of the floor under the surface (road/RoadSea heights sampled every 32 u at the room's enter -
  17-21 ms, 222k samples, only points near an island / ring call the height function): clear turquoise over the shelves
  (the sand shows through), deep blue offshore, opaque past ~40 u of water - the seabed's cracks no longer show;
* WAVES: four slow swells (analytic slopes; no geometry - the surface Wes surfs on stays at the level), flattening with
  distance;
* SKY REFLECTION (reconstructed - the disc's water has no environment map): a Fresnel blend toward the clock's sky colours
  and a sun glint; the horizon colour is the sky gradient's own colour just above the horizon (`HORIZON_LOW` 0.3 toward the
  low colour), so the far sea meets the sky instead of ending in a pale desert haze;
* FOAM bands rolling in wherever the water is shallower than 7 u (every island's shore);
* DISTANCE: the road's fog (the clock's start / end) and a skirt of water 26,000 u past the room's edge: no edge anywhere.
RoadRiver.meshes builds it for a `sea` segment (one "-- road5" line; the old pool grid stays the fallback without a shader /
with `SeaSurface.OFF`). The arrival fix: RoadPatch's water block puts a surfing Wes on the water's level when he stands below
it (one "-- road5" line). Shots (SPEED 1, default camera): `shots/rd5_a_sea_sheet.png` (before / after), `rd5_a_after_quay.png`
(from Gull Rock's beach), `rd5_a_after_surf_seq_01-04.png` (a 4-frame sequence), `rd5_a_before_surf_start.png` (the sunk
arrival) vs `rd5_a_after_surf_start.png`. Frame time surfing: 17.5 ms before, 17.7 ms after (vsync; draw 2.5 ms both).
Saltwind Cove's own sea (the HmModels water disc, ASSETS' room) is unchanged: it is the disc's Phenac water over the cove's
floor (the pool case) and looks like it.

**DRAW CALLS.**
* `road/RoadMerge` ACROSS MODELS (`M.CROSS`): a cell's static pieces of DIFFERENT models are baked together and their parts
  grouped by a MATERIAL KEY (every render field of a part: image, colour, uv matrix, blend, cull, flags, env map, TexAlpha
  marks; per-model records such as TEV stages compared by identity) - one draw per material per cell instead of one per part
  per model. Groups are per (cell, reach, light class: disc pieces / originals with the lifted light / the volcano's dark
  rocks). Used for the road decor and for the outposts' kit buildings and props (`RoadMerge.props`). A piece alone in its
  cell is grouped again over 4x wider cells, as before.
* `road/RoadVista` FAR LOD: past 2,400 u the destination town draws only its parts at least 400 u across (the same LÖVE
  mesh and material state; part sizes read once from the room's vertex data at the build). 3,000 / 150 was tried first (R8
  261 draws); 2,400 / 400 gives 248 and the town still reads on the horizon (`shots/rd4_p_medium_road_r8.png`).
* The SHADOW PASS draws merged props as their groups (below) - on R5's outpost one frame went 315 -> 212 draws.
* A stale-bake bug: PlusField re-places props as NEW actors on the same spots; the props signature held only positions, so
  the old bake stayed, the new actors were never marked merged and drew one by one beside it (R9's scrapyard: lamps, the
  engine, scrap piles). The signature now holds the actors (R9 256 -> 217).
* The bike + riders (bike_hizuki, 16 parts a pass): 16 distinct materials, skinned with material animation - nothing to
  share (checked, `rd5 Q`).
| Road leg (SPEED 1, cache 71) | MEDIUM before -> after | LOW + JIT off before -> after |
|---|---|---|
| R1 z 6,000 (open road) | 176 -> **163** | 118 -> **108** |
| R5 z 10,500 (Riverbend outpost) | 299 -> **235** | 173 -> **148** |
| R6 z 5,000 (research outpost) | 270 -> **199** | 211 -> **165** |
| R8 z 5,000 (Realgam ahead) | 344 -> **248** | 222 -> **172** |
| R9 z 2,000 (scrapyard) | 256 -> **214** | 205 -> **167** |
| the seabed | 55 -> **50** | 43 -> **42** |
BEFORE = the same harness, same day, same cache, with this round's switches off (`R5OFF=1`: RoadMerge.CROSS and
SHADOW_MERGED false, no vista LOD, no grids). The numbers are ~10-20 above the first measurement of the day (cache 70: after
143 / 220 / 192 / 239 / 239) because ASSETS r4 rebuilt library originals at higher detail meanwhile. LOW + JIT off is under 200
everywhere; MEDIUM is under 200 on the open road and the research outpost, 214-248 where a whole outpost or town is in view
(left: the outposts' people - skinned, 5-12 parts each -, terrain 46-61 draws a frame, the bike's 16). Frame means at MEDIUM
stay at vsync (17-19 ms) apart from single 0.7-17 s frames (synced writes / loads on the shared disk); LOW holds its 30 fps cap
(33.3 ms) on every leg before and after.

**The seabed's rock tests.** `RoadSeabed.solid` now answers through a lazily filled cell grid (24 u cells decided once from
the centre with the half-diagonal as margin: open / rock / mixed; only mixed cells run the exact test - proven equal on
6,000 random points in the test), and `TerrainCollision.pushWalls` looks only at the circle colliders in Wes's 256 u bucket
(rebuilt when the list grows; parked RoadEvents circles still answer). JIT off: rock test 2.30 -> 0.55 us, `pushOut` 66 ->
12 us, `pushWalls` with 600 circles 11.4 -> 0.3 us (`lua/bench5.lua`). In the app the seabed's update is 3.3-3.4 ms on LOW +
JIT off both before and after (one LOW after-run had a 40 s frame - a disk write - that lifts its mean to 10.6 ms): round 4's
32 ms no longer reproduces (it went with round 4's soft-dirty fixes).

**Repel steps soft.** `PlusItems.onStep` marked the + save dirty on every step of a repel (a synced write each step): the
countdown is now a SOFT change (`store.softDirty`, written with the next real write or at quit); running out is a real one
(one "-- road5" line in `items/PlusItems.lua`).

**The + save's writer thread without PhysFS's lock** (coordinator, after STORY r54's SaveAsync54 / SaveQueue42 finding:
`love.filesystem.write` holds PhysFS's global lock through its flush, so a write on ANY thread stalls every main-thread
`love.filesystem` call). `plus/PlusSaveAsync`'s thread now writes the + state with plain `io.*` into the save folder through
STORY r55's crash-safe writer (`field/SafeWrite55.put`: a `.tmp55` flushed and verified, then an atomic replace - the old file
stays until the new one is in place; its boot recovery also knows this writer's `.tmp5` leftovers); only when PhysFS finds the
file in the save directory itself, else - and when SafeWrite55 fails - PhysFS's write as before. The EXPLICIT + writes (SAVE, the held save, a + script's, the quit's) no longer write synchronously: they
are queued on the same thread in order behind the at-rest ones (`Store.save` wrapped; `M.SYNC_SAVE` restores the old path); a
+ save file read while its write is queued returns the queued bytes; the quit (`PlusSaveRules:quit`) waits for the queue.
Without threads (tests) or with a store's own io everything stays synchronous.

**Turn-offs to LEGENDS' places** (coordinator, 2026-12-16; R7 and R13 are not built, so marked turn-offs from existing roads
stand for them - for LEGENDS r2):
| LEGENDS room | Road | Door id (road units x, z, r) | Way back: road entry | Marked by |
|---|---|---|---|---|
| `plus:lq02_mesa` (Watchtower Mesa, Zapdos) entry 1 | R3 The Dust Road (`plus:road_r3`) | `to_lq02_mesa` (380, 11,440, r 16, h 4000) | **entry 5** (380, 11,470, facing 0) = `room.watchtowerEntry` | the WATCHTOWER MESA TURN-OFF stop and signpost (`r3_sign`, now "the trail north-east, up the mesa") |
| `plus:lq03_depot` (Ironhollow depot, Moltres) entry 1 | R4 The Mine Road (`plus:road_r4`), just out of Pyrite before the canyon | `to_lq03_depot` (420, 1,900, r 16, h 4000) | **entry 10** (420, 1,930, facing 0) = `room.ironhollowEntry` | stop `ironhollow_turnoff` ("IRONHOLLOW TURN-OFF"), signpost `r4_sign_ironhollow`, rust block + crate wheel |
LEGENDS' exits should become `mesa_out` -> `{ room = "plus:road_r3", entry = 5 }` and `depot_out` -> `{ room = "plus:road_r4",
entry = 10 }` (their placeholders D1_out / M2_out stay until then; ROAD does not edit their rooms). The doors are open at
all times; a chapter gate belongs on the door (`when`) if LEGENDS wants one. When R7 / R13 are built, their ends take these
rooms and the turn-offs can stay as short cuts. CONTINUE on a road: road rooms keep their own position record (RoadNet's
`store.doc.road.spot` = { room, road-local position, heading, mode }) and RoadPatch.enterSegment applies it when that road
room loads - the shared + core only has to load `spot.room` itself (LEGENDS r2's fix), not the base disc room.

**The shadow pass and merged props.** render/gfx's shadow pass draws every field person / prop as a caster, per cascade: the
outposts' merged kit buildings and props were still drawn there one by one (on R5 ~250 of the frame's 620 CmdlMesh calls).
`RoadMerge.props` now gives each merged group's first member a draw that renders the whole baked group, the other members
none (a merged member's own draw is only ever called by that pass); `SHADOW_MERGED = false` restores the old path.

Tests: `tests/colosseum_road5_test.lua` (44 checks).
<!-- road5 -->

### 15.20 ROAD round 6: outpost life, the road caves dressed, draw calls under 200, the Relic Forest's trees (2026-12-16)

Kit `scratch_claude/colosseum/road6` (on D: after the G: drive failure; appdata rebuilt from `shared_cache71` + round 5's
slot 3 copy, no import). Judged shots and numbers at SPEED 1; travel at SPEED 4.

**OUTPOST LIFE** (`road/RoadLife.lua`, new; one `-- road6` line in `RoadPatch.updateSegment`). A road npc may carry a
`routine`: `walk` (a loop or `pingpong` over road-unit points, pauses, a turn that swings round), `work` (the disc
character's own clips past idle / walk / run, by 1-based clip number, alternating with idle), `sit` (a held clip on a
seat height; RoadPatch's people snap leaves it alone) or `look` (turning between facings). Everyone waits while Wes stands
within 34 u (he can talk to them: PlusField turns them to him) or a line / battle / script runs, and goes on afterwards;
people past 2,600 u of the camera are not stepped. Played: R5's River Granny stopped mid-walk and talked
(`shots/rd6_t_talk.png`), every outpost's routines stepping (`rd6_l_*` frame sequences; LIFE stats in the logs).
**The seven outposts turned to the ARRIVAL camera** (`py/outposts6.py` -> a "ROAD round 6" block in each road file, by
record id): the FLY entry stands on the road side looking IN (RoadPatch now points the camera the entry's way on an on-foot
arrival, `R.ENTRY_CAMERA`), the three door buildings in a row across the far side with their fronts to the camera
(exits in front of each door, facing it), the taller side houses behind them, flank huts; side kits varied per outpost
(warehouse barn, terrace, L-house, tower, gabled hut). Life props per outpost: a village sign, a bench, a laundry line, a
workbench with a worker, a market stall + produce, theme pieces (drums / crates / fish crates and nets / a rowboat / ore
crates / mailbox / scrap), a parked vehicle at the Cipher depot / research outpost (the disc's Cipher truck) and the
scrapyard (wreck hull); 3-4 ambient people (a walker loop, a pacer, a worker, a child) plus the old folk given walk / work /
look routines. New originals (`tools/colosseum_plus/assets/make_library_models6.py`, Blender 4.2 headless, packed < 64 KiB):
`original3.laundry_line`, `original3.workbench`. Work clips were chosen from a clip probe (`PART6=Q`); no clip in the
disc characters reads reliably as SITTING, so no outpost uses `sit` yet.

**THE ROAD CAVES** (`py/caves6.py` -> a "ROAD round 6" block in each of r1_hollow .. r9_slot): walls 70-92 u, a per-cave
light (`ground.light`: lantern point lights, a daylight shaft in the slot cave) and colour past the walls (`ground.clear`),
POLISH's rock skins with broken tops and scree (`ground.polish.faces`), relief with flat pads under every puzzle / find
(`polish.relief`), soft patches in floor-like pictures only (the gravel sheet read as dead leaves), per-cave dress (Pyrite
dirt / Agate moss rock / grey mine rock / the Under's concrete for the culvert), tunnel mouths north in the well cave, mine
shaft and slot cave, seep / drip pools (water blocks unless surfing) in the grotto, well cave and bank cave, and 6-10
library props each, square to the camera. The caves' HM / type puzzles, finds and FLASH darkness are unchanged (tests).
`road/RoadCave.lua` (new; a `-- road6` line in `RoadPatch.tick`): a room's `roadCam = { pitch, dist, yaw }` eases the
field camera to a framing looking north over the cave on arrival (the road's chase-camera clamp had left it near
top-down), once - the player's own tilt afterwards stays.

**DRAW CALLS (MEDIUM, SPEED 1, leg means over 2,500 u, cache 71).** `RoadMerge.draw` now culls merged groups wholly
behind / beside the camera (`M.visibleBox`, the scene pass only: decor 90 -> 47 calls on R5); the outposts' ambient
people (routine, no lines) stop at 1,800 u (LOW 1,200), other + people at 2,600 (was 3,400; the day fog starts there);
`RoadVista` has a second level past 4,000 u (parts >= 1,500 u across). R6OFF = this round's code switches off (the new
outpost people included, so "before" carries the extra people):

| Leg | start of round (K frame) | R6OFF mean | after mean (first pass) | LOW + JIT off after |
|---|---|---|---|---|
| R5 z 10,500 | 218 | 257 | **161** | 123 (R6OFF 155) |
| R8 z 5,000 | 248 | 277 | **212** (max 250) | 152 (R6OFF 200) |
| R9 z 2,000 | 178 | 235 | **190** | 130 (R6OFF 184) |

Frame means stay at vsync (17.0 ms MEDIUM; LOW holds its 33.3 ms cap). R8 (Realgam's whole room ahead + the bus stop's
people + 52 terrain calls) is still ~10 % over 200: people IMPOSTORS and terrain part merging across chunks were not built
this round - the next step for R8.

**THE SAND PLANES** (user bug 2026-12-16: "sand planes over some road areas, no-clip, the player goes UNDER them").
Where the drawn surface and the ground disagreed, found and fixed at the root:
* the DESTINATION TOWN's floor (`RoadVista`): the whole disc room is drawn at the road's end, its flat floor at the
  arrival's height - the part BEHIND the gate lay over the road wherever the land falls below the town's level, a sand
  plane with no collision. `RoadVista.clipFloaters` reads the room's vertices at the build and leaves out every FLAT part
  (< 8 u high) whose road-side vertices stand > 2 u over the land: 17 parts at 6 road ends (R1.a, R3.a, R9.a Outskirt
  Stand; R5.b Mt. Battle; R6.b the Lab). Proof: `shots/rd6_v_before_road_r9_a.png` (the camera under a full-screen sand
  plane 250 u short of the gate) vs `rd6_v_after_road_r9_a.png` (the road);
* ground DECALS (`RoadBiomeFx.decalVerts`): one 36-114 u quad with only its corners on the land floated up to 3.1 u over
  dips (scan: 2-5 per road); now a grid of <= 16 u cells, every vertex on the land (+0.5), none on uneven ground;
* weather's SAND SHEETS (`weather/Ambience`, `-- road6` lines): one quad up to ~420 x 70 u, 1.5-4 u over three samples
  along its length - across a slope well above the ground; now a 6 x 3 grid on the ground (+0.6), none over ground varying
  > 10 u (batch 320 -> 1,600 quads);
* `original2.dune_skirt` (a sand mound with no collision) removed from the road dunes kit; flat slabs (`desert.rock_flat_*`)
  only on level ground (`RoadBiomeDecor.levelUnder`).
The test scans every road room's decals (cells and centres within 1.6 u of the terrain), the biome spots and the sheets.

**MORE WATER** (user 2026-12-16), as far as this round went: R4's forest stretch gets a woodland pond and a spring pool, R5's
forest leg two ponds and its foothills a tarn (`road/RoadRiver` pools: the disc's animated pool water, carved banks, SURF
only, the road clear) - `shots/rd6_w_*`. NOT done yet: waterfalls (no waterfall / spray / mist code exists), new rivers /
streams with bridges, the meadow legs (R1's green patches, R6), more desert springs; the world map has no pond markers.

Harness notes: a teleport of Wes far across a road room (the W / V / F / K parts) can trigger the room's safety return and
the shot shows the previous room (test_annex's house) - not seen in play; editing repo data while the app runs hot-reloads
the + content.

**The Relic Forest's trees in the forests** (user 2026-12-16): `RoadBiomeDecor.withRelic` - when the catalog has POLISH
r3's `relic_forest.tree_*` (Agate's sanctuary pines, disc models by reference), the forest kit's trees are mostly those
(sizes half-way normalised toward 130 u, x0.75-1.3, the road's facing jitter), a few round-3 pines / oaks / spires stay,
the green (grass) kit gets a few; without them the kits are as before. R5 forest: 63 of 114 trees are the sanctuary's,
R4: 45 of 70; RoadMerge bakes them with the rest (no "kept" trees in the K breakdown).

**LEGENDS r3's trail marks** at R3 / R4: loaded and baked by RoadMerge (all 4 / 7 mark pieces merged, no merge or draw
error); the doors stay at (380, 11,440) / (420, 1,900).

Harness gotcha: editing repo DATA files while the app runs hot-reloads the + content ("COLOSSEUM+ data reloaded").
Tests: `tests/colosseum_road6_test.lua`.
<!-- road6 -->

### 15.21 ROAD round 7: waterfalls, streams, a lake with an island; the road's sky, cave mouths, buildings at angles (2026-12-16/17)

User (2026-12-16): "add more WATER and WATERFALLS to the roads - less in the desert areas but more in the GRASSY areas: LAKES,
RIVERS, WATERFALLS." Coordinator additions (user 2026-12-17): a SKY on every road, VISIBLE ENTRANCES, BUILDING ANGLES.
Kit `scratch_claude/colosseum/road7` (D:, appdata from road6's copy of shared_cache71, no import). Judged shots at SPEED 1.

**WATERFALLS** (`road/RoadFalls.lua`, new; hooks: one line each in `Terrain.segment` (expand / apply), `RoadRiver.meshes`,
`RoadPatch` build / update / draw3d / release, all `-- road7`). A segment's `falls = { { id, x, z, f, w, h, level, pool, out,
cliff, trickle } }` (road units; `f` = the way the water falls out):
* terrain (pure, the worker runs it): `expand` adds the PLUNGE POOL (a road/RoadRiver pool with a fixed `level`) and the OUT
  STREAM (a river from the pool, `levels` per control point) and an optional SINK pond where the stream ends; `apply` raises a
  HORSESHOE ESCARPMENT behind the lip (plateau at level + h, a 24 u sheer face, the arms coming forward round the pool, easing
  down behind / beside; ROCK on the face in any biome, a wet notch for the top stream), and cuts a GORGE out of the pool toward
  its out side (widening, rising 0.05; lowers only) so the fall is not hidden behind a hill; never within ~520 u of the road
  or in a stop;
* the SHEET: a curved ribbon leaving the lip in a parabola (kept 5 u in front of the face by inverting the face profile),
  wearing the disc's own stream water (Agate M3_out material 12 by reference, plus/water/DiscWater, its two layers + .cman
  tracks at x4.2, the texture turned so the tracks' (-3, -4) drift runs DOWN the sheet) over a pale body layer; the top stream
  as a flat ribbon of the same water (x2.2);
* FX (original): white falling streaks (scrolling noise shader), a churning foam patch where the water lands, spray droplets
  and mist puffs (RoadBiomeFx's billboard kit, exported as `fxKit`), lit by the clock; LOW fewer particles;
* SOUND: the disc's fountain ambient loop (Phenac's native-105 id 0x2C, ColosseumAudio by id), volume by distance (1,600 u);
* DECOR: library rocks at the lip, rocks / ferns / reeds round the pool, reeds and rocks along the streams, island trees,
  shore reeds and lily pads on the lake.

| Road | Falls (drop) | Streams / water |
|---|---|---|
| R1 (the Stand's grass, region now to z 3,900) | STAND FALLS (140), GRASS FALLS (110) | Stand brook under the road (bridge) into STAND POND; a log footbridge |
| R2 (desert) | WASH TRICKLE (70, thin, no mist) | - |
| R4 | MESA FALLS (190), AGATE RIDGE FALLS (200) | MESA stream into **STILLWATER LAKE** (r 470, lobed shore, 2 islands) |
| R5 | GLEN (150), FERN (168), UPPER TOBIN (180), RIDGE (170) | Fern brook (bridge + footbridge) to a pond; Glen stream to a pond; Tobin falls stream into the tarn; Ridge stream under the road (bridge) to a pond |
| R6 (new spring MEADOW region z 1,800-4,800, grass) | MEADOW FALLS (140), SPRING FALLS (175) | Meadow brook under the road (bridge + footbridge) into MEADOW POND |

**Streams / lakes in road/RoadRiver**: rivers take `levels` (the water height at each control point; the generator reads them
off the land so a stream never runs on a levee - `lua7/gen7.lua`, written by `py/write7.py` as a "ROAD round 7" block per road);
a fall's stream keeps its channel through a pool's flat ring (`chan`, Terrain); pools take `level` (fixed), `lobes` (a wavy
shore: `RR.shoreK / poolD`) and `islands` (land rising out of the water: `islandH`, waterAt "bank" on them, pushOut to the
nearer shore - the island's when nearer); a lake's SURF circles are a hex field + three shore rings + two rings round each
island (`RR.lakeCircles`: no gap a surfer could land in, none over an island). FOOTBRIDGES: a river's `foot = { { s } }` is a
walkable deck (`W.walks`, RR.deckAt / pushOut) dressed with the disc's own log bridge (agate.bridge_rail, scaled); walked across
in play (R1, R5, R6: no push, deck hits). New wild tables `encounters/roads7.lua` (r1_brook, r4_falls, r4_lake, r5_falls,
r6_meadow (grass), r6_water). Road always drivable: tested on every road (no deep water on the road off a deck).

**A destination town over the road's land** (found here): R5's glen fall was hidden behind a sky-coloured band - a part of
Agate's disc room (the vista at the road's end) reaching 1,400+ u over the road's land. `RoadVista.clipFloaters` now also
leaves out any vista part that runs more than `REACH` (1,400 u) past the gate over a quarter of its samples.

**THE SKY** (`road/RoadSky.lua`, new; one line in RoadPatch.draw3d). The disc's skies are ordinary geometry inside each room /
battle stage DAT (models/SkyFar), painted for that place - no separate sky record to reuse, so the road draws an ORIGINAL dome
coloured by the road's own light set: the phase's sky / horizon colours (the horizon = the fog colour of the terrain and the
vista, so the far land fades into it), a haze band (thicker in a sandstorm, dust-coloured), the sun disc + glow along the light
(warm at dawn / dusk), the moon with a shaded side and twinkling stars at night, two drifting cloud layers on a cloud deck moving
with plus/weather's wind, lit on the sun side, greyer and thicker in a storm. One draw call. Shots: day / dusk / night / dawn on
R5, R1, R4 and a sandstorm on R2 (`rd7_s_*`).

**VISIBLE ENTRANCES** (`road/RoadEntrances.lua`, new; two lines in RoadPatch). Every road door into a cave gets a CAVE MOUTH
opening toward the road: a rock hood and cheeks, a mine-style timber frame, a near-black tunnel set back behind the trigger,
library boulders and a rock stack heaped behind, a lantern post and a signpost; the cheeks / back are colliders, the trigger
stays free. Walked into on 7 of 8 roads in play (R4's well cave: the harness walk stopped short). Inside the eight road caves
every exit door has a lantern post either side and a barrel lantern ("ROAD round 7 EXITS" block per cave). Outpost doors already
wear the disc's door panels (Buildings' style.door, hm/HmDoor).

**BUILDING ANGLES** ("ROAD round 7 ANGLES" block per outpost road, `py/angles7.py`): the door row's two outer buildings turn
16 deg in toward the middle one, the side houses 18-34 deg; Buildings.expandRecord moves each door / exit with its building; the
test checks every exit spot stands in front of its building and clear of the others. (The road-6 test now allows +-40 deg.)

**Leftovers of round 6**: the desert crust texture (TerrainTex hardpan) shows its plate cracks only in patches (a periodic large
mask) and tiles over 480 u - the hex grid no longer reads in outpost / road shots. NOT done this round: R8 draw calls (people
impostors / cross-chunk terrain merge), flat cave floors, the tree ride shots. The Scrapyard arrival frame read correctly this
round (`rd6_b_r7_scrapyard_*`); the Wash Depot's was not re-judged.

**Not reached / limits**: the riding chase camera looks along the road, so falls 700+ u to the side show only briefly while
riding (best seen on foot from the road side or stopped); fall placement was not tuned for the bike's frame. The world map is
the disc's own screen (not changed): the water now sits where it paints water - Stillwater Lake in the island's middle (the map's
small lake), streams in the R4 / R5 foothills, Agate's forest falls; the R1 / R6 meadows are + additions. Tests:
`tests/colosseum_road7_test.lua`.
<!-- road7 -->


### 15.22 DEEP DESERT round 1: storm zones off the road, the DUST GOGGLES, rare desert POKeMON, the Rock Vault's seal (2026-12-16)

User (2026-12-16): *"Add areas to the drivable desert, a ways away from the road and cities/outposts and people, with
THICK SANDSTORMS that are IMPASSABLE without a new GOGGLE KEY ITEM retrieved through a MAIN QUEST, with HIDDEN
RARE/LEGENDARY POKeMON and ITEMS there - similar to the desert in Pokemon Emerald."* Code `src/colosseum/plus/desert/`
(DesertLink, DesertStorm); data `quests/desert.lua` (the quest + the zones), `text/en/desert.lua`,
`text/en/desert_items.lua`, `encounters/desert.lua`, `trainers/desert.lua`, `rooms/desert_dugout.lua`,
`rooms/desert_ruin.lua`; test `tests/colosseum_desert1_test.lua`; kit `scratch_claude/colosseum/desert1`.
Hook lines: `PlusContent.lua` (load, after LegendRoad: "-- desert"), `PlusBoot.lua` (after Weather.install: "-- desert"),
`data/manifest.lua` (one "-- desert" line).

**The two zones** (storm ELLIPSES in the road's own units; the road files stay ROAD's - `DesertLink.apply` joins them
to the LOADED road rooms after the content loads, the TownLink / LegendRoad way):

| Zone | Road | Centre (x across, z along) / radii | From the road | Inside |
|---|---|---|---|---|
| **SABLE DEEP** | R1 east of the Sable Flats (Regirock's "Rock Vault under Sable Flats", 8) | 2950, 9900 / 1180 x 2300 | the wall >= ~1,500 u from the road's centre; relay hut, ranch, patrol, trainers all outside the haze ring (tested) | 3 stacked DUNES regions (RoadBiome sums their relief: ~3x the dunes' 26 u) + a MESA spire field; the SUNKEN SHRINE's mouth (rock arch, broken columns, fitted blocks, stone peaks: the door), a sand-skiff's bow half under a dune (library `ship_bow` + cargo), two ANTLION PITS (flat-rock rings, bones), the SPIRES (stone peaks, hoodoos, mushroom rock), giant bones, a stripped signpost, 70 scattered rocks / grass / bones / cacti |
| **SALTGLARE DEEP** | R6's salt pan, west (the plan's salt flats are R6, not R9's canyon) | -2950, 10300 / 1180 x 2050 | >= ~1,450 u; the research outpost and checkpoint outside | 2 dunes regions + a salt-spire field; the GLARE CIRCLE (7 standing columns), a half-swallowed Cipher survey truck + crates, salt spires, bones, a sand pit, 60 scattered pieces |

Every piece is a disc / library piece BY REFERENCE, fronts turned toward the way in (R1: f 270 = toward the road on
-x; R6: f 90), the scatter +-20 deg only (the CAMERA RULE; deterministic per zone seed; 90 u clear of set pieces,
finds and doors).

**The storm wall** (`DesertStorm`; RoadPatch.update / lightAt / drawHud, Weather.draw3d / hudText and RoadEvents.update
wrapped from the module - no road or weather file edited): e = the zone's ellipse metric (1 = the wall).

* e < 1.42 (haze): the storm shows - plus/weather's sandstorm is FORCED on in the area (`Weather.force[area]` = the
  zone's share, or the schedule's own storm if stronger): its streaks x3, haze, dusty light, the disc's wind ambience
  song (row 0x22) and the battle sandstorm gust (sound 1136, every 3 s in the zone instead of 7); over it a DENSE
  blowing-sand screen layer (a flat dust wall + three wind-scrolled ORIGINAL noise sheets at three depths) and the fog
  pulled in (`RoadPatch.lightAt` wrapped after Weather's own wrap: 30 / 380 u at the wall bare).
* e < 1.17 (push), NO goggles: the wind drives Wes / the bike OUTWARD (40 -> 320 u/s riding, 24 -> 150 u/s on foot,
  harder toward the wall), the bike's speed bleeds off while it points in; at e = 1 the wall holds (clamped onto it).
  The first time on a visit the line `desert.storm_wall` ("The wind screams out of the dunes! ... You can't see a
  thing! The storm drives you back." + where to ask); after that a toast every 6 s. HUD: "DEEP SANDSTORM <zone>" +
  "NO GOGGLES - TURN BACK".
* With the DUST GOGGLES: no push; the storm thins on screen (the screen layer at 0.3 of its strength, fog 160 / 1,300 u)
  behind the GOGGLE LENSES (an ORIGINAL mask made at run time: two rounded amber-tinted lenses, the rubber seal, the
  nose notch) - "DUST GOGGLES ON" with an original little goggles icon on the HUD; crossing e = 1: "<ZONE>: the storm
  closes in behind you." (flag `desert.entered_<zone>`, the quest done).
* BATTLES inside start in a permanent SANDSTORM (battle/Weather1 through `Weather.battleKind`: with goggles the zone
  keeps the area's strength at 0.65, above BATTLE_MIN 0.5 - `DesertStorm.weatherStrength`).
* Road events: `road/RoadEvents` tests only the distance ALONG the road - R1's biker patrol (z 11,000) stopped Wes
  walking the Sable Deep 2,800 u off the road and its "talk" phase put him back on the road. Wrapped from DesertStorm:
  no road event STARTS farther than 700 u across from the road's line (one already running carries on). **ROAD:**
  better fixed in RoadEvents itself (a lateral reach per event); the wrap then becomes a no-op.

**The DUST GOGGLES** (an original name and look): + item row **0x7E15** (after ITEMS r1's 0x7E11-0x7E14), owned = the
quest's own + flag `desert.goggles` (PlusItems.has wrapped for this key), lent to the bag's KEY ITEMS pocket while it
is open (hm/HmItems' way: never in the slot's bag data, never in a vanilla save); name / description
`items.dust_goggles_*`. Passive: they go on by themselves in a sandstorm. The bag shows no item pictures, so the icon is
the HUD's (original, drawn at run time).

**MAIN QUEST "Eyes for the Deep"** (`desert`, journal MAIN, 5 steps). GATE: **three circuit badges** (gym 3 / FLASH) -
the plan's I6 band (wild 30-44): the deep tables (Lv 33-40) sit just above it, and by then Wes has met R1's Snagem
bikers. Giver: **ROSKA**, an old sand surveyor (new; the disc's old-woman character row by reference) in **ROSKA'S
DUGOUT** (`plus:desert_dugout`, a door in a rock mouth off R1 by the relay hut). Steps: Roska (the Sable Deep, her
cracked lenses, the stolen frame) -> **fire her glass kiln**: a TYPE PUZZLE (`brazier`, FIRE, flag `desert.kiln_lit`;
no FIRE type in the party -> the ORRE RANGERS' loan GROWLITHE, no soft-lock) -> Roska pours the lenses -> **DUST RIDER
VANCE** (new + trainer: Sandshrew 32, Gligar 33, Cacnea 33) at a stripped truck below the storm wall (shown once asked)
-> back to Roska: the DUST GOGGLES -> into the Sable Deep (or the Saltglare Deep).

**Wild tables only in the deep desert** (`encounters/desert.lua`, ns `desert`; the zones' regions carry them, RoadZones
reads the strongest region's biomes; for DEX: id / biome / chapter):

| Table | DEX area | Biome / time | Lv | Species (weight) |
|---|---|---|---|---|
| `desert.sable_sand` | `deep_r1` | sand + hardpan, day | 33-39 | Trapinch 30, Cacnea 24, Sandshrew 16, Baltoy 12, Gligar 8, **Vibrava 6**, **Sudowoodo 4** |
| `desert.sable_night` | `deep_r1` | sand + hardpan, night | 33-39 | Baltoy 30, Cacturne 22, Sandslash 20, Trapinch 18, **Sudowoodo 6**, **Claydol 4** |
| `desert.sable_rock` | `deep_r1` | rock, any | 34-39 | Graveler 32, Gligar 28, Nosepass 18, **Skarmory 14**, **Vibrava 8** |
| `desert.saltglare_sand` | `deep_r6` | sand + hardpan, day | 34-40 | Sandshrew 26, Baltoy 22, Trapinch 20, Gligar 14, **Dunsparce 10**, Vibrava 5, Skarmory 3 |
| `desert.saltglare_night` | `deep_r6` | sand + hardpan, night | 34-40 | Sandslash 28, Baltoy 26, Cacturne 22, **Dunsparce 14**, Claydol 10 |
| `desert.saltglare_rock` | `deep_r6` | rock, any | 35-39 | Skarmory 30, Gligar 28, Graveler 26, Lairon 16 |
| `desert.shrine_floor` | `deep_shrine` | the Sunken Shrine, any | 35-40 | Baltoy 44, Nosepass 26, Sandslash 20, Claydol 10 |

Chapter: from I6 (the goggles' gate). **Proposed signatures for DEX** (10.2 rule 2): SUDOWOODO (Sable Deep: "a dead
tree that walks in the storm"; today only the disc's Shadow) and DUNSPARCE (Saltglare Deep: it burrows under the salt
crust; today only the disc's Shadow). Also-wild here, earlier than their plan homes: Vibrava (r14), Cacturne
(r13 / r14), Claydol (rockvault / starfall), Skarmory (r5 / r12). The all-386 coverage plan (10.9) is unchanged: no
species loses its plan method. DEX may move these rows into `dex_*` and route the refs; until then the tables are
self-contained (DexRoute passes them through).

**Hidden and rare items** (road finds, `roads2._find_<id>` flags): Sable Deep - SUN STONE (by the skiff), STAR PIECE
(hidden, a pit's lip), HARD STONE (hidden, the spires), NUGGET (hidden, the giant bones), TM37 SANDSTORM (the shrine's
mouth); Saltglare Deep - THUNDERSTONE (the stone circle), PP UP (hidden, the truck), SOFT SAND (hidden, the pit), MAX
REVIVE (hidden, the bones), STARDUST x3 (the spires); the Shrine - RARE CANDY, MOON STONE (hidden), PP MAX (hidden).

**THE SUNKEN SHRINE and LQ10's entrance** (`plus:desert_ruin`, a door under the arch in the Sable Deep): a new
sandstone layout in the R1 caves' dressing (south side open, the way out there): an entrance hall, a colonnade of
broken columns, a court with sand drifts and a carved dotted-script tablet, and at the north wall **THE ROCK VAULT'S
SEAL** (fitted blocks, stone-peak jambs, a split stone face; trigger `desert.vault_seal`). Plan fit (8: LQ10 Regirock,
"Rock Vault under Sable Flats (off R1)", E7, post-credits, E3 done + STRENGTH): the seal answers only **after the
credits with STRENGTH's badge (2)** ("The seal is ready to open... but the stone hands carved round it are still
holding it shut", flag `desert.vault_found` for LQ10's round); before that "It doesn't budge". E3 (the rebuilt
hideout) is not built: **LQ10's round** adds its own flag to `VAULT` in `quests/desert.lua` and turns the trigger into
a door to the vault rooms (glyph puzzle + boulder rooms, Crag's Shadow Regirock).

**For ROAD**: nothing in `plus/road/*` was edited. On R1: 2 doors (`to_desert_ruin`, `to_desert_dugout`) + 2 road
entries appended at load (their indexes are computed, not fixed), 1 NPC (`desert_rider`), 1 `flats` pad (his camp sat on an outcrop), ~110 decor pieces in
`segment.decor.place`, 4 regions, 5 finds, `segment.deserts`; on R6: 3 regions, ~80 pieces, 5 finds. Please keep
x > 1,700 (R1) / x < -1,700 (R6) between z 7,500-12,500 free of roadside content, and see the RoadEvents note above.
**Played in the real app** (launcher -> COLOSSEUM+ -> slot 3 CONTINUE, kit `desert1`, run `out/app_D7.log`; SPEED 4 travel,
SPEED 1 for every judged shot and frame time; fixtures: badges 1-8 + HMs + a Lv 70 lead, the desert flags cleared, a
REPEL on the quest legs only): from the relay hut the bike rode east into the Sable Deep WITHOUT goggles - the storm
thickened from e 1.35, the wall line came at e 1.14, 10 s of full throttle (with boost) never got past **e 1.107**,
on foot 15 s walking in never past **e 1.120** (pushed back, toasts); Roska's dugout (the door off R1), her lines,
the KILN with no FIRE type -> the Rangers' loan GROWLITHE lit it (flag set), the lenses, DUST RIDER VANCE fought and
beaten (the frame), back to Roska -> the DUST GOGGLES in the KEY ITEMS pocket; then with the goggles in through the
wall (e 1.30 / 1.05 / 0.80 shots behind the lenses), the SUN STONE crate by the skiff (0 -> 1), the hidden STAR PIECE
at a pit's lip (0 -> 1), a WILD battle from `desert.sable_sand` (a SUDOWOODO Lv 38 in one run, a GLIGAR Lv 34 in the
proof run) that OPENED IN A SANDSTORM (Weather1 field weather kind 3 permanent; the disc's sand animation on screen),
the SUNKEN SHRINE and the vault seal's line (`desert.vault_seen`), ridden back out to the road (quest done); then
the SALTGLARE DEEP on R6 (in through the wall, the THUNDERSTONE in the Glare Circle, out). Vanilla
`colosseum_*.lua` SHA-1 unchanged; slot 3 restored after every run.

**Frame times** (SPEED 1, 1024 x 768, `out/app_DP_*.log`): MEDIUM - riding into the wall bare mean 17.0 ms (update 1.6,
draw 4.7), inside with goggles 16.7 ms (1.5 / 5.5), the same spot with the desert code OFF 18.0 ms (1.5 / 4.9); LOW +
JIT off (the phone pass) - 33.7 / 33.3 / 34.1 ms means (the LOW pass's 30 fps pacing; update 1.6-1.8 ms, draw 4.3-5.1
ms): the storm costs ~0.1 ms update and 0.2-0.8 ms draw (4 screen-space draws). Worst frames (43-130 ms) are the
road's chunk streaming, as large with the code off (231-424 ms).

**Gaps / next round**: from OUTSIDE the haze ring nothing on screen marks the zone (the storm is a proximity screen
effect + the area's forced weather) - a far "dust curtain" (tall wind-scrolled billboards round the ellipse) would let
the player see the wall from the road; the Sunken Shrine is one hall in the R1 caves' dressing - it should get carved
glyph walls / a stair down (LQ10's round); the dunes are stacked RoadBiome "dunes" regions (no own dune shape, the
worker thread cannot see a new biome kind without a RoadBiome line - ROAD could add a `deepdunes` kind); the bag shows
no item pictures (the goggles' icon is the HUD's).
<!-- desert1 -->

### 15.23 ROAD round 8: the Saltwind crash, roadside falls seen from the bike, cave floors, the deep desert's dust curtain (2026-12-17)

Kit `scratch_claude/colosseum/road8` (D:, appdata = shared_cache72, no import). Judged runs at SPEED 1.

**THE SALTWIND CRASH (root cause, found with a release tracker).** A room load (a door, FLY, a reload, Driftwood ->
Saltwind) runs `Field.unloadRoom`, which RELEASES the room's TexCache. hm/HmGround (and road/RoadPatch) leave their state
only in the next TICK, but a frame is DRAWN first: HmGround.draw3d drew the old room's state - Driftwood's PolishSea, whose
ripple image (the disc's pool water, built through `f.texCache`) had just been released -> `SeaSurface.lua:315` "Cannot use
object after it has been released"; the error was caught by PolishSea's pcall AFTER SeaSurface's `push("all")`, so the pop
never ran, the field canvas stayed bound and the next draw stopped on "Cannot render a Canvas to itself". Fixes:
* `HmGround.draw3d` / `RoadPatch.draw3d` (one `-- road8` line each): a state whose field / rec / room object / TexCache is not
  the live one is not drawn (`stats.staleDraws`); the tick then exits it as before;
* `water/SeaSurface`: the ripple remembers the TexCache it was built in (`SeaSurface.ripple`, `obj.ripTC`) and is rebuilt
  from the live cache when the field's changed (`rippleLive`); PolishSea builds its ripple through it (one `-- road8` line);
* `SeaSurface.draw`: its body runs in a pcall between the push and a pop-to-depth - any failure inside unwinds the stack.
Proof (real app, release tracker on every Image / Mesh / Canvas release + Mesh:setTexture): before - the crash on the first
Driftwood -> Saltwind load (`out/app_8C_before.log`); after - 3 x 13 loads (Driftwood, Saltwind x2, sea_s1, R2, reloads) +
the WALKED to_road trigger: no error, 33 stale HmGround + 7 stale road draws skipped, no released object used (the old
GfxSurface:571 path checked too: none), images 112 / 68.4 MB texture memory flat over the 3 repeats.

**ROADSIDE FALLS** (data: a "ROAD round 8" block in road_r1 / r4 / r5 / r6, `lua8/gen8.lua` + `py/write8.py`): six falls
820 u across from the road's line, the spot chosen where the chase camera frames them longest (within 20 deg of the bike's
heading for 10-16 of 22 road samples 700-2,800 u before), the sheet turned toward the road and back toward the riders; pool
level read off the land, the top never below the land behind the lip. WAYSIDE FALLS + TOBIN CASCADE (R5), FERNWALL FALLS +
MEADOW SPOUT (R4), BRIDLE FALLS (R6 meadow), VERGE FALLS (R1 grass). Ridden at SPEED 1: in frame from ~2,300 u to ~900 u.
**Layered sheets** (RoadFalls `layers`, one draw): a darker BACK body, the streaks, an outer VEIL of ragged strands bowing
out as it falls; FOAM churning white over the last quarter of the sheet.

**Cave floors**: a "ROAD round 8 FLOORS" block in the 8 road caves (`py/caves8.py`): relief noise 3.4 u, rock ribs heaped
along the side / back walls, rock / wet skin patches; flat pads under every door, entry, find, obstacle and the STRENGTH
boulder's path.

**Deep desert from outside** (`road/RoadDustCurtain.lua`, new; two lines in RoadPatch): a 560 u band of wind-scrolled
original noise standing on each storm zone's ellipse (e 1.04), thick at the foot, ragged top, the haze colour under the
clock's light; fades out as Wes nears the haze ring (the screen storm takes over). One draw per zone.
**RoadEvents**: `LATERAL` (700 u, `ev.reach` overrides) - no event starts farther across from the road's line;
DesertStorm's wrap is now a no-op (DESERT may drop it).

**Not done / limits**: R8 still over 200 draws while riding (mean 195, max 248; R5 mean 187, max 240); the curtain shows a
hard vertical edge on one side in some views (cause not found - not the far plane); the on-foot fall shots after a ride
land in the harness's safety-return room (harness artifact). The Wash Depot arrival frame reads correctly.
Tests: `tests/colosseum_road8_test.lua`.
<!-- road8 -->

### 15.23 NORTHERN ICE REGION round 1: THE NORTHREACH north of Agate - the Frostline Road, Rimehold, the Rimeglass Cavern (2026-12-17)

User (2026-12-17): *"Above AGATE on the map create a NEW AREA, which you're told about AFTER BEATING THE GAME in a MAIN
QUEST, that is an ICE BIOME to the NORTH of Agate."* Code `src/colosseum/plus/ice/IceRegion.lua` (new); data
`rooms/ice_road.lua` (the road room `plus:ice_road`, title THE NORTHREACH), `rooms/ice_cave1.lua`, `rooms/ice_cave2.lua`,
`quests/ice.lua`, `quests/ice_key.lua`, `text/en/ice.lua`, `text/en/ice_key.lua`, `text/en/ice_items.lua`,
`encounters/ice.lua`, `trainers/ice.lua`, `overlays/M3_out_ice.lua`; test `tests/colosseum_ice1_test.lua`; kit
`scratch_claude/colosseum/ice1` (D:). Hook lines: `PlusBoot.lua` (after the desert line: "-- ice"), `data/manifest.lua`
(one "-- ice" line), `town/TownMap.lua` (3 "-- ice" lines: a town's `icon`, the snowflake marker), `tests/colosseum_dex1_test.lua`
(2 "-- ice" lines: the ice tables are self-contained, like desert's, until DEX routes them).

**The way there.** R15 THE FROSTLINE ROAD is a road room (`segment`, road units, z = north) that is NOT a DRIVE segment
between two world-map places: its `b` names Agate only so RoadNet.validate passes; `IceRegion` keeps `RoadNet.between` off it,
holds the far gate shut (`RoadPatch.gateAt` wrapped), and leaves out the far end's vista / impostor / gate mesh
(`RoadVista.build`, `RoadGate.build` wrapped). Leaving AGATE by its map edge (the field's `openMap`, after RoadNet's own wrap)
asks **FROSTLINE ROAD / OTHER ROADS / STAY** once RANGER HILDE has opened the road (+ flag `ice.asked`); FROSTLINE ROAD loads the
road at its Agate end on the bike (as a DRIVE does); OTHER ROADS is the usual DRIVE / FAST TRAVEL box. Riding back south to
the a end arrives in Agate (its world-map arrival). Once visited, the world map shows **THE NORTHREACH** marker above Agate's
(`townMap = { near = "M3_out", dy = -30, entry = 3, icon = "snow" }`, town/TownMap: a snowflake instead of the flame) in FLY
and FAST TRAVEL; the pick lands at RIMEHOLD (entry 3). Road stops with FLY entries: RIMEHOLD (3), GLASSWATER (8).

**The land** (36 chunks, 8,192 x 18,432 u): Agate's pine forest (a `forest` region to z 4,200, blend 1,400 - the green
fades out by THE SNOWLINE, z 5,600, a signpost and a toast) into snow country: `terrain.tint` turns the sand / hardpan
kinds snow-white and packed snow, the rock (outcrops = icy crags, outcropH 230, relief x1.75) blue-grey, the road a pale
packed-snow gravel; `hardpan = 0.93` keeps the disc's hex-crack ground rare (it still shows on the flats). Decor: ~150
conifers by reference (the round-3 original conifer, Agate's spire trees), dense in the forest, thinning up the
snowfields; a `snow` biome kit for RoadBiomeDecor (injected at install: conifers, basalt rocks, fallen logs, stones).
**IceRegion's ORIGINAL geometry** (built once per visit from the room's `ice` table, ~24,500 triangles in 2 draws, ~40-60 ms;
the disc has no snow or ice): FROZEN LAKES (GLASSWATER, the high TARN on its plateau, the two falls' pools: lobed sheets
just over their `flats`, an ice shader with cell cracks, wind-blown snow streaks, fresnel sky and the sun's glint; a snow
bank round each), ICE CLIFFS (faceted faces with fluting and deep / pale strata, a snow shelf on top - the RIMEFALL cliff,
the HANGING FALLS cliff, the long west / east walls), FROZEN WATERFALLS (a bulging fluted ice column, an icicle fringe, a
splash cone), GLACIERS (the tongue with the RIMEGLASS CAVERN's dark arched mouth, and the GREAT GLACIER across the road's end),
70 crystal clusters, 90 snow drifts, 60 snow-capped rocks (deterministic, off the road / lakes / flats). 591 collider circles
(the cliffs, the glaciers; the great glacier closes the whole width - tested), the mouth and every stop / person / find left open.

**Weather and light.** Past the snowline: falling SNOW (camera-centred flakes, 520 calm .. 1,600 in a blizzard on MEDIUM,
a quarter on LOW), a COLD light (`RoadPatch.lightAt` wrapped: paler blue sky / horizon, a brighter bluer ambient, the fog
the snow's colour). BLIZZARDS: `WeatherSchedule.at` with the region's own record (`IceRegion.STORM`: ~55 % of 25-min slots,
5-7 min, ramps) on the + save's weather seed and play clock - flakes x3 and driven sideways, a white screen wall of
wind-scrolled original noise, the fog in to 40 / 620 u, an overcast sky (`light.storm` for RoadSky), the sun dimmed, the
disc's wind ambience song (0x22) and gust (1136), a toast and a HUD line (BLIZZARD + an original snowflake); a battle started
at strength >= 0.5 begins in permanent **HAIL** (`battle/Weather1.fieldProvider` wrapped; plus/weather keeps its
sandstorms). At night an AURORA (three animated additive curtains in the northern sky, `RoadSky.draw` wrapped), faded by a
blizzard. On a frozen lake Wes SLIDES on foot (momentum: the glide keeps going with nothing held, turns slowly; the
shore ends it; a toast the first time); the bike drifts a little there.

**RIMEHOLD** (an outpost stop, ROAD's convention: a `flats` plaza, the door row's fronts to the arrival camera, turned 16-32
deg): the REST HOUSE (rest + save), RIMEHOLD SUPPLY (the disc's mart window through `p.mart(8)`), THE WARDEN'S LODGE (old
VIDAR), four side buildings - the Realgam kit (white walls / blue trim read as an outpost in the snow; the Agate kit's
mossy green roofs did not), lanterns, a bench, a woodpile, a stall, crates, conifers; WARDEN ESKA and 5 people (disc
characters by reference, routines). Elsewhere: the snowbound SUPPLY TRUCK on a lay-by (BRANN), an ICE FISHER's camp at
GLASSWATER, four trainers (SKIER ROLF, CLIMBER MAUD, RANGER TOVE, SKIER ILSE; Lv 50-53), 7 finds (ICE HEAL x3, NEVERMELTICE
hidden on the lake, TM14 BLIZZARD at the Rimefall's foot, WATER STONE hidden under the Hanging Falls, PEARL x2 hidden in the
tarn, RARE CANDY hidden in a drift, MAX REPEL x2).

**MAIN QUEST "Word from the North"** (`ice`, journal MAIN, 5 steps; GATE: the credits, PlusCond `credits`): a MAIL from RANGER
HILDE (new; the disc's female hunter row) arrives after the credits -> HILDE at Agate's bridge (overlay `M3_out_ice`) opens
the road -> the snowbound truck: a SNOW PILE buries it (TYPE PUZZLE `snow_pile`, FIRE; no FIRE type -> the Rangers' loan
GROWLITHE) -> BRANN (MAX POTION x2) -> RIMEHOLD: WARDEN ESKA (the heat spring froze) -> the RIMEGLASS CAVERN: the slide
floor (solved on its own collision in the test: N E N W N from x -30), the WEATHER UNIT STRAGGLER (battle), the valve's ICE
WALL (FIRE `ice_wall`), the HEAT SPRING's valve (a trigger: YES) -> back to ESKA: NEVERMELTICE + FULL RESTORE x2. The
meltwater channel (ICE `ice_walk`, loan SWINUB) leads down to THE DEEP RIME.

**Wild tables** (`encounters/ice.lua`, ns `ice`; for DEX: id / area / chapter = post-credits; stages: Agate's green for the
forest, Mt. Battle's cloud summit `D2_cloud_1_bf` for the snow / lakes / crags, its valley `D2_valley_1_bf` in the caverns):

| Table | DEX area | Where / time | Lv | Species (weight) |
|---|---|---|---|---|
| `ice.forest` | `r15_forest` | the pine forest, day | 48-52 | Pineco 30, Swinub 24, Snorunt 20, **Delibird 14**, Sneasel 8, Skarmory 4 |
| `ice.forest_night` | `r15_forest` | night | 48-52 | Sneasel 30, Noctowl 26, Snorunt 24, Misdreavus 12, Delibird 8 |
| `ice.snowfield` | `r15_snow` | snow (sand / hardpan kinds), day | 50-54 | Swinub 28, Snorunt 24, **Delibird 18**, Sneasel 14, Piloswine 10, Absol 6 |
| `ice.snow_night` | `r15_snow` | night | 50-55 | Sneasel 28, Snorunt 24, Jynx 18, Piloswine 14, Absol 10, Glalie 6 |
| `ice.crags` | `r15_crags` | rock | 50-55 | Lairon 28, Skarmory 24, Magneton 20, Graveler 18, Steelix 10 |
| `ice.lake` | `r15_lake` | the frozen lakes (zones) | 49-55 | **Spheal 34**, Seel 26, **Sealeo 18**, Dewgong 14, Lapras 8 |
| `ice.cave` | `rimeglass` | the Rimeglass Cavern | 51-55 | Snorunt 26, Sneasel 22, Golbat 20, Swinub 16, Jynx 10, Lairon 6 |
| `ice.deep` | `deep_rime` | the Deep Rime | 54-57 | Glalie 24, Piloswine 22, Sneasel 18, Jynx 14, Sealeo 12, Steelix 10 |

Proposed signatures (10.2 rule 2): SPHEAL / SEALEO wild on the frozen lakes (plan: the isles) and DELIBIRD wild (plan: the
disc's Shadow only). The all-386 plan (10.9) loses nothing; DEX may route these into `dex_*`.

**The legendary hook: LQ11's ICE VAULT** (section 8 / 9 #17 placed the Ice Vault "in Highmesa's cold caves, off R12"; R12 and
Highmesa are not built - **proposed**: the vault lies under the NORTHREACH's glacier instead, the same cold caves in spirit,
gate unchanged: after the credits + STRENGTH). THE DEEP RIME (`plus:ice_cave2`): a slick ice floor with walkways round it,
the Snagem VAULT DIGGERS' camp, and at the north wall THE ICE VAULT'S SEAL (trigger `ice.vault_seal`). LEGENDS' key pattern
(LegendKeys, r5): **KEY QUEST "The Rime Seal"** (`ice_key`, MAIN; gate: credits + badge 2 + the main quest done) gives the
**RIME KEY** (+ row **0x7E3B** = 0x7E30 + 11, LQ11's reserved row; KEY ITEMS pocket; `legendKey` declared in
`quests/ice_key.lua` until LQ11's own file exists - LQ11's round moves it there and adds locks / keep flags): OLD VIDAR
(lodge) -> VAULT DIGGER ORRIN in the Deep Rime (battle, Lv 55-56) -> his cache under a SNOW PILE (FIRE) -> VIDAR: the RIME KEY.
The seal: before the credits / badge 2 "It doesn't budge"; without the key "a keyhole cut into the ice" (`ice.vault_seen`);
with it "The RIME KEY turns..." (`ice.vault_found`, for LQ11's round, which builds the vault rooms and RIME's battle).

**For ROAD**: nothing in `plus/road/*` was edited; IceRegion wraps (from outside, guarded by the room id) RoadPatch.tick /
gateAt / lightAt / drawHud, RoadVista.build, RoadGate.build, RoadSky.draw, RoadNet.between, Weather.draw3d and adds
`RoadBiomeDecor.KITS.snow`. A road segment with only one place end (a `b = false` or a `terminal = true` flag in RoadNet /
RoadPatch) would make the `b = Agate` stand-in and three of the wraps unnecessary.

**Played in the real app** (launcher -> COLOSSEUM+ -> slot 3 CONTINUE on the **post-credits save** `legends1/out/slot_after_g6`
(credits flag 1144 set, gyms done); kit `ice1`, cache 71 then **72** (shared_cache72 copied in when STORY r59 bumped it
mid-round - no import, no IMPORT_LOCK); travel at SPEED 6, judged shots / frame times at SPEED 1; FIXTURES (logged): the
region's flags cleared at start, desert's `fixtureParty` (Feraligatr / Ampharos Lv 70 for the battles), a REPEL on the travel
legs, an AID warp to Agate's entry 1 at the start). Run `out/app_Q3.log`: the MAIL arrived (`ice.north`, + mail 0xF001) ->
HILDE on Agate's bridge -> the road opened -> Agate's map edge: FROSTLINE ROAD / OTHER ROADS / STAY -> the road (bike, forest,
the snowline toast) -> the TRUCK: the drift (no FIRE type: the loan GROWLITHE melted it) -> BRANN (MAX POTIONS) -> RIMEHOLD:
ESKA -> the REST HOUSE (rest + save) -> the glacier MOUTH -> the RIMEGLASS CAVERN: slides N E N W N to the gap -> the
STRAGGLER (battle won) -> the valve's ice wall (loan GROWLITHE) -> the VALVE (YES: the heat spring runs) -> the channel
(loan SWINUB froze it) -> THE DEEP RIME -> the SEAL without the key ("a keyhole cut into the ice", `vault_seen`) -> back up
(slides S E S) and out -> ESKA: quest DONE (NEVERMELTICE, FULL RESTORES). `app_K3.log` (from that save): VIDAR -> the cavern
again -> ORRIN (battle won) -> the cache (loan GROWLITHE) -> VIDAR: the RIME KEY (key quest DONE; `PlusItems.has(rime_key)`
true) ; `app_V5.log`: the SEAL WITH the key ("The RIME KEY turns...", `vault_found`). `app_M1.log`: ridden back south to
the Agate end (arrived in Agate) -> the edge -> OTHER ROADS -> FAST TRAVEL -> the map shows THE NORTHREACH's snowflake
above Agate -> picked -> landed at RIMEHOLD on foot. `app_S1.log`: the bike's views (forest, snowline, truck, lake, on the
ice, Rimefall, Rimehold, tarn, Hanging Falls, the mouth, the great glacier - 5 s full throttle into it: held at road z
17,390, no hand-off), night, a forced blizzard on the bike and on foot, and a WILD BATTLE in it that opened in permanent
HAIL (Weather1 kind 4, `why = "field"`); `app_A2.log`: the AURORA over the road north of Rimehold. Vanilla `colosseum_*.lua`
SHA-1 unchanged across every run; slot 3 restored after each.

**Frame times** (SPEED 1, 1,024 x 768, a FORCED full blizzard, `out/app_P_*.log`): MEDIUM - riding the snowfields 16.7 ms
mean (update 1.2, draw 6.5; worst 22 ms), on foot 16.7 ms; the same spot with the ice code OFF 17.3 ms (draw 4.2): the region
costs ~2.3 ms draw (2 mesh draws + the flakes + 3 screen layers). LOW + JIT off (the phone pass): 34.4 / 34.3 ms mean riding /
on foot, 33.7 ms with the code off (the LOW pass's 30 fps pacing; update 2.3 ms, draw 4.5-4.9 ms); worst frames (145-400 ms)
are the road's chunk streaming, present with the code off too.

**Gaps / next round**: the outpost's roofs carry no snow (the Realgam kit has no snowy variant; a roof-cap mesh or a kit
option); the disc's hex-crack hardpan texture still shows on every `flats` plaza and on steep crag faces (a per-segment detail
map or an original snow detail texture in TerrainTex would fix it - ROAD's file); the bag's KEY ITEMS list shows the RIME KEY
only past the disc's 12 keys (the harness shot stopped at row 3); the cavern rooms reuse LEGENDS' cold look (fine, but a
glacier-blue wall dress would set them apart); the vault itself, RIME and Regice are LQ11's round; DEX to route `ice.*`.
<!-- ice1 -->

---

<a id="16-gyms-badges-and-hms"></a>

### 15.24 ROAD round 9: the bike on every device, touch controls that step aside, the DRIVE freeze, Phenac's border sand (2026-12-17/18)

**Bike input (road/RideInput9, RoadPatch.readRide).** One read for every device: known pads (RT / LT analogue, RB / LB
digital fallback, stick + D-pad steer, A boost, X off, L3 horn, R3 tap recentre / hold look back, right stick orbit
that swings back after 1.6 s), pads SDL does not know (hat / axes 1-2, stick up = throttle, down = brake, LB / RB,
PadInput41's button names), keyboard (WASD / arrows, Shift, E / Enter, J L I K orbit, C recentre, V look back, H horn)
and touch (the field's stick: x steers, pushed up = throttle; BRAKE / BOOST / AUTO / HORN / OFF buttons, OFF only
when slow). Causes found: RT opened LINK (coordinator fix), LT opened QUICK CHAT online, RT / LT zoomed the field
camera (PadInput41.camera now stands aside while riding: `triggersOwned`), A / Enter went to the field's talk / item
press, generic pads were not read on the bike at all, stick clicks opened LINK / QUICK CHAT, the chase camera pulled
the orbit straight back, no touch input reached the bike. Riding keeps A / X / L3 / R3 / Enter / E / H / C / V / N /
J K L I from the field and online shortcuts (session wrap; ColoInput7's fieldFree is false while riding). With
FRONT r13's GameCube overlay on screen the bike's own buttons step aside (its virtual pad drives the bike).

**Touch controls follow the input mode (src/colosseum/ColoInput9).** "touch" | "pad" | "key", the last device (a pad
button / hat / stick or trigger past 0.5, a key, a real finger - not the mouse); `touchUi()` = draw touch controls
(phones start in touch; a desktop only after a real touch); `onChange(fn)`. Installed on the host by PadInput41.new.
Field's stick + bar tab, FieldEvents' A button, the bike's buttons and FRONT r13's overlay all ask it.

**The DRIVE freeze (Outskirt Stand -> Phenac, R1).** Measured DRIVE press -> first road frame, real app:

| Setting | before | after |
|---|---|---|
| MEDIUM, JIT on (first run, profiler on) | 4.48 s, one 4.0 s frame | 1.67 s (profiler on) |
| MEDIUM, JIT on (warm disk, no profiler) | 1.57 s, worst frame 1.10 s | 1.23 s, worst 0.23 s (the room-load frame) |
| LOW, JIT off | 12.6 s, worst frame 11.4 s (5.1 s of it disk) | 2.21 s, worst 0.36 s |

Riding R1 after: no frame over 100 ms (the only one logged is the harness's screenshot frame). Causes and fixes:
18 chunk grids built on the main thread by the roadside pieces' height lookups -> `TerrainCollision.fastSample`
(four node heights + the grid's own rock rule, bit-identical to the grid's sample) and the worker sends each chunk's
grid back (RoadWorker / RoadStream); the four terrain detail maps, the decal atlas and the biome noise generated on
the first road frame -> `TerrainTex.prewarm` (a love.thread at the + session's start); the disc piece cuts scanned
every triangle of their source room per piece and the 12 source rooms were re-parsed every visit (6 kept) ->
road/RoadLoad9 (island-indexed select, the cut bytes kept per session, 14 rooms kept on desktop); the whole enter in
ONE frame -> RoadPatch's STAGED enter (a coroutine resumed once a frame for ~45 ms, yielding at its stage marks,
between the roadside placements and between RoadMerge bakes; the fade held black with a progress bar and the road's
title; a room change mid-enter abandons it). Left: the road's base disc room load + PlusField's people / item boxes
(~0.2-0.3 s, one frame, behind the black) are the field's own room load.

**Phenac's border sand (RoadVista.clipBorder).** The destination room's WIDE parts (>= 2,000 u across: Phenac's
border sand floor and rock skirt, 3,400-3,700 u, reaching 1,500 u back over the road's land) are cut per triangle:
only triangles over the town itself (the narrow parts' box + 60 u, the town's side of the gate) stay; translucent
parts (a port's sea) are never cut. R1's Phenac end: 1,271 triangles cut.

Test: tests/colosseum_road9_test.lua (82 checks). Kit: scratch_claude/colosseum/road9 (parts_r9.lua: D / I / H / S / V / A).

## 16. Gyms, badges and HMs

> Written by COLOSSEUM+ round 7 (2026-12-16) from the user's request of the
> same day: eight gyms, each with at least three trainers and a leader of
> its own type, and eight field moves (HMs) that open the world badge by
> badge. Everything in the **Defaults** tables is a default the user can
> change; the real open questions are in 16.12. What round 7 built is in
> 16.11.

**Summary.** After the credits, Orre's trainers open the **Orre Gym
Circuit**: eight gyms in eight places, one element each, a leader and three
or more trainers per gym, a puzzle per gym. Each badge lets the player use one
field move outside battle; the **HM** itself (a reusable machine that
teaches the move) is the reward of a **main quest from an NPC** (user
decision 2026-12-16: leaders never give HMs; 16.3a). With the move known by a party
POKeMON, Wes can smash cracked rocks, push boulders, light black caves,
ride on water, climb stepped rock faces, clear fog, dive in deep water and
fly back to any place he has been. The HMs gate optional roads, stops,
caves and the later post-game chapters, never the original story.

<a id="161-defaults"></a>

### 16.1 Decisions taken and defaults

| # | Item | Default (in force until the user changes it) |
|---|---|---|
| **G1** | How many | **8 gyms = 8 badges = 8 HMs**, one HM per badge (user, 2026-12-16) |
| **G2** | Field use | needs **the badge AND a party POKeMON that knows the move** (user). The HM comes from its **NPC main quest** (16.3a; user decision 2026-12-16), opened by the same badge; HMs are **reusable**; HM moves follow the other games' forget rule (an HM move cannot be forgotten in the normal forget menu; the Move Deleter in Phenac removes it) |
| **G2a** | HM source | **an NPC main quest per HM** (user decision 2026-12-16), part of the COLOSSEUM+ main questline (JOURNAL tab MAIN). **User decision D-G6 (2026-12-16)**: a quest opens when Wes **arrives in its town or once that town's story events are done** (not with the badge); the badge still **allows** the field use; the quests of the post-credits gyms (5-8) appear only after the credits |
| **G9** | Art | the **ORRE LOOK** (user decision 2026-12-16, 15.9.2): gyms and HM areas are built on the disc's room kits, props, textures and models by reference; originals only where nothing fits, styled to match |
| **G11** | Rooms are assembled | each gym (exterior + interior) is a NEW layout assembled from disc pieces / textures / props by reference (`ground` + `ground.kit` textures + disc props), never a whole disc room reused (a stand-in only while building) |
| **G10** | Gyms are buildings | **walk-in buildings** (user, 2026-12-16): an exterior in its town you walk up to and enter by a door (the disc's door animation, sound and room change where a disc door fits), and an interior (one or more floors) with the trainers, the puzzle and the leader |
| **G3** | Prompt | facing an obstacle and pressing A asks first ("This rock looks breakable. Use ROCK SMASH?"); without the badge / a POKeMON knowing the move the line only describes the obstacle |
| **G4** | Animation | the POKeMON that uses the move steps out beside Wes (its disc model by reference, its own attack / special motion row), then an original effect (rock chips, a light burst, a dust ring) |
| **G5** | ROCK CLIMB, DEFOG | not in the disc's Gen 3 move table: added as **COLOSSEUM+ moves** (16.6), learnable only from their HMs, usable in + battles, and in link battles only when both sides run COLOSSEUM+ |
| **G6** | Timing | **user decision D-G1 (2026-12-16)**: gyms **1-4 open BEFORE the credits**, during the interludes (Pyrite I3, Outskirt Stand after Mt. Battle, The Under on arrival, Phenac before Realgam), gyms **5-8 after the credits** (16.12, 16.13) |
| **G7** | Rematches | every leader and gym trainer rematches daily once all 8 badges are held, with the existing rematch rule (`rematch = { daily, levels, max }`) |
| **G8** | Badges shown | the P*DA JOURNAL's **BADGES** tab (badge case + HM list), and the trainer card's badge row once the card's + seam exists |

**Lore (our words).** Orre has colosseums, not gyms. After Cipher's fall
the town's veteran trainers agree that Orre needs trainers who can stand up
for their own streets, and set up a **circuit of eight training gyms** in
places that already had a hall, a yard or a shed to spare. The badges are
the circuit's own; the HMs are old work machines (mining, salvage, survey)
kept by Orre's old hands; each trusts a badge holder with a machine only
after a job done for them (the HM quests, 16.3a). The eight leaders and the circuit's founder are
the **Nine Tournament Masters** of E12, so E12's tournament tiers and the
circuit share one cast. Five years later, in XD's time, the halls are
ordinary training halls and the circuit is a memory: nothing in XD has to
mention it.

<a id="162-the-eight-gyms"></a>

### 16.2 The eight gyms

**Round 9 (user decisions 2026-12-16)**: gym leaders KEEP DOUBLES; gym 2 keeps its playtested levels; gyms
are DIFFICULT and sit at the level the story party has when the gym opens (the gate points below, read off the
STORY rounds' checkpoints and 10.4's bands), the leader a bit above, every gym POKeMON with chosen moves (spread
moves, status, Protect beside Earthquake, Surf that spares the partner) and leaders' held items (`item` = a disc
item id: Sitrus / Lum Berry, Leftovers, Quick Claw, BrightPowder, Hard Stone, Spell Tag, Magnet; PlusBattle puts
it on the foe's party - the native battle reads few hold effects yet, so the levels and moves carry the
difficulty). Party at each gate: gym 1 (Pyrite Colosseum won, 1033) about Lv 29-33; gym 2 (the Mt. Battle
checkpoint, 1071) Lv 30-40; gym 3 (the Under labo, 1086, after Dakim's Lv 36-40) about Lv 38-42; gym 4 (1101,
after VENUS's Lv 44-45) about Lv 44-47. The table's level column is these values.

**Round 8 (D-G1)** (superseded by round 9 above): gyms 1-4 now sit in the journey, so their levels follow the story's party there
(Pyrite done: about Lv 30-35): gym 1 trainers 26-29 / ace 32 (built), gym 2 33-36 / 39, gym 3 40-43 / 46,
gym 4 45-48 / 51 (plans; the table's 50-62 values for gyms 1-4 are superseded). Gyms 5-8 keep the table.
Levels assume a party at the credits of about Lv 50-55; trainers' aces sit
2-3 levels under their leader's ace. Characters and battle models are disc
assets **by reference** (`char = <character row>`, `model = "pkx_<name>"`);
every name and line is original.

| # | Place (connection) | Type | Leader (original) | Trainers (>= 3) | Puzzle / theme | Badge | Field use it allows (HM from its quest, 16.3a) | Levels (trainers / leader ace) |
|---|---|---|---|---|---|---|---|---|
| 1 | **Pyrite Town**, the old ore-sorting hall behind the market (new door; + room) | **ROCK** | **Brant Holloway**, quarry foreman | 3 quarry hands | **round 9 redesign (user feedback: verticality, multi-step)**: a quarry rising in TIERS - loading floor (0), cutting tier (16 u), sorting floor (32 u). 1) two floor PRESSURE PLATES (one guarded) must both be down before the ore cart rolls off the stair; 2) the ORE HOIST (a lift) has no power until the brake LEVER on the cutting tier is thrown; 3) the hoist rides up to the sorting floor, whose barrier drops when the three hands are beaten; the cracked rock (ROCK SMASH) behind the leader leads to the quarry trail | **STRATA BADGE** | **ROCK SMASH** | 29-31 / leader 32-34 |
| 2 | **Outskirt Stand**, the railway yard beside the diner (new gate) | **STEEL** | **Hollis Varga**, retired engine driver | 3 yard workers | **round 9 redesign**: a rail yard on three heights. 1) stairs up to the WEST CATWALK (24 u), its worker, LEVER 1 turns TURNTABLE 1 below; 2) stairs up to the EAST BALCONY over tier 1, its worker, a PRESSURE PLATE turns TURNTABLE 2 and lights the balcony lamp; 3) LEVER 3 turns TURNTABLE 3 *and* re-locks turntable 2 behind (throw it again to get back); 4) the leader's TURNTABLE STAGE (32 u) is reached only by the FREIGHT LIFT (A on the lift; a call lever below); after the badge a STRENGTH boulder opens the spur | **RIVET BADGE** | **STRENGTH** | 28-31 / leader 31-34 (playtested, kept) |
| 3 | **The Under**, the closed subway terminus (new door) | **GHOST** | **Odile Marsh**, a lamplighter | 3 (one hidden per dark aisle) | **round 9 redesign**: LIGHT ROUTING in a dark platform hall. 1) three PRESSURE PLATES hidden in the dark (two trainers wait beside them) each light their aisle's lamp (a pool in the darkness); 2) the grille at the GALLERY stair (20 u) rises only when all three lamps burn; 3) on the gallery the third trainer, and the leader's barrier drops / the dais lamp lights when all three are beaten; FLASH (badge 3) lights the whole hall on a revisit | **LANTERN BADGE** | **FLASH** | 39-42 / leader 42-45 |
| 4 | **Phenac City**, the Waterworks' upper pump hall (after I2) | **ELECTRIC** | **Ilka** (I2's engineer) | 3 technicians | **round 9 redesign**: POWER ROUTING on two heights. 1) JUNCTION BOX 1 opens sluice 1 into tier 1; 2) JUNCTION BOX 2 powers the SERVICE LIFT up to the PUMP GANTRY (24 u) over the old reservoir; 3) on the gantry JUNCTION BOX 3 opens the sluice at the foot of the gantry stair down into tier 3; the leader's barrier drops when the three technicians are beaten; the reservoir is a SURF shortcut on a revisit | **CURRENT BADGE** | **SURF** | 44-47 / leader 47-50 |
| 5 | **Sunscar Caldera** rim, the geologists' Ember Station (E4, R10) | **FIRE** | **Tamar Ashby**, volcanologist | 3 surveyors | vents on a timer (E4's lava timing) and Strength boulders to cap them; uses HMs 1-2 | **CINDER BADGE** | **ROCK CLIMB** | 62-65 / 68 |
| 6 | **Mt. Battle** side trail, the Windward Gym (I5's trails) | **FLYING** | **Wren Adair**, Old Tobin's grand-niece | 3 sky trainers | wind fans push Wes along a cliff walk; fog banks that only clear when a fan is switched off | **GALE BADGE** | **DEFOG** | 65-68 / 71 |
| 7 | **Saltwind Cove**, the hamlet's ice house (E5) | **ICE** | **Maren Tull**, ice-house keeper | 3 fishers | sliding ice floors (slide until a wall); a sea pool to cross with SURF | **FLOE BADGE** | **DIVE** | 68-71 / 74 |
| 8 | **Highmesa** plateau, the elders' wind arena (E6) | **DRAGON** | **Elder Sayre**, youngest of the Three Elders of the Wind | 4 nomad trainers | the arena is three mesa tiers: ROCK CLIMB faces, a fog tier (DEFOG), a Strength bridge | **CREST BADGE** | **FLY** | 71-75 / 78 |

* **Puzzle engine (round 9)**: raised `levels`, `ramps` (drawn as stairs), lifts (`lift`: A on the platform rides it;
  `power` = a condition), pressure plates (`switch` with `step = true`: Wes's feet press them; `flag` latches),
  levers / plates that act on lists (`turns` turntables, `toggles` gates, `lifts`, `lights` lamps and dark-room
  pools), turntables (`turn`), lantern pools in dark rooms (`dark.pools`, `off` = lit later), gates on compound
  conditions. See 16.14.
* **Buildings (G10, ORRE LOOK)** - exterior placement / interior kit (disc
  rooms and props by reference unless marked original):
  1. Pyrite: a door on the east side of the plaza (round 7: a + door with an
     original sign; next: a disc shed facade / door prop with its own
     animation and sound) -> a NEW interior (round 7): its own hall plan
     (300 x 540 u: lobby with Mara and the HM tutor, three barrier rows with
     a quarry hand each, the sorting floor for the leader, a side passage
     with the cracked rock to the quarry trail), disc crates as decor,
     disc characters / battle models; its floor / walls are still flat
     Orre-palette colours (the disc-texture dressing exists but is off until
     each surface has a curated texture, 16.11).
  2. Outskirt Stand: the rail yard behind the diner -> the **garage kit
     (`D1_garage_*`)** with rail-spur barriers.
  3. The Under: a closed subway door -> the **Under's corridor / subway
     kit**, lights off (lantern pools).
  4. Phenac: the Waterworks' upper hall door -> **Under corridors + Phenac
     water material** (section 9's Waterworks kit).
  5. Sunscar Caldera rim: a station door -> the **crater / magma kit**
     (`D2_crater_colo`, `D2_magma_*`).
  6. Mt. Battle side trail: a lodge door -> the **valley kit
     (`D2_valley_*`)**.
  7. Saltwind Cove: the ice house -> **lab cold rooms (`D1_labo_*`)** with
     Phenac water; original ice only where nothing fits.
  8. Highmesa: the elders' arena -> the **Realgam dome / tower kit
     (`D4_dome_*`, `D4_tower_*`)** on three tiers.
* **Types**: rock, steel, ghost, electric, fire, flying, ice, dragon - none
  is a disc leader's theme (the disc's admins and masters lean on water /
  grass, ground, normal, psychic and fighting), and dark is left out so
  "dark" stays Cipher's and the Shadows' word.
* **Opening points (round 8, D-G1; disc story flags read only - the story POINT stops at 1002 in a
  played save, so + content gates on flags, `PlusCond`)**: gym 1 = Pyrite visited + flag 1033 (the
  Pyrite Colosseum won); gym 2 = badge 1 + flag 1071 (Mt. Battle reached); gym 3 = badge 2 + The Under
  visited (flag 1086); gym 4 = badge 3 + flag 1101 (the Under's lab chain; before Realgam, 1117);
  gyms 5-8 = `credits = true` (flag 1144) + their chapter. The flags were read off played story
  checkpoints (the order Pyrite 1017-1049, Agate 1056-1070, Mt. Battle 1071-1075, The Under 1086-1104).
* **Order** (round 7 text, gyms 5-8): gym N opens once badge N-1 is held and its place is reachable
  (its chapter gate below). Gyms 1-4 open with E1; 5 with E4; 6 any time
  after badge 5; 7 with E5; 8 with E6.
* **Teams** (examples; balancing in P11): 1 Nosepass, Sudowoodo, Shuckle,
  Golem; 2 Magneton, Forretress, Skarmory, Steelix; 3 Sableye, Banette,
  Dusclops, Gengar; 4 Electrode, Lanturn, Ampharos, Manectric; 5 Torkoal,
  Magcargo, Ninetales, Camerupt, Houndoom; 6 Pelipper, Xatu, Swellow,
  Crobat, Fearow; 7 Glalie, Dewgong, Cloyster, Jynx, Walrein; 8 Kingdra,
  Flygon, Altaria, Salamence, Dragonite. Species come from section 10's
  groups; the leader's six are the ones the dex can already give the
  player by that chapter, so nothing new needs a method.
* **Rewards**: badge, HM, prize money (the + prize rule), a TM-class item
  where the disc has one by id.

<a id="163-hm-order-and-world-gating"></a>

### 16.3 HM order and what each one opens

| HM | Badge | Field use | Opens (roads 15.3, areas section 9, chapters 3.3) |
|---|---|---|---|
| **ROCK SMASH** (move 249) | 1 | breaks a **small cracked rock** (knee high); it may drop an item or start a wild battle; the rock is back on the next room load | gym 1's back passage to the quarry trail; R1's Rock Vault approach (E7); R4's Rustgate side tunnel (I3 revisit, a hidden cell); R9's canyon slot cave; item rocks in every cave |
| **STRENGTH** (move 70) | 2 | pushes a **boulder** one cell (24 u) per push; boulders block, fill holes and press **switches**; positions reset on room reload unless the puzzle is solved | R3's train wreck third car; the Rustgate Deep Lab doors (E7, Registeel); the Golem Vaults' glyph rooms (E7); gym 5 |
| **FLASH** (move 148) | 3 | a **pitch-black cave** shows only a small circle around Wes; FLASH widens it to the whole room until he leaves | R4's Old Well cave (lower floor); the Rock Vault (E7); Rustgate's dark shafts; R9's slot cave back rooms |
| **SURF** (move 57) | 4 | ride a POKeMON on **water** (the obstacle kind `water`), with water encounters (shore and lake tables) | R4's Old Well oasis lake and its island stop; the Waterworks reservoir (I2 revisit); R11's lagoon; Saltwind Isles (E5); the Under's flooded B4 (I7 revisit) |
| **ROCK CLIMB** (+ move) | 5 | climb a **stepped rock face** (light ledges over dark risers, handholds) up or down | Sunscar Caldera's inner walls (E4); R12 Highmesa Climb shortcuts; R5's climbers' hut ledge; Mt. Battle's side-trail vista (I5 revisit); Watchtower Mesa's summit (E8) |
| **DEFOG** (+ move) | 6 | clears a **fog room** (visibility near zero) until Wes leaves | Highmesa Spire's fog floors (E6); Starfall Basin's dust bowl (E8); R13's fog nights; gym 6 |
| **DIVE** (move 291) | 7 | dives in **darker-blue deep water** (the kind `deep`) to an underwater + room; surfacing returns to the same patch | Saltwind Deep (E5); the Old Well's deep spring (R4, a Light trail hint); the Waterworks' flooded B3; Saltwind Isles' kelp beds |
| **FLY** (move 19) | 8 | opens the world map **from anywhere outdoors** (towns' outdoor rooms, road segments on foot, + outdoor areas) and flies to **visited** places (RoadNet's visited list, 15.7) | every visited town; road stops with a camp (a later step); never into a cave or an interior |

* Before the circuit (the main story and the interludes) these obstacles
  already stand in + areas as **visible promises**: a cracked rock in front
  of a cave in R4, a black side tunnel in Rustgate. The player comes back
  later, as in the other games. No main-story path and no interlude main
  quest ever needs an HM.
* **Road stops**: the 15.3 POI table gains an `hm` column in the data
  (`stops[i].needs = "rock_smash"` etc.): a stop whose way in is gated shows
  its obstacle from the bike and its banner names the field move.

<a id="163a-hm-quests"></a>

### 16.3a The HM quests (user decision 2026-12-16)

Leaders give badges only. Each HM is the reward of a **main quest** from an
original NPC (JOURNAL tab MAIN, `type = "main"`, offered when the badge is
won: `offer = { flag = "hm.badge_<n>" }`). The giver teaches the move at
once if wanted; afterwards the HM TUTOR in any gym lobby re-teaches it.

| HM | Quest (original) | Giver, where | Opens | Steps | Reward |
|---|---|---|---|---|---|
| ROCK SMASH | **The Quarry Machine** (`hm_rock_smash`, built) | **Mara Quill** (I3's retired miner), gym 1's corridor | badge 1 | talk to Mara -> find her machine case on the hall floor -> bring it back | HM ROCK SMASH (+ teach now) |
| STRENGTH | **Off the Rails** | **Old Hennick** (I7), the Stand's rail yard | badge 2 | fetch three track bolts from the yard's sheds, beat the scrap thief, re-rail the handcar | HM STRENGTH |
| FLASH | **Lamps of the Under** | a lamplighter's apprentice, the Under's market | badge 3 | relight four dead lamps, find the stolen lamp oil (a peon's stash) | HM FLASH |
| SURF | **The Last Ferry** | **Ilka's brother** (SQ13), the Waterworks dock | badge 4 | find the ferry POKeMON's whistle, open the reservoir gate, one ride together | HM SURF |
| ROCK CLIMB | **Survey Lines** | a Caldera geologist, Ember Station | badge 5 | carry survey stakes to three marked ledges, photograph the vent field | HM ROCK CLIMB |
| DEFOG | **Clear Skies** | **Old Tobin** (I5), his lookout on R5 | badge 6 | track a fog-bound Swablu flock, return the lost bell | HM DEFOG |
| DIVE | **The Sunken Net** | a Saltwind diver, the Cove's jetty | badge 7 | recover three net pieces from the shallows, beat the net thieves, one guided dive | HM DIVE |
| FLY | **Wings over Orre** | **Sable** (I6), the Mesa observatory road | badge 8 | deliver three relay letters (Agate, Pyrite, Phenac) by road | HM FLY |

Journal: each HM quest is a MAIN entry with its steps (step flags in the
quest's namespace), giver and place; "NEW" the moment its badge is won,
"NOT YET (needs badge N)" before. The world-gating map (16.3) is unchanged:
what an HM opens still depends on its badge; the quest is the way to the
machine.

<a id="164-obstacle-art"></a>

### 16.4 Field obstacles: art direction (ORRE LOOK, 15.9.2)

Obstacles use the disc's own props by reference where one fits (crates,
rocks, the disc's water material); the ones the disc lacks (a cracked rock,
a STRENGTH boulder, a switch plate, a stepped climb face) are original
geometry built from code in Orre's palette and wear, matched to the room
kit they stand in. Each must read at a glance from the field camera. (Round
7's models use the colours below; a texture pass from disc rock textures is
a follow-up.)

| Kind | Look | Size (Wes = 17.5 u) | Colours (15.9.2 family) |
|---|---|---|---|
| `crack` (ROCK SMASH) | a chamfered red-rock lump with **pale crack lines** in a Y and darker crack shadows; small chips at its foot | ~14 u high, radius ~10 | rock #B2603E, cracks #E8C9A0, shadow #6E3826 |
| `boulder` (STRENGTH) | a round grey granite boulder, a little taller than Wes's waist, a lichen fleck | ~18 u high, radius 11 | #8E7F72, lichen #9C9A5A |
| `switch` | a square stone plate with an inset ring; the ring **glows** (accent) when pressed | 24 u cell, 2 u high | stone #CDBB9B, ring #4FA3C8 / lit #9FE6FF |
| `gate` / `bars` | a stone slab or iron bars across a gap; sinks into the floor when opened | a gap's width, 22 u | stone #C9A47C, bars #5A6470 |
| `climb` (ROCK CLIMB) | a strata wall with **carved steps**: light ledges #D9B98A over dark risers #8E4A33, round handholds | wall height + steps 6 u | |
| `water` (SURF) | calm water, the port's water material where it exists, else #3E8FA0 -> #9FD3D0 shallows | | |
| `deep` (DIVE) | the same water a clear step **darker blue** (#1F4E7A centre, #2E6FA0 rim), a slow ripple ring | patch radius 24-60 u | |
| `fog` (DEFOG) | screen-space fog layers in pale #D9D2C4 that leave ~30 u of sight; DEFOG rolls them away over 1.5 s | room-wide | |
| `dark` (FLASH) | the room drawn black except a soft circle of ~36 u around Wes; FLASH opens it to ~260 u (the whole small cave) | room-wide | |

Effects: rock chips + dust ring (smash), a ground scrape (push), a white
light pulse (Flash), a wind swirl (Defog), a splash ring (Surf / Dive), a
lift-off gust (Fly). All are original particles.

<a id="164a-interiors"></a>

### 16.4a The game's interior convention (user observation, 2026-12-16) - a RULE for every + interior

The disc's interiors (Pyrite police station, Phenac's houses, the Outskirt Stand diner, the Under's houses; checked
in round 9 with the field's own camera: yaw 0, pitch 0.85, distance 80) are framed from the **south**: the camera looks
north over the room, and the **south side is not a full wall**. What the disc does, and what every COLOSSEUM+ interior
(gyms, HM rooms, caves, buildings) now follows:

* **the south wall is cut low** - only its foot stands (about 9 u of a 30-34 u room), so it never hides the room;
  east, west and north walls keep their full height;
* **the way in and out is an open DOORWAY in that low south wall** (no door panel inside), with a short **porch**
  of floor running south through it **into darkness** (the floor darkens strip by strip; beyond it the room's clear
  colour is near black);
* the **exit trigger** stands on the porch (the + door with no `look`), and Wes enters facing north just inside;
* outdoor rooms (`canyon`: oases, the field-move canyon, the fog flats) keep their walls.

Data: `ground.south = { h = 9, gaps = { { x0, x1 } }, porch = 28 }` (`hm/HmGround.south`, `HmDress.build`): the
collision keeps the low wall's pieces and opens the doorways onto the porch. Applied in round 9 to gym 1, gym 2, gym 3,
gym 4 and the dark test cave.

<a id="165-data-formats"></a>

### 16.5 Data formats (src/colosseum/plus/data)

* **`hm/hms.lua`** (kind `hms`): the eight field moves in badge order:
  `{ id, move = <disc move id> | "plus:<id>", badge = n, title = "text key",
  obstacle = "<kind>", prompt / no_badge / no_mon / used = "text keys",
  learn = { types = { ... } } }`. `learn` is the fallback learnability
  rule (16.6).
* **`gyms/<id>.lua`** (kind `gym`): `{ id, order, title, type, place =
  "<disc room>", room = "plus:<id>", gate = cond, badge = { id, name, color
  }, hm = "<hm id>", leader = "<ns>.<trainer>", trainers = { refs },
  levels = { min, max } }`; the trainers themselves are ordinary
  `trainers` records (with `rematch`), the hall is an ordinary + room.
* **`moves/plus_moves.lua`** (kind `moves`, planned for G-R3): + moves
  with original data: `{ id = "rock_climb", type = "NORMAL", power = 90,
  acc = 85, pp = 20, effect = "confuse", chance = 20, contact = true, anim =
  <disc move id whose sequence it borrows> }`, `defog`: FLYING, status,
  evasion -1 on the target, clears Spikes / Reflect / Light Screen / Safeguard /
  Mist on the target's side.
* **Obstacles in room files**: a room or overlay lists `obstacles = { { id,
  kind = "crack" | "boulder" | "switch" | "gate" | "climb" | "water" |
  "deep", x, y, z, f?, w?, d?, item = id?, wild = "ns.table"?, opens =
  "<gate id>"?, flag = "ns.name"?, to = { room, entry }?, when = cond? } }`
  and room-wide kinds as keys: `dark = { radius }`, `fog = { density }`.
  A `gate` with `when` opens on a + flag (gym barriers); a `switch` with
  `opens` opens a gate while pressed (or for good with `flag`).
* **Original geometry rooms**: a + room may carry `ground = { kind =
  "hall" | "canyon" | "cave", w, d, walls = { boxes }, floor colour }`: the
  room's mesh and collision are then ORIGINAL (built from boxes in the
  15.9.2 palette by `hm/HmGround`), and its base disc room is only the
  field's setup (as the road rooms).
* **Editor**: layer **8 OBSTACLE** in `PlusEditor` (key 8, pad X cycles
  layers): N places an obstacle at Wes, P (pad L3) cycles its kind, [ ] its
  width (gate / climb) or radius (water / deep); item, target gate and flag
  are edited in the file for now; export writes `obstacles` with every
  other key kept.

<a id="166-moves-and-learning"></a>

### 16.6 Moves, teaching, forgetting

* **Learnability (round 8, user decision D-G2)**: the TM / HM compatibility of the **other POKeMON games
  imported in this launcher** (their own caches' `pokemon.lua` `tmhm` lists - Gen 3 / 4 / 5 - read at
  run time, kept in memory only, never copied into the repo or the + save; `hm/HmCompat`): species by
  name, moves by number / name, the union of every imported game that has the move as a machine; a
  move none of them has as a machine (ROCK CLIMB / DEFOG with only Gen 3 games) uses the derived rule
  below; a species no imported game covers uses the type rule (`learn.types`). The text below (the
  disc's own rows) is the round-7 plan, superseded.
* **Learnability (round 7 plan).** The disc's species rows carry the Gen 3 TM / HM
  compatibility; COLOSSEUM+ reads it at import (a `PlusImport` piece, like
  the catch rates) for the six disc HM moves. ROCK CLIMB and DEFOG (not on
  the disc) use + rules: ROCK CLIMB = any POKeMON that can learn STRENGTH
  or ROCK SMASH and is not FLYING-only; DEFOG = any that can learn FLY or
  is FLYING. Until the import piece exists the **fallback rule** of
  `hms.lua` (`learn.types`, an original type list per HM) decides.
* **Teaching (round 8, user feedback)**: HMs are bag items (HM01..HM08, 16.13); USE one on a
  party POKeMON. (Round 7's leader offer and gym-lobby HM tutor are gone.) A party
  with a free move slot learns it; with four moves the game's
  forget-a-move flow runs (original lines in + text), and an HM move can
  never be the one forgotten there.
* **Forgetting**: the Move Deleter (an original NPC in Phenac) removes any
  move, HM moves included.
* **+ moves in battle** (G-R3): + moves get ids above the disc table
  (`PLUS_MOVE_BASE = 0x200`) and are injected into the in-memory move table
  for the length of a + run, as PlusBattle injects its synthetic rows; their
  names come from + text; the animation is a disc move sequence by
  reference (ROCK CLIMB -> the sequence of a charging contact move such as
  TAKE DOWN; DEFOG -> WHIRLWIND's). The battle hello of a link battle carries
  a `plusMoves` capability; a + move against a vanilla / Gen 3 peer is sent
  as its stand-in (ROCK CLIMB -> STRENGTH, DEFOG -> WHIRLWIND) and restored
  from the sender's ledger when the POKeMON comes back (the Light ledger's
  mechanism, 7.8).

<a id="167-save"></a>

### 16.7 Save data

All in the + state (`plus_state.lua`), no new file:

* badges: + flags `hm.badge_<n>` (n = 1..8), each with the day it was won
  (`hm.badge_<n>_day`);
* HMs owned: + flags `hm.has_<id>`;
* gym trainers: their own namespace (`gym1.beat_<trainer>`, wins,
  rematches: the existing trainer rule);
* puzzles: room-local and reset on reload (boulders, smashed rocks), except
  a solved puzzle whose obstacle names a `flag` (a + flag of its quest);
* FLASH / DEFOG last until Wes leaves the room (not saved);
* FLY uses the road's `visited` list (15.7); nothing new.

<a id="168-link-coop-runmodes"></a>

### 16.8 Link, co-op, Nuzlocke, randomizer

* **Link battles**: gym teams never travel. HM moves are ordinary Gen 3
  moves on the wire; ROCK CLIMB / DEFOG as 16.6.
* **Co-op worlds** (online field sessions): obstacles belong to each
  player's own save; in the host's world the host's obstacle state is
  shown to partners (smashed rocks and pushed boulders are host events),
  and a partner can use a field move only on its own save's rooms. Gym
  trainers can be fought as co-op battles; a **leader battle is always
  solo** (the badge is one player's).
* **Nuzlocke**: a gym is a trainer area (no encounter); a wild battle from
  a smashed rock or a SURF / DIVE table counts as that room's encounter; a
  fainted (dead) POKeMON may still use a field move it knows (the classic
  "HM friend" allowance), switchable in the run's options.
* **Randomizer**: gym trainers keep their gym's type (a type-filtered
  shuffle); obstacles, HMs and badge order are never randomized; a
  randomized species learns HMs by the fallback rule.

<a id="169-input"></a>

### 16.9 Input

Field use is the A press already used for talking (keyboard Enter / Space /
Z, pad A, touch A): the obstacle in front of Wes asks its question with the
game's YES / NO. A STRENGTH boulder, once STRENGTH is in use, is pushed by A
again or by walking into it for 0.35 s. FLASH and DEFOG ask on entering the
room (and again with A when nothing is in front of Wes). FLY: START menu ->
FLY (keyboard F) outdoors once badge 8 is held.

<a id="1610-build-plan"></a>

### 16.10 Phased build plan

| Round | Builds |
|---|---|
| **G-R1** (COLOSSEUM+ round 7) | this section; the framework: badges, HM state, teach / forget, the field-move prompt, the obstacle system (`hm/`, in original AND disc-kit rooms), editor layer 8; ROCK SMASH, STRENGTH (boulder onto a switch), FLASH; gym 1 on the Pyrite cave kit (3 trainers + leader, badge) and its HM quest (Mara Quill), the cracked rock behind it |
| G-R1b (next) | gym 1's exterior as a real disc door (animation + sound) in Pyrite; the test canyon onto a disc kit; obstacle textures from disc rock textures; the first oasis (15.13) |
| G-R2 | SURF + DIVE (riding model, water surfaces, water encounters, underwater rooms); the HM compatibility import piece; the forget rule wrapped into the disc's forget menus; gyms 2-3 |
| G-R3 | ROCK CLIMB + DEFOG field use; + moves in battle (move table injection, effects, borrowed sequences, link capability); gyms 4-5 |
| G-R4 | FLY (map from anywhere outdoors, Fly targets); gyms 6-8; rematches after 8 badges; trainer card badge row |
| G-R5 | obstacles placed through the road network and the areas as their content lands (OR-R7 / R8, P8); Nuzlocke / randomizer / co-op hooks; balance with P11 |

Cost: about **5-7 agent rounds**, inside agent B's line beside OR-R7.

<a id="1611-round-7"></a>

### 16.11 Round 7 (G-R1): what exists

Built in `src/colosseum/plus/hm/` (new) and the + files only; no shared
file was touched (no new "-- plus" hook lines).

| Piece | Where | What it does |
|---|---|---|
| Badges, HMs, field-use rule | `hm/HmCore.lua` | + flags `hm.badge_<n>` (+ the day) / `hm.has_<id>`; field use = the HM's badge AND a party POKeMON (not fainted, unless the run allows it) that knows the move; learnability = the disc compatibility when given, else `learn.types`; teach / replace (an HM move is never the one forgotten) / delete (the Move Deleter rule) |
| Teaching | `hm/HmTeach.lua` + `p.teachHm` | pick a party POKeMON (YES / NO box as a list, CANCEL last), "can't learn" / "already knows", a free slot, or the forget flow with the HM lock; capped at 8 rounds |
| Script api | `PlusScript` | `p.hasBadge / p.badges / p.giveBadge / p.hasHm / p.giveHm / p.teachHm`; `p.yesno` / `p.ask` take line variables |
| Obstacles | `hm/HmObstacles.lua` (PlusField calls it per frame and first on A) | `crack` (ROCK SMASH; item / wild battle), `boulder` (STRENGTH: A or walking into it 0.35 s pushes it one 24 u cell, square collider), `switch` (a boulder on it opens its gate; `flag` latches it), `gate` (open by its `when` or its switch; sinks), `climb` / `water` / `deep` (their HM's line and badge for now), `sign`; room-wide `dark` (FLASH). Prompts are + scripts with the game's message box and YES / NO; obstacle state resets on a room load |
| Animation | `hm/HmAnim.lua` | the party POKeMON's own disc model by reference steps out beside Wes and plays its ATTACK / SPECIAL motion row; original rock chips + dust ring, push dust, FLASH light pulse |
| ORRE LOOK kit (built, **off in the data**) | `hm/HmKit.lua` | `ground.kit = { room, also?, floor? / wall? pins }`: a disc room's floor-like / wall-like textures (from its own model's normals, sizes and UV spans) read from the player's cache by name and mapped onto the new room's floor / walls (per quad onto the texture's used rectangle). Played: Pyrite's cave rooms use **atlas** textures, and the automatic pick tiled a whole atlas (garbled floor, shots kept in the round kit), so the data leaves `kit` off; next: a curated texture per surface (an editor KIT picker that shows the room's textures and pins one per surface) |
| Disc-room obstacles | `HmGround.proxy` | in a room on disc geometry, the room's own collision plus the obstacles' colliders; a disc kit's own doors open as Wes comes near (`kitDoors`, the prop's open clip, its collision hidden, no disc flag) |
| Trainers walk up | `PlusField.updateSight` | a + trainer who spots Wes walks up to him (Wes held) before the trainer flow, as in the games |
| HM quest | `quests/hm_rock_smash.lua` + text | MARA QUILL's main quest "The Quarry Machine": talk -> the case on the sorting floor -> back -> HM ROCK SMASH (+ teach now); the leader gives only the badge |
| Original rooms | `hm/HmGround.lua` (PlusBoot ticks it) | `ground = { kind, bounds, walls, plates }`: floor tiles + strata walls built from boxes (15.9.2 palette), a FieldCollision-shaped collision with dynamic obstacle colliders, a light record per kind (canyon = the real-clock day set), the draw with the darkness drawn into the 3D canvas under the message box |
| Obstacle models | `hm/HmModels.lua` | crack / boulder / switch (lit) / gate / climb / sign / water / deep built from code, wrapped as field actor models |
| Data formats | `PlusContent` | kinds `hms`, `gym`; `obstacles` as an entity list (validated, merged by id, editor diff); `ground`, `dark`; cross checks (gates, wild tables, a gym's room / HM / >= 3 trainers) |
| Editor | `PlusEditor` layer 8 OBSTACLE | 16.5 |
| Journal | `PlusJournal` BADGES tab | the badge case (gym badge names) and the eight HMs (owned, who can use it, which badge it needs) |
| Data | `data/hm/hms.lua`, `text/en/hm.lua`, `quests/hm.lua` (HM tutor), `encounters/hm.lua`, `rooms/hm_lab.lua` + `hm_cave.lua` (test canyon / dark cave), gym 1: `gyms/gym1.lua`, `rooms/gym1_hall.lua`, `trainers/gym1.lua`, `quests/gym1.lua`, `text/en/gym1.lua`, `overlays/M2_out.lua` (the door + sign in Pyrite, behind `hm.circuit_open`) | |

Real-app proof (COLOSSEUM+ slot 3, story 997, so the circuit flag, badges
and a Lv 72 party are test FIXTURES set by the harness): see the round's
report for the screenshots. Gaps: SURF / DIVE / ROCK CLIMB / DEFOG / FLY
field use (G-R2..R4); the disc's TM / HM compatibility import piece; the
forget rule inside the disc's own level-up forget menu; obstacles in disc
rooms block with actor cylinders only (no gates there), and FLASH darkness
is drawn only in original-geometry rooms; the E1 script that sets
`hm.circuit_open` (until then only a fixture opens the gym door).

<a id="1612-decisions-needed"></a>

### 16.12 DECISIONS NEEDED FROM THE USER - ANSWERED by the user, 2026-12-16

| # | Question | User decision (2026-12-16) | Built (round 8) |
|---|---|---|---|
| **D-G1** | When does the circuit open? | **Gyms 1-4 BEFORE the credits** (during the interludes), **gyms 5-8 after the credits** | gym 1 opens on Pyrite visited + flag 1033 (`PlusCond`), levels 29-34 (round 9: gyms at the story party's level, leaders in doubles, user decision 2026-12-16); gates of 2-4 / 5-8 written in 16.2 |
| **D-G2** | Who can learn an HM? | **The TM / HM compatibility read at run time from the OTHER POKeMON games imported in this launcher** (Gen 3 / 4 / 5 caches; never copied into the repo); the type rule when no imported game covers the species | `hm/HmCompat` (16.6) through `HmCore.canLearn` / HM teaching |
| **D-G3** | Gym line-up | **The 8 types / places / leaders stay** (16.2) | unchanged |
| **D-G4** | Badge obedience | **YES**: level caps per badge count and disobedience in battle, as the other games | `PlusObey` (16.13) |
| **D-G5** | FLY targets | **Towns AND camps** | planned (G-R4) |
| **D-G6** | HM quest gate | **A quest opens when Wes arrives in its town or after that town's story events; the 4 quests of the post-credits gyms appear only after the credits** | ROCK SMASH quest: Pyrite visited + flag 1033; the badge still allows the field use |
| **D-G7** | HM quest givers | **Reuse MOST of the original game's characters** (disc NPC models / characters by reference) for + quest givers / NPCs; new faces only where needed | every + NPC uses a disc character row (`char`); new names only |

<a id="1613-round-8"></a>

### 16.13 Round 8 (G-R1b / G-R2 start): what exists

| Piece | Where | What it does |
|---|---|---|
| Curated ORRE LOOK | `hm/HmDress.lua`, `ground.dress` | per surface (floor, wall, band, trim, plate) ONE sub-texture of a disc room's atlas, by reference: `{ room, mat, px = { x, y, w, h } texels, tile, h? }`. Colosseum's rooms sample one packed 1024 x 1024 atlas each - round 7's automatic pick tiled a whole atlas (the garbled hall). Faces are cut into tiles that each show the rectangle once (partial tiles show a partial rectangle; half-texel inset, clamp) |
| KIT picker | `PlusKitPicker.lua` (editor K / pad LB+X) | per surface: the disc room (R), its material (M), the rectangle (arrows / Ctrl+arrows / mouse drag on the atlas preview), SNAP to an island (U: the UV box a group of the disc model's own triangles uses = exactly a sub-texture the game shows), tile size; Enter applies live (`HmGround.rebuild`), the editor's export writes `ground.dress` |
| Gym 1 dressed | `rooms/gym1_hall.lua` | Pyrite police station's atlas: rusty diamond-plate floor, green riveted wall panels, the rusty rail strip (baseboard / wall tops), a rust plate dais |
| The game's door | `hm/HmDoor.lua`, door `look` | a + door can stand a disc room's own door panel (prop set, by reference) anywhere, turned about its own centre; Wes coming near plays its open clip and the door sound 0x44 (PropAnim's id), walking away the close clip; the warp is the field's own room change. Pyrite: the ore tower on the plaza's east side, M2_out's set-3 door panel |
| Conditions | `PlusCond.lua` | `all` / `any` / `credits` / `visited` / `badges` / `discFlag` beside `flag` / `story`, validated, with reasons for the journal / editor |
| HM compatibility | `hm/HmCompat.lua` | D-G2 (16.6) |
| Obedience | `PlusObey.lua` | D-G4: caps by badges held (0: 30, 1: 35, 2: 40, 3: 45, 4: 55, 5: 65, 6: 75, 7: 85, 8: any); OUTSIDERS (another trainer's id, traded) as the other games (`obey = "all"` in `hm/hms.lua` for every non-Shadow POKeMON); the Gen 3 roll (obey / another move with the disc's own "selfishly used" line / a nap / hurting itself / loafing, original lines in the battle's text table only); Shadow POKeMON keep Hyper Mode's own disobedience |
| SURF / DIVE | `hm/HmSurf.lua` + `HmObstacles` | pools (`water`) block on foot; A -> "Use SURF?" -> the POKeMON that knows it rides under Wes (its disc model by reference); landing when he leaves every pool; the pool's `wild` table rolls per distance; a `deep` patch + A while surfing -> "Use DIVE?" -> its `to` room (an underwater + room), its `surface` door brings him back riding. Water wears Phenac's own ripple material (`HmModels.WATER_SKIN`) |
| First OASIS | `rooms/oasis_r2.lua`, `oasis_r2_deep.lua`, `encounters/`, `quests/`, `text/en/oasis_r2.lua`, R2's `wash_oasis` stop + door | 15.13's wash-bend oasis: a new layout dressed with Pyrite's dirt / canyon rock, Phenac's water, a pool (SURF + water table), a deep patch (DIVE -> the underwater spring), a shore zone (day / night tables), the keeper (disc character: rest + save) |
| Journal | `PlusJournal.drawBadges` | the HM column wraps inside its width (round 7's "field use: <name>" ran off the panel) |
| Field moves in the POKeMON menu | `hm/HmPartyMenu.lua` (wraps FieldBag / FieldPartyActions from the + file) | user feedback: picking a party POKeMON shows its field moves (FLY, SURF, FLASH, ROCK SMASH, STRENGTH, DIVE, DEFOG, ROCK CLIMB, HM order) above SUMMARY / SWITCH / ITEM / CANCEL in a second copy of the game's own action window (0x6B); the cursor starts on the first field move; choosing one uses it where Wes stands, else "It can't be used here." in the game's message box |
| FLY outdoors only | `hm/HmFly.outdoors` | user rule: disc `*_out` rooms and road segments; + rooms only with `outdoors = true` (default false: halls, gyms, caves, underwater, dark rooms); indoors FLY (key F, pad Y or the menu) is refused with the message box. FLY opens the world map in FAST TRAVEL mode (visited towns); camps as FLY targets (D-G5) still need map markers |
| Underwater world | `hm/HmUnderwater.lua`, `underwater = true`, obstacle `shaft` | user feedback: DIVE leads to an assembled underwater room (`plus:oasis_r2_deep`: Phenac sand, Pyrite rock walls, sunken ruin floors of Phenac paving, by reference); a screen pass adds the blue hue, moving caustics, a soft ripple, edge fog and rising bubbles (LOW / phones: tint + bubbles only); Wes SWIMS (RECONSTRUCTED on his rig: pitched forward, lifted, bobbing, his walk clip as the kick); Rui waits above; LIGHT SHAFTS (pale translucent columns) under each dark-water spot: the field-move button inside one asks DIVE "swim back up?" and surfaces Wes at the matching spot, riding again |
| HMs are ITEMS | `hm/HmItems.lua` (wraps FieldBag / FieldShop) | user feedback: **HM01 ROCK SMASH, HM02 STRENGTH, HM03 FLASH, HM04 SURF, HM05 ROCK CLIMB, HM06 DEFOG, HM07 DIVE, HM08 FLY** (the 16.3 order) in the bag's TMs pocket (the game's bag window and list), reusable, never consumed, never thrown away; each is its HM main quest's reward (`p.giveHm`, + flag `hm.has_<id>`; "WES received HM01!"). USE on a party POKeMON = the teach flow (D-G2 compatibility, the forget flow with the HM lock). The HMs stay in the + state: they are lent to the bag list only while it is open (ids 0x7E01..0x7E08, outside the disc's rows), so the slot's bag table never holds them. The gym lobby's HM TUTOR is gone; Mara points to the bag |
| Water blocks | `HmSurf.setBlocking` / `HmSurf.bump` | user feedback (Wes walked on the water's rim): a pool's collider covers the whole drawn pool and rim; a dark-water patch outside any pool always blocks (DIVE only while surfing); walking into a pool for a moment with a POKeMON that can SURF asks SURF |
| Front end in + mode | `plus/PlusFront.lua`, one "-- plus" line in `front/FrontBoot.lua` | user feedback: a + run starts with the game's own title / PRESS START / top menu (the developer START AT PHENAC still skips it); an ORIGINAL bevelled gold "+" beside the COLOSSEUM logo on the title (+ runs only); the top menu's save listing and NEW GAME backup work inside the + slot folder (vanilla's colosseum_front1/prev is never touched) |
| Fainted reason | `HmCore.canUse` -> `why = "fainted"` | a POKeMON that knows the move but has fainted gets its own line ("knows SURF, but it has fainted") instead of "none knows it" |

Finding: `StoryFlags:storyPoint()` (every milestone up to p set) stops at **1002** in a played save
(flag 1003 is never set by the game), so + gates on the story POINT past 1002 never open in real play;
round 8's gates read the disc flags themselves (`discFlag`, `credits`). Gaps: FLY (G-R4), gyms 2-8
content, the other HM quests, the obedience lines of the four post-credits caps untested in a real
battle with a traded POKeMON, palms / reeds as disc pieces in the oasis (the room pieces themselves -
cutting a disc room's triangles by a box - is the next step of the picker).

---

<a id="17-asset-library"></a>

## 17. Asset library

Built in assets round 1 (2026-12-16, user request: "keep extracting individual 3D model assets from the
game for Colosseum+, and make new ones that match the game's 3D art style"). New code lives in
`src/colosseum/plus/assets/`; nothing of the disc is in the repo.

### 17.1 What a piece is

A **piece** is one object of a disc room - a palm, a crate stack, a lamp, a fence run, a boulder - that a +
room places like a prop. The repo holds only a **cut definition** (plain Lua data); the cut is made **at run
time** from the player's own imported cache, in memory:

* Colosseum's rooms are **one static mesh each** (the importer bakes every joint into one `.cmdl`, one draw
  range per material, the room's textures mostly one packed atlas). So a cut works on triangles:
  **islands** = triangles joined by a shared vertex *position* (the `.cmdl` splits vertices at UV / colour
  seams, positions are shared).
* `pick = "islands"` (default): every island whose bounds lie inside the def's `box` (+ `tol`, 0.3 u) - the
  floor and walls run out of the box and stay behind; a shadow decal under the object is its own island
  and comes along when the box covers it. `pick = "tris"`: every triangle whose centre is in the box, for
  objects welded to the ground mesh; `mats` / `dropMats` (1-based material numbers) and `drop` (boxes)
  narrow either pick.
* The cut is moved so its **pivot** (`"base"` = bottom centre, default; `"center"`; or a room point) is the
  origin, turned by `yaw`, scaled (`scale` x the placement's `scale`), and written as a small static
  `.cmdl` with the room's own vertex colours (its baked light), materials, atlas textures **by name** and
  TEV colour stages; `CmdlMesh` draws it like any disc model. One cut per (piece, scale) per field
  (`field.models`): every placement of it shares that mesh (instancing). The extra TObj layer trailer of
  the source room is not carried (a few multi-layer materials lose their second layer).
* Cost (played): ~15-25 ms per room entry for 15-22 different pieces, a source room parsed in 10-25 ms
  (`Pieces.MAX_ROOMS` = 6 kept). All 240 disc cuts of the catalog: 0.5 s, 95,587 triangles, 3.7 MB in memory.

### 17.2 Catalog format and naming

One file per theme, `src/colosseum/plus/assets/catalog/<theme>.lua` (`Catalog.THEMES` is the list and the
browser order):

```lua
return {
  kind = "pieces", theme = "pyrite", title = "Pyrite Town", room = "M2_out", -- default source room (a NAME)
  list = {
    { id = "crate_stack_a", title = "Teal crate stack", tags = { "crate", "stack", "container" },
      box = { x0, y0, z0, x1, y1, z1 },   -- source-room units
      coll = { "box" } },                -- "auto" (default) | "none" | { "cyl", r = u } | { "box" } | { "box", w = u, d = u }
    { id = "pipe_l", room = "M4_out", ..., pick = "tris", mats = { 3 }, drop = { { ... } }, pivot = "base", yaw = 90, scale = 0.5 },
    -- an ORIGINAL model in the same library (17.5):
    { id = "reeds", model = "plus:lib_reeds", tags = { "reeds", "plant" }, coll = "none", lit = false },
  },
}
```

A piece is named **`<theme>.<id>`** everywhere (`pyrite.crate_stack_a`, `original.reeds`). Ids are
lower-case words joined by `_`, variants `_a`, `_b`. Every piece has at least one tag; `Catalog.search`
matches all words of a query against the ref, title and tags. Validation (`Catalog.validate`, also in the
tests): kind, theme name = file name, unique ids, six-number boxes (min before max), a source room, known
pick / pivot / coll forms, scale 0.01-100, `model` only as `plus:<id>` and never with a box.

**South-edge finish** (coordinator note, 2026-12-16, with the Colosseum+ round's interior rule): the disc's
interiors leave the **south (camera-side) wall open**, with the entrance on that side. Low pieces that can
finish such an open edge - floor edges, thresholds, low rims, kerbs, low hedges - carry the tags
**`edge`, `south_edge`** (16 pieces in round 1: `cipher_lab.curb`, `agate.plank_strip`, `realgam.curved_rail`,
`mt_battle.hedge_row_a`, ...); search "south_edge" in the browser.

### 17.3 Themes (round 1: 240 disc pieces + 16 original = 256)

| Theme | Pieces | Source rooms (by name) | What |
|---|---|---|---|
| `phenac` | 11 | M1_out | fountain, houses, mart tower, palm (bare / in a planter), planter, stairs, wall block |
| `pyrite` | 20 | M2_out | ore works, water tank, furnace shed, crate stacks, barrels, pipes, grate plate |
| `agate` | 19 | M3_out | root houses, moss house, log bridge, roots, mossy spire trees, plank decks, stump |
| `relic_forest` | 7 | M3_cave_1F_1 | hollow log, root arches, thorn plant, tall flowering plants, mossy plank |
| `under` | 24 | M4_out, M4_subway_B2_1 | girder tower, lamp platforms, ducts, pipes, dark crates and barrels, awning |
| `outskirt` | 15 | S1_out | the old locomotive, fences, wagon wheel, green drums, weathered crates, generator |
| `snagem` | 6 | S2_out_1..3 | hideout engine block, scrap plates / bars / seat, wreck hull |
| `desert` | 33 | S2_out_1 | hoodoos, rock arch, ledges, boulders, stones (the Snagem desert's rocks) |
| `mt_battle` | 15 | D2_out | round bushes, hedge rows, ferns, flowers |
| `realgam` | 10 | D4_out, D4_casino_colo | sphere tank, tower and glass columns, dome pod, hex tunnel, planters, rails |
| `cipher_lab` | 15 | D1_out, D1_garage_B2_2 | Cipher truck, pipe posts, generator, steel crates and cylinders, floor vents |
| `interiors` | 44 | M1_houseB_1F, M2_hotel_1F, S1_shop_1F, M2_police_1F, M2_guild_1F_2 | beds, tables, chairs, counters, booths, shelves, fridge, TV, lockers, vases, fans |
| `signage` | 10 | M4_subway_B2_1, S1_shop_1F, M2_police_1F, M2_hotel_1F, M1_houseB_1F, M2_out | STATION neon, neon arrow, chalkboard, poster, portrait, screens, signpost |
| `lights` | 11 | M2_guild_1F_2, M2_hotel_1F, M4_out, M4_subway_B2_1, D1_out, M2_police_1F | barrel lanterns, wall lamps, sconce, glass lamp, street lamp, tube lights, light bar |
| `original` | 16 | (Blender, 17.5) | reeds, desert shrub, seaweed, coral-like rock, climb face, cracked rock, boulder, fog vent, gym sign, badge plinth, road gate post, road barrier, camp tent, campfire, lily pads, short palm |
| `picked` | - | editor hand-off | pieces made in the editor from the KIT picker (17.6) |

How round 1 found them (scratch tools, not in the repo): every room's islands clustered by touching
bounds (shadow decals attached to the object above them, interiors' floors / walls kept out), deduplicated
by shape signature, rendered as contact sheets and picked by eye; the picks were written as boxes. The disc
has **no seaweed, coral or reeds** and no separate cracked rock / climb face / fog vent: those are originals.

### 17.4 Placing pieces (rooms, collision, light)

A + room (or overlay) lists pieces among its props:
`props = { { id = "palm_w", piece = "phenac.palm", x = -112, y = 0, z = 96, f = 20, scale = 1.15, coll = ... } }`
(`f` is the turn in degrees, as for every + entity; `scale` and `coll` are optional - a prop's own `coll`
beats the catalog's). PlusContent validates `piece` (`theme.id`) and cross-checks it against the catalog.
PlusField makes the actor through `assets/PiecesField` (three `-- assets1` lines in PlusField, two in
PlusContent):

* **Collision**: a cylinder is the actor's own radius (the field's actor push); a **box** goes into the
  room's dynamic colliders (HmGround's collision, or a disc room's collision wrapped by `HmGround.proxy` as
  the obstacles do) and is kept registered when the collision is rebuilt (`PiecesField.tick`); `"none"` is
  walk-through. Played: a palm trunk stops Wes at its radius, the tent's box stops him, reeds let him pass.
* **Light**: in a disc room, pieces draw unlit like the room's own baked geometry; in an assembled room
  (HmGround: canyon = the real clock's light set, cave, hall, underwater) every piece is lit by that room's
  light set, so a disc palm darkens at dusk / night with the ground (played at 12:30, 20:40, 23:30);
  originals get the same set lifted x1.4 (their palette colour is in the vertex colours).
* A piece actor made with an older TexCache (the room reloaded under it) is dropped and injected again.

### 17.5 Original models: style guide and pipeline

What the disc lacks is made **original**, in Colosseum's look, by
`tools/colosseum_plus/assets/make_library_models.py` (Blender 4.2.1, headless:
`tools/colosseum_plus/run_blender.ps1 -Scratch <G: scratch> -Script tools/colosseum_plus/assets/make_library_models.py -Out <dir>`;
TEMP / TMP and every BLENDER_USER_* folder on the scratch drive; seeded, so a run rebuilds the same files;
it writes `library_manifest.json` with the tool, seed, triangles and bytes). Exported `.glb` go to
`src/colosseum/plus/data/models/lib_*.glb`, are listed in `data/models/library.lua` (kind `models`, in the
manifest) and in `assets/catalog/original.lua`; `PlusModelImport` converts them at run time **through the
disc guard** (played: every original passed; the textured ones were compared against 539 same-size disc
textures in ~110-140 ms, once, then cached in the save folder).

Style rules (round 1's models follow them; reuse them for new ones):

* **Budget**: GameCube-era - small props 60-400 triangles, medium 400-900, a hero piece at most 1,500;
  `.glb` under 150 KB (round 1: 68-798 triangles, 7.6-36 KB each, 16 models = 338 KB).
* **Shapes**: chunky, bevelled boxes and noise-displaced, smooth-shaded blobs; strata bands on rock;
  no sculpt noise, no thin detail that shimmers at the field camera.
* **Light baked in vertex colours** (the disc's rooms are vertex-lit): face colour x height ambient
  occlusion x a crevice term x a soft top light + sun (`Builder.finish`); materials multiply texture x
  COLOR_0. Drawn unlit in disc rooms, with the room's light set in assembled rooms (17.4).
* **Palette** (Orre, sun-bleached): sand #D9B98A / #B98F66, red rock #B2603E with strata #C9805A / #8E4A33,
  crack light #E8C9A0 / shadow #6E3826, granite #8E7F72 + lichen #9C9A5A, scrub #8E8C52 / #B8AC6E,
  oasis green #5E8F4B / #3F6A35, sea #2F6B4E / #5E9A62, coral #C77A5E / #E0A584, wood #8A6A4C / #5E4632,
  metal #5A6470, rust #8C4A2C / #B0683E, stone #CDBB9B, canvas #C8B48A, hazard stripe #D8B040, accent
  #4FA3C8, gold #C9A24A. Large surfaces at most ~60% saturation; strong colour only on small accents.
* **Textures**: at most one per model, 64 x 64, painted procedurally in the script (strata, speckle,
  canvas weave, rust with rivets / stripes); never a disc texture copied - a disc texture is only used BY
  REFERENCE (a cut, or HmDress's per-surface atlas rectangle).
* Contact sheets put originals beside disc pieces to judge the match (17.7); round 1's verdict: rocks,
  boulder, cracked rock, coral, shrub and the camp read as Orre; the climb face still reads a little like
  layered cake at thumbnail size and the short palm is darker than the disc palm under the day light.

### 17.6 Editor: the library browser and the KIT hand-off

In the room editor (F8, gated as before) **B** (pad LB held + Y) opens the LIBRARY
(`assets/PropsBrowser`): every catalog piece with a live turning preview, Left / Right = theme, typing =
search (the online layer's L / T keys are held off while it is open), Up / Down choose, **Enter** places the
piece 20 u in front of Wes as `{ id = "piece_n", piece, x, y, z, f }` (Shift+Enter: always a new prop; with a
prop selected and no Shift it gives that prop the piece), **- / =** scale (0.25-4 steps), **Ctrl+G** snap
(4 u grid, 15 deg; on by default), **Ctrl+C** collision auto / none / box / cyl, **Ctrl+D** duplicate at Wes,
Esc close. The editor's own keys then move / turn / raise it (arrows, `, .`, U / O, mouse drag), undo, save
and **export** the room (Ctrl+E) - the exported room file carries the `piece` props.

**KIT hand-off** (Ctrl+I in the library): the KIT picker's current disc room / material / rectangle (snapped
to a UV island with U) becomes a new piece: the room's triangles of that material whose UV centre lies in
the rectangle; their geometric islands when those are objects of their own (`pick = "islands"`), else a
`tris` pick of that material in their bounds; a rectangle used all over the room (a ground / wall texture,
spread over > 400 u) is refused with a message. The piece joins the `picked` theme live and is placed at
once; **Ctrl+P** writes the picked pieces to `assets/catalog/picked.lua` in the repo (validated).
Played: M2_out material 9, island 4 -> `picked.m2_out_m9_1` placed in the oasis and exported.

### 17.7 Proof and kit (round 1)

Real app, COLOSSEUM+ slot 3 (state restored afterwards), kit `scratch_claude/colosseum/assets1`
(cache 63 copied from shared_cache63, no import): `plus:oasis_r2` dressed with 29 pieces (4 disc palms, 2
short palms, reeds, lily pads, Mt. Battle bushes / ferns, desert shrubs, Snagem desert rocks, a campfire
and tent by the keeper) and `plus:oasis_r2_deep` with 18 (seaweed, coral-like rocks, desert boulders,
Phenac's wall block / stairs / planter as sunken ruins, a mossy plank); all shown, collision and light as
17.4; editor library / scale / snap / turn / hand-off / export. Contact sheets of all 256 pieces:
`shots/sheet_all_1..6.png`; style comparison: `shots/sheet_style_1..2.png`. Test:
`tests/colosseum_assets1_test.lua` (invented room + the repo's catalog data).

### 17.8 How other rounds use it

* **Room data**: add `piece` props (17.4); search the catalog by tag (`Catalog.search("crate")`,
  `Catalog.search("south_edge")`) or in the editor's library.
* **Code**: `Catalog.get(ref)`, `Catalog.search(words, theme)`, `Pieces.fieldModel(field, ref, scale, content)`
  (a FieldActor model with `m.piece = { def, info, coll }`), `PiecesField.shape(m, e)`, `Pieces.collision(def,
  info, scale)`, `Pieces.boxAt(shape, x, z, f)`.
* **New pieces**: add an entry to a theme file (a box in the source room's units; the scratch tools of
  round 1 or the editor's hand-off find the box), or a new original via the Blender script + `library.lua` +
  `original.lua`. Keep cuts small (a piece is meant to be placed many times).
* **Gaps**: cut by disc joint / object is not possible from the cache (rooms are flattened; it would need the
  room DAT at import time); welded objects need hand-made `tris` boxes; the TObj layer trailer is not cut;
  the catalog's boxes assume cacheVersion 63's material order (a re-import that reorders materials would
  move `mats` picks - island picks do not depend on it); the scratch clustering tool is not in the repo.

<a id="179-building-kit"></a>

### 17.9 The building kit (assets round 2)

User request (2026-12-16): "more new models that fit in well, BUILDINGS made using the in-game assets for NEW TOWNS
and NEW AREAS in the towns already in the game". Built in `assets/BuildKit.lua` + one catalog theme per town style.

* A **kit piece** is ORIGINAL geometry (boxes, slopes, octagonal pipes, made from code at run time, GameCube-era
  counts) whose every surface wears **one sub-texture of a disc room's atlas BY REFERENCE** - exactly the rule of
  `hm/HmDress` (16.13): the repo holds a disc room name, a material number and four texel numbers per surface,
  never a texel. Light is baked into the vertex colours like the disc's rooms (top 236 / front 226 / side 204 / back
  190, the foot x0.78), so a kit building drawn unlit in a disc town sits with the town; in an assembled room it is
  lit by that room's light set like every library piece (17.4).
* **Catalog entry**: `{ id = "shell_house", kit = { shape = "shell", w = 64, d = 48, floors = 1, roof = "flat" }, tags }`
  in `assets/catalog/bk_<style>.lua`, whose record carries the style:
  `style = { surfaces = { wall, band, trim, roof, floor, door, window, sign, accent } (each { room, mat, px = { x, y, w, h },
  tile, h? }), door = { room, set, f0, w, h } (the game's own door panel, hm/HmDoor), roof = "flat" | "gable" | "shed" }`
  and `disc = { "theme.id", ... }` (the town's own library pieces that belong beside it; the contact sheets put them
  first). Missing surfaces fall back (roof -> trim -> wall, window -> door, sign -> accent ...).
* **Shapes** (local frame: base centre, front = +z, field units, a storey 28 u, a door 14 x 23 u): `wall`, `wall_door`,
  `wall_window`, `corner`, `foundation`, `roof_flat` (parapet), `roof_gable` (ridge, gables), `roof_shed`, `awning`,
  `door_frame` (frame, step, leaf or a dark doorway when the game's panel stands in it), `window` (sill, lintel,
  jambs), `stairs`, `balcony`, `chimney`, `pipe`, `sign`, `arch` (a gate), `fence`, and **`shell`**: a whole building
  body in one mesh (foot band, walls, cornice per storey, corner pilasters, the door frame, windows per storey on the
  front and the sides, roof, optional chimney / awning / sign board). A placement may override any kit parameter
  (`kit = { w = 80, floors = 2 }` on the prop); one mesh is made per (piece, parameters, scale) and shared.
* **Styles** (8 x 27 pieces = 216): `bk_phenac` (M1_out: white plaster, greek-key band, sandstone trim, paving roofs,
  blue glyph door panels; door M1_out set 1), `bk_pyrite` (M2_out: orange rust panels, green riveted band, steel deck
  trim, riveted steel roofs, the roller shutter; M2_out set 3), `bk_agate` (M3_out: mossy planks, grass roofs, the
  P.C. board; M3_out set 1), `bk_under` (M4_out: riveted brown steel, kanji sign; M4_out set 2), `bk_outskirt` (S1_out:
  the diner's rust panels, checker accent; the train car door M4_train_1F set 1), `bk_realgam` (D1_out's white panels and
  blue glass: the disc's Realgam outdoor textures are not one atlas; D1_out set 2), `bk_snagem` (S2_out_1: concrete,
  hazard bands, the X door; D1_out set 3), `bk_gateon` (a PORT style: the disc has no port town - Phenac plaster,
  Agate planks, Pyrite corrugated roofs; M1_out set 2).
* **Contact sheets** (round kit `scratch_claude/colosseum/assets2/shots`): `kit_bk_<style>.png` - the town's disc
  reference pieces first (blue labels), then every kit piece (green) - and `sheet_originals_r2_1.png`,
  `sheet_style2_1..2.png` (round-2 originals beside round 1's and Phenac's disc pieces).

### 17.10 The building assembler

`assets/Buildings.lua`. A + room or an overlay lists **`buildings`**:

```lua
buildings = {
  { id = "mart", style = "gateon", kit = "shell_shop", x, y?, z, f?,       -- the front faces +z turned by f
    w?, d?, floors?, roof?, windows?, awning?, sign?, chimney?,            -- overrides of the shell's kit
    door = { at? = x along the front, to = { room, entry }, back = n, when = cond?, look = false? },
    parts = { { piece = "theme.id", x, y?, z, f?, scale?, kit? } },       -- in the building's own frame
    interior = { room = "plus:<id>", title?, w?, d?, dress = "home_phenac" | "pc" | "mart" | "home_pyrite" |
                 "home_wood" | { floor, wall, ... }, base?, props?, npcs?, obstacles?, zones?, doors? } },
}
```

* PlusContent expands each record as it loads (two `-- assets2` lines in `PlusContent.load`): the shell and the parts
  become ordinary `props` (ids `bld_<id>`, `bld_<id>_p<n>`), the door an ordinary `doors` entry (`bld_<id>_door`,
  4 u in front of the front wall) carrying the style's **game door panel** (`look`: its open / close clip and sound,
  hm/HmDoor); `door.back` becomes the room's entry n (18 u out, facing away). Expansion is idempotent (generated
  entities are removed and made again), so an editor export that wrote them is harmless.
* An **`interior`** becomes its own + room record (an `hm/HmGround` "hall"): the game's interior rule 16.4a - the
  south side a low cut wall with the doorway and a porch running into the dark, the exit on the porch going back to
  `door.back` (in a disc town: entry 1 + the arrival spot `to.at` outside the door, PlusField's round-8 rule), Wes
  entering facing north; dressed from a preset (disc interiors' atlases by reference: M1_houseA_1F, M1_pc_1F,
  M2_out, M3_out) or a `ground.dress`-style table; furnished from the `interiors` pieces.
* **p.mart(n)** for + scripts: the disc's own mart n (FieldShop's game windows and the cache's lists) opened by a +
  clerk; the script waits until it closes (offered to the quests in `Buildings.MART_QUESTS` or with `martApi = true`;
  the runner instance is wrapped as well because `models/BoxOpen11` puts its own `start` on it).
* **Editor**: in the LIBRARY (B), highlight a `bk_<style>` piece (search "shell") and press **Ctrl+B**: a building
  `{ id, style, kit, x, z, f }` 40 u in front of Wes, front facing him, expanded live; Ctrl+E exports the room with its
  `buildings` (rooms keep every key; an overlay's `buildings` are file-only for now). Door, parts and interior are
  edited in the file.
* Validation (`Buildings.validate`, errors in PlusContent): ids, x / z, a known style, a door's destination room,
  `back` a positive entry number, parts `theme.id`, an interior's room `plus:<id>`.

### 17.11 What was built with it (round 2)

| Place | Data | What |
|---|---|---|
| **Gym exteriors** (user feedback: entrances not obvious) | `overlays/M2_out_assets2.lua`, `S1_out_assets2.lua`, `M4_out_assets2.lua`, `M1_out_assets2.lua` | GYM 1 Pyrite Ore Hall (bk_pyrite hall, north plaza west of the landing ring, door `bld_gym1_door` -> `plus:gym1_hall`), GYM 2 Stand Rail Yard (bk_outskirt engine shed at the yard's west end, train car door, `bld_gym2_door` -> `plus:gym2_yard`), GYM 3 Under Lamp Hall (bk_under block at the west end of the subway platform, y 25, `bld_gym3_door` -> `plus:gym3_hall`), GYM 4 Phenac Pump Hall (bk_phenac block on the east terrace, `bld_gym4_door` -> `plus:gym4_pumps`): each a distinct facade, the gym sign, an emblem (`original2.gym_emblem`), lamps at the entrance, the game's door, the gym's own opening condition |
| **Phenac: CANAL TERRACE** | `rooms/phenac_canal.lua` | a new district behind a new arch on the south plaza's west rim (`bld_canal_gate_door`); Phenac paving / glyph walls by reference, two basins (water), fountain, palms, benches; 5 buildings, 2 interiors (canal house, CANAL GOODS mart), 3 people |
| **Pyrite: SCRAP MARKET** | `rooms/pyrite_market.lua` | a back-alley market behind an arch in the east cliff by the south entrance (`bld_market_gate_door`); Pyrite dirt / canyon rock, stalls, scrap, produce, lanterns; 5 buildings, 2 interiors (JUNK DEALER mart, tinker's house), 3 people |
| **SALTWIND COVE** (section 9 #14) | `rooms/saltwind_cove.lua`, `quests/text/encounters towns2.lua` | a fishing hamlet: beach, boardwalk, the sea (one wide water arc: blocks unless surfing, own SURF table), 7 port-style buildings, 3 interiors (REST HOUSE heal + save, COVE STORE mart, fisher's house), harbour props, 4 people, the real clock's day / dusk / night. **Road hook-up**: room `plus:saltwind_cove`, entry 1 = the east road gate (Wes faces west), door `to_road` (x 224, z 30) - its `to` is a placeholder (Phenac) for the ROAD agent |

### 17.12 Round 2 original models and fixes

`tools/colosseum_plus/assets/make_library_models2.py` (round 1's helpers, seeded) -> 20 `.glb` (410 KB, 50-786 tris)
listed in `data/models/library2.lua` and `assets/catalog/original2.lua`: gym emblem, stone bench, market stall, scrap
pile, scrap fence, lamp post, fish crates, net rack, rope coil, rowboat, bollard, buoy, anchor, produce crates, canvas
awning, rooftop tank, neon frame, mailbox post, **climb face v2** (round 1's "layered cake": one calm noise relief,
strata only as faint warped colour drifts, ledges set into the face) and **short palm v2** (round 1's dark palm:
lighter trunk and fronds, less AO, more top light; the oasis uses it now). Round 2 also fixed the shared helper's
bevelled boxes (their rebuilt faces lost the colour and came out white - round 1's badge plinth).

Gaps: the kit's textured walls show the atlas rectangle once per tile (visible repeats on long walls); the Realgam
style borrows the lab's atlas; overlay `buildings` are not editable live (rooms are); the gym exteriors stand beside
Plus r9's earlier door spots, which that round removes / re-points (its halls' exits should use the `at` spots of
17.11's report); the sea's water material stays bright at night (hm/HmModels water skin).

### 17.13 Round 2b: placement fit, camera-facing doors, richer buildings, an open sea

User feedback 2026-12-16: the Pyrite / Phenac gym buildings sat inside town walls; doors must face the default
camera (it looks north); gyms 1 and 2 back near their old spots; Saltwind's sea was a walled box; buildings too basic.

* **Collision-fit pass** (round kit `field_steps_a2.lua` PART FIT): every 4 u x 15 deg placement in a region whose
  footprint (+2-3 u) is clean disc floor at the building's level (FieldCollision floor + wall push, our own colliders
  left out), clear of disc NPCs / entries / warp triggers, the door front reachable from the spawn (BFS), fronts within
  30 deg of +z (the camera side; gym 1 near its old spot: all angles, scored by distance to round 8's door); scored for
  a back against a wall. Top-down overlays before / after: `out/fit_g1..g4_before_after.png`, `fit_canal_after.png`,
  `fit_market_after.png` (red = disc walls, light green = reachable floor, magenta = the footprint, white = the door).
* **Turned buildings collide correctly**: a box collider turned off the axes becomes a field of small circles over the
  turned footprint (`PiecesField.place`); its axis-aligned bounds used to swallow the door in front of it.
* **Final doors** (door position -> the hall exit's `at`, both disc-room units):

| Door | Building | Door at | Exit `to.at` |
|---|---|---|---|
| `bld_gym1_door` (M2_out -> plus:gym1_hall) | (-96, 66) f 60 - next to round 8's spot, facing the plaza | (-75.2, 0, 78.0) | entry 1, `at = { -63, 85, 60 }` |
| `bld_gym2_door` (S1_out -> plus:gym2_yard) | (-90, 12) f 345 - by the freight cars, beside r9's spot | (-96.2, 0, 35.2) | entry 1, `at = { -100, 49, 345 }` |
| `bld_gym3_door` (M4_out -> plus:gym3_hall) | (-116, 25, -354) f 330 - subway platform | (-124.0, 25, -340.1) | entry 10, `at = { -131, -328, 330 }` |
| `bld_gym4_door` (M1_out -> plus:gym4_pumps) | (-82, 280) f 30 - south plaza, west pocket | (-73.5, 0, 294.7) | entry 1, `at = { -66, 307, 30 }` |
| `bld_canal_gate_door` (M1_out -> plus:phenac_canal) | arch (90, 72) f 0 - foot of the east terrace | (90, 0, 80) | district exit `at = { 90, 94, 0 }` |
| `bld_market_gate_door` (M2_out -> plus:pyrite_market) | arch (68, 166) f 345 - east cliff above the south entrance | (65.9, 0, 173.7) | district exit `at = { 62, 187, 345 }` |

* **Richer kit shells** (`BuildKit` SH.shell): walls cut into PANELS (surfaces `wall` / `wall2` / `wall3` in a pattern,
  pilaster strips at the joints - three atlas rectangles per style instead of one repeated), LIT window panes (surface
  `lit`, the window texture in a warm colour, kept unlit under a room's light set by PiecesField: they glow at dusk /
  night), `setback` (upper floors stepped in with terrace rails), `terrace` (front only), `overhang` (upper floors
  jut out on brackets), `wing = { side, w, d, floors, roof }` (L-shapes; the collision box covers the wing), a door
  canopy, a blade sign, roof detail (hatch, vents, an access box; gable fascias; shed fascia). New shells per style:
  `shell_lhouse`, `shell_terrace`, `shell_warehouse` (8 x 29 = 232 kit pieces).
* **Saltwind Cove's open sea**: bounds run 360 u out to sea, the perimeter is a 0.6 u sand lip (not a wall), the coast
  is ORIGINAL terrain (`original2.coast_cliff` east / west running out as headlands, `dune_skirt` rolling away
  south), the sea one water disc (r 800) to the horizon. With a SURF POKeMON the shore asks SURF (hm/HmSurf) and Wes
  rides out. **Sea route hook-up (ROAD agent)**: door `to_sea` at (0, 0, -540) r 18 on the open water (its `to` is a
  placeholder); come back to entry 5 = (0, 0, -500) facing south with `surface = true` on the sea route's door.
* Originals: 23 (`coast_cliff`, `dune_skirt`, `pier` added).

### 17.14 INTERIORS round 1: the interior dressing kit, the CAMERA RULE, dress files, town detail

User feedback (2026-12-16): the Day-Care area rough outside and in, + interiors lacking detail, wrong rotations ("the
camera in the original game doesn't really rotate"), the towns need more detail.

**CAMERA RULE** (user): the field camera looks roughly NORTH from a fixed angle (yaw 0, pitch 0.85, distance 80). Every
prop, building, sign and NPC is oriented for that view: fronts face +z (south, f = 0) or stand square to it; no random
yaw, no backs or edges to the camera.

**What the disc's interiors do** (studied from the field's camera in the real app and as whole-room renders - M3_houseA/B,
M1_houseA/B/C, M1_shop, M1_pc, M3_pc, M3_shop, M2_houseA, M2_shop, M4_kanpo, M4_houseA, M4_shop, M4_junk, S1_shop; kit
`scratch_claude/colosseum/interiors1`): SMALL rooms (80-100 u wide, 65-80 deep, walls 20-27 u - ours were 120-150 x 90-104
x 32, so the camera saw a bare floor); the NORTH wall carries the main run (kitchen counter + stove + fridge, shop shelves,
the heal counter, a bed head-to-wall, a TV) with shelves of bottles / plates, a lit window, pictures, fans and lamps above
it, all facing the camera; side walls carry bookcases, wardrobes, dressers, lockers, crates turned INTO the room; one or
two floor groups (a rug with a low table, a table with a cloth and chairs, display stands) either side of the walk from
the door, which stays clear; plants / vases / drums / bins in the corners; clerks and nurses stand BEHIND a counter on the
north wall; thin walls with a wainscot band and a cornice; warm baked light.

**The kit** (`assets/Furnish.lua`, pure):

* `catalog/furnish.lua` (theme `furnish`, 50 cuts): new disc cuts from those rooms - Agate kitchens (two), log bed, bottle
  shelves, side table, chair, bookcase, lounge (rug + table + sofa), check-cloth table, potted plant, flat TV; mart shelves
  / counters / display stands (Agate, Phenac, Pyrite); heal counters (Agate wood, Phenac white), the PC terminal, waiting
  table and chairs, the P.C. wall sign; Phenac plate shelf, gold-rug table, wardrobe, pictures; Pyrite swivel chair,
  bonsai, bin; the Under's crate piles, specimen tubes, low table, potted tree, drums, junk heap, trash bin - and round 1's
  side-wall pieces RE-DECLARED with the yaw that turns their front to +z (purple beds, dresser, shutter, locker, sconce,
  painting). Every `furnish.*` piece faces the camera at f = 0 (each checked from the camera on contact sheets with all four
  quarter turns: `shots/sheet_furnish_1.png`, `sheet_yawtest_1.png`).
* `M.SURFACES.agate_home` / `scrap_home`: floor / wall / wainscot band / trim from a disc INTERIOR's atlas by reference
  (M3_houseA_1F's parquet, plaster and zig-zag band; the Under's tiles + Pyrite's wall plates) - the other looks use the
  assembler's presets (`home_phenac`, `pc`, `mart`).
* `M.STYLES` (12): `agate_home`, `agate_daycare`, `agate_herbs`, `phenac_home`, `pyrite_home`, `scrap_room`,
  `boss_office`, `pc`, `pc_agate`, `mart`, `mart_wood`, `mart_scrap` - each a size (the disc's proportions: homes
  100 x 70 x 22, centres 104 x 74, marts 118 x 74), a surface preset and the pieces per SLOT: north wall west / centre
  / east, high on the north wall (y), lamps between the bays, west / east walls, floor groups beside the walk, corners, and
  a HOST counter. `M.LOOKS` maps a town look + room kind to a style.
* `M.layout(room, style, { host })`: the host's counter against the north wall (its collision a shallow box so the clerk
  is talkable over it, 20.5 u < the 23 u reach) and the host behind it facing south; the north runs packed from the
  corners; high pieces; floor groups beside the walk (several offsets tried); side-wall pieces turned f 90 (west, front
  east) / f 270 (east, front west), leaving the south corners free; corners last. Reserved: the doorway walk
  (|x| < 12 from the middle to the porch), every resident's spot (r 9), explicit keep boxes. A piece that does not fit is
  dropped and logged (`assets/Dress.last[room]`).

**DRESS files** (`assets/Dress.lua`; `data/dress/index.lua` lists them; one `-- interiors1` line in `PlusContent.load`
before its cross-check): `{ kind = "dress", room = "plus:<id>", size?, surface?, perim?, furnish = style | { look, kind,
host, keep }, keepProps?, remove?, move?, turn = { [id] = f }?, props?, npcs?, obstacles?, walls?, plates? }` (or a
`dress_list`). They dress + rooms WITHOUT editing their files (other rounds own them): a generated hall is re-sized
(bounds, entry, exit on the porch), its walls drawn thin (`ground.perim` 3: HmDress / HmGround draw `def.perim or
G.PERIM`, the collision keeps 24), furnished (the old props are replaced unless `keepProps`), residents standing in the
north band step out onto the floor facing the camera, `turn` squares props / NPCs / doorless building shells. The dressed
room is validated again by PlusContent. Files: `interiors_towns.lua` (Day-Care house, herb cottage, Canal house / CANAL
GOODS, JUNK DEALER / tinker, Saltwind REST HOUSE / COVE STORE / fisher's house), `interiors_road.lua` (the 21 outpost
interiors + Driftwood's 3), `towns_detail.lua` (town exteriors, below).

**Agate Hillside re-dressed** (`rooms/agate_daycare.lua`): the south canyon wall (60 u, it filled the screen at the
entry) now stands 64 u past the exit; a low hedge line (Mt. Battle hedge rows turned along x, a 2 u curb as collision)
closes the camera side with the path's gap; spire trees and tall roots in front of the north / west / east cliffs (never
between the camera and a building); a path network (gate - Day-Care, cottage, yard gate, shed); flower beds, bushes and
a seeded 56-plant scatter; lamp posts at the path's turns; a pond (water: blocks unless surfing) with reeds, lily pads and
a hollow log; the shed's feed crates / wagon wheel / drums; the yard's deck, stump and bush; benches; mailbox and bushes by
the Day-Care door. Every building, sign, bench and plant at f = 0 (the feed shed was f 330, the signs 180, the root arch
20, the trees 30-200); the grazing POKeMON turned toward the camera. The Day-Care house / cottage are `agate_daycare` /
`agate_herbs` interiors (Della behind her desk, the visitor by the table).

**Town detail** (`dress/towns_detail.lua`): Canal Terrace (planters, palm planters, glass lamps, benches, wall blocks,
vases, a MARILL by the water), the Scrap Market (barrel lanterns, crate stacks, drums, wagon wheel, grate, pipe, a
chalkboard, a ZIGZAGOON), Saltwind Cove (fish crates, rope, buoy, benches, lamps, palms, shrubs, drums, a net rack, a
ZIGZAGOON), Driftwood Isle (bench, lamps, fish crates, bushes; its tower / loft / cottage / boat shed shells and turned
props squared), the seven outposts (7 pieces each in the outpost's look - drums / crates / scrap / bushes / planters -
two benches and a mailbox; their doorless south-row houses (f 181, backs to the camera) squared). Rotation fixes in the
district / town files (anchored, `-- interiors1` notes): Canal's sign (180 -> 0), tower (90), villa (270, moved to x 128),
palm, stairs, benches, people; the Market's sign, stall shed, water tower, awning, crates, pipe, scrap piles, kid;
Saltwind's sign, harbour tower, boat shed, the FISHER'S HOUSE (f 90: its door faced east, now f 0 at -180, 60), boat,
anchor, mailbox, palms, boulder, shrub, people.

**For the ROAD round (layout files it owns)**: every outpost's DOOR row stands at the outpost's west / east edge with
f 91 / 271 - the doors face east / west, edge-on to the camera. Needed edits (`rooms/road_r1/r2/r4/r5/r6/r8/r9.lua`): turn
the three door buildings to f 1 and lay them along the outpost's NORTH edge instead - x = cx - 150, cx, cx + 150 at
z = cz - 170 (cx, cz = the outpost's centre; door `back` spots follow the building) - and move the north side buildings
(side1 / side3, f 1) to the west / east edges at f 1. The dress file's pieces avoid both layouts' door fronts.

**Talk across the counter (round 1c, user request)**: in every + shop, centre and desk Wes talks to the attendant
from the FRONT of the counter. *What the disc does* (M1_pc / M3_pc / M1_shop / M3_shop / M2_shop / M4_shop read with the
field's own collision and REL rows): the nurse (character 39) and clerk (character 55) are ordinary character rows
standing INSIDE or BEHIND the counter (M1_pc nurse 24 u behind its counter's front, M3_pc 15, M2_shop 14, M3_shop's clerk
inside an L counter); no press-A plane (slot 4) and no trigger plane (slot 3) sits on any counter - those rooms' planes
are the PC, shelves, signs and doors; the counter is wall in the collision and the talk reaches the character across
it. *The rule here*: `assets/Furnish`'s host slot draws the counter piece without collision, makes its SOLID BAND (from
4 u in front of the host - or the desk's back for a desk the host stands behind - to the counter's front, less a floor
`mat`) a collision-only block of the room (`ground.blocks`, one `-- interiors1c` line in `hm/HmGround.newColl`), and gives
the host `across` = the distance from where Wes stops (band front + his radius) to the host, + 4. `assets/Counter.lua`:
a + NPC with `across` is talkable from up to that distance when Wes faces it (75 deg, the field's talk angle) AND stands
in front of it (within 60 deg of the host's own facing - not from behind or beside); `PlusField.pressA` asks it (one
`-- interiors1c` line) when the ordinary search finds no + talker, so A / Enter, the pad's A and the touch A button all
work. Hosts: `inside` per counter (pc_counter_white 19 + mat 8, pc_counter_wood 15, mart_counter_pyrite 14, desks -5).
Applies to all 21 counter hosts (Day-Care desk, Canal / Junk Dealer shops, Saltwind rest house / store, Driftwood's two,
the outposts' 14 rest houses / marts / stores and the two enemy bosses' desks).

Tests: `tests/colosseum_interiors1_test.lua` (invented room for the rules + the repo's data: catalog, dims after yaw,
lane / room / people / side-wall facing rules for every style, dress apply / resize / thin walls / validation, all 33
interiors furnished and within the disc's proportions, camera-facing signs / doors / detail pieces, outposts dressed).

### 17.15 Assets round 3: the gyms re-placed by the full rule set

User requirements (2026-12-16): a gym never blocks, overlaps or hides another building (walls, doors, signs, windows - as
seen from the default camera, not only by collision), never stands on or hides an NPC (every disc NPC row in every story
state, walkers' routes), never sits in front of another building's door / approach; its door faces the walkable area and
the camera (the CAMERA RULE of 17.14: facings close to south, no large turns); Pyrite near round 8's spot, Outskirt near
round 9's, Phenac outside the outer water ring.

* **The fit** (round kit `scratch_claude/colosseum/assets2/app/field_steps_a2_fit2.lua`, PART FIT2): per 4 u cell the
  disc floor class, the render geometry's top height (CameraOcclusion triangles), reach from Wes AND every disc entry on
  that level (areas reached by stairs count); NPC rows (all story states) + + NPC rows + walkers watched 6 s; doors /
  warps / entries with their approach capsules; event boxes; building surface points. HARD rules per candidate: clean
  floor under footprint + 6 u margin + the entrance props, no geometry over it, no NPC / door / entry / approach under it,
  the approach walkable, no NPC or door hidden from the camera (pitch 0.85); scored on building cells hidden (pitches
  0.85 and 0.55), own front visible, event boxes, walkable cells cut off. Env: `ANG_<g>` (angle range), `DIM_<g>`,
  `FRONT_<g>`, `Y_<g>` / `ENTRY_<g>` (level), `NEAR_<g>` (clean spots nearest an anchor), `TRY_<g>` (every failed rule
  listed), `SHOW_<g>` (overlay box). Fixed: the gym's own colliders (`piece_bld_gymN*`) and library pieces were counted as
  buildings / NPCs. Overlays `out/fit3_g1..g4_final.png` (yellow = new spot, magenta = round 2b's, purple = event boxes,
  orange = building cells, blue / cyan = NPCs / walkers, red / white = doors / entries).
* **Results** (all angles 345-15 deg; nothing at the round-2b sizes passed near the wanted spots, so the halls got smaller):

| Gym | Round 2b | Round 3 | Rules |
|---|---|---|---|
| gym1 Pyrite | (-96, 66) f 60, 60 x 40 (fails: floor; seen edge-on) | (-108, 52) f 15, 40 x 28; door (-103.3, 69.4); exit (-99.7, 82.9) | all hard rules pass; 0 building cells hidden at the game pitch (2 at 0.55); front 100 % visible; nothing cut off; 75 u from round 8's door (no clean spot nearer) |
| gym2 Outskirt | (-90, 12) f 345, 80 x 40 (hid the freight cars: 124 cells) | (-80, 28) f 15, 44 x 26; door (-75.6, 44.4); exit (-72, 57.9) | all pass; 0 hidden; 100 % visible; at round 9's spot south of the freight cars |
| gym3 The Under | (-116, 25, -354) f 330 on the platform (in front of the timber house; fails door approach) | street level (12, 0, -72) f 0, 28 x 20; door (12, -58); exit (12, -44), hall exit entry 5 | all pass; 0 hidden; 100 % visible; no platform (y 25) spot passes |
| gym4 Phenac | (-82, 280) f 30 | unchanged (see below) | fails floor (x16), front 87 % visible |

* **Phenac (not moved)**: outside the outer water ring there is NO walkable floor - the disc collision ends there; walked
  in the app, Wes stops at x -8.6 / 7.6 on the 17 u entrance path and at z 373 (the floor's south edge); the sand band
  south of the ring is 20 u deep. Inside the ring no spot passes the hard rules at y 0 or y 35 down to 32 x 22. Needs a
  decision: a walkable apron outside the ring (a collision extension - HmGround / room work) or relaxed rules inside.
* **Proof** (real app, slot 3, FIXTURE `hm.circuit_open`): `shots/after3_gN_approach.png`, `_wide.png`, `_inside.png`,
  `_out.png` (before: `before3_*`); walked in through each door and OUT through each hall's own exit: Wes comes out at
  the building's exit spot (`Buildings.M.exits`) facing away from the door - gym1 (-99.7, 82.9), gym2 (-72, 57.9), gym3
  (12, -44), gym4 (-66.5, 306.8). Overheads `shots/after3top_*` / `nopieces_top_*` (library hidden).

### 17.16 Assets round 4: DISC FIRST and the detail pass

User request (2026-12-16): "Make our assets more detailed. Things like the PALM TREES should use the GAME'S OWN palm trees;
the other assets need to be made more detailed to match the level of detail the actual game has."

**DISC FIRST** (`assets/Catalog.lua` `validateDisc` / `discDef`, `assets/Pieces.lua` `fieldModel` -> `cutModel`). An ORIGINAL
catalog entry may name the disc's own equivalent:

```lua
{ id = "palm_short", model = "plus:lib_palm_short", ..., disc = { ref = "phenac.palm", scale = 0.55, yaw = 0, coll = ...? } }
-- or an inline cut: disc = { room = "D2_magma_1", box = { ... }, pick?, mats?, pivot?, scale?, yaw?, coll? }
```

The field then cuts the DISC model at run time (by reference, from the player's cache, exactly like any library cut) under
the original's id - every room, road, outpost, dress file and editor placement that names `original.palm_short` upgrades
with no data change. The ref's own scale / yaw multiply / add; the original's id, tags and collision stay (a `disc.coll`
can replace the collision); the cut draws as a disc piece (no x1.4 original light lift in assembled rooms). The `.glb` stays
the FALLBACK: when the cut cannot be made (a cache without that room), the original model is used
(`Pieces.stats.discFallback`). `Pieces.NO_DISC = true` turns the swaps off (comparison runs). Catalog load errors: a `disc.ref`
that is missing or is not a disc cut.

**What the disc has** (round kit: island clusters of every outdoor room, battle stage, colosseum and Mt. Battle zone of cache
70 - which now includes the JOBJ_INSTANCE copies of models r12 / r13 - as contact sheets; a texture scan of every room):

* **Palms**: ONE palm model on the whole disc - Phenac's (`M1_out`: 8 instanced copies, each the same 416-triangle palm, 77
  trunk + 339 alpha-cut frond triangles on a 128 x 256 frond map, rotated per copy; `M1_out_bf` 10 more). No other room uses
  the frond texture. The disc's variants are rotations of that one palm (size: one), so the library's palms are that palm
  at the scale each placement needs: `phenac.palm` / `phenac.palm_planter` (as before) and now `original.palm_short`
  (x0.55) and `original2.palm_short_v2` (x0.6, turned 140 deg).
* Rocks / boulders: `desert.*` (Snagem desert S2_out_1); lava rocks in Mt. Battle's magma zone (`D2_magma_1`: a dark rock
  in a glowing pool ring, spires) and the crater colosseum (`D2_crater_colo`) - four new cuts `mt_battle.magma_rock`,
  `magma_rock_pool`, `magma_spire`, `lava_spire`.
* Trees: Agate's mossy spire trees are the disc's only trees; foliage = Mt. Battle's bushes / ferns / flowers, the Relic
  Forest plants (all alpha-cut cards). Fences, crates, barrels, drums, lamps, signs, scrap: Outskirt / Pyrite / The Under /
  Snagem pieces of the catalog.
* NOT on the disc: cacti, desert scrub, dry grass, reeds, seaweed / kelp / coral / barnacles, boats / buoys / anchors /
  bollards / piers / nets, tents / campfires, bones, ruined columns, a conifer or broadleaf tree, fog / cinder vents, gym
  signage. Those stay ORIGINALS (rebuilt below).

**The swaps** (10; sheets `assets4/shots/cmp_swap_1..2.png`: our original / the disc swap / the disc reference, each from the
default field camera and close up):

| Catalog id | Disc model | Scale | Triangles before -> after |
|---|---|---|---|
| `original.palm_short` | `phenac.palm` (M1_out) | 0.55 | 348 -> 416 (alpha-cut fronds) |
| `original2.palm_short_v2` | `phenac.palm`, yaw 140 | 0.6 | 368 -> 416 |
| `original.boulder` | `desert.boulder_c` (S2_out_1) | 1.75 | 80 -> 148 |
| `original2.scrap_pile` | `snagem.scrap_bars` (S2_out) | 0.55 | 176 -> 142 |
| `original2.scrap_fence` | `outskirt.fence_run_b` (S1_out) | 0.48 | 132 -> 272 |
| `original2.lamp_post` | `lights.street_lamp` (M4_out) | 0.55 | 156 -> 57 |
| `original3.signpost_old` | `signage.signpost` (M2_out) | 0.45 | 108 -> 544 |
| `original3.orre_pine` | `agate.spire_tree_a` (M3_out) | 0.72 | 184 -> 65 |
| `original3.basalt_rock` | `mt_battle.magma_rock` (D2_magma_1) | 0.2 | 140 -> 60 |
| `original3.lava_vent` | `mt_battle.magma_rock_pool` (D2_magma_1) | 0.24 | 108 -> 143 |

Tried and dropped: `roof_tank` -> `pyrite.water_tank` (a whole 2,108-triangle tower, not a roof tank); `scrap_pile` ->
`furnish.junk_heap` (dark interior vases). Uses: the palms 20 placements, lamp posts 17, basalt rocks 11, lava vents 8,
the pine 7 (+ the forest biome's scatter), scrap 7, signpost 2, boulder 0 (an HM marker id).

**The LoD study** (`assets4/lua/lod.lua`: per piece the triangles, size, textures, texel density = sqrt(texture area in texels
/ world area) over textured triangles, the vertex colours' luminance spread):

| Disc piece | Tris | Size (u) | Texels / u | Vertex-light sd |
|---|---|---|---|---|
| phenac.palm | 416 | 46 x 53 x 44 | 7.8 | 74 |
| desert.boulder_a | 400 | 21 x 20 x 43 | 11.4 | 56 |
| desert.hoodoo_a | 473 | 53 x 90 x 51 | 5.6 | 65 |
| pyrite.crate_stack_a | 114 | 22 x 23 x 21 | 4.7 | 79 |
| pyrite.barrel | 24 | 6 x 10 x 6 | 4.6 | 79 |
| outskirt.drum_green | 86 | 13 x 10 x 12 | 5.9 | 86 |
| outskirt.wagon_wheel | 227 | 20 x 21 x 4 | 10.7 | 49 |
| lights.street_lamp | 57 | 13 x 73 x 2 | 6.7 | 87 |
| signage.signpost | 544 | 43 x 52 x 38 | 6.3 | 62 |
| mt_battle.bush_a | 194 | 20 x 11 x 20 | 6.4 | 102 |
| mt_battle.fern_a | 66 | 10 x 2 x 6 | 26.6 | 7 |
| agate.spire_tree_a | 65 | 33 x 81 x 29 | 2.4 | 52 |
| relic_forest.thorn_plant | 88 | 8 x 10 x 13 | 29.6 | 27 |
| snagem.scrap_bars | 142 | 33 x 9 x 39 | 7.5 | 57 |
| cipher_lab.generator | 46 | 25 x 20 x 41 | 5.6 | 71 |
| **all 290 disc cuts** | **422 mean** | | **12.2 mean** | **59 mean** |
| rounds 1-3's 44 kept originals | 269 mean | | **0.96 mean** (16 of 44 textured, 64 px) | 37.5 |
| round 4's rebuilt 44 | 371 mean | | **10.1 mean** (44 of 44 textured) | 42.9 |

Finding: the disc's props are NOT high-poly - a barrel is 24 triangles, a crate stack 114, a drum 86. Their detail is the
TEXTURE (every surface painted, 5-30 texels per unit) on top of strong baked vertex light, and foliage as alpha-cut cards.
Rounds 1-3's originals were mostly untextured vertex-colour shapes: that was the gap.

**The detail pass** (`tools/colosseum_plus/assets/make_library_models4.py`, Blender 4.2.1 headless, seeded; it runs rounds 1-3's
model functions through new helpers and writes the same `lib_*.glb` names, so `library*.lua` and every catalog id stay):

1. Textures: the painted maps of rounds 1-3 at 128 px with 12.8 u tiles; every untextured face gets a DETAIL MAP of its
   material class (stone / sand / wood / metal / leaf / cloth / bone - the closest palette colour decides), 128 px,
   12.8 u tiles = 10 texels / u, box-projected per face; map x COLOR_0 like the disc's texture x vertex light. All painted
   in the script (seamless noise, cracks, pits, wood grain and knots, rust streaks, panel seams and rivets, weave).
2. Light: ray-cast ambient occlusion (20 rays per vertex against the model and the ground under it) baked into the vertex
   colours with the old sun / top terms.
3. Silhouettes: cylinders x1.5 segments, bevels with two segments.
4. Plants as the disc does them: `lib_desert_shrub`, `lib_dry_grass`, `lib_reeds` are crossed alpha-cut cards with painted
   twigs / leaves / blades (alphaMode MASK: CmdlMesh's alpha cut), 18-160 triangles.
5. Files: opaque maps as JPEG (q 88), the cards PNG. 44 models, 7-127 KB each (were 2-50 KB): 917 KB -> 1,785 KB; the
   library's 61 `.glb` 1.08 MB -> 1.95 MB. Every model passes the disc guard (44 / 44, 23.5 s in the kit's probe).

Sheets (default field camera + close-up, before / after / a similar disc piece): `assets4/shots/cmp_rebuilt_1..6.png`. Verdict:
the plants (cards) and the wooden / metal pieces (crates, stalls, rowboat, barrier, plinth, signs) gained the most; rocks,
cliffs and the climb faces changed less (they had strata maps already, now finer); the round shapes (buoy, bollard, anchor)
are still plainer than the disc's painted props - their next step is a hand-painted map per model, not more triangles.

**Performance** (real app, LOW preset, JIT off, SPEED 1, 300 frames after settling; CPU work = update + draw without the
30 fps cap; BEFORE = `Pieces.NO_DISC` + rounds 1-3's `.glb`; a loaded machine, so the CPU numbers are noisy):

| Place | Draw calls before -> after | CPU ms before -> after |
|---|---|---|
| Phenac (M1_out + its overlay) | 124 -> 130 | 13.1 -> 10.3 |
| Rustgate outpost (road_r4 entry 3) | 284 -> 290 | 14.3 -> 9.9 |
| gym 5 hall | 109 -> 111 | 7.3 -> 6.1 |
| Saltwind Cove (42 originals) | 203 -> 271 | 7.9 -> 8.3 |

The detail maps add one draw per material class per original model (Saltwind +68); every place stays far inside LOW's
33 ms. Next step if a phone needs it: pack a model's class maps into one atlas (one draw per model). First entry after this
update converts the 44 changed `.glb` once (PlusModelImport + guard; ~25 s spread over the rooms, cached afterwards).

**Primitive placeholders (goal 3)**: see 17.16.1 (the list) - the library-level pieces (BuildKit shells / kit shapes, Furnish,
the generated interiors) already wear disc atlas rectangles; the plain geometry left is HmGround's room geometry (gym halls'
levels / ramps / walls / blocks, caves) in the room files of other rounds.

Tests: `tests/colosseum_assets4_test.lua` (invented themes and room for the disc rules and the fallback; the repo's swaps,
palms, volcanic cuts, the Blender script's swap list, and every rebuilt model's maps / triangles / texel density);
`colosseum_assets1_test` now allows up to 8 maps per original (was 1).

#### 17.16.1 Primitive placeholders left (goal 3 list, for their owners)

Scan of the 83 + rooms (`assets4/lua/prims.lua`): what still draws plain HmGround geometry (extruded `levels`, `ramps`,
`walls`, `blocks`, cave shells) and who owns the file this round. Library-level pieces are already disc-textured: BuildKit
shells / kit shapes wear town atlas rectangles (17.9), Furnish pieces are disc cuts (17.14), the generated interiors use
the dress presets (disc interior atlases) with thin walls - none of those is a plain box.

| Room(s) | Plain geometry | Owner (2026-12-16) | Suggested replacement |
|---|---|---|---|
| `gym1_hall`, `gym2_yard`, `gym3_hall`, `gym4_pumps`, `gym6_wind`, `gym7_ice`, `gym8_arena` | 1-5 levels, 0-2 ramps, 2-13 walls, 2-11 blocks each; plain walls with a black void past the north wall (Plus r11's note) | Colosseum+ data (no owner this round) | a DRESS file per hall (`data/dress/`, no room edit): north-wall backdrop pieces behind the playable area (Pyrite `ore_works` / `furnace_shed`, Under `girder_tower` / `duct_*`, Outskirt `locomotive` / fences), disc lamps on the level edges (`lights.*`), crates / drums against the walls with `coll = "none"` outside the puzzle lanes; ramps as `phenac.stairs` / `agate.deck_*` where the slope is a stair |
| `gym5_ember`, `cinderstep`, `cinder_cave1..3`, `cinder_core` | 5 + 11 levels, 4 ramps, terraces as slabs, flat lava planes | COLOSSEUM+ r13 | lava rocks `mt_battle.magma_*` / `lava_spire` (new this round), `desert.rock_ledge` / `hoodoo_*` on terrace edges, `original3.basalt_rock` (now the disc's magma rock) |
| `hm_cave`, `hm_fog`, `hm_lab`, `oasis_r2`, `oasis_r2_deep` | cave / canyon shells (walls 3-5, blocks 3-6) | Colosseum+ data | canyon edges dressed with `desert.rock_ledge` / `rock_arch` cuts; oasis already dressed (29 / 18 pieces) |
| `r1_hollow`, `r2_grotto`, `r3_hollow`, `r4_wellcave`, `r5_bankcave`, `r6_shaft`, `r8_culvert`, `r9_slot`, `sea_cave` | cave shells, 5-6 walls / blocks, 2-4 props | ROAD r5 | `desert.*` rock cuts along the walls, `relic_forest.root_*` in the green caves, `pyrite.pipe_*` / `under.duct_*` in the shaft / culvert |
| the seven outposts' interiors (`*_rest`, `*_mart`, `*_house`, enemy `*_hq` / `*_store` / `*_barracks`) | none plain (dress presets + Furnish) | free (Buildings) | - |

### 17.17 POLISH round 1 (2026-12-16): the earlier + areas brought up to the disc's look

User direction (2026-12-16): "start the POLISH PASSES on the EARLIER CREATIONS" - everything Colosseum+ added must look like
the actual game or better and fit in (no flat slabs, primitive boxes, bare dirt, black void, wrongly rotated props, flat
water, empty rooms). Kit `scratch_claude/colosseum/polish1` (cache 71 from `shared_cache71`, no import). Shots: `before_*` /
`after3_*` from the same default-camera spots (SPEED 1 for every frame), disc references `disc_*` (Agate M3_out, Phenac
M1_out, Pyrite M2_out, an Agate house, the Relic Cave), contact sheets in `out/`.

**Critique (before)**, all areas: the canyon walls were flat textured boxes with a ruler-straight top line; floors one
texture with no variety (the beaches' rect carried Phenac's paving lines, stretched x2 = a blocky grid); path plates square
with tile seams; signs were plain white box boards (HmModels' gym sign) - two faced away (180); the canal, market, oasis,
quarry trail and fog flats put the CAMERA INSIDE THE SOUTH WALL at their way in (the frame filled with wall texture);
the quarry trail / drift (`hm_lab` / `hm_cave`) drew untextured original strata; the sea cave was a bare sand box with two
crates; Driftwood's elder house had its door facing east (side to the camera); the Day-Care meadow had a 100 u root arch in
the foreground, a hollow log whose black mouth filled the pond frame, leaning stump cuts that read as fallen planks.

**New module `plus/polish/PolishTerrain.lua`** (one `-- polish1` line in `hm/HmGround.dressParts`, after round 13's
TownTerrain): a room's `ground.polish` record adds to the dressed mesh -
* `faces = { inset, peaks, south?, minH?, skip?, tint? }`: a displaced ROCK SKIN in front of every inner wall face >= 8 u
  (perimeter north / west / east, inner `walls` boxes' room-facing sides; never the camera side unless asked, never a cave's
  low cut south wall): three noise octaves + a scree flare at the foot, ends tucked back onto the face, a BROKEN TOP LINE
  rising up to `peaks` u with a cap ridge back over the wall, per-quad normals (the field light picks out the relief), vertex
  colour masses + strata bands (the disc's baked light); `scree = { n, r, h }` loose rocks at the faces' feet;
* `trails = { { pts, w, s } }`: winding walkways whose picture runs ALONG the line (Agate's own dirt path texture, u across,
  v along), ragged noisy edges;
* `patches = { { x, z, r, s, tint } }`: SOFT ground patches - cells aligned to the picture's tiles, outside corners pulled
  onto a smooth noisy outline (town/TownTerrain's patches step in 6 u squares; those are left to round 13's rooms);
  surfaces from `polish.surfaces` or the room's `terrain.surfaces`; `faces = false` = patches / trails only.
Every picture is a disc atlas sub-rectangle by reference (hm/HmDress.resolve). **Signs**: one `-- polish1` line in
`hm/HmObstacles.makeActor` lets a `kind = "sign"` obstacle wear a library piece (`piece = "original3.signpost_old"` = the
disc's signpost cut); the box board stays the fallback.

**Per area (critique -> fixes)**:

| Area | Fixes |
|---|---|
| Agate Hillside (Day-Care meadow) | mossy rock skins + broken top on the canyon (inset 7, peaks 26), scree; path plates -> 4 trails (Agate's dirt path); darker grass / worn earth / stone-apron soft patches; pond rim stones, worn shore; grassy knolls at the cliff feet; root arch moved to the west edge (grassy cut), hollow log / leaning stumps replaced by ferns / bushes / a root curl; both signs = disc signposts |
| Day-Care house / cottage | unchanged (INTERIORS r1's Furnish layouts hold up against M3_houseA) |
| Driftwood Isle | plain sand floor (was the paving-lined rect), wet-sand bands at the waterline, shingle and dune patches, shore rocks, 10 dune-grass clumps; ELDER'S HOUSE turned to f 0 (door to the camera); sign = disc signpost |
| Saltwind Cove | the same beach treatment (9 dune-grass clumps); COVE STORE furnished `mart_wood` (it was the canal mart's white Phenac copy) |
| Canal Terrace | z1 200 -> 262 + a low sandstone parapet with the way out open (camera out of the wall); cobbled walks gate -> plaza and to both doors; sand drifts by the walls; sign = signpost |
| Scrap Market | z1 200 -> 262 + rock curb; Pyrite-canyon rock skins (peaks 34); the raised grey plaza slab -> worn concrete patches + gravel; concrete walks to the doors; curb rocks; sign = signpost |
| Wash-Bend Oasis | z1 280 -> 340 + rock curb; basin rock skins (peaks 34), scree; a pale sandy track road -> camp -> shore; a GREEN RING round the pool (grass patches + 9 shore plants), sand / gravel patches, rim stones; the camp's ledge paved with Phenac's cobbles (was a mismatched rect), the beach slab -> a sand patch; sign (was f 180) + tent (was 200) square to the camera |
| Oasis spring (underwater) | rock skins on the basin (peaks 16), scree, gravel / silt patches, rock mounds |
| Gull Rock Cave | sea-worn rock skins, scree, wet sand / shingle / gravel patches, two TIDE POOLS (disc pool water; water blocks unless surfing), barnacled rocks, coral rock, kelp, driftwood plank and log, two boulders + a rock cluster, a barrel lantern; crate turned square |
| HM rooms (decision) | **reachable by players** (gym 1's quarry passage -> `hm_lab` -> drift / fog flats), so POLISHED, not hidden: titles QUARRY TRAIL / QUARRY DRIFT / FOG FLATS (were "TEST: ..."); the trail dressed as a Pyrite quarry (M2_out dirt + canyon rock + Phenac cobbles, it drew untextured strata), rock skins, the ledge's face (TownTerrain cliffs, the climb spot skipped), 15 quarry props, sign text rewritten; its south way out -> Pyrite by the Ore Hall (`M2_out`, building gym1) instead of the developer MODEL LAB; z1 300 -> 360 + curb; the drift dressed (it had no dress) with skins; fog flats z1 260 -> 320, skins, patches, signpost. Every HM obstacle kept |

**Played** (real app, slot 1, PART WALK at SPEED 6, frames at SPEED 1): see 19.6 for the walk results. Vanilla save files'
SHA-1 unchanged; + slots restored at the end.

**For other owners** (not changed here): ROAD - the road caves `r1_hollow` .. `r9_slot` and the outposts can take the same
`ground.polish` record (rock skins + soft patches) with no code; the sea-route caves' camera-side wall is fine (cut south
wall). COLOSSEUM+ (r13 / r14) - town/TownTerrain's `patches` step in 6 u squares (visible on Cinderstep's ash / gravel at the
default camera): PolishTerrain's soft patches are the drop-in (`polish.patches` with the same records). ASSETS -
`original3.signpost_old` (the disc signpost x0.45) reads as a thin pole with arrows at the default camera; a disc board on
posts (Agate's / Phenac's town signs) would suit village signs better; HmModels' box sign is still the gym signs' look.

### 17.18 POLISH round 2 (2026-12-16): relief, coast buildings, shorelines, village furniture, density

Coordinator critique of round 1: better, but the ground FLAT everywhere, patches flat decals with hard outlines, the coast
towns in Agate's green-roof cottages, ruler-straight water edges, few props, no lighting mood. Kit
`scratch_claude/colosseum/polish2` (cache 71 from `shared_cache71`, no import, no IMPORT_LOCK). The round was cut by the G:
drive failure and resumed on D: (appdata rebuilt from `shared_cache71` + polish1's end slots; the pre-interruption shots
were not backed up, so the after shots `after2_*` were retaken; no Dolphin comparison this round).

**New module `plus/polish/PolishRelief.lua`** (`-- polish2` lines in `hm/HmGround`: `enter` binds, `dressParts`
displaces, `draw3d` draws foam; `floorAt` / `nearestFloor` read it). A room's `ground.polish.relief` gives the assembled
floor REAL HEIGHT in the mesh AND the collision (Wes walks up and down it):
* `noise` (gentle roll), `mounds` (knolls, long rotated dunes, hollows), `ridges` (dune crests / sunken lanes), `trails = u`
  (every polish trail sunk as a flat-bottomed groove - worn paths);
* `shore` per water circle: the land falls over `band` u to a WANDERING waterline (`wav`, periodic noise round the circle,
  never inside the walkable land), the bed drops under the water and darkens with depth, a WET SAND band, a translucent
  FOAM strip breathing with the swell (drawn after the water discs);
* `plazas`: raised squares / terraces with STEPPED CURBS (each riser `h / (steps + 1)` <= the field's 5 u step), stone or
  plank sides with a darker foot, paving tops;
* FLAT PADS under every building (+ a door apron), door, entry, person, sign and plaza; pads that touch take one level
  (a door, its entry and its building are one flat area) and overlapping pads blend by weight (no step where one hands
  over to the next);
* baked SLOPE LIGHT (sun-facing slopes brighter, far sides darker, as the disc bakes light into its ground colours) and
  baked SHADE beside the buildings and under palms / trees (cool shade, warm sun), `tint` for a room's mood.
Ground triangles are split where the relief varies (uniform levels, no cracks); wall vertices fade off the displacement
above 3 u so walls stand on the ground. `PolishTerrain.SOFT`: patches and trails now FADE over their outer 38 % (vertex
alpha, translucent parts) instead of hard outlines.

**Coast building kit**: `assets/catalog/bk_coast.lua` (weathered planks, whitewash, tin roofs) with its own shells -
`shell_shack` (porch), `shell_cottage` (porch + chimney), `shell_boathouse` / `shell_netloft` on STILTS (posts, ties, a
plank deck; `assets/BuildKit` `-- polish2` block). Driftwood: rest house / store / elder's house / net loft / shack /
boathouse in the coast kit (were Agate's cottages); Saltwind: rest house, net loft, shack, boathouse (the store, fisher's
house and tower keep the port kit; gym 7 is COLOSSEUM+'s). Doors face the camera.

**Village furniture** (`tools/colosseum_plus/assets/make_library_models5.py`, Blender 4.2 headless, original geometry):
`original3.village_sign` (board on two posts, blank), `original3.lantern_post` (timber, hanging lantern - the Day-Care
meadow's five lamps, was the Under's street lamp), `original3.harbour_lamp` (cast iron - Driftwood / Saltwind), rebuilt
`lib_buoy` / `lib_bollard` / `lib_anchor`. Every sign of the polished rooms wears the village signpost (fix: the sign hook
in `hm/HmObstacles` now passes the + content, so an ORIGINAL library model loads - it fell back to the box board).
`tools/colosseum_plus/assets/pack_glb.py` packs every `lib_*.glb` under 64 KiB: `colosseum_plus4_test`'s four "repo
model stays small" failures from ASSETS r4's rebuilt models are fixed (no new limit).

**Per area (critique -> fixes)**:

| Area | Fixes |
|---|---|
| Agate Hillside (Day-Care meadow) | rolling knolls (12 mounds) between the walks, the walks worn in (1.8 u), the pond's banks to a dark bed, flat pads for the yard / decks, baked shade; lantern posts; village signs |
| Driftwood Isle | coast kit (6 buildings, 6 shells), the beach falling into the sea along a wandering waterline with foam and wet sand, dunes (15 mounds), the square a raised plank deck from the store's front (its door on the deck), quay boards only by the pier; harbour lamps; +11 props (barrels, crates, rope, barrel lantern, barnacled rocks, bench, bushes, ferns); brown gravel patches -> damp sand |
| Saltwind Cove | the same shore / dunes / deck treatment (high dunes behind the hamlet), coast kit for 4 buildings; +8 props; the zigzagoon moved off the deck's curb (x 60 -> 72); gravel -> damp sand |
| Canal Terrace | the houses on a RAISED TERRACE with two stepped sandstone curbs (Phenac's look) |
| Scrap Market | the shops on a raised concrete loading terrace (two curbs), rutted ground |
| Wash-Bend Oasis | dunes round the basin, the pool's banks sloping into a dark bed along a wandering waterline (foam), the camp ledge a raised plaza |
| Gull Rock Cave | uneven rock floor, sand banks against the walls, the tide pools' shelving edges |
| Quarry Trail (`hm_lab`) | rutted quarry floor, the track worn in, spoil heaps against the faces (the ledge level untouched) |

Proof: `tests/colosseum_polish2_test.lua` (an invented beach room + the 8 rooms: real height, walkable grades, pads under
every door / entry / person, door -> way back out never a riser over half a step, beds under the water, coast kit,
furniture models and sizes). Real app (kit `polish2`, slot 1, SPEED 1 for every judged frame): `after2_*` LOOK frames of
every area, the WALK pass and the frame-time pass - results in 19.6.

### 17.19 POLISH round 3 (2026-12-16): the gym halls, the harbours' sea, the canal, the sea cave, the sanctuary's trees

Coordinator critique of round 14's halls (`r14_g1/g3/g7/g8_wide`): the redesigned gyms play well but look boxy - flat
floors, plain straight walls, white box sign boards, primitive box props, black void past the wall tops and below the
south edge, gym 7's snow grey; Driftwood flat (straight shores, flat cyan water, brown patches). Kit
`scratch_claude/colosseum/polish3` (copied from polish2; cache 71 from `shared_cache71`; no import, no IMPORT_LOCK). Shots:
`before3_*` (round start) / `after3_*` from the same spots, SPEED 1 for every frame; disc references `ref3_disc_*` (Pyrite's
colosseum hall, the Pyrite cave, Mt. Battle, the Under, Realgam, the lab, Phenac's gym); contact sheets
`out/sheets/pairs3_*.png`. Gym 3 / gym 8 look frames are taken with a FIXTURE lifting the darkness / fog (logged); their
play is unchanged.

**New module `plus/polish/PolishHall.lua`** (one `-- polish3` line in `hm/HmGround.dressParts`): a room's
`ground.polish.hall` adds textured architecture to the dressed mesh - `pilasters` (engaged piers with bases and caps along
the north / west / east walls, never the camera side), `cornice` / `skirting` / `ledges` (mouldings, string courses,
catwalk lips), `boxes` / `posts` / `beams` (any textured box: risers, frames, bridges, piles), `backdrop` (the leader's
framed panel with columns, lintel, cornice and step), `rim` (the wall tops carried outward, fading into the room's clear
colour: no void past the walls; the side walls' south ends closed) and `apron` (the floor running on past the open south
side and fading into the dark: no void below the south edge). Every picture is a disc atlas sub-rectangle by reference;
visual only (collision is the room's own).

**Per gym** (collision, puzzles and the round-14 layout unchanged - `tests/colosseum_polish3_test.lua` holds each hall
to its layout signature):

| Gym | Dressing | Animated |
|---|---|---|
| 1 quarry | rock skins (PolishTerrain faces, peaks 28) + scree, mine timbering (the Under's plank timber: props, cap beam), soft gravel / concrete floor patches, a riveted backdrop in a timber frame with posts and a lintel beam, the pit's lip past the wall tops, the loading floor past the doorway | brazier glows flickering, wall-lamp glows, dust puffs (TownFx vents) |
| 2 depot | riveted steel columns with caps / bases, a crane girder and a hazard-striped skirting, corrugated roof past the walls, oil-stained patches, a riveted backdrop | lamp glows, steam from the motor housing and generator |
| 3 the Under | concrete columns, a pipe-run ledge, mouldings, rust-grime patches, the dais' framed backdrop, the tunnel's slab past the walls | cold signal glows pulsing, ghost-light over the dais, low mist over the tracks |
| 4 waterworks | sandstone piers with blue-tile caps (Phenac), a tiled string course and cornice, the stage's framed blue backdrop, the roof terrace past the walls | spray mist over the reservoir, cool lamp glows |
| 6 wind gorge | rock skins with a ragged skyline (peaks 40) + scree, the plateau carried out into the sky, the summit shrine's backdrop and stone posts; the two pines are now the sanctuary's pines (relic_forest) | cloud drifting through the gorge and round the summit |
| 7 ice house | white-trimmed piers and mouldings, the dais backdrop; **the snow is white**: the grey lab-plate snow lumps removed, the banks drawn as low curbs under white drifts (legends/LegendLook), snow caps on the rock pillars, a glossy ice sheet over the slide (the flat box hidden), frost, icicles, crystals | falling snow, glints, mist over the channel, cold lamp glows |
| 8 dragon temple | banded piers, a ledge and cornice, the Elder's dais under a framed backdrop with two columns (the two tower-high Realgam columns that filled the stage frame removed), the temple roof past the walls | fire-bowl glows flickering |

Every hall sign is the village sign board (`original3.village_sign`, f 0) instead of the white box board. The puzzle
models are detailed (`puzzle/GymMech14`): the ore cart (planked tapered body, seams, iron straps and rim, chassis, wheels
and axle boxes, an ore heap), the control desk (plinth, sloped desk, screen hood with a lit screen, lever, buttons, grille)
and the floating crate (deck boards, battens, side boards, rope handles) were single boxes.

**The harbours' sea** (`plus/polish/PolishSea.lua`; `-- polish3` lines in `hm/HmGround` enter / exit / draw3d; three
`-- polish3` lines in ROAD's `plus/water/SeaSurface`: `M.depthImage`, `M.drawWith`, `opts.light`): a room's
`ground.polish.sea = { water = { ids }, skirt = { rects } }` draws ROAD's open-sea surface (the disc's ripple by reference,
depth colour, swells, sky, shore foam, fog) over a depth map read from the room's relief - shallow over the shelf, deepening
offshore and round the land past the room's edge - out past the edges (Driftwood: all round the island; Saltwind: north,
west and east of the cove). The water obstacles' flat discs are hidden while it draws (shown again if it cannot); SURF and
the encounters are unchanged. The palms' baked shade (k 0.36 -> 0.18) no longer reads as brown leaf piles. Both piers stand
on piles down into the water, with stringers and cross-braces (PolishHall boxes).

**The canal** (Canal Terrace): a raised water channel at the terrace's foot (two `tide` reaches feeding the north basin,
the disc's pool water by reference), sandstone curbs with a blue coping, two stone bridges with parapets where the walks
cross to the doors, bollards at the bridge ends; the water blocks Wes everywhere but the bridges (both doors reachable, BFS
in the test, walked in the app).

**The sea cave** (Gull Rock): a sunken ship's bow, a stove-in rowboat, barnacled rocks, coral, kelp, a buoy and rope from the
wreck, corner boulders; daylight glowing at the mouth, shimmer over the tide pools, low mist, glints; the rock carried past
the wall tops and the wet sand past the mouth.

**Assets**: `agate.bridge_rail` collides on its two rails only (`coll = { "boxes", ... }`, a new shape in
`assets/Pieces.collision` / `PiecesField.place` / the catalog's validator) - the deck is walkable. **Snagem kit**:
`hm/HmDress.materials` falls back to the import index for a disc room with no collision file (S2_out_1 is not in the
field's room list), so the `bk_snagem` building kit and the Snagem atlas rectangles resolve in + rooms (played:
`bk_snagem.wall_m` / `wall_door`, `snagem.*` cut and textured).

#### 17.19.1 The Relic Stone sanctuary's trees (user request 2026-12-16) - ids for ROAD

Cut BY REFERENCE from the sanctuary `M3_shrine_1F` (the forest clearing round the Relic Stone) into
`assets/catalog/relic_forest.lua`: each pine = its trunk island + the bough islands it owns (the nearest trunk), limited to
the trunk / bough materials (`mats`) so the ground plants under it stay behind; the boughs keep the sanctuary's own atlas
and alpha cut; `pivot` = the trunk's foot; collision = the trunk only (`cyl`). Static cuts (no skin / billboard / material
animation): `road/RoadMerge` bakes them like the other disc pieces.

| id | what | height (u) | collision |
|---|---|---|---|
| `relic_forest.tree_pine_a` | forest pine, four boughs | ~132 | cyl r 6.4 |
| `relic_forest.tree_pine_b` | forest pine, three boughs | ~132 | cyl r 6.4 |
| `relic_forest.tree_pine_c` | forest pine, three boughs (b) | ~132 | cyl r 6.1 |
| `relic_forest.tree_pine_d` | forest pine, two boughs | ~132 | cyl r 6.3 |
| `relic_forest.tree_tall_a` .. `tree_tall_d` | tall forest pines | 165-192 | cyl r 6-9 |
| `relic_forest.trunk_tall` | tall bare trunk | ~171 | cyl r 11 |
| `relic_forest.trunk_thick` | thick forest trunk | ~129 | cyl r 16 |
| `relic_forest.canopy_a` / `canopy_b` | leaf canopy clumps (overhead, place with y) | - | none |
| `relic_forest.bough_a` | one pine bough | - | none |
| `relic_forest.mound_moss` | mossy mound with roots | ~72 | box |
| `relic_forest.rock_moss_a` / `rock_moss_b` | mossy forest rocks | ~22 / ~12 | auto |

Placed: the Day-Care meadow (two round bushes -> pines, six pines / trunks behind the houses and along the fringes, a mossy
rock) and gym 6's two pines. **For ROAD**: the forest roads can place these ids directly (`props` / roadside decor; scale
0.6-1.0; keep 30 u apart - the boughs spread ~50 u). **For COLOSSEUM+ / LEGENDS**: Cinderstep (`t0_pine` .. `crag_pine_b`)
and the Frostline Trail (`tr_pine1..5`) still use the original `original3.orre_pine`. (POLISH r4, 17.20: Cinderstep's six now use them at scale 0.42-0.55; beside buildings and people use 0.45-0.6.) Side by side: `pairs3_forest.png`
(the sanctuary vs the meadow, default and low cameras).

### 17.20 POLISH round 4 (2026-12-16): the island "wrong warp", the sea to the horizon, tide pools, pines to scale, gym floors, Cinderstep's leftovers

Coordinator critique of round 3 (`pairs3_*`): gym floors still flat; the Day-Care's sanctuary pines tower out of scale over
the cottages; Driftwood's sea ends in a hard rectangle at the top of the view; the sea cave's tide pools read as raised
hexagonal slabs; a walk from Driftwood's store to the elder's door once ended in `S1_shop_1F`. Kit
`scratch_claude/colosseum/polish4` (copied from polish3 without shots; cache 71 = `shared_cache71`, no import, no
IMPORT_LOCK). Shots `before4_*` (round start) / `t7_*`, `after4_*` (after), every frame at SPEED 1; travel at SPEED 6-8.

**The "wrong warp" (no door bug).** The island's SAILOR (`roads2.isle_sailor`, a sight-60 trainer at (150, 30)) stands
beside the store -> elder path; round 3's walk party (Lv 25-26) lost to him, and a lost + battle is a WHITEOUT
(`PlusBattle.whiteout`) to the disc's restart place - `Field22.restart`, which on that save is still the new game's
Outskirt Stand diner `S1_shop_1F` (native 246 has not moved it). Every Driftwood door leads to its + room (test:
no Driftwood door targets a disc room; every building door reachable from the street, BFS over the room's collision). The
proof walk now starts at the street (no FIXTURE start by each door) with a FIXTURE Lv 70-72 team (`TEAMFIX=1`): the
sailor's battle is fought and won on the store -> elder walk, every door entered and left (17.20 Played). For the +
core's owner: a + rest house (`roads2.rest_*`) does not set the restart place, so losing on the island sends Wes back
to the mainland - as the disc does for its own story-set restart, but a player who rested on the island may expect the
rest house.

**The sea to the horizon** (`polish/PolishSea`; data in `driftwood_town` / `saltwind_cove`): the rectangle was the
room's shelf - past the room's edge PolishSea laid a pale SHALLOW band (depth 8 rising 0.22 per u) all round the room,
also where the room's own sea runs to its edge, so the room read as a pale-rimmed tank. Now the depth past an edge
carries on at the edge's own depth (`edgeDepth`: the shelf only where the edge is land); `far = true` sets the field's far
plane to the road's 16,000 u while the room is up (the town's 3,000 cut the water); the skirts reach 26,000 u (ROAD's
`SeaSurface.SKIRT`) split by `M.breaks` (fine near the room, coarse to the horizon: 28 breaks per axis instead of 512 u
everywhere); `pad` / `dt` widen the depth map (2,048 u past the room). The far sea fogs into the horizon colour like the
road's.

**Tide pools** (`sea_cave`): the pools are drawn by PolishSea as well (`sea.water = { tide_pool_w, tide_pool_e }`, their
flat discs hidden) in the cave's own dim light (`sea.light`: sky / low / ambient / sun / fog - no daylight sky in a
cave), `depthK = 10` (the surface SHOWS 10 x the relief's depth: clear at the rim, dark in the middle); the relief's
shore spec had the land RISE 0.4 under a 1.3 u lip - a raised ring round each pool: now `rise = 1.8` over 16-18 u (the
land slopes down to the water), `depth` 3-3.5, `slope` 0.28 (the steep 6 u bowl showed through the water as a slab's
wall).

**The sanctuary pines to scale**: `relic_forest.tree_*` / `trunk_*` are the sanctuary's 130-190 u forest giants; beside
the cottages and Wes they now stand at scale 0.45-0.55 (about 65-95 u: twice a cottage, four times Wes) - the Day-Care's
eight, and CINDERSTEP's six `original3.orre_pine` replaced by them (`t0_pine`, `t1_pine`, `t3_pine_a`, `t3_tree`,
`crag_pine_a` / `_b`; gym 6 keeps its 0.6). (17.19.1's note for COLOSSEUM+: done.)

**Gym floors** (`polish/PolishHall` `hall.floor`, visual only - collision and puzzles unchanged; the layout signature
test now covers gym 5 and the inner volcano too):

| record | what it draws |
|---|---|
| `inlays` | flush picture panels (plates, tiles, flagstones, deck plates) in a raised frame |
| `grates` | a dark well under raised bars in a frame (drains, vents) |
| `medallions` | round inlays (the leader's emblem spot) with a raised ring |
| `nosing` | a moulded lip proud of every exposed level edge (tiers, daises; `skip` boxes), from `levelEdges` (the level sides with lower ground beyond, cut at stairs) |
| `ao` | contact shade: dark falloff strips at the wall feet and at the foot of the level faces |

| Gym | Floor | Light |
|---|---|---|
| 1 quarry | drain grates, timber-framed concrete slabs on the loading floor, the stage's iron deck, the STRATA medallion in an iron ring under BRANT, iron nosing on the stage | amb 0.56 -> 0.48, warmer key, 2 more lamps |
| 2 depot | riveted plates in hazard frames under the 3 crane consoles, 3 drain grates, hazard nosing on the stage | - |
| 3 the Under | 3 drain grates, the dais medallion under ODILE, pale concrete nosing on the gallery (the platform edge) | (darkness mechanic kept) |
| 4 waterworks | a blue-tile carpet and two round mosaics in the lobby, drains, blue-tile copings on every gantry / landing edge, the stage's tiled deck, puddles (soft patches) | amb 0.55 -> 0.48, brighter key |
| 5 Ember station | steel deck plates in hazard frames (lobby, before TAMAR), trench-drain grates, hazard nosing on the deck and corner steps, ash patches | - |
| 6 wind gorge | the summit's emblem medallion and a steel plate before WREN, a deck plate at the ledge's head, contact shade | (open sky kept) |
| 7 ice house | ice-glazed panels in white frames, the dais' crystal medallion, white nosing, grates, FROST patches | - |
| 8 dragon temple | flagstone carpets in banded frames (lobby, tier 2 before the seal), the ELDER's medallion, banded nosings, SAND drifts | amb 0.55 -> 0.48, brighter key |

Every panel lies on its own floor inside the hall and off the puzzle floors (cracked slabs, ice, reservoir, channels) -
checked per gym in `tests/colosseum_polish4_test.lua`.

**Cinderstep's leftovers**: the ground cover (27 patches) moved from `terrain.patches` (6 u stepped cells) to
`ground.polish.patches` - PolishTerrain's soft, fading outlines - with the new `fit`: a cell is dropped where the room's
levels / ramps / plates put the ground at another height than the patch's tier, or over the lava (`TownFx.overLava`), so
no patch hangs over a tier edge or lies on the lava (`PolishTerrain.groundAt`). EMBER CAVE's three rooms and the INNER
VOLCANO: rock skins with ragged tops and scree on the box walls (the tunnel mouths left open), soft patches, the rock past
the wall tops (`rim`) and the floor running on past the porch (`apron`, new `hold`: full tone for the first 55 % of its
520 u, so the front reads as more cave floor, not a dark band); crags standing out of the inner volcano's lakes along
their straight edges (lumps, drawn only); the lavafalls' arcs widened so the curve reads from the default camera (inner
volcano reach 18 / 14 -> 40 / 26, the town's 6-8 -> 11-16, the basalt steps' 7 -> 13; every foot still lands in its
lava - tested).

**Played** (real app, kit polish4): LOOK frames of every area at SPEED 1; the gym replays (round 14's parts on round
14's own fixture saves, SPEED 8): gym 1 (from round 14's post-game save; FIXTURE: travel = a warp to the town - the world map now carries more markers and the round-10 map picker no longer finds Pyrite) cart 1, the cracked slabs crossed (0 falls), the cave-in TYPE puzzle, cart 2, MARA's case, 3 hands, BRANT -> STRATA BADGE, the fall test, HM01; gym 2 belts, crane, the plate TYPE puzzle, 3 hands, HOLLIS -> badge 2; gym 3 (round 14's FIXTURE warp into the hall when the Under's street walk fails) mirrors -> 3 crystals, the ghost-path TYPE puzzle, ODILE -> badge 3; gym 4 the generator TYPE puzzle, the pumps (water 22), the raft, ILKA -> badge 4; gym 5 (round 12's PLAY2 from its own save) the vent row, the STRENGTH cap, 3 hands, a heal trip to the town's CENTER, TAMAR -> badge 5; gym 6 the rope TYPE puzzle, updraft, tunnel, the summit, WREN -> badge 6 (the real party whited out to WREN on the first run; the second used round 14's LEADERFIX as for MAREN / SAYRE); gym 7 four slides, the snow TYPE puzzle, the thin ice, the ice walk, MAREN (LEADERFIX) -> badge 7, the fall test; gym 8 (TEAMFIX as round 14) the dragon trial, ROCK CLIMB to tier 2 (the first run's climb did not take, as in round 14's tries; the second did), the seal TYPE puzzle - every puzzle solved; SAYRE beat the Lv 70-72 fixture team (as in round 14: the auto-battler does not win that double battle; not a floor matter). Slots `out/slot_p4_after_G*`; Driftwood / Saltwind doors from the street: Saltwind's 3 doors in / out and the boy talked to; Driftwood from the street (no FIXTURE start by the doors; FIXTURE `TEAMFIX`: a Lv 70-72 team): the rest house, the store, then the store -> elder walk - the SAILOR stops Wes, the battle is WON, the elder's house entered and left - folk talked to (SPEED 6).

#### 17.20.1 User requests 2026-12-17: visible ways in and out, buildings at angles

**Visible exits** (new `plus/polish/PolishExit`, one "-- polish4" line in `hm/HmGround.dressParts`; visual only):
`ground.exitMark = true` marks every south doorway of a hall / cave - two capped gate posts on the kerb, a door mat just
inside, DAYLIGHT falling in (a pale glow sheet across the opening and a light spill on the floor fading into the room) -
set on gyms 1-8, the sea cave, Ember Cave's three rooms, the inner volcano and the quarry drift; a town record's
`exitMarks = true` passes it to every generated interior (`assets/Buildings.interiors`: Driftwood, Saltwind, the canal,
the market, the Day-Care, Cinderstep). (A lintel was tried first: from the default camera just south of the doorway it
filled the view - dropped.) `ground.polish.mouths = { { x, z, y?, w, h, depth?, tunnel? } }` frames a CAVE MOUTH on a
north-facing rock face: rock jambs, lintel and shoulders standing out of the face, and a short tunnel inside darkening to a
black back (`tunnel = false`: frame only, over town/TownTerrain's own recess). Placed: the quarry trail's three rock doors
(the drift - now on a rock outcrop `{ 96, -300, 144, -208, 46 }` behind its door -, the fog flats on the ledge, the Ore
Hall's quarry passage; the rock skins skip the openings) and Ember Cave's mouth in Cinderstep. Not done here (other
owners / not a door): the sea route's Gull Rock mouth (`plus:sea_s1`, ROAD); the outdoor areas' exits on the camera side
(the paths run off the bottom of the view; a gateway there would stand between the camera and Wes).

**Buildings at angles**: 2-4 buildings per town turned 8-24 deg (doors within 15-18 deg of the camera; the turned kit's
collision is assets r2b's circle field): Driftwood (rest house +12, elder -18, net loft +10, shack -24, boathouse +15),
Saltwind (fisher +15, net loft -20, shack +24, boathouse -15), the canal (villa -20, tower +15), the market (stall shed +20,
water tower -12; the two shops stay square - turned, their step-out spots fell off the loading terrace's curbs), the
Day-Care (herb cottage +14, feed shed -20), Cinderstep (kiln house +15, forge -20; the smelter and the upper house tried turned and kept square - they narrowed the tier walks).
`polish/PolishRelief.pads` grows a turned building's pad to its turned footprint. Tests that held every building at
f 0 (polish1 / polish2 / interiors1 / plus12, all areas of this round) now allow 25 deg. Window and lamp pieces stay
catalog pieces (for the LIGHTS round). Walked: every + building door of the six towns walked in and out from the street (`polish4` PART WALK, SPEED 6, FIXTURE Lv 70-72 team, wild encounters skipped): the Day-Care 2 + out to Agate, the canal 2 + out to Phenac, the market 2 + out to Pyrite, Saltwind 3, Driftwood 3 (the sailor fought and beaten), Cinderstep 5 (the two upper-tier doors by PART CS4, tier by tier - the WALK part's level-blind BFS finds no path up the stairs); the drift: out of hm_cave into the quarry and back IN through the framed mouth.

<a id="1614-round-9"></a>

### 17.21 DISC HUNT round 1 (2026-12-17): the disc's uncovered assets, its ANIMATED SETS by reference, THE GLASS ANNEX

User (2026-12-17): "Check OTHER MAPS in the original game for ASSETS we might not have extracted or be using yet, and use
things like the UFO, the SLIDERS and TUNNELS from REALGAM TOWER and its assets etc to create NEW AREAS and NEW QUESTS."

#### 17.21.1 The survey: every room archive vs the catalog

How (scratch kit `colosseum/dischunt1`, nothing in the repo): the cache index's 176 room records (cache 71) listed with
their static mesh, their small model sets (`rec.props`: the importer's skinned prop models with their own clips) and
their big sets' moving parts (`rec.ambient`), against the rooms the catalog cuts from (`lua/survey.lua` ->
`out/survey_rooms.txt`); every animated set rendered at three frames of each clip (`sheet` MODE=sets ->
`shots/sets_a_*.png`, `sets_b_*.png`, the joints' paths printed); rooms nobody had cut from viewed whole (MODE=roomv) and
their textures dumped (MODE=tex, scratch only).

**Covered before this round** (catalog cut rooms, 17.3 + later themes): M1_out, M2_out, M3_out, M3_cave_1F_1, M4_out,
M4_subway_B2_1 / B3, S1_out, S1_shop_1F, S2_out_1..3, D2_out, D4_out, D4_casino_colo, D1_out, D1_garage_B2_2, the
interiors of 17.3 (M1_houseB/C, M2_hotel/police/guild/shop/houseA, M3_houses/pc/shop/shrine, M4_kanpo/junk/shop/houseA)
and the dress textures of a few more (D1_labo_B1, D4_dome_1).

**The gap list** (what the disc has that no + room used):

| Where | What (animated sets: set number, clips) | Status after this round |
|---|---|---|
| M4_out (the Under) | set 8: the **UFO** platform - railed wooden deck, lever (clips 1-2), LIFT-OFF / LANDING (clips 3-4, 70 frames, the deck rises / sinks 30 u on joint 1) | **used**: the freight UFO (DiscSets ride, Ride9's rider rule) |
| D4_tower_1F_1 / D4_tower_2F | set 3: the tower's **CAPSULE LIFT** in its glass TUBE (joint 2 rises 40 u, clips 3 / 4 = up / down, 69 frames); sets 1-2: tall double doors (open / close) | **used**: the TUBE LIFT (ride); doors not yet |
| D4_out_2 (Realgam front, the "ride room") | set 1: the ride CAPSULE (27 clips = the 27 dome-to-dome routes; its joints run through the tube network - posed far from its bounds, not drawable on a sheet yet); static: the dome ENTRANCE PLAZA, statue fountains, urn lamps, posts, the GLASS TUBES (hub to hub, 690 u) and TUBE HUB domes | static pieces **cut** (realgam2); the 27-route capsule not used (a route player is the next step) |
| D4_tower_2F (capsule hall) | static: stepped capsule PEDESTAL, CAPSULE, glass PILLARS; 51 textures (checker floor, marble, arched frieze, moulding, carpet) | **cut** + textures used by reference (slider hall) |
| D4_casino_colo | sets 1-2: the colosseum's **CEILING CAPSULE** (drops 90 u, joint 3) | not used (a second capsule ride) |
| D4_dome_9 | sets 2-5: round **SHUTTERS** turning (clip 2, 17 f); sets 6-8: hex **DOME DOORS** splitting open; set 9: **PISTONS** | **used** (loops in the slider hall / lab) |
| D1_labo_B1 / B2 / B3 (Cipher lab) | set 8 / 10-12: **GLASS CYLINDER DOORS** (clips 1-2); sets 3-7: lab doors; static: round lab PODS over floor wells | **used**: the RIG (loop) + lab pod (cut) |
| D1_garage_1F, D2_pc_1F, M?_pc | the **PC TERMINAL** with a live screen (one 149-frame clip, 23 joints) | **used** (loops) |
| D1_out | set 8: louvred **BLAST SHUTTER** (open / close, 40 f) | not used |
| M4_subway_B2_1 | set 3: the **GLASS-RAILED LIFT** (rises 240 u over 179 frames); sets 1-2: hanging rail gates | not used (a long in-room lift) |
| M4_enter_1F / M4_out_2 | the Under's entrance **LIFT** platform with its hazard-tape gate (4 clips) | not used |
| M4_bottom_1F | set 1: sliding stone **WALL DOOR**; set 2: the sand floor with its PIT (299 f) | not used |
| M1_gym_1F / B1 | the Phenac gym's white **CAPSULE LIFT** (sinks 22 u, 35 f) | not used |
| M2_building_1F | set 3: a second railed **PLATFORM LIFT** (as the UFO, sinks 36 u) | not used |
| M2_out | set 10: the windmill's **ROTOR** (3 blades, 300 f) | not used |
| M2_windmill_1F | sets 1-5: **GEARS**, crank, lever box | not used |
| M1_stadium_1F | sets 1-2: blue / green stadium doors | not used |
| S2_out_2, S2_building_* | Snagem's red **CIPHER-S DOOR**, rusted gates | not used |
| M2_cave_1F_2, M4_labo_B1 | mine doors, the Under lab's black doors | not used |
| M1_carde_1 | glass **SHOWCASE** doors (Phenac's card shop) | not used |
| M2_guild_1F_1, M1_houseA_1F, M2_hotel_1F | a **BOOKCASE** that slides aside, a turning office **CHAIR**, a wall hanging | not used |
| dnakey | the DNA-key puzzle's floating glyph frames / orbs | not used (not a field prop) |
| kakutyou1 / kakutyou2 | two room archives no script links: a green forest clearing under a sky dome (524 joints, tall trees, a stump) and a small one | not used - **candidates for E10's Green Age valley** (section 9 #20) |
| D2_cloud_*, D2_magma_*, D2_valley_* (Mt. Battle zones) | big moving parts (clouds, lava); valley / cloud floors | partly cut (D2_out only) |
| Realgam domes D4_dome_1..11, D4_tower_1F_2/3 (casino) | domes' arenas, the slot-machine casino hall | not cut (casino furniture is a good interior set) |
| Snagem interiors S2_bossroom_1, S2_snatchroom_1, S2_hallway_1 | the hideout's rooms | not cut |

Kaminko's house and its gadgets, Gateon and the S.S. Libra are not on this disc (they are the later game's). The disc's
"UFO" is the Under's railed freight deck (M4_out set 8) - there is no flying saucer model.

#### 17.21.2 `plus/dischunt/DiscSets.lua`: the disc's animated sets placed by reference

A + room (`discSets = { ... }`) or a quest (`discSets` entries with `inRoom = "<disc room>"`, for disc rooms) stands any
disc room's prop set as a FieldProps actor (the player's cache files; nothing in the repo) and plays its OWN clips at the
game's set rate (0.5 a tick = 30 frames a second, models/PropAnim):

```lua
discSets = { {
  id, room = "<disc room>", set = n, x, y, z, f?,     -- the set's anchor (default: the rest bounds' bottom centre)
  mode = "loop" | "still" | "near" | "ride",          -- loop a clip / hold a frame / open when Wes comes near / carry Wes
  clip = n?, frame = n?, rate = fps?, near = { r, open, close }?, when = cond?,
  ride = { var = "ns.name", joint = k, deck = u, rest = { clip, frame },
           depart = { value, clip, fly = { dx, dy, dz, s } }, arrive = { value, clip, from = { dx, dy, dz, s } },
           step = { x, z } },
} }
```

A RIDE: Wes (and Rui when shown) ride the set's joint by models/Ride9's rule (rider world = carrier world x carrier joint
x local; the local place = the anchor + deck over the joint's rest position). The quest script only sets the var
(`p.setVar("ufo", 1)`) and waits for it to fall back to 0; the module plays depart = Wes put aboard, the set's own clip,
then the fly-off (the actor moved by (dx, dy, dz), eased); the script fades and warps with the var set to the other end's
arrive value; the next room's set comes in from (dx, dy, dz) with Wes aboard (only once the room is SETTLED - no warp fade,
an assembled room's ground entered: the field spawns Wes again then), plays its landing clip, he steps off at `step`. A
room change lets riders go without a world update. One hook line in `hm/HmGround.tick` ("-- dischunt1"; every room, disc
or +). Pure parts (origin, anchor, frame, the ride's phase machine, validation, the entry lookup) are tested.

#### 17.21.3 New catalog theme `realgam2` (10 cut definitions)

`tube_run` (Realgam's glass tube hub to hub, 690 u, tris pick: 1,415 triangles), `tube_hub` (the white dome where four tubes
meet), `dome_plaza` (the entrance plaza with its two statue fountains, urns and posts: 7,080 triangles - a hero piece),
`statue_fountain`, `urn_lamp`, `plaza_post` (D4_out_2); `capsule_pedestal`, `tower_capsule`, `glass_pillar` (D4_tower_2F);
`lab_pod` (D1_labo_B1). One line in assets/Catalog.lua (`C.THEMES[#C.THEMES + 1] = "realgam2" -- dischunt1`); no existing
entry changed. Sheet: `dischunt1/shots/sheet_realgam2b_1..2.png`.

#### 17.21.4 THE GLASS ANNEX and "The Annex Line" (section 9 #36, chapter I6b)

**Story** (original): before Realgam opened, Cipher's research team tested its machines in an ANNEX on a desert mesa east
of the tower - Realgam's white domes and glass tubes - supplied at night by a freight UFO from the Under. MECHANIC TALLO
(a disc worker row) has the freight deck but no route disk; a CIPHER COURIER still carries the ANNEX DISK. New villains:
the courier, the landing's GUARD, an ANNEX RESEARCHER, an ANNEX ANALYST and DIRECTOR ORMAND, whose calibration rig
"measured every Shadow heart Cipher ever made" for Realgam's show. Side quest `dh1` (journal steps, map markers).

**Gate and place in the chapter list**: the Under's lab chain (disc flag 1101, read only) + three circuit badges - the
LQ02 / LQ03 point; proposed as interlude **I6b "The Annex Line"** (The Under; 1101 -> before Realgam 1117), optional as
every interlude (3.2). The ANNEX DISK is a key item through LegendKeys' pattern (`legendKey` on quest dh1, + row
0x7E60, owned = `dh1.key`; a save that already rode keeps it) - it gates the UFO deck.

| Room | What | Disc assets by reference |
|---|---|---|
| The Under (M4_out overlay `M4_out_dischunt1.lua`) | TALLO's FREIGHT DOCK on the street lane: the freight UFO (turned 90 degrees to fit between the lane's people and the terminal), TALLO, the COURIER (sight battle), the deck trigger | M4_out set 8 (the UFO) |
| `plus:annex_dock` ANNEX LANDING | a mesa landing pad; the UFO lands / lifts off with Wes and Rui; the dome ENTRANCE PLAZA, the TUBE HUB dome (the door into the annex), glass TUBES to the horizon east / west / north, far hubs, urn lamps, posts, a sphere tank, columns, crates; the GUARD | D4_out_2 sand / marble / checker textures, realgam2 pieces, realgam / cipher_lab pieces, the UFO set |
| `plus:annex_slides` SLIDER HALL | Realgam Tower's look (checker floor, arched frieze, marble, carpet); the SLIDERS: the wide RETURN SLIDER always runs south, the WEST SLIDER runs south until its GENERATOR is charged by an ELECTRIC-type POKeMON (TYPE PUZZLE `generator` + `act = { belts }`, the ORRE RANGERS lend one) - then it carries Wes north; the RESEARCHER; the TUBE LIFT up | D4_tower_2F textures, D4_tower_1F_1 set 3 (capsule lift), D4_dome_9 sets 3-4 (turning shutters), D1_garage_1F set 3 (terminal), realgam2 pillars / pedestal / capsule / pods / urns |
| `plus:annex_lab` ANNEX LAB | the lab's white panels; the TUBE LIFT rises out of the floor; the RIG = the lab's glass cylinder doors cycling + the dome's pistons (stop when the quest is done); terminals; the ANALYST; DIRECTOR ORMAND (talk -> battle -> the rig shut down: TM24 THUNDERBOLT + 2 FULL RESTORE) | D1_labo_B1 textures + set 8, D4_dome_9 sets 8-9, D1_garage_1F set 3, D2_pc_1F set 4, lab pods |

Trainers (`trainers/dh1.lua`, Lv 33-38, the 1101 point): COURIER (Murkrow, Koffing), GUARD (Houndour, Golbat),
RESEARCHER (Voltorb, Magnemite, Porygon), ANALYST (Hypno, Electrode), DIRECTOR ORMAND (Porygon2, Magneton, Xatu,
Electabuzz). Text `text/en/dh1.lua` (+ `dh1_items.lua`: the disk's name). Files: `plus/dischunt/DiscSets.lua`,
`assets/catalog/realgam2.lua`, `data/quests/dh1.lua`, `data/trainers/dh1.lua`, `data/text/en/dh1.lua`,
`data/text/en/dh1_items.lua`, `data/overlays/M4_out_dischunt1.lua`, `data/rooms/annex_dock.lua`, `annex_slides.lua`,
`annex_lab.lua`; one line each in `hm/HmGround.lua`, `assets/Catalog.lua`, `data/manifest.lua`. Test:
`tests/colosseum_dischunt1_test.lua`.

<!-- dischunt1: 17.21.5 played results below -->

#### 17.21.5 Played in the real app (DISC HUNT round 1)

Kit `scratch_claude/colosseum/dischunt1` (path map of RELOCATED_README applied; cache 71 from shared_cache71, then 72 from
shared_cache72 after STORY r59's bump - no import, no IMPORT_LOCK). Real save: slot 1 = the LQ02 / LQ03 point (`out/slot2_under_r9`,
STORY r32 d32b_s02: the Under after 1086 + 1101). Parts `app/parts_dh1.lua` (DHLOOK / DHVIEW / DHNPC / DHPLAY), run
`dh.ps1 -Part DHPLAY` (HEAL=1 BACK=1 APPCAP=200000). Travel at SPEED 4; every ride, the slider and the judged frames at SPEED 1.
FIXTURES (logged): circuit badges 1-3 (no save holds three at the 1101 point - as LEGENDS r3 / r4); a heal before each
annex fight (the auto-battler does not use the bag); AID: Wes put on the street lane (the save stands on the south walk, a
stop of the disc's own UFO line).

The final run, end to end and back (`shots/dh_p*.png`; run 1 in `shots/run1/`):
* GATE: before the badge fixture TALLO is not on the lane; after it he is.
* LOCK: the deck trigger carries the ANNEX DISK condition - no ride is offered without it (the walk in the proof run
  stopped short of the deck's middle, at (-76, -32); the condition itself is the lock).
* TALLO -> the COURIER (sight battle, won) -> TALLO: the ANNEX DISK (KEY ITEMS, `PlusItems.has("annex_disk")` true) ->
  the deck: YES -> the UFO's own lift-off clip with Wes and Rui aboard, the climb north out of the Under (dh_p04_ufo_ride_01..09),
  the fade, the ANNEX LANDING: the UFO comes in from the south sky and plays its landing clip (_10..21); Wes steps off at the pad.
* The GUARD (sight battle, won) -> the dome door (the plaza's stair into the hub, dh_p06) -> the SLIDER HALL: the west
  slider unpowered pushes Wes back south (dh_p08); the GENERATOR: ELECTRIC - the party's PLUSLE charges it, lamps green (dh_p09;
  with no ELECTRIC type the ORRE RANGERS lend one, the kit's rule) -> the west slider turns: Wes rides it from z 100 to z -110 (dh_p10_*) -> the RESEARCHER (won) ->
  the TUBE LIFT: the capsule rises with Wes in the glass tube and on out of sight (dh_p13_01..08) -> the ANNEX LAB: the
  capsule rises out of the floor flush (dh_p13_09..10, dh_p14) -> the ANALYST (won) -> DIRECTOR ORMAND (talk, battle won) ->
  the rig stops; TM24 + 2 FULL RESTORE; quest done (dh_p15 / dh_p16).
* BACK: the tube down (the capsule sinks into the floor, then descends into the slider hall, dh_p17) -> the RETURN SLIDER
  south (dh_p18) -> out of the dome -> the pad: the UFO lifts off and lands back on TALLO's deck in the Under (dh_p19, dh_p20).
* Riders: the module's log shows each board / step-off; a room change lets riders go without moving them (run 1's bug:
  the old room's carrier moved Wes in the new room); arrivals wait for the room to settle (the assembled room's ground
  spawns Wes again).
* Found and fixed while playing: trigger boxes are HALF extents (`w` / `d`, PlusField) - round 1's triggers were twice
  their size and the deck asked again right after the landing; the deck moved / turned 90 degrees to keep clear of the
  lane's people and the terminal; the dome door moved out of the hub's collision.
* Vanilla: the appdata's non-+ files unchanged apart from the cache copy, the launcher's options / news and the + model
  import metas (`out/vanilla_sha1_start.txt` vs `_after.txt`); slot 1 restored to its round-start copy (`out/slot1_orig_dh1`);
  the end state kept as `out/slot_dh_final_end`.
* Tests: `tests/colosseum_dischunt1_test.lua` (59 checks); the whole colosseum suite 171 / 171 (`out/tests_dh1_final.json`).

**Left for later**: the D4_out_2 ride capsule's 27 routes (a route player would make a real dome-to-dome tube trip); the
other lifts of the gap list (the subway's 240 u glass lift as an in-room two-level lift needs a deck level that moves with
it); the slider's chevrons are GymMech14's original belt (it points its V toward the camera while it carries north - a
GymMech14 detail for its owner); kakutyou1 as E10's Green Age valley; the casino hall's furniture; Snagem's interiors.

### 16.14 Round 9 (G-R2 / G-R3): what exists

| Piece | Where | What it does |
|---|---|---|
| GYM 2, Stand Rail Yard (STEEL, HOLLIS VARGA) | `gyms/gym2.lua`, `rooms/gym2_yard.lua`, `trainers/gym2.lua`, `quests/gym2.lua`, `text/en/gym2.lua`, `overlays/S1_out.lua` | a real building of Outskirt Stand: the freight car nearest the diner, entered by the Under train's sliding car door (`M4_train_1F` prop set 1, by reference: its open clip and the door sound); a NEW assembled hall dressed in the Stand's own textures by reference (the diner's rusty steel deck, the freight cars' corrugated siding, the diner's orange riveted strip, the Stand's round turntable pit as the dais); the open south side (16.4a); opens on badge 1 + disc flag 1071 (D-G1) |
| Puzzle engine for verticality (user feedback 2026-12-16) | `hm/HmGround` (`levels`, `ramps`, lifts), `hm/HmDress` (stairs), `hm/HmObstacles` (`lift`, `switch.step`, `act`) | raised levels and RAMPS (collision: a smooth slope, drawn as a flight of STAIRS in the room's own textures); an edge is never walked off (no drop over a step); LIFTS (`lift`: A on the platform rides it up / down at 18 u/s, Wes and Rui carried, `power` = a condition, a call lever); PRESSURE PLATES (`switch` + `step = true`: Wes's feet, latched by `flag`); levers and plates ACT on lists: `turns` (turntables), `toggles` (gates), `lifts`, `lights` (lanterns and dark-room pools); a lever's `flag` latches power; dark-room lantern pools that start `off` |
| Rail turntables | `hm/HmObstacles` kinds `turn` / `lever` (+ `HmModels`) | a turntable's rail section closes its gap; a switch LEVER (A, YES / NO) turns the turntables it names a quarter turn over 0.9 s (lever 3 turns two: the way back can lock); three yard workers wait on the way, the leader's barrier opens when all three are beaten; a STRENGTH boulder closes the spur to a tool chest (METAL COAT), a ROCK SMASH rock hides a spare part |
| HM02 quest "Off the Rails" | `quests/hm_strength.lua`, `trainers/hm_strength.lua`, `text/en/hm_strength.lua` | OLD HENNICK (disc character) by the freight cars once the Stand's story has reached Mt. Battle (D-G6): three track bolts from three crates around the Stand, a scrap thief (a + trainer who spots Wes), back to Hennick -> HM02 STRENGTH; his shed rests the party |
| Levels (playtest) | `trainers/gym2.lua` | on the real Mt. Battle checkpoint (party Lv 30-40) the 33-39 plan was too steep fight after fight: gym 2 is 31-34 / leader ace 37; gyms 3 and 4 then set to the story party at their gates (user decision: difficult, doubles kept): 39-42 / 45, 44-47 / 50, gym 1 29-31 / 34, with chosen moves and held items |
| GYM 3, Under Lamp Hall (GHOST, ODILE MARSH) + HM03 "Lamps of the Under" | `gyms/gym3.lua`, `rooms/gym3_hall.lua`, `overlays/M4_out.lua`, `quests/hm_flash.lua` | a DARK hall with fixed LANTERN POOLS (`dark.pools`, a hole per lamp in the darkness; a pool with `when` lights when the three trainers are beaten - the leader's dais); dressed in the Under subway's own textures; the door is the Under's house door panel in the wall left of the timber house by the south walk; TAM's quest: four dead lamps (lantern posts lit by their quest flags), the stolen oil, HM03 |
| GYM 4, Phenac Pump Hall (ELECTRIC, ILKA) + HM04 "The Last Ferry" | `gyms/gym4.lua`, `rooms/gym4_pumps.lua`, `overlays/M1_out_hm_surf.lua`, `quests/hm_surf.lua` | junction boxes (`lever` with `toggles`: each flips the sluice gates it is wired to), reservoir pools (SURF shortcut on a revisit); dressed in Phenac's own sandstone / glyph walls; JOSS's quest (whistle, valve, one ride, HM04). Its exterior door in Phenac is not placed yet |
| ROCK CLIMB field use | `HmGround` `levels`, `HmObstacles` climb | raised LEVELS `{ x0, z0, x1, z1, h }`: a floor on top, a wall to anyone below, an edge nobody walks off; a `climb` face (`f`, `w`, `h`, `d`) asks ROCK CLIMB and carries Wes up (or down) the steps over 1.6 s (his partner follows); the field-move canyon has a 30 u ledge |
| DEFOG field use | `HmObstacles` `fog` | a fog room (`fog = { radius, density }`): pale drifting layers leave ~30 u of sight; DEFOG (asked on arrival, again with A) rolls them away over ~1.5 s until Wes leaves; `plus:hm_fog` (the fog flats, over the ledge) |
| + moves in battle | `PlusMoves.lua`, `data/moves/plus_moves.lua`, `HmCore.moveId` | ROCK CLIMB (0x200: NORMAL 90 / 85 / 20 PP, 20 % confusion, TAKE DOWN's row and sequence by reference) and DEFOG (0x201: FLYING, evasion -1, WHIRLWIND's row and sequence) go into the field's in-memory battle data in + runs only; a POKeMON's move list holds the number; link stand-ins ROCK CLIMB -> STRENGTH, DEFOG -> WHIRLWIND. DEFOG's screen / hazard clearing waits for field-side state in the battle rules |
| Library pieces in the gyms | `rooms/gym2_yard.lua`, `gym3_hall.lua`, `gym4_pumps.lua` `props = { { piece = ... } }` | the halls' clutter is the asset library's disc pieces (section 17): the Stand's green drums, wagon-wheel crate, weathered crate, rusty block, wagon wheel; the Under's crates and barrels, crate stack, vent pipe; Phenac's palm planters |
| Same-room reload fix | `HmModels.model`, `HmGround.tick`, `HmObstacles.update` | a warp into the room Wes already stands in loads a new room object: the skinned obstacle models (water / deep / gates hold that room's textures), the assembled room and the obstacle state are rebuilt for it (was "Cannot use object after it has been released") |
| FLY to camps (D-G5) | `hm/HmFlyCamps.lua`, road stops `fly = <entry>` | on a FLY map the road camps Wes has seen get markers between their road's two town markers (a gold tent pip; the camp's name in the description box); town -> camp -> town direction hops in front of the disc's links (a copy); the pick is the field's room change to the road room's camp entry. R1's relay hut and R2's Dry Wash Camp |

**Gym exteriors (user feedback 2026-12-16: "entrances are not obvious")**: each gym is a real, signposted building
of its town built by the asset library from its town's building kit (section 17), with a lit entrance and the
town's own door panel: `overlays/M2_out_assets2.lua` building `gym1` (Pyrite, north plaza) -> `plus:gym1_hall`
entry 1, exit back at (-118, -242); `overlays/S1_out_assets2.lua` `gym2` (Outskirt Stand, the engine shed south of the
yard's turntable) -> `plus:gym2_yard` entry 1, exit at (174, 74); `overlays/M4_out_assets2.lua` `gym3` (the Under,
the closed subway terminus at the platform's west end) -> `plus:gym3_hall` entry 1, exit at entry 10 (-107, -340);
`overlays/M1_out_assets2.lua` `gym4` (Phenac, the pump house on the east terrace) -> `plus:gym4_pumps` entry 1,
exit at (132, 95). The halls' exits are the open south doorways (16.4a) and come back out of those doors; the
round-8 / round-9 bare door spots (a door panel in a wall, a freight car) are removed - no warp without a
visible building.

Proof (round 9's report, kit `scratch_claude/colosseum/plus9`): on the REAL story checkpoint at Outskirt Stand after
Mt. Battle (FIXTURES: badge 1, the party order), OLD HENNICK's quest was played end to end (three bolts, the scrap
thief, HM02, taught from the bag) and gym 2's whole redesigned puzzle (catwalk stairs, lever 1 and turntable 1, the
balcony stairs and the pressure plate turning turntable 2, lever 3 turning two tables, the gate, the freight lift up
to the stage) with all three workers beaten; the leader's double battle (four POKeMON) beat the auto-battler three
times on that party, so the badge / STRENGTH boulder / chest were shown with a FIXTURE party. ROCK CLIMB (the canyon
ledge), DEFOG (the fog flats), FLY to a camp (the R1 relay hut), ROCK CLIMB / DEFOG used in a real battle and the
same-room reload were played with fixtures. Gyms 1, 3, 4: frames of their puzzles (fixture warps); not played end to
end. Gaps: gym 4's and gym 1's step paths only partly walked by the harness (gym 3's aisle walls block the driver's
straight lines), DEFOG's battle side effect, the gym 2 leader on the real party, the gyms' exterior spots follow the
asset library's buildings (exits must track a moved building). (The open road's ORRE LOOK follow-ups, 15.13, moved to the ROAD agent; disc pieces / props moved to
the ASSET LIBRARY agent, section 17.)


### 16.15 Round 10 (2026-12-16): the wild intro, Wes's swim, gyms 1-4 played, locked gym doors

User requests, in their order, and what was built (real-app proofs in the kit `scratch_claude/colosseum/plus10`):

1. **WILD BATTLE INTRO (the GBA games' rule)**: a wild POKeMON never comes out of a ball. `PlusBattle.wildIntro`
   (called by `dressWild`, so every + wild battle - encounter zones, DEX routes, road biomes, SURF water, fishing,
   ROCK SMASH rocks, `p.wild` in + scripts - all start through `PlusField:startWild` / `PlusBattle.start`) rewrites
   the disc queue `{ wants, appear 1, Go!, appear 2, sent out, command }` (Intro38 order) to
   `{ "A wild X appeared!", appear 1, Go!, command }`: the foe's `appear` event - the one every send-out hook keys
   on (SnagFx1's ball OPEN / OUT sequences, Cam36 / Cam37 send-out shots, KoOrder1's roster) - is dropped and the wild
   POKeMON's actor is shown from the first frame (`fade = nil`, so the appear fade leaves it alone). While the line
   shows: its cry (field/Evo31.cry - the species row's cry id, the game's sound call) and the camera on it (the
   send-out's OUT shot of the Poke Ball pair by reference, without the ball). Then only Wes throws ("Go! X!").
   No battle file changed (the battle intro is the STORY agent's; everything sits in + code).
2. **WES SWIMS (procedural, on his own rig)**: `hm/HmSwim` poses his field skeleton every frame from its REST pose
   (read from the user's cache at run time; the module stores no disc data - it finds joint ROLES by the rig's
   shape: root, spine / chest / head, two arms clavicle -> upper -> fore, two legs from the IK effectors, coat
   flaps): SWIM = a front crawl (alternating arm circles overhead -> under the chest -> high-elbow recovery, a
   six-beat flutter kick with pointed feet, the body rolling with the stroke, head up, coat tails waving), body
   near-flat (84 deg) with a slow bob; TREAD (still) = upright-ish, sculling arms, an eggbeater leg cycle. The two
   blend by his speed (per-joint quaternion nlerp, smoothed); entering the water eases from the clip pose (0.35 s
   palette blend), leaving it ends the swim (room change). `HmUnderwater.TILT_ONLY` keeps round 8's tilted walk.
   Surfing stays a ride on the POKeMON (no surface swimming exists: water blocks walking).
3. **GYMS 1-4 PLAYED END TO END** on a REAL post-game story save (STORY checkpoint `m48a_post`: Outskirt Stand diner,
   party Lv 50-66, disc flags 1033 / 1071 / 1086 / 1101 set by the game) with real keys - FAST TRAVEL by the town's
   road exit, the gym door, the HM main quest, the puzzle, three trainers, the leader, the badge, the HM taught from
   the bag, its field use, and the walk out of the building. Fixed on the way: gym 1's ROCK SMASH rock stood in a 32 u
   pit (the gap in the quarry-passage wall had no floor: a `levels` strip added), so the quarry passage was unreachable.
   Results (harness `app/field_steps_r10.lua` parts G1-G4, SPEED 4, judged frames at 1):
   * GYM 1 (Pyrite): Outskirt Stand -> road exit -> FAST TRAVEL -> Pyrite -> the Ore Hall's door; MARA asks for her
     case; both plates, the stair, the brake lever, the ore hoist, three quarry hands, the case, BRANT (STRATA BADGE);
     HM01 from Mara, taught to METAGROSS from the bag; ROCK SMASH on the quarry rock; out through the south doorway.
   * GYM 2 (Outskirt Stand): HENNICK's bolts / scrap thief -> HM02 (taught to MILTANK); the rail yard's levers,
     turntables, pressure plate and freight lift, three workers, HOLLIS in doubles won on this party (RIVET BADGE),
     STRENGTH on the spur boulder; out of the yard. (The tool chest behind the boulder was not reached by the driver.)
   * GYM 3 (the Under, via the Pyrite building's lift past its attendant): three plates light three lamps, three
     trainers, ODILE (LANTERN BADGE); TAM's lamps + oil -> HM03 (taught to ESPEON); FLASH asked in the dark hall
     correctly refused while ESPEON had fainted. Fixed: (a) A in a DARK / FOG room offered FLASH / DEFOG even with a
     person in front - the leader could not be talked to (`HmObstacles.pressA`: talk first); (b) TAM never appeared:
     his offer waited for `visited = "M4_out"`, which the road's list never holds (the Under is not a world-map place)
     - the Under's story flag 1086 alone now; (c) TAM, his lamps and the oil stood on the south walk (y 25), a stop of
     the Under's UFO line only - moved to the street lane in front of the gym.
   * GYM 4 (Phenac): JOSS's whistle + valve -> HM04 (taught to MILTANK); the junction boxes, sluices, the lift, three
     trainers, ILKA (CURRENT BADGE; the first try whited out on a party still hurt from gym 3 - healed, it won). Fixed:
     JOSS stood under the town's raised walk (unreachable, Wes passes 33 u above) and the valve sat by the canal arch
     whose door took Wes away - both moved to the south plaza by the arrival / the gym door.
   Gaps / notes for other agents: gym 3's front pieces (lamps beside the door) nearly close the street lane in front
   of it (Wes squeezes past; west of the door is cut off from the east side) - ASSETS; Pyrite's building lift has a
   one-unit way between its attendant and a barrel - STORY / collision; the gym hall interiors show black void past
   their north walls from the default camera.
4. **LOCKED GYM DOORS SAY WHY**: walking into a gym door whose gate is not met shows the gym's own lines
   (`closed` - the story point it waits for; `closed_badge` - while the previous badge is missing), once per
   approach (`PlusField:lockedLines`, the door loop). A building's door panel now stays on its wall, shut, while
   locked (`HmDoor`: was hidden, leaving a hole). Gates (unchanged, D-G1): gym 1 = Pyrite visited + flag 1033 (the
   Pyrite Colosseum won); gym 2 = badge 1 + flag 1071 (Mt. Battle reached); gym 3 = badge 2 + flag 1086 (the Under's
   lab chain begun); gym 4 = badge 3 + flag 1101 (the Under's lab chain done, before Realgam). `hm.circuit_open`
   still opens all four for tests.

Tests: `tests/colosseum_plus10_test.lua` (the wild queue / actors / cry, the rig's roles and stroke, the swim's
blend / start / stop, the locked lines and door panel, the repo gyms' gates and lines, gym 1's gap floor).


### 16.16 Round 11 (2026-12-16): gyms 5-8 after the credits, HM05-HM08, + Shadow POKeMON, r10 leftovers

What was built (kit `scratch_claude/colosseum/plus11`; every gym is a NEW assembled hall in the ORRE LOOK, the south
side open with the doorway there (16.4a), doors facing the fixed camera, placed by the collision-fit pass with the
user's rules (`app/fit11.lua`: clean floor, no NPC / walker / door / entry / approach under or hidden behind it, nothing
cut off); gyms open **after the credits** (disc flag 1144, `{ credits = true }`) and badge N-1 (D-G1); the HM quests are
post-credits main quests that open on arrival (D-G6); givers are disc characters by reference (D-G7)):

| # | Building (overlay) | Hall (room) | Puzzle | Trainers / leader (doubles) | Badge | HM quest (giver) |
|---|---|---|---|---|---|---|
| 5 FIRE | **EMBER STATION**, Mt. Battle's plaza, west lawn (`overlays/D2_out_gym5.lua`, Realgam kit) | `plus:gym5_ember`, Mt. Battle's magma-cavern sheet (D2_magma_1) by reference | the VENT ROW (three steam vents on their own rhythms, one per gap); the LAVA CHANNEL's bridge vent that hardly stops - push the STRENGTH boulder two cells onto it (the cap latches, `flag`); the service lift up to the observation deck behind the heat shield | 3 surveyors Lv 52-55, TAMAR ASHBY 55-57 | CINDER (ROCK CLIMB) | HM05 "Survey Lines" (PELL: three survey stakes on the plaza's lawns) |
| 6 FLYING | **WINDWARD GYM**, Mt. Battle's plaza, east lawn (`D2_out_gym6.lua`, Agate kit) - 16.2's "Mt. Battle side trail" | `plus:gym6_wind`, Mt. Battle's valley sheet (D2_valley_1) | WIND FANS blow through the gaps of two cross walls; each fan switch turns one fan off and the one behind back on; a CATWALK (20 u) up a ramp with its own crosswind fan; the TOP TIER (36 u) behind a wind screen | 3 sky trainers Lv 54-57, WREN ADAIR 57-59 | GALE (DEFOG) | HM06 "Clear Skies" (OLD TOBIN, up from Agate: his lookout bell, the SWABLU count) |
| 7 ICE | **SALTWIND ICE HOUSE**, Saltwind Cove's south-west sand (`rooms/saltwind_cove.lua`, "-- plus11" lines, port kit; not yet seen in the app: the cove's warp hung once in this round's fit run) | `plus:gym7_ice`, the Cipher lab's cold rooms (D1_labo_B1) | ICE SHEET 1: slide until a pillar or wall stops you; the far gap is reached only by stopping on the right pillar (N, W, N, E, N - proven by the test's slide simulation on the room's own collision); the SEA POOL channel (SURF); ICE SHEET 2 with one pillar | 3 fishers Lv 56-59, MAREN TULL 59-61 | FLOE (DIVE) | HM07 "The Sunken Net" (CORA: three net pieces, the net thief) |
| 8 DRAGON | **HIGHMESA WIND ARENA**, the Cipher Lab's mesa, south-west of the fence (`D1_out_gym8.lua`, Realgam kit) | `plus:gym8_arena`, Realgam's dome sheet (D4_dome_1) | a FOG room (DEFOG); TIER 1 (30 u) by a stepped ROCK CLIMB face; its BRIDGE slab rises when the STRENGTH boulder weighs down its plate; TIER 2 (60 u) by a second climb face; the Elders' wind gate | 4 nomads Lv 59-63, ELDER SAYRE 62-65 | CREST (FLY) | HM08 "Wings over Orre" (SABLE: three relay letters to Agate, Pyrite, Phenac) |

* **New puzzle pieces** (`hm/HmGym11.lua`, obstacle kinds `ice` / `fan` / `vent`, validated by PlusContent): ICE slides
  Wes the way he set off (four directions) until a wall, a person or the ice's end; input is ignored while sliding. A
  FAN blows along its facing over a strip (`len`, `w`, `speed`), shown by translucent wind streaks; levers switch fans
  with `fans = { ids }`; `off` = a condition that stops one for good. A VENT blasts on a cycle (`period`, `burst`,
  `phase`): while it blasts it blocks and throws Wes out of its circle (translucent steam column); a STRENGTH boulder on
  it CAPS it, and with `flag` + `boulder` the cap latches across room loads. Original models (grate, fan frame with a
  red / green lamp, ice sheet) in the ORRE palette.
* **Rest stops**: every HM05-HM08 giver offers a rest once his quest is done (as OLD HENNICK's shed): the post-credits
  gyms are long and have no healer inside.
* **Levels**: the real post-game party (STORY checkpoint m48a_post after gyms 1-4) is Lv 50-68. Round 11's first
  table (58-64 / 68-74, the plan's values) whited out that party on gym 5's first trainer; the five-strong Tamar team at
  57-60 beat a fully healed party; the shipped values are the table above (leaders 4 POKeMON, doubles, chosen moves,
  held items). The rematch rule (G7) adds levels later.
* **Item fix**: gyms 1, 3 and 4 gave their leaders item ids 238 / 242 / 247, which are no items on the disc (Hard Stone,
  Magnet and Spell Tag are 204 / 208 / 213 - the disc's own item table, checked by name in the player's cache).

**+ SHADOW POKeMON** (`PlusShadow.lua`; goal 3): the port reads a Shadow through one number, its Shadow id
(Battle19's `monShadow` -> the aura, the "There's a SHADOW POKeMON!" line, balls = the SNAG; Battle20's heart rows ->
shown moves / Shadow Rush / heart changes; Heart44 / Field20 / Summary45 / Relic29 -> walking purification, the
gauge, the Relic Stone). A + Shadow gets an id above every disc row (1024 + the roster index of
`plus/data/shadow/roster.lua`) and rows in those in-memory tables while a + run is loaded (catch rate = the species'
rate from the player's disc, legendaries 3; heart 30-70 by level, legendaries 80). A + trainer POKeMON with
`shadow = "shXX"` is a Shadow in its battle (PlusBattle.inject); a snag sets the + flag `shadow.snag_<id>` and the
POKeMON keeps its + id in the + slot (purified by the disc's own systems); a snagged Shadow is never a Shadow in that
trainer's later battles. Vanilla runs install nothing.

**Leftovers from round 10**: the Under as a + FAST TRAVEL place follows the VANILLA rule (`PlusUnder11.lua`): the disc's
Under marker (floor 0x7A, "M4_out_2") shows once its place flag 2574 is set, and the game sets it itself - M4_out_2's
room setup the first time Wes rides M4_enter_1F's lift (144) down (STORY r52's finding); a + run plays the same rooms, so
the flag comes the same way and nothing fakes it. The + part is only the + road record (RoadNet's "visited" that + FAST
TRAVEL also asks for): once flag 2574 is set, "M4_out_2" counts as visited (a save whose ride came before the + record
would miss it otherwise). Round 10's saves reached the Under by Pyrite's building lift only, so they never had the flag.
gym 3's street
lane: the gym sign and lamps pulled back against the facade (`overlays/M4_out_assets2.lua`, "-- plus11" lines). The
Phenac gym's exterior was not moved (the inner water-ring decision is the user's).

Played (real app, kit plus11, SPEED 4 with judged frames at 1, the real post-credits save after round 10's gyms 1-4):
gym 5 + HM05 and gym 6 + HM06 END TO END (FAST TRAVEL to Mt. Battle, the quests, HM taught from the bag, every puzzle
step, all trainers, TAMAR / WREN in doubles, the badges, the walk out); the + Shadow snag (roads2's Wash Depot peon's
Shadow HOUNDOUR: aura, Shadow Rush shown, SNAG BALL, snagged - fixtures: 10 Ultra Balls, the peon's other POKeMON
left out after its KOFFING exploded twice); gym 1's quarry passage re-walked to the quarry trail; gym 3's street lane
walked both ways past the door; FLASH lighting the Lamp Hall; gym 8 partly (the locked door's line for real; with the
test flag: DEFOG clearing the arena, the first nomad - the harness stood 1 u too far from the climb face). Gym 7 not
entered. The Under's lift 144 (M4_enter_1F) was not ridden by the harness, so the vanilla flag stayed unset and the
FAST TRAVEL map (correctly) did not offer the Under.

Tests: `tests/colosseum_plus11_test.lua` (geometry, the ice slide on gym 7's real collision, fans, vents and caps, the
+ Shadow rows / inject / snag flag, the repo's gyms 5-8 data, the item-id fix).

### 16.17 Round 12 (2026-12-16): CINDERSTEP, the volcano town - and the Ember Station moved there

User (2026-12-16): "Can we create a NEW TOWN near MT. BATTLE, similar to the LAYOUT of AGATE but with LAVA instead of
WATER, with STEPPED mountain / volcano-side areas, and MOVE the FIRE GYM there." Kit `scratch_claude/colosseum/plus12`.

**Agate, studied from the disc** (M3_out: a high render and its collision's floor heights, kit `shots/r12_agate_top.png`,
the `AGATE` part's height map in `app.log`): the way in is a long plank bridge over the water at the south-west; the
POKeMON CENTER stands just inside, mid-way along the lowest tier; the village climbs in tiers cut by cliff faces and
joined by wooden stairs; a stream comes down a big fall on the east side, zig-zags across the tiers and drops over each
tier's edge, crossed by small plank bridges, into the water along the south and west; houses sit on the terraces (three
on the upper west tier); the landmark (the hollow tree, the Relic Stone) and the elder are at the top.

**CINDERSTEP** (`rooms/cinderstep.lua`, `plus:cinderstep`, an assembled `canyon` room; original layout, ORRE LOOK by
reference): the same structure with lava for water -

| Tier | Height | What is there |
|---|---|---|
| T0 entrance | 0 | the plank BRIDGE over the LAVA MOAT (the way in from R5), the POKeMON CENTER and the CINDER SUPPLY mart side by side, a deck, a lava pond, the town sign, the ridge warden, a boy, a hiker |
| T1 | 24 | the KILN HOUSE (a potter's family: CHARCOAL), the smelter shed, the lava's zig-zag with a plank bridge, the smith's warm corner |
| T2 | 48 | the upper west houses (the GLASSBLOWER's open), a neighbour, PELL (after the credits) |
| station terrace | 60 | the EMBER STATION (gym 5) on its own terrace, its door to the camera, nothing behind or in front of it |
| T3 | 72 | the ELDER's LODGE, the CINDER STONE shrine and its keeper, the VIEWPOINT deck and the lookout, the crater pool |
| mountain | 80 / 104 | the land rising north (crags, pines, a cinder vent) and the spring rock the big lavafall pours from |

The LAVA: the spring rock's fall (104 -> 72) into the crater pool on T3, a channel south through T3 (bridge), a fall to T2,
the channel through T2 (bridge), a fall to T1, the zig-zag west across T1 (bridge), a fall to T0, the channel (bridge) into
the MOAT along the south. Lava BLOCKS walking (ground `blocks`, as water; the test samples every lava surface); no
encounter zones in town. Stairs: four wooden flights (HmGround ramps). Gorge walls of cavern rock east and west (170 u),
the floor and cliff faces from Mt. Battle's magma-cavern sheet (D2_magma_1), bridges / decks from Agate's planks (M3_out),
buildings from the Agate / Pyrite / Realgam kits, people and pieces from the disc, rocks / pines / vents from the round-3
originals. Interiors (south-open, dressed by `data/dress/cinderstep.lua`): POKeMON CENTER (`pc_agate`: the nurse heals across
the counter), CINDER SUPPLY (`mart_wood`: the disc's mart window through p.mart), KILN HOUSE, GLASSBLOWER'S HOUSE, ELDER'S
LODGE. 9 people outside, 5 inside; items: CHARCOAL (potter), FIRE STONE (the elder, once the view has been seen), hidden
PP UP / RARE CANDY / MAX ETHER on the far banks over the bridges. CAMERA RULE (16.4a): every building faces the camera
(f 0), doors south, the test checks that no building hides a person or a door from a camera looking down 0.4 rad (the
field's default is 0.85) and that nothing stands in front of a door.

**plus/town/TownFx** (new; hooked by "-- plus12" lines in hm/HmGround): a room's `fx = { lava, discs, falls, vents,
embers, glow, volcano, haze }` drawn: lava surfaces (ROAD round 3's look - hot core, crust plates, a pulse - copied, not
shared, so ROAD's module can change freely), LAVAFALLS (a lip over the tier edge and a sheet pouring down the face, flowing
downward), additive GLOW on the rock around every lava piece and halos at the falls, HEAT SHIMMER (not on LOW), rising
EMBERS (rate by lava area, fewer on LOW), smoke from vents and the falls' feet, a warm HAZE, and the VOLCANO (an original
cone with glowing rivulets, crater glow and plume, own far projection) far to the north. The field keeps the camera's
pitch >= 0.12 rad (and its default is 0.85), so the cone is placed for the VIEWPOINT: the trigger at the T3 rail asks
"Look up at the volcano?" and lowers the camera (p.camera) - the whole mountain, the crater glow and the plume.

**The way in** (`plus/town/TownLink`, applied to the LOADED content by one "-- plus12" line in PlusContent.load; ROAD's
files untouched): on R5 (the Valley Road) at road units x 260, z 23,050 (the volcanic stretch, the volcano's side, ~2,450
u before Mt. Battle) a door `to_cinderstep` (r 16, h 4000) into the town's entry 1, open once Mt. Battle is reached
(disc flag 1071) or visited in this + run; a new R5 entry beside it (x 196, facing the road) whose number is written
into the town's `to_road` door; road decor rows (a weathered signpost, gate posts, two lamps) and a stop
`cinderstep_turn` ("CINDERSTEP TURN-OFF").

**FLY / FAST TRAVEL** (`plus/town/TownMap`, installed from HmGround.tick): a room with `townMap = { near, dx, dy, entry }`
becomes visited (+ road record) the first time it loads and then has its own marker on the world map (up and right of
MT. BATTLE's), with links to and from that place, its name in the description box, and the pick = the room change to
entry 7 (the plaza). Works in FLY and in the road's FAST TRAVEL.

**GYM 5 moved**: `overlays/D2_out_gym5.lua` removed (building, PELL, his stakes; the manifest line says so), the station is
a building of the town (`gym5` id kept: `gym5.*` flags, trainers, quest unchanged), the hall's way out = entry 8 on the
station terrace, `gyms/gym5.lua` place = plus:cinderstep, quests gym5 / hm_rock_climb `where` = the town, PELL's three
stakes on T0 / T1 / T3. Gate unchanged: after the credits with badge 4 (the locked line before).

**The Ember Station's HALL, a real place** (`rooms/gym5_ember.lua`, puzzle untouched - the test checks every piece's spot):
110 u cavern-rock walls (the camera never sees past them; before: 34 u walls with black above), the station's panels as a
22 u wainscot band, hazard-bar tops, a steel bridge deck and heat shield, the LAVA CHANNEL animated (TownFx), lava TRENCHES
along both side walls fed by falls over the vent row's wall, a LAVAFALL down the north wall into a pool behind TAMAR's
deck, rock steps at the deck's corners, basalt, cinder vents with smoke, wall lamps and warning bars, a warm light
(`ground.light`: amb / sun / point lights) and a smoky red-brown past the porch (`ground.clear`), embers and haze.
**User decisions applied this round (2026-12-16)**: (1) post-credits gym levels 52-65 kept; (2) the post-credits LEADERS
field MORE POKeMON than gyms 1-4's (4 each): TAMAR 5 (+ MAGCARGO 56), WREN 5 (+ PIDGEOT 58), MAREN 6 (+ DEWGONG 60,
CLOYSTER 61), SAYRE 6 (+ KINGDRA 64, GYARADOS 64), doubles kept; (3) HM quest givers do NOT heal: the rest offers of PELL,
TOBIN, CORA, SABLE (round 11) and OLD HENNICK (round 9, his offer and the heal at the end of his quest) are removed;
(4) PP: nothing added (used PP comes back only by items or healing, Items51.PP_CARRY).

**Played** (real app, kit plus12, travel at SPEED 6-8, judged frames at SPEED 1; the post-credits save after gyms 1-4
(round 10's `slot_after_g4q`, the r11 G5 start)): FAST TRAVEL to Mt. Battle (west lawn now empty) -> DRIVE onto R5 ->
the CIPHER RIVER PATROL road event fought on the way -> on foot to the CINDERSTEP TURN-OFF (stop banner, signpost, gate
posts, lamps) -> the gate -> the bridge -> the warden -> POKeMON CENTER (party of three fainted healed across the counter)
-> CINDER SUPPLY (BUY / SELL / QUIT) -> up the stairs -> KILN HOUSE (CHARCOAL) -> T2 -> PELL's quest (stakes on T3, T1,
T0) -> HM05 -> taught to STANTLER -> the station terrace -> EMBER STATION: vent row, the three surveyors, the STRENGTH
boulder capping the bridge vent, out to the town's POKeMON CENTER for a heal (no quest-giver rest any more) and back,
the deck lift, TAMAR (5 POKeMON, doubles) -> CINDER BADGE -> walked out onto the terrace (entry 8) -> T3: the shrine
keeper, the VIEWPOINT (the volcano, crater glow, plume), the elder (FIRE STONE) -> FLY out to Mt. Battle and FLY back to
the CINDERSTEP marker (FIXTURE: badge 8 + HM08 + FLY on UMBREON - no save has the 8th badge) -> FAST TRAVEL from Mt.
Battle's edge straight to the marker (no fixture). Before / after of the hall: round 11's `r11_g5_11_tamar.png` (black
above 34 u walls) vs `r12_p2_05_tamar_lavafall.png`. The map sheet `shots/r12_cinderstep_map.png` is drawn from the room's
own data and collision.

Tests: `tests/colosseum_plus12_test.lua` (TownFx geometry, every lava surface blocked off the bridges, a level-aware walk
from the gate to every door / person / trigger / find / entry / tier, the camera rule (fronts south, nothing hides a
person or a door, nothing before a door), interiors, TownLink (door, entry, idempotent, gate), TownMap, gym 5's move,
the hall's dressing and unchanged puzzle, the user decisions above). `colosseum_plus11_test.lua` / `colosseum_interiors1_test.lua`
updated ("-- plus12" lines: gym 5 in the town; four dress files).


### 16.18 Round 13 (2026-12-16): CINDERSTEP POLISH, metal bridges, EMBER CAVE and the INNER VOLCANO

User (2026-12-16): a POLISH round for CINDERSTEP (the coordinator's critique of round 12: flat terrace slabs with plain
vertical edges, Agate's green-roofed cottages, a flat bright lava plane, a flat lavafall panel in the gym, bare dirt, a
plain foreground strip); added mid-round: METAL BRIDGES over the lava, and a VOLCANO CAVE at the top of the terraces like
Agate's Relic Cave but with more rooms, ending in an INNER VOLCANO. Kit `scratch_claude/colosseum/plus13`.

**plus/town/TownTerrain** (new; one "-- plus13" line in hm/HmGround.dressParts): a dressed room's `ground.terrain` adds,
at build time, to the same mesh (so the field's light set lights it). Every picture is a disc atlas sub-rectangle by
reference (hm/HmDress.resolve) - only rooms WITH a collision file resolve (the field's room list): Snagem's S2_out_1 does
not, which is why the Snagem building kit cannot dress a field room (ASSETS note).

| record | what it draws |
|---|---|
| `sink = u` | the LAVA SUNK in its channels: the floor and the level tops under every `fx.lava` rect are CUT away (uvs kept), banks of Mt. Battle's rock fading to the glow line the cut, the level face behind each fall is NOTCHED so the channel pours out of it; town/TownFx draws the lava `u` lower |
| `cliffs` | ROCK FACES on every level side that drops (sampled every 8 u against the ground outside): displaced by three noises, scree flare at the foot, an uneven lip over the slab's edge; not over a stair, a fall, a channel or inside the room's walls |
| `bridges` | METAL BRIDGES over their plates: riveted girders under both long sides, cross beams, posts and two rails each side (drawn only - nothing collides; the lava's blocks keep everyone on the deck) |
| `railings`, `signs`, `mouths` | rails along a line; sign boards (the P.C. board, the POKe BALL emblem, gauges); TUNNEL MOUTHS (the face notched, a recess darkening to black) |
| `patches`, `paths`, `lumps` | ground cover blobs (ash, cinder gravel, scorched rock), paved walkways along polylines, rock mounds / pillars |

**town/TownFx** (round 12's module): the lava's vertex colour carries the FLOW (direction + speed per rect, `flow =
{ dx, dz, speed }`); dark COOLING CRUST cells drift with it, BRIGHT CRACKS between them (a 3x3 cell search; on LOW /
phones a cheap noise band instead); the falls are CURVED sheets (they leave the lip moving out and drop on a parabola,
10 rows x 4 columns, a bulge in the middle), SPRAY at their feet (glowing droplets thrown up and falling back), the
smoke at the true foot; `sunk()` lowers a fall's lip only where a lava rect feeds it (a fall off a wall top keeps its lip).

**CINDERSTEP** now: the Under's dark brick / rust / metal-roof kit for every building (PC and SUPPLY marked by Agate's
carved P.C. board and the POKe BALL emblem), chimneys smoking, a FORGE hut on T1 with the smith at work, braziers along
the walkways, the station terrace's pipes and cylinders; the Agate roots gone (charred logs, basalt); steel deck plates;
five metal bridges; the moat's south bank railed and the foreground dressed (rubble mounds, ash, cinder); paved
walkways tier to tier; a warm point light at every lava stretch; the CRAG over T3 with EMBER CAVE's mouth (door
`to_cave`, entry 9 back).

**EMBER CAVE** (Agate's Relic Cave - M3_cave_1F_1 / _2 - is two rooms off the village's top tier with a dark arch in the
hillside; this one has four, going down into the mountain; all indoor = no FLY, south-open with the porch the way back):

| room | what is there | gate on |
|---|---|---|
| `plus:cinder_cave1` EMBER CAVE (the mouth) | a sunk lava pool, a ledge up a ramp (HYPER POTION x2), HIKER DUNMORE, hidden BURN HEAL x3 | ROCK SMASH (HM01) rock in the narrows |
| `plus:cinder_cave2` SMELT HOLLOW | a lava channel across, the old smelters' METAL WALKWAY, KINDLER ASH, ULTRA BALL x3, hidden PROTEIN | STRENGTH (HM02): boulder onto the plate -> gate |
| `plus:cinder_cave3` BASALT STEPS | a basalt shelf 30 u up with a lavafall off it, RUIN MANIAC VELL, REVIVE x2, hidden PP MAX on the shelf | ROCK CLIMB (HM05) up the stepped face |
| `plus:cinder_core` INNER VOLCANO | a lava lake across the north fed by three falls off the high rim, side lakes, a causeway, a plateau (ACE TRAINER CORRA, MAX REVIVE), a spit past a runnel under a metal span to the DEEP POINT (MAX ELIXIR, hidden RARE CANDY); embers, heat haze, warm fog | - |

Wild tables (`encounters/cinder_cave.lua`, DEX areas `ember_cave` and `inner_volcano`): Slugma, Geodude, Zubat, Numel
(30-33); Slugma, Graveler, Houndour, Golbat, Torkoal (32-35); Graveler, Houndour, Rhyhorn, Magmar, Torkoal (34-37); the
inner volcano after the credits (ROCK CLIMB): Magcargo, Camerupt, Houndoom, Magmar, Golem, Rapidash (50-55).

**The Ember Station's hall** (puzzle untouched): channel and trenches sunk with glowing banks, the north lavafall curved
with spray, rock pillars out of the trenches and at the deck's corners, the deck's catwalk rails, pipes, gauges, a
generator, cylinders, braziers (all drawn or non-solid).

**Played** (real app, kit plus13, cache 71 = shared_cache71; travel at SPEED 6, judged frames at SPEED 1, clock 13:00):
LOOK13 (the same default-camera spots as round 12's LOOK; before / after pairs in `shots/pairs/`); CAVE on the post-credits
save after gym 5 (round 12's `slot_r12_after_fast`): the town's POKeMON CENTER -> up the four flights -> EMBER CAVE's mouth ->
the MOUTH (ledge box, HIKER DUNMORE, a wild Geodude, ROCK SMASH by METAGROSS, hidden BURN HEAL) -> SMELT HOLLOW (KINDLER
ASH, over the metal walkway, STRENGTH by MILTANK, the boulder onto the plate, the gate opens, box + hidden PROTEIN) ->
BASALT STEPS (RUIN MANIAC VELL, box, ROCK CLIMB by STANTLER, hidden PP MAX on the shelf) -> the INNER VOLCANO (a wild
Rapidash Lv55, ACE TRAINER CORRA, MAX REVIVE on the plateau, over the span to the deep point: MAX ELIXIR, hidden RARE
CANDY). Every box and hidden item taken. The auto-battler does not use the bag: unhealed, the party whited out in the
inner volcano; the proof runs used a FIXTURE heal on entering each cave room (`HEALFIX=1`, logged). BACK: the way out
(FIXTURE warp to the inner volcano's porch) -> BASALT STEPS (ROCK CLIMB down) -> SMELT HOLLOW -> the MOUTH (the narrows'
rock is back, as in the handheld games: smashed again) -> CINDERSTEP's T3 out of the mouth. Round 12's walk again
(PLAY1 / PLAY2 from `slot_after_g4q`): Mt. Battle -> DRIVE R5 (the patrol) -> the turn-off -> the gate bridge -> the
warden -> POKeMON CENTER -> CINDER SUPPLY -> T1 -> KILN HOUSE (CHARCOAL) -> T2 -> PELL's stakes on T3 / T1 / T0 -> HM05 ->
taught; PLAY2: the Ember Station - the vent row, the three surveyors, out to the town's POKeMON CENTER for a heal and back
in - then TAMAR won (a whiteout to Outskirt Stand; round 12 also needed several tries with the same auto-battled party);
HALLOUT from round 12's after-gym-5 save: into the hall, across the bridge, back over the vent row and walked out onto
the station terrace (entry 8).

**Cost** (`PERF`, the same frames, SPEED 1): CINDERSTEP default (preset medium) 22 ms mean, LOW + JIT off 34 ms mean
(the terrain adds ~17,000 static triangles in the town: patches are the bulk - 6 u cells for a round outline); the INNER
VOLCANO default 17 ms, LOW + JIT off ~36 ms without one 5 s load hitch (57 ms with it in the mean). LOW keeps: no
shimmer, the crust's cell search off (a noise band), 40 % embers, spray capped at 60.

**Left for later**: the ground-cover blobs still show stepped outlines from far (an alpha-blended decal pass would soften
them); the foreground past the moat is better but still a flat field with mounds (a real downhill slope needs the floor
itself to tilt); the falls' curve shows little from the north-looking camera (ragged streaming sides carry the look);
the T2 -> T3 stair head is a harness-planner trouble spot (the LOOK walk stops at its east edge; walking up its middle
works); no Snagem buildings (S2_out_1 not in the field's room list).



**The bridge_rail block** (round 12's open point): the catalog entry `agate.bridge_rail` has `coll = { "box" }`, i.e.
the cut's own footprint (assets/Pieces.collision) - for that piece the whole log bridge WITH its rails (74 x 31 u), so a
placed bridge_rail laid one solid box over its own walkable deck. `solid = false` on the placement skips the box
(PiecesField.place returns before it), but then the rails do not block either. Avoided here: the bridges and their
rails are TownTerrain geometry (no collision; the lava's blocks keep everyone on the deck). For ASSETS: give that
entry a deck-free collision (two thin boxes along the rails) if it is to be placed as a prop.

### 16.19 Round 14 (2026-12-16): the TYPE PUZZLE kit and the gym redesign (gyms 1-4, 6-8)

User (2026-12-16): "Add elements to the game with PUZZLES that REQUIRE a POKeMON of certain ELEMENTS (types) to solve, as
part of the quests" and "a lot of the GYMS use the SAME MECHANIC of a SWITCH for the puzzles - we need more VARIETY; they
also almost all look like SQUARE ROOMS and BLAND." Kit `scratch_claude/colosseum/plus14`.

#### 16.19.1 The TYPE PUZZLE kit (`plus/puzzle/TypePuzzle.lua`) - the API for LEGENDS and later quest rounds

**Rule (decided this round): the TYPE alone suffices** - any awake party POKeMON whose first or second type is the one
asked for can help (the user: "a POKeMON of certain elements"). A puzzle may set `move = true` to also ask for a known move
of that type (none of this round's do). A fainted member of the right type is named ("too worn out to help").

One obstacle kind for any room / overlay's `obstacles` list:

```
{ id, kind = "type", thing = "<thing>", x, y, z, f?, w?, d?, h?,
  need = "FIRE" | { "FIRE", "DRAGON" }?,   -- default: the thing's own type
  move = true?,                            -- also a known move of that type
  flag = "ns.name"?,                       -- the saved solved state (default tp.<room>_<id>)
  opens = "<gate id>"?, act = { toggles, lifts, lights, turns, fans, belts, tides, cranes }?,
  ramp = { x0, z0, x1, z1, h0, h1, axis }?,-- `ramp` things: the slope they add (assembled rooms; f = 0, room axes)
  deck = true?,                            -- `gap` things over a chasm between raised floors: the walkway is a level
  gap = "pit" | "water" | "lava"?,         -- what the gap shows under it (default pit)
  item = <disc item id>?, n?,              -- found once solved
  lend = true (default) | false,           -- NO SOFT-LOCK: the ORRE RANGERS' loan POKeMON helps when nobody can
  look / hint / solvedLine / doneLook = "text keys"?, when = cond? }
```

The A press: the look line, the HINT line naming the type ("A FIRE-type POKeMON could melt it."), then "Ask CHARMELEON for
help?" (one eligible member) or a choice of every eligible member + CANCEL (`p.choose`, a new PlusScript call with ready-made
labels). The chosen POKeMON steps out beside Wes (its disc model by reference, `hm/HmAnim`), cries (`field/Evo31.cry`),
plays its ATTACK (physical types by the Gen 3 split) or SPECIAL motion row, an original particle effect of the type plays
(flames, droplets, sparks, leaves, frost, dirt, chips, psychic rings, wisps, gusts, impact, metal sparks, acid bubbles,
silk, shadow, dragon swirl), and the object changes to its solved model; the flag is saved in the + state. With nobody
eligible and `lend` not false, "The ORRE RANGERS keep a loan GROWLITHE here..." offers the type's loan POKeMON
(`TypePuzzle.LOAN`, disc species by reference), which does the same and goes back to its post.

| Thing | Type | Behaviour | What happens |
|---|---|---|---|
| `ice_wall` | FIRE | block | melts to a puddle |
| `brambles` | FIRE | block | burnt to ash |
| `snow_pile` | FIRE | block | melted to slush (a slide stopper on ice) |
| `brazier` | FIRE | power | lit (acts) |
| `fire_wall` | WATER | block | the grate's flames doused |
| `basin` | WATER | power | filled (acts) |
| `generator` | ELECTRIC | power | charged, lamps green (acts) |
| `vine_bridge` | GRASS | gap | a vine bridge grows over the gap |
| `vine_ladder` | GRASS | ramp | vines climb a face as a stair |
| `ice_walk` | ICE | gap | water frozen into a walkway |
| `sand_mound` | GROUND | block | dug through (may hold an item) |
| `rubble` | ROCK | block | the fallen beam propped on a stone pillar |
| `rock_step` | ROCK | ramp | stones stacked into steps up a face |
| `float_block` | PSYCHIC | gap | a carved block set into the gap |
| `glyph` | PSYCHIC | power | a sealed glyph read (acts) |
| `ghost_path` | GHOST | gap | a hidden path drawn out of the dark |
| `sand_drift` | FLYING | block | blown away |
| `rope_line` | FLYING | gap | a rope flown across: a rope bridge |
| `heavy_crate` | FIGHTING | block | smashed |
| `metal_plate` | STEEL | gap | a steel plate pulled over the gap magnetically |
| `rusted_lock` | POISON | block | the lock and bars corroded away |
| `silk_bridge` | BUG | gap | a silk bridge spun |
| `shadow_door` | DARK | block | the shadow-locked door sinks |
| `dragon_seal` | DRAGON | block | the seal gate rises at a dragon's roar |

16 types, 24 things. Journal: a quest step whose text names the type (the gym quests' new steps, e.g. "Clear the cave-in
... (a ROCK-type POKeMON can prop the beam up)"). Wiring for LEGENDS (their `typePuzzles` TODO lists): place a `type`
obstacle in the room at the listed spot with the listed thing, `flag = "lq01.pipe_seal"` (the quest's own namespace), and
keep the listed alternative as `lend = true` (or a second way); `opens` / `act` connect it to a gate / lift / lamp.

Proof in existing side content: R1's SABLE HOLLOW (`rooms/r1_hollow.lua`, one "-- plus14" line, ROAD's file): a sand mound
chokes the bend - GROUND digs through it (a FULL HEAL inside), the far find beyond.

#### 16.19.2 The gym mechanics (`plus/puzzle/GymMech14.lua`)

New obstacle kinds (validated by PlusContent through `plus/puzzle/Puzzle14.lua`, the one seam - "-- plus14" lines in
`hm/HmObstacles`, `PlusContent`, `PlusScript`): `rider` (mine cart / raft / wind tunnel / updraft along a path; A or
step-on; collision bypassed while riding), `crumble` (collapsing slabs / thin ice: crack under Wes, break when he steps
off, a hole drops him to `fallTo` and the field resets - never a soft-lock), `belt` (conveyors stronger than his walk;
`belts` reverses), `crane` + `console` (a magnet crane carries ONE girder between pit stops; a pit blocks until the girder
lies in it), `beam` + `mirror` + `receiver` (a lamp's beam turned by pivot mirrors; crystals latch a flag, act, and let
the light on once lit; in a dark room the beam lights its own path), `tide` + `pump` + `float` (a basin's water level set
by pump consoles; crates float at the level; `wade` boxes shut the basin while there is water), `statue` (a trial: touch
in order; a wrong one resets; the last latches a flag and acts). Floor pieces never push Wes (`NO_PUSH`).

#### 16.19.3 The gyms, audited and redesigned

| # | Before (rounds 9-11) | After (round 14) - core mechanic | Type puzzle | Shape |
|---|---|---|---|---|
| 1 ROCK, Pyrite | floor plates + brake lever + hoist (switches) | **MINE CARTS on rails + COLLAPSING SLABS**: cart 1 climbs the first face, a 5 x 6 slab field must be crossed without stepping back, cart 2 to the sorting tier | ROCK props up the cave-in over cart 2's rails | a quarry pit: three tiers cut by rock cliffs (Pyrite's own rock / dirt by reference), outcrops, rails on trestles, a raised stage under the emblem with braziers |
| 2 STEEL, Outskirt | levers + turntables + a plate + lift | **CONVEYOR BELTS + a MAGNET CRANE**: the loading belt is the only way in, the return belt carries anyone back; the crane's one girder leapfrogs from the west pit to the east pit (a desk in each bay) | STEEL pulls the last pit's deck plate | a freight depot: belt lanes, three bays split by inspection pits, a raised turntable stage |
| 3 GHOST, the Under | three hidden plates lighting lamps | **LIGHT BEAMS + MIRRORS in the dark**: four pivot mirrors route a signal lamp's beam to three crystals (the middle one only through the lit west one) | GHOST reveals the path over the old track pit | a dark terminus with columns, a gallery, the dais under the emblem |
| 4 ELECTRIC, Phenac | junction-box levers + sluice gates + lift | **WATER LEVELS, FLOATING CRATES, a CURRENT**: drained floor, HIGH crate bridge, MIDDLE raft on the current; three pumps | ELECTRIC charges the generator at the reservoir's bottom | a reservoir with gantries, an island tower, landings, a stage |
| 5 FIRE (COLOSSEUM+ r13's) | vents + STRENGTH boulder | (not touched; ideas: lava tide like gym 4's water - rising lava cutting routes, magma rafts; a FIRE brazier chain lighting the deck; obsidian bridges by WATER on lava) | - | - |
| 6 FLYING, Mt. Battle | fan switches (levers) | **UPDRAFTS + WIND TUNNELS** between rock pillars over a gorge; downdraft chutes the way down | FLYING flies the rope over the first chasm | a wind canyon: pillars at 40 / 80 / 120, cliff faces, the summit stage |
| 7 ICE, Saltwind | one slide sheet + SURF pool | **SLIDING with SNOW PILES + THIN ICE**, then an open channel | FIRE melts the snow pile; ICE freezes a walkway | sliding hall, thin-ice field, channel, dais |
| 8 DRAGON, Highmesa | fog + climb + a STRENGTH plate under a bridge | **the TRIAL OF THE FOUR DRAGONS** (statues in the tablet's order) in the fog, two ROCK CLIMB tiers | DRAGON raises the seal before the dais | three mesa tiers with cliff faces, ruin columns, the Elder's dais |

No gym keeps a floor switch or a lever; every gym is a NEW layout with several floor heights, walls past the camera
(110-170 u: no void), a leader's stage with the circuit's emblem as its backdrop and the town's own textures by
reference. The leaders' teams, levels, doubles and the no-heal rule are unchanged.

<!-- plus14: 16.19 play results below -->

#### 16.19.4 Played in the real app (round 14, finished after the G: drive failure)

Kit `scratch_claude/colosseum/plus14` (now on D:, cache 71 from shared_cache71; no import). Each gym end to end on a real
save at its point, SPEED 6 to get somewhere, SPEED 1 for every judged frame. Fixtures are logged as "r14 FIXTURE" in
the kit's app.log.

| Gym | Played | Puzzle results | Fixtures |
|---|---|---|---|
| 1 Pyrite | STORY m48a post-game save -> cart 1, slab field (7 cracks, 0 falls), cave-in (ROCK, loan GEODUDE), cart 2, 3 hands, BRANT -> STRATA BADGE, HM01, the fall exit, walked out | all solved | - |
| 2 Outskirt | belts to the far bay, crane west -> east pit, plate (STEEL: own METAGROSS), HOLLIS -> RIVET BADGE, the return belt carries Wes back, walked out | all solved | continue inside the hall's base room -> warp to the town |
| 3 the Under | 4 mirrors -> 3 crystals, ghost path (GHOST, loan GASTLY), ODILE -> LANTERN BADGE, walked out | all solved | warp into the hall (street walk failed); party healed between gyms |
| 4 Phenac | generator (ELECTRIC, loan PIKACHU), LOW / HIGH / MIDDLE water, crate bridge, raft on the current, ILKA -> CURRENT BADGE (third try), walked out | all solved | party healed between gyms |
| 6 Mt. Battle | rope (FLYING: own SKARMORY), updraft 1, wind tunnel, summit updraft, WREN -> GALE BADGE, chutes down, walked out | all solved | badge 5 given (gym 5 is r13's); warp to D2_out |
| 7 Saltwind | slides N / E / N stop exactly on the pillars and the snow pile, pile melted (FIRE, loan GROWLITHE), slide out through the gap, thin ice crossed (0 falls), channel frozen (ICE, loan SWINUB), MAREN -> FLOE BADGE, walked out | all solved | warp to the cove; the real party (Lv50-68) whited out to MAREN twice -> a Lv70-72 fixture team for the leader fight only |
| 8 Highmesa | DEFOG, ROCK CLIMB 1, 4 nomads, the trial (one wrong statue -> every statue dark, then the verse's order), the gate opens, ROCK CLIMB 2, DRAGON seal (loan DRATINI), SAYRE fought - **SAYRE NOT beaten** (his six Lv63-65 dragons beat the Lv70-72 fixture four); a second run walked in, up both climbs to the dais stair, down both and out | all solved; badge 8 not won this round | ROCK CLIMB / DEFOG put on the party (this chain skipped PELL's / TOBIN's HM quests); a Lv70-72 fixture team for the arena (the real party whited out to the third nomad) |

Fixed from play: (1) an OPEN gate no longer answers A (`HmObstacles.facing`) - gym 8's open trial gate stood in front
of the second climb face and took the press; (2) the trainers' after-lines and hall signs of gyms 2, 4, 6, 7, 8 still
described the round-11 switches / fans / sea pool - rewritten for the new mechanics; (3) "None of your POKeMON is a ICE
type" -> "...is ICE-type" (and the loan note) in `text/en/tp.lua`. (4) a room built again after a battle (or a double load) kept the OLD build's obstacle actors in the field's list, so
a solved crate / snow pile still drew its old model over the solved one (`HmObstacles.build` now drops them; played: the
grotto crate shows only its splinters); (5) gym 8's tablet stood on the first climb's landing (ROCK CLIMB put Wes inside
it and it stopped him short of the face on the way back) - moved beside the landing. BALANCE NOTE for the user: a post-credits party of
Lv50-56 (plus one Lv68) loses to MAREN's six Lv59-61 and to gym 8's nomads; the gyms' levels are as decided (16.16).

Second side-content proof: R2's WASH GROTTO (`rooms/r2_grotto.lua`, one "-- plus14" line, ROAD's file): a sealed
miners' crate in the north chamber - FIGHTING smashes it for a MAX REVIVE (a loan MACHOP otherwise).

Lost with the G: drive (not backed up): the round's first screenshots, including the BEFORE frames of the round-13
halls; those layouts no longer exist in the tree (`plus/` is untracked), so the before side is the audit table above
(16.19.3). The after frames (entry / wide / high per gym) and the play frames were taken again.

### 16.20 Round 15 (2026-12-17): + battle presentation - music, transition, the wild intro's camera

User bugs: Colosseum+ WILD BATTLES had NO BATTLE MUSIC and NO BATTLE TRANSITION, and the CAMERA did NOT LOOK AT THE
WILD POKeMON on entry. Kit `scratch_claude/colosseum/plus15` (D:), real-app frame sequences at SPEED 1.

Causes (every + battle - wild, trainer, leader, boss - starts through `PlusBattle.start`, which builds a synthetic
battle row and calls `BattleApp.new` itself):
* MUSIC: the battle's song (0x8020DD80, `battle/Colo48` + `Round49Import.songFor`) is the battle row's +0x0C, else the
  stage row's song, else the foe trainer's class song. The synthetic row had +0x0C = 0, most `*_bf` stages have no
  song and a synthetic trainer has no class -> song row 1 = `null_bgm_song` (silence; the stages D2_valley / magma /
  cloud happened to have one).
* TRANSITION: `fx/Trans7` hooks `FieldBattle18.start` (natives 102 / 152), `fx/Trans9` BATTLE MODE and link battles;
  a + battle went through neither: a hard cut both ways.
* CAMERA: round 10's wild intro played the send-out's OUT shot without the ball; that shot is placed for the ball's
  landing spot and was started inside `next` before the battle's update put the single battler on its place
  (camera at 22,2,-32, LOTAD at 0,0,-35): it looked at the floor.

Fixes (`plus/PlusBattleFx15.lua`, `plus/PlusBattle.lua`; no battle file changed):
* the synthetic row carries the song in +0x0C; `Colo48` starts it at its "music" step and puts the field's song back
  after (checked: Pyrite `darkside_song` back after every + battle);
* the field -> battle transition by a row of the disc's transition table (`colosseum_fx7`), drawn by `fx/Trans7`'s own
  code (field copy, row sound, field part, 1.0 s reveal);
* the end's 1.0 s fade to black: a `plusFade` event in front of `finish` (Trans7's own wait never runs - see below),
  then the field's 0.5 s fade back for every result except a whiteout;
* the wild intro: `{ (Colo48 music), wild POKeMON's shot ~1 s with its cry, "A wild X appeared!", Wes's send-out,
  command }`; the shot = the game's BATTLER SHOT (0x801D30BC with no sequence, as the idle / faint camera frames a
  battler), started after the update that places the actors (`PlusBattleFx15.WILD_CAM`: "shot" | "out" | "none");
* `PlusBattle.start` refuses a second battle over a running one.

Choices (proposals; the disc's own songs / rows by number, `PlusBattleFx15.SONG` / `.TRANS`; a + trainer row or
encounter table may set its own `music` / `transition`):

| class | song | transition row |
|---|---|---|
| wild | 24 `battle2_song` (Mt. Battle's run of fights) | 6 the field trainers' random swirl (238 disc battles) |
| trainer | 26 `battle5_song` (the disc's ordinary field trainers, e.g. Pyrite) | 6 (Pyrite's trainers: row 6 + battle5) |
| gym leader | 1095 `battle8_song` | 9 the ring (Mt. Battle / battle8 rows) |
| boss (phase rule, `boss = true`, any legendary on the foe side, wild or Shadow) | 1100 `battle9plus_song` (the disc's last bosses) | 4 the ripple (the battle9plus rows) |

Played (SPEED 1): wild from road `roads.r4_dunes`, zone `oasis_r2.shore`, SURF `cove_surf`, fishing `cove_fish`,
ROCK SMASH `quarry_smash`, DIVE `oasis_r2_deep_dive`, deep desert `desert.sable_night`, ice region `ice.snowfield`,
cave `cinder_cave.cave1` (all: transition, song 24, cry, shot on the POKeMON, line, send-out, RUN, fade back, field
song back); a + trainer (`roads.r6_grunt`: swirl, battle5, entrance, line, send-outs, fade out / back, field song back);
the LQ01 boss (`lq01.halvard`: ripple, battle9plus); a disc trainer (battle 53, Pyrite) for comparison through the
vanilla path (unchanged: row 6, battle5). FIXTURES: battles started by the harness (no zone walk / NPC talk), trainer
battles ended as "won" by the harness after the first command.

For other agents: `fx/Trans7.hookBattle`'s 1.0 s fade to black at a battle's end (0x801EFF4C) and its 0.5 s fade back
never run for ANY battle (also the disc's): `BattleApp.update` reaches "finish", sets "done" and calls onDone in one
call, so the wrapper never sees phase "done" (`Trans7.stats.outs` stays 0) - FX agent. Phenac (`M1_out`) had no field
music after a + CONTINUE there (null song until a room change; Pyrite after a warp plays `darkside_song`) - STORY /
continue, not changed here.

Tests: `tests/colosseum_plus15_test.lua` (46 checks); `colosseum_plus10_test.lua` carries three `-- plus15` lines (the
pre-line shot in the wild queue).


### 16.21 Round 16 (2026-12-18): FISHING - the rods work everywhere there is water; Wes fishes

User bug/request: "The OLD ROD doesn't work; there should be an ANIMATION for Wes that makes him look like he's FISHING with
a ROD that has a LINE and a BOBBER that goes into the water, and he should have the game's ALERT MARKER on his head when
there's something on the line, or nothing if there's not even a nibble." Kit `scratch_claude/colosseum/plus16` (D:).

Causes (items round 1's `PlusItems.fish`):
* the water test found only HmSurf pools whose `wild` table's AREA had a `fish` table, a road's terrain zone 5 (now SNOW
  since polish r5) or a room's `fishArea`. The OLD ROD's giver stands at the PHENAC CANAL ("try it on the canal"): its
  basins carry no `wild` table, its channels are `tide` obstacles, the room has no fish area -> "There's no water to fish
  in here." Same for every pool whose area has no fish table;
* a TAP on the bag's KEY ITEMS list counted the rows without the + rows lent (FieldBag.touchpressed): only the first rod
  row was reachable by touch;
* no animation at all: two text lines, a dice roll, a battle.

The rod's use is now the FISHING SEQUENCE (`plus/fishing/*`, ORIGINAL code / geometry / sounds; the mark is the game's):
* `FishSpots` - the water in front of Wes (reach 44 u): + pools (HmSurf `water`), channels (`tide` rects), an open road's
  rivers / pools (RoadRiver.waterAt: the surface is the road water's own level), extra SPOTS (the Northreach ice hole;
  road data through the segment frame), a room `fishArea`; the shore RELIEF of a + room (PolishRelief floor above the
  water = dry beach). The bobber lands past the edge (>= 14 u), within the rod's cast, short of a small pool's middle,
  mid-channel. The table: the area's `fish` table -> the room's (SPOTS) -> a FALLBACK from the area's own water levels
  (fresh / sea species lists) -> the canal's. A fountain basin (`skip`) is not a spot; no fishing from the bike.
* `FishTables` - per rod: bite chance (OLD .70 / GOOD .80 / SUPER .90), wait (1.6-4.2 / 1.4-3.8 / 1.2-3.4 s), hook window
  (1.00 / 0.95 / 0.90 s, inside the mark's 1.2 s), cast (46 / 54 / 62 u), colours; shares as items round 1 (OLD = the
  most common entry, GOOD = all but the rarest, SUPER = all). New tables: `fish.canal` (Magikarp / Goldeen / Barboach,
  Lv 16-21), `fish.ice_hole` (Magikarp / Seel / Spheal / Shellder / Lapras SUPER only, Lv 48-55).
* `FishPose` - Wes's pose on his own rig at run time (hm/HmSwim's joint roles and compose): key poses HOLD / WIND / FLING /
  HOOK / REEL as HAND TARGETS reached by a two-bone IK (his rig has no hand joint: the hand is a rest point past the
  elbow; short arms, so the left hand holds near the reel), chest lean, head nod, knees soft; blended in / out from the
  clip pose (0.28 / 0.30 s).
* `FishGear` - the rod (tapered tube, cork grip, reel with a turning crank, guides; per-rod colours) in the right hand,
  the line (a camera-facing ribbon, sagging, taut on a bite / strike / reel), the bobber (red over white, a stem), splash
  chips, ripple rings; the ICE HOLE (dark water in a broken-ice rim) on GLASSWATER by the ICE FISHER. Drawn with depth in
  hm/HmGround and road/RoadPatch draw3d (one `-- plus16` line each); a disc room gets a projected 2D fallback.
* `Fishing` - CAST (wind-up 0.3-0.85 s, swing, release 1.14 s, the bobber's arc, splash + plop) -> WAIT (bob, ripples, a
  nibble now and then) -> BITE (bobber pulled under, the game's "spotted" mark over Wes = field/Spot60, disc model
  bikkuri00 + sound 0x47; its clock advanced here: a + room has no disc script VM) -> A in the window (keyboard Enter /
  Space / Z, pad A, a tap anywhere) = the STRIKE, "Got it! Something's on the hook!", round 15's wild battle; no bite / too
  late / A or B early = the REEL-IN (crank clicks, bobber skims back) and "Not even a nibble..." (no mark when there was no
  bite). Wes locked meanwhile; every other key held; a text box gets its keys. Per-session hooks (no PlusBoot edit).

Hook lines: `plus/items/PlusItems.lua` (`-- plus16`: fish -> Fishing, the run-time share flagged, the bag's touch lending,
the per-session install in `tick`, the bike line), `plus/hm/HmGround.lua` and `plus/road/RoadPatch.lua` (one draw line
each), `data/text/en/items.lua` (fish_hooked, fish_ride). Played (SPEED 1, fixed 1/60 frames): SALTWIND COVE (OLD / GOOD /
SUPER; bite, none, miss; keyboard), the PHENAC CANAL (OLD ROD, channel + pad A), WASH-BEND OASIS (GOOD ROD chosen and used
by TOUCH, hooked by a tap; a miss), R4's OLD WELL pool (SUPER; hooked; early A), the NORTHREACH ice hole (SUPER; hooked).
Tests: `tests/colosseum_plus16_test.lua` (82 checks).

### 17.22 POLISH round 5 (2026-12-18): the Northreach's snow, Rimehold, the Glass Annex, the Sunken Shrine, the LQ03 depot, the towns' + gates

Coordinator critique: Rimehold = plain white boxes, no snow on roofs, the desert's hex-crack texture on the snow; the Annex =
open flat floors, few pieces, a flat sand plain at the landing; the Sunken Shrine = one plain hall; the depot has black unlit
silhouettes. User bugs (2026-12-18): Phenac's east + door "just a lone door with no building", "a pool that doesn't look right".

* **Snow underfoot** (road/TerrainTex kind 5 `plusroadtex_snow`, ORIGINAL: broad undulation, soft patchy sastrugi, fine grain,
  a sparkle, no cracks; built on the prewarm thread with the other four). A road segment may map its kinds to other detail maps:
  `terrain.texk = { [kind] = map }` (road/Terrain `texOf`, the worker gets it through the serialised segment). The Northreach maps
  sand / hardpan / wash / oasis-green to snow; rock stays rock; every other road is unchanged.
* **Rimehold**: a new building kit `bk_north` (Agate's grey weathered planks, Pyrite's worn concrete foot and riveted tin roofs,
  the coast kit's trim and windows, Agate's door panel - by reference) and steep gable roofs on all seven buildings (the lodge a
  porch cottage). polish/PolishSnow (one IceRegion.buildVerts hook) makes ORIGINAL snow into the ice region's solid mesh: thick
  caps on every roof slope (a lip with depth over the eaves, thickness at the gables, ridge lumps), caps on canopies / awnings /
  porch roofs, icicles along every eave, banks against the wall feet (never before a door) and placed drifts round the outpost
  (`ice.snowDrifts = { { x, z, rx, rz, h, axis, seed } }`, road units). Visual only. The three interiors wear Agate's own house
  (M3_houseA_1F: parquet, bark-log walls, woven band) with a lantern.
* **The Glass Annex**: the landing is a MESA PAD - a 12 u marble parapet with coping and piers on the room's own perimeter, the
  mesa's red-rock cliff under its edges and a canyon floor far below (PolishHall boxes), white stone paving with a framed
  carpeted walk from the pad to the dome between lamp piers and beams, the UFO pad as a framed checker deck in Realgam's landing
  target ring, glass piers by the dome steps, the UFO's service machinery (generator, pipes, tank, vents, cylinders, crates),
  statue fountains, sand drifted into the corners, warm lamp light + glows. The slider hall and the lab get PolishHall piers,
  string courses, cornices, an end wall (Realgam's carved frieze / the lab's circuit bulkhead), rim and apron (no void), floor
  medallions / grates / contact shade and stronger light. Sliders, generator, tube lift, walls: unchanged.
* **The Sunken Shrine**: Phenac's carved sandstone by reference (M1_out: plaster walls, carved glyph panels, the meander band,
  dressed blocks, flagstones) - glyph panels on every wall face the camera sees, banded piers, a meander frieze, eight square
  block columns with capitals on the old columns' spots (their collision kept), lintels across the colonnade, a carved gateway
  behind the vault's seal, a flagstone processional way, a glyph medallion in the court, sconces with TORCHLIGHT (warm points +
  flickering glows), sand spilled along the walls - and THE STAIR DOWN: the entrance now lies at the dunes' level (a 16 u level)
  and a flight of flagstone steps (a ramp) descends into the colonnade; entry 1 and the way out stand at 16 u.
* **The LQ03 depot / B4**: the Under's pieces bake the Under's darkness into their vertex colours - in a + room they draw as black
  silhouettes. `under.crates_barrels`, `under.crate_stack`, `under.barrels_shadow`, `under.pipe_elbow`, `under.vent_pipe` were
  swapped for lit pieces of the same size (Pyrite's crate stacks / barrels / U pipe, the Cipher lab's pipes); the oil-stain
  patches that read as black holes at night were removed.
* **The towns' + gates** (user bug): the free-standing ARCH kit left the game's door panel standing alone. Phenac's Canal Terrace
  gate, Pyrite's market gate and Agate's Day-Care gate are now GATEHOUSES (each town's `shell_hut`, 8 u further back so the door
  keeps the arch's spot and id; Phenac's with glass lamps and its palms). The "pool" near Phenac's east door: no + data puts water
  in M1_out (every M1_out overlay checked; DiscWater only dresses + geometry) - what shows there is the disc's own east channel
  and pool, left as the disc has it (a screenshot from the user would settle which pool was meant).
* Played (real walking, SPEED 6): Rimehold's three doors in and out (nurse, Vidar), the shrine down the stair to the tablet and
  the seal, back up and out to R1, the landing -> dome door -> slider hall -> out, the lab's director, the depot (Hennick, the
  yard, out to R4), B4 from the tower stair through the east turn up into the kiln yard, Phenac's and Agate's gatehouses in and
  out. Tests: tests/colosseum_polish5_test.lua (57 checks); the colosseum suite 183/183.

## 18. Items (ITEMS round 1, 2026-12-16)

User request: *"Add items to Colosseum+ that aren't in the game currently, like EVOLUTION STONES etc., and ensure
they work as intended, as well as the items already in the game."* Scope split: STORY r50 ports the HELD-ITEM
BATTLE EFFECTS from the game's code (berries, Leftovers, Quick Claw, type boosters, Choice Band, EXP. SHARE /
LUCKY EGG / AMULET COIN in battle ...); this section owns the items the disc does not have or does not give, and
every existing item's OUT-OF-BATTLE use.

### 18.1 The disc's rows vs the + rows

The disc's item table (ColosseumItems, start.dol) carries almost every GBA item row with the GBA numbering:
evolution stones 93-98, RARE CANDY 68, PP UP 69 / PP MAX 71, the vitamins 63-67 / 70, REPEL 86 / SUPER 83 / MAX 84,
ESCAPE ROPE 85, the flutes 39-43, KING'S ROCK 187, METAL COAT 199, DRAGON SCALE 201, UP-GRADE 218, DEEPSEATOOTH 192,
DEEPSEASCALE 193, EVERSTONE 195, SOOTHE BELL 184, EXP. SHARE 182, AMULET COIN 189, LUCKY EGG 197, METAL POWDER 223,
TM01-TM50 289-338, the berries 133-174 - mostly unobtainable (the disc's marts sell 14 TMs and a handful of
medicines). **Those rows are used, by number** (names, descriptions, prices from the player's disc). Only what the
table lacks is a **+ row** (ids 0x7E11.., outside the disc's rows, owned as + flags `items.has_<key>`, lent to the
bag's KEY ITEMS pocket while it is open - hm/HmItems' way - so a slot's bag data never holds them and vanilla saves
never see them):

| + row | id | Use |
|---|---|---|
| LINK CORD | 0x7E11 | reusable key item: on a POKeMON that evolves by trading -> the evolution (18.2) |
| OLD ROD | 0x7E12 | fishing: the area's `fish` table, its most common entry |
| GOOD ROD | 0x7E13 | fishing: all but the rarest entry |
| SUPER ROD | 0x7E14 | fishing: the whole table |

(HM01-HM08 stay hm/HmItems' rows 0x7E01-0x7E08, section 16.)

**Trade evolutions - decision (recorded): the LINK CORD**, a reusable key item, rather than an NPC trade service:
it works anywhere, needs no second player, and the GBA rule stays visible (method 6 still needs the held item,
which is used up as in a trade). Real trades with the Gen 3 ports (ColoGen3Link) are unchanged.

### 18.2 Evolution methods and their rules

All from the species' evolution entries on the player's disc (Round30Import, the GBA table: 172 species, methods
1-15). The game's evolution scene (field/Evo30) plays for every one.

| Method | Rule | Where |
|---|---|---|
| 1 friendship | friendship >= 220 at a level-up (disc code) | after a won battle; RARE CANDY |
| 2 / 3 day / night friendship | friendship >= 220 at a level-up, by the **+ sky's clock**: night = RoadPatch's night phases (19:30-05:00, the dev clock file too), day = the rest. The disc's code never passes them (no clock); + runs only | Eevee -> Espeon / Umbreon |
| 4 level | level >= parameter (disc code) | battles; RARE CANDY |
| 5 trade | LINK CORD on it (+ runs) | Kadabra, Machoke, Graveler, Haunter |
| 6 trade + held item | LINK CORD while holding the parameter item; the item is used up | Poliwhirl/Slowpoke (KING'S ROCK), Onix/Scyther (METAL COAT), Seadra (DRAGON SCALE), Porygon (UP-GRADE), Clamperl (DEEPSEATOOTH / DEEPSEASCALE) |
| 7 item | an evolution stone USED from the bag, the parameter = the stone; not cancellable (the GBA games) | Fire / Water / Thunder / Leaf / Moon / Sun Stone (21 entries) |
| 8 / 9 / 10 | level + Attack > / = / < Defense (disc code) | Tyrogue |
| 11 / 12 | level + (personality >> 16) % 10 < 5 / >= 5 (disc code) | Wurmple -> Silcoon / Cascoon |
| 14 | level + a free party slot -> the SECOND POKeMON: **Shedinja is now made** (Nincada's IVs / EVs / personality / moves copied, no held item; was counted only) | Nincada |
| 15 beauty | beauty >= parameter (170) at a level-up. **Pokeblock-free rule**: a dry-flavoured berry USED on a POKeMON from the bag (+ runs) feeds it: beauty + the berry's dry value (10 / 20 / 30), cap 255 | Feebas (fished at R5) |

Everywhere: a held EVERSTONE (hold effect 0x26) blocks every method (0x80128A64); Shadow POKeMON and EGGs refuse
every growth item (stones, RARE CANDY, vitamins, PP UP, TMs, the cord). Friendship now grows in + runs (it never
did in the port): +1 every 128 steps on a coin flip (on foot and on the bike, DayCarePlus' steps), +5 / +3 / +2 per
level gained in battle and per RARE CANDY / vitamin, +1 / +1 / 0 per TM; SOOTHE BELL x1.5 on rises; herbs lower it
(-5 / -10 / -15 bands).

### 18.3 Placement (balanced by chapter)

Data: `src/colosseum/plus/data/items/placement.lua`.

| Chapter | Where | What |
|---|---|---|
| I1 | Sable Ranch (R1) mart + ranch boss | REPEL, ESCAPE ROPE, TM21 TM27 TM43 TM44 TM46; 3 REPELs (gift) |
| I1 | Phenac Canal Terrace mart + canal keeper | REPEL, ESCAPE ROPE, ETHER, BLUE FLUTE; **OLD ROD** (gift) |
| I1 | Sable Hollow (R1 cave), hidden | MOON STONE, EVERSTONE |
| I1-I2 | Cipher Wash Depot (R2, cleared) mart | POKe DOLL, FLUFFY TAIL, BLACK / WHITE FLUTE |
| I2 | Wash Grotto (R2 cave), hidden | SUN STONE |
| I3 | Rustgate (R4) mart | FIRE / THUNDER / WATER / LEAF STONE, SUPER REPEL, ESCAPE ROPE, TM01 TM08 TM28 TM31 |
| I3 | Pyrite Scrap Market mart | METAL COAT, UP-GRADE, KING'S ROCK, EVERSTONE |
| I3 | Old Well Cave (R4 cave), hidden | RARE CANDY, ESCAPE ROPE x2 |
| I3 | gym 1 (Brant) | TM39 (after the badge) |
| I4 | gym 2 (Hollis) | TM23 |
| I4 | Agate Day-Care breeder | EVERSTONE (gift) |
| I5 | Riverbend (R5) mart + river granny + fisher | SUPER REPEL, MAX ETHER, WIKI / CORNN / PAMTRE BERRY (Feebas), TM03 TM07 TM09 TM18 TM19; SOOTHE BELL, **GOOD ROD** (gifts) |
| I5 | Tobin Bank Cave (R5), hidden | MAX ELIXIR |
| I6 | Research Outpost (R6) mart + assistant + technician | MAX REPEL, ELIXIR, PP UP, TM04 TM12 TM40 TM41 TM42 TM45 TM48 TM49; EXP. SHARE, **LINK CORD** (gifts) |
| I6 | Salt Mine Shaft (R6), hidden | PP MAX, UP-GRADE |
| I6 | gym 3 (Odile) | TM30 |
| I7 | gym 4 (Ilka) | TM34 |
| I8 | Tower Road Stop (R8) mart | MAX REPEL, ESCAPE ROPE, MAX ETHER, TM02 TM05 TM06 TM11 TM26 TM36 TM37 TM47 |
| I8 | Highway Culvert (R8), hidden | KING'S ROCK, RARE CANDY |
| I8 | Snagem Scrapyard (R9, cleared) mart + Zigzagoon's owner | METAL POWDER, THICK CLUB, MAX REPEL; AMULET COIN (gift, after the clear) |
| I8 | Canyon Slot Cave (R9), hidden | MOON STONE, SACRED ASH |
| I8 | Saltwind Cove mart + old fisher | MAX / SUPER REPEL, ESCAPE ROPE, REPEL; **SUPER ROD** (gift) |
| I8 | Driftwood Isle mart + palm farmer | DEEPSEATOOTH, DEEPSEASCALE, DRAGON SCALE, SEA / LAX INCENSE, TM22 TM50; LUCKY EGG (gift) |
| I8 | Gull Rock Cave (sea), hidden | DRAGON SCALE, STAR PIECE |

Every TM the disc never sells (36 of 50) is placed; the test checks it. Mart extras are appended to the disc mart a
+ clerk opens (`p.mart(n)` keyed by quest + mart number), hidden finds go through road/RoadFinds (+ flags
`roads2._find_it1_*`), gifts wrap the person's own script (once, + flag `items.gift_<id>`), the gym TMs follow
`p.giveBadge` (+ flag `items.gym_tm_<n>`). Day-Care related (DEX r2): EVERSTONE (nature pass) and the incenses
(SEA and LAX INCENSE sold at Driftwood Isle, round 1b) - DayCareRules already reads them.

### 18.4 Audit of the existing items' out-of-battle use (before -> after)

| Item(s) | Before this round | Now |
|---|---|---|
| POTION .. MOOMOO MILK, BERRY JUICE | healed by the row's amount, **also a fainted member** | not on a fainted member, not at full HP |
| FULL RESTORE | HP only | HP + every status |
| ENERGYPOWDER / ENERGY ROOT | "can't be used" (row amount 0) | 50 / 200 HP, friendship loss |
| HEAL POWDER, REVIVAL HERB | can't be used | all statuses / full revive, friendship loss |
| ANTIDOTE, BURN / ICE HEAL, AWAKENING, PARLYZ HEAL, FULL HEAL, LAVA COOKIE, BLUE FLUTE | can't be used | the status cured (the effect row's cure bits from the disc) |
| CHERI .. ASPEAR, LUM, ORAN, SITRUS, LEPPA BERRY | can't be used (pocket 3) | cure / 10 HP / 30 HP / 10 PP of a move (round 1b: also in + runs, never fed) |
| REVIVE / MAX REVIVE | **healed 50 / 100 HP on any member** | revive a fainted one to half / full |
| SACRED ASH | can't be used | every fainted member to full |
| ETHER .. MAX ELIXIR | **healed 10 / 255 HP** | PP (one move picked / all); PP now kept between battles |
| HP UP .. ZINC, RARE CANDY, PP UP, PP MAX | can't be used | EVs / level (moves, evolution) / PP maxima; refused on Shadow POKeMON |
| Evolution stones | can't be used | evolution (18.2) |
| REPELs, BLACK / WHITE FLUTE | **healed 100 / 200 / 250 / 50 / 150 HP** | vanilla: can't be used; + runs: repel steps / encounter rate |
| held items with a row parameter (BRIGHTPOWDER, QUICK CLAW, KING'S ROCK, FOCUS BAND, LEFTOVERS, type boosters, SHELL BELL, incenses ...) | **USE healed HP** | can't be used (hold only) |
| YELLOW / RED FLUTE, X items, GUARD SPEC, DIRE HIT, POKe DOLL, FLUFFY TAIL, balls | can't be used in the field | unchanged (pass; battle items: Items47 / STORY) |
| TMs | can't be used | taught (TM table + species bits from colosseum_dex2.lua, cache 66; the forget list), used up |
| scents | Scent45 | pass (unchanged) |
| key items on a spot (native 17) | Link23 | pass (unchanged; a registered spot is asked first) |
| ESCAPE ROPE | can't be used | vanilla unchanged; + caves: out through the exit door |
| shards, mushrooms, pearls, STARDUST, STAR PIECE, NUGGET, HEART SCALE | sell only | pass (sell at half price; key items / price <= 1 refused) |
| buying | round 30 fix | pass |
| party menu ITEM row | "No item to give." | TAKE (held item back to the bag) / GIVE (the bag opens on the member) |
| bag GIVE | FieldBag15 | pass (a + HM / + row can no longer be given) |
| summary MOVES page PP | base maximum, a replaced move's PP shown | PP UP maxima (one "-- items" line in FieldSummary15) |

Vanilla saves change only by these fixes (items that used to heal no longer do; PP is kept between battles and
restored by the Pokemon Center).

### 18.5 Files, hooks, tests

* `src/colosseum/field/Items51.lua` (every run): the rules, the bag wraps (use / useOn / keypressed / draw),
  the move and forget lists, PP through BattleApp (src / new / writeBack wrapped) and FieldShop.heal; hook
  FieldScripts.lua "-- items" line; FieldSummary15.lua "-- items" line.
* `src/colosseum/plus/items/PlusItems.lua` (+ runs): + rows, REPEL / flutes / ESCAPE ROPE, fishing, Evo30
  levelTarget / apply wraps (clock methods, Shedinja), LINK CORD, beauty, friendship growth, marts, finds,
  gifts, gym TMs; hooks PlusBoot.lua two "-- items" lines (install, tick); `data/items/placement.lua`;
  `data/text/en/items.lua` (manifest "-- items" line).
* `tests/colosseum_items1_test.lua` (invented data).

### 18.6 Decisions for the user

1. Day / night evolutions follow the + sky (night 19:30-05:00) instead of the GBA rule (12:00-23:59 = day).
2. The LINK CORD (key item) as the trade substitute, given at the Research Outpost (I6); earlier would make
   Alakazam / Machamp / Golem / Gengar available from I3.
3. Rods: one `fish` table per area split by rod (OLD = the most common entry); separate per-rod tables would need
   DEX data.
4. Feebas' beauty from fed dry berries (no Pokeblocks in Orre).
5. PP kept between battles in vanilla too (the game's behaviour) - a difficulty change for older port saves.

### 18.7 Round 1b (2026-12-16): fixes and real-app proofs

Fixes found by the real-app audit (all in `plus/items/PlusItems.lua`, + runs only):

* **Road outpost marts never opened**: assets/Buildings gives `p.mart` only to the quests it lists (towns2 /
  `martApi`), so every `roads2.mart_*` clerk (Sable Ranch, Wash Depot, Rustgate, Riverbend, Research Outpost, Tower
  Road Stop, Scrapyard, Driftwood Isle) said hello and goodbye with no mart. `M.martScripts` wraps a quest's
  `mart_*` scripts in the content table once (the runner's opts untouched - models/BoxOpen11 reads `opts.fn`).
* **+ marts had no SELL**: a + clerk's mart now opens with the game's BUY / SELL / QUIT menu (stage "menu", as
  FieldShop17 sets for a disc mart), extras or not.
* **Medicinal berries were fed** (beauty) instead of used: ORAN / SITRUS heal, LUM / CHESTO / PECHA ... cure, LEPPA
  restores PP again in + runs; only berries without a field use feed Feebas.
* LAX INCENSE placed (Driftwood Isle, beside SEA INCENSE).
* RARE CANDY's effect row carries the revive bit (its level-up heal): it no longer reads as a revive ("It won't
  have any effect" on a healthy member - round 1's first app run).

Real-app proofs (`scratch_claude/colosseum/items1`, slot 3 CONTINUE, SPEED 4, SPEED 1 for shots and scenes):
Rustgate mart BUY of a WATER STONE with real keys (BUY / SELL menu, list, quantity, "Bought"); the stone used from
the bag -> "Use on which POKeMON?" -> the evolution scene (EEVEE -> VAPOREON); LINK CORD on KADABRA -> ALAKAZAM;
LINK CORD on ONIX refused without METAL COAT, then with it -> STEELIX, the coat used up; RARE CANDY Lv 26 -> 27;
PROTEIN +10 ATTACK EVs; SUPER REPEL 200 steps counting down on foot; Sable Hollow's crate (SUPER POTION x2) and
the hidden MOON STONE; ESCAPE ROPE out to the cave mouth on R1, refused outside a cave; every item row 1-348
classified and used in the app on a member set up to need it (`out/audit_app.txt`).

## 19. Progress tracker

One table for the whole plan, updated by every round (LEGENDS round 1 created it, 2026-12-16). Status: **built** (in
the repo and played in the app), **partial** (in the repo, parts missing or not yet played), **not started**.
Round numbers name the round that last changed the row.

### 19.1 Chapters (3.3)

| # | Chapter | Status | Notes |
|---|---|---|---|
| P1 | Last Job | not started | |
| P2 | The Long Road | partial | R1 road, Sable Ranch outpost, relay hut (ROAD r1-r4); no chapter script |
| I1 | Dust Trail | **built + played** (LEGENDS r8, 19.20) | main quest `i1` (CORRA VELL, 7 steps): CORRA inside Phenac's south gate, the TRAIL MOUTH beside R1 just outside the city (LegendRoad roadMark + newDoor), the 2-room PHENAC OUTSKIRTS (`plus:i1_trail` dunes + `plus:i1_camp`), TYPE PUZZLES FLYING / FIRE / GROUND, DACE (Shadow HOUNDOUR sh01 + Shadow TRAPINCH sh02, the roster's holder) - knocked out -> owed by 3.7; the AZURILL EGG (LegendEgg gift eggs); side quests SQ07-SQ11 all built (SQ10 Dace Again after the chapter, SQ11 the PICHU EGG) |
| I2 | The Old Waterworks | **built + played** (LEGENDS r6, 19.15) | main quest `i2` (ILKA, 8 steps), the 5-room PHENAC WATERWORKS, three pumps by TYPE PUZZLE (ELECTRIC / WATER / FIRE) + the cistern's water levels, PEON SLUICE twice (Shadow GRIMER / KOFFING / MAGNEMITE rows sh04-sh06), PSYDUCK rescued, the maker's mark (E10 hook), WATER STONE; side quests SQ12 / SQ14 / SQ16 built; SQ13 (trade) / SQ15 (stadium wing) wait; ILKA's tag-partner double not built (PlusBattle has no partner side) |
| I3 | Rustgate | **built + played** (LEGENDS r7, 19.17) | main quest `i3` (WHIT, Duking's runner; 9 steps), the RUSTGATE MINE HEAD in Pyrite's south canyon, 5 of the mine's 7 rooms (adit, haulage shaft, No. 3 ore gallery, holding cells, deep lab), TYPE PUZZLES ROCK / STEEL / GROUND / FIGHTING, the POINTS lever + the MINE-CART RIDE (down line / up line, ride camera), a collapsing floor, GRAVEL (Shadow NUMEL / BALTOY sh07 / sh08) and BRASK (Shadow ONIX sh09; escapes), NUMEL rescued, HARD STONE; side quests SQ19 / SQ20 / SQ21 / SQ23 built + played; SQ17 (trade) / SQ18 (cart time trial) / SQ22 (alley rumble) wait; Rustgate outpost on R4 (ROAD r2) |
| I4 | The First Glow | **built + played** (LIGHT r2, 7.10 / 19.20) | Agate Day-Care (DEX r2); the Relic Hollow's four rooms + the Relic Circle, Sefa, the Light NATU's BOND encounter, the end beat that sets `light.unlocked`, SQ24 / SQ26 / SQ27 / SQ28 / SQ57 - played to DONE on STORY r29's d29j save (one logged fixture: the trip to Agate's Relic Cave by warp); LIGHT r3 (7.11 / 19.24): the Hollow's rooms sculpted (rock, roof, round dais, standing stones), SQ25 / SQ29 / the board's Light requests played, MAVE / RENNA / DOLAN fought, the Hollow's day / night tables |
| I5 | Valley Echoes | **built + played** (LEGENDS r9, 19.21) | main quest `i5` (OLD TOBIN, 9 steps): the OLD VALLEY TRAIL's rock arch in Mt. Battle's east cliff -> `plus:i5_ridge` ECHO RIDGE + `plus:i5_vista` HIGHMESA OVERLOOK, three cairns, three trail battles (HIKER WALT, CLIMBER ODA, CIPHER SURVEYOR KETT = a 3.7 re-issue holder), TYPE PUZZLES ROCK (the cleft's slab) / FLYING (SQ32's rope), the LIGHT PHANPY by bond (LightBond), PROTEIN x2; SQ30-SQ33 all built + played; **LQ01 Frostvein Hollow (LEGENDS r1)** now follows it (Tobin asks once I5 is done); MQH Brood Works designed only |
| I6 | Signal at the Mesa | **built + played** (LEGENDS r10, 19.23) | main quest `i6` (JUNO, 8 steps): the relay station's SERVICE ROAD off R3 (LegendRoad newDoor, R3 reserved entry `i6:to_i6_yard`) -> `plus:i6_yard` (HOLT, Shadow MAREEP sh64), `i6_hall` (ROWE, the dead mast lift), `i6_vault` (the POWER-JUNCTION TRIAL in the wiring board's order, POISON `rusted_lock`), `i6_tower` (STEEL `metal_plate`, VANCE), `i6_roof` (SABLE, Shadow ELEKID sh65, a 3.7 re-issue holder; the coded TRANSMITTER cut); UP-GRADE + PP UP x2; SQ34-SQ37 all built + played (SWABLU gift, the OBSERVATORY KEY 0x7E68); LQ02's key quest lq02k now waits for I6 (migration kept). **LQ02 The Storm Mast** (LEGENDS r3/r5) as before |
| I6b | The Annex Line (proposed, DISC HUNT r1) | **built + played** | side quest `dh1` at the 1101 + 3-badge point: TALLO, the COURIER, the ANNEX DISK (key item), the freight UFO to THE GLASS ANNEX, the slider hall (ELECTRIC generator), the tube lift, DIRECTOR ORMAND (17.21) |
| I7 | Freight Line | **built + played** (LEGENDS r11, 19.26) | main quest `i7` (OLD HENNICK, 7 steps): the freight platform's TURN-OFF west of R4 across from the depot spur (LegendRoad newDoor, R4 reserved entry `i7:to_i7_platform`) -> `plus:i7_platform` (dusk; DREW, Shadow GRIMER sh74; VESK boards, the train pulls out) -> `i7_box` (the ELECTRIC interlock `generator` opens the lever gallery; the LEVER FRAME trial in the route board's order 3-1-4-2 sets the points for B4; TESS, Shadow SABLEYE sh75) -> `i7_shed` (FIGHTING `heavy_crate` off the handcar's rails; COLT; the HANDCAR) -> `i7_b4` (the dead-end SIDING, the stopped freight) -> `i7_cars` (PIKE; VESK, Shadow MAWILE sh76, a 3.7 re-issue holder - he escapes down the old tunnel; the BRAKE); TM46 THIEF + MAX REVIVE; SQ38-SQ41 built + played (the MARKET CARD 0x7E6C, RARE CANDY, the FREIGHT LINE fast travel, CHINCHOU). **LQ03 The Kiln Car** (LEGENDS r4/r5) as before |
| I8 | Eve of the Tower | not started | |
| E1 | After the Tower | **built + played** (POSTGAME r1, 19.25) | main quest `e1` (SABLE; mail, the Stand's radio, SABLE's count of the missing Shadows, ULTRA BALL x5); gyms 5-8 + HM05-08 after the credits (PLUS r11-r13); SQ44 not built |
| E2 | Recovery Squad | **built + played** (POSTGAME r1, 19.25; 3.5 as built) | main quest `e2` (SABLE, 10 steps): BRASK's eight cells (4 town buildings + 4 road mouths), 8 puzzles, 16 trainers, the RECOVERY rule (owed + gone + Shadows return with every cell boss), sh20-sh23 + sh77-sh80, the third egg (TOGEPI), `e2.part1` (E3) and `e2.done` (E4 / E17); SQ45-SQ47 not built |
| E9 | Relic Depths | **upper Depths built + played** (LIGHT r4, 7.12 / 19.25) | the gate (three sealed hearts), the Relic Stone's beat, the Circle's opened drum, SEALED STAIR / BEAM HALL / SHIFTING HALL, ISKAR / BRENN (sh72 / sh73) / OMA; the Time Grove's door = the end hook (E10) |
| E3-E16 | the post-game chapters (E9's upper Depths: row above) | not started | Cinderstep + Ember Cave (PLUS r12/r13) stand where E4's caldera route will pass |
| E17 | The Umbral Works (UMBRAL r1-r3, section 21) | **DONE: all three floors built + played to the chapter's end** (19.19, 19.19b, 19.19c) | main quest `e17` (TAMSIN; 19 steps): the WATER BOARD pump house, B1 (P1 SEAL, P2 VALVES, P3 PURGE, HARROW, the B1 TAKEOVER), B2 (P4 JUNCTIONS, P5 DARK MAZE, the guarded cot, LISETTE, the UMBRAL LENS, the B2 TAKEOVER), B3 (the lens-read stair seal, the CONTAINMENT CORE: vents, VALE / CORVIN, P6 FINAL OVERRIDE; DIRECTOR THANE: phase rule + second phase; THE FINAL TAKEOVER; THANE escapes with the LEDGER -> E13); SQ61-SQ63 built + played; 23 + Shadows sh47-sh63, sh66-sh71 |

### 19.2 Legendary quests (section 8)

| LQ | Legendary | Status | Parts |
|---|---|---|---|
| LQ01 | Articuno | **built** (LEGENDS r1; look LEGENDS r2) | gate, giver, mail, journal steps + map places, trail + clues, scout (Shadow Snorunt), STRENGTH boulder, 3 ice caverns + pipes, chamber, Halvard double + HAIL phase, snag, 3.7 re-snag (tests), reward; purification = the disc systems (gauge 80). r2: the cold look (glossy ice, frost, rocks, roof, icicles, snow, mist, grade, framing camera, ARTICUNO on chains + aura), type puzzles FIRE (pipe 2's ice block) / ICE (spring walkway) wired. **r5: the KEY - the trail chained until the WEATHER PASS (key quest lq01k "A Pass in the Ice": RANGER CALLA, the WEATHER UNIT COURIER, the FIRE cold case), played on the Dakim-point save; migration keeps older saves in** |
| LQ02 | Zapdos | **built** (LEGENDS r3: played end to end) | quest, giver, steps, trainers (techs, LIESEL + RAIN start rule, liesel2 rematch, the engineer's 3.7 re-snag Lv 51), Shadow rows; the mesa with the power-ROUTING junctions, GROUND / ELECTRIC type puzzles, the storm look, ZAPDOS caged at the mast. r3: R3 trail mouth (disc arch / ledges / lanterns + a fence gate, shut with a line until 1101 + 3 badges), lift fixed (it stopped short of T3), LIESEL's support team 41-42 -> 38-39, T0 relief + disc rock dressing; PLAYED on the d32b save: road -> mesa -> 3 tiers routed -> LIESEL (rain) -> snag -> lost -> rematch (liesel2) won -> MARTA's MAGNET -> heart gauge on the summary. Not played: the 3.7 engineer re-snag (tests only). **r5: the KEY - R3 trail gate shut until the MAST KEY (key quest lq02k "The Lineworkers' Key": LINEWORKER TEO, the ELECTRIC relay box, the SIGNAL RUNNER), played on the 1101 save; the shut road gate now holds Wes (it did not before)** |
| LQ03 | Moltres | **built** (LEGENDS r4: played on the real save) | quest, giver, 8 journal steps, trainers (smuggler + Shadow ABSOL, KILNER + SUN start rule 38-39 support, kilner2 rematch, the 3.7 STOKER Lv 53), the depot (rails on the Under's sleepers, the Stand's container cars / locomotive, the Under's subway train, switch tower, night light, kiln yard), B4 (dark, FLASH, laid-up train, red emergency lamps), the KILN CAR (a sealed subway car: heat glow, embers, smoke; MOLTRES in its doorway once open), WATER type puzzle `fire_wall` + the water-tower VALVE (legendDouse), CHARCOAL; played: spur -> HENNICK -> fence -> smuggler -> B4 (FLASH) -> kiln yard -> valve -> doors -> KILNER (whiteout, then won with MOLTRES knocked out) -> 3.7 revisit -> the STOKER (see 19.9 for the snag outcome). **r5: the KEY - R4 spur gate shut until the YARD KEY (key quest lq03k "The Yard Key": SWITCHWOMAN DORRIT, the FIGHTING key-box crate, the SNAGEM LOOKOUT), played on the LQ02-done save (its MAST KEY came by migration)** |
| LQ04-LQ18 | the post-game legendaries | not started | roster rows + quest metadata only (`shadow/roster.lua`, `shadow/legendaries.lua`) |
| LQ10 | Regirock | partial: ENTRANCE + GATE only (DEEP DESERT r1, 15.22) | the Rock Vault's SEAL at the north wall of the SUNKEN SHRINE (`plus:desert_ruin`) in the SABLE DEEP off R1, inside the storm (DUST GOGGLES); answers after the credits with badge 2 (`desert.vault_found`); vault rooms, Crag, the glyph puzzle not started |
| - | Raikou / Entei / Suicune | built (disc) | the disc's own |

### 19.3 Areas (section 9)

| # | Area | Status |
|---|---|---|
| 1 | Snagem hideout, before | not started |
| 2 | Sable Flats / relay / ranch | partial (R1 + Sable Ranch outpost) |
| 3 | Phenac outskirts trail | **built + played** (LEGENDS r8): the rock gate beside R1 just outside Phenac (disc desert arch / hoodoos / ledges / lanterns / fence by reference, the road's door + way back brought by the quest) -> `plus:i1_trail` PHENAC OUTSKIRTS (Phenac's sand as walked dunes with ridges, soft worn trails, Pyrite rock tinted to sandstone, the ridge's one cleft, the bramble pocket, palms / cacti / bones / desert rock) -> `plus:i1_camp` DACE'S CAMP (tents, fire, loot, truck, the antlion pit); couriers' supply crates as rests |
| 4 | Phenac Waterworks | **built + played** (LEGENDS r6): the WATERWORKS GATEHOUSE on Phenac's south plaza (`overlays/M1_out_i2`) -> `plus:i2_intake`, `i2_tunnels`, `i2_cistern`, `i2_oldpump`, `i2_transfer` (Phenac sandstone / glyph plaster + the Under subway's concrete by reference, the disc's water, Pyrite / Cipher lab / Snagem machinery pieces); the stadium side wing not built |
| 5 | Rustgate Mine + Deep Lab | **5 of 7 mine rooms built + played** (LEGENDS r7): the MINE HEAD overlay on Pyrite's south canyon (`overlays/M2_out_i3`; LEGENDS r8: the way in is the ADIT MOUTH itself - a timber set + dark frame in the canyon wall, an ore-cart line running into it, neon arrow + lanterns; the lamp house stands back as the miners' shed under the girder-tower headframe) -> `plus:i3_adit`, `i3_haulage` (the cart ride), `i3_gallery`, `i3_cells`, `i3_lab` (Pyrite rock / dirt / iron, the Under's timber and subway concrete, the police station's rail strip, the Cipher lab's panels and terminals, all by reference); the mine's last two rooms (the flooded sump, the old shaft bottom) and E7's four Deep Lab rooms not built; Rustgate outpost on R4 (ROAD r2) |
| 6 | Agate Hillside (Day-Care) | built (DEX r2) |
| 7 | Relic Hollow | **built + played** (LIGHT r2): the way down behind the RELIC STONE (`overlays/M3_shrine_1F_i4`: a carved slab between two standing stones at the dais's north rim) -> `plus:i4_stair` HOLLOW STAIR, `i4_roots` ROOT GALLERY, `i4_echo` ECHO HALL, `relic_circle` THE RELIC CIRCLE (the Agate cave's laid stone / moss / carved blocks and the sanctuary's paving, grass, cliffs, pines and its sun-dais by reference; ORIGINAL carvings, light shafts and motes: `plus/light/LightHollow`); the Relic Depths below (E9 / E11) not started |
| 8 | Mt. Battle side trails | **built + played**: the FROSTLINE TRAIL (`plus:lq01_trail`, LEGENDS r1/r4) and (LEGENDS r9) the OLD VALLEY TRAIL - a rock arch in the plaza's east cliff (`overlays/D2_out_i5`) -> `plus:i5_ridge` ECHO RIDGE (meadows on Agate's meadow grass, Mt. Battle rock faces with height, knolls, the ridge's cleft, the climber's shelf behind a gully, two rangers' trail boxes) -> `plus:i5_vista` HIGHMESA OVERLOOK (a low-lipped grass shelf in open sky, a spring with banks) |
| 9 | Watchtower Mesa + Observatory | partial: **the WATCHTOWER RELAY STATION (LEGENDS r10): yard (sandstone cliff segments, the Under kit station, girder-tower mast, dishes), signals hall, cable vault, mast tower, roof (open sky, the desert 220 u below)**; the mesa (`plus:lq02_mesa`: tiers, routing junctions, mast, storm look; r3: T0 dunes (PolishRelief) + disc desert rock on the tier faces, the R3 trail mouth; r4: the deflectors / earth sinks / lift wear disc lab / plant pieces (legendSkins), sink glows, the trail mouth's fence gate seated in its line, the library sign board, a flat-rock trail floor through the arch); no observatory |
| 10 | Ironhollow Rail Depot, Under B4 | **built** (LEGENDS r4 + r11): `plus:lq03_depot` (yard + kiln yard, night) and `plus:lq03_b4` (service tunnel, dark); the R4 spur's fence + gate (r3, seated r4); LEGENDS r11 (I7): `plus:i7_platform` (the freight platform, dusk), `i7_box` (signal box), `i7_shed` (engine shed), `i7_b4` (Under B4's dead-end siding), `i7_cars` (the freight cars) - the plan's 4 depot rooms + B4 + the train cars |
| 11 | Recovery cells | **built** (POSTGAME r1: `plus:e2_cellar` / `_coldstore` / `_rootcellar` / `_quarry` / `_pumproom` / `_depot` / `_shack` / `_pit`) |
| 12 | Snagem hideout, rebuilt | not started |
| 13 | Sunscar Caldera | not started (Cinderstep volcano town + Ember Cave built nearby, PLUS r12/r13) |
| 14 | Saltwind Cove + Isles | partial: Saltwind Cove, Driftwood Isle, sea + seabed (ASSETS r2 / ROAD r2-r3) |
| 15 | Saltwind Deep | partial (the seabed map, ROAD r3) |
| 16 | Highmesa + Spire | not started |
| 17 | Golem Vaults | partial: the Rock Vault's sealed entrance in the Sunken Shrine (DEEP DESERT r1, 15.22); the ICE VAULT's sealed entrance in THE DEEP RIME + its RIME KEY quest (ICE r1, 15.23; the vault rooms not started) |
| 18 | Starfall Basin | not started |
| 19 | Relic Depths + Time Grove | not started |
| 20-22 | Green Age / Founding era / future ridge | not started |
| 23 | Summit; sand-crawler | not started |
| 24 | Glass Labyrinth | not started |
| 25 | Frostvein Hollow | **built** (LEGENDS r1; cold look LEGENDS r2); r4: the Frostline Trail (#8) floor as a soft-edged snow trail + snow patches, the ICE walkway as a glossy sheet once frozen |
| 26-32 | Wreck Reef, Whirl Shoals, Brood Works, Bloomvale, Ember Steppe, Tidewrack, Dragonspine | not started (designed) |
| 33 | SABLE DEEP (R1, east; DEEP DESERT r1) | **built + played** (15.22): storm wall, dunes / spires / pits / skiff / bones, 5 finds, own wild tables, the SUNKEN SHRINE (`plus:desert_ruin`) + LQ10's seal; ROSKA'S DUGOUT (`plus:desert_dugout`) by the relay hut |
| 34 | SALTGLARE DEEP (R6, west; DEEP DESERT r1) | built (15.22): storm wall, the Glare Circle, a swallowed survey truck, salt spires, 5 finds, own wild tables |
| 35 | **THE NORTHREACH** (R15 THE FROSTLINE ROAD north of Agate; ICE r1) | **built + played** (15.23): the forest-to-snow road, frozen lakes (slide), ice cliffs, two frozen falls, glaciers, blizzards / aurora; RIMEHOLD outpost (rest, supply, lodge); the RIMEGLASS CAVERN + THE DEEP RIME (`plus:ice_cave1/2`); main quest "Word from the North" + key quest "The Rime Seal"; world-map marker (FLY / FAST TRAVEL) |
| 37 | THE UMBRAL WORKS (UMBRAL r1-r2, chapter E17; section 21) | partial: the pump house (D1_out overlay), B1 (`plus:e17_intake`, `plus:e17_tanks`, `plus:e17_pumps`) and B2 (`plus:e17_ward`, `plus:e17_galleries`, `plus:e17_control`) **built + played**; B3 designed |
| 36 | THE GLASS ANNEX (DISC HUNT r1; 35 left for ICE's Northreach) | **built + played** (17.21): `plus:annex_dock` (ANNEX LANDING), `plus:annex_slides` (SLIDER HALL), `plus:annex_lab` (ANNEX LAB); TALLO's freight dock in the Under (overlay) |

### 19.4 Systems (11.1 and later sections)

| System | Status |
|---|---|
| + mode, save, flags, content loader, scripts, editor | built (PLUS r1-r3) |
| P*DA JOURNAL (MAIN / SIDE, steps, NOT YET reasons), mails, world-map markers | built (PLUS r2-r3) |
| + trainers / wild battles / catching | built (PLUS r2-r3, r10) |
| + Shadow POKeMON (rows, snag, heart, purification via the disc systems) | built (PLUS r11; LEGENDS r1: legendary snag rate 15 as the disc's beasts) |
| Boss PHASE RULES (weather at HP threshold / at start) | built (LEGENDS r1, `plus/legends/LegendPhase`) - team swap / mid-battle scenes not started |
| Legendary shown in its room | built (LEGENDS r1, `plus/legends/LegendField`); r4: legendDouse (a second way to solve a type puzzle), legendSkins (an obstacle wearing a library piece), legendHide; road trail-mouth pieces seated + lit |
| Rail / night / fire look (LegendLook r4: steel rails over the catalog `legends` sleepers, embers, coloured / rising smoke and steam, `when` on glows / mist / ice) | built (LEGENDS r4) |
| Summary picture of a model posed far from its bind box (the legendary birds) | fixed (LEGENDS r4, `plus/legends/LegendSummary`, one `-- legends r4` line in field/FieldSummary17.view: ZAPDOS's picture was empty) |
| CONTINUE in + rooms (the + room in the port's continue record, a twin in the + state) | built (LEGENDS r2, `plus/PlusContinue`) |
| Trail markers / chapter gates at ROAD's quest doors (`roadMark`: disc pieces on the land, a gate obstacle wearing a disc piece, the closed line) | built (LEGENDS r3, `plus/legends/LegendRoad`; R3 mesa trail + R4 depot spur) |
| Legendary area KEYS (`plus/legends/LegendKeys`: `legendKey` on the legendary quest, key item rows 0x7E30 + LQ, locks, migration, `roadAdds`, road gates that hold) | built (LEGENDS r5): LQ01-LQ03 keys + their three key quests, played |
| Cold / storm room look (ice sheets, frost, rocks in disc rock, roof, icicles, snow, rain, lightning, grade, framing camera) | built (LEGENDS r2, `plus/legends/LegendLook`) |
| Re-snag rule 3.7 | **built** for every + Shadow (LEGENDS r7, `PlusShadow` re-issue: a won battle marks its un-snagged + Shadows `shadow.ko_<id>`; a + trainer with `reissue = { slots, chapter, levels }` fields the owed ones of EARLIER chapters 5 levels up in front of its own team, once - then `reissued_` / `gone_` (E2)); first holder: I3's CIPHER COURIER; seen live with a logged fixture (I2's Shadow GRIMER back at Lv 34); legendaries keep LQ01-LQ03's own scripts (LQ02 rematch played r3, LQ03 stoker played r4); E2's cells for `gone_` not built |
| Gyms 1-8, badges, HM01-HM08, field moves, obedience | built (PLUS r7-r13) |
| Open road (14 segments), outposts, sea, seabed, weather | partial (ROAD r1-r5, WEATHER r1); R7 / R10-R14 wait for destinations |
| Asset library, building kit, interiors | built (ASSETS r1-r4, INTERIORS r1) |
| Day-Care + eggs | built (DEX r2) |
| Items (+ rows, evolution items, rods) | built (ITEMS r1) |
| TYPE PUZZLES (shared kit) | built (PLUS r14 `plus/puzzle/*`); wired in LQ01 (FIRE, ICE) and LQ02 (GROUND, ELECTRIC) by LEGENDS r2; LQ03 WATER (the kiln car's doors, `fire_wall`, no loan: the water-tower valve) by LEGENDS r4; chapter I2 ELECTRIC `generator` / WATER `basin` / FIRE `brazier` (the three pumps) + FIGHTING `heavy_crate` (SQ16) by LEGENDS r6 |
| The Works' MACHINERY (`plus/umbral/UmbralLook`: churning concentrate tanks, pulsing tubes, pods with captive POKeMON, flooding trenches, the umbral film, the darkness bank, hazard vents, valve wheels, the violet -> gold SECTION takeover) and the LIGHT SEAM (`plus/umbral/LightSeam`, `UmbralScript`: p.light / p.lightOwned / p.lightGate) | built (UMBRAL r1-r2, section 21): + `fog` (P5), the steel shade, stripes, lamps, tank / tube detail, light shafts + bloom |
| TYPE PUZZLES in side content (PLUS r14) | built: R1 SABLE HOLLOW sand mound (GROUND, FULL HEAL), R2 WASH GROTTO miners' crate (FIGHTING, MAX REVIVE); 16 types / 24 things, loan POKeMON so nothing soft-locks (16.19.1) |
| DISC ANIMATED SETS by reference (DISC HUNT r1, `plus/dischunt/DiscSets`, 17.21) | built: any disc room's prop set (its own clips) in a + room or a disc room - loop / still / near / RIDE (the UFO, the tube-lift capsule carry Wes and Rui by Ride9's rule between rooms); the disc survey gap list (17.21.1) |
| Gym redesign, one distinct mechanic per gym (PLUS r14, `plus/puzzle/GymMech14`) | built: 1 mine carts + collapsing slabs, 2 belts + magnet crane, 3 light beams + mirrors, 4 water levels + floats + current, 6 updrafts + wind tunnels, 7 sliding + snow piles + thin ice, 8 the dragon trial in fog; gym 5 = PLUS r13. Gyms 1-4, 6, 7 played end to end on real saves (gym 7's leader with a fixture team); gym 8 played to SAYRE, who won (16.19.4) |
| DEEP DESERT storm zones + the DUST GOGGLES key item (+ row 0x7E15), MAIN QUEST "Eyes for the Deep" (DEEP DESERT r1, `plus/desert/*`, 15.22) | built: storm wall (push + clamp + line), forced area sandstorm + dense screen layer + fog, goggle lenses, battle sandstorm inside, road events off the road suppressed |
| NIGHT LIGHTS: windows, lamps, lanterns, fires, lava, neon, screens, vehicles give light at night, sized by the piece (LIGHTS r1, `plus/lights/*`, 20) | built: per-piece light table (catalog row `light` > LightPieces > auto-tags; kit windows), nearest-first point lights under a per-preset budget, glow sprites + ground pools, light on people / pieces, the night look of the road props and people; roads + outposts, outdoor + areas, caves |
| Light / Radiant / IRIDESCENT POKeMON, Glow, Light purification, sealed hearts | **built** (LIGHT r1, 7.9, 19.19; LIGHT r2, 7.10, 19.20: the IRIDESCENT tier, the BOND encounter, the Relic Circle's stones, the I4 unlock): Glow sources / rates / gates, LIGHT + RADIANT tiers, the stat bonus, 5 Light moves, LIGHT BURST, the gold aura, summary / party / journal LIGHT tab, the trial + ritual (simple scenes), seals + R6 multi-RADIANT rule, links (R7); played to RADIANT on a real save with logged fixtures. Wild Light / bond encounters and the I4 places not started |
| Era layers (E10), era encounters | not started |
| In-field trades | not started |
| A + gift with six in the party (PlusField.givePokemon) | built (LEGENDS r6): it goes to the PC as a snag does (box19 -> field/Pc33), the script says so; it used to be refused; played again in I3 (MARA's GEODUDE went to the PC, LEGENDS r7) |
| Mine-cart RIDE camera (a GymMech14 rider's `cam`: chase camera behind the cart, clamped to the room's camera side, eased; the room's camera back at the end) | built (LEGENDS r7, `plus/legends/LegendRide`, two "-- legends r7" lines in GymMech14's ride step) |
| Gift EGGS / POKe COUPONS from quest scripts (`plus/legends/LegendEgg`: p.giveEgg / p.giveCoupons; the Day-Care's egg record, hatched by its step counter) | built (LEGENDS r8; one "-- legends r8" line each in PlusField / PlusScript) |
| A trail mouth a road has no door for (LegendRoad roadMark `newDoor` / `newEntry` + `backDoor`: the quest adds the road door and its appended way-back entry) | built (LEGENDS r8, I1 on R1) |
| Stable road entry numbers (`plus/legends/LegendEntries`: appended road entries keyed `<owner>:<door>` with a fixed reserved order per road - R1 shrine / dugout / I1, R5 Cinderstep - placeholders for absent ones; DesertLink / TownLink / LegendRoad use it) | built (LEGENDS r9) |
| Road look at trail mouths: the ribbon's soft VERGE (RoadRibbon.vergeVerts, all roads), `legendSands` (sand-only ground round a mouth, road/Terrain kindL), the parked bike not drawn in the foot camera's foreground (LegendRoad.nearBike) | built (LEGENDS r9) |
| Shared + Shadow rows: one Shadow, one POKeMON (PlusShadow.dropShared, 3.7) | built (LEGENDS r9) |

### 19.5 LEGENDS round 1 (2026-12-16): LQ01 Frostvein Hollow, the phase rules, LQ02 / LQ03 foundations

New this round (kit `scratch_claude/colosseum/legends1`, cache 71 from `shared_cache71`, no import):

* **LQ01 "Frostvein Hollow"** (`quests/lq01.lua`, `text/en/lq01.lua`, `trainers/lq01.lua`, `overlays/D2_out_lq01.lua`,
  `rooms/lq01_trail.lua`, `lq01_ice1..3.lua`, `lq01_chamber.lua`): gate disc flag 2678 (Dakim) + 2 badges; OLD TOBIN (disc
  char 15) at the old trail's mouth on Mt. Battle's west lawn (gate posts, signpost, lantern; a + door into
  `plus:lq01_trail`); Tobin's mail when the gate opens; MAIN quest in the JOURNAL with 8 steps, each with a map place.
  FROSTLINE TRAIL (canyon, Mt. Battle turf + cavern rock by reference, frosted path, pines / basalt originals, the WEATHER
  UNIT's pipe posts): three clue triggers (frozen spring, frosted pines, the pipe) -> the scout (Shadow SNORUNT Lv 40 +
  SNEASEL) at the rock wall -> the STRENGTH boulder (a disc rock piece `desert.boulder_c` by reference - HmObstacles
  "-- legends" line) pushed twice -> the cave mouth. FROSTVEIN HOLLOW: three ice caverns (hm/HmGym11 `ice`, rocks as
  stoppers, the solver in `tests/colosseum_legends1_test.lua` proves each solvable on the room's own collision and that
  straight north never crosses), a frozen cooling pipe valve on each landing (3 flags), a WEATHER UNIT tech (SWINUB / SPHEAL)
  in the second. THE COLD-PLANT: Cipher lab machinery pieces, a deck, ARTICUNO shown above the plant (its disc battle model,
  `plus/legends/LegendField`, until snagged / gone), HALVARD (new) stops Wes: DOUBLE battle, Shadow ARTICUNO Lv 44 + GLALIE /
  PILOSWINE / DEWGONG (35-36); phase rule HAIL for 5 turns at half HP; snag -> `snagged`, knocked out -> 3.7: after Wes has
  left the Hollow once, a PLANT TECHNICIAN holds it (Shadow ARTICUNO Lv 49, one battle); knocked out again -> it flies off,
  the quest closes with a note. Tobin's reward: NEVERMELTICE (disc item 212). Purification: the disc systems with the +
  row's large gauge (80 = 8000).
* **Boss PHASE RULES** (`plus/legends/LegendPhase.lua`, one "-- legends" line in PlusBattle.start): `phase = { { at = "hp",
  species, below, weather, line } | { at = "start", weather, line } }` on a + trainer row; the line, then an ordinary
  5-turn weather of battle/Weather1 (start line, kind-4 sequence, end-of-turn hurt / stop). Fires once.
* **Legendary in its room** (`plus/legends/LegendField.lua`, one "-- legends" line in HmGround.tick): `legendShow`.
* **+ legendary snag rate 15** (PlusShadow.LEGEND_RATE, "-- legends" lines): round 11 used 3; the disc's own legendary
  Shadow rows (ENTEI / RAIKOU / SUICUNE in colosseum_battle19) snag at 15.
* **LQ02 / LQ03 foundations**: quests (gated: 1101 + 3 badges, NOT YET with the reason in the journal), givers (LINEWORKER
  MARTA; OLD HENNICK), villains (STORM LEAD LIESEL with a RAIN start rule; SMUGGLER BOSS KILNER with a SUN start rule), techs /
  smuggler with the roster's Shadows (Voltorb, Porygon, Absol), rooms `plus:lq02_mesa` (3 tiers, ramps, 3 junctions in order,
  the girder mast), `plus:lq03_depot` (yard, locomotive, switch tower, walled kiln yard) and `plus:lq03_b4` (dark, FLASH).
  Their road links are ROAD's (R13 Watchtower, R7 Ironhollow): **note to ROAD r5** - doors to `plus:lq02_mesa` entry 1 and
  `plus:lq03_depot` entry 1 are wanted at those segments' ends; until then the rooms have placeholder exits (D1_out / M2_out).
* **TYPE PUZZLE TODOs** (coordinator request; COLOSSEUM+ r14's kit wires them next round): LQ01 FIRE melts the second pipe's
  valve seal (alt: wrench it by hand), LQ01 ICE freezes the spring into a walkway (optional find); LQ02 GROUND earths the live
  junction (alt: the tech throws it), LQ02 ELECTRIC powers a lift shortcut (alt: the ramps); LQ03 WATER cools the kiln car's
  doors (alt: the water tower lever). Listed in each quest's `typePuzzles`.

Left for round 2: LQ01 look (the rooms are walkable and dressed by reference, but sparse next to the disc's caves - more
rock pieces, ice formations, frost decals without the patch steps, a real cold-plant model, falling-snow particles);
LQ02 / LQ03 play-throughs, road links, junction routing, freight cars, Zapdos / Moltres shown, their re-snag; the
general 3.7 re-issue for other + Shadows (the scout's SNORUNT is gone once knocked out).

**Played** (real app, kit `legends1`, SPEED 4 for travel / walks / battles, SPEED 1 for the judged frames; the real STORY
checkpoint `r29/ckpt/d29j_s02` = Mt. Battle's plaza just after DAKIM (flag 2678) in + slot 1). FIXTURES (logged): circuit
badges 1 + 2 and HM02 owned (no save has two badges at the Dakim point), 10 ULTRA BALLS (the save carries none).
Run 1: STRENGTH taught to UMBREON from the bag -> TOBIN on the west lawn (mail arrived) -> the trailhead door -> the three
clues -> the scout's battle (Shadow SNORUNT shown with its aura; knocked out, not snagged) -> STRENGTH x2 -> the Hollow ->
the three ice caverns slid as solved -> three pipes -> the grunt -> HALVARD: the HAIL phase fired at ARTICUNO's half HP
(the line, the hail) -> WHITEOUT (the party arrived worn down). Run 2 (after the whiteout: FAST TRAVEL Outskirt Stand -> Mt.
Battle, the boulder pushed again, the caverns again): HAIL again, one ball, WHITEOUT. HALVARD's other POKeMON lowered 37-38
-> 35-36. Run 3: four balls - **ARTICUNO SNAGGED** (Shadow id 1036, heart 8000 = the large gauge) - then the battle lost
(whiteout, the snag kept). Fix found: HALVARD's rematch after such a snag now fields his team WITHOUT ARTICUNO (`halvard2`).
Run 4: back to the chamber, HALVARD's rematch WON, TOBIN -> NEVERMELTICE -> quest DONE. AIDS: one warp chamber -> D2_out
after the rematch (the walk back over the ice was not driven); one warp at the start of run 4 (below). Vanilla save files'
SHA-1 unchanged.
**FINDING (for COLOSSEUM+ / STORY)**: a CONTINUE whose spot was last saved inside a + room puts Wes in that room's BASE disc
room (`M1_houseA_1F`, a Phenac house) instead of the + room or the restart place - run 4 started there (aid: warp).
Shots (`scratch_claude/colosseum/legends1/shots`): l1_a01_d2out_trailhead, l1_a03_trail_arrive, l1_a06_scout_cmd,
l1_a07_boulder / l1_a08_boulder_moved (the disc rock piece), l1_b01_ice1, l1_c03_halvard_cmd (Shadow ARTICUNO),
l1_r04_halvard_phase_line + l1_r04_halvard_hail_2 (the phase rule), l1_f02_tobin_reward.

### 19.6 POLISH status per area (POLISH round 1, 2026-12-16; details in 17.17)

Polish status: **polished** (before / after default-camera shots, critique fixed, walked in the app), **partial** (pass done,
known gaps listed), **not polished**. Walk = PART WALK in kit `polish1` (SPEED 6, each area entered by a FIXTURE warp to
its entry 1, every + building door in and out, one person talked to, the way out walked to its destination).

| Area | Polish | Walk result | Gaps left |
|---|---|---|---|
| Agate Hillside (Day-Care meadow) | polished (POLISH r1, r2: relief, lantern posts, village signs; r3: the Relic Stone sanctuary's pines; r4: the pines at scale 0.46-0.55 beside the cottages) | r2: house + cottage doors in / out, Orwin talked to, out to Agate (M3_out) | - |
| Day-Care house / herb cottage | polished (INTERIORS r1; checked, unchanged) | entered / left | - |
| Driftwood Isle (+ PC / store / elder's house) | polished (POLISH r1, r2: relief + shaped shore + foam, coast kit, deck, +11 props; r3: ROAD's sea surface all round the island, the pier on piles, lighter palm shade; r4: the sea to the horizon - no pale rim / hard edge; the "wrong warp" = a whiteout to the disc restart after losing to the island sailor) | r2: 3 doors in / out (FIXTURE start by each door), folk talked to | the island's back cliffs are original `coast_cliff` models; the quay plate south of the deck is flat |
| Saltwind Cove (+ rest house / store / fisher) | polished (POLISH r1, r2: relief + shore, coast kit for 4, deck, +8 props; r3: ROAD's sea surface, the pier on piles, lighter palm shade; r4: the sea to the horizon) | r2: 3 doors in / out, boy talked to | the store / fisher's house keep the port kit (by choice); SALTWIND -> road exit not walked (ROAD's) |
| Canal Terrace (+ house / goods) | polished (POLISH r1, r2: raised terrace, stepped curbs; r3: the canal channel + two bridges) | r2: 2 doors in / out, keeper talked to, out to Phenac (M1_out) | no actual canal water channel (two round basins) |
| Scrap Market (+ junk dealer / tinker) | polished (POLISH r1, r2: loading terrace, rutted ground) | r2: 2 doors in / out, stall keeper talked to, out to Pyrite (M2_out) | the tinker's house interior is sparse in its middle |
| Wash-Bend Oasis | polished (POLISH r1, r2: dunes, shelving banks + foam, camp plaza) | r2: keeper talked to, the way out WALKED to R2 (`plus:road_r2`) | - |
| Oasis spring (underwater) | polished (POLISH r1) | frames only (FIXTURE warp) | - |
| Gull Rock Cave | polished (POLISH r1, r2: uneven floor, sand banks; r3: wreck, washed-in props, light, mist, rim / apron; r4: the tide pools as sunk water in the cave's light, banks sloping down to them) | r2: its way out WALKED to the sea route (`plus:sea_s1`; FIXTURE: wild encounters skipped - the first try met a wild GOLBAT) | still reads sparse at the wide camera |
| Quarry Trail / Quarry Drift / Fog Flats (`hm_lab` / `hm_cave` / `hm_fog`) | polished (POLISH r1; r2: the trail's relief) | r2: drift -> trail, fog flats -> trail, trail -> Pyrite (M2_out) all walked | the trail's thin inner walls stay 70 u slabs (now rock-skinned) |
| Gym halls 1-8 | polished (POLISH r3, 17.19: architecture, backdrops, rim / apron, animated light, gym 7 snow, signs, puzzle models; r4, 17.20: floor inlays / grates / medallions / nosings / contact shade per theme, frost / sand / puddle / ash patches, stronger light in gyms 1 / 4 / 8; gym 5 joined) | r3: GWALK in / out; r4: every gym REPLAYED end to end (round 14's parts, gym 5 round 12's PLAY2; SPEED 8): every puzzle solved, badges 1-7 won (gym 6 / 7 leaders with LEADERFIX), gym 8's SAYRE beat the fixture team as in round 14 | gym 3 / 8 judged with a FIXTURE lifting the dark / fog; gym 7's drifts read bulky from the high camera; no real sunken pits (visual only: a hall's floor is one slab - pits would need collision changes and re-tests) |
| Cinderstep, Ember Cave, gym 5 | (COLOSSEUM+ r13) + POLISH r4 (17.20: soft ground cover kept to its tiers, sanctuary pines, cave / inner volcano rock skins, rim, long apron, lake crags, wider lavafall arcs) | r4: LOOK frames; gym 5 replayed (PLAY2) | the inner volcano's lakes are still rectangles under the crags |
| Road caves, outposts | (ROAD) | - | can take `ground.polish` with no code |
| Sunken Shrine (`desert_ruin`) | polished (POLISH r5 carved temple, r8 camera cut; r10: framed from pitch 0.85 - the 0.62 camera sat inside the 90 u shoulders (8 HIGH -> 0), carved panels / sconces kept; tablet 0.55; dark-earth blots gone; fallen drums, tufts, torch-light pools, sand wear, motes) | r10: audit reach + shots (kit `polish10`) | shelves at 18 u still fill half the portrait frame right behind Wes (MED) |
| Roska's Dugout (`desert_dugout`) | polished (r10: dark-earth blots gone; her low table on a rug, stores / scrap at the dug walls, lamp-light pools, wear, motes) | r10: shots | - |
| Rail Depot (`lq03_depot`, LEGENDS room) | r10 look patch in `polish/PolishPatch` (the room file is regenerated by LEGENDS l11gen): loco 0.5, train 0.7, tower 0.62, rake 0.85, water tower to the NE corner, the yard's spares in the strips north of them (5 MED props hiding Wes -> 0 MED of those) | r10: audit + shots | the laid-up train still hides a short strip (see the audit table) |
| Rimeglass Cavern / Deep Rime (`ice_cave1/2`) | polished (r5; r10: crystals / snow rocks at the walls, frozen gear, cold light pools, snow motes; the ice puzzles untouched) | r10: shots | - |
| Rimehold rest / supply / lodge | polished (r10: furnished along the walls, warm light pools) | r10: shots | - |
| Glass Annex dock / slides / lab | polished (r5-r6; r10: service clutter at the walls, cool light pools, scuffs, birds over the dock) | r10: shots | already the fullest of the round |

POLISH round 4 (17.20): kit `polish4`; LOOK frames of every area at SPEED 1 (`before4_*` / `after4_*`, sheets `out/sheets/pairs4_*`); the gym replays and the Driftwood / Saltwind street walk as listed in 17.20 (Played); Driftwood's "wrong warp" was a whiteout (17.20).

POLISH round 3 (17.19): walks in kit `polish3` at SPEED 6 (frames SPEED 1): GWALK - all seven halls in and out; WALK -
the Day-Care (2 doors, Orwin, out to Agate), the Canal Terrace (both doors over the new bridges, the keeper, out to Phenac),
Saltwind (3 doors, the boy), Driftwood (3 doors with the r2 FIXTURE start by each door - without it the long walk from the
store to the elder's door ended in `S1_shop_1F`: left for its owner), the sea cave out to the sea route (FIXTURE: wild
encounters skipped). The harbours (Driftwood / Saltwind rows above) now draw ROAD's sea surface and piers on piles.

POLISH round 2 (17.18): walk = PART WALK in kit `polish2` (SPEED 6, FIXTURE warp to entry 1 + a FIXTURE start by each door; STORY r56's CONTINUE question answered YES by the driver). Frame times (PART PERF, SPEED 1, 240 frames at each area's default camera): HIGH / JIT on 16.6-16.7 ms average in all 8 areas (60 fps vsync, p95 <= 17.6 ms); LOW / JIT off 33.3 ms (LOW's 30 fps cap held everywhere, p95 <= 34.3 ms); room entry with JIT off: ground build 89-431 ms (Saltwind 4900 tris the most).

### 19.7 LEGENDS round 2 (2026-12-16): CONTINUE in + rooms, the cold look, LQ02 built (not yet played), type puzzles wired

Kit `scratch_claude/colosseum/legends2` (cache 71 from `shared_cache71`, no import, no IMPORT_LOCK taken).

* **BUG FIXED - CONTINUE in a + room** (`plus/PlusContinue.lua`, new, shared + core; "-- legends r2" lines: 2 in
  `PlusField.update`, 1 in `PlusSave.open`). Cause: the port's continue record (`field/Field22`, `colosseum_field22.lua`)
  keeps the room's ARCHIVE - a + room's base disc room (`M1_houseA_1F`, `S1_out`, ...) - and PlusField's restore read
  `plus_state.room`, written on another beat (at rest) than the disc save; a save in a + room beside a stale + state
  (round 1: after a whiteout) opened the Phenac mayor's house. Fix: (1) in a + run the + room's NAME and entry go INTO
  the port's continue record itself (`Field22.writeFile` wrapped while `PlusSave.activeDir()` maps a slot: the same text
  plus `plus = { room, entry }` - one write, read back only by us; vanilla runs write Field22's own text), so the disc
  save and its + room can never disagree; (2) a twin `cont` in the + state for records without it (an outermost
  `shop.save` wrapper takes the room name AT the save); (3) rules for old / odd saves: twin == record -> the + room; the
  record in the twin's base room but elsewhere (the base room's spawn autosave while CONTINUE opened it) -> the twin; a
  newer disc-room save -> vanilla; nothing recorded in the first 4 s after a restore; old saves "stale" (the + state's
  room) / "legacy" (the + state's + room); a + room that no longer exists -> the port's restart place; a saved spot with
  no floor -> the room's entry. Road rooms: only the room (RoadPatch restores the bike spot). No per-area code.
* **The COLD LOOK** (`plus/legends/LegendLook.lua`, new; "-- legends r2" lines in `hm/HmGround`: build / release / update /
  draw3d / drawScreen / dressParts): a room's `look = { ice, frost, drifts, icicles, crystals, chains, glows, rocks, roof,
  snow, rain, storm, mist, sparkle, grade, cam, hideIce }`. ICE = rounded, ragged sheets with a soft alpha rim and an
  ice shader (milky / clear depth from noise, hair-thin cell fractures, skate scratches, view-angle fresnel, the key
  light's highlight) replacing round 1's stepped terrain patch + flat box; FROST = soft feathered decals (no cell steps);
  ROCKS = irregular lumps in the room's own disc rock sheet BY REFERENCE, built into the dressed mesh (lit by the room's
  light set), snow caps; ROOF = a jagged overhang along the north / west / east walls (the cave's ceiling read, the camera
  side open); icicles, crystal clusters, chains, glows, falling snow / rain streaks, lightning (screen flash + mast
  crackle), low mist, glints, a cold grade + vignette, a framing camera eased in by zone. Pure helpers tested.
* **LQ01 look** (rooms `lq01_trail`, `lq01_ice1..3`, `lq01_chamber`, overlay `D2_out_lq01`): terrain patches removed;
  PolishTerrain rock faces with peaks on every wall (the trail's cliffs 20 u peaks); the ice caverns' stoppers wrapped in
  snow-capped rocks, formations in the corners, icicles under the ice wall and the roof edge, crystals, mist, glints, cold
  grade; the trail: falling snow, drifts against the cliffs, snow-capped Mt. Battle shrubs, path edging stones, the frozen
  spring as a glossy sheet; signs = the disc's signpost; the trailhead's primitive posts -> two Mt. Battle magma spires;
  the cold-plant: generators x3, duct, two steel pylons, ARTICUNO on two chains + a ground tether, a pulsing frost aura,
  snow falling round the bird, frost vented over the deck, a framing camera (dist 165, pitch 0.6) once past the porch.
* **LQ02 "The Storm Mast" built in data** (`rooms/lq02_mesa.lua` rewritten, `quests/lq02.lua`, `trainers/lq02.lua`,
  `text/en/lq02.lua`, new `overlays/D1_out_lq02.lua`): the JUNCTIONS are a POWER-ROUTING puzzle on GymMech14's documented
  beam / mirror / receiver kinds - per tier the live feed arcs out of its junction box, RELAY DEFLECTORS (A: quarter turn)
  route it into the tier's EARTH SINK (latches `lq02.j1..3`); tiers in order (T2's feed needs j1 + the box GROUNDED, T3's
  needs j2); every tier starts wrong (2 / 3 / 3 turns; solved on GymMech14's own tracer in the test). LIESEL's double with
  RAIN from turn 1, ZAPDOS shown caged on chains at the mast, the storm look (rain, lightning at the mast top, dark grade),
  snag / snag-then-loss rematch (`liesel2`) / 3.7 re-snag (a UNIT ENGINEER, Shadow ZAPDOS Lv 51, after Wes left and came
  back), MARTA's reward (MAGNET). Way in: ROAD r5's R3 door `to_lq02_mesa` (380, 11440) -> mesa entry 1; `mesa_out` -> R3
  entry 5 (a TEMP door on D1_out was used earlier this round and removed when ROAD's link landed). LQ03's `depot_out`
  -> R4 entry 10 (ROAD's R4 door `to_lq03_depot` at 420, 1900). ROAD's doors are always-open invisible circles: a visible
  trail marker / chapter gate on the road side is still to add (LEGENDS r3; overlays target disc rooms only).
* **TYPE PUZZLES wired** (COLOSSEUM+ r14's kit, 16.19.1): LQ01 FIRE `ice_wall` on the second pipe's valve (`seal2`; the pipe
  waits for it), LQ01 ICE `ice_walk` over the spring's run-off (optional find, `lend = false`); LQ02 GROUND `generator`
  (need GROUND) earths the T2 junction box (its feed comes alive), LQ02 ELECTRIC `generator` powers the T2 -> T3 lift
  (`power` cond; the ramp always works). The kit's ORRE RANGERS lend a POKeMON of the type when the party has none.
  LQ03 WATER (kiln car doors) left for round 3 (LQ03 not reached).
* **Played / proven** (real app, kit `legends2`, SPEED 4; frames at SPEED 1): CONTINUE - before (round-1 restore hidden):
  round 1's save opened the Phenac mayor's house (`l2_cont_before_legacy_B_continued.png`); after: the same save ->
  Outskirt Stand diner (the + state's room, "stale"); a SAVE in Frostvein Hollow -> CONTINUE in Frostvein Hollow on the
  saved spot (0, 163.2) (twice); a SAVE in Cinderstep -> CONTINUE in Cinderstep. The road-room proof (R5) did not finish:
  the warp into `plus:road_r5` stalled ~10 min with the G: drive logging hardware I/O errors; stopped. LQ02 is built in
  data and solved / scripted in `tests/colosseum_legends2_test.lua` (routing on GymMech14's tracer, quest flow, re-snag)
  but NOT played in the app this round (the d32b save is in the kit's slot 1; part PLAY2 in `app/parts_l2b.lua` is ready).
* **Left for round 3**: LQ02 play-through on the d32b save; a visible road-side marker / chapter gate at ROAD's R3 / R4
  doors; LQ03 (depot + B4 look, the kiln car, WATER type puzzle); the R5 road CONTINUE proof; the ice look judged against
  the disc caves in more rooms.

### 19.8 LEGENDS round 3 (2026-12-16): LQ02 played end to end, trail markers / chapter gates, the R5 CONTINUE proof

Kit `scratch_claude/colosseum/legends3` on D: (the G: drive failed; the RELOCATED path map applied to the kit), cache 71
from `shared_cache71`, no import, no IMPORT_LOCK. All runs SPEED 4 (road, walks, battles), judged frames SPEED 1.

* **LQ02 PLAYED END TO END** on the real STORY save `d32b_s02` (the Under after flags 1086 + 1101, party Lv 15-46).
  FIXTURES (logged): circuit badges 1-3 (no save has three at the 1101 point), ULTRA BALLS (10, later 20 / 30: the save
  carries none), one heal before a LIESEL attempt (a player would rest at R3's Train Wreck camp). AID: one warp from the
  Under to Pyrite (the walk out of the Under is the disc's own). The way: Pyrite -> DRIVE -> R3 from the Pyrite end -> the
  WATCHTOWER MESA TRAIL turn-off -> the trail mouth (the R3 door) -> the mesa -> MARTA (quest active) -> T1 deflectors x2
  (sink 1 latched) -> T2: the GROUND type puzzle (the RANGERS' loan: no GROUND type in the party) earths the box ->
  deflectors x3 (sink 2) -> the ELECTRIC type puzzle powers the lift -> lift to T3 -> deflectors x3 (sink 3, "the mast goes
  dark") -> LIESEL's double with RAIN from turn 1 (her line + the rain) -> four whiteouts across the attempts (balls at
  ZAPDOS at 5-30 % HP missed; one attempt knocked it out) -> **ZAPDOS SNAGGED** (Shadow id 1039, heart 8000), the battle
  then lost -> back from the Outskirt Stand diner by the road -> LIESEL's **REMATCH** without ZAPDOS (`liesel2`) won ->
  MARTA: MAGNET, the Relic Stone hint -> quest DONE -> the POKeMON menu -> ZAPDOS -> SUMMARY: the disc's HEART GAUGE page
  (7400 / 8000, "The door to its heart is starting to open."). CONTINUE in the mesa landed on the saved spot three times
  (T2, T3, the foot). Found and fixed on the way: the T2 -> T3 LIFT stopped 3 u short of T3 (Wes could not step off;
  flush now + a test); LIESEL's other POKeMON 41-42 -> 38-39 (the real party lost three times at the old levels).
  Not played: the 3.7 engineer re-snag after a knock-out (scripted + tested in r2).
* **TRAIL MARKERS / CHAPTER GATES** (`plus/legends/LegendRoad.lua`, new; "-- legends r3" lines: 1 in `PlusContent.load`
  beside TownLink's, 1 in `hm/HmObstacles` makeActor - a gate may wear a disc piece). A quest's `roadMark` record
  (`quests/lq02.lua`, `lq03.lua`) dresses ROAD's invisible door without editing the road's file: the door works only while
  the quest's gate holds (1101 + 3 badges); disc pieces by reference on the land (R3: the desert rock ARCH over the trail,
  rock ledges / hoodoos / clusters, barrel lanterns; R4: outskirt fence runs + corners, street lamps, Pyrite crates, green
  drums, rock ledges); a `gate` obstacle wearing the disc's outskirt FENCE WITH DOOR across the mouth (drops away once open);
  a trigger in front: shut -> an original line + why ("Not yet: ... three circuit badges - Wes has 0.") / open -> nothing;
  the stop renamed (WATCHTOWER MESA TRAIL, IRONHOLLOW DEPOT SPUR). Seen in the app: R3 closed (no-badge save) and open
  (the play), R4 closed. Note to ROAD: `scratch_claude/colosseum/NOTE_legends3_to_road.txt`.
* **R5 road CONTINUE** (round 2's goal 0): a SAVE on R5 (FIXTURE warp onto R5) -> CONTINUE -> R5 "start saved spot", on
  the bike, ~36 u from where the save was taken (ROAD's RoadPatch spot record: the bike's spot; PlusContinue loaded the
  room only, as designed).
* **LOOK** (`legends/LegendLook`: decals, drifts, rocks, ice sheets and mist follow terrain relief now). Mesa: T0 dunes /
  hollows (PolishRelief; the door, MARTA, the sign, the ramp feet on flat pads), the disc's desert rock (ledges, clusters,
  boulders, a hoodoo, a mushroom rock, stones) on the tier faces and the foot. Frostline Trail: relief + Mt. Battle's
  magma rocks were tried and REVERTED (the relief broke the frost path's edges into jagged steps; the D2_magma_1 rocks are
  lava-lit, wrong on a frost trail); it keeps round 2's look.
* Tests: `tests/colosseum_legends3_test.lua` (LegendRoad on invented content; the repo's R3 / R4 marks: door gated,
  gate across the mouth, trigger, catalog pieces; the closed lines on a fake API; the mesa lift flush with T3). Full
  colosseum suite 155 / 155.
* **Left**: LQ03 (depot + B4 to disc quality, the kiln car, WATER type puzzle, KILNER's battle with sun, snag) - not
  started this round; the Frostline Trail's floor (the dress tiles show seams; the ICE walkway is the type-puzzle kit's
  slab) and its rocks; the mesa's routing pieces are still GymMech14 primitives (deflector boards, sink cones, lift box);
  a road-side trail floor up to the R3 arch; ZAPDOS's model on the summary page was not drawn (the page itself is the
  disc's).

### 19.9 LEGENDS round 4 (2026-12-16): LQ03 MOLTRES played end to end, the r3 look fixes, the summary-picture bug

Kit `scratch_claude/colosseum/legends4` on D: (RELOCATED path map applied), cache 71 from `shared_cache71`, no import, no
IMPORT_LOCK. Travel / walks / battles at SPEED 4, judged frames at SPEED 1.

* **LQ03 "The Kiln Car" built** (`quests/lq03.lua`, `trainers/lq03.lua`, `text/en/lq03.lua`, `rooms/lq03_depot.lua`,
  `rooms/lq03_b4.lua` rewritten). IRONHOLLOW RAIL DEPOT AT NIGHT: a rail yard sunk in Pyrite's red rock (PolishTerrain
  faces), three roads + the kiln spur - the Under subway's own SLEEPERS cut by reference (new catalog theme
  `assets/catalog/legends.lua`: `track_ties`, `subway_train`, `subway_car`, `boxcar_a/b`; one "-- legends r4" line in
  `assets/Catalog.lua`) under LegendLook's new steel RAILS; the Stand's container cars and old locomotive, the Under's
  blue subway train laid up, the switch tower (girder tower + lamp platform), crates / drums / oil stains, street lamps
  as point lights and glows, a blue night grade. OLD HENNICK at the gate; the tower's SNAGEM SMUGGLER (Shadow ABSOL Lv 42)
  holds the SERVICE STAIR down to B4. THE UNDER B4: a dark service tunnel (FLASH; two red emergency lamps glow on their
  own) round a block of rock, the laid-up train on its road, ducts / pipes / crates, the step "the kiln yard's rails tick
  overhead". THE KILN YARD (behind a slatted fence on a curb: seen, never walked into from the yard): the KILN CAR - one of
  the Under's subway cars, sealed - with heat glowing through its doors, embers and smoke from the roof (LegendLook
  `embers`, rising coloured mist), the WATER TYPE PUZZLE on its doors (`fire_wall`, need WATER, no loan) and the second
  way, the WATER TOWER's VALVE (a lever wearing a disc pipe post; `legendDouse` in LegendField solves the puzzle as a
  POKeMON would, steam rises); MOLTRES in the open doorway (LegendField). KILNER: the double with SUNNY DAY from the
  start (LegendPhase), support 38-39 (as HALVARD / LIESEL after their plays); `kilner2` = the rematch without MOLTRES after
  a snag-then-loss; 3.7: a knock-out -> leave the depot -> come back -> a SNAGEM STOKER holds MOLTRES Lv 53 once (knocked
  out again: it bursts out through the roof, `gone`, the quest still closes). HENNICK: CHARCOAL (+ the Relic Stone hint).
* **PLAYED on the real 1101 save** (`out/slot_l3_lq02_done` = STORY r32 d32b_s02 after LQ02). FIXTURES / AIDS (logged): one
  warp mesa -> Pyrite (as r3), heals before the depot stages (the save came off LIESEL's rematch fainted; a whiteout's own
  heal was lost to the harness frame cap once), HM03 FLASH owned (the badges are r3's fixture) and taught to ESPEON through
  the bag, ULTRA BALLS. The way: Pyrite -> DRIVE -> R4 -> the IRONHOLLOW DEPOT SPUR (gate open) -> the depot -> HENNICK
  (quest active) -> the fence ("one freight car glows dull red") -> the smuggler's sight battle -> the stair -> B4: FLASH
  ("Light floods every corner") -> the kiln yard -> the doors' WATER puzzle (no WATER type in the party) -> the VALVE
  (doused, steam) -> the doors open (MOLTRES) -> KILNER (SUN fired at the start): run 1 WHITEOUT (two balls missed at
  37 / 28 HP), run 2 WON with MOLTRES knocked out -> 3.7: out to R4 and back in (`revisit`) -> B4 -> the STOKER: three
  balls, **MOLTRES SNAGGED** (Shadow sh17; the party was full: it went to the PC) -> back through B4 -> HENNICK: CHARCOAL,
  quest DONE. The `gone` branch was also played once (the stoker's MOLTRES knocked out again -> resnag_done + gone).
  Not played: the snag inside KILNER's own battle and `kilner2` (tests only).
* **LOOK FIXES (coordinator's r3 review)**: trail-mouth SIGNS - ROAD's own sign obstacles (`r3_sign`, `r4_sign_ironhollow`)
  wear the library `original3.village_sign` (LegendRoad `roadMark.signs`); the GATE - the r3 fence-with-door piece is cut
  at the Stand's open-door angle (that was the tilt): the gate is now a run of the same `outskirt.fence_run_b` as its
  neighbours, seated in one straight low fence line, stood on the land and lit by the road clock (LegendField.roadPieces:
  the road height once, RoadDecor's light set); R3's trail floor - the disc's flat desert rocks / stones from the road
  edge through the arch (the road's ground itself is ROAD's: note `NOTE_legends4_to_road.txt`); the MESA's routing pieces
  wear disc pieces (`legendSkins`: deflectors = the Cipher garage's fan frame turned by its state, earth sinks = steel pipe
  posts with a glow once earthed, the lift = Pyrite's holed floor plate); FROSTLINE TRAIL - the ICE walkway is a glossy
  LegendLook ice sheet once frozen (`when`) over the hidden kit slab (`legendHide`); the turf seams under rime decals
  (a PolishTerrain snow trail in Mt. Battle's dust was tried and read as dirt - not kept; the seams are softened, still
  visible on close views).
* **USER BUG - "Zapdos doesn't have a 3D model in its summary"**: not a + id / species / pkx problem (S.view resolved
  `pkx_thunder` and drew it); FieldSummary17 frames the picture on the cache's BIND-POSE box, and ZAPDOS's battle model
  is posed a whole box above it (bind y -10..14, posed 17..42): the camera looked at empty space, only a claw tip showed.
  Fix: `plus/legends/LegendSummary.lua` skins the model's own CPU buffers with the picture clip's palette and re-frames on
  the posed box when it sits > 0.6 of the bind size away (or is > 1.8 x larger); one "-- legends r4" line in
  `field/FieldSummary17.view`. Measured in the app: ZAPDOS re-framed; ARTICUNO, MOLTRES, HOUNDOUR, RAIKOU, ENTEI, SUICUNE,
  UMBREON, ESPEON, MAKUHITA, MEGANIUM, PLUSLE keep the game's framing (posed == bind). Shots: Shadow ZAPDOS before /
  after, ZAPDOS shown purified (look fixture), ARTICUNO. **Note to FRONT r12**: the line sits in your summary code - it is
  a no-op for every model whose posed box agrees with its bind box.
* Tests: `tests/colosseum_legends4_test.lua` (210 checks: the rail pieces, rails geometry, signs / gates, the depot / B4 data
  and walkability on their collision + prop boxes, trainers, every quest branch on a fake API, the look fixes, the
  summary re-frame rule); legends3's gate check follows the new piece. Full colosseum suite 160 / 162 - the two failures
  (road1 "Tobin River ... bridge and ford", road6 "ground scan ... worst gap 1.93 u") are in ROAD's files being edited
  during this round, not in LEGENDS' data.
* **Left**: the snag inside KILNER's battle not played; the Frostline turf seams only softened; ROAD's ground at the R3
  mouth; the I7 chapter's own scenes (the subway ride / freight line) beyond the quest.

### 19.10 ROAD round 7 (2026-12-16/17): waterfalls, streams, a lake, the road sky, cave mouths, angles

| Item | Status |
|---|---|
| Waterfalls (11: R1 x2, R4 x2, R5 x4, R6 x2, R2 trickle) | built, played on foot at SPEED 1 (`rd7_a_*`); seen from the bike only briefly |
| Streams with bridges / footbridges, sink ponds | built; road bridges ridden, footbridges walked (R1, R5, R6) |
| Stillwater Lake + 2 islands (R4) | built, surf circles tested; island not surfed to in play |
| Road sky (clock + weather) | built, four phases + storm shot |
| Cave mouths / cave exit lanterns | built, walked into 7 / 8 |
| Outpost buildings at angles | built (7 outposts) |
| Desert crust cracks | patchy now |
| R8 draws, cave floors, tree shots | not done |

### 19.11 LEGENDS round 5 (2026-12-17): the legendary areas LOCKED behind KEYS from new main quests

User (2026-12-17): *"The LEGENDARY AREAS should be LOCKED behind KEYS received via NEW MAIN QUESTS."* Kit
`scratch_claude/colosseum/legends5` on D: (RELOCATED path map applied), cache 71 (legends4's appdata), no import, no
IMPORT_LOCK. Travel / battles at SPEED 4, judged frames at SPEED 1. The rule and the pattern for all 18 quests: section 8
"Keys".

* **The pattern** (`plus/legends/LegendKeys.lua`, new): a legendary quest's `legendKey = { item, row, quest, keep, locks }`;
  rows 0x7E30 + LQ number (PlusItems' + rows, KEY ITEMS pocket); HAVE (key flag or a keep flag) ANDed into the locks and
  the road mark's `open`; migration once per save (key flag + key quest done); `roadAdds` joins a key quest's people /
  puzzles / triggers / `legendSkins` to ROAD's room at load. No new hook line: LegendRoad.apply runs the key pass first
  ("-- legends r5" line), LegendField.tick installs the rows and migrates ("-- legends r5" line). LegendField also got
  `roadBlocks` (a shut road gate with `block` HOLDS Wes / the bike on the road side - played in r3/r4 Wes could walk
  through the shut R3 / R4 gate; only the door's condition kept him out), `legendSkins.unsolved` and `hideSolved`.
* **LQ01 - WEATHER PASS / "A Pass in the Ice"** (`quests/lq01k.lua`, `text/en/lq01k.lua`, `trainers/lq01k.lua`,
  `overlays/D2_out_lq01k.lua`; LQ01's overlay gets the WEATHER UNIT's chain gate (the disc fence run between the two
  spires) + the closed-line trigger; TOBIN mentions the chain). PLAYED on STORY d29j_s02 (Mt. Battle plaza after DAKIM;
  FIXTURES as r1: badges 1+2, HM02, ULTRA BALLS; the plaza entered again so the badge fixture builds the obstacles): the
  chain line ("A RANGER stands guard beside it."), Wes stopped at x -73 (gate -80, door -86) -> RANGER CALLA -> the
  COURIER's sight battle (won) -> the cold case: no FIRE type, the loan GROWLITHE melts it -> CALLA: "WES received the
  WEATHER PASS!" -> KEY ITEMS pocket shows it -> journal DONE -> the chain gate drops -> the trailhead door -> FROSTLINE
  TRAIL (LQ01 goes on as before).
* **LQ02 - MAST KEY / "The Lineworkers' Key"** (`quests/lq02k.lua` + text + trainers; R3 via roadAdds). PLAYED on STORY
  d32b_s02 (1101; FIXTURES as r3: badges 1-3, ULTRA BALLS, heal; AID warp to Pyrite): DRIVE R3 -> the trail mouth: the
  fence line ("...A young lineworker by the fence is glaring at it."), Wes HELD at road x 362 (fence 368) -> LINEWORKER TEO
  -> the relay box (the disc's Cipher-lab generator unit; PLUSLE powers it) -> the SIGNAL RUNNER's sight battle (won) ->
  TEO: the MAST KEY -> KEY ITEMS + journal -> the gate opens -> the door -> the mesa.
* **LQ03 - YARD KEY / "The Yard Key"** (`quests/lq03k.lua` + text + trainers; R4 via roadAdds). PLAYED on the LQ02-done
  save (`slot_l3_lq02_done`): on load it was MIGRATED (MAST KEY in KEY ITEMS, lq02k DONE - the migration proof) -> AID warp
  to Pyrite -> DRIVE R4 -> the spur: the line, Wes held at road x 388 (fence 404) -> SWITCHWOMAN DORRIT -> the Snagem crate
  on the key box (the disc's weathered crate until smashed; MAKUHITA smashes it) -> the SNAGEM LOOKOUT (won) -> DORRIT: the
  YARD KEY -> the gate opens -> the door -> IRONHOLLOW DEPOT.
* Tests: `tests/colosseum_legends5_test.lua` (136 checks: the pattern on invented content, the repo's three keys / quests /
  locks / migration / rows / lines / scripts on a fake API, the road block, the skins / hideSolved); `colosseum_legends3_test`
  updated for the key in the R3 / R4 gates. Full colosseum suite: 168 / 168 after.
* Other rounds already use the pattern (`ice_key` row 0x7E3B = LQ11's slot, `dh1` 0x7E60) - keep rows 0x7E31-0x7E42 for
  LQ01-LQ18.
* **Left**: the TypePuzzle kit's own `ice_wall` / `heavy_crate` block models are still the kit's primitives before they are
  solved (the crate wears a disc piece; the ice block does not); the legendary quests' journal entries do not list "get the
  key" as a step of their own (the key quest is its own MAIN entry); LQ04-LQ18 keys are designed with their quests.

### 19.12 LIGHTS round 1 (2026-12-17): night lights (details in 20)

| Item | Status |
|---|---|
| Night places found: road segments + outposts + deep desert (real clock), outdoor + areas (`canyon`, same clock), caves (lamps always on); gym halls / disc rooms untouched (no clock) | done (20.1) |
| Per-piece light table (kind, colour, radius from bounds, socket), auto-tagging, data overrides (catalog `light`, LightPieces, LightRooms) | built, 37 refs + rules (20.2-20.3) |
| Kit building windows glow (lit panes + 45 % hashed), disc-building `windows` format | built; no disc building marked (none placed) |
| Point lights nearest-first per preset, glow / pools / halos, flicker, light on people and pieces | built, played at 17 places at 23:30 / 19:00 / 12:30 (SPEED 1) |
| Night look: road props / kit buildings lit by the clock at night, people dimmed | built |
| Performance (MEDIUM / LOW + JIT off) | +0.3-1.3 ms draw at a busy outpost / Cinderstep (20.6) |
| SeaSurface released-object crash (Saltwind Cove) | reported to ROAD / POLISH (20.7), not fixed |

---

### 19.13 DISC HUNT round 1 (2026-12-17): the disc's uncovered assets, its animated sets, THE GLASS ANNEX (details in 17.21)

| Item | Status |
|---|---|
| Survey of every room archive vs the catalog (static mesh, prop sets with clips, big-set moving parts) | done: gap list 17.21.1 (scratch kit dischunt1: survey_rooms.txt, set sheets) |
| `plus/dischunt/DiscSets` - disc animated sets by reference (loop / still / near / ride) | built + played (UFO, tube-lift capsule, shutters, pistons, glass doors, terminals) |
| Catalog theme `realgam2` (10 cuts: tubes, hub, plaza, fountain, urn, post, pedestal, capsule, pillar, lab pod) | built |
| THE GLASS ANNEX (section 9 #36): ANNEX LANDING, SLIDER HALL, ANNEX LAB + TALLO's freight dock in the Under | built + played end to end and back on the real 1101 save |
| Side quest "The Annex Line" (dh1; I6b proposed), ANNEX DISK key item (+ row 0x7E60, LegendKeys' pattern), ELECTRIC type puzzle, 5 trainers | built + played |
| Next | the 27-route Realgam capsule ride, the long subway lift, more of the gap list (17.21.5 "Left for later") |

COLOSSEUM+ r15 (16.20): + battle presentation **built** (played) - every + battle (wild of every kind, trainers,
leaders, bosses) has its song, the field -> battle transition, the end's fade to black / back and the field song back;
the wild intro frames the wild POKeMON first.

COLOSSEUM+ r16 (16.21): FISHING **built** (played) - the rods fish at every water (the canal fixed), Wes's fishing pose
with an original rod / line / bobber, the game's mark on a bite, the hook window (key / pad / touch), the Northreach ice hole.

## 20. Night lights (LIGHTS round 1, 2026-12-17)

User request (2026-12-17): at NIGHT, windows, lamp posts, lanterns and the other things that would give light should
GIVE LIGHT, by their size. Code: `src/colosseum/plus/lights/*` (LIGHTS owns it). Tests: `tests/colosseum_lights1_test.lua`.

### 20.1 Where the port has night

| Place | Clock | Night lights |
|---|---|---|
| Open road R1-R9, their outposts, the roadside stops, the DEEP DESERT zones (road/RoadPatch) | the real clock (OR7); `colosseum_plus/dev/clock.txt` "HH:MM" with the editor on | full: lamps / lanterns / fires / neon / screens / vehicles / kit windows, ground pools, light on people and pieces, the night look (20.5) |
| Outdoor + areas = hm/HmGround kind `canyon`: Cinderstep, Driftwood Town, Saltwind Cove, Pyrite market, Phenac canal, Wash-Bend Oasis, the Agate Day-Care yard, the LQ trail / mesa / depot | the same clock (RoadPatch.clockMinutes) | full (the LQ03 depot keeps its own fixed `ground.light`: its 23:30 and 12:30 look the same) |
| Caves (HmGround `cave`: road caves, Ember caves, LQ ice / B4, the desert dugout / ruin) | none (a fixed dark set) | their lamps / lanterns / lava are lit all day at `NightLights.CAVE_K` = 0.85 |
| Gym halls / + interiors (`hall`) | none | untouched |
| The disc's own rooms (towns, interiors, Colosseums) - vanilla and + | none: the port has no clock there | untouched (the disc's lights) |

How much night (`NightLights.nightOf(minute)`, on RoadPatch's phases): 1 until 05:00, off by 06:40, 0 all day, on from
17:10, full at 19:10. Lamps fade in / out through dusk and dawn (no pop).

### 20.2 What gives light: the per-piece table (the catalog's light records)

`lights/LightTable.lua` (kinds, rules, sizes), `lights/LightPieces.lua` (the table), first hit wins:

1. a catalog row's own `light = { ... }` (any author may add one to a row in `assets/catalog/*.lua` - data, no code;
   `light = { none = true }` switches a piece off);
2. `LightPieces.lua`: 37 refs today - every lamp / lantern / sign / screen / vehicle placed in a + room, disc pieces BY
   REFERENCE (`lights.street_lamp`, `signage.neon_station`, `cipher_lab.cipher_truck`, ...) and the originals
   (`original.campfire`, `original2.lamp_post`, `original3.lantern_post` / `harbour_lamp` / `lava_vent`, ...);
   `false` = never a light;
3. AUTO-TAGGING of unknown pieces by whole words of the ref / title / tags: lava|magma -> lava; campfire, brazier,
   torch, furnace, kiln, fire -> fire; neon, tube_light, light_bar, lit_panel -> neon; lantern -> lantern; lamp,
   sconce, light -> lamp; screen, terminal, monitor, tv -> screen; truck, locomotive, bus -> vehicle
   (`NOT` list: flight, highlight, lightning ...);
4. BUILDING-KIT shells: their window panes (BuildKit's `lit` panes always, plus a fixed hash of the plain `window` panes,
   `HOME_SHARE` = 45 %: "somebody is home", the same panes every night) - read from the kit's own vertex buffers when
   the model is built (one `-- lights1` line in `BuildKit.fieldModel`).

Record fields: `kind`, `at = { u, v, w }` (socket as fractions of the piece's bounds, model space), `sockets` (several),
`col`, `r`, `i`, `panel = { face, u0, u1, v0, v1 } | false` (a glowing face - neon / screens default to the front +z
face), `fwd = { x, z }` (a headlight's beam), `windows = { { face, u0, u1, v0, v1, lit? } }` (window rectangles on a
DISC building's bounds - they glow and light like a kit building's; format ready, no disc building marked yet: none
is placed in a + room today).

Kinds (colour / strength / reach per size / halo / pool / flicker):

| Kind | Colour | Reach (x the bounds' diagonal) | Flicker |
|---|---|---|---|
| lamp | warm 1.00 / 0.80 / 0.52 | 1.9 (55-150 u) | none |
| lantern | warm orange 1.00 / 0.63 / 0.30 | 3.0 (38-110 u) | 0.10 |
| fire | 1.00 / 0.50 / 0.17 | 3.6 (45-170 u) | 0.28 |
| lava | 1.00 / 0.36 / 0.10 | 2.4 (45-160 u) | 0.12 |
| neon | cool 0.42 / 0.85 / 1.00 (or its own) | 1.6 (30-120 u) | 0.03 |
| screen | cool 0.55 / 0.86 / 1.00 | 1.4 (22-70 u) | 0.02 |
| window | warm 1.00 / 0.70 / 0.36 | per lit side: span x 1.3 + 30 (40-120 u) | none |
| vehicle | 1.00 / 0.93 / 0.76, low strength (parked lights) | 0.9 (40-110 u) | none |

SIZE: radius = clamp(diagonal x reach), strength x clamp(sqrt(diagonal / 30), 0.7, 1.35), halo from the head's width,
pool = radius x the kind's pool share - a 74 u street lamp throws a ~70 u pool, a barrel lantern a ~35 u one.

### 20.3 Per-room overrides

`lights/LightRooms.lua`, keyed by the + room's name: `off = { [piece ref or prop id] = true }`,
`add = { { x, y, z, kind, r?, col?, i?, gy? } }` (a light no piece carries). Empty this round.

### 20.4 The frame (runtime wrappers, one install line)

`PlusBoot` calls `NightLights.install` (one `-- lights1` line). Every wrapper first checks that a + room of this session
is the one drawn at night - vanilla and daytime frames pass straight through.

* `Gfx.bind` (a field frame starts): the night factor; the room's emitters (cached per room, re-made every 2 s or when
  the actor counts change; an unmoved actor keeps its world lights); NEAREST-FIRST selection around the camera target
  within the preset's reach; the strongest at the focus become POINT LIGHTS.
* `GfxLights.locals`: those point lights join the room record's (the per-pixel room-light path, GX attenuation ~0.1 at
  the radius) - surfaces drawn without a light set of their own (the game's door models).
* `FieldActor.draw`: a person / piece / building within a point light's reach gets its share - a warm part on the
  ambient and the rest on the light of its set facing the lamp (never taking a slot: the disc's character sets use all
  three, the key often the third - taking it turned Rui black in the first try).
* `RoadMerge.draw` ("props"): the night set for the road's baked + props / kit buildings (20.5).
* `Gfx.finish` (before the post chain): the GLOW, two draw calls, additive and depth-tested: ground POOLS draped on the
  floor (4 x 4, the heights read the first time a pool is drawn, 6 a frame; a small clip-space depth bias), window panes
  + their spill, neon / screen faces, headlight beams, and per light a core + halo (+ a soft outer glow for lights up on
  posts) - each sprite pulled toward the camera by its own size so it never cuts into the floor (a campfire's halo did).
  Flames flicker (two-tone noise per light).

BUDGET per preset (`NightLights.BUDGET`; phones take LOW's):

| Preset | Point lights | Sprites | Pools | Reach |
|---|---|---|---|---|
| LOW | 2 | 48 | 12 | 1,100 u |
| MEDIUM / CUSTOM | 4 | 110 | 28 | 1,600 u |
| HIGH | 6 | 200 | 48 | 2,200 u |

### 20.5 The night LOOK fixes (what read as day at midnight)

* The road's + PROPS and kit BUILDINGS (f.npcs, mostly baked by road/RoadMerge) drew UNLIT - their daylight vertex
  colours at midnight (the Tower Road Stop's white houses at 23:30). Tonight only, they take the clock's light set
  lifted x1.55 (originals x1.94), blended from "unlit" at k = 0 to the clock's at k = 1 (no pop at dusk), for that draw
  only (the source parts' `diffuseLit` and the group's `rec.lights` are put back after).
* PEOPLE keep the disc's character light sets (daylight): at night they are dimmed and cooled (`CHAR_DIM` 0.70 / 0.74 /
  0.86 at k = 1), and warmed again near a lamp / fire.
* Day frames: unchanged (k = 0 returns before any of this).

### 20.6 Played (real app, SPEED 1, the default arrival camera, dev clock)

Kit `scratch_claude/colosseum/lights1` (app driver + `app/parts_lights1.lua`, PART letters B / W / P / D / X; slot 3
restored after every run). Night / day pairs `shots/li1_<tag>_<place>_<HHMM>.png`; before = the same code with
`NightLights.OFF` (or the run before the code existed); sheets `shots/sheet_after_*.png` (before 23:30 | after 23:30 |
after 12:30). Emitters found at 23:30: Riverbend 32, Sable Ranch 25, Wash Depot 20, Rustgate 24, Research Outpost 27,
Tower Road Stop 26, Scrapyard 23, Cinderstep 41, Driftwood 18, Saltwind Cove 22, Pyrite market 15, Phenac canal 19,
Oasis 1, Day-Care yard 11, LQ03 depot 9, R1 hollow 5, desert dugout 2.

Frame times at night, SPEED 1, 240 frames standing + 240 walking each, lights OFF -> ON (`NightLights.OFF`), mean DRAW
ms (frames are capped: MEDIUM vsync 60 = 16.7 ms, LOW 30 fps = 33.3 ms; no frame over 33 ms on MEDIUM, no new spikes on
LOW):

| Place | MEDIUM, JIT on (standing / walking) | LOW + JIT off (standing / walking) |
|---|---|---|
| Tower Road Stop (R8, busy outpost, 26 lights) | 4.5 -> 5.3 / 4.6 -> 5.2 | 5.0 -> 5.5 / 5.2 -> 5.5 |
| Cinderstep (town, 41 lights) | 6.8 -> 8.1 / 7.2 -> 7.9 | 8.0 -> 8.4 / 8.1 -> 9.0 |

The lights' own cost per frame: prepare 0.04-0.15 ms, glow 0.13-0.9 ms; a room's first build 3-9 ms (the pools' ground
heights are read lazily, 6 a frame - the first version read them all on arrival: 39 ms).

Shots (all `scratch_claude/colosseum/lights1/shots/`): road outposts `sheet_final_roads1.png` (Riverbend campfire,
Sable Ranch, Cipher Wash Depot's truck lights, Tower Road Stop) and `sheet_final_roads2.png` (Research Outpost,
Scrapyard, Rustgate); areas `sheet_finalv_areas1.png` (Cinderstep, Driftwood, Saltwind Cove) and
`sheet_finalv_areas2.png` (Pyrite market, Phenac canal, Day-Care yard); caves `sheet_after_caves.png`; Wes beside a
street lamp at the Tower Road Stop `li1_w_final2_busstop_1.png` (the pool, the bench and Wes warm on the lamp's side);
dusk 19:00 `li1_final_<place>_1900.png`.

### 20.7 Notes for other agents

* **ROAD / POLISH**: `plus/water/SeaSurface.lua:315` "Cannot use object after it has been released" in Saltwind Cove
  (PolishSea's harbour sea; also on the first visit after Driftwood) - the error is inside `SeaSurface.draw`'s
  `love.graphics.push("all")`, so the push is never popped and `HmGround.draw3d`'s final `g.draw(self.canvas)` hits
  "Cannot render a Canvas to itself" -> the app stops at present. Seen with and without the night lights (my harness
  balances the stack to keep running; not fixed here).
* **Catalog owners**: add `light = { kind = ..., at = ... }` to a row for any new lamp / sign / fire; mark disc
  buildings' windows with `light = { windows = { ... } }` if they are ever placed in a + room.
* **RoadMerge**: the night set is applied around your `M.draw(..., "props")`; if the props get a light set of their own
  one day, the wrapper steps aside (it only touches groups whose `rec.lights` is nil).

### 20.8 Files, hooks, tests

* New (LIGHTS): `src/colosseum/plus/lights/NightLights.lua` (clock factor, emitters, selection, budgets, wrappers, glow),
  `LightTable.lua` (kinds, auto-tags, sizes, kit panes, disc-building windows, flicker), `LightPieces.lua` (the table),
  `LightRooms.lua` (per-room overrides, empty).
* Hook lines (2): `plus/PlusBoot.lua` `NightLights.install(self)` `-- lights1`; `plus/assets/BuildKit.lua` (after
  `field.models[key] = m` in `fieldModel`) `m.lightPanes = LightTable.panesOf(parts)` `-- lights1`.
* Runtime wrappers (installed by the PlusBoot line, all pass-through unless a + room of this session is drawn at night):
  `Gfx.bind`, `Gfx.finish`, `GfxLights.locals`, `FieldActor.draw`, `RoadMerge.draw`.
* `tests/colosseum_lights1_test.lua` (171 checks: clock, auto-tags, precedence, sizes, sockets / panels / beams, kit panes,
  disc windows, the repo table against the catalog, room night per kind, build / cache / overrides, nearest-first and the
  preset budgets, people's sets with all three slots, the night-look sets, hook lines). Full colosseum suite: 167 / 167.
* Left: disc building pieces' windows (format ready); interiors / gym halls (no clock); bloom-less presets rely on the
  sprites' soft halo; the DEEP DESERT zones have few lights of their own (none placed).

### 19.14 ICE round 1 (2026-12-17): THE NORTHREACH north of Agate (details in 15.23)

| Item | Status |
|---|---|
| R15 THE FROSTLINE ROAD (forest -> snow), frozen lakes (slide), ice cliffs, frozen falls, glaciers, blizzards (HAIL battles), aurora | **built + played** |
| RIMEHOLD outpost (rest + save, supply store, warden's lodge, 6 people) | **built + played** |
| RIMEGLASS CAVERN (slide floor, FIRE ice wall, ICE channel) + THE DEEP RIME (vault seal) | **built + played** |
| Main quest "Word from the North" (mail after the credits, HILDE, BRANN, ESKA, the straggler, the valve) | **built + played** |
| Key quest "The Rime Seal" -> RIME KEY (row 0x7E3B, LegendKeys pattern) -> the seal opens | **built + played**; LQ11's vault rooms not started |
| World map marker THE NORTHREACH (FLY / FAST TRAVEL once visited) | **built + played** (FAST TRAVEL) |
| Wild tables `ice.*` (8), 4 road trainers, 7 finds + 4 in the caverns | built; DEX to route |

### 19.15 LEGENDS round 6 (2026-12-18): chapter I2 THE OLD WATERWORKS (Phenac)

Coordinator plan (user: "story content, then polish"): the first MID-STORY CHAPTER in an existing town. Kit
`scratch_claude/colosseum/legends6` on D: (RELOCATED path map applied), cache 73 (`shared_cache73`), no import, no
IMPORT_LOCK. Travel / battles at SPEED 6, judged frames at SPEED 1. Tests: `tests/colosseum_legends6_test.lua`.

* **Gate**: Phenac's stadium won (disc flag 1015) AND the mayor's scene (2468), both read only. The chapter never touches
  the mayor's story and still runs after Realgam if it was never started (nothing in it names the tower).
* **Phenac** (`overlays/M1_out_i2.lua`): the WATERWORKS GATEHOUSE on the south plaza's east pocket - a Phenac-kit hut
  mirroring the gym-4 pump hall across the plaza, its board on the facade, locked with a line until ILKA asks; ILKA (the
  gym-4 leader's character row: the same engineer, earlier in her story) west of the walk; PIPPA and her four coins (SQ14).
* **The Waterworks, 5 rooms** (all `base = "M1_houseA_1F"`: their map markers sit on Phenac), dressed halls in Phenac's
  sandstone / glyph plaster and the Under subway's concrete by reference, the disc's water on every basin, Pyrite / Cipher
  lab / Snagem machinery pieces (no bare primitives; the dark `under.*` pieces that drew black were swapped for Pyrite's):
  1. `plus:i2_intake` WATERWORKS INTAKE - ILKA's desk, OLD MOSS (SQ12), a CIPHER PEON, the stagnant intake channel,
     PUMP ONE (ELECTRIC `generator`, the Cipher lab generator skin) -> the gallery's sluice gate lifts.
  2. `plus:i2_tunnels` WATERWORKS TUNNELS - a ring of bores round a LOW mains plinth (the camera sees over it); the
     flooded stretch with a VALVE at each end (LOW / MIDDLE / HIGH; the room keeps no level); the VALVE CLOSET (SQ12's
     three-code lock); the LOTAD in the drain (SQ16, FIGHTING `heavy_crate`); PEON SLUICE (sight battle, Shadow GRIMER).
  3. `plus:i2_cistern` THE GREAT CISTERN - the WATER-LEVEL PUZZLE: basin starts at MIDDLE; the west gantry's valve to
     HIGH floats three skids to the island; PUMP TWO (WATER `basin`, primed) lifts the island stair's grille and the north
     gate; the island valve to LOW drains the basin -> the PSYDUCK in the sump (rescued) -> the NE stair (only from the
     floor; a fence parts the gantries) -> north. A north-gantry valve for the way back (no soft-lock from any side).
  4. `plus:i2_oldpump` THE OLD PUMP ROOM - the city's first, steam pump (Pyrite's riveted tank as boiler, the Snagem
     engine block, a walking-beam frame); PUMP THREE (FIRE `brazier`, the firebox); the MAKER'S MARK (an hourglass in a
     ring of leaves - E10 / SQ59's hook) shown by ILKA; a CIPHER PEON.
  5. `plus:i2_transfer` TRANSFER ROOM - Cipher's machine bolted onto the mains (purple glow until beaten); PEON SLUICE's
     double (Shadow KOFFING sh05 + Shadow MAGNEMITE sh06 + two); he escapes down a drain hatch; ILKA shuts it down.
* **Quest** `i2` (MAIN, 8 steps, map places) -> back at the fountain: the WATER STONE. **Side**: SQ12 "Pump Codes" (three
  brass plates -> the closet -> the PUMP KEY, key item row 0x7E61 by LegendKeys' key-item pattern, + PP UP), SQ14
  "Fountain Coins" (four coins -> LUCKY EGG), SQ16 "Pipe Dreams" (the LOTAD). SQ13 (a trade: no in-field trades yet) and
  SQ15 (the stadium side wing) wait. ILKA as a TAG PARTNER is not built (PlusBattle has no partner side): SLUICE's double
  is Wes alone.
* **System**: a + gift with six in the party now goes to the PC as a snag does (`PlusField.givePokemon`, one
  "-- legends r6" line: box19 -> field/Pc33; it used to be refused).
* **Played** on the real save at the chapter's point (out/slot_pyrite_pre1033: STORY Pyrite before 1033, flags 1015 +
  2468, party ESPEON / UMBREON / MAKUHITA / BAYLEEF Lv 27-30). FIXTURES (logged): one heal before the machine room (a
  player walks up to Phenac's POKeMON CENTER); nothing else. Pyrite -> FAST TRAVEL to Phenac -> the gatehouse LOCKED
  (the line, Wes held at the door) -> ILKA -> journal ACTIVE -> into the intake -> the peon -> PUMP ONE (no ELECTRIC
  type: the loan PIKACHU) -> plate 1 -> the gallery -> the tunnels: the LOTAD freed (MAKUHITA smashed the crate) ->
  valve LOW -> SLUICE (won) -> plate 2 -> the cistern: plate 3, HIGH, across the skids, PUMP TWO primed (loan PSYDUCK),
  LOW, down the island stair, the PSYDUCK rescued -> NE stair -> the old pump room: ILKA's maker's mark, the peon, PUMP
  THREE (loan GROWLITHE) -> the transfer room: SLUICE's double WON, his escape -> the whole way back up (north valve LOW,
  the tunnels' east valve LOW, the closet code, the intake) -> Phenac.
  ILKA: the WATER STONE, the maker's-mark line, journal DONE; MOSS: the PUMP KEY in KEY ITEMS (+ PP UP); PIPPA's four
  coins: the LUCKY EGG. End state: i2 / sq12 / sq14 / sq16 all DONE. Shots `legends6/shots/l6_*`, end save
  `legends6/out/slot_l6_i2_all_done`.
* **Fixed during the play**: the gatehouse's board-on-posts sign stood in front of its door (now on the facade); ILKA under
  the east palm was hidden by its fronds and boxed Wes in (moved west of the walk); three coin spots sat in the ring
  channel / on the gym-4 door's path; SLUICE stood out of talk reach behind the machine (moved to the dais front); the
  cistern had no valve on the north gantry (the way back would have soft-locked: the basin resets to MIDDLE on entry);
  LOTAD / PSYDUCK shown too large (legendShow h 11 / 12 -> 5 / 8). Trigger `w` / `d` are HALF extents (PlusField).
* **Not done / left**: the Shadow GRIMER / KOFFING / MAGNEMITE were knocked out, not snagged, in this play (the harness's
  plain battle driver; the + snag path itself is LQ01-LQ03's, unchanged) - the 3.7 re-issue for these + Shadows is not
  built; SQ13 / SQ15; ILKA's tag double; the dry-fountain look in Phenac (the disc's water stays; the lines say "running
  low"); DEX's `dex_plan` row for the Waterworks still says "planned" (DEX's file). **I3 RUSTGATE MINE's opening was not
  started this round.**

### 19.16 POLISH round 5 (2026-12-18): the Northreach, the Annex, the Shrine, the depot, the towns' gates (details in 17.22)

| Area | Status |
|---|---|
| The Northreach ground | SNOW detail map (no more desert crust) |
| Rimehold | north building kit, steep roofs, snow caps / icicles / banks / drifts, timber interiors; doors played |
| Rimeglass cavern 1 / 2 | apron + rim (no black void); otherwise as ICE r1 built it |
| Glass Annex landing | mesa pad (parapet, cliff, canyon floor), paving, walk, piers, machinery, lights; played |
| Slider hall / Annex lab | PolishHall architecture + light; played (puzzles unchanged) |
| Sunken Shrine | glyph walls, block columns, torchlight, sand, stair down from the dunes' level; played |
| Roska's dugout | unchanged (looked at only) |
| LQ03 depot / B4 | baked-black Under pieces replaced, stain blots removed; played |
| Phenac / Pyrite / Agate + gates | gatehouses instead of lone arch doors (Phenac, Agate played; Pyrite not walkable in the test save) |

### 19.17 LEGENDS round 7 (2026-12-18): chapter I3 RUSTGATE (the Rustgate Mine off Pyrite) and the 3.7 re-issue rule

User (2026-12-18): "Start the next chapter" -> I3. Kit `scratch_claude/colosseum/legends7` on D: (RELOCATED path map), cache
73, then 74 (`shared_cache74`, copied in when STORY r62 published it; runs during its import pinned the kit's cacheVersion
to 73 with the driver's CACHEPIN, scratch only). No import, no IMPORT_LOCK. Travel / battles at SPEED 6, judged frames
(the ride, the shots) at SPEED 1. Tests: `tests/colosseum_legends7_test.lua` (213 checks).

* **Gate**: Pyrite's Colosseum won (disc flag 1033, read only). Before Mt. Battle (1071) by design; like I2 it stays open
  afterwards if never started.
* **Pyrite** (`overlays/M2_out_i3.lua`): THE RUSTGATE MINE HEAD cut into the south canyon's west wall - the first thing in
  view as Wes walks in from the world map: a LAMP HOUSE of the Pyrite building kit (its door the town's own panel) with
  the Under's GIRDER TOWER as the headframe over it and a wagon wheel as its sheave, a riveted floor plate, the tipple's
  crates and barrels, a lantern post and a sign. Barred with a line until WHIT asks. WHIT (DUKING's runner, `thief_m`
  row), MARA QUILL (gym 1's MARA row), ASSAYER DELL. (First placement at the canyon mouth crowded the fortune teller's
  house; the second stood behind a disc collider line - moved twice by the look / play runs.)
* **The mine, 5 rooms built of 7** (all `base = "M2_houseA_1F"`: the markers sit on Pyrite):
  1. `plus:i3_adit` RUSTGATE ADIT - the lamp room (miners' FIRST-AID box, GRAVEL's SNAGEM LOOKOUT), the timbered drift,
     a seam (SQ19), the CAVE-IN (TYPE PUZZLE ROCK `rubble`, loan GEODUDE) -> the shaft.
  2. `plus:i3_haulage` HAULAGE SHAFT - the TOP STATION on a 64 u rock shelf (CIPHER PEON, the POINTS lever set for the
     SIDING, the torn first SPAN: TYPE PUZZLE STEEL `metal_plate`, loan MAGNEMITE) and THE MINE-CART RIDE: an ore cart
     on the DOWN LINE (GymMech14 rider, ~620 u / ~10 s down the west face and across the shaft floor on trestles) with a
     RIDE CAMERA (`plus/legends/LegendRide`); the UP LINE's cart always waits at the bottom (a room keeps no cart
     positions - the way back, no soft-lock); BOTTOM STATION: a SNAGEM HAND, a first-aid box, MARA's LAMP (SQ23), a seam.
  3. `plus:i3_gallery` No. 3 ORE GALLERY - the TAILINGS slide (TYPE PUZZLE GROUND `sand_mound`, loan SANDSHREW), a
     ROTTEN FLOOR of 8 x 5 collapsing slabs (GymMech14 `crumble`, one whole column), the toppled ORE CRATES (TYPE PUZZLE
     FIGHTING `heavy_crate`), a CIPHER DIGGER, a seam (SQ19).
  4. `plus:i3_cells` HOLDING CELLS - pens of the Pyrite kit's fence panels, the CIPHER COURIER (the 3.7 re-issue holder),
     DEPUTY RHEA locked in a cell (SQ20), the crew's med crate, GRAVEL (Shadow NUMEL sh07 + Shadow BALTOY sh08) before the
     barred gate; his keys open the gate, RHEA's door and the pens (a stray NUMEL stays with Wes).
  5. `plus:i3_lab` DEEP LAB - the Cipher lab's panels cut into Pyrite rock, the disc's terminals (DiscSets), a BORING
     MACHINE in the north face, BRASK (a double, GRAVEL's Shadow ONIX sh09 first) who escapes up the cage lift; his desk's
     LEDGER (SQ21).
  Not built: the mine's flooded sump and old shaft bottom (rooms 6-7), E7's four Deep Lab rooms.
* **Quest** `i3` (MAIN, 9 steps, map places on Pyrite) -> WHIT: a HARD STONE. **Side**: SQ19 "Ore Samples" (three seams
  -> MOON STONE + THUNDERSTONE), SQ20 "Missing Officer" (DEPUTY RHEA -> FULL RESTORE + `sq20.favour`), SQ21 "Duking's
  Ledger" (BRASK's ledger -> WHIT -> the RE-SNAG MAP, key item row 0x7E62 by LegendKeys' pattern, its line = the 3.7 rule),
  SQ23 "Quill's Lamp" (MARA's lamp -> her GEODUDE). SQ17 (a trade), SQ18 (the cart time trial), SQ22 (the alley rumble)
  wait. Shadows follow the DEX roster (sh07-sh09 "Gravel, Snagem mine boss"), not 3.4's older Trapinch / Skarmory list
  (Trapinch moved to I1); BRASK is the escaping cell boss, GRAVEL the Snagem foreman working the mine for Cipher.
* **System: the 3.7 RE-ISSUE** (`PlusShadow` + three "-- legends r7" lines in `PlusBattle`): a WON trainer battle marks
  each of its + Shadows that was not snagged `shadow.ko_<id>`; a + trainer row with `reissue = { slots, chapter, levels }`
  fields up to `slots` owed Shadows - knocked out, never snagged, not yet re-issued, from a chapter BEFORE `chapter`, no
  legendaries - `levels` (5) above the roster level in front of its own team; a won battle spends it (`reissued_`, and a
  second knock-out `gone_` for E2); a lost / fled one spends nothing. **System: the RIDE CAMERA** (`LegendRide`, a rider's
  `cam`). **First-aid boxes** (`i3.first_aid`: p.heal on a YES) at three points of the mine (a long dungeon with no PC).
* **Played** on the real save at the chapter's point: STORY r25 `d25l_s121` (Pyrite after the Colosseum: 1033 set, 1071
  not; party ESPEON 32 / UMBREON 35 / MAKUHITA 30 / BAYLEEF 30 / PLUSLE 13, no POKe BALLS). **No fixtures** in the play.
  Pyrite -> the lamp house BARRED (line, Wes held) -> WHIT -> journal ACTIVE -> MARA, DELL -> adit (the lookout, first
  aid, the cave-in by the loan GEODUDE) -> shaft (the peon; the cart REFUSED with the points wrong; the points; the span
  by the loan MAGNEMITE) -> THE RIDE DOWN (shots `l7_c07_ride_*`) -> bottom station (first aid, the hand, sample 2) ->
  gallery (tailings by the loan SANDSHREW, the rotten floor crossed: 5 cracks / 5 breaks / 0 falls, the crates by
  MAKUHITA, the digger, sample 3) -> cells (first aid, the courier, GRAVEL won, RHEA freed, the pens: NUMEL joined) ->
  lab (BRASK won with two POKeMON standing, his escape, the ledger) -> the whole way back (first aid, the gallery floor
  southward, MARA's lamp, THE RIDE UP on the up line) -> Pyrite: WHIT took the ledger (RE-SNAG MAP in KEY ITEMS) and gave
  the HARD STONE (journal DONE); MARA's GEODUDE went to the PC (six along); DELL's stones after the adit's seam (moved out
  of the rock after the first play). End state: i3 / sq19 / sq20 / sq21 / sq23 all DONE; the three Shadows were knocked
  out (no balls) -> `shadow.ko_sh07..09` set for a later holder. Snapshots `legends7/out/slot_l7_*`, end save
  `slot_l7_all_done`; shots `legends7/shots/l7_*`.
* **Re-issue live** (separate run from `slot_l7_cells`, FIXTURE logged: `shadow.ko_sh04` = I2's Shadow GRIMER knocked
  out): the courier fielded Shadow GRIMER Lv 34 (29 + 5) with its aura in front of his GOLBAT (shot `r9_up to the courier
  stop_battle.png`); the unhealed party lost, so nothing was spent (`reissued_sh04` false), as the rule says.
* **Fixed during the play**: the mine head moved twice (see above); the up cart stood behind a crate stack and a rock lump
  (no way to reach it - moved); the adit's seam stood inside the rock mass; three first-aid boxes added after a whiteout
  at the bottom station (the hand's Lv 30-31 team on a party worn by two fights; his levels 29 / 30 now).
* **Not done / left**: rooms 6-7 and E7's Deep Lab; SQ17 / SQ18 / SQ22; the cart time trial (SQ18) would sit on the ride;
  BRASK's lift is a sign + props, not a riding set; the gallery's tailings wear the kit's own mound model; a player with
  POKe BALLS would snag GRAVEL's / BRASK's Shadows (the harness has none - the 3.7 knock-out path was the one played).


### 19.18 POLISH round 6 (2026-12-18): walkways unblocked, the Annex line on the Under's own UFO saucer, the canal's palms
User bugs of 2026-12-18, each checked with a top-down reach plan of the room (polish6 kit PART TOPMAP: floor + reach from the
spawn with and without the + colliders) and walked in the real app (PART WALK6 / DHUFO, SPEED 6; shots at SPEED 1).
- **Agate's Day-Care gatehouse** (overlays/M3_out_dex2.lua): round 5's spot (48, 94) stood in the lane from the bridge to the
  POKeMON CENTER and cut the PC terrace and the cave's ravine off (1048 reach cells). Now on the lower lawn's north edge
  (-66, 40, 52), back to the bank, door to the camera; the meadow's exit `at` follows. Walked: entrance -> gatehouse -> meadow
  -> back -> PC door -> west house -> entrance -> cave mouth. Phenac's canal gatehouse and Pyrite's market gatehouse re-checked:
  nothing cut off (0 / 1 cells).
- **The Under's gym 3** (overlays/M4_out_assets2.lua): out of the plaza's middle (its sign stood on the walk from the south
  opening to the stair) into the dead-end niche east of the stair's wall (22, 0, -106); the standing gym sign is gone (it could
  only stand in front of the doorway there), lamp / arrow on the facade; gym3_hall's exit `at` = (22, -78).
- **THE A-DISK and the Under's saucer** (plus/dischunt/DiskUfo.lua, DiscSets `row` / `own` / `idleLoop` / ride sounds,
  quests/dh1.lua, overlays/M4_out_dischunt1.lua, rooms/annex_dock.lua): the freight platform (a second M4_out set 8) is gone.
  The ANNEX DISK row 0x7E60 is now the A-DISK (same owner flag dh1.key = every older save has it; dh1.adisk marks it once, a
  mid-flight dh1.ufo is cleared). Used from the bag at the disc's own DISK READER (press-A plane 0, the alcove console) it goes
  in (g5 cleared, + var dh1.disk = 1); walking onto the saucer's centre station (the disc's plane 11) asks, and the Under's OWN
  saucer (character row 16, joint 1 = native 70's rider joint) lifts on its hover clip with effect 0x49d and flies out; at the
  ANNEX LANDING a copy of the same saucer lands on the pad; the way back lands the Under's saucer at its centre station.
  A story disk at the reader takes the A-DISK out and the disc's own ride runs unchanged (played: F-DISK -> plane 12, g6 = 1).
  The ride only starts while g6 = 0 (the saucer at home; + var dh1.home). TALLO moved beside the reader.
- **THE NORTHREACH** entry 4 (out of the Rimeglass Cavern) at road x -500: the arrival camera (95 u behind) sat inside the
  glacier's face (a black screen).
- **LQ01's trailhead** (overlays/D2_out_polish6.lua, new; LEGENDS' file untouched, note NOTE_polish6_to_legends.txt): a rock
  arch over the door on the two spires, a second lantern.
- **The TEST annex door** in Phenac (overlays/M1_out.lua): developer installs only - PlusCond `{ dev = true }` (PlusMode's
  editor mark), validated by PlusContent.
- **The Canal Terrace's palms** (rooms/phenac_canal.lua, dress/towns_detail.lua): its six open round planters were empty sand
  pots and its two palm planters stood behind the tower and the villa; they carry phenac.palm_planter now (as Phenac's own
  plaza) and the two hidden ones moved out front. The palm cuts themselves were fine (Driftwood, Saltwind, the oasis and
  Phenac's gatehouses checked).
- Found, not changed: in Phenac the planners find no path from the plaza to the strip in front of GYM 4's door (it opens into
  the south-west nook between the ring walls); NPCs of other rounds stand on that strip, so a stair the planners do not take may
  connect it - worth a hand walk.
Tests: tests/colosseum_polish6_test.lua; polish5 / plus9 / dischunt1 tests updated for the moved pieces.

### 19.19 UMBRAL round 1 (2026-12-18): chapter E17 THE UMBRAL WORKS - design + floor B1 built and played (details in 21)

Kit `scratch_claude/colosseum/umbral1` (D: path map), cache 74 (shared_cache74), no import, no IMPORT_LOCK. Travel /
battles at SPEED 6, every judged frame at SPEED 1. Tests: `tests/colosseum_umbral1_test.lua` (217 checks, 0 failures);
the whole colosseum suite (194 files) passes after the round's changes.
* **Played** on the real post-credits save (legends1 `slot_after_g6`: 1144 set, gyms 1-6). FIXTURES, all logged:
  `e2.done` (E2 not built), `light.unlocked`, the party rebuilt at Lv 72 (same species), 10 ULTRA BALLS, the travel AID warp
  to D1_out, the LIGHT tiers (UMBREON RADIANT, ESPEON + METAGROSS LIGHT) set only AFTER the "not enough light" proof, one
  heal after the purge collar's refusal (the RADIANT had fainted to DREY - the refusal itself is the rule working).
  Mesa -> the pump house door LOCKED (line, Wes held) -> TAMSIN without Light: the gate line, nothing opens -> with the
  tiers: the ask, journal ACTIVE -> the lift -> INTAKE: IVO (Shadow SNEASEL **snagged**), the kit, PETRA (two of six Lv 72
  members fainted), the kit again -> P1 THE SEAL burned in a gold ring (`u1_b05_seal_change_*`) -> TANK FARM: the board, the
  WEST VALVE wrong (TRENCH 1 floods), back, PUMP VALVE east (TRENCH 2), EAST VALVE open -> SETTLING (all trenches drain, the
  settling tank turns gold, the gate sinks) -> ORSK -> PUMP HALL: DREY, the darkness bank's line, P3 refused with no
  RADIANT standing, then the PURGE (the tank turns gold, the bank clears; `u1_d05b_purge_change_*`) -> the VENT line (a
  puff: 101 HP lost in all) -> HARROW's double won (Shadow STANTLER / SKARMORY knocked out: `shadow.ko_sh52/53` for 3.7)
  -> THE TAKEOVER (`u1_d12` -> `u1_d13_console_change_*` -> `u1_d15`: violet to gold, pods empty) -> EEVEE joined ->
  TAMSIN on B1 (2 FULL RESTOREs) -> the B2 stair's line -> journal. Extra run `U1SHOTS`: DREY's battle frame by frame
  (Shadow GRANBULL's aura, the snag: **snagged**), a vent hit.
* Not played: WENNA (her sight lane was not crossed by the harness path), the IRIDESCENT bonus (designed only).
* Open: B2 / B3 (21.9); the trainers' battle floor is the mesa's outdoor stage (`D1_out_bf`) - a lab-interior floor would
  fit better if the disc has one; the lab floor reads bright lavender under the violet lights (grade + vignette added).

<!-- umbral1 -->

### 19.19b UMBRAL round 2 (2026-12-18): E17 floor B2 built and played; B1's new look (details in 21)

Kit `scratch_claude/colosseum/umbral2` (D: path map), cache 74 (shared_cache74), no import, no IMPORT_LOCK. Travel /
battles at SPEED 6, every judged frame at SPEED 1. Tests: `tests/colosseum_umbral2_test.lua` (360 checks, 0 failures);
`colosseum_umbral1_test` updated for B2's extra rows / steps (299 checks, 0 failures).
* **B1 critique fixed** (shots `u2_look_e17_*` against round 1's `u1_look_e17_*`, same cameras): the steel shade (near-black
  floor and walls, people keep their light), lower ambient, violet floor pools, hazard stripes, red status lamps, a light
  grade; tanks with plinths / rivets / domed caps / valves / gauges / meniscus / bubbles, tube clamps and junction boxes;
  the shipment / settling / dose / burst tanks moved to the north and west walls (south-open); the takeover = light shafts +
  bloom + the captives reacting before the pods open (`u2_tk1_*`, a look fixture of the B1 takeover).
* **Played** on round 1's real save (`out/slot_u1_b1_done`). FIXTURES (logged): the party member order swapped for the fog
  shots (an AID, the party menu's swap), a heal before OSSIAN after the first try WHITED OUT (standing in for the walk back
  to B1's kit), 10 ULTRA BALLS, `shadow.ko_sh04` (the re-issue proof), the lead IRIDESCENT for the vault (set back after).
  Pump hall -> the tank farm: **WENNA** (round 1 never crossed her lane; her sight now reaches the middle) beaten ->
  B1's intake kit (real rest: the save ended B1 battered) -> the stair (TAMSIN's code) -> TUBE WARD: MERRIT, the chart, the
  LAMP (UMBREON's light) -> the beam into the BYPASS (the east pods' surge) -> M1 turned (the beam lost) -> the RESET LEVER
  -> M1 + M2 = WEST cut, M4 = MIDDLE, M5 = EAST -> the gate -> GALLERIES: the fog by lead (RADIANT 70 / LIGHT 40 / none
  14), KESTE, a dead end folded Wes back to the mouth, BRAM, dark pools (5 touches) -> CONTROL ROOM: the cot refused
  (guarded) -> OSSIAN (fielded the owed GRIMER sh04 at 34: re-issue spent, `shadow.gone_sh04`; Shadow **MEDICHAM snagged**)
  -> the cot (rest) -> LISETTE's double, six Shadows (**SEVIPER and CRAWDAUNT snagged**, four knocked out -> `shadow.ko_*`
  for 3.7) -> the UMBRAL LENS (KEY ITEMS) -> THE B2 TAKEOVER (the desk, METAGROSS's light: UMBREON had fainted) -> TAMSIN
  (TM22) -> the B3 stair's line -> journal -> back: the galleries' fog drained, the RADIANT refusal and the IRIDESCENT
  opening of the ASSAY VAULT (SACRED ASH), the ward in gold with empty pods. Snapshots `out/slot_u2_*`.
* **Found + fixed in play**: a dead end's same-room `p.warp` left the script runner waiting forever (Wes frozen) - the
  reset now moves Wes in place (`p.umbralPlace`); the ward lamp kept firing the bypass after the job was done (it dims once
  EAST is cut); the gallery channel walls lowered to 14 u (a low camera hid Wes behind them); LISETTE no longer shares
  TAMSIN's character.
* Not played: snagging every Shadow (most were knocked out by the Lv 72-74 party before a throw).
* **POLISH r8 audit** (re-run with polish8's `parts_p8.lua` PART AUDIT in the umbral2 kit, `out/audit8_u2*.tsv`): the HIGH in
  `e17_intake` (wall #4, the staff nook's 40 u partition, hid Wes) -> a 12 u partition; the crates' narrow lane moved; the
  new control room's three HIGH (alcove partition, B3 stairwell casing, desk plinth) fixed the same way (low rail, the
  casing in the north-east corner, the plinth to the north wall). No HIGH left in the six E17 rooms; the red light bars'
  "flat piece floats" MEDs are wall-mounted lamps (left).

### 19.19c UMBRAL round 3 (2026-12-18): E17 floor B3 + THE END built and played; round 2's critique fixed (details in 21)

Kit `scratch_claude/colosseum/umbral3` (D: path map), cache 74 (shared_cache74), no import, no IMPORT_LOCK. Travel /
battles at SPEED 6, every judged frame at SPEED 1. Tests: `tests/colosseum_umbral3_test.lua` (368 checks, 0 failures);
`colosseum_umbral1_test` (B3's levels reach 70) and `_umbral2_test` (19 steps, the vault's new prize) updated; the full
colosseum suite (206 files) green but for LIGHT r3's in-progress `colosseum_light3_test` (its Root Gallery pools' rims -
LIGHT r3 is writing that room now; nothing of E17's).
* **Critique of round 2, fixed first** (shots `u3_a0*` against round 2's `u2_c01b_fog_radiant_mid.png`, same cameras):
  (a) the fog's PALE BEIGE HALO - the shader mixed the lead's rim colour into a band at the circle's edge (and the band
  kept a floor of alpha): now a wide eased falloff from clear through deep violet to near-black, the tier only tints the
  violet faintly; (b) LISETTE: the disc's tailored-suit woman (character 75, by reference) with her materials recoloured
  to plum (`umbralTint` -> `UmbralLook.tintActor`: the shared model's diffuse is multiplied while she draws and put back
  after) + her own battle model (`pkx_caster_a_a1`); candidates shot side by side first (`u3_b0_*`), her close shots
  `u3_b2_lisette_*`; (c) polish8's audit re-run on all EIGHT E17 rooms (`out/audit8_u3.tsv`): **0 HIGH**; MED = the
  wall-mounted red light bars (as before) and the pump hall's 12 u lane by `pump_w_m` (round 1's B1, left); LOW lanes.
* **Played** on round 2's real save (`out/slot_u2_b2_done`, the control room after B2). FIXTURES (logged): 10 ULTRA BALLS;
  after THANE's first win -> loss (a WHITEOUT in his second phase sent Wes to the Outskirt Stand) a travel AID warp back to
  the chamber (stands in for FAST TRAVEL + the walk down three taken-over floors, nothing left on the way); the travel
  AID warp to Agate for SQ63; `light.unlocked` for SQ63's Glow (this save never played I4; round 1's fixture was not in
  the save - without it the stone's line is the "none glows" one, LIGHT's rule).
  SQ61 page 1 (staff lockers) -> the cot (the save ended B2 battered) -> the B3 SEAL (the lens read it, UMBREON's glow
  burned it; `u3_c0*`) -> CORE: VALE + CORVIN (Shadow HOUNDOOM knocked out in the kept run; snagged in a discarded one),
  page 2, the vents (2 puffs), the crown with the shutters down (refused + Rui), both shutter wheels, the crown with
  UMBREON / ESPEON / METAGROSS fainted -> refused ("I count 0 RADIANT ...") -> **the real walk back to B2's cot** -> back
  down through the vents -> THE OVERRIDE (`u2_d13b_crown_change_*`, `u3_d15`: the side tanks gold, vents stop, the blast
  door) -> CHAMBER: page 3 -> **THANE try 1**: phase 1 won (Shadow **AGGRON SNAGGED**, CACTURNE knocked out; THE VENTS
  OPENED: 4 boosts, the LIGHT line twice), phase 2 lost -> whiteout -> **try 2** (his rematch fields what is left: KINGDRA /
  CROBAT, then the reserve) won with METAGROSS last standing (SHIFTRY / AERODACTYL knocked out; 9 vent hurts) -> THE FINAL
  TAKEOVER (`u2_e08_switch_change_*`: the chamber gold) -> THANE down the chute with the ledger -> the mesa
  (`u3_e09/e10_surface*`: TAMSIN, the three owners, the lamps) -> **E17 DONE** (RARE CANDY x3, PP MAX; THANE's 15,000) ->
  SQ61 (pages burned, FULL RESTORE) -> SQ62 (a wrong pick first: SNUBBULL shook its head; then MARILL / SNUBBULL / VULPIX
  home) -> SQ63 asked -> Agate: the stone, **+700 / +800 / +800 Glow** to UMBREON / ESPEON / METAGROSS (500 x LIGHT's party
  multiplier), SQ63 DONE. Every floor in gold afterwards: `u3_look_e17_*_gold_*` (the save's own flags).
  A look-only replay of THANE (`U3THANESHOT`, not saved) for SPEED-1 frames of the phase lines (`u3_g01_*_uphase_*`,
  `u3_g02_*`) - in it the harness SNAGGED SHIFTRY.
* **Found + fixed in play**: the B3 stair's trigger re-spoke "open" every pass and stopped Wes on the way to its door
  (silent once open); a shutter wheel's spot asks on every step - the harness's approach turned it twice (a harness fix:
  walk up once); THANE's whiteout left the phase-1 flag set (cleared at every talk; the chamber's vents now key on his
  defeat); a rematch with fewer POKeMON never reached "two fainted" (the rule now counts at most all but one).
* Snapshots `out/slot_u3_*`; slot 1 restored to the round's start (`out/slot1_orig_u3`).
* **Not done / open**: THANE's BATTLE model is the generic agent `pkx_agent_m_a6` (the disc has no battle model for the
  black-suited field character 57); the empty cradle reads as an empty lit tank; E13 itself.

## 21. The Umbral Works (chapter E17; UMBRAL round 1, 2026-12-18)

User request (2026-12-18, verbatim): *"Create an enemy's dark laboratory with tanks of darkness that they're pumping into
the Pokemon in tubes that the player has to take over but it requires the use of radiant Pokemon and light Pokemon it
should have multiple rooms and puzzles and enemies that have shadow Pokemon it should be a difficult area and part of a
main quest etc"*. Kit `scratch_claude/colosseum/umbral1` (D: path map). Code `src/colosseum/plus/umbral/*`; data
`plus/data/{quests,text/en,trainers}/e17.lua`, `overlays/D1_out_e17.lua`, `rooms/e17_*.lua`, roster rows sh47-sh53.

### 21.1 Where it sits

* **Chapter E17 "The Umbral Works"**, a MAIN quest. Numbered **E17** so no existing chapter moves; in the PLAY ORDER it
  sits **after E8, before E13** (PlusShadow's chapter order puts E17 between E8 and E9, so a Shadow knocked out in the Works
  is owed to E13's / E14's holders, never to the Works itself - 3.7).
* **Faction**: the **Cipher remnant - the Collector's people** (as E4, E8, E13). Not Snagem, not Vossler's E7 deep lab
  (LQ12 stays as written; the Works make Shadows from captives, the Deep Lab seals a legendary).
* **Feeds E13**: the Works ship concentrate and finished Shadows to the Collector; DIRECTOR THANE escapes with the
  SHIPPING LEDGER (the crawler's route), and the "empty, shattered containment tank" in E13's vault is the Works' own
  prototype master tank. E13's gate ("E2-E8 major beats") gains E17 (proposed; E13 is not built).

### 21.2 The gate

* **Credits** (disc flag 1144, read only) **+ E2 done** (+ flag `e2.done`; E2 RECOVERY SQUAD is not built yet - the flag is
  the chapter's gate as data, set as a logged fixture in the round-1 play) -> TAMSIN appears.
* **Light**: **1 RADIANT and 2 more LIGHT POKeMON** (3 Light-or-better, one of them RADIANT), counted in the **party or the
  PC** (`plus/umbral/LightSeam.owned`; 7.2's tiers; the ritual rule R3 "1 Radiant or 3 Light" is the floor this sits on).
  TAMSIN says what is missing ("I count {radiant} RADIANT and {light} LIGHT") and does not open the lift until it holds;
  every Light puzzle inside needs its POKeMON **in the party and standing** (a fainted one gives no light).
* Timing: 7.3 puts the first RADIANT in the early post-game (10-15 h after the first LIGHT), so the Works land around
  E4-E8 for a dedicated player - after E2, as the gate says.

### 21.3 The Works: 8 rooms on 3 floors (+ the pump house)

| # | Room (id) | Floor | What is there | Status |
|---|---|---|---|---|
| 0 | THE WATER BOARD PUMP HOUSE (overlay on `D1_out`, the Cipher Lab's mesa, east of the gate) | surface | the remnant's disguise: an Under-kit warehouse, pipes into the sand, vent stacks, a red work light; TAMSIN; the FREIGHT LIFT | **built + played** |
| 1 | INTAKE BAY (`plus:e17_intake`) | B1 | trucks, drums, the SHIPMENT TANKS + feed header; WORKS HANDS IVO / PETRA; the staff FIRST-AID kit (the last free rest); **P1 THE UMBRAL SEAL** | **built + played** |
| 2 | TANK FARM (`plus:e17_tanks`) | B1 | the HOLDING / SETTLING tanks + 3 farm tanks, overhead lines, three SPILL TRENCHES; DISTILLERS ORSK / WENNA; **P2 THE VALVE ROUTING**; the PRESSURE GATE | **built + played** |
| 3 | PUMP HALL (`plus:e17_pumps`) | B1 | the engine bay, the BURST TANK, the DARKNESS BANK, the DOSING LINE (3 pods with captives), the VENT line (hazard); PUMP HAND DREY, **ADMIN HARROW**; **P3 THE RADIANT PURGE**, **THE B1 TAKEOVER** | **built + played** |
| 4 | TUBE WARD (`plus:e17_ward`) | B2 | two ward tanks, six pods on three dosing lines (WEST / MIDDLE / EAST walls), the WARD LAMP, five mirrors, three junction lenses + the BYPASS, the ward chart, the reset lever; DOSING TECH MERRIT; **P4 THE LIGHT JUNCTIONS** | **built (UMBRAL r2)** |
| 5 | SETTLING GALLERIES (`plus:e17_galleries`) | B2 | a 7 x 8 maze of waist-high settling channels under the concentrate FOG, dark pools, three dead-end darkness walls, THE ASSAY VAULT (IRIDESCENT, optional); DISTILLERS KESTE / BRAM; **P5 THE DARK MAZE** | **built (UMBRAL r2)** |
| 6 | CONTROL ROOM (`plus:e17_control`) | B2 | the control desk between two monitor tanks, WARDEN OSSIAN (3.7 re-issue holder) and **the one GUARDED REST POINT** (the staff cot), **ADMIN LISETTE GRAYE** (a double, six Shadows) -> the **UMBRAL LENS**, **THE B2 TAKEOVER**, the sealed B3 stair | **built (UMBRAL r2)** |
| 7 | CONTAINMENT CORE (`plus:e17_core`) | B3 | the MASTER TANK on its dais (every line of the Works starts here), two SIDE LENS tanks behind shutters (a wheel each), the PRESSURE VENTS wall to wall, three captive pods (VULPIX / MARILL / SNUBBULL), the BLAST DOOR; CORE TECHS VALE / CORVIN; **P6 THE FINAL OVERRIDE** (RADIANT + LIGHT together) | **built (UMBRAL r3)** |
| 8 | DIRECTOR'S CHAMBER (`plus:e17_chamber`) | B3 | the director's desk, two RESERVE TANKS, the EMPTY CRADLE (the prototype master tank: CONSIGNEE THE COLLECTOR), the MASTER SWITCH, the SHIPPING CHUTE, the chamber's vents; **DIRECTOR MORIKO THANE** (a double with a phase rule + a second phase); **THE FINAL TAKEOVER**; THANE escapes with the SHIPPING LEDGER | **built (UMBRAL r3)** |

Every room: a NEW layout (hm/HmGround "hall") in the Cipher lab's own panels and circuit walls (D1_labo_B1, by reference),
the disc's lab / Under machinery (Cipher truck, metal crates, steel cylinders, generator, machine with pipes, floor vents,
tube lights, red light bar) and terminals with live screens (D1_garage_1F set 3 via DiscSets); fixed north camera, the
south wall open (16.4a), doors in view, nothing blocking a path (top-down reach maps in the kit's logs).

### 21.4 Puzzles (every one: pad / keyboard / touch = walking up + YES / NO; never a soft-lock)

* **P1 THE UMBRAL SEAL** (B1, built): a film of darkness across the tank farm's doorway (`umbral.films`: a rippling
  violet membrane in a steel frame; a collider while shut). Stepping up to it: "a lens, as if it waits for a lamp"; with
  a LIGHT / RADIANT POKeMON standing in the party it asks "Let {mon} step up to the lens?" (the lead if it glows, else the
  strongest) -> YES: the film curls back from the middle and burns away in a ring of gold (shader burn front, the door's
  sound, a flare). Without one: RUI's hint ("It flinches from light"). Leaving by the lift is always open.
* **P2 THE VALVE ROUTING** (B1, built): the feed pump's concentrate runs to ONE end at a time, set by three wheels on the
  south catwalk (all before the trenches: every wheel is always reachable). Network (`quests/e17.lua` sinkOf):
  PUMP VALVE WEST -> WEST VALVE (SHUT: TRENCH 1; OPEN: the HOLDING TANK, which is full and overflows into TRENCH 3);
  PUMP VALVE EAST -> EAST VALVE (SHUT: TRENCH 2; OPEN: the CROSSOVER back to the WEST VALVE, whose OPEN side leads into
  the SETTLING TANK, whose SHUT side into TRENCH 1). Start: WEST / OPEN / SHUT = TRENCH 3 floods. Only EAST / OPEN / OPEN
  reaches the settling tank (1 of 8); every wrong setting floods a trench on the way north (wall to wall, blocked);
  turning all three in order is wrong. Hints: the chalked PIPE BOARD, each wheel's line, the overhead lines' pulses
  showing where the feed runs live, the wheel's quarter turn + white arrow. Once routed the PRESSURE GATE sinks and the
  wheels stay (no way to undo the way on). The settling tank lights gold.
* **P3 THE RADIANT PURGE** (B1, built): a burst tank has filled the pump hall's middle with a bank of darkness (wall to
  wall, blocks). Its purge collar's lens takes only a RADIANT POKeMON's light ("a LIGHT one's glow skims the tank and
  fades"): YES -> the tank turns from violet to swirling gold from the bottom up (chime, flare) and the bank thins away.
* **THE B1 TAKEOVER** (built): behind the VENT line (a continuous line of vents puffing concentrate on a staggered beat:
  each puff costs every party POKeMON 8 % of its maximum HP, never a faint, and pushes Wes back - wait for the gap or
  pay), ADMIN HARROW (a double) guards the REVERSAL CONSOLE. Its RE-TUNE socket needs a LIGHT POKeMON: YES -> the pumps
  stop, run backwards and every tube, tank and pod on B1 turns from violet to gold (the section's `takeover1`: the three
  B1 rooms all read it), the vents stop, the pods open and the captives go free (EEVEE stays with Wes).
* **P4 THE LIGHT JUNCTIONS** (B2 tube ward, **built UMBRAL r2**): three dosing lines (WEST along the west wall, MIDDLE
  along the north wall, EAST along the east wall), each cut only at its JUNCTION LENS (GymMech14 receivers latching
  `e17.juncA/B/C`). The WARD LAMP's plinth takes a LIGHT POKeMON's glow (the Light check sets `e17.lamp`, the beam's
  `power`); five MIRRORS carry the beam. A cut junction passes the light on, so the geometry itself keeps the chart's order
  WEST -> MIDDLE -> EAST: lamp north -> M1 (west) -> M2 (north) -> A -> M4 (east) -> B -> M5 (south) -> C. The start has M1
  sending the beam east -> M3 -> the BYPASS lens, which stands in front of C: light in the bypass SURGES the east line
  (its pod vents puff, `umbral.vents.on = { lens = id }`) - a hazard, never a lock; C is out of reach from the south.
  The RESET LEVER (`p.umbralMirrors`) turns every mirror home; re-entering does too; cut junctions stay cut. Three cut ->
  the WARD GATE sinks. Each cut line stops pulsing and its pods turn gold; the B2 takeover frees them.
* **P5 THE DARK MAZE** (B2 settling galleries, **built UMBRAL r2**): a 7 x 8 maze of 60 u cells (a tree of 55 passages:
  one way through) of WAIST-HIGH channel walls (18 u, so the north camera always sees Wes) under `umbral.fog`: only the
  LEAD's light opens a circle round Wes (none 14 u, LIGHT 40, RADIANT 70, IRIDESCENT 92; the rim tinted by the tier); FLASH
  does nothing (the mouth's notice and the line say so; the fog is not HmObstacles' dark room). Four DARK POOLS on the
  way (no block; 6 % HP per touch, a bright lead sees round them); three dead ends end in a darkness wall that folds Wes
  back to the mouth (`p.warp`, a re-entry reset); DISTILLER KESTE (the mouth's west branch) and BRAM (a side channel off
  the middle), sight battles. The B2 takeover drains the fog and the pools.
* **IRIDESCENT bonus (optional, built UMBRAL r2: the north-west cell of the galleries; UMBRAL r3: its case holds a LANSAT
  BERRY + a STARF BERRY - SACRED ASH is I8's, LIGHT's data names no prize)**: the user's 4th tier IRIDESCENT (tier 3, LIGHT r2) counts everywhere as
  RADIANT (every check is `tier >= 2` / `>= 1`, never `== 2`). One hidden extra only an IRIDESCENT LEAD reveals: in the
  B2 settling galleries a wall of darkness that even a RADIANT glow cannot thin parts for it and shows THE ASSAY VAULT (a
  sealed side vault: the Works' first purified sample - a rare reward, proposed a SACRED ASH-class item or an
  IRIDESCENT-only Light move tutor, LIGHT r2 to pick). Never needed to finish the lab.
* **P6 THE FINAL OVERRIDE** (B3 containment core, **built UMBRAL r3**): the B3 stair's shutter is sealed with darkness;
  the UMBRAL LENS shows its knot and a LIGHT POKeMON's glow through it burns the seal (`e17.b3`). In the core a wall-to-wall
  line of PRESSURE VENTS (8 % a puff, staggered beat) lies between the landing and the dais. The two SIDE LENSES are
  shuttered - a wheel each on the dais steps (`e17.lensW` / `lensE`, open / shut any time until the override; the core's
  board says so). With both open, the CROWN LENS asks for the ritual rule (7.6 / R3) as a lock: a RADIANT POKeMON at the
  crown AND two more LIGHT ones at the side lenses, all STANDING, together (`LightSeam.override` -> LIGHT's own
  `LightRules.ritualOk` (R3's floor, the master tank standing in as the darkened heart) and `LightRules.radiantsNeeded`
  (an ordinary seal = one RADIANT; a `sealed_radiant` one would need LIGHT's multi-RADIANT count)). Short: TAMSIN-style
  count ("I count {radiant} RADIANT and {light} LIGHT standing") + what is missing + Rui's hint; the cot on B2 is the real
  way to stand a fainted Light POKeMON back up. The override (`e17.override`): the vents stop, the side tanks and the pods
  light, the BLAST DOOR sinks. **THE FINAL TAKEOVER** (`e17.takeover3`) is thrown at the chamber's MASTER SWITCH after
  THANE (a LIGHT POKeMON's glow down the master line): every tank / tube / pod on B3 turns gold (B1 / B2 already are), the
  core's last captives go free, and the pump house on the mesa burns gold.

### 21.5 Enemies and difficulty

* Every trainer holds **+ Shadow POKeMON** (roster `area = "umbral"`, chapter E17; sh47-sh53 on B1, 8 more designed for
  B2 / B3 - 10.6) with **full teams** (3-4), **held items** and **hand-picked movesets** on the trainer POKeMON, and the
  **disc's trainer AI** by reference (`ai`: a disc trainer row whose profile switches and uses items). Levels from 10.4's
  post-game band: B1 60-65, B2 63-66, B3 66-70.
* **B3 (UMBRAL r3)**: CORE TECH VALE (Shadow DUSCLOPS 66 + STARMIE / ELECTABUZZ / LANTURN) and CORE TECH CORVIN (Shadow
  HOUNDOOM 67 + RHYDON / EXEGGUTOR / VICTREEBEL), sight 100 (both lanes of the core); **DIRECTOR MORIKO THANE**: phase 1
  a double (Shadow CACTURNE 68 + Shadow AGGRON 68 + KINGDRA / CROBAT 69) with a PHASE RULE (`plus/umbral/UmbralPhase`, the
  trainer row's `umbralPhase`: once two of his are down THE VENTS OPEN - every one of Wes's POKeMON on the field WITHOUT
  light loses 10 % max HP at the end of every turn, a LIGHT / RADIANT one's glow holds it off - and his standing POKeMON
  get +1 ATTACK / SP. ATK); then THE SECOND PHASE, a TEAM SWAP: his RESERVE out of the racks straight after (`thane2`, no
  heal, no menu between; the vents open from its first turn; Shadow SHIFTRY 69 + Shadow AERODACTYL 70 + TYRANITAR /
  GENGAR 70; at half HP AERODACTYL drinks the last of it: +1 ATTACK / SPEED). A loss in either phase starts both again.
  Rows sh66-sh71 (appended after LEGENDS r10's sh64 / sh65). LegendPhase (LEGENDS' weather rules) is untouched.
* **No heal inside after B1's intake kit** except ONE GUARDED POINT (the B2 control room's staff cot, after WARDEN OSSIAN;
  built r2). B2 (r2): DOSING TECH MERRIT (ward), DISTILLERS KESTE / BRAM (galleries), WARDEN OSSIAN (control room; a 3.7
  re-issue holder: up to two Shadows owed from chapters before E17, 5 levels up), ADMIN LISETTE GRAYE (a double: SIX
  Shadows 65-66, sh58-sh63) - roster rows sh54-sh63 (appended). Every E17 battle now stands on the Cipher Lab's own
  interior battle floor `D1_labo_B1_bf` (by reference; round 1 used the mesa's outdoor stage). B1: 3 rooms,
  6 trainers (two by sight per room), the vent line and the darkness bank between Wes and the console.
* **Darkness hazards that matter**: flooded trenches block (P2), the darkness bank blocks (P3), the vents cost HP
  (B1), dark pools cost HP (B2 maze).
* **3.7**: every + Shadow is snag-able; a knocked-out one sets `shadow.ko_<id>` and returns once with a LATER chapter's
  holder (E13 / E14); B2's control-room guard is itself a re-issue holder for earlier chapters' owed Shadows.

### 21.6 The machinery (plus/umbral/UmbralLook; original, built in code)

`umbral = { section, tanks, tubes, pods, trenches, films, clouds, vents, glows, wheels, grade }` in a + room (21.3's
rooms): glass TANKS of concentrate with a slow churn (a fluid shader: layered noise turned about the axis and drifting,
dark violet with bright veins; steel footings, bands, uprights, a brass gauge plate; a violet glow), TUBES whose pulses
run along them while they carry flow, glass PODS holding the captive POKeMON (their disc battle models by reference, the
idle clip) under the dosing drops, the trenches' POOLS, the UMBRAL FILM, the DARKNESS BANK (drifting puffs), VENT puffs,
VALVE WHEELS, a violet screen grade. A **section** flag (B1: `e17.takeover1`) turns every tank / tube / pod / glow from
violet to gold (eased over ~2 s, the disc's jingle row 0x3CA, a gold flare); a tank may light on its own (`lit`: the
purged tank, the settling tank). Conditions are PlusCond records or `{ var, eq, default }` on + vars. Hooks: two
`-- umbral1` lines in hm/HmGround (tick, draw3d) + one in its screen pass. No Blender model was needed: the tanks, tubes,
pods, film and wheels are original geometry made in code (as LegendLook's ice and GymMech14's machines), so they animate
in the shader; every other prop is a disc piece by reference.

**Round 2 (the round-1 critique):** the lab reads DARK - a STEEL SHADE (a multiply over the hall's floor, walls and inner
walls only: people, props and the machinery drawn in front keep their light), lower ambient, the tanks' violet pooled on
the floor round their plinths as the main light, HAZARD STRIPING (`stripes`), blinking RED STATUS LAMPS (`lamps`, and one on
every tube junction box), the screen grade halved so characters stay readable. TANKS have silhouettes: a stepped plinth,
riveted bands, a domed cap with a red hand-wheel VALVE and a vent stub, a GAUGE on a neck at the front, a brass plate,
bubbles rising through the churn, a wobbling MENISCUS band and a darker settled layer. TUBES carry ring CLAMPS every
~36 u and a JUNCTION BOX with a status lamp at every bend. PODS stand on plinths with rivets and two return hoses. The
SOUTH-OPEN rule: B1's shipment tanks, the settling tank, the dose tanks and the burst tank moved to the north / west walls;
every line runs along the walls. A TAKEOVER is light flooding in: LIGHT SHAFTS from the ceiling into every tank and pod,
a BLOOM over each, a soft gold wash, and the captives REACT (they rise and pulse in the gold for ~2.6 s) before the pods
open in a burst of sparks. New record keys: `fog`, `stripes`, `lamps`, `shade` (false = off), `shadeDark`, trench `block =
false` + `hurt` (pools), vent `on`, pod `lit`, tube `noBoxes`, conditions `{ not = c }` and `{ lens = id }`.

### 21.7 The Light seam (for LIGHT r2 to confirm)

`plus/umbral/LightSeam.lua` is the ONE place E17 asks about Light. Calls used (LIGHT r1's public read functions,
`plus/light/LightRules.lua`): **`LightRules.tier(member)` -> 0 / 1 LIGHT / 2 RADIANT** and **`LightRules.rec(member)`**
(read only, never with `make = true`) for the Glow value. Fallback when LightRules cannot be loaded: `member.light.tier`
/ `member.light.glow` (the saved record LightRules documents). E17's own counts: `LightSeam.party(party)` (standing
members only), `LightSeam.owned(party, pc33 boxes, box19)` (the gate), `LightSeam.gateOk`. Scripts reach them through
`p.light()`, `p.lightOwned()`, `p.lightGate()` (`plus/umbral/UmbralScript`, one `-- umbral1` line each in PlusScript /
PlusField). Round 2: tier 3 IRIDESCENT (LIGHT r2) passes through `LightRules.tier`; `LightSeam.party` counts `iridescent`
and every check stays `>=` (IRIDESCENT counts as RADIANT and LIGHT); `p.light().leadTier` (P5's fog) and `.iridescent`. Nothing in E17 writes a tier or Glow. If LIGHT r2 renames `tier` / `rec`, only LightSeam changes. **Confirmed final for LIGHT r1** (coordinator, 2026-12-18): `LightRules.tier` / `LightRules.rec` are the public read calls; Glow is gated by the + flag `light.unlocked` (I4 sets it; E17's test saves set it as a logged fixture). Later rounds: SQ63's Glow gift through `LightField.award(session, amount, who, why)`; P6's ritual lock may call `LightRules.ritualOk` (one RADIANT or three LIGHT) instead of its own count. **LIGHT r2 (2026-12-18)**: every signature above is unchanged; `LightRules.tier` can now return **3 (IRIDESCENT)**, which counts as RADIANT everywhere - read RADIANT as `tier >= 2` (LightSeam's `tier == 2` tests, if any, should become `>= 2`). **UMBRAL r3**: P6 uses
`LightSeam.override(party, seal?)` -> `LightRules.ritualOk` (R3's floor) and `LightRules.radiantsNeeded` (the seal's
RADIANT count), read only; `p.lightOverride()` / `p.lightTiers()` (UmbralScript); SQ63's Glow gift is LIGHT's own
`p.lightAward(500, "sq63", ix)` (LightField.award) per LIGHT member. No `== 2` test anywhere (the umbral3 test checks it).

### 21.8 Journal, map, rewards, side quests

* Journal: MAIN quest `e17` "The Umbral Works" (chapter E17), 8 steps with map places (the pump house on the mesa, then
  the B1 rooms); the offer's NOT YET line names the gate (E2, the Light count). The map pin: the Cipher Lab's mesa.
* Rewards: B1 - EEVEE (a freed captive that stays; Lv 40), 2 FULL RESTOREs (TAMSIN); B2 (built r2) - the control room's
  rest, the **UMBRAL LENS** (key item, row 0x7E64 through LegendKeys' key-item pattern, owned = `e17.key`; ADMIN LISETTE's
  ward lens - it unlocks the B2 takeover, and later reads hidden darkness: E13's crawler vault), TM22 SOLARBEAM (TAMSIN),
  the ASSAY VAULT's prize (IRIDESCENT only; **UMBRAL r3: a LANSAT BERRY + a STARF BERRY** - confirmed against LIGHT's data,
  which names no vault prize, and the item plan, where SACRED ASH is already I8's Canyon Slot Cave find (18.3); the two GBA
  event-only berries are placed nowhere else); B3 - RARE CANDY x3 + PP MAX (TAMSIN, the end), THANE's 15,000 prize; THANE
  keeps the SHIPPING LEDGER (`e17.ledger`: the E13 lead).
* Side quests (**built UMBRAL r3** - see 21.9): **SQ61 "Dosing Tables"** (TAMSIN's three torn pages in the Works -> she burns them; a FULL
  RESTORE), **SQ62 "Going Home"** (the freed captives' owners in Phenac / Pyrite / Agate - deliveries), **SQ63 "After the
  Gold"** (TAMSIN at the Relic Stone with the freed POKeMON: a Glow gift of 500 to each LIGHT member - LIGHT r2 to wire).

### 21.9 What round 1 built, and what later rounds finish

Built (round 1): the pump house + TAMSIN (gate in words and in data), B1's three rooms with P1, P2, P3 and the takeover,
6 trainers / 7 Shadow rows, the machinery module, the Light seam, the journal quest, tests
(`tests/colosseum_umbral1_test.lua`). Played: 19.19.
Later rounds: **B2** (tube ward P4, settling galleries P5 - needs `umbral.fog`, control room P6 + the guarded rest + the
re-issue guard + LISETTE), **B3** (containment core P6 ritual lock, director's chamber + THANE's double with a phase rule -
LegendPhase has weather only: a team swap / "the vents open" phase to add), the 8 remaining Shadow rows, SQ61-SQ63, the
stair codes (TAMSIN's call as a + mail), the UMBRAL LENS row, E13's gate line, LIGHT r2's confirmation of the seam.

Built (round 2, 19.19b): floor B2 end to end - the B1 stair opens with TAMSIN's code, the TUBE WARD (P4), the SETTLING
GALLERIES (P5 + the IRIDESCENT vault), the CONTROL ROOM (the guarded rest, the re-issue WARDEN, LISETTE, the UMBRAL LENS,
the B2 takeover, TAMSIN's TM22), 10 Shadow rows sh54-sh63, every E17 battle on `D1_labo_B1_bf`, B1's new look (the critique),
tests `tests/colosseum_umbral2_test.lua`.
Later rounds: **B3** (the containment core's P6 ritual lock - RADIANT at the crown + two LIGHT at the side lenses, the B3
stair's darkness seal read through the UMBRAL LENS, DIRECTOR THANE's double with a phase rule, Dusclops / Houndoom rows),
SQ61-SQ63, E13's gate line; a distinct field model for LISETTE (she wears HARROW's admin character 113 for now).

Built (round 3, 19.19c): **the chapter's end** - the B3 stair's darkness seal (the UMBRAL LENS + a LIGHT POKeMON), the
CONTAINMENT CORE (`plus:e17_core`: the pressure vents, VALE / CORVIN, the side lenses' shutters, P6 THE FINAL OVERRIDE),
the DIRECTOR'S CHAMBER (`plus:e17_chamber`: DIRECTOR MORIKO THANE - phase 1 with the vents rule, phase 2 his reserve),
THE FINAL TAKEOVER at the MASTER SWITCH (`e17.takeover3`: B3 gold, the core's captives free, the pump house gold), THANE's
escape down the shipping chute with the SHIPPING LEDGER, the surface scene with TAMSIN, the chapter DONE (RARE CANDY x3 +
PP MAX), the E13 gate line (3.3 / E13: + E17 done); Shadow rows sh66-sh71; `plus/umbral/UmbralPhase` (the boss's phase
rules, one `-- umbral3` line in PlusBattle); SQ61 "Dosing Tables" (three torn pages: B2 control room lockers, the core's tech
desk, THANE's desk -> TAMSIN burns them on the mesa, FULL RESTORE), SQ62 "Going Home" (the core's VULPIX / MARILL /
SNUBBULL and their owners FLORIST IONE of Phenac, MINE HAND BRODER of Pyrite, WEAVER ELSA of Agate, come to the mesa: pick
the right one from the three - a wrong pick only shakes its head; RARE CANDY / PP UP / NUGGET), SQ63 "After the Gold"
(TAMSIN at Agate's RELIC STONE, `overlays/M3_shrine_1F_e17.lua`: 500 GLOW to every LIGHT member, LIGHT's p.lightAward);
the critique fixes (the fog's falloff without a ring; LISETTE's own look: the disc's tailored-suit woman, char 75, by
reference, her materials recoloured to plum - `umbralTint`, UmbralLook.tintActor - and her own battle model). Tests
`tests/colosseum_umbral3_test.lua`.
Open: E13 itself (the crawler, the ledger's use); a hosted look at the WATER BOARD pump house in gold at night (lamps).


### 19.19 LIGHT round 1 (2026-12-18): the Light system (P6 part 1; details in 7.9)
Code `src/colosseum/plus/light/*` (LightData, LightRules, LightField, LightBattle, LightFx, LightUi, LightRitual, LightLink);
six single `-- light1` hook lines (PlusBoot x3, PlusJournal x1, ColoLink x2). Tests: tests/colosseum_light1_test.lua (104
checks: data = the plan's numbers, rates / multiplier / fraction, the unlock, walking friendship, Day-Care, visits and their
2-hour rule, quest clamp, gates, IV gift, faint floors, gauge, stat bonus, Light moves vs Shadow (x2, 1 HP), Burst (heavy
hit, partner faint, once, stages back, no misses, RADIANT x1.5), HALO GUARD, KINDLE, CLEAR SKY, seals, ritual 1 RADIANT /
3 LIGHT, R6 3 RADIANT for GROUDON-like rows, cooldown, party boost, teach + swap-back, link layer R7, the party / + state
save round trip, the hook lines). The Colosseum suite stays green.
Played in the real app (light1 kit, slot = LEGENDS r7's I3-done save; SPEED 6 travel, SPEED 1 for every shot), FIXTURES
logged: `light.unlocked` (I4 not built), ESPEON friendship 255 + Glow 4,470, the party healed before each battle (the save's
ESPEON was fainted), later Glow 13,480 + 49 wins (the 10-15 h toward RADIANT). Real: 240 walking steps -> Glow 4,500 ->
the LIGHT moment (bloom, Rui's lines, GLEAM RUSH taught over HELPING HAND); summary GLOW gauge + mark, party L mark, journal
LIGHT tab; a Cipher test battle (Shadow ELECTRIKE + HOUNDOOM): GLEAM RUSH stopped the Shadow at 1 HP,
a heavy BITE started LIGHT BURST (flare, lines, 2 turns); the 50th win; the Relic Stone room's visit (+150, and +180 with
the party multiplier for the others); the RADIANT trial at the stone -> the RADIANT moment (bloom, DAWN WAVE taught); a
RADIANT battle with a RADIANT BURST; the game's own save (p.save) and a fresh start: tier 2, Glow, wins, trial and both
Light moves came back.
* **Found + fixed in play**: the Light move rows must be in the battle data before a battle builds its battlers (a move
  with no row was dropped and the write-back lost GLEAM RUSH) - now put in on the field's first tick.
* **Open for I4 "The First Glow"**: set `light.unlocked` at the chapter's end beat; build Relic Hollow / the Relic Circle
  (`plus:relic_circle`: +250 visits, the trial and the ritual there via `LightRitual.trial(p)` / `.ritual(p)`); Sefa's
  lines; the wild Light NATU bond encounter (7.4, not built); SQ57's ribbons; the board's Light quests through
  `LightField.award`. Later: the RADIANT floor light in the remaster pipeline, a two-machine link test of the Light layer.


### 19.20 LEGENDS round 8 (2026-12-18): chapter I1 DUST TRAIL (the Phenac outskirts trail + DACE's camp) and the Rustgate ADIT MOUTH

User (2026-12-18): "Next chapter." -> I1 (I4 waits on the Light decisions). Kit `scratch_claude/colosseum/legends8` on D:
(RELOCATED path map), cache 74 (`shared_cache74`), no import, no IMPORT_LOCK. Travel / battles at SPEED 6, judged frames
at SPEED 1. Tests: `tests/colosseum_legends8_test.lua` (136 checks); `colosseum_legends7_test` updated for the adit mouth.

* **Gate**: Wes and Rui have reached Phenac (disc flag 992, read only). Before Pyrite's police (1020) by design; like
  I2 / I3 it stays open afterwards if never started.
* **The way out** (quests/i1.lua `roadMark`): the TRAIL MOUTH stands beside **R1 THE LONG ROAD just outside Phenac**
  (road z 18980, on the road's +x side as ROAD's own trail mouths) - the disc's rock arch between two hoodoos, ledges,
  boulders, lanterns, a signpost, scattered stones and bones, the courier's fence across it that HOLDS until CORRA asks
  (LegendField's road block), the shut line. The road has no door there: `plus/legends/LegendRoad` gained `newDoor` /
  `newEntry` (+ `backDoor`): the quest brings the road door and appends its way-back entry, set on the trail's exit
  door at load (as DesertLink / TownLink append theirs). Round 8's first two tries inside Phenac were dropped: the sand
  outside the walls is reached only through the gate path, which is the map link (ROAD's DRIVE / FAST TRAVEL / STAY
  choice starts at the gate's jamb), and the south plaza's two pockets hold gym 4's door and the I2 gatehouse (POLISH r7
  found the postern's rocks in front of gym 4's door camera - removed). Phenac keeps the people and a signpost by the gate.
* **Phenac** (`overlays/M1_out_i1.lua`): CORRA VELL the courier (east of the gate path), POSTMASTER ODELL (SQ07), BUSKER
  FENWICK (SQ08), NELL (SQ09), CORRA's parcels.
* **The area, 2 rooms** (both `base = "M1_houseA_1F"`: markers on Phenac): `plus:i1_trail` PHENAC OUTSKIRTS - Phenac's own
  sand as walked DUNES (PolishRelief mounds up to 18 u + four ridge crests, shade), soft-edged worn trails and the dry
  wash (polish trails, sunk), Pyrite's rock tinted to sandstone for the canyon faces, the RIDGE with its one cleft choked
  by a SAND DRIFT (TYPE PUZZLE FLYING; loan PIDGEY), the BRAMBLE POCKET (FIRE; loan GROWLITHE; a page + a find), palms /
  cacti / bones / desert rock, a CIPHER PEON in the wash, DUNE HIKER BRODY on the north flats, two drag-mark clues, the
  courier's supply crate (rest) at its foot; `plus:i1_camp` DACE'S CAMP - a basin in the dunes: tents, the campfire
  (glow + smoke), loot crates / drums / awning / truck, the LOOKOUT, DACE by the fire, CORRA's EGG CRATE, the loot sack
  (SQ09), the ANTLION PIT (GROUND; loan SANDSHREW), a supply crate at its edge.
* **Quest** `i1` (MAIN, 7 steps, map places) -> CORRA: the AZURILL EGG; the third egg was sold on (E2's hook). **Side**:
  SQ07 "Courier's Errand" (ODELL's ROUTE BOOK -> CORRA's route in the journal, 2 SUPER POTIONS), SQ08 "The Busker's Tune"
  (three pages -> TM10), SQ09 "Lost Purse" (300 POKe COUPONS), SQ10 "Dace Again" (after the chapter, DACE at the trail's
  foot with ordinary POKeMON -> SOOTHE BELL), SQ11 "Second Egg" (the PICHU EGG from the antlion pit). All five built.
* **Shadows**: DACE fields the roster's I1 rows sh01 HOUNDOUR + sh02 TRAPINCH at Lv 24 (holder "Peon Dace"). ROAD's
  Wash Depot on R2 fields the same two rows (DACE at its gate, ADMIN SKARN): one Shadow, two places - snagged in one it
  is gone from the other (PlusShadow.injectRows); knocked out it is owed by the 3.7 rule to a later holder (I3's courier
  re-issues them at Lv 29, tests); DACE remembers the depot in his lines.
* **System**: `plus/legends/LegendEgg` - gift EGGS (`p.giveEgg(species)`: the Day-Care's egg record, hatched by its step
  counter and scene; never sent to the PC: "full" keeps the quest waiting) and POKe COUPONS (`p.giveCoupons(n)`), one
  "-- legends r8" line each in PlusField / PlusScript.
* **Played** on the real save at the chapter's point: STORY r22 `d22l_s31` (Phenac, 992 set, 1020 not; ESPEON 26 / UMBREON
  27 / MAKUHITA 30 / BAYLEEF 30, 3 POKe BALLS). FIXTURE (logged): one heal at the start (= a walk to Phenac's PC: ESPEON
  came in at 18 HP). DRIVE out of Phenac -> R1 -> the mouth SHUT (fence holds, the line) -> back to Phenac -> CORRA ->
  journal -> NELL, FENWICK, ODELL, the route book to CORRA (SQ07 DONE) -> DRIVE -> the mouth -> the trail: marks, page 1,
  the peon (won), BRAMBLES (loan GROWLITHE), page 3, the DRIFT (loan PIDGEY), page 2, marks 2, BRODY (won) -> the camp:
  supply crate (rest), the LOOKOUT (won), DACE (won; both Shadows knocked out - the harness's battle driver threw no ball
  that caught), the crate, the sack, the PIT (loan SANDSHREW), the PICHU EGG -> back out to R1 -> ride into Phenac ->
  CORRA: the AZURILL EGG, journal DONE; FENWICK: TM10; NELL: 300 coupons -> DRIVE -> the trail: DACE again (won) ->
  SOOTHE BELL -> walk the road back into Phenac. End: i1 / sq07-sq11 all DONE, two eggs in the party (cycles 10 -> 9 by
  walking), `shadow.ko_sh01/02` set. (The camp stage was replayed from the run's own camp-entry snapshot after fixes;
  first tries: the crate trigger fired under DACE's battle, the pit only appeared after re-entering the room - obstacles
  are built on entry, its `when` removed - and a whiteout at DACE's fire before the supply crates existed.)
* **Rustgate (critique of I3)**: the way in is now THE ADIT MOUTH itself (`overlays/M2_out_i3.lua`): a timber set (the
  building kit's arch in Orre's weathered timber, style "north") around a dark open frame against the canyon wall, desert
  rock either side and a slab over it, spoil at its foot, the ORE-CART LINE running out of the dark (a braked GymMech14
  cart on its own rails: a look, never a ride), the Under's neon arrow + two lanterns; the lamp house stands back as the
  miners' shed (no door) under the girder-tower headframe. Played on `slot2_pyrite_out`: chained line before WHIT, WHIT,
  in through the mouth, back out beside it.
* **Phenac fixes (coordinator / POLISH r7)**: the I2 gatehouse door sat in a walled-off pocket - mirrored on gym 4's
  polish7 fix (narrowed 34 -> 26, moved to 76.8, 277; the door front is reached by the planner now); the I1 rock props by
  gym 4's door removed (the trail left for R1).
* **Not done / left**: the Shadows were knocked out, not snagged (3.7 covers them); the trail is not on the world map as
  its own place (it is reached from R1); a CONTINUE saved in R1 at a desert / town turn-off entry may land one entry
  later after this round (entries appended at load now include I1's).

### 19.20 LIGHT round 2 (2026-12-18): chapter I4 THE FIRST GLOW, the BOND encounter, IRIDESCENT (details in 7.10)
Kit `scratch_claude/colosseum/light2` on D: (RELOCATED path map; cache 74). No import. New code `plus/light/LightBond`,
`LightHollow`, `LightScript`; LightData / Rules / Field / Battle / Fx / Ui / Ritual / Link extended (signatures kept).
Data: `quests/i4` + `sq24` / `sq26` / `sq27` / `sq28` / `sq57`, `rooms/i4_stair` / `i4_roots` / `i4_echo` / `relic_circle`,
`overlays/M3_shrine_1F_i4` / `M3_out_i4`, `trainers/i4`, `encounters/i4`, their texts; one `-- light2` manifest line.
Tests: `tests/colosseum_light2_test.lua` (138 checks); `colosseum_light1_test` updated (the move count is now >= 5).
* **Played to DONE** on STORY r29's d29j save (Dakim beaten, MAKUHITA + BAYLEEF purified; 1086 not set), SPEED 6 travel,
  SPEED 1 shots; ONE logged fixture: Mt. Battle -> Agate's Relic Cave by warp (the world map + the village's ramps). The
  gate (`light.first_purify`) from the save's own purification flags -> GRANDMOTHER WYNNE at the cave mouth (SQ27: ABRA
  joined) -> the stone: the slab's line, SEFA (Rui's gold shimmer, the Hollow opened), LIO (SQ26), ODA (SQ28), ELDER MAUDE
  (SQ24) -> HOLLOW STAIR (Sefa's verse opened the inner slab; the first page) -> ROOT GALLERY (GLOWCAP x3, the spring,
  the second page, CIPHER PEON VANTE and a wild battle won) -> ECHO HALL (the pair panel, the third page, the three stones:
  a wrong order first, then SUN / HEART / BIRD -> the slab) -> RELIC CIRCLE: the NATU's BOND battle (three CALLs: meter
  34 / 68 / 100 -> it joined as a LIGHT POKeMON, Glow 4,500) -> SEFA's lesson: `light.unlocked`, BRIGHTPOWDER, I4 DONE,
  SQ57 ACTIVE -> the stones answer (the RADIANT TRIAL: "must be a LIGHT POKeMON first"; the RITUAL: "too faint") -> back
  up: ODA's lore (+500 Glow to the party), LIO's herbs, MAUDE's SOOTHE BELL -> the game's save. Shots `light2/shots/li2_a*` -
  `li2_d*`; snapshots `out/slot_li2_a_asked`, `_b_roots`, `_b_echo`, `_c_circle`, `_d_done`.
* **Round-1 gaps** (light1's RADIANT save, fixtures logged): the summary mark on the header strip (`li2_g_a01..a03`); the
  RADIANT aura on ESPEON (pale) and UMBREON (dark, RADIANT by fixture) (`li2_g_b01` / `b02`); GLEAM RUSH holding a Shadow
  ABSOL (roster sh16; TACKLE-only fixture against the recoil KO) at 1 HP for three hits (`li2_g_d01_*`); the LIGHT RITUAL
  at the Circle's ritual stone on the save's own Shadow MAKUHITA with 1 RADIANT (heart 950 -> 0) and with 3 LIGHT (heart
  1,800 -> 600, the heart reset by fixture between the rites) (`li2_g_c01..c07`).
* **IRIDESCENT** (fixtures logged: `e9.done`, ESPEON Glow 40,470 / 150 wins since RADIANT / 10 Shadows saved, levels
  85 / 80, healed before each echo): the PRISM refused at 149 wins (first try), then three echoes won -> "ESPEON passed the
  PRISM!" -> the IRIDESCENT moment (opal bloom, Rui's lines, the IRIDESCENT RIBBON, the teaching) -> the summary's
  IRIDESCENT mark and rainbow GLOW bar -> a battle with the opal aura and an IRIDESCENT BURST (`li2_g_e*` .. `li2_g_h01*`).
* **Found + fixed in play**: LOVE 11 mesh colours are 0..1 (the carvings drew white); the Agate root-arch piece read as a
  huge rock over the dais (replaced by two standing stones); Wynne / Maude stood under the upper terrace (moved to the cave
  mouth / the stone); the stair's first page sat inside the rock (moved); the Natu's first meeting was fought by the
  harness (a bond loop now). Not mine: the full suite's 38 "content loads" failures are UMBRAL's in-progress
  `plus:e17_ward` door (UMBRAL r1 is running).
* **Not done / left**: SQ25 / SQ29; the board's Light requests; MAVE / RENNA / DOLAN were not met in the played route
  (sight-only trainers); the Hollow's rooms are hall / canyon layouts dressed with the Agate cave's and the sanctuary's
  textures + original carvings, not yet at the disc's sculpted-cave level (a POLISH round could add rock relief / roof).

### 19.21 LEGENDS round 9 (2026-12-18): chapter I5 VALLEY ECHOES (Mt. Battle's old valley trail) and round 8's leftovers

Kit `scratch_claude/colosseum/legends9` on D: (RELOCATED path map), cache 74 (`shared_cache74`), no import, no IMPORT_LOCK.
Travel / battles at SPEED 6, judged frames at SPEED 1. Tests: `tests/colosseum_legends9_test.lua` (141 checks);
`colosseum_legends1_test` / `_legends5_test` updated for LQ01's new order. Full colosseum suite 199 / 199 green.

* **Round 8 leftovers**
  * **(a) Save safety**: appended road entries now have KEYS and a fixed reserved order (`plus/legends/LegendEntries`):
    R1 = shrine (base + 1), dugout (base + 2) - the numbers saves were written with before r8 - then I1's mouth
    (base + 3); R5 = Cinderstep. DesertLink, TownLink and LegendRoad add through it ("-- legends r9" lines); load order
    no longer matters (tested both ways). Finding while proving it: a road room's CONTINUE record holds entry 1 plus the
    road's saved spot (the + state `road.spot`), never an appended number - played twice: a save at I1's mouth on R1
    CONTINUEd onto the same spot (road units 145, 18974).
  * **(b) The R1 mouth**: a crust (hardpan) patch's texture edge ran through the view - the mouth's ground is sand only
    (`roadMark.sand`, road/Terrain kindL `legendSands`); every road's ribbon edge now fades over a 30 u translucent
    VERGE (RoadRibbon, one mesh more per visit); the parked bike is not drawn while it stands in the foot camera's
    foreground (LegendRoad.nearBike, one line in RoadPatch). Shots l9_a00_before_* / l9_a01_mouth_*.
  * **(c) sh01 / sh02**: the explicit rule in 3.7 ("Shared rows") + PlusShadow.dropShared + tests.
  * **(d) A real snag**: the harness's battle driver (fightSnag: weaken, then ULTRA BALL at the Shadow) snagged the
    re-issued Shadow NUMEL (sh07, Lv 37) from KETT in a played battle - twice (once in a lost run, once won).
* **I5 VALLEY ECHOES** (gate: DAKIM beaten 2678, read only; before the lab chain 1086, stays open if never started):
  OLD TOBIN (disc char 15) by the OLD VALLEY TRAIL's rock arch in the plaza's east cliff (`overlays/D2_out_i5`; the
  corner behind the CENTER's wing is not walkable - found in play). ONE Tobin: at the valley trail until I5 is done,
  then at the west lawn for LQ01 (LQ01 is now offered after I5; saves that asked LQ01 keep it). Main quest `i5`: three
  CAIRNS (the valley "answers"), HIKER WALT / CLIMBER ODA / CIPHER SURVEYOR KETT (re-issue holder, 2 slots), the
  ridge's cleft (TYPE PUZZLE ROCK `rubble`, loan otherwise), the overlook's SPRING where a naturally LIGHT PHANPY drinks
  (encounter `i5.phanpy` with a LightBond `bond` block: CALL / show / hold back) -> PROTEIN x2. Side: SQ30 Tobin's
  Trails (3 logbook pages -> RARE CANDY), SQ31 Zone Breaker (CASS -> PROTEIN), SQ32 Lost Climber (TYPE PUZZLE FLYING
  `rope_line` across the gully -> ESCAPE ROPE x3), SQ33 Valley Mail (Tobin's letter to MARGIT in Agate -> NUGGET).
  Rooms on Agate's meadow grass (the plaza turf's crop showed tile seams), Mt. Battle rock faces, knolls, trails,
  pines / bushes / ferns / boulders by reference, two rangers' trail boxes on the ridge (rests: a whiteout at CASS in
  the first play), the overlook's lip kept LOW (wallH 8) so it ends in open sky.
* **Played** on STORY r29 `d29j_s02` (Mt. Battle after DAKIM; UMBREON 44 / ESPEON 38 / BAYLEEF 34 / MAKUHITA 31 /
  PLUSLE 15). FIXTURES (logged): `shadow.ko_sh04` + `shadow.ko_sh07` (this save never played I2 / I3, so nothing would be
  owed to KETT) and 10 ULTRA BALLS (the save has none). TOBIN -> journal -> the arch -> cairn 1, page 1, HIKER, LARK's
  call, the rope (loan PIDGEY), LARK (SQ32 DONE), page 2, the slab (loan POKeMON), the trail box, CLIMBER ODA, CASS
  (SQ31 DONE), cairn 2 -> the overlook: trail box, KETT (re-issue GRIMER Lv 34 + NUMEL Lv 37 in front; NUMEL SNAGGED),
  cairn 3 (the view), page 3, the PHANPY: four CALLs filled the bond meter and it joined as a LIGHT POKeMON (tier 1,
  4,500 Glow; to the PC - the party was full) -> back down -> TOBIN: SQ30 DONE, I5 DONE (PROTEIN x2), his letter ->
  FAST TRAVEL Agate -> MARGIT: SQ33 DONE. Runs before the fixes: a whiteout at CASS (Lv 36-38 after two trail battles:
  lowered to 34-36 + the second trail box) and at KETT (five POKeMON: his own team cut to two); the first PHANPY try was
  driven by the walk's FIGHT driver (it fled; its rest rule worked). Snapshots `out/slot_l9_*`; slot 1 restored.
* **Not done / left**: the dugout turn-off's save was not replayed (a road patrol event stopped the bike far from it;
  the rule is proven on the I1 mouth + tests); the trails' polish trail mesh shows small grass holes (PolishTerrain);
  no far scenery past the overlook's lip (props stand on the room's floor level and floated - removed); Mt. Battle's
  gym 6 hall occludes the east lawn from the plaza's default camera (POLISH); MQH Brood Works not built.

### 19.22 POLISH round 8 (2026-12-18): THE SWEEP - every + room and + overlay audited for round 7's bug classes

Round 7 found three bug classes in one room (a flat water disc at paving height, a giant foreground wall, a door in a
walled-off pocket). Round 8 swept all 122 built + rooms and the 7 disc towns with + overlays in the running app, on the
rooms' real collision (base + every dynamic collider + people; door triggers treated as warps), in the user's phone
portrait window (600 x 1300), from the default camera (pitch 0.85, dist 80) and zoomed out (0.85, 330):
* **the audit** (scratch kit `polish8`, PART AUDIT; not a game file): (a) every door / exit / disc warp / NPC / sign front
  reached by BFS from any of the room's entries; (b) every water / deep / lava disc and flat piece (inlays, grates,
  medallions, low props) vs the ground under it (relief poking through, floating, sunk, rim present); (c) camera-side walls
  (the band of the frame they fill, Wes's head hidden behind them); (d) props / people cutting off floor, lanes under
  Wes x 2 + margin, props hiding a door; (e) void at the bounds (two renders with two clear colours, the sky off). Table:
  `out/audit8_table.txt` (+ the full before / after rows). POLISH HIGH 128 -> 0; the other owners' HIGH rows are listed
  there for the coordinator (ROAD's roadside caves have the same tall camera-side partitions; LEGENDS' i1/i2/i3/lq01
  rooms likewise; ROAD's river SURF discs under the road's own water; DEV test_annex void).
* **`polish/PolishEdge.lua`** (new; one "-- polish8" line in PlusContent, one in HmGround's tick, the wall loops of
  HmGround / HmDress / PolishTerrain read `PolishEdge.drawWalls`):
  * `ground.polish.edge` - THE CAMERA-SIDE EDGE: the south wall kept as a lip (`southH` 1), a low parapet / coping / piers
    on its outer side, the retaining face, the land beyond (a PolishHall apron `drop` u below, 220 u wide to the sides).
    Day-Care meadow, junk market, quarry (hm_lab), fog flats, oasis, its sunken spring, the freight depot.
  * `ground.camCut = { h, keep?, south? }` - THE CAMERA CUT: an inner wall block south of a walk is DRAWN as a low shelf
    along its north side, D = ceil((h - 8) / tan 0.85) + 2 u deep (the line of sight from Wes's head clears the tall
    rest); a block on the south edge or too shallow is low as a whole. `ground.walls` (collision, layout signatures) is
    untouched; decor mounted on a lowered face (panels, sconces, their lights / glows) goes with it. 22 rooms: the caves
    (cinder 1-3, hm_cave, sea_cave, ice 1-2, lq03_b4, the dugout, the oasis spring), gyms 1-5 / 7 / 8, the annex slides,
    the quarry, the fog flats, the oasis, the Sunken Shrine (18 u shelves - a parapet over its 16 u entrance level -,
    its entrance shoulders split so their carved south faces stay).
  * `PolishEdge.settle` - BURIED PROPS: PlusField snaps a prop only within two steps of its y; ferns, planks, the market's
    grate, flowers placed at y 0 on knolls / dunes higher than that stayed under the ground. Lifted onto the relief once
    (never lowered).
* the quarry's two pools: the DIVE disc lay 0.8 u UNDER its flat pad (invisible), the SURF disc 1.2 u over its pad with
  no bank -> real relief shores; the Sunken Shrine's floor noise 1.6 -> 0.08 (it poked through the processional way).
* walked after (WALK8, real BFS walking at SPEED 6, shots at SPEED 1): every changed room from entry 1 to the spots the
  sweep found and out through its way in (Driftwood's way in is the sea route; the Annex slides' far spot is behind its
  slider puzzle). Suite 201/201 incl. `tests/colosseum_polish8_test.lua` (372 checks); polish5's shrine counts relaxed.
* left (MED): low camera-side shelves still fill ~half the frame when Wes stands against them (by design: the disc's
  cut walls); large + buildings hide Wes behind them on the north edges of the canal / market / depot / Day-Care; Mt.
  Battle's gym 6 hall (D2_out) hides 3.5 % of the plaza (LEGENDS r9 saw it too); 12 u lanes between shop furniture.

### 19.23 LEGENDS round 10 (2026-12-18): the legends rooms toward disc quality, POLISH r8's HIGH rows, chapter I6 SIGNAL AT THE MESA

Kit `scratch_claude/colosseum/legends10` on D: (RELOCATED path map), cache 74 (`shared_cache74`), no import, no IMPORT_LOCK.
Travel / battles at SPEED 6, judged frames at SPEED 1. Tests: `tests/colosseum_legends10_test.lua` (324 checks); `legends5` /
`legends8` / `legends9` / `assets1` updated for this round's rules. Full colosseum suite 206 / 206 green.

* **Goal 1 - the rooms** (coordinator's critique of `l9_c02_ridge_mid`: flat grass box, straight box walls, a giant wall band
  across the bottom third, a plain white cube, floating rocks):
  * ORIGINAL MODELS (Blender headless, `tools/colosseum_plus/assets/make_library_models_l10.py`, no .blend; `data/models/
    library_l10.lua`, catalog `legends`): `crag_wall` / `crag_spur` (Mt. Battle granite) and `mesa_wall` / `mesa_spur`
    (sandstone) CLIFF SEGMENTS 100 u wide with buttress ribs, broken ledges, a crest running back over the wall and a rubble
    foot; `trail_box` (the rangers' box - the old "outskirt.crate_weathered_a" drew as a white cube); `relay_dish`,
    `relay_rack` (I6). Played findings fixed in the model: the face stays in front of the wall plane (the wall showed through
    between the ribs), the crest is drawn both ways.
  * `i5_ridge`, `i1_trail`, `i1_camp`, `i6_yard`: the cliff segments stand along every wall face the camera sees (generator
    `legends10/gen/cliffs.py`); the old 5 u rock skin thinned to 1 u behind them; pines removed from Echo Ridge (from the
    field camera they read as mossy pillars), floating boulders on the ridge's relief removed; trails lifted (`lift = 1`:
    the grass showed through the worn trail).
  * THE SOUTH EDGE: `ground.polish.edge` (POLISH r8's PolishEdge, room data only) on i5_ridge, i5_vista, i1_trail, i1_camp,
    lq01_trail, lq02_mesa, i6_yard, i6_roof: the 70 u camera-side wall is a lip with a low parapet and land below.
  * THE OVERLOOK: no floating far scenery - a valley floor box 200 u below the lip (`polish.hall.boxes`); far peaks as props
    were lifted to the floor level by PolishEdge.settle and floated again (dropped; the test now allows only props far below).
  * POLISH r8's audit (coordinator 2026-12-18): every HIGH row in my rooms answered with `ground.camCut = { h = 12 }`
    (i1_trail, i1_camp, i2_intake / cistern / oldpump / transfer, i3_adit / haulage / gallery, lq01_trail, lq01_ice1-3, and
    Echo Ridge, which the re-audit added) + the edges above. Re-audit in this kit (POLISH's `parts_p8.lua` AUDIT copied,
    portrait 600 x 1300, 27 rooms incl. I6): 0 HIGH (`out/audit8_l10b.tsv` + `l10c`; was 44 LEGENDS HIGH rows in POLISH r8's `audit8_after`).
  * Mt. Battle plaza: gym 6's hall (`overlays/D2_out_gym6.lua`, not a LEGENDS file) still blocks the default camera on the
    east lawn - listed for POLISH.
* **I6 SIGNAL AT THE MESA** (gate: the Under's lab chain 1101, read only; stays open later; LQ02's key quest now waits for it):
  JUNO (ham-radio surveyor) by the relay station's SERVICE ROAD off R3 (z 11120, before the mesa trail; LegendRoad newDoor,
  the appended entry reserved as `i6:to_i6_yard` = base + 1 in LegendEntries). Five rooms: the YARD (Phenac sand, Pyrite
  rock, sandstone cliff segments, the station = the Under building kit's hall shell with its door, the girder-tower mast,
  dishes, truck, drums; SIGNALS TECH HOLT with Shadow MAREEP sh64; SQ35's rusted catwalk to the loading ledge), the SIGNALS
  HALL (Cipher lab panels, live terminals as disc sets, rack rows; OPERATOR ROWE; the dead MAST LIFT), the CABLE VAULT (the
  POWER-JUNCTION TRIAL - GymMech14 `statue` trial skinned as junction boxes: 2 west, 4 caged, 1 east, 3 north; the fuse
  cage's rusted lock = TYPE PUZZLE POISON), the MAST TOWER (the broken catwalk = TYPE PUZZLE STEEL; LINEMAN VANCE; a
  first-aid box), the ROOF (low parapet, desert 220 u below; SIGNALS OFFICER SABLE with Shadow ELEKID sh65, a 3.7 re-issue
  holder; the coded TRANSMITTER's crystal pulled = the supply line cut; SABLE turns informant). Reward UP-GRADE + PP UP x2.
  Side: SQ34 Static on the Line (three code racks -> PP MAX), SQ35 Lost Hiker (STEEL plate -> SWABLU gift), SQ36 Sable's
  Bargain (his signal log from the vault -> intel on ZAPDOS / TEO + NUGGET), SQ37 Signal Boost (three relay fuses -> the
  OBSERVATORY KEY, + key item 0x7E68 for E8). New roster rows sh64 / sh65 appended after UMBRAL r2's sh54-sh63 (roster
  integrity tested: ids = positions, no duplicates, every trainer's Shadow points at a row of the same species).

### 19.24 LIGHT round 3 (2026-12-18): the Hollow sculpted, SQ25 / SQ29 / the board, the two-process link test (details in 7.11)
Kit `scratch_claude/colosseum/light3` on D: (RELOCATED path map; cache 74; no import). New code `plus/light/LightCave`,
`LightWild`, `LightQuests`; LightHollow / LightField / LightScript / LightLink extended (signatures kept). Data: the four
Hollow rooms reworked, `quests/sq25` / `sq29` / `lboard` + texts (`sq25_daycare` = DELLA's line, `sq29_items` = the map),
`overlays/M3_out_i4` (BRAM, NOOR, the board, a plank, two nightblooms); one `-- light3` manifest line.
Tests: `tests/colosseum_light3_test.lua` (144 checks).
* **Looks** (SPEED 1 shots, the default camera + a 600x1300 phone-portrait window with a zoomed-out camera, before / after:
  `light3/shots/li3_b_*` / `li3_a_*`, `li3_bp_*` / `li3_ap_*`; sheets `light3/out/sheet_desktop_before_after.png`,
  `sheet_portrait_before_after.png`): box walls -> sculpted rock with a roof, the decal dais -> a round stepped dais,
  slab pillars -> tapered standing stones, pools rimmed, the Circle's pink void south of the room -> the forest floor.
* **Played** (STORY r29's save after I4, slot_li2_d_done; SPEED 6 travel, SPEED 1 shots; logged fixtures: warps between
  Agate, the Day-Care and the Hollow's rooms, the dev clock at 22:30, the LIGHT NATU withdrawn from the PC and put at the
  front (the P.C. / party SWITCH), one heal, one forced wild roll): DELLA took PLUSLE and REFUSED the second (no fence) ->
  BRAM asked, plank 1 -> NOOR asked, nightblooms 1-2 -> the board: R2 taken -> the stair (plank 2) -> the Root Gallery
  (DOLAN fought; the NIGHT table rolled: `relic_hollow_night`; nightbloom 3) -> the Echo Hall (MAVE, RENNA fought) -> the
  Circle (R2 walked with the NATU leading; nightbloom 4) -> NOOR: the LIGHT TRAIL MAP (SQ29 DONE) -> the board: R2 handed in
  (+400 Glow) -> plank 3 -> BRAM built the fence (SQ25 DONE) -> DELLA took ABRA as the second resident. Snapshots
  `out/slot_li3_a_agate`, `_b_hollow`, `_c_done`, `_d_done`; shots `light3/shots/li3_p_*`.
* **Link test** (`light3/link`: game/main.lua + link.ps1; logs `link/run/1_A.log`, `1_B.log`, `2_A.log`, `2_V.log`): as 7.11.
* **Not done**: R1 / R3 handed in only in the stubbed test (the save had no EGG and no Shadow ready to purify); the online
  kit's hub harness (cache 45 / 50, its appdata not backed up) was not rebuilt - the link test drives ColoLink directly
  over loopback UDP instead.

* **Played** on STORY r32 `d32b_s02` (the Under, 1101 set; ESPEON 39 / UMBREON 46 / MAKUHITA 31 / MEGANIUM 35 / PLUSLE 15).
  FIXTURES (logged): an AID warp out of the Under to Pyrite (the walk up is the disc's own), 10-20 ULTRA BALLS (the save
  carries none). Pyrite -> DRIVE R3 -> off the bike at the service road -> JUNO (journal) -> the gate opens -> the yard:
  SQ37 fuse 1, HOLT (his Shadow MAREEP knocked out by the walk's own fight driver -> owed by 3.7), DUNN's call, the
  catwalk (no STEEL type: the loan MAGNEMITE), DUNN -> SWABLU joined (SQ35 DONE) -> the station door -> the hall: SQ34
  rack 1, ROWE, the dead lift -> the vault: the wiring board, rack 2, fuse 2, the cage (no POISON type: the loan), the four
  junctions in the board's order -> i6.power -> back up, the lift -> the tower: rack 3, the catwalk (loan), VANCE, the
  first-aid box -> the roof: fuse 3, SABLE (single battle) - **Shadow ELEKID SNAGGED** (`shadow.snag_sh65`) -> the
  transmitter cut -> down through the vault (SABLE's locker: the log) -> R3: JUNO (I6 DONE: UP-GRADE, PP UP x2), SQ34 DONE
  (PP MAX), SQ37 DONE (OBSERVATORY KEY), SABLE (SQ36 DONE: NUGGET). Fixes from the play: the hall's generator blocked the
  vault stair, code racks' triggers moved to their camera side, the trail boxes off their triggers (also in I1 / I5's
  rooms), the tower's first-aid box reachable; SABLE's ELECTRODE (it EXPLODED beside his Shadow and knocked it out, twice)
  -> MAGNETON, and SABLE fights a single battle (in the double two spread moves knocked the Shadow out in one turn); runs
  before the fixes: two whiteouts at SABLE (a crippled party; ten balls at a full-HP Shadow). Snapshots `out/slot_l10_*`;
  slot 1 restored.
* **Not done / left**: no "before" portrait frames (the before set is desktop only - default + wide); the hall / vault /
  tower / roof are interiors built from the kit's lab / subway pieces, no Blender architecture; HOLT's MAREEP was knocked
  out in play (owed to a later re-issue holder); the Mesa OBSERVATORY (E8) itself not built - only its key.

### 19.25 LIGHT round 4 (2026-12-18): room fullness, the ledger per POKeMON sent, R1 / R3 played, chapter E9 RELIC DEPTHS (upper) (details in 7.12)
Kit `scratch_claude/colosseum/light4` on D: (RELOCATED path map; cache 74; no import). New code `plus/light/LightDress4`,
`LightDepths`; LightCave / LightHollow / LightField / LightScript / LightLink extended (signatures kept). Data: the four I4
rooms dressed, `quests/e9` / `text/en/e9` / `trainers/e9` / `overlays/M3_shrine_1F_e9` / `rooms/e9_well` / `e9_beams` /
`e9_shift`, the Circle's opened drum, roster sh72 / sh73 (appended after sh71; LEGENDS r11 appended sh74-sh76 after them).
One `-- light4` manifest line. Tests: `tests/colosseum_light4_test.lua` (100 checks); suite 212/212.
* **Looks** (SPEED 1 shots; before `light4/shots/li4_b_*` (desktop) and `light3/shots/li3_ap_*` (portrait), after `li4_a_*` /
  `li4_a2_*` (desktop) and `li4_ap_*` (600x1300 portrait, default + zoomed-out)): the Echo Hall's flat floor -> worn flags,
  the carved ring, plinths, alcoves; the stair / gallery / Circle densified (7.12). POLISH r9's HIGH row (the CLEAR SPRING)
  fixed with a basin. POLISH r8/r9's audit re-run on the seven LIGHT rooms (portrait, their own PART AUDIT): **0 HIGH**,
  3 MED (round 2's trunks at the gallery's walls hide Wes on 0.6-0.9 % of walk cells), 10 LOW (12 u lanes at wall props).
* **Ledger** (two-process link test re-run, `light4/link/run`): after the + -> + trade each side keeps ONE row (the POKeMON it
  gave) instead of every Light member's (r3: 4 rows); the vanilla round trip still restores and uses the row up.
* **Board R1 / R3 played** (STORY r29's save after I4, `slot_li3_d_done`; FIXTURES logged: an EGG from the Day-Care's own egg
  maker, a Shadow TEDDIURSA with its heart open - the save keeps no Shadow -, the stone's script fn 9 started directly
  (the harness did not find its press-A plane), warps): R1 taken, the EGG shown, handed in (+500 Glow each); R3 taken,
  the RELIC STONE's own purification (the party page, the relic scene, the lines, a ribbon) with the LIGHT NATU along,
  handed in (+800). (The nickname question took YES: TEDDIURSA is "AAAAAAAAAA" in that test save.)
* **E9 played** (same save; FIXTURES logged: the three sealed-heart flags - LQ04 / LQ12 / LQ14 not built -, the party's
  levels to 66 with their Light records, heals, the lead order, the NATU raised to IRIDESCENT / RADIANT for the prism and the
  hall and put back after; SPEED 6 travel, SPEED 1 shots `light4/shots/li4_p_*`): the gate set by LightDepths -> the stone
  sang, SEFA -> the Circle's drum open -> the SEALED STAIR (ISKAR beaten; the three hearts and the warning read) -> the BEAM
  HALL (a mirror refused under ESPEON's lead; under the NATU A x3, B x2, D x1: the crystal lit; BRENN beaten; the prism) ->
  the SHIFTING HALL (OMA beaten; a wrong arch turned back; the RADIANT lead saw three right arches) -> the TIME GROVE's door:
  E9 DONE. Journal MAIN shows "Relic Depths" DONE with its steps and trainers (`li4_p_jour_e9_main`).
* **Found / fixed in play**: the well's and beam hall's north doors lay past their floor (z0 extended); a same-room `p.warp`
  never returns (the screen stayed black) - the shifting hall moves Wes with the new `p.lightPlace` instead; the drum's
  pedestal hid the opened well (`dais.pedestalOff`); a crate piece rendered as a noise box under the room's light (swapped).
* **Not done / left**: the sealed-heart quests (LQ04 / LQ12 / LQ14) that open the gate for real; the trainers' Shadows were
  knocked out by the harness's fight driver (owed under 3.7's re-issue rule); the Time Grove itself (E10).

### 19.26 LEGENDS round 11 (2026-12-18): ROOM FULLNESS for every legends room, chapter I7 FREIGHT LINE

Kit `scratch_claude/colosseum/legends11` on D: (RELOCATED path map), cache 74 (`shared_cache74`), no import, no IMPORT_LOCK.
Travel / battles at SPEED 6, every judged frame at SPEED 1. Tests: `tests/colosseum_legends11_test.lua` (408 checks); full
colosseum suite 212 / 212 green.

* **Goal 1 - room fullness** (coordinator's critique of `l10_c02_yard_wide`: large flat empty fields, a few scattered props):
  * NEW `plus/legends/LegendLife.lua` (driven by LegendLook's build / update / draw3d / release; original textures and
    geometry): `look.decals` (ground wear - stains, pebble scatter, dry cracks, cart ruts, oil; a grid that follows the
    relief), `look.pools` (the lamps' light on the ground, additive, `when` aware), `look.birds` (flocks circling with beating
    wings), `look.dust` (motes drifting near the camera), `look.flags` (pennants / banners waving). LOW / phones: half the
    birds, a third of the dust.
  * A generator pass (kit `lua11/gen11.lua`, its lines marked `-- l11gen` in the room files) over all 32 legends rooms
    (I1, I2, I3, I5, I6, LQ01-LQ03 and the new I7): in CAMERA order - low walk-through VERGES lining every trail (grass,
    stones, flowers), MID-FIELD clusters across the open floor, WALL FEET (low rock along the long internal walls), EDGE
    CLUSTERS against the walls (one big piece + 1-3 small spilling inward, themed per room: desert / camp / mountain /
    snow / works / mine / lab / rail), the camera-side band low pieces only; extra side relief mounds; ~1050 pieces (capped
    at 90 a room), ~1260 decals, lamp pools at every lamp / point light, birds over the outdoor rooms, dust everywhere.
    Every generated piece stays off ways in / out, doors, people and triggers (tested); levels get their pieces at their
    height. Rooms were made to READ tighter (side mounds + clustered dressing); no room's bounds were changed (entries /
    triggers / BFS-played routes kept).
  * Before / after, default camera AND the 600 x 1300 phone-portrait window with the zoomed-out camera (dist 150): shots
    `legends11/shots/l11_bd_*` / `l11_bp_*` (before), `l11_a3d_*` / `l11_a3p_*` (after); sheets `legends11/out/sheet_l11_*`.
  * Audit (POLISH r9's sweep, `app/audit_p9.lua`, portrait): **0 HIGH** over the 32 rooms (`out/audit8_l11_final.tsv`); the
    generated pieces the audit flagged MED were dropped by id (apply11's SKIP); i7_platform's water tank moved off the shed
    door; lq03_b4's north-bore corner got a rubble heap (the zoomed camera saw the rock block from its last cell). POLISH
    r9's `i6_roof r_hatch` row: no such prop in the room (0 HIGH there).
  * Coordinator note (20:41): the generator rewrote lq03_depot.lua over POLISH's edit (POLISH moved it to PolishPatch). Fixed:
    the base copies are now refreshed FROM THE REPO minus the `-- l11gen` lines before every regeneration (`strip11.py`), so
    foreign anchored edits stay.
* **Goal 2 - chapter I7 FREIGHT LINE** (gate: the Under's lab chain 1101 - the subway ride down to the garage is part of it;
  read only; stays open later). OLD HENNICK at a new TURN-OFF west of R4, across from the depot spur (LegendRoad newDoor;
  R4's reserved entry `i7:to_i7_platform` = base + 1). Five rooms built to the round's density from the start:
  `plus:i7_platform` (the IRONHOLLOW FREIGHT PLATFORM at dusk: the freight + its engine behind the platform, the ENGINE SHED
  and SIGNAL BOX at its ends, HENNICK's lamp hut, the loaders' yard; loader DREW - Shadow GRIMER sh74; VESK boards and the
  train pulls out), `i7_box` (the SIGNAL BOX: the dead interlock = TYPE PUZZLE ELECTRIC `generator` opening the lever
  gallery's gate; the LEVER FRAME = GymMech14 statue trial in the ROUTE BOARD's order 3-1-4-2 -> the points set for SIDING
  B4; signalwoman TESS - Shadow SABLEYE sh75), `i7_shed` (the ENGINE SHED: a Snagem crate on the handcar's rails = TYPE
  PUZZLE FIGHTING `heavy_crate`; yard hand COLT; the HANDCAR down the incline), `i7_b4` (UNDER B4's dead-end SIDING: the
  stopped freight against the buffers, steam, the siding lamps, a rangers' first-aid box), `i7_cars` (inside the freight:
  three cars + the cab; guard PIKE; the cages; VESK - Shadow MAWILE sh76, a 3.7 re-issue holder, single battle - he
  escapes down the old tunnel; the engine's BRAKE). Reward TM46 THIEF + MAX REVIVE. Side quests: SQ38 Under Market Debts
  (MERRIT / FENN the stowaway -> the MARKET CARD, + key item 0x7E6C, and a NUGGET; the card has no shop-discount effect -
  there is no discount system), SQ39 Missing Manifest (three pages -> HENNICK: the shipment went down the OLD MAIN toward
  Realgam; RARE CANDY), SQ40 Last Locomotive (three shunter parts -> the FREIGHT LINE: the shunter on the platform road
  runs Wes to PYRITE / THE UNDER / the OUTSKIRT STAND), SQ41 B4 Lights (three siding lamps -> OSSIE's CHINCHOU; an ordinary
  one - the plan's "Light Chinchou" is LIGHT's system). Roster rows sh74-sh76 APPENDED after LIGHT r4's sh73 (integrity
  tested); 10.6 rows added.
* **Played** on LEGENDS r10's save after I6 (`legends10/out/slot_l10_all_done`: STORY r32 + I6 done) over four runs.
  FIXTURES (logged): an AID warp to Pyrite (the save stands on R3), a heal at Pyrite (the I6 save came off SABLE with two
  fainted - a player heals at the POKeMON CENTER), ULTRA BALLS 19 -> 20. Pyrite -> DRIVE R4 -> HENNICK (journal) -> the
  gate -> the platform: MERRIT, manifest page 1, DREW (his GRIMER knocked out by the walk's fight driver -> owed under 3.7),
  VESK boards, the coupling pin, the first-aid box -> the box: TESS (SABLEYE knocked out -> owed), page 2, the route board,
  the interlock (PLUSLE), levers 3-1-4-2 -> points set -> the shed: COLT, the crate (MAKUHITA), the handcar -> B4: OSSIE,
  the three lamps, the headlamp, CHINCHOU (SQ41 DONE), the first-aid box -> the cars: PIKE, page 3, FENN, VESK: his
  re-issue slot brought back HOLT's MAREEP (sh64, knocked out in I6) once, and **Shadow MAWILE SNAGGED** (`shadow.snag_sh76`)
  -> the BRAKE (`i7.stopped`) -> the handcar up -> MERRIT (SQ38 DONE) -> R4: HENNICK (**I7 DONE**), SQ39 DONE, then the
  missing valve from the shed -> SQ40 DONE -> the shunter -> **PYRITE** (the freight line's fast travel, played).
  Runs before the fixes: a whiteout at TESS (the crippled I6 party; the heal fixture added) and one at PIKE (trainer levels
  lowered by 2 to 35-40, a first-aid box in B4); a turn-off retry (the gate's block lifts a few frames after the ask); the
  harness's choice driver answered a "STAY" option itself (the shunter's last option is now "NOT NOW"); B4's train strip and
  the shed's shunter bed were walls drawn as slabs over the props (now collision-only blocks); camera-side ducts in B4
  removed. Snapshots `legends11/out/slot_l11_*` (platform_in ... i7_done, sq40_done, all_done); slot 1 restored.
* **Not done / left**: the arrival frames of the older rooms change less than the mid-room / zoomed-out frames (the entry
  spots keep a clear radius); no room bounds were shrunk; the I7 interiors are assembled from the kit's lab / subway /
  Pyrite pieces (no Blender architecture); GRIMER sh74 and SABLEYE sh75 were knocked out in play (owed to a later re-issue
  holder); the MARKET CARD has no discount effect; SQ41's CHINCHOU is not a LIGHT POKeMON (for LIGHT).
