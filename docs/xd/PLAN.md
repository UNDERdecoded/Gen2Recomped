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
