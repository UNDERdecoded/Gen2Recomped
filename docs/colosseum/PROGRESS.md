# Pokemon Colosseum: progress per round

`PLAN.md` is the roadmap, `FORMATS.md` the disc structures. This file is
what each round did and how it was checked. No game data here: numbers are
counts, sizes and timings measured on the player's own disc.

## Round 2 (2026-12-10) - phase 1: importer, cache, launcher

- [x] **Importer** `src/colosseum/ColosseumImport.lua` (runs in the launcher's
      import worker thread, `src/import/rom_import_worker.lua`, unchanged):
      reads the disc once in place (CISO/ISO, or a save-directory path on
      Android), every `.fsys` in disc order, converts all 1,805 scene models
      (178 rooms, 527 Pokemon, 1,100 object/character models; 852 are byte-
      identical copies in other archives and share one file; 44 have nothing
      to draw) and 5,168 distinct textures.
- [x] **Identity** without the 48 s Redump hash: header (GC6E01) + FST SHA-1
      before anything is written (`ColosseumLauncher.identify`, instant), and
      a content digest of every byte the import reads (MD5 per archive via
      `love.data.hash`, ~1 s for 367 MB) checked against
      `GameVersion.colosseum.fsysMd5` at the end. The full Redump SHA-1
      (`DiscIdentity.redumpSha1`) stays an optional verify step: it also
      covers the DOL, sound banks, videos and padding, none of which the
      cache is built from.
- [x] **Cache format** (Android-first, see `CmdlFormat.lua`, `TexCodec.lua`):
      `.cmdl` = vertex buffer in the GPU layout (28 bytes: f32 pos, f32 uv,
      u8 colour, u8 normal), u16/u32 index buffer, one draw range per
      material, texture names; lz4. Textures: CMPR -> DXT1 DDS by a lossless
      byte shuffle + a DXT1 mip chain (desktop); other formats -> RGBA8 + a
      half-size variant; the DDS mip 1 is the low-detail variant. Index
      `data/generated/colosseum_index.lua` (rooms / pokemon / models with
      file, counts, bounds, core bounds, textures) for lazy per-model
      loading; `colosseum_done.lua` stamp (cacheVersion 1, complete);
      the launcher's `rom-cache.complete` marker
      (`colosseum-cache:colosseum:v1:<sha1>`). CacheFs conventions: both
      trees under the `colosseum/` prefix, bulk writes, PS5 pack.
- [x] **Launcher**: GameCube console (`LauncherSidebar.CONSOLES`), Colosseum in
      `ORDER` after the Zelda cartridges, `importable = true`, PRE-ALPHA,
      card worded for a disc ("Import disc", ".iso/.gcm/.ciso"). Disc entry
      points: drag-and-drop / `startPath` (sniffed, never read whole),
      Import button -> native picker filtered to .iso/.gcm/.ciso, and on
      Android/consoles a scan of the save directory's `imports/` (and root).
      GCZ/RVZ/WIA are named and refused with the convert hint.
- [x] **Viewer** (`ColosseumRuntime` + `ui/Viewer.lua`): main.lua boots it for
      engine "colosseum"; ROOMS / POKEMON / MODELS lists, 3D view from the
      cache only, orbit camera; keyboard, gamepad, mouse, touch (tap, drag,
      pinch, BACK); HUD with frame time, 3D draw calls, model texture and
      mesh memory, Lua memory, load time; TEX (full/half), RES (100/75/50%).
      Esc / B / START / BACK return to the launcher (HostShell).
- [x] **Material subset** (phase-2 start): opaque parts alpha-tested with depth
      writes, then translucent parts (render mode XLU bit / material alpha)
      blended with depth writes off; render mode bit 29 keeps the depth
      buffer.

### Measured (desktop, LuaJIT, the user's CISO on a hard disk)

| What | Result |
|---|---|
| import, in the real launcher (worker thread) | 34.1 s |
| import, harness (same code) | 37.4 s: textures 18.4, scene decode 5.2, packing 3.0, disc reads 1.1 |
| import, JIT off (phone proxy), desktop mips | 217.7 s (textures 137.6) |
| import, JIT off, phone mode (no DXT mips, `ColosseumLauncher.manifest` on Android/iOS) | 104.2 s (textures 22.5, decode 13.9, packing 8.9; most of the rest is LZSS on the FFI path without the JIT); cache 133.3 MiB |
| cache | 157.7 MiB in 6,869 files: models 47.9 MiB (lz4; 90 MiB raw), DXT1 textures 97.8 MiB, RGBA 7.8 MiB, half RGBA 2.8 MiB, index 1.4 MiB |
| geometry | 2,790,211 unique vertices, 2,617,190 triangles (round 1's un-indexed decode: 10.1 M vertices) |
| biggest room (D4_tower_2F: 43k verts, 34k tris, 102 materials, 51 textures) | load 15 ms; 0.8 ms/frame uncapped; 102 draw calls; 0.9 MiB DXT1 textures; 1.3 MiB mesh |
| same room, phone emulation (JIT off, RGBA decode path, 50% res) | full: load 278 ms, 6.8 MiB textures; half: load 80 ms, 1.7 MiB |

### Checked

- `tests/colosseum_cache_test.lua` (new, invented data): cmdl round trip,
  CMPR -> DXT1 against the GX decoder pixel for pixel, the encoder, DDS,
  CRGB, the serializer, isReady / stamp rules, marker line, registry and
  GameCube console.
- `tests/colosseum_disc_test.lua` updated (importable, in ORDER, GameCube).
- Real app, real input (`scratch_claude/colosseum/r2/app`, events through
  love.event / love.filedropped, APPDATA on G:): launcher -> Games ->
  GameCube -> Pokemon -> Colosseum -> drop the disc -> import -> Play ->
  viewer -> orbit, room list, Pokemon list, pad, touch -> Esc / BACK ->
  launcher.

## Round 3 (2026-12-10) - phase 2: skinning, animation, materials, collision

- [x] **Skinning** (cacheVersion **2**, re-import): skinned models (types
      0x04 and 0x1E: characters, NPCs, Pokemon, trainers - 743 distinct
      files) keep their skeleton. `.cmdl` v2 (`CmdlFormat.lua`): joint table
      (parent, flags, rest TRS, inverse bind; 96 bytes each), a palette of
      the joints vertices actually follow (largest on the disc: 94, most
      under 32), and a second vertex stream of 4 palette indices + 4 weights
      per vertex (sum 255). Vertices are in BIND space (see FORMATS.md: the
      bind pose is not always the rest pose; single-weight envelopes are
      joint-local).
- [x] **GPU skinning** (`render/CmdlSkin.lua`): palette as a vec4 uniform
      array (3 rows per joint), shader buckets 16/32/48/64/96 joints, the
      skin stream attached with `Mesh:attachAttribute`. Before compiling it
      asks GL for `GL_MAX_VERTEX_UNIFORM_VECTORS` (FFI through SDL, best
      effort; 1024 on the test desktop) and falls back to **CPU skinning**
      (FFI blend into a copy of the vertex stream, `setVertices`) when the
      bucket does not fit (GLES2's minimum 128 vectors takes ~38 joints) or
      the compile fails. K toggles GPU/CPU in the viewer for measuring.
- [x] **Animation** (`HsdAnim.lua`, `CanmFormat.lua`, `Skeleton.lua`):
      AnimJoint/AObj/FObj decode (every op and value format; 14,715 clips,
      0 errors), HSD interpolation (step, linear, hermite with slopes,
      SLP/KEY), clip start frames. Cached per model as `.canm` (the key
      streams kept in their compact disc encoding, zlib; decoded per clip
      when it is picked: 0.05-3.7 ms). 6,624 distinct clips, 29.8 MiB.
- [x] **Viewer**: TRAINERS list (the 74 trainer `.pkx` - "POKEMON 527" is
      now POKEMON 453 + TRAINERS 74), animation bar (< PLAY/PAUSE > GPU/CPU,
      clip n/N, frame; keys P , . K; pad L3/R3; touch), the camera frames
      the posed joints and follows root motion, the default clip is the
      first of 30+ frames.
- [x] **Materials**: environment / reflection maps (sphere-mapped from the
      view-space normal, combined by the TObj colour op; a material with only
      a reflection map draws it as its base - the black tower statues),
      texture matrix ON by default (repeat/scale verified on tiled floors and
      the sky; translate applied, order unverified), translucent parts drawn
      back to front by view depth of their centroid, the model's own lights
      (ambient + 3 infinite LObjs) on DIFFUSE materials of characters and
      Pokemon (L toggles). Survey numbers in FORMATS.md.
- [x] **Collision** (`CcdCollision.lua`, `render/CollisionOverlay.lua`):
      .ccd decoded (objects, five part kinds, XZ grids, triangles with
      normal + attribute), cached per room (124 rooms, 77,042 triangles),
      drawn as an overlay (C / COLL): floors green, walls red, low walls
      yellow, slot-4 lists blue; lines up with the room geometry.
- [x] **Fixes**: single-weight envelope vertices were placed with
      world * inverseBind (collapsing NPC heads and hands at the origin in
      round 2's static view) - now joint-local as the game does; LZSS picks
      the pure-Lua path when the JIT is off (24 MB/s vs 9 MB/s FFI);
      the launcher's CONTINUE card no longer overflows at 540 px portrait
      (the button says "Play" when "Play <name>" does not fit).

### Measured (desktop, LuaJIT, GTX-class GPU)

| What | Result |
|---|---|
| import in the real launcher | 36.6 s (round 2: 34.1); clip packing 5.1 s of it (zlib level 6; level 9 cost 12 s for 0.3 MiB less) |
| cache | ~195 MiB, 7,770 files: models 51.0 MiB, clips 29.8 MiB (lz4: 36.8 MiB), collision 1.6 MiB (124 files), textures 108.6 MiB (5,220: the reflection maps added 52) |
| pose cost (evaluate all tracks + joint matrices + palette), Lua, JIT on | Torchic (105 joints, palette 52, 5,516 keys): 0.07-0.12 ms; NPC (28 joints): 0.01-0.02 ms; largest palette (94): 0.06-0.08 ms |
| frame, uncapped | Torchic GPU skin 0.79 ms, CPU skin 0.80 ms; NPC 0.62 ms; 94-joint model 0.72 ms |
| phone emulation (JIT off) | Torchic GPU skin: pose 0.17 ms, frame 0.86 ms; CPU skin: pose 0.76 ms, frame 1.44 ms |
| clip decode on pick | 0.05-3.7 ms (Torchic's 5,516-key clip) |

### Checked

- `tests/colosseum_anim_test.lua` (new, invented data, 41 checks): FObj
  streams (every op, packed counts, varint waits, formats, truncation),
  interpolation, `.canm` round trip, skinned `.cmdl` v2 build/parse (skin
  stream, joints, inverse binds, the v2 material with environment slot and
  uv translate), Skeleton rest/posed palettes, a hand-built `.ccd`, LZSS
  path choice, the trainer rule, the scene light reader.
- `colosseum_cache_test`, `colosseum_formats_test`, `colosseum_disc_test`
  unchanged and passing.
- Disc checks (scratch kit `scratch_claude/colosseum/r3/lua`): every clip
  decodes; skinning consistent (no triangle stretched more than 1.45x in
  any Torchic clip pose; NPC idle pose matches its T-pose bind); inverse
  binds vs local-matrix conventions (classical scaling confirmed);
  collision grids all valid.
- Real app (`scratch_claude/colosseum/r3/app`): launcher -> import ->
  viewer: tower env maps on/off, collision overlays, uv matrix on/off,
  Torchic / trainer / NPC clips at several frames, GPU/CPU toggle, the
  94-joint bucket, phone emulation, touch on the anim bar, portrait 540 px
  viewer and launcher, back to the launcher.

## Round 4 (2026-12-11) - phase 3 start: walk a room

- [x] **Field mode** (`field/FieldApp.lua`, `field/Field.lua`): Play opens
      the field in Phenac City (`M1_out`, its 5th entry point); VIEWER / V
      / gamepad BACK opens the round-2/3 viewer, whose WALK (J) opens the
      selected room in the field; ROOM < > / PgUp PgDn / LB RB step
      through the 124 rooms with collision, N cycles the entry points.
      Keyboard (WASD / arrows run, Shift walks, Q E turn the camera),
      gamepad (left stick: a light push walks, a full push runs; right
      stick camera), touch (a virtual stick where the left half of the view
      is touched, drag / pinch the right half). HUD: room, position,
      role / clip, speed, the floor attribute, triggers touched, frame /
      update / draw / pose times, draw calls, texture and Lua memory.
- [x] **Walking** (`field/FieldCollision.lua`): the height under the feet
      from the .ccd floors through their own XZ grids (verified exact on
      the disc), step 5, slope limit (floor normal y >= 0.5), walls pushed
      out horizontally (three spheres above the step height), NPC
      cylinders (radius from the character table), sliding along blocked
      axes, moves split into steps under 0.4 x radius.
- [x] **Wes** = the character table's row 1 (`ken_b1`, field_common).
      Clip roles from the table's slots: idle clip 2, walk clip 3, run clip
      4 (1-based) -- identified by the table (`CharTable.lua`: slot 1/2/3 =
      idle/walk/run on every walking character) and checked on screen (the
      walk's feet sweep, the run swings arms and coat). Ground speeds from
      the clips' planted feet: walk 19.0, run 51.1 units/s (a character is
      ~17 units tall).
- [x] **Leg IK** (`SkeletonIK.lua`, hooked into `Skeleton:pose`): the field
      characters' clips move IK targets, not the legs -- without IK Wes slid
      with fixed legs. Two-bone solve per chain (hip / knee / end, target
      found by the effector's rest translation); every field model has 2
      chains; the viewer gets it too.
- [x] **Room contents** (`RoomRel.lua`, `CharTable.lua`; FORMATS.md): the
      room REL's entry points, character rows (model id -> the common_rel
      character table -> the model's file id -> the cached model) and
      6-float markers. 164 room RELs, 0 errors: 316 entry points, 783
      character rows, 253 markers; the character table has 150 rows. The
      field places one NPC per spot (26 of Phenac's 27 rows; the hotel's
      4) with its idle clip, each actor posing the shared mesh before it
      draws.
- [x] **Collision attributes** (FORMATS.md): slot 3 = trigger planes
      (class bits << 16 | id), the doors / area edges; 186 of 313 entry
      points stand 5-15 units in front of one. Walking into the hotel door
      reports trigger 6 (classes 3 and 6); the hideout exterior's doors 4,
      5 and its map edge 2 likewise.
- [x] **GX cull modes** (cacheVersion **3**, re-import): PObj flag bits
      14-15 split materials (`.cmdl` flags bits 12-13); drawn with GX's
      clockwise front faces. The rooms now look as in the game (walls
      facing away from the camera vanish) and the floors / characters keep
      their faces.
- [x] **Camera**: follow camera at a fixed bearing (south of the player,
      ~49 degrees down, 80 units), smoothed; pulled in front of walls that
      would hide the player (`field/CameraOcclusion.lua`: the room's render
      triangles in an XZ grid, GX cull respected; 0.02-0.03 ms a ray).
      The type-0x18 camera DATs are event cameras, not the field camera.
- [x] **Index**: room records carry `field` (entries, NPC rows, markers),
      the index carries `characters` (name, file id, slots, radius, height).

### Measured (desktop, LuaJIT, GTX-class GPU, 1024x768)

| What | Result |
|---|---|
| import, harness / real launcher | 36.0 s / 39.6 s; 7,775 files, 192.8 MB written |
| room load (model + collision + occlusion grid + NPC models) | Phenac 86-94 ms (26 NPCs), hotel 14-40 ms, Mt. Battle approach 21-48 ms |
| frame, uncapped, Phenac (26 NPCs + Wes, 140 draw calls) | JIT on 3.8-4.0 ms (update 0.05-0.16, draw CPU 1.8-1.95, poses 0.5-0.7); JIT off 5.0-5.2 ms (draw 3.0-3.2, poses 1.6) |
| frame, uncapped, hotel (4 NPCs, 47 draws) | JIT on 2.7-3.1 ms; JIT off 3.0-3.1 ms |
| real app (vsync) | 16.67 ms average at the display rate, max 17.8 ms; CPU update + draw 2.1-2.3 ms (JIT off 3.0-3.5) |

### Checked

- `tests/colosseum_field_test.lua` (new, invented data, 40 checks): a
  hand-built REL (sections, self relocations, the three table kinds, the
  importer's record), an invented character table among junk and a decoy,
  a hand-built .ccd (floor under the feet vs a floor overhead, steep face,
  wall push, a body above the wall, trigger id / class / list), a six-joint
  leg (chain found, ankle on target, bone lengths, knee forward, rest pose
  unchanged), the cull bits through build / parse.
- `colosseum_anim_test` (the cacheVersion check now `>= 2`),
  `colosseum_cache_test`, `colosseum_formats_test`, `colosseum_disc_test`
  pass; the launcher / importer tests touched by the runtime have the same
  failures as before this round (launcher_donate 14, launcher_settings_page
  2, launcher_settings 3, rom_importer_reimport_loop 3).
- Real app (`scratch_claude/colosseum/r4/app`): launcher -> import ->
  Play -> field (Phenac) -> keyboard run / walk / camera, stand-in gamepad
  run / walk / camera, touch stick -> VIEWER -> hotel WALK -> door trigger
  -> Mt. Battle approach WALK -> ROOM > -> Phenac stairs (y 20.2 -> 33.0 ->
  19.3) -> Esc -> launcher. Key HOLDS are injected (love.keyboard.isDown
  reads SDL state Lua cannot synthesize); the gamepad is a stand-in object
  (no pad attached); touches are real love events.

## Round 5 (2026-12-11) - doors, talk, text

- [x] **Registration test fix** (`tests/polished_crystal_registration_test.lua`):
      "polishedcrystal last in ORDER" had been failing since Renegade
      Platinum (a Platinum hack) was appended after it, not because of
      Colosseum (which sits before the hacks). The check now asserts the
      rule it was written for: Polished Crystal after Crystal and Prism with
      only ROM hacks (`romhack = true`) behind it. ORDER is unchanged.
- [x] **Scripts** (`ScriptCode.lua`, FORMATS.md "Scripts"): header,
      function table, every opcode's length (all 175 scripts decode to
      their ends), native calls with their constant arguments by a straight
      stack walk; native 54 = show a message.
- [x] **Messages** (`MsgTable.lua`): ids -> UTF-8 with the control codes
      kept; boxes / lines / player name / speaker mark for display. The
      importer writes each room's table to the cache
      (`data/generated/colosseum_text/<room>.lua`; 113 rooms, 3,920
      messages).
- [x] **Where doors lead** (`RoomLinks.lua`, `FieldImport.lua`): common_rel's
      interaction table (594 rows: method, room id, trigger id, common /
      room script function + parameters; function 4 = warp). Room ids are
      the game's own numbering; no table names them, so each id is matched
      to an archive from the disc's own evidence: 93 ids, 156 warp links.
- [x] **Room transitions** (`field/FieldEvents.lua`, hooks in `Field.lua`):
      walking into a warp plane fades out (0.3 s), loads the target room at
      the link's entry point, fades in; triggers re-arm once Wes is off
      every plane; world-map exits show a note.
- [x] **NPC talk**: A (Enter / Space / Z, pad A, touch A button) next to an
      NPC facing it: the NPC turns to Wes, a text box prints its first
      message (the row's script function -> native 54), A finishes / next
      box / closes. Press-A planes with a message link (shelves, signs)
      show theirs. 376 NPC rows carry a message id.
- [x] **Shared NPC spots**: the row with a talk message wins; the flags'
      bits 22 / 23 surveyed (story-phase groups, FORMATS.md).
- [x] cacheVersion **4** (re-import).

### Measured (desktop, LuaJIT, 1024x768)

| What | Result |
|---|---|
| import, harness / real launcher | 37.5 s / 44.8 s; 7,888 files, 193.3 MB (round 4: 7,775, 192.8) |
| link matching at import | < 0.1 s (594 rows x 164 rooms, 3 rounds) |
| room change (fade 0.6 s total) | load 9-24 ms into a house / the PC, 67-84 ms into Phenac (JIT on and off alike) |
| text box | no measurable cost (update 0.04-0.06 ms, draw 0.6-0.9 ms in a house) |
| real app (vsync) | 16.67 ms average, max 17.8 ms in the PC after five doors |

### Checked

- Real app (`scratch_claude/colosseum/r5/app`, real key events with the
  held state injected, a real touch on the A button): launcher -> import
  -> Play -> Phenac -> house (door 1) -> talk (Enter) -> Phenac (door 2) ->
  POKEMON CENTER (door 3) -> talk (touch A) -> its basement (door 4) ->
  back up (door 5) -> Esc -> launcher. Field harness the same chain with
  the JIT off.
- `tests/colosseum_script_test.lua` (new, invented data, 29 checks): a
  hand-built .scd (function table, talk function, loop with jumps, float,
  operators), a .msg with control codes and a non-ASCII letter, the text
  file round trip, an interaction table among junk bytes matched to three
  invented rooms and a decoy, the links, the text box's UTF-8 cut.
- `colosseum_field_test` (cacheVersion check now `>= 3`) and the other
  colosseum tests pass; the launcher / importer tests have the same
  failures as before this round (launcher_donate 14, launcher_settings_page
  2, launcher_settings 3, rom_importer_reimport_loop 3);
  polished_crystal_registration now passes (38/38).


## Round 6 (2026-12-11) - script VM, story flags, lifts

- [x] **Script VM** (`ScriptVM.lua`, FORMATS.md "Scripts"): every opcode
      with its meaning (operand types: value / local index / global
      index; the operator table; calls with `this` + arguments and a
      result; frame waits), threads that block on a native and resume,
      at most 20,000 steps a thread and 60,000 a frame, runaways stopped
      and logged, empty function slots skipped. Over every function of
      the 130 room scripts at four story points (8,140 runs, natives
      answered at once): 0 errors, 0 runaways; the loops that are still
      running after 600 frames are the room / behaviour loops.
- [x] **Natives** (`ScriptNatives.lua`): 23 handled - messages (54,
      speakerless 7, menu 224 shown), YES / NO (11), window close (8),
      talk end (55), flags (78 / 79 / 81) and numbers (80 / 82), random
      (2), rows by index (50), groups (118), battle (102, counted as won)
      and its result (103), music / sound (104 / 105 / 109, logged), the
      way in (180), the room-loop poll (31), the per-frame character step
      (71), cries (218); the other ~130 numbers are logging stubs.
- [x] **No common script**: 0x0596xxxx are engine functions (no other
      file on the disc carries the script header). The COMMON message
      tables (Pokemon Center, system lines) are three .msg tables
      embedded in common_rel: found by shape, merged into
      `data/generated/colosseum_text/common.lua` (4,921 messages); the
      text box falls back to them.
- [x] **Message control code 0x07 takes one argument byte** (round 5's
      survey missed it): the menu lines of some rooms (Mt. Battle's rest
      areas, the Pokemon Centers) and the common tables printed shifted
      characters after it; `MsgTable` now skips the byte.
- [x] **Story flags** (`StoryFlags.lua`): one store for flags and
      numbers; milestones 986..1165 (each set once, in story order); the
      STORY POINT (milestones up to it set) starts at 993 (Phenac
      reached); F5 / F6 (Shift: ten) step it in the field and re-run the
      room's setup; dump / load for the save to come.
- [x] **NPC rows from the scripts** (`field/FieldScripts.lua`): rows with
      flag bit 31 show by default, functions 0-3 run at load and switch
      rows (native 50, by index) and groups (118); Phenac at 1002 shows
      the three raid rows, at 1004+ they are gone again.
- [x] **Talk through the VM**: the row's function runs as a thread
      (locals: room, NPC, Wes); messages wait for the box, YES / NO opens
      a choice under the question's last page (keys, pad, touch), flags
      change. Phenac's gate NPC (row 6) says a different line at 993,
      1001 and 1043; the Pokemon Center nurse and the travelers branch on
      YES / NO. Room functions named by press-A / walk-in interaction rows
      run the same way (the scripted events on Pyrite's and Agate's
      plazas fire while walking).
- [x] **Lifts**: the lift rows carry this lift / target room / target lift
      / direction; Wes rides to the matched room and stands at the entry
      point nearest the target lift (Pyrite's building 1F -> 3F, the
      hideout lab 1F -> B1). World-map exits open a placeholder map (the
      matched `_out` rooms) that travels to the picked one.
- [x] **Links checked outside Phenac**: offline, 140 of the 156 matched
      warps land within 45 units of a way back (6 caves at 46-53, 10 to
      story-variant rooms - `M4_enter_1F`, `M4_junk_1F`, `M4_train_1F`,
      `M2_enter_1F(_2)`, `M1_stadium_1F` - whose way back belongs to the
      variant). Walked for real in Pyrite (9 doors), Agate (5) and The
      Under (9): 22 of 23 arrive where the link says, 19 walk back; the
      misses are an Agate cave door blocked by a scripted event and two
      variant rooms. Matched room ids: still 93.
- [x] cacheVersion **5** (re-import): room scripts
      (`data/generated/colosseum_scripts/<room>.scd`), the common text,
      lift targets in the links.

### Measured (desktop, LuaJIT, 1024x768)

| What | Result |
|---|---|
| import, harness | 34-45 s; 8,015 files, 195.4 MB (round 5: 7,888, 193.3) |
| room setup (functions 0-3) | 0.03-0.07 ms (houses, PC), 0.3-1.4 ms (Phenac, 48 functions) |
| VM per frame | 0.001-0.05 ms (talk threads, waits); a talk's whole run < 0.1 ms of VM time |
| all scripts x 4 story points (scratch probe, no LOVE) | 12.2 M steps in < 1 s |
| frame, field harness | Phenac 3.0-3.6 ms, houses 2.2-3.0 ms (unchanged: the VM is not visible in the frame) |
| frame, field harness JIT off | Phenac 4.0-4.2 ms; setup 0.23-1.15 ms, VM 0.001-0.002 ms a frame |
| real app (vsync), import in the launcher | 35-42 s; 16.67 ms average, max 17.7 ms in the PC after talks |

### Checked

- `tests/colosseum_vm_test.lua` (new, invented bytecode, 32 checks): a
  talk with a flag branch, YES and NO, a with-this call and a plain call,
  a float global, a frame-wait loop (frames counted), a runaway (stopped,
  logged), rows / groups / an empty slot, story points and the flag
  store's round trip, two embedded message tables among junk.
- `colosseum_script_test` (cacheVersion check now `>= 4`) and the other
  colosseum tests pass; the launcher / importer tests have the same
  failures as before this round (launcher_donate 14,
  launcher_settings_page 2, launcher_settings 3,
  rom_importer_reimport_loop 3).
- Field harness (`scratch_claude/colosseum/r6/fh`, steps_r6 / steps_links)
  and the real app (`r6/app`, launcher -> import -> Play, real keys).


## Round 7 (2026-12-11) - scenes, items, marts, heal, PC

- [x] **The main function** (`field/FieldCutscene.lua`, FORMATS.md
      "Scripts"): the function holding the "native 31; wait 1" loop - 4 in
      110 rooms, 5 / 6 / 7 / 10 / 11 in the 15 story-heavy ones - starts
      after the room loads and runs under the VM's caps (20,000 steps a
      thread, 60,000 a frame); it yields every frame (Phenac: 91 steps a
      frame when idle). Round 6's "cutscene in function 4" were scene
      functions this loop calls on story flags.
- [x] **Scene natives**: camera (36 / 37 / 40 / 41 / 140 / 141 / 160 /
      179), fades (28 / 29), waits (157), characters by (scope, id) -
      show (50 for 100 / 101), clips (51 / 53), place / facing (59 / 60),
      walk / speed / wait (61 / 69 / 62), turns (66 / 68), paths (72 / 73 /
      74), stand (65 / 67), holds (76 / 77), flag bits (63 / 64), the
      partner following (126), emotes (131), the player's box (58), room
      ids (92 / 93 / 94), story battles (152, counted as won), quiet
      bookkeeping (136 / 161 / 216 / 46 / 49). Blocked waits resume when
      their condition holds (checked each script frame), at most 20 s
      (logged). Scenes lock the player and the doors; 33 gives the field
      camera back.
- [x] **The partner** (Rui: character table row 2) follows Wes from
      milestone 996 (debug default) or when a script shows her, walks /
      runs behind him, and acts in scenes as character 101.
- [x] **Played**: Phenac's arrival (story 992: the kidnappers, the sack,
      the battle counted as won, the townspeople; 18 boxes) in the real
      app by keys, start to finish; the Snagem raid (998, entry 8: 24
      boxes, a YES / NO) in the field harness. Scene lines match the
      room's text ids the script names.
- [x] **Items and marts** (`ColosseumItems.lua`, FORMATS.md "Items and
      marts"): the item table in start.dol (397 rows, 279 named: price,
      coupon price, pocket, name / description ids, parameter) and the 14
      mart lists in pocket_menu's REL, found by shape at import ->
      `data/generated/colosseum_items.lua`.
- [x] **Heal, marts, PC, items** (`field/FieldShop.lua`): 83 heals the
      party (a short "healing" pause between the nurse's lines), 25 opens
      the mart (names from the common text, prices from the item table;
      quantity 1-99, money checked), 119 / 219 / 120 / 186 give / take /
      count items and coupons. The PC is the interaction table's common
      function 0x0D on a press-A plane: a placeholder menu (money, party,
      bag). Bag / money / coupons / party + the story flags are saved in
      `colosseum_field_state.lua` (save directory) and loaded by a fresh
      field.
- [x] **Press-A planes** (`field/FieldPress.lua`): collision slot 4 (round
      4: "unknown") holds them, id in the attribute's high half; the PCs,
      shelves and signs indoors answer A now.
- [x] **Room ids 93 -> 98**: a press-A row naming one of the room's
      slot-4 planes counts for the room, 6 matching rounds (was 3). Added
      and walked: Agate's house B, PC and mart (M3: 7 of 8 doors walked
      there and back, the cave door blocked by its scripted event); The
      Under's bottom / entrance B1 and the second outskirt area matched.
      Four Realgam ids moved to fit the id runs (dome 6 = 108 next to
      103-113, the tower 2F variant = 124, the exterior variant = 123; the
      exterior's own id 2 is **unverified**); the casino (64) is no longer
      matched. Offline: 148 of 164 warps land next to a way back (the same
      16 misses as round 6: caves and story variants).
- [ ] **Doors** not animated: the door props are clips of the room model,
      which the cache keeps static (needs skinned rooms: round 8).
- [x] cacheVersion **6** (re-import).

### Measured (desktop, LuaJIT, 1024x768)

| What | Result |
|---|---|
| import, harness / real app | 43-48 s / 77 s (round 6: 34-45 s); 8,016 files, 194.4 MB |
| item + mart search at import | 0.02 s |
| arrival scene, field harness | 3.0-3.7 ms a frame (JIT on), 4.1 ms average with the JIT off (6,716 frames in 27.7 s); VM 0.03-0.07 ms a frame |
| real app (vsync) | 16.67 ms average, max 17.7-18.2 ms (Phenac, the PC, the mart) |
| main loop when idle | 86-91 VM steps a frame (Phenac), 11 (PC, mart) |

### Checked

- `tests/colosseum_cutscene_test.lua` (new, invented data, 35 checks): the
  main-function finder, a scene thread (place, walk, wait for the walk,
  script camera, fade + wait, turn + wait), 33 / 58, a wait past its cap,
  buying / taking / healing and the save text, the mart's keys, the item
  table and mart lists by shape among junk, slot-4 press-A planes.
- The other colosseum tests and the launcher / importer tests: the same
  results as round 6 (launcher_donate 14, launcher_settings_page 2,
  launcher_settings 3, rom_importer_reimport_loop 3 failures before and
  after).
- Field harness (`scratch_claude/colosseum/r7/fh`: steps_cut, steps_links,
  steps_r6) and the real app (`r7/app`, launcher -> import -> Play,
  field_steps_r7: F5 -> the arrival scene by Return presses, F6, the
  Pokemon Center YES + heal, the PC, the mart's purchase by keys).



## Round 8 (2026-12-11) - Pyrite / Agate / The Under scenes, doors, names, the field menu

- [x] **Scenes of Pyrite, Agate and The Under** played start to finish
      (field harness `r8/fh` steps_cut8; the real app `r8/app`
      field_steps_r8 by keys): Pyrite's arrival (the town fly-over, two
      townsmen: 6 boxes), the man stumbling out of a Pyrite door
      (story 1026 + its flags: the door slides open by native 96, he
      falls, 1 box), Agate's arrival (the fly-over, the partner: 3 boxes), The
      Under's broadcast (the big screen, its host, the partner: 10 boxes). Story
      milestones mapped per room (Pyrite 1017-1049, Agate 1056-1078, The
      Under 1080+; `r8/` notes).
- [x] **Round-8 natives** (`field/FieldScene8.lua`, FORMATS.md "Scripts"):
      character flag bit 0x20 shows a hidden row (63 / 64; a townsman appears for
      his scene and leaves behind its fade), 65 / 67 told apart (back to
      the row's behaviour / stop now), 165 / 181 turn to another character,
      177 + 232 a trainer walking up to the player, 169 the trainer's sight
      check, 168 stop, 151 walls on / off, 125 a scripted room change, 217 a
      gift POKeMON (placeholder: the gift table is not decoded), 223 save,
      132 a message's value (a POKeMON's name), 17 an item's room use, 137 /
      95 music fade / sounds (counted), 98 / 153 / 209 / 171 bookkeeping,
      42 / 46 EVENT CAMERAS (below), 96 / 97 doors / props
      (`field/FieldProps.lua`). Handled: 93 of the ~183 numbers (round 7: 72); 28's
      white fades never occur on the disc (2 / 3 only).
- [x] **Event cameras** (`EventCamera.lua`, `field/FieldEventCam.lua`): the
      room archives' type-0x18 DATs (CObj + eye / interest WObj tracks +
      FOV) decoded at import into `colosseum_cameras.lua` (117 cameras);
      native 42 plays one as the script camera at 60 frames a second,
      native 46 waits for it - the town arrivals fly over the town.
- [x] **Scripted walks respect walls** (`FieldCutscene`): the room's walls
      push a scripted walk out unless native 151 turned them off for the
      character; a walk held by a wall for a second is placed at its target
      (logged; none in the scenes played).
- [x] **Speaker names** (`field/FieldNames.lua`, `MsgTable`): control code
      0x2C is the partner's name (all 217 uses start a partner line), 0x59
      / U+2031 the speaker's (the player's or the partner's name; dropped
      for other characters, unverified); the player's and the partner's
      names are the name entry menu's defaults (its table in the cache,
      cacheVersion 7). The partner's lines now start with her name.
- [x] **Doors open and close** (`RoomProps.lua`, `field/FieldProps.lua`): the
      importer splits each room into the static room (unchanged draw
      path) and its PROPS - the small model sets with their own clips, 243
      on the disc, written as small skinned models (.cmdl v2 + .canm). A
      door row's trigger plane picks the nearest prop (every Pyrite /
      Agate / The Under door matched: 9 / 6 / 7); the door opens (clip 1)
      when the player comes within 30 units and closes (clip 2) past 40;
      walking through a door shows it open, arriving shows it close behind.
      Scripts drive doors by native 96 (open-held / close / lock / unlock).
- [x] **The field menu** (`field/FieldBag.lua`): M / Tab / pad START / the
      touch MENU button: POKeMON (the party: HP bars, a summary), ITEMS (the
      bag in its five pocket tabs, an item's description, USE / TOSS /
      CANCEL), P*DA (not ported); every label is the disc's text. USE on an
      HP item asks which POKeMON and restores the item's parameter (the
      first HP item: 20); saved with the field state. The party stays the
      placeholder: the new-game party is set by DOL code, and the one
      script gift (native 217) uses a gift table not decoded yet.
- [x] **Room ids 98 -> 102** (`RoomLinks.fillRuns`): runs of ids left
      between two matched ids take the rooms left between their archive
      ids, in order, when the counts agree and the hard checks pass:
      Pyrite's second guild room (21) and mart (22), The Under's two
      colosseum stages (63, 64: battle stages with no entry points).
      Offline: 152 of 170 warps land next to a way back (round 7: 148 of
      164); the rest are the same caves / story variants plus the two
      stages.
- [x] cacheVersion **7** (re-import: 43-47 s in the harness).

### Measured (desktop, LuaJIT, 1024x768)

| What | Result |
|---|---|
| import, harness / real app | 39-47 s / 50 s; 8,502 files, 194.9 MB (round 7: 8,016, 194.4); 243 props, 117 cameras |
| frame, field harness (JIT on) | Pyrite during its fly-over 2.4-2.9 ms (48 3D draws: 11 props), The Under's broadcast 3.1-3.2 ms (125 3D draws, 9 props) |
| field harness, JIT OFF (CPU: update + draw, smoothed) | Pyrite's arrival 0.05 + 0.98 ms (max 1.7), The Under's broadcast 0.10 + 2.00 ms (max 3.0) |
| props per frame | a closed door: one draw, no posing; a moving door: a 2-4 joint pose (pose time with every character on screen 0.04-0.3 ms) |
| real app (vsync) | 16.67 ms average, max 17.6-18.1 ms (Pyrite after its scene, The Under after the broadcast, the Pyrite fortune teller's room) |
| menu / bag | no measurable cost (drawn only while open) |

### Checked

- `tests/colosseum_round8_test.lua` (new, invented data, 59 checks): the
  prop split on a DAT stand-in (joint counts, which sets are props, the
  nearest prop), default names and speaker names in MsgTable (partner,
  speaker, a code value), the round-8 natives (bit 0x20, turns, approach,
  sight, walls, room change, gift, save, message values, item uses), the
  door state machine (approach, native 96's four states, unknown doors),
  the field menu (pockets, an HP item used, no effect when full, summary,
  close), runs of room ids filled in archive order, event cameras (file
  references, keys, start / update / hold).
- The other colosseum tests pass; the launcher / importer tests have the
  same failures as before this round (launcher_donate 14,
  launcher_settings_page 2, launcher_settings 3,
  rom_importer_reimport_loop 3).
- Field harness (`scratch_claude/colosseum/r8/fh`: steps_cut8 for the four
  scenes, steps_bag, steps_links OFFLINE) and the real app (`r8/app`,
  launcher -> import -> Play, field_steps_r8 by keys: the Phenac mart's
  first HP item, the menu's USE, Pyrite's scene, a Pyrite door through and back,
  The Under's broadcast).
- Found and fixed on the way: a room loaded by the debug room keys or a
  script armed its triggers at once (the player could land on a warp and
  leave again); a player hidden by a scene stayed hidden in the next room.

## Round 9 (2026-12-11) - the game's own menu art, fonts, the story party

- [x] **Menu art from the disc** (`UiAssets.lua` at import, cacheVersion 8;
      `field/GameUi.lua` + `field/FieldSkin.lua` at run time): the menu
      archives' type-0x12 textures (40 atlases from common, field_common,
      pocket_menu, pcbox_menu, world_map, topmenu) decoded into the cache
      with their pieces found at import; the game's five bitmap fonts
      (common_rel) as glyph atlases. The message box, YES / NO, the world
      map, notes, the field menu, the bag, item actions, the party, the
      summary, the mart (+ quantity), the heal and the PC placeholder now
      draw with the disc's pieces and fonts in a 640 x 480 space (the GC
      frame) centred in the view; the round-8 versions stay as the
      fallback (an older cache) and for side-by-side shots
      (`GameUi.DISABLE`). Touch rows follow the new layouts.
- [x] **Motion** (the port's reconstruction, FORMATS.md): the message
      window grows in (0.12 s), the field menu slides in from the right
      (0.16 s), the mart from the left, the hand cursor bobs, selection
      outlines pulse, the "next" triangle bobs, the quantity digits roll
      through the piece's holes. Menu sounds: not yet (audio).
- [x] **The story party** (`ColosseumParty.lua` at import,
      `field/FieldParty.lua`): the new game's two POKeMON read from the
      DOL's code (species, level, four moves), their names (the species
      table's name ids -> common text) and HP / stats from the species
      table's base stats (Gen 3 formula, IVs 15 / EVs 0: unverified). A new
      field state (and a saved round-7/8 placeholder party) gets them; the
      party, use-on and summary screens show names, levels, HP, stats.
- [ ] Gift table (native 217): still not found (not the starters' code
      shape). Trainer data: no fixed-stride trainer-POKeMON table in
      common_rel, the DOL or colbtl.bin by a moves-shape search (rows of 4
      move ids); next: the per-trainer data's real layout.
- [ ] Scenes: Phenac's mayor's room (M1_gym_1F) at milestones 1007-1009
      starts no scene from the room load (its main function, 6, runs; native
      123 unknown, 97 props not drawn): the scene's trigger is elsewhere
      (an entry / talk / the door). Pyrite's building / cave, The Under's
      hideouts, sight lines live: not reached this round.

### Measured (desktop, LuaJIT, 1024x768)

| What | Result |
|---|---|
| import, harness | 43-50 s (round 8: 39-47); +2.3 MB (40 UI atlases + 5 font atlases, lz4 RGBA), 8,549 files |
| UI at run time | 12-13 atlases loaded once every menu was opened (6.7 MB RGBA in GPU memory), 65-77 cached text batches; a text line = one SpriteBatch draw |
| field draw with menus up (JIT on) | 0.83-1.08 ms CPU (round 8 with port-drawn menus: 0.8-0.9) |

### Checked

- `tests/colosseum_round9_test.lua` (new, invented data, 30 checks):
  texture header / RGB5A3 decode / unknown formats, atlas pieces and
  colours, a made-up font block (found, glyph rows, ink offset, atlas
  coverage), UTF-8 code points and text cleaning, the starter code shape
  (and a three-move near miss), a made-up species table (row size, name
  ids, base stats), the stat formula, the party from the cache.
- The other colosseum tests pass; the launcher / importer tests have the
  same 4 failures as the baseline (launcher_donate 14, launcher_settings_page
  2, launcher_settings 3, rom_importer_reimport_loop 3).
- Field harness `r9/fh` steps_menus9: every menu old vs new (15 pairs) +
  frame strips (message grow + typing, field menu slide, hand bob); the real
  app `r9/app` (launcher -> import -> Play, field_steps_r8 by keys).

## Round 34 (2026-12-13) - event rooms (the train), the world map journey, the garage and the lab

- [x] **Event rooms** (`Ev34Import.lua`, `field/Event34.lua`; FORMATS "Event
      rooms"): the four `*_ev_*` archives (script + scene DAT, no REL) imported
      (cacheVersion 33): the script, each model set skinned with its clip,
      the scene's camera, the light sets' lengths. Native 95 to an event
      floor plays it over the current room: Sound / Modify / Pre / Main from
      its floor row, natives 114 / 115 / 117 (model sets), 190 / 191 / 193
      (lights: timing only), 70 / 59 / 60 (Wes rides the train's joint),
      42 / 46 (the camera), 95 out (Post first). Native 94 in the next room
      answers the event floor (the train's Pre picks its station by it).
- [x] **The map loader's references from code** (0x80114AE0): kind 0x10
      model set, 0x16 light set, 0x18 camera, 0x1A fog. Round 33's
      "0x800F9418 is the GPT1 parse" corrected: it is the object registry.
- [x] **The world map journey** (`field/World34.lua`, cacheVersion 34): from
      0x80025F84 - move_demo's sets, the path joint's 15 clips (sampled at
      import), the 20-row journey table (worldmap_menu_rel -> 0x80478DEC),
      row 10 + a counter, the rider by flag 0x3E5, the row's camera, 174
      frames. Only a place picked on the map plays it (a script's room
      change does not: the first try did, at the shutter).
- [x] **Box summaries and marks** (`field/Pc34.lua`): Summary on a boxed or
      held member opens the field summary for it; Mark toggles four marks
      (bit field). RECONSTRUCTED: the mark row's drawing.
- [x] **The damage picture on the target** (`battle/Wzx33.lua`, anchored):
      only the move target's damage motion takes it; a new move drops a stale
      one.
- [ ] Not done: GPT1 particle programs / type-4 commands (the particle
      system is sysdolphin's psinterpret / generator: not traced), the panel
      slide, the STEEL TEETH / L-DISK, the battle camera, trainer win / lose
      motions, Prev / Next glyph, coupons, 0xF139 evaluators.

### Played (real app, launcher -> Play, keys only, unseeded)

Chain: d33f_s09 -> d34b_s03 (the key: the ride 138 -> 141 -> 61, out at
the garage) -> d34d_s08 (the guards 21913, the corridor, box 26: MAINGATE
KEY; the hole) -> d34e_s06 (back into the train) -> d34f_s16 (the ride
140 -> 139 -> 61, B3, B2_1's lift, B1, houseA, the UFO home, the lift, the
world map to D1_out, the gate 2850, labo 1F) -> d34g_s02 (the shutter: 2700,
D1_out's scene, 2798) -> d34i_s08 (garage 1F, B1: MYRON 381 won, 1115, box
46) -> d34j_s13 (labo 1F's barrier 510 -> 2722, the lift to B1, COLE 383
won, Shadow AIPOM snagged, B3).

| Step | Result |
|---|---|
| the ride to the garage (subway ev_1, garage ev_2) | `d34b_ev_M4_subway_B3_ev_1_f0090.png`, `d34b_ev_D1_garage_B2_2_ev_2_f0150.png`, `d34b_003_nil.png` |
| the hole | `d34d_s08_msg_22080.png` |
| COLE (383) won, Shadow AIPOM snagged | `d34j_b383_1_gotcha.png` |
| lab B3 | `d34j_013_nil.png` |
| the journey (field harness, M2_out -> the map) | `travel34_08.png`, `travel34_16.png` |
| the ride (field harness) | `ev34_05_M4_subway_B3_ev_1_0063.png`, `ev34_30_D1_garage_B2_2_ev_2_0135.png` |

BATTLES: 2 fought, 2 won, unseeded (MYRON 381; COLE 383 with the AIPOM
snag). AIDS: checkpoint reloads between runs (d33f_s09, d34b_s03, d34d_s08,
d34e_s06, d34f_s16, d34g_s02, d34h_s03, d34i_s08), driver via points (the
platform corridor, B1's battle box), two runs stopped by hand (the wrong
train plane, the journey firing on a script's room change); no teleport,
no story-point setting, no editing; no healing used (ESPEON fainted in 383
and stays so).

### Measured

| What | Result |
|---|---|
| import (real launcher, desktop) | 58.1 s (cacheVersion 33), 67.3 s (34): 4 event rooms, 20 journey rows |
| event room frames (real app; CPU skinning of the 150-180-joint palettes) | 16.6-17.7 ms (vsync), worst 77.8 ms (the load) |
| event room (field harness, uncapped) | 3.2 ms a frame |
| the journey (field harness, uncapped) | 3.8-4.0 ms a frame |

- Tests: `tests/colosseum_round34_test.lua` (26 checks, invented data). The
  52-file list: the same 4 failures as round 33 (launcher_donate,
  launcher_settings_page, launcher_settings, rom_importer_reimport_loop).

## Round 33 (2026-12-13) - down to the train, the PC's POKeMON storage, move effects

- [x] **Down the stairs** (real app): LONIA (339) won and Shadow PILOSWINE
      snagged, NELIS (342) won and Shadow SNEASEL snagged (both into the
      PC: the party was full), the floor, B3, box 45 (SUBWAY KEY, 508), the
      key turned in the train (21978).
- [ ] **The train ride**: fn 6 runs native 95 to room 138
      (`M4_subway_B3_ev_1`), an event room with no collision whose script
      is not imported - the port does not change rooms; the run stops
      there. The garage, the L-DISK, the gate, the shutter and the lab are
      not reached.
- [x] **The step order from code** (`field/Move33.lua`, 0x8018E9B4):
      characters, then walls, then the floor (the port pushed walls first,
      so a character could push Wes through a wall).
- [x] **Round 32's "drop from the 210 landing"** explained: not a missing
      rail - the driver's planner is level-blind and walked Wes round the
      stairs to the same x / z on another level (reproduced: 90 -> 150 after
      LONIA's battle, `ylog` trace in the scratch notes). Beaten trainers
      stand in the landings' mouths (setup fn 2 / their talk's 59): the way
      past LONIA is a one-unit gap (via points).
- [x] **Native 180 from code**: +0x04 of the transition record (the room;
      Post's target while leaving).
- [x] **The PC's POKeMON storage** (`field/Pc33.lua`, `field/Pc33Draw.lua`;
      FORMATS): 3 boxes x 30 (0x801347E0 / E8), windows 0x8F / 0x93 / 0x9B
      / 0x9C / 0xA0 / 0xA3 / 0xA7, lines 7028..7061 / 13001; Move / Shift /
      Withdraw / Deposit / Release with the game's refusals (party full,
      last POKeMON, Shadow); the boxes saved beside the field state.
- [x] **Box32 migrated**: its list goes into the first free slots. Round
      32's side file was never written in the real app (Field22 gives the
      shop an instance `save` that bypassed it): PILOSWINE was lost once
      this round (replayed from a checkpoint); the storage also rides on
      that instance save.
- [x] **Move effects** (`Wzx33Import.lua`, `battle/Wzx33.lua`): the move ->
      sequence table from code (356 rows), 13 moves' banks' texture groups
      imported (cacheVersion 32); in battle each group plays as an additive
      flip-book (RECONSTRUCTED: the generator programs and type-4 commands
      are not read). Shown in a played battle.
- [ ] Not done: event rooms, the particle programs, box summaries / marks,
      the Prev / Next glyph, battle camera, coupons, 0xF139 evaluators.

### Played (real app, launcher -> Play, keys only, unseeded)

Chain: d32j_s06 -> d33a_s30 (back down: map, lift, UFO, houseA, B1, the
stairs to the 90 corridor) -> d33c_s12 (339 won, PILOSWINE in the PC) ->
d33e_s28 (the floor, 342 won, SNEASEL, B3; NELIS's 216 healed the party)
-> d33f_s09 (box 45, the key in the train; the ride does not start).

| Step | Result |
|---|---|
| LONIA (339) won, PILOSWINE snagged | `d33c_b339_1_gotcha.png` |
| NELIS (342) won, SNEASEL snagged | `d33e_b342_1_gotcha.png` |
| the SUBWAY KEY turned | `d33f_s08_msg_21978.png` |
| move effects in a played battle (342, replayed) | `d33g_b342_1_fx5_m75.png`, `d33g_b342_1_fx1_m44.png` |
| the storage (field harness, the d33e_s28 boxes) | `pc33_01_box.png`, `pc33_02_menu.png`, `pc33_05_pick.png`, `pc33_08_release.png` |

BATTLES: 4 fought, 4 won, unseeded: 339 twice (d33a - its snag lost to
the save bug - and d33c), 342 twice (d33e, and d33g replayed from a
checkpoint for the effect pictures).
AIDS: checkpoint reloads (d33a_s30 to redo 339 after the lost snag,
d33c_s12 x3 for the route past LONIA, d33e_s27 for the effect replay,
2 diagnosis probes p33c / p33d), driver via points (the LONIA gap, the
stair cycle); no teleport, no story-point setting, no editing; healing
only by the game (the whiteout's heal carried in, NELIS's 216).

### Measured

| What | Result |
|---|---|
| import (real launcher, desktop) | 63.2 s, cacheVersion 32: 355 move rows, 21 banks, 230 images |
| storage screen (field harness) | 0.42 ms a frame to draw |
| move effects in battle | 0.06-0.8 ms a frame |

- Tests: `tests/colosseum_round33_test.lua` (39 checks, invented data). The
  51-file list: the same 4 failures as round 32 (launcher_donate,
  launcher_settings_page, launcher_settings, rom_importer_reimport_loop).

## Round 32 (2026-12-13) - B1's door, native 195, POKe BALLs, two snags, a .wzx player

- [x] **B1's press plane 5** (fn 8: 21888 + YES -> door 62, 1101): round
      31's silence was not reproduced - the plane's box, the press-A order
      (field/Press23) and fn 8 answer A from round 31's exact spot in the
      field harness, and in two real-app runs (from `d31g_s06` replaying
      round 31's steps 7-9, and from `d31g_s08`); 1101 set in play. The
      driver now re-approaches and presses again when A gets no answer
      (capped at 3, counted; not needed in the kept runs).
- [x] **Native 195** (`field/Arrive32.lua`, from 0x8011392C: the transition
      record's +0x0C, the arrival entry): B2_1's first-visit scene walks Wes
      in on the side he came from; before, it always chose the west top,
      which has no way down. B1's t1 -> B2_1's east top -> the stairs.
- [x] **POKe BALLs**: native 25's callers show mart 1 (the Outskirt Stand)
      is the only mart list with balls; the run went up (UFO home from
      houseA's station: plane 13 fn 27; the lift; the world map), bought 4
      GREAT BALLs + 10 POKe BALLs (the clerk's fn 8 calls fn 16 -> native
      25 after its line), healed in Pyrite, came back down.
- [x] **Snags past six kept** (`field/Box32.lua`): Battle19 put a 7th snag in
      `st.box19`, which the field save never wrote - PILOSWINE (snagged in
      play) was gone after a reload. Now in a side file next to the field
      state (not the game's PC storage).
- [x] **A .wzx player** (`WzxFormat.lua`, `Wzx32Import.lua`, `field/Wzx32.lua`;
      FORMATS ".wzx"): the sequence table (0x803727C8: id -> archive),
      the file / record headers and the type-2 scene bodies from code; the
      type-2 scenes become cached skinned models with their clips at import
      (cacheVersion 31); the evolution scene plays wzx_evolution_start
      during its run, _end after, _cancel_a when stopped. RECONSTRUCTED:
      visibility = first..last key time, clip 1, the POKeMON's origin.
- [ ] **Battle moves**: the five move families imported (psyche, psycho,
      nenriki, hinoko, denkishock) have no type-2 records - their effects
      are particles (type 3) and commands (type 4): not ported.
- [ ] **The name entry in play**: no member's heart gauge is open (STANTLER
      was snagged this round); still harness-only (round 31).
- [ ] Not done: B2_1 below the 90 landing, B3, the train, the garage, the
      L-DISK, the lab; the Prev / Next glyph, battle camera, PC storage /
      coupons, the 0xF139 evaluators.

### Played (real app, launcher -> Play, keys only, unseeded)

Chain: d31g_s08 -> d32a_s01 (1101) -> d32b_s08 (up: UFO, lift, map to
the Outskirt Stand) -> d32c_s20 (balls, Pyrite heal, back down, B2_1's
east top) -> d32f_s22 (333) -> p32i_s12 (336, the west column at 120) ->
d32j_s06 (339 lost: whiteout, healed, in the Outskirt Stand).

| Step | Result |
|---|---|
| B1 plane 5 answers A: 21888, YES -> door 62, 1101 | `d32a_s01_msg_21888.png` |
| the Outskirt Stand: GREAT BALL x4, POKe BALL x10 | `d32c_009_buy_qty.png` |
| FRENA (333) won; Shadow GLIGAR not snagged (5 tries over checkpoint reloads: 3 knocked out, 2 with throws that failed) | `d32d_b333_1_snag_throw.png` |
| LIAKS (336) won; Shadow STANTLER snagged (GREAT BALLs) | `p32i_b336_1_gotcha.png` |
| LONIA (339) won once with Shadow PILOSWINE snagged (lost on reload: Box32 fixed it), then lost in the kept run (whiteout) | `d32g_b339_1_gotcha.png`, `d32j_b339_1_lost_line.png` |
| the evolution scene's .wzx effects (field harness: BAYLEEF -> MEGANIUM, and a cancel) | `wzx32_evo_run090.png`, `wzx32_evo_run240.png`, `wzx32_evo_end.png` |

BATTLES: 8 fought (333 x5, 336 x1, 339 x2), 7 won, 1 lost, unseeded. AIDS: checkpoint reloads (13 runs
incl. 6 diagnosis / probe runs: p32a-p32i), the driver's via points on
B2_1's stairs (its planner cannot cross levels), the player's snag
tuning between attempts; no teleport, no story-point setting, no editing;
healing only by the game (Pyrite's machine, the whiteout). A heal trip
back up the stairs failed (Wes dropped from the 210 landing to 150).

### Measured

| What | Result |
|---|---|
| import (real launcher, desktop) | 61.5 s, cacheVersion 31: 16 sequences, 9 type-2 records, 6 models (evolution only) |
| .wzx overlay in the evolution scene | 0.1-0.25 ms a frame (draw), field frames 16.6-16.7 ms (vsync) |

- Tests: `tests/colosseum_round32_test.lua` (18 checks, invented data). The
  50-file list: the same 4 failures as round 31 (launcher_donate,
  launcher_settings_page, launcher_settings, rom_importer_reimport_loop).

## Round 31 (2026-12-13) - The Under's disks, the name entry, the evolution cries

- [x] **Where the R- / L-DISKs come from** (the room scripts; round 30's
      search missed them): the R-DISK is SILVA's gift (M4_out fn 22) at the
      end of the labo chain - the junk shop's POWERUP PART (M4_junk_B1 fn 5,
      2803) -> the labo guard (M4_out row 6 fn 11: 1086, door 49) -> NETT
      (M4_labo_B1 fn 8: 1087 / 1088) -> labo B1's exit region (fn 9: 1089)
      -> back in M4_out from the labo (fn 18: 1090) -> SILVA's capture (fn
      19 region: 2701) -> his cell (fn 22 region: 1094). houseA's door (50)
      needs 1094. The L-DISK is the old man's (fn 15) for the STEEL TEETH
      (531, box 40 in M4_bottom_1F, needs 3533 from the garage B2_1). No
      port change was needed: every native in the chain already ran.
      Played in the real app (below).
- [x] **The junk shop's platform**: it is reached through the hotel (B1 on
      the ground -> 1F -> out on the y 25 platform); the labo's platform by
      the west ramp.
- [x] **The name entry** (`field/Name31.lua`, from code: 0x80029660,
      native 23 0x80028FBC, the keyboard 0x800281F4, window 0x6E's input
      0x80027D58 / 0x80027AA4 / 0x80027960 and its elements' callbacks;
      FORMATS "The name entry"): YES to the purification's nickname line
      opens the game's keyboard screen (windows 0x6F / 0x6E, menu_014 /
      menu_009 art, the page rows, the 10-letter name box, the cursors'
      pulse, the gender mark), "Is M OK?" with YES / NO, the member renamed.
      Shown in the field harness (not met in play: no purifiable member).
- [x] **The evolution cries** (`field/Evo31.lua`, from 0x80260910): the
      old cry after the first line, 0x3D3 once it ended, the new cry before
      the closing line (the old one when stopped).
- [ ] **The evolution scene's own effects**: found (scene 0x386, the table's
      five ids = the `wzx_evolution_*` move-animation sequences), not
      ported - the port has no .wzx player.
- [x] **The planner** (scratch driver): a third pass on a 1.25-unit grid
      with the game's NPC test (sum of radii, 0x8010FAF4).
- [ ] Not done: the rest of The Under (see PLAN), the L-DISK in play,
      Shedinja, item / trade evolutions, the Prev / Next glyph, the battle
      camera, PC storage / coupons, the 0xF139 evaluators.

### Played (real app, launcher -> Play, keys only, unseeded)

Chain: d30w_s08 (subway B1) -> d31b_s11 (POWERUP PART) -> d31c_s25 (labo
chain, SILVA, R-DISK) -> d31g_s08 (UFO with the R-DISK, houseA, VENUS
beaten, back in B1).

| Step | Result |
|---|---|
| hotel B1 -> 1F -> the junk shop, PERR (546, 2803) | `d31b_s09_msg_22137.png` |
| the labo guard (1086), NETT (1087 / 1088), labo B1's region (1089) | `d31c_s15_msg_22143.png`, `d31c_s19_msg_22084.png`, `d31c_s20_msg_21899.png` |
| back from the labo (1090), SILVA's capture (2701), his cell: R-DISK (1094) | `d31c_s24_msg_21975.png`, `d31c_s25_msg_22066.png` |
| the guards by the lift: battles 324 + 327 won (1091 / 1092) | `d31d_b324_1_won_line.png`, `d31d_b327_2_won_line.png` |
| the R-DISK in the UFO, houseA's door | `d31g_s03_msg_23652.png`, `d31g_s06_msg_22127.png` |
| VENUS (battle 328: Shadow SUICUNE + four Lv44-45) won in 17 turns, 1098 | `d31g_b328_1_won_line.png` |
| subway B1's press plane 5 (1101): no answer to A | route stops (`d31g_009_nil.png`) |
| the name entry (field harness, a party-like member) | `n31_open.png`, `n31_typed.png`, `n31_lower.png`, `n31_ask.png`, `n31_after.png` |

BATTLES: 7 fought, 5 won, 2 lost, unseeded (324 / 327 twice - one pair in
a run whose route then failed; 328 lost once with three members fainted
after 324 / 327 (no heal on the way: whiteout), once more in a run stopped
by hand, then won from a full-HP checkpoint without the optional guards).
SUICUNE was knocked out, not snagged (no POKe BALL in the bag). AIDS:
checkpoint reloads between runs (8 runs, 2 diagnosis probes); driver via
points only as the trigger regions' own spots (fn 9 / 19 / 22's regions);
no teleport, no story-point setting, no editing; healing only by the game
(the whiteouts).

### Measured

| What | Result |
|---|---|
| import | none (cacheVersion 30) |
| frame time field (desktop, JIT, vsync) | 16.6-16.9 ms, update 0.1-0.3 ms, draw 0.9-2.2 ms |
| the name entry screen (harness) | 60 fps; the backdrop model is the summary picture's render |

- Tests: `tests/colosseum_round31_test.lua` (41 checks, invented data). The
  49-file list: the same 4 failures as round 30 (launcher_donate,
  launcher_settings_page, launcher_settings, rom_importer_reimport_loop).

## Round 30 (2026-12-13) - the lab on the map (native 111), evolution, the way into The Under

- [x] **Who sets 3535**: M3_houseC_1F's main loop, once its script global 1
      (set at the end of grandpa's talk after 2678) is 1 AND native 111
      answers 1. 111 (0x801CB2B8) is "the player is steering" - the pad
      record with id 1 (the one every reader passes) has its D-pad bits set
      or its main stick beyond +-2; round 29 read it as the second
      controller. The two common_rel "rows" were not setters: the flag
      table's +0x06 is a chain to the next flag (row 2499 -> 3535) and the
      other is a running id in the trainer POKeMON table. `field/Move30.lua`
      ports 111; played: the follow-up lines, 3535 + 2499, the lab's place
      on the map, the lab's front (D1_out).
- [x] **The way in** (found from the scripts, played): the main gate (door
      83) opens with the MAINGATE KEY (509) from the garage, the garage is
      reached by The Under's train; The Under's lift (M2_building_1F t13) sits
      behind door 180, opened by item 501 at plane 10 (fn 13 -> fn 11:
      1079); 501 is REATH's (M2_police_1F row 7, fn 17), in the cell opened
      by the JAIL KEY (500) at plane 7. **Why the lift was "unreachable" in
      round 29**: that key was never taken; with the gate open, the only
      way past KAI (row 3, 143,-4, the game's radius sum 8 - 0x8010FAF4)
      is a one-unit gap the driver's planner did not find (via points now).
- [x] **The UFO** (M4_out): an item used on a spot now reaches the script
      function as its first parameter (0x8000D710 -> 0x8012BAD0 (fn, item);
      one line in `FieldBag.lua`): the device's function compares it with
      the five disk items; the F-DISK sends the UFO forward (played).
- [x] **Evolution** (`field/Evo30.lua`, `Round30Import.lua`, from code:
      0x80128A64 / 0x801286C8 / 0x8012805C / 0x80128524 / 0x80260910 /
      0x8020B058): after a won battle whose kind has byte +0x08 set, members
      that gained a level (not Shadow) are checked; the scene's lines,
      sounds, timing and B window are the game's (the look is the port's:
      FORMATS). After a purification (0x8025E9BC) the check runs between
      the level lines and the ribbon line (`Relic29.lua`). Played: BAYLEEF
      Lv35 -> MEGANIUM after battle 107 (HP 29/92 -> 40/103).
- [x] **The forget-a-move menu after an evolution** (0x802600E4: the
      game's lines and YES / NO steps, a plain move list) - tested with
      invented data; not met in play (MEGANIUM learns nothing at 35).
- [x] **Marts**: round 29's count loop played - 3 HYPER POTIONs bought at
      Pyrite (4,805 -> 1,205).
- [ ] Not done: The Under past subway B1 (see PLAN), the garage, the lab's
      floors; the name entry after a purification; the scene's own models /
      cries; Shedinja; item / trade evolutions; the Prev / Next glyph, the
      battle camera, PC storage / coupons, the 0xF139 evaluators.

### Played (real app, launcher -> Play, keys only, unseeded)

Chain: d29j_s05 -> d30a_s05 (D1_out, 3535) -> d30c_s05 (mart, police) ->
d30d_s10 (cell, 501, battle 109) -> d30f_s11 (1079, the lift's gate) ->
d30e2_s18 (MEGANIUM, five rematches) -> d30u_s06 (lift, UFO, the houseA
scene) -> d30w_s08 (subway B1).

| Step | Result |
|---|---|
| grandpa, then Wes walks: 20954.., 3535 + 2499 | `d30a_s02_msg_20954.png`, `d30a_005_nil.png` (D1_out) |
| Pyrite mart: 3 HYPER POTIONs | `d30c_003_buy_qty.png` |
| police: JAIL KEY at the cell, REATH's key (501) | `d30d_s07_msg_23301.png` |
| building: battle 109 (PIKE), the key at plane 10 (1079), the gate open | `d30f_011_nil.png` |
| rematches 107, 111, 113, 117, 115 (heals at the machine); BAYLEEF -> MEGANIUM | `d30e2_evo_msg_17409.png`, `d30e2_evo_run_154.png`, `d30e2_evo_msg_17408.png` |
| the lift to The Under, the UFO forward, enter_1F, houseA's scene | `d30u_002_nil.png`, `d30k_015_nil.png`, `d30u_s06_msg_21904.png` |
| subway B1: the way down is from houseA's side | route stops (`d30w`) |

BATTLES: 8 fought, 8 won, unseeded (107 three times: two of them in runs
whose saves were dropped by checkpoint reloads). AIDS: checkpoint loads
between runs (20 runs, 4 of them diagnosis probes); driver via points (the KAI gap, the press side of plane
10); the driver switched BAYLEEF in on turn 1 (TRAIN30, a player's choice,
for EXP); no teleport, no story-point setting, no editing; healing only at
the building's machine and houseA's scene.

### Measured

| What | Result |
|---|---|
| import in the real launcher (cacheVersion 30) | 56.6 s |
| species / evolution entries / battle kinds | 413 / 184 / 19 |
| frame time field (desktop, JIT, vsync) | 16.6-16.7 ms, update 0.1-0.5 ms, draw 0.8-1.8 ms |
| evolution scene | first frame 189.6 ms (two .pkx models loaded), then 60 fps |

- Tests: `tests/colosseum_round30_test.lua` (40 checks, invented data). The
  48-file list: the same 4 failures as round 29 (launcher_donate,
  launcher_settings_page, launcher_settings, rom_importer_reimport_loop).

## Round 29 (2026-12-13) - Dakim beaten, the Relic Stone's purification, the e-mail picture viewer

- [x] **Dakim beaten in the real app** (battle 213, 8 turns, unseeded):
      2678 set. The party was made stronger first by the game's own
      repeatable / missed fights, found from the scripts (a scan of every
      room's native 102 / 152 calls with their flag conditions): Pyrite's
      street trainers who battle when asked (flags 2862-2867 clear), CAIL
      (2860, !3554 -> 99), HADER (526), DOKEN on the roof (1043, !3565 ->
      152(133)), and seven Pyrite cave trainers never met in round 25.
      Findings on the way: the Pyrite Colosseum's later challenges use
      battles 173-188 (Lv 50-55: not a grind before Mt. Battle); Phenac
      Stadium waits on value 2464, which only CAIL's first battle sets (no
      longer reachable on this save); every Pyrite / cave trainer has a
      rematch row gated on 2678; Agate's 193 is closed once 2580 is set; the
      Under's lift plane (M2_building_1F t13) was not reachable by walking.
- [x] **The Relic Stone** (`field/Relic29.lua`, from code: natives 242 / 194,
      the purification 0x8025E9BC): 242 counts Shadow members whose counter
      / 100 is 0; 194 (0, 0) shows 15119, the party page picks a ready
      member, then the purification's effects and lines (the `_rl` archive's
      text, imported by `Round29Import`). Played: MAKUHITA and BAYLEEF
      purified (BAYLEEF +4 levels from its stored EXP).
- [x] **The e-mail picture viewer** (`field/Mail29.lua`, `Mail29Import.lua`):
      +0x18 is an archive id (`mailNNN.fsys`); A in window 0x74 opens window
      0x77 with the picture when there is one and otherwise leaves the mail
      open (round 28 closed it).
- [x] **Goal 2 answered from data**: Dakim's first trainer row (211, battle
      213) has no items (+0x14 all 0); rows 212 / 213 carry item 21, 214 /
      215 items 78 / 19. Round 27 named row 212 for this battle. The item
      rolls of round 28 were real: an empty bag (the roll is logged now:
      `FOE ITEM ROLL ... bag  -> none`). No foe item can appear in battle 213.
- [x] **Native 169 holds while a talk runs** (`field/Sight29.lua`): three cave
      trainers were fought twice in run d29b (the behaviour loop saw Wes while
      the talk's battle was ending, before its flag was set).
- [ ] Not done: the evolution after a purification (BAYLEEF Lv34 stays),
      the relic scene's model, the forget-a-move menu, the name entry; the
      Prev / Next glyph (row 296 is what the element names: FORMATS); the
      battle camera; PC storage / coupons; the 0xF139 evaluators.

### Played (real app, launcher -> Play, keys only, unseeded)

Chain: d28b_s00w -> d29a_s14 -> d29b_s38 -> d29c_s03 -> d29d_s06 ->
d29e_s03 -> d29g_s09 (2678) -> d29i_s03 (VANDER, D2_pc_1F) -> d29j_s05
(houseC, after grandpa).

| Step | Result |
|---|---|
| Pyrite street: 53, 56, 83, 59, 65, 71, 77, 89, 526, CAIL 99 (heals at the building's machine) | 10 won (`d29a_b99_10_won_line.png`) |
| the roof: DOKEN 133; the cave: 135, 144, 146, 148, 150 (135 / 148 / 150 twice: the sight bug) | 9 won |
| Pyrite mart: REVIVE | `d29b_037_buy_qty.png` |
| Agate: the Relic Forest, the stone: MAKUHITA, then BAYLEEF purified | `d29e_003_relic_line04_15115.png`, `d29g_001_relic_line07_17614.png` |
| Mt. Battle: straight to Dakim, won in 8 turns | `d29g_b213_1_intro.png`, `d29g_b213_1_won_line.png` |
| after Dakim: treasure box 47 (needs 2678: key item 503), VANDER freed (row 10 fn 16: native 120 (503) -> 1073 -> F15 -> D2_pc_1F) | `d29i_002_box_opening.png`, `d29i_s03_msg_21570.png` |
| nurse, Agate, grandpa (row 1 fn 8 with 2678: lines + a YES / NO) | `d29j_s05_msg_20950.png` |
| 3535 (the lab on the map) NOT set: no room or common script sets it outside houseC F4's branch behind native 111 (pad 2's input - a debug path); two common_rel data rows name it (0xE03A0, 0x118468) | route stops at d29j step 6 |

BATTLES: 20 fought, 20 won (17 different), unseeded. AIDS: checkpoint loads
between runs (7); the driver stopped by hand twice (own PIDs: run d29e, to
purify the second member; run d29h, walled in); three battles fought twice because of the port's
sight bug (extra EXP and money - counted, fixed after); no teleport, no
story-point setting, no editing; healing only at the game's machines /
nurse. Lost runs: d29c (the Under's lift), d29d (the warp to the Relic
Forest from the tree platform - the driver's 2D arrival check), d29h (the
way down from Dakim is walled until VANDER is freed; stopped by hand, own
PID).

### Measured

| What | Result |
|---|---|
| import in the real launcher (cacheVersion 29) | 55.0 s |
| pictures / purified flags / relic lines | 3 / 96 / 7 |
| frame time field (desktop, JIT) | 16.7-17.1 ms (vsync), update 0.15-0.8 ms, draw 0.9 ms |

- Tests: `tests/colosseum_round29_test.lua` (42 checks, invented data). The
  47-file list: the same 4 failures as round 28.

## Round 28 (2026-12-13) - the e-mail page in the game's windows, the arrival notice, Mt. Battle's zone 1

- [x] **The P*DA's e-mail page from the disc** (`field/Mail28.lua`): windows
      0x73 (list), 0x74 (one mail), 0x75 (Sort), 0x76 (Alert Tone) drawn
      from their element rows; which text goes in which column, the
      read / unread envelopes (a READ bit, round 27 had it backwards), the
      attachment marks, ten rows a page and "page / pages", the sort orders
      (0x8004BFB0: newest, as received, by sender, by subject), L / R to
      the neighbouring mail - all from the code (FORMATS).
- [x] **The arrival notice** (0x801D2404): MENU_044 at 21, 37 blinking 30 of
      every 60 frames for 600 frames, the chosen tone (Mail28Import:
      cacheVersion 28, the tone rows found by the getter's shape), the pad's
      rumble for 180 frames; the field menu ends it.
- [x] **Automatic mails** (0x801D29D8 / 0x801D2764) ported as the frame task
      they are: chance +0x06 / 64000, the comparison of the last read mail's
      chain value, the kind. Every USA row has chance 0 - no mail comes by
      itself on this disc (found, not guessed: the only caller passing -1
      is unreachable).
- [x] **Mt. Battle zone 1 won** in the real app (trainers 204-212), with the
      nurse's heals (D2_pc_1F row 3, native 83) between battles.
- [ ] **Dakim lost twice** (battle 213: Shadow ENTEI Lv40, METANG, MARSHTOMP,
      GOLEM, CAMERUPT Lv36-38) - the party (ESPEON 35, UMBREON 39-40, two
      Lv30 Shadow POKeMON, PLUSLE 14) is too weak; no further trainers to
      level on (the zone's progress is kept). 2678 / grandpa / the lab not
      reached.
- [ ] Not done: a foe item in play (Dakim's AI rolled the item action 7 + 28
      times; the item judgement declined every time - no line, no shot);
      the 0xF139 evaluators (their table found: FORMATS); the battle camera;
      PC storage, coupons; the e-mail picture viewer.

### Played (real app, launcher -> Play, keys only, unseeded)

Chain: round 27's d27b_s04 (D2_valley_1, healed) -> run d28a (kept as
d28a_s00w after the whiteout) -> run d28b (kept as d28b_s00w).

| Step | Result |
|---|---|
| battles 204-207 won, then unfit (HP sum 0.27): back down, nurse | `d28a_b204_1_won_line.png` .. `d28a_b207_4_won_line.png` |
| nurse heal between battles (the zone's progress stays: 208 came next, not 204) | `d28a_a03_healed.png` |
| battles 208-212 won (four more nurse trips) | `d28a_b208_5_won_line.png` |
| Dakim (213) lost after 14 turns: whiteout, money halved | `d28a_b213_10_intro.png`, `d28a_b213_10_lost_line.png` |
| P*DA -> e-mail: list, mail 0, Sort, Alert Tone (game windows) | `d28b_001_mail28_list.png`, `..._view_0.png`, `..._sort.png`, `..._tone.png` |
| Agate mart: HYPER POTION x2 with the prize money | `d28b_005_buy_qty.png` |
| back to Mt. Battle, healed, straight to Dakim (progress kept after the whiteout too): lost after 10 turns | `d28b_a01_healed.png`, `d28b_b213_1_intro.png`, `d28b_b213_1_lost_line.png` |

BATTLES: 204-212 won, 213 lost twice - unseeded. AIDS: 2 checkpoint loads
(d27b_s04, d28a_s00w); the driver stopped by hand twice (after each lost
Dakim battle, own PID); no teleport, no story-point setting, healing only at
the game's nurse. The view shot of mail 0 still shows the small picture
mark (drawn for every mail then; fixed after the run: it needs an
attachment - harness shot `p28_view_0.png` shows a mail that has one).

### Measured

| What | Result |
|---|---|
| import in the real launcher (cacheVersion 28) | 59.7 s |
| tone rows | 10 (getter found at its USA address) |
| frame time field (desktop, JIT) | 16.66 ms (vsync), update 0.22 ms, draw 1.31 ms (D2_pc_1F) |
| battle | 3D 1.06 ms, pose 0.39 ms |

- Tests: `tests/colosseum_round28_test.lua` (38 checks, invented data: the
  tone getter's words, the seven comparisons, the automatic rule, the
  orders and pages, the notice's blink / length / one-at-a-time, the chain
  value, the frame task). The 46-file list: the same 4 failures as round 27
  (`launcher_donate`, `launcher_settings`, `launcher_settings_page`,
  `rom_importer_reimport_loop`).

## Round 27 (2026-12-13) - e-mails, the world map's unlock rule, the gift moveset from code, Mt. Battle

- [x] **Native 173 and the P*DA's e-mail** (`Mail27Import.lua`, `field/Mail27.lua`,
      cacheVersion 27): the e-mail table is its own REL (common.fsys `mail`);
      native 173 adds a mail to the received list (0x801D2080, unread), the
      P*DA's e-mail entry lists the received mails and shows one on A, and
      READING sets the row's +0x20 flag (0x801D228C). This was the story's
      missing key: Agate's grandparents' house waits on flag 3531 (mail 0
      read) before it sets 1070, Mt. Battle's map flag.
- [x] **The world map's unlock rule FROM CODE** (0x80025730, world_map.fsys
      `worldmap_menu_rel`): a place is listed when its row's flag is 0 or
      set; the cursor starts on the current floor; floor 0x66 -> 0x7B once
      flag 0x45D is set; the current floor (or 0x0F / 0x7A) is no journey.
      Rounds 6-26 listed every `_out` room, which let round 26 reach the
      lab's front (D1_out needs flag 3535, set by Agate's grandpa only after
      Mt. Battle's 2678) out of the story's order.
- [x] **A new POKeMON's moves from the game's constructor** (`field/Gift27.lua`,
      0x801240C4 -> 0x8012361C / 0x801237B8): levels 1..level in order, the
      first 20 level-up rows, known moves skipped, 0x163 = a free slot, four
      full slots shift (slot 0 out). It replaces Gift26's Gen 3 rule; the
      difference is the level order and the 20-row cap.
- [x] **Save repair** (RECONSTRUCTED): a save made before this round has no
      received list; a mail whose sending call is followed at once by a flag
      set (n173(k); n78(f)) counts as received when the flag is set (mail 0
      on the round-26 checkpoint).
- [ ] Not done: the automatic mails (0x801D2764's conditions), the arrival
      notice (sound / picture), the mail's common-script function (+0x24),
      the map model and its cursor neighbours (the map stays a list); the
      0xF139 per-category evaluators (only the call map of 0x8023A308 read);
      a foe switch / item in a played battle (none happened: Mt. Battle's
      trainers 204-208 carry no items - item rolls 29, no item to judge);
      the battle camera (the `_bf` RELs name only stage files - no camera
      data; the code is not read); PC storage, coupons, .wzx, motions.

### Played (real app, launcher -> Play, keys only, unseeded)

Chain: round 26's d26d_s37 (the lab's front) -> d27a_s10 -> d27b_s04 ->
(d27c lost; the post-whiteout save kept as d27c_s00w).

| Step | Result |
|---|---|
| world map from the lab's front: only S1, D4_out, M1, M2, M3 listed (the rule) | run d27a |
| Agate PC: the nurse heals the fainted party | `d27a_s03_msg_15102.png` |
| P*DA -> e-mail -> mail 0 (Duking: MT. BATTLE) read: flag 3531 set | `d27a_004_mail_list.png`, `d27a_004_mail_0.png` |
| grandparents' house F14 (1070, 2875); world map now lists D2_out | run d27a |
| Mt. Battle: D2_out arrival (F9, 1071), D2_pc_1F, D2_valley_1 | `d27a_010_settle.png` |
| zone 1 trainers: battles 204, 205, 206, 207 won; 208 LOST (whiteout to the Outskirt Stand, money halved to 1377) | `d27c_b207_4_won_line.png`, `d27c_b208_5_lost_line.png` |

BATTLES: 204, 205, 206, 207 won, 208 lost - unseeded. AIDS: 3 checkpoint
loads between runs; one save repair (mail 0, see above); no teleport, no
retry. The driver was stopped by hand after the whiteout (its waypoint list
went on in the wrong room - fixed in the scratch driver). The valley's
progress counter (G165) resets when Wes leaves, so the nine trainers and
Dakim (213 / 544 -> 2678) must be beaten in one go; the party (Lv 13-38)
ran out of healing items after four.

### Measured

| What | Result |
|---|---|
| import in the real launcher (cacheVersion 27) | 55.2 s |
| mails / map places / map neighbour rows | 32 / 9 / 66 |
| Mail27Import.build | < 1 ms |
| frame time field (desktop, JIT) | 16.6 ms (vsync), update 0.10 ms, draw 0.78 ms (D2_out) |

- Tests: `tests/colosseum_round27_test.lua` (21 checks, invented data: rows,
  native 173, reading, the map rule, the special floor, no-journey, the save
  repair's pairing on an invented script, the constructor's moves). The
  45-file list: the same 4 failures as round 26 (`launcher_donate`,
  `launcher_settings`, `launcher_settings_page`, `rom_importer_reimport_loop`).

## Round 26 (2026-12-13) - the item lookup from code, native 170, Agate Village, on to the lab

- [x] **The game's item lookup** (`Items26Import.lua`, `field/Items26.lua`,
      cacheVersion 26): start.dol's item getter (found by its code shape)
      sends an item NUMBER through a u16 array to a ROW; numbers 500..547
      are rows 349..396 FROM CODE (rounds 24 / 25 reconstructed + 150 /
      + 151 - the same rows). Each row's hold effect (+0x0B) and effect row
      (+0x04, 16-byte rows) are imported too. Items24's alias stays as the
      fallback for an older cache.
- [x] **The e-files' own lines** (`field/Efile26.lua`, from code): after a
      box gives e-file 538 / 539 / 540 / 541 / 547, its cover line, YES /
      NO, and on YES the file's text (0x80116054's switch). Not met in play
      this round (tests only).
- [x] **The prize's missing terms** (`battle/Prize26.lua`, from code): the
      player's POKeMON with field 0xCF = 1 add their level (the game marks
      none in story battles - 0x80213A78 only), and the x2 multiplier from
      hold effect 0x20 on a POKeMON that entered the battle (0x8022D084).
      Played battles: entered counted, doubled 0 (no held items in the
      player's party), player level term 0.
- [x] **The AI's item judgement from code** (`battle/Battle26AI.lua`):
      0x802126C4's item kinds (through the effect rows) and 0x802502EC's
      conditions by index (0x2E..0x33), the profile bytes +0x05 / +0x0F /
      +0x14 they read, the choice among equal highest totals (0x802397B8).
      Round 25's X-item list was six numbers off (69..73); kinds 6 and
      condition 0x33 never score in the game's own code. RECONSTRUCTED: the
      stage encoding, the "has a status" test, kind 4's per-species byte.
- [x] **Native 170** (`field/Line26.lua`, read from 0x80186620): an actor
      touching / crossing a line segment this frame (optionally pushed
      back). It read 0 before, so Agate's grandparents' house never ran F9
      (1067) - the story stopped there.
- [x] **Gift POKeMON without listed moves** (`field/Gift26.lua`): Duking's
      gift POKeMON had no moves ("move id nil" in a double battle); such gifts now
      get their level-up moves (RECONSTRUCTED: Gen 3's initial-moveset rule),
      saved party members too.
- [x] **Box actors without a row number**: the talk path (`hasTalk`), the
      cut-scene actor lookup (`who`), the live-row map in `Field.placeNpcs`
      and the behaviour spawner all tolerate `row = nil` (checked; a test
      covers `hasTalk`).
- [ ] Not done: the PC storage screens, the coupon exchange, the battle
      camera, .wzx effects, win / lose motions; the world map's place list
      (still every `_out` room); native 173 (an e-mail to the P*DA) is not
      handled; no foe switch / foe item happened in a played battle (story
      trainers met this round have no items; withdraw totals stayed <= 0).

### Played (real app, launcher -> Play, keys only, unseeded)

Chain of driver checkpoints: round 25's d25l_s125 -> d26a_s09 -> d26b_s11
-> d26c_s28 -> d26d_s37.

| Step | Result |
|---|---|
| police -> M2_out -> world map -> Agate (M3_out F5, 1056) | `d26a_s02_msg_20837.png` |
| Agate PC (nurse), the grandparents' house (F5, 2580) | run d26a |
| tree platform -> valley -> M3_cave_1F_1 (object 18 hidden once 2580 is set) | run d26b |
| cave trainers: battles 195, 196, 197 (sight boxes) | 3 won |
| shrine: battle 525 + 198 back to back (F4 / F7) | d26b: 525 won, 198 LOST (whiteout to the Outskirt Stand) |
| (retry from d26b_s11) out to Agate's mart: two HP items (numbers 21 x4, 22 x4) bought by the game's mart pages | `d26c_015_buy_qty.png` |
| PC, back through the cave, shrine: 525 + 198 (1063, 1064, 1065, 3527, native 95 -> houseC) | both won |
| houseC F7 (2582), houseB row 2 (1066) | run d26c |
| houseC: native 170's line -> F9 (item 502, 1067), F10 (Duking's e-mail, 2860, 1068) | `d26d_s29_msg_20990.png` |
| Pyrite police F15 (2853); world map -> the lab's front (D1_out F5, 3532) | `d26d_s33_msg_23246.png`, `d26d_037_settle.png` |

BATTLES: 195, 196, 197, 525 (x2), 198 (lost once, then won) - unseeded.
AIDS: 4 checkpoint loads between runs, one of them a retry after the lost
battle 198 (d26b -> d26c); no teleport. The party reached the lab front
mostly fainted (no heal after 198 - the route did not stop at the PC).

### Measured

| What | Result |
|---|---|
| import in the real launcher (cacheVersion 26) | 48.1 s |
| item numbers / rows / numbers mapped / effect rows / hold effects / AI kinds | 548 / 397 / 315 / 64 / 70 / 43 |
| Items26Import.build on the DOL | ~6 ms |
| frame time field (desktop, JIT) | 16.7 ms (vsync), update 0.06-0.3 ms, draw 0.75-1.5 ms |

- Tests: `tests/colosseum_round26_test.lua` (41 checks, invented DOL /
  data: the getter's shape, number -> row, hold effects, AI kinds, e-file
  lines, prize terms, the AI item judgement, Gift26, native 170, a box
  actor's talk). The 44-file list: same 4 failures as round 25
  (`launcher_donate`, `launcher_settings`, `launcher_settings_page`,
  `rom_importer_reimport_loop`; no Colosseum file involved).

## Round 25 (2026-12-13) - treasure boxes, prize money, the foe's switches and items, the Pyrite cave

- [x] **Treasure boxes** (`Box25Import.lua` + `field/Box25.lua`, cacheVersion
      25): the floor load (0x80112FEC), common function 10 (shown while the
      needed flag is set), the open (0x80116164 state 2: clip, sound 0x3C2,
      the taken flag) and the give (0x80115E6C: item / money / e-file by the
      row's give kind, the game's common lines, the 0x3CA jingle) - from
      code. 74 boxes; the press reach is the game's (0x8018CD08: 12 beyond
      the player's radius, 40 degrees). Played: cave 3F_1 box 9 (an item x2,
      `d25b_s96_msg_15545.png`), 2F_1 box 12, building 1F's e-file
      (opened by mistake with round 6's 75-degree reach - fixed).
- [x] **Prize money** (`battle/Prize25.lua`, from code): factor (1 / 2 by
      the style's trainers a side, 4 for the Colosseum kinds) x the foe's
      highest level x the class pay; Colosseum kinds bank it in flag 0xA9E.
      Natives 133 (money), 183 / 187 / 188 (the bank) were unhandled - the
      Pyrite Colosseum paid nothing. Played: every won battle from run d25e
      on (`d25i_b164_1_prize_line.png`: Miror B., 1750).
- [x] **The foe's switch / item actions + per-move-category points**
      (`battle/Battle25AI.lua`, 1 line in `Battle24AI.lua`): trainer +0x14 =
      eight items (from code), the battle kind's items flag, "HP is low" =
      the profile's +0x0D (from code); the withdraw / send-out / item / 10
      move-family tests RECONSTRUCTED from the editor's names. In the played
      battles the foe rolled switches and items but no withdraw total was
      above 0 and no item was useful (counters in the run logs).
- [x] **Native 152's losses white out** (2 lines in `FieldBattle18.lua`): 152
      runs 0x8020DAD0 like 102. Seen: a lost battle 164 looped forever in run
      d25e (the box re-triggered it); battle 471's loss in d25j warped to the
      restart place.
- [x] **Wes on the floor after 4F's arrival**: native 59 already snaps him to
      the floor; the HUD's "floor -" only meant "no walk since". The HUD now
      looks it up after any non-walk move (`field/Round25.lua`); runs from
      d25b show the floor attribute right after every warp / placement.
- [x] **Key items are row + 151** (`field/Items24.lua`, round 24 read 150):
      the police's key box gave the next key-item row's name (row 350); 500 =
      row 349 (the cell key), 532 = the windmill's part, 538..547 = the
      e-files.
- [x] **Driver** (scratch `r25/drive25.lua`): no teleport aid any more (a
      failed walk ends the step), `openbox`, `via` waypoints, warp by trigger
      id, a retried warp after a battle on the way, drops of any height in
      the plan, no plan wall from an NPC Wes stands in, no A when the wanted
      NPC is not faced (A talked to the fan beside Miror B.'s stage: optional
      battle 471, lost), the route leaves a step at once on a lost battle.
- [ ] Not done: the coupon exchange, PC storage, battle camera, .wzx
      effects, win / lose motions; the per-move-category table beyond ten
      families; the items 538..547's own lines; a box's PC lines (bag full).

### Played (real app, launcher -> Play, keys only, unseeded)

Chain of driver checkpoints (each run continues from the previous one's
save): round 24's d24p_s82 -> d25a_s95 -> d25b_s96 -> d25c_s100 ->
d25e_s107 -> d25h_s114 -> d25i_s117 -> d25k_s118 -> d25l_s125.

| Step | Result |
|---|---|
| M2_out -> building 1F heal machine -> 2F -> 3F -> roof -> 4F | by keys (run d25a) |
| 4F main F5 (1033): F6 1036, F7 battle 126 (1037), F8 battle 129 (1038), F9 1039 | 2 won (`d25a_b129_2_won_line.png`) |
| 4F row 4 (F10: YES, 1040), main F11 (1041); M2_out row 19: battle 132 (1042) | won (`d25a_s91_msg_23331.png`) |
| M2_out link 12 -> the cave (3F_1) | `d25a_095_settle.png` |
| cave 3F_1 box 9 (an item x2, the "found ... of them" line) | `d25b_s96_msg_15545.png` |
| back out (roof -> 3F -> 2F -> 1F), heal, back in; 2F_1: battles 137, 141, 139, box 12 | 3 won (run d25e) |
| 1F_1 (north part): battle 155, heal machine (plane 5); 2F_2: battle 152; 2F_2 t1 -> 1F_1 south -> 1F_2 | 2 won (runs d25h, d25i; `d25h_112_press.png`) |
| 1F_2: Miror B. (battle 164, F21, 1043), F11 (1044) | won in 14 turns, prize 1750 (`d25i_b164_1_prize_line.png`) |
| 1F_2 row 8: the POKeMON (F9, 1045), F12's scene (1046) -> native 95 -> the guild (1047) | `d25k_s118_msg_23172.png` |
| M2_out row 18 (F26, 1048); the police: box 3 (key 500, needs 1043) | `d25l_s123_msg_15540.png` |
| key 500 used on the cell's plane 5 (F22: door 20, 1030) | `d25l_s124_msg_20730.png` |

BATTLES: 9 trainer battles in the chain, all won, unseeded (126, 129, 132,
137, 141, 139, 155, 152, 164). AIDS: the 8 checkpoints between runs; no
teleport in the chain. DISCARDED: d25b after step 96 (a teleport on the
roof -> street walk; the cave opens on the roof), d25c / d25d (killed: the
heal press opened a box; the prize hook never paid), d25e after s107 (a
teleport in 1F_1's walled-off north part, then a lost battle 164 that
re-triggered forever), d25f / d25g (the walk to the heal machine stepped
into warp t2), d25j (battle 471 lost; the whiteout to the restart place
worked).

### Measured

| What | Result |
|---|---|
| import in the real launcher (cacheVersion 25) | 56.6 s / 67.5 s (24: 70.3 s) |
| boxes / class pay rows / battle kinds / trainers with items | 74 / 41 / 19 / 39 of 820 |
| frame time in the field / battle 3D / pose (desktop, JIT) | 16.7 ms (vsync) / 0.68 ms / 0.31 ms |

- Tests: `tests/colosseum_round25_test.lua` (39 checks, invented data:
  Box25Import, box visibility / give / open, prize + the hook + natives,
  foe switch / item, Fake Out's first turn); `colosseum_round24_test.lua`
  updated for the 151 offset. The 43-file list passes except
  `launcher_donate_test`, `rom_importer_reimport_loop_test` (as in round
  24) and `launcher_settings_test` / `launcher_settings_page_test` (launcher
  files other sessions changed; no Colosseum file involved).

## Round 24 (2026-12-12) - the trainer AI found, native 95, the Pyrite Colosseum won

- [x] **The trainer AI** (`src/colosseum/Ai24Import.lua`,
      `battle/Battle24AI.lua`): found by following a side's turn
      (0x801F923C): the trainer row's +0x06 = an AI profile; 261 profiles,
      553 conditions with points, 812 of 820 trainer rows carry a profile.
      The foe's move + target = the best sum of the disc's points (clamped
      +-200 per add as 0x80239984). Tests from the editor's names
      (RECONSTRUCTED); per-category conditions, the switch and item actions
      not acted on. Checked: an unseeded fh battle (172) - 4 choices by
      points, 0 fallbacks; the real-app battles from run d24e on use it.
- [x] **Native 95 = a room change** (`field/Warp24.lua`, from code): round 14
      played it as a sound effect, so Pyrite building 4F's scene never left
      the room (both exits stay walled until 1040). An entry past the room's
      list = the origin facing 0 (0x801129CC); M2_out's main then plays the
      scene for "came from 4F" (2521).
- [x] **Continue keeps its spot**: round 22 set the saved spot in the scripts'
      install, before `Field:spawn`, which put Wes back on the entry; the
      spawn now keeps it (`f._continueAt`).
- [x] **Key items** (`field/Items24.lua`): the scripts' 500.. = item rows
      350.. (RECONSTRUCTED offset 150: rows 350-396 are pocket 5, the highest
      script number is 546). Item 532 now shows and is used from the bag.
- [x] **Method-4 rows on press-A planes** (`field/Link23.lua` + 2 lines):
      the windmill's item spot is press plane 0, not a trigger.
- [x] **Treasure boxes**: found (FORMATS "Treasure boxes"), not ported.
- [x] **Driver** (scratch `r24/drive24.lua`, `player24.lua`): door planning,
      fine-grid fallback, exempt planes only while touched, `touch` /
      `useitem` steps, message pictures once the text has printed; the battle
      player: expected damage (BattleRules.damage at a mean roll x accuracy),
      a KO first, heal items when the next hit (a 70-power STAB move of the
      foe's types) would knock the active one out, a switch to a bench member
      that takes it better, Shadow POKeMON weakened before the Snag, the best
      matchup after a KO.
- [ ] The cell key (500, treasure boxes needing 2802 / 1043), 1030; the cave.

### Played (real app, launcher -> Play, keys only, unseeded)

Each run continued from the driver's own checkpoint (round 23's d23e_s58:
building 1F after battle 101).

| Step | Result |
|---|---|
| 1F heal machine (fn 9, native 83) by A + YES; battle 108 (PIKE) on the way | won, healed (run d24a) |
| 1F -> 2F through come-near door 30 (planned through) | by keys, no aid |
| 2F: battles 110, 112, 116, 114; the gap beside the trainer (fine grid) | 4 won (run d24c) |
| 3F: battles 118, 122, 120, 124; 3F's east exit to the roof | 4 won (run d24d) |
| the roof -> 4F: scene 4 (2570, 2522), native 95 -> M2_out, scene 2521 | run d24g (`d24g_064_settle.png`) |
| Pyrite (1027) in front of the building; back to the heal machine | run d24g |
| the windmill: row 2 (1028), Duking's scene (2257, 1029) | run d24g (`d24g_071_settle.png`) |
| the world map -> D4_out, press plane 0 (item 532, 1031) | runs d24h / d24i |
| the windmill: row 2 (2583), item 532 used from the bag on plane 0 -> scene, heal, M2_out (2744), back (1032) | run d24n (`d24n_078_useitem.png`) |
| M2_out's walk-in link t9 (fn 31) -> the Pyrite Colosseum; the receptionist (`d24p_s81_msg_20375.png`) | run d24p |
| four rounds (169, 170, 171, 172), native 216 heals between, prize, 1033 | 4 won (`d24p_b172_4_won_line.png`) |

BATTLES: 14 trainer battles, all won, unseeded; the player used heal items
and switches (logged per turn). AIDS: the checkpoints between runs; run
d24e's counted teleport (4F, before native 95 was ported) was discarded,
the chain continued from d24d_s62 (runs d24g on). Discarded / failed runs:
d24b (2F planner diagnosis), d24f (continue placed Wes on the entry - fixed),
d24j-d24m (useitem menu / key item fixes), d24o (step check timing; replayed
as d24p), d24q (M2_out's 1033 box: no scene, 2504 already set).

### Measured

| What | Result |
|---|---|
| import in the real launcher (cacheVersion 24) | 70.3 s (23: 58.6 s) |
| AI profiles / conditions / trainers with a profile | 261 / 553 / 812 of 820 |
| driver plan, normal / fine grid (2F, 2,198 expansions) | < 50 ms / 267 ms |
| frame time in the field / battle pose (desktop, JIT) | 16.7 ms (vsync) / 0.22 ms |

- Tests: `tests/colosseum_round24_test.lua` (21 checks, invented data:
  Ai24Import, Battle24AI choice + fallbacks, Warp24, continue, Items24). The
  colosseum / launcher / importer list (42 files) passes except
  `launcher_donate_test` and `rom_importer_reimport_loop_test`, both failing
  identically in round 23's baseline.

## Round 23 (2026-12-12) - doors as the game runs them, link parameters, items on a spot, battle styles, one message window

- [x] **Doors** (`Door23Import.lua` + `field/Door23.lua`, cacheVersion 22):
      native 96 read from start.dol (FORMATS "Doors"): the global door
      table's row names a collision object that opening hides and closing
      shows (the call native 118 makes), an open flag (an opened door stays
      open; the floor load restores it), a needed flag. Round 8 read state 1
      as "locked" (it is "open at once") and never touched the collision:
      the Pyrite police's cell doors and the guild's inner door were walls
      (round 22's "the driver could not face the officer behind the desk").
- [x] **Interaction parameters** (`RoomLinks.lua`, cacheVersion 23): the
      four parameters of a room / common function row are kept and passed as
      the function's locals 1-4 (`FieldScripts.runFunction`): the guild's
      press-A YES / NO opens door L1 = 28.
- [x] **Items used on a spot** (`field/Link23.lua`): native 17's list and
      its look-up (which empties it) read; the method-4 rows run when an item
      is used next to their plane (reconstructed reach).
- [x] **The press-A plane Wes faces** (`field/Press23.lua`, reconstructed):
      round 7 took the lowest id, so a shelf beside the guild's door always
      won.
- [x] **Singles / doubles** (`Battle23Import.lua`, `battle/Battle23.lua`):
      the battle row's byte +1 indexes the battle style table (trainers per
      side x POKeMON each sends out, 0x8020E124). Byte +2 is the whiteout
      switch; round 18's reading is wrong (FORMATS "Battle styles"). 557 of
      566 battles are style 1 (doubles), 2 are singles.
- [x] **The talk thread busy for minutes** (`field/Talk23.lua`): reproduced
      in the real app (run d23f, from round 22's d22l_s27): A pressed while
      the Cipher Peon's talk still ran started a second talk; its message box
      was replaced by the first thread's next message (`openText` overwrote
      the box) and the second thread waited on a window nobody showed
      (BUSY 470 s, step 28 took 512 s and the walk after needed a teleport).
      Now a message waits its turn and A starts no talk while one runs: run
      d23g, same checkpoint: step 28 in 131 s, no busy thread, no aid.
- [ ] **The common script**: not run; its door function is a single native
      96 call, now the game's. WARP / lifts / PC keep the port's code.
- [ ] **The trainer AI**: not found (FORMATS "The trainer AI").
- [ ] Not done: battle camera, .wzx effects, win / lose motions, PC storage,
      coupon exchange.

### Played (real app, launcher -> Play, keys only, unseeded)

Each run CONTINUED from the driver's own checkpoint (round 22's d22m_s43:
Pyrite's police). The driver holds direction keys and pushes A / B / arrows.

| Step | Result |
|---|---|
| the police (1020): the cell door opens on approach, the officer talked to | by keys (`d23a_044_talk.png`) |
| the guild's inner door: A at the door, YES (door 28 opens) | by keys (run d23e) |
| the guild's leader (1022), the guild's scene (1023) | by keys (`d23e_049_talk.png`, `d23e_051_settle.png`) |
| the world map to Phenac, the nurse (native 83 heal), back to Pyrite | by keys |
| the building (1F): Cipher NORE, battle 101 | won (`d23e_b101_1_won_line.png`) |
| the building's 2F | stopped: the walk to its warp failed (counted teleport in that run; the checkpoint used next is s58, before it) |
| battle 27 again (round 22's busy thread), from d22l_s27 | won; no busy thread with Talk23 (run d23g, `d23g_028_talk.png`) |

AIDS: the checkpoints between runs; discovery runs d23a / d23d had a counted
teleport each and were discarded; the clean chain d23b (s43 -> s46) -> d23e
(s46 -> s58) has none. Run d23e's later teleport (step 59) is after s58.

### Measured

| What | Result |
|---|---|
| import in the real launcher (cacheVersion 23) | 58.6 s (22: 59.4 s) |
| door rows / with a collision object / with a needed flag | 183 / 137 / 12 |
| battle styles / battles | 7 / 566 |
| frame time in the field (desktop, JIT) | 16.7 ms (vsync) |

- Tests: `tests/colosseum_round23_test.lua` (42 checks, invented data). The
  colosseum / launcher / importer list (41 files) passes except
  launcher_donate and rom_importer_reimport_loop, failing as in round 22's
  baseline (other sessions' work).

## Round 22 (2026-12-12) - the new game's spot, the transition record, the lost battle's warp, the common script, the snagged flags, continue where saved

- [x] **The new-game spawn bug** (`RoomRel22.lua`, cacheVersion 21): round
      21's new game put Wes on blank space because the Outskirt Stand's shop
      had NO entry points in the cache: its REL keeps none in data-section
      pointer words (what RoomRel reads) - its prolog stores them straight
      into the DOL's globals, and the floor table's +0x18 names that record
      ({ 0, count, table }). Three field rooms are like that on the USA disc
      (the Outskirt Stand outside and shop, the Pyrite Colosseum's second
      lobby); RoomRel22 reads the prolog's entry table by shape when the
      data section gave none (the rows equal the floor table's for all
      three). The start code was re-read: state 7 is the floor "come from",
      **state 8 the entry index** - the new game is the shop, entry 1, as if
      come in from outside (FORMATS "Transitions"). Wes now starts at the
      shop's counter, the opening's event camera plays over him and the
      story's first milestone (987) is set by the shop's main as before.
- [x] **The transition record and the lost battle's warp** (`field/Field22.lua`):
      native 102's code after a battle: when the battle row's byte +2 is set
      (338 / 345 story-trainer rows) and no POKeMON stands, the WHITEOUT -
      flag 3589 cleared, money halved, the party healed, the next floor =
      native 161's one-shot override (floor, from, entry) or the restart
      place (state words 5 / 7 / 8: the new game's shop; native 246 moves
      it), and the common script's fade-in on arrival. A win sets flag 2480
      (cleared at the start) and drops the override. Played: battle 27 lost
      -> M1_pc_1F at entry 3 (161's 4 / 3 / 3), money 3000 -> 1500, healed.
      Round 21's "a lost 102 battle is healed in place" is gone; a lost
      battle whose row byte +2 is clear (Wakin's 26) goes back to its script.
- [x] **Flags 2126-2129 are the SNAGGED flags**: the Shadow table's +0x12
      (2125 + Shadow id on the USA disc) is set by the battle's snag code
      (0x801232E0 -> 0x801EEB34) - imported (`Shadow22Import.lua`) and set
      by the port when a Shadow POKeMON is caught. Phenac's Cipher Peons
      take their second rows once Shadow ids 2-4 are snagged.
- [x] **The common script exists**: inside common_rel (27 functions; WARP,
      doors, lifts, fades, PC, world-map arrival cameras). Found, documented,
      not run (the port's own WARP / door / lift code stands in).
- [x] **Continue where saved** (`field/Field22.lua`, RECONSTRUCTED): a saved
      game starts in the room and at the spot the save was made (kept in a
      small file beside the save) instead of Phenac's entry 5.
- [x] Native 118's collision parts shown again get stamp keys (a crash when
      a hidden part came back: `Field21.setObject`).
- [ ] **The trainer AI: still not found.** New lead documented: start.dol's
      field accessor 0x801FB1C0 (field numbers per table; the trainer's +6 is
      the most read field). The battle keeps round 18's reconstructed AI.
- [ ] Not done: battle camera, .wzx effects, win / lose motions, PC storage,
      coupon exchange.

### Played (real app, launcher -> Play, keys only, unseeded)

A true new game (no save) to step 8; after that each run CONTINUED from the
driver's own checkpoint of the previous run (the driver saves through the
game's save after each finished step and copies the files; the port's new
"continue where saved" puts Wes back on that spot). The driver holds
direction keys and pushes A / B / arrows; it never sets a story point,
loads a room, calls a function or heals. AIDS: ONE counted teleport (the
walk to Phenac's POKeMON Center, run d22l), plus the checkpoints themselves.

| Step | Result |
|---|---|
| the new game: the shop's entry 1, the opening's event camera, 987 | by itself (`r22_00_start.png`, `r22_02_settled.png`) |
| Willie 10, Phenac, Folly 14, the gate (996 / 997) | won / won / by keys |
| to the stadium (round 21 stopped here: a thin wall the 5-unit planner jumped) | walked, no aid |
| the mayor's first scene (2468) - needed before the stadium's 998 | by keys |
| the stadium 998, Wakin 26 (999), the mart (2462), the Outskirt Stand's barman (1161) | won / by keys |
| the gift: five POKe BALLS (1000), Phenac 1001 | by itself |
| the mayor's house: Folly 15 + Trudly 17, **MAKUHITA snagged** (the first real Snag) | won, caught (`d22l_b17_2_gotcha.png`) |
| a Phenac Cipher Peon, battle 27 (row 532's VERDE), BAYLEEF snagged | won, caught (`d22l_b27_3_gotcha.png`) |
| an earlier attempt at 27: LOST -> the whiteout to M1_pc_1F (161's 4 / 3 / 3), money 3000 -> 1500, healed | `d22k_b27_1_lost_line.png`, `d22k_028_talk.png` |
| Drig 20, Kaib 21 | won / won |
| the PRE GYM: Justy (1009), the BATTLE AREA, battles 22-25 (152), 1015 | all won (`d22m_b25_4_won_line.png`) |
| the world map to Pyrite (1017), Calda's gang, battle 53 (1018) | won (`d22m_b53_5_won_line.png`) |
| Pyrite's police (1020) | stopped: the officer behind the desk was not faced (driver) |

Not reached: the guild / windmill / Duking chain, the Pyrite Colosseum.
Driver bug on the way: run j pressed A in the barman's mart and bought 32
ANTIDOTES (that run was discarded; the driver now leaves marts with B).

### Measured

| What | Result |
|---|---|
| import in the real launcher (cacheVersion 21) | 74.1 s |
| rooms whose entry points come from the prolog | 3 (S1_out 5, S1_shop_1F 2, M2_enter_1F_2 3) |
| Shadow rows with a snagged flag | 48 |
| frame time in the field (desktop, JIT) | 16.7 ms (vsync) |

- Tests: `tests/colosseum_round22_test.lua` (33 checks, invented data). The
  colosseum tests and the launcher / importer list pass except
  launcher_donate and rom_importer_reimport_loop, which fail as in round
  21's baseline (other sessions' work).

## Round 21 (2026-12-12) - the floor table, the new game from the disc, the floor phases, natives 118 / 158 / 161 / 180 / 216

- [x] **The floor table** (`Floor21.lua`, cacheVersion 20; FORMATS.md
      "Floors"): common_rel's 0x4C-byte rows named by start.dol's
      `floorDataBiosGet...` getters: room id -> archive (by the fsys id),
      the Sound / Modify / Pre / Main / Post script functions. Rooms with an
      id: **123 of 123** field rooms (round 8: 102; the table agreed with 99
      of them, and corrected S1_shop_1F / D4_out, which were swapped).
- [x] **The floor phases** (`field/Field21.lua`): Sound + Modify + Pre run at
      the load, the room's Main function from the table, Post (function 3)
      runs WHEN THE ROOM IS LEFT (rounds 6-20 ran it at the load: the
      Outskirt Stand shop's Post sets 988, the next milestone, when Wes walks
      out; Phenac's gym clears its challenge flags when the way out is the
      town). Native 180 during Post = the floor being entered.
- [x] **Why the stadium / Colosseum scenes "did not start"**: they need what
      the player does, and the port now does it: the PRE GYM's main calls its
      battle function every frame Wes stands in the BATTLE AREA box after
      registering with Justy (round 20's driver never walked there; its
      "G2 == 1" only adds the "trainers left" line); the Pyrite Colosseum's
      main waits for flag 2805, set by the receptionist's ENTER - native 158
      (window 0x43: ENTER / INFO / QUIT from the disc) was not handled.
- [x] **Calda (battle 53)**: native 118 is NOT a character group (round 6's
      reading): it hides / shows the k-th collision object (0x8010C844).
      M2_out's setup calls it with 26 / 27 / 28 / 31 and every Pyrite row has
      bits 28 / 31: round 6's reading hid all of them, Calda included. Now the
      .ccd object's parts leave / rejoin the collision (Phenac's gate:
      objects 40-45 of 46; before this the gate's wall blocked the walk into
      town).
- [x] **Native 216** (0x801C852C): 0 = heal the party (0x801D0AFC: HP,
      status, PP) unless flag 2222; the Colosseum heals between its rounds,
      the gym after a loss. A lost 152 battle is no longer healed by the port
      (the script's 216 does it); a lost 102 battle still is (the game's
      whiteout - its warp to native 161's floor is **not ported**).
- [x] **The Phenac peons (2127-2129)**: not a picker - all three peons show;
      any of the flags set picks the trainers' second rows (532-534). Who sets
      the flags is **not found** (no script, no DOL immediate).
- [x] **The mayor's house replay**: not reproduced by the story's own order
      (its main loop calls the battle scene only at 1001 && !1002, and the
      scene sets 1002 before its battles); round 20's replay came from the
      driver's story-point jumps. **Not played this round** (the run stopped
      before it).
- [x] **The new game** (start.dol 0x80128E38, by code shape): floor 2 (the
      Outskirt Stand's shop), entry 1, no milestone, the bag: SUPER POTION x2,
      POTION x5, ANTIDOTE / BURN HEAL / ICE HEAL / PARLYZ HEAL / AWAKENING /
      FULL HEAL x2 (names from the disc). No balls: the story gives five
      POKe BALLS at the shop at milestone 999 -> 1000 (n119), which the port
      runs. A fresh save starts there.
- [x] **The win line**: fight lines 30268 / 30316 say "Player defeated" on
      the disc; the port puts the player's name there (RECONSTRUCTED). Seen:
      "WES defeated WILLIE!".
- [ ] **The trainer AI: not found.** Searched start.dol's strings (no AI /
      think / tactic names besides the SDK's audio "AI"), the code-pointer
      tables (254 entries at 0x8027A00C, a dispatcher at 0x80211B94 - the
      battle command table; 353 increasing entries at 0x80399FF4; the rest
      are switch tables of other systems). The R/S AI script VM's 0x5F-entry
      command table has no match. The battle keeps round 18's reconstructed AI.
- [ ] Not done: battle camera, .wzx effects, win / lose motions, PC storage,
      coupon exchange.

### Played (real app, launcher -> Play, no save = the new game, unseeded, keys only)

The driver holds direction keys (love.keyboard.isDown answered from a held
set) and pushes A / arrows; doors and the world-map placeholder by walking
into them; it never sets a story point, loads a room, calls a function or
heals. Its only aid is a COUNTED teleport when walking fails for 40 s.

| Step | Result |
|---|---|
| opening in the shop (main, 987), walk out (Post: 988) | by itself |
| Willie, battle 10 (S1_out's main on entry) | WON in 2 turns ("WES defeated WILLIE!") |
| the stand's scene (986), the world map to Phenac | by keys |
| Phenac arrival (992) + Folly, battle 14 | WON in 2 turns |
| the gate scene (996 / 997) | by keys (round 21's 118 fix opened the gate's collision) |
| to the stadium (998) | walking failed; see "Where round 21 left it" |

Screenshots: `r21/shots_app/d21*` (e.g. `d21a_b10_1_won_line.png`,
`d21b_001_settle.png`, `d21h_006_settle.png`).

### Measured

| What | Result |
|---|---|
| import in the real launcher (cacheVersion 20) | 55.0 s / 68.2 s (two runs) |
| Floor21 build (headless) | 10 ms |
| room ids | 123 / 123 field rooms (was 102) |

- Tests: `tests/colosseum_round21_test.lua` (26 checks, invented data). The
  other colosseum tests pass; launcher_donate and
  rom_importer_reimport_loop fail as in round 20's baseline.

## Round 20 (2026-12-12) - the early story's battles in order, trainer IVs / EVs, the heart gauge, Shadow moves, Hyper Mode, the forget-a-move menu

- [x] **Trainer POKeMON stats from their rows** (`Battle20Import.lua`,
      cacheVersion 19; FORMATS.md "Shadow rules, trainer POKeMON stats"):
      IVs (+0x1C) and EVs (+0x22) read; the early story trainers carry
      IV 0 / EV 0 (round 18 gave every foe IV 15). Headless, battle 110 at
      the new game's Lv 25 / 26: 30 / 200 wins with IV 15, 170 / 200 with
      the rows' IVs. The player's POKeMON now use their nature in battle.
- [x] **The story chain** (scratch driver, keys only in battle and talk):
      each step sets the story point before the battle's milestone, loads
      the room and lets its script start the battle. Battles found by
      scanning every script for natives 102 / 152 and the milestone each
      function sets: 10 (Willie, S1_out), 14 (Folly), 26 (Wakin), 15 + 17
      (the mayor's house: Folly, Trudly with Shadow Makuhita), 532-534 /
      27 / 30 / 33 (the Phenac peon picked by flags 2127-2129), 20 (Drig),
      21 (Kaib), 22-25 (Phenac Stadium), 53 (Calda), 169-172 (the Pyrite
      Colosseum: ids computed by the script, seen at run time), 101 / 106
      / 108 / 110 (the Pyrite building).
- [x] **The heart gauge, read** (start.dol): points = Shadow table +0x08
      (x 100 in the counter), changes per action from common_rel's tables x
      the nature's pair (sent into a battle once, 256 steps, CALL out of
      Hyper Mode, ...), the heart level thresholds, the HP box's fill
      (counter / max); round 19's "level" reading of +0x08 was wrong.
- [x] **Shadow moves**: slot 1 SHADOW RUSH (move 356, its row's recoil effect),
      slots 2-4 "????" (357) until heart level 2 / 4 / 5; foes' Shadow
      POKeMON (full gauge) use only SHADOW RUSH. Typeless damage:
      reconstructed.
- [x] **Hyper Mode** (the player's Shadow POKeMON): entered on SHADOW RUSH
      by the nature's chance per heart level; eight outcomes for other
      orders by the nature's chances in the code's order; CALL ends it
      (gauge action 2). Played (fh, test party): entered after SHADOW RUSH,
      CALL -> "came to its senses", gauge 3000 -> 2850 -> 2550.
- [x] **Catch rate verified**: the ball code reads the Shadow table's first
      byte for a Shadow target (0x80213FD4); ball factors x10 (10 / 15 / 20).
- [x] **Forget-a-move menu**: "Delete a move to make room for ...?" (30009)
      YES / NO, the move list, "forgot" (30010) / "did not learn" (30012).
      Seen in the real app (Umbreon / CONFUSE RAY, answered NO by the
      driver); the replace path is covered by the test.
- [x] **Small fixes**: a move whose only foe fell earlier in the turn is
      skipped (no "But it failed!"); the gender mark no longer runs into
      "Lv" (long names narrow); the trainers' throw motion (row 1) on
      send-outs and a hit blink (both reconstructed); the summary's Shadow
      aura (reconstructed look: not screenshotted this round).
- [x] **Walking**: action 1 every 256 "steps" (12 units walked:
      reconstructed) for the party's Shadow POKeMON (`field/Field20.lua`).
- [x] cacheVersion **19** (re-import in the real launcher: 59.4 s).
- [ ] Not done: the game's AI (not found), the battle camera (no camera
      path in the battle archives; the code not read), .wzx move effects,
      the trainers' win / lose motions, Snag in the story (the new game's
      bag is empty in the port), the PC's POKeMON Storage, the coupon
      exchange.

### Played

| What | Where | Result |
|---|---|---|
| the story chain, UNSEEDED, from the new game's two (Lv 25 / 26) | real app, pushed keys, 2,121 s | 22 battles: 21 won, 1 lost - 10, 14, 26, 15, 17, 534 (twice: the A presses talked to the peon again), 20, 21, 22, 23, 24, 25, Colosseum 169, 170, 171 LOST (no heal between rounds: Espeon fainted in 170), retried healed: 169, 170, 171, 172 won, 101 (Nore, Shadow Yanma), 110 won in 4 turns; party Lv 29 / 32 at the end |
| how the steps started | real app | room entry: 10, 14, 26, 15 + 17, 101; NPC talk: 534, 20, 21, 110; the room's function 4 called directly (its entry condition not met in the port): 22-25, 169-172; not played: 53 (Calda not shown at 1016-1017) |
| battle 17 with a TEST Shadow Makuhita in the party | fh harness, unseeded | SHADOW RUSH, Hyper Mode entered, CALL, won in 3 turns |
| the chain, headless (the same rules, the driver's choices) | pure Lua, 200 seeds | 199 / 200 win every battle; levels ~29.5 by battle 110 |

Screenshots (real app): `r20/shots_app/app20_*` (159 files: e.g.
`app20_04_b15_17_17_shadow_rush.png`, `app20_10_bcolosseum_171_forget_ask.png`,
`app20_12_b110_110_won_line.png`); fh: `r20/shots_fh/sh20_*`.

### Measured (desktop, the user's CISO)

| What | Result |
|---|---|
| import in the real launcher (cacheVersion 19) | 59.4 s |
| Battle20Import (headless) | < 1 ms |
| battle 3D / pose (real app HUD) | 0.5-0.8 ms / 0.17-0.31 ms |
| room ids matched | 102 (unchanged, not re-measured) |

- Tests: `tests/colosseum_round20_test.lua` (29 checks, invented data:
  stats with IVs / EVs, heart levels / changes, shown Shadow moves, Hyper
  Mode tables, SHADOW RUSH typeless + recoil, a fallen foe's move skipped,
  Hyper Mode outcome, the forget menu's keys). The other colosseum tests
  pass; launcher_donate and rom_importer_reimport_loop fail as in the
  baseline taken before this round's edits.

## Round 19 (2026-12-12) - the battle HUD as the game draws it, PKMN / ITEMS / CALL, EXP + level-ups, Shadow POKeMON + Snag

- [x] **HP boxes from the code** (`battle/Battle19.lua`; FORMATS.md "Battle
      HUD"): start.dol's two element callbacks (0x80011EA4 / 0x80012858)
      and the box data filler (0x8011FDC8) read: per state only the right
      pieces show (round 18 drew all 19 elements: "FNT" on healthy POKeMON,
      stacked strips, empty frames); the face in the frame (species row ->
      face table -> poke_face); the status sprite (conditions -> sprites
      58-62); the HP bar's three sprites by 50 % / 20 %, its rounded-up
      width and the old width under it while it drains; the HP numbers' and
      the level's places; the EXP bar (the player's side only); the purple
      frame + heart strip for Shadow POKeMON.
- [x] **The boxes follow the events**: a POKeMON's shown HP / status change
      when their events play (round 18 showed the turn's end at once).
- [x] **Atlas fix** (reconstructed rule): sprite rows 17 / 63 name common's
      menu003 but are menu_009's left cap / menu001's plain body (the
      command window's left cap and every plain HP box were drawn from the
      wrong atlas); sprite 10 (texture word 0) is menu001's purple frame.
- [x] **Message box** on the field's message art (window 0x50's rectangle;
      the backing itself is reconstructed: the battle message code draws no
      sprite we could find).
- [x] **Commands**: PKMN (window 0x63's party page, faces, "already in
      battle" / "no energy" lines), ITEMS (HP items + BALLS; a Potion's
      used / regained lines), CALL (the call lines; no Hyper Mode), the KO
      switch asks when two or more can come in.
- [x] **EXP / level-ups**: Gen 3 EXP (x1.5 trainer, split over the
      POKeMON standing when the foe falls), the disc's growth tables via
      SummaryImport, stats + HP grow, moves from the level-up lists
      (species row +0xBA) into a free slot ("did not learn" when four);
      written back to the field party (level, max, HP, EXP, moves).
- [x] **Trainers' lines**: the trainer row's three text ids = before /
      the trainer won / the trainer lost (fight + tool_fight).
- [x] **Shadow POKeMON**: trainer POKeMON row +0x03 = Shadow id (108 rows),
      the Shadow table (r13 - 0x78B4, 48 used rows); the foe's box shows the
      Shadow frame; the partner's "There's a SHADOW POKeMON!" line when one
      comes out; a BALL on it is a Snag (Gen 3 catch, the table's first
      byte as the rate: unverified), on another POKeMON the partner's "not a
      SHADOW POKeMON" line and no ball used; a caught one joins the party
      with its Shadow id.
- [x] **Rules fix**: once a side is out of POKeMON no further move runs
      (round 18 printed "But it failed!" after the last KO).
- [x] **The PC's black screen** (round 18's question): right per the
      material - the screen is the body texture's own black area (the
      "body only" render, `r18/shots_fh/savor_savor.png`); the blue panels
      are separate small parts that move with the model's animation (seen
      in round 17's and round 18's shots at different places). Not changed.
- [x] cacheVersion **18** (re-import: 61.2 s in the real launcher).
- [ ] Not done: the battle camera from the disc, Hyper Mode / the heart
      gauge's value / purification, Shadow moves, the summary's Shadow
      aura, the forget-a-move menu, the PC's POKeMON Storage (0x26-0x2F).

### Played

| What | Where | Result |
|---|---|---|
| battle 110 (Pyrite 2F sight line), UNSEEDED, the new game's two | real app, pushed keys | lost in 6 turns (140.3 s); ITEMS + PKMN opened / closed by keys on turn 0; EXP line shown |
| battle 110, seed 6 | fh harness | won in 4 turns, EXP 315-603 per KO |
| battle 17 (first Shadow POKeMON), seed 3, test bag + a third member | fh harness | PKMN switch, Potions, 4 balls: snagged on the 4th, joined the party (Shadow id 1); won |
| battle 110, seed 6, two test Pikachu added | fh harness | the KO page asked (bench 2) three times; lost in 6 turns |

Headless (the same rules, the driver's choices): battle 110 is won by 14 /
400 seeds with no items, 7 / 400 with 3 Potions (a turn spent healing 20 HP
costs more than it gives).

### Measured (desktop, the user's CISO)

| What | Result |
|---|---|
| import in the real launcher (cacheVersion 18) | 61.2 s (round 18: 48.9-59.9 s) |
| poke_face in the cache | 827 faces, 5.6 MB |
| battle 3D + pose (fh, JIT on) | 0.5-1.4 ms |
| real app field frame after the battle | 16.6 ms (vsync) |
| room ids matched | 102 (unchanged) |

- Tests: `tests/colosseum_round19_test.lua` (32 checks, invented data:
  species rows' learnsets / faces, the boxes' visibility per state, bar
  bands / widths, EXP, the catch formula, switch / item / ball actions,
  level-up + learning). The other colosseum tests pass; the launcher /
  importer tests: launcher_donate and rom_importer_reimport_loop fail as in
  round 18's baseline (launcher_settings / launcher_settings_page now pass).

## Round 18 (2026-12-12) - battles: stage, models, motions, the command windows, Gen 3 rules, the result to the scripts; the PC model's streaks

- [x] **Battle data at import** (`BattleImport.lua`, cacheVersion 17;
      FORMATS.md "Battles"): native 102's battle rows (kind, style, battle
      field, the four sides' trainers + controllers), the battle-field table
      (50 rows: scene id, name) -> the scene table -> the `<room>_bf` stage
      (50 / 50 resolved: battle 333 -> M4_subway_B2_1_bf, 110 ->
      M2_building_1F_bf), trainer -> battle model (start.dol's 75-row model
      table, one based: trainer 1 = Wes's ken_a1), the type chart and each
      type's physical / special category (start.dol, found by shape),
      fight_common's battle lines ("fight", 934) and trainer lines
      ("tool_fight", 1,177).
- [x] **Motions** (`PkxImport.motions`): every .pkx motion row's
      animations and timing words; rows 0 / 2 / 4 / 8 / 10 used as idle /
      physical / special / hit / faint (row 9 = 8 then 10).
- [x] **Rules** (`battle/BattleRules.lua`): Gen 3 stats (natures from the
      trainers' rows), damage (spread / 2, crit x2, STAB, the disc's chart,
      85-100 %), stat stages, accuracy / evasion, priority + speed, PP,
      sleep / poison / burn / paralysis / freeze / confusion / flinch, ~70
      Gen 3 effect numbers (stat moves, status moves, secondary effects,
      multi-hit, drain, recoil, fixed damage, Return / Frustration from
      friendship), KO -> the next POKeMON, win / loss, a seedable RNG, the
      trainers' AI (best expected damage, 20 % random: reconstructed).
- [x] **On screen** (`battle/BattleApp.lua`): the stage model, both
      trainers' battle models, four POKeMON models (skinned, idle playing),
      motions per event, faint fade, an intro camera sweep; window 0x4B
      (common 316-320 and the prompt line 30402),
      0x4C (four moves, PP, type name), target pointer, HP boxes 0x45-0x48
      (name, level, HP bar animated, HP numbers on the player's side), the
      message line typed out from fight_common's lines; window sounds from
      the window rows' sound sets.
- [x] **Natives** (`field/FieldBattle18.lua`): 102 / 152 block the script
      thread and run the battle; 103 returns 2 (won) / 3 (lost); 152
      resumes with 0 / 1; the party's HP is written back (a loss heals:
      reconstructed).
- [x] **Played in the real app** (re-import through the launcher: cache
      v17, 50-55 s, then pushed key events): Pyrite building 2F's
      sight-line trainer (battle 110: three POKeMON, Lv 31-32) against the
      new game's two (Lv 25 / 26) - spotted, 4 turns, every command by keys,
      won (the win line), back on the field.
      Seed 6 (the new game's two are under-levelled: 14 of 400 seeds win
      with the driver's choices, run headless with the same rules). The
      Under's battle 333 (Lv 36-37) and battle 110 with other seeds play to
      a loss (the out-of-POKeMON / whited-out lines) in the harness.
- [x] **The PC model's black streaks** (`HsdScene.lua`, `CmdlFormat.lua`,
      `render/CmdlMesh.lua`): not the texture's wrap, normals, alpha or
      depth - a second part (45 triangles of light strips on the body) has
      a black constant colour and its base map's TObj COLORMAP is RGB_MASK
      (2): the texel's colour is the mask, black = see-through. The port
      multiplied it (black). The colour op (and any PEDesc blend) is now
      kept in the cmdl's spare material word and RGB_MASK parts draw the
      texel colour with its brightness as coverage. Every cached model
      checked (1,759): RGB_MASK on 3 materials (pcbox_menu's and
      name_entry_menu's savor, M1_carde_1); no model has a PEDesc blend;
      colour ops: BLEND 5,804, MODULATE 5,730, ALPHA_MASK 9, REPLACE 9,
      ADD 1, NONE 6 (drawn as before).
- [x] **DXT1 see-through texels** (`render/TexAlpha18.lua`): a CMPR texture
      with three-colour blocks using index 3 is CPU-decoded to RGBA (LÖVE's
      DXT1 is the RGB format: those texels were opaque black); 4 of the 18
      textures of M1_pc_1F + the savor.
- [x] cacheVersion **17** (re-import).
- [ ] Not done: PKMN / ITEMS in battle (a note), EXP / level-ups, Shadow
      rules + Snag, the battle camera from the disc, move effects (.wzx),
      trainers' battle lines, the HP boxes' run-time pictures; the PC's
      POKeMON Storage, the coupon exchange (0x83), the shadow aura.

### Measured (desktop, the user's CISO)

| What | Result |
|---|---|
| import in the real launcher (cacheVersion 17) | 48.9-59.9 s (four runs) |
| battle data at import | 8 ms (headless) |
| battle 3D (stage + 2 trainers + 4 POKeMON, pose included) | JIT on 0.4-1.0 ms (pose 0.15-0.5), JIT off 0.9-1.3 ms (pose 0.55-0.87) |
| real app during / after the battle | 60 fps (vsync), field frame 16.6 ms after |
| battle 110 played in the real app | 4 turns, 107.9 s (lines typed at 50 / s, 1.1 s hold) |
| PC model draw (savor) | 0.19 ms |
| room ids matched | 102 (unchanged, not re-measured) |

- Tests: `tests/colosseum_round18_test.lua` (38 checks, invented data: the
  .pkx motion rows, the type chart by shape, the lines' variables, Gen 3
  stats / damage / stages / targets, a turn, KO switch, won / lost, the
  RNG, natives 102 / 103 / 152, DXT1 see-through blocks). The other
  colosseum tests pass; the launcher / importer tests have the same 4
  failures as before the round (launcher_donate, launcher_settings_page,
  launcher_settings, rom_importer_reimport_loop).

## Round 17 (2026-12-12) - the summary's 3D POKeMON, the bag's tabs, the P*DA fixes, the mart and the PC on the game's windows, The Under's guards

- [x] **The summary's POKeMON picture** (`field/FieldSummary17.lua`,
      `PkxImport.lua`; FORMATS.md "The summary's POKeMON picture"): the
      species -> model table (start.dol, by species; Unown by letter; a
      fallback row), each .pkx's size class + idle motion (its motion
      table), the viewer's camera / light / zoom read from the summary's
      viewer code (fov 35, eye at (1, c.y, d) on the box centre, the
      distance from the box, the size class and a per-species zoom switch,
      one white light at eye + (-20, 40, 0), ambient 80, root turned (-5,
      15) degrees). Drawn through the field's skinned mesh into a canvas the
      size of window 0x53's picture box, the idle clip playing.
- [x] **POKeMON models skin right** (`HsdScene.lua`, one rule): a
      single-weight envelope vertex is joint-local only when the PObj's
      owner joint is a SKELETON_ROOT (characters, trainers' battle models);
      the POKeMON models' owners are not, their vertices are in the bind
      space like the rest. Before, every POKeMON model in the cache was
      torn (Espeon / Umbreon / Torchic / Pikachu / Absol checked side by
      side, the characters unchanged).
- [x] **The bag's tab strip** (`field/FieldBag17.lua`): the tab table
      (Ui17Import): each pocket's tab tinted, the pocket -1 tab not drawn,
      the chosen tab's second layer in its colour, the pocket's name centred
      over the strip (element 532), the money box hidden outside the mart's
      SELL. Window 0x59 has no other per-pocket picture: the "icons" are the
      tinted tab pieces (their knob + see-through pockets).
- [x] **The P*DA** (`field/FieldPda17.lua`, `Ui17Import.lua`, one constant
      in `FieldPdaScreen.lua`): the coupon rank icon (element 0x6E1: four
      40 x 40 pictures picked by thresholds, the rank-0 one borrowing its
      atlas); the STAR: the menu archives carry their own fonts - pda_menu's
      22 px font has U+2605 - their symbols are appended to every common
      font at import (20 glyphs); the entries' column 18 units left (the
      user's reference; no code moving it was found: reconstructed); the
      name: the disc's default is "WES" (name_entry_menu's preset table,
      read by the name entry's code as is; "Wes" is on no text of the disc:
      the reference's player typed it) - kept.
- [x] **The mart** (`field/FieldShop17.lua`): native 26's windows: 0x62
      BUY / SELL / QUIT, 0x60 the list (prices, money, quantity held,
      description), 0x61 the quantity + total; SELL = the bag's 0x59 in mode
      3. **The PC**: native 24's windows (gradient 0x18, bars 0x1A / 0x1B,
      help 0x19, menus 0x1D / 0x24, item box 0x25) with pcbox_menu's 3D
      model (savor: the PC machine, its clip playing); Item Storage
      withdraw / deposit / toss, kept in `colosseum_pc_items.lua`.
- [x] **The Under's guards** (`field/FieldScene17.lua`, one rule in
      `ScriptVM.lua`): native 172 = a character's position into a vector
      variable passed by reference (op 0x0F type 0x20); the subway guards'
      loops (M4_subway_B2_1 functions 12-15) need the player's y > 200
      from it before their sight check. Played: the upper guard spots Wes,
      the "!" and the walk-up, her lines, the battle note (native 152 now
      names the battle's trainer and POKeMON).
- [x] **Played in the real app** (re-import through the launcher, cache
      v16, then real key events): the summary with Espeon / Umbreon, the
      bag's tabs, the P*DA page (star, coupon icon), a purchase at Phenac's
      mart (M1_shop_1F: 2 SUPER POTION, 3,000 -> 1,600), a deposit (x2) and
      a withdraw (x1) at Phenac's PC (M1_pc_1F), The Under's guard (story
      1086). Rooms loaded and Wes placed by the driver (the HUD's room
      buttons' code); the guard's box reached by placing Wes (key-held
      walking does not reach the field from pushed events).
- [x] cacheVersion **16** (re-import).
- [ ] Not done: the PC's POKeMON Storage (a note), the shadow-aura
      effect in the summary, the bag tab name's slide, the mart's coupon
      exchange (window 0x83), the savor's real camera, listening to the
      music against the game.

### Measured (desktop, the user's CISO)

| What | Result |
|---|---|
| import in the real launcher (cacheVersion 16) | 51-53 s (index stats 45.4 s); 390 species -> models, 20 zoom rows, 20 font symbols |
| summary picture (render into its canvas, pose included) | JIT on 0.17-0.24 ms, JIT off 0.20 ms avg / 0.27 max |
| PC model (savor, one skinned draw) | 0.17-0.27 ms |
| real app after the round's steps | 16.64 ms a frame (vsync), field draw 1.09 ms, 60 fps |
| room ids matched | 102 (unchanged) |

- Tests: `tests/colosseum_round17_test.lua` (40 checks: the .pkx header +
  motion table, the switch runner on invented code, the summary's
  framing formula, Unown / fallback, a menu font's star appended, the
  coupon rank, native 172 by reference, the mart's buy / sell and the
  PC's deposit / withdraw flows). The other colosseum tests pass; the
  launcher / importer tests have the same 4 failures as before the round.

## Round 16 (2026-12-12) - the synth's laws from the game's code, reverb, effects through the voices

- [x] **The MusyX runtime read** (start.dol, FORMATS.md "Sound - the
      synth's laws"): the macro dispatcher, salCalcVolume (squared volume
      table, 3-point pan table), the volume input (CC 7 x CC 11, bipolar),
      SetAdsrCtrl (MIDI-to-time table, half-dB sustain), the volume
      commands (target = current x scale / 128 + add, then a pool curve),
      the pitch-wheel range (2), the vibrato (sine) and sweep (16 ms steps,
      sawtooth) clocks, the time unit (ms << 8) and the output rate.
- [x] **`MusyXLaw.lua`** (cacheVersion **15**: `colosseum_music.lua` gains
      `law`, read by shape from the player's DOL in 5 ms).
- [x] **Synth** (`MusyXSynth.lua`): the laws above; tick-based waits /
      envelopes / vibrato follow the tempo (the song's tempo table was
      checked: the header's 400 BPM covers only the lead-in before the
      table's first row); PlayMacro children; CC 91 reverb (reconstructed,
      8 kHz, one send ratio per block).
- [x] **Effects through the voices** (`MusyXEffect.lua` + one block in
      `ColosseumAudio.effect`): 72 of 121 snd_se effects, 650 of 655
      battle, all 201 cries are one-shots and now hear their vibrato /
      sweeps / ADSR; the rest keep round 14's head + loop mix.
- [x] **Sample memory** (`MusicEngine.lua`): FFI int16 with the JIT on,
      lazy Lua numbers with it off.
- [x] **Played in the real app** (re-import through the launcher, then
      the story stepped from 1002 with F6): M1_out's script asks for
      Phenac's song at 1003, native 153 runs 3 times on the way to 1005 and
      the song plays on (JIT on and PHONE=1).
- [ ] Not done this round: the summary picture, the bag's tab icons, the
      P*DA diffs, the mart, the PC, The Under's battles (PLAN: round 17).

### Measured (desktop, the user's CISO)

| What | Result |
|---|---|
| import in the real launcher (cacheVersion 15) | 40.4 s |
| render, JIT off, 60 s offline (r15 -> r16) | Phenac 1.8 -> 2.5 %, battle2 3.2 -> 3.8 % of a core (reverb ~0.3 %, longer tails: peak voices 18 -> 24) |
| render, JIT on, battle2 | 0.5 % of a core (tables or FFI alike) |
| decoded samples kept, Phenac 60 s | r15 19.8 MB (2.48 M Lua numbers) -> JIT off 10.1 MB (lazy), JIT on 5.0 MB (int16) |
| Phenac in the real app, thread | JIT on 0.28-0.34 %, PHONE=1 1.2-2.0 % of a core (max 11.8 ms per 64 ms chunk while new samples decode) |
| underruns in the replay | 2-3 over the stop / restart and the F6 scene loads (main-thread stalls), 0 while standing |
| menu effects through the synth | 0.3-3.3 ms each (first play) |

- Tests: `tests/colosseum_round16_test.lua` (28 checks: the laws found by
  shape in an invented executable, the helpers, the squared law, the
  controller ADSR, sweeps, curves, PlayMacro, effects one-shot / held,
  reverb, the engine's storage modes). The other colosseum tests pass; the
  launcher / importer tests have the same 4 failures as round 15.

## Round 15 (2026-12-12) - music from the disc, the summary's pages, the bag's actions

- [x] **The song mapping** `src/colosseum/SongImport.lua` (cacheVersion 14,
      one pcall'd line in `FieldImport.finish`): read from the music call
      (start.dol 0x80165A44): the sound table's byte +0x03 indexes common_rel's
      BGM file table (r13 - 0x79EC); `colosseum_music.lua` = 79 song rows
      (game id -> song file + MusyX song id + group) + 119 effect rows the
      music call can start. M1_out's `104 (3, 0, 127)` = Phenac's song.
- [x] **Songs + sequencer** `src/colosseum/MusyXSong.lua`: tracks, region
      rows and loops (-2 / -1, jingles' tick-0 end rows), events (notes,
      controllers, programs, delta-only gaps), pitch / mod wheel streams,
      tempo table, channel map; the sequencer fires events per song tick.
- [x] **Synth** `src/colosseum/MusyXSynth.lua`: the song group's pages /
      drum pages / MIDI setups, pool ADSR tables / keymaps / layers; voices
      run their macros in real time (ADSR, ADSR from controllers 20/22/23/24,
      key off, vibrato by the mod wheel, envelopes, key groups, sustain pedal,
      pitch wheel), stereo 32 kHz, 64 voices.
- [x] **Engine + thread** `MusicEngine.lua`, `MusicThread.lua`,
      `ColosseumMusic.lua`: chunks of 2048 frames rendered ahead in a
      love.thread (the thread mirrors the main state's JIT), one
      QueueableSource; no thread -> main-thread budget. Natives 104 (play;
      same id = volume only), 109 (volume fade); `field/FieldSound15.lua`:
      105 (ambient loops, volume), 106 (stop an id), 153 (stop the last
      ambient); a room load stops the last room's looping effects.
- [x] **Summary** `SummaryImport.lua` (species types / abilities / growth,
      the type / ability / nature tables) + `field/FieldSummary15.lua` (+
      anchored lines in `FieldPartyActions.lua`): info page types, ability +
      description, nature line, EXP / next / bar; moves page (0x56): type, name,
      PP, power, accuracy, description, a move cursor; ribbons (0x58); left /
      right change the page, the page picture follows.
- [x] **Bag actions** `field/FieldBag15.lua` (+ anchored lines in
      `FieldBagWindows.lua`): the use / give / toss / cancel rows as the
      game's callback places them (bottom-aligned, greyed for key items); give
      makes a held item.

### Measured (desktop, the user's CISO)

| What | Result |
|---|---|
| import (harness, cacheVersion 14) | 50.5 s (r14: 48.7 s) |
| import in the real launcher | 50.9 s |
| all 78 songs, 8 s each (scratch sweep) | 0 errors, 76 sound (null_bgm silent by design, stand2 starts after ~10 s) |
| render, JIT off, 60 s of song (offline incl. capture) | Phenac 1.8 %, Pyrite 1.3 %, Agate 2.0 %, battle2 3.2 % of a core (peak 56 voices) |
| Phenac in the real app, JIT on | thread 0.24 % of a core, max 0.8 ms per 64 ms chunk, 0 underruns |
| Phenac in the real app, PHONE=1 (JIT off) | thread 1.0-1.3 % of a core, max 1.5 ms per chunk, 0 underruns; samples ready in 158 ms (2.48 M samples decoded) |
| latency of a new song | samples decoded (31 ms JIT on / 158 ms off) + 6 chunks |

* **Music is synthesised live in a thread** (not pre-mixed: a 2.5-minute
  song would be ~19 MB of PCM).
* **Played in the real app** (r15/app field_steps_r15, PHONE=1 and not):
  Play -> M1_out at story point 1005 -> `0x3 -> watercity_song (song 1)`,
  250 chunks queued over ~16 s, no underrun; the fountain's ambient (105,
  0x2C) loops.
- Tests: `tests/colosseum_round15_test.lua` (50 checks: song parse, events,
  wheel stream, loops / end, delta-only gaps, tempo; pages / layers / ADSR
  tables / setups; voices: ADSR, key off + release, pedal, unknown program;
  the player and the engine; song rows; species extras, EXP rules, rolled
  values; bag action entries). The other colosseum tests pass; the launcher
  / importer tests have the same 4 failures as round 14.

## Round 14 (2026-12-12) - sound effects from the disc, the party's actions and the summary on their windows

- [x] **Sound at import** `src/colosseum/SoundImport.lua` (cacheVersion 13,
      one pcall'd line in `FieldImport.finish`): the seven MusyX banks
      (common.fsys `_sdir / _proj / _pool` + `sound/<bank>.samp`) into one
      `colosseum_sound/<bank>.bnk` each (the samples stay DSP-ADPCM), the
      game's sound table (common_rel through the DOL global r13 - 0x7874,
      found in the sound call 0x80166A28) -> `colosseum_sound.lua` `ids`,
      78 songs kept under `colosseum_sound/songs/` for the sequencer.
      Counted at import: 742 samples, 2,482 macros, 1,167 effects, every
      effect's macro present, 1,235 sound-table rows used.
- [x] **MusyX** `src/colosseum/MusyX.lua`: sdir rows + ADPCM records, the
      DSP-ADPCM decoder, proj sfx groups, pool macros (commands read low byte
      first per big-endian word), an effect's macro -> a voice timeline
      (start / stop sample, set / add / random note, volume select, scale,
      envelope / fade-in, waits incl. "until the sample ends", play macro,
      loops incl. endless ones, goto), the mix (linear resampling by note and
      rate, 32 kHz mono 16-bit). Vibrato, pitch sweeps, ADSR tables, reverb /
      surround selects are not rendered (listed in FORMATS.md).
- [x] **The player** `src/colosseum/ColosseumAudio.lua`: game sound id -> row
      -> bank -> effect -> rendered once into a SoundData -> a static Source
      (a looping effect: head + looping body); samples decoded the first
      time an effect needs them; every call counted and logged.
- [x] **Wired**: the window sound sets (FieldMenuFlow's counted sounds now
      play: open 0x27, close 0x28, cursor 0x23, decide 0x24, cancel 0x25),
      the P*DA's 0x448 (FieldGadget), script native 95 (sound effect) and
      native 104 (music: logged with its song row) in
      `field/FieldSound14.lua`, the action window's / summary's own sound
      sets (FieldPartyActions).
- [x] **Party actions** `field/FieldPartyActions.lua`: A on a party member
      opens window 0x6B (its four rows' labels from their message ids); the
      switch row swaps two members; the summary row = windows 0x53 + 0x54
      (full-screen frame, the info page: trainer name / number, the six
      stats, the labels from their message ids, the level line); up / down change the
      POKeMON.

### Measured (desktop, the user's CISO)

| What | Result |
|---|---|
| import (harness, cacheVersion 13) | 48.7 s (r13: 43.7 s); sound adds 10.3 MB (9.5 MB ADPCM + songs 0.8 MB) |
| import in the real launcher | 67.8 s (worker thread) |
| ADPCM decode, LuaJIT | 50-90 M samples/s (the whole effect bank 2.9 M samples in 42 ms) |
| ADPCM decode, JIT off (phone proxy) | 16 M samples/s (whole effect bank 182 ms; one menu sample < 1 ms) |
| render one effect, JIT off | 0-2 ms (menu sounds), all 121 field effects 0.8 s |
| first play in the real app (decode + render + Source) | 0.1-0.7 ms per menu sound, 1.4 ms for 0x448 (two voices) |
| decoded PCM instead (not chosen) | 3.5x the ADPCM: ~33 MB for the effect banks + 12.8 MB music |

* **ADPCM in the cache, decoded on first use** (not PCM): 3.5x smaller, and
  decoding is a few ms per effect even with the JIT off.
* **An effect is rendered, not voiced live**: the macro's timeline is mixed
  once into one SoundData (cheap on Android: one Source per effect, no
  per-frame mixing in Lua). Infinite loops render a head + a loop.
* **Played in the real app** (r14/app field_steps_r14: launcher -> import ->
  Play -> M1_out -> menu, P*DA, party, action window, summary, bag, close):
  0x27 x4, 0x23 x4, 0x24 x3, 0x28 x4, 0x25 x1, 0x448 x1, no failure; the
  room's music request (native 104, id 1) maps to a song row (song 3).
- Tests: `tests/colosseum_round14_test.lua` (29 checks: sdir, ADPCM decode
  incl. predictor + clamp, proj / pool, command byte order, timeline, mix
  length / gain, endless loop within the step cap, .bnk round trip, index,
  the player's path, song rows, unknown ids, action rows, value boxes). The
  other colosseum tests pass; the launcher / importer tests have the same
  4 failures as round 13.

## Round 13 (2026-12-12) - the P*DA fills the screen, the bag on its window, the sound banks scoped

- [x] **User correction: the open P*DA fills the screen** (the user's
      reference frame of the real game). `field/FieldPdaScreen.lua`: the
      device's clip + dolly as before, then the eye moves on into the
      device's main screen until it covers the view (FieldGadget's focus,
      cover not fit, 0.25 s) and the page is drawn full screen: the screen's
      green as the backdrop (+ faint scan lines), window 0x71 (title bar:
      the title's message from native 27's own store, in its RGB 0, 255,
      0; the B button + caption), 0x72's entries laid out by story flag
      0x3F0 (0x8004A47C: without it the Strategy Memo is not shown, e-mail
      and Cancel move up; entries and arrows at the slot's y - 6), an arrow
      after every entry, the rings on the chosen one, the trainer card
      (0x97: portrait, name, IDNo., money, coupons, play time from the field
      state), the bottom lines and the description line (0x9A). Leaving =
      native 28's fade to black (0.8 s), then the field menu runs again.
      Side by side with the reference: title bar, card, rows' heights,
      description and bottom lines match; the entries' column sits ~19 px
      further right than in the reference (element x 69 is the data's; the
      reference is a 240 x 180 capture).
- [x] **Trainer card state** (`field/FieldCard.lua`): a trainer ID (drawn
      once, kept), the play time (the field's frames, kept), in its own small
      save file; money grouped by commas.
- [x] **Sprite rows whose rectangle does not fit their texture borrow the
      window's atlas that holds it** (row 480: the P*DA bar names the PC
      box's texture; the bar is the top of the P*DA's own atlas): read from
      the cache's texture sizes at run time.
- [x] **Message control codes 0x38 and 0x53 take one argument byte**
      (`MsgTable.lua`, cacheVersion **12**): a disc-wide survey of every
      message table (168) - misread strings 886 -> 614 (the rest are
      Japanese leftovers); the card's labels and values decode whole.
- [x] **menu_037 imported** (`UiAssets.ARCHIVES` + pcbox_poke_box: 46
      sprite rows, the PC box's art).
- [x] **The bag on window 0x59** (`field/FieldBagWindows.lua`): native 16's
      windows - the list panel, the cursor bar on the chosen row, the pocket
      strip, the title box with the pocket's name, the description box; an
      item's actions on 0x5A.
- [x] **Audio scoped**: the sound banks are MusyX (pool / proj / sdir per
      bank in common.fsys + the `.samp` files). The sample directory reads
      as 32-byte rows ending at id 0xFFFF (77 effect samples, 210 music
      samples; the last sample ends where the `.samp` file ends); samples
      are DSP-ADPCM with a coefficient record each. Not decoded yet.
- [ ] The bag's tab icons, the item action menu's other rows, the mart
      (native 26: windows 0x59 / 0x5A / 0x60-0x62 / 0x83 / 0xE4), the party
      / summary windows (0x53: a full-screen window), PC (scene 0x391),
      audio playback, The Under's sight battles, battles.

### Measured (desktop, LuaJIT, 1024 x 768)

| What | Result |
|---|---|
| import, harness | 43.7 s, 8,566 files (uiTextures 50) |
| import, real launcher (fresh save dir) | 44.7 s |
| draw, P*DA page (real app, 120 frames) / field | 1.85 / 1.53 ms average |

### Checked

- `tests/colosseum_round13_test.lua` (new, invented data, 21 checks):
  0x38 / 0x53 argument bytes on a made-up table, the card's strings and
  clock, the entries' layout with and without the flag, a sprite borrowing
  the window's atlas (once), flag-0x10 rows, the bag window's roles.
- The other colosseum tests pass (round 12's included); the launcher /
  importer tests have the same 4 failures as before this round.
- Harness strips on the virtual 60 Hz clock (device -> dive -> page, cursor,
  Snag List page, leave, back; flag 0x3F0 set and unset; the bag and the
  action menu) and the real app by real keys (launcher -> import -> play ->
  M1_out -> menu, P*DA, page, Snag List, leave, POKeMON, ITEMS, close).

## Round 12 (2026-12-11) - the field menu on its own, the device for the P*DA only, trainers' POKeMON

- [x] **User correction: the field menu is not inside the 3D device.** The
      field menu's code is in start.dol (0x8000D710; round 11 thought a
      REL): it runs window 0x41 at its own place (the right edge) over a
      half-dimmed field and, by the chosen index, calls the party menu
      (0x8001BDF4: 2D windows only), switches to scene 0x392 (the P*DA:
      archive pda_menu, whose script calls native 27 - the only code that
      loads the device pda_00) or scene 0x38F (ITEMS: archive pocket_menu,
      no model). So the device appears only for P*DA, after the choice: the
      menu window's close (animation 7) plays while the device's clip runs
      from frame 0, the P*DA's windows come after the clip; leaving the
      P*DA runs window 0x41 again (its open animation). `field/FieldMenuFlow.lua`
      does that; `FieldGadget.MODE` defaults to "pda" ("all" kept as an
      option); `FieldWindows` runs an animation's first command in its first
      frame (no one-frame flash).
- [x] **The field's half-dim from the code**: 0 -> 50 over 20 frames
      (multiply by 255 - 255 v / 100), held under every page, back to 0 on
      leaving.
- [x] **Menu sounds from the code** (counted, no audio yet): the window
      code plays the open / close / cursor / decide / cancel ids of the
      sound set picked by the window row's byte 0 (common_rel's sound-set
      table; window 0x41 = set 1).
- [x] **common_rel's tables by the DOL's globals** (`RelModule.lua`,
      `ColosseumTables.lua`, cacheVersion 11): the prolog's relocations name
      the DOL global each table is stored in; read: sound sets (8),
      trainers (820 rows: name id, first POKeMON row), trainer POKeMON
      (5,510 rows, 3,355 kept: species, level, nature, ability slot, moves),
      battles (566: the sides' trainers - native 102's id), scenes (196: id
      -> archive).
- [x] **A story battle names its opponents** (`field/FieldTrainers.lua`):
      native 102 (battle id) -> trainers -> POKeMON; the battle note says
      who and with what (battles are still not ported).
- [x] **Party page on window 0x63** (`field/FieldPartyWindows.lua`): the
      members at the game's six slot rectangles, the prompt on its line in
      the bottom frame (the frame's sprites from the rows); slot contents
      still the round-9 pieces. **Message box = window 0x40** (natives 7 /
      54 / 182 / 224 run it): its rectangle replaces the round-9 one.
- [ ] Bag / mart (both scene 0x38F, pocket_menu's script), PC (scene 0x391,
      pcbox_menu: has a 3D model, savor), summary as windows; the party's
      slot callbacks and action windows (0x6B / 0x6C / 0x6D / 0x108 /
      0x10F); The Under's hideouts: M4_subway_B2_1 has four behaviour loops
      but no sight battle fired at the story point tried (native 172 is
      unhandled in its loops); carried GLES2 / fog / material / audio /
      native 97 / casino ids; no phone run (no device or emulator attached).

### Measured (desktop, LuaJIT, 1024x768)

| What | Result |
|---|---|
| import, harness | 41.6 s, 8,565 files (+ colosseum_tables.lua) |
| import, real launcher | 46.5 s |
| draw, field / field menu / P*DA device / party (JIT on) | 1.25 / 1.36 / 1.35 / 1.28 ms average |

### Checked

- `tests/colosseum_round12_test.lua` (new, invented data, 32 checks): a
  made-up REL (prolog relocations -> globals -> tables + counts), the
  tables (sound-set columns, trainer / POKeMON / battle / scene rows, empty
  rows skipped), the flow (dim ramp and shade, open / move / decide / close
  / cancel sounds, the window's second run), the gadget default.
- The other colosseum tests pass; the launcher / importer tests have the
  same four failures as before this round (not Colosseum's).
- Harness strips on a virtual 60 Hz clock (open, P*DA in / out, party,
  bag) and the real app by real keys (launcher -> import -> play -> M1_out
  -> menu, P*DA, back, POKeMON, ITEMS, close).

## Round 11 (2026-12-11) - the game's menu windows, the mayor's scenes, sight lines, moves + gifts

- [x] **The menu system as data** (`UiLayout.lua`, cacheVersion 10;
      `field/GameWindows.lua`): start.dol's sprite getter sits beside three
      more getters of the same shape: ANIMATIONS (12-byte commands), ELEMENTS
      (28-byte rows: sprite, screen rectangle, alpha, message, next) and
      WINDOWS (first element, position). Imported whole; the runtime draws
      a window by its rows and runs the game's animation interpreter.
- [x] **The field menu = window 0x41** (`field/FieldWindows.lua`): frame and
      four buttons from the rows, in the game's order (POKeMON, P*DA, ITEMS,
      EXIT - the port had ITEMS second), text centred and coloured as the
      button callback does, opening / closing / cursor animations 1 / 7 /
      0x10 / 0x15 from the controller code. Drawn on the gadget's screen
      (MODE "all") or at the right edge (MODE "pda": the game's).
- [x] **The P*DA page** = windows 0x71 (top bar, X Search / B Cancel),
      0x72 (Snag List, Strategy Memo, the player's e-mail, Cancel: the
      game's order), 0x97 (side panel, Wes's picture), 0x98 / 0x99 (row
      markers), 0x9A (rule lines). **Snag List** (0x2B-0x31: header PKMN /
      TRAINER, empty in a new game) and **Strategy Memo** (0x35-0x3A, 0x96,
      0xA1: the party's species from the disc's names, the L / R / C
      prompts) open from it. E-mail: a note (its windows not read).
- [x] **The mayor's scene**: its trigger is the mayor's house's own loop
      (M1_houseA_1F main function 5: with flag 2468 clear it runs the
      meeting, then sets it; with milestone 1001 and not 1002 the Miror B.
      raid). Round 9 had looked at the stadium (M1_gym_1F). Both played by
      walking in through the M1_out door (22 + 22 message pages); natives 3
      / 6 (threads) added for it.
- [x] **Trainer sight lines live**: the character rows' behaviour function
      (+0x10, now imported) runs as a thread for each shown character; the
      Pyrite building's and cave's trainers spot Wes, lock, walk up and
      talk (M2_building_2F two trainers, M2_cave_1F_1 one).
- [x] **Battle groundwork** (`ColosseumBattleData.lua`): the move table
      (354 rows: priority, PP, type, target, accuracy, effect chance,
      contact, power, effect, name, description id; all eight starter moves
      match their Gen 3 values) and the six gifts of native 217 (k = 1 / 2
      are the new game's two; 3-6 one POKeMON each, level-up moves);
      native 217 now gives the real gift. Trainer rows: 0x34 bytes with the
      trainer's name id at +0x10 (found; their POKeMON not).
- [x] Message box: four-line pages grow the box (Miror B.'s lines spilled).
- [ ] Party / bag / summary / mart / PC / options / name entry as windows;
      menu sounds (the field menu's input is not in the DOL); The Under's
      hideouts; trainer POKeMON; carried GLES2 / fog / material / audio /
      native 97 / casino ids; no phone run (no device or emulator attached).

### Measured (desktop, LuaJIT, 1024x768)

| What | Result |
|---|---|
| import, harness | 49-54 s (round 10: 42-47, machine shared); +0.6 MB layout file, +battle file; 8,563 files |
| import, real launcher | 56.2 s |
| field draw, field menu open (gadget + window 0x41, JIT on) | 2.1 ms draw (round 10b: ~1 ms; the layout's first load ~10 ms once) |
| scenes | mayor 15.5 k frames, update 0.05 ms / draw 0.6 ms average |

### Checked

- `tests/colosseum_round11_test.lua` (new, invented data, 33 checks): a
  made-up executable's getters / r13 / tables, window walk, choices, bounds,
  the interpreter (curve 3, fades, loop), the move table beside a decoy
  run, gifts from made-up code (order by the switch's calls, the field
  setter).
- The other colosseum tests pass; the launcher / importer tests have the
  same 4 failures as the baseline (identical lines).
- Field harness `r11/fh`: steps_win11 (old vs new menus, MODE all / pda,
  open and cursor strips, P*DA and pages), steps_cut11 (DOOR=, SIGHT=);
  real app `r11/app` field_steps_r11 (launcher -> import -> Play -> menu,
  P*DA, Snag List, Strategy Memo by real keys).

## Round 10 (2026-12-11) - the P*DA gadget, the game's sprite rectangles

- [x] **The 3D gadget** (`MenuGadget.lua` at import, cacheVersion 9;
      `field/FieldGadget.lua` at run time): pda_menu's `pda_00` - the P*DA
      device - kept a second time as a skinned model with its one 29-frame
      clip, its camera (with the eye's dolly path) and lights. It unfolds
      over the dimmed field when the field menu opens (MODE "all", the
      user's request; MODE "pda" = the game's: only the P*DA), the menu
      slides in once the clip has ended, page changes dip the menu, closing
      plays the clip backwards under a 0.8 s fade to black.
- [x] **From the game's code** (start.dol, native 27): the clip's rate
      (1.0: 60 frames a second), the wait for the clip before the menu
      takes input, the camera (the scene's own: eye 0, 0, 133 -> 71 along
      its path, ~41.5 degree field of view), the lights, sound effect 0x448
      (counted, no audio yet), the leave fade (kind 3, 0.8 s), the P*DA's
      three pages (their text: pda_menu). Reconstructed: the dim, the
      backwards close, the page dip, the P*DA page's layout.
- [x] **The P*DA page**: P*DA in the field menu opens it (e-mail, Snag
      List, Strategy Memo, CANCEL); the pages themselves are notes.
- [x] **The sprite table** (`UiSprites.lua`, `field/FieldSprites.lua`):
      the DOL's ~980 sprite rows (texture, sprite id, rectangle) in the
      cache; 13-14 of the menus' 18 named pieces now use the game's exact
      rectangle (the summary's "INFO" label comes back whole, the heal
      machine's panel is the right piece); the field menu's frame, the
      bag's panel and header and the world map stay round 9's islands.
- [x] **The natives table** (FORMATS.md): one row per native (function,
      argument types); the arguments' int / float types match what the
      scripts were seen to pass.
- [ ] Menu LAYOUT and MOTION: still the port's (which sprites a menu
      draws and where is the next read: the sprite ids are now known).
- [ ] Item icons: not on the disc as menu textures (all 49+ atlases
      looked at); no icon column found in the item table.
- [ ] PC box, options, name entry, the P*DA's pages; the mayor's scene
      trigger; trainer / gift / move tables: not reached this round.

### Measured (desktop, LuaJIT, 1024x768)

| What | Result |
|---|---|
| import, harness | 42-47 s (round 9: 43-50); +1 skinned model (35 joints, 2,349 vertices) + 1 clip, 9 more atlases (+0.3 MB), the sprite table (~970 rows); 8,562 files |
| import, real launcher | 47.3 s |
| gadget pose + render into its canvas | 0.10-0.18 ms while the clip plays; nothing while it holds (one canvas, drawn again only on a pose / size change) |
| field draw, gadget open (JIT on) | 0.73-0.97 ms CPU (menu closed: 0.73-0.81) |
| GPU memory | one RGBA canvas at the menu space's size (~2.8 MB at 1024x768) + the gadget's one 512x512 texture |

### Checked

- `tests/colosseum_round10_test.lua` (new, invented data, 36 checks): sprite
  rows (texture, id, rectangle, flags, rejects), the table finder (start,
  gap, minimum), the cache file (named rows only), piece snapping (one-
  sprite island, several-sprite island, by id, DISABLE), the camera path
  (by length, clamped, the eye over the clip), the gadget's states (open,
  rate, wait, page dip, backwards close, callback, released model).
- The other colosseum tests pass; the launcher / importer tests have the
  same 4 failures as the baseline (identical failure lines).
- Field harness `r10/fh`: steps_gadget10 (open / close strips, every page
  in MODE "pda" and "all"), steps_menus10 (every menu: round 9 islands vs
  round 10 sprite rectangles, 15 pairs); the real app `r10/app` (launcher
  -> import -> Play -> M1_out; field menu, party, summary, bag, P*DA, close
  by real key events).

### Round 10b (2026-12-11) - the gadget as the menu's focus

- [x] The device fills 80% of the menu space (the game's camera path and
      field of view, the eye moved in; the game's own framing measured:
      ~40% of the height), the field dimmed to 82% black with the clip.
- [x] The field menu and the P*DA page are drawn ON the device's main
      screen (measured from a read-back of the open device); the party /
      bag / summary: the camera moves onto that screen, the page sits on
      its green.
- [x] First open: the gadget warms up over the first field frames (~10 ms
      in total); the real app's worst frame during the first open: 17.7 ms
      (vsync; round 10: frames of 230+ ms).
- [x] The money bar: a dark fill inside the bar and the amount in white
      (it was dark text on a see-through bar).
- Real app `r10b/app` (launcher -> import 37.7 s -> Play -> M1_out, field
  menu / party / summary / bag / P*DA / close by real keys); harness
  `r10b/fh` steps_gadget10 (M1_out). Tests: as round 10 (no new failures).

## Round 35 (2026-12-13) - particles, the seated rider, the battle camera found, the lab's floors (partly)

- [x] **Particles from code** (`Ps35.lua`): the GPT1 bank load (0x8016A17C,
      versions 0 / 0x40..0x43), the generator descriptors (0x80173718),
      emission (0x8017424C), a new particle (0x80169B40) and the program
      interpreter (0x8016F500, 65 opcodes of the jump table 0x8036BFE0, the
      same operand sizes). Import (`Ps35Import.lua`): 21 move banks' particle
      parts and the bike effect (91,296 bytes), cacheVersion 35, re-import 65 s
      in the real app's launcher. Checked: the bike bank (13 descriptors) and
      three move banks ran with 0 unknown opcodes (31,299 opcodes, 2,048
      particles, 44 generators in one battle).
- [x] **Moves' particles** (`battle/Ps35Battle.lua`): CONFUSION's bank in
      battle 397 (harness, started by id: test set-up) - up to 600 particles,
      0.1-1.1 ms per frame to run and draw. The draw is RECONSTRUCTED
      (texture x primary colour, alpha blend): colours are duller than the
      game's TEV.
- [x] **The bike's dust** (`field/Bike35.lua`): the rider's bank on the real
      app's journeys (357 particles on one journey), a dust trail behind the
      bike.
- [x] **Wes seated on the bike** (`Robj35Import.lua`, `field/Rider35.lua`):
      the riders' RObjs (bike_pokemon 7 constraints, bike_hizuki 5): his
      root bone follows the seat joint; without it the clips (which key the
      bone's translation to 0) left him about four units off the seat, legs
      hanging (round 34). Harness before / after: rest vs clip vs clip +
      constraints from three sides; real app: two journeys (rows 11 / 12).
- [x] **The battle camera found** (structure in `FORMATS.md`): the battle
      effect sequences drive it (0x801DBCCC -> 0x801D30BC: camera
      animations at the acting POKeMON, or procedural shots from a mode mask,
      0x801D4FB8 / 0x801D349C / 0x801D44C4). **Not ported.**
- [x] **Real app (no seed, no teleports, no story setting, no editing)**:
      from d34j_s13 the lab -> the Outskirt Stand (GREAT BALL x2, POKe BALL
      x10), Pyrite's heal, back to B3 (the journey both ways); battle 397
      (ODLOW, sight) won in 5 turns; a second heal trip with journey shots.
      Not reached: B3's east part (the arrival side does not connect),
      B1's lift 151 corridor (Wes stopped at 124, -170), B1's sight zones
      (stopped at z -8.8 and short of 252..291). Aids: 0.
- [x] **Driver**: a level-aware planner (cell + height band nodes, same-level
      shortcuts); the journey shot inside the map step.
- [x] Tests: `tests/colosseum_round35_test.lua` (29 checks, invented bank and
      skeleton); the 53-test Colosseum / launcher list: the same 4 launcher
      failures as round 34's baseline, nothing new.

## Round 36 (2026-12-13) - the battle camera ported, real battles with it

- [x] **The battle camera from code** (`battle/BattleCam36.lua`): the camera
      module's orbit (type 7: base, target offset, height / distance /
      yaw, four tweens, the eye tween driving h / d / yaw) and camera
      animations (type 8: rate 0.5, scale / RotXYZ / mirror / position);
      0x801D30BC (the animation branch and the procedural branch's mode
      mask), 0x801D4FB8, 0x801D4DA0, 0x801D349C (kinds 0-5, 0x801D3F7C),
      0x801D44C4 (fov, profiles, the two-segment zoom timelines,
      0x801D2B4C, 0x801D49D8), 0x801D2D28 (target follow, zoom counter),
      the idle camera 0x801C2D80. Structure in `FORMATS.md`.
- [x] **Import** (`Cam36Import.lua`, cacheVersion 36): 1,091 sequence heads
      (133 camera animations), 527 .pkx motion-row sets, 136 small-data
      constants, the zoom tables (8 + 13 rows). Re-import in the real
      app's launcher: 65.1 s (80.5 s with Robj36Import's scan).
- [x] **Harness before / after** (battle by id, test set-up): round 35's
      fixed view vs the ported shots in battle 397 and the shrine's 525
      (the fixed view faced a wall there; the shots follow the battlers).
- [x] **Real app, no seed / teleports / story setting / editing**: from
      round 35's last checkpoint d35e_s02 (lab B1): out of the lab, the
      journey to Pyrite, the street rows (talks only: already beaten), the
      building's heal; then the building's 3F rematch trainers 119, 123,
      121, 125 and the cave's 136, 138, 145, 147 - 8 battles won, 0 lost,
      aids 0. 120 camera shots logged (56 move sequences, 25 camera
      animations, 39 shots without a sequence: faints and the idle
      camera); 31 of them with live move particles (up to 603). Healing
      only at the building's machine. Checkpoint d36c_s09.
- [x] **RObjs of every model** (`Robj36Import.lua`): 909 models, 2,207
      links imported; applying them in general breaks the trainers' poses
      (pkx_ken_a1, harness pictures), so `field/Robj36` is OFF.
- [ ] Not done: the lab past B1's key door (B2 box 29, B3's east side,
      battles 386 / 389 / 398-404, the boss); trainer win / lose motions;
      0x800ED1CC (a character animation update, not an effect table); the
      tornado orbit (read, not ported); the particle blend; storage panel,
      glyph, coupons, 0xF139.
- [x] Tests: `tests/colosseum_round36_test.lua` (47 checks, invented
      constants / rows / bytes); the 54-test Colosseum / launcher list:
      the same 4 launcher failures as round 35's baseline, nothing new.

## Round 37 (2026-12-13) - the Shadow POKeMON Lab: the key, the DNA samples, the lock; the battle's events

- [x] **Why the lab stopped Wes** (from the room data and scripts, checked by a
      reachability pass over the collision): B1's corridor to lift 151 is a
      one-way airlock - .ccd object 33 (native 118 group 32, a press-A plane
      "does not open from this side") and object 8 (door 89); only room
      function 20 on its north side opens them. B1's z -8.8 stop is door 90
      (key 511). The ways on: B3's 153 side reaches the t8 stairs -> B2's
      closed corner (box 29); B1's analyzer room only by B3's lift 156; B2's
      boss side behind door 91 (the DNA lock).
- [x] **The DNA samples and the lock from start.dol** (`Lab37Import.lua`,
      `field/Lab37.lua`, cacheVersion **37**, re-import 67.8 s in the real
      app's launcher; 18 sample items, the 3 x 3 grid): native 203 (box
      contents), 205 (sample -> POKeMON), 204 (the lock scene 0x387: the lock
      screen 0x80087C64's rules ported; its picture RECONSTRUCTED as a 2D
      panel), 207 (no-op).
- [x] **Battle events from code** (`battle/Cam37Battle.lua`): the kind-4
      sequence table (0x803727C8) and every caller with a constant number;
      the ball rows (0x80367AF0); the send-out plays the ball's OPEN (a
      camera animation) then OUT (round 36 played IN, which is the recall);
      at the end the foe trainer plays wzx_lose (motion 10) when the player
      won, wzx_win (motion 5) when he lost (0x8020B330).
- [x] **Rates** (`field/Event34.lua`, `field/FieldEventCam.lua`, anchored
      lines): event-room clips (native 115), light sets (191) and native 42's
      camera animations run at 0.5 per 60 Hz tick (r2 - 0x5550 / - 0x5598 /
      - 0x5F70); they ran at 1.
- [x] **The tornado** (`Ps35.lua`, anchored): shape 2 starts the orbit and
      0x801723C4 moves it (helix round the generator, tilted to its axis).
- [x] **Real app, no seed / teleports / story setting / editing** (from
      d36c_s09 -> d37a / c / d / e / f): the cave back to Pyrite's heal, the
      journey to the lab, B1 -> B3 (153) -> t8 -> B2: box 29 (DOWN ST. KEY),
      B1's key door (2799), the three DNA SAMPLE boxes (71 / 72 / 73), the
      analyzer three times (BAYLEEF, SLAKOTH, SUDOWOODO), B2's lock solved
      from those printed names (2637, door 91). Battles: 397 (a rematch the
      floor started), 392, 386, 389, 398, 402, 393, 394, 199 won; 394 lost
      once (one POKeMON left) and played again from the checkpoint before it.
      Snagged: MURKROW, FORRETRESS, ARIADOS, GRANBULL, VIBRAVA; HITMONTOP
      (199) fainted after a missed throw. Heals: four trips to Pyrite's
      machine; two in-battle item uses by the player logic. Aids: 0
      teleports, 0 story / stat / item edits; the retry after the loss.
- [ ] Not reached: B3's east side (fn 9 scene, boxes 30 / 31 / 59), battles
      395 / 396 / 399-401 / 403 / 404 / 200 (alternates of the zones played),
      the lab's boss; RObj evaluation order; the particle blend; type-4
      commands; storage panel, glyph, coupons, 0xF139.
- [x] Finding: after the lost battle the port left Wes in place with the
      party healed (not the game's game-over path) - not used, to be read.
- [x] Tests: `tests/colosseum_round37_test.lua` (21 checks, invented grid /
      code words / generator); round 8's camera test follows native 42's
      rate; the 55-test Colosseum / launcher list: the same 4 launcher
      failures as the baseline, nothing new.

## Round 38 (2026-12-13) - the lab's east side and EIN; the whiteout re-read; the intro order and native 191 from code

- [x] **The lab's east side in the real app** (no seed / teleports / story
      setting / editing, from r37's d37f_s16): Pyrite's heal, B2's t3 -> B3
      157, box 31 (30 / 59 show only after the boss: need 2642), the fn 9
      zone -> EIN's scene and battle 405 (a double; foe: a Shadow RAIKOU
      Lv40 and four POKeMON Lv46-48).
- [x] **Battle 405**: lost once (d38a: the whiteout below); won once after
      buying five HYPER POTIONs at Pyrite's mart (d38c: 11 turns, five
      potions used) - but with no ball in the bag the player logic does not
      spare a Shadow POKeMON and RAIKOU fainted (not used as the story
      line); with 4 GREAT + 5 POKe BALLs bought at the Outskirt Stand
      (d38e) eight throws missed RAIKOU and the battle was lost; with a
      stricter throw rule (d38g: one throw a turn, at a quarter of its HP)
      five throws missed, RAIKOU (5 HP left) fainted from its own Shadow
      move's recoil, and EIN was beaten (16 turns). After it: boxes 30 / 59
      (flag 181 -> fn 4 sets 2644), back out to D1_out. RAIKOU is NOT
      snagged on any line. Aids: 0 teleports, 0 story / stat / item edits;
      three retries from the checkpoints before the battle.
- [x] **The whiteout is not missing** (round 37's finding was a misread
      log: its "press 1 from -32.9, -3.6" was Wes in the Outskirt Stand):
      0x8020DAD0 re-read - row byte +2, no POKeMON standing: flag 0xE05,
      money / 2, heal 0x801D0AFC(1), the characters' reset (0x8018DA88),
      the restart transition 0x80113FE8 (161's one-shot place, else state
      words 5 / 7 / 8); in the lab the place is still the new game's (2 /
      1 / 1: the Outskirt Stand). Played: d38a, money 10326 -> 5163, party
      healed, S1_shop_1F.
- [x] **The intro's send-out order from code** (`battle/Intro38.lua`): the
      sides in index order, side 0 = the player's (the setup's row entry 0
      and the battle end's getters): "Go!" and the player's POKeMON first,
      then the foe's. Played in battle 405.
- [x] **The handlers' +0x76 is a per-battle mode flag, not the side**
      (0x801C3FBC / 0x801F72B0, the 5-row mode table r13 - 0x78E4: two rows
      flagged); the per-side sign is the trainer record's +0x0F. The camera
      keeps round 36's foe = far until the battle's mode is traced.
- [x] **The lab's unknown native = 191** (a light set's clip: the alarm
      lights after flag 2643), handled in field rooms (`field/Round38.lua`:
      kept as scripts.light191, answers 0; not drawn); the HUD's "unknown
      natives" is 0 in the lab now.
- [x] Cache: the graphics agent's bump to **38** (no import of this round);
      re-import 70.4 s in the real app's launcher.
- [ ] Not done: RAIKOU snagged; B1's airlock (fn 20) and the next place; the DNA lock's 3D panel;
      the particle blend; type-4 commands; RObj order; storage panel,
      glyph, coupons, 0xF139.
- [x] Tests: `tests/colosseum_round38_test.lua` (17 checks: the intro
      queue, Field22.onLost on an invented field, native 191); the 56-test
      Colosseum / launcher list: the same 4 launcher failures as round 37's
      baseline, nothing new.

## Round 39 (2026-12-13) - the skinning's envelope model matrix (RAIKOU fixed), the catch formula from code

- [x] **RAIKOU's broken battle model: found and fixed from code.** Cause:
      the game multiplies every envelope matrix on the right by a matrix
      made from the PObj's owner JObj (0x801AAEA8 calls 0x80197A64: none
      for a SKELETON_ROOT owner, else inverse(x.world x x.inverseBind) x
      owner.world with x the nearest SKELETON / SKELETON_ROOT joint; FORMATS
      "THE ENVELOPE MODEL MATRIX"). The port never applied it. Under a
      scaled / turned / lifted skeleton root the inverse binds are relative
      to that root, so RAIKOU (root scale 1.59, turned 90 degrees, lifted
      11.6) was drawn 1.2x too big, off its bones (mean vertex-to-bone
      distance 18 vs 4 in the bind data) and every rotation turned it about
      the wrong pivot - the faint (a roll onto its side) pitched it through
      the floor (289 of 670 vertices below it, head at -16.7) and the camera
      ended inside its legs. Same fault: ENTEI (root scale 4.59: drawn 111
      units tall), LUGIA, GROUDON, BLAZIKEN, SNORLAX, URSARING, XATU,
      SCEPTILE, ... 157 of 527 .pkx models and 13 field POKeMON models
      change; characters, trainers and rooms do not. After: every sampled
      model stands on the floor in its idle (posed min y 0.0 +- 0.5, was
      -6.6..+5.4), RAIKOU and ENTEI lie on their sides at the faint's end.
      `Skin39.lua` (the matrix), 6 anchored lines in `HsdScene.lua` (baked
      into the bind-space vertices at import: exact while the joints from x
      to the owner are not animated). Not a texture / Shadow-aura fault:
      RAIKOU's materials are plain (15 textures, no aura material in the
      model; the battle draws no aura). pkx_raikou's DAT rest pose is its
      faint's last frame (pkx_rare_raikou's is standing; same mesh): the
      fix does not depend on the rest pose of the root.
- [x] **The battle camera's box from the posed vertices** (`battle/Box39.lua`,
      wraps Cam36Battle.handler; RECONSTRUCTED sampling: at a shot's start,
      every 4th vertex): the game grows the box from drawn vertices; the
      cached bind box no longer stands for a model whose bind space is not
      its standing pose. The faint shot of a class-0 model stays close (the
      shot distances are the size class's), but the eye is outside the model.
- [x] **The catch formula from code** (`battle/Catch39.lua`, 0x80213E94):
      integer odds floor(floor(rate x ball / 10) x (3 max - 2 hp) / (3 max)),
      status x2 (sleep / freeze) or x15/10, the integer square roots, four
      16-bit draws; all 12 balls' factors (NET, DIVE, NEST, REPEAT, TIMER by
      their rules). RAIKOU's Shadow catch rate is 15 (the table's +0x00):
      at 5 % HP a GREAT BALL catches 9.3 % of the time, a POKe BALL 5.5 %
      (the old float formula gave about the same: not broken; a simulated
      200,000 throws with the battle's own LCG match the odds). r38's 13
      misses had a 25 % chance; this round's 13 more about 30 %.
- [x] Cache **39** (this round: Skin39; graphics round 3's light clips came
      with it), then the online agent's **40**: re-imported in the real
      app's launcher (84.5 s, then 80.6 s).
- [x] **Played in the real app** (real keys, battle seeds not fixed, no
      teleports / story setting / stat, level or item edits; heals only
      the game's own and bought HYPER POTIONs), all from r38's d38e_s19:
      d39a (a status-first rule: PLUSLE switched in for THUNDER WAVE and
      fell to a critical hit before acting; 4 throws), d39b (throws from
      half HP, both members; 9 throws), d39c (to the Outskirt Stand for 4
      more POKe BALLs with the game's money, 926 -> 126; 13 throws), d39d
      (the same purchase, the throws logged with their odds: odds 13-19,
      b 31774-34952, each miss's first draw over b; 7 throws). Battle 405
      won all four times (14 / 17 / 19 / 19 turns); 33 throws, RAIKOU not
      snagged (a 9-12 % chance for no catch in 33 at these odds); RAIKOU
      fainted at its last HP in each. Aids: 3 retries from the checkpoint
      before the battle (counted), 0 teleports, 0 edits. The story line
      past EIN without RAIKOU: d39b_s08 (boxes 30 / 59, out to D1_out),
      as r38's d38g_s08. Not reached: B1's airlock (fn 20).
- [x] Screenshots (after / before): r38's d38g_cam36_b405_097_noseq_faint
      (before); after: scratch r39 shots_fh/raikou39_box_faint_072 /
      _143 (falling, lying on its side), shots_app/d39a_b405_1_snag_throw
      (RAIKOU in a normal turn), shots_m/mview_raikou_fix and
      mview_big_fix (RAIKOU / ENTEI / LUGIA / SUICUNE / HO-OH / GROUDON,
      idle and faint end), mview_chk_new (12 more models).
- [x] Tests: `tests/colosseum_round39_test.lua` (24 checks: Skin39's
      matrix on an invented joint tree, the catch formula on invented
      values, the posed box on an invented skin); all 49 Colosseum tests
      pass (round 38's list had no Colosseum failures; nothing new).
- [ ] Not done: RAIKOU snagged; B1's airlock (fn 20); the battle mode
      behind +0x76; the DNA lock's 3D panel; RObj order.

## Round 40 (2026-12-14) - RAIKOU's snag tried six more times (not caught); the thrown ball's own index; the story past the lab to Realgam Tower's first dome

- [x] **The thrown ball's own index and situation from code** (`battle/Catch40.lua`,
      `field/Round40.lua`, 1 anchored line in `FieldScripts.lua`): Battle19
      handed Catch39 a float bonus from a 4-item table, so a TIMER / NEST /
      NET / DIVE / REPEAT / LUXURY / PREMIER BALL was thrown as a POKe BALL.
      Now the item row's ball index (+0x1E) goes to the code's switch
      (0x80399FF4). TIMER (0x80214130) = byte(turn counter + 10), at most 40,
      where the counter is the getter 0x801F54A4 field 0x0C, taken as the
      port's turns run (RECONSTRUCTED: its writer is not traced). NEST =
      max(10, 40 - level). NET = 30 on WATER / BUG. Played: TIMER odds 37
      after 8 turns (factor 18) and 43 after 10 turns (factor 20).
- [x] **Preparing for the snag (real app, the game's own means)**: at the
      Outskirt Stand (mart 2) the driver sold HP UP, TM06 and TM41 for
      $4,900 + $1,500 + $1,500 (money 926 -> 8,826), then bought 8 TIMER
      BALLs and 1 GREAT BALL (-> 226). STANTLER's HYPNOSIS (heart 3800 of
      60 points = 63 %, level 2: slot 2 shown) is the party's only sleep
      move; MEGANIUM's BODY SLAM paralysed RAIKOU once. Party order was
      changed through the field menu's SWITCH (a new driver step).
- [x] **Battle 405 played six more times** (d40a / b / c / d / f / g;
      d40c's HYPNOSIS missed and no ball was thrown there). Battle seeds
      were not fixed. All won (11-15 turns), RAIKOU fainted every time.
      Throws: 7 in all (d40a 1, d40b 1, d40f 5: GREAT + 4 TIMER on a
      paralysed RAIKOU at 19 / 10 / 5 HP, catch chances 12-20 % each).
      HYPNOSIS landed once (d40d: 4 turns asleep). Why it fails: RAIKOU's
      SHADOW RUSH recoil (RECONSTRUCTED damage) plus RAZOR LEAF hitting
      both foes drain it 6-30 HP a turn while the other four foes stand.
      Driver changes: the Shadow foe is spared as a target and from spread
      moves, a sleeper is switched in when it stands alone, and throws come
      while it sleeps or is paralysed. Aids: 6 retries from the checkpoints
      before the battle (d38e_s19 once, d40a_s21 five times); 0 teleports;
      0 story / stat / level / item edits; heals only at Pyrite's machine
      and with bought HYPER POTIONs.
- [x] **RAIKOU in play after Skin39**: d40a_cam36_b405_004_seq_idle (the
      intro line fully printed: RAIKOU standing at full size on the
      floor), d40b_b405_1_shadow_line ("RAIKOU used SHADOW RUSH!" fully
      printed; RAIKOU partly behind MEGANIUM), d40f_b405_1_snag_throw
      (RAIKOU's HUD in the red with PAR; that line still printing).
- [x] **The story past the lab, from the scripts**: D1_out fn 8 sends mail 1
      after 2644 (no read flag). Reading it in the game's e-mail windows
      worked, but the old `mail` driver step did not. Mail 2 (flag 2531,
      which Agate's grandpa waits on) is sent from D4_dome_11, so it comes
      later. The way on is the Under's lab B1: NETT (row 3, fn 8: 2644,
      !1117) takes item 530 and sets 1117. With 1117 the world map's D4
      place goes to floor 123 (D4_dome_1, Realgam). Played: d40g (the lab
      out, mail 1, Agate), d40i (Pyrite heal, the lift, M4 labo B1, NETT:
      1117 set), d40j / d40k / d40l (the lift up, the map's D4 place now
      listed as D4_out_2: Realgam's front, its arrival scene 1118, link t0
      -> D4_dome_1, the tower's first dome: `d40l_007_nil.png`; checkpoint
      d40l_s07).
- [x] B1's airlock (fn 20), read: two guards (100 / 101) walk through door
      89 / group 32 and it closes again. It is a scene, not a way on.
- [x] Cache: **no bump** (stays 40, runtime only). The online agent's
      `poke_exchange_gpt` particle bank goes with the next bump.
- [x] Tests: `tests/colosseum_round40_test.lua` (19 checks: TIMER's byte /
      cap, the ball index, Battle19.doBall through Catch40 on invented
      rows / draws). All 52 Colosseum tests pass.
- [ ] Not done: RAIKOU snagged; Realgam's dome chain; the battle mode
      behind +0x76; the DNA lock's 3D panel; RObj order; type-4 commands;
      the faint shot's framing.

## Round 41 (2026-12-14) - RAIKOU snagged; SHADOW RUSH's recoil from code; cache 41/42 (online's imports, models audit); Realgam's dome doors; Miror B; pad / keyboard audit

- [x] **RAIKOU snagged** (battle 405, EIN, one try from d40a_s21 = B3 east
      before EIN with 8 TIMER BALLs; seed not fixed). Driver rule R41:
      STANTLER's HYPNOSIS on RAIKOU on turn 0 (landed), nothing aimed at
      RAIKOU and no spread move while it stands, a ball a turn from turn 10,
      the sleeper heals rather than switches. STANTLER fell on turn 3 (RAIKOU
      woke and nothing could put it back to sleep), so the throws came on an
      awake RAIKOU: TIMER odds 25-37 (catch chance 9.3 % on turn 10 ..
      16.8 % on turn 17), RAIKOU at 53 -> 21 HP (its own SHADOW RUSH recoil,
      ~6 a use, plus one PSYBEAM redirected to it when its target fell first).
      The 8th TIMER BALL caught it (all four draws under b = 41942); battle
      won in 20 turns. Aids: 1 start from the pre-battle checkpoint; 0
      teleports / story / stat / level / item edits; heals: 5 HYPER POTIONs
      in battle (bought earlier). Shots: `d41a_b405_1_snag_throw.png` (the
      first throw's command, RAIKOU in the yellow), `d41a_b405_1_gotcha.png`
      ("Gotcha! RAIKOU was caught!").
- [x] **SHADOW RUSH's recoil from code** (`battle/Recoil41.lua`, 1 anchored
      line in `BattleRules.lua`): the move-effect switch 0x802249B8 (its
      effect-byte table, case 14 = the 25 % recoil at 0x80225928) branches on
      the current move 0x164: SHADOW RUSH takes 0x80122B50(user, 16) = max HP
      (field 0x87) / 16 (at least 1) + (a 16-bit draw mod 3) - 1; any other
      recoil move the HP dealt (field 0x2E) / 4; 0 becomes 1. Was
      RECONSTRUCTED (a quarter of the damage); RAIKOU now loses 6-8 per use
      instead of ~12.
- [x] **Cache 41** (`Round41Import.lua`, 1 line in `FieldImport.lua`) for the
      online agent: the species' gender ratio (387 rows; the byte after the
      catch rate = 0x16 bytes before the name id findSpecies anchors on;
      checked against all-male / all-female / genderless species) and the
      trade scene's particle bank `poke_exchange_gpt` (pokemonchange_menu,
      type 0x14: its particle part, 928 bytes, and 3 texture frames) as
      `colosseum_round41.lua` + `colosseum_round41/`. Then **cache 42** for
      the models audit (HsdScl, the IK hint length; their import changes).
      Re-imported twice in the real app (96 s, 100 s).
- [x] **Realgam's dome doors** (`field/Round41.lua`, 1 line in
      `FieldScripts.lua`): the doors run the common script's function 12
      (listed this round: per-door model natives 151 / 197 / 157, then
      native 34 rides to the room) which the port never ran; their links
      { room id, entry, lift id, code } now warp as WARP does (the door's
      own animation is RECONSTRUCTED as the usual fade). Played: dome 1 ->
      2 -> 1 -> 3 -> 4, 2 -> 1 -> 5.
- [x] **The story with RAIKOU**: d41c replayed r40's line (lab out, mail 1,
      Agate, the Under's NETT, the map to Realgam) to D4_dome_1; D4_dome_2:
      MIROR B. (battle 165) beaten in 14 turns, his Shadow SUDOWOODO snagged
      with the first GREAT BALL (odds 111) - `d41e_b165_1_gotcha.png`.
      D4_dome_5's press-A machine (room fn 7, t0) heals the party. On cache
      42: D4_dome_5 BOPEN (410) won; dome 5 -> 6 -> 7; BAILA (411) won but
      her Shadow SUNFLORA fainted (both members' hits together finished it
      at 68 / 124 HP: the driver's default rule only guards one hit - NOT
      snagged); ARTON (414) won, Shadow DELIBIRD snagged with the 2nd GREAT
      BALL (odds 65, `d41h_b414_3_gotcha.png`). Checkpoint d41h_s11
      (D4_dome_7, party mostly fainted; dome 5's machine heals). Seeds
      not fixed; 0 teleports / edits; no losses.
- [x] **Pad / keyboard audit (asked mid-round)** (`PadInput41.lua`, anchored
      lines in `ColosseumRuntime.lua`, `field/Field.lua`,
      `field/FieldEvents.lua`, `field/FieldShop.lua`): the host dropped every
      raw joystick event (a generic / DirectInput pad did nothing); now its
      buttons (GamepadMap's raw table, 3 = X, 4 = Y) and hat become gamepad
      events. Any pad's stick moves menu cursors (a D-pad press + repeat)
      while a menu is up (battle, bag, shop / PC, a busy script) - not in
      the free field (it walks) nor on the viewer (it orbits). The field
      walks with a gamepad's D-pad and a raw pad's hat / stick, zooms with
      the triggers, turns with a raw pad's second stick; T / G pitch the
      camera from the keyboard. The PC's box switch has LB / RB; choice
      boxes / the world map take D-pad left / right and ignore other pad
      buttons (pad X used to arrive as the X key = cancel).
- [x] Tests: `tests/colosseum_round41_test.lua` (33 checks: recoil branch and
      through BattleRules, gender pairs / genderOf, raw buttons / hat /
      stick -> D-pad with repeat and release, the field's D-pad / hat /
      stick walk, triggers, menuUp, the dome-door link rewrite). All 58
      Colosseum tests pass.
- [ ] Not done: the rest of the dome chain (7 -> 8 / 9 -> 10 -> 11); SUNFLORA (missed);
      the battle mode behind +0x76; the DNA lock's 3D panel; type-4
      commands; the door's own model animation (natives 151 / 197).

## Round 42 (2026-12-14) - SUICUNE snagged, EIN beaten at Realgam; the room-entry stall found and fixed (save writes on a worker); re-snags read; tower doors

- [x] **Realgam's domes from d41h_s11** (real keys, seeds not fixed): healed
      at dome 5's machine, dome 5 -> 6 -> 7 -> 8. D4_dome_8: VENUS (battle
      329) won in 12 turns; her Shadow SUICUNE (catch rate 15) caught with
      the third POKe BALL at 27 / 142 HP (odds 13) -
      `d42a_b329_1_gotcha.png`. Domes 7 -> 9 -> 10 -> 11. D4_dome_11: EIN
      (battle 407: RAIKOU is snagged, so his twin battle without it) LOST
      the first time (8 turns, no HP items left); from the pre-battle
      checkpoint the party walked back to Pyrite (dome doors, the world
      map), bought 8 HYPER POTIONs with the prize money and healed at the
      Pyrite machine, came back, and won in 13 turns (`d42c_b407_1_won_line.png`).
- [x] **Mail 2 and Agate's grandpa** (d42f, from the checkpoint before the
      EIN talk; the second EIN try was lost, the third won in 13 turns):
      dome 11's main loop sends mail 2 (native 173) only when Wes crosses a
      line on the way out after the talk in the same visit - a reload in
      between had lost it (d42d). Mail 2 read in the game's mail windows
      (flag 2531), EAGUN's gift in Agate (3541, `d42f_s29_msg_20971.png`),
      mail 4 arrived, healed at dome 5, dome 9 -> Realgam Tower 1F
      (`d42f_048_nil.png`, 54 fps with 5 NPCs).
- [x] **Realgam Tower 1F -> 2F** (d42g from d42f_s50): 1F's three trainers
      won (battles 422 / 420 / 421 in 5 / 7 / 4 turns, no Shadow POKeMON),
      the come-near lift (Round42) up to D4_tower_2F (`d42g_010_nil.png`).
      Checkpoint d42g_s14, party mostly fainted. Aids this round: 2 restarts
      from pre-battle checkpoints after losses to EIN (d42b, d42e), 1 restart
      before the EIN talk to replay the mail scene (d42d's reload had lost
      it); 0 teleports / story / stat / level / item edits; heals only at
      the game's machines (dome 5, Pyrite) and with bought HYPER POTIONs.
- [x] **The disc check (asked mid-round)**: the ONLINE harness's refusal
      ("content MD5 ce9240b6...") was not a disc or importer change: its
      plain-Lua runner has no love.data, so ColosseumImport's digest() falls
      back to a SHA-1 prefix, and that value was compared with the MD5
      constant. Proved outside the app (a script hashing the disc's 1852
      .fsys files: MD5 form = the supported value, SHA-1-prefix form =
      ce9240b6...). The real launcher's forced re-import of the user's disc
      (cache 43) completed without anyDisc (145.6 s). Fix: the check
      compares with the SHA-1-prefix twin when love.data is missing
      (`Import.FSYS_SHA1_PREFIX`, one anchored edit in ColosseumImport.lua).
- [x] **Driver: the two-hit snag guard** (scratch `player35.lua`, G42): the
      hits both members plan on the Shadow foe in one turn add up; a member
      whose hit plus the mate's (x 1.6 for rolls / crits) may finish it
      takes another target, a harmless move or a ball instead.
- [x] **Re-snags read from the scripts** (FORMATS "Re-snags"): 38 of the 48
      Shadow ids are carried by two to four trainer rows; rooms pick the
      battle by the snagged flag (with the Shadow when not snagged, its twin
      without). SUNFLORA (id 35) comes back with BAILA in the Snagem
      hideout's second building (S2_building_1F_2, a rematch spot gated by
      later story flags) - not reached this round. The tower's last
      Shadow ids (39-44) have no second battle.
- [x] **The room-entry stall** (`field/SaveQueue42.lua`, via `field/Round42.lua`):
      a room-load profiler in the real app (scratch prof42.lua, wrapping
      every load piece) put 98 % of a room change in FieldScripts:afterLoad
      -> shop:save: four or five love.filesystem.write calls at 0.4-1.6 s
      each on this machine (3-8 s frames; round 41's 1.9 s D4_dome_5 frame
      was this). Models / textures / collision / props / scripts together:
      40-230 ms. The room-entry save's writes now go to a worker thread
      (order kept: a later save of the same files waits for the queue; the
      field's quit flushes). Measured after: D4_dome_10 79 ms, D4_dome_7
      90 ms, Pyrite's M2_out (28 models) 133-229 ms.
- [x] **Come-near function-12 doors** (`field/Round42.lua`): Realgam Tower's
      1F -> 2F lift and 2F's doors are method-2 rows round 41 skipped; they
      now warp too. Function 12 itself plays no door model for the domes
      (only the three tower-lift codes play a sound and wait): round 41's
      "door animation not played" was a misreading.
- [x] Tests: `tests/colosseum_round42_test.lua` (34 checks: the come-near
      rewrite, the warp firing from a walked-onto plane with both rounds
      installed, an Xbox-style and a DirectInput pad through PadInput41 into
      the field's door / message / choice paths (table printed), the save
      queue's order / flush / quit with a fake worker, the disc check's twin). All 65 Colosseum
      tests pass (baseline 62, plus round 42's, TEXTURE's tex4 and ONLINE's online8).
- [ ] Not done: the tower's 2F door to D4_casino_colo and what follows; SUNFLORA's
      rematch (story-gated); the battle camera code; trainer / NPC motions;
      type-4 commands; battle mode +0x76; the DNA lock's 3D panel; the world
      map's other row branch; the tower lift's sound (natives 197 / 157);
      the dome-11 mail risk (a port save between the EIN talk and the way out).

## Round 43 (2026-12-14) - autosave by the game's save rules; SaveQueue42 scoped; cache 44 -> 45; two user bugs (Pyrite's scene actors, Phenac's pond runners); GONZAP beaten, SKARMORY snagged

- [x] **Cache 45** (`init.lua`, one anchored edit; 44 first for MODELS round 3,
      then 45 for MODELS round 4's TEV / big-set imports - one round's bumps):
      re-imported twice in the real launcher (44: 1238 s cut by the harness'
      wait cap + 550 s resumed, stamp 501.7 s; 45: 354.7 s, stamp 224.4 s -
      other agents' LÖVE imports shared the disk).
- [x] **Autosave by the game's rules** (`field/SaveRules43.lua`, installed
      by `field/Round43.lua`, + 1 line in `FieldScripts.lua`): the game
      saves only at the PC and through native 223 (the Mt. Battle rest
      rooms; read from every room listing). The port's automatic saves are
      held while a scene / menu / script thread is busy and once a talk /
      plane / spawned thread has changed the room script's globals (no
      save holds them: dome 11's EIN state lives in global 0); a held save
      is made off the frame when the room is at rest again or at the next
      room entry; the PC's SAVE and native 223 always save; quitting with
      one held keeps the last save. Real app (g43a-e): e.g. g43d allowed 13,
      held 6 (last held by a scene), flushed 2, dropped 0.
- [x] **SaveQueue42 scoped** (anchored edits): the write hook is active only
      while Colosseum's field runs (install / deferred turn it on, the
      field's quit flushes, turns it off and takes it out of love.filesystem
      when it is still outermost); inactive = pass-through; queued names go
      through PlusSave's map. Room changes stay 40-230 ms in quiet runs.
- [x] **User bug: Pyrite's arrival scene without CAIL and OFFICER JOHNSON**
      (`field/Round43.lua`): the graphics option CHARACTER DISTANCE
      (`Gfx.lodSkip`) measured from the walking camera's target (Wes) while
      the scene's event camera (native 42) looked elsewhere; scene / event
      cameras now draw everyone. Reproduced with the distance forced to 30
      and the fix off (`cailC_s03_msg_20515.png`: empty rock wall), fixed
      with the same distance (`cailD2_s03_msg_20515.png`: both there); the
      scene itself from d22m_s38 via D4_out (whose setup sets the Pyrite map
      flag 1016) and the world map.
- [x] **User bug: Phenac's pond runners stood still** (`field/Path43.lua`):
      native 74's argument picks the path MODE (0x80183E5C: 3 = loop, 2 =
      once; the path step at 0x80185528 starts a mode-3 path over at its
      first point). The port ran every path once. Behaviour-function audit
      (65 rows with a +0x10 function in the cache): 4 rows walk looping
      paths (M1_out rows 7 and 24 - the boy and the CASTFORM, 36-point
      circles; D2_out row 1, 52 points; M1_houseA_1F row 1, 4 points), 3 in
      M4_subway_B2_1 walk with native 61, 24 only yield (native 71 =
      0x800F0308, a thread switch), the rest call no movement native.
      Before (`PATH43=0`): both stop after one lap (the boy at (-10, 233),
      the CASTFORM at (-19, 230) for the rest of the run); after: both keep
      circling (`pondE_scene_06/09/12.png`: the boy at the pond's east,
      north and west sides).
- [x] **Story from d42g_s14** (real keys, no fixed seed, no teleports /
      story / stat / level / item edits): g43a RUGEN (battle 430, D4_tower_2F_2,
      on the way to the heal machine with 4 of 6 fainted) LOST in 3 turns ->
      the game's loss: S1_shop_1F, party healed, money halved. g43b back
      through the domes, RUGEN WON (3 turns), the heal machine, 2F's door t2
      still shut. g43d: 2F's two boxes (partner lines 21704 / 21705, the
      scene that opens the door), GONZAP (battle 427) WON in 10 turns and
      his Shadow SKARMORY SNAGGED (`g43d_b427_1_gotcha.png`; the driver
      threw the bag's MASTER BALL), then D4_casino_colo: JOMAS (431) LOST
      with four fainted. g43e: JOMAS WON in 7 turns, Shadow MILTANK SNAGGED
      with a POKe BALL (odds 38, `g43e_b431_1_gotcha.png`), DELAN (433) LOST.
      g43f: DELAN WON (9 turns; ABSOL fainted after one missed ball - not
      snagged), NELLA (435, Shadow HOUNDOOM) LOST in 2 turns. Aids: 0
      teleports / edits / restarts from checkpoints (every loss went through
      the game's own loss path); heals only by the game (losses, the 2F_2
      machine). Room changes 43-121 ms (g43e), 60 fps most of the time;
      one 16.8 s room load in g43a while other agents' imports held the
      disk (CmdlMesh.load / cache.read, not the port).
- [x] **Tests**: `tests/colosseum_round43_test.lua` (43 checks: save rules on
      a fake room - dome-11 case, scenes, menus, PC / native 223, spawned
      threads, one-step talks; SaveQueue42 inactive / active / hook removal /
      PlusSave map; the scene-camera distance rule; looping paths). All 73
      Colosseum tests pass (baseline 70/70 before the round).
- [ ] Not done: NELLA and the rest of Realgam's Colosseum, Evice, the
      ending; ABSOL / HOUNDOOM re-snags; the path speed from code (native
      69's +0x58 inside 0x80188214 - the port runs the run clip's speed);
      the battle camera code; trainer / NPC motions; type-4 commands;
      battle mode +0x76; the DNA lock's 3D panel; the tower lift's sound.

## Round 44 (2026-12-14) - Rui's follow from code (user bug: walls); scripted walk speed + the rows' own movement from code; cache 46; Realgam's Colosseum continued

- [x] **User bug: RUI WALKED THROUGH WALLS** (`field/Partner44.lua`,
      installed by `field/Round44.lua`). Cause: the port's follow
      (`FieldCutscene.followPartner`) slid her straight at Wes with no
      collision at all, and a room entry put her behind Wes without asking
      the room. The game's follow, read in start.dol: the player / partner
      slot table at 0x80426BD0 (follow distance 12.0 from native 126, a
      20-point TRAIL of Wes's positions, a point per 12.0 units), the
      steering 0x8012D7F0 (straight at Wes, or toward the newest trail
      point, stopping 12 short), the move through the same character mover
      as Wes's stick (0x8012CA84 -> 0x801887D8), and the stuck rule (100+
      units away for 300 frames -> the newest trail point she can stand
      on). The port now does the same through the player's own collision
      rules (walls, characters, a walkable floor within a step); the room
      entry spot is checked (behind Wes, else round him, else his spot).
      RECONSTRUCTED: her speed (walk / run by distance, the code's walk /
      run speeds), the on-view test of the stuck warp. Measured with a
      sampler (every 15 frames: is her body inside a wall / off the floor):
      the old follow (`PARTNER44=0`, run rui44d: Phenac out, Pyrite out,
      Pyrite building) 54 of 188 samples in a wall (`rui44d_rui_wall_2.png`:
      inside the pipe stack in Pyrite); the new one (run h44d: Phenac's
      shop and street, Pyrite, Realgam's domes, tower and Colosseum) 0 of
      642 samples, 3 room-entry spots moved, 0 trail warps; h44f (Phenac's
      bridges, Agate) 0 of 275 (`h44e_scene_01.png`: she follows Wes on
      Phenac's narrow bridge between the channels)
      (`h44d_rui_16_S1_shop_1F.png`: she stands behind Wes in the narrow
      entry, clear of the bar).
- [x] **Scripted walk speed from code** (`field/Path44.lua` + 2 anchored
      lines in `FieldCutscene.moveActor`; user follow-up): 0x80188214's
      speed curve on native 69's value (1.0 = walk, 2.0 = run, piecewise),
      the walk / run speeds = the character table's +0x10 / +0x14 (the walk
      / run clip's ground distance per cycle - FORMATS.md corrected) over
      the clip's frames, the clip from the normalised speed (idle < 0.4 <=
      walk < 1.5 <= run); native 74 resets the speed to 1.0. Phenac's pond
      runners and D2_out's runner pass 2.0: exactly the run speed. In the
      real app: every scripted move from code (h44f: 8,937 calls, 0
      fallbacks). Code vs the old foot-travel speeds (per second): people
      walk 18.0 / run 45.9; Phenac's ippan_m_b1 ran at 73.0 before, D2_out's
      runner (sport_f_b1, row 2, native 69 = 2.0, run clip) at 57.9 before -
      both now 45.9. In this story state Phenac's runners are rows 8 / 25
      (k = 2, run clip); rows 7 / 24 (the pond boy, the MARILL) stand (their
      behaviour waits on flags 993 / 996).
- [x] **The NPCs the game moves by itself** (`field/Idle44.lua`): the room
      row's flag byte, low 3 bits = a movement type set at placement
      (0x80113248): 2 = WANDER (mode 4: a point 15 units from home at a
      random bearing, walk there, wait 5 + 3 r s), 3 = LOOK ROUND (mode 5:
      turn to facing + 180 + 90 r, wait 5 + 3 r s); a script move ends them.
      27 type-2 rows (Phenac, Pyrite, Agate, The Under, the Snagem building)
      and 2 type-3 rows (Agate) stood frozen in the port. The rows whose
      behaviour only yields (native 71) are these and plain standers. Real
      app (Pyrite / Phenac): 12 wanderers, 23 walks, 3 points skipped (a
      wall on the line - reconstructed guard); h44f (Phenac, Agate): 7 rows,
      46 walks, 2 look-rounds (D2_out row 1, type 3), 3 stopped by scripts. Flag byte bit 5 = look at Wes
      (0x80188F78) - not ported (head turn).
- [x] **The heart gauge exactly as the code** (`field/Heart44.lua`; user
      request): 0x8011F910 works in single precision (delta, item factor for
      action 4 - the scents' +0x18, action 5 = the whole gauge, the nature's
      num / den, truncated x 100) - the port's doubles could land one unit
      off; 0x8011F77C the level in single precision (points 0 counts as 1);
      0x801ED3B8 the walking step: a step = 7.0 units walked (0x8012EF2C,
      the port had 12), the count tests >= 256 BEFORE adding (a change every
      257 steps, the port's every 256), skipped while the Shadow row's +0x14
      flag is set (0x801EEC74; imported as `heart[id].freeze`). Unchanged and
      re-checked: action 0 once a battle on send-out, action 2 on CALL, the
      five 20 % bars / levels, the moves shown by level (2 / 4 / 5), Hyper
      Mode chances. Not hooked: the scents from the bag; the Day Care's
      action 3 (no Day Care in the port); the field summary's gauge (the
      battle HP box draws it: `h44d_b437_1_shadow_cmd.png`, SKARMORY's five
      bars). In the real app (h44f, cache 50): 30 walking legs, ~1,596
      units, 259 steps: SKARMORY 12,700 -> 12,600 (steps 234 -> 256, the
      257th changed it, 205 more), MILTANK 6,700 -> 6,600, STANTLER 1,500 ->
      1,400 (the party log; the field summary has no gauge to picture).
- [x] **Dome 11's save rule in the real app** (run d44, from round 42's
      d42c_s48: before EIN's talk; real keys, the r42 party): the talk starts
      battle 407 while the talk thread waits on it; the automatic saves of
      that sequence were HELD (`r43 save rules: held 2, last held: blocked
      talk`), nothing was written mid-sequence (a run killed mid-battle left
      the save byte-for-byte the pre-talk state's flags). EIN won this time
      (9 turns, `d44a_b407_1_lost_line.png`): the game's loss path took Wes
      to S1_shop_1F and that room's entry save went through (flushed 1).
      Not shown this round: the hold across a WON battle up to mail 2.
- [x] **Status-cure items in battle** (`battle/Cure44.lua`; FRONT END
      round 2's report: ANTIDOTE "won't have any effect"): Battle19 listed
      only HP items and balls. The item's effect row (number -> row
      0x801440A0, byte +0x04 -> the 16-byte effect row 0x80143A94; +0x03
      low six bits = the cures sleep / poison / burn / freeze / paralysis /
      confusion, +0x0A the HP) is in the cache already (Items26Import's
      `ai`); USE now cures the matching status (FULL HEAL / FULL RESTORE all,
      the berries their one) and keeps the "no effect" line, without using
      the item up, when it would not help (Battle26AI.useful, as the
      trainers' items). RECONSTRUCTED: the cure's own line (not found).
- [x] **BattleApp:play guard** (MODELS round 5's report): a model without
      clips (the EGG) no longer crashes a battle.
- [x] **Cache 46** (`init.lua`, `ColosseumImport._characters`: the table's
      strides kept as `characters[id].stride`); re-imported in the real
      launcher (684 s, other agents' LÖVE imports sharing the machine).
      **Cache 47** for FRONT END round 1's Front1Import (that agent's ask),
      re-imported (1,198 s; it already carried MOVE FX round 1's Fx1Import);
      then **49** (one bump for MOVE FX round 1, MODELS round 5 and WORLD MAP
      round 1's imports), re-imported (221 s); then **50** - the one final
      bump the coordinator asked for, covering MOVE FX round 1, MODELS round
      5, WORLD MAP round 1, FRONT END round 2 (sprites, Front1Import v3) and
      TV round 1 - re-imported in the real launcher (144 s).
- [x] **Story from g43e_s23** (real keys, seeds not fixed, no teleports /
      story / stat / item edits): h44a Phenac: status heals sold (+1,050),
      2 GREAT BALLs, Pyrite: 1 HYPER POTION (the money left); h44b Pyrite's
      building: the PC by keys (`h44b_002_pc_menu_SKARMORY.png`: PLUSLE and
      HARIYAMA deposited, SKARMORY and MILTANK withdrawn), the heal machine;
      Realgam's Colosseum: DELAN (433) WON in 4 turns and **ABSOL SNAGGED**
      (GREAT BALL, first throw), NELLA (435) WON in 7 (HOUNDOOM: a GREAT and
      a POKe BALL missed, then it fainted), STON (437) LOST in 10 (no heal
      in rounds 1-4: the script's fn 4). h44c/d (from h44c_s09 after a
      driver mistake: Pyrite's mart sells no balls - 1 restart from a
      checkpoint, counted): 2 GREAT + 1 POKe BALL in Phenac, STON WON in
      12 (TROPIUS: three balls missed), NASCOUR (439: Shadow METAGROSS Lv50,
      GARDEVOIR / XATU / DUSCLOPS / WALREIN / BLAZIKEN Lv54-56) LOST in 10.
      Heals only by the game (the heal machine, losses). Not reached: EVICE
      and the ending.

## FX round 1 (2026-12-14) - move effects from the disc for every move, a move's order and timing from code; the KO order (user bug)

- [x] **The KO order** (user bug: the foe's HP box and face left before its bar reached 0):
      cause = BattleRules runs the whole turn first, so `sides[k].active` already held the
      replacement while the queue still showed the hit; the HP boxes drew from it.
      `battle/fx/KoOrder1`: a display roster per side changed only by the queue (intro
      "appear", "switch" when it plays, the player's KO pick); the HP drain at the game's
      speed (0x80011CF0: |old - new| x 100 / max frames, linear); the faint motion plays with
      the box up, then the POKeMON fades and its box leaves, then "<mon> fainted!" (that last
      order is Gen 3's script order - the Colosseum battle script is not read).
- [x] **Every battle sequence imported** (`battle/fx/Fx1Import`, needs a cacheVersion bump):
      1,098 wzx files walked record by record with the code's sizes (`WzxWalk`, 0 errors),
      350 distinct GPT1 banks (36.9 MB, deduplicated from 906; textures decode at run time),
      3,385 pictures. Rounds 33/35 imported 13 moves - every other move had no effect.
- [x] **GPT1 picture offsets** (round 33 bug: counted from the group, not the texture
      part): group 0 read late, later groups from outside the bank -> striped / square
      pictures. Fixed in `Wzx33Import.textureGroups` (also the bike dust, the trade scene).
- [x] **A sequence plays as the game's** (`SeqPlayer1`): record start times from code
      (anchor / motion timing word / align key, 0x801DC310), type 3 starts its ONE
      generator (round 35 started every root), at the role's joint; type-4 kind 0 colour
      keys on the stage (target 1), the battler (2) or the screen filter (0); type 5
      sounds. Particles without the texture bit draw as points; mirrored particles
      (0x20 / 0x40) as 2 / 4 flipped copies (`ParticleDraw1`).
- [x] **A move's order** (0x8020955C -> class 0x80211040): the attacker's kind-1 sequence
      plays out before the defender's kind-2 starts (the port started the damage effect on
      the damage event regardless); self / status moves play their kind-3 sequence with a
      camera shot.
- [x] **Battle motions at the game's speed** (`MotionRate1`: 0x801DF070 plays clips at 0.5
      a tick; the port ran them twice as fast).
- [x] **Camera on Wes during SHADOW RUSH** (user bug): the move -> sequence row is the move
      row's key - 2000 (SHADOW RUSH 356 -> row 355); rounds 33-36 looked it up by the number,
      found nothing, started no shot, and the camera stayed where it was (Wes after a throw,
      Rui after a reveal, or an idle shot of a trainer). Now the row by key (Fx1Import
      moveKeys), a shot even for a move with no sequence (0x801D30BC's "no sequence" mode),
      and the idle camera held while a move's sequences play.
- [x] **A fainted POKeMON's removal** (user bug follow-up): from the battle script (faint
      scripts 0x803786F4..: 1A start the ball's DOWN-IN, 56 cry, 10 line, 12 wait, 1B wait
      for the down-in then take it and its box off). `battle/fx/FaintFx1` plays the down-in
      (faint motion from its head, stage dim, the POKeMON darkening to black, the beam's
      particles, sounds, its camera) with the line over it; round 1's fade is off. The ball /
      beam models (type 2) are still missing. Sequence heads' first word = the motion (fix
      in SeqPlayer1's timing rows).
- [x] **HP bar drains at the hit** (user bug: it drained after the knock-back): the hit
      script (09, 0A 05, 0B, 0D, 0F, 0C, 0A 06) starts the drain right after the damage
      sequence starts and lets the crit / effectiveness lines run over it.
      `battle/fx/HitDrain1`: the target's "hp" event drains in parallel from its damage
      motion, result lines may play meanwhile, every other event (faint check, next move)
      waits for the drain and the knock-back.
- [x] **Snag / catch and send-out pictures** (user bug): type-2 MODEL SCENES imported (406
      models + 139 path scenes as sampled tracks) and played by SeqPlayer1 (models drawn in
      the battle's 3D pass; balls riding their path scenes: flight, bounce, the shake's rock
      from the data). `battle/fx/SnagFx1` plays front/Snag1's steps as their sequences (Wes's
      throw motion from the head, the Snag Machine arm + ball + glow, snatch burst, landing,
      shakes, miss / poke out) and the send-outs THROW -> OPEN -> OUT at the battle's start and
      on switches. The POKeMON's snag shots use the same camera sign as the thrower's.
- [x] Shadow smoke: `ShadowReveal.USE_FX` back on (the front agent's stripes were the
      picture offsets above).
- [ ] Not done: type-2 model scenes (beams, waves, jaws, weather), type-4 kinds 1-12, the
      roles' scale / turn, the generator flags, particle blend / TEV, other effect classes
      (multi-hit order), Shadow Rush's sequence, Dolphin comparison sheets.

## World map round 1 (2026-12-14) - the world map screen from the game's code (user bug: "just a list")

- [x] **Found**: floor 0x38E = world_map.fsys; window 0xBD (start.dol), its callbacks and the floor's
      native functions 0x800259B0 / 0x80025730 / 0x800255A4 read (FORMATS.md "The world map screen").
      The 640 x 480 map picture, nine 33 x 33 markers (the place rows' "part" = the marker's element
      id), the "you are here" dot, crosshair, pulsing corner brackets, the place picture ("mapsnap"
      textures, the place row's +0x0C word), the description window + text, the A / B legend.
- [x] **Import** (`worldmap/WmapImport.lua`, 2 `-- wmap` lines in `FieldImport.lua`): world_map's
      texture ids -> names, its message table, the description table (worldmap_menu_rel), the column
      bytes (start.dol code shape), the world_map script. Writes `colosseum_wmap1.lua` +
      `colosseum_wmap1/world_map.scd`. **Needs a cacheVersion bump** (older caches: no pictures /
      texts / Post script; the rest works).
- [x] **Run time** (`worldmap/WorldMap.lua` rules, `worldmap/WorldMapScreen.lua` drawing + input,
      `worldmap/WorldMapHook.lua`, 1 `-- wmap` line in `field/FieldScripts.lua`): unlock = row flag 0 or
      set (round 27's rule, now drawn as hidden markers); cursor + home on the floor Wes came from;
      neighbour rows by direction mask (keys, D-pad, stick, diagonals from two held directions);
      21-frame cosine glide; description / picture cross-fades; A picks (not while moving), B cancels;
      sound rows 0x464 (move) / 0x449 (journey); music song row 1118 (the map script's sound fn);
      the map's Post script fn 4 (story-flag bookkeeping) runs on leaving with native 180 = destination.
- [x] **Journey hand-off**: round 34's World34 now takes the west row set (rows 0..9, own counter)
      when the picked marker lies west of home, else rows 10 + n; the destination loads right after
      the journey (no flash of the old room).
- [x] **Every way in**: map-edge links (FieldEvents "map"), and scripts' floor changes to 0x38E
      (native 95 / 125 via Warp24.change - they were dropped before).
- [ ] Reconstructed: fades (0.3 s), the 0x44-frame screen effect before the journey, text font /
      colour, touch / mouse. Not ported: the journey-start circles (draw cb 0x80025A80).
- [x] **Tests**: `tests/colosseum_round44_test.lua` (68 checks, invented
      data: the speed curve / normalised speed / clip kinds, Round44's
      native-74 reset, the movement types, Rui's steering / walls / trail /
      stuck warp / room-entry spot and the class-field clash that crashed
      the first real-app run, the heart change / level in single precision,
      the 257-step period and the freeze flag, the status cures in battle). All 82 Colosseum tests pass
      (78 at the round's start; two UI tests failed for a while from another
      agent's edit in progress and passed again by the end).
- [x] **Harness notes** (scratch only): the FRONT END's title is skipped by
      the launcher option file; the world map is driven on WORLD MAP round
      1's screen by held direction keys; the battle bag's new USE page is
      not driven by the battle player yet (`NOITEM44` turns item plans into
      FIGHT; a hang there cost run d44a).

## TV round 1 (2026-12-14) - the TV screens (user bug: the Outskirt Stand's news was a green screen); the Stand's truck (user bug: invisible)

- [x] **What the TV shows** (FORMATS "The TV screens"): no TV plays a movie. A room
      REL's TV table names, per key, a broadcast model (news set + presenter, a
      type-0x04 character DAT with its clips), a camera DAT and the screen = a model
      set of the room's DAT; start.dol renders the broadcast into a 256 x 256 picture
      every frame and points the screen set's textures at it (the 8 x 8 green
      placeholder otherwise). Key 0 starts on room load, native 171 switches keys.
      12 rooms, 145 rows. The five THP files are the logos, the attract demo, the
      opening and the ending credits.
- [x] **The news itself = native 182** (from code): bulletins by story flags, the
      channel pick, 3 s, a common-table message in style 5 (no frame: text over a
      faint band). The Stand's first visit calls it during its TV camera.
- [x] **Port**: `video/TvImport` (import: the TV table, the screen set's texture
      hashes, the cameras' aspect; `colosseum_tv1.lua`, needs the cacheVersion bump
      the STORY agent owns), `video/TvScreen` (render to a Canvas with the row's
      clip / camera through FieldActor + EventCamera data, the swap of the screen
      parts, native 171, per-instance field wraps), `video/TvNews` (native 182, the
      style-5 look, a TV's press-A plane), `video/init` (openMovie for the front end
      over front/ThpMovie, frame skipping on phones / LOW).
- [x] **Reconstructed**: the clip loops at 60 frames a second, the clear colour,
      the near plane, the style-5 band (fitted to a Dolphin picture), the TV
      press (the common script's function 19 is not run: no camera move, no jingle).
- [x] **User bug 2, the truck**: native 100 (k, on) = a row's shown-at-creation bit
      (0x801CB148, read by the character maker 0x80113248). S1_out's setup shows the
      Snagem truck's row with it before story flag 986; the port never handled 100
      -> the opening scene's grunts walked to nothing and drove off in nothing.
      `video/SceneRows` handles it during the setup functions.
- [x] Tests `tests/colosseum_tv1_test.lua` (invented REL / THP / flags).
- [ ] Not done: the common script's TV function (camera + jingle), the style-5
      window's own code (band rectangle / alpha are fitted), the ending credits
      movie (`staffroll.thp`, 109 MB) is not copied by Front1Import, cutscene
      framing on the Stand's TV is wider than the real game's (event camera aspect,
      not the TV).

## Round 45 (2026-12-15) - Hyper Mode / CALL / send-out from code (user request); the Shadow summary page; scents; items in battle; colosseum entrances; the credits floor; purification in play; cache 51 / 52 / 53

- [x] **Items in battle by keys** (scratch player): the battle player drives the battle bag
      (battle/Bag2, the field's bag) - pocket by left / right, row by down, A, USE - then
      Battle19's party / foe pick. Real app (h45a, NASCOUR): 5 HYPER POTIONs used through the
      bag's USE page, 0 failures (`h45a_b439_1_heal_item.png`).
- [x] **Hyper Mode as the code does it** (`battle/Hyper45.lua`, user request; FORMATS "Round 45"):
      entry BEFORE the move in the move canceller (rand % 100 < nature row +0x18 + heart level, and
      the move is SHADOW RUSH; round 20 rolled after the move and only when it hit); the self-cure
      (rand & 0xFF == 0 before each action: "came to its senses"); the end-of-turn line (30492)
      with sequence kind 2; outcome 6 by the held item (30481 / 30482), outcome 7 = 30483 (round 20
      showed 30484); past the chances' sum the order is obeyed; outcome 1's pool skips 0x163 /
      0x165; SHADOW RUSH in Hyper Mode gets a second critical roll (rand % 100 < 90, critcalc
      0x80227DB8); the entry / reminder sequences from the effect table (0x88 =
      wzx_hyper_pokemon_battle, 0x57) through fx/SeqPlayer1; Hyper Mode is the member's flag and
      outlives the battle (scents / Day Care / purification clear it), a faint ends it.
      Real app (h45d, Pyrite challenge battle 184, after the nature fix below, HYPER45=1 = the
      player orders SHADOW RUSH with Shadow members): MILTANK entered Hyper Mode before its
      SHADOW RUSH (`h45d_b184_4_hyper_enter.png`), the end-of-turn line (`h45d_b184_4_hyper_is.png`),
      the player's CALL (`h45d_b184_4_hyper_01.png`: "WES called MILTANK!") and "came to its
      senses from the trainer's call!" (`h45d_b184_4_hyper_02.png`); 11 entry rolls, 1 entry, 2
      Hyper Mode sequences played. Before the fix (h45a / h45b) 13 rolls never entered.
- [x] **CALL** (0x80212D6C): "WES called X!", "X!", then by Shadow / Hyper Mode / sleep: came to
      its senses (+ heart action 2, wakes it) / ignoring orders (wakes at chance / 2) / eagerly
      responded (wakes) / failed to hear / not listening. The CALL chance per heart level is the
      nature row's +0x1F.. (Round45Import): 100 for every nature and level on the USA disc.
      Round 20 only handled Hyper Mode and never woke a sleeper.
- [x] **The send-out heart drop** (user report): 0x8022E6F0 runs at the intro and at every
      switch-in's effects; its done flag (slot record 0xD1) is cleared by the switch-in animation
      (command 0x4E -> 0x80206C94), so EVERY send-out drops the gauge by action 0 (-1 point x the
      nature's pair). Round 20 dropped it once a battle. Real app (h45a, NASCOUR): STANTLER sent
      out 6 times, gauge 1000 -> 400 (logged 900->800, 800->700, 700->600, 600->500, 500->400),
      SKARMORY 12400 -> 12300, MILTANK 6600 -> 6500.
- [x] **The heart gauge on the field summary** (`field/Summary45.lua`): a Shadow member's info
      page is window 0x55 (0x80097480 by member field 0xC2): HEART GAUGE label, five segments
      (0x800963CC: lit by fifths, sprite 278, the partial one by the code's single-precision
      arithmetic), the heart line (11225 + level), the nature hidden below level 3 (message
      0x934). Real app: `h45a_002_summary_m5.png` (SKARMORY, 12500 / 13000: four segments + 28 of 36
      pixels of the fifth, "???? nature").
- [x] **Scents from the bag** (`field/Scent45.lua`): the scent handler 0x80022B3C - the item's
      "used" line, 15095, Hyper Mode cleared with 17015, heart action 4 x the item's factor (the
      row's +0x18: 1 / 2 / 3) and the "opened" line; the item is taken from the bag. Tested on
      invented data; no scent is in the bag on this save (not played).
- [x] **The colosseums' entrances** (user bug, `field/Colo45.lua`): the round scenes are the room
      scripts' (D4_casino_colo fns 5-12: crowd sounds, event camera, camera moves, the round's
      sets by native 97, the challenger's line, the battle); two pieces were missing - native 97's
      CHARACTER part (mode 0x20: the challenger rides the set's joint, e.g. the lift; modes 1 / 2:
      placed at the joint after the gate opens, mode 2 25.0 further along z: 0x80116470), and a
      PATH given to a row in the frame it is shown (native 50, then 72 / 73 / 74 before the field
      places the row) was dropped, so NASCOUR stood at his gate through his whole entrance
      (`h45a_scene_14.png` .. `h45a_scene_36.png`: 23 pictures, NASCOUR at 0,-160 in every one,
      `h45a_scene_20.png`). Both are fixed in code (tests); the fixed entrance is NOT yet seen in
      the real app (the run had the old code loaded).
- [x] **The credits** (`field/Ending45.lua`, Round45Import): D4_casino_colo's last function goes
      to floor 927 by native 95; that floor row has no script, its native Pre (a module-0
      relocation in common_rel) is 0x800361C0 = open movie/staffroll.thp + request song 0x4C9.
      Round45Import finds floor, function and song by shape and copies the movie (27 parts, 104
      MiB); native 95 to that floor now plays it full screen. HARNESS CHECK (not story play: the
      field steps called Warp24.change with the imported floor after the re-import, run imp52):
      the movie ran 74 s at the game's 30 frames a second (frame 2220 of 5250 when the check
      stopped) - `r45_credits_01.png` (the title card), `r45_credits_06.png` (the staff roll).
- [x] **Cache 51** (Round45Import: movie, scent rows, CALL chances, Hyper Mode sequence archives;
      re-imported in the real launcher, 531 s) **52** (+ the credits floor; re-imported, 317 s) and **53** (one final bump at the round's end for MODELS' follow-up import change; re-imported in the real launcher, 200 s, Round45Import's doc checked).
- [x] **Story** (real keys, no fixed seed, no teleports): from h44d_s28 the Pyrite Colosseum's
      challenge (battles 173-176, Lv 50-55 foes) won 4 / 4 (money 584 -> 6980, banked 6,396 paid
      by the receptionist); 5 HYPER POTIONs bought; Realgam's domes, tower and Colosseum again:
      NASCOUR (battle 439) LOST in 15 turns (the party Lv43-57 vs Lv50-56); a second Pyrite
      challenge (the next set, battles 177-180) won 4 / 4 (money 490 -> 7806 with the payout);
      STANTLER's gauge reached 0 by the send-out drops and walking (ready for the Relic Stone).
      EVICE and the ending were not reached.
- [x] **Found in play: every snagged member's nature was 255** (the Shadow rows' nature byte 0xFF
      was stored as the member's nature at the snag): every nature lookup failed - Hyper Mode's
      entry chance was 0 (11 SHADOW RUSH rolls in h45b, 2 in h45a, no entry), the heart pairs fell
      to 1:1, the summary had no nature name. Fixed in `battle/Hyper45.lua` (a battle's start sets a
      member's nature past 24 to pid % 25: RECONSTRUCTED Gen 3 rule, the builder's 0xFF case is not
      read) and in `Summary45` / `Scent45`. The stats of those members were computed without a
      nature (not recomputed).

- [x] **Purification end to end in the real app** (user request; round 29's Relic29, re-checked
      with everything since): STANTLER's gauge reached 0 legitimately (the send-out drops and
      walking, runs h45a-h45d: 1000 -> 0, no aid); its summary shows heart level 6 with no lit
      segment and the "final lock" line (`h45e_002_summary_m1.png`); Agate's Relic Stone (run h45f:
      the world map, the Relic Forest, M3_shrine_1F press plane 1): native 242 = 1, line 15119, the
      party pick (`h45f_004_relic_pick.png`), "opened the door to its heart" 15120
      (`h45f_004_relic_line02_15120.png`), the stored EXP 15115, two levels 17614
      (`h45f_004_relic_line05_17614.png`: Lv43 -> 45), the ribbon line 15116, the nickname
      question 15117 (NO); STANTLER Lv45 131 HP afterwards, no longer Shadow (its summary:
      `h45f_005_summary_m1.png`). NOT matching the game yet: the relic scene's 3D model, camera and
      effects (the `_rl` archive, process 3) are not drawn - the lines play over the field; the
      "door is open" notice the game gives when a gauge reaches 0 was not found in the step code
      (0x801ED3B8) this round. Also fixed on the way: the Shadow info page drew the nature line
      twice (round 15's placement used the window's lowest line, element 0x599).

| Checked | Where |
|---|---|
| Shadow summary page (window 0x55, gauge, heart line, hidden nature) | `h45a_002_summary_m5.png` |
| Pyrite challenge won x4 | `g45a_b17x_*_won_line.png`, run g45a |
| items used through the battle bag | `h45a_b439_1_heal_item.png`, run h45a log |
| the casino's final scene (camera, NASCOUR's lines, the gate) | `h45a_scene_01.png` .. `h45a_scene_36.png`, `h45a_s29_msg_21725.png` |
| tests | `tests/colosseum_round45_test.lua` 29 checks; the 82 colosseum tests of round 44 + this one: 83 / 83 pass |

## FX round 2 (2026-12-15) - the ball visible in send-outs, switches and the snag (user request); type-2 placement + effect scale from code; particle blend / budget

- [x] **Type-2 placement from code** (`battle/fx/Place2`, FORMATS "Type-2 placement, the effect scale, type 6"):
      every scene record is placed as 0x801D91EC does - the effect scale by size class x the move's special
      case (0x801D9950, read at import by running its instructions), scale-only scenes at the stage's
      origin, joint-constrained roots by the role's mode, riders on their anchor scene's joint (+0x64), the
      battler drawn into / out of the ball (OUT, DOWN-IN, SNATCH), type 6 hide / show. Round 1 put every
      scene at its battler: the snag's LAND / SHAKE balls sat at the POKeMON's feet while their (world-placed)
      cameras looked at the stage's centre - the ball was off-frame.
- [x] **Import** (`battle/fx/Fx2Import`, 2 `-- fx r2` lines in `FieldImport.lua`): `colosseum_fx2.lua` (1.9 MB:
      +0x64 words, type-2 bodies, 458 scene joint tracks, the scale tables). **Needs a cacheVersion bump**
      (older caches: round 1's placement).
- [x] **The send-out's shots**: each stage starts its own sequence's shot (THROW procedural at the trainer,
      OPEN its camera animation at the POKeMON, OUT procedural) with the near sign; round 37's open-then-out
      pair at the appear event is skipped while SnagFx1 plays the stages.
- [x] **Snag**: 3-shake caught and broke-free runs, ball visible through LAND, every SHAKE (the path's rock),
      MISS; POKE OUT shows the POKeMON again (type 6). Order / count from front/Snag1 (the catch roll), one
      shake sound per shake sequence, each shake 180 ticks (rock 90 + the rest of the sequence).
- [x] **Particles**: per-particle blend from the kind word (alpha / add / subtract / multiply, gfx round 3's
      reading of 0x8016AB94) for the battle sequences (Sludge Bomb's globs now darken); the PARTICLES density
      setting (LOW / phones 0.5) applied to them (JIT off: draw max 7.9 ms, was up to 14 ms).
- [x] **Moves**: the attack sequence head's motion word plays on the attacker (1..4); sequences carry the move
      and kind (attack 1 / damage 2) for the effect scale.
- [ ] Not done: Shadow Ball's unmirrored quarter-disc particles (alpha) still show square edges (mirror wrap
      / TEV not read); type-4 kinds 1-12; other effect classes (multi-hit); two-turn moves; the record end's
      constraint release; Dolphin side-by-side (no memory-card save past the Snag Machine; the gfx10 note:
      the bar talk loop).

| Checked | Where (scratch colosseum/fx2) |
|---|---|
| caught snag, 3 shakes | `out/sheet_caught3.png` (`shots/ca_*.png`) |
| broke-free snag, 2 shakes, miss, poke out | `out/sheet_brokefree.png` (`shots/bf_*.png`) |
| battle-start send-out THROW -> OPEN -> OUT | `out/sheet_sendout.png` (`shots/ob_*.png`) |
| Shadow Ball round 1 vs 2, Sludge Bomb | `out/sheet_shadowball_r1_vs_r2.png`, `out/sheet_sludgebomb_r2.png` |
| tests | `tests/colosseum_fx2_test.lua` 23 checks; all 89 colosseum tests pass |


## FX round 3 (2026-12-15) - particle seams (the "+" split), the Snag Ball in hand, Hyper Mode's red smoke, the far side's camera, model scenes checked

- [x] **The "+"-shaped translucent split** (user bug 1): round 1 drew a mirrored particle as 2 / 4 copies placed half
      the WHOLE quad from its centre - every mirrored particle had a cross-shaped gap, and its quarters read as squares
      (Shadow Ball, Sludge Bomb, Psychic ...). FROM CODE (0x8016AB94): GX_MIRROR wrap + a texture matrix (x2, T + 1);
      `ParticleDraw1` now draws ONE quad over the mirror-wrapped texture space (LOVE Quad + "mirroredrepeat"; seam-free
      bilinear across the mirror line); the copies stay as the fallback for NPOT pictures on GPUs without full NPOT
      (offsets fixed). Also from code: the particle TEV (0x8016EC1C) - opcode 0xAD's PRIM/ENV stage (colour = mix(env,
      prim, texel)) was missing; GX subtract unweighted; NEAR filters from kind 0x200.
- [x] **Audit, 36 moves + Shadow smoke / Hyper smoke** (scratch colosseum/fx3, battle 110, events injected): no seams
      left in any (`out/sheet_audit_A.png`, `_B.png`, `_C.png`; before / after `out/sheet_mirror_before_after.png`).
- [x] **The Snag Ball in Wes's hand** (user bug 3): the snag sequence hangs the ball on motion-row slot 6 = joint 1, a
      locator whose position RObj targets the snag hand (joint 32); the port's depth-first constraint pass copied the
      hand before the arm's own constraint moved it - the ball floated 1.5 units off the hand and drifted. `Attach3`: a
      joint the effects use takes its reference's FINAL position (Place2's joints, Cam36Battle.jointWorld for particles
      and shot targets). The send-out throw (`wzx_throw_*`, slot 7 -> joint 2 -> the right hand) follows too
      (`out/sheet_sn_hand.png` before, `out/sheet_sk_hand.png` after, `out/sheet_so_throw.png`).
- [x] **Hyper Mode's red smoke** (user bug 5): the entry sequence (kind 1, wzx_hyper_pokemon_battle) WAS started, but
      (a) its particles use opcode 0xAD (prim dark, env red-magenta) and were drawn texel x primary only - a black cloud;
      (b) the game waits for it (0x80208404 phase 2) and starts its shot - the port kept the idle shot (often the foe)
      and let the move start at once. `Hyper3` starts the shot and holds the line / next event until it has played out;
      the PRIM/ENV TEV gives the red smoke (`out/sheet_hy_k1.png` before, `out/sheet_hp_k1.png` after). Kind 2 (end of
      turn) is wzx_noeffect_damage on the USA disc: no smoke there by design. Kind 0 / 3 (the send-out's dark smoke)
      are the FRONT END's reveal (not touched; it gets the PRIM/ENV colours too).
- [x] **The far side's camera** (user bug 4): the game's battle runs along X (0x801C3430: battlers at x = +-40 s turned
      +-90, the foe's side flag = handler +0x76 -1 = mirror bit 4 = world Z, applied after the turn by 0x801786F4); the
      port's battle runs along Z (BattleApp's layout = the game's turned by RotY(-90)), and round 36 mirrored the far
      side's camera animations across the port's Z - the field axis - so a foe's move was seen from behind it instead of
      as the near side's mirror image. `CamAxes3` moves the mirror to the port's slot axis and turns world-placed
      animations (snag land / shake / miss, weather `_all`, colosseum intros) by -90; Place2 turns world-placed scenes
      likewise (`out/sheet_foe_surf_before_after.png`: top before, bottom after).
- [x] **Model scenes** (user bug 2): every move checked draws its type-2 scenes (a per-frame frustum audit of the live
      models in the harness: Bite's jaws, Hyper Beam's rings and spiral, Surf's wave curl and water, Ice Beam, Rain Dance
      / Sunny Day planes); a model viewer (`fh/steps_mview.lua`) shows them alone. The causes found were placement /
      framing (the far-side mirror above; a model behind the camera) and the battle start's field crash (below), not a
      missing import. Body words checked: clip 0 / -1, no loops on the disc.
- [x] **Field crash on the new cache** (found in play): a skinned field model with no clip made FieldActor.setRole's
      `self.clip = nil`, so `self.clip` fell through to `A.clip` (the function) and Skeleton.pose crashed; one `-- fx r3`
      line (FieldActor.lua:145, `or false`).
- [ ] Not done: type-4 kinds 1-12 (shakes / flashes; the parse table is 0x80363C70), generator flags, multi-hit class,
      two-turn moves, the lit particle TEV, Dolphin side-by-side, the battlers' own places (BattleApp's 22 / 36 / 78
      units along x / z vs the game's 30 s / 40 s along z / x - the battle owner's; CamAxes3 assumes the turn only).
- [x] Performance (battle 110, JIT off + PARTICLES 0.5): fx draw max 9.7 ms (r2 7.9 ms; the PRIM/ENV shader), avg
      frame 4.9 ms; JIT on full density draw max 6.8 ms. No import change, no cache bump.
- [x] Tests: `tests/colosseum_fx3_test.lua` 30 checks; `colosseum_fx2_test` pins round 2's own-axes placement
      (Place2.GAME_AXES = false); all 93 colosseum tests pass.

## Round 46 (2026-12-15) - the Relic Stone's purification scene from code (user bug, first priority); a trainer POKeMON's personality from the builder; after the credits; cache 54 / 55

- [x] **The purification scene** (`field/Relic46.lua`, `Round46Import.lua`; user bug "only the
      lines show"): after native 194's pick, start.dol fades out (0x801C41C8 (3, 0.5) + 0x801C40F0),
      pushes the relic floor 0x385 (0x800FF730: the floor whose archive is M3_shrine_1F_rl), fades in
      (1.0); the floor has no script, its native Main (0x8025ED4C, found through common_rel's
      relocation at the floor row + 0x40) makes the POKeMON (0x8025E0B0 -> 0x801DE190) and plays the
      list read by `lis ; addi r5 ; li r6, 4` - four kind-4 rows of the battle-event table
      (0x803727C8): wzx_relive_celebi_appear, wzx_relive_celebi_trail, wzx_relive_main,
      wzx_hiduki_look_f - one after another (0x8025DE54), then 0x8025E9BC (round 29's lines), fade out
      and back. The port draws the floor's stage (the cached room model), the POKeMON (its .pkx model,
      the sequence head's motion), the sequences through the MOVE FX agent's SeqPlayer1 (CELEBI's
      scene model, particle banks, colours on the stage / screen, sounds 0x47F / 0x480 / 0x481) and
      each sequence's camera animation (BattleCam36.shot's sequence branch, the POKeMON as the
      handler). **Real app, run j46b** (labelled AID: MILTANK's heart counter set to 0 at the start -
      no gauge is at 0 on the story checkpoints; the run's saves were not used for the story): the
      fade out / in (`j46b_relic_01_out.png`, `j46b_relic_04_in.png`), CELEBI appearing over the
      forest with its sparkles (`j46b_relic_10_seqs.png`), CELEBI's trail beside MILTANK
      (`j46b_relic_37_seqs.png`), the purification glow and lens flares on MILTANK
      (`j46b_relic_52_seqs.png`), MILTANK looking forward (`j46b_relic_64_seqs.png`), the lines over
      the stage (`j46b_relic_73_lines.png`), 80 pictures over 24 s (`j46b_relic_01..80`); the lines
      15120 / 15115 / 15116 / 15117 and the nickname question as before; back in M3_shrine_1F.
      Run j46a (before the camera fix) showed the floor's still camera only: the POKeMON stood far
      up the steps (`j46a_relic_57_seqs.png`) - the sequences carry their own cameras.
- [x] **The "door is open" notice**: not in the game's step code (0x801ED3B8 counts steps, the heart
      change every 256 steps, story variable 0xD1 up to 10000) - the summary's level-0 heart line is
      the only notice (round 45's page shows it).
- [x] **Nature 255 from the game's builder** (`battle/Nature46.lua`): 0x801F9F78 reads the row's
      gender / nature as signed bytes through the table getter 0x801FB1C0 (fields 26 / 27) and the
      personality comes from the loop 0x80124410 (rand16 << 16 | rand16 until the gender (ratio >
      low byte = female, fixed-gender species skipped), the nature (pid % 25) and "not shiny" hold).
      No nature is stored: a 0xFF row takes the drawn personality's. The port now draws a
      personality for every foe with the battle's random numbers (nature, gender, stats recomputed
      from it), keeps it on the member at the snag, and fixes saved members (nature past 24) BEFORE
      the battle's stats are computed (their nature from their personality; one drawn by the loop
      when they have none). RECONSTRUCTED: the id word for the shiny test (0 here).
- [x] **After the credits** (`field/Ending46.lua`, the floor's native Main 0x80035F64 / Post
      0x80035F34): flag 0x478 when 0x476 is set, the save question 0x444C with YES / NO (YES = the
      field's save; 0x3C02 never applies to the port's one save), then process 2 = the title
      (a new front end on the runtime's host). HARNESS-checked only (see below).
- [x] **Cache 54** re-imported first (99 s; the coordinator's bump; published to shared_cache54 under
      the new shared import lock) and **55** (Round46Import; 165 s; shared_cache55).
- [x] **NASCOUR's walk-in with Colo45** (round 45's held path): in run i46c he walks in from his
      gate to his spot (`i46c_scene_12.png` .. `i46c_scene_30.png`; round 45's `h45a_scene_20.png`
      had him standing at the gate through the scene).
- [x] **Story** (real keys, no fixed seed): Pyrite challenges 185-188 (MEGANIUM lead), 173-176
      (ESPEON lead), 177-180 (STANTLER lead), 181-184 - 16 / 16 won; 4 ULTRA + 3 TIMER BALLs (the
      Outskirt Stand, mart 2), 19 HYPER POTIONs + 4 REVIVEs (Pyrite); **NASCOUR (439) WON in 14 turns,
      METAGROSS SNAGGED** (`i46c_b439_1_gotcha.png`, `i46c_b439_1_won_line.png`); **EVICE (441) LOST
      twice** (`i46c_b441_2_lost_line.png`; run i46e with METAGROSS from the PC: lost in 14 turns).
      Ending NOT reached in play. Nature46 in play: 17 foes given personalities in i46e, METAGROSS's
      kept at the snag (i46c). Last checkpoint i46e_s42 (S1_shop_1F after the whiteout, money 763).
- [x] **Aids**: one labelled aid in the relic proof runs only (j46a / j46b: MILTANK's heart counter
      0); none in the story runs. Unintended: run e46's launcher steps re-imported cache 55 once
      without the shared lock (no other import running).

| Checked | Where |
|---|---|
| relic scene frame sequence | `j46b_relic_01_out.png` .. `j46b_relic_80_lines.png` (run j46b) |
| relic floor camera only (before the fix) | `j46a_relic_57_seqs.png` |
| after the credits (harness) | `r46_end_01_credits.png`, `r46_end_02_question.png`, `r46_end_12_after.png` (the title) |
| NASCOUR's walk-in | `i46c_scene_01.png` .. `i46c_scene_36.png` |
| NASCOUR won, METAGROSS snagged | `i46c_b439_1_gotcha.png`, `i46c_b439_1_won_line.png` |
| tests | `tests/colosseum_round46_test.lua` 22 checks; the 83 colosseum tests of round 45 + this one: 84 / 84 pass |

## Round 47 (2026-12-15) - EVICE beaten, the ending / credits / save question / title in play; revives + X items in battle; members' stats from their record; MILTANK + SKARMORY purified in play; cache 56 / 57

- [x] **The ending in play** (real keys, no fixed seed, no teleports / story / stat / item edits): EVICE (441) WON in
      22 turns (k47e), then from the same pre-casino checkpoint k47e_s58 again in 21 (k47f) and 15 (k47g):
      `k47e_b441_13_won_line.png`; the casino's closing scene (`k47e_scene_61..80.png`), the staffroll
      (`k47f_end_01..13_credits.png`, about 170 s), the save question (`k47f_end_15_question.png`), the title
      (`k47f_end_16_question.png`), the menu (`k47f_end_17_question.png`), CONTINUE's panel (`k47f_end_20_question.png`).
- [x] **Ending46 fix**: in play the YES save was HELD by SaveRules43 (the casino's scene thread still ran) and
      DROPPED when the field quit for the title; YES now saves through SaveRules43.explicit (k47g: the save holds flag
      0x478). Post-game CONTINUE (k47g): back in D4_casino_colo, EVICE's pre-battle scene plays again - flag 1143 is
      missing from the save (PLAN "Where round 47 left it").
- [x] **Items in battle** (`battle/Items47.lua`): REVIVE on a fainted member (half HP from the effect row's 254),
      X items straight to the user; the same effect-row rules as the trainers' items (Battle26AI). In play: REVIVEs
      used in every EVICE fight (k47a..g logs "r47: revive").
- [x] **Members' stats** (`battle/Stats47.lua`): the six stats from the member's IVs / EVs / nature / level in
      battle, at the level-up and on the INFO page; the Shadow INFO page now shows stats (`k47b_006_summary_m5.png`
      METAGROSS, `k47c_039_summary_m4.png` SKARMORY); a Lv62 UMBREON no longer shows its Lv26 numbers.
- [x] **Summary45 fix**: round 15's nature line leaked the hidden nature on window 0x55 (`k47b_006_summary_m5.png`:
      "CAREFUL nature" above "???? nature"); kept off (`k47c_039_summary_m4.png`: one line).
- [x] **SHADOW RUSH neutral** checked in code (0x802274F0 skips 0xA5 / 0x164); the port's rule stands.
- [x] **Story**: Pyrite challenges 173-188 nine times, 36 / 36 won; VIVID SCENTs from Agate (mart 6, M3_shop_1F row 1):
      MILTANK (6) and SKARMORY (18) to heart 0, both PURIFIED at the Relic Stone in play with Relic46's scene
      (`k47c_relic_01..35`, `k47d` likewise); METAGROSS 13050 -> 7800. EVICE lost in k47a / k47b / k47d (19, 10, 14
      turns), won in k47e / f / g. TYRANITAR not snagged (KO'd each time). Party at the end: UMBREON 66, ESPEON 54,
      SKARMORY 52, MILTANK 51, STANTLER 50, METAGROSS 50 (Shadow).
- [x] **Aids**: none. The EVICE wins k47f / k47g replayed the battle from checkpoint k47e_s58 (the game's own save
      before the casino) to take the ending's pictures; k47e's win ran into a driver crash during the title.
- [x] **Cache 56** imported (61 s, shared_cache56) and **57** (FRONT Front1Import v5 / v6 + FX Fx4Import v1 / v2;
      shared_cache57), both under the import lock.
- [x] Tests: `tests/colosseum_round47_test.lua` 24 checks; colosseum tests all pass (see the report).
- [ ] Not done: the post-game CONTINUE (flag 1143), TYRANITAR / missed Shadow POKeMON, METAGROSS's purification,
      EV gain, look-at-Wes / Rui's head, battle mode +0x76, DNA lock 3D panel, tower lift sound.

## Round 48 (2026-12-16) - the colosseum challenges' presentation in battle from code (user question); the post-game start after the credits; two-turn moves; cache 58 / 59

- [x] **User question answered from code**: the story's challenge rounds were NOT presented as the game does. The
      game shows them inside the BATTLE (phase 0x8020C15C, before the sides / send-outs), not in the room scripts
      (only Realgam's casino has round scenes in its script, ported in rounds 45 / 46): crowd loop (field +0x10),
      the colosseum's fly-over camera (field +0x08, wzx_colo_intro_<arena>) together with the round's name (battle
      +0x14, wzx_battle_name_01 / 02 / semi / final `_scenario`: a camera-front card + the announcer's sound 973),
      A skips; then a random trainer-entrance camera (kind +0x17) with the trainer's line; then the round's song.
- [x] **Ported** (`Round48Import.lua`, `battle/Colo48.lua`): all of the above from the imported rows. In play
      (real app, real keys): Pyrite 173-176 three times (m48b / m48c / m48d, 12 / 12 won): the full fly-over
      (`m48c_b173_1_c48_intro_01..28.png`), the entrance camera (`m48b_b173_1_c48_enter_06.png`), crowd 0x3D7,
      round songs 0x1A / 0x17 / 0x18 / final 0x3F8 (run logs); EVICE (441, Realgam) with the casino crowd and the
      entrance (`m48a_b441_1_c48_enter_01..07.png`) after the casino's own scene (`m48a_scene_*.png`).
- [ ] **The round card** (kind-11 camera-front model with a material animation): drawn by Colo48 every frame of
      the fly-over (HUD `cards 2 draws 162 err -`, m48e) but NOT visible in the pictures - open. Phenac Stadium is
      closed on the post-game save (value 2464 = 0: only "Welcome", `m48b_s16_msg_20008.png`); The Under not reached
      (m48d: the walk from the UFO platform to M4_enter_1F failed, no teleport).
- [x] **Post-game** (`field/Ending48.lua`): the credits Main's last call is native 95's function (floor 2 entry 1 =
      S1_shop_1F), not the title; the save words 5 / 7 / 8 are the restart place. In play (m48a): EVICE won in 17
      turns, credits, YES, Wes in the Outskirt Stand's diner (`m48a_end_after_4.png`), saved there with flags
      1141..1144; CONTINUE from that save (m48b / m48c / m48d) starts there. Round 47's "flag 1143 missing" was a
      checkpoint taken after CONTINUE ran the casino's post-game reset (fn 2).
- [x] **Two-turn moves** (`battle/Charge48.lua`): effects 39 / 75 / 145 / 151 / 155 charge on the first turn
      (event.charge = true, the charge line 30081..30088), the second turn uses the move (charge = false); Fly /
      Dig / Dive / Bounce out of reach while charged. Tests only (no two-turn move in the played battles).
- [x] **Battle player** (scratch): a hit on a foe the mate already KOs is skipped when the redirect would land on
      the spared Shadow foe (the new-foe targeting bug of round 47).
- [x] **Cache 58** (FRONT r6 Front1Import v7; 66 s, shared_cache58), **59** (Round48Import; 45 s, shared_cache59) and
      **60** (final bump for MODELS r10's BumpTObj10; shared_cache60), all under the import lock.
- [x] Tests: `tests/colosseum_round48_test.lua` 34 checks; colosseum tests 108 / 109 (plus3 "six tabs": COLOSSEUM+'s
      editor, not touched here).
- [ ] Not done: METAGROSS's purification, EV gain, look-at-Wes / Rui's head, Mt. Battle in play.

## Round 51 (2026-12-16) - user bugs: Rui's rescue clip, seated people standing on talk, talk turns / head looks from code; cache 69

- [x] **Cache 69** (Round51Import) imported under the lock (122 s), shared_cache69 published.
- [x] **Rui's rescue**: a row shown by a script is placed in the same step (field/Round51); M1_out fn 6's clip 2
      plays (run r51a from r22 checkpoint d22c_s05: arrival, Folly battle 14 won, A at the bag, SPEED 1 frames
      r51a_w02_0249..0361, sheet r51/sheets/r51a_rescue_sheet.png).
- [x] **Seated customers** (S1_shop_1F): natives 65 / 66 / 67 / 181 = head looks, native 54 / 55 talk rule from the
      flag word, the A press turns the player. Before t51b_w01_0025.png (standing), after t51c_w01_0091.png (seated,
      turned toward Wes); rows with the look bit keep their body and look with the head.
- [x] Native 164 ported; Rui looks at Wes while following; King's Rock from the move byte.
- [x] Harness: player35 picks targets through front r8's picker (c.foes gone).
- [x] Tests: `tests/colosseum_round51_test.lua` 36 checks; Colosseum list 131 / 132 (colosseum_plus10's doc check
      fails - another agent's round in progress, not touched here).
- [ ] Not done: Wes's turn in an NPC-initiated scene seen in play, Phenac from a new game, the AI's item reads,
      METAGROSS's purification.

## Round 50 (2026-12-16) - held items in battle from code, the gender signs' "??", native 51's clip rate; cache 66 / 67

- [x] **Cache 66** (DEX r2's EggImport) imported first under the lock (142 s; shared_cache66); **67** at the end
      (MsgTable's colour code; 197 s; shared_cache67).
- [x] **Held items** (`battle/Held50`, FORMATS "Held items in battle"): Colosseum's item code is Gen 3's hold-effect
      engine; hook points, thresholds, the type table and the species items read from start.dol; the item rows'
      hold effect / parameter from the cache. Berries (HP, cures, Lum, Leppa, flavour berries with the nature's
      dislike, pinch berries, Lansat, Starf), Leftovers, Shell Bell, Quick Claw, King's Rock, BrightPowder / Lax
      Incense, Focus Band, Scope Lens / Lucky Punch / Stick, the 17 type items, Choice Band (+ its lock line), Soul Dew,
      DeepSea Tooth / Scale, Light Ball, Metal Powder, Thick Club, White Herb (+ on entry), Mental Herb, Macho Brace
      (speed; EVs doubled), Exp. Share, Lucky Egg, Smoke Ball (Colosseum+ wild RUN); Amulet Coin (Prize26) and
      Everstone (Evo30) were already in. The berry sequence wzx_kinomi_status plays on the holder before each line.
      Items used up leave the party member (Gen 3); Battle Mode plays on copies. Battle Mode installs it too.
- [x] **In play** (real app, The Under 349-352 twice; labelled aid: held items set on the party by a harness fixture
      - the save has no Poke Coupons for the prize items; the White Herb GIVEN through the field bag with keys;
      SPEED 4, SPEED 1 with pictures at each item's first event): 349-352 x3, 353-356, 357-360 - 20 / 20 won. Seen:
      LEFTOVERS and SHELL BELL lines with the berry sequence (h50a), CHOICE BAND's lock line x8 + boosts with
      TWISTEDSPOON (h50b), SITRUS BERRY 30 HP, eaten and gone from the party (h50c, camera on the holder), QUICK CLAW 1,
      SCOPE LENS 13 stage rolls (2 crits changed), BRIGHTPOWDER 5 (HELDSTATS lines). KING'S ROCK / FOCUS BAND held for 4
      battles without a trigger; WHITE HERB given by keys, no stat drop met. Scratch kit colosseum/r50 (NOTES.txt).
- [x] **"??" by names** (user bug): message 0xD67 / 0xD68 = colour code 0x08 (4 argument bytes) + sign; MsgTable read
      none. Fixed (MsgTable, Gender50 repair for older caches, sign in the message's colour): party, summary (sign box,
      and the ITEM box now names the held item), Battle Mode pages. Before / after `h50a_001_party_before.png` /
      `h50a_001_party_after.png` (scratch r50/shots_app). Eggs' party slots drop the "Lv" label and HP frame.
- [x] **Native 51** one-shot clips at 0.5 a tick, ended at the end frame (FieldCutscene, 2 lines).
- [x] Tests: `tests/colosseum_round50_test.lua` 35 checks; the Colosseum list 115 / 115.
- [ ] Not done: the trainer AI's item reads, King's Rock's move flag from the disc, Cleanse Tag, Phenac from a new
      game, METAGROSS's purification, the look-at-Wes flag / Rui's head turn.

## Round 49 (2026-12-16) - the round cards visible, the presentation step's other parts, the UFO ride bug, The Under's challenge in play; cache 61 / 62 / 63

- [x] **Cache 61** imported first under the lock (60 s; shared_cache61), **62** (FX r7 Fx7Import + Round49Import; 63 s;
      shared_cache62), **63** (FRONT r7 Front1Import v9; shared_cache63).
- [x] **The round card** (round 48's "drawn but invisible"): dumped in a LOVE harness (materials + .cman: clear quad,
      black shadow band alpha 0.6, gold name alpha 1, fade from frame ~150 of 199): the data was right; drawn on the
      screen pass the card's front faces were culled (CmdlMesh's cull mapping is the canvas one). Then in The Under the
      cards took the screen pass's state (name without shadow, round line missing): the cards now draw into a canvas
      of their own with the graphics frame set aside. In play (SPEED 1 for the presentation): Pyrite 173-176
      `m49a_b173_intro_sheet.png`, `m49a_rounds_4.png` (BATTLE 1 / BATTLE 2 / SEMIFINAL / FINAL under "PYRITE
      COLOSSEUM"); The Under 345-348 `m49a_under_rounds_4.png` (before the own-canvas fix: name only) and `m49b_b349_intro_sheet.png` (after: "UNDER
      COLOSSEUM / BATTLE 1" with its shadow band; m49b played the Under's second set 349-352, 4 / 4 won).
- [x] **From code** (FORMATS "The presentation step's other parts"): random entrance pick inside the fly-over block
      without a line; the trainer's pre-battle line over wzx_intro_zako (0x5F) replacing Battle19's plain line; the
      line-0x766D entrance with the trainer's own sequence (+0x0C, else 0x5F); class songs as the music's third case.
      In play: battle 173 "trainer line 16629 over 1537", "trainer entrance 1537".
- [x] **The colosseum names**: no kind-4 number maps to wzx_colo_name_*; the name in play is the fly-over's own card.
- [x] **UFO ride bug (user)**: native 168 never ended a ride (FieldScene8's handler shadowed Ride9's): riders stayed on
      the UFO's joint and the stop's native 59 placed them relative to it. Fixed (FieldScene8, 1 line). In play
      (SPEED 1 frames): F-DISK out `u49d_ride1_sheet.png` + back `u49d_ride2_sheet.png`, R-DISK out
      `u49e_ride1_sheet.png` + back `u49e_ride2_sheet.png` - all four pass; before: `u49b` (Wes at -30.5, 50, -569,
      no floor; attach 2 detach 0). Disks 505-507 (g5 3..5) are scripted but not held on any save.
- [x] **The Under's challenge in play** (post-game, no teleport): UFO -> M4_enter_1F -> 345-348 won 4 / 4.
      Pyrite 173-176 4 / 4 in the same run (m49a: 8 / 8, no aids).
- [x] **Phenac Stadium**: not openable on any save since round 25 (value 2464 <- M2_out fn 7 battle with 2523 set,
      1043 clear; 2523 <- an M2_enter_1F talk with 1032 / 1033 / 2257 clear; no checkpoint ever had 2523).
- [x] **EV gain** (battle/Ev49; yields from the disc, caps reconstructed). **Rui's follow** (Partner44: newest clear
      trail point, walk only). Tests: `tests/colosseum_round49_test.lua` 28 checks.
- [ ] Not done: METAGROSS's purification, the look-at-Wes flag / Rui's head turn, Mt. Battle / Realgam post-game in
      play, Phenac from a new game, the game's own EV code, Cmd4's kind-11 overlays (same screen pass - FX).

## FX round 4 (2026-12-16) - type-4 effect commands 1..12 from code, later targets / hits, the battle layout (proposal), coordinator findings

- [x] **Type-4 commands** (`battle/fx/Fx4Import` + `Cmd4`, FORMATS "Type-4 effect commands"): the disc holds kinds 1,
      5, 8, 9, 11, 12 besides 0 (no shakes / rumble among them). Now played: kind 9 AFTERIMAGES (Quick Attack, Extreme
      Speed, Mach Punch ...) and SCREEN MOTION BLUR (Agility, Double Team, Sunny Day ...), kind 12 SCREEN DISTORTION
      (Psychic, Confusion, Hypnosis, Thunder Wave ... 39 records; the warp pictures imported), kind 8 the battler
      MIRRORING the scene (Iron Defense, Metal Claw, Iron Tail, Harden, Transform ...), kind 5 MODEL FLIGHTS (Razor
      Leaf, Petal Dance, Feather Dance, Leaf Blade, Magical Leaf), kind 11 VIEW-FILLING MODELS (Sandstorm, titles).
      Kind 1 (Thunder) imported, not drawn. **Import changed: needs a cacheVersion bump** (older caches: no kind
      1..12 commands, as before). Sheets (scratch colosseum/fx4/out): `sheet_b_psychic_off_on.png`,
      `sheet_b_irondef_quick.png`, `sheet_a_agility.png`, `sheet_c_leaves.png`, `sheet_d_sand_tw.png`.
- [x] **Later targets / later hits** (`Spread4`): a spread move's second target now plays its damage sequence (target
      kinds 1 / 4 / 6), a multi-hit move's later hits play both sequences (run h: 8 later hits, run s: Surf's
      second target).
- [x] **Battle layout from code** (`Layout4`, OFF): the game's places in the port's axes (singles on the centre line,
      40 s / 65 s, doubles +-30 s, s by the biggest size class, stage scale) - a proposal for STORY; CamAxes3 keeps
      compensating the turn. Shots `sheet_L_layout_off_on.png`.
- [x] **Coordinator findings (FRONT r4)**: (1) particle generator scale by size class in battle (SeqPlayer1.genScale;
      Flamethrower on BARBOACH: `sheet_g2_genscale_off_on.png` - before, the burst filled the screen); (2)
      ParticleDraw1 keeps the caller's shader around PRIM / ENV particles and takes opts.envShader (SP.draw passes
      s.envShader / app.envShader); (3) `Tint4`: battler colour keys as multiply / add passes over the drawn model,
      shown with the next-gen material shaders (Outrage's red: `sheet_u_tint_off_on.png`).
- [ ] Not done: kind 1 bolts, kind 11's generator, the two-turn moves' first turn, the ball after the last shake,
      lit particle TEV, Bite's jaws vs graphics settings, Dolphin comparison (no memory-card save; not attempted).
- [x] Performance (battle 110): JIT on - afterimages max 8.3 ms (16 ghosts), mirror 3.1 ms, warps / blur 1.4 ms;
      JIT off + LOW - afterimages 4.1 ms (6), mirror max 15.2 ms (one frame; includes its shader build, not split out), pre-pass 1.6 ms.
- [x] Tests: `tests/colosseum_fx4_test.lua` 51 checks; all 97 colosseum tests pass.

## FX round 5 (2026-12-16) - Thunder's bolts from code, effect classes by move number (two-turn first turn, multi-hit later hits), type-6 hold, the layout evidence, Dolphin side by side

- [x] **Type-4 kind 1, THUNDER's bolts** (`battle/fx/Bolt5`, via `Cmd4`; FORMATS "Thunder's bolts ... (fx round 5)"): the
      generator 0x8013A1D4 (recursive branching points, trunk to the ground, branch chance / depth / taper), the lives
      of n bolts, per-frame jitter and fade, the bolt growing down from the sky over its first half, camera-facing
      additive quads with the disc picture. Round 4 read the integers as floats: **Fx4Import is now version 2 (needs
      the planned cacheVersion bump; older caches draw no bolts)**. Sheets (scratch colosseum/fx5/out):
      `sheet_thu_overview.png` (a far scratch camera: branching bolts onto the target), `sheet_thu_off_on.png`.
- [x] **Kind 11's generator**: dead code on this disc (the parse zeroes the bank handle; every D+0x0C is 0) - nothing
      to play beyond the model, which round 4 draws.
- [x] **Effect classes by MOVE NUMBER** (`battle/fx/Class5`, Fx4Import v2 `classes` from 0x8035C430): rounds 1 / 4 took
      the index for an effect id; it is the move number. TWO-TURN (Fly, Dig, Solar Beam, Razor Wind, Skull Bash, Sky
      Attack, Bide, Dive, Bounce): the first turn plays the attacker's kind-3 charge sequence; the port's rules (STORY)
      resolve them in one turn, so the charge plays first and the attack after it in that event (reconstructed
      compression; an attack event's `charge` = true / false is honoured once the rules mark turns). MULTI-HIT /
      TRIPLE KICK later hits: the defender's sequence only (Spread4 asks Class5; round 4 played both). SELF (44 moves)
      and TARGET-STATUS (22) classes: no wait; NONE (Teleport, Mirror Move ...): no sequence.
- [x] **Type-6 commands 5 / 6** (`Place2.hold / unhold`): FLY's charge leaves the battler up in the sky until its attack
      releases it (before: back on the ground at once). Frames: `sheet_fly4.png` (charge, held), `sheet_fly5.png`
      (attack, release, damage), DIG `sheet_dig.png`.
- [x] **Layout4 evidence note**: FORMATS fx round 5, "Layout4 evidence" (what moves in BattleApp / Battle19 / online
      places, the idle camera, CamAxes3, Place2; what does not). Not switched on.
- [x] **Dolphin side by side** (gfx9's BATTLE NOW movie extended: LUDICOLO vs SHUCKLE, Phenac Stadium, Dolphin at
      speed 1.0 with a peek every ~0.31 s; the port with the same species / moves / stage, scratch aid): RAIN DANCE
      `cmp_raindance.png`, ASTONISH `cmp_astonish.png`, GIGA DRAIN `cmp_gigadrain.png`, SURF `cmp_surf.png`; also in
      the captures: SHUCKLE's WRAP, TOXIC, DOUBLE TEAM, the send-out (dol/shots f2_q*, f3_q*). Findings:
      (1) the PROCEDURAL shots (no camera DAT: Rain Dance, Astonish, Giga Drain) are ~2-2.5x too tight (Rain Dance: port
      eye 50 units at fov 29 -> LUDICOLO 58 % of the view height, the game ~25 %); camera-animation shots (Surf) match
      in size. (2) ASTONISH: the game opens close on the message, then a wide shot from Wes's side while LUDICOLO jumps;
      the port's eye sits in front of the attacker on the foe's side, so the jump runs into the camera (extreme
      close-up). (3) GIGA DRAIN: the game shows the drain stream flying from SHUCKLE back to LUDICOLO - the drain class
      0x80210D04 (not read) is the likely source; the port shows only the glow on SHUCKLE.
- [ ] Not done: the procedural shot fix (read 0x801D4FB8 / 0x801D44C4 against the numbers above; the bind-pose box is
      the first suspect), the drain class, the switch send-out run, the ball after the last shake, lit particle TEV, fx
      models' lighting, motion words 5 / 6 (Fly's own up / down clips; Fx2 plays 1..4 only), doubles vs Dolphin (BATTLE
      NOW is single).
- [x] Performance (THUNDER, battle 10): bolts draw max 3.6 ms JIT on (pre-pass 4.9 ms), 7.3 ms JIT off + LOW density
      (first frame includes the mesh build).
- [x] Tests: `tests/colosseum_fx5_test.lua` 46 checks; all 102 colosseum tests pass.

## FX round 6 (2026-12-16) - the procedural camera's size, its world axes, the drain classes, motion words 5..15

- [x] **Procedural camera too tight** (`battle/fx/Shot6`; FORMATS "fx round 6"): the box / fov / distance code
      (0x801D4FB8, 0x801D44C4, 0x801D349C, the box walk 0x800EB268) re-read: with the drawn model's box the
      code cannot frame a battler below ~42 % of the view height, Dolphin shows LUDICOLO at 25-45 %.
      RECONSTRUCTED fix: the box from single-joint world matrices without the inverse bind, measured once at
      the idle's frame 0 (as the game measures) - LUDICOLO now 20-35 % (sheets `cmp6_raindance.png`,
      `cmp6_astonish.png`, `cmp6_gigadrain.png`); SHUCKLE still ~1.7x tight (`cmp6_shuckle.png`).
- [x] **Astonish's side**: the procedural kind 1 (a truck along the game's world X) and the 0x400000 slot test
      now use the port's axes (kind 1 was along the battle axis = straight in front of / behind the attacker,
      the jump ran into the camera). The game's shot kind is random among the flags' candidates; the
      extreme close-up is gone (`cmp6_astonish.png`).
- [x] **Drain classes** (`battle/fx/Drain6`): phase 1 plays the user's kind-3 sequence (no wait, its shot at the
      user) when the drained HP comes in. Not done: the stream / beam particles (GPT1 generator aiming at the
      other battler) - the port plays the sequence's glow and sparks only.
- [x] **Motion words** (`Fx6.motionWord`): 0x801DC620's rule; Fx2 and Class5 play words 1..15 (Fly 5 / 6 on
      models with those clips; LUDICOLO has none).
- [ ] Not done: the game's real box (GDB stub tried - the movie does not drive the game under the stub),
      the stream particles, the switch send-out run, the ball after the last shake, lit particle TEV / fx
      model lighting, doubles vs Dolphin (BATTLE NOW is single; no save / movie reaches a double battle).
      Seen: DOUBLE TEAM draws SHUCKLE as a black silhouette in the port (`cmp6_shuckle.png`).
- [x] Tests: `tests/colosseum_fx6_test.lua` 27 checks.


## Move FX round 7 (2026-12-16) - battle transitions, Double Team, leads

- [x] **Battle transitions from code** (`battle/fx/Trans7.lua`, `battle/fx/Fx7Import.lua`; FORMATS "The battle
      transitions"): every story / trainer battle started by natives 102 / 152 now plays its battle row's transition
      (+0x10 -> table 0x80375980): swirl feedback (sideways / up-down, random), the Poke Ball ring, the rolling
      Poke Balls, the water ripple, the fade, the black hold; the row's sound; the 1.0 s reveal into the battle;
      the battle's end fades to black over 1.0 s and the field comes back from black over 0.5 s (won battles).
      Frame sequences at SPEED 1: scratch fx7 `out/s_trA.png` (ring, WILLIE) .. `s_trD3.png` (water, EVICE).
      Needs a cacheVersion bump (Fx7Import); older caches use the random swirl for every battle.
- [x] **Double Team** (`battle/fx/Tint4.lua`): the black user is the game's (Dolphin `cmp7_doubleteam.png`);
      afterimages take a share of the key.
- [ ] Not done: the drain stream / target-ward generators (lead at 0x801D8B38 in FORMATS), the small battlers'
      box rule, the switch send-out run, the ball after the last shake; Dolphin frames of a transition (the
      peek captures freeze while the battle loads); Battle Mode / link battles start without a transition.
- [x] Tests: `tests/colosseum_fx7_test.lua` 36 checks.

## Move FX round 8 (2026-12-16) - SELF-DESTRUCT, kind-11 overlays, drain order

- [x] **SELF-DESTRUCT / EXPLOSION** (`battle/fx/Boom8.lua`; FORMATS "SELF-DESTRUCT / EXPLOSION ..."): from effect 7's
      battle script - "used" line, the user's HP box to 0 at once, the animation (also on a miss), every target of
      kind 6 hit (no spread cut), the defense halved, the user faints after the last target even on a miss, DAMP
      stops the move with its line. Frame sequences at SPEED 1: scratch fx8 `out/b1_a.png` / `b1_b.png` (after),
      `log_b0.txt` (before: no HP drop, no faint).
- [x] **Species' own sequences** (`Fx8Import` / `Fx8`): 344 species rows (GRAVELER / ELECTRODE booms, BLASTOISE's
      HYDRO PUMP ...) replace the move's sequences; the shot follows them.
- [x] **End markers** (type-1 timers): the attacker's wait ends at the sequence's timer (Tackle 133 of 250 ticks ...).
- [x] **Kind-11 overlays** (`Cmd4`): SANDSTORM's sand screen now shows (material-clip lifetime, own canvas, drawn
      after the particles) - `out/sandstorm_before_after.png`. Other screen-pass draws checked: none use models.
- [x] **Drain order** (`battle/fx/Drain8.lua`): the drain + its stream before the target's faint (`out/dr3.png`).
- [ ] Not done: the aimed stream generators, the small battlers' box, the switch send-out run, the ball after the
      last shake, Battle Mode / link transitions; Dolphin compare (no save / movie reaches a SELF-DESTRUCT).
- [x] Needs a cacheVersion bump (Fx8Import). Tests: `tests/colosseum_fx8_test.lua` 35 checks; 117/117.


## Move FX round 9 (2026-12-16) - the send-out run, the snag ball after the last shake, Battle Mode / link transitions

- [x] **The player's send-out** (`battle/fx/SendOut9.lua` via "-- fx r9" lines in `fx/SnagFx1`; FORMATS "The send-out
      run ..."): one THROW per trainer (the port threw once per POKeMON), each stage waited to its end marker (THROW
      42 / OPEN 50 / OUT ~120-148 ticks instead of 70 / 180 / 180), the POKeMON of a side one after another (0x8020CE38),
      the HP box opened when OPEN starts (the ball still in the air, as Dolphin shows), the cry at OUT. LUDICOLO's
      single send-out 7.2 s -> 3.55 s (Dolphin BATTLE NOW ~4 s from "Go!" to the menu); the empty second after the
      open flash is gone. Frames at SPEED 1, port vs Dolphin: scratch fx9 `out/cmp9_sendout.png` (before: `out/b0.png`,
      after: `out/a1.png`).
- [x] **The snag ball** (`battle/fx/Snag9.lua`): snag steps waited to their end markers (the thrower's ATTACK 8.4 s ->
      3.6 s, SHAKE 3 s -> 1.33 s each), SHAKE restarted (one loaded sequence), LAND / SHAKE / MISS held at their marker
      so the ball stays on the ground after the last shake until the snag ends (0x802087C0 mode 4 runs last). Caught:
      `out/c3.png`; broke free: `out/c4.png`.
- [x] **BATTLE MODE / link battle transitions** (`battle/fx/Trans9.lua`, lines in `front/BattleMode5` and
      `online/ColoOnline`): 0x80069A60's rows 0x20A / 0x20B / 0x20C -> transition row 3 (rolling Poke Balls, sound
      1127) over the menu's last frame, the reveal into the battle, the end to black over 1.0 s. Real app (SPEED 1):
      `out/bm_trans.png`. Link battles: same row (RECONSTRUCTED), not run with a peer.
- [ ] Not done: the drain stream's travel (lead in FORMATS: the generators sit on the user's joints; the travel is in
      the particle program), the small battlers' box (SHUCKLE), the OUT shot's side (WES behind-left in Dolphin,
      behind-right in the port - FORMATS finding), the "Go! ..." line during the THROW and BATTLE NOW's foe-first order
      (STORY's flow: PLAN "Move FX round 9 notes").
- [x] No import change. Tests: `tests/colosseum_fx9_test.lua` 31 checks; Colosseum tests 134/135 (round8's 2 field
      scene checks fail in the shared tree - not this round's code).

## Round 52 (2026-12-16) - Colosseum+ r10's vanilla findings, natives 63 / 64, turns toward rows not shown yet, the send-out's line; cache 70

- [x] **Pyrite's lift gap** (M2_building_1F): the game's collision numbers (object list from the character table's
      +0x18, radius sum; front-side walls + flagged edges with the same radius; characters before walls) match the
      port's - the ~1-unit lane past KAI is the game's. No change.
- [x] **The Under on the world map** (flag 2574): set by M4_out_2's setup; reached by M4_enter_1F's lift 144. Played:
      lift up, 2574 set, map 7 -> 8 markers, Phenac -> THE UNDER by the map. No change.
- [x] **The send-out's line** (`battle/Flow52.lua`): each side's "Go!" / "sent out" line shows when the side's
      send-out starts (0x8020CFE0 between the THROW's start and wait). Opening 17.25 s -> 13.84 s (double battle,
      SPEED 1).
- [x] **Natives 63 / 64**: 63 sets, 64 clears (0x8018C7C8 / 0x8018C69C); bit 0x20 = TURN, never "shown" (FieldScene8 +
      Round51 fixed; round 8's test updated).
- [x] **Wes / Rui turning toward a row shown later** (`field/Face52.lua`): D4_tower_2F fn 4 played before / after.
- [x] **Trainer AI and held items**: no reads in the AI's code (nothing to port).
- [ ] Phenac from a new game, METAGROSS's purification, BATTLE NOW's foe-first order (needs the battle rows'
      controllers), Rui's turn in the tower scene, 64 / 63 0x700.

Tests: `colosseum_round52_test` 17 checks; colosseum suite 138 / 141 (plus11 = COLOSSEUM+ r11 in progress, 2 gym-level checks; two parity_*_true_color files need LOVE) - round8 passes again.

## Move FX round 10 (2026-12-16) - the OUT shot's side, the drain stream, small battlers, a Dolphin transition

- [x] **The trainer on the wrong side of his POKeMON** (`battle/fx/Side10.lua`; FORMATS "The camera's sign for every
      handler ..."): the shot's mirror / yaw sign (+0x76) is the battle's mode flag for EVERY handler (0x8020D1FC ->
      0x801F72B0: one flag per battle, only the slot sign per side), not "the foe's side". The player's camera
      animations and procedural shots are now mirrored like the foe's: WES stands behind-LEFT of LUDICOLO in the OUT
      shot as in Dolphin. SPEED 1, same camera seed: before `out/side10_p0.png`, after `out/side10_p1.png`, Dolphin |
      before | after `out/cmp10_side.png` (scratch fx10). World-placed animations unchanged.
- [x] **The drain stream** (`battle/fx/Sphere10.lua`, `Drain10.lua`): GPT1 shape 8 is a CONE (p1 = its half angle;
      p1 < 0 = the speed negated: particles start on the shell and fly IN), read from 0x80173718 / 0x8017424C - round
      35 drew a whole sphere flying out. GIGA DRAIN's special now gathers in front of the user from the target's side,
      and its attack's sparks gather in front (Dolphin fx5 f3 q0047 / q0050). Drain6 started the stream only on the
      user's HP rise - a full-HP user never got it (Dolphin: LUDICOLO 140 / 140 does); Drain10 also starts it at the
      drained line. SPEED 1: before / after / Dolphin `out/cmp10_drain.png`, attack `out/gd_attack.png`.
- [ ] Still unlike Dolphin: the long rainbow trail of the stream and the damage sequence's rainbow beam (port: white
      blobs at the target - shape 2 tornado / trail opcode 0xE8 not drawn as trails); the OUT shot frames LUDICOLO about
      half the size Dolphin shows (a procedural shot, fov 64).
- [ ] **Small battlers' box (SHUCKLE)**: the box is grown by the draw callback 0x800EB464 from the vertices x the draw's
      position matrices; who resets it (box byte +1) was not found - lead in FORMATS. Not changed.
- [x] **The switch-in 0x8021F458**: the same per-POKeMON order as SendOut9 (THROW wait, HP box, OPEN, OUT + cry, Spikes
      for mode 1); no change.
- [x] **Dolphin capture of a battle transition** (BATTLE NOW, movie b6, scratch fx10 `out/cmp10_trans.png`, all frames
      `out/dol_b6_all.png`): the rolling Poke Balls (row 3) - lower ball from the left, upper from the right, trail
      copies, the copy darkening - match Trans7 / Trans9's start places, directions and look. Differences: Dolphin's
      trail copies sit ~1/4 as far apart (the code's numbers - speed +4 to 48, shift every 4th frame - are what the port
      runs; the emulator was loading the disc at that moment, so its frame pacing is not a reference); the game HOLDS
      the darkened ball frame ~1.3 s (the battle loading) then goes black, where the port fades the menu to black; the
      game then shows the stadium card ("PHENAC STADIUM", the tunnel) before the battle - the port's Battle Mode has no
      stadium card (FRONT / STORY).
- Tests: `tests/colosseum_fx10_test.lua` (158 checks).

## Move FX round 11 (2026-12-16) - the drain moves' rainbow beam, the OUT shot's framing, the box measure, the battle's mode row

- [x] **The rainbow beam** (`battle/fx/Trail11.lua`; FORMATS "GPT1 trails, the tornado's orbit ..."): the tornado
      (shape 2) keeps its angle / scale / height in the particle's velocity slots, and the program's set / add
      velocity opcodes move it along the tornado (0x801723C4, 0x8016FA84). GIGA DRAIN's damage generator climbs 0.8 a
      frame from the target toward the user for 112 frames, dropping sparkles: the wide rainbow beam of Dolphin fx5
      f3 q0035 (port before: glowing blobs on the target). Trails (0xE8) / direction-aligned particles (0xE6) are
      drawn stretched along the screen motion with the vertex-alpha fade and the trail TEV (0x8016BA18 / 0x8016C150 /
      0x8016EC1C). Particle guard 600 -> 1000 at full particle density (the game's pool has no cap). SPEED 1: before |
      after | Dolphin `out/cmp11_drain.png` (scratch fx11), beam overview `out/gdo.png`, the special's stream
      `out/gds.png`; 10-move sweep before / after `out/sweep11.png` (no regressions seen).
- [x] **The OUT shot's framing** (`battle/fx/Box11.lua`): the send-out OUT shots now frame the model's real skinned
      box (idle frame 0); LUDICOLO / SHUCKLE at about Dolphin's size (`out/cmp11_out2.png`: round 10 | now | Dolphin;
      the move shot row unchanged on purpose). Other procedural shots keep Shot6's box (Dolphin's move shots frame
      about twice the model) - the measure that gives them the bigger box is NOT found (RECONSTRUCTED split).
- [x] **Who resets the box** (goal 3): only 0x800EB268 (handler made) and 0x800EB340 (character made) grow it, both
      after setting the reset byte - drawing never grows it. Small battlers: SHUCKLE's OUT shot ~50 % vs Dolphin ~40 %
      (inside the fov rule's random range).
- [x] **The battle's mode row** (`battle/fx/Side11.lua`, `Side11Import.lua`, cache piece - needs a bump): battle row
      +0x04 -> team-style row +0x14 -> mode table flag. Every USA battle except battle 0 -> 1 (round 10's forced
      value), Battle Mode rows 0x20A / 0x20B too. Patched into the fx11 appdata copy only (under IMPORT_LOCK).
- [ ] WES's distance (BattleApp layout, STORY's): ~47 units in the port vs ~26 in the game - PLAN "Move FX round 11
      notes". Not changed.
- Tests: `tests/colosseum_fx11_test.lua` (33 checks); colosseum suite 144 / 144.

## Audio round 1 (2026-12-17) - the looping background sounds at the game's level (user bug: "sounds overwhelmed by looping background effects")

Cause (measured in the real app, scratch kit audio1): a looping effect (native 105's room loops; RoadFalls' water) was mixed
by round 14's MusyX.render with a LINEAR volume (one-shots go through the synth's squared table) and played at
ColosseumAudio.VOLUME 0.8 with render gain 0.9 - about 1.6x the music's scale (MASTER 0.75 x synth gain 0.6) - and native
105's volume lost its 0x7F mask (227 played as 127). Before: Phenac's fountain -17.8 dBFS over its music -33.4 (+15.6 dB),
Mt. Battle's lava -8.8 over -25.7 (+17 dB), Agate's wind -19.4 over -29.1, Pyrite's windmill -17.1 over -26.9, Phenac
stadium -14.6 (music silent), Agate shrine -24.7 over -33.3.

The game's rules (start.dol, read): an effect starts with its runtime record's volume byte as the velocity and CC 7
(0x8016758C -> sndFXStartEx 0x8014D7FC / sndFXCtrl 0x8014D75C; the table velocity only for 0xFF, never passed); the
records start at 127 (0x80167AF0); the sound start (0x80166E88) puts every effect record and the effects' fader at 100,
music at 127; native 105 writes its volume AND 0x7F into the record (0x80167408). Every effect macro selects CC 7 (op 0x40),
the faders multiply into the voice volume (0x8014B948), then the squared table. So against the music: a plain effect
0.238 (-12.5 dB), a 105 loop at 127 0.620 (-4.2 dB), at V ((V/127)^2 x 100/127)^2. RECONSTRUCTED: faders before the table.

Now (`src/colosseum/ColoAmbience.lua`, the ambience bus): loops (and anything native 105 starts) play at
musicScale x gameLevel(V) x AMBIENCE x duck; round 14's mixer through the squared law (MusyX.render "-- audio1" block);
105's raw volume noted (FieldSound15 "-- audio1" line). After: Phenac fountain -35.8 under music -33.4, lava -27.3 vs -25.7,
Agate -34.8 vs -29.1, windmill -28.4 vs -26.9, stadium -30.1, shrine -39.0 vs -33.3 (= the game's ratios).
COLOSSEUM+ (original defaults): at most 3 loops (loudest = nearest first), ducking x0.6 under dialogue / menus and x0.3 in
battles (ramped), the storms' wind song (an atmos-bank song requested as music) x0.5, the storms' gust (1136, outside
battles) on the bus; RoadFalls' distance law kept (200 u: -19.3 -> -33.5 dBFS; music -24). OPTIONS > SOUND > AMBIENCE
(default 100% = the game's mix).

Not changed (findings): plain one-shots stay at the port's level (by the game's rule they would sit ~12 dB lower against
the music: lower SOUND EFFECTS if wanted); native 105 with an atmos SONG row (Outskirt Stand / Snagem / Mt. Battle /
Realgam wind, the Under's me_undertime) is still not played (a second sequence; one song at a time); native 109's music
volume stays linear (the game's seq volume likely goes through the squared table too - not traced).

Tests: `colosseum_audio1_test` (49 checks).

## Move FX round 12 (2026-12-17) - the POKeMON models' own particles (user bug: MOLTRES's head flames)

- [x] **The models' particle banks + tracks** (`battle/fx/Ptcl12Import.lua`, cache piece - needs a cacheVersion bump;
      FORMATS "The POKeMON models' own particles"): the .pkx trailing block is a GPT1 bank; the clips carry HSD particle
      tracks (type 40) that start its generators on joints. 15 .pkx (MOLTRES, ARTICUNO, the CHARMANDER line, MAGCARGO,
      MAGMAR, KOFFING / WEEZING, GASTLY, VAPOREON, TORKOAL + shinies). Patched into the fx12 appdata copy only (under
      IMPORT_LOCK, `lua/imp_ptcl12.lua`).
- [x] **Drawn everywhere the model is** (`battle/fx/Ptcl12.lua`): BattleApp's battlers (keys crossed by the clip's
      frame, generators following their joint's position in the game's battle axes, stepped in the battle's update),
      the summary / PC / trade pictures (FieldSummary17.render) and the field (plus/legends/LegendField: the kiln
      car's MOLTRES). Depth-tested per quad inside the 3D pass (CHARIZARD's tail flame hides behind its body). SPEED 1
      (scratch fx12): battle before / after `out/pt5crop.png`, attack `out/pt7mv.png`, 19-species sweep
      `out/sweep12a.png` / `sweep12b.png`, summary pictures `out/sum1.png` (no depth) / `sum2.png` / `sum3.png`, the
      kiln car before / after `out/kiln2_cmp.png`. Cost ~0.1-0.4 ms a frame with one MOLTRES.
- [ ] Dolphin: no reachable MOLTRES (no memory-card save; BATTLE NOW teams are random) - not compared.
- [ ] Move shots' bigger box (goal 3): not found this round (callers of the maker / load listed in the report).
- Tests: `tests/colosseum_fx12_test.lua` (37 checks); colosseum suite 168 / 168.

## Round 53 (2026-12-16) - the intro's team order, collision bits for scripted walks, a following partner's turn; cache 70

- [x] **Send-out order** (`battle/Intro38.lua`): the battle's teams are objects of their own (sub-index 5 made
      first, then 4); team 4 = the row's entry 0 (the player), team 5 = the foe (setup 0x8020D1FC offset by the
      trainers-per-team byte). Dolphin's BATTLE NOW runs the foe's intro first; round 38's reorder is off. Story
      double at the Under (b53a, SPEED 1): foe's line + send-out, then the player's; 28.95 s to the command as before.
- [x] **Natives 63 / 64 with 0x700** (`field/Bits53.lua`): 0x100 walls / 0x200 floor / 0x400 characters for each
      scripted step (0x8018E9B4); 151 = in the field object list (was read as the walker's own walls). Played: the
      F-DISK boarding (u53a): Wes and Rui ghost onto the disk, ride, 63 restores 0x700.
- [x] **Rui's turn toward a speaker** (`field/Turn53.lua`): 165 arms a turn the walk code re-aims every step; Rui
      walking after Wes keeps her facing (D4_tower_2F fn 4, w53a / w53c), a standing Rui turns.
- [x] **Realgam dome fn 5** re-played (w53b, d41d_s03): Miror B.'s talk, Wes facing him, the battle starts.
- [ ] Phenac's challenge from a new game, METAGROSS's purification, BATTLE NOW order shown in the app.

Tests: `colosseum_round53_test` 20 checks; colosseum suite 138 / 140 (front7 = FRONT r9's Front1Import v10 in
progress, interiors1 = another agent's dress files).

## Round 78 (2026-12-22) - the speaker's name, the bubble mark, HO-OH's camera, the e-Reader and trade desks

- [x] **Speaker name (variable 0x59)**: start.dol 0x8018A1FC - a room row's +0x08 (RoomRel `char`) indexes the
      battle-win table; the variable is the row's name id when the row's flag is set (or it has none), else message
      0xFA3 (the mark alone). `field/Speaker78` + `BattleWin77Import` v2 (rows by index; cache 78 pending). 456 of
      795 room rows carry a name, 454 a flag. The named case is checked by tests only, not in play: the post-game saves' \1Y trainers
      are hidden or were beaten before r77 (no flag); g78c (DAKIM, plain-text name) and g78d.
- [x] **The message box mark** (GAPS): U+2031 is the game font's speech-bubble glyph (fonts 0 / 1; lua78/glyph78);
      kept and drawn by the field box (g78d: "<bubble>: Welcome to PHENAC CITY..."); the LOVE-font box keeps round 8's
      rule.
- [x] **HO-OH "motion 161"**: kind-4 sequence 161 (0x803727C8 row 161 -> archive 0x672 = wzx_present_00): no records,
      a head DAT with a camera (eye 6.5 / 17.3 / 38.6, interest -0.8 / 10.1 / 0.8, fov 50.5) and lights (ambient 0x4C,
      one white infinite light). `HoOh78Import` + `field/HoOh78`: full screen through that camera. f78a (fixture
      r73fx_s00, SPEED 1): scratch r78/shots_app/f78a_f0045.png.
- [x] **GBA trade desk** (M1_pc_B1 fn 7, post-game): native 199 (list menu by reference - ScriptVM th.lastRef), 123
      (party count), 235 (restart place + save), 198 (trade scene: lost link 17480). g78g: TRADE -> 15251 YES -> saved
      -> 17480 -> 15256.
- [x] **e-Reader counters** (M1_carde_1): native 200 = the registration talk in code (15201 .. 15235), 201 the capsule
      (15243 offline), 202 the record screen (15552), 212 = 0; the info counter's menu is the script's (native 199).
      g78j (placement fixture pc78_s00: door 7 from the stadium stays locked in the port).
- [ ] Battle presentation vs Dolphin: not done (no late Dolphin state on D:; the fx workstream's area).
- [ ] Mapping the trade desk to the online trade; natives 92 / 94 / 128.

Tests: `colosseum_round78_test` 25 checks; suite (scratch r78 res_r78a.json).

## Round 77 (2026-12-19) - cache 76 (battle-win table, box tables), Realgam's tower door, see-through slot balls

- [x] **Cache 76** imported once under IMPORT_LOCK, published as shared_cache76 (READY.txt, 19:01), lock released,
      RELOCATED_README UPDATE note. `colosseum_battlewin77.lua`: 607 rows / 604 names / 819 trainer names; M1_out 14
      box marks, M2_enter_1F_2 3.
- [x] **Battle-win flags wired** (`field/BattleWin77`, FieldBattle18 one line): d77a (post-game r72c4_s145, SPEED 4)
      DAKIM 214 won -> 3017 set (d77a_s72).
- [x] **Trainer rows' +0x04**: the index into the trainer POKeMON table (getter 0x801FCC3C -> 0x801FCA2C, rows of
      0x50 at r13 - 0x790C), not a flag; 2534 = row 208's word was a coincidence.
- [x] **Dome 9 -> tower PLAYED** (k77a, from d77a_s73, SPEED 1): items 534 / 535 / 536 / 533 used at planes 1 / 3 / 2 / 0
      -> 2532 / 2533 / 2534 / 2763 / 2764 set, battle 417 (DIOGE) won on the way, door 130 -> D4_tower_1F_1 (k77a_s21).
      Story route: the same rule (no touch rule needed).
- [x] **User bug: Realgam's wall Poké Balls see-through**: the four slot balls are XLU room parts (no depth write);
      the white slot plates are opaque props drawn after the room and painted over them. `render/XluPass77`: Field
      draws the room's opaque parts, then props / people / POKeMON, then the room's translucent parts (only for a
      plain cached room; COLOSSEUM+ rooms that wrap their draw keep one call). Before: rb77a; after: rb77b / rb77c
      (SPEED 1, four positions) and k77a. Cull bits, winding and mirrored joints checked - all as on the disc.
- [x] GAPS.md: dome 9 PLAYED, the battle-win and box tables PORTED, the ball fix.

Tests: `colosseum_round77_test` 20 checks.

## Round 76 (2026-12-19) - the vanilla gap audit, Realgam's tower door rule, the battle-win table

- [x] **GAPS.md**: every vanilla system / area with PLAYED / PORTED / RECON / MISSING / BLOCKED and its evidence.
- [ ] **Dome 9 -> tower**: the rule read (FORMATS "story round 76"); the plane never fires because door 130 stays shut
      (needed flag 2764); 2764 needs dome 9's panel with 2532 / 2533 / 2534 set - their setter not found. Port matches
      the game's data; the story route is blocked until those flags are found (round 42 passed through the old touch
      rule). d76a (r75 d75b_s59): Wes in fn 4's box, the main loop running, nothing fires (2764 clear) - as the code.
- [ ] **HO-OH motion 161**: 0x801DDD28 -> 0x801DDEE4 not finished; the reconstructed idle stays.
- [x] **CONTINUE music in Phenac** (r60 leftover): f76a (w59b_s09, SPEED 1) - watercity_song after CONTINUE.
- [x] **Battle-win flag table** read (not imported); **box tables** noted for the next bump (FORMATS).
- [ ] **Top-3 fixes**: none landed this round - the first needs the flags' setter, the second a cache bump (asked), the
      third the motion table read.

No repo code changed (docs only).

## Round 75 (2026-12-19) - the Under's walk areas, Realgam's domes, the importer scan

- [x] **The Under's doors all swept** (real app, SPEED 4): hotel B1 / labo / shop from the main street (y67k_s02), hotel
      1F through B1's stair and out onto the deck, the junk shop from the deck (u75a), kanpo from the colosseum
      entrance's walk-out (y67f_s02, u75d), house A through the subway and out to its own street patch (u75e). Proved
      from the data: the Under is separate walk areas joined by buildings / the subway; no script hides a gate (M4_out's
      only native 118 is object 36 for flag 3533; door flags 1086 / 1094 set). Not a story-flag gate - the round 74
      "not reachable" doors were the driver walking the wrong area.
- [x] **Realgam's domes through their scripts**: mid-story (y67m_s05) dome 1 -> 3 -> 4 (DAKIM 214 won) -> 3 -> 1 -> 5
      (BOPEN 410 lost - the story party is under-levelled); post-game (r72c4_s145) dome 1 -> 3 -> 4 (DAKIM won) -> 3 -> 1
      -> 5 -> 6 -> 7 -> 9. Talk pass: 0 text notes (most rows hidden). Dome 9 -> tower plane not crossed (open).
- [x] **Importer scan** (scratch r75 lua75/relscan75.lua, tvscan75.lua): no other room's character table is dropped;
      M1_out (14 rows) and M2_enter_1F_2 (3 rows) keep a 0x18-row box table followed by bytes as raw - stored as
      `marks`, read by nothing; TV tables 12 / 12 kept; other importers find tables by row runs (no span test).
- [ ] **Step fallback in Dolphin**: no late state made (Pyrite -> Realgam / Agate is hours of play). Held back.
- [ ] **Ho-Oh camera / idle from the disc**: 0x801DDD28 takes motion id 161 with mode 4 through 0x801DDEE4 (a motion table
      of the model's scene); not followed to the end; the scene sets no camera of its own.

No repo code changed (docs only). Colosseum suite 273: 265 green on the first pass; plus1-3 / plus10-14 failed on another agent's new tidewrack rooms mid-edit and pass when re-run (scratch r75/res_r75a.json).

## Round 74 (2026-12-19) - Agate's villagers (cache 75), the HO-OH scene, Rui in the push

- [x] **Agate Village had no villagers** (`RoomRel.npcRows`; cache 74 -> 75): M3_out's 12 character rows are followed by
      64 bytes no pointer bounds, so the table read as "raw" (scan of every room REL: the only one). Imported under
      IMPORT_LOCK and published shared_cache75 (RELOCATED_README UPDATE 16:10). Talk pass t74aga3: 9 villager lines,
      0 text notes (scratch r74/shots_app/t74aga3_s07_msg_21006.png). The bump was landed before asking the coordinator.
- [x] **HO-OH scene** (`field/HoOh73` M.draw / M.step, +1 line Field:draw): species 250's model, 0.5 s fades, its cry
      (0x333), the lines (0x80265F94). f74b (SPEED 1, fixture r73fx_s00): scratch r74/shots_app/f74b_f0045.png. The two
      open checks read (card manager's "save found" byte; value 2222 = the top menu's session mode). Camera / clip
      RECONSTRUCTED (the summary picture's framing and idle clip; the game sets animation 161).
- [x] **Rui in Wes's push** (`field/Partner74`, +1 line Move33): native 151 takes character 101 out of / back into the
      field object list around scripted walks exactly as 100 (Wes) - she is in it by default. Sweeps with it: Pyrite 7,
      Phenac 7, Agate 6 rooms in and out (s74pyr / s74phe3 / s74aga3) - no change.
- [x] **The Agate cave stall** = the test driver: after house D Wes stands on the upper terrace (y 120) and the planner
      aims at the cave plane below in XZ (r74b, Wes's height logged). Not Rui.
- [ ] **Step fallback in Dolphin**: no state reaches D4_tower_2F / M3_out; the Phenac gym walk (dol2 g74c) does not
      decide the limit. Held back. Round 73's text counted M1_gym_1F / M2_building_2F as fallback cases - they are limit
      cases (corrected in Floor72).
- [ ] **The Under** (y67k_s02): labo, hotel B1 in and out; hotel 1F, junk shop and the south not reachable on foot in the
      port's collision from that save (static reach test); no later save made this round.
- [x] **Talk passes**: Agate 25 rows, the Under 25 (7 lines), Realgam dome_1 (its row hidden) - 0 text notes.

Tests: `colosseum_round74_test` 16 checks (invented data); colosseum suite 271: 268 green, polish1 / polish2 / rayquaza5 failed on another agent's E13 content mid-edit and pass when re-run (scratch r74/res_r74a.json).

## Round 73 (2026-12-19) - the disc's HO-OH gift, Mt. Battle after 100, the step height

- [x] **HO-OH from code** (`field/HoOh73`): start.dol 0x800886D0, run when a save is CONTINUEd (0x80062948 /
      0x80063060). Conditions: flag 1144 (set after the ending), all 48 Shadow ids of 0x80375240 PURIFIED (= the Shadow
      rows with a snag flag), flag 2813 clear, value 2222 = 0 (two front-end / record checks **unverified**, taken as
      true). Gift row 4 (HO-OH Lv70): party, else PC, else "no room" (nothing given, asked again next CONTINUE);
      flag 2813, value 2222 = 0, saved. Real app (f73a, SPEED 1, front end -> CONTINUE YES): with the FIXTURE r73fx_s00
      (r72k3_s07 + the 48 PURIFIED flags set by hand, logged; the real save has 5) - "To celebrate your mastery of
      purification and battling, HO-OH arrived!" (scratch r73/shots_app/f73a_f0045.png), then 17595 (to the PC: the
      party is full); HoOh73.stats given 1 pc 1. Presentation RECONSTRUCTED (the lines over the first room; the
      HO-OH scene 0x80265F94 not ported). **Seam** `HoOh73.HOLD` for COLOSSEUM+ LQ16 (not their files edited).
- [x] **Mt. Battle after 100** (FORMATS "story round 73"): re-challenge from the counter by the areas cleared (value
      2629, fn 19), a new challenge resets the counters (fn 26); the AREA coupon prizes as played (200 ... 1000; the
      crater 1200). Nothing to port: the scripts run them.
- [x] **The step height** (`field/Floor72.floor`, 1 line each Move33 / Partner44): 18.5 above the feet on a disc
      floor (was 5). All disc rooms scanned (scratch r73 lua73/step73.lua): 3 rooms where the limit changes a step
      (D4_out, M1_out, M4_subway_1F), 4 where only the game's fallback would (held back). Sweeps after it (s73*,
      SPEED 4): 22 rooms in and out, the cloud_4 ramp, battle 319 again - all as before.
- [ ] **The partner in the push**: read up to the character's +0x23 byte (not solid by default); not settled.
- [x] **NPC talk pass** (message resolution only): Phenac M1_out rows 1-30 (t73phe: 13 lines, 0 notes), Pyrite M2_out
      rows 1-25 (t73pyr / t73pyr2) - no "not in this room's text" note.

Tests: `colosseum_round73_test` 15 checks (invented data); colosseum suite 265 / 265 (scratch r73/res_r73a.json; legends11 and strength1 green again).

## Round 72 (2026-12-19) - walk-into rows by the crossing alone, Mt. Battle areas 2+, a town sweep

- [x] **KEEP_ARM off** (`field/Cross69` KEEP_ARM = false): the character step's walls (0x8018E9B4 flag 0x100 ->
      0x8010F320) are one sphere of the row's radius (+0x18, 4.0 for Wes) at the move's end raised 8.5, sub-stepped
      - the same stop as the port's at a doorway's full-height frame (FORMATS "story round 72"). Round 70's "Wes stops
      0.2 short of the windmill plane" was the test driver: it steered at a plane triangle's centroid (x 3.33) inside
      the frame's radius band (5.52 - 4) and pressed Wes into the frame (r70d: Wes at x 1.5 running into it). The
      driver now walks to 7 in front of the plane set's centre and across along -normal (scratch r72 drive35.lua
      R72CROSS). Crossing only (real app, SPEED 4): Pyrite windmill / fortune teller / police / guild / house A /
      shop / hotel, Phenac PC / houses A-C / shop / gym / stadium, Agate PC / shop / houses A-D, the Under's shop,
      Outskirt Stand's shop - 22 rooms in and out (44 crossings), plus Mt. Battle's rest stops <-> areas (r72a-e,
      s72*). Found with it: the round-5 touch rule had let Wes into Pyrite's building through a LOCKED door (door 15,
      needed flag 1034 clear: native 96 keeps it shut, its collision object 7 stands on plane 5) - now he stops at it.
      **Gated to Colosseum disc floors** (`Cross69.discFloor`, after a cross-owner note: the XD port's HQ Lab exits
      stopped firing at 11:43 - XD's Xd6Field override already keeps the touch rule on XD floors): a COLOSSEUM+ room
      (rec.plusRoom) or an XD floor (rec.xd) keeps the round-5 touch + arm rule exactly as before the round.
- [x] **Field text from fight_common** (`field/FightText72`, 1 line FieldEvents.openText): the counter POKeMON on
      every rest stop said "Message 23633 is not in this room's text." - the id is in fight_common's tool_fight
      table. A scan of every room script's message pushes (scratch r72 lua72/msgscan72.lua) found 85 such pushes
      (rest stops' AREA lines, the areas' fns 43 / 44, the crater's fns 5 / 14) and M2_enter_1F_2's two lines in
      M2_enter_1F's text; all now resolve (RECONSTRUCTED search order). r72m1: "Zzz..." shown.
- [x] **No slope limit on a floor** (`field/Floor72`; 1 line each Move33 / Partner44 / Field): the floor collector
      0x8010E138 lists every slot-1 triangle under the point with no normal test, and the step keeps the highest one
      below the raised point + 10.0 (0x8018E9B4). The port's 0.5 limit (round 4's own) refused the seam at the foot of
      D2_cloud_4's ramp (normal y 0.49): Wes could not climb to the crater, the 100th battle was out of reach (r72k).
      Disc floors only (coll.anySlope72); the port's step height (5) is unchanged - the game's 18.5 above the feet is
      listed for later.
- [x] **Mt. Battle done: all 100 battles** (real app, SPEED 4 travel, battles at 8, real keys, no aids): area 2
      (230-239, r72c/d), 3 (240-249, r72e), 4-6 magma (250-279, r72m1-3 + r72m3b), 7-10 cloud (280-318, r72c1-4),
      then the crater (r72k3): SOMEK's "ABRA TELEPORT you back?" answered NO, battle 319 (SOMEK: PINSIR / CLAYDOL /
      CROBAT / GLIGAR / FLYGON / GYARADOS Lv60) won in 5 turns, 3000 money. AREA rewards from the rest-stop clerk:
      "You have cleared AREA 2! Congratulations!" + POKe COUPONS (0 -> 200 at rest_2; 5600 before the crater, 6800
      after). The game heals after every battle (native 216). No loss. Checkpoints r72d_s94 (rest_2), r72e_s170
      (rest_3), r72m1_s169, r72m2_s169, r72m3b (rest_6), r72c1-3 (rest_7-9), r72c4_s144 (cloud_4 after 318),
      r72k3_s07 (crater, after 319). Pictures: scratch r72/shots_app/r72e_s03_msg_22180.png, r72e_w01_0079.png
      (coupons), r72m1_s05_msg_23633.png ("Zzz..."), r72c4_s145_msg_21327.png, r72k3_b319_1_won_line.png.
      Driver notes: cloud areas walked by straight lines trainer to trainer (py/cloud72.py); magma_3's exit is at
      x 134; a zone platform asks "TELEPORT to the registration counter?" - the driver's default YES took Wes to the
      counter once (r72c4, the game's own option).
- [ ] **Town sweep leftovers** (listed by owner in PLAN "Where round 72 left it").

## Round 71 (2026-12-19) - the CONTINUE screen from code, Mt. Battle's first area to the rest stop, flag 2683 on the whole disc

- [ ] **FLAG 2683** (still no setter; now ruled out for the whole disc): every disc file - start.dol and every .fsys
      entry decompressed (scripts, RELs, texts, models, songs) - searched for the u16 0x0A7B (scratch r71
      lua71/scan2683.lua): the only data hits are common fn 21's TEST, the flag table's chain word, species row 306's
      icon word and image / song bytes. Every computed caller of the flag setters (0x80190528 / 0x8019075C) and every
      script flag set with a non-literal argument listed (FORMATS "story round 71"): none can make 2683. The mail
      chain read again: mail 14 (BITT, "BIG SNAG MACHINE?", read = 2682, no read script) -> BITT's line 17183 in
      M4_out; mail 15 (read = 2684) needs 2683. **Dolphin not done**: the user's memory card save is 40 minutes in
      (Dolphin's CONTINUE: 1 snagged), the dolphin2 savestates end in Pyrite - a post-game Dolphin state for a write
      watch is many hours of play away.
- [x] **The CONTINUE screen's PURIFIED row** (`front/FrontEnd` PURIFIED_ROW71): window 0x16's element callback
      0x80020F54 hides elements 717 / 721 while 0x801EF214 (Shadow rows with the +0x14 PURIFIED flag) is 0; the
      count is one per Shadow id. f71b (SPEED 1, an early save): no row, as Dolphin's 40-minute save; f71a (post-game
      save): "Purified POKeMON 5".
- [x] **The disc's band darker than Dolphin's** (`field/GameWindows` SPRITE_ALPHA71): an element's alpha = its row
      alpha x its sprite row's alpha / 255 (0x80104BD4); sprite 158 (the band) is 51 - the port drew it at 255. Now
      faint as in Dolphin (scratch r71/shots_app/r71_continue_real_vs_port.png). Applies to every window (18 sprite
      rows below 255: the message boxes' marks 128 - `BattleMode9.MARK_ALPHA` 0.4 -> 0.8 keeps round 70's measured
      look -, menu_010's 192 at 204, the battle HUD's 421 / 65 at 204, ...).
- [x] **Mt. Battle area 1 done** (real app, SPEED 4 travel, battles 8, real keys from r70i_s18): zone 4 AURO (223,
      r71c), 5 LEHAN (224) + 6 PERA (225) (r71d), 7 NEVIE (226) + 8 RINOS (227) (r71e), 9 ANGES (228) + 10 VANDER
      (229), then door 98 into D2_rest_1 (r71g). All won; checkpoints r71c_s18, r71d_s31, r71e_s31, r71g_*.
- [x] **Door 97** (D2_pc_1F's valley gate, door row 96 0-based: room 75, flag 103, set 2): checked in the real app
      (r71f, h50c_s30 -> the counter): fn 18's native 96(N92(), 97, 0) opens it (clip 1, 19 frames, flag 103 set)
      after Wes's first walk, he walks through, native 125 to floor 76. Round 69's pictures showed it shut - no
      longer (no change this round).

Tests: `colosseum_round71_test` (invented data) 16 checks; colosseum suite 240 / 240 (scratch r71/res_r71a.json).
Runs: r71a/b (no shots_app folder: the driver could not save pictures - kit fix), r71c-g Mt. Battle (SPEED 4),
r71f door 97 (DOOR71 log), f71a / f71b front end (SPEED 1, judged).

## Round 70 (2026-12-19) - user bugs: the Genius Sonority jingle, the CONTINUE screen's background; Rui's arrival spot

- [x] **USER BUG: no sound with the Genius Sonority logo** (`front/FrontEnd`, 1 line + comment): 0x800364C8 starts
      gs_logo.thp and calls 0x80165A20(0x4D1, 0, 0x7F) - the MUSIC request (native 104's 0x80165A44), and 0x4D1 is a
      song row (song 75, gs_logo_song). The port sent it to the effect player, which only logs song rows. Now the movie
      state requests it as music on the movie's first frame (f70d / f70h, SPEED 1: "0x4d1 -> gs_logo_song (song 75)",
      current through the whole movie, then the title's 0x46A). The Nintendo logo plays nothing in the game; tpc.thp
      has its own THP audio (played already). `FE.GS_AS_MUSIC = false`: the old call. Side by side:
      scratch r70/shots_app/r70_gs_logo_real_vs_port.png (Dolphin frames from boot, r70 kit dol/).
- [x] **USER BUG: the CONTINUE screen's background** (`front/FrontEnd` + `front/BattleMode9`). Dolphin (r70 kit dol/,
      movies c2 / c4 from boot with the user's memory card save) shows the top menu and CONTINUE over menu_bg00's
      640 x 480 Poke Ball picture with faint ribbons. The port showed bright stripes and no picture:
      `FE.texAlphaFix` forced the two ribbon layers' alpha to 1 (the import's alpha-map list read the field with the
      colour-map numbers); the material's 0.302 reaches them in the game. `FE.TEXALPHA_SKIP.menu_bg00` (logo_demo keeps
      the fix). And CONTINUE closes the top menu's windows first (0x800213D4: 0xAA / 0x7F) - the port drew the summary's
      multiplied disc over the menu cards. Also: the question in message window 0x0F (0x80106D3C KIND 1; the jump table
      at 0x8035B3C8 maps kinds to windows), the box's Poke Ball marks inside the box only under the white lines
      (RECONSTRUCTED from Dolphin pixels: alpha 0.4, lines 0x38 every 4 px), labels orange (Dolphin's colour; the colour
      code's RGBA is not in the cache), play time "00:40". Side by side: r70_top_real_vs_port.png,
      r70_continue_real_vs_port.png (+ _BEFORE). Not matched: the disc's band (713) is darker in the port; the purified
      row shows in the port, not in Dolphin's (an early save; the elements' callback, the rule, not read).
- [ ] **FLAG 2683** (still no setter): round 69's common_rel +0x1386D4 "rows" are species row 306's PC icon resource
      words (0x0A7B1200 / 0x0A7C1200: file ids, not flags). Every data-driven caller of the flag setter 0x80190528
      checked: e-mail read flags, a +6 row at 0x80116164, the debug list (0x80008C40), the battle-win table
      (common_rel +0x1A34: flags 2910-2916). FORMATS "story round 70".
- [x] **Rui's arrival spot** (`field/Place70`, 1 line Round44): 0x8012F610 (from the room set-up 0x80113B84) puts the
      follower 9.0 behind the leader (x - sin, z - cos), his rotation, the floor below his y + 10 (else the highest,
      else his y), no wall test. The port used 16 behind (+ Partner44's wall check). Her step back inside 9.0 is from
      code too (0x8012DB94: `Partner44.MIN_GAP` 6 -> 9.0). Real app r70a-e (SPEED 4): Rui at 9.0 behind in every room.
- [ ] **Cross69.KEEP_ARM off**: tried (r70a / r70b, then r70d / r70e with MIN_GAP 9): the windmill and the fortune
      teller's house still do not let Wes out by the crossing alone - with Rui 9.4 away Wes stops at z -42.7 .. -43.2
      (plane -42.5): his own wall test holds him, not Rui (round 69's reading was wrong). KEEP_ARM stays ON. With it on
      + Place70 + MIN_GAP 9: r70g windmill / police / building / guild and r70h fortune teller / house A / shop / hotel
      all in and out (8 doors, Rui 9.0 behind on every arrival). M4_out_2's map plane opened by the crossing (r70c).
- [x] **Mt. Battle zone 3** (r70i from r69e_s15, SPEED 4, battles 8): zone question YES, walk up to the zone-3
      platform, MORT battle 222 won, the zone question again. Checkpoint r70i_s18. Zones 4+ and door 97 (D2_pc_1F ->
      D2_valley_1) not reached / not looked at.
- [x] **Red blotches on the Mt. Battle platform** = the zone's painted number (no change): D2_valley_1 materials 2 / 9
      draw the zone-number texture (10 worn stencil digits, 512 x 512) through a TEV colour stage (konst red, .ctev:
      lerp(texel, konst, texel)) with the texel alpha (alpha map 3). Round 69's picture saw the edge of zone 1's "1";
      r70i_s04_msg_21212.png shows zone 3's whole red "3" (shots_app, r70 kit). Not compared with Dolphin (no Mt. Battle
      savestate): whether the game's edges are as hard is open. Materials 3 / 4 are additive red glows (atlas).

Tests: `colosseum_round70_test` (invented data) 28 checks; `colosseum_round69_test` updated (KEEP_ARM set explicitly);
colosseum suite 233 / 233 (scratch r70/res_r70a.json).
Runs: f70a-h front end (SPEED 1, judged), r70a-i field (SPEED 4, battles 8). Dolphin: r70 kit dol/ (c1-c4, own user
folder, the user's card save in its Movie card folder).

## Round 69 (2026-12-19) - the Deep Colosseum's post-game chain, Mt. Battle from the counter, walk-into rows by crossing

- [ ] **Deep Colosseum** (found, not reached): the UFO's ride to room 62 is the D-DISK's (g5 = 4, item 506) - not a
      station pick. D-DISK = box 54 in S2_building_2F_2 (needs 2602) <- row 4's battle (428 / 429, fn 11 -> fn 19) <-
      row 4 shown with 2684 (e-mail 15 read) <- common fn 21 sends mail 15 when 2683 is set <- **no setter found**
      (scripts, common script, start.dol immediates; one common_rel data pair holds 2683 / 2684, reader unknown).
      Also needed: 2597 (D1_out fn 2, snag flag 2129: the third starter-line Shadow POKeMON, not snagged on any save)
      -> 2681 -> mail 14 -> 2682. Played (r69a / r69b, real keys, SPEED 4, battles 8, no aids): e-mail 9 read (2793),
      SECC (2781), CAIL battle 443 won (2782 / 2783), the world map's SNAGEM HIDEOUT, S2_out_2, S2_building_1F_2
      (battle 104 won), S2_building_2F_2 (row 5 hidden). Checkpoints r69a_s19, r69b_s08.
- [x] **Mt. Battle from the counter** (no code change): post-game the counter clerk is row 4 (fn 8) with Wes inside
      the box x -5..5, z -58.26..-44 (native 58) -> fn 17 (new / resume, native 3 menu) -> fn 28 -> fn 18 (door 92,
      native 125 to floor 76). Row 7 (fn 27) is the mart (native 25 mart 13): round 67's "ends without a box".
      Real app r69c (counter at SPEED 1: "Thank you for waiting! Training will resume on MT. BATTLE!"), r69d zone 1
      STUM battle 220 won + "Advance to the next ZONE?" YES (D2_valley_1 fn 47: g166 + 1), r69e zone 2 CYUS battle 221
      won (battles at 8, travel 4). Checkpoints r69c_s08, r69d_s18, r69e_*.
- [x] **Walk-into rows by the crossing test** (`field/Cross69`, 3 lines FieldEvents.afterMove): no "armed" state in
      the game - native 31's method-1 list is filled by 0x801101B4 (the move's segment raised 8.5 crossing the plane
      from its front; field/Walk68's test). Scan: 258 of 259 method-1 planes on the disc are wall quads. M4_out_2's
      map plane after the lift (round 67: 1 / 3) opened the map in r69c / r69f / r69h (crossing only) and r69i
      (with KEEP_ARM): 4 / 4. Crossing-only broke Pyrite's windmill exit (r69g: the port spawns Rui in the exit
      corridor, past the plane; her push stopped Wes 0.2 short) - `Cross69.KEEP_ARM` (on, RECONSTRUCTED) keeps the
      round-5 touch + arm rule beside the crossing; r69j: windmill / police / building / guild in and out.
- [ ] **Rui's Agate corner**: no change (round 68: the game's slide equals the port's; the game's answer is the
      300-frame trail warp).
- Seen, not checked: red blotches by a figure at Mt. Battle zone 1's platform (scratch r69/shots_app/
  r69d_s10_msg_21397.png, bottom left) - a texture or a floor decal; for MODELS / TEX to look at.

Tests: `colosseum_round69_test` (invented data) 16 checks; colosseum suite: res_r69a.json 226 / 226 (with Cross69,
before KEEP_ARM) and the end-of-round run (see the report).

## Round 68 (2026-12-18) - the title's launch crash, a door's walk-on by the walk-into test, the black refit, Rui's corner

- [x] **Title-screen crash at launch** (`front/FrontEnd` update, 2 lines; `front/Title2` stepSlides guard): the title
      runs its 60-a-second step in a catch-up loop (up to 6 owed frames). When START's second (state 0x1F) ended - or
      the title music's end started the attract movie - inside that loop, `go()` swapped `self.st` for the next
      state's table and the loop went on calling `titleFrame` on it: `Title2.stepSlides(nil)` (Title2.lua:68,
      pairs(nil)). Only a slow frame (2+ owed: a slow disk, a big image) hit it, so reruns passed. The loop now stops
      when the state or its table changes; stepSlides ignores a nil table. Real app f68a (SPEED 1, viewed): a 0.12 s
      stall injected at 0.933 s of START's second -> the top menu, CONTINUE -> YES -> the field, no error.
- [x] **The walk-on after a house door** (`field/Walk68`, 1 switch + 2 hunks in DoorHold66): from code, the walk-into
      list (method 1) is filled by the character mover 0x8018E9B4 with 0x801101B4 - the move's segment (raised 8.5)
      CROSSING the plane against its normal - so the warp waits until Wes's body crosses the opened door's plane;
      round 66 used a fixed 0.1 s. Real app d68c (SPEED 1, viewed, sheets/d68c_hc_walkin.png / d68c_sh_walkin.png):
      house C 3 frames of walk-on after the slide (DOLPHIN r2: 3-4), the shop (Wes at the door's side) turns and
      walks 4 frames (DOLPHIN r2 from its own angle: 7) - the pad decides, as in the game. `DoorHold66.WALK68 = false`
      = round 66.
- [x] **"The door stays still 2-3 frames"** - no wait in the code: native 96 starts the clip at once (rate 0.5 a
      tick) and tests its end before each tick. The still frames are the clip's ease-in (frames 0-2 move < 2 % of
      the slide); dolphin2 w_hc_run's dark-pixel counts fit clip frame 0 at the contact frame or the next. The port
      plays the same clip from the contact (d68c: 1272 first visible movement). Nothing to port. Fades: 15 frames
      both ways in both captures = the port's 0.5 s.
- [x] **Black between rooms refit** (`field/Black67`, constants + texture term): DOLPHIN r2's dumps add M1_out ->
      M1_shop_1F = 31 black frames (round 67's model-kB rule said 68) and M1_out -> M1_houseC_1F = 67 (e10: 69). The
      archive's textures (GameCube bytes from the index) now count too: BASE -0.27 + 0.04703 x model kB + 0.024617 x
      texture kB, exact on the three rooms (RECONSTRUCTED) and CHECKED on a fourth left out of the fit: dolphin2 c54,
      M1_out -> M1_houseA_1F (the mayor's house, Miror B.'s scene) black 77, the rule 76.2. c106 / c110 / c52 / c53 /
      c66 / c85 have no room change. Real app d68d: hold 68.0 / 83.0 / 31.0 frames (house C in, out, shop in). Still one
      switch: `Black67.ON` (the user has not decided on the 1-3 s black).
- [x] **Rui's Agate corner** (no change): 0x8010F320 / 0x8010EFE4 read - the mover sweeps the move in steps of one
      radius, pushes the sphere out up to 10 passes (per group one triangle a pass, faces first) and stops at the
      first step that touched. Against one wall face that is the port's own slide: a Lua port of it replayed on y67l
      (slide68.lua) gives the same corner to 0.01 unit (max gap 209.4 both), t66a the same, c65a worse (227 slow
      frames vs 60). The stall is her steering: the trail point after the nearest (HYBRID66) lies behind the
      diagonal wall (-146,-6)-(-153,-17.1) whose face is almost square to the move. With the code's own target (the
      newest point) she slides off the wall, but then walks the upper 80-level ledge above Wes (another stall);
      the game's answer for both is the 300-frame trail warp (ported in round 44).
- [ ] **Deep Colosseum** (lead only): M4_out fn 26 is the Under's lift ride (locals 5 / 6 = station from / to; fn
      34 fills table 9[0..2] from local 6, fn 36 the ride's start spot from local 5); after the ride native 95 goes
      to room 62 (M4_bottom_1F) or room 15 by local 5. Next: drive the lift's station choice in the app.
- [ ] Mt. Battle counter row 7, the M4_out_2 map plane's "armed" rule: not reached this round.

Tests: `colosseum_round68_test` (invented data) 27 checks; round 67's Black67 check updated to the refit (UNKNOWN for
an archive the index does not know).

## Round 67 (2026-12-18) - the black between rooms, a come-near plane after a scene, a dome's stuck word, Rui at corners

- [x] **The black between rooms** (`field/Black67`, 2 lines FieldEvents.updateFade, 1 line Field.update): every room
      change of the field goes through the floor task's 0x800FF58C (common fns 9 / 8 = 0.5 s to / from black, the same
      for a door, a plane exit, the world map, a lift and a scripted 125 / 95); between them the game stays black for
      the LOAD (modes 3 -> 1 -> 2: release, disc read a frame at a time, 2 frames, the floor's phases; its main starts
      with the fade in). Dolphin e10 (30 captured frames a second): walk-in black 69, walk-out black 83, fades 15 each.
      The port faded straight back in (~1 frame of black, d67a). Now a hold of BASE + PER_KB x the target archive's
      model kB (two-point fit, RECONSTRUCTED) with the scripts held until the fade in. Real app d67c (Phenac house C,
      SPEED 1, viewed): hold 2.299 s (69.0 captured frames) in, 2.766 s (83.0) out; the 0.5 s fades unchanged.
- [x] **Round 66 risk (a)** (`field/Near67`, 1 line DoorHold66): the come-near list is built on every MOVING frame
      (0x8011163C returns no plane for a zero segment), not on the plane's enter. A plane entered during a scene now
      opens its (flagged) door on Wes's first step after it. Scan of every literal scripted walk end of Wes / Rui: the
      scenes that end on a come-near door plane open / close that door themselves (D2_pc_1F 18, M2_enter_1F 9,
      M4_enter_1F 13 / 14, M4_enter_B1 11 / 12); only D2_pc_1F fn 25 ends 12 units from one.
- [x] **Realgam's domes had no working plane from d41d_s03** (`field/DoorWalk64` story67): D4_dome_2 fn 4 closes door 4
      (native 96 state 2) and goes on into its main loop's "wait 1"; DoorWalk64 waited for a LONGER wait to call the
      door's wait over, so Wes kept 0x80000000 (Trig65: no plane) for good. Now a wait at another pc ends it too. y67i
      (before): 120 s at the dome door, no warp; y67m (after, SPEED 1): dome_2 -> walkway -> dome_1 -> dome_3.
- [x] **Round 66 risk (b), HYBRID66 replays** (SPEED 1 walking, battles 8): Pyrite y67g (windmill, police: max gap
      13.7), Agate slopes y67h (16.0), Realgam domes y67m (16.0) - fine; Agate M3_out -> M3_pc_1F (y67c / y67l): Rui
      stalls ~3 s at the house corner (-146.6, -14.4) while Wes runs north (gap up to 212); `Partner44` CRUMB67 (the
      newest clear trail point after the nearest, RECONSTRUCTED) did not change it (y67l): left OFF. Probe
      (lua/stall67.lua): no trail point in straight sight round the corner, west moves slide 0.2-0.5 - open.
- [ ] **Deep Colosseum** (M4_enter_B1): no checkpoint on D: reaches it; M4_enter_B1 is entered only from
      M4_bottom_1F, which only M4_out fn 26 (a come-near script, native 95 to room 62, gated by its locals from fns 34
      / 36) leads to. Not reached.
- [x] **Checkpoints played forward** (SPEED 4 travel, SPEED 1 at doors): Realgam domes y67m_s03 (D4_dome_1), y67m_s06
      (D4_dome_3); Mt. Battle y67n_s03 (D2_out, by the world map from the Under's M4_out_2), y67n_s06 (D2_pc_1F).
- [ ] **Mt. Battle rounds**: not started - at story 1002 the base's counter row 6 is not shown and row 7 (fn 27)
      ends without a box (y67s); the valley's gate (door 97, opened only by D2_pc_1F fns 18 / 25) stays shut. The
      Under's map exit after the lift opened once in three runs (y67o yes, y67p / y67q no: Wes overshot the plane
      at SPEED 4 and stood on it un-armed) - the port's "armed" rule, not looked into.
- [ ] DOLPHIN r2's second door type: no hand-off in dolphin2/ during the round (skipped); the Realgam dome door (come
      near door 120 + common fn 12) is a second door type the port now plays (y67m).

Tests: `colosseum_round67_test` (invented data); 28 checks; colosseum suite 212 / 212.

## Round 66 (2026-12-18) - a house door's walk-in in the game's order, Rui's follow, a hidden Rui's walks

- [x] **Suite first**: 201 tests, 15 red - all COLOSSEUM+ / LEGENDS / LIGHT content being edited by another agent at
      that minute (sq25 / sq29 / lboard scripts not defined, i5_vista dress, lq02k); every story test green.
- [x] **House door walk-in** (DOLPHIN r1 hand-off a; `field/DoorHold66`): native 31's order (come near before walk
      into, scripts run inside the pass, native 96 holds the loop for the clip), Rui idle during the hold, fade 0.5 s
      each way. d66d (Phenac house C, SPEED 1, viewed): 25 frames contact -> fade, 40 -> black; Dolphin e10: 26 / 40.
- [x] **Rui's POKe BALLS line + the 0x80000000 bit** (hand-off b): no stuck bit - fn 35's own 32 / 33 around its line;
      the gate is the game's (999 without 2462). d66c: the line twice, the bit cleared at each close.
- [x] **REACHED65 replayed**: t66a still stalled (D4_tower_2F); `Partner44` HYBRID66 (newest trail point from code,
      Wes's own path only while a wall holds her). t66b max gap 14.3 (was 108), c66b 17.9, 4 rounds won.
- [x] **M2_out fn 24** played (f66a, r65f from v57b_s25: colosseum 169-172 won, the scene, battle 101 won); the scene
      stood ~860 frames waiting for a hidden Rui's walk -> FieldCutscene HIDDEN_WALK66 (native 50 only hides the model).
- [x] **M3_houseC_1F fn 9** played (h66b from d26c_s26 via houseB -> M3_out -> houseC: the SMALL TABLET scene).
- [ ] Deep Colosseum walk-out, Realgam domes / Mt. Battle rounds: no checkpoints there on D:.

Tests: `colosseum_round66_test` 23 checks (invented data); colosseum suite 206 / 206 at the end of the round.

## Round 65 (2026-12-18) - trigger planes only from native 31's pass, Rui running in place at Pyrite

- [x] **"Room M4_cylinder_colo is not in the cache."** after The Under's rounds (`field/Trig65`, 1 line FieldEvents,
      DoorWalk64 sets / clears 0x80000008): native 31 (0x8012EBD4) tests no plane while the controlled character's
      word has 0x80000000 or while a scene holds the room loop; fn 14 stopped Wes on M4_enter_1F trigger 3 (a warp to
      the collision-less battle stage). Real app w65a (The Under, 4 rounds won, no note), w65b / w65e (Pyrite), c65a
      (Phenac stadium) - no note.
- [x] **Rui ran in place at Pyrite** (`field/Turn53` LOOP65): no follow step while the loop is held; w65e: Rui idle.
- [ ] **Rui stopped behind a post** (`field/Partner44` REACHED65, RECONSTRUCTED): not re-played in round 65 (round 66
      found it still stalls on the D4_tower_2F stair - see round 66).
- [ ] M2_out fn 24 / M3_houseC_1F fn 9 runs (f65b / h65b) stopped at the coordinator's handback.

Tests: `colosseum_round65_test` 17 checks; colosseum suite not re-run at the end of the round (round 66 did).

## Round 63 (2026-12-18) - a held scripted walk by the game's own rule, native 61's mode, the sack route

- [x] **Pyrite walk-in (M2_enter_1F fn 9)** read to the end: nothing turns .ccd object 0 off (0x8010C844 only from
      natives 96 / 118 / 122; door 37 has no object), the walk's mode and the word bits do not touch the walls, and the
      native-61 walk's frame 0x801858C4 has its own held rule: 61 still frames -> placed at the target. The port now
      runs that rule (`field/Stall63`, idle clip while held) instead of round 8's 1.0 s rule. M4_enter_1F (The Under's
      colosseum) has the same layout (door 78 without an object, a one-sided quad). Not seen in Dolphin (no save there).
- [x] **Native 61's mode** (0 = no turn, +0x22) read and ported (FieldCutscene KEEP_FACING63); every constant call on
      Wes / Rui uses mode 1, so no scene changes.
- [x] **Sack route** (boxtalk 1/-1/318/7/328: a reachable spot north of the sack, talks to the rope man) - f63a: the sack
      scene, the name entry, "RUI became a partner!", out to the world map; **FlagArea62's area 9** seen in the app (the
      world map opened: area 9 from 2, flag 2480 cleared, worldmap2 song).
- [x] Pyrite walk-out (fn 10) played (w63b, 4 rounds won at BATTLESPEED 8): held at the re-closed gate, slides into
      its seam, placed by the 61-frame rule (matches the code; doubt noted - Dolphin needed).
- [ ] More scenes (M3_houseC_1F, M4_enter_1F / B1, M2_out fn 24): no checkpoints there; see PLAN.

Tests: `colosseum_round63_test` 24 checks; colosseum suite 190 / 191 (legends7: LEGENDS r8's Pyrite lamp house work in
progress, not this round's files).

## Round 62 (2026-12-18) - every temporary flag cleared at the floor start, native 104's effect rows; cache 74

* Cache 74 (models r15 `farea` + FlagArea62), shared_cache74 published.
- [x] **Temporary flags** (`field/FlagArea62.lua`): areas 1 / 2 of the flag table at each floor change / area change /
      the world map; story point skips them. Played: w62d (continue + Pyrite colosseum walk-in + 3 battles), f62b
      (Phenac from the arrival to the world map; the world-map hook unit-tested only).
- [x] **Native 104 + an effect row** keeps the music (0x80165A44 r6 = 1): FOLLY's 0x44A, the Realgam domes' 0x44.
- [ ] **M2_enter_1F walk-in**: the blocker is .ccd object 0 (not door 37: no collision object); how the game passes
      is not found.

Tests: `colosseum_round62_test` 29 checks; colosseum suite 186 / 186.

## Round 60 (2026-12-18) - NEW GAME name entry, the room loop's pad / follower, Rui runs, the surprise mark; cache 73

* Name entry (user bug 1): front/Name60 from 0x800210F0 / 0x80029760 / 0x80028FBC / 0x800281F4 (kind 0 at NEW GAME);
  real app n60a (SPEED 1, typed name, the question, the opening after it; saved name read back).
* Scenes (user bugs A / B): Phenac's bridge scene after the stadium (M1_out fn 4, no 32) - Wes could move, Rui froze
  after it; native 31 now gates the pad and steps the follower (b60e before / b60f after, 40 stick tests 0.00 moved).
  No crash on leaving the map in either run (the world map exit is held by M1_out fn 35's line until 2462, as in code).
* Rui runs (user bug 3): Partner44 CODE60 (b60f). The "follows late after the sack": the follower waited for her scene
  clip role to clear - now the room loop's 31 moves her.
* Spotted mark (user bug D): field/Spot60 (b60f: the model over Rui during fn 4; first frames drawn dark -> unlit).
* TV (user bug 6): the 3.0 s wait is the game's (t60c). Truck (user bug 2): trigger object 10 rule found, no port
  difference proven (t60a / t60e). Bugs 4 / 5 and C: not reached this round.
* Coordinator items: Trans7 end fades (BattleApp DEFER_END60), SaveAsync54 unhook (test with a wrapper on top), cache 73.
  Not done: field music after CONTINUE in M1_out.
* Tests: tests/colosseum_round60_test.lua (34 checks); colosseum list 173 files, 0 failures (round59 test now accepts 73).

## Round 59 (2026-12-17) - Agate walk clip, the double battle's A fell through, Walls58 coverage; cache 72

- [x] Cache 72 (fx r12 Ptcl12Import), launcher import in place, shared_cache72 published.
- [x] USER BUG "Wes doesn't play his walking animation in Agate": native 33 called every frame by M3_out stood Wes
      each frame (FieldCutscene); now only after a scene / a scripted move. a59e (SPEED 1): run cycle plays.
- [x] Double-battle hang (r58 battles 108 / 124): front/Target8 let the target's A also pick FIGHT for the next
      POKeMON; with the harness reusing slot 1's move index a Shadow POKeMON in slot 2 sat on a locked move. Fixed
      both; d59c: 8 doubles, 25 slot-2 choices, 0 stalls.
- [x] Walls58 coverage: static reach over 119 rooms (no place lost, no pass-through but scripted barriers) + a real
      walk of Agate / Phenac doors (w59b).
- [ ] Field camera module 0x80177A64 (not started).

## Round 58 (2026-12-16) - walls stop from their front side (the Pyrite stall), the PC's save questions, poison walk played; cache 71 (no bump)

- [x] **Poison while walking in the app** (SPEED 1; AID: the party poisoned at low HP by the harness, counted): v58q
      (Phenac, 4 members at 9 / 3 / 5 / 7 HP): a tick every 4th Field20 step (7.0 units), 1 HP off each poisoned
      member, sound 0x54 each tick, the red pulse (frame average +17 R vs +4 G against the frame before:
      shots_app/v58q_psn_pulse_*), "UMBREON fainted!" (17486) with friendship 70 -> 65, MAKUHITA (Shadow, heart level
      2) unchanged, BAYLEEF (Shadow, level >= 3) its own counter; the 4th faint -> "WES whited out!" (17487), money 9076
      -> 4538, HP / status / PP healed (native-216 path logged), Hyper Mode off, the restart place S1_shop_1F entry 1.
      v58s: the two lines in full (v58s_psn_msgfull_17486_f472 / _17487_f633). All as round 57's reading (Poison57).
- [x] **The v57c stall in Pyrite was a port bug** (field/Walls58): Wes stood at (6.5, -198) against M2_out's collision
      object 28 - a 200-unit vertical quad across the plaza (also trigger plane 19, fn 29 = the kid's line), switched on
      by native 118 while 1027 is set and 1028 clear (fn 6 after the "Help me" scene, fn 2 at load). Probes (v58b:
      8-direction pushWalls / floorAt / tryMove at the stall) showed walls only. start.dol's push (0x8010E53C) stops
      a point only on a triangle's FRONT side (normal . (p - v0) >= 0) by the face, the flagged edges (attribute
      upper half & 7) and the corners between two flagged edges; the quad faces south, so the game lets Wes in from
      the north and keeps him from leaving. The port pushed from both sides with every edge solid. Fixed for disc
      rooms (+ rooms keep the old push). v58c (the same save as v57c): M2_out -> M2_building_1F in 12 s (was 543 s and
      failed), the kid's line once when crossing.
- [x] **The PC's SAVE questions** (field/PcSave58; FORMATS "Round 58, THE PC'S SAVE SCENE"): window 0x28 (the save
      summary) + 0x3C01 in the help line + YES / NO (window 0x11 at 0x3C, 0x118, YES first); 0x1B60 (NO first) when
      the card file holds another game's save and this game was never saved, NO -> back to 0x3C01. v58p (Phenac PC,
      SPEED 1, keys): NO -> saves 2 -> 2; YES -> 2 -> 3 "The game was saved."; the overwrite case by an AID (the card
      file's id changed + the game marked unsaved, both undone): 0x1B60 on NO, NO -> 0x3C01, B -> menu, 0 saves.
- [ ] **The subway car's camera through the slabs**: read, not fixed. fn 10 has no camera native (natives 92 / 93
      there are floor getters); the game's field camera module (0x80177A64) runs during the ride and the port's field
      camera is its own orbit (FORMATS "Round 58, THE FIELD CAMERA"). Porting that module is the fix (next round).
- [x] **Regression walk** (v58w, from v57b_s06 = D4_out, ROUTESET r58w = r57p from step 7, SPEED 6, intros SPEED 1):
      Pyrite (Calda already beaten in this lineage), police (1020), guild + leader + scene, back to Phenac's PC
      heal, Pyrite again: the kid's scene, battle 101 won with YANMA SNAGGED, the building 1F-3F: 108 / 110 / 112 /
      116 / 114 / 118 / 122 / 120 / 124 (ELIDI) all won (round 57 lost ELIDI), the roof, 4F reached in 1025 s; every
      intro foe first, Layout4 places as round 55, saves 212 queued = 212 written, no walk failure under the new walls.
      Two battles (108, 124) stalled for the 90000-frame cap with the new Shadow YANMA (Hyper Mode in 124) in the
      second slot of a double after the first slot's command; both re-fought and won at once - NOT diagnosed (driver's
      player vs a port battle-menu hang: next round). The route then stopped at 4F (the driver counts the timeouts as
      losses and left the scene's settle early).
- [ ] Agate: the driver has no route past Pyrite's colosseum yet (not walked).

Tests: `colosseum_round58_test` 31 checks (invented data); colosseum suite 164 / 164 (one mid-round failure in ROAD's
road1 R5 while ROAD was editing - gone at the end).

## Round 57 (2026-12-16) - METAGROSS purified in play, poison while walking, the battle message queue; cache 71 (no bump)

- [x] **METAGROSS's purification** (legit play, no aids; SPEED 6 travel, SPEED 1 judged): m48d_s13 -> 2 Pyrite challenges
      (177-184 won 8 / 8, METAGROSS leading) -> heart 7500 -> 5850 (battle action 0 -75 each, Hyper Mode CALL action 2
      -300 each, walking action 1 -75 per 257 steps - one boundary filmed at SPEED 1: p57a_heart1_*) -> Agate, 14 VIVID
      SCENT ($16,800) + 2 owned, scents (action 4 x 3 x 1.5 = -450 each) -> 0 -> the Relic Stone (p57b, SPEED 1: summary
      "about to open", the scene with Celebi and the aura leaving, summary Lv 53 with EXP) -> PURIFIED, Lv 50 -> 53.
- [ ] The 13 Shadow POKeMON in the late saves' PC boxes (not started: 60-130 points each).
- [x] **The scheduler behind 0x80375CC8** (FORMATS round 57): a lookup table of (kind, sub) rows; 0x801F0B00 queues a
      message in a 32-slot FIFO and runs the kind's +0x04 at once, 0x801F09D0 drains them; posting order = foe team (5)
      before the player's (4) for both the setup and the intro - round 53's order confirmed, no port change.
- [x] **0x8012AD50 = poison while walking** (`field/Poison57`, NEW - the port had no field poison): every 4th step
      (the heart gauge's 7.0-unit step, not while flag 2222), 1 HP off each poisoned member; fainted -> 17486 + name,
      friendship event 7 (-5 / -5 / -10; a Shadow POKeMON's own counter from heart level 3); nobody standing -> 17487,
      money / 2, party healed (HP / status / PP), Hyper Mode off, warp to the restart place; the 0x1F0808 pulse + sound
      0x54 (curve reconstructed). Tests only (no poisoned walk in the app this round).
- [x] **0x80034FB4 / 0x80033278** = scene 0x393 (carde_menu, the e-Reader card menu) and its helper - not ported.
- [x] **The subway car (M4_subway_B2_1 fn 10)** played both ways with Bits53 (s57a, from p57b_s05: Pyrite's lift, the
      F-DISK UFO (M4_out fns 40 / 41), M4_enter_1F, B1, B2_1; scenes at SPEED 1, sheets/s57a_w01 / w02): touch t4 (top,
      y 240) and t5 (bottom, y 0) each run fn 10: 64 (.., 0x700) clears Wes's word (1792 -> 0), 113 ghost steps into /
      out of the car, the ride, 63 restores 1792; Rui rides along and walks out behind Wes. The camera passes through
      the floor slabs during the ride (frames 5-8 of w01) - not compared with Dolphin (no capture kit on D:).
      M2_out fns 33 / 34 and M4_bottom_1F fns 9 / 10 have no caller found (no script call / native names them).
- [x] **The world map's Pyrite marker**: flag 1016 (D4_out fn 2 only); c55d_s10's lineage (made with rounds 22-24's
      list map) lacked it - the walk goes Phenac -> D4_out -> Pyrite as the game does (driver fix, not a port bug).
- [x] **Regression walk** (v57b, c55d_s10, SPEED 6, every battle intro at SPEED 1): Phenac PC heal (83), the map via
      D4_out (markers 1 102 3 -> 1 102 3 15), Pyrite: police, the guild + leader + scene (1022 / 1023), back to Phenac
      to heal, the building 1F-3F: 10 trainer battles (101 / 108 / 110 / 112 / 116 / 114 / 118 / 122 / 120 won, 124
      ELIDI lost with three members fainted - the route walked four fights without a heal). Checked: every intro foe
      first ("ELIDI sent out CACNEA and TENTACOOL!" then "Go! UMBREON!"), Layout4 places as round 55 (+-26.3 / 35 x
      0.875, trainers 56.9; a single's own POKeMON at 0 / 35), the whiteout to the Outskirt Stand (S1_shop_1F) with the
      party healed HP + PP (Heal54) and money halved, saves: 252 queued = 252 written, 0 dropped, no errors. Nothing broken
      found. v57c (from the whiteout save): Pyrite's "S-Someone... Help me" scene, then the walk to the building stalled
      at (6.5, -198) - not diagnosed (driver planner vs a blocking actor).

Tests: `colosseum_round57_test` 25 checks (invented data); colosseum suite 158 / 158 (a mid-round sweep had 5 failures in
other agents' files being edited - assets1 / 2 / 4, interiors1, legends3 - gone at the end).

## Round 56 (2026-12-16) - no + slot lost on quit, unflushed writes keep the old save, native 216 (1); cache 71 (no bump)

- [x] **The lost + slot** (COLOSSEUM+ r13): LÖVE 11.5 does not wait for a running love.thread at process end, and
      both save writers are threads; a window close / love.event.quit / a crash skipped the field's and + quit, so
      queued writes were dropped and a write in flight was cut; then PlusMode.slots read plus_state.lua before any
      recovery and called the slot empty (no CONTINUE, NEW GAME without the question). Fixed: `field/QuitFlush56.lua`
      (love.quit -> the game's own quit, both writers flushed + stopped/joined; crash handler flushes), SaveQueue42 /
      PlusSaveAsync `stop`, no PhysFS in-place write over an existing save when the safe write fails twice,
      PlusMode.slots flushes + repairs each slot first, a slot with any file is USED (NEW GAME asks, CONTINUE while the
      field save loads), clearSlot backs the slot up to colosseum_plus/backup/slot<N>/.
- [x] **SafeWrite55 Flush failure** (the "WriteFile/Flush 483" sweep failure): written + closed but unflushed -> the
      .bak55 swap with the old save kept as .bak55 until the next boot finds the new one complete; DURABLE = false in
      tests; round 55's test uses its own folder under tmp/colosseum_tests.
- [x] **Real app, after the G: drive failed, redone on D:** (own appdata rebuilt from shared_cache71 + the r56 slot
      copy; + slot 1, worker steps slowed 0.8 s): close (777011), launcher BACK then close (777012), crash ->
      errorhandler flush 13 s (777013) - field save AND plus_state.lua both carry the marker each time, no .tmp/.bak
      left, the next boot's slot list shows CONTINUE (time 5028 s). The pre-interruption G: check boot that showed
      the slot "damaged" is not reproduced on D: (same files parse fine) - read as the failing drive.
- [x] **Main-thread save timing with SAFE_SYNC** (SaveAsync54 off, durable): 228-244 ms a save (4 files, max file
      92 ms) vs 4 ms without the flush; the normal path stays the worker (1-2 ms on the main thread).
- [x] **Native 216 (1)** = 0x801C857C: poison / bad poison (member statuses 3 / 4, table 0x8035BBA8) cleared on the
      party; callers M2_windmill_1F fn 12, M3_houseC_1F fn 9, M4_labo_B1 fn 8 (`Field21.curePoison`).
- [ ] METAGROSS's purification (not attempted).

Tests: `colosseum_round56_test` 35 checks (invented data); colosseum suite 153 / 153.

## Round 55 (2026-12-16) - crash-safe saves + boot recovery, where the challenges heal (from the scripts), native 134, co-op layout; cache 71

- [x] **Save safety** (`field/SafeWrite55.lua`, SaveQueue42 "-- story55", 1 line ColosseumRuntime.boot): .tmp55 flushed
      + verified, atomic MoveFileExW replace (or the .bak55 swap); main-thread save writes too; boot recovery over the
      root and + slots. Tests: every step of both protocols "killed", then recovered - the save always loads. Real app,
      own LOVE PID killed mid-save (SPEED 4, slowed worker steps), then a second boot: k55b (.bak protocol, killed with
      the save removed from disk) restored from .tmp55; k55d (atomic, killed after verify) old save kept, .tmp55 removed;
      k55e (.bak protocol, killed after the new save was in place) .bak55 removed. ROAD r5 noted for PlusSaveAsync.
- [x] **Coordinator 1b: the challenges' heals** (FORMATS round 55): Phenac / Pyrite / the Under heal between rounds,
      Realgam does not (rounds 1-4), Mt. Battle after each win; the port already followed the scripts; round 54's
      docs sentence about D4_casino_colo corrected. Played h55a (SPEED 1): HP / PP after each round healed by native 216.
- [x] **Native 134** (the money) - the hotels' paid heal works (battle/Prize25).
- [x] **Layout4**: online co-op's two trainers placed per row (0x801C3430). Checked in the app (SPEED 1): the Under's
      round-1 double (b55a) and BATTLE NOW's double battle (bn55b) - places and send-out shots as expected; a + battle
      not run (same BattleApp path).
- [x] **Phenac's challenge from the new-game route** (c55b / c55d, SPEED 6): hotel heal, CAIL 95 won, Phenac PC,
      the receptionist, rounds 37-40 won, champion message 23454. Checkpoint c55d_s10.
- [ ] METAGROSS's purification (not attempted).

Tests: `colosseum_round55_test` (invented data); colosseum suite 148 / 149 (colosseum_plus4: repo model size
checks for ASSETS' lib_* models - not this round's files).

## Round 54 (2026-12-16) - field saves off the main thread, PP with every heal, BATTLE NOW in the app, the battle layout from code; cache 71

- [x] **Field autosave hitch** (`field/SaveAsync54.lua`, SaveQueue42 "-- story54", 2 lines SaveRules43): every
      save through SaveRules43 queued to the worker; the worker writes with io.* into the proven save folder (no
      PhysFS lock: love.filesystem.write's flush blocked every main-thread love.filesystem call), coalesces a file
      queued twice, readers get the queued bytes. Real app, S1_shop_1F, 6 saves each way, busy disk: sync 4.2-20.0 s
      a save, queued 0.6-1.1 ms with the next frames <= 17 ms; files byte-identical (s54a-s54c).
- [x] **PP per the ROM** (`field/Heal54.lua`): 0x8012086C restores HP + PP (+ PP UPs); used by natives 83 / 216,
      the whiteout, Battle Mode's team copy and the PC box's store. Native 216 / the whiteout / Battle Mode / the PC
      box now restore PP (83 already did). Played: the Under 349-352 won 4 / 4 (p54a); the heals between rounds
      and after the last gave the used PP back.
- [x] **BATTLE NOW in the app** (bn54a-c, SPEED 1): foe's team first; Battle Mode now installs battle/Flow52 (the
      side's line goes up with its throw), opening 11.04 -> 7.85 s.
- [x] **The battle layout from code** (coordinator / MOVE FX r11's proposal): battle/fx/Layout4 (0x801C3430) switched
      ON - trainers 65 s out and 8 s aside of a single POKeMON; the send-out shots show the trainer behind his
      POKeMON (bn54c). fx4 test's check updated.
- [ ] **Phenac's challenge**: from the r22-r24 new-game playthrough's Pyrite save (d23a_s45; not a fresh new game):
      2523 set (M2_enter_1F row 2, message 20632), CAIL's battle 95 reached twice and lost (party Lv 27-30 with two
      members fainted in that save; the hotel's row 1 talk did not heal - the hotel's 83 is in another branch). Not
      opened; needs training / a heal route first.
- [ ] METAGROSS's purification (not attempted).

Tests: `colosseum_round54_test` 25 checks; colosseum suite 143 / 143.

## Fix-core 1 (2026-12-21) - the user's play reports: the Phenac peon's second battle, the news song, the whiteout place, AUTOSAVE, the clip rate, the KO choice, the snag ball / box, Transform, doors, NEXT GEN on OpenGL ES

Kit: scratch `colosseum/fixcore1` (copied lean from r77; `fh/` = the FieldApp battle harness from fx12; NOTES there).
No cache change (cache 76, no import). Before / after runs use `FC1OFF=1` (FixCore1.ON = false) or `CLIPRATE=1`.

- [x] **1. Phenac's Cipher Peons: the same battle again, then no follow** (`field/FixCore1`, user bug).
      FROM CODE: the game takes the A press inside native 31 (0x8012EBD4, the room loop's pass: press-A list ->
      0x80116D30 -> the talk 0x8012C0B4) and runs the talk there at once (0x800F7434): the loop is held for the talk.
      M1_out's loop (fn 7) tests "1004 and not 2649" at its top, before it calls native 31 again -> fn 26: the three
      peons run off and hide and native 126 (1, 1) turns Rui's follow back on. The peon's talk (fn 22 / 23 / 24) has
      no beaten test (battle 27 / 532, the scene fn 47 with 126 (1, 0), flags 1004 + 2514 / 2515, fn 44).
      CAUSE (port): talks are threads and FieldEvents took A on any frame. Reproduced in the real app (run p4, from
      r22's d22l_s27, A pressed every 20 frames after the battle as a player pages the lines): the talk thread ended,
      the next A - before the loop's next pass - talked to the same peon: battle 27 twice (shot `p3_b27_2_intro`);
      its scene's 126 (1, 0) came after fn 26's 126 (1, 1): Rui stayed put. field/Talk23 (one talk at a time) was not
      even in the A chain after a CONTINUE (Door23.install returns before installing it when the room's door table
      is not loaded yet; the events object also sat on another FieldEvents class table than `require` answered).
      FIX (the game's order): A starts a talk only while the room loop polls native 31 (FieldCutscene.padOpen, the
      story60 rule the pad and planes already follow) and only after the loop has polled native 31 again since the
      last talk ended; Talk23's rule is carried in the same wrapper, put on both class tables. PLAYED: p6 (same
      checkpoint, 40 A presses after the battle): one battle, the peon runs off, Rui follows the walk after it
      (`p6_rui_22`, role run, gap 12).
- [x] **3. The news sound after the broadcast** (`field/FixCore1`, natives 228 / 138). S1_shop_1F fn 4 (flag 987
      clear): local 5 = native 228, 104 (28, 0, 127) = song row 28 me_news_song, 182, 138 (28, 1000, 0, 255),
      104 (local 5, 0, 80). FROM CODE: 228 (0x801653C4) answers the music slot r13 - 0x5774 (the room's song then);
      138 (0x8016597C) ramps the music group's sound to 0 over its 2nd argument (0x80165C70 -> 0x8016737C, a MusyX
      volume ramp, not a stop) and waits it out (0x80165D0C), then 0x80165A44 on the same song only rewrites its
      volume byte; the next 104 switches the slot back to the room's song (50 ms out + stop of the news). CAUSE: 228
      and 138 were unhandled (0): the last 104 asked for row 0 (no row) and nothing replaced the looping news. Now
      228 answers the playing song, 138 ramps to 0 and holds the thread. PLAYED (real app, a NEW GAME through the
      front end and the name entry, SPEED 1): tn_on - 0x1C me_news_song with the bulletin (17006), then 0x4 stand_song
      back at volume 0.63 (= 80 / 127) once the broadcast ends; tn_off2 (FixCore1 off from boot, before): the last 104
      asks for row 0 ("0x0: song 3 has no file") and me_news_song plays on until the run ends.
- [x] **4. The whiteout place** (`field/FixCore1`; GAPS "native 161's warp"). FROM CODE: the lost battle (0x8020DAD0
      -> 0x80113FE8) takes native 161's one-shot place, else the RESTART PLACE (state words 5 / 7 / 8). Besides the
      new game (2 / 1 / 1) and native 246 (Mt. Battle), only the two SAVE paths write them: native 24's PC
      (0x8003842C -> 0x80038A0C) and native 235 (0x801C766C) copy the current floor's (floor, from, entry) - the
      transition record's +0x3C / +0x40 / +0x44 (0x8011418C) - into the words (setters 0x80135B6C / B4C / B3C), then
      open the save (0x801D0748). So a whiteout goes back to the room of the last PC SAVE. CAUSE: the port's PC save
      never wrote them (161 was already ported in r22; GAPS was stale). Now the PC's SAVE sets them first
      (Field22.setRestart). PLAYED (real app, r22's d22m_s39, Pyrite first visit, SPEED 2; AID: party at 1 HP):
      wa2 - the police PC's SAVE sets 16 (M2_police_1F) / 15 / 0, EMOK (battle 56, no 161) lost -> the whiteout lands
      in M2_police_1F; wb2 (FC1OFF, before) - restart stays 2 / 1 / 1 and the same loss lands in S1_shop_1F.
- [x] **5. AUTOSAVE as an option** (ColoOptionsSettings row `autosave`, TEXT & GAMEPLAY, default ON;
      `field/SaveRules43.autosaveOff`, 3 anchored lines in `plus/PlusSaveRules`). OFF: an automatic save is dropped
      (returns false so Field22 writes no spot file), a + run writes no + state at rest or on quit; the PC's SAVE,
      native 223 and the ending's saves (SaveRules43.explicit) still save. PLAYED: wa with AUTOSAVE OFF: allowed 0,
      explicit 1 (the PC), the driver's own per-step saves dropped.
- [x] **6. The clip rate** (`field/FieldActor` CLIP_RATE 0.5, FieldSummary17 30 fps, follow/Follow keeps its feet
      matched). FROM CODE: the character's motion kind (0x80185B90) plays its clip at 0x800EC9DC rate sda2 -0x5EFC =
      0.5 a tick; the partner's mover 0x8012C660 0.5 (1.0 only below -0.4 speed); natives 96 / 97 / 178 / 231 0.5;
      the summary model's loader 0x8010A88C 0.5. The port stepped characters one frame a tick (twice as fast); battle
      models were already at 0.5 (fx/MotionRate1). Movement speeds are unchanged (Path44: stride / clip frames a
      tick). PLAYED: fb (CLIPRATE 1) / fa, M1_out, Wes's idle and run frames logged every 3 frames: 5.0 clip frames per
      3 frames before, 2.5 after; same ground covered (`film_run_before_after.png`).
- [x] **7a / 7b. The snag's extra ball and the target's HP box** (`battle/FixCore1`). CAUSE: fx/Snag9 held the LAND
      ball frozen at its end marker while SHAKE played (a still ball inside the shaking one); Battle19's HP boxes
      skip a battler that is hidden (SnagFx1 hides it after LAND) or caught (the rules mark it at once). FIX: a new
      ball step lets the other held ball steps go (the last SHAKE ball still stays on the ground); the target's box is
      drawn while its ball sequence plays and goes with the caught step / its removal. fh harness, battle 27, a
      POKe BALL at BAYLEEF (aid): snag_off_34 two balls, no box; snag_on_33 one ball, BAYLEEF's box up.
- [x] **7c. Faint -> party choice -> send-out** (`battle/FixCore1`). CAUSE: the rules put their own pick in the
      slot (checkEnd) and Battle19 opened the party page only after that switch event had started: the pick's ball
      run was already playing, the page's swap hid it and stood the chosen one in idle (no ball, no camera, the HP
      box from KoOrder1's roster still the old one); the hidden actor came back through the send-out code (two
      battlers on one tile) and a double KO's second switch still named the chosen POKeMON. FIX: the page opens
      BEFORE the switch event; the choice goes into the rules' slot + the event (+ its Go! line); a later switch of
      the same turn that named the chosen one gets the rules' first pick. fh harness (battle 110, both actives at
      1 HP, aid): ko_off: MAKUHITA's ball run, then CROCONAW idle beside it (side 1 actors shown 2 for one slot);
      ko_on: the page first, then CROCONAW's ball + camera (`ko_on_06`), slot 2 asked again, one battler per slot.
- [x] **7d. Transform** (`battle/FixCore1`). The rules said "But it failed!" (effect 57 unported) while the move's
      effect hid the user (Ditto vanished with its box). Ported as Gen 3: types, stats but HP, stages, ability, moves
      at 5 PP, the look (the target's species model at the user's place, the box keeps DITTO); line fight 30126;
      undone on a switch-out and before the party is written back. fh: dit_off "But it failed!" + Ditto hidden;
      dit_on "DITTO transformed into BARBOACH!" with BARBOACH's model (`dit_on_23`).
- [x] **8. Doors: the coordinator's DoorHold66 give-up kept** (`field/DoorHold66`, "coordinator fix 2026-12-20":
      the walk-on wait after a door opened ends after 1.5 s when Wes does not cross the plane). round66 / 67 / 68
      tests 23 / 28 / 27 checks, 0 failures. PLAYED: dh2 (real app, SPEED 1, d22l_s27): house C's door opens on the
      come-near plane (hold), Wes walks away 45 units -> the hold is given up (abandoned 1, no pass held), then the
      shop's door: open, walk-in, M1_shop_1F (`dh2_doorpeek_open` / `dh2_doorpeek_away`). No change needed.
- [x] **9. NEXT GEN on OpenGL ES** (`render/gfx/GfxGuardFc1`). PLAYED here under ES (LOVE_GRAPHICS_USE_OPENGLES=1:
      an ES 3.2 context, NVIDIA): NEXT GEN drew a black wedge over the lower right and black speckles; desktop GL
      with the same settings is clean. Bisected (gcfg1-15): SSR off took the speckles; with every effect off the
      wedge stayed; an 8-bit scene target (instead of rgba16f with the readable depth texture as its depth) has
      neither, with SSR / SSAO / TAA / bloom on. A driver that cannot draw that pairing at all leaves the clear colour
      behind the composite - the grey layer of the Android report. FIX: on ES the scene target is 8-bit
      (Gfx.caps().hdr = false, logged once); a frame whose MRT model variants all failed (normals never written) or
      ES without highp in pixel shaders runs no normal-based pass; on ES the first frame's normal target is read back
      once (4 x 4) and the normal passes stay off if nothing wrote it. `gles_before_after.png`. Residual: faint
      horizontal banding on the floor under ES (not on desktop GL); not chased.
- [ ] **2. Pyrite on the first visit (Miror B.'s hideout open, the construction lot's gear): NOT reproduced, not
      changed.** From r22's d22m_s39 (M2_out, 1017, the earliest Pyrite save in the kits): the building's door (door
      row 15, needs flag 1034) stays shut - Wes cannot walk in (q4); the driver's planner reached neither the 3F walk-in
      (link t 7) nor the cave (t 8) in 500 s (q5 / q6: inconclusive, not a proof either way). Read: M2_out fn 1 (the
      floor's Modify) plays clip 1 of set 9 - the crane over the lot (13 joints, clips 3 / 300 frames) - on EVERY load
      (native 115 at the jump target, unconditional), clip 0 when 2522 && !2743; the lot's blockers (collision objects
      27 / 28 / 31, row 14) are shown only from 1027 (fn 6's "There's trouble" scene) - the port does both as the
      scripts say. The "A worn gear is on the floor. It appears to be junk." planes (t 1 / 2 / 3) are plain message
      rows (the common message function) with no flag: the junk gear is there from the first visit in the game too;
      "found the GEAR for the WINDMILL!" (20465) is not in M2_out's script. Needs the user's exact place (which door /
      which gear model) or a Dolphin side-by-side from dolphin2's K15_pyrite_arrival state.

Tests: `tests/colosseum_fixcore1_test.lua` 45 checks (invented data: the A-press gate, natives 228 / 138, the PC
save's restart place, AUTOSAVE on / off, the clip rate, the KO choice incl. a double KO, Transform / restore, the
snag's held ball, the ES normal-pass guard); round66 / 67 / 68 green. Colosseum suite: 287 tests, 262 green; the 25 failing are COLOSSEUM+
content work in progress by the parallel FIX-PLUS agent (`overlays/*_e16.lua` listed in plus/data/manifest.lua but not
written yet: 23 tests; assets1's glasslab library entries; postgame5's e4_rim boulder) - none touches this round's files.
Not done: item 2 (above); the faint floor banding under OpenGL ES (item 9); the TV press-A function's camera / jingle
(common function 19, unchanged).

## Fix-core 2 (2026-12-22) - BIDE and every multi-turn / stateful move effect; the P*DA's SNAG LIST

Kit: scratch `colosseum/fixcore2` (lean copy of fixcore1; cache 76, no import).

- [x] **The multi-turn and stateful effects** (`battle/Turns2.lua`, installed by battle/FixCore1 after every other
      rules wrapper; BattleApp's command menu skips a locked / recharging / charged battler). The port's rules did
      most of them as a plain hit or as "But it failed!" (effect not ported). Colosseum (and XD on the same engine)
      runs Ruby / Sapphire's battle engine: the moves carry Gen 3's effect numbers and the fight text is R / S's
      battle string table (30121 "is storing energy!", 30122 "unleashed energy!", ... - every line used is the
      disc's). RECONSTRUCTED: Colosseum's effect script table was not located in start.dol (no pointer table of
      scripts; the scripts are referenced from code), so the effects follow Gen 3's scripts and end-of-turn order
      (pokeruby / pokeemerald), not a byte-by-byte trace. Table (tests: `tests/colosseum_fixcore2_test.lua`):

| Effect | Before | Now |
|---|---|---|
| BIDE (26) | "But it failed!" | FIXED: turn 1 "used BIDE", turn 2 "is storing energy!" (no PP, locked), turn 3 "unleashed energy!" + 2 x the damage taken since BIDE to the last attacker (type immunity kept); nothing taken -> "But it failed!"; the AI and the menu are locked |
| THRASH / OUTRAGE / PETAL DANCE (27) | one plain hit | FIXED: locked 2-3 turns (no PP after the first), then "became confused out of fatigue!" |
| ROLLOUT / ICE BALL (117), DEFENSE CURL (156) | plain hit / failed | FIXED: locked 5 turns, power x2 a hit (x2 after DEFENSE CURL), a miss ends it; DEFENSE CURL: DEF +1 + the curl mark |
| FURY CUTTER (119) | plain hit | FIXED: doubles each consecutive hit up to 160 |
| SOLAR BEAM / RAZOR WIND / SKY ATTACK / SKULL BASH, FLY / DIG / DIVE / BOUNCE | ok (r48 Charge48) | ok + FIXED: SKULL BASH's DEFENSE +1 on the charge turn; GUST / TWISTER (x2), THUNDER, SKY UPPERCUT reach FLY / BOUNCE, EARTHQUAKE / MAGNITUDE (x2) DIG, SURF / WHIRLPOOL (x2) DIVE; no command menu on the second turn |
| HYPER BEAM family (80) | plain hit | FIXED: after a hit, "must recharge!" the next turn (no action, no menu) |
| UPROAR (159) | plain hit | FIXED: locked 2-5 turns, "caused / is making an UPROAR!", sleepers wake ("woke up due to the UPROAR!"), sleep fails ("can't sleep in an UPROAR!"), YAWN fails, "calmed down." |
| RAGE (81) | plain hit | FIXED: hit while raging -> ATTACK +1 "RAGE is building!" until another move |
| COUNTER (89) / MIRROR COAT (144) | 70-power hit | FIXED: 2 x the last physical / special damage taken this turn from a foe, else "But it failed!" |
| FOCUS PUNCH (170) | plain hit | FIXED: "is tightening its focus!" before anyone moves; hit first -> "lost its focus and couldn't move!" |
| FUTURE SIGHT / DOOM DESIRE (148) | plain hit at once | FIXED: "foresaw an attack!" / "chose DOOM DESIRE as its destiny!", typeless damage at use, lands at the end of the 2nd turn after ("took ...'s attack!"); a pending one fails |
| PERISH SONG (114) | failed | FIXED: "All affected POKeMON will faint in three turns!", counts 3-2-1-0 each end of turn, faint at 0 |
| WISH (179) | failed | FIXED: "made a WISH!", the slot heals half the wisher's max HP at the end of the next turn ("WISH came true!") |
| STOCKPILE / SPIT UP / SWALLOW (160-162) | failed / plain hit | FIXED: up to 3 ("can't STOCKPILE any more!"); SPIT UP 100 x n, SWALLOW 1/4 / 1/2 / full; with none: "failed to SPIT UP / SWALLOW a thing!"; the stock is spent |
| ENCORE (90) | failed | FIXED: the target's last move 3-6 turns (forced, AI too), "got an ENCORE!" / "ENCORE ended!" |
| DISABLE (86) | failed | FIXED: the last move 2-5 turns; using it: "X's move is disabled!"; "is disabled no more!" |
| TAUNT (175) | failed | FIXED: no status moves for 2 turns ("can't use ... after the TAUNT!") |
| TORMENT (165) | failed | FIXED: not the same move twice in a row |
| LEECH SEED (84) | failed | FIXED: "was seeded!" (GRASS: "evaded the attack!"), 1/8 a turn to the seeder's slot |
| WRAP / BIND / FIRE SPIN / CLAMP / WHIRLPOOL / SAND TOMB (42) | plain hit | FIXED: the move's start line, 1/16 a turn ("is hurt by ...!"), freed after 3-6 ends of turn |
| PROTECT / DETECT (111), ENDURE (116) | failed | FIXED: success 1, 1/2, 1/4, 1/8 chained, fails when moving last; the blocked move: "protected itself!"; ENDURE: 1 HP "ENDURED the hit!" |
| DESTINY BOND (98) | failed | FIXED: a KO before the user moves again takes the attacker ("took ... with it!") |
| GRUDGE (194) | failed | FIXED: the KO move loses all its PP |
| YAWN (187) | failed | FIXED: "made ... drowsy!", asleep at the end of the next turn |
| SPIKES (112) | failed | FIXED: up to 3 layers on the foe's side; a POKeMON coming in (not FLYING / LEVITATE) loses 1/8, 1/6, 1/4 |
| Weather durations (RAIN / SUN / SAND / HAIL) | ok | ok (battle/Weather1, from code: 5 turns, colosseum_weather1_test) |

      XD: XdBattle uses the same BattleRules; Turns2 is installed by the Colosseum battle install (FixCore1); the xd_*
      tests pass unchanged.
- [x] **4. The SNAG LIST** (`field/SnagList1.lua`; 2 anchored lines in field/FieldPdaScreen; OPTIONS row SNAG LIST).
      CAUSE: the P*DA's Snag List page drew its windows with no rows - nothing read any data. FROM CODE: the list
      (0x8003C7C0) reads the SHADOW TABLE's flags per entry (+0x12 snagged, +0x14, +0x16, +0x1C, the place +0x0A) and
      the met flag +0x0C is set when a Shadow POKeMON is met in battle (0x801EE958). Now: the rows = every Shadow id
      met or snagged (species / level from the Shadow table), SNAGGED / PURIFIED / NOT SNAGGED, the model of the chosen
      one; the met flag is set when a Shadow POKeMON comes out in a field battle; an old save rebuilds the flags from
      the party / PC Shadow members (snagged, purified). RECONSTRUCTED: the +0x14 flag (not imported - PURIFIED comes
      from the members), the place names, the page's own layout and state words.
      FULL POKeDEX: COLOSSEUM+ always, the vanilla game with OPTIONS SNAG LIST = FULL POKeDEX (default SHADOW ONLY):
      the Strategy Memo's dex (every species, seen / caught) with the Shadow marks of the chosen species. Seen /
      caught: Memo2's battle hook (foes seen, party caught) + the party and PC every 3 s in the field (gifts, trades,
      eggs, snags, old saves).
- [x] **Played** (SPEED 1, fh harness = FieldApp + BattleApp in LÖVE, battle 110, a counted aid: the party):
      BIDE (bide2: SNORLAX) - turn 1 "SNORLAX used BIDE!" (special motion, no damage), turn 2 "is storing energy!",
      turn 3 "unleashed energy!" and the hit (`shots/bide_filmstrip.png`). Found in play: the disc's BIDE row has a
      power (1), so the rules hit with it on turn 1 - Turns2 now runs BIDE's first turn itself (setbide only).
      SOLAR BEAM (solar2: MEGANIUM) - "took in sunlight!" + the charge motion, next turn SOLARBEAM, super effective,
      BARBOACH fainted (`shots/solar_filmstrip.png`).
      SNAG LIST (real app, r77's d75a_s01, Realgam): sl3 SHADOW ONLY - 12 rows (01 MAKUHITA / 02 BAYLEEF PURIFIED,
      25-32 SNAGGED), the old save's flags rebuilt (12); sl4 FULL POKeDEX - the dex (ALL 386, SEEN / CAUGHT 15 from
      the party / PC). COLOSSEUM+ uses the same dex page (PlusBoot active), not filmed this round.
Tests: `colosseum_fixcore2_test` 67 checks; xd_* green; colosseum suite: see the round's report.

## Fix-core 2 round 2 (2026-12-22) - the construction lot's GEAR, Pyrite's hideout door, the snag's balls, Rui in the + rooms

Kit: scratch `colosseum/fixcore3` (lean: shared_cache77 for the disc reads, then appdata78 = shared_cache78; papp/ = the
COLOSSEUM+ harness copied from fixplus2; NOTES_runs.txt). Tag `-- fixcore2`.

- [x] **B. The GEAR at the construction lot before it is stolen** (`models/SetHide114`, 3 anchored lines in
      ColosseumImport, 1 in field/FixCore1). The "construction site" is D4_out (THE TOWER ENTRANCE UNDER CONSTRUCTION, the
      world map's construction lot), not Pyrite. FROM THE SCRIPTS: D4_out fn 1 (every load) takes collision object 4 and
      model set 2 (object id 0x451001 = file 0x45 << 16 | 0x1000 | 1) away with natives 118 / 114, and shows both only
      when 2257 is set and 1031 is not; fn 8 (press A, plane 0) = "found the GEAR for the WINDMILL!", 1031, set + object
      away. CAUSE: set 2 (the gear, 2 joints, no AnimJoints) was merged into the static room mesh by the importer (only
      animated sets become props / ambient models) and native 114 only knew props / ambient sets: the gear lay there
      from the first visit and after it was picked up. FIX: at import a set a room's own script hides with 114 and that
      has no animation is tagged (HsdScene jointTag) and listed as `rec.sets114 = { { set, hide = { materials } } }`;
      in the field native 114 hides / shows those room materials (the parts models/Ambient already leaves out). Same
      rule on the disc: S2_building_1F_2 set 7 (hidden with object 29 once 2709 is set - fixed the same way), S1_out set
      1 (only shown: no change). Every other 114 targets a prop / ambient set or an event room. The rooms' material
      layout is unchanged (the 3 sets already had materials of their own). Cache 78 (STORY r78's import, 04:35) already
      carries `sets114` (D4_out, S1_out, S2_building_1F_2). PLAYED (real app, cache 78, d22m_s39 via the world map,
      SPEED 1 for the pictures; AID: flags 2257 / 1031): b1 (2257 clear) no gear; b2 (2257) the gear in the pile, A ->
      "found the GEAR for the WINDMILL!", gear gone, gone again after the map and back (`shots_app/sheet_b_gear.png`).
- [ ] **A. Pyrite's hideout door: NOT reproduced (no change).** Door row 15 (M2_out set 8, open flag 17 area 2, needs
      1034). The only opener on the disc: M2_out fn 24 - called by the loop fn 6 when 1028 + 1033 are set, Wes is in the
      bridge box (20.5..48.8, -343.8..-333.9) and 2504 is not: sets 1034, opens door 15 (native 96 state 0), walks Wes /
      Rui in, warps to M2_building_1F. PLAYED (real app, cache 78, SPEED 1; AIDs: flags, Wes put in the box): a1 first
      visit - shut, Wes stops at the door; a8 - the scene: the door opens, they walk in, M2_building_1F; back out - open
      (17 kept in the same area), walk in works; a6 (1034 + 17) / a7 (17 alone, a stale flag) - shown open, collision
      off, walk in works; the closed pose = the bind pose (`shots_app/sheet_door15_poses.png`); the roof door (row 16)
      has its plane at y 83-112 (not reachable from the street). In every state tried the look matches the walk.
      Not tried: the COLOSSEUM+ buildings beside it (overlays M2_out_e2 / e2c5 "cells" with locked doors, hm/HmDoor).
- [x] **C. The extra static ball: re-verified, no change needed.** fh harness, SPEED 1, real turn flow (AIDs: the party,
      the ball choice injected at a Shadow foe, the result forced through Battle19.catch): single (battle 27) 0 / 1 / 2 /
      3 shakes with POKe / GREAT / ULTRA balls, caught with ULTRA, an unforced MASTER BALL catch, double (battle 110)
      GREAT 2 shakes and MASTER caught: one ball on the field in every frame (`shots/sheet_c_matrix.png`,
      `sheet_c_s0.png`); the live sequences logged every frame (LAND / SHAKE / MISS never live together).
- [x] **Rui in the COLOSSEUM+ rooms** (coordinator add, user: "Rui sometimes won't follow in the newly created maps";
      `field/RuiFollow2`, 1 anchored line at the end of field/FieldCutscene). CAUSES: (1) FieldScripts.update returned at
      once in a room with no script - every + room - so FieldCutscene.update (her follow, her own clip) never ran there;
      and her follow step is tied to the room loop's native 31 (story60), which a + room never polls; (2) Partner44 /
      Place70 / Turn53 (the code-accurate follow, the catch-up after 100 units / 5 s, the arrival spot) were installed only
      with a disc room's natives - a run started or continued in a + room used round 7's follow; (3) road segments put
      Wes at the segment start after the load: she arrived 950-1190 units away. FIX: the follower steps every frame in a
      room with no script (scene lock, native 126, scene walks / clips, DoorHold66 respected; disc rooms unchanged), the
      cut updates in no-script rooms, the three modules install with the first FieldCutscene, a + room's arrival spot she
      cannot stand on -> Partner44.placeNear, and for 1.5 s after a + room load Wes > 100 away -> she is put near him.
      BOT (papp/parts_rui.lua: warp in, Wes walks 24-68 units in a clear direction, 2.5 s, Rui's gap / moves / gate):
      before 0 of 41 + rooms followed (towns, interiors, caves, legend / quest rooms, roads); after 19 of 19 (agate
      cottage, annex lab, bw yard, cinder lodge, driftwood town, hollowmere, roads r1 / r5, gym2 yard, lq01 trail, lq09
      mesa, lq14 moon, e13 deck, i6 yard, saltwind cove, ice cave 1 ...); roads: arrival gap 1189 -> 11, she rides in the
      sidecar. SPEED 1 films `pshots/sheet_rui_before_after.png`. Rooms the bot could not reach (a wild battle held the
      warp): p1_yard, phenac_canal, r2_grotto, desert_ruin.
Tests: `colosseum_fixcore2_test` 87 checks (SetHide114 + RuiFollow2, invented data); follow1-5, round44 / 53 / 60 / 66 /
70, fixcore1 green; colosseum suite 310 tests, all green (run 2026-12-22, after the last change).

## UI+FX round 1 (2026-12-22) - the talk box / YES / NO / battle line / command windows as start.dol draws them; status + stat pictures

- [x] **Field talk box = window 0x40's shade** (user: "the text box in colosseum ... not sure if it has rom parity"; it
      had none): the port drew a framed teal window with the text inset 30 px, rows 27 apart and centred, a 1 px
      shadow, a yellow arrow bobbing in the corner. Now (field/UiFx1Msg, FORMATS "The field message box ..."): the
      game's black 50 % rounded shade with its 15 px soft edge, font 0 at (53, 299), rows 33 apart from the top, no
      shadow, spaces of 11 (all game-font text: GameUi), the cyan arrow (sprite 185) after the last character,
      bobbing 4 px every 50 frames, only when another page follows. Dolphin side by side: best shift (0, 0), shade
      within 1 grey level (scratch uifx1 sheets/msg_c14_p1.png, msg_c14_p2.png, msg_nurse.png, app_field_msg.png).
- [x] **YES / NO = window 0x12** at the left (50, 200) with its own frame / box / pointer (texture 0x0622) - the port
      showed a reconstructed box over the message's right end (sheets/yesno_zoom.png, yesno_app_zoom.png).
- [x] **Battle line**: the same shade hugging the text at the element's bottom, font 0 (was the framed box + font 1
      + shadow) - sheets/battle_msg.png (Dolphin "WES threw a SNAG BALL!" vs port: 0 px off).
- [x] **Command / move windows**: the tab shows the POKeMON's name (was "What will X do?"), labels white with the red
      chevron cursor (was a gold label), move names in font 3 (sheets/cmd_zoom2.png, moves_zoom3.png).
- [x] **Status / stat pictures** (battle/fx/StatusFx1): sleep, poison, bad poison, burn, freeze, paralysis, confusion,
      love, curse, nightmare, leech seed before their lines (the battle waits for them, MoveFx1's fx1seq wait); the
      stat colour pictures on every stage change. Camera on the battler: RECONSTRUCTED (Held50's idle shot).
      Harness SPEED 1: sheets/status_fx_port.png / status_fx_port2.png (poison cloud, confusion stars, accuracy-down).
- [ ] Left: the cursor's second chevron (Dolphin shows ">>"), the PP field's "22/ 25" spacing, the 3-line stat line
      (the template has two \1\0 breaks - not checked in Dolphin), the sleep picture not visible on BARBOACH (its
      particles' joint), the battle camera during the command (a close-up of Wes in the harness; Dolphin: wide).
- XD: the shade / YES / NO / command changes do not reach XD (its field draws its own box on the instance, its battle
  HUD runs without the Colosseum window table); GameUi's space rule and StatusFx1 are gated off for XD
  (field.xd7ui / self.xdBattle; StatusFx1.XD = true to try XD's own wzx_*_status rows).
Tests: `tests/colosseum_uifx1_test.lua` (43 checks).

## UI+FX round 2 (2026-12-22) - leftovers, summary / bag / battle HUD vs Dolphin, snag HUD, status camera

- [x] Cursor ">>" (the cursor chain 54 -> 55), PP "22/ 25", the party-ball rows (0xF1 / 0xF3) above the HP boxes,
      HP-box name / level / HP in font 3 (sheets cmd_r2.png, hp_r2.png).
- [x] Status pictures' camera = the sequence-start shot (0x801D30BC), not Held50's idle shot (status_cam_r2.png).
- [x] Summary: "/SPECIES", MOVES view mode (no row, empty effect boxes, A INFO -> info mode), "A INFO" only on MOVES,
      move rows in font 3 with padded PP (summary_r2b.png); bag description line breaks + 24 px rows (bag_r2.png).
- [x] Snag throw: only the target's HP box while the ball sequence plays (snag_boxes_r2.png; the throw itself
      matches Dolphin's beats: close-up with the ball, throw, glow, ball - snag_r2.png).
- Checked, at parity: START menu, sleep picture (no particles on disc: a motion + sound), the 4-line page fits the box
  (code rule; no Dolphin frame), command window tab.
- [ ] Left: summary page colours (MOVES green / RIBBONS yellow panels), the "A" icon on INFO / RIBBONS, "PP:" on every
      move row, the NEW badge, the nature / memo line ("WES's old friend."), the Poke Ball mark by the picture,
      HP "88 /  90" spacing, bag pocket tints and the scroll arrows with one row, the stat line's 3 rows (no Dolphin
      frame), P*DA (Dolphin shows its list; the port's gadget opening was shot mid-animation), PC / mart / options /
      save / level-up / EXP / KO + switch prompts / trainer intro, weather / Shadow aura / Hyper / faint / send-out /
      damaging moves vs Dolphin (not filmed this round).
Tests: `colosseum_uifx1_test` 51 checks.

## UI+FX round 3 (2026-12-22) - summary page colours / MOVES layout, bag pocket colour, party panels + action menu

- [x] Summary: per-page panel colours from 0x80096C48 (INFO blue, MOVES green, RIBBONS yellow), the LEARNED MOVES tab
      with the moves in rows 2..5, "PP:" on every row, no NEW badge / APPEAL-JAM picture in the view mode
      (scratch uifx1 sheets/summary_r3.png, r3_menus_cmp.png, r3_party_moves.png).
- [x] Bag: the frame takes the current pocket's colour (0x8001793C).
- [x] Party: "Do what with X?" under the action window, the action rows white with the chevron cursor chain, panel
      name / level / HP in font 3 with "%d/%3d".
- Dolphin batch (one movie per area: dol/mov2/r3menus.txt = party, action, summary x3 pages, second member, bag
  pockets; r3battle.txt = from c66, A held: snag, "Gotcha!", the after-battle scene): sheets/dol_r3menus.png,
  dol_r3battle.png. Finding (not changed): outside the command phase the game shows ONLY the HP boxes of the
  battlers the current action involves (snag target; SPINARAK alone on its turn); the port shows them all.
- [ ] Left: summary inner panel fill (black in the game, navy in the port), the ball mark, the A icon on RIBBONS, the
      nature/memo line; party empty slots, the "Exit" button, the START menu staying under the party page; bag
      scroll arrows; PC, mart, options, save, level-up + stat window, EXP fill, KO / switch prompts, trainer intro,
      P*DA (the batch movie's P*DA step did not open it); weather / Shadow aura / Hyper / faint / send-out / damaging
      moves vs Dolphin (the battle batch ended the battle too fast: the snag caught MAKUHITA, SPINARAK fell).
Tests: `colosseum_uifx1_test` 58 checks.

## UI+FX round 4 (2026-12-22) - HP boxes per action, battle line arrows, summary memo / ball / labels, party Exit + empty slots

- [x] Battle HUD: outside the command phase only the boxes of the POKeMON in the current action (sheets r4_focus.png vs
      Dolphin dol_r4battle.png - critical hit / EXP / move frames); the EXP / level-up lines carry the arrow.
- [x] Summary INFO: black panels (was navy), the caught-in ball mark, ESPEON / UMBREON's "<nature> nature." + "WES's old
      friend.", orange labels, white ability name, HP "71/ 71", "OT/WES", "ID No.58336" (sheets r4_summary.png).
- [x] Party page: the game's Exit button and the four empty slot panels (r4_party.png).
- Dolphin: one battle movie without held A from c66 (dol/mov2/r4battle.txt): command, Makuhita's critical hit, EXP, the
  move windows, CONFUSION's start, the battle's end - sheets/dol_r4battle.png.
- [ ] Left: the HP-box focus is reconstructed (no code); PC, mart, options, save screen, level-up box + stat window,
      trainer intro + nameplates, P*DA, weather / Shadow aura / Hyper Mode / send-out side by side (not filmed); START
      under the party page (harness timing unclear), bag scroll arrows, summary page dots + A icon, name box font.
Tests: `colosseum_uifx1_test` 64 checks.

## UI+FX round 5 (2026-12-22) - HP-box code search, the critical-hit box, the save page, Dolphin gym battle / P*DA / PC

- [ ] HP boxes per action, code: searched again - the box group open / close 0x80011288 / 0x8001120C are called only
      from the command / target input (0x80264ADC, 0x8026503C, 0x80264DC8 -> 0x800117BC, 0x80263xxx -> 0x800119A8 /
      0x80011A1C = windows 0x4B / 0xF6 / 0xFB, the command menus), the end-of-battle close 0x801EF2D4 (list 0x80279B70),
      the HP window callback 0x800129A8 (no visibility test); the 0x45..0x4A id tables in .data (0x80269458, 0x8027167E
      ...) have no code references. No per-battler caller found: the rule stays the Dolphin-derived one.
- [x] The rule refined (Dolphin gym battle, sheets dol_m5gym.png: "ESPEON used CONFUSION!" = ESPEON's box, "SUNKERN
      fainted!" = SUNKERN's, a send-out = the sent POKeMON's): a motion names only its own battler, so the hit and the
      "A critical hit!" after it show the target's box alone (was attacker + target).
- [x] Save page (PcSave58 / FieldShop17, Dolphin K08 sheets/save_r5.png): title "Save" (7005), no PC buttons / PC
      model under the summary, orange labels, play time "00:40".
- Dolphin (batched movies, peeks every 1.2-1.5 s): m5gym (from dolphin2 c115: Phenac gym battles - trainer lines,
      send-outs with their lightning, faint, CONFUSION, the trainer's after-line, the next trainer's elevator entry),
      m5pda (P*DA, Strategy Memo), m5pc (POKeMON Storage, the PC). Port: sheets/port_intro.png (battle opening: line,
      ball, lightning, HP boxes at OUT - matches the game's beats), pda_r5.png (P*DA main page at parity).
- Weather / Shadow aura / Hyper Mode: not filmed (no cheap state); in the port they play the disc's own sequences
      (Weather1: wzx_amagoi_all / hare / sunaarashi / arare; Battle19 / ShadowAura3: wzx_dark_pokemon*; Hyper45 /
      HyperHud3 / fx Hyper3) - compared in code only.
- [ ] Left: the save page's Wes model on the left and its framed "Your progress has been saved!" box; the mart; options;
      level-up box + stat window (no level-up reached in the movie); KO + switch prompt (the gym battle's foes fainted
      without a switch prompt); the Strategy Memo page (locked in the harness save).

## UI+FX round 6 (2026-12-22) - level-up stat window, the trainer's challenge line, saved message, mart line, options
- [x] Level-up stat window (Dolphin m6gym from dolphin2 c116, sheets/statwin_r6.png): after "X grew to Lv. N!" a shade
      window at (102,328) 357 wide, two rows of three stats (MAX HP / ATTACK / DEFENSE, SP. ATK / SP. DEF / SPEED;
      fight 11205-11210) with "+N" each; it replaces the line for ~2 s or until A/B (UiFx1Msg.STATWIN, statwin19 event).
- [x] Trainer challenge line: the game says fight 30317 "<class> <name>\nwould like to battle!" ("COOLTRAINER LIQUI",
      "RICH BOY DUGO", "LADY GWIN" in the Dolphin gym movies); the class is box25 trainerClass[trainer] -> the class
      table's common-text name (as online ColoClassNames). The queue keeps id 30318 (PlusBattle's wild intro keys on
      it); BattleText.format swaps to 30317 when the event carries a class (UiFx1Msg.introLine). XD and unknown
      classes keep 30318.
- [x] Save page: after YES the framed "Your progress has been saved!" (15366) as in Dolphin K08 (sheets/save_r6.png).
- [x] Mart: the held line "NAME x N" (sheets/mart_r6.png).
- [x] Options (Dolphin o2 from boot, ref/o2_options.png vs the front agent's port shot, sheets/options_r6.png): rows,
      frames, speaker / pad pictures, help box at parity; the port's text is a little heavier and the row-bar
      background brighter (front agent's Options2; the Plus run's SHINY ODDS row is the port's own).
- [ ] Left: the save page's Wes model; the mart price column ("P 300" spacing) and BUY/SELL/QUIT framed flow; PC
      side-by-side; the KO + switch prompt (no switch prompt in the filmed gym battles).

## UI+FX round 7 (2026-12-22) - mart menu + clerk line + price column, PC icon wheel, save page Wes
- [x] Mart price column (Dolphin c9): the POKe-dollar sign in a column 69 px left of the price's right edge, the number
      right-aligned ("P   300"); a wide price pushes the sign left (FieldShop17.PRICE_SIGN_DX).
- [x] Mart BUY / SELL / QUIT (Dolphin c9_71, sheets/martmenu_r7.png): the rows of 0x62 in a grey notched frame (window
      0x11's pieces laid out on the measured rect 52,44 118 x 112, the framed windows' gradient + white lines inside),
      the red-arrow ball cursor (s2 188); the clerk's line under it in the framed window 0x10 - 15009 "Hello! Welcome
      to our POKeMON MART..." first, 15006 "May I help you with anything else?" after a BUY / SELL (sheets/m7.png).
- [x] PC main page (Dolphin m7pc from K08, sheets/dol_m7pc.png, pc_r7.png): no PC model - the four icons (windows
      0x20-0x23, sprites 159 / 161 / 160 / 162) on a wheel (centre 614,293, r 126: chosen left, next above, previous
      below, drawn over the bars), a quarter turn per choice; the other rows' text dim blue (70,143,180).
- [x] Save page (Dolphin m7sv from K08, ref/m7sv_save.png, sheets/save_r7.png): Wes's field model in its idle loop left
      of the summary (UiFx1Msg.drawSaveWes; the turn / lens by eye), the PURIFIED row hidden while 0 are purified.
- [ ] KO + switch prompt: not filmed (no state where our lead faints quickly; the A-mash gym battles never lost one).
      Code side: fight 30013 "Use next POKeMON?" is not loaded by an immediate in start.dol; the port opens the party
      page straight after the faint (FixCore1 (c)), which is what the disc's order implies - UNVERIFIED in Dolphin.

## Story round 90 (2026-12-23) - the Shadow reveal vs Dolphin, BATTLE NOW to the end

- [x] Shadow reveal (LEGENDS r32's `M.stopAura` checked against the real game: dolphin2 c56 -> c57 / c58, TRUDLY's MAKUHITA,
      frame dumps scratch colosseum/r90/dol90/frames r90a / r90b). The real game: send-out line, HUD hidden, Rui's look,
      then the smoke UNDER each line and gone at once when the line closes; the first battle runs two (0x7729, WES's
      motions 1 / 2, 0x772A); none in the command phase. From code (0x8022E6F0 -> 0x80208404 phases 0-4, accessor kind
      0x0D) the port now: tests the battle ROW (17) for the first battle, plays wzx_dark_pokemon_battle / _battle02 (kind 0 /
      3) under the line(s), STOP / WAIT + REMOVE at the line's close, queues a switch-in's reveal after its send-out
      line (`battle/ShadowReveal`, switches AURA90_OFF / ROW90_OFF / ORDER90_OFF). Battle lines of several boxes now page
      (`BattleText` 0x02 / 0x03 -> one msg event a box, Colosseum battles only; `Field21`'s format wrapper passes the flag).
      Port runs (fh, battle 17 at SPEED 1): rv90b before, rv90d after; sheets r90/sheets/sbs_r90_reveal_1.png / _2.png.
- [x] BATTLE NOW played to a finished battle (run bn90c: 5 turns, won, WIN / LOSE card, top menu). Fixed: no EXP in Battle
      Mode (0x802232F4 needs flag 0x24 = kind row +0x08, 0 for kind 12; `Battle19.expAllowed90`, Box25Import f24 from the
      next import). Sheet r90/sheets/sheet_bn90c_battle_now.png.
- [ ] Left: the reveal's camera shots 1-4; the smoke's particle look (fx); BATTLE NOW's win line "Player defeated FLEGAL!".
Tests: `colosseum_round90_test` (git add -f: tests/ is ignored).
## Story round 91 (2026-12-23) - reveal shots, the smoke's depth, the foe's class, the speaker name in play

- [x] Between battle 17's two reveal lines (code: 0x8022E8EC 0x80208750(mon, move 1, kind 1), 0x802085C4 start,
      0x80208554 wait, 0x802086E8 remove): the Shadow POKeMON plays move 1's attack sequence (its shot + the attack
      motion), then the camera takes WES for his motions 1 / 2 (`ShadowReveal` srmove / srwes, MOVE91_OFF). The aura's
      own shot is the sequence's procedural shot (wzx_dark_pokemon_battle02: flags 0x207A, no camera animation).
- [x] The smoke: its colours already matched Dolphin (purple pixels p10 / p50 / p90 within a few levels, r90 py/col91.py);
      Colosseum's particle banks have no empty texture groups (1609 groups, 0 empty: not XD's Xd37Tex gap). What
      differed is the depth: the battle sequences' particles were drawn over the finished picture. `fx/AuraDepth91`
      draws the reveal's sequences inside the 3D pass, per-quad depth-tested (Ptcl12's trick).
- [x] Code 0x25 = the foe trainer's class + name (Dolphin c55 / c57 send-out lines); `battle/FoeName91`. Battle Mode's
      win line "Player ..." takes the team name (RECONSTRUCTED: no Battle Mode Dolphin reference; the line has no code
      immediate, it comes from a table).
- [x] GAPS: the battle-win table's speaker name (0x59) played on cache 78 (r79 run w91a: DAKIM after battle 214).
- [ ] Left: the aura shot's framing; the smoke still covers more of the POKeMON than Dolphin's.
Tests: `colosseum_round91_test` (git add -f).
## Story round 92 (2026-12-23) - own kit appdata, the aura shot read, SNAG LIST and the HO-OH gift played

- [x] Kit: scratch r90/appdata = a full copy of shared_cache78 (13683 files) + r79's front-end files; the fh / feapp /
      story-driver harnesses (r90/app + drive35 + run92.ps1) now run there (r79/appdata80 no longer written).
- [x] The aura shot read in play (rv92a): wzx_dark_pokemon_battle02 (flags 0x207A, no camera animation) takes the
      procedural branch: mode 0, the shot kind drawn at random from flags 0x08 / 0x10 / 0x20 / 0x40 (held / dolly / truck
      / pan: 0x801D4DA0), distance 20..52.5, the foe's side (far), the box -6.2,-3.6,-3.4..10.2,15.7,5.5. Dolphin's
      shots vary the same way (r90a f860-f892 close, f972 wider): no deterministic framing to copy; not changed.
- [x] SNAG LIST played (s92a, keys, d77a_s20): 19 rows, scroll. Seen: a second highlight on row 1, long names touch
      the TRAINER column, the counts line over the title bar's marker.
- [x] HO-OH gift played from CONTINUE (ho92b, fixture r73fx_s00): 17594, 17595 (PC: party full), then the field.
- [ ] Left: the smoke still covers more of the POKeMON than Dolphin's (the generators' joint / spread not compared
      record by record); the SNAG LIST's layout nits above.## Story round 93 (2026-12-23) - Dolphin states past Pyrite, the step fallback, the SNAG LIST as Dolphin shows it

- [x] Dolphin states past Pyrite (scratch r90 dol90 `py/colram.py`, XD-OPENING's xdram.py re-read for GC6E01): flags by
      id through native 78 / 82's descriptors (0x80190528: 8-byte rows at [r13 - 0x7884], width b0 & 0x3F, segment
      (b0 >> 3) & 0x18 of [r13 - 0x7934], bit position u16 +4); the floor change as native 95 (0x80113828: record
      0x80408378 +0 floor left, +4 room, +8 = 1, +0xC entry) + 0x800FF58C's writes ([r13 - 0x5B44] = 3,
      [r13 - 0x7D08] = room). K13_gym_done_outside + d77a_s20's 328 flags + floor 36 -> M3_out (Agate) loads with Wes
      and Rui at entry 0 (w93a); also M2_building_1F, M2_cave_1F_1, D2_cloud_1 (w93b1 / w93cave / w93cloud).
      `py/wesmove.py` moves Wes (every copy of his position, 16 in MEM1).
- [x] The step fallback CHECKED and PORTED (`Floor72.FALLBACK`): Dolphin w93qD lifts Wes from y -5 to 41 walking +z at
      M3_out (-22.5, 133.5); the port (fh fb93_M3_on) ends at (-22.47, 41.00, 139.98), before refused at z 136. Held
      back: "no floor at all -> y 0".
- [x] SNAG LIST vs Dolphin (snag93b-d): the trainer column = class + name of the trainer that holds the Shadow id
      (lowest battle, species + level matching: EMOK's level-100 MAKUHITA row is skipped), the snagged ball (the purple
      ball in sprite 353's rectangle), font 4, yellow text, the cursor window 0x2E moved per row (the "second
      highlight" was that window left at row 1), the counts / state lines removed (r92's layout: M.LEGACY). A no
      longer leaves the list (the game opens a detail page there: not made, GAPS).
- [x] XD-STORY's `CmdlMesh.OPAQUE_ALPHA` (opaque parts' vertex alpha forced to 1) over vanilla Colosseum: 38 parts in
      14 rooms change (scratch r90 py/oalpha93b.lua), none with an alpha test, render modes 0x2012 / 0x2016 (alpha
      from the material) or 0x4012 (from the vertex, opaque); Phenac, Pyrite town, Realgam tower: no part. Filmed
      before / after (fh, OAOFF=1): no visible change in M2_cave_1F_1 / M2_building_1F / T1_ancient_colo; D2_cloud_1's
      sea plane under the walkway is now drawn (was a black void; Dolphin shows a light cloud layer there).
- [ ] Left: the SNAG LIST's detail page; the reveal smoke's generator attach / spread (FX); the move FX rows.
Tests: `colosseum_round93_test` (12 checks; git add -f).
## Story round 94 (2026-12-23) - the SNAG LIST in Dolphin's own state (checkpoint)

- [x] r93's port sheet used d77a_s20 (19 snagged) against Dolphin's K13 (2 rows): not the same state. Run s94a (x80/snag94:
      K13's Shadow flags read from the state - met ids 1, 2, snagged id 1 - harness aid) shows Dolphin's two rows,
      MAKUHITA with the ball, BAYLEEF without (met, not snagged); sheet scratch r90/sheets/sbs_s94_snaglist_k13.png.
- [x] When the list fits (10 rows): no X / Search on the title bar (`FieldPdaScreen` drawTop), no scroll arrows
      (windows 0x2B / 0x2C) and no scroll knob (0x2D) (`SnagList1`), as Dolphin snag93b.
- [ ] Left for the next round: the Snag List's detail page (Dolphin snag93d); GAPS rows past Pyrite with colram states
      (Agate, the cave, Realgam) at SPEED 1; D2_cloud_1's cloud layer under the walkway.

## Story round 95 (2026-12-23) - the Snag List's detail page; D2_cloud_1's cloud layer; rooms past Pyrite vs Dolphin

- [x] SNAG LIST detail page (`field/SnagDetail95`; SnagList1: A opens it, B goes back): windows 0x33 (frame) / 0x34
      (TRAINER / STATS labels + callback elements), the callbacks read from start.dol: 3480 the model only when the
      +0x16 flag (met in battle) is set (0x8003AFDC); 789 STATS = 14056 Not snagged yet (+0x16 clear) / 14055 Purified
      (+0x14) / 14054 Heart closed, and the ball beside the plate (sprite 0x161 snagged, 0x160 purified); 791 the trainer
      (state byte 0 -> 0x371F "?????", 0x8003B2D8); 793 the gender of the kept personality (0x8003B478); 794 the name;
      795 the message (0x8003AEF0) = 0x801EE544's pick with variable 0x31 = the place.
- [x] The message table (common_rel r13 - 0x78BC, 8-byte rows v / state / flag / msg; the Shadow row's +0x1E = its
      run): 0x801EE544 keeps the LAST row whose flag value equals v (flag 0 = always). Read off the disc at run time
      (scratch r90 py/sh95.lua, imp95.lua): 213 rows for 48 ids, 21 rumour rows (16744 CAIL believes ... SNAGEM
      HIDEOUT, 16801, 16803, ...). `Shadow22Import` writes `msgs` and `pur` (+0x14) from the next import (no cache bump
      this round; an older cache uses snag -> 6350, met -> 6351, else 6353).
- [x] The place: 0x801EE750 / 0x801EEF40 read the SAVE's 12-byte Shadow record by the row's +0x0A (= its own id):
      +8 the personality, +0xC the floor; the met routine 0x801EE958 (also: the +0x16 flag, the +0x0C flag the first
      time, the list order at +0x4A4) and the snag routine 0x801EEB34 store the current floor (value 0x4A). The floor
      -> 0x80115C48 / 0x80115840 = the floor table's +0x24 = floor21 `place`; none -> 6355 PHENAC CITY. Port:
      `st.snag95[id] = { room, g }` (FieldShop saves / loads it), recorded at battle start (+ the +0x16 flag) and at
      the snag. Played: fh sn95c (battle 17, M1_houseA_1F): 1358 / 1166 set, the record's room M1_houseA_1F -> 3508
      MAYOR'S HOUSE, the snag's record kept.
- [x] Filmed vs Dolphin in K13's state (x80/snag95: K13's flags + records as Dolphin shows them, harness aid):
      MAKUHITA (snag93d) and BAYLEEF (new Dolphin run snag95b: "Encountered in PHENAC CITY! But SNAG failed!", no ball)
      - run s95c, sheet scratch r90/sheets/sbs_s95_detail.png. The Shadow tint of the model (x0.8 / x0.6 / blue +) and
      the violet haze are measured / reconstructed.
- [x] D2_cloud_1: no change. The low-alpha vertices are material 7 (the room's main geometry, 0x2012 = ALPHA_MAT, PE
      type 0, not XLU): the GX ignores their alpha, so XD's OPAQUE_ALPHA is right; the same view as Dolphin w93cloud
      (fh cl95, camera yaw turned) shows the light cloud below the walkway with it, a black void without (sheet
      sbs_cl95_cloud.png). Nothing changed in the shared CmdlMesh (XD's D7_out unaffected).
- [x] Rooms past Pyrite vs Dolphin at the same spots (SPEED 1, real app where a checkpoint exists; new Dolphin state
      w95t1f = colram warp 114): sheet sbs_r95_gaps_rooms.png - the cave, tower 1F and 2F match; Agate's camera is
      nearer / lower and its stream's look differs (GAPS).
- [ ] Left: Agate's field camera and stream vs Dolphin; D2_cloud_1's harness camera and the missing red Cipher mark on
      its turntable (materials 9 / 10); the Snag List's order (met order, save +0x4A4); the detail page's sound and
      open animation; a list entry for a met-only Shadow whose +0x16 is clear (the portrait is then empty, as the code).
Tests: `colosseum_round95_test` (32 checks; git add -f).

## Story round 96 (2026-12-23) - the Snag List's order and page change, the portrait haze

- [x] After B the cursor stays on the row opened: Dolphin snag96a (K13: START, P*DA, Snag List, down, A on BAYLEEF, B,
      frame dump) and the port (s96b) both keep BAYLEEF chosen; the game never resets the choice (0x8003C7C0 +0). The
      r95 sheet's port "row 1" was its harness opening MAKUHITA (row 1). Nothing to change; checked.
- [x] The list's order = the order met (0x8003CF38: key 0x801EE0BC = save section 0xF +0x4A4 + id x 0x18, signed,
      shell-sorted ascending; 0x801EE958 / 0x801EE67C give it at the first meeting from the section's +0 counter).
      Dolphin K13's MEM1: counter 2, MAKUHITA 0, BAYLEEF 1. Port: `st.snag95[id].order` (SnagDetail95.remember, met call),
      `SnagList1.rows(..., order)` / `orderOf`; no order (old saves) = -1, then by id.
- [x] The page change (0x8003C7C0 states 2 / 4): A = sound row 0x24 (0x80166AB8), the list fades out, the page in; B =
      0x25, the page out, the list in; 0.25 s each (+0x44 steps toward +0x48 by 0x24(r31) / 0.25). Port: `SnagList1`
      fadeStart / fadeAt / draw (WinAnim7.withAlpha over the page; the title bar stays). Played s96b: 0x24 / 0x25 heard
      (fx 0x35a / 0x35b), the fades in the shots.
- [x] The portrait haze (RECONSTRUCTED, the game's effect not decoded): 64 dim violet puffs rising round the body,
      building up over 0.6 s, a few sparkles; Dolphin f441 cover 17 % p50 (18, 6, 27) p90 (36, 19, 39) vs port 14 %,
      (22, 9, 27), (31, 15, 41) (r95: 10 %, a bright core p90 (70, 27, 106)). r95's look kept as `aura95`.
- [x] Read, not fixed: D2_cloud_1 materials 9 / 10 are a far vertical sign quad (x ~1400), not the turntable's red mark
      (a flat (255, 0, 0) layer of the turntable's own material, not found); Agate's stream materials 4-6 scroll (.cman);
      texel alpha off for XLU ALPHAMAP-NONE parts tried (no visible change, reverted). GAPS rows updated.
- [ ] Left: the key block while fading; Dolphin keeps the page frame / portrait up while its text fades; Agate's
      camera and stream; D2_cloud_1's mark and camera; GAPS rows after Realgam.
Tests: `colosseum_round96_test` (20 checks; git add -f). Sheet: scratch r90/sheets/sbs_s96_detail_fade.png.

## Story round 97 (2026-12-23) - the Snag List's fades as Dolphin (checkpoint)

- [x] No keys while the page fades (0x8003C7C0 states 2 / 4 only step the fade): `SnagList1.key` returns at once while
      `s.fx` runs. The fade is made only with a picture (headless tests: none).
- [x] The text fades over the whole 0.25 s, the frame windows + portrait stay up for its first half (Dolphin snag96a
      f482-f490): `SnagList1.fadeSplit` (frames min(1, 2m), text m overall); the portrait draws at alpha 1 inside its frame.
      Played s97a (sheet scratch r90/sheets/sbs_s97_detail_fade.png; the app's long frames shift the shot timing).
- [ ] Left (next STORY round, coordinator r97 list): Agate's stream layer blend + field camera (ask XD-STORY
      a11a030459976f7d0 about the room-file camera rows); D2_cloud_1's red mark (a layer of the turntable's material)
      + camera; GAPS rows after Realgam.
Tests: `colosseum_round96_test` (23 checks with r97's; git add -f).

## Story round 98 (2026-12-23) - boot order: the first room's layers / TEV; Snag List close as Dolphin
<!-- r98 -->

- [x] The Snag List detail page (Dolphin snag96a frame by frame): its frames + portrait stay FULLY up while the text
      fades and vanish at once (f482-f490); on open the frames come at once and the portrait box stays black ~3 frames;
      the list fades as one. `SnagList1.fadeSplit(m, list)`, `SnagList1.PORTRAIT_IN`, `SnagDetail95` (s.noPortrait).
      Sheet scratch r90/sheets/sbs_s98_detail_fade.png.
- [x] ROOT CAUSE of Agate's stream (and every room a CONTINUE starts in): `ColosseumRuntime.boot` ran `mod.newGame`
      (which loads the first room) BEFORE `Gfx.install` -> `Gfx.installGlobal`, so the CmdlMesh.fromBytes wrappers
      (GfxTev, GfxLayers, GfxMaterial) missed it: no extra TObj layers / TEV until the next room change
      (GfxLayers.stats.models 0). Now `Gfx.installGlobal()` runs before newGame. M3_out's stream: the additive caustic
      mats 8/12/17/18/19 get their MODULATE mask layers back -> fine sparkles on blue as Dolphin w93a. Sheets
      scratch r90/sheets/sbs_r98_m3_layers.png, sbs_r98_m3_water_crop.png.
- [ ] Left: the Colosseum field camera (too near / low in M3_out, D2_cloud_1): no room-row table found yet (XD's 0x34-byte
      rows, XD-STORY's decode in scratch r90 NOTES); the camera module 0x80175800..0x80178800 reads no room table that
      was found. D2_cloud_1's red Cipher mark: not in the room's layers (mats 1/3/4/5 = clouds / panels), not red vertex
      colours near the turntable, not in the two anim props (atlas / panel) - likely a set / script model the port does
      not load. GAPS rows after Realgam.
Tests: `colosseum_round98_test` (13 checks; new file: git add -f), `colosseum_round96_test` (one r98 check changed).

## Story round 99 (2026-12-23) - the field camera from the room's camera rows; rooms re-filmed with layers; Snag List close
<!-- r99 -->

- [x] THE COLOSSEUM FIELD CAMERA (FORMATS "Story r99"): the room REL's 0x18-byte "markers" (cache `field.marks`) are its
      camera rows { x, y, z, A, B, C }. Found from the 0.001 constant's users: 0x80117514 (inverse-square blend, the
      getters 0x801174C4 / 0x801174EC r98 saw are its count / flag), called each floor frame by 0x801171C8 (0.25 old +
      0.75 new) and by native 179. The camera struct [r13 - 0x7BE0] read in five Dolphin states (scratch r90
      tmp/cam99b.py): eye = Wes + (A sin C, B, A cos C), look = Wes + (0, 14, 0), fov 30. Natives 127 (B, A, C: the room's
      own camera; 55 room scripts call it, e.g. caves 85 / 100 / 0, houses 65 / 80 / 0) and 147 / 148 / 149 / 150
      (B / A / C / fov, no room script uses them). Port: `field/Cam99` (one line each in Field.update and
      FieldScripts:natives); the player's own turns / zoom stay an offset; COLOSSEUM+ / XD rooms untouched; the cache's
      marks run all 0x18 tables together, so Cam99 takes the leading run of camera rows (TV tables' zeros dropped).
- [x] Checked against Dolphin's RAM: M3_out A 134.391 B 40.583 (w93a 134.391 / 40.582), D2_cloud_1 A 113.65 B 77.07
      C -0.776 (w93cloud the same), M2_cave_1F_1 native 127 (85, 100, 0) = w93cave's camera, M1_out 14 rows = K13's 14.
- [x] Re-filmed with layers on (r98's boot-order fix): Agate M3_out (real app g99m3on / g99m3off from t83b_s18) - the view
      now matches w93a (bridge, cliffs, the lawn's villager); D2_cloud_1 and the Pyrite cave (fh GFX=1, c99_*); Realgam
      1F / 2F (g99t1on / g99t2on): match, unchanged by Cam99 (no rows, no 127: Dolphin's values there are left in the
      floor records by an earlier scene camera - not ported). Sheets scratch r90/sheets/sbs_r99_cam_app_rooms.png,
      sbs_r99_cam_cave_cloud.png (DOLPHIN | before | after).
- [x] Snag List close as Dolphin snag96a: text out 8 frames, 2 frames empty, the list in over 10 (30 a second,
      `SnagList1.CLOSE99`); the open unchanged.
- [ ] Left: D2_cloud_1's red Cipher mark (with layers on still missing; next: a projected / texgen TObj or a script
      effect); the scene camera's hand-back into the floor record (Realgam 1F fov 45); the Deep Colosseum row stays
      BLOCKED (the user's card save).
Tests: `colosseum_round99_test` (new file: git add -f), `colosseum_round96_test` (one r99 check changed).

## Story round 100 (2026-12-23) - the floor's first camera from the room DAT; the camera audit; vanilla status
<!-- r100 -->

- [x] The camera a room WITHOUT camera rows or native 127 shows (Realgam 1F / 2F, the domes, labs, ...) is the ROOM
      MODEL DAT's own scene_data camera: the floor load 0x801134E4 -> 0x80179404 -> 0x80179748 (B = eye - interest y,
      A = its z, C = atan2(x, z), the CObj fov; clamps; the floor record's state 0 -> 1). Not a scene camera's hand-back
      (r99's guess) - the values are in the disc's room DATs (D4_tower_1F_1 67.06 / 55.57 fov 45 = Dolphin w95t1f's RAM,
      D4_tower_2F 98.85 / 81.90 = w93t2f). Port: `Cam99.fromCObj` / `importRoom` (ColosseumImport:_model -> rec.cam100,
      **the next import**), Cam99.step uses it under the rows and 127, and its fov for the floor. Until an import the
      cache has no rec.cam100: filmed with a scratch harness aid that puts the disc-read values on the record
      (x80/cam100.lua, fh AID100). Not ported: a floor revisited keeps its record's last camera (+0x18..).
- [x] Audit of every room archive from the disc (166 incl. battle fields, scratch r90 tmp/cam100_audit.txt): 25 field
      rooms have camera rows, 55 room scripts call 127, the rest use their DAT camera (FORMATS "Story r99" r100 lines).
      Checked against Dolphin RAM in 8 rooms: M3_out, D2_cloud_1, M2_cave_1F_1, M2_building_1F, M2_out (K15: the blend
      131.062 / 18.825 exact), M1_out (14 rows), D4_tower_1F_1, D4_tower_2F.
- [ ] D2_cloud_1's red mark: the room DAT's only red-diffuse materials (MObjs 42-45: diffuse 255,0,0 alpha 128, render
      mode 0x60002011 = XLU + no z update, texture modulated) sit at the FAR turntable (x ~1400, y 153..191, z -974..-964:
      scratch r90 py/tobj100.lua / red100.lua); no TObj on the room has a projected coord (all coord 0). The mark Dolphin
      shows on the near turntable is therefore not room geometry: a script / particle effect (next: the room script's
      effect natives at load, wzx / ptcl banks of D2_cloud_1).
- VANILLA COLOSSEUM OVERALL (GAPS): PLAYED from boot to the post-game Mt. Battle, Realgam rematches and HO-OH. Not
      PLAYED: the Deep Colosseum chain (BLOCKED: flag 2683 has no setter, waits on the user's card save); RECON by design
      (no hardware): the e-Reader counters (unreachable in the USA game), the GBA trade desk, the console link battle;
      RECON / partly read: move FX + battle camera streams (fx workstream), multi-turn move scripts (rules, not traced byte
      by byte), the Shadow reveal's camera shots 1-4 and smoke spread; PORTED, not filmed: NEXT GEN on a phone GPU, the
      native-114 set hides (in cache 78), the button remap (a port extra). Open details: the D2_cloud_1 red mark, a
      revisited floor's remembered camera, BATTLE NOW's win line ("Player defeated FLEGAL!" - no Dolphin reference), the
      Realgam lift turn-back (unverified vs Dolphin), and cache 79 for rec.cam100 / Shadow22's msgs.
Tests: `colosseum_round100_test` (new file: git add -f).
