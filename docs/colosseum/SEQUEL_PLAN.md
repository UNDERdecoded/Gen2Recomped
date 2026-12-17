# ORRE: AFTERGLOW - the sequel plan (working title)

**Summary.** *Orre: Afterglow* (working title, original) is a fan sequel
set three years after Pokemon XD: Gale of Darkness, so eight years after
Colosseum. It is a whole new game: a new protagonist, a new antagonist that
grows out of what Cipher left behind, new regions, and a new step in the
Shadow mechanic. It is built on the native Colosseum port's engine. It uses
both games' maps, models, music and animations, imported at run time from
the player's **own** Colosseum and XD discs, plus original maps, story,
dialogue and models delivered as a data pack. Nothing from either game ships.

It needs two foundations. The first is an **XD importer**: XD runs on the
same engine family as Colosseum, so roughly 60-70% of the Colosseum importer
is reusable, and the estimate is 8-12 rounds for assets and 4-6 for data
tables. The second is the COLOSSEUM+ groundwork (mod registries, ColoScript,
the room editor; see `COLOSSEUM_PLUS.md`). The full sequel is about 50-75
agent rounds at one or two agents per round.

---

## 1. Hard constraints

1. **No game data shipped**: no disc files, models, textures, text, music,
   scripts, maps, tables or offsets from Colosseum or XD in the repo or in
   any package. Both discs are imported by the player into the launcher's
   cache, and the sequel references assets **by name** (archive, entry, room
   id, song row).
2. **XD needs its own importer** that reads the player's XD disc in place,
   as `ColosseumImport` does. No XD dump, decompiled script or text in the
   repo.
3. **New content is original**: story, dialogue, characters, maps, models,
   quests and music. The sequel never re-uses either game's dialogue.
   Returning characters get only original lines, written to their
   established personalities.
4. **Narrative consistency** with the official timeline: Colosseum, then XD
   five years later, then this game three years after that. Cipher's
   history, both heroes' arcs, Shadow Pokemon, purification and the Snag
   Machine as XD left them.
5. This document describes both official stories only at a high level, in
   our own words.

---

## 2. Where the story stands (high level, our words)

* **Colosseum** (year 0): a former gang member steals a portable Snag
  Machine and, with a partner who can see Shadow Pokemon, breaks Cipher's
  hold on Orre's towns. Cipher's regional leader is exposed at Realgam
  Tower. Several Cipher figures escape.
* **XD** (year 5): Cipher returns with a refined Shadow process meant to
  make Shadow Pokemon that cannot be purified. Its showpiece is a Shadow
  form of a sea legendary. A boy from a Pokemon research lab, whose
  scientist parent was involved in the research, carries a new Snag
  Machine built by the lab. He purifies Shadow Pokemon with a dedicated
  chamber and finds Cipher's true founder behind the earlier leader. The
  syndicate's island fortress falls and the legendary is freed.
* **What is left (our premise)**: Cipher's leadership is in custody, but its
  research is scattered. Much of it lies in flooded vaults and in the
  memories of junior staff who were never charged. Purification is now an
  accepted science, studied at the research lab. Orre is rebuilding and is
  proud of its tournaments.

---

## 3. Premise of the sequel

**Year 8.** A new sports league, the **Orre Prime Circuit**, runs
tournaments in every town. It is funded by a philanthropic foundation,
**Lumen Accord**. Lumen Accord also runs clinics that offer "heart tuning":
a short, legal treatment that it says makes Pokemon calmer and stronger in
battle. Tuned Pokemon do well. Some of them have a faint dimness that only
a few people can see.

Meanwhile the sea around the ruins of Cipher's island has turned strange.
Wild Pokemon at the coastal Poke Spots come ashore in a **feral Shadow**
state, with no human hand involved. Something left behind in the drowned
labs is leaking.

* **The new antagonist: Lumen Accord.** Its director, **Dr. Seren Hale**
  (original), was a junior researcher on Cipher's later project and was
  never charged. Her belief: the Shadow process is only dangerous when it
  is total and permanent, and a **partial, reversible** closing of the
  heart, a "Shade", is a tool like any other medicine. She is half right.
  That is what makes her interesting.
* **The hidden threat: the Undertow.** A hard-line Cipher remnant uses the
  Accord's clinics as cover. It is led by **Corvane** (original), once a
  bodyguard to Cipher's founder. It is salvaging the drowned labs to rebuild
  the permanent process from the leaking residue and the Accord's tuning
  data.
* **Consistent with Cipher's history**: a front organisation run by a
  respected public face (the Colosseum pattern), and a hidden founder
  loyalist pulling strings (the XD pattern), with no reversal of either
  game's ending. The canon leaders stay in custody. They appear at most in
  a prison-visit scene with original lines, by player choice.

### Protagonist

Original: **Tamsin "Tam" Reyes** (name and gender chosen at
NEW GAME). Tam is an eighteen-year-old trainee "heart-walker" in the
research lab's new Purification Outreach programme, which sends young
trainers to Orre's towns to check on purified Pokemon. Tam's partner
Pokemon comes from the outreach programme's rehabilitated Pokemon (chosen
from three purified Pokemon at the start, each a former Shadow from either
earlier game, by species only).

### Returning characters (original lines, established roles)

| Character | Role in the sequel |
|---|---|
| **XD's hero** (older, now a lab researcher) | Mentor at the lab. He hands Tam the new snag device and later fights beside Tam in a tag battle. |
| **XD's lab director** | Runs Purification Outreach; publicly defends the Accord at first. |
| **Colosseum's hero and his partner** | Seen late, as wanderers who still track Shadow Pokemon. Optional post-game encounter and a double battle. |
| **The flamboyant ex-Cipher admin** (recurring comic rival in both games) | A reformed music promoter now. Comic relief; he helps by mistake. |
| **The Agate elders and the Relic Stone** | Lore keepers; the Relic Stone has a role in the finale. |
| **Pyrite's rescue network** | Ally network for the Undertow chapters. |

### Themes

* **Who owns a heart?** Consent, medicine and sport. The Accord's tuned
  Pokemon are loved by their trainers. The player has to decide what to do
  about trainers who chose tuning without fully understanding it.
* **Legacy**: the children of Cipher's staff, and the people the old heroes
  saved, are now adults.
* **Repair over revenge**: the finale is a purification, not a destruction.

---

## 4. The world

### 4.1 Sources

| Source | Used for |
|---|---|
| **XD disc** (player's own) | Orre's towns as they look in year 5: the research lab, the port city, the updated Phenac / Pyrite / Agate, the Poke Spots, the outskirts of the island fortress, XD's world map art, XD's added models and music. |
| **Colosseum disc** (player's own) | Rooms XD never revisits or changes (The Under's depths, Colosseum's lab, the Snagem hideout layout), the original models, menus, battle stages and music. |
| **COLOSSEUM+ areas** (mod, original) | Rustgate Mine, Sable Flats, Saltwind Cove, Watchtower Mesa, the rail depot, reused with a "year 8" pass. |
| **New** (sequel pack, original) | The regions in 4.3, the Accord's buildings, new props, new characters' models. |

"Year 8" passes are edits stored as references plus changes: props
moved, added or hidden, new signs and lights, a material tint (for
example a new paint colour on Phenac's stadium). The disc geometry itself
is never copied.

### 4.2 Remixed Orre (existing places, year 8)

| Place | Base | Year-8 change |
|---|---|---|
| The research lab | XD | Outreach wing (new interior). Tam's home base. |
| The port city | XD | The Accord's waterfront clinic; ferry to the new isles. |
| Phenac | XD (Colosseum fallback) | Prime Circuit finals venue; Accord billboards. |
| Pyrite | XD / Colosseum | The rescue network's hideout; The Under reopened as a market. |
| The Under | Colosseum | Flooded lower levels connect to the Undertow's salvage tunnels. |
| Agate + Relic Stone | XD | The finale's purification. |
| Mt. Battle | XD | Prime Circuit qualifiers. |
| Realgam Tower | XD | Abandoned, then reopened as the Accord's arena. |
| Poke Spots | XD | Feral Shadow encounters at the coastal spots. |
| Snagem hideout | Colosseum / XD | Ruins; one optional chapter. |
| Outskirt Stand | both | Now a rest-stop town with a Prime Circuit kiosk. |

### 4.3 New regions (original)

| Region | Content | Size |
|---|---|---|
| **The Drowned Shelf** | Shallow reef and the wrecked lab platforms off the fortress island. Diving segments (a submarine-ride event room in the train-ride style). Undertow base. | 8-12 rooms |
| **Highmesa** | A plateau north of Agate with an observatory and a nomad trainers' camp. Wind and Rock species. Relic lore. | 6-8 rooms |
| **Ferrous Badlands** | An eastern mining frontier past Pyrite, with an Accord clinic town (**Lantern Rock**) and its company houses. Mid-game hub. | 10-14 rooms |
| **The Salt Isles** | A ferry-linked chain of three small islands (a fishing hamlet, a lighthouse, a reserve for purified Pokemon). Late-game and post-game. | 8-10 rooms |
| **Lumen Spire** | The Accord headquarters, a modern tower (new assets, Realgam-style kit). Final dungeon. | 8-10 rooms |

### 4.4 World map plan

* One world map screen made from the disc's world-map art pieces (both
  discs' menu atlases by reference), with **new map geometry drawn as an
  original vector layer** on top. That layer holds the new regions' shapes
  and the ferry line.
* Travel keeps Orre's identity: the motorbike journey (`World34`'s
  journey-clip system) on land, a ferry event room for the isles, a
  submarine ride for the Drowned Shelf.
* About 22 destinations (Orre's existing ~14 plus the new regions and
  isles), each unlocked by a story flag in the sequel's own flag space.

---

## 5. Gameplay

### 5.1 The Shadow mechanic, evolved

| State | Origin | Look | Battle | How to free |
|---|---|---|---|---|
| **Shade** (new) | the Accord's legal tuning | faint dim aura; visible only with the outreach scanner | +stat boosts, one "Shade move" (weaker than a Shadow move); no Hyper Mode | **cannot be snagged**: it belongs to its trainer. Freed by **persuasion battles** (beat the trainer, then a dialogue choice) or at the trainer's request, at an Outreach clinic. |
| **Shadow** | Undertow / salvaged process | classic aura | Shadow moves, Hyper Mode, Reverse Mode | Snag + purify (as in the original games) |
| **Feral Shadow** (new) | the leak from the drowned labs | aura with sea-glass colours | wild battles; erratic moves; self-damage | Snag (it has no trainer), then purify; leaving it lets the leak spread |
| **Deep Shadow** (finale, new) | the Undertow's rebuilt permanent process | black-gold aura | heart gauge locked | Only the Relic Stone plus a team of purified Pokemon (finale mechanic) |

**The ethical rule**: the snag device refuses any Pokemon with a trainer
unless it is a full Shadow (as in both games). The Shade state introduces
"you can't just take it", which is the story's main tension.

### 5.2 Snag and purification

* **Snag Tether** (the lab's third device): the same throw, with a
  "tether" mini-timing on throw. Good timing raises the catch odds. It has
  an accessibility option to switch the timing off.
* **Purification**: the Relic Stone (Colosseum), the purification chamber
  (XD's tempo-based method, re-implemented from the XD import's rules where
  read, else original rules), plus an original **Heart Garden** at the
  Salt Isles reserve (a walk-with-them field mechanic: purified Pokemon
  walk beside Tam using their .pkx walk motions).
* **Missed snags**: the Undertow recovers them (the COLOSSEUM+ re-snag
  pattern), so no Shadow Pokemon is lost for good.

### 5.3 New battle modes

* **Prime Circuit**: league tournaments in every town. Brackets, rules
  (level caps, no duplicates) and bans picked per cup. Uses both discs'
  stages.
* **Tag Colosseum**: co-op doubles, Tam plus an ally (the story uses it
  against bosses). Online, two players take one side each.
* **Feral Surge**: a co-op encounter against one large Feral Shadow with
  phases (two to four players online, each with one Pokemon in a 2v1
  double layout). This needs a new battle layout. Its scope is limited so
  the existing double-battle scene can carry it.
* **Strategy Trials**: puzzle battles with a fixed team and a goal (an
  original mode in the spirit of XD's puzzle modes; no reuse of its data).

### 5.4 Online

* **Hub worlds**: the sequel's towns as hub worlds (the Colosseum online
  layer's presence, MY LOOK, chat, quick chat, emotes).
* **Link battles and trades** with the sequel, COLOSSEUM+, Colosseum, XD
  (once its port or importer covers party data) and the Gen 3 ports.
  `ColoMonCodec` and `CompatRules` grow the new states. Shade and Deep
  Shadow are never tradeable; Feral and Shadow follow the existing Shadow
  trade ban.
* **Carry-over**: a one-time "letter from Orre" import of up to six
  Pokemon from a COLOSSEUM+ / Colosseum save, with no Shadow ones (lore:
  old friends sending help).

### 5.5 Remaster graphics

The sequel runs on the port's graphics stack: `GfxSettings` presets,
next-gen lighting, SSR / SSAO, texture enhancement (built-in network or the
user's external tool, local only). New original assets ship at remaster
resolution with PBR maps, so they sit well next to enhanced disc textures.
Widescreen UI and per-area grading follow the remaster direction already
set for the port.

---

## 6. Technical plan

### 6.1 The XD importer

**Shared with Colosseum** (same engine family, HAL's sysdolphin library;
reuse means generalising the module, not copying it):

| Piece | Colosseum module | Reuse |
|---|---|---|
| Disc containers, FST, identity | `DiscImage`, `GcDisc`, `GcJunk`, `DiscIdentity` | as is (+ XD's game id and FST hash in `GameVersion`) |
| Archives + compression | `Fsys`, `Lzss` (already written as "Colosseum / XD") | as is; check the archive type ids |
| Models, scenes, skinning | `HalDat`, `HsdScene`, `Skin39`, `HsdScl`, `HsdEffector`, `CmdlFormat` | mostly as is; same HSD JObj / DObj / PObj family. The models audit must run over XD's models. |
| Animations | `HsdAnim`, `CanmFormat` | as is (expected) |
| Textures | `GxTexture`, `TexCodec`, the texture-enhance store | as is |
| Collision | `CcdCollision` | expected similar; verify the slot classes |
| Audio | `MusyX*`, `SongImport`, `SoundImport` | expected same MusyX; table locators must be re-found |
| Particles / move gfx | `Ps35`, `WzxFormat`, `Wzx33Import` | expected similar; XD has more moves (Shadow moves) |
| Messages | `MsgTable` | similar format; verify the control codes |
| REL modules | `RelModule` | as is |

**Different in XD** (all **unverified**; round 1 of the XD importer
surveys them, as Colosseum's round 1 did):

* **Every DOL address**: the port finds Colosseum's tables mostly by **code
  shape**, and those finders are partly portable, but every location must
  be re-found and checked against XD's DOL. This is the bulk of the work.
* **.pkx header** is longer in XD (already noted in `FORMATS.md`). Its
  motion table position and size class need reading.
* **common_rel tables**: species, moves, trainers, Shadow data (XD's Shadow
  rows carry more fields, such as the purification chamber's values),
  items, the gift table, Poke Spot tables. Row sizes differ.
* **Scripts**: XD's script format is better documented by the community
  than Colosseum's, but its **native calls are class-based** rather than
  numbered natives. The sequel does **not** need to run XD's story
  scripts, only to place NPCs and doors from room data. So a script VM for
  XD is optional (needed only for an "XD port", which is a separate
  question).
* **New systems** with no Colosseum counterpart: the purification chamber,
  Poke Spots and snacks, XD's puzzle battle mode, its world map and its
  different menus.
* Region: only the USA XD disc at first (as with Colosseum).

**Effort**:
* Assets (rooms, models, animations, textures, audio, collision, room
  NPC / door data): **8-12 rounds**.
* Data tables (species, moves, trainers, Shadow rows, items, Poke Spots):
  **4-6 rounds**.
* A full **XD port** (its story playable) is **not** part of this plan.
  It would be a separate series of roughly 30-45 rounds, reusing the
  Colosseum port's runtime.

**Packaging of the importer**: XD gets its own `GameVersion` entry (engine
`colosseum`, console `gc`, `importable = true`). It starts as an **asset
import**: the card can say "assets for mods" until a playable XD exists.
It has its own cache prefix (`xd/`) and the same no-data, read-in-place
rules.

### 6.2 Content pipeline

The same pipeline as COLOSSEUM+ (`COLOSSEUM_PLUS.md` 7.2), extended:

* **Editor**: the Colosseum room mode must also open XD rooms (the
  importer's output has the same cache shapes). "Year 8 passes" are stored
  as edit layers on referenced rooms.
* **Scripting**: ColoScript (Lua over the native implementations) with
  sequel-only natives: Shade state, Feral encounters, Snag Tether timing,
  Heart Garden walk.
* **Dialogue**: original text files per area with a style guide (no lines
  from either game; consistent voices for returning characters). Speaker
  names and portraits come from disc models by reference.
* **Cutscenes**: the editor's timeline (camera keys, actor moves, motions,
  fades, music cues, the disc's `EventCamera` playback for any reused
  camera). Optional: script-authored cutscenes for small scenes.
* **New models**: glTF to `.cmdl` (rigged characters, props). New
  **Pokemon** models are not needed, since both discs model the Gen 3 dex.
  New character models may use disc skeletons by reference (retargeting
  is a stretch goal; risky).
* **Animations**: new character clips in glTF. Re-use disc clips by
  reference where the skeleton matches.
* **Music**: disc songs by reference, plus optional original tracks (OGG)
  in the pack.

### 6.3 Save data

* The sequel's own save (`orre_afterglow/<slot>/`): field state, party,
  PC, flags (its own namespace), Shade / Feral data per Pokemon, outreach
  log.
* Pokemon records extend `ColoMonCodec`'s shape (Shadow id, heart,
  purified, stored EXP) with the Shade level and origin game.
* Carry-over import (5.4) reads a COLOSSEUM+ / Colosseum port save, never
  a memory-card file at first. GCI import is a later option.

### 6.4 How it ships

* A content mod / data pack, `mods/ORRE_AFTERGLOW/`, with only original
  files: rooms (edit layers and new geometry), scripts, text, models,
  textures, music, data rows.
* The manifest's **cache dependency** (proposed in COLOSSEUM+ 7.3):
  `requires_game_cache = [{ game = "colosseum", min_cache = N },
  { game = "xd", min_cache = M }]`. The launcher shows the sequel as its
  own card once both caches are present, and explains what is missing
  otherwise.
* The exporter's hash validator refuses any file that matches a cached
  asset from either disc.
* **Colosseum-only mode** (optional, a decision for the user): a reduced
  sequel that swaps XD rooms for Colosseum or new ones. That is
  significant extra map work.

---

## 7. Phased roadmap

| Phase | Builds | Depends on | Rounds (agents) |
|---|---|---|---|
| **S0 Foundations** | Colosseum story to credits; COLOSSEUM+ P1 (mod registries), P2 (ColoScript), P4 (room editor) | port + COLOSSEUM+ | shared with COLOSSEUM+ (~10-15) |
| **S1 XD importer: assets** | identity, archives, rooms, models (+ models audit on XD), animations, textures, audio, collision, room NPC / door data; viewer | S0 not needed (can start now, in parallel) | 8-12 (1 agent) |
| **S2 XD importer: data** | species / moves / items / trainers / Shadow rows / Poke Spot tables; music rows | S1 | 4-6 (1 agent) |
| **S3 Sequel systems** | Shade / Feral / Deep Shadow states, Snag Tether, purification chamber rules, Heart Garden, wild (Feral) battles, Tag Colosseum, carry-over | S0, S2 | 6-10 |
| **S4 World** | year-8 passes over ~30 disc rooms; 5 new regions (~40-55 rooms); world map; ferry / submarine rides | S0 editor, S1 | 12-18 (2 agents) |
| **S5 Story** | chapters, cutscenes, dialogue, trainers, boss design, balance | S3, S4 | 10-14 |
| **S6 Modes + online** | Prime Circuit, Feral Surge, Strategy Trials; hub worlds; link with Colosseum / COLOSSEUM+ / Gen 3 (XD once it has party data) | S3, port online layer | 4-6 |
| **S7 Polish** | performance (phones), pad / keyboard / touch parity, remaster pass on new assets, playtesting | all | 4-6 |
| **Total** | | | **~50-75 rounds** (S1-S2 can run beside COLOSSEUM+ work) |

**Dependencies on the port's remaining work**: the end of the Colosseum
story and its post-game; trainer and NPC motions plus move graphics
(standing requests); the battle-mode field table; the mod API (PLAN
Phase 7) and the editor (Phase 6); phone performance measured on a real
device (never done so far).

---

## 8. Risks

* **XD importer scope creep.** The temptation is a full XD port.
  Mitigation: an asset + data importer first, with "XD port" as a separate
  decision.
* **DOL table hunting.** Every XD table location must be found again.
  Mitigation: reuse the Colosseum code-shape finders; budget a survey
  round.
* **The editor is on the critical path** for both projects. Mitigation:
  build it once (COLOSSEUM+ P4) for both discs.
* **Two discs required.** This narrows the audience. Mitigation: the
  optional Colosseum-only mode, or ship the sequel in two parts.
* **Narrative drift** with canon characters. Mitigation: a style bible,
  canon characters in supporting roles only, no reversals of either
  ending.
* **Balance and mechanic risk**: Shade vs Shadow could confuse players.
  Mitigation: a scanner UI, a tutorial chapter, distinct colours.
* **New battle layouts** (Feral Surge) stretch the double-battle scene.
  Mitigation: keep it 2v1 in the double layout first.
* **Asset licensing and the no-data rule**: authors could export
  disc-derived geometry or text. Mitigation: the hash validator, review,
  docs.
* **Phones**: large new outdoor regions may break the draw-call and
  memory budgets. Mitigation: LOD and merging at export, a LOW preset
  check.
* **Size of the effort** (50-75 rounds). Mitigation: playable vertical
  slice first: one new region plus one chapter after S1-S3.

---

## 9. Decisions needed from the user

1. **Working title**: keep *Orre: Afterglow* or choose another.
2. **Time gap**: three years after XD (proposed), or a different gap?
3. **Disc requirement**: require both discs (proposed), or also build a
   Colosseum-only mode?
4. **XD scope**: asset + data importer only (proposed), or start a full XD
   port as its own series?
5. **Canon characters**: supporting roles with original lines (proposed),
   or new characters only?
6. **Antagonist shape**: the Lumen Accord / Undertow pair (proposed), or a
   simpler single Cipher remnant?
7. **Shade mechanic**: include the non-snaggable "Shade" state and
   persuasion battles (proposed), or keep classic Shadow / snag only?
8. **Wild battles**: Feral Shadows at Poke Spots (proposed), or none?
9. **Online co-op**: build Feral Surge (2-4 players), or only link
   battles / trades?
10. **Agent allocation**: when to start S1 (it can start now as one agent
    beside the Colosseum rounds) and how many agents for S4-S5.
11. **Carry-over**: allow importing Pokemon from Colosseum / COLOSSEUM+
    saves?
12. **Original music**: allow new tracks, or disc songs only?
