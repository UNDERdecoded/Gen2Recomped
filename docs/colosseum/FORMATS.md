# Pokemon Colosseum: disc and file formats

Structure notes for the Colosseum port (`src/colosseum/`). Nothing here is
game data: no tables, no text, no offsets into specific files. Everything is
read from the player's own disc at run/import time. Sources: public
GameCube documentation (YAGCD), Dolphin's WIA/RVZ notes and junk generator
(CC0), the community's sysdolphin (HAL DAT) knowledge and Colosseum/XD tools
(GoD-Tool) - each point below was checked against the actual USA disc in
round 1 unless it is marked **unverified**.

Status key: **read** = implemented and verified on the disc, **seen** =
structure identified, not decoded yet, **unknown**.

## Disc containers - read

| Container | Status | Notes |
|---|---|---|
| plain `.iso` / `.gcm` | read | 1,459,978,240 bytes, GameCube magic `C2339F3D` at 0x1C |
| CISO | read | 0x8000-byte header: `"CISO"`, u32 LE block size, one byte per block (1 = stored). Stored blocks follow in order; absent blocks are zeros. The user's rip uses 2 MiB blocks, 317 of 697 stored |
| GCZ / RVZ / WIA / NKit | scope only | sniffed and named by `DiscImage.sniff`; see PLAN.md |

`src/colosseum/DiscImage.lua` turns any of the read containers into one
`read(offset, length)` view of the plain disc, straight from the file (no
unpacking to disk). It takes a Lua `io` file or a `love.filesystem` File.

## Disc header and FST - read

Big-endian. 0x000 game code (4) + maker (2), disc number @0x06, version
@0x07; 0x020 game name; 0x420 DOL offset, 0x424 FST offset, 0x428 FST size.
The FST is 12-byte entries (byte 0 = directory flag, 24-bit name offset; a
file has disc offset + size, a directory has parent + end index) followed by
the name table. Colosseum's FST has 1,872 files: everything at the root except two directories, `sound/` (the sample banks) and `movie/` (the videos).
`src/colosseum/GcDisc.lua`.

## Disc identity - read

* **Redump SHA-1** of the plain image is what `GameVersion.colosseum.sha1`
  holds. A scrubbed CISO stores zeros where the retail disc has *junk
  padding*, so hashing it as-is gives a different value.
* **Junk padding**: the mastering tool fills unused space with a lagged
  Fibonacci stream (K=521, J=32, 17 seed words) reseeded every 0x8000 bytes
  from the game code, disc number and sector. It starts at
  `(fstEnd + 31) & ~3` and runs to the first file (and between files where a
  gap is wider than that padding, and after the last file). On this disc there
  is one junk range, between the FST and the first file.
  `src/colosseum/GcJunk.lua` regenerates it; `DiscIdentity.redumpSha1`
  streams the disc, fills the dropped blocks with regenerated junk, and hashes.
* **Quick identity**: SHA-1 of the FST (`GameVersion.colosseum.fstSha1`) -
  instant and identical for every rip of the same disc.

## .fsys archives - read

Every game asset lives in one of 1,852 `.fsys` archives (the rest of the disc
is the DOL, 7 `.samp` sound banks + a `.toc`, 5 `.thp` videos, 6 `.bin`, the
banner). Big-endian:

* header: `"FSYS"`, u32 version, u32 archive id, u32 entry count @0x0C,
  u32 flags @0x10, u32 archive size @0x20, u32 entry-pointer table @0x40,
  u32 name table @0x44, u32 first data @0x48; `"FSYS"` trailer.
* entry (0x50 bytes): u16 id, u8 file type @+0x02, u32 data offset @+0x04,
  u32 decompressed size @+0x08, u32 flags @+0x0C (top bit = LZSS),
  u32 stored size @+0x14, u32 name offset @+0x24, u32 optional full-name
  offset @+0x28 (zero on this disc). Names have no extension; one archive
  often holds several entries with the same name and different types (a room:
  model, collision, script, text, REL).

`src/colosseum/Fsys.lua`.

## LZSS - read

Okumura LZSS: 4096-byte ring starting at 0xFEE, zero-filled; flag byte per 8
items LSB first, 1 = literal, 0 = 2-byte reference (`pos = b1 | (b2 & 0xF0)
<< 4`, `len = (b2 & 0x0F) + 3`). Stream header (16 bytes): `"LZSS"`, u32
decompressed size, u32 stored size incl. header, u32 0.
`src/colosseum/Lzss.lua` has an FFI path and a pure-Lua path with identical
output, and a simple compressor (for tests and the future editor).

Measured on the disc (LuaJIT desktop, JIT on): every entry of every archive
(5,529 entries, 367 MB stored -> 625 MB) decompresses in about 4 s with
FFI (~150-180 MB/s); the pure-Lua path runs ~60 MB/s.

## File types inside .fsys

The type byte at entry +0x02. Names are the community's names for them;
what each is was checked by content on this disc.

| Type | Count | What | Status |
|---|---|---|---|
| 0x02 | 178 | room / map model (HAL DAT, root `scene_data`) | **read** (geometry + textures) |
| 0x04 | 1,100 | object / character / effect model (HAL DAT, `scene_data`) | **read** |
| 0x06 | 124 | room collision (`.ccd`) | **read** (structure; surface attributes not interpreted) |
| 0x08 | 78 | music sequences (`*_song`) | seen |
| 0x0A | 168 | message tables (`.msg`) | seen |
| 0x0C | 162 | fonts (`.fnt`) | seen |
| 0x0E | 175 | room scripts (`.scd`) | seen |
| 0x12 | 1,487 | 2D textures / UI images (GTX-like) | seen |
| 0x14, 0x24 | 54 | particle systems (`GPT1`) | seen |
| 0x18 | 160 | cameras (HAL DAT, `scene_data`): event / cutscene cameras (intro, news, carpet rides; 40 distinct names), not the field camera | seen (container reads) |
| 0x1C | 169 | REL modules (`.rel`): per-room placements (164 room RELs), `common_rel` tables | **read** (room tables, the character table) |
| 0x1E | 527 | Pokemon models (`.pkx`: header then HAL DAT) | **read** |
| 0x20 | 1,098 | move animations (`.wzx`: header then HAL DAT) | seen |
| 0x00, 0x22, 0x26 | 49 | misc. binary blobs (card data, debug menu, one room extra) | unknown |

Round-1 decode sweep: all 1,805 `scene_data` models (types 0x02, 0x04, 0x1E)
decode without an error. The textures they reference use CMPR (most), C8,
RGB565, RGBA8, C4, I8, RGB5A3, IA8 and I4.

### HAL DAT (sysdolphin) - read

0x20-byte header: file size, data size, relocation count, root count,
reference count. Data block at 0x20 (its pointers are offsets from 0x20);
then the relocation table (u32 per pointer slot), the root and reference
tables (u32 offset, u32 name offset), the names. Colosseum models have one
root, `scene_data`. `src/colosseum/HalDat.lua`.

### Scene / model graph - read (bind pose)

`scene_data` -> NULL-terminated list of model sets -> each
`{JObj*, AnimJoint**, MatAnimJoint**, ShapeAnimJoint**}`.

* **JObj** (0x40): flags @0x04, child @0x08, next @0x0C, DObj @0x10,
  rotation / scale / translation (floats) @0x14/0x20/0x2C, inverse bind
  matrix (3x4) @0x38. Local matrix = T * Rz * Ry * Rx * S. Flags in use:
  0x10 hidden (helper boxes - not drawn), 0x20 particle and 0x4000 spline (the
  DObj slot is something else), 0x1000 instance (child points at a shared
  joint).
* **DObj**: next @0x04, MObj @0x08, PObj @0x0C.
* **MObj**: render mode @0x04 (bit 30 = translucent), TObj @0x08,
  material @0x0C (ambient, diffuse, specular RGBA8, alpha f32, shininess).
* **TObj**: next, texmap, coord source, rotation/scale/translation, wrap S/T
  @0x34/0x38, repeat S/T u8 @0x3C/0x3D, flags @0x40 (blend mode), image
  @0x4C, palette @0x50. **Unverified**: how repeat/scale combine into the
  texture matrix, multi-texture blend flags, environment/reflection maps.
* **ImageDesc**: data*, u16 width, u16 height, u32 GX format.
  **TlutDesc**: data*, u32 GX palette format, u16 entry count.
* **Room props (round 8)**: a room DAT (type 0x02) holds several model
  sets: one or two big ones (the room: 100-280 joints) and SMALL SETS with
  their own AnimJoints - every automatic door is a set of 2-4 joints with
  two clips of 19-20 frames (clip 1 opens it, clip 2 closes it; sliding
  doors move a joint, swinging ones turn it), a few are other props (70+
  frame clips). 243 prop sets on the disc (at most 24 joints, at least one
  AnimJoint: `RoomProps.lua`). A door set's centre lies next to the
  trigger plane of its door row (interaction table, method 2), which is how
  the field pairs them (nearest within 45 units). The big sets' own
  AnimJoints (4-17 animated joints: fans, water) stay unread.
* **PObj**: next @0x04, vertex attribute list @0x08, u16 flags @0x0C,
  u16 display-list size in 32-byte units @0x0E, display list @0x10, and @0x14
  either a joint (rigid) or an envelope list (flags & 0x3000 == 0x2000).
  0x1000 = shape animation (**unverified**). Bits 14-15 are the GX **cull
  mode** (round 4): 0x4000 front, 0x8000 back (25,596 PObjs cull back,
  2,763 none, 15 front). GX's front faces wind clockwise -- the opposite of
  GL's: drawn with the winding reversed, characters render inside out and
  room floors vanish. The importer splits materials by it (`.cmdl`
  material flags bits 12-13, cacheVersion 3).
* **Vertex attributes** (0x18 each, ends at attr 0xFF): GX attribute,
  index type (direct / 8-bit / 16-bit index), component count, component
  type, fraction bits, stride, data*. Colours have their own component types
  (RGB565 .. RGBA8).
* **Display list**: GX draw commands (0x90 triangles, 0x98 strip, 0xA0 fan,
  0x80 quads, low 3 bits = vertex format), u16 count, then per vertex one
  index per attribute.
* **Envelopes** (skinning): list of envelopes, each a NULL-terminated list
  of (JObj*, f32 weight). A vertex's PNMTXIDX / 3 picks the envelope.
  **Two vertex spaces** (round 3, checked on the field NPCs and Pokemon):
  an envelope of ONE joint at weight 1.0 holds vertices in that joint's
  LOCAL space (the joint matrix alone places them); an envelope of several
  joints holds model-space vertices, placed by sum(weight * world *
  inverseBind). Rigid PObjs (type 0) are local to their JObj, or to the
  JObj at PObj+0x14 when set.
* **Inverse bind** (JObj+0x38) inverts the BIND pose, which is not always
  the JObj rest TRS: most humans match (rest = bind), some Pokemon do not
  (Torchic: 28 of 38 skinned joints differ - the rest pose has the body
  moved and turned). Joints without an inverse bind are not envelope
  targets. The skinning matrix is animatedWorld * inverseBind.
* **Scaling is classical**: local = T * Rz * Ry * Rx * S, and a parent's
  scale reaches its children (checked: the inverse binds of children of
  scaled joints match classical, not segment-scale-compensated, matrices).
* **JObj flag bits seen**: 0x10 hidden, 0x20 particle, 0x1000 instance,
  0x4000 spline, 0x00200000 / 0x00400000 / 0x00600000 IK joint 1 / joint 2
  / effector (the field NPCs' legs: hip, knee, foot effector, with IK
  target joints whose translation is animated). Round 4: the field
  characters' legs carry NO rotation keys -- their walk / run clips move
  the IK targets only. Chain found by the flags: joint 1 (hip) -> its
  child joint 2 (knee) -> the knee's children: the effector (flag
  0x600000) and the end (the longest bone: the ankle). The target is the
  joint whose REST WORLD position equals the effector's rest translation
  (true on every field model checked). `SkeletonIK.lua` solves a two-bone
  IK (end -> target + the rest end-to-target offset, knee bending toward
  the model's +z); HSD's own solver (RObj hints at JObj+0x3C) is **not
  decoded**.

### Joint animation (AnimJoint / AObj / FObj) - read

`scene_data` model set +0x04: NULL-terminated list of AnimJoint trees, one
per clip. `src/colosseum/HsdAnim.lua`.

* **AnimJointDesc**: child @0x00, next @0x04, AObjDesc* @0x08, RObj anim
  @0x0C, flags @0x10. The tree walks like the JObj tree (node, child
  subtree, next), one node per joint - joint *n* of the walk animates joint
  *n* of the depth-first JObj order.
* **AObjDesc**: u32 flags (bit 29 loop), f32 end frame, FObjDesc*, object id.
* **FObjDesc**: next, u32 data length, f32 start frame, u8 track type
  (1-3 rotation x/y/z in radians, 4 path, 5-7 translation, 8-10 scale),
  u8 value format, u8 slope format, data*. Format byte: bits 5-7 type
  (0x00 f32, 0x20 s16, 0x40 u16, 0x60 s8, 0x80 u8), bits 0-4 fraction bits.
* **Key stream** (multi-byte values LITTLE-endian): a header byte, op in
  bits 0-3, node count - 1 in bits 4-6, further count bits in 7-bit
  continuation bytes when bit 7 is set; then per node the value (not for
  SLP), the slope (SPL, SLP) and the wait to the next key as a 7-bit varint
  (CON, LIN, SPL0, SPL). Ops: 1 CON (step), 2 LIN, 3 SPL0 (hermite, slope
  0), 4 SPL (hermite, slope), 5 SLP (changes the slope of the current
  segment), 6 KEY (value, no wait). A segment interpolates with the op of
  the key that ends it; hermite slopes are per frame.
* **Start frame**: keys run from time 0; the clip's frame 0 is key time
  `start` (checked: tracks with start S end near S + end frame). Some
  Pokemon clips cut one long timeline this way.
* Survey: all 14,715 clips of the 1,805 models decode without an error
  (11.5 M keys; ops LIN/SPL dominate). Pokemon .pkx carry 2-16 clips (most
  8-10), field NPCs 5-15. Which Pokemon clip is the idle / attack / faint
  is **unknown** (the .pkx header words at 0x18-0x20 look like clip
  numbers; unverified); the viewer defaults to the first clip of 30+ frames.
* Material animation (MatAnimJoint, +0x08: 506 of 527 .pkx, 196 rooms) and
  shape animation (+0x0C, unused on the disc) are **not decoded**. Models round 2: material animation read - "Material animation, eye clips ..." below.

### Materials (TObj / PE) - partly read

Survey over all 33,331 material uses (round 3):

* TObjs per MObj: 0 (5,818), 1 (26,504), 2 (936), 3+ (79).
* TObj flags @0x40: bits 0-3 coordinates (0 UV 27,817; **1 reflection**
  743; 2 highlight 73), bits 4-8 light map (0x01 diffuse almost always;
  0x08 "ext" on 820 - the second layer of a two-texture material), bits
  16-19 colour op (4 modulate 19,504; 3 blend 8,463; 7 add 514; 1/2 alpha /
  RGB mask), bits 20-23 alpha op, bit 24 bump (129).
* The usual two-texture material is a UV base map (modulate) plus a
  reflection map added on top (the tower statues, the domes). Some
  materials have only a reflection map and no TEX0 attribute at all (they
  drew solid black when the first TObj was taken as a UV map).
* **Texture matrix verified**: uv' = uv * (repeat / scale) - the tiled tower
  floor and the D1_out sky only tile right with it; translate is stored
  and applied as -translate * scale (order **unverified**: no visible case
  differs yet); rotation unused (0 on the disc).
* PE descriptors (MObj+0x14) on 2,748 materials: blend src/dst, z/alpha
  compare - **not used yet** (translucency comes from render mode bit 30
  and material alpha).
* TEV descriptors (TObj+0x58) on 2,769 TObjs: **not decoded**.

* Round 18: the TObj's flags >> 16 & 0xF is its COLORMAP (how the map
  meets the colour before it: 0 none, 1 alpha mask, 2 RGB mask, 3 blend, 4
  modulate, 5 replace, 7 add); RGB mask on a black constant colour draws
  the texel's colour with its brightness as coverage (the PC model's light
  strips). The MObj's +0x10 PEDesc (+4 blend type, +5 / +6 factors) is null
  on every model of the disc. The cmdl keeps both in the material's spare
  word. A CMPR block in its three-colour mode makes index 3 transparent.

### Lights and fog (scene_data) - partly read

* scene_data +0x08: NULL-terminated list of light sets -> LObjDesc:
  u16 flags @0x08 (bits 0-1 type: 0 ambient, 1 infinite, 2 point, 3 spot;
  0x04 diffuse, 0x08 specular), u16 attenuation flags @0x0A, RGBA @0x0C,
  position WObj* @0x10 (WObj: position f32 x3 @+4), interest WObj* @0x14.
  Characters and Pokemon: one ambient + three infinite lights (direction =
  towards the WObj position). Rooms: an ambient, one black infinite light
  and point lights (attenuation **unknown**).
* scene_data +0x0C fog: on 797 object models, 74 .pkx, 30 camera DATs and
  1 room - layout **unknown**; room fog probably lives in the camera DAT
  or the REL.

Not decoded yet: material and shape animation, TEV/PE, fog, LOD.

### GX textures - read

`src/colosseum/GxTexture.lua`: I4, I8, IA4, IA8, RGB565, RGB5A3, RGBA8,
C4, C8, C14X2, CMPR, with IA8 / RGB565 / RGB5A3 palettes, into RGBA8.
Tiled: blocks row-major (8x8 for 4-bit, 8x4 for 8-bit, 4x4 for 16/32-bit;
RGBA8 blocks are an AR half then a GB half; CMPR is 8x8 tiles of four
DXT1-style 4x4 sub-blocks, big-endian colours, MSB-first indices).

CMPR is DXT1/BC1 in another byte order: swapping each sub-block's two
colours to little-endian, reversing the 2-bit index order in each row byte
and placing the sub-blocks row-major gives a DXT1 image that decodes to the
same pixels (checked on invented blocks against the GX decoder; the disc's
CMPR textures are cached this way and render as before;
`src/colosseum/TexCodec.lua`).

### .pkx (Pokemon models) - read (model part)

A 0x40-byte header (Colosseum; XD's is longer - **unverified**) then a HAL
DAT. The header carries per-species model parameters (**unknown** fields:
u32 DAT size @0x00, a size of trailing data @0x04 on a few, words at
0x18-0x20 that are small clip numbers on Pokemon and -1 on trainers).
Round 17: the header's fields and the motion table after the DAT are in
"The summary's POKeMON picture" below.
74 of the 527 .pkx are **trainer battle models**, named `<class>_aN`
(`agent_m_a3`, ...); the rest are Pokemon (`rare_*` = shiny variants,
`unknown_*` = the Unown letters).

### .wzx (move animations) - partly read (round 32)

Round 1's "0x40-byte header then a DAT" was wrong. From start.dol's effect
manager (`src/colosseum/WzxFormat.lua`):

* **The sequence table** 0x803727C8: 12-byte rows (u32 archive id, u32 the
  loaded file, u32 -) indexed by the effect id (kind 4 of 0x801DDC10). The
  evolution scene's ids 0x4A / 0x5E / 0x5B / 0x5C / 0x5D are
  `wzx_evolution_start` / `_end` / `_cancel_a` / `_b` / `_c`.
* **A file** (parsed by 0x801DC014): a record header, the sequence header,
  then (count - 1) records, each a record header and a body by type (jump
  table 0x80372760, types 0-6).
* **Record header** (0x801DC46C; 0x70 bytes, 0x6C when +0x68 is 1): +0x00
  id, +0x04 type, +0x08 / +0x0C two words, +0x10 .. +0x18 three words,
  +0x1C the number of key times used, +0x20 sixteen s32 key times (frames,
  scaled by a speed factor at load), +0x60, +0x64, +0x68 mode (2: one more
  word at +0x6C).
* **Sequence header** (0x801DC5F0): +0x00 kind, +0x04 record count + 1,
  +0x08 flags, +0x10 mode (1: 0x10 bytes; 2: 0x14; else a block of +0x14
  bytes at the next 32-byte boundary after +0x37 - a HAL DAT loaded into
  bank 20000).
* **Type 2** (0x801DCBC8): a model scene. Body +0x00 attach (-1 none),
  +0x04 / +0x0C two 0 / 1 flags, +0x08 / +0x10 / +0x14 / +0x18 words, +0x1C
  the DAT size; the DAT (an ordinary `scene_data` DAT: joint trees with
  animated joints, materials, textures) starts at the 32-byte boundary at
  or below body + 0x43.
* **Type 1** (a value: +0x00 mode 0 random / 1 int / 2 float / 3 a list of
  +0x04 8-byte entries, 0xC bytes), **type 3** (0x801DCAA0: a bank of +0x08
  bytes after a 0x10 / 0x14 header - particles, 0x80101244), **type 4**
  (0x801364A8: thirteen effect commands, sizes by kind - **not read**),
  **types 5 / 6** (small words).
* What a file holds: the evolution sequences have 1-3 type-2 scenes each
  (rings, spirals, a light burst); the battle moves looked at (psyche,
  psycho, nenriki, hinoko, denkishock) have **no** type-2 records - their
  effects are particles (type 3) and commands (type 4), not ported.

### Battle moves' sequences, particle banks (start.dol, .wzx) - partly read (round 33)

`src/colosseum/Wzx33Import.lua`, `battle/Wzx33.lua`.

* **The move -> sequence table** (found by its reader 0x801DDC10: `mulli
  r7, r6, 0x1C`, the base from a lis / addi pair, the count from an r13
  slot; 0x8036E150 and 356 rows on the USA disc): 0x1C-byte rows by move
  id, +0x00 the key (2000 + the move, the move row's own field), then
  three pairs (u32 archive id, u32 file = entry << 16 | 0x20 << 8) for the
  kinds 1 / 2 / 3 (0x801DDEE4 names kind 1 the attack's range of sequence
  ids, kind 2 the damage's; kind 3 was empty on the rows looked at). The
  archive id is the `wzx_*` fsys's own id.
* **Type-3 records** (0x801DCAA0): body +0x00 / +0x04 two words (kept by the
  run-time record at +0x80 / +0x84), +0x08 the bank size, +0x0C a mode (3:
  a 0x14-byte head, else 0x10), then the bank, loaded into bank 20000 by
  0x80101244 (a copy into memory from 0x800F9418, the object registry - round 34; the
  parse is sysdolphin's particle code, **not traced**). The
  parser shares an earlier record's bank when the run-time record's +0x18
  is set (how that maps to the file: **unverified**; every bank seen is
  inline).
* **The bank** ("GPT1", structure as observed): +0x04 the particle part's
  offset, +0x08 the texture part's offset, +0x0C / +0x10 sizes. The
  particle part: u16 generator count, u16 a second count, then offsets
  (the generators' layout and programs: **not read**). The texture part:
  u32 group count, u32 group offsets (from the part); a group: u32 image
  count, u32 GX format, u32 palette format, u32 width, u32 height, u32 -,
  then u32 image offsets (from the group).
* **Type-4 records** (0x801364A8): a command kind (0..12, a jump table) and
  a frame time scaled like the key times; the bodies' fields: **not read**.

### Event rooms, the map loader's script references (start.dol) - read (round 34)

`src/colosseum/Ev34Import.lua` (import), `field/Event34.lua` (run time).

* **An event room** (`*_ev_*`: the train rides) is an archive with a room
  script (0x0E) and one scene DAT (0x02) and NO room REL (no entries,
  characters, collision). It has a floor row like any room (its own floor
  id); its row names Sound / Modify / Pre / Main / Post as functions 1 / 2 /
  3 / 5 (or 6) / 4 (rooms: 0 / 1 / 2 / main / 3). The scene DAT holds two
  model sets with one AnimJoint each (the place, the train: the same
  length), material animations, the camera set (with its animation) and
  light sets.
* **The map loader** (0x80114AE0, "floorReadMapPostFunc") registers the
  scene's parts in the object registry (0x800F9418 adds a 0x14-byte entry:
  +0x04 the object, +0x08 the owner, +0x0C the reference; 0x800F9318 /
  0x800F92D4 look one up) under file id << 16 | kind << 8 | n:
  kind 0x10 = model set n (scene_data +0x00, 0-based), 0x16 = light set n
  (+0x08), 0x18 = the camera (+0x04), 0x1A = the fog (+0x0C). Scripts pass
  these references to natives.
* **Natives on them**: 114 (ref, on) a model set shown / hidden; 115 (ref,
  clip, frame, loop) play its clip from a frame; 117 (ref, wait) wait for
  the clip's end (wait = 0: "has it ended"); 190 / 191 / 193 the same three
  for a light set (its LightAnim: +0x04 the AObjDesc, +0x08 / +0x0C the
  position / interest WObjAnims); 70 (scope, id, 1, ref, joint) a character
  rides a model set's joint (59 / 60 then set his offset / turn there); 42 /
  46 the camera (round 8).
* The train room (M4_train_1F) reads native 94 (the floor the change came
  from) in its Pre to know which station it is at.
* **Correction to round 33**: 0x800F9418 is the registry's add, not the
  GPT1 parser. The particle system is sysdolphin's (its source names in
  start.dol: particle.c, psinterpret.c, generator.c, "psInitDataBanks:
  unknown version"); its bank parse and command interpreter are **not
  traced**.

### Particles: the GPT1 particle part and its interpreter (start.dol: sysdolphin) - read (round 35)

`src/colosseum/Ps35.lua` (run time, pure), `Ps35Import.lua` (import),
`render/Ps35Draw.lua`, `battle/Ps35Battle.lua`, `field/Bike35.lua`.

* **The bank load** (0x8016A17C, psInitDataBank; relocation 0x8016A2D0):
  bank number < 0x40. The particle part: u16 version at +0x00 - 0, or 0x40
  .. 0x43 (else "psInitDataBanks: unknown version"). Version 0: +0x04 the
  row count, row offsets from +0x08. Versions 0x4x: +0x04 a count, +0x08 a
  total, offsets (from the part) from +0x0C; the row table starts `count`
  rows before +0x0C, so rows count .. count + total - 1 are the file's.
  Run-time tables (base 0x804527C8): +0x000 the reference table per bank,
  +0x100 form groups, +0x200 texture groups, +0x300 rows, +0x400 the
  texture group count, +0x500 the row count. Texture part relocation: per
  group +0x00 image count, +0x04 format, +0x14 / +0x16 palette words,
  +0x18 image offsets. **Correction to round 33**: the part's head is u16
  version, u16 (unused here), not "u16 generator count, u16 second count".
* **A row = a generator descriptor** (0x80173718, the generator set-up;
  0x40 links x 64 banks): +0x00 u16 type (low 4 bits the shape 0..8), +0x02
  texture group, +0x04 u16 the generator's life, +0x06 u16 the particles'
  life, +0x08 u32 kind bits (1 gravity, 2 friction, 4 tornado, 0x100 start
  full ...), +0x0C gravity, +0x10 friction, +0x14 / +0x18 / +0x1C velocity,
  +0x20 radius, +0x24 angle, +0x28 rate (< 0: that many per frame, else
  rate x random), +0x2C size, +0x30 / +0x34 / +0x38 the shape's
  parameters, +0x3C the particle program (bytes).
* **The generator's frame** (0x8017424C): the rate accumulates, the
  integer part is emitted; the generator's life counts down, a generator
  with live particles waits (rate 0, life 1). Shapes: 0 / 3 / 4 a disc
  (radius, angle cone; 3 / 4 square-root radius), 1 a line, 2 the
  tornado, 5 a box, 6 / 7 cone / cylinder (height = parameter 3), 8 a
  sphere.
* **A new particle** (0x80169B40): life + 1, a wait of 1 when it has a
  program, primary colour 255 x 4, environment colour 0 x 4, then the
  program runs at once. Particle record (0x94 bytes): +0x04 kind, +0x08
  bank, +0x09 texture group, +0x0A frame, +0x0C size count, +0x0E / +0x10
  colour counts, +0x12 / +0x16 the two colours, +0x1A wait, +0x1C loop
  count, +0x20 program, +0x24 position in it, +0x26 mark, +0x28 loop
  start, +0x2A life, +0x2C velocity, +0x38 gravity, +0x3C friction, +0x40
  position, +0x4C size, +0x50 rotation, +0x5E spin count, +0x60 size
  target, +0x64 / +0x68 spin, +0x6C / +0x6E colour remains, +0x70 / +0x74
  colour targets, +0x8C the generator, +0x90 a callback.
* **The program** (0x8016F500): a byte < 0x80 is a wait (low 5 bits, one
  more byte when 0x20 is set) or, 0x40..0x7F, a texture frame (one byte).
  >= 0x80: 0x80 / 0x88 / 0x90 / 0x98 + xyz bits set / add position /
  velocity (a float per bit); 0xC0 / 0xD0 + rgba bits the primary /
  environment colour over a count; other bytes one command each through
  the jump table 0x8036BFE0 (65 of 128 entries used): 0xA0 / 0xAC size,
  0xA2 gravity, 0xA3 friction, 0xA4 / 0xB9 / 0xF1 / 0xF2 / 0xAA a child
  particle, 0xA5 / 0xEF / 0xF0 a child generator, 0xA6 life, 0xA7 a kill
  chance, 0xA8 a random offset, 0xA9 / 0xBD / 0xBE / 0xAB velocity, 0xB6 /
  0xED / 0xF3 rotation and spin, 0xBA / 0xBB / 0xE0 / 0xE9 random colour
  steps, 0xBC a random frame, 0xFA / 0xFB loop, 0xFC / 0xFD mark / jump,
  0xFE / 0xFF end; render-state bytes (mirror, near filter, edges, flips,
  palette, trail, alpha compare, JObj links, AppSRT 0xF4..0xF7) are read
  and kept. Counts: 0x801735BC (one byte, two when the top bit is set);
  floats: 0x801735EC (four bytes, big-endian, unaligned). After the
  program: life - 1; gravity (vel.y -= g), friction (vel *= f), pos +=
  vel; or the tornado (0x801723C4, an orbit round the generator: **not
  read**).
* **The bike's effect**: 0x80025F84 gives the rider the bank 0x0C831400
  (world_map `bike_effect_poke`, file type 0x14) through 0x800E3C08 (a
  character's +0x144); which of its generators a motion starts is
  0x800ED1CC's table (**not read**).
* **Type-3 records' two body words** (+0x00 / +0x04) are imported, their
  meaning is **not read**.

### The battle camera (start.dol) - found, partly read (round 35)

* **Where**: not in the `_bf` stage modules and not in the move -> sequence
  table: the battle effect SEQUENCES drive it. A sequence starting
  (0x801DBCCC) with its byte +0x16 set calls 0x801D30BC (handler, sequence).
* **Camera-animation shots**: a sequence with an archive (+0x18) and a
  camera reference (+0x20) plays that camera animation (0x80176C78) placed
  at the acting POKeMON (0x800E3D98 its position, 0x800E3D6C its turn,
  sequence flags +0x08 bits choose position / turn / scale; flag 0x4000 adds
  a height from the model 0x800E3C5C).
* **Procedural shots** (no camera reference): a mode mask from the sequence
  flags (+0x08 bits 0x200000 / 0x200 / 0x400000 / 0x400 / 0x800 / 0x1000)
  and the number of active battlers (0x801C2AE8: 1 -> 0x10, more -> 1),
  then 0x801D4FB8 fills the shot record (0x804573A0): +0x04 / +0x08 a
  distance pair scaled by the model's size (0x800E3C5C +0x28), +0x0C /
  +0x10 an angle pair by mode bits 1 / 2 / 4 / 8 / 0x10 and the battler's
  slot (+0x10: -2 .. 3), +0x14 the battler's turn, +0x18 / +0x1C model
  height limits, +0x20 / +0x24 a second pair by mode bits 0x20 / 0x40 /
  0x80 (all constants in the r2 area 0x804836A0 - 0x54B0 .. - 0x53C8);
  0x801D4DA0, 0x801D349C (it calls the camera's eye / target / roll
  setters 0x801767E0 / 0x80176868 / 0x80176758) and 0x801D44C4 build the
  shot; camera type 7 (0x80177A44). **Not ported** (round 36).
* **The camera module** (0x80179BEC init; state through r13 - 0x7BE0 at
  0x80452EC8, 0xFC bytes): +0x00 type, +0xD8 / +0xE4 / +0xF0 the offset
  animation's position / rotation / scale (0x80176658 / 0x8017662C /
  0x80176600), type names "TargetFollow", "Offset Anime" (0x80273DF8).
* **Field cutscenes in code**: 0x8008C7B0 .. 0x80092B2C (about thirty
  functions) each play a scene archive's camera (0x80176E0C) and wait for
  it (0x80176B48, "cameraWaitSyncAnime()") - not battle.

### The battle camera (start.dol) - read and ported (round 36)

`src/colosseum/Cam36Import.lua` (import), `battle/BattleCam36.lua` (the
code), `battle/Cam36Battle.lua` (who starts a shot). Corrections to round
35 marked.

* **The sequence head keeps the shot's inputs** (0x801DC5F0, the run-time
  sequence): +0x08 the flags (mode <= 3 adds 0x78; mode <= 5 clears 0x8000
  .. 0x100000), +0x16 = 1 (every sequence calls 0x801D30BC), +0x17 the
  effect joint row (2, or the head's word +0x0C in mode 5), +0x18 / +0x20
  the camera reference: a head with a DAT (+0x14 bytes) loads it into bank
  20000 and registers its `scene_data` camera (0x801012E8, "loadCamera").
  133 of 1,091 heads carry one (ball in / open, trainer entries, intros,
  weather, a few big moves); the rest are procedural.
* **The handler** (the battler's effect object): +0x00 / +0x04 its registry
  reference, **+0x10 the model's SIZE CLASS** (-2..3; round 35 called it a
  slot), +0x24 the character, +0x2C the motion rows (0xD4-byte copies of
  the .pkx 0xD0-byte rows, 0x801DD5E8: +0x00 the timing count, +0x0C the
  timings, +0x4C .. +0x88 joint words), +0x32 the current motion, +0x70
  species / model id, +0x75 1 = a POKeMON (0x801DE190) / 0 a trainer
  (0x801DE418), +0x76 the side (-1 when the battler record's +0x0E is set).
* **The character's box** (+0x4C, 0x800E3C5C): +0x10 min, +0x1C max, +0x28
  extent - grown from the drawn vertices (0x800EB464 -> 0x80191358).
* **The camera module**: type 7 = an orbit (base +0x1C, target offset
  +0x28, eye +0x04, rotation +0x10 (+0x14 yaw), height +0x40, distance
  +0x44, fov +0x48; eye = base + RotY(yaw)(0, h, d)); four tweens (flags
  +0x4C..+0x4F: base, target, eye, rotation; seconds = frames / 60); while
  the eye tweens, h / d / yaw follow it. Setters 0x801767E0 distance,
  0x80176868 height, 0x80176758 yaw, 0x801766A8 fov (clamped by r2 -
  0x5F78 / - 0x5F74) (**correction**: round 35 named them eye / target /
  roll). Type 8 plays a camera animation at rate 0.5 (0x800D18FC) and
  places eye and interest by scale (+0xF0), RotX*RotY*RotZ (+0xE4),
  mirror bits (+0x03: 1 / 2 / 4 = x / y / z) and position (+0xD8). The
  follow (0x8017865C) puts the base at the battler, the target at a joint.
* **0x801D30BC**: with a camera reference: the animation at the battler
  (position, turn, scale = the size class's factor 0x801DABAC; flag 4
  zeroes them, flag 0x4000 adds the box centre; the -1 side mirrors z).
  Else: mode = flags 0x200000 -> 2, 0x200 -> 4, 0x400000 -> 4 / 8 by the
  battler's z; 0x400 / 0x800 / 0x1000 -> 0x20 / 0x40 / 0x80; no sequence
  -> 4; a trainer's POKeMON count (the 4-entry table 0x80456DE8, +0x0C)
  1 -> 0x10, more -> 1. Then 0x801D4FB8 (distance / height / angle pairs
  from the mode, the class and the box), 0x801D4DA0 (the kind: flag 1 ->
  5, else bits 8 / 0x10 / 0x20 / 0x40 = kinds 3 / 0 / 1 / 2, equal chances,
  never the last kind), 0x801D349C (0 a dolly in / out 0x801D3F7C, 1 a
  sideways truck at yaw 0, 2 a pan between two yaws, 3 a held shot, 4 a
  wide shot at 110, 5 a class-scaled shot at 45 degrees; the move lasts
  the motion row's timing count - 2, doubled for trainers), 0x801D44C4
  (the fov that frames the box at the shot's distance, clamped 15..85, a
  profile per zoom bit; kinds 1-3 a two-segment zoom from the timeline
  tables 0x80371F60 (8 rows, other motions) / 0x803721C0 (13 rows, motions
  8 / 9): 0x4C-byte rows = a weight and two 0x24-byte segments {type,
  length bits (1: 12, 2: 20, 4: 45, 8: the span; chances +0x08..+0x10),
  first profile, profile, anchor}).
* **Every frame** (0x801D2D28): the target tweens to the effect joint
  (r2 - 0x54C0 s), the zoom counter runs; a shot without a sequence ends
  when its tweens end.
* **The idle camera** (0x801C2D80): no shot -> every 200 ticks, half the
  time (r2 - 0x5748), a shot without a sequence at a random battler
  (trainers and POKeMON), never the one before.
* **Not read**: seq +0x2C / +0x2E (special cases), model 0x13A's kind 4,
  0x801C3B80's scale, which events start which ball sequence.

### Battle sequences by event (start.dol) - read (round 37)

`battle/Cam37Battle.lua` (on round 36's camera).

* **Kind-4 sequences**: 0x801DDEE4 finds a sequence's file: kinds 1..3 a
  species' row (0x80373750, 16-byte rows: u8 a variant, u16 the model id,
  u16 the sequence number, two words: archive, file) or the move table;
  kind 4 (the battle's own events) a 0x0C-byte row by number at 0x803727C8
  (u32 the wzx archive id, u32 the file, u32 a third word). 0x801DDD28
  (handler, number, kind) loads a sequence onto a battler's handler (a list
  at +0x68 keyed by +0x2C number / +0x2E kind), 0x801DA9E8 starts it,
  0x801DA94C answers "still playing", 0x801DA8C4 removes it.
* **A sequence's start** (0x801DBCCC -> 0x801DD100) sets the handler's
  current motion (+0x32) to the record's motion byte (+0x0C) - the throw
  sequences' heads carry 1 = the throw motion, wzx_win 5, wzx_lose 10.
* **The ball's sequences** come from the ball's 0x30-byte row (0x80142CF4
  fields 0x0D..0x16 -> 0x80143DA0: rows at 0x80367AF0 by the ball kind):
  +0x04 in, +0x08 open, +0x0C out, +0x10 down-in, +0x14 throw, +0x18 ..
  +0x24 the snag's (attack, land, miss, shake).
* **Who starts what**: the send-out 0x80208C18 (phases 0..5 from the
  battle intro 0x8020CA98 and the switches): load open + out (+ the shiny
  sparkle), start OPEN, wait, start OUT; the recall 0x80208ED0 uses IN;
  0x8020912C / 0x80208028 / 0x80207C6C use DOWN-IN; the trainer's throw
  0x801FBC20 THROW; the snag 0x801FBAD4 / 0x802087C0 the snag rows;
  0x801FB974 / 0x801FBA24 the hit (noeffect_damage / damage); the status
  calls 0x8021DF80 .. (konran, noroi, akumu, meromero, nemuri, mahi,
  koori, yakedo ...); 0x80221104 the weather and the end-of-turn ones;
  0x8022E6F0 the Shadow look (dark_pokemon_look).
* **The battle's end** (0x8020B330): result 2 (the player won): the foe
  trainer's handler (0x801FB1C0 field 0x4C) loads wzx_lose, a fanfare
  (0x3F5), then plays it under the trainer's defeat line; result 3 (the
  player lost): wzx_win under the trainer's winning line.

### The Shadow POKeMON Lab: DNA samples and the DNA lock (start.dol) - read and ported (round 37)

`src/colosseum/Lab37Import.lua`, `field/Lab37.lua`.

* **NATIVE 203** (box, item, qty), 0x80115E04: writes a treasure box row's
  content (+0x0C) and quantity (+0x01). The lab's floors call it at every
  floor load for the three boxes of the set the lab gate's scene picked.
* **The set**: D1_out's scene picks one of four flags at random (2851 /
  2852 / 1111 / 1112: which boxes show) and three distinct items from a
  local list of nine for the values 1113 / 1114 / 2721 (the samples).
* **NATIVE 205** (item), 0x801C8834: a DNA SAMPLE (0x200 .. 0x211) -> a
  POKeMON through a jump table (lis / addi r3 = the table; each case `li
  r31, species`); 0 for any other item. The analyzer's line prints it
  (native 132 code 0x4E).
* **NATIVE 204** (a, b, c), 0x801C8688: the same mapping for the three
  values, then 0x800884BC: the three POKeMON are stored (0x803FB2F8), each
  must be one of the 3 x 3 grid's (0x8026F488, nine u16; else 2); then
  scene 0x387 runs (0x800FF730: its row's +0x34 = common script function
  0x14 -> native 206 -> 0x80088428: sounds 0x27 / 0x28, the event camera
  0x62D in / out, the lock screen 0x80087C64); 204 returns 1 when the
  screen returned 0.
* **The lock screen** (0x80087C64): a cursor on the grid (column, row)
  starting at (1, 1); pad bits 1 / 2 rows -1 / +1, 4 / 8 columns -1 / +1
  (kept inside), each move waits for the cursor model's clip; A (bit 0x10)
  marks the cell (sound 0x3C6 if marked) and lights lamp n; on the third
  mark the three marked POKeMON are counted against the stored three (any
  order): 3 -> sound 0x4A1, wait, return 0; else sound 0x26, wait, every
  mark and lamp cleared. B (bit 0x20) takes the last mark back (0x3C7), B
  with none returns 1. Models: 0x107E1009 the cursor, 0x107E100B the
  lamps, nine cells (a 3 x 3 table of 8-byte rows: file, two clips).
* **Lab collision objects**: door rows hide their .ccd object (0-based in
  the room's object list); native 118 (group, on) shows / hides object
  `group` the same way. B1's south corridor to lift 151 is closed by
  object 33 (group 32, a press-A plane: "does not open from this side")
  and object 8 (door 89); only B1's room function 20 (the plane at the
  north side) opens them - the corridor is a way back from lift 151, not
  a way to it.

### The battle intro's order, the handlers' sign records (start.dol) - read (round 38)

* **The intro** (0x8020CA98): phase A - for each side i (0x801F7258:
  battle + 0x64 + i * 0x28E4, i < 2) the trainer's phase 0 and every
  POKeMON's send-out phase 0; phase B - side by side in index order: the
  trainer's phase, its line (0x8020CFE0: message variables 0x14..0x17 and,
  by controller, a "sent out" line 30323 / 30324 or a "Go!" line 30328 /
  30329, 30320 / 30321 otherwise; the two-POKeMON form when the side sends
  two), then each POKeMON's send-out phases 1 (load), 2 (start OPEN, wait:
  thread yield 0x800F0308), 3, 4 (OUT); phase C - the trainers' phase 3
  and the POKeMON's phase 5.
* **Side 0 is the player's**: the setup (0x8020D1FC) fills side k from the
  battle row's entry k (+0x18 + 8k: u16 trainer, u32 controller; entry 0
  has controller 1 on almost every row); getter 0x801F02AC kind 0x0B =
  side 0's trainer 0, kind 9 / 0x0A = trainer 0 / 1 of the side NOT
  holding the given one (the battle's end, 0x8020B330, takes the foe so).
* **Trainer records** (0x80456DE8: four 0x10-byte rows, row count u16 at
  +0x40, handler count u16 at +0x42): +0x00 the trainer's handler, +0x04 / +0x08
  its POKeMON's handlers, +0x0C u16 their count, +0x0E u8 the MODE FLAG,
  +0x0F s8 the SIDE SIGN. Made by 0x801C3FBC from 0x801F72B0 (battle mode,
  sides, side index): +0x0E = the mode row's +0x00 u16; with two sides
  +0x0F = +1 for side 0 / -1 for side 1 when the flag is 1, the reverse
  when 0. Every handler's +0x76 (the camera's sign) = -1 when +0x0E is
  set, else +1 - the same for both sides (0x801C3E3C when a POKeMON
  handler joins; 0x801C3D64 / 0x801C3F10 hand it on at a switch).
* **The mode table** (common_rel, r13 - 0x78E4; count through r13 -
  0x78E8): 0x14-byte rows, +0x00 u16 the flag, +0x04 / +0x08 / +0x0C /
  +0x10 four u32 ids (names / models, not read). Indexed by the battle
  object's +0x00 u16 (getter 0x801F76B8 kind 5; what sets it is not
  traced).
* **Native 191** (ref, clip, frame, loop), 0x801C9DC4: play a light set's
  clip (kind 0x16) - in field rooms too (the lab's function 1: the alarm
  lights once flag 2643 is set).

### Event rooms and native 42: the clip / light / camera rates (start.dol) - read (round 37)

* Native 115 plays a model set's clip at 0x800EC9DC(r2 - 0x5550), native
  191 a light set's at 0x800DCAF0(r2 - 0x5598), native 42 (= 0x80176E0C)
  a camera animation at 0x800D18FC(r2 - 0x5F70): 0.5 per 60 Hz tick on the
  USA disc (0x800D18FC multiplies by r2 - 0x6CF0 = 1.2 on a 50 Hz set-up).

### The tornado (start.dol 0x801723C4) - read and ported (round 37)

* Shape 2 (0x8017424C) starts each particle with its orbit in the motion
  slots: +0x2C the angle (2 pi x random; a step when the generator's angle
  < 0), +0x30 the scale (random; 1 when the radius < 0), +0x34 the height
  (0), +0x38 / +0x3C two tilts from the generator's z axis u (b =
  atan2(u.y, u.z), a = atan2(u.x, u.y sin b + u.z cos b)), kind bit 4; the
  generator's +0x54 = its speed. The generator's run-time +0x38 / +0x3C /
  +0x40 / +0x44 / +0x48 = the descriptor's +0x0C / +0x10 / +0x2C / +0x20 /
  +0x24 (0x80173718).
* Each frame (no gravity / friction): height += speed, angle += the
  generator's +0x38, r = (height x tan |angle| + |radius|) x scale, X = r
  cos angle, Y = r sin angle; position = the generator's + (X cb + h sb,
  Y ca - X sa sb + h sa cb, -X ca sb - Y sa + h ca cb). sin / cos / tan are
  0x800CE6AC / 0x800CE6D0 / 0x800CE688 (fdlibm wrappers).

### Joint reference objects (RObjs) - read (round 35)

`src/colosseum/Robj35Import.lua`, `field/Rider35.lua`.

* Round 36 (`Robj36Import.lua`): 909 of the disc's 1,805 model DATs carry
  JObj references (2,191 with constraint 1, 16 with constraint 3 - not
  read). On the characters most are leg / hand IK targets following their
  limbs; a few move body joints (pkx_ken_a1 6 -> 61).
* JObjDesc +0x3C: a chain of RObjDescs { +0x00 next, +0x04 flags, +0x08 a
  JObjDesc }. Flags: top nibble the kind (0x9 an active JObj reference,
  0xC an IK hint), low bits the constraint (1 = position).
* Seen on the world map riders: the rider's root bone follows a joint of
  the bike (its clips key the bone's own translation to 0); the legs' IK
  effectors follow their foot targets (the targets SkeletonIK already
  finds by rest position); hips / knees carry IK hints (not read).

### The character step, the transition record, the PC's POKeMON storage (start.dol) - read (round 33)

`field/Move33.lua`, `field/Pc33.lua`, `field/Pc33Draw.lua`.

* **A character's step** (0x8018E9B4, by its flag bits): 0x400 the other
  characters (0x8010FDF8: the field object's list at +0xA00), then 0x100
  the walls (0x8010F320, the character row's radius), then 0x200 the
  floor: 0x8010E138 collects up to 8 floors under the point (12-byte
  entries: f32 height, the attribute's byte 0 nibbles as u16s (0xF ->
  0xFFFF), byte 1's two nibbles); the step keeps the highest floor not
  more than its step height above the feet, else the highest of all.
* **The transition record** 0x80408378: +0x00 the room the change was
  asked from (native 94), +0x04 the target room (native 180), +0x08 a byte
  (1 for 0x80113828 / 0x8011388C, 0 for 0x80113778), +0x0C the entry
  (native 195). After the change +0x04 is the room the player is in; a
  room's Post function (run while leaving) sees the room being entered.
  Only Post functions call 180 (M1_out, M1_gym_1F, M2_out), comparing it
  with room ids.
* **Boxes**: 0x801347E0 returns 3; 0x801347E8 walks 30 slots (0x1E) per
  box, boxes 0x24A4 bytes apart (a 0x14 head + 30 x 0x138).
* **The storage's windows** (run through 0x8010264C by 0x800552D4 ..
  0x80059034): 0x8F the screen (the preview box 11,93 203 x 181 with a
  callback element for the member's picture; name / level / item rows; the
  four mark icons; a 231 x 466 party panel with six 66 x 66 frames and
  64 x 64 callback icon boxes; "PKMN Data" / "Party PKMN"; Exit), 0x93
  the box (30 anchors 64 apart from 246,95; the box name's anchor at
  414,48), 0x94 another party layout, 0x9B the help line (its text at
  241,408), 0x9C the action menu (rows Move / Place / Shift, Summary,
  Withdraw / Deposit, Mark, Release, Cancel at y 225..345, a three-piece
  cursor per row), 0x9D the marks, 0x9E the box options (Name / Cancel),
  0xA0 the hand (six poses), 0xA3 the box choice (name + count rows,
  arrows), 0xA7 YES / NO. The lines are common's 7028..7061 (what to do,
  the party is full, holding a POKeMON, which box, the box is full, the
  last POKeMON, release and its two closing lines, Shadow POKeMON cannot
  be released); 13001 names a box (a number variable).
* What the slot / icon callbacks draw: **not read** (the port shows the
  face pictures).

### Collision (.ccd) - read (structure)

Big-endian, offsets from the file start. `src/colosseum/CcdCollision.lua`.

* Header: u32 object table offset (0x10), u32 object count.
* Object (0x40): f32 x3 + f32 x3 (a transform; zero in all 124 files),
  f32 x3 scale (1,1,1), five u32 part offsets at 0x24..0x34 (0 = none),
  zero padding. The slot is the part's kind:
  1 floors (10,731 triangles, 81% facing up), 2 and 5 walls (two
  near-identical sets, 32k triangles each, different offsets - one is
  probably the camera's), 3 low walls / rails (1,097), 4 a short list (578).
* Part (slots 1, 2, 3, 5): u32 triangle offset, u32 triangle count, u32
  cell table offset, u32 cell index offset, u16 grid width, u16 grid depth,
  f32 cell width, f32 cell depth, f32 grid origin x, f32 grid origin z: an
  XZ grid over the part; per cell (u32 first, u32 count) into the index
  list of u32 triangle numbers (all 1,911 grids valid). Slot 4 parts have
  only the triangle offset and count.
* Triangle (0x34): three f32 x3 vertices, f32 x3 unit face normal, u32
  attribute. Round 4 survey of the attributes (by part slot):
  * **slot 1 floors**: 0xFF000000 on most rooms' floors (122 rooms); byte
    1 holds a nibble pair on some (0x11, 0x22, 0x33, 0x44, 0x12, 0x23,
    0x34: probably the surface / footstep class, **unverified**), the top
    byte 0x0F / 0xF0-0xF3 / 0x1F on a few regions (**unknown**).
  * **slot 2 walls** (slot 5 is a copy with the same attributes): byte 1 is
    a 3-bit class mask 1..7 (all seven on most rooms), low half 0
    (**meaning unknown**: who the wall stops - player / NPC / camera?).
  * **slot 3 TRIGGER PLANES**, not solid: vertical quads at doors,
    counters and the area edges. Attribute = class bits << 16 | trigger id
    (low 16 bits, 0..n per room). The same plane is listed once per class
    (doors: classes 3 and 6; area edges to the world map: 1 and 2; 7 on
    some). 120 rooms carry 362 trigger ids. **Exits**: the REL's entry
    points sit just inside the doors -- 186 of the 313 entry points are
    within 15 units of a trigger plane (most 5-15 units), facing away from
    it (hotel door id 6, the hideout exterior's doors 4 / 5 and its map
    edge 2 checked by walking into them). Which room a trigger leads to is
    in the room script (not decoded).
  * slot 4 (short lists): 0x00000000-0x000C0000. Round 7: the **PRESS-A
    PLANES** (PCs, shelves, signs, TVs indoors): attribute = id << 16 (the
    id in the HIGH half; slot 3 keeps it in the low half); the id is the
    interaction table's trigger id of a method-3 (press A) row (M1_pc_1F:
    ids 0-3 = its four press-A rows). `field/FieldPress.lua`.
* The triangles are in room model space (the viewer's overlay lines up
  with the room geometry). 77,042 triangles over the 124 files.
* The XZ grids are exact (round 4): every triangle a cell lists overlaps
  that cell, every triangle is in some cell (120,057 references); cells are
  row-major, z rows of x columns. The field uses them as its broad phase.

### Messages (.msg, type 0x0A) - read

`src/colosseum/MsgTable.lua`. Big-endian: u16 string count @0x04, a
2-byte region tag @0x06, then from 0x10 (u32 message id, u32 offset)
pairs; strings are UTF-16BE ending in 0x0000. 0xFFFF + ONE code byte is a
control code; 0x07 is followed by ONE argument byte (round 6: menu lines
in some rooms and in the common tables; round 5's survey missed it), the
others take none. Codes:

* 0x00 new line, 0x02 end, 0x03 next box (wait for a press, clear)
* 0x2B the player's name, 0x2C the PARTNER's name (round 8: all 217 uses
  start a line the partner speaks), 0x59 the speaker's name (trainers
  before their battle: the line after it spells the name out; **unverified**
  what the game prints), 0x2D an item,
  0x2F / 0x4B a number, 0x32 / 0x4E a Pokemon, 0x39 a move, 0x57 / 0x4D /
  0x58 / 0x23 / 0x31 other variables (card / battle names: **unverified**)
* 0x3D a fanfare / jingle cue; 0x04 kanji 0x05 reading 0x06 (furigana in
  the untranslated leftovers)
* U+2031 at the start of a line stands for the speaker of generic NPC
  lines (followed by ": "); the text box drops it with its ": ". Round 8:
  also for a story character before the player learns the name (Pyrite's
  first scene: the same character's later lines carry the name as text).
* Round 8: the NAME ENTRY MENU's table (`name_entry_menu`, type 0x0A) holds
  six default names after its first menu line: the field takes the first
  as the player's and the fourth as the partner's (**unverified** which
  three belong to whom; no partner naming screen was found). The field
  menu's labels are common-text lines 310-314, the item actions 304-308;
  the bag's pocket tabs and prompts are pocket_menu's 11001-11005, 11101,
  11105; an item's description is pocket_menu's line of the item table's
  description id.

113 rooms carry a table (3,920 messages). The COMMON lines (Pokemon Center,
system lines, items) are three whole .msg tables embedded in common_rel
(found by their shape: count at +4, a two-letter region tag at +6, pairs
pointing inside; 4,921 messages); the field reads them when a message is
not in the room's table. Message ids are global numbers
(rooms use their own ranges); the NPC talk and press-A interactions refer
to them by id.

### Scripts (.scd, type 0x0E) - read (structure, opcodes, run by a VM)

`src/colosseum/ScriptCode.lua` (structure), `ScriptVM.lua` (interpreter,
round 6), `ScriptNatives.lua`. Big-endian:

* 0x00 u32 0x01000101, 0x04 u16 function count N, 0x08 u16 (**unknown**),
  0x0C / 0x10 u32 a data offset (equal; an empty block on most rooms),
  0x14 u32 0, 0x18 N x u32 function offsets. An offset of 0 is an EMPTY
  slot (calls to it do nothing). The last slot is not always the first
  code byte (round 5 said so; round 6: false in several rooms).
* A stack machine. Instructions (lengths: every function of all 175
  scripts decodes exactly to the next function):

  | op | bytes | meaning |
  |---|---|---|
  | 0x08 t v32 | 6 | push a constant (t 3 float, else a signed 32-bit int) |
  | 0x10 t n16 | 4 | pop an index, push n values of the variable(s) there |
  | 0x0F t | 2 | pop an index, push the variable there |
  | 0x04 f32 b32 | 9 | call function f; b = with-this << 16 \| argument count |
  | 0x05 | 1 | return |
  | 0x03 t n16 | 4 | pop n values (t 0x81 + n 0 after a call with no result) |
  | 0x25 c16 n16 | 5 | call native: pop n arguments (the first is the native's number) and a receiver, push the result (c = 1 always) |
  | 0x24 n32 | 5 | pop a frame count, wait that many frames (n = 1) |
  | 0x23 n32 | 5 | pop one value (**unknown**; 3 uses) |
  | 0x06 a32 / 0x07 a32 | 5 | jump / pop and jump if zero (absolute offsets) |
  | 0x11 t | 2 | logical not |
  | 0x14..0x22 t1 t2 | 3 | binary operators: 14 *, 15 /, 16 %, 17 +, 18 -, 19 <, 1A <=, 1B >, 1C >=, 1D ==, 1E !=, 1F assign, 21 and, 22 or (0x20 unused) |

* OPERAND TYPES (t, t1 = the top of the stack, t2 = the one below): bit
  0x80 set = a value on the stack; clear = the stack holds a variable
  INDEX, bit 0x40 set = the frame's locals, clear = the script's globals;
  low bits 2 int, 3 float (0x20 a global vector, read with n = 3). So
  `push 4; push 1; 1D 82 02` is "global 4 == 1" and `push 0; push 1; 1F
  82 42` is "local 0 = 1". Loops (`i < 10 ... i = i + 1`) fixed the
  comparison order.
* CALLS: the callee's locals are the popped arguments; with-this the
  first is `this` (local 0) and the arguments follow from local 1, and
  the callee's local 0 is pushed back as the result. Every function ends
  `local 0 = 1; return` (the "handled" result).
* STANDARD FUNCTIONS: 0 the room's entry (music natives), 1 and 2 the
  setup (which character rows show: natives 50 / 118 after story flags),
  3 entry bookkeeping (flags by the way in; no message in any room).
  Round 7: THE MAIN FUNCTION is the one holding the forever loop "native
  31; wait 1 frame" - function 4 in 110 rooms, 5 / 6 / 7 / 10 / 11 in the
  15 story-heavy ones (round 6 read "4" as a fixed slot; the "cutscene in
  function 4" of those rooms is a scene function the main loop CALLS). It
  runs from the room's load and tests the story flags every frame, calling
  the room's scene functions (Phenac: 992 and not 993 the arrival, 998 and
  not 999 the raid). Talk functions see local 1 = the room's character
  scope, local 2 = the NPC's row (round 6 read speaker / listener).
* CHARACTER HANDLES (round 7): natives that act on a character take
  (scope, id): scope 0 is the global set (100 the player, 101 the partner -
  the character table's row 2), any other scope is the room (the main /
  setup functions get it in local 1) with id = the room's character row
  (0-based).
* NATIVES (~150 numbers used). Identified from how the scripts use them:
  54 message (speaker, listener, id: waits for the box), 7 message
  without a speaker (id, ?, ?), 224 a message with a menu (**unverified**),
  55 the talk ends, 11 YES / NO (0 = YES), 8 closes the message / choice
  window, 78 / 79 / 81 set / clear / test a flag, 80 / 82 store / read a
  number under a flag id, 2 random 0..n-1, 50 show / hide a character
  row (who, row index, on), 118 show / hide a group (k, on: k < 32 reads
  as the rows' flag bit; 40-45 other objects, **unverified**), 102 a
  trainer battle (trainer id), 103 the last battle's result (compared
  with 2), 104 / 105 / 109 music / ambient sound, 180 the way the room was
  entered (**unverified**), 71 a per-frame character step (behaviour
  loops call it without a wait), 218 a Pokemon cry. Round 7 (the scene
  natives, `field/FieldCutscene.lua`; arguments after the native number):
  32 / 33 scene start / end (control locked; 33 gives the field camera
  back), 36 (mode) camera mode (3 script, 0 field), 37 (s, id) the field
  camera follows id, 40 (x, y, z) camera position, 41 (pitch, yaw, roll)
  camera rotation in radians (yaw 0 looks along -z), 140 / 141 (0, xyz /
  angles, seconds) tween them, 160 waits for the tween, 179 (t, n) camera
  back, 28 (kind, seconds) fade (3 to black, 2 from black; 0 / 1 white,
  **unverified**), 29 waits for the fade, 157 (seconds) a wait, 50 (s, id,
  on) show / hide, 51 (s, id, clip, 0, loop) play the model's clip
  (0-based), 53 waits for it, 59 (s, id, x, y, z) place, 60 (s, id, rx, ry,
  rz) facing = ry degrees, 61 (s, id, 1, x, y, z) walk to, 69 (s, id, k)
  walk speed factor (2 runs), 62 waits for the walk / turn, 66 (s, id, x,
  y, z) turn to a point, 68 (s, id, degrees) turn to a facing, 72 / 73 / 74
  (s, id, n / x y z / 0) a path: begin, add a point, walk it, 65 / 67 (s,
  id) stand (**unverified**: which differs), 63 / 64 character flag bits,
  76 / 77 hold / release a character's own behaviour, 126 (1, on) the
  partner follows, 131 (s, id, 1) an exclamation mark, 58 (0, 100, x1, z1,
  x2, z2) is the player inside the box, 92 / 94 this room's id / the room
  left, 93 the room's character scope (walk-in events start "L0 = 93()"), 152 (trainer, 1, 0) a story battle (102's twin with the
  won / lost handled by the script). Items (`field/FieldShop.lua`): 25
  (mart) open the mart, 83 (s, id, 0) the Pokemon Center heal, 119 (item,
  n) give with a "got it" note, 219 (item, n) add / take silently, 120
  (item) the count in the bag, 186 (n) coupons, 132 (k, n) a number for the
  next message (**unverified**), 17 (item, room function) an item's use
  (**unverified**). Still stubs: 136 / 161 / 216 / 46 / 49 (scene
  bookkeeping, no visible effect), 95 / 96 / 97 (doors / props:
  **unverified**), 98 (913) once per PC room, 137 / 153 / 169 / 209 and
  ~90 more.
  ROUND 8 (`field/FieldScene8.lua`, `field/FieldProps.lua`): 63 / 64 (s, id,
  bits) character flag bits - bit 0x20 SHOWS a row whatever its row /
  group visibility (Pyrite's first scene sets it on a character the setup
  hid and clears it behind a fade); 65 back to the character's own
  behaviour (after a scene, follows "0x20 off" 22 times), 67 stop now
  (before placements, after talks) - round 7's "which stand" guess; 28's
  kinds 0 / 1 (white) never occur in a room script (260 calls: 2 and 3
  only); 165 (s, id, s2, id2, t) turn to face character 2, 181 look at
  it, 177 (s, id, s2, id2, 1, 1) face it and keep it as the target 232
  (s, id) walks up to (a trainer who spotted the player), 169 (s, id) does
  it see the player, 168 stop before a placement, 151 (s, id, on) walls on
  / off for the character, 125 (room id, entry, k) a scripted room change,
  217 (k) a gift POKeMON from a gift table (returns the party slot, -1
  when full; the table is **not decoded**), 223 () save, 132 (code, value)
  the value the next message prints for control code `code` (0x4E: a
  POKeMON, whose name is common text 1000 + the species number on the
  checked species), 17 (item, fn) using `item` here runs room function
  fn, 137 (song, ms, volume) a music fade, 95 (sound, ?) a sound effect
  (both counted: no audio yet), 96 (room, door, state) a door - 0 open
  (held), 2 close, 1 lock, 3 unlock (**unverified** 1 / 3), 97 (room,
  prop, frame, ?, ?) a non-door prop's frame (**not drawn**), 42 (s, file,
  0, 0) plays an EVENT CAMERA - `file` is a file reference (u16 file id <<
  16 | file type << 8: type 0x18, the room archive's camera DAT) and 46 (1)
  waits for it (**not ported**: the town intros' fly-overs), 171 (k) a
  screen / TV state (The Under's broadcast), 98 / 153 / 209 bookkeeping.
  File references of this shape (id << 16 | type << 8 | n) are also what
  114 / 115 / 190 / 191 / 193 take (**not decoded**).
* STORY FLAGS: ids 986..1165 are the main story's milestones, each set
  by one script, in story order (the Outskirt Stand at the low end, then
  Phenac, Pyrite, Phenac again, Agate, The Under, the hideouts, ...);
  talk scripts test them newest first. Other ranges: 1262-1357 (pairs of
  trainer flags), 2126-2192 (items / events), 2222 / 2629 / 2812 numbers
  (Mt. Battle state), 2452-2908 and 3512-3592 side events.
* There is NO common script FILE - but round 22 found the common script
  inside common_rel ("The common script" below): 0x0596xxxx names its
  functions.

### Floors (common_rel, start.dol) - read (round 21)

`src/colosseum/Floor21.lua` (import), `field/Field21.lua` (run time).

* THE FLOOR TABLE (common_rel, 0x4C-byte rows, one per room / menu
  "floor"; start.dol's getters are named `floorDataBiosGet...` by their own
  error strings): +0x00 u8 0x20 / 0x80, +0x02 u8 the area, +0x04 u32
  FileGroupID = the room archive's fsys id (+0x08 of the .fsys), +0x08
  MapResID, +0x0C u32 FloorID = THE GAME'S ROOM ID (the interaction table's,
  the warps', native 92's), +0x10 / +0x14 / +0x18 / +0x1C camera / lights /
  characters / positions, +0x24 PlaceName (a message id), +0x28 / +0x2C /
  +0x30 / +0x34 / +0x38 the Sound / Modify / Pre / Main / Post script ids
  (0x0100xxxx = the room script's function xxxx: 0 / 1 / 2 / main / 3 on
  every room), +0x3C / +0x40 / +0x44 native Pre / Main / Post functions.
  Found by shape (a run of rows with +0x28 = 0x01000000 and +0x2C =
  0x01000001, extended while +0x04 names an archive; one empty row inside).
  It replaces the round 7-8 room matcher where it names a room (the matcher
  had 99 of its 102 ids right).
* THE FLOOR MANAGER (0x800FF970, the per-floor runner 0x80100B24): a load
  calls Sound + Modify, then runs the Pre threads (kind 1) and waits for
  them, starts the Main thread(s) (kind 3), runs native Main functions per
  frame; leaving runs the Post threads (kind 5) and waits for them. A floor
  stack (0x14-byte entries): a pushed floor comes back with byte +0x0B set -
  no Pre, its threads RESUMED (battles, menus). The next floor's id is
  r13 - 0x7D08; native 161 overrides it for the next transition.
* THE NEW GAME (0x80128E38, called by native 21): state words set through one
  setter (`li r4,K; li r5,V; bl`): K 5 = the floor to load, 7 / 8 the entry;
  the bag through eight `li r4,item; li r5,n; li r6,-1; bl add` calls; the two
  POKeMON (round 9's builders). The start floor is the Outskirt Stand's shop
  (its Main plays the opening and sets the first milestone).

### Natives read in round 21 (start.dol)

* 118 (k, on): the hidden bit (bit 0 of +0x24) of the k-th 0x28-byte object
  in the room's object list (0x80404C68; 0x8010C844) - not characters.
* 216 (k): 0 heals every party POKeMON (0x801D0AFC: HP from field 0x6E,
  status, PP) unless flag 2222 is set; 1 clears two per-POKeMON states when
  the held item is 0x7C / 0xC8 (**not ported**).
* 158 (k): runs window 0x43 (three choosable elements, their message ids
  in the element rows) and returns the pick.
* 180 (): the transition record's floor (0x80408378 + 4) - during Post the
  floor being entered.
* 161 (floor, entry, k): the next transition's target instead of the saved
  one (set before trainer battles: where a loss sends the player).
* 31 (): the per-frame character / trigger pass (lists of touched / near /
  pressed planes call their interaction rows; a pending script call).
* Flags 1003 and 1025 are never set or tested by any script (the milestone
  run has gaps); 2127-2129 do not pick a Phenac Cipher Peon: all three show,
  and any of them set picks the trainers' second rows (532-534 instead of
  27 / 30 / 33). Who sets 2126-2129 is **not found** (no script, no DOL
  immediate; a 200-row flag table at start.dol 0x8036E16E lists them).

### Transitions, the restart place, the lost battle (start.dol) - read (round 22)

`src/colosseum/RoomRel22.lua` (import), `field/Field22.lua` (run time).

* THE TRANSITION RECORD (0x80408378): +0x00 the floor left ("from"), +0x04
  the floor to load, +0x08 a pending byte, +0x0C the ENTRY POINT index (into
  the room's entry list), +0x28 / +0x2C a script function to run on arrival
  (0x0596xxxx: the common script), +0x3C..0x44 native 128's three values,
  +0x48 / +0x4C / +0x50 / +0x51 native 161's override and its pending byte.
  WARP (native 125, 0x8011388C: room, entry, k) fills +0x00 (the current
  floor) / +0x04 / +0x0C.
* THE RESTART PLACE: state words 5 / 7 / 8 (setter 0x80135030, getter
  0x80135168) = the floor / the floor "come from" / the entry index. The
  new game writes 2 / 1 / 1; native 246 (floor, from, entry; 0x801140DC)
  writes them (one script on the USA disc). 0x80113FE8 turns them (or 161's
  pending override, which it clears) into the next transition. So round
  21's "entry 1" of the new game is state 7; the entry index is state 8.
* NATIVE 161 (floor, from, entry; 0x8011416C) stores the one-shot override.
* NATIVE 102 after its battle (0x8020DAD0): the battle row's byte +0x02
  (0x8020DFD8) set and no POKeMON left standing (0x801F1DBC) = THE WHITEOUT:
  flag 0xE05 cleared (native 79's function 0x801903B0), money (field 0x0C)
  halved, the party healed (0x801D0AFC (1)), the restart place / override
  becomes the next transition (0x80113FE8) with the common script's function
  8 on arrival (rec +0x28). Otherwise (won, or byte +0x02 clear): flag
  0x9B0 set (cleared when the battle starts), the override dropped
  (0x801140C8), and a flag from an 8-byte table (r13 - 0x789C: u16 flag,
  u32 key; the key from the battle) set when the key is listed. Byte +0x02 is
  set on 338 of the 345 story-trainer rows (round 18 read it as "double").
* FLAGS NATIVES: 78 = set (0x80190528), 79 = clear (0x801903B0), 80 = set to
  a value (0x8019075C), 81 = test (0x801902E0). The flag table (common_rel,
  r13 - 0x7884, 8-byte rows) says where each flag lives.

### The common script (common_rel) - found (round 22)

There IS a common script: common_rel carries a script blob with the room
scripts' header shape but `0x0596` in place of `0x0100` (27 functions on the
USA disc). It is what `0x0596xxxx` names in the interaction table and the
transition record: function 4 = WARP (native 125 with the row's three
parameters), 5 = a door (native 96), 6 / 7 = the lifts (natives 197 / 34 /
95 / 144), 8 / 9 = a 0.5 s fade from / to black (native 28 2 / 3), 0x0B = a
message, 13 = the PC (natives 128 / 98), 22 / 23 fades 4 / 5, 19 = the world
map's arrival cameras per floor, 21 = a TV-news picker (native 173). Round
5's reading ("NO common script file") was wrong: it is inside common_rel,
not a file of its own. **Not run by the port** (the port's own WARP /
door / lift / PC code stands in for it).

### The Shadow table's flags (common_rel) - read (round 22)

`src/colosseum/Shadow22Import.lua`. The Shadow table's rows (r13 - 0x78B4,
0x38 bytes) carry flag ids: +0x0C set by 0x801EE958 when the Shadow
POKeMON is met in a battle (unless the +0x16 flag is set), **+0x12 the
SNAGGED flag** - 0x801232E0 (from the battle's snag code, 0x80213A78) sets
it through 0x801EEB34 when the caught POKeMON is a Shadow POKeMON (party
fields 0xC2 / 0xC3). On the USA disc these are flags 2126..2173 for Shadow
ids 1..48: the scripts test them (Phenac's Cipher Peons take their second
rows once Shadow ids 2-4 are snagged; a Colosseum function counts all 48;
the mayor's house picks a line by Shadow id 1). Round 21's "who sets
2126-2129: not found" is answered: the snag.

### The trainer database accessor (start.dol) - seen (round 22)

0x801FB1C0 (?, id, field, sub) reads one field of a row by a FIELD NUMBER
through a jump table (0x803757D8): fields 1-9 the trainer rows (r13 - 0x78FC,
0x34 bytes: 1 = +0x00, 2 = +0x06, 3 = +0x08, ...), 10-12 r13 - 0x7918 (0x14),
13-29 the trainer POKeMON rows (r13 - 0x7910, 0x50), 30-60 the item rows
(r13 - 0x78F0, 0x28; the 0x80233xxx-0x8023Cxxx battle code reads these),
61-65 r13 - 0x78F8 (0x14), 66-90 others. Field 2 (trainer +0x06) and 67 are
the most used (174 / 186 call sites, side by side). Searched for the
trainer AI through it: **the AI is still not found** (see PROGRESS round 22).

### Doors (common_rel, start.dol) - read (round 23)

`src/colosseum/Door23Import.lua`, `field/Door23.lua`. One global table of
0x18-byte rows that common_rel's prolog stores at r13 - 0x7954 (its count
word through r13 - 0x7958); the row index is the DOOR ID the interaction
table's door rows (common function 5) and native 96 name.

* ROW: +0x00 s8 the open clip, +0x01 s8 the close clip, +0x02 / +0x03 s8
  the clips the instant states use (-1: the open / close clip's last frame),
  +0x07 u8 the kind (1 / 3 / 2), +0x0A s16 a COLLISION OBJECT index (the
  room .ccd's object list, the one native 118 indexes; -1 = none), +0x0C u16
  the ROOM ID, +0x0E u16 the door's OPEN FLAG, +0x10 u16 a NEEDED flag (0 =
  none), +0x14 u32 the door model's file id.
* NATIVE 96 (room, door, state), 0x80116958: state 0 = open with the clip
  (returns 0 at once when the open flag is set; returns 1 and does nothing
  when the needed flag is unset), 1 = open at once, 2 = close with the clip
  (nothing when the open flag is clear), 3 = close at once. Opening sets the
  open flag and calls 0x8010C844 (native 118's function) with the row's
  object and 0 (hidden); closing clears the flag and shows the object. The
  animated states play the clip, sound 0x44 / 0x4BE by the kind, and wait
  for the clip before returning.
* THE FLOOR LOAD (0x80113B84): every row of the room: kinds 1 / 3 -> state 1
  when the open flag is set, else 3; kind 2 -> 3.
* Nothing else in start.dol closes a door: an opened door stays open.
* 183 rows on the USA disc; 137 carry a collision object, 12 a needed flag.

### Items used on a spot (start.dol, interaction method 4) - read (round 23)

Native 17 (item, function), 0x800190D8, appends a pair to a list of up to 8
(0x80391B90, count at +0x40). 0x80019070 looks an item up in it and sets the
count back to 0. The interaction table's method-4 rows name room functions
that only call native 17 (an item, a room function to run).

### Interaction parameters as locals (round 23)

A room or common function run from an interaction row gets the row's four
parameters as its locals 1-4 (the common door function 5 reads L1 = the
door id; a room's press-A function with a YES / NO opens door L1 through
native 96). Kept in the index's links (`p`) since cacheVersion 23.

### Battle styles (common_rel, start.dol) - read (round 23)

`src/colosseum/Battle23Import.lua`, `battle/Battle23.lua`.

* The BATTLE row's byte +0x01 indexes the BATTLE STYLE table (prolog-stored
  at r13 - 0x791C, count through r13 - 0x7920; 8-byte rows read through
  0x8020E204): +0x00 u8 trainers per side, +0x01 u8 the party size, +0x02 u8
  POKeMON each trainer sends out, +0x04 u32 the style's name id (the debug
  editor at 0x80006908 edits byte +0x01 against these names).
* 0x8020E124 returns +0x00 x +0x02: the POKeMON in play per side. 7 rows on
  the USA disc; style 1 (one trainer sending two) is on 557 of 566 battles,
  style 0 (singles) on 2.
* So byte +0x02 is NOT the style (round 18): it is native 102's whiteout
  switch (round 22).

### The trainer AI - not found (round 23)

Followed round 22's lead: trainer field 2 (+0x06) is read right after a
battler's field 0x43 (its trainer index) in the 0x80234xxx code, and by
0x801FA4B4 as a "trainer present" test (+0x06 non-zero or a controller).
No move-scoring code was identified; the battle keeps round 18's
reconstructed AI.

### The trainer AI - FOUND (round 24)

`src/colosseum/Ai24Import.lua`, `battle/Battle24AI.lua`. Found by following
a side's turn, not by searching for scoring code:

* 0x801F923C (one side's action for the turn): battler field 0x43 (its
  trainer index), then trainer field 2 = the trainer row's u16 **+0x06**:
  non-zero -> 0x802342CC (the AI); zero -> the trainer row's field 4 picks
  the player's input path (0x8026316C). So +0x06 is the trainer's **AI
  PROFILE** index (story trainers use a handful of profiles; 0 = no AI).
* AI PROFILES (common_rel prolog: r13 - 0x78EC, count through r13 - 0x78F0;
  0x28-byte rows; accessor fields 31-56 = bytes +0x00..+0x19, 57-60 = four
  small arrays from +0x20 indexed by a sub-number). +0x06 / +0x07 / +0x08 are
  percentages: 0x802342CC rolls rand() % 100 against **+0x07 (switch)**,
  then, when the battle allows items (battle flag 0x20), **+0x08 (item)**,
  then **+0x06 (a "fixed / combo" action)**, and otherwise takes the **move
  action**. The other bytes are read by the per-category evaluators
  (+0x04, +0x05, +0x0B, +0x0C most often) - meanings not decoded.
* Each action is a POINTS judgement. AI CONDITIONS (r13 - 0x78F4, count
  r13 - 0x78F8; 0x14-byte rows): +0x00 s32 points, +0x04 u32 the action's
  label id, +0x08 u32 the judgement's label id, +0x0C u32 the condition's
  label id, +0x10 u32 a key. 0x80239984 (score, ?, row) adds a row's points
  (accessor field 62) and clamps the sum to -200..+200. The label ids are
  message ids of the common text: the names of the developers' AI editor
  (the debug editor 0x80051E38 edits the profile bytes). Judgements on the
  USA disc: switch -> "withdraw?" (25 conditions: statuses, stat stages,
  HP, no move that hits, can knock the foe out) and "which one to send"
  (20: types, speed, abilities, ace / boss); item -> "which item" (6);
  move -> "target" (8), "move" (17: hits / no effect / not very effective /
  STAB-like preferences / highest damage / overkill / knocks out / accuracy /
  spread / low PP / risk) and a per-move-category table (~320 rows, the
  move's effect family x situation).
* The switch action: 0x8024E578 = withdraw score (0x8024F8B4, the sum of the
  withdraw conditions) > 0 -> the replacement from 0x8024E690 (the send-out
  judgement), stored as the battler's action (field 9). The combo action's
  evaluator (0x8024E534) returns 0 on the retail disc. The move action:
  0x801FF1BC / 0x801F3BB4 / 0x8023A308 (target + move judgements) per
  battler in play.
* **Ported (round 24)**: the profile per trainer, the order of the rolls,
  the move + target judgements with the disc's points and clamp.
  **Reconstructed**: each condition's test (from the editor's names, not
  decoded test by test); the per-category table is not applied; the switch
  and item rolls are counted but not acted on (no foe switch / foe item in
  the port's battle yet).

### Native 95 and entries past the list (start.dol) - read (round 24)

`src/colosseum/field/Warp24.lua`. NATIVE 95 (room, entry), 0x80113828,
fills the transition record (+0x00 the floor left, +0x04 the room, +0x08
pending, +0x0C the entry) exactly as native 125 (0x8011388C) does, without
125's sound (0x3F9 when k <= 1). 59 calls on the USA disc, mostly the end of
a scene. THE ARRIVAL (0x801129CC): an entry index below the room's entry
count places the player at that entry (u16 angle +0x00, f32 x / y / z at
+0x04, 0x10-byte rows); an index at or past the count (the scripts use 180 /
200) places him at (0, 0, 0) with angle 0, and the arrival room's script
moves him (native 94 = the floor came from).

### Key item numbers (round 24)

The scripts give / test key items as 500.. (natives 17 / 119 / 120 / 219;
the highest is 546); the item table's pocket-5 rows are 350-396.
**RECONSTRUCTED**: number = row + 150 (`field/Items24.lua`); the game's own
lookup was not found. **Round 25: row + 151** (the pocket starts at row
349): the police's cell key and the e-file numbers 538..547 (0x80116054,
0x80115E6C's give kind 3) only line up with their rows at 151. **Round 26:
read from code** - the item getter's number -> row array (below).

### Treasure boxes (common_rel, start.dol) - read, not ported (round 24)

0x1C-byte rows prolog-stored at r13 - 0x7964 (count r13 - 0x7968): +0x00 u8
(bits 5-7: the box kind 1 / 2 / 3 -> model files 0x0377 / 0x0378 / 0x0379
<< 16 | 0x0400), +0x01 u8 the quantity, +0x02 s16 the angle, +0x04 u16 the
room id, +0x06 u16 the TAKEN flag, +0x08 u16 a NEEDED flag (0 = none),
+0x0E u16 the item (script numbering), +0x10 f32 x / y / z. The floor load
(0x80112FEC): every row of the room is placed as an object; taken flag set
-> 0x80116164 (obj, 0) else (obj, 1); a needed flag that is clear hides it
(0x8018C1E8 (obj, 0)); the object's press-A runs the common script's
function 10 with the two flags. Story use: the Pyrite police's cell key
(500) is two boxes there, needing 2802 (the police's Pre sets it after 2257
only while 1035 is clear, and clears it once 1035 is set) or 1043.

### Treasure boxes - opened and ported (round 25)

`src/colosseum/Box25Import.lua`, `field/Box25.lua`. Byte +0x00 holds two
kinds: bits 5-7 the MODEL (1 / 2 / 3 -> character files 0x377 / 0x378 /
0x379: a chest with clips 0 shut / 1 opening / 2 open, a floor sparkle, an
e-file), bits 2-4 how 0x80115E6C GIVES the content (1 = an item with a
"found" line, 4 = an item without it, 2 = money, 3 = an e-file). +0x0C is a
u32 (an item in the scripts' numbering, or the money).

* FLOOR LOAD (0x80112FEC): taken -> 0x80116164 (obj, 0): model 1 shows open
  (clip 2), models 2 / 3 hidden; else (obj, 1) clip 0. The common script's
  function 10 (L1 / L2 the object, L3 taken, L4 needed: show while the needed
  flag is set, a loop) is attached ONLY when the box is not taken and has a
  needed flag.
* OPEN: the press-A code (0x8012C0B4) finds the object in front of the
  player (0x8018CD08); a box (0x8018D7D0) gets 0x80116164 (obj, 2): nothing
  when taken; model 1: clip 1 once + sound 0x3C2, wait, clip 2 looping;
  models 2 / 3 hidden; the taken flag set; then 0x80115E6C (give kind,
  content, quantity): song row 0x3CA (the item jingle); message variables
  0x2D item / 0x2F quantity / 0x4B money (0x80132A38); common lines by id
  (found 15540 / 15545, obtained 15544 / 15549, sent to the PC 15546 /
  15547 when 0x80129A78 returns a leftover, money 15541 / 15543, e-file
  15548 / 15542, plus a line of their own for items 538..547).
* 74 rows on the USA disc (68 give kind 1, 5 kind 3; 45 chests, 23
  sparkles, 5 e-files).

### Prize money (start.dol, common_rel) - read (round 25)

`battle/Prize25.lua` (tables in `Box25Import.lua`).

* The battle script's prize command 0x8021E754: PRIZE = factor x the
  highest level among the foe's POKeMON (field 0x45 / 0x80203E7C) x the foe
  trainer's CLASS PAY (trainer +0x02 = accessor field 4 -> the class table
  r13 - 0x7904, 0x0C-byte rows, +0x00 u16, count through r13 - 0x7908) x the
  player side's byte +0x27B4 (field 0x48: set to 1 at the battle's start, 2
  by 0x8022D084 for one effect). Factor: 4 when battle flag 0x26 is set,
  else 1 for a style with one trainer a side, 2 for more (flag 0x18 = the
  style row's +0x00). A second loop takes the player's own POKeMON whose
  field 0xCF reads 1 into the level (not ported).
* Battle flag 0x26 / 0x25 / 0x20 = the BATTLE KIND table (r13 - 0x78DC,
  0x20-byte rows, count r13 - 0x78E0; 0x8020E488) bytes +0x0A / +0x09 /
  +0x04 of the battle row's kind (+0x00). The Colosseum kinds carry 0x26.
* Flag 0x26 set: the prize goes to FLAG 0xA9E (a multi-bit flag; native 183
  adds and returns it), else into the wallet (0x801294C4) with fight line
  30022 (variables 0x13 the player, 0x4B the prize).
* NATIVES: 133 (v) money += v (negative takes, 0x80129474); 183 (v) flag
  0xA9E += v; 187 () reads flag 0xA9E; 188 (v) sets it. The Colosseum
  receptionist resets it (188 0) at registration and pays 187 through 133
  after the fourth win.

### Trainer items, the AI's switch / item actions (round 25)

`battle/Battle25AI.lua`.

* TRAINER +0x14: eight u16 ITEMS (accessor field 6); 0x801F9CBC puts each
  into the side's bag (0x80129A78, one of each) at the battle's start. The
  item action (0x802502EC) reads that bag (0x801F7C54: up to 20 items),
  sorts each item by 0x802126C4 (kinds 1..7) and adds the item judgement's
  condition points (0x80239984).
* "HP is low" (0x8023753C): 100 x HP / max HP below the AI profile's byte
  +0x0D (accessor field 44).
* The per-move-category judgement (0xF139) has 472 rows on the USA disc
  (labels 0xF000.. name a move family and a situation).

### The item lookup, hold effects, the AI's item kinds (start.dol) - read (round 26)

`Items26Import.lua`, `field/Items26.lua`, `battle/Battle26AI.lua`.

* THE ITEM GETTER (0x801440A0, found at import by its code shape): an item
  NUMBER (what scripts, bags, boxes and trainers hold) below the u32 at
  r13 - 0x7C48 indexes a u16 array (lis / addi in the getter) whose value is
  the item ROW, accepted below the u32 at r13 - 0x7C70; the row is
  0x28 bytes at the getter's base (4 bytes after the table start the
  round-7 reader finds). USA: 548 numbers, 397 rows; numbers 500..547 are
  rows 349..396 (the key items: rounds 24 / 25 guessed + 150 / + 151); many
  unused numbers send to row 0.
* ROW +0x04 u8 = the item's EFFECT row (getter 0x80143A94: 16-byte rows,
  count at r13 - 0x7C40; 64 on the USA disc): +0x00 bit 0x20 and bits 1-4
  (attack stages), +0x01 / +0x02 four-bit stage nibbles (defense / speed,
  accuracy / special attack), +0x03 bits 0-5 status cures (0x20 sleep, 0x10
  poison, 0x08 burn, 0x04 freeze, 0x02 paralysis, 0x01 confusion) and bit
  0x80, +0x04 bit 0x40 revive, +0x0A the HP amount (0xFF all, 0xFE half).
* ROW +0x0B u8 = the HOLD EFFECT (matched against known effects; 0x20 =
  double prize: 0x8022D084, run as a POKeMON enters, sets its trainer's
  battle field 0x48 to 2).
* 0x802126C4 (the AI's item kinds): no effect row -> 7; number 0x13 -> 1;
  +0x0A -> 2; +0x03 & 0x3F -> 3; +0x00 bit 0x20 -> 4; any stage nibble ->
  5; +0x03 bit 0x80 -> 6; else 7.
* 0x802502EC (the item action) per bag item: skipped unless usable in
  battle (0x80142984), kind < 7 and the use check 0x801440F0 returns > 0;
  then conditions by index (0x80239984; indexes 0x2E..0x33 = the item
  judgement's six rows, keys 0x272..0x277, in order): 0x2E kinds 1 / 2 when
  HP is low and the POKeMON is not Shadow (0x8011FC74: field 0xC2); 0x2F
  kinds 3 / 1 when profile byte +0x05 is 1 and 0x80122DDC says a status,
  not Shadow; 0x30 kind 5 when the sum of the seven stage fields (0xE6..0xEC,
  0x8020156C) is below profile byte +0x0F; 0x31 kind 4 when profile byte
  +0x14 is 1 and a per-species byte (+0x06 of an object found through
  field 0xC9) is 2; 0x32 kind 6 only if a local that is always 0 is 1
  (never); 0x33 only inside a test its own guard excludes (never). The
  choice (0x802397B8): the highest total (floor -200) when one is > 0, a
  random one among up to 16 equal highest.
* AI profile accessor fields (0x801FB1C0, fields 0x1E..0x3C on the profile
  row): field n reads byte n - 0x1F (0x24 -> +0x05, 0x2C -> +0x0D,
  0x2E -> +0x0F, 0x33 -> +0x14).

### The e-files' lines, the prize's two terms (start.dol) - read (round 26)

* 0x80115E6C give kind 3, after the common lines: a switch on the item
  number (538, 539, 540, 541, 547; others have no case) picks a cover line
  and a file line (two message ids each); the cover line is shown, a
  YES / NO (0x8001E184, window 0x12) follows, YES shows the file line.
* 0x8021E754: the level is the highest of the foe's six POKeMON AND of the
  player's POKeMON whose field 0xCF (battle POKeMON byte +0x14E) is 1; the
  game sets 0xCF to 1 only at 0x80213A78 (a POKeMON copied in from save
  area 3) and to 0 in the set-ups 0x80206AEC / 0x80206C94 / 0x802077D4 /
  0x802078F0. The multiplier is the player trainer's field 0x48 (1 at the
  start, 2 by hold effect 0x20).
* NATIVE 170 (0x80186620): (scope, id, x1, z1, x2, z2, f5, flag) - the
  actor's movement this frame is stepped (radius / length) and its circle
  tested against the segment (x1, z1) - (x2, z2) at its height
  (0x801870E8); a touch returns 1, a non-zero flag puts the actor back
  (0x8018FC74). Debug lines are drawn for the segment. f5 not followed.

### The e-mails, the world map's places, a new POKeMON's moves - read (round 27)

`Mail27Import.lua`, `field/Mail27.lua`, `field/Gift27.lua`.

* THE E-MAIL TABLE lives in its own REL (common.fsys entry `mail`, type
  0x1C, 2,312 bytes): its prolog stores the table into r13 - 0x7984 and the
  count into r13 - 0x7988 (32 rows on the USA disc, 0x2C bytes). Accessors
  0x801D1338..0x801D1620: +0x00 u8 a condition kind (0..6, 0xFF none),
  +0x01 u8 a comparison, +0x04 / +0x06 / +0x08 u16 operands (the automatic
  mails' test 0x801D2764, run over every row by 0x801D216C), +0x0C /
  +0x10 / +0x14 u32 three pda_menu text ids (sender, subject, body - roles
  read from the texts' look), +0x18 an attachment word (0x801D19A4's list),
  +0x1C u32, **+0x20 u32 the flag set when the mail is READ**
  (0x801D228C -> 0x80190528; 0 / 0xFFFFFFFF none), +0x24 u32 a
  common-script function run when read (0x0596xxxx, 0x800F7434), +0x28
  u32 (0x8012BAD0 with the mail id).
* NATIVE 173 (id), 0x801D2080: if the mail is not in the received list
  (0x801D1E50), 0x801D1D58 appends it (save block 10: u16 ids, at most
  0x200, the count at +0x400, unread bits from +0x402), then the arrival
  notice starts when none runs (state at 0x80457390; a sound / model start
  through 0x800F9418 and 0x801654E0 - not followed).
* THE WORLD MAP's places live in world_map.fsys `worldmap_menu_rel`
  (2,640 bytes): prolog tables at r13 - 0x7A44 (count r13 - 0x7A48;
  16-byte rows: +0x00 the flag that SHOWS the place, 0 = always; +0x04 the
  floor travelled to; +0x08 the map model's part id; +0x0C not read here),
  r13 - 0x7A3C (u32 text / part ids), r13 - 0x7A34 (16-byte rows) and
  r13 - 0x7A2C (12-byte rows: u8 a direction, from part, to part - the
  cursor's neighbours). 0x80025730 (the map's opening): every row's part is
  shown when its flag is 0 or set (0x801902E0 = native 81's test), the
  cursor starts on the row of the current floor; the pick: floor 0x66 with
  flag 0x45D set goes to floor 0x7B; the current floor, or 0x7A from 0x0F /
  0x0F from 0x7A, is no journey.
* A NEW POKeMON's MOVES (the constructor 0x801240C4, called by native
  217's gift functions): for each level 1 .. its level, 0x8012361C scans
  the species' first 20 level-up rows (fields 0x1D level / 0x1E move) for
  rows of that level and 0x801237B8 (mon, move, 1) learns each: a known
  move is skipped, a free slot (move 0 or 0x163) takes it, four full slots
  shift down (slot 0 dropped) and the move goes into slot 3.

### The e-mail page, the arrival notice, automatic mails, the AI's effect table (start.dol) - read (round 28)

`Mail28Import.lua`, `field/Mail28.lua`.

* THE E-MAIL PAGE (0x8004C120, the P*DA's third choice): window 0x73 (the
  list; 0x8004D34C), 0x74 (one mail; 0x8004D9C0), 0x75 (Sort; X), 0x76
  (Alert Tone; Y). Window 0x73: ten rows 25 units apart from y 154; per row
  two bars, a cursor bar (callback 0x8004C5B0), two envelope icons (the
  first ten rows shown while the row's bit is clear: 0x8004CDD8, the next
  ten once set: 0x8004CC38; bit test 0x801D1B78 = block 10 +0x402 - a READ
  bit: cleared when the mail arrives (0x801D1D58), set when it is read
  (0x801D1C20); round 27 called it an unread bit), a
  small attachment mark (+0x18 non-zero: 0x8004CA98), a 180-wide text (the
  row's +0x10: 0x8004C8AC) and a 270-wide one (+0x0C: 0x8004C6C0); the
  title line (0x8004C3E4: message 14012 + the sort byte, then 14017), the
  page (0x8004C36C: +1) and the page count (0x8004C2D8: max(1, (n + 9) /
  10)) in colour 0xE66E00. The element rows' +0x14 callback addresses
  are what tell the columns apart.
* Window 0x74: +0x10 on the 180-wide line (0x8004D760), +0x0C on the
  270-wide one (0x8004D6F0), the body +0x14 from the 22 x 22 element
  (0x8004D6AC), "Picture" only with an attachment (0x8004D590); L / R read
  the neighbouring mail (the read function 0x801D228C, sound 0x23).
* THE ORDER (0x8004BFB0, block 10 +0x442): 0 newest first, 1 as received,
  2 / 3 qsort (0x800CA620) by the +0x0C / +0x10 string (comparators
  0x8004BF20 / 0x8004BE90; equal strings: the later arrival first). Mail
  rows' +0x0C is the sender, +0x10 the subject (round 27's naming holds).
* READING (0x801D228C) also stores the row's +0x08 into block 10 +0x444
  (0x801D1364) unless it is 0xFFFF; +0x18 lists attachments (0x801D19A4).
* AUTOMATIC MAILS: 0x801D2B08 registers 0x801D29D8 as a frame task
  (0x8012BDE0). For every mail not yet received, 0x801D2764(id, r) with
  r = 0x801ADC7C (the game's LCG as a float in [0, 1)): no when +0x06 is
  0xFFFF or r >= +0x06 / 64000 (constants 1/64 and 1000 in the small-data
  area), or +0x01 is 0xFF, or +0x04 is 0xFFFF; then block 10 +0x444
  compared with +0x04 by +0x01 (jump table: 0 =, 1 >, 2 <, 3 >=, 4 <=,
  5 ~=, 6 always); then +0x00: 0 yes, 1 the flag +0x1C (0x801906A0), 2 the
  common-script function +0x1C (0x800F7434) returning non-zero, else no.
  A due mail is received (0x801D1D58). 0x801D216C runs the same test with
  r = -1 (every row passes its chance) but nothing calls it. On the USA
  disc every row's +0x06 is 0: no mail arrives by itself.
* THE ARRIVAL NOTICE (state at 0x80467390: active, frames, sound, handle):
  started with a mail (native 173 or the task) when none runs; the tone =
  block 10 +0x443 (0x801D16C4) through the tone getter (0x801D1650: 8-byte
  rows, +0 the sound id, +4 the tone's name; count at r13 - 0x7B68; 10
  rows on the USA disc). Drawn every frame by 0x801D2404 (called from the
  window code 0x801028B0): for 600 frames, common.fsys MENU_044 (resource
  0x0C881200) at 21, 37 at its own size when (frames mod 60) < 30; the
  pad rumbles (0x800F78A4) while frames < 180 when option 9 allows
  (0x80135168); 0x801D23C0 (the field menu 0x8000D710 and others) ends it.
* THE AI's MOVE-EFFECT TABLE: 357 rows of five code pointers (20 bytes;
  0x8035C440 on the USA disc), one row per move effect; slot +4 is the
  trainer AI's per-category evaluator (the 0xF139 judgement: 134
  evaluator functions, 491 calls of the points adder 0x80239984). 64
  effects share 0x8024E484: when 0x801F1990 (the battlers chosen by
  0x801F37B0 with filter 0x801F1C98) finds one in state 0x10E
  (0x80204DE4), it adds condition key 0x4D's points. The other
  evaluators are not read.

### The Relic Stone, the purification, the e-mail pictures, sprite rows (start.dol) - read (round 29)

`field/Relic29.lua`, `field/Mail29.lua`, `field/Sight29.lua`, `Mail29Import.lua`, `Round29Import.lua`.

* NATIVE 242 (0x801CAF0C, no arguments): counts the six party slots (save
  area 3, 0x8012AC08) whose POKeMON exists (0x80123FBC), is a Shadow
  POKeMON (0x8011ED68: +0xD8 non-zero, +0xDC >= 0) and whose heart counter
  (field 0xC5, 0x8011FC14 = counter / 100 as a float) equals 0.0.
* NATIVE 194 (mode, arg) (0x8025F2C0): stores both at r13 - 0x51B8; modes 0 /
  1 call 0x8025EF58, which makes a state from: u = party Shadow POKeMON not
  yet purified (0x8011FC74 = 1 and the Shadow row's +0x14 flag clear,
  0x801EEC74), r = native 242, and whether the bag holds item 0x219
  (0x80129B2C (0, id) - native 120's own test). Held:
  u > 0 -> (r > 0 ? 2 : 1), else 3; not held: r > 0 ? 4 : 5. Mode 0 maps
  1 -> 5, 2 -> 4, 3 -> 5; mode 1 is always 2. State 4: message 0x3B0F
  (0x801067E8 (id, 1, 0)), the party menu 0x8001BDF4 (7, 0, 0) -> a slot or
  -1; a slot is stored (r4 -0x7D44 block +8) and game process 3 starts
  (0x801C41C8 (3, f) + 0x801C40F0 (1)): the relic scene. State 2: process
  3 without a pick. 5: nothing.
* THE RELIC SCENE's archive is `<room>_rl` (M3_shrine_1F_rl on the USA disc:
  a REL type 0x1C, a message table 0x0A, a font 0x0C, a scene 0x02). Its
  message table holds the purification's lines; Round29Import writes it as
  a room text.
* THE PURIFICATION (0x8025E9BC (slot)): 0x801EECD8 (Shadow id, 1) sets the
  Shadow row's +0x14 flag (the PURIFIED flag; +0x0E is another flag set by
  0x801EED30, which the e-mail read function 0x801D228C calls for the
  Shadow ids a mail row lists through its +0x02 index, 0x801D19A4 /
  0x801D1864 / 0x801D1734); status 0x3E cleared (0x80121ADC / 0x80121B4C);
  the counter set to 100 x -1.0 (0x8011FBCC); 0x8011F228 (mon, 0) - the
  move behind slot 1 (0x8011F260 with r5 = 1) - non-zero: message 0x3B10
  (vars 0x32 name, 0x39 move); message 0x3B0B with var 0x2F = the stored
  EXP (+0xE0, 0x8011EE10); +0xB0 (friendship, 0x8011EE58) = +0xB0 + +0xE4
  (0x8011EDF8) + 0x46, capped at 0xFF (0x8011D904); +0xE4 = 0 (0x8011DE68);
  0x8025E640 (mon, stored EXP) adds it a level at a time (field 0x7A level,
  0x79 EXP, 0x801229F4 the next level's EXP; each level: 0x8011DE98,
  0x8012546C / 0x80123090 / 0x80122370 the stats, message 0x44CE var 0x2F,
  the stat window 0x80105E7C, the level's moves 0x801236F8 / 0x80123B5C,
  the forget menu 0x802600E4 when four are known); returns 1 when a level
  was gained -> 0x80128A64 (an evolution) and its scene; then sound 0x3CA,
  0x80265E7C (a ribbon), messages 0x3B0C and 0x3B0D with a YES / NO
  (0x8001E184): YES -> the name entry 0x80029660 (2, slot).
* THE E-MAIL PICTURE (0x8004E9C0): window 0x74's loop (0x8004D9C0) calls it
  when the window returns >= 0 and 0x801D16F0 (the row's +0x18) is not 0;
  +0x18 is an ARCHIVE id (`mailNNN.fsys` on the USA disc: one GS texture
  each); 0x8017B3E4 loads it, window 0x77 runs, 0x8017B1CC / 0x800F915C
  release. Window 0x77's callbacks: 0x8004E2E0 the arrows (shown with >= 2
  entries of loader type 9), 0x8004E440 the frame (>= 1), 0x8004E180 the
  marks (message 0x36CE colour 0xE6AA00FF for the current one, 0x36CF
  0xAAAAAAFF the others, centred on the element's width), 0x8004E144 an
  angle +0x70 += pi / 6 wrapping at 2 pi (sprite 335), 0x8004E510 the
  current picture at the element.
* SPRITE ROWS: the element's sprite number is the ROW INDEX (round 11);
  163 rows' +0x04 id differs from the index. Element 1224 (window 0x74's
  last: "Prev / Next") names row 296: menu_013 (360, 222) 62 x 28 - the
  same file id (0x037A) and bytes in four archives; what the port draws is
  what the row says (the look stays unexplained). Rows with w / h 0 (e.g.
  index 336, 0x150: menu_025 of pda_menu) are skipped by UiLayout.
* NATIVE 169 (0x80186284) is geometry only (the actor's view of the
  player); a trainer's behaviour loop guards with its flag and natives 32 /
  33 around the walk-up and the talk.

### Native 111, the flag table's chain, evolution, the pad records, actor collision (start.dol) - read (round 30)

`field/Move30.lua`, `field/Evo30.lua`, `Round30Import.lua`.

* NATIVE 111 (0x801CB2B8, no arguments): the PAD RECORDS at 0x80401C10
  (0x6C bytes each, found by their +0x00 id; 64 callers pass id 1 - the
  player's pad, not the second port): +0x24 u16 the held buttons, +0x26 /
  +0x27 s8 the main stick X / Y (0x800F7A7C / 0x800F7A08; mode 1 reads
  +0x58 / +0x59), +0x28 / +0x29 the C stick. 111 = 1 when the low four
  button bits (the D-pad) are set or a main-stick axis is beyond +-2.
  Story use: M3_houseC_1F's main loop waits for its script global 1 (set at
  the end of grandpa's talk after 2678) AND 111, then shows three lines
  and sets 3535 (the lab's place on the world map) and 2499.
* THE FLAG TABLE (r13 - 0x7884, 8-byte rows by flag id, 0xE09 rows): +0x00
  u8 bits 3-4 an area (r13 - 0x7934 table, 8 bytes each: +0x04 the area's
  base), bits 0-5 the width; +0x04 u16 the bit position (0 on the disc:
  filled at run time); +0x06 u16 the NEXT flag of a chain (a permutation of
  the ids - not a setter: round 29's "row naming 3535" at row 2499 is this
  link). The 0x50-byte table behind r13 - 0x790C (0x801FCA2C) is the trainer
  POKeMON table; its +0x18 is a running id (the other "3535").
* THE SPECIES ROW (r13 - 0x788C, count r13 - 0x7890; 0x11C bytes, row 0
  blank): +0x0E u16 the cry id (0x8011E15C, played by 0x80166A28); +0x9C
  five 6-byte EVOLUTION entries: u8 method, u8 -, u16 parameter, u16 target.
* 0x80128A64 (mon, mode, item, out, out2): 0 / 0xFFFF none; held item with
  hold effect 0x26: none; mode 0 = 0x801286C8 (level-up: methods 1
  friendship >= 220, 2 / 3 nothing, 4 level, 8 / 9 / 10 level + Attack
  (0x8011F130) > / = / < Defense (0x8011F104), 11 / 12 level + (personality
  >> 16) % 10 < 5 / >= 5, 14 level + a free party slot -> out2, 15 beauty
  (0x8011ECC0) >= parameter; the last passing entry wins), mode 1 =
  method 7 with the item, mode 2 = methods 5 / 6.
* 0x8012805C (mon, target, method, out2, party, dex, cancelable, fade):
  0x80128524 builds the evolved copy (0x8011DFF0 species, 0x8012546C stats;
  the name follows when it equalled the species name, 0x800F9EE4 /
  0x8011DEE4; method 6 clears the held item; the new species' moves of the
  current level: 0x801236F8 / 0x80123B5C, the ones without a free slot
  listed), the scene process 0x8026132C (0x80260EBC calls the scene
  0x80260910 and the forget menu 0x802600E4), then
  0x8011F5FC copies it back and 0x80123D58 sets the moves picked in the
  forget menus; out2 (method 14) is added to the party (0x80128300 /
  0x8012A08C).
* THE SCENE 0x80260910 (scene, cancelable, mon, new): message 0x4401, the
  old cry; 570 frames of an animation table (0x8027A488: u16 clip, u32
  which model); sound 0x3D3 when the cry ends, 0x3D4 30 frames after 0x3D3
  ends; from frame 120 with 0x3D4 started, pad bit 0x200 (B) stops it
  (0x3D4 fades, message 0x43FF, returns 0); else the new model, the new
  cry, message 0x4400 (0x32 the old name, 0x4E the new species, 0x5D sound
  0x3D2), returns 1.
* AFTER A BATTLE (0x8020B058): won, battle flag 0x24 (the kind row's byte
  +0x08: 0x8020E3C8; the flag switch 0x801F54A4 maps 0x20 / 0x24 / 0x25 /
  0x26 to bytes +0x04 / +0x08 / +0x09 / +0x0A) and 0x801F9034: each party
  slot that is not Shadow (0x8011FC74) and whose battle copy's field 0xD0
  is set -> 0x80128A64 (mode 0) -> 0x8012805C (.., 1, 1, 0).
* THE PURIFICATION (0x8025E9BC) calls 0x80128A64 / 0x8012805C when
  0x8025E640 returns 1 (a level gained), before the ribbon line.
* THE FORGET MENU 0x802600E4 (mon, move): messages 0x4243 (+ YES / NO),
  0x4242 (+ YES / NO), 0x4241, 0x4248, 0x423D (vars 0x32 / 0x39).
* ITEMS USED ON A SPOT: 0x8000D710 runs the function 0x80019070 found with
  0x8012BAD0 (fn, item, ...): the item is the function's first parameter
  (M4_out's device function compares it with the five disk items).
* ACTOR COLLISION (0x8010FAF4): 48 entries of 0x14 bytes at +0xA00 of the
  field object (0x8010CBD0): +0x00 / +0x04 the actor, +0x08 radius, +0x0C
  height, +0x10 flags (bit 0 in use, bit 1 off: 0x8010FFC4). A character's
  entry radius is its character row's +0x18 (0x8018CB5C -> 0x8018F5E4); the
  test is the distance against the SUM of the two radii.

### The name entry, the evolution scene's effects, The Under's disks (start.dol, scripts) - read (round 31)

`field/Name31.lua`, `field/Evo31.lua`.

* THE NAME ENTRY: 0x80029660 (kind, slot) fills the record 0x803A2068
  (+0x00 the name, u16 characters; +0x18 the kind: 0 the player, 1 the
  partner, 2 a party POKeMON, 3 a box; +0x1C the slot; +0x20 "changed";
  +0x28 1) and opens scene 0x390 (`name_entry_menu`); the archive's script
  calls NATIVE 23 (0x80028FBC). Native 22 (0x80029760) is the scripts' own
  entry to the same scene.
* THE KINDS' ROWS (0x80266DD8, 16 bytes each): u32 the title message, u32
  the longest name (7 / 7 / 10 / 8), u32 a default-name list and its count
  (kinds 0 / 1 only: three messages each); 0x80266E48 four model words (the
  backdrop's object per kind).
* NATIVE 23: the old name into a buffer (kind 2: 0x8011F4F0), the backdrop
  object 0x803A2094 (kind 2: the member's model, 0x80109C88), window 0x6F;
  with default names, window 0x70 (the list; NO NEW NAME -> the keyboard)
  and message 0x2EF6 + YES / NO; else the keyboard 0x800281F4 (record, old
  name, kind, slot, 1); kind 2 then 0x8011DEE4 stores the name; +0x20 =
  the name differs from the old one (0x800F9EE4).
* THE KEYBOARD (0x800281F4, window 0x6E, its user data 0x38 bytes: +0x18
  the record, +0x1C kind, +0x20 slot, +0x24 page, +0x28 column, +0x2C row,
  +0x30 a float saw, +0x34 length, +0x38 / +0x3C the cursor's home): the
  name starts EMPTY; after the window: an empty name or one space keeps the
  old name; sound 0x440, var 0x4D = the name, message 0x2EF6 + YES / NO
  (0x8001E074); with the last argument 1 only YES ends it.
* WINDOW 0x6E'S INPUT (0x80027D58; the menu pad 0x80404ADC: +0x04 pressed,
  +0x06 repeat): 0x40 page (sound 0x27), 0x10 A = 0x80027AA4 (a grid key:
  its character, the blank key 0x2EFC = a space 0x2EF9, appended - the last
  one replaced when full - sound 0x24; the right column: row 0 page, rows
  1-2 delete (0x25), row 3 done), after A a full name moves the cursor to
  column 15 row 3; 0x20 delete the last (0x25); 0x400 the last character's
  case partner (0x80027960 over message 0x2EF7's pairs; 0x24); 0x800 done.
  Repeat bits 8 / 4 column +-1 (0..15), 2 / 1 row +-1 (0..3; column 15:
  down from 1 -> 3, up from 2 -> 0), 0x23 when it moved.
* THE PAGES (0x80266E18, 0x18 bytes): u8 x3 a colour (the grid frame
  1007 / the page button 1008 take it, 0x8002641C / 0x800263B0), u32 the
  page's name, then 4 u32 row messages (15 keys each).
* WINDOW 0x6E'S ELEMENTS' CALLBACKS: 1039 the grid (0x800275F4: a key every
  27 px centred, rows 35 apart); 1022 the cursor (0x8002749C: home + 27 /
  35 per step, grows by 0.25 x t, hidden on column 15); 1034-1036 the
  button cursor (0x8002730C: rows 0 / 1-2 / 3 through r2 - 0x7D78, grows
  and fades by 1 - t); three name boxes by the longest name (7: 1023-1033
  + 4799 / 4800 + text 1040; 8: 1045-1059; 10: 4801-4817) shown by the
  kind's length (0x80026680 / 0x800266C0 / 0x80026700); the name a
  character every 26 px with the key under the cursor drawn at the end at
  alpha 255 x (1 - t) (0x80026D98); 1041 the other page's name, 1042 /
  1043 messages 0x2EF4 / 0x2EF3, 1044 message 0x2EF5 in 0x509100; 1037 /
  1038 the gender mark (0x801231A4 0 / 1); window 0x6F's 1006 the title
  (var 0x4E = the species, 0x8011F5C8). t: 0x800280FC adds 1/30 a frame
  and wraps at 1.
* THE EVOLUTION SCENE'S CRIES: 0x80260910 plays the old species' cry
  (0x8011E778 -> 0x8011E15C, the species row's +0x0E) through 0x80166A28 -
  an ordinary sound id - after message 0x4401; the new species' cry before
  0x43FF, the old one before 0x4400.
* THE EVOLUTION SCENE'S EFFECTS: scene 0x386; 0x80260EBC makes the two
  POKeMON models (0x801DE190); the table 0x8027A488 (8-byte rows: u16 id,
  u32 0 = the old / 1 = the new model) names five ids (0x4A, 0x5E, 0x5B,
  0x5C, 0x5D) played with 0x801DA94C / 0x801DA9E8 - the disc's six
  `wzx_evolution_*` archives (pre / start / end / cancel a-c, type 0x20
  move-animation sequences) and `evolution.fsys` (one type 0x02 file) are
  the scene's effects. **Not ported** (no .wzx player yet).
* THE UNDER'S DISKS (room scripts; no new code): the R-DISK (504) is
  SILVA's gift (M4_out fn 22, main loop region, after 1090 / 2701: the
  labo's POWERUP PART chain 2803 -> 1086 -> 1087 / 1088 -> 1089 -> 1090);
  the L-DISK (505) is the old man's (fn 15) for item 531 (box 40, room 62,
  needs 3533 - set in the garage B2_1). Round 30's "no script constant"
  searched the wrong pushes. M4_out's houseA door (door 50) needs 1094.
* NATIVE 195 (round 32, 0x8011392C): word +0x0C of the room transition
  record 0x80408378 - the entry index (0-based) the last room change asked
  for. Arrival scenes pick their side by it (subway B2_1's first-visit
  scene: 0 the west top, 1 the east top). Natives 94 (0x8011394C) and 180
  (0x8011393C) read words +0x00 and +0x04 of the same record.
* SUBWAY B2_1 (room script + collision; no new code): two top floors (y
  240) reached from B1's two doors (B1 t0 -> entry 1 west, B1 t1 -> entry 2
  east); only the east top leads down: a ramp to the 210 landing, then the
  stair landings at 210 / 150 / 90 / 0, each with a trainer (fn 6 / 7 / 8:
  battles 333 / 336 / 339, sight regions fn 12 / 13 / 14; fn 9 battle 342
  on the floor, 1102) - the way to B3 (t3) is at the bottom. The middle
  lift (fn 10, planes 4 / 5) needs 3533 (the garage).
* THE UFO'S STATIONS (M4_out): plane 11 (fn 26) the centre - rides when
  g6 = 0 and a disk set g5; planes 12 / 13 / 14 (fn 29 / 27 / 28) the far
  stations - each rides home (g5 = g6 = 0) when the UFO stands there (g6 =
  1 / 2 / -); the R-DISK's ride (g5 = 2) ends at plane 13, houseA's side.

### Interaction points (common_rel) - read

`src/colosseum/RoomLinks.lua`. One table of 0x1C-byte rows (594) found by
its shape (not by address): u8 METHOD (1 walk into, 2 come near, 3 press
A, 4 **unknown**), u8 0, u16 ROOM ID, u32 TRIGGER ID (the .ccd trigger
plane's low 16 bits), u32 SCRIPT FUNCTION (0x0596xxxx = the common
script's function xxxx, 0x0100xxxx = the room script's), u32 x4
parameters. Common functions: 4 WARP (target room id, target entry point
0-based, a sound flag; room 0x38E = the world map), 5 open a door (door
number), 6 elevator (this lift, target room, target lift, direction), 0x0B
show a message (message id), 0x0D the PC (round 7: press-A rows in the
15 rooms with a PC; their trigger id names a slot-4 press-A plane), 0x0C
(walk-in rows in the Realgam domes) / 0x13 (press-A rows in houses)
(**unknown**). Round 6:
the lift's target room is matched like a warp's and Wes arrives at the
entry point nearest the trigger plane of the target lift (the target
room's lift row with that lift number); 108 door rows (method 2, door
numbers 81-96 and up) are the automatic doors (not animated yet).

ROOM IDS are the game's own numbering - not the REL module id, not the
archive id. No table naming them was found (common_rel and start.dol were
searched for every stride and field width against the rooms that could be
identified by hand). The importer MATCHES each id to a room archive from
the disc's own evidence (FieldImport / RoomLinks: triggers present in the
.ccd, room-script functions present in the .scd, entry points present,
press-A message ids present in the .msg, warps whose way back lands next
to the trigger left by, area-prefix neighbours, archive-id order for
ties): 93 of ~140 ids matched, all the Phenac rooms checked by walking;
the others are **unverified** (unmatched ids keep their links out).
Round 7: a press-A row whose id is one of the room's slot-4 planes counts
for the room (+2), and the matcher runs 6 rounds (was 3): 98 ids matched
(Agate's house B / PC / mart and The Under's bottom / entrance rooms
added and walked; four Realgam ids moved to fit the id runs, the casino
lost; 148 of 164 warps land next to a way back, the same 16 misses).
Round 8: a run of ids left between two matched ids takes the rooms left
between those rooms' archive ids, in order, when the counts agree and the
hard checks pass (`RoomLinks.fillRuns`): 102 ids (Pyrite's second guild
room and mart, The Under's two colosseum battle stages - rooms with no
entry points); 152 of 170 warps land next to a way back.

### Room REL (type 0x1C, named like the room) - read (placements)

A GameCube REL (version 3) whose code is only a prolog: it stores
pointers to its data section's tables into the DOL's globals. The tables
are found through the module's SELF relocations (type 1 ADDR32 words in the
data section pointing into it): a pointer to a u32 COUNT immediately
followed by a pointer to the TABLE; the row size is the table's span over
its count (up to 8 bytes of padding after the rows). `src/colosseum/RoomRel.lua`.

* Data section header: u32 0, u32 0, then a byte 0, the room number, flags.
* **0x10 entry points**: s16 facing (degrees; forward = (sin, cos) in XZ:
  0 = +z, 90 = +x), u16 0, f32 x, y, z. 316 on the disc.
* **0x24 character rows**: u32 flags (top nibble 7/F/D/B/5/9/1, then
  0x8/0x4/0x9; round 5 survey below), s16
  facing, u16 CHARACTER MODEL ID (the character table's row), u16
  character id (scripts' handle; 0 on many), u16 0, u32 1, u32 0, u32
  script function (0x0100xxxx or 0), f32 x, y, z. 783 rows in 164 RELs.
  Several rows can share a spot with different models (story states: the
  script picks); rows at the origin with no script are placeholders.
  Round 5 survey of the 113 shared spots: 98 hold three rows - the first
  with a talk script, flag bit 23 (0x00800000) and a character id under
  256; the second bit 23 (62 spots) or bit 22 (36), no script; the third
  **bit 22** (0x00400000), no script (the trainers of the Mt. Battle / valley areas: later rounds
  of the same spot). So bits 22 / 23 look like story-phase groups and a
  row with no script is a state the room script switches to (via its
  character id); which story flag selects them is in the scripts (the
  natives that take character handles: **not decoded**). The field shows
  the row with a talk message at a shared spot.
* **0x18 markers**: six floats (253 rows in 35 rooms; the first three
  look like a position, some equal an entry point; the rest **unknown**).
  In the houses the 0x18-byte table is NOT floats (round 5): u32
  0x01000100, u32 row index, then (u16 id, u16 kind) pairs and a sub-index
  - the rows of the TV-news / prop objects whose models the archive ships
  (**unverified**; RoomRel still reads them as six floats).
* 3 tables of other sizes (0x1A, 0x1D, 0x29 bytes a row) are not read.
* Round 6, character rows: a row is shown when its flag word has BIT 31;
  the setup functions switch rows by INDEX (native 50) and groups
  (native 118) after the story flags (Phenac: the three raid rows have no
  bit 31 and are switched on at milestone 1002, off again at 1004). The
  u32 at +0x10 is a second room function (a behaviour loop: native 71),
  not run yet.

### The field character table (common_rel) - read

0x2C-byte rows, row 0 blank, **row 1 the player (Wes: `ken_b1`)**, 150 rows
(149 with a model). `src/colosseum/CharTable.lua` finds it by its shape
(the longest run of rows whose file field names a type-4 file on the disc;
common_rel has a second, smaller table of the same shape), not by address.

* +0x00 u8 flags (0x40 on the female characters), +0x01 u8 x8 animation
  SLOTS (a 0-based clip number of the model, 0xFF none): **slot 1 idle,
  slot 2 walk, slot 3 run** (checked on the player: clips 2 / 3 / 4 of
  `ken_b1`; the walk's and run's feet sweep, the run swings the arms and
  the coat), slots 4-8 rarer (**unverified**), +0x09 u8 **unknown**.
* +0x0C u16 the model's FILE ID (the fsys entry id: global on the disc,
  the same file under the same id in every archive), u8 file type (4), 0.
* +0x10 f32 x3: 9, 13, 4 on almost every row (talk range?, height?, body
  radius - the field uses the third as the radius); +0x1C f32 x4: -75, 75,
  -30, 50 (head-turn limits?, **unverified**).
* Round 44 (start.dol): **+0x10 = the walk clip's ground distance per
  cycle, +0x14 = the run clip's** (0x8018E1C4 sets the character's walk
  speed +0x34 = +0x10 / the walk clip's frames at 0x8018E5F8 and its run
  speed +0x38 = +0x14 / the run clip's frames at 0x8018E678; the clips by
  slot through 0x8018F4C8, kind 2 = slot 2, kind 3 = slot 3). Kept as
  `characters[id].stride = { walk, run }` from cache 46.

### Items and marts (start.dol, pocket_menu's REL) - read (round 7)

`src/colosseum/ColosseumItems.lua`, written at import to
`data/generated/colosseum_items.lua`.

* THE ITEM TABLE is in the main executable: 0x28-byte rows, row 0 blank,
  unused ids blank. +0x04 u8 the bag pocket (1 balls, 2 medicine, ...,
  5 key items), +0x0A u16 the price, +0x0C u16 the coupon price, +0x14
  u32 the name's message id (in the common text), +0x18 u32 the
  description's id, +0x1C u32 a parameter (the HP a potion restores ...);
  the other bytes **unknown**. Found by shape: the longest run of rows
  whose name and description ids count up by one, then past blank rows
  and rows with only a description.
* THE MART LISTS are in pocket_menu's REL: u16 item ids, each list ended by
  a 0, then a table of u32 words (u8 kind, u8 sub, u16 the list's start
  index in the id array): the row number is native 25's mart number. 14
  marts on the USA disc. Found by shape (rising start indices, each one
  landing right after a 0 of the id array).

### Menu textures (type 0x12 "GS textures") - read (round 9)

`src/colosseum/UiAssets.lua` (import), `field/GameUi.lua` (run time).

* A 0x80-byte header: +0x00 u16 width, +0x02 u16 height, +0x04 u8 bits per
  pixel (0x20 / 0x10 / 0x04), +0x05 u8 1, +0x0B u8 the FORMAT, +0x28 u32 the
  pixel data's offset (0x80); then GX tiles. Format bytes seen in the menu
  archives: 0x45 = RGBA8, 0x90 = RGB5A3, 0x44 = RGB565, 0xB0 = CMPR (other
  bytes: skipped and counted at import; none in the archives read).
* The menus' textures are ATLASES: window pieces, frames, cursors (the
  pointing hand, the "next" triangle), labels, icons, bars, the world map
  picture - many on one image. Their rectangles are NOT in data the port
  can read: the menu code (DOL / the menus' RELs) places them. The importer
  finds each piece as an island of non-transparent pixels (4-connected,
  touching boxes merged) and keeps its box and average colour; the runtime
  names a piece by a point inside it.
* Where they live: `field_common` (the field menu frame and the dark window),
  `common` (HP / EXP bars, status and type labels, the battle HUD pieces),
  `pocket_menu` (the bag / mart panels, selection outlines, quantity and
  money pieces, the summary atlas, ribbons, status labels, ball icons),
  `pcbox_menu`, `topmenu` (the hand cursor, the "next" triangle, the top
  bar), `world_map` (the map picture, its markers, ten location snapshots).
  Other menu archives (battle / colosseum / P*DA / name entry / options)
  have their own atlases and 3D backgrounds (type-4 DATs with a type-0x18
  camera); the P*DA's gadget is used from round 10 ("The P*DA gadget"
  below), the others not yet.
* Each menu archive carries a small font (type 0x0C): only the kanji its
  Japanese text needs (same glyph layout as below); the Latin fonts are in
  common_rel.
* MOTION (slides, the cursor's bob, pulses, digit rolls) and SOUNDS are
  code, not data: the port's motion is a reconstruction, the menu sounds
  (snd_se) are not played yet.
* Round 10: the pieces' RECTANGLES are data after all - the sprite table
  below. Round 9's islands are kept where a piece is several sprites.

### Sprites (start.dol) - read (round 10)

`src/colosseum/UiSprites.lua` (import), `field/FieldSprites.lua` (run time).

* One table of 24-byte rows in the DOL's data: +0x00 u32 the texture as a
  file reference (file id << 16 | 0x12 << 8 | 0; 0 = no picture; values
  below 0x20000 = a picture made at run time), +0x04 u16 the SPRITE ID
  (unique per row), +0x06 u16 0, +0x08 u32 flags (low half 0; the high
  byte is 0x90 on most rows, 0x80 / 0xA0 / 0x10 on some, the second byte
  set on a few: **unknown**), +0x0C u16 0, +0x0E u16 0xFF / 0x80 / 0
  (**unknown**: an alpha or a mode), +0x10 u16 x, y, w, h: the piece on its
  atlas in pixels.
* ~980 rows, ~100 textures (every menu archive's atlases). Found by shape:
  the longest run of such rows (a couple of rows that do not read as
  sprites may sit inside it).
* The field menu's frame is several sprites (a top part, a row, ...) on
  menu_040; the dark message window is one sprite of the same atlas. Which
  sprites a menu draws, WHERE on the screen and how they move is still in
  the menu code (**not read**): the port keeps its layout.

### Script natives table (start.dol) - read (round 10)

* The script VM's natives are one table of 12-byte rows indexed by the
  native's number: +0x00 u32 the function's address (0 = none), +0x04 eight
  u8 argument types (1 = an integer, 2 = a float, 0 = no more). ~250 rows.
  Checked against the natives read from the scripts: 28 (kind, seconds) is
  int, float; 40 / 41 three floats; 59 / 60 (s, id, x, y, z) int, int,
  float x3; 157 one float. Found by shape: rows of a code address + type
  bytes <= 2 around a known native's function.
* Native 27 (no arguments) is the P*DA (only pda_menu's script calls it);
  pocket_menu's script picks 16 / 20 / 26 by a stored number; name_entry
  menu's calls 23.

### The P*DA gadget (pda_menu) - read (round 10)

`src/colosseum/MenuGadget.lua` (import), `field/FieldGadget.lua` (run time).

* `pda_00` (type 0x02, read like a room DAT): one model set of 35 joints,
  one material with the device's texture and four plain ones (the screens'
  green), ONE clip of 29 frames (11 joints move: a cover turns half a
  circle, side parts slide and turn out), the scene's camera set and light
  set (an ambient + one infinite light).
* Its camera: eye (0, 0, 71) -> the origin, near 0.1, vertical field of
  view ~41.5 degrees, a 640 x 480 viewport. The eye RIDES A PATH: the eye's
  WObjAnim AObjDesc +0x0C (the animated object) points at a JObjDesc with
  the spline flag 0x4000 whose +0x10 is the spline (u16 type, u16 point
  count, f32 tension, +0x08 the points (f32 x3), +0x0C the total length,
  +0x10 the segment lengths); the eye's track type 4 is the position along
  it (0..1 over the clip's 29 frames): a dolly in from z 133 to 71.
* Native 27's code: references the scene's parts by file id << 16 | part
  << 8 | n (0x10 the model set, 0x16 the lights 0-2, 0x18 the camera, 0x02
  the whole DAT); sets the clip's frame to 0 and rate to 1.0; plays the
  scene's camera with native 42's code and waits for native 46's; plays
  sound effect 0x448; waits until the clip's end flag; then a three-choice
  menu (the P*DA's pages: e-mail, Snag List, Strategy Memo - their own
  functions; Strategy Memo loads pda_bg / pda2_bg with cam_PDA_bg /
  cam_PDA2_bg); leaving fades to black (native 28's code, kind 3, 0.8 s).
  No closing clip.
* No other menu's code loads pda_00: the field menu, the bag and the party
  are not drawn on the gadget in the game.
* `pda_bg` (type 0x04): 7 joints, one looping clip of 299 frames; pda2_bg,
  menu_bg00 / menu_bg01 (other menus' backgrounds): no clips. Their
  cameras are ordinary event-camera DATs.

### Menu windows, elements, animations (start.dol) - read (round 11)

`src/colosseum/UiLayout.lua` (import), `field/GameWindows.lua` (run time).
Four getters of one shape sit together in the DOL (`lwz r0,-d(r13)` the
count, `mulli r4,r3,SIZE`, `lis / addi` the base); the sprite getter's
base is the sprite row's +8. The tables:

* ANIMATIONS: 12-byte commands, an animation id = its first row, run to a
  row with op 0. +0 u8 flags: 0x80 relative to the current position,
  (flags >> 5) & 3 the curve (0 / 3 linear, 1 (t/d)^2, 2 sqrt(t/d)),
  (flags >> 3) & 3 keep x / keep y; +1 u8 op; +2 i16 frames; +4 / +8 i32 a,
  b. Ops: 0 end, 1 wait, 2 a flag (bit 1 of the object), 3 move to (a, b),
  4 / 5 none, 6 scale to (a, b) percent, 7 colour to RGBA a (linear), 8
  the sprite a, 9 move home, 10 loop to command a (frames = count; flag
  0x80: forever), 11 a flag. Moves run before the commands each frame;
  positions are truncated to whole pixels.
* SPRITES: the round-10 rows, indexed by ROW (the code's number).
* ELEMENTS: 28-byte rows: +0 u8 flags (0x80 choosable, 0x40 last), +1 u8
  alpha, +2 i16 x, y, w, h (the 640 x 480 frame, relative to the window;
  a negative width = mirrored), +0x0A u16 sprite, +0x0C u16 a second
  sprite, +0x12 u16 message id, +0x14 u32 a draw callback, +0x18 u16 the
  next element (lists are linked; rows appended later sit at the end).
* WINDOWS: 28-byte rows: +0 u16 flags, +4 i16 first element, +6 / +8 i16
  position, +0x0C.. callbacks (one is the window's controller).
* The field menu's controller (window 0x41's callback) plays window
  animation 1 when it opens and 7 when it closes, 0x10 on the chosen button
  and 0x15 on the one left; the buttons' callback centres the text
  (y - 2) in RGB 30,240,0 (chosen) / 30,82,95. Native 27 (the P*DA) opens
  windows 0xF0, 0x10D, 0x71, then 0x97-0x9A and runs 0x72 (four choices:
  Snag List -> function with windows 0x2B-0x32, Strategy Memo -> 0x35-0x3B,
  0x96, 0xA1, 0xA2, 0xCE, e-mail -> **not read**).
* Sound ids 0x23-0x26 are the menus' (calls in several menus' code).
  Round 12: the window code (0x801028B0) plays a window's input sounds
  itself: the window row's byte 0 & 7 picks a SOUND SET (common_rel, below)
  and the code plays its +4 on a cursor move, +6 on a decision, +8 on a
  cancel, +2 when a close is requested, +0 when the window opens
  (0x80104E80) - **read**.

### The field menu's code (start.dol) - read (round 12)

Round 11's "not in the DOL" was wrong: the field menu is the function at
0x8000D710 (no REL holds menu code: the non-room RELs' code sections are
prologs only). In order:

* the screen value ramps 0 -> 50 over 20 frames (0x8010206C; the per-frame
  draw 0x801093C8 multiplies the screen by 255 - 255 v / 100), the music
  volume drops (0x801661D0 (0x55, 500 ms));
* window 0x41 (0x109 once flag 0x8AE is set: three buttons) is RUN as a task
  (0x800F07A8 with the callback 0x8000DAB0: run the window, keep the chosen
  index);
* the index: the window instance is closed at once (0x80102510: the
  instance's close flag; no wait), then 0 calls the party menu
  (0x8001BDF4), 1 switches to scene 0x392 (0x8004BE0C), 2 to scene 0x38F
  (0x80018F88, which may return an item to use), 3 / cancel leave; after 0 /
  1 / 2 the loop runs the window again;
* leaving: the window's close (0x80102428), the ramp back to 0, the music.

Scenes are switched by 0x800FF730 (id; native 98 is that function). The
only code loading pda_00 (resource 0x0C54xxxx) is native 27; pda_bg is
loaded by the P*DA pages' functions; the party menu and pocket_menu load no
model.

### The P*DA's page (start.dol, native 27) - read (round 13)

* After the clip's wait: the scene's three lights get 0x800DCC34(light,
  0) (byte +1 cleared: switched off), the model set's flag bit 0x2 is
  cleared after window 0x71 runs (0x800E4014(model, 0)).
* Windows: 0xF0 and 0x10D (one 640 x 480 element each; 0x10D's sprite row
  has flags 0xA0 and an empty rectangle - a FILL, its alpha set by the
  element callback 0x80044378 from a float of the pages' state), 0x71 run
  with an argument block (+0 three colour bytes 0, 255, 0; +4 a pointer to
  the title's message id: the main page and each page store their own),
  0x97 / 0x98 / 0x99 / 0x9A, then 0x72 run (four choices: element order
  Snag List, Strategy Memo, e-mail, Cancel; choice 0 / 1 / 2 call
  0x8003C7C0 / 0x80044630 / 0x8004C120).
* 0x8004A47C lays the entries out by story flag 0x3F0: two tables of four
  y's in the small-data area (r2 - 0x7928 / - 0x7920; set / unset), written
  minus 6 into the entries' and the arrows' rows (+4 of the element row);
  two tables of twelve y's (0x8026719C / 0x802671B4) for the rings. Unset:
  the Strategy Memo goes to the fourth slot and is not shown.
* The entries' callback (0x8004A7A8 for their ids) sets their alpha from
  255 - the pages' x offset (a fade-in); the offsets start at 300 / -100.
* Sprite rows: some name a texture whose size cannot hold the rectangle
  (row 480: 640 x 100 on a 558 x 601 texture); the window's other atlas
  holds it. Rows with flags 0xA0 and an empty rectangle (984, 398) are
  fills (party / summary window 0x53 has a full-screen one).
* Card messages: code 0x38 (one byte: a colour index), code 0x53 (one byte:
  the value right-aligned in its box), 0x50 a number, 0x4C the play time;
  code 0x07's byte picks the font.

### The bag's windows (start.dol, native 16) - read (round 13)

Native 16 (0x80018F30) runs 0x59 (the bag: list panel 318, 153, 282 x 240
in a frame; a cursor bar of three sprites + an icon at y 149, 30 high; six
choosable tabs - five pockets + CANCEL; a title box; a description box 26,
343, 216 x 66), 0x5A (five choices) / 0x5F (four choices) for an item's
actions, 0x107 (shared). What the list's callback draws per row: **not
read**. Round 15: 0x5A's five text boxes share one callback (0x80014C38):
the box's index among the five minus (5 - count) picks an entry of a
run-time list (12-byte entries: +0 the string, +8 bit 0 greyed, drawn
0x7F7F7F) - the list is bottom-aligned. Labels: common 305-308 (the use /
give / toss / cancel rows), 309 the prompt. The code that builds the list: **not
read**.

### common_rel's tables by the DOL's globals - read (round 12)

common_rel's prolog stores its tables into DOL globals: per table four
relocations (module 0 ADDR16_HA, self HA, self LO, module 0 LO = "global =
table"); a table's row count is the u32 the neighbouring global (- 4)
points at. `src/colosseum/RelModule.lua` follows them; `ColosseumTables.lua`
reads these (globals as r13 offsets, from the code that reads them):

* SOUND SETS (r13 - 0x798C): 10-byte rows, five u16 sound ids (open,
  close, cursor, decide, cancel).
* TRAINERS (r13 - 0x78FC; getter id * 0x34): 0x34-byte rows: +0x04 u16 the
  first of the trainer's POKeMON rows (six slots), +0x08 u32 the name id;
  +0x02 / +0x06 / +0x12 u16 and three u32 text ids at +0x24 / +0x28 /
  +0x2C **unverified**.
* TRAINER POKeMON (r13 - 0x790C; getter id * 0x50): 0x50-byte rows: +0x00
  ability slot, +0x01 gender, +0x02 nature, +0x04 level (u8s), +0x0A u16
  species, +0x0C u16 ball, u16 moves at +0x36 + 8k; species 0xFFFF = empty.
  Species / level / moves checked on story trainers; the other columns
  **unverified**.
* BATTLES (r13 - 0x78CC; native 102's argument): 0x38-byte rows, the sides'
  trainer ids as u16 at +0x18 + 8k (side 0 = the player's row).
* SCENES (r13 - 0x7864): 0x4C-byte rows, +0x04 u32 the archive (the fsys
  header's id), +0x0C u32 the scene id. P*DA 0x392 -> pda_menu, ITEMS and
  the marts (native 25) 0x38F -> pocket_menu, the PC 0x391 -> pcbox_menu,
  name entry 0x390, world map 0x38E.

### Windows by native (start.dol) - read (round 12)

From each native's code (window run / load calls with a constant id): the
message box is window 0x40 (natives 7, 54, 182, 224; one element: the
box's rectangle), a second text box 0x50 (native 9); the party menu (natives
19 / 20, the field menu's POKeMON) runs 0x63 (six slot elements: two big on
the left, four on the right; a bottom frame of three sprites; element 943
the prompt line) and the action windows 0x6B / 0x6C / 0x6D / 0x108 / 0x10F;
0x107 is shared by many menus. What the slots draw (their callbacks):
**not read**.

### The party's action window and the summary (start.dol rows) - read (round 14)

* Window 0x6B (the field party's actions): three frame sprites and four
  choosable text rows whose message ids name the summary / switch rows
  (pocket_menu) and the item / cancel rows (common); its sound set is the field menu's (1). 0x6C /
  0x6D / 0x108 / 0x10F are the same frame with other rows (the battle / PC
  callers').
* Window 0x53 (the summary's frame; sound set 6): a full-screen first
  element whose sprite (398) is made at run time, the top banner and the
  page-name pictures (three callback sprites, one per page), the picture
  box (19,116 195x177), the name / species / Lv / gender / item boxes, the
  page and Exit boxes; flag-0x10 elements wait for an animation.
* Window 0x54 (the info page): labels by message id (trainer, trainer
  number, type, the six stats, experience, to the next level) with their value boxes to the right
  on the same line, the EXP bar (frame sprite + a run-time fill), two text
  line pairs (ability; the nature line). What the callbacks write: **not
  read** (the port places its values by the labels).
* Round 15: the summary's pages are 0x54 info, 0x56 moves (five 388 x 25
  row frames at 235, 92 + 26k, a 79 x 27 type box per row, power / accuracy
  labels 11221 / 11222 with boxes 357,249 / 530,249, a 351 x 39 description
  box), 0x58 ribbons (a ribbon grid, the ribbon count box 443,87); 0x57 is
  0x56's move-choosing variant. Window 0x53's three page-name pictures in
  element order show info, ribbons, moves (seen; the callback is not read).
  Message 11213 (the nature line) carries control codes 0x55 (the nature
  name) and 0x34 (a number: the level met).

### The summary's POKeMON picture (start.dol, .pkx) - read (round 17)

`src/colosseum/PkxImport.lua` (import), `field/FieldSummary17.lua`.

* THE SPECIES -> MODEL TABLE (0x80370BD0, read by the model maker
  0x801DE190 (species, personality, shiny)): 12-byte rows by species, +0x00
  u32 the archive id (the fsys header's), +0x04 u32 the file (id << 16 |
  0x1E << 8), +0x08 u32 the species' name id. An empty row falls back to
  row 282's model; species 201 reads its own 8-byte-row table (0x80374E40,
  by letter: the personality's letter modulo the table's count); a shiny
  POKeMON looks its species up in a third table (0x80374F20: u16 species,
  then the two words) first.
* THE .pkx HEADER (0x40 bytes): +0x00 u32 the DAT's size, +0x04 u32 a
  trailing block's size, +0x08 u32 the MOTION count, +0x0C i32 the SIZE
  CLASS (-2..3), +0x10 u32 a kind (5 on the models seen), +0x14 / +0x18 /
  +0x1C / +0x20 small clip numbers (the blink / mouth states: 2-frame
  clips). After the header: the DAT, the trailing block (each 32-byte
  aligned), then the MOTION TABLE: 0xD0-byte rows, +0x00 u32 a count, +0x04
  u32 the part count, +0x10.. timing words (half frames), +0x8C (u32 kind,
  u32 the DAT's animation index) per part. Motion 0 is the idle (its
  timing = twice its animation's frames on the models checked).
* THE VIEWER (0x8010A5BC opens it: a 200 x 180 request, a 256 x 256
  render texture, a camera, three lights; 0x80109C88 feeds it a party
  member; its task 0x8010A88C makes the model, sets the root's rotation
  (r2 floats: -5 / 15 degrees) and frames it in 0x8010AB00): perspective
  fov 35 at the request's aspect; the model's bounding box (min +0x5C, max
  +0x68 on the model object, a centre joint appended by 0x800E6BC8); eye
  (1, c.y, d), interest (0, c.y, c.z) with
  d = 0.8 * max(size.x, size.y) / class / tan(17.5 deg) * zoom, class by
  the size class (0.8 / 0.9 / 1 / 1.1 / 1.15 / 1.2 for -2..3), zoom from a
  per-species switch (0x8025FA20: compare / branch / float loads; default
  1); light: white at the eye + (-20, 40, 0) aimed at the centre (the
  colour block 0x80271F38: white, eye, ambient 80). The shadow aura's
  motion ids (0x25 / 0x87) come from the member's shadow flags.
* SKINNING (all models, HsdScene): a single-weight envelope vertex is in
  its joint's local space only when the PObj's owner joint has
  SKELETON_ROOT (0x2): the characters and the trainers' battle models
  (owner flags 0x86, PObj flag bit 1). The POKeMON models' owners (0x84 /
  0x8C, PObj flag bit 0) skin them like the rest: world x inverse bind.
* THE ENVELOPE MODEL MATRIX (round 39, start.dol: the envelope set-up
  0x801AAEA8, the matrix maker 0x80197A64; `Skin39.lua`): every envelope
  matrix (sum of weight x world x inverse bind; a single weight too) is
  multiplied on the right by M(owner) before the view matrix. Owner =
  the JObj whose DObj holds the PObj (HSD_JObjGetCurrent 0x8019F01C).
  Owner flag 0x2: M = none (and single-weight vertices are joint-local).
  Else x = the first of owner, owner's parent, ... with flag 0x1 or 0x2;
  x == owner: M = inverse(x.inverseBind) (PSMTXInverse 0x800A2EB4); x has
  0x2: M = inverse(x.world) * owner.world (0x801A9DF0 = inverse(a) * b);
  else M = inverse(x.world * x.inverseBind) * owner.world. The runtime
  JObj keeps the inverse bind at +0x78 (asserted "jp->envelopemtx"), its
  world at +0x44, flags at +0x14, parent at +0x0C. Consequence seen on the
  disc: under a scaled / turned / lifted SKELETON_ROOT the joints' inverse
  binds are relative to that root, and M takes the root back out (157 of
  527 .pkx models change, 13 of 1,100 type-4 models, no room). A model's
  rest pose is not always its bind pose: pkx_raikou's rest is its faint
  clip's last frame (pkx_rare_raikou's is the standing pose; same mesh).

### The JObj matrix rules, IK effectors, RObj order - read (models round 1)

`src/colosseum/models/HsdScl.lua`, `models/HsdEffector.lua`, `models/ModelAudit.lua`;
hooks in `Skeleton.lua`, `HsdScene.lua`, `CmdlFormat.lua` (lines marked `-- models`).

* **Parent-scale compensation** (HSD_JObjSetupMatrixSub 0x801A3600, HSD_MtxSRT
  0x801A8884): every runtime JObj keeps an accumulated scale `scl` (+0x74). A joint
  without CLASSICAL_SCALE (0x8) gets scl = scale x parent.scl (own scale when the parent
  has none); a joint with 0x8 copies the parent's scl (none if the parent has none).
  Whenever the parent has a scl, the local matrix is T * Sp^-1 * R * Sp * S: element
  [r][c] of R * S times ps[c] / ps[r] (diagonal kept; 1 / (ps +- FLT_EPSILON),
  0x80478ACC). Quaternion joints (0x20000, 0x801A86B4) take the same parent scl (none on
  the disc). The earlier "scaling is classical" note held only for uniform scales. On
  the disc: 120 .pkx models and 10 characters have non-uniform scl chains at rest, more
  in their clips (pkx_cotoise's damage scales its neck 0.02 / 1.4 / 46 on z: classical
  sheared the head 20 units under the floor); rooms author it too (M3_shrine_1F_bf: a
  parent x-scale 0.00001 under a child x-scale 132,210 - classically 2.3 million units
  off; 48 DATs' vertices move, 23 of them rooms).
* **IK effector** (the JObj update 0x8019D9DC): after the usual matrix, by the kind
  (flags & 0x600000): JOINT1 0x8019E460 / JOINT2 0x8019DD00 solve only when the chain's
  effector has an active JObj-reference RObj (HSD_RObjGetByType(effector->robj,
  0x10000000, 1), 0x8019E630); an EFFECTOR whose parent has an IK hint RObj
  (type 0x40000000; RObjDesc +0x08 -> { f32 bone length, f32 rotate x }) gets its world
  TRANSLATION = parent position + normalize(parent world x axis) * bone length *
  parent.scl.x (rotation stays parent x local). The effector's own translation (the
  rest target in model-root space) is not used. Only the Phenac palm (M1_out /
  M1_out_bf: trunk = an IK chain, fronds hang from the effector) has anything under an
  effector: drawn as parent x T, its fronds stood outside the plaza wall on a stretched
  stalk. The .cmdl joint's spare word (+44) now holds the hint length (f32, 0 = none).
* **RObj position constraints** (HSD_RObjUpdateAll 0x801AED88, called from the joint's
  own update): the active (0x80000000) JObj references (0x10000000) with constraint 1
  of a joint: each target is brought up to date first (0x8019D9DC), their world
  positions AVERAGED, the joint's world translation set to it; the joint's children are
  updated after it (tree order). Constraints 2-4 (0x801AF560 / 0x801AF224 / 0x801AEFF0)
  and expression RObjs (0x801AE008) not read. The port applies the position ones in
  depth-first joint order with the subtree rebuilt (field/Rider35), now on for every
  model (field/Robj36.OFF = false): canes / staffs follow the hands, pkx_ken_a1's body
  follows its animated hip target.
* **The model audit** (models/ModelAudit, scratch `models1/lua/audit1.lua` over all
  1,805 DATs, 42 s): per model, at rest + idle / attack / damage / faint (.pkx motion
  rows) or the first three clips: bone distance, influence spread, edge stretch against
  the idle shape, idle foot height, rest vs bind, texture failures, zero normals,
  weights, billboards, non-uniform scl chains, Skin39 owners animated by a clip.
  Disc-wide: 0 texture decode failures, 0 zero normals, 3 .pkx with influence lists
  not summing to 1, 1 with more than 4 influences, 19 .pkx with billboard joints, 110
  .pkx whose Skin39 holder path a clip animates (the bake is exact only at rest).
* **Stale caches**: a cache imported as cacheVersion 40 before Skin39 landed (the
  online kits' imports) still draws every Skin39 model unbaked - GROVYLE / TREECKO
  stick-thin, RAIKOU off its bones (the user's link-battle screenshot); a re-import
  fixes it.

### Material animation, eye clips, big sets, the per-frame envelope matrix, billboards - read (models round 2)

`src/colosseum/models/` MatAnimImport / MatAnimFormat / MatAnim, BigSetImport / Ambient, Skin43,
Billboard; `.cman` / `.cenv` next to the `.canm` (cacheVersion 43); hooks marked `-- models` in
HsdScene, CmdlFormat, ColosseumImport, render/CmdlMesh, field/FieldProps.

* **MatAnimJoint** (scene_data model set +0x08, NULL-terminated, one per clip; every set has as
  many as AnimJoints, or AnimJoints 0): { child, next, MatAnimDesc* } walking like the JObj tree;
  MatAnimDesc { next, AObjDesc*, TexAnimDesc*, RenderAnimDesc* } walking like the joint's DObj
  list; TexAnimDesc { next, u32 GX texmap id (= TObj +0x08), AObjDesc*, ImageDesc** table,
  TlutDesc** table, u16 images, u16 tluts }. All 1,805 DATs: trees match, every id names a TObj
  of its MObj, no RenderAnim, no TLUT tables; 804 DATs (506 .pkx, 161 characters, 137 rooms),
  5,974 clips, 11,367 TexAnims (1,363 with image tables).
* **Tracks**: MObj 1-3 ambient, 4-6 diffuse, 7-9 specular (0..1 x 255), **10 alpha = 1 - value**
  (D1_garage_1F: material alpha 0.20 under a constant track 0.797). TObj 1 TIMG (image =
  table[floor(value)]), 2/3 translate u/v, 4/5 scale, 6-8 rotation, 9 blend, 12-15 KONST, 16-23
  TEV colours, 24 TS blend. UV tracks drive the POKeMON eyes / mouths (an atlas moved by -0.25 /
  -0.4 steps); TIMG swaps the trainers' and characters' eye pictures (images 0 -> 2 -> 0).
* **Two layers per model object** (start.dol): joints 0x800EC9DC / 0x800ECA78 (HSD_JObjReqAnimAll
  0x801A32A0 mask 0x1CB), materials 0x800EC35C (HSD_JObjAddAnimAll 0x801A2B5C with only the
  MatAnimJoint) / 0x800EC2A4 (mask 0x634), rate 0.5 a tick (0x800EC308), loop mode +0xA4
  (0x800EC208). Flag 0x2000 (0x800EC188): the material layer follows the joint clip.
* **The battle models' blink** (0x801DF1D0, per frame from 0x801DB088 over the 0x8C-byte battle
  model records at 0x80467CC0): skipped while the eye state +0x19 is not 0 or no blink clip;
  counter +0x20 += ticks (0x800D3088); chance from 10 ticks: x (2 - x) / 60, x = (counter -
  10) / 50; 1/60 from 60; 1 from 180; HSD_Randf 0x801ADC7C <= chance -> state 3, layer leaves the
  joints, the blink clip from frame 0 at 0.5 a tick, not looping, counter 0. Playing a motion
  (0x801DF070) sets state 0 and the follow flag again. The clips come from the .pkx header
  (0x801DD5E8, unless the kind +0x10 is 1-4): +0x18 -> close (+0x1A), **+0x20 -> blink (+0x1C)**,
  +0x1C -> open (+0x1E), +0x14 < 0 -> +0x4E. POKeMON: three short eye clips; trainers: blink =
  clip 0 (the 10-frame "T-pose" clip of the audit). Field characters: the same 10-frame clip 1;
  their blink driver is **not found** (driven with the battle rule).
* **Big sets**: 96 big model sets (> 24 joints) carry AnimJoints in 81 rooms; one-clip ones (fans,
  windmill blades, rollers, lamps by scale, the caves' drifting parts) loop in the field as
  their own skinned models; the multi-clip ones (the PC's 7 clips, the tower's 4) stay static
  (script driven, **unverified**). The room loader's own call is **not read**.
* **The envelope model matrix per frame**: 0x801AAEA8 rebuilds M(owner) every draw. A clip
  animates (or holds away from rest) a joint of the path x .. owner on 110 models; the rest bake
  was off by up to the model's size (COMBUSKEN, DEOXYS, MEWTWO, GROVYLE, SCEPTILE ...). The
  palette gets one slot per (joint, such owner); the slot is multiplied by M(t) M(rest)^-1.
* **Billboards**: JObj flags >> 9 & 7 (1 BILLBOARD, 2 V, 3 H, 4 R; 0x2000 P): 19 .pkx, 2
  characters (SCEPTILE's back seeds are round discs only when they face the camera). The game's
  billboard maker is **not read** (screen-aligned assumed).

### The IK solve, the PEDesc offset, TObj TEV colours - read (models round 3)

`src/colosseum/models/` HsdIK (run time), IkImport (`<id>.cik` next to the `.canm`); hooks marked
`-- models` in ColosseumImport (the .cik write), HsdScene (PEDesc +0x14, the material key's XLU bits),
models/MatAnim (HsdIK.attach on every CmdlMesh load), models/ModelAudit (L.ikChains).

* **JOINT1 0x8019E460** (joint 1 = j1, parent P, s = j1's scl or (1,1,1)): L1 = hint(j1).length *
  s.x; L2 = s.x * hint(j2).length * j2's own scale x (+0x2C) (0 with no JOINT2 child); the effector
  (first EFFECTOR child of j2, else of j1) must have an active JObj reference of constraint 1 or nothing
  is solved; T = HSD_RObjGetGlobalPosition(effector->robj, 1) (0x801AFCAC: the average of the active
  constraint-1 targets' world positions, each brought up to date first) is written into the
  effector's translation; O = P's world position (j1's own translation is not used: 0 on 1,877 of
  1,880 chains); d = T - O, D2 = |d|^2; D2 <= 1e-8 keeps j1's matrix. Bend plane: with a pole (j1's
  active constraint-3 references, averaged) q = pole - O, turned about d by hint(j1).rotate x when not
  0 (MTXRotAxisRad 0x800A3244 + MTXMultVecSR 0x800A37CC), z = d x q, y = z x d; without a pole z0 =
  j1's current world z column, y = z0 x d, z = d x y; both normalised as v / sqrt(v.v + 1e-10).
  h2 = ((2 (L1^2 + L2^2) - D2) - (L1^2 - L2^2)^2 / D2) / 4 (>= 0); a = sqrt((L1^2 - h2) / D2),
  negated when L2^2 - h2 >= D2; h = sqrt(h2), negated when hint(j2)'s RObj flags have bit 2 (0x4:
  1,822 chains; 48 without, e.g. the bikes, M2_earth_colo, bakuong, yamirami); x = normalise(d a +
  y h); j1's matrix = [x s.x | (z x x) s.y | z s.z | O].
* **JOINT2 0x8019DD00** (j2 under j1, s = j2's scl or 1): K = j1's position + normalise(j1's x
  column) * hint(j1).length * j1.scl.x; x = normalise(T - K); with joint-2 angle limits (RObj type
  0x20000000, constraint 5 = min, 6 = max, the bend angle acos(j1.x . x), negated unless hint flag
  bit 2) x is j1.x turned about j1.z by the clamped angle - **no limit RObj exists on the disc**;
  y = normalise(j1's z column x x); z = x x y; j2's matrix = [x s.x | y s.y | z s.z | K].
  Children then hang as usual; the effector is placed by 0x8019DA78 (models round 1).
* **Disc survey** (scratch models3/lua/ikscan3.lua, all 1,805 DATs): 904 models, 1,880 chains (10
  one-bone), 1,862 with a target (one each), 16 poles (pkx_bakuong, pkx_ralts, pkx_yamirami);
  hint(j1).length = |j2.translation| on every chain, hint(j2).length differs from the knee's longest
  child on 1,840 chains (SkeletonIK's reconstruction used that child). RObj kinds on the disc: 0x9/1
  (2,190), 0x9/3 (16, the poles), 0xC/1, 0xC/2, 0xC/6 (hints); **no constraint 2 or 4, no
  limit, expression or byte-code RObj** anywhere.
* **Results** (scratch models3/lua/ikcmp3.lua, restik3.lua): the effector lands on its target on
  895 of 899 IK models (4 out of reach); SkeletonIK missed by > 1% of the model size on 865; 673
  models move > 10% of their size (RALTS' gown and SABLEYE's legs were crumpled, RUI's field
  `hizuki_b1` and `blacky_b1` had no chain found before); at rest the solve moves nothing (0 of
  900 > 0.5%), so rooms drawn at rest (the palm) are unchanged.
* **The PEDesc is MObjDesc +0x14** (+0x10 is the render desc: NULL on all 30,697 MObjs): 2,746
  PEDescs, 1,631 additive (blend type 1, ONE / ONE), 543 SRCALPHA / ONE, 445 SRCALPHA / INVSRCALPHA,
  19 subtract. Round 18 read +0x10, so no PEDesc blend was ever applied, and an XLU part whose key
  matched an opaque material merged into it: S1_out's train window (set 2 joint 141, XLU + additive,
  the "light band" over the cab window) was drawn opaque in front of its glass (joint 138, alpha
  0.4) - the black band of GRAPHICS r9's win_cmp. The key now carries the render mode's XLU /
  no-z-update bits too.
* **TObj TEV colours** (TObjDesc +0x58 -> { u8 colour op, alpha op, biases, scales, clamps, colour
  a b c d, alpha a b c d; GXColor konst, tev0, tev1; u32 active }): 2,768 descs, 1,313 active
  (active & 0x40000000, the colour stage); every active one is op ADD, args a 0x85 (TEV0 register),
  b 0x80 (KONST), c 8 (TEXC), d 15 (ZERO): the texel colour becomes lerp(tev0, konst, texel) before
  the colour map; 863 with tev0 black (= konst x texel), 450 with a tev0 colour. MatAnim tracks
  12-14 (KONST r g b) and 16-18 (TEV0) animate them (the lab / garage pulses). **Not drawn yet**:
  the renderer ignores TObj TEV (needs a texel remap term in the pixel shaders).

### TEV / KONST colours (.ctev), the room loader's call, the billboard maker, the field characters' eyes - read (models round 4)

`src/colosseum/models/` TevImport (import, `<id>.ctev` next to the `.canm`), TevColor (run time: THE
ACCESSOR the renderer reads), RoomAnim, StageAnim; changes in MatAnim, Ambient, BigSetImport, Billboard;
hooks marked `-- models r4` in HsdScene (material key), ColosseumImport (.ctev write), battle/BattleApp
(StageAnim.install).

* **The TObj anim callback** (start.dol 0x801BE85C, a 25-way switch on the track type, table 0x8036D734):
  tracks 12-23 write `(int)(255 * clamp(v, 0, 1))` (truncated) into the run-time TEV copy (TObj +0xA8)
  bytes +0x10 .. +0x1B: 12-15 KONST r g b a, 16-19 TEV0, 20-23 TEV1; 24 (TS blend) clamps into +0x50.
* **The .ctev file**: "CTEV", u32 version 1, u32 count; per entry u16 material (1-based .cmdl material),
  u8 layer (0 base map, 1 environment map), u8 0, then the TObj's 32-byte TEV desc as on the disc (colour
  op, alpha op, biases, scales, clamps, colour a b c d, alpha a b c d, konst, tev0, tev1 at +0x10 / +0x14
  / +0x18, u32 active BE at +0x1C). Only TObjs with a stage bit (active & 0xC0000000) are written. The
  material key carries the desc (`|t<hex>/<hex>`), so MObjs with different TEV no longer share a material
  (93 materials over the disc merged differing descs: D1_labo_1F, M4_out, the caves, roselia ...); models
  without an active TEV keep their keys and materials. Over the disc: 1,183 active descs on base maps, 5
  on environment maps, 123 on third TObjs (not drawn); 81 models with KONST / TEV tracks (5,283 tracks:
  12-14 x 1,532, 15 x 83, 16-18 x ~180, 19 x 18, 20-24 x 6).
* **The interface for GRAPHICS** (models/TevColor): `TC.get(part)` -> the part's live record { layer,
  color, alpha (stage bits), cop, aop, cbias, abias, cscale, ascale, cclamp, aclamp, cin = { a, b, c, d },
  ain, konst / tev0 / tev1 = { r, g, b, a } 0..1 (animated), serial (bumps on every change) };
  `TC.term(part)` -> { A, B, D (rgb), C or cTexel (1 texel colour, 2 texel alpha), sub, scale, bias,
  clamp, serial, layer } for `out = D + lerp(A, B, C)` (cached until serial changes), nil without an
  active colour stage. Argument codes: 0x80 KONST rgb, 0x81-0x84 KONST r/g/b/a splat, 0x85 TEV0 rgb, 0x86
  TEV0 a, 0x87 TEV1 rgb, 0x88 TEV1 a; below 0x80 GX_CC (8 TEXC, 9 TEXA, 12 ONE, 13 HALF, 15 ZERO). Every
  active desc on the disc reduces to A = TEV0, B = KONST, C = texel colour (one: C = ONE), D = 0, ADD,
  scale 1: the texel colour becomes lerp(tev0, konst, texel) before the TObj's colour map. MatAnim plays
  tracks 12-23 into the record and restores the .ctev values when no clip animates the part.
* **Verified on the lab / garage** (scratch models4 tevlab4.lua, the app run): D1_garage_1F material 5
  (KONST 255 at rest, tev0 black) flickers 0 / 255 / 0 / 201 / 178 over its 300-frame clip; D1_labo_1F
  set 3 (one clip, 299 frames) pulses materials 29 / 35 / 41 / 42 (e.g. 35: 229 -> 162 -> 137 -> 214),
  set 4 (3 clips of 19-20 frames) ramps material 46 75 -> 255 -> 92.
* **The room loader** ("floorReadMapPostFunc" 0x80114AE0, the map row of the floor reader table at
  0x8036C2B8; assert names in the table at 0x8035B868: floorOpenObject 0x80113D58, floorInitMap
  0x801134E4, _floorInitCharacters 0x80113248): each scene_data model set is registered under (floor |
  0x1000 | k) (lights 0x1600 | k, camera 0x1800, fog 0x1A00); floorInitMap then opens every set
  (floorOpenObject: the model object 0x800E4D18 / 0x800E51A4 - a set with AnimJoints gets flag 0x4, clip 0,
  rate 0.5, loop mode 1 (0x800ECB74: the AObjs' 0x20000000 bit), MatAnimJoints flag 0x8, material clip 0,
  0.5, loop - shown, joint clip 0 at 0.5 played (0x800ECCA8 / 0x800EC9DC / 0x800EC990), material clip 0 at
  0.5 played (0x800EC35C / 0x800EC308 / 0x800EC1E4)). So EVERY set loops its first clip, multi-clip sets
  included (the PC's 7, the tower's 4). Then for floors 3, 11-14, 21, 36-38, 114, 117, 123, 202, 208, 222
  (the switch at 0x801135C8 on the floor id 0x800FF56C: Phenac, its gym / stadium / water colosseum, the
  Pyrite guild 2, Agate and its caves, the tower, the battle floors M1_out_bf / M3_out_bf /
  D4_tower_1F_1_bf) the material layer of every animated set leaves the joints (0x800EC188(obj, 0)) and
  runs at 0.35 a tick (sda2 -0x670C). Light sets with clips: clip 0 at 0.5. Battle stages are floors, so
  their big sets move in battle too (models/StageAnim). Not read: how the doors and other small sets are
  kept from looping (their own natives take them over).
* **Field characters' eyes**: every motion call of the character code (0x8018B368, 0x8018B76C, 0x8018E1C4,
  0x8018F08C, 0x80181478, 0x801821B8, 0x80185B90) sets material clip k = joint clip k at the same start
  frame, rate 0.5 and loop flag; no timer or HSD_Randf (0x801ADC7C, callers 0x800E0BA0 / 0x800E0BE4) caller
  in that code picks a material clip. The field characters have NO blink driver: their eyes are the
  motion's material clip (round 2's reconstruction off: MatAnim.PEOPLE_BLINK).
* **The billboard maker** (the JObj model-view set-up 0x80197B6C: mv = view x jobj.mtx, then by flags &
  0xE00: 0x200 0x80198038, 0x400 0x80198B20, 0x600 0x801985E0, 0x800 0x80197C70; 0x2000 alone is no
  billboard). f = (0, 0, 1) in view space, or with PBILLBOARD (0x2000) -normalize(the joint's view
  position). BILLBOARD: y0 = normalize(mv col 1), x = y0 x f, y = f x x, z = f, each column times the
  mv column's length (sx / |x|, sy / |y|): the joint keeps its on-screen roll (round 2 drew it fully
  screen-aligned). VBILLBOARD: col 1 kept as is, x = y0 x f, z = x x y0; |x| ~ 0 keeps mv. H (keep x)
  read in outline, R (0x80197C70, MTXRotRad 0x800A3334) not read in detail.
* **Blaziken** (pkx_bursyamo, rare_bursyamo): one envelope owner (joint 101, 26 envelope PObjs) whose
  holder path is itself + the SKELETON joint 15; no clip has tracks on 101 and 15's tracks hold its rest
  rotation, so M(owner) is constant and the Skin39 bake is exact - no .cenv is needed (not a fault).

### Menu fonts, the coupon icon, the bag's tabs (start.dol, menu archives) - read (round 17)

`src/colosseum/Ui17Import.lua`, `field/FieldPda17.lua`, `field/FieldBag17.lua`.

* MENU FONTS: each menu archive's type-0x0C file is a font of common_rel's
  layout (one id, 22 px cell) holding the glyphs its texts need beyond
  ASCII: kanji, and symbols the Latin fonts lack (pda_menu: U+2605, the
  ring, the ellipsis). The port appends their U+2000..U+2FFF glyphs to the
  common fonts that lack them.
* THE CARD'S COUPON ICON: window 0x97 element 0x6E1, drawn by the shared
  callback 0x800499BC: four u16 sprite ids at r2 - 0x7930, a u32 threshold
  table at 0x802E61D8 (count at r13 - 0x7F30); the count's rank (highest
  threshold not above it; 0 below the first) picks the sprite, drawn into
  the element's box. The rank-0 row names a run-time texture id (0x10002);
  its rectangle sits on the other three's atlas.
* THE BAG'S TAB TABLE (0x80266918): six 0x4C-byte rows: +0x00 u8 x 3 the
  colour, +0x04 i32 the pocket (-1: not drawn), +0x08 u32 ?, +0x0C u32 the
  tab element, +0x10 u32 the chosen-tab element, +0x14 / +0x18 u32 the
  list's callbacks, +0x1C u32 a sort key, +0x20 u32 the pocket name's
  message, +0x24 / +0x2C pointers to the pocket's item-action lists (12-byte
  entries: u32 message, u32 handler, u32 flags) with their counts at +0x28 /
  +0x30. Callbacks: 0x80017790 tints a tab, 0x80017990 shows only the
  current row's chosen tab, 0x80016348 centres the name (sliding between
  tabs), 0x800178EC / 0x80017914 / 0x80017868 show the money box only in
  mode 3 (the mart's SELL); the cursor bar's y is 149 + 31 k (0x800166BC).
* THE P*DA's ENTRIES: their callback (0x8004A7A8) sets only their alpha;
  0x8004A47C writes only their y. No x change was found (the reference sits
  18 units left of the rows' x).

### The mart and the PC (start.dol natives 26 / 24) - read (round 17)

`field/FieldShop17.lua`.

* pocket_menu's script runs native 82 (the menu kind) then 16 / 20 / 26;
  pcbox_menu's waits (157, 0.6 s) then runs native 24.
* Native 26 (0x8002D5D4): window 0x62 (three text rows at 100,60 + 30k with
  a pointer sprite of texture id 0x31A), 0x60 (the list: the bag's panel /
  bar / description pieces, a money box 20,102 235 x 77 with two text boxes
  and four coupon-rank sprites for the coupon exchange, the title box with
  the money's text), 0x61 (quantity: two 13 x 22 digit boxes, up / down
  marks, a 132 x 19 total box), 0x83 (the coupon exchange's four rows),
  0x59 for SELL, 0x107 shared.
* Native 24 (0x8003842C): 0x18 (a full-screen element whose callback
  0x80037300 draws a GX vertex-colour gradient), 0x1E / 0x1F (364 x 364
  pictures of texture id 0x31A), 0x1A (the top bar + title box), 0x1B (the
  bottom bar), 0x19 (the help line), 0x20-0x23 (pictures), 0x1D (four
  247 x 35 buttons + a highlight piece), then 0x24 (the item storage's
  four) and 0x25 (the item box: the bag's list panel, description box,
  title boxes); 0x8003A520 closes 0x19 / 0x1B for the box. The scene's
  model is pcbox_menu's savor (a type-4 DAT, one clip): the PC machine.

### Native 172 (start.dol 0x8018BDF4) - read (round 17)

* (scope, id, vector&): the character (+0x28 scope, +0x2C id in the
  field's list; by id alone with a warning) -> 0x8018FC98 copies its
  model's position (+0x18) into the vector variable. The script passes the
  variable by reference: it pushes the index and reads it with op 0x0F type
  0x20 (a global vector). 49 such references on the disc, all native
  arguments (172, 129 / 130, 165 / 166, 117 / 118, 2).

### Shadow rules, trainer POKeMON stats (start.dol, common_rel) - read (round 20)

`src/colosseum/Battle20Import.lua`, `battle/Battle20.lua`, `field/Field20.lua`.

* TRAINER POKeMON rows (0x50, r13 - 0x790C): +0x12 u16 the held item, +0x1C
  six u8 IVs in the order HP, Atk, Def, SpA, SpD, Spe (0xFF on Shadow and
  template rows), +0x22 six u16 EVs in the same order (order matched by
  shape: the low IV / zero EV of physical attackers falls on the 4th
  column; 0xFFFF on template rows). Early story trainers carry IV 0 / EV 0.
* THE SHADOW TABLE (r13 - 0x78B4, 0x38): +0x00 u8 the catch rate (read by
  the ball code at 0x80213FD4 for a Shadow target; the species row's field
  0x12 otherwise; the balls' factors x10 follow in a jump table; the whole
  throw is 0x80213E94: ball index = the item's +0x1E, the jump table at
  0x80399FF4 (13 entries), odds = floor(floor(rate * factor / 10) *
  (3 max - 2 hp) / (3 max)), status 7 / 8 x2, 3-6 x15/10, >= 255 caught,
  else b = 0xFFFF0 / isqrt(isqrt(0xFF0000 / odds)) with integer
  truncation, four 16-bit draws (0x800E0C54) under b; battle kind 0x11 or
  ball 1 catch at once: `battle/Catch39.lua`; the situational factors
  by the ball's own index (`battle/Catch40.lua`): TIMER (10, 0x80214130)
  = byte(0x801F54A4(0, 0, 0x0C, 0) + 10), at most 40 - the getter's
  field 0x0C taken as the battle's turn counter (its writer not traced); NEST (8) max(10, 40 - level);
  NET (6) 30 on type 11 / 6 by 0x80207AE0), +0x04 /
  +0x06 u16 trainer ids, +0x08 u16 the HEART GAUGE in points (0x8011EF08
  copies it into the save's Shadow record +0x16; 0x8011FCA4 sets a new
  Shadow POKeMON's counter, field 0xC5, to points x 100), +0x0A u16 the id;
  round 19's "level" reading of +0x08 was wrong. +0x30 / +0x34 u32 ids.
* THE HEART TABLES (common_rel): r13 - 0x79B4 six s8 = the change per
  ACTION in points (0x8011F910): 0 sent into a battle (once per battle,
  0x8022E6F0 with the party member's field 0xD1 as the done flag), 1 256
  steps in the party and 3 256 steps in the Day Care (0x801ED3B8, once per
  step, per-Shadow step counters), 2 called out of Hyper Mode (the CALL
  handler 0x80212D6C), 4 an item (scaled by the item's value), 5 a share of
  the gauge (x -1 x cur/100). Each is multiplied by a PAIR (r13 - 0x79C4:
  u8 numerator, u8 denominator) picked by the NATURE row (r13 - 0x79BC,
  0x28 bytes, Gen 3 order): +0x00..0x04 the pair index per action 0..4.
  The counter never goes below 0.
* HEART LEVEL (0x8011F77C): p = 100 x (counter / 100) / points: 0 at
  >= 100, 1 >= 80, 2 >= 60, 3 >= 40, 4 >= 20, 5 > 0, 6 at 0. The HP box's
  heart fill (sprite 427, 0x80012758) is counter / max of the element's
  width, at least 1 px while above 0.
* SHADOW MOVES (0x8011F260): for a Shadow POKeMON slot 1 shows move 356
  (SHADOW RUSH) and slots 2 / 3 / 4 show move 357 ("????") until heart level
  2 / 4 / 5; otherwise the real move of that slot. Move rows 356 / 357 sit
  in the move table after the run ColosseumBattleData reads (356 carries a
  Gen 3 recoil effect number and type byte 0).
* HYPER MODE: entering (0x8022EDEC): the player's Shadow POKeMON, not
  asleep, not already in it, using SHADOW RUSH, enters when rand % 100 <
  the nature row's byte +0x18 + heart level (0x8011F6D8), status 0x3E,
  line 30491. Each turn in Hyper Mode (0x8022A6C8) an order that is not
  SHADOW RUSH becomes one of eight outcomes chosen by rand % 100 against the
  nature row's bytes +0x0B..+0x12 cumulated, in this order: lines 30476
  (selfishly used a move), 30477, 30478, 30479 (attacked itself), 30480,
  30481 / 30482 (its item), 30483 (returned to its BALL), 30484. The CALL
  handler clears statuses 8 (sleep) / 0x17 and 0x3E and applies action 2.
  Nature bytes +0x05..+0x09 (always summing to 5) and +0x1F..+0x25: **not
  read**.
* .pkx MOTION ROWS of the trainers' battle models: rows 0-10 like the
  POKeMON's; row 1 carries three timing words (a release mark): taken as
  the throw (**unverified**).
* THE BATTLE CAMERA: fight_common holds one camera DAT (`cam_party_a_1`,
  type 0x18); no battle camera path was found in the battle archives or
  the imported event cameras: **not found** (the code is not read).

### Battle HUD, faces, learnsets, Shadow POKeMON (start.dol, common_rel, poke_face) - read (round 19)

`src/colosseum/Battle19Import.lua`, `battle/Battle19.lua`.

* THE HP BOXES (windows 0x45-0x4A, 19 elements each, two mirrored layouts
  in the same order): two element callbacks switch on the element id.
  0x80012858 only shows / hides; 0x80011EA4 shows / hides the same way and
  draws. Their data is a per-box block filled by 0x8011FDC8 from the
  POKeMON: +0x00 the name, +0x16 u8 the foe flag, +0x17 u8 level, +0x18
  u16 max HP, +0x1A u16 HP, +0x1C / +0x20 EXP to the next level / EXP into
  it (u32) - or, for a Shadow POKeMON, two floats (the heart gauge), +0x24
  u16 the status SPRITE (conditions 3 / 4 -> 0x3A, 5 -> 0x3B, 6 -> 0x3C,
  7 -> 0x3D, 8 -> 0x3E, else 0), +0x26 u16 the face id, +0x28 u8 gender
  (0 / 1 -> glyph ids 0xD67 / 0xD68, else none), +0x29 u8 the Shadow
  state (0 none, 1 Shadow, 2 Hyper Mode: condition 0x3E), +0x2A u16 kept.
  A second block holds the HP / EXP animation (+0x00 the old HP, +0x02 the
  length, +0x04 the time).
* Visibility: the plain body / frame (sprites 63 / 64) when +0x29 = 0, the
  purple ones (11 / 10) otherwise; the EXP strip (426 + fill 428) when
  +0x29 = 0, the heart strip (67, fill 427 under the segments 16) when not;
  both strips hidden when +0x16 = 1; the HP numbers hidden for the foe (a
  battle-mode check, 0x801F54A4). Elements 0x538 / 0x539 / 0x540 / 0x541
  (sprites 421 / 65, alpha 204) have no callback: **not read** what shows
  them.
* Drawing: the HP bar sprite 433 (HP > 50 % of max), 432 (> 20 %), 429,
  width (hp * w + max - 1) / max; while the HP animates the old width is
  drawn first in RGB 0x008000 / 0x646400 / 0x800000 (by the old value's
  band) and the shown HP runs old -> new; the numbers: HP right-aligned at
  x 24, a "/" at 32, max right-aligned at the element's width; the level
  right-aligned; the face (0x8010B9E8) into the 42 x 42 element (clipped to
  42 x 42 of the texture). Floats used: 0 / 20 / 50 / 100 / 1200.
* Sprite rows 17 and 63 name texture 0x00EE (common's menu003) but their
  rectangles are menu_009's left cap / menu001's plain HP body (the atlases'
  shapes: 63 is 11's size and place one row up). How the game resolves them
  in battle: **not read**. Sprite 10's texture word is 0 (menu001's purple
  frame).
* FACES: species row +0x10C + 8 * variant (0 normal, 1 shiny), u16 at +2 =
  the face id; the FACE TABLE (common_rel, r13 - 0x79AC, 8-byte rows by face
  id; +0x04 u32 resource = file id << 16 | 0x12 << 8; 830 rows) -> a
  poke_face GS texture (418 files: 42 x 84 / 84 x 84).
* LEVEL-UP MOVES: species row +0xBA, up to 20 x (u8 level, u8 0, u16 move),
  ended by level 0 (checked on two species against the Gen 3 lists).
* SHADOW POKeMON: trainer POKeMON row +0x03 u8 = Shadow id (108 rows on the
  USA disc). SHADOW TABLE (common_rel, r13 - 0x78B4, 0x38-byte rows by
  Shadow id, row 0 blank, 97 rows, 48 used): +0x00 u8 (read as the catch
  rate: **unverified**), +0x02 u16 species, +0x08 u16 a level, +0x0A u16
  the id, +0x34 u32 **unknown** (the heart gauge?). Found by its species
  column matching the Shadow ids' species at a 0x38 stride.
* TRAINER LINES: the trainer row's three text ids (+0x24 / +0x28 / +0x2C)
  are the line before the battle, the trainer's win line and the trainer's
  loss line (checked on Colosseum-challenge trainers; story trainers have
  only the third); the ids live in fight_common's fight or tool_fight
  table. Their name variable is code 0x59.

### Battles (common_rel, start.dol, fight_common, .pkx) - read (round 18)

`src/colosseum/BattleImport.lua`, `battle/*`, `field/FieldBattle18.lua`.

* BATTLES (native 102's table, r13 - 0x78CC; 0x38-byte rows): +0x00 u8
  kind (values 0-17 seen), +0x01 u8 the BATTLE STYLE index (round 23:
  "Battle styles"), +0x02 u8 native 102's whiteout switch (round 22; round
  18 read it as the style),
  +0x05 u8 the BATTLE FIELD, +0x08 u32 a name id, +0x0C u32 kept raw,
  +0x13 u8 (0-10) **unknown**, +0x18 + 8k (k = 0..3) u16 a side's trainer
  and +0x1C + 8k u32 its controller (1 = the player).
* BATTLE FIELDS (r13 - 0x78D4; 0x18-byte rows, 50): +0x00 u8 **unknown**
  (0-8), +0x02 u16 the SCENE id, +0x04 u32 the field's name id, +0x08 /
  +0x0C / +0x10 u32 more ids (camera / intro scenes on the colosseum rows:
  **unverified**), +0x14 u32 **unknown**. The scene table (r13 - 0x7864,
  +0x04 the archive id, +0x0C the scene id) gives the stage archive:
  scenes 0xC8-0xE4 are the `<room>_bf` archives (a stage DAT, a small REL
  without placement tables, a `fight_common_scd` script).
* TRAINERS (r13 - 0x78FC, 0x34-byte rows): +0x13 u8 the battle MODEL, one
  based (0 = none) into start.dol's TRAINER MODEL TABLE: 12-byte rows
  (u32 archive id, u32 file = id << 16 | 0x1E << 8, u32 a name id) ending
  where the species -> model table starts (0x8037084C, 75 rows on the USA
  disc; row 0 = the player's ken_a1); +0x24 / +0x28 / +0x2C text ids
  (tool_fight's lines: **unverified** which is which).
* THE TYPE CHART (start.dol, 18 rows of 0x2C bytes, in the Gen 3 type
  order): +0x00 u8 the category (1 physical, 2 special, 0 the "?" type),
  +0x02 u16 **unknown**, +0x04 u32 the type's name id, +0x08 18 u16
  effectiveness codes by defending type: 0x3F, 0x41, 0x42, 0x43 (read as
  x1, x2, x0.5, x0 by matching Normal's row: Rock 0x42, Ghost 0x43, Steel
  0x42). Found by its shape (18 rows whose codes are all in that set).
* MOVE EFFECTS: the move rows' +0x1B byte is Gen 3's effect number (Growl
  18, Swords Dance 50, Thunderbolt 6, Ember 4, Thunder Wave 67, Confusion
  76, Quick Attack 103, Reflect 65, Return 121, Earthquake 147); +0x03
  target: 0 one chosen, 4 both foes, 5 the user / its side, 6 every other
  POKeMON (1 / 3 / 7 **unverified**).
* THE BATTLE LINES (fight_common: "fight" 30001.., "tool_fight" 16195..
  trainers' lines; MsgTable): variables are control codes (meanings
  **reconstructed** from use): 0x0F the acting POKeMON, 0x10 / 0x12 / 0x1E
  the one acted on, 0x13 the player's POKeMON choosing, 0x14 / 0x15 and
  0x16 / 0x17 the two sent out per side, 0x0D / 0x0E / 0x41 string buffers
  (the stat name and the "how much" / "rose or fell" words are lines of
  their own), 0x22 / 0x23 /
  0x25 / 0x27 trainer names, 0x28 / 0x29 a move, 0x2F a number.
* WINDOWS (start.dol's window table): 0x4B the command window (four
  entries: common 316 / 317 / 318 / 320; a callback element at
  62,332 for the prompt), 0x4C the moves (four callback names, PP and type
  boxes), 0x45-0x4A the HP boxes (two mirrored layouts at four places +
  two), 0x4D-0x4F POKeMON / move lists (texts 325-334), 0x50 a callback
  line 535 x 64. Their art is common's menu003 / menu_009 and
  fight_common's menu001.
* .pkx MOTION ROWS: 0xD0 bytes; +0x00 u32 a kind (2 loops, 3 holds, 4 one
  shot, 5 two parts: **reconstructed**), +0x04 u32 the part count, +0x10..
  timing words (half frames: the hit marks and the end), +0x8C + 8p (u32
  kind, u32 the DAT animation) per part. Rows 8 / 9 / 10: row 9 plays row
  8's animation then row 10's - read as hit / hit + faint / faint.

### Battle data (common_rel, start.dol) - partly read (round 11)

`src/colosseum/ColosseumBattleData.lua`.

* MOVES: 0x38-byte rows by move number: +0x00 u8 priority (signed), +0x01
  PP, +0x02 type (Gen 3 order), +0x03 target, +0x04 accuracy, +0x05 effect
  chance, +0x06 contact, +0x17 u8 power, +0x1B u8 effect (Gen 3 numbers),
  +0x1C u16 the row's number, +0x20 u32 name id, +0x2C u32 a second text
  id (description: **unverified**); the rest **unknown**. Found as the run
  of name ids counting up at 0x38 whose rows carry their own number (a
  second such run exists).
* GIFTS: native 217 (k) switches to six functions; each calls the
  starters' constructor (species, level), up to four move setters and a
  field setter (field 0x99: 220 on gifts 1-2, 70 on 3-6; field 0x79 on
  gifts 1-2 a 16-bit number: **unverified** meanings). Gifts 1 / 2 are the
  new game's two POKeMON.
* TRAINERS: 0x34-byte rows (one row per battle: FOLLY three times). Round
  11 placed the name id at +0x10 from a shape search started 8 bytes into
  the rows; from the table's own start (round 12, "common_rel's tables by
  the DOL's globals") it is +0x08, with the first POKeMON row at +0x04.
* Character rows (room REL): +0x10 is the BEHAVIOUR function (0x0100xxxx),
  a loop the game runs per character; trainers' loops call the sight
  check (169).

### Fonts (common_rel) - read (round 9)

Five bitmap fonts, found by shape (`UiAssets.findFonts`): a 0x18-byte
header (u16 font id, u8 cell width, u8 cell height, u32 the glyph data's
size, u16 the glyph count, ...), then 8-byte glyph rows sorted by code
(u16 UTF-16 code, u8 width = the advance, u8 height = the cell's, u8 the
ink's top row, u8 0, u16 the glyph's offset into the data), then 4-bit
coverage bitmaps (rows of ceil(width / 2) bytes, high nibble first) that
START at the ink's top row (drawn that many rows down). On the USA disc:
ids 0 (22 px), 1 and 3 (18 px), 2 and 4 (13 px), ~400 glyphs each (ASCII,
accented Latin, the POKe-dollar sign at '$', symbols); a 59-glyph id-0 block
and a blank id-1 block also match the shape (the blank one is skipped).
The same blocks are in the DOL.

### The new game's party (DOL code) - read (round 9)

`src/colosseum/ColosseumParty.lua`. Not a table: two functions each build
one POKeMON - a constructor call with the species in r4 and the level in
r5 (`li r4,S; li r5,L; bl`), then four calls that set the moves (`addi
r3,r1,x; li r4,slot; li r5,move; bl`, slots 0-3), then calls with other
fields (**unread**: likely the ball, the OT data, IVs / nature). Found by
that code shape; on the USA disc exactly two matches. Scripted gifts
(native 217) do NOT use this shape: their table is still not found.

### The species table (common_rel) - partly read (round 9, 15)

Round 15 (from the row's start = the name column - 0x18): +0x00 u8 growth
rate (Gen 3 order), +0x01 catch rate, +0x02 gender ratio, +0x07 base EXP,
+0x09 base friendship, +0x30 / +0x31 u8 the types, +0x32 / +0x33 u8 the
abilities (checked on five species). The TYPE TABLE (start.dol
0x8035B500, 0x2C-byte rows by type: +0x04 u32 the name id, then 18 u16
matchup codes), the ABILITY TABLE (start.dol 0x8035F5E4, 0x0C-byte rows by
ability: u32 name id, u32 description id), the NATURE TABLE (common_rel
behind the DOL global 0x80478E64, 0x28-byte rows: +0x14 u32 the name id).


0x11C-byte rows by species index (index 0 blank). A u32 column is the
species' NAME id in the common text (one up per row: the longest such run
with rows of 0x100 bytes or more - it breaks at the unused indices after
the second generation's); the six BASE STATS are u16 at +0x6C from that
column (HP, ATTACK, DEFENSE, SP. ATK, SP. DEF, SPEED: checked on two
species against their known stats). The other columns (types, abilities,
growth, the level-up / TM lists seen as u16 runs after the stats) are
**unknown**. The move table: 0x38-byte rows, a name-id column (seen, not
decoded).

### REL modules - seen

Standard GameCube REL headers (module id, section table, relocations,
version 3). `common_rel` holds the game's main data tables (species,
moves, items, trainers, shadow Pokemon, ...). Round 12: its prolog's
stores map 44 tables to DOL globals (above); the ones the port reads are
found that way, read from the disc, never copied.

### Sound - effects read (round 14), songs read (round 15)

MusyX (Factor 5). Per bank (music, music atmos, effects, battle effects,
motion, two cry banks): `<bank>_pool`, `<bank>_proj`, `<bank>_sdir` (type
0x00, common.fsys) + `sound/<bank>.samp` on the disc. Music sequences:
type 0x08 entries (bgm_archive). `src/colosseum/MusyX.lua` reads them.

* **The game's sound table** (common_rel, the DOL global r13 - 0x7874; the
  sound call 0x80166A28 -> 0x80166AB8 indexes it by the game's sound id,
  12-byte rows): +0x00 flags (0x80 = an effect, started with the MusyX
  effect call; 0 = a song row), +0x01 the MusyX group id (the bank: the
  proj's group id), +0x02 / +0x03 two bytes **unread**, +0x04 u16 the
  effect id (effect rows) or the song id (song rows), +0x08 a run-time
  pointer. The menus' ids (0x23-0x28, 0x448) are effect rows of the effect
  bank's group.
* **sdir** (read): 32-byte rows until an id of 0xFFFF: +0x00 u16 sample id,
  +0x04 u32 the offset into the `.samp`, +0x0C u8 the root note, +0x0E u16
  the sample rate, +0x10 u32 (low 24 bits) the sample count (top 8: the
  format, 0 = DSP-ADPCM in every bank), +0x14 / +0x18 u32 loop start /
  length (samples), +0x1C u32 the offset of the ADPCM record in the sdir:
  u16 bytes per frame, u8 predictor/scale, u8 loop predictor/scale, s16
  history 2, s16 history 1, 16 s16 coefficients.
* **samp** (read): DSP-ADPCM, 8-byte frames: a header byte (predictor index
  << 4 | scale exponent) and 14 signed nibbles; a sample = (nibble <<
  exponent << 11 + 1024 + c1 h1 + c2 h2) >> 11, clamped to 16 bits.
* **proj** (read for effects): groups until 0xFFFFFFFF: u32 the group's end,
  u16 id, u16 type (0 songs, 1 effects), eight u32 offsets in the group
  (macro ids, sample ids, tables, keymaps, layers, the page / effect table,
  drum pages, MIDI setups). An effect group's table: u16 count, 2 pad,
  10-byte rows (u16 effect id, u16 macro id, u8 priority, u8 max voices,
  u8 velocity, u8 pan, u8 key, pad). The song group's MIDI setups: 84-byte
  rows (u16 song id, pad, 16 x 5 bytes per channel).
* **pool** (macros read): u32 offsets of macros, tables, keymaps, layers. A
  macro: u32 size, u16 id, 2 pad, 8-byte commands; a command is two
  big-endian words whose bytes are read low byte first (the op is the
  first). Read: 0x00 end, 0x01 stop, 0x05 loop (key off, random, sample
  end, u16 step, u16 times; 0xFFFF endless), 0x06 goto, 0x07 wait ms / 0x04
  wait ticks (key off, random, sample end, absolute, ms switch, u16;
  0xFFFF = forever), 0x08 play macro (s8 add note, u16 macro, u16 step),
  0x0D scale volume, 0x0E panning, 0x0F envelope / 0x14 fade in (s8 scale,
  s8 add, u16 curve table, ms switch, u16 time), 0x10 start sample (u16
  sample, mode, u32 offset), 0x11 stop sample, 0x17 random note (low,
  detune, high), 0x18 add note, 0x19 set note (key, s8 detune), 0x28 trap
  event, 0x40 volume select (controller, s16 scale %). Seen, **not
  rendered**: 0x0C ADSR table, 0x15 surround, 0x1C vibrato, 0x1D pitch
  sweep, 0x2A message, 0x30 / 0x31 age counters, 0x38, 0x46 / 0x47
  reverb / surround selects. Every effect bank's objects are macros (no
  keymaps / layers).
* **The song call** (start.dol 0x80165A44; native 104 -> it with the music
  slot, native 105 with the ambient slot): a song row (flags without 0x40)
  has **+0x03 an index into the BGM FILE TABLE** (common_rel behind the DOL
  global r13 - 0x79EC = 0x80478E34, its count behind r13 - 0x79F0): 8-byte
  rows, u32 the bgm_archive file id (archive entry id << 16 | 0x08 << 8; 0 =
  an empty row), u32 a name offset. +0x04 is the MusyX song id = the song
  group's MIDI setup. Rows with flags 0xC0 are effects started in the music's
  place. 105's path keeps the id it started in r13 - 0x5778 (153 stops that
  one); native 106 (id, ms) stops an id; 109 (volume, ms) is the music's
  volume. Native 104's arguments: (sound id, fade-in ms, volume 0..127 /
  255).
* **songs** (read, round 15): header u32 track table, region table, channel
  map, tempo table (0 = none), u32 the first tempo in BPM, u32 (**not
  read**). Track table: 64 u32 offsets (0 = no track); a track's rows are
  12 bytes (u32 start tick, u8, u8, u16, s16 region: -1 ends, -2 loops back
  to the row index in the s16 after it); a jingle's end row may carry tick
  0 (the track ends with its region). Region table: u32 offsets until the
  first region's offset. A region: u32 8, u32 pitch-wheel stream offset,
  u32 mod-wheel stream offset (from the region, 0 = none), then events: u16
  delta ticks + two bytes both with the high bit = a controller (value,
  number), only the first with it = a program change (program, 0), neither
  = a note (key, velocity, u16 length); a 0x0000 event only adds its delta;
  0xFFFF ends. Wheel streams: (delta, change) pairs; a high-bit first byte
  takes the next byte too (0x80 0x00 ends; 0x7FFF continues the delta); a
  change's 0x40 bit is its sign; the wheel is the running sum (pitch / 8191,
  mod / 127). Channel map: 64 bytes, track -> MIDI channel; channel 9 uses
  the drum pages. Tempo table: (u32 tick, u32 BPM) until tick 0xFFFFFFFF.
  384 ticks per beat. Controllers used: 7, 10, 11, 64, 91, and 20 / 22 /
  23 / 24 (read by the ADSR-from-controllers macro command).
* **the song group** (proj type 0): +0x1C normal pages, +0x20 drum pages
  (6-byte rows: u16 object, u8 priority, u8 max voices, u8 program, pad;
  0xFFFF ends), +0x24 the MIDI setups (84-byte rows: u16 song id, pad, 16 x
  {program, volume, pan, reverb, chorus}). Objects: 0x8000+ a layer, 0x4000+
  a keymap, else a macro. Pool: tables (ADSR, 8 bytes, u16 LITTLE-endian:
  attack ms, decay ms (0x8000 none), sustain (0x1000 = full), release ms),
  keymaps (128 x 8 bytes: u16 macro, s8 transpose, s8 pan, s8 priority,
  pad), layers (u32 count, 12-byte rows: u16 object, u8 key low, u8 key
  high, s8 transpose, u8 volume, s8 priority, u8 span, u8 pan, pad). The
  music macros use (11 distinct sequences): 0x0C ADSR table, 0x16 ADSR from
  controllers (attack, decay, sustain, release controller numbers), 0x10
  start sample, 0x1C vibrato (note, cents, mod-wheel flag, ms flag, u16
  period), 0x07 waits (key off / sample end), 0x12 key off, 0x0F envelope,
  0x0D scale volume, 0x14 fade in, 0x18 / 0x19 notes, 0x59 key group, and
  0x30 / 0x31 / 0x38 (ageing, not rendered). **Not read**: the
  controller -> time curve of 0x16, the volume curves, the pitch wheel's
  range, reverb / chorus. (Round 16: read - see the next section.)

### Sound - the synth's laws (read in round 16, start.dol USA)

The MusyX runtime is linked into start.dol. Structure only (the tables
are read from the player's DOL at import, `MusyXLaw.lua`):

* **the macro dispatcher**: a 114-entry jump table (0x80368D00) indexed by
  the command byte (0x00-0x71); e.g. 0x0C -> 0x80153274, 0x0F ->
  0x80153AE0, 0x14 -> 0x80153C10, 0x16 -> 0x801534CC, 0x1C -> 0x80152F58,
  0x1D / 0x1E inline (0x80155F10 / 0x80155F78), 0x33 the pitch-wheel range.
* **command fields** (bytes b1..b7 after the op, as `MusyX.cmd` returns
  them): waits 0x04 / 0x07 = key off b1, random b2, sample end b3, absolute
  b4, ms switch b5 (0x07 always ms), u16 time b6 | b7 << 8; volume
  commands 0x0D / 0x0F / 0x14 = scale b1, add b2, u16 table b3 | b4 << 8
  (0xFFFF none), b5 the ms switch (0x0D: from the original velocity), u16
  time; target = current x scale / 128 + add (7-bit units), then looked up
  in the named pool table as a curve (any table: an ADSR table's bytes are
  read as a curve too); 0x0F ramps from the current volume, 0x14 from 0;
  0x1D / 0x1E = times b1, s16 amount b2 | b3 << 8, then a wait of the
  command's own time (b5 / b6-b7); 0x0C = table b1 | b2 << 8, DLS mode b3.
* **time**: ms are kept as ms << 8; ticks convert through the voice's
  tempo; the voice update gets the elapsed time in that unit.
* **voice volume** (the voice update 0x8014B788): u32 (0..127) << 16 at
  voice +0x154, x the studio / group volumes, x the volume input (voice
  +0x218: up to N entries {controller, mode, s32 scale}; the default set
  by 0x80161A9C = CC 7 then CC 11 multiplied in the bipolar form ((a -
  0x2000) x (b - 0x2000) >> 13) + 0x2000, mixed by 0x80161134; 14-bit
  controllers), / 16383; the reverb / chorus sends take the same volume x
  their own controller.
* **salCalcVolume** (0x8015D7D0): volume x 127 -> the volume table (129
  floats at 0x8036984C = (i / 127)^2; a voice flag picks the DLS table at
  +0x21C instead), linear between rows; pan / span (u32, 0x800000 = none)
  -> f = max(0, pan - 0x10000) / 0x3F0000 in 0..2 -> the pan table (4
  floats right after the DLS table: 0, -3 dB, 1, 1) at f (right) and 2 - f
  (left); gains x 32767 -> the DSP (hwSetVolume 0x80162A58).
* **ADSR** (hwSetADSR 0x801626AC, the DSP voice +0xA4 mode): mode 0 from
  a pool table (attack / decay / release ms, sustain x 8, 0x7FFF max);
  mode 2 from controllers (0x801534CC): the MIDI-to-time table (128 u32 ms
  at 0x80368A9C, last row 0) at each 7-bit controller, sustain = 193 -
  round(-40 log10(volume table at the sustain controller x 1023 / 1023))
  half-dB steps (the 1024-byte table at 0x8036944C). The envelope shapes
  the DSP plays are not read.
* **pitch**: semitones << 16; the pitch wheel = range x (wheel - 0x2000) x
  8, the range a per-channel byte reset to 2 (0x80160ED4); vibrato = a sine
  over a 4096-step phase of the period (voice +0x144 / +0x148); the sweeps
  (+0x1A0 / +0x1A4 offsets): a counter times << 16 falls by elapsed << 4
  (16 ms a step in ms units) - while it runs the offset grows by the
  converted amount x elapsed, then it snaps back to 0 and runs again.
* **the output rate** 32000 (0x80434C50 holds it next to the voice count).

### Video - seen

5 `.thp` files (Nintendo THP: motion-JPEG frames + audio). Decoding JPEG
frames in Lua is possible but slow; see PLAN.md.

### The TV screens (render to texture, not video) - read (tv round 1)

`src/colosseum/video/*` (TvImport, TvScreen, init.lua). The five THP files are the
boot logos (tpc: 75 frames + audio, gs_logo: 130), the attract demo (autodemo01:
2,700, no audio), the opening (openingdemo: 1,926 + stereo 32 kHz) and the ending
credits (staffroll: 5,250, no audio), all 640 x 480 at 29.97. **No TV plays a movie.**

* **The TV table** (a room REL placement table, 0x18-byte rows; RoomRel read it as
  six-float "markers" = zeros): +0x00 u16 width, +0x02 u16 height (256 x 256), +0x04
  u32 key, +0x08 the screen (file id << 16 | 0x10 << 8 | n = model set n of that
  scene DAT, the room's own), +0x0C the broadcast model (a type-0x04 character DAT:
  news set + presenter), +0x10 its clip (0-based), +0x14 its camera (a type-0x18
  camera DAT; CObj aspect 1.28 on the news cameras). 12 rooms carry one (Phenac /
  Pyrite / Agate houses, the Outskirt Stand: 16 rows; Pyrite building 4F: 3; The
  Under's hotel / square: 6; an Under house: 2).
* **start.dol**: the room load (0x801129CC -> 0x80117E58, room record +0x48 = count /
  table) starts the row with key 0; native 171 (k) = 0x80117AE4 stops the running
  row (textures restored 0x800E5550, buffer / model freed) and starts the row with
  key k (1; 0 = no such row, screen left blank; k = the running key returns k);
  room exit 0x80118070. A start: a w x h picture buffer (0x800EF5FC), the model
  (0x80113D34), its clip (0x800ECCA8) played (0x800EC990), the camera (0x800F9318),
  and every TObj of the screen set pointed at the buffer (0x800E563C -> 0x800DF028).
  Every frame 0x80113A0C -> 0x80117D14: viewport + scissor (0, 0, w-1, h-1), the
  broadcast camera, the model drawn (0x800E3760, 0x3010), the frame copied into
  the buffer (0x800D3410 / 0x800D3190), the field camera / viewport restored.
* Scripts calling native 171: Pyrite building 4F, The Under's hotel / square / a
  house (the Under broadcast's segments 0-5). The Outskirt Stand and the Phenac /
  Pyrite / Agate houses never call it directly: their TVs show row 0 from room load
  on until native 182 (below) picks a channel; the Stand's first-visit scene (main
  function, story flag 987 clear) flies its event camera (S1_shop_1F_news) onto
  the TV and calls native 182. The screen's original texture is an
  8 x 8 placeholder (the "green screen").
* **Native 182 = watching the news** (0x801C9F5C; its argument is not read): the
  Stand's first-visit scene calls it, and so does the COMMON script's function 19
  (a TV's press-A plane: a camera per floor id, the news jingle, native 182 -
  round 22's "world map arrival cameras" reading of function 19 was wrong). By
  story flags it picks a bulletin (five common-table messages in a row, or two
  "footage" pairs that switch the TV to keys 12 / 14 / 15 first), sets a "seen"
  flag, picks the channel (0x801CA358: native 171 with a key by the same flags),
  waits 3 s (sdata2) and shows the message with no speaker (0x80106698 kind 5),
  waiting for it to close. The rules are written out in `video/TvNews.lua`.
* **Native 100 (k, on)** (0x801CB148, `video/SceneRows.lua`): sets bit 31 of the
  current room's k-th character row's flag word (0-based REL row; 0x8011711C /
  0x80116E6C). The room's characters are made after the setup functions
  (0x80113248), each shown or hidden by that bit (0x80117054) through native 50's
  body (0x8018C1E8) - so setup functions use it to show rows the REL leaves hidden
  (the Outskirt Stand's Snagem truck before story flag 986; one bar row by 990).
  Not handled before tv round 1: the truck never appeared.

### Main executable (DOL) - seen

Battle logic, field logic, AI, script interpreter: code, not data. The port
reimplements behaviour (Gen 3 rules in `src/battle`), it does not run the
PowerPC code.

### Recoil, the dome doors, the gender column - read (round 41)

`battle/Recoil41.lua`, `field/Round41.lua`, `Round41Import.lua`.

* RECOIL (start.dol): the move-effect switch 0x802249B8 picks its case by
  the effect byte (jump table 0x8039A220, from byte 7); case 14 (25 %
  recoil, 0x80225928) tests the current move (0x80205184) against 0x164:
  SHADOW RUSH = 0x80122B50(user, 16) (the POKeMON's field 0x87 = max HP,
  divided, at least 1) + (0x800E0C54's 16-bit draw mod 3) - 1; otherwise
  the user record's field 0x2E (HP dealt) / 4; a 0 becomes 1; stored with
  the setter 0x8011BBD8 field 0x2D.
* THE COMMON SCRIPT's function 12 (Realgam's dome doors): parameters L1 =
  the target room id, L2 = its entry (0-based), L3 = this door's lift id,
  L4 = a per-door code; a branch per code plays the door models (natives
  151 / 197 / 157), then native 34 (0x01000007, 163, L1, L4, L2, L3) rides
  to the room, then natives 95 (123) / 144 / 33.
* SPECIES ROWS: the gender ratio is the byte after the catch rate (0 male,
  254 female, 255 genderless, else the Gen 3 threshold); counted from the
  name id that ColosseumParty.findSpecies anchors on, it sits at -0x16
  (the catch rate at -0x17, the growth rate at -0x18).
* `pokemonchange_menu.fsys` `poke_exchange_gpt` (type 0x14): a GPT1 bank
  at offset 0 (particle part + texture groups, as the bike effect's).

### Re-snags, come-near doors, the tower lift's natives - read (round 42)

`field/Round42.lua`, `field/SaveQueue42.lua`.

* RE-SNAGS (missed Shadow POKeMON): a Shadow id is carried by more than one
  trainer POKeMON row (the trainer POKeMON row's +0x03 = the Shadow id; 38
  of the 48 ids sit on two to four rows, each row in a different trainer
  and battle). The rooms choose the battle by the Shadow's SNAGGED flag
  (native 81 on flag 2126 + id - 1): not snagged -> the battle whose party
  holds the Shadow POKeMON, snagged -> its twin without it. Seen: a Realgam
  dome's trainer (D4_dome_7 room fn 5, D4_dome_8, D4_dome_11), the Snagem
  hideout's second building (S2_building_1F_2: one NPC spot shows the
  rematch trainers in turn, room fn 2 by flags; their talk functions branch
  on the snagged flag). The Under's lower entrance (M4_enter_B1) fills an
  array of battle ids in its setup (fn 2) that includes third battles with
  the legendary Shadow POKeMON (its use **not traced**). Ids
  39-44 (the tower's last trainers) sit on one row only: no second chance.
* COMMON FUNCTION 12 also has METHOD-2 (come near) rows: Realgam Tower's
  1F -> 2F lift and 2F's two doors. The function's per-code branch plays
  something only for those three codes (the tower lifts): native 151
  (0, 100 / 101, 0) twice (the player / partner pass through walls), native
  197 (handle, 158..160, start 129 / end 164-168, 0) twice (0x801C9B6C ->
  0x80116470 (.., 0, 100): a sound start / its length), native 157 (length /
  100 - 0.5) = WAIT seconds (0x801CA4F8: a loop on the frame timer). The
  dome doors' codes play nothing before native 34: no door model animation
  belongs to function 12 (the dome rooms' own door rows, method 2 "door",
  open the doors as elsewhere).
* THE FIELD SAVE ON A ROOM CHANGE (the port's, not the game's): FieldScripts'
  afterLoad saves through the shop (field state, field22, PC boxes, PC
  items, mail) - four or five love.filesystem.write calls.

### Save points, script variables, scene cameras - read (round 43)

`field/SaveRules43.lua`, `field/Round43.lua`.

* THE GAME'S SAVES: the PC's SAVE and script native 223 (only the Mt. Battle
  rest rooms D2_rest_1..9 and the D2 cloud / magma / valley rooms call it).
  No other script path saves.
* SCRIPT VARIABLES ARE NOT SAVED: a room script's globals (operand types
  without the 0x40 local bit; type 0x82 in the listings) belong to that
  room's script instance and start at 0 on every room load. Story state a
  room keeps in them lives only while Wes stays in the room. Example (no
  text): D4_dome_11's main loop (fn 4) reads global 0: 1 = set by the EIN
  talk (fn 5), 2 = after its follow-up, 3 = after native 170 (a line
  crossing) sent mail 2 with native 173 (2), 4 = after fn 6; the mail needs
  the 2 -> 3 step in the same visit.
* SCENE CAMERAS: natives 40 / 41 (position / angles), 140 / 141 (the same
  over a time), 36 (camera mode) and 42 / 46 (an event camera file / wait)
  move the view anywhere in the room, independently of Wes. Survey of the
  round-42 listings: 199 fixed / timed placements (40 / 140) and 18 event
  cameras (42) in room functions. M2_out's arrival scene (fn 6 -> fn 5 while
  flag 2475 is clear): event camera 0x00BC1900 from the Colosseum's bridge
  over the square to row 0 (CAIL, character 92) and row 13 (OFFICER
  JOHNSON, character 47, shown by native 50 in the scene), talk, row 13
  walks off and is hidden, flag 2475.
* CHARACTER PATHS (start.dol): native 72 (who, n) / 73 (who, x, y, z) /
  74 (who, mode) / 69 (who, f) build and start a path on the character's
  path object: 74 = 0x80183E5C clears the point index (+0x6A), resets the
  speed (+0x58) and sets +0x55 = 1 and the MODE +0x54 = 3 (argument != 0)
  or 2. The character update switches on +0x54 (0x80181938: 1 -> 0x801858C4,
  2 / 3 -> the path step 0x8018524C with r4 = 0 / 1, 4 -> 0x80184D80, 5 ->
  its own branch). In the path step, reaching the point count (+0x68) in
  mode 3 sets the index back to 0 (0x80185528): a LOOP; mode 2 ends. Native
  69 = 0x80184948 stores the speed float at +0x58 (scripts call it after
  74). Native 71 = 0x800F0308 is the script thread switch (one frame), not
  a movement. Behaviour functions (character row +0x10) that loop paths:
  M1_out rows 7 / 24, D2_out row 1, M1_houseA_1F row 1.
* Round 44, THE MOVE SPEED (0x80188214, called by the path step 0x801854A8,
  the single move 0x80185AF8 and 0x8012E76C with the path object's +0x58):
  s <= 0.4 -> v = s / 0.4 x walk / 2; s <= 1.0 -> walk / 2 + (s - 0.4) / 0.6
  x walk / 2; s > 1.0 -> walk + (s - 1) x (run - walk) (units per frame; x
  1.2 when the frame rate reads 50). The CLIP follows the distance moved
  (0x80181D48): n = v / walk up to walk, 1 + (v - walk) / (run - walk) up to
  run, 2.0 beyond; 0x80185B90 picks kind 1 (idle) below 0.4, 2 (walk) below
  1.5, else 3 (run), and stores it at the character's +0x90.
* colowalk1 (2026-12-24, `field/ColoWalk1.lua`, COLOWALK1=0 reverts): the step is position += dir x v x N with N =
  0x800D3088 = *(r13-0x5DA0)+0x54 = the VIs since the last game frame (2 at the field's 30 Hz) -> the speeds are PER VI
  (x 60 a second; XD's step is v x 30 x nVI / 60 -> XD was 2x in the port, Colosseum is not). Dolphin RAM (character
  objects 0x809E5220 + k x 0xDC: +0x34 walk, +0x38 run, +0x9C position) holds 9 / 31 and 13 / 18 for Wes: the clip
  length is the port's decoded frame count + 1 (MEASURED). The pad (0x8012E388): stick components clamped to +-56,
  s = |stick| / 28 capped at 2.0; the deadzone 10 is FITTED (tilts 22 / 43 -> 9.12 / 22.05 u/s). Wes 43.33 u/s full stick.
* Round 44, THE ROWS' OWN MOVEMENT (the room's character placement
  0x80113248, per REL row): the row's flag byte (+0x00) low 3 bits = a
  MOVEMENT TYPE: 2 -> 0x80183B44 (mode 4, radius +0x80 = 15.0, wait +0x88
  = 5.0, spread +0x8C = 3.0, speed 1.0): WANDER - wait the timer +0x84
  (seconds), walk to a point at a random bearing `radius` from home, wait
  5 + 3 r (r = rand + rand - 1, 0x800E0BA0); 3 -> 0x801839A0 (mode 5, wait
  5.0, spread 3.0): LOOK ROUND - turn to facing + pi + (pi / 2) r
  (0x80181A44), wait again. The timer starts at 0. Flag byte bit 5 calls
  0x80188F78; byte 1's bits 6-7 / 4-5 set or clear bits 0x10 / 0x20 / 0x40
  of the character's flag word +0x24 (0x8018C7C8 / 0x8018C69C; bit 0x20 is
  tested at 0x80189BAC) - **not decoded**; bit 5 = LOOK AT
  the player (0x80188FA0 (0, 100): +0x96 = 1, +0xC0 / +0xC4 the target).
* Round 44, THE PARTNER (start.dol): the player and the partner are slots
  of a 0x20-byte table at 0x80426BD0 (+0x04 u16 bit 0 = in use, +0x08 f32
  the follow distance, +0x0C mode (1 = follow), +0x10 the stuck timer);
  the table also holds the leader's TRAIL: 20 points of 12 bytes at +0x4C,
  head index +0x44, count +0x48 (written by the player's update 0x8012E7B8
  once the leader is 12.0 from the newest point, 0x8012EB30). Native 126 =
  0x8012F008 turns a slot's follow on / off (on: distance 12.0, a second
  follower 24.0, and 0x80188F78 = look at the player). The field native 31
  = 0x8012EBD4 runs the partner through 0x8012DE94: STEERING 0x8012D7F0
  (straight at the leader, stopping D short, when there is no trail point,
  the leader is no farther than the newest point, or within D; else toward
  the newest trail point, cut where the step meets the circle of radius D
  round the leader - 0x8012D39C), the MOVE 0x8012CA84 (facing + speed
  0x8018805C, the character mover 0x801887D8, as the stick's move), and the
  STUCK rule (100.0 or more from the leader: a 300-frame timer, then the
  newest trail point that passes 0x800E3C64, newest first).
* Round 51, THE CHARACTER FLAG WORD (+0x24) AND THE TALK (start.dol): the room placement 0x80113248 sets bits 4 | 8,
  then from the REL row's flag byte 1: bits 6-7 = 1 -> set 0x10, = 2 -> set 0x20 (0x80116F30); bits 4-5 = 0 ->
  clear 0x40, = 1 -> set 0x40 (0x80116F14); byte 0 bit 5 -> 0x80188F78 (look at the player). 0x8018C7C8 / 0x8018C69C
  = set / clear bits on (scope, id) (0x8018FBBC / 0x8018FBAC; natives 64 / 63). Native 54 = 0x80189990 (s, id,
  message): bit 0x20 -> the speaker's facing is saved once (+0x98 <- +0x40, +0x94 = 1), the facing target +0x40 =
  the bearing to the player (0x800F9318(0, 100)) kept in the current turn count (2 pi x trunc(+0x40 / 2 pi) +
  angle), +0x44 = 1.0, +0x22 = 1, and the native WAITS (0x800F0308 a frame) until +0x22 clears; else bit 0x10 ->
  +0x1C <- +0x18 once, 0x80188F78 (the head looks at the player), bit 2 set (old value at +0x95), wait for the head;
  neither -> no move. Then the speaker's talk sound (0x80132A38(0x59, row's or 0xFA3)) and the window
  (0x80106698). Native 55 = 0x80189490 (s, id): closes the window; if +0x94: 0x20 AND 0x40 -> turn back to +0x98;
  0x10 -> +0x18 <- +0x1C, bit 2 back from +0x95. The A-PRESS talk 0x8012C0B4 (player update 0x8012E7B8, pad bit
  0x100): the PLAYER turns to the talked-to character's position (0x80187D48 = native 164), the row's talk
  function runs (0x800F7434), then 0x80189490 on the character (the talk's end = native 55's rule).
* Round 51, LOOK-AT (head) natives: 65 = 0x80188F78 (s, id) -> 0x80188FA0 (s, id, 0, 100); 181 = 0x80188FA0 (s, id,
  s2, id2): +0x96 = 1, +0xC0 / +0xC4 = the target, the head joint (character table +0x09 via 0x8018F6F4 /
  0x8018F698) aimed with 0x800EE150 / 0x800EE2C8 (mode 3) / 0x800EE828; 66 = 0x80188CA0 (s, id, x, y, z): the point
  at +0xA8, +0x96 = 2; 67 = 0x80188AF4 (s, id): aim cleared (0x800EE288), +0x18 = 0, +0xB4 = 0, +0x96 = 0. Native
  126 = 0x8012F008 (slot, mode): the slot table 0x80426BD0 (slot ids 100 / 101 at sda2 -0x6670); leaving mode 1
  -> 0x80188AF4, entering mode 1 -> 0x80188F78 (a following partner looks at the player). Native 164 = 0x80187D48
  (s, id, x, y, z, rate): the body turns to face the point. 165 = 0x80187A60 (s, id, s2, id2, rate): the body turns
  to face the character. 177 = 0x8018A700 / 232 = 0x801C7730: walk up to a character (0x8018AACC).
* Round 51, CHARACTER TABLE +0x09 = the model's head joint (signed, -1 none), +0x1C..+0x28 = four floats (-75, 75,
  -30, 50 on most rows: the head's limits). MOVE ROW +0x0B = the King's Rock byte (0x8011C880).
* Round 52, NATIVES 63 / 64, CORRECTION: the native table's pointer for 63 is 0x8018C7C8 (finds (scope, id), then
  0x8018FBBC = OR the bits into +0x24 = SET) and for 64 0x8018C69C (0x8018FBAC = AND-NOT = CLEAR); round 51 above and
  round 8 had them the other way round. Bit 0x20 is the talk TURN bit; it never shows a row (only native 50 =
  0x8018C1E8 flips +0x21). The word's other bits read by code: 0x100 walls (0x8010F320), 0x200 floor, 0x400 the other
  characters (0x8010FDF8), 0x800, 0x2 (talk code 0x80189328 / 0x80189490 / 0x80189990, 0x8018ECEC), 0x8 (0x80184A90,
  0x80185B90), 0x1 (0x8018CD08); a new character's word is 0x700 (0x8018E1C4). Scripts: 64 (.., 0x20) before a scene
  talk (Pyrite's greeter keeps his body still while 2475 is clear), 63 (.., 0x20) after; 64 / 63 (.., 0x700) on Wes
  and Rui around scripted walks.
* Round 52, CHARACTER / WALL COLLISION (Pyrite's lift, M2_building_1F): the field object list +0xA00 (0x30 entries of
  0x14: +8 radius, +0xC height, +0x10 bit 0 used / bit 1 off) is filled by 0x8018CB5C -> 0x80110084 with the
  character table's +0x18 radius and height 17 when the row's byte 0 has (b >> 2) & 3 = 1 (148 of 149 characters);
  bit 1 follows the shown flag +0x21 / +0x23 (0x8018FB2C -> 0x8010FFC4). 0x8010FAF4 tests the sum of the two radii
  (up to 10 push-outs). The walls (0x8010EFE4 over the objects' slot-2 part, r6 = 0; slot 5 with r6 = 1 is the
  camera's): a triangle hits only from its FRONT side (plane distance >= 0) by the projected point inside it
  (0x8010FA54 / 0x8010F71C), then its EDGES whose bit is set in the attribute's low 3 bits (mask table r2 - 0x67B0 =
  1 / 2 / 4; 0x8010F5A4), push-out to radius + 0.0001 (0x8010F6A0); the character step's wall radius is the
  character table's +0x18 (0x8018E9B4). The port's numbers match (radius 4 + 4, wall radius 4).
* Round 52, M4_OUT_2 (the Under's desert exit, floor 122): its setup sets flag 2574 unconditionally (the world map's
  Under marker); the room is reached by M4_enter_1F's lift (interaction 144 -> 145). The world map counts floor 0x7A
  and Pyrite 0x0F as the same place (M.SAME): picking Pyrite from there is no journey.
* Round 52, THE INTRO'S LINE: 0x8020CFE0 with r9 = 1 puts the side's line up through 0x802624CC -> 0x80106394(id,
  1, 1) and returns at once; called between 0x801FBC20 phases 1 (THROW starts) and 2 (wait for it). Ids 0x7673 /
  0x7674 (other side, one / two), 0x7678 / 0x7679 (the player's), 0x7670 / 0x7671 (no name); r9 = 0 only sets the
  name variables 0x14..0x17.
* Round 52, THE BATTLE AI AND HELD ITEMS: the held item getter 0x802040E8 reads battler field 0xCC (0x8012640C);
  no call with field 0xCC and none of 0x802040E8 / 0x80203FE4 / 0x80203EDC lies in the AI's code (0x802342CC ..
  0x80251000): the trainer AI does not read held items (callers with a field in a register were not followed).
* Round 53, THE BATTLE'S TWO TEAMS (correction of round 38): the intro 0x8020CA98 and the setup 0x8020D1FC take
  the team object's sub-index (descriptor +0x08 -> +0x04, 0x8020D814); 0x801EF4B0 / 0x801EFA08 make kind 3 / 4
  objects with sub-index 5 first, then 4 (0x801F0B00: +0x00 u16 kind, +0x04 sub-index). The setup fills a team's
  trainers from the battle row's entries k + (sub ~= 4) * n, n = the battle row's trainers-per-team byte (row byte
  +0x01 -> 8-byte table at r13 - 0x791C, +0x00; 0x8020E1D4): team 4 = entry 0 (controller 1, the player), team 5
  = entry 1 on (the foe). 0x801F7258(i) walks a TEAM's trainers, not the battle's sides. Dolphin's BATTLE NOW
  (fx round 9 capture) runs the foe team's intro first; the scheduler over the pair list 0x80375CC8 ((1,0),
  (3,4), (3,5), (4,4), (4,5), ...) was not traced. Battle Mode (0x80069C0C): team slot k = global(0xE) + 0x24 +
  k * 0x1660 (+0x00 u16 trainer, +0x02 u16, +0x04, +0x24 controller from the list 0x80267DD8 = 1, 2, 3, 4,
  +0x2C the party); BATTLE NOW puts the second pick (trainer 1, controller 1) in slot 0 and the first pick
  (controller 0) in slot 1; 0x8006A5FC.. copies slot k's trainer / controller into row entry k; the setup's
  Battle Mode branch (0x8006B57C = global +0x1C) takes the party from slot k + 0x2C (0x8006B0F8).
* Round 53, COLLISION BITS: the character step 0x8018E9B4 tests the word +0x24 with 0x8018FB94 (word & bits):
  none of 0x700 -> the step is taken as asked; 0x400 -> the object list's circles (0x8010FDF8, may return a new
  point); 0x100 -> walls (0x8010F320); 0x200 -> the floor (0x8010E138); 0x800 -> a camera-side test
  (0x8011163C). The word is written whole only at creation (0x8018E578: 0x700) and by 0x8018FBCC from
  0x8018CA08; REL rows OR their talk bits in (0x80183134..). NATIVE 151 = 0x8018CA20 -> 0x8018FB2C: +0x23 = flag,
  and the character's object-list entry on / off (0x8010FFC4) - whether OTHERS collide with it (round 8 read it
  as the character's own walls). Scripts pair 151 (.., 0) with 64 (.., 0x700) around walks (M2_out fns 33 / 34,
  M4_out, M4_bottom_1F fns 9 / 10, M4_subway_B2_1 fn 10: the subway car), and 151 (.., 1) with 63 (.., 0x700).
* Round 53, NATIVE 165 = 0x80187A60 (s, id, s2, id2, rate): +0x22 = 1, +0x40 = the target yaw, +0x44 = the rate;
  the turn runs in 0x80184A90, which the character update 0x80181850 calls for EVERY character after its mode
  code (+0x54: 1 stand, 2 / 3 walk / run 0x8018524C, 4 0x80184D80, 5 ...); the walk codes clear +0x22 when they
  move the character.
* Round 54, THE HEALS: 0x8012086C heals one POKeMON (field 0x83 = field 0x87 (max HP); for each move slot 0..3,
  field 0x7F = the move (0x163 = none), field 0x80 (PP) = 0x8011BB6C(move, field 0x81 = PP UPs); then the
  held-item states 0x7C / 0xC8). 0x801D0AFC heals the party (6 slots, each through 0x8012086C); its callers:
  native 83 (0x801D0BD0 -> 0x801D0DB0 / 0x801D0C30), native 216 (0x801C852C), the whiteout 0x8020DAD0, 0x8012AD50,
  0x80033278 / 0x80034FB4 (front-end flows, not identified). 0x8012086C's own callers: Battle Mode's team copy
  (0x8006A990 / 0x8006AABC, from 0x80069C0C), the PC box stores 0x80134E10 (box b slot i, 0x24A4 a box, 0x138 a
  POKeMON, +0x14) / 0x80134BC0 (first free slot), 0x8025CDB8. Every heal therefore restores PP; a POKeMON stored
  in a box is healed. Scripts heal with 216 (0) between colosseum rounds (M1_stadium_1F, D4_casino_colo,
  M4_enter_B1, M4_enter_1F) and with 83 at the counters. (Round 55 corrects D4_casino_colo: see below.)
* Round 55, WHERE THE CHALLENGES HEAL (the rooms' scripts, native 216 (0) = 0x801C852C: it first reads flag 2222
  (0x8AE) and does NOTHING when it is set - that flag is read by Battle Mode's code (0x8006AE18 picks the Battle Mode
  team when it is set) and by Mt. Battle's scripts (value-get 82), never set by a story script; k = 0 then heals the
  party through 0x801D0AFC, k = 1 clears two per-POKeMON states (0x80121B4C 3 / 4)):
  - Phenac Stadium, M1_stadium_1F fn 4: 216 on entering (before round 1), after EVERY WON round (the N103 == 2
    branch, before the round counter goes up) and after a loss (the loss branch, then message 23455, flag 2487 off).
  - Pyrite Colosseum, M2_enter_1F fn 4: each round = 216, battle 152, 216 - before and after every round's battle,
    whatever the result (the result is read after the second 216).
  - The Under, M4_enter_1F fn 4 (2841-2844 sets): 216 at the top of each round and after each round's battle;
    M4_enter_B1 fn 10 (the deep colosseum, four sets 2854 / 2855 / 2733 / 2159): 216 before and after every battle.
  - Realgam Tower, D4_casino_colo: NO heal between rounds 1-4 (fns 5 / 6 / 7 / 8, native 97 rounds, no 216); 216
    only in fn 11 (after round 4, sets 1139), fn 12 and fn 15 (after the next fight, 1141 / 1142) and fn 13 (before
    EVICE's battle 927). Round 54's "between colosseum rounds" was wrong for this room.
  - Mt. Battle (D2_cloud_* / D2_valley_* / D2_magma_* area functions, e.g. D2_cloud_1 fns 23 / 35 / 42): after a
    battle, the N103 == 2 (won) branch counts the win (var 129 + 1) and calls 216 - healed after EVERY won battle.
  - Elsewhere: M2_out fn 17 (after a story battle, flags 1027 / 1028), D2_pc_1F fns 18 / 22 / 26, the hotel M2_hotel_1F
    fn 5 = native 83 (1, 2, 2) after YES and 100 paid (N134 / N133(-100)).
  The port runs these scripts as they are (Field21: 216 heals unless 2222); no other heal between rounds.
* Round 57, THE BATTLE'S MESSAGE QUEUE (the "scheduler over the pair list 0x80375CC8" of round 53): 0x80375CC8 is a
  LOOKUP table, not a schedule - 8-byte rows (u16 kind, u16 0, u32 sub-index), ended by kind 0: (1,0), (3,4), (3,5),
  (4,4), (4,5), (2,0), (5,0), (6,0). 0x801F0B00 (desc, ?, a, kind, sub, table) fills a 0x30-byte descriptor (+0x04
  kind, +0x08 the matching table row, +0x14 a, ...; setters 0x8020D78C..0x8020D8C8), copies it into a 32-slot FIFO at
  0x8046D790 (write index r13 - 0x5238, read index r13 - 0x5234, & 0x1F) and AT ONCE calls the kind's class row
  0x80375BB8 + kind * 12 (+0x04): kind 1 0x8020D698, 2 0x8020C15C (the presentation phase), 3 0x8020D1FC (the setup),
  4 0x8020CA98 (the intro), 5 0x8020BFA0, 6 0x8020AF30, 7 0x8020BE38. 0x801F09D0 drains the FIFO, calling each
  message's +0x08 handler (0x8020AEA0..0x8020AEC8) until one returns other than 1 (3 = empty). So the ORDER is the
  posting order: 0x801EF4B0 posts (1,0), (3,5), (3,4) then drains; 0x801EFA08 posts (2,0), then (4,5) before (4,4)
  (0x801EFB74 / 0x801EFBBC) - the foe team's setup and intro run first, as round 53 ported (Intro38.DISABLE).
* Round 57, THE STEP SLOTS AND POISON: the field's step dispatcher (0x8012EF14..: unless flag 0x8AE (2222) is set, the
  leader's walked distance goes into 0x80416BD0 + 0x13C and every 7.0 units calls the eight slots +0x140 + 8 k with
  their word +0x144) holds 0x801ED3B8 (the heart gauge; registered by 0x801ED388) and 0x8012AD50 (registered by
  0x8013024C, both from the boot 0x80005AAC). 0x8012AD50 = POISON WHILE WALKING: +0x180 counts steps, it acts on every
  4th: each party member with HP > 0 and status 3 or 4 loses 1 HP; 0 HP -> the fainted list, above 0 -> standing; any
  hurt -> 0x801C409C (the 0x1F0808 additive pulse, sound 0x54). Fainted: Wes / Rui stop (0x80000008 on, 0x100 / 0x400
  off, native 151 (.., 0)), per member message 0x444E (var 0x32 the name, waited) and 0x80122370 (mon, held effect, 7)
  = the friendship change, event 7 of the table 0x8035F988 (3 signed bytes a row by the < 100 / < 200 / >= 200 bands:
  row 7 = the Gen 3 "fainted from poison in the field" row; SOOTHE BELL (held effect 0x1B) x 1.5 on a rise, +1 for
  ball 0x0B; a Shadow POKeMON (+0xC2) changes its own field 0xC7 instead and only at heart level >= 3). Nobody
  standing: message 0x444F, money / 2, the party healed (0x801D0AFC), Hyper Mode (member flag 0x3E) off, 0x80113FE8 =
  the next transition to the restart place (native 161's pending override, else state words 5 / 7 / 8), then the
  characters' 151 / 0x700 / 0x80000008 back. Port: `field/Poison57`.
* Round 57, THE OTHER TWO PARTY-HEAL CALLERS: 0x80034FB4 is the MAIN of scene 0x393 (SCENES row common_rel sec 4
  +0x8E6D0: archive 0x37B, init 0x80035C48, main 0x80034FB4, exit 0x80034FB0 - floor 915 "carde_menu", the e-Reader
  card menu) and 0x80033278 is called only from it (0x80035198): the card battles' flow heals the party around them.
  Not ported (no e-Reader cards). The next row (+0x8E71C) is scene 0x394 = floor 916 pokemonchange_menu (init
  0x800324A0, main 0x80031B4C).
* Round 57, THE WORLD MAP'S PYRITE MARKER: the place rows (mail27 places) show Pyrite (floor 15) by flag 1016, set
  only by D4_out fn 2 (floor 102, whose own marker flag 2649 comes from M1_out fn 26): the way from Phenac is
  Phenac -> D4_out -> Pyrite. Saves made with rounds 22-24's list map (before the world map screen) can lack 1016.
* Round 60, THE NAME ENTRY'S CALLERS (start.dol): the top menu loop 0x800210F0 state 5 (NEW GAME YES) closes 0xAA /
  0x7A / 0x7F, fades the music (0x80165A20), runs 0x80029760(0, 0), copies the record's name (0x80029638) to the
  player (0x80128E38(0, name)), then scene 0x3A0. Native 22 = 0x80029760 (table 0x802E1CF0, 12 bytes per native); the
  scripts' only use is one room's (kind 1). Kind rows 0x80266DD8 (title, longest, list pointer, count); default lists
  0x80266DC0 (3 + 3 message ids); characters 0x80266E48 (0x00F70400 / 0x00F30400). Window table 0x802E2DB8 (0x1C bytes:
  flags, first element << 16, -, input callback, element callback, per-frame callback); window 0x70: input 0x80028534
  (A without B held -> decided), element callback 0x80028588 (focus animations 0x56 / 0x5A); element rows (0x1C bytes,
  callback LAST): 1065 / 1066 / 1067 <- list[2] / [1] / [0] (0x80028444 / 0x80028494 / 0x800284E4 through var 0x37 and
  message 0xCF), 1068 = NEW NAME; returns the row (0 = NEW NAME) or -1. Native 23 places the character at element 3385
  (kinds 0 / 1 / 3) or 3386 (kind 2). The keyboard 0x800281F4's last argument: 0 -> one question, returns YES (1) / NO (0).
* Round 60, NATIVE 31 (0x8012EBD4): the player's update 0x8012E7B8 (trail, pad: 0x8012E388 -> 0x8018805C + 0x80188214)
  and the partner's 0x8012DE94 (0x8012D7F0 steering, step 1.0 x the frame count -0x5DA0(r13)+0x54; 0x8012CA84: stick =
  distance / frames capped at 1.0, angle and stick on the character (+0x40 / +0x44), mover 0x801887D8 returns the
  normalised speed from walk +0x34 / run +0x38 (>= run -> 2.0)). Both run only when a room loop calls 31.
* Round 60, NATIVE 131 (0x80181EB0): 0x801CBA0C makes a temporary character from model id 0x0F850400, 0x801845E4
  attaches it to (s, id) by the model's attach byte (+0x09, 0x8018F698), 0x801CB834(obj, 0, 0, 0) plays its clip, sound
  0x47.
* Round 60, NATIVE 182's wait (0x801CA1F0..0x801CA244): t += frames (0x800D3088) / the video rate (0x800D37CC) until
  t >= 3.0 (sdata2), after the channel pick.

* Round 58, THE WALLS' SIDE (0x8010E53C, the static-object case of 0x8010EFE4 over each collision object's slot-2
  part; 0x8010EB28 the moving-object case): per triangle (0x34 bytes: vertices, unit normal +0x24, attribute +0x30)
  the plane distance n . (p - v0) (0x8010C77C) must be >= 0 (sda2 r2 - 0x67A0 = 0.0) - nothing behind a triangle is
  stopped by it. Pass 1 (all nearby triangles): the projection (0x8010FA54) closer than the radius and inside
  (0x8010F71C) -> the first hit. Pass 2 (when none): the upper half of the attribute (lhz +0x30), low 3 bits; table
  r2 - 0x67B0 = 1 / 2 / 4: bit k makes edge k (vertex k -> k + 1) solid; the edge's parameter in [0, 1] (0x8010F5A4,
  r2 - 0x679C = 1.0) and closer than the radius. Pass 3: vertex k when edges k and k + 2 are both flagged (table
  r2 - 0x67A8). The push (0x8010F6A0) puts the point at radius + 0.0001 (r2 - 0x6798) from the hit; 0x8010EFE4 repeats
  up to 10 times. The disc's wall quads carry 3 / 6 on their two triangles (the shared diagonal unflagged). The port
  had two-sided walls (every edge and corner solid from both sides) - `field/Walls58`.
* Round 58, PYRITE'S "HELP ME" BARRIER (M2_out, structure): collision objects 27 (a short wall near the south plaza),
  28 (a 200-unit vertical quad across the plaza, facing south, also trigger plane 19) and 31 (around the kid at the
  windmill) are switched by native 118: fn 6's scene (the kid's "Help me", flag 1027) turns them on after its line;
  the setup (fn 2) turns them on while 1027 is set and 1028 clear (1028 = M2_windmill_1F fn 6). Trigger planes 18 / 19
  (come near, fn 29) repeat the kid's line. Facing south, object 28 keeps Wes from leaving north and lets him in from
  the north (the world map's arrival).
* Round 58, THE PC'S SAVE SCENE (0x80038A0C, from the PC menu 0x8003842C): state 0 opens window 0x28 (the save summary:
  the CONTINUE window 0x16's rows - name / play time / snagged / purified) and stores message 0x3C01 in the PC help
  line's message word (r13 - 0x63A0); state 1 sets the message codes 0x4C (play time), 0x2F / 0x30 (the two counts) and
  asks with 0x8001E074 (kind 0 -> window 0x11 at 0x3C, 0x118, first row YES): YES -> 2, NO / B -> leave. State 2: the
  save area is copied aside (0x3BFA x 8 bytes), the card read (0x801D0748 (3, 2, 0)); when it returns 3, the card's
  state word 4 (0x80135168 (0, 4)) is set, the player id (0x8012A5B0 (.., 2, 0): player block +0x2C) differs from the
  running game's and the running game's word 4 is clear, 0x1B60 is asked with first row NO: YES -> save, NO / B ->
  state 0. The area is copied back. State 4: 0x8012F11C (1), 0x8012A450 (0, 0x18, ..), the time words, the save
  0x801D0748 (4, 2, 0). On leaving: window 0x28 closed, the help word back to 0x1B5A (the PC's "Which would you like
  to access?"). Natives 92 / 93 (in the subway car's fn 10) are getters: the floor id (0x800FF56C) and the floor
  row's +0x04 (0x80113F48), not camera calls.
* Round 58, THE FIELD CAMERA (not ported): the subway car's ride (M4_subway_B2_1 fn 10) calls no camera native
  (36 / 37 / 40 / 41 / 42 / 179), so the game's field camera module (0x80177A64; types 0..8 by the struct's byte 0
  at r13 - 0x7BE0: 0..5 follow from the eye / interest vectors +0x1C / +0x28, 7 = BattleCam36's type, 8 a played
  camera) runs during it. The floor rows' +0x10 (camera) is 0 on 118 of 120 rows. The port's field camera is its own
  orbit (Field.FIRST_CAMERA), not this module - the slab crossing in the ride comes from that.


### The front end, the Shadow reveal, the snag's sequences (start.dol) - read (front round 1)

`src/colosseum/front/*` (Front1Import, FrontEnd, ThpMovie, FrontBoot, Snag1, BattleFix1),
`battle/ShadowReveal.lua`.

* **Scene rows' callbacks**: the SCENES table (common_rel, 0x4C rows) gets three DOL
  pointers by relocation: +0x3C init, +0x40 main (a task), +0x44 exit. Front-end scenes:
  0x399 (tpc movie) -> 0x39A (gs_logo movie + a sound) -> 0x384 (title) ; 0x39C (attract
  movie) ; 0x3A0 (opening movie, then scene 1 = the story) ; 0x3A1 (top menu) ; 0x398 /
  0x39B stubs. The boot code picks 0x399 (0x801128A0; other modes: debug / kiosk scenes).
* **Boot**: 0x800057B0 starts task 0x800366A8: window 0x85, a fade in (0x801C41C8 kind 2),
  a loader thread, fade out (kind 3). The logo picture is a runtime texture (logo_nintendo).
* **Movies** (0x801E189C path, flag): THP files in movie/. Frames are JPEG without byte
  stuffing in the scan; audio is DSP-ADPCM per frame (header u32 bytes per channel, u32
  samples, 16 s16 coefficients per channel, 2 s16 history per channel). Sound cues: tables of
  (u16 frame, u16 sound, u16 sound) rows ended by frame 3000 (attract: 0x802E50E0, opening:
  0x802E51A8), compared with the movie's frame (0x801E16D0). The attract movie skips on pad
  bits 0x1300 (A, B, START); the others do not.
* **Title** (native 21 = 0x8001FD48, run by menu_title's script; task 0x800203B4): a state
  word (r13 - 0x6504): 0 clip 0 + cam_logo_demo_start + fade kind 4 -> 1 wait clip -> 2 clip
  1 -> 3 wait -> 8 cam_logo_demo_stop + clip 2 looping -> 0x1E -> 0x20 run window 0x13
  (task) -> 0x1F a timer -> 0xC8 memory card check (0x801D0748) -> 0x29 scene 0x3A1;
  0x28 (set by the timer side) -> scene 0x39C. r13 - 0x6510 = 1 enters at state 7 (no logo
  animation: coming back from the top menu / the attract movie). Sound 0x46E at the clip
  frames of the sdata2 float pair (r2 - 0x7E98); the "vs" picture set index r13 - 0x7FA8
  cycles 0..3 per visit. PRESS START (window 0x15) scales 1.1 + 0.1 sin(2 pi t) (0x8002092C,
  0x800209BC, 0x80020A4C: three callbacks, one per picture mode); the slideshow controller
  0x80020618 is **not ported** (the port shows one set per visit).
* **Top menu** (0x80021644 init, 0x800210F0 flow): windows 0x7F (help box), 0xAA (six
  choices in order NEW GAME, CONTINUE, COLOSSEUM BATTLE, BATTLE NOW, OPTIONS, Quit; the hand =
  each choice's second sprite), help lines = a u32 table at 0x802E4ED8 in choice order;
  0x8005CEE8 (0 / 3) = the two Battle Mode entries; 0x80020C9C = OPTIONS; NEW GAME's
  question id depends on a save / registered solo-battle data; YES / NO = window 0x11
  (0x8001E074: window 0x11 / 0x12 / 0x44 by kind, moved to (x, y)); CONTINUE: window 0x16
  (the save summary) with ken_b1 (Wes) in its picture element, message variables 0x4C /
  0x2F / 0x30.
* **Sprite rows with texture word 0** (runtime pictures on the window's own atlas): row 10 is
  the HP box's purple Shadow face frame (the grey one is row 64).
* **The Shadow reveal** (0x8022E6F0, called by the intro's last phase and the switch-in
  0x8021F16C): see battle/ShadowReveal.lua's header: the partner handler (0x801FB1C0 kind
  0x4C) must exist; a battle model from the table at 0x80370840 (row 0x32 = Rui's battle
  model) plays event sequence 0xA0 (wzx_dark_pokemon_look) with the HUD hidden; then lines
  by battle kind (0x11 = the first Shadow battle) and story flag 0x9A0; per-POKeMON done
  flag field 0xD1. **Story r90 correction**: the "kind" is the accessor's kind 0x0D = the battle ROW
  (0x8022E8C0, u16), so 0x11 = battle 17 (TRUDLY), not a kind byte. The smoke runs through 0x80208404(mon, 0,
  r23, phase): r23 = 3 for battle 17 (else 0) -> effect 0xD9 / 0x3A = wzx_dark_pokemon_battle02 /
  wzx_dark_pokemon_battle; phases 0 load (0x801DDD28), 1 START (0x801DA9E8), 2 WAIT played out (0x801DA94C),
  3 REMOVE (0x801DA8C4: 0x801DBB10 + 0x801DBDDC), 4 STOP (0x801DA9B4 -> 0x801DBB10). Order: START, line;
  battle 17: 0x7729 closed, STOP, WES motions 1 / 2 (0x801FBA24), START, 0x772A (+0x772B), STOP; others: line, WAIT,
  line closed; then the done flag, shot 3 / REMOVE, battle 17: WES motion 3. Dolphin (scratch r90 dol90): the smoke
  is up under every box and gone within a frame when the line closes.
* **EXP gate** (story r90): 0x802232F4 returns at once when 0x801F54A4 kind 0x24 (the battle kind row's +0x08)
  is 0 - kinds 12-16 and 18 on the USA disc; Battle Mode's rows 0x20A / 0x20B are kind 12: no EXP.
* **The balls' rows** (0x80367AF0, 0x30 bytes, by ball index): in, open, out, down-in,
  throw, snag attack, ball land, miss, poke out, shake, snatched (kind-4 event numbers).

### The boot jingle, the CONTINUE screen, Rui's arrival spot (start.dol) - read (story round 70)

* **The Genius Sonority jingle**: scene 0x39A's init 0x800364C8 starts movie/gs_logo.thp (0x801E189C)
  and then calls 0x80165A20(0x4D1, 0, 0x7F) - the MUSIC request (0x80165A44 with r6 = 1, native
  104's call), not the effect player 0x80166A28. Sound row 0x4D1 is a song row (song 75,
  gs_logo_song). The Nintendo logo (window 0x85, task 0x800366A8) plays nothing; tpc.thp has its
  own THP audio.
* **CONTINUE** (0x800210F0, the branch at 0x800213D4): 0x80102568(0xAA, 0, 1) and (0x7F, 0, 1)
  close the top menu and its help box first, the member viewer gets character 0x00F70400, then
  0x8010264C(0x16, 0) opens the summary and 0x80106D3C(1, 0x3C22, 0, 1) asks with YES / NO at
  (0x3C, 0xD6). 0x80106D3C's first argument picks the message window from a jump table at
  0x8035B3C8: 0 0x40, 1 0x0F, 2 0x10, 3 0x40, 4 0x50, 5 0x51, 6 0x10C, 7 0xE6, 8 0xE8, 9 0x107.
  Window 0x0F: box element 104 (callback), Poke Ball marks 105 / 106 (sprite 189), element 107
  (callback), frame pieces 108-115, text element 116 at (53, 343). Window 0x16: element 709
  (640 x 480, no sprite), 710 / 711 the two halves of menu_016's disc (row byte 0 = 0x10: drawn
  MULTIPLIED), 712 (add), 713 the band, labels 714-717 (messages 6031-6034, colour code 0x08),
  values 718-721, 722 the viewer's picture (-10, -80, 320 x 640).
* **menu_bg00** (topmenu.fsys, the top menu's 3D backdrop): material 1 = the 640 x 480 Poke Ball
  picture, materials 2 / 3 = two ribbon layers (64 x 64 stripe texture, a TEV colour stage with
  konst (127, 178, 229), no alpha stage, material alpha 0.302 from the material clip). Dolphin shows
  the picture with faint ribbons (the material alpha reaches them).
* **The follower's spot at a room's start** (0x8012F610, run by 0x8012FCD4 from the room set-up
  0x80113B84 after the leader is put at the entry): for every slot of the follow table 0x80426BD0
  that is on and not the leader, in slot order: the leader's position (0x800E3D98) and y rotation
  (0x800E3D6C); the spot x - sin(ry) D, z - cos(ry) D (sin 0x800CE148, cos 0x800CDBE0), D = 9.0
  (sda2 -0x65F4) then D += 9.0; its height from the floor hits under the spot (0x8010E138): the
  highest below the leader's y + 10.0 (sda2 -0x6624), else the highest, no hit = the leader's y;
  0x8018C0A8 places it, 0x800E4170 copies the leader's rotation. No wall test. Then the trail is
  emptied (+0x44 / +0x48 = 0).
* **The follow's step back** (0x8012D7F0, direct mode): farther than D + 0.01: toward the leader by
  min(d - D, step) / d of the vector; closer than 9.0 (sda2 -0x65F4): back by min(9 - d, step) / 9.0
  of it; between: no move.
* **common_rel +0x1386D4** (round 69's "2683 / 2684 rows"): species table rows (0x121A04 in the
  REL's data section, 0x11C bytes, pointer at r13 - 0x7890) - row 306 +0x10C..+0x11B; the words are
  0x0A7B1200 / 0x0A7C1200 = PC icon resources (+0x110 / +0x118: file 0x0A7B << 16 | 0x1200), not
  flags. The data-driven flag setters (callers of 0x80190528 without a literal): the e-mail read
  flag (0x801D228C), a row +6 at 0x80116164, the debug list at 0x80008C40 (r13 - 0x7884), and the
  battle-win table r13 - 0x789C (common_rel data +0x1A34, 8 rows: u16 flag, u32 battle key - flags
  2910-2916). None holds 2683.

### Phenac Stadium's doors, the card room's (missing) way in, native 128 - read (story round 79)

* **Interaction rows** (common_rel, 0x1C bytes): floor 13 (M1_stadium_1F) has five - plane 4 walk-into WARP to floor 3
  entry 7, planes 0 / 1 come-near DOOR 6 / 7 (common fn 5), planes 2 / 3 press-A message 15259; floor 128 (M1_carde_1)
  three - plane 2 the PC (common fn 13, p 128 / 1), plane 1 WARP to floor 13 entry 2, plane 0 its own fn 1 (door 167).
  No row on the disc warps INTO floor 128, and no script's native 95 / 125 / 161 / 246 names it: the USA game has no
  way into the card room.
* **Doors 6 / 7** (door table rows: floor 13, kind 1, open flags 8 / 9, needed flag 2487, collision objects 0 / 7).
  M1_stadium_1F fn 2 (pre): clears 2487, objects 5 / 6 on. fn 7 (the receptionist, message 23447): YES / YES ->
  native 124 (a Shadow check: 23449) -> 23450, sets 2487, native 188 (0), objects 5 / 6 off. fn 4 (main): native 58
  boxes (61.83 .. 89.26, -35.25 .. -33.2) or (-93 .. -58, same z) with 2487 set -> the four double battles (native 152
  rows 37-52 by the flags 2834-2837), heals (216), the prize (187 / 133 / 132, 23454, item 23484) or the loss (23455);
  clears 2487 and `call fn 10`. fn 10: N92 -> native 96 (room, 6 / 7, 3) shut at once, 118 (5 / 6, 1), Wes (0, 0, 18),
  Rui (0, 0, 30), fade in (28 (2, 1.0), 29 (1)).
* **Native 128** = 0x801141D8 (r3, r4, r5): the transition record 0x80408378 +0x3C = r3 (a floor), +0x40 = r4 (the floor
  come from), +0x44 = r5 (byte, the entry); +0x51 (native 161's pending byte) = 0. The trade desk (M1_pc_B1 fn 7) runs
  128 (92 (), 94 (), 1) before 235 / 198; the common script's PC function (13) runs 128 then 98. It is the place a
  menu floor returns to; not a walk.

### The speaker variable, the bubble mark, sequence 161, the trade desk and the e-Reader natives - read (story round 78)

* **Variable 0x59** (0x80189990, the talk start; 0x8018A1FC .. 0x8018A24C): the talked-to character's room row +0x08
  (0x80116EE0 on 0x801170A4(scope, id) = the room table's 0x24-byte row) indexes common_rel's 8-byte table at r13 -
  0x789C (u16 flag, u16 0, u32 name id; 607 rows): flag 0 or set (0x801902E0) -> the name id, else 0xFA3. Stored by
  0x80132A38 -> 0x80132B20 (sth r13 - 0x597E), read by the code-0x59 handler 0x801316A0. 1,350 English lines start
  "\1Y: ". Message 0xFA3 is U+2031 alone.
* **U+2031** is a font glyph, not a code (no compare in start.dol): common_rel fonts 0 (22 px, 22 wide, ink row 6) and
  1 (18 px) draw a SPEECH BUBBLE; fonts 2-4 a blank. 1,487 lines start "U+2031: " (generic townspeople).
* **Sequence 161** (the HO-OH gift, 0x80265F94 -> 0x801DDD28(model, 161, 4)): row 161 of 0x803727C8 = archive 0x672
  `wzx_present_00`, file 0x11622000: an 800-byte .wzx with count 1 (no records) and a head DAT (scene_data: camera set
  - eye (6.469, 17.28, 38.601), interest (-0.795, 10.145, 0.829), near 0.1, far 32768, fov 50.491, viewport 640 x 480;
  light set - ambient 0x4C4C4C, one infinite white light along (1, 1, 1)/sqrt 3).
* **Natives**: 198 (0x80032564) scene 0x394 pokemonchange_menu (main 0x80031B4C: state 0 polls the GBA link
  0x800849B4; the lost link shows p_exchange 0x4448 = 17480); 199 (0x801C8DD0 -> 0x8001D8E8(1, list, count, x, y))
  a list menu of message ids passed by reference; 200 (0x801C89F8) the e-Reader registration talk (0x3B61, 0x3B62,
  link set-up 0x8007B090, polls 0x8007AB10, 0x3B63 / 0x3B64 / 0x3B66 / 0x3B82 / 0x3B6C questions, success 0x3B6F /
  0x3B80 / 0x3B81 / 0x3B6A, failure 0x3B83); 201 / 202 (0x80035DA0 / 0x80035D70) scene 0x393 with byte r13 - 0x63E7 =
  0 / 1; 212 (0x80089C10) the save's e-Reader block in use; 123 (0x801CB078) party slots holding a species; 235
  (0x801C766C) restart words 5 / 7 / 8 = here, then the save 0x801D0748(4, 2, 0), 1 when it saved. carde_menu's
  message table `card_e` (ids 15187-15571, 17011, 17645) is in no room archive. Its e-Reader name uses U+03B2 (the
  font's "e" logo glyph).
* **M1_carde_1**: fn 9 (row 2) = registration (212 -> 15236, else native 200); fn 8 (row 1) = the info counter
  (15205 + native 199 over RECORD / PANEL BATTLES / ENDLESS BATTLES / CANCEL; RECORD: native 220 -> 15207 or 15211,
  then native 202 either way); fn 1 (plane 0) = the capsule (needs local 4 from a registration; else 15237).
  M1_pc_B1 fn 7 = the trade desk (flag 1144; 15250 + native 199 TRADE / INFO / CANCEL; TRADE: 15251, native 11,
  natives 92 / 94 / 128, 235 == 1 -> 198; INFO: 15252 + native 199 over 17412-17414 + CANCEL).

### Dome 9's slots, trainer +0x04, the field's OPA / XLU order - read (story round 77)

* **Dome 9's four wall slots**: method-4 rows on planes 0 / 1 / 3 / 2 run fns 12-15, which register items 533-536
  through native 17 (-> fns 8 / 9 / 10 / 11). Each takes its item (native 219) and sets 2763 / 2532 / 2533 / 2534;
  when all four are set, fn 7 sets 2764 and door 130 opens. The press-A rows (method 3, fns 16 / 18-20) only show the
  slot's text and native 208 while their flag is clear. Round 76's "setter not found" was these item functions.
* **Trainer rows' +0x04** (rows of 0x34, r13 - 0x78FC): the trainer POKeMON table index (rows of 0x50, r13 - 0x790C;
  getter 0x801FCC3C -> 0x801FCA2C). Not a flag.
* **Draw order**: an XLU MObj (render mode bit 30, usually bit 29 no z update too) writes no depth, so opaque models
  drawn after it cover it. The port now draws the room's XLU parts after the props and actors (`render/XluPass77`).
  A scan of the cache (scratch r77 lua77/xluscan77.lua) lists small XLU room parts that overlap a prop's bounds in
  ~30 rooms (dome 9's balls, D1_labo doors' glass, D2 Mt. Battle area doors, M1_carde_1, M2_windmill_1F, M2_guild_1F_1,
  M4_out); the fix covers them all, only dome 9 was filmed.
* **Ball meshes**: the slot balls are room materials 2-5 (XLU, cull back) plus four 3-joint props (sets 2-5: an opaque
  plate + two XLU parts, clips 1-3 move joint 2's X). Winding, cull bits and joint scales match the disc (no mirrored
  joint in D4_dome_9 or D4_tower_1F_1).

### Realgam's tower door, the battle-win flag table, box tables left raw (start.dol / scripts) - read (story round 76)

* **Dome 9 -> the tower (door row 130, plane 7, needed flag 2764)**: D4_dome_9 fn 8 (a press-A panel: native 219
  takes item 533, sound 1215) sets 2763; it sets local 5 = 1 when 2763, 2532, 2533 and 2534 are ALL set. The main
  function fn 4 then calls fn 7, which (with 2764 clear) plays the door's opening (native 115 / 117 on model
  0x590F08, sounds 1215 / 1096) and sets 2764 (door 130 opens by its needed flag) and clears 2651. fn 1 lights one
  panel model per set flag (2764 / 2532 / 2763 / 2533). fn 4's box (x -10..8, z -35..-23) calls fn 5 (row 0's line
  21579, flag 2651, battle 559 or 417 by flag 2162) only once 2764 is set and 2651 is clear. **Who sets 2532, 2533
  and 2534 is not found**: no script push (literal or computed), no start.dol literal, no mail / box / door / Shadow
  row; 2534 equals trainer row 208's +0x04 word (trainer rows' +0x04 step by 7 from 2506: 2527, 2534, 2541 ... -
  meaning unread). The flag table's +0x06 words chain flags for the debug menu only (2531 -> 2763, 2532 -> 2533,
  2534 -> 2764, 2682 -> 2683): not a "set together" rule.
* **The battle-win flag table** (common_rel r13 - 0x789C, count r13 - 0x78A0 = 607 rows of 8 bytes: u16 flag,
  u16 0, u32 a battle's name id = battle row +0x08): when a battle is won, 0x8020DBB0 looks the battle's name id up
  (0x80261388) and sets the row's flag (flags 2910-3585, 606 rows); the trainer talk (0x8018A21C) sets message variable
  0x59 to the row's name id once its flag is set (else message 0xFA3). Scripts test only six of them. **Not imported**
  (needs an import piece and a cache bump).
* **Box tables left raw**: two rooms' 0x18-row tables are followed by bytes no pointer bounds - M1_out 14 rows + 40,
  M2_enter_1F_2 3 rows + 16 - so `RoomRel.tables` keeps them raw (not `boxes` / `marks`). Nothing in the port reads
  `marks`; fold the fix into the next cache bump that is needed for real (coordinator, round 76).

### The HO-OH gift, Mt. Battle's after-100, the step height, the partner's collision bit (start.dol) - read (story round 73)

* **The HO-OH gift is code, not a script**: native 217 is used once on the disc (M2_guild_1F_1 fn 13). 0x800886D0 runs
  on the game-start path (0x80063060 <- 0x80062948, from the front end's state machine 0x8007581C and the top menu
  0x80059BDC): a CONTINUEd save. Conditions in order: 0x8006A76C() = 0 (0x801D04E8: a front-end object's byte +0x41
  set - **unverified** meaning), 0x8006AE18() = 0 (value 2222 = 0, else a save record's u16 type must be 1 -
  **unverified**), 0x801EE398() (all 48 Shadow ids of the u16 list at 0x80375240 have their row's +0x14 PURIFIED flag;
  the 48 ids are exactly the Shadow rows with a snag flag), flag 1144 set (0x80035F64 sets it after the ending: floor
  0x76 with flag 1142), flag 2813 clear. Then 0x801CADA8(4) = gift row 4 (HO-OH Lv70): -1 PC, -2 no room (the party
  and the PC copied back from a 0x1DFD0-byte backup), else the party; scene 0x80265F94 (song 0xFA, message 17594,
  then 17596 party / 17595 PC / 17593 no room); flag 2813 set; the save question 0x3C37; value 2222 := 0; saved.
* **Mt. Battle after 100**: the counter (D2_pc_1F fn 19) asks "cleared up to AREA n - from which AREA?" from value 2629
  (each area's Post fn 3 sets 2629 = the area when value 2222 is 0); a new challenge (fn 26) clears 2673 and flags
  2611 / 2613-2627 / 2720 / 2876. The rest-stop clerk's AREA prize (POKe COUPONS) as played: 200, 400, 600, 800, 800,
  900, 900, 1000 for areas 2-9; the crater's SOMEK (battle 319) 1200.
* **The step height**: 0x8018E9B4 keeps the highest floor below the raised point + 10.0 (= the feet + 18.5); with
  none, the highest of all; with no floor at all, y 0.
* **The character push list** (0x8010FDF8): field object +0xA00, 0x14-byte entries by the character's +0x50 index;
  bit 0 of +0x10 = present, bit 1 = not solid. 0x8010FFC4(index, on) sets bit 1 from the character's +0x23 byte
  (0x8018FB2C, called by script class methods 0x8018C1E8 / 0x8018CA20 / 0x801821B8 when the character's +0x21 is
  set). The partner's default +0x23 at creation (0x8018F87C) is **not read**.

### The character step's walls: one sphere at the raised point; field text in fight_common (start.dol) - read (story round 72)

* **The walls of a character step** (0x8018E9B4, flag 0x100): 0x8010F320 (radius, from, to, out) with both ends
  raised 8.5 (sda2 -0x5E10) - ONE sphere at the body's middle, not a stack. The radius is the character row's
  +0x18 (0x8018F6F4 finds the 0x2C-byte row whose +0x0C word is the model's id, 0x8018F5E4 reads +0x18; 3.0 at
  sda2 -0x5EB4 without a row) - the same field `CharTable` reads as `radius` (4.0 for Wes). 0x8010F320 steps along
  the move in parts of radius / length (capped at 1) and pushes at each; its end point is what 0x801101B4 tests for
  the walk-into crossing. So a doorway's full-height frame stops Wes 4 from its face in the game too: a plane is
  crossed by walking ACROSS the doorway, not by pressing toward a point inside the frame's radius band.
* **No slope limit**: the floor collector 0x8010E138 lists every slot-1 triangle whose XZ outline holds the point
  (0x8010DEF0: bounding box, then three edge signs) with its height; no normal test. The step (0x8018E9B4 flag
  0x200) keeps the highest floor below the raised point + 10.0 (sda2 -0x5EA0), else the highest, else y 0.
* **A shut door on a plane**: Pyrite's building door (door row 15, needed flag 1034 - set by M2_out fn 24) is the
  collision object 7 standing on the warp plane 5; while native 96 refuses to open it, no move can cross the plane.
* **Field text in fight_common**: 85 room-script message pushes resolve only in fight_common's "tool_fight" table
  (every Mt. Battle rest stop's fns 8 / 11 - the AREA lines and the counter POKeMON's line -, the valley / magma /
  cloud areas' fns 43 / 44, the crater's fns 5 / 14); M2_enter_1F_2 (no text in the index) uses M2_enter_1F's.
  Which tables the game's message lookup searches, and in what order, is **not read**.

### The CONTINUE summary's purified row, element alpha, flag 2683 on the whole disc (start.dol) - read (story round 71)

* **The PURIFIED row**: window 0x16's element callback 0x80020F54 (switch on the element id at +0x06) runs for
  0x2CD (717, the label) and 0x2D1 (721, the value): it calls 0x801EF214 and, when that returns 0, clears bit 1 of
  the element's +0x04 (not shown). 0x801EF214 counts the Shadow table rows 1 .. n-1 (count r13 - 0x78B8) whose +0x14
  PURIFIED flag is set (0x801EEC74 -> the flag test 0x801902E0). Element 0x2D2 (722) is the member viewer's picture.
* **An element's alpha** at creation (0x80104A94): +0x67 = the element row's alpha (+0x01, 0x80104B3C) x the sprite
  row's alpha (getter row +0x07, 0x80104BD8) / 255 (the mulhw by the 1/255 magic). 18 sprite rows are below 255:
  158 (menu_016, the CONTINUE disc's band) 51, 189 (the message boxes' Poke Ball marks) 128, 190 40, 223 51,
  192 (menu_010) 204, 421 / 65 / 437-440 / 127-129 204, 334 166, 483 128, 655 176.
* **Flag 2683 is no literal anywhere on the disc**: every file (start.dol, every .fsys entry decompressed - scripts
  type 0x0E, RELs 0x1C, texts, models, songs) searched for the u16 0x0A7B: the even-offset hits in data are the
  common script's test (common_rel +0x8C60A = common.scd 0x10BE, fn 21's 81(2683)), the flag table's chain word
  (+0x118A26: row 2682's NEXT), species row 306's icon word (+0x1386D8) and image / song / message bytes; start.dol
  0x80009A6C is the debug menu's id switch. The computed setters of 0x80190528 / 0x8019075C: the debug list
  (0x80008C40 / 0x800093D0, no callers), box rows (r13 - 0x7964, +6), door rows (r13 - 0x7954, +0x0E), the e-mail read
  flag (+0x20), the battle-win table (r13 - 0x789C), the Shadow table's +0x0C / +0x1C / +0x24 + 2k words (0x801EE67C,
  0x801EE894; data in common_rel), 0x8011CF44 / 0x8011CF70 (species row 0's +0x28 / +0x24 for 0x801254B4 fields
  0x62 / 0x63 from the snag 0x80123368 - zeroes on the disc), and native 209 = "run a common script function"
  (0x801CB4A8 -> 0x800F7434). The scripts' computed flag arguments (native 78 / 80 with a non-literal) are only
  Mt. Battle's (D2_*: 2673 / 2905 counters, D2_valley_1 fn 24's zone flags). So nothing in the USA game's data or
  code names 2683; who sets it needs a post-game run in Dolphin with a write watch.

### Front end round 2: sprite rows, the title, the bag's battle lists, OPTIONS, the snag order (start.dol) - read

`src/colosseum/front/Title2.lua`, `Options2.lua`, `battle/Bag2.lua`, `front/Snag1.lua`, `UiSprites.texAfter`.

* **Sprite rows (correction to rounds 10 / 11)**: the getter's row (base = the table + 8) is +0x00 flags, +0x04 u16 0,
  u16 alpha, +0x08 x, y, +0x0C w, h, +0x10 the TEXTURE (= the next 24-byte row's +0x00 word). Checked on every
  menu texture's size: with the next row's word 955 rectangles fit their texture, with the row's own 881.
* **Title**: window 0x13's element callback 0x8001F304 shows element 3835..3853 only when the set word
  (r13 - 0x7FA8, sdata 3, +1 mod 4 per title init 0x8002049C) is its set (four sets of 4 / 6 / 5 / 4), x = table x +
  (int) one of six slide floats (0x803A1F88 + 0x10..0x24: +300 / 400 / 500 right, -300 / 400 / 500 left at init;
  0x8001EF78 steps them by clamp(4 x (0 - x) x dt, -6, 6), snapping under 1 px). Element 3834 (outline words) alpha =
  clamp(200 + 128 sin(pi p k)) (p += dt / 2 mod 1; k 4 in state 0x1F else 2); 708 the words. From state 0x1E the
  title music 0x46A is polled: when it stops, state 0x28 (attract). Logo animation (states < 4): raw pad 0x1100 /
  0x200 -> sound 0x46E, fade 5 (0.5 s), state 7. START (menu pad 0x810): sound 0x4C2, state 0x1F waits 1.0 s.
  0x8002092C / 0x800209BC / 0x80020A4C and 0x80020618 are the OPTIONS page's (not the title's).
* **logo_demo**: the title never sets the follow flag (0x800EC188), but the logo cards' TObjs take alpha from the
  texture (alpha map 3 at blending 1), so the material alpha track does not hide them; merged meshes mixed two
  MObjs' tracks (the per-joint split fixes it).
* **Bag in battle**: 0x80263BC8 -> 0x80264488 -> 0x80018F88(1, &pocket, battler) (mode r13 - 0x6540, scene 0x38F).
  Pocket table 0x80266918 (6 rows of 0x4C): +0x00 RGB, +0x20 title message, +0x24 / +0x28 field action list,
  +0x2C / +0x30 battle list (0x80017CB8: row + 0x24 + mode x 8); entries 12 bytes (message, code, flags).
* **OPTIONS** 0x80020C9C: windows 0x7F, 0x80, 0x7C, 0x7D, 0x7E, task 0x7B; controller 0x80020618 (row 0..2,
  sound mode 0x80166CC0, rumble = system flag (0, 9), rumble test 0x800F78A4(1, 0, 0xFF, 0x1E)); B restores both;
  a changed rumble flag with a save asks message 0x3D82 (YES / NO at 0x3C, 0xAA) and saves (0x801D0748(7, 2)).
* **Snag / catch order** 0x80213E94: n checks (0..4); thrower 0x801FBAD4 kind 0x12 (row +0x18) load / play+wait;
  0x802087C0 kinds 0x17 / 0x13 / 0x16 / 0x14 / 0x15 = row +0x2C / +0x1C / +0x28 / +0x20 / +0x24 (kind k = +4 (k -
  0xC)): mode 1 plays +0x2C, +0x1C, then +0x28 max(1, min(3, n)) times, then +0x20 when n < 4 (each waited); n < 4:
  +0x24 with the break-out line (table 0x80279E1C by n); n = 4: thrower event 0x57 (wzx_noeffect_damage), line
  0x771F, fanfare 0x3F6.
* **Opening**: opening_demo.fsys / auto_demo.fsys hold one dummy entry: the opening is movie/openingdemo.thp.
* **PC icons**: grid elements 2087..2176 (callback 0x80056084, element -> box / slot table 0x80267518), party panel
  (0x80053ED8), held (0x80056C54) bind 0x80057F94's texture: species field 0x5A = row u32 +0x110 (+0x118 shiny) =
  file id << 16 in poke_body.fsys (archive 0x48A, 64 x 64); Unown: table 0x802676F0 (28 x normal, shiny). Field
  0x5B (+0x10E / +0x116) is the battle face id. Shadow (0x80057DE8): TEV colour TEXC + RASC x RASA, alpha TEXA,
  vertex colour 0x3C 0x0C 0xFF with a = 255 k, k a triangle over 1 s (phase += 1/60; r13 - 0x62AC grid / held,
  r13 - 0x62D0 panel). The left panel (0x80053778) is the 3D model.
* **Strategy Memo**: save section 0x0C: u16 count + 500 (0x1F4) rows of 12 bytes (+0 u16 species | 0x8000, +4 / +8
  u32 of the POKeMON met); 0x8025FF9C appends a species not listed yet (the order met); a debug filler 0x8025FBCC
  appends 1..0xFB and 0x115..0x19B. Page 0x80044630 (list buffer 0x400 bytes, count 0x8025FEE4): windows 0x35 /
  0x36 / 0x3A (10 rows, 27 px) / 0x37 / 0x38 / 0x39 / 0x96 / 0xA1.
* **Move window 0x4C**: name origins (zero-size elements 196-199, callback 0x80010588) at x 87 / 255, rows y 373 /
  401; the name is message 0xE7 (code 0x07 + variable 0x37) drawn by 0x800FB680; the second panel's left cap
  (element 189) at x 380, the type box (192) at 404, PP at 503.

### Front end round 3: the Hyper Mode HP box, the viewer's Shadow sequence, the memo's tabs, the DOL's menu textures (start.dol) - read

`src/colosseum/front/HyperHud3.lua`, `front/ShadowAura3.lua`, `field/Memo2.lua` (tabs), `front/Front1Import.lua` v4 (DOL textures),
`front/BattleFix1.lua` (their sprite rows).

* **The HP box's data** (0x801FE168 -> 0x8011FDC8; the window task 0x800129A8 copies 0x30 bytes from window +0x60 while the
  window's state byte +1 is 0): +0x18 / +0x1A max / current HP, +0x1C / +0x20 EXP, +0x26 the face, +0x28 the gender, +0x29
  the Shadow kind: 0 when member field 0xC2 is 0, 2 when battle status 0x3E is set, else 1. The box opener
  0x80265598(battler, slot, real) forces +0x29 = 0 when real = 0: the intro 0x8020CA98 and the switch-in 0x8021F458 pass
  real = 0x80204A10(battler) (1 only for the player's side), so a foe's Shadow box comes out plain; 50 other callers
  (HP / status / move updates, the reveal's sequence start 0x802084DC) pass 1.
* **The element callback 0x80011EA4**: Shadow-only elements 0x99 / 0x9D / 0x9E (windows 0x45 / 0x46) and 0xA4 / 0xA8 / 0xA9
  (0x47 / 0x48); plain-only 0x9B / 0x9C and 0xA6 / 0xA7; 0x99 / 0xA4 and 0x534..0x537 / 0x53C..0x53F hidden while
  +0x16 = 1. With +0x29 = 2, 0x9D / 0x9E / 0xA8 / 0xA9 (the Shadow body, sprite 11, and frame, sprite 10) are drawn by
  0x8001DACC(window, element, t): t = window +0x06 (+1 a frame, modulo 1200, in 0x800129A8) / 1200.0; TEV stage 0
  TEXC x RASC (vertex colour 255, 64, 64, 255) and TEXA x RASA into REG0; stages 1 and 2 (texture registry id 0x00EF1200
  = common.fsys file 0xEF, type 0x12, "menu004", 128 x 128) SUBTRACT clamped: C0 - TEXC x HALF into PREV, alpha A0
  (stage 2 overwrites stage 1); texture coordinates: tex0 the sprite's rectangle / the atlas size (element +0x5C..
  +0x62), tex1 tex0 + (t, t), tex2 tex0 + (1 - t, t). The party panel's rows (0x80019F6C: elements 0x3B8 / 0x3B9 /
  0x3C3 / 0x3C7 / 0x3C8) use the same draw with their own counter (r13 - 0x6518, modulo 1000 / 1000.0).
* **The member viewer** (0x80109C88, 19 callers: summary, PC panel, memo, trades, ...): viewer +0x0A = 0 (no Shadow id),
  0x87 (the member's flag 0x3E, Hyper Mode) or 0x25; the task 0x8010A88C makes the model with the battle model maker
  0x801DE190 and loads / starts that id as a kind-4 battle sequence (0x801DDD28 / 0x801DA914 / 0x801DA9E8). Effect table
  0x803727C8: 0x25 = wzx_dark_pokemon, 0x87 = wzx_hyper_pokemon, 0xA0 = wzx_dark_pokemon_look. Both sequences: a held
  colour list on the stage (target 1), a held colour list on the POKeMON's model (target 2), six generators of one
  particle bank on the motion row's joints (role 1). 0x8010A010 is the same viewer for a character id (the top menu:
  0x00F70400, then 0x8018F6F4) - not ported.
* **The memo's title bar** (window 0x96's callback 0x80043FA8): tab pictures 0x6D9 / 0x6D8 / 0x6D7 visible only for the
  page's tab (0x80396818 +0x28: 0 / 1 / 2), alpha clamp(256 + 128 sin(2 pi x +0x40), 0, 255); labels 0x10C7..0x10C9 =
  messages 0x3717..0x3719 centred, font colour 0x14 (chosen) / 0x4A. The P*DA bar's title element 0x435 (0x800499BC)
  is hidden when the P*DA's page byte (0x80396A60 +1) is 2.
* **Menu textures made from the DOL** (the window system's set-up 0x80103CD8, from 0x80005990): 0x800EFD3C makes a
  texture object from a GS-texture blob in the DOL's data and 0x800F9378 registers it as file id << 16 | 0x1200:
  0x803156E0 -> 0x031A (156 x 103 RGBA8: the YES / NO window's frame, sprite rows 183-189), 0x803254E0 -> 0x0622
  (186 x 87 RGBA8, rows 341-343), 0x803357E0 -> 0x06F7 (640 x 480 CMPR, row 441: the boot logo picture).

### Front end round 5: Battle Mode (scene 0x395), the memo's zoom bar, the window box fill (start.dol) - read

`src/colosseum/front/BattleMode5.lua`, `BattleMode5Import.lua`, `field/Memo2.lua` (View tab), `FrontEnd.gradientBox`.

* **Scene 0x395** (colosseumbattle_menu): SCENES row callbacks init 0x8005CD88, main 0x80059BDC, exit 0x8005CCD0. The
  top menu's 0x8005CEE8(mode) stores the mode in the Battle Mode save section (0x80129280(0, 0xE): +0x00 mode 0
  colosseum / 1 Mt. Battle / 2 gang / 3 BATTLE NOW, +0x04 style, +0x08, +0x0C colosseum index, +0x10 kind (BATTLE NOW
  difficulty; 4 = gang), +0x14 round, +0x24 + k x 0x1660 the teams, +0x59A8 the registered team) and changes scene.
  The first page (0x8006B5D0): mode 3 -> window 0xAF, else 0xA8. Pages are windows on a stack at 0x803B6D88 (8-byte
  rows window / cursor, index +0x40; 0x80071344 runs the top page, 0x800715BC pushes, 0x800714C8 pops); the main
  loop's jump table 0x802E62B0 is indexed by the page - 0xA8: two choices + Quit; 0xAC (table 0x80267840 + 0x18):
  0xAE / 0xAF / 0xAD / 0xB0 / 0xB9 / back; 0xAE: rows 0-5 colosseums, 6 rules (0xC0), 7 exit; 0xAF: style, mode 3
  opens window 0xBC (labels 0x8026864C, element + message rows) -> +0x10 -> 0xCC, else +0x10 = 4 -> 0xBF / -> 0xB1;
  0xCC / 0xB1 build the battle (0x80069C0C) and ask YES / NO; 0xD1 -> scene 0x397 (toolbattle_menu, the battle),
  r13 - 0x6240 = 1 keeps the page stack for the return.
* **0x80069C0C**: battle row 0x20A + style; 0x8020DF00 a kind by mode / round / colosseum (0x1F / 0x20 / 0x21; Mt.
  Battle 0x1A / 0x17 / 0x18 / 0x3D5; BATTLE NOW one of three by a counter - not ported); the field (ColoImport10);
  trainers from the u16 list 0x802EE618 (count r13 - 0x7EE8): colosseum c round r style s = row c x 16 + s x 8 + r
  (r < 8 asserted), Mt. Battle 0x60 + s x 100 + r, BATTLE NOW two different rows 0x60 + s x 100 + (b - 1), b = the
  byte at 0x80267C54 + s x 32 + k x 8 + (rand & 7); the player's BATTLE NOW team carries one of three name ids (r2 -
  0x7678).
* **Unlocks / champions** (save section 0xE + 0xCBD4 / + 0xCBDB + 2c + s): a fresh save (0x8006B800) opens colosseums
  0 / 1 / 2 / 4; 0x800637B0 sets the champion flag and opens 3 when 0-2 are won in both styles, 5 when 4 is. The
  list's callback 0x8006FEE4: label rows 0x80267EA8 + 0x1C8 (u16 element, u32 message), locked -> 0x3DAA, picture
  rows + 0x218, locked picture 0x26C. Title bar (window 0xBE, 0x80070A9C): title / subtitle by page and mode; help
  lines (0x800704AC, jump table 0x802EE0F0): a word list per page at 0x80267EA8 + offset, indexed by the cursor.
* **Memo View tab**: window 0xA1 = L (up) / R (down) Zoom, C stick Turn; Search is the X button (window 0x96's bar);
  the search rows Name / Color / Type / Order / Cancel are drawn by window 0xCE's shared row callback 0x8003F464 (not
  read further). The member viewer's camera (0x8010AB00): distance = fill x (model size / class divisor) / tan(half
  fov) x the species zoom (0x8025FA20) - the port's FieldSummary17.frame; the smoke's generator scale by class is
  0x801D9950 (round 4), so a class-0 member's smoke / model ratio follows the code on both sides.
* **Window box fill** (element callback 0x80105634, first case): a quad, top edge colour r2 - 0x68B0, bottom edge r2 -
  0x68AC (RGBA), alpha x the element's; the YES / NO window's inner box (elements 130 / 131).

### Front end round 6: Battle Mode's team window, rules, challenge, music; the cursor rule; memo Search / Size; type pictures (start.dol) - read

`src/colosseum/front/{BattleMode6,BattleMode6Import,Rules6,Cursor6,TypePic6}.lua`, `field/Memo6.lua`.

* **Team pages**: page 0xCC (0x8005AEF0) / 0xB1 (0x8005B038) run window 0xDA with (team + 0xB44, team + 4 the origin
  kind, the rule row (0xB1) or 0, 0) and window 0xD6 with (0x3D47, 0x3D49, question 0, y offset -42). 0xDA's element
  callback 0x8006CCC0 switches on the element id: 0xF2C + s face (0x8010B718), 0xF44 + s name (message 0xE7 with the
  nickname, EGG 0x56B / BAD EGG 0x56C, gender message 0xD67 / 0xD68 at x + 0x5C when the element alpha is 0xFF), 0xF4A
  + s level (message 0x41FA; colour top byte 0xFF, middle bytes 0 when 0x800774D4 (level rules) or 0x80076F2C fails),
  0xFC9 origin (0x3D8D / 0x3D8F by arg 1), 0xFCA team name (0x8012AC54, message 0xCF), 0xFCB message 0x3D8B; window
  0xC8's 0x12BC the round line (arg 3: +0 kind, +0x14 round: < 6 0x3D9F + round + 1, 6 0x3DA0, 7 0x3DA1; Mt. Battle
  0x3DA2; then 0x3DA4 + continues (+0x18) after the text width + 0x24). 0xDA's window callback 0x8006DC28: rows
  0x8026858C (8 bytes: frame / face box / mark element) - frame sprite 0x375 (per-POKeMON check 0 fails) or 0x25B (any
  break), face box 0x274 / 0x25C / 0x341 (Shadow, member field 0xC2), the mark element visible only on a break. 0xD6's
  callback 0x8006DAE4: args 0 / 1 on elements 0xE8C / 0xE8D, arg 2 the question on 0xE8A (20 px up when taller than 50),
  element 0xE87 shown with a question, winMove(0xD6, 0, arg 3).
* **Rules** (0x80268940, 0x54-byte rows, 0x80077E50 rows 0..2, else the save's rows): +0 lowest level, +2 highest,
  +4 level-sum cap, +6 fewest members (i16), +8 u32 item mode (0 any / 1 none / 2 banned list), +0x0C identical species
  allowed, +0x0D identical items allowed, +0x18 one byte per ITEMS row (0x802EE458, u16, count r13 - 0x7EF8). cfg + 8
  (the row) = 2 from page 0xAE / Mt. Battle, 0 for BATTLE NOW. 0x80076054(team, rule) returns a message: per-POKeMON
  checks 0x80076398 k 0..5 over the six slots (0x80268940 + 0xFC): 0 legal data (stats <= recomputed, EV sum <= 0x1FE,
  each <= 0xFF; species 0x97 / 0x19A need the obedience flag), 1 field 0xC2 = 0, 2 not an egg, 3 item 0 or (not 0xAF
  and valid), 4 every move a move-table row, 5 valid data; then with a rule row, member rules c 0..2 (r2 - 0x75D0:
  level >= +0, level <= +2, item rule); then team rules k 0..3 (r2 - 0x75C8: level sum <= +4, species clause unless
  +0x0C, item clause unless +0x0D, members >= +6). A slot with species 0 is skipped. 0x800776E4 is the yes / no form.
* **Challenge** (0x8005B5C8: round 0, continues 5; after a battle 0x80063060 with r28 = the result, r29 the mode, r30
  the round): won - mode 0 round 7 -> 0x800637B0 (champion) and the run ends; mode 1 round + 1 = 100 ends (every 10th
  win: coupons 0x8025D164); else 0x80062284 (no member's field 0x7B = 1) -> message 0x3C10 + continues + 1
  (0x8025DB2C); message 0x30DD + window 0xEC: continue -> round + 1 (0x8025DB80) -> scene 0x397, else back to 0xAC.
  Lost - continues 0 -> 0xAC; else 0x3C13 (continues in slot 0x30) yes -> 0x8025DAF4 (continues - 1), the round again;
  no -> 0x44DF. Getters: battle-mode data (0x8006B5A8) +0 mode, +0x14 round, +0x18 continues.
* **Battle music** (0x80069C0C -> 0x8020DF00 = battle setup + 0x0C; 0x8020DD80 plays it instead of the battle row's
  own): mode 0 round < 7 0x1F, round 7 colosseum 0 / 1 / 2 / 4 0x20, else 0x21; mode 1 round < 30 0x1A, < 60 0x17, < 99
  0x18, else 0x3D5; other modes 0x80267C18[counter] (three rows, counter r13 - 0x6248 mod 3).
* **Window box with scanlines** (element callback 0x8006C5D8, window 0xBC's element 2285): the box quad with the
  colours at 0x80268674 + 4 / + 8 (= r2 - 0x68B0 / - 0x68AC), alpha x the element's; then white lines every 4 px,
  alpha 0x38 x the element's / 255.
* **The cursor rule** (window runner 0x801028B0: input mode = (window row byte 1 >> 5) & 7, run-time +0x1A; modes 1 /
  2 -> 0x80102F38, 3 / 4 the window's own callbacks): from the chosen element's x / y (top-left), up / down take the
  nearest dy > 0 with |dx| < 16, left / right the nearest dx > 0 with |dy| < 12; nothing found -> the bands grow by
  16 / 12 (caps 640 / 480) and the search repeats; mode 2 then wraps to the farthest element on the other side
  (bands 16 / 12). Window sounds per set: 0x8005D798(set, k) - k 1 move, 2 decide, 3 cancel, 5 open.
* **Memo Search** (window 0xCE, element callback 0x8003F464; lists 0x802E52C8 + 0x24C: four pointers to 0-ended u32
  message lists Name / Color / Type / Order; state 0x80396818 + 0x158 name, + 0x159 colour, + 0x15A / + 0x15B types,
  + 0x15C order; buttons 0x36E9..0x36ED; help 0x3707..0x370A, OK 0x3711, orders 0x370C..0x3710; no match 0x3712, done
  0x3714). Filters 0x8003D4C8 (colour = 0x8011E1D4 = species row + 0x10C, 1-based Gen 3 colour), 0x8003DC54 (types).
  The rows hold encounter order; Order sorts A-Z / heaviest / lightest / tallest / smallest.
* **Species rows** (common_rel 0x11C bytes, 0x8011E778; ColosseumParty's name-id column = row + 0x18): + 0x0A height
  (feet x 100 + inches; 0x800411FC builds F'II''), + 0x0C weight (pounds x 10), + 0x10C colour. The Size tab shows
  0x371B / 0x371A when the memo entry has flag 0x8000 (seen only).
* **Type pictures** (type table 0x8035B500, 0x2C-byte rows, + 0x02 u16 = sprite row; 0x8010C46C): drawn by
  0x801040F0 at the element's corner - summary info elements 0x13B / 0x13C (0x8009567C; the second only when it
  differs), moves page type boxes (0x80094650).
* **Pages 0xBF / 0xC0 / 0xC1** are the RULES pages (rule-set list, Check rules (window callbacks 0x8006C164 /
  0x8006C0DC / 0x8006F720, digit wheels 0x8006E9A4), the editor), not a member pick - not ported.

### Front end round 7: the window instance's states, open / close animations, sprite loops, cursor objects (start.dol) - read

`src/colosseum/front/{WinAnim7,WinAnim7Import}.lua`.

* **Instance** (0x80104E80, 0xB4 bytes, list at 0x80404ACC + 0x0C): +1 state, +2 the callback's "started" byte, +4 the
  window id, +9 priority (parent's + 1), +0x0A close request, +0x1A input mode ((row byte 1 >> 5) & 7), +0x1C the element
  objects, +0x20 the cursor objects, +0x24 the window's own animation (+0x84 / +0x86 position, +0x88 colour), +0x98 /
  +0x99 decided / cancelled.
* **States** (runner 0x801028B0): 0 -> 1 at once; 1 waits until 0x801070F4 says idle (the window's +0x24 empty and no
  element object with an animation and loop flag +0x46 clear), then 2 (input; mode 0 decides at once); 2 with +0x0A
  set plays sound k 5 and goes to 3; 3 waits idle, then 4 (0x8010474C frees it: callback +0x14 with state 5 first). The
  per-frame callback row +0x14 runs after the animation step (0x801071D0, both lists) every tick.
* **Animation starters**: 0x801080CC(window, anim) sets +0x24 and runs one step at once; 0x801081F8(window, element,
  anim) the element's; 0x80107ED8 / 0x80107E78 test which animation runs; 0x80108518(obj + 0x0C, anim) sets it without a
  step. The window's object moves every element and cursor object (they are drawn after 0x800FE6D0(+0x84, +0x86)).
* **Element objects** (0x80104A94 for every element of the window): +0x50.. the element's rectangle; the SPRITE row
  (getter 0x8005D858 = 0x802E7CE8 + 24 i, count r13 - 0x7F18): +0 u16 (& 0xFFF) the animation started on the object,
  (+0 >> 4) & 3 the texture kind, +5 / +6 i8 the cursor offset, +7 the alpha factor (x / 255), +8.. x y w h, +0x10 the
  texture; the element's own alpha x +7.
* **Cursor objects** (0x80104CA0, on the chosen element and again on every choice change): the element's second sprite
  at the element's x / y + the sprite's +5 / +6, its own w / h, its animation started (the hand's 0x186 bob, the party
  frame's 0x2D pulse, 0x38 arrows).
* **Scale** (0x80108580): about the object's centre (x + |w| / 2).
* **Which windows animate** (callbacks' calls; open / close): 0x41 / 0x109 1 / 7; 0x63 1 / 7 and its slot windows (table
  0x802E4E58: 0x30-byte layouts of six (window, element, x, y)) 0x116 / 0x11A when x > 250 else 0x11E / 0x122; 0x59
  0x5E / 0x62; 0x5A / 0x5F 0x66 / 0x6A; 0x5B-0x5E 0x6E / 0x72; 0x60 0x76 / 0x7A; 0x61 0x7E / 0x82; 0x6E / 0x70 0x56 /
  0x5A; 0x73-0x76 0x1C2 / 0x1C6; 0x77 0x86 / 0x8A; 0x8F 0xFF (only with r13 - 0x62DC set: 0x80054760's 2nd argument) /
  0x103; 0x90-0x92 0x107 / 0x10B; 0x1A 0xBC / 0xC0; 0x1B 0xC4 / 0xC8; 0x25 / 0x26 0xB4 / 0xB8; 0xE7, 0x51, 0x107 0x26 /
  0x2A; the message windows' callback 0x80105A3C (0x0F, 0x10, 0x40, 0x50, 0xE6, 0xE8, 0xE9, 0x10C) 0x22 (0x40: 0x26) /
  0x2A. Before a Battle Mode battle 0x80062948 / 0x80063060 fade 0xDF and 0xBA with 0x1C6 and wait for 0xDF.
  Battle Mode's bar 0xBE (callback 0x80070318): 16 rows (u16 element, u32 kind) at 0x80267F68, the kind's (open, close)
  u16 pair at 0x80267EA8 + 4 kind; window 0xBC (0x8006D98C): kind 3 (6 with argument 0 set, then the window at x 0x152)
  on every element.
* **Window 0xEC** (0x80063060): flags 8, moved to (r13 - 0x7F00, r13 - 0x7EFE); element 4387's callback 0x800638F4 ->
  0x80063AD4: the gradient box (r2 - 0x76D8 / - 0x76D4) + white lines every 4 px, alpha r2 - 0x76CC; choices 0x3D29 /
  0x3D2A with sprite 188 as their cursor.

### Front end round 8: the double battle's target picker, the move window's info box (start.dol) - read

`src/colosseum/front/Target8.lua`, one line in `battle/BattleRules.lua` (R.targets).

* **The move choice** (0x80264D58): the move window (0x800117BC: window 0x4C, or 0xF7 in battle kind 16) returns a
  slot; 0x80010128 / the same code inline refuse a move with messages 0x75FD..0x7600 / 0x76BB / 0x7661 (wait 0x40
  frames, 0x801F000C); then 0x8022B2CC(user, move, side, picker 0x8026503C, 1, 0, -1).
* **0x8022B2CC** switches on the move row's target byte (+0x03, read by 0x8011BEB4 kind 5; jump table 0x8039A2F4):
  kind 0 asks the picker when 0x801F2654(0, 0, user, 1) - every living battler but the user, foes and partner - is
  at least 2 (else 0x801F2598 picks); kinds 1 / 4 / 6 / 7 take accessor 0x0F (the foe across; 0x0E when it is down),
  2 / 5 the user, 3 0x801F2598(0, 1, 2). Its Follow Me (status 0x4D) and Lightning Rod (ability 0x1F, Electric moves)
  redirection runs only with the 8th argument set (not at choice time).
* **The picker 0x8026503C**: three 8-byte entries at +0x04 / +0x0C / +0x14 = the HP box windows (0x801F76B8 kind 3)
  of accessor 0x0F (the foe across), 0x10 (the other foe), 0x0E (the partner), 0 for a fallen one; +0x1C = 0; byte
  +0x20 = 3; +0x21 = (battle kind == 16) (0x801F18DC). It runs 0x80011288 and maps 0 / 1 / 2 back to the battler;
  0x8001120C(1) closes. The ball's picker 0x80264ADC (from the bag's ball step 0x80264488, unless 0x801F7EF0) has the
  two foes only (+0x20 = 2) and refuses a POKeMON without the Shadow field (0xC2, 0x8011FC74): message 0x7716 while
  value 0x99F (0x801906A0) is 0, else 0x7702, wait 0x40 frames, pick again.
* **0x80011288**: kind 16 runs window 0x104 (button pictures 944-946); else window 0xFF: its four elements 0x1258 /
  0x1259 / 0x125A / 0x125B (sprite 947, menu003, the 30 x 32 arrow; the first two mirrored) belong to the HP boxes
  0x47 / 0x48 / 0x46 / 0x45; all are made unchoosable, then each entry's box's arrow choosable (0x8005D8F8: element
  flag 0x80, which the default mover 0x80102F38 also tests); the first choice is 0x125A when choosable (0x80102138),
  else 0x125B, else the window's first; the runner (window row byte 1 0x24: input mode 1, no wrap) returns the element
  -> the entry index, or -1 (B). Element callback 0x8000E204 shows an arrow only while it is choosable AND the window's
  current choice (0x801022B8); the window's callback (0x8000E28C) is empty; sprite 947's row animation 56 slides it
  (a loop). No camera call, no name text.
* **The move window around it**: 0x800117BC starts with 0x801080CC(window, 0x1E) (colour white) and ends with 0x20
  (colour 0x808080FF at once): the move window stays drawn, dimmed, while the picker runs.
* **The info box** (window 0x4C): element 194 (0x80010294) draws message 0x197 ("/") centred and the two PP numbers
  (message 0xD2, variable 0x34); for move 0x164 (SHADOW RUSH) or none message 0x2BE1 ("--") twice, for 0x165 ("????")
  0x2B6D. Element 195 (0x8001047C) draws a SPRITE through 0x801040F0: the slot's +0x0C (the move's type picture: the
  type table's row +0x02, as the summary), none for 0x164, sprite 0x5D (the ??? type's) for 0x165.
* Windows 0x100-0x103 (sprite 943 frames at four places) are never opened; 0x4D-0x4F / 0x52 are lists with Japanese
  debug labels (not used by the picker).

### Front end round 9: Battle Mode element animations, the question tab, Check rules, CONTINUE, coupons, coupon marts, OPTIONS (start.dol) - read

`src/colosseum/front/{BattleMode9,BattleMode9Import,Coupon9}.lua`, `WinAnim7.lua` (BM9), `Options2.lua`.

* **0x80070D84(window, list, n)** (every Battle Mode page window's per-frame callback; skipped once +2 "started" is set): state
  0 (open) / 3 (close): the listed (u16 element, u32 kind) rows get the kind's animation (0x80267EA8 + 4 kind: u16 open, u16
  close; kinds 0..11); then every other element object without a running non-loop animation gets the kind by its place (+0x50
  x < 300: y < 100 3, < 200 4, else 5; else 6 / 7 / 8), set without a step (0x80108518); cursor objects 0x1CA / 0x1CE (alpha
  over 8 frames). Lists: 0xD6 0x8026860C (8), 0xC1 0x80268414 (2), 0xC0 0x80268378 (2), 0xBF 0x802681B4 (16), 0xB3 0x80268184
  (6), 0xAE 0x80268120 (11), 0xAC 0x80267FE8 (17); the others pass none. Kinds 3-8 slide 200 in from their side and fade (10
  frames + 10 held), kind 0 / 1 move 100 down from above, kind 2 200 up from below.
* **Page order**: 0x80071344 runs the top page's window with 0x801026A4 (open, input, close until idle) and returns; the next
  page is pushed afterwards (0x800715BC). Dolphin: the bar 0xBE closes and opens again with the page (its 16 rows, kinds 0-2).
* **The bar's question tab** (element callback 0x800706C4; jump table 0x802EE20C by page - 0xA8): message r13 - 0x622C, kind
  r13 - 0x6230: 1 = pieces 0xEF6 / 0xEF7 / 0xEF8 + text 0x808, 2 = 0x937 / 0x938 / 0x939 + text 0xEF9; the middle piece's
  width (+0x54) = the text width - 0x20, the right piece's x = the middle's x + that; 0x809 is never shown; page 0xB1 asks only
  when the registered team passes the rules (0x800767B8). Titles (0x80070A9C, table 0x802EE31C): r13 - 0x6238 title on
  element 0x89B, r13 - 0x6234 subtitle on 0x93E; 0xC0 / 0xC1 by the save's mode (0 -> one title, else by the rule row).
* **Check rules** (page 0xC0, 0x8005B9F8): window 0xC0 with a copy of the rule row (0x80077E80); 0x80077BD0 = rule rows 0..2
  are read only (no row bars, A / B jump to 0x9D2 and leave; 3 = the banned item list 0xB4 only in edit mode). Callback
  0x8006F720: label / value words from (element, message) rows at 0x80267EA8 + 0x3DC (26); the chosen value's frame element
  per row byte (+0x0C, +0x08 0 / 1 / 2, +0x0D, +0x0E, +0x0F, +0x10); in mode 0 the digit wheels (0x8006E9A4) and the level
  words are replaced by one message; the unlimited word when the sum cap >= 6 x the highest level.
* **CONTINUE** (page 0xAD, 0x80059F20): window 0xC8 (callback 0x8006DC28, elements 0x8006CCC0 as 0xDA's, own ids: faces 0xE5C,
  names 0xE74, levels 0xE7A, 0xE80 colosseum by index (seven ids), 0xE81 style after 0xE80's text, 0x12BC the round line,
  0xE83 origin, 0xE84 team name, 0xE85 the name label) and window 0xD6 with its question + two choice words.
* **Coupons**: 0x8025D164 = base (r2 - 0x5048) x factor (r2 - 0x5044) ^ (team members on the u16 list at r13 - 0x7974) x
  (mode 1: 0x8039A664[min(10, (round + 1) / 10)], else 0x8039A648[min(6, colosseum)]), truncated. 0x80063060: a won final
  round (mode 0, round 7) sets the run's coupons (+0x59A4, 0x8006ADB4), a Mt. Battle win adds; state 5 shows the obtained line
  (sound 0x3CC); page 0x105 (0x8005C740) clears them and asks to save them (0x801293FC: +0xA88 and, for a gain, +0xA8C).
  Save fields 0xD = +0xA88 (coupons), 0xE = +0xA8C (the total, the rank picture's).
* **Marts** (0x8002D91C): the mart table word (pocket_menu's REL: u8 message set, u8 flow, u16 start); flow 0 window 0x62
  BUY / SELL, 1 buy only (0x8002CE6C), >= 2 the coupon exchange (window 0x83 EXCHANGE / PRIZE LIST / INFO / EXIT; 0x8002C408 /
  0x8002C284). Window 0x60's callbacks read the flow (argument + 0x1C): 0 / 1 money (0x8002ACB8, field 0xC), 2 and 4+ coupons
  (field 0xD) + the rank picture (0x8002AB40, field 0xE against 0x802E61D8), 3 the GBA's. Messages: a 0x3C-byte row per
  message set at r13 - 0x79E4 (set at run time; not found on the disc).
* **OPTIONS** (0x80020C9C): element 1326 (0x800205C8) draws r13 - 0x7FA0[0]; window 0x7B's element 1310 (0x80020BA0) draws
  sprite 0x192 at the chosen values' boxes (1317 / 1316 by 0x80166C74, 1314 / 1315 by the rumble flag 9); windows 0x7D / 0x7E
  hide by the sound mode (0x80020B34 / 0x80020ADC: element flag bit 2); the row bars 1297-1299 pulse (0x8002092C ..: scale 1.1
  + 0.1 sin) on the chosen row; the help line (0x80020EA4) is 0x802E4EF0 + 4 row while OPTIONS runs.
* **Message windows** (0x80106D3C(kind, message, ..), jump table by kind 0..9): windows 0x40, 0x0F, 0x10, 0x40, 0x50, 0x51,
  0x10C, 0xE6, 0xE8, 0x107; Battle Mode and the top menu use kind 2 = window 0x10 (elements 117 / 120 the box fill 0x80105634,
  118 / 119 sprite 189, 121-128 the frame sprites 183-187, text element 129).

### Front end round 10: the Battle Mode VS card (window 0xBA, scene 0x397), the windows' blend kinds (start.dol) - read

`src/colosseum/front/{Vs10,Vs10Import,PlusMenu10}.lua`, `Front1Import.lua` v11, `BattleMode5.lua`, `Options2.lua`.

* **Scene 0x397** (toolbattle_menu, archive id 0x5E0; SCENES row: init 0x80075A34, main 0x8007581C, exit 0x800757F0): init
  loads the archive with the camera file 0x1082 (cam_menu_bg01; 0x80176E0C) - the scene's 3D background is the archive's
  model menu_bg01. Main: 0x8005E750 (window 0xDF, then window 0xBA mode 0 = the pre-battle card), 0x80063D14 (the member
  pick pages, returns 0xC4 / 0xC6 - not ported), 0x80069A60 (the battle), 0x80062948 (after the battle: window 0xBA mode
  1 = the results card via 0x80061028(1), then the challenge flow 0x80063060). Window 0xBA is opened nowhere else (all
  call sites: 0x8005E750, 0x80061028, 0x80062948, 0x80063060) - story battles never show the card.
* **The card's state** (struct 0x803A9A60; +0x00 the battle-mode data, +0x04 mode 0 / 1, +0x0C + side x 8 the trainer
  picture handles, +0x2C / +0x30 pictures loaded / wanted, +0x38 state, +0x3C the frame's seconds, +0x40 / +0x44 the
  bands' delays, +0x48 / +0x4C their x, +0x50 / +0x54 their targets, +0x58 + side x 0xB4 per side: 6 u16 box countdowns,
  6 timers (+0x0C), 6 delays (+0x24), 6 x (+0x3C), 6 targets (+0x54), HP values (+0x6C / +0x84 / +0x9C, mode 1); +0x328
  + side x 0x0C the trainer panel's delay / x / target; +0x358 .. +0x364 mode 1's two picture scales; +0x3B4 / +0x3B8
  timers; +0x3BC the card's song; +0x3C4 the foe's name string). Window callbacks: +0x04 0x8005E690 (from state 3 on, the
  window's decide / cancel input 0x80102ED4 ends the card; state 100 = done), +0x08 0x8005DFC8 (the frame). States
  (mode 0): 0 / 1 wait for the trainer pictures (0x80069048; 0x800626CC loads them), 2 the slides (0x80060A28) until all
  settle, 3 the hold (r2 - 0x773C seconds), 10 while the song plays (0x801666BC), 11 the close animation 0x1C6 on the
  window (colour to transparent over 20 frames), 100. Mode 1: 2 -> 4 (the HP bars move, rate r2 - 0x7738) -> 5 (hold r2 -
  0x7734) -> 6 (the result pictures scale from r2 - 0x7730 to 1) -> 7 (hold r2 - 0x7724) -> 8 -> 9.
* **Set-up** 0x80061F6C(battle-mode data, mode): the slot order 0x8005FFE4 (per side six data-slot numbers: style 0 the
  table 0x80267AF8, style 1 0x80267B88, by the side's member count - 1, six u32 per row; four trainers count up), the
  slides 0x80062334 (side 0 starts at +x r2 - 0x76E4, side 1 at r2 - 0x76E0; box delays by column from the six floats r2
  - 0x76FC .. - 0x76E8, mirrored for side 1, stored at the data slot; trainer panels delay r2 - 0x76DC; band 0 starts at
  r2 - 0x76E0, band 1 at r2 - 0x76E4), the song: mode 0 the u32 0x802ED958[round], mode 1 0x802ED978[round mod 10], else
  0x3CD, played through 0x80165A20 (the music call). A slide step (0x80060A28): delay counts down first; then step = (r2
  - 0x770C) x (target - x) x dt clamped to +- r2 - 0x7708; snapped when the rest is within the step or below r2 - 0x7710.
* **The battle-mode data getters** (0x8006B5A8): +0x00 mode (0x8025D9A8), +0x04 style (0x8025DA88; 2 = four trainers),
  +0x08 (0x8025DAD0), +0x0C colosseum, +0x10 kind (0x8025D9CC; 4 = gang), +0x14 round (0x8025DBB0); 0x8025D89C(side) the
  side's member count; 0x8025D28C / 0x8006B09C the side's trainer.
* **Elements** (one callback 0x8005E7F0, a switch on the element id): the colosseum's name pictures 3057-3070
  (0x80060EF4(index): shown when the index is the battle-mode data's colosseum; colosseum 5 shows index 3's; Mt. Battle
  mode shows only index -1, element 3061), the round line 4246 (0x80060434: mode 0 messages 0x3F39 + number up to round
  5, 0x3F3A, 0x3F3B; mode 1 0x3F3C + number; centred), the bands 3071 / 3072 (x + their slide), the VS picture 3226 (no
  work), per layout and side the face (0x8006106C: visible per 0x80061D34 - layout 0 = three boxes when the side has fewer
  than four members, layout 1 = six, layout 2 only with four trainers; x + the data slot's slide; the face of the data
  slot (0x80069A08 -> 0x8010B9E8); then the box picture by the slot's countdown (u16 sprite rows r13 - 0x7F10; the
  countdown drops every r2 - 0x76FC seconds during state 3, only for a slot with a POKeMON); then sprite row 0x40 at -8,
  -8), the HP bar / box / bar elements (mode 1 only), the trainer picture 3538 / 3539 (0x80061454: the handle's texture
  over the element, x + the trainer panel's slide), the name lines 3534-3537 (0x800615F4 / 0x800617E0: side 0 message
  0x30E2 with the team's name in its box; side 1 the class (0xCF) over the trainer's name (0xCE); gang texts differ),
  the result pictures 3540-3543 / 4140 / 4141 (0x80060D70, mode 1). Window 0xDF's element 2214 (0x800608C4) draws the
  object at +0x36C when it holds a texture (nothing is stored there on this path).
* **Trainer pictures** (0x8025D364(side, which)): the side's trainer row -> its u32 +0x10 (= the battle model byte +0x13,
  one based) -> a 0x14-byte row of toolbattle_menu's REL (table address in r13 - 0x7A1C, set by that REL; rows keyed by
  the model number): +0x04 the left picture, +0x08 the right one (0 -> 0x0F991200), +0x0C / +0x10 the small ones; values =
  file id << 16 | 0x1200 in chara_big.fsys (0x5C3, 200 x 150) / chara_small.fsys (0x5C4, four trainers). 0x800626CC asks
  side 0 for the right picture, side 1 for the left one.
* **The windows' blend kinds** (every window): the element row's byte 0 bits 4-5 go to the element object's +0x74
  (0x80104A94 at 0x80104B4C); the object draw 0x80108C14 sets the blend by it through 0x800DA4C4 (type table 0x8031459C,
  factor table 0x803145A8): 0 = BLEND src alpha / inverse src alpha, 1 = BLEND dst colour / zero (multiplied), 2 = BLEND
  src alpha / one (added). Elements with kind 1 / 2: OPTIONS' row bars (0x80), the VS card's bands (0xBA), the save
  summary's frame (0x16 / 0x28), the Snag List pages (0x25 / 0x26), the party / summary top bar (0x53), the memo's bar
  (0x96), the P*DA's bottom lines (0x9A), the Battle Mode rules pages (0xC0 / 0xC1) and others (0xAC, 0xB4, 0xE4). The
  colour stage (TEV) under kind 1 is not read: the port takes the picture towards white by its alpha.

### Front end round 11: YES / NO default rows, the Battle Mode results card (window 0xBA mode 1), the member pick pages (start.dol) - read

`src/colosseum/front/Res11.lua` (new), `BattleMode5.lua` / `BattleMode9.lua` (question defaults), `Vs10.lua` (hooks).

* **The YES / NO helper 0x8001E074(kind, x, y, onNo)**: kind 0 -> window 0x11, 1 -> 0x12, else 0x44 (0x7F = the OPTIONS
  on / off rows); x / y >= 0 move the window (0x80102868); the 4th argument becomes the cursor's first row (any non-zero
  -> 1); the window runs modally (0x801045A8 / 0x801043A4) and returns the row (0 = the top one: YES) or -1 (B, the
  window's +0x99 flag). The row given reaches the window instance through 0x801026A4 -> 0x80104E80 (+0x94 page = 0,
  +0x95 = the row). Callers by message (structure only): the top menu's NEW GAME questions (0x3C3A / 0x3C35) and
  CONTINUE (0x3C22) pass 1 (NO); the OPTIONS page's save question (0x3D82) 1; the end-of-story save loop (0x444C) 0, the
  card overwrite (0x3C02) 1; the PC's save scene 0x80038A0C: 0x3C01 0 then, for a card file from another game, 0x1B60 1;
  Battle Mode 0x80059BDC / 0x80063060: 0x44C2 1, 0x44B1 0, 0x3C03 0, 0x3D54 1, 0x3C23 0, 0x44EC 0, 0x44E3 (give in) 1,
  0x3C13 (continue?) 0, 0x44DF (quit?) 1, 0x3C0F / 0x3C41 (lose the prizes?) 1; the teach / forget / name / item
  questions 0 (0x426B, 0x4243, 0x4242, 0x2EF6, 0x2B66, trades 0x43DE). The OPTIONS rows (kind 0x7F) pass "the current
  value is the first one" so the cursor starts on the current value. Window 0x12's helper 0x8001E184 (the e-files' and
  the field's YES / NO) always starts on row 0. The PC release question (0x8005D3D0(1), window 0xA7) maps its argument
  through the two-entry table at r2 - 0x7768 (0, 1): row 1 = NO. CONTINUE BATTLE? (0x30DD) uses window 0xEC with no
  row pointer: the window's remembered row, else 0.
* **The results card (window 0xBA mode 1)**: 0x80062948 after the battle -> 0x80061028(1) -> set-up 0x80061F6C(data, 1):
  the slot order and slides as mode 0 (0x8005FFE4 / 0x80062334; every box countdown 0: open), per side (four) and data
  slot (six) the HP bar's value +0x6C = max HP (0x8011F15C), target +0x84 = the HP left (0x8011F188), base +0x9C = max
  HP (an empty slot 0 / 0 / 100: r2 - 0x76F4); the song = sound row 0x1E (0x80165A20). The two result pictures' scale
  pairs +0x358 / +0x35C and +0x360 / +0x364 start 2.0 (r2 - 0x7730), target 1.0 (r2 - 0x7710). Frame callback
  0x8005DFC8 mode 1: state 2 (the slides) -> 4: value -= base x dt x 0.5 (r2 - 0x7738) down to the target, until every
  bar is there -> 5: hold 1.3 s (r2 - 0x7734, timer +0x3B4) -> 6: scale += clamp(2.0 x (target - scale) x dt, -2.0
  (r2 - 0x772C), 2.0), snapped within one step; |scale0 - target| <= 0.01 (r2 - 0x7728) -> 7: hold 6.0 s (r2 - 0x7724) ->
  8 -> 9 (the window's done byte; no close animation). Input 0x8005E690: mode 1 from state 7 on (mode 0 from 3).
* **Mode-1 elements** (0x8005E7F0's switch): faces as mode 0 (0x8006106C, countdown 0); the frame elements
  (3513.. = face + 3) hidden; the HP bars (face + 6: 0x80061A2C, mode 1 only, the layout's visible slots): the element
  hidden, sprite 788 drawn at the element + the slot's slide, then the fill 0x80061240: GX quad from (3, 4) (r13 -
  0x7F08 / - 0x7F06) to (3 + f x (w - 3), h - 4), f = value / base, colours by f: > 0.5 green, <= 0.5 yellow (r2 -
  0x7738), <= 0.2 red (r2 - 0x76F8), the top vertices 2 darker per channel, alpha = the window's; the fainted box (face
  + 9: 0x80061BBC) from state 5 on when the target is 0; the result pictures 0x80060D70(el, side, kind): result code
  0x801EF634 2 / 5 -> kinds (0, 1), 3 / 4 -> (1, 0), else (2, 2); an element shows from state 6 on when its kind is the
  side's, scale = the side's scale (object +0x68 / +0x6C), alpha byte +0x67 = 255 x (1 - (scale - 1)). Elements: 3540 /
  3542 kind 0 (WIN, sprite 743), 3541 / 3543 kind 1 (LOSE, 744), 4140 / 4141 kind 2 (DRAW, 852 of menu_071).
* **The member pick pages** (0x80063D14, after the card, before the battle 0x80069A60; not ported): state word at
  0x803A9F08: 0 runs window 0xC6 (row 0 -> state 2 = window 0xC7, row 1 -> state 1 = window 0xC5, else 3 = done), 1
  window 0xC5 (row 0 keeps a flag at +4, else 0x8025D744(0)), 2 window 0xC7; then 0xC6 and 0xDF close. Window 0xC4 holds
  both sides' panels (menu_047: per side a 306 x 34 name bar with six 18 x 18 marks (sprites 704 / 705), a 310 x 134 box
  with six 40 x 40 faces, the type / gender / level pictures 706-712 and the name / level text rows). The pages' own
  callbacks (the choosing itself) are not read yet.
* **The gang (four-trainer) layout**: elements 3073-3224 (four rows of six: face 42 x 42, frame 58, bar 57 x 11, box 49
  x 51, fill 53 x 7 (sprite 429), a 71 x 75 chara_small picture, a 162 x 18 name and a 110 x 22 class line per trainer),
  0x80061D34 layout 2; the port's Battle Mode has no four-trainer battle, so the layout is not drawn.

### Front end round 12: the Battle Mode member pick (0x80063D14, windows 0xC4-0xC7) (start.dol) - read

`src/colosseum/front/Pick12.lua` (new), hooks in `Vs10.lua`, `BattleMode5.lua`, `FrontEnd.lua`.

* **The loop 0x80063D14** (after the card, state word 0x803A9F08): plays sound row 0x1E's music, clears the pick state
  (0x800054F4), per side resets the order (0x8025D744), loads each side's GBA link data when connected (0x8008AB4C /
  0x8008AB20); state 0 runs window 0xC6 (row 0 -> state 2 = window 0xC7, row 1 -> state 1 = window 0xC5, else 3); state 1
  runs 0xC5 (row 0 = side 0 done flag +4, else 0x8025D744(0)); state 2 runs 0xC7; state 3 hides 0xC6 and 0xDF and returns.
  A lost GBA link (+0x10000 - 0x31A8 cleared) shows the GBA messages 0x44DC / 0x44E7 instead.
* **Input 0x800676EC** (windows 0xC5 / 0xC6 / 0xC7): pad 0 held R (0x20) in state 0 + a member button -> +0x0C = that member,
  window row 0 (the stats window 0xC7 while the button is held); else 0x800679C0(window, state != 0). Every frame
  0x8006905C (all done?) ends the window with row -1.
* **0x800679C0** per side (from side 1 when the argument is 1): side done -> skip; a GBA controller (0x8025D9F0 1 / 2) ->
  0x800681B4 (not read); side 1 when it is the computer -> a timer (+0x10000 - 0x31B4) adds the frame time until 0.8 s
  (r2 - 0x76B4), then "presses" the next word of 0x802EDB64 (0x1, 0x8, 0x800, 0x4, 0x2, 0x400); a pad -> the pressed
  buttons: L (0x40) takes the last pick back (0x8025D584) with sound 0x25 when it changed; one of 0xC0F -> member index by
  LEFT 0x1 = 0, UP 0x8 = 1, Y 0x800 = 2, DOWN 0x4 = 3, RIGHT 0x2 = 4, X 0x400 = 5 (only below the side's member count) ->
  0x8025D644(side, k): refused (-1) when the count is full or k is picked, else appended (trainer +0x08 + 4 n, count +0x20);
  then sound 0x3C3 and the slot's slide value (5 - slot) x 24 (+0x10000 - 0x3274 + side x 0x30 + slot x 4; target +0x18 = 0).
  Side 0 full (count = min(0x80077DB8, member count)) with its last slide at 0 -> the window's row 1 (the question).
* **0x80077DB8** (how many): rule config 0x80129280(0, 0xE): +0 = 2 and +8 = 0 -> 6; else +4 = 0 -> 3, 1 -> 4, other -> 2.
* **0x8006905C**: sides 1.. are done when full with the last slide at 0; side 0 only by the question's first row; true when
  every side is done.
* **The slides** (0x800693A4, each frame, 4 sides x 6): step = 8 (r2 - 0x7690) x (target - v) x dt, clamped to +- 8; snapped
  when the rest is within the step or below 1.0.
* **Window 0xC6** (element callbacks 0x80065940 / 0x80065838 / 0x80065730 / 0x80065628 per panel -> 0x80065A48, a switch on
  elements 0xB3B..0xBF0; panels: top left side 0, top right side 1, the bottom two only with four trainers): the name line
  0x800688C4 (message 0x30DC with pad + 1 (0x34) and the trainer's name (0x37); 0x30E6 for a computer panel 2), the outline
  marks 704 visible for slots below the count to pick, the filled marks 705 (0x80068794) visible for picked slots at x + the
  slide, alpha 255 - 2 x rest (r2 - 0x7698 / - 0x7694), faces (0x8010B9E8), the item mark 712 (0x800689FC: member field 0x82
  non-zero), species names (0x80068DBC), levels (0x80068BB0), the box 702 tinted by the pad colour (0x802ED9F0, 3 bytes a pad),
  the button pictures 706-711 and the frame 3055 (sprite 701) only for a GameCube pad (0x8025D9F0 = 0). Title elements
  4247-4260 = the colosseum pictures by 0x80060EF4 (as the VS card); 4261 = message 0x3C1E with the count (0x2F) or 0x3DB4 by
  the battle-mode data's +0x08 (0x8025DAD0; its meaning not read).
* **Window 0xC5** (callback 0x80064378): element 2696 a GX quad (0x80063AD4; colours r2 - 0x76D8 / - 0x76D4, alpha x the
  window's), 2718 message 0x3C1A, rows 2719 / 2720 (messages 0x66 / 0x30DB), the frame sprites 183-188.
* **Not read**: window 0xC7's callbacks (0x80069220; stat labels 0x30D5-0x30D9), window 0xC4 (0x80069664: a copy of the panels
  without callbacks), 0x800681B4 (the GBA pick), the per-panel flag +0x154.

### Battle sequences record by record, their timing, effect commands, a move's order (start.dol) - read (fx round 1)

`src/colosseum/battle/fx/WzxWalk.lua` (the walk), `Fx1Import.lua` (import), `SeqPlayer1.lua`,
`MoveFx1.lua` (run time), `MotionRate1.lua`, `KoOrder1.lua`. Corrections to rounds 32 / 33 / 35
marked.

* **The walk** (0x801DC014): every body size is in the code - all 1,098 wzx files of the USA disc
  walk to their last byte (7 are a header with no records). Record header 0x801DC46C: mode +0x68 = 1
  -> 0x6C bytes, else 0x70; mode 2: +0x6C = the id of an earlier record whose GPT1 bank this one
  SHARES (**correction**: round 33 took +0x18). Run-time copy: +0x08 = file +0x10 the ANCHOR record
  id, +0x0C = +0x14 the ALIGN key, +0x10 = +0x18 the TIMING key, +0x14 = +0x1C the key count, +0x1C
  = +0x60 flags, +0x20 = +0x08 the JOINT slot, +0x28 = +0x0C the ROLE, +0x2C.. the key times.
  Sequence head (0x801DC5F0): +0x0C the battler's MOTION, +0x10 mode (1: 0x10, 2: 0x14, else the
  camera DAT of +0x14 bytes at the 32-byte boundary at or after +0x18).
* **Bodies by type** (0x80372760): 1 a value (0x0C; value mode 3 + 8 x +0x04); 2 a model scene
  (DAT at (body + 0x43) & ~31, size +0x1C); 3 a particle bank (0x10 bytes, 0x14 when +0x0C = 3,
  then the bank of +0x08 bytes unless shared); 4 an effect command (0x801364A8: +0x00 kind 0..12,
  +0x04 a time, data from +0x0C; kind 0 a colour list (below); 1 / 3 a DAT of +0x4C bytes at (D +
  0x73) & ~31; 2 0x1C bytes; 4 a DAT of +0x10 at (D + 0x37) & ~31; 5 a DAT of +0x34 at (D + 0x5B);
  6 a DAT of +0x38 at (D + 0x63, - 4 when +0x3C = 1); 7 a DAT of +0x2C at (D + 0x53); 8 / 9 lists
  of 0x10-byte rows (only modes 2 / 3 have a size in the code); 10 0x28 bytes; 11 a DAT of +0x00
  at (D + 0x37); 12 a DAT of +0x10 at (D + 0x3B, - 4 when +0x14 = 1)); 5 a SOUND (0x0C, 8 when
  +0x04 is 1 or 2); 6 a small command (8). On the disc: 5,320 records - type 1: 691, 2: 545, 3:
  1,594, 4: 1,068 (kind 0: 955, 12: 39, 11: 30, 8: 15, 5: 14, 9: 13, 1: 2), 5: 1,322, 6: 100.
* **When a record starts** (0x801DC310): an anchor record -> its start + its key [TIMING]; no
  anchor -> the battler's motion row timing word [TIMING] (the 0xD4-byte rows, +0x0C + 4 k); then
  minus the record's own key [ALIGN]; the earliest start is moved to 0 (0x801DC28C). The sequence
  clock (0x801DB988) counts ticks (0x800D3088); a waiting record starts when the clock reaches it
  (0x801D84F4: visual types 2 / 3 / 4 only when the sequence flag 0x2000 or the handler's +0x18 bit
  0 is set); the sequence plays while a record waits or runs or the clock is before the motion
  row's timing word of role 2 (0x801DB3F8: role 1 = word 2, role 2 = word 3, 3 = word 0, 4 = word
  1).
* **Type 3** (0x801D8B38): starts ONE generator - body +0x00 - of the bank (0x801190DC; flags body
  +0x04); **correction** to round 35, which started every descriptor no program starts. Placed by
  the role (+0x0C, jump table 0x80372680): 0 the character's position and scale, 1..7 the joint of
  the battler's current motion row joint word [JOINT] (0x801D97F0; slot 0x10 = the last joint) with
  position / scale / turn combinations (0x801D8E48, **not ported**); flags bit 0 attach to another
  record's model.
* **Type 4 kind 0** (0x80137780 parse, 0x8013AB60 keys, 0x8013AD9C step): D + 0 the target (0 =
  the SCREEN FILTER 0x80168408 "filterStart", else the battler's model colours 0x8013B268), +0x04
  the key count, +0x08 mode (1 / 2: no flags word), +0x0C flags (4: no colours -> 0x7F, 1: alpha
  from the words), keys of 0x10 bytes: two colour words (low byte red .. high byte alpha) and a
  length (-1: hold their mid colour). A key runs its first colour to its second over its length,
  then the next; past the last the last second colour stays. Model colours use 128 as unchanged
  (moves dim the user 128 -> 45 and back).
* **Type 5**: body +0x00 a sound id of the field's sound table (0x80166AB8, r13 - 0x7874).
* **A move's order** (0x8020955C): the move's effect id (+0x1C) -> a 0x14-byte class row
  (0x8035C430; +0x0C / +0x10 two functions). The default class (0x80211040): load kind 1 on the
  attacker and kind 2 on the defender (0x80208750 -> 0x801DDD28), start the attacker's and WAIT
  until it has played out (0x802085C4 wait 1: 0x801DA94C each frame, 0x801DA8C4), then start the
  defender's without waiting. Move field 5 (1 / 4 / 6) on a later hit: the defender's only. Other
  classes (0x80210B08 / 0x80210EC8 / 0x80210E5C / 0x8020FAC0 ...) are **not read**. Self / status
  moves have only a kind-3 sequence (wzx_*_special): who plays it is **not read**.
* **Battle models' motion rate** (0x801DF070): the clip from frame 0 at 0.5 a tick (0x800EC9DC,
  r2 - 0x52D8); the motion rows' timing words are ticks (an attack's end mark 250 = clip frame 125).
  **A tick is one 60 Hz VI field** (cbfx7, from code): the frame loop 0x800D3634 sets the frame step
  (struct r13 - 0x5DA0, +0x54) = VIs elapsed (+0x4C, counted by the retrace callback 0x800D3F5C) since
  the last frame, waiting until at least +0x58 have passed (set by 0x800D3074: 1 or 2 depending on mode,
  2 in battle). 0x800D3088 returns that step, and the sequence clock 0x801DB988 adds it each frame.
  **Colosseum's battles draw at 30 fps**: a Dolphin frame dump has one picture every 2 VIs (MEASURED,
  cbfx7: audio dump 10.84 s = a 1300-poll movie = 650 VIs = 325 dumped frames). Count a dumped frame as
  2 ticks. With that, the rate above checks out against Dolphin: EARTHQUAKE's ring (word 130) shows
  64-76 dumped frames (128-152 ticks) after ESPEON's attack motion starts, and its 19-frame ring clip
  is visible 19 dumped frames (38 ticks, 0.5 a tick). Earlier "2x fast" notes (cbfx5/cbfx6) counted
  dumped frames as ticks.
* **The HP bar's drain** (0x80011CF0, from the HP update 0x80226914): old HP, length = |old - new|
  x 100 / max HP frames (at least 1), time 0; 0x800129A8 adds 1 a frame until time > length;
  0x80011EA4 draws old + (new - old) x time / length.

### Doors and small sets, billboards H / R, bump TObjs, blinks - read (models round 5)

* **A door row names its room set exactly.** Door row +0x14 is an object id: (the room DAT's file id << 16) |
  0x1000 | k, the id floorReadMapPostFunc (0x80114AE0) gives scene_data model set k (0-based) - the door is set
  k + 1. 0x80113F6C(room, id) finds it.
* **How a door leaves the loader's clip-0 loop.** The room loader loops every set's first clip at 0.5 a tick
  (RoomAnim). The floor load 0x80113B84 then calls native 96 for each door row of the room (kinds 1 / 3: state 1
  when the open flag is set, else 3; kind 2: state 3). Native 96 (0x80116958) sets on the set's object: state 0
  the open clip (+0), 2 the close clip (+1) from frame 0; state 1 the opened clip (+2) from 0 or, when -1, the
  open clip at end - 1.0; state 3 the closed clip (+3) or the close clip at end - 1.0; rate 0.5 a tick
  (sda2 -0x66FC), loop mode 0 (0x800ECB74(obj, 0): play once, hold). States 0 / 2 play sound 0x44 (kinds 1 / 2)
  or 0x4BE (kind 3) and poll 0x800EC960 once a tick until the clip ends. A row with no clip (-1) returns -1
  first: its set keeps looping clip 0. Sets that are not doors are never stopped: they loop clip 0 for good.
* **Native 97** (room, door, mode u16, character, character), 0x80116470: mode 1 / 2 / 0x81 / 0x82 = open (+0),
  wait, the character steps through the door's joint (+8), close (+1), wait; 0xC0 = wait for the set's clip
  (0x80: sounds 0x45, 0x46); other modes: clip +5 (0x04) or +6 (0x08), 0x10 = at its end at once, 0x20 = the
  character is put on joint +8 first, 0x40 = then wait (as 0xC0), else 0x80 = sound 0x45. Used by
  D4_casino_colo (54 calls) and D4_tower_2F. Door23Import now keeps +5 / +6 / +8 (clip5, clip6, joint).
* **HBILLBOARD (0x801985E0)**: x = the model-view column 0 as it is; up = (0, 1, 0), or with PBILLBOARD
  normalize(-tx*ty/(e+d), e+d, -tz*ty/(e+d)) (d = |(tx, tz)|, the up vector square to the eye ray); z = x0 x up
  (|z| ~ 0: the matrix is left alone), y = z x x0, scaled sz / |z| and sy / (e + |y|).
  **RBILLBOARD (0x80197C70)**: mv = T(mv) * RotZ(JObj +0x24, the current z rotation) * Scale(column lengths).
  On the disc: 2,162 kind 1, 744 kind 2, 18 kind 3, 29 kind 4 joints in 38 DATs - 17 of them rooms (D1_out,
  D4_casino_colo, M1_water_colo, M4_out, M4_hotel_B1, the M4 subway floors ...); none in Phenac / Agate rooms.
  Room billboards are baked at rest by the static room path (not turned to the eye).
* **TEX_BUMP TObjs** (flags 0x01000000) are a GX indirect stage, never a colour map. The base-map rule took the
  first UV TObj, a bump map in 54 MObjs of 10 models (Sharpedo, Onix, Regirock, Registeel, Lunatone, Huntail,
  Shelgon, Torkoal, Seedot, the egg); 19 MObjs have a bump TObj alone (now no colour map).
  **CORRECTED in models round 10** (see "TEX_BUMP TObjs are colour layers"): a bump TObj IS a colour layer; only
  its colour op decides. The r5 rule left Onix (17 MObjs) and 10 more MObjs untextured.
* **COLORMAP BLEND / REPLACE on a DIFFUSE-lightmap TObj** (flags >> 16 & 0xF = 3 / 5, bit 0x10): the TEV makes
  lerp(material diffuse, texel, blending (TObjDesc +0x44)) - at blending 1 (or REPLACE) the texel replaces the
  material diffuse. The port multiplied texel x diffuse: 1,641 model MObjs (246 models, Cradily's B3B3B3) and 781
  room MObjs with a non-white diffuse were drawn darker. Blending strictly between 0 and 1: 17 model MObjs (kept).
* **Battle blinks (0x801DF1D0 / 0x801DD5E8)**: the model's +0x1A / +0x1C / +0x1E = .pkx header +0x18 (close),
  +0x20 (blink), +0x1C (open). The random blink runs only with +0x1C >= 0; 90 .pkx have -1 there (UMBREON among
  them, although its 4-frame clip sits before its close clip as in Espeon's). Close / open are played by the
  battle status code (0x801D84F4: sleep / faint via 0x801DD078 / 0x801DD028); 0x801DEC64 is the material-clip
  end callback that hands the eyes back to the motion.
* **GPT1 texture part, correction to round 33**: a group's image offsets (+0x18..) count from the
  TEXTURE PART's start, not the group's (checked on a bank: from the group, group 1's images lay
  past the bank's end; from the part, every group decodes). Since round 33 group 0's pictures were
  read 0x20 - 0x60 bytes late and every later group's from outside its bank (the squares and
  garbage on screen). Fixed in `Wzx33Import.textureGroups` (bike dust and the trade scene's bank
  use it too).
* **Particle mirror** (opcodes 0xAE..0xB1, Ps35 p.mirror 0..3): the banks hold quarter pictures
  (a glow's corner at the picture's top-right); a mirrored particle shows them mirrored round its
  centre - drawn as 2 / 4 flipped copies (`battle/fx/ParticleDraw1.lua`; which half is plain is
  fitted on screen, the GX texture-coordinate set-up of psdisp.c is **not read**).

### The world map screen (start.dol + world_map.fsys) - read (world map round 1)

`worldmap/WmapImport.lua`, `worldmap/WorldMap.lua`, `worldmap/WorldMapScreen.lua`,
`worldmap/WorldMapHook.lua`.

* **The floor**: 0x38E (common_rel's floor row: archive group 0x13 = world_map, no room
  REL; script ids 0x0200000k = the world_map script's function k: sound 1 (native 138 =
  song row + fade, the map's music), modify 2, pre 3 (native 94: the floor Wes came from),
  main 5, POST 4 (story-flag bookkeeping, natives 81 / 78 / 79 / 180; calls fns 6 / 7)).
  The floor's native functions: pre 0x800259B0 (state reset, the journey's three model
  sets preloaded, the floor Wes came from: 0x7B counts as 0x66), main 0x80025730, post
  0x800255A4 (music fade: 2000 ms after a journey, 500 ms otherwise), and a draw callback
  0x80025A80 (two shrinking circles during the journey's start: not ported).
* **The window**: 0xBD (start.dol's window table; callbacks 0x80023E60 input, 0x80024308
  per frame), run by the menu runner 0x801026A4 (returns the chosen element or < 0 for
  cancel). Elements in order: the full-screen map picture; one 33 x 33 MARKER per place
  (choosable, alpha 191; the place row's +0x08 word is the marker's ELEMENT ID - "part" in
  round 27's notes); the "you are here" dot (0x80024CDC: home marker + 8, alpha bouncing
  64..255 by 8 a frame); two crosshair lines (cursor + 15: 0x8002537C / 0x80025490); four
  15 x 15 corners (cursor + 9 +- spread, spread bouncing 12..20 by 0.5 a frame:
  0x80024DBC .. 0x8002520C); the place picture behind a dark square in a bracketed frame
  (0x80024BA4 = the target row's picture, 0x80024A2C = the old row's on top, alpha 255 x
  timer / 90); a 9-slice description window (alpha 102) with its text element
  (0x800246FC); a small legend window with the A / B button pictures and two texts
  (0x800246CC / 0x8002469C). Window 0xC3 is an invisible 1 x 1 element (blr callback).
* **Sprites**: the window's rows name stale file ids (other archives' ids on the USA
  disc); their RECTANGLES are on world_map's 640 x 480 map picture (the background) and
  its small atlas (markers, brackets, bars, the 9-slice set, the A / B pictures). The
  port takes world_map's 640 x 480 texture for a 640 x 480 rectangle and its atlas for
  any other.
* **Rows read at run time** (worldmap_menu_rel prolog tables): places r13 - 0x7A44
  (16 bytes: flag, floor, marker element, PICTURE WORD = file id << 16 | 0x1200 of a
  "mapsnap" texture), descriptions r13 - 0x7A3C (count r13 - 0x7A40; 0x28 bytes: a flag
  + nine text ids, 1 = none; the FIRST row whose flag is 0 or set is used), the journey
  rows r13 - 0x7A34 (see the journey), neighbours r13 - 0x7A2C (12 bytes: u8 direction
  mask up 1 / right 2 / down 4 / left 8, from element, to element). A start.dol byte
  table (0x802E4F58, found by the code shape lis / lwz DESC(r13) / mulli 0x28 / addi /
  lbzx) maps a place row's index to its description column.
* **Rules** (0x80025730 / 0x80024160 / 0x80023E60 / 0x80024308): a marker is choosable
  (element flag 0x80 via 0x8005D8F8) and drawn when its row's flag is 0 or set; the cursor
  is an index among choosable markers; it and HOME start on the row whose floor is the
  floor Wes came from. A direction press: the first neighbour row (table order) from the
  cursor's marker whose mask holds every pressed bit and whose target is choosable. A move:
  timer 90 -> below 0 at 4.5 a frame (21 frames), the glide = old + (new - old) x
  cos(timer) (0x800E0CA0 is a half-degree COSINE table: its builder calls the MSL
  kernel_cos path), input ignored while moving, sound row 0x464; the description fades out
  (timer > 45) then in. The journey byte (r13 - 0x64A0) = the new marker lies west of HOME
  (normalised x < 0; a zero vector leaves it). A (pad 0x10) decides when not moving, B
  (0x20) cancels any time. The pick: floor 0x66 -> 0x7B once flag 0x45D is set (picture
  0x0C5F1200 then); the floor Wes came from (or 0x7A <-> 0x0F) is no journey; every pick
  or cancel ends with 0x80113828(floor, 0).
* **The journey** (0x80025F84, round 34's World34): sound row 0x449 at its start; byte 0
  -> journey row 10 + counter A, byte 1 -> row counter B (two counters 0..9, r13 - 0x648C
  / - 0x6488); the screen effect before it is 0x800EF5FC(0, 0, 0x44, 0, 0) with a done
  callback (**not read**: the port fades).
* **Not read**: the menu runner's own open / close animation and sounds for window 0xBD
  (the port uses window sound set byte & 7 for decide / cancel), the screen effect
  0x800EF5FC, 0x801C41C8 (called with 3 and 2.0 / 0.5 on leaving).
* **A move's sequence row** is the move row's own key (common_rel move table +0x30, getter field
  0x1F) - 2000, not the move number: SHADOW RUSH (move 356) has key 2355 (row 355,
  wzx_darkrush_attack / _damage), move 357 2356 (an empty row), move 355 0. Rounds 33-36 indexed
  by the move number: SHADOW RUSH had no sequence and no camera shot.
* **A sequence head's FIRST word is its battler's motion** (0x801DC620 copies file +0x00 to the
  run-time +0x0C that 0x801DD100 plays and 0x801DC310 reads timing words from): attacks 1..4 by
  move, damage 8, the balls' down-in 10 (the faint), Rui's look 7. Round 36 called it "kind";
  file +0x0C is not the motion.
* **The faint, from the battle script** (command table 0x8027A00C, Gen 3's numbering; faint
  scripts 0x803786F4 / 0x80378703 / 0x80378712 from command 0x19, 0x80224158):
  `1A b` (0x80224060: a substitute's removal first; stop the battler's sequences; load and START
  its ball's DOWN-IN, 0x8020912C phases 0 / 1 - its head plays motion 10, the faint), `56 b` (the
  cry, 0x8021EE48), `10 id` (the "fainted" line 0x7544 / 0x7545 / 0x7701), `12 00 40` (wait 64),
  `1B b` (0x80223F1C: wait for the down-in, phase 2; phase 3 takes the battler off 0x801DA4E8;
  the HP box 0x80205B8C). The line runs while the POKeMON is recalled; it and its box leave when
  the down-in ends. The down-in's records: a black screen-filter key (alpha 255 -> 0 over 40), the
  ball / beam model scenes (type 2, not ported), the beam's particles, the stage 128 -> 58 -> 128,
  the POKeMON 128 -> 75 -> 0 (black), two sounds.
* **A damaging hit's script order** (table 0x8027A00C; e.g. the run `09 0A 05 0E 5C b 3A 0B b 0D 12
  00 40 0F 12 00 40 0C b 0A 06` in the hit scripts near 0x80376000): 09 plays the attacker's
  sequence out and STARTS the defender's damage sequence; `0A n` (0x80226F0C) waits until the
  playing sequence's clock reaches its motion's role-n timing word (0x801DA5C4 -> 0x801DB3F8;
  n = 6: until it has ended) - role 5 of a damage sequence (motion 8) is word 0 (0 on the rows
  looked at); 0B (0x80226914) STARTS the HP drain (0x80011CF0) without waiting; 0D the crit
  line, 0F the effectiveness line (each with a 64-tick wait); 0C waits for the sequences
  (0x801DA5C4(6)); `0A 06` for the damage sequence's end. The bar drains with the knock-back.
  (The pkx motion rows are copied word for word, 0x801DD5E8: run-time +0x0C.. = file +0x0C..
  scaled by fps / 60.)

* **ALPHAMAP NONE (TObj flags >> 20 & 0xF = 0)**: the texel alpha never reaches the TEV's alpha output - neither
  the alpha test nor the blend sees it. 113 base maps of opaque materials in 71 .pkx have texels below 0.3 alpha,
  all with ALPHAMAP NONE (Loudred's snout: an RGBA8 whose top is alpha 0 over the body colour). The import
  records the base map's ALPHAMAP in the .cmdl material's pe word (bits 24-27 = alphamap + 1); models/TexAlpha
  draws those opaque parts uncut. Missing-part checks over every .pkx (scratch models5/lua): every DObj not on
  a hidden joint is drawn (parts5); 63 models scale joints to 0 in clips (scale5: game-driven, not faults);
  hidden-joint DObjs (rm 0x2005, untextured, grey) are the battle's hit volumes and stay hidden.

## Round 45: Hyper Mode, CALL, the send-out, the Shadow summary page, the scents - read

Code addresses are start.dol (USA). Structures only; the values are read from the player's disc
(`Round45Import`, cacheVersion 51).

* **Battle script command numbers follow Emerald's** (table 0x8027A00C): 0x04 critcalc
  (0x80227DB8), 0x1B the faint's wait (0x80223F1C), 0x4E switch-in animation (0x8021F458), 0x52
  switch-in effects (0x8021EF24).
* **The send-out heart drop** (0x8022E6F0, from the intro 0x8020C108 and switch-in effects): a
  player's Shadow POKeMON whose slot record's flag 0xD1 is clear gets heart action 0 and the flag
  is set; 0x80206C94 (run by the switch-in animation on the side's slot record, getter 0x47) clears
  0xCB..0xD2, so every send-out drops the gauge once.
* **Hyper Mode = battle status 0x3E** (0x802026E4 test, 0x80202810 clear) and the member's flag
  0x3E (0x80121ADC / 0x80121B4C: it outlives the battle; scents, the Day Care and the purification
  clear it). Sleep is status 8. 0x8022EDEC has three modes: 0 = the entry roll (in the move
  canceller 0x8022F2F8; rand % 100 < nature row +0x18 + heart level and the move is 0x164; result 2 =
  line, then the move goes on), 1 = the end-of-turn line (from 0x80230568), 2 = the self-cure
  (`(rand & 0xFF) == 0`, clears 0x3E, 8, 0x17).
* **Battle sequences by kind** (0x80208404(battler, hide HUD, kind, phase): kind 0 / 1 / 2 / other
  = effect ids 0x3A / 0x88 / 0x57 / 0xD9 in the effect table 0x803727C8 (+0x00 the archive id);
  phase 0 load, 1 start, 2 wait, 3 stop.
* **The disobedience** (0x8022A6C8): eight chances (nature row +0x0B..+0x12, getters 0x8011CCE4
  down to 0x8011CC54) added up against one rand % 100; past the sum it obeys. Outcome 1's pool
  skips moves 0x163 / 0x165, slots without PP and disabled ones; outcome 4 hurts with power 40
  (0x80232110); outcome 6 picks its line by the held item (0x80142984).
* **Critical hits**: a missed roll gets a second one (rand % 100 < 90) for move 0x164 used in
  Hyper Mode.
* **CALL** (0x80212D6C): clears statuses 0x2E / 0x15 / 0x28, then by Shadow / Hyper Mode / sleep
  (see `battle/Hyper45.lua`); the chance = nature row +0x1F + heart level (0x8011CBF4, 7 bytes;
  100 for every nature and level on the USA disc); "came to its senses" also runs heart action 2.
* **The summary's Shadow page** (0x80097480): page 0 = window 0x55 when member field 0xC2 (the
  Shadow id) is not 0. Its callback 0x8009567C (switch on the element index): 0x581 the nature
  line (message 0x934 for the nature below heart level 3), 0x582 message 11225 + heart level, 0x595
  / 0x12B8..0x12BB the gauge's five segments (0x800963CC: f = min(field 0xC5 / 100, field 0xC4) /
  field 0xC4; lit by fifths; sprite 278; the partial one w x 5 x (f - 0.2 lit)).
* **Item rows as the code sees them** (0x801440A0: number -> u16 index array -> 0x28-byte row): +0x00
  the pocket / kind (6 = a scent), +0x18 the parameter (the port's ColosseumItems row starts 4 bytes
  earlier: its +0x04 / +0x1C).
* **The scents** (handler 0x80022B3C, item handler table 0x802E2494): a local copy of three 12-byte
  rows (u16 item, u16 0, u32 the "used" line, u32 the "opened" line), lines 0x3AF7 and 0x4277
  (Hyper Mode cleared), heart action 4 when field 0xC5 / 100 > 0.
* **The credits movie** movie/staffroll.thp: started by 0x800361C0 (0x801E189C on the path string,
  sound 0x4C9). The story reaches it from D4_casino_colo's last function (native 95 to floor 927),
  not followed further this round.
* **The frame's clear colour**: GXSetCopyClear (0x800B9BDC, BP 0x4F / 0x50 / 0x51) is called by the HSD video
  set-up 0x801BFA1C with its struct's +0x48 colour (the struct at 0x80466BC0 + n x 0x60, .bss). No floor,
  scene, camera, light or fog code was found writing that colour: rooms and battle stages clear to black
  (Dolphin: the Outskirt Stand bar is black). Not exhaustively proven (a writer through a copied struct could
  exist). models/ClearColour; the sky is geometry (models/SkyFar).
* **Door rows without an open flag** (31, all kind 2 but two: the labs', Realgam tower's, casino's and the
  Under entrance's lift / inner doors): native 96 state 0 has no "already open" exit for them, so the come-near
  row must fire on the plane's ENTER only (the port fired every frame Wes stood in it: with a script's close the
  doors looped). Door rows may name a BIG set (the lift doors): models/PropAnim holds those too.
* **Native 97's character part** (0x80116470; the door row +0x08 = the joint, +0x14 a word passed
  on): mode bit 0x20 puts the character ON the set's joint (0x801845E4, offset 0 via
  0x801860F8); modes 1 / 2 (+0x80) wait for the OPEN clip, then place the character at the joint's
  world position (0x800EE150 / 0x800EE3BC; mode 2 takes it off a set first, 0x80184470, and adds
  25.0 to z, sda2 -0x66F8), then the CLOSE clip. The colosseum rooms' round scenes use 0x20 + clip
  for the challengers' lifts / gates (e.g. D4_casino_colo: mode 0xE4 then 0x82).
* **The credits floor**: a floor row (common_rel) with no scripts and three native functions
  (+0x3C / +0x40 / +0x44, module-0 ADDR32 relocations): its Pre opens movie/staffroll.thp and
  requests a song (`li r3, song` after the open call).
* **Type-2 model scenes** (fx follow-up): 545 records; 406 have meshes (imported through the
  importer's own model path by `battle/fx/Fx1Import`), 139 are PATH scenes - joints and clips, no
  mesh - that another record's model rides (record flags bit 0 + the anchor id, 0x801D97F0 /
  0x801DCDA8): the thrown ball's flight, the land's bounce, the SHAKE's rock (the shake path's
  moving joint turns about +-25 degrees and sways over its 45-frame clip). Fx1Import samples the
  most-moving joint's world matrix per clip frame; the ball rides it at 0.5 frame a tick.
  Placement / scale of 0x801D91EC are not read (the battler's place and turn are used).


### Type-2 placement, the effect scale, type 6 (start.dol) - read (fx round 2)

`battle/fx/Fx2Import.lua` (import, `colosseum_fx2.lua`), `battle/fx/Place2.lua` (run time).

* **Run-time record words** (0x801DC46C): +0x24 = file +0x64 (the JOINT of the anchor record's scene a
  riding record follows, 0x801D97F0). A type-2 body (0x801DCBC8): +0x00 clip (-> +0x88), +0x04 loop
  (+0x84), +0x08 / +0x0C material clip / loop (+0x90 / +0x8C), +0x10 own-joint mode (+0x94), +0x14 that
  joint (+0x98), +0x18 flags (+0x9C: bit 0 / 1 two model flags, 0x10 a half-way offset, 0x20 a light set),
  +0x1C the DAT size; a record whose last key is 0 gets its clip's end frame as that key.
* **The effect scale** (0x801D9950(handler, out, class)): class (character +0x10 = the .pkx +0x0C) -2 / -1 /
  1 / 2 / 3 / other -> six r2 floats; then by handler +0x2C (the MOVE) and +0x2E (the sequence kind: 1 attack,
  2 damage) ten moves multiply it (0x800E013C). Read at import by running the function's own instructions.
* **Placement of a type-2 record** (0x801D91EC): role (+0x28) -> mode 0..7 (table 0x803726E0, identity);
  T / R = the battler's root position / rotation, or (flags bit 0, an anchor record of type 2 with a model)
  the anchor scene's root; S = the effect scale. Flags bit 2: only the scale is set (bit 3: a camera-scale
  helper 0x801C3B80, bit 4: y = 1) - the scene stays where its DAT puts it, the stage's ORIGIN (the snag's
  LAND / SHAKE / MISS paths; their sequences' cameras are world-placed too, sequence flag 4). Body +0x10
  set: the scene at T / R (scale S unless the mode is 3 / 5 / 6 / 7); mode != 0: the BATTLER's root is
  constrained to the scene's joint +0x14 (0x800E4AC0(battler, joint, mode, 0, 1); 0x9C bit 0x10 adds half
  the joint's offset first), its other parts from T / R (table 0x803726C0) - the POKeMON drawn into / out
  of the ball (OUT, DOWN-IN, SNATCH). Else mode 0: nothing set; mode 1..7: the scene's root constrained to
  the joint of 0x801D97F0 (the anchor scene's joint +0x24, or the battler's motion-row joint), the other
  parts from table 0x803726A0 (S / T / R).
* **Constraints** (0x800E4AC0 sets +0x114 mode, +0x118 / +0x11C the joint, zeroes the offsets +0x120 / +0x12C
  / +0x138; setters write the offsets while constrained; 0x800ED4D4 each frame: pos = joint pos + Rjoint x
  offset, rot = joint rot + offset, scale = joint scale x offset, then by mode (table 0x803155B0): 1
  position, 2 rotation, 3 scale, 4 position + rotation, 5 rotation + scale, 6 position + scale, 7 all; the
  parts the mode does not take are the offsets).
* **Type 3 placement** (0x801D8B38) uses the same joint (0x801D97F0, riders on the anchor scene's joint) and
  the same mode numbers through the particle library's own attach (0x80118FB0).
* **Type 6** (0x801D84F4 case 6, table 0x803725E4 by body +0x00): 0 close / 1 open the eyes (0x801DD078 /
  0x801DD028), 2 HIDE / 3 SHOW the battler (0x801DA4E8: character +0x18 bit 0 and the model's visible flag),
  4 0x800E6DCC on its model, 5 .. 9 other battler flags (0x801DCF00 / 0x801DCEA8 / 0x801DCFD8 / 0x801DCF84 /
  0x801DBC30). While character +0x18 bit 0 is clear, records of types 2 / 3 / 4 are skipped unless the
  sequence flag 0x2000 is set (0x801D84F4's entry).
* **Particle blend** (gfx round 3's reading, 0x8016AB94): kind bits 22-23 -> alpha / add / subtract /
  multiply; now applied to the battle sequences' particles too (`battle/fx/ParticleDraw1`).
* **Not read**: the half-way offset of +0x9C bit 0x10, the light set of bit 0x20, 0x801C3B80, what the
  record's end does to a constraint (0x800E465C is the release), the TEV colour combine of the particle draw.

### The .cmdl layer trailer and extra-layer TexAnims (graphics round 11) - read

TObj chain (MObjDesc +0x08, TObjDesc +0x04): every TObj that is not the base map, not the first
REFLECTION / HIGHLIGHT map and not a TEX_BUMP TObj (flags 0x01000000), whose coord is UV / REFLECTION /
HIGHLIGHT and lightmap DIFFUSE, SPECULAR or EXT, is an extra layer (chain order, at most 4). Fields
used: +0x08 texmap id, +0x0C src (GX_TG_TEX0 = 4 -> vertex attribute GX_VA_TEX0 + n), +0x1C / +0x20
scale, +0x28 / +0x2C translate, +0x34 / +0x38 wrap, +0x3C / +0x3D repeat, +0x40 flags (coord & 0xF,
lightmap >> 4 & 0x1F, colour map >> 16 & 0xF, alpha map >> 20 & 0xF), +0x44 blending, +0x58 TEV desc.
MaterialDesc +0x08 specular colour, +0x10 shininess (f32).

Trailer appended to a .cmdl whose materials have layers (`render/gfx/GfxLayersImport`): "GXL2", u32
version 2, u32 vertex count, u32 entry count; vertex count x 8 f32 (slot 1-4 u, v: slot k = the UV set
layer k reads); entries: u32 material (1-based), u32 layer count, u8 x4 specular colour, f32 shininess,
u32 MObj render mode, then per layer 80 bytes { i32 texture slot, u32 TObj flags, u32 src, u32 texmap
id, f32 blending, f32 uv scale s / t (repeat / scale), f32 translate s / t, u32 wrap s / t, u32 TEV
present, 32 TEV desc bytes }; then u32 offset of "GXL2" and "GXLT". Vertices that differ only in a
layer UV are not merged. MatAnim (.cman): a TexAnim on extra layer k has layer byte 2 + k (2 is still
"not drawn").

## Round 46: a trainer POKeMON's personality, the Relic Stone's scene, after the credits - read

`battle/Nature46.lua`, `Round46Import.lua`, `field/Relic46.lua`, `field/Ending46.lua`.

* **The trainer POKeMON builder** (0x801F9F78 (row, mon, id word)): reads the TRAINER POKeMON row
  through the table getter 0x801FB1C0 (field index -> table by range; fields 13..29 are the
  0x50-byte rows: 26 = +0x01 gender, 27 = +0x02 nature, both SIGNED bytes, 0xFF = -1 = any),
  builds the member (0x801240C4 species / level) and stores field 0x6F (the personality) from
  **0x80124410** (mon, gender, nature, shiny, id word): loop pid = rand16 << 16 | rand16
  (0x800E0C54); a gender >= 0 on a gendered species (ratio not one of the three fixed values of
  the 8-byte table read by 0x80131574: 0x00 / 0xFE / 0xFF) needs ratio > (pid & 0xFF) = 1
  (female) / else 0 to match; a nature >= 0 needs pid % 25 to match; shiny = 0 rejects
  (hi ^ lo ^ id_hi ^ id_lo) < 8. There is no stored nature: a 0xFF row (every Shadow row on
  the USA disc) takes the drawn personality's nature. A Shadow row met before
  (0x801EE8F4 = 1) reuses its stored personality (0x801EE750).
* **The relic scene**: native 194's state 4 (0x8025EF58), after the party pick: the scene block
  (r13-relative 0x804782BC: +0 mode word = 1, +4 species, +8 slot); 0x8025DD14 hides the
  player / partner (0x8025DCBC shows them again); fade 0x801C41C8 (kind, seconds-ish float) +
  0x801C40F0 (wait); 0x800FF730 (floor) pushes the floor `<room>_rl` (FloorID from the call;
  0x800FF660 pops it). That floor row has no script; its native Main (row +0x40) runs the scene:
  mode word 1 sets the member's field 0xC5 to 0, then 0x8025E0B0 makes the POKeMON model
  (0x801DE190: species field 0x6E, personality, Shadow = field 0xC1 != 0) and loads a list of
  (u16 number, u16 kind) sequences onto it (0x801DDD28), 0x8025DE54 (list, n, preloaded, fade-in,
  hide-after) plays them in order (0x801DA9E8 start, 0x801DB088 step + one frame while
  0x801DA94C, 0x801DA8C4 remove); kind 4 = the battle-event table 0x803727C8 row (+0x00 the wzx
  archive id). Mode 0 reads a 2-row list (`addi r5, r13, d ; li r6, 2`), mode 1 a 4-row one
  (`lis ; addi r5 ; li r6, 4`). Then 0x8025E9BC (the purification), fade out, 0x801DAC90
  (release). The floor's scene DAT: scene_data +0x00 two model sets, +0x04 one camera set with
  no animation (a still eye / interest / fov). No song request in this code.
* **The step code** (0x801ED3B8) has no "door is open" notice: per party slot it counts steps
  (0x801EE470 / 0x801EE4DC) and runs the heart change (0x8011F910 action 1) every 0x100 steps;
  story variable 0xD1 counts steps up to 10000 while 0xD0 is set. The open door shows only as
  the summary's heart line for level 0.
* **The credits floor's Main** (0x80035F64): waits while the movie plays (0x801E1874),
  0x80165A20 (1, 0, 0x7F); when the process word (0x8011394C) is 0x76 and flag 0x476 is set:
  flag 0x478, save area 1 fields 5 / 7 / 8 (0x80135030), 0x8012A450 (0, 0x18, 1), then the
  loop message 0x444C + YES / NO (0x8001E074 at 0x3C, 0xAA) -> card save 0x801D0748 (3, 2, 0)
  (0x3C02 when the card holds another file), until saved or NO; then process 2
  (0x80113828 (2, 1)). Post (0x80035F34): fade 3.

### Lift rides, native 96 on flagless doors, the character motion kind - read (models round 6)

`src/colosseum/models/LiftDoors.lua`, `models/PropAnim.lua`.

* THE COMMON SCRIPT (common_rel, header word 0x05960101, 27 functions) runs a LIFT (function 6: lift door,
  target room, target lift, direction): native 32; native 151 (0, 100 / 101, 0) Wes's / Rui's collision off;
  native 197 (room, door, 0x81, 0) -> 0x801C9B6C -> native 97 (0x80116470) (.., 0, 100): the door set's OPEN
  clip (row +0) once at 0.5 a tick, sound 0x44, waited (0x800EC960 polled); Wes walks to the set's joint
  (row +8) world position (0x800EE150 / 0x800EE3BC -> 0x8018AACC (char, 1, pos)), native 62, 0x8018805C
  (char, 0.0, 0.5); the CLOSE clip (row +1) + 0x44, waited. Then native 197 mode 0xA4 (direction 0: row +5)
  or 0xA8 (row +6): 0x20 = native 70 (0x801845E4) puts Wes on the set's joint, the RIDE clip, 0x80 = sound
  0x45. Native 97 RETURNS the clip's length in 1/100 s (0x801168E8: end frame x 2.0 / fps x 100); the script
  waits (length / 100 - 0.5) s (native 157, 0x801CA4F8), fades 0.5 s (native 28 3), native 34 hands
  (target lift, direction) to function 7, native 95 changes the room.
* FUNCTION 7 (arrival): native 96 (target lift, 3) shut at once; native 197 mode 0x24 (direction 0) / 0x28:
  Wes on the joint, the ride clip (no sound); cameras (36 / 37); fade in (native 28 2, 0.5 s); mode 0xC0 =
  wait for the set's clip, then 0x801669BC (0x45) + sound 0x46; mode 0x82: Wes put at the joint (0x8018C0A8),
  native 168, the OPEN clip + 0x44 (waited), Wes walks to the joint + 25.0 on z (sda2 -0x66F8), the CLOSE clip
  + 0x44 (waited); native 33.
* FUNCTION 12 (Realgam Tower): parameter 4 = 0x11311800 -> door 158 (0x81 then 0xA4), 0x11321800 -> 159
  (0x81, 0xA8), 0x11331800 -> 160 (0x81, 0xA4); 0x11301800 has no branch; then native 34 / native 95 123
  (the ride room). Round 41's reading "no door model animation" was wrong: the door rides are the 0x81 / 0xA4 /
  0xA8 calls.
* NATIVE 96 (0x80116958) tests the row's open flag ONLY when the row has one (+0x0E != 0): state 0 on a
  flagless row always opens (again), state 2 always closes. 29 kind-2 rows (lifts, lab / tower / casino /
  Under inner doors) and 2 kind-1 rows have no flag. Sounds: kind 1 / 2 -> 0x44, kind 3 -> 0x4BE, other
  kinds none; states 0 / 2 save Wes's and Rui's character state (0x8018C558 (0, 0x64 / 0x65)), stop the
  partner (0x8012BCA4) and wait for the clip.
* A HOUSE DOOR's come-near row (method 2, common fn 5) and the WARP row (method 1, fn 4) name the SAME trigger
  plane: both scripts start on the touch, so the door opens while the warp fades.
  **Round 66: the second half is WRONG** - native 31 (0x8012EBD4) hands its touched-plane lists to 0x80116D30
  (method, plane) in the order press A (3, list +0x1D0 / count +0x410), come near (2, +0x370 / +0x418), walk into
  (1, +0x2A0 / +0x414); 0x80116D30 matches the interaction rows (0x1C bytes, r13 - 0x795C: method byte, room +0x02 =
  0x800FF56C, plane +0x04) and calls 0x800F7434 (function, 4, the four parameters), which runs the script AT ONCE
  (op loop 0x800F74C8 until the script's state byte is done). Common fn 5 = native 92, native 96 (room, door, 0):
  the animated open waits inside the pass (0x800F0308 ticks until 0x800EC960), so the room loop - the pad, Rui, the
  passes - is held for the door's clip; only then does fn 4 run (native 125 = 0x8011388C: next room / entry / sound
  flag kept at 0x80407378, sound 0x3F9). Dolphin e10 (Phenac house C): contact, 22 captured frames of door, 3 of
  walking on, a 15-frame fade (the captures are the field's 30-a-second frames: the door's 20-frame clip at 0.5 a
  1/60 s tick spans them). field/DoorHold66.
* **THE THREE TOUCHED-PLANE LISTS come from the character mover** (story round 68): 0x8018E9B4 (char, from, to) fills
  them on every move through 0x8012BAF0 (method, list, count -> 0x80426BD0 +0x1A0 / +0x270 / +0x340): COME NEAR
  (method 2, char flag 0x800) = 0x8011163C, the body's sphere (radius from the model, 3.0 without one) swept along
  the move; WALK INTO (method 1, flag 0x800) = 0x801101B4 (from, to): the move's SEGMENT with both ends raised 8.5
  (sda2 -0x5E10), a trigger triangle listed only when the segment crosses it (0x8010F4B8, t in [0, 1]; inside,
  0x8010F71C) against its normal (the record's +0x24 normal . (to - from) < 0, 0x800A3B7C). The end point is the one
  after the characters (flag 0x400, 0x8010FDF8) and the walls (flag 0x100, 0x8010F320: the move cut into steps of
  one radius, each step pushed out by 0x8010EFE4 - up to 10 passes, per group one triangle a pass, faces before
  edges before corners, the centre put radius + eps from the contact - and the first step that touched ends the
  move at its pushed point). So a door's warp row runs on the frame Wes's waist crosses the plane after the door
  opened (the shut door's collision stops the segment short): DOLPHIN r2's 3-4 frame walk-on (straight) / 7 (a
  turn first). field/Walk68. The partner's slide against one wall face is the same as the port's FC:pushWalls
  (y67l corner replay: identical to 0.01 unit) - Rui's Agate corner stall is her steering, not the slide.
* **Native 96's animated open starts the clip at once** (0x80116C3C clip, 0x800EC9DC rate 0.5 a tick, sound, then
  0x800EC960 tested BEFORE each 0x800F0308 tick): no wait before the slide. The 2-3 "still" captured frames after
  Wes stops are the clip's own ease-in (frames 0-2 move < 2 % of the travel; dolphin2 w_hc_run's dark-pixel count
  fits clip frame 0 at the contact frame or the next).
* THE CHARACTER MOTION KIND (+0x90): 0x80185B90 (char, speed) - only called by the player-control update
  (0x80181850, the pad: speed = stick tilt against the walk / run strides +0x34 / +0x38), and only when the
  character's flag 8 is set: kind 1 below 0.4, 2 below 1.5, else 3; a change plays the character-table clip
  of that kind (0x8018F4C8: kind 1 -> byte +1 loop, 2 -> +2 loop, 3 -> +3 loop, 4 -> +4 once, 5 -> +1 loop,
  6 -> +6 once, 7 -> +7 loop, 8 -> +8 once; jump table 0x8036C540). Natives 231 / 178 set kinds 1 / 7 / 8
  directly (0x8018F08C), the partner's mover (0x8012C660) blends kinds 1-4 by speed. Native 51 (0x8018B76C)
  writes the model clip (char +0x48) with NO remapping and no blend (+0xD8 = 0.0), rate 0.5, and does not
  touch +0x90 - so a scripted clip 0 holds until the player's stick changes the kind. 0x800ECCA8 attaches
  joint clip k of the model's own list (scene_data set 0's AnimJoints, model +0x84 = count) - the same list
  the port decodes. Why the game never SHOWS the bind-pose clip 0 (10 natives-51 calls on the disc,
  98 / 195 character models) is still not found in code; models/ScenePose stays RECONSTRUCTED.


### Particle mirror / TEV / filters, the battle's axes, joint references, Hyper Mode's wait (start.dol) - read (fx round 3)

`battle/fx/ParticleDraw1.lua` (edited), `battle/fx/Attach3.lua`, `battle/fx/CamAxes3.lua`, `battle/fx/Hyper3.lua`.

* **Front round 4** (start.dol): the viewer starts its sequence once (0x8010A88C); a type-3 record's generator gets a
  scale by the battler's size class (0x801D8B38 -> 0x801D9950: classes -2..3 -> .sdata2 floats r2 - 0x5358 ..
  - 0x5340; move-id overrides by the run's +0x2C) set through 0x80118DE0 (generator +0x98..+0xA0, copied to the
  generators its particles start, 0x80172930); record flag 0x80 -> generator bit 0x20 (0x801693DC): the particle
  draw multiplies the billboard corners by the scale (0x8016BA18 at 0x8016BB68). Draw order per pass: models
  (0x800E3604) then particles (0x80118104, pass mask 1 / 2). The viewer's character path (0x8010A010): 0x80113D58
  makes the model, motion rate 0.5 (0x800EC9DC), class and zoom 1.0 in the camera (0x8010AB00).
* **The party page's panels** (windows 0x64 / 0x65 big, 0x66..0x69 small; callback 0x80019F6C over a 0x30-byte
  slot record like the battle box's): Shadow-only rows 0x3B8 / 0x3B9 / 0x3C3 / 0x3C7 / 0x3C8 (kind 2: 0x8001DACC,
  t = r13 - 0x6518 mod 1000 / 1000), plain-only 0x129D / 0x129E / 0x3C2 / 0x3C5 / 0x3C6; name + gender sign
  (0x3C1 / 0x547, messages 0xD67 / 0xD68 by +0x28), level 0x3C0 / 0x546 (+0x17), HP 0x3BF / 0x545, bar 0x3BE /
  0x12A2 (thresholds 50 % / 20 %), face 0x12A0 / 0x3C4 (0x8010B9E8, +0x26), item mark 0x3BB / 0x3CA (+0x2A),
  status 0x3BA / 0x3CB (+0x24), cursor highlight 0x542 / 0x12A3, switch mark 0x543 / 0x12A4.
* **The PC hand** (window 0xA0): every cursor move hands the chosen element's x / y (0x80104318 -> +0x02 / +0x04)
  to 0x80057830, the hand window's origin; the hand pictures sit at their own offsets (1903: +1, +0; the held
  icon 1902: -9, +13).
* **Name entry callers**: only the purification (0x8025E9BC -> 0x80029660): a snag has no nickname step.
* **Particle texture set-up** (0x8016AB94 per particle, from 0x8016B56C): the kind word's 0x400 = textured;
  0x20 / 0x40 = GX_MIRROR wrap on S / T (else CLAMP) with a texture matrix (0x800A3334 + 0x800BD58C, texmtx 0x1E)
  scaling S / T by 2, T also + 1 (matrix +0x1C) - one quad covers u 0..2 / v 1..3, i.e. the picture and its
  mirror image round the quad's centre (the picture's top-right corner). GXInitTexObj 0x800BAC58 (CI formats 8 / 9)
  or 0x800BA9E4; GXInitTexObjLOD 0x800BACA0: min AND mag filter NEAR when kind 0x200 is set, else LINEAR (both from
  the same bit; 0x100 is not read here).
* **Particle TEV** (0x8016EC1C, switch on kind & 0x80100480; GXSetTevColorIn 0x800BC1A0, AlphaIn 0x800BC1E4,
  GXSetTevColor 0x800BC2F8): unlit textured (0x400 / 0x480): colour = mix(C1, C0, TEXC), alpha = mix(A1, A0, TEXA);
  C0 = the primary colour (TEVREG0, 0x8016E3F8 from particle +0x12..), C1 = the ENVIRONMENT colour (+0x16..) only
  when kind 0x80 is set, else 0 (black, alpha 0) -> texel x primary. Kind 0x80 is set by program opcode 0xAD
  (handler 0x80170A18: kind |= 0x80; Ps35's p.primEnv). Untextured (0 / 0x80): C0 alone. Lit cases (0x80000000,
  0x80000080, 0x80000400 ..) use the light channel (0x800BC6F0 / 0x800B884C) - **not ported**.
* **Particle blend** (0x800BCDDC by kind bits 22-23): 0 (BLEND, SRCALPHA, INVSRCALPHA), 1 (BLEND, SRCALPHA,
  ONE), 2 (SUBTRACT: dst - src, factors ignored), 3 (BLEND, DSTCLR, ZERO = multiply).
* **The battle's axes** (0x801C3430, loop from 0x801C371C): stage scale s = 1 / 1.1 / 1.2 / 1.4 by the stage kind;
  a POKeMON at x = -40 s (side flag set) / +40 s, z = -30 s x its slot sign (0x801F72B0: the sign flips per side),
  turned y = +90 / -90 degrees; the other vector built there uses 65 s (not followed further). The side flag is
  the side number (0x801F7858: row +0x00; 1 = the foe) and is copied to the handler's +0x76 (-1), which makes
  0x801D30BC mirror a sequence's camera animation (bits 4 = world Z) unless the sequence flag 0x80 is set, and
  turn a world-placed one (sequence flag 4) by pi unless flag 0x2000000. 0x801786F4 scales, turns
  (RotX x RotY x RotZ), THEN mirrors the turned eye / target, then adds the position. So the game's battle runs
  along world X. The port's battle (BattleApp: player at +z turned 180, foe at -z turned 0; positions
  reconstructed: 22 / 36 / 78 units) is the game's turned by RotY(-90). CamAxes3 moves the mirror to the port's
  axis (game z -> port x) and turns world-placed animations by -90; Place2 turns world-placed scenes the same way.
* **Joint references in effects**: a battler's motion-row joint (0x801D97F0: row + 0x4C + 4 x slot; slot 0x10 the
  last joint) may be a locator with a position RObj (Robj36Import's list); HSD reads the target's matrix after
  the target's own set-up (HSD_RObjGetGlobalPosition 0x801AFCAC), so the locator sits at the target's FINAL place.
  Wes (pkx_ken_a1): slot 6 = joint 1 -> joint 32 (the snag hand), slot 7 = joint 2 -> joint 44 (the right hand).
* **0x80208404's phases for Hyper Mode** (callers 0x8022EF54 .. 0x8022F148 in 0x8022EDEC; 0x8022E958 .. in the
  send-out 0x8022E6F0): load (0), start (1), the line, WAIT (2), STOP (3) - every one; phase 4 is used by the
  send-out only (not read). The effect rows on the USA disc: kind 0 wzx_dark_pokemon_battle, 1
  wzx_hyper_pokemon_battle, 2 wzx_noeffect_damage (the end-of-turn reminder has no smoke), 3
  wzx_dark_pokemon_battle02 (the send-out uses kind 3 instead of 0 when its state is 0x11).
* **Type-2 body words** on the disc: clip 0 or -1 (no clip), material clip 0 or -1, loop words 0 everywhere.
* **Not read**: type-4 kinds 1-12 (0x801364A8's jump table 0x80363C70: kind 0's parse 0x80137780 only), the lit
  particle TEV, phase 4.


### Rui on the lifts, the Realgam ride room, native 34's queued call, native 197's kinds (start.dol + scripts) - read (models round 7)

`src/colosseum/models/LiftDoors.lua` (edited), `models/RideRoom7.lua`.

* **NATIVE 197** (0x801C9B6C (room, door, mode, kind)): kinds 2..5 -> 0x801C8E14 at once. Otherwise mode bit 0 set
  (0x81 / 0x01: the walk-in calls) recomputes the PARTNER FLAG (r13 -0x545C): 0x8012EFB8 (partner slot 1: always
  there) and, for kind 0, 0x801C9910 (Rui's route) - kind 1 sets it without the route. With the flag every call
  (also the later 0xA4 / 0x24 / 0xC0 / 0x82) goes to 0x801C8E14; without it to native 97 (.., 0, 100).
* **0x801C9910** (the route into r13 -0x5460 (count) / 0x80467090 (12-byte points)): 0x8012B5E4 (slot 1) true ->
  no points (straight); else 0x8012B19C (slot 1, 0, Wes's position, 2.0) -> one point = Wes's position; else ten
  tries: the midpoint of Rui -> Wes plus k x (0.2 x that line turned 90 degrees, normalised), k = 1..10, both
  halves clear -> two points (that spot, Wes's position); else 0 (Rui stays: the solo native 97).
* **0x801C8E14** (room r24, door r25, mode r31, kind r26; constants sda2 -0x5570 = 5.0, -0x5568 = 10.0, -0x5564 =
  0.2, -0x5584 = 3.0, -0x5560 = 25.0, -0x5598 = 0.5): row = door table (r13 -0x7954) + door x 0x18; the set =
  0x80113F6C(row +0x14).
  - kinds 2..5: Wes / Rui put on the row's joint (+8) (0x801845E4) with offsets 0x801860F8 (x, y, z): 2 = Wes
    (0, 0, 5) / Rui (0, 0, -5), 3 the reverse, 4 = Wes (5, 0, 0) / Rui (-5, 0, 0), 5 the reverse; 0x80188AF4 (Rui
    under script control); the set plays clip `mode` from 0 at 0.5, loop mode 0. Returns 0.
  - mode 1 / 2 / 0x81 / 0x82: the OPEN clip (row +0) from 0 (0x80: sound 0x44), waited (0x800EC954). Mode bit 0
    (walk in): Wes walks to the joint - 5 on z (0x8018AACC (0, 100, 1, pos)); after 0.2 s Rui walks his points (3.0 s
    each at most: a timeout = stuck, the rest skipped) then to the joint + 5; Wes waited; Rui waited 3.0 s at most;
    both turned to yaw 0.0 over 0.5 s (0x8018805C: target = 0.0 + 2 pi x trunc(current / 2 pi) - an ABSOLUTE yaw;
    facing 0 = +z, out through the doors); waits again. Bit 0 clear (walk out): both off the joint (0x80184470),
    Wes PUT at the joint + 5 on z, Rui at - 5 (0x8018C0A8), Wes walks + 25 (to + 30), Rui 0.2 s later (to + 20),
    both waited, the flag cleared. Then the CLOSE clip (+1) (0x80: 0x44), waited.
  - 0xC0: wait for the set's clip; 0x80: sound 0x45 stopped (0x801669BC), 0x46 played.
  - other modes: clip +5 (0x04) / +6 (0x08); 0x20 = both on the joint (kind 0: Wes - 5, Rui + 5 on z; else the
    reverse); 0x10 = start at the clip's end; 0x40 = then 0xC0 (recursive call); else 0x80 = sound 0x45.
  - returns the clip's length x 2.0 / fps x 100 (as native 97).
* **NATIVE 34** (0x8012BAD0) stores (ref, a1..a4) at 0x80426BD0 + 0x18C..0x19C - nothing runs. **NATIVE 31**
  (0x8012EBD4, the field-control poll in every room's main loop) runs a stored call first (0x800F7434(ref, 4, a1..a4):
  the callee's locals 1..4) and clears it. Refs: 0x0100xxxx = the CURRENT room's function xxxx; the common
  script's read 0x059601xx (function xx: 0x05960107 = function 7, the lift arrival; 0x05960115 = function 21).
* **THE RIDE ROOM** (floor 123, D4_out_2): the common script's function 12 (every Realgam dome / tower door, five
  link rows per room) ends with native 34 (0x01000007, 163, room, code, entry) and native 95 (123, 0) - so every one
  of them rides through floor 123. Its function 7: local 5 = (code >> 16) - 4378 (below 4405) or - 4404; music 6
  (local 5 <= 4, 7, 8) or 1131 when global 34 is 0; 32; 92 / 93; 114 (0x00471000, 1) = the ride set shown (its
  function 2 hides it on load); 42 (handle, code = a camera DAT reference 0x113x1800), 0; fade in (28 2, 0.5 s);
  104 69 (sound 0x45); native 197 (room, 163, local 5, global[29 + global[2 + local 5]] + 2); native 60 (Wes / Rui,
  0, global[2 + local 5] x 90, 0); wait 150 ticks; native 34 (0x05960107, 159, 0) for code 0x11311800 / (158, 1)
  for 0x11321800 (none for the other codes); native 95 (room, entry); 33. Globals 2..28 (27 clip directions 0..3)
  and 29..32 (= 0, 2, 1, 3: kind - 2 per direction) are set by its function 9 (called from function 1). Door 163
  = D4_out_2's set 1 (object 0x00471000, joint 0, no clips of its own): the glass capsule on the tower's column.
* The ride room's main loop (function 4) shows a camera fly-by (0x123D0000) once (flag 1118), then polls native 31.
* **S1_out's bind-pose clip** (function 11 = the main loop): when flag 986 is clear and Wes is in the box
  (-45, -45) .. (0, 40) (native 58), native 51 puts Wes (0, 100) and room row 2 on clip 0, then function 8 (the
  Stand scene) runs. 0x800ECCA8 skips a clip equal to the model's current one (+0x90) unless the model's flag 0x80
  is set. Still not found: what keeps the bind pose off screen.

### Native 32 / 33, the pad mover, the bind-pose clip off screen - read (models round 8)

`models/LockIdle8.lua` (run time; installed from models/PropAnim).

* **Script native table**: 0x802E1D00, 12 bytes per native (function pointer + 8 argument-type bytes); native n
  at 0x802E1D00 + 12 n (51 -> 0x8018B76C, types 1 1 1 1 1 = scope, id, clip, start frame, loop).
* **Native 32 = 0x8012BCA4** (a scene's lock): for each of the two PAD slots (0x80426BD0 + 0x20 x slot, +4 bit 0 =
  in use; slot 0 = Wes (0, 100), slot 1 = the partner (0, 101)): the pad mover 0x8012C660(model, slot, 0.0); the
  character flags |= 0x80000008 (0x8018C7C8; flag 8 = the motion kind follows the speed, 0x80185B90 each frame);
  flags &= ~0x100, ~0x400 (0x8018C69C); 0x8018CA20(.., 0). **Native 33 = 0x8012BBA8** (the unlock): 0x8018CA20(.., 1),
  flags |= 0x700, flags &= ~0x80000008.
* **The pad mover 0x8012C660(model, slot, s)**: the character-table clips of kinds 1..4 (0x8018F4C8: idle, walk,
  run, back); s < -0.4: kind 4 alone; -0.4..0: blend 4 -> 1; **0..0.4: blend walk -> idle (0x800EC5FC) at weight
  1 - 2.5 s (0x800EC5B8)**; 0.4..1: walk alone; >= 1: blend walk -> run (weight s - 1); each set up only when that
  pair is not already playing (0x800EC578). At s = 0 it is the idle clip at full weight.
* **So**: S1_out's main loop puts Wes on clip 0 (the bind pose: ken_b1's clip 0 = 10 frames, 83 joint channels all
  constant at the joints' values, an eye-material clip) and calls the Stand scene, whose first character native is
  32: Wes is back on idle before a frame is drawn (Dolphin: Wes stands while the thugs walk). A clip a scene plays
  AFTER 32 is kept (the per-frame kind rule only swaps clips when the kind changes).
* **Characters' flag 8**: set by the room placement for every placed row (0x80113334: flags 4 and 8), by the move
  natives (0x8018AACC: 61 / 177 / 232 / 97's walks) and native 32 (Wes / the partner); cleared by native 178
  (0x801821B8) and 33. The player is created with 0x40000F00 (0x8012FFA0), the partner 0x701 (no flag 8).
* **The anim controller** (0x800E51A4, 0x170 bytes): +0x00 flags (4 = joint clips, 8 = material clips, 0x10 = shape
  clips, 0x20 = playing, 0x80 = blending, 0x4000 = an end-of-clip state the natives test first), +0x04 the model set (+4 joint clip list, +8 material,
  +0xC shape), +0x84 / +0x88 joint / material clip counts (the lists' non-null run), +0x8C loop, +0x90 joint clip,
  +0xA4 / +0xA8 material loop / clip, +0xBC / +0xC0 the blend pair; created on clip 0 (0x800ECCA8(.., 0)) at rate 0.5,
  the character code then plays the kind-1 clip (0x8018E1C4).

### Type-4 effect commands of kinds 1..12, a move's later targets, the battle layout (start.dol) - read (fx round 4)

`battle/fx/Fx4Import.lua` (import, `colosseum_fx4.lua`), `battle/fx/Cmd4.lua`, `Spread4.lua`, `Tint4.lua`, `Layout4.lua`.

* **The command objects**: a type-4 record's load (0x801DC8BC: the parse 0x801364A8, then per kind a maker - 1
  0x80139820, 5 0x80138B00, 8 0x8013D6B8, 9 0x8013DC18, 11 0x8013FBE0, 12 0x8013F000) allocates an object
  (0x80131428) and sets its callbacks (0x80131200: +8 init, +0x0C free, +0x10 start, +0x14 stop, +0x18 UPDATE
  (object, ticks) -> 0 = done, +0x1C DRAW); the manager's two processes (0x80130F68 update, 0x80130F04 draw).
  The record's start (0x801D87B0, table 0x80372628) fills the battler's model, joint (motion row +0x4C + 4 x slot)
  and the effect scale. The parse's data base is body + 0x0C (D); the object copies the parse struct from +8.
* **On the USA disc**: 1,068 type-4 records - kind 0: 955, 12: 39, 11: 30, 8: 15, 5: 14, 9: 13, 1: 2; kinds 2, 3,
  4, 6, 7, 10 never occur. None of them is a screen shake / rumble: shakes are in the sequences' camera animations.
* **Kind 9** (0x80137114; 0x8013E470 steps the keys { from, to, frames }, done past the last): D+0 count, D+4 mode
  (3: D+8 = the screen word, keys from D+0x0C; 2: screen 1, keys from D+8; 1: one value in thirds). Screen 0 =
  AFTERIMAGES (draw 0x8013DE6C): N = value x {60, 30, 20, 15}[fps mode] + 0.5 ghosts, ghost k at the clip frame
  now - (N - k + 1) x rate, material alpha 0.5 (k / N)^2 (0x800DF21C), then the model itself again. Screen 1 =
  MOTION BLUR: 0x800EF5FC (0, 0, 0x44) screen copy, a 640 x 480 quad of it white at alpha 255 x value.
* **Kind 12** (0x80136FAC): D+0 / D+4 shorts (the copy also renders the particles 0x2000 / re-read the joint every
  frame), D+8 size, D+0x0C strength, D+0x10 data size, D+0x14 mode (2: D+0x18 grow share; 1: 1.0, no word - data
  4 earlier), the WARP picture at (D + 0x3B) & ~31: the game's texture header (0x800EFD3C: u16 w, u16 h, +5 image
  count, +8 format CODE: 0x00 C4, 0x01 C8, 0x30 C14X2, 0x41 IA4, 0x42 I8, 0x43 IA8, 0x44 RGB565, 0x45 RGBA8 ...,
  image offsets from +0x28) - every kind-12 warp is I8 128 x 128 or 256 x 256. Update 0x8013F80C: size = D+8 x
  effect scale x T x (t / (T grow) up to T grow, then (1 - t / T) / (1 - grow)); strength = D+0x0C x (1 - t / T).
  Draw 0x8013F410 / 0x8013F97C: the screen copy (0x800EF5FC .., 0x45, the render mode's size) re-rendered with the
  models, a camera-facing square of half size `size` at the joint (motion row +0x54 = slot 2), GX indirect:
  GXSetTevIndWarp (signed offsets), GXSetIndTexMtx [[0.5, 0, 0.5 (s - 1)], [0, 0.5, 0.5 (s - 1)]] scale exp 1, so
  the shift = s x (I - 128) copy texels in x and y; blend none (opaque).
* **Kind 8** (0x80136C10): D+0 coordinate kind, D+4 blend, D+8 key count, D+0x0C mode (2: keys from D+0x10).
  Update 0x8013D984: the other battle models drawn into a copy (0x800D3410 .. 0x800D3190), then 0x800E61BC (model,
  D+0, D+4, copy, value) puts the copy on every DObj as a TObj (0x800DFABC: flags 0x80 | coord (D+0 = 0 -> 1
  REFLECTION, 1 -> 5, else 6) | colour map (D+4 != 0 -> 3 BLEND at blending = value, else 4 MODULATE)); the stop
  0x800E5FFC removes it.
* **Kind 5** (0x8013694C; update 0x80138DE4, init 0x80139378, next segment 0x80139074): ten floats D+0..0x24
  (scale min / range, end distance min / range, handle length min / range, y drift, rate, first spread min / range),
  D+0x28 count (at most 32), D+0x2C the fade start, D+0x30 the joint slot, a model DAT at (D + 0x5B) & ~31. Each
  copy flies a CUBIC (0x800E07E4: start +0x00, handles +0x18 / +0x24, end +0x0C) at u += rate x ticks (x (2 - t /
  fade) before the fade start), turning by slerp between two random quaternions, re-aimed with C1 continuity at u
  = 1, removed below y 0; all copies fade from the fade start to the end.
* **Kind 11** (0x80136EB4): D+0 DAT size, D+8 the clip, D+0x0C a generator, D+0x10 loop; the DAT at (D + 0x37) &
  ~31; update 0x8013FF0C places the model at the eye + forward x near x 1.1 and scales it to (2 d tan(fov / 2) x
  aspect, 2 d tan(fov / 2), 0) over its own size: a view-filling plane (colosseum titles, Sandstorm, Sunny Day).
* **Kind 1** (Thunder): vectors / floats D+0..0x48 and an RGBA8 64 x 64 picture at (D + 0x73) & ~31 - imported,
  the bolt generator 0x80139820's callbacks not read.
* **A move's later targets** (0x80211040, per target with its number): move row byte +3 (target kind, getter
  0x8011BEB4 field 5) 1 / 4 / 6 and a target after the first -> only the defender's kind-2 sequence, no wait;
  else the attacker's (wait) then the defender's. The class table 0x8035C430 (by move +0x1C) has 20 distinct
  pairs; 135 rows use the default.
* **The battle layout** (0x801C3430): spacing s by the biggest battler size class (0x801DAC24): <= -1 0.875, 0 1, 1
  1.4, 2 1.8, 3 2.75; the stage's sets scaled 1.1 / 1.2 / 1.4 for classes 1 / 2 / 3. Rows at 0x80466DE8 (+0 trainer,
  +4 / +8 POKeMON, +0x0C count, +0x0E side flag, +0x0F slot sign): side flag -> x = -40 s (trainer -65 s), turned
  +90, else +40 s / +65 s turned -90; z base -30 s x sign; one POKeMON at the base and its trainer at base - 8 s;
  two at base -+ 30 s with the trainer at the base. (Round 3's note "s by stage kind" was this.)
* **Particle generator scale** (coordinator / FRONT r4): 0x801D8B38 -> 0x801D9950 (size class -2..3: 0.5 / 0.75 / 1
  / 1.333 / 2 / 3.25, times the move special cases) is the generator's scale; the draw multiplies the billboard
  size by it (0x8016BB68), sub-generators inherit it (0x80172930).

### Thunder's bolts (type-4 kind 1), a move's effect class by move number, type-6 hold / release, the layout evidence (start.dol) - read (fx round 5)

`battle/fx/Bolt5.lua` (kind 1), `Class5.lua` (effect classes), `Fx4Import.lua` v2 (`colosseum_fx4.lua`: kind-1 integers +
`classes`), `Place2.lua` (type 6 commands 5 / 6), `Fx5.lua` (install).

* **Kind 1 object** (maker 0x80139820, 0x60 bytes; free 0x80139898, start 0x80139D10, stop 0x801398E0, update
  0x80139AC4, draw 0x80139934). The parse (0x8013657C) copies D+0x00 / +0x0C / +0x18 / +0x24 (vectors: jitter per
  frame, jitter per new point, the bolt scale, the step per new point), D+0x30 / +0x34 / +0x38 (floats: height, width,
  branch chance), D+0x3C / +0x40 (ints: bolts, branch depth), D+0x44 (colour word, r = low byte), D+0x48 (joint, then
  overwritten by the record start 0x801D87B0 case 1 with the motion-row joint of the record's slot; the model = the
  sequence battler's), the RGBA8 64 x 64 picture (D + 0x73) & ~31. Round 4 read D+0x3C.. as floats (all 0).
* **Start**: n > 1 -> each bolt lives L = T / (n - 1), bolt i starts at i x ((T - L) / n) (integers); n = 1 -> one
  bolt for T. A bolt = 200 points of 0x18 bytes (+0x00 position, +0x0C the upper point, +0x10 / +0x14 the widths) and
  a root (0, height, 0) at +0x12C0.
* **Generator 0x8013A1D4** (point, depth, width): new points = previous + step + jitter x (rand + rand - 1)
  (0x800E0BA0) until 200; the trunk (depth 0) stops below y 0 and keeps that point as the bolt's END (+0x12CC); a
  branch stops below 0.25 x its start's y or when rand > 1 / (depth + 1). Below the depth limit each new point gets
  widths (top = width, bottom = width - width / points for a branch, the trunk keeps its width) and, with chance
  branch x (limit - depth) / limit, a branch from its upper point at half the width. At the limit the widths stay 0.
* **Update** (per frame): live bolts (start <= tick < end) jitter every point by the per-frame jitter; past the
  middle the colour (all four bytes) x (end - tick) / ((end - start) / 2).
* **Draw**: blend (1, SRC ALPHA, ONE) = additive, z test without write, TEV preset 0x80314AE8 (taken as picture x
  colour), the joint (joint 0: the model's position) - END x scale as the origin, points x scale (component-wise);
  in the first half a pair shows when its upper point is above height x (1 - age / half): the bolt grows down; each
  pair a camera-facing quad (side = normalize(cross(eye - middle, lower - upper))), u across, v down.
* **USA disc**: kind 1 only in `wzx_kaminari_damage` (THUNDER, 2 records: 4 bolts, depth 3, colour (200, 220, 255,
  255), height 70, widths 2 / 2.4, scale (3, 2, 3)). Sheets: `fx5/out/sheet_thu_overview.png` (a far camera, scratch
  only) and `sheet_thu_off_on.png`.
* **Kind 11's generator never runs** on this disc: the parse (0x80136EB4) zeroes the struct word +0x14 (object
  +0x0C, 0x80136FA4) that the init (0x8013FCC4) would turn into a GSparticle bank (0x801195AC wants "GPT1"), so the
  start (0x8013FDD0) never starts generator D+0x0C (0 in every record anyway). The model and its clip are all of it.
* **A move's effect class**: 0x8020955C calls move fields 0x20 / 0x21 (getter 0x8011BEB4) = the rows at 0x8035C430
  indexed by the MOVE NUMBER (rounds 1 / 4 said "the effect id +0x1C": the u16 +0x1C of a move row repeats its
  number). Read: DEFAULT 0x80211040 (216 moves); MULTI-HIT 0x80210B08 (16: DoubleSlap .. Rock Blast) and TRIPLE KICK
  0x802103E8 - a later hit (r6 != 0) loads and starts only the defender's kind 2 (event 0x12); TWO-TURN 0x80210EC8
  (Razor Wind, Fly, Solar Beam, Dig, Bide, Skull Bash, Sky Attack, Dive, Bounce) - the charge byte 0x8038FF5A != 1 ->
  only the attacker's KIND 3 (no wait), == 1 -> the default; SELF 0x80210E5C (44) - the attacker's kind 3, no wait;
  TARGET STATUS 0x8020FAC0 (22) - the attacker's kind 1 on the first target only, no wait; NONE 0x80211164 (Teleport,
  Mirror Move, Nature Power ...: blr). 25 more single-purpose classes (drains 0x80210D04, Self-Destruct / Explosion /
  Curse / Perish Song 0x802107BC, Transform, Substitute, Spikes, Rollout, Fury Cutter ...) are not read. Events 0x11
  / 0x12 (0x801F0234) go with the attacker's / defender's start.
* **Type 6 commands 5 / 6** (0x801DCF00 / 0x801DCEA8): 5 sets character +0x18 bit 2 and keeps a constrained model's
  current matrix (0x800E7290 into character +0x5C; else 0x800E732C), 6 clears it and releases (0x800E6DCC); both reset
  the motion (0x801DEF0C (1, 0)). FLY's kind 3 rides its scene up and holds there (5); its kind 1 releases (6) near
  its end. 7 / 8 (0x801DCFD8 / 0x801DCF84: bit 3, 0x800EC96C / 0x801DA070 and back) and 9 (0x801DBC30: drop the
  sequence's camera) not ported.
* **Port**: the battle rules (STORY) resolve a two-turn move in one turn; Class5 plays the charge sequence, then the
  attack sequence in that one event (RECONSTRUCTED compression) and honours an attack event's `charge` = true / false
  (first / second turn) once the rules mark it.
* **Layout4 evidence** (what changes if BattleApp places the battlers as 0x801C3430 does, in the GAME's axes, and
  CamAxes3's compensation is removed) - NOT switched on:
  - BattleApp (STORY): MON_X / MON_Z / TRAINER_Z (22 / 36 / 78 along x / z) -> x = -+40 s (POKeMON) / -+65 s
    (trainers), z = -30 s x sign, singles on the centre line with the trainer 8 s behind, doubles -+30 s; facings 0 /
    180 -> -+90. Also Battle19.lua:961-962 (switch-in place), BattleApp.lua:214-215 / 226-227 / 264-265, and the
    online battles' trainer places (online/ColoLinkBattle.lua:236-237, ColoCoopBattle.lua:440-441). The stage's
    model sets would scale 1.1 / 1.2 / 1.4 for size classes 1 / 2 / 3 (Layout4 does it in the draw).
  - Camera: BA.CAM / INTRO_CAM (reconstructed eyes in the port's axes) would need turning by RotY(+90) or replacing
    by the game's idle camera; Cam36 / BattleCam36 battler-relative shots need nothing (they turn with the battler);
    CamAxes3's mirror-bit swap (game z mirror -> port x) and its world turn R for flag-4 animations (snag land /
    shake / miss, weather "_all", intros) would be dropped - the game's numbers apply unchanged.
  - FX: Place2's GAME_AXES world turn of scale-only / unplaced scenes dropped; Layout4.monPlace returns (gx, gz)
    instead of (-gz, gx). Unchanged: battler-anchored particles / scenes (SeqPlayer1 anchors, Attach3 hands), the
    screen-space commands (kinds 0 / 8 / 9 / 11 / 12), Bolt5 (world-vertical), Cmd4 kind 5 (random directions).
  - HUD / FRONT: nothing depends on world axes (HP boxes, target pointer via the projection); FRONT's own viewers
    (summary / Battle Mode pictures) do not use BattleApp's places.
  - Risk: every hand-tuned place keyed to 22 / 36 / 78 (round 33 flip-books Wzx33, Ps35Battle, ShadowReveal's
    framing, SnagFx1 throw lines, KoOrder1's fall) moves with the battlers; the distances also change with the
    biggest size class (s = 0.875 .. 2.75) so a Wailord battle spreads out 2.75x.

### The procedural shot's model box, its world axes, the drain classes, motion words (start.dol) - partly read (fx round 6)

`battle/fx/Shot6.lua` (box + axes), `battle/fx/Drain6.lua` (drain classes), `battle/fx/Fx6.lua` (installer, motion words).

* **The box a procedural shot frames** (handler +0x24 the character, +0x4C its box): measured ONCE, when the
  handler is made (0x801DD45C -> 0x800EB268): the character set to the first motion row of kind 0 (0x801DF160:
  the idle), frame 0 (0x800ECA78 / 0x800EC134), the box's reset byte set (0x80191460), then a display-list walk
  of every shown JObj (0x800E9E34 -> 0x800E9E90 with mask 7, callback 0x800EB414 -> 0x800DA578 with the
  attribute table 0x80315598: PNMTXIDX 0x800EB520, POSITION 0x800EB464) grows min / max / extent
  (0x80191358). The position callback reads the vertex as three floats and multiplies it by the pobj's matrix
  (ctx +0x04) or, with ctx +0x0C bit 0, the envelope matrix at ctx +0x08 + (PNMTXIDX / 3) x 0x30; envelope
  matrices come from 0x800EAFE4 (single weight: jobj +0x44 x +0x78 when 0x80197A64 returns a skeleton
  matrix, jobj +0x44 alone when it returns none). Round 36 used the bind-pose box, round 39 (Box39) the
  current pose's skinned box.
* **The fov rule 0x801D44C4 bounds the framing**: size f29 = max(0.75 x +0x04, +0x08) (both x the size-class
  factor 1.1 / 1.2 / 1.25 / 1.3 / 1.5), a = 2 atan(f29 / 2 / r), b = 2 atan(f29 / r), fov = a + (b - a) x
  lerp(profile) (profiles 0 / 0.2 / 0.35 / 0.6 / 0.75 / 1), clamped 15..85; distances 20..60 (x 0.875 / 1 / 1.4
  / 1.8 / 3, clamped 20..48 / 40..60), heights = the box's min / max y clamped 6..8 / 11 / 20. So a battler
  of box height H fills between ~1 / 2.4 and ~1 / 1.2 of the view height. MEASURED (Dolphin BATTLE NOW, fx
  round 5 movies): LUDICOLO 25-45 %, WES ~29 %, SHUCKLE 12-45 % - the game's box is ~2x the drawn model
  (LUDICOLO) and more for small SHUCKLE. **Not resolved from code**: the walk above reads as the drawn
  geometry. RECONSTRUCTED in the port (Shot6.gameBox): the bind-space vertices x their single joint's world
  matrix WITHOUT the inverse bind (multi-weight vertices skinned), at the idle's frame 0 - LUDICOLO 32.6
  units high vs ~31 needed; SHUCKLE 9.9 (still ~1.7x short). A GDB-stub read of the shot record (0x804573A0)
  and the camera (r13 - 0x7BE0) was tried: Dolphin's stub (GDBPort) works (memory reads), but the DTM movie
  does not drive the game under the stub (stuck at the no-save-file message), so no in-battle sample yet.
* **World axes in the procedural branch** (CamAxes3 covered only camera animations): shot kind 1
  (0x801D349C case 1) trucks along the game's world X at world yaw 0 - in the port turned by RotY(-90) about
  the base; the 0x400000 flag's mode test reads the battler's world Z (0x801D3318, the slot axis) - the
  port's -x (BattleCam36 reads `h.slotZ`).
* **Drain classes**: ABSORB / MEGA DRAIN / GIGA DRAIN / LEECH LIFE 0x80210D04, DREAM EATER 0x80210BF8 (table
  0x8035C430 by move number). The hit step 0x8020955C calls field 0x21's function (0x80210E54: returns 0)
  then field 0x20's with the phase in r6: phase 0 loads the attacker's kind 1, the defender's kind 2 and the
  attacker's kind 3 (0x80208750), starts kind 1 with a wait and kind 2 without (0x802085C4); phase 1 loads
  kind 3 again and starts it on the ATTACKER without a wait - the drain stream. 0x80210D04 first asks
  0x8012640C(user, 0, 0xD9) -> 0x8011BEB4(.., 0x2D): > 0 runs 0x802221EC(0x32) instead (not in the port's
  rules). The stream's particles flying from the target to the user (and the rainbow beam in the damage
  sequence) are a GPT1 generator feature the port's particle player does not draw yet.
* **Motion words** (0x801DC620): a sequence head's first word is kept as the handler's motion (+0x0C) when
  < 11; 11 -> 0 when the model has no motion 11; 12..15 -> 1 when missing. FLY: attack word 5, charge
  ("_special" / "_sp1") word 6.

### Native 70 / 168 (a character rides another model's joint), the partner's follow speed - read (models round 9)

`models/Ride9.lua` (run time; installed from models/PropAnim).

* **Script native table, correction**: native n is the 12-byte entry at **0x802E1CE8 + 12 n** (= 0x802E1D00 +
  12 (n - 2); round 8's "0x802E1D00 + 12 n" was two entries off: 32 -> 0x8012BCA4, 51 -> 0x8018B76C, 70 ->
  0x801845E4, 100 -> 0x801CB148, 168 -> 0x80184470).
* **Native 70 = 0x801845E4 (scopeA, idA, scopeB, idB, joint)**: A's character record (+0xC8 / +0xCC / +0xD0 = the
  scope / id / joint it rides, -1 = none; a ride already set is first ended with 0x800E465C(model, 1)); A's clip is
  replayed (0x800EC578 -> 0x800ECCA8); B's joint reference 0x800EE150(modelB, joint) = the joint tree walked depth
  first from the root (= 0; +1 when model flag 0x20000 is set); 0x800E4AC0(modelA, ref, 7, 0, 1): model +0x114 =
  7 (position, rotation and scale follow the joint), +0x118 / +0x11C = the carrier model / joint, A's own position
  / rotation reset to 0 and scale to 1 (last argument 1: nothing saved), flags |= 0x80000 | 0x40000. Natives 59 /
  60 on A are then LOCAL to that joint. **Native 168 = 0x80184470 (scope, id)** ends it (+0xC8..+0xD0 = -1,
  0x800E465C). Native 167 (0x801CB59C) also calls 0x800E465C (set objects; not read).
* **Users** (19 calls): S1_out fns 6 / 7 (the Stand thugs, rows 0 / 1 on the truck row 2 joint 1, placed (-12, 0,
  16) facing 90 and (15, 0, 14) facing 270, seated clips 7 / 9 looped; the truck's clip 2 drives off), fn 16;
  M2_out fn 32, M4_out fns 26 / 30 / 38, M4_bottom_1F fns 7 / 8 (Wes / Rui on a row's joint 1 / 15); D1_garage_B2_2
  ev_1 / ev_2 and M4_subway_B3 ev_1 / ev_2 fn 3 (Wes on a SET object's joint 12, ids (room << 16) | 0x1000 | k: not a
  character row - Ride9 logs them as "no carrier", the lift code keeps them).
* **Port**: rider world = carrier world x carrier joint (posed at the carrier's clip / frame) x T(local) x Ry(local
  facing); the rider's x / y / z follow it. Real app (r22 ckpt d22c_s02): before, the thugs stood at (-12, 16) /
  (15, 14) while the truck left (models9 m9before_0630); after, they sit in it and leave with it (m9after_0570 /
  m9after_0630).
* **The partner's follow speed (proposal for STORY's field/Partner44, not implemented)**: 0x8012D7F0's step toward
  the leader (no trail point / within D) = the offset scaled to min(dist - D, f) with f = the frame's int at
  (*(r13 - 0x5DA0)) + 0x54 (0x800D3088), nothing within D + 0.01; closer than 9.0 it backs off by min(9 - dist, f) / 9;
  otherwise toward the newest trail point cut on the circle of radius D (0x8012D39C), the step projected on that
  direction (cut to the segment, t in [0, 1]). 0x8012CA84 turns the step into the stick: s = |step| / (walk
  stride per frame), **capped at 1.0** (0x8012CCB4..CC4), so the pad mover never blends walk -> run for the
  partner: in the game Rui only WALKS after a running Wes and falls behind on stairs / rings; the recovery is the
  STUCK rule (100.0+ behind: 300 frames, then the newest trail point passing 0x800E3C64). So the port's lag on the
  Realgam ring stairs matches the game's speed rule; what differs is where Rui steers when the newest trail point
  is round a balustrade - Partner44 should take trail points NEWEST-FIRST only while the segment from Rui to the
  point is clear (0x8012D39C's circle cut), else the next older one, as the game's trail is laid every 12.0 units
  on Wes's own path (Rui then walks his path, not across the rail). Not checked against Dolphin.

### The colosseum challenges' presentation in battle; the credits floor's restart place (start.dol, common_rel) - read (round 48)

`src/colosseum/Round48Import.lua`, `battle/Colo48.lua`, `field/Ending48.lua`.

* **The battle's phase list** (0x80375BB4.., 12-byte rows: phase function, cleanup, 0xFF000000): ... 0x8020D784,
  0x8020D698, **0x8020C15C** (the presentation), 0x8020D1FC (the sides), 0x8020CA98 (the send-outs), 0x8020BFA0 ...
* **Battle start** (0x801EFA08): accessor kind 0x12 (0x8020DD44: the battle's FIELD row +0x10) -> 0x801659FC (id, 1000,
  255) = 0x80165A44 with r6 0 = native 105's path (the second slot: effect rows loop). The six colosseum field rows
  carry effect rows here (the crowds); then 0x8020C840 (the LOAD step).
* **Battle data accessor** 0x801F54A4 (obj, id, kind, arg), jump table 0x803754AC: kind 0x0D the battle row, 0x0E
  its field index, 0x10 the field row's +0x08, 0x11 0x8020DD80 (the music), 0x12 0x8020DD44 (the field's +0x10), 0x33
  the battle KIND row's +0x17 (0x8020E488 -> 0x8020E260; the kind table r13 - 0x78DC, 0x20-byte rows, count r13 -
  0x78E0). Field accessor (0x801F6738, rows 0x18): kind 1 +0x04, 2 +0x02, 3 +0x14 + 2k, 4 +0x00, 5 +0x08, 6 +0x0C,
  7 +0x10.
* **Battle row +0x14** (u32, 0x8020DFC0): a kind-4 event number (table 0x803727C8) - the ROUND'S NAME: the story's
  challenge rows (fields 33 Phenac, 34 Pyrite, 35 / 36 The Under, 37 Mt. Battle's crater) cycle round 1 / round 2 /
  semifinal / final (wzx_battle_name_01 / 02 / semi / final `_scenario`); Realgam's rows (field 38) have none.
  **Battle row +0x0C** = the battle's song (0x8020E008; the colosseum rounds 0x1A / 0x17 / 0x18 / 0x3F8).
* **Field row +0x08** (u32): kind-4 number of the colosseum's FLY-OVER (wzx_colo_intro_<arena>: water / earth /
  cylinder / bottom / crater; casino 0 - Realgam's round scenes are D4_casino_colo's script), **+0x0C** a song (the
  crater's), **+0x10** the crowd (above).
* **LOAD 0x8020C840**: onto the foe trainer's handler (0x801DDD28 (h, n, 4, 0)): the battle row's +0x14, the field's
  +0x08; kind 0x33 set -> one of the u16 list 0x80375970 (count = byte r13 - 0x7B08; wzx_trainer_enter_a..e) by
  0x800E0C54 mod count, kept at r13 - 0x5228; sequence 0x5F (wzx_intro_zako) when the trainer's field 8 is set.
* **PLAY 0x8020C15C**: with the field's +0x08: both sequences start (0x801DA9E8) together; wait while the fly-over
  plays (0x801DA94C, one frame 0x800F0308 per test), then the kind-0x33 pick, then the round's name; each wait reads
  the pad (0x80103BA8) when no fade runs (0x801C40F0 (0)) and a press of bit 0x20 sets the skip: fade out
  (0x801C41C8 (3, ..), 0x801C40F0 (1)), the sequences stopped (0x801DA9B4), fade in (type 2) after the zako part.
  Then the music (kind 0x11: the battle row's song, else the field's +0x0C, else the trainers' (accessor 4), else 1)
  -> 0x80165A20 (song, 0, 0xFF); then kind 0x33: message variables 0x22 / 0x23 (0x801F8000 / 0x801F8100 on the foe
  trainer), the picked entrance sequence with line 0x766D (0x80262490 .. 0x8026246C); at the end the sequences are
  removed (0x801DA8C4).
* **Battle Mode's round texts** (system_tool "Battle N" / "Semifinal" / "Final", 0x80060434; window 0xC8's line) are
  Battle Mode's only; the story shows the round as the 3D sequence above.
* **The credits floor's Main** (0x80035F64), corrected: the three save-area words (0x80135030 on area 1: field 5 ->
  +0x14, 7 -> +0x1C, 8 -> +0x20) are the restart place read back by 0x80113FE8 (floor, from, entry: 2 / 1 / 1 = the
  new game's, S1_shop_1F); after the question **0x80113828 (2, 1) is native 95's function** (native table row 95):
  a floor change, with 0x8011288C (0, 0x05960008) = the arrival's script (common function 8; +0x28 / +0x2C of the
  warp block 0x80408378). Round 46 read it as "process 2, the title".
* **D4_casino_colo after the credits**: fn 2 with flags 1144 and 1143 clears 1141..1143; its loop (fn 4) then finds
  2497..1140 set and 1141 clear and calls fn 12 (EVICE's scene); fn 13 picks other battles when 1144 is set.

### The presentation step's other parts, class songs, EV yields; the ride's end (start.dol, common_rel) - read (round 49)

`src/colosseum/Round49Import.lua`, `battle/Colo48.lua` (r49 parts), `battle/Ev49.lua`, `field/FieldScene8.lua` (168).

* **PLAY 0x8020C15C, corrected order**: (1) only with the field's +0x08: fly-over + round name start together; wait for
  the fly-over; with kind 0x33 set, the RANDOM entrance pick (LOAD's 0x80375970 pick, r13 - 0x5228) plays next with NO
  line (0x8020C338..0x8020C3B4); then the wait for the round's name. (2) trainer accessor kind 8 index 0 (0x801FCBBC:
  trainer +0x24, the pre-battle line) non-zero -> sequence 0x5F (wzx_intro_zako) + that line (0x80262490), waited, the
  line closed (0x8026246C). (3) the music (kind 0x11). (4) kind 0x33 set -> variables 0x22 / 0x23 (0x801F8000 /
  0x801F8100), the TRAINER'S OWN sequence = trainer accessor kind 7 (0x801FCBF0: trainer +0x0C), 0 -> 0x5F, with line
  0x766D. Round 48 played the random pick with line 0x766D at step (4).
* **Battle music 0x8020DD80, third case**: battle row +0x0C, else field +0x0C (accessor kind 6), else slots k = 0..3:
  trainer id = battle row +0x18 + 8k (0x8020E068), trainer accessor kind 4 (0x801FCC64: trainer +0x02 = CLASS) ->
  class row (r13 - 0x7904, 0x0C-byte rows, 0x801FBD58) +0x08 (0x801FBD10) = song, first non-zero; else song 1.
* **Trainer row** (0x34): +0x02 class, +0x0C entrance sequence (kind-4 number; 37 rows set on the USA disc), +0x24 /
  +0x28 / +0x2C lines.
* **Species row EV yields**: 6 x u16 (HP, ATTACK, DEFENSE, SP. ATK, SP. DEF, SPEED) at the name column + 0x78 (base
  stats + 0x6C, yields 12 bytes on); checked on 12 species. The game's own EV-gain code is not traced (Ev49 uses
  Gen 3's caps 255 / 510).
* **The kind-11 card on the screen pass**: CmdlMesh's GX cull mapping holds for canvases (flipY -1); drawn straight to
  the screen (Colo48 draws the card after BattleApp has put its 3D canvas on the screen) the mapping is the other way
  round - the round card's MObj cull 2 culled its front faces (round 48's "drawn but invisible"). The port draws
  the cards into their own canvas (the canvas mapping, the graphics frame's scene state set aside).
* **Native 168** (0x80184470, end a ride): field/FieldScene8's round-8 handler ("stand") is in the scripts' native
  table, which is asked before the cutscene's table where models/Ride9 put its own 168 - so a ride never ended and
  the next native 59 placed Wes / Rui RELATIVE to the carrier's joint (the UFO stops: Wes at joint + stop point, off
  the floor, "invisible"). Callers: M4_out fns 26 / 27 / 30 / 38 (UFO, item 503..507 -> g5 1..5), M2_out fn 32,
  M4_bottom_1F fns 7 / 8, S1_out fns 8 / 16.

### TEX_BUMP TObjs are colour layers (models round 10)

User bug "ONIX's textures are broken": 17 of Onix's 20 MObjs drew plain lit white (no texture) since round 5.
From start.dol's HSD library:
* **0x801BC33C** (TObj assign resources, called from the MObj compile 0x801A6FF0): over the chain, the LAST
  TEX_BUMP TObj (TObj +0x4C bit 0x01000000) keeps a texmap id and gets two texcoords (coord and coord + 1, the
  second a GX_TG_BUMP emboss coord, set up by 0x801BDA58); any other bump TObj gets id 0xFF (not drawn). The last
  TOON (coord 4) TObj likewise.
* **0x801A7128** = the MObj class's make-TExp (class +0x44, set by 0x801A6A34): for every TObj whose lightmap has
  DIFFUSE / AMBIENT (0x50), then SPECULAR (0x20), then EXT (0x80), and whose id is not 0xFF, it calls the TObj
  class's make-TExp **0x801BC8BC** (TObj class +0x44, set by 0x801BBAC8) - neither tests the bump bit, so a bump
  TObj's texel goes through its COLORMAP op like any other TObj.
* Onix's TObjs are 0x01030010 = UV, DIFFUSE, COLORMAP BLEND, bump, blending 1.0: the rock texture replaces the
  material colour. Sharpedo's bump TObjs are BLEND at blending 0.0: lerp(prev, texel, 0) adds nothing - the real
  reason they are not its colour map.
* Port rule (models/BumpTObj10, used by HsdScene meshFor, TevImport.layers, MatAnimImport layerOf): a bump TObj
  is skipped as a colour layer only when its colour op adds nothing (BLEND < 0.001, NONE, PASS) or it is not the
  chain's last bump TObj. Disc census (all 1,805 DATs, 30,697 MObjs; 129 carry a bump TObj): the base map changes
  on 27 MObjs in 6 models - Onix 17, Registeel 3, the egg 3, Seedot 2, Torkoal 1 (its shell drew see-through: the
  other TObj is RGB_MASK), Huntail 1. No contributing bump TObj is ever an extra (GfxLayers) layer. Import change
  (needs a cacheVersion bump).
* Not drawn: the emboss relief (the coord + 1 GX_TG_BUMP stage subtracting the light-shifted texel).

### GX_VA_NBT vertex normals (models round 10b)

User follow-up "part of Onix is darker than one of his boulders": after the bump rule, Onix's 17 bump parts drew
flat and darker than its 3 plain parts. Their PObjs carry vertex attribute 25 = GX_VA_NBT (normal + binormal +
tangent, the inputs of the emboss bump) instead of GX_VA_NRM (10): on the disc 153 PObjs in 24 POKeMON DATs
(Onix 17, Sharpedo 20, Groudon 14 (+ shiny 14), Regirock 12, Corphish 13, Claydol 7,
Rayquaza 7 (+7), Kyogre 6 (+6), Shelgon 5, Lunatone 3, Registeel 3, the egg 3, ...), all indexed (u8 / u16), cnt 1
(GX_NRM_NBT), f32, stride 36 - the normal is the first three floats. HsdScene decodePObj read only attr 10, so those
vertices kept the default normal (0, 1, 0): lit as if facing up. Fixed (two "-- models r10b" lines: read attr 25's
first three components as the normal; a direct NBT is 9 components). Import change (needs a cacheVersion bump).
Same material / colours / blend on all of Onix's boulders (amb 808080, dif FFFFFF, BLEND 1); its two face-plate
textures are darker by data (mean 70 / 73 vs 163). The emboss relief from the binormal / tangent is still not drawn.

### The battle transitions: field -> battle -> field (start.dol) - read (move fx round 7)

`battle/fx/Fx7Import.lua` (import, needs a cacheVersion bump), `battle/fx/Trans7.lua` (run time; installed from
field/FieldBattle18, one "-- fx r7" line), hook line FieldImport.lua "-- fx r7".

* **0x8020DAD0** (native 102; native 152 0x801CA5C4 and Battle Mode 0x80069A60 call it too): the battle row
  (0x8020E0F8: 0x38-byte rows at r13 - 0x78CC, count at *(r13 - 0x78D0)) **+0x10** indexes the TRANSITION TABLE
  0x80375980 (12-byte rows, count u32 at r13 - 0x7B00; the USA disc has 11): +0x00 u8 copy the field's frame
  first, +0x02 u16 sound (0x80166AB8 (id, 0, 0) after the start), +0x04 f32 the callback's own timer, +0x08 the
  SETTER. 0x801C4164 (9, setter, copy, 1.0, timer) = 0x801C423C (the copy: 0x801C432C, an EFB copy of the next
  frame into a texture, waited for; the setter stores the per-frame callback at the fade record's +0x0C) +
  0x801C41C8 (9, 1.0). Rows' use over the 566 battle rows: 6 (random of two swirls) 238, 9 (ring) 112, 3 (balls)
  97, 10 (black; Battle Mode's rows) 63, 4 (water) 25 (EVICE, the colosseum finals...), 8 (fade) 23, 5 / 7 / 1 / 2
  / 0 one to four each.
* **The fade record** 0x80456E30: +0x00 mode, +0x01 active, +0x02 type, +0x04 time, +0x08 elapsed, +0x0C the
  callback, +0x10 the copy, +0x14 / +0x18 the callback's own time / elapsed. Type bits: 0x8 = custom (mode 3,
  or 4 with bit 1), bit 0 = out (else in), bit 1 = black (else white; colours r2 - 0x56F4 / - 0x56F8). Mode 4
  never advances (held); 0x801C4078 clears it. 0x801C43F4 (every frame): elapsed += frames / rate for modes
  1..3, calls the callback (active, copy, elapsed, time, own elapsed, own time) - a 0 return drops it - and for
  modes 1 / 2 draws a 640 x 480 quad (GX blend SRCALPHA / INVSRCALPHA; the GS wrapper's blend table 0x803145A8).
* **Battle start** 0x801EFA44: 0x801C41C8 (8, 1.0) = mode 3, 1.0 s: the callbacks read elapsed / time as the
  REVEAL r. **Battle end** 0x801EFF44: type 3 (to black, 1.0 s, waited); back on the field 0x8020DD10 type 2 (from
  black, 0.5 s) unless flag 0xE05 (the lost battle's whiteout).
* **The callbacks** (setters 0x801C4864 .. 0x801C4A1C; helpers 0x801C63C0 = the copy as a centred quad (-320..321,
  -240..241) scaled / turned (deg) / alpha 255 (1 - a)(1 - r); 0x801C6688 = black with alpha 1 - r; 0x801C6908 =
  0x800E0C04 mod n; state record 0x80457030: +0 / +4 common.fsys wipe_ball00 / wipe_ball01 (file ids 0x0F86 /
  0x0F87, type 0x12, loaded by 0x800F92D4), +8 frame count, +0xC direction, +0x10 v, +0x14 d, +0x18 cap; 0x801C68D4
  divides v / d / cap by 3):
  - 0x801C54FC black; 0x801C5530 black + the copy at (1 - own)(1 - r).
  - 0x801C6008 (0x801C5F6C direction 2 sideways, 0x801C5ED0 direction 8 up / down; 0x801C6274: v 0.3, cap 128,
    a coin flips v / cap; the copy is RE-TAKEN EVERY FRAME (0x800DC390 with a callback returning 1) - feedback):
    the copy, then two copies shifted by d / 1.5 d on the axis, turned n / (45 (1 - r) + 1) / -1.5 x that, a = 0.4;
    d += v (capped), v += 0.5 r (sign kept).
  - 0x801C4CB8 ring (0x801C53BC: v 0.1, cap 16, feedback): two copies at +-d (a 0.5), and wipe_ball01 scaled
    1 + n / 150 over the centre in two TEV stages (ball alpha x vertex alpha; the colour from the copy; the second
    stage's register colour is not traced).
  - 0x801C5898 balls (0x801C5D60: one copy, no feedback): black, the copy fading over the own timer, two wipe_ball00
    (256 px) from (-128, 364) / (768, 116) rolling right / left (speed +4 a frame up to 48, angle += 360 step /
    804.248, x in -256..896), eleven trail copies (alpha 255 - 21 k) shifted every 4th frame.
  - 0x801C55D8 water (0x801C5748 -> 0x801C71B0 (40, 30, ...): a 41 x 31 height grid of 16-px cells, two buffers,
    0x801C7090 the damped wave coefficients (c 0.7, d 1, t 1, mu 0.001), 0x801C6EE4 the step, 0x801C6D78 five drops
    (centre 16, corners 8, half on the 8 neighbours)): black, then the grid textured with the copy (fixed UVs), LIT
    by per-vertex normals (0x800D5F34; light setup 0x800FE4D4 not traced), alpha (1 - own)(1 - r).
* **Not a battle transition**: 0x801C409C (from 0x8012AD50) = 0x801C4A44, a dark-red (0x1F0808) additive pulse over
  0.5 s with sound 0x54.
* **Port (RECONSTRUCTED parts)**: the game holds the field part until the battle has loaded; the port's battle is
  ready at once, so the field part lasts the row's own timer (2.5 / 0.5 / 0.1 s), the battle does not update during
  it; during the reveal the feedback copy keeps the last field-part frame (the game's copy then holds the battle);
  the water's shading and the ring's colour stage. An older cache (no colosseum_fx7) uses row 6's random swirl for
  every battle. Battle Mode / link battles that do not start through FieldBattle18 get no transition.

### Double Team's black user is the game's own (move fx round 7)

wzx_kagebunshin_special: a path scene (the user runs side to side), kind 0 target 1 (the stage 128 -> 68), kind 9
screen 1 (motion blur 0.35) and kind 0 **target 2 128 -> 0 -> 128** (0x8013B268 -> 0x800E5BE0: the colour goes to
every material record's +0x0C, default 0x7F, and the MObj is recompiled). Dolphin (fx5 movie f3, SHUCKLE's
DOUBLE TEAM) shows a black SHUCKLE with see-through black afterimages: the port's silhouette matches. Tint4 now
gives a translucent draw (Cmd4's screen-0 afterimages) its share of the key instead of an opaque multiply.

### Generators placed on another battler (lead, move fx round 7)

0x801D8B38 (a type-3 record's start): with the record's +0x1C bit 0 set and +0x08 > 0, 0x801DCDA8 finds another
run-time record; when its +0x70 <= ours, its +0x04 == 2 and its +0xA4 is set, that character (not the handler's
+0x24) gives the generator's position (0x800E3D98) and turn (0x800E3D6C) - the likely "the other battler" anchor
of the drain streams / target-ward beams. Not ported yet.

### SELF-DESTRUCT / EXPLOSION, the species' own sequences, a sequence's end marker, the camera-front overlay (start.dol) - read (move fx round 8)

`battle/fx/Boom8.lua`, `Drain8.lua`, `Fx8.lua`, `Fx8Import.lua` (`colosseum_fx8.lua`), `Cmd4.lua` (kind 11).

* **The battle script commands** (table 0x8027A00C, Gen 3's numbering: 0x09 attackanimation 0x80226FD4, 0x0A
  waitanimation 0x80226F0C (one byte: 6 = until the playing sequence is done, else a motion timing word), 0x78
  faintifabilitynotdamp 0x8021D090, 0x79 setatkhptozero 0x8021D010 ...) and **the effect -> script table** at the
  unaligned 0x80379BFF (read by 0x80219FB8, `lwzx` by effect x 4). attackanimation calls the move's effect class
  (0x8020955C) with the phase = a byte at 0x8038FFF9 that every attackanimation adds 1 to (Gen 3's animTurn).
* **Effect 7's script** (0x8037613C): attackcanceler, attackstring, ppreduce, faintifabilitynotdamp, setatkhptozero,
  waitstate; the attacker's animation (phase 0) on a hit and on a miss (the call at 0x803761D6 plays it too),
  waitanimation 6; per target: the damage steps, accuracycheck (miss: playanimation 0x17, the miss line), attackanimation
  (phase 1), waitanimation 5, the hit, the HP bar, the lines, tryfaintmon (target), moveend, jumpifnexttargetvalid;
  then tryfaintmon (attacker). 0x8021D090: 0x801F349C(0, 6) looks for DAMP on the field - found: string set 0x42 and
  the script 0x803797BB (the line, no faint); else the attacker's HP box shown value is set to 0 at once
  (0x80011E68 writes box +0x1A; 0x80011CF0 would start a drain). The damage (0x80232110): move field 9 = 7 halves the
  defense (0x80232934); the spread cut (0x80232AB4 / 0x80232C10) needs target kind 4 and two defenders standing.
* **Effect class of moves 120 / 153** (0x8035C430 rows: 0x802107BC / 0x80210880 (returns 0)): phase 0 loads the
  attacker's kind 1 and the defender's kind 2 and starts the attacker's with NO wait; phase 1 starts the defender's
  kind 2 with no wait.
* **The move -> sequence lookup** (0x801DDEE4): a POKeMON handler (+0x75) with species +0x70 searches the 16-byte rows
  at 0x80373750 first: +0x00 u8 variant, +0x02 u16 species, +0x04 u16 move, +0x08 archive, +0x0C file; kind 1 rows
  1..0x11B, kind 2 0x11E..0x129, kind 3 0x12C..0x15D, kind 4 0x160; a non-zero variant byte for kinds 1 / 3 below
  0x801DDC10's count searches 0x162..0x16D. USA disc: 282 / 12 / 50 species rows, 12 variant rows (e.g. GRAVELER and
  ELECTRODE's SELF-DESTRUCT, ELECTRODE's EXPLOSION).
* **Type 1 = the sequence's end timer**: body +0x00 mode (0: +0x04 x the frame rate (0x800D37CC) / 60 ticks, 1: +0x04
  ticks, 2: a float, 3: a list -> mode 0 / 0), +0x7C its length; started at its key time (0x801D84F4 case 1), when it
  runs out (0x801D81CC case 1) the sequence's done byte +0x15 = -1 (a record in state 3) or 1; the sequence update
  (0x801DB988) is alive only while +0x15 is 0 and a record waits or runs; waitanimation 6 (0x801DA5C4) and the
  attacker's wait 1 (0x801DA94C) end on it. 691 type-1 records on the disc (690 mode 0). The port waits for the
  first timer's end (records keep playing: whether the game's stop also ends running generators is not read).
* **Kind 11 lifetime** (0x8013FF0C): alive while the model's joint animation plays (0x800EC1BC / 0x800EC954) or, with
  none, while it has a material animation (0x800EC1B0) that has not ended (0x800EC1C8). SANDSTORM's sand screen has
  only material clips (95 frames).
* **Drain order** (Gen 3 absorb script): the attacker's HP up and the drained line come before tryfaintmon (target).
* **Not read here**: what the drain stream's generators aim at - gigadrain_special's records carry record flag 2 (bit
  1 -> 0x80118FB0's follow argument) and generator flag bits 0x10A7 (0x80169340.. set the generator's +0x88 bits);
  the 0x801D8B38 anchor (record flag bit 0 + anchor > 0 -> an earlier type-2 record's character) is not used by the
  drain sequences looked at.

### Item boxes: the open sequence, natives 115 / 116 / 117 in field rooms, envelope weights (start.dol) - read (models round 11)

`models/BoxOpen11.lua`, `models/SetClip11.lua`; two `-- models r11` lines in `HsdScene.lua`, one in `field/Box25.lua`.

* **The box object (0x80116164 mode 2, press A)**: kind 1 (t_box_00): 0x8018B76C(obj, clip 1, frame 0, loop 0)
  (every 0x8018B76C clip runs at 0.5 a tick: sda2 -0x5EFC -> 0x800EC9DC), sound 0x3C2, then 0x8018B07C(obj, 1) polls
  the model's "clip ended" bit (word +0 & 0x2000, 0x800EC954) once a tick (0x800F0308) - the item is given only after
  it; then clip 2 (open, loop) + 0x8018C7C8(obj, 1) (obj +0x24 |= 1), the taken flag (0x80190528), the give
  (0x80115E6C). Kinds 2 / 3: hidden (0x8018C1E8(obj, 0)), no clip. Mode 0 (load, taken): clip 2 + flag 1; mode 1: clip
  0 twice. No camera. t_box_00's clips are 10 frames each: clip 1 squashes joint 4 (frames 2-6) and swings the lid
  joint 6 to -1.79 rad at frame 3, settling at -1.36 (clip 2's constant) = 1/3 s at 60 Hz.
* **0x8018B07C's only other caller is native 117** (0x801CB708): nothing else in start.dol waits for a clip's end.
* **Native 115 (ref, clip, frame, loop)** = 0x801CB834: 0x80113F48 finds the object; a character (0x8018D998) ->
  0x8018B368; a set's model (0x800F9318) -> clip (0x800ECCA8), frame (0x800ECA78), rate 0.5 (sda2 -0x5550,
  0x800EC9DC / 0x800EC308), loop (0x800ECB74), start (0x800EC990). **116 (ref)** = 0x801CB7C4: character ->
  0x8018B220, set -> 0x800EC96C (stop). **117 (ref, wait)**: a set: yields a tick while its clip has not ended
  (wait != 0) else answers 0; 1 once ended. USA disc: 48 x 115, 12 x 117, 1 x 116 (12 in *_ev_* event rooms).
* **Envelope setup (0x801AAEA8)**: the FIRST envelope node's weight (node +8) is compared with 1.0 (fcmpo, >=): at or
  above, the vertex follows that joint ALONE (jobj +0x44, x jobj +0x78 when an envelope model matrix is set) and the
  rest of the list is never read; below, sum(w x mtx x inverse bind) over the list (no normalising). The PObj load
  (0x801AD354) builds the nodes (0xC bytes: next, joint, weight) from the (JObj*, f32) pairs as they are. On the USA
  disc 3 models carry lists whose first weight is 1.0 with more joints (sum 2.0): Forretress (2), Rapidash (3),
  Porygon (1) - the port summed them (Forretress's red rims drawn twice their size, as two long struts).

### Held items in battle, the text colour code, native 51's clip rate (start.dol) - read (story round 50)

* **A battler's held item** (0x802040E8), **hold effect** (0x80203FE4 -> 0x80123090 -> item field 7) and **parameter**
  (0x80203EDC -> 0x80122FF4 -> item field 10); all three answer 0 while the battler's status 0x3D blocks the item.
  The item-row field getter 0x80142CF4 (fields 1..0x21, jump table 0x80367DE8): field 7 = u16 at +0x0A (the hold
  effect; Items26's byte +0x0B is its low byte), field 10 = u32 at +0x18 (the parameter, the cache's `v`). 0x80122FF4
  answers 99 for effects 26 / 30 while the byte r13-0x65A0 is set (a test switch). The effect numbers are Gen 3's
  (1 RESTORE_HP .. 66 STICK).
* **Hook points**: 0x8022BE2C the "normal" check (jump table 0x8039A3C8 over effects 0..0x2B; a second argument
  0 / 1 / 2 picks the pass); 0x8022BB84 King's Rock (0x1E) / Shell Bell (0x3E) after a hit; 0x8021AC1C and 0x802271E0
  Focus Band (0x27); 0x802284B0 the evasion item (0x16); 0x80211170 the critical stage (0x3F with species 0x71, 0x42
  with 0x53, Scope Lens); 0x80232110 the damage's stats (type table 0x80279ED0: 17 byte pairs effect -> type, the
  attacking stat x (100 + param) / 100 by the type's category; Choice Band x150/100; 0x22 Soul Dew species 0x197 /
  0x198; 0x23 / 0x24 DeepSea items species 0x175; Light Ball, Metal Powder, Thick Club); 0x8021FAD4 the move pick
  (Choice Band's lock); 0x8022D084 a POKeMON's entry (0x20 prize, 0x17 White Herb); 0x8022B5C8 Mental Herb (0x1C);
  0x802232F4 EXP (0x19 Exp. Share, 0x28 Lucky Egg x150/100).
* **HP tests**: 0x80122BC0(mon, n) = HP <= max / n (unsigned compare); 0x80122B50(mon, n) = max / n, at least 1.
  The flavour relation 0x80201400 -> 0x80120D6C(mon, flavour): -1 = the nature dislikes it (a flavour berry confuses).
* **The lines** are fight-table lines (Gen 3's battle strings); the picture before an item line is the status
  sequence wzx_kinomi_status on the holder (port: battle/Held50).
* **Text colour code**: 0xFFFF 0x08 takes FOUR argument bytes (R G B A). The gender signs (common 0xD67 / 0xD68) are
  colour, sign, colour back to white; read with no argument bytes the colour became characters ("??").
* **Native 51** (0x8018B76C) plays a one-shot clip at 0.5 a tick (sda2 -0x5EFC); the clip has ended once the frame
  reaches the clip's end frame (not end - 1).

### JOBJ_INSTANCE joints (flag 0x1000): the game draws the child again (start.dol) - read (models round 12)

* **The model display 0x800E9E90** (the game's JObj draw walk; it and 0x800EA820 are the only callers of the billboard
  maker 0x80197B6C): a joint with flag 0x1000 (and not 0x10 HIDDEN) gets its matrix and its child's matrix set up
  (0x8019D9DC when dirty), then extra = jobj.mtx * inverse(child.mtx) (0x800A2EB4 / 0x800A2D98), times the matrix it
  was handed when there is one; the CHILD alone (not its next siblings) and the child's own subtree are then drawn
  under that extra matrix (recursive 0x800E9E90, r4 = the product). The child is an ordinary joint that also lives
  elsewhere in the same set (drawn there as usual); each instance draws ONE MORE copy, placed so the child's world
  matrix lands on the instance joint's. An instance whose child is again an instance nests: N * inv(B) * B * inv(A)
  = A drawn on N. AnimJoint / skeleton walks still skip an instance's child (no joint numbers change).
* **On the disc** (scratch models12 lua/inst12c.lua): 63 room DATs, ~1,000 instance joints, every child also a normal
  tree joint; none in character / POKeMON DATs. Examples: Phenac M1_out set 7 = 7 instances of the palm (15-joint IK
  tree) + 7 of its round planter base, set 8 = 4 copies of another part; M1_out_bf 9 palms; Realgam D4_out /
  D4_out_2 = the desert floor / road tiles (11 + 12 copies each); Realgam tower D4_tower_1F_2 108 (stands, rails),
  D4_tower_1F_2_bf 180; the lab floors (D1_labo_* 24 / 50 / 21 / 53), the garage, M4_out (10), the subway, the
  Phenac / Agate houses, shops, PCs, Phenac stadium (17).
* **Port** (models/Instance12 + "-- models r12" lines in HsdScene.fromJObj): static decodes (rooms, stages) queue each
  (instance, child, outer); after the draw walk each child is walked again alone and the vertices it appended are moved
  by outer * world(instance) * inverse(world(child)). Skinned decodes are unchanged. Not covered: the two small
  SKINNED prop sets with instances (D4_out_2 set 6, M4_enter_1F set 2) and M4_bottom_colo's 2 moving instances (the
  copies stay static there / missing in the prop model). IMPORT CHANGE (cache bump).
* **King's Rock's move flag**: 0x8022BB84 reads the move's field 0x12 through 0x8011BEB4 (jump table 0x8035C35C) =
  0x8011C880 = byte +0x0B of the move row. Not in the cache yet (the port's move rows keep +0x00..+0x06, +0x18, +0x1C,
  +0x20, +0x2C): a later import should add it.


### The send-out run, the snag ball after its last shake, BATTLE MODE's transition (start.dol) - read (move fx round 9)

`battle/fx/SendOut9.lua`, `Snag9.lua`, `Trans9.lua`, `Fx9.lua` (installed from fx/Fx8); "-- fx r9" lines in
fx/SnagFx1, fx/Fx8, front/BattleMode5 (after its battle starts), online/ColoOnline (battle3d).

* **The intro's send-out** (0x8020CA98, per side with a trainer): 0x801FBC20(trainer, mon, 1) starts the ball row's
  THROW ONCE (the port started one per POKeMON), 0x8020CFE0 puts up the "Go! ..." line (0x802624CC), then
  0x801FBC20(.., 2) waits for the THROW (0x801DA94C). Then the loop at 0x8020CE38 runs, FOR EACH POKeMON IN TURN, the
  send-out 0x80208C18 phases 1..4: 1 starts OPEN; 0x80265598 opens that POKeMON's HP box right then (the box is up
  while the ball flies); 2 waits for OPEN; 3 starts OUT; 4 waits for 0x801DA5C4(0) (role 0: 0x801DB3F8 answers the
  sequence's own start word +0x10 - at once), plays the cry (0x80166A50), waits for OUT, then a shiny POKeMON's
  sparkle (kind-4 0x67) started and waited. Phase 0 loads OPEN (ball field 0xE), OUT (0xF) and 0x67; phase 5 removes
  them.
* **0x801DA94C ends at the first type-1 timer** (fx round 8): the Poke Ball's THROW / OPEN / OUT wait 42 / 50 / 148
  (ESPEON) ticks = 4.0 s for one POKeMON; the port waited each sequence's last key (70 + 180 + 180, both POKeMON at
  once). Dolphin's BATTLE NOW (fx5 movie f2: Go! -> command menu ~4.1 s) agrees.
* **0x801DA5C4 / 0x801DB3F8**: picks the first handler with +0x74 set and a playing sequence (+0x6C); role 6 = the
  done byte; other roles: a timing word by the sequence's kind +0x2E and the motion +0x0C (kinds 3 / 4: motions 0 /
  0xB / 0x10 -> role 0 = 0, roles 3..5 = row +0x0C, 6 = +0x10; motions 8..: +0x0C / +0x10 / +0x14), added to the
  start word +0x10, compared with the clock +0x00.
* **The snag order** 0x80213E94 / the ball's 0x802087C0: mode 0 loads the five ball sequences, mode 1 plays SNATCH,
  LAND, SHAKE x max(1, min(3, n)), MISS (n < 4) - each 0x801DA9E8 + 0x801DA94C; n = 4: thrower phase 4 (event 0x57),
  sound 0x5D (0x80132A38), line 0x771F, fanfare 0x3F6, thrower phase 5, 0x8026246C; n < 4: mode 2 starts POKE OUT,
  the break-out line (table 0x80279E1C), mode 3 (0x801DA224 with the result byte, then waits POKE OUT); then thrower
  phases 2 / 6 and mode 4 = 0x801DA8C4 on all five - the ball's sequences stay loaded until the very end. SHAKE is one
  loaded sequence started again each time. Waits (end markers): ATTACK 217 of 502, LAND 85, SHAKE 80, MISS 30 ticks.
* **A sequence after its timer**: 0x801DB988 updates it only while its done byte is 0, so it stops where it is; its
  models are removed by 0x801DA8C4. Port (Snag9): LAND / SHAKE / MISS hold at their marker (models drawn, frozen), a
  restart replaces the held one, all are let go after POKE OUT or when the snag's events end. RECONSTRUCTED: that a
  held model is still drawn (the draw walk is not traced); the send-out's stages are not held (OPEN's ball is not
  seen after the flash in Dolphin).
* **BATTLE MODE's transition**: 0x80069A60 sets flag 0xE05 (0x801903B0) and calls 0x8020DAD0 with battle row 0x20A /
  0x20B / 0x20C by its style word (+0x04 = 0 / 1 / 2); those rows' +0x10 = transition row 3 (the rolling Poke Balls,
  sound 1127, 2.5 s) - not the black row 10. Link battles: not traced (the port uses 0x20A / 0x20B).
* **The drain stream (lead, not ported)**: a type-3 record's +0x84 (the generator flags word) is turned into
  generator switches by 0x801D8B38: bit 2 -> 0x80118D3C (0x80169404), bit 3 -> 0x80118D60, bit 7 -> 0x80118D18
  (0x801693DC), bit 11 -> 0x80118CD0, bit 12 -> 0x80118CAC (0x80169340: +0x88 |= 0x200), bits 4 / 5 / 8 / 9 ->
  0x80118CF4 (0x80169390); bit 1 -> 0x80118FB0's last argument = 0x80169494 (+0x88 |= 1, +0xA4 = the joint's JObj):
  the generator FOLLOWS the joint. The joint is the handler's own character's (0x801D97F0, motion row +0x4C + 4 x
  joint). GIGA DRAIN's special (played at the user, fx round 6) puts all three generators on the USER's joints 1 / 2,
  so the stream's travel from the target (Dolphin fx5 f3 q0035 .. q0050) must come from the particles' own program
  (GPT1 / Ps35), not from the record - next round.
* **The trainer beside its POKeMON (finding, not changed)**: Dolphin shows WES behind-LEFT of his POKeMON in every
  procedural shot from the front (RAIN DANCE, the OUT shot), the foe trainer behind-RIGHT of its POKeMON; the port
  shows both trainers behind-right. A fixed-seed run (scratch fx9 `out/s01.png`) moving WES to the POKeMON's other
  side moves him further right in the same shot, so the trainer's x offset is not the cause alone: the near side's
  procedural yaw (BattleCam36.move sideYaw) vs the game's turned layout (Layout4) is the next suspect.

### JOBJ_INSTANCE copies in skinned decodes; drawing repeated sets cheaply; motion kinds; native 178 (models round 13)

* **Skinned decodes** (models/Instance12 r13 + "-- models r13" HsdScene lines): the room PROP sets (RoomProps, <= 24
  joints with AnimJoints) and the big sets' MOVING-part models (BigSetImport, opts.jointDraw) are decoded with a
  skeleton, so round 12's baked copy would be pulled back by the skin. Now: the copy is walked in BIND space
  (bindSpaceOf), moved by bind(instance) * inverse(bind(child)), and every copied vertex is re-bound to the OUTERMOST
  instance joint alone ({ instance, 1 }); at run time that is anim(instance) * inverse(child) * J * local - the
  game's jobj.mtx * inverse(child.mtx) product, exact whenever the child's own subtree does not move against the
  child (every skinned target on the disc is ONE joint). A copy draws whatever its INSTANCE joint draws (jointDraw
  is asked for the instance, not the child). Disc sweep of every fsys entry (5,529 files, 2,131 DATs, roots
  scene_data + "*joint*", scratch models13 lua/inst13sweep.lua): instance joints exist only in the 64 room DATs
  of round 12 (901 joints) - none in characters, POKeMON, menus, effects. The three skinned cases: D4_out_2 set 6
  (Realgam's jewel lamps: 1 + 3 + 1 + 3 copies, prop 64 -> 256 vertices), M4_enter_1F set 2 (the Under lift's 4
  corner brackets, 1 + 3), M4_bottom_colo set 1 (the Under colosseum's turning ceiling panel: the instances AND
  their child turn with the clip, so the 3 copies at 0 / 120 / 240 degrees turn together; ambient model 102 -> 174
  vertices). IMPORT CHANGE (3 room records: 2 prop .cmdl, 1 ambient .cmdl).
* **Drawing instanced sets cheaply** (for ROAD / + pieces): Instance12 bakes at IMPORT. Each copy's vertices are
  appended to the mesh of the same material key (HsdScene meshFor: texture + colours + TEV + cull + tag), so N
  copies cost N x the vertices but NO extra draw calls and no run-time work (Phenac M1_out's 7 palms + 7 planters
  stay in the palm's / planter's materials). The same recipe for repeated road pieces: transform each copy's
  vertices into one vertex list per (chunk, material) at build time, one draw per material per chunk (static
  geometry only; skinned copies are re-bound to one joint as above). Run-time GPU instancing
  (love.graphics.drawInstanced + a per-instance matrix attribute) would need a new vertex shader path in
  render/gfx - not used by the port.
* **The character-table MOTION KINDS** (0x8018F4C8, jump table 0x8036C540; native table 0x802E1CF0 + 12 n, arg types
  in the entry's second word): 1 = byte +1 loop (idle), 2 = +2 loop (walk), 3 = +3 loop (run), 4 = +4 once (the
  pad mover's back step, Wes / Rui only), 5 = +1 loop (byte +5 never read), 6 = +6 once (no caller), 7 = +7 loop,
  8 = +8 once (native 178 only). Every character with flag 8 (all placed rows, scripted walkers) gets kind 1 / 2 / 3
  from its measured ground speed each frame (0x80181850 -> 0x80185B90); a look-round (movement type 3, 0x801819A0:
  target yaw +0x40, turn flag +0x22, factor +0x44 = 1.0) and a talk turn only change the yaw (0x80184A90: 0.15708 rad
  x +0x44 a tick for flag-8 characters = 540 degrees a second; Wes's own turn without flag 8 eases by
  diff / (10 x (2.6 - factor))), so the clip stays idle: the code has NO look-around or talk clip. A native-51 clip
  (seated people) is kept while the kind does not change - a turn on the spot never changes it.
* **Native 178 = 0x801821B8 (scope, id, float)**: shows the model (0x8018FB60(c, 1)), clears flag 8 (0x8018FBAC),
  sound 0x49E, kind 7 (the fall, looping); every tick the height left = 40.0 (sda2 -0x5EC8) - 1.3 (sda2 -0x5EC0,
  double) x ticks, clamped at 0, y = start y + height (so it starts 40 up and lands ~31 ticks later); then kind 8
  (the landing, once) and the native waits for its end (0x800EC954), then kind 1 (idle); flag 8 stays cleared. The
  float argument (53.0 / 18.0) is never read. 14 calls: the Cipher peons that drop in front of Wes (D1_labo_B1
  fn 11-13, D1_labo_B2 fn 10, D1_labo_B3 fn 13 / 14, D4_dome_9 fn 5, M3_cave_1F_1 fn 12, S2_building_1F_2 fn
  23-28). Port: models/Drop13 (the port had no handler - the peon just stood there). Native 231 = 0x80181478
  (scope, id, on): while the character's mode +0x54 is not 0, on -> +0x56 = 1 (the per-frame idle-mode switch at
  0x8018192C is skipped) and kind 1; off -> +0x56 = 0 (M4_out / M3_out; not ported, no visible clip change).
* **Skin43 in battle motions** (scratch models13 out/s43sweep.txt): of the 92 POKeMON models with a .cenv (no
  trainer has one: their envelope owners' paths never animate), the correction M(t) * M(rest)^-1 is the identity
  in every frame of idle / attack / special / damage / faint for 85; non-identity only for Hitmontop (two 1-slot
  owners, up to 2.6 units), Mewtwo + shiny (attack: one 34-slot owner, rotation), Feraligatr (faint), Kecleon,
  Azurill (all motions, 0.28 units: the only visible change, faint frame 40) and Swablu (faint). Sheets off / on:
  no broken rig.
* **The emboss relief** (Regirock, Onix, Sharpedo, ... 24 POKeMON with GX_VA_NBT): still not drawn. What it needs:
  the binormal / tangent of GX_VA_NBT (floats 4-9 of the 36-byte entry) kept per vertex (a .cmdl vertex format
  change), the last bump TObj's texture as a second sampler, and the GX_TG_BUMP shift (light direction projected on
  tangent / binormal, 0x801BDA58's scale) subtracted in the TEV stage (render/gfx GfxTev) - GRAPHICS work.

### The camera's sign for every handler, GPT1 shape 8 (the drain stream), the box callback, the switch-in (start.dol) - read (move fx round 10)

`battle/fx/Side10.lua`, `Sphere10.lua`, `Drain10.lua`, installed from `battle/fx/Fx10` ("-- fx r10" line in fx/Fx9).

* **+0x76 is the battle's, not the side's**: the set-up 0x8020D1FC reads the battle's MODE index once (0x801F76B8
  kind 5, before its side loop); per side 0x801F72B0(mode, sides, side, &flag, &sign) sets flag = the mode table's
  row +0x00 u16 (0x801F7870 -> 0x801F7858; common_rel, r13 - 0x78E4) - the SAME for every side - and only the sign
  per side (two sides: flag 1 -> side 0 +1 / side 1 -1, flag 0 the reverse). 0x801C3FBC (row +0x0E / +0x0F, the
  trainer handler's +0x76), 0x801C3E3C (a POKeMON joining a row) and 0x801C3430's loop all write +0x76 = -1 from the
  row's +0x0E. USA disc mode table: 5 rows, flag 1 in rows 2 / 4, 0 in rows 0 / 1 / 3 (rows 1 / 3 and 2 / 4 carry the
  same four ids swapped in pairs). Round 3's "the side flag is the side number (1 = the foe)" is wrong: every
  handler of a battle mirrors (or none does). Dolphin's BATTLE NOW (the player's shots mirrored - WES behind-LEFT of
  LUDICOLO in the OUT shot and RAIN DANCE - the foe's as the port had them) = flag 1. Port: Side10 gives every
  battler-placed / procedural shot +0x76 = -1 (M.FLAG); which mode row a port battle is stays RECONSTRUCTED (the
  battle object's +0x00 is not traced). Left as it was: world-placed animations (sequence flag 4) - CamAxes3 / the
  snag were matched with the side rule. Note the x placement in 0x801C3430 also follows +0x0E, so both sides get
  the same x and z = -30 s x sign: the two sides' frames must differ elsewhere (not traced; Layout4's reading of
  "-40 s for the foe" needs re-checking before anyone switches Layout4 on).
* **GPT1 shape 8 (a cone, not a sphere)**: the set-up 0x80173718 (jump table 0x8036C1E0, case 0x80173C1C ..
  0x80173EE8): +0x54 = the descriptor velocity's length, +0x58 / +0x60 its pitch / yaw, **+0x5C = descriptor +0x30
  (p1); p1 < 0 -> +0x5C = -p1 and the speed negated**, +0x64 = p2. The emission 0x8017424C (jump table 0x8036C224,
  case 0x801754BC): theta = +0x5C x random (pi x random when 0), phi = 2 pi x random, r = -radius (radius < 0: the
  shell) else radius x random; dir = (sin t cos p, sin t sin p, cos t) through the generator's matrix (0x800A37CC;
  the velocity-aligned frame from 0x80174650), position = generator + r dir, velocity = dir x the signed speed; a
  radius >= 0 with a negative speed scales the velocity by r / radius. Round 35 drew shape 8 as a whole sphere
  flying out. GIGA DRAIN's special generator 2 (radius -35, velocity (0, 0, 1), p1 -0.70): a 40-degree cap 35 units
  in front of the user flying back in at 1 a tick for 35 ticks = the stream from the target's side (Dolphin fx5 f3
  q0047 / q0050); the attack's children 0x0A / 0x0F (p1 -1.05 / -1.40, radius -10 / -15) gather in front the same
  way.
* **Child generators 0xEF / 0xF0's third byte** (handler 0x80170364): (byte << 25) & 0x0E000000 is OR-ed into the
  new generator's +0x04 word (after clearing those bits); the child is placed at the parent particle and inherits
  its AppSRT link (+0x90 -> +0x50). What bits 0x0E000000 do is not read (the port skips the byte).
* **The drain's phase 1 runs at full HP** (Dolphin: LUDICOLO 140 / 140 still gets the stream with "SHUCKLE had its
  energy drained!"); battle/fx/Drain6 started it on the user's HP rise only - Drain10 also starts it at the drained
  line.
* **The battler's box** (FORMATS "The character's box"): grown by the draw callback 0x800EB464 (in the model's
  callback table at 0x803155A0) from every drawn vertex x the DRAW's position matrix (ctx +0x08 [GX matrix index / 3]
  x 0x30, else ctx +0x04) - the loaded position matrices; box byte +0x01 set = start again from this vertex
  (0x80191358). Who sets +0x01 (per frame or once) was not found: if the box is not reset each frame and the
  matrices are model-view, it would grow with every pose and camera move (one possible reason the game frames small
  battlers wider). Not changed.
* **The switch-in 0x8021F458** (battle script 0x4E): mode byte (script +2) != 2: 0x801FBC20(trainer, mon, 2) waits
  for the THROW (started by the caller); the HP box (0x80265598); the send-out 0x80208C18 phases 1 / 2 (OPEN) unless
  mode 2, then 3 / 4 (OUT, cry), 0x8026532C, trainer phase 3, phase 5; mode 1 then checks SPIKES (0x802026E4 status
  0x14 -> 0x8020F108 line 0xA4, wait 0x801DA5C4(6)). The same per-POKeMON order as the intro (SendOut9) - nothing to
  change; mode 2 (no THROW / OPEN) is not used by the port.

### GPT1 trails, the tornado's orbit in the velocity slots, the shot box's measure, the battle's mode row (start.dol) - read (move fx round 11)

`battle/fx/Trail11.lua`, `Box11.lua`, `Side11.lua` + `Side11Import.lua` (cache piece `colosseum_side11.lua`, needs a
cacheVersion bump), installed from `battle/fx/Fx11` ("-- fx r11" line in fx/Fx10; hook lines "-- fx r11" in
fx/ParticleDraw1 and FieldImport).

* **The tornado (shape 2) keeps its orbit in the velocity slots**: 0x801723C4 (kind bit 4) reads angle / scale /
  height from the particle's +0x2C / +0x30 / +0x34 (height += generator +0x54 speed, angle += +0x38 spin; r =
  (height x tan|gen +0x48| + |gen +0x44|) x scale; position = generator + the orbit point turned by the two tilts).
  The program's set / add velocity opcodes 0x90 / 0x98 (0x8016F9FC / 0x8016FA84) write those slots - raw on a
  tornado particle (the generator turn 0x801729EC is skipped for kind bit 4). GIGA DRAIN's damage generator 0 ->
  child generator 5 (shape 2, speed 0, radius -2.5, angle -0.349, 6 particles, life 112): each frame "add velocity
  (0.019, 0.001, 0.8)" and five sparkle children (0xF1 0x12 / 0x09 / 0x08 / 0x07 / 0x06): the particles climb 0.8 a
  frame up the generator's z (the target's facing - toward the user), the cone widening with tan 20 degrees = the
  rainbow beam (Dolphin fx5 f3 q0035). 237 tornado descriptors in 111 banks use these opcodes. Ps35 (round 37)
  kept the orbit apart: the beam stayed at the target.
* **Trails (0xE8) / direction-aligned particles (0xE6)**: 0xE8 f (0x80171F6C): f >= 0 sets kind 0x100000 and +0x88
  = f, f < 0 clears the bit; a new particle's +0x88 = 1.0 (0x80169D84). The draw 0x8016BA18 (perspective branch,
  camera +0x60 = 0): head = the position, tail = position - velocity (a tornado particle: the orbit at height -
  speed, angle - spin); theta = atan2(dx, dy) of the two projected points (+-pi/2 when dy = 0: + when dx >= 0),
  plus the rotation +0x50 when kind 0x200000 is set (0x200000 alone: the rotation only); the billboard's axes (camera
  right x size, camera down x size; x the AppSRT scale with generator +0x88 bit 0x20) turned by theta about their
  cross product (0x800A3244) when |theta| > 0.01. 0x8016C150, textured (a shape list): the down axis x k = |head -
  tail| / |axis| (k >= 1), vertex position = head + right (2u - 1) + down k (2v - 1), vertex alpha = 255 - v x 255 x
  (1 - trail), vertex RGB = the primary colour's (white when kind 0x80: 0x8016C4C4), the texture coordinates flipped
  by kind 0x40000 / 0x80000 (positions and alpha are not). Untextured: a quad tail - right, head - down, head +
  right, tail + down with the tail's alpha x trail. TEV (0x8016EC1C, kind & 0x80100480): 0x100400 = one stage
  GXSetTevOp MODULATE (texel x vertex colour: the primary alpha is NOT used), 0x100480 = mix(env, prim, texel) then
  alpha x the vertex alpha (stage 1: CPREV / RASA x APREV), 0x100000 / 0x100080 own cases (not read). 2001
  descriptors in 261 banks use 0xE8. The particles come from a heap pool (0x80169B40 -> 0x80168DAC ->
  0x801A6928): no count cap (Ps35 guards 600; the beam keeps ~790 alive).
* **Child generators' third byte** (0xEF / 0xF0, round 10's open question): bits 0x0E000000 of the generator word
  are the particle list's draw group - 0x80168934 sorts the live particles into 8 groups x 2 (by (word >> 25) & 7
  and bit 3) before drawing. Not used by the port (one sorted list).
* **Who measures the battler's box** (round 10's lead): 0x80191358 grows it only from the walk callback 0x800EB464
  (its one data reference: the walk's attribute table 0x803155A0); the walk callback 0x800EB414 is passed only by
  0x800EB268 (a battle handler made: 0x801DD45C from 0x801D5A94 / 0x801DE190 / 0x801DE418 - the set-up
  0x801D624C for every team member and the battle script 0x80207C6C) and 0x800EB340 (a character made: 0x800E51A4).
  Both set the reset byte first (0x80191460) - the box is not grown by drawing and needs no per-frame reset. The
  envelope matrices of the walk (0x800EAFE4) are joint world x inverse bind (+0x44 x +0x78) when 0x80197A64 finds
  a skeleton matrix, the joint world alone when it returns 0 (the current JObj has flag 0x2). MEASURED (Dolphin
  fx5): the send-out OUT shots frame LUDICOLO / SHUCKLE at the model's real size (~70 % / ~40 %), GIGA DRAIN's
  attack at about twice the model (~34 %); same fov rule and zoom bits for both - which measure gives the move
  shots the bigger box is NOT found. Port: Box11 = the real skinned box for the OUT shots, Shot6's box otherwise.
* **The battle's mode row**: 0x8020D698 sets team 4's / team 5's +0x00 (0x801F7480 -> 0x801F78AC) from the team-style
  row's +0x14 / +0x16 (0x801F54A4 kind 3 -> 0x801F66EC; 0x18-byte rows, r13 - 0x78D4), the style index being the
  battle row's +0x04 u16 (0x8020E0B0; battle rows r13 - 0x78CC by the current battle r13 - 0x524A); 0x8020D1FC
  reads one team's +0x00 (kind 5 -> 0x801F793C) and the mode table row's +0x00 is the flag. USA disc: 50 style
  rows, all but row 0 with modes 2 / 1 (flag 1 / 0); every battle except battle 0 uses one of them -> flag 1
  (round 10's forced value was right for all story / colosseum battles; Battle Mode rows 0x20A / 0x20B too).
  Script natives can set kind 5 at run time (0x80135D10 -> 0x801F75F8) - not traced.
* **Trainer distance** (for STORY, BattleApp's layout): 0x801C3430 puts a single POKeMON's trainer 25 s further
  out along the battle axis and 8 s to the side (~26 units for s = 1); the port's BA.TRAINER_Z 78 with MON_X /
  MON_Z 22 / 36 puts WES ~47 units from LUDICOLO (24 behind, 40 to the side) - Dolphin's OUT shot shows him just
  behind-left of LUDICOLO, the port's same shot leaves him out of the frame.

### The POKeMON models' own particles: the .pkx GPT1 bank, HSD particle tracks, the joint follow (start.dol) - read (move fx round 12)

`battle/fx/Ptcl12.lua` + `Ptcl12Import.lua` (cache piece `colosseum_ptcl12.lua` + `colosseum_ptcl12/<archive>.gpt1`,
needs a cacheVersion bump), installed from `battle/fx/Fx12` ("-- fx r12" line in fx/Fx11; hook lines "-- fx r12" in
FieldImport (collect + write) and plus/legends/LegendField).

* **The .pkx header's +0x04** (round 17's "trailing block") is a whole GPT1 bank (particle part version 0x43 +
  textures) right after the DAT, 32-byte aligned. 15 of the 527 .pkx have one, all with particle tracks: pkx_fire
  (MOLTRES) / rare_fire, freezer (ARTICUNO) / rare_freezer, lizardon (CHARIZARD) / rare_lizardon, lizardo, hitokage,
  magcargot, boober (MAGMAR), matadogas, dogars, ghos, showers (VAPOREON), cotoise (TORKOAL). The rest (RAPIDASH /
  PONYTA (mesh flames), the CYNDAQUIL line, HOUNDOOM, SLUGMA, HO-OH, ENTEI, SUICUNE, RAIKOU ...) have neither.
* **The load**: the battle model maker's load 0x801DD45C (from 0x801DE190 / 0x801DE418 / 0x801D5A94) - with the
  handler's bank (+0x0C) - 0x801195AC (checks "GPT1" and version 0x43, relocates, 0x8016A17C) and 0x800E3C08 puts it
  on the model's handler (+0x144). The member viewer (0x8010A88C: summary, PC, trade, memo) makes its model the same
  way, so those pictures show the particles too.
* **Particle tracks**: AObj FObj track type 40 (HSD_A_J_PTCL; 364 tracks on the disc). Key stream as other tracks,
  op 6 (KEY) with a u32 value (format 0x00 = an INTEGER, little-endian) and then its wait (packed, also after KEY).
  value & 0x3F = a bank number (3 / 6 / 12 seen), value >> 6 = the generator index in the bank's row numbering
  (version 0x4x: from the part's +0x04 base - KOFFING's 250..). The anim update 0x801A20C8 (at 0x801A29D4) or the
  JObj's queued list (+0x18, run by 0x80197344 under flag 0x20) calls the particle callback (r13 - 0x5580 /
  r13 - 0x55E0, both set to 0x80119BD0 by 0x801198F8) with (0, value & 0x3F, value >> 6 & 0xFFFFFF, jobj). Keys
  fire whenever the clip reaches them, again on every loop. MOLTRES's idle: head joint 81 gens 0 + 1 (the crest
  flame + sparks), wing joints 67 / 73 gens 2 / 3 (sparks) at frame 0; every clip has its own set (10 of 17).
* **The callback 0x80119BD0**: walks the JObj up to the root (+0x0C), the handler (0x800E3B6C), the handler's bank
  (0x800E3BF8 = +0x144; the key's bank number is not used), the joint index (0x800EE22C: depth-first, the root = 0;
  +1 with the handler flag 0x20000), a joint reference (0x800EE150: +0x02 index, +0x04 handler, +0x08 JObj) and the
  generator (0x801190DC -> 0x80173718, link (handler flags >> 9) & 1). When the handler's follow mode (+0x148, 1 =
  POSITION from 0x800E51A4's default) is set, the wrapper gets +0x44 mode, +0x48 handler, +0x4C joint, offsets 0 /
  0 / 1; a hidden handler (flags bit 1 clear, 0x800E3D08) hides it (0x80169034).
* **Following** (0x801183EC, every frame for the bank's wrappers with +0x44): the joint's world matrix decomposed
  (0x800EE3BC), then by the mode (jump table 0x8035BB88): 1 = the generator's position (+0x20..), 2 = its turn
  (+0x8C..), 3 = scale (+0x98..); cases 4-7 not read. Mode 1: the generator's axes stay the WORLD's (MOLTRES's wing
  boxes 25 x 10 x 0.1 run along the battle's world X - the field axis). Particles leave in world space.
* **Life**: generators live their descriptor's life (+0x04: MOLTRES 120 / 180 frames, the idle loop 120 ticks); a
  clip change does not end them; 0x800E3BC0 (the handler's end, menus) and 0x800E4C60 kill the bank; 0x800E4014
  (shown / hidden) hides / shows it (0x80118C20).
* **Not this**: 0x801DE190's species 0x134 call (0x80140190) is SPINDA's spot pattern, not an effect.

### The z mode and alpha test per material, CMPR's transparent texel (start.dol) - read (models round 14)

* **PE setup 0x801B29E4** (r3 = the MObj's PEDesc or NULL, r4 = its render mode; every GX call cached in r13 state):
  * **no PEDesc**: colour update on, alpha update off, no dst alpha; blend = render mode bit 30 (RENDER_XLU) ?
    GX_BM_BLEND(SRCALPHA, INVSRCALPHA) : NONE; z = (compare ON, rm & 0x08000000 ? ALWAYS : LEQUAL, UPDATE =
    !(rm & 0x20000000 RENDER_NO_ZUPDATE)). Then, when NO_ZUPDATE is clear and XLU is set: z compare after texturing
    + alpha compare (GREATER 0) AND (GREATER 0) - a cut-out that is blended AND writes depth; otherwise z before
    texturing + alpha compare ALWAYS (no alpha test: an opaque material never discards).
  * **a PEDesc** (MObjDesc +0x14, 12 bytes): +0 flags (bit 0 colour update, 1 alpha update, 2 dst alpha (+3 its
    value), 3 z compare BEFORE texturing, 4 z COMPARE, 5 z UPDATE, 6 dither), +1 / +2 alpha refs 0 / 1, +4 blend type,
    +5 src, +6 dst, +7 logic op, +8 z func, +9 alpha compare 0, +0xA alpha op, +0xB alpha compare 1.
* **On the disc** (scratch models14 lua/zcensus14.lua, 1,761 model DATs, MObjs counted once per DAT): 22,610 opaque
  no-PEDesc; 2,698 XLU + NO_ZUPDATE no-PEDesc (glass, decals); **1,981 XLU without NO_ZUPDATE and no PEDesc** (depth
  written, alpha > 0: Phenac's palm fronds M1_out / M1_out_bf rm 0x40004012, cull none); 2,214 + 37 + 19 PEDescs
  without z update (all with NO_ZUPDATE set too); **338 XLU PEDescs WITH z update and an alpha test**: alpha > 127
  (231: people's hair and skirts - obasan_b1 the Outskirt Stand woman, ippan_m_b1, sensei_b1, baba_a_b1, jiji_a_b1),
  > 252 AND <= 255 (92: POKeMON fins / fur - absol, koiking), > 0 (15); 72 non-XLU PEDesc blends with z update;
  9 PEDescs say update while the render mode says NO_ZUPDATE (the news screen, boss999, powalen: the PEDesc wins);
  10 menu backgrounds compare off.
* **Port** (models/ZMode14): HsdScene meshFor encodes it per MObj into the .cmdl material flags from bit 14 (bit 0
  recorded, 1 z update, 2 z compare, 3 alpha ALWAYS, 4-11 ref T (pass when alpha * 255 > T), 12 not a plain
  "greater", 13 z func ALWAYS; part of the material key); CmdlFormat parses it as mat.zmode (flags >> 14).
  CmdlMesh: depth mode and the translucent alpha cut per part from it; caches without it use the rule "XLU by
  render mode or a PEDesc blend writes depth unless NO_ZUPDATE, cut 0.5 with a PEDesc, ~0 without". Before:
  no translucent part ever wrote depth (palm fronds drawn under characters and painted over by the sky; the
  far side of hair / double-sided skirts showing through the near side).
* Not ported: the game's pass order (every object's opaque parts, then the translucent ones: characters are drawn
  BEFORE the room's XLU parts; the port draws the room first, so a character behind glass / water that does not
  write depth is drawn over it unblended).
* **GX CMPR transparent texel**: in the three-colour mode (c0 <= c1) index 3 is transparent with the average of the
  two colours (as Dolphin decodes it; DXT1 makes it transparent BLACK). TexCodec.decodeDxt1 / TexFast now keep the
  average (T.CMPR_CLEAR_BLACK = true: the old black): black gave cut-out edges a dark fringe under filtering.

### Door open flags are temporary: the flag table's areas, the floor start - read (models round 15)

`src/colosseum/models/DoorArea15.lua`, `models/DoorPose15.lua`, `Door23Import.lua` (row `farea`).

* **THE FLAG TABLE's AREA** (common_rel r13 - 0x7884, 8-byte rows by flag id): row byte 0 bits 6-7 = the area
  (round 30 read "bits 3-4"), bits 0-5 the width. Test / set / clear (0x801902E0 / 0x80190528 / 0x801903B0) read
  the area table r13 - 0x7934 (8 bytes per area: +0 the word count, +4 the words), filled by 0x801909A8 at boot for
  areas 1 / 2 / 3. USA disc: 40 flags in area 1, 207 in area 2, 3,346 in area 3 (the saved ones).
* **0x801908D4 (area)** zeroes an area. Callers: **0x801129CC, the floor start** - unless the floor comes back from
  the floor stack (floor entry +0x0B, 0x800FF548), +0x0A is set (0x800FF554) or r13 - 0x5B5C is set (0x800FF52C) -
  clears **AREA 1 on every floor change** and **AREA 2 when the new floor's AREA BYTE (floor row +0x01, 0x80115B90)
  differs from the previous floor's** (the two floor ids at 0x80407378 / +4; a floor row with byte 0 bits 5-7 = 2 -
  the 34 battle floors: the _bf stages and the colosseum rooms - skips the area-2 test). 0x80129094 (new game)
  clears areas 1, 2 and 3.
* **Door rows**: 146 of the 152 flagged rows keep their open flag in area 2, 5 in area 1 (the Phenac stadium's two,
  the Pyrite police's three inner doors), 1 in area 3 (door 180, M2_building_1F, flag 2485). So a town door opened by
  the come-near touch stays open while Wes is in that town and its houses (one area byte per town: Phenac 2, Pyrite
  3, Agate 4, the Under 5, the lab 6, Mt. Battle 7, Realgam 8, Snagem 10, the Outskirt Stand 1) and is SHUT at the
  next floor load (native 96 state 3) after he has been to another area (the world map is area 9). Nothing closes a
  door while Wes stands in the room (no close-on-leave rule for the come-near doors).
* **The port before round 15** kept every door flag in the save for good (StoryFlags): after the first visit every
  touched town door stood open on every later visit and after a reload (user bug "doors sit open"; saves carry e.g.
  flags 2 / 6 = Phenac doors 0 / 4). Now DoorArea15.floorChange (at FieldProps:load, before the setup's floor load)
  clears every door row's area-1 flag, and its area-2 flag on an area change; a reload of the same room
  clears nothing; a room without a floor row (COLOSSEUM+) counts as an area of its own; the first room after a start
  / continue counts as a change (the game comes from the title floor, area 9). Only DOOR flags: the other area-1 /
  area-2 flags (40 + 207, some inside the story milestone range 986-1165: 1020, 1053, 1104, 1134-1140, 1151, 1156,
  1158-1160, 1162, 1165, and 2454 .. 2502 ones) are STORY's to clear. Needs `farea` in the cache (cacheVersion bump).
* **A door set's closed pose** is the row's closed clip (+0x03) or its CLOSE clip held at its end (every USA row:
  -1), never the bind pose. COLOSSEUM+'s disc door panels (hm/HmDoor: BuildKit buildings, + doors with `look`) now
  start / end there (DoorPose15, the panel's own door row by PropAnim.setOf) and take their open / close clips from
  that row; DiscSets "near" sets start shut (close clip at its end) instead of playing the close from the open pose.

### All temporary flags, the floor stack, the music call with an effect row - read (story round 62)

`src/colosseum/field/FlagArea62.lua` (+1 line each in DoorArea15, StoryFlags, FieldImport), `ColosseumMusic.lua` /
`field/FieldSound14.lua` (story62 lines).

* **Every area-1 / area-2 flag** is zeroed by 0x801908D4 at the floor start (0x801129CC), not only the door rows'.
  The skip conditions: r13 - 0x5B5C (0x800FF52C) is the FLOOR STACK DEPTH (0x800FF828 sets it 0, a push stores
  depth + 1 and the new 0x14-byte entry at r13 - 0x5B58), and the entry's +0x0A / +0x0B bytes (0x800FF548 /
  0x800FF554) mark a floor coming back from the stack (0x8010000C stores +0x0A = 1 after 0x80112780). So nothing is
  cleared while a floor (a battle) is pushed or when the pushed floor returns. The battle-floor test reads the NEW
  floor's row byte 0 bits 5-7 (= 2: skip the area-2 compare). Import: `colosseum_flagarea62.lua` = { areas = { [1]
  = ids, [2] = ids }, battleFloors = { [floor id] = true }, counts } (USA: 40 / 207 flags of 3,593; 34 battle floors).
* **Script users of the temporary flags** (constant ids with natives 78 / 79 / 80 / 81 / 82): each is set and tested
  within one room or one area - the Pyrite police (1020, 2479), Phenac gym (1053, 1162, 1165, 2259, 2453), the
  subway train (1104), the Realgam colosseum rounds (1135 .. 1140, 2497, 2502, 2554), Phenac house A (1151, 2486),
  the Phenac stadium challenge (2487, 2838), the colosseum entrances (2805, 2829, 2841), the battle-won flag 2480
  (0x9B0, set after a field battle, tested by the rooms' fn 0 / 1), M2_out's touch events (2862 .. 2867), the Pyrite
  cave and building puzzles (2881 .. 2902), S2 / M4 rooms. 169 of the 247 have no constant script use (door rows,
  computed ids).
* **StoryFlags.storyPoint** (debug story point, COLOSSEUM+'s story gate) skips the temporary milestones (1020, 1053,
  1104, 1134 .. 1140, 1151, 1156, 1158 .. 1160, 1162, 1165): the game zeroes them, they are not progress.
* **0x80165A44 (natives 104 / 105) with an EFFECT row** (sound row byte 0 bit 0x40): r6 = 1 (native 104) only plays
  the effect (0x80166A50) - the music and its slot are untouched; r6 = 0 (native 105) fades the previous ambient
  (r13 - 0x5778, 0x80166670(id, 0x32, 0) + 0x80166B18) and stores the new id there first. 51 native-104 calls on the
  USA disc name an effect (0x44 in the Realgam domes, 0x44A after FOLLY in M1_out / D4_tower_1F_1, 0x5A / 0x488 in
  S1_out, 0x3CC at the Mt. Battle rest stops ...). The port stopped the song for each (and kept the effect id as
  the "last music", so the battle-end restore could replay it).
* **M2_enter_1F's walk-in (fn 9)**: N61 Wes to (0.83, -3.17), N96(37, 0) door 37 opens, N61 to (0.83, -20.25),
  N96(37, 2), N96(36, 0), N61 to -30.25, N96(36, 2). Door 37's row has NO collision object (+0x0A = -1: 0x801CAA08
  returns at once); door 36's is object 1 (the gate box z -26.2 .. -24.2). What holds Wes in the port is .ccd
  OBJECT 0: a 12-triangle box (x -5.15 .. 5.0, z -8.03 .. -7.18, the closed small door) whose +z face is 4.01 in
  front of the mark (radius 4); no native 96 / 118 / 122 of M2_enter_1F touches it and the floor load enables every
  object (0x8010CD6C: +0x24 = 0). The wall pass (0x8010EFE4 over every enabled object's +0x28 part, one-sided:
  0x8010C77C d >= 0, face / edge / corner, push to r + 0.0001, the test point at the feet + 8.5, sda2 -0x5E10; the
  radius = the character row's +0x18 through 0x8018F6F4 / 0x8018F5E4, else 3.0) would hold Wes there too - how the
  game passes is NOT found (open: object +0x3C bit 0 "moving" objects, 0x8010EB28 with the run-time matrix
  0x8010CA30 / 0x8010C8D0; a Dolphin check needs a save at Pyrite).
* **Round 63, A HELD SCRIPTED WALK (0x801858C4, the native-61 walk's frame)**: 0x80181850 copies each character's
  position into +0x9C (0x8018FBDC) before it moves; for entry +0x54 = 1 it calls 0x801858C4: 0x80185AAC steps the
  walker (0x80188214 -> the character step 0x8018E9B4; when the distance to the target after the step is LARGER than
  before, the walker is put on the target and the walk ends), then the held test: |pos - +0x9C| < 1e-4 (sda2 -0x5E78,
  double) on all three axes -> +0x97 += 1, else +0x97 = 0; +0x97 > 0x3C -> put on the target (0x8018FC74 /
  0x8018FBDC), +0x54 = 0. So a walker a wall holds stands (idle clip: 0x80185B90 follows the distance moved) for 61
  frames and is then placed. Paths (+0x54 = 2 / 3, 0x8018524C) have no such counter.
* **Round 63, the walk's own state**: native 61 = 0x80185EE8 -> 0x8018AACC (scope, id, mode, vec): +0x54 = 1, target
  +0x5C, speed +0x58 = 1.0, +0x97 = 0, word |= 0x8, the character's heading +0x40 (atan2 of the target, kept in the
  current turn count) and +0x44 = 1.0, turn flag +0x22 = 1; MODE 0 clears +0x22 (the body keeps its facing, no turn).
  The heading is set once: 0x80188214 moves along +0x40 every frame (no re-aim). All 80 constant-argument native-61
  calls on Wes / Rui on the USA disc use mode 1.
* **Round 63, collision objects on / off**: the state rows (0x80404C68 + 4 + bank x 0xDC0 + i x 0x28; +0x00..+0x20
  the file row's pos / rot / scale, +0x24 bit 0 = OFF) are cleared by the floor load (0x8010CD6C) and changed only by
  0x8010C844 (i, on): from native 96 (a door row's +0x0A), 118 = 0x801CAA08 (object, on) and 122 = 0x801CA9BC (on: the
  RUNNING EVENT's id, set by the pass / touch / check / menu event runner 0x80116D30 through 0x801CA9F8). Native 119 =
  0x801CAAC8 -> 0x80115E6C(4, id, on) (events, not collision). 0x8010C7BC reads the bit for the wall / floor / camera
  passes. The "moving object" branch of 0x8010EFE4 (file row +0x3C bit 0) builds its matrix only for rows with bit 0
  set, i.e. never for an object the pass tests; no .ccd row sets +0x3C. The step's first test (0x800F9318(0, 2) +1
  and pad 1 held & 0x200 -> no collision) is a debug switch.
* **Round 63, M2_enter_1F / M4_enter_1F walk-ins**: both colosseum entrances open a barrier door whose row has NO
  collision object (M2: door 37; M4: door 78) and walk Wes through a .ccd object that stays on (M2 object 0, a closed
  box at z -8.03 .. -7.18; M4 object 0, a one-sided quad at z -31.0 facing +z, the walk-in side). By the code above
  the game holds Wes there and places him on the target after 61 frames; the walk-outs (M2 fn 10 from behind the box,
  M4 fn 14 from behind the quad) - M2's box holds from both sides, M4's quad lets him through. Not seen in Dolphin.

### Doors take Wes's and Rui's collision away while they move; the walk's heading; a clip's end frame (start.dol) - read (story round 64)

`src/colosseum/field/DoorWalk64.lua` (+1 line Door23), `field/Heading64.lua` (+1 line Bits53, story64 lines
FieldCutscene), `models/PropAnim.lua` (END64, story64 lines).

* **Native 96's animated states (0 open, 2 close)**, 0x80116958 after the clip is started (0x80116C9C .. 0x80116D0C):
  saved0 / saved1 = the flag words (+0x24) of characters 100 (Wes) and 101 (Rui) (0x8018C558(0, id); the ids are sda2
  -0x6670 / -0x666C); 0x8012BCA4: for each of the two controlled slots in use (0x80426BD0 + k x 0x20, +0x04 bit 0):
  0x8012C660(0.0, k), word |= 0x80000008 (0x8018C7C8), word &= ~0x100 and &= ~0x400 (0x8018C69C), 0x8018CA20(.., 0)
  (native 151's routine: out of the field object list); then the native waits a tick at a time (0x800F0308) while the
  door's object plays (0x800EC960 = its flag 0x20, set by 0x800EC990); 0x8012BBA8: 0x8018CA20(.., 1), |= 0x700,
  &= ~0x80000008; 0x8018C8F4(0, 100, saved0) / (0, 101, saved1) write the saved words back. So while a door moves,
  Wes and Rui have no wall and no character collision - a walk started just before the door goes through walls:
  M2_enter_1F fn 9 (walk to -20.25, then N96(37, 2): past .ccd object 0) and fn 10 (walk to -12.23, then N96(36, 2):
  out through the closing gate, whose object 1 is on at once, 0x80116A60 -> 0x801CAA08(+0x0A, 1)). Round 63's holds
  were the port's (walls the game had off).
* **Natives 32 / 33 = 0x8012BCA4 / 0x8012BBA8** (the script native table 0x802E1D00, 12-byte entries, native n at
  entry n - 2, word 2): a scene's 32 does the same as above for Wes / Rui (no saved words), 33 sets 0x700 and clears
  0x80000008. The Under's walk-in / walk-out (M4_enter_1F fn 13 / 14) cross .ccd object 0 between 32 and 33.
* **The wall part of the step 0x8018E9B4** (flag 0x100): 0x8010F320(from, to, out, radius) splits the move into
  sub-steps of at most the radius (0x800A3C00 distance, t += radius / distance), runs 0x8010EFE4 on each (the push-out,
  up to 10 rounds over every enabled object) and returns the first sub-step's pushed point; the step then takes it
  (0x8018EB8C). A walker against a slanted face therefore slides along it - the port's push does the same.
* **The walk's move** 0x80188214: RotY(+0x40) x (0, 0, speed) (0x800E0718 / 0x800E01F4 / 0x800DFEEC), added to the
  position, then 0x8018E9B4; 0x80185AAC compares the distance to +0x5C before and after (0x80185B2C: after > before ->
  0x8018FC74 on the target, 0x8018E9B4 once there, the walk ends). +0x40 is written once by the start (0x8018AE84:
  atan2 of target - position, 0x800CE2D8) - no re-aim. Native 165 (0x80187A60) also writes +0x40 (not modelled).
* **A play-once clip ends at its end frame**: the room sets' doors play at 0.5 a tick in loop mode 0 (0x800ECB74(obj,
  0) -> 0x801C028C over the joints' AObjs) and hold the END frame; states 1 / 3 start at end - 1.0 (0x80116B54) and
  play on. M2_enter_1F set 1 (the gate): two leaves turned about pivots 185 units behind (joints 2 / 3, ry +-0.07
  rad open, 0 closed), the close clip's keys end at frame 19 = the clip length. The port held frame 18 (ry 0.004):
  the gate stayed 1.6 units ajar and showed what stood behind it (round 63's "Wes in the seam").

### The floor task's room change and its black; the come-near list on every moving frame (start.dol) - read (story round 67)

`src/colosseum/field/Black67.lua` (+2 lines FieldEvents.updateFade, 1 line Field.update), `field/Near67.lua` (1 line
DoorHold66).

* **The floor task** 0x800FF970 is a coroutine (0x800F0308 = wait a frame) with a mode word r13 - 0x5B48: 0 idle,
  1 LOAD (0x801123D4 waits for the floor kind's shared archives 0x9A / 0x0C / 0x0B, then the floor's own archive -
  0x80115A38 = floor row +4 - through the archive slots 0x8017B3E4 (request) / 0x8017B2CC (0 loaded = slot +0x48 ==
  1000, 1 loading, -1 none), a frame at a time; then 2 more frames), 2 RUN (0x80100B24: the floor's phases 1..3 and,
  setting phase 4, 0x801127BC = the arrival function at transition record +0x28), 3 CHANGE (the tasks torn down,
  0x80112380 / 0x8011274C ..., the old archive released by 0x8017B1CC: slot +0x60 count - 1, freed at 0), 4 PUSH
  (0x800FF730: a floor on the stack - battles, menus, the world map), 5 POP (0x800FF660). Mode 2 returns into the
  mode asked for by r13 - 0x5B44.
* **Every room change of the field** - native 125 (0x8011388C), native 95 (0x80113828), 0x80113FE8 (the restart
  place), 0x800210F0 (the world map's destination) and the menus / scenes' 43 other callers - goes through
  0x800FF58C: record +0x28 = 0x05960008 (common fn 8: native 28 kind 2, 0.5 s FROM black), +0x2C = 0x05960009 (fn 9:
  native 28 kind 3, 0.5 s TO black), next mode 3. Mode 2 runs +0x2C (0x80112780 -> 0x800F7434) before it hands
  over. So a door, a plane exit, a world-map arrival, a lift and a scripted 125 / 95 all fade 0.5 s each way, and the
  black between is the LOAD: not a constant in the code. The floor's main starts at phase 4, with the fade in.
* **Measured** (Dolphin, dolphin1 frames/e10, 30 captured frames a second): M1_out -> M1_houseC_1F fade out 15, black
  69, fade in 15; M1_houseC_1F -> M1_out fade out 15, black 83, fade in 15. A pushed / popped floor (a battle) has
  no load (dolphin2 b4: 3 black frames). The port's hold: Black67 (RECONSTRUCTED size rule, below).
  Story round 68 (DOLPHIN r2 dumps): M1_out -> M1_shop_1F black 31 (w_shop_run), M1_out -> M1_houseC_1F 67
  (w_hc_run; e10 69). The model-kB rule said 68 for the shop: refit on three rooms with the archive's textures too
  (GameCube bytes from the index's w / h / mips / format): BASE -0.27 + 0.04703 x model kB + 0.024617 x texture kB
  (exact on the three points, RECONSTRUCTED). Checked on a fourth room left out of the fit: dolphin2 c54, M1_out ->
  M1_houseA_1F (the mayor's house, before Miror B.'s scene) black 77, the rule 76.2 (its fade in is the scene's 60).
* **The come-near list is built on every moving frame**: the character mover's trigger step 0x8018E9B4 (from the pad
  mover 0x801885C4, the native-61 walk 0x80185AAC, 0x8018524C, 0x80188214) calls 0x8011163C (old, new position,
  radius): a sweep of the segment in steps keeping up to 4 planes within the radius; a segment of length <= 0.0
  (r2 - 0x6748) returns none. 0x8012BAF0 (method, list, n) stores the lists at 0x80426BD0 (+0x1A0 / count +0x410 =
  press A, +0x270 / +0x414 = walk into, +0x340 / +0x418 = come near); native 31 runs and zeroes them. A come-near row
  therefore runs on every pass frame Wes has moved near its plane, never while he stands still (r2 base 0x804836A0).
  Scripted walks ending near a come-near door plane (scan of every literal native-61 target on Wes / Rui against the
  rooms' come-near planes): D2_pc_1F fn 18 / 25 (door 97), M2_enter_1F fn 9 (doors 36 / 37), M4_enter_1F fn 13 / 14
  (door 77), M4_enter_B1 fn 11 / 12 (door 79) - each opens / closes its door with its own native 96; only D2_pc_1F fn
  25's end (0, -65.0) lies near (12 units) a plane its scene does not open.
* **Native 96's wait ends inside the native** (0x80116958 restores the saved words before its script goes on): the
  port's DoorWalk64 judged "the door's wait is over" by the thread leaving "wait" or waiting LONGER; D4_dome_2 fn 4
  (N96 door 4 state 2, then its main loop's `wait 1`) never looked over, so Wes kept 0x80000000 and native 31's pass
  never tested a plane in the dome (from d41d_s03). Round 67: a thread waiting at another pc has left the door's wait.

### The field message box, YES / NO, the battle line, the command windows, status pictures (start.dol) - read (UI+FX round 1)

`field/UiFx1Msg.lua`, `battle/fx/StatusFx1.lua`, one line each in `field/GameUi.lua` (space), `field/FieldEvents.lua`
(install), `battle/fx/Fx1.lua` (install). Checked on Dolphin frames (Phenac mart talk, the POKeMON CENTER nurse, the
Phenac stadium double battle; scratch `colosseum/uifx1`). Note: Dolphin's frame dumps of this game are 640 x 512 (the
display stretch); scale them to 480 lines before measuring - the UI is a plain 640 x 480 space.

* **Talk = window 0x40, a SHADE** (natives 7 / 54 / 182 / 224 -> 0x801067E8 / 0x80106698 -> 0x801026A4; the style
  byte r13 - 0x7CF0 = 3; the style table 0..9 -> windows 0x40, 0xF, 0x10, 0x40, 0x50, 0x51, 0x10C, 0xE6, 0xE8, 0x107).
  Element 102 (53, 303, 535 x 121) is drawn by callback 0x801058CC: the origin 0x800FE6D0(x, y + h - 4 - h) =
  (53, 299) (for 0x50 the h subtracted is the TEXT's, 0x800FA444: the line sits on the element's bottom), then
  0x8001EC08(0, 2, w, h, alpha, halve = 1 for 0x40..0x50, 0 for 0x10C): corners (x, y) / (x + w, y + h + 2) with
  y counted twice, 8-point arcs per corner (angle 2 pi i / 32), a FAN from the centre (x + w / 2, y + h / 2) to the
  radius-15 ring in black at the alpha (255 halved = 0.5), a STRIP from that ring to the radius-30 ring at alpha 0.
  Measured: 0.50 black, soft edge 15 px, x 38 .. 602 solid. The framed teal boxes (0xF / 0x10, texture 0x031A, the
  Poke Ball mark sprite 189) are the menus' (0x80106D3C with style 1 / 2: the mart's own lines).
* **Text slot renderer 0x800FC7E0**: a space advances (font cell width >> 1) x scale (0x800FCEB4; the menus' renderer
  0x800FD3F0 too) - 11 in font 0, 9 in fonts 1 / 3, 6 in 2 / 4 (the glyph rows' own space advance is 8 / 7 / 9 / 5);
  a glyph advances its width byte; a missing glyph cell + 2. Control code handlers by code at the slot table
  (r13 - 0x7D18) + 0x28. A new line (0x801327E0): pen x = origin, pen y += scale x (cell height + the slot's signed
  spacing byte +0x42) - 33 px in the message box (22 + 11). Talk text: font 0, white, no shadow, lines from the
  origin (a page is never centred; four lines fit). Typing: one character a 60 Hz frame (Dolphin c14).
* **The page-wait arrow** (slot +0x46, set when another page follows; not on the last page, not under a choice):
  0x800FD1E4 draws sprite 185 (texture 0x031A, cyan, 18 x 19) at the pen + (2, 8 + trunc(4 cos(pi c / 25))), c a
  frame counter mod 50 (r13 - 0x5BB8).
* **YES / NO = window 0x12** (native 11 = 0x8001E184 runs it, not 0x11): at (50, 200) - the dark box 341 (alpha 179),
  the frame 342, YES / NO (common 102 / 103) at (113, 217) / (113, 246), the pointer 343 on the chosen row
  (texture 0x0622). The question's page stays in the box without its arrow.
* **Battle line (window 0x50)**: the same shade sized to the WHOLE message's text (not the typed part), font 0 at
  (53, 378 + 64 - 4 - text height); one row = 23 high ("WES threw a SNAG BALL!" at (53, 415) in Dolphin).
* **Command / move windows (0x4B / 0x4C)**: the tab (element 180 / 193, a callback) shows the POKeMON's NAME in font 0
  at (62, 326); every label is white; the chosen row carries its cursor sprite (the elements' second sprite 54, the
  red chevrons on menu_009). The move names are in the narrow font 3. RECONSTRUCTED: the tab's y (-6 from the element).
* **Status / stat pictures** (kind-4 sequences by number, the 0x803727C8 rows): 0x26 / 0x27 red up / down, 0x28 /
  0x29 green, 0x2A / 0x2B blue, 0x2C / 0x3C gray, 0x2D purple up, 0x2E sleep, 0x2F paralysis, 0x30 freeze, 0x31 burn,
  0x32 poison, 0x33 bad poison, 0x34 confusion, 0x35 curse, 0x36 nightmare, 0x37 love, 0x38 leech seed, 0x39 berry,
  0x3B neoharu. 0x8021E288 (status 1) / 0x8021E04C (status 2) start them on the battler; the stat change 0x80221104
  (effects 0x0F..0x1C, jump table 0x8039A1C8) / 0x80222110(dir, stat): ATTACK / SP. ATK red, DEFENSE / SP. DEF /
  EVASIVENESS green, SPEED blue, ACCURACY gray. Before this round no battle code played them.

### UI+FX round 2: cursor chains, party balls, the status pictures' camera (start.dol) - read

* **A cursor object is a chain** (0x80104CA0): the chosen element's second sprite, then each sprite row's +0x14 next
  row until a row with flag 0x80; each piece at the element's point + the row's signed bytes 5 / 6, its own size and
  loop (row 54 -> 55 on the battle menus: the big chevron at (-15, 0), the small one at (-18, 3) on loop 56 = ">>").
* **Party balls** (windows 0xF1 player / 0xF3 foe at y 39, six 15 x 15 slots; 0xF2 / 0xF4 at y 170 unused here):
  slot callback 0x8000FFA8 (element 4522 + k = slot k) draws by the slot's state 0 / 1 / 2 / 3 sprite 436 (empty)
  / 940 (healthy, red) / 942 (fainted, dark) / 941 (status, grey) on menu003; the first element is the slot next to
  the HP boxes. Shown with the command windows.
* **Status pictures' camera**: 0x8021E288 / 0x8021E04C load (0x801DDD28) and start (0x801DA9E8) the sequence; every
  sequence start places its shot (0x801DBCCC -> 0x801D30BC): the sequence's camera, else the procedural shot of the
  battler with the head's motion byte. The sleep picture (wzx_nemuri_status) holds only a type-6 record and a sound
  (motion 2): no particles on disc.
* Dolphin (no code read): the summary prints the species as "/UMBREON"; the MOVES page opens with no row chosen and
  empty effect boxes, "A INFO" on its bar (A = the row cursor + POWER / ACCURACY / description); move rows and PP in
  font 3, PP "18/ 25"; the battle's HP-box names / numbers in font 3; the bag description keeps its message's line
  breaks, rows 24 apart; from "WES threw a SNAG BALL!" to the ball's end only the target's HP box shows.

### UI+FX round 3: the summary's page colour, the bag's pocket colour (start.dol) - read

* **Summary page colour**: element callback 0x80096C48 reads window 0x53's page index (+0x95) and writes the element's
  colour bytes (+0x64..0x66) from three float RGB rows at 0x8026F5C0: INFO (40, 200, 255), MOVES (55, 255, 210),
  RIBBONS (240, 255, 5). Its elements (the DOL's element rows at 0x802EF0A8 + 28 i, +0x14): 217, 232, 233, 276-313,
  345-367, 416-438, 462, 463, 485-498, 501, 1366-1402 (field/UiFx1Summary). The MOVES page's first row frame holds the
  LEARNED MOVES tab (sprite 289, menu_013); the moves sit in rows 2..5, "PP:" (message 11240, elements 411-415) on
  each; the NEW badge (element 394) and the APPEAL / JAM picture (385) belong to the learn-move / info views.
* **Bag frame colour**: callback 0x8001793C colours elements 511-514, 521, 522, 537-542, 544, 545 with the CURRENT
  tab row's +0x00 RGB (table 0x80266918; Dolphin: TMs green, BERRIES blue, KEY ITEMS purple, ITEMS white).
* Dolphin (no code read): the party action prompt is pocket_menu 11102 ("Do what with X?"); party panels print name /
  level / HP in font 3 ("91/ 93"); the action rows are white with the chosen row's cursor chain.

### UI+FX round 4: HP boxes outside the command phase, the summary's memo and ball mark (start.dol + Dolphin)

* **HP boxes**: the command input opens every box (0x80264C78 / 0x80265280 -> 0x80011288, window 0xFF + 0x45..0x4A),
  the battle end closes them (0x801EF2D4, the window list at 0x80279B70). Outside the command phase Dolphin shows only
  the boxes of the POKeMON the current action involves (the attacker during its move, the target during the hit / "A
  critical hit!", the gainer during "gained ... EXP. Points!", the snag target). The per-action open was NOT found:
  the port's rule (field/UiFx1Msg.focus) is RECONSTRUCTED from those frames: the POKeMON of the current event (mon,
  targets, line variables), kept while a line names none.
* **Battle lines that wait for A** (EXP / level-up / learned) carry the page arrow (sprite 185); auto-advancing lines
  ("A critical hit!", "WES threw a SNAG BALL!", "Gotcha!") do not (Dolphin).
* **Summary memo** (0x80095B40): species 0xC4 / 0xC5 (ESPEON / UMBREON) print 11235 "<nature> nature." and the memo
  11236 "<player>'s old friend."; other members 11213 (the memo's other cases 11237 fateful encounter, 11238 met at a
  distant land, 11239 received from DUKING depend on the origin fields: not ported). Labels with colour code 0x38
  ("\1 8") are orange (Dolphin 248, 168, 0).
* **Ball mark** (element 267, callback 0x800965C8 case 0x10B): the member's ball (+0x0F) < 13 -> sprite from the u16 table
  0x802EED28 (POKe BALL 244, ULTRA 51, GREAT 243, MASTER 50, ...).
* **Party page**: window 0x63's own Exit button (element 950, sprites 430 / 431, label 951 = common 7006) and the empty
  slots' panels.

### UI+FX round 6: challenge line, level-up stat window
- Fight 30317 = "\1\" \1#\1\0would like to battle!" (code 0x22 trainer class, 0x23 trainer name); 30318 =
  "\1% wants to battle!" (0x25 name). The game uses 30317 for a trainer battle (Dolphin: "LADY GWIN would like to
  battle!"). Class name = box25 trainerClass[trainer id] -> ColoImport4.classMap(online4)[class] -> common text.
- Level-up stat window (Dolphin, 640x480 frame): shade window x 102, y 328, w 357, two rows 32 apart; labels fight
  11205-11210 at x 102 / 302, "+N" at 217 / 417, values right-aligned at 259 / 459 (MEASURED from the frame).

### UI+FX round 7: mart menu, PC icon wheel (MEASURED from Dolphin frames, 640 x 480)
- Mart menu 0x62: rows at (100, 60 + 30k), font 1 white, cursor = the rows' s2 188 at the sprite row's offset; the
  frame's visible grey x 52..169, y 44..155, 12 px sides / 6 px top like window 0x11's pieces (187 / 184 corners,
  186 sides, 183 middles on texture 0x031A). Price rows: sign x 529, digits end x 598.
- PC main page: icon centres chosen (488, 299), next (607, 167), previous (626, 418) -> wheel (614, 293) r 126.
  Unchosen row text (70, 143, 180). Icons: 159 POKeMON (0x23), 161 Items (0x21), 160 Save (0x22), 162 Exit (0x20).
- Save page: Wes (field model, idle) head y ~157, feet ~397, centre x ~215; YES / NO over his legs.

### Story r99: the field camera - the room REL's 0x18-byte rows ARE camera rows; natives 127 / 147-150 (READ, -- r99)
<!-- r99 -->
- The room REL's six-float "0x18 markers" (RoomRel `boxes`, the cache's `field.marks`: 253 rows in 35 rooms) are the
  room's **camera rows** { x, y, z, A, B, C }: the room load 0x80117164 (from 0x801155CC's REL tables) keeps count /
  table at r13 - 0x5AB8 / - 0x5AB4 (flag byte - 0x5AAF = 1, smoothing flag - 0x5AB0 = 0).
- Every floor frame (0x80113A0C -> 0x801171C8, while - 0x5AAF is set and 0x80177A38 says no script camera): one row ->
  its values; more -> 0x80117514 (target = camera +0x1C = Wes's position): every row weighs 0.001 / d^2 (sda2 - 0x66C0;
  d^2 = PSVECSquareDistance 0x800A3BD8 of the row's x, y, z to the target, so y counts); a row with d^2 <= 1.0 is taken
  as it is. The first frame takes the result; later frames new = 0.25 old + 0.75 result (sda2 - 0x66CC / - 0x66C8).
  Then 0x80176868 (+0x10 = B), 0x801767E0 (+0x0C = A), 0x80176758 (+0x14 = C).
- The camera struct [r13 - 0x7BE0] (0x80452EC8 in Dolphin; init 0x80179BEC): +0x04 eye, +0x1C target (= Wes),
  +0x28 look offset (0, 14, 0), +0x14 C (yaw), +0x40 B, +0x44 A, +0x48 fov (default 30.0, sda2 - 0x5F80; native 150
  clamps 3 .. 120). Read in five Dolphin states (scratch r90 tmp/cam99b.py): eye = Wes + (A sin C, **B**, A cos C) - B
  is over Wes's feet, not over the look point; look = Wes + (0, 14, 0). M3_out (w93a, Wes at entry 0): rows give A 134.391
  B 40.582 C 0 (the port's blend: 134.391 / 40.583); D2_cloud_1 (w93cloud): A 113.65 B 77.07 C -0.776 (same).
- Per-floor records [r13 - 0x5678]: 0x28-byte rows, one per floor-table row (count [[r13 - 0x7868]], floor id +0x04 from
  the floor table [r13 - 0x7864] +0x0C): +0x00 state (0 not set / 1 / 2), +0x08..+0x10 the floor's own camera from
  **native 127 (B, A, C)** (0x80179A18; FieldScene11's "point" was this), +0x18 B, +0x1C A, +0x20 C, +0x24 fov kept
  by **natives 147 (B) / 148 (A) / 149 (C) / 150 (fov)** (0x80176868 / 0x801767E0 / 0x80176758 / 0x801766A8, which also
  set the camera). A room without camera rows keeps its script's 127 camera: M2_cave_1F_1 (85, 100, 0) = Dolphin
  w93cave's camera; D4_tower_1F_1 B 67.06 A 55.57 fov 45; D4_tower_2F B 98.85 A 81.90 fov 30 (records in w95t1f / w93t2f).
- Port: `field/Cam99` (Field.update one line, FieldScripts one line); the player's own turns / zoom stay an offset.
  Tests colosseum_round99.
- **r100 (-- r100): the floor's FIRST camera = the room DAT's own camera.** The floor load 0x801134E4 looks up the
  object (archive file id & 0x7FFF0000) | 0x1800 (0x8011525C; | 0x1A00 the model, | 0x1600 the lights) = the ROOM
  MODEL DAT's scene_data camera set (not a separate type-0x18 file: the towers have none) and calls 0x80179404:
  d = eye - interest (0x800D1A40: CObj +0x70 - +0x100), fov = the CObj's (0x800D1FDC), then 0x80179748(B = d.y, A = d.z,
  C = atan2(d.x, d.z), fov): a floor record in state 0 takes them (B < 0 -> 0; A < 10 -> A 30, B 0; A > 500 -> 500;
  fov 3 .. 120), state -> 1, +0x08..+0x14 = them; a record already set gives its +0x18..+0x24 instead (the camera as
  last left on that floor). Then native 127 (state 1 -> 2) and the camera rows act on top. Read from the disc (scratch
  r90 py/cam100all.lua, 166 room archives incl. battle fields): Realgam 1F / domes 67.06 / 55.57 fov 45, 2F 98.85 /
  81.90, towns 140 / ~117, houses 80 / ~66, caves / labs 110 / ~90, M2_cave_1F_1 80 / 66.9 (127 then gives 85 / 100).
  Dolphin RAM agrees on every room checked: D4_tower_1F_1, D4_tower_2F, M2_building_1F (80 / 66.9), M3_out (record
  +0x08 140 / 117.44), the cave (record +0x08 = 127's values). M2_out's 13 rows at Wes (33.93, 0, 254.25): the port's
  blend 131.062 / 18.825 = Dolphin K15's RAM. Import: `ColosseumImport:_model` -> `Cam99.importRoom` -> rec.cam100
  { B, A, C, fov } (next import).
- Audit (the disc, 166 archives; scratch r90 tmp/cam100_audit.txt): 25 field rooms have camera rows (towns M1-M4_out,
  D2 cloud / magma / valley / crater / out, D1_out, D4_out_2, M1_stadium_1F, M2_police_1F, M1_pc_B1, D1_garage_B2_2,
  M4_subway_B2_1 / B3, S1_out); 55 room scripts call native 127 (houses 65 / 80, caves and Mt. Battle 85 / 100,
  M2_police_1F 67.84 / 78.11 / 0.54, S1_shop_1F 68.32 / 73.12 / -1.0, D4_tower_2F_2 65 / 80); every other room keeps
  its DAT camera (Realgam's tower / domes, the labs, the Under's houses, Snagem, the colosseums).
