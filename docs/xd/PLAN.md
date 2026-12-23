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
