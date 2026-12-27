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

## Round 23 (XD-MAP): the world map's code and data

Read from start.dol (kit xd23map tools/: wmparts.py, wmwin.lua, destrows.lua, relslots.lua, nullbake.lua, imp23.lua;
the disassembly cache tmp/dall.txt; runtime `src/xd/Xd23Map.lua`, import `src/xd/Xd23MapImport.lua`, cacheVersion 23).
Round 4's reading ("which places are open, the markers' positions and the scooter trip are not read") is replaced:

* **The object.** 40.60 (slot) = 0x8005EE90: r13 - 0x5536 = the slot, mode byte r13 - 0x5534 = 1, floor change to
  **floor 0x3A8** (the map floor). A plain map exit leaves the mode 0. The floor creates the map object
  (0x800100E4: 0x48 bytes at r13 - 0x5728; init 0x80012064, update 0x800113D0, window callbacks 0x80010158 /
  0x80010128 / 0x8001005C, element callback 0x80010188). +0x08 = a 0x94-byte state (+0x00 the mode, +0x2C / +0x30
  the cursor's ordinal, +0x34 the room to go back to, +0x48 a marker is appearing, +0x60 the vehicle row ...),
  +0x0C = per-slot 0x2C records (+0x00 the marker object, +0x04 its clip, +0x08 its world place, +0x14 eight
  neighbours, +0x1C its 640 x 480 place, +0x28 distance / bearing to every other slot), +0x10.. the cursor, +0x44 the
  camera (0x68 bytes).
* **The open list** (0x80012064): slot k is shown when its unlock id (row +0x04) is 0 or the game value is set;
  the shown slots in row order are the cursor's ordinals (0x80428080, count r13 - 0x5720). The cursor starts on the
  slot whose room is the floor the player left (0x801204D0 -> 0x800130B4; mode 1: 0x80013044 with the 40.60 slot,
  a locked slot -> row 6's room).
* **State** (0x8001300C): id 0 -> 2, else the game value: 0 locked, 1 opened by a scene, 2 travelled (0x80012FD8
  writes 2 after a trip, called at 0x80011688).
* **w_map's objects**: `0x1853 << 16 | 0x1000` = the island (its material clip played by 0x8009E5FC), `0x10NN`
  (NN 1..0x12) the 18 MARKERS (row +0x0C), `0x1013` the CURSOR. In the cache: the room record's props, set NN + 1.
  Clips (0x8009E548 (obj, id, clip, loop, start), rate 0.5 a tick): markers 0 hidden, 1 appear (travelled) -> 2
  idle, 6 appear (open) -> 7 idle, 4 / 8 under the cursor, 3 / 7 mode 1's place, 5 / 9 chosen (0x800128FC +
  0x80013234 at the start, the per-frame machine 0x800133CC, jump table 0x80312384); cursor clip 1 looping, 2 once
  on a pick (0x80012BC0).
* **The camera** (0x800123A8 per frame): eye = target + Ry(c) (0, b, a), looking at the target, the field of view
  d (0x800EC7F4). The CAMERA ROWS are in worldmap_menu_rel (prolog store 0x804E87E4, count 0x804E87E0; 0x1C rows:
  offset x y z, a b c d): rows 0..17 all (0, 10, 0) 80 50 0 40, row 0x12 (-50, 0, -40) 80 60 0 50, row 0x13
  (10, 0, -15) 150 130 0 40 (the overview once slot 5 is open). The glide (0x800126A0): speed += 0.0001 x seconds
  (r13 - 0x7F90), at least 0.01 a frame; t += speed (max 1); every value = lerp(value, target, t). The start
  (0x80011E60): target = the overview, mode 0 sets the current values to the player's marker with row slot's
  a b c d (the zoom OUT); a pick (0x800124D8): target = the chosen marker + its row (the zoom IN). The cursor's
  moves do not move the camera (only with the debug byte r13 - 0x5724).
* **The moves** (0x800105D8, window callback): the direction code (0x80116A18: 1 up, 2 down, 4 left, 8 right and the
  pairs; the stick when the cross is idle) -> direction 0..7 (0 right, 2 down, 4 left, 6 up on the screen); the
  neighbour = the slot record's +0x14 + dir. Blocked while the cursor glides (+0x1C) or a travelled marker is still
  appearing (+0x48). The NEIGHBOUR TABLE (0x80011A5C / 0x80011730, every frame): each marker projected on the
  640 x 480 frame (x = 320 + f x / -z, y = 240 - f y / -z, f = 240 / tan(fov / 2)), then for half widths 22.5 deg,
  + 5 deg a pass, up to 75 deg (r13 - 0x7F88 / - 0x7F84 / - 0x7F8C): the nearest open marker under 700 px (r13 -
  0x7F98) whose bearing atan2(dy, dx) lies within the half width of a direction not yet given (0x80011D2C).
* **The cursor's glide** (0x80013278): t += 2 x seconds, done at 0.7 (r13 - 0x7F94); place = lerp(place, target, t)
  every frame; mode 1 bobs y = 5 + 5 sin(2 pi t).
* **Window 0x54** (group 1, sound set 10: open 0x14, close 0x15, cursor 0x1E, decide 0x11, cancel 0x12): the 18
  place-name rows 0x147.. (text 60020..) are DEBUG (drawn only with r13 - 0x5723, the cursor's in 0x2244EE); the
  hints 0x38F..0x394 (A / B icons 0xAA / 0xAB, plates 0x87 / 0x86) + texts 0x3A6 CONFIRM (54519) / 0x3A5 EXIT (54520)
  in mode 0 only; the picture 0x395 (23, 326, 138 x 117: part 0x33F while open, row +0x10 once travelled,
  0x80012CB8); the panel 0x396..0x3A3 (uv_str_wmap_00 parts 0xB6 / 0xB7 / 0x1D9 / 0x1DA / 0x1DB); the description
  0x3A4 (178, 340, 436 x 96) at y - 4 (0x80012D80): mode 0 = the stage list's id for the slot (0x80012E78 /
  0x80012F0C: the list = the count of lists whose milestone story value is reached - 1), mode 1 = row +0x20 (and a
  narration 0x80155144 (0x59, row +0x02 or 0x1772)).
* **A / B** (0x800114BC): B = the slot the player came from. Then 0x800124D8 (zoom, marker clip 5 / 9, cursor clip
  2); the same slot: frames until the camera's t = 1, then 0x801202E0 (that room); another slot: a fade (0x8014F734
  (2, 40)) and **THE TRIP** (0x80010A68): terrain = row +0x14 (0x1B4A = move_demo, the desert; else 0x1FDA
  move_demo_B, the forest; their parts 0x1001 / 0x1002); travel row = a random 0 / 1, + 2 unless the screen bearing
  from -> to is in [90, 270) deg; rows (r13 - 0x7FA0 desert 0x80312278, r13 - 0x7F9C forest 0x803122B8; 16 bytes):
  the null model (null_des_l1 ...), its animation, the joint the vehicle rides (+0x0A = 1), the camera (cam_des_l1
  ...); the VEHICLE row (0x80011148 -> 0x803122F8, seven 0x14 rows: scooter_N100 model + animation in
  worldmap_char.fsys, three particle joints): story >= milestone row 68 (710) -> 4 / 5 / 6, else by the player
  record's +0x939 / +0x959 (0, 1, 2, 3); the vehicle plays clip 8 looping (0x80010E90) riding the null's joint
  (0x8009E27C), dust banks 0x20D0 / 0x20CF (vehicles 0-3) or 0x213E / 0x213D (4-6) on its joints; the camera plays at
  0.5 (0x80011320); a fade from black over 1.5 s (r13 - 0x7F7C); the engine 0x5B2 (0x5DC for 4+); until the null's
  clip is 60 frames from its end; then the sound stops, 0x80012FD8 (travelled) and the floor change.
* **Null paths**: worldmap.fsys's null_des_l1 / _l2 / _r1 / _r2, null_mori_* (type 0x04, 2 joints, one 150-frame
  clip, no mesh) - baked like the opening's rig (Xd16Import.bake).

## Round 24 (XD-STORY): the 1085 door, the common script, the TV mesh, prize money, the whiteout byte, foe natures

* **D5_factory_top -> D5_factory_hat (story 850 -> 860)**: the door row 121 (room 70, door 0, set 1, open flag 1085, no
  lock flag) is opened by the ROOM's own script: ev_factory_stop_3 (the third of factory_stop_check's player rectangles,
  entered IN ORDER after story 850 - the local L0[0] counts 0 / 1 / 2: rectangle 1 and 2 run ev_factory_stop_2's shake,
  rectangle 3 ev_factory_stop_3) calls **38.24 (room, 121, 0)** (mode 0: no lock flag -> the open flag 1085 set), then
  SMARTON's battle 366, flags 2120 / 1297 / 1351. Round 23 searched the scripts for the number 1085 (the flag), not for
  the door ROW 121: nothing in the port was missing - the kit's driver had walked the rectangles at story 840 (before
  ev_factory_stop_1's 850) and never again. The interaction table's come-near row of the same plane (door 121, method 2)
  is the common door_open (38.24 mode 0) - it would open the door too once the player touches the plane.
* **0.142 (id, args ...)**: id 0x0596xxxx = the COMMON script's function id & 0xFFFF (common_rel's TCOD: 0 modify_floor ..
  5 door_open, 6 elevator, 14 use_pcbox, 19 watch_common_tv, 20 watch_common_news, 23 flagshop, 24 tv_flag_check,
  25 restart_fade_in). The caller's other arguments are the function's: M6_junk_1F's modify_floor = 0.142 (0x05960018,
  1, 0x15621003) -> tv_flag_check, whose L1[1] (the last argument) is the TV model handed to 38.50. watch_tv = 0.142
  (0x05960014, 0) -> watch_common_news. 15 rooms' modify_floor call it (the houses' TVs), D1_labo_B1 3 times.
* **tv_flag_check** (common fn 24): by story (964 >= 890 / 780 / 660 ..) and value 2109 the screensaver movie
  (38.50 (2502 or 2454 ..., 1, 1, model, 64, 48) - 64 x 48 on the room's TV set) - every TV room's screensaver.
* **The trainer class table** (slot 0x804E8954 = r13 - 0x74CC, count at 0x804E8950; getter 0x801FD7DC): 0x0C-byte rows,
  +0x00 u16 the class's PAY (0x801FD7C4), +0x06 u16 the class name id (7001 + k); 51 rows (0..3 empty).
* **The prize** (0x8021A790, the battle script's prize command): level = the highest of the foe's six POKeMON
  (0x80204CC8 alive-or-not test, 0x802037F4 the level) and of the player's own POKeMON whose 0x80148E84 reads 1;
  PRIZE = factor x level x 0x801FE250 (the player trainer's +0x3538: the multiplier, 1) x the foe class's pay
  (0x801FFFD8 on the foe trainer = its class); factor = 4 when 0x801F732C (0) is set (the battle KIND row's +0x0A:
  kinds slot 0x804E8974 = r13 - 0x74AC, 0x20-byte rows, 0x801EFA24 / 0x801EF8E0; the kind = battle row +0x00,
  0x801F19B4) - then the prize goes to 0x801C8128 (a running total), else 1 when the battle STYLE's trainers a side
  (styles slot 0x804E8944 = r13 - 0x74DC, 8-byte rows, +0x02, 0x801F02F8 / 0x801F0258; the style = battle row +0x02)
  is <= 1, else 2. Otherwise 0x8014C8C0 (player, prize) adds the money and the line takes 0x2F / 0x4B = the prize,
  0x13 = the player's name (fight text 20023).
* **The deck rows' +0x1E / +0x1F**: Story deck rows' +0x1E values (USA disc): 0x02, 0x30, 0x58, 0x60, 0x62, 0x90 ..
  -> (>> 3) the natures 0, 6, 11, 12, 12, 18 (round 22's accessors); +0x1F 0x80 on one row.
* **The common script's characters**: its CHARACTER values name its own GIRI table (the port swaps the room's for the
  common one while it steps).
* **The TV set's materials (import)**: a room whose own script calls 38.34, 38.50 or 0.142 gets every static model set
  (no AnimJoints, set > 1) tagged like SetHide114's sets (rec.sets114: 19 rooms, 49 sets on the USA disc; M6_junk_1F's
  set 4 = one material, the screen at x -7..7, y 15..25, z -46.9); 38.34's row +0x08 / 38.50's model argument
  (0x1000 + k) picks set k, the movie's frame is drawn as those parts' image.
* **The TV tables were never in a cache** before v24: Xd22MovieImport.finish read imp.xdRels, which XdImport clears
  right after the floors step (before the finishes) - every floor's tv came out {} and 38.34 started nothing. v24 keeps
  the RELs for it (16 floors, 193 rows; M6_junk_1F rows 0..6 all kind 1, loop 1, model 0x15621003).
* **38.63 (k)** (0x801C17D4 -> 0x800A6D2C): k kept at r13 - 0x53B4, then the special floor **0x3A9** (0x80126320; its module
  0x800A66D0 loads file 0x1B87's model and branches on k) - the ROBO KYOGRE crossing. Callers: M6_out ev_mechakyogre
  (k = 0, after 0.131 (968, 0)) and D6_out_foot (k = 1). (xd45s, src/xd/Xd45Kyogre.lua) Floor 0x3A9's functions: init
  0x800A6CF0, update 0x800A6CCC -> 0x800A6570 (blocking: wait while the null's frame <= END - 40.0 (r13 - 0x7D3C); no
  skip; then fade 3 over 0.7 s (r13 - 0x7D38)), exit 0x800A6C94 (sound 0x5B8 stopped). Archive mechkyogre_movedemo
  (0xA18): null_umi_r1 0x2121 (k 0) / null_umi_l1 0x2120 (k 1) = the path (joint 1, one linear Z key pair over 150
  frames), mckyogre_1100 0x1B87 rides the null's joint 1 and kyowake_0100 0x21AC rides mckyogre's joint 1 (0x8009E27C
  -> 0x800FC918 (parent, joint) -> 0x800F8110 flags 7), both clip 8 looped; cameras cam_umi_r1 0x211F / cam_umi_l1
  0x211E; particle banks 0x2139..0x213C / 0x21DE / 0x21DF on mckyogre joints 5 / 0x13 / 0x1A / 0xC (not cached);
  song: current faded 1000 ms, k 0 plays 0x53D; sound 0x5B8 (the engine). After: 0x800A6648 - k 1 -> floor 0x99 entry
  10; k 0 -> game value 0x3EE < 2 ? (set 2, floor 0x56 D6_out_all entry 0) : floor 0x58 entry 0 (the floor ids / value
  id from common_rel's table at r13 - 0x7644, +0x118 / +0x1D8 / +0x1F0). r13 = 0x804EFE20, r2 = 0x804F3DC0.
  **38.30 (a, fn)** (0x801C0E08 -> 0x8011E954): 0x80436F2C +0x2C = a,
  +0x28 = fn (M6_out: (0, 0x05960008 = the common fade_in)) - the next floor's arrival function. D6_out_foot's preprocess
  writes story 890 on any entry once 880 is reached.
* **A rid-0 floor row**: common_rel's floor table has a row with id 0 whose npcs / entries / boxes records are floor 83's
  (giri 2052 = D6_fort_5F). XdFloors.match walked the floors in pairs() order, so the rid-0 row took D6_fort_5F's REL
  first: floor 83 had no room, D6_fort_4F's lift up and D6_fort_6F's lift down (rid 83) had `to = false` and the room
  graph had no way from Citadark's foot to the dome. The match now takes the floors in id order with 0 last (only
  D6_fort_5F changes on the USA disc).
* **The ending**: D6_dome_2F ev_last_fight (950 / 960 / 970) ends with 38.49 to floor 183 (the ending_Scene rooms:
  ending_Scene01 .. 12_2, ending_SpecialScene01 / 02); the movies `ending` / `staffroll` are in xd_movie22.

## Round 30 (XD-MENUS): the mart's windows, the level-up lead, the PC's gender mark

<!-- xd20 (r30 menus) -->
Read from start.dol (kit xd24m `tools/fx.py`, `tools/findwin30.lua`); runtime `src/xd/Xd30Mart.lua`.

* **The mart flow** (native 40.39 = 0x80063204 -> menu floor 0x3A4 -> 0x8006314C): the shop row's +1 byte (the title
  index into 0x803C2598) is also the FLOW: 0 / 5 / 6 the mart (0x80063028), 1 0x80062B94, 2 .. 4 0x80062A0C (coupon /
  other exchanges, not read); shops 0x10 .. 0x12 swap in 0x80063334's (BATTLE CDs). 0x80063028: line 0 (code 0x4B the
  money, 0x59 = 6002) in a system window of STYLE 2 (0x8011743C (2, msg, 1, 0, the line row's byte 0) = window 0x33 -
  the line row's first byte is the TYPING VOICE argument), then the choice window 0x80064BA0 (0, 0x803C25C0 = 15027 /
  15028 / 15029, 3, x 70, y 60, 0): 0 BUY (0x80062D08), 1 SELL (0x8002658C (3, shop, 0): the bag), 2 / -1 -> line 2.
  After BUY / SELL: line 1, the menu again.
* **Lines** go through 0x80060E80 / 0x80060D88 / 0x80060D08 (a formatted line of the shop's row); 0x80060E80 plays sound
  0x13 first for lines 5 (no money), 6 (no room), 8 (the key-item refusal), 11 (can't buy).
* **The choice window 0x59** (one dummy element; draw 0x8007D7B0, keys 0x8007DBC4 - wraps both ways; open 0x24 /
  close 0x17B): r13 - 0x7E38 .. - 0x7E28 = 12 (row gap), 8 (extra width), 5 (cursor x), 2 (dy), 5 (capsule extra); W =
  the widest measure + 26 + 8, H = the heights + 12 between; the frame by the window's byte (0 N 4 0x80063FBC, 1 N 5,
  0x7F N 1) at (0, 0); row i at r = 1 + i (h + 12), its text at (26, r); the selected row: when the tallest text is
  >= 20 the capsule 0x8006439C (style 0) at (0, r - 5) W + 5 wide and the cursor part 0x7D at (5, r + 2), else style 1
  at (-1, r - 6) and the cursor 0xC2 at (5, r).
* **BUY 0x80062D08**: the list window 0x3C (0x80062438: data +0x08 the items, +0x0C the count, +0x10 / +0x14 / +0x18
  the slide offset / "the list moved" / the blink, +0x1C the state 0, +0x1D flags); a key item (type 6) needs item
  0x200 in the bag (else line 8); 0x800625C8 = min(99, money / price) (99 when the price is 0) <= 0 -> line 5;
  0x800634E8 -> one only (no box); else line 12 (code 0x2D the item) is formatted INTO THE DESCRIPTION (0x80061538 ->
  r13 - 0x5514, element 0x7C) and the quantity box 0x800612B0 (1, max, price, 0) -> n (0 or B = cancel, back to the
  list); line 3 (0x2D the item, 0x2F n, 0x4B the total) + YES / NO 0x80065180 (0, -1, -1, 0) = window 0x35 at its own
  spot; 0x8014C9F0 (0, item) < n -> line 6; else sound 0x1A (0x801851A0), money - total (0x8014C870), the items
  (0x8006135C), line 4; then item 4 (POKe BALL) x >= 10 with 0x8014C9F0 (0, 0xC) >= 1 -> line 7 + one PREMIER BALL (0xC).
* **Window 0x3C** (group 1, 52 elements, set 1, open 0x78 / close 0x7C): the frame 0xE1 (24, 40, 324 x 396) / 0xE9 /
  0xE8 / 0xDA / the corners 0x150; the capsule 0x63 (part 0xC3, 25, 109, 322 x 28; callback 0x80061F04: y = 109 + 30 k,
  + the slide offset while the list itself did not move); the cursor 0x64 (callback 0x80061DF4: the element hidden,
  the chain 0xC2 drawn at its row + 30 k); the rows 0x65 (50, 114, 284 x 297; 0x80061B2C): clipped to 0x66 (50, 110,
  284 x 303) by 0x8010B4D8, ten rows 30 apart (eleven while sliding), the name (0x8015EB1C) at x 0, "$" 17071 at w -
  width(99999) - width("$"), the price (0x8015EA84) right-aligned with 17230 - or 50667 "OWN" when 0x800634A0 (a TM
  already owned); coupon states (2 .. 4) the price 0x8015EA6C with 17241 "<n>pt"; then CANCEL 15022 (15038 with +0x1D
  bit 0, 15423 EXIT in state 1); the title 0x67 (86, 53, 189 x 18; 0x800615EC) = 0x803C2598 [shop +1] centred; the
  money plate 0xE1 / 0xE0 / 0xDF / 0xDE (366 .. 548, 37) and its text 0x6E (411, 47, 117 x 18; 0x800616F8): 0x8014D6E0
  (0, 0xC) the money (states 0 / 1 / 5 / 6) or (0, 0xD) the coupons, 17230 right-aligned; 0x6F the coupon picture
  (states 2 .. 4), 0x70 / 0x71 never shown (0x80061688); the arrows 0x68 / 0x69 (part 0x61, 177, 96 / 420): shown while
  scroll > 0 / scroll + 10 < count + 1 and nothing chosen, alpha trunc(255 (1 - t)); the description box (366 .. 628 x
  342 .. 440) with its text 0x7C (383, 356, 228 x 70: r13 - 0x5514); the held box (366 .. 628 x 79 .. 151; states 0 /
  1 / 4 / 6) with 0x86 (383, 93) 15024 "<item>" and 0x87 (383, 119) 15025 "Quantity held x<n>" (0x8006145C counts the
  bag).
* **The list's keys** (0x80061F90, every frame while not sliding): down = cursor + 1, stops at the last row (CANCEL);
  past the tenth the list scrolls (+0x14 = 1); up the same way; any move sets the offset to -30 (down) / +30 (up);
  0x800622CC moves it 7 a frame toward 0 and the blink t by 1 / 15 (past 1 -> 0); the description = the item's
  (0x8015E9E8) or 15023 on CANCEL (0x3ABD / 0x3AB2 in other states). 0x800621B8: A = the row's item (an OWN row takes
  only B), B = 0.
* **The quantity box 0x3D** (open 0x70 / close 0x74; data +0 max, +4 the unit price, +8 -> n (starts 1), +0xC coupon):
  the frame 0xE1 / 0xD8 / 0xD7 / 0xD5 / 0xE8 / 0xE9 / 0xE7 (367 .. 604 x 275 .. 336); the digits 0x94 (tens) / 0x1A6
  (ones) (392 / 418, 297, 13 x 18; 0x80061024: (n / 10 ^ (1 - k)) % 10 with 17008, right-aligned by 0x80108494); the
  arrows 0x92 / 0x93 (part 0x63, 391 / 417, 278, 15 x 55; 0x80061158: alpha 255 only on the cursor's digit, the pairs
  at 0x802EB320); the total 0x91 (446, 297, 140 x 18; 0x80060F88: n x price with 17231 "$n", or 17241 for coupons,
  right-aligned). The dial 0x800245FC (window, n, max, pad, 2 digits, sound 0x10): up - n = max -> 0; else the cursor's
  digit + 1 when < 9, a 9 carries into the next (99 at the top); then held to max; down - n = 0 -> max; else the digit
  - 1, a 0 borrows (0 at the top); right / left = the digit cursor + / - 1 (0 .. 1); a change plays 0x10. The window is
  created with r5 -> 1: the ONES digit (the cursor's start; RECONSTRUCTED reading of 0x8010EEAC's r5).
* **The face**: the 0x3C / 0x3D text elements are 18 tall = font 1's cell (the disc's item descriptions break into
  three lines for the 70-tall 0x7C: 18 + 24 + 24 = 66) - RECONSTRUCTED (the window context's font choice not read).
* **The level-up lead (closed)**: common_rel's (message, index) table at 0x50800 is common_rel's own MESSAGE INDEX
  (0x4E274: a header, then 1931 rows (message id, string number 1001 ..), referenced from the data section (file
  0xA256C)); "walking it" is the generic message lookup, no level-up code. No window holds a stat list for the battle:
  the stat names 15065 .. 15070 sit only in the summary 0x60 and the panel 0xEC (the Purify Chamber's code 0x8009E..
  0x800A0); the battle's group-5 windows near the HUD are 0x95 (six party rows, "Info on POKeMON." 15403; callback
  0x8001A0C8), 0x96 (a member's moves / PP; 0x800197BC), 0x94 (four moves, 15402), 0x93 (17106 / 17107), 0x92, 0x91,
  0x8F (17104 + YES / NO), 0x8E (FIGHT / POKeMON / GIVE IN). XD's level-up is the message (fight_common 20006) only -
  no stat window is drawn (evidence: no window / code path found; not seen in Dolphin).
* **THE EVOLUTION SCENE (for XD-STORY; runtime `src/xd/Xd30Evo.lua`, hooked by one tagged line in Xd25Evo.draw3d)**:
  0x80149CF0 -> 0x802360B8 enters MENU FLOOR 0x386 (0x80125BC4): its floor row (common_rel row 131, +0x2C = 0x624)
  loads evolution.fsys = one file, the scene DAT "evolution" (4019, type 0x02): XD's own evolution room (cached as the
  room model `evolution`: 440 x 194 x 440, 29 vertices, 4 joints, 3 materials, 2 textures) - not Colosseum's plain
  backdrop. The two POKeMON are characters of the floor (scene +0x00 old, +0x04 new; 0x80235538 -> 0x801D2888 shows /
  hides). Sequences (0x80235AD8 / 0x802358A0, table 0x802F9298 { u16 id, u32 which }): 0 = 0x4A on the old (the run),
  1 = 0x5E on the new (after), 2 / 3 / 4 = 0x5B / 0x5C / 0x5D on the old (the stop variants, picked by the frame reached
  through 0x802F92C0); each is the character's entry of TYPE 4 (0x801D2358 -> 0x801D9E5C walks the character's +0x30
  list: +0x0C u16 id, +0x0E type; start 0x801D06E8, running 0x801D0230, stop 0x801D04BC) - not decoded. Screen fades
  0x801A7854 (flags, seconds): 2 (0.5 s) on the run's first frame, 5 (0.5 s, waited) at its end, then 1 s (0x802352A8),
  3 when the scene closes; 8 the new model's sequence flag (fade 4 at its start) - the flags' colours not read. The lines
  50201 / 50202 / 50203 go through 0x80117310 = system style 3 = WINDOW 0x52 (the talk box), not style 2. The port now
  draws the room with the member in it (camera: the member's summary framing, RECONSTRUCTED); the white pulses stay
  round 25's (the type-4 sequences unread). No Dolphin reference: no Dolphin XD state holds a member one level from
  evolving (the xd11 / xd12 kits are opening / battle-sim / menu states).
* **xd31: the evolution's sequences decoded**: the type-4 character entries are the BATTLE SEQUENCES (kind 4 of the
  lookup 0x801D29A8, round 17): event 0x4A -> u16 0x8040DDC0 [0x4A] = 996 -> 0x804100F0 row { 0x5B1, 0x0CB22000 } =
  wzx_evolution_start; 0x5E -> 994 -> 0x600 wzx_evolution_end; 0x5B / 0x5C / 0x5D -> 991 .. 993 -> 0x5FD .. 0x5FF
  wzx_evolution_cancel_a / _b / _c (the stop variant by the frame reached, 0x802F92C0 { 480 -> 2, 540 -> 3, 6000 -> 4 }).
  The cache already holds them (colosseum_fx1.lua): wzx_evolution_start = #1 a 28-joint model with a 300-frame clip
  (the LIGHT RAYS; keys 0 / 240 / 400 / 600 ticks), #2 a colour command on the POKeMON itself (target 2) from 120
  ticks: 128 grey -> black over 120, then black held (the SILHOUETTE), #3 / #5 / #7 sounds 924 / 942 / 448, #4 / #8
  particles of bank x194, #6 a ground disc (the rings), #10 a 300-frame scale path (joint 2: 1.0 .. 1.15 pulsing, then
  down to 0 - not ported: SeqPlayer1 runs paths only for riders). Runtime: `src/xd/Xd30Evo.lua` plays them through
  battle/fx/SeqPlayer1 on a stand-in battler at the stage's centre (models in the scene's canvas, particles projected
  with the scene's camera, target-2 colour by Tint4); round 25's white pulses only without the sequences. Still NOT
  read: the fades' colours (0x801A7854's flags), the camera (the scene DAT's), the wait for wzx_evolution_end before
  50202 (XD-STORY's flow shows the line at once).
* **xd32: the fades, the post-run timeline, the cameras, the paths**: the screen fade 0x801A7854 (flags, seconds) is drawn by 0x801A7AA4: flags bit 0 = TO the colour (alpha 255 t), clear = FROM it (255 - 255 t); bit 1 = WHITE (r2 - 0x59A8 = 0xFFFFFFFF), clear = BLACK (r2 - 0x59A4 = 0x000000FF). The scene: the run's first frame 2 = from white 0.5 s; the run's end (570 or B) 5 = to black 0.5 s (waited), 1 s (0x802352A8), the swap in the black (0x80235538), then the end / stop sequence with flags 8 (0x802358A0: (8 & 0xA) -> 4 = from black 0.5 s) played TO ITS END before 50202 / 50203; the close 3 = to white (not drawn: the port's scene ends with its line). No separate swap flash: the swap happens in the black. The sequences carry their own CAMERAS (colosseum_cam36.lua seqs[1457 / 1536].cam: eye / interest tracks, fov 55, 299 / 169 frames at 0.5 a tick; EventCamera.at) - used, the POKeMON at the origin unrotated. Paths (role 7): start #10 (300 frames: 1.0 .. 1.15 pulsing, then down to 0.11), end #7 (139 frames: 0 -> 1.1 -> 1.0) - applied to the POKeMON's model. wzx_evolution_end #11 holds the ROOM black (target 1); #3 takes the POKeMON from black to 128 over 80 frames after 30. wzx_evolution_pre (event 0x49: the room dims 128 -> 35) is not in the scene's table (its caller not found). Runtime: Xd30Evo (M.wrap holds XD-STORY's finish until the timeline ends; Xd30Evo.POST = false = their timing).
* **The world map's descriptions** (Xd23Map.descText / plain): the variable codes are substituted before the others are
  stripped - 54531 "... wrecked by \1+." (+ = the player's name).
* **The PC's gender mark**: window 0x80's element 0x5C2 (154, 268, 19 x 18) gets message 0x9C5 (male) when 0x80065098
  (the member) = 0, 0x9C6 (female) when 1, else nothing (0x80058160 -> 0x80021A18 (0x80, 0x5C2, 0, msg)).
* **xd34: the evolution against Dolphin** <!-- xd34 -->: (1) the FADE COLOUR is the other way round from xd32: 0x801A7AA4
  (0x801A7D94) takes r1 + 0x10 (= r2 - 0x59A4, 0x000000FF, BLACK) when flags bit 1 is SET, else r1 + 0x14 (= r2 - 0x59A8,
  0xFFFFFFFF, WHITE); 0x801A7854's state byte: bit 3 -> 4 / 3, else bit 0 -> 2 / 1. So 2 = from black, 5 = to white, 4 =
  from white, 3 = to black - as filmed. (2) A sequence's CAMERA ANIMATION is placed (0x801A6EA8, Colosseum's 0x801D30BC) at
  the battler's position (vtable +0x10) and rotation (+0x14), scaled by 1 when the head's flags hold 0x20000000, else by
  0x801D42C4 (handler, 1): the handler's size class (+0x50, stored by 0x801D843C from the .pkx header +0x14) -> `lfs f1`
  r2 - 0x5588 / - 0x5584 / - 0x5580 / - 0x557C / - 0x5578 / - 0x5574 for -2 / -1 / 1 / 2 / 3 / else (0.5 / 0.75 / 1.333 /
  2 / 3.25 / 1); flags 0x4000: + (box min + max) x r2 - 0x5A20 (0.5; the box from 0x801A14E8 (model, min, max, 1, 1, 0,
  0)); flags 4: at the origin. The far-side mirror: r28 = 4 when handler +0x55 != 0 and flags lack 0x80. Size classes on
  the disc: -2 x69, -1 x238, 0 x241, 1 x40, 2 x13, 3 x1 (TEDDIURSA -1, URSARING 0). Import: `src/xd/Xd34EvoCam.lua` (the
  offsets from the `lfs` words) -> colosseum_cam36.lua `evo34`; XdBattleImport now keeps `size`. (3) The scene entry
  0x80149CF0 is called from 0x80099D10 / 0x80099D38, the purification functions (0x800A55C8 in 0x800A54AC, 0x800A5C28 in
  0x800A5994), the battle's end (0x80208EF8) and 0x802334A0: a purified member evolves in the same scene. (4) The RAM of a
  Dolphin 2609b state (one LZ4 block after a 0x41-byte header; MEM1 at GXXE01 + 0xC2339F3D): the party at 0x80479230
  (0xC4 a member: species +0x00, HP +0x04, level met +0x0E, level +0x11, EXP +0x20, OT +0x38, nickname +0x4E / +0x64,
  moves +0x80 (u16 move, u8 PP, u8 -) .., stats +0x90), the first bag pocket at 0x804796C8 (u16 item, u16 count), money
  0x80479AE4 - in the xd11 state t8_end (kit evodol1 tools/st.py, poke.py).

* **xd38m: the summary's windows** <!-- xd38m -->: 0x80037194 creates window 0x5E (group 1, set 6) and 0x80037098 shows
  one page window from 0x80322AC8 { 0x5F, 0x60, 0x62, 0x63 } by 0x5E's +0x9E (the others closed: no page animation);
  0x801A7854 (2, 0.25 / 0.5 s by a flag) from black on opening, 0x80037530 (3, 0.5 s) to black on closing. 0x8010E6A4
  (el, v): v = 1 SHOWS (+4 |= 2), 0 hides (the capsule / description / header cases agree only this way). 0x5E
  (0x80035F98): digits 0x80F..0x80C 0xFFFFFFFF on the page else 0x808080FF; B 0x810 / 0x813 / 0x814 / 0x81B always;
  A 0x811 / 0x812 / 0x815 / 0x81C on page index 2 (text by the mode byte +1 of 0x804297C8: 7 SET 15419, 3..4 INFO 15075
  / SWITCH 15076 by flag bit 1; mode 3 hides it for a Shadow POKeMON or without bit 1), on page 3 DETAILS 15078 with
  +0x1C; marks 0x817..0x81A = bits 8 / 4 / 2 / 1 of 0xBB; 0x816 the ball (+0x0F -> [r13 - 0x7554] u16 part: 1 0x18F ..
  4 0x192 .. 12 0x188); 0x805 status (0x80015EA8: 0x7B = 0 -> FNT, 0x80 PAR 0x80, 0x81 BRN 0x81, 0x82 FRZ 0x82, 0x83 PSN
  0x83, 0x85 SLP 0x85; table 0x80321E48); 0x804 POKeRUS (0xB5: low nibble -> 0x84, else nonzero -> 0x1F8); 0x81D "Lv" +
  the level at + width + 3; 0x81E the nickname + the gender at +0x78 (0x9C5 / 0x9C6); 0x81F the model viewport
  (0x801132C4), turn (-0.1, 0.3, 0) (0x801123E4, r2 - 0x7C18). 0x5F / 0x60 (0x80035088, visibility 0x80034F38): 0x264 the
  SPECIES' name; 0x21D / 0x21C the type pictures (0x80117614 -> type row +0x02); 0x261 OT / 0x25F ID (five digits 13 px
  apart; 15060 "?????" when Shadow); 0x25D the item (0x3AE7) or 15386; 0x25C the memo (15073 / 15095 for species 0x85..
  0x88, 0xC4..0xC5; the nature = common 2373 "????" while 0x8013EBD0 < 3); 0x854 HP (cur in 0x37 px, "/" 15080, max),
  0x83B its bar (0xF3 >= 0.5, 0xF4 >= 0.2, 0xF5; r2 - 0x7C28 / - 0x7C30), 0x852..0x84A the stats (0x88..0x8C), 0x848 /
  0x846 EXP / next, 0x83C the EXP bar 0xF6 (ceil), 0x837 / 0x83C / 0x846..0x848 hidden when 0xC2 (Shadow), 0x849 the
  heart line 15085 + level then, 0x845 EXP 15376 / HEART GAUGE 15377, 0x83E the gauge (0x8005F604 -> 0x8005F740: GX
  quads, five segments), 0x844 / 0x843 the ability name / text. 0x62 (0x80033E9C): rows 0x204..0x200 (normal: 0x204 =
  the header row, moves in 0x203..0x200; learn mode +0x18 = the new move: five), type pictures (0x8003679C, none for
  0x164..0x175), names 0x253..0x24F (15092 "-" empty), PP 0x258..0x254 ("--" 15093 for a Shadow move), NEW part 0xF8 at
  (+7, +20) (the learn row / the +0x44 + slot flags), the frame 0x205 (0xF2 at cursor x 44, 0xF7 the held one in mode
  4), POWER 15081 / ACCURACY 15082 values ("---" 15094 when <= 1), 0x24C the text, the chart marks 0x1E8..0x1F8 (the
  case chain at 0x80034A08 -> defending type; the effectiveness code at type row +0x0C + 2 t: 0x3F o 0x35D, 0x41
  double 0x35F, 0x42 triangle 0x360, 0x43 x 0x35E; the names are part 0x359's texture). Type rows (common_rel 0x30):
  +0x00 category, +0x02 the tag part (0x6A..0x7B), +0x04 the small icon part (0x193..0x1A4), +0x08 the name id (3001..).

## Round 27 (XD-MENUS): the PC box screen's windows, the doubles boxes, the 0x7C marks, the HP easing

<!-- xd20 (r27 menus) -->
* **0x82** (group 1, 42 elements, all f = 1): swatch 0x1C6 (222, 93, 418 x 311); bar 0x1C7 (584, 49, 56 x 44; 222, 49,
  44 x 44; 288, 35, 274 x 44), ends 0x1C8 (266 / 562 mirrored, 35, 22 x 44); caps 0x1C3 (516 mirrored / 307, 42,
  31 x 32) round the field 0x1C4 (338, 42, 178 x 32); 30 x 0x325 (233 + 64 c, 79 + 64 r, 64 x 64); L 0x1CB (261, 44,
  45 x 29), R 0x1CC (548, 44); the name's element (329, 49, 196 x 18). Part 0x325 = tex 6242 (266 x 136) at (134, 2):
  that texture holds EIGHT 64 x 64 wallpaper tiles at (2 + 66 c, 2 + 66 r), 4 x 2 - the cells are the wallpaper.
* **0x84** (38 elements): swatch (296, 50, 158 x 430), corners 0x1D2 (280 / 454 mirrored, 34), top 0x1D3, sides 0x1D4,
  plates 0x1CF (282 / 375 mirrored, 42, 93 x 24), 24 x 0x1D5 (39 x 39) = six rings of four mirrored quarters at (294,
  117), (294, 201), (378, 74), (378, 158), (378, 242), (378, 326) (78 x 78 each: a negative size mirrors the piece IN
  PLACE), the bottom plate 0x1C3 / 0x1C4 / 0x1C3 (302 .. 448, 412), text 15330 at (308, 45), (346, 419) callback
  0x8007E5AC.
* **0x80** (58 elements): bottom bar 0x1C9 (0, 404, 640 x 26; 478 / 240, 427) with ends 0x1CA; swatches 0x1C6 (0, 260,
  214 x 146; 0, 74, 214 x 186 f 1); title 0x1BA (0, 32, 230 x 42) + 0x1B9 (230, 32), plate 0x1E4 ("POKeMON Storage",
  21, 43); side bar 0x1C5 (214, 74, 8 x 332); caps 0x1C3 / 0x1C4 (222 .. 575, 412); the info frame 0x1CD / 0x1D0 /
  0x1D1 (17 .. 203 x 264 .. 409); the mark pictures in two sets at (67 / 91 / 112 / 135, 386): 0x1E8 .. 0x1E5 and
  0x1E3 .. 0x1E0 over them; 0x1DC (26, 365); the summary frame 0x1CE x 4 (f 1); text elements: 15330 (277, 419), the
  name (30, 269), (30, 291), 15317 (30, 313), (154, 268), (39, 342, 142 x 12), (484, 419), (50, 364), (33 / 115, 242);
  0x2B6 (241, 420, 34 x 16: the Z button); the face backdrop 0x1D8 x 4 (0 .. 220 x 74 .. 250).
* **The doubles boxes**: 0x40 (11, 111) / 0x69 (402, 47) have 0x37's 28-element chain, 0x41 (395, 111) / 0x6A (29, 47)
  0x38's 13; the ball rows 0x43 (16 + 15 k, 172) / 0x45 (535 + 15 k, 172), callback 0x8001C1B8 as 0x42 / 0x44.
* **The 0x7C marks** (part 0x7C = a "NEW" tag picture, tex 5824): 0x8014B234(rec, i) = bit i (i < 3) of (rec byte 1
  >> 2) & 7 (the Shadow record from 0x8014AE90 of a POKeMON passing 0x8014AEB8); the mark shows while that bit is 0.
* **0xF6's red ball**: 0x80157B5C(0, 0xE, 0): r4 in 1 .. 15; with r3 = 0 two 0x801CEFB4(0, 0 / 1) must be non-zero,
  then 0x80157774, then for id 0xE 0x80157728(0). Not settled.
* **HP easing** (0x8001641C cases 0xE8 / 0xDA): the window data (r29) +0 = the HP shown when the change began, +2 =
  the change's length in frames (0 = none: the record's +0x1A at once), +4 = frames gone by; shown = +0 + (+0x1A - +0)
  x +4 / +2 (floats, truncated), at least 1 while that is 0 and the target > 0. While +2 runs the fill case 0xDA first
  draws an untextured quad (GX quads, 4 vertices) coloured by the starting HP's band - 0x80000000 / 0x64640000 /
  0x00800000 (red <= 20 % / yellow <= 50 % / green) | the window alpha - as wide as the starting HP: the lost part
  shows in the old colour under the moving fill (not ported). The EXP fill keeps its own +6 / +8 / +0xC / +0xE pulse.

## Round 26 (XD-MENUS): the HP boxes 0x37 / 0x38, the ball rows 0x42 / 0x44, the turn box 0xB5

<!-- xd20 (r26 menus) -->
Read from start.dol (kit xd24m `tools/fx.py`; the jump tables with `tools/dol.py` w()); runtime `src/xd/Xd26Hud.lua`.

* **0x8010E6A4(el, k)**: k != 0 sets the element's byte +4 bit 2, k = 0 clears it; **0x8010E678** returns that bit.
  The bit is SHOWN (round 25's notes had it the other way round for the 0x7C marks: corrected above).
* **The windows** (group 5): 0x37 at (24, 46), 28 elements: 0xD0 / 0xD1 the blink outlines 0xEE / 0xEF (tex 6076),
  0xD3 / 0xD4 the grey panel 0x8A (6, 9, 218 x 50) / strip 0x8B (6, 47, 177 x 19) (tex 5837), 0xD5 / 0xD6 the purple
  0x9D / 0x9E (5839), 0xD7 / 0xD8 the magenta 0xF0 / 0xF1 (6077), 0xD2 the face (178, 13, -42 x 42), 0xD9 the HP frame
  0x96 (18, 29, 153 x 10) + 0xDA its fill (43, 30, 126 x 8), 0xDB the EXP frame 0x97 (19, 56, 152 x 8) + 0xDC its fill
  (43, 58, 126 x 4), 0xDD .. 0xE1 the gauge segments 0x93 (139 / 109 / 79 / 49 / 19, 57, 32 x 6) + 0xE2 .. 0xE6 their
  fills (141 .. 21, 58, 28 x 4), 0xE7 the name (18, 15, 100 x 12), 0xE8 the HP numbers (31, 41, 77 x 12), 0xE9 the
  level (138, 15, 33 x 12), 0xEA the "Lv" picture 0x95 (127, 17, 14 x 9), 0xEB the status (125, 41, 45 x 12).
  0x38 at (382, 46), 13 elements: the same mirrored (w < 0) without strips / EXP / gauge, 0xF6 the picture 0x94
  (63, 41, 12 x 12: a red ball; shown only when 0x80157B5C(0, 0xE, 0) != 0 - not read, the port leaves it off).
  (0x40 / 0x41, 0x69 / 0x6A: the same rows at other places - doubles / other layouts, not drawn.)
* **0x8001760C** (visibility, every element first): byte +0x29 of the box's record: 0 -> 0xD3 / 0xD4 / 0xDB / 0xDC
  (grey + EXP) shown; != 0 -> 0xD5 / 0xD6 / 0xDD .. 0xE6 (purple + gauge) shown; byte +0x16 == 1 hides 0xD4 / 0xD6 /
  0xDB .. 0xE6 (the strip row). 0x8001641C then (jump table 0x80321E80): 0xD7 / 0xD8 / 0xF0 shown only for +0x29 == 2
  and 0xD5 / 0xD6 / 0xEF hidden then (magenta over purple).
* **Words**: 0xE7 code 0x37 + message 0x4279 at (0, 1); the gender (+0x28: 0 -> 0x9C5 ♂, 1 -> 0x9C6 ♀, else none) by
  message 0x4278 at (the name's measure (0x80107554) + 4, 0). 0xE9: (+0x2D == 0) the level (+0x17, code 0x5F, message
  0x4272) right-aligned in the element (w - measure, 1) (a Shadow POKeMON's record goes through 0x800174E0 first);
  0xEA shown, hidden when +0x2D. 0xE8 / 0xF4: the shown HP (+0x1A, or eased between +0x00 / +0x02 / +0x04 of the
  window's data) right-aligned to 24 (0x18 - measure, 1), message 0x42C2 ("/") at (0x20, 0), the maximum (+0x18)
  right-aligned to the element's width; the foe's (0xF4) only when 0x801F5228(0, 0, 0x32, 0) == 0.
* **Status** 0xEB / 0xF8: 0x80115160 with the part +0x24 at the element's size: 0x85 SLP, 0x84 PKRS, 0x83 PSN, 0x82
  FRZ, 0x81 BRN, 0x80 PAR, 0x7F / 0x7E FNT (tex 6215, 46 x 12 each; 0x1F8 a dot).
* **HP fill** 0xDA / 0xF2 (floats at r2 - 0x7E40.. : 0, 100, 20, 50, 1): hp <= 0 none; hp <= 20 x max / 100 part 0xA0
  (red), <= 50 x max / 100 0x9F (yellow), else 0x90 (green); width = trunc((hp x w + max - 1) / max) (a ceiling);
  the parts are 8 x 8 swatches stretched (the texel inset). A damage flash (window data +6) draws first: not ported.
* **EXP fill** 0xDC: part 0x92, trunc((min(+0x20, +0x1C) x w + +0x1C - 1) / +0x1C) (+0x1C the level's span, +0x20 the
  points into it). **Gauge** 0xE2 .. 0xE6: r = +0x20 / +0x1C (floats); segment k from the left: r >= 0.2 (k + 1) ->
  full, else trunc((r - 0.2 k) / 0.2 x w), part 0x91.
* **Ball rows** (callback 0x8001C1B8): 0x42 0xB1 .. 0xB6 (36 + 15 k, 39, 14 x 14), 0x44 0xC4 .. 0xC9 (515 + 15 k,
  39); slot k's byte (window data + k): 0 -> part 0x8C (a ring), 1 -> 0x8D (red ball), 2 -> 0x8E (white ball),
  3 -> 0x8F (dark), else none - drawn by 0x80114E2C. (0x42's 0xB7 .. 0xBD: the picture 0x1F9 and six 0x1FA - not this
  screen's.) 0x43 / 0x45: the doubles rows at y 172.
* **Turn** 0xB5: 0x1 the picture 0x236 (tex 6489: "Turn" + the well) at (258, 57, 124 x 32); 0x2 (339, 64, 26 x 18)
  callback 0x800178FC: the turn (0x801F7DC0(0)) as code 0x5F of message 0x4351 at x 8 (one digit) or 0 (two).
* **Measured on Dolphin xd12 c2** (the port staged to the frame's numbers): name / level / HP numbers / turn ink within
  0.5 - 1.5 px (name 42.6 .. 118.9 x 61.2 .. 72.0 vs 42.0 .. 117.3 x 61.3 .. 72.0; turn digit 348.2 x 66.6 vs 347.7 x
  66.0); the battle face is not in the cache: font 1 at 0.59 x 0.81 (names), 0.74 / 0.72 x 0.84 (level / HP), font 0
  at 0.85 x 0.9 (turn).

## Round 25 (XD-MENUS): the frames compared, the move names, the lines, the 0x7C marks' callback

<!-- xd20 (r25 menus) -->
Read from start.dol with kit xd24m `tools/fx.py`; runtime `src/xd/Xd24Msg.lua`, `src/xd/Xd24Battle.lua`.

* **The frame call** (0x80116BD4): 0x80063D2C is called with r3 = the TEXT CONTEXT (from 0x8010E820), x = 0,
  y = [r13 - 0x7A9E] - the frame is drawn in the context whose origin 0x8010BC68 set to the text origin (the context
  records at 0x803D5190 + 16 x (0 current / 1 context 7 / 2 other): x, y, then two scales used by 0x8010B7A0).
  Same numbers as round 24: the talk frame 22 .. 618 x 283 .. 431.
* **System windows 0x33 / 0x2A** (styles 2 / 6): explicit frame elements - 0x64 middle (59, 302, 522 x 126), 0x65 /
  0x66 bottom / top edges, 0x67 / 0x69 corners (27 / 581, 290 / 428, mirrored at the right), 0x68 sides; text element
  (52, 305, 535 x 121, callback 0x80116BD4). Window 0x34 (style 1) the same 36 px lower (text 52, 341, 535 x 86).
  The Dolphin SAVE / memory card frames (xd12 v3, s1; y3) are these: 27 .. 613 x 290 .. 440, text ink at 53 / 307.
* **The move names** (0x8001C868 cases 0x117 .. 0x11A): 0x80155144(0x37, the move) sets code 0x37; the element's
  text context draws message 0x4277 (0x80108464(ctx, 0x17, 0, .., 0x4277)) - the face comes from that message, not in
  the port's text tables (17015 is in none of the cached tables). Measured in Dolphin xd12 c2 (640 x 480): ink 66.8 ..
  173.5 x 380.7 .. 392.0 (EARTHQUAKE), 243.9 .. 371.2 (DRAGON DANCE), 66.8 .. 177.1 (BRICK BREAK), 243.9 .. 361.2
  (DRAGON CLAW): 0.74 of font 1's width, 1.18 of its height.
* **N 3** (0x8010E1CC): colour = the part variant's u, v, w (+0x5C / +0x5E / +0x60) x the element colour; GX line width
  6; GX_LINES, 2 vertices (x, y), (x + w, y + h). **N 8** (0x8010DFF0): the same colour / width, GX_LINESTRIP of 5:
  (x, y), (x + w, y), (x + w, y + h), (x, y + h), (x, y). Parts: 0x13E (N 8, 20 / 200 / 40), 0x157 (N 8).
* **The 0x7C marks** (0x8001CA24): hide the element (0x8010E6A4(el, 0) - round 26: (el, 1) SETS the element's bit 2
  = SHOWN, (el, 0) clears it; 0x8010E678 reads it), slot = 0 (0x10B) / 1 (0x10D) / 2 (0x10C) / 3 (0x10E); show
  (0x8010E6A4(el, 1)) only when 0x8001E294(window data, slot) == 0. 0x8001E294: slot 0 -> -1; the battle
  POKeMON (0x8020489C of +0x40) must pass 0x8014AEB8 and have 0x8014AE90; the move in the slot (0x80142E7C(mon, 0,
  0x7F, slot)) 0 or a Shadow move (0x164 .. 0x176) -> -1, else 0x8014B234(that, slot - 1) (a byte). Not settled what the
  byte is; the port keeps the marks hidden.

## Round 36 r7 (XD-CHAMBER, -- xd36c7): the hologram's render layer and the members' scale

* **Render layers** (table 0x804E1B10, 16; 0x802A9D20(i) = layer i; list head [r13 - 0x4178], 0x802AA1C4 moves one: mode 1 =
  before the reference). Layer +4 flags: 8 / 0x10 / 0x20 = clear colour / alpha / depth after the copy (0x802AA0E4), 0x40 /
  0x80 / 0x100 the same from 0x802AA098, 0x200 = render to texture (0x802A9F58(layer, tex, mode, rect): +0x19A4 = tex,
  +0x19A8 = 0 / 1 / 2 with rect at +0x19AC; tex 0 releases). 0x802A8D28 at the layer's end: flag 0x200 -> 0x802B8560 (EFB copy
  to the texture, the clears drawn as a z-always quad with the chosen updates), else 0x802B8914.
* An object's layers: bytes +0x64 .. +0x6B (0xFF = none), set by 0x800F7664(obj, count, list).
* **The hologram (0x80089670)**: tex = 0x80102404(0, 0, 0x45) (the EFB size); 0x802B7B98(2, 0, 1) puts layer 2 BEFORE layer 0;
  a layer is created ([r13 - 0x7DE0] = 9 in RAM, clears colour + alpha); layer 2 -> tex, clears 1, 1, 1. Teardown
  0x80088F8C undoes it (layer 2 back before 4). RAM (kit chamber1 cc1, hologram object 0x807E76E0): the stage copies'
  layers 00, Michael 00 09, every member (k 2 .. 6) 02 only.
* **The composite (0x8008902C, from the module's draw 0x80087C38) on layer 6**: an ortho 640 x 480 (z -30000 .. 30000) quad,
  vertices s16 xy + RGBA8 (FF FF FF, alpha = byte [[r13 - 0x75AC]] = 0xFF) + u8 st; tex map 0 = the layer-2 texture; TEV
  colour (0, 0, 0, TEXC) -> TEXC, alpha (0, RASA, TEXA, 0) -> TEXA x RASA; blend (1 BLEND, 4 SRCALPHA, 1 ONE, 5); z compare
  off, colour update on, alpha / z update off. = the members' picture ADDED over the frame.
* **The members' scale (0x80089918, every member after its attach)**: s = 0x8001EDF4(handle, species) x u16 [[r13 -
  0x75AC] + 4] (100) / 100.0 -> 0x801D1DAC (s, s, s). 0x8001EDF4: c = CLS[0x801D2240(h) = handle +0x50, the size class] (r2 -
  0x7DA8: -2 0.6, -1 0.75, 0 1, 1 1.15, 2 1.25, 3 1.4, else 1); ext = |max - min| of 0x801A14E8 (the model's per-frame
  bound box: +0x14 table, 0x18 a frame); k = 0x80234578(species) (1.0 but 6/26 0.7, 38 0.6, 68 0.78, 74/75 0.8, 87 1.2, 92
  0.8, 101 1.2, 108 1.3, 130 1.1, 133 0.8, 142 0.85, 144 0.6, 145 0.75, 146 0.6, 217/226 0.75, 249 0.85, 250 0.65, 300 0.7,
  309/310 0.75, 314 1.18, 331 0.78, 332 1.2, 342 1.25, 348 1.2, 363 0.8, 404 0.7, 407/408 0.65); s = G x 11 / (k x
  max(ext.x, ext.y) / c), G = [r13 - 0x56C8] = 2.0. RAM: TEDDIURSA 2.808, EEVEE 3.279, MAREEP 2.432, WOOPER 3.174 (the
  objects' +0x30). The size class is NOT applied to models in battle (0x801D42C4's callers: the camera and the generators).
* **The Shadow POKeMON's lift (0x800899D4, k = 2 only)**: 0x801D1E8C(h, (0, dy, 0)), dy by species: 12 -8, 15 -5.5, 21 -2,
  22 -9, 49 -9, 70 -2, 71 -6.5, 131 -6.5, 165 -2, 166 -10, 330 -6.5, 331 -20, 349 -6.5 (else 0).

## Round 36 r3 (XD-CHAMBER, -- xd36c3): the hologram module's code (start.dol 0x80086A54 .. 0x8008A100)

Found by the file ids in the code (`lis rX, 0x18E4` = r_hole_rl ...): the hologram is start.dol's own module (no REL).
* **Setup 0x80088608**: v = 0x8028D4E4(set): 3 when the set is ready (0x8028D7F4); else S = BASE[n] + the ring's links
  (the TEMPO sum before the facing multiplier, same tables as 0x8028DDBC): S = 0 -> 0, S = 0x60 -> 2, else 1. Per v: the
  stage model twice (file | 0x1000, the second one `addis` by n), camera file | 0x1800 through 0x801971C8 (frame 0,
  looped), lights from the archive (| 0x400, 0x80089768), a sound-row id at +0x370 (0x8E4 .. 0x8E7) and one battle
  sequence event looped at the origin (0x801D2938 + 0x801D0298(h, ev, 4, 0)): v0 hologram_menu_a (r_hole_A,
  cam_r_hole_A_loop, event 0xF0 only with a Shadow POKeMON), v1 _b (0xF3), v2 _c (0xEF), v3 _d (r_hole_rl, 0xEF). The
  Dolphin states with heart 1000 (ch_b / ch_c / f0 .. f3, cc1, cb2 ..) therefore show r_hole_B, not r_hole_rl.
* **Members** 0x80089B64(k): the .pkx (0x801D28F8 / 0x801D21C0), clip 0x87 or 0x25 by 0x8013FDA4(mon, 0x3E), the
  Shadow mode 0x801D24AC(h, 0x80112338(mon)) -> 0x801D6FAC (the .pkx's mode record +0x9C + 0xD0 x mode), anim flags
  +0x60 bits 0 / 1. Each is attached (0x800F8110 flags 7) to the stage copy's node 0x800FC918(copy, J), J = common_rel
  byte +6 at the id from 0x803C7A7C[v][n][k] (k 0 the Shadow POKeMON, k >= 1 the ring member on pad k after the facing
  byte +0x3D4). Node scale not read (the port draws the .pkx at its own size x 3, by eye).
* **Link colours**: 0x8008850C(a, b) = 0x8032E548[0x8028C5A8(a, b)] (the best of the 2 x 2 type pairs: x0 / x0.5 -> 0,
  x1 -> 1, x2 -> 2): 0x2800FFFF, 0x28AAFFFF, 0xC8F0FFFF; a missing partner 0x000000FF. Written to the copy's colour slot
  J - 1 (copy + 0x5E0, 0x34 each; 0x800EEEE0 = RGBA at +0xC, 0x800EF090 flag 1); J from 0x803C7C0C: the Shadow POKeMON's
  link to the faced member = slot n + 1, member i -> i + 1 = slot n + 1 - pad(i). In the model each group has one arc
  part (64 x 64 additive, grey 0x33 material) of exactly (n + 1) quads (12 / 18 / 24 / 30 corners).
* **(r4) The attach walk**: 0x800FC918(obj, J) (J + 1 when obj word 0 bit 0x20000) = 0x800FF7E8(root, J): a depth-first
  walk 0x80252E40 with the callback 0x80101044 counting from 0 (the root) and keeping the J-th joint. The tables decode to
  J = n + 1 + p (ring pad p) and 2n + 2 (the Shadow POKeMON) for every variant; in the stages these are the group's four
  pads at radius 45 and the middle node at y 20 (scale 1). The colour slots' quads (the arc parts) sit round the middle
  column (the glow above the Shadow POKeMON), not along the ring.
* **(r4) The loop cameras**: CObj aspect +0x34 = 1.18. cam_r_hole_A / B / C_loop's eye has a path track (type 4, value 1.0)
  on a cardinal spline (+0x190: type 3, 3 points, tension 0.5, CVs +0x120 .. +0x158: (0, 101.26, 57.69) (0, 118, 69)
  (0, 96, 111) (0, 57.26, 141.69) (0, 40.52, 130.38)); cam_r_hole_rl_loop has none.
* **Michael**: rinto_0000 (file 0x16C9 | 0x400, 0x80120970) at the stage's middle, clip 3 at speed 0.5, hidden by the
  ceremony 0.3 s after its camera starts.
* **The ceremony 0x80087EEC**: SE 0x5A3; waits for the stage copy's state 2; song row 0x5A8, SE 0x5A7; camera
  0x18E2 | 0x1800 (cam_r_hole_rl_rl_start) from frame 0, not looped; stage clip 3 once; 0x8001FE18(0.3 s) -> Michael
  off; 0x8001FE18(6.0 s) -> 0x80233898(shadow, ..) (the purification sequence) -> the line. 378 frames from the camera
  to the sequence (Dolphin: +376 after the A).
* **The menu loop 0x80089D90** (state +0x27C, jump table 0x803C7DB4): 0x80088198 reads the pad (L / R: +0x33C = SET
  +8 / +1 mod 9 with SE 0x45F; A: SE 0x45A -> state 3; B: SE 0x45B -> state 6).
* NOT READ: the GS draw path of the hologram look (the members' translucent glow) - no GX call in the module; the
  camera file's reading in the port frames higher / farther than Dolphin (the port keeps r1's fit).

## Round 36 (XD-CHAMBER, -- xd36c): the Purify Chamber's record in RAM, its files, the ceremony

* **The save root and its sections**: 0x801CEFB4 (root, k) returns section k of the save block; root 0 = 0x801CF334 =
  [r13 - 0x4728] (0x804790C0 in the evodol1 states). Jump table 0x8040C4F8: k 1 = +0xA0 (the player: the party at
  +0xD0 = 0x80479230), k 0xF = +0xE380 (0x801CF1FC: the SHADOW RECORDS, 0x80 of 0x48 bytes, 0x8014BDA4: byte 0 bits
  5-7 the state - 3 snagged, 4 purified -, +0x1A u16 the species, +0x24 u32 the GAUGE (0x8014B29C; 0 = the heart is
  open)), k 0x15 = +0x1D690 (0x801CF138: the PURIFY CHAMBER, 0x80496750), k 0x16 = +0x10E80.
* **The chamber's record** (0x8028C534 -> 0x8028D11C walks it): 9 SETS of 0x3D8 bytes; per SET four 0xC4-byte POKeMON
  records at +0 / +0xC4 / +0x188 / +0x24C (the ring, the party record's layout: species +0x00, level +0x11, nickname
  +0x4E / +0x64, +0xBA u16 the Shadow record's id, an empty slot has +0x10 = 2) and the Shadow POKeMON at +0x310; +0x3D4
  the facing byte (xd27s). Poked in Dolphin (kit chamber1 tools/chpoke.py): a Shadow TEDDIURSA with +0xBA = 1 and Shadow
  record 1 at state 3 / gauge 0 shows PURIFY ready.
* **Opening the chamber without its script**: native 38.39 = 0x80125BC4 (0x3A6) -> 0x80127614 on the floor manager
  [r13 - 0x4CD0] (0x8080D300): +0x08 = 4, +0x10 = the floor, +0x14 = 1 (then 0x80125D58 waits for +0x14 = 0). Poking
  those three in a state opens the real chamber on the next frame.
* **The files**: relivehall_menu.fsys = its messages (0x0A), font (0x0C), `relive_csr` (the EDIT screen's backdrop) +
  `cam_relive_csr`, uv_rlv_bg_01 / num_00 / psc_catch_cursor / hikari_00 / csr_00 (already in xd_ui21 by id: 6105 /
  6106 / 6354 / 6158 / 6157 / 6150); hologram_menu_d.fsys = `r_hole_rl` (the hologram stage: pad groups for 1 .. 4 ring
  members - one pad at radius 45, two opposite, three at 120 degrees, four at 90 - each group with its middle column,
  the top joint at y 16.7; 17 clips: 3 a 119-frame loop, 4 the 249-frame tunnel, 5 the 119-frame swirl, 6 .. 17 the
  groups' middles rising) and its cameras `cam_r_hole_rl_loop` / `_start` (20) / `_rl_start` (240: up and into the
  tunnel) / `_rl_loop` (fov 25); hologram_menu_a / _b / _c (r_hole_A .. C) are the other holograms (not the chamber's).
  Window 0x67 = the SET ARRANGEMENT (48 elements), 0x71 = the SET box (SET / TEMPO / PURIFY), 0x72 = the nine digits and
  bars.
* **The ceremony's pieces**: battle-sequence events (0x8040DDC0 -> rows 0x804100F0) 0x4D = wzx_relive_main (row 1009),
  0xF0 / 0xF3 / 0xEF = wzx_relive_01 / 02 / 03 (particles only: banks x540 .. x542), 0x13B = relive_main_pigeon; line
  50503 is in hologram_menu's copy of M3_shrine_1F_rl's table; songs stm_bgm_relivehall, stm_bgm_relive_ceremony,
  stm_me_me_relive. The chamber module's own code (which camera when, the stage's turn) is NOT read: the timeline and the
  overview's camera are measured from Dolphin (PLAN "Round 36").

## Round 27 (XD-STORY, -- xd27s): the chamber's TEMPO completed - the facing link, FLOW

* **A link's level** (0x8028DDBC): the best over the 2 x 2 type pairs of the effectiveness code (0x80117A2C) found in
  r13 - 0x7788 = { 0x43 x0, 0x42 x0.5, 0x3F x1, 0x41 x2 } at index k -> level max(k - 1, 0) (x0 / x0.5 -> 0, x1 -> 1,
  x2 -> 2); a pair of type 0 with type 0 counts level 2. Level 1 adds 0x8041A7D8[n], level 2 0x8041A7C4[n].
* **TEMPO** = floor((BASE[n] + the links) x MULT[level of the Shadow POKeMON against the POKeMON it FACES]) - the set's
  byte +0x3D4 names it (ROTATE); MULT at 0x802FAD00 = { 1.0, 1.5, 2.0 }; nobody faced -> x 0 (r2 - 0x4730 = 0.0).
* **FLOW** (0x8028E1E8): on when no type repeats among the set's POKeMON and the Shadow one (0x8028DA0C) and TEMPO is
  0xC0 = 192 (the BEST CIRCLE: (48 + 4 x 12) x 2.0); 0x8028E248 then adds 0x8041A7EC[k] = 0 0 1 5 10 15 25 35 50 100
  (k from 0x8028D1AC: RECONSTRUCTED as the count of flowing sets).
* **The ceremony's files** (no code read): wzx_relive_main (+ _pigeon), relive_01 .. 03, M5_relive_in_01 / out_01, the
  songs stm_bgm_relive_ceremony / stm_me_me_relive; hologram_menu_a .. d (r_hole_* models + cameras). The chamber screen
  and the scene now belong to XD PURIFY-CHAMBER (xd36c).

## Round 26 (XD-STORY): the Purify Chamber's step rule, purification

* **Who lowers a heart** (every caller of the heart action 0x8013ED18): action 0 the battle's send-out (0x80226148),
  action 1 the field step callback (0x801ED174: a Shadow PARTY member's own step count, every 0x100 steps), action 2
  the battle's CALL (0x8020F0D4), action 4 an item (0x800A5180: the scents / colognes, item kind 6). The Purify
  Chamber does not go through it: it writes the gauge directly (0x8013EF0C).
* **The Purify Chamber's step** (0x8028D11C, nine sets of 0x3D8 bytes: four POKeMON at +0 / +0xC4 / +0x188 / +0x24C,
  the Shadow one at +0x310): per set 0x8028D8B8 - the Shadow POKeMON's own step count (0x8014C010 / 0x8014C04C) grows by
  the steps; at common_rel's chamber row +0x02 (r13 - 0x75AC, slot 0x804E8874: **160**) the heart goes down by the set's
  TEMPO and the count by 160; species 249 and a 0x8014C358 state are skipped; once a set's Shadow POKeMON is open
  (0x8014AE34) the later sets wait (r5 = 0 for them).
* **TEMPO 0x8028DDBC**: n = the POKeMON round it (1..4); BASE[n] at 0x8041A7B0 = 0, 5, 14, 27, 48; round the ring each
  POKeMON against the next by their types (0x80145CB0 on both of each one's two types) adding 0x8041A7C4 = 0, 6, 6, 6, 12
  (super effective) or 0x8041A7D8 = 0, 2, 2, 2, 4 (neutral); 0x8028E248 adds 0x8041A7EC[k] = 0, 0, 1, 5, 10 .. when the
  set's FLOW is on (0x8028E1E8: the Shadow POKeMON's DIRECTION against its neighbour, ROTATE in the menu - not ported).
* **The chamber's lines** (relivehall_menu): 53553 "There is another POKeMON that is ready to open its heart! Would you
  like to switch SETS?", 53597 "...there must be at least one regular POKeMON on the SET to perform a purification
  ceremony", 53598 "will be transferred to the PC Storage System"; the ceremony itself is the hologram module (not read).
* **After a purification** the evolution check 0x8014A978 runs (callers in 0x800A54AC / 0x800A5994 / 0x8015F438): the
  released EXP's level-ups can evolve the POKeMON (Xd25Evo.queuePurified).

## Round 25 (XD-STORY): evolution (cacheVersion 26)

* **The species row's evolutions**: +0xA6, five 6-byte entries { u8 method, u8 -, u16 parameter, u16 target } (read by
  0x8014A554 through 0x80145C18 / 0x80145BE4 / 0x80145BB0); the level-up moves follow at +0xC4 (round 10). USA disc:
  172 species with entries; TEDDIURSA 4 / 30 -> 217, PINECO 4 / 31 -> 205, SEEL 4 / 34 -> 87, MEOWTH 4 / 28 -> 53; EEVEE
  7 / 96 / 97 / 95 (stones) and **16 / 516 -> ESPEON, 16 / 517 -> UMBREON**.
* **The rule 0x8014A554** (mode 0 of 0x8014A978; mode 1 = an item 0x8014A4A0; hold effect 0x26 stops all), the LAST
  entry that passes is kept: 1 friendship (0x801469B8) >= 220; 2 / 3 friendship and 0x8014A380 == 1 / 0 - which always
  returns 2: never; 4 level (0x80146FA4) >= p; 8 / 9 / 10 level >= p and Attack (0x80146CE8) > / = / < Defense
  (0x80146CB8); 11 / 12 level >= p and 0x8014A34C < 5 / >= 5; 14 level >= p and a free slot (0x8014A2E8) -> the SECOND
  output; 15 beauty (0x801467C8) >= p; **16 friendship >= 220 and the player's bag (0x801FCD1C (.., 0x44)) holds item p**
  (0x8014CB78) - XD's key-item evolutions (the SUN / MOON SHARD).
* **After a battle (0x80208DAC)**: the player's side won (0x801F2434 == 1), the battle kind's **+0x08** byte is set
  (0x801F7374 -> 0x801EF904; kinds 1, 2, 3, 4, 5, 8, 9, 12, 16 on the USA disc), the side is the player's (0x801F9C1C);
  each of six slots: a POKeMON (0x80140CD0), NOT a Shadow POKeMON (0x8013EFEC), its battle copy gained a level
  (0x80148E6C) -> 0x8014A978 (mode 0) -> 0x80149CF0 -> the scene.
* **The scene 0x80235B4C** (driver 0x80235EA0): Colosseum's 0x80260910 with XD's ids - message **50201** (0x32 the
  name), 0x23A = 570 frames, sound **0x3D0**, then **0x3D1** 30 frames (0x1E) after 0x3D0 ends; from frame 0x78 = 120 with
  0x3D1 playing, B (0x80235A50) stops it: 0x3D1 fades (0x801834DC (0x3D1, 0x32)), **50203**; else **50202** (0x32 the old
  name, 0x4E the new species, 0x5D = fanfare **0x3CF**). The waiting moves (0x80235628): **50026** + YES / NO, **50029**
  (forgot) / **50030** (learned), **50027** (stop trying?), **50028** (did not learn).

## Round 24 (XD-MENUS): the message renderer, the kind-2 shapes, the kind-3 backdrops, the battle windows 0x3A / 0x39

Read from start.dol (kit xd24m tools/fx.py = a function printer, k2use.lua, g5.lua, typesnd.lua; runtime
`src/xd/Xd24Msg.lua`, `src/xd/Xd24Battle.lua`). XD's message system is Colosseum's (FORMATS of Colosseum "The field
message box"), with a FRAME where Colosseum draws a shade:

* **The system windows** (0x80117494 (style, message, ...) -> 0x8010EEAC (window, ..., 3 varargs: message, flag,
  voice)): the style table 0x801175A4 (jump table 0x803FC070): 0 0x52, 1 0x34, 2 0x33, 3 0x52, 4 0x53, 5 0x14,
  6 0x2A, 7 0xB6, 9 0x29. A talk (35.73 mode 1: 0x802A3258 -> 0x801172CC) = style 3 = **window 0x52**; the battle
  line = **window 0x53**. Their one element (0x52: el 0x51 at 53, 303, 535 x 121; 0x53: el 0x53 at 53, 378,
  535 x 64; 0x34 / 0x33 / 0x2A use the 0x16BF frame parts as elements) has the callback **0x80116BD4**: the text
  origin = (window + element x, window + element y + h - 4 - H) with H = the element's h, or for 0x53 the WHOLE
  message's measured height (window +0xA8 +0x0E, set once at the window's state 0 by 0x80107554); then for 0x14 /
  0x52 / 0x53 the shape **0x80063D2C** (= kind-2 N 5) at the origin + (0, s16 [r13 - 0x7A9E] = -2), w x H
  (0x52: the element's 535 x 121; 0x53: the measured text), alpha = the window's byte +0x93; then (window state 2)
  0x801088AC starts the text in the window's text context (0x8010E820).
* **N 5, 0x80063D2C** (x, y, w, h, alpha): parts 0xB3 (corner, 32 x 8 UV), 0xB2 (top / bottom), 0xB1 (sides),
  0xB0 (middle), texture 0x178B: cw, ch = 0xB3's size; x0 = x - cw / 2 - 15, x1 = x + w - cw / 2 + 15, y0 = y -
  ch / 2 - 10, y1 = y + h - ch / 2 + 10 (signed halving); corners at (x0, y0) flip 0, (x1, y0) flip 1, (x0, y1)
  flip 2, (x1, y1) flip 3; 0xB2 at (x0 + cw, y0) and (x0 + cw, y1) flip 2, x1 - x0 - cw wide; 0xB1 at (x0, y0 + ch)
  and (x1, y0 + ch) flip 1, y1 - y0 - ch tall; 0xB0 between. Each piece goes through 0x80115160 (x + part dx,
  y + part dy, w (negated by flip bit 1), h (negated by flip bit 2), colour 0xFFFFFF00 | alpha, the part chain):
  the element draw 0x8010D9EC (texel inset, mirroring). Battle line, 2 lines: the frame 22 .. 53 + w + 31 x
  366 .. 450 - the Dolphin frame (kit xd11 s7_p002: x 23, y 366, 83 tall, text at 382) to a pixel.
* **N 4, 0x80063FBC**: the same with the window frame's parts (0x16BF): corners 0x69 (top, flips 0 / 1) and
  0x67 (bottom, flips 0 / 1), 0x66 top edge, 0x65 bottom edge, 0x68 sides (flip 1 at the right), 0x64 middle;
  margins 10 / 10. **N 1, 0x800656A4**: a quad (x - 10, y - 10) .. (x + w + 10, y + h + 10) in 0x000000C0 (GX
  triangle strip) and the same rectangle's outline in white (line strip, width 6 = one pixel). **N 2,
  0x8010DE70**: a quad x, y, w, h coloured by the element's +0x5C / +0x5E / +0x60 (the part variant's u, v, w as
  R, G, B) x the element's colour. **N 0, 0x8010DBE4**: a triangle (x, y), (x + u, y + v), (x + w, y + h). N 3
  (0x8010E1CC: a two-vertex line) and N 8 (0x8010DFF0: a five-vertex line strip, width 6) not ported. Users:
  part 0x60 (N 1) windows 0xD / 0xE / 0x18 .. 0x20 / 0x24 / 0x25 / 0xC4 / 0xD7 / 0x10A / 0x111; 0x1 (N 4) 0x13 /
  0x55; 0xB9 (N 5) 0x56; 0x3A9 (N 2) 0x112 (a full-screen black quad).
* **Kind-3 parts** (ttype 0x30) name a 0x30 picture set by its fsys file id (the part variant's texture word):
  0x3F2 = 8710 uv_hanyou_bg_00 (SAVE 0x64, 0x68, 0xDB), 0x340 = 8125 pda_add_func_00, 0x382 = 8276 pda_switch_00
  (P*DA 0x6B / 0x107); others: 0x11C 0x4E, 0x342 0x11, 0x2FA 0xDC, 0x31A 0xF8 .. 0xFB, 0x321 / 0x322 / 0x323 0xFD /
  0xFF, 0x380 / 0x381 0x104 / 0x105 / 0x119, 0x3A4 .. 0x3A6 0xB0 / 0xB2 .. 0xB4 / 0x110 (all 640 x 480).
* **The text slot renderer 0x801092B0** (per frame; slots of 0x6C at [r13 - 0x7AD8] + 0x1C): TYPING first -
  (frames gone by, 0x8000E8CC) x (1, or [r13 - 0x7AD4] = 3 while the window pad's held bits 0x30 are down)
  characters; a press (the pressed bits 0x30, arg r5 -> slot +0x45) only answers a wait. Control codes
  0xFFFF + byte: the table **0x80404710** (set by 0x80109000 from 0x8005C4C4; 8-byte rows: flags, handler; flag
  0x10 = runs while typing, 0x08 = while drawing, 0x20 = counts as a character, (>> 6) & 3 = 1 a string /
  2 a message id the handler returns, pushed on the slot's string stack (depth 3)). 0x00 new line (0x80154E60:
  pen x = origin, pen y += scale x (cell height +0x23 + spacing +0x42); +0x42 = 11 for font 0 (15 in the Japanese
  game), 6 for fonts 1 / 3: 0x80108264 / 0x80107714); 0x02 END and 0x03 NEXT BOX (0x80154DDC / 0x80154B90): wait
  unless the slot is automatic (+0x44 bit 2) or the press came; 0x03 while waiting sets +0x46 (the arrow); on the
  press the page restarts at that point (+0x2C = the position: the box is cleared) and sound 0x11 plays
  (0x80185154; not when automatic); while drawing 0x03 returns the pen to the origin. Then DRAWING from the page
  start (0x8010A144): a space advances (cell width >> 1) x scale, a glyph its width byte x scale, a missing glyph
  cell width x scale + 2; 0x300C / 0x300D (Japanese brackets) indent the following lines by a cell. No wrap, no
  clip.
* **The arrow** (+0x46): part **0xBA** (0x80063D24) drawn by 0x80114E2C at (trunc(pen x + 2), trunc(pen y + 8) +
  trunc(4 cos(pi c / 25))), c = a frame counter mod 50 ([r13 - 0x4E0C]); a second mark (+0x47) part **0x3DF**
  (0x80063D1C) at (pen x + 2, pen y + the same bob).
* **The typing voice**: the slot's +0x03 = the window's 3rd argument (a talk: the speaker character row's byte 0
  >> 5 & 7, 0x80296D74); while characters were typed this frame the row of common_rel's table (slot 0x804E88BC,
  count 0x804E88B8: rows u16 key, u16 sound: 0 none, 1 0x2C, 2 0x2D, 3 0x2E, 4 0x2F, 5 0x30) starts (0x80185154) and
  stops when typing stops (0x8018509C).
* **The measure 0x80107554** (message id -> w << 16 | h): a fresh slot walks the message as drawn; a 0x03 / 0x6D /
  0x6E adds a cell width (the arrow's room) before its handler (0x03 also returns the pen to the origin: pages
  overlap); w = the widest pen x - 1, h = the lowest pen y + cell height x scale + 1 (one line 23, two 56).
* **Open / close** (window state machine 0x80116DF8): 0x52 opens with 0x24 (10-frame fade in) and closes with
  0x17B (7-frame fade out); every other style but 0x2A with 0x28 (2-frame fade in) / 0x2C (5-frame fade out).
* **The battle command window 0x3A** (group 5, sound set 6): frame parts 0xC8 / 0xC9 / 0xCA / 0xCB (texture
  0x17BE) round 48 .. 390 x 377 .. 425 (outer 16 .. 422 x 365 .. 437); the tab 0xC4 / 0xC5 (16 .. 405, 323, 36
  tall) with the text element 0x137 (48, 334; callback 0x8001CAC8 case 0x137: message 0x42C3 with code 0x36 = the
  POKeMON's name, drawn by 0x80108464 (ctx, 0, -2, ...)); the capsules 0x12B / 0x12D / 0x12F / 0x131 (part 0xC3,
  N 7; callback 0x8001CAC8 cases: hidden (flag 2, 0x8010E6A4) unless the window's cursor (0x8010EC8C = +0x9E +
  +0x9C) is 0 / 1 / 2 / 3); cursor rows 0x12C / 0x12E / 0x130 / 0x132 (part 0xC2) at (44 / 221, 379 / 407); labels
  0x133 FIGHT (63, 378), 0x135 ITEM (240, 378), 0x134 POKeMON (63, 406), 0x136 CALL (240, 406). Dolphin (kit
  xd12 c1): the label, cursor, capsule and tab places match the frame by eye (2 - 3 px measuring error).
* **The move window 0x39**: the same pieces widened by a right panel (0xC8 at 414 .. 592, joints 0xC6 / 0xC7 at
  390, corners at 592 mirrored); capsules 0x10F / 0x111 / 0x113 / 0x115 (callback 0x8001C868), cursor rows 0x110 /
  0x112 / 0x114 / 0x116; move name elements 0x117 (63, 378), 0x119 (240, 378), 0x118 (63, 406), 0x11A (240, 406)
  (filled by code); 0x11B "PP" 20468 at (409, 378) 190 wide (callback 0x8001C530: the value right-aligned), 0x11C
  "Move Type" 20469 (409, 406), 0x11E the type picture (526, 406, 72 x 18; 0x8001C758), the tab 0x11D (as 0x137),
  four 0x7C marks (37 x 13) at (67 / 244, 359 / 431) (callback 0x8001CA24, not read). Window 0xEC is the summary's
  panel (round 21), not the level-up box; the level-up box / stat window and the evolution scene stay unread.

## Round 22 (XD-MENUS): the OPTIONS screen, the kind-2 capsules

Read from start.dol (kit xd22m tools/findwin22.lua, tmp/dall.txt; runtime `src/xd/Xd22Options.lua`, `Xd21Win.lua`):

* **OPTIONS = element window 0x117** (group 6, sound set 1, open 0x24 / close 0x17B): backdrop part 0x3E4 (two
  halves, the lower mirrored), the header strip 0x3E8 (y 31, title text 17487 at 82, 38), the row area 0x3EA
  (y 84 h 235), three row bands 0x3E9 (y 107 / 173 / 239, h 56, cursor rows), the value outlines 0x3E7
  (Stereo 321 / Mono 449 at y 123, On / Off at y 189, 121 x 24 = uv_ttl_select's pill), the EXIT button 0x11E
  (437, 251) + its outline 0x121, the help box (the 9-slice 0x64..0x69 at 59..581 x 338..440) and its text
  element 0x68 (90, 363, 460 x 59), the labels 17488 Sound / 17489 Stereo / 17490 Mono / 17491 Rumble Feature /
  17492 On / 17493 Off / 17494 EXIT. The European window 0x11E adds a LANGUAGE row: a value box 0x3F9 (369, 95,
  151 x 24) between arrows 0x3FA (341 / 532 mirrored, 16 x 19).
* **The rows' callback 0x800A711C** (element - 0x56 through the jump table 0x803D07CC): bands' alpha = the
  float array 0x8043D324 [row]; 0x5B / 0x5C shown by the sound mode (0x80185378 != 0 = stereo); 0x5D / 0x5E by
  the rumble value (0x80157D74 (0, 9): 1 = OFF); 0x5F on row 2; the cursor row's outline gets 0x800A338C
  (colour white, alpha 255 - 128 sin(3.14 t / 30) for t < 30 of the 60-frame counter [r13 - 0x53C0], else
  255); 0x68 = help text 0x803D07C0 [row] = 17127 / 17128 / 17129, colour byte +0x93.
* **The band fade 0x80052CBC** (per frame, dt = 0x8000E910): the cursor's row + 255 dt / 0.1, the others
  - 255 dt / 0.2, clamped 0..255; 0x80052D94 starts row 0 at 255.
* **Input 0x800A6E30**: row 0 bit 0x04 (left) = stereo (0x801853C4 (1)), 0x08 (right) = mono; row 1 left =
  rumble ON (0x80157C18 (0, 9, 0)) and, when it was off, one rumble 0x80103FBC (1, 0, 0xFF, 0x1E); right = OFF;
  each with the window's cursor sound 0x8010FCA0 (win, 1). A wobble value 0x8043D308 = 0.2094 x sin(2 pi x 3
  x t) while the rumble is on (0x800A70C8) - its reader not found.
* **The loop 0x800A73B0**: B (window result < 0) restores the sound mode and rumble it opened with; EXIT
  (row 2) asks 17495 (0x80117468 (1, 0x4457, 1, 1)) with the YES / NO window at 60, 220 (0x80065180 (0, 0x3C,
  0xDC, 1)) ONLY when the rumble value changed, then writes the card (0x801CE5AC).
* **Kind-2 picture parts**: 0x80115E68 copies the part's first variant +0x08 (u32 0x0001000N) into the
  element (+0x08, flag +0x05 |= 2); the draw 0x8010DBAC switches on N (table 0x803D5240: 0 a colour quad,
  1 0x800656A4, 4 0x80063FBC, 5 0x80063D2C, 6 / 7 capsules, 2 / 3 / 8 others). N 6 (part 0xBD, 0x317) / 7
  (0xC3, 0x318): 0x800643D8 = a 3-SLICE CAPSULE - the cap part (0xBB / 0xBF; 0x1F6 when +0x48 is set) at
  the element's x, y at the cap's own w / h, the middle (0xBC / 0xC0) stretched to w - 2 caps, the cap
  again mirrored; colour white x the element alpha; for the TOP window (0x8006439C: part 0xBD / 0xC3 and the
  window is 0x801158F0's) the alpha pulses 0x80064664: 128 + 127 (1 + cos(2 pi t / 0.5)) / 2. N per part
  (US): 0x2 0, 0x60 1, 0x28 / 0x3A9 2, 0x1 4, 0xB9 5, 0xBD / 0x317 6, 0xC3 / 0x318 7, 0x13E / 0x157 8 -
  cacheVersion 22 keeps it (`n2`).
* **The battle message box** (MEASURED, not read: kit xd11 dolphin/shots/s7_p002): x 23, y 366, h 83, as
  wide as its longest line + 29 + 29; text left 52, line tops 382 / 414 (32 apart), 2 lines; "METAGROSS
  used" 191 units wide.

## Round 21 (XD-MENUS): the window system - animations, picture parts, element groups, cursors

Read from start.dol (kit xd21m tools/anim21.py, parts21.py, winanim21.py, win21.lua; import piece
`src/xd/Xd21MenuImport.lua`, runtime `src/xd/Xd21Win.lua`, cacheVersion 21).

* **Element groups.** A window row's +0x00 byte (>> 5) & 7 picks its ELEMENT TABLE (0x8007CB7C): 0 =
  0x803CD2F0, 1 = 0x803123B0 (round 20's table: START, party, YES / NO, SAVE, PC, ...), 2 = 0x80322CE8,
  3 = 0x803CE7B0, 4 = 0x803C25E0 (the P*DA: 0x6B .. 0x6F, 0x107), 5 = 0x803C8198 (the battle command
  window 0x3A), 6 = 0x803CD508. All seven are in start.dol (filled, not REL-loaded).
* **Element row** (0x1C) completed: +0x00 byte 0x80 = a CURSOR ROW, 0x40 = the window's last, low nibble ->
  instance +0x74, (>> 4) & 3 -> +0x75; +0x01 (>> 6) & 3 -> +0x76 (a draw mode); +0x02 the element's ALPHA
  (instance colour = white with this alpha x the part's +0x05 / 255, 0x80115D20); +0x04 part, +0x06..+0x0C
  x y w h, +0x0E the CURSOR's picture part (cursor rows), +0x12 text, +0x14 callback, +0x18 next.
* **Picture parts** (0x803001A8, 0x48 rows, count [r13 - 0x7FC8] = 1019): +0x00 u16 = flags (high 4) |
  the part's own ANIMATION id (low 12; started when an element takes the part, 0x80115D68); byte +0x00
  (>> 4) & 3 = the kind: 1 = a GTX texture (+0x58 = it), 2 = a non-texture piece (the 0xC3 / 0xBD capsules:
  +0x08 = 0x00010007 / 0x00010006), 3 = a 0x30 picture set (the full-screen backdrops 0x3F2
  uv_hanyou_bg_00, the P*DA's pda_add_func_00 / pda_switch_00); (>> 6) & 1 = sized by the window
  (0x801164D0); bit 0x80 = the last of a cursor chain; +0x03 / +0x04 s8 = a cursor part's offset from its
  row; +0x05 the alpha; +0x08 five 12-byte language variants (0x8005C070: the US game = the first) of
  { u16 u, v, w, h; u32 texture = file id << 16 | file type << 8 } (127 texture ids in all); +0x44 the next
  part of a cursor chain.
* **Textures by id.** A part's file id is an fsys entry's u16 id (any archive; the US one wins). Five are
  RESIDENT in start.dol (0x80110900: lis / addi r3 = the GTX, bl 0x80102BCC, lis r5 = the id, bl
  0x80105BC0): 0x16BF = the 9-slice WINDOW FRAME (0x803D5280, 78 x 34 C4; parts 0x64 .. 0x69), 0x16C1 =
  the CURSORS (0x803FA760, 122 x 38 C8; parts 0xC1 / 0xC2 / 0x7D ...), 0x21F4 (0x803FBDE0, 18 x 20 C4),
  0x2159 / 0x215A (608 x 448 / 608 x 48 direct I4, not drawn by windows).
* **Animations** (0x802FEA20, 12-byte rows, count [r13 - 0x7FD0] = 502; an id = the first row's index):
  +0x00 flags, +0x01 op, +0x02 s16 count, +0x04 / +0x08 s32 a / b. The runner 0x8010C6C4 (one call per
  game frame, r29 = frames gone by capped at 2): the tweens first - position (+0x08 mode 1 = i / n, 2 =
  (i * i / n) / n, 3 = sqrt(i) / sqrt(n) (0x800E6F5C -> fdlibm sqrt), fctiwz-truncated), colour (4 bytes,
  linear), scale (floats, linear) - then, unless the WAIT counter (+0x06) is running (it eats the frame),
  commands until op 0. Ops (jump table 0x803D5210): 0 end; 1 wait n; 2 the object's flag bit 1 = (a != 0);
  3 move: target (a, b), or the place + (a, b) with flag 0x80, flag 0x08 / 0x10 keep x / y, the ease
  (flag >> 5) & 3: 0 / 3 linear, 1 (t)^2, 2 sqrt t; 9 move HOME (window: row +0x08 / +0x0A; element: its
  x / y); 4 / 5 nothing; 6 scale to a / 100, b / 100; 7 colour to a (RGBA); 8 picture part a; 10 loop to
  row a, count n times (flag 0x80 = for ever); 11 the +0x3A flag. A count of 0 sets the end value at once.
  A window's animator is at instance +0x2C (its place +0x8C, colour +0x90 multiplies every element), an
  element's at +0x0C (place +0x50, scale +0x68 / +0x6C, colour +0x64, texture +0x58, UV +0x5C..).
* **Open / close animations** are started by code: bl 0x8010D0E4 (window, id) with li r4 = the id in the
  window's callbacks (kit winanim21.py lists all 60): START 0x57 / 0x58 / 0x70 / 0x4C = 1 (x 600 -> 0 in
  20 frames, sqrt) / 7 (home -> 600 in 20); YES / NO 0x35 / 0x55 / 0x56 = 0x24 (fade in 10) / 0x17B (fade
  out 7); SAVE 0x64 = 0x17F (x -320 -> 0 in 15, sqrt) / 0x185 (out in 15), from the save code 0x80038034;
  the P*DA 0x6B / 0x6D..0x6F / 0x107 = 0x132 (fade in 20) / 0x136 (fade out 20); 0xEC = 0x1EE / 0x1E6
  (in from the right to x 305 / from the left to 0, 10 frames) and 0x1F2 / 0x1EA (out); the party
  action / item windows 0x4F / 0x5D have no callback: no window animation.
* **The cursor** (0x80115DE8, called when the cursor moves): the window's cursor rows (element flag 0x80),
  the k-th = the cursor index (window +0x9E); its +0x0E part chain, each part at the row + (dx, dy) at the
  part's own size, each starting its own animation; the chain's later parts replay 0x141 (from -8 px,
  transparent, to place in 5 frames, (t)^2). START's own rows (callback 0x8005B3D8): the selected row's red
  capsule (0x8005B888), dot (0x8005B754) and arrow (0x8005B6C4; a new row replays the arrow's 0x141 via
  0x8010E384), the labels (0x8005B7A4) centred in their boxes ((w - text) / 2, (h - text) / 2 - 2) in
  0xF0F0F0FF, the others 0xF0F0F080.
* **Drawing** (0x8010D1A0): an element at its place + the window's, UV from its part; an element drawn
  at another size than its part's UV insets the UV by one texel on that axis (0x8010D2E8); negative sizes
  mirror.
* **The battle command window** = window 0x3A (group 5, sound set 6, callback 0x8001D088): a 2 x 2 grid -
  FIGHT (0x133, x 63 y 378) / ITEM (0x135, x 240) on top, POKeMON (0x134, y 406) / CALL (0x136) under them;
  cursor rows 0x12C / 0x12E / 0x130 / 0x132 (part 0xC2); the frame parts of uv_common_win_01 (0x17BE).
  The rule (0x801EF640 (k) = the battle's kind == k; +0x16 = a byte of the window's 0x18-byte
  parameters): kind 0x0F / 0x0E -> 0x136 = GIVE IN (17055), 4th stop on; 0x0D (Battle Bingo) -> 0x135 =
  GIVE IN, 0x134 = 5001, 0x136 = 17468 BINGO; 6 / 7 -> 0x135 = GIVE IN, 0x136 empty, the 4th stop off
  (0x8007CAFC (win, 0x132, 0)); else +0x16 set -> ITEM + CALL; else GIVE IN, no 4th stop.
* **SAVE plates 3 / 4** (0x80037B4C, the callback of window 0x64's 3rd / 4th plates and texts): shown
  when value 964 >= [[r13 - 0x74E4] + 0x148] = the milestone table (common_rel slot 0x804E893C, 0x20 rows,
  Xd8Import's xd_r8.milestones) row 10's story value (90 on the US disc).
* **Window 0xEC is not the level-up box** (round 20's guess): it is a two-sided POKeMON panel (Lv 17108,
  HP 17109, the five stat names 15066.., ITEM 17053, a name, an icon part 0x14B) sliding in from either
  side (0x8009EA68). The battle's level-up box is not an element window.
* **The P*DA's top window** 0x6B (group 4, set 9): the card (15191 name, 15192 ID No., 15193 / 15196
  money, 15194 / 15197 coupons, 15195 / 15198 time, the portrait spot x 56 y 189 130 x 104), the menu on a
  curve (Shadow Monitor 15184 x 370 y 145, Strategy Memo 15182, Mailbox 15183, Spot Monitor 15361, Cancel
  15181 x 368 y 326 - cursor rows), the help bar (uv_pda_all_00 parts 0x221 / 0x222 at y 404), the
  backdrop picture sets (parts 0x340 / 0x382); rows' callback 0x80038FAC (not read).

## Round 20: the window elements, the sound sets, the save flow, IVs, the memo, the marts, the PC

* **Windows** (start.dol 0x802FC8F0, 0x1C-byte rows, count r13 - 0x7FD8 = 288; r13 = 0x804EFE20, r2 =
  0x804F3DC0; 0x8007CD34 picks a row): +0x01 high nibble = the SOUND SET, +0x06 u16 = the first ELEMENT,
  +0x08 / +0x0A = the window's spot when it has one (0x35: 0x1C2, 0xC0), +0x14 / +0x18 callbacks.
* **Elements** (0x803123B0, 0x1C-byte rows): +0x00 flags (0x4000 = the window's last element; 0x8000 /
  0x0100 seen), +0x04 u16 a picture part (0x64..0x69 the 9-slice frame, 0xAC .. 0xAF the START capsules /
  plate, 0xB4 the dot, 0xC3 / 0xBD capsules, 0xC1 / 0xC2 / 0x7D cursors, 0x11D the SAVE plates, 0x3F2 a
  full-screen backdrop), +0x06 x, +0x08 y, +0x0A w, +0x0C h (s16: negative = mirrored) on 640 x 480,
  +0x12 a text of start.dol's table, +0x14 a callback, +0x18 the next element. Kit tools/el20.py (a window's
  chain), elscan20.py (which windows show a text). Read: START 0x57 / 0x58 / 0x70, the party actions 0x4F,
  GIVE / TAKE 0x5D, YES / NO 0x35 / 0x56 / 0x55, SAVE 0x64, the PC box screen 0x80 / party panel 0x84 /
  actions 0x88, the level-up window 0xEC. The Dolphin frames (kit xd11 dolphin/shots, 960 x 720) hold the
  640 x 480 frame at x = 30 + 1.40625 x, y = 1.5 y: on them the START rows (x 416) and the SAVE YES / NO
  (window 0x35 at its spot) sit exactly at the elements' numbers.
* **The window animation** (0x8010CC68): 12-byte commands (+0x01 op 0..0x0B through the jump table
  0x803D5210 (round 21: not 0x803C5210), +0x02 a count) - READ in round 21 (below).
* **Sound sets** (common_rel slot 0x804E88C4, 11 rows of 6 u16): 0x8010FCA0 (window, event) plays row[set]
  by event: 4 (window created, 0x80115FAC) +0x00, 5 (closing, 0x8010F034) +0x02, 1 (cursor) +0x04, 2
  (decide) +0x06, 3 (cancel) +0x08, 6 +0x0A. Set 1 = 0x14 0x15 0x10 0x11 0x12 0x10 (START, party windows),
  set 2 = the YES / NO (no close sound), set 3 = 0x441.., sets 5 / 9 = the P*DA's 0x451 / 0x450 ...
* **The START menu** also fades the music to 0x55 over 500 ms on opening (0x801843E0 (0x55, 0x1F4, 1, 1)).
* **SAVE** (0x80037AF4 -> 0x80037CAC): 0x80037FFC false -> 15337; else window 0x64, 15346 + YES / NO
  (0x80065180 (0, 0x1C2, 0xC0, 0 = YES)), YES -> 0x80037D94: the card (0x801CE5AC modes 3 / 4); a
  different game's file asks 15347 (default NO); the card code 0x801CDE8C shows 144 "Saving to the Memory
  Card in Slot A..." / 145 "Your progress has been saved!" (108 / 109 for its other modes), 151 "Save
  failed!". Window 0x64's plates 3 / 4 (SHADOW / Purified POKeMON) show when value 964 >= [r13 - 0x74E4] +
  0x148 (0x80037B4C).
* **IVs** (0x801413A4): r = 0x8025CA08() twice; the first's low 5 bits -> HP, bits 5-9 -> ATK, 10-14 ->
  DEF; the second's low -> SPE, 5-9 -> SPA, 10-14 -> SPD (setters 0x8014804C.. -> the record's six IV
  bytes at +0xA8 + 0..5 = HP ATK DEF SPA SPD SPE). DPKM rows: +0x03 level, +0x04 u16 item, +0x08..+0x0D
  IVs, +0x0E..+0x13 EVs (same order; 0x1F / 0xFC / 0xFF values seen).
* **The new game's POKeMON** (0x801CECF0): species 0x85, level 10, item 0, +0x06 = 0xD7 (its place: no
  floor has room 0xD7), moves at +0x08.., +0x2C the trainer id, +0x3C 0x4E2.
* **The memo** (0x80035088): line 1 = 15073 "<U> nature, Lv <4>," (15095 "<U> nature." for some origins),
  line 2 = 15083 "<7> (met)." with the met floor's name (0x801204F0: a room id < 0x258 and not 0xFF -> the
  floor row (0x80123198) +0x18 = a common text 3501..3520, one per area), else 15096 / 15097 / 15098 by
  origin; a Shadow POKeMON: 15085 + heart level (0x8013EBD0: 100 x gauge / max >= 99.9 -> 0, >= 80 -> 1,
  >= 60 -> 2, >= 40 -> 3, >= 20 -> 4, > 0 -> 5, else 6).
* **Marts** (pocket_menu.fsys REL; its prolog stores into start.dol's slots): shops 0x804E8864 (4 bytes:
  lines row, title, u16 first item), the u16 item array 0x804E8854 (0-ended lists), line rows 0x804E884C
  (0x3C: a style byte + 14 message ids), the coupon exchanges' rows 0x804E885C (0x4C); titles 0x803C2598
  (7 u32 message ids). Native 40.39 = 0x80063204 (shop -> r13 - 0x5528, menu floor 0x3A4); 0x80063518:
  shops 0x10..0x12 are the BATTLE CD shops. 38.38 (floor) enters a menu floor: 913 = the PC (common fn 14
  use_pcbox); 38.39 / 38.40 = 0x3A6 / 0x3A3 (the Purify Chamber).
* **Window texts** (start.dol's table): 17002 / 17003 YES / NO, 17041 TAKE, 17042 USE, 17043 GIVE, 17044
  TOSS, 17045 CANCEL, 17047..17051 the START rows (17050 HALT), 17229 SAVE, 17052..17056 FIGHT / ITEM /
  POKeMON / GIVE IN / CALL; the PC 15279..15336; the SAVE plates 15338 / 15340 / 15342 / 15344.

## Round 23 (XD-STORY): the rest, the Shadow states, the system question, the walk to a character, the spot's HUD, the TV binding

* **43.57 (n)** (class 43 0x8040BE60 -> 0x801C23FC -> 0x801CF404) = THE REST: 0x801CF3A4 heals every party member
  (0x8014E0E4 the member, 0x8013F594 the heal: HP, status, PP), the music ducked (0x801A7854 (3) + 0x801A770C (1)), the
  jingle 0x3C8 (0x80183334 (0x3C8, 0, 0x7F)), the music back (0x801A7854 (2)), then 0x8014F734 (3, n) adds n to the
  player record's counter 3 (+0x650 of 0x804479F0; counters 0..3 at +0x644..+0x650). Callers (n = 40): the hotel clerk
  (M2_hotel_1F talk_170_ojisan1: 35.73 mode 8 YES / NO, 43.30 / 43.29 the 100 money), the beds (M5_apart_1F,
  M1_houseB_1F, M3_houseC_2F) and the S.S. LIBRA bridge (after 40.16 / 40.21).
* **59.16 (id) / 59.17 (id)** (class 59 0x8040B9E4 -> 0x801B881C / 0x801B884C): the Shadow record of id (0x8014BDA4,
  none -> 0) and its 3-bit state (byte +0 bits 5-7, 0x8014B2F4; the setter 0x8014B300 only raises it): 59.16 = state == 4
  (purified), 59.17 = state >= 3 (snagged). M1_out asks 59.17 (14 / 3 / 6), M5_labo_1F 59.16 (73).
* **40.16 (message, a, b)** (class 40 0x8040BF38 -> 0x801C2968 -> 0x80117310 -> 0x80117494 (3, ...)): the system window
  (kind 3) with a message of start.dol's tables; **40.21** (0x801C2CEC -> 0x80065290 -> 0x80065180 (1, -1, -1, 0)): its
  YES / NO, the pick (0 = YES); the scripts compare it with 0. D3_ship_bridge: 40.16 (54209, 1, 0), 40.21, on YES
  40.18 (1) + 43.57 (40) + a fade.
* **47.19 (k)** (class 47 0x8040BA58 -> 0x801B982C -> 0x801834B4 -> 0x801834DC (r13 - 0x4950, k)): the current song
  (r13 - 0x4950, cleared) stopped; k = 0 on every caller. D3_out / D2_magma_1..3 / D2_crater_colo, before a 47.16 sound.
* **35.81 (other, speed)** (class 35 0x8040C0D8 -> 0x801C5550 -> 0x8029CE10): the receiver walks to another character -
  the other's handle at +0xF8 / +0xFC (0x801C5BA0 fetches an object argument), +0xC4 = 1 / +0xC1 = 1 moving,
  +0xC2 / +0xC3 = 0, +0x104 / +0x100 = speed x k (1.5 = a run; <= 0 -> the walk's constant). **35.46 (wait)**
  (0x801C45A8 -> 0x8029C740): arrived = |+0xE0 - +0xD4| and |+0xE4 - +0xD8| (the target minus the place, x and z) inside
  the square of r2 - 0x45F0 / - 0x45EC; with wait = 1 it holds the thread (0x801034E8 a frame at a time) until then; 1.
* **35.83 (yaw, pitch, rate)** (0x801C4614 -> 0x8029C8AC): the head's look (sin / cos of the angles x k, clamped by the
  neck's limits of 0x80297BAC's record): cosmetic, still logged.
* **38.25 (floor, row, mode)** (0x801C08F8 -> 0x80121B14 (floor, row, mode, 0, 0)): a row (0x18 bytes, table r13 -
  0x7514, count r13 - 0x7518) of the floor's objects by mode (1..2, 0x81..0x82, 0xC0) - not modelled.
* **46.16 (k)** (0x801BA37C -> 0x801C97F0 (k)): a NEW temporary character (handle 0x7FFE0000 + a running byte r13 -
  0x4748) with model k (0x8029E818), shown (0x8029E2F0 / 0x80297644 / 0x800F7AAC) - 35.61's first call builds one too
  (k = 0x0EBB0400). D5_factory_*'s machines; not modelled (the port has no runtime character creation).
* **The Shadow spot's "camera" 0x80238EF8 (0, battler, ..., 1)** is NOT a camera: it walks the four battle window ids at
  r2 - 0x5188 and closes (0x8010EDBC (id, 2, k): window state 2) every open one (0x8010EE28 / 0x801158F0) except the id
  0x8023926C gives for the battler (0x801EFCF0 / 0x801F8C10) - the HUD off of the look. The camera on the POKeMON is
  the look sequence's own (0xA0, wzx_dark_pokemon_look).
* **The whiteout is the battle runner's** (0x801EF55C -> 0x801F0D9C, before 42.16 returns): it runs when the restart
  spot is set (0x80152940), the battle row's **byte +0x04** is set (0x801F19CC: row = r13 - 0x749C + id x 0x3C;
  0x801F16B8) and 0x801F2434 (0, result) says the player's side did not win (results 2 / 3 checked against the player's
  side, 0x801F24AC); then the fanfare 0x842, the money (0x801F0D18), the floor change. 42.16 (id, a, b) = 0x801C7F40 (id,
  a != 0, b). XdBattleImport keeps +1 / +3 / +8 / +0x0C / +0x10 / +0x20.. of the row, not +0x04.
* **D5_factory_top -> D5_factory_hat** (story 850 -> 860): the door row (set 1) is locked by 1085; no room script writes 1085 (M3_out
  only reads it): the common script (0.142's functions, not imported) or a factory native (45.19 / 46.16) must - not read yet.
* **Prize money**: the fight text 20023 ("<player> got $<K> for winning!") exists; the port pays nothing after an XD
  battle (no class pay table in the cache: XdBattleImport keeps the trainer's class, not the classes' pay). The kit's
  save had $0 at story 750 - Pyrite's hotel (100) could not be paid.
* **The TV binding** (38.34's 0x801257F4): kind 1 -> render target (+0x04 x +0x06, 0x80102404), the movie (+0x0C) through
  0x801E3D8C, then 0x80105AEC (objects, +0x10) is looked up and kept (r13 - 0x4CD4) and **0x800F89F4 (0x80105AEC (objects,
  +0x08), target)** binds the target to the +0x08 object: its +0x5E0 list (count +0x5E4, 0x34-byte rows) = one row per
  DObj of EVERY joint of that model (0x800F88A8 .. 0x800F8950: 0x800FC8A8 counts the joints, 0x8010075C each joint's DObjs,
  0x80100620 the row), and 0x800EED24 writes the render target's image (0x80101C18 data, 0x80101BCC / 0x80101BC4 width /
  height, 0x80101A60 format) into each row's first TObj's image descriptor (row +0x08 -> +0x08 -> +0x58). The +0x08 id
  (M6_junk_1F 0x15621003) is a ROOM SET: file 0x1562's part 0x1003 = the room model's set 4 (Xd13Heal.setOf) - the whole
  set is the screen. The port's room import keeps only animated sets as props (M6_junk_1F: set 1, a door); set 4 is
  merged into the static room mesh, so mapping the movie needs the TV sets' materials of their own in the import (a
  SetHide114-style joint tag for the TV rows' +0x08 sets) - a cache format change.

## Round 22 (XD-STORY): the 630 desert trip, the deck rows' IVs / natures, the movies, more natives

* **Story 640** (M1_out): ev_return_m1 runs when story = 630, 38.18 = 35 (the floor the player came from = D3_out,
  checked against the floor row's +0x2C archive name) and M1_out's array 0 element 0 (L3[0x200], 7.16; its ARRY row
  starts at 0) is 0; it sets element 0 = 1 (7.17). M1_out's hero_main then sets 640 when story = 630, element 0 = 1 and
  the player is in x -3..3, z 333..339 (the south gate; 35.25's arguments are x1, z1, x2, z2). **The route to floor
  35**: M1_gym_1F (4029) sets flag 1003 = world-map slot 10's unlock value (room 35); the map row's stage name at
  story 630 is "???" (stage lists 1..14 name slot 10 "???", 15+ "S.S. LIBRA"); D3_out's hero_main back_to_m1 (story
  < 720) runs the "SCOOTER's tires bogged down" narration (32048), sets value 1003 = 1 and warps to floor 100 entry 0
  (38.22). 0x800128FC hides a slot only by its state (0x8001300C: the unlock value, 2 when it is 0; state 0 -> marker
  0 = hidden, 1 -> 6 (new), 2 -> 1); the stage name plays no part: the port dropped "???" names.
* **The common script's flagshop (function 23)** sets the story's flags / map unlock values by story thresholds (>= 630
  -> 1003 = 1 ...); its only caller is start.dol's debug milestone jump 0x800087C4 (the milestone row's +0x0C =
  0x05960017 = common function 23, run through 0x801B84C0); normal play sets each value in its own scene.
* **The milestone rows** (slot 0x804E893C, 0x20 bytes): +0x00 room, +0x08 story, **+0x0C a script function** (common
  0x0596xxxx), **+0x10 f32 x / y / z** (the debug jump's spot, 0x80120230), +0x1C message.
* **A deck POKeMON row (DPKM, 0x20 bytes)**, by start.dol's accessors: +0x00 species (0x8028BC44), +0x02 level, +0x03,
  +0x04 u16 item (0x8028BBFC), +0x06 / +0x07, **+0x08 + i the six IVs** (0x8028BB9C), **+0x0E + i the six EVs**
  (0x8028BB6C), +0x14 + 2i the moves (0x8028BB38), +0x1D, **+0x1E >> 3 the nature** (0x8028BB04), (+0x1E >> 1) & 3
  (0x8028BAE8), +0x1E & 1 the ability slot (0x8028BACC), **+0x1F bit 7: random PID / IVs** (0x8028BAB0). The trainer
  POKeMON builder (0x801FBC80 ..): flag clear -> PID from the gender / nature (0x80141540), the six IVs and EVs copied
  (0x80141D14 per stat); flag set -> a random PID, random IVs, EVs 0. On the USA disc every Story deck row has IVs 0 /
  EVs 0 (one row has the flag), 819 of 823 a neutral nature (0 / 6 / 12 / 18 / 24); the Colosseum deck's rows carry IV 8
  and EVs, the Virtual deck's IV 31 / EV 252 on single stats.
* **The battle stats**: the port's XD battles built both sides with IV 15 / EV 0 / no nature (BattleRules.stats);
  Colosseum's member stats (Battle20 / Stats47) hook BattleApp.new, which an XD battle does not call. With the disc's
  rule a Story foe is weaker by about (15 x level / 100) a stat. The damage formula is Gen 3's (no change): a lv 27
  EEVEE (SP. ATK base 45) BITE (Dark: special, 60, x2) on a lv 22 KADABRA (SP. DEF base 95) does about 18..22 against
  its ~50 HP: two BITEs do not KO it on the disc either.
* **The rooms' TV table** = the floor row's **+0x28** record (a slot in the floor table's relocations like the
  characters' +0x0C: 0x804E8A68 for M6_junk_1F), 0x14-byte rows (0x801259DC loads them, 0x801257F4 plays one): +0x00
  kind (1 = a movie), +0x01 loop, +0x02 u16 id (38.34's argument), +0x04 / +0x06 u16 the render target (0x80102404:
  192 x 144), +0x08 u32 the TV model (M6_junk_1F: 0x15621003, the room model's file 0x1562), +0x0C u32 **the movie's
  archive id** (0x801E3D8C), +0x10 u32 the screen model. 15 floors have one (7, 16 or 32 rows).
* **The movie archives** (`movie_*.fsys`, archive id = GSfsys.toc's: 0x8ED tv_news_common, 0x8EE tv_news_ren, 0x8EF
  tv_music_chiril, 0x8F0 tv_deathgold_appear, 0x8F1 tv_agent_report, 0x8F2 tv_cyobin_comments, 0x8F3 tv_battle_demo,
  0x996 tv_scsaver, 0x9C6 tv_scsaver_latest, 0x9F4 / 0xA17 the colosseum demos, 0x8EB ending, 0x7DD staffroll, 0x8EC
  relive_complete): two uncompressed entries, type 0x2C the THP header (0x50 bytes; 0x60 for the movies with audio) and
  type 0x2E the frames; the header's frame offsets count from the frames entry (first = 0). The TV movies: 192 x 144,
  video only, 29.97 fps (tv_news_ren 450 frames); ending 640 x 480 with 32 kHz audio.
* **38.34 (id)** (0x801C0FB4 -> 0x801257F4): the TV table's row `id`, its movie on a render target put on the TV's
  screen model (0x800F89F4); **38.50 (movie, loop, -, model, w, h)** (0x801C14DC -> 0x801256A0): a movie archive on a
  model straight (tv_flag_check: the screensaver at 64 x 48 on every room's TV). M6_junk_1F ev_ren_news (660):
  38.34 (1) = tv_news_ren, then the narration 40.17 (54407 / 54408 / 54409, start.dol's table), value 2109 = 8, then
  38.50 (0x996 screensaver) and 40.18 (1).
* **40.17 (message, a, b, window)** (0x801C2A4C -> 0x801172CC): a system window with the message (window 4 for the
  news); **40.18 (k)** (0x801172AC) the system window's wait / end.
* **Natives read**: 35.58 (0x80298F80: stop the character's routine 0x802979AC, flags 0x100 / 0x400 off, bit 31 on) /
  35.59 (0x80298F18: back); 35.102 (on) (0x80298634: the motion mode +0x54 kept in +0x57, a walking mode 4 / 5
  stopped; off: restored); 35.66 (on) (0x802986D4: +0x56 and motion row 1 through 0x802A00CC); **0x802A00CC (obj, k)
  plays the character's motion row k** (0x80296D90 -> a clip + loop, 0x8029DA58) - 35.60 shows the mark (0x8029DEC0)
  AND plays motion row 7 through it (round 20 took the call for the mark); 35.87 (0x8029B700: +0x155 = 0, 35.88 undone); 35.90 (0x8029B73C: +0x164.. = 3, 5, 8, 4, 7); 35.98 (f)
  (0x802A2E58: +0x178 = f); 35.24 (k) (0x8029E528 (obj, 1, k)); 35.50 (f) (0x802996B0: the walk clip by speed);
  **43.49** (0x8014BB50): the count of Shadow records with state >= 3 (0x8014B024; 43.59 = state 4, 0x8014B058).
* **The harness's "wrong link" (M2_out, the S.S. LIBRA)**: Cross69's move segment (the game's walk-into test) also ran on
  the driver's teleports (the player placed by hand): the line from the old spot crossed another door's plane (B1_1 ->
  B2_1 instead of the deck; M2_out -> M2_houseA_1F). Not a port bug: the kit drops segments over 15 units a frame.

* **35.17 (clip, frame, loop)** -> 0x8029DA58 -> 0x8029D950 -> 0x8029DAD4: the model gets the clip by its RAW index
  (0x800F2350), the start frame (0x800F222C: the second argument - the port starts at 0) and the loop flag (0x802A3C50).
  **The T-pose (user bug)**: XD's character animation banks keep 155 slots and most are EMPTY (Michael's field model
  rinto_0000: clips 0, 3, 5, 8, 19, 20, 21, 35, 36, 37 hold data; rinto_1000 31..40 too); scenes play empty slots on
  him (D3_ship_bridge 77..80, M5_labo_1F 75 / 83, S2_building_2F_2 75 / 83, M1_houseA_2F 76, S3_labo_B1up 35..37 on
  other models, D6_fort 31..39). An HSD JObj keeps its SRT where no AObj drives it: the game shows the pose the last
  motion left; the port's Skeleton:pose reset every channel to the bind pose (arms out). Many XD clips also drive a few
  joints only (2 / 63, 13 / 80): the same rule (the rest of the body holds).
* **The Shadow spot (user report)**: start.dol **0x80226148** (callers: the intro's last phase 0x8020A364 for each
  POKeMON out, the switch-in 0x8021AECC). Shadow (0x8013EFEC) and the battle record's **+0xDC** clear (0x80148E54;
  set by 0x801477E4 at the end: once a battle per POKeMON). Foe, trainer battle (0x801F717C): the REACTION model =
  battle-model row 0x42 / 0x43 (by the player controller's +0x959: 2 / 1; the port's table rows pkx_rinto_1102 /
  pkx_rinto_2102) in the player trainer's place (pos / turn copied, the trainer hidden, HUD off 0x801A274C), the camera
  on the POKeMON (0x80238EF8), the kind-4 sequence **0xA0** on it (0x801D0298 / 0x801D2358 - the event table's 0xA0 =
  wzx_dark_pokemon_look) waited out; the line by **the battle row's +0x12** (0x801F7D84): 0xE0 -> 20431 "?! What is
  that?", 0x191 -> 20496 "The AURA READER is responding! It is a SHADOW POKeMON!", else 20430 "Oh! A SHADOW POKeMON!";
  then +0xDC = 1 and **0x8022B0B0 (battler, 0xD1)** = 0x80200A48: a POKeMON DATA FIELD copied between the battle
  record and the party record (0x80142E7C get / 0x80141D14 set) - not a battle event (0x8022B1A4 (0xC5) the same for
  the player's own Shadow POKeMON, which gets no scene). Colosseum's guess "There's a SHADOW POKeMON!" after every foe
  Shadow switch-in (Battle19, id 30474 -> 20496) is not XD's; ShadowReveal removed it and showed nothing (no RUI).

## Round 21 (XD-STORY): treasures, the item numbering, EXP, the whiteout

* **Story 530's value 1454 is a TREASURE's TAKEN flag.** common_rel's treasure table (prolog -> slot 0x804E88F4 =
  r13 - 0x752C, count through 0x804E88F0; 116 rows of 0x1C bytes) has Colosseum's box layout byte for byte
  (`Box25Import.boxRow`): +0x00 bits 5-7 the model kind, bits 2-4 the give kind, +0x01 count, +0x02 angle, +0x04
  floor id, +0x06 TAKEN flag, +0x08 NEEDED flag, +0x0C content, +0x10 x / y / z. Row 80: kind 2 (hidden), floor 98
  (M1_houseB_1F), flag 1454, item 507 (MUSIC DISC) at (-2, 8, 12). M1_houseB_1F's hero_main polls ev_get_cd every
  frame; picking the disc up sets 1454 and the scene runs (530). The round-20 lead (start.dol 0x8040D950's rows) was
  a different table (0x8040CE88, 8-byte rows read by index in 0x801D91A0: a file table) - not a flag map.
  90 chests, 25 hidden, 1 empty row; no row uses a NEEDED flag on the USA disc.
* **The floor load** 0x8011F838 (same steps as Colosseum's 0x80112FEC): model kind 1 = file 0x2F8 (`t_box_00`),
  2 = 0x2F9 (`kirari`), 3 = 0x2FA (no character row); TAKEN -> 0x80121934(obj, 0) (a chest holds clip 2, the rest
  hidden), else (obj, 1) (clip 0); a clear NEEDED flag attaches common function 11 (`tresure_move`) with (taken,
  needed). **Open** = 0x80121934 mode 2: nothing once taken; a chest plays clip 1 with sound 0x461 and waits; mode 0;
  the TAKEN flag set (0x801A0340); **the give** 0x80121668 (kind, content, count): sound 0x3CE, then kind 1 / 4 =
  an item (codes 0x2D item, 0x2F count; 54002 / 54003 "found" for kind 1 only; into the bag 0x8014CAE8; 54005 /
  54006 "obtained"; 54007 / 54008 / 54009 the PC lines when the bag is full), kind 2 = money (0x4B; 54001, the money
  0x8014C8C0, 54004), kind 3 = nothing. **43.26 (item, n)** is the same give with kind 4.
* **The item numbering**: the scripts, the bag and the treasures number the KEY ITEMS from 500; the item table's row
  is the number - 150 (rows 350..443: SAFE KEY 350 .. BATTLE CD 60 443; checked: 507 MUSIC DISC = row 357, 511 POKe
  SNACK = 361, 560 BATTLE CD 27 = 410). Below 500 the number is the row.
* **The species' EXP yield** = species row (slot 0x804EA638, 0x124 bytes) +0x04 u16 (Bulbasaur 64, Charmander 65,
  Squirtle 66, Pikachu 82, Mewtwo 220); +0x00 the growth group (Colosseum's numbering, `SummaryImport.expFor`).
* **The EXP lines** in XD's fight table: 20003 gained (codes 0x0D the POKeMON, 0x0E "a boosted" / blank, 0x2F the
  points), 20006 grew to Lv., 20007 learned, 20008 trying to learn, 20009 four moves, 20010 delete a move, 20011
  forgot, 20013 did not learn (Colosseum's 30002 / 30005..30010 / 30012).
* **The whiteout** (0x801F0D9C after a lost battle, when the restart floor +0x95A is not 0): 0x8019DA00(0x842),
  0x801F0D18 = the money taken (the party's highest level x 16, masked to 12 bits; 0x8014C870 on field 0x0C) and the
  party healed (0x801CF3A4), flag 0x323 cleared, the floor / entry from +0x95A / +0x95C (0x80120D24, 0x80126348), then
  the common script's function 8 (`fade_in`). **The restart spot is never empty**: the new game (0x801CE9A4) sets
  floor 0x8A = 138 (the HQ LAB) entry 2 (a debug branch sets 0x47 / 0). 38.21 / 38.31 / 38.32 all set it. The loss
  lines in battle: 20024 "is out of usable POKeMON!", 20025 "whited out!" (code 0x13 = the player).
* **The species' EV yields** = species row +0x9A, 6 x u16 after the base stats (+0x8E: HP, ATTACK, DEFENSE, SP. ATK,
  SP. DEF, SPEED); checked: #1 SP. ATK 1, #4 SPEED 1, #25 SPEED 2, #133 SP. DEF 1, #150 SP. ATK 3.
* **A character row is placed at the floor load** when its flag byte (+0x00) has **0x40** (0x8011FBB8 -> 0x801226E4:
  `rlwinm r3, r0, 26, 31, 31` on the row's first byte); 0x80 is a different test (0x8012270C). Round 1 read bit 31:
  on the USA disc 204 rows have 0x40 set and 0x80 clear (M1_pc_1F's nurse `talk_121_pc_f`, 0x780F0003), 57 have
  both clear, none 0x80 alone.
* **The purified POKeMON's own moves**: the Shadow row (DeckData_DarkPokemon, 0x18 bytes) +0x04 names the Story
  deck's POKeMON row (Shadow 1 -> Story row 28 = TEDDIURSA lv 11); that row's +0x14..+0x1A are its own moves, the
  Shadow row's +0x0C..+0x12 the Shadow moves.
* **35.27's rectangle can have no width** (M1_gym_B1 `ev_emancipation`: (-8.33, -12.51) .. (6.71, -12.51) = a
  line z = -12.51 across the cell row; the scene fired in play at SPEED 8, story 600): the test is the character's MOVE segment crossing it (0x802A3F8C, as round 6 read);
  the port's "entered since the last test" never fired on a line - the segment test (`Xd6Field.segCrosses`) is added.
* **Method-2 walk-on rows** (round 20's "never fire"): the row fires on the port's sphere touch when the player WALKS
  into its plane (M1_houseA_1F trigger 0, a vertical plane x = 5 across the stairs: `rinto_call_back` fired on the
  walk at SPEED 6). Round 20's driver stood the player on the floor point nearest the plane's centre, 10 units off
  the plane; no rule change.

## Round 20 (XD-STORY): the story ladder, the natives from 330 on, the restart spot, the Purify Chamber floor

* **The story ladder** (kit tools/story20.py: every `0.131 (964, v)` in the room scripts): 330 D1_labo_B2
  np_lovelina_talk, 340 winafter_200_agent3_m, 350 D1_labo_B1 win_lovelina_battle, 360 M5_labo_1F daidanen,
  370 after_relivedance, 380 search_121_research, 390 M5_out find_121_research, 400 / 410 / 420 M2_out,
  430 M2_building_4F, 440..460 esaba_A (the first POKeSPOT), 470 esaba_B, 480 esaba_C, 490 / 500 M2_building_4F,
  510..640 Phenac (M1_*: houses, the gym, the water colosseum), 650 M2_building_4F, 660 M6_junk_1F ev_ren_news,
  670 M6_out, 680 / 690 / 700 S3 (KAMINKO), 710 / 720 Gateon, 721..750 the S.S. Libra (D3), 760 M2_building_2F,
  770..790 S1 (the OUTSKIRT STAND), 800 S2, 810..830 D5_out, 840..870 D5_factory (the Cipher Key Lair), 880
  M6_junk_1F ev_kyogre_complete, 890..970 Citadark Isle (D6: foot, dome 1F / 2F, ev_last_fight 950 / 960 / 970),
  980 M5_out logan_talk_battle, 990 D7_out hero_main.
* **Native dispatch tables** used this round (start.dol): class 35 0x8040C0D8 (35.16 + k), 38 0x8040BD90, 40
  0x8040BF38, 42 0x8040BB10, 43 0x8040BE60; the argument fetchers INT 0x801C5B50, FLT 0x801C5AF0, VEC 0x801C5ABC,
  CHR 0x801C5BA0 (kit tools/nh20.py prints a handler with them named).
* **43.47** (0x801C2268 -> 0x80151304) takes NO argument: the "push 3" before it in the scripts is the left side of an
  `==` after it. It reads the player controller's state (+0x94C: 0x65 / 0x68 / 0x69) and a u16 flag at
  0x804479F0 + 0x24 / 0x44 / 0x64 (bit 0) and answers 1 / 2 / 3 (else 0).
* **38.21 (floor, -, entry)** (0x801C0644) stores floor -> controller +0x95A, entry -> +0x95C; the battle end
  0x801F0D9C (one caller, 0x801EF55C) reads them: when the player's side did not win (0x801F2434: result 2 = won,
  3 = lost, against the side) and +0x95A is not 0, it restarts on that floor at that entry (0x80120D24,
  0x80126348). Story scripts set the spot to the current floor before a trainer (D1_labo_B1: (9, here, 3)) and put
  back (138, here, 2) after. Floor 138 = area 5 (the HQ LAB).
* **35.40 / 35.41 (bits)** OR / AND-NOT into the character's +0x10 word (0x8029762C / 0x8029761C); the scripts use
  2 / 16 / 32. **35.45 (f)** (0x8029C808) sets the character's move speed (+0x100 / +0x104 = k x f; 0 = default).
* **35.48 (x, y, z, speed)** / **35.68 (vector, speed)** -> 0x8029BFE8: turn to face the point (flat vector, atan2).
* **35.54 (n)** (0x802A3AA0) a path of n points (+0x78, count +0x74); **35.55 (x, y, z)** / **35.69 (vector)**
  (0x802A39FC) add a point; **35.56 (run)** (0x802A388C) walks it.
* **35.60 (h)** (0x80298D58) the "!" over a character: its position + h (y), shown, sound 0x5A2, the mark
  0x802A00CC(obj, 7) - the mark is field_common's `bikkuri00` (a DAT model). **35.88** (0x8029B6C4) sets the
  character's +0x155 = 1 (trainers do 35.88, 35.60 (53), then 35.73 mode 6).
* **35.70 (file << 16)** (0x801C4A9C): when the character has no such model (0x8029E360), the model becomes that
  people_archive file (0x8011E740): 0x1AE6 = `mage_0100`, 0x1A7D = `klein_0100`, 0x191D = `agent3_m_0100`.
* **38.16** (0x80125AE4 -> 0x801262FC) the current floor's id; **38.19** the word at 0x80446F2C + 4 (not settled).
* **38.39** (0x801C10D4) asks for floor 0x3A6 (0x80125BC4 / 0x80125D58): floor 934, area 14, no room records - the
  PURIFY CHAMBER module (relivehall_menu.fsys: relive_csr + cam_relive_csr, uv_rlv_* pictures, messages 53519..53572
  "SET" / "TEMPO" / "PURIFY" / "FLOW" / "PC/PARTY POKeMON" and the tutorial lines); 38.40 = floor 0x3A3 (the chart).
* **40.59 (name, array, n, x, y, cursor, n, 1)** (0x801C3774) a menu window of n message ids from a script array
  ("WIN_OPEN_AUTO_CLOSE"); the answer is the row (0-based).
* **43.64** (0x8014BFA8) counts the party slots 0x8028AF60(i) for which 0x8028B9B8 is true.
* **The movies**: 28 `movie_*.fsys` on the disc (THP inside; tv_news_ren, tv_agent_report, tv_deathgold_appear,
  ending, staffroll ...): none is reached by the story this round (ev_ren_news is at 660).
* **38.19 = the floor entered next**: the rooms' postprocess compare it with 910 (the world map's floor) and with
  their neighbours: M2_out's postprocess sets story 481 when 38.19 = 108 (M2_building_1F) and 480 <= story < 490;
  M2_building_4F's talk at 481 starts event_003 / 004 (490).
* **Story 530 waits on value 1454** (M1_houseB_1F ev_get_cd: 1454 == 1 and 510 <= story < 530). No script writes
  1454 (no constant in any TCOD, the common script or start.dol's code). start.dol data at 0x8040D950 holds 8-byte
  rows (u16 0, u16 a, u16 b, u16 0x1E00) with (0x034E, 0x05AE) = (846, 1454) among (0x0158, 0x037C) ... - flags b by
  an id a (846 is not a battle row, a deck trainer or a name id found so far); its reader is not found (no pointer /
  lis-addi to the rows). The next lead for 530.
* **POKe SNACK** = item 511 (esaba_A e1_food_get: 43.28 (511) then 43.27 (511, 10)).

## Round 19: sound effects, the stream table, the emission shape, the throw line

* **The sound call** 0x80185154 (id, vol 0x7F) / 0x801851A0 -> 0x801860C0: the sound row (12 bytes, common_rel slot
  0x804E8A24) +0x02 bit 0x40 = a stream (0x80186204), bit 0x20 = an effect on a held voice (0x801864C0), else an
  effect (0x80186560); +0x01 the volume (0xFF -> 0x64 / 0x7F, 0x801861C4). An effect row: +0x00 kind 0x21 / 0x31 (the
  MusyX group = kind >> 4: 2 snd_se, 3 snd_se_battle; 0x801770B8), +0x04 u16 the effect id, +0x06 u16 2. 1,009
  effect rows (190 x 0x21, 819 x 0x31), 496 stream rows; every effect row resolves in its bank.
* **Banks** (common.fsys type 0 + sound/*.samp): snd_se group 2 (201 effects 0x00..0xC8, 124 samples), snd_se_battle
  group 3 (824 effects 0xC9..0x400, 70 samples), snd_music_atmos group 1 (a song group). Colosseum's MusyX code reads
  them unchanged (all 1,009 render).
* **The stream table** (common_rel slot 0x804E8844 = r13 - 0x75DC, count at r13 - 0x75E0; 0x80186204 reads row
  [sound row +0x06]): 12-byte rows { u32 archive id, u32 header entry id << 16 | 0x28 << 8, u32 data entry id << 16 |
  0x2A << 8 }; a song row names a whole archive (ids 0). The cries archive (id 0x7AE) has 388 header / data pairs
  whose entry ids are not in file order. Species row +0x0C (0x124-byte rows) = the cry's sound id (stream index =
  the game index + 16).
* **Ids** (li r3 before 0x80185154): window decide 0x11 / cancel 0x12 / cursor 0x13 (0x8009A468, 0x80098EE4 ...);
  P*DA open 0x454 (0x8005CCDC), list row 0x450 / page 0x453 (0x80043468 ...); doors 0x80121ED8 by the door row's
  +0x07 kind 1..6: open 0x27 0x27 0x2B 0x463 0x52D 0x561, shut 0x27 0x27 0x2B 0x26 0x52D 0x561 (216 rows: 159 x 1,
  52 x 2, 2 x 3, one each 4..6); a sliding set 0x80121B14: 0x27, 0x29 (stopped by 0x8018509C), 0x2A; heal ball
  0x19 (0x801CF604); the purification 0x3B5.
* **Emission shape** (0x80134314 from the spawn record 0x80133D34; t = the child's number x N+0x08): see
  `src/xd/Xd19Ptcl.lua` for the place modes (0 ring + box, 1 cone, 3 disc, 2 none; B = N+0x34 flags 0x80 / 0x40 /
  0x20 / 0x10 "use t") and the velocity modes (N+0x74: 0 cone about N+0x78 tilted on N+0x84 by N+0x98 + r N+0x9C,
  speed N+0x90 + r N+0x94; 2 along the place's direction x N+0x78 + r N+0x7C; 1 / 3 none). The record: +0 life
  (N+0x20 + r N+0x24), +4 N+0x2C + r N+0x30, +8 place, +0x14 velocity.
* **The throw line** (0x80219600): battle kind (0x801F7898) 0x0C / 0x0D -> fight 20476 "threw the <item>" (var 0x29
  = the ball's name), else 20441 "threw a SNAG BALL".
* **Aura command** 0x8021D11C: obj = 0x801EFCAC(0x11, 0); if 0x8020254C(obj, 0x25) == 2 -> 0x802024A4(obj, 0x25, 0),
  return 5 (wait), else skip.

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

## Round 28 (XD-STORY, -- xd28s): the ending floors; Shadow LUGIA's model row

* **Floor 183 is a function floor.** common_rel's floor table (slot 0x804E8A34, 0x40-byte rows) row 265 = room id 183:
  area 14, no character / entry / box records, +0x2C = 0x9CC (ending_event.fsys: one dummy file), and at +0x1C / +0x20 /
  +0x24 three ADDR32 relocations into start.dol: 0x800865F8 (init), 0x8008652C (update), 0x800864F4 (exit). The same shape:
  room id 927 (0x39F, row 136: 0x800864C4 / 0x800861B0 / 0x80086180) and room id 924 (0x39C, row 96: 0x80086764 /
  0x8008668C / 0x80086654, THP 0x7DC with an A / B / START skip, mask 0x1300 - not on the story's path).
* **0x800865F8**: 0x801A7854 (2, 0.0), 0x801A770C (1), 0x80087768 (0), THP player 0x801E3D8C (0x8EB, 0, 0, 0),
  0x80183744 (8, 0, 0x7F). **0x8008652C**: r31 = 0x801204D0 () (the floor it came from); loop while 0x801E3D1C (0x8EB);
  0x801836A0 (8, 1000, 0, 0x7F); r31 == 0x4A: 0x801A02F0 (0x8EA) set -> 0x801202E0 (0x8C, 0) + 0x8011E954 (0, 0); else
  0x80125B84 (0x39F) + 0x8011E954 (0, 0x05960008); r31 != 0x4A: 0x80125B84 (0x384) (the field).
* **0x800861B0** (the staff roll): previous process 0x384 -> straight to the movie; else the loop: 0x80117468 (2, 0x3C38, 1, 0)
  + 0x80065180 (0, 0x3C, 0xAA, 0) (YES / NO, cursor on YES); 0 -> the card checks (0x801CE5AC (3, 2, 0) == 3, two save ids
  compared through 0x8014D6E0: different -> 0x3BF3 "overwrite?") and the save (0x801CE5AC (0xE, 2, 0) == 4 ends the loop);
  1 -> 0x3C39 + YES / NO with the cursor on NO (0x80065180 (..., 1)): YES -> no save, on. Then 0x801173A8 (1), THP 0x7DD,
  0x80183744 (8, 0, 0x7F); a clock (0x8005C230, seconds; while 0x8000E794 () == 0): from r2 - 0x7640 = 186.16 s
  0x8010EE54 (0xE0, 0), from r2 - 0x7648 = 193.12 s 0x8010ED88 (0xE0); at the end 0x80183744 (8, 0, 0x7F), 0x80125B84 (0x384),
  0x8011E954 (0, 0x05960008) - the same last argument as ev_last_fight's 38.49 (183, 0, 0, 0x05960008).
* The movies in the cache (Xd22MovieImport): `ending` 1833 frames, `staffroll` 5935 frames, both 640 x 480, 29.97 fps, video +
  audio (2 channels, 32000 Hz); the THP header's first-frame offset is 0 in these files, the first frame sits at +0x60 (dataAt 96).
* **Shadow LUGIA's model.** The species -> model table (start.dol 0x8040D0A8, 8-byte rows) goes past the 415 species: rows
  0x19D .. 0x1A0 (forms) and 0x1A1 = pkx_darklugia. The pickers 0x80205744 (battle), 0x80140004 (field / menus) and 0x80112294
  (party) replace species 0xF9's row by 0x1A1 when 0x8013EFEC -> 0x80149014 -> 0x8014AEB8 is true: the POKeMON's Shadow id
  (u16 +0xBA) != 0 and its Shadow record is not purified (0x8014C358: 0x8014B2F4 == 4). poke_face.fsys also holds `face249dark`.

## Round 29 (XD-STORY, -- xd29s): the ORRE COLOSSEUM's battles; the deck numbers; the battle styles

* **D7_out's desk** (talk_101_info, colo_control, colosiamu_battle_control, colosiamu_result): the room's arrays (7.17 at
  preprocess) - 0x200 = the battle rows 87 .. 114 (set * 4 + round), 0x201 = 7 ids (294, 315, 336, 324, 332, 335, 290;
  not message ids of the room), 0x202 (at the result) = the coupons 500 / 1000 .. 3500 by set, 0x203 / 0x204 / 0x205 = EAGUN's
  speaker ids, titles 35560 .. 35566 and the letters 35553 .. 35559 by value 1730. Values / flags: 1854 (0 = the first visit's
  rules question, 1 = the first ENTER goes straight to set 0 after 35521 YES and sets 1854 = 2, 2 = the set menu 35523), 1730 =
  the sets EAGUN has awarded (0 .. 7), flag 1857 = the set just won, 1855 = EAGUN's award waiting (set == value 1730 and < 6),
  1858 / 2231 (hero_main: after colo_control, 2231 clear + 1857 set -> value 964 = 990, mail 16, 35570).
* **The set menu is the game's**: the menu array 0x208 is built from 0x207 [1 .. 9] = 35524 .. 35531, CANCEL; with value 1730 =
  n sets awarded, rows 0 .. n - 1 are the named sets (LOVRINA ..), then 35531 "?????" (while n < 7: op 0x35 is `<`, the same
  op as colo_before_check's "fewer than six" test), then CANCEL. A fresh post-game (n = 0) shows "?????" / CANCEL - set 0 -
  as the real game does; the round-28 "?????" was not a port bug.
* **43.39** (0x801C20EC -> 0x801CF3A4): every party member through 0x8013F594 (HP, status, PP); 0x801CF404 (43.57) = the same
  then jingle 0x3C8. **43.18 / 43.19** 0x8014F5C0 / 0x8014F518 (the player's control, as ported).
* **40.72 (battle)** (0x801C3CAC -> 0x800A15FC): sth battle -> r13 - 0x5400, result r13 - 0x53FE = 0, 0x80125BC4 (0x38A) +
  0x80125D58: the process floor **906** (common_rel floor row 260, area 14, no records, archive 0x962; init 0x800A1514 (the
  0x50-byte state, 0x800A1DFC: 0x800A1E34 reads the battle id, 0x801F19CC row, 0x801F178C (row, 1) = the foe side's trainer,
  0x801FA41C), update 0x800A14E8 -> 0x800A16D4, exit 0x800A1494). At its end: 6 x 0x801417CC over the party, the 4 picks put
  back with 0x80147108, 0x801F0E94 (battle) -> r13 - 0x53FE. **40.74** (0x800A15F4) = lhz r13 - 0x53FE (2 won, 3 lost).
* **Floor 906's lines are D7_out's**: 0x800A2CF8 = 35537 "Are you happy with these choices?" (0x80117468 (2, 35537, 1, 1)) +
  YES / NO 0x80065180 (0, 0x40, 0xC8, 0) - YES returns 1; 0x800A2D6C = a member's three-row menu at (0x15E, 0xB4) from
  0x802EBB5C: 35534 / 35535 / 35536 (ENTER / SUMMARY / CANCEL) or, for an entered member, 35569 / 35535 / 35536 (CANCEL
  ENTRY / ...). 35533 "Please choose four POKeMON." and 35552 "Let the ORRE COLOSSEUM BATTLE No. \1/ begin!" are the room's too.
* **40.70 (x, y) / 40.71**: 0x8005EAF8 opens window 0x102 at (x, y) (the coupons), 0x8005EAD4 closes it (0x8010ED88 (0x102)).
* **The deck numbers** (a battle row's side +0x1C.. names deck n): each DeckData_*.bin's header +0x08 u32 is its number -
  Story 1, Hundred 2, Imasugu 3, Virtual 4, Bingo 5, Colosseum 6, Sample 7 (DarkPokemon 0). The import's table had 2 / 3 / 5 / 6
  in the wrong places (RECONSTRUCTED from the archive order): every battle on decks 2 .. 6 found no foe (Mt. Battle's 100, the
  colosseums' rows 55 .. 114). The battle rows agree: deck 2 trainers 1 .. 100 (Hundred has 100), deck 6 1 .. 68 (Colosseum 68).
* **The battle styles** (slot 0x804E8944, 37 x 8-byte rows +0 / +1 / +2): 0x801F190C finds the row whose +0 == battle +0x01,
  +2 == battle +0x02, +1 == battle +0x03; 0x801F0270 = +1, 0x801F0258 = +2, 0x801F0288 maps +0 (0 / 1 -> 1, 2 -> 2), 0x801F0208 =
  that x +2. The battle loops (0x801EEDA4, 0x80203114) run sides x +2. Battle rows: +0x01 = 1 everywhere, +0x03 = the POKeMON a
  player (6; 4 for the ORRE COLOSSEUM rows), +0x02 = 1 for 12 rows (battle 224 ...) and 2 for 429 - including the opening sim
  (battle 4), which Dolphin shows 1 vs 1 (bfx1 mvA: each side has ONE POKeMON). SETTLED in round 31 (below): +0x02 = the POKeMON out a side.

## Round 35 (XD-STORY, -- xd35s): THE POKe SPOTS (native class 60, read from start.dol; tables from Dolphin RAM)

<!-- xd35s -->
* **Natives** (class 60 = 0x801B8500): 60.16 (spot) 0x802948EC the snack picker (a spot holds at most 10; the pick
  0 .. min(spot + bag, 10) through 0x8007CD64; the difference moves between the bag (item 0x1FF) and the spot; returns
  it; sound 0x576); 60.17 (spot) 0x80294D4C the species there; 60.18 (spot, n) 0x80294D80 snacks = n (0 clears the
  timers); 60.19 (spot) 0x80294DF0 the snacks; 60.20 (spot) 0x80294C48 shiny (personality halves xor trainer id halves < 8).
  The spot number is 0-based (esaba_A 0, esaba_B 1, esaba_C 2; rooms 0x802FAE98 = 90 / 91 / 92).
* **Spot rows** ([r13 - 0x7494], 0x1C each, count [[r13 - 0x7498]] = 3): game-value ids +0 snacks, +4 wait timer,
  +8 second timer, +0xC species, +0x10 personality, +0x14 closed, +0x18 -> { header (count), rows of 12 bytes: u8 min
  level, u8 max level, u16 species, u16 0, u16 percent, u32 eat time }. Dolphin RAM (story 990): ids 1248-1250 /
  1251-1253 / 1281-1283 / 1407-1409 / 2299-2301 / 1412-1414; three rows a spot (percents 50 / 35 / 15).
* **Constants** [r13 - 0x745C] (u16): min 500, force 3000, step 500, odds 3, the special mark (+8) 2, (+0xA) 30,
  (+0xC) 10; +0x10 the story-table row 73, +0x14 value 1266. **Special rows** [r13 - 0x7488]: two 12-byte rows
  (species 0x19D / 0x19E, percents 30 / 10, eat time 80).
* **The timer** (callback 0x80294E1C, registered by 0x80294C18 through 0x8014F7BC's 8-slot list): every spot with
  snacks. No POKeMON (0x80294EE0; skipped in the spot's own room or when closed): wait += t; < 500 nothing; >= 3000
  one comes; else second += t, >= 500 -> random % 3 == 0 comes, else second -= 500. A POKeMON there (0x8029502C):
  second += t, >= its eat time -> second -= it, snacks - 1; none left -> it leaves (species 0, wait 0).
  One comes (0x80295248): story value 0x3C4 >= the story table row 73's mark and value 1266 == 2 -> 0x80295690
  (one roll r: r < 30 and no spot has 0x19D -> 0x19D; r < 30 + 10 (10 when one has 0x19D) and none has 0x19E -> 0x19E;
  else the table); otherwise 0x802952CC (0x19E at 10 % if no spot has it, else the table by percent).
* **NOT SETTLED: the timer's unit.** Dolphin (kit xd35d, states sp1 / sp2 from f1a with spot 0 snacks 5, wait 2990):
  25 s of play standing still, and 25 s after a room change, left every value as poked - the callback is not a
  per-second field timer (steps walked, or a clock read at some event). The port (Xd35Spot) counts field seconds
  (RECONSTRUCTED).

## Round 34 (XD-STORY, -- xd34s): THE FIELD CAMERA FROM THE ROOM'S CAMERA ROWS (read from start.dol, checked in RAM)

* **The rows.** The room REL's prolog stores three words per record in globals; the camera record (the floor row's +0x14,
  XdFloors `boxes`) lands at 0x804E8B48 (table) / 0x804E8B44 (-> count). The field copies them at the room load
  (0x801236FC: table [r13 - 0x4D18], count [r13 - 0x4D1C]). A row is 0x34 bytes:
  `+0x00 u8 shape (0 circle, else a turned box) | +0x04 x, y, z | +0x10 A | +0x14 B | +0x18 C | +0x1C r | +0x20 depth |
  +0x24 turn | +0x28 ease | +0x2C seconds | +0x30 fov`.
* **The camera** (its record [r13 - 0x7970] = 0x80475580): +0x04 eye, +0x10 pitch, +0x14 C, +0x1C the followed point,
  +0x28 the look offset (0x8019A3D0: (0, 14, 0); fov 30), +0x40 B, +0x44 A, +0x48 fov (0x80196B28 clamps 3 .. 120).
  eye = point + offset + (A sin C, B, A cos C): A = the level distance, B = the height over the look point, C = the yaw.
* **Each frame (0x801237C4).** 0x80124364 picks the mode: one row -> that row; every row r > 0.001 and seconds >= 0 ->
  ZONES (0x8012403C): the current row stays while its zone holds the player (circle: |row - player| <= r over x / z;
  box: the offset turned by -turn (0x801248D0), |x| < r and |z| < r x depth); else the first other row that holds him
  becomes current and the camera eases there over its seconds (frames / the frame rate): ease < -1e-5 linear from the
  start values, < 0.2 t^2 from the current values each frame, else 0.5 (1 - cos(pi t))^ease in / out (cos 0x800E63C0,
  pow 0x800E6B38); no zone -> no change. Otherwise BLEND (0x80123E8C): A, B, C, fov weighted by 0.001 / d^2 (d^2 over x / z,
  0x80122A34 / 0x800B36FC), a row within 1 unit taken as it is, then half way per frame. The first frame of a room places
  the camera at once. The values go out through 0x801242B8 (0x80196CE8 B, C60 A, BD8 C, B28 fov).
* **Checked (Dolphin, kit xd34d, states warped with ck2dol from w990d7):** the rule's numbers at the followed point equal
  RAM in D7_out (d7a: A 150.338, B 50, C 1.5774, eye (598.72, 64, 0.83)), M2_out entries 0 / 1 (a row taken as it is,
  fov 40; the blend A 106.478 B 78.762 fov 30.67), D2_valley_1 entries 0 / 1, M6_out entries 0 / 1 (fov 35.90 / 35.83),
  M6_junk_1F (one row). Indoor rooms use zones and fov 50 (M1_pc_1F-style rows `.. 25 1 0 1 2 50`).
* **The cache.** Cache 29 keeps x, y, z, A, B, C per row (field.marks); field.cams (all 13, the shape byte first) comes
  with the next import (XdImport.fieldRecord, XdFloors.tables `b.shape`).

## Round 32 (XD-STORY, -- xd32s): a room's camera rows; MT. BATTLE's booths; the ORRE COLOSSEUM's set list

* **A ROOM'S CAMERA ROWS (READ, NOT USED YET).** The room REL's section 3 (D7_out: 0x224, 408 bytes) holds the character
  placement rows and, after them, 52-byte rows of 13 words ending in `.. 0, 1.0, 0, 0, -1.0, fov`. D7_out has four:
  `0 | 300 0 150 | 300 50 2.07 | 0 1 0 | 0 -1 | 30`, `0 | 300 0 -150 | 300 50 1.07 | ..`, `0 | 550 0 150 | 40 50 2.07 | ..`,
  `0 | 550 0 -150 | 40 50 1.07 | .. | 30`. M2_out has 13 (fov 30 / 40), D2_valley_1 3 (points along the valley, then
  100 85 / 225.67 85.89 / 158.3 127.64). In RAM as they are (Dolphin d7a: 0x80A1C918; a pointer to the section at
  0x804E9808). The words' meanings are NOT settled.
* **D7_OUT'S LIVE CAMERA (Dolphin, kit xd31d state d7a, MEM1).** The field camera object at 0x80CD3300: viewport 640 x 480,
  near 0.1, far 32768, **fov 30**, aspect 1.18; view matrix rows (-0.007 0 -1 | 4.80), (-0.316 0.949 0.002 | 128.2),
  (0.949 0.316 -0.006 | -588.3); the eye (its object at 0x80CD33C0, + 0x0C) **(598.7, 64.0, 0.8)**, looking toward -X at a
  **pitch of 18.4 deg**: the ground under the view's centre is ~202 units away. The port's field camera is one rule for
  every room (Field.FIRST_CAMERA: distance 80, pitch 0.85 rad = 48.7 deg, fov 45): about 2.5 x closer, much steeper,
  wider. (Look-alikes: a 384 x 384 shadow camera at 0x807F7F40, many billboard matrices.)
* **MT. BATTLE'S KNOCKOUT RUN.** Each area room's `booth_battle_N` rows are walk-through planes; each calls `battleevent`
  (AREA 1: battle 115 + N) only when game value 1478 (booths won) is N - 1; a win sets 1478 = N. After booth 10: 31103
  "cleared AREA 1", the prize = **200 x 0.85^(43.53)** coupons (43.53 = 6 with six members: 75.43 -> 75), the coupons
  window (40.70); a booth plane walked again asks 31310 "TELEPORT back to the reception counter?". The prize is a float
  in the script: the natives 43.63 / 40.28 read an int (cut toward 0).
* **THE ORRE COLOSSEUM'S SET LIST (D7_out talk_101_info, 35523).** Value 1730 = the sets open; the list = the names of
  sets 0 .. 1730 - 1, then "?????" (set 1730, SELECTABLE: L0[0x3] = its index, battle rows 87 + 4 x set), then CANCEL
  (40.29 over the array L3[0x208]). Four wins in set == 1730 (and set < 6) set flag 1855 + line 35548 "go see MR.
  EAGUN"; EAGUN's talk_128_logan then gives his award and 1730 + 1. Four wins in an already-open set: 35550 only.

## Round 31 (XD-STORY, -- xd31s): single / double settled; D7_out's holes found

* **Single or double = battle row +0x02** (1 single, 2 double; the sides' +0x01 = 1). Dolphin (kit xd31d, a copy of bfx1;
  0x801C7F50 = 0x3B40018B from b224f, mash A): battle 395 (style 2, ARDOS, six POKeMON) -> "CIPHER ADMIN ARDOS sent out
  SWELLOW and ALAKAZAM!" (frames d395c_p01, d395c). Battle 224 (style 1) is 1 vs 1; the opening sim (4, style 2) is 1 vs 1
  only because each side has one POKeMON. So 429 rows (most story trainers, the colosseums, Mt. Battle) are DOUBLE BATTLES.
* **D7_out's holes**: Dolphin (ck2dol: story 990 poked into open1's w180, floor 89 entry 0 -> d7a) shows stone walls,
  pillars and cliffs there. They ARE in the room DAT (sets 1 + 2 = 48612 indices = the whole .cmdl); 25 of the 47
  materials (render mode 0x00004012: VERTEX colour, ALPHA_VTX, TEX0; opaque) have vertex colours with alpha 0 in places.
  The GX blends only XLU materials, so an opaque one's alpha never shows; the port's opaque alpha cut (0.3, the texture
  cut-out rule) discarded those pixels -> nothing drawn, the clear colour showed through.

## Round 30 (XD-STORY, -- xd30s): D7_out's holes

* D7_out.fsys holds one model (entry 5, type 0x02; the others: 0x1C character table, 0x0E TCOD, 0x0A text, 0x0C, 0x06 collision).
  Its scene_data has 5 sets (joints 16 / 4 / 2 / 8 / 1; sets 3 and 4 animated = the two props), 31 joints, 54 PObjs, 47 textures,
  no 0x10 HIDDEN and no 0x1000 INSTANCE joints; HsdScene decodes all of it (51645 indices) with or without showHidden.
* The room's 47 materials: 41 opaque textured (cull 2), 4 translucent textured, 2 untextured (diffuse 0x05 0x00 0x0F, alpha 0x80,
  render mode 0x60006001). In play the black areas are where nothing is drawn (the clear colour shows through); the floor's
  baked shadows outline buildings that are not in this model. The floor row (rid 89, row 256) names only archive 0x8DC.

## XD-AUDIO-4 (-- xdaud4): the battle's hit sound; a move's sequence clock (MEASURED from Dolphin's sound calls)
Kit scratch_claude/xd/audio1: Dolphin state mv0 (the sim battle) with 0x801860C0 hooked (out/sndlog_m1.txt); the port's
run of the same battle with every sequence's record starts logged (out/log_m4b.txt before, out/log_m4c.txt after).
* THE HIT SOUND: start.dol 0x802154C4 (the hit step; target = 0x801EFCAC(0x11, 0) + 0x648) plays nothing on move-result
  flag 0x40 (missed), else 0x540 / 0x541 / 0x542 / 0x543 for flags 0x41 / 0x42 / 0x43 / 0x45 (first set), else 0x544, by
  0x80185180 with volume 0xFF. 0x801861C4: 0xFF -> 0x64 on a held-voice row (+0x02 bit 0x20, path 0x801864C0), else
  0x7F; an explicit volume is clamped to 0x7F (the sequences' sounds pass 0x7F through 0x801851A0). Dolphin m1: EARTHQUAKE
  "super effective" -> 0x540 (fx 0x81, vol 0x64), the plain hits -> 0x544 (fx 0x85, vol 0x64). The flags read as Gen 3's
  move results from 0x40 (0x41 super effective, 0x42 not very effective; 0x43 / 0x45 not met). Port: Xd19Audio.HIT.
* A MOVE's SEQUENCES (Xd56Timing): the motion-row timing words are HALF TICKS; the attacker's sequence is waited to its
  end marker (Fx8: a record's start + its end ticks) and the damage sequence starts then; the damage sequence keeps
  WzxWalk's shift (records due before 0 push it later) and the hit (sound) is at its aligned point. Record times are whole
  ticks. Fit (Dolphin -> port after): SLUDGE BOMB 0x501 -> 0xFB 2.333 / 2.332 s, -> 0x502 3.370 / 3.354, -> hit 0x544 4.104
  / 4.115; EARTHQUAKE 0x1D9 -> 0x1DA 0.540 / 0.496, -> hit 0x540 1.003 / 1.000; BRICK BREAK 0x3B9 -> hit 1.305 / 1.249.
  (The snag steps keep Xd40Bfx's measured units.) Dolphin's BRICK BREAK on METAGROSS played wzx_kawarawari_damage4
  (0x36D); the port plays wzx_kawarawari_damage (0x364): the damage..damage4 choice is not ported.

## XD-NPCS-1: the save's field snapshot (sub-block 15) and CONTINUE's characters (-- xdnpc1)
- Sub-block 15 of the decrypted slot (length 0xC800; RAM 0x8048A2C0 after CONTINUE) = the field the player saved in:
  header 'ANSW' ... u16 room id at +0x18, then chunks; the 'FLOR' chunk (+0x2305 on the cards seen: 'FLOR', u32 0x5DC,
  u32 0x15, ...) holds the field characters as 0x62-byte records (group u32 = the room's GIRI group, id u32 = REL row,
  position, flags) after the player chars (0x64 / 0x65 / 0x68 / 0x69). Sub-block 1 (trainer) +0x93C holds x, y, z too.
- RAM field characters: [r13 - 0x4264] base, [r13 - 0x4268] count, 0x1B0 each (lookup 0x80297854: +0 active,
  +0x14 group, +0x18 id), +0xC 0x01010001 shown / 0x01000000 hidden, +0x80 / +0xA8 position.
- Dolphin (kit xd/npc1): CONTINUE builds the characters FROM the FLOR records (a record's x edited in the card moved that
  character in RAM); the header's room / magic are not checked. With the FLOR tag cleared the game builds the room from
  its REL rows + setup (D7_out 990: group 0x8DC rows 0 / 1 = the port's two NPCs; M3_shrine_1F 280: group 0x46 rows 0 / 1
  both hidden = the port's none). Cards exported over a base save from another room showed the base save's M5_labo_2F
  characters (group 0x7C0) in every room; GcSave.patch now clears the FLOR tag when it writes an XD room (GcXdField).
- The camera rule (Xd34Cam) at D7_out (44, 16): RAM A 237.591 / B 50 / C 1.593 = the port's 237.59 / 50 / 1.5927.
- CONTINUE's spot = sub-block 1 +0x93C (a card with FLOR cleared and +0x93C = (470, 0, -3) continued at (470, 0, -3));
  GcSave reads it as r.spot and writes it back, GcSavePort maps it to / from the port's at.x / y / z.
- Side effect seen with FLOR cleared: the room's camera rows table ([r13 - 0x4D1C] count) stays 0 after CONTINUE, so the
  camera is a default one (D7_out: A 0, B 30, fov 41.5) until the next floor load; rebuilding the FLOR records for the
  room (instead of clearing the tag) would avoid it - the 0x62-byte record layout is not mapped yet.
