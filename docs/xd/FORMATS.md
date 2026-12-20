# Pokemon XD: Gale of Darkness: disc and file formats (survey, round 1; round 2: scripts, floors)

What XD stores and which of the Colosseum port's readers take it unchanged.
Nothing here is game data: no tables, no text, no hashes, no offsets into
specific files beyond structure. Every point was checked on the user's USA
disc in round 1 by the kit's probes (scratch_claude/xd/xd1/tools) unless it
is marked **unverified**. The Colosseum formats themselves are in
`docs/colosseum/FORMATS.md`; this file only says where XD agrees or differs.

Status key: **same** = a Colosseum reader decodes every XD file of the kind
(sweep over the whole disc), **adapted** = read through a small XD adapter
(`src/xd/XdFormats.lua`), **differs** = a different format, not read yet,
**seen** = structure identified only.

## The disc

| | Colosseum (GC6E01) | XD (GXXE01) |
|---|---|---|
| header name | `Pokemon Colosseum` | `POKeMON XD` |
| apploader date | 2002/09/05 | 2004/05/21 |
| disc / version byte | 0 / 0 | 0 / 0 |
| image | 1,459,978,240 bytes (CISO, 2 MiB blocks) | same size, CISO |
| FST files | 1,872 | 2,562 |
| `.fsys` archives | 1,852 | 2,540 |
| DOL | 3.78 MB | 4.33 MB (text 0x800056A0 + 0x2E48E0; bss 0x804205C0 + 0xCF7C4) |
| loose files | `movie/*.thp`, 7 `.samp` banks, `.toc`, 6 `.bin`, banner | no `movie/` folder; 3 `.samp` banks (`snd_music_atmos`, `snd_se`, `snd_se_battle`; no `snd_music`), `GSfsys.toc`, 17 `.bin` (`maxbtl*`, `maxcng*`, `coupon`, three `bg*thumbcode`), banner |

Identity: the import accepts game code `GXXE` plus the file system's shape
(common / title / deck_archive / field_common archives present:
`XdImport.checkDisc`). The repo stores **no hash** of the disc; the cache
records the FST SHA-1 it computed from the player's own disc.

The CISO, plain ISO and every container reader (`DiscImage`, `GcDisc`) are
**same**.

## .fsys archives - same

Every archive parses with `src/colosseum/Fsys.lua` (version 0x201 on both
discs; LZSS unchanged). XD names a few entries with the "full name" field
(`DeckData_*.bin`, some `*_fr_00.gtx` textures); a few localised archives
carry entries with no name at all (`(null)`), notably the streamed-music and
movie archives.

Archive families (round-1 count): 1,412 `wzx_*` (move animations), 603
`pkx_*` (POKeMON + trainer battle models), ~190 room archives (`B1_`,
`D1_`..`D7_`, `M1_`..`M3_`, `M5_`, `M6_`, `S1_`..`S3_`, `T1_`, `esaba_A/B/C`;
48 of them `_bf` battle fields), 133 `stm_*` streamed music, 31 `movie_*`,
menus (`title`, `topmenu`, `pda_menu`, `pcbox_*`, `pokemonchange_menu`,
`relivehall_menu`, `hologram_menu*`, `bingo_*`, `toolbattle_menu*`,
`waza_menu`, `name_entry_menu`, `worldmap`, `world_map`, ...), five-language
copies (`_fr _ge _it _sp`) of the text-bearing menus, and the sets
`people_archive` (296 character models), `poke_body` (826), `poke_face`
(423), `poke_dance` (836), `stm_se_nakigoe_archive` (776 cries).

## File types inside .fsys

| Type | Colosseum | XD | What | XD status |
|---|---|---|---|---|
| 0x02 | 178 | 273 | room models (HAL DAT) | **same** (268 decode with meshes; 5 `empty_model` stand-ins in the ending scenes) |
| 0x04 | 1,100 | 918 | object / character models | **same** (801 with meshes; 117 without: camera-shake and null sets) |
| 0x06 | 124 | 177 | room collision `.ccd` | **same** (all decode; 10 hold no triangles: test rooms, two colosseums, a viewer room) |
| 0x08 | 78 | 0 | MusyX song sequences | **gone**: XD streams its music (0x28 / 0x2A) |
| 0x0A | 168 | 211 | message tables | **same** (211 / 211, 31,056 messages imported) |
| 0x0C | 162 | 205 | fonts | seen (same header shape as Colosseum's) |
| 0x0E | 175 | 234 | scripts | **differs**: TCOD (below), not Colosseum's 0x01000101 bytecode |
| 0x12 | 1,487 | 1,765 | GTX 2D textures | seen (same header shape: u16 w, u16 h, format) |
| 0x14 / 0x24 | 54 | 77 | GPT1 particles | seen (same `GPT1` magic) |
| 0x18 | 160 | 199 | camera DATs | seen (same) |
| 0x1C | 169 | 261 | REL modules | **same** container (`RelModule`); room tables **differ** (below) |
| 0x1E | 527 | 602 | `.pkx` | **adapted** (header, below) |
| 0x20 | 1,098 | 1,401 | `.wzx` move animations | seen (same header shape; not imported in round 1) |
| 0x22, 0x26, 0x00 | | 2 / 1 / 37 | misc. blobs; MusyX pool / proj / sdir (type 0) | seen |
| 0x28 / 0x2A | - | 515 / 515 | **new**: streamed audio, a 0xC0-byte `I_SF` header + the sample data (2 MiB blocks) | differs |
| 0x2C / 0x2E | - | 28 / 28 | **new**: THP video header (`THP\0`) + frame data, wrapped in `movie_*.fsys` | differs (Colosseum's `.thp` were loose files) |
| 0x30 | - | 116 | **new**: a 2D animated picture set (title background, PDA / bingo pieces; header u32 7, counts) | seen |
| 0x32 | - | 836 | **new**: per-species 2D animation (`poke_dance`: `<species>` and `<species>_c`, 0x3320 bytes each) | seen; use **unverified** (PDA / Purification Chamber candidates) |
| 0x34 | - | 18 | **new**: `DeckData_*.bin` (`DECK`) trainer / Shadow decks | **adapted** (section reader) |

## Models and textures - same

The full import decoded every model the round-1 import reads: 1,793
entries (rooms, objects, characters, POKeMON, trainer models), **0 decode
errors**, 5.19 M vertices, 8,396 distinct textures (DXT1 from CMPR, RGBA
otherwise), 45,017 joint-animation clips, 337 models with IK chains, 803
with material animation. `HalDat`, `HsdScene`, `GxTexture`, `TexCodec`,
`HsdAnim`, `RoomProps`, `BigSetImport`, `MatAnimImport`, `TevImport`,
`IkImport` all run unchanged through `ColosseumImport._model`.

XD's character models carry a fixed 155-slot animation list (most slots
empty); clips 0 (2 frames: the bind pose), 3, 5, 10 (~30-frame cycles) and
4 / 6 (5 frames) are on every character checked. **Round 2, start.dol**: the
motion request 0x8019FCB4 (the clip id stored at +0x18 of the move state) is
called by the move step 0x8019FB90 with 3 (walk) or 5 (run, the state's run
flag) and with 10 when the move stops (0x8019F9A4 / 0x8019FA28): idle /
walk / run = **10 / 3 / 5** (`XdImport.FIELD_SLOTS`). **Wrong (round 3)**: those
are the move state machine's request ids (0x8019F2B8 switches on them), not
clips. start.dol carries the motion NAMES: a table of 0x28-byte rows at
**0x8041819C** { u32 id (0x275 + k), u32 clip k, char name[32] } (read it there;
the rows used: clip 3 the idle loop, 5 the walk loop, 8 the run loop, 4 / 6 / 7 / 9
their starts / ends, 10 a seated loop, 11..13 a talk start / loop / end). The frame counts agree on every
character model (the 5-frame starts / ends, 30-frame loops, a 16-frame run
loop; seated NPCs have clip 10 only). Idle / walk / run = **3 / 5 / 8**
(round 3, `cacheVersion` 4); Michael's stand loop is his clip 3 (31 frames).
The talk clips of message mode 2 (11 / 12 / 13 then 3) are CHAT1 + IDLE0.

## .pkx - adapted

Colosseum: a 0x40-byte header, then the DAT. XD: `+0x00` u32 DAT size,
`+0x08` u32 the size of a GPT1 particle block, `+0x10` u32 motion count
(0x11 on every species model), `+0x14` i32 size class; the header and its
0xD0-byte motion rows end at **0xE60** (0x84 + 17 x 0xD0, 32-aligned); then the
particle block (32-aligned), then the DAT. Checked on all 602 entries (587 at
0xE60 with no particle block, 15 after one). `XdFormats.pkxDat`.

## Scripts: TCOD - read (round 2)

`"TCOD"`, u32 total size, then sections, each a 0x20-byte header (`MAGIC`,
u32 size, +0x10 u32 item count, +0x14 a second count) and a body. The
loader is start.dol **0x8023D680..** (each section found by magic, its body
stored in the script object): HEAD +0x940, CODE +0x944, GVAR +0x94C (count
+0x948), STRG +0x954, VECT +0x95C, GIRI +0x964 (count +0x960), then FTBL and
ARRY.

* `FTBL` (u32 code offset, u32 name offset) rows; the code offset is a WORD
  index into CODE, the name offset counts from the section start.
* `GVAR` (u32 type, u32 initial value) rows: the script's globals.
* `STRG` NUL-terminated strings (a push names its byte offset).
* `VECT` f32 x3 rows. `ARRY` u32 offsets of arrays.
* `GIRI` (u32 group, u32 index) rows: the script's characters. Group = the
  floor's GIRI group (floor table +0x2C) -> index = the room REL's character
  row; group 0 index 0x64 = the player.

### The interpreter (start.dol 0x8023B900)

One big-endian word per instruction: **u8 opcode, u8 sub, u16 param**. The
loop reads the opcode byte and switches through the 18-entry jump table at
**0x8041889C**; the stack holds 8-byte values (s16 type, s16, u32 value) and
grows down; +0x0C is the frame pointer, +0x14 the frame stack, +0x18 the
result registers.

| op | name | what (handler) |
|---|---|---|
| 0x00 | nop | (0x8023B96C) |
| 0x01 | operator | sub < 0x20 unary on the top (0x8023C898, table 0x8041893C), else binary (0x8023C5C8, table 0x804188E4): the one below OP the top, one popped |
| 0x02 | push | sub = type: 0 / 1 / 2 / 0x35 the next word (pc += 8); 3 STRG + param; 4 VECT row param (x12); 0x2C GIRI row param (x8) (0x8023BA94) |
| 0x03 | load | sub & 15 = level: 0 GVAR[param], 1 frame[param] (signed: > 0 arguments, < 0 reserved locals), 2 result[param], 3 the host's object (0x8023BBA4) |
| 0x04 | store | pop into the variable (0x8023BEF8) |
| 0x05 | set vector | component sub >> 4 of a vector variable (0x8023C098 -> 0x8023FA70) |
| 0x06 | pop | sub values (0x8023C154) |
| 0x07 | call | push the return address (type 0x35), push the frame, pc = CODE + ((sub << 16) + param) x 4 (0x8023C1C0) |
| 0x08 | return | restore the frame; the top is the return address; 0 ends the thread (0x8023C22C) |
| 0x09 | native | class sub, function param (0x8023C2A8 -> 0x8023ACDC): class 0 functions 0x10..0x35 in the core (table 0x80418804), classes 4 / 7 / 0x36 in the core, the rest through the host's vtable (+8); the result goes to result[0]; a native that returns "wait" stops the loop |
| 0x0A / 0x0B | jump if true / false | pop the test (0x8023C2E0 / 0x8023C338) |
| 0x0C | jump | (0x8023C390) |
| 0x0D / 0x0E | reserve / release | push / pop sub zero values (0x8023C3B4 / 0x8023C4F4) |
| 0x0F | exit | end the thread (0x8023C564) |
| 0x10 | line | a debug line number (0x8023C58C) |
| 0x11 | ref | load by reference (0x8023BC98) |

Operators (from the handlers' arithmetic): unary 0x10 not, 0x11 negate,
0x16 / 0x17 / 0x18 a vector's x / y / z; binary 0x20 xor, 0x21 or, 0x22 and,
0x23 +, 0x24 -, 0x25 *, 0x26 /, 0x27 %, 0x30 ==, 0x31 >, 0x32 >=, 0x33 <,
0x34 <=, 0x35 !=.

The field host's objects (vtable 0x8040B9C0; its load 0x801BD228): level-3
param 0x80..0x120 = character (type 0x23) = GIRI row param - 0x80;
0x200..0x2FF = array (type 7) = ARRY row; below 0x80 the singleton object of
class param. Its native dispatch 0x801BDF6C switches classes 0x21..0x3C
(table 0x8040BC5C; class 0x23 characters -> 0x801C3EA8).

### The census (all 234 scripts, the kit's run of `XdScriptCode.census`)

232,012 instructions, **no unknown opcode, every call lands on an FTBL row
(1,470), every jump inside CODE (8,256)**. Opcodes: push 60,458, line
36,922, pop 33,619, native 33,310, load 24,461, ref 14,653, operator 7,751,
jump-if-false 4,910, jump 3,345, return / release 2,900 each, store 2,812,
reserve 1,832, call 1,470, nop 403, set vector 265, jump-if-true 1. Push
types: int 47,540, float 12,408, vector 318, string 192 (no GIRI push).
Load levels: object 15,059 (+ 9,773 refs), result 5,423, frame 2,696 (+
4,699 refs), global 1,283. 344 distinct natives in 22 classes (0: 5,315,
7: 729, 33: 2,320, 35 characters: 17,211, 37..60 the rest).

Natives the round-2 host models (meanings from the scripts' own use;
arguments in push order, the receiver pushed last):
0.131 set a game value (id last), 0.132 a flag, 0.133 a game value, 0.136 a
debug print; 35.16 (on) show / hide, 35.29 (x, y, z) place (the opening
event hides its four extras at y = 1000), 35.31 (rx, ry, rz) turn, 35.73
(message, k) a message box (4,069 uses: the talk text); 38.49 (a, b,
entry, room) the floor change.

## Floors - read (round 2)

**The floor table** (common_rel; the prolog stores it in slot 0x804E8A34,
its count through 0x804E8A30; start.dol **0x80123198** walks the 0x40-byte
rows comparing +0x02 with the wanted room id): +0x00 u8 the area, +0x02
u16 the ROOM ID, +0x08 the room info slot, +0x0C / +0x10 / +0x14 DOL
addresses of three records {?, count pointer, table pointer} for the
characters / entry points / boxes, +0x2C u32 the GIRI group. 286 rows on the
USA disc.

**Room RELs**: the prolog stores its tables into those records (lis / addi /
stw pairs, `RelModule.prologTables`), so each room id is matched to its
archive by the REL's own stores: 214 of 286 floors (the others are
menus / battle / world-map ids with no room REL). Rows are the Colosseum
layouts: characters 0x24 (`RoomRel.npc`; +0x06 the character-table row,
+0x14 the talk function 0x0100xxxx = FTBL row xxxx), entry points 0x10
(`RoomRel.entry`), boxes 0x34 (kept raw). A character row's flag bit 31
reads as "shown when the room loads" on the HQ rooms (the extras for later
scenes have it clear) - **unverified** in start.dol.

**Interaction table**: the Colosseum shape and reader (`RoomLinks`, 0x1C
rows; 832 rows, the common script id 0x0596 like Colosseum's): warps (4),
doors (5), lifts (6), messages (0x0B/0x0C), room functions.

**Door table**: rows of 0x18 starting 0xFFFFFF01: +0x04 the door's index in
its room, +0x08 u16 room id, +0x0A u16 its open flag, +0x10 the door
model's file id (37 rows).

**The new game** (start.dol **0x8002FA6C**: after the name entry, `li r3,
0xB6; li r4, 0; bl 0x801202E0`) enters room 0xB6 = the opening event's
floor; its `hero_main` ends with native 38.49 -> room 141 entry 0, the Pokemon
HQ Lab 2F: the first field room.

## Room RELs - container same, tables through the prolog

All 261 RELs parse (`RelModule`). Round 1's reading (placements in the
scripts) was wrong: the REL's prolog stores the tables into the floor
table's records (see "Floors"); the scripts' GIRI rows name them and the
setup moves / hides them.

## common_rel - same container, new layout

704 KB (Colosseum 1.37 MB), module id 88, 2,000 relocations; its prolog
stores 61 (count, table) pairs into r13-area globals 0x804E87C8..0x804EA638
(Colosseum: 45 pairs from 0x80478DF8). Shapes (rows x stride) that match a
Colosseum table:

| XD | Colosseum | Likely |
|---|---|---|
| 415 x 0x124 | 413 x 0x11C | the species table (rows grew by 8 bytes) |
| 375 x 0x38 | 358 x 0x38 | the moves table |
| 279 x 0x34 (0x804E88A4) | 0x2C rows (found by shape) | the field character table (**adapted**: `XdFormats.charTable`) |
| 444 x 0x28 | 261 x 0x28 | **unverified** (items?) |
| 838 x 0x08 | 830 x 0x08 | **unverified** |

Six whole message tables are embedded in common_rel (11,586 messages) and
two in start.dol (4,547), found by `FieldImport.findEmbeddedMsgs` unchanged.

Trainers are no longer common_rel tables: XD keeps them in `DeckData_*.bin`.

## DeckData (`DECK`) - adapted (sections only)

`"DECK"`, u32 size, then sections `MAGIC` + u32 size + u32 count:
`DTNR` trainers, `DPKM` their POKeMON, `DTAI` AI, `DSTR` strings; the Shadow
deck (`DeckData_DarkPokemon`) is one `DDPK` section. Decks: Story, Colosseum,
Hundred (Mt. Battle), Virtual (Battle Sim), Imasugu (quick battle), Bingo,
Sample, each with an `_EU` twin. Row layouts: round 5 (battles).

## start.dol

* the species -> model table: a run of 200+ 8-byte rows (u32 archive id,
  u32 file id << 16 | 0x1E00) at 0x8040D0B0 (Colosseum: 12-byte rows with a
  name id) - **unverified** beyond the run.
* everything else (natives, the battle engine, the purification code) is
  unread.

## Sound and video

* SFX / atmosphere: MusyX banks as in Colosseum (`snd_se*`, `snd_music_atmos`
  pool / proj / sdir in common.fsys, samples in `sound/*.samp`) - expected
  **same** (`MusyX.lua`), not imported in round 1.
* Music: no sequences; 133 `stm_*.fsys` each hold an `I_SF` stream header
  (0x28) and the stream (0x2A) - a new decoder (round 3, **unverified**
  codec: DSP ADPCM is the likely candidate).
* Video: THP (`THP\0` header 0x2C, frames 0x2E) inside `movie_*.fsys`; the
  Colosseum THP player (`src/colosseum/video`) should read the frames once
  they are lifted out of the archive.


## Round 3: the scripts at run time (start.dol's natives)

**Argument order.** A script pushes a native's arguments last-to-first: the
handlers read the FIRST argument at +8 of the argument block (the value pushed
last, next to the receiver), the second at +0x10 ... (0x801C4278: native 35.29
reads x at +8, y at +0x10, z at +0x18 and calls the set-position 0x8029BC70;
0x801BE870: 33.23 reads x at +8). Round 2 placed characters with x and z
swapped; fixed (`XdField`, the import's setup).

**Native dispatch.** The field host's classes 0x21..0x3C (table 0x8040BC5C)
each switch on the function through a jump table: class 33 (camera)
0x8040BCD0 (48 entries from 0x10), 35 (characters) 0x8040C0D8 (99), 37
0x8040BB7C, 38 (floor) 0x8040BD90, 40 0x8040BF38, 42 (battle) 0x8040BB10, 43
(player) 0x8040BE60, 44 0x8040BAF0, 45 / 46 0x8040BAA0, 47 / 48 0x8040BA58,
58 0x8040BA00, 59 0x8040B9E4; class 39 and 41 compare the function number.
The character natives fetch arguments through 0x801C5B50 (int), 0x801C5AF0
(float), 0x801C5ABC (vector), 0x801C5BA0 (character): the census of those
calls gives each native's argument kinds.

Meanings used by the port (`XdFieldScripts`; first argument first):

| native | arguments | what | evidence |
|---|---|---|---|
| 0.18 | frames | wait | the room loops' per-turn wait |
| 0.129 / 0.130 | id | flag on / off | the scripts' use with 0.132 |
| 0.131 / 0.133 | id, value / id | set / read a game value | the story value's ladders |
| 35.16 | on | shown / hidden | 0x8029DEC0 |
| 35.17 | clip, ?, loop | play a clip | 0x8029DA58; mode 2 of 35.73 plays 11 / 12 (loop) / 13 / 3 through it |
| 35.25 | x1, z1, x2, z2 | in that rectangle | 0x802A4678: min / max per axis on the character's x / z |
| 35.29 / 35.31 | x, y, z / rx, ry, rz | place / turn (degrees) | 0x8029BC70 / 0x8029BC30 |
| 35.36 | mode, x, y, z | walk to | 0x8029BC00 (float, float, float, int) |
| 35.39 | k | wait for the walk / turn | used after every walk / turn |
| 35.49 | character, speed | turn to face | 0x8029BEA8 |
| 35.73 | mode, message [, x] | a message box | 0x801C4B24: a switch on the mode (table 0x8040C080, 0..0x15): 1 plain (0x80298248 begin, 0x802A3258 the box, 0x802A3064 wait, 0x80298224 end), 8 + YES / NO (0x801172AC: the pick, 0 = YES), 16 a menu from a message (no box), 2 / 7 / 10 with talk clips, the rest with extras |
| 35.21 | message, k | a box kept open | the same without the end call |
| 33.23 / 33.25 | x, y, z / rx, ry, rz | the camera's eye / rotation | 0x80197F5C (camera +4 -> CObj +0x6C) / 0x80196D70 (+0x10 -> 0x800EC76C: CObj +0x84 + its mode byte); rx = pitch, ry = yaw in radians (rz: scripts pass the eye's z there: unused) |
| 33.36 / 33.38 | mode, x, y, z, seconds | the eye / rotation move | the scenes' use, 33.40 waits |
| 38.18 / 38.49 | - / room, entry, a, b | the previous floor / the floor change | round 2 |
| 39.17 | function id, ... | a room function as a thread | **unverified** |
| 39.21 | seconds | wait | 0x801C7E98 |
| 40.28 | code, value | a message value (code 0x4D, the `\1M` code) | the tutorial message that prints code 0x4D right after it |
| 41.16 / 41.17 | kind, seconds / k | a fade (3 to black, 2 back) / wait for it | the scenes' use |
| 42.16 / 42.18 | ... / - | a battle / its result (2 = won) | the battle sim's end: 2 picks the winning line, else the losing one |
| 43.18 / 43.19 | - | the player's control off / on | around every scene |

**Room functions** the floor runs by name: `preprocess` (at the load: who
stands, where, the first camera), `postprocess` (when left), `hero_main` (the
room's loop and scenes; it waits a frame a turn), `talk_*` (from the REL row),
`modify_floor`, `sound`, `anywaysave_restart` (not run yet).

## Round 3: the 0x30 picture sets

`title_start_00` (the title logo) and `uv_hanyou_bg_00` read with
`XdPic30`: header u32 7, u16 frame rate (60), u16 frames, +0x0C / +0x10 the
screen x 20 (640 x 480), +0x18 / +0x1A two counts; node / key blocks
(values in 1/20 pixel, key kinds 2 / 4: **not read yet**); pictures on 0x20
boundaries: { u8 3, u8 0, u16 index, u16 w, u16 h, u32 colours (256 / 16),
u32 ceil4(w) x h, u32 0x20 } + an image header (+0x20 w, h; +0x68 the
palette's offset from +0x20 = 0x80 + the tiled pixels) + the pixels at +0xA0
(one byte a pixel, 8 x 4 tiles: GX C8 tiling, 16-colour sets too) + an RGB5A3
palette. 21 pictures in the title set (the POKeMON word, the XD letters,
their glows, "Gale of" / "Darkness", the swoosh, TM, PRESS START, the
copyright lines, sparkles, a panel).

The title's camera DAT (`title_camera`) reads with `EventCamera.decode`
unchanged (eye, interest, field of view; no animation).

## Round 3: floors and doors

* **REL-less floors**: 105 of the floor rows have no character / entry / box
  records at all (battle stages 500-550, menu / world map / demo floors
  900-937 and 995 / 996, 400-434, a few area-7 / 8 / 18 floors); their
  characters can only come from their scripts. The import matches such a
  floor to the archive whose script's GIRI rows carry the floor's GIRI group
  (unique owner only): 4 more rooms on the USA disc; the battle stages share
  `fight_common` scripts and stay unmatched.
* **Door table** (common_rel, 40 rows of 0x18): { u32 0xFFFFFF01, u32 the
  door's index (0xFFFF none), u16 the room id, u16 a flag id (900.. and
  1733-1734, sequential), u32 0, u16 the room archive's id, u16 0x1000 + k,
  u16 1, u16 0xFFFF }: 0x1000 + k is the room model's prop **set k + 1** (the
  rooms with two identical door models: exactly those two sets). Round 2's
  "door model file id" was this pair. The HQ Lab's doors are not in it (its
  come-near doors pair with the nearest prop, as in Colosseum). A door whose
  flag is clear stays shut (**unverified**: the flags' sense).
* **The world map** is floor 910 (0x38E, as Colosseum's): the interaction
  table's warps there become the Colosseum field's map link (the list
  stand-in); `worldmap.fsys` holds the map model `w_map`, its cameras and the
  scooter particles - not drawn yet.

## Round 4: the 0x30 sets are a tag stream (a Flash-like movie)

Round 3 read only the pictures. The whole file after the 0x30-byte header is a
packed stream of `{ u32 tag, u32 size, body[size] }` (no alignment between
tags), checked on `title_start_00`, `uv_hanyou_bg_00` and the P*DA sets
(`XdSwf30`):

| tag | what | body |
|---|---|---|
| 0x09 | background colour | u8 r, g, b, a |
| 0x2B | frame label | u32 (4), the name, NUL |
| 0x14 / 0x24 | picture | round 3's record on a 0x20 boundary of the FILE (padding first); its index = the character id |
| 0x02 / 0x16 / 0x20 | shape | +0 u32 id, +4 u32 fill styles N, +8 their offset (0x1C), +0x10 the path's offset (0x1C + N x 0x80); a fill style is 0x80 bytes: u8 kind (0x00 solid: +4 RGBA; 0x10 / 0x12 gradient: +4 matrix, +0x1C stop count, stops { u32 ratio, RGBA } from +0x20; 0x40-0x43 picture: +0x64 u32 picture id (0xFFFF none), +0x68 the fill matrix) |
| 0x1A | place | +0 u8 flags (1 move, 2 character, 4 matrix, 8 colour), +4 u32 character, +8 u32 depth, +0x0C matrix a, b, c, d (16.16), tx, ty (1/20 px; x' = a x + c y + tx), +0x24 colour multipliers A, R, G, B (u16 8.8 + 2 pad), +0x34 adds A, R, G, B (s16 + pad, 0 in every set seen) |
| 0x1C / 0x05 | remove | u16 depth / (u32 char, u32 depth) |
| 0x01 | show frame | u32 the frame's number, u32 |
| 0x27 | sprite | u16 id, u16 frames; its tags follow up to a 0x00, then the main timeline goes on |
| 0x00 | end | |

The shape's PATH is a chain of records `{ u8 kind, u32 own + 0x0C, u32 the
next record (0 = end) }`: kind 1 a style change (+0x0C u8 flags: 1 move to, 2
fill 0, 4 fill 1, 8 line, 0x10 new styles; +0x10 / +0x14 s32 x / y absolute;
+0x18 / +0x19 u8 fill 0 / 1, 1-based into the current styles; with new styles
+0x1C their count, +0x20 their offset - the indexes then name the new list),
kind 2 a straight edge (+0x10 / +0x14 dx, dy); kind 3 (a curve) is not met in
the sets read. Picture fills are CLIPPED fills: outside the picture its edge
pixels repeat - the PRESS START pill is one 30 x 46 half disc + its mirror +
an 8 x 48 strip stretched 28.75 times, all three outlines of one shape.

`title_start_00`: 326 main frames at 60 / s, 21 pictures, 21 shapes, two
sprites (0x21 the eye's glint, 200 frames; 0x2A PRESS START's blink, 30), the
labels `start` 1, `back` 176, `end` 223, `window` 287, `menu_play` 288,
`menu_end` 302, `back_play` 315, `back_end` 326: the title plays start -> end,
loops end -> window (PRESS START), plays window -> back_play when START is
pressed (the menu's band) and back_play -> the end for B (`XdTitle`).

## Round 4: paletted GTX textures

The menus' type-0x12 files that Colosseum's header does not take: `+0x04` u8
bits per pixel (8 = C8, 4 = C4) when the format byte `+0x0B` is not one of the
direct formats, `+0x0F` u8 the palette's format (3 on every file seen; read as
RGB5A3), `+0x48` u32 the palette's offset, pixels at `+0x80` in GX tiles
(`XdGtx`). The title's `uv_ttl_select_00` (the top menu's frames and
outlines), the name entry's `menu_014` / `menu_017`, the world map's pictures.

## Round 4: battles

* **Decks** (`deck_archive`, file type 0x34): `"DECK"`, then sections whose
  rows follow a 0x10-byte header `{ magic, u32 size, u32 count, 0 }`: DTNR 0x38
  (+0 u16 the DSTR offset of a debug name, +4 class, +6
  name id, +0x10 the battle model, +0x14.. message ids, +0x1C 6 x u16 DPKM rows,
  +0x28 the AI row), DPKM 0x20 (+0 u16 species - the game's own index, the
  Gen 3 numbering -, +2 u8 level, +0x14 4 x u16
  moves; +4..+0x13 **not read**), DTAI 0x20 (kept), DSTR, DDPK 0x18 (+1 catch
  rate, +2 level, +4 the Story DPKM row, +8 the heart gauge, +0x0C moves).
* **Battles** (common_rel slot 0x804E8984, 442 rows of 0x3C): +0 kind (0x0F on
  the battle sim's), +7 the battle field, +0x0C the name id, +0x10 the music,
  +0x20 four `{ u16 deck, u16 trainer }` pairs (deck 0 = the player). Deck
  numbers: 1 Story, 4 Virtual (battle 14 = Virtual trainer 2, the opening's
  sim battle; its trainer 1, whose debug name ends `_p`, is Michael's sim team);
  the other numbers are **unverified**. Fields: slot 0x804E897C, 66 x 0x18
  (which word names the stage: **not found**; the port uses the room's
  `_bf` archive).
* **Species** (slot 0x804EA638, 415 x 0x124): +0x18 name id, +0x30 / +0x31
  the types, +0x8E six u16 base stats. **Moves** (slot 0x804E87F4, 375 x
  0x38): Colosseum's columns up to +6, then power +0x19, effect u16 +0x1C, the
  move's own number u16 +0x1E, name id +0x20. **Type chart** (slot
  0x804E87CC, 18 x 0x30): 18 u16 codes at +0x0C (Colosseum's codes).
* **start.dol**: the species -> battle model rows at 0x8040D0A8 (8 bytes:
  archive id, file id << 16 | 0x1E00; row k = species k) and right before
  them the trainers' 67 model rows from 0x8040CE90 (row 0 = `pkx_rinto_0101`);
  the new game's POKeMON is built on the stack at 0x801CECF0 (species 0x1E,
  level 0x1D, moves 0x24..0x2A of the record;
  the import finds the shape, not the address).
* **XD's .pkx motion rows** (0xD0 from +0x84): +4 part count, +0x10.. f32
  timings (seconds), +0x8C + 8p `{ u32 kind, u32 animation }` with kind 1 a
  played animation and 2 the idle loop (Colosseum: kind 0, u32 half frames).
* The fight lines: XD's `fight_common` table holds Colosseum's lines under
  other numbers (`XdBattle.FIGHT_IDS`, matched by their text).

## Round 4: the world map

`worldmap.fsys` holds the map model `w_map`, the scooter cut-scene models and
cameras, the place pictures (the type-0x12 files from `mapsnap000` on, most of
them unnamed) and `worldmap_menu_rel`: its data holds 22 story-stage lists
`{ u32 the story value it starts at, 18 x u32 description ids }`; slot k is
destination k, the description's first line its name (`worldmap.world_map`:
the eighteen places of Orre in a fixed order: the stand, the hideout, the
manor, the three towns, the HQ lab, the port, the facility, the mountain, two
unnamed places, the tower, the island, the colosseum, the three spots). Which
places are open, the markers' positions on the map and the scooter trip are
in start.dol: **not read** (XdWorldMap's rule is RECONSTRUCTED).

## Round 4: natives

* **35.73 mode 16 is a narration box**, not a menu (0x801C5140:
  0x80117310(msg, 1, 0) -> the system window 0x80117494(3, ...) and its wait
  0x801172AC): the item-get and room-description lines.
* The battle natives 42.16 / 42.17 (battle id first) run the battle;
  42.18 returns 2 won / 3 lost.
* Still logged: 35.41 / 35.45 / 35.98 / 35.75 (35.75 returns a position
  vector in the apartment's scripts), 33.44 / 33.47 / 33.50 / 33.54 / 33.56,
  47.* (sound), 49.20, 58.* (windows).

## Round 4: the name entry

`name_entry_menu`'s table: the keys' rows 15101..15104 + 15348 / 15349
(UPPER), 15105..15108 + 15350 / 15351 (lower), eleven columns; the title question
15121, UPPER / lower 15124 / 15125, DONE 15127, BACK 15128, "Is \1M OK?"
15130, NEW NAME 15135, the three defaults 15136..15138, SET 15378. XD's screen
opens straight on the keyboard (no list of defaults); the name box holds 7.

## Round 5: speaker names

* **The name table** (common_rel slot 0x804E89EC, count at slot - 4): 8-byte rows
  { u16 a game value id, u16 0, u32 the name's message id }; 288 rows on the USA
  disc, row 0 empty. Readers: 0x80236160 (row -> name id), 0x802361D0 (row -> the
  value id), 0x80236114 (name id -> row).
* A room REL's character row names its row with the u16 at **+0x08**
  (0x80122558; `RoomRel.npc`'s `char`); 0x80122768(group, index) finds the
  character's REL row (group 0: the player's fixed records).
* The message box 0x802A3258 sets the `\1Y` value (code 0x59, 0x80155144) to the
  row's name **when its value is set** (0x801A02F0), else to message 0x1772 (the
  generic speaker mark U+2031). The value is set when the trainer is battled
  (0x801F8DDC: the trainer's name id -> row -> value set) and by the message code
  0x6D (handler 0x80153B94 -> 0x802A3174: the current speaker's). The code
  handlers are 8-byte rows { flags, function } by code at 0x804046F8.
* XD keeps flags and values in ONE store: 0x801A0364 / 0x801A03A4 read / write id
  `k` through common_rel's 6-byte rows (slot 0x804E8A14: u8 type, u8, u16 the bit
  position, u16 next).

## Round 5: sound and music

* **The sound table** (common_rel slot 0x804E8A24; 0x80183768): 12-byte rows by
  sound id: +0x00 u8 the kind (0x1C a STREAM, 0x21 / 0x31 MusyX effects, 0x10
  none), +0x04 u32 the stream index. The scripts play a sound with 47.16 (sound,
  ?, volume) (0x801B95E8 -> 0x80183744); the battle rows' +0x10 is a sound id.
* **Stream index** k: 1..n = the cries archive's streams (n = its 0x28 count),
  then the stm_ archives in `GSfsys.toc`'s order from n + 1 (the cries archive is
  one slot of that list). Checked: the title's sound (start.dol 0x80235C84 `li
  r3, id` before the song call) -> the title stream; the HQ lab's 47.16 -> the lab
  stream; the sound rows of the world map, the port and the trainer battles name
  the streams of those names (the opening's battle sim battle plays its row's
  sound 1265 -> the bingo battle stream).
* **GSfsys.toc** ("GLLA"): +0x08 u32 rows, +0x10 u32 the rows' offset; 16-byte
  rows { u32 archive id, u32 the name's offset in the file, 0, 0 }.
* **I_SF** (type 0x28, 0xC0 bytes): +0x08 u32 the rate, +0x0C u32 samples, +0x10
  u32 the end nibble address, +0x14 u32 channels, +0x18 u32 the interleave (0x8000),
  +0x1C u32 loops, +0x20 u32 the loop start (nibble address), +0x28 u32 the loop
  end; +0x40 + 0x40 c: channel c's DSP-ADPCM record (16 s16 coefficients, gain,
  predictor/scale, hist1, hist2, the loop's predictor/scale, hist1, hist2). The
  data (type 0x2A): blocks of `interleave` bytes per channel in turn; 8-byte
  frames, 14 samples each. The streams under ~66 KB are silent stand-ins.
* The outdoor rooms (M5_out, M6_out) play only an ambience (kind 0x21) from their
  scripts; the code that starts a floor's song is **not found**.

## Round 5: doors (native 38.24)

* **The door rows** (common_rel slot 0x804E890C, 216 rows of 0x18): +0x00 u16 1,
  +0x02 0xFFFF, +0x04 0xFFFFFF01, +0x08 u32 the door's index in its room, +0x0C
  u16 the room id, +0x0E u16 its OPEN flag, +0x10 u16 its LOCK flag, +0x14 u16
  the room archive's id, +0x16 u16 0x1000 + k (the room model's prop set k + 1).
  Round 3's 40 rows were a scan of these from +0x04.
* **38.24 (room, row, mode)** (0x801C0824 -> 0x80121ED8): mode 0 = open if
  allowed (OPEN flag set: 0; LOCK flag named and clear: 1 = locked; else the OPEN
  flag is set and the door task runs), mode 1 = open (the OPEN flag set). Rooms
  call it in their preprocess for the door they were entered from (M5_out: 38.24
  (143, 139 / 138, 1) by the previous floor) and in the doors' functions
  (`apart_door_open`: mode 0). **Round 4 read it as a floor change** - that set
  the script host's `floorAsked` in M5_out's preprocess and every later floor
  change of the room was dropped.

## Round 5: trainer battles, Shadow POKeMON, the battle windows

* **35.73 mode 6** (6, message, battle): the box, its wait and end, then the battle
  start 0x801C7F40 (0x801C4C9C). 0x801C7F40's only callers are this and 42.16:
  XD's trainers do not spot the player in code; the rooms' loops use rectangles
  (35.25) and run the scenes (`find_*` functions are talk branches).
* **Shadow link**: a DDPK row's +0x04 names a Story deck DPKM row; the Story
  trainers whose POKeMON row is named so field it as a Shadow POKeMON (4 rows on
  the USA disc). Most of the Story deck's Shadow POKeMON are linked another way
  (**not read**: the DTNR / DPKM fields).
* **fight_common's pictures** (GTX): `uv_btl_panel_00 / _02 / _04` the HP boxes
  (220 x 74: the box (1, 1, 218, 50) + a lower strip (1, 53, 177, 19)),
  `uv_btl_panel_01` the pieces (the HP gauge (2, 2, 152, 10), the EXP gauge,
  party balls, gauge colours, "SNAG"), `uv_btl_panel_03` two speech-bubble
  outlines, `uv_icn_type_big_00 / _small_00` the type labels (two columns of nine:
  the labels' order is not the type numbers'), `uv_icn_condition_*` the status
  labels, `uv_btl_win_00`, `uv_btl_tool_*` (Battle Sim / quick battle windows).
  The windows' positions are **not read** (start.dol's battle window code).

## Round 5: the title's sky

`title_start_bg`: three nested cylinders (joints scaled 0.72 / 0.68 / 0.64): a
purple nebula (C8 + RGB565 palette, opaque), two grey cloud layers (I8, the TObj
colour map MODULATE, no alpha map). The PEDescs: the first cloud layer type 1
BLEND, src ONE, dst INVSRCCLR (a screen blend), the second ONE / ONE (add). The
shared material record keeps add / alpha only (the screen layer is set by
XdTitle). The nebula decodes purple and draws when alone (the clouds hidden) and
in some frames, but the sky is black at PRESS START with every blend / depth
variant tried on the cloud layers: the cause (the backdrop's joint / material
animation, the cylinders' cull) is **not settled**.

## Round 6: the title's sky (settled)

The purple was never lost to the nebula's animation or cull: the load-time TexAlpha
pass (`models/TexAlpha`: an OPAQUE material whose base map has ALPHAMAP NONE draws
with the "replace" blend) marked the first cloud layer while the shared importer still
recorded it as opaque; its draw replaced the nebula with the "replace" blend whatever
blend XdTitle set on it afterwards (a per-draw log of the blend state in the r6 kit:
part 2 "replace premultiplied"). XdTitle clears that mark on the screen layer
(`-- xd6`); the nebula's purple shows through both cloud layers, its clip scrolling.

## Round 6: the floor songs (common_rel slot 0x804E88FC)

12-byte rows, count at slot - 4: { u8 1, u8 the volume, u16 the ROOM id, u16 the SOUND
id, u16 a fade, u16, u16 a condition id }. start.dol's floor-song picker **0x8012AAF4**:
the current room (0x801262FC), the rows of that room walked in table order (0x8012AB8C
compares +0x02), the first whose condition (+0x0A) is 0 or set (0x801A02F0) is played by
0x8012AC48 (+0x04 the sound; kept when it is already the song; otherwise 0x801836A0
fades it in over 0x1F4 with +0x06 / +0x01). A sound that is not a stream returns 0 and
the next row is tried. `Xd6Import.songs` / `pickSong`, `Xd6Field.floorSong`.

## Round 6: e-mail (common.fsys `mail` REL) and the P*DA natives

* The mail REL's data holds 20-byte rows { u32 sender, u32 subject, u32 body (three
  consecutive message ids, in pda_menu's table), u32, u32 a flag id }: mail k (1-based) is
  row k. Found by shape at import (`Xd6Import.mails`).
* **49.16 (k)** e-mail k arrives: 0x801CF7A4 -> 0x801D0014 (already there?) /
  0x801CFF1C (add) + the "new mail" mark at 0x804A14F0. **49.20 (k)** the same, then
  0x8005F4C8 (process 0x97: the P*DA screen). **49.18** 0x8005F4C8 alone. **49.17**
  0x801C7D44 (a bool, not read). **49.19 (k)** 0x8005F278 (sound 0x393, a value set: not
  modelled).
* The pickup (M5_apart_1F): in_heroroom (the rectangle x -114..-94, z -35..-25, story >=
  20) -> look_pda (the camera scene: **33.50** returns the camera's first lens value
  (0x80196AF8, a float), **33.54 / 33.56** = 33.36 / 33.38's eye / turn moves (0x80197BC4 /
  0x80197A54) + the move's ease (0x801979DC / 0x801979B4), **33.44** sets the lens value
  back (0x800EC6DC / 0x800EC7F4)); the desk's sparkle (`kirari`, REL row 140, its talk
  sets flag 1849); hero_main's get_pda: 1849 set and 1660 clear -> the lines 40537 /
  40074, flag 1009 (the P*DA), 49.20 (1) (Krane's first e-mail + the P*DA screen), flag
  1660. **35.75** returns the character's position (a vector).
* **43.26 (item, n)** gives an item (0x80121668(4, item, n)); **43.27 (item, n)** adds (n >
  0, 0x8014CAE8) / takes (n < 0, 0x8014CA5C).

## Round 6: the item table

common_rel's 0x28-byte rows have Colosseum's layout (`ColosseumItems.findItemTable` finds
them by shape): +0x04 the pocket (1 the balls), +0x0A the price, +0x14 / +0x18 the name /
description ids, +0x1C the value.

## Round 6: the Shadow link (DTNR +0x04)

A Story trainer row's byte **+0x04 is a mask of its Shadow party slots** (bit k = slot
k). A Shadow slot's value p names DDPK row p, whose +0x04 (u32) is the Story DPKM row of
the POKeMON (the trainer's own run of rows has a gap there: rows 273, 274, then slot
value 21 whose DDPK row names 275), fielded with the DDPK row's level, Shadow moves,
heart gauge and catch rate. The same low values are PLAIN DPKM rows for trainers whose
mask is clear (CHOBIN's slot 25). The import keeps +0x04 as the high byte of the
trainers' u16 `class` (+0x05 the class proper). Round 5's "DDPK +0x04 == the slot" was
a coincidence on 4 slots.

## Round 6: the story ladder and the world map's unlock values

* The story value (game value 964) is written by the scenes in order (0.131): 10 / 20 the
  lab's opening, 30 ADON upstairs (M5_apart_2F talk_117_ojisan2), 40 CHOBIN at KAMINKO's
  (S3_out fight_100_tessla: the rectangle x -20..6, z -320..-305, battle 222), 50 / 60
  KAMINKO's lab (sandal_guide, talk_follower: JOVI joins), 70 M5_out mana_bye, 80 lab 2F,
  90 the kidnap (lab 1F), 100 M5_out agent_battle, 110 lab 1F, 120 request_parts, 130
  klein_memo, 140 .. 180 Gateon Port, 190 / 200 home, 260 .. 300 Agate, 310 Mt. Battle,
  320 the CIPHER LAB.
* The world map's places open with GAME VALUES 995..1012 set by those scenes (0.131 (v,
  1)): 1000 by ADON's line (JOVI is at the doctor's house) -> KAMINKO'S HOUSE, 997 by
  request_parts -> GATEON PORT, 1002 by Agate's d2_open -> MT. BATTLE, 999 at the
  OUTSKIRT STAND ... The table that ties each value to a map slot is in start.dol and
  **not read**: XdWorldMap pairs the four values the scenes make plain.
* Map slot 2 is KAMINKO'S HOUSE = area **S3** (its rooms' texts; round 4 guessed D1),
  slot 8 the CIPHER LAB = D1. A stage list's first word x 10 = the story value its
  descriptions start at (RECONSTRUCTED scale: stage 13 = 130, the port's first scene).

## Round 6: Reverse Mode (found, not ported)

start.dol 0x802266F4 (called from 0x80209C24 / 0x802289B4): a Shadow POKeMON enters
REVERSE MODE (line 20450 = 0x4FE2, 0x80237264) when rand % 100 < the chance 0x8013EAD4
returns: a 25-byte table (5 x 5, at 0x802F37A0, copied to the stack) indexed [a 0..4
value of the POKeMON (0x8013EBD0)][a 0..4 value of its species (0x801490E8 ->
0x8014BDA4 -> 0x8014AFB8)]; the reading of the two indexes is not settled. Next round.

## Round 6: more natives

* **35.27 (x1, z1, x2, z2, h, k)**: the character's MOVE crosses the rectangle (0x802A3F8C:
  the segment from its last position 0x80297724 to its current 0x80297668 at its height).
  M5_out's mana_bye / agent_battle and the lab's push-back scenes use it. Ported as "entered
  since the last test" (RECONSTRUCTED).
* **7.16 (index) / 7.17 (index, value)** on an array (level-3 param 0x200 + ARRY row): read /
  write an element (the lab's menus keep their picks; check_snatchmachine reads element 0).
  The ARRY rows' initial values are not parsed (elements start at 0).
* The battle lines' text is cut by whole UTF-8 characters (XdBattle / XdBattleHud).

## Round 7: the Snag in play

The round-6 Snag path was complete except its LINES: Battle19's ball / catch / shake /
call line ids (Colosseum's) had no XD entries in `XdBattle.FIGHT_IDS`, so every throw
showed nothing. Mapped by meaning to fight_common's 20441 (the SNAG BALL's throw), 20448
(the catch), 20444..20447 (the shake results, Gen 3's order), 20481 (not a Shadow), 20432
/ 20434 / 20435 (the CALL). Battle 224 (NAPS' Shadow TEDDIURSA, DDPK 1) and 217 (ZOOK's
Shadow ZANGOOSE, DDPK 30) snag into XD's party (`shadow`, `heart`).

## Round 7: the heart gauge (start.dol)

* **The heart action 0x8013ED18 (mon, item, action)**: d = the action's s8 (common_rel
  slot 0x804E8894, 1-byte rows by action); action 2 uses -3.0; action 4 needs a scent (item
  kind 6) and multiplies by its value; action 5 is -1 x the whole gauge; for actions 0..4
  the nature row (slot 0x804E8884, 0x28-byte rows; +0x00..+0x04 s8 = the pick per action)
  names a PAIR (slot 0x804E887C, 2-byte rows {num, den}; pick 0 = none; den 0 = no change):
  d x num / den; the gauge gets d x 100 (0x8013EF0C clamps at 0, 0x8013EF6C truncates; the
  gauge is in the Shadow deck's units: 0x8013F00C fills it from the DDPK row's gauge).
* Callers: action 0 from 0x80226148 (the battle; ported at each send-out), action 1 from
  the step callback 0x801ED174 (registered by 0x801ED144: a Shadow party member's step
  count + the steps >= 0x100 -> action 1, the count back to 0; the step's length is not
  read), action 2 from the CALL 0x8020F0D4, action 4 from 0x800A5180 (items).
* **The heart level 0x8013EBD0**: p = 100 x gauge / max: >= 99.9 -> 0, >= 80 -> 1, >= 60 ->
  2, >= 40 -> 3, >= 20 -> 4, > 0 -> 5, 0 -> 6 (7 not Shadow).
* **The Purify Chamber** (Relive Hall) is not reachable at this story stage: M5_labo_1F's
  ev_relive_room_in needs story >= 360 (daidanen 360, after_relivedance 370); its
  archives are relivehall_menu / hologram_menu*.

## Round 7: Reverse Mode (ported)

0x802266F4 (mon, mode), status 0x3E: mode 0 after a move (0x80209C24): rand % 100 < the
chance from 0x8013EAD4 = a 25-byte table (5 x 5; its address read from the function's
own lis / addi at 0x8013EADC / 0x8013EAE4) at [the heart level clamped to 4][the Shadow
record's +0x40 byte clamped to 4] -> REVERSE MODE, line 20450 (0x4FE2). Row 0 (a full
gauge) is all 0: a fresh Shadow POKeMON cannot enter it until its gauge drops. Mode 1 at
the turn's end (0x802289B4): line 20451. The CALL brings it back (20435). The record's
+0x40 is taken from the DDPK row's +0x14 byte (RECONSTRUCTED link). Reverse Mode's own
harm and its self-ending (20439, mode 2) are not read.

## Round 7: the game's fonts and the talk box

start.dol holds two bitmap fonts in common_rel's font layout (id 0 22 px, id 1 18 px:
`UiAssets.findFonts`); the menu archives' type-0x0C fonts add their symbols (pda_menu's
holds the STAR of P*DA, U+2605: `Ui17Import`). The talk box's colours are
uv_common_kaiwa00's (common.fsys) own pixels; the root menu's cursor uv_str_root_csr.

## Round 8: the world map's destinations, the milestones, the battle stages

common_rel slot 0x804E87DC (count at -4): 0x24-byte rows, row k = map slot k
(0x80013158): +0x04 u32 the UNLOCK value id (0 = always open; 0x8001300C reads it,
0x80012FD8 sets it to 2 after a trip, called at 0x80011688), +0x1C u32 the room id
(low 16 bits), +0x20 u32 the description id. A scene opens a row with 0.131 (value, 1)
(M5_apart_2F hand_parts at story 200 opens AGATE's). Milestones: slot 0x804E893C, 0x20-byte
rows (+0x00 room, +0x08 the story value, +0x1C a message); 0x80012F0C picks the map's stage
list by game value 0x3C4. Battle stages: a battle row's +0x07 = a field row (slot
0x804E897C, 0x18 bytes, +0x02 u16 the floor id) -> the floor table (slot 0x804E8A34, 0x40
bytes, +0x2C u32 the archive id) -> GSfsys.toc's name. poke_face.fsys's faceNNN GTX hold
two faces stacked (w x 2w); the HUD shows the top one (the pairing faceNNN = species N is
RECONSTRUCTED).

## Round 8: the party natives

43.34 the party count; 43.44 (i) member i. 37.24 (0x801BC6E0 -> 0x801468B0): the record's
+0xBA u16 non-zero and 0x8014C358 (it) = 0 - the scripts' "a SHADOW POKeMON" (D2_pc_1F's
tutor answers it with "Even I can't teach it any new moves"). 37.25 (0x80146DE8): move k.
37.26 (0x80146D48): the record's +4 u16. 37.27 (0x80146970 -> 0x8014AE34): the Shadow
record's +0x24 (the gauge), -1 without one. 43.59 (0x8014BB08): the count of the 0x80
Shadow records (0x18 bytes, r13 - 0x42C0) whose 3-bit state (byte +0 bits 5-7, 0x8014B2F4;
raised only, 0x8014B300) is 4 - taken as "the heart is open" (RECONSTRUCTED: the code
that raises it to 4 is not read). 40.33: the party picker (the tutor's "which POKeMON?"),
-1 = cancelled. The P*DA window 0x8005F4C8: window 0x97 through 0x8010EEAC / 0x8010EDBC.
A .pkx motion row 0 with part kind 2 is the idle loop (pkx_happinas: clip 0).

## Round 9: purification, Reverse Mode's harm, the step, the trainer models

The Shadow record's state 4 is raised only by 0x8014C39C, called once by the purification
routine 0x80232E14 (moves restored, status 0x3E cleared, sound 0x3B5): state 4 = purified.
50.17 (0x801B9010 -> 0x80233A78 -> 0x80233948) is the relic stone: candidates (0x801C8C7C:
party Shadow POKeMON whose gauge ratio 0x8013EFA0 is 0), the picker 0x80015358 kind 7, the
purification task 0x8014D6E0 (0, 3, pick). 40.33 = 0x80015358 (6, 0, 0), the pocket menu's
party screen in "choose" mode. Reverse Mode: the turn's end (0x802280F8) with status 0x3E
takes max(1, 0x801493F0 / 16) + rand % 3 - 1 (at least 1), battle sequence 0x804174DF; the
1/256 self-end of 0x802266F4 mode 2 has no caller. The step: 0x8014F918 accumulates the
move and fires a step every 7.0 units (r2 - 0x61C4). Trainer battle models: 0x801D92B0
reads base 0x8040CE88 + id * 8 (row 0 empty -> row 1). 35.17: 0x8029D950 restarts a clip
only when it ended or another one plays, then sets the loop flag (0x802A3C50).

## Round 10: the level-up moves, the MOVE TEACHER, MT. BATTLE's first booth

The species rows (common_rel slot 0x804EA638, 0x124 bytes) hold 20 level-up entries from
+0xC4: { u8 level, u8 0, u16 move }, level 0 ends them (0x80145B48 level, 0x80145B14 move).
40.64 (index) (0x801C3AC4 -> 0x8005ED48 -> 0x8005E5D8): the teacher's move window; its list
0x8005E6BC = the entries at or under the member's level (0x80146FA4), each once (0x8005E794).
The script's checks: 37.35 knows, 43.61 coupons (>= 1000), 37.20 count, 37.34 learn,
37.38 the move to forget (4 = the new one), 37.17 forget, 43.63 (n) coupons + n.
Story 310: D2_valley_1's booth_battle_3 at story < 310 runs the SENETY scene, sets flags
1436 and 1431 and warps to room 21 (38.22); D2_pc_1F's hero_main then runs talk_010_senety
(story 310). No MT. BATTLE challenge is needed for it. talk_108_gyma_m0 is the MEW move
tutor (species 151), talk_105_info's mtbtl_chart (flag 1487) the challenge's reception.

## Round 10: one store for flags and values

start.dol keeps every script id in one table: 0x801A0364 (get) / 0x801A03A4 (set) index a
6-byte descriptor per id (r13 - 0x740C) and a storage block (r13 - 0x74F4) - a "flag" and a
"value" of the same id are the same entry. 0.129 / 0.130 (set / clear flag), 0.131 (set
value), 0.132 / 0.133 (get) all land there.

## Round 12: the field menu, the species' growth / gender / abilities

The field menu 0x8005BC80 opens window 0x57 with the P*DA (0x8005C01C: flag 1009) and 0x58
without; 0x8005BFCC moves a row from 1 on one further without the P*DA; then 0 the party
(0x80015358 (1, ...)), 1 the P*DA (0x8003A9E8), 2 the ITEMS (0x800265F8, its item used by
0x8014F384), 3 SAVE (0x80037AF4). Species rows: +0x00 the growth group, +0x01 the catch rate,
+0x02 the gender ratio, +0x32 / +0x33 the abilities (names common 3100 + id, descriptions
3300 + id; natures common 3201 + nature).

## Round 13: doors, lifts, the heal machine, start.dol's text

* The common script is a TCOD inside common_rel (the first "TCOD" in the REL): functions 0 modify_floor,
  1 preprocess, 2 postprocess, 3 hero_main, 4 floor_link, 5 door_open (38.16 the room, 38.24 (room, door,
  0)), 6 elevator, 7 elevator_out, 8 / 9 fade_in / fade_out, ... (names from its FTBL).
* The door table (common_rel slot 0x804E890C, 216 rows of 0x18 bytes) has Colosseum's row layout
  (src/colosseum/Door23Import.row): +0 / +1 open / close clip, +2 / +3 opened / closed, +5 / +6 the ride
  clips, +7 kind (1 door, 2 lift), +8 joint, +0x0A object, +0x0C room, +0x0E open flag, +0x10 lock flag,
  +0x14 the model (low half 0x1000+k = the room model's set k+1).
* elevator (lift, room, target lift, direction): 43.18; 35.62; 43.24 (room, lift, 0x81, 0); 43.24 mode 0xA4
  (direction 0) / 0xA8 -> length; 39.21 (length / 100 - 0.5); 41.16 (3, 0.5); 41.17; 43.20 (fn 7, target
  lift, direction); 38.49 (room); 43.19. elevator_out (lift, direction): 38.24 (room, lift, 3); 43.24 0x100;
  0x24 / 0x28; 33.17 / 33.18; 41.16 (2, 0.5); 0xC0; 41.17; 0x82; 43.19.
* 35.101 (nurse, object, array, array): 0x801C4A00 copies the arrays (6 + 7 values) and calls 0x801CF474
  (see Xd13Heal's header for the order). Its numbers live in its instructions: li r3 at 0x801CF594 (fade
  out ms), 0x801CF604 (the ball sound), 0x801CF654 (the jingle), li r4 at 0x801CF6DC (fade in ms), lfs at
  0x801CF60C / 0x801CF6D0 (the waits, sdata2 via r2); the ball model table from lis / addi at 0x801CF4F0 /
  0x801CF500, indexed by the ball item id, each word's high half a people_archive.fsys entry id.
* A script ARRY entry: at the section + 0x10 + its offset, a header {count, 0, id, 0}, then {type << 16,
  value} pairs.
* start.dol's message tables: the boot code (0x8005C4C8 ..) passes each to 0x80108D20 (lis r3 / addi r3 /
  bl); same layout as a .msg file (u16 count at +4, {id, offset} rows from +0x10). Three on the USA disc: the
  system / centre / save lines, the disc errors, and a table of resource names (skipped).

## Round 14: the battle runner's floor, the battle kinds per field, the opening event

* start.dol 0x80064900 (called from the front end's battle flows 0x80046740 / 0x80046774 / 0x8004686C /
  0x800468A0) loads floor `li r3, imm` at 0x8006495C through 0x8010EEAC; the floor table row with that
  id (+0x02) names its archive (+0x2C; five copies of the archive id at +0x2C..+0x3C).
* 0x8011EA30 picks the first floor by the boot mode (0x8005C228): mode 2 -> the same floor; 5 / 1 /
  other ids for the other modes.
* Battle rows (0x3C): +0x00 kind (2 trainers in the field, 3 / 5 colosseum, 8 Mt. Battle, 10 field-3
  battles, 14 tutorial, 15 the opening sim ...), +0x07 the field. Field rows (0x18): +0x00 a byte
  (0..8, meaning not read), +0x02 the floor id, +0x04 a message id.
* The opening event (`opening_event` floor, NEW GAME's first floor): hero_main -> opening_demo_movie
  (play_init, play_scene01..17, with 0.155 / 0.156 around scenes 11..15) -> 38.49 to M5_labo_2F, whose
  hero_main starts battle 14 (42.16 (14, 1, 0, 0)) and then virtual_end.
* Sound: sound/snd_se.samp, snd_se_battle.samp, snd_music_atmos.samp on the disc root; their sdir /
  proj / pool are common.fsys entries (type 0x00).

## Round 15: scene cameras, the opening floor, vertex alpha

* **Scene camera files.** The scripts load a camera with 38.17 (file ref, ?, 0) and play it with 33.27 (handle, ?,
  start frame, ?) = 0x801971C8 (0x800EBE28(cam, r2 - 0x5C74 = 0.5): half a frame a tick; 0x800EBD68 the start
  frame) and 33.31 (1) = 0x80196F54. The ref is `file id << 16 | 0x18 << 8`, but in opening_event.fsys the file is
  a TYPE-0x04 DAT (`cam_light_01` .. `_17`, 2-4 KB: scene_data with an animated camera and four lights; 22 .. 250
  frames); the same file id is asked for as 0x04 (38.58 / 38.59) and 0x16 + k (44.16 / 44.17: its lights).
  EventCamera decodes them unchanged.
* **opening_event.fsys**: REL, script, the room DAT (type 0x02, 1.6 MB: one animated prop - the sea and the night
  sky; no static meshes), 17 cam_light DATs, `null_set` (72 KB: joints + clips, no mesh), the models of the scene
  (two S.S. Libra models, the wake, Shadow Lugia, two helicopter models, two sailors, the 0x2053 object with six
  clips), four GPT1 banks (type 0x14: lugiamouth, shipsphere, shipleave, tractorbeam_rel) and a type-0x22 lens
  flare. The floor's REL lists 13 characters; GIRI rows 133 .. 144 of the script are them (133 = null_set, the rig
  the others ride through 35.51 (parent, joint, 0) on the rider).
* **Vertex alpha on stages**: XD's battle stage T1_ancient_colo carries vertex colours whose alpha is 0 on its stands,
  steps and arches (25 of 47 materials; the cliffs and the ring 255) with no alpha map: GX shows the colour only, the
  alpha is never displayed.

## Round 17: the battle sequences, their tables, the particle banks, the motion rows

* **The sequence lookup** 0x801D29A8 (handler, id, kind 1..4, variant) returns a SEQUENCE INDEX into the 8-byte table
  0x804100F0 { u32 wzx archive id, u32 file ref }. Kinds 1..3: 6-byte rows by move id at 0x8040C5C8 (u16 attack /
  damage / special; count r13 - 0x7938 = 373); a variant: 10-byte rows at 0x8040E048 { u8 variant, u16 move, u16 x 3 }
  (count r13 - 0x7918 = 43: Ice Ball, Rollout, Fury Cutter, Weather Ball, Present ...). Kind 4: u16 by event id at
  0x8040DDC0 (count r13 - 0x7920 = 321), Colosseum's numbering (0x25 dark_pokemon, 0x3A dark_pokemon_battle (998),
  0x4A evolution_start, 0x87 hyper_pokemon, 0xA0 dark_pokemon_look, 0xD9 dark_pokemon_battle02; 137..143 /
  318..320 colo_intro_<arena>; 144..148 trainer_enter_a..e; 257..307 the wild catch's yasei_*). A POKeMON handler
  (+0x56) first looks in the species' rows at 0x8040E1F8 { u8 variant, u16 species (the Gen 3 index), u16 move,
  u16 sequence }: [1, 0x236) kind 1, [0x238, 0x2AB) kind 2, [0x2AD, 0x338) kind 3, variants [0x33C, 0x359) /
  [0x35D, 0x361).
* **The .wzx file** (parser 0x801D0738, "_wazaSequenceSys"): record headers are always 0x70 bytes (0x801DDF78:
  +0x00 id, +0x04 type, +0x08 joint, +0x0C role, +0x10 anchor (-1 none), +0x14 align, +0x18 timing, +0x1C keys,
  +0x20 sixteen F32 times in seconds, +0x60 flags, +0x64, +0x68 = 3, +0x6C the shared bank's record id). The sequence
  head is 0x20 bytes: +0x02 u16 the motion, +0x04 records + 1, +0x08 flags, +0x0C joint row, +0x10 mode, +0x14
  the camera DAT's size, +0x1C set = the DAT follows (32-aligned). Bodies (jump table 0x8040FFA8): 1 value 0x0C (+8 n
  when mode 3), 2 model 0x28 + the DAT (+0x1C bytes; +0x20 an outside file), 3 particles 0x14 + the bank (+0x08
  bytes), 4 command (+0x00 kind 0..9 - table 0x80412DE8, +0x04 f32 time; kind 0 = Colosseum's colour list with f32
  second lengths), 5 sound 0x14, 6 small 8, 7 (new) 0x14 + a block of +0x00 bytes (0x801ED774).
* **Particle banks**: XD's GSparticle loader 0x8012D5B4 takes 'GPT1' v0x43 (the .pkx blocks, the opening's files)
  and the new magic 0x01F056DA v0x00030002 (every wzx bank; parse 0x80130C38): +0x08 u16 generators, +0x0A u16
  textures, +0x10 12-byte texture rows (+8 the texture's offset; the game's texture header: u16 w, u16 h, +5 count,
  +8 code, +0x28 image offsets), then 16-byte generator rows (u32 id, -, u32 offset, -).
* **.pkx motion rows** (handler +0x9C, read in place): +0x00 timing count, +0x04 part count, +0x0C.. f32 seconds
  (timing 0 at +0x0C), +0x4C + 4 x slot joints (0x801D48B4; slot 0x10 the model's own), +0x8C parts { kind,
  animation } (0x801D46B4 -> 0x801D58B8).
* **The battle camera** (not ported): 0x801A6EA8 (Colosseum's 0x801D30BC) -> 0x801A53D8 (shot record), 0x801A51D0
  (kind), 0x801A37DC (move), 0x801A4790 (zoom); the zoom timelines 0x8040B548 (8 rows) / 0x8040B6E8 (13 rows) of
  0x34 bytes (Colosseum: 0x4C), picked by 0x801A57F8.
* **camera_shake_data.fsys**: nine type-0x04 DATs (short / medium / long x weak / medium / strong) - the shakes'
  camera animations (not imported).

## Round 18: GSparticle 3.2, the type-4 kinds, the ball rows, the intro, the camera's axes

* **GSparticle 3.2 banks** (magic 0x01F056DA, version 0x00030002; parse 0x80130C38 -> relocation 0x8013112C):
  +0x08 u16 generator rows, +0x0A u16 texture rows (12 bytes: u8 the texture's ID, +4 kind (2 sets a flag), +8
  offset). GENERATOR ROWS (16 bytes): { u16 index, u16 -, u32 TYPE, u32 the struct's offset, u32 the next
  SIBLING row's offset } (offsets from the bank's start). 0x8013289C builds objects by type (jump table
  0x803FC29C): 0 NODE (struct 0x13C, class vtable 0x803FC278, +0x138 its first child row), 1 BILLBOARD (0x58,
  class 0x8012E79C, +0x54 a texture id), 2 class 0x80134E80 (+0x4C), 3 0x80136AD8 (+0x60), 4 0x8013B6A4 (+0x74),
  6 SPRITE (0x34, class 0x8013831C, +0x1C a texture id). Disc census (1,336 bank records): 6,003 nodes, 4,332
  billboards, 850 sprites, 524 type 2, 9 type 4. **Half the wzx bank records are 'GPT1'** (Colosseum's
  format; the loader 0x8012D5B4 takes both).
* **Curves** (0x80138998): byte 0 low 2 bits mode (0 none = 1.0, 1 linear, 2 step = the next key, 3 Hermite),
  bit 0x04 clamp low -1 (else 0; Hermite only, high 1), byte 1 n keys, +4 / +8 cached value / time, +0x0C
  values[n], spans[n-1], 1/spans[n-1], then slopes[n-1] (linear) or out / in tangents [n-1] x 2 (Hermite:
  h00 v0 + h01 v1 + span (h10 m0 + h11 m1)). **Colour curves** (0x80138724): byte 0 n (>= 2), +0x0C rgba[n],
  times[n], 1/spans[n]; linear RGB; 0x80 = 1.0 (0x80132C94: x 2 / 256).
* **Node** (instance 0x801337B0, frame 0x80132B9C, dt in seconds): +0x00 flags (1 a looping root, 0x08 / 0x10 /
  0x20 a random start turn per axis, 0x80 absolute position, 0x100000.. random mirrors), +0x0C rate, +0x10 rate
  random, +0x14 rate curve, +0x18 start, +0x1C duration (~0 = one burst), +0x20 / +0x24 the children's life
  (+ random), +0x28 the node's own life, +0x2C / +0x30 speed (+ random), +0x34..+0xA8 the emission shape
  (0x80134314; +0x74 low bits the shape: NOT read), +0xAC.. spin x curves +0xB8.., +0xC4.. offset x curves
  +0xD0.., +0xDC.. position x curves +0xE8.., +0xF4.. velocity + random +0x100.. x curves +0x10C.., +0x118..
  scale x curves +0x124.., +0x130 colour curve, +0x134 alpha curve (x the parent's), +0x138 children. Every
  curve runs on t = 1 - remaining / life. A child's spawn record (0x80133D34, 0x48 bytes): +0 life, +4 speed,
  +8.. position / direction from the shape.
* **Billboard** (0x8012EC64): w = +0x04 + r +0x0C, h = +0x08 + r +0x10 (one r), x curves +0x14 / +0x18 (draw
  0x8012EE9C); +0x24 start turn (flag 0x40: 2 pi r), spin +0x28 + r +0x2C; flag 0x20 a random mirror; +0x30 the
  frame rate (not ported); +0x54 the texture id.
* **Type-4 kinds** (0x801DCAB8; body { +0 kind, +4 f32 seconds, +8 - }, data D = body + 0x0C): 0 colour list
  0x801DFBE4 (0x10 + (byte +4) x 16); 1 0x801DF9AC (0x18, 32-aligned, + the 32-aligned block of +0x0C: a 3.2
  bank, Volt Tackle); 5 0x801DEB2C (0x40 32-aligned + an inline DAT of +0x34 when +0x38 = 0: Colosseum's model
  flights); 6 0x801DFB18 (0x10 + (byte +8) x 16: Colosseum's 8, the mirror); 7 0x801DFA74 (0x0C + (byte +0) x
  16: Colosseum's 9, afterimages / blur); 9 0x801DF864 (0x20 32-aligned + an inline DAT of +0x00 when +0x04 = 0:
  Colosseum's 11, the view-filling models); 2 / 3 / 4 / 8: no data, no record. Keys are { f32 from, f32 to, f32
  SECONDS, u32 2 } (Colosseum: s32 frames). Census: kind 0 1,213, 1 1, 5 17, 6 17, 7 15, 9 24. Every type-4
  record now sizes exactly (no search).
* **The head with no camera id**: 0x801D0738 skips the head's camera DAT only when +0x1C (its id) is set
  (0x801D0890). 15 sequence files (Surf, Waterfall, Muddy Water, Whirlpool, Sandstorm / Hail / no-effect
  "_all", colo_intro bottom / cylinder / water, Celebi, the plain snatch_attack / ball_land) have +0x1C = 0,
  +0x18 = 0x02000000 and the DAT inline: walked by skipping the DAT when its own size word matches +0x14
  (RECONSTRUCTED). The 7 colo_name_* banners have a top record with +0x68 = 1 (not XD's layout) and are in no
  event row: refused.
* **The ball rows** (0x8015E808: 0x40-byte rows at 0x80404F38 by the ball's item number 0..12, the count at
  r13 - 0x7A08): u32 events +0x04 in, +0x08 open, +0x0C out, +0x10 down-in, +0x14 throw, +0x18 Snag ATTACK,
  +0x1C LAND, +0x20 MISS, +0x24 POKE OUT, +0x28 SHAKE, +0x2C SNATCHED, +0x30 wild LAND, +0x34 wild SHAKE,
  +0x38 wild GET, +0x3C wild POKE OUT. 0x80206014 loads the five of a catch: 0x801F7810 set -> the snag's
  (+0x2C, +0x1C, +0x28, +0x20, +0x24), else the wild ones (+0x38, +0x3C, +0x30, +0x34).
* **The intro** (0x8020AD90): the foe trainer's intro event = 0x801FFDE0 -> 0x8028BED0 = the trainer's +0x12
  (DTNR +0x12 as imported; 0 -> event 0x5F wzx_intro_zako); with 0x801F6F3C one of the u16 list 0x80413750
  (144..148 trainer_enter_a..e, count byte r13 - 0x78C0) picked by rand; 0x801F1E80 -> events 0x54..0x56
  (carde_bg); 0x801F1F04 -> 0x9F (noeffect_kime) per slot.
* **Shadow events**: the send-out 0x80205C9C (0xD9, or 0x88 hyper_pokemon_battle; 0x57); the aura's battle-script
  command 0x8021D11C (event 0x25 through 0x8020254C state / 0x802024A4 start); event 0x3A from 0x80225598 and the
  move paths 0x80229578 / 0x80229FE4 (0x801F3A60, 0x802025F0); 0xA0 dark_pokemon_look from 0x80226148.
* **Shot timelines** 0x8040B548 (8) / 0x8040B6E8 (13): 0x34-byte rows = f32 duration + two choices { 4 f32
  weights, u32 packed shot bytes, u32 } (not ported).
* **camera_shake_data.fsys**: nine `scene_data` DATs (a joint with animated keys), not EventCamera cameras: not
  decoded this round.
