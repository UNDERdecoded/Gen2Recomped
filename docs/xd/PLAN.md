# Pokemon XD: Gale of Darkness - native port plan

XD is the second Genius Sonority Pokemon game on the GameCube, on the engine
Colosseum runs on (a newer revision, two years later). The port is built the
way the Colosseum port is (`docs/colosseum/PLAN.md`): the player's own disc
is read at import time, nothing from it is in the repo, and the game runs on
the port's own runtime. XD **reuses the Colosseum code**: shared modules
where a format is the same, thin XD adapters where it changed - never a fork
of a big file. The format survey is `docs/xd/FORMATS.md`.

## Hard rules (as Colosseum)

* All game data comes from the user's disc at import / run time. Nothing from
  the disc in the repo: no data, dumps, tables, hashes, screenshots, links.
  Tests run on invented bytes (`tests/xd_round1_test.lua`).
* Original code only; external documentation is treated as data and checked
  against the disc.
* Shared files get single tagged lines (`-- xd1`, `-- xd2`, ...); new work
  goes in `src/xd/`.
* Pad, keyboard and touch on every shipped platform (desktop, Android, iOS,
  Switch-class GLES: the Colosseum GfxCaps / TexCaps paths apply unchanged).
* One importer at a time (scratch_claude/colosseum/IMPORT_LOCK).

## Round 1 (2026-12-18): what exists

| Piece | File | What it does |
|---|---|---|
| registry | `src/core/GameVersion.lua` (`-- xd1`) | `xd`: engine `xd`, console `gc`, series `pokemon`, game code GXXE, cache prefix `xd/`, `disc = true`, ORDER after Colosseum, `GameVersion.isXd`; no hash stored (a nil hash matches no version) |
| launcher | `src/xd/XdLauncher.lua` + `-- xd1` lines in RomImporter, ColosseumLauncher, LauncherSidebar, LauncherArt, RomRevisions, LauncherHubScreen | GameCube > Pokemon lists Colosseum and XD; art / description scraping (Nintendo_-_GameCube, the Wikipedia page); IMPORT DISC (desktop dialog, imports/ inbox, Android / iOS picker through `picked_rom.gb`, dropped files); the import runs in the worker with progress; readiness = the cache stamp (`xd-cache:xd:v<cacheVersion>` marker) |
| import | `src/xd/XdImport.lua` (inherits `ColosseumImport`) | rooms, objects, characters, POKeMON (.pkx adapter), textures, collision, every message table, every TCOD script (stored + summarised), the field character table; ~60 s on desktop, 356 MB cache; `cacheVersion` 1 |
| formats | `src/xd/XdFormats.lua` | .pkx header, TCOD sections, the 0x34-byte character rows, DECK sections |
| runtime | `src/xd/XdRuntime.lua`, `src/xd/XdApp.lua`, `main.lua` (`-- xd1`) | Play boots the Colosseum runtime host with the XD module: the Colosseum field opens the Pokemon HQ Lab (`M5_labo_1F`) with Michael (the index's player row = the character the title archive shows), collision, free camera, idle / walk / run; the viewer (V) browses every room / POKeMON / trainer / model. XD's run files go to `xd_save/` (COLOSSEUM+'s path map), never over a Colosseum save |
| viewer title | `src/colosseum/ui/Viewer.lua` (`-- xd1`) | says POKEMON XD on an XD cache |

Not in round 1: scripts do not run (no NPCs, no doors, no text boxes in
the field), no title / front end, no sound, no battles.

## Round 2 (2026-12-19): scripts, floors, the start

| Piece | File | What it does |
|---|---|---|
| script code | `src/xd/XdScriptCode.lua` | TCOD parts (CODE words, FTBL, GVAR, STRG, VECT, GIRI, ARRY), the word layout (u8 op, u8 sub, u16 param), lengths, the census |
| script VM | `src/xd/XdScriptVM.lua` | start.dol 0x8023B900's interpreter: typed stack, frames, call / return, jumps, operators, variable levels 0-3, natives by (class, function), threads, BLOCK, runaway cap |
| field host | `src/xd/XdField.lua` | the natives the setup / talk / floor change use; runs a room's `preprocess`, a character's talk up to its first message, the opening event's floor change |
| floors | `src/xd/XdFloors.lua` | the floor table (common_rel slot 0x804E8A34), the room RELs' prolog tables (characters, entry points, boxes), room id <-> archive by the REL's own stores, the door table |
| import | `src/xd/XdImport.lua` | `cacheVersion` 2 (3: motion slots): each room's `rec.field` in the Colosseum field's shape (rid, entries, characters + first messages + hidden rows, links from the interaction table, text), the common text, `index.xdStart` (the new game's first room) |
| start | `src/xd/XdApp.lua`, `src/colosseum/field/FieldApp.lua` (`-- xd2`) | Play opens index.xdStart (the Pokemon HQ Lab 2F, entry 1) |
| hidden rows | `src/colosseum/field/Field.lua` (`-- xd2`) | an XD row hidden at the load is not placed |

What runs: the HQ Lab's characters stand where the REL + setup put them,
A shows a character's first message in the Colosseum text box, the HQ
Lab's warps / lift / exits lead between 2F, 1F, B1 and outside (the
Colosseum field's links), doors through the Colosseum door props.

Motion slots from start.dol: idle / walk / run = clips 10 / 3 / 5 (**wrong, fixed in round 3**: those are the move code's request ids; the clips are 3 / 5 / 8 by start.dol's motion names) (round 1's
idle clip 0 is the bind pose: Michael and the NPCs stood in a T-pose);
`cacheVersion` 3.

Not done in round 2: the title screen (the
title archive is a 3D scene `title_start_bg` + Michael + `title_camera` and a
0x30 logo set - needs the camera DAT and the 0x30 reader), the scripts' main
loops / scenes (only setup, talk, floor change run), flags / values (a new
game's zeros).

## Round 3 (2026-12-19): the title, the scripts run live, the opening's first beats

| Piece | File | What it does |
|---|---|---|
| title | `src/xd/XdTitle.lua`, `src/xd/XdPic30.lua`, `src/xd/XdApp.lua` | Play opens XD's title: the title archive's 3D backdrop (`title_start_bg`, its first clip looping) through the Colosseum model path, the archive's camera DAT (`EventCamera`), the logo from the 0x30 picture set (21 pictures decoded: 8 x 4 tiled C8 + RGB5A3 palettes), PRESS START, then NEW GAME / CONTINUE (stand-in labels; CONTINUE when `xd_save/xd_state.lua` exists) -> the field |
| import | `src/xd/XdImport.lua` (`cacheVersion` 4) | the title's camera + 0x30 sets (`data/generated/xd_title.lua`, `xd_title/*.p30`), the clip slots idle / walk / run = **3 / 5 / 8**, REL-less floors matched by their GIRI group, each floor's door-table rows |
| scripts in the field | `src/xd/XdFieldScripts.lua`, `src/colosseum/field/Field.lua` (`-- xd3`, two lines) | the XD cache gets XdFieldScripts in place of FieldScripts: `preprocess` at the floor load, `hero_main` as a thread for as long as the room is up, the talk functions (A at a character) and interaction-row functions run to their end; messages / YES / NO / menus in the Colosseum text box, flags + values, item-less scenes: walks, turns, clips, the script camera, fades, the floor change; battles are stand-ins (counted as won) |
| game state | `src/xd/XdState.lua` | XD's flags / values / the player's name / the spot, saved in `xd_save/xd_state.lua` (never a Colosseum save); NEW GAME starts empty |
| name | `XdState.playerName` | the name entry's default from the disc's own name list (the first of its three names), until a typed name exists (no XD name entry screen yet) |
| doors | `src/xd/XdDoors.lua` | the door table's rows of a floor name its door props (set k + 1 of the room model); door links pair with those; a door whose flag is clear stays shut |

The opening that plays (new game, HQ Lab 2F): the battle-sim's end scene
(`virtual_end`: the operator's lines, the script camera, the fade, Michael
placed and turned), the story value set by walking out of the sim room,
every 2F character's talk run whole (branches by the story value and
flags). Harness: `scratch_claude/xd/xd3` (`run_app.ps1 -Steps r3`).

Not done in round 3: the 0x30 sets' node / key blocks (the logo's real
layout + animation), XD's own top menu and name entry screen, battles, the
P*DA, items (no give native met in the first beats yet), sound, speaker names
(`\1Y`), the world map screen beyond the Colosseum list stand-in, the HQ Lab
B1 hatch (its trigger 9 is a plain warp + an empty `under_door` function: the
hatch is shut by collision until a later story scene).

## Round 4 (2026-12-19): the title's own animation and menu, the name entry, battles, the world map

| Piece | File | What it does |
|---|---|---|
| 0x30 sets | `src/xd/XdSwf30.lua`, `src/xd/XdSwfDraw.lua` | the sets are a Flash-like TAG STREAM (FORMATS.md): pictures, shapes (outlines + clipped picture / solid / gradient fills), places with matrices and colour transforms, frames, labels, sprites; a player draws any frame (picture fills as textured meshes through the fill matrix, edge pixels clamped) |
| title | `src/xd/XdTitle.lua` | the logo's real layout and animation from `title_start_00`'s timeline, driven by its labels (start -> end, end held with PRESS START's blink and the glint sprite, end -> back_play = START, back_play -> the end = B); the backdrop's material clip plays (its clouds' colour); XD's TOP MENU: NEW GAME / CONTINUE / VS MODE + OPTIONS / EXIT with the help line, frames / outlines from `uv_ttl_select_00`, labels and help lines from the title's messages; NEW GAME asks the game's question with the cursor on NO; VS MODE / OPTIONS say they are not ported |
| GTX | `src/xd/XdGtx.lua` | XD's paletted (C8 / C4) menu textures |
| name entry | `src/xd/XdName.lua`, `src/xd/XdApp.lua` (`-- xd4`) | XD's own screen (seen on the running game): Michael's model at the left, the name question, the keyboard's two pages of six rows from the name entry's messages, BACK / DONE, the 7-letter box, "Is ... OK?" + YES / NO; empty = the disc's first default; the name goes to the new game's state |
| import | `src/xd/XdBattleImport.lua`, `src/xd/XdUiImport.lua`, `src/xd/XdImport.lua` (`-- xd4`), `cacheVersion` 6 | the decks (DTNR / DPKM / DTAI / DSTR / DDPK), the battle table, species / moves / type chart from common_rel, the species and trainer battle-model rows and the new game's POKeMON from start.dol, XD's .pkx motion rows; the title / name entry / world map / P*DA archives' 2D files as read |
| battles | `src/xd/XdBattle.lua`, `src/xd/XdFieldScripts.lua` (`-- xd4`) | 42.16 / 42.17 run the battle on the Colosseum battle engine (BattleApp + BattleRules) with XD's data: the battle row's decks (the sim's `_p` team for the player in sim battles, else the party: the new game's POKeMON from start.dol), XD's species / moves / chart / models / motions, XD's fight lines (Colosseum's line ids mapped by text), the room's `_bf` stage; a plain HUD (HP boxes, the line, the commands); 42.18 = 2 won / 3 lost; the opening's battle sim plays and returns to the script |
| world map | `src/xd/XdWorldMap.lua`, `XdFieldScripts` (`-- xd4`) | the map links open XD's map screen: `w_map` turning, the destinations from `worldmap_menu_rel`'s story lists (names = their descriptions' first lines), the place pictures, the description; travel = the area's out room |
| scripts | `XdFieldScripts` | 35.73 mode 16 = a narration box (round 3 read it as a menu); 38.24 a door's floor change; the areas entered are kept (`XdState.visited`) |

What plays (new game, real app, SPEED 1 judged): the title's animated logo ->
PRESS START -> the top menu -> NEW GAME -> YES -> the name entry -> the HQ
Lab's battle sim (a real battle) -> the operator's lines -> every 2F / 1F talk
(Krane's P*DA line) -> the lift -> outside -> the world
map -> the port (its out room, its people's talks).

Not done in round 4: the speaker names (`\1Y`: the name lookup is not found
- a 288-row table in common_rel 0x7E8 pairs u16 ids with the 6000+ name ids,
but what the characters' rows index it by is not read), the P*DA beat itself
(the apartment's door: the interaction row -> `apart_door_open` -> 38.24 is
modelled; the room's P*DA scene needs flags whose setters are not traced), XD's
battle windows / camera / intro, the trainer battles by sight (battle 216's
trainer is in M5 but no script starts it: the trainer rows' battle start is
not read), sound, the world map's markers / unlock rule / scooter trip.

## Round 5 (2026-12-19): speaker names, music, doors, XD's battle windows, Shadow POKeMON

| Piece | File | What it does |
|---|---|---|
| import | `src/xd/Xd5Import.lua`, `XdImport` / `XdUiImport` / `init` (`-- xd5`), `cacheVersion` 7 | the name table, the sound table, the music streams (I_SF kept as read: `xd_music5/*.isf`, ~190 MB), the door rows (slot 0x804E890C), the title song's sound id from start.dol's code, fight_common's 2D files |
| speaker names | `XdFieldScripts` (`speakerName`, `learnName`), `XdState.known`, `field/FieldNames.lua` (`-- xd5`, one line) | `\1Y` = the speaker's name from the room REL row's name row (+0x08) when its "known" value is set (start.dol's message box 0x802A3258), else no name; the player's own lines carry the player's name; a trainer's name becomes known when battled (0x801F8DDC) |
| music | `src/xd/XdMusic.lua`, `XdApp` (`hookMusic`), `XdFieldScripts` (47.16 / 47.18, battles) | the I_SF stream decoder (DSP-ADPCM, block interleave, loop) into a love QueueableSource: the title's song, the rooms' songs (47.16 / 47.18 by sound id), each battle's row song, the room's song back after it |
| doors | `XdFieldScripts` (`doorControl`, `doorRowsOf`, `doorWalkIn`) | 38.24 is the DOOR control (start.dol 0x80121ED8), not a floor change: round 4's reading set `floorAsked` in M5_out's preprocess and every later floor change of that room was dropped (why the apartment door led nowhere); the slot's door rows (216) lock / open the room's doors; walking at an open table door's warp plane goes in |
| trainer battles | `XdFieldScripts` (35.73 mode 6) | a trainer's line then its battle (0x801C4C9C); XD has no sight code: the battle start 0x801C7F40 has two callers (42.16 and this mode) - trainers spot Michael in the rooms' loops (35.25 rectangles) |
| battles | `src/xd/XdBattleHud.lua`, `XdBattle` (`-- xd5`) | XD's battle windows from fight_common's pictures (HP boxes grey / magenta / purple, the HP gauge, the type labels by the moves, the speech-bubble line and command windows; layout RECONSTRUCTED); Shadow POKeMON linked through the Shadow deck's rows (their level, Shadow moves first, heart gauge, catch rate for the Snag); Gateon's 217 (ZOOK) and 218 (BERK) played |
| title | `XdTitle` (`-- xd5`) | the sky's layers read (a purple nebula cylinder + two grey cloud cylinders, their PE blends); the first cloud layer gets its SCREEN blend - the purple tint is **not fixed**: the nebula draws purple alone and in some frames, black at PRESS START (cause not settled: its animation / cull, FORMATS.md) |

Not done in round 5: the title's purple tint (above), XD's P*DA screen and the end of the beat (it plays up to
the apartment: the lab 2F scene `search_mana` (story value 20, Krane's "I left a
P*DA in your room"), the apartment door, `in_heroroom` (x -114..-94, z -35..-25:
"There's something on the desk!", flag 1757); `get_pda`'s flags 1009 / 1660 are
not reached - its thread waits on natives not modelled), the outdoor areas' songs (M5_out / M6_out play only an ambience in
their scripts: the floor-load song table is not found), most Story trainers'
Shadow link (4 Story POKeMON rows are named by the Shadow deck; the rest of the
link is not read), Hyper / Reverse Mode for the player's Shadow POKeMON (no heart
data adapter yet), the battle camera / intro.

## Round 6 (2026-12-19): the P*DA, the floor songs, the story from the P*DA to the port, the Shadow link, the title's purple

| Piece | File | What it does |
|---|---|---|
| import | `src/xd/Xd6Import.lua`, `XdImport` / `init` (`-- xd6`), `cacheVersion` 8 | the floor-song rows (slot 0x804E88FC), the e-mail rows (common's `mail` REL, by shape), XD's item table (common_rel, Colosseum's layout) -> `xd_r6.lua` |
| field | `src/xd/Xd6Field.lua` (installed by XdFieldScripts' last line `-- xd6`) | a lost battle heals the party (RECONSTRUCTED whiteout); the FLOOR'S SONG (start.dol 0x8012AAF4: the first row of the room whose condition is set); the pickup's natives 33.50 / 33.44 / 33.54 / 33.56 / 35.75, the e-mail natives 49.16 / 49.18 / 49.20, the items 43.26 / 43.27, the arrays 7.16 / 7.17, 35.27 (the move entering a rectangle: RECONSTRUCTED as "entered since the last test"); the BAG ADAPTER (`scripts.shop`: XdState's bag / party and XD's item table for Battle19's ball path and the field menu's POKeMON / ITEMS pages); the records (XdState.met, .snags); P / the field menu's P*DA entry open the P*DA; an XD floor keeps the round-5 walk-into rule (Colosseum's crossing test, Cross69, never fired on the HQ Lab's exits) |
| P*DA | `src/xd/XdPda.lua` | XD's P*DA screen over the field: the device (pda_model's moving model), the card (portrait from uv_pda_top_00, name, ID, money, coupons, play time), Mailbox (the received e-mail, newest first, NEW marks, the body with the player's name), Shadow Monitor (each Shadow POKeMON met: snagged / spotted, where), Strategy Memo (every species met); layout RECONSTRUCTED |
| battles | `src/xd/XdBattle.lua` (`-- xd6`) | the SHADOW LINK by the trainer row's mask (DTNR +0x04, bit k = slot k; the slot value names the DDPK row): 168 Story slots instead of round 5's 4 wrong ones; the player's name in the Colosseum lines (code 0x13 "WES") |
| world map | `src/xd/XdWorldMap.lua` (`-- xd6`) | slot 2 = KAMINKO'S HOUSE = S3, slot 8 = the CIPHER LAB = D1; places open with the story's unlock VALUES (1000 KAMINKO'S, 997 GATEON, 1002 MT. BATTLE, 999 the OUTSKIRT STAND; the value -> slot table in start.dol not read); the stage lists x 10 = the story value |
| title | `src/xd/XdTitle.lua` (`-- xd6`) | the PURPLE: TexAlpha's load-time "replace" mark on the first cloud layer cleared (it replaced the nebula under it) |

What plays (real app; the r6 kit's tours, `scratch_claude/xd/xd6/app/tour6.lua`): the
title with its purple nebula; new game -> the opening -> the lab -> the apartment ->
the desk narration (look_pda's camera) -> the sparkle -> the two P*DA lines -> Krane's e-mail in XD's P*DA screen (Mailbox, Shadow Monitor, Strategy Memo) ->
P / the field menu (POKeMON / ITEMS on XD's party and bag) -> ADON upstairs (story 30,
KAMINKO'S HOUSE opens on the map) -> the map -> KAMINKO's yard (its own song) ->
CHOBIN's battle (story 40, his plain SUNKERN) -> the lab tour (50) -> JOVI joins (60, a
harness aid: her talk function is set at run time) -> home: LILYA (70), the lab 2F (80),
the SNAG MACHINE's case (90, the A-press row run directly by the kit: the press geometry
not reached by the driver), NAPS' Shadow TEDDIURSA (100, battle 224; a POKe BALL try from
the bag did not throw), 110, 120 (request_parts: value 997), the memo (130) -> the map now
offers GATEON PORT -> ZOOK and his Shadow ZANGOOSE (battle 217) -> 140 .. 180 at the port.
Checkpoints: `xd_save/ckpt_r6_*.lua` (and the kit's ckpt/): apart (before the pickup), pda,
story40, story50, story80, story100, story130, story140, story180.

Not done in round 6: Reverse Mode (found: FORMATS.md "Round 6: Reverse Mode"), the
purification counters, XD's battle camera and trainer intro (the Colosseum ones still
run), the world map's own value -> slot table, MIROR Radar / Spot Monitor, the P*DA's
own window layout, the `` star glyph (P*DA prints as a box in the field's box).

## Round 7 (2026-12-19): the Snag in play, the heart gauge, Reverse Mode, the game's fonts

| Piece | File | What it does |
|---|---|---|
| import | `src/xd/Xd7Import.lua`, `XdImport` / `init` / `XdBattleImport` (`-- xd7`), `cacheVersion` 9 | the heart tables (natures / actions / pairs), the Reverse Mode chances (through the code's lis / addi), start.dol's fonts + the menu fonts' symbols, the field's window art (uv_common*, uv_cmn*, uv_str_root*), the DDPK +0x14 byte |
| snag | `src/xd/XdBattle.lua` (`-- xd7`), `src/xd/XdBattleHud.lua` | the Snag / call lines mapped to XD's; the ITEMS page in the battle windows; NAPS' TEDDIURSA and ZOOK's ZANGOOSE snagged into the party |
| heart | `src/xd/Xd7Heart.lua` (attached by XdBattle, steps from Xd6Field) | the heart action (send-out 0, steps 1, CALL 2), the heart level, REVERSE MODE (entry after a move, the turn-end line, the CALL) |
| text | `src/xd/Xd7Ui.lua` (installed by Xd6Field) | the talk box and the field menu's pages in the game's font and the talk box's colours; the P*DA star; SHADOW + heart share in the party page |
| P*DA | `src/xd/XdPda.lua` (`-- xd7`) | the game's fonts, the entry titles as uv_pda_all_00's own pictures, the device fitted whole, a slide-in / unfold open and close (RECONSTRUCTED motion) |

Story: 180 -> 200 (M6_out's map exit opened by the kit as FieldEvents does; KLEIN's memo,
LILYA's parts); AGATE (M3, story 260) is not offered by the map: the step from 200 to
260 is not in the scripts (no 0.131 of 210-250): the world map's own code / table is the
next lead. Checkpoints: `xd_save/ckpt_r6_snag_teddiursa`, `_snag_zangoose`, `_reverse`,
`_story190`, `_story200`.

Not done in round 7: XD's own battle camera and trainer intro, the P*DA's real window
layout and animation (start.dol 0x8005F4C8's process: not read), the world map's unlock
table, Reverse Mode's harm, the Purify Chamber (story 360).

## For the next cache bump (XD, after v24) <!-- xd20 (r26 menus) -->

**DONE in cacheVersion 25** (XD-STORY r24, 2026-12-22, `shared_xd25`): the lights for every archive (XdImport's xd18 line
unfiltered), `rec.field.npcs[i].voice` = (byte 0 >> 5) & 7, `xd_r24.lua`'s `typing` rows (keys 0..5 -> 0, 0x2C .. 0x30); the
deck rows' gender bits are in v24's `deckTail` (+0x1E); no other member gender source was added. <!-- xd20 (r24 story) -->

Import fields the menus need (XD-MENUS cannot import; whoever bumps next, please add):

| Field | Where on the disc | Who reads it | Why |
|---|---|---|---|
| each room character row's byte 0 (keep it whole, or `voice = (b0 >> 5) & 7` on the port's NPC row) | the room's character table (the rows the port's NPC rows come from; 0x80296D74 reads it) | `Xd24Msg` (`M.VOICES`, `M.voice(kind)`) | the TYPING VOICE: a talk's window 0x52 gets it as its 3rd argument; 1 .. 5 play sounds 0x2C .. 0x30 while characters type, 0 none (common_rel's table at 0x804E88BC / count 0x804E88B8, u16 key / u16 sound rows) |
| common_rel's typing-sound rows (0x804E88BC, count 0x804E88B8) | common_rel.rel data | `Xd24Msg.VOICES` (now the 5 known ids) | confirm the key -> sound pairs instead of the fixed 0x2C .. 0x30 |
| every room scene DAT's light sets + fog (GFX-PBR r4) <!-- pbr4 --> | each field archive's type-0x02 scene DAT (scene_data +0x08 light sets, +0x0C fog; the reader is Colosseum's `GfxLightsImport.read`) and type-0x18 cameras' fog | `GfxLights.forOwner(field)` (already: the room / stage path Colosseum uses; NEXT-GEN off = CmdlMesh's classic lit path, NEXT-GEN = the variant's ambient / infinite / per-pixel point + spot) | XD's field rooms have NO lights in the port: `src/xd/XdImport.lua` line ~412 (`-- xd18`) calls `GfxLightsImport.collect` only for `_bf` / `_colo` archives. THE CHANGE: drop that archive filter (call `collect` for every archive; it already skips `wzx_*`). Same file `data/generated/colosseum_lights.lua`, keys archive/name; measured on the USA disc (kit pbr2 `lua/xdlights.lua`, 2 s): +253 files (220 rooms: all with ambient, 116 with point / spot lights, 162 points, 12 spots, 567 infinite; light-set clips in the Cipher garages / lab), doc 29 KB -> 142 KB. Verified in the kit with that doc: see docs/colosseum/GRAPHICS.md "PBR round 4" |
| **DONE in cacheVersion 28 (xd38m)**  poke_face's `face249dark` (and the picker's rule) <!-- xd28s --> | poke_face.fsys (type 0x12, named face249dark); Xd8Import.collect keeps only `face(%d+)$` | the HP box / summary / PC face of an unpurified Shadow LUGIA (Xd28Dark's rule: species 0xF9 + Shadow id, not purified) | XD001's icon shows the normal LUGIA face |
| **DONE in cacheVersion 28 (xd38m)**  species-model rows to 0x1A1 <!-- xd28s --> | start.dol 0x8040D0A8, rows 0x19D .. 0x1A1 | Xd28Dark (row 0x1A1 = pkx_darklugia) | DONE in XdBattleImport (`-- xd28s`), reaches a cache at the next import; until then found by name |
| **DONE in cacheVersion 28 (xd38m)**  the type rows' +0x02 (the tag part) and +0x08 (the name id) <!-- xd38m --> | common_rel's type table (0x804E87CC, 0x30 a row) | `Xd38Summary.tagPart` (now +0x04 - 0x12A) | the summary / chart tags without the relation |
| **DONE in cacheVersion 28 (xd38m)**  the ball item -> picture part table <!-- xd38m --> | common_rel ([r13 - 0x7554], u16 per item) | `Xd38Summary.BALL_PART` (now read from Dolphin's RAM) | the summary's ball |
| **DONE in cacheVersion 28 (xd38m)**  the move rows' description id (+0x22 via 0x8013D4DC) <!-- xd38m --> | the move table | `Xd38Summary.descId` (name + 8500 / + 8502) | the MOVES page's text |
| a member's gender (the personality's, or the deck row's +0x1E bits 1-2, 0x8028BAE8, for the opening simulation's team) | DeckData rows (v24 keeps +0x1E / +0x1F by deck) | `Xd26Hud` (the gender after the name: byte +0x28) | Dolphin c2 shows SALAMENCE â™€; the port's member has no gender, so the species' ratio / male is drawn |
| **DONE in cacheVersion 31 (xd31c)**  the POKe SPOT tables (xd35s) <!-- xd35s --> | common_rel: spot rows [r13 - 0x7494] (+0x18 -> encounter rows, 12 bytes), constants [r13 - 0x745C], special rows [r13 - 0x7488] (FORMATS "Round 35") | `Xd35Spot.TABLES` (spots35 = { n, k, special, spots[0..2] }) | wild POKeMON at the spots (none come until then) |
| **DONE in cacheVersion 29 (xd39o3; marked by xd32c)**  the trainer class table (xd41m) <!-- xd41m --> | common_rel, 0x0C a row (u32 name id, u32, u16 payout); Dolphin RAM 0x80B27804 = class 0 | `Xd41Text.classNameId` (now the rule 7000 + class - 3, read from the RAM rows 4 .. 50) | import the rows' name ids (and payouts) instead of the rule |

## XD RUN MODES (2026-12-24, -- xdrun1 / -- xdrun2, user request: randomizer + Nuzlocke + shiny odds as in Colosseum; cache 33, no bump) <!-- xdrun2 -->

`src/xd/XdRun.lua` runs Colosseum's game-neutral run-mode modules in XD. Those are `runmodes/ColoNuzRules`, `ColoRandom`
and `Shiny1`, plus `ColoRun`'s Battle19 / BattleApp wraps, which read `shop.st.runModes` through XD's shop adapter.
Colosseum's behaviour is unchanged. The one shared edit is `ColoRandom.KEYS.spots`, so a spots-only XD run is still
link-gated; Colosseum never offers that key. Kit: `scratch_claude/xd/xdrun1` (NOTES, `app/tourrun.lua` STEPS run1/run2).

* NEW GAME setup screen, shown after the name entry. It uses XD's window (an Xd22Options port page), and the record
  is stored in `XdState.runModes` (`game = "xd"`). OPTIONS gets a RUN RULES page: the record lines (wrapped to the
  band), the switches, the spoiler log (`xd_save/xd_spoiler_<seed>.txt`) and KEEP PLAYING.
* SHINY ODDS: the OPTIONS dial now works in XD. It covers Shadow POKeMON in trainer battles and the POKe SPOT's wild
  POKeMON, which keeps its own Xd35Spot personality and is shiny by the game's test. It also covers the NEW GAME
  starter. `XdState.trainerId` = sid << 16 | tid. A snag or catch copies the pid / ids / nature into the member.
* NUZLOCKE: each area is a room group (`M2_out` -> `M2`); each POKe SPOT room is its own area. The first snag or
  catch uses the area, and a wild catch in a used area is refused. Fainted = gone (swept on the next field frame, with
  a notice). RUN OVER offers KEEP PLAYING / END RUN. NICKNAMES opens XdName.
  DUPES CLAUSE (xdrun2, XD only, on by default): a snag or catch whose evolution family the run already holds (party,
  PC, graveyard, set aside, any area's keep) leaves the area OPEN. Families come from `XdBattle.data(f).evo`.
  `Rules.snagged` is wrapped and gated on `rm.game == "xd"`.
* RANDOMIZER: seeded by the save and picked at load from the cache's rows. Options: Shadow, trainer, POKe SPOT,
  starter, moves (Shadow moves kept), similar strength, keep legends, plus (xdrun2) FIELD ITEMS and MART STOCK.
  FIELD ITEMS goes through `Xd21Box.give` kinds 1/4: treasure boxes, script gifts and Colosseum prizes, keyed by room
  + item. MART STOCK goes through `Xd20MenuMart.open` (a copy of the row). Both use `ColoRandom.item` / `mart`
  (same pocket, priced, balls kept). They run over XD's item table without the key-item rows (350+, which scripts
  number 500+), so key items are never given or picked. XD pockets on disc: 1 balls 12, 2 items 128, 3 berries 42,
  4 TMs 50, 5 key 27, 6 colognes 3, 7 Battle CDs 60.
* xdrun2 fixes from the real run (kit run2, SPEED 1; sheets `scratch_claude/xd/xdrun1/shots/small_r2*.jpg`):
  - A snag with a full party went into Battle19's `st.box19`, which XD's shop proxy dropped. That caused a battle
    error, the snag was lost, and the proxy's function `__index` fell through to `oi[k]`. Each one now goes to
    XD's PC (`Xd20Chamber.toBox`).
  - A refused wild catch said "The snag is refused". Xd18Battle runs wild catches through the Shadow snag path, so
    ColoRun's refusal fired first. An XD wild battle now says "The catch is refused" (`Rules.maySnag` wrap, XD
    records only).
  - (FIXED in xdrun3, see below) the NICKNAMES name entry (XdName) opens and takes the name, but it does not show on screen. The field
    overlay draws it 60 times with no error and `g.origin()` set; hosting it as `app.screen` (XDRUN2_HOSTNAME=1)
    still left the field on screen. The cause is not found yet.
  - On the RUN RULES page, long record lines wrap to the band and the "GIFTS USE AN AREA" label is shortened. The
    value boxes on the notice and RUN OVER rows read "NIL"; they now show OK / GO.
* xdrun3 (kit run r3c, SPEED 1; sheet `scratch_claude/xd/xdrun1/shots/sheet_xdrun3_r3c.jpg`): <!-- xdrun3 -->
  - The NICKNAMES entry was in fact drawn (the r2f `g.origin()` fix). The shots looked empty because the harness closed
    the entry in the same tick that it asked for the shot (captureScreenshot reads the next drawn frame). The title is
    now the game's own name_entry_menu row 15122 "\1N's nickname?" (`XdRun.nickText`), and Michael is no longer drawn
    beside it.
  - Snag text: XD's success row is 20448 "Gotcha! \1\22 was caught!" (fight_common has no "snagged" success row), and
    the port already used it. New: with a full party, XD's 20495 "\1\22 was sent to the PC STORAGE SYSTEM." follows it.
  - PURIFY CHAMBER rules (while the rules are live): a dead POKeMON can't be placed on a SET, and a dead Shadow POKeMON
    is never purified (the Xd20Chamber place / placeFrom / purify wraps). The chamber's POKeMON count against RUN OVER.
* Not yet: the shiny 3D recolour / sparkle (the colour table is a candidate for the next XD cache bump) and the summary's
  shiny mark; gift POKeMON (no XD gift natives ported); the nickname screen's POKeMON model.
* xdrun4 (kit runs r4a..r4e + Dolphin sh1, SPEED 1; sheets `scratch_claude/xd/xdrun1/shots/sheet_xdrun4_sendout_sbs.jpg`,
  `sheet_xdrun4_eevee_zoom.jpg`, `r4c_sheet.jpg`, `r4e_face.jpg`): SHINY LOOK from XD's start.dol. <!-- xdrun4 -->
  - FROM CODE: the shiny test 0x80141C44 -> 0x8014415C (pid +0x28 vs id word +0x24); the model maker 0x801D28F8 -> the
    handler 0x801D8E20: a shiny species with a row in the 12-byte table 0x8040FDE8 (count r13 - 0x7908; 35 rows, the disc's
    pkx_rare_*) gets that model (DEOXYS: its form rows 0x80412F80); else the .pkx's recolour block at FILE +0x70 (four u32
    channel sources, four colour bytes; 0x801D8370 / 0x801D8508) goes to every material (0x800F8CF4 / 0x800F8C1C, the
    colour's alpha forced 0xFF at 0x801D914C) - XD has a fixed header slot where Colosseum's block follows the motions.
    The send-out sparkle: kind-4 event 0x67 (0x80206890) -> sequence 912 -> wzx 1545 (wzx_rarepoke). The summary: the
    nickname 0x81E in 0xFFDC00 when shiny (0x800366B8 .. 0x800366CC), else white.
  - V34 CANDIDATE (kit-only, no bump): `src/xd/XdShinyImport.lua` -> `data/generated/xd_shiny1.lua` (Colosseum's
    colosseum_shiny1.lua shape: 378 recoloured models, 35 shiny models, the sparkle), called from XdImport only with
    XDSHINY_IMPORT=1. `src/xd/XdShiny.lua` (XdRun.install line) hands it to battle/Shiny1Look (unchanged) for XD caches
    only; with cache 33 (no file) it does nothing. It also marks the player's shiny members in battle and dresses the
    actors loadScene made, and shows the shiny model / recolour in the summary picture (Xd38Summary.modelView wrap).
  - Battle HP box (Xd26Hud / XdBattleHud): a shiny POKeMON's face is the lower one of the stacked pair (RECONSTRUCTED from
    Colosseum's rule; Dolphin shows shiny EEVEE's yellow face). Dolphin (EEVEE's pid poked to its id word, spot battle):
    the yellow-green EEVEE and the sparkle match the port by eye; the port's battle stage is darker (another stage).
  - RECONSTRUCTED: the TEV arithmetic (Colosseum's Shiny1Look reading, out = swapped x byte / 0x7F); alpha kept unchanged.
  - Not yet: the nickname screen's left side (the game's own art not compared with Dolphin; XD's nickname prompt comes
    with catches, battle type 0xC, not ported).
* Tests: `tests/xd_runmodes1_test.lua`, `tests/xd_runmodes2_test.lua`, `tests/xd_runmodes3_test.lua`, `tests/xd_runmodes4_test.lua`.

## XD WALK 1 (2026-12-24, -- xdwalk1, user request "the player walks at the proper speed, as well as other NPCs"; cache 32, no bump) <!-- xdwalk1 -->

New `src/xd/XdWalk1.lua` (installed from Xd6Field, 1 tagged line; 1 tagged line in `src/colosseum/field/Field.lua` update: `F.speed_xdwalk1`).
XD character rows only (`row.xdRow`); `XDWALK1=0` reverts. Kit `scratch_claude/xd/walk1` (NOTES.txt).
* CODE: walk = row walk stride / walk clip frames, run = run stride / run clip frames (0x8029B9A8); every field step is
  speed x 30 x nVI / 60 (r2-0x45DC, 0x8000E8CC, u8 0x804E6C01) -> per 30 Hz frame. The port used 60 (Path44) / the feet at
  60 clip frames a second -> 2x. Wanderers: movement type = row byte 1 >> 5 (0x801225D0; Colosseum reads byte 0 & 7),
  type 2 wander (0x80299264: radius 15, wait 5 + 3 r, walk speed), type 3 look round - XD's wanderers never moved before.
* MEASURED (Dolphin RAM +0xA8, 120 DTM records = 1 s): Michael full stick 46.3 u/s in M6_out, M2_out and D2_valley_1
  (code 45.9); clip length = the port's decoded frames + 1 (RAM 31 / 17 vs 30 / 16). FITTED: the stick curve
  s = 0.0365 (t - 10.8) through Path44.velocity (t = raw tilt; 22/37/47/57 -> 4.6/10.3/21.8/34.7 u/s).
* Port before / after (M6_out): run 85 -> 45.9 u/s, walk 17-18 -> 10.65, stick tilts all-or-nothing -> 5.4/10.3/22.0/34.8;
  wanderers (rows 1, 2, 10) still -> wandering at 10.4-10.6 u/s (Dolphin +0x28 = 0.355 = 10.65; their run clip is empty:
  the code's 1.53 constant, RAM +0x24 = 1.530).
  Sheet: kit out/walk1_sbs_run.jpg. Test tests/xd_walk1_test.lua.
* Left: scripted route walks / cutscene walks not filmed vs Dolphin; door walk-in speed (Xd13Door autoMove walks at the
  walk speed, not checked in code); the stick deadzone / curve is fitted, not read; Pyrite / Phenac / Agate / Mt. Battle /
  Realgam not measured (the rule is per row, so it holds there by code).

## XD MOVES 1 (2026-12-24, -- xdmoves1, user request "go through all moves in XD ensuring they're animated and gfx work properly"; cache 33, no bump) <!-- xdmoves1 -->
Kit scratch_claude/xd/moves1 (NOTES.txt). Multi-round sweep.
- DATA SWEEP (tools/sweep0.lua -> out/sweep0.tsv, all 374 move ids): every move 1..372 has a sequence row; 1028 particle banks
  (551 GPT1 on Ps35, 477 GSparticle 3.2) all parse and start; 26 moves flagged "0 particles" headless = ribbons (type-6 strips:
  GUST, VINE WHIP, ABSORB, STRING SHOT ... drawn by Xd40Strip, seen in battle) or zero-length keys; 12 type-2 records without a
  model = path scenes (FLY, SPLASH, DOUBLE TEAM ...: riders follow them; fine).
- FIXED (FROM DATA, `src/xd/XdMoves1.lua`, XDMOVES1ROW=0 = before): the Shadow moves played their NEIGHBOUR's sequence. XD's move
  rows (0x38 bytes, RAM 0x80BBB4D0; getters at 0x8013DFEC) carry +0x1E = the move id and +0x34 = the animation row; for 356..373
  +0x34 = id - 1 (355 is an empty row), and the move -> sequence table (keys 2000 + row = the name ids) ends at row 372. The port
  indexed by the id: SHADOW BREAK played darkend, SHADOW SKY darkhold, SHADOW HALF nothing. Now MoveFx1.row maps them (XD battles
  only). Dolphin check: bfx5 mvShr (SHADOW RUSH) vs the port before/after, sheet moves1/out/xm1_shrush_sbs.jpg (after = Dolphin's
  compact aura + burst on METAGROSS). The code site that reads +0x34 is not traced. V34 candidate: import +0x34 as moves[i].anim.
- FIXED (COLOSSEUM-DERIVED, XDMOVES1STATUS=0 = before): a non-damaging move's defender (kind-2) sequence never played (MoveFx1 waits
  for a damage motion): 61 moves have one. Colosseum's DEFAULT class 0x80211040 plays it after the attacker's; the 45 of them whose
  Colosseum class is DEFAULT (THUNDER WAVE, TOXIC, SLEEP POWDER, CONFUSE RAY, STRING SHOT, SCREECH, WILL-O-WISP, LEECH SEED ...)
  now start it at the next event (not on a miss / "doesn't affect" / "But it failed!" line), with its Cam36 hit shot. Seen in
  battle (moves1 run st1/st2): STRING SHOT, THUNDER WAVE, CONFUSE RAY. WILL-O-WISP / LEECH SEED end in "But it failed!" in the
  port's rules (BattleRules: effect not ported), so nothing plays: a rules gap, not FX.
- LEFT: XD's own effect-class table (the XD cache has no `classes`, so XD plays every move in the default order: no two-turn
  charge turn, no SELF no-wait, multi-hit later hits replay the attacker's); the in-battle sweep of moves 1..354 (~1 min a move at
  SPEED 1, batches per round); Dolphin sample per effect family; GUST's white ribbons fill the screen at its end (check vs Dolphin);
  SHADOW RUSH's attack shot is close in the port, wide in Dolphin (camera owner XD-BFX).

## XD MOVES 2 (2026-12-24, -- xdmoves2; cache 33, no bump) <!-- xdmoves2 -->
Kit scratch_claude/xd/moves1 (NOTES "XD-MOVES-2"; go2.ps1 batches, tools2/judge.py + rows.py + sbs2.py).
- FOUND + PORTED (FROM CODE, XD start.dol in Dolphin RAM): XD'S EFFECT-CLASS TABLE = 0x803FCC88, 0x18-byte rows by MOVE ID, +0x10 =
  the class function (getter 0x8013E2A4; 0x801F03AC(move, attacker, defender, index) calls +0x14 then +0x10; called by the battle
  script's animation command 0x80215D98 with index = battle byte +0x160A1, counted up after every call). DEFAULT 0x8022C46C (252):
  kind 1 waited then kind 2; index >= 1 = the defender's kind 2 only - XD has NO separate multi-hit class. SELF 0x8022C304 (49, incl.
  TELEPORT / DESTINY BOND / SNATCH), TWO-TURN 0x8022C354 (9), TARGET STATUS 0x8022BDF4 (24, incl. TEETER DANCE), SCREENS 0x8022BF88,
  DRAIN 0x8022C208, NONE 0x8022C520; not ported: SELFDESTRUCT/EXPLOSION/CURSE/PERISH SONG 0x8022BEEC, MIMIC-family 0x8022C140, SPIKES
  0x8022C048, 8 one-move classes. `src/xd/XdMoves1.lua` maps them onto battle/fx/Class5 / Drain6 for XD fields only (XDMOVES2CLS=0 =
  before); V34 candidate 8 in xd29s/NOTES_r35.md (and the duplicate "6" renumbered to 7). tests/xd_moves2_test.lua.
- FIXED (found in run v2): the one-turn two-turn order (charge, then the held attack e.fx5next) lost the attack in XD: Xd56Timing ends
  the attacker's event at the charge's end marker from outside Class5's eventDone. XdMoves1 now starts the held attack (stats held2).
  v3: FLY / RAZOR WIND / SOLARBEAM / DIG play charge -> attack -> damage (sheet moves1/out/xm2_v3_twoturn_s.jpg). The game shows them
  a turn apart (the port's rules resolve a two-turn move in one turn: RECONSTRUCTED compression, as in Colosseum).
- FIXED (Dolphin audit1 auS D1290-1560 vs st1): THUNDER WAVE's defender sequence (started at a non-motion event) got no Xd40Cam shot:
  the camera stayed on the attacker; now Xd40Cam.start is called for it (XDMOVES2SHOT=0 = before). Sheets out/xm2_tw_sbs.jpg (before)
  / out/xm2_tw_sbs_after.jpg (run v5: the cut to METAGROSS with the purple ring, as Dolphin D1395-1440, ~60 ticks early); STRING SHOT
  now frames METAGROSS in its strings (was empty ground), CONFUSE RAY on the target (out/xm2_v5_status.jpg; no Dolphin ref).
- SWEEP (SPEED 1, battle 14, SALAMENCE vs METAGROSS): moves 1..83 (v1, v4 + v2/v3 retries; tables out/v1_judge.tsv, v3, v4): every
  hit move plays its own attack + damage sequences; misses play nothing (Xd40Miss); POISON STING / ACID "doesn't affect" on steel;
  MIST "But it failed!" (rules gap, like WILL-O-WISP / LEECH SEED). Sheets out/xm2_v1_a.jpg, out/xm2_v4_a_s.jpg.
- STILL WRONG vs Dolphin (owner XD-BFX-20, told): SWORDS DANCE - Dolphin one fixed medium side shot, big gold swords; the port a far
  shot from behind then an extreme close-up where redup_status fills the screen (same on GROWTH). Sheet out/xm2_sd_sbs.jpg.
- LEFT: sweep 84..354; per-move timing vs Xd56Timing (THUNDER WAVE's defender ring starts ~36 ticks earlier than Dolphin's cut);
  GUST end ribbons / STRING SHOT camera vs Dolphin (no Dolphin dump yet); the not-ported classes; the index semantics of +0x160A1
  for spread moves (reset sites 0x8020E204 / 0x8020F634 / 0x8020FA60 not read).

## XD MOVES 3 (2026-12-24, -- xdmoves3; cache 33, no bump) <!-- xdmoves3 -->
Kit scratch_claude/xd/moves1 (NOTES "XD-MOVES-3"; go3.ps1; tools2/dis3.py, fn3.py, sbs3.py).
- THUNDER WAVE TIMING = ON TIME (no change needed): paired by the SEQUENCE CLOCK (the log's "@tick" per shot; the sweep's
  driver frames run ~1.56 sequence ticks per frame, so "d" is not ticks) against Dolphin auS (attack cut D1316): the cut to
  METAGROSS at t~138 (Dolphin) / t134 (port, the attacker's waitLen), the ring t237 both, the end t281 both. XD MOVES 2's
  "36-60 ticks early" was that pairing artifact. Sheet moves1/out/xm3_tw_sbs_clock.jpg. Left: Dolphin hides the message box
  from ~t60 (the port keeps "used THUNDER WAVE!" up to t237 - message window, XD-BFX).
- FROM CODE (0x8022C46C): a DEFAULT status move's kind 2 waits kind 1's end marker - XdMoves1 now holds the attack event to
  Xd56Timing's waitLen when a status kind 2 is pending, and retimes that kind 2 as a damage sequence (Xd56Timing.retime);
  XDMOVES3WAIT=0 = before. The hold never fired in run w1 (Xd56 already ends the event at waitLen); kept as the code's order.
- XdMoves1.xdClass reads cache v34's doc.moveClasses (start.dol 0x803FCC88 +0x10, XD-CACHE-34: 375/375 equal the lists)
  when present (M.useDoc(f) on the first Class5.of per battle), else the lists (v33). tests/xd_moves3_test.lua.
- FROM CODE (static read, not breakpoint-verified): +0x160A1 / +0x16002 are written only at the three action-setup routines
  (0x8020E1A0, 0x8020F5A0, 0x8020F994: = 0), the ++ in 0x80215D98, and script command 0x8021BE94 (= 3 / 1 / 2 / 0 from
  status flags 0x48 / 0x49: the two-turn phase). Nothing resets per target -> a spread move's 2nd target is index 1 =
  the defender's kind 2 only (the port's laterDefenderOnly agrees).
- BOOM 0x8022BEEC read: index 0 = load kind 1 + kind 2, start kind 1 NOT waited; index >= 1 = start kind 2. NOT ported: in
  singles it is unknown whether the script makes a 2nd call for SELFDESTRUCT / EXPLOSION (the port plays jibaku_attack then
  jibaku_damage); needs a Dolphin breakpoint on 0x801F03AC.
- SWEEP w1 (84..118, SPEED 1, battle 14): every hit plays its own sequences (out/w1_judge.tsv, sheets out/xm3_w1_a.jpg /
  _b.jpg). RULES GAPS (BattleRules, not FX): "But it failed!" for MIMIC, MINIMIZE, DEFENSE CURL, LIGHT SCREEN, HAZE,
  REFLECT, FOCUS ENERGY, METRONOME, and the animation plays BEFORE every failure line (the game shows none on a failed
  move: RECOVER at full HP, TELEPORT in a trainer battle). AGILITY / DOUBLE TEAM / MEDITATE status close-up = the SWORDS
  DANCE camera (XD-BFX).
- PORTED (FROM CODE): COPY 0x8022C140 (MIMIC, DREAM EATER, SKETCH, TRICK, SKILL SWAP) = index 0 kinds 1 (waited) + 2, index 1
  the attacker's kind 3 unwaited = Colosseum's DREAM 0x80210BF8 order (no ooze check) -> Drain6 DREAM. Run w3: DREAM EATER
  still shows no return stream because the port's RULES treat it as a plain hit (no sleep check, no drain "hp" event);
  LEECH LIFE's return plays. Rules gap (BattleRules).
- SWEEP w2b (121..152; SELFDESTRUCT 120 ends the battle - SALAMENCE faints - run it last): every hit plays its own
  sequences (out/w2b_judge.tsv, sheet out/xm3_w2b_a.jpg); "doesn't affect" SMOG / SLUDGE (steel); TRANSFORM "But it
  failed!" (rules; one-move class not ported); SOFTBOILED / SPORE / SPLASH failures legit but animated first (rules order).
  The first move of every batch opens on a camera inside METAGROSS at its "used" message (battle-start shot, XD-BFX).
- LEFT: sweep 153..354 (put EXPLOSION 153 last); BOOM / SPIKES / one-move classes; GUST end ribbons (no Dolphin dump).

## XD MOVES 4 (2026-12-24, -- xdmoves4; cache 34, no bump) <!-- xdmoves4 -->
Kit scratch_claude/xd/moves1 (NOTES "XD-MOVES-4"; go4.ps1; Dolphin kit moves1/dol4 = bfx5's runner + mv0, move slots set by
[OnFrame] patches). Dolphin code patches (hooks on 0x80215E50 / 0x8022BF00) never ran - the savestate's emulated icache
keeps the old lines - so the anim-call count was read from RAM: index +0x160A1 / charge +0x16002 of [r13-0x44FC].
- BOOM 0x8022BEEC, DOLPHIN RAM + CODE: the sim battle in mv0 is SINGLES. EXPLOSION: 1/1 during the sphere on SALAMENCE,
  2/2 after the blast on METAGROSS; EARTHQUAKE (control) stays 1/1. So singles EXPLOSION makes a 2nd animation call (index 1
  = BOOM starts kind 2 on the defender): the port's attack-then-damage order is the game's (no change). Dolphin strip
  moves1/out/xm4_dol_explosion.jpg.
- By eye in Dolphin singles: PAIN SPLIT (BOOM layout 0x8022BE50) = kind 1 on the user, then kind 2 on the foe; PERISH SONG
  (BOOM) = kind 1, kind 2 on the USER, then kind 2 on the foe; CURSE (non-ghost) = kind 1 only. Sheets out/xm4_dol_painsplit.jpg,
  xm4_dol_perish_a/_b.jpg, xm4_dol_curse.jpg.
- FROM CODE, singles: SPIKES 0x8022C048 (SPIKES, SHADOW SHED) = kind 1 waited + kind 2 on the defender (the defender's
  partner gets kind 2 too in doubles); IMPRISON 0x8022B88C = kind 2 on both foe slots; BRICK BREAK = DEFAULT2's index-0
  order; MAGIC COAT = kind 1 unwaited only if 0x802025f0(def, 0x37) (not decoded); WISH = kind 1 unwaited only; HELPING HAND
  = kind 1 waited + kind 3 on the partner; SUBSTITUTE / TRANSFORM = kind 1 / kind 3 around the doll / model swap.
- FIX XdMoves1 (XDMOVES4K2=0 = before): statusDef plays the defender's kind 2 for SPIKES, SHADOW SHED, IMPRISON, PAIN SPLIT
  and PERISH SONG; PERISH SONG plays it on the user first, then on the foe once that ends (BA.eventDone chain). tests/xd_moves4_test.lua.
  Not yet seen in the port: the port's RULES fail SPIKES and PAIN SPLIT ("But it failed!").
- SWEEP x1 / x2 (154..248, SPEED 1, battle 14; out/x1_judge.tsv, x2_judge.tsv, sheet out/xm4_x1_d120.jpg): every hit plays
  its own sequences. RULES GAPS ("But it failed!" from the port's rules): CONVERSION, SUBSTITUTE, SKETCH, SPIDER WEB, MIND
  READER, CURSE, CONVERSION 2, SPITE, PROTECT, BELLY DRUM, SPIKES, FORESIGHT, DETECT, LOCK-ON, ENDURE, SWAGGER, MEAN LOOK,
  ATTRACT, HEAL BELL, SAFEGUARD, PAIN SPLIT, ENCORE, PSYCH UP (legit at full HP or no sleep: REST, MILK DRINK, MORNING SUN,
  SYNTHESIS, MOONLIGHT, SLEEP TALK, NIGHTMARE). Both batches stop logging at about driver frame 30000 (about 45 moves): keep
  batches to 40 moves.

## XD BATTLE AUDIT 1 (2026-12-23, -- xdaudit1, user request "make sure XD battle effects are working properly as well as the cameras"; cache 31, no bump)
Kit scratch_claude/xd/audit1 (NOTES.txt; tour app/toura1.lua: a1mv MOVES with suffix c = forced critical / x = forced miss / k = foe to 1 HP, a1in = battle 224's intro + ball). Port runs on the current repo (BFX r12 in): a1 = the sim battle 14, 15 moves (FLAMETHROWER, PSYCHIC, EARTHQUAKE, SHADOW RUSH, SHADOW END (forced miss), THUNDERPUNCH, ICE PUNCH, AERIAL ACE, SWORDS DANCE, THUNDER WAVE, DOUBLESLAP, SLASH (forced crit), HYPER BEAM, SHADOW WAVE, THUNDERBOLT -> faint); i1 = battle 224 (intro, send-outs, "?!", snag). Dolphin: bfx5 mvS1r / mvS2r / mvShr, bfx2 mvA / b224i / sn9 / l401a + NEW frames/auS (mv0 with SALAMENCE's slots poked SWORDS DANCE / DOUBLESLAP / SLASH / THUNDER WAVE, re-based states/auSr.sav). Sheets (Dolphin | port per row): out/sweepA_1.jpg (12 moments), out/sweepA_2.jpg (port-only moves + SHADOW STORM ref), out/sweepB_intro.jpg (intro / send-outs / snag), out/sweepC_status_after.jpg (the fixes). Harness caveats: our side's HP lock resets hp but not the drawn HP (the box shows the drained value), so HP-drain timing was NOT judged; the intro was driven with return presses every 20 ticks.
CRASHES / ERRORS: none (SeqPlayer1 / Xd17Battle / Xd40Cam / Xd40Bfx / Xd18Ptcl lastError nil in a1, a2, i1; every move's sequences started).

| moment | verdict | owner |
|---|---|---|
| sim battle start / command window | OK (both open on the command; HP boxes, Turn counter) | - |
| 224 "would like to battle!" / KRANE close-up | CHECK: KRANE's close (Dolphin b224i f481-521) not seen; the harness skipped lines fast | XD-OPENING (Xd39Krane) |
| foe send-out (Shadow TEDDIURSA) | WRONG: comes out pink/magenta (the 0xD9 tint shows; Dolphin orange, purple only at "?!"); no blue lightning ring at the landing | XD-BFX |
| player send-out (EEVEE) | WRONG: no ball starburst / lightning ring (Dolphin f742-786); the player's close-up comes before EEVEE's out (Dolphin after) | XD-BFX (fx); order unowned |
| "?! What is that?" aura | OK (purple aura both) | XD-BFX |
| FLAMETHROWER | OK-ish after r12 | XD-BFX |
| PSYCHIC | WRONG: Dolphin's large rings / burst, port a small ring | XD-BFX |
| EARTHQUAKE | OK (slab + darkening) | XD-BFX |
| SHADOW RUSH | OK-ish | XD-BFX |
| a MISS (SHADOW END) | WRONG: port plays the orb / streak and holds the attacker; Dolphin a lunge, no projectile, cut to the target for "missed" | XD-BFX |
| SWORDS DANCE (special) | WRONG: far wide shot from behind, swords tiny; Dolphin close side shot, two big gold swords | XD-BFX (Xd40Cam special shot) |
| stat-change picture ("ATTACK sharply rose") | WRONG -> FIXED: no picture in XD; now wzx_redup_status (red flames, Dolphin auS f183) | xdaudit1 |
| status pictures (poisoned / paralyzed / hurt by poison) | WRONG -> FIXED: line alone; now wzx_doku / mahi_status (Dolphin mvShr f590, auS f1521); camera turned to the pictured POKeMON. Left: the port shows the picture BEFORE its line (StatusFx1's Colosseum rule), Dolphin shows the line with it | xdaudit1 / next round |
| DOUBLESLAP (multi-hit) | OK ("Hit 3 time(s)!") | - |
| THUNDER WAVE | OK-ish | XD-BFX |
| critical hit | OK ("A critical hit!" line; Dolphin auS f401) | - |
| HYPER BEAM | WRONG: no orange starburst / blue rays at the attacker (Dolphin mvS2r f100-124) | XD-BFX |
| THUNDERPUNCH / ICE PUNCH / AERIAL ACE / SHADOW WAVE | no Dolphin reference (port plays, no errors) | next round |
| faint (METAGROSS) | WRONG: a close front cut at the faint event (Xd17 focus "faint"); the down-in's beam ~30 ticks after the line, Dolphin holds the wide shot while it collapses (~75 ticks, mvS1r f1480-1557) and beams at f1573; no winner's close shot before the result line (Dolphin f1623-1640) | unowned (next audit) / XD-BFX (down-in timing) |
| EXP after the sim's faint | WRONG -> FIXED: "SALAMENCE gained 2250 EXP. Points!"; Dolphin mvS1r has none | xdaudit1 |
| result line | OK ("Player defeated SIM TRAINER LOSTEN!") | - |
| snag throw (224) | see XD-BFX's sheets (sweepB row 3 for reference) | XD-BFX |
| HP drain timing | not judged (harness HP lock) | XD-BFX r12 |
| level-up / switch-in after a faint / doubles / Reverse Mode | NOT FILMED: the sim gives no EXP and has one foe; no Dolphin doubles state (Dolphin's 401 is LUGIA singles, the port's 401 is doubles) | next round; doubles XD-STORY |

FIXES (src/xd/Xd54Audit.lua, new; one hook line in XdBattle after Xd50Sim.apply): (1) StatusFx1.XD = true at an XD battle's start (XD's table holds the same wzx_*_status names; the port's lines keep Colosseum's ids); (2) Battle19.expAllowed90 wrapped: no EXP for row kind XB.SIM_KIND (RECONSTRUCTED from the frames); (3) a status / stat picture sets XD's camera focus to its POKeMON (Xd17's "damage" framing; StatusFx1's Cam36Battle shot is not read by XD's camera). Switches M.STATUS / M.SIM_NO_EXP / M.FOCUS. Test tests/xd_audit1_battle_test.lua (18 checks; git add -f). VERIFIED side by side: runs a2 / a3 (sheets out/sweepC_status_after.jpg, out/sweepC_status_after2.jpg): red flames round SALAMENCE on "ATTACK sharply rose" (port a little denser / ring-shaped), SALAMENCE blue-tinted with purple bubbles on "was poisoned", the camera on METAGROSS for "is paralyzed" (it eases in ~30 ticks where Dolphin cuts; framing tighter than Dolphin's), no EXP line, straight to "Player defeated SIM TRAINER LOSTEN!".

## XD CACHE 33 (2026-12-24, -- xd33c, XD-CACHE-33; user-approved 32 -> 33) <!-- xd33c -->

Real-launcher import from the disc in place (kit scratch_claude/xd/cache33, appdata33b, 102 s) under IMPORT_LOCK; published
`scratch_claude/xd/shared_xd33` (READY.txt, 17,511 files, every file sha1-equal to the kit's). `src/xd/init.lua` cacheVersion 33.

| Queued by | Piece | In cache 33 | What it now shows |
|---|---|---|---|
| XD-OPENING r15/r16 | `ColosseumImport.CHARVIS15` ON (`XD_CHARVIS15=0` = v32 output): XD skinned models' BRANCH-shown HIDDEN joints decoded (`BranchVis32.charShow15`) + per-clip visibility tracks (`charTracks15`). NEW rule `BranchVis32.KEEP_HIDDEN33` (xd33c): a clip with no BRANCH track keeps a BRANCH joint that is HIDDEN in the data (JObj flags 0x10) hidden - the first import showed darklugia_0100 j35's flare at rest scale 1 in its 148 other clips | darklugia_0100 (+9 verts); also sand (j63), sandpan, betbeton, common_news_15, r_hole_rl and 2 battle effect models | SHADOW LUGIA's red eye flare in opening scene 11 (disc clips 75/76) |
| XD-SHADOWSPOT-1 / XD-OPENING r16 | `ColosseumImport.LENS16` ON (`XD_LENS16=0` = v32 output): skinned no-IB joints with a 0 rest-scale axis decode with that axis as 1 (`HsdScene` opts.zeroScale16) | rinto_1100 / 1101 / 1102 / 2100 / 2101 / 2102 (j62); also pikachu, cotoise, dugtrio, heracros, magcargot, kirari, bbook, savor, chopper_0000, title_start_bg and ~29 battle effect models (wzx_*) | Michael's AURA READER inner lens in the "?!" spot look; the others: parts that were collapsed to a point now keep their shape and show only where their animation scales them up |

v32 -> v33: 77 files changed + 12 new (textures, one anim), 0 removed; room records and the Colosseum side unchanged
(both flags sit behind `self.branchVis32`, set only by `XdImport.new`). XD-BFX-18 had nothing for this bump (its
move-camera fix is runtime-only); the XD-STORY battle-row transition import was not ready (v34). Kit diff tools:
out/diff33.txt, attr33.txt, idx33.txt, canm33b.txt. Tests: tests/xd_round33_cache_test.lua (new, 14),
xd_round39o15_flare_test / xd_round39o16_lens_test default checks flipped to ON.

## XD CACHE 32 (2026-12-23, -- xd32c, XD-CACHE-32; user-approved 31 -> 32) <!-- xd32c -->

Real-launcher import from the disc in place (kit scratch_claude/xd/cache32, appdata32b, 62 s) under IMPORT_LOCK; published
`scratch_claude/xd/shared_xd32` (READY.txt, 17,499 files, identical copy). `src/xd/init.lua` cacheVersion 32.

| Queued by | Piece | In cache 32 | What it now shows |
|---|---|---|---|
| XD-STORY r42 | new `src/colosseum/models/BranchVis32.lua`: HSD BRANCH (FObj type 12) visibility tracks of room prop sets. `showJoints` = the BRANCH joints, their subtrees and the instanced children -> `HsdScene` opts.showHidden as a JObj table (2 tagged lines, also queues a BRANCH-shown HIDDEN instance); `addTracks` = per BRANCH track three CON scale tracks (rest scale shown / 0 hidden, sampled per frame with HsdAnim.sample; a joint with its own scale track keeps it); `RoomProps.build` gate `env.branchVis` (ColosseumImport sets it from `self.branchVis32`, set only by `XdImport.new`), `rec.vis32 = true`; `ScenePose.jointsFor` skips `a.prop.vis32` (an "every joint shown" clip equals the bind pose) | esaba_A set 1 / esaba_B set 2 / esaba_C set 1 (30 joints = 12 + copy joints, 300 verts, 11 clips); w_map sets 2-19; M6_junk_1F set 1 (+64 verts) | the POKe SPOT tray: a 10-wedge snack cake, clip k = k wedges, found by set (`Xd35Spot.trayActorFor`); matches Dolphin xd35d spb3 f8 (kit out/r32_tray_sbs.jpg). The map markers show their visited part (j3, HIDDEN in the data) in clips 1-5 and the other part only in 6-9 (before: always the unvisited part) - not filmed vs Dolphin. M6_junk_1F set 1 swaps j8 / j10 at frame 63 / 114. |

Every clip of those sets carries every BRANCH joint's track (kit out/branchscan.txt), so the game's persisting HIDDEN flag
needs no emulation. RECONSTRUCTED: shown = value >= 0.5 (the disc's keys are 0 / 1). Colosseum: the gate is off and no
Colosseum disc prop set has a BRANCH track (kit out/colo32.txt: 178 room DATs, 259 props); Colosseum stays on cache 79.
The PLAN "next bump" table has no other open import row (trainer classes: v29; member gender: no import needed). Tests:
tests/xd_round32_cache_test.lua (new).

## XD CACHE 31 (2026-12-23, -- xd31c, XD-CACHE-31; user-approved 30 -> 31)

Real-launcher import from the disc in place (kit scratch_claude/xd/cache31, appdata31b, 80 s) under IMPORT_LOCK; published
`scratch_claude/xd/shared_xd31` (READY.txt, identical copy). `src/xd/init.lua` cacheVersion 31.

| Queued by | Piece | In cache 31 | What it now shows |
|---|---|---|---|
| XD-CHAMBER r16 | `models/Instance12` COPY JOINTS (skinned decodes): the copied child = identity local under the instance joint (flags kept: a billboard stays one), descendants keep r / s / t / flags / IK hint and their clip tracks (`Instance12.dupTracks` from ColosseumImport:_anims / RoomProps.clips(.., skel) / BigSetImport / Ev34Import), copy.invBind = invBind(orig) * inverse(m), copied influences -> the copy joints ("i12:<ix>" keys). Joint numbering of every set unchanged (copies go after the decode's joints). Guards: > 96 copy joints a decode, or a multi-joint copy whose child scale != 1 or whose rest pose != bind pose -> round 13's re-bind | XD: r_hole_rl (89 copy joints), r_hole_B / C, pokeship_0100, move_demo(_B), D4_out_2's prop, D4_tower_1F_2_bf's set | The chamber's lifted copy (instance 37 -> billboard joint 26) is now a round billboard glow, no streak - but drawn kept (XD36LIFTGLOW=1) it is a big glow ABOVE the member where Dolphin has a small glow at the pad: `Xd36Ceremony.LIFT_GLOW_DROP` stays ON (kit cache31 out/x31_glow_sheet.png). Open: the copy's lift / size vs Dolphin |
| XD-STORY r35 | new `src/xd/Xd31Import.lua` (one line in XdImport) -> `xd_r35.lua` spots35 from common_rel: spot rows 0x804E898C (+0x18 -> a 12-byte DOL header: +4 count, +8 rows), constants 0x804E89C4, special rows 0x804E8998, the mark = milestone row 73's story | 3 spots x 3 rows (50 / 35 / 15 %), MUNCHLAX / BONSLY rows (30 / 10 %, eat 80), K 500 / 3000 / 500 / 3, mark 750, value 1266 == 2 | `Xd35Spot.TABLES` loads from the cache on the first field step: POKeMON come to spots with snacks (timer unit still RECONSTRUCTED) |
| XD-MENUS r51/52 (coordinator) | `MsgTable.string` extra.keep: XD's code 0x07 keeps its font id as "\1\7\1" .. char(0xF0 + id) (ids 0..7; `XdImport.MSG_ARGS30.keep`) | 5,626 of 5,775 code-7 runs carry their id (0: 1,970+, 1: 2,862, 2: 78, 3: 561, 4: 123) | `Xd51Font.parse` reads the real font; every one of 5,594 code-7 lines decodes to the same plain text as v30 (kit lua/font7chk.lua). Colosseum's decode unchanged (no extra) |

Colosseum (Instance12 is shared; Colosseum stays on 78): 38 Colosseum model / room tests green; kit lua/colo31.lua (the disc,
skinned positions at 4 clip frames, copy joints vs r13): D4_out_2 set 3 / M4_bottom_colo / M4_enter_1F / M1_out set 7 identical;
D4_out_2 set 6 identical at rest, its copies' descendants now animate with their clip (the game's rule) - re-check by eye at
Colosseum's v79. Tests: tests/xd_round31_cache_test.lua (new); colosseum_models13_test's two r13 skin checks now assert the copy joints.

## XD CACHE 30 (2026-12-23, -- xd30c, XD-CACHE-30; user-approved 29 -> 30)

Real-launcher import from the disc in place (kit scratch_claude/xd/cache30, appdata30, 76 s) under IMPORT_LOCK; published
`scratch_claude/xd/shared_xd30` (READY.txt, identical copy). `src/xd/init.lua` cacheVersion 30. What landed, checked in the cache:

| Queued by | Piece | In cache 30 | What it now shows |
|---|---|---|---|
| XD-STORY r34 | `XdImport.fieldRecord` f.cams (13 words a row) | 92 of 161 field rooms carry `field.cams` (fov 20..60: 30 x189, 50 x69, 40 x21, 45 x12 ...) | Xd34Cam runs zones and the room's own fov from the cache (no CAMS=1 harness patch): indoor rooms such as D5_factory_* / D6_fort_* / S3_labo_B1low get fov 40..50. Kit run k2 (D5_factory_1F at its 5 entries, SPEED 1): zones over 7 rows, fov 50 (rows 1 / 4), 25 at row 7's far shot; not compared with Dolphin (no indoor Dolphin state) |
| XD-BFX r7 | Xd17Import -> colosseum_cam36.lua `xd40` | 74 K values, timelines A 8 / B 13 | Xd40Cam is ON with the shipped code: kit run c2 (sim battle 14, FLAMETHROWER + PSYCHIC): 8 code-built shots (attack kind 2 wide side shots of SALAMENCE, damage kind 3 on METAGROSS), 0 missing |
| XD-BFX r7 | XdBattleImport move rows' +0x13 `cat` | 18 rows: 0x164..0x167, 0x16E = 1 (physical), the rest 2 | Xd40Shadow takes the imported category (CAT_DEFAULT only on older caches) |
| XD-OPENING r6 | new `src/xd/Xd30Import.lua` (one collect + one finish line in XdImport) -> `xd_r30.lua` + `xd_open30/` | opening_event's type-0x14 banks lugiamouth (14 generators, 6 texture groups), shipsphere (16 / 8), shipleave (3 / 1), tractorbeam_rel (63 / 19) - they are GSparticle 3.2 (`.p32`, Xd18Ptcl's format), NOT GPT1 as the r6 note guessed; op_lensflare (type 0x22) raw 205,728 bytes; logo_nintendo / logo_gs (.gtx) | data only: XD-OPENING wires them (Xd18Ptcl.parse on the .p32 bytes; the lens flare's format is still undecoded) |
| XD-OPENING r6 | Xd22MovieImport patterns + `^movie_gs_logo$`, `^movie_tpc_logo$` | xd_movie22/gs_logo.000, tpc_logo.000 | data only (the boot sequence is XD-OPENING's) |
| XD-MENUS r49 | fight text code 0x09's argument byte: `MsgTable.decode(s, extra)` (shared, extra = nil for Colosseum), XdImport.MSG_ARGS30 = { [9] = 1 } | 20012 "Stop learning ..?", 20252 "1, 2, and... ... ... / Poof!", 20356, 20386 decode as text | Xd49Learn.fix9 keeps a run that starts with a plain character (< 0x100), so it is a no-op on cache 30 and still repairs a cache-29 table |

Not added: Shadow22-style messages (no XD consumer in this PLAN); the member gender / trainer class rows of the "next cache bump" table
(not queued for v30). Tests: tests/xd_round30_cache_test.lua (new, 26 checks; invented data).

## Round 36 r10 XD-CHAMBER (2026-12-23, -- xd36c10): the hologram's lights, the real layer, the camera from RAM (no cache change)

<!-- xd36c10 -->
* LIGHTS FROM CODE: the setup loads the stage DAT's own scene_data light sets (0x80089768, file | 0x400); Dolphin RAM: ambient
  0xB3B3B3, infinite white from below (1, -20, 1), infinite 0x32B68A (teal) from (-0.12, 29, -14.12), point 0x808080 at
  (11.8, 19.5, 24.1) (ref_br 0.99, ref_dist 4.72, STEEP). The cache has no lights for the hologram archives: the members were
  drawn unlit (flat, solid). `Xd36Chamber.HOLO_LIGHTS` / `litFor` / `drawLit` light them as GX's channel.
* THE REAL LAYER READ: Dolphin with the movie's skipEFBCopyToRam off (kit chamber1 py/seg_efb.py) puts the layer's copy in RAM
  (HSD format 0x45 = GX RGBA8, 0x80101A60): alpha 255, the members dim and teal-lit, the PARTICLES (aura flames, notes,
  motes) on the same layer. The ambient particles now draw into layer 2 (`opts.layer2Extra`). The 0x4F / 0x58 bytes (r9) are
  a debug print's 'O' / 'X'.
* CAMERA FROM RAM: the live CObj's eye is (0, 57.26, 141.69) (its view matrix, +0x90) - the 4th CV, not r4's 5th: `M.OVERVIEW`.
* The Shadow aura's generators and the ceremony's sequence at the member's scale (s.genScale + the joints' places, this draw
  only); the ceremony keeps the hologram layer in every phase (`Xd36Ceremony.HOLO_PHASES`), its close / after cameras 1.6 x
  farther (fitted when the members were 1.8 x).
* NOT DONE: the link quads (still hidden), the sphere's centre (at the feet), +601 / +631 / +226 effects, the top haze.
* <!-- xd36c11 --> r11: r_hole_rl's own lights READ (ambient 0, three point lights: `HOLO_LIGHTS_V[3]`); the layer added as
  is ("premultiplied": the real layer's alpha is 255); the ceremony's sequence on layer 2 at the box centre x the member
  scale (`Xd36Ceremony.SEQ_LAYER2` / `BOX_CENTRE`: the sphere on the body). The overview framing checked by overlay against
  Dolphin (kit chamber1 out/c11_overlay_framing.png). Still open: link arcs / middle haze, top haze, +601 / +631 / +226,
  motes, r_hole_A / C lights.
* <!-- xd36c12 --> r12: READ 0x801D42C4 (the generators' scale) = CLS[handle +0x50] only (x [r13 - 0x7AC4] = 1.0 when r4
  != 0); the handle's 2.8 (0x801D1DAC) is not part of it. The aura now: generator offsets at the size class, the
  billboards' sizes x the member scale (`Xd36Chamber.AURA_GENCLS`, SeqPlayer1 `s.genSizeScale`; size factor by eye) -
  violet wisps on the body as Dolphin (r11: a wide cloud). The ceremony's missing +601 / +631 streams and stars: x119
  gen 1's particle starts ~440 generators over 170 frames and keeps ~45 spent gen-24 generators alive (children
  alive), so Ps35's cap of 48 refused gens 32 / 33 / 36 / 39 / 40: `Ps35.MAX_GENERATORS` 256. The sequence starts 40
  frames after the overview returns (`Xd36Ceremony.SEQ_DELAY`, measured: Dolphin's sphere first shows at +416) and its
  tail runs into the purified view. Motes / notes at 2.5 x size (`AMB_GENSCALE`, by eye). r_hole_rl's clip 4 (the way
  in) carries only UV scrolls and three KONST pulses (parts 4 / 11 / 12, peak ~ frame 100): the +226 blue is NOT the
  stage's material animation (source not found). Sheets: kit chamber1 out/c12b_aura_zoom.png, c12d_timing.png,
  c12d_sbs_ceremony.png, c12j_sbs_rotate3.png.
* <!-- xd36c13 --> r13: the +226 blue ring / flash IS the stage: clip 4's KONST pulses (parts 4 / 11 / 12, peak at clip
  frame ~100) - the clip plays at 0.55 a tick from +40 (`Xd36Ceremony.DIVE_RATE` / `DIVE_START`; r2..r12: 1.0, peak at
  +136 unseen). The way-in camera keeps r2's 1.0-then-creep shape from +44 (`DIVE_CAM_START`, creep `TUNNEL_RATE` 0.3).
  From the sequence to the end one fixed view (`SEQ_VIEW`: the overview's direction, steeper, k 0.7; the sequence's own
  camera `SEQ_CAM` tried and rejected: too low, moving). Ps35's generator cap is now per system: Colosseum keeps 48,
  XD's GPT1 banks get `MAX_GENERATORS_XD` 256 (Xd18Battle; a scan of Colosseum's 350 banks: 1,125 of 8,873 descriptors
  run alone exceed 48, so raising it there would change Colosseum effects - left for a Colosseum Dolphin check).
  Sheets: kit chamber1 out/c13g_strip.png (whole ceremony), c13f_strip.png (+216..+356), c13r_aura_zoom.png.

## Round 36 r7 XD-CHAMBER (2026-12-23, -- xd36c7): the ring glow and the members' size from code (no cache change)

<!-- xd36c7 -->
* READ (FORMATS "Round 36 r7"): 0x802A9F58 / 0x802AA0E4 only configure layer 2 (render to a screen texture, clear after);
  the compositing pass is 0x8008902C on layer 6: the texture ADDED over the frame (SRCALPHA, ONE; z off). The members are
  on layer 2 only (Dolphin RAM), drawn before layer 0. Ported (Xd36Chamber.LAYER2): members drawn alone into their own
  canvas, added over the stage; M.PALE retired (kept for LAYER2 = false); Michael (layer 0) drawn before the members. The
  ceremony's solid phases unchanged.
* MEMBER SIZE READ: 0x80089918 -> 0x8001EDF4: s = 22 x CLS[size class] / (species k x max(box x, box y)). The port's
  bind-pose bounds give 3.280 / 2.764 / 2.430 / 3.211 for EEVEE / TEDDIURSA / MAREEP / WOOPER against Dolphin RAM's 3.279
  / 2.808 / 2.432 / 3.174. The by-eye 1.8 retired (M.NATIVE_K only when a model has no bounds). The Shadow POKeMON's
  species lift (0x800899D4) ported (ASSUMPTION: as a world offset).
* NOT DONE: Michael's extra layer 9; r_hole_A still falls back to r_hole_rl (no pad groups found, as before).

## Round 36 r6 XD-CHAMBER (2026-12-23, -- xd36c6): Reverse Mode's aura, the particle depth (cacheVersion 28, no bump)

<!-- xd36c6 -->
* 0x8013FDA4(mon, 0x3E) READ: 0x3E is the Reverse Mode status (FORMATS round 7); its kind 0xC8 (0x8013CE9C) goes to
  0x8014AB1C (the Shadow record's state). A Shadow POKeMON in Reverse Mode (m.reverse7) gets event 0x87 wzx_hyper_pokemon.
* The chamber and the ceremony pass app.vp and the depth to SeqPlayer1 (XD-BFX's fix): the ceremony's wzx_relive_main
  particles now draw (+476: the sphere's sparkles and glow). Still missing against Dolphin: the +601 / +631 streams and
  stars, and the chamber's ambient notes / stars / streaks (sequence alive, no error, nothing visible).
* Member size: the attach nodes' posed world scale is 1 under the running clip (the whole chain): no size factor in the
  stage. The 1.8 stays by eye.
* NOT DONE: the render layer's compositing (0x802AA0E4 / 0x802A9F58) - the ring's pale pass stays RECONSTRUCTED.
* Sequence camera rates (BFX: 1 frame a tick in battles): the chamber's cameras are played by 0x801971C8 at 0.5
  (0x800EBE28(cam, 0.5), read); the ceremony's own wzx_relive_main camera is not followed (SEQ_CAM false). Unchanged.

## Round 36 r5 XD-CHAMBER (2026-12-23, -- xd36c5): the Shadow POKeMON's aura from code (cacheVersion 28, no bump)

<!-- xd36c5 -->
* 0x801D24AC -> 0x801D6FAC is NOT a look: it picks the .pkx motion record (+0x9C + 0xD0 x mode) and plays its first clip.
  The Shadow POKeMON's look is 0x80089B64's 0x801D0298(h, event, 4, 0): battle event 0x25 (xd_r17 events -> wzx_dark_pokemon;
  0x87 = wzx_hyper_pokemon when 0x8013FDA4(mon, 0x3E), flag not read) while the set is not ready. Ported: the sequence runs
  on the Shadow POKeMON (S:ambient) and its colour commands tint it (SeqPlayer1.colours, as the ceremony); r2's by-eye violet
  pass retired (M.AURA_FALLBACK brings it back). Its particles (the purple flames) do not draw - like the ambient events'
  notes / stars / streaks (wzx_relive_01 .. 03: alive, 1 .. 6 systems, nothing on screen) and wzx_relive_main's x119:
  the shared particle generator (XD-BFX, xd40b).
* The render layer 0x80089670: 0x80102404(0, 0, 0x45, ..) makes a screen-size texture (format switch 0x44 .. 0x46 -> 8),
  layer 2 (0x802A9D20(2)) is drawn into it (0x802A9F58) and composited (0x802AA0E4 flags 1, 1, 1); the compositing pass
  itself is not read: the ring's pale pass stays RECONSTRUCTED.
* The overview camera's spline end: the 4th point (= the file's rest eye, r4's first run) frames farther than every
  Dolphin frame of r_hole_B (f0 .. f3, cc1, cb2); the 5th (0, 40.52, 130.38) agrees. Members on r_hole_B still draw smaller
  than Dolphin's (the 1.8 stays by eye).

## Round 36 r4 XD-CHAMBER (2026-12-23, -- xd36c4): attach nodes, the camera, the ceremony's keys (cacheVersion 28, no bump)

<!-- xd36c4 -->
* THE CEREMONY COULD NEVER END: Xd36Chamber's S:press swallowed every key while the ceremony ran, so the line 50503 never
  closed and the purification never happened in r1 .. r3 (the harness showed "ended 0"). Keys now reach Xd36Ceremony:press;
  the harness run purifies (ended 1, the SET's Shadow slot empty).
* ATTACH NODES READ: 0x800FC918(copy, J) = the J-th joint of a depth-first walk (0x80252E40 + 0x80101044); the tables
  decode to ring pad p -> J = n + 1 + p, the Shadow POKeMON -> J = 2n + 2 for every variant. The port's skeletons are
  depth-first, so `Xd36Chamber.attach` finds the group root r with those nodes (pads at radius 45, the Shadow's on the
  axis at y 20). Members now stand on the game's nodes; the Shadow POKeMON on the middle at y 20 above Michael (Dolphin).
  The nodes' scale is 1: the members' extra 1.8 stays RECONSTRUCTED (by eye; not from the nodes).
* CAMERA: the chamber cameras' CObj aspect 1.18 (+0x34) now used. r_hole_rl's loop camera read as is matches Dolphin's
  ready stage (c3) without a fit. r_hole_A / B / C's loop camera rides a WObj path (track type 4, not decoded by
  EventCamera); its end CV (0, 40.52, 130.38) is taken (ASSUMPTION: the last CV) - close to r1's fit, which is retired.
* THE "ARC" PARTS are not the ring's arcs: drawn red without depth they are the glow quads round the middle column (the
  blue / white glow above the Shadow POKeMON), coloured per link from code. Dolphin's curved blue streaks round the ring
  and the notes / stars are still missing (the latter: the particle generator, XD-BFX).
* NOT DONE: the hologram look (the render layer 0x80089670 and the Shadow mode 0x801D6FAC not read); a new Dolphin run
  (frames/c3 0 .. 60 already show r_hole_rl ready: used as the reference).

## Round 36 r3 XD-CHAMBER (2026-12-23, -- xd36c3): the hologram module read (cacheVersion 28, no bump)

<!-- xd36c3 -->
* READ (FORMATS "Round 36 r3"): the hologram is start.dol 0x80086A54 .. 0x8008A100. The STAGE depends on the set
  (0x8028D4E4): ready -> r_hole_rl, else the ring's TEMPO sum: 0 -> r_hole_A, 0x60 -> r_hole_C, else r_hole_B. Every
  Dolphin reference with heart 1000 shows r_hole_B - r1 / r2 compared it with r_hole_rl (the "beams too bright").
  `Xd36Chamber.variant` / `VARIANTS` (model, camera, ambient event), falling back to r_hole_rl.
* The ambient sparkles: one event per variant (0xF0 / 0xF3 / 0xEF) at the origin (r1 / r2 played all three at y 5).
* The links' light arcs coloured from code (`linkSlots`: 0x8032E548's blue / light blue / white by link level), one
  sub-part per quad of the group's arc part. ASSUMPTION: the quads are in slot order.
* Michael (rinto_0000) in the middle, clip 3 at half speed, hidden 0.3 s into the ceremony's camera.
* The members at their own .pkx size (code: attached with the joint's scale) x 3 (RECONSTRUCTED: the attach node's
  scale is not read); r1 / r2 drew every one 10.5 units tall.
* The ceremony's code timeline (0x80087EEC) checked against Dolphin's: 378 frames camera -> sequence (measured 376).
* The Shadow POKeMON's menu has ROTATE (53522, Xd20Chamber.rotate).
* NOT DONE: the hologram LOOK (the members' translucent glow) - the module calls no GX itself; the GS draw path is not
  read, the pale / violet passes stay RECONSTRUCTED; the port's reading of cam_r_hole_*_loop frames the stage higher
  and farther than Dolphin (the r1 fit stays); the tunnel's blue ring and the close look's teal swirl; the sphere /
  rays / sparkles of wzx_relive_main (the shared particle port, XD-BFX xd40b).

## Round 53 XD-MENUS (2026-12-23, -- xd53m): r52's re-films, the sim hold, the PC pages vs Dolphin (cacheVersion 31, no bump)
<!-- xd53m -->
* RE-FILMED (kit xd/menus51, run t53a / t53b, new tmp/ink53.py: Dolphin 640x512 squeezed to 480, the port's 4:3 view):
  OPTIONS' help ink 91..520 = Dolphin t50opt f400 (HELP_DX52 kept). NAME SCREEN: the words were 6 px LOW (r52's "above"
  used another mapping) -> XdName.FONT52.ink 4; the X / A / B discs 15 vs Dolphin's 20 px -> HINT50 h 25 (centres kept),
  text x -2; the X hint's page name now in its own font (page52raw was never set). t53b: every word within 1 px of t49kbd f300.
* SIM HOLD: Xd41Text.SIM_HOLD 2.0 -> 85 / 60 s (Dolphin s50c: fade start f280 -> command f365). FILMED o53a: the command
  24 harness frames after the fade (o52b at 2.0 s: 34) = ~1.41 s game time; sheet out/r53_sim_sbs.png (counted in frames:
  the loaded machine's wall times are ~0.37 s a shot).
* SWEEP of the XD screens vs Dolphin. Filmed before: START / PARTY / BAG, P*DA top / card / sub-pages, the bag's TOSS
  quantity, PC top / box, MART, learn, ITEM STORAGE deposit, title / OPTIONS / name, SAVE, the sim. NEW (Dolphin
  mov/g53item from g48pcw -> frames/g53item): the PC top page (f1660), the ITEM STORAGE menu (f540), WITHDRAW's list (f820,
  empty PC: the ITEMS pocket with Cancel + "Return to the PC."). NOT REACHABLE in a Dolphin state: reading an e-mail
  (pda0's e-mail is a blank poked row), the Battle CD menu, the Mt. Battle / Orre Colosseum desks, TOSS from the PC.
* PC PAGES' WORDS (Xd49PcTop.FONT53): Dolphin draws the question + rows bold and compact (font 1); the port drew font 0
  x 1.08 (thin, wide spaces). Now font 1 x 1 (RECONSTRUCTED: the window's own font - the texts carry no code 7); run i53b:
  x / y within ~1 px of Dolphin. The red cursor dot 16 -> 22 (Dolphin ~20 px; after i53b, not re-filmed).
  Sheets out/r53_items_sbs.png (before), out/r53_items_sbs_b.png (after). STILL: the pocket view's words (Xd11Bag) thinner than Dolphin's.
Tests: tests/xd_round53_menus_test.lua (new; git add -f).

## Round 52 XD-MENUS (2026-12-23, -- xd52m): XD's half-cell spaces, code 7's kept font id, the sim's first shot / push-in, element 0xF6 (cacheVersion 31)

<!-- xd52m -->
Kit scratch_claude/xd/menus51 (appdata31 = shared_xd31; run51.ps1 through runlock).
* SPACES: `GameUi.SPACE_HALF_XD` (an XD-only branch in G:halfSpace): XD's renderer 0x8010A144 advances a space by
  cell >> 1 like Colosseum's (Dolphin t50opt: help lines 445 / 430 px = half-cell spaces; 426 / 414 with the glyph's).
  tests/colosseum_uifx1_test.lua updated (the XD check now expects cell / 2; the switch off = the glyph's).
* CODE 7 on cache 31: Xd51Font.parse reads "\1\7\1" .. char(0xF0 + id) (xd31c's form), `font7` / `resolve` (fonts the
  cache lacks - 2 / 3 / 4 - fall back to 1, the nearest cell); Xd22Options and the name screen use it. XdName.text50: a
  code-7 word (cache 31: "Your name?", SET, BACK, DONE carry font 1) draws once in its font at scale 1 (N.FONT52);
  the r50 double-draw stays only for words without a code 7 (the X hint's page name).
* SIM: Xd50Sim.BACK1_52 / UP1_52 = 80 / 46 (the first shot was ~1.35 x close), CREEP 0.3 over CREEP_T = 75/60 s
  (Dolphin s50c: METAGROSS ~25% larger from the cut f290 to f340). RECONSTRUCTED, compared by wall time (kit
  out/times_TAG.txt: the harness's frames are not 60 Hz).
* ELEMENT 0xF6 READ: shown iff 0x80157B5C(0, 0x0E, 0) = bit 0 of the halfword at save section 1 + 0x40 ([r13 - 0x4728]
  + 0xA0 + 0x40; 0x801CEFB4 section 1 -> 0x801CF30C +0xA0, 0x80157774 +0x40, 0x80157728 the bit test). start.dol only
  clears those 16 bits (0x80157F60's loop through 0x801576DC); bit 0 is 0 in every state read (story 80, ~395, Gateon,
  the opening) - never shown in the played story, so the port draws nothing. A script / REL setter not searched.
* FILMED (runs t52b / o52b, cache 31; kit out/r52_name_sbs.png, out/r52_sim_sbs.png): the title's help line now spans
  Dolphin's ink exactly (67 .. 511); the name's words in font 1 read Dolphin's weight; the sim's first shot frames
  SALAMENCE at Dolphin's size, the push-in reaches Dolphin's f340 size. Tweaked after, not re-filmed: O.HELP_DX52 -5,
  N.FONT52.ink -2. STILL: the sim's hold (Xd41Text.SIM_HOLD 2.0 s) outlasts s50c's 1.42 s fade-to-command.

## Round 51 XD-MENUS (2026-12-23, -- xd51m): the text codes 0x07 (font) / 0x53 (align), r50's re-films (cacheVersion 30, no bump)

<!-- xd51m -->
Kit scratch_claude/xd/menus51 (lean copy of menus50; every LOVE run through runlock: run51.ps1).
* CODE 0x07 READ: the control-code table 0x80404710 row 7 (flags 0x18) -> 0x80154AC4: the argument byte = a font id
  (slot +0x20), 0x80107200 looks it up in the font list ([r13 - 0x7AD8] + 0x20; ids 0 / 1 / 3 / 2 / 4 = cells 22 / 18 /
  18 / 13 / 13) and sets the spacing (11 for font 0, 6 for 1 / 3). Row 0x53 -> 0x801536F0 / 0x80107050: 0 left, 1 centred,
  2 right. The title's and OPTIONS' labels carry 0xFFFF 07 01 (RAM, title state) = font 1: Dolphin's "bold and larger"
  words. Measured scale 1 for both fonts (CONTINUE 107 px = font 1's 110; help lines 445 / 430 = font 0's 448 / 434).
  Ported: new `src/xd/Xd51Font.lua` (parse / draw), XdTitle's capsules + help line now in the disc font (they were
  LOVE's), Xd22Options' code-7 labels in font 1 x 1, its help x 1. RECONSTRUCTED: "\1\7" = font 1 - the v30 cache
  (MsgTable.ARG_BYTES) drops the argument; a later cache should keep it (arg 0 in dialogue, 3 in chamber / summary
  labels, 2 / 4 in battle data). The y offsets (T.LABEL_DY51 / HELP51, O.TEXT_DY51 / HELP_DY51) by ink measurement.
* FINDING (not changed, shared file): GameUi:halfSpace excludes XD, so XD's spaces advance the glyph's width, not
  cell / 2 as 0x8010A144 does - font-0 lines draw ~4% narrow (help 426 vs 444 px).
* RE-FILMED: the learn HUD (run l51a, kit out/r51_learn_hud.png): only the gaining box from "gained" to the next command
  (the ENDS rule holds). The title / name (run t51a, out/r51_title_sbs.png): r50's black t50b was an empty capture
  (189-byte PNGs from a hidden window), not the game; the name's X / A / B discs show. The sim's first seconds (runs
  o51a / o51b vs s50c, kit out/r51_sim_sbs.png): after the cut METAGROSS was ~1.4 x Dolphin's size - Xd50Sim.BACK51 /
  UP51 = 170 / 66 (RECONSTRUCTED) now match; STILL: the first shot frames SALAMENCE too close, Dolphin's creep is
  stronger (~25% by f340).
Tests: tests/xd_round51_menus_test.lua (new; git add -f).

## Round 50 XD-MENUS (2026-12-23, -- xd50m): the HUD while EXP / levels / moves run, "Lv 43+", the foe Shadow's gender, title OPTIONS filmed, the name screen's glyphs, ITEM STORAGE's pocket view, the sim's first seconds (cacheVersion 30, no bump)

<!-- xd50m -->
Kit scratch_claude/xd/menus50 (lean copy of menus49 on appdata30 = shared_xd30; Dolphin frames of menus49 read in place).
* THE EXP CHAIN's HUD (new `src/xd/Xd50Hud.lua`; lines in XdBattle.new, Xd26Hud.box / draw, XdBattleHud): Dolphin l49c / l49d
  (menus49): from "gained EXP. Points!" on ONLY the gaining member's box shows (no foe boxes - the next foe stands boxless - no
  ball rows); the box keeps the OLD level while the bar fills, the level ticks at the bar's top (Lv 23, the new max HP, the
  bar full + white flash f172 .. f184, held ~32 frames, then empty), "grew to" ~36 frames later; a second level waits until
  the first level's lines / learn are over. Ported: "xd50bar" events woven between Battle19's lvl19 events (M.steps /
  M.weave), the box reads M.view (shown level / EXP / max / flash), the chain ends on the next command / switch / appear /
  hp / motion / faint / end. No empty message box in those gaps. RECONSTRUCTED: the fill speed (one bar a second). Sheet
  kit out/r50_learn_hud.png (run l50a: before the ENDS fix the foe boxes came back at "trying to learn").
* "Lv 43+" (start.dol 0x800166E0 -> 0x800174E0, READ): a Shadow POKeMON's box (+0x29 != 0, 0x8014AEB8 = a Shadow id not
  purified) draws message 0x4443 ("\1\7+", xd_r13) right-aligned in the level element and the level left of it (the Shadow
  row's level, 0x8014B00C -> deck row +0x02). Element 0xF6 (the 12 x 12 picture at 63, 41 of the foe box) is shown only when
  0x80157B5C(0, 0x0E, 0) - not ported. RECONSTRUCTED: the "+"'s spacing (M.PLUS_K, measured on xd31d d395g1).
* FOE SHADOW GENDER: the Shadow's story deck row has +0x1E / +0x1F = 0 (no tail in xd_r24), so every foe Shadow showed male;
  Dolphin d395g1 SWELLOW female. `Xd50Hud.shadowGender` (Xd24Story.installNatures): a fixed roll per Shadow id on the species'
  ratio (RECONSTRUCTED: the game's PID for it not traced).
* TITLE OPTIONS FILMED (kit menus50 mov/t50opt from menus49 states/s2.sav, frames/t50opt): the title's capsules are a ring
  for DOWN - NEW GAME -> CONTINUE -> OPTIONS (a third down stays); r49's movies pressed B first (back to PRESS START: the
  "different each run"). `XdTitle.NAV.new.d` = CONTINUE. OPTIONS rows / help lines / EXIT / back match (sheet
  out/r50_title_sbs.png); STILL: the "\1\7" text reads BOLD and larger in Dolphin (title capsules, OPTIONS labels) - the
  port's font 0 is the regular weight (the game's code-7 draw not read).
* NAME SCREEN (XdName.hints50 / text50, Xd10Menu.glyph): the X / A / B hints are uv_cmn_help_00's discs (X by place - the
  top-left part; A / B by place when the colour test misses) with a dark band, the words and "Your name?" in font 0 drawn
  bold (twice, 0.9 apart: RECONSTRUCTED) - LOVE's font before. Measured on t49kbd f300.
* ITEM STORAGE (new `src/xd/Xd50Pc.lua`; lines in Xd20MenuPc itemList / key / draw, Xd11Bag's cancel label): Dolphin g49item
  f760 (Deposit): the bag's pocket screen on the black + circuits ground, "Return to the PC." (pocket_menu 15031) on Cancel,
  the PC's "Cancel" (15290). Ported: the chosen pocket's list (left / right = the pocket), Xd11Bag's view over Xd48Pc's
  ground, the quantity asks in the help window + window 0x2F's three digits. RECONSTRUCTED: WITHDRAW / TOSS use the same view
  over the PC's items (not filmed: the save's PC is empty). Sheet out/r50_items_sbs.png.
* THE SIM BATTLE's FIRST SECONDS (new `src/xd/Xd50Sim.lua`, one line in XdBattle.new): filmed densely (kit menus50: open1's
  o1 start -> states/s50a.sav (the opening's last sea shot) -> one A -> frames/s50c): black, a ~10-frame fade in on a shot
  from behind SALAMENCE (stands behind METAGROSS), a cut at f290 to a shot from behind METAGROSS (canyon rock behind the
  player's side) that creeps in, the command at f365. It is ONE stage (stands one side, rock pillars the other) - no stage
  change. Ported on the sim47 hold: the fade + the two shots (RECONSTRUCTED places / creep, by eye). The "|" capsule
  bottom-left in r47 = the empty message box (XdBattleHud): not drawn in the hold.
* NOT RE-FILMED after their last tweak: the chain's ENDS rule (run l50a predates it), the name screen's A / B by place + bold
  (run t50b went black from OPTIONS' back on - unexplained, t50a with the same steps was fine), Xd50Sim's enlarged distances.
Tests: tests/xd_round50_menus_test.lua (new; git add -f).

## Round 49 XD-MENUS (2026-12-23, -- xd49m): the level-up move asked IN the battle, the PC's top page / details, the mart's SELL, the name keyboard (cacheVersion 29, no bump)

<!-- xd49m -->
* IN-BATTLE "FORGET A MOVE" (new `src/xd/Xd49Learn.lua`; one line each in XdBattle (data: the text fix; draw: over the HUD),
  Xd24Story.install; Xd48Learn.ON = false). Filmed in Dolphin (kit xd/menus49: xd31d's d395g1 re-poked - EEVEE Lv 22 one EXP
  short of 23 / QUICK ATTACK, ALAKAZAM's HP 1, an OnFrame HP lock; movies l49a .. l49g, l49n): grew -> 20008 -> 20009 -> 20010
  "Delete a move to make room for X?" in the battle's line box + window 0x35 at its own place (450, 192); YES: fade to black,
  the move-replace screen (the summary's MOVES page, Xd35Learn's) fades in; a pick: back to the battle, 20252 "1, 2, and...
  ... ... / Poof!", 20011 "forgot", 20253 "And...", 20007 "learned"; NO: 20012 "Stop learning X?" YES -> 20013, NO -> 20010.
  r48's after-the-battle chain is off. Sheets out/r49_learn_sbs.png, r49_learn_no.png. RECONSTRUCTED: the fade lengths, B /
  NEW on the screen -> 20012 (not filmed), touch rows.
* FIGHT TEXT CODE 0x09 (Xd49Learn.fix9): the code carries one argument byte (Dolphin RAM "ff ff 09 20 00 53 ..."); the import
  read none, so 20012 / 20252 / 20356 / 20386 came out as CJK-looking text. Re-read at load (XdBattle.data); the cache keeps
  the misread text until a re-import (FOR THE NEXT CACHE BUMP: fix the decoder; other tables with code 9 not checked).
* LINES THAT WAIT (Xd41Text): fight lines ending 0x02 / 0x03 hold until A like r42's 0x6D (Dolphin l49c .. l49g); the page
  arrow only on 0x03 / 0x6D ("gained", "forgot" show it; "trying", "four", "learned" do not).
* PC TOP PAGE (new `src/xd/Xd49PcTop.lua`): the full-screen pink "PC -PERSONAL COMPUTER-" page from pcbox_menu's
  uv_psc_top_00 / 01 / 03 pieces: three rows (no SAVE), the question capsule, rails, the circuits; ITEM STORAGE the same page
  with "Item Storage" and four rows (Dolphin g49item). RECONSTRUCTED: the layout measured on g48pcm f241 / g49item f600 (the
  window is in the pcbox REL, not read). Sheets out/r49_pc_sbs.png, r49_pcitems_sbs.png.
* PC DETAILS (new `src/xd/Xd49Pc.lua`, lines in Xd20MenuPc / Xd27Pc): the info panel from window 0x80's text elements (type
  badge centred for one type, nickname, species, "Lv" 15317, the held item's icon 0x1DC + name only when held - "None" and the
  always-on icon gone), the marks only with a member, the column under the picture black, "Party POKeMON" white; "Continue BOX
  operations?" in a small Yes / No window (15327 / 15328) + a line box at the right (measured on g48pcm f1381; not dimmed).
* MART: no page arrow on a line ending 0x02 ("Thank you very much."); SELL (Dolphin g49s2): no X MOVE / R SORT, the list
  window's coin plate (elements 106 .. 110) for the money. Sheet out/r49_mart_sbs.png.
* DOUBLES HUD (r48) filmed in the port (battle 395): out/r49_doubles_hud.png - no turn box, ball rows above, the target's red
  outline, the dimmed windows as Dolphin d395g1 / g3.
* NAME KEYBOARD (Dolphin t49kbd from xd11's s3): the stripes now red (the tile's intensity; its own colours are cyan, the red
  tint had left it navy-black), Michael nearer / higher. Sheet out/r49_name_sbs.png. STILL: the hint glyphs (X / A / B
  capsules) and the bold title font; title OPTIONS not filmed (xd11's s2 state replays differently each run).
* NOT DONE: the sim battle's canyon stage + slow pan + the "|" capsule; ITEM STORAGE's withdraw / deposit lists (Dolphin: the
  bag's pocket view over the circuits); the in-battle question's HUD differences seen (the foe boxes / next foe's box shown,
  the HUD level jumps to the final level before the lines).
Tests: tests/xd_round49_menus_test.lua (new, 45).

## Round 48 XD-MENUS (2026-12-23, -- xd48m): the P*DA's row bar, MART / PC filmed in Dolphin, the PC box screen, XD-STORY's doubles HUD and in-battle move relay (cacheVersion 29, no bump)

<!-- xd48m -->
* START's FIELD: already halved (r47's Xd47Pda.dimField): measured port 99.8 -> 50.2 (x 0.50), Dolphin p44 f20 -> f60 73.7 -> 36.6
  (x 0.50) on the left 250 columns (kit xd/menus48 out/r48_start_dim.png). The r47 sheet only looked undimmed: the port's
  field there is the bright M5_out, Dolphin's the dark lab. No change.
* P*DA ROW BAR (new `src/xd/Xd48Pda.lua`, one line in Xd21Pda): window 0x6B's rows carry no bar part (the callback draws it).
  Measured per scanline on Dolphin p44 f451 / 851 / 1301 / 1700: the bar fills the row's strip between the card screen's rim
  (the right edge of a circle round (205, 238) r 181: Shadow Monitor's left end slants 357 -> 371, Cancel's 366 -> 349) and the
  right screen's rim (circle (488, 241) r 123: Mailbox 607, Cancel 582 -> 558); colour (78, 118, 72). The port's fixed
  150-wide rectangle ended ~80 px short. The rows' text sat 6 px low and ~6 % narrow (Shadow Monitor 157 vs 167 px): now
  Dolphin's tops / widths to a pixel (Xd48Pda.rowText; RECONSTRUCTED: measured). Sheet out/r48_pda_b.png.
* DOLPHIN MART / PC (kit xd/menus48): XD-OPENING's way works - open1's w180.sav (story 180, the floor warp to M6_junk_1F
  already asked) re-poked with `tools/xdram.py states/w180.sav OUT warp=154,0` (M6_pc_1F) / `warp=156,0` (M6_shop_1F), then
  py/seg.py waits for the floor (states g48pcw / g48shopw, movie-position-0). r47's m1-based pokes failed because m1 is not
  in the field's idle state the floor manager reads. Movies: mov/g48pcm (the PC: menu, POKeMON STORAGE, cursor, L / R, the
  party panel, B -> "Continue BOX operations?"), g48box (all eight boxes), g48mart (the clerk, BUY, quantity, YES / NO,
  thanks, BUY / SELL / QUIT). py/seg.py gained `--min S` (static menus read as the movie's end).
* MART (sheet out/r48_mart_a.png): layout, list, quantity dial, confirm and thanks already match. Fixed: the money with
  commas ("4,900"; Xd30Mart's 0x6E) and the clerk's lines keep the speech-bubble mark (Xd20MenuMart.say: \1Y = U+2031 as
  Xd47Talk). STILL: SELL not filmed in Dolphin (the movie's B presses quit); the port's "Thank you very much." shows the
  page arrow (Dolphin none).
* PC BOX SCREEN (new `src/xd/Xd48Pc.lua`; sheet out/r48_pc_sbs.png): the screen now sits on Dolphin's black ground with
  pcbox_menu's circuit quarter uv_psc_top_01 (mirrored, hub at the top centre) instead of the field; the picture box is black
  with uv_psc_top_02's stripes quarter mirrored four ways; the cursor is the catch ring (four white arcs with gaps + the red
  dot of uv_rlv_psc_catch_cursor) drawn after every cell (the next cells' wallpaper had covered it); the right capsule's
  "Cancel" (15318); the wallpapers of all eight boxes from Dolphin (Xd27Pc.WALL48 = 2, 1, 3, 0, 4, 5, 6, 7 - box 2 is the
  blue dots); B on the boxes asks "Continue BOX operations?" (15326) YES / NO (NO -> the PC's menu, Xd20MenuPc.CONTINUE48).
  RECONSTRUCTED: the backdrop / stripes placement, the ring's width / gaps (by eye).
  STILL DIFFERENT: the PC's TOP page - Dolphin shows a full-screen pink "PC -PERSONAL COMPUTER-" page (uv_psc_top_00 / 03
  art: ACCESS WHICH SYSTEM? and POKeMON STORAGE / ITEM STORAGE / EXIT, no SAVE) where the port shows a field menu + talk box
  (its window lives in the pcbox REL, not read); the left info panel (Dolphin: type badge NORMAL, name, nickname, gender,
  Lv - the port: name / Lv / item); the continue prompt's box (Dolphin: "Yes / No" window 0x?? on the right half, the line
  in a box at x 180..385); ITEM STORAGE not reached in Dolphin.
* XD-STORY r32 RELAY, DOUBLES HUD (new `src/xd/Xd48Hud.lua`, lines in Xd26Hud / XdBattleHud): the targeted foe's HP box gets a
  red rounded outline and the bottom windows dim to half while the target is picked (Dolphin xd31d d395g3); the turn box
  shows only where the command window carries GIVE IN (sim / tutorial / Bingo / kinds 6 / 7 - Dolphin's story battles 224 /
  395 show none, the sim shows it); the doubles' ball rows use 0x42 / 0x44 (above the first boxes, as Dolphin 395) instead of
  0x43 / 0x45. Unit-tested only (no port double filmed this round).
* XD-STORY r32 RELAY, IN-BATTLE LEVEL-UP MOVE (new `src/xd/Xd48Learn.lua`, one line in Xd24Story.install before Xd25Evo): in
  an XD battle the four-moves case no longer opens Battle20's Colosseum forget menu (30007 / 30008 + the port-skin list): the
  move is kept and XD's own chain (Xd35Learn: 50026 + window 0x35, the move-replace screen) runs right after the battle,
  before the evolutions. RECONSTRUCTED: the game asks during the battle; not filmed.
* NOT DONE this round: the title OPTIONS / name keyboard boot movie; the sim battle's canyon stage + slow pan; the game's own
  P*DA camera / lid-hide call.
Sheets (kit xd/menus48 out/): r48_pda_b.png, r48_start_dim.png, r48_mart_a.png, r48_pc_sbs.png. Tests:
tests/xd_round48_menus_test.lua (new, 33).

## Round 47 XD-MENUS (2026-12-23, -- xd47m): the P*DA against Dolphin (part 3), the speaker mark, TOSS's quantity, the sim battle's start filmed (cacheVersion 29, no bump)

<!-- xd47m -->
* P*DA TOP PAGE (new `src/xd/Xd47Pda.lua`): pda_model's PART 4 is the lid's inner ring round the card's screen AND the
  sphere that showed between the memo's grid and list (the h45a / h46 part sweeps) - left out with parts 2 / 3 on the top
  page and the sub-pages: the olive screen now reaches the lamp rim as Dolphin p44 f451, no ring under the card's text.
  THE LIT LAMP: part 15 = the four lamp caps; the chosen row's whole cap is lit pure green (the caps drawn alone into the
  stencil - XdPda.drawDevice44's new DEV44.noBlit - cut to a disc round the lamp) with a soft glow; the others stay the
  model's dark green (0, ~89, 0 = Dolphin). THE CARD: labels in font 1 condensed (x 0.8), values / name font 0 at 22,
  tops at Dolphin's (labels -2, values -6 from the element's y), the ID number from x + 25 (Xd21Pda.CARD47).
  THE FIELD BEHIND: Dolphin halves the field as START opens (p44 f20 -> f60, top strip 63 -> 31) and keeps it so under
  the P*DA: START (Xd7Ui bag.draw) and the P*DA top page now draw black at 0.5 over the field (START fades it in 20 frames).
* STRATEGY MEMO: the grid (0x7F elements 173..184, texels (102, 255, 255) a <= 182) drawn at 0.72 of its alpha - its
  top 5 % now (40, 142, 140) vs Dolphin f1051 (44, 146, 140) (RECONSTRUCTED: measured, the game's TEV not read); the
  list's eight row bars (part 381) shown again under the green chosen row (Dolphin's row lines; Xd46Pda.MEMO_ROWS47).
* SPEAKER MARK (new `src/xd/Xd47Talk.lua`, one line in colosseum/field/FieldNames.vars for XD fields only): \1Y with no
  known name = message 6002 = U+2031, start.dol font 0's speech-bubble glyph: "<bubble>: Yes, sir!" as Dolphin open1 o1
  s00126 (the lab's line after the sim). A known name (XdFieldScripts.speakerName) still wins. XD-OPENING's relayed "lab
  lines wrap / truncate differently": filmed printed (kit out/r47_lab_talk_sbs.png) - the box, its place and every line
  break match Dolphin; the Dolphin frames were still typing (A mashed), the only real difference was the missing mark.
* TOSS's QUANTITY (new `src/xd/Xd47Bag.lua`, Dolphin kit xd/menus47 mov/t47 -> frames/t47 from m1): TOSS closes the item
  window, the bag shows "Toss how many?" (pocket_menu 15018) and start.dol's three-digit WINDOW 0x2F (x 502..618, y
  277..338; the arrows part 99 only on the chosen digit), 001 on the ones digit, up / down dial it (1 .. the count, wrap),
  left / right pick the digit, A tosses that many, B back to the bag; touch: the box's upper / lower third = up / down,
  the middle = A, outside = B. X MOVE / R SORT are hidden under the item window and the prompt (Dolphin f661 / 841).
  RECONSTRUCTED: a confirmation after A (not filmed).
* SIM BATTLE START FILMED IN THE APP (kit out/r47_sim_intro_sbs.png before, r47_sim_intro_sbs2.png after; Dolphin open1
  o1 f2040..2220): the port still played both send-outs (the trainer's throw, METAGROSS / SALAMENCE close-ups) with the
  HUD up. Now (Xd41Text.simOut47) the two "appear" events are one "sim47": both POKeMON out at once, the HP-box roster
  filled, NO HUD (Xd26Hud: me.sim47) for SIM_HOLD 2 s, then the command. STILL DIFFERENT: Dolphin fades in from black on a
  slow pan over the canyon stage; the port uses its idle camera (odd close views on the arena stage) - the stage choice
  and the pan are not read; a small dark "|" capsule shows bottom-left in the port's first frames (not identified).
* NOT DONE: MART / PC / the name keyboard / title OPTIONS in Dolphin - xdram / ck2dol story + floor-warp pokes (rid 101 =
  M1_pc_1F, entry 0) into m1 and a START-closed m1 state did not change the floor (the lab stays; kit states pc47*.sav,
  shots/pc47a / pc47b.png); the title's OPTIONS / name keyboard need a boot movie (none made). The game's P*DA camera
  and lid-hide call: not read (part 4 / 3 / 2 hidden by index, RECONSTRUCTED).
Sheets (kit xd/menus47 out/): r47_pda_sbs.png, r47_toss_sbs.png, r47_lab_talk_sbs.png, r47_sim_intro_sbs.png,
r47_sim_intro_sbs2.png. Tests: tests/xd_round47_menus_test.lua (new), xd_round46_menus_test (TOSS / part 4 / rows / sim).

## Round 46 XD-MENUS (2026-12-23, -- xd46m): the P*DA's sub-pages from their windows, lamps, field, card; the bag's item window, X MOVE / R SORT; SAVE; the last LOVE fonts (cacheVersion 29, no bump)

<!-- xd46m -->
* P*DA SUB-PAGES (new `src/xd/Xd46Pda.lua`, one line in XdPda:draw): start.dol's element group 4 holds them - 0x77 the title bar
  (the page titles as uv_pda_all_00 pictures, B CANCEL 15185, L / R SORT 15224), 0x74 the SHADOW MONITOR table (POKeMON / HEART
  GAUGE / LOCATION 15366..15368, ten rows), 0x78 + 0x7F the STRATEGY MEMO (list, grid of uv_pda_all_01, "No. met" 15199), 0x6E /
  0x6F the MAILBOX list / one e-mail (Subject 15176 / Sender 15175). Drawn through Xd21Win over pda_model's clip 6 (the left
  screen's close-up, Dolphin p44 f530+) with the lid (part 3) and hub (part 2) left out, played in over 0.4 s. The memo shows the
  chosen species' model on the grid (Xd11Summary.drawModel). RECONSTRUCTED: which elements a page keeps (the windows' callbacks
  not read), the fills' colour, the heart gauge's bars, the page camera (eye (0, 2.2, 58), fitted on f601).
* TOP PAGE: the field shows round the device (Dolphin f451; the device canvas cleared transparent, the field's own draw under it -
  the FieldBattle18 hook draws only the P*DA); the chosen row's lamp lit (additive green at the lamps measured on f451 / 851 /
  1301; Cancel none); the card's labels / name teal (~ 52, 155, 128), the values in font 0, money with commas ("5,000"); the
  hub (part 2) hidden (it showed as grey blocks behind "POKeMON Dollars" / "POKe Coupons"); the camera refitted on the lamps
  (eye (0, 0.7, 65.2)). STILL: the game's P*DA camera and the real lid-hide call are not read; a small sphere of the device
  shows between the memo's grid and list (not a separate part).
* DOLPHIN (kit xd/menus46): mov/b46 (from m1: ITEMS, RARE CANDY, its window, down x 2) -> frames/b46; mov/s46 (SAVE, YES) ->
  frames/s46. Port: app43/tour43.lua r46s / r46m (ckpt r46_items.lua = r20_start_state + 3 items, kit only).
* BAG ITEM WINDOW (new `src/xd/Xd46Bag.lua`): USE / GIVE / TOSS / CANCEL (xd_r13 17042..17045) in window 0x4F's frame parts and
  capsule at Dolphin's place and size (b46 f420: x 368..621, y 211..327, rows 25.5), the help line 17046; USE = FieldBag's use,
  GIVE = the party then Xd20Menu.give, TOSS = one (the game's quantity prompt not ported); touch: a row = A, outside = B.
  The Colosseum blue LOVE panel is gone from XD. X MOVE / R SORT: window 0x2C's elements 199..206 (capsules, X / R glyphs,
  15381 / 15382) on a pocket with items; MOVE (pad X / key C) "Move where?" (15021), A drops before the cursor row; SORT (pad R
  / key R) = the item-number order; kept per pocket in the save (bagOrder46). RECONSTRUCTED: the sort key.
* SAVE: from START the field shows behind (the red uv_hanyou backdrop only from the PC); "Saving to the Memory Card..." lasts
  2.25 s (Dolphin s46 f615..750; was 1.2). Prompt / saving / saved match Dolphin.
* ENGINE FONTS: Xd29Colo / Xd23Map / XdName / Xd20Chamber draws wrapped in XdBattleHud.withDiscFont (new `src/xd/Xd46Font.lua`,
  one line at each module's end): their print / printf use start.dol's fonts.
* XD-OPENING relay: the opening sim battle (row kind SIM_KIND) now starts at the command - no arena fly-over / "ORRE COLOSSEUM"
  banner, no "would like to battle!" / send-out lines (Xd41Text.simIntro; RECONSTRUCTED from open1 r40_sbs_sim_lab). The lab
  talk box's speaker mark: the line's "\1Y: " is drawn by the game as a speech-bubble icon; the port drops it - not ported.
* Cache 29: Xd41Text.classNameId reads xd_battle4's `classes[c].name` (the 7000 + c - 3 rule only without the table).
* EVOLUTION re-filmed after BFX's particle fixes (out/r46_evo_sbs.png, r46_evo_detail.png): the run-120 glint orb now draws but
  sits at the frame's top edge (Dolphin: upper left of centre, with its ring); the end sequence's and cancel_a's purple trails
  are still missing (the scene already passes app.vp).
Sheets (kit xd/menus46 out/): r46_pda_sbs.png, r46_bag_save_sbs.png, r46_save_sbs.png, r46_movesort.png, r46_evo_sbs.png.
Tests: tests/xd_round46_menus_test.lua (new), xd_round41_menus_test (camera refit).
## Round 45 XD-MENUS (2026-12-23, -- xd45m): the P*DA's left screen (cacheVersion 28, no bump)

<!-- xd45m -->
* THE LID: not a material animation - pda_model's .cman has 9 clips (set 1); applied over clip 2 at every clip's end none
  changes the left disc. Hiding the mesh's parts one by one (harness r43hide): PART 3 is the lid (white petals); with it left
  out the olive card screen with its scan lines shows exactly as Dolphin p44 f451. XdPda.DEV44.hide = { [3] = true }
  (XdPda.drawDevice44 draws the mesh without the listed parts). RECONSTRUCTED: the game's call that hides the lid (a JObj
  hidden flag / visibility track, most likely) is not read. The material clips can be applied by DEV44.mat (harness aid).
* Still different on the top page: the lamp of the chosen row is bright green in Dolphin (f451 lamp 1, f851 lamp 2), all
  dim in the port; the field shows round the device in Dolphin, black in the port; the card's labels are cyan-green and its
  values larger white in Dolphin. The game's P*DA camera is still the fitted one (not read). Sub-pages, MART / PC / keyboard /
  USE-GIVE-TOSS / SAVE / title OPTIONS captures, the engine-font leftovers (Xd29Colo, Xd23Map, XdName, Xd20Chamber) and the
  bag's MOVE / SORT: not done this round.
Sheet: kit menus41 out/r44_pda_sbs.png (q45a). Tests: xd_round41_menus_test (26).

## Round 44 XD-MENUS (2026-12-23, -- xd44m): the P*DA against Dolphin (part 1), the face scan (cacheVersion 28, no bump)

<!-- xd44m -->
* DOLPHIN P*DA STATE: 0x8005C01C (the START menu's P*DA test) returns 1 at once when the word at r13 - 0x558C
  (0x804EA894) is 1, before flag 1009 is read: kit menus41 states/pda_p.sav = evodol1's evo_a0 + 0x804EA894 = 1 (poke.py),
  re-based to states/pda0.sav (rec0.py); mov/p44.txt (START, P*DA, each entry, back) -> frames/p44. START shows window 0x57
  (P*DA row) as the port.
* THE TOP PAGE (Xd21Pda + XdPda.drawDevice44): the DEVICE MODEL now fills the frame behind window 0x6B as Dolphin f451 -
  pda_model posed at clip 2's end, camera at (0, 0, 60) looking at the origin, fov 40 (the device's clips are authored for a
  camera on the z axis; RECONSTRUCTED fit, the game's camera not read) - lamps, right round screen, rim at Dolphin's places;
  round 21's teal scan-line backdrop is gone from this page. The menu rows at 22 (were 17), white, the chosen row on a green
  bar (Dolphin's), the card at 19, the help line at 21. The kind-3 picture sets 0x340 / 0x382 are NOT the device (they draw
  only the Spot Monitor's small switch pieces): left off.
* STILL DIFFERENT: the left round screen shows the device's closed lid (white petals) where Dolphin shows the olive card
  screen - no clip opens it (all 9 sampled); most likely a texture / material animation of the lid the port does not apply
  (not read). The three sub-pages (Shadow Monitor's table, Strategy Memo's grid + model, Mailbox's list: Dolphin p44
  f601 / 1051 / 1451) are still round 6's RECONSTRUCTED LOVE-font panels - their windows / the device close-up clips are the
  next step. Not yet reached in Dolphin this round: OPTIONS (XD's START has none; the title's), a MART, a PC, the name keyboard,
  the bag's USE / GIVE / TOSS, SAVE; the bag's MOVE / SORT; a 3-line fight box.
* FACES (XD-STORY's SHUCKLE report): all 389 poke_face files decode cleanly (31 of 84 x 84 = four frames, 357 of 42 x 84 = the
  face over its shiny frame; contact sheet kit menus41 tmp/faces_sheet.png). face213 IS SHUCKLE's art: its yellow head
  (normal and shiny), so the HUD's "yellow blob" is the disc's own face. No decode issue found; no change.
* EVOLUTION CAMERA RATE (BFX: sequence cameras 1 frame a tick): Xd30Evo keeps 0.5 - round 34 MEASURED the end sequence's
  camera lasting 169 frames x 2 ticks against Dolphin (the box goes at f1190 in both); left unchanged.
Sheet: kit menus41 out/r44_pda_sbs.png. Tests: xd_round41_menus_test (25).

## Round 43 XD-MENUS (2026-12-23, -- xd43m): menu audit against Dolphin, part 1 - START, PARTY, the action window, the BAG (cacheVersion 28, no bump)

<!-- xd43m -->
DOLPHIN (kit xd/menus41): states/m1.sav (sum1's START-open state, early game: START = POKeMON / ITEMS / SAVE / EXIT, one
member TEDDIURSA, RARE CANDY x5) -> mov/a43c.txt (10-record presses, 3 x the old waits: 4-record presses at 120 were eaten),
frames/a43c (60 / s dump). Port: app43/tour43.lua r43a (the same presses from r20_start_state). Sheet: out/r43_menus_sbs.png.
* START menu (windows 0x57 / 0x58): the labels were drawn at 0.82 of the font - Dolphin's "POKeMON" is 105 px wide (86 in the
  port): Xd10Menu.START.textScale 1.0. Layout / capsules / cursor matched. The port's extra rows (P*DA when owned, OPTIONS,
  DISCORD) stay (port features; P*DA is the game's own 0x57 row).
* PARTY: the prompt ("Choose a POKeMON." / "Do what with X?") at the font's own size (Xd11Party.PROMPT_SCALE 1.0, was 0.9:
  Dolphin 1.19 x wider); the big panels from x 22, 252 wide (were 41 / 237); the name, level number and HP numbers in the
  narrow font 1 as Dolphin (font 0 before), "Lv" in font 0, a larger red HP mark (scales RECONSTRUCTED by eye).
  The action window 0x4F (SUMMARY / SWITCH / ITEM / CANCEL): matched (sizes, cursor, capsule).
* BAG (Xd11Bag, round 11's measured screen - still not from pocket_menu's REL): re-measured on f1081 / 1201: windows further
  left (head / list from x 10, help 367), rows pitch 30, label x +24, the text at the font's own size (0.9 drew it ~9 %
  narrow), the pocket marks plain black discs 40 apart (the atlas cell carried a grey square: the "chain" look), the count as a
  yellow X + the number right-aligned (Dolphin "X  5"; port "x5" before). Pockets ITEMS / BALLS / TMs / BERRIES / KEY ITEMS
  wrap as Dolphin.
* STILL DIFFERENT / NOT DONE: Dolphin's glyphs look heavier (its 1x internal resolution vs the port's crisp 1280 x 800 - not
  a layout difference); the bag's "X MOVE / R SORT" capsules (shown on a pocket with items) are missing (the port has no
  move / sort); the item's USE / GIVE / TOSS window and the SAVE prompt were not reached in Dolphin's movie (timing) - not
  compared; P*DA, OPTIONS, MARTS, the PC, the name keyboard: NO Dolphin state reaches them (the only XD states are the early
  lab ones - no P*DA flag, no mart / PC nearby); a later-game state (or a poked flag 1009 + a floor warp, as chamber1 did)
  is needed. The port's P*DA screen (XdPda) is still a LOVE-font RECONSTRUCTION (teal panels, "Shadow Monitor / Strategy
  Memo / Mailbox") - the one non-disc-styled START screen left; Xd29Colo / Xd23Map / XdName / Xd20Chamber also still create
  LOVE fonts for parts of their screens.
* COLO-STORY r90's note (multi-box lines): XD's fight lines carry 0x03 only at their ends; some hold 3 lines in one box
  (20049 "... paralyzed X! / It may be unable to move!"), which Xd24Msg sizes to fit - not compared with Dolphin.
Tests: xd_round41_menus_test (23: + 3 xd43m), xd_round11_test (touch rows read from the slot).

## Round 42 XD-MENUS (2026-12-23, -- xd42m): battle-line waits, the evolution's after-camera and rays anchor, URSARING's framing (cacheVersion 28, no bump)

<!-- xd42m -->
* "sent out TEDDIURS" was NOT a width bug: r41's sheet frame was taken 0.52 s into the typing. Filmed printed (kit menus41
  pshots/k42a_04_sentout_full.png vs Dolphin open1 k1 545): "SPY NAPS / sent out TEDDIURSA!" whole, window 0x53 as wide as
  Dolphin's (Xd24Msg.measure over the whole message, unchanged).
* WAITS: Dolphin k1 shows the arrow only on lines ending \1m (KRANE's); "sent out", "Go!", "?! What is that?" show none and go
  on by themselves. Rule made general: `Xd41Text.installWait` (per battle) - any XD fight line ending 0x6D waits for A with the
  arrow (20358 sent to the PC, the wild fled / defeated lines, ...); others keep BattleApp's timing. Field talk pages already
  wait for A on every page (Xd24Msg / FieldEvents, 0x801092B0) - unchanged.
* EVOLUTION (Xd30Evo): after the end sequence the camera cuts to the start sequence's camera at frame 0 (POST_CAM,
  RECONSTRUCTED; Dolphin f1250 / 1446 / 1701 show a higher, wider view of the new POKeMON on the disc - now close); the
  joint-constrained scenes' root is placed at the record's ANCHOR (role 1 = the row joint, SeqPlayer1.anchorOf) instead of the
  feet (ROOT_AT_JOINT) - the rays' meeting point barely moves (still just left of / behind TEDDIURSA at body height; Dolphin:
  on its body with a glow sphere the port lacks). The close fade WAS working (measured: port +15 at 48 % of the line's
  brightness, Dolphin 39 %): no change. B-cancel re-filmed (e42c): fades / stop sequence / line match; cancel_a's purple
  sparkle trails (Dolphin f672) and the run-120 glint orb with rings are still missing (particles / 'rp' objects not drawn -
  XD-BFX's shared particle port).
* URSARING'S SUMMARY: the summary plays the idle row 0 (anim 0, as the port) - the size gap came from framing on the idle's
  FIRST frame, arms flung out (the widest pose). Xd38Summary.FRAME_BOX = "minpose": the posed box of the idle frame (8 samples)
  with the smallest largest extent. URSARING now ~75 % of the box height (Dolphin l4 ~85 %, before ~60 %); TEDDIURSA unchanged.
  The arms-in vs arms-out difference in the stills is the idle's phase.
* Sheets (kit xd/menus41 out/): r42_evo_sbs.png (full + B-cancel), r42_rays_cmp.png, r42_ursaring_sbs.png, r42_teddy_check.png.
  Tests: xd_round41_menus_test (20).

## Round 41 XD-MENUS (2026-12-23, -- xd41m): XD trainer battle text, KRANE's pages, the PC wallpaper; evolution / summary re-checked (cacheVersion 28, no bump)

<!-- xd41m -->
* TRAINER CLASS + INTRO LINE (all XD trainer battles): new `src/xd/Xd41Text.lua` (one line in XdBattle.new). The deck trainer row's
  +0x05 byte is the class (the import's `class` u16 low byte; +0x04 = the Shadow slot mask). The class table (common_rel; Dolphin
  RAM 0x80B27804, 0x0C a row) names class c with common 7000 + c - 3 (rows 4 .. 50; GREEVIL 4 = GRAND MASTER, ARDOS 6 = CIPHER
  ADMIN, NAPS 16 = SPY; RECONSTRUCTED as a rule - see the cache-bump table). The intro = fight 20301 (class 0x22, name 0x23,
  "would like to battle!"; engine id 30317 mapped); the send-out lines use XD's class forms 20304 / 20305 / 20306 ("SPY NAPS /
  sent out TEDDIURSA!") through a ctx.fight proxy; code 0x25 (foeName, side 2's name) = class + name. Classless trainers keep
  20302 / 20307; wild battles untouched.
* KRANE's pages (20484 / 20485): the "Hurry, ..., hurry! T" / "Hurry up an" frames were the port still TYPING at Dolphin's
  moment, then auto-advancing after 1.6 s. Now a printed page shows window 0x52's arrow and waits for A (Xd39Krane.WAIT_A;
  WAIT_CAP 20 s give-up so no harness soft-locks), the battle line draws the arrow too (Xd24Msg.drawBattle opts.arrow,
  XdBattleHud one line). Other battle lines keep BattleApp's timing (not compared).
* PC WALLPAPER: box 1 = the cell part 0x325's own tile (tile 2 of 6242, tan sand = Dolphin), the next boxes follow the atlas
  from it (Xd27Pc.partTile / wallUv(k, first); RECONSTRUCTED beyond box 1).
* TRAINER MEMO: "met in a distant land" in Dolphin is a HARNESS ARTEFACT - sum1's Dolphin member is the starter's record poked
  to TEDDIURSA (poke.py changes species / level / EXP / name only), so it keeps the starter's place 0xD7 (no floor) -> 15098.
  The port's rule (the met / snag room -> 15083 "<place> (met).") stands; no change.
* URSARING ~20 % small in the summary: the cause is the POSE - the port's summary shows URSARING arms out (the idle row's clip),
  Dolphin arms in, so the posed box is wide and the framing smaller. Not fixed (which motion the summary plays not read).
* EVOLUTION re-filmed on cache 28 after BFX's particle changes: out/r41_evo_sbs.png (kit xd/menus41; Dolphin evodol1 evo_full2
  left). By eye: timing, fades, line, end sequence match; still different - the rays converge on the ground right of / below
  TEDDIURSA (Dolphin: on its body), the run-120 glint orb missing, the after-sequence camera (Dolphin cuts to a higher, wider
  idle-style view; the port holds a close one), the close fade (Dolphin darkens; the port stays lit at +15), cancel_a not
  re-filmed.
* Sheets: kit xd/menus41 out/r41_krane_text_sbs.png (Dolphin open1 k1 | xd39o | xd41m), out/r41_evo_sbs.png. Tests:
  tests/xd_round41_menus_test.lua (15, new), xd_round39_opening_test (pages answered by A), xd_round27_menus_test (wallpaper).

## Round 36 r2 XD-CHAMBER (2026-12-22): facing, the pad groups, the close looks, XD's message window (cacheVersion 27, no bump)

<!-- xd36c2 -->
* NO CAMERA FACING (user report): r1 turned every member to the camera. Now the members stand on the turning stage: a ring
  member faces the middle; the SET's facing byte (+0x3D4, ROTATE - now on the Shadow POKeMON's own menu, 53522) moves the
  ring one pad per step and the faced member stands on pad 1, which the Shadow POKeMON faces; everything turns with the
  stage. Dolphin (kit chamber1 frames/f0 .. f3, the byte poked 0 .. 3): the byte moves the members one pad each and the
  Shadow POKeMON keeps the stage's direction - as ported. In the ceremony, from the close look on, the Shadow POKeMON
  takes the sequence battler's orientation (yaw 0).
* THE PAD GROUPS hidden for real: r1's palette zeroing did nothing (the pads are not reached that way); the other counts'
  subtrees are now collapsed by their joints' scale (Skeleton.chanHook) - the four groups' glow parts (64 x 64, additive,
  white) were the "beams": the overview is no longer washed out.
* the close look / the purified view framed as Dolphin (closer on the middle column, fov 25; RECONSTRUCTED by eye); the
  hologram tint stronger (ring pale, Shadow POKeMON lilac); the edit screen's members as their own small 3D models
  (Xd36Chamber.icon); the chamber's messages through XD's talk window 0x52 (Xd24Msg.drawTalk, lowered 36); the Dolphin
  "start" frame back in the sheet (the rows file's BOM).
* Sheets: out/r36_sbs_screen.png, out/r36_sbs_ceremony.png, out/r36_sbs_rotate.png (facing 0 .. 3, the stage turning).
* NOT DONE: the chamber module's own camera / timings / hologram material (not read: still fitted / measured); the tunnel's
  blue ring; the close look's teal swirl; wzx_relive_main's glowing sphere and its x119 particles (XD BATTLE-FX's shared
  generator port: told, with this ceremony as its test case); the PC wallpaper (XD SUMMARY told); a full-revolution
  Dolphin capture (the run ended early twice).

## Round 39 r30 XD OPENING (2026-12-27, -- xdopen30): scene 15's flame strips, the GS rule for battle banks (no cache change; kit on v42)
- REPO Xd18Ptcl XD30SKIP / XD30ROWS (probe only, env unset = nothing): hide child rows of a named bank (offset or row index,
  any type) / log each row once (index, offset, type, flags, turn, place, the mesh's rp turn / face / pivot).
- Scene 15 (kit xd/open1 runs o30a..i): the blue streaks / wedges over LUGIA = tractorbeam_rel's 12 crossed flame strips
  (rows 0x140C..0x27E0; model turn (0, -90 deg, 0), row turns about z, plane pivot +16). REPO Xd40Mesh30.RT30 (XD30RT=0 =
  RT29): only the ROW turn is transposed; RT29 also transposed the model turn and swung the strips from +z to -z. Scene 11's
  violet ring + flame column stay as Dolphin N1175; scene 15's wedges are gone (sheet out/o30_s15.jpg). LEFT: a narrower blue
  column behind LUGIA's head in s15 (Dolphin: flame only near the ship); stacked pink rings vs Dolphin's single ring.
  The purple haze = tractorbeam row 47 billboard + strips r5 / r6 (kept: hiding them loses Dolphin's tint).
- REPO Xd40Mesh30.gs30 / GS30B (XD30GSB "1" | bank names | "0") / GS30ON: a battle bank's meshes take the opening's GS rule
  (one cull FACE7, RT29/RT30 turns, MOVE23, PIVOT23). ON by default: HYPER BEAM x236 only - its beam now crosses the target on
  both sides as Dolphin hb29 D161-201 (out/p30_hb.jpg). EXPLOSION x80 / x82 left off (no matching Dolphin view; out/p30_exp.jpg).
- Scene 16: no legs below the sailors' shoulders in o30j (t 8-59) = Dolphin N1680 / N1720 - nothing to change.
- Kit: OFFLINE THREAD FILTER switched to cplus/savemail1's (worker threads run; frame numbers drift per run: film by rig clip).
- Test tests/xd_open30_test.lua (git add -f).

## Round 39 r29 XD OPENING (2026-12-27, -- xdopen29): particle depth compare hand-back, GS cull + turns, airborne field shadow (no cache change; kit on v41)
- REPO Xd39Ptcl.SW29 / reset29: the "always" a kind-4 billboard set leaked into the system's type-2 meshes (CTX26 sorts kind 4 last)
  - scene 12's gold disc drew over the hull although the hull was in the depth buffer (kit probe DEPTH29). XD29SW=0 = before.
- FROM CODE Xd40Mesh30.FACE29: GS lib culls back faces (only GXSetCullMode call: reset 0x802AB7CC, CULL_BACK) on one strip order
  (0x802824E8, TRIANGLESTRIP); B1 +0x08 never decides it -> every opening mesh keeps FACE7. RT29 (RECONSTRUCTED by Dolphin frames):
  opening mesh row / model turns transposed -> Dolphin's violet ring behind the ship (N1165/1175), scene 12 unchanged. XD29FACE / XD29RT.
- XdFieldShadow1.AIR29: no decal for a caster with no room floor within 40 under its feet (SHADOW LUGIA s15's mid-air silhouette). XD29AIR.
- LEFT: s15/16 blue streak/wedge backdrop vs Dolphin's starry purple haze; battle banks' FACE7 pairs / turns not re-checked (RT29B).
  Test tests/xd_open29_test.lua; sheets kit xd/open1 out/o29_s12fix.jpg, o29_rt.jpg, o29_rt2.jpg, o29_s15.jpg.

## Round 39 r28 XD OPENING (2026-12-27, -- xdopen28): near-plane depth rule; scene 12 / violet ring rows found (no cache change; kit on v41)
- REPO Xd40Mesh30.NEAR28 (+ depthLine28, used by vdepthShader24 and Xd39Ptcl.vdEnvShader25): per-vertex depth no longer clamped at the
  near side (HARDWARE RULE: GX clips at the near plane; the GPU clips at z = -w). XD28NEAR=0 = before. No visible change in scene 12.
  Mesh30.parse keeps the B1 primitive (rp.prim28). Test tests/xd_open28_test.lua.
- FOUND (kit xd/open1 NOTES_xdopen28.txt): LUGIA s15/16 is no longer dark (body ~ Dolphin's); left: blue backdrop/veil, field shadow.
  Scene 12 gold streaks over the hull = shipsphere gold disc rows 0x3E8 / 0x440 (the hull does not occlude per-vertex-depth meshes in
  the particle pass even at depth 0.9999). The violet ring (N1145-1185) = tractorbeam_rel rows 0x3208 / 0x3260 (ring 65x8, face 4),
  culled by FACE23's sign: XD23FACE=0 shows it (and cleans scene 12) but puts pink ring bands (0x3074) round LUGIA in s15 - not flipped.

## Round 39 r27 XD OPENING (2026-12-27, -- xdopen27): scene 16 water opaque (ALPHAMAP NONE on XLU parts) (no cache change; kit on v41)
- FROM THE DISC (kit xd/open1 tools27/pe27): the near sea 0x2053's visible swell (J4, render mode 0x600060F2, no PEDesc = BLEND, 4 TObjs
  MODULATE / ALPHAMAP NONE) has vertex alpha 1.0 round the sailors -> opaque in the game. The port multiplied the wave texel alpha in.
  Xd39Lights.TEXA27 (XD27TEXA=0 before): the opening floor's XLU ALPHAMAP-NONE parts (room + near sea) get p.noTexA27 -> GfxLayers sends
  gxlNoTexA 1 (flag never set for Colosseum). Bodies hidden below the shoulders, scene 17's sea has Dolphin's texture contrast.
- FROM CODE 0x80251d38 / 0x80251d60: joint tracks 11 (node) / 12 (branch) show the joint when value > 0; material track 10 = transparency.
  NEXT CACHE candidate: the near sea's hidden J2 (scene 7's fading sea piece) + its type-11 track are not imported (BranchVis32 reads 12 only).
- Violet ring round the swirl (Dolphin N1145-1185): NOT tractorbeam row 47 (a quarter radial glow, size 150); next: the type-2 mesh domes.
- Test tests/xd_open27_test.lua (git add -f).

## Round 39 r26 XD OPENING (2026-12-27, -- xdopen26): 33.31 blocks, render-context order, sailors thrown (no cache change; kit on v41)
<!-- xdopen26 -->
- FROM CODE: the particle TEV (0x80139274, r21's decode) is SCALE_1 on every stage - the swirl/ring brightness gap is not a TEV x2/x4.
- FROM CODE: GS render contexts come from 0x1C-byte tables (0x802B7F5C; r13-0x7E20/-0x7E1C/-0x7E18/-0x7E14), each linked after the
  last (draw order = kind order) and every kind-4 record clears Z first (+0xE -> ctx flag 0x100 -> 0x802A8D28). Confirms r25's
  "depth always" for kind-4 billboards; NEW Xd39Ptcl.CTX26 (XD26CTX=0 before): opening parts sort by context kind before depth
  (ParticleDraw1 opt-in sys.ctx26, nil for Colosseum). Type-2 mesh rows (0x801348B4): kind 4 iff row flag 0x2, else kind 2 -
  Xd40Mesh30.CTX26M (XD26CTXM=0; no opening mesh row has 0x2, inert there).
- FROM CODE: 33.31 (1) = 0x80196F54 loops (yield 0x801034E8) until the scene camera ends. Xd15Opening.WAIT26 (XD26WAIT=0 before): it
  now blocks, so play_sceneNN+1's set-up runs at scene NN's end - the sailors' clip 78 lines up with scene 13 and they are grabbed and
  thrown over the rail as Dolphin N1305-1315 (kit xd/open1 out/o26_s13e.jpg). Xd16Opening.ROOT26 (XD26ROOT=0): a rider loses only its
  REST root offset (the pilot unchanged). Test tests/xd_open26_test.lua (+ tests/xd_round15 line 108 accepts the block).
- Left: Dolphin's big violet dome round the swirl (N1150-1180), LUGIA body tone s15/16, scene-12 gold streaks vs Dolphin's faint ring.

## Round 39 r25 XD OPENING (2026-12-27, -- xdopen25): billboard render layers + flat-quad per-vertex depth (no cache change)
- FROM CODE: the 3.2 billboard draw 0x8012E020 sets no z mode (0x80138C4C's compare-on LESS, no update); it runs once per GS render
  context and draws a row only in the context kinds its flags name (k0 0x08000000, k1 0x20000000, k2 0x10000000 or none of
  0xF8000800, k3 0x40000000, k4 0x800, k5 0x80000000; main 3D context = kind 2). shipsphere's rainbow rings (rows 5-7) and the
  tractor-beam rings / r47 are kind 4. Xd18Ptcl.LAYER25 / layers25 + Xd39Ptcl.partHook25 (via a nil-default ParticleDraw1 hook):
  kind-4-only billboards drawn without the scene depth (RECONSTRUCTED: kind 4's own set-up not traced). Dolphin N1200-1250: the
  rings cross the hull - now the port too (kit xd/open1 out/o25_layer.jpg). Xd39Ptcl.VD25: flat quads per-grid-point depth (gold
  rays over the hull, out/o25_vd_ab.jpg). Test tests/xd_open25_test.lua. Left: swirl size/brightness (r47 alive + kind 4 but a dim
  56/18/120 additive; Dolphin's big violet arc ~N1165 - TEV scale?), LUGIA body tone s15/16, sailors s13/s16, battle ribbons.

## Round 39 r24 XD OPENING (2026-12-27, -- xdopen24): per-vertex particle-mesh depth, ribbons in the node frame, z-off probes (no cache change)
- Xd40Mesh30.VDEPTH24 (XD24VDEPTH=0 before): inside Ptcl12's depth-tested particle pass each type-2 mesh vertex carries its own clip
  depth (VertexDepth attribute; Ptcl12.drawVp's projector returns it as a 4th value). Before, g.draw(mesh) had no x / y, so every mesh
  took the last billboard's depth. Opening banks only (XD24VDEPTHB=1 battle). By eye vs Dolphin: no visible change in scene 12.
- Xd40Strip.RIBLOCAL24 (XD24RIBLOCAL=0 before): ribbon points kept in the emitting node's frame and re-placed through its current
  place / turn / scale each frame (0x801383FC as read in round 8). Opening only; small change, the purple swirl still too small / short.
- Probes (default off): XD24NOZ (Xd39Ptcl: whole banks z-off) and XD24MNOZ (Xd40Mesh30: meshes z-off). Result: Dolphin's scene-12 rainbow
  ring + gold streaks over the hull's near side come from BILLBOARD rows drawn without the z compare (per row, not per bank) - next.
- Test tests/xd_open24_test.lua.

## Round 39 r23 XD OPENING (2026-12-27, -- xdopen23): the tractor beam's column + rings, shipsphere's gold disc (no cache change)
<!-- xdopen23 -->
- DATA (kit xd/open1 tools23/mrows23.lua): lugiamouth has NO type-2 rows. tractorbeam_rel's: rows 19..43 = 12 crossed PLANES (the beam's blue flame body, node scale 10, axis = row 1's 60-degree tilt); row 55 = a pink ring (no texture, vertex colour 124/30/71) emitted by row 54 at 6 a second (life 1 s, drag 0.1, acceleration 0/0/150); rows 57/58 shock discs; row 60 an orange half-dome. shipsphere: two "4" discs (radius 20 x node 50, gold 234/192/83, radial UV 6 x 1, 4 s from 1.8 s after the beam).
- Xd40Mesh30.MOVE23 (XD23MOVE=0 = before; MOVE23B = battle too): a mesh takes the emitter's spawn shape + drag / acceleration (0x80133D34 / 0x8012FC00, as Xd18Ptcl's child nodes). The rings now run down the beam to the ship (scenes 11 and 17 as Dolphin frames/o2 N1175 / N1555).
- Xd40Mesh30.PIVOT23 (XD23PIVOT=0; PIVOT23B = battle): a plane's grid (B1 +0x38 0x1E) shifted by +0x44 (half its length) - the flame body from LUGIA down to the bridge, nothing above (RECONSTRUCTED sign, by the Dolphin frames).
- Xd40Mesh30.CLIP23 (XD23CLIP=0): one vertex behind the eye dropped the WHOLE mesh; now only its triangles. Xd40Mesh30.FACE23 (XD23FACE=0): the opening's banks keep winding +1 - FACE7's -1 hid the single-"4" gold disc from the side Dolphin shows. Scene 11's end + scene 12: the gold-streaked sky round the hull (kit out/o23_final_a.jpg); scene 15's pink ring bands gone (out/o23_final_b.jpg).
- STILL OFF: the gold disc is drawn behind the hull (Ptcl12's depth mode gives a mesh ONE depth; Dolphin draws it over the hull's left part); the purple swirl (billboards) fades ~s1887, earlier than Dolphin; scene 15/16 LUGIA dark (Dolphin purple; TURN20 A/B no change; lights p1 0.3/0.4/0.5, p2 white just below LUGIA); scene 13's lifted sailor; scene 16's swimming sailors.

## Round 39 r22 XD OPENING (2026-12-27, -- xdopen22): scene 11's "early cut", the opening's type-2 mesh rows, battle ribbon u (no cache change)
<!-- xdopen22 -->
- NO CAMERA BUG: cam_light_11 has no cut. Frames 31..56 are a fast swing, with fov going 10 -> 55 over frames 29..62. The script, rig, camera, LUGIA's clip and the banks' own ticks run in lockstep (kit probe SYNC22). Dolphin's eye x at d1 / d2 puts its camera at frame 30.04 + bank tick / 2; the port's is 29.5 + tick / 2. Note that the l11 states are chained: d2 = bank tick 32.
- WHY IT LOOKED EARLY: Dolphin's frame at d2 is covered by the tractor beam's TYPE-2 MESH rows (the dome), which the port skipped for the opening banks. Xd40Mesh30.OPEN22 now draws them (XD22MESH=0 = before), and Xd39Ptcl installs the mesh draw hook.
- DOME LAYERS: the dome is 12 unkeyed face-pair models. Xd40Mesh30.FACE22 culls one face set per copy, as FACE7 does for the keyed models (XD22FACE=0 = before). Scene 15 goes from white-pink to purple.
- BATTLE RIBBONS: Xd40Strip.U22 gives the battle banks u = rank / (n - 1), the same code rule as the opening's, from the same class 0x803FC350 (XD22U=0 = before). Not yet checked by eye in a battle against Dolphin.
- STILL OFF: scene 11's blue / pink column from the burst down to the ship; scene 15's LUGIA purple light and its saturation; scene 12's gold glare; scene 13's lifted sailor; scene 16's swimming sailors.

## Round 39 r20 XD OPENING (2026-12-24, -- xd39o20): the +86 burst's white centre, OPA-then-XLU on every XD floor, scene lights in model space (no cache change)
<!-- xd39o20 -->
- BURST LIVE DATA (FROM RAM + CODE, kit xd/open1 tools20/live20.py on Dolphin state l11d2):
  - Billboard emitters have the class vtable 0x803FC230, live/capacity u16 at +0x14 and two vertex buffers at +0x48/+0x4C. Each buffer record is 0x34 or 0x38 bytes: 4 corners, then CLR0 at +0x30 and CLR1 at +0x34. The emitter's row is at +0x58. The draw is 0x8012E14C and the colour code 0x8012F980.
  - The burst is ONE particle in each of tractorbeam_rel rows 8, 9, 11, 12, 13, 15 and 16.
  - CLR0 is the colour curve's bytes, unscaled (e.g. 247/158/94). Alpha = 255 (the float at r2-0x6408) x the alpha curve. CLR1's alpha equals CLR0's.
  - The blend comes from the row's flags & 7 (0x80138E74). Rows 8 and 9 (flags 0x460109CA) use mode 2, ALPHA blending.
- CAUSES OF THE WHITE CENTRE (both fixed in `src/xd/Xd39Ptcl`):
  - (a) Round 7's ADD override forced rows 8 and 9 to draw additive, at alpha 255 and 16-18 units wide. BLEND20 skips the override when the blend comes from the code rule. XD20BLEND=0 = before.
  - (b) Since r16, Xd39Xlu16 draws each actor twice (pass "opa", then "xlu"). The A.draw hook queued the banks on both calls, so every particle was drawn twice. ONCE20 queues them once, skipping "opa". XD20ONCE=0 = before. Ptcl12's actor hook gets the same skip; Colosseum never sets opts.pass on actors.
- DRAW ORDER (STABLE20; VERIFIED by eye, kit out/g20_sbs_burst2.jpg: Dolphin l11d2 | before g20b f1263 (white) | g20a f1262 BLEND20+ONCE20 (orange disc on top) | g20c f1263 all on (pink / purple / white rings, like Dolphin)):
  - The burst quads share one centre, so ParticleDraw1's depth sort saw only ties and drew the alpha rows over the rings at random.
  - Fix: an opt-in `sys.stable20` keeps the system's own order when depths are equal. In RAM the emitters were allocated in row order. RECONSTRUCTED: the port's spawn order stands in for the game's emitter order. XD20STABLE=0 = before.
- OPA THEN XLU ON EVERY XD FLOOR: `src/xd/Xd39Xlu16` ALL20 applies the r16 actor split to every field whose index game is "xd". XD20XLU=0 = opening floors only. Five rooms filmed before/after (kit out/x20_sbs_floors.jpg): D1_labo_1F, M6_shop_1F, D2_pc_1F, D3_ship_deck, D4_tower_1F_1. No regression, and no visible change in these rooms.
- SCENE LIGHTS IN MODEL SPACE (FROM THE HARDWARE RULE): `src/xd/Xd39Lights` TURN20 turns lights39's world directions into each actor's model space (the world matrix transposed, as Xd39BLight). It goes through FieldActor's lights19 hook, wrapped in Xd39Lights.install. XD20TURN=0 = before.
- NOT DONE:
  - The billboard TEV set-up 0x80139274 writes an inlined GX state cache at -0x4C6C(r13) and is not decoded. So it is still unknown whether the TEV scales by 2. Xd18Ptcl's COL14 hue scale (a fit) still lifts the env colours, e.g. 45/50/159 -> 72/80/255.
  - The ribbon rows (type 6, vtable 0x803FC350, about 20-34 points per ribbon in RAM) were not compared one by one.
- Test: `tests/xd_round39o20_test.lua`.

## Round 39 r19 XD OPENING (2026-12-24, -- xd39o19): battle characters are lit by the stage's own light set, as the game does (cache 33, no bump)
<!-- xd39o19 -->
- BATTLE LIGHT SET (FROM RAM + CODE): sysdolphin's lobj.c is at start.dol 0x80253xxx-0x80255xxx (its assert string "lobj.c" is at 0x804EF028). The current light list (an HSD SList) is at 0x804EBA4C and the active count at 0x804EBA50. Each LObj has +8 flags (kind in bits 0-1, 4 = diffuse, 8 = specular), +0xC next, +0x10 colour, +0x18 position WObj, +0x28/+0x2C/+0x30 ref_br/ref_dist/dist func, +0x38 view-space vector and +0x48 GX light id. In battle 224 (Dolphin state bfx1/states/b224i.sav, end of movie b224i) the list is the battle STAGE file's own scene_data set, M5_out_bf: ambient 000000, four infinite lights e6ffe6 / fff3e6 / f3ffe6 / e6f3ff, and one black point. That matches the cache's colosseum_lights["M5_out_bf"] = GfxLights.forOwner(app, "battle"). No model's own pkx lights are in the list. Just before the battle (b224i.dtm.sav) the list is the opening's cam_light_15 set (disc search: kit tools19/find19.lua).
- PORTED: new `src/xd/Xd39BLight` (attached in XdBattle after Xd17Battle). Every battle character and POKeMON is now lit by the stage set:
  - all of its infinite lights, up to 4;
  - CmdlMesh gets an opt-in 4th slot (`lightDir3`/`lightCol3`, sent only for a set marked `four19`, so Colosseum is unchanged);
  - the lights are turned with the stage (Xd40Bfx STAGE_YAW) and then into each actor's model space (the world matrix transposed), through the `lights19` hook in FieldActor.draw / BattleApp.draw3d (nil in Colosseum);
  - point lights become directional lights from the actor toward them, with GX distance attenuation;
  - the ambient is x 0.5 (material ambient 0x80 x the ambient light; every MObj of rinto_1102 has 0x80).
  Before this, each model used its own pkx lights in model space (rinto_1102: ambient 0.3 + 0.5/1.0/0.5, so a face toward the camera summed past 1 and clamped).
- MEASURED (Dolphin b224i 917 vs port +63, kit out/s19_face_sbs.jpg, tiles scaled by height): cheek Dolphin (152,115,80), before (202,135,99), after (156,115,79). Suit (120,89,15), before (220,160,29), after (103,79,13). Hat and grass unchanged. Send-out shots: out/s19_sendout_sbs.jpg (Dolphin 660/820 vs o160/o260), out/s19_teddy_zoom.jpg. XD19LIGHT=0 = before. Test tests/xd_round39o19_blight_test.lua (14).
- RECONSTRUCTED: only one state was read (battle 224), so other battles are assumed to use their own stage's set the same way. The material ambient is taken as 0x80 for every part. The lights' specular half and the sets' clips are not drawn.

## Round 39 r18 XD OPENING (2026-12-24, -- xd39o18): flat quads now perspective-correct; the visor's own colour matches, and the difference is the face lighting (cache 33, no bump)
<!-- xd39o18 -->
- RING OUTLINE (FROM THE HARDWARE RULE: GX interpolates uv perspective-correct): `Xd39Ptcl.flatDraw` used to project only a flat quad's 4 corners and draw them as a 2-triangle 2D fan, so on a tilted quad the uv ran affine in screen space and the ring picture bent at the diagonal (the "slightly polygonal" ellipse). The quad is now an 8 x 8 grid of projected points (`M.PERSP18`, `PERSP18_N`). This covers the opening's flat14 quads and the battle flat16 quads. XD18PERSP=0 = before. Sheets (kit xd/open1): out/g18_ring_1263.jpg (before g17a | after g18a at the same script frame 1832: the pinched right side is gone and the ellipse is round), out/g18_ring_1261.jpg, out/g18_ring_full.jpg (Dolphin l11d2 plus pairs). Test tests/xd_round39o18_persp_test.lua (10).
- VISOR (MEASURED, no repo change; kit tools18/mv18.lua dumps every MObj): Michael's AURA READER body in pkx_rinto_1102 is j62 d11. Render mode 0x60002011 = XLU, DIFFUSE_MAT, no lighting bit, ALPHA_MAT. Diffuse 7D FF FF, alpha 0.4. Its one TObj, flags 0x00030081, is REFLECTION + lightmap EXT + COLORMAP BLEND at blending 0.5, with no TEV or PEDesc, and the vertex colours are 255. GX gives lerp(7D FF FF, sphere texel, 0.5) at alpha 0.4. The port draws the same sum: Xd40Bfx.ARMOUR40's env BLEND; the probe in run s18a shows colour 1, lit off. Unmixing out = 0.4 V + 0.6 skin on Dolphin b224i 917 vs port s18a +63 gives a visor V of (95,156,158) vs (84,149,149), within ~7%. The visor looks greyer because of the FACE behind it: Dolphin's skin is (134,104,74) vs the port's (242,183,136), 0.55x. The hat is 0.5x, and grass and sky are equal. In this shot, Michael's LIT materials are about 0.53x as bright in Dolphin as in the port. The port lights a character with its own pkx light set in model space (rinto_1102: ambient 0.3, infinite lights 0.5 / 1.0 / 0.5, two of them pointing +z), so the face sum goes over 1 and clamps. OPEN: the light space and light set the game uses for a pkx's LObjs in battle (start.dol), not traced yet.
- OPEN: the +86 burst centre is still white (item 2) and the OPA-then-XLU order on every XD floor (item 4) is not started.

## Round 39 r17 XD OPENING (2026-12-24, -- xd39o17): the opening's rings use the code's UV rule; no clock drift under load (cache 33, no bump)
<!-- xd39o17 -->
- RING STRAIGHT EDGE (FROM CODE, XD-BFX-18's rule, Xd18Ptcl.uvMirror18): `Xd39Ptcl.UV17` gives the opening's particle systems sys.uvMirror18, so each billboard row uses its own u0/v0/u1/v1 (+0x44..+0x4A, 1024 = 1.0) and wrap bits (0x80 S, 0x100 T MIRROR, otherwise CLAMP), and the pictures are no longer turned. This replaces the isQuarter picture guess. Kit tool tools16/uv17.lua: the ring rows (shipsphere tex 0/1/2, tractorbeam_rel tex 0/1/2; flags 0x188 / 0x1C8, u1 = v1 = 2048) have no bright corner, so the guess left them unmirrored over 0..1, and the arc was cut by the quad edge. Now they are mirrored 2 x 2 like the game. The blend now comes from the row flags & 7 (BLEND18), which changes nothing here: every opening row is mode 0, except tractorbeam tex 4/5 (mode 2), which ADD still draws additive. XD17UV=0 = before. Sheet: kit xd/open1 out/g17_zoom_ring.jpg (Dolphin l11d2 | before | after, matched by script tick), where the diagonal edge at the top-right is gone and the ellipse is whole. Test tests/xd_round39o17_uv_test.lua (12).
- CAMERA vs CLIPS UNDER LOAD (MEASURED, kit probe SYNC17, out/log_g17b.txt): at dt 0.016 s and also at dt 0.15-0.19 s (5 ticks a frame), the rig's t, the scene camera's t and LUGIA's clip frame are identical to 0.01 frame on every frame, and equal 0.5 x the script ticks. No drift, so no repo change. r15's "camera ahead under load" did not reproduce.
- HALO (MEASURED, kit tools16/halo17.py, radial profile of Dolphin l11c3 / l11c4 vs port f16b f1241 / f1244): within ~5% at every radius from 0 to 130 px, with the outer red ring at 70 px in both. The port is a few percent dimmer at 80-100 px, which is inside frame-match noise, so nothing was fitted. Flare TObj (disc): COLORMAP / ALPHAMAP BLEND at blending 1 and an active colour TEV, lerp(TEV0 FF0000, KONST FFB2AA, texel); the alpha TEV is inactive (texel alpha). Vertex colour is 178/178/178. The port's TevColor reads the same codes.
- OPEN: the visor body is greyer and less cyan in Dolphin (kit out/s16_lens_sbs.jpg; its material's TEV is not dumped yet). The +86 burst centre saturates to white in the port, while Dolphin shows separate pink / purple rings. Item 4 (Xd39Xlu16 OPA-then-XLU order on every XD floor) has not been started.

## Round 39 r16 XD OPENING (2026-12-23, -- xd39o16): the LUGIA eye flare and Michael's AURA READER lens both visible in a kit import (cache 32, no bump; ready for XD-CACHE-33)
<!-- xd39o16 -->
- LENS (LENS16, for the v33 bump): pkx_rinto_1102 j62 rests at scale 1e-5 (not 0), no IB: its bind space was that rest world and its 15 vertices fell under float precision next to the translation (one point). HsdScene opts.zeroScale16: a no-IB skinned joint with a |rest scale| < 1e-3 axis uses its rest world with those axes as 1 for its bind space / invBind. FROM THE MATHS (palette world(t) * B^-1 * B * v is the same for any invertible B): the clip's 0 -> 1.07 scale (59..64) now draws the lens. Gate ColosseumImport.LENS16 (OFF; env XD_LENS16=1), XD only (self.branchVis32); only joint 61 of pkx_rinto_1102 changes (kit tool tools16/l16.lua). The lens is an additive part (15 verts, alpha 0.9): a cyan ring glow over the visor's rings.
- FLARE (CHARVIS15 + a draw-order fix): with CHARVIS15 the flare joint was posed and drawn (probe: j35 scale 0.01 -> 1.6 in clip 75, 1.5 then hidden from ~19 in clip 76) but only tinted LUGIA's head. Its MObj: XLU + NO_ZUPDATE, PEDesc z compare LEQUAL without update, add (SRCALPHA, ONE), an I8 quarter glow on a 3x3 grid of 4 mirrored quads. The room's XLU star sky (Sky23), drawn after the actors, painted over the halo wherever no opaque depth was written. New src/xd/Xd39Xlu16.lua (3 tagged lines in Field.draw3d, loaded from Xd16.install): on floors with the opening rig, actors draw pass "opa" with the room's opaque parts and pass "xlu" after XluPass77.last (the game's OPA-then-XLU passes FROM CODE; the room's XLU before the actors' RECONSTRUCTED from Dolphin's halo over the sky). XD16XLU=0 = before. Not cache data: live now.
- SHEETS (kit scratch_claude/xd/open1, kit-only import appdata32g with XD_CHARVIS15=1 + XD_LENS16=1): out/f16b_sbs.jpg (Dolphin l11c3 / l11c4 vs port f1241 / f1244: halo + cross streaks over the sky), out/f16_sbs_a.jpg (before the draw-order fix), out/s16_lens_zoom.jpg + out/s16_lens_sbs.jpg (Dolphin b224i 917 | port +63 after | ss1 before). Test tests/xd_round39o16_lens_test.lua (14).
- FOR XD-CACHE-33: turn ColosseumImport.CHARVIS15 and LENS16 on together. Open: Dolphin's halo a little larger / brighter than the port's; the visor body reads greyer in Dolphin; items 2 (ring quad straight edge) and 3 (camera vs clips under load) not done.

## Round 39 r15 XD OPENING (2026-12-23, -- xd39o15): SHADOW LUGIA's red eye flare found (a model joint); camera timing checked (cache 32, no bump)
* RED EYE FLARE, FROM THE DISC (kit xd/open15 tools/vis15.lua): opening_event's darklugia_0100 joint 35 is HIDDEN (0x10) +
  RBILLBOARD (kind 4) with a BRANCH (FObj type 12) track - clip 75 shown (its own scale 0.1 -> 1.09 over frames ~5 - 15), clip 76
  shown frames 0 - 18 / hidden 19 - 30, clips 0 / 3 / 8 / 77 / 78 hidden. Not a 3.2 particle and not a light (rounds 11 / 14).
  The importer drops HIDDEN joints of character models (xd32c's BranchVis32 is room prop sets only), so the port has no flare.
* Repo: `models/BranchVis32` charShow15 / encodeOps15 / charTracks15 (the joint's own scale x the visibility; CON at the edges,
  LIN between); `ColosseumImport.CHARVIS15` (OFF: it changes XD model output, so it waits for the NEXT XD cache bump; env
  XD_CHARVIS15=1 for a kit-only import) -> `_model` passes showHidden, `_anims` rewrites the tracks. Colosseum unchanged.
  Test `tests/xd_round39o15_flare_test.lua`. Kit-only import with the flag: darklugia 2551 -> 2560 triangles, 7 textures.
* NOT DONE: in the kit-only import's film (out/r15_sbs_flare.jpg) the flare is still not visible on screen - next: a runtime
  probe of joint 35 (world scale per clip frame, Billboard kind-4 draw, the material's blend / z mode); then turn CHARVIS15 on
  with the next cache bump. The scene-10 pilot's flare: chopper_0100 has billboard joints 7 (kind 4) / 13 / 14, not hidden,
  no BRANCH - not traced.
* CAMERA vs LUGIA (Dolphin RAM, open15 camlug15.py: eye 0x8044710C + LUGIA's clip frame, vs run u14d's CAM14 / P12 z): in sync
  within ~1 tick at l11c5 / l11d1 / l11d2. The "+52 vs +62" is cut-relative: Dolphin shows scene 11 ~6 ticks after clip 75
  starts (disc loads while the old shot holds); not ported (load latency). Under heavy load the kit film (f15) shows the
  camera ahead of LUGIA - a per-frame clock-cap difference is suspected, not traced.

## Round 39 r14 XD OPENING (2026-12-23, -- xd39o14): flat 3.2 quads - the burst's tilted rings and radial rays (cache 31, no bump)
* FROM CODE (billboard draw 0x8012EE9C): only rows with flag 0x200 face the camera. Without it a quad is FLAT in its node's frame:
  q(Z, +0x50) x q(Y, +0x4C) on X / Y, first turned along the particle's local velocity (euler qz qy qx of atan2(-vy, |vxz|),
  atan2(vx, vz)) when the emitting node's row has 0x400, then by the node's quaternion. Repo: Xd18Ptcl.FLAT14 / flat14 (full13
  systems = the opening's banks only; battle unchanged), Xd39Ptcl.flatDraw through ParticleDraw1.trailHook (chained).
* Dolphin RAM (kit xd/open1 tools/p14.py, n14.py, cam14.py): 3.2 particle +4 = time LEFT, +8 local place, +0x14 local velocity,
  +0x20 node (+0 place, +0xC quaternion, +0x1C scale); camera eye at 0x8044710C. Banks start at tick +52; LUGIA's joint 0 moves
  +1.8 / tick in both (round 13's "fixed at -1392" was one state). Sizes already match (node scale 10 x half-extent).
* For XD-BFX: the same flat / velocity rule holds for battle banks (likely HYPER BEAM's spike rays); turn on per system with
  sys.full13-style gating after checking. Not done: the red eye flare (not a 3.2 particle; scene-11 light points have no red
  light), the type-2 "rp" mesh rows (blue flame column, dome, gold rays). Sheet: kit out/r14_sbs_flat2.jpg.

## Round 39 r9 XD OPENING (2026-12-23, -- xd39o9): the boot logos, the quarter glows, the mouth glow's wait traced (cache 30, no bump)

| Piece | File | What it does |
|---|---|---|
| the boot | `src/xd/Xd39Boot.lua` (new), `src/xd/XdApp.lua` (`A.BOOT`, tagged lines in `A.new`) | MEASURED on the running game (Dolphin power-on, kit xd/open1 frames/b7b, 60 video frames a second): black 10 -> cache 30's `logo_nintendo` (640 x 480 C4, fade in 30 / hold 100 / fade out 30) -> black 90 -> the `tpc_logo` movie (75 THP frames at 29.97) -> black 80 -> the `gs_logo` movie (130 frames) -> black 145 -> the title (its own fade in) and only then the title's song. A / START / a tap skips to the title (PORT CHOICE). Off in harness runs (env STEPS) and with XD_NOBOOT=1; XD_BOOT=1 forces it. A cache without the pictures / movies skips those steps. |
| the quarter glows | `src/xd/Xd39Ptcl.lua` (`isQuarter`, `sys.mirror`) | The opening banks' radial glows are QUARTER pictures (shipleave's one texture: 32 x 32 I8 bright in a corner); drawn unmirrored they were the square-edged glows of scenes 11 / 15 / 17. Mirrored on both axes as the battle path already does (Xd18Battle; RECONSTRUCTED there too: the texture rows' wrap bits are not read), and turned (`toTopRight`) so the bright corner is where ParticleDraw1's mirror quad puts the centre (shipleave's bright bottom-right corner drew scene 17's glow as two halves with a dark middle, run s9b). Run s9c: round glows centred on the ship / LUGIA. |
| test | `tests/xd_round39o9_boot_test.lua` (17 checks) | the boot's switch, the logo fade, the step list, a cache with nothing, the skip; isQuarter |

Sheets (kit xd/open1): out/r49_sbs_boot.png (Dolphin \| port pairs: logo, TPC, TPC end, GS, GS end, title), out/r49_sbs_glow.png.

Found, not changed:
* the HEALTH WARNING screen (shown first, waits for a button) is not ported: its picture is in no named fsys entry, in no other disc file
  (the FST's non-fsys files: GSfsys.toc, bg*thumbcode.bin, coupon.bin, maxbtl* / maxcng*.bin, opening.bnr, pkjb_test.bin, *.samp) and its
  words are not text (ASCII / UTF-16) in start.dol: most likely a picture in start.dol's data - a find + an import (a later bump).
* LUGIA's mouth glow late in scene 11: 35.20 (1) on LUGIA is a real wait FROM CODE (0x801C4034 -> 0x8029D6B4 yields until the model's flag
  0x4000, set by the clip step at the clip's end 0x800F45F8 / 0x800F463C, cleared by 35.17's 0x800F3524). The port starts lugiamouth 58
  frames into scene 11 (Dolphin ~13; scene 184 vs 133 frames): clip 75 is asked for before 38.58 / 44.16 / 35.19 (a wait) / 33.27, so the
  game may have played part of it before the shot starts, or its end frame (+0x88) is shorter than the port's clip. Not fixed.
* 0.155 / 0.156 (class 0 above 0x35: the host's vtable) not traced; the column down to the ship, the purple dome and the gold rays are the
  banks' type-2 MESH rows (class 0x80134E80, the 'rp' blocks) - the next round.

## Round 39 r7 XD OPENING (2026-12-23, -- xd39o7): the opening's particle banks, the lens flare, the boot capture (cache 30, no bump)

| Piece | File | What it does |
|---|---|---|
| the banks' trigger | `src/xd/Xd39Ptcl.lua` (new; installed by `Xd16.lua`) | FROM THE SCRIPT: 35.107 (bank ref, joint) on a character starts a bank - scene 11: SHADOW LUGIA gets lugiamouth + tractorbeam_rel after its clip 76, the ship shipsphere 1.8 s later; scene 17: the ship shipleave. No opening DAT clip carries an HSD particle track (kit tools/ptrk7.lua). FROM CODE: 0x801C586C -> 0x801C9058: a node on the character's joint (0x800FC918; +1 when the handler flag 0x20000 is set), the bank started (0x8012D26C) and attached (0x8012CFB0, follow mode 7). The port runs the bank's one root on Xd18Ptcl in the joint's frame and draws it through Ptcl12's depth-tested queue (rider world x posed joint). |
| their look | `Xd39Ptcl` (`ADD`, `NOENV`) | RECONSTRUCTED by eye: the 0x0800 billboards drawn additive (alpha-blended they were black squares over the rainbow rings), their environment colour dropped (lit squares on RGB565 pictures); Xd18Ptcl's battle DARK_ALPHA40 not applied (set nil around the opening's step only; Xd18Ptcl itself unchanged). |
| the lens flare | `src/xd/Xd39Flare.lua` (new) | op_lensflare READ FROM THE DATA: tag 0x7B1EE3F2, u16 4, u16 20 elements, u32 6 texture rows, at +0x2C elements { flags << 24 \| texture id, f32 place, f32 size, rgba }, then the texture rows (8 bytes: id, offset of a 3.2-bank texture header). 0.157 (ref, on, x, y, z): the sun = 35.111 (16) on the rig = rig joint 16 (35.111 answered for the rig only). Each element at t = place x 0.2 on the centre -> sun line, radius size x 0.1 H, colour x 0.5, additive; flag 1 = on the sun. RECONSTRUCTED (fitted to Dolphin scene 1, kit out/r47_sbs_flare.png). |
| test | `tests/xd_round39o7_ptcl_test.lua` (19 checks) | bank by ref, 35.107 start / fall-through, step / end, the joint frame, the flare file parse / place |

Sheets (kit xd/open1): out/r47_sbs_ptcl_c.png (Dolphin \| r7 \| additive-only run), out/r47_sbs_flare.png (scene 1). Dolphin boot capture:
frames/b7b (mov/b7b.txt), out/b7b_boot.png.

STILL DIFFERENT / NOT DONE:
* The banks' TYPE-2 rows are MESH particles on kind-3 texture rows (header 'rp' 0x7270, version 0x7D5, procedural shape values such as
  360 / 180 / 6): the purple dome (shipsphere), the gold rays and the tractor beam's shapes (tractorbeam_rel, 16 rows) - the biggest part
  of scenes 11 - 15's look. Not decoded, not drawn (class 0x80134E80). The billboards alone show sparks / rings / glows only, and part of
  them sit up at LUGIA rather than in a column down to the ship (the tractor beam's orientation; mode 7's turn not checked).
* LUGIA's mouth glow is not visible at scene 11's start (Dolphin: at 10 %); scene 17's shipleave glow shows a square edge.
* 0.155 (1.5, 0x14, 0, 1, 1, 1) before scenes 1 and 16 / 0.156 before 11 and after 17: a screen effect, not traced.
* BOOT (Dolphin, power-on, every 5th video frame): health warning (waits for a button) -> Nintendo logo (fade in 30 frames, hold 100,
  out 30) -> black 90 -> TPC movie (~150, ends white, fades to black) -> black 80 -> GS movie (~240) -> black ~150 -> title fades in
  (~75). Not ported (logo_nintendo .gtx + the two THP movies are in cache 30; the warning's picture is not).
* Scene 16's near-sea opacity and the lab's talk rule / light column: not worked this round.

## Round 39 r6 XD OPENING (2026-12-23, -- xd39o6): the near sea's draw order; what the opening's particles and the boot logos need from a bump (cache 29, no bump)

| Piece | File | What it does |
|---|---|---|
| the near sea | `src/colosseum/field/Field.lua` (the xd39o5 line moved after `XluPass77.last`) | The near sea (render mode 0x600060F2: XLU, no z update, vertex + material alpha, base map + 3 MODULATE layers, vertex alpha 0 - 0.5) lies over the room's sea (XLU, y 0) and writes no depth. Drawn before the room's translucent parts, the room's sea painted it out everywhere except where the sailors' bodies held the depth - so the swell showed only as a ghost texture on the bodies. Drawn after them it shows its foam over the whole near sea as Dolphin's (scenes 7, 11, 15 - 17); sheet out/r46_sbs_sea.png (Dolphin \| r6 \| r5). |

Still different: the sailors' bodies under the surface still show faintly (the swell's alpha is at most 0.5 x 0.99 here; Dolphin hides
them - the base TObj's alpha op is not kept on the part, not checked further). A TEST with the alpha doubled (kit SEAA=2) was not kept.

FOR THE v30 BUMP (prepared, not run; the coordinator bundles it with XD-BFX's camera data). From the kit's fsys listing:
* opening_event.fsys, four GPT1 particle banks (type 0x14): `lugiamouth`, `shipsphere`, `shipleave`, `tractorbeam_rel` -> through the
  battle particle import's GPT1 reader (colosseum_ptcl12 keeps only the 15 battle banks: add the opening's, keyed by archive + file id),
  plus their generator tables; `op_lensflare` (type 0x22, the lens flare 0.157 asks for: ref 0x2207_2200) - a new format (not decoded).
* the calls that start them (log): 0.155 (1, 0x14, 0, 1, 1) before scenes 1 and 15 (banks of type 0x14 loaded / bound), 0.156 (0x7B) before
  scene 11, 0.157 (lens flare ref, on / off) in scene 1, 45.16 (0x2053_1000) = the near-sea object; the emitters themselves are
  probably the 39.x natives on the riders (39.21 x 46 in scenes 10 / 11; the kidnap scene's 39.17 starts `truck_particle2`) - not traced.
* the boot logos: `nintendo_logo.fsys` (logo_nintendo, type 0x12 picture), `genius_logo.fsys` (logo_gs, 0x12), `movie_gs_logo.fsys` and
  `movie_tpc_logo.fsys` (type 0x2C header + 0x2E THP movie: Xd22MovieImport's patterns skip them - add `^movie_gs_logo$`,
  `^movie_tpc_logo$`), `movie_opening_demo.fsys` (the attract movie). Already in cache 29: ex_title's `logo_demo` (type 0x02 scene) and
  `cam_logo_demo_start` / `_stop` (type 0x18 cameras). The boot sequence itself (the order, the timings, the logo_demo scene's part) is
  not read: needs a Dolphin boot capture.

Not done this round: the lab's talk rule (the port's FieldEvents TALK_REACH 14 / TALK_ANGLE 75 are not from code; XD's talk test not found
in start.dol yet) and the platform's light column (most likely an effect of the same not-imported kind); the boot logo port (blocked on the
bump above for the logos' pictures / movies).

## Round 39 r5 XD OPENING (2026-12-23, -- xd39o5): the scene ends, the lights' clips, the near sea (cache 29, no bump)

| Piece | File | What it does |
|---|---|---|
| the scene ends | `src/xd/Xd15Opening.lua` (33.27 / 33.31), `src/colosseum/render/gfx/Gfx.lua` (`lodSkip`, the xd39o2 line) | A scene's camera ends a few ticks before its rig clip; the camera then holds its last frame (FieldEventCam), but `cut.evcam` is nil, so CHARACTER DISTANCE skipped everything 2,000+ units out again: scene 8's end showed empty sea instead of the captain, scene 10's end empty sea instead of the pilot. 33.27 now sets `cut.xd39o5hold` (cleared by 33.31 (0) / the floor change) and lodSkip draws while it is set. |
| the lights' clips | `src/xd/Xd39Lights.lua` (`animated`, `step`, `l.cur`) | Each cam_light DAT's sets 1 - 3 have clip 0 (colour + place keys over the camera's frames, GfxLightsImport.readClips): the key / fill lights travel with the ship and change colour (scene 10's set 3 black -> red from frame 40; scene 11's set 2 black -> white at 68 - 75, the dome's flash). The port held them still at the record's values. They now play through GfxLights.animate at the scene camera's frame (held at its end). The script asks for them with 44.16 / 44.17 (ref \| set, 0, 0, 1) before 38.17 (log). RECONSTRUCTED: 44.17 read as (clip 0, frame 0, ?), the clock = the camera's, held not looped. Scene 8's crew brighter, scene 11's ship blue until the flash then white (as Dolphin). |
| scene 10's pilot | `src/xd/Xd16Opening.lua` (`rootOn` sets `lit39`), `src/colosseum/field/FieldActor.lua` (the xd39o3 lights line) | The re-rooted pilot's origin is 4,766 units from its body, so its point lights (k2 1e-4) were seen from there: only the blue fill reached it (near black). A re-rooted rider is now lit from the rig joint its body stands on. |
| the near sea | `Xd39Lights` (`sea`, `stepSea`, `drawSea`), `Field.lua` (one line after Spot60) | FROM DATA: the archive's second "opening_event" model (type 4, 5 joints, skinned, the room's sea textures, y 10.8 - 16.2 over 400 x 800 units) has six clips of 122 / 51 / 133 / 250 / 64 / 119 frames = scenes 7 / 9 / 11 / 15 / 16 / 17. The script plays them with 45.19 (0, clip, 0, 0) (log: clips 0, 2, 3, 4, 5 before scenes 7, 11, 15, 16, 17). The port drew no such model: scene 16's sailors stood chest-high above the flat sea plane (y 0). It is drawn at the origin, its clip at the room rate, held at its end: the waterline is now at their shoulders. RECONSTRUCTED: handle 0 = this model (45.16's object), shown from its first clip on (45.18's flags not read). |
| test | `tests/xd_round39o5_opening_test.lua` (18 checks) | the hold (33.27 / 33.31 / lodSkip), the lights' clip at a frame and held, lit39, the near sea's clip / rate / hold / loop, other floors |

Sheets (kit xd/open1, Dolphin frames/o2 | port r5 q5f | port r4 p4i): out/r45_sbs_opening_a.png / _b.png (17 scenes), out/r45_sbs_lugia.png
(scenes 7 - 11, four points each).

Found, not changed:
* scene 9's "stray yellow object" right of LUGIA is a CIPHER helicopter (chopper_0000, a rig rider): Dolphin draws the same helicopter at
  the same place, hidden in its searchlight glare + beam (the particle / glare work below). Not hidden.
* scene 8 / 10 "95 %" frames: with the hold the port shows the held shot then the next scene; the remaining offset is the Dolphin cut table
  (232 + the camera lengths) being a few frames early against Dolphin's real cuts.
* the opening's particles / glare (searchlight beams, lens flares (0.157), LUGIA's mouth glow, the purple dome, the gold rays - also
  what makes scenes 11 - 15 golden - and the tractor beam) are NOT IN CACHE 29: colosseum_ptcl12 holds the 15 battle banks only and no
  generated table names the opening's. They need an import (the opening_event archive's particle files + the 45.16 / 0.155 / 0.156 calls'
  generators) = a cache bump: proposed to the coordinator, not done.
* the near sea draws translucent: the sailors' bodies show faintly through it (Dolphin's swell reads opaque with brighter foam - its
  second texture stage / blend not checked).
* not started: the lab's talk rule + the platform's light column, Gateon's corner camera (XD-STORY's per-room cameras), the boot logos.

## Round 39 r4 XD OPENING (2026-12-23, -- xd39o4): the night sky, SHADOW LUGIA's clips, scenes 10 / 11 / 15 (cache 29, no bump)

| Piece | File | What it does |
|---|---|---|
| the night sky | `src/xd/Xd39Lights.lua` (`hold45`, `frame45`, `jointClip`, `stepRoom`), `src/colosseum/models/MatAnim.lua` (`-- xd39o4`, one line in `ambient`) | 45.19 (object, clip, frame, loop) now drives the opening ROOM (f.room, object 0x1F200400): its .canm has 3 joint clips of 350 frames - clips 2 / 3 turn the sky dome (joint 5) 1.22 rad round y so the sunset side leaves the scenes' views (its 3 material clips are the same sea scroll). The room (skinned) is posed with clip k at 0.5 frames a tick, looping or held at its end; MatAnim follows (material clip k), and MatAnim.ambient leaves a held mesh alone. The two 45.19 calls on object 0 (scenes 7 / 11) are not the room. RECONSTRUCTED: the yaw is NEGATED (`ROOM_YAW_SIGN = -1`) - as decoded the dome turned the other way and the sun stayed in view; with it negated scenes 2 - 17 are night as Dolphin's (the port's room mesh is mirrored against the game's). |
| SHADOW LUGIA's clips (user report: the same swoop over and over) | `src/xd/XdFieldScripts.lua` (`-- xd39o4`, 35.17) | Each scene shows LUGIA (35.16 (1)) and asks for its clip in the same step (35.17: scene 7 clip 8 loop, 9: 3 loop, 11: 75 once -> 35.20 -> 76 loop, 13: 76, 14: 77 once -> 78 loop, 16: 78); the row had no actor until placeNpcs ran after the VM step, so every request was lost and LUGIA kept its default clip (the swoop). A row shown in this step is now placed at once and takes the clip (Colosseum's Round51 rule 1). |
| scene 10's pilot | `src/xd/Xd16Opening.lua` (`M.ROOT0`, `rootOn`) | chopper_0100 is modelled 4,766 units out (its bind pose and clip 2 hold joint 0 at (0, -72, -4766)): drawn at the rig joint it stood far behind the camera. A rider's root joint is put on the rig joint (every other rider's root is at its origin: no change). RECONSTRUCTED (35.51's attach code not read). |
| scenes 11 / 15's cameras | `src/xd/Xd15Opening.lua` (`-- xd39o4`, `M.START_AT_27`) | FROM CODE: 33.27 (0x801971C8) itself puts the field camera in mode 4 with the animation ([r13 - 0x7970] +0 / +0x18C / +0x190). The port started the camera at 33.31 - scenes 11 and 15 wait on LUGIA's clip (35.20) between the two, so their close-ups ran under no camera (sky only) and scene 11's camera was cut by scene 12's. The camera now runs from 33.27; 33.31 (1) does not restart it. |
| test | `tests/xd_round39o4_opening_test.lua` (15 checks) | the held clip (frame, loop / hold), ambient left alone, object 0, the root offset, 35.17 after a show |

Sheets (kit xd/open1, Dolphin frames/o2 | port p4i | port r3): out/r44_sbs_opening_a.png / _b.png (17 scenes), out/r44_sbs_lugia_a.png /
_b.png (scenes 7 - 16, four points each, Dolphin | port). The M5_out kidnap scene was re-run (out/p4k_kidnap.png): unchanged (it does
not use 33.27 / 33.31).

STILL DIFFERENT after r4:
* glare / particles (none added): searchlight beams, lens flares (0.157), LUGIA's mouth glow (10 / 11), the purple dome (11), the gold
  rays (12 - 15), the tractor beam (15). Scene 11's 45.18 / 0.155 / 0.156 calls logged (args in out/log_p4h.txt).
* lights: scene 10's pilot and scene 11's ship are darker / whiter than Dolphin's (the scene's light sets on characters).
* scene 16: the sailors still float chest-high (their rig joints j2 / j3 at y -9.6; the sea level / their swim clip 80 not traced).
* the lab's talk rule, the platform's light column, Gateon's camera, the boot logos: not started this round.

## Round 39 r3 XD OPENING (2026-12-23, -- xd39o3): CACHE 29, the opening's lights, the riders' rotation, the CIPHER truck

CACHE 29 (coordinator-approved, done once): src/xd/init.lua 28 -> 29. Imported in kit xd/open1 (appdata29) under IMPORT_LOCK
(released), published scratch_claude/xd/shared_xd29 (READY.txt) + RELOCATED_README UPDATE line.
* `Xd15Import`: a type-0x04 camera DAT's own light sets ride on its camera record (`cam.lights`, GfxLightsImport.read): the 17
  cam_light DATs (an ambient + 3 point lights each; 30 camera files in all).
* `Xd16Import`: each rig clip keeps `r` = every joint's world rotation (9 numbers a sample, columns normalised); `rotAt`.
* `XdBattleImport`: `classes` = the trainer class table (slot 0x804E8954; `name` u16 +0x06, `pay` u16 +0x00) - XD-MENUS' xd41m row
  (Xd41Text can read it instead of the 7000 + class - 3 rule). The "next bump" table's other open rows: the room lights were
  done in v25 (the pbr4 row was never marked), a member's gender needs no import (v24's deckTail).

| Piece | File | What it does |
|---|---|---|
| the scene's lights | `src/xd/Xd39Lights.lua` (new; installed by Xd16), `Field.lua` / `FieldActor.lua` / `render/XluPass77.lua` (`-- xd39o3`, one line each) | FROM CODE: 38.58 (file ref) (0x801C1710 -> 0x8002DA60) opens the file's `scene_data` and registers each light set of its +0x08 list (0x80105BC0, keyed by ref \| set); 38.59 (0x8002D9D4 -> 0x8002EE00) the same file's sets. The opening calls both on each cam_light DAT. The sets are POINT lights with no real distance falloff (k = 1, 0, 1e-10): each becomes an infinite light toward it from the lit spot (per character at its place; the room from the camera's eye) + the set's ambient, through CmdlMesh's classic path (`opts.lights`). Scene 1's orange sunset key and the night's blue (scenes 2 - 17) now light the ship, crew and sea. |
| the sky object | `Xd39Lights` (45.19) | FROM CODE: 45.19 (object, clip, frame, loop) (0x801BA48C -> 0x801C960C) sets an object's clip / frame / loop mode; the opening plays clip 0 (loop) in scene 1, 0 in 2, 1 in 3, 2 from 4 on. Applied to the opening floor's props - BUT the opening room has no props in the port (its animated DAT is f.room), so it changes nothing yet: the sunset sky is still up in scenes 3 - 14 (see below). |
| riders | `Xd16Opening` (`-- xd39o3`), `FieldActor:world` (one line) | a rider takes its joint's whole rotation (`rot39`): LUGIA now passes over the deck tilted, as Dolphin's scene 7. A rider whose REL row stands at the origin gets its joint's place as its placement at 35.51 (Field.placeNpcs skipped unplaced origin rows when they were shown). |
| the CIPHER truck | `XdFieldScripts` (`-- xd39o3`, one line in 35.29's place) | row 10 (`truck`) is shown (35.16) before 35.29 puts it on the road, so placeNpcs had skipped it at the origin and never made it again: a shown row with no actor now gets one when it is placed. The kidnap scene's truck arrival, its close-ups and the parked truck now play (out/r40_sbs_kidnap.png). |
| tests | `tests/xd_round39o3_opening_test.lua` (16) | class rows, rotAt, a rider's matrix, the lights (record -> opts.lights, 38.58 / 38.59) |

Natives of the kidnap scene still not modelled (logged): 35.45 (speed), 35.66, 35.80 (3 floats -> 0x8029CA7C, paired-single code),
35.89 (4 ints), 35.106 / 35.107 (int, int -> 0x801C609C / 0x801C9058), 35.109 (model -> 0x800F1BD0), 0.153, 33.18 - the scene plays
through without them. Class tables (FORMATS "Native dispatch"): 35's entry k at 0x8040C0D8 + (k - 16) * 4, 38's at 0x8040BD90,
45's at 0x8040BAA0, 44's at 0x8040BAF0.

STILL DIFFERENT after r3 (sheets: out/r40_sbs_opening.png Dolphin | r3 | r2):
* the SKY: the sunset dome stays up in scenes 3 - 14 (Dolphin: night from scene 2). 45.19 drives the room's animated set, which
  the port draws as f.room with its own loop (not a FieldProps prop) - the clip / frame / loop must be applied to f.room's
  animation player (not done).
* scene 10's helicopter pilot (row 11 chopper_0100, clip 2, 16 units in front of the camera) and scene 11's close-ups are still
  not seen - with or without the rotation; the chopper's own clip probably carries its body away from the joint (not traced).
* the bridge interior's cream walls are not darkened (their materials are not marked lit: GX lit them by the set's lights).
* point / spot lights' animation (the clips of the sets: scene 3's moving searchlight) not played; particles / glare -> XD-BFX.
* the lab after the sim (not fixed, measured): virtual_end leaves MICHAEL at (44, 16) turned -66 degrees, i.e. straight at the
  operator (row 5, at (25, 25), 21 units off); FieldEvents' reach (the radii + 14) takes him, so A re-opens "another battle?".
  Dolphin's A did nothing there; the game's talk test (reach / the talk region) is not read, so no rule was changed. The sim
  platform's green light column is missing (an effect: not found in the room's props).
* Gateon (M6_junk_1F): the field camera is still the port's free camera (Dolphin: a fixed high corner view); the XD field camera's
  per-floor data is not found yet. Room lights exist since v25.
* Boot logos: Dolphin shows Nintendo / The Pokemon Company / Genius Sonority before the title; the port goes to the title. In the
  cache: ex_title's `logo_demo` (a 3D scene, bounds +-2,100) and its cameras `cam_logo_demo_start` (220 frames) / `_stop` (20) -
  probably the logo sequence's scene; the company logos' pictures were not located. Not ported.

## Round 39 r2 XD OPENING (2026-12-23, -- xd39o2): the opening cinematic, KRANE's close-up, the rest of the opening against Dolphin (cacheVersion 28, no bump)

| Piece | File | What it does |
|---|---|---|
| the S.S. Libra | `src/colosseum/render/gfx/Gfx.lua` (`-- xd39o2`, one line in `Gfx.lodSkip`) | CHARACTER DISTANCE (people farther than the option's distance from the field camera's target are not drawn) measured from the player's spot. The opening's riders sail 3,000 - 5,000 units out, so the ship, its wake, the helicopters, SHADOW LUGIA and the sailors were never drawn in scenes 1 - 11 and 15 - 17 (sky and sea only). While a scene's file camera (`cut.evcam`) runs, nothing is skipped. |
| the rig | `src/xd/Xd16Opening.lua` (`-- xd39o2`) | The rig is the value play_init hangs the riders on (35.51's parent, kept). Before, any actor-less row counted as the rig: a hidden rider's own 35.17 (LUGIA's / a helicopter's clips 1, 8, 78) restarted the rig on that clip and 35.19 waited on it - the scenes played 0, 1, 2 .. 5, 8, 6, 7, 1, 8, 1, 9, 1, 10, 78, 12, 1, 13 .. Now 0 .. 16 in order, their lengths the cam_light cameras' (Dolphin's cuts at 232 + the 17 lengths, to the dump). |
| KRANE's close-up | `src/xd/Xd39Krane.lua` (`-- xd39o2`, `M.ZMIN`, `M.push`) | The snatch camera's keys end 5.2 units in front of the anchor (fov 60): the face filled the screen (user report). The whole camera is moved back along the anchor's forward line so the eye stays ZMIN = 7 in front of it (RECONSTRUCTED, fitted to Dolphin k1 515 / 528: the game's own rule is not read). |
| test | `tests/xd_round39o2_opening_test.lua` (15 checks) | the rig value, a hidden rider's 35.17 / 35.19, the CHARACTER DISTANCE skip under a file camera, the close-up's push |

DOLPHIN (kit xd/open1): xd11's states, `py/drun.py --keep N` (the dump thinned while it runs; Dolphin restarts framedump_N when the
picture size changes, so kept frames are moved out as frames/NAME/sSEQ_N.png). frames/o2 = s4 -> YES -> the whole cinematic (every 5th
dump); frames/o1 = s4 -> the cinematic, the sim battle (A mashed), the lab after it. Story scenes with no playthrough: `tools/ck2dol.py`
pokes a port checkpoint's flags / values into xd11's s9 through the game's descriptor table (`tools/xdram.py`) and asks the floor manager
for a floor (0x80446F2C / [r13 - 0x4CD0]) - the warp works: w90 (story 90, M5_out: the kidnapping scene), w180 (story 180, M6_junk_1F).
Sheets (Dolphin left): out/r40_sbs_opening.png (17 scenes, aligned per scene), out/r40_krane_sbs.png (Dolphin | ZMIN 7 | round 39),
out/r40_sbs_sim_lab.png (the sim battle and the lab), out/r40_sbs_kidnap.png (story 90 at M5_out).

STILL DIFFERENT (by eye, ranked):
* Opening: the scenes' LIGHTS - Dolphin's ship is orange in the sunset (scene 1) and blue-tinted at night (scenes 2 - 17), the crew's
  whites pale blue; the port draws everything full white. The cam_light_NN DATs (type 0x04) carry four lights each, not in the cache
  (Xd15Import keeps only their cameras) - NEEDS A CACHE BUMP (GfxLightsImport.read on each cam_light DAT, applied per scene by 33.27).
* Opening: the SKY - night from scene 2 on in Dolphin, the sunset sky until scene 14 in the port (38.58 / 38.59 / 44.16 / 44.17 stubbed:
  the cam_light's model part / lights - not read).
* Opening: particles and glare - the searchlight beams, the lens flares, LUGIA's mouth glow (scene 11), the purple dome over the ship
  (11), the gold rays and the tractor beam (14, 15) are missing (the GPT1 banks shipsphere / lugiamouth / tractorbeam: not run).
* Opening: scene 10's helicopter pilot close-up and scene 11's LUGIA close-up show only the sky (characters not placed or hidden); scene
  7's LUGIA lies on the deck in the port (Dolphin: its wing passes overhead - riders take no pitch / roll); scene 16's sailors float
  chest-high (Dolphin: shoulders in the water).
* Sim battle: "ORRE COLOSSEUM" + "SIM TRAINER LOSTEN would like to battle!" before the first command (Dolphin goes straight to it) ->
  XD-MENUS; the stage's stands (XD-BFX). The lab: the sim platform's green light column is missing; after the scene, A in the port
  re-opens the operator's "another battle?" talk (Dolphin: nothing - talk range / facing).
* Kidnapping (story 90, M5_out): the CIPHER TRUCK (row 10 `truck`, at the origin until the script moves it) is never drawn - the port's
  scene has no truck arrival and no parked truck. Natives met and not modelled there: 35.45, 35.66, 35.80, 35.89, 35.106, 35.107,
  35.109, 0.153, 33.18 (39.17 starts `kidnap_location_*_walk` and `truck_particle2`). The armour colour -> XD-BFX.
* Gateon (story 180, M6_junk_1F): the game's field camera is a high corner view with warm point lights; the port's is a top-down view,
  flatter and brighter. Leaving Gateon itself (a world-map trip) was not reached by the poke method.

## Round 39 XD OPENING (2026-12-22, -- xd39o): KRANE held by CIPHER in the snag tutorial battle (cacheVersion 27, no bump)

User report: "In dolphin ... it's saying to throw a pokeball and shows the professor captured by the enemies". Follow-up: "the
camera in the doctor capture scene zooms in on the enemy characters chest". This is BATTLE 224 (SPY NAPS and his Shadow
TEDDIURSA outside the HQ LAB, story 90 -> 100). Read in start.dol: one step function, 0x80225F2C (steps 0..7). Every caller first
checks the battle row's +0x12 = 0xE0.

| Piece | File | What it does |
|---|---|---|
| scene | `src/xd/Xd39Krane.lua` (XdBattle `-- xd39o`) | Battle model 0x40 = pkx_klein_2101 (KRANE held by a Cipher peon), placed at game (78, 0, 20) turned -pi/2 and kept up for the whole battle. Steps 3 / 4: kind-4 event 0xF9 `wzx_battle_event_snatch`, run after "would like to battle!" and before the foe's send-out, with the HUD off. Step 5: event 0x13C `wzx_battle_event_snatch_02` + line 20484 (two pages at \1n), before the first command. Steps 6 / 7 (0x8001E3E0, the command menu's answer 0 = FIGHT): 0x13C again + line 20485 (start.dol's table, window 2 = the talk box), then back to the command menu. Battle 224 cannot be fought; only a ball ends it. |
| camera | `Xd39Krane` (Xd17Battle.seqCam wrap), `src/xd/Xd17Battle.lua` (`-- xd39o`, near plane) | Each step's sequence camera is held to the step's end. It is anchored on the handle's row joint (`row.j[j17]` = joint 12, Colosseum's 0x8017865C rule), not on the model's origin: from the origin, the keys end on the peon's chest (the user's report). Near plane 0.5 while it runs. |
| HUD | `src/xd/XdBattleHud.lua` (`-- xd39o`) | A line flagged talk39 is drawn in the talk box (Xd24Msg.drawTalk). |
| test | `tests/xd_round39_opening_test.lua` (38 checks) | |

Dolphin (kit xd/open1, the user's disc; the state is copied from bfx1's b224f): frames/k1 (mash A: intro, snatch, spot,
HURRY, FIGHT -> "that's not it!" loop) and frames/k2 (ITEM: the BALLS pocket in that state is empty, and CANCEL returns with no
line). Sheet: out/r39_krane_sbs.png (Dolphin | before | after).

RECONSTRUCTED:
* The place mapping (port x = game z, port z = -game x, facing + 90), checked against Dolphin's command view (KRANE just right of
  and behind NAPS).
* KRANE's clip during the steps is 77 (the struggle). The motion rows name animation 76 (0-based) for rows 0 and 5, so this is
  probably right.
* Only the camera's x / z follow the joint (y stays on the ground).

Gaps:
* The snatch close-up still ends nearer than Dolphin, by about 2 units. KRANE's head leans further forward in the port's pose.
* In the close-ups, the battle stage looks turned against the battlers: Dolphin shows the LAB behind KRANE, the port shows trees.
  Reported to BATTLE-FX.
* The peon's / NAPS's armour is dark grey in the port and white in Dolphin (materials).
* The snag throw itself (Michael's clip, the ball's shakes) belongs to BATTLE-FX. There is no Dolphin throw reference yet: the
  state has no balls.
* The rest of the opening (THP movies, the sim, the HQ lab, Gateon) was not compared this round.
* XD cache 28 appeared mid-round with no shared_xd28 published, so no port runs were possible after that.

## Round 36 XD-CHAMBER (2026-12-22): the PURIFY CHAMBER's own screen and the purification ceremony against Dolphin (cacheVersion 27, no bump)

<!-- xd36c -->
| Piece | File | What it does |
|---|---|---|
| the chamber's screen | `src/xd/Xd36Chamber.lua` (new) | drawn from the cache (every piece was already in cache 27): the HOLOGRAM = hologram_menu_d's `r_hole_rl` (its pad group of the SET's count shown, the others' skinning collapsed; the Shadow POKeMON on the middle column's top, the ring on the group's pads; the stage turning; the ring members in a pale hologram pass, the Shadow POKeMON with a violet pass; sparkles = battle sequences wzx_relive_01 / 02 / 03 looped); the SET strip = window 0x72 (relivehall_menu's digits, each SET's TEMPO / heart bars) + the SET box 0x71 moved over the chosen digit; A = EDIT / SWITCH / CANCEL (53556 ..); EDIT = the SET ARRANGEMENT: `relive_csr` through `cam_relive_csr` behind window 0x67 (uv_rlv_bg_01's panels, the TEMPO wedge, the heart cells, the type tags, FLOW, PC/PARTY POKeMON, BACK), the node circle (csr_00's rings), the catch cursor (uv_rlv_psc_catch_cursor), member menu MOVE / SUMMARY / CANCEL with "What shall I do with this" (53520); Z / the PC/PARTY button = the PC box screen's own windows (Xd27Pc: the boxes, Z = the party): pick a member up (the deposit), put it on a spot (the Shadow POKeMON only in the middle), put a held member into an empty box cell (the withdraw); B = 53595 / 53596 questions; song stm_bgm_relivehall, the room's song back on leaving. Pad (L / R = SETS, X / Y = Z), keyboard (Q / E, C / Tab) and touch (digits, rows, nodes, buttons) |
| the ceremony | `src/xd/Xd36Ceremony.lua` (new; replaces XD-STORY's Xd27Ceremony draft as the scene) | A on a SET whose Shadow POKeMON is open: the song stm_bgm_relive_ceremony, the way in (cam_r_hole_rl_rl_start + the stage's tunnel clip 4), the close look (cam_r_hole_rl_rl_loop + clip 5), battle sequence wzx_relive_main (event 0x4D) on the Shadow POKeMON (its colour commands, its sphere model at the hologram's scale, its particles), the purified view, the fanfare stm_me_me_relive, line 50503 "<name> opened the door to its heart!"; A -> Xd20Chamber.purify (unchanged: Xd8Field.purify, wrapped by Xd25Evo -> queuePurified -> the evolution when the field is free) |
| hook | `src/xd/Xd20Chamber.lua` (`-- xd36c`, six lines) | C.new makes the Xd36 screen when the cache has the hologram; update / draw / keys / pad / touch go to it; the TEMPO / step / purify rule is untouched (XD-STORY's) |
| tests | `tests/xd_round36_chamber_test.lua` (32) | pads / nodes / gauges / ready / the ceremony timeline / the screen's flow (L / R, EDIT, MOVE, the picker's deposit and withdraw, the last member, the questions, 53597) |

THE DOLPHIN REFERENCE (kit scratch_claude/xd/chamber1, NOTES.txt): a state from evodol1's evo_a0 with SET 1 poked (a Shadow
TEDDIURSA - shadow record 1 snagged, gauge 0 or 1000 - and 1 / 2 / 4 ring members) and the floor manager asked for floor
0x3A6 the way native 38.39 does (FORMATS "Round 36"): the real chamber opens at once; dtm-scripted pad, frame dumps at 60
a second (frames/c3 the ceremony, cb2 / cb3 / cb4 the menus, EDIT and the picker, cc1 the overview with four). Sheets:
out/r36_sbs_screen.png and out/r36_sbs_ceremony.png (Dolphin left, the port right).
MATCHES BY EYE: the screen's layout and its parts (the strip and box, EDIT's window 0x67, the cursor, the menus, the
questions, the picker's windows), the hologram's stage / pads / members / camera framing (fitted), the ceremony's way in
and tunnel timing (+56 / +86 / +186), the line's text and timing (+1050 vs +1064).
STILL DIFFERENT (listed in the round's report): the stage's light beams draw brighter than the game's; the tunnel's blue
ring / flash at +226; the close look frames the Shadow POKeMON wider (the game is closer, with the teal swirl round it);
wzx_relive_main's sphere draws as rings (the game: a glowing green ball) and the aura-break rays / green sparks are
missing; the purified view is wider than the game's; the edit screen's faces are the battle faces (the game: small icons);
the picker's box wallpaper; the centre figure in Dolphin's overview is the field player left over by the poke (not
ported). Audio: the DSP dump shows the ceremony song from +10 to about +900, then silence through the line (no fanfare at
the line: the port plays stm_me_me_relive at +780, RECONSTRUCTED).

## Round 38 XD SUMMARY + MENUS r1 (2026-12-22): the summary from its own windows, every entry point, against Dolphin (cacheVersion 27, no bump)

<!-- xd38m -->
USER: "Make the XD summary screen use the proper ROM art too". `src/xd/Xd38Summary.lua` replaces round 11's reconstruction (Xd11Summary.draw / key hand over by one tagged line each; Xd11Summary stays the fallback, `Xd38Summary.ON = false`). The screen = window 0x5E + the page window 0x5F INFO / 0x60 STATUS / 0x62 MOVES / 0x63 RIBBONS (FORMATS "xd38m"): the red stripes, the model frame, the title pictures, the 1 2 3 4 digits, the A / B capsules and glyphs, the ball, the marks, the status icon, the type pictures, the HP / EXP bars, the heart gauge, the description panel and the type chart (its names are the texture's own - Xd35Learn's hand mapping of common 3001.. removed), from the cache's parts / textures / texts. Rules from the callbacks 0x80035F98 / 0x80035088 / 0x80033E9C / 0x80033440 / 0x80034F38: pages 1..4 without wrap (Dolphin), A INFO on MOVES -> the info mode (cursor 0xF2, A SWITCH reorders, held 0xF7; none for a Shadow POKeMON), B leaves it / closes with the 0.5 s fade to black (opening: 0.25 s from black), back to the member's action window; a Shadow POKeMON: OT / ID "?????", the nature "????" while the heart level < 3, the STATUS page's heart line + HEART GAUGE (five 38 px segments) instead of EXP, Shadow moves with no type picture and "--/ --" PP, NEW (part 0xF8) on its locked moves, the purple aura (RECONSTRUCTED). Sounds: window 0x5E's set 6 (cursor 0x10 / decide 0x11 / cancel 0x12, through Xd20Menu.pick). Touch: digits, halves, the B capsule, move rows (Xd7Ui, one line).
ENTRY POINTS: party (Xd12Menu), PC (Xd20MenuPc), the move-replace screen (Xd35Learn: the MOVES page in the learn mode - five rows, A SET, the red row frame, NEW, the description + chart; the model framed by height as Dolphin's URSARING), the battle (XD battles open no summary: none in the port), the Purify Chamber (API `Xd38Summary.overlay / overlayKey / overlayDraw / overlayDone`; the 3 lines sent to XD-CHAMBER, Xd36Chamber not edited). YES / NO: the chamber's and every field choice (nickname included) draw window 0x35 (Xd20Menu.yesNo / Xd35Choice). THE MOVE-LEARN LINES now draw over the PARTY screen (the field + the member panels, the learner selected: Xd35Learn.chain sets f.learn38, Xd25Evo.draw3d one line, Xd11Party `u.bare38`), as Dolphin l1 .. l3.
DOLPHIN (kit scratch_claude/xd/sum1, NOTES.txt): states/m1 (START open) -> mov/sumn (party, SUMMARY, every page, B) and a Shadow lead by poking (lead +0xBA = shadow id 1, the shadow table entry 1 +0x24 heart = 1000 / 3000; the table = [r13 - 0x4728] + 0xE380, 0x48 a row: byte 0 >> 5 = state (4 purified), +0x1A species, +0x24 heart) -> mov/sums (+ A INFO). Sheets (Dolphin left): out/r38_sbs_normal.png, out/r38_sbs_shadow.png, out/r38_sbs_entry.png.
RECONSTRUCTED / gaps: the 0x38 colour (measured 255,173,0), the value print's tracking (-2 px) and code 0x07's narrower print, the model distance (matched by eye: TEDDIURSA / URSARING), the type tag = type row +0x04 - 0x12A and the ball parts (not in cache 27 - see the next bump), the description id (name + 8500, Shadow moves + 8502), the Shadow aura (the game's particles not decoded), no ribbons / markings / POKeRUS in the port's members. The stat numbers differ from Dolphin only because the poked state kept Lv-10 stats. NOT DONE: XD-CHAMBER's report of the PC wallpaper (Xd27Pc box 1 green vs Dolphin tan) - left for the next PC round. Tests: tests/xd_round38_summary_test.lua (64).
CACHE 28 (coordinator-approved, USER: "make the shadow lugia face icon use the dark one too"): src/xd/init.lua 27 -> 28 - Xd8Import keeps poke_face's `face(%d+)dark` (xd_r8.lua `facesDark[249]` = face249dark); XdBattleImport: type rows `tag` (+0x02) / `nameId` (+0x08), move rows `desc` (+0x2C, 0x8013D4DC field 0x22), `balls` (common_rel slot 0x804E88CC), and the species-model rows to 0x1A1 (xd28s) now in the cache. Real-launcher import from the disc in place under IMPORT_LOCK (released), kit xd/sum1 appdata28; published scratch_claude/xd/shared_xd28 (READY.txt), RELOCATED_README UPDATE line; BATTLE-FX / CHAMBER / OPENING / STORY told. XD001's FACE: `XdBattleHud.face(me, sp, m)` + `Xd28Dark.darkFace(m)` (the model's rule: LUGIA + an unpurified Shadow id) -> face249dark in the HP box (XdBattleHud, Xd26Hud), the party (Xd11Party), the PC (Xd20MenuPc / Xd27Pc), the chamber (Xd36Chamber, XD-CHAMBER's two lines); purified = the normal face. Dolphin: lead poked to LUGIA + Shadow id 73 (mov/sumlu): party face / summary sheet out/r38_sbs_xd001.png (the HP box side by side waits for BATTLE-FX's battle-401 state). A genderless species never shows a mark (Xd11Summary.gender). The summary's model is framed on the posed box (XD001 / TEDDIURSA close; URSARING ~20 % smaller than the game's).


<!-- xdss1 -->
## XD-SHADOWSPOT-1 (2026-12-23, -- xdss1): the "?!" spot look's camera and the AURA READER pop (cacheVersion 32, no bump)
USER: "Michael spotting a shadow Pokemon is missing his eyeglass popping out and the camera scene that goes with it."
FROM CODE / DISC (read at run time, kit scratch_claude/xd/ss1 tools/visor*.lua, camlook*.lua): 0x80226148 plays seq 0xA0 wzx_dark_pokemon_look (cam36 seq 1645) on the reaction model pkx_rinto_1102, motion row 6 = clip 64 (85 frames). The sequence's camera: 85 frames, eye model-local (-20,6,30) -> held (6.4,9.5,16) over frames 42..67 -> the face close-up (-1.8,8.4,11) at 80, fov 30 -> 27 (41..68). Clip 64: the AURA READER arm j67 scale x 0 -> 1.07 over frames 51..56 (j63, an XLU envelope mesh on j64..j67), the lens piece j62 (XLU rigid, 5 triangles) 0 -> 1.07 over 59..64. j9 (HIDDEN DObj under the hand locator j8) keeps type-11 keys of 0 (stays hidden).
THE BUG (port run a1): the look's sequence left fx1seqs ~45 ticks in, so Xd17Battle.seqCam dropped the shot and the camera turned to the POKeMON before the pop (never on screen); the shot also ran at ANIM_RATE 60 a second while the clip runs at MotionRate1's 30.
MEASURED (Dolphin bfx1 frames/b224i): look from 838-840, hold framing ~+42, arm ~+50, lens ~+54..56, close-up ~+72..82, cut to TEDDIURSA + aura at 926: camera and clip advance one frame each per dump frame (the same rate).
FIX (src/xd/Xd22Spot.lua): self.look22 + M.lookCam + an Xd17Battle.seqCam wrapper hold the look's camera on the clip clock (M.camRate = 60 x MotionRate1.RATE = 30 a second, clamped to the last frame) until the look ends (e.until22); a CUT (xd17.eye = nil) to the 0x3A shot. RECONSTRUCTED: the hold to the look's end. Sheets: scratch_claude/xd/ss1/out/sbs_a2.jpg (Dolphin | port, +0..+90), out/lens_917_vs_a3_63.jpg (the visor close-up), out/p_a3_end.jpg (the cut). Test tests/xd_ss1_spot_test.lua (12).
FOR THE NEXT XD CACHE BUMP: j62 rests at scale 0,0,0 with no inverse-bind matrix (+0x38 = nil); HsdScene's bindSpaceOf then uses its singular rest world and collapses its 15 vertices to one point (the inner, darker lens tint Dolphin shows over the eye at 905..917 is missing; the rest of the visor shows). Import fix: for a joint with no IB whose rest scale has a 0 axis, decode its rigid vertices in the rest world with the 0 scales replaced by 1 and store that matrix's inverse as the joint's invBind (Skeleton then scales the part in from 0 with the clip). Probably no Colosseum change needed (check Colosseum discs for zero-scale rest joints before sharing it).
OPEN: the global XD sequence-camera rate - ANIM_RATE 60 (xd40b4, measured against dump frames read as ticks) vs the clips' 0.5 a tick from code: this scene shows the camera and the clip at the SAME rate in Dolphin, so either the dump frames are 30 Hz and every XD sequence camera runs twice too fast, or XD's clips run at 1 a tick; only the look's camera is put on the clip clock here. TEDDIURSA's aura shows ~6 frames after the cut (Dolphin: at once) - 0x3A timing (BATTLE-FX).

## XD-THROW-2 (2026-12-25, -- xdthrow2): the throw's ball in the trainer's hand (user bug; cacheVersion 35, no bump)
USER: "the ball isn't sitting in his hand ... his hand closes getting ready to throw it but it's not around the ball". CAUSE (FROM DATA): wzx_throw_* record #1 (the ball model, role 4 = place + turn) sits on motion-row slot 7 = a LOCATOR joint (MICHAEL pkx_rinto_0101: joint 7; agents / sailors: joint 5); its JObj POSITION reference (RObj 0x90000001) puts it on the hand joint (rinto 7 -> 63) - read from the disc by the kit tool only - but the XD import keeps no references (no colosseum_robj36.lua in the XD cache), so the ball hung at the locator's own place beside MICHAEL's head through the whole wind-up. The locator's own track is still until the release, then flies the ball's arc.
FIX: new src/xd/Xd61Throw.lua (installed by Xd17Battle; XDTHROW2=0 off): the held ball takes the hand's place + the locator's turn until the locator's own place moves (the release, RECONSTRUCTED: the RObj animation is not read), then the locator's place; it goes when the next sequence starts after the release (OPEN / the wild flight: Dolphin shows one ball). Target: the cache's references when present, else the joint sitting exactly on the locator in the bind pose (M.bindTwin; 104 / 113 of the disc's position references; MICHAEL and the agent / sailor trainers right; agent_m_a* / agent_f_a1 / kenkyuin_a1 get no guess = unchanged until V36). No hand joint is scaled to 0 during the throw (probe): the hand mesh is not swapped; it now closes around the ball. Sheets: scratch_claude/xd/throw2/out/throw2_sendout_sbs.jpg (Dolphin b224g | before | after), out/throw2_catch_sbs.jpg (Dolphin wc9 | after). Test tests/xd_throw2_test.lua (18).
V36 CANDIDATE: XdImport runs colosseum/Robj36Import.collect through pkxView (+ .write at the end) so colosseum_robj36.lua exists for XD; Xd61Throw then uses the real references for every trainer.

## XD-CATCH-17 (2026-12-25, -- xdcatch17): battler / trainer silhouette shadows; the battle floor's brightness (cacheVersion 35, no bump)
<!-- xdcatch17 -->
`src/xd/Xd77BattlerShadow.lua` (new; installed by one Xd76BallShadow.install line; XDCATCH17_SHADOW=0 off) + one tagged line in `src/colosseum/render/gfx/Gfx.lua` (casters() skips `a.noCast77`) + `src/colosseum/render/gfx/GfxLayers.lua` RAS17 (XDCATCH17_RAS=0 off). Test tests/xd_catch77_test.lua. Kit scratch_claude/xd/catch1 (NOTES "XD-CATCH-17"; tools17/; runs k17a/k17b (shadows, MEDIUM / HIGH+next-gen), k17p..k17x (floor probes), k17y/k17z/k17h (floor fix)).
- SHADOWS: the GSmodel shadow slots (XD-CATCH-16) for every shown battler + trainer: each model drawn from the stage's black point light into its own 512 x 512 canvas (dpiscale 1; 256 on a phone with a small shadow size), projected onto the floor plane by a decal (alpha >= 0.5 -> black at 0.50, hard edge). SHADOWS = OFF (LOW preset) draws none; with BLOB / MAP the casters skip the port's blob disc and shadow-map pass (no double shadows). Sheets out/k17a_sheet.jpg, out/k17a_crop.jpg (port vs Dolphin wc12 300: the same silhouette), out/k17b_sheet.jpg.
- FLOOR: esaba_A_bf's floor is unlit VERTEX colour x TEX0, then a MODULATE lightmap and an ADD "light pool" TObj. HSD applies the DIFFUSE TObj chain before the raster colour; the port applied the vertex colour first, so the pool was added unscaled (floor 151,133,81 vs Dolphin 109,100,67). XD now scales non-MODULATE DIFFUSE layers by the raster colour: 109,99,67. Colosseum keeps the old order (not compared with Dolphin). Sheet out/k17y_floor_sbs.jpg.
- LEFT: GROW64 on send-out / recall; POKE OUT wide shot closer in Dolphin; Colosseum stages with ADD / BLEND layers should get the same RAS17 check vs Dolphin.

## XD-CATCH-16 (2026-12-25, -- xdcatch16): the POKe BALL's drop shadow; no dark disc in the shake shot (cacheVersion 35, no bump)
<!-- xdcatch16 -->
`src/xd/Xd76BallShadow.lua` (new; installed by one Xd60Catch line; XDCATCH16_SHADOW / XDCATCH16_NOBLOB = 0 off) + one tagged line in `src/colosseum/render/gfx/Gfx.lua` (_blobsDraw skips `a.noBlob16`). Kit scratch_claude/xd/catch1 (NOTES "XD-CATCH-16"; tools16/; runs k16a..k16c (wild GLIGAR), s16a (224 snag)).
- SHADOW (FROM CODE, RAM image at the shake): the game's "GSmodel shadow" (0x800FD4D4) keeps 5 slots (0x80443358) of HSD_Shadow = a texture rendered from a light camera and projected on the scene; slot 1 holds the ball. Its camera eye = the battle stage's BLACK point light (FROM DATA: every *_bf light set has one high over the arena; esaba_A_bf (-34.692, 133.363, -51.383)); shadow colour byte 255 - 0x80, 512 x 512. PORT: the ball (a 0.45 sphere) is projected from that light onto the battler's floor plane per pixel, the floor x0.50 (MEASURED Dolphin wc12 360: x0.47). Land / shake / miss steps (wild + snag); the get not shadowed. Sheets out/k16b_land_sbs.jpg, out/k16b_crop.jpg, out/s16a_crop.jpg.
- NOBLOB: the shake shot's ~6-unit dark disc round the ball was Gfx's BLOB option (MEDIUM preset) treating the lent sequence model as a caster; XD sequence models opt out. Sheet out/k16c_shake_sbs.jpg.
- LEFT: the battlers' / trainers' silhouette shadows (the same slots; port draws none - a render-to-texture item); the port's floor ~1.4x brighter than Dolphin in the land / shake shots (sky / rocks match); a 1-2 frame undimmed wide flash at the SHAKE's first frame (data camera f0 is the close shot; Xd40Cam / Xd40Bfx step start); GROW64 on send-out / recall; POKE OUT wide shot closer in Dolphin.

## XD-CATCH-15 (2026-12-25, -- xdcatch15): the snag miss burst - rings at full size, the gold beam rising from the ball (cacheVersion 35, no bump)
<!-- xdcatch15 -->
`src/xd/Xd60Catch.lua` (GEN15 / ORI15; XDCATCH15_GEN / _ORI = 0 off; wraps SeqPlayer1.genScale and Xd40Ori.matrix from its install, no edits to those files). Kit scratch_claude/xd/catch1 (NOTES "XD-CATCH-15"; tools15/; port runs s15a (before), s15b, s15c (after), w15a (wild GLIGAR); sheets out/s15a_miss.jpg, out/s15c_miss.jpg, out/s15a_ballcrop.jpg, out/w15a_ballcrop.jpg).
- FROM DATA: wzx_snatch_miss_* record #2 = x164 (GPT1) generator 8, whose program starts gens 121..128; 128 is a type-0 mover (velocity 0, 0.1, 0.3, gravity 0.008) that starts 129 (gold) + 138 (sparkles) every frame for 40 frames = the gold beam. The record is role 7 anchored (flags bit 0) on path #1, whose frames tilt ~35-42 degrees about x (no scale).
- GEN15: the port scaled the burst by TEDDIURSA's size class (Xd37Fx, class -2 = 0.5); MEASURED sn14 423 the rings are 2.0x the port's -> a WORLD step (head flag 4) keeps generator scale 1, as its camera does (0x801A70B8). RECONSTRUCTED (the generator start's handler for a world head not traced).
- ORI15: the beam ran screen-left (turned by the hidden POKeMON's joint); a world step's anchored generator now takes its anchor path's turn at the path's frame x the world turn (SeqPlayer1's ride rule; Xd40Ori's role-7 rule, FROM CODE 0x801DB490). The XD cache has no Place2 table, so the path itself is read. Run s15c: the beam rises from the ball as in Dolphin 419..427.
- Item 2 (the "snag land camera 1.35x too far"): NOT REPRODUCED. Crops at 640x480 give the snag ball 135 (Dolphin 410) vs 128-133 (port) px and the wild ball (wc9 390 vs w15a) the same - within ~4%; ball centre and horizon match. No change.
- Test tests/xd_catch75_test.lua (git add -f).
- Left: item 3 (GROW64 on send-out / recall; the ball's drop shadow - Dolphin draws a soft dark ellipse under the ball in every land / shake shot, wild and snag), item 4 (the dark shake shot), POKE OUT wide shot closer in Dolphin.

## XD-CATCH-14 (2026-12-25, -- xdcatch14): the snag break-out against a Dolphin dump - result lines whole, the line's tail and its shot held, the foe box into the nickname prompt (cacheVersion 34, no bump)
<!-- xdcatch14 -->
`src/xd/Xd60Catch.lua` (FULL14 / TAIL14; XDCATCH14_FULL / _TAIL = 0 off), `src/xd/Xd72Nick.lua` (BOXOFF14; XDCATCH14_BOXOFF=0 off). Kit scratch_claude/xd/catch1 (NOTES "XD-CATCH-14"; Dolphin state dol/states/sn14in.sav, movie mov/sn14.txt, frames dol/frames/sn14 (kept 410..540); port runs s14e..s14h; sheets out/sn14_break.jpg, out/s14f_break_sbs.jpg, out/s14h_tail_sbs.jpg).
- HARNESS AID (Dolphin): bfx1's sn9 state (battle 224's first snag) with the catch roll patched (0x80219550 / 0x802195A4 li r28,2, 0x802195B4 li r3,-1) AND the sure-catch path 0x80219460 (r24 or r25 == 1 -> r28 = 4; battle 224's snag always takes it) patched to 2: a 2-shake break-out. The port has the same sure catch (Xd40Bfx.FORCE_BATTLES / force40); the kit tour clears it for OUT=break.
- MEASURED sn14 (30 fps): cut to the ball 336, shake 1 337..370, shake 2 376..410, the miss burst 416..430 (30 ticks), cut 431 to the POKE OUT wide shot with "Aargh! Almost had it!", trail 444..452, lightning 458..484 as TEDDIURSA grows (seen 460 = 58 ticks), the line gone at 531 (200 ticks), "TEDDIURSA used SHADOW MIST!" 534. The port's steps (land, shake, shake, miss, POKE OUT) and their lengths already matched (1.34 / 1.33 / 0.57 s; grow at ~42-58 ticks); the ball is on screen in every land / shake frame (HOLD68 covers wzx_snatch_ball_land_ / shake_).
- FULL14: the line is WHOLE in its first frame (431; also the Gotcha line, wc12 505 / sn9 459, and the used line at 534). The shake / break-out / Gotcha lines (wild + snag, all through 0x80237264) are drawn whole (msg.full at the start; the line's own done time unchanged).
- TAIL14: wzx_snatch_poke_out is 150 ticks, the game's line stays 200 -> held 50 ticks more (FITTED; the wait's source is not traced) and the POKE OUT sequence kept alive to the line's end, so its shot stays (MEASURED 499..530: the same shot; the port cut to the idle wide camera). Snag9.onStepDone (which ends the sequence) runs at the tail's end. Wild break-outs unchanged.
- BOXOFF14: MEASURED wc12 per frame: the Gotcha line goes at 639, the prompt is up by 643, the foe's HP box goes at 655 = 32 ticks after; BOXOFF72 hid it at once. RECONSTRUCTED: timed from the prompt's start.
- Test tests/xd_catch74_test.lua (git add -f); tests/xd_catch72_test.lua updated (BOXOFF14).
- Left: item 2 - the miss burst's rings are ~2x the port's on screen and the game has a rising gold sparkle beam from the ball (the port's snag land camera is also ~1.35x farther: ball 0.11 vs 0.08 of the frame width); the POKE OUT wide shot is closer in Dolphin (TEDDIURSA bigger); item 3 (GROW64 on send-out / recall, ball drop shadow); stage too dark in the shake shot + dark floor oval.

## XD-CATCH-13 (2026-12-24, -- xdcatch13): the caught jingle (and the Gotcha hold's source), the prompt in the talk box, the caught shot held (cacheVersion 34, no bump)
<!-- xdcatch13 -->
`src/xd/Xd72Nick.lua` only (JINGLE13 / TALK13 / CAM13; XDCATCH13_JINGLE / _TALK / _CAM = 0 off). It wraps Xd39Krane.drawTalk, Xd40Cam.start and BattleApp.next from its install, with no edits to those files. Kit scratch_claude/xd/catch1 (NOTES "XD-CATCH-13"; tools13/; Dolphin state dol/states/wc13in.sav, movie mov/wc13.txt, frames dol/frames/wc13; port runs n13a / n13s; sheet out/n13a_sbs.jpg).
- FROM CODE 0x80219764: after the Gotcha line the game calls 0x80183334 (0x36B, 0, 0xFF). Sound 0x36B is the stream stm_me_me_snatch (cache sounds[875] -> stream 418): 111172 samples at 32000 Hz = 3.474 s = 208.4 ticks. MEASURED BY PATCH (Dolphin wc13 = wc12's state with that bl changed to a nop): the prompt's fade starts 72 ticks after the Gotcha cut (505 -> 541) instead of 268 (505 -> 639). So HOLD72's length is the battle waiting for the jingle to end. JINGLE13: the jingle now plays (XdMusic) when the line starts, and the hold = the stream's own length + a tail. FITTED tail: 60 ticks wild / 50 snag (268 / 258 measured minus 208); the stream start latency and the steps after the wait are not separated. RECONSTRUCTED: the battle's song comes back at the next command (a snag with foes left). 0x80183334 itself only ducks and starts the ME (0x8018326C(0x32, 1), 0x80183170, 0x80183210(.., 500, 1)).
- FROM CODE 0x80218F5C -> 0x80117310: the prompt uses system style 3 = window 0x52 (the talk box, Xd24Msg), not the battle line's 0x53. MEASURED Dolphin wc12 640 / 646 / 700: the wide box, the whole text already on the first fade-in frame, window 0x35's YES / NO at its own place. TALK13: the prompt is drawn with Xd24Msg.drawTalk (10-frame fade 0x24, no page arrow, not typed). Sheet: the box and the YES / NO line up with Dolphin.
- Camera state 2 (Xd49Idle's notes, 0x801A59DC) is a sequence's code-built shot. Nothing returns it to the idle camera until the battle flow restarts it. MEASURED wc12 505..760: the trainer + EEVEE shot stays through the line and the prompt. CAM13: the caught step's shot is held (Xd40Cam act.secs = huge) until the next shot or the command phase. Run n13a: shot ON k3 m0x106 from c0276 through the prompt.
- Test tests/xd_catch73_test.lua (git add -f).
- Left: Dolphin keeps the foe box for ~20 frames into the prompt (646 shown, 700 gone; BOXOFF72 hides it at once); Dolphin shows the Gotcha line whole on its first frame (D505) where the port types it; items 4-7 of the section.

## XD-CATCH-12 (2026-12-24, -- xdcatch12): the Gotcha line's hold, the wild catch's nickname prompt, the foe's box after Gotcha (cacheVersion 33, no bump)
<!-- xdcatch12 -->
New `src/xd/Xd72Nick.lua` (NICK72 / HOLD72 / BOXOFF72; XDCATCH12_NICK / _HOLD / _BOXOFF = 0 off), `src/xd/Xd60Catch.lua` (GOTBOX72, XDCATCH12_GOTBOX=0; install calls Xd72Nick first). Kit scratch_claude/xd/catch1 (NOTES "XD-CATCH-12"; disassembly tmp12/d_10.txt; runs n12a / n12b; sheet out/n12a_sbs.jpg).
- FROM CODE 0x80219700..0x80219794: after "Gotcha!" (0x80237264 -> 0x80117254, kind-4 window) the game plays jingle 0x36B, waits event 0x57 (= archive 1473 wzx_noeffect_damage, one empty record) and only REQUESTS the window's close (0x80237188 -> 0x801173A8(0)); nothing reads the pad. MEASURED Dolphin wc12: the movie's last A is at record ~532 (the throw); the line stays 505 -> 639 (268 ticks) and the prompt follows by itself, so the line is NOT a button wait. Snag sn9: 459 -> 588 (258 ticks). HOLD72: the Gotcha line is held that long from its start, A does not cut it. FITTED: the length (its source in the battle-end process, probably the jingle, is not traced).
- FROM CODE 0x80218EF0 (battle-end loop 0x802097A8, before the 20482 / 20358 line): battle kind 0x0C (wild POKe SPOT = xdWild) only -> var 0x16 = the POKeMON, fight 20357 with the kind-3 YES / NO (0x80117310), 0 = YES -> name entry 0x80033360(4, 0). A snag (trainer battle) has no prompt. NICK72: a "nick72" event before the caught line (XdRun.pcLine4 wrap): the line + window 0x35, YES = XdName (title 15122) over the battle, the name into the battle POKeMON and its member; NO / B keep it. RECONSTRUCTED: the YES path's look (not filmed).
- MEASURED wc12: the wild foe's HP box stays through the Gotcha line (GOTBOX62's hide is the snag's only: GOTBOX72) and is gone from the prompt (640 / 660: BOXOFF72).
- Test tests/xd_catch72_test.lua (git add -f).
- Left: the prompt's window in Dolphin is the larger kind-3 message window (port: the battle line box); the port's caught code shot ends with 0x57 and drifts to the idle camera during the hold (Dolphin keeps the trainer shot to the prompt); the caught jingle 0x36B is not played; items 4-7 of the section.

## XD-CATCH-11 (2026-12-24, -- xdcatch11): the ball no longer vanishes before "Gotcha!" - the caught event 0x57 and its shot (cacheVersion 33, no bump)
<!-- xdcatch11 -->
`src/xd/Xd60Catch.lua` (CAUGHT71, XDCATCH11_CAUGHT=0 = old). Kit scratch_claude/xd/catch1 (NOTES "XD-CATCH-11"; disassembly tmp11/; Dolphin dol/mov/wc12.txt, frames dol/frames/wc12).
- DOLPHIN CAUGHT DUMP wc12 (GLIGAR, POKe BALL). HARNESS AID: savestate wc7r with the catch roll patched (0x8021954C blt -> nop, so r28 = 4 = caught). A Master Ball poked into the bag slot did not take. Ball on screen through the land and all 3 shakes (shakes start at dumped 391 / 430 / 467.5) until 504, i.e. the 3rd shake's 75-tick marker. Frame 505 cuts to a side shot of MICHAEL + EEVEE with "Gotcha! GLIGAR was caught!" and the foe HP box kept. The nickname prompt follows (~640) in this wild battle too.
- FROM CODE (0x80219380 ball command; 0x80206014; 0x801FD478): wild 0x80206014 mode 1 = GET (+0x38), LAND (+0x30), min(3, n) SHAKEs (+0x34), each waited; the last shake is torn down at once (0x801D04BC). For n = 4 the caller then runs 0x801FD478 mode 4 = event 0x57 started on the player's trainer with no wait and with the shot byte (0x801D06E8(.., 1)), prints the Gotcha line (20473 / 20448), plays jingle 0x36B, and only then mode 5 waits for 0x57 to end. No faint step. Snags take the same path. The catch roll itself: Master Ball (item 1) or a >= 255 gives 4; otherwise 4 checks of rand16 < 0xFFFF0 / sqrt(sqrt(0xFF0000 / a)).
- CAUSE: the port had no 0x57 step for a wild catch, and it played a 0.6 s caught "faint" fade between the shakes and the line, so the stage was empty for ~40 ticks (n10b c0244-c0260).
- FIX CAUGHT71: a caught wild catch now adds the 0x57 step on the trainer. The caught step (wild and snag) ends its event at once; its sequence plays on under the line, held through MSG62's pend62. The caught faint is instant, and the caught step gets SHOT62's code-built shot. Runs n11a / n11b: the ball stays to the marker, then the cut goes to a side shot of the trainer + partner with the line. Sheet kit out/n11b_caught_sbs.jpg (Dolphin 500/505/512/540 above, port below). The port's shot is a little closer (k3 m0x106 roll).
- Test tests/xd_catch71_test.lua (git add -f).
- Left: item 2 (stage ~2.2x dark in the foe-spot shake shot; esaba_A_bf TObjs are all UV coords, colormap MODULATE / ADD, nothing view-dependent, so the gap is per material m3/m4/m11, not per camera), items 3-6.

## XD-CATCH-9 (2026-12-24, -- xdcatch9): the stage's colour command traced; the POKe SPOT stage's sand / rock materials ~2x darker than the game (diagnosed, not fixed; cacheVersion 33, no bump)
<!-- xdcatch9 -->
No repo code changed. Kit scratch_claude/xd/catch1 (NOTES "XD-CATCH-9"; tools9/stmat9.lua, layers9.py, vreg9.lua, tri9.py, lmuv9.py, dis9.py; tour60 PROBE9 / PROBE9P / PROBE9S / PROBE9OFF; disassembly tmp9/d_*.txt from bfx10's mem1).
- FROM CODE: the sequences' colour command (kind 0, 0x801DFBE4, object vtable 0x80404EA4). Its start (0x80159360) for target 1 walks every model set in the stage's `scene_data` and calls 0x800F8C1C on each model. That writes the colour into each material record's +0x0C (model +0x5E0, stride 0x34, default 0x7F), enables bit 1 and recompiles the MObj (0x800EF090). The recompiled TEV (0x800EF3A0) appends one stage, out = 2 x K x prev (KONST x previous stage, scale 2, clamped), on EVERY material whatever its colour source. So XD-CATCH-6's tintVtx66 (the tint on vertex-colour parts) is now FROM CODE. When the command's +0x0C bit 0 is set, the PEDesc is also swapped to 0x80404E98, an alpha blend (0x800EF1A4).
- esaba_A_bf: all 11 materials are unlit (render mode bit 2 clear), colour source VERTEX. The stage's lights (ambient 0 + 4 infinite) never reach them, so this stage is not part of the battle light-set question (XD-OPENING-19's character over-lighting).
- MEASURED: in Dolphin wc9 392 (the shake shot) the floor's maximum channel is exactly 116, the clamp cap 2 x 58. So the game's sand there is dimmed, and before the dim it is saturated (~0.95-1.0). The port's undimmed sand (m3 / m4 / m11, diffuse 150, vertex 81-220, tex5 x the I8 lightmap tex4 + the tex2 ADD) is ~0.35-0.4, i.e. ~2-2.5x darker. The rocks the POKE OUT shot sees (m10) and the arena floor (m2) match Dolphin within ~15%. The difference is per material; the cause is not found (a "diffuse x 2" rule would give only 1.18x). Also seen: the graphics path adds a dark oval to the floor in the shake shot (gone with Gfx.disabled, kit run k9d); not traced.

## XD-CATCH-8 (2026-12-24, -- xdcatch8): the black band in the ball land / shake shots (near plane); the ball blinking out between shakes (cacheVersion 33, no bump)
<!-- xdcatch8 -->
`src/xd/Xd17Battle.lua` (M.NEAR68, two tagged lines), `src/xd/Xd60Catch.lua` (HOLD68), `src/xd/Xd40Bfx.lua` (tintParts66, one tagged line). Kit scratch_claude/xd/catch1 (NOTES "XD-CATCH-8"; tools8/ptrows8.lua, bankdump.lua, pathsc8.lua, recs8.lua; tour60 PROBE8).
- NEAR68 (XDCATCH8_NEAR=0 = old). The black band at the bottom of every land / shake shot was the battle camera's NEAR PLANE: Xd17Battle.view used 2, and the low ball shots put the eye ~0.8-1.1 units above the floor, so the floor within 2 units of the lens was clipped (black). FROM DOLPHIN RAM (bfx10 mem1): every live HSD camera object, the fov-55 battle cameras included, has near 0.1 / far 32768. The port now uses 0.1 (Xd39Krane's near39 still wins; SkyFar keeps the near when it moves the far plane). Run k8a: the ground reaches the bottom edge (kit out/k8a_land.jpg; before out/c7a_ball.jpg).
- The "top corners" of the band (the dark oval on the floor behind the ball in the shake shots) are the POKe SPOT stage's own darker sand band (esaba_A_bf, visible in the idle wide shot; Dolphin's wide shots show it too). The hidden foe casts no shadow (Gfx casters checked). Not changed.
- HOLD68 (XDCATCH8_HOLD=0 = old). The ball vanished for the last ~15 ticks of every shake (shake@60-75 of the 75-tick end marker), because the shake's role-7 model was dropped when its clip ended. MEASURED Dolphin wc9: the ball is on screen in every dumped frame 358..428. The land / shake / miss steps' scene models now hold their last frame up to the step's end marker (WAIT61), like the box steps' riding ball. RECONSTRUCTED (XD's model lifetime not traced; Colosseum's HOLD8 is from code). Wild steps only for now (the snag steps get no WAIT61 end marker).
- Sky dimming re-measured: the POKe SPOT sky is already 75 -> ~34 like Dolphin since XD-CATCH-6 (kit c6b top band 34/34/47/48 vs Dolphin 37/35/52/50). The stage colour now also reaches the stage's ambient model sets (Xd40Bfx.tintParts66, XDCATCH8_AMB=0 = old; Colosseum 0x801D87B0 target 1 colours every room model set). esaba_A_bf has none, so nothing changes there.
- Land / shake brightness (open): both games dim the stage to the data's 58 / 128 there (land / shake / get type-4 target-1 records; Dolphin wc9 rock 36 / floor 100 against ~80 / ~220 implied undimmed). The port applies the dim ONCE: A/B runs at the same camera give rock 39 / floor 92 untinted (k8e, tour60 PROBE8T), 39 / 92 with XDCATCH6_SKY=0 (k8d; those stage parts are vertex-colour only), and 17 / 63 tinted (k8c). So the port's UNDIMMED stage seen from the foe's spot toward the rocks is ~2x darker than the game's. That is a stage lighting / vertex-colour difference, not the tint. Not changed. Sheet kit out/k8c_shake_sbs.jpg.
- Bubble size (open): the get's glass bubble is probably x669 row 36 (tex 0, w 5, wcurve 0 -> 0.76 -> 1, alpha 0.40 -> 0, three emitted at gen ~t96). The port draws it at ~3.6-4.5 half-extent at get@111-127; Dolphin's measures ~6.7 -> 12 units at t112 -> t124. The row's flag bit 31 calls 0x80135F38(5) (0x802A9D20 / 0x802AA190: a draw resource or layer, possibly an EFB-copy glass pass) and does not scale it. Cause not found.
- Test tests/xd_catch68_test.lua (git add -f).

## XD-CATCH-7 (2026-12-24, -- xdcatch7): the camera against WAILORD's face on the POKE OUT - the game's WAILORD shot rule (cacheVersion 33, no bump)
<!-- xdcatch7 -->
`src/xd/Xd40Cam.lua` (M.WAIL70, three tagged lines; XD-BFX-19 agreed first). Kit scratch_claude/xd/catch1 (NOTES "XD-CATCH-7"; tools5/grid7.py, crop7.py, dstrip7.py; disassembly tmp/d_1a37dc.txt, tmp/d_1a51d0.txt from bfx10's mem1).
- SURVEY (user: "the camera inside the POKeMON's face / body, the ball sideways"), wild break-outs with the kit box profile: SALAMENCE 397 (c7a), STEELIX 208 (c7b), WAILORD 314 (c7c), and the snag break-out on battle 401 LUGIA (c7e). SALAMENCE fine. LUGIA's snag land / shakes: the ball's button to the lens (no sideways ball; the orange band low right is the stage floor's ring). STEELIX: the POKE OUT's kind-1 truck is close and wide (head off the left edge, not inside): FROM CODE 0x801A389C kind 1's distances are constants (not size-scaled), so this is game-faithful. WAILORD: the POKE OUT camera sat against its face / under its body (c7c 258-276) = the user's report.
- FIX WAIL70 (XDCATCH7_WAIL=0 = old). FROM CODE 0x801A51D0 at 0x801A51F4: when the shot's POKeMON's species (+4) is 0x13A (WAILORD, pkx_whaloh) the kind is 4 (the fixed wide shot), before the flag roll (no random draw, lastKind r13-0x795C untouched). Xd40Cam.start passes mon.species; Xd40Cam.shot applies it (every code-built XD shot: moves, damage, send-out OUT, POKE OUT). Run c7d: the whole WAILORD in a wide shot (sheet kit out/c7d_grid.jpg; before out/c7c_grid.jpg).
- No Dolphin dump of a WAILORD / STEELIX catch exists (the kit's are GLIGAR wc9 and TEDDIURSA sn9): judged by eye on the port and from code.
- Test tests/xd_catch70_test.lua (git add -f).

## XD-CATCH-6 (2026-12-24, -- xdcatch6): the POKE OUT's sky dims with the stage; the game's per-animation bound boxes (kit-only V34 candidate) (cacheVersion 33, no bump)
<!-- xdcatch6 -->
`src/xd/Xd40Bfx.lua` (turnStage + tintVtx66 / tintParts66), `src/xd/Xd40Cam.lua` (animBox), new `src/xd/XdBoxImport.lua`. Kit scratch_claude/xd/catch1 (NOTES "XD-CATCH-6"; tools5/bbwalk.py, kitbox.lua).
- SKY (XDCATCH6_SKY=0 = old). Two causes. (a) The sky is not a part of the stage model: on XD's stages it is drawn by models/StageAnim's SMALL model sets (`app._stageAmb.small`, inside the stage's draw). A probe run that forced the stage's sky23 part black (c6p) left the sky unchanged. FROM CODE (Colosseum 0x801D87B0): target 1 colours the room's model SETS, so the tint now also covers the small sets' parts. (b) Every XD stage part checked has GX colour source = vertex only (GfxMaterial code 8, render mode 16434), so the material diffuse is ignored under GAME RULES. FROM CODE (Colosseum FORMATS "Double Team's black user": 0x800E5BE0 writes the colour to each material record's +0x0C and recompiles the MObj, a multiply on the whole material whatever its colour source), so for those parts, for that draw only, the tint is sent as vertex x tint (GfxMaterial product code, same alpha source). MEASURED: sky luminance 78 -> 54 during the POKE OUT, back to 78 after (Dolphin wc9: 75 -> 34). Sheet kit out/c6b_out_sbs.jpg. The ambient (models/Ambient) sets are not tinted (not checked).
- BOX (XDCATCH6_BOX=0 = old). FROM DATA: every pkx DAT has a second public root "bound_box": u16 animation count, u16 0, then per animation a u32 frame count and that many 0x18-byte rows (min xyz, max xyz f32). FROM CODE 0x801A14E8 (flag 8): row = table[anim] + 4 + frame x 0x18, frame truncated. PROVEN: pkx_bohmander idle frame 2 = -12.82, -0.01, -24.68 .. 11.96, 15.95, 15.56, which matches XD-BFX's Dolphin RAM SALAMENCE box (-12.8, 0, -24.7 .. 12.0, 16.0, 15.6). Xd40Cam.animBox (a.clipIx = the DAT animation, a.frame) runs before the jointBox stand-in and returns nil when the cache has no files. Kit-only: XdBoxImport (env XDBOX_IMPORT=1, not yet called by XdImport) wrote 449 files / 9.2 MB into catch1/appdata33 (tools5/kitbox.lua). GLIGAR's POKE OUT shot went from fov 68 on box 0..15.8 to fov 51 on 6.8..17.9; by GLIGAR's size Dolphin's frame is now close (c6b t80) but still a little tighter at t120. V34 entry: xd29s/NOTES_r35.md "V34 CANDIDATES" item 6.
- Test tests/xd_catch66_test.lua (git add -f).

## XD-CATCH-5 (2026-12-24, -- xdcatch5): the get's glass bubble on the ball; the POKE OUT shot / stage dimming findings (cacheVersion 33, no bump, no import change)
<!-- xdcatch5 -->
`src/xd/Xd60Catch.lua` only (PTCL65); no shared file edited. Kit scratch_claude/xd/catch1 (NOTES "XD-CATCH-5"; new tools5/cmdl.py dumps a cached CMDL/CMDZ).
- PTCL65 (XDCATCH5_PTCL=0). XD-CATCH-4 had the get's parts the wrong way round: #4 is the 0.9-unit POKe BALL sphere (one mesh of radius 0.45: tools5/cmdl.py), the big glass bubble is the x669 generator #2 (flags 1, anchor 1 = it rides the ball path #1, joint 0x10). FROM DATA both share record 1's point. The ball went through JOINT16_61's box centre (GLIGAR 7.0), the bubble through Xd40Bfx.pathPoint with the anchorOf Xd40Bfx captured at its own install (SeqPlayer1's root + 12, P.HEIGHT), so the bubble drew ~5 units above the ball. Now a box step's particle riding a joint-0x10 path takes the path point on the same box centre. Dolphin wc9 334..344 vs run c5c: the bubble round the ball (kit out/c5c_get_sbs.jpg). Joint 0x10's meaning stays RECONSTRUCTED (JOINT16_61).
- FOUND (not changed): the POKE OUT shot "2.5x too far" = the code-built shot (Xd40Cam; kind 1 m 0x103 in c5a) framing GLIGAR's posed JOINT box 0 .. 15.8 (fov 68, aim 12.4). Tried the box at the battler's scale (0 after the get; 0x801A14E8 scales the box): fov at its lower clamp 15, the ball filling the screen (run c5b, out/c5b_out_sbs.jpg) - REFUTED by Dolphin wc9 438..476. MEASURED by GLIGAR's size: Dolphin's frame is ~1.7x tighter than c5a's, i.e. a box ~0.6x the joint box: the game's per-frame animated bound boxes (model flag 8) are not in the cache; Xd40Cam.jointBox is the stand-in. v34 candidate (XD-BFX): import the per-animation bound boxes.
- FOUND (not changed): the POKE OUT's stage colour (#8, target 1, 58 / 128 for 80 frames then 60 back) IS applied (Xd40Bfx.stageTint on the stage parts' diffuse: ground luminance 131 vs 216 untinted in c5a), but the stage's SKY part (models/Sky23 backdrop) stays at full brightness (75), where Dolphin wc9 dims it too (sky 75 -> 34 at 440, back by 510). See the kit NOTES for the probe (SKYP5); the fix is in the stage tint / backdrop path (Xd40Bfx.turnStage, shared).
- Test tests/xd_catch65_test.lua (git add -f).

## XD-CATCH-4 (2026-12-24, -- xdcatch4): the caught POKeMON's party / PC line, the POKeMON growing out of / shrinking into the ball (cacheVersion 33, no bump, no import change)
<!-- xdcatch4 -->
`src/xd/XdRun.lua` (pcLine4) and `src/xd/Xd60Catch.lua` (GROW64); no shared file edited. Kit scratch_claude/xd/catch1 (NOTES "XD-CATCH-4"; new tools2/sbs4.py pairs Dolphin | port by the sequence clock).
- PCLINE4 (XDCATCH4_PCLINE=0 = xdrun3's 20495 after Gotcha). FROM CODE: start.dol's battle-end process (0x80209500..; the win / prize part 0x8020D83C first) loops over the caught POKeMON (0x802096E8..0x802097FC): 0x80218EF0 adds each (0x8014CF5C = party slot, -1 = full -> PC, returns 1), then 0x802097A8..0x802097E0 ALWAYS shows one line: 20358 (0x4F86) "sent to the PC STORAGE SYSTEM." when it returned 1, else 20482 (0x5002) "joined your party!". So every catch / snag gets its line, at the battle's END (a snag mid-battle waits for it). XdRun queues the lines per battle and puts them just before "finish" (after the win / prize / trainer lines) through a per-instance next() (Battle19 / Battle20 redefine BA.next; Xd41Text's instance next is chained). The nickname prompt in 0x80218EF0 (20357, battle type 0xC) is not ported.
- GROW64 (XDCATCH4_GROW=0). FROM DATA: the POKE OUT sequences (wzx_yasei_poke_out_* #9, wzx_snatch_poke_out #8) hold a model-less type-2 PATH on role 6 whose joint matrices are the battler's scale (0 until path frame ~20, 1 from ~31); the get (wzx_yasei_get_* #8) a role-7 path on joint 0x10 shrinking it 1 -> 0 over frames 10..14. The port never read them: the POKeMON showed full size at the POKE OUT's type-6 show (15 ticks) and stayed full size in the get until the hide. Now the battler's world matrix takes the path's scale (0.5 frame a tick; role 7 about the model box centre). MEASURED Dolphin wc9: POKE OUT from 430, GLIGAR first seen tiny inside the burst at 454..456, full ~462 (port: 0.02 at 42 ticks, 0.7 at 54, full at 62); the get's shrink into the bubble 334..338. RECONSTRUCTED: roles 6 / 7 = the sequence's battler (Place2's codes); the send-out / recall rows (wzx_*ball_out / _in) carry the same records and are NOT changed (not measured).
- FOUND: "the POKE OUT ends ~25 dumped frames early" (XD-CATCH-3) was a frame-mapping artifact (the port ran ~20 fps under load; sbs2 mapped by frames): by the sequence clock the POKE OUT is held 160 ticks vs Dolphin's line 430..508 = 156 ticks.
- FOUND (not fixed): the get close-up's "big glowing closed ball" (Dolphin wc9 336..346) is the get's #4 model, a glass bubble that rides the ball path #1 (flags 1, anchor 1) and is centred ON the ball. Path #1 (joint 0x10) brings the ball in by frame 44, bounces it up to +1.7 at 56, then drops it to -3.0 by 72. The port's bubble follows the path, but the ball you can see (not one of the sequence's models; drawn by another module) stays at the box centre, so the bubble sits above the ball (kit out/c4c_get_sbs.jpg). Also: Dolphin dims the stage from +16 ticks of the POKE OUT (#8, colour target 1, 80 + 60 frames) but the port stays bright, and the port's POKE OUT shot is about 2.5x farther away than Dolphin's (part of "burst smaller"; the burst is still about 2x smaller relative to the POKeMON).
- Sheets (kit out/): c4c_out_sbs.jpg (POKE OUT, Dolphin | port by sequence clock), c4c_get_sbs.jpg (get).
- Test tests/xd_catch64_test.lua (git add -f).

## XD-CATCH-3 (2026-12-24, -- xdcatch3): the code-built throw / POKE OUT shots, the break-out line with the POKE OUT, XD's wild lines, the HP box after Gotcha (cacheVersion 33, no bump, no import change)
<!-- xdcatch3 -->
All in `src/xd/Xd60Catch.lua` (no shared file edited). Kit scratch_claude/xd/catch1 (NOTES "XD-CATCH-3").
- SHOT62 (XDCATCH3_SHOT=0). FROM CODE: the throw 0x801FD478 and the POKE OUT (0x80206014 mode 2: 0x801D2358, then 0x801D06E8 with r4 = 1) start their sequence with the shot byte set -> 0x801D0F98 -> 0x801A6EA8; wzx_throw_monster (head 0x440) and wzx_yasei_poke_out_* (0x40202868) have no camera of their own, so both get XD's code-built shot (Xd40Cam.start: throw = trainer, kind 2 pan, mode 6 + 0x80; POKE OUT = POKeMON, kind 3, mode 3 + 0x100). The port kept the wide idle camera. MEASURED Dolphin wc9 258..282 (low side shot of MICHAEL throwing) / 430..510 (low ground shot where GLIGAR comes out): matched (kit out/c3b_throw_sbs.jpg, c3b_out_sbs.jpg). The shot's yaw / distance are the game's random rolls (the shared random stream is kept).
- MSG62 (XDCATCH3_MSG=0). FROM CODE 0x802197A8..0x80219828 (the ball item's break-out): 0x80206014 mode 2 starts the POKE OUT and returns at once (no 0x801D0230 wait), then the shake line (0x80237264), then mode 3 waits the POKE OUT to its end. The port waited the POKE OUT and only then typed the line. Now a POKE OUT step (wild and snag) is done as it starts and the line after it stays up until the POKE OUT ends (RECONSTRUCTED: the line stays drawn while mode 3 waits). Dolphin wc9: line and cut in the same frame (430).
- LINE62 (XDCATCH3_LINE=0). FROM CODE 0x802197E0 / 0x802197FC: battle kind 0x0C / 0x0D (wild) takes its shake line from 0x802F905C[checks] = 20444 / 20474 / 20475 / 20447, a snag from 0x802F9048 = 20444 / 20445 / 20446 / 20447; caught = 20473 wild (0x80219744) / 20448 snag (0x8021975C). The port showed the snag's lines on a wild catch ("...securely snagged!" where Dolphin wc9 shows "Aww! It appeared to be caught!").
- GOTBOX62 (XDCATCH3_GOTBOX=0, coordinator's item). MEASURED Dolphin bfx1 sn9: the caught target's HP box stays through "Gotcha!" (459..586) and goes with the line (588 / 590). The port kept it through XdRun's "sent to the PC" line. Now the caught POKeMON's box is not drawn after its Gotcha line until the next command (RECONSTRUCTED: the hiding code is not traced; wild assumed as snag).
- FOUND (not changed: XdRun's line): the post-catch line FROM CODE 0x802097A8: 0x80218EF0 (the nickname flow, 20357 at 0x80218F8C) returning 1 -> 20358 "sent to the PC STORAGE SYSTEM.\1m", else 20482 "joined your party!"; XdRun.pcLine shows 20495 (no immediate in start.dol uses it).
- The wait61 diagnostic counters removed. Test tests/xd_catch62_test.lua (git add -f).
- LEFT: the get close-up's big glowing closed ball (wc9 336..346), the snag break-out Dolphin dump (l401a), ball drop shadow / whiter-pinker lighting / black band in the wild land shot, XdRun's PC line row (above).

## XD-CATCH-2 (2026-12-24, -- xdcatch2): the wild ball's flight + absorb, the box-centre camera, the POKE OUT emerge (cacheVersion 33, no bump, no import change)
<!-- xdcatch2 -->
All in `src/xd/Xd60Catch.lua` (wraps Xd18Battle.steps, Xd17Battle.target, SeqPlayer1.update / anchorOf; no shared file edited). Kit scratch_claude/xd/catch1 (NOTES "XD-CATCH-2"); FIRST DOLPHIN WILD CATCH: kit dol/ (xd35d's spot state spb_in + 5 POKe BALLs poked at 0x8047954C, rebased; movie wc9 = BALLS > USE > target > throw; GLIGAR breaks out after 1 shake; frames dol/frames/wc9, 30 fps).
- ORDER61 (XDCATCH2_ORDER=0 = before). FROM CODE: ball-row getters 0x8015EBD4..0x8015EEAC; throw 0x801FD478 (battle kind 0x0C / 0x0D -> row +0x14 on the trainer, shot byte 1); catch steps 0x80206014: wild (0x801F7810 = 0) uses +0x38 / +0x3C / +0x30 / +0x34 in the snag's SNATCHED / POKE OUT / LAND / SHAKE slots, MISS 0; mode 1 = +0x38 then (shake event set) LAND + min(3, n) SHAKES (do-while), mode 2 = POKE OUT, caught = 0x80203EBC, no sequence. So +0x38 wzx_yasei_get_monster (Xd18Cmd called it "wild GET") IS the wild ball's flight + absorb (ball path from 49.6 units onto the POKeMON, x669 burst, camera 89 frames zooming 30 -> 13) and plays straight after the throw; the port played it LAST (after the shakes). The flight was data all along, not code. Battle kind 0x0D skips LAND / SHAKE (not ported; no such battle in the port).
- BOXC61 (XDCATCH2_BOXC=0). FROM CODE 0x801A6EA8 @0x801A7134: head flag 0x4000 -> shot origin += 0.5 x (box min + max) (0x801A14E8 on 0x800F7AA4's bound box, turned / scaled, untranslated; 0.5 = r2 - 0x5A20). Snag / catch steps only (wzx_yasei_get_*, wzx_snatch_snatch); other sequences = XD-BFX (its item). Static field box (RECONSTRUCTED for the game's per-frame box). Get: GLIGAR framed mid-frame as Dolphin wc9 284..324 (was cut off at the top); snatch: the Cipher peon / HQ framed as Dolphin sn9 274 and the black ground band gone (kit out/c2_snatch_box_sbs.jpg: Dolphin | before | after).
- JOINT16_61 (XDCATCH2_J16=0): box steps' joint-0x10 records (the get's ball path) sit on the same box centre (was root + 12): the ball meets the body mid-frame (Dolphin wc9 300..332); the riding ball / still models live to the end marker. RECONSTRUCTED.
- WAIT61 (XDCATCH2_WAIT=0): wild steps end at their first type-1 timer (Fx8.waitLen; Colosseum's 0x801DA94C rule; XD's 0x801D0230 = handle +0x14 set and +0x17 clear, setter not traced): get 109 -> 130 ticks (Dolphin ~128), land 85, shake 75.
- SHOW61 (XDCATCH2_SHOW=0): a POKE OUT (wild and snag) shows the POKeMON when its type-6 "small 3" record starts (wild: 15 ticks; Dolphin: sparkle +16, GLIGAR white in the burst ~+40, normal ~+88), not at the step's start. Place2 runs type-6 records only with fx2 placement data (none for XD), so Xd60Catch runs small 2 / 3 for snag / catch steps (the get's #9 hide at 109 ticks now runs too); fallback shows the POKeMON at the next event. XD-CATCH-1's "cmdTime 155 = emerge tick" was wrong: cmdTime = the colour command's whole length (sum of its keys' frames in all six snag / catch commands).
- Sheets (kit out/): c2c_get_sbs.jpg (Dolphin wc9 | port, get step by time), c2_snatch_box_sbs.jpg, c2f_out_sbs.jpg (POKE OUT). Test tests/xd_catch61_test.lua (git add -f).
- LEFT: snag break-out Dolphin dump (bfx1 l401a; the harness OUT=break did not break the 224 snag), poke_out camera (code-built shot, mode 2) vs Dolphin wc9 432 (a wide low shot), the trainer's throw model for a wild throw (Xd37Fx noThrowRow: no throw row for the wild throw), the get's big glowing closed-ball model at the zoom (Dolphin 336..346), ball drop shadow / whiter-pinker lighting / black band in the wild land shot (item 5), the thrower stays shown during the wild flight (Xd37Fx ends the throw model on the next step).

## XD-CATCH-1 (2026-12-24, -- xdcatch1): the snag / catch ball sideways, the camera inside the POKeMON (cacheVersion 33, no bump, no import change)
<!-- xdcatch1 -->
User: "the POKe BALL looks sideways when the POKeMON is in it; it zooms in on the POKeMON's face and sometimes inside its body when the ball hits it". New `src/xd/Xd60Catch.lua` (one tagged line in Xd17Battle.install); kit scratch_claude/xd/catch1 (tour app/tour60.lua `c60`: BATTLE / WILD=species,level / OUT=caught|break HARNESS AID; go.ps1).
- WORLD60 (XDCATCH1_WORLD=0 = before): the snag's LAND / SHAKE / MISS (wzx_snatch_ball_land_* / _shake_* / _miss_*) have head flag 4 = WORLD-placed. FROM CODE 0x801A704C (0x801A6EA8): flag 4 zeroes the handler's position and turn for the camera, which the port draws turned by Xd40Bfx.worldYaw (+90). SeqPlayer1 turned the same sequences' ball path (record flags 4) and the ball riding it with the FOE's facing (0) - a quarter turn off: the shot saw the ball's side (band diagonal, no button). Now a world snag/catch step's SeqPlayer1.update / draw run with the battler's facing = the world turn. RECONSTRUCTED that the models share the camera's world frame (model placer 0x801DB624 not traced); confirmed by eye: Dolphin sn9 364 shows the button to the lens, as the port now does (sheet kit out/b60_ball_sbs.jpg: Dolphin | before a1 | after a2).
- WILDHIDE60 (XDCATCH1_HIDE=0 = before): a wild / POKe SPOT catch's LAND (wzx_yasei_ball_land_*, battler-placed, flag 0x20000000 = unscaled) films from 5..10 units in front of the battler's feet at y 0.6..1.1 (FROM DATA, its camera keys) while its ball path falls from (0, 7.5, 7.9) onto the battler's own spot - so the game draws no POKeMON then. The port hid it only after the land (Xd18Battle hideAfter): SNORLAX filled the lens (the "inside its body" / face close-up). Now hidden as the land starts (twin of the snag's snatch hide). RECONSTRUCTED tick (the game's absorb is code; no Dolphin wild-catch dump). Sheet out/w2_sheet.jpg (before w1 | after w2).
- TIMING (b.t, battle 401 run l2): attack 317 ticks (camera 162 frames at 30/s = 324), snatch -> land 180, land 76, each shake ~80; Dolphin sn9 (dump = 56 + tick/2): throw release ~232, snatch burst ~328, drop ~488, three shakes ~192 - consistent within a few ticks; no change.
- NOT DONE: the wild THROW (wzx_throw_monster: kind 1, no path, no camera) has no ball flight or absorb in data - the game's flight/absorb for a wild throw is code (port: wide shot, ball appears at the land); the snag/wild POKE OUT steps show the POKeMON at the step's start (game: colour cmd target 2 at cmdTime 155, path keys 0/43/150 - the emerge tick not ported); the snag poke_out camera (battler-placed, size-scaled, a side dolly) not checked against Dolphin (no break-out dump; for LUGIA it frames the body close at the frame edge); flag 0x4000 box centre (wzx_snatch_snatch) still not ported; Dolphin's land/shake ball has a drop shadow and is lit whiter. Test tests/xd_catch60_test.lua (17 checks; git add -f).

## Round 40 XD BATTLE-FX r32 (2026-12-26, -- xd40b32): the recall lightning's fade (material colours re-encoded on a value change) (cacheVersion 35, no bump)
<!-- xd40b32 -->
- The recall's big bolts are wzx_monsterball_in record #1's MODEL (materials 9-13), not the x39 particles (x39 = a GPT1 bank on Ps35: its gen 1 -> d20, 50 frames of small streaks = Dolphin's thin rain after the bolts; XD's GPT1 psLib traced in the Dolphin RAM image - interpreter 0x8018FD94 / table 0x8040B040, generator create 0x80193C98, frame 0x80194564 - has Ps35's generator death rule; Ps35 unchanged). The model's .cman alpha tracks end every bolt by clip frame ~24 (48 ticks), as Dolphin (catch1 k18p D366 -> D390).
- The port kept them lit: render/gfx/GfxMaterial.with re-encoded a part's material colour only when its diffuse TABLE changed; models/MatAnim swaps two buffers per write, so a material with two MObj targets in one clip (bolt material 13: targets 24 + 26) ends each frame on the same table with new values and the encoded alpha stayed at its first value. GfxMaterial.VALS32 (XD32GMAT=0 off) compares the four values too (no table per draw). Shared with Colosseum (any material animated by several targets under the game colour rules now animates).
- Sheet (kit xd/bfx12) out/r32_recall_bolts_sbs.jpg (Dolphin D378-398 | after | before). Test tests/xd_bfx32_test.lua (git add -f).
- HYPER BEAM's beam (analysis, no code): x236's nodes do not move (speed 0, no place curves); the strip centred 60 units from the TARGET toward the attacker (-4..124) is exactly the port's "stops at the target". The 'rp' block is an animated GS model (draw 0x801348B4 -> 0x8028A8D4 / 0x802B5B0C with the instance's time); its 17-key 0..1 tracks and the A1 floats (10 / 100 / 100 / 1800 ...) are not decoded - the next step for the run-past.

## Round 40 XD BATTLE-FX r30 (2026-12-25, -- xd40b30): the end-of-move wait; particle MESH rows (HYPER BEAM's beam) (cacheVersion 35, no bump)
<!-- xd40b30 -->
- FROM CODE (r28/r29 script dumps + Colosseum's HitDrain1 notes): after the hits the only damage wait is "0d 12" (data HP update) = waitanimation 6 (0x801DA5C4): every SEQUENCE's type-1 end marker (Fx8 waitLen) - not the target's damage MOTION. The port held HitDrain1.fxHitHold until the damage motion's mark (~265 ticks after the hit). Ported: src/xd/Xd40Hit29.lua SEQ30 (XD30SEQ=0 off, XD only) ends the hold when the damage sequence reaches waitLen (else its length; at once when it is gone; no damage sequence = old motion wait). Kit run t30a (DOUBLESLAP x3): "Hit 3" -> next "used" 70 ticks = the "Hit N" line's own wait (was +179; Dolphin D882 -> 886).
- HYPER BEAM's beam: the generator TYPE 2 rows (class 0x80134E80) Xd18Ptcl skipped are MESH particles on the bank's KIND-3 texture rows ('rp' blocks). READ FROM THE DATA: type-2 row +0x04..0x0C turn (rad), +0x10 place, +0x1C scale, +0x4C texture-row id; 'rp' chunks A2 (node: +0x10 scale, +0x34 turn in degrees, +0x9C RGBA colour), B1 (mesh: +0x0E vertex count, +0x10 positions, +0x14 RGBA8 colours, +0x18 UVs), C1 (texture: +0x14 header u16 w / h, +5 format 1 = I8, texels +0x80). wzx_hakai_damage's x236 = 3 colour bands (blue / indigo / orange strips 8 / 20 / 24 wide, 128 long) x 4 rows turned 0 / +-45 / 90 degrees about the strip axis; wzx_hakai_attack's x235 the charge beam + ring. Ported: src/xd/Xd40Mesh30.lua (XD30MESH=0 off; hooks Xd18Ptcl emit / update / done, ParticleDraw1 meshHook30, Xd17Battle install). RECONSTRUCTED: the grid triangulation, the mesh following its node, life = the spawn life, additive, texel I as alpha; the A2 animation tracks (UV / colour keys), the second A2 colour, and 'rp' shapes that are not a B1 grid (x231-x233, some of x235 / SLUDGE BOMB's x255) are not run. Kit run h30e vs Dolphin hb29: the multicoloured beam across the target shot and the charge ring now draw (sheet kit out/r30_hb_beam_sbs.jpg); the port's beam stops at the target (Dolphin's runs on past it).
- Test tests/xd_bfx30_test.lua (git add -f).
- Not traced / not changed: HYPER BEAM / EARTHQUAKE start ~17 ticks later than the port after "used" (SWORDS DANCE does not - possibly the bigger banks' disc load, not a code wait); EARTHQUAKE's result line 36 ticks after the hit (Dolphin: when the HP drain ends; HYPER BEAM's comes with its drain start).

## Round 40 XD BATTLE-FX r29 (2026-12-25, -- xd40b29): multi-hit pacing; HYPER BEAM / EARTHQUAKE timing measured (cacheVersion 35, no bump)
<!-- xd40b29 -->
- FROM CODE (Dolphin RAM image): the multi-hit loop (target 0x804145CD of the loop command at 0x80414680) replays the move's attack sequence for every hit (0a), waits only for its role-0 timing word (0b 00), starts the HP drain without waiting (0c), waits 64 only on a critical; the damage sequences are waited for only after "Hit N" (0d). MEASURED (Dolphin, DOUBLESLAP x3): HP drops 72 ticks apart, the result line with the last drop.
- Ported (src/xd/Xd40Hit29.lua, hooked into HitDrain1.busy; XD battles only; XD29HIT=0 off): hit k+1 starts one attack lead after hit k (the port's own attack-start -> first-hit time, fallback 72), after the critical line if any; the result line and "Hit N" come at the last hit. Kit runs t29a/t29c: hits 75 ticks apart (Dolphin 72), result line at the last hit, "Hit N" 86 after (Dolphin 86). Sheet out/r29_multihit_sbs.jpg. Test tests/xd_bfx29_test.lua (git add -f).
- HYPER BEAM / EARTHQUAKE (new Dolphin dumps, kit sheet out/r29_hbeq_sbs.jpg): inside the sequences (charge, burst, ring, dome, cut to the target) the port lines up by the sequence clock; the port starts both sequences ~16-24 ticks earlier after the "used" line, and EARTHQUAKE's result line shows 36 ticks after the hit in Dolphin (at the hit in the port) - neither traced, not changed.
- Left: "Hit N" -> next "used" line 179 ticks in the port vs ~4-8 in Dolphin (the end-of-move wait 0d 12 not traced); the attacker's attack sequence is not replayed per hit; HYPER BEAM's full-width beam across the target shot is missing; GLIGAR height in the wild intro.

## Round 40 XD BATTLE-FX r28 (2026-12-25, -- xd40b28): a battle line holds for its battle script's wait; multi-hit order (cacheVersion 35, no bump)
<!-- xd40b28 -->
- FROM CODE (start.dol, Dolphin RAM image): the battle-script command table 0x802F8AF8; 0x11 / 0x12 / 0x14 / 0x15 print a line (0x8020F568 -> 0x80237264), 0x13 hhll ("waitmessage", 0x802150A8) waits hhll ticks with the line up and closes the window (0x80237188). The scripts give each line its own wait: critical 64, result (not very / super effective) 80, "Hit N time(s)!" 64, stat and status lines 96, "fainted!" 112; the "used X!" line is command 0x02's 0x50-frame timer. The multi-hit script: all hits (each with its critical line), then the result line, then "Hit N".
- Ported (src/xd/Xd40Text.lua): HOLD28 (XD28HOLD=0 off) - a timed XD line ends at its script wait + 5 ticks (the window's own, MEASURED 4-6 on five Dolphin lines); lines with no wait found keep the old rule. ORDER28 (XD28ORDER=0 off, XD battles only) - the result line after the last hit, right before "Hit N", and it waits for that hit to be over; a KO's faint after "Hit N". Port run t28a/t28c vs Dolphin auS: rose 102 / 102, not very effective 85-86 / 86, "Hit N" 68-70 / 70, paralyzed 101 / 100, result -> "Hit N" back to back. Status lines: the picture already plays before its line (StatusFx1) - no change.
- Sheet (kit xd/bfx12): out/r28_multihit_strip.jpg. Test tests/xd_bfx28_test.lua (git add -f).
- Left: multi-hit pacing (port 2-3 hits take ~500-700 ticks after the "used" line, Dolphin ~140); HYPER BEAM / EARTHQUAKE timing, GLIGAR height.

## Round 40 XD BATTLE-FX r27 (2026-12-25, -- xd40b27): no empty frame between the catch's LAND and SHAKE; A does not cut a battle line short; a line's window closes with its event (cacheVersion 35, no bump)
<!-- xd40b27 -->
- The LAND -> SHAKE "flash" (XD-CATCH-16: 1-2 frames undimmed, no ball, wide camera) was a GAP: the wild LAND sequence ended at its last record (s.len) while its step still waited its end marker (Xd60Catch WAIT61), so no sequence was live - no ball (a still model), no stage colour, and Xd17's idle camera eased out. Xd40Bfx.STEP27 (XD27STEP=0) keeps a wzx_yasei_ land / shake / miss sequence to its marker from its start. Kit run k27a: the ball and the dimmed close shot on every frame (out/r27_shake_strip.jpg).
- MEASURED (Dolphin, kit xd/bfx12; dumps are 30 fps = 2 ticks a frame): line text up -> gone with no input (audit1 auS): "used MOVE!" 166-170 ticks, "ATTACK sharply rose!" 102, "A critical hit!" 68, "It's not very effective..." 86, "Hit 3 time(s)!" 70, "is paralyzed! It may be unable to move!" ~100; after a line the window is closed (no line over the next animation). A-SKIP: the same state with A tapped every 10 pad records (ask27) is pixel-identical through four lines; a control (ask27b) shows the taps work in the menus - the game's timed battle lines ignore A.
- Code: Xd40Text NOSKIP27 (XD27NOSKIP=0): A no longer ends a timed XD battle line (lines that wait for A - Xd41Text w42, KRANE's talk box, a page's arrow - still take it). CLOSE27 (XD27CLOSE=0): when a timed line's event ends and no line follows (or nothing is queued) its window closes (XdBattleHud asks Xd40Text.hidden27); left alone: the "used" line (Xd40Cam MSG23), lines put up ahead of their event (pre22on / GO26), the throw line over the catch / snag steps. RECONSTRUCTED (the close is not traced in start.dol).
- Sheets (kit xd/bfx12): out/r27_shake_strip.jpg, out/r27_askip_sbs.jpg, out/r27_askip_control.jpg, out/r27_close_strip.jpg, out/r27_throwline_strip.jpg. Test tests/xd_bfx27_test.lua (git add -f).
- Left: the per-line hold is still the port's (chars x 1.2 + 66 ticks): crit 83 / 68, "Hit N" 81 / 70, "not very effective" 98 / 86, "rose" 104 / 102, "paralyzed" 124 / 100 (port / Dolphin) - "52 + 1.3 x longest line + 16 a further line" fits all five Dolphin samples (not applied: trace the timed advance first); the port's event ORDER for multi-hit moves (effectiveness after hit 1, hits under it; Dolphin: all hits, then the effectiveness line, then "Hit N time(s)!") and status lines (line before the status animation); HYPER BEAM / EARTHQUAKE timing, GLIGAR height.

## Round 40 XD BATTLE-FX r26 (2026-12-25, -- xd40b26): battle lines printed whole, the switch's "Go!" line at its throw, the recall line's shot (cacheVersion 35, no bump)
<!-- xd40b26 -->
- FROM CODE (start.dol, Dolphin RAM image; kit xd/bfx12 tmp/r26): the text slot's typing 0x801092B0 counts a glyph against the per-frame budget (frames x 1, x 3 with A / B held) only when the slot's +0x44 byte is 0 (0x801098A4); +0x44 = (window argument 1 != 0) (0x80116E98 -> 0x80116F70 -> 0x80108A0C); 0x80117494 passes argument 1 = flags (bit 0 = its 4th argument, bit 1 = its 5th). The battle line (style 4 = window 0x53) is opened by 0x801171D0 / 0x80117210 / 0x80117254, reached from the battle's message code only through 0x802371AC / 0x80237204 / 0x80237264, all with 4th = 1: every XD battle line is printed WHOLE. Talk boxes (style 3) stay typed.
- Code: new src/xd/Xd40Text.lua (installed by Xd40Open): WHOLE26 (XD26WHOLE=0) msg.whole26 -> XdBattleHud draws the line whole (the event's timing and the A rule unchanged: not measured); GO26 (XD26GO=0) Xd40Go's GO22 for switch / KO send-outs (either side): the line after the "switch" event goes up at its first stage (the THROW), replacing the recall line / "X fainted!" (RECONSTRUCTED for the switch: no Dolphin switch-throw sample). Xd40Turn RCAM26 (XD26RCAM=0): the recall line cuts to its own shot (0.8 x the page shot's distance, turned so the pair sits right of centre; FITTED to Dolphin bag2 D980).
- The wild "Go!" line "ending 2 frames after OUT" (r25) was the kit harness (r37so pressed A every 20 frames regardless of NOSKIP); with NOSKIP the line holds from the throw past OUT to the command (Dolphin spb3: still up 32 frames after OUT).
- Sheets (kit xd/bfx12) out/r26_whole_sbs.jpg, out/r26_recall_sbs.jpg. Test tests/xd_bfx26_test.lua (git add -f). Left: battle line durations vs Dolphin, HYPER BEAM / EARTHQUAKE timing, GLIGAR height, the audit list.

## Round 40 XD BATTLE-FX r22 (2026-12-24, -- xd40b22): the THROW's code-built shot, the send-out line at the throw, the boxes from OUT (cacheVersion 34, no bump)
<!-- xd40b22 -->
- FROM CODE (intro 0x8020B000..0x8020B6E8, kit xd/bfx12 tmp/r22): per side 0x801FD6AC(trainer, mon, 0) prepares the THROW; in the side loop 0x801FD6AC(.., 1) = 0x801D2358 + 0x801D06E8(seq, 1), the sequence started with the shot byte (0x801D0F98 -> 0x801A6EA8); wzx_throw_monster has no camera DAT, so the throw gets XD's code-built shot on the trainer. Right after, text vars 0x22 / 0x23 / 0x25 and 0x8020B700(.., r9 = 1) -> 0x80237264 put up the "sent out ... / Go! ...!" line (0x4F5x), then phase 2 waits the THROW and 0x802067C0 phases 1 / 2 run OPEN / OUT under that line.
- MEASURED (Dolphin bfx1 b224g): 536 foe throw = medium side shot of NAPS with the line; TEDDIURSA's box from the cut to OUT (584), none in OPEN; 684 the player's throw with "Go! EEVEE!" and no box; EEVEE's box 736..806; 810 box and line go together; no box until the command (960).
- Code: new src/xd/Xd40Go.lua (installed by Xd40Open): THROW22 (XD22THROW=0) Xd40Cam.start on the THROW stage; Xd40Cam.start now takes a trainer actor's side from self.trainers (the foe's throw: +0x55 = 0). GO22 (XD22GO=0) the line queued after an "appear" is put up and typed at the appear, its own event continues the box. HUD22 (XD22HUD=0) during the intro only the box of the POKeMON whose OUT started shows, until its line ends; none after until the command (RECONSTRUCTED for battles other than 224).
- Sheet (kit xd/bfx12) out/r22_go_sbs.jpg (rows: Dolphin b224g foe 536..660 | port g22c | Dolphin player 686..812 | port g22c): foe throw shot, lines and boxes now match. Throw clip (item 2): in g22c the 35-frame clip (0.5 frame a sequence half-tick) ends at throw@70, OPEN starts at @76..84 (the 42-tick wait) - the earlier "8 ticks into OPEN" is not reproduced (Dolphin throw->OPEN 24 dumped frames = 48 ticks). Test tests/xd_bfx22_go_test.lua (23 checks; git add -f).
- Left: GLIGAR height, HYPER BEAM / EARTHQUAKE timing, SWORDS DANCE / GROWTH (and AGILITY / DOUBLE TEAM / MEDITATE) camera, the battle-start "used" shot inside the foe, THUNDER WAVE's message box held to t237, the audit list.

## Round 40 XD BATTLE-FX r23 (2026-12-25, -- xd40b23): the SELF moves' camera, the first turn's "used" shot, the move's message window (cacheVersion 34, no bump)
<!-- xd40b23 -->
- FROM CODE (kit xd/bfx12 tmp/r23): the SELF class's kind 3 (0x8022C52C) goes 0x80205DE4 -> 0x801F0324 -> 0x801D06E8(seq, 1) like kinds 1 / 2, so it gets the code-built shot; the kind is the head-flag roll (0x48: kinds 3 / 2, never the last kind) - not a fixed shot. Every battle caller of 0x801D06E8 passes 1, so a status / stat sequence (wzx_*_status, flags 0x848) gets one too.
- MEASURED (Dolphin audit1 auS): SWORDS DANCE's held side shot D36..D168, a cut at D172 to a closer held side shot for wzx_redup_status; the command menu's idle shot then a cut to the move's shot; the "used" window up D36..D110 (SWORDS DANCE) / D1269..D1352 (THUNDER WAVE), i.e. ~54-60 ticks into the animation.
- Code: Xd54Audit.statusShot (SHOT23, XD23STATUSSHOT=0) the status / stat picture gets Xd40Cam's shot (item 3's close-up only as the fallback); Xd40Cam.HOLD23 (XD23HOLD=0) a shot started at the "special" motion holds until the next shot / command; Xd40Cam.CMD23 (XD23CMD=0) Xd17Battle.seqCam ignores sequences started before the command phase began (the intro's wzx_trainer_enter_d/_e drop into METAGROSS); Xd40Cam.MSG23 / MSG_TICKS23 = 60 (XD23MSG=0) + XdBattleHud: the line up when the attack / special motion starts closes 60 ticks later until the next line.
- Sheets (kit xd/bfx12): out/r23_sd_before.jpg, out/r23_sd_after2.jpg (Dolphin auS | port), out/r23_tw_before.jpg, out/r23_tw_after.jpg. Test tests/xd_bfx23_cam_test.lua (20 checks; git add -f).
- Left: the port starts the move's sequence ~30 ticks after the "used" line (Dolphin holds the line ~150-172 ticks in all) and pulls back to a high wide shot in that gap; wzx_redup_status flames fill the frame at their start (effect size); HYPER BEAM / EARTHQUAKE timing, GLIGAR height, the send-out line hold after OUT, the audit list.

## Round 40 XD BATTLE-FX r21 (2026-12-24, -- xd40b21): the send-out THROW stage; the size class checked (cacheVersion 33, no bump)
<!-- xd40b21 -->
- FROM CODE (size class): 0x801A2C54 takes the max of handler +0x50 over the battler table 0x80478170 (start -2, none -> 0); +0x50 is written only at 0x801D8440 = the .pkx header +0x14 (the port's a.info.size); the spacing switch 0x801A2CE8 reads r2-0x5BA0..-0x5B90 = 0.875 / 1.4 / 1.8 / 2.4 / 1 (Dolphin RAM) = Layout4.XD. 0x801D42C4 (the camera-animation scale) reads the battler's own +0x50 = Xd17Battle.seqScale's a.info.size. No change needed.
- MEASURED (RAM r19o, kit xd/bfx12 tools19/cls21.py, hdr21.py): the "battle 224" state of rounds 19-20 is the OPENING TUTORIAL battle (sim stage, foe row 0x1A1 = pkx_darklugia class 2 -> spacing 1.8), not battle 224 (Dolphin b224g: TEDDIURSA -1 -> 0.875, as the port). Its frames (r19d) explained the "dark lab wall" and the "OPEN cut 4 frames early"; against b224g the OPEN lasts 48-50 ticks in both.
- FROM CODE (throw): the ball row's +0x14 accessor 0x8015EDDC is called by 0x801FD6AC (XD's 0x801FBC20) from the intro (0x8020B364 ..) and the switch (0x8021B3C8 ..): the trainer plays the THROW event (POKe BALL: event 107 = wzx_throw_monster, head kind 1) before OPEN / OUT. The port's XD ball row had no throw, so the trainer's throw clip ran under the OPEN shot (trainer side-on / from behind). Code: Xd40Open.withThrow (XD21THROW=0 = before) adds the XD row's throw in SendOut9.build for XD battles.
- Sheets (kit xd/bfx12): out/r21_throw_sbs.jpg (Dolphin b224g 542..575 | after q21c | before q21b), out/r21_mopen224_sbs.jpg (b224g 704..734 | after | before). Test tests/xd_bfx21_throw_test.lua (14 checks; git add -f).
- Left: the foe THROW shot is the far trainer-enter wide (Dolphin: a medium side shot); the throw clip still finishes in the OPEN's first ~8 ticks; the previous message and the foe HP box stay up during the player's OPEN (Dolphin: "Go! EEVEE!", no HUD); GLIGAR height, HYPER BEAM / EARTHQUAKE timing, the audit list and the SWORDS DANCE camera not started.

## Round 40 XD BATTLE-FX r20 (2026-12-24, -- xd40b20): joint slot 0x10 = the box-centre joint; the OPEN's trainer size checked (cacheVersion 33, no bump)
<!-- xd40b20 -->
- TRAINER SIZE (item 1): NOT a bug. Measured by frame HEIGHT (port 1280x800 pshots vs Dolphin 640x512 dumps): MICHAEL 0.37 / 0.36 of the frame (p o0150 vs r19d 527), the HQ lab 0.34 / 0.34 (o0048 vs b224g 568). The r19 sheet scaled tiles by WIDTH (port 16:10 -> 0.15x, Dolphin 5:4 -> 0.3x), so the port looked smaller. RAM r19o: MICHAEL's root jobj scale 1, head joint y 11.72 (the port record's bmax y 14.33); the battle CObj (0x80804AD8: near 0.1, far 2000, fov 60, aspect 1.333) projects the RAM joints onto the r19o picture. Kit sheets: compare by height (tools19/sheet20.py).
- FOUND, NOT FIXED: XD's spacing / size class (r13 - 0x47A0) is set at 0x801A2C54 = the max of each battler handler's +0x50 signed byte over the list 0x80478170 (4 groups x 2). RAM: battle 224 TEDDIURSA (handler +2 = 0x1A1) +0x50 = 2, EEVEE -2 -> class 2, spacing 1.8 (POKeMON +-72, trainers +-117); the sim battle 1 (1.4); the POKe SPOT wild battle -1 (XD-STORY-49). Layout4 takes the pkx size (himeguma -1, eievui -2) -> 0.875 in battle 224: battlers at about half the game's distances, and the class also feeds SEQSCALE18. Who writes +0x50 is not traced.
- JOINT 0x10 (item 2), FROM CODE: 0x801D48B4(handler, slot): slot 0x10 -> 0x800F9414(model); the first call appends a jobj under the model root (the root's child when flag 0x20000), sets model flag 0x10000, and 0x800F9544 sets its translation ONCE to 0x800EFBE8(0.5 at r2 - 0x6918, box min, box max) on 0x801A14E8 (r9 = 1) = the BOX CENTRE; it returns the joint count - 1. RAM r19o: MICHAEL's appended joint 0x8099A240 t (-0.12, 6.24, -0.89); the open's ball (record 2's path end T 0, 8.8, 25.7) at ~y 15. The port put slot 0x10 at the root + 12 (SeqPlayer1.HEIGHT): ball / burst at y 21, above the view. Fix: Xd40Open.installJ16 wraps SeqPlayer1.anchorOf in XD battles (role != 0, not riders, not Xd60Catch's box steps, which keep JOINT16_61 - now code-backed) and Xd40Bfx.pathPoint (slot-0x10 paths use the live anchorOf). RECONSTRUCTED: the box = Xd40Cam.animBox, then the record's static bmin / bmax, then the joint box (BOX20, also for the 0x4000 camera base: MICHAEL base y 7.2 vs the game's 6.37; the joint box gave 4.6), kept per actor from the first use. XD20J16=0 / XD20BOX=0 = before.
- Sheet (kit xd/bfx12) out/r20_open_sbs.jpg (same-height rows: Dolphin b224g | before o19a | after p20a for NAPS; Dolphin r19d | o19a | p20a for MICHAEL): the ball rises beside the trainer and the burst opens in view as in Dolphin (before: above the frame). LEFT: the port shows MICHAEL from behind / NAPS side-on where Dolphin shows them facing the camera (the throw clip's facing or the turn); MICHAEL's OPEN cuts to OUT about 4 dumped frames before Dolphin's; the player-side background (port trees vs Dolphin's dark lab wall: the stage placement). Test tests/xd_bfx20_j16_test.lua (12 checks; git add -f). Suite 546 / 0.

## Round 40 XD BATTLE-FX r19 (2026-12-24, -- xd40b19): the send-out OPEN on the thrower, 0x801A6EA8's extras (cacheVersion 33, no bump)
<!-- xd40b19 -->
- MEASURED (Dolphin RAM, kit xd/bfx12 states r19o/r19f/r19h/r19p; camera object r13-0x7970 = 0x80475580, shot sequence r13-0x4790): the send-out wzx_*ball_open runs on the THROWING TRAINER's handler (battle 224, EEVEE's ball: handler at game (-117,0,-22.5), not the POKeMON's (-72,0,0)); camera base = handler + (-0.94, 6.37, 0.10); mode byte cam+3 = 4 (z mirror). Handler +0x55 = 1 on the PLAYER side (both battles).
- FROM CODE 0x801A6EA8: head flag 0x4000 -> base += 0.5 (box min + max) (0x801A14E8, 0.5 at r2-0x5A20); +0x55 and head flag 0x80 clear -> mode 4 -> 0x80198FB8 negates the turned z (= port x). Height offset 0x801A71AC needs model flag 0x20000 (0x800F995C / 0x800F9F9C = root joint translation) - clear on every battle model read -> 0, not ported. Move shots (HYPER BEAM, foe SLUDGE BOMB) run with mode 0 (RAM): MIRROR_FAR stays off.
- Code: new src/xd/Xd40Open.lua (XD19OPEN=0 = before): SendOut9.build wrap puts OPEN on the trainer in XD battles (HP box still at OPEN), Xd17Battle.target adds the box centre (Xd40Cam.animBox / jointBox) and the player-side x mirror. Test tests/xd_bfx19_open_test.lua (13 checks; git add -f).
- Sheet out/r19_open_sbs_a.jpg (rows: Dolphin b224g Naps | port o19a | Dolphin r19d EEVEE | port o19a): the OPEN shot now frames the thrower with the HQ lab behind like Dolphin (before: the empty field, out/r19_open_before.jpg). LEFT: the trainer reads ~2x smaller than Dolphin's at the same camera keys (trainer model scale / fov to check); the ball + burst sit ~6 units too high (port anchor y 21 vs Dolphin ~15: record 2's role-1 joint slot 16 on a trainer is unresolved) so they fall above the view.

## Round 40 XD BATTLE-FX r18 (2026-12-24, -- xd40b18): move cameras, billboard UV / wrap / blend from code (cacheVersion 32, no bump, no import change)
<!-- xd40b18 -->
- MOVE CAMERAS (item 0): nothing undecoded. wzx_jisin_damage's camera DAT (kit tools18/camraw18.lua, rig18.lua) = CObj fov track 25 -> 40 over frames 5..10 + a shake (eye / interest / roll jitter); its scene_data model set is a 3-joint rig that duplicates the same shake (rx / ry keys = the WObj direction, no other motion). MEASURED Dolphin mvA (out/b18_dol_eq.jpg, b18_dol_eq2.jpg): f128 -> f136 is the fov zoom (METAGROSS 355 -> 252 px); from ~f136 the dome's crack ring stays FIXED on screen (static camera); METAGROSS grows f188..244 because the model / dome rises, not the camera. The port already plays this (v18b: fov 25 @8, 33 @18, 40 @28). Remaining EQ difference = the rising dome / model, not the camera.
- SEQSCALE18 (Xd17Battle.target; XD18SEQSCALE=0 = before): FROM CODE 0x801A6EA8 (kit tools16/d_1a6ea8.txt): a battler-placed sequence camera is scaled about the battler by 0x801D42C4 (size class: -2 0.5, -1 0.75, 0 1, 1 1.333, 2 2, 3 3.25 - evo34) unless the head's flags hold 0x20000000; world heads (flag 4) scale 1 (0x800000 -> 0x801A327C not ported). METAGROSS is class 0 (EQ unchanged); class -1 / 2 battlers' sequence shots move 0.75x / 2x. NOT PORTED: 0x801A71AC (head byte +0x0E == 2 and handler +0x54 bit 0 -> position y += 0x800F9F9C's vector y), flag 0x4000 box centre in battle, the far-side mode r28 = 4 (0x80196A74).
- UVMIR18 / BLEND18 (Xd18Ptcl, sys.uvMirror18 set by Xd18Battle for battle systems except the aura bank x145; XD18UVMIR=0 / XD18BLEND=0 = before): FROM CODE - billboard row +0x44 / +0x46 / +0x48 / +0x4A = s16 u0 / v0 / u1 / v1, 1024 = 1.0 (instance maker 0x8012E79C); wrap S / T = MIRROR when row flags hold 0x80 / 0x100 else CLAMP (0x8012E930 -> 0x80138B7C -> 0x80101C48); blend = row flags & 7 via 0x80138E74's table 0x803FC378 (0 SRCALPHA+ONE additive, 1 SUBTRACT, 2 SRCALPHA/INVSRCALPHA, 3 ONE/ZERO, 4-7 logic ops). Census (kit tools18/wrap18.lua): 1,153 rows u1 = v1 = 2.0 (= the old "0x0800 alpha" rows), 1,816 0..1; modes 0: ~2,330, 2: ~630, 1: 57. So the "dark squares" were additive mirrored 2 x 2 glows drawn alpha at 0.4 over the 0..1 range. ParticleDraw1.mirrorQuad / Trail11.corners / Xd39Ptcl.flatDraw take mir 6 / 7 = T over 0..2 (0..3 unchanged): the centre is the picture's last row / column (XD's quarter glows are bright bottom-right: x235 tex4, x318 tex2). Sheet out/b18_hbpsy_sbs3.jpg (Dolphin mvS2r 116 / 124, mvS1r 1434 / 1446 | before b16b | after v18c): squares gone. The aura (x145) and the opening (Xd39) keep the old picture guess; XD-OPENING-16 was told the rule for its ring edge.
- Test tests/xd_bfx18_seqscale_test.lua (21 checks; git add -f).

## Round 40 XD BATTLE-FX r17 (2026-12-23, -- xd40b17): XD's Dolphin dumps are 30 a second - every dump-measured rate halved (cacheVersion 32, no bump)
<!-- xd40b17 -->
MEASURED (no Dolphin run needed: Dolphin's own movie headers): kit xd/bfx1 dtm/b224a.dtm VI count (u64 +0x0D) 1201, input count (+0x15) 2400 = the pad polled twice a VI; frames/b224a = 600 PNGs = ONE dumped frame per 2 VIs; mvA 4972 VIs / 2486 PNGs; every bfx1 dump = records / 4 (audit1 auS, audio1 dtm the same: 2 polls a VI). COLO-BFX-7 got the same for Colosseum from an audio dump (10.84 s = 650 VIs = 325 PNGs). So XD battles render at 30 fps and every xd40b3..b16 rate measured on dumped frames read as ticks was 2x. Code side: Colosseum's frame step is 0x800D3634 (VIs elapsed, min 2 via 0x800D3074, the sequence clock 0x801DB988 adds it); the same struct pattern was NOT found in XD's start.dol by a pattern scan (tools16 fstep*.py in the scratchpad) - XD's loop is laid out differently; not pinned.
FIX (one gate: Xd17Battle.RATE17; env XD17RATE=0 = the xd40b4..b16 rates): Xd17Battle.ANIM_RATE 60 -> 30 (= BattleCam36's 0.5 a tick FROM CODE and MotionRate1's clip rate; Xd39Krane reads it: KRANE's snatch shot 60 frames = 2 s = Dolphin k1 470..530 at 30 fps); WORD_TICKS 0.25 -> 0.5 (motion words = quarter clip frames = half ticks; Xd56Timing's sound-log MOVE_WORD_TICKS 0.5 agrees; sn9's release word 458 -> 229 ticks = dumped frame ~115); Xd40Bfx snag steps: SNAG_CAM_RATE 60 -> 30, HALF_TIMES off (records in whole ticks, path / scene clips 0.5 a tick), THROW_RATE 2 -> 1, the attack's wait = its camera's end in ticks; Xd40Cam.COLRATE11 4 -> 2.
SPOT LOOK (Xd22Spot, MARK17): the look is waited to its motion MARK (pkx_rinto_1102 row 6 word 2 = 320 = 160 ticks) - 0x3A + "?! What is that?" start then - while the look's 85-frame camera (170 ticks) and Michael stay to the camera's end, then the cut (M.endLook17, HUD kept off). MEASURED: Dolphin b224i 926 (the cut) already shows the aura ~16 ticks old and the line typed. RECONSTRUCTED: the deferred cut. Fixes "TEDDIURSA's aura ~6 frames late".
SHEETS (kit xd/bfx12 out/): b17_snag_sbs.jpg (Dolphin sn9 | after g17a | before g17b by sequence tick: after matches the throw at +115 = 230 ticks, before ran ~2x fast), b17_aura_sbs.jpg (before the mark wait) / b17_aura_sbs_c.jpg / b17_aura_sbs_d.jpg, b17_out_sbs.jpg (send-out OUT shot: code-built shot, unchanged by the rate; its kind is a random roll), b17_eq_dmg_sbs.jpg (EARTHQUAKE damage: before = after).
FOUND, NOT FIXED: wzx_jisin_damage's 100-frame camera has CONSTANT eye/at keys (56.6,60.4,63.6 -> 53.8,57.9,60.5); the port draws a static wide shot through the whole damage (Dolphin: a close-up pulling back over 128..226), so move cameras like it show no rate change - the motion must live in another channel (eyeT/atT or the camera joint), not decoded. The send-out's trainer_enter_e camera (90 frames) now lives past OUT (the OUT shot still wins: Xd40Cam.view, newer). Test tests/xd_bfx17_rate_test.lua (git add -f).

## Round 40 XD BATTLE-FX r16 (2026-12-23, -- xd40b16): the send-out's OUT shot, flat quads in battle (cacheVersion 32, no bump)
- OUT16 (Xd40Cam.startOut, called from Xd17Battle.update when OUT shows the POKeMON): FROM CODE (start.dol in a Dolphin RAM image): 0x801A6EA8 (the code-built shot) has ONE caller, the sequence start 0x801D0F98 (wrapper 0x801D06E8(seq, shot byte); run when the byte is set, 0x801D11BC); inside it gates only on the head's first record being a battler (no head-flag test), so wzx_<ball>_out (no camera of its own; head flags 0x286A: kinds 3 / 1 / 2, distance bit 0x800) gets the code-built shot like a move's. RECONSTRUCTED: that the send-out passes the shot byte (46 of the 56 battle callers of 0x801D06E8 pass 1; its call site not pinned). The port ran its own high "appear" pull-back; now a low side shot (foe kind 3 held, EEVEE kind 2 pan) as Dolphin b224g 586..626 / 734..766. XD16OUT=0 = before. Sheet (kit scratch_claude/xd/bfx12): out/b16_sendout_sbs.jpg. The shot's random rolls are taken with love.math's random state saved / restored: unguarded, they moved the shared stream and the "?!" spot's Shadow aura wisps nearly vanished (A/B out/b16_aura_ab2.jpg: b16e before / b16f FLAT only / b16d OUT unguarded); guarded = unchanged (out/b16_aura_ab3.jpg).
- FLAT16 (Xd18Ptcl; Xd18Battle.bank sets sys.flat16 for battle systems only - app.xd17 and app.b, so not the chamber / evolution; never the aura bank x145): rows without flag 0x200 are drawn as FLAT quads in battle too (XD-OPENING-14's rule, FROM CODE 0x8012EE9C), through Xd39Ptcl.flatDraw's new world map (SeqPlayer1's system -> world: anchor, turn, size class). HYPER BEAM's blue spike rays are now radial velocity streaks round the mouth (were vertical camera-facing streaks); its late swirl and PSYCHIC's gold spiral are tilted flat discs (Dolphin mvS1r 1434 / 1446: tilted ellipses). XD16FLAT=0 = before. Sheets out/b16_hb_sbs.jpg, out/b16_psy_sbs.jpg. Test tests/xd_round40b16_bfx_test.lua.
- Open: the dark squares behind HYPER BEAM's swirl (x235) / PSYCHIC's quads (x318 t2) are the rows Xd18Ptcl.blendOf calls "alpha" (row word +0x48 hi 0x0800, RECONSTRUCTED, at DARK_ALPHA40 0.4): orange / gold / white pictures drawn alpha-blended (probe b16c), the square presumably the picture's opaque background (not checked) - the 3.2 blend set-up is still not traced (the +0x48 reads near 0x8012E200 are another struct). The send-out's open starburst: wzx_monsterball_open's system rides ball model #6 at 26 units IN FRONT of the POKeMON at height 21, above the open camera's view (Dolphin 566..582: the ball / burst ~35-45 units away near the thrower's head) - placement needs a Dolphin RAM read. GPT1 out system: has particles now (24-36). No Dolphin frames past HYPER BEAM's burst (mvS2r 100..124) to judge its late swirl.

## Round 40 XD BATTLE-FX r15 (2026-12-23, -- xd40b15): FULL13 in battle, the send-out once (cacheVersion 31, no bump)
- FULL15 (Xd18Ptcl; Xd18Battle.bank flags every battle-sequence 3.2 system `full13`): billboards at the game's full half-extent (FROM CODE 0x8012EE9C, as the opening's). Refits: AURA40.size15 = 0.325 (= 0.65 at half size: the Shadow aura unchanged), the chamber's ambient motes keep their fitted size (Xd36Chamber.drawAmbient clears full13 on them = AMB_GENSCALE 1.25 at full size). XD15FULL=0 = the old half size. Proof (kit scratch_claude/xd/bfx12): out/b15_aura_zoom.jpg, out/b15_chamber_ab.jpg (unchanged); out/b15_hb_a.jpg (HYPER BEAM's burst ~Dolphin's size, ~40 ticks), out/b15_psy_a.jpg (PSYCHIC glow bigger; its rings are type-6 ribbons, not FULL15, still smaller than Dolphin's).
- XD-CHAMBER / XD-MENUS / XD-OPENING / LEGENDS: every 3.2 billboard started through a sequence (Xd17/Xd18Battle: battle moves, evolution if it plays through SeqPlayer1) is now twice the size; re-check evolution's look.
- DEDUPE15 (Xd17Battle): the send-out's OPEN / OUT are SnagFx1's phases only (they ran twice: Xd17.sendOut + SnagFx1); Xd17 keeps the entry motion, when OUT un-hides the POKeMON. XD15DEDUPE=0 = the old. out/b15_sendout_ab.jpg. Test tests/xd_round40b15_bfx_test.lua.
- Open: the send-out camera (port: the out sequence's high pull-back; Dolphin b224g 586..626: a static low side view), the thrower's open starburst (Dolphin 576), GPT1 x39 0 particles, Eevee D742, HYPER BEAM's blue spike rays, a dark square billboard in HYPER BEAM's late swirl / PSYCHIC's violet column edges (pre-existing, bigger now), SWORDS DANCE, faint timing.

## Round 40 XD BATTLE-FX r13 (2026-12-23, -- xd40b13): the HP boxes in doubles / multi-hit / Shadow moves, LEAFTURN12 re-check, FLAMETHROWER lead (cacheVersion 31, no bump)
- HP BOXES (kit scratch_claude/xd/bfx12, tour37 NOREFILL=1): the r12 rule (box = m.disp) showed the after-turn HP until a member's first "hp" event (EEVEE 0 / FNT before LUGIA's hit, battle 401), and a fainted slot showed its replacement from the turn's first frame. Battle19.runTurn seeds m.disp = m.hp at an XD turn's start (SEED13; Colosseum untouched); Xd26Hud.slotMon13 keeps the slot's member until the newcomer's "switch" builds its actor (SLOT13); party balls read m.disp. On screen: 401 doubles, DOUBLE KICK (one step per hit in its damage shot), SHADOW BREAK. Test tests/xd_round40b13_hud_test.lua.
- LEAFTURN12 A/B (XD12LEAFTURN=0): aura spot, PSYCHIC x528, evolution identical by eye (no regression). Pre-existing gaps: PSYCHIC's starburst / blue rings / gold burst; the spot aura fainter.
- FLAMETHROWER (open): Dolphin's damage-shot flames are x325's STREAM arriving (alive through the shot in the port too); the port's flame billboards are thin yellow streaks vs broad orange billows. FROM CODE (corrected in r14): the draw 0x80136BD8 with a +0x34 vertex-alpha curve belongs to ANOTHER particle type (loader 0x80131BE4: +0x30 is an angle curve there), not the port's type-1 billboard; type-1's +0x30 is a plain float (the loader 0x801317CC relocates +0x14/+0x18/+0x34/+0x38/+0x3C/+0x40), 3.0 on x325 row 5, meaning unknown; type-1's draw not found yet (kit bfx12 NOTES "ROUND 14"); COL37's x2 on prim 232/132/32 clamps to yellow. Not changed yet.

## Round 40 XD BATTLE-FX r2 (2026-12-23, -- xd40b): the snag against Dolphin, the stage turned, the snag HUD (cacheVersion 28, no bump)

<!-- xd40b -->
New `src/xd/Xd40Bfx.lua` (one line in Xd17Battle.install; tagged lines in Xd17Battle.seqCam / target, Xd26Hud, Xd18Ptcl). Kit scratch_claude/xd/bfx2 (lean copy of bfx1; its harness mounts only src / assets / data / ... , never the repo root). Sheets: out/snag_sbs_v2.png (Dolphin sn9 | port g4), out/spot_sbs_v2.png (Dolphin b224i | port sp2), out/g1..g4_sheet.png.
* THE STAGE TURNED (the unowned "lab on the wrong side"): XD's battle runs along the game's x; the stage model was drawn in the game's axes under the port's z-axis battlers. Now drawn x RotY(+90) (Xd39Krane's mapping: port x = game z, port z = -game x; everything the stage's draw draws, StageAnim's parts included). Dolphin's HQ LAB is now behind NAPS (snag hit shot, 0x3A shot). XD's world-placed camera animations use the same turn (+90, not Colosseum's CamAxes3 -90).
* THE STAGE's COLOUR (type 4 kind 0 target 1, the snag's 58/128): applied on the stage's materials (the parts' diffuse during its draw) - MoveFx1's draw colour is not read by the graphics settings' shaders. The stage + sky go dark through the snag as in Dolphin.
* THE SNAG: (a) MEASURED: the snag sequences' camera animations run at one frame a tick (attack 162 frames: Dolphin's shots at +5 / +35..65 / +115 / ~+165 line up with the port's camera frames 1:1.1); the port played every XD camera at 0.5 a tick (Xd17 ANIM_RATE 30). Snag steps only (s.camRate40 = 60); OTHER XD sequences NOT re-measured - likely the same (wzx_monsterball_open: a 35-frame path over 30 ticks). (b) The thrower's step waits to its camera's end (port: ~480 ticks vs Dolphin ~175). (c) A snag step's shot holds its last frame while Snag9 holds its sequence (no wide shot between the shakes). (d) Each step ends the step before (the land's burst no longer draws over the shakes: a plain ball shaking). (e) The POKeMON hidden as the snatch starts (Dolphin: gone into the light). (f) Battle 224: caught at once (RECONSTRUCTED rule: forced for battle 224; Dolphin caught it every run).
* THE HUD: from the throw line to the end of the snag only the target's box (no player box, ball rows, turn box), its HP kept (Battle19 zeroes hp at the roll: the port showed an empty bar + FNT). The foe's box never shows HP numbers (Xd26Hud: element 0xF4 not drawn; FOE_HP_NUMBERS = true restores).
* THE 0x3A SHOT (after the spot look): a framing on the POKeMON with its trainer behind (Xd40Bfx.darkShot, RECONSTRUCTED numbers; the game's camera state after the look is not read).
* THE AURA: the dark (0x0800) billboard rows drawn at 0.4 alpha (Xd18Ptcl.DARK_ALPHA40; by eye, the GX blend still not traced).
* Window 0x53 (the battle line box): checked against Dolphin sn9 / b224i in 640 x 480 units (x 3.5 %..34 % / 3.7 %..60 %, y 77 %..94 %) - matches, no change.
ROUND 3 (-- xd40b3, sheet out/snag_sbs_v3.png = Dolphin sn9 | port g6): the target's box keeps a full green bar (the FNT bar of v2 was filmed before that fix); the thrower's clip and the attack's scene clips at one frame a tick (MEASURED: clip 63 was at frame 81 when the 162-tick step ended) - the hand-out shot is now Dolphin's mid / low shot of Michael; the thrower hidden while the Snag Machine panel scene (record 2) moves (the ball forming in the starburst with no arm; RECONSTRUCTED); "Gotcha!" frames Michael (Xd40Bfx.gotchaShot, RECONSTRUCTED, after the caught step only).
ROUND 4 (-- xd40b4): XD SEQUENCE CAMERAS AT ONE FRAME A TICK (MEASURED, Dolphin bfx1 frames/mvA: wzx_jisin_damage's 100-frame camera on METAGROSS starts f126 and stops moving at ~f226, then holds the last frame to ~f250 - the sequence's wait): Xd17Battle.ANIM_RATE 30 -> 60 for every XD sequence camera (Xd39Krane's snatch scene reads the same rate), and every shot holds its last frame until its sequence's wait (waitLen / len) ends (Xd17Battle.HOLD40). Sheet: out/eq_cut_dolphin.png (the Dolphin cut points); port smoke run out/mv3_sheet.png (battle 401, LUGIA's SHADOW STORM / SHADOW DOWN). The evolution (Xd30Evo / Xd34EvoCam) and the chamber (Xd36) use their own camera code and were NOT changed - their owners should re-check their rates.
STILL DIFFERENT / NOT DONE (v2 list, the arm item now done): the flying panels themselves are not visible in the forming shot; the ball-forming shot shows the Snag Machine arm with its panels attached (Dolphin: the panels fly round the ball, no arm); the flight shot (Dolphin follows the ball with streaks; the port shows Michael from afar); the "Gotcha!" shot (Dolphin: Michael, the port: NAPS); the 0x3A shot still wider than Dolphin's and the flames pinker / Teddiursa hidden in them; XD001's flames; Reverse Mode; the broad move sample (Sludge Bomb / Earthquake); the trainer intro camera (coordinator: Dolphin is a close shot of NAPS + KRANE); NAPS's armour grey vs white. Tests: tests/xd_round40_bfx_test.lua (16).

ROUND 5 (-- xd40b5, kit scratch_claude/xd/bfx5; sheets out/snag_sbs_v5.png (Dolphin sn9 | port h9), out/aura_sbs_q6.png (Dolphin b224i | port q6, + the armour), out/eq_sbs_v1.png (Dolphin mvA | port mv2, EARTHQUAKE in the sim battle 14), pshots/c3_amb.png (the chamber's particles)):
* THE SINGLES TRAINER's SIDE (Layout4.XD.TRAINER_DZ -12.5): XD's world is the port's by RotY(+90), so the trainer's 12.5 s side step lands at port -x. MEASURED by eye on a real game camera: wzx_snatch_snatch's fixed shot (Dolphin sn9 f229-289) has NAPS just right of the target with the lab dome behind-left; with +x he stood at the frame's edge. Michael moves the same way.
* XD MOTION-ROW WORDS ARE QUARTER CLIP FRAMES (Xd17Battle.WORD_TICKS 0.25, rowsDoc): pkx_rinto_1102 row 6 ends at 340 = 4 x clip 64's 85 frames, and row 7 at 600 = 4 x 150. The throw's release word 458 -> tick 114.5 matches Dolphin's ~115. Before, every XD sequence read them as ticks, so records started 4x late and lengths hit the 8 s cap. THE UNSHIFTED CLOCK (Xd17Battle.NO_SHIFT, WzxWalk.starts noShift): records stay on the camera's / motion's clock, and one due before 0 starts at once, part-way. WzxWalk's shift had pushed the ball's flight 37 ticks behind the follow camera. The throw takes its TIMING words from the throwing model's row (Xd37Fx: pkx_rinto_1102, not the trainer's 0101 = 560 -> +140) and keeps the trainer row's joint words.
* THE BALL's FLIGHT (Xd40Bfx 10 / 11): ball #10 rides path #6 for the path's life (attach -1). Its own keys span 2 ticks, so it used to vanish at once and the hand's ball stayed in Michael's hand. The hand's ball gives way to it. Particle records riding the path (the comet #9) sit on the path's joint, not on Michael (SeqPlayer1.anchorOf wrap, XD only). RECONSTRUCTED rule.
* THE 0x3A SHOT along the snatch camera's line, tighter (Xd40Bfx.DARK_SHOT dist 21). THE AURA (x145, Xd18Ptcl.AURA40): the additive flames scaled to violet (0.55 / 0.5 / 1.0), dark smoke alpha 0.3, billboards x 0.65 (RECONSTRUCTED by eye).
* THE CIPHER ARMOUR (NAPS / the peons / the kidnap scene): those materials hold only a REFLECTION TObj with colour op BLEND (3, MEASURED: CmdlMesh.colormap40). HsdScene draws such a map as the base, MODULATED, so the map's grey became the armour's colour. Now the part is drawn white with the map as its BLEND env layer (Xd40Bfx.armourPart through CmdlMesh.partRule40). XD's newGame sets the rule and Colosseum's newGame clears it. RECONSTRUCTED: the blending factor (TObjDesc +0x44) is not in the cache; 0.5 = the shader's BLEND.
* PARTICLES OUTSIDE A BATTLE (the chamber, the ceremony, the evolution): (1) SeqPlayer1.draw read app.vp, which non-battle callers do not have, so it errored inside the draw's pcall. It now uses ui.vp, or the projector's 3rd return, or 1. (2) THE ROOT CAUSE: the 3.2 banks' pictures come from Xd18Battle's SeqPlayer1.image hook, which only a battle's attach installed. Xd17Battle.install now installs Xd18Battle. Before, 0 of 25 particles had a picture; now all do.
* EARTHQUAKE side by side (1 frame / tick + HOLD40 + the new word unit): the attacker glow, the damage shot and the cracks are in order. Gaps below.
STILL DIFFERENT: the flying Snag Machine panels (record #2's model) still do not show in the forming shot. The follow shot: the camera outruns the ball, so the comet and flash (#7) are small and late, where Dolphin has the ball and flash at the lens (the path clip runs at 0.5 a tick: unmeasured). "Gotcha!" frames Michael, but the line box is a frame late in the sheet. The 0x3A shot: NAPS is further behind TEDDIURSA than in Dolphin (the game's XD layout distances are not read), and a ghost TEDDIURSA copy shows above it during 0x3A. EARTHQUAKE: Dolphin's attacker shot is a low frontal camera with a screen-filling glow (the port's is procedural); the stage darkening (target 1, 58/128) is heavier than Dolphin's; the crack model draws over METAGROSS (depth / order). XD001's flames, Reverse Mode (Dolphin poke) and the broad 10-15-move sample were NOT done. The opening cinematic's particles (XD-OPENING's report) are queued.
Tests: tests/xd_round40b5_bfx_test.lua (21 checks; git add -f).

ROUND 6 (-- xd40b6, kit scratch_claude/xd/bfx5 on appdata29 = shared_xd29; sheets out/snag_sbs_v6.png (Dolphin sn9 dump = tick + 56 | port k1), out/aura_sbs_k9.png (0x3A, final), out/moves_sbs_v2.png (Dolphin mvS1r / mvS2r | port k7), out/shadow_moves_sbs_v1.png (Dolphin mvShr | port k8), out/attack_shot_k10.png (the attacker's shot, final), tmp/sn9_contact.png (the throw's timeline)):
* SNAG STEPS' RECORD TIMES ARE HALF TICKS (Xd40Bfx 13, MEASURED on Dolphin sn9): the ball path #6 has 94 frames under keys 0 / 152 / 188 (2 units a frame), its frame 76 aligned on the release; Dolphin's ball leaves at ~+115 and the flash fills the lens at ~+135 = the path's end (18 frames in ~20 ticks = ONE frame a tick); the starburst #2 (#1's key 56) shows at dump 84 = tick 28. The port read the keys as ticks (flight 36 ticks, flash +151, starburst +56). On the snag steps (camRate40) the anchors' offsets and aligns are halved (M.halfStarts; the motion-word starts are already ticks), the paths run one frame a tick (s.pathRate40, read by SeqPlayer1's path rule and Xd40Bfx.pathPoint), the scene models' spans and the ride keep are halved. Now: starburst +28, release +115, flash #7 at +133 (Dolphin +135), the follow camera meets the ball. OTHER XD sequences are not changed (likely the same unit: not measured).
* THE PANELS: record #2 (the 14-joint model) is the STARBURST only - its 4 materials are all additive (PE type 1, src 4 / dst 1; dumped with lovec + CmdlFormat). The dark panels round the ball in Dolphin (dump 92..132) are NOT in the sequence: they are the Snag Machine's own flaps on Michael's model, and Dolphin shows his hand faint/white behind the burst. The port's thrower hide (round 3) stays (A/B k2: without it the arm fills the shot, its flaps closed). STILL MISSING: the flaps opening round the ball (the thrower clip's frames there, or a part mask the type-1 record #5 may carry - not traced).
* THE 0x3A SHOT: the layout's places are the game's (Layout4.XD), so the eye moves instead: turned ~9 degrees round TEDDIURSA (NAPS ~7.5 units right of its line) and from 33 units with fov 30, eye 7 up (Dolphin: NAPS beside TEDDIURSA, about twice its figure, the lab building behind; RECONSTRUCTED by eye: k5 at 21 / 40 had NAPS small behind, k6 at 45 / 19 too big).
* THE GHOST TEDDIURSA: Tint4's colour pass (wzx_dark_pokemon's target-2 102/77/145) multiplied every layer of the model where the depth buffer did not hold it (A/B k4 = Tint4 off: no purple, much less ghost). Tint4 now draws a DEPTH PRE-PASS of the model first (M.PREPASS; writes nothing where the depth is already there). Better (k5 / k6), a faint doubled ear remains under the thickest aura frames (TEDDIURSA's 8 parts are all opaque with depth writes; cause not found).
* THE SHADOW AURA IS NOT KEPT ON (Xd17Battle.AURA_KEEP = false, MEASURED): Dolphin sn9 1..50 (the command's wide shot) shows TEDDIURSA orange with no flames; l401a: XD001 has flames only under the AURA READER line (757), none in its attack / command shots (820..1450). The port kept wzx_dark_pokemon running on every Shadow POKeMON (RECONSTRUCTED in round 17). The aura now comes from the events only (the spot's 0x3A / 0xD1, the send-out's 0xD9); Reverse Mode's wzx_hyper_pokemon is still kept on (not filmed). This is the "XD001's flames" item.
* THE ATTACKER's SHOT for camera-less sequences (wzx_jisin_attack and the other "_attack" sequences: cam36 holds no camera for them, the game's comes from code): Xd40Bfx.attackShot (14), a wide side shot ~75 degrees round from the target's line on the side that puts the target screen-right, the attacker's whole body (Dolphin mvS1r FLAMETHROWER / PSYCHIC, mvS2r HYPER BEAM, mvA EARTHQUAKE). RECONSTRUCTED numbers.
* THE MOVE HARNESS (kit tour37 r37mv): choices go straight into the battle (singles and doubles; a doubles partner uses SPLASH), the sample move rides the lead's slot 1 (the sim battle 14 uses its own deck party: round 5's MOVES never reached it). Port sample k7: FLAMETHROWER, THUNDERBOLT, ICE BEAM, PSYCHIC, HYPER BEAM, SURF, CRUNCH, SHADOW BALL, FIRE BLAST (the foe fainted after the 9th); k8: SHADOW RUSH / BREAK / END / WAVE + EARTHQUAKE, THUNDERPUNCH, ICE PUNCH, AERIAL ACE. Dolphin: mv0 with SALAMENCE's slots poked (0x804A185C / 0x804A21A8 / 0x80832D64 + the list at 0x810505EC), RE-BASED (a poked state in a movie loads black), mvA's inputs: mvS1r = FLAMETHROWER + PSYCHIC (+ the foe's SLUDGE BOMB), mvS2r = HYPER BEAM (the recharge turn broke the inputs); the HP locks did not hold (METAGROSS fainted in turn 3).
STILL DIFFERENT: the hit shots - Dolphin films FLAMETHROWER's / PSYCHIC's damage from beside the attack's path, wide (the port: close on the target from the front); PSYCHIC's rings round the target do not draw in the port; the ball's flight is a little off the lens line at +127 (the path's lateral offset); the flash #7's petals (additive, alpha keyed) are small; EARTHQUAKE's crack slabs are darker than Dolphin's and the stage darkening under 58/128 looks heavier (not re-measured this round); the flaps (above). Dolphin mvShr: SHADOW RUSH (super effective on METAGROSS; the port says "not very effective" - a battle-logic difference, not FX) and SHADOW END (missed); THUNDERPUNCH / ICE PUNCH / AERIAL ACE / FIRE BLAST's Dolphin run (mvS3r) left no frames. NOT DONE: Reverse Mode (no Dolphin state), the opening cinematic's particles - scoped only: the opening script's stubs 45.16 / 45.18 / 45.19 and 0.157 (op_lensflare) in Xd15Opening are the likely particle / flare calls (class 45 not traced). XD-MENUS's evolution relay (the frame-120 glint orb too high / far out, the purple trails missing) queued.
Tests: tests/xd_round40b6_bfx_test.lua (17 checks; git add -f); xd_round40b5_bfx_test's 0x3A check follows the new framing.

ROUND 7 (-- xd40b7, kit scratch_claude/xd/bfx7 = copy of bfx5, appdata29; sheets out/cam_sbs_v1.png (Dolphin mvS1r / mvS2r | port a5), out/cam_sbs_a2.png (before the box fix), out/b1_sheet.png (FLAMETHROWER turned with the mouth joint); FROM CODE work on a Dolphin RAM image of mv0 with a capstone PPC disassembly - tools in the kit notes):
* SHADOW MOVES' BATTLE LOGIC (new src/xd/Xd40Shadow.lua, one line in XdBattle.new, one in XdBattleImport): FROM CODE 0x8013D03C = Shadow move = id 0x164..0x175; the type step (0x80216198 / 0x80216594) is SKIPPED for them (0x802162FC / 0x802166F4: no chart, no same-type x1.5; the rows' type byte is 0 = NORMAL, which the port used: SHADOW RUSH "not very effective" on METAGROSS, no effect on GHOSTs); 0x80216D84: x2 + the "super effective" flag 0x41 on every non-Shadow target, x5/10 + 0x42 on a Shadow POKeMON (0x8013EFEC -> 0x80149014); the category (0x8013E7F0) of a Shadow move = its row's +0x13 byte (1 physical, 2 special; RAM: 0x164..0x167 and 0x16E physical). The battle's own move table holds copies typed Xd40Shadow.TYPE (-40), R.effectiveness / R.category hooked; Colosseum battles untouched. The import now keeps +0x13 as `cat` (cache 30 on); until then Xd40Shadow.CAT_FALLBACK (RAM values). Not ported: SHADOW SKY's x1.5 (0x8022AB5C). Verified in play: SHADOW RUSH on METAGROSS "It's super effective!" (kit a2 / a5).
* XD's CODE-BUILT ATTACK / DAMAGE SHOT (new src/xd/Xd40Cam.lua, one line in Xd17Battle.install, one in Xd17Import): 1,219 of the 1,394 heads have no camera (FLAMETHROWER, PSYCHIC, HYPER BEAM, THUNDERBOLT, the Shadow moves ...). XD rewrote Colosseum's 0x801D30BC family with its own numbers: 0x801A6EA8 (mode: POKeMON 0x200000 -> 3, 0x200 -> 4, 0x400000 -> 4 / 5 by z; trainers by POKeMON count, x2 length; distance bits 0x400 / 0x800 / 0x1000 -> 0x80 / 0x100 / 0x200), 0x801A53D8 (the record: yaw pair by mode & 7 via table 0x8040B528, distances 25-35 / 35-50 / 50-60 / 20-60 x the class factor, clamps 20 / 40 / 48 / 60, heights 6 .. 8 / 11 / 20), 0x801A51D0 (kind = Colosseum's rule), 0x801A37DC + 0x801A4224 (the six moves; kinds 0 / 2 / 3 / 5 put the eye at 1.25 x the distance; length = the motion row's last timing in seconds), 0x801A4790 (fov = 2 atan(0.6 / 1.8 x size / dist), 15..85, profiles 0-0.2 / 0.35-0.6 / 0.75-1, timelines 0x8040B548 (8) / 0x8040B6E8 (13) of 0x34-byte rows), 0x801A4DFC (segment lengths 0.2 / 0.333 / 0.75 s). Head flags get XD's 0x801D0860 rule (= Colosseum's keepFlags). MEASURED in RAM: handler +0x55 ("far") = the PLAYER's side; the box the game frames is the model's own per-animation-frame bound box (model +0x3C; SALAMENCE -12.8,0,-24.7 .. 12,16,15.6 = half the port's bind vertex box) - the port uses the posed skeleton's joint box (within ~15 %). THE CONSTANTS ARE DISC DATA: Xd40Cam.constants(dol) runs in the import and writes colosseum_cam36.lua `xd40` - NEEDS A CACHE BUMP (cache 29 has no xd40: the port's old shots stay until then). The kit's cache was patched with the real dol's values (HARNESS AID: kit tools/xd40dol.lua reads the disc in place). Shots are random per shot as in the game (kind alternates, yaw / distance / zoom drawn).
* FLAMETHROWER's direction (new src/xd/Xd40Ori.lua + one tagged line in SeqPlayer1.draw, XD battles only): bank x325 emits along the generator's +Y; drawn with the battler's yaw only, the flame stood straight up. A record on a joint is now drawn in that joint's world rotation (aura bank x145 skipped; XD40ORI=0 / Xd40Ori.ON = false = before). RECONSTRUCTED (0x801D8E48-like role jump table not traced for XD). The flame now leaves the mouth forward (b1_sheet).
STILL DIFFERENT / NOT DONE: Dolphin's attacker shots still read a little closer than the port's random draws; PSYCHIC's rings = bank x528 rows 5 / 6 (TYPE 6, children of row 4 at 60 / s, orbiting via row 3's shape 0x81 / vshape 2 at radius 40) - XD's type-6 is drawn as small squares, the game's are trails (not ported); FLAMETHROWER's volume on the target and HYPER BEAM's burst still small; EARTHQUAKE slabs; the evolution relay (glint / purple trails); the Snag Machine flaps; the doubled ear; a Colosseum tint re-film; Dolphin references for FIRE BLAST / THUNDERPUNCH / ICE PUNCH / AERIAL ACE; Reverse Mode. Tests: tests/xd_round40b7_bfx_test.lua (52 checks; git add -f).

ROUND 8 (-- xd40b8, kit scratch_claude/xd/bfx8 = lean copy of bfx7 + XD-MENUS's evolution harness (appevo41, repo root no longer mounted); cache 29, Xd40Cam still dormant; sheets out/psy_sbs_p1.png (Dolphin mvS1r | port p1, PSYCHIC), out/r8_evo_detail_b.png (Dolphin evodol1 | port e8b / e8d), out/r8_evo_sbs.png (all moments, e8a / e8c before the size-class line)):
* NO DISC VALUES: Xd40Shadow's 5-entry category table copied from Dolphin's RAM is removed (coordinator). Without the imported `cat` (cache 30's +0x13) a Shadow move is PHYSICAL (M.CAT_DEFAULT, RECONSTRUCTED rule with no disc values).
* SHADOW SKY, FROM CODE (damage 0x80229FE4 at 0x8022AB48): weather kind 5 (0x801F45D0(0, 1): field condition 0x52; XD's conditions 0x4F..0x51 permanent sun / rain / sand, 0x52 SHADOW SKY, 0x53 hail, 0x54..0x56 sun / rain / sand) gives a Shadow move x 15 / 10 on the base damage before the + 2 (after the rain / sun step); CLOUD NINE / AIR LOCK read 0. Xd40Shadow wraps Weather1.base. Its end of turn (0x802291A8) counts like hail, weather animation 0x1E -> kind-4 sequence 0xDC (0x8021125C). NOT PORTED: the SHADOW SKY move itself (effect 215: the set, lines, the end-of-turn hurt rule not traced) - nothing sets kind 5 yet.
* A SHADOW MOVE TAKES NO PP, FROM CODE: 0x8020EEEC sets hit marker 0x800 for STRUGGLE (0xA5) and every Shadow move; ppreduce (0x8021705C, `andi. 0xA00`, PRESSURE 0x2E after it) then skips. Xd40Shadow's R.act wrap gives the PP back (XD battles only: the battle's Shadow copies).
* TYPE-6 PARTICLES ARE RIBBONS (new src/xd/Xd40Strip.lua; tagged lines in Xd18Ptcl.emit / update, one in ParticleDraw1.draw (shared: the hook is nil for every non-XD system), one in Xd17Battle.install), FROM CODE: the class (0x8013831C, vtable 0x803FC350) is a GX_TRIANGLESTRIP with two vertices a particle (0x80137E94), width = desc +0x20 x (+0x2C + r x +0x30) x 10 (0x8013803C; r sequential with flag 0x02000000), the pair A / A + W, centred by flag 0x4000 (x 0.5), colour curve +0x08 (+0x0C second colour with 0x40000), alpha curve +0x10 (0x801383FC). Round 18 drew them as squares. RECONSTRUCTED: texture coordinates, additive blend, the second colour's vertex.
* CHILD NODES TAKE THE SPAWN SHAPE (Xd18Ptcl.NODESHAPE40): a node emitted by a node gets the emitter's place / velocity shape (0x80133D34 -> 0x80134314 / N+0x74, already used for leaves); PSYCHIC (x528) row 3's cone (radius 40, velocity -64 inward) now puts row 4's ribbons on spokes / rings round the target. A/B on x145 (the aura) / x325: rms spread within ~5 %.
* THE EVOLUTION's GENERATORS take the POKeMON's size class (0x801D42C4, as Xd37Fx in battle; one line in Xd30Evo, GENCLS40): TEDDIURSA 0.75. Dolphin run 450's rings now sit where Dolphin's do; the end sequence's purple trails draw (r8_evo_detail_b).
STILL DIFFERENT: PSYCHIC - Dolphin's spokes converge on METAGROSS's body and stop (burst at ~+12 frames, then rings at body height); the port's run on through the centre and sit lower / larger (the child node's motion rule in 0x80132B9C / 0x8012FC00 not traced: 0x8012FC00 has an attraction step under desc flag 0x10000, not set on x528). The frame-120 glint's bright core does not show (its ring does, nearer the centre than before); cancel_a's rising purple column is still missing. DOLPHIN: kit states/mvS3r re-filmed (frames/mvS3r, 2,489): FIRE BLAST only (out/dol_fireblast_sheet.png, f40..260) - METAGROSS fainted on it again (the HP lock does not hold), so THUNDERPUNCH / ICE PUNCH / AERIAL ACE still have no reference. NOT DONE this round: FLAMETHROWER volume, HYPER BEAM charge / burst, EARTHQUAKE slabs (item 3), the Snag Machine flaps, the doubled ear, a Colosseum tint re-film (item 5), Reverse Mode. Tests: tests/xd_round40b8_bfx_test.lua (24 checks; git add -f); xd_round40b7_bfx_test's category check follows the no-table rule.

ROUND 9 (-- xd40b9, same kit bfx8; sheets out/psy_sbs_p2.png (Dolphin mvS1r | port p2), tmp/ribplot9.png (the ribbons' three views)):
* THE CHILD NODE's MOTION, FROM CODE (the common step 0x8012FC00, per frame): velocity += the emitter's acceleration (+0xAC..B4, curves +0xB8..C0) x dt (0x8012FD98), velocity x= 1 - the emitter's DRAG (+0xA0, 0x8012FDA8), place += velocity x dt. PSYCHIC's row 3 has drag 0.03 with -64 inward: the spokes travel ~36 of the 40 and stop at the target, then the ribbons close into a ring (Dolphin f1412 / f1448). Round 8's long stray streaks are gone (Xd18Ptcl.DRAG40; NODESHAPE40 stays on). The same drag / acceleration on LEAVES (x145's aura rows 1 / 6: drag 0.05 / 0.03, acceleration 12 / 25 up) is NOT applied yet (the aura was accepted by eye; needs its own A/B film).
* THE SHADOW SKY MOVE (effect 215; Xd40Shadow.SKY / installSky / skyMove): sets weather kind 5 for 5 turns, lines fight_common 20461 (start) / 20462 (goes on) / 20463 (ends) / 20464 (hurt, var 0x0F) - ids FROM DATA; weather animation kind-4 0xDC -> wzx archive 0x846 (0x8040DDC0 / 0x804100F0) set as Weather1.SEQ_ID[5]. XD battles have no Weather1 install (only Colosseum's field scripts install it), so Xd40Shadow sets R.weatherBase / R.weatherEndTurn for the sky alone when nothing else did. Played in the port (kit s2: SHADOW SKY then TACKLE x2: 20461, then 20462 + 20464 for both non-Shadow battlers each turn, x1.5 path live). RECONSTRUCTED: the hurt = 1/16 max HP on every non-Shadow POKeMON (the hurt command's kind-2 branch not traced); "But it failed!" while the sky is up. NOT DONE: the sky's animation in XD (Weather1's presentation hook is not installed in XD battles); XD's other weathers still have no rules in XD battles (Weather1's Colosseum text ids are not XD's).
STILL OPEN (round 9 items not reached): PSYCHIC ribbons thinner / fainter than Dolphin's and their centre at the feet (Dolphin: body height); FLAMETHROWER / HYPER BEAM / EARTHQUAKE side by side; the evolution glint's core and cancel_a's column; the Snag Machine flaps; the doubled ear; a Colosseum tint re-film; Dolphin HP lock (THUNDERPUNCH / ICE PUNCH / AERIAL ACE); Reverse Mode. Tests: xd_round40b8_bfx_test now 30 checks (+ SHADOW SKY's move / lines / hurt / 5 turns).

ROUND 10 (-- xd40b10, kit scratch_claude/xd/bfx10 = lean copy of bfx8 + a Colosseum harness colo/ (hidfx1's app + appdata, cache 78); XD cache 29, no bump; sheets out/psy_sbs_t5.png (Dolphin mvS1r | port t5, PSYCHIC), out/shadowsky_s3.png (port only), colo/out/colo_ab_v1.png + colo_ab_v2.png (Colosseum A/B)):
* COLOSSEUM REGRESSION CHECK (item 1): a Colosseum + wild battle (road_r10, UMBREON Lv 82 vs SNORLAX, HARNESS AID moves) at SPEED 1, DOUBLE TEAM (Tint4: 158 passes) + FLAMETHROWER, with the repo as it is vs AB=off (Tint4.PREPASS false, ParticleDraw1.stripHook40 nil). By eye, nothing changes: the afterimages, the black tint and FLAMETHROWER are the same, and the differences that remain come from run-to-run timing (a second "on" run matched "off"). By code: Ps35's maxGens is nil in Colosseum (48 kept), and the strip hook runs only when sys.strips40 is set (XD's 3.2 banks). Pixel diffs cannot settle it: two runs differ in timing. NO Dolphin Colosseum battle reference exists on D: (the dolphin1/2 kits hold field movies only), so this is a port A/B, not a Dolphin side by side.
* PSYCHIC (item 2): ROOT CAUSE, MEASURED: the ribbon points (type-6 leaves) counted against Xd18Ptcl.MAX_QUADS = 500. x528 needs 20 trails x 105 points (60 a second x 1.75 s), so the pool filled ~0.5 s in and no point was added after that. The trails froze at their outer third (radius 37..14) and faded, so the port showed thin faint lines and a small ring low at the feet. Now: M.MAX_RIBBON40 = 4000, a pool of their own (billboards keep the 500 cap; banks with no type-6 rows are unchanged; x145 has none). Xd40Strip: (a) u = each point's life progress (M.U_AGE10). The 128 x 64 streak texture is bright at u 0 and black past ~0.5, and was stretched over the whole trail, so most of it drew black. RECONSTRUCTED. (b) One strip per (node, desc row) (M.ROWKEY10): rows 5 and 6 (widths 8.5 / 5, two colours) came from the same node and were threaded into ONE strip, which gave the sawtooth edges. Now the spokes spiral in and wide bands ring METAGROSS's body (psy_sbs_t5). STILL DIFFERENT: the colours are whiter / lilac (Dolphin: orange and purple), Dolphin's final rings grow larger (to ~METAGROSS's half-width) than the port's, and Dolphin has a glassy disc / flash at the centre (f1422).
* SHADOW SKY (item 3): its animation in XD battles. Xd40Shadow.installSkyFx (BA.next): the sky's set / goes-on events start Weather1.SEQ_ID[5] = 0x846 wzx_darkweather_all through Weather1.startFx, in XD battles only, and only while Weather1's own hook is not installed. The "stop" event plays nothing: Colosseum's stop id 1638 is not XD's, and XD's end animation is not traced. Played: kit s3 (SHADOW SKY then the foe's SLUDGE BOMB: skyFx 3, the purple bubbles / dark sky, lines 20461 / 20462, hurt x4). No Dolphin reference of SHADOW SKY. NOT DONE: XD's other weathers' rules / XD message ids in XD battles; tracing the 1/16 hurt and "fails if already up" from code.
NOT REACHED this round (context): FLAMETHROWER volume, HYPER BEAM charge / burst, EARTHQUAKE slabs (item 4); the evolution glint core / cancel_a column (5); the Snag Machine flaps, the doubled ear, aura x145 drag / acceleration (6); the Dolphin HP lock for THUNDERPUNCH / ICE PUNCH / AERIAL ACE, Reverse Mode (7). Tests: tests/xd_round40b10_bfx_test.lua (12 checks; git add -f).

ROUND 11 (-- xd40b11, kit scratch_claude/xd/bfx11 = lean copy of bfx10 on appdata30 = shared_xd30; no cache bump; sheet out/bfx11_sbs_v1.png (Dolphin mvS1r / mvA | port c1 = cache 30 before | port c2 / c3 after); runs c1 (FLAMETHROWER, PSYCHIC, HYPER BEAM, EARTHQUAKE), c2, c3 (x325 probe)):
* Xd40Cam ON (cache 30): 15 + 11 code-built shots, 0 missing, no errors. CHECKED FROM CODE (Dolphin MEM1, 0x801A4790 + the kind-2 branch 0x801A3C48..0x801A3D98): fov = 2 atan(0.6 / 1.8 x max(0.75 s4, s8) / r) with r = hyp(d, h) of the UNSCALED distance while the eye sits at 1.25 d, share lo..hi by the profile bits - the port is the same. SALAMENCE's box (-13,0,-24 .. 12,13,16) is the game's measured one. So the shots that "read closer" in Dolphin are the game's own random draws (profiles 0..0.2 vs 0.35..0.6 / 0.75..1): NO TUNE (a tune would leave the code's numbers). The sim stage's canyon / arena (item 7): Dolphin mvS1r shows the same - canyon behind SALAMENCE, the stands behind METAGROSS - it is one stage seen both ways, not a switch.
* PSYCHIC's ribbon colour (Xd40Strip.COL11), FROM CODE 0x801385EC..0x80138648: the colour curve's u8 x the node's float, stored back as u8 through psq_l / psq_st on the SAME GQR (no x 2) = the vertex colour (0xFF = 1.0). Round 8's x 2 saturated x528's orange 206/103/28 and gold 245/200/31 (second colours 43/21/230 blue, 220/130/21) toward white. Now the rings show orange / purple bands at their edges; STILL whiter at the centre than Dolphin (likely the additive billboards rows 21 / 22 / 26 (prim 247/158/94, 252/243/133 x 2 = white) and the 28-unit white rows 24 / 25 (tex 6, 0x0800) = Dolphin's "glassy disc" - not A/B'd), Dolphin's rings larger and tilted.
* XD MOVE SEQUENCES' COLOUR KEYS at four key frames a tick (SeqPlayer1 s.colRate11, set by Xd40Cam.install on attack / special / damage sequences; the snag steps keep one a tick; Xd40Cam.COLRATE11 = 4, env XD40COLRATE for A/B). MEASURED by eye: wzx_jisin_damage's stage colour 58/128 holds "100" then fades over "60"; Dolphin mvA is dark from f128 to ~f152 and full by ~f170 (~25 + ~15 ticks); the port held ~160 ticks. c3: the stage is back ~+40..+60 as Dolphin.
* FLAMETHROWER direction (A/B, REVERTED): billboards world-fixed at birth under the joint-turned generator (GSparticle's detached leaves) - no visible gain (bfx11_sbs_v1 rows 1-2: the stream still rises). Probe c3 (PROBEBANK=x325): the mouth joint's +Y (row 1's emission axis) is ~(-0.2, 0.7, -0.65) through the stream = 45 degrees UP toward METAGROSS where Dolphin's stream is level, and the live billboards reach ~490 of Xd18Ptcl.MAX_QUADS 500 at the peak (d96..108). Open: which joint frame / turn the 3.2 record start (0x801DAD20..) gives the generator; the flame volume (puff sizes x genScale, the 500 cap).
NOT DONE (context / LOVE slots shared by many agents): HYPER BEAM charge / burst side by side (Dolphin mvS2r f100..124 has the orange starburst + blue sphere, then blue rays); EARTHQUAKE's slab model darker / grey vs Dolphin's sand (the crack model's material or lights; also drawn over METAGROSS); evolution glint core / cancel_a column (3); Snag Machine flaps, doubled ear (4); XD weathers' rules + message ids, SHADOW SKY's end animation, the 1/16 hurt / "fails if up" from code (5); Dolphin HP lock + Reverse Mode (6). Tests: tests/xd_round40b11_bfx_test.lua (6 checks; git add -f).

XD-SNAGFX-1 (-- xdsnag1, 2026-12-26, kit scratch_claude/xd/snag1, v36, no cache bump; sheet out/snag1_sbs.jpg = Dolphin sn9 | port new | port old by sequence clock): THE FORMING SHOT. MEASURED: the "flying panels" are the Snag Machine glove's own finger plates - Dolphin draws the arm through the burst (open glove, palm ring to the lens, plates spread round the ball, washed white), then the fingers close over the ball; record #2 is only the burst (6 additive glow / ring / ray parts + 3 glow spheres) and bank x595 only smoke + streaks. No ball is in the hand before the burst. Xd40Bfx 8b. (XDSNAGFX1=0 = before): the thrower is no longer hidden in the burst; the hand ball waits for the first non-riding model record. STILL DIFFERENT: the ball sits right of the fingers (Dolphin: on the palm ring, centred), the fingers stay curled (Dolphin: spread), no white wash on the arm, Dolphin's shot closer; the 0x3A doubled ear and Reverse Mode (item 2: no Dolphin state yet) not done. Test tests/xd_snagfx1_test.lua.

## Round 37 XD BATTLE-FX (2026-12-22): the Shadow spot scene, the aura's particles, the snag throw, against Dolphin (cacheVersion 28, no bump)

<!-- xd37b -->
DOLPHIN (kit scratch_claude/xd/bfx1, NOTES in this section): a REAL Shadow battle with no playthrough - an [OnFrame] patch in the kit's own GameSettings/GXXE01.ini, `0x801C7F50 = 0x3B4000E0` (li r26, 224 inside the battle start 0x801C7F40), turns the opening's sim battle (xd11 state s4 -> new game -> the opening, re-based through Movie > Start Recording) into battle 224 (NAPS, Shadow TEDDIURSA, KRANE's snag tutorial; 0x3B400191 = battle 401, XD001 Shadow LUGIA). `0x804798B9 = 2` = save block 2 + 0x959, the byte 0x80226148 reads for the reaction model (0x42 pkx_rinto_1102 / 1 -> 0x43): it is 0 this early, the game then draws no look. `0x8047954C = 0x00040005` = 5 POKe BALLs (the BALLS pocket = bag + 0x124, bag = party + 0x498). Frames (60 fps dumps): b224i (the spot), sn9 (the snag: ITEM, POKe BALL, target), l401a (XD001), mvA (the sim's EARTHQUAKE / SLUDGE BOMB / DRAGON DANCE / DRAGON CLAW, HP locked by patch). Sheets: out/spot_sbs_v1.png, out/xd001_sbs_v1.png, out/moves_sbs_v1.png, out/sn9_detail.png vs out/sg2_port.png.
THE SPOT SCENE (USER: "he's putting his hand out"): FROM CODE (0x80226148): the reaction model plays the kind-4 sequence 0xA0 (wzx_dark_pokemon_look) whose head motion word is 6 - pkx_rinto_1102 row 6 = clip 64 (85 frames, the AURA READER visor; the sequence's 85-frame fov-30 camera on the model); the port played no row: the model's idle fell back to clip 63 = row 7 = the SNAG THROW (the hand out). Then 0x80205C9C phase 1 starts event 0x3A (wzx_dark_pokemon_battle: dark colour lists + bank x145 at 6 joints) on the POKeMON, the line goes over it, phase 2 waits it out, then the model is freed and the HUD comes back - the port skipped 0x3A. Xd22Spot (`-- xd37b`): row 6 played (length = clip / 30), events look -> shadowaura(start: 0x3A) -> line -> shadowaura(end: waits, cap 6 s), HUD off throughout. Matches Dolphin by eye (camera, pose, visor; XD001 too: pkx_darklugia).
THE AURA (USER: "use the proper aura effect"): the aura sequences (0x25 wzx_dark_pokemon, 0xD9 send-out, 0x3A, 0x87 wzx_hyper_pokemon / x286) are bank x145 generator 0 at joints 2 / 1 / 6 / 7 / 12 / 13. New src/xd/Xd37Tex.lua (one line in Xd18Battle.bank): 3.2 banks' texture rows of KIND 2 (an animated list: u32 n + n offsets to texture headers - x145's purple FLAME is 15 frames of 96 x 96 I8) and format code 0x40 (I4) were never imported: 328 of the disc's 2,525 bank textures were blank (kind 3 = 238 HSD 'rp' objects still not drawn). Xd18Ptcl (`-- xd37b`): billboard colour bytes 0x80 = 1.0 (x 2; round 18 had 0xFF); +0x38 / +0x3C used only when they point inside the bank (x145's flames hold 0x93F94008 there: drawn as white-edged squares); the environment's alpha 0 (alpha = texel x billboard); the +0x48 blend word (0x0400 additive x1,822, 0x0800 x1,153 = the dark smoke, drawn alpha-blended; RECONSTRUCTED: the 3.2 draw's GX blend call not traced; subtract tried: green). New src/xd/Xd37Fx.lua (one line in Xd17Battle.install): FROM CODE the particle record start (0x801DAD20..) scales the generator by 0x801D42C4 = the battler's SIZE CLASS (0.5 / 0.75 / 1 / 1.333 / 2 / 3.25, cam36 evo34) - the port used Colosseum's Place2 table (absent in XD: scale 1).
THE SNAG (USER: "michael doesnt play the right animation and the ball doesnt shake dissapears"): wzx_snatch_attack_* heads carry motion 7: Xd37Fx puts the reaction model in the trainer's place for the throw step and plays row 7 = clip 63 (charge, throw, the hand out), the sequence's joints on it; the land / shake / miss steps' WORLD-placed shots (head flag 4, aimed at the game's world origin) are moved onto the POKeMON (one line in Xd17Battle.target) - the ball now shows and shakes; after a miss the POKe OUT step shows the POKeMON again (it stayed hidden).
STILL DIFFERENT (ranked, by eye): (1) the dark smoke rows (x145 rows 5 / 7) still too tall / dark beside TEDDIURSA vs Dolphin's flame wisps; XD001's flames fainter than Dolphin's; (2) the 0x3A shot: Dolphin is closer, the POKeMON left of centre with the trainer close behind - the port's framing is RECONSTRUCTED (0x80238EF8 is the HUD windows, not a camera; the game's camera state after the look not read); (3) the battle stage looks turned against the battlers (Dolphin shows the HQ lab building where the port shows trees: battle stage placement, reported to the coordinator / XD OPENING); (4) SLUDGE BOMB's impact is a dark smoky cloud in Dolphin, an additive burst in the port; EARTHQUAKE's embers missing; the attacker shots differ (procedural camera); (5) the snag's flight: Dolphin follows the ball with streaks, the port cuts to the wide shot ~3 s into the throw; the tutorial catch in Dolphin succeeded at once (the port rolled a miss); (6) the line window's size / place (0x53) - not checked. Not done this round: Reverse Mode in Dolphin, a field / summary aura compare, the move sample beyond the sim's four, Colosseum compare (no shared code touched).
Tests: tests/xd_round37_battlefx_test.lua (25 checks); xd_round22_story_test updated to the game's order (tagged xd37b). HARNESS (kit only): tour37.lua steps r37spot / r37snag / r37mv.

## Round 35 XD-EVO-DOLPHIN r2 (2026-12-22): cache 27, battle layout, the evolution hang, XD's move-learn / YES / NO

<!-- xd35 -->
CACHE 27 (coordinator-approved): src/xd/init.lua 26 -> 27 - xd_battle4.lua pkx.models[].size (the .pkx size classes) + colosseum_cam36.lua evo34 (Xd34EvoCam). Published scratch_claude/xd/shared_xd27 (READY.txt), imported in kit xd/evodol1 under IMPORT_LOCK (released).
BATTLE SIDE EFFECT: Colosseum's battle layout (battle/fx/Layout4) now reads the real size classes in XD battles; XD's own layout code (0x801A2C..) has its OWN table - Layout4.XD (spacing 0.875 / 1 / 1.4 / 1.8 / 2.4 by the biggest class, r2 - 0x5BA0 .. - 0x5B90; the singles trainer 12.5 s behind (r2 - 0x5B7C), no stage scale) for app.xd17; the port's wide battle camera (Xd17Battle.target, the intro sweep) scales with the spacing (the game's idle camera is not ported). Filmed: the battle sim (SALAMENCE class 1 -> 1.4: METAGROSS / trainers out to the arena's ring, as Dolphin's idle shots), WAILMER, STEELIX (class 2 -> 1.8). The port runs XD battles as singles only (XdBattle double = false): no doubles to film.
THE EVOLUTION HANG (XD-STORY, story 900, battle 395): the new move after the evolution ran Colosseum's Evo30.forgetChain (Colosseum's ids after the first line, "move 173", and a picker the story harness never answered). Now src/xd/Xd35Learn (XD's 50026 .. 50030, XD move names, every branch ends in done) + Xd30Evo's timeline moved into the scene's update (it froze when a frame was not drawn) + a watchdog (post-run 45 s -> the line, close fade 3 s -> the close, pre 10 s -> the run). Reproduced and fixed from ckpt_r24_story900 (kit evodol1 r35story: done(2) fires). Harnesses: the picker (app.screen.evo30Pick) needs return / escape.
USER BUGS (move names, YES / NO art, the replace screen): every field YES / NO is XD's window 0x35 (src/xd/Xd35Choice via one line in Xd24Msg.installEvents; Dolphin frames/l3 f221: the same place and art); the move-replace screen = XD's summary MOVES page in a learn mode (Dolphin frames/l4: five rows + NEW, A SET / B CANCEL, the DESCRIPTION box with POWER / ACCURACY and message 10500 + move, the type chart) drawn through Xd11Summary (one line) by Xd35Learn.movesPage. NOT YET: the summary itself is round 11's RECONSTRUCTED layout (the coordinator's next request: port the XD summary from the disc, every page); the chart's type names use the common table's 3001 .. 3017 by a mapping (the type rows' name field is not a message id as imported).
EVOLUTION SCENE r2: the field fades to black 30 frames + 124 black before the scene (Dolphin f34-188); a stopped run holds the white 70 frames; 0x3D1 starts 30 frames after 0x3D0 ENDS (Dolphin's audio dump: frames 0-200 / 232-); the new POKeMON's cry at the end sequence's end (the 126-frame wait); role-1 scenes have their root replaced by the placement (Place2's rule; the rays' offset remains - not the cause). Dolphin audio: [DSP] DumpAudio in the kit's own Dolphin.ini (audio/evo_dsp.wav, out/evo_audio.png). Sheets: out/r35evo_sbs.png. Tests: xd_round35_learn_test (17), xd_round34_evo_test (36: + the no-draw completion and the watchdog), colosseum_fx4 / round55 (Layout4) green.

## Round 34 XD-EVO-DOLPHIN (2026-12-22): the evolution scene against the real game (cacheVersion 26, no bump; 2 import fixes wait for the next re-import)

<!-- xd34 -->
THE DOLPHIN REFERENCE (kit scratch_claude/xd/evodol1, NOTES.txt): the xd11 state t8_end (Dolphin 2609b, one LZ4 block) decompressed in Python, MEM1 found by GXXE01 + 0xC2339F3D, the party at 0x80479230 (0xC4 records: species +0x00, level +0x11, EXP +0x20 u32, nickname +0x4E / +0x64), the bag's first pocket right after it (0x804796C8); the lead poked to TEDDIURSA Lv 29 / 26999 EXP + RARE CANDY x5 (a literal-only LZ4 state), Movie > Start Recording for a position-0 state, scripted dtm segments (S, ITEMS, A, USE, A -> Lv 30 -> the evolution), frame dumps at 60 a second: frames/evo_full2 (the run, the end, the line, the close) and frames/evo_cancel (B at run frame ~304). Side by side: out/r34evo_sbs.png (Dolphin left, the port right, 17 moments).
FIXED in Xd30Evo (one tagged line each in Evo30.hookField, Xd17Import, XdBattleImport; new src/xd/Xd34EvoCam.lua): the fades' COLOURS (0x801A7AA4: bit 1 set = black - xd32 had it the other way: from black at the start, to white / 1 s white / from white round the swap, to black at the close); line 50201 shown whole at the run's first frame and held (no A) through the run, the white and the end sequence (B still stops: Evo30's key line), dropped when the end sequence ends (stopped: in the white); the end sequence lasts its CAMERA (169 frames x 2 ticks: the box goes at f1190 in both); 126 frames (MEASURED) between the end sequence and 50202, none before 50203 (the stop sequence with the POKeMON's motion row ends at +332 vs the game's +343); 50202's fanfare codes 0x5D / 0x5E printed "......"; the fade covers the box (events:draw wrapped); the camera's SIZE-CLASS scale (0x801D42C4: r2 floats by class -2..3 = 0.5 / 0.75 / 1 / 1.333 / 2 / 3.25) and the box factor (r2 - 0x5A20 = 0.5, now read) - Xd34EvoCam reads them from start.dol through the `lfs` instructions themselves into colosseum_cam36.lua `evo34`; the size class itself from the .pkx header +0x14 (0x801D843C) - XdBattleImport wrote 0 for every model; the battler of the sequences = the POKeMON (archive, model, clip: role-1 records at its row's joint, records timed by its motion row - the end sequence's sphere now round the body); XD's particle banks (Xd17Battle.install) hooked without a battle first; an ended sequence lets go of the room / POKeMON colours (the room comes back after wzx_evolution_end, as in Dolphin).
NEEDS A RE-IMPORT (coordinator): evo34 and the size classes reach the cache only on the next import (cache 26 has neither: TEDDIURSA keeps scale 1 until then - verified in the kit with a patched cache, HARNESS AID). The size class also feeds Colosseum's battle code paths that read `pkx.models[a].size` when XD data runs through them (BattleApp's a.info) - correct data, but XD battles may frame / scale differently after the re-import.
PURIFICATION: by code the purification functions 0x800A54AC / 0x800A5994 call the same scene entry 0x80149CF0 (bl at 0x800A55C8 / 0x800A5C28) as the battle's 0x80208EF8; filmed in the port (r34pur: XD-STORY's queuePurified -> M.tick) - the same XD scene (held line, fades, timing). No Dolphin state of a purification to compare.
STILL DIFFERENT (seen in the sheet): the rays model (wzx_evolution_start #1) converges left of / below the POKeMON (Dolphin: right behind its body); the particles' look (the run's sparkle sphere, the rising streaks, cancel_a's purple trails - Xd18's 3.2 generators vs the game); after the end sequence the game cuts to another camera (likely the scene DAT's own: not read) - the port holds the sequence camera's last frame (URSARING sits higher); the field's own fade to black before the scene (~25 frames + ~124 black) is not drawn; B-cancel's white is held ~70 frames in the game (60 here); no sound comparison (Dolphin ran with no audio). Tests: tests/xd_round34_evo_test.lua (31), xd_round30_menus_test (67, three xd32 / xd33 checks updated to the colours).

## Round 33 XD-MENUS (2026-12-22): the evolution's centre, the end model's clip, the close fade (cacheVersion 26, no bump)

<!-- xd33 -->
Xd30Evo: the sequence camera placed at the POKeMON's box centre for heads with flag 0x4000 (Colosseum's BattleCam36.shot rule, K = 0.5 RECONSTRUCTED for XD) - the POKeMON now sits on the rays' origin; M.idle keeps the idle row's clip or takes clip 1 (URSARING was never T-posed: its idle clip 1 swings the arms out - three frames of the same run show arms down / bent / out; test added); the close fade to white (flags 3, 0.5 s) drawn by holding XD-STORY's scene.close for 30 frames (Xd30Evo.CLOSE_FADE = false = their timing). NOT done: the size-class camera scale (XD's K table not read: TEDDIURSA stays small at frame 120), the Dolphin reference (needs Dolphin's memory view through the GUI on an xd11 state to find the party record and a won battle - not possible in this session's budget; next agent: kit xd11 dol/ states + its own user folder). Tests: xd_round30_menus_test 67 checks.

## Round 32 XD-MENUS (2026-12-22): the evolution's fades, cameras, paths and line timing (cacheVersion 26, no bump)

<!-- xd32 -->
Xd30Evo: the screen fades decoded and drawn (from white at the run's start; to black 0.5 s + 1 s at its end; the swap in the black; from black with wzx_evolution_end / _cancel_*), the sequences' own cameras (cam36), the scale paths (the old POKeMON shrinks, the new grows in), the line (50202 / 50203) only after the end / stop sequence (a wrapper of Xd25Evo's scene.finish in Xd30Evo - XD-STORY told; Xd30Evo.POST = false restores their timing), the idle clip's fallback. Sheet: kit xd24m out/r32evo_sheet.png. NOT done: the Dolphin reference (no XD state near an evolution; the plan: a Gecko code from the kit's own Dolphin user folder writing the lead's species / EXP in the party record, then a won battle by movie), the close fade to white, the POKeMON's size against the sequence camera (unscaled: small for TEDDIURSA), URSARING's idle pose (clip 1 of its .pkx, arms out - to check against Dolphin). Tests: xd_round30_menus_test 62 checks.

## Round 31 XD-MENUS (2026-12-22): the evolution's own sequences (cacheVersion 26, no bump)

<!-- xd31 -->
The evolution scene now plays XD's wzx_evolution_start / _end / _cancel_a.._c (battle-sequence events 0x4A / 0x5E / 0x5B..0x5D, FORMATS "xd31") from the cache through battle/fx/SeqPlayer1 in the evolution room (src/xd/Xd30Evo.lua): the light rays, the ground rings, the particles, the silhouette (the target-2 colour, Tint4), the sequences' sounds; round 25's white pulses only as the fallback. Shots: kit xd24m out/r31evo_sheet.png (HARNESS AID: TEDDIURSA set to Lv 30; B-cancel at frame ~300). NOT done: a Dolphin reference (no XD savestate near an evolution; making one = playing the disc to a member one level from evolving), the fades' colours, the scene DAT's camera, the scale path (#10), the end sequence before 50202 (XD-STORY's flow). Tests: xd_round30_menus_test (54 checks, + 3 xd31).

## Round 30 XD-MENUS (2026-12-22): the mart from its windows, the level-up lead closed, the PC's gender mark (cacheVersion 26, no bump)

<!-- xd20 (r30 menus) -->
| Piece | File | What it does |
|---|---|---|
| mart windows | `src/xd/Xd30Mart.lua`, Xd20MenuMart (`-- xd20 (r30 menus)` x 4: key, draw, say, buy) | the BUY side from start.dol's own windows (FORMATS "Round 30 (XD-MENUS)"): the choice window 0x59 (BUY / SELL / QUIT, N 4 frame at 70, 60, capsule + cursor 0x7D), the lines in window 0x33 (style 2) with the page arrow, the list 0x3C (the frame / money plate / held box / description pictures, the title, ten 30 px rows clipped, "$" + price, CANCEL, the capsule 0xC3 + chain 0xC2 on the cursor's row, the 7-a-frame slide, the blinking scroll arrows), the quantity box 0x3D (two digits, the arrows on the selected digit, the total), the YES / NO 0x35 at its spot. Round 20's measured layouts stay the fallback (`Xd30Mart.ON = false`, an old cache) and draw SELL (the bag) |
| mart rules | Xd30Mart (`maxBuy`, `dial`, `listMove`, `slideStep`, `blinkStep`, `menuBox`) | the list stops at its ends (no wrap), scrolls past the tenth row; the quantity = 0x800245FC's dial (left / right pick the digit, up / down with carry / borrow, the maximum -> 0 / 0 -> the maximum; starts at 1 on the ones digit; 0 cancels); the maximum = min(99, money / price) (<= 0 -> line 5); "how many" goes into the description box, not a talk; sounds 0x1A (a purchase), 0x13 (lines 5 / 6 / 8 / 11), 0x10 (a dial change) |
| PC gender | Xd20MenuPc (`-- xd20 (r30 menus)`) | 0x80's element 0x5C2 (154, 268): the member's mark next to the name (0x80058160) |
| the roll | Xd20Menu.ensure (`-- xd20 (r30 menus)`) | IVs / nature / gender rolled with love.math's generator (clock-seeded at boot) - LuaJIT's math.random restarts from one seed every run |
| EVOLUTION stage (USER request) | `src/xd/Xd30Evo.lua`, Xd25Evo.draw3d (`-- xd20 (r30 menus)`, one line; XD-STORY's rules untouched) | XD's own evolution room - menu floor 0x386 = evolution.fsys's scene DAT (the cache's room `evolution`) - drawn with the member standing in it, instead of round 25's dark fill + rounded box; the lines are window 0x52 (style 3) as already shown; the sequences 0x4A / 0x5E / 0x5B .. 0x5D (character entries of type 4) and the fades' colours are read as calls, not decoded (FORMATS) |
| world map text | Xd23Map (`Map:textVars`, `M.plainText`, `-- xd20 (r30 menus)`) | descriptions keep the player's name (54531 "wrecked by \1+.") |
| tests | `tests/xd_round30_menus_test.lua` (51 checks; `xd_round20_menus_test` runs round 20's mart flow with Xd30Mart.ON = false) | the maximum, the dial (carry / borrow / wrap / hold), the list moves, the slide / blink, the choice box, the error lines, the keys through a stub bag |

RECONSTRUCTED: the face of 0x3C / 0x3D (font 1: their text elements are 18 tall, the descriptions' own breaks need
24 px lines), the quantity cursor's start (the ONES digit: 0x8010EEAC's r5 -> 1), the choice window's font (font 0 -> the
"tall" branch). Shots at SPEED 1 (kit xd24m): `out/r30mart_sheet.png` (BEFORE r20 / AFTER r30: menu, list, quantity;
the tens digit; the confirm line + YES / NO; shop 15 scrolled and at its bottom - HARNESS AID: shop 15 opened directly),
`out/r30evo_sheet.png` (the evolution: round 25 vs round 30 at frames 5 / 120 / 450 / 560, the end line - HARNESS AID: TEDDIURSA set to Lv 30), `out/r30gender_sheet.png` (party / summary / PC before and after / the HP box). No Dolphin mart frame exists (xd11 /
xd12 hold battle / menu / title states only).

Closed / not done: the LEVEL-UP lead - common_rel's (message, index) table at 0x50800 is common_rel's message index (the
generic lookup walks it); no battle window holds a stat list (FORMATS) - XD's level-up is the message only, nothing to
draw. The EVOLUTION screen is XD-STORY's `Xd25Evo` (the scene 0x80235B4C: messages and sounds; the look is Colosseum's
Evo30 - no element window found for it). The mart's SELL screen (0x8002658C (3, ...): the bag in sell mode) and the
coupon / BATTLE CD flows (title kinds 1 .. 4, shops 0x10 .. 0x12) stay round 20's; the typing voice vs Dolphin audio
(not cheap: no Dolphin audio dump).

## Round 29 XD-MENUS (2026-12-22): the members' gender (cacheVersion 26, no bump)

<!-- xd20 (r29 menus) -->
* **The party's gender source - no cache field needed.** The game keeps no gender byte for a member: it derives it from
  the personality value (Gen 3 rule, the same the deck getter 0x8028BAE8 shortcuts for deck rows: female when
  (pid & 0xFF) < the species' ratio, the ratio at the species row +0x02: 255 none, 254 female, 0 male). The species ratio
  is already in the cache (xd_battle species rows `r`); what is missing is a PID, and the port's members are made by the
  port (snags, gifts, the starter), not read from a save. So: `Xd20Menu.ensure` now rolls the PID's low byte once per
  member and stores `mem.gender` ("m" / "f" / false); `Xd22Battle` puts it on the battle POKeMON (the HP box), the
  summary / party / PC read `m.gender` first (Xd11Summary.gender). RECONSTRUCTED: the roll (no PID). Nothing to add
  to "For the next cache bump" for this (a deck-born gift's own gender bits are already in v24+ deckTail).
* Not done this round (budget): the MART windows - followed 40.39 -> 0x80125BC4 -> 0x80126394 -> 0x80127614 (r4 =
  0x5960000.., 0x8011E954 / 0x80127D10 / 0x80126AF8: the menu-floor dispatcher; the floor table itself still to read);
  the level-up box / evolution scene (no new lead in FORMATS from XD-STORY yet; the common_rel (message, index) table
  at 0x50800 is the lead); the typing-voice restart rule vs Dolphin audio (needs a Dolphin audio dump).
* Tests: `xd_round28_menus_test` + 3 checks (the gender roll).

## Round 28 XD-MENUS (2026-12-22): USER BUG - the PC's picture is the live 3D model; the party panel's Cancel (cacheVersion 24, no bump)

<!-- xd20 (r28 menus) -->
USER (verbatim): "Summary and pc in xD gale of darkness only show an image instead of the 3d pokemon like it should".

| Piece | File | What it does |
|---|---|---|
| PC picture | Xd20MenuPc (`M.PIC`, `M.MODEL3D`, `-- xd20 (r28 menus)`) | the box screen's picture box (window 0x80's four 0x1D8 quarters: 0 .. 220 x 74 .. 250) now shows the selected member's live 3D model - the .pkx model, its idle clip, framed from its box - through the summary's viewer (`Xd11Summary.drawModel`); the 2D face only when no model loads. Box and party members alike |
| summary | `Xd11Summary.drawModel` | already the live model since round 13 (checked: EEVEE vs Dolphin xd12 u1 - same place / size); + a Shadow member's aura round it (Colosseum's Field20 rule). When the viewer cannot render (no model / a canvas error) the face is drawn: if the user still sees a face on the summary, that path failed on their device - `Xd11Summary.stats28` counts the model draws |
| party panel | `Xd27Pc.party` | the bottom plate's element 0x433: "Cancel" (15318; 0x8007E5AC -> 0x80080404, centred) |
| typing voice (cache v25+) | `Xd24Msg` (`voiceTable`, `voiceSound`, `speakerVoice`, `voiceTick`; the updateBox hook) | the talking NPC's row voice (rec.field.npcs[i].voice = (byte 0 >> 5) & 7) through xd_r24.lua's typing rows (0 none, 1 .. 5 -> 0x2C .. 0x30): the sound starts when characters type and stops when typing stops; voice 7 (most rows) / 0 / no speaker = silent. Played: M5_out row 5 (voice 3) -> 0x2E |
| gender | Xd24Story (`-- xd20 (r28 menus)`, one line), Xd22Battle (one line) | a deck row's gender bits ((+0x1E >> 1) & 3: 0 male, 1 female, else none) onto the battle POKeMON (`m.gender`), so the HP box draws it: the opening simulation's SALAMENCE is â™€ as in Dolphin c2; METAGROSS none. The player's own members still have no gender source (v25 adds none) - the species' ratio stays |
| kit | `run25.ps1` | appdata26 (fresh from shared_xd26: XD-STORY bumped v25 -> v26 while this round ran) |
| tests | `xd_round27_menus_test` (+2 checks) | the picture box, the Cancel element |

Shots (SPEED 1, kit xd24m): `out/r28pc_model_sheet.png` (BEFORE the face / AFTER the model; members 2 / 3; the action
window; the summary opened from the PC), `out/r28sum_vs_dol.png` (the summary's model next to Dolphin u1).

Checked, not done: the MART windows - native 40.39 (0x80063204) only hands the menu floor 0x3A4 to 0x80125BC4 and the
shop id to 0x8011E954 (a store at 0x80436F2C + 0x28 / 0x2C); the floor table and its windows are not followed yet
(round 20's mart / item list / quantity layouts stay). The left panel's 0x1D8 backdrop is a fixed picture of tex 6204
(not the wallpaper atlas): no per-box change. The level-up / evolution text: fight_common's 20006 "grew to", 20381 /
20382 "is evolving / evolved into" are reached through common_rel's (message, index) pairs (0x50800: 20006 <-> 5221;
0x50930: 20382 <-> 5259); no `li` of either number in start.dol / common_rel - the caller goes through that table (next).
No Dolphin PC / mart frames (the Dolphin kits have no state near a PC; a movie there is its own job).

## Round 27 XD-MENUS (2026-12-22): the PC box screen from its windows, the doubles HP boxes, the 0x7C "NEW" marks (cacheVersion 24, no bump)

<!-- xd20 (r27 menus) -->
| Piece | File | What it does |
|---|---|---|
| PC box grid | `src/xd/Xd27Pc.lua` (`box`), Xd20MenuPc (`-- xd20 (r27 menus)`) | window 0x82 from its elements: the title bar 0x1C7 / 0x1C8 with the L / R buttons 0x1CB / 0x1CC and the name field 0x1C4 / 0x1C3 ("BOX n" in its text element 329, 49), the 30 cells 0x325 (233 + 64 c, 79 + 64 r) - each cell IS a 64 x 64 wallpaper tile of texture 6242 (8 tiles; box k = tile k, RECONSTRUCTED order), the members' faces in the cells, the cursor ring |
| PC main window | `Xd27Pc.main` | window 0x80's pictures (58 elements: the bottom bar 0x1C9 / 0x1CA, the left panel, the title picture 0x1E4 "POKeMON Storage", the info frame, the mark pictures (the "off" set), the face backdrop 0x1D8, the button icon 0x2B6); f & 1 elements (start hidden) and the marks' "on" set left out; the old "BOX n" title text dropped (the name is in 0x82's field) |
| PC party panel | `Xd27Pc.party` | window 0x84: the frame 0x1D2 / 0x1D3 / 0x1D4, the title plates 0x1CF + "Party POKeMON", six rings of four mirrored 0x1D5 quarters (78 x 78), the faces in them |
| doubles HP boxes | `Xd26Hud` (`BASE`, `KIND`, `DOUBLES`) | two actives a side -> 0x37 / 0x40 (11, 111) and 0x38 / 0x41 (395, 111), balls 0x43 / 0x45 (y 172); a box window's elements keyed by chain place as 0x37's / 0x38's ids |
| 0x7C marks | `Xd24Battle.markShown` | the "NEW" tag (part 0x7C's picture) over a Shadow POKeMON's normal moves in slots 2 .. 4 while the Shadow record's bit (slot - 1) is clear (0x8001E294 / 0x8014B234; what sets the bits not read: `m.markBits`) |
| tests | `tests/xd_round27_menus_test.lua` (19 checks); `xd_round26_menus_test` updated (keying) | the cells / rings / text elements, the wallpaper tiles, the doubles keying, the marks |

Shots at SPEED 1 (kit xd24m): `out/r27pc_sheet.png` (BEFORE r26 measured grid / party panel vs AFTER r27; BOX 2's tile;
after a Deposit), `out/r27hud_sheet.png` (STAGED - display-only, the port has no doubles battles - the doubles layout;
a staged Shadow SALAMENCE: the purple panel and the NEW marks; no marks when not Shadow). No Dolphin PC / doubles frame
exists in the kits; capturing one needs a Dolphin movie to a PC (not cheap: left for a Dolphin round).

Not done (gaps): the MART screens and the PC item list / quantity box from their windows (round 20's layouts stay;
the mart's windows not identified yet - native 40.39 0x80063204 is the entry); the foe box's red-ball mark 0xF6
(0x80157B5C(0, 0xE, 0): two 0x801CEFB4 checks, 0x80157774, then 0x80157728(0) for id 0xE - meaning not settled, kept
off); the HP easing READ (window data +0 start, +2 frames, +4 frame: shown = start + (target - start) x +4 / +2, at
least 1 while the target is > 0) but its duration's writer not found - the port's own easing stays; the damage flash
(colour 0x64646400 / 0x00800000 swap while +6) not ported; 0x80's bottom-plate text (346, 419; 0x8007E5AC) and the
left panel's face backdrop tile per box.

## Round 26 XD-MENUS (2026-12-22): the battle's HP boxes, party ball rows and turn box from their windows (cacheVersion 24, no bump)

<!-- xd20 (r26 menus) -->
The top of the battle screen is now start.dol's own windows (FORMATS "Round 26 (XD-MENUS)"), replacing round 12's
measured boxes (kept as the fallback for doubles / a missing table). Kit xd/xd24m, appdata refreshed to shared_xd24
(XD-STORY's v24 landed during the round); `run25.ps1` now insists on 24.

| Piece | File | What it does |
|---|---|---|
| HP boxes | `src/xd/Xd26Hud.lua`, XdBattleHud (`-- xd20 (r26 menus)`, one line) | windows 0x37 (player, 24, 46) / 0x38 (foe, 382, 46, mirrored) from their elements: the grey / purple (Shadow) panel, the face in the element's circle, the name + gender (+4 after the name), the "Lv" picture 0x95 + the level right-aligned, the HP frame 0x96 + fill (green / yellow <= 50 % / red <= 20 %, ceil(hp w / max), parts 0x90 / 0x9F / 0xA0), the HP numbers under the bar for BOTH sides (right to 24, "/" at 32, the maximum right-aligned), the status badge (0x7E .. 0x85: PSN / SLP / PAR / BRN / FRZ / FNT); the player's strip row with the EXP bar (part 0x92) or the Shadow gauge's five segments (0x93 / 0x91) |
| ball rows | Xd26Hud.balls | 0x42's six (36 + 15 k, 39) and 0x44's (515 + 15 k, 39): parts 0x8C ring / 0x8D red / 0x8E white / 0x8F dark |
| turn box | Xd26Hud.turn | 0xB5: the picture 0x236 ("Turn" + the well) at (258, 57) and the number at (339 + 8, 64) (+ 0 for two digits) |
| tests | `tests/xd_round26_menus_test.lua` (24 checks) | the fills / thresholds, EXP / gauge, variants, balls, status parts, the element wiring, the numbers' offsets |

RECONSTRUCTED: the battle face (not in the cache: font 1 / 0 scaled, MEASURED on c2), the ball states from the party
(1 healthy, 2 a status, 3 fainted, 0 empty), the strip hidden for the battle kinds without EXP (0x0F / 0x0E the
opening simulation - Dolphin c1 .. c4 show none - 0x0D, 6, 7; byte +0x16 not read from the battle code), the gender
colours (â™€ measured on c2).

Shots at SPEED 1 (kit xd24m): `out/r26hud_sheet.png` (BEFORE r25 / AFTER r26 live; the port STAGED to c2's numbers -
display-only 78 / 155 PSN, 50 / 140, turn 2 - next to Dolphin c2; 20 / 155 red), `out/r26hud_zoom.png` (c2 over the
staged port). Ink within 0.5 - 1.5 px of c2 (FORMATS).

Not done (gaps): the gender of the player's members (an import / model field, above); the 0xF6 red-ball mark (flag
0xE of 0x80157B5C not read); the damage flash / HP easing (window data +0 .. +6) - the port's own `shown` easing is
used; the blink outlines 0xEE / 0xEF; doubles (0x40 / 0x41 / 0x43 / 0x45 / 0x69 / 0x6A) - round 12's boxes stay
there; the typing voice (the table above). The PC box grid and the mart screens are FOUND, not drawn yet: window
0x82 (group 1, 42 elements) = the box: the panel 0x1C6 (222, 93, 418 x 311), the name bar 0x1C7 / 0x1C8 (266 .. 562,
35, 44 tall) with the arrows 0x1C3 (307 / 516, 42) round 0x1C4, and 30 cells 0x325 (64 x 64) at (233 + 64 c, 79 + 64 r),
6 x 5; window 0x84 (38 elements, callback 0x8007E5AC; 24 x part 0x1D5) and 0x80 (58 elements: parts 0x1B9 .. 0x1E8,
0x2B6) are the PC's / mart's other screens to read next (0x85 / 0x88 / 0x86: N4-framed menus, callbacks 0x80068344 /
0x80057008).

## Round 25 XD-MENUS (2026-12-22): the talk box checked, the move names' face, B as A, 0x52's fade out, the lines N 3 / N 8 (cacheVersion 23, no bump)

<!-- xd20 (r25 menus) -->
Kit xd/xd24m (reused: `app/tour25m.lua`, `run25.ps1`, `suite.ps1`, `tools/sheet25.py` / `sheet25talk.py`, notes
`out/notes25m.txt`). Every r25 film uses a SYNCED capture (the state set, 3 draws, the capture's callback awaited
before the state changes): round 24's swapped battle labels came from the tour flipping the flag in the same update
as the capture call, so the next draw (the one captured) already showed the other state.

| Piece | File | What it does |
|---|---|---|
| the talk box's x (checked, no change) | - | r24talk_sheet's "after" box sits at 22 .. 618 in every after frame (typing, page 2, the arrow): the sheet's 2 x 2 layout made the top right one look shifted. It is start.dol's N 5 frame round window 0x52's element (53, 303, 535 x 121) - the same code that put the battle line within a pixel of Dolphin. The Dolphin XD frames on hand (xd12 v3 / s1 / y3: SAVE, memory card) are window 0x33 / 0x2A (style 2 / 6, an N 4-like frame from explicit elements at 27 .. 613 x 290 .. 440), not 0x52; their text (52, 305) sits within a pixel of the port's talk text. No Dolphin field talk frame exists in the kits. |
| move names | `src/xd/Xd24Battle.lua` (`NAME_FACE`, `fitScale`, `nameScale`, `-- xd20 (r25 menus)`) | the names drawn in a MEASURED face: font 1 at 0.74 x 1.18 from the element + (3, -2) (Dolphin xd12 c2: the four names' ink within 1 - 3 px, EARTHQUAKE 106 vs 107 wide, 11 tall); the game's own face (message 0x4277, code 0x37, 0x8001C868) is a narrow font the cache does not hold; `MOVE_FIT` (140) still fits anything wider (no disc name is: the widest, DRAGONBREATH, is 135 in the face) |
| B as A | `Xd24Msg.installEvents` (`B_AS_A`) | escape / backspace / X and the pad's B press A on a talk page (0x801092B0: the pressed bits 0x30 = A or B answer a 0x02 / 0x03 wait); a YES / NO or the map keep their own B |
| 0x52's fade out | `Xd24Msg.installEvents` / `fadeOut` | a closed box keeps its last page up and fades in 7 frames (0x17B) unless another box opens or a YES / NO keeps the page |
| N 3 / N 8 | `Xd24Msg.drawShape` / `linePoints` | N 3 = a line (x, y) -> (x + w, y + h); N 8 = the element's rectangle as a closed strip; width 6 (one pixel), coloured by the part's u / v / w; parts 0x13E / 0x157 (no window chain the port opens uses them) |
| tests | `tests/xd_round25_menus_test.lua` (29 checks) | the fit / face / defaults, Xd24Battle.draw through stubs (the names' scales and places, the r24 fallback, push / pop), the lines, the fade out, B as A |

Shots at SPEED 1 (kit xd24m): `out/r25battle_sheet.png` (BEFORE r22 / AFTER r25, correctly labelled: commands, moves,
the line; the r25 move window next to Dolphin c2), `out/r25moves_fit_zoom.png` (r24 font 1 / MOVE_FIT alone / a font 0
probe / the r25 face / Dolphin c2 / the widest disc names without and with the face), `out/r25talk_sheet.png` (B turns
a page; the close fade at frames 1 / 3 / 5 / 7 = alpha 0.86 / 0.57 / 0.28 / 0 measured; for this film the message
clock counted draws - the loaded machine draws slower than 60 Hz).

Still open (gaps): the typing VOICE (the speaker row's byte 0 >> 5 is not in the port's NPC rows: an import change);
the 0x7C marks (callback 0x8001CA24 read: elements 0x10B / 0x10D / 0x10C / 0x10E -> slots 0 / 1 / 2 / 3, shown unless
0x8001E294 returns 0: slot 0 always -1 = shown; otherwise for a POKeMON passing 0x8014AEB8 the move in the slot -
not 0 and not a Shadow move 0x164 .. 0x176 - asks 0x8014B234(.., slot - 1); what the mark means is not settled, so they
stay hidden); the PC box grid and the mart screens from their windows; the level-up box / stat window and the
evolution scene (their drawing code still not found).

## Round 24 XD-MENUS (2026-12-22): the message renderer from start.dol, the kind-2 shapes, the battle's command / move windows from their elements (cacheVersion 23, no bump)

The talk box and the battle line now follow start.dol's own message code (FORMATS "Round 24 (XD-MENUS)"); round
22's box was MEASURED from one Dolphin frame, round 7's talk box was RECONSTRUCTED. No import change (cache 23).

| Piece | File | What it does |
|---|---|---|
| message renderer | `src/xd/Xd24Msg.lua` | the system windows' callback 0x80116BD4 + the shape 0x80063D2C read: TALK = window 0x52 (origin 53, 299; the N 5 frame of parts 0xB0..0xB3 round 53, 297, 535 x 121), BATTLE LINE = window 0x53 (the frame round the WHOLE message's measure 0x80107554: w = widest - 1, h = (lines - 1) x 33 + 23; origin 53, 438 - h); font 0 with the renderer's space rule (cell / 2 = 11: a GameUi instance without the XD gate); lines 33 apart; no wrap (the disc's own breaks; a safety wrap only past 535 for the port's own battle lines); the page arrow = part 0xBA at pen + (2, 8 + trunc(4 cos(pi c / 25))); 0x52's 10-frame fade in |
| typing (field) | `Xd24Msg.installEvents` (Xd7Ui `-- xd20 (r24 menus)` x 2) | one character a 60 Hz frame, three while A / B is HELD; a press while a page types does nothing (0x801092B0: a press only answers the 0x02 / 0x03 waits); the next page plays sound 0x11 |
| battle line | Xd22MsgBox.draw (`-- xd20 (r24 menus)`) | hands the line to Xd24Msg.drawBattle (round 22's measured box stays the fallback) |
| kind-2 shapes, kind-3 backdrops | Xd21Win.draw (`-- xd20 (r24 menus)`), `Xd24Msg.drawShape` / `drawBackdrop` | N 5 (the message frame), N 4 (the window frame 0x64..0x69 as a 9-slice), N 1 (black 0xC0 quad + white outline), N 2 (a quad in the part's u / v / w colour), N 0 (a triangle) drawn wherever a window holds them; kind-3 parts (0x30 sets by file id: 8710 uv_hanyou_bg_00, 8125 pda_add_func_00, 8276 pda_switch_00) when the caller asks (`opts.backdrops`) |
| SAVE backdrop | Xd12Menu (`M.SAVE_BACKDROP`, `-- xd20 (r24 menus)`) | window 0x64's first element, part 0x3F2 = the set uv_hanyou_bg_00, drawn behind the plates |
| battle windows | `src/xd/Xd24Battle.lua`, XdBattleHud (`-- xd20 (r24 menus)`, one line) | the command window 0x3A and the move window 0x39 drawn from their own elements (frames 0xC8..0xCB, tab 0xC4 / 0xC5, the capsule N 7 only on the cursor's row (callbacks 0x8001CAC8 / 0x8001C868), the chevron cursor chain 0xC2, labels at their elements, PP / Move Type / the type picture in 0x39's right panel); replaces round 12's measured rectangles |
| tests | `tests/xd_round24_menus_test.lua` (55 checks) | invented data: the N 5 / N 4 pieces, origins, the measure, the arrow / typing / fade, the battle pages, the events hooks, the kind-3 lookup, the battle windows' rows, Xd21Win's shape dispatch |

Shots at SPEED 1 (kit xd24m): `out/r24talk_sheet.png` (before / after: typing, the arrow, page 2); the battle
(the same SALAMENCE vs METAGROSS battle as Dolphin kit xd12 c1 / c2 / c3): `shots/r24battle3_r24battle3_turn*.png`
("SALAMENCE used EARTHQUAKE!": the line's frame within 2 px of Dolphin c3). NOTE: in the battle shots the flag
toggles landed one capture late on the loaded machine (the driver's waits ran without draws), so the files named
`*_before` show the r24 windows and `*_after` round 22's: r24 = `shots/r24battle3_r24battle3_cmd_before.png`,
`..._moves_before.png`, `..._line06_before.png`; `out/r24battle_sheet.png`'s top two rows and
`out/r24battle_before_sheet.png`'s columns carry that swap (the sheet's third row, the turn line, is right). The
move names were drawn too wide there (font 0 width: "DRAGON DANCE" ran into PP); since then they fit the name's
element (`Xd24Battle.MOVE_FIT`, RECONSTRUCTED) - not re-filmed.

Suite: every XD test passes; two COLOSSEUM+ terrain checks fail (`colosseum_plus5` "full detail", `colosseum_road4`
"terrain parts") - another agent's in-progress terrain work, no XD code involved.

Not done this round (gaps): the typing VOICE (sounds 0x2C..0x30 by the speaker character's byte 0 >> 5: the port's
NPC rows do not carry that byte); 0x52's fade OUT (the box goes at once); B as A on a talk page (the port's B still
closes a talk); the shapes N 3 / N 8 (lines); the PC box grid and the mart screens from their windows (0x80 / 0x84 /
0x88, the mart floor 0x3A4 - still round 20's layouts); the level-up box / stat window and the evolution scene
(neither is an element window - 0x60 / 0xEC are the summary's - and their drawing code was not found this round); the
0x7C marks of the move window (callback 0x8001CA24 not read); the other kind-3 backdrops (the P*DA keeps round 7's
sets; the rest belong to windows the port does not open). The SAVE backdrop is drawn from data but was not filmed
(the G: drive dropped out mid-round, taking Git Bash with it).

## Round 23 (2026-12-22): the sky always behind, never black, clean under NEXT-GEN (shared runtime: XD, Colosseum, COLOSSEUM+)

User bugs: "when adjusting the camera ... the skybox will go black or will sit in front of some 3D models in the foreground (the
boat during battles, the starting lab outside)" and "skyboxes also look weird with the next gen mode turned on". Cache 22 (no import).

| Cause (played at SPEED 1, kit xd/xd23) | Fix |
|---|---|
| BLACK: models/SkyFar moved every far plane to a fixed 16,000; XD's ship-deck stage (D3_ship_deck_bf, battle 330) has its sky farther out - its far side was clipped and the black clear colour showed as a wedge in the sky (a far plane of 400,000 showed it whole) | `src/colosseum/models/Sky23.lua` farFor: far = max(16,000, the model header's full bounds diagonal + 2,000) for the battle stage (SkyFar.attachBattle) and the field room (SkyFar.field) - `-- xd23 sky` lines in SkyFar |
| IN FRONT: translucent parts sort back to front by their centroid; a panorama / sky ring round the room (M5_out's mountains) has its centroid in the middle, so it sorted NEAR and was drawn over the tree cards beyond it (they write no depth) | CmdlMesh: every part's sampled centre / reach / nearest vertex (Sky23.measure); a SHELL round the eye (Sky23.isSky) is the sky: drawn first of the translucent parts (the game's DObj order: backdrop first) |
| NEXT-GEN: the sky part was shaded as a surface: per-pixel light, fog at its distance, surface maps, SSR / SSAO over it (streaks, a dark band), TAA without its motion | GfxSurface (`-- xd23 sky`): a sky part draws as a backdrop (ngBackdrop: the game's colour, no light / fog / maps, no surface in the normal target); GfxShaders: the backdrop branch writes its screen motion (TAA), SSAO skips pixels with no surface written |

Tests: `tests/xd_round23_test.lua` (farFor, the projection's far plane, eye, surrounds, shells vs floors, the hooks).
Shots (kit xd23 out/): r23field_fix_sheet (trees in front of the mountains, after / before), r23boat_fix_sheet (ship sky after /
before), r23ng1_sheet (NEXT-GEN sky after / before), r23boatng_sheet, colo/ (Colosseum outdoor + battle).

## Round 23 XD-MAP (2026-12-22): the world map from the disc - w_map's markers, cursor and camera, window 0x54, the scooter trip (cacheVersion 23)

User request: "the map needs to be added properly, its missing the proper graphics in the game". Round 4's map screen
(a turning w_map, a destination list, a picture, a description - all RECONSTRUCTED) is replaced by the disc's own:
start.dol's world map object read whole (FORMATS "Round 23 (XD-MAP)"). **cacheVersion 22 -> 23** (the import format
changed: the full destination rows, the camera rows, the null paths, the props' material clips, the travel / vehicle
rows): real-launcher import under IMPORT_LOCK, published as scratch_claude/xd/shared_xd23 (READY.txt).

| Piece | File | What it does |
|---|---|---|
| import | `src/xd/Xd23MapImport.lua` (XdImport `-- xd20 (r23 map)` x 2) | common_rel's destination rows whole (marker object, picture part, terrain, room, description), worldmap_menu_rel's camera rows, start.dol's travel rows (desert / forest x 4) and vehicle rows (7), the milestone the vehicle rule reads, the null path DATs baked (Xd16Import.bake), the w_map props' MATERIAL clips (MatAnimImport per prop set: the markers' colour / fade; the room import keeps none for props), the worldmap / worldmap_char models' names by file id -> `data/generated/xd_r23.lua` + `xd_map23/set<k>.cman` |
| map | `src/xd/Xd23Map.lua` | w_map's island (its DAT draw order: the grass / forest / mountain decals), 18 markers + the cursor as their own props with their clips (0 hidden, 1 / 6 appear, 2 / 7 idle, 4 / 8 under the cursor, 5 / 9 chosen; mode 1's 3 / 7), the cursor's glide (t += 2 s, done at 0.7), the camera (eye = target + Ry(c) (0, b, a), fov d; the open = a glide from the player's place out to the overview row 0x12 / 0x13; the pick = a glide in), the eight-direction neighbours from the 640 x 480 projection (cones 22.5 .. 75 deg, under 700 px), window 0x54 through Xd21Win (the panel from uv_str_wmap_00, the picture: part 0x33F until travelled, the description from the stage list, A CONFIRM / B EXIT), sound set 10, the trip (terrain + null path + vehicle clip 8 + the row's camera, fade 1.5 s, engine 0x5B2 / 0x5DC, ends 60 frames before the path's end), the arrival marks the row travelled (2); 40.60 (the map in mode 1) on XdFieldScripts' natives |
| hook | `src/xd/XdWorldMap.lua` (`-- xd20 (r23 map)`) | `W.open` opens Xd23Map on a cache-23 tree (round 4's screen stays for older caches); `W.arrive` = the floor change to the room's entry 1 (as round 4) + the travelled mark |
| tests | `tests/xd_round23_map_test.lua` (49 checks) | invented data: slot states / open list / start ordinal / overview row, the clip machine, the picture / description rules, the camera's eye / glide, the projection, the cones and neighbours, the pad codes, the trip row, the vehicle rule, the import's row readers |

Filmed at SPEED 1 (kit xd23map, the story-720 save in D3_out; `out/r23_open_sheet.png`, `out/r23_moves_sheet.png`,
`out/r23_trip_sheet.png`): the open (fade, the camera gliding out from the player's place), cursor moves to ROCK POKe SPOT
("?" picture, the marker's selected clip), back to the ??? place, to PHENAC CITY (its picture), A: the zoom + fade, the
desert trip (MICHAEL on the scooter on move_demo along null_des_l1, cam_des_l1), the arrival in M1_out.

Read but not ported / RECONSTRUCTED: the trip's dust particles (scooter_front / scooter_002_sand banks on the vehicle's
joints); the player record's +0x939 / +0x959 bytes of the vehicle rule (0 here: vehicle 0, 4 after story 710); 40.60's floor
round trip (here the script waits on the map over the field) and its narration 0x80155144; the 3D view fills the screen
(the disc's frame is 640 x 480; the moves still use the disc's projection); the description's line height (32); a save
made before round 23 never stored "travelled": an open slot whose area the save entered counts as travelled. Visited and
current markers are invisible by their own material clip (alpha 0 in clips 2 / 4): only unvisited places show the "?".
No Dolphin comparison: no existing capture reaches the map (kit xd11's states end in the HQ lab, before the P*DA) and
reaching story 30 by scripted movie input was not attempted on this machine; the code reading settles the behaviour,
the look is unchecked against the game.

## Round 22 XD-MENUS (2026-12-22): Colosseum's OPTIONS + graphics in XD, XD's own OPTIONS screen, the battle message box, the capsules (cacheVersion 22)

User request: "Add the options we have in Colosseum to XD, and also the graphic enhancements menu, and ensure it works";
user report: "XD's battle move text escapes the text box". **cacheVersion 21 -> 22** (coordinator-asked, one bump: XD-STORY's
EXP / EV yields in xd_r21s.lua + the kind-2 parts' N): real-launcher import in place under IMPORT_LOCK, published as
scratch_claude/xd/shared_xd22 (READY.txt).

| Piece | File | What it does |
|---|---|---|
| settings per XD profile | `src/xd/Xd22Settings.lua`, XdRuntime (`-- xd20 (r22 menus)` x 3) | while XD runs ColoOptionsSettings.PATH = `xd_save/xd_options.lua`, GfxSettings.PATH = `xd_save/xd_gfx.lua` (seeded once from the Colosseum files), reloaded + applied (GS.notify -> Gfx.changed, OS.apply); quitting XD restores Colosseum's |
| music | XdMusic (`-- xd20 (r22 menus)` x 2) | MUSIC VOLUME and Sound Mono now reach XD's own stream (it ignored both) |
| AUTOSAVE | `Xd22Settings.installAutosave` / `explicitSave`, Xd12Menu SAVE | OFF: XD's automatic writes (room leave, dirty state, mails ...) skipped; START / PC SAVE still writes |
| OPTIONS screen | `src/xd/Xd22Options.lua` | page 1 = the disc's window 0x117 READ (FORMATS "Round 22"): Sound Stereo / Mono, Rumble Feature On / Off, EXIT; the band fade, the outline pulse, help 17127-17129, B restores, EXIT asks 17495 only when the rumble changed (YES / NO window 0x35 at 60, 220), open 0x24 / close 0x17B. Pages 2-6 (L / R): SOUND, TEXT & GAMEPLAY, CONTROLS, GRAPHICS (every GfxSettings row + RESET TO PRESET + the Colosseum hub), ONLINE (settings, LINK, MY LOOK) in the disc's style (band 0x3E9, the EU language row's box 0x3F9 + arrows 0x3FA) |
| title | XdTitle (`-- xd20 (r22 menus)`) | OPTIONS opens Xd22Options (was "not in this port yet") |
| START | `src/xd/Xd22Start.lua`, Xd12Menu.portEntries / openOptions, Xd10Menu.startWin, Xd7Ui, Xd21Win (opts.chain) | OPTIONS before EXIT, built from window 0x57 / 0x58's own pieces (EXIT's row copied, the plate grows a row); START > OPTIONS opens the screen over the field, B comes back |
| capsules | Xd21Win.CAPSULES / capsulePieces / drawCapsule, Xd20Menu.window21, Xd21MenuImport (`n2`) | kind-2 parts N 6 / 7 = the 3-slice capsule 0x800643D8 (caps 0xBB / 0xBF, middles 0xBC / 0xC0), the top window's pulse 0x80064664 (replaces round 20's outline stand-in) |
| battle message box | `src/xd/Xd22MsgBox.lua`, XdBattleHud (`H.MSGBOX22`) | one measure (disc font widths = drawing), wrap to the frame, 2-line pages 32 apart, box = widest line + rims (MEASURED on s7_p002), scissor: nothing outside |
| tests | `tests/xd_round22_menus_test.lua` | invented data: the 0x117 rules, pages, seeding / paths, music gain / mono, autosave, START augment, the message box layout |

Not in XD's OPTIONS (Colosseum rows with no XD meaning): AMBIENCE (no XD ambience loops), QUEST MARKERS / OBJECT ICONS
(COLOSSEUM+), SNAG LIST (Colosseum P*DA), SHINY ODDS (no XD hook). Graphics: XD already ran on the Colosseum runtime host
(Gfx.install, Field / BattleApp's -- gfx hooks); round 22 checked each setting in XD's field and a battle (kit xd22m
out/notes22m.txt, shots g_* / b_*).

GLES: the guard (GfxGuardFc1) was never installed in XD (Colosseum's FixCore1 files install it); Xd22Settings installs it now
and it switches the next-gen scene target to 8-bit on ES, but on the kit's desktop ES 3.2 every next-gen frame still shows a
black wedge at the lower right and SSAO bands (kit xd22m out/r22gles4_sheet.png) - open, for the Colosseum graphics code.

Gaps: the kind-2 shapes N 0..5 / 8 (quads, frames) still not drawn; kind-3 backdrops; the battle message renderer in start.dol
(the box is MEASURED); the field talk box keeps the disc's own line breaks (no clip); the rumble row's wobble value's reader;
the battle command grid / PC box grid / mart screens from data; level-up box and evolution scene (unchanged).

## Round 21 XD-MENUS (2026-12-22): the window system from start.dol - animations, picture parts, cursors (cacheVersion 21)

XD's windows now draw FROM THEIR OWN DATA: the import keeps start.dol's window / element / picture-part /
animation tables and the textures the parts name (FORMATS "Round 21 (XD-MENUS)"), and the port runs the
game's animation runner (0x8010C6C4) on them. **cacheVersion 20 -> 21** (with XD-STORY's Xd21StoryImport in
the same import): real-launcher import from the disc in place under IMPORT_LOCK, published as
scratch_claude/xd/shared_xd21 (READY.txt).

| Piece | File | What it does |
|---|---|---|
| import | `src/xd/Xd21MenuImport.lua` (XdImport `-- xd20 (r21 menus)` x 2, init cacheVersion 21) | windows (288: group, sound set, first element, home, the open / close animation ids found in the callbacks' code), the seven element groups' chains (5566 rows), picture parts (1019), animation rows (502), the 122 disc textures the parts name (by fsys id) + 3 start.dol-resident GTX (the 9-slice frame 0x16BF, the cursors 0x16C1, 0x21F4) -> `data/generated/xd_r21.lua` + `xd_ui21/` |
| runtime | `src/xd/Xd21Win.lua` | the animation runner ported (ops 0..11, the three eases, truncation, wait / loop / home), window instances (open / close / busy / done, 60 game frames a second, at most 2 per drawn frame), element creation with the part's own animation, the cursor chain (0x80115DE8: 0x141 on the later parts), drawing (UV, texel inset, mirroring, colour = element x window) |
| START | `Xd10Menu.drawStart21` / `drawClosing21`, Xd7Ui (`-- xd20 (r21 menus)`) | windows 0x57 / 0x58 at their elements, open 1 / close 7 (the close runs after the menu closes), the selected row's red capsule / dot / arrow, the arrow's 0x141 on a new row, labels centred in 0xF0F0F0FF / 0x80 |
| YES / NO, party windows | `Xd20Menu.window21` (+ `yesNo` / `rowsWindow` state arg; Xd11Party, Xd12Menu, Mart, PC pass it) | window 0x35 (fade 0x24 / 0x17B, cursor part 0x7D), the party action window 0x4F and the item window 0x5D from their elements (the 9-slice frame of 0x16BF, cursor part 0xC2); the kind-2 capsule (not a texture) drawn as round 20's outline on the selected row |
| SAVE | `Xd12Menu.drawSave` / `plates34` | window 0x64's plates (uv_savedata_00 part 0x11D), labels / values at their elements, the slide-in 0x17F; plates 3 / 4 by the milestone READ (value 964 >= milestone row 10) |
| P*DA | `src/xd/Xd21Pda.lua`, XdPda (`-- xd20 (r21 menus)`) | the top page = window 0x6B: card, menu (the disc's order: Shadow Monitor, Strategy Memo, Mailbox, Cancel), help bar, fade 0x132 / 0x136 |
| battle commands | `src/xd/Xd21Battle.lua`, XdBattleHud (one tagged line) | window 0x3A's rule READ (0x8001D088): the labels by battle kind and +0x16 |
| tests | `tests/xd_round21_menus_test.lua` (48 checks) | the reader on an invented DOL (windows, groups, chains, parts, anims, callback anims, resident textures), the runner (moves, eases, colour, loop, scale / part / flag / hide), instances (open / close / frame cap), UV inset / mirror, the battle rule, the milestone, the P*DA's values / order, the fallbacks |

Suite: every Colosseum + XD test passes (kit xd21m out/suite_r21a..c) except `xd_round6` "43.26: the obtained line", which
follows XD-STORY's round-21 Xd21Box (43.26 now gives with the disc's lines), not a menus change.

Filmed at SPEED 1 (kit xd21m, `out/r21start_sheet.png`, `out/r21menu_sheet.png`, `out/r21save_sheet.png`,
`out/r21pda_sheet.png`): START sliding in (f3 x 271, f9 x 155, home at 20 frames), the arrow's 0x141, the
close; party / action / ITEM windows; SAVE plates + YES / NO; the P*DA top page fading in / out.

Menu audit (round 21; "matches" = drawn at the disc's numbers or checked on a game frame):
| Screen | Status |
|---|---|
| title / top menu | matches (disc layout) |
| START | matches: elements, parts (uv_str_root_00 / _csr via the part table), open 1 / close 7 READ and run, the arrow's 0x141, label colours; sounds 0x14 / 0x15 / 0x10 / 0x11 / 0x12 |
| party | panels as round 11 (measured, not from window data); the action window 0x4F and the item window 0x5D from their elements (frame, cursor); their capsule (part kind 2) = an outline stand-in |
| party ITEM give / take | matches the texts and flow; the swap question 15050 answered YES (not asked) |
| summary | real IVs / nature / held item / memo (round 20); ribbons page empty; not from window data |
| ITEMS | matches the frame i2 (marks, help); not from window data |
| SAVE | window 0x64 from its data (plates, texts, slide-in 0x17F), plates 3 / 4 by the milestone READ; YES / NO 0x35 from its data; the backdrop picture set (part 0x3F2, uv_hanyou_bg_00) not drawn |
| MART | data and flow from the disc; the screens' places RECONSTRUCTED (the mart floor 0x3A4's windows not read); YES / NO from data |
| PC | words, boxes, actions (round 20); the box screen window 0x80's parts read (bars, panels of uv_psc_top_02) but not drawn from data; box grid cells not element rows (the grid is code-drawn: not read); Mark does nothing |
| P*DA | top page = window 0x6B from data (card, menu order, help bar, fade); the device model / backdrop picture sets as round 7; Mailbox / Shadow Monitor / Strategy Memo pages round 7 (windows 0x6D..0x6F read, not drawn) |
| Purify Chamber | XD-STORY's Xd20Chamber (functional); its windows (relivehall_menu parts, uv_rlv_*) not drawn from data |
| Pokespot, name rater, move relearner | not reached |
| battle: command window | labels by window 0x3A's rule READ (+0x16 RECONSTRUCTED as set in story battles); the grid's places as round 12 (window 0x3A's elements read, not yet drawn from data) |
| battle: party switch / bag / target | not changed |
| evolution / level-up box | not changed; 0xEC is NOT the level-up box (a two-sided POKeMON panel) |

Gaps (precise): the kind-2 picture parts (the capsules 0xC3 / 0xBD: +0x08 = 0x0001000N, not a texture -
what draws them is not read); kind-3 parts (0x30 picture-set backdrops) not drawn by Xd21Win; the battle
command window and the PC / mart / chamber screens still drawn by hand (their windows are read: 0x3A,
0x80 / 0x84 / 0x88, the P*DA 0x6D..0x6F); the rows' callbacks that hide / relabel (0x80038FAC P*DA,
0x800143A4 / 0x800646F4 capsules) only partly modelled; what fills window 0x3A's +0x16; the level-up box
and the evolution scene (not element windows).

## XD-CUTSCENES-1 (2026-12-24, -- xdcut1, user request "ensure all cutscenes work properly in XD"; cache 34, no bump) <!-- xdcut1 -->

Kit `scratch_claude/xd/xdcut1` (NOTES.md; tools/census.lua builds the field host's native table with every src/xd module and walks all 235 cached scripts).
* **Census**: 372 scene-like script functions (camera natives, or control off + motion / fade) in 113 rooms; 347 natives used: 171 handled, 9 logged only (58.17/18/19/22 windows, 47.23/24/25/27/31 sounds), **167 not modelled** (return 0). 216 of the 372 scenes call one or more of them (out/scenes.tsv, out/scenes_by_room.tsv, out/natives.txt). Top: 35.45 (99 scenes), 35.61 (81), 35.50 (62), 35.83 (40), 35.43 (36), 46.16 (25), 35.92 (23), 35.90 (21), 35.42 (20), 35.103 / 35.104 (18), 35.94 (17), 35.62 (15), 44.21 (14), camera 33.18 / 33.52 / 33.53 / 33.55 / 33.59.
* **FROM CODE, decoded**: 35.42 / 35.43 / 35.45 / 35.83 = the HEAD LOOK (character +0xC4: 1 = a character, 35.42 = the player; 3 = (yaw, pitch) degrees clamped by the head's limits (0x80297BAC), 35.83 (yaw, pitch, speed); 0 = ahead, 35.45 (speed)); turn rate = speed x pi/40 a frame (<= 0: at once). Not ported (needs XD's per-model head joint / limits; Colosseum's field/Look51 is the model). 35.61 -> 0x80298C08 -> 0x802994E8 (links the character to the player at +0x11C..+0x124, cancels the turn): not decoded further.
* **Fix 1, scripted walks run when the script says so** (new `src/xd/XdCut1.lua`, 1 tagged line in Xd6Field; env `XDCUT50=0` = before). FROM CODE: 35.50 (v) = 0x802996B0: |v| < 1e-5 stand, v < 1.5 walk (+0x58 = walk speed +0x20), else run (+0x58 = run speed +0x24, run clip); the walk-to mover copies +0x58 to the live speed (0x80298978); +0x58 starts at the walk speed (0x8029EE34). 35.36 / 35.37 / 35.38's int argument is a BOOL (turn first, 0x8029D3A0 +0xE), so the port's "mode >= 2 = run" never ran: every scripted walk walked. The scripts call 35.50 (2) 176 times. RECONSTRUCTED: 35.50 (0) keeps walking (one call; the game would stand); a walk under way keeps its speed.
* Found, not changed: 35.56 (paths, 0x802A388C) moves at the walk speed, and its bool is move mode 3 / 2, but Xd10Field / Xd20Story read the bool as "run" (5 calls with 1).
* ending_Scene01..12 / ending_SpecialScene01..02 rooms have scripts, but floor 183's code plays THP 0x8EB (Xd28Ending), so play never reaches them.
* Not filmed yet: the kit's M5_out story-90 run (ckpt_x40_story90_out) played the load scene (kidnap_location, 3 walks), but the HARNESS placement did not trigger agent_battle (nearestFloor snapped out of the 35.27 rectangle), so no 35.50 scene has been compared with Dolphin.
* Tests: tests/xd_cut1_test.lua (7 checks).

## Round 50 XD-STORY (2026-12-24): a Dolphin command-phase hold, the idle orbit shots' eased timing, XD's sequence motion rule, the still before the swirl (cacheVersion 33, no bump) <!-- xd50s -->

* **Dolphin command hold** (kit `scratch_claude/xd/xd35d`, movie `mov/cmh50.txt` = spb3's start plus about 30 s with no input; one-size 640 x 512 frames from f256 on). Camera cuts at D385 (the command HUD and the first idle shot appear on the same frame, as in the port), 552, 644, 747, 840, 961, 1127, 1222. Shot lengths: 5.5 / 3.0 / 3.4 / 3.1 / 4.0 / 5.5 / 3.1 s. MEASURED in RAM (states cmh50 / cmh50a / cmh50b): shot 5 = kind 0 (4.0 s), shot 6 = kind 11 on battler index 0 (GLIGAR), shot 7 = kind 6, shot 8 = kind 8 (eye (91.875, 8.43, -3.06) looking at (-35, 0, 0), which is what `Xd49Idle.lineShot` builds). Sheet `scratch_claude/xd/xd29s/out/r50/r50_dolphin_hold_shots.jpg`.
* **Orbit shots' eased tween** (`Xd49Idle.easeTick` / `newEase`, env `XD50EASE=0` = round 49's linear tween). FROM CODE: kinds 10 / 11 give their fov, eye and +0x50 tweens an ease through 0x8019AB90. The ease is e = secs x 0.25 / 60, where 60 is the byte at 0x804E6BA8 + 0x59. The update 0x8019A934 runs once per 1/30 s tick (30 fps mode, [0x804E6BA8 + 0x88] = 1). Each tick, time += dt x speed. It speeds up by e per tick until the speed reaches 1 (the speed is not clamped), holds until time = len - (the distance covered while speeding up), then slows by e per tick (never below e). The shot ends when time reaches len. Line kinds 0..9 have no ease. MEASURED (state cmh50a, kind 11): e = 0.01626 (= 3.903 x 0.25 / 60), speed 0.7806 at time 0.612 after 48 ticks, slow-down point 2.877. Dolphin's shot ran 166 dumps (D961 -> D1127), and the rule gives exactly 166 ticks for len 3.903. So an orbit shot lasts about 5.3 .. 5.7 s, not 3 .. 4 s. Port run w50a (film aid env `XD50KINDS=0,11,6,8` forces the kind order) gives about 5.5 s for kind 11. By eye, kinds 0 and 8 frame as in Dolphin. Kind 6 showed the other side, which is its random side roll. Sheet `scratch_claude/xd/xd29s/out/r50/r50_idle_kinds_sbs.jpg` (Dolphin | port).
* **XD's sequence motion (head kind)**, no code change. FROM CODE: the sequence setup 0x801D0738 copies the header's u16 at +2 to seq +0x13, with Colosseum's 0x801DC620 fallback: 11 -> 0, and 12..15 -> 1, depending on the battler's motion count at handler +0x51. The sequence start 0x801D0F98 calls 0x801D4938 (handler, seq), which sets handler +0x52 = seq +0x13 (the motion row) and its start frame. So XD uses the same rule as `SeqPlayer1` / `Fx6.motionWord`. The intro's 0x801D0298 builds the sequence through 0x801D15FC and attaches it to the battler (0x801D9E30).
* **Idle camera start calls** (0x801EEE80 = gate on/off + 0x801A5BA8). The battle flow calls it at 0x801EF208 / 0x801EF274 (battle-end paths, on) and 0x801EF2BC (off), and also at 0x801EF3D0, at 0x80206DE4 / 0x80206E14 (after the send-out sequences) and directly at 0x8020A6B0 / 0x8020D5F4. MEASURED: in a wild battle, the first idle shot starts on the frame the command HUD appears, which is where the port starts it.
* **Still before the swirl**, no code change. MEASURED (cmh50 f1..f30, one size): the box closes f12..f15, the field stands still f16..f26, and the swirl starts at f27. From the box starting to close to the swirl is 15 dumps = 0.50 s, which is the port's `pre` (counted from the box's close). The "0.4 s" is the still after the box has gone. FROM CODE: the runner 0x801F0E94 has no timer before fade 9 at 0x801F1020 (only loads). Left: the port's copy hides the closing box, so Dolphin's 4-dump box fade is not drawn.
* Tests: tests/xd_round50_story_test.lua (13 checks).

## Round 49 XD-STORY (2026-12-24): XD's battle idle camera ported, the wild intro's real shot, no ball at a wild appear (cacheVersion 33, no bump) <!-- xd49s -->

* **Wild intro shot** (`Xd49Idle.intro`, env `XD49INTRO=0` = before). MEASURED in Dolphin RAM (states xd44c150 / 200): the camera state [r13 - 0x478B] is 2, which means a sequence's code-built shot, not an idle one. The idle picker never ran ([r13 - 0x7954] = -1). The camera is type 7 on GLIGAR, with the look point at its position plus a moving joint offset. The eye tween is 4.000 s long, with start = end (a held shot). 4.000 s is GLIGAR's motion row 1's last timing (480 / 120), and row 1 is event 0x9F's head kind. A held eye is Xd40Cam's kind 3 (0x801A37DC). So the port now starts `Xd40Cam.start` on the 0x9F kime sequence, with motion row 1. Xd43Wild's replayed draw (REL46) is kept only as the fallback. Run w49d gives kind 3, mode 0x100, 4.00 s, fov 54.5 (Dolphin's one roll: 47.5 at distance 53.9). By eye, GLIGAR draws about 0.45x Dolphin's size with similar camera numbers, which points at the battler scale (XD-BFX-20's trainer-size item), not the shot.
* **Idle camera** (new `src/xd/Xd49Idle.lua`, env `XD49IDLE=0` = before). FROM CODE:
  * 0x801A59DC runs the camera state: state 1 = an idle shot; when its tween ends the state goes to 3, then a new pick.
  * 0x801A5BA8 picks the battler. The list at 0x80478170 has 4 groups (trainer, mon, mon), the count is at +0x42, and the pick is never the last index.
  * 0x801A5CD0 picks the shot kind: 12 kinds with a POKeMON, 10 without, never one of the last two. Kind 3 is allowed only when the battle row's +0x01 is set; MEASURED, that byte is 0 exactly for the row kinds 0 / 12 / 13.
  * Kinds 0..4 are fixed world lines times the layout spacing (0x801A3204 = 40 / 65 x 0.875..2.4), looking at the origin with fov 60, over 4 or 2.5 s.
  * Kinds 5..9 are lines built from the POKeMON / trainer x (fov 40 / 30 / 60 / 20 / 15), over 3 + rand s.
  * Kinds 10 / 11 orbit the battler on 0x801A53D8's record (10 = a dolly out, 11 = a pan). The zoom comes from 0x801A4CE8 (= Xd40Cam.fovPair), with rand % 3 choosing narrow / widen / hold.
  * RECONSTRUCTED: the idle camera runs in the port's command phase. It is installed innermost, so every other camera wrapper wins. The orbit's look point is the battler's box centre. The tweens are linear. Chained shots in run w49c / w49d: 6, 10, 4, 9 / 1, 5, 10; sheet `scratch_claude/xd/xd29s/out/r49/r49_idle_w49c.jpg`. There is no Dolphin dump of a command hold to compare against yet.
* **Ground lightning + purple column at a wild start** (`Xd49Idle.wildNoBall`, env `XD49WILDBALL=0` = before). FOUND (run w49c's sequence log): at the wild appear, SnagFx1's send-out stages played `wzx_monsterball_open` + `_out` on GLIGAR, which is the electric burst, the column and the stage dimming. FROM CODE: the intro 0x8020AD90's wild branch (0x8020AED4 .. 0x8020AF1C) plays only 0x801D0298 (battler, 0x9F) and skips the trainer / ball path. Now the wild side's ball stages, pending OUT and entry motion are dropped, and the POKeMON is shown. Sheet `scratch_claude/xd/xd29s/out/r49/r49_wild_start_sbs.jpg` (Dolphin | before | after).
* Tests: tests/xd_round49_story_test.lua (44 checks). Left: XD's own motion player's head kind (the record vtable +0x18 start; the handler's +0x98 is only the restore motion); still before the swirl 0.5 vs 0.4 s; idle shots vs a Dolphin command-hold dump; the idle camera's start points (0x801EEE80 callers) mapped to the port's phases.

## Round 48 XD-STORY (2026-12-24): the wild intro's projection checked, the swirl sound's start, the intro shot's source (cacheVersion 33, no bump) <!-- xd48s -->

* **Horizon / projection** (no code change). FROM RAM (state xd44c150; Dolphin 2609 states are LZ4, which xd35d/tools/st.py reads): the live matrix at 0x80442DB0 is cot 2.27326 / aspect 1.18 with **no off-axis term**. The GX FIFO's XF projection loads carry the same values. The viewport (XF 0x101A: 320, -240 / 662, 582) and scissor are a centred 640 x 480, and the EFB-to-XFB copy is 640 x 480 at y scale 1.0. The live CObj (0x80CD3300) holds the cam record's eye and view matrix. So the drawn frame is symmetric about the measured camera. Round 47's "6..7 % high" came from a bad reference: `frames/spb3` mixes two dumps (640 x 512 and 804 x 480 files), and the shot moves over time. Against the render-window shot taken at the state's own moment (`xd35d/shots/xd44c150.png`), the port's rock-base line (0.575 h) matches. Sheet `scratch_claude/xd/xd29s/out/r48/r48_horizon_state_sbs.jpg`.
* **Swirl sound** (`Trans7.installXd` / `update`, `T.onSwirl`). FROM CODE: 0x801F1020 starts fade 9 (the swirl) and 0x801F103C plays the row's sound 0x22 in the same frame. MEASURED by frame differences on spb3 (the 640 x 512 run): the box closes f12..f15, the live field runs f16..f26, and the swirl starts at f27. So the sound now waits out `pre` (0.5 s) and starts with the swirl. Fixed on the way: a float crumb left the swirl still for one extra frame.
* **Intro shot source** (identified, not ported). FROM CODE: the intro 0x8020AD90 makes no camera call. Its 0x9F events go through 0x801D0298 (at 0x8020AEFC), and that never reaches the sequence shot 0x801D0F98 -> 0x801A6EA8. The shot is the battle's **idle camera**. 0x801A5BA8 picks a random shot: the count is u16 [0x80478170 + 0x42], and the pick is rand % count, never the last one [r13 - 0x7954]. It then goes 0x801A5CD0 -> 0x801A53D8, the code-built shot record. The idle camera is gated by [r13 - 0x478A] and [r13 - 0x478B] != 1. It is started by 0x801EEE80(1, 0) from the battle flow 0x801EEFC4, and also from 0x8020A6B0 / 0x8020D5F4. Next: read the idle shot list at 0x80478170 and port the picker in place of `Xd43Wild.REL46`'s one replayed draw.
* Tests: tests/xd_round48_story_test.lua (10 checks). Left: port the idle picker; the ground lightning + purple column at the battle start (port only); check that XD's own motion player uses head kind = battler motion.

## Round 47 XD-STORY (2026-12-24): the ROBO KYOGRE crossing's distance haze, the wild POKeMON's intro motion (cacheVersion 33, no bump) <!-- xd47s -->

* **Crossing haze** (`Xd45Kyogre` fog pass, `M.FOG47`). FROM DATA: move_demo_C's own scene fog is already in cache 33 (GfxLightsImport: type 2 = GX_FOG_PERSP_LIN, start 500, end 10000, colour 0x40 grey). CHECKED on Dolphin ky0 dump 31: the far sea under the horizon is flat 62..64 grey, which is that colour. The cloud dome (the room's animated prop, 20,607 high and 28,000 out) keeps its texture, so it is drawn without fog. The port reads the eye depth back from a readable depth target, with its own no-MSAA colour canvas. The SEA writes no depth (it is translucent), so a pixel's depth is the nearer of the depth target and the view ray's hit on the sea plane y = 0 (RECONSTRUCTED: flat surface). Fog goes over the sea, the island, ROBO KYOGRE and the wake; then the dome is drawn, depth-tested. With no readable depth (some GPUs), the scene draws as before. The haze is a thin grey band at the horizon, as in Dolphin. The big white mist in Dolphin f80..f100 is the six spray particle banks (V34 candidate 3), not fog. Sheet `scratch_claude/xd/xd29s/out/r47/r47_kyogre_haze_sbs.jpg` (Dolphin | port with haze | port before).
* **Wild intro pose** (`Xd43Wild.kimeMotion`, `M.KIME47`). FROM DATA: event 0x9F's sequence wzx_noeffect_kime has head kind 1. A sequence's head kind is the battler motion it plays (SeqPlayer1's rule, from Colosseum's 0x801DC620; XD's own player was not re-read). So the wild battler now plays its .pkx motion row 1 once (GLIGAR: clip 1), then idle. Before, it stood on idle, front-on and upright. CHECKED BY EYE against spb3 D130..D250: the side-on flying pose at the start and the repeated swoops at about the same rate (port about 1.2 s apart, Dolphin about 1.33 s). Sheet `out/r47/r47_wild_pose_sbs.jpg` (Dolphin dumps every 10 | port shots every 12 frames). ("xd22 pose: gliger idle fallback clip 1" is the FIELD GLIGAR at the spot, not the battler.)
* Tests: tests/xd_round47_story_test.lua (28 checks). Left: the horizon item. The port's whole intro frame sits about 6..7 % of the screen height higher than Dolphin f150: rock base 0.60 vs 0.67, GLIGAR 0.37 vs 0.43. The port's camera is the measured one; GLIGAR's feet project to 0.71 h by hand and in the port. So the cause is about a 3.5 deg pitch or an off-axis term not yet read. Next step: read 0x80442DB0's full matrix (row 1 col 2) from the xd44c150 state. Dolphin 2609 states are LZO1X-compressed, so this needs a decompressor. Also still open: the ground lightning and the purple column at the battle start (port, already there in xd46s run w46c; not in Dolphin D140..D160); the swirl sound 0x22 start; the wild intro shot's starter call.

## Round 46 XD-STORY (2026-12-24): the wild intro camera in the POKeMON's frame, the swirl's timing and clean copy, the POKe SPOT arrival's field of view (cacheVersion 33, no bump) <!-- xd46s -->

* **Wild intro camera** (`Xd43Wild.REL46` / `relShot`). MEASURED (Dolphin RAM, states xd44c150 / 200 / 250): the battle handlers (vtable 0x80410090, position +0x0C) put the wild GLIGAR at game (35, 0, 0), EEVEE at (-35, 0, 0) and the trainers at (+-56.88, 0, -10.94). That is exactly Layout4.XD for spacing 0.875, so the port's battle world is the game's at unit scale, and xd44s's "half distance / 40" scale is dropped. The camera record's +0xA0 is the LOOK POINT, on GLIGAR's body as it flaps (f150 (31.15, 9.90, 0.53), f200 (30.49, 10.92, -0.02)). The drawn FOVY is **47.49**: the live C_MTXPerspective matrix at 0x80442DB0 (28.52 at f250, the send-out). The record's 60 at +0x08 is not the drawn view. So the eye and the look point are now placed from the wild POKeMON in game units, at FOVY 47.49. In the port, GLIGAR now shows at Dolphin's size and right of centre. IDENTIFIED, NOT PINNED: the numbers fit XD's code-built kind-3 shot (Xd40Cam: eye distance 1.25 x 43.1 with d in 35 .. 50, height 7.75 in 6 .. 11, 57 deg off the facing, inside 0.209 .. 1.257 rad). But the intro's event 0x9F is made by 0x801D0298, which takes no shot argument, and the call that starts this shot is not found. So the port replays Dolphin's one draw. Sheet `scratch_claude/xd/xd29s/out/r46/r46_wild_intro_sbs.png` (Dolphin f150 | port).
* **Swirl** (fx/Trans7, XD rows only). FROM CODE: XD's reveal is 0x801EF01C, fade type 8 for r2 - 0x5360 = 1.0 s, started right after the intro 0x8020AD90. MEASURED (spb3): the box closes over f12 .. f15, the field stands still until f27, the swirl runs f27 .. f109 (2.75 s: fade type 9 is held until the battle has loaded, so the game does not time it), then the reveal runs to about f140. Row 6 now has hold 2.75 (it was 2.5, so the battle showed early) and pre 0.5 (the swirl does not move). The field copy is drawn without the message box, the choice box and Xd24Msg's closing fade-out. Sheet `out/r46/r46_spot_swirl_sbs.png`.
* **Arrival camera** (`Xd6Field` cam[44] / cam[50]). FROM CODE: 33.44's native (0x801BF7B8 .. 0x801BF820) passes its argument as f1 to 0x800EC7F4, which goes to 0x802461D0 = the CObj's +0x40 perspective FOVY. So **33.44 (v) sets the field of view**; until now it was only logged. esaba_*'s wild_poke runs 33.48, 33.23 (eye 0, 76, 217), 33.25 (pitch -0.4) and 33.44 (30). The arrival shot is now Dolphin's close framing. 33.50 returns the current FOVY in degrees (it was 1.0).
* Tests: tests/xd_round46_story_test.lua (17 checks); tests/xd_round44_story_test.lua now expects time 2.75. Left: GLIGAR faces the camera in the port but shows in profile in Dolphin (pose: "gliger idle fallback clip 1", not the camera); the horizon sits a little higher in the port; the swirl's sound 0x22 starts with the pre-hold; the crossing's haze (item 5); kit-only V34 candidates are in kit NOTES_r35.md "V34 CANDIDATES".

## Round 44 XD-STORY (2026-12-23): the wild battle's swirl transition, the measured intro camera, the spot POKeMON's level / ability rolls (cacheVersion 32, no bump) <!-- xd44s -->

* TRANSITION, FROM CODE: XD's battle runner 0x801F0E94 uses the same fade system as Colosseum (0x801A7780 = 0x801C4164,
  fade type 9 held), the row = the battle row's +0x14 (0x801F16D0) into the table 0x804137C0 (12-byte rows: copy,
  sound, time, setter). The POKe SPOT battles 9 / 10 / 11 use row 6: copy, sound 0x22, 2.5 s, setter 0x801A856C =
  random(2) between the swirl callbacks 0x801B613C / 0x801B6078. Those match Colosseum's swirl code with the same
  constants. fx/Trans7 now has `M.XD` / `rowForXd` / `installXd` (XdBattle installs it, wild starts only). The battle
  end is 0x801EF4E0, fade 3 over 1.0 s (Trans7's own end fade).
* INTRO CAMERA, MEASURED from Dolphin RAM (states cut from movie spb3 at dumps f150 / f200; XD dumps are 30 fps): the
  battle camera record 0x80804AFC (FOVY 60, eye at +0x10, view matrix at +0x34). The eye is fixed at game
  (5.62, 7.75, 45.22) and the view turns slightly. `Xd43Wild.M.MEASURED` places this in the frame of the port's two
  POKeMON (RECONSTRUCTED: game +x toward the wild one, scaled by half their distance / 40). The game code that drives
  this camera is not found (the intro 0x8020AD90 sets no camera for wild battles).
* 0x801FB040: the ability roll (rnd % 100: < 45 nothing set, < 95 the first ability, else the second;
  `XdBattle.wildAbility`). The level is now rolled as the battle starts, from the spot row (`Xd35Spot.wildFor`).
* Left: the port's field copy still has the "It's a wild GLIGAR!" box in it (Dolphin's box has closed); the port's GLIGAR
  looks about 0.6x and centred vs Dolphin f150 (larger, right of centre); the next cache bump should import battle
  row +0x14 and the transition table so trainer battles get their transitions too (rows 9 / 10 / 16 / 18 / 23).
  Sheet: scratch_claude/xd/xd29s/out/r44_swirl_sbs.png.

## Round 43 XD-STORY (2026-12-23): a wild POKeMON's moves from code, the wild battle's intro (cacheVersion 32, no bump) <!-- xd43s -->

| what | where | how |
|---|---|---|
| wild moves | `XdBattle.fillMoves` / `wildMoves` | FROM CODE: the spot battle's POKeMON is made at 0x801FB040 by the common create 0x801413A4 (no moves set after); its fill 0x801414D4: lv 1 .. level, learn rows of exactly that level in table order (0x80140E34), each given with push = 1 (0x80140EC8: known -> skipped, a free slot, else slots 1..3 move down and the move goes last). Replaces xd42s' reconstructed "teachable, last four" (differs when a pushed-out move is taught again, or rows are out of level order) |
| wild intro event | `Xd43Wild` (XdBattle.new) | FROM CODE: the intro 0x8020AD90 plays battle event 0x9F (wzx_noeffect_kime, no camera) on each foe POKeMON of a wild battle (0x801F1F04) and no trainer entry; the POKeMON is out from the first frame (its appear goes first) |
| wild intro HUD | `Xd26Hud` (two `-- xd43s` lines) + `Xd43Wild.hudHide` | Dolphin spb3: no foe HP box and no party ball rows through "A wild GLIGAR appeared!" / "Go! EEVEE!" (to f342); RECONSTRUCTED: they come back at the first command |
| wild intro shot | `Xd43Wild.shot` (Xd17Battle.target wrap) | FITTED BY EYE (spb3 f140 .. f250; the game's driver not read): low side shot of the POKeMON, turning slowly, until the player's send-out. Sheet scratch_claude/xd/xd29s/out/r43_wild_sbs.png |
Left: the field -> battle SWIRL wipe (spb3 f60 .. f125: the field picture twisted, then the battle fading in) - Colosseum's transitions (fx/Trans7) have no XD path and XD's transition code is not found yet; the arrival scene's closer camera; the long cast shadow.

## Round 42 XD-STORY (2026-12-23): the POKe SPOT tray's object, a Dolphin spot battle (cacheVersion 31, no bump) <!-- xd42s -->

* **The tray (FROM CODE + disc probe).** esa_draw's 45.19 handle 0x19A41000 = room file << 16 | 0x1000 | 0 = the room's
  SET 1 (0x801C960C -> 0x8029E360, w_map's / SetClip11's rule). esaba_A set 1 = 12 joints: j3 the one snack mesh
  (flag 0x10 HIDDEN) under j2, j4 .. j12 nine INSTANCES of it (0x10001010); 11 clips of 1 - 2 frames holding ONLY
  type-12 BRANCH (visibility) tracks: clip k shows j2 + the first k - 1 instances (value 1 shown, 0 hidden). v31 has
  no such prop: HsdScene decodes no mesh from an all-hidden set (hidden instance joints skipped) and HsdAnim.CHANNEL
  drops type 12. Port: Xd35Spot.trayActorFor resolves the handle by set (the 11-clip guess is the fallback);
  stats.trayMissSet names the missing set. **NEEDS AN IMPORT (next XD bump):** decode set 1 with showHidden + hidden
  instances, carry BRANCH as per-joint visibility (e.g. 0 / 1 step scale tracks on the joint) -> a prop with 11 clips.
* **Dolphin spot battle** (kit xd/xd35d state spb = w990d7 + spot 0 GLIGAR / 10 snacks / pid poked, warp 90,0; movie
  spb3 frames): "Oh! It's a wild GLIGAR!" with GLIGAR on the tray at once -> swirl wipe -> field stage, GLIGAR flying,
  "A wild GLIGAR appeared!" with NO HUD -> "Go! EEVEE!". Port (run w42b, sheet scratch_claude/xd/xd29s/out/r42_spot_sbs.png):
  arrival text OK; fixed: the trainer's " sent out GLIGAR!" line in a wild battle (Xd41Text.wildIntro drops SENT1/2) and
  the wild foe's empty moves ("used STRUGGLE": XdBattle.wildMoves = the last four level-up moves, RECONSTRUCTED) and the
  trainer win line "Player defeated !" after a wild win (BattleApp skips BA.TEXT.WON for xdWild). Re-run w42c: moves + no sent-out line OK (the win-line
  skip came after it: test only).
  Left: the foe HP box + six party balls shown during the wild intro (Dolphin: none), the intro camera (Dolphin a close
  shot of the flying GLIGAR), the swirl wipe, the arrival camera framing. Test tests/xd_round42_story_test.lua.

## Round 37 XD-STORY (2026-12-23): rows hidden at the load, treasures drawn again (cacheVersion 30, no bump) <!-- xd37s -->

| Piece | File | What it does |
|---|---|---|
| rows shown at the load | `src/xd/XdFieldScripts.lua` (`XS.rowShown`, loadRoom), `src/xd/XdImport.lua` (xdHide, next import) | FROM CODE: the placing's setup 0x8011FCE4 hands byte 0 bit 0x80 (0x8012270C) to 0x8029DEC0 - native 35.16's setter - so a placed (0x40) row with 0x80 clear stands HIDDEN until a script shows it (M1_pc_1F's nurse: preprocess 35.16 (1) at story >= 630). Fixes the extra characters at story 990: M6_junk_1F's sailor (row 5) and D5_factory_1F's four Cipher peons (rows 3-6; battle_check fights them only at story 840..860). 204 rows over the disc are 0x40-not-0x80 |
| treasures drawn | `src/xd/Xd21Box.lua` (install's update wrapper) | Field:placeNpcs builds a NEW actor list after the floor load, which dropped the shown chests (D5_factory_1F (-134, -175): shown, never drawn); the update re-joins them whenever the list changes |
| tests | `tests/xd_round37_story_test.lua` (9, invented rows); `tests/xd_round3_test.lua` fixture flags 0x40 -> 0xC0 | the rule, the import's xdHide |

Played (kit xd29s, appdata30, runs k37f / k37j / k37b, SPEED 1) vs Dolphin's story-990 states (xd35d f1a/f1b/f1c, xd34d gj1):
D5_factory_1F and M6_junk_1F show the same characters as Dolphin, and the red chest at (-110, -190) is there
(sheets kit `out/r37_npcs_sbs.png`, `out/r37_box_valley_sbs.png`). DIAGNOSED, not fixed: D2_valley_1's propeller blades and
red tower lights are lost by the AMBIENT model of room set 2 (models/Ambient; with Ambient.OFF the static room draws both,
run k37w); the lift door stays dark either way (the set-1 door prop at frame 0). NOT done: cast shadows, MT. BATTLE past
AREA 3, the remaining Shadows, the POKe SPOT timer unit.

Round 38 (`-- xd38s`, no repo change): every treasure row (115: 90 chests, 25 sparkles) has a port room and its model in
the index, so round 37's re-sync draws them all. D2_valley_1 narrowed (kit NOTES_r35.md "ROUND 38"): the door prop's bind
pose is closed and both failing skinned models (door, the ambient blades) load with world-space vertices and images;
turning their back-face culling off changes nothing - the miss is in the actor draw path for skinned models at the origin
whose geometry is ~1700 units away. Not fixed yet.

## Round 35 XD-STORY (2026-12-23): the room camera on v30 vs Dolphin indoors, the boot order, the POKe SPOTs' code (cacheVersion 30, no bump) <!-- xd35s -->

| Piece | File | What it does |
|---|---|---|
| the room camera on cache 30 | (no change) `src/xd/Xd34Cam.lua` | Filmed vs Dolphin (kit `scratch_claude/xd/xd35d`, states warped with ck2dol from w990d7): D5_factory_1F (zones, 7 box rows, fov 50) at 3 spots and M6_tower_1F (zones, 3 circles, fov 30) at 2 - the port's A / B / C / fov equal RAM at every spot (two factory spots sit in no zone: row 0 kept, as in the game). D7_out / M6_out re-run on cache 30 without the CAMS=1 patch: the same numbers as round 34 (D7 A 150.33 C 1.577; M6 fov 35.90 / 35.83). Sheets kit xd29s `out/r35_cam_factory.png`, `out/r35_cam_tower.png`, `out/r35_cam_outdoor_v30.png` |
| boot order | (no change) | XdRuntime boots through ColosseumRuntime.boot, so r98's `Gfx.installGlobal` before newGame covers XD: the CONTINUE room (M6_out) has GfxLayers patched, models 3, parts 29 |
| the POKe SPOTs | new `src/xd/Xd35Spot.lua`; `Xd20Story` 60.16 .. 60.20 (tagged); `Xd24Story` install line | FROM CODE (FORMATS "Round 35"): the 10-snack cap and picker, snacks / species / shiny natives, the timer (wait 500 / force 3000 / step 500 odds 1 in 3; eating by the row's eat time; leaves when the snacks run out), the regular and special rolls. The tables are common_rel's: **for the next cache bump** `xd_r35.lua` spots35 (the three spots' rows, the constants, the two special rows); until then `Xd35Spot.TABLES` is nil and no POKeMON comes. RECONSTRUCTED: the timer unit (port: field seconds; Dolphin: no tick in 25 s standing / after a room change), the picker (takes the most it may) |
| tests | `tests/xd_round35_story_test.lua` (27, invented data) | picker / cap, 60.18, percent rows, wait / odds / force, own room / closed, eating / leaving, the special one-roll, shiny, the field step |

Seen, not changed: the port shows extra characters at story 990 in D5_factory_1F (and M6_junk_1F, round 34); Dolphin has a red
item box at D5_factory_1F (-110, -190) the port lacks; the player's cast shadow (Dolphin: long, from the light; port: a blob or
none indoors -- xdshadow1: now src/xd/XdFieldShadow1.lua, the game's GSmodel shadow: the room's black point light (D7_out) or a
follow light 2500 over the player / first other char, 5 slots x 16 models, 384 tex (phone 256), cull at eye distance 350;
XDFSHADOW1=0 = the old blob; kit scratch_claude/xd/fshadow1 NOTES); Dolphin's 1.25
picture is pillarboxed. NOT done: playing a POKe SPOT (tables), MT. BATTLE past AREA 3, the remaining Shadows, D2_valley_1's
lift door / propeller.

## Round 34 XD-STORY (2026-12-23): the field camera from the room's camera rows (cacheVersion 29, no bump) <!-- xd34s -->

| Piece | File | What it does |
|---|---|---|
| the room camera | `src/xd/Xd34Cam.lua` (installed by Xd24Story, `-- xd34s`) | FROM CODE (FORMATS "Round 34 (XD-STORY)"): each field frame the camera's level distance A, height B, yaw C and fov from the room's rows (one row / zones with eased changes / the 1 / d^2 blend, half way per frame); the look point = the player + 14. Replaces the one-for-every-room camera (distance 80, pitch 48.7 deg, fov 45) in XD rooms with rows; the player's own turn / zoom stays as an offset |
| Field hooks | `src/colosseum/field/Field.lua` (2 tagged lines) | `f.camHeight` (the look height) and `f.camFov` when a room sets them; Colosseum unchanged (nil -> 9 / 45) |
| the rows whole | `src/xd/XdFloors.lua` (`b.shape`), `src/xd/XdImport.lua` (`f.cams`) | the next import keeps all 13 words; cache 29 has x y z A B C only (`marks`): fov 30, no zones until then |
| tests | `tests/xd_round34_story_test.lua` (27, invented rows) | rows / modes, the blend weights, the snap, half way per frame, zones (circle, turned box, eases), toPort, the hook (offset kept, no rows = untouched) |

Played (kit xd29s, appdata29, step r24K; Dolphin kit `scratch_claude/xd/xd34d`): eight Dolphin spots in D7_out, M2_out (2),
D2_valley_1 (2), M6_out (Gateon, 2), M6_junk_1F - the rule's A / B / C / fov equal Dolphin's RAM at each; the port's frames
at SPEED 1 match Dolphin's framing (sheets kit `out/r34_cam_sbs_a.png`, `r34_cam_sbs_b.png`; the old camera in sheet a).
HARNESS (kit only, logged): the full rows patched into the run's record (CAMS=1) as the next import writes them.
For the next cache bump: field.cams (indoor rooms' zones, fov 50 / 40 / 35). Seen, not changed: Dolphin's picture is 1.25
wide (pillarboxed) vs the port's window aspect; D2_valley_1's lift door dark / propeller missing; M6_junk_1F shows an extra
NPC in the port at story 990. NOT done: POKe SPOTs, MT. BATTLE past AREA 3, the remaining Shadows.

## Round 33 XD-STORY (2026-12-23, CHECKPOINT - stopped for context): EXP to the participants <!-- xd33s -->

* DONE: `src/colosseum/battle/Battle19.lua` (shared, `-- xd33s`): `M.track33` follows what the events show (appear /
  switch / faint) and keeps, per foe, the player's members shown against it; `M.expEvents` pays those still standing
  (no record: the old rule; `M.PARTICIPANTS = false` restores it). Fixes a member sent in after a KO gaining EXP for a
  foe of the same turn it never faced. Test `tests/xd_round33_story_test.lua` (5). Every Colosseum battle test passes.
* ORRE COLOSSEUM (run c5): the seventh set won on the retry; 1730 = 7; `ckpt/ckpt_r28_colo7.lua`.
* NOT DONE (notes: kit `xd29s/NOTES_r33.md`): the per-room field camera (rows found, meanings not settled: needs the
  player's position with Dolphin's camera in several rooms), POKe SPOTs, MT. BATTLE past AREA 3, the remaining Shadows.

## XD-POSTGAME-2 (2026-12-24): how a missed Shadow POKeMON comes back - MIROR B., from start.dol (cache 34, no bump; V35 CANDIDATE) <!-- xdpost2 -->

| Piece | File | What it does |
|---|---|---|
| missed = state 2 | `src/xd/XdPost2.lua` (installed by `Xd28Post`, `XDPOST2=0` off) | FROM CODE 0x80209998: at a battle's end a foe Shadow POKeMON not snagged becomes state 2 (Shadow record byte 0 bits 5-7) when its DDPK +0x00 byte is not 0 and (DDPK +0x15 or the player won); fight 20491 "fled somewhere..."; never in battle 349. Rows 3-7 / 14 (flags 0) never miss: the Cipher Lab / Citadark scripts re-field them. `Xd23Story.shadowState` now returns 2. FITTED: no DDPK +0x15 in the cache (only a won battle marks) |
| MIROR B.'s teams | `XdPost2` (XdBattle.new wrapped) | battle 115 (0x801FB480): Colosseum deck trainer 1-4 (PYRITE, field 31) / 5-8 (REALGAM, field 33), r = rand % 4, + 1 missed Shadow; battle 423 (kind 16, 0x801FB67C): Story trainer 2 + 2 x value 1500 + coin, + 1 missed (2 at 7 or more). Picker 0x801FB890: rand % 100 > 80 - 20 / count per listed id, up to 100 passes. After either battle values 1450 / 1452 / 1451 = 0. FITTED: the colosseum field from the room; the POKeMON at its DDPK level |
| his rounds | `XdPost2` (Xd35Spot tick wrapped) | 0x80295C0C on the POKe SPOTs' walk tick: flag 1191 on, 1415 clear, a missed Shadow listed; every 100 ticks a roll (rand % 32 < 16 up, < 24 down); level 9 -> APPEAR (0x80295F78: weighted PYRITE 3 / REALGAM 3 / spots A-C 1, the flag 993 / 2257 / 1004 and room 113 / 59 / busy-spot rules), 16004 "MIROR B. may have appeared!"; present 1000 ticks or story 740..790 -> leaves, 16005. The esaba_* / M2_enter_1F / D4_tower_1F_1 scripts field him from value 1452. Needs the V35 table (below) |
| 43.64 | `XdPost2` (native override) | FROM CODE 0x801C265C -> 0x8014BFA8: the count of in-use DDPK rows. The port returned the PARTY COUNT (Xd20Story), so every "all snagged / all purified" test (Hexa's, MIROR B.'s under_taker clearing 1191, complete_relive_all, M6_crab, D6_dome ev_last_fight ...) passed far too early. FITTED: a row counts when its +0x04 names a POKeMON (+0x03 bit 7 not in the cache) |
| V35 CANDIDATE | `src/xd/XdMiror35Import.lua` (not hooked) | common_rel slot 0x804E87FC (MIROR B.'s 0x6C-byte table: every / up / down / mod / max / stay, flag / value ids, milestone rows 72 / 80, seven places) -> `xd_mirorb35.lua`. Bump: one line in XdImport after Xd34Import. Also wanted: DDPK +0x03 and +0x15. Kit-only proof: kit xd29s `toolsP/mirorb35.lua` wrote it into appdata33. **DONE in cache 35** (xdcache35, 2026-12-25): hooked, plus DDPK +0x03 (`used`) / +0x15 (`miss`) in xd_battle4; shared_xd35 <!-- xdcache35 --> |
| tests | `tests/xd_post2_missed_test.lua` (35) | the miss rule, list, picker, teams, rounds, appear rules, the decoder |

<!-- xdpost2 -->

## XD-POSTGAME-3 (2026-12-25): MIROR B. met, snagged, purified; battle 115 at PYRITE / REALGAM (cache 35, no bump) <!-- xdpost3 -->
| piece | where | what |
|---|---|---|
| POKe SPOT meeting | (data; checked) | 1452 = 90 + entering esaba_A runs TRUDLY 55001/55002 -> battle 423 (kind 16): Story deck trainer 2 + 2 x tier + rand 2, + missed Shadow. Snag -> state 3, purify -> 4 (kit xd29s x2d) |
| full-party snag | `Xd6Field` B19.snagged hook | a snag sent to the PC had no heart gauge (heart / heartMax nil -> Xd7Heart.act no-ops, never opens / purified); the hook now also scans st.boxes |
| COLOSSEUM lobbies | (data; checked) | preprocess: 1450 == 9 and 1452 == 119 (M2_out) / 58 (D4_out_2) -> flag 1415, TRUDLY / FOLLY (134 / 135). PYRITE reception = link 3 (method 3, info_reception_talk; talk_191_info is empty); REALGAM = talk_107_info. Battle 115 first, then the knockout rows |
| 42.23 | `XdPost2` (native) | the knockout's battle field (31 PYRITE / 33 REALGAM) for battle 115's stage + deck (was unported: REALGAM's MIROR B. ran on the PYRITE COLOSSEUM stage). XDPOST3_FIELD=0 = before |
| 40.28 code 0x2D | `Xd8Field` | an item's name (the COLOSSEUM prize line printed the id "319") |
| tests | `tests/xd_post3_boxsnag_test.lua` (11), `tests/xd_post3_field_test.lua` (10) | boxed snag gauge + missed -> snagged -> purified; 42.23 field / deck / restore |

## XD-POSTGAME-5 (2026-12-27): the BATTLE CD player, the BATTLE SIM lessons, deck POKeMON's held items (cache 40; NEXT CACHE candidate xd_bcd41) <!-- xdpost5 -->
| piece | where | what |
|---|---|---|
| BATTLE CD table | `src/xd/XdBcdImport.lua` (NOT hooked: NEXT CACHE candidate, writes `data/generated/xd_bcd41.lua`) | FROM CODE: common_rel slot 0x804E89D4 (count r13 - 0x7450), 0x3C-byte rows (68 on the USA disc): +0x00 group bits (0x40 / 0x80, the REALGAM CD shops 16 .. 18), +0x01 the TURN LIMIT (0x801EF240 / 0x80209480), +0x02 style, +0x04 u16 field (0x8020CA8C, kinds 14 / 15), +0x08 / +0x0C the Virtual-deck sides (CD n = trainers 2n+1 "VdiskNN_p" / 2n+2 "_e"), +0x10 title, +0x14 / +0x18 description ids, +0x1C the CLEARED flag (1789 + n - 1). Row 0 = the opening sim, 56 .. 67 = the HQ LAB lessons; + the lesson list (slot 0x804E8804: u16 rows 56 .. 67, 0 = EXIT) |
| CD player 38.51 / 38.52 / 38.53 / 38.60 | `src/xd/XdPost5.lua` (installed by `Xd28Post`, `XDPOST5=0` off) | FROM CODE (class 38 table 0x8040BD90; CD state 0x8043B070: +0x08 mode, +0x17 the CD, +0x18 the result): 38.51 the CD menu (floor 0x389), 38.52 the CD, 38.60 the CD battle (kind 14, 0x801F19CC (0xE); result 0x801F0E94), 38.53 the result. PORT: the choice box lists the bag's CDs (key items 533 + n) as "BATTLE CD nn" (the titles are textures uv_str_disk_00/01, in no message table); the battle is a synthetic row of the sim kind (the "_p" team, no EXP); turn limit: lost when `limit` turns end with the foe up; the cleared flag set on a win (FITTED: the floor code's setter not traced). Kit run p5b: D4_tower_1F_3 talk_112_info -> CD 07 -> MACHAMP lv 20 vs AGGRON lv 50 on field 59 -> 58115 / advice 58125 / 58093 |
| BATTLE SIM lessons 40.57 | `XdPost5` | FROM CODE (0x801C374C -> 0x8005EEC8): window 0xB8 of the lesson rows' titles (57001 ..) + EXIT (57038); pick k -> k, EXIT / B -> -1; it sets battle 13 (0x801F19CC (0xD), kind 14) and the record's CD row (0x801F14C8); kinds 14 / 15 with a CD row take its sides and field (0x8020CA8C). M5_labo_2F ev_tutorial_flght_menu then 42.17 (13) / 42.18. BUG FIXED: the port fought battle 13 as stored (Vdisk01_e vs the player's own party, EXP given; kit run p5c); now the lesson row's Tutor teams in the sim kind (run p5d: RATTATA lv 10 vs MAKUHITA lv 8, then 57032 / 57058 / 57079; sheet kit `out/xdpost5_p5d_lesson.jpg`). The CD battle is likewise battle 14 (kind 15) + the CD row |
| held items | `XdPost5` (wraps `XdBattle.trainer`, `XDPOST5_ITEMS=0` off) | FROM CODE: the trainer builder gives DPKM +0x04 (0x801FBD44 -> 0x801FC210 0x80140A5C (mon, item, 1)); the port gave none. USA disc: Virtual 49 / 278 rows, Colosseum 169 / 318, Imasugu 78 / 80, Story 24 / 822 |
| not done | | the CD menu's own screen (floor 0x389 textures disk_vs / disk_clear / disk_miss), the CD shop swap 0x80063334 (shops 16 / 17 / 18 by the first three CDs' cleared flags), the CD unlock sources audit, gates, the full REALGAM knockout, the 16004 capture, Dolphin footage |
| tests | `tests/xd_post5_test.lua` (33) | row reader, owned list / labels, battle row, turn limit, natives (menu, battle won / lost, flag), lessons + sim field, held items |
## XD-POSTGAME-6 (2026-12-27): the knockout's prize money, the REALGAM CD shop swap, the CD cleared-flag setter (cache 41, no bump) <!-- xdpost6 -->
| piece | where | what |
|---|---|---|
| knockout prize total 43.31 / 43.32 / 43.33 | `src/xd/XdPost6.lua` (installed by `Xd28Post`, `XDPOST6=0` off) | FROM CODE (class 43 table 0x8040BE60): 43.31 = 0x801C8194 value 0x319 (793) get, 43.32 = 0x801C816C set, 43.33 = 0x801C8128 add. The battle's prize command 0x8021A790 adds a bank kind's prize (battle kind +0x0A: kinds 3 / 5 / 6 / 7, factor 4) to value 793 instead of the wallet. M2_enter_1F / D4_tower_1F_1: info_reception_talk 43.32 (0) after 50454; colosiamu_result (flag 1852) 43.31 -> 40.28 code 75 -> 50457 "prize money of $..." -> 43.29 pays. BUG FIXED: 43.31 / 43.32 were unhandled and `Xd24Story.pay` only logged the banked prize, so the PYRITE / REALGAM prize line said $0 and paid nothing. Real app (kit xd29s run p6c, aids: the warp + the talk call): REALGAM's four battles 71 / 72 / 73 (kind 3) / 74 (kind 5) banked 1920 + 1600 + 2400 + 2400 = 8320, then 50457 / 50458 (TM49) / 50461 and the wallet +8320 |
| REALGAM CD shop | `XdPost6.installShop` (wraps `Xd20MenuMart.open`) | FROM CODE 0x8006314C: shop id 16 is replaced by 0x80063334: shops 16 / 17 / 18 (ids at 0x803C25B4), each list's first three items - 533 = CD numbers, 0x8028C010 = CD row +0x1C cleared: any of shop 16's uncleared -> 16, else shop 17's -> 17, else 18. USA disc: 16 = CDs 2 / 3 / 4, 17 = 9 / 13 / 17, 18 = 25 / 26 / 30 |
| CD cleared flag | (traced; `XdPost5` comment) | the battle's end 0x80209138, won branch: 0x801F1E80 (battle 14 / 15 with a CD row 0x801F14D8) -> 0x8028BFB8 (row, 1). The lessons (battle 13) never set it. The port's set-on-win matches |
| gates | (scripts; checked) | REALGAM talk_107_info: flag 2257 clear -> 33036 (closed); the rest is data the port runs. MT. BATTLE D2_pc_1F's unported 40.35 / 40.77 / 40.78 are XD-CUTSCENES-10's class-40 talk natives |
| CD sources (partial) | (kit xd29s `toolsP6/cdsrc.lua`) | 33 / 50 found: shops (9), treasure boxes (16), room scripts' 43.26 (8). CDs 14, 15, 21, 22, 24, 31, 34-41, 43, 45, 48: no direct source found yet |
| tests | `tests/xd_post6_test.lua` (29) | natives, bank vs wallet, reception -> result, the shop pick, the Mart wrap, the off switch |

## XD-POSTGAME-4 (2026-12-27): a trainer whose Shadow POKeMON is already gone; trainer rows checked (cache 40, no bump) <!-- xdpost4 -->
| piece | where | what |
|---|---|---|
| trainer rows | (data; checked, kit xd29s `toolsP4/teams.lua`) | ZANGOOSE = DDPK 30 (flags 128) in Story trainer 147 (battles 349 / 441, slot 0); DRAGONITE = DDPK 80 (flags 0) in trainer 221 `mirabo_555_d_05` (battle 422: five LUDICOLO lv 57 + DRAGONITE); the Cipher Lab rows 3-7 / 14 (flags 0) in trainers 33-38 (240-245), 112-117 `M1_25x` (314-319) and 203-208 (404-409, lv 50). All come from the disc's deck rows at run time (XdBattle.trainer's mask rule) |
| battle record 42.27-42.35 | `src/xd/XdPost4.lua` (installed by `Xd28Post`, `XDPOST4=0` off) | FROM CODE (class 42 table 0x8040BB10; record 0x804A1710): 42.30 (+0x0A/B/C), 42.33 (mode +0x0D, trainer = the argument's low byte +0x0E), 42.35 (+0x10); getters 42.27/28/29/31/32/34. The setup 0x801FAC88 / 0x801FAA5C: a Shadow slot whose record is state >= 2 is left out (+0x10 = 1), or becomes trainer +0x0E's POKeMON in the same slot (mode 1; trainer 0 = left out), or (mode 2) the whole party is trainer +0x0E's. 42.16 / 42.17 take the record for their battle; the runner clears it after |
| GREEVIL | (script; real app) | D6_dome_2F ev_last_fight: 42.33 (1, 65737 -> 201) before 42.16 (402): GREEVIL's six Shadow POKeMON (trainer 200) - one already snagged comes as trainer 201 (`D6_999_03`)'s POKeMON in that slot, lv 50, plain. The port fielded the snagged POKeMON again as a Shadow POKeMON. Kit run p4a: "sent out MANECTRIC and SWELLOW!" then Shadow EXEGGUTOR (rows 75 / 78 gone by HARNESS AID). FITTED: the replacement's Shadow id (trainer +0x0E's slot 0) only when that slot is a Shadow slot |
| snag-fail lines | (checked) | DOL 0x802F9048 = { 20444, 20445, 20446, 20447 } by checks passed (20445 "Oh, no! That one looked like it was securely snagged!"), wild 0x802F905C = { 20444, 20474, 20475, 20447 } - `Xd60Catch` already has both |
| battle 423's floor | (code read) | 0x8020C9B0 replaces the row's field (row +0x06 from the field record +0x04) only for battle kinds 14 / 15; kind 16 (423) keeps its row's field 46. Dolphin footage of a POKe SPOT meeting still wanted |
| REALGAM prize | (scripts; real app, kit run p4e) | D4_tower_1F_1 colo_control by value 1780: after the knockout (1780 = 2) link fn 1437 queues 43.20 = D4_out_2 carpet_move_2 (10) and moves to D4_out_2 (TRUDLY / FOLLY's BATTLE CD grumble there); on control the carpet brings the player back and colosiamu_result gives 50457 (money) / 50458 (item, TM19) / 50461. Works in the port - XD-POSTGAME-3's "no prize lines" was its harness stopping in D4_out_2 |
| MIROR B.'s rounds | (real app, kit run p4e) | walking (the POKe SPOT tick = walked distance) with 1450 = 8 (HARNESS AID): roll -> appears at 91 (esaba_B); there FOLLY / MIROR B. 55011-55016 and battle 423 |
| tests | `tests/xd_post4_test.lua` (20) | plan per mode / skip / state 2-4, apply on a stand-in deck, natives + 42.16 + battle start |
## XD-POSTGAME-1 (2026-12-24): MT. BATTLE past AREA 3, the 100-win run's rules and BATTLUS' prize natives; post-game inventory (cache 33, no bump) <!-- xdpost1 -->

| Piece | File | What it does |
|---|---|---|
| 43.55 / 43.56 | `src/xd/XdPg1Mt.lua` (installed by `Xd28Post`, `XDPOST1=0` off) | FROM CODE (0x801C8530 / 0x801C835C): the rest room's preprocess snapshots the party (fields 0x6E / 0x6F per slot into values 2312 .. 2323); its postprocess asks 43.56 = 1 when the party differs (any order) -> flag 801 = "changed your POKeMON" (no 100-win prize). FITTED: the two fields are not decoded; the port uses the personality's halves |
| 43.60 | `XdPg1Mt` | FROM CODE (0x801C8650): every party member's 100-win RIBBON (0x802922FC) -> `m.ribbons.mtBattle` (no ribbon screen in the port) |
| 43.52 | `XdPg1Mt` | win_100's PC test: 0 = the PC has room (8 x 30, `Xd20Chamber.toBox`) |
| 43.37 (gift) | `XdPg1Mt` | FROM CODE (0x801C86D0, jump table 0x8040C274): ids 12 / 13 / 14 = CHIKORITA (ANCIENTPOWER, TACKLE, GROWL, FRENZY PLANT) / CYNDAQUIL (REVERSAL, TACKLE, LEER, BLAST BURN) / TOTODILE (CRUNCH, SCRATCH, LEER, HYDRO CANNON), lv 5; party slot, -1 = the PC (31308), -2 = none. Ids 1 .. 11 (the other gift POKeMON) not ported |
| tests | `tests/xd_post1_mtbattle_test.lua` (22) | snapshot / change (order, add, remove, swap), ribbons, PC room, the three gifts, full party -> PC, full PC |

The 100-trainer run FROM THE SCRIPTS (D2_pc_1F, D2_valley/magma/cloud, D2_rest_1..9, D2_crater_colo): ten AREAS =
valley_1..3, magma_1..3, cloud_1..4 (cloud_4 has nine booths, wins 91 .. 99); the 100th = BATTLUS (talk_400_batorasu,
battle 215, 2000 x 0.85^(43.53) coupons). Value 1478 = wins, 1433 = AREAS offered at the desk's CONTINUE (31054 .. 31063);
a lost battle sets 1459 and sends the player to the desk (floor 21). After each AREA: coupons, then 31310 "TELEPORT back?"
(NO = walk on). Each rest room: "cleared AREA n" + its TM (rest_3: TM34), an old man who lets the player on only with the
area flags 2290 .. 2292 (set by the rest rooms of the same run), a save. CONTINUE from an AREA > 1 sets 801 too. win_100:
801 clear -> 31293 / 31294 / RIBBONS / the choice of the starters not yet taken (flags 1469 .. 1471, no cancel 31298) /
43.37; 801 set -> 31313.

Played (kit `xd29s`, runpg.ps1 = cache 33, story-990 save restored after each run): run pg2 - HARNESS AID 1433 = 3 (logged),
CONTINUE AREA 3, ten booths won, NO to TELEPORT, walked on: D2_rest_3 ("You have cleared AREA 3!", TM34) -> AREA 4 (magma_1)
.. AREA 8 (cloud_2) all won (1478 = 80), rest rooms 3 .. 8 each passed, coupons 14000 -> 16487; stopped by the frame cap in
cloud_3. Sheet kit `out/pg1/pg1_mtbattle_walkon.jpg`. The old man's 31316 ("cleared all of AREAS 1 through 3") showed at
magma_1 because the aid skipped the area flags (game-faithful); the kit driver's link walk went past him - whether his body
blocks a real player in the port is NOT checked.
Run pg5 - HARNESS AID (logged): 1478 = 99, flag 801 cleared, jump into D2_crater_colo: BATTLUS (battle 215, a double, six
POKeMON incl. LATIOS, LATIAS, METAGROSS, SLAKING) WON, "received 754 POKe COUPONS" (2000 x 0.85^6), 31293 / 31294, "party POKeMON
received RIBBONS" (43.60: 6), "Choose one of these POKeMON" -> CYNDAQUIL (43.37(13) -> -1, the party was full: "transferred to
the PC", box: CYNDAQUIL lv 5 179/33/43/307), flag 1470, 31309, back at the desk 31081 "Congratulations on your 100-win
streak!". Sheet kit `out/pg1/pg1_battlus_prize.jpg`. The desk's CONTINUE list ("cleared up to AREA n", 31053) offers
AREA 4+ only with flag 2284 (the old man passed), not from 1433 alone.
Seen, not changed: the port's 40.16 (Xd23Story) adds a YES / NO after "Choose one of these POKeMON" (the game's YES / NO
belongs to 40.21; win_100 goes straight to the 40.29 list); natives 46.16, 43.51, 47.17 not modelled in this flow; 39.17's
extra argument (win_100's jingle 974 for sound_start) is not passed to the spawned room function.
**Post-game inventory** (kit toolsP/sh2.txt, from the DDPK + Story deck): 83 Shadow rows; the kit save (story 990) has 53 seen,
6 snagged, 5 purified (the harness story). Rows with re-fight trainers in the data: 3 .. 7 and 14 (the D1 Cipher Lab six:
D1_10x_d_01 battles 240 .. 245, M1_25x_d_03 314 .. 319, D1_10x_d_05 404 .. 409); 30 ZANGOOSE (battles 349 / 441); 80 DRAGONITE
(MIROR B. mirabo_555_d_05, battle 422); 81 TOGEPI (haihu_01, no battle row = a distribution). How the game returns missed
Shadows (the DDPK +0x00 flags byte 0 .. 128, MIROR B.'s radar / POKe SPOTs, Citadark) is NOT read yet. ORRE COLOSSEUM: sets
0 .. 6 and EAGUN's seven awards were played in rounds 29 / 32 / 33 (1730 = 7 is the end of talk_128_logan's list).

<!-- xdpost1 -->
## Round 32 XD-STORY (2026-12-23): level-up moves in battle; MT. BATTLE's booths; the ORRE COLOSSEUM's sets (no cache bump) <!-- xd32s -->

| Piece | File | What it does |
|---|---|---|
| level-up moves | `src/xd/XdBattle.lua` (`XB.giveLearn`, `-- xd32s`) | XD's learnsets (xd_r10 `learn`) where Battle19.learnable reads them (`f._battle19.learn`). Before, a level-up in an XD battle taught NOTHING (the table had no learnsets in XD): Mt. Battle, DEWGONG grew to 17 and ICY WIND (196) never came. Now: "is trying to learn ICY WIND" / "can't learn more than four" / "Delete a move to make room..." (Battle20's forget menu, XD's fight lines 20008 .. 20013) / "forgot SURF" / "learned ICY WIND!" |
| integer coupons | `src/xd/Xd10Field.lua` (43.63), `src/xd/XdFieldScripts.lua` (40.28) | the natives read an int (a float cut toward 0): Mt. Battle's area prize 200 x 0.85^n had shown "received 75.429915819512 POKe COUPONS" and left a fractional total; now "received 75 POKe COUPONS" (played, m1) |
| tests | `tests/xd_round32_story_test.lua` (9) | the learnset hand-off (before / after, the Shadow rows kept, no table), the forget menu for a member with four, XD's fight ids |

Played (kit xd29s, appdata29 = shared_xd29, story-990 save):
* MT. BATTLE: the driver walks each `booth_battle_N` plane (in front -> behind; the other side when nothing fires). AREA 1 =
  ten double battles (rows 116 .. 125), game value 1478 counting 1 .. 10, VANDER "cleared AREA 1", 75 coupons, then the
  TELEPORT question. The desk: NEW = AREA 1; CONTINUE -> "cleared ... the first three AREAS. Which AREA?" (mtbtl_menu_3).
  HARNESS AIDS (logged): one member set to one EXP point below a level (LV=auto: the next level with a new move).
* ORRE COLOSSEUM: the set list is the game's (value 1730 = sets open; "?????" = the next set, selectable); after a new
  set, MR. EAGUN's award (35548 -> talk_128_logan: TM27 for SNATTLE's set .. TM47 for ARDOS') and 1730 + 1. Run c5:
  sets 1 .. 6 (LOVRINA, SNATTLE, GORIGAN, CHOBIN & ROBO GROUDON, GONZAP, ARDOS) all won 4-0, 1730 = 6, checkpoints
  `ckpt/ckpt_r28_colo3..6.lua`; the seventh ("?????", rows 111 .. 114) lost in its final round (retried). The driver:
  the four highest levels, the first move, the first target; the list opens on the remembered row (40.29's cursor).
* MT. BATTLE AREAS 1 .. 3 cleared (run m4: 30 zones, rows 116 .. 145; AREA 2 / 3 entered by CONTINUE -> "Which AREA?" ->
  ABRA's TELEPORT). AREA 4 on is not offered at the desk ("the first three AREAS"): reached by walking on from AREA 3
  through D2_rest_* (the driver teleports back instead) - not done.
* Doubles HUD vs Dolphin (kit xd31d d395g1..3, sheet `out/r32_hud_sheet.png`): the port has no mark on the targeted foe
  (Dolphin: its HP box outlined red, the move list dimmed); a "Turn 1" box between the HP boxes (not in Dolphin's story
  double); the ball rows below the second box (Dolphin: above the first). -> XD-MENUS / XD-BFX. The in-battle "Delete a
  move" step is Battle20's (plain YES / NO words and a move list in the port's skin), not XD's windows / the xd35 picker.
* D7_out's camera: read (FORMATS round 32), not changed. NOT done: POKe SPOTs (60.17 = 0: no wild POKeMON comes - a
  feature to build, not a drive), the remaining Shadow POKeMON.
* Seen, not changed: Battle19.expEvents pays the members standing when a faint plays, so a member sent in during the turn
  gains EXP for a foe it never fought (Orre set 4: FORRETRESS for SWELLOW).

## Round 31 XD-STORY (2026-12-23): doubles by the row; D7_out's walls; MT. BATTLE entered (cacheVersion 29, no bump) <!-- xd31s -->

| Piece | File | What it does |
|---|---|---|
| single / double | `src/xd/XdBattle.lua` (`XB.doubleOf`, `-- xd31s`) | a battle is DOUBLE when its row's style byte (+0x02) is 2 (Dolphin, kit xd31d: battle 395 patched into the opening's battle start -> "CIPHER ADMIN ARDOS sent out SWELLOW and ALAKAZAM!"); a caller's opts.double wins (Xd29Colo); a wild POKeMON is single. 429 rows are style 2 |
| opaque vertex alpha | `src/colosseum/render/CmdlMesh.lua` (`CM.lowAlphaOpaque`, `CM.opaqueVertexAlpha`, `-- xd31s`) | an opaque (non-XLU) part's vertices with alpha < 0.3 get alpha 1 at load: the GX ignores an opaque material's alpha, the port's opaque cut (0.3) had discarded D7_out's walls / pillars / cliffs (vertex alpha 0, render mode 0x4012) -> black holes. Texture alpha still cuts. `CM.OPAQUE_ALPHA = false` turns it off |
| tests | `tests/xd_round31_story_test.lua` (11) | the style rule + overrides; one POKeMON a side in a double; the vertex-alpha scan (opaque vs translucent parts) |

Played (kit xd29s, appdata29 = shared_xd29): battle 395 from story 990 (harness start, r24b): "sent out SWELLOW and ALAKAZAM!" /
"Go! ZANGOOSE and DEWGONG!" as Dolphin; won. D7_out (r24M): the pillar and walls drawn (sheet r31). MT. BATTLE (r24T): D2_out's
postprocess opens the knockout battles (flag 1487) when the player leaves D2_out for the WORLD MAP at story >= 310 (the 990
save had never done so: "will be resumed once the rookie training session is over") - after a map trip the desk runs
mtbtl_chart (YES -> NEW) and warps to D2_valley_1; trainer 4's battle 119 won. HARNESS AID (logged): TEDDIURSA set to lv 29,
one EXP point short of 30, moved first -> "grew to Lv. 30!" -> evolved into URSARING (xd25). The xd35 move picker did not show
(URSARING learns nothing at 30). NOT done: the rest of the valley (the driver talks to trainers; the knockout run is walked
through the booth planes, not driven yet), the ORRE COLOSSEUM sets 1 .. 6, the POKe SPOTs, the remaining Shadow POKeMON.
D7_out's camera in the port stands much closer than Dolphin's (d7a vs m7) - not looked at.
## Round 30 XD-STORY (2026-12-23): SUMMARY on the choose-four screen; D7_out's black areas traced; doubles not settled (cacheVersion 28, no bump) <!-- xd30s -->

| Piece | File | What it does |
|---|---|---|
| SUMMARY | `src/xd/Xd29Colo.lua` (`-- xd30s`) | a member's SUMMARY opens the summary screen itself (Xd38Summary.overlay, as the PURIFY CHAMBER's menu does): its pages, B's fade back to the list; pad left / right, touch (tap = next page, left fifth = B). The facts panel stays only as a fallback |
| tests | `tests/xd_round29_story_test.lua` (+3: 37) | SUMMARY -> the overlay on the member, keys routed, B back to the list |

Played (kit xd29s, `ckpt_r29_story990_title`, run p11): ENTER -> LOVRINA -> the screen -> ZANGOOSE's SUMMARY (page 1, page 2 "POKeMON STATUS") -> B -> the picks -> set 0 won again (35550).
**D7_out's black areas** (kit runs m1 .. m6, FORMATS "Round 30"): NOT a material / texture / culling / hidden-joint fault. With the
clear colour made magenta the black turns magenta: nothing is drawn there - holes in the room where buildings stand (their
shadows are baked into the floor texture). The room DAT (D7_out.fsys entry 5, the archive's only model) decodes fully
(5 sets, 31 joints, 54 PObjs, no HIDDEN / INSTANCE joints, no decode errors); painting all 47 room materials, hiding parts
46 / 47 (the untextured dark-purple 50 % layer, rm 0x60006001), hiding both props, or turning culling off leaves the holes.
The floor row (rid 89) names only that archive. Where the game's buildings come from is NOT found yet (next: the 0x1C
character table / the floor's model objects, a common archive, or a camera that never looks there in the real game -
needs a Dolphin look at D7_out, no state exists).
**Singles / doubles** (FORMATS "Round 29"): by the code, active POKeMON a side = map(+0x01) x battle +0x02, and 429 story rows have
+0x02 = 2. The one Dolphin reference (the opening sim, style 2) is 1 vs 1 with ONE POKeMON a side, so it cannot decide. The
deciding test: bfx1's battle-start patch (0x801C7F50 = li r26, id) with a style-2 row whose foe has several POKeMON (ARDOS 395:
0x3B40018B) from state s6r, and look whether two come out. Not run: another agent's Dolphin was running (one Dolphin at a time).
Story battles stay single until then.
Also checked: the corrected deck ids resolve Mt. Battle (battles 116 .. 215: deck 2 "Hundred" N001 lv 9 .. N100 lv 70) and the
Pyrite colosseum rows (deck 6 P11 .. lv 20) - not played. Not done: sets 1 .. 6, Mt. Battle, POKe SPOTs, the remaining Shadow
POKeMON; the xd35 move picker (no natural evolution in these runs).
## Round 29 XD-STORY (2026-12-23): the ORRE COLOSSEUM's battles - the choose-four screen, doubles, results, coupons, EAGUN's titles; the deck numbers (cacheVersion 28, no bump) <!-- xd29s -->

| Piece | File | What it does |
|---|---|---|
| 43.39 / 40.72 / 40.74 | `src/xd/Xd29Colo.lua` (installed by Xd28Post, `-- xd29s`) | FROM CODE (FORMATS "Round 29 (XD-STORY)"): 43.39 heals the party (0x8013F594 each, no jingle); 40.72 (battle) = process floor 906: the choose-four screen, then the battle with the four entered members against the deck row's first four, DOUBLE; 40.74 = its result (2 / 3) |
| the choose-four screen | `Xd29Colo` (`newScreen`) | the room's own lines: 35533 (the list), a member's menu ENTER / SUMMARY / CANCEL or CANCEL ENTRY / SUMMARY / CANCEL (0x802EBB5C), 35537 + YES / NO when four are entered; B takes the last pick out. RECONSTRUCTED layout (XD's fonts and faces, the port's panels; no Dolphin reference near the post-game) |
| 40.70 / 40.71 | `Xd29Colo` | window 0x102 = the coupons, drawn over the field while open (the count from 43.63's total; RECONSTRUCTED look) |
| 35.73 mode 14 | `Xd29Colo` (wraps 35.73) | the line, then 0x80121668 (4, item, n) = Xd21Box.give: EAGUN's set gifts (array 0x201: TM06 for the first set) |
| doubles | `XdBattle` (`-- xd29s`: `XB.nextOpts` = { double, members, foeMax } for one start) | BattleRules' doubles (Colosseum's) with XD's HUD (Xd26Hud's doubles boxes); the story's battles stay single (the style byte does not tell them apart: FORMATS) |
| the deck numbers (port bug) | `XdBattleImport.DECK_IDS`, `XdBattle.data` (`-- xd29s`) | FROM DATA: the DECK header's +0x08 - 2 Hundred, 3 Imasugu, 5 Bingo, 6 Colosseum (was 2 Colosseum, 3 Hundred, 5 Imasugu, 6 Bingo): the ORRE COLOSSEUM, the Pyrite / Mt. Battle rows had no foe. A cache-28 doc with the old table is corrected at load (no bump) |
| tests | `tests/xd_round29_story_test.lua` (34) | the constants, the rows' set / round, the picking, the heal, the screen's keys, 40.72 / 40.74 on a stand-in host (doubles, four a side), mode 14, the deck ids |

**The "?????" set is the game's.** talk_101_info builds the set list from value 1730 (the sets EAGUN awarded): none yet =
"?????" (set 0) + CANCEL; after the first award LOVRINA (set 0) + "?????" (set 1) + CANCEL (FORMATS).

Played (kit `scratch_claude/xd/xd29s`, cache 28, from `ckpt_r28_story980`): the desk's first visit (the rules), ENTER -> 35521 YES
-> the walk in -> **the choose-four screen** -> battle 87 DOUBLES (HUNTER GREEL's PARASECT / BRELOOM / SLOWBRO / JYNX, lv 60) -
LOST (the kit's party lv 42 - 60; then with the kit's logged LEVEL AID +4 / +25 still lost: BRELOOM's FOCUS PUNCH) -> the
result's 35545, the party healed (43.39). With the LEVEL AID to lv 100 (HARNESS, logged) and the driver choosing targets
(HARNESS): set 0 = battles 87 .. 90 WON (35572 / 35573 / 35574 between them) -> 35546, 35547 "500 POKe COUPONS" (coupons 500),
35548, mail 16 (35570) -> **story 990**. EAGUN (talk_128_logan): 35503, the title "LOVRINA Fan Club Member No. 1", LOVRINA's
letter 35553, the gift TM06 (54005), value 1730 = 1. Checkpoints: kit `ckpt/ckpt_r29_story990_award` (EAGUN's award waiting),
`ckpt_r29_story990_title` (after it). Sheets: kit `out/r29_colo_sheet.png`.
Not done: sets 1 .. 6 (the same code; not played), the rest of the post-game (Mt. Battle - its deck now resolves -, the
POKe SPOTs, the remaining Shadow POKeMON), the summary from the screen's SUMMARY row (a panel of the member's facts, not
the summary screen), what makes XD's story battles single (FORMATS), the xd35 move picker in play (no member evolved).
## Round 28 XD-STORY (2026-12-22): 900 -> the ending, the staff roll, the post-game's 980; Shadow LUGIA's own model (cacheVersion 27, no bump) <!-- xd28s -->

| Piece | File | What it does |
|---|---|---|
| the ending | `src/xd/Xd28Ending.lua` (Xd24Story `-- xd28s`) | 38.49 to floor 183 (FORMATS "Round 28 (XD-STORY)": a floor row with three start.dol functions, no room): the screen black, THP 0x8EB `ending` (no skip), then from floor 0x4A: value 0x8EA set -> floor 0x8C entry 0, else the menu floor 927 = the save question (0x3C38 YES / NO, NO -> 0x3C39 YES / NO), THP 0x7DD `staffroll` (sound 0xE0 from 186.16 s to 193.12 s), the field. The movie is drawn 4:3 over the whole window (from f.draw: drawn from draw3d it came out black); the field is frozen except its text box / YES / NO |
| after the credits | Xd28Ending | RECONSTRUCTED: the field = the restart spot ev_last_fight set (38.21: floor 138 M5_apart_1F, entry 2); the YES save is written once the player stands there (the port's save keeps the room); the card's "overwrite?" never shows |
| Shadow LUGIA | `src/xd/Xd28Dark.lua` (Xd24Story; Xd11Summary `-- xd28s`; XdBattleImport `-- xd28s`) | FROM CODE: species 0xF9 + an unpurified Shadow id (0x8014AEB8) -> species-model row 0x1A1 = pkx_darklugia (battle 0x80205744, field / menus 0x80140004, party 0x80112294); purified -> pkx_lugia. The import now keeps rows to 0x1A1 (next import); until then the archive is found by name in the cache's models |
| tests | `tests/xd_round28_story_test.lua` (34) | the constants, both branches after the movie, the question loop, the 0xE0 window, the rectangle, the flow on stand-ins (the restart spot, the save after the arrival, the lab branch), the dark model rule and the battle hook |

Played (kit xd24s, cache 27, **no level aid**): `ckpt_r24_story900` -> ARDOS 395 (lost once: the kit's driver let a 1-HP lead fight; won on the retry) -> the dome's door scene, then the door again (a driver gap: the walk to the link ran the scene) -> 910 (D6_dome_1F ev_desugorudo) -> 920 -> ELDES 398 won (940) -> GOLIGAN 396, GREEVIL's Shadow LUGIA 401 won, GREEVIL 402 (lost, won on the retry) -> the last scene (35078 .. 35103) -> 970 -> **the ending, the save question (YES), the staff roll, M5_apart_1F** -> 980 (EAGUN, M5_out talk_128_logan). STOPPED at 990: D7_out (the post-game's ORRE COLOSSEUM), whose gate says "Please don't go any farther" - not yet read. Checkpoints (kit `ckpt/`): `ckpt_r28_ardos_won`, `ckpt_r24_story910` .. `950` (950 holds 970), `ckpt_r28_story950` / `960` / `980` (run f3: 960 = home after the credits, 980 = the post-credits beat). The movies verified at SPEED 1 (run e1): both full length (1833 / 5935 frames, 640 x 480, 32 kHz stereo, audio within 0.2 s of the picture), port frames = the disc's THP frames decoded by PIL (`out/r28_ending_sheet.png`, mean difference <= 1.1 / 255). Shadow LUGIA before / after: `out/r28_darklugia_sheet.png`. No Dolphin state exists near either.
Not done: XD001's FACE (the disc's poke_face `face249dark` is not imported: Xd8Import takes faceNNN only - "For the next cache bump"); the xd35 move picker was not reached in play (no member evolved in these runs; the kit driver answers it: the weakest move); D6_dome_1F's healing machine (tako_machine) is not used by the kit's driver (it flies to PHENAC).

## Round 26 XD-STORY (2026-12-22): purification played - the chamber's step rule from code, the purified evolve (cacheVersion 26, no bump)

| Piece | File | What it does |
|---|---|---|
| the chamber's step | `Xd20Chamber` (`C.STEPS_PER_DROP` / `BASE` / `SE` / `NEUTRAL`, `-- xd20 (r26 story)`) | FROM CODE (0x8028D11C / 0x8028D8B8 / 0x8028DDBC, FORMATS "Round 26"): every 160 steps a set's Shadow POKeMON's heart goes down by the set's TEMPO = BASE[n] + per ring link SE[n] / NEUTRAL[n] (n = 1..4 POKeMON round it); once one is open the later sets wait. Round 20's rule (the heart down by 0..8 every step) was about 50 x too fast. The FLOW (the Shadow POKeMON's direction) is not ported |
| type links | `Xd20Chamber.effFor` | the best of both types against both types (the code's 2 x 2 pairs) |
| after a purification | `Xd25Evo.queuePurified / tick` (XS.step) | the purified member's moves restored (Xd22Story.repair: the purification wrapper's own restore had no battle data in a run that had not fought yet - seen in play: the Shadow moves stayed) and the evolution check once the field is free (the released EXP's levels) |
| `Xd21Story` (one tagged line) | the purification wrapper loads the battle data when the run has none (the growth row for the EXP release) |
| heart actions | (round 7, unchanged; FORMATS "Round 26": every caller listed) | battle send-out 0, the party's 256 steps 1, CALL 2, scents / colognes 4 (0x800A5180) |
| tests | `xd_round20_story_test` (updated to the disc's rule), `xd_round25_story_test` (+2: the purified evolution queue) | |

Played (kit xd24s, cache 26, no level aid): from `ckpt_r24_story890` the party's four Shadow POKeMON went through the PURIFY
CHAMBER (M5_labo_1F; the chamber screen's PLACE / PURIFY picks done by the driver - HARNESS, logged; the walk counted as steps):
ZANGOOSE (heart 1400, set with EEVEE + TEDDIURSA, TEMPO 18: 1294 walk passes) purified lv 40 -> 46; PINECO / MEOWTH / SEEL
were already open from the PARTY's own walking (action 1 every 256 steps) and were purified at once: their released EXP
evolved PINECO -> FORRETRESS, MEOWTH -> PERSIAN, SEEL -> DEWGONG (scenes filmed, shots `xd24s/shots/p2_evo25_*`). Checkpoint
`ckpt_r24_purified`. Then the fort's trainers (real EXP, prize money paid: $0 -> $8914), SNATTLE beaten on the retry ->
**story 900** (`ckpt_r24_story900`). Next: 910 - ARDOS (battle 395) beat the party three times (ZANGOOSE 52, DEWGONG 48,
the rest 41 - 42); see the round's report. Not ported: the purification ceremony's hologram scene (the chamber's own
module), FLOW, the chamber screen's own PC source (the party only), the Relic Stone (XD purifies in the chamber).

## Round 25 XD-STORY (2026-12-22): evolution, the prize wrapper, the Citadark party problem (cacheVersion 25 -> 26)

| Piece | File | What it does |
|---|---|---|
| import (cache 26) | `Xd24StoryImport` (`evoRow`, `kinds[k].evo`) | the species rows' five evolution entries (+0xA6) and the battle kinds' +0x08 "members may evolve" byte; published `shared_xd26` |
| evolution | `src/xd/Xd25Evo.lua` (installed by Xd24Story) | after a WON battle whose kind allows it: every non-Shadow member that gained a level is checked with XD's rule (0x8014A554: methods 1, 4, 8-12, 14, 15, 16 = friendship + a key item in the bag; 2 / 3 never) and evolves through field/Evo30's scene with XD's lines (50201 / 50202 / 50203), sounds (0x3D0 / 0x3D1 / fanfare 0x3CF), the summary's .pkx models, B to stop from frame 120; the new species' moves of the level (free slots, else the forget chain with 50026 .. 50030) |
| the prize (port bug) | `Xd24Story.ensurePrize` (XdBattle.new) | Battle19 / Battle20 REDEFINE BA:next when they load at the first battle, which dropped round 24's prize wrapper: the wrapper is put back on top for each XD battle. Played: the kit's money 0 -> 1028 after the fort's trainers |
| tests | `tests/xd_round25_story_test.lua` | invented data: the import row, every method, the last-entry rule, the candidates (Shadow / purified / levelled), the moves of the level |

Played (kit xd24s, cache 26, from `ckpt_r24_story890`, no level aid): the driver now fights Citadark's fort trainers on the way
(CHAIN 900 `pre` = fort 1F .. 6F with their talks and spots, the party's order rotated as a player sets it - HARNESS, logged).
TEDDIURSA (lv 42) evolved into URSARING at its next level-up (shots `xd24s/out/r25evo_sheet.png`: 50201, the run, the new
model; 50202). STILL BLOCKED before 900: four of the six members (ZANGOOSE, PINECO, MEOWTH, SEEL) are UNPURIFIED Shadow
POKeMON (hearts 1400 .. 3200; their EXP is stored, so they never level or evolve; ZANGOOSE / PINECO in Reverse Mode) - the
kit's party never purified its snags. SNATTLE (393) and the fort's ELECTRODE trainer beat this party. Next: purification
play (heart gauge down by battles / walking / the Purify Chamber, then the Relic Stone, which releases the stored EXP), or
the PC box's normal members, before 900.

## Round 24 XD-STORY (2026-12-22): the 1085 door (a driver gap), the common script, the TV mesh, prize money, the whiteout byte, foe natures (cacheVersion 23 -> 24)

**cacheVersion 23 -> 24** (coordinator-approved; FORMATS "Round 24 (XD-STORY)"): real-launcher imports from the disc in
place under IMPORT_LOCK, published as `scratch_claude/xd/shared_xd24` (READY.txt; republished twice the same round: the TV
tables, D6_fort_5F). **Then 24 -> 25** (the coordinator's bundle, "For the next cache bump" above): `shared_xd25`.

| Piece | File | What it does |
|---|---|---|
| import | `src/xd/Xd24StoryImport.lua` (XdImport `-- xd20 (r24 story)` x 2) | `xd_r24.lua`: the trainer-class PAY table, the battle kinds' bank flag, the styles' trainers a side, every battle row's whiteout byte +0x04, the deck rows' +0x1E / +0x1F; `xd_scripts/common24.tcod` = the common script; the rooms whose script drives a TV (38.34 / 38.50 / 0.142: 19) get their static sets as materials of their own (models/SetHide114's lists, wrapped while the XD import runs) |
| 0.142 | `src/xd/Xd24Story.lua` (Xd22Story `-- xd20 (r24 story)`) | the common script's function id & 0xFFFF on a VM of its own (the room's natives, its own character table swapped in), the caller's other arguments, the caller waits for its end |
| modify_floor | `Xd24Story` (XS.loadRoom) | run at the floor load for the rooms whose modify_floor drives a TV (0.142 / 38.50): the houses' tv_flag_check screensavers. Other rooms' modify_floor stay unrun (as before) |
| the TV mesh | `Xd24Story.bind / frame` | 38.34's row +0x08 / 38.50's model (0x1000 + k) = room set k: the movie's current frame is those parts' image; the scene's 38.34 movie is no longer drawn over the view when it is on the mesh; screensavers drawn |
| prize money | `Xd24Story.pay` (BattleApp.next) | factor x the highest foe level x the class pay (trainer +0x05); factor 4 + banked for a kind with +0x0A set, else 1 / 2 by the style; money += prize, fight text 20023 before the battle's "finish" |
| whiteout | `Xd23Story` (`-- xd20 (r24 story)`), `Xd24Story.rowWhiteout` | the battle row's +0x04 decides (230 of 442 rows set); round 23's guess stays for a cache without it |
| foe natures | `Xd24Story.installNatures` (XdBattle.trainer) | the deck row's (+0x1E >> 3) & 0x1F for the foe's stats |
| the TV tables (port bug) | `XdImport` (`-- xd20 (r24 story)`: `xdRels22`), `Xd22MovieImport` (one tagged line) | the room RELs were cleared before Xd22MovieImport's finish: every cache's TV tables were empty and 38.34 started nothing (the news never played); kept now (16 floors, 193 rows) |
| D6_fort_5F (port bug) | `XdFloors.match` (`-- xd20 (r24 story)`) | floors matched in id order, a rid-0 row last: D6_fort_5F (floor 83) had lost its REL to a rid-0 row with the same records - its lifts were dropped and Citadark's fort could not be crossed |
| 38.63 / 38.30 | `Xd24Story` | 38.63 (k) the ROBO KYOGRE crossing: the floor change to the far side (k 0 -> D6_out_foot, 1 -> M6_out; the crossing scene, floor 0x3A9, not ported); 38.30 the arrival function (logged) |
| tests | `tests/xd_round24_story_test.lua` | invented data: the import's readers, the prize, the banked prize, the whiteout byte through Xd23Story, natures, 0.142 (arguments, the wait), 38.63, the TV binding / restore |

**The 1085 door** (FORMATS): D5_factory_top's door row 121 (open flag 1085) is opened by the room's own ev_factory_stop_3
(38.24 row 121, mode 0) - the third of three player rectangles entered in order after story 850. Round 23's driver had
entered them at 840 only; nothing was missing in the port. Kit driver (tour24, HARNESS, logged): a CHAIN step's
`pre` room walks its rectangles in the scripts' order; a party with no POKeMON CENTER in its area heals by the map at
PHENAC's (as a player would); talks stand outside the talk's own player rectangles (M6_junk_1F's jiji1 says "go around
to the other side of the counter" inside it); 890's beat is M6_out (the mech KYOGRE ride, ev_mechakyogre_check).

Story (kit xd24s, `run_app.ps1 -Steps r24c`, from `ckpt/ckpt_rNN_storyNNN`, **no level aid**): 850 -> 860 (SMARTON's battle 366
lost -> the whiteout, the retry: GADERI in D5_factory_hat) -> 870 (the robbed workers) -> 880 (the KYOGRE parts: talk_163_jiji1
from outside the counter -> ev_kyogre_complete) -> 890 (M6_out: ev_mechakyogre_check -> the ROBO KYOGRE crossing 38.63 ->
CITADARK ISLE's foot, its preprocess writes 890) -> STOPPED before 900: D6_out_dome's wazuru_talk (SNATTLE, battle 393, lv 41-42
METANG / QUAGSIRE / SCIZOR / SOLROCK / CASTFORM / STARMIE) was LOST five times - twice at lv 40-42 (no aid), then with the kit's
logged LEVEL AID (LEVELAID=1: the party raised to the foes' highest level + 4, then + 10 = lv 52) three more times; the kit's
party is EEVEE / TEDDIURSA / ZANGOOSE / PINECO / MEOWTH / SEEL, never evolved (the harness levels never trigger evolutions).
The route to the dome works (foot -> fort 1F .. 6F -> the dome; the foot <-> dome lift does not run yet at 890), the
whiteout / heal / ROBO KYOGRE crossing / fort trek retry loop works. Checkpoints: kit `ckpt/ckpt_r24_story860, 870, 880, 890`
(+ `ckpt_r24_story660`, a side run filming the 660 news). Not reached this round: Citadark's dome (900 .. 970: GREEVIL, the last
fight), the ending (38.49 to floor 183, the ending_Scene rooms, the `ending` / `staffroll` movies), 980 / 990.

## Round 23 XD-STORY (2026-12-22): the Zook stall (a port bug), the rest, more natives, the spot scene's HUD (cacheVersion 23, no bump)

| Piece | File | What it does |
|---|---|---|
| the 760 stall (port bug) | `src/xd/Xd7Heart.lua` (`M.cameIn`, `-- xd20 (r23 story)`) | Reverse Mode's turn-end self-harm (0x802280F8) hit the KO replacement the rules had just put in (BattleRules.checkEnd puts the next healthy POKeMON in at once): Zook's battle 441 - TEDDIURSA fainted, the rules' pick was the player's own Shadow ZANGOOSE (1 HP, in Reverse Mode since an earlier battle), the turn end KO'd it unseen, and the KO page opened with the hand on a fainted POKeMON (A on it only shows "no energy"; the driver pressed A for 60000 frames). The game runs the turn's end before the replacement is sent out (0x80213E94's order): a POKeMON switched in for a fainted one this turn is skipped (a chosen switch still takes it) |
| the whiteout after a lost battle | `Xd23Story` (42.16 / 42.17 wrapped) | the game whites out inside the battle runner (0x801EF55C -> 0x801F0D9C: restart spot set, the battle row's byte +0x04, the player not the winner); the port only did at a trainer's 35.73 mode 6 line, so S1_out's lost MIROR B. battle (336) went on to `afterwin` and story 770. RECONSTRUCTED until the row's +0x04 is imported: a lost battle whites out unless the script reads its result (42.18) in its next 8 instructions |
| doors after the floor's own checks (port bug, story stuck at 781) | `Xd23Story.installDoorOrder` | XD's floor loops poll their trigger planes with 43.17 AFTER their own rectangle checks (S1_shop_1F hero_main: 781..789 + 35.25 by the door -> the hideout scene, map, story 790); the port ran the door pass (FieldEvents.afterMove) before the scripts' update of the same frame, so walking to the shop's door (a method-1 row with no trigger triangle: the touch rule) left for S1_out and the scene never ran. On XD floors a warp the door pass starts is now held until that frame's scripts have run; a scene that locked the field there cancels it |
| 43.57 the rest | `src/xd/Xd23Story.lua` (installed by Xd22Story) | the party healed (HP, status, PP), jingle 0x3C8 (when a stream), the room song back after 3.5 s (RECONSTRUCTED), the record counter 3 += n: the hotel clerk (Pyrite has no POKeMON CENTER: M2_hotel_1F), beds, the S.S. LIBRA bridge |
| 59.16 / 59.17 | `Xd23Story.shadowState` | a Shadow id's record state from the port's members (party + boxes) and snag records: 4 purified, 3 snagged |
| 40.16 / 40.21 | `Xd23Story` | the system window's question (start.dol message) + YES / NO; 40.21 = the pick (0 = YES) |
| 47.19 | `Xd23Story` | the current song stopped (k > 0: a fade of k frames) |
| 35.81 / 35.46 | `Xd23Story` | a walk to another character (stops the two radii apart; speed > 1 = a run) / the arrival (wait = 1 holds the thread) |
| spot scene HUD | `src/xd/XdBattleHud.lua` (two `-- xd20 (r23 story)` lines) | while ShadowReveal's `srHud` is false (the look + its line) the HP boxes, party balls and turn box are not drawn, and no empty message box during the look itself (0x80238EF8 = the HUD windows closed, not a camera: FORMATS) |
| tests | `tests/xd_round23_story_test.lua` | invented data: the rest, the Shadow states, 40.16 / 40.21 / 47.19, 35.81 / 35.46, the turn-end skip on a stand-in rules turn, the HUD lines |

Story (kit xd23s, `run.sh r23c` / PowerShell after G: dropped out, from `ckpt/ckpt_r23_storyNNN`, **no level aid**): 750 -> 751 (the D5_out
trip: BIDEN, then ZOOK's battle 349 with the spot scene - the 60000-frame stall gone, won) -> 760 (back by Xd23Map, Pyrite: RE) ->
770 (the Outskirt Stand, MIROR B. 336: LOST at first with the worn party - now the whiteout to the HQ LAB, the party healed - won
on the retry) -> 780 (the news) -> 781 (HORDEL) -> 790 (the hideout scene in S1_shop_1F: P*DA mail 9, the map in mode 1, story 790 -
needed the door-order fix) -> 800 (TEAM SNAGEM's hideout S2: WILLIE 337, the SNAGEM grunts, GONZAP 346 won, 347 lost -> whiteout ->
won on the retry, the SNAG MACHINE back) -> 840 (D5_out: walking in again runs the CIPHER KEY LAIR's gate scenes: 810 .. 840) ->
850 (the CIPHER KEY LAIR: D5_factory_1F .. 4F trainers, D5_factory_top's agents 363 (lost, whiteout, won on the retry) / 364) -> STOPPED at 860: D5_factory_top's door to D5_factory_hat (door row set 1) stays locked by value / flag 1085, which no room script writes (only M3_out reads 1085) - the common script (not in the cache: 0.142) or a factory native (45.19 / 46.16, not modelled) must open it; next round. Checkpoints: kit `ckpt/ckpt_r23_story751_trip, 760, 770, 780, 790, 800, 810, 850` (810 holds story 840). The party:
lv 40-41 x 6, no POKeMON CENTER heal since Pyrite (no money: below).
HARNESS (kit only, logged): Xd23Map driven by slot / rid; a P*DA that pops up closed first; Pyrite's hotel as the heal (43.57, failed: the save had no money - XD battles pay no prize money in the port, FORMATS); placements by the floor under the point, teleports kept out of Cross69 / DoorHold66 (they had warped Michael through doors);
"out and in again" before a beat's rectangles; rectangles entered away from the door planes.

Leftovers checked this round (FORMATS "Round 23 (XD-STORY)"):
* **THP on the TV mesh**: 0x800F89F4 binds the render target to EVERY DObj's first TObj of the TV row's +0x08 object -
  a ROOM SET (M6_junk_1F 0x15621003 = set 4). The port's room import keeps only animated sets as props; set 4 is merged
  into the static room mesh, so the movie cannot be mapped without the TV sets' materials tagged at import (a cache
  format change: coordinator's call). The movie stays drawn over the view (round 22); screensavers (38.50) still not drawn.
* **The spot scene's "camera" 0x80238EF8** is the HUD windows closing (now ported as the HUD hide); the look sequence
  0xA0 moves the camera (round 22's focus stands).
* **Foe natures**: the DPKM nature byte (+0x1E) is not in the v23 cache (the import keeps +0x04..+0x13); reading it needs
  an import change (cacheVersion bump) - not done (no import this round); foes stay neutral (exact for 819 of 823 rows).
* **Natives still stubbed**: 35.61 (35.61's first call creates a character like 46.16), 35.83 (head look, cosmetic),
  38.25 (a floor object row by mode), 45.19 / 45.35 (D5_factory's 307 calls: room effects on a file id), 46.16 (a NEW
  temporary character with a model - no runtime character creation in the port), 0.142 (the common script is not in
  the cache), 0.147 / 0.149, 33.53 (camera), 47.16 non-stream ids.

## Round 22 XD-STORY (2026-12-22): the desert trip (640), both sides' battle stats, the movies, the story to 750 (cacheVersion 22, no bump)

| Piece | File | What it does |
|---|---|---|
| world map | `XdWorldMap` (`-- xd20 (r22 XD-STORY)`: `W.UNKNOWN_OPEN`) | an open slot whose stage name is "???" is offered (0x800128FC hides a slot only by its unlock state): at 630 the northern desert (slot 10, flag 1003 set by M1_gym_1F) - the trip to D3_out bogs the SCOOTER down, back_to_m1 sends the player to Phenac, ev_return_m1 (38.18 = 35) plays and the south gate sets 640 |
| battle stats | `src/xd/Xd22Battle.lua` (Xd6Field `-- xd20`) | the foes from their DPKM rows' IVs / EVs (Story rows: IV 0 / EV 0 - the port gave IV 15), the members from their records' IVs / EVs / nature (they had IV 15 / no nature), HP = the stored maximum; logs `xd22 battle N stats` per battle |
| movies | `src/xd/Xd22MovieImport.lua` (XdImport `-- xd20` line), `src/xd/Xd22Movie.lua` | the story's movie_*.fsys THP (header 0x2C + frames 0x2E, 4 MiB parts, `dataAt`) + every floor's TV table (+0x28 record); 38.34 (id) plays the TV row's movie through front/ThpMovie (drawn centred, RECONSTRUCTED placement), 38.50 starts a TV's screensaver (kept, not drawn), 40.17 / 40.18 the news narration (start.dol's messages) |
| natives / repairs | `src/xd/Xd22Story.lua` (Xd6Field `-- xd20`) | 35.58 / 35.59 / 35.102 (routine hold / pause, flags), 35.87 (35.88 undone), 35.98 (kept), 43.49 (Shadow POKeMON snagged); purified members of old saves (party + PC boxes) with Shadow moves get their own moves at the first room load |
| tests | `tests/xd_round22_story_test.lua` | the "???" slot, DPKM IVs / EVs / nature / random flag, both sides' stats, the old-save repair, the TV rows / movie archive entries / draw rectangle, 40.17, 38.34 without movies, the natives on a stand-in host, 43.49 |
| T-pose (user bug) | `src/xd/Xd22Pose.lua` (installed by Xd22Story) | an XD actor's joint channels the current clip has no track for hold the values the previous clip left (HSD JObjs keep their SRT; XD's banks have 155 slots, mostly empty, and scenes play empty slots on Michael: D3_ship_bridge 77..80 ...); an actor with no body motion yet gets its model's first 30+-frame body clip (logged `xd22 pose: <model> idle fallback`) |
| Shadow spot (user report) | `src/xd/Xd22Spot.lua` (installed by Xd22Story) | 0x80226148 ported on Colosseum's ShadowReveal events: once a battle per foe Shadow POKeMON in a trainer battle, the reaction model pkx_rinto_1102 in the trainer's place plays wzx_dark_pokemon_look, the camera turns to the POKeMON, the line by battle (224: "?! What is that?", 401: the AURA READER line, else "Oh! A SHADOW POKeMON!") |

Story (kit xd22s, `run.sh r22c` from `ckpt/ckpt_r22_storyNNN`, **no level aid this round**): 630 -> 640 (the desert trip:
map slot "???" -> D3_out bogged down -> Phenac, ev_return_m1, the south gate) -> 650 (Pyrite, BITT / the old man) -> 660
(Gateon: ev_ren_news - the TV news movie tv_news_ren plays with SECC's narration) -> 670 -> 680 (KAMINKO's house:
battles 326 / 327 won) -> 690 -> 700 / 710 -> 720 (Gateon -> the map: M6_out's postprocess) -> 721 (the S.S. LIBRA
found) -> 730 (the deck: battle 330 won) -> 740 (D3_ship_B1_3 find_usohachi, then snatch_rob) -> 750 (the bridge) ->
STOPPED at 760: the trip to D5_out (Zook, ev_zakusuka_battle_again_1 -> 751) runs and its first battle (350) is won with the spot scene; the next battle (Zook, Shadow ZANGOOSE, after the spot scene) stalled the harness's battle driver after the player's TEDDIURSA fainted (60000 frames, twice) - not diagnosed: the repo moved to cacheVersion 23 (XD-MAP) mid-round and no v23 cache was published before the round ended (a state line every 3000 battle frames is in the kit driver for the next run). Checkpoints: kit `ckpt/ckpt_r22_story640 .. 750 (ckpt_r22_story740 holds 750)` (a file holds the story value its run reached).
Party: lv 40 x 6 from round 21's aids; the story's foes at 640..750 are lv 22..28 - no aid needed (no battle lost).
HARNESS (kit only, logged): the map row opened as FieldEvents does when the driver's walk misses the plane (as rounds
20 / 21); the A-press / walk-on rows run directly when the driver's position does not touch them; the driver's
teleports no longer count as moves for Cross69 (the "wrong link" of rounds 20 / 21: M2_out -> M2_houseA_1F, B1_1 ->
B2_1 - not a port bug: M2_out's plane 4 now leads to M2_building_1F in play).
Tests: `tests/xd_round22_story_test.lua` (57 checks). Suite (kit out/suite_r22a: 321 / 321 pass mid-round; out/suite_r22b at the end: 326 pass, 7 fail - colosseum_assets1 / gfx8 / polish13 / polish5 / polishB and xd_round12 / xd_round22_menus, all in files other agents were editing this round, none touched by XD-STORY).

Natives modelled this round: 35.58, 35.59, 35.102, 35.87, 35.98 (kept), 38.34, 38.50, 40.17, 40.18, 43.49; READ but not
modelled: 35.24, 35.45 (speed), 35.50, 35.66 (motion row 1), 35.90; still stubbed: 35.46, 35.61, 35.81, 35.83, 38.25,
40.16, 40.21, 43.57, 45.19 / 45.35, 46.16, 47.19, 59.16 / 59.17, 0.142 (runs a common-script function: tv_flag_check -
the common script is not loaded by the port), 0.147, 0.149, 33.53, 47.16 non-stream ids.

Gaps (precise): the movie frames are drawn over the field (centred, 62 % of the view), not mapped onto the TV's screen
model (0x800F89F4's model / texture slot not read); 38.50 screensavers are started but not drawn; the movies reach a
user's cache only with a re-import (Xd22MovieImport is in XdImport; the kit's appdata got them by a movie-only partial
import under IMPORT_LOCK - no cacheVersion bump: the coordinator decides); the DPKM nature byte (+0x1E) is not in the
cache (foes battle neutral: exact for 819 of 823 Story rows); the Shadow spot's camera shot 0x80238EF8 and the HUD hide
(XdBattleHud) are not ported (the port's battle camera turns to the POKeMON; the HUD stays); the player controller's
+0x959 (which reaction model) is RECONSTRUCTED from the player's battle model; 35.17's start frame is not applied.

## Round 21 XD-STORY (2026-12-22): treasures, EXP, the whiteout, the story from 520 on (cacheVersion 21: MENUS' bump carried the treasure table)

| Piece | File | What it does |
|---|---|---|
| import | `src/xd/Xd21StoryImport.lua` (XdImport `-- xd20 (r21 XD-STORY)` line) | common_rel's TREASURE table (slot 0x804E88F4, 0x1C rows = Colosseum's box rows) -> `xd_r21s.lua`; + the species' EXP yields (+0x04) - the yields came after MENUS' v21 import: a re-import writes them |
| treasures | `src/xd/Xd21Box.lua` (Xd6Field `-- xd20`) | 0x8011F838's floor load (chest `t_box_00` / sparkle `kirari`, taken / needed flags), A = open (clip 1 + 0x461, the TAKEN flag), the give 0x80121668 (0x3CE; 54002 / 54003 found, 54005 / 54006 obtained, 54001 / 54004 money), the nearest object in front answers A, the floor's scripts held during the lines; **43.26** = the same give (kind 4) |
| key items | `Xd6Field.itemRow` | the scripts' / bag's key items 500+ = the item table's row + 150 (names and prices of key items were missing: "ITEM 507") |
| EXP | `src/xd/Xd21Story.lua` | XD's EXP / level lines (20003, 20006 ..); members enter battles with their own points and XD's growth group, foes yield XD's EXP (when the cache has the yields); a Shadow member's EXP is stored (storedExp) and given at the purification level by level; points never go back after a battle |
| whiteout | `Xd20Story.whiteout` | the restart spot defaults to the new game's (138, entry 2); the money taken (top level x 16) and the party healed before the floor change; the loss lines name the player (not WES) |
| characters | `XdFieldScripts` / `XdImport.fieldRecord` (`-- xd20 (r21)`) | a row is placed at the load when its flag byte has 0x40 (0x801226E4), not bit 31: Phenac's POKeMON CENTER nurse (and 203 other rows) were hidden |
| tests | `tests/xd_round21_story_test.lua` | invented rows / gives / visibility / reach, EXP seed / split / release, the item numbering, the whiteout's money and spot; xd_round2 / 3 / 6 / 20 checks updated to the disc's rules (documented in place) |
| whiteout / restart | `Xd20Story` | 38.18 = the floor the player came from (0x80446F2C + 0, written at every floor change with + 4 = the new floor) |
| 35.27 | `Xd6Field.segCrosses` | the move's segment crossing a rectangle of no width (a line): M1_gym_B1's cell scene (600) fired |
| purification | `Xd21Story.restoreMoves` | the purified POKeMON gets its own moves back (the Story deck row its Shadow row names) |
| EVs | `Xd21Story.gainEvs` | members that get EXP gain the foe's EV yields (+0x9A; needs the re-import's `evYield`) |

Story (kit xd21s, `run.sh r21c` from `ckpt/ckpt_r21_storyNNN`): 520 -> 530 (the MUSIC DISC treasure, no aid) -> 540 -> 550
(MAYOR'S NOTE treasure + battle 290) -> 560 (battle 291) -> 570 (PRE GYM: battles 300 / 302) -> 580 -> 590 -> 600 (the
cell line, 35.27) -> 610 -> 620 -> 630 (leaving the gym: its postprocess). STOPPED at 640: M1_out `ev_return_m1` waits for
38.18 == 35 (floor 35 = D3_out in the port's floor match) - the route that brings the player from floor 35 back to Phenac
is not found yet. Checkpoints: kit `ckpt/ckpt_r21_story530 .. 630`.
HARNESS AIDS: from 560 on, after a LOST story battle the party is raised to the foes' top level + 12 (logged): the kit's
party never had a real playthrough's EXP / EVs (rounds 6-13 played with aids) and battle 302 (FOSTIN, lv 22) was lost at
lv 27-34 - see the battle gap below. A-press rows the driver cannot reach are run directly (logged, as round 20).
Verified in play (SPEED 6-8; sheet `out/r21_story_sheet.png`): the hidden MUSIC DISC + chests found / obtained with the
disc's lines and names, Phenac's POKeMON CENTER nurse shown and healing, the whiteout to (138, 2) with the money taken, the
EXP lines in battle, a Shadow member's EXP stored, M1_houseA_1F's walk-on row (`rinto_call_back`) firing on a walk in.

Gaps (precise): 640 (38.18 == 35 route); the THP movies - 38.50 (M6_junk_1F `ev_ren_news` at 660: 0x801256A0 builds a
render target from a movie file id onto a TV object, 0x801E3D8C) not ported, documented only; the EXP / EV yields reach a
cache only with a re-import (the v21 import ran before they were added: foes still yield 60 there); battle damage looks
low on the player's side (a lv 27 EEVEE's super-effective BITE did not KO a lv 22 KADABRA in two hits; the player's
IVs / EVs may not reach the battle stats) - for a battle round; M2_out's link targets (round 20's warp aid) not re-read;
already-purified members in old saves keep their Shadow moves until purified again (no repair on load).

## Round 20 XD-STORY (2026-12-22): the story from 330 on (cacheVersion 20, no bump)

| Piece | File | What it does |
|---|---|---|
| natives | `src/xd/Xd20Story.lua` (Xd6Field `-- xd20`) | READ from start.dol (FORMATS "Round 20 (XD-STORY)"): 43.47 (answers 3), 43.64 (party count), 38.16 (floor id), 38.19 (the next floor: 910 from the map), 38.21 (the RESTART SPOT), 35.40 / 35.41 (the character's word), 35.48 / 35.68 (face a point), 35.54 / 35.55 / 35.69 / 35.56 (PATHS), 35.60 (the "!" mark `bikkuri00` + sound 0x5A2), 35.70 (a character's model by file id), 35.76 / 35.79 (facing get / turn back), 35.88, 33.51 (the camera's eye), 38.39 (the PURIFY CHAMBER), 40.59 (a MENU WINDOW from a script array), 43.28 (the bag's count), 60.16 / 60.17 / 60.19 / 60.20 (POKeSPOT snacks, RECONSTRUCTED) |
| whiteout | `Xd20Story.whiteout` | a lost trainer battle (35.73 mode 6) ends the talk and restarts on the floor / entry 38.21 set (0x801F0D9C's rule); 42.16 battles keep their scripts' 42.18 loss paths |
| walks | `Xd20Story` (Xd10Field.walkStep wrap, M.unwall) | a held scripted walker WALKS ON through what holds it (walls off for that walk / no-collision walk-on) instead of jumping to its target: scenes that wait for a walker to pass a rectangle (D1_labo_B1 move_110_research2_m) no longer loop for ever |
| map on CONTINUE | `Xd20Story.hookMap` | XD's map screen on the first room after a CONTINUE (it opened Colosseum's list stand-in: the events did not exist yet when the room loaded) |
| PURIFY CHAMBER | `src/xd/Xd20Chamber.lua` | 38.39's module (floor 0x3A6, READ): a functional screen with the disc's words (nine SETS, the middle + four round it, TEMPO, PC/PARTY POKeMON, MOVE, PURIFY, Cancel); the TEMPO / step rule RECONSTRUCTED (FORMATS); party only, no PC boxes, no hologram |
| tests | `tests/xd_round20_story_test.lua` (47 checks) | the natives on stand-in hosts, the restart spot + whiteout, paths, walk-on, unwall, the "!" mark, 40.59, 35.70's file lookup, the snacks, the chamber's rules |

Story (kit xd20s, `run.sh r20c` from `ckpt/ckpt_r20_storyNNN`): 330 -> 340 (NAPS) -> 350 (LOVRINA, battle 268) ->
360 (M5 daidanen) -> 370 (the chamber launched) -> 380 -> 390 -> 400 PYRITE -> 410 -> 420 (miharu_stop) -> 430 ->
440 / 450 / 470 / 480 (the POKeSPOTS: ROCK, OASIS, CAVE) -> 481 (38.19) -> 490 / 500 (PYRITE's building) -> 510 PHENAC ->
520 (REALGAM's outside, D4_out_2). STOPPED at 530: M1_houseB_1F ev_get_cd needs value 1454, which no script writes
(FORMATS: the start.dol rows at 0x8040D950 map 846 -> 1454; their reader not found). Checkpoints: kit
`ckpt/ckpt_r20_story340 .. 520` (19 files, every value reached). The PURIFY CHAMBER opened at SPEED 1 from M5_labo_1F's
terminal (kit shots `r20ch_x_after_chamber*.png`).
HARNESS AIDS (logged in the kit): the party raised after a LOST battle (the kit's party had no playthrough EXP:
lv 10-11 at 330), the A-press / walk-on rows run when the driver's position does not touch them, one warp when the
room graph's link led elsewhere (M2_out -> M2_building_2F: the plane's link and its real target differ).

Stubbed / not modelled natives met (the explicit list): 35.45 (the move speed, READ, not applied), 35.46, 35.50,
35.58, 35.59, 35.61, 35.81, 35.83, 35.87, 35.92, 35.94, 35.98, 35.102, 35.104, 33.44, 33.50, 33.52 .. 33.56, 38.25,
38.34, 38.40 (the chamber chart: MENUS' log), 40.16 / 40.17 / 40.18 / 40.21, 46.16, 0.137, 0.142, 0.147, 0.149, 0.151,
47.x non-stream ids 9 / 1373 / 1382 (logged), 58.16 .. 58.22 (windows, logged).

## Round 20 XD-MENUS (2026-12-21): the windows read from start.dol; MART, PC, ITEM give / take, the memo, SAVE (cacheVersion 20, no bump)

XD's field windows are DATA in start.dol (FORMATS "Round 20: the window elements"): every window's rectangles,
picture parts, texts and callbacks, and a per-window sound set. This round draws by those numbers where it
touches a window, and ports the screens the round-13 audit listed as missing.

| Piece | File | What it does |
|---|---|---|
| hub | `src/xd/Xd20Menu.lua` (Xd7Ui `-- xd20`) | the windows' element places (`EL`: START 0x57 / 0x58, party actions 0x4F, item window 0x5D, YES / NO 0x35 at 0x1C2, 0xC0), the window sound set 1 (open 0x14, close 0x15, cursor 0x10, decide 0x11, cancel 0x12) through Xd19Audio's pick (`-- xd20`), the message formatter (codes / vars / pages), IVs (0x801413A4's two draws; deck rows' +0x08 IVs / +0x0E EVs), stats (Battle20.statsFor), the TRAINER MEMO (0x80035088), GIVE / TAKE (15050..15054), the shared windows |
| natives | `src/xd/Xd20MenuNat.lua` | 40.39 (shop) the MART, 38.38 (913) the PC (common script fn 14 use_pcbox), 38.39 / 38.40 (the Purify Chamber's floors 0x3A6 / 0x3A3) logged; the script waits until the screen closes |
| mart data | `src/xd/Xd20MenuData.lua` | pocket_menu's REL (already in the cache) -> the shops (slot 0x804E8864), their item lists (0x804E8854), the 6 line rows (0x804E884C), the titles (start.dol 0x803C2598); the met places by area (floor rows' +0x18 = common 3501..3520) |
| MART | `src/xd/Xd20MenuMart.lua` | greet + BUY / SELL / QUIT, the list with prices, money, "Quantity held", the description, how many (x1..99, +/-10), the question, YES / NO, thanks / no money / no room, the PREMIER BALL bonus, anything else, goodbye; SELL on the bag's pockets at half price, "can't buy" for key items |
| PC | `src/xd/Xd20MenuPc.lua` | ACCESS WHICH SYSTEM? (POKeMON STORAGE / ITEM STORAGE / SAVE / EXIT), 8 boxes x 30 with their own wallpapers (uv_psc_boxbg = 8 cells), the left info panel, the party panel (window 0x84's six rings), the action window (0x88: Move / Summary / Withdraw or Deposit / Mark / Release / Cancel), move / shift / place, withdraw / deposit / release with the disc's refusals, items: withdraw / deposit / toss with counts |
| START | `Xd10Menu.START` / `Xd12Menu.labels` (`-- xd20`) | the plate, capsules, red capsule, dot and label box at the window's element places; labels = start.dol's own (17047 / 17049 / 17048 / 17229 SAVE / 17051) |
| party | `Xd11Party` / `Xd12Menu` (`-- xd20`) | the action window and the ITEM window (GIVE / TAKE / CANCEL) at their elements; GIVE -> the bag -> the item held (swap = 15051); TAKE -> 15053 / 15054 |
| summary | `Xd11Summary` (`-- xd20`) | real IVs / EVs / nature in the stats (Battle20.statsFor; the max HP recomputed once), the held item's name, the memo lines ("<nature> nature, Lv <met>," / "<place> (met)." / "met in a distant land."; Shadow: the heart line), the gender mark bug fixed (`sp` was read before it was set), the stat names 15066..15070 |
| ITEMS | `Xd11Bag` (`-- xd20`) | the other pockets' marks = uv_str_item_00's own black disc; the help = the item's description |
| SAVE | `Xd12Menu.drawSave` (`-- xd20`) | window 0x64: four plates (x 0 w 306 h 57 every 60) - Hero's name, Play time, SHADOW POKeMON, Purified POKeMON (the last two once a POKeMON is snagged: RECONSTRUCTED milestone) - the question 15346, YES / NO (window 0x35), then 144 "Saving to the Memory Card in Slot A..." (1.2 s, RECONSTRUCTED) and 145 / 151 |
| tests | `tests/xd_round20_menus_test.lua` (57 checks) | elements / sound set, the formatter, IVs / deck IVs / heart levels / memo / ensure, GIVE / TAKE by keys, the marts' tables, a whole purchase + sale by keys, the PC's boxes and items, the natives |

Filmed at SPEED 1 (kit xd20m, `out/r20menu_*.png`, `out/r20mart_*.png`, `out/r20pc_*.png`): START, party,
action / ITEM windows, GIVE / TAKE lines, the summary pages, ITEMS, SAVE (question, saving, saved); the
Gateon mart clerk's real talk -> 40.39 (shop 6 at this story stage) -> BUY 10 POTIONs; the PC.

Menu audit (round 20; "matches" = drawn at the disc's numbers or checked on a game frame):
| Screen | Status |
|---|---|
| title / top menu | matches (disc layout) |
| START | matches the window's elements (places, labels, sounds 0x14 / 0x15 / 0x10 / 0x11 / 0x12); the open slide's motion RECONSTRUCTED (the element animation scripts, 12-byte commands at 0x8010CC68, not read) |
| party | panels as round 11 (measured); the action window (0x4F) and the item window (0x5D) at their elements |
| party ITEM give / take | matches the texts and the flow; the swap question 15050 answered YES (not asked) |
| summary | real IVs / nature / held item / memo; the met place by area (RECONSTRUCTED pairing); the starter's memo "met in a distant land." (its record's place 0xD7 is no floor); ribbons page still empty |
| ITEMS | matches the frame i2 (marks, help); the item's description |
| SAVE | window 0x64's plates and texts, the YES / NO window 0x35, the save lines 15346 / 144 / 145 / 151; the 3rd / 4th plates' milestone RECONSTRUCTED |
| MART | data and flow from the disc; the screens' places RECONSTRUCTED (the mart floor 0x3A4's code not read); touch: RECONSTRUCTED bands |
| PC | words, boxes, actions from the disc (windows 0x80 / 0x84 / 0x88 places); the box grid's own window not read (6 x 5 cells RECONSTRUCTED); Mark does nothing; no 3D model in the left panel (the face) |
| P*DA | round 7's layout (RECONSTRUCTED); not redone |
| Purify Chamber | not ported: 38.39 / 38.40 logged (M5_labo_1F ev_relive / ev_relive_chart, floors 0x3A6 / 0x3A3; relivehall_menu.fsys) |
| Pokespot, name rater, move relearner | not reached this round |
| battle: party switch / bag / target / CALL - GIVE IN | not changed: the battle command window is not an element window (the fight_common sets); the 4th command's rule still RECONSTRUCTED |
| evolution / level-up box | not changed (the level-up stat window is element window 0xEC: Lv / HP / ATTACK .. SPEED, not wired) |

Gaps (precise): the element animation commands (0x8010CC68: 12-byte rows, op at +1, 0..0x0B) for open / close
motion of every window; the picture parts' table (element +0x04 -> which texture and UV) so the windows draw
from their own parts; the battle command window's code (texts 17052..17056) and its 4th-command rule; the
level-up window 0xEC; the mart floor 0x3A4's own windows; the PC box grid window; the Purify Chamber; the save
plates' milestone (0x80037B4C: value 964 >= [r13 - 0x74E4] + 0x148).

## Round 19 (2026-12-21): sound effects; the battle presentation, part 3 (cacheVersion 20)

| Piece | File | What it does |
|---|---|---|
| import | `src/xd/Xd19Sound.lua` (XdImport `-- xd19`) | XD's MusyX banks (snd_se group 2, snd_se_battle group 3, snd_music_atmos group 1) through Colosseum's SoundImport (by reference: `colosseum_sound.lua` + `.bnk` in the XD cache) with XD's 1,009 effect rows; the 388 cries (the stream table's rows on stm_se_nakigoe_archive -> `xd_cries19/<k>.isf`); the species' cry ids; the door rows' kind byte. +32 MB cache |
| run time | `src/xd/Xd19Audio.lua` (Xd6Field / XdApp / Xd8Field / Xd13Heal `-- xd19`) | the game's sound call: an effect row -> ColosseumAudio, a cry -> a one-shot stream, a song -> XdMusic; 47.16 / 47.18 effects and cries (the 1395 stub gone); menus by a key's effect (START / party / bag / summary / SAVE, P*DA, world map, title, name entry, YES / NO); P*DA open 0x454 + cursor 0x450; doors by kind; lifts (LiftDoors' ids on XD floors); the heal machine's ball; the purification 0x3B5; BattleApp's windows; cries on the ball's OUT and on a faint. Battle sequences' type-5 ids already went to ColosseumAudio (SeqPlayer1): they sound now |
| battle | `src/xd/Xd19Ptcl.lua` (Xd18Ptcl `-- xd19`), `src/xd/Xd19Battle.lua` (Xd18Battle `-- xd19`) | GSparticle 3.2's emission shape READ (place modes 0 / 1 / 3, velocity modes 0 / 2) replacing round 18's random directions; the wild catch's throw line (20476 "threw the <ball>") |
| tests | `tests/xd_round19_test.lua` (31 checks) | rows, cries by the stream table, the invented bank through ColosseumAudio, door kinds, the menu rule, the shapes, the throw line |

Played at SPEED 1 in the real app (kit xd19): `out/r19ui_sheet.png` (START / party / P*DA), `out/r19b14_sheet.png`
(battle 14: sequence sounds, cries, shaped particles), `out/r19w_sheet.png` (wild TEDDIURSA: throw / land / shakes,
"threw the POKÃ© BALL"); door / lift / heal runs logged (out/log_r19door / r19lift / r19heal2).

Status (round 19's order):
| Item | State | Why / what is missing |
|---|---|---|
| menus | works | cursor 0x13 / decide 0x11 / cancel 0x12 (the window code), P*DA 0x454 / 0x450; classified by what a key changed (RECONSTRUCTED rule); START's own open sound not found; the page jump 0x453 not used |
| P*DA, doors, lifts, heal | works | P*DA open 0x454; door open by kind (0x27 played); lift door / ride / stop 0x27 / 0x29 / 0x2A (from 0x80121B14's pattern, RECONSTRUCTED for the lift); heal ball 0x19 x party |
| balls, moves, hits, Shadow / Reverse | works (data) | every sequence's type-5 id plays (battle 14: 9 ids, the wild catch 12); hits / Shadow / Reverse sounds are their sequences' |
| cries | works | the ball's OUT and a faint play the species' cry (+0x0C) from the cries archive; 47.16 cries |
| footsteps | not found | no field step sound call found in start.dol's callers of 0x80185154 (not searched further) |
| atmos | not played | snd_music_atmos is a song group (type 0): ColosseumAudio plays sfx groups only |
| shape | works (read) | 0x80134314 / 0x80133D34; the node turn (flag 0x100) and the record's +0x04 not applied |
| throw line | works | 0x80219668 (battle kind 0x0C / 0x0D -> 20476); the wild battles' kind not read |
| aura keep-alive | read | 0x8021D11C is a battle-script command: event 0x25 on the battler (0x801EFCAC (0x11)) is started and waited on when its state (0x8020254C) is 2, else the script goes on; round 17's restart stays |
| texture wrap bits, types 2 / 3 / 4, blend, kind 1, dark backs | not done | no time this round |

Gaps for the next round: the 3.2 texture row's +2 word (squares; the bank's texture setup after 0x8013112C), types
2 / 3 / 4 (0x80134E80 / 0x80136AD8 / 0x8013B6A4), the blend modes, kind 1 (0x801E00E4), the dark backs; the START
menu's open sound; atmos songs; footsteps.

## Round 18 (2026-12-20): the battle presentation, part 2 (cacheVersion 19)

| Piece | File | What it does |
|---|---|---|
| particles | `src/xd/Xd18Ptcl.lua` | GSparticle 3.2 run as the game builds it (FORMATS "Round 18"): the generator rows' tree (node / billboard / sprite), the curves (linear / step / Hermite, colour), node emission (rate x curve, start / duration / burst), lives, turns, places, scales, colours; billboards with their sizes, spins, colour / alpha curves (PRIM / ENV) and random mirrors. Ps35's interface, drawn by ParticleDraw1 (`-- xd18` p.ax / p.ay: a billboard's aspect) |
| run time | `src/xd/Xd18Battle.lua` (Xd17Battle / XdBattle `-- xd18`) | the bank hook (3.2 -> Xd18Ptcl; **GPT1 banks -> Ps35** with their texture groups read at run time: half of XD's wzx banks are GPT1 and round 17 drew none of them); 3.2 pictures decoded (SeqPlayer1.image could not: it parses GPT1 only); the trainer entry (random 144..148) + intro (DTNR +0x12, else 95); the catch / snag steps from the ball rows (snagseq events through SnagFx1); Reverse Mode's send-out (0x88); event 0x3A on a Shadow POKeMON's move; win / lose (89 / 90); wild battles (`XB.nextWild`, no trainer, no ball) |
| commands | `src/xd/Xd18Cmd.lua` (Xd17Import `-- xd18`) | type-4 kinds 5 / 6 / 7 / 9 in Colosseum's command doc (colosseum_fx4: model flights, the mirror, afterimages / blur, view-filling models: Cmd4 runs them); the ball rows; the camera shakes' names |
| walk | `src/xd/XdWzxWalk.lua` `-- xd18` | every type-4 kind sized FROM CODE (no search left); heads with no camera id; colo_name_* refused |
| camera | `src/xd/Xd17Battle.lua` `-- xd18` | world-placed sequence cameras (head flag 4) turned by CamAxes3's R at the origin; battler-placed ones turn with the battler (no far-side mirror: Colosseum sets it only in battle mode) |
| lights | XdImport `-- xd18` | the battle stages' (`*_bf`, `*_colo*`) own light sets through GfxLightsImport (52 stages) |
| tests | `tests/xd_round18_test.lua` (33 checks) | curves, an invented bank (tree, emission, billboard), the kinds' sizes, the head with no camera id, the kinds' Colosseum shapes, the catch / snag steps |

Filmed at SPEED 1 (kit xd18): `out/r18b14_sheet.png` (battle 14), `out/r18n_sheet.png` (NAPS 224 + Snag),
`out/r18z_sheet.png` (ZOOK 217 + Snag), `out/r18w_sheet.png` (a wild TEDDIURSA + catch).

Status (round 18's order):
| Item | State | Why / what is missing |
|---|---|---|
| 1 particles | partial (works for the structure) | 3.2 banks run on Xd18Ptcl: the tree, curves, emission, lives, turns, places, scales, colours, billboards (Sludge Bomb's purple blobs fly to the target; the Shadow aura's 6 systems). GPT1 banks (half the disc's) now run on Ps35 (ball open lightning, Earthquake). RECONSTRUCTED: the emission SHAPE (+0x34..+0xA8, 0x80134314: children get a random direction), billboards are world-detached at spawn, sprites (type 6) as squares, types 2 / 3 / 4 not run, the blend (additive), quarter pictures mirrored by a corner test (the texture row's wrap bits not read: some quarter gradients still show as squares) |
| 2 kinds 1-9 | works (5 / 6 / 7 / 9), partial (1) | all sized FROM CODE (1,394 of 1,401 files walk clean, no search); 5 / 6 / 7 / 9 = Colosseum's 5 / 8 / 9 / 11 on Cmd4 (seconds -> frames); kind 1 (Volt Tackle's bank on the battler) not run; 2 / 3 / 4 / 8 have no records |
| 3 wiring | works / partial | trainer entry (random 144..148) + intro (DTNR +0x12 / 95): played on the foe trainer (order RECONSTRUCTED); Snag (attack, snatched, land, shakes, caught or miss + poke out) and the wild catch (throw, land, shakes, get / poke out) from the ball rows, filmed; win / lose 89 / 90 played; Reverse Mode's send-out 0x88 (Zook's ZANGOOSE); event 0x3A on a Shadow POKeMON's move (RECONSTRUCTED trigger). Not settled: which code keeps the aura on (the battle script's 0x8021D11C starts 0x25 and waits on it - round 17's keep-alive stays), the wild intro (no sequence found: the wild POKeMON just shows), the throw's line ("threw a SNAG BALL" in wild battles) |
| 4 camera | partial | world-placed sequence cameras (flag 4) use CamAxes3's R at the origin; no far-side mirror (Colosseum: battle mode only). XD's shot code (0x801A6EA8 family) NOT ported; its timelines read (FORMATS); camera_shake_data's nine DATs are scene_data joint animations (not cameras): not decoded |
| 5 fixes | partial | (a) Metagross "almost black": not the colour list alone (Metal Claw's is 128 -> 90 = x0.7; Sludge Bomb dims only the stage) - every shot from BEHIND Metagross is dark: the stage light + its material; Metal Claw's own MIRROR (XD kind 6 = Colosseum's 8, never run in round 17) now runs on Cmd4; the battle stages' own lights are imported (52) - the back stays darker than the game's (not compared: no Dolphin this round). (b) the small figure in ball-OUT frames is the foe trainer at its stand (BattleApp's TRAINER_Z) seen by the OUT camera, not a scene record (RECONSTRUCTED reading, not compared with the game). (c) the 24 files: 15 have a head with no camera id (walk fixed), 7 colo_name_* are Colosseum-layout leftovers in no event row (refused), the other 2 were type-4 size searches (fixed) |
| 6 sounds | scoped | SeqPlayer1 already calls ColosseumAudio.play(type-5 id); XD's cache has no colosseum_sound (SoundImport reads Colosseum's common_rel sound table + MusyX `*_sdir/_proj/_pool` + `.samp`): the sound agent needs XD's sound table slot in common_rel and the MusyX bank names |

Gaps for the next round (precise):
* GSparticle 3.2: the emission shape 0x80134314 (node +0x34..+0xA8; +0x74 low 2 bits the shape) and how the spawn record's position / direction moves a billboard (0x8012E020's per-instance update); the texture row's word (+2 u16: 0x018C / 0x0124 / 0x0024 / 0x04BC) = wrap / filter bits; the sprite (type 6, class 0x8013831C, draw 0x801383FC) and types 2 / 3 / 4 (0x80134E80 / 0x80136AD8 / 0x8013B6A4); the billboard's +0x30 frame rate; blend modes.
* XD kind 1 (0x801DF9AC -> 0x801E00E4): a 3.2 bank on the battler (Volt Tackle).
* The camera: port 0x801A6EA8 -> 0x801A53D8 / 0x801A51D0 / 0x801A37DC / 0x801A4790 with the timelines (two weighted choices per row); decode the shake DATs' joint animations.
* The snag / catch steps' world-placed shake shots aim at the game's world place; the port's battlers stand elsewhere (BattleApp's 22 / 36 units) - Place2 / CamAxes3 for XD's world-placed SCENES too.
* Which code keeps the Shadow aura on (battle script 0x8021D11C / 0x8020254C); the wild battle's own lines.
## Round 17 (2026-12-19): the battle presentation on the Colosseum players

XD's battles ran on BattleApp with no sequences at all (static camera, no move effects, no ball / Shadow
sequences): the Colosseum effect players had no data in the XD cache, and the field runtime that installs them
(field/FieldScripts) is Colosseum's. XD ships the same kind of `.wzx` sequences (1,412 `wzx_*` archives), but in
a rewritten layout (FORMATS "Round 17").

| Piece | File | What it does |
|---|---|---|
| walk | `src/xd/XdWzxWalk.lua` | XD's `.wzx` record by record as 0x801D0738 parses it (0x70-byte headers, f32 key times, a 0x20-byte sequence head, types 1..7; type 4 bodies found by the next header: RECONSTRUCTED walk). 1,377 of 1,401 files walk clean to their last byte |
| records | `src/xd/Xd17Seq.lua` | one file -> Fx1Import's record shape (ticks, the motion word as `kind`, model scenes through the importer's model path, paths, colour lists, sounds, end markers) + Cam36's head shape (the camera DAT) |
| import | `src/xd/Xd17Import.lua` (XdImport `-- xd17`, cacheVersion **18**) | the wzx pass; start.dol's sequence tables (move -> sequence index -> archive, battle events, species / variant rows); XD's .pkx motion rows in Cam36's shape; writes colosseum_fx1 / fx8 / wzx33 / cam36 / ptcl12 + xd_r17 into the XD cache (1,394 sequences, 408 model scenes, 203 paths, 158 cameras, 687 particle banks, 15 .pkx particle models; ~77 MB more cache, import 70 s) |
| banks | `src/xd/Xd17Bank.lua` | XD's particle banks are GSparticle **3.2** (magic 0x01F056DA), not GPT1: their texture table -> Fx1's groups; a started generator draws a STAND-IN burst of the bank's own pictures (RECONSTRUCTED: the 3.2 generators are not decoded) |
| .pkx particles | `src/xd/Xd17Ptcl.lua` | the .pkx GPT1 block re-laid in Colosseum's order for Ptcl12Import (fire / gas POKeMON's own particles) |
| battle | `src/xd/Xd17Battle.lua` (XdBattle `-- xd17`) | installs the Colosseum players for XD battles (battle/fx/Fx1); SeqPlayer1 hooks (`-- xd17`: XD banks, XD motion rows); MoveFx1 `-- xd17` (screen-unit UI stand-in: XD has no Colosseum UI document); the send-out (ball OPEN with its camera, then OUT, the ENTRY motion row 1); the Shadow send-out (event 0xD9 wzx_dark_pokemon_battle02), the Shadow aura (wzx_dark_pokemon, wzx_hyper_pokemon in Reverse Mode); the camera (below) |
| camera | `Xd17Battle.view` | a live sequence's camera animation at its battler (EventCamera, rate 0.5 a tick); the stage's fly-over `wzx_colo_intro_<arena>` at the start; between them RECONSTRUCTED framings per event (attacker / target / sent-out / fainting, scaled by the model's height), eased, a shake on each hit |
| tests | `tests/xd_round17_test.lua` (35 checks) | the walk on an invented file, the record shape, colour keys, the bank's textures + stand-in, the motion rows, the tables on an invented start.dol, the .pkx re-lay, the camera framing |

Filmed at SPEED 1 in the real app (kit xd17): `out/r17_vs_game_sheet.png` (Dolphin s7 | round 16 | round 17),
`out/r17b4_sheet.png` (battle 14: intro fly-over, send-outs, Earthquake's own camera + crack model, Metal Claw),
`out/r17n_sheet.png` (NAPS, battle 224, Shadow TEDDIURSA), `out/r17z_sheet.png` (ZOOK, battle 217, Shadow ZANGOOSE,
faints with the balls' down-in). JIT off (desktop): effects update <= 4.4 ms, draw <= 4.9 ms a frame, 43-60 fps.

Status (round 17's order):
| Item | State | Why / what is missing |
|---|---|---|
| 1 motions | works (data) / partial | idle, attack (the sequence head's motion word: Fx2), hit, faint, entry (row 1 at the ball's OUT: RECONSTRUCTED timing), the trainers' throw; status moves play their kind-3 sequence's motion. Not read: which code picks rows 2-7 when a move has no sequence |
| 2 move effects | partial | every move's own sequence plays (timing, model scenes, paths, colour flashes / tints, end markers, species' own rows); PARTICLES are stand-ins (GSparticle 3.2 not decoded), XD's type-4 kinds 1..9 not run, the effect scale not found, sounds not wired |
| 3 camera | partial | sequence cameras (ball open, Earthquake, intros ...) real; procedural shots RECONSTRUCTED (XD's shot code differs from Colosseum's: 0x801A6EA8 family, timelines in 0x34-byte rows) |
| 4 intro / balls | partial | stage fly-over, ball open / out, the faint's down-in (FaintFx1), trainers' throw; the trainer entry sequences (wzx_trainer_enter_*, intro_*), the wild intro, catch / SNAG sequences (wzx_snatch_* / yasei_*) not wired yet |
| 5 Shadow | partial | Shadow send-out sequence, the aura (and Reverse Mode's) by name - which code keeps the aura on is not traced; the Shadow moves' own sequences play (darkrush2 / darkattack ...); the reveal line flow is round 5's |

Gaps for the next round (precise):
* GSparticle 3.2: the bank's generator rows (16 bytes from 0x10 + 12 x textures; the structs at their offsets:
  floats for rates / sizes / angles) and the loader's parse 0x80130C38 + the simulation - then a Ps35-like player.
* Type-4 commands: XD's kinds 0..9 (jump table 0x80412DE8; parsers 0x801DFBE4 (kind 0), 0x801DFB18, 0x801DFA74,
  0x801DEB2C, 0x801DF864 ...): only kind 0 (colour lists) is read; the walk finds the next header instead of the sizes.
* The camera: XD's shot code (0x801A6EA8 calls 0x801A53D8 / 0x801A51D0 / 0x801A37DC / 0x801A4790; timelines
  0x8040B548 (8 rows) / 0x8040B6E8 (13 rows), 0x34 bytes each) - port it as a BattleCam36 variant (the r2
  constants map partly to Colosseum's: kit tools/align.py).
* Sequence placement: Colosseum's CamAxes3 / Place2 rules (world X, mirror bits) are not applied to XD's
  sequence cameras / world-placed scenes (turned by the battler's facing only); a stray small figure shows in
  some ball-OUT frames (a model scene record drawn where the game shows something else: not checked).
* The trainer entries / intros (events 0x5F.., 144..148, 251..256), the Snag (wzx_snatch_* rows 78..83, 164..211),
  the wild catch (yasei_* 257..307), win / lose (89 / 90), evolution (73 / 74 / 91..94): data imported, not wired.
* 24 sequence files do not walk (colo_name_* banners, some weather / colo_intro variants: their head mode differs).
* Sound effects: the sequences' type-5 ids are XD's sound table's (not played).

## Round 16 (2026-12-19): the opening's rig

| Piece | File | What it does |
|---|---|---|
| rig bake | `src/xd/Xd16Import.lua` (XdImport `-- xd16`, cacheVersion **17**) | `null_set` (character 133 of the opening floor: 17 joints, 17 clips, no mesh) is posed at import (HsdScene skeleton + the models' clip path + Skeleton.pose): each joint's world position and yaw every 2 frames per clip -> `data/generated/xd_r16.lua` (~230 KB) |
| riders | `src/xd/Xd16Opening.lua` (via `src/xd/Xd16.lua`, Xd6Field `-- xd16`) | 35.17 (k) on the rig plays clip k (play_sceneNN: k = NN - 1), 35.19 on it waits for the clip and the camera, 35.51 (rig, joint, 0) on a rider keeps it (by script value: riders are hidden when attached) on that joint, posed each frame at the camera's rate 0.5 (clip k's length = cam_light_(k+1)'s on all 17 scenes: read on the disc) |
| tests | `tests/xd_round16_test.lua` (12 checks) | sampling / yaw wrap / ends, the rig natives on a stand-in host |

Filmed (kit xd16): `out/r16o2_sheet.png`, `out/r16_contact.png` (game | round 16). The late scenes now show the S.S.
Libra lifted into the sky and the sailors on deck, framed by the scene cameras.

Gaps (round 16's order, not reached): the riders take the joint's position + yaw only (pitch / roll not applied:
the ship is not seen in the early sea scenes - its joint frame vs the model's axes is not settled); 35.111 (16 on the
rig in scene 1: taken as "17 clips", not read) and 45.16 (the 0x2053 object); the opening's lights / searchlights,
GPT1 particles, lens flare, the sea's clip; XD's battle camera / intro / balls / Shadow aura / move FX / motions;
sound effects; the field-room alpha scan; story from 330; the menu leftovers.

## Round 15 (2026-12-19): the opening cinematic plays; the sim stage's black stands fixed

| Piece | File | What it does |
|---|---|---|
| battle scene alpha | `src/xd/Xd15Battle.lua` (via `src/xd/Xd15.lua`, Xd6Field `-- xd15`) | the T1 stage's stands / arches / steps drew BLACK: their vertex colours carry ALPHA 0 (25 of 47 materials, measured by the kit's probe), they have no alpha map, so TexAlpha draws them with "replace" and the scene canvas kept alpha 0 there; the canvas composited with the alpha blend showed the black clear. After the scene pass (Gfx.finish) an XD battle's canvas gets alpha 1 (colour untouched), as the console never shows frame-buffer alpha. Colosseum battles unchanged (`ALL` flag) |
| scene cameras | `src/xd/Xd15Import.lua` (XdImport `-- xd15`, cacheVersion **16**) | every archive's type-0x18 DATs and small (<= 32 KB) type-0x04 DATs whose scene_data holds an ANIMATED camera -> EventCamera.PATH (keyed by file id; 235 on the USA disc). The opening's 17 `cam_light_NN` DATs are type 0x04 (camera + four lights) |
| the opening's floor | `Xd15Import.rooms` | floor 0xB6 (`opening_event`) had no room record (no collision, and its room DAT is ONE animated prop that RoomProps took whole): the room DAT is imported as a model (skeleton + clips: the sea and the night sky) and the floor gets a record with a borrowed zero-triangle collision; `_floors` gives it its REL's 13 characters (the S.S. Libra x2, its wake, Shadow Lugia, five helicopters, two sailors, `null_set`, Michael's stand-in) |
| opening | `src/xd/Xd15Opening.lua`, XdApp (`-- xd15`) | NEW GAME opens the opening floor (start.dol 0x8002FA6C) when the cache has it; its own script runs: hero_main -> opening_demo_movie -> play_init + play_scene01..17 -> 38.49 to the lab 2F -> battle 14. Natives: 38.17 (file ref = the handle), 33.27 / 33.31 (the cam_light camera through field/FieldEventCam at start.dol's rate 0.5: 0x801971C8), 35.19 (wait for the clip + camera), 35.51 (riders on a joint), 48.20 (A / START skip once seen up); the rest logged once (list below) |
| tests | `tests/xd_round15_test.lua` (30 checks) | the alpha rule, the camera keep rule, the event floor's record (synth / existing / room DAT), NEW GAME's start, the skip mask, the natives on a stand-in host (camera rate 0.5, the wait, riders, stubs) |

Filmed at SPEED 1 in the real app (kit xd15): `out/r15_contact.png` (game | round 15 | round 14), `out/r15o3_sheet.png`
(30 frames of the opening). The opening runs ~60 s and leads into the sim battle on the T1 stage with its stands drawn.

Stubbed natives (logged once per floor, answer 0) - the explicit list:
* opening: 35.58, 35.88, 35.105, 35.111 (the rig's animation file?), 38.58 / 38.59 (cam_light's model part), 44.16 / 44.17
  (the cam_light DATs' lights), 45.16 / 45.18 / 45.19 (the 0x2053 sea object and the room's 0x10 file), 0.154 (file
  release), 0.155 / 0.156 (round scenes 11-15), 0.157 (the lens flare `op_lensflare`), 33.17 / 33.28 / 33.48, 38.30;
  "not modelled" (returns 0): 35.107, 35.52, 35.18.
* story / lab (unchanged from round 14): 35.98, 35.41, 35.45, 58.17 / 58.18 (windows, logged), 47.16 non-stream
  sounds (sound 1395).

Gaps found and NOT done this round:
* The opening's RIG: character 133 is `null_set` - a DAT with joints and clips but no mesh, so the import keeps no
  model and 35.51's riders (the ship, Lugia, the helicopters, 11 attachments to joints 5..14) stay where 35.29 put them
  (0, 0, 0): the scene cameras frame them only partly. Needs a skeleton-only record (or baked joint tracks) and the
  meaning of 35.111 / 45.16 (which clip / file drives the rig per scene).
* The opening's lights (44.x), particles (shipsphere / lugiamouth / tractorbeam GPT1 banks), lens flare (0.157), and
  the sea object's own clip (the room is drawn static).
* Battles: XD's battle camera (Colosseum's Cam36Battle needs an XD Cam36 import: the wzx heads, the .pkx rows at
  0xE60, start.dol's shot constants / timelines at XD's addresses), the trainer intro, ball / Snag / recall sequences,
  the Shadow aura (effect 998's caller), move FX (Wzx33 / fx/* need XD's move -> sequence table) and the motions -
  still the round-4 BattleApp path with its RECONSTRUCTED intro sweep.
* Sound effects (XD's MusyX SE banks + the sound table's 0x21 / 0x31 rows), story from 330, the menu leftovers (IVs,
  "Obtained from", ITEM give / take, the SAVE lines, pocket dots, MART, PC, P*DA layout): not reached this round.
* The black-alpha rule may also hit XD FIELD rooms (Xd15Battle only fills battle scenes).

## Round 14 (2026-12-19): the opening sim battle's stage; scoping the rest

The user's report: the new game's opening battle "doesn't have the proper scene". The game's frames
(Dolphin, round 11 reference s6 / s7 - no new Dolphin run) show the sim battle on rock cliffs round a
stone ring; the port drew the Pyrite colosseum (a rusty dome).

| Piece | File | What it does |
|---|---|---|
| battle runner floor | `src/xd/Xd14Import.lua` (XdImport `-- xd14`), cacheVersion 15 | the floor start.dol's battle runner loads (0x8006495C `li r3, floor` -> 0x8010EEAC) -> the floor table -> its archive (the ancient colosseum stage); the field rows' first byte kept (meaning not read) |
| sim stage | `src/xd/Xd14Battle.lua` (Xd6Field `-- xd14`) | battles of kinds 15 (the opening sim), 14 (tutorial) and 10 all name field 3 (the Pyrite colosseum's floor, shared with the Pyrite battles of kinds 3 / 5): they are drawn on the runner's floor instead. RECONSTRUCTED rule (the swap's code not read; kind 15 checked against the frames) |
| tests | `tests/xd_round14_test.lua` (8 checks) | the li read from a stand-in DOL, the floor lookup, the field bytes, the kind rule |

Filmed (kit xd14, out/r14_contact.png): game | round 13 | round 14 of the opening battle.

Found and NOT done this round (the explicit gap list):
* The opening cinematic: NEW GAME in the game plays the `opening_event` floor first (Shadow Lugia and
  the S.S. Libra at sea: Dolphin s4 / s5); the port starts at its floor change's target (M5_labo_2F)
  and skips it. Its script: hero_main -> opening_demo_movie -> play_init + play_scene01..17, using
  45.16 / 45.18 / 45.19, 44.16 / 44.17, 33.27 / 33.31 (camera animation files), 35.105 / 35.51 /
  35.111, 38.58 / 38.59, 0.154..0.157 - none modelled.
* The sim stage's tiered stands / arches draw black (missing texture or lighting on those parts).
* Battles: XD's battle camera (intro sweep, send-out, attack / hit shots), the trainer intro, the
  Shadow aura / reveal, move FX through XD's effect tables, the ball throw / recall / catch
  sequences: still the Colosseum engine's.
* Sound effects: XD ships the same MusyX banks Colosseum's SoundImport / ColosseumAudio already play
  (common.fsys snd_se / snd_se_battle / snd_music_atmos sdir / proj / pool + sound/*.samp); XD's sound
  table rows for effects (Xd5Import reads only the stream rows, kind 0x1C) are the missing link.
* Natives logged in this round's runs: 35.98, 35.41, 35.45 (not modelled), 58.17 / 58.18 (windows,
  logged), sound 1395 (an effect).
* Menus (round 13's leftovers) and the story from 330: not advanced this round.

## Round 13 (2026-12-19): doors, lifts and the POKeMON Center heal from the disc; start.dol's text

The user's urgent request (doors / lifts / heal not as in XD) came first; everything below is read from
start.dol, the common script (the TCOD inside common_rel) and the room scripts. Dolphin was not used.

| Piece | File | What it does |
|---|---|---|
| doors | `src/xd/Xd13Door.lua` (Xd6Field `-- xd13`) | a come-near door row (common script fn 5 `door_open` = 38.24 mode 0) whose door is shut and not locked: its open flag set, the door model's OPEN clip, the player held (stands) until the clip ends, then walks on through the doorway (no wall push: XD's plane is flush with the opening) until he crosses the plane, then the plane's warp (the 0.5 s fade). Doors are held against FieldProps' nearness opening; the flags this sets are cleared when the floor is left (shut on the way back). Script-opened outside doors (XdFieldScripts.doorWalkIn) go through the same stop / open / walk / warp. |
| lifts | `src/xd/Xd13Lift.lua` (Xd6Field `-- xd13`) | the common script's `elevator` / `elevator_out` (fns 6 / 7) send 43.24 Colosseum's native-197 modes (0x81, 0xA4 / 0xA8, 0x24 / 0x28, 0xC0, 0x82); XD's door rows have Colosseum's layout: `Door23.table` answers on XD floors with the LIFT rows only, so `models/LiftDoors` runs the ride (door opens, walk in, turn, door shuts, ride clip, fade, arrival on the lift's joint, door opens, walk out, door shuts). |
| heal | `src/xd/Xd13Heal.lua` (Xd6Field `-- xd13`) | 35.101 = 0x801CF474: the nurse turns to the machine (room object id low half 0x1000+k = set k+1), the song fades, one ball model per member (the member's ball -> people_archive model) put on the machine's joint from the script's array 0x201 every 0.5 s, the member healed (HP, status, PP), the machine's clip for n balls (array 0x202), the jingle (a stream), the clip waited, the idle clip looping, the balls off, 0.7 s, the song back |
| text | `Xd13Heal` (XS.text + FightText72.lookup on XD floors) | start.dol's own message tables (the heal lines 50401-50407, the save lines ...) after the room / common tables |
| import | `src/xd/Xd13Import.lua` (XdImport `-- xd13`), cacheVersion 14 | the tables the boot code registers (0x80108D20), the heal machine's numbers from its instructions, the ball models, the lift rows |
| script arrays | XdScriptVM (`-- xd13`: `bytes13`) | a script's ARRY values read on demand (Xd13Heal.array) |
| tests | `tests/xd_round13_test.lua` (30 checks) | door rules + the hold / walk / warp sequence on a stand-in floor, bl / li decoding, a registered table found and decoded from a stand-in DOL, the heal's set rule and timeline |

Filmed at SPEED 1 in the real app (kit xd13, out/r13_contact.png): the lab's sliding entrance, an inner
lab door, Gateon's shop / house B / house C doors, the M5 lab lift 1F -> 2F, the Mt. Battle centre heal.

Still RECONSTRUCTED / not done: door and lift sounds (XD's MusyX effects are not ported); the door's own
task 0x80121ED8 is not read past the table (the hold-until-clip-end is Colosseum's native-96 rule); the walk-
out of a door on arrival (the player appears in front of the door, the door does not play); the black
between rooms is Colosseum's measured Black67 rule (not measured on XD: up to 4 s), and the lift's arrival
ride clip runs inside that black; the nurse's motion 1 is not mapped to a clip (she turns only).

Menu audit (round 13; the round-12 table with this round's changes):
| Screen | Status |
|---|---|
| title / top menu | matches (disc layout) |
| START | matches the rows; open slide added; the plate's height computed, not measured with five rows |
| party | gender marks on the panels added; ITEM give / take not done |
| party action window | matches |
| summary | 3D model drawn with the idle clip, B CANCEL / A INFO glyphs from uv_cmn_help_00, markings column; stats still use IV 0, no "Obtained from ..." memo line |
| ITEMS | close: the other pockets' strip dots are plain circles |
| SAVE | dark rounded plates; the game's saving lines are now available from start.dol's table (not yet wired into the SAVE window) |
| battle | HP numbers inside the box with the status tag, the party-balls row; the 4th command: CALL with a Shadow POKeMON out, else GIVE IN (RECONSTRUCTED rule, not checked against the game) |
| mart, PC, P*DA layout | not done |
| open / close animations, cursor sounds | START / party slide only; sounds not done |

## Round 12 (2026-12-19): menu parity (START order + SAVE, party action window, summary, battle windows)

| Piece | File | What it does |
|---|---|---|
| START rows | `src/xd/Xd12Menu.lua` (Xd7Ui `-- xd12`) | the game's rows read from start.dol (0x8005BC80: window 0x57 / 0x58, 0x8005BFCC): POKeMON, P*DA, ITEMS, SAVE, EXIT (no P*DA before it is owned); keys, touch |
| SAVE | `Xd12Menu.drawSave` | the hero's name / play time plates, YES / NO, system_tool text 142; YES saves |
| party actions | `Xd12Menu.partyKey`, `Xd11Party` | SUMMARY / SWITCH / ITEM / CANCEL at the lower right, "Do what with ...?", SWITCH swaps |
| summary | `Xd11Summary` | full-screen striped ground, type tags (fight_common's uv_icn_type_big_00), nature line, EXP points / next / bar (growth group), ability + description, gender mark, larger text |
| import | `XdBattleImport` (`-- xd12`), cacheVersion 13 | the species' growth group, gender ratio, abilities |
| battle | `XdBattleHud` (`-- xd12`) | the game's places: the player's box top left, the foe's top right, the Turn box, the name bar + command grid, the PP / Move Type window, the line at the lower left as wide as its text, hidden under the command windows; the game's cursor |

Menu audit (round 12; contact sheet kit xd12 tmp/contact12.png, ours | game):
| Screen | Status |
|---|---|
| title / top menu | matches (disc layout) |
| START | matches the rows and look; the plate's height is computed, not measured with five rows (no Dolphin frame with the P*DA owned) |
| party | matches the layout; gender marks missing on the panels; empty slots match |
| party action window | matches |
| summary | close: no 3D model (the face stands in); stats use IV 0 (the game's differ by 1-2); no "Obtained from ..." memo line; no A INFO glyph, B CANCEL glyphs drawn as plain text; left page-indicator column missing |
| ITEMS | close: header / strip / rows / help match; the pocket strip's dots are plain circles for the other pockets |
| SAVE | close: plates drawn with the brushed bar (the game's are dark rounded plates); the saving lines are short reconstructed ones |
| battle command / move / line | close: HP numbers drawn below the box (the game's inside it with the status tag); no party balls row; the 4th command reads CALL (the game's tutorial frame shows GIVE IN) |
| mart, PC, field OPTIONS (none in the game's START menu), P*DA layout | not done: Dolphin not driven there yet |
| open / close animations, cursor sounds | not done |

## Round 11 (2026-12-19): Dolphin reference frames, the game's own START / party / summary / bag

Dolphin (kit xd/xd11/dolphin, own -u user folder, the disc in place): XD's title text and
menus showed once the movie header said a memory card is in slot A (DTM +0x97 = 1; without
it the title sat on empty panels). From-savestate segments chain through the states that
Movie > Start Recording saves (py/drun.py --rec): boot -> title -> NEW GAME -> MICHAEL ->
intro -> the HQ lab. Reference frames: START (m1), party (m2, m3), the party's action menu,
the four summary pages (u1-u4), the ITEMS pockets (i1-i3), SAVE (v1), OPTIONS (y7).

| Piece | File | What it does |
|---|---|---|
| import | `XdUiImport` (`-- xd11`), cacheVersion 12 | pocket_menu, pcbox_menu, waza_menu, topmenu, pcbox_pocket_menu files (GTX, REL) as read |
| START | `Xd10Menu.drawStart` / `startRects` | the right-hand plate, grey-rimmed capsules, the red capsule + the dot-and-arrow cursor, as the reference frame |
| party | `src/xd/Xd11Party.lua` | uv_pkm_panel_00 / _01 (Shadow) / _04 (selected) panels, members 1-2 big at the left, 3-6 small at the right, prompt + CANCEL |
| summary | `src/xd/Xd11Summary.lua` | four pages, uv_pkm_status_00's own titles, striped red ground, stats from base stats |
| bag | `src/xd/Xd11Bag.lua` | the pockets' header + strip, pocket_menu's texts, the red pocket mark, the help window |
| font | `Xd7Ui` (`-- xd11`) | every LOVE print in an XD field goes through the disc font |
| teacher | `Xd10Field` (`-- xd11`) | 40.28 code 57 = the move's name; played in the app (EEVEE learned HELPING HAND) |

Menu audit (round 11):
| Screen | Art | Layout | Font | Dolphin side by side |
|---|---|---|---|---|
| title, top menu | disc | disc | disc | frames y9 / s2 |
| START menu | disc pieces | measured on the game's frame | disc | yes (m1) |
| party | disc (pocket_menu) | measured | disc | yes (m3) |
| party action menu (SUMMARY / SWITCH / ITEM) | not drawn yet | - | - | reference m3/m4 |
| summary 4 pages | disc titles, drawn rows | measured | disc | yes (u1-u4) |
| ITEMS pockets | drawn frames, disc mark and texts | measured | disc | yes (i1-i3) |
| SAVE | not ported in the field | - | - | reference v1 |
| OPTIONS (title) | disc (XdTitle) | disc | disc | reference y7 |
| talk box | disc colours | reconstructed | disc | - |
| P*DA | disc (uv_pda_all_00) | reconstructed | disc | not reached in Dolphin |
| mart | Colosseum's | reconstructed | disc (now) | not reached |
| PC (pcbox_menu) | imported, not drawn | - | - | not reached |
| battle windows / HUD | disc | reconstructed | disc | tutorial battle frame (s7) |

## Round 10 (2026-12-19): one store, the walk net, the MOVE TEACHER, a heart opened by play, story 310

| Piece | File | What it does |
|---|---|---|
| one store | `src/xd/XdState.lua` (`-- xd10`) | flags and values are one table by id (0x801A0364): a flag reads as value 1 and back; EAGUN's battle scene no longer replays (hero_main reads VALUE 1178 that the scene sets as a FLAG) |
| walk net | `src/xd/Xd10Field.lua` (installed by Xd6Field) | a scripted walk with no progress for 2 s ends at its target, logged loudly |
| loop net | `src/xd/Xd8Field.lua` | talks only (a room's main loop repeating a line is the game's flow) |
| import | `src/xd/Xd10Import.lua`, `XdImport` / `init` (`-- xd10`), cacheVersion 11 | the species' level-up moves |
| teacher | `src/xd/Xd10Field.lua` | 40.64 the move list, 37.17 / 37.20 / 37.34 / 37.35 / 37.38, 43.61 / 43.63 coupons; 38.22 (room, entry) warps |

Story: 270 -> heart opened by WALKING (TEDDIURSA 3000 -> 0 in 382 s at SPEED 8, 50 000
units; no aid) -> the RELIC STONE pressed for real (check_shrine, no aid) -> picker ->
purified -> 280 -> 290 -> 300 -> MT. BATTLE: booth 1 (MIRU) and booth 2 (CRIDEL) battles,
booth 3 (VANDER, flags 1436 / 1431) -> D2_pc_1F talk_010_senety -> 310. The driver still
places the player in front of each booth's plane (the kit's travel), then walks through it.
Checkpoints (kit ckpt/): ckpt_r6_r10_heart_open, ckpt_r6_r10_story280_play, ckpt_r6_story300,
ckpt_r6_r10_story310.

P*DA loop (user): D2_out's hero_main sends mail 3 (49.20) every tick while flag 1662 (the mail
row's flag) is clear; receiving never set it, so the P*DA reopened after every close. Fixed:
receiving a mail sets its row's flag (Xd10Field); plus a MENU SAFETY NET - a P*DA a script
opens is refused (logged) when the same script opening already happened since the player's
last fresh press. Field menu (user goal "the game's own menus"): the START / POKeMON / ITEMS
pages draw uv_str_root_00's own pieces (Xd10Menu: the dark capsule rows, the red selected
capsule, the brushed-metal plate and bar); placement still RECONSTRUCTED.

Menu audit (round 10; kit shots/r10a_*):
| Screen | Art | Layout | Font | Motion / sounds |
|---|---|---|---|---|
| title (PRESS START, top menu) | disc | disc (XdTitle) | disc | disc |
| talk box | disc colours (uv_common_kaiwa00) | reconstructed | disc | reconstructed |
| START menu | disc pieces (uv_str_root_00 / _csr) | reconstructed | disc | none |
| POKeMON party | disc pieces | reconstructed | disc | none |
| summary / status | placeholder (Colosseum) | placeholder | LOVE | none |
| ITEMS (pockets) | disc pieces | reconstructed | disc | none |
| P*DA top / mailbox / Shadow Monitor / Strategy Memo | disc (uv_pda_all_00) | reconstructed (fitted) | disc | reconstructed |
| party picker (tutor, relic stone) | disc pieces | reconstructed | disc | none |
| battle HUD (HP boxes, faces) | disc (fight_common) | reconstructed | disc | partly |
| battle command / move / bag windows | disc pieces (fight_common) | reconstructed | disc | none |
| world map | disc (worldmap) | reconstructed | disc | partly |
| mart / shop | Colosseum's | reconstructed | LOVE | none |
| PC boxes / item storage | not ported | - | - | - |
| SAVE / OPTIONS | not ported (in-field) | - | - | - |
| Purify Chamber | not reached | - | - | - |
| name entry | disc files imported (name_entry_menu), screen not checked | - | - | - |

Dolphin: kit xd/xd10/dolphin (own -u user folder, the disc in place): XD boots to the title;
the title menu shows its panels without text and did not answer A / START in two tries -
the P*DA and the aura comparisons were not reached.

## Round 9 (2026-12-19): the tutor's picker, the loop safety net, the relic stone, Reverse Mode's harm

| Piece | File | What it does |
|---|---|---|
| picker | `src/xd/Xd8Field.lua`, `Xd7Ui` (`-- xd9`) | 40.33 / 50.17 open the field menu's party page ("Choose a POKeMON." from pocket_menu): A picks, A on CANCEL / B / pad B / a tap outside cancel |
| safety net | `src/xd/Xd8Field.lua` (XS.message / XS.menu wraps) | the same message more than 3 times in one talk with no player choice between ends the talk, logged loudly with the script position |
| relic stone | `src/xd/Xd8Field.lua` | 50.17 purifies a party Shadow POKeMON whose heart is open (state 4 = purified, read); 43.59 counts purified records |
| tutor text | `src/xd/Xd8Field.lua` | 37.22 species, 40.28 code 50 = the species' name |
| clips | `src/xd/Xd8Field.lua` | 35.17's same-clip rule read from the disc (0x8029D950) |
| battle | `src/xd/XdBattle.lua`, `Xd7Heart.lua` (`-- xd9`) | trainer models one row later (EAGUN = pkx_logan), Reverse Mode's turn-end harm, no natural end, purified POKeMON no Shadow in battle |

Story: 270 -> 280 by the relic stone (HARNESS AID: one heart set to 0; the shrine's A-press
row run by the driver) -> 290 -> 300. 310 waits on flag 1431, which no script sets (native:
the MT. BATTLE challenge, talk_108_gyma_m0 / mtbtl_menu_1..3, not ported).

Not done in round 9: the Shadow aura / reveal and XD's battle camera / trainer intro (leads:
the effect table 0x804100F0, 8-byte rows, effect 997 = wzx_dark_pokemon, 998 =
wzx_dark_pokemon_battle; the caller that plays 998 in battle not found); the P*DA's layout
(0x8005F4C8 is a message window, table 0x802FC8F0 row 0x97 = message 0x4BD, not the P*DA);
the move list 40.64 (answers 0 = "no moves I can teach"); MT. BATTLE.

## Round 8 (2026-12-19): the map's unlock table, story 200 -> 300, the user's three bugs

| Piece | File | What it does |
|---|---|---|
| import | `src/xd/Xd8Import.lua`, `XdImport` / `init` (`-- xd8`), `cacheVersion` 10 | the world map's destination rows (unlock value, room, description), the story milestones, each battle field's stage archive, the POKeMON faces (poke_face) |
| map | `src/xd/XdWorldMap.lua` (`W.discDests`, `-- xd8`) | the destinations from the disc's own table: open = unlock value 0 or set; AGATE opens at story 200 (hand_parts) |
| stages | `src/xd/XdBattle.lua` (`-- xd8`) | each battle stands on its field's own stage archive (Zook: M6_out_bf, Eagun: the shrine) |
| HUD | `src/xd/XdBattleHud.lua` (`-- xd8`) | the face in the box's circle (the top face of the GTX's two), the HUD text in the disc font |
| natives | `src/xd/Xd8Field.lua` (installed by Xd6Field) | the party (43.34, 43.44, 37.24 Shadow, 37.26 id, 37.27 gauge, 43.59 open hearts), the party picker 40.33 (waits; CANCEL = -1), 35.17 same clip not restarted, a pkx model's idle row |
| doors | `src/xd/XdDoors.lua` (`-- xd8`) | an XD door is held shut instead of looping its first clip |

Story: 200 -> AGATE by the map (no aid) -> 260 -> 270 (EAGUN's battle started by his talk
script, won) -> 280 (check_shrine; HARNESS AID: one Shadow POKeMON's heart set to 0, and
the shrine's A-press row run as FieldEvents would) -> 290 -> 300. Checkpoints (kit ckpt/):
ckpt_r8_story260_shadows (harness merge), ckpt_r8_story270, ckpt_r6_story280,
ckpt_r6_story300, ckpt_r8_story300_d2out.

User bugs fixed in round 8: the D2_pc_1F move tutor's endless "can't teach a SHADOW
POKeMON" (37.24 was "any POKeMON" and 40.33 answered at once: the tutor's loop asked
again for ever); the lab's automatic doors cycling (PropAnim looped every set that
Colosseum's door table does not name); 35.17 restarting the same clip.

Not done in round 8: XD's battle camera / trainer intro / Shadow aura (lead: XD's
wzx_dark_pokemon_battle, archive 0x5A1, through Colosseum's ShadowReveal / SeqPlayer1);
the P*DA window code (0x8005F4C8 opens window 0x97 through the generic window code
0x8010EEAC / 0x8010EDBC: its layout table not read); Reverse Mode's harm and natural end;
the step length of the heart gauge; the trainer's battle model at the shrine (a stand-in
model shows); the Shadow record state 4's setter.

## Next round (6) (written in round 5; round 6 above)

* XD's P*DA screen (`pda_menu`'s 0x30 sets), the P*DA beat end to end.
* The field songs by floor (the code that starts a floor's song), the rest of the
  Shadow link (DTNR / DPKM fields), Reverse Mode, the battle camera and intro.
* The world map's real rule (open places, markers, the scooter ride).

## Round 5's plan (as written in round 4; done above, except as noted)

* Speaker names (the name table's key), the P*DA scene and the P*DA screen
  (`pda_menu`: its 0x30 sets read with XdSwf30 now).
* XD's battle windows from `fight_common`'s `uv_btl_*` textures, the trainer
  intro, Shadow POKeMON (DDPK), the trainers' sight battles; Gateon's events
  (battles 217 / 218 in M6_out's scripts).
* The world map's real rule (open places, markers, the scooter ride).

## Round 4's plan (as written in round 3; done above, except as noted)

* The 0x30 node / key blocks (title logo animation, PDA / menus), XD's top
  menu + name entry (window rows like Colosseum's Name31).
* The P*DA (first story item, M5_apart), the trip to Gateon: the world map
  screen from `worldmap.fsys` (`w_map` + its cameras) instead of the list.
* Natives still logged: 35.41 / 35.45 / 35.98, 33.44, 47.* (sound), 58.*
  (windows), the opening's remaining scene natives (class 44 / 45 / 46).
* Battles (round 5 in the roadmap): DeckData rows, the battle-sim battle 14.

## The survey in short (FORMATS.md has the evidence)

* **Same, read unchanged**: disc containers, FST, `.fsys` + LZSS, HAL DAT
  scenes (rooms, objects, characters, POKeMON bodies), GX textures, joint /
  material animation, IK, TEV, room props, `.ccd` collision, `.msg` tables,
  REL containers, GTX / GPT1 / camera DAT headers, the MusyX SFX banks.
* **Changed, adapted in round 1**: `.pkx` header (0xE60 + particle block),
  the field character table (0x34-byte rows).
* **Changed, not read yet**: scripts (TCOD: FTBL / HEAD / CODE / GVAR /
  STRG / VECT / GIRI / ARRY, a word-based bytecode); room placements live
  in the scripts (GIRI + VECT), not in the room REL tables; trainers and
  Shadow POKeMON in `DeckData_*.bin` (DTNR / DPKM / DTAI / DSTR / DDPK)
  instead of common_rel; streamed music (`I_SF` 0x28 / 0x2A) instead of
  MusyX songs; THP movies inside `.fsys`; new 2D sets (0x30, 0x32).
* **common_rel**: 61 tables (Colosseum 45); the species rows grew to 0x124,
  415 species; moves 375 x 0x38.
* **Rooms** (181 field archives + 48 battle fields). Areas by prefix, named
  from their contents (models, texts) - **unverified** where marked:
  `M1` Phenac City, `M2` Pyrite Town, `M3` Agate Village, `M5` Pokemon HQ
  Lab (Michael's start), `M6` Gateon Port, `S1` Outskirt Stand (Mirror B.,
  Willie), `S2` the Snagem hideout (unverified), `S3` the Cipher lab of the
  opening (unverified), `D1` a Cipher lab / garage area (unverified), `D2`
  Mt. Battle (rest rooms 1-9, the prize room, the crater colosseum), `D3`
  the S.S. Libra, `D4` Realgam Tower, `D5` the Cipher Key Lair, `D6`
  Citadark Isle (fort, dome), `D7` unverified, `T1` the ancient colosseum,
  `esaba_A/B/C` the Battle Sim (unverified), `B1` battle stages, `TEST*` /
  `Script_test` debug rooms. The Pokespots are not yet placed (round 3).
* **Purification**: the Purification Chamber's archive is not identified
  yet; `relivehall_menu`, `hologram_menu*` and the per-species `poke_dance`
  sets are the candidates (round 6).
* **Battles**: same battle engine family; XD's battle assets (`fight_common`,
  `battle_disk`, `_bf` fields, `wzx_` moves) have Colosseum's shapes; the
  rule / AI / Shadow data moved to the decks; XD adds Shadow Lugia's
  XD-only moves, Hyper Mode changes (Reverse Mode), the Snag Machine rework.

## Roadmap (phased; each phase reuses Colosseum code through adapters)

1. **Import** (round 1, done for the first layers): + `.wzx` move
   animations, GTX menus, fonts, GPT1, camera DATs, the DOL's tables
   (species / moves / items from common_rel through `ColosseumTables`-style
   slot readers), DeckData rows. Bump `cacheVersion` with every new layer.
2. **Title / front end**: `title.fsys` (its TCOD `menu_title`, the 0x30
   animated background, `rinto` on the title), `topmenu`, the opening
   movies (THP out of `.fsys`), save / continue in `xd_save/` - through the
   Colosseum front end (`src/colosseum/front`) with an XD layout adapter.
3. **Field**: an XD placement adapter (GIRI + VECT -> the Colosseum field's
   characters / entries), doors and warps (common_rel's floor / door tables),
   talk (message tables are already in the cache), the PDA.
4. **Scripts**: `XdScriptVM` for TCOD (CODE words, FTBL entry points, the
   GIRI object classes) and XD's natives, mapped onto the Colosseum field
   natives where they match (message boxes, moves, camera, flags).
5. **Battles**: deck readers (DTNR / DPKM / DTAI / DDPK), XD's rule changes,
   Shadow moves and Reverse Mode, the Snag Machine; the Colosseum battle
   runtime with an XD rule adapter. Streamed music (I_SF) here too.
6. **Purification Chamber**: the chamber's data and UI (tempo, the nine
   sets), Pokespots (snacks, Munchlax / Bonsly / Wooper), the Cipher Key
   Lair, Mt. Battle.
7. **Story to the credits**: Gateon -> Agate -> Pyrite -> the S.S. Libra ->
   Realgam -> Citadark Isle, Shadow Lugia, the ending + staff roll movie.
8. **Post-game**: Mt. Battle's 100 trainers, the Orre Colosseum, the Battle
   Sim / Imasugu quick battles, Michael's mail (Mirror B., Ardos ...).
9. **Later**: online (the Colosseum WS link rooms / battles with XD's
   CompatRules), XD+ extras in the spirit of COLOSSEUM+.

## Round 3's plan (done above, except the world map screen)

* The title: `title.fsys`'s 3D scene + camera DAT + the 0x30 logo set.
* The script VM at run time in the field.
* The world map (warps to 910), the remaining 72 floors' rooms.

## Round 2's plan (done above)

* Read TCOD CODE: an instruction census over all 234 scripts (word layout,
  operand sizes, call / jump / return), the FTBL / HEAD entry points, the
  GIRI rows; then a first `XdScriptVM` that runs a room's setup function far
  enough to place its characters (GIRI + VECT) in the Colosseum field.
* Doors / warps between the HQ Lab rooms (common_rel's floor table: find the
  XD slots the way `ColosseumTables` does), so Michael can walk the HQ Lab
  and step outside.
* start.dol: the motion-slot code (confirm idle / walk / run = clips 0 / 3 /
  5), the new-game floor (the real start room instead of `XdApp.START`).
* The title screen (title.fsys) through the Colosseum front end.
