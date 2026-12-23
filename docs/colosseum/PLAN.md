# Pokemon Colosseum: the plan

Goal of the series: Pokemon Colosseum (GameCube, USA) **ported, not
emulated** - running natively in this launcher from the player's own disc,
fully moddable, fast enough for mid-range Android, with an editor that can
make new maps, place the game's own models and user-added models, and shape
terrain.

This file is the roadmap. `FORMATS.md` is what is known about the disc.
Progress per round goes in `PROGRESS.md` (started in round 2).

## Where round 1 left it

Built (all in `src/colosseum/`, no game data in the repo):

| Piece | File | State |
|---|---|---|
| disc containers (ISO, CISO) | `DiscImage.lua` | done, reads in place |
| header + FST | `GcDisc.lua` | done |
| identity: FST hash, Redump SHA-1 with junk regeneration | `DiscIdentity.lua`, `GcJunk.lua`, `Sha1Stream.lua` | done; full-disc hash in ~48 s (LuaJIT desktop) |
| .fsys archives | `Fsys.lua` | done |
| LZSS (FFI + pure Lua) | `Lzss.lua` | done, ~150-180 MB/s FFI, ~60 MB/s pure (JIT on) |
| HAL DAT container | `HalDat.lua` | done |
| scene graph -> meshes (bind pose, envelopes) | `HsdScene.lua` | done for static display; no animation |
| GX textures (all formats + palettes) | `GxTexture.lua` | done |
| LÖVE mesh + shader (proof of concept) | `render/ModelMesh.lua` | PoC only |
| module descriptor | `init.lua` | detect/open; extract refuses |
| registry | `GameVersion.colosseum` (`engine = "colosseum"`, `console = "gc"`, `importable = false`, label WIP, not in `ORDER`) + `RomRevisions` | recognised, not offered (round 2: importable, PRE-ALPHA, in `ORDER`) |

Proof: a Pokemon model and two rooms (an interior and the big outdoor area)
decoded from the disc at run time and drawn with textures; every one of the
disc's 1,805 scene models decodes without an error.

## Where round 2 left it (2026-12-10)

Phase 1's core is done; `PROGRESS.md` has the details and the numbers.

| Piece | File | State |
|---|---|---|
| importer (worker thread) | `ColosseumImport.lua` | all 1,805 scene models + 5,168 textures; 34 s in the launcher, 37 s harness (desktop); 104 s JIT-off phone mode on a desktop CPU |
| identity | `ColosseumLauncher.identify` + `fsysMd5` | header + FST SHA-1 before writing (instant), content MD5 of the 367 MB read (~1 s); Redump SHA-1 stays an optional verify |
| cache format | `CmdlFormat.lua`, `TexCodec.lua` | cacheVersion 1: `.cmdl` GPU-layout buffers (lz4), DXT1 DDS + mips / RGBA8 + half variant, Lua index + done stamp; 157.7 MiB, 6,869 files (133 MiB phone mode) |
| cache access | `ColosseumCache.lua`, `render/TexCache.lua`, `render/CmdlMesh.lua` | lazy per model; DXT1 straight to the GPU or decoded to RGBA where the GPU lacks it; full/half quality |
| launcher | `ColosseumLauncher.lua` + hooks in `RomImporter`, `LauncherSidebar`, `main.lua` | GameCube console, PRE-ALPHA card, disc drop / picker (.iso/.gcm/.ciso) / `imports/` scan, marker + readiness |
| runtime | `ColosseumRuntime.lua`, `ui/Viewer.lua` | room / Pokemon / model viewer from the cache, orbit camera, keyboard/pad/mouse/touch, perf HUD, back to launcher |
| renderer | `render/CmdlMesh.lua` | one mesh per model, one draw per material; opaque alpha-test, translucent blended without depth writes |

**Phase 1 decisions taken in round 2**

* The cache keeps **one file per distinct model** (852 of the 1,805 model
  entries are byte-identical copies in other archives) named by content
  hash, plus a Lua **index** for lazy loading. Per-room merging of props is
  left to the field (phase 3), where it is known which objects a room places.
* **Textures: DXT1 everywhere the disc has CMPR** (a lossless shuffle, 0.5
  byte/pixel); a DXT1 mip chain is encoded at import on desktop. On phones
  the import skips the mip encode (`options.mips = false`, 2x faster) and
  `TexCache` decodes DXT1 to RGBA at load where the GPU has no S3TC (most
  Android GPUs) and lets the GPU build mips. The "half" quality is DDS mip 1
  (no extra file) or the `.lo` half-size RGBA. ETC2 transcoding was not
  needed for memory: half quality keeps the biggest room at 1.7 MiB.
* **Positions stay float** (28-byte vertices): the biggest room is 1.3 MiB of
  mesh; 16-bit positions would save ~0.3 MiB per room - not worth a second
  vertex format yet.
* Skinning is **baked to the bind pose** in this cache version; joints and
  weights come with the animation work (cacheVersion 2).

## Where round 3 left it (2026-12-10)

Phase 2 is under way; `PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| skeleton + skin in the cache | `HsdScene.lua` (skin mode), `CmdlFormat.lua` v2 | cacheVersion 2: joints, inverse binds, palette, 4 weights/vertex, bind-space vertices |
| animation | `HsdAnim.lua`, `CanmFormat.lua`, `Skeleton.lua` | every clip on the disc decodes; `.canm` per model; pose ~0.1 ms for a 105-joint Pokemon |
| skinning | `render/CmdlSkin.lua` | GPU palette (buckets to 96 joints) with a GL-limit probe; CPU fallback |
| materials | `HsdScene.lua`, `render/CmdlMesh.lua` | + reflection maps, texture matrix on, translucent sort, model lights |
| collision | `CcdCollision.lua`, `render/CollisionOverlay.lua` | structure decoded and cached; viewer overlay; attributes not interpreted |
| viewer | `ui/Viewer.lua` | TRAINERS list, anim bar, COLL, keys P , . K C V L |

**Phase 2 decisions taken in round 3**

* **Bind space, not rest pose.** Skinned vertices are stored where the
  inverse binds expect them and the palette is world * inverseBind - the
  game's formula. The JObj rest pose is only the "no clip" pose.
* **Key streams stay compact.** `.canm` keeps the disc's own FObj encoding
  (u8/s16 values, varint waits) and decodes one clip when it is picked;
  decoded tables for every clip would be several times larger.
* **GPU first, CPU as the fallback**, chosen per model by palette size
  against the GPU's vertex uniform budget. The next step for GLES2 devices
  with 128 vectors is splitting a model's draws into palette chunks (each
  draw a subset of joints) rather than skinning on the CPU.
* Rooms stay static (no skeleton in the cache); their animated props
  (fans, doors: 777 room clips) wait for the field, where the REL says
  which objects a room places.

## Where round 4 left it (2026-12-11)

Phase 3 has started: Play opens the FIELD; `PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| field mode | `field/FieldApp.lua`, `field/Field.lua` | Play opens the field (Phenac City); the viewer one button away (VIEWER / V), the viewer's WALK (J) opens its room; keyboard, gamepad, touch (virtual stick) |
| walking | `field/FieldCollision.lua` | floors (the .ccd grids), step 5, slope limit, walls pushed out (sphere stack), NPC cylinders, trigger planes reported |
| characters | `field/FieldActor.lua`, `CharTable.lua`, `SkeletonIK.lua` | Wes = character table row 1; idle / walk / run from the table's slots; speeds from the clips' feet; two-bone leg IK |
| room contents | `RoomRel.lua` | REL entry points, character rows (model id -> table -> model), 6-float markers; cached in the index (cacheVersion 3) |
| camera | `field/Field.lua`, `field/CameraOcclusion.lua` | follow camera at a fixed bearing, pulled in front of walls (render triangles, GX cull respected) |
| renderer | `HsdScene.lua`, `CmdlFormat.lua`, `render/CmdlMesh.lua` | per-PObj GX cull modes (materials split by them) |

**Phase 3 decisions taken in round 4**

* **Play opens the field**, not the viewer: the viewer stays as the asset
  browser (VIEWER), and walks any of its rooms (WALK). Start room: Phenac
  City at its 5th entry point (open, many NPCs, stairs to climb).
* **Field data in the index** (rec.field per room, index.characters):
  small (a few KB), read with the index; no extra files.
* **Room cameras**: the type-0x18 DATs are event cameras; the field camera
  is code in the game. A follow camera at a fixed bearing (south of the
  player, ~49 degrees down) stands in, with a wall check against the room's
  render triangles. The game's per-area camera rules wait for the script /
  DOL work.
* **NPC rows sharing a spot**: the first is shown (the others are other
  story states the script chooses); placeholders at the origin are hidden.
* **IK in Lua on the CPU** (SkeletonIK, after forward kinematics): cheap
  (27 skeletons with two leg chains each: pose 0.7 ms JIT on, 1.6 ms JIT
  off for the busiest room).

## Where round 5 left it (2026-12-11)

Doors work and NPCs talk; `PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| scripts | `ScriptCode.lua` | header, opcode lengths (all scripts decode), native calls by a stack walk; native 54 = message |
| text | `MsgTable.lua` | message tables -> UTF-8 + control codes, cached per room; boxes / lines for display |
| room links | `RoomLinks.lua`, `FieldImport.lua` | common_rel's interaction table; room ids matched to archives (93); warps, messages, doors, lifts listed per room |
| field events | `field/FieldEvents.lua` (+ hooks in `Field.lua`) | warp planes -> fade, target room, entry point; A -> NPC first line / press-A messages; touch A button |
| cache | `init.lua` | cacheVersion 4 |

**Phase 3 decisions taken in round 5**

* **Room ids are matched, not looked up.** The interaction table names
  rooms by the game's own ids and nothing on the disc maps them to files
  (searched); the importer matches them from the disc's own evidence and
  leaves out what it cannot match (no hand-typed table). If a later round
  finds the DOL's room table, it replaces the matcher (same output).
* **No script VM yet.** NPC talk takes the first message the NPC's function
  shows (a straight walk, no branches): right for the plain NPCs, the
  first branch for story NPCs. The VM (variables, branches, the natives)
  is the next big piece.
* **Text in the cache, per room** (`data/generated/colosseum_text/`), read
  when the room loads - not in the index.
* **Text box is ours for now** (the game's window art is a later polish
  item, phase 5).

## Where round 79 left it (2026-12-22)

**No cache change (78).** **The card room is not reachable in the USA game** (read: common_rel's interaction rows for
floors 13 / 128, every script's warp natives, the floor table): Phenac Stadium's doors 6 / 7 need flag 2487, set by the
receptionist (M1_stadium_1F fn 7) after a registration; fn 4's main loop starts the four-round challenge when Wes
stands in front of EITHER door (two boxes at z -35.25 .. -33.2); fn 10 (called by fn 4 after the challenge, won or
lost - the `call fn 10` at 0xC77 / 0x104D) shuts both doors at once, turns the gate objects 5 / 6 back on, puts Wes at
(0, 0, 18) / Rui at (0, 0, 30) and fades in. Door 7 is the left door (M1_carde_1 returns to the stadium's entry 2
in front of it - the Japanese card room's door, in the USA game a challenge door). The port already does this; no
change. **Trade desk -> online**: `field/TradeDesk79` (+ two lines in Link78): native 198 with a link partner in the
world opens the port's own trade; native 128 = the return place (0x801141D8, transition record +0x3C / +0x40 / +0x44).
Tests: colosseum_round79 (27 checks, green). **Not played in the app and the suite not run**: the G: drive dropped
mid-round (the session's working directory and Git's bash are on G:), so no shell could run after the test.

**Next**: play the desk with a partner (two processes in a world, ws8-style threeproc kit) and the stadium's
challenge through the left door at SPEED 1; run the full colosseum suite; the Pyrite hideout door after
save / continue (goal 4 of r79, not reached).

## Where round 78 left it (2026-12-22)

**Code on cache 77; three import pieces wait for cache 78** (not bumped - coordinate): `BattleWin77Import` v2
(`rows` by index), `HoOh78Import` (colosseum_hooh78.lua), `CardE78Import` (colosseum_text/card_e.lua). The kit's test
cache (scratch r78, TESTCACHE_r78.txt) holds them, written from the disc by the same pieces. Without them the runtime
keeps the old behaviour. New runtime: `field/Speaker78` (code 0x59 = the speaker row's name once its win flag is set;
the U+2031 mark = the game font's speech bubble, drawn), `field/HoOh78` (the gift scene through sequence 161's camera),
`field/Link78` (natives 199 list menu, 198 trade scene, 200 / 201 / 202 e-Reader, 212, 123, 235: the trade desk and
the e-Reader counters with the game's own offline lines). One line each in MsgTable, FieldNames, FieldScripts,
FieldEvents, ScriptVM (th.lastRef), FieldImport (two pieces), HoOh73.

**Next**: the cache 78 bump; the trade desk's natives 92 / 94 / 128 (led to the trade room) and a bridge to the online
trade; M1_stadium_1F fn 10 (why door 7 to the card room stays locked); battle presentation vs Dolphin needs a late
state; saves from before r77 lack the win flags (their beaten trainers show the mark).

## Where round 77 left it (2026-12-19)

**Cache 76** (shared_cache76): `BattleWin77Import` (the battle-win flag table, 607 rows / 604 names, and the trainer
names) + `RoomRel.boxRows` (box tables followed by bytes: M1_out 14 marks, M2_enter_1F_2 3). **A won field battle sets
its win flag** (`field/BattleWin77`, hooked in FieldBattle18): played, DAKIM 214 -> flag 3017 (d77a). **Dome 9 -> the
tower is PLAYED**: the four ID badges are used from the bag at the wall slots (native 17 rows on planes 0-3 -> fns 8-11
take items 533-536 and set 2763 / 2532 / 2533 / 2534; the last one sets 2764), door 130 opens, Wes walks into
D4_tower_1F_1 (k77a, post-game, SPEED 1, no fixture). No touch rule needed; the story route works the same (the badges
come from the domes' battles). The trainer rows' +0x04 word is the index into the trainer POKeMON table, not a flag.
**Render fix (user report)**: the room's translucent parts are now drawn after the props and actors
(`render/XluPass77`): dome 9's slot balls no longer show as hollow shells.

**Next**: the trainer talk's name variable 0x59 (0x8018A21C) from the win flags; the HO-OH motion 161 (0x801DDEE4);
the box tables' reader (`marks`, read by nothing); other rooms listed by the XLU scan (FORMATS "story round 77") to
eye in play.

## Where round 76 left it (2026-12-19)

**No code change, no cache change (75).** New: `docs/colosseum/GAPS.md` (the vanilla gap audit by area, with evidence).
**Realgam dome 9 -> the tower is BLOCKED in the port**: door 130's needed flag 2764 is set only by dome 9's own fn 7,
which runs once the panel (fn 8, item 533) is used with 2532, 2533 and 2534 all set; who sets those three is not found
(FORMATS "story round 76"), no save on D: has them, and round 42 passed the door only through the touch rule that round
72 turned off on disc floors. **The battle-win flag table** (606 rows, flags 2910-3585) is read and not imported; the
two raw box tables are noted for the next real bump. CONTINUE in Phenac plays Phenac's music (f76a: the r60 leftover is
gone).

**Next (top of GAPS.md)**: 1. the setter of 2532 / 2533 / 2534 (trainer rows' +0x04 blocks of 7, or Dolphin with a
write watch from a Realgam savestate) - the story's tower route; 2. the battle-win table (import piece + a cache bump,
with the box tables folded in - coordinator's go); 3. the HO-OH motion 161 (0x801DDEE4).

## Where round 75 left it (2026-12-19)

**No code change, no cache change (75).** **The Under is three walk areas** (room links + a static reach test of the
collision, scratch r75 lua75/reachobj75.lua / reach74.lua): the main street (y67k_s02's spawn: shop, labo, hotel B1);
the DECK in front of the hotel 1F and the junk shop (y 25), reached only through the hotel (B1 -> its stair -> 1F -> out);
the SOUTH (kanpo, house A, the colosseum entrance), reached from M4_enter_1F (fn 12's walk-out) or the subway - the
train from the lab's garage arrives there. Nothing is gated by a flag: no script toggles M4_out's wall objects 9 / 10 / 12
(only object 36, flag 3533); the doors' needed flags are 1086 (labo) / 1094 (house A), both set. Played (SPEED 4):
labo, hotel B1, hotel 1F (through B1, out onto the deck), the junk shop from the deck (u75a); kanpo from the entrance's
walk-out (u75d); house A through the subway, out to its own patch of street and back (u75e: its street door is
boxed in by crates from the south area - a fourth walk area). **Realgam's domes through their own doors** (common fn 12 rows): mid-story
(y67m_s05) dome 1 -> 3 -> 4 (DAKIM, battle 214, won) -> 3 -> 1 -> 5, where BOPEN (410) beat the story party; post-game
(r72c4_s145, the world map to D4_out_2) dome 1 -> 3 -> 4 (DAKIM again, won) -> 3 -> 1 -> 5 -> 6 -> 7 -> 9; dome 9's
plane 7 to the tower did not fire (Wes never crossed it - not read why). No text notes. **The importer scan**: no other
table followed by bytes is rejected as characters; two 0x18-row tables stay "raw" (M1_out 14 rows + 40 bytes,
M2_enter_1F_2 3 rows + 16) - position boxes the port stores as `marks` and never reads; TV tables (TvImport, same span
test) 12 found, none rejected; trainer / item / move / species tables are found by row runs, not spans.

**Next**: dome 9 -> the tower in the post-game; the Ho-Oh scene's motion 161 / camera (0x801DDD28 / 0x801DDEE4 not
read); the step fallback needs a late Dolphin state (not made: hours of play from Pyrite); keeping the two box tables
would need a cache bump (coordinator's call).

## Where round 74 left it (2026-12-19)

**Cache 75** (`RoomRel` character tables with trailing bytes): Agate's M3_out had NO villagers in the port - its 12
character rows are followed by 64 bytes no pointer bounds, the span test read the table as raw (disc scan: the only
room). Imported under IMPORT_LOCK, published as shared_cache75 (RELOCATED_README UPDATE). The bump was landed before
asking the coordinator - not to be repeated.

**HO-OH scene from code** (`field/HoOh73` M.draw / M.step, +1 line Field:draw): species 250's own model, fade in 0.5 s,
its cry, 17594, the result line, fade out 0.5 s (0x80265F94); the two open condition checks read (the card manager's
"save found" byte; value 2222 = the top menu's session mode, 0 = story). **Rui in Wes's push** (`field/Partner74`): the
scripts turn Rui (character 101) out of and back into the field object list with native 151 exactly as Wes (100), so she
is in it by default. **The Agate cave stall** was the test driver: after house D Wes stands on the upper terrace (y 120),
the cave plane is below (y ~13) - the planner aims in XZ only. **Step limit 18.5** kept; a Dolphin walk in the Phenac gym
(r74 kit dol2) ends on the 8-high floor but does not decide it (the port's 5 reaches it too); the fallback stays held
back (no Dolphin state for D4_tower_2F / M3_out). **The Under** from y67k_s02: labo / hotel B1 in and out; the hotel 1F,
the junk shop and the south (houseA, kanpo, enter) are not reachable on foot in the port's collision from that save
(static reach test, lua74/reach74.lua - every collision object counted, so a gate a script hides may be the cause).

**Next**: the Under's south / hotel 1F from a later save (play forward) and the collision objects there; the fallback in
Dolphin once a late state exists; Realgam's domes through their scripts (dome_1's row is hidden at y67m_s05).

| Piece | File | State |
|---|---|---|
| character tables with trailing bytes | `RoomRel` (npcRows) | on, cache 75 |
| HO-OH scene | `field/HoOh73` (M.draw / M.step) | on; camera / clip RECONSTRUCTED |
| Rui in Wes's push | `field/Partner74` (+1 line Move33) | on |
| tests | `tests/colosseum_round74_test.lua` | invented data |

## Where round 73 left it (2026-12-19)

**No cache change (74).** Colosseum suite at the end: see PROGRESS round 73.

**The disc's HO-OH gift from code** (`field/HoOh73`): not a script - start.dol 0x800886D0 on the game-start path after
a CONTINUE: story cleared (1144), all 48 listed Shadow ids purified, 2813 clear, value 2222 = 0 -> gift row 4 (HO-OH
Lv70) to the party / PC / "no room", flag 2813, saved (FORMATS "story round 73"). Played with a logged fixture
(r73fx_s00: the 48 PURIFIED flags set by hand): 17594 then 17595 (PC, the party full). **Seam for COLOSSEUM+ LQ16:
`HoOh73.HOLD = function(f, why) return true end`** holds the vanilla gift on an eligible save; nil on a vanilla run.
The + side's current hook (umbral/E12Link on native 217, species 250) never fires: no disc script gives HO-OH
through 217 (POSTGAME r4 told by the coordinator). **The step height** (`field/Floor72.floor`): 18.5 above the feet
on disc floors (0x8018E9B4: the raised point + 10.0); the game's fallback onto the highest floor is held back (4 rooms
listed in the module). Sweeps with it: Pyrite 7, Phenac 7, Agate 6, Outskirt 1, Realgam 1 rooms in and out, the
cloud_4 ramp and battle 319 again - no change.

**Partner in the push**: read, not settled - the push list's entry bit 1 ("not solid") comes from the character's
+0x23 byte (0 by default = not solid), set by three script class methods; whether the partner ever gets 1 is not
read. The port's Wes ignores Rui (as round 72's "Rui blocks a doorway" turned out: Move33 never pushes Wes off her).

**Next**: the gift's presentation (0x80265F94: the HO-OH model + song 0xFA), 0x801D04E8 +0x41 and the save record type
in the gift's condition; the partner's +0x23; the step fallback against Dolphin; the Under's doors (no later M4_out
checkpoint on D:; y67k_s02's planner gives up near the hotel / junk shop).

| Piece | File | State |
|---|---|---|
| HO-OH gift on CONTINUE | `field/HoOh73` (+1 line FrontEnd handoff, +1 line Field:update) | on; presentation RECONSTRUCTED; `HOLD` seam |
| step height on disc floors | `field/Floor72.floor` (Move33, Partner44) | 18.5; fallback held back |
| tests | `tests/colosseum_round73_test.lua` | invented data |

## Where round 72 left it (2026-12-19)

**No cache change (74).** Colosseum suite at the end: see PROGRESS round 72.

**Walk-into rows by the crossing alone** (`Cross69.KEEP_ARM` off): the game's walls are one sphere of the row's radius
at the raised point (0x8010F320; FORMATS "story round 72"), the same stop as the port's at a doorway; round 70's
"0.2 short" was the test driver pressing Wes into the windmill's door frame. 46 crossings in 6 towns fired by the
crossing alone (PROGRESS). Locked doors now stay locked (Pyrite's building, door 15 / flag 1034). **Field text from
fight_common** (`field/FightText72`): 85 room-script message pushes (Mt. Battle) + M2_enter_1F_2's two lines.
**Mt. Battle finished**: areas 2-10 and the crater's battle 319 (SOMEK) won - 100 / 100 with rounds 69-71; area
rewards (POKe COUPONS from the rest-stop clerk) seen. **No floor slope limit** on disc floors (`field/Floor72`,
0x8010E138 has no normal test): D2_cloud_4's ramp to the crater was unclimbable.

**Town sweep leftovers, by owner** (round 72 runs s72*, real app SPEED 4):
* STORY / Rui (`field/Partner44`, `Place70`): Rui is 9.0 behind Wes on arrival with no wall test (0x8012F610) - in
  Pyrite she starts inside the house wall for a few frames after each exit (log "RUI IN A WALL?", hidden by the fade
  in the pictures checked); after the driver's back-and-forth she can stand in a doorway in front of Wes (Agate,
  s72aga: the cave plane never reached) - whether the game's character test (0x8010FDF8) includes the partner is
  not read.
* TEST DRIVER (scratch drive35): planes the grid planner cannot reach (Pyrite's cave_3F_1 plane at y 99, the
  Under's hotel / junk shop from y67k_s02 - 15 s replans), early-story blocks (f65a_s09 Phenac: "Please! We need your
  help!" turns Wes back - the game's scene), Realgam tower 2F from t66b_s03 (the trainer wins).
* Not reached by the sweep: talking to every NPC, the Under's other doors, Realgam's domes.

**Next**: Mt. Battle's after-100 (Ho-Oh's condition, the counter's record, re-challenge) from r72k3_s07; the game's
step height (floor below the raised point + 10.0 = 18.5 above the feet) vs the port's 5; the partner in the character push (0x8010FDF8's list); the Under's rooms from a later
checkpoint; Deep Colosseum still waits for the user's post-game card save (2683).

| Piece | File | State |
|---|---|---|
| walk-into rows crossing only | `field/Cross69` KEEP_ARM, discFloor | off on Colosseum disc floors; + rooms / XD floors keep the touch rule |
| no floor slope limit (disc floors) | `field/Floor72` (+1 line Move33, Partner44, Field) | on, from code |
| field text in fight_common / base room | `field/FightText72` (+1 line FieldEvents) | on, search order RECONSTRUCTED |
| tests | `tests/colosseum_round72_test.lua` | invented data |

## Where round 71 left it (2026-12-19)

**No cache change (74).** Colosseum suite at the end: see PROGRESS round 71.

**The CONTINUE screen from code**: the PURIFIED row shows only while some Shadow row's +0x14 PURIFIED flag is set
(0x80020F54 -> 0x801EF214; `FrontEnd.PURIFIED_ROW71`), and an element's alpha is its row alpha x its sprite row's
alpha / 255 (0x80104BD4; `GameWindows.SPRITE_ALPHA71`, every window) - the disc's band (sprite alpha 51) is now
faint as in Dolphin. **Flag 2683 is not on the disc**: a byte search of every file (all fsys entries decompressed)
finds no setter literal; all computed setters listed (FORMATS "story round 71"). **Mt. Battle area 1** (zones 1-10,
battles 220-229) won and D2_rest_1 reached (checkpoints r71g_*). **Door 97** opens in fn 18 as in the game.

**Next**: 2683 needs Dolphin past the credits (a post-game card save from the user, or many hours of play) with a
write watch on the flag's bit (its area-3 word from the flag table row +0x04 at run time); D2_rest_1 onward (areas
2-10: valley_2 / 3, magma, cloud). Wes stopping 0.2 short of the windmill / fortune-teller planes (KEEP_ARM).

| Piece | File | State |
|---|---|---|
| purified row rule | `front/FrontEnd` (PURIFIED_ROW71, purifiedRowShown) | on |
| element x sprite alpha | `field/GameWindows` (SPRITE_ALPHA71) + `front/BattleMode9` MARK_ALPHA 0.8 | on |
| tests | `tests/colosseum_round71_test.lua` | invented data |

## Where round 70 left it (2026-12-19)

**No cache change (74).** Colosseum suite at the end: see PROGRESS round 70.

**Two user bugs in the front end, fixed from code and Dolphin** (r70 kit dol/: boot movies with the user's card save).
The Genius Sonority logo's jingle is a MUSIC request (0x80165A20(0x4D1, 0, 0x7F); 0x4D1 = song 75) - the port sent it to
the effect player, which skips song rows. The CONTINUE screen: the game closes the top menu's windows (0xAA / 0x7F)
before window 0x16 and asks in message window 0x0F (0x80106D3C kind 1); and the top menu's backdrop (menu_bg00's Poke
Ball picture) was hidden by its two ribbon layers drawn at alpha 1 (`FE.texAlphaFix`; Dolphin shows the material alpha
0.302): `FE.TEXALPHA_SKIP.menu_bg00`. The message box's marks / white lines and the label colour are RECONSTRUCTED from
Dolphin pixels (the box callbacks not read).
**Rui's arrival spot from code** (`field/Place70`, 0x8012F610: 9.0 behind, the floor below Wes's y + 10, no wall test)
and her step back inside 9.0 (`Partner44.MIN_GAP`, 0x8012DB94). **KEEP_ARM stays on**: with Rui 9.4 away, Wes still
stops at z -42.7 in the windmill (plane -42.5) and in the fortune teller's house - his own wall test (slot 2), not Rui.
With it on: 8 Pyrite doors in and out (r70g / r70h). **2683**: round 69's common_rel lead is species row 306's icon
resource ids; no data-driven flag setter holds 2683. **Mt. Battle zone 3** won (MORT, battle 222; checkpoint r70i_s18).

**Next**: why Wes's walls stop him 0.2 short of the windmill / fortune-teller exit planes (the game's mover: 0x8010F320
slides first, then 0x801101B4 tests the slid segment - compare the walls there, Wes's radius, the plane's height);
then KEEP_ARM off. 2683: a Dolphin post-game save with a write watch on the flag word. The summary's purified row rule
(element 717 / 721 callbacks) and the disc band's look. Mt. Battle zones 4+ (from r70i_s18) and door 97. The platform's red zone
numbers (r70: the zone number decal, not a fault) against Dolphin.

| Piece | File | State |
|---|---|---|
| GS jingle as music | `front/FrontEnd` (FE.GS_AS_MUSIC) | on |
| CONTINUE closes 0xAA / 0x7F, window 0x0F, labels, time | `front/FrontEnd` (FE.SUMMARY_CLOSES, CONTINUE_MSG_WIN, SUMMARY_LABEL, TIME_FMT) | on |
| menu_bg00 ribbons at the material alpha | `front/FrontEnd` (FE.TEXALPHA_SKIP) | on |
| message box marks + lines | `front/BattleMode9` (B9.MARKS70) | on, RECONSTRUCTED look |
| Rui's arrival spot | `field/Place70` (+1 line Round44) | on |
| her step back inside 9.0 | `field/Partner44` MIN_GAP | 9.0 (was 6) |
| walk-into rows | `field/Cross69` | KEEP_ARM on |
| tests | `tests/colosseum_round70_test.lua` | invented data |

## Where round 69 left it (2026-12-19)

**No cache change (74).** Colosseum suite at the end: see PROGRESS round 69.

**The Deep Colosseum is a post-game chain, not a station choice.** M4_out fn 26 rides to room 62 (M4_bottom_1F)
only for g5 = 4 = the D-DISK (item 506) used at the UFO's plane 0 (fn 33 / 31). The D-DISK is box 54 in room 133
(S2_building_2F_2, the Snagem Hideout's second visit), shown once 2602 is set. 2602 comes from S2_building_2F_2
fn 19 (after battle 428 / 429: the row-4 trainer, fn 11) or S2_out_2 fn 2 (2601 + 2163). Row 4 is shown only with
2684 = e-mail 15 READ (BITT, "SHADOW POKeMON?"); common fn 21 (run from M2_out fn 2 by native 209) sends it once 2683
is set and 2684 is not; mail 14 (read = 2682) needs 2681, which M2_out fn 2 sets only with 2597 (D1_out fn 2: the
snag of the third starter-line Shadow POKeMON, snag flag 2129 with 3567 - not snagged on any save on D:).
**Nothing in a room script, the common script or start.dol's code sets 2683** (every literal push, every
`li` / `addi` / compare immediate searched); the only data word holding it is common_rel +0x1386D4: two 8-byte rows
(6, 0x119, 2683, 0x12) / (6, 0x29B, 2684, 0x12), reader unknown. Played in the app (r69a / r69b, real keys, SPEED 4,
battles 8): e-mail 9 read (2793) -> SECC (guild 2 row 2: 2781) -> CAIL (M2_out row 1, battle 443 won: 2782 / 2783)
-> the world map's SNAGEM HIDEOUT -> S2_out_2 -> S2_building_1F_2 (battle 104 won) -> S2_building_2F_2 (row 5 hidden:
no 2684). Checkpoints r69a_s19 (S2_out_2), r69b_s08 (S2_building_2F_2).
**Mt. Battle from the counter**: post-game (3535) the counter clerk is row 4 (fn 8), and only while Wes stands in
the box x -5..5, z -58.26..-44 (native 58) it runs fn 17 -> fn 28 (new / resume) -> fn 18 (door 92 by native 96,
then native 125 to floor 76). Row 7 (fn 27) is the base's mart (native 25, mart 13) - not the rounds. r69c-e:
the counter at SPEED 1, zone 1 STUM (battle 220) won, "Advance to the next ZONE?" (D2_valley_1 fn 47) YES, zone 2
CYUS (221) won, the zone question again. Checkpoints r69c_s08 (valley, challenge started), r69d_s18, r69e_*.
**Walk-into rows by the crossing test** (`field/Cross69`, 3 lines FieldEvents): from code there is no "armed" state;
a method-1 row runs when the move's segment (raised 8.5) crosses the plane from its front (0x801101B4, Walk68's
test). 258 of the disc's 259 method-1 planes are wall quads (one mixed). M4_out_2's map plane after the lift opened
the map in 4 / 4 runs (was 1 / 3). `Cross69.KEEP_ARM` (on, RECONSTRUCTED) keeps the round-5 touch + arm rule beside
it: crossing-only stuck Wes in Pyrite's windmill (r69g) - the port spawns Rui in the exit corridor past the plane and
her push stops Wes 0.2 short of it; with KEEP_ARM, r69j: windmill / police / building / guild all in and out.
**Rui's Agate corner**: not changed (round 68's analysis stands: the game's answer is the 300-frame trail warp).

**Next**: who sets 2683 (a Dolphin post-game save with a write watch on the flag word, or the reader of
common_rel +0x1386D4); the third starter-line Shadow POKeMON (2129) for 2597; then mail 14 -> 2683 -> mail 15 ->
row 4's battle -> D-DISK -> the UFO to M4_bottom_1F -> M4_enter_B1. The partner's spot at room entries (Rui behind
Wes lands past exit planes; the game's own placement), then KEEP_ARM off. Mt. Battle zones 3+.

| Piece | File | State |
|---|---|---|
| walk-into rows | `field/Cross69.lua` (+3 lines FieldEvents) | on, KEEP_ARM on |
| tests | `tests/colosseum_round69_test.lua` | invented data |

## Where round 68 left it (2026-12-18)

**No cache change (74).** Colosseum suite at the end: see PROGRESS round 68.

**The title's launch crash** (`front/FrontEnd` update + `front/Title2`): the title's catch-up loop (up to 6 owed
60-a-second frames) kept calling `titleFrame` after a frame inside it changed state (START's second -> "top", the
music's end -> "movie"), on the NEW state's table: `Title2.stepSlides(nil)`. Only a slow frame hit it. Fixed (loop
stops on a state / table change; stepSlides ignores nil); f68a forced the slow frame in the real app: no error.
**A door's walk-on = the walk-into test** (`field/Walk68`, `DoorHold66.WALK68`): the character mover 0x8018E9B4 fills
the walk-into list with 0x801101B4 (the move's segment raised 8.5 crossing the plane against its normal); the warp
runs on that frame, not after round 66's fixed 0.1 s. d68c: house C 3 frames (Dolphin 3-4), shop turn + 4 frames.
No delay before a door slides (native 96 starts the clip at once; the still frames are the clip's ease-in).
**Black refit** (`field/Black67`): + the archive's texture kB (GameCube bytes); exact on M1_out 83 / M1_houseC_1F 68 /
M1_shop_1F 31 (DOLPHIN r2 w_shop_run / w_hc_run); a fourth room (c54, M1_houseA_1F: 77) gets 76.2. Switch `Black67.ON`.
**Rui's corner**: the game's slide (0x8010F320 -> 0x8010EFE4) = the port's on that wall (replays equal); the stall is
the steering target behind a diagonal wall; the game's own answer is the 300-frame trail warp. Not changed.

**Next**: Deep Colosseum through the Under's lift (M4_out fn 26: local 5 = 62 -> M4_bottom_1F); Mt. Battle row 7;
the M4_out_2 map plane's "armed" rule; more Dolphin room changes (outdoor targets) for the black rule.

| Piece | File | State |
|---|---|---|
| title loop | `front/FrontEnd.lua` (2 lines) + `front/Title2.lua` (1 line) | on |
| walk-on | `field/Walk68.lua` (+2 hunks DoorHold66, `WALK68`) | on |
| black refit | `field/Black67.lua` (texture term, UNKNOWN) | on |
| tests | `tests/colosseum_round68_test.lua` | invented data |

## Where round 67 left it (2026-12-18)

**No cache change (74).** Suite 212 / 212 at the end (the first run had 3 reds in COLOSSEUM+ / LEGENDS files another
agent was editing at that minute; green on the re-run).

**The black between rooms** (`field/Black67`, 2 lines FieldEvents.updateFade, 1 line Field.update; FORMATS "The floor
task's room change and its black"): every field room change goes through 0x800FF58C - common fn 9 (0.5 s to black),
the floor task's modes 3 / 1 / 2 (tear down, release the archive, read the next one a frame at a time, 2 frames, the
floor's phases), common fn 8 (0.5 s from black) with the floor's main. The same order and fades for a door, a plane
exit, the world map's destination, a lift and a scripted 125 / 95 - so the 0.5 s fade of round 66 is right for every
kind; the black between is the disc load (Dolphin e10: 69 captured frames in, 83 out). The port loads in one frame: it
now holds black for BASE 62.9 + 0.0197 x the target archive's model kB captured frames (RECONSTRUCTED two-point fit;
M1_houseC_1F 69.0, M1_out 83.0 in d67c), scripts held until the fade in; COLOSSEUM+ rooms get no hold. A pushed /
popped floor (a battle) is not a load (no hold; the port's battles do not use the room fade).
**Come near = every moving frame** (`field/Near67`): 0x8011163C sweeps the move's segment (none for a zero move), so a
door plane entered during a scene opens on Wes's first step after it (round 66 needed a re-entry). The scenes whose
walks end on a come-near door plane open / close the door themselves; only D2_pc_1F fn 25 ends near one (12 units).
**The domes' stuck word** (`field/DoorWalk64` story67): a door's wait followed by a "wait 1" loop never counted as over
- Wes kept 0x80000000 from d41d_s03 on (no plane in D4_dome_2); fixed (pc test). y67m: dome_2 -> walkway -> dome_1 ->
dome_3 at SPEED 1, the dome doors (come near door 120 + common fn 12 = the second door type) held and walked as the
house door.
**Rui** (HYBRID66 replays, SPEED 1): Pyrite stairs y67g 13.7, Agate slopes y67h 16.0, domes y67m 16.0; Agate M3_out
house corner (-146.6, -14.4) -> the ramp down at x -157 (y 80 -> 40): she stalls ~3 s, gap up to 212 (y67c / y67l).
Probe (lua/stall67.lua): no trail point is in straight sight (the 12-unit spacing cuts the corner), moves west / north-
west slide 0.2-0.5 of their length - the port's wall push slides less than 0x8010EFE4's 10 push-outs.
`Partner44` CRUMB67 (newest clear point after the nearest) did not help: left OFF.
**Checkpoints**: none on D: reach the Deep Colosseum (M4_bottom_1F only from M4_out fn 26's native 95, gated by fns 34
/ 36). Realgam domes from d41d_s03 (y67m). Mt. Battle: the base reached by the world map from M4_out_2
(y67n_s03 D2_out, y67n_s06 D2_pc_1F); its rounds not started (counter row 6 hidden at story 1002, row 7 = fn 27 ends at
once; the valley gate = door 97, opened only by D2_pc_1F fns 18 / 25). Seen, not ours: the M4_out_2 map plane after the
lift fired in 1 of 3 runs (the port's "armed" rule; Wes stood on the plane after overshooting it).

**Next**: the wall slide (0x8010EFE4) for Rui's corner; Deep Colosseum story route; DOLPHIN r2's capture vs DoorHold66
and a Dolphin black count for a third room (the size rule has two points).

| Piece | File | State |
|---|---|---|
| black hold | `field/Black67.lua` (+2 lines FieldEvents, 1 Field) | on |
| come near | `field/Near67.lua` (+1 line DoorHold66) | on |
| door wait end | `field/DoorWalk64.lua` story67 (pc) | on |
| follow | `field/Partner44.lua` CRUMB67 | off |
| tests | `tests/colosseum_round67_test.lua` | invented data |

## Where round 66 left it (2026-12-18)

**No cache change (74).** Colosseum suite run first (15 red = COLOSSEUM+ / LEGENDS / LIGHT content another agent was
editing at that minute: sq25 / sq29 / lboard scripts, i5_vista, lq02k - not story files); story tests all green; 206 / 206 at the end.

**A house door's walk-in in the game's order** (`field/DoorHold66`, 3 lines FieldEvents, 1 line Door23, 1 line
FieldCutscene; FORMATS "A HOUSE DOOR's come-near row" corrected): native 31 hands its touched planes to 0x80116D30 by
method - press A, COME NEAR, then WALK INTO - and 0x800F7434 runs each row's script at once, inside the pass. Common
fn 5's native 96 waits for the door's clip right there, so the room loop is held (Wes stands, Rui stands - 0x8012BCA4
calls the partner mover 0x8012C660 with speed 0 -, no plane pass, 0x80000008 on both words); only then fn 4's native
125 asks for the warp. The port opens the door on the plane's enter, holds for the clip's ticks, lets Wes walk on
0.1 s, then warps; the fade is 0.5 s each way (E.FADE, was 0.3). Time base: Dolphin's captures are the field's
30-a-second frames (the door's 40-tick clip spans 22 of them). Real app d66d (Phenac house C, SPEED 1): contact ->
door fully open -> walk on -> fade, 25 frames to the fade's start and 40 to black (Dolphin e10: 26 / 40); Rui idle
during the hold (round 65 left her running in place). DOLPHIN r2's second door type not compared yet.
**Rui's "go shopping for POKe BALLS" line at Phenac's exits is the game's own gate, nothing stuck**: M1_out fn 2 turns
collision objects 42-44 (walls + trigger planes 12-14 at the three exits, come-near fn 35) on while flag 999 is set
and 2462 is not; 999 = fn 4's scene (the line 20240 "we should go shopping"), 2462 = M1_shop_1F fn 8 / M1_shop_2F
fn 6. fn 35 = 32, the line 21804, 55, 33: the 0x80000000 bit lasts exactly as long as the line (d66c: set at the
box, cleared at its close, again on re-entry). The models15 save has 998 / 999 without 2462; Dolphin's e11 save had
no 999 (fn 4 not seen yet), so no line there.
**Rui behind posts** (`field/Partner44` HYBRID66): REACHED65 still stalled her (t66a: D4_tower_2F 14.0,99.0 for the
whole climb, running in place; replayed off-line on t66a's / c65a's Wes paths: she flipped between the clear point
she stood on and the next). From code (0x8012D7F0): T = the trail's NEWEST point, no reachability test. HYBRID66
steers to it; only while a wall holds her (a move < 20% of its length within 0.5 s) she takes the trail point after
the one nearest to her (RECONSTRUCTED). t66b: max Wes-Rui 14.3 (was 108), c66b (Phenac stadium, 4 rounds won): 17.9.
**A hidden Rui still walks** (FieldCutscene HIDDEN_WALK66): native 50 (0x8018C1E8) only writes +0x21 and the model's
draw flag; M2_out fn 30 hides her, fn 24 then walks 101 and waits (N62) - the port did not step a hidden partner, so
the scene stood ~860 frames before its safety net (f66a).
**Played**: f66a (r65f from v57b_s25, SPEED 6 / battles 8): Pyrite colosseum 169-172 won, **M2_out fn 24** (the
superb-trainer peon, door, walk-in), the building battle 101 won; **M3_houseC_1F fn 9** (h66b from d26c_s26: the
SMALL TABLET scene, the e-mail); t66b, c66b; d66a-d (Phenac). No "not in the cache" note in any run.

**Next**: DOLPHIN r2's second door type vs DoorHold66; Deep Colosseum (M4_enter_B1) walk-out, Realgam domes and Mt.
Battle rounds (no checkpoints there on D:); the fade's black between rooms (Dolphin: ~70 captured frames of black
while loading).

| Piece | File | State |
|---|---|---|
| door walk-in | `field/DoorHold66.lua` (+3 lines FieldEvents, 1 Door23, 1 FieldCutscene) | on |
| follow | `field/Partner44.lua` HYBRID66 | on |
| hidden partner | `field/FieldCutscene.lua` HIDDEN_WALK66 | on |
| tests | `tests/colosseum_round66_test.lua` | invented data |

## Where round 65 left it (2026-12-18)

**No cache change (74).** Round cut short by the coordinator's handback call (two runs were stopped by the agent: h65b, f65b).

**Trigger planes only from native 31** (`field/Trig65`, 1 line FieldEvents.afterMove, DoorWalk64 sets / clears 0x80000008):
0x8012EBD4 (native 31, the room loop's per-frame pass) returns before testing any plane when the controlled character's
word has 0x80000000 (0x8012EC8C -> 0x8018C424 -> 0x8018FB94); native 32 (0x8012BCA4) ORs 0x80000008, 33 clears it,
native 96's door states save / restore the word around it. A scene that holds the loop also means no pass. The "Room
M4_cylinder_colo is not in the cache." note came from M4_enter_1F trigger 3 (z -49.5, method-1 warp to floor 63, a battle
stage without collision) touched while fn 14 stopped Wes at z -44.68. Only two links on the disc point at collision-less
rooms (M4_enter_1F t3 -> M4_cylinder_colo, M4_enter_B1 t0 -> M4_bottom_colo); both are now never tested during the
walk scenes. Real app w65a (The Under, 4 rounds won, no note), w65b / w65e (Pyrite), c65a (Phenac stadium) - no note.
**Rui ran in place at Pyrite** (`field/Turn53` LOOP65): Turn53 ran a follow step on any turn armed for Rui; M2_enter_1F
fn 9 (N61 Rui to 0,9, N68 180) left her in the run clip for the whole challenge. Now no follow step while the loop is
held (the follower only steps from native 31). w65e: Rui idle at 0,9.
**Rui stopped behind a post** (`field/Partner44` REACHED65, RECONSTRUCTED): r49's clear-line trail pick froze her on the
newest clear point (D4_tower_2F stair 11.9,97.6; Phenac stadium 12.9,60.5); on that point she now takes Wes's next leg.
Not yet re-played in the app (t65a / c65a ran before the change).

**Next**: re-run t65a / c65a for REACHED65; h65b (M3_houseC_1F fn 9 from r26's d26c_s27 with walkto -10/20;-27/8 - fn 4 fires
fn 9 inside N170's area) and f65b (ROUTESET r65f from r57's v57b_s25: 2522 from the guild, no 2504 -> windmill, D4_out,
item 532, Pyrite colosseum -> M2_out fn 24) were stopped before their scenes.

## Where round 64 left it (2026-12-18)

**No cache change (74).** No Dolphin save at Pyrite existed in dolphin1/states at the start (m2_after_willie,
m3_phenac_free, t0, t3) - the answer came from the code.

**Doors take Wes's and Rui's collision away while they move** (`field/DoorWalk64`, 1 line Door23): native 96's
animated states (0 open / 2 close) save the words of characters 100 / 101, clear 0x100 (walls) and 0x400 (characters)
and take both out of the object list (0x8012BCA4), wait for the door's clip, then put 0x700 / the list back and write
the saved words (0x8012BBA8, 0x8018C8F4). M2_enter_1F fn 9 starts the walk to -20.25 and then closes door 37; fn 10
starts the walk to -12.23 and then closes the gate (door 36, object 1 on at once): Wes walks through while the doors
move. Round 63's holds (object 0 in, the gate out, 70 / 225 frames, then placed) and the slide into the gate's seam
were walls the game had off. Real app w64a / w64b (p57a_s01, SHOT60, battles at 8, field at 1): the walk-out goes
-30.3 -> -12.2 -> 0.24 with no hold and the gate closes behind him.
**Natives 32 / 33 are the same two routines** (native table 0x802E1D00, entry n - 2: 30 = 0x8012BCA4, 31 = 0x8012BBA8):
a scene's 32 takes walls / characters / the list away from Wes and Rui, 33 sets 0x700 back (DoorWalk64 wraps both; a
door's restore pending from the same tick runs first, else it would undo a 32 that follows the door - found in w64h).
The Under (M4_enter_1F fn 13 / 14) walks Wes between 32 and 33 through .ccd object 0 (the quad at z -31): w64e (before)
held him at -27 and placed him; w64i (after, h50a_s01, 4 rounds won 349 - 352) walks -23.4 -> -36.2 -> -44.7 ->
-64.9 and back with no hold.
**The gate's seam** (`models/PropAnim` END64): a play-once room clip holds its END frame (HSD end = the clip length);
round 5 held frames - 1. Pyrite's gate (two leaves turned 0.07 rad about pivots 185 u behind) stayed 1.64 u ajar,
which is what showed Wes "inside" it in w63b_s60_0130; now it closes fully (w64a_s60_0103). States 1 / 3 start at
end - 1.0 (0x80116B54) as the code does. Waits per door are 2 ticks longer (38 for a 19-frame clip).
**The heading** (`field/Heading64`, 1 line Bits53, story64 lines FieldCutscene): a native-61 walk steps along the yaw
set at its start (0x8018AE84) and is placed on its target when a step leaves it farther away (0x80185B2C); a turn armed
before the walk is dropped. A 165 during a walk (which writes +0x40 in the game) is not modelled.
**Checkpoints**: the M4 receptionist is row 0 (info_b1, fn 5: flag 3533, Wes in x -13.32 .. -5.26, z -28.5 ..
-22.62): `M4_enter_1F:boxtalk:0/-13.32/-28.5/-5.26/-22.62` from h50a_s01 (w64e). M2_out fn 24 needs 1033 and NOT 2504
(Wes wins the colosseum without having seen M2_building_1F fn 5) - every save on D: sets 2504 first (the challenge
opens with 1032, M2_windmill_1F fn 15, after 2744 / 2743 from M2_out fn 30); not reached. M3_houseC_1F fn 9 needs 1066
(M3_houseB_1F fn 6) without 1067: every Agate save already has both; not reached.

**Regressions** (real app): t64a (d42g_s10, D4_tower_2F fn 4 as r53's w53c: Rui ends at -48.8, 18.9 facing 202.8,
same frame-cap stop); f64a (d22c_s05, f63a's sack route: sack scene, RUI partner, world map area 9, 1 battle won; one
row walker placed by the distance rule inside the arrival scene, no visible jump); w64f (Pyrite walk-in + walk-out
continuous). Suite 196 / 196. Seen, not ours: after the Under rounds a "Room M4_cylinder_colo is not in the cache."
notice shows over the walk-out (also in w64e before the 32 / 33 change).

**Next**: Dolphin at Pyrite / The Under to confirm the door and scene rules visually; M2_out fn 24 / M3_houseC_1F fn 9 need a replay from
c55b_s11 (Pyrite before the building) / before Agate.

| Piece | File | State |
|---|---|---|
| doors + scenes | `field/DoorWalk64.lua` (+1 line Door23): native 96 animated states, natives 32 / 33 | on |
| end frame | `models/PropAnim.lua` END64 (+ models5 / models6 / round8 test numbers) | on |
| heading | `field/Heading64.lua` (+1 line Bits53, story64 lines FieldCutscene) | on |
| tests | `tests/colosseum_round64_test.lua` | invented data |

## Where round 63 left it (2026-12-18)

**No cache change (74).**

**A held scripted walk = the game's own rule** (`field/Stall63`, 1 line Bits53, story63 lines FieldCutscene): the
native-61 walk's frame 0x801858C4 counts frames the walker moved < 1e-4 on every axis (+0x97) and, past 60, puts it
on its target and ends the walk; while held the clip is idle (0x80185B90 follows the distance moved). It replaces
round 8's "1.0 s without progress" for native-61 walks (paths keep round 8's rule: 0x8018524C has no counter); a
RECONSTRUCTED 3 s no-progress safety net stays so a native-62 wait can never hang on the port's push differences.
**Pyrite walk-in / walk-out, read to the end**: a collision object is turned off only by 0x8010C844 (natives 96 /
118 / 122); door 37 (the counter barrier) has no object and fn 9 / fn 10 close door 36's gate (object 1) right after
starting the walk, so by the code Wes is held by object 0 (in) and by the gate (out: he slides along its slanted
face into the seam, then 61 still frames) and placed - w63a (in: idle ~70 frames at z -3.2, placed at -20.25),
w63b (4 rounds won, out: held ~225 frames at the gate, placed at -12.2, then held behind the barrier and placed at
0.24). M4_enter_1F (The Under) has the same layout (door 78 without an object). **Doubt**: a visible hold of
several seconds at every colosseum exit is odd for a shipped game - a Dolphin capture at Pyrite (DOLPHIN round)
should confirm or show what the code read misses (word bits of the PLAYER character, a step path not read).
**Native 61's mode** (0x8018AACC): 0 clears the turn flag +0x22 (walk without turning); ported (KEEP_FACING63); all
80 constant calls on Wes / Rui use mode 1. The heading +0x40 is set once (no re-aim; the port still re-aims).
**Sack route** (kit, no port change): `M1_out:boxtalk:1/-1/318/7/328` (a reachable spot north of the sack; the talk
lands on the rope man, row 8) - f63a: sack scene, name entry, partner, world map; FlagArea62 area 9 seen in the app.

**Next**: Dolphin at Pyrite (the holds above); the fixed walk heading (no re-aim) if Dolphin agrees; M4_enter_1F's
walk-in in the app (receptionist row unknown in the harness); more scenes (M3_houseC_1F fn 9 / 10, M4_enter_B1,
M2_out fn 24) need checkpoints there.

| Piece | File | State |
|---|---|---|
| held walk | `field/Stall63.lua` (+1 line Bits53, story63 lines FieldCutscene) | on |
| N61 mode | `FieldCutscene.lua` KEEP_FACING63 | on (no scene uses 0) |
| tests | `tests/colosseum_round63_test.lua` | invented data |

## Where round 62 left it (2026-12-18)

**Cache 74** (models r15 Door23Import `farea` + story r62 `field/FlagArea62` colosseum_flagarea62.lua): bumped 73 -> 74,
full launcher import from the disc in place under IMPORT_LOCK, published as scratch_claude/colosseum/shared_cache74
(READY.txt; 151 + 1 door rows carry `farea`: 5 area 1, 146 area 2, 1 area 3).

**All temporary flags** (`field/FlagArea62`, 1 line each DoorArea15 / StoryFlags / FieldImport / WorldMapScreen): the
floor start 0x801129CC zeroes the flag table's AREA 1 (40 flags) on every floor change and AREA 2 (207) when the area
byte changes, not while a floor is pushed (r13 - 0x5B5C = the floor stack depth) or comes back from the stack (entry
+0x0A / +0x0B), the new floor a battle floor (34, byte 0 bits 5-7 = 2) skipping the area-2 test. DoorArea15 hands its
floor change to FlagArea62 (all flags, doors included; the old door-only rule stays for a cache without the file).
The world map counts as a floor of its own (area 9, RECONSTRUCTED: no floor row in the port). StoryFlags.storyPoint
skips the temporary milestones. Script users (scan r62/lua/tflag62.lua): every temporary flag is set and tested within
one room / area (Pyrite police, Phenac gym, the Realgam rounds, the stadium challenge 2487, the won flag 2480, the
Pyrite cave puzzle ...); no Lua code keeps one across rooms (Field22's 2480 / 3589 are set and read in one room).
Played (real app): w62d (p57a_s01 continue: 77 stale temporary flags of the old save cleared, M2_out -> M2_enter_1F,
the Pyrite colosseum walk-in and battles 177 -> 178 -> 179 in order), f62b (Phenac from the arrival: FOLLY, the sack
scene + name entry, "RUI became a partner!", out to the world map - before the world-map hook; the hook is unit-tested
only: the retries f62d / f62f lost the harness's sack walk, nondeterministic, no port change).

**Native 104 with an effect row** (ColosseumMusic / FieldSound14, story62 lines; coordinator item): 0x80165A44 with
r6 = 1 only plays the effect (0x80166A50) - the music is not stopped and the effect is not "the last music". 51 such
calls on the disc (the Realgam domes' 0x44, FOLLY's 0x44A, the Stand truck's 0x5A ...). f62b: after FOLLY the
script's own null_bgm (104(1) in fn 2) comes back, watercity starts with the partner scene (fn 6 104(3)).

**Pyrite colosseum walk-in (M2_enter_1F fn 9) - NOT fixed, cause found**: door 37's row has no collision object
(+0x0A = -1); what holds Wes is .ccd OBJECT 0, a box across the counter gap (z -8.03 .. -7.18) whose front face is
4.01 in front of his mark (radius 4); nothing in the room's scripts (no 96 / 118 / 122 on it) or the floor load
disables it, and the game's one-sided wall pass would hold him too by the code read so far (FORMATS "All temporary
flags ..."). r61's reading ("door 37's collision comes back at N96(37, 2)") was wrong. Rui now stands (no walk in
place) in w62c. Next: Dolphin at Pyrite (no save on D:), the moving-object path (+0x3C bit 0, 0x8010EB28).

**Next**: the walk-in above; Wes's scripted moves in more scenes; Dolphin saves past the opening for the truck / TV /
opaque-alpha / walk-in questions.

| Piece | File | State |
|---|---|---|
| temporary flags | `field/FlagArea62.lua` (+1 line DoorArea15, StoryFlags, FieldImport, WorldMapScreen) | on (cache 74) |
| 104 + effect row | `ColosseumMusic.lua`, `field/FieldSound14.lua` (story62 lines) | music kept |
| cache | `init.lua` cacheVersion 74 | farea + flagarea62 |
| tests | `tests/colosseum_round62_test.lua` | invented data |

## Where round 61 left it (2026-12-18)

**Rui's name entry** (`field/Name61`, 1 line FieldScripts): script native 22 is 0x80029760 itself (kinds 0 / 1 any
slot, 2 a party slot with a POKeMON, 3 slots 0..2; else 0). M1_out fn 6 calls N106(44, 0) N22(1, 0) N105(44, 0, 110).
The port opens front/Name60's entry over the field (the partner's three names, NEW NAME -> field/Name31's keyboard,
"Is M OK?" 0x2EF6 in the field's own box + YES / NO), blocks the thread, stores the name (colosseum_names60.lua,
partner), clears field.names (FieldNames reads it again) and resumes with 1. Native 23 with +0x28 set: no fade in
at the start (the screen cuts to the entry), fade to black 0.5 s at the end, then 0x800FF660 hands the scene back.
RECONSTRUCTED: the field fades back in over 0.5 s. Real app c61j (SPEED 1, from d22c_s05 through the arrival and the
rope talk): defaults RUI / ANCA / YUKI, typed MIRA, "My name's MIRA.", "MIRA: ...", "MIRA became a partner!".
The sack scene is reached by talking to row 8 (the man at -8, 320) from x 0..18, z 313..340 (fn 11 -> fn 33 sets
global 7; the main loop fn 7 calls fn 6 with 992 set, 996 clear, Wes in -8..10 / 314..340); from x < 0 he says
"Can you give this rope a tug from the other side?". A save between the arrival and the sack does not exist in the
game (fn 2 calls fn 21 with 992 + 993 set: the bag and the guards hidden) - old d22c_s06 is such a port save.

**Phenac PC basement glitchiness** (`models/MatAnim`, story61 lines): the room's main MObj (M1_pc_B1 material 3,
3612 indices, opaque: render mode 0x2012, no XLU) has an alpha track 0.2..1 (an irregular flicker) in its looping
material clip; the port made any part with alpha < 0.98 translucent, so the whole room went see-through to black and
back several times a second (measured: wall brightness 25..179 between pictures 6 frames apart; MatAnim off, or
kind-1 targets dropped: flat 179). Now in a room / static model (MA.ambient) an opaque part keeps its rest alpha
(HSD's opaque pass: no blend); the colour tracks and translucent parts are unchanged; posed models keep round 2's
rule. After: 175..179 (the strip pulses only). The same opaque alpha flicker exists in 9 more rooms (D1_garage_1F,
D1_garage_B2_2(+ev_2), D1_labo_B1 / B2 / B3, M4_subway_B3(+ev_1 / ev_2)). RECONSTRUCTED (not seen in Dolphin):
the opaque pass ignoring the MObj alpha; `MatAnim.OPAQUE_ALPHA61 = false` restores the old look.

**Checked, no port change**: Rui follows at once after the sack scene (c61m: she runs with Wes from the first push);
field music after CONTINUE in M1_out (front end -> CONTINUE -> YES, c61n): watercity (0x3) plays, playing true -
not reproduced; the only silent M1_out states are the script's own (991..995 and 999 + 1000 without 1001 ask
song 1 = null_bgm; after the FOLLY battle the music slot holds effect 0x44A, which Colo48.after restores - unverified);
Phenac stadium left door (state 999): planes 2 / 3 show 15259, rows 1 / 2 talk (20002 / 20004 ...), the receptionist
only welcomes (the challenge 2487 not open) - the user's "no text" not reproduced; the room without a native-31 loop
is S2_out_1 (no main at all, no warp leads in).
**Pyrite colosseum walk-in** (M2_enter_1F fn 9, c61p SPEED 1): Wes walks to (0.83, -3.17), door 37 opens, the walk
to -20.25 starts and N96(37, 2) closes the door at once - its collision object comes back (0x80116A78 ->
0x801CAA08(obj, 1) before the clip, so in the game too) and holds Wes for STALL = 1 s, then the port places him at
the target (a 17-unit jump). Rui, after her own walk, walks in place at (0.2, 8.8) while the loop is held. Not fixed:
how the game's character step (0x8010F320 -> 0x8010EFE4) lets Wes through the closing door is not read yet.

**Next**: the door-37 walk (above); Dolphin checks (truck after WILLIE, the S1_out truck, the TV wait, the
opaque-alpha rule) need a Dolphin save past the opening - none exists on D:.

| Piece | File | State |
|---|---|---|
| native 22 | `field/Name61.lua` (+1 line FieldScripts) | kinds 0 / 1 from scripts |
| opaque alpha | `models/MatAnim.lua` (story61 lines) | rooms only |
| tests | `tests/colosseum_round61_test.lua` | invented data |
| cache | none (73) | |

## Where round 60 left it (2026-12-18)

**Cache 73** (models r14 ZMode14: the per-material z mode / alpha test encoded at import): bumped 72 -> 73, full launcher
import from the disc in place under IMPORT_LOCK published as scratch_claude/colosseum/shared_cache73 (READY.txt).

**NEW GAME names Wes** (`front/Name60`, 1 line FrontEnd, 1 line Name31, 1 line FieldNames): the top menu's NEW GAME
(0x800210F0 state 5) runs 0x80029760(0, 0) after YES and before scene 0x3A0: window 0x6F (tiles, "Your name?", Wes's
character 0x00F70400 in element 3385), window 0x70 (NEW NAME over the kind's three defaults; a default -> sound 0x440 +
0x2EF6 YES / NO; NEW NAME -> sound 0x24 + the keyboard, NO there -> back to the list), fade out 0.5 s. The name is kept in
colosseum_names60.lua (a run file) and FieldNames.get reads it first, so every name code / summary / battle uses it.
Port additions: letters typed on a keyboard, Enter after typing = DONE, touch on rows / keys. Real app n60a (SPEED 1).
Not done: the partner's naming (M1_out fn 6 calls native 22 with kind 1 - the same screen, field side).

**The room loop's native 31 drives the pad and the follower** (FieldCutscene 3 places, Field 1 line): 0x8012EBD4 runs
the player's pad update (0x8012E7B8 -> 0x8012E388) and the partner (0x8012DE94); a scene the loop runs - with or without
32 / 33 - holds the loop, so Wes cannot move and Rui does not follow. The port moved Wes whenever no lock / talk was
open (Phenac's bridge scene M1_out fn 4 has no 32) and Rui followed only once her scene clip role was cleared (she froze
after fn 4 until a room change). Now: C:padOpen (the loop polled within 3 frames), the follower steps on 31.
Real app b60e (before: Rui frozen at -8,-235 after the scene) / b60f (after: she follows; 40 stick pushes while the
loop was held moved Wes 0.00).

**Rui runs** (Partner44 CODE60): 0x8012D7F0's step is 1.0 unit x frames; 0x8012CA84 passes that distance to the mover
0x801887D8, whose normalised speed (walk +0x34 / run +0x38) picks idle / walk / run (Path44's rule) - round 49's
"never runs" misread the 1.0 cap. b60f: she runs behind Wes across the stadium and Phenac.

**Native 131's mark** (`field/Spot60`, 1 line FieldCutscene, 1 line Field): 0x80181EB0 makes model 0x0F850400 (the
cache's bikkuri00), attaches it to the character, plays its clip and sound 0x47 - the port's white disc with "!" is gone.
RECONSTRUCTED: the attach point (over the head), drawn unlit, 1.2 s.

**Battle end one update later** (BattleApp DEFER_END60): "finish" and onDone no longer happen in one update, so Trans7's
1.0 s fade to black (0x801EFF4C) and the 0.5 s fade back run. **SaveAsync54 unhook** is safe with wrappers stacked on top.

**Checked, no port change**: the Stand TV (native 182 waits 3.0 s after the channel pick - 0x801CA200 loop, sdata2 3.0 /
the video rate; the port's wait is that, t60c: press -> TV on the same frame, the line after 3 s with the news on the
set); the Stand truck (S1_out collision object 10, x -43.6..1.5 z 36..62, runs fn 8: the grunts board and it drives
off, flag 986; Wes's spot after WILLIE (18, 35) is outside it, as in the code - not compared in Dolphin).

**Next**: the partner's name entry (native 22 kind 1, field side); Wes's scripted moves (goal C) and the Phenac PC
basement / stadium left door (user bugs 4 / 5) were not reached; field music after CONTINUE in M1_out (coordinator);
Dolphin comparisons for the truck and the TV.

| Piece | File | State |
|---|---|---|
| name entry | `front/Name60.lua` (+1 line FrontEnd, Name31, FieldNames) | kind 0 at NEW GAME |
| pad / follow on 31 | `field/FieldCutscene.lua` (story60 lines), `field/Field.lua` (1 line) | on |
| Rui speed | `field/Partner44.lua` (CODE60) | 1.0 / frame, clip by distance |
| mark | `field/Spot60.lua` | bikkuri00 + 0x47 |
| battle end | `battle/BattleApp.lua` (DEFER_END60) | Trans7 fades run |
| quit | `field/SaveAsync54.lua` | inert wrapper |
| cache | `init.lua` cacheVersion 73 | ZMode14 |
| tests | `tests/colosseum_round60_test.lua` | invented data |

## Where round 59 left it (2026-12-17)

**Cache 72** (fx r12 `Ptcl12Import`: colosseum_ptcl12.lua + 15 .gpt1 banks): full launcher import from the disc in place
under IMPORT_LOCK, published as scratch_claude/colosseum/shared_cache72 (READY.txt).

**Wes's walk / run clip froze in Agate** (user bug): M3_out's main loop calls native 33 (end of scene) every frame
outside any scene; the port's 33 stood Wes (role reset to idle, frame 0) every frame, the pad set run again the next
frame - the clip never advanced. 0x8012BBA8 only hands the clip back to the pad mover, so 33 now stands Wes only after
a 32 (a real scene end), with a scripted move / path, or with a scene clip on him (`field/FieldCutscene`, 1 line
"-- story59"). Real app at SPEED 1 (a59e): the run cycle plays in M3_out; Phenac / the PC rooms were already fine.

**The double-battle "hang"** was a port input bug: the double battle's target picker (`front/Target8`) returned
`self:nextChooser()` (nil) - the same A press fell through to BattleApp's handler and chose FIGHT for the NEXT
POKeMON (its command window skipped). The harness then reused the first slot's move index on the second slot's move
window; on a Shadow POKeMON (one usable move) that sat on a locked move for ever. Fixed (A consumed, "-- story59");
the harness's plan is now per chooser. Real app (d59c, Shadow YANMA in slot 2 by an aid): 8 doubles, slot 2's own
command window every turn (25 slot-2 choices incl. Hyper Mode CALLs), no stall.

**Walls58 coverage**: a static walker (Field:tryMove's rule on the cached collision, every object on, no NPCs) over
119 rooms (Phenac, Pyrite, Agate, the Under, Realgam, Outskirt, Snagem, Mt. Battle, the labs), reach from every entry
with one-sided vs the old two-sided walls, union over grid sizes 4-8: no room loses any place (0 old-only cells),
47 cells newly reachable in 3 rooms (D2_valley_1, M1_stadium_1F, M2_windmill_1F: the old push over-blocked narrow
gaps), no step crosses a triangle from behind except the scripted barriers (M2_out objects 26 / 28). Real app (w59b,
SPEED 6): Agate (cave, out, PC, shop, house A) and Phenac (out, PC, shop 1F / 2F, stadium, house A) doors all
passed. Walls58's "behind" counter never counted (hit's 2nd value) - fixed.

**Next**: the field camera module 0x80177A64 (types 0-8) for the subway-car ride (not started); a real-app walk of
the Under / Realgam rooms (the post-game save's world map has no D4_out entry - start from an Under checkpoint).

| Piece | File | State |
|---|---|---|
| native 33 | `field/FieldCutscene.lua` (1 line) | stands Wes only after 32 / a scripted move / a scene clip |
| target picker | `front/Target8.lua` (1 line) | A consumed |
| walls stat | `field/Walls58.lua` (1 line) | behind counted |
| cache | `init.lua` cacheVersion 72 | Ptcl12Import |
| tests | `tests/colosseum_round59_test.lua` | invented data |

## Where round 58 left it (2026-12-16)

**Walls stop from their front side only** (`field/Walls58`, 1 line each in FieldCollision / Field): start.dol's wall push
(0x8010E53C) tests a triangle only when the point is in front of it (plane distance >= 0): the face, then the edges
flagged in the attribute's upper half (bits 1 / 2 / 4), then corners between two flagged edges; push to radius +
0.0001, up to 10 times. The port's walls were two-sided with every edge solid. This was round 57's v57c stall:
M2_out's collision object 28 (on while 1027 is set and 1028 clear: the "Help me" barrier across Pyrite's plaza)
faces south - in the game it keeps Wes in after the kid's scene and lets him in from the north; the port shut it
both ways, so a save made after the scene (here the whiteout to the Outskirt Stand) could never reach the building
or the windmill again. Real app (v58c, same save): through in 12 s (the kid's line plays once at the plane).
COLOSSEUM+ rooms (rec.plusRoom) keep the two-sided push.

**The PC's SAVE asks** (`field/PcSave58`, 1 line FieldShop): 0x80038A0C's scene - window 0x28 (the save summary) and
"Would you like to save your progress?" (0x3C01) in the help line, YES / NO window 0x11 at (0x3C, 0x118) on YES; for
another game's card file (the card's player id differs and this game was never saved) "Overwrite current save
file?" (0x1B60) on NO, NO -> back to the first question. Real app at SPEED 1 (v58p): NO saves nothing, YES saves once,
the overwrite case by an aid (card id changed, game marked unsaved, undone after).

**Poison while walking played** (v58q / r / s, SPEED 1, aid: members poisoned with low HP): a tick every 4th 7-unit
step (1 HP each, sound 0x54, the red pulse: +17 red in the frame average), "UMBREON fainted!" etc. (17486) with
friendship 70 -> 65 (a Shadow below heart level 3 unchanged), then "WES whited out!" (17487), money 9076 -> 4538, the
party healed (HP / status / PP), the restart place (S1_shop_1F). Matches round 57's reading.

**Subway car camera**: fn 10 calls no camera native; the game's field camera module (0x80177A64, types 0..8, set by
0x80177A44 from the floor loaders 0x801123D4 / 0x80113B84) runs during the ride. The port's field camera is its own
orbit - the slab crossing follows from that. Not fixed: porting the field camera module is the real fix.

**Regression walk** (v58w, D4_out -> Pyrite, SPEED 6, intros SPEED 1): police, guild, heal, YANMA snagged, all ten
building battles won incl. ELIDI, roof -> 4F; nothing broken by the new walls. Two doubles (108, 124) hung at the cap
with the Shadow YANMA (Hyper Mode in 124) as the second slot - won on the retry; not diagnosed.

**Next**: the double-battle hang with a Shadow / Hyper Mode member in slot 2 (v58w 108 / 124); the field camera module
(0x80177A64 + its type setters) for the field / rides; regression to Agate (the
route past Pyrite's colosseum is not in the driver yet); the 13 Shadow POKeMON stay unpurified (user: skip).

| Piece | File | State |
|---|---|---|
| walls | `field/Walls58.lua` (+1 line `field/FieldCollision.lua`, +1 line `field/Field.lua`) | front side, flagged edges / corners |
| PC save | `field/PcSave58.lua` (+1 line `field/FieldShop.lua`) | 0x3C01 / 0x1B60 |
| docs | FORMATS "Round 58" (walls' side, Pyrite barrier, PC save scene, field camera) | |
| tests | `tests/colosseum_round58_test.lua` | invented data |
| cache | none (71) | |

## Where round 57 left it (2026-12-16)

**METAGROSS PURIFIED in play** (run on D:, kit scratch_claude/colosseum/r57, no aids): from m48d_s13 (post-game, Pyrite,
heart 7500 / 15000), METAGROSS leading: two Pyrite challenges (battles 177-184, 8 / 8 won; action 0 per battle -0.75,
three Hyper Mode CALLs -3 each, walking steps -0.75 per 257), 14 VIVID SCENT bought at Agate ($16,800) and used (-4.5
each) -> 0, the Relic Stone (SPEED 1, p57b: the gauge-empty summary, Celebi scene, purified summary) -> Lv 50 -> 53
with its stored EXP. Every gauge change logged (action / factor); a 257-step boundary filmed at SPEED 1. Left: the 13
Shadow POKeMON in the PC boxes of the late saves (SNEASEL, AIPOM, MURKROW, FORRETRESS, ARIADOS, GRANBULL, VIBRAVA,
RAIKOU, SUDOWOODO, DELIBIRD, SUICUNE, ABSOL, PLUSLE: 60-130 points each) - a long walk / scent grind, not started.

**Poison while walking** (`field/Poison57`, 1 line FieldScripts): 0x8012AD50 is a field step slot beside the heart
gauge's: every 4th step 1 HP off each poisoned member; fainted -> line 17486 + friendship event 7; nobody standing ->
17487, money halved, the party healed, Hyper Mode off, the restart place. The port had no field poison at all.

**Identified**: the 0x80375CC8 "pair list" is a lookup table; the order comes from a 32-message FIFO (0x801F0B00 posts
and runs the kind's +0x04 at once, 0x801F09D0 drains) - foe team first, as ported. 0x80034FB4 / 0x80033278 = the
e-Reader card menu (scene 0x393), not ported. The world map shows Pyrite by flag 1016, set only at D4_out (floor 102):
Phenac -> D4_out -> Pyrite (old checkpoints made with the list map lack it; the drivers now stop at D4_out).

**Subway car** (M4_subway_B2_1 fn 10, t4 / t5) played both ways: 64 / 63 (.., 0x700) make Wes a ghost for the walk
into / out of the car and restore him after (Bits53). **Regression walk** (c55d_s10, SPEED 6, intros SPEED 1): Phenac
-> D4_out -> Pyrite, guild, the building's 10 trainer battles (9 won, 1 lost -> whiteout healed HP + PP): foe-first
send-outs, Layout4 places, heals and saves as before; nothing broken found (details PROGRESS round 57).

**Next**: the PC's 13 Shadow POKeMON; the v57c walk stall in M2_out after the whiteout (see PROGRESS); M4_bottom_1F
fns 9 / 10's caller.

| Piece | File | State |
|---|---|---|
| field | `field/Poison57.lua` (+1 line `field/FieldScripts.lua`), `field/Heal54.lua` (comment) | poison steps, faint, whiteout |
| docs | FORMATS "Round 57" (message queue, step slots + poison, e-Reader heal callers, Pyrite marker) | |
| tests | `tests/colosseum_round57_test.lua` | invented data |
| cache | none (71) | |

## Where round 56 left it (2026-12-16)

**No save lost on quit** (`field/QuitFlush56`): LÖVE does not wait for love.threads at process end, so love.quit now
runs the running game's own quit (field + COLOSSEUM+), flushes both writers (SaveQueue42, PlusSaveAsync; cap 120 s,
a "SAVING..." frame) and stops/joins them; the crash handler flushes too. The + slot list (PlusMode.slots) flushes and
repairs each slot (SafeWrite55.recoverDir) before reading it; any file = USED (NEW GAME always asks), CONTINUE while
the field save loads; NEW GAME backs the slot up first (colosseum_plus/backup/slot<N>). The workers never fall back
to PhysFS's truncate-in-place write over an existing save. A failed FlushFileBuffers keeps the old save as .bak55.
Real app (D:, after the G: failure): close / BACK / crash all land both saves. ROAD told by NOTE_story56_to_road.txt.
Native 216 (1) cures poison (Field21.curePoison). Main-thread durable save: ~230 ms (worker path unchanged).

**Next**: METAGROSS's purification; a + battle in the app with Layout4.

## Where round 55 left it (2026-12-16)

**Save files are crash-safe** (`field/SafeWrite55`): every save write (SaveQueue42's worker AND the field's
main-thread save writes) goes .tmp55 -> flushed (FlushFileBuffers / fsync) -> read back and compared (a .lua save
must still compile) -> MoveFileExW(REPLACE_EXISTING | WRITE_THROUGH) on Windows / rename(2) elsewhere (atomic), or,
without FFI, old -> .bak55, .tmp55 -> name, .bak55 removed. Round 54's remove-then-rename is gone. ColosseumRuntime.boot
runs SafeWrite55.recoverAll() first (save root + colosseum_plus/slot*): a missing / empty / non-compiling save with a
.tmp55 / .bak55 / .tmp54 / .tmp5 is restored from the newest complete one; a fine save's leftovers are removed.
Fault injection (tests, invented data): a "kill" at each of the 5 + 7 steps of both protocols, then the recovery -
the save always loads (old bytes before the swap began, new after). Real app (own LOVE PID killed by
run_k55.ps1 at a logged step, then a second boot): k55b .bak protocol killed after old -> .bak55 (the save GONE on
disk) -> boot restored it from .tmp55 (money 8362 = the new save); k55d atomic protocol killed after the .tmp55 was
verified -> the save untouched (8361), .tmp55 removed; k55e (see PROGRESS). ROAD r5 told by note
(NOTE_story55_to_road5.txt): PlusSaveAsync's worker still removes then renames (its .tmp5 is already recovered at boot).

**The challenges' heals, from the scripts** (FORMATS "Round 55, WHERE THE CHALLENGES HEAL"): Phenac (M1_stadium_1F
fn 4), Pyrite (M2_enter_1F fn 4) and the Under (M4_enter_1F fn 4, M4_enter_B1 fn 10) heal between rounds (native
216); Realgam (D4_casino_colo fns 5-8) does NOT - its 216s are after round 4 (fn 11), after the next fight (fns 12 /
15) and before EVICE (fn 13); Mt. Battle heals after every won battle. Native 216 does nothing while flag 2222 is set
(Battle Mode's flag). The port already ran these scripts as they are; round 54's sentence that put D4_casino_colo
among the between-round heals was wrong (docs only). Played at SPEED 1 (h55a, the Under 349-352, 4 / 4): after round 2
UMBREON 141/226, after round 3 ESPEON 0/149 and SKARMORY 46/144 (h55a_b351_3_won_line.png), each healed (HP + PP) by
the 216 after the battle and again at the next round's top.

**Native 134 = the money** (0x801CA990; was unhandled = 0): the Pyrite and Under hotels' paid heal (M2_hotel_1F fn 5,
M4_hotel_B1) always said "not enough money". battle/Prize25 answers 134; 133 returns the new money as 0x801CA940 does.

**Layout4 for online co-op**: two trainers on the player's side (ColoCoopBattle's trainers[1] / [3]) get 0x801C3430's
per-row places - each 65 s out and 8 s aside of his own POKeMON (host's row = slot 1). Link battles already went
through Layout4 (LB.update -> BA.update). Checked in the app at SPEED 1 with Layout4 on: the Under's round-1 double
(b55a, a story double + a colosseum round: POKeMON at -+30 / 40, trainers 0 / +-65, foe first, each send-out shot
framing its POKeMON with the trainer behind the pair - sheets/b55a_layout4_double_sheet.png) and BATTLE NOW's DOUBLE
BATTLE (bn55b: NEBLEK's STARMIE / REGICE then RHYDON / MANECTRIC, the same places - sheets/bn55b_bm_double_sheet.png);
nothing found off (no Dolphin double capture to compare with). Round 54's bn54c covered a single. A + battle is
BattleApp.new + BA.update (PlusBattle has no placement of its own) - not run in the app this round.

**Phenac's challenge WON from the new-game route** (d23a_s45 -> c55b -> c55d, SPEED 6, intros SPEED 1, no aids):
M2_hotel_1F row 1 (fn 5: YES, 100 paid, native 83) healed the Lv 27-30 party; M2_out t9 -> M2_enter_1F row 2 (2523);
M2_out row 1 = CAIL, battle 95 WON in 6 turns (2464 set; his Shadow FURRET fainted, not snagged); world map ->
Phenac; M1_pc_1F row 4 heal; M1_stadium_1F row 3 (fn 7: menu, YES -> 2487, gate objects 5 / 6 out); walking into
fn 4's strip (61.83..89.26, -35.25..-33.2) starts the challenge: 216, rounds 37 / 38 / 39 / 40 (FLITZ, GREB, ADEL,
REWN; Lv 40-42) all won, a 216 after each, "Congratulations! You're the champion!" (message 23454), money 3164 ->
9076, next set flag 2836. Checkpoint c55d_s10 (scratch r55). The only snag was the driver's box radius (2 units
for a 2-unit strip: Wes stopped 0.2 outside) - BOXR in the kit, not a port bug. METAGROSS's purification: not
attempted.

**Next**: METAGROSS's purification; a + battle in the app with Layout4; ROAD r5 to adopt SafeWrite55 in
PlusSaveAsync (note); native 216's k = 1 states (0x80121B4C 3 / 4) are still a no-op.

| Piece | File | State |
|---|---|---|
| save | `field/SafeWrite55.lua`, `field/SaveQueue42.lua` ("-- story55": worker + main-thread writes), `ColosseumRuntime.lua` (1 line: boot recovery) | crash-safe swap + recovery |
| money | `battle/Prize25.lua` ("-- story55": native 134, 133's return) | hotels heal |
| layout | `battle/fx/Layout4.lua` ("-- story55": coopPlaces) | co-op trainers by their POKeMON |
| docs | FORMATS "Round 55, WHERE THE CHALLENGES HEAL" | round 54's Realgam sentence corrected |
| tests | `tests/colosseum_round55_test.lua` | invented data, fault injection |

## Where round 54 left it (2026-12-16)

**The field save's disk writes left the main thread** (`field/SaveAsync54`, SaveQueue42): every save through
SaveRules43 (automatic and explicit: after battles, purchases, heals, the held save, the PC's SAVE, native 223) runs
inside SaveQueue42.deferred - the files' bytes are built on the main thread as before and one worker writes them in
order. The worker now (1) writes with plain io.* into the proven save folder (.tmp + rename; love.filesystem.write's
flush holds PhysFS's global lock, so EVERY main-thread love.filesystem call waited for it: 5-11 s frames even with
the write on a thread), falling back to love.filesystem.write; (2) writes a file queued twice once, with its newest
bytes. A save file read while queued returns the queued bytes; getInfo sees it; a remove waits. Field quit flushes.
Measured in the real app (S1_shop_1F, busy shared disk, SPEED 4 harness, 6 saves each way): synchronous 4.2-20.0 s
per save (mean 9.1-12.5 s); queued 0.6-1.1 ms per save, the next 20 frames at most 17 ms, the queue empty at the next
flush; the six files byte-identical sync vs queued (s54a / s54b / s54c).

**PP comes back with every heal, as in the game** (`field/Heal54`): 0x8012086C (one POKeMON: HP, move PP with PP UPs,
held-item states) is what 0x801D0AFC (the party: natives 83 / 216, the whiteout) runs per member, and also Battle
Mode's team copy and the PC box's store functions. The port restored PP only at native 83 (Items51); native 216 (the
colosseum challenges between rounds, rest rooms, story heals) and the whiteout did not, Battle Mode copied the story
party's used PP, and the PC box did not heal. All fixed. Played (p54a, the Under 349-352, 4 / 4 won, SPEED 4): the
heal after the last round gave back UMBREON / ESPEON / SKARMORY / STANTLER / METAGROSS (two moves at 0) / MILTANK's
used PP; the party left at full PP. HM quest givers (Colosseum+) do not heal (user decision; not this file).

**BATTLE NOW in the app**: foe first (TYNAN's HERACROSS, then Wes's BLAZIKEN). Battle Mode did not install
battle/Flow52 (Round38 installs it with a room), so the lines came after each send-out; now (BattleMode5's installBattle,
one "-- story54" line) "PAREL sent out SWAMPERT!" goes up with the foe's throw, "Go! HERACROSS!" with Wes's, as in the
Dolphin capture; opening 11.04 s -> 7.85 s (bn54a / bn54b, SPEED 1).

**Phenac's challenge**: opened from the r22-r24 NEW-GAME playthrough's Pyrite save (d23a_s45: 1032 / 1033 / 2257 /
1043 clear): M2_out t9 (fn 31) -> M2_enter_1F row 2 (fn 6: 2523) -> M2_out row 1 (fn 7: CAIL, battle 95; 2464 when
won). Reached CAIL's battle twice and lost (that save's party: Lv 27-30, two fainted; the hotel row 1 did not
heal) - not opened yet.

**The battle layout from code**: battle/fx/Layout4 (MOVE FX r4's reading of 0x801C3430, opt-in until now) is ON:
trainers 65 s from the middle and 8 s aside of a single POKeMON (was 78 / 0 with the POKeMON 22 aside); the send-out
shots show WES behind-left of his POKeMON (bn54c). BA.TRAINER_Z stays 78 for the online battles' own placement.

**Next**: Phenac's challenge (train the d23a party, heal at the M2_hotel's 83 branch, win CAIL's 95), METAGROSS's
purification, the online battles (ColoLinkBattle / Coop) on Layout4's places.

| Piece | File | State |
|---|---|---|
| save | `field/SaveAsync54.lua` (2 lines `field/SaveRules43.lua`), `field/SaveQueue42.lua` ("-- story54": io worker, coalescing, queued bytes) | writes off the main thread |
| heal | `field/Heal54.lua` (+1 line `field/FieldScripts.lua`, 1 line `front/BattleMode5.lua`) | PP with every heal; PC box heals |
| battle mode | `front/BattleMode5.lua` (+1 line: Flow52) | the side's line with its throw |
| tests | `tests/colosseum_round54_test.lua` | invented data |
| layout | `battle/fx/Layout4.lua` (+1 line M.ON = true), `tests/colosseum_fx4_test.lua` (1 check) | trainers / POKeMON from 0x801C3430 |
| cache | 71 (FRONT r9 / r10 Front1Import v10 / v11, FX r11 Side11Import) | shared_cache71 |

## Where round 53 left it (2026-12-16)

**The intro's send-out order (correction of round 38)**: the battle's two teams are separate objects (kind 3 / 4,
sub-index 5 made first, then 4); the setup 0x8020D1FC fills team 4 from the battle row's entry 0 (controller 1, the
player) and team 5 from the entries after it (the foe); 0x801F7258 walks a team's trainers, not the battle's sides.
Dolphin's BATTLE NOW (fx round 9 capture) runs the foe's intro first ("sent out SHUCKLE!" and its send-out, then
"Go! LUDICOLO!"). Round 38's player-first reorder is off (`Intro38.DISABLE`); story and Battle Mode battles share
the intro code and the row-entry mapping (Battle Mode slot k -> row entry k, 0x8006A5FC). No import was needed: the
row entries' controllers were imported since round 18. Played: the Under's round-1 double (b53a, SPEED 1 intro):
"ESHAN sent out LEDIAN and ANORITH!" + both send-outs, then "Go! UMBREON and ESPEON!"; opening 28.95 s as before.

**Collision bits for scripted walks** (`field/Bits53`): the character step 0x8018E9B4 skips the other characters
(0x400), walls (0x100) and the floor (0x200) by the word +0x24 (0x700 at creation); 64 / 63 (.., 0x700) make Wes
and Rui ghosts around the UFO-disk boardings, the subway car and Phenac / the Under's lifts. Native 151 is NOT
"walls off" (round 8): it takes the character out of the field object list (others stop colliding with it).
Scripted walkers with 0x400 are now pushed out of the other characters' circles. Played (u53a, m48d_s13): the
F-DISK boarding at M4_out - 64 clears on Wes / Rui (143 ghost steps), both walk onto the disk inside its rail, ride,
63 restores (word 0x700 again).

**Rui's turn** (`field/Turn53`): native 165 only arms a turn (+0x22 / +0x40); a walking character's step re-aims
it every frame (0x8018524C), so a 165 given while Rui still walks after Wes is replaced and she keeps facing her
way (what D4_tower_2F fn 4 showed); the port used to pause her follow until the turn was done. Now the follow step
runs first and drops the turn when it moved her.

Not done: Phenac's challenge from a NEW GAME (needs a new-game playthrough to Phenac; no checkpoint has 2523 /
1043 in the needed state), METAGROSS's purification (its gauge is 7425 in every late checkpoint - a long grind of
walks / battles / scents), the BATTLE NOW order in the app (the same code path as the story battle checked).

| Piece | File | State |
|---|---|---|
| battle | `battle/Intro38.lua` (header + `M.DISABLE`) | foe's team first |
| field | `field/Bits53.lua`, `field/Turn53.lua` (+1 line `field/FieldScripts.lua`, 4 lines `field/FieldCutscene.lua`) | collision bits, 151, partner turn |
| tests | `tests/colosseum_round53_test.lua` | invented data |
| cache | none (70) | FRONT r9's Front1Import v10 is on disk without a cache bump (front7 test still expects 9) |

## Where round 52 left it (2026-12-16)

**Colosseum+ r10's three vanilla findings, checked against start.dol** (FORMATS "Round 52" bullets):

* **Pyrite's lift (M2_building_1F)**: KAI (row 2, thief_f_b1 at 143, -4) stands in front of the lift corridor; the
  way past her is a ~1-unit lane between her circle (radius 4 + Wes's 4 = 8) and the wall at x 155. The game's
  numbers are the same (object list radius = character table +0x18, sum of the two; walls from the front with the
  same radius; characters tested before walls), so the lane is the game's own - not a port bug. Walked with keys
  (round 49's route, r52 a1 below) - a path planner needs via points.
* **M4_out_2 / flag 2574**: the room's setup sets 2574 on entry; the room is reached by M4_enter_1F's lift (144).
  No checkpoint had taken that lift. Played (u52a/b/c): lift up -> 2574 set -> the world map has 8 markers (7
  before) and travels Phenac -> THE UNDER. Not a port bug. Picking Pyrite from M4_out_2 is no journey (WorldMap
  M.SAME 0x7A / 0x0F, from code).
* **The player's send-out ~8 s**: 6.85 s of it is the double send-out run (MOVE FX r9's waits, as 0x8020CE38 runs
  both POKeMON in turn), the rest was the "Go!" line queued AFTER the run (typed + 1.1 s hold). `battle/Flow52`
  shows each side's line when its send-out starts (0x8020CFE0 r9 = 1 between the THROW's start and its wait).
  Measured at SPEED 1 (b52a before / b52b after, a double battle): "wants" -> command 17.25 s -> 13.84 s; the
  player's side (start of the send-out -> the foe's) 8.42 s -> 6.82 s, the line typed during the throw.
* **Natives 63 / 64** were swapped in FieldScene8 and Round51 (63 = SET 0x8018C7C8, 64 = CLEAR 0x8018C69C), and bit
  0x20 never shows a row (the talk TURN bit). Both fixed; FieldScene8.shownByBits answers false
  (`S8.R52_POLARITY = false` = the old reading).
* **Wes turning in NPC-started scenes**: 165 / 181 toward a row the script shows LATER found no actor (hidden rows
  are not in Field.npcs) and did nothing. `field/Face52` aims at the row's placement. Played D4_tower_2F fn 4
  (w52b before: Wes facing -66 for 80 frames; w52c after: turns to -137.5, head look mode 2).
* **The trainer AI reads no held items** (no AI-range call of the held item getters / field 0xCC).

Cache **70** (MODELS r13's skinned instance copies; shared_cache70).

| Piece | File | State |
|---|---|---|
| battle | `battle/Flow52.lua` (+1 line `field/Round38.lua`) | the side's line goes up with its THROW |
| field | `field/Face52.lua` (+1 line `field/FieldScripts.lua`) | 165 / 181 at a row not placed yet |
| field | `field/FieldScene8.lua` (4 lines), `field/Round51.lua` (2 lines) | 63 sets / 64 clears; 0x20 no longer shows |
| tests | `tests/colosseum_round52_test.lua`, `tests/colosseum_round8_test.lua` (the 63 / 64 checks) | invented data |
| cache | `init.lua` 69 -> 70 | models r13 |

**Not done (round 53)**: Phenac's challenge from a NEW GAME, METAGROSS's purification; Dolphin's BATTLE NOW sends the
foe's side first - which side is side 0 for a Battle Mode row needs the battle row's trainer entry controllers
imported (Intro38 orders by the player always); Rui did not turn in D4_tower_2F fn 4 (her facing stayed -155:
close to the bearing, or her follow code overrides turnTo - check); 64 / 63 (.., 0x700) on Wes / Rui (collision off
for scripted walks) is not ported; the Realgam domes' fn 5 (165 / 181 in an A-press talk) not re-played.

## Where round 51 left it (2026-12-16)

**Three user bugs, from start.dol** (FORMATS "Round 51" bullets):

* **Rui's rescue** (M1_out fn 6): the scene hides the bag (row 0) and shows row 1 = Rui (hizuki_b2) at its spot, then
  clip 2 once (her coming out, 40 frames) and clip 1. The port created a shown row's actor only after the VM's step,
  so the clip, its wait and the following natives found nothing and she appeared standing. `field/Round51`: a row
  shown outside the setup is placed in the same step (the game's characters always exist; native 50 flips a flag).
  Played (r51a): clip 2 plays at the bag's spot, then "Phew!". NOTE: the scripts hide the bag on the camera cut; no
  bag mesh is part of hizuki_b2 (its 4 materials / 2 textures are Rui's) - what the port shows now is the script's
  order; a Dolphin compare would settle whether the game shows more.
* **Seated people stood up when talked to** (the Outskirt Stand diner = the train car, S1_shop_1F fn 6: 67 then 66):
  natives 65 / 66 / 67 / 181 are HEAD looks (0x80188F78 / 0x80188CA0 / 0x80188AF4 / 0x80188FA0), not "stand" /
  body turns. The talk rule is native 54's: the character flag word from the REL row's byte 1 (0x10 look, 0x20 turn,
  0x40 turn back); neither = the speaker does not move. The A press turns the PLAYER (0x8012C0B4 -> native 164), not
  the NPC; the talk's end runs native 55's rule. Played before (t51b: the counter man stands) / after (t51c: he
  stays on his stool, turns to Wes and back; the booth customers turn their heads only).
* **Wes turning / looks**: the A press turns Wes to the character; native 164 (body turn to a point, no handler
  before) ported; 165 stays the body turn; 181 on Wes is a head look; a following Rui looks at Wes (126), rows with
  byte-0 bit 5 watch Wes from their placement. `field/Look51` turns the head joint (character table +0x09, limits
  +0x1C, Round51Import) inside the skeleton's palette step. RECONSTRUCTED: the head's turn speed, the target's eye
  height, the aim as yaw / pitch on top of the clip; the speaker's turn rate. NOT seen in play: an NPC-initiated
  talk scene with Wes's 165 / 181 (e.g. D4_tower_2F fn 4) - next round.
* **King's Rock** reads the move row's +0x0B from the disc (Round51Import; 131 of 354 moves; Held50 falls back to the
  effect list on older caches).
* Conflict to settle: FieldScene8 reads character bit 0x20 (natives 63 / 64) as "shown"; in the game 0x20 is the
  talk TURN bit (Round51 keeps its own word; FieldScene8's show rule untouched).

Cache **69** (Round51Import; shared_cache69).

| Piece | File | State |
|---|---|---|
| field | `field/Round51.lua` (+1 line `field/FieldScripts.lua`) | shown rows now, talk 54 / 55 / A press, 164, look natives |
| field | `field/Look51.lua` | head look (Skeleton._palette / FieldActor.draw hooks) |
| import | `Round51Import.lua` (+1 line `FieldImport.lua`), `init.lua` 68 -> 69 | head joint + limits, King's Rock byte |
| battle | `battle/Held50.lua` (3 lines) | King's Rock from the byte |
| tests | `tests/colosseum_round51_test.lua` | invented data |

**Next (round 52)**: Wes's 165 / 181 in an NPC-initiated scene in play (D4_tower_2F fn 4, Realgam domes fn 5); the
player's / partner's own flag words as speakers; the head-look speed from 0x800EE2C8; Phenac's challenge from a new
game (d22c checkpoints now load in r51's kit); the trainer AI's item reads; METAGROSS's purification.

## Where round 50 left it (2026-12-16)

**Held items work in battle** (user: "Fix held items."). Colosseum's battle item code is Gen 3's (Ruby / Sapphire)
hold-effect engine (FORMATS "Held items in battle"): the battler's item / hold effect / parameter getters, the
"normal" item check 0x8022BE2C (jump table over effects 0..0x2B), King's Rock / Shell Bell after a hit, Focus Band,
the evasion items, the critical stage, the damage's stat multipliers (17-pair type table, Choice Band, the species
items), Choice Band's move lock, White Herb on entry, Exp. Share / Lucky Egg. `battle/Held50` wraps the rules
(R.newMon / damage / hits / speed / hurt / act / turn / the end-of-turn seam) and plays the berry sequence
wzx_kinomi_status before each item line. Hold effects and parameters come from the cache's item rows (no new import).
The Shadow rule (a Hyper Mode Shadow POKeMON "tried to use its item ... didn't know how", lines 30481 / 30482) was
already ported by Hyper45 and is now reachable. Smoke Ball works in Colosseum+ wild battles (PlusCatch.run).
RECONSTRUCTED: King's Rock's move list (the moves' flag byte is not in the cache), Quick Claw's roll per POKeMON,
Macho Brace's speed, where the after-hit check runs.

**The "??" by names (user bug)**: message 0xD67 / 0xD68 hold a colour code 0xFFFF 0x08 with FOUR argument bytes;
MsgTable read none. Fixed in MsgTable (cache 67) + front/Gender50 (repairs older caches' text at draw, draws the sign
in the message's colour): party, summary (now also the sign box and the held item's name), Battle Mode team pages.
Egg party slots hide the "Lv" label and the HP frame.

**Native 51's clips** play at 0.5 a tick (0x8018B76C) and end at the clip's end frame (FieldCutscene, was 1 a tick and
one frame early).

Cache **66** (DEX r2's EggImport; shared_cache66) and **67** (MsgTable; shared_cache67).

| Piece | File | State |
|---|---|---|
| battle | `battle/Held50.lua` (+1 line `field/FieldScripts.lua`, +1 line `front/BattleMode5.lua`) | held items from code |
| text | `MsgTable.lua` (2 lines), `front/Gender50.lua`, 1 line `field/GameWindows.lua` | colour code, gender signs |
| front | `front/Party4.lua` (3 lines), `front/BattleMode6.lua` (1), `field/FieldPartyActions.lua` (2) | signs, egg slot, summary item |
| field | `field/FieldCutscene.lua` (2 lines) | native 51 rate 0.5 / end frame |
| tests | `tests/colosseum_round50_test.lua` | invented data |

**Next (round 51)**: the trainer AI's item reads (Gen 3 AI scripts), King's Rock's move flag (import the move rows'
flag bytes), Cleanse Tag in Colosseum+ wild encounters, Phenac's challenge from a new game, METAGROSS's purification,
the look-at-Wes flag + Rui's head turn, re-checking more native-51 scenes.

## Where round 49 left it (2026-12-16)

**The round card shows.** Round 48's "drawn but invisible" card was culled: Colo48 draws the kind-11 card after
BattleApp has put its 3D canvas on the screen, and CmdlMesh's GX cull mapping is the canvas one (flipY -1) - on the
screen it is the other way round, so the card's back-face cull (MObj cull 2) removed its front. Colo48 now swaps the
mapping for that draw only; then, as The Under's cards still took the screen pass's state (no shadow band,
no round line), the cards are drawn into a canvas of their own with the graphics frame set aside (`Colo48.OWN_CANVAS`). The card's materials and .cman (dumped: a clear quad, a black shadow band at alpha 0.6,
the gold name at alpha 1, fading from frame ~150 of 199 at 0.5 a tick = 6.6 s) were right all along. The four cards
(BATTLE 1 / BATTLE 2 / SEMIFINAL / FINAL) + the second BATTLE 1 card, standalone frame sheets
`scratch r49/shots_card/fix_sheet.png`; in play see PROGRESS round 49.

**The colosseum's name**: no kind-4 event number maps to a wzx_colo_name_* archive; the name in play is the fly-over
sequence's own kind-11 card ("PYRITE COLOSSEUM" above the round card, `r49/shots_app/m49a_b173_intro_sheet.png`).

**The rest of the presentation step, from code** (FORMATS "The presentation step's other parts"): the random
entrance pick plays inside the fly-over block with no line (round 48 had it after the music with line 0x766D); the
trainer's own pre-battle line (+0x24) plays over wzx_intro_zako (sequence 0x5F) - Battle19's plain pre-line message
is replaced by it; after the music the line-0x766D entrance plays the TRAINER'S OWN sequence (+0x0C, EVICE 101), else
0x5F; the battle music's third case (the trainers' class songs) is ported. EV gain from the disc's species yields
(battle/Ev49, Gen 3 caps reconstructed). Rui steers to the newest trail point she can walk to straight and walks only
(the stick cap 1.0) - models r9's proposal in Partner44.

**UFO / ride bug (user)**: Wes and Rui "invisible at the next stop" - native 168 (end a ride) was answered by
FieldScene8's round-8 "stand" handler in the scripts' table, so models/Ride9's own 168 never ran; the riders stayed
on the UFO's joint and the stop's native 59 placed them relative to it (off the floor, out of view). One anchored
"-- r49" line in FieldScene8 ends the ride. In play: F-DISK there + back, R-DISK there + back all pass.

**Phenac Stadium's challenge cannot open on any save since round 25**: value 2464 is set only by M2_out fn 7's
battle (95 / 96) when 2523 is set and 1043 clear; 2523 is set only by an M2_enter_1F talk gated on 1032 / 1033 /
2257 clear. Every checkpoint since then has 1043 / 1032 / 1033 / 2257 set and 2523 never set - only a new game can
open it (the post-game save cannot).

Cache **62** (FX r7's Fx7Import + Round49Import), shared_cache62; **63** (FRONT r7's Front1Import v9), shared_cache63.
In play (m49a, real keys, no aids): Pyrite 173-176 and The Under 345-348 all won (8 / 8).

| Piece | File | State |
|---|---|---|
| import | `Round49Import.lua` (+ 1 line in `FieldImport.lua`), `init.lua` 61 -> 62 -> 63 | trainer +0x0C / class, class songs, zako number, species EV yields |
| battle | `battle/Colo48.lua` (r49 parts) | card cull on the screen pass, entrance pick in the fly-over, zako + line, own entrance, class songs |
| battle | `battle/Ev49.lua`, `field/Round49.lua` (+ 1 line in `FieldScripts.lua`) | EV gain |
| fix | `field/FieldScene8.lua` (1 line) | native 168 ends a ride (UFO / lifts / truck) |
| field | `field/Partner44.lua` | newest clear trail point, walk only |
| tests | `tests/colosseum_round49_test.lua` | invented data |

**Next (round 50)**: Cmd4's own kind-11 overlays (Sandstorm / Sunny Day, FX) go through the same screen pass - check
them for the cull; Phenac's challenge from a new game; METAGROSS's purification; the look-at-Wes flag (0x80188F78 is a character lookup, the head turn
not found yet); the game's own EV code.

## Where round 48 left it (2026-12-16)

**User question: were the colosseum battles' FIRST ROUND / SEMIFINAL / FINAL and cameras fixed from the ROM?**
Not before round 48: only Realgam's room-script scenes (native 97's lifts / gates, Colo45) were ported; the
presentation that EVERY other story challenge gets (Phenac Stadium, Pyrite, The Under, Mt. Battle's crater) lives
in the BATTLE, not in the room scripts, and was missing. Round 48 found and ported it from start.dol's battle phase
0x8020C15C (FORMATS "The colosseum challenges' presentation in battle"): the crowd loop at the battle start, the
colosseum's FLY-OVER camera (wzx_colo_intro_<arena>, the field row's +0x08) played together with the ROUND'S NAME
(wzx_battle_name_01 / 02 / semi / final `_scenario`, the battle row's +0x14 - a camera-front card model with a
material animation and the announcer's sound), A to skip, the TRAINER ENTRANCE camera (wzx_trainer_enter_a..e at
random, the kind row's +0x17, with the trainer's line) and the battle's MUSIC (round songs 0x1A / 0x17 / 0x18, the
final's 0x3F8). Battle Mode's "Battle N / Semifinal / Final" texts are Battle Mode's only. The credits floor's Main
was misread in round 46: after the save question the game changes floor to S1_shop_1F (native 95's function), it
does not go to the title - the post-game starts at the Outskirt Stand (Ending48); round 47's "flag 1143 missing"
was a checkpoint taken after CONTINUE had run the casino's post-game reset. Two-turn moves now charge on their
first turn (Charge48). Cache **58** (FRONT r6's Front1Import v7), **59** (Round48Import) and **60** (the final bump for MODELS r10's BumpTObj10), all shared (shared_cache58 / 59 / 60).

**Open: the round card is drawn but not seen.** The round's name is a kind-11 camera-front card (40 x 30, five joints, a
.cman material animation, no joint animation). Colo48 draws it over the view while its material clips run (HUD in
play: `cards 2 draws 162 err -`, run m48e) but nothing shows in the pictures - most likely its material's rest
alpha / colour (the card fades in through the .cman) or the overlay matrix; Cmd4's own kind-11 overlay has the
same path. Next round: dump the card's material and .cman tracks in the real app and fix the draw.

| Piece | File | State |
|---|---|---|
| import | `Round48Import.lua` (+ 1 line in `FieldImport.lua`), `init.lua` 57 -> 58 -> 59 -> 60 | battle rows' +0x14, field rows' +0x08 / +0x0C / +0x10, kind rows' +0x17, the entrance list |
| run time | `field/Round48.lua` (+ 1 line in `FieldScripts.lua`) | installs the pieces below |
| battle | `battle/Colo48.lua` | crowd, fly-over + round card (A skips, fade), trainer entrance + line, battle music, music back after |
| run time | `field/Ending48.lua` | after the question: restart place 2 / 1 / 1, floor change to S1_shop_1F entry 1, YES saved on arrival |
| battle | `battle/Charge48.lua` | two-turn moves (effects 39 / 75 / 145 / 151 / 155): charge turn (event.charge), forced second turn, Fly / Dig out of reach |
| tests | `tests/colosseum_round48_test.lua` | invented data: the plan, the parts / skip / music, the floor change + arrival save, a two-turn move |

**Next (round 49)**: the round card's visibility (above); Phenac Stadium's challenge (opens with value 2464, set by an M2_out talk) and The Under's in
play if round 48's run did not reach them; the colosseum name cards (wzx_colo_name_*) - where the game plays them
is not found (Battle Mode?); wzx_intro_zako (trainer field 8); the trainers' own song (0x8020DD80's third case);
Skull Bash's defense rise, the moves that hit Fly / Dig, the command menu skipped on the second turn; METAGROSS's
purification, EV gain, look-at-Wes / Rui's head.

## Where round 47 left it (2026-12-15)

Round 47 reached **THE ENDING IN PLAY**: EVICE (battle 441, Shadow TYRANITAR + five Lv60-61) WON three
times from the same pre-casino checkpoint (k47e 22 turns, k47f 21, k47g 15; real keys, no fixed seed),
the casino's closing scene, the staffroll movie (Ending45), the save question (Ending46), the title,
the front end's menu and CONTINUE - all in the real app. Pictures: `k47e_b441_13_won_line.png`
("WES defeated EVICE!"), `k47f_end_01..13_credits.png` (staffroll frames), `k47f_end_15_question.png`
(YES / NO), `k47f_end_16_question.png` (the title), `k47f_end_17_question.png` (the menu),
`k47f_end_20_question.png` (CONTINUE's file panel), `k47g_post_04.png` (after CONTINUE).
Two things made EVICE winnable: the battle player plays to WIN (WIN47, scratch) and the port's battle
now lets the player use REVIVEs and X items (Items47); the party was trained in nine Pyrite challenges
(36 / 36 won), MILTANK and SKARMORY were purified at the Relic Stone in play (VIVID SCENTs from Agate's
mart; Relic46's scene in real play: `k47c_relic_08_seqs.png`, `k47c_043_relic_line05_17614.png`).
Cache **56** imported first (61 s, shared_cache56) and **57** at the end (one bump for FRONT r4 / r5:
Front1Import v5 / v6 and FX r4 / r5: Fx4Import v1 / v2; shared_cache57).

| Piece | File | State |
|---|---|---|
| battle | `battle/Items47.lua` | the player's REVIVE (effect row revive bit, 254 = half) on a fainted member and X items (kind 5, straight to the user) through Battle26AI.useful / useItem |
| battle | `battle/Stats47.lua` | a member's six stats from its record (IVs / EVs / nature / level): battle start, level-up, write-back, the summary's INFO page (Shadow page included) |
| run time | `field/Round47.lua` (+ 1 line in `FieldScripts.lua`) | installs the two |
| fix | `field/Summary45.lua` | round 15's nature line kept off window 0x55 (it leaked the hidden nature once Nature46 fixed Shadow members' natures) |
| fix | `field/Ending46.lua` | YES after the credits saves through SaveRules43.explicit (in play the save was held by the casino's scene and dropped) |
| tests | `tests/colosseum_round47_test.lua` | invented data: item kinds, the bag list, revive / X item use, the stat formula, refresh, the explicit save |

**Decisions taken in round 47**

* **SHADOW RUSH is neutral from code**: start.dol's type function 0x802274F0 skips moves 0xA5 (Struggle)
  and 0x164 (Shadow Rush) - the port's typeless rule (Battle20) stays.
* **A member's stats are the Gen 3 formula over its own record** (Battle20.statsFor, the formula used for
  trainers, Evo30, Relic29); the battle's level-up and the player's side no longer use IV 15 / EV 0. HP
  keeps the stored maximum until the next level-up recomputes it. EVs are still never gained (the
  species' EV yields are not imported).
* **The X item goes straight to the user** (no party page; RECONSTRUCTED, not traced in the menu code).

**Post-game (goal 2, first look)**: after the save question the port goes to the title; CONTINUE loads
the after-credits save in D4_casino_colo with flag 0x478 (1144) set - and the room's setup (fn 2: N81(1144)
and N81(1143) -> clears 1141..1143, then a different branch) is NOT taken: flag 1143 (set by fn 13 right
before native 95 to the credits floor) is missing from the save, so EVICE's pre-battle scene plays again
(`k47g_post_04.png`). Next: why 1143 is not in the save (the flag write vs the YES save's timing), and the
save-area words 5 / 7 / 8 the credits Main writes (the post-game spawn) - RECONSTRUCTED today as one
"cleared" mark.

**Next (round 48)**: the post-game CONTINUE (above), then Mt. Battle / Realgam post-game and the missed
Shadow POKeMON (TYRANITAR was KO'd in all three wins: the player still sometimes aims at the Shadow foe
the turn a new foe comes out - see the r47 notes); METAGROSS's purification (heart 7800, ~18 VIVID
SCENTs); EV gain from the species rows; two-turn moves' charge turn as its own turn (FX r5's
`event.charge`); BattleApp positions onto fx/Layout4 (see the report); the look-at-Wes flag + Rui's
head turn, battle mode +0x76, the DNA lock's 3D panel, the tower lift's sound (not started).

## Where round 46 left it (2026-12-15)

Round 46 moved the **Relic Stone's purification scene** to the top (user bug: only the lines
showed) and ported it from code: after native 194's party pick the game fades out, pushes the
relic FLOOR (`<room>_rl`, a floor with no script whose native Main runs the scene), makes the
member's POKeMON model at the origin and plays FOUR battle-event sequences on it one after another
(wzx_relive_celebi_appear, wzx_relive_celebi_trail, wzx_relive_main, wzx_hiduki_look_f on the USA
disc: CELEBI's model, its particle banks, the colours, the sounds 0x47F / 0x480 / 0x481, each
sequence's own camera animation through the battle camera's sequence branch, the head's motion on
the POKeMON), then round 29's purification lines over that stage, fade out and back to the field.
Proved in the real app (run j46b, a labelled aid: MILTANK's heart counter set to 0 because no
member's gauge is at 0 on the story checkpoints; that run's saves are not used for the story):
`j46b_relic_01.png` .. `j46b_relic_80.png`. Also from code: **a trainer POKeMON's personality**
(the builder 0x801F9F78 and the personality loop 0x80124410 - the nature-255 rule is the code's:
no stored nature, the drawn personality's), the **credits floor's Main** (the save question
0x444C, then the title). Cache **54** (the coordinator's; re-imported first, 99 s, published as
shared_cache54) and **55** (Round46Import: the relic floor's camera and the two sequence lists;
165 s, published as shared_cache55), both under the shared import lock.

| Piece | File | State |
|---|---|---|
| import | `Round46Import.lua` (+ 1 line in `FieldImport.lua`), `init.lua` 54 -> 55 | the relic floor, its Main's two sequence lists (kind 4 -> wzx archive ids), its still camera |
| run time | `field/Round46.lua` (+ 1 line in `FieldScripts.lua`) | installs the pieces below |
| run time | `field/Relic46.lua` | the relic scene around Relic29.run: fades, stage, POKeMON, sequences (SeqPlayer1 + BattleCam36 shots), lines, back |
| battle | `battle/Nature46.lua` | the builder's personality loop for foes (gender / nature / shiny rules), kept at the snag; old members' nature fixed BEFORE the battle's stats |
| run time | `field/Ending46.lua` | after the credits: flag 0x478, the save question (YES = the field's save), the front end's title |
| tests | `tests/colosseum_round46_test.lua` | invented data: the loop's rules, the Main's list reader on a made-up DOL, the scene's phases |

**Decisions taken in round 46**

* **The relic scene is the relic floor plus four sequences, not a scene of its own**: the `_rl`
  archive's REL holds no code (a two-word loader record); the scene code is start.dol's
  (0x8025DD14 .. 0x8025F2C0). The port draws it over the field (the field keeps running under it,
  as Event34 does for event rooms).
* **The camera during the scene is each sequence's camera animation** (the battle camera's
  sequence branch with the POKeMON as the handler); the floor's still camera only shows before
  the first sequence.
* **There is no "door is open" notice**: the step code (0x801ED3B8) only counts steps and changes
  the heart every 256; the open door shows as the summary's level-0 heart line.
* **Nature 255 is the code's rule now** (Nature46): round 45's pid % 25 stays as Hyper45's
  fallback for members without a personality, but Nature46 runs first and fixes them before the
  battle's stats are computed (the "recomputed stats").

**Story (real keys, no fixed seed, no teleports, no story / stat / item edits; healing only where the
game heals).** From h45f_s06: the party reordered by the field menu's SWITCH (new route token) so
the weak members lead and share the EXP; three Pyrite Colosseum challenges won 12 / 12 (185-188,
173-176, 177-180) and a fourth (181-184) 4 / 4; ULTRA / TIMER BALLs from the Outskirt Stand (mart 2:
the only one selling them on the way), HYPER POTIONs / REVIVEs from Pyrite. Realgam again:
**NASCOUR (439) WON in 14 turns and Shadow METAGROSS SNAGGED** (ULTRA BALL, `i46c_b439_1_gotcha.png`);
**EVICE (441: Shadow TYRANITAR Lv55 + SALAMENCE / MACHAMP / SCIZOR / SLAKING / SLOWKING Lv60-61)
LOST twice** (16 and 14 turns; TYRANITAR not snagged: three TIMER BALLs and an ULTRA BALL missed in
the first). The party at the end: UMBREON 62, METAGROSS 50 (Shadow), MILTANK 48 (Shadow), SKARMORY 47
(Shadow), STANTLER 46, ESPEON 46 (MEGANIUM 45 in the PC) - too weak for EVICE's Lv60-61. The ending
was NOT reached in play; after the credits (Ending46) is harness-checked only. NASCOUR's walk-in was
seen with Colo45 in the real app (`i46c_scene_01.png` .. `_36.png`: he walks in from his gate now).
Aid: one LABELLED aid, only in the relic-scene proof runs j46a / j46b (MILTANK's heart counter set to
0); those runs' saves were not used. Unintended: the after-credits harness (run e46) used the
launcher steps, which re-ran the cache-55 import once WITHOUT the shared import lock (no other
import was running; the same version was written).

**Next (round 47)**: EVICE needs a stronger party - more Pyrite challenges with the weak members
leading (about +1-2 levels a lead per challenge), Mt. Battle, purify METAGROSS / SKARMORY / MILTANK
when their gauges reach 0 (Relic46 now shows the scene); then EVICE, the ending and the credits in
play (Ending45 + Ending46: save question, title). The battle player wastes turns on the Shadow foe
in a double (half damage, no KO) while the partner foe KOs the party - weigh the snag against the
battle. The YES / NO window's two lines were empty on the first frame of the after-credits
question (`r46_end_03_yesno.png`, taken two frames after it opened - check later frames). Still
open: the look-at-Wes flag + Rui's head turn, battle mode +0x76, the DNA lock's 3D panel, the
tower lift's sound, the stats on the Shadow info page.

## Where round 45 left it (2026-12-15)

Round 45 took three user requests on top of its goals: **Hyper Mode / CALL / the send-out heart
drop as start.dol does them**, **the colosseums' round presentation** (cutscenes between rounds)
and the round's own list (items in battle, the party, NASCOUR / EVICE / the ending, the heart
gauge on the summary, scents). From code: the summary's Shadow page (window 0x55, the gauge's
five segments, the heart line, the hidden nature), the scents (heart action 4), Hyper Mode's entry
before the move, its self-cure, its end-of-turn line, its outcomes 6 / 7, its critical-hit roll,
CALL's whole rule, the send-out drop on EVERY send-out, Hyper Mode kept on the member after the
battle, native 97's character part (lifts / gates in the colosseums), a path given to a row the
frame it is shown (NASCOUR stood at his gate), the credits floor (native 95 to the floor whose Pre
opens movie/staffroll.thp). Cache **51** (Round45Import; re-imported in the real launcher, 531 s), **52** (+ the credits floor; 317 s) and **53** (one final bump for MODELS' follow-up import change; re-imported).
The battle player drives the battle bag's USE page (Bag2) by keys. Story: the Pyrite Colosseum
challenge (battles 173-176) won for money (584 -> 6980), 5 HYPER POTIONs bought, NASCOUR again
(lost again), two more Pyrite challenges (177-180, 181-184) won (money 13,778); Hyper Mode,
its end-of-turn line and CALL seen in a real battle once the snagged members' nature bug was
fixed (every snagged member carried nature 255: Hyper Mode could never start); STANTLER's gauge
reached 0 and it was PURIFIED at the Relic Stone in play (Lv43 -> 45). EVICE and the ending were
NOT reached; the credits piece is checked by a harness call only. `PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| import | `Round45Import.lua` (+ 1 line in `FieldImport.lua`), `init.lua` 50 -> 51 -> 52 -> 53 | staffroll.thp in parts, the scent rows, CALL chances per heart level, Hyper Mode sequence archives, the credits floor / song |
| run time | `field/Round45.lua` (+ 1 line in `FieldScripts.lua`) | installs the pieces below |
| run time | `field/Summary45.lua` | a Shadow member's info page = window 0x55: five-segment gauge, heart line, nature hidden below level 3 |
| run time | `field/Scent45.lua` | the scents from the bag: lines, Hyper Mode cleared, heart action 4 x the item's factor |
| battle | `battle/Hyper45.lua` | Hyper Mode entry / self-cure / end-of-turn line / outcomes / crit, CALL, the send-out drop per send-out, sequences kind 0-3, Hyper Mode on the member |
| run time | `field/Colo45.lua` | native 97 modes 0x20 / 1 / 2 (character rides / steps through the set's joint), held paths for rows shown the same frame |
| run time | `field/Ending45.lua` | native 95 to the credits floor plays movie/staffroll.thp + the credits song |
| tests | `tests/colosseum_round45_test.lua` | invented data: gauge widths, CALL rule, outcomes, scent, Colo45 joints / placement |

**Decisions taken in round 45**

* **The gauge's partial segment is the code's single-precision arithmetic** (a full gauge draws
  35 of the last segment's 36 pixels, as 5 x (1 - 0.8f) x 36 truncates).
* **CALL always works on the USA disc** (every nature's CALL chance is 100): the "ignoring
  orders" branch is ported but never fires with this data.
* **Hyper Mode outlives the battle** (the member's flag 0x3E): round 20's "ends with the battle"
  is gone; a faint ends it.
* **Script-visible rows**: a path given in the frame a row is shown is held for its actor
  (FieldCutscene is not edited).
* **A nature byte past 24 is the personality's nature** (pid % 25) - the Shadow rows' 0xFF was
  stored on snagged members; fixed at each battle's start (RECONSTRUCTED rule; stats computed
  with the bad nature are not recomputed).

**Next (round 46)**: the party is still too weak for NASCOUR (Lv43-57 vs Lv50-56): more Pyrite
challenges (about +6,400 money each) or Mt. Battle, REVIVEs / FULL RESTOREs, then NASCOUR, EVICE
and the ending in play (the credits piece then runs for real); the credits floor's native Main /
Post (0x80035F64 / 0x80035F34: what follows the movie); the look-at-Wes flag (row flag bit 5,
0x80188F78) and Rui's head turn (not started); battle mode +0x76; the DNA lock's 3D panel; the
tower lift's sound; the stats missing on the Shadow info page (the member has no stored stats);
NASCOUR's walk-in to be seen again with Colo45's held path; the relic scene's 3D model / camera /
effects (M3_shrine_1F_rl, process 3) and the "door is open" notice; purify SKARMORY / MILTANK too.

## Where round 44 left it (2026-12-14)

**User bug fixed: Rui no longer walks through walls.** Her follow is the
game's (read in start.dol: the player / partner slot table 0x80426BD0, a
20-point trail of Wes's positions every 12.0 units, follow distance 12.0,
the steering 0x8012D7F0, the stick-style move through the character mover,
the 100-unit / 300-frame trail warp) and runs through the player's own
collision rules; a room entry checks her spot. A sampler in the real app:
the old follow 54 of 188 samples inside a wall (Pyrite / Phenac), the new
one 0 of 642 (Phenac, Pyrite, Realgam's domes, tower and Colosseum).
**Scripted walks run at the code's speed** (0x80188214 on native 69's value,
the character table's walk / run strides - FORMATS corrected: +0x10 / +0x14
are strides, not talk range / height), the clip from the normalised speed.
**The NPCs the game moves by itself move**: a room row's movement type
(2 = wander 15 units round home, 3 = look round, 5 + 3 r s apart).
**The heart gauge follows the code exactly** (single-precision change and
level, a step = 7.0 units walked, a change every 257 steps, the Shadow row's
freeze flag). Cache **46** (strides), **47** (FRONT END round 1's import)
and **50** (one bump for MOVE FX round 1, MODELS round 5, WORLD MAP round 1,
FRONT END round 2 and TV round 1; 49 was an intermediate), each re-imported
in the real launcher. **Status-cure items work in battle** (the effect
rows' cure bits). **Dome 11's rule held in the real app** (2 saves held
during EIN's talk / battle; EIN won, the loss path saved at S1_shop_1F). Story (real keys, seeds not fixed):
the party prepared by the PC (SKARMORY + MILTANK in, PLUSLE + HARIYAMA out),
status heals sold, HYPER POTION and balls bought; Realgam's Colosseum: DELAN
won and **ABSOL SNAGGED**, NELLA won (HOUNDOOM missed: two balls, then it
fainted), STON lost once then won (TROPIUS missed: three balls), **NASCOUR
(battle 439, Shadow METAGROSS + five at Lv54-56) LOST** - the party (Lv42-56)
is too weak; Evice and the ending were not reached.

| Piece | File | State |
|---|---|---|
| run time | `field/Partner44.lua` (installed by `field/Round44.lua`, + 1 line in `FieldScripts.lua`) | Rui's follow from code, the player's collision, room-entry spot check |
| run time | `field/Path44.lua` (+ 2 anchored lines in `FieldCutscene.moveActor`) | scripted move speed + clip from code |
| run time | `field/Idle44.lua` | the rows' movement types 2 (wander) / 3 (look round) |
| run time | `field/Heart44.lua` | heart change / level in single precision, steps of 7.0 units, 257-step period, freeze flag |
| run time | `field/Round44.lua` | native 74 resets the path speed to 1.0; installs the above |
| import | `ColosseumImport._characters` (`stride`), `Battle20Import` (`freeze`), `init.lua` 45 -> 46 -> 47 -> 49 -> 50 | re-imported |
| battle | `battle/Cure44.lua` (installed by Round44) | the player's status-cure items in battle from the effect rows |
| battle | `BattleApp:play` (1 guarded line) | a model with no clips (the EGG) no longer crashes the battle (MODELS round 5's report) |

**Decisions taken in round 44**

* **Realgam's first four rounds have no heal** (fn 4 runs fn 5 / 6 / 7 / 8 /
  10 back to back; fn 11, 12, 15 heal with native 216 before NASCOUR and
  after): the port follows the script; a loss keeps the rounds already won
  (the flags 2502 / 1135 / 1137 / 2554 the script sets after each win).
* **HOUNDOOM (Shadow 41), TROPIUS (42) and METAGROSS (43) have one battle
  each** (the resnag scan): missed there, they do not come back in the rows
  read so far.
* **Rui's speed is reconstructed** (walk, run past 2.5 x the gap, at the
  code's speeds); the stuck warp's on-view test is not ported.

**Next (round 45)**: drive the battle bag's new USE page in the battle
player (items were off in d44: NOITEM44); level the party (rematch trainers) and money, then
NASCOUR, EVICE (Shadow TYRANITAR) and the ending; the heart gauge on the
field summary (the game's page shows it; the port draws it only in the
battle HP box); the scents (action 4) from the bag; the look-at-Wes flag
(row flag bit 5, 0x80188F78) and Rui's head turn; trainer / NPC motions; battle
mode +0x76; the DNA lock's 3D panel; the tower lift's sound; native 97's door pass-through (MODELS round 5); the
credits movie staffroll.thp into the cache for the ending (TV / FRONT note).

## Where round 43 left it (2026-12-14)

**The port's autosave follows the game's save rules** (the dome-11 mail
soft lock is closed): an automatic save (room entry, after a battle, a
purchase, a heal, a gift) is made only when the room is at rest - no scene
lock, no menu, no script thread blocked or talking - and never after a talk
or plane function changed the room script's own variables, which no save
holds (dome 11 keeps "EIN talked to / beaten" in one). Such a save waits
until Wes leaves the room; the game's own saves (the PC's SAVE, native 223)
always save. **SaveQueue42 is scoped to Colosseum**: its write hook is live
only while the field runs and leaves love.filesystem on quit. **The user's
Pyrite bug** (the camera pans to CAIL and OFFICER JOHNSON, neither is there)
was the graphics option CHARACTER DISTANCE measuring from Wes while a scene
camera looked elsewhere; scene / event cameras now draw everyone. **Phenac's
pond runners** stood still because native 74's loop mode (read in
start.dol) was ignored: looping paths now go on (4 rows in 3 rooms). Cache
**45** (MODELS rounds 3 + 4; re-imported here). Story (real keys, seeds
not fixed): RUGEN (2F_2) lost once then won; the 2F partner boxes, GONZAP
(battle 427) WON and his Shadow SKARMORY SNAGGED; Realgam's Colosseum
(D4_casino_colo): JOMAS (431) won with MILTANK SNAGGED, DELAN (433) lost once
and won once (ABSOL not snagged - it fainted after one missed ball), NELLA
(435) lost: the rounds run back to back without a heal until the fourth
(room fns 11 / 12 / 15 heal with native 216).

| Piece | File | State |
|---|---|---|
| run time | `field/SaveRules43.lua` (installed by `field/Round43.lua`, + 1 line in `FieldScripts.lua`) | automatic saves wait for a room at rest / the end of a sequence; PC + native 223 always save |
| run time | `field/SaveQueue42.lua` (anchored edits) | active only while the field runs (pass-through otherwise), hook removed on quit, queued names through PlusSave's map |
| run time | `field/Round43.lua` | scene / event cameras: CHARACTER DISTANCE off while they are up (wraps `Gfx.lodSkip`) |
| run time | `field/Path43.lua` (installed by Round43) | native 74's mode 3: looping character paths (Phenac's pond, D2_out) |
| cache | `init.lua` 45 (one bump for MODELS rounds 3 + 4) | re-imported in the real launcher |

**Decisions taken in round 43**

* **Held, not skipped**: a save the rules hold is made later (off the
  frame through SaveQueue42) as soon as the room is at rest, or at the next
  room entry; quitting while one is held keeps the last save (no save point
  in the middle of a sequence, as in the game).
* **The sequence test is the room script's globals**: they are rebuilt on
  every room load, so a talk / plane / spawned thread that changed them
  started something a reload loses; the room's resident loops (main,
  behaviour) changing them alone is not a sequence (idle counters).
* **Scenes draw everyone**: the game has no character distance; the option
  stays for the walking camera only.

**Next (round 44)**: the Realgam Colosseum run (put SKARMORY Lv47 and
MILTANK Lv48 from the PC in the party, HYPER POTIONs from Pyrite; the
rounds have no heal before the fourth), then Evice and the ending,
snagging every Shadow POKeMON (ABSOL and HOUNDOOM come back by the
re-snag rule if missed); the path speed (native 69's +0x58 inside
0x80188214) from code; the battle camera code; trainer / NPC motions; GPT1
move gfx and type-4 commands; battle mode +0x76; the DNA lock's 3D panel;
the tower lift's sound (natives 197 / 157).

## Where round 42 left it (2026-12-14)

**SUICUNE is snagged** (VENUS, D4_dome_8, first try, seed not fixed) and
**EIN is beaten** at Realgam (D4_dome_11, battle 407 - his twin battle
without RAIKOU, which the room picks because RAIKOU is snagged) after one
loss and a trip back to Pyrite for HYPER POTIONs bought with prize money.
Then the game's own chain: mail 2 (sent by dome 11's script as Wes leaves
after EIN), EAGUN's gift in Agate, mail 4, and Realgam Tower: three 1F
trainers (KLEST, ALINE, LUPER - no Shadow POKeMON) beaten and the
come-near lift (now a warp) up to 2F (checkpoint d42g_s14: D4_tower_2F,
party mostly fainted; D4_tower_2F_2's press-A machine, room fn 7, should
heal - not tried).
A missed Shadow POKeMON can come back: the rooms choose each trainer's
battle by the Shadow's snagged flag, and 38 of the 48 Shadow ids have a
second (or third) battle - SUNFLORA's is BAILA in the Snagem hideout's
second building, opened later in the story. The **room-entry stall** is
fixed: 98 % of a room change was the field's autosave (four or five file
writes at 0.4-1.6 s each); they now go to a worker thread and a room
change costs 40-230 ms. `PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| run time | `field/Round42.lua` (+ 1 line in `FieldScripts.lua`) | the come-near function-12 rows (tower lift / 2F doors) as warps |
| run time | `field/SaveQueue42.lua` (installed by Round42) | the room-entry save's writes on a worker thread, flushed before any later save and on quit |
| cache | none (43 = MODELS round 2's bump; re-imported) | - |

**Decisions taken in round 42**

* **Save writes off the frame, order kept**: only the room-entry save is
  queued (files named `colosseum_*`); any later synchronous save of those
  files flushes the queue first, so an older copy never lands last.
* **Mail 2 lives in a script thread**: dome 11's main loop sends it only
  after the EIN talk in the same visit (state in the thread, then a line
  Wes crosses on the way out). The port's room-entry autosave lets a player
  quit in between and lose it (the game has no save point there) - a
  RISK, not fixed.

**Next (round 43)**: heal at D4_tower_2F_2, then 2F's door to D4_casino_colo (Realgam's
Colosseum battles, Evice, the ending) as far as it goes, snagging every Shadow
POKeMON; the battle camera code; trainer / NPC
motions; GPT1 move gfx and type-4 commands; the world map's other row
branch and bike dust; battle mode +0x76; the DNA lock's 3D panel; the
tower lift's sound (native 197 = a sound start returning its length,
native 157 = wait) and the dome-11 mail risk above.

## Where round 41 left it (2026-12-14)

**RAIKOU is snagged** (EIN's battle 405, first of the three allowed tries,
seed not fixed): STANTLER's HYPNOSIS put it to sleep on turn 0, nothing of
ours ever aimed at it, and the eighth TIMER BALL (turn 17, odds 37 = 16.8 %)
caught it. The story with RAIKOU went on through Realgam's dome doors
(the common script's function 12, now warps): MIROR B., BOPEN, BAILA and
ARTON beaten, SUDOWOODO and DELIBIRD snagged, SUNFLORA lost. SHADOW RUSH's recoil now comes from code: the effect switch has
its own branch for move 0x164 = the user's max HP / 16 + (draw mod 3) - 1,
not a quarter of the damage (so RAIKOU lost ~6 HP a use instead of ~12).
Cache 41 brings the online agent's two imports (gender ratios, the trade
scene's particle bank). A pad / keyboard audit (asked mid-round) gave raw
(DirectInput) pads, D-pad walking, stick-driven menus and trigger zoom to
the core game. `PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| run time | `battle/Recoil41.lua` (+ 1 anchored line in `BattleRules.lua`) | SHADOW RUSH's recoil from code (0x80225928) |
| run time | `field/Round41.lua` (+ 1 line in `FieldScripts.lua`) | Realgam's dome doors (common fn 12) as warps |
| import | `Round41Import.lua` (+ 1 line in `FieldImport.lua`), `init.lua` 41, then 42 for the models audit | gender ratio per species, `poke_exchange_gpt` particle part + textures |
| input | `PadInput41.lua` (+ anchored lines in `ColosseumRuntime.lua`, `field/Field.lua`, `field/FieldEvents.lua`, `field/FieldShop.lua`) | raw pads -> gamepad names, hat, stick -> D-pad in menus, D-pad walk, triggers zoom, T / G pitch |

**Decisions taken in round 41**

* **One ball a turn**: the driver throws once a turn even with two members
  (the port would take two; whether the game does is not read).
* **Stick -> D-pad only while a menu is up** (battle, bag, shop / PC, a
  busy script): in the free field the stick walks and on the viewer it
  orbits. A layer that hands raw pads on itself sets `host.rawPadOwner`.
* **The SHADOW RUSH draw is the battle's own RNG** (b.rand(65536)); the
  code's 0x800E0C54 is the same 16-bit draw the catch uses.

**Next (round 42)**: Realgam's domes from d41h_s11 (D4_dome_7: domes 8 /
9 -> 10 -> 11, mail 2 -> Agate's grandpa); the driver's snag guard for two
members' hits together (SUNFLORA was lost that way); the battle camera code; trainer / NPC motions; GPT1 move gfx and
type-4 commands; the world map's bike dust and other row branch; battle
mode flag +0x76; the DNA lock's 3D panel; the trade scene drawing its
particle bank (online agent, now in the cache).

## Where round 40 left it (2026-12-14)

RAIKOU is still not snagged, after six more tries at EIN's battle (405).
The game's own means were used: what the run did not need was sold at the
Outskirt Stand, TIMER BALLs were bought, and STANTLER's HYPNOSIS (shown at
heart level 2) put RAIKOU to sleep once. Throws now use each ball's own index
(from code): TIMER, NEST and NET balls had all been thrown as POKe BALLs.
What sinks the snag is RAIKOU's own SHADOW RUSH recoil plus the spread
moves, which drain it to 0 within 10-15 turns while the other four foes
stand. The story line past EIN without RAIKOU is played to Realgam Tower:
the Under's NETT (flag 1117) opens it on the world map, and Wes stands in
D4_dome_1 (checkpoint d40l_s07). `PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| run time | `battle/Catch40.lua`, `field/Round40.lua` (+ 1 line in `FieldScripts.lua`) | the thrown ball's index and situation (TIMER by turns, NEST, NET) |
| cache | none (stays 40; nothing imported) | - |

**Decisions taken in round 40**

* **The TIMER's turn count is the port's turns run** (0 on the first turn)
  until the writer of the 0x801F54A4 field 0x0C is traced (RECONSTRUCTED).
* **No cache bump** (runtime only): the online agent's `poke_exchange_gpt`
  particle bank waits for the next bump.

**Next (round 41)**: RAIKOU only with a sleep that lands on the first turn,
and throws while it is asleep with the other foes standing (TIMER from turn
10); or accept the line without it. Realgam's dome chain from
D4_dome_1 (D4_dome_2..11; dome 11 sends mail 2 = flag 2531, which then opens
Agate's grandpa's gift: native 119 item 1, flag 3541). Also: SHADOW RUSH's recoil from code (now RECONSTRUCTED), the
battle mode behind +0x76, the DNA lock's 3D panel, RObj order, type-4
commands, B1's airlock (fn 20: the guards 100 / 101 walk through door 89 -
a scene, not a way on).

## Where round 39 left it (2026-12-13)

The user's RAIKOU bug is fixed from code: the game multiplies every
envelope matrix by a matrix made from the PObj's owner joint (0x801AAEA8 /
0x80197A64), which the port never applied; models whose skinned joints hang
under a scaled / turned / lifted skeleton root (RAIKOU, ENTEI, LUGIA,
GROUDON and ~150 more .pkx) were drawn too big, off their bones and turned
about the wrong pivots (RAIKOU's faint rolled it through the floor). The
battle camera's box now comes from the posed vertices. The catch formula is
the code's (0x80213E94); RAIKOU's catch rate is 15, so a ball in the red
catches 5.5-9 % of the time: it was not a formula fault. Played: battle 405
won three more times from d38e_s19 (seeds not fixed), RAIKOU not snagged.
`PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| import | `Skin39.lua` (+ 6 lines in `HsdScene.lua`), `init.lua` 39 (then online's 40) | the envelope model matrix baked into the bind-space vertices |
| run time | `battle/Box39.lua`, `battle/Catch39.lua`, `field/Round39.lua` (+ 1 line in `FieldScripts.lua`) | posed camera box; the catch formula from code |

**Decisions taken in round 39**

* **Bake, do not pose, the envelope model matrix**: exact while the joints
  between the skeleton joint and the PObj's owner carry no keys (the
  holders seen do not); per-frame M would need the owner per vertex group
  in the cache.
* **No status aid for the snag** unless the party has the move: the
  driver's status-first rule (sleep / paralysis on the Shadow foe) is in,
  but the only user (PLUSLE, Lv16) fell before acting.

**Next (round 40)**: RAIKOU's snag (more balls: money from rematches; a
paralysis / sleep user trained; the throws logged with their odds) or the
story line past EIN without it (d39b's checkpoints); B1's airlock (fn 20)
and what opens next; the battle mode behind +0x76 and the foe-side sign;
the DNA lock's 3D panel; RObj evaluation order; type-4 commands; the faint
shot's framing for big class-0 models.

## Where round 38 left it (2026-12-13)

The lab's east side is reached in the real app (B2's t3 -> B3 157) and its
scene runs: the lab's boss EIN (battle 405, a double: a Shadow RAIKOU and
four others in the mid / high 40s) - beaten twice (once with no ball in
the bag, once after five missed throws when RAIKOU fainted from its own
Shadow move's recoil), lost twice; RAIKOU (low catch rate) is not snagged.
Round 37's "after a lost battle the port
stays in place" was a misreading of its log: the whiteout (round 22's
`Field22`, 0x8020DAD0) works - money halved, party healed, flag 0xE05
cleared, the warp to the restart place; in the lab that place is still the
new game's (floor 2, the Outskirt Stand: the lab's scripts call no native
161 and native 246 is only called in Agate's PC). Read from code this
round: the intro's send-out order (the player's side first), what the
handlers' +0x76 sign really is (a per-battle mode flag, not the side), the
lab's "unknown native" (191: a light set's clip, the alarm lights).
`PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| run time | `battle/Intro38.lua`, `field/Round38.lua` (+ 1 line in `FieldScripts.lua`) | the intro order; native 191 kept in field rooms |
| cache | `init.lua` 38 (the graphics agent's bump; nothing imported by this round) | re-imported (70 s) |

**Decisions taken in round 38**

* **The camera keeps round 36's foe = far** until the battle object's
  +0x00 (the mode that picks the +0x76 flag row) is traced.
* **Losses are played as the game plays them**: a lost lab battle sends Wes
  to the Outskirt Stand; the driver's retry from the checkpoint before the
  battle is counted as an aid.

**Next (round 39)**: beat EIN and snag RAIKOU from d38e_s19 (B3 east,
balls + potions bought): money and training first (the party is under his
level), many balls, a sleep / paralysis move, throws only in the red, no
Shadow-move recoil to finish it (d38g_s08 is the line past EIN without
RAIKOU); B1's airlock (fn 20) and what opens next; the battle mode behind +0x76;
the DNA lock's 3D panel; the light sets drawn in field rooms (with the
graphics agent's lights); particle blend; type-4 commands; RObj order.

## Where round 37 left it (2026-12-13)

The Shadow POKeMON Lab is played through its middle in the real app: the
reason Wes stopped was read from the room (B1's lift-151 corridor is a
one-way airlock opened only from the north; the z -8.8 stop is the key
door), the DOWN ST. KEY taken from B2's closed corner, the key door opened,
the DNA SAMPLES collected (native 203 now fills their boxes), analyzed, and
B2's DNA lock (native 204's scene, its rules from 0x80087C64) solved; nine
lab battles won, five Shadow POKeMON snagged. The battle's events now come
from code: send-outs play the ball's open + out, the battle's end plays the
foe trainer's win / lose. Event-room and native-42 camera animations run at
the game's half rate; the tornado particles orbit. `PROGRESS.md` has the
numbers.

| Piece | File | State |
|---|---|---|
| import | `Lab37Import.lua` (+ 1 line in `FieldImport.lua`), `init.lua` 37 | the samples' POKeMON and the lock's grid, read from the code |
| run time | `field/Lab37.lua`, `battle/Cam37Battle.lua`, `field/Round37.lua` (+ 1 line in `FieldScripts.lua`); anchored lines in `Ps35.lua`, `field/Event34.lua`, `field/FieldEventCam.lua` | natives 203 / 204 / 205 / 207 and the lock screen; the battle's sequences by event; rates; the tornado |

**Decisions taken in round 37**

* **The lock is the game's rules, our picture**: the 3D panel (models
  0x107E1009 / 100B / the cells, camera 0x62D) is not drawn; a 2D grid with
  the POKeMON names stands in (RECONSTRUCTED).
* **The driver reads what is printed**: the lock is solved from the
  analyzer's lines as shown, never from the values.

**Next (round 38)**: B3's east side (B2 t3 / the boss side, fn 9's scene,
boxes 30 / 31 / 59), the lab's boss and the rest of the lab (B1 151 back
through the airlock: fn 20); the lost-battle path (the port heals in place;
the game's game over); the lock's 3D panel; RObj evaluation order; the
particle blend from the render-state opcodes; type-4 effect commands; the
foe's own send-out order; storage panel, glyph, coupons, 0xF139.

## Where round 36 left it (2026-12-13)

The BATTLE CAMERA is ported from start.dol: battles now use the game's
own shots - the ball sequences' camera animations at a send-out, the
procedural shots of the move sequences (attack at the user, damage at the
target: dolly, truck, pan, held, wide and class-scaled shots with the
game's distances, angles, heights and zoom timelines), a shot without a
sequence at a faint, and the idle camera (every 200 ticks, half the time,
a random battler). Constants and zoom tables are read from the player's
DOL at import, camera animations from the sequences' head DATs. The
shrine's wall view (round 26) is gone (the shots follow the battlers).
Played in the real app: Pyrite building 3F's rematch trainers (battles
119, 123, 121 ...) from round 35's last checkpoint. Every model's RObjs are
now imported (909 models) but applying them generally breaks the trainers'
poses, so it is OFF (riders only, as in round 35). `PROGRESS.md` has the
numbers.

| Piece | File | State |
|---|---|---|
| import | `Cam36Import.lua`, `Robj36Import.lua` (+ 4 lines in `FieldImport.lua`), `init.lua` 36 | sequence heads (flags, joint row, camera animation), .pkx motion rows, the shot constants and zoom timelines; every model's RObjs |
| run time | `battle/BattleCam36.lua` (the code), `battle/Cam36Battle.lua` (events -> shots), `field/Robj36.lua` (off), `field/Round36.lua` (+ 1 line in `FieldScripts.lua`) | the camera module (types 7 / 8, tweens), 0x801D30BC and its helpers, 0x801D2D28, the idle camera |

**Decisions taken in round 36**

* **The camera is the game's code, the events are ours**: which battle
  event starts which sequence (move attack / damage from the move table,
  `_in` ball sequence at a send-out, a sequence-less shot at a faint) is
  RECONSTRUCTED; the -1 side (+0x76) is the foe's; the model box is the
  bind-pose box (the game grows it from drawn vertices).
* **RObjs everywhere stay off** until the JObj update order is read.

**Next (round 37)**: the lab past B1's key door (B2's box 29 key 511 via
B3's east side; B1's lift-151 corridor where Wes stops), battles 386 /
389 / 398-404 and the boss, snags; which events start the ball / win /
lose sequences (wzx_win kind 5 and wzx_lose kind 10 hold only a type-0
record: the motion choice is in code); type-4 effect commands; the
tornado orbit (0x801723C4: read in round 36 - a helix of radius (height x
tan + base) x scale, tilted by two angles - not yet ported); the particle
blend; RObj evaluation order; Prev / Next glyph, coupons, 0xF139.

## Where round 35 left it (2026-12-13)

The particle system runs: sysdolphin's bank load, generators and particle
program interpreter traced in start.dol and ported (`Ps35`); battle moves
now run their banks' programs (motion, colour, size, texture frames)
instead of round 33's flip-books, and the world map journey shows the
bike's dust. Wes sits on the bike: the rider models' joint constraints
(HSD RObjs: his root bone follows a joint of the seat) are imported and
applied - round 34's journey left him four units off the seat. The
battle camera was FOUND (the battle effect sequences drive it: camera
animations placed at the acting POKeMON, or procedural shots from a mode
mask) - structure in `FORMATS.md`, not ported. In the real app: out of the
lab, the Outskirt Stand (2 GREAT BALLs, 10 POKe BALLs), Pyrite's heal, back
down to B3; battle 397 (ODLOW) won (before the particle code was loaded:
moves' particles are shown in the harness only); a second heal trip with
the journey both ways (dust, seated rider). B1's sight zones were not
reached either. Lab B3's east part is not reached: the
153 arrival side does not connect on foot, and B1's lift 151 corridor
did not let Wes through (stuck at 124, -170). `PROGRESS.md` has the
numbers.

| Piece | File | State |
|---|---|---|
| import | `Ps35Import.lua`, `Robj35Import.lua` (+ 4 lines in `FieldImport.lua`), `init.lua` 35 | the moves' GPT1 particle parts + record words; the bike effect's part and textures; the riders' RObj constraints |
| run time | `Ps35.lua`, `render/Ps35Draw.lua`, `battle/Ps35Battle.lua`, `field/Bike35.lua`, `field/Rider35.lua`, `field/Round35.lua` (+ 1 line in `FieldScripts.lua`) | the particle system; moves' particles; the bike dust; the seated rider |

**Decisions taken in round 35**

* **Particles are run, not imitated** (Ps35: every opcode's operand size
  from the jump table's handlers, so programs stay in step).
  RECONSTRUCTED: the tornado's orbit (type 2 moves like the rest), child
  indices not remapped through the reference table, render-state opcodes
  kept as flags, the draw (texture x primary colour, alpha blend, no depth
  test), which generators a move record / the bike starts (the programs'
  roots / descriptor 0).
* **Position constraints after FK** (Rider35 wraps `Skeleton._compute` for
  skeletons that carry `cnst35`; only the journey's riders do). IK hints
  are not read.
* **The planner is level-aware** (scratch driver): a node is a cell plus a
  4-unit height band; shortcuts must stay on the same level.

**Next (round 36)**: the lab past B3 - why B1's corridor to lift 151 stops
Wes (fn 20's plane at 135, -181 and group 32; the guards 100 / 101), B2's
SUBWAY-style stairs (B3 t8 / t9 <-> B2 e2 / e3) as the way to B3's east,
box 29 (key item 511) in B2, B1's key door (plane 12 fn 14); B3's row-5
scene (fn 9) and battles 398 .. 404; the battle camera port (0x801D30BC:
the camera-animation branch first - the sequences' camera references -
then 0x801D4FB8 / 0x801D349C / 0x801D44C4); the tornado orbit
(0x801723C4); which generators a motion's effect starts (0x800ED1CC);
RObj constraints for every character model; Prev / Next glyph, coupons,
0xF139 evaluators.

## Where round 34 left it (2026-12-13)

The train runs: the four EVENT ROOMS (`*_ev_*`: a script and one scene
DAT, no REL, no collision) are imported and played - their floor row's
Sound / Modify / Pre / Main / Post as the floor manager runs them, the
scene's model sets skinned with their clips, the scene's own camera, Wes
riding a joint of the train (native 70). In the real app: the ride to the
garage, the guards (21913), box 26 (509), the hole ("You'll never be able
to chase us now!"), the ride back, subway B2_1's lift (fn 10, 3533), up and
out by the UFO, the world map to the lab's place - with the WORLD MAP
JOURNEY (Wes on the bike across the desert, from code) - the main gate
(2850), the shutter (2700 / 2798), the garage from the gate (MYRON, battle
381, 1115; box 46: 510) and the lab's 1F barrier (510, 2722).
`PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| import | `Ev34Import.lua` (+ 4 lines in `FieldImport.lua`), `init.lua` 34 | event rooms (script, model sets + clips, camera, light lengths); the journey (move_demo's sets, the path joint's 15 clips sampled, the journey table) |
| run time | `field/Round34.lua` (+ 1 line in `FieldScripts.lua`), `field/Event34.lua`, `field/World34.lua`, `field/Pc34.lua`; 1 anchored edit in `battle/Wzx33.lua` | event rooms; the journey; box summaries + marks; the damage picture on the target |

**Decisions taken in round 34**

* **Event rooms play over the room Wes is in** (they are never walkable):
  their scene replaces the field's view until their 95 leaves; the next
  walkable floor's native 94 answers the event floor (the train's Pre reads
  it). Script references: file << 16 | kind << 8 | n with kind 0x10 model
  set, 0x16 light set, 0x18 camera, 0x1A fog (the map loader 0x80114AE0).
  RECONSTRUCTED: the set no 0x10 reference names (the place) loops its clip;
  lights keep their timing only; event rooms skin on the CPU (palettes of
  150-180 joints).
* **The journey is one row per trip** (0x80025F84): row 10 + a counter that
  wraps after 9; the rider is bike_hizuki with flag 0x3E5, else
  bike_pokemon; only a place picked on the map starts it. RECONSTRUCTED:
  the bike's dust (a particle) is not drawn, the tail after the 174 frames
  is the field's fade.
* **Box summaries use the field's own summary screen** (the bag's party
  list is the one member while it is open); marks are a bit field per
  member, drawn by the port (window 0x9D not laid out).
* **The damage picture belongs to the target** (BITE's puff on the biter
  in round 33: a later damage motion took the pending picture).

**Next (round 35)**: the lab's floors from checkpoint `d34j_*` (lab 1F's
lift 146 -> B1, B1's lifts to B3, B2): the Shadow POKeMON there; the STEEL
TEETH (box 40, M4_bottom_1F) -> the L-DISK (M4_out fn 15) not yet fetched;
GPT1 particles (sysdolphin's psinterpret / generator: the bank parse and
the command stream; the Melee decomp names the same files - a structure
reference); the battle camera (the per-action shots are in code, not in the
`_bf` archives: the `_bf` modules hold only the stage); trainer win / lose
motions (which .pkx motion rows the battle code asks for); Prev / Next
glyph, coupons, 0xF139 evaluators.

## Where round 33 left it (2026-12-13)

Down The Under's stairs to the train: LONIA (339, Shadow PILOSWINE snagged)
and NELIS (342, Shadow SNEASEL snagged) beaten in the real app, B3 reached,
box 45's SUBWAY KEY (508) taken and turned in the train - where the run
stops: the ride is native 95 to room 138 (`M4_subway_B3_ev_1`), an EVENT
ROOM (no collision, its script not imported), which the port cannot load.
The PC's POKeMON storage is the game's (three boxes of 30, its windows and
lines), and snags past six finally survive a save: round 32's Box32 never
ran in the real app (Field22 gives the shop its own `save`). Battle moves
show their sequences' pictures (the move -> sequence table from code).
`PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| import | `Wzx33Import.lua` (+ 4 lines in `FieldImport.lua`), `init.lua` 32 | the move -> sequence table (356 rows), 13 moves' GPT1 banks' texture groups (21 banks, 230 images) |
| run time | `field/Round33.lua` (+ 1 line in `FieldScripts.lua`), `field/Move33.lua`, `field/Pc33.lua`, `field/Pc33Draw.lua`, `battle/Wzx33.lua` | the step order + native 180; the PC storage + Box32 migration; move effects in battle |

**Decisions taken in round 33**

* **The step order is the game's** (0x8018E9B4: characters, walls, floor).
  Round 32's "drop from the 210 landing" was not a missing rail: the
  driver's planner is level-blind and walked Wes round the stairs to the
  same x / z one level lower (reproduced this round going UP, 90 -> 150).
* **Native 180 is the room** (+0x04 of the transition record), Post's
  target while leaving.
* **The PC storage keeps its boxes in `colosseum_pc33.lua`** next to the
  field state (as the PC's items do); Box32's list moves into the first
  free slots on load and before every save. RECONSTRUCTED: slots show the
  face pictures, the preview is the summary picture's model, no panel
  slide / window animations, Summary for party members only, Mark not
  ported.
* **Move effects are flip-books, not particles**: the banks' generator
  programs and the type-4 commands are not read; each texture group of the
  attack / damage sequence plays as an additive billboard at the user /
  target (RECONSTRUCTED motion, size, timing).

**Next (round 34)**: event rooms (`*_ev_*`: no collision, their scripts not
imported) - the train ride (95 -> 138 / 139) and the garage's (140); then
the garage (509 box 26, battle 381, 510 box 46, 3533), the STEEL TEETH ->
L-DISK, the main gate (2850), the shutter (2700 / 2798), the lab floors.
The GPT1 particle part (0x800F9418's parse, the generator programs) and the
type-4 commands for real move effects. Box summaries / marks, the storage's
slide. A level-aware driver planner. Prev / Next glyph, battle camera,
coupons, 0xF139 evaluators.

## Where round 32 left it (2026-12-13)

B1's press plane 5 answers: round 31's silence could not be reproduced
(the same spot answered A in the field harness and in two real-app runs
from round 31's own checkpoints), and the driver now retries a silent press
from the plane's middle. The real block on the way down was native 195
(the arrival entry, an unknown stub): subway B2_1's walk-in scene put Wes
on the west top floor, which has no way down; with 195 read from code B1's
east door leads to the stairs and their trainers. POKe BALLs are sold only
at the Outskirt Stand (mart 1): the run went back up (UFO home, the lift,
the world map), bought GREAT / POKe BALLs, healed in Pyrite and came back
down. A first .wzx player draws the evolution scene's effects.
`PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| import | `WzxFormat.lua`, `Wzx32Import.lua` (+ 4 lines in `FieldImport.lua`), `init.lua` 31 | .wzx container (from code); the evolution + five move sequences' type-2 scene DATs as cached skinned models + key times |
| run time | `field/Round32.lua` (+ 1 line in `FieldScripts.lua`), `field/Arrive32.lua`, `field/Box32.lua`, `field/Wzx32.lua` (+ 1 line in `field/Evo30.lua`) | native 195; snags past a full party kept across saves; the .wzx player in the evolution scene |

**Decisions taken in round 32**

* **.wzx type-2 scenes go through the importer's own model path** (skinned
  joints + clips in `.cmdl` / `.canm`), not a second run-time decoder.
* **Records are found by their DATs**, not by walking the bodies: type 4's
  thirteen command bodies have sizes this round does not read.
  RECONSTRUCTED: a record shows from its first key time to its last (or its
  clip's end), clip 1, at the POKeMON's origin, drawn in an overlay twice
  the picture box's size with the box's camera.
* **Battle moves are particles**: the move sequences looked at have no
  type-2 records (types 3 / 4 only), so the player draws nothing for them;
  a particle player (type 3, bank 20000 via 0x80101244) is its own piece.
* **Native 180 is suspect**: by the DOL it reads the transition record's
  +0x04 (the room), the port returns the entry. Not changed this round.

**Next (round 33)**: from checkpoint `d32j_s06` (the whiteout after
LONIA put Wes, healed, in the Outskirt Stand; FRENA 333 and LIAKS 336
beaten, STANTLER snagged and in the party, 10 POKe BALLs): back down
(Pyrite's lift, the UFO with the R-DISK, houseA, B1's east door, the stair
cycle - PROGRESS has the via points), LONIA 339 (Shadow PILOSWINE) and
NELIS 342 (Shadow SNEASEL) on the lower landings and the floor, B3, box 45
(508), the train, the garage (509 / 510 after 381, 3533), the STEEL TEETH
-> L-DISK, the main gate (2850), the shutter (2700 / 2798), the lab's
floors. The way below the 90 landing is not mapped yet. Going UP the
stairs dropped Wes off the 210 landing to 150 (is a rail missing in the
port's walls?). A particle player (type 3) and the type-4 commands for
battle moves; the move -> sequence table; material animation for effect
models. Native 180 vs the DOL. The PC's POKeMON storage (snags past six
are only kept in a side file, Box32). The name entry in play needs a
purifiable member. Prev / Next glyph, battle camera, PC storage /
coupons, 0xF139 evaluators.

## Where round 31 left it (2026-12-13)

The R-DISK was never missing: SILVA hands it over at the end of The
Under's labo chain (POWERUP PART -> the labo guard -> NETT -> SILVA's
capture -> his cell), all of it plain room script the port already ran;
round 30 searched for the wrong pushes. The L-DISK is the old man's trade
for the STEEL TEETH, a box behind a garage flag. Both chains and the
R-DISK's UFO ride to houseA were played in the real app, and VENUS (battle
328) was beaten. The purification's
nickname YES now opens the game's own keyboard screen, and evolutions play
the cries. `PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| run time | `field/Round31.lua` (+ 1 line in `FieldScripts.lua`), `field/Name31.lua`, `field/Evo31.lua`, 2 anchored edits in `field/Relic29.lua` | the name entry (native 23's flow, window 0x6E / 0x6F), the evolution cries |
| import | none (cacheVersion stays 30: the windows, sprites, texts and cry ids were already cached) | |

**Decisions taken in round 31**

* **The name entry is drawn from the game's windows** (0x6F backdrop,
  0x6E keyboard) with its callbacks' rules ported; the POKeMON in the
  backdrop is the summary picture's model (the scene's own object, 0x80109C88,
  is not drawn); the backdrop tile's sprite row names the wrong atlas and the
  port takes the archive's picture of exactly its size (RECONSTRUCTED).
* **The question 0x2EF6 is added to the text box's common table** when the
  name entry asks it (it lives in name_entry_menu's text).
* **Cries are ordinary sound ids** (the game's 0x80166A28); "the cry has
  ended" = its rendered length.
* **The evolution scene's effects wait for a .wzx player** (scene 0x386:
  the five ids are move-animation sequences).

**Next (round 32)**: from checkpoint `d31g_s08` (subway B1 from houseA,
VENUS beaten: 1098): B1's press plane 5 (fn 8: 21888 + YES -> door 62,
1101) did not answer A from 81.6,-68.1 - find where its box faces; then
B2_1 / B3 / the train (508), the garage (509 / 510, 3533), the STEEL TEETH
(box 40) -> the L-DISK, the main gate (2850), the shutter (2700 / 2798),
the lab's floors. The bag has no POKe BALLs (VENUS's Shadow SUICUNE was
knocked out, not snagged) - buy some before the next Shadow trainer. The
UFO's station logic (fn 26) for the driver (enter_1F's station is not
reachable on foot once the UFO has moved; the hotel's paid rest is off
while its robbery state holds). A .wzx player (evolution effects, battle
moves). The Prev / Next glyph, the battle camera, PC storage / coupons, the
0xF139 evaluators; Shedinja, item / trade evolutions.

## Where round 30 left it (2026-12-13)

The lab's place is on the world map: native 111 is "the player is steering"
(the player's pad record, not a second controller), so grandpa's follow-up
lines and 3535 come the moment Wes walks off after his talk. The lab's main
gate is shut (its key is in the garage), so the way in is The Under's
subway: the Pyrite police cell (JAIL KEY) holds REATH's ELEVATOR KEY, which
opens the building's lift gate; the UFO (F-DISK, the item now reaching the
device function as its parameter) carries Wes on. Evolution is the game's
rule (after a won battle and after a purification): BAYLEEF evolved into
MEGANIUM in play. `PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| import | `Round30Import.lua` (+ 2 lines in `FieldImport.lua`), `init.lua` 30 | the species' five evolution entries + cry ids, the battle kinds' evolution byte |
| run time | `field/Round30.lua` (+ 1 line in `FieldScripts.lua`), `field/Move30.lua`, `field/Evo30.lua`, 1 line in `field/FieldBag.lua`, the evolution step in `field/Relic29.lua` | native 111, the evolution after battles / purifications, its scene, the field's forget-a-move menu, an item's id as its function's parameter |

**Decisions taken in round 30**

* **Native 111 reads the port's own input** (Field:readMove: keys, a
  gamepad's left stick past the port's 0.2 dead zone, the touch stick); the
  game's +-2 stick threshold is finer.
* **The evolution scene is drawn by the port** (the summary picture's two
  models, white pulses) with the game's lines, sounds, timing (570 frames)
  and B window (from frame 120 once sound 0x3D4 plays); the scene's own
  models / animation table are not drawn, cries are not played.
* **"Gained a level in the battle" = the level after the battle is above
  the level before** (the game reads its battle copy's field 0xD0).
* **The move picker after an evolution is a plain list** (the window
  0x8001E074 is not read); the lines and YES / NO steps are the game's.

**Next (round 31)**: The Under's chapter. Played to subway B1 (checkpoint
`d30w_s08`): houseA's spy scene ran (2675 / 2773 / 2572); B1's way down is
door 61 / door 62 from the SOUTH corridor (fn 6's region, fn 8's talk at
plane 5 -> 1101), which starts at houseA's B1 door (link t3); houseA's own
door is on a UFO station the F-DISK does not reach - where the R- / L-DISKs
(504 / 505) come from is not found (no box, no script constant: a variable
gift?). Then houseA's battle 328 (-> 1098), B2_1 / B3 / the train (key 508),
the garage (509 / 510), the main gate (2850), the shutter (2700 / 2798) and
the lab's floors (keys 510 / 511). The name entry after a purification
(0x80029660), the evolution scene's models (0x8027A488), cries (+0x0E),
Shedinja (method 14), item / trade evolutions (modes 1 / 2). The Prev / Next
glyph, the battle camera, PC storage / coupons, the 0xF139 evaluators.

## Where round 29 left it (2026-12-13)

Dakim is beaten in the real app (battle 213, unseeded, 2678), after the
party grew on the game's own missed / repeatable fights (Pyrite's street
trainers, CAIL, DOKEN, the cave): ESPEON 38, UMBREON 44. The Relic Stone
purifies (natives 242 / 194, the purification 0x8025E9BC from code): MAKUHITA
and BAYLEEF were purified in play. VANDER was freed (box 47's key item 503,
1073) and grandpa talked to; the lab's place (3535) did not appear: no
script sets it outside a debug branch. The e-mail picture viewer (window
0x77) is the game's. `PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| import | `Mail29Import.lua`, `Round29Import.lua` (+ 4 lines in `FieldImport.lua`), `init.lua` 29 | the mails' picture archives, the `_rl` scene's text, the Shadow rows' purified flags |
| run time | `field/Round29.lua` (+ 1 line in `FieldScripts.lua`), `field/Relic29.lua`, `field/Mail29.lua`, `field/Sight29.lua`, 3 lines in `field/Mail28.lua` | natives 242 / 194 + the purification, window 0x77, native 169 held while a talk runs |

**Decisions taken in round 29**

* **The purification runs in the field**: the relic scene (game process 3,
  the `_rl` archive's model and camera) is not drawn; its lines, the
  effects and the party pick are the game's (the pick is the field's party
  page taking only ready members). No evolution, no forget menu, no name
  entry yet (counted in Relic29.stats).
* **A purified member** keeps `purified` = its Shadow id, `heart` = -100,
  `friendship`, `ribbons`; `shadow` is cleared.
* **Native 169 answers 0 while a talk / battle / message runs**
  (RECONSTRUCTED: the game's 169 is geometry only; its events are
  serialised by 32 / 33).

**Next (round 30)**: who sets 3535 (common_rel's rows at 0xE03A0 /
0x118468 name it; the D2_pc_1F nurse / e-mail after 2678 / Duking?) so the
lab opens on the map; then the lab (garage via The Under, keys 509 / 510 /
511). The evolution (0x80128A64; BAYLEEF is Lv34), the forget-a-move menu
(0x802600E4) and the name entry after a purification. The Under's lift
plane (M2_building_1F t13) - why it is not reached. A foe item in play needs
a trainer row with items (Dakim 212+, Miror B 163+). The Prev / Next
glyph, the battle camera, PC storage / coupons, the 0xF139 evaluators.

## Where round 28 left it (2026-12-13)

The P*DA's e-mail page is the game's own: windows 0x73 (the list), 0x74
(one mail), 0x75 (Sort) and 0x76 (Alert Tone) drawn from their rows on the
disc with the code's rules (columns by callback, read / unread envelopes,
attachment marks, ten rows a page, the sort orders from 0x8004BFB0, L / R
to the neighbouring mail). A mail's arrival shows the game's notice
(MENU_044 at 21, 37 blinking for 600 frames, the chosen tone, the pad's
rumble). The automatic mails' rule is read and ported; on the USA disc no
row can fire (every chance is 0). Mt. Battle: zone 1's nine trainers were
beaten in the real app with the nurse's heals between them (the zone's
progress survives them, and a whiteout too: round 27's "resets when Wes
leaves" did not happen); Dakim (Shadow ENTEI Lv40 and four Lv36-38) was
lost twice. `PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| import | `Mail28Import.lua` (+ 2 lines in `FieldImport.lua`), `init.lua` 28 | the alert tone rows (start.dol's tone getter, by shape) |
| run time | `field/Round28.lua` (+ 1 line in `FieldScripts.lua`), `field/Mail28.lua` | the e-mail page's windows, Sort / Alert Tone, the arrival notice, the automatic mails' frame task |

**Decisions taken in round 28**

* **The e-mail page replaces round 27's reconstruction**; the P*DA's
  backdrop and title bar stay FieldPdaScreen's (the page sets the e-mail
  title). A text wider than its box is narrowed to fit (the messages'
  font byte is not in the cache).
* **The tone is a song row on the USA disc**: requested as music, the
  room's song requested again when the notice ends (the game streams it
  on a channel of its own).
* **Sort / tone / the read-chain value are kept in colosseum_mail28.lua**
  beside the field save (block 10 +0x442 / +0x443 / +0x444 in the game).
* **The trainer AI's per-category evaluators stay unported**: the
  move-effect table that holds them (357 rows x 5 code pointers) and the
  shared evaluator's shape are written down in FORMATS; 134 evaluator
  functions remain.

**Next (round 29)**: Dakim (battle 213 / 544 -> 2678) from checkpoint
`d28b_s00w` (S1_out after the second whiteout, money 87): the party needs
levels and the zone's trainers do not come back - level where battles
repeat (the Pyrite Colosseum's challenges, Phenac Stadium if open), earn
money for HYPER POTIONs, consider the earlier story's missed snags; then
grandpa (3535) and the lab. A foe item in play (Dakim's item judgement
declined every roll: check its conditions against the code).
The P*DA's Prev / Next glyph (element 0x74's last row: a sprite on
menu_013 that does not look right), the e-mail picture viewer (attachments,
0x801D19A4), the battle camera (code), PC storage / coupons.

## Where round 27 left it (2026-12-13)

E-mails are the game's (native 173, the P*DA's e-mail entry, reading sets
the row's flag), the world map lists only the places whose flags are set
(from code), and a new POKeMON's first moves follow the game's constructor.
The story turned out to need Mt. Battle before the lab: Agate sets
Mt. Battle's map flag (1070) once mail 0 is READ, and the lab's place
(3535) only after Mt. Battle (2678) - round 26 reached the lab's front only
because the placeholder map listed every room. Played in the real app: the
heal at Agate, the mail, 1070, Mt. Battle's base and zone 1 (four trainers
won, the fifth lost). `PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| import | `Mail27Import.lua` (+ 2 lines in `FieldImport.lua`), `init.lua` 27 | the mail table, the map's places + neighbours |
| run time | `field/Round27.lua` (+ 1 line in `FieldScripts.lua`), `field/Mail27.lua`, `field/Gift27.lua` | native 173, the e-mail page, read flags, the map rule, the save repair, the constructor's moves |

**Decisions taken in round 27**

* **The received list is saved beside the field save** (colosseum_mail27.lua,
  written with every field save and ignored when no field save exists), not
  in the game's block 10 layout.
* **The e-mail page is a reconstruction** over the P*DA page (the game's
  own windows, 0x8004C120, are not read); newest first, unread marked.
* **The map stays a list** in the table's order (the map model, its parts
  and the cursor's neighbour table are imported but not drawn).
* **Save repair** for older saves: n173(k) followed at once by n78(f) - the
  mail came when f was set (RECONSTRUCTED; caught mail 0, not mail 31).

**Next (round 28)**: from checkpoint `d27b_s04` (D2_valley_1, healed) or
`d27c_s00w` (after the whiteout, Outskirt Stand): Mt. Battle zone 1 in one
go (nine trainers 204-212, Dakim 213 / 544 -> 2678) - the party needs
levels / healing items (D2_pc_1F's mart opens only after 2678; Agate's
mart sells 21 / 22); a driver "retreat and heal" rule; then grandpa (3535)
and the lab (D1: the garage via The Under's subway, keys 509 / 510 / 511);
the automatic mails (0x801D2764), the arrival notice; a foe item in play
(Dakim's trainer row carries item 21); the 0xF139 evaluators (from
0x8023A308's calls); the battle camera (code); PC storage, coupons, .wzx,
win / lose motions.

## Where round 26 left it (2026-12-13)

Item numbers now go through the game's own lookup array (key items 500..547
= rows 349..396 FROM CODE), each item row brings its hold effect and its
effect row, the trainer AI's item judgement is the code's (kinds 1..7,
conditions 0x2E..0x33, profile bytes +0x05 / +0x0F / +0x14), the e-files
have their cover question and text, the prize has its player-level term and
x2 multiplier, native 170 (a line an actor touches) runs, and gift POKeMON
without listed moves get their level-up moves. The story went on in the real
app from round 25's checkpoint: Agate Village (1056, 2580), the cave and the
shrine (195, 196, 197, 525, 198), the grandparents' house (2582, 1066, 1067,
1068), the Pyrite police (2853) and the lab's front (D1_out, 3532).
`PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| import | `Items26Import.lua` (+ 2 lines in `FieldImport.lua`), `init.lua` 26 | the number -> row array, hold effects, the AI item kinds (effect rows) |
| run time | `field/Round26.lua` (+ 1 line in `FieldScripts.lua`), `field/Items26.lua`, `field/Efile26.lua`, `field/Gift26.lua`, `field/Line26.lua`, `battle/Prize26.lua`, `battle/Battle26AI.lua` | lookup, e-file lines, gift moves, native 170, prize terms, AI item judgement |

**Decisions taken in round 26**

* **The item getter is found by its code shape** at import (not by its
  address); Items24's + 151 stays only as the fallback for an older cache.
* **The AI's item conditions are the code's**; round 25's Gen 3 lists are
  replaced when the cache has the effect rows. Kind 6 and condition 0x33
  never score, as in the game.
* **Native 170 is a swept circle against a segment**; f5's role is not
  followed (RECONSTRUCTED).
* **A gift without moves gets Gen 3's initial moveset** (RECONSTRUCTED,
  the game's creation function not followed).
* **The world map still lists every place** (the game's unlock rule is not
  found; the driver goes where the story's lines send Wes).

**Next (round 27)**: from checkpoint `d26d_s37` (the lab's front, 3532):
heal first (the party is mostly fainted: Pyrite building's machine or
Agate's PC), then the lab (D1_labo_1F / B1-B3 / the garage: its lifts and
key doors), native 173 (the P*DA's e-mails), the world map's unlock rule,
a foe switch / foe item in a played battle (trainers with items: profiles
84-92 / 245), the PC storage screens and the coupon exchange, the battle
camera (it faced a wall in the shrine), .wzx effects, win / lose motions.

## Where round 25 left it (2026-12-13)

Treasure boxes are the game's now (the floor load, common function 10's
needed flag, the open: clip, sound, taken flag, the content by its give
kind with the game's lines and the item jingle), trainer battles pay PRIZE
MONEY by the game's formula (the Pyrite Colosseum banks it in flag 0xA9E
and natives 183 / 187 / 188 / 133 pay it out), the foe SWITCHES and USES
ITEMS from its trainer row's eight items by the AI profile's rolls and the
disc's points, part of the per-move-category table is applied, and native
152's losses white out as 102's do. The story went on in the real app from
round 24's checkpoint: building 4F's after-Colosseum scenes (1036-1041,
battles 126 / 129), M2_out's row 19 (battle 132, 1042), the Pyrite cave.
`PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| import | `Box25Import.lua` (+ 2 lines in `FieldImport.lua`), `init.lua` 25 | boxes, class pay, battle kinds, each battle's kind, each trainer's class + items |
| run time | `field/Round25.lua` (+ 1 line in `FieldScripts.lua`), `field/Box25.lua`, `battle/Prize25.lua`, `battle/Battle25AI.lua` (+ 1 line in `Battle24AI.lua`), 2 lines in `FieldBattle18.lua` | boxes, prize money + 133 / 183 / 187 / 188, foe switch / item, category points, 152's whiteout, the HUD's floor after a placement |

**Decisions taken in round 25**

* **Boxes are field actors** (drawn, walled and faced like NPCs) added after
  each `placeNpcs`; the open uses the game's own reach (10 x 1.2 beyond the
  player's radius, 40 degrees: 0x8018CD08) - round 6's NPC reach (75
  degrees) opened a box beside the building's heal machine.
* **Prize money from code**; the player's own-POKeMON term of the level and
  the x2 effect are left out. The jingle 0x3CA is a song row: requested as
  music, the room's song requested again after the lines.
* **The AI's switch / item / category tests stay RECONSTRUCTED** from the
  editor's names (only "HP is low" is read from code); the points, the
  trainer's items, the items flag are the disc's.
* **No teleport aid in the driver** from this round: a walk that fails ends
  the step (`TELEPORT=1` brings the old aid back).
* **Wes on the floor after 4F's arrival**: the HUD's "floor -" was only
  "no walk since the placement" (native 59 already snaps him); the HUD now
  looks the floor up after any move that is not a walk.

**Next (round 26)**: from checkpoint `d25l_s125` (the cells opened, 1030):
what Pyrite wants after 1030 / 1048 (the police's 1049, the guild, the
world map's next place - Agate / Relic Cave / Mt. Battle), the remaining
per-move-category families (decode 0x802126C4's item kinds and the 0xF139
evaluators from code), items 538..547's lines, the PC storage and the
coupon exchange, then the battle camera, .wzx effects, win / lose motions.

## Where round 24 left it (2026-12-12)

The trainer AI is FOUND: the trainer row's +0x06 is an AI profile index, the
profiles roll switch / item / combo chances, and every action is a POINTS
judgement over a table of named conditions (FORMATS "The trainer AI -
FOUND"). The foe now picks its move and target by the disc's points.
Native 95 is a room change (round 14 played it as a sound): Pyrite building
4F's scene now leaves the room as the game does, and an entry past a room's
list lands at the origin for the room's script to place Wes. Key items given
by the scripts (500..) now exist in the bag (rows 350.. + 150), a method-4
row can name a press-A plane, and a continued game keeps its saved spot (the
spawn used to overwrite it). The story went on in the real app from round
23's checkpoint through the building (2F-4F), 2570 / 2522, 2521, 1027, the
windmill (1028 / 1029), D4_out (1031), the windmill's item scene (2743 /
2744 / 1032) and the Pyrite Colosseum (ENTER, four rounds won, native 216
heals, prize, 1033). `PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| import | `Ai24Import.lua` (+ 2 lines in `FieldImport.lua`), `init.lua` 24 | AI profiles, AI conditions (points + label ids), each trainer's profile |
| run time | `battle/Battle24AI.lua` (+ 2 lines in `BattleApp.lua`), `field/Warp24.lua` (+ 1 line in `FieldScripts.lua`, 1 in `Field22.lua`), `field/Items24.lua`, `field/Link23.lua` (+ 2 lines) | the move / target judgement by points; 95 + entries past the list; continue keeps its spot; key items; method-4 press planes |

**Decisions taken in round 24**

* **The AI is a points system and the port keeps it data-driven**: the
  points come from the disc; each condition's test is written from the
  developers' editor names (RECONSTRUCTED), the ~320 per-move-category
  conditions are not applied yet, the switch / item rolls are counted but not
  acted on (no foe switch / foe item in the battle yet).
* **Native 95 = native 125 without the sound** (from code); an entry index
  past the room's list = (0, 0, 0) facing 0 (from code).
* **Key items = item rows 350.. as 500..** (RECONSTRUCTED from the table's
  shape and the scripts' numbers; the game's lookup is not found).
* **Treasure boxes are found but not ported** (common_rel r13 - 0x7964,
  0x1C-byte rows; the floor load 0x80112FEC; FORMATS) - the Pyrite police's
  cell key (500) is two of them, needing 2802 (cleared by the police's Pre
  once 1035 is set, as it is by now) or 1043, so 1030 waits for the cave.
* **The driver**: plans through come-near doors (their collision left out of
  the plan, a door that never opens is dropped after three stalls), a finer
  grid (2.5, thin NPC margin) when the normal plan falls short (a gap beside a
  trainer), arrival planes exempt only while touched, `touch` (walk into a
  script plane), `useitem` (field menu -> ITEMS -> USE by keys), a battle
  player that heals, switches and weakens Shadow POKeMON before the Snag.

**Next (round 25)**: from checkpoint `d24p_s82` (the Pyrite Colosseum won,
1033): what M2_out's main wants after 1033 (2504 is already set, so its box
scene F24 does not run - find the next trigger), the Pyrite cave (M2_cave_*,
1043-1046, Miror B.), treasure boxes (import + the floor load's placement +
common function 10's opening) so the cell key appears, the police cells
(1030), Battle24AI's switch / item actions with the foe switch and foe items
in the battle, the per-move-category conditions (decode the 0x8023xxxx
evaluators), native 187 (the Colosseum prize money) and 188; then the
battle camera, .wzx effects, win / lose motions, PC storage, the coupon
exchange.

## Where round 23 left it (2026-12-12)

Doors are the game's now: native 96's real states (open / open at once /
close / close at once), the door's collision object hidden while it is open,
its open flag kept (an opened door stays open, restored at the floor load),
its needed flag, and the come-near planes - round 8's doors never touched the
collision, which walled off the Pyrite police's cells and the guild's inner
room. Interaction rows pass their parameters to the functions they run (a
press-A YES / NO opens door L1), items used on a spot (method 4 / native 17)
work, and singles / doubles come from the battle's STYLE (byte +1), not byte
+2. The "talk thread busy for minutes" was a second talk started by A while
the first still ran, whose message box was replaced: fixed (one window, one
talk). The story went on in the real app from round 22's checkpoint: the
police (1020), the guild's inner door, the guild leader (1022), the guild's
scene (1023), back to Phenac to heal, into the building and a won battle
(101). `PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| import | `Door23Import.lua`, `Battle23Import.lua` (+ 3 lines in `FieldImport.lua`), `RoomLinks.lua` (+ link parameters), `init.lua` 23 | the door table, the battle styles + each battle's style, interaction parameters |
| run time | `field/Door23.lua` (+ 1 line in `FieldScripts.lua`), `field/Link23.lua`, `field/Talk23.lua`, `field/Press23.lua` (+ 1 line in `FieldEvents.lua`), `battle/Battle23.lua` (+ 1 line in `BattleApp.lua`); `FieldScripts.runFunction` / `FieldEvents` pass link parameters | doors, items on a spot, the message queue + no second talk, the press-A plane Wes faces, singles / doubles |

**Decisions taken in round 23**

* **The door table is the authority** for door state (flag + collision);
  round 8's distance rule is switched off for every door the table knows.
* **Interaction parameters are locals 1-4** of the function they run; runs
  without parameters keep round 6's locals.
* **Reconstructed**: method-4 rows run when an item is used next to their
  plane (radius + 6); the press-A plane Wes faces wins (within 90 degrees,
  by angle then distance); a message asked for while a box is up waits for
  it; A starts no talk while a talk thread runs; a door's animated wait =
  the matched prop's clip length.
* **The common script is still not run**: its door function (5) is one
  native 96 call, which Door23 now runs as the game does; WARP / lifts / PC
  keep the port's code.
* **The trainer AI is still not found** (FORMATS "The trainer AI").

**Next (round 24)**: from checkpoint `d23e_s58` (building 1F, battle 101
won): the building's 2F / 3F / 4F (4F's scene sets 2570 / 2522 - the only
way to the roof, which no floor joins to the ground), its heal machine (press
A, native 83), then Pyrite (1027), the windmill (1028 / 1029, Duking), the
police's cell key (item 500 on the method-4 planes -> 1030), D4_out (1031,
the world map), the windmill again (1032), the Pyrite Colosseum through
M2_out's script link (function 31 -> M2_enter_1F; receptionist, 4 rounds,
native 216 heals). The driver needs: planning through come-near doors and
script doors (building 1F's door 164 opens by function 12), a stronger
battle player. Then: the trainer AI, the battle camera, .wzx effects, win /
lose motions, PC storage, the coupon exchange.

## Where round 22 left it (2026-12-12)

The new game starts where the cartridge puts Wes (the shop's entry 1,
read from the prolog-stored entry table the floor table names), and the
transition rules are read from start.dol: the restart place (state words
5 / 7 / 8), native 161's one-shot override, native 246, and native 102's
whiteout after a lost trainer battle (money halved, healed, warped, fade-in)
are ported. Flags 2126-2173 are the Shadow table's SNAGGED flags, set by the
port's snag. The common script was found inside common_rel. A saved game
continues where it was saved. The story was played in the real app with
keys from a true new game (with the driver's own checkpoints between runs)
through the mayor's house, the first real Snag (MAKUHITA), a Phenac
Cipher Peon (BAYLEEF snagged), Drig, Kaib, the PRE GYM's four battles and
Calda in Pyrite (one counted teleport). `PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| import | `RoomRel22.lua` (+ 1 line in `ColosseumImport.lua`), `Shadow22Import.lua` (+ 2 lines in `FieldImport.lua`), `init.lua` 21 | entry points only the prolog stores (3 rooms); the Shadow table's met / snagged / gate flags -> `colosseum_shadow22.lua` |
| run time | `field/Field22.lua` (+ 1 line in `FieldScripts.lua`, 2 + 1 in `FieldBattle18.lua`, 3 in `Field21.lua`) | 161 / 246, the restart place, the whiteout, flags 2480 / 3589, the snagged flag, continue where saved; the new game's entry = state 8; 118's re-shown parts re-keyed |

**Decisions taken in round 22**

* **The whiteout is the game's**: native 102's code decides (row byte +2,
  nobody standing); the port's round-21 "heal in place" after a lost 102
  is removed. Byte +2 is NOT the double-battle flag round 18 thought (the
  port still uses it for that: **to check**).
* **Continue where saved** (RECONSTRUCTED: the room and spot are kept in
  `colosseum_field22.lua` beside the save; the game keeps them in its own
  save block).
* **The common script is documented, not run**: the port's WARP / door /
  lift / PC code stays; running it is a later step.
* **Reconstructed**: the whiteout's order within the frame, no warp sound;
  the entry table read by shape when the data section has none.

**Next (round 23)**: drive on from the round-22 checkpoint (Pyrite's
police, 1020; the driver could not face the officer behind the desk): the
guild, the windmill, Duking, the Pyrite Colosseum (ENTER,
4 rounds with the 216 heals); run the common script's functions instead of
the port's stand-ins (WARP fade, door, lift); the trainer AI (the field
accessor 0x801FB1C0 lead; the battle code around 0x8020xxxx-0x8023xxxx);
check row byte +2 vs singles / doubles; the battle camera, .wzx effects,
win / lose motions, PC storage, the coupon exchange.

## Where round 21 left it (2026-12-12)

The game's own floor table is read: every room id names its archive (123 /
123 field rooms), and each room's Sound / Modify / Pre / Main / Post
functions come from it, with Post run when the room is left. A fresh save
starts the NEW GAME where start.dol puts it (the Outskirt Stand's shop, its
bag), and the story's first steps run by themselves from there in the real
app with keys only: the opening, Willie (10), the world map to Phenac, the
arrival + Folly (14), the gate scene (996 / 997). `PROGRESS.md` has the
numbers.

| Piece | File | State |
|---|---|---|
| import | `Floor21.lua` (+ 9 lines in `FieldImport.lua`, `init.lua` 20) | the floor table (by shape) -> `colosseum_floor21.lua`; the importer's room map corrected by it; the new game's floor / entry / bag (start.dol code shape) |
| run time | `field/Field21.lua` (+ 1 line each in `FieldScripts.lua` (natives, setup range), `Field.lua` (start), `FieldBattle18.lua` (no heal on a lost 152)) | phases (Post on leaving, Main from the table), 118 = collision objects, 216 heal, 158 window 0x43 choice, 180 in Post, 161 kept, the new game's start + bag, the win line's name |

**Decisions taken in round 21**

* **Room ids are looked up now** (the floor table); round 8's matcher stays
  for anything the table does not name (nothing on the USA disc).
* **Native 118 drives collision, not characters**: the k-th .ccd object's
  parts leave the collision (reconstructed: the runtime list = the .ccd's
  object order; the model piece is not hidden).
* **The new game starts on the disc's floor** with no milestone when there
  is no save (the harnesses' NO_LOAD keeps the old start).
* **A lost 152 battle is not healed by the port** (the script heals: 216).
* **Reconstructed**: the win line's "Player" replaced by the player's name.

**Next (round 22)**: a walking route through Phenac to the PRE GYM and the
Pyrite Colosseum in the real app (round 21's driver plans paths over the
collision but Wes oscillates near (38, 211) on the way to the stadium - the
driver's 8-way steering, not the game); the whiteout warp (161's floor /
entry) after a lost 102 battle; who sets flags 2126-2129 (the Shadow / snag
flags?); the trainer AI (not found: the battle command tables are listed in
PROGRESS); the battle camera; .wzx move effects; trainer win / lose motions;
PC storage; the coupon exchange.

## Where round 20 left it (2026-12-12)

The early story's battles were played in order from the scripts (room
entry / talk at the story point before each milestone), with EXP, levels
and moves carried over. The trainers now fight with their rows' IVs / EVs
(0 / 0 on the early story trainers: round 18 gave them 15), which was the
main reason battle 110 was nearly unwinnable. The Shadow rules are read
from start.dol: the heart gauge (points from the Shadow table, changes per
action x the nature's pair), the moves a Shadow POKeMON shows (SHADOW RUSH
+ "????"), Hyper Mode (entering on SHADOW RUSH, the eight outcomes, CALL),
the catch-rate byte. `PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| import | `Battle20Import.lua` (+ 2 lines in `FieldImport.lua`) | cacheVersion 19: trainer POKeMON IVs / EVs / items (3,388 rows), heart points per Shadow id (48), the heart tables (6 actions, 25 natures, 8 pairs), move rows 356 / 357 -> `colosseum_battle20.lua` |
| rules + battle | `battle/Battle20.lua` (+ 1 line in `battle/BattleApp.lua`) | foes' stats from IVs / EVs (0xFF drawn), the player's nature in battle, Shadow moves by heart level, SHADOW RUSH, Hyper Mode + its outcomes, CALL, the gauge's action 0 / 2, a Shadow POKeMON's EXP kept back, the forget-a-move menu, the trainers' throw (row 1), a hit blink, a move with no foe left skipped |
| HUD fixes | `battle/Battle19.lua` (two anchored blocks) | the heart strip's fill = counter / max; the name narrows and the gender mark stays before "Lv" |
| field | `field/Field20.lua` (+ 1 line in `FieldScripts.lua`, 1 in `FieldSummary17.lua`) | action 1 every 256 steps for the party's Shadow POKeMON; the summary's Shadow aura (reconstructed look) |

**Decisions taken in round 20**

* **The story chain is driven by story points, not by walking**: each step
  sets the story point just before the battle's milestone, loads the room
  and lets the room's own script start the battle (its main function on
  entry, or the NPC's talk function with A); one flag the game sets by code
  (which of three Cipher Peons waits in Phenac: 2127-2129) is set at
  random by the driver. Two scenes whose entry condition the port does not
  meet (Phenac Stadium's four battles, the Pyrite Colosseum's four) were
  started by calling the room's own function 4 directly. The party carries
  everything between steps and is healed between them (the PC's heal), not
  between the Colosseum's rounds. Calda (battle 53, Pyrite) never showed
  at its story point and was not played.
* **Foe Shadow POKeMON show only SHADOW RUSH** (full gauge, start.dol's slot
  rule applied to both sides).
* **Reconstructed**: SHADOW RUSH as typeless (its row's type byte is 0), what
  the Hyper Mode outcomes do beyond their lines (no "return to the BALL"
  switch: its line is the "doesn't know how" one), a "step" = 12 units
  walked, Hyper Mode ending with the battle, the Shadow aura's look, the
  forget menu's layout, the trainers' throw row (row 1 by its timing words),
  the hit blink; the AI (start.dol's AI is not found).

**Next (round 21)**: the AI from start.dol; the battle camera (not found in
the archives: the battle code); move effects (.wzx scenes: their roots are
not scene_data); the trainers' win / lose rows; why the stadium /
Colosseum scenes and Calda do not start on their own; native 216 between
the Colosseum's rounds (a heal?); the mayor's-house scene replay seen in
the port (its main loop starts the rematch path); the trainer name
"Player" in the win line (should be WES); Snag Balls in the new
game's bag (the bag is empty: the first Snag in the story is not possible
yet); the PC's POKeMON Storage (0x26-0x2F), the coupon exchange (0x83).

## Where round 19 left it (2026-12-12)

The battle HUD follows the game's own rules: the HP boxes show the pieces
start.dol's two element callbacks pick per state (plain / Shadow frame, EXP
or heart strip, the foe's box without numbers or strip), the POKeMON's face
in the frame (poke_face), the status sprite, the HP bar's three colours with
the drain under it, the EXP bar. PKMN, ITEMS (HP items + balls), CALL and
the KO switch work; EXP and level-ups (moves from the disc's level-up lists);
Shadow POKeMON are known from the trainer rows and a ball on one is a Snag.
`PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| import | `Battle19Import.lua` (+ 2 lines in `FieldImport.lua`) | cacheVersion 18: species face ids, the face table -> poke_face textures (827 files in the cache), level-up moves (386 species), Shadow ids on trainer POKeMON rows (108), the Shadow table (48 used rows) -> `colosseum_battle19.lua`, `colosseum_faces/` |
| HUD + actions | `battle/Battle19.lua` (+ 1 line in `battle/BattleApp.lua`) | HP boxes by the callbacks' rules, faces, status, bar colour + drain, EXP / heart strips, an atlas fix for sprite rows 17 / 63, the message box on the field's message art; PKMN (window 0x63), ITEMS (bag list), CALL, the KO page, Snag (Gen 3 catch), EXP / level-ups / moves, trainers' lines (fight + tool_fight) |
| rules fix | `battle/BattleRules.lua` (one line) | no move runs once the other side is out of POKeMON |

**Decisions taken in round 19**

* **Wrap, don't fork**: round 18's battle stays; `Battle19.install` wraps
  `BattleApp`'s methods (draw, next, keys, runTurn, writeBack). Switches,
  items, balls and calls run before the moves of the same turn (Gen 3
  order) and only the rules' events are played.
* **The box shows what the events have shown**: the rules run a whole turn
  at once, so each POKeMON keeps a shown HP / status that changes only when
  its "hp" / "status" event plays (round 18 showed the turn's end HP early).
* **Reconstructed**: the atlas fix (sprite rows naming menu003 that have a
  same-size twin on the window's other atlas), the two no-callback pictures
  hidden, the gender mark glyphs, the message box backing, the party page /
  bag layout in battle (the field's), the ball bonuses, the catch rate =
  the Shadow table's first byte, the heart gauge drawn full, CALL without
  Hyper Mode, "did not learn" instead of the forget menu, a caught Shadow
  POKeMON joining the party (the PC box when six).
* **Battle 110 unseeded**: the new game's two still lose most runs (14 / 400
  seeds win with the driver's choices; Potions do not change that); played
  unseeded in the real app: lost in 6 turns.

**Next (round 20)**: the battle camera (fight_common / the battle code),
Hyper Mode + the heart gauge's real value (the Shadow table's raw words,
purification), Shadow moves, the summary's Shadow aura, the forget-a-move
menu, the battle's own bag / party code (start.dol) instead of the field's
pages, the trainers' throw / win / lose motions, move effects (.wzx), the PC's
POKeMON Storage (0x26-0x2F), the coupon exchange (0x83).

## Where round 18 left it (2026-12-12)

Story and trainer battles run: natives 102 / 152 open the battle's own
stage, the trainers' battle models and both sides' POKeMON models with
their .pkx motions, a 2-vs-2 double on the game's command / move / HP
windows with the battle lines from the disc, and the result goes back to
the script (103 / 152). A sight-line trainer in Pyrite (battle 110) was
played start to finish in the real app with pushed keys and won. The PC
model's black streaks are fixed (the base map's colour op). `PROGRESS.md`
has the numbers.

| Piece | File | State |
|---|---|---|
| battle tables | `BattleImport.lua` (+ 2 lines in `FieldImport.lua`) | cacheVersion 17: battle rows (kind, style, battle field, sides + controllers), the battle-field table -> scene -> the `_bf` stage archive, trainer -> battle model (start.dol's model table), the type chart + categories (start.dol, by shape), fight_common's `fight` / `tool_fight` text -> `colosseum_battle18.lua` |
| motions | `PkxImport.lua` (`motions`) | every .pkx motion row's animations + timing words (`mot`) |
| battle menu art | `UiAssets.lua` (one line) | fight_common's menu textures (menu001, menu_048) imported |
| rules | `battle/BattleRules.lua` | Gen 3 stats, damage, stages, accuracy, priority / speed, crits, STAB, the disc's chart, PP, status (sleep / poison / burn / paralysis / freeze / confusion / flinch), ~70 of the Gen 3 effect numbers, multi-hit, recoil, drain; KO switch; win / loss; a seedable RNG; the AI (reconstructed) |
| lines | `battle/BattleText.lua` | the fight table's variables filled (codes' meanings reconstructed from use) |
| scene + menus | `battle/BattleApp.lua` | stage + trainers + POKeMON (FieldActor skinned meshes), idle / attack / special / hit / faint motions, intro sweep, windows 0x4B / 0x4C / 0x45-0x48 + the message line, target pointer, event queue |
| natives | `field/FieldBattle18.lua` (+ 1 line in `FieldScripts.lua`) | 102 / 152 block the thread and run the battle over the field; 103 = 2 won / 3 lost; 152 resumes 0 / 1; HP written back to the party |
| streak fix | `HsdScene.lua`, `CmdlFormat.lua`, `render/CmdlMesh.lua` | the base TObj's COLORMAP + any PEDesc blend kept in the cmdl's spare word; RGB_MASK parts drawn as texel colour with brightness as coverage |
| DXT1 alpha | `render/TexAlpha18.lua` (+ 4 lines in `render/TexCache.lua`) | CMPR textures with see-through texels are CPU-decoded to RGBA (LÖVE's DXT1 is the RGB variant) |

**Decisions taken in round 18**

* **The battle is a port layer, not the game's battle engine**: the data
  (moves, chart, categories, trainers' POKeMON, stage, models, motions,
  windows, lines) is the disc's; the rules are Gen 3's formulas written
  out (Colosseum runs the R/S engine) - not read from start.dol.
* **One event list per turn** (pure Lua) played by the scene: the rules
  are testable without LÖVE and a seed replays a battle exactly (the
  harness and the real app gave the same 35 lines for seed 6).
* **Motion rows by shape**: 0 idle, 2 physical, 4 special, 8 hit, 10 faint
  (row 9 = row 8's animation then row 10's).
* **The new game's two POKeMON are under-levelled for Pyrite** (Lv 25 / 26
  against 31-32): most seeds lose; the played battle uses seed 6 (found by
  the same rules run headless) - the battle itself is not changed.
* **Reconstructed**: positions on the stage, the camera, the AI, the KO
  switch (next healthy POKeMON, no choice), which HP box is whose, the
  message box backing, motion timing, the codes in the lines, effects not
  in the list (they do their damage; status-only ones say "But it
  failed!"), abilities / items (none), IVs 15 / EVs 0.

**Next (round 19)**: the KO / PKMN switch menu and ITEMS in battle (the
bag's battle pocket), EXP and level-ups after a win, the Shadow rules
(Shadow moves, Hyper Mode, the heart gauge) and the Snag Machine, the
trainers' pre/post-battle lines (tool_fight, the trainer row's text ids),
the battle camera from the disc (fight_common's cameras / the battle
code), move effects (.wzx), the HP box run-time pieces (face pictures,
status icons), the trainers' throw / win / lose motions; then the PC's
POKeMON Storage (0x26-0x2F), the coupon exchange (0x83), the shadow aura.

## Where round 17 left it (2026-12-12)

The summary shows the POKeMON's 3D model as the game frames it; every
POKeMON model in the cache now skins right; the bag's tab strip, the
P*DA's star / coupon icon / column follow the game; the mart and the PC run
on the game's windows (a purchase, a deposit and a withdraw played in the
real app); The Under's subway guards spot Wes. `PROGRESS.md` has the
numbers.

| Piece | File | State |
|---|---|---|
| models' table | `PkxImport.lua` (+ 2 lines in `FieldImport.lua`) | cacheVersion 16: species -> .pkx archive (start.dol table; Unown by letter; fallback row), per model the size class + idle motion (the .pkx motion table), the summary viewer's zoom switch (run over every species), camera / light constants -> `colosseum_pkx.lua` |
| skinning fix | `HsdScene.lua` (one rule) | single-weight envelope vertices are joint-local only under a SKELETON_ROOT owner: the POKeMON models were torn before |
| summary picture | `field/FieldSummary17.lua` (+ 2 lines in `FieldPartyActions.lua`) | the model in window 0x53's picture box: idle clip, the game's camera / light / root turn, a canvas the box's size |
| menu data | `Ui17Import.lua` (+ 2 lines in `FieldImport.lua`, 3 in `UiAssets.finish`) | the menu archives' fonts' symbols appended to the common fonts (the P*DA star); the coupon rank sprites + thresholds; the bag's tab table -> `colosseum_ui17.lua` |
| bag tabs | `field/FieldBag17.lua` (+ hooks in `FieldBagWindows.lua`) | tints per pocket, the chosen layer, the name over the strip, the money box only in SELL |
| P*DA | `field/FieldPda17.lua` (+ 6 lines in `FieldPdaScreen.lua`) | the coupon rank icon; the entries' column at x - 18 (reconstructed from the reference) |
| mart + PC | `field/FieldShop17.lua` (+ 1 line in `FieldShop.lua`) | native 26's windows (0x62 / 0x60 / 0x61, SELL on 0x59 mode 3); native 24's (0x18-0x1D, 0x24, 0x25) with the savor model; PC item box saved in `colosseum_pc_items.lua` |
| natives | `field/FieldScene17.lua` (+ 1 line in `FieldScripts.lua`, 3 in `ScriptVM.lua`) | 172 (a position into a vector by reference: The Under's guards), 152's note names the trainer + POKeMON |

**Decisions taken in round 17**

* **Data read at import, constants from code**: the species -> model table,
  the zoom switch (a tiny runner over its compare / branch / load
  instructions, so no per-species table is written by hand), the viewer's
  floats, the coupon table, the tab table and the fonts' symbols all come
  from the player's disc into the cache.
* **The menu fonts' symbols go INTO the common fonts' atlases** (one
  SpriteBatch per text stays one draw); a 22 px glyph in an 18 px font is
  cut to the cell (its bitmap starts at the ink, the cut rows are blank)
  and widens the atlas column.
* **"WES" is kept**: the disc's default name (name_entry_menu's presets,
  copied as is by the name entry's code); "Wes" exists on no text of the
  disc - the reference's player typed it.
* **The summary renders every frame into a small canvas** (one skinned
  draw, ~0.2 ms with the JIT off): the idle clip plays like the game's.
* **Reconstructed**: the model's box (the cache's bind-pose box; the game
  measures at run time), point lights as directional, the P*DA column's
  -18 (no code found), the PC model's place, the sell price (half), the
  choice pointer (the hand: its sprite's texture id is not named).

**Next (round 18)**: battles (the field's story battles are notes): the
battle scene (stage DATs, the trainers' battle models, the POKeMON models
now skinned right, their motions from the .pkx motion table), the command
menu and the damage rules (Gen 3); the PC's POKeMON Storage (windows
0x26-0x2F, pcbox_poke_box art); the mart's coupon exchange (0x83); the
shadow aura in the summary (motion ids 0x25 / 0x87); a person listening to
the music against the game.

## Where round 16 left it (2026-12-12)

The music and the effects follow the MusyX runtime's own laws, read from
start.dol; a cheap reverb sits on CC 91; one-shot effects render through
the synth's voices. Only the audio goal was done this round (the summary
picture, the bag's tab icons, the P*DA diffs, the mart, the PC and The
Under's battles move to round 17). `PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| the laws | `MusyXLaw.lua` (+ 3 lines in `SongImport.write`) | cacheVersion 15: the volume table ((i/127)^2), the pan table (-3 dB centre), the MIDI-to-time table, found by shape in the player's DOL -> `colosseum_music.lua` `law`; helpers: volume, pan, CC 7 x CC 11 input (bipolar), controller -> ms, sustain in half-dB |
| synth | `MusyXSynth.lua` | squared volume law + the game's pan; ADSR mode 0 (tables, linear) / mode 2 (controllers: the table's times, dB decay / release); volume commands 0x0D / 0x0F / 0x14 from the current volume through a pool curve; waits / envelopes / vibrato in ticks follow the tempo; sweeps 0x1D / 0x1E; PlayMacro children 0x08; volume / reverb selects 0x40 / 0x46; a macro ending at 0x00 keeps a one-shot sample to its end; the MIDI setups' reverb column -> CC 91 -> a quarter-rate Schroeder reverb fed by one send ratio per block |
| effects | `MusyXEffect.lua` (+ one block in `ColosseumAudio.effect`) | one-shot effects rendered offline by the synth's voices into round 14's one SoundData; held / looping ones (and any still sounding at 6 s) keep round 14's mix |
| engine | `MusicEngine.lua` (+ `law` in `ColosseumMusic`'s play message) | samples: int16 FFI arrays when the JIT is on (all reachable decoded first), Lua numbers decoded on first use when it is off |

**Decisions taken in round 16**

* **Laws from the code, shapes reconstructed**: the tables and the volume
  path (salCalcVolume, the volume input mixer, SetAdsrCtrl, the sweep
  counter) are read; what the DSP does with an envelope over time is not
  (linear for tables, dB-linear for the controller ADSR - the DLS
  convention its half-dB sustain belongs to), nor the sweep amount's scale
  (1/10 cent a step), the game's master volumes (GAIN 0.6 / effects 0.9) or
  its reverb (a stand-in, ~ -14 dB under the dry mix).
* **Samples stay Lua numbers with the JIT off**: an FFI int16 read costs
  ~2x the whole synth in the interpreter (measured 3.2 % -> 6.1 % of a
  core); with the JIT on FFI is free and 4x smaller, so "auto" picks per
  JIT state.
* **The reverb is one send ratio per block** (sum of the voices' send gains
  / their dry gains) x the dry mix, at 8 kHz: ~0.3 % of a core with the JIT
  off instead of a third gain per voice per frame.

**Next (round 17)**: the summary's POKeMON picture (the 3D model), the bag's
tab icons, the P*DA small diffs (coupon icon, star glyph, list x, name
case); the mart (native 26) and the PC (scene 0x391, savor) as the game's
windows with a purchase and a deposit / withdraw played; The Under's sight
battles (native 172); a person to listen to the music against the game
(the envelope shapes, the reverb amount, the master balance).

## Where round 15 left it (2026-12-12)

The field has music: the room's song plays from the player's disc through a
MusyX sequencer and synth of our own, in a thread. The summary has its
other fields and pages; the bag's item actions are the game's list.
`PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| song id -> song file | `SongImport.lua` (+ one line in `FieldImport.lua`) | cacheVersion 14: the sound table's byte +0x03 indexes common_rel's BGM file table (r13 - 0x79EC, read in the music call 0x80165A44); `colosseum_music.lua` rows: game id -> song file + MusyX song id + group, or an effect row |
| songs + sequencer | `MusyXSong.lua` | header, track rows (loop -2 / end -1), regions (notes, controllers, programs, delta-only events), pitch / mod wheel streams, tempo table (BPM, 384 ticks per beat), channel map; per-track loops |
| synth | `MusyXSynth.lua` | the song group's pages / drum pages / MIDI setups, pool ADSR tables / keymaps / layers; voices run their macros in real time (ADSR + ADSR-from-controllers, key off, vibrato, envelopes, key groups, sustain pedal, pitch wheel), stereo 32 kHz, gains ramped per 4 ms block |
| engine + thread | `MusicEngine.lua`, `MusicThread.lua` | one song at a time, 2048-frame chunks rendered ahead (6) in a love.thread; no thread -> main thread with a 4 ms budget |
| the field's music | `ColosseumMusic.lua` (+ one line each in `ColosseumAudio.update`, `Field:quit`, two in `FieldSound14`) | native 104 plays (same id = volume only), 109 volume fades, one QueueableSource, logged + CPU |
| ambient / stop natives | `field/FieldSound15.lua` | 105 ambient loops (effect rows) with volume, 106 stop an id, 153 stop the last ambient; a room load stops the last room's loops |
| summary data | `SummaryImport.lua` (+ one line in `FieldImport.lua`) | species growth / base EXP / types / abilities, the type / ability / nature name tables |
| summary pages | `field/FieldSummary15.lua` (+ anchored lines in `FieldPartyActions.lua`) | info (0x54): types, ability + description, nature line, EXP / next / bar; moves (0x56): type, name, PP, power, accuracy, description, cursor; ribbons (0x58); left / right change page |
| bag actions | `field/FieldBag15.lua` (+ anchored lines in `FieldBagWindows.lua`) | the use / give / toss / cancel rows (common 305-308) bottom-aligned as callback 0x80014C38 places them, greyed for key items; give = a held item |

**Decisions taken in round 15**

* **The song mapping is read, not matched**: the music call's own byte
  (+0x03) and table; native 104's argument is a sound-table row.
* **Music is synthesised in a thread**, not pre-mixed per song: a 2.5-min
  song as 32 kHz stereo PCM would be ~19 MB per song; rendering live costs
  ~1 % of a desktop core with the JIT off (measured in the real app) and
  ~6 chunks (0.4 s) of latency. Decoded samples are Lua numbers (fast with
  the JIT off; 8 bytes a sample - 2.5 M samples for Phenac = ~20 MB in the
  thread; capped at 6 M then dropped).
* **One song at a time**: a song row sent to 105 (the second slot) is logged,
  not mixed in.
* **Reconstructed** (not read from the game's code): the controller -> time
  curve of the ADSR-from-controllers command, the volume curves, the pitch
  wheel's range (2 semitones), the gain; no reverb / chorus. The summary's
  rolled values (personality -> nature / ability; EXP = the level's total)
  stand in until a save keeps real ones.

**Next (round 16)**: listen-check the music against the game and fix the
curves (ADSR controller curve, volume, reverb send CC 91 as a cheap
reverb); the effects' vibrato / pitch sweep / ADSR (the effect renderer
still drops them); the summary's POKeMON picture box (the 3D model); the
bag's tab icons and the P*DA small diffs (coupon icon, star glyph, list x,
"Wes" case); the code that builds the bag's action list (pockets, PC);
the mart (native 26), the PC (scene 0x391), The Under's sight battles
(native 172).

## Where round 14 left it (2026-12-12)

The field has sound: the menus, the P*DA and the scripts' effects play
from the player's disc. The party's actions and the summary are the
game's windows. `PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| MusyX banks | `MusyX.lua` | sdir, DSP-ADPCM, proj effect groups, pool macros -> voice timeline -> 32 kHz mono mix |
| sound at import | `SoundImport.lua` (+ one line in `FieldImport.lua`) | cacheVersion 13: one .bnk per bank (ADPCM kept), the game's sound table, the songs kept |
| the player | `ColosseumAudio.lua` (+ one line each in `field/Field.lua` x2, `FieldMenuFlow.lua`, `FieldGadget.lua`) | id -> effect, rendered once, logged; looping effects |
| script sounds | `field/FieldSound14.lua` (+ one line in `FieldScripts.lua`) | native 95 plays, native 104 logged with its song row |
| party actions + summary | `field/FieldPartyActions.lua` (+ one line in `FieldBag.lua`) | window 0x6B (summary / switch / item / cancel rows), switch swaps; summary = windows 0x53 + 0x54 (info page) |

**Decisions taken in round 14**

* **ADPCM stays ADPCM in the cache**, decoded the first time an effect
  sounds (3.5x smaller than PCM; a few ms per effect with the JIT off).
* **An effect is pre-mixed** from its macro into one SoundData and kept
  (one Source per effect, no Lua mixing per frame - the Android choice);
  the macro features that change sound over time beyond volume ramps
  (vibrato, sweeps, ADSR tables) are left out for now.
* **Music is scoped, not played**: the song rows and native 104's ids are
  known (M1_out asks for song 3); the song -> file mapping, the sequencer
  and the song group's programs are round 15's.
* **The summary's fill colour and value placement are reconstructed**
  (the callbacks are not read); the POKeMON picture box stays empty.

**Next (round 15)**: music - find the song id -> bgm file mapping (the
song call 0x8016761C / 0x800F9318), a sequencer over the song regions
(notes -> the song group's pages -> macros, MIDI setups), played as
per-note Sources or a short pre-mix per region; the summary's other pages
(windows 0x55+: moves, status) and its POKeMON picture; the bag's five
actions (window 0x5A's callback labels in native 16); the P*DA small diffs
(coupon icon, star glyph, list x offset, name case); the mart (native 26)
and the PC (scene 0x391, savor) as the game's windows; The Under's sight
battles (native 172).

## Where round 13 left it (2026-12-12)

The open P*DA fills the screen like the user's reference; the bag is on its
game window. `PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| the P*DA page | `field/FieldPdaScreen.lua` (+ one line in `FieldBag.lua`) | device clip -> the eye dives into the main screen -> the full-screen page: 0x71 / 0x72 (flag 0x3F0 layout) / 0x97 card / 0x98 arrows / 0x99 rings / 0x9A lines + description; leaving fades to black (0.8 s) |
| the card's state | `field/FieldCard.lua` | trainer ID + play time in their own save file |
| the bag | `field/FieldBagWindows.lua` (+ one line in `FieldBag.lua`) | window 0x59 (list, cursor bar, pocket strip, title, description) + 0x5A for an item's actions |
| messages | `MsgTable.lua` | cacheVersion 12: codes 0x38 / 0x53 with their argument byte |
| menu art | `UiAssets.lua` | + pcbox_poke_box (menu_037) |

**Decisions taken in round 13**

* **The P*DA's framing follows the user's reference**: the device opens as
  the game's code plays it, then the camera dives into its main screen and
  the page covers the whole view (the backdrop colour is the reference's;
  the game's own source of the full-screen green is not read - leads in
  FORMATS.md: window 0x10D's full-screen fill, the lights switched off).
* **pda_bg is not the P*DA page's background**: in the code only the
  Strategy Memo (0x80044630) loads pda_bg / pda2_bg; the main page has none.
* **Sprites that do not fit their texture borrow the window's atlas** (run
  time, by the cache's texture sizes) rather than a fixed exception list.
* **Font per role** on the P*DA (the messages' code 0x07 argument, read on
  the disc; the cache's text drops it): a later cache could keep it.

**Next (round 14)**: audio - MusyX sample directory + DSP-ADPCM decode at
import, then the sound-effect ids (proj / pool macros) to the menu sounds
the code already counts; the party / summary on window 0x53 (full screen:
its flag-0xA0 fill sprite) and the action windows; the mart (native 26);
the PC (scene 0x391, savor); the bag's tab icons; The Under's sight battles
(native 172); battles from the trainer tables.

## Where round 12 left it (2026-12-11)

The field menu stands on its own; the 3D device belongs to the P*DA, as in
the game's code. `PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| the field menu's flow | `field/FieldMenuFlow.lua` (+ one line in `FieldBag.lua`) | start.dol 0x8000D710: half-dim 0 -> 50 over 20 frames, window 0x41 at its place, a choice closes it at once (animation 7 over the next page's start), the page returns -> the window runs again; sounds from the window's sound set (counted) |
| the device | `field/FieldGadget.lua` | MODE "pda" by default (only the P*DA - scene 0x392, native 27 - loads pda_00); "all" stays as an option |
| common_rel's tables | `RelModule.lua`, `ColosseumTables.lua` | cacheVersion 11: the prolog's relocations -> the DOL globals -> sound sets, trainers, trainer POKeMON, battles, scenes -> `colosseum_tables.lua` |
| opponents | `field/FieldTrainers.lua` (+ one edit in `FieldScripts.lua`) | native 102's battle -> trainers -> POKeMON named in the battle note |
| party page | `field/FieldPartyWindows.lua` | window 0x63's slot rectangles and prompt line; slot contents still round 9's |
| message box | `field/FieldSkin.lua` (msgRect) | window 0x40's rectangle |

**Decisions taken in round 12**

* **The game's order is the default** (the user's correction): no device
  behind the field menu, party or bag; the device opens after P*DA is
  chosen, while the menu window slides out. Round 10's "all" stays
  reachable by setting `FieldGadget.MODE = "all"`.
* **Tables through the prolog, not by shape**: a table the DOL reads
  through a global is found by that global (an address in the code); its
  count is the global beside it. Trainers / POKeMON / battles / scenes /
  sound sets are read this way; the older shape searches stay.
* **The cursor stays where it was** when the field menu runs again
  (reconstructed: the game's cursor field is not read).
* **The harness clock**: menu strips run on a virtual 60 Hz clock (one
  harness frame = one game frame) so the shots show the game's timing.

**Next (round 13)**: bag and mart (scene 0x38F: pocket_menu's script and
its windows), PC (scene 0x391: pcbox_menu, with its 3D model), summary and
the party's action windows as game windows; the party slot callbacks;
audio (the sound ids are known now); The Under's hideouts (native 172, the
story point); battles from the trainer tables.

## Where round 11 left it (2026-12-11)

The menu system is read as DATA: the game's windows, their elements and
their animations come from the main executable; the field menu and the P*DA
are now the game's own windows. `PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| window tables (import) | `UiLayout.lua` | cacheVersion 10: the four getters next to the sprite table's -> 272 windows, 4,818 elements, 431 animation commands, the sprites BY ROW INDEX -> `colosseum_layout.lua` |
| windows (run time) | `field/GameWindows.lua` | draws a window's elements (sprite stretched to the element, mirrored widths, alpha x window colour); the animation interpreter (moves with the three curves, colour / scale fades, waits, loops, sprite swaps) at 60 Hz |
| field menu + P*DA | `field/FieldWindows.lua` (+ one line in `FieldBag.lua`) | window 0x41 on the device's screen (MODE "all") or at its own place (MODE "pda"); open / close / button animations 1 / 7 / 0x10 / 0x15 from the controller; the P*DA = windows 0x71 / 0x72 / 0x97-0x9A; Snag List and Strategy Memo pages |
| scenes | `field/FieldScene11.lua` (+ one line in `FieldScripts.lua`) | natives 3 / 6 (start a thread, wait for it), 127, 211, 217 from the gift data; the characters' BEHAVIOUR loops (row +0x10: trainers' sight lines live) |
| battle groundwork | `ColosseumBattleData.lua` | the move table (354 rows, 11 columns) and the six gifts of native 217 -> `colosseum_battle.lua` (nothing battles with them yet) |

**Decisions taken in round 11**

* **The game's menu framework is ported, not re-laid-out**: a window is
  drawn from its rows; per-menu code only picks windows, cursor element
  and animation ids (read from that menu's controller in the DOL).
  Round 9 / 10 layouts stay for the menus not moved yet (party, bag,
  summary, mart, PC) and as the fallback for an older cache.
* **The gadget stays on all menus** (the user's choice): window 0x41 is
  scaled into the device's main screen and clipped to it; MODE "pda"
  shows the game's own placement. The P*DA's pages are drawn at the game's
  places over the device (the game draws them in 2D over its 3D device).
* **Sprite ids are row indices** (the code indexes the table by row); round
  10's keying by the u16 at +4 is wrong for ~150 rows. `colosseum_layout`
  keys by index; `colosseum_sprites` (round 10) is left as it was.
* **Behaviour loops run** for every shown character with one (not only
  trainers): N71 waits a frame, so idle loops cost nothing visible.

**Next (round 12)**: the party / bag / summary / mart / PC as game windows
(find their window ids from their controllers: the field menu's was found
through its button callback); the field menu's input code (its sounds: a
REL, relocations needed); the message box as its window; trainer POKeMON
(the trainer rows are found, their POKeMON table is not); The Under's
hideouts; native 115 / 117 / 138 / 154; audio.

## Where round 10 left it (2026-12-11)

The P*DA gadget unfolds over the field; the menu pieces are the game's own
rectangles. `PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| gadget (import) | `MenuGadget.lua` | cacheVersion 9: pda_menu's pda_00 skinned with its 29-frame clip, its camera (+ the eye's path) and lights -> `colosseum_gadget.lua`; the menu backgrounds' camera ids |
| gadget (run time) | `field/FieldGadget.lua` (+ one line in `FieldBag.lua`) | the clip forward at native 27's rate (60 frames a second), the scene's camera dolly, the menu waits for the clip; closing = the clip backwards under the 0.8 s fade; a page change dips the menu; the P*DA page (its three entries + CANCEL from pda_menu's text; the pages themselves: notes) |
| sprite table | `UiSprites.lua` (import), `field/FieldSprites.lua` (+ one line in `GameUi.lua`) | the DOL's ~980 sprite rows (texture, id, rectangle) -> `colosseum_sprites.lua`; round 9's pieces snap to the game's rectangles (13 of 18 named pieces) |
| natives table | FORMATS.md | the DOL's native table (function + argument types) found; native 27 = the P*DA |
| atlases | `UiAssets.lua` | + pda_menu and name_entry_menu (49 atlases) |

**Decisions taken in round 10**

* **The gadget is the P*DA's**, by the game's code: only native 27 (the
  P*DA menu) loads it. The user asked for it on every menu, so
  `FieldGadget.MODE = "all"` (the default) opens it with the field menu
  and keeps it up behind the party, bag and summary; `"pda"` is the
  game's behaviour (only the P*DA page). The device stays as small as the
  game's camera shows it (a fifth of the screen); the 2D pages draw over
  it, not mapped onto its screen (the game draws its P*DA pages as 2D
  sprites too).
* **Round 10b: the device is the screen's focus.** Measured at room load
  (the open device rendered once from the game's own camera, read back
  small): its silhouette is ~40% of the height at the game's framing (the
  bind-pose box alone suggested ~23%). The port keeps the game's camera
  path and field of view but moves the eye in (zoom ~0.5) and centres the
  device so it fills 80% of the menu space; the field behind is dimmed to
  82% black with the clip. The field menu and the P*DA page draw ON the
  device's main screen (its rectangle = the biggest green patch of that
  read-back); the party / bag / summary pages first move the camera onto
  that screen (0.25 s) and draw on its green. The gadget is warmed up
  over the first field frames (model, clip, measure, menu atlases, a first
  render: ~10 ms in total) so the first open does not hitch.
* **Closing is ours**: the game fades out with no clip; the port plays the
  clip backwards under the same 0.8 s fade.
* **Rectangles from the table, layout still ours**: a piece is the game's
  sprite when its island and the sprite mostly agree (intersection over
  union >= 0.45); pieces the game builds from several sprites (the field
  menu frame, the bag's panel and header) stay islands until the menu code
  that composes them is read.
* **No item icons**: none among the disc's type-0x12 textures (every menu
  atlas looked at) and no icon column read in the item table; the bag
  keeps the pocket's ball.

**Next (round 11)**: read the menu code by sprite id (which sprites each
menu draws, where, and its timings / sounds - the field menu's frame
first: its sprites are known); the P*DA's pages over pda_bg (its looping
clip + cam_PDA_bg) - Strategy Memo, Snag List, e-mail; PC box, options,
name entry; the mayor's scene trigger; trainer / gift / move tables; menu
sounds once audio lands.

## Where round 9 left it (2026-12-11)

The field's menus draw with the game's own art and fonts; the story party
is the disc's. `PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| menu art + fonts (import) | `UiAssets.lua` | cacheVersion 8: 40 menu atlases (type 0x12) with their pieces found by alpha islands; the 5 bitmap fonts of common_rel as glyph atlases |
| menu art (run time) | `field/GameUi.lua`, `field/FieldSkin.lua` | a 640 x 480 space; pieces named by a point on their atlas; nine-slice / bands; disc-font text (one SpriteBatch a line, typing by draw range); the message box, YES / NO, world map, notes, field menu, bag, actions, party, summary, mart (+ rolling quantity), heal, PC re-skinned; round-8 drawing kept as the fallback |
| story party | `ColosseumParty.lua` (import), `field/FieldParty.lua` | the DOL's two starter functions (species, level, moves) + the species table (name ids, base stats) -> the new game's party with names, levels, HP |

**Decisions taken in round 9**

* **Pieces by place, not by number**: the atlases' rectangles live in menu
  code; the importer cuts each atlas into alpha islands and FieldSkin asks
  for "the piece at (fx, fy)". A piece the game builds from several
  islands (a label split by a gap) is drawn by its main island only.
* **Layout and motion are reconstructions**, the art and the text are the
  disc's: positions, stretch and timings are the port's until the menu
  code is read (FORMATS.md says which parts are code).
* **One 640 x 480 space** for every menu, scaled to fit the view (wide
  screens get side margins, the 3D scene keeps the full width).
* **Party from code shape**: the starters are found by the constructor-call
  pattern in the DOL, not by an address; HP uses IV 15 / EV 0 until the
  remaining calls (IVs, nature) are read.

## Where round 8 left it (2026-12-11)

Pyrite's, Agate's and The Under's first scenes play, doors open and close,
the field has its menu. `PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| room props / doors | `RoomProps.lua` (import), `field/FieldProps.lua` | cacheVersion 7: a room's small animated model sets (243: doors and a few props) are their own skinned models, the static room keeps one mesh; doors pair with their door rows' trigger planes, open / close on approach and by native 96 |
| more scene natives | `field/FieldScene8.lua` | 93 natives handled (was 72): show-bit 0x20, turns / approach / sight, walls on / off, room changes, gifts, save, message values, item uses, music / sound counted |
| event cameras | `EventCamera.lua` (import), `field/FieldEventCam.lua` | the room archives' camera DATs (117) in the cache; native 42 plays one (the town fly-overs), 46 waits |
| scripted walls | `field/FieldCutscene.lua` | scripted walks pushed out of walls (native 151 turns that off per character) |
| speaker names | `field/FieldNames.lua`, `MsgTable.lua` | 0x2C = the partner's name, the name entry menu's defaults (cached) |
| field menu | `field/FieldBag.lua` | M / Tab / START / MENU: party (HP, summary), bag by pocket (disc labels, descriptions), USE an HP item on a party member, TOSS |
| room ids | `RoomLinks.lua` | 102 (was 98): runs filled in archive order (`fillRuns`) |

**Decisions taken in round 8**

* **Props, not skinned rooms.** Only the small animated sets (at most 24
  joints) become skinned models; the room stays one static mesh with no
  per-frame work. A closed door is drawn in its bind pose with no posing;
  only a door that moves is posed. The big sets' own clips (fans, water)
  stay static.
* **A door is the prop nearest its door row's plane** (within 45 units),
  not a number in a table: every door row in the three towns pairs.
* **Character flag bit 0x20 shows a row** (read from Pyrite's first scene,
  checked against the raid's thugs): the scripts' way to bring in a
  character their groups hide.
* **Event cameras are decoded at import** into keys (the HsdAnim encoding,
  evaluated by the same code as joint clips); the camera holds its last
  frame until the script moves it.
* **The party stays a placeholder**: the new game's party is set by the
  main executable's code, the one script gift reads a gift table not
  found yet - both wait for the battle data work (phase 4).

## Where round 7 left it (2026-12-11)

Story scenes play; items, the heal, the marts and a PC placeholder work.
`PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| main function + scenes | `field/FieldCutscene.lua` (+ hooks in `FieldScripts.lua`, `Field.lua`, `FieldEvents.lua`) | the room's main loop (the native-31 function, 4 or 5-11) runs from the load; 41 scene natives: camera (set / tween / back), fades, waits, place / walk / path / turn / clip / stand, the partner (Rui) following, emotes, player box test; blocked waits resume per frame, give up after 20 s (logged) |
| items / heal / marts / PC | `ColosseumItems.lua` (import), `field/FieldShop.lua`, `field/FieldPress.lua` | item table (start.dol) + 14 mart lists (pocket_menu) in the cache; natives 25 / 83 / 119 / 120 / 186 / 219; the PC = common function 0x0D on a slot-4 press-A plane (placeholder menu); bag / money / coupons / party saved with the flags |
| room ids | `RoomLinks.lua`, `FieldImport.lua` | slot-4 press-A planes as evidence, 6 matching rounds: 98 ids (was 93) |
| cache | `init.lua` | cacheVersion 6 (items + marts; re-import) |

**Decisions taken in round 7**

* **The main function is found, not numbered**: the function with the
  "native 31; wait 1" loop (standard functions 0-3 excluded). Round 6's
  "function 4 is a cutscene in 15 rooms" was a misreading: those scenes
  are functions the main loop calls on story flags.
* **Characters are (scope, id)**: scope 0 = the player (100) and the
  partner (101: character row 2, Rui); any other scope = the room's rows.
  The partner is drawn and follows from milestone 996 (a debug default,
  like the story point) or when a script shows her.
* **Scene natives run on real time, waits are conditions** checked once
  per script frame (60 Hz), each with a 20 s cap.
* **Battles stay "won"** (102 / 152): the scenes after them play on.
* **The field state is one save file** (`colosseum_field_state.lua` in the
  save directory): flags, bag, money, coupons, a placeholder party. Money
  starts at a placeholder 3000 until the new-game data is read.
* **Doors are NOT animated yet**: the door props are clips of the ROOM
  model (rooms are imported static); that needs skinned rooms in the cache
  (an importer change) - carried.

## Where round 6 left it (2026-12-11)

The room scripts run; `PROGRESS.md` has the numbers.

| Piece | File | State |
|---|---|---|
| script VM | `ScriptVM.lua` | every opcode; typed operands (locals / globals / values), calls with this + arguments, frame waits, threads that block on natives; step cap per thread and per frame, runaways stopped and logged |
| natives | `ScriptNatives.lua` | 23 handled (messages, YES / NO, flags, row / group visibility, random, battle stubs, waits), the rest logging stubs returning 0 |
| story flags | `StoryFlags.lua` | one flag / value store; story point = milestones 986..1165 set up to it; dump / load for a save |
| field | `field/FieldScripts.lua` (+ hooks in `Field.lua`, `FieldEvents.lua`, `FieldApp.lua`), `field/FieldMenus.lua` | setup functions pick the NPC rows, talk runs the row's function, YES / NO box, F5 / F6 story point, lifts, room functions on triggers, world-map placeholder |
| cache | `FieldImport.lua`, `init.lua` | room scripts + the common message tables (embedded in common_rel) in the cache; lift targets in the links; cacheVersion 5 |

**Phase 3 decisions taken in round 6**

* **The VM runs the disc's bytecode as is** (no translation to Lua):
  instructions are decoded once per offset and interpreted; at most
  20,000 steps a thread and 60,000 a frame. Talk and setup cost well under
  a millisecond, so there is nothing to gain from compiling.
* **Natives are identified by use, one at a time.** Unknown numbers are
  stubs that return 0 and log once; a native gets a real body when a
  talk / setup path needs it. Cutscene natives (camera, moves) stay stubs
  until cutscenes are ported.
* **Function 4 is not started** (a poll loop in most rooms, a story
  cutscene in 15 whose trigger is not known); functions 0-3 run at load.
* **The story point is a debug stand-in for a save**: one number
  (milestones up to it set). The flag store is what a save will keep.
* **Rows: bit 31 = shown by default**, the scripts switch the rest; the
  round-5 "row with a talk message wins" rule is only the fallback for a
  room without a script.

## Decisions

* **Engine id `colosseum`, console `gc`.** Not `pokemon` (Game.lua is a
  2D tile engine; nothing there fits a free-roaming 3D field) and not
  `zelda` (a GBA 240x160 canvas runtime). The module follows the Zelda
  module shape (`detect / extract / isReady / newGame`, docs/zelda/CONTRACT.md)
  so the launcher routes it the same way; a `ColosseumRuntime` is the
  `ZeldaRuntime` counterpart. Every Pokemon-only and Zelda-only path already
  asks `isPokemon` / `isZelda`, and `GameVersion.isColosseum` exists for the
  new paths.
* **Read the disc in place.** The disc is 1.4 GB; copying it into the save
  directory is not an option on phones. The importer reads the CISO/ISO where
  the player keeps it (or from the Android inbox copy) and writes only the
  converted cache.
* **Mechanics from `src/battle`.** Colosseum is Gen 3 rules plus Shadow
  Pokemon (Shadow moves, Hyper Mode, heart gauge, purification) and Snag.
  The Gen 3 damage/ability/item code and the Gen 4 doubles work are reused;
  Colosseum-specific rules are a new layer, as Gen45Abilities etc. are.

## Phases

Rounds are this project's agent rounds (one focused session each). The
estimates are honest guesses with a wide error bar; the field and the
battles are each bigger than everything round 1 did.

### Phase 1 - importer and cache (2-3 rounds)

* `ColosseumImport` in the import worker: open the disc, verify the quick
  identity (FST hash) and offer the full Redump hash as a "verify disc" step.
* **Cache format** (Android-first): one file per asset, binary, loadable
  without parsing Lua:
  * models -> `models/<archive>/<name>.cmdl`: little-endian, vertex
    buffers already in the GPU layout (`float3 pos, float2 uv, ubyte4 colour,
    byte4 normal` = 28 bytes, or 16-bit positions with a scale for rooms),
    index buffers, a material table, the joint tree and envelope weights
    (max 4 per vertex) for skinned models. Loaded with `love.data` /
    `love.graphics.newMesh(format, ByteData)` - no per-vertex Lua tables.
  * textures -> `.ktx`/`.dds` where the GPU takes it (CMPR maps 1:1 to
    DXT1/BC1 on desktop and many Android GPUs; ETC2 fallback), else PNG.
    Downscale option (full / half / quarter) at import; mip chains.
  * text -> UTF-8 Lua tables per message file; scripts and tables -> Lua data.
  * a manifest with the cache version and the disc identity.
* Resumable like the other importers (ImportRecovery breadcrumbs), and
  `CacheFs.bulkWrites`. Budget: the whole disc decompresses in ~4 s on
  desktop; texture transcoding dominates - target under 2 minutes desktop,
  under 10 on a phone, with progress.
* Launcher: a GameCube console in `LauncherSidebar`, Colosseum card art from
  the disc banner, `ORDER` entry, `importable = true` behind PRE-ALPHA once a
  room can be walked.

Round 2 status: done except text/scripts/tables into the cache (phase 3
needs them), the disc-banner card art, ImportRecovery resume of a half
import (the worker restarts it from scratch: 34 s), and a "verify disc"
button for the Redump hash.

### Phase 2 - renderer (3-4 rounds)

* Static room rendering from the cache, skinned characters on the GPU
  (joint palette in a uniform array, 4 weights per vertex).
* Materials: the TEV/PE subset Colosseum uses (modulate, add, alpha test,
  translucency sort, env/reflection maps, vertex colour lighting, lightmaps
  baked in vertex colours). Fog and lights from `scene_data`.
* **Android budget** (mid-range phone, 30-60 fps at 720p):
  * <= ~150 draw calls per frame: merge static room geometry per material
    at import time; instanced props.
  * textures: <= 64 MB resident; half-size option; compressed formats.
  * shaders: one uber-shader with a few variants (no per-pixel branches on
    material flags), no dynamic shadows (the game's blob shadows only).
  * no per-frame Lua per vertex - animation on the GPU, matrices per joint.
* Animation: AnimJoint keyframe decoding (HAL curve formats), material and
  texture animation.
* Cameras: room camera DATs (type 0x18) and the game's camera behaviour.

### Phase 3 - field (6-10 rounds)

* Player movement on the collision mesh (`.ccd`): walkable floors,
  walls, slopes, triggers. Doors / room transitions between the 178 rooms.
* Entities from the room RELs: NPCs, objects, warps, triggers.
* **Scripts**: an interpreter for Colosseum's script bytecode (opcode
  survey first - the largest unknown). Text boxes from the message tables,
  choices, flags/variables, cutscene camera moves.
* Map/world travel (the world map screen), shops, Pokemon Centers, PC,
  Miror B. radio, Pokespot-equivalents (Colosseum has none; XD does).

### Phase 4 - battles (8-12 rounds)

* Double battles in 3D: the existing Gen 3 rules engine drives, a new
  presentation layer draws the battle stage DAT, the Pokemon models with
  their animations, and move effects from the `.wzx` animations.
* Colosseum rules: Shadow Pokemon (Shadow Rush etc., Hyper Mode, heart
  gauge, purification at the Relic Stone / Purify Chamber), Snag Machine,
  the trainer AI (from the disc's tables + behaviour, like Gen4AI did).
* Data tables from `common_rel`: species, moves, items, trainers, shadow
  data - read from the disc into the cache.

### Phase 5 - menus, saves, audio, video (4-6 rounds)

* Menus (party, bag, summary, PC, options) from the disc's UI DATs and
  textures (type 0x12) - or our own UI with the game's art.
* Saves in our own format (SaveSerializer), not the memory card format;
  an optional GCI import later.
* Music: a sequencer for the type-0x08 song format with the `.samp`
  sample banks (like M4ASynth for GBA); sound effects.
* `.thp` videos: JPEG frames decoded at import into a compact video file or
  skipped with a still image on low-end devices.

### Phase 6 - the editor (5-8 rounds, can overlap phase 3)

Extends the existing Map Editor (tools/map-editor, `Viewport3D`,
`ModelPreview`, `ModExport`) - not a parallel tool.

* Open any imported room: 3D view, collision overlay, entity list.
* Place / move / delete the game's own models (any of the 1,800+ scene
  models) as props; edit NPCs, warps, triggers, text, script hooks.
* **New maps**: start from an empty room or a copy; **terrain**: a
  heightfield or brush tool that generates both render mesh and collision.
* **User models**: glTF 2.0 (`.glb`, the preferred format: skinning,
  materials, animation) and Wavefront OBJ (static props). Converted into the
  same `.cmdl` cache format at import, so the runtime has one model path.
* Output is a content mod (as `ModExport` does today): the mod ships its own
  maps, models (glTF/OBJ sources or pre-converted), textures and scripts;
  never disc data. Mods reference game assets by archive/entry name.

### Phase 7 - mod API (2-3 rounds, alongside)

* Registries in `src/mods/Schemas.lua` for Colosseum: rooms, entities,
  models, shadow Pokemon, trainers, text.
* Hooks for battle rules, field events, UI - the same Hooks/Events system
  the other games use.

### Phase 8 - polish and online (open-ended)

Colosseum mode (the battle tower-like colosseums), link battles via the
existing online stack (`src/online`, Gen 3 MonCodec), trades with the Gen 3
games (the GBA link Colosseum had).

## Round 3 status

Done: skinning + animation (all clips), reflection maps, texture matrix,
translucent sort, model lights, collision decode + overlay, LZSS JIT-off
path, TRAINERS list, CONTINUE card at 540 px. Not done from the round-3
list: fog (layout unknown), PE/TEV descriptors, material animation, IK,
the real-device phone measurements, u32 index splitting, launcher polish.

## Round 4 status

Done: field mode with walking (floors, steps, slopes, walls, NPCs), Wes
with idle / walk / run, room NPCs from the RELs with idle clips, leg IK,
trigger planes / exits identified, the GX cull modes, a camera wall check,
keyboard / gamepad / touch, measured on desktop JIT on and off. Not done
from the round-4 list: the GLES2 palette split (128 vectors), fog / PE
blend modes, material animation (eye blinks, water), the meaning of the
character-row flags and the floor surface classes.

## Round 5 status

Done: the registration test (its rule, not ORDER), the script header and
opcode lengths, the message format, common_rel's interaction table and the
room matching, room transitions with a fade, NPC talk (keyboard / pad /
touch), press-A messages, the shared-spot rule and the row-flag survey.
Not done from the round-5 list: the GLES2 palette split, fog / blend
modes, material animation, the camera rules; story flags (which NPC row
shows) need the script VM.

## Round 6 status

Done: the script VM (all opcodes, calls, waits, caps), the natives talk
needs (messages incl. the common table, YES / NO, flags, waits) and the
setup's row natives, story flags with a debug story point (F5 / F6), NPC
rows from the scripts, talk through the VM, room functions on triggers,
lifts (arrival at the target lift), a world-map placeholder, link checks
(140 of 156 warps land next to their way back; 23 doors walked in Pyrite,
Agate and The Under). Not done from the round-6 list: door animation
(108 door rows counted, not drawn), more matched room ids (still 93),
the GLES2 palette split, fog / blend modes, material animation, a real
Android device run (no device or emulator here).

## Round 7 status

Done: the main function (found per room) with a per-frame budget, 41
scene natives (camera, fades, waits, moves, paths, turns, clips, the
partner), Phenac's arrival scene and the raid played start to finish (the
arrival in the real app by keys); items / marts read from the disc into the
cache (cacheVersion 6), the Pokemon Center heal with its YES / NO, a mart
purchase, the PC placeholder (slot-4 press-A planes found), a field state
save; room ids 93 -> 98 (4 Realgam ids corrected). Not done from the
round-7 list: animated doors (room clips need skinned rooms in the cache),
the GLES2 palette split, fog / blend modes, material animation, a real
Android run (no device or emulator here).

## Round 8 status

Done: Pyrite's arrival (fly-over + the scene of two townsmen), the injured
man's door scene, Agate's arrival, The Under's broadcast - start to finish
in the field harness, and in the real app by keys (see PROGRESS.md); doors
as props (open / close on approach and by script), event cameras, speaker
names, walls for scripted walks, the field menu (bag, party, USE), room
ids 98 -> 102. Not done from the round-8 list: the party from the story
(gift table / new-game data not found), the casino and the story-variant
rooms (their warps still have no way back), the GLES2 palette split, fog /
blend modes, material animation, a real Android run (no device or
emulator here).

## Round 9 status

Done: the field's menus in the disc's art and fonts (message box, YES / NO,
world map, notes, field menu, bag, item actions, party, summary, mart with
quantity, heal, PC placeholder), their open / cursor / highlight motion,
the new game's party from the DOL, species names and base stats. Not done
from the round-9 list: the gift table (217), trainer data (no fixed-stride
trainer-POKeMON table found by a moves-shape search), the next scenes
(the mayor's room starts no scene from its load; Pyrite's building / cave
and The Under's hideouts not reached), live sight lines, native 97's props,
the casino / story-variant ids, menu sounds, the carried GLES2 / fog /
material / audio items.

## Next round (10) goals

1. **Scenes**: find what starts the mayor's scene (M1_gym_1F: entry /
   door / talk; native 123), then Pyrite's building / cave and The
   Under's hideouts with their natives; trainer sight lines live.
2. **Battle data**: the trainer table's real layout (start from a known
   trainer's name id in the common text and the rows that reference it),
   the gift table (217: search the DOL for the gift species' constructor
   calls with registers loaded from memory), the move table's columns.
3. **Menus, second pass**: the menu code's own rectangles / timings (the
   pocket_menu REL and the DOL's menu functions: the piece rectangles as
   (u, v, w, h) immediates or tables), item icons (not found in the menu
   archives), the remaining menus (P*DA, PC box from pcbox_menu, name
   entry, options), menu sounds once audio exists.
4. Carried: native 97 props, casino / story variants, GLES2 palette split,
   fog / blend, material animation, a phone run, audio.

## Next round (9) goals

1. **More scenes**: Phenac's Mayor's house (1008-1015), Pyrite's
   building / cave / the guild leader's rescue (1020-1049) and The Under's
   hideouts (1082+), with their natives (114 / 115 / 190 / 191 / 193 file
   references, 70, 106, 127, 133, 162, 164, 172, 173, 208, 243); trainer
   sight lines live (the rows' behaviour functions, +0x10).
2. **The party and the gifts**: the gift table (native 217) and the new
   game's party from the disc (common_rel / start.dol), species names and
   levels in the menu; then the trainer battles' data (phase 4 start).
3. **Props**: native 97's non-door props (casino, tower, subway), the big
   sets' animated joints (fans, water) as an option measured on the
   phone budget.
4. **Room ids**: the casino and the story variants (`_2`, `_ev_`) as
   alternates of an id; the six near-miss caves.
5. Carried: GLES2 palette split, fog / blend modes, material animation,
   a real phone run; audio (music fades / sounds are counted now).

## Round 8 goals (as set by round 7)

1. **More scenes**: play the scenes of Pyrite / Agate / The Under (their
   main loops call them); the natives still stubbed there (95 / 96 / 97
   door / prop states, 137 / 153 / 165 / 169 / 209 / 223, 132's message
   numbers), the speaker's name in messages (0x2C / 0x59: the character
   table's name ids), Rui's sack event (fn 6: 76 / 77 holds, 58 box).
2. **Doors**: import rooms with their joints and clips (skinned rooms) so
   the door rows (method 2, natives 96) open and close the room's door
   props; measure the cost on the phone budget.
3. **Bag / party menus**: a START menu with the bag (items from the cache),
   the party (placeholder until battles), using items (Potion's
   parameter); the PC box placeholder -> a real box store.
4. **Room ids**: the casino (64) lost in round 7, the 16 links with no way
   back (variant rooms `_2` / `_ev_`), the near-miss caves.
5. Carried: GLES2 palette split, fog / blend modes, material animation,
   a real phone run.

## Round 7 goals (as set by round 6)

1. **Cutscenes, first slice**: the camera natives (40 / 41 look like
   position / direction), row placement and moves (59 / 61 / 62 / 68 /
   73), what starts function 4 (find the condition; Phenac's arrival
   scene as the test), waits on moves.
2. **More natives on the talk paths**: items (give / check), money, the
   party (83 heal), shops (the marts' menus), the PC; native 224's menu.
3. **Doors that open**: the door rows' numbers -> the room's door props
   (the REL's other tables) and their clips; play them on approach.
4. **Room ids**: raise 93 (variants such as `_2` / `_ev_` rooms share an
   id: match them as alternates; the near-miss caves).
5. Carried: GLES2 palette split, fog / blend modes, material animation,
   a real phone run.

## Size estimate

Roughly **35-55 rounds** to a playable story from start to credits, plus
**5-8** for the editor and 2-3 for the mod API - on the order of the Zelda
ports' effort, with more unknowns (3D, a script VM never documented in full,
a music format with no reference player in this project). A first
"walk around a room and talk to an NPC" milestone is realistic around
round 8-10.

## Testing approach

* Unit tests with invented data only (`tests/colosseum_*_test.lua`), plus
  address-and-checksum checks against the user's disc when present.
* Scratch harnesses (`G:/Gen2Recomped/scratch_claude/colosseum/rN/`): the
  round-1 model harness renders an orbit view to PNGs; later harnesses load a
  room, drive the player along a scripted path and screenshot.
* **Checkpoints**: once saves exist, story checkpoints (room + flags +
  party) so each round tests from the last untested part, not from the title.
* Performance harness with the phone-emulation kit (JIT off, low DPI): frame
  time, draw calls, texture memory per room.

## Risks and open questions

* **Script bytecode**: undocumented opcode set; the biggest single risk for
  the field. Mitigation: survey every script on the disc, cross-check with
  XD's better-documented format. Round 5: the instruction lengths and
  the message native are known; the ~150 natives are the remaining unknown.
  Round 6: every opcode runs (0 errors over 8,140 function runs at four
  story points); ~130 natives are still stubs, so scripts that need them
  take the "0" path (battles count as won, item checks fail). Round 7: 72
  of the ~183 native numbers have bodies (the scene, item and mart ones);
  the rest still answer 0, and a few handled ones are guesses marked
  **unverified** in FORMATS.md (65 / 67 stand, 28's white fades). Round 8:
  93 have bodies; 65 / 67 told apart, 28's white fades never occur; still
  guessed: 96's states 1 / 3, the 0x59 speaker name, 132's values.
* **Room ids are matched by evidence** (round 5): a wrong match sends a door
  to the wrong room. Only the Phenac rooms were walked; the matcher leaves
  ids out rather than guess, but a found room table would be safer.
* **Material fidelity**: GX TEV is a programmable combiner; a fixed uber-
  shader covers the common cases, odd materials need variants.
* **Android performance**: LuaJIT on Android often runs with the JIT off;
  importing (LZSS, texture transcoding) is 5-10x slower there. The cache must
  carry ready-to-upload buffers so the runtime never decodes on the phone.
* **Memory**: big rooms (the outdoor areas hold ~45k vertices and long
  draw distances) plus a skybox at 10,000 units - near/far planes and LOD
  need care on 2 GB devices.
* **Music**: the sequence format and the sample banks are unknown in detail.
* **Other containers**: RVZ/WIA (zstd/LZMA/bzip2 compressed) and GCZ (zlib)
  need decompressors; `love.data.decompress` has zlib and lz4 but not
  zstd/LZMA. Plan: support GCZ via love.data (zlib); ask RVZ users to convert,
  or add a pure-Lua zstd later.
* **Regions**: only the USA disc (GC6E01) is identified; European and
  Japanese discs differ in text and table positions.
* **Legal**: as with every game here, nothing from the disc is ever
  committed; tests use invented data or checksums.

## Models audit round 1 (side track)

* Done: full-disc model audit (models/ModelAudit + scratch models1 kit), HSD's
  parent-scale compensation (models/HsdScl), IK effector placement (models/HsdEffector,
  the Phenac palm), RObj position constraints on for every model (field/Robj36),
  FORMATS "The JObj matrix rules, IK effectors, RObj order".
* Needs a cacheVersion bump (HsdScene rest worlds + the .cmdl joint's IK hint length).
* Next: material animation (MatAnimJoint: eye blinks, the hidden "glow" parts),
  JOINT1 / JOINT2 solve from 0x8019E460 / 0x8019DD00 in place of SkeletonIK's
  reconstruction, RObj constraints 2-4 and expressions, the rooms' big-set AnimJoints
  (the palm's sway, fans, water), Skin39 owners animated by a clip (110 .pkx).

## Models audit round 2 (side track)

* Done (cacheVersion 43, re-import): material animation (models/MatAnimImport -> .cman,
  models/MatAnim on every CmdlMesh: colours, alpha, uv scroll, picture swaps; the material layer
  follows the joint clip), the battle models' blink rule from start.dol 0x801DF1D0 with the
  .pkx eye clips (0x801DD5E8), the field characters blinking by the same rule (their own driver
  not found), the rooms' one-clip big-set animations (models/BigSetImport + models/Ambient:
  fans, windmills, rollers, lamps; the static room hides its copy), the envelope model matrix
  per frame (models/Skin43, .cenv: 93+ models whose holder path a clip moves), billboard joints
  (models/Billboard). FORMATS "Material animation, eye clips, big sets ...".
* Not done: the real JOINT1 / JOINT2 solve (0x8019E460: 750 instructions, 0x8019DD00: 471;
  SkeletonIK's reconstruction stays), RObj constraints 2-4 / expressions, TEV / KONST colour
  tracks (the lab / garage light pulses), the multi-clip big sets (script driven?), the game's
  billboard maker, the field characters' own blink driver, ambient props in battle stages.

## Models audit round 3 (side track)

* Done (needs a cacheVersion bump + re-import; verified on a scratch re-import of the retail disc,
  content MD5 accepted): the game's own IK solve - JOINT1 0x8019E460 / JOINT2 0x8019DD00 ported
  (models/HsdIK) with the chain data from the import (models/IkImport, `<id>.cik`: hint lengths, the
  bend-side flag, effector targets, poles + rotate x); SkeletonIK's reconstruction stays only for
  caches without .cik files. RObj constraints 2 / 4, limits and expression RObjs: none on the disc;
  constraint 3 exists only as the IK pole (ported). The PEDesc is read from MObjDesc +0x14 (it was
  never read: 2,746 blends, 1,631 additive) and XLU parts no longer merge into opaque materials -
  fixes the Outskirt Stand train window (GRAPHICS r9). FORMATS "The IK solve, the PEDesc offset,
  TObj TEV colours".
* Measured: pose (channels + FK + constraints + IK + palette) of 16 field characters 0.16 ms per
  frame (JIT on), 0.85 ms (JIT off) - not the frame-rate limit.
* Not done: TObj TEV colours (1,313 active descs: texel -> lerp(tev0, konst, texel); KONST / TEV0
  tracks = the lab / garage pulses) need a texel-remap term in the pixel shaders (GRAPHICS owns
  them); the multi-clip big sets and the room loader's own call; big sets in battle stages; the
  field characters' blink driver; Blaziken's .cenv; the game's billboard maker.

## Models audit round 4 (side track)

* Done (NEEDS cacheVersion 45 + re-import - the STORY agent owns the bump; verified on a scratch
  re-import of the retail disc, 458 s, 132 .ctev files): TObj TEV / KONST colours imported per
  material (models/TevImport -> `<id>.ctev`; the material key splits MObjs with different TEV) and
  animated (MatAnim tracks 12-23 by the TObj anim callback 0x801BE85C) behind an accessor for GRAPHICS
  (models/TevColor: TC.get / TC.term; FORMATS "TEV / KONST colours (.ctev) ..."), lab / garage pulses
  verified live; the room loader read (floorReadMapPostFunc 0x80114AE0 -> floorInitMap 0x801134E4 ->
  floorOpenObject 0x80113D58): every set loops its FIRST clip at 0.5 a tick, multi-clip big sets
  included (18 sets: the PCs, the tower, domes ...), 15 floors run the material layer alone at 0.35
  (models/RoomAnim); battle stages are floors - their big sets move in battle (models/StageAnim on
  battle/BattleApp, 10 stages); the field characters have NO blink driver (material clip = motion
  clip in every character motion call: MatAnim.PEOPLE_BLINK off); the billboard maker 0x80197B6C read
  (BILLBOARD keeps the joint's on-screen roll, PBILLBOARD faces the eye, 0x2000 alone = none); Blaziken
  needs no .cenv (its owner's path is constant).
* Not done: the H / R billboard kinds in detail (0x801985E0 / 0x80197C70); how doors / small sets
  escape the loader's clip-0 loop; TEV drawn by the shaders (GRAPHICS r10 owns it); the battle stage
  checked in a real battle (only through StageAnim on the stage mesh in the field); Dolphin compare of
  Exploud / Rui (a GRAPHICS Dolphin process was running: one at a time).


## Front end + Shadow reveal (front round 1, 2026-12-14)

Done (src/colosseum/front/*, battle/ShadowReveal.lua; FORMATS "The front end, the Shadow reveal,
the snag's sequences"): boot logos (window 0x85 + the tpc / gs_logo THP movies, played natively),
the title (logo_demo 3D scene + its two cameras, title music, the clip-frame sound, the "vs"
pictures, PRESS START's pulse), the attract movie with its 33 sound cues after the idle timer, the
top menu (menu_bg00 + camera, window 0xAA with the hand, the help box, NEW GAME / CONTINUE with the
game's questions + YES / NO window 0x11 + the save summary window 0x16), the opening movie before a
NEW GAME's story; the launcher row POKEMON COLOSSEUM: FRONT END > TITLE SCREEN ON / SKIP. The
Shadow reveal (Rui's model + wzx_dark_pokemon_look's camera, HUD hidden, the first-time / later /
first-Shadow-battle lines). User bugs: the purple Shadow face frame (sprite row 10), the snag
sequence (attack / land / shakes / snatched or poke out, from the balls' rows).

Next (front round 2):
* Title: port the slideshow controller 0x80020618 (which "vs" pictures, their fades / modes and the
  three picture callbacks) instead of one set per visit; read the PRESS START timer's limit (state
  0x1F's accumulator) for the attract movie (the port waits 60 s: RECONSTRUCTED).
* Top menu: OPTIONS (0x80020C9C: the game's options page with sound / rumble), the two BATTLE MODE
  entries (0x8005CEE8 0 / 3: colosseumbattle_menu - the online agent's Battle Mode screens), Wes's
  3D model in the summary picture (ken_b1 via 0x8010A010 + its clips 0x8018F4C8), the window
  open / close animations (window anim commands 1 / 7) and the cursor's neighbour rule (window code
  0x801028B0); the memory-card dialogs stay out (the port's save is always there).
* Fade kinds 4 / 5 are taken as white (unverified); the Nintendo logo's hold is load-driven in the
  game (the port holds 1.5 s).
* Shadow reveal: the battle camera shots 1-4 of 0x80208404 (the port keeps the idle camera between
  lines), Rui's motion from the wzx head's motion byte (needs Cam36Import to keep +0x0C), the
  trainer motions 1 / 2 / 3 in the first Shadow battle, 0x801F000C(0x40) when the player has no
  balls (not read).
* Snag: read 0x801FBAD4 / 0x802087C0 for the exact order and waits (the port's order is by the
  rows' names), the miss case (MISS sequence), the ball's own model / particles (the FX agent's
  player), the caught POKeMON's nickname / sent-to-PC steps.
* Battle bag (user bug d) and PC box art (user bug e): see the front round 1 report - not done.

## Front end round 2 (2026-12-14)

Done (front/Title2, Options2, FrontEnd, Front1Import v2, battle/Bag2, front/Snag1; FORMATS "Front end round 2"):
* ROOT CAUSE of the wrong title POKeMON (and of wrong pieces on many menus): a sprite row's texture is the NEXT
  24-byte row's +0x00 word. UiSprites / UiLayout now read it so (needs a cache bump); the "vs" sets, the copyright
  line, PRESS START's outline words, menu001's Shadow face frame all come right without per-screen fixes.
* Title from code: the four "vs" sets by element (0x8001F304), the set word (starts 3, +1 a visit), the slides
  (+-300/400/500 px, 4 x distance x dt clamped to 6 px), PRESS START's outline alpha (no scaling), the attract
  movie when the title music ends (0x801666BC), A / B / START during the logo animation (white flash, state 4-7),
  START: sound 0x4C2 + one second. The 3D logo: material animation (.cman) + TEV (.ctev) for the front scenes,
  materials kept apart per joint, texture-alpha materials (alpha map REPLACE / BLEND at 1) keep alpha 1.
* Battle bag = the field bag (0x80018F88 mode 1, scene 0x38F) with the pocket table's BATTLE action lists.
* OPTIONS page (0x80020C9C / 0x80020618): rows SOUND / RUMBLE / exit over ColoOptionsSettings.
* Snag order from code (0x80213E94 -> 0x801FBAD4 + 0x802087C0): attack, snatch, land, shakes, miss + poke out /
  the after-catch sequence 0x57 + fanfare 0x3F6.
* NEW GAME -> opening movie (opening_demo.fsys is a dummy: the opening is the THP alone) -> the field's new game
  (0x80128E38: floor 2, entry 1 - STORY's Field21).

* PC icons (round 2b, user bug): the box grid / party panel / held icons are poke_body's 64 x 64 pictures by the
  species row's +0x110 / +0x118 (Unown by letter), not the battle faces; Shadow POKeMON flash purple (added
  0x3C / 0x0C / 0xFF x a 1-second triangle) in the PC only (field/Pc2Icons, Front1Import v3).

* Strategy Memo (round 2c, user request): every species with a disc model (386: each has its own pkx_* archive,
  Unown's 28 letters one entry) in national order, seen / caught (colosseum_memo2.lua), 3D model + name + types;
  the chosen POKeMON stays on the window's fifth-row pill as in the game (field/Memo2).
* Move window (user bug): a move name's room ends at the next origin / unstretched cap on its line (right column:
  the second panel's cap at x 380); longer names are condensed sideways (front/BattleFix1.room).

* CAMERA WALLS (round 2e, user request): the game's field camera (module 0x80175800..0x80178800, update 0x80177A64)
  makes no collision / ray test, so round 4's pull-in is the port's own; OPTIONS > CAMERA WALLS OFF (default, the
  game) / SIDE WALLS ONLY (walls facing along the view ignored) / ON (round 4) - field/CamWalls.

Next (front round 3):
* YES / NO frame: texture 0x031A (sprites 183-189) is on no archive - find the run-time picture's maker.
* OPTIONS marks: where the 0x7D / 0x7E marks sit per row (the windows' callbacks 0x80020B8C / 0x80020BA0 not read).
* Bag: status-cure / berry items in battle are refused by Battle19's USE path (STORY's); the game's battle USE
  flags (+8 = 0x20000 on the items pocket) not read.
* PC box: compare with Dolphin (no capture yet); the hand cursor (window 0xA0) placement.
* The texture-alpha rule and the per-joint material split belong in the general model path (models agent).
* BATTLE MODE pages, Wes's model in the summary, the move window in the WIDESCREEN HUD: not done.

## Front end round 3 (2026-12-15)

Done (front/HyperHud3, front/ShadowAura3, field/Memo2 tabs, Front1Import v4 + BattleFix1 DOL textures; FORMATS "Front end round 3"):
* HYPER MODE HP BOX (user report): the Shadow body and frame of a box in Hyper Mode are drawn as the game's 0x8001DACC
  does - red (vertex colour 255 / 64 / 64) minus half of menu004's grey caustic picture sliding diagonally once
  every 20 s; the box follows the battle's Hyper Mode events (the rules run a turn ahead); a foe's Shadow box comes out
  plain and turns purple at its reveal / first refresh (the box opener's real = 0 for the foe side).
* SHADOW SMOKE IN 3D PICTURES (user report): every member picture (summary, PC panel, trades, nickname screen) plays the
  viewer's own sequence - wzx_dark_pokemon (Shadow) / wzx_hyper_pokemon (Hyper Mode) - through the FX agent's
  SeqPlayer1 on the posed model: the model colour list and the six joint generators, the smoke depth-tested against the
  model. Round 20's reconstructed silhouette aura is off.
* Memo title bar: the three tabs (Detail / View / Size) as the game's callback shows them, the P*DA's own title hidden.
* YES / NO frame: texture 0x031A is a DOL blob registered at start-up (0x80103CD8) - imported (Front1Import v4, needs a
  cacheVersion bump), its rows 183-189 drawn; the stand-in frame stays for older caches.

Next (front round 4):
* Compare the Hyper Mode box and the summary smoke with Dolphin (no save with a Shadow POKeMON in the Dolphin kit).
* The smoke's density / alpha (Ps35 / ParticleDraw1, FX agent) - in the summary the model is largely covered.
* The party panel's Hyper Mode rows (0x80019F6C): the port's party menu does not draw the game's Shadow row elements.
* Wes in the save summary (0x8010A010 character viewer, id 0x00F70400, clip from 0x8018F6F4), the memo's View / Size tabs
  and Search / Zoom / Turn, BATTLE MODE pages, the snag nickname step, the PC hand cursor (window 0xA0).

## Front end round 4 (2026-12-15)

Files: `src/colosseum/front/{Party4,PcHand4,Wes4}.lua` (new), `ShadowAura3.lua`, `HyperHud3.lua` (hyperRect),
`Front1Import.lua` (v5: genScale), `FrontEnd.lua`, `FrontBattle.lua`; test `tests/colosseum_front4_test.lua`.
Hooks ("-- front"): `field/FieldPartyWindows.lua` (the slot draw, two lines), `field/Pc33Draw.lua` (the hand).

* SHADOW SMOKE in 3D pictures: no restart (the viewer starts its sequence once; the generator is endless); the
  generator SCALE by size class (0x801D9950, from the DOL at import: needs a cacheVersion bump; scale 1 on older
  caches); the particle depth kept for the PRIM / ENV smoke puffs (their shader dropped the depth: the smoke inside
  the body covered the model); the picture made straight-alpha after the smoke (the purple glow showed black); the
  model colour (target 2) as a multiply over the finished model (the GAME COLOURS material shaders ignore the draw
  colour). The battle smoke (fx/SeqPlayer1) has the same missing scale - for MOVE FX.
* PARTY PAGE: the game's member panels (windows 0x64..0x69 through 0x80019F6C's rules): plain / Shadow rows by
  the Shadow kind, the Hyper Mode rows drawn red (0x8001DACC, counter / 1000), name, level, HP, HP bar, face, item,
  status, cursor highlight and switch mark elements.
* PC hand: at the chosen element's origin (0x80057830) + the hand element's offset.
* Wes in the CONTINUE summary: the member viewer's character path (0x8010A010, id 0x00F70400 = ken_b1), idle clip
  at rate 0.5, element 722.
* Snag nickname step: not in the game - the name entry's only caller is the purification (0x8025E9BC).

Next (front round 5):
* Compare the smoke density with Dolphin (still no Shadow POKeMON save in the Dolphin kit); the Ps35 smoke puffs'
  primary colour starts black at alpha 1 (the game's own data) - if the real game is lighter, look at Ps35 / the
  puff texture's alpha (FX).
* BATTLE MODE pages (rules, team pick, stage pick 0x80069C0C), the memo's View / Size tabs + Search / Zoom / Turn,
  the party page's highlight animation (0x80107E78) and the hand cursor's glide (0x80057830's non-jump path).

## Front end round 5 (2026-12-16)

Files: `src/colosseum/front/{BattleMode5,BattleMode5Import}.lua` (new), `Front1Import.lua` (v6: every picture of
colosseumbattle_menu + `battleMode5` DOL tables - needs a cacheVersion bump), `FrontEnd.lua` (Battle Mode entries,
the YES / NO box fill), `field/Memo2.lua` (View / Size tabs; Battle Mode battles kept out of the memo); test
`tests/colosseum_front5_test.lua`. No hooks in other agents' files.

* BATTLE MODE (scene 0x395, FORMATS "Front end round 5"): COLOSSEUM BATTLE -> SOLO / GANG -> COLOSSEUM BATTLE /
  MT. BATTLE VS 100 / CONTINUE / REGISTER POKeMON / POKe COUPON EXCHANGE; the colosseum list with locks, pictures,
  Champ! marks; SINGLE / DOUBLE; the team page; BATTLE NOW -> SINGLE / DOUBLE -> Ultimate / Hard / Normal / Easy ->
  the two random teams -> the battle. Battles run the story's battle code (BattleApp + every round's wrappers,
  installed by BattleMode5 when no field ran yet) on a field stand-in, battle row 0x20A + style, the field from
  ColoImport10's table, opponents from the DOL's trainer list; a won round goes on (eight per colosseum,
  RECONSTRUCTED), the champion flags unlock ORRE / ORRE Lv 100 by 0x800637B0's rule; colosseum_bm5.lua keeps the
  registered team (a copy of the story party), unlocks, champions, Mt. Battle's best.
* MEMO: tabs by left / right; View = the viewer's own camera pulled along its line (Zoom L / R = Q / E, PageUp /
  PageDown, LB / RB) and turned (C stick = right stick, J / L, `,` / `.`) under window 0xA1's bar; Size shows the
  game's unknown lines only.
* YES / NO box (all front-end questions): element callback 0x80105634's gradient quad, colours from the DOL.

Next (front round 6):
* Battle Mode: the rules check 0x800776E4 (registration / Shadow / level rules), the team pick pages 0xBF / 0xC0 /
  0xC1 (choosing the battle's members), how a challenge counts its rounds (0x80063100), the battle row's music
  (0x8020DF00) and the trainer models of the two sides in Battle Mode, GANG BATTLE (could map onto ONLINE's link
  rooms), POKe COUPONS (scene 0x39E), suspended battles, the page / window open animations.
* Memo: Search (X: Name / Color / Type / Order - window 0xCE's rows, the list builder's sort), the Size tab's
  height / weight (species rows' fields not imported), the viewer's real zoom / turn input code and limits.
* Shadow smoke class 0: no Dolphin capture with a Shadow POKeMON yet (see FORMATS); the remaining density is the
  particle draw's (FX).

## Front end round 6 (2026-12-16)

Files: `src/colosseum/front/{BattleMode6,BattleMode6Import,Rules6,Cursor6,TypePic6}.lua`, `field/Memo6.lua` (new);
`Front1Import.lua` (v7: `battleMode6` - needs a cacheVersion bump), `BattleMode5.lua` (team pages, challenge flow,
CONTINUE, music), `FrontEnd.lua` (FE.neighbour = Cursor6), `field/Memo2.lua` (Search, Size); hooks "-- front r6" in
`field/GameWindows.lua` (negative heights) and `field/FieldSummary15.lua` (type pictures, two lines); test
`tests/colosseum_front6_test.lua`. Kit `scratch_claude/colosseum/front6` (steps_bm / steps_memo / steps_summary,
lua/regen7.lua = the piece re-import).

* Team pages: 0xB1 / 0xCC are page states; the game shows window 0xDA (team) + 0xD6 (YES / NO, 42 px up) - faces,
  names (+ gender), "Lv" levels red on a level-rule break, rule-break frames / boxes / check marks, Shadow boxes,
  "Name:" + team name + origin. The old 0xB1 slot layout (names over levels, overlaps) is gone.
* Negative element heights were drawn above their row (every bottom edge of a framed panel sat 28 px too high):
  GameWindows now flips them over y .. y + |h| like negative widths.
* Rules check 0x80076054 on 0xB1's YES (Rules6; rule row 2 for colosseums / Mt. Battle, 0 for BATTLE NOW): Shadow /
  EGG / item / move / EV checks, level min / max / item rule per member, level sum / species / item clauses /
  member count. Messages from the disc.
* Challenge: round 0 + five continues, perfect win +1 continue, CONTINUE BATTLE? (NO = suspend, CONTINUE on 0xAC
  resumes), loss -> use a continue or give up, final round 7 -> champion. Battle music by mode / round /
  colosseum (0x1F / 0x20 / 0x21, Mt. Battle 0x1A / 0x17 / 0x18 / 0x3D5, BATTLE NOW three rows in turn).
* Window 0xBC's box: element callback 0x8006C5D8 (gradient + 4 px scanlines).
* The cursor rule of every game window (0x80102F38) replaces the port's nearest-centre guess (top menu, Battle Mode).
* Memo: Search (window 0xCE: Name / Color / Type / Order / OK, the disc's value lists; result replaces the list, B
  clears); Size tab height / weight from the species rows for caught entries.
* Summary: type pictures (type table +0x02 sprite rows) on the info and moves pages.

Next (front round 7):
* Window / page open and close animations (winRun 0x801026A4 -> 0x80104E80: the window row's open animation is not
  read yet), the A-button picture 0xE87 of window 0xD6.
* The rules pages: 0xBF (rule sets), 0xC0 (Check rules: window callbacks 0x8006C164 / 0x8006C0DC / 0x8006F720,
  digit wheels 0x8006E9A4), 0xC1 (the rules editor) - only GANG BATTLE uses the custom rows.
* Window 0xC8 (a suspended run's team + "Current Battle" / continues, element 0x12BC; 0x8006CCC0 arg 3) and window
  0xEC (CONTINUE BATTLE choice) - the port asks with the YES / NO box.
* Mt. Battle's coupons every 10 wins (0x8025D164), POKe COUPONS, GANG BATTLE.

## Front end round 7 (2026-12-16)

Files: `src/colosseum/front/{WinAnim7,WinAnim7Import}.lua` (new); `Front1Import.lua` (v9: `winAnim7` - sprite loops,
cursor offsets, Battle Mode's bar table; shared_cache62 holds v8 = no cursor offsets: needs a cacheVersion bump),
`BattleMode5.lua` (bar text follows, 0xEC), `BattleMode6.lua` (window 0xEC), `Party4.lua` (slot slides, cursor pulse),
`FrontEnd.lua` (hand bob); hooks "-- front r7" in `ColosseumRuntime.lua` (Host:draw frame tick / close replay),
`field/GameWindows.lua` (drawWindow asks WinAnim7.wrap; element scale), `field/GameUi.lua` (text follows an opening
window: begin / finish / text), `field/Pc33Draw.lua` (window 0x8F's close); test `tests/colosseum_front7_test.lua`.
Kit `scratch_claude/colosseum/front7` (app/steps_r7 = field frame sequences, steps_r7t = front end, steps_sweep = the
goal-2 sweep, steps_r7ec = 0xEC; lua/regen8.lua = the piece re-import; py/winanim.py / anims.py / spranim.py / calls.py).

* The window code from start.dol: no window has an "open animation" field; the per-frame callback (row +0x14) of a
  window starts them in its state 0 / 3 with 0x801080CC (window) / 0x801081F8 (element); the runner holds the window in
  state 1 / 3 while any non-loop animation runs (no input). WinAnim7.WIN lists all 40 windows whose callbacks do it
  (field menu 1 / 7, party 1 / 7 + slot slides by side, bag 0x5E / 0x62, 0x5A-0x5F, mart list 0x76 / 0x7A, quantity
  0x7E / 0x82, name entry 0x56 / 0x5A, P*DA mail pages 0x1C2 / 0x1C6, mail 0x86 / 0x8A, PC 0x8F 0xFF / 0x103, 0x90-0x92,
  snag list 0x1A / 0x1B / 0x25 / 0x26, message windows 0x22 / 0x26 in, 0x2A out). Battle Mode's bar 0xBE and box 0xBC
  animate per element (table 0x80267F68 / pairs 0x80267EA8). NONE in the game: title, top menu, OPTIONS, summary, save
  summary, YES / NO 0x11, Battle Mode pages, the PC's box / menus (they open / close at once).
* Generic in the port: any window drawn through drawWindow without its own window object gets its open animation on its
  first frame and its close animation replayed (same transform) after the screen stops drawing it; text the screen
  draws after the window follows its offset / fade until the next window (GameUi follow7). Custom screens: party slots
  (Party4), the field message box (FieldEvents.drawBox wrapped: 2-frame fade in, 5-frame fade out via a canvas; the
  reconstructed grow is off), the PC (0x8F slides up 512 on leaving; its 0xFF opening only plays on the 0x80055B98
  path - not the box's own entry). Sprite-row loops (0x80104A94) on drawWindow elements; the chosen element's cursor
  sprite animation (the hand's 0x186 bob) on the top menu / Battle Mode hands / 0xEC; the party cursor frame's 0x2D
  pulse.
* Window 0xEC (CONTINUE BATTLE): the game's window at (60, 158) (sdata r13 - 0x7F00), the 0x8006C5D8-style box,
  CONTINUE / SUSPEND, the ball pointer cursor (sprite 188 at its row's +5 / +6 offset, -43).
* Goal 2 re-shoot: title, top menu, OPTIONS, NEW GAME / CONTINUE asks, CONTINUE summary, Battle Mode pages (first,
  solo, Mt. Battle, BATTLE NOW style / difficulty), START menu, party, party action, summary 3 pages, bag + action +
  pockets, P*DA, Snag List, Strategy Memo, PC + its menu, mart menu / list / quantity: nothing broken by the r6
  negative-height flip (frames' bottoms in place).
* Known limits: a closing window's replay draws only the window's sprites (the screen's own text is gone at once); the
  PC's party panel / hand / menus close at once; element-level text follow only on Battle Mode's bar.

Next (front round 8):
* The rules pages 0xBF / 0xC0 / 0xC1 (Check rules: callbacks 0x8006C164 / 0x8006C0DC / 0x8006F720, digit wheels
  0x8006E9A4; the editor 0x8006BB34 / 0x8006C018 / 0x8006F284) - only GANG BATTLE uses the custom rows; GANG BATTLE is
  not reachable (ONLINE's link rooms have no gang mode).
* Window 0xC8 (a suspended run's team + the round line 0x12BC through 0x8006CCC0 arg 3) on CONTINUE.
* POKe COUPONS (window 0xB9, callback 0x8006E160) and Mt. Battle's coupons every 10 wins (0x8025D164).
* Cursor-object loops of the field / party action menus (0x38 arrows) and the PC's own loops (0x10F sprite swap,
  0xA0 hand 0xCC bounce, 0xA3 arrows) in the custom-drawn screens; the mart's text during the close replay.

## Front end round 8 (2026-12-16)

Files: `src/colosseum/front/Target8.lua` (new; installed by `front/FrontBattle.lua`); `battle/BattleRules.lua` one
"-- front r8" line (R.targets keeps a chosen partner when `R.allyTargets`); test `tests/colosseum_front8_test.lua`.
Kit `scratch_claude/colosseum/front8` (app/steps_target.lua = every target kind in a double, keys / pad / touch, the
info box, the ball picker; app/steps_plus8.lua = a Colosseum+ trainer double through PlusBattle.start; py/scanli.py).

* USER BUG "can't see which POKeMON I'm attacking in doubles": the round-18 pointer (a gold triangle + name over the 3D
  model, foes only) is replaced by the game's picker: window 0xFF's arrow beside the target's HP box (only the chosen
  one, sliding with sprite 947's loop), the move window dimmed under it (animation 0x20), cursor by the default mover
  (Cursor6, mode 1), first choice the box 0x46's foe, B back to the move window (lit again).
* Who is offered (0x8026503C): both foes AND the partner, when a kind-0 move has at least two other living battlers
  (so one foe + the partner still asks); every other target kind goes straight on. A chosen partner is hit (Gen 3).
* Touch: a tap on an offered HP box (or its arrow) chooses it, a second tap confirms; elsewhere = A. Pad: BattleApp's
  map (dpad / a / b) reaches the same keys.
* The ball's picker (Battle19's "btarget"): the same arrows, foes only, no bag behind it; a plain POKeMON is refused in
  the picker (messages 0x7716 / 0x7702 by value 0x99F, 0x40 frames) instead of spending the turn.
* The move window's info box: the type PICTURE (the type table's sprite) instead of the type's name; SHADOW RUSH
  "--/--" without a picture, "????" "??/??" with the ??? picture.
* COLOFRONT8_OFF=1 (or Target8.on = false) gives back the round-18 pointer.

Not done / next:
* Battle kind 16's own UI (move window 0xF7 + INFO page 0xF9 / 0xFA, the button-picture picker 0x104): no battle row on
  the disc uses kind 16.
* When the ball picker is skipped (0x801F7EF0) is not read: the port keeps Battle19's rule (two foes standing).
* The picker's PP / "/" positions are the round-18 centred text, not message 0x197's measured layout.
* Round-7 leftovers (rules pages 0xBF / 0xC0 / 0xC1, window 0xC8, POKe COUPONS, OPTIONS title bar, the party CANCEL
  through the action window) not done this round.

## Front end round 9 (2026-12-16)

Files: `src/colosseum/front/{BattleMode9,BattleMode9Import,Coupon9}.lua` (new); `Front1Import.lua` (v10: `battleMode9` -
needs a cacheVersion bump), `BattleMode5.lua` (pages, bar, coupons, page order), `WinAnim7.lua` (Battle Mode element
animations, `pending`), `Options2.lua` (title bar, value frames, speakers, row help, bar pulse), `Party4.lua` (CANCEL under the
action window), `FrontBattle.lua` (Coupon9); "-- front r9" lines in `field/FieldShop17.lua` (7 lines: coupon marts) and
`field/FieldPartyWindows.lua` (2 lines: the CANCEL row); `tests/colosseum_front7_test.lua` version check (>= 9); test
`tests/colosseum_front9_test.lua`. Kit `scratch_claude/colosseum/front9` (app/steps_r9.lua = front end, app/steps_field9.lua =
party + coupon mart, lua/regen9.lua = the piece re-import, dol/ = Dolphin movies a* / b9* / o300 / c600).

* BATTLE MODE ELEMENT ANIMATIONS (round 7 had "none"): every page window's callback calls 0x80070D84, which gives each element
  its kind's open / close animation (the window's own list first, else by place: x < 300 -> 3 / 4 / 5, else 6 / 7 / 8 by
  y < 100 / < 200 / below; 0x80267EA8 + 4 kind); the cursor fades in (0x1CA). Pages run modally (0x80071344): the old page AND
  the bar 0xBE close first, then the next page and the bar open together (Dolphin COLOSSEUM BATTLE -> SOLO frames).
* The bar's QUESTION TAB (0x800706C4: per page a message and a short / tall tab, stretched to the text) and the subtitle
  right-aligned in its element in a smaller type (Dolphin); 0xB9's subtitle, the rules pages' title (0x80070A9C).
* CHECK RULES (0xAE row 6 -> 0xC0, read only), CONTINUE's window 0xC8 + 0xD6 (its two choices), POKe COUPONS:
  earned per 0x8025D164 (colosseum final round sets, Mt. Battle adds), the coupons-obtained line at the run's end, page 0x105's transfer
  questions into the story save; the COUPON EXCHANGE (0xB9 choice 0 -> mart 11) on window 0x83 + 0x60 with the coupon
  count and rank picture; the story's coupon marts (mart flow >= 2: marts 11 / 13) price and pay in coupons.
* OPTIONS (vs Dolphin): the title bar's text (element 1326, 0x800205C8), the value frame on the chosen values, two
  speakers (STEREO) / one (MONO), both values white, the row's own help line, the chosen row's bar pulse.
* Party: the port's own CANCEL row is not drawn under the action window (it showed through; the game's 0x63 has none).
* Messages and questions (Battle Mode's, the top menu's) show in the message window 0x10 (0x80106D3C kind 2: frame
  sprites, ball pictures, the box fill, its open / close animation) instead of the help box (Dolphin).
* YES / NO (window 0x11): the pointer (sprite 188 at the chosen row's cursor offset) and both words white, as Dolphin shows.

Sweep vs Dolphin (no save in the Dolphin kit: title, top menu, OPTIONS, Battle Mode pages without a team, BATTLE NOW):
fixed the above; FOUND, not done: the BATTLE NOW / Battle Mode pre-battle VS SCREEN (stadium name, both teams' faces, the two
trainers' models and names: Dolphin gfx9 b3) is missing in the port; the decide delay (a few frames) before a page closes.
Field menus (START, PC, marts, memo) could not be compared (no story save in Dolphin).

Colosseum+ menus (PLUS kit shots, plus8): the title "+" is the game's title scene + the port's mark; HMs list in the TM pocket
on the game's bag window; FLY / field moves sit in a full-height copy of window 0x6B above the game's action window (a box
sized for four rows with one row - PLUS's file plus/hm/HmPartyMenu.lua); the shiny rate is a row of the port's settings hub
(ColoOptions), not a game window; + texts spell the series name without the game's accented glyph.

Next (front round 10):
* The pre-battle VS screen (scene 0x397 toolbattle_menu before the battle row runs: find its windows / models).
* Rules pages 0xBF / 0xC1 (only GANG BATTLE), the coupon factor's member list (r13 - 0x7974 is set by a module not found),
  the marts' message rows (r13 - 0x79E4: not found on the disc), the coupon rank by the lifetime total (save field 0xE: the
  port's story save has no total), the EXCHANGE / PRIZE LIST / INFO menu on the field's coupon marts.
* The decide delay before a Battle Mode page closes; closing ghosts draw only sprites (texts vanish at once).

## Front end round 10 (2026-12-16)

Files: `src/colosseum/front/{Vs10,Vs10Import,PlusMenu10}.lua` (new); `Front1Import.lua` (v11: toolbattle_menu's pictures +
its 3D background menu_bg01, the chara_big trainer pictures, `vs10` tables - needs a cacheVersion bump), `BattleMode5.lua`
(the card before every battle), `Options2.lua` + `FrontEnd.lua` (a + run's SHINY ODDS row); "-- front r10" lines in
`field/GameWindows.lua` (2: the elements' blend kinds), `plus/hm/HmPartyMenu.lua` (1: the field moves' window),
`plus/PlusContent.lua` (1: the POKéMON spelling); test `tests/colosseum_front10_test.lua`. Kit
`scratch_claude/colosseum/front10` (app/steps_vs10.lua = the card at SPEED 1 (VSRUN=now | colo), steps_opt10.lua = OPTIONS
+ the four-row page, steps_plus10.lua = the field-move window; lua/regen10.lua = the piece re-import; out/cmp_vs10.png =
port vs Dolphin).

* THE VS CARD (FORMATS "Front end round 10"): BATTLE NOW / COLOSSEUM BATTLE / MT. BATTLE now show window 0xBA before each
  battle: the team page fades to black, the card fades in over menu_bg01 (cam_menu_bg01), the colour bands and the boxes
  slide in (side 0 from the right, side 1 from the left, columns 0.1 s apart), the trainer panels after 0.7 s (the
  chara_big pictures by the trainers' battle models, side 0 the right picture - Wes's by default - side 1 the left one),
  the names (side 0 the team's name right-aligned, side 1 class over name), the title picture of the colosseum (Mt.
  Battle's own), the round line ("Battle n" / Semifinal / Final, Mt. Battle's trainer number, none for BATTLE NOW), then
  the 4 s hold while each box opens (three pictures 0.1 s apart) on the POKeMON's face, the card stays while its
  fanfare plays (the song's sequence length), fades out over 20 frames (0x1C6), and the battle's own transition starts
  from the card's background. A / B from the hold on skips the rest (as the game). Story colosseum battles do NOT show it
  (window 0xBA is opened only by scene 0x397's code). Played at SPEED 1 in the real app (BATTLE NOW SETH / THOMAS vs
  ATHLETE NOMOL / COOLTRAINER CRUIK / FUN OLD LADY DESOR, Phenac colosseum round 1 vs ROLLER BOY GARLOW); side by side
  with Dolphin fx10 b6 the layout, slides, pictures, names and timing match.
* THE WINDOWS' BLEND KINDS (from code, every game window): element flag bits 4-5 = 1 multiplied, 2 added (0x80104B4C ->
  0x80108C14 -> 0x800DA4C4). The VS bands now darken the background as Dolphin shows; OPTIONS' rows show the background
  through with the added stripes (closer to Dolphin o300; the chosen row's colour stage still differs - TEV not read).
* menu_bg01 is drawn without front round 2's texAlphaFix (its pokeball layer keeps its material alpha: faint, as Dolphin).
* COLOSSEUM+ (told to COLOSSEUM+ r12 here - one hook line each in its files, logic in front/PlusMenu10): the field moves get
  their own window in the game's 3-row party window art (0x10F) sized to their rows (was a 4-row copy of 0x6B); + texts
  read through PlusContent.text get the game's spelling POKéMON / POKé (the font's accented glyph); OPTIONS in a + run
  has a fourth row SHINY ODDS between Rumble and Done (rows closed up to fit; the label in the font, the value in the
  value frame, left / right step the odds, B restores). The stray ':' asked about was not found in a + menu: the only
  "WORD: " texts are the gyms' signs ("LEADER: name"), which read as sign text and were kept.
* Goal 2: the decide delay before a Battle Mode page closes - the window runner (0x801028B0) sets the done byte on the A
  frame and plays the decide sound; no wait in the runner or the page loop (0x80071344); the frames before the next
  page are the close animations ported in round 9. Nothing changed.

Next (front round 11):
* The member pick pages after the card (0x80063D14: pages 0xC4 / 0xC6 "Please choose POKéMON", menu_047's art, YES /
  RESELECT) - the battle then uses the chosen members.
* The results card after a Battle Mode battle (window 0xBA mode 1: HP bars per member, WIN / LOSE / DRAW pictures scaling
  in, song 0x1E; 0x80062948).
* The four-trainer (gang) layout and chara_small; the gang name texts.
* The TEV colour stage of blend kind 1 / 2 windows (OPTIONS' chosen row), and a sweep of the other kind-1 / 2 windows
  (0x16 save summary, 0x25 / 0x26 Snag List, 0x53, 0x96, 0x9A, 0xC0 / 0xC1) vs Dolphin.
* menu_bg00 (the top menu) may have the same texAlphaFix over-darkening as menu_bg01 - compare with Dolphin.

## Front end round 11 (2026-12-16)

Files: `src/colosseum/front/{Res11,PlusMenu11}.lua` (new); `BattleMode5.lua` (BM:ask's third argument = start on NO; the
results card first in battleDone), `BattleMode9.lua` (0x3D54 on NO), `Vs10.lua` (3 "-- front r11" lines: update / action /
element hooks for the results card); "-- front r11" lines in `field/FieldPdaScreen.lua` (1: the description line),
`plus/PlusJournal.lua` (2: the P*DA rows' fit, the title bar's hidden "Search"); test `tests/colosseum_front11_test.lua`.
Kit `scratch_claude/colosseum/front11` on D: (app/steps_res11.lua = BATTLE NOW -> card -> battle (SPEED 4) -> results card
(SPEED 1); appp/ = the + real-run driver (PLUS r14's app with paths to front11) + appp/parts_f11.lua PART F11 (P*DA / JOURNAL,
field-move window, type-puzzle chooser) and OPTSHOT=1 (OPTIONS from the + run's top menu); py/sw.py = a switch-tree walker).

* YES / NO DEFAULTS (FORMATS "Front end round 11"): the game's helper 0x8001E074's 4th argument is the first row. The top
  menu's CONTINUE and NEW GAME questions DO open on NO in the game (0x800214B4 / 0x800212A8 pass 1) - the port was right
  (harnesses must press up first, as they do). Battle Mode's "quit?" (0x44DF) and "lose the coupons?" (0x3D54) open on NO
  in the game and opened on YES in the port: fixed. Checked and already matching: the end-of-story save (0x444C, YES), PC
  release (window 0xA7, NO), name / teach / forget / item questions and the field's script YES / NO (window 0x12, YES),
  CONTINUE BATTLE? (0xEC, first row), the coupon save (0x3C03, YES), continue? (0x3C13, YES). COLOSSEUM+: its top menu is
  the same front end (same defaults); its quest / puzzle questions use the field's choice box (row 1 = YES, as window 0x12).
  Not in the port (no question to fix): OPTIONS' save question 0x3D82 (the port saves at once), the PC's save scene
  0x80038A0C (0x3C01 "save your progress?" on YES, then 0x1B60 overwrite? on NO; the port's PC SAVE saves without asking -
  STORY's FieldShop17; a candidate for a later round), the card overwrite 0x3C02 (never applies: one save per run).
* THE RESULTS CARD (window 0xBA mode 1, from code): after every Battle Mode / BATTLE NOW battle the card comes back over
  menu_bg01 with song 0x1E: the slides, every box open on its face, an HP bar under each (sprite 788 + the fill from max
  HP down to the HP left at half a bar per second; green / yellow <= 0.5 / red <= 0.2), the fainted boxes (sprite 745),
  then 1.3 s, the WIN / LOSE (or DRAW) pictures scaling from 2.0 to 1.0 with their alpha, 6 s hold (A / B skip from
  there), then the challenge flow (round 6's questions). Played in the real app at SPEED 1 (BATTLE NOW vs ATHLETE NOMOL,
  the battle itself at SPEED 4; shots front11/shots_app/res11). COLOFRONT11_RES_OFF=1 turns it off.
* COLOSSEUM+ in a REAL + run (launcher -> COLOSSEUM+ slot 1 -> the front end with the "+" -> CONTINUE -> the field):
  OPTIONS' SHINY ODDS row (keys, pad up / down), the party's field-move window (FLY over the action window; keys, pad),
  the P*DA's JOURNAL entry and page (keys, pad RB tabs), the type-puzzle chooser (R2 grotto crate). FOUND + FIXED: with
  JOURNAL and the online LINK entry the P*DA had six entries and Cancel sat on the description line - the rows now close
  up to the fifth slot (front/PlusMenu11); the + / online descriptions ran off the screen - squeezed to the line; the
  journal's title bar showed the P*DA's "Search" (no search there) - hidden as on the P*DA's main page.

Not done / next (front round 12):
* The member pick pages 0xC4 / 0xC5 / 0xC6 / 0xC7 (0x80063D14; FORMATS round 11 has the windows and the page states; the
  page callbacks - the choosing - are not read).
* The four-trainer (gang) layout: the port's Battle Mode runs no four-trainer battle (Battle Mode's GANG rows need the
  battle code's multi battle first); elements 3073-3224 are listed in FORMATS.
* The TEV colour stage of blend kind 1 / 2 windows (OPTIONS' chosen row) - not read this round (no Dolphin kit on D:).
* The PC's save question (0x3C01 / 0x1B60) for STORY's PC menu; the journal's list still in the port's own text layout
  (the P*DA's entry art holds four rows; a + page design is COLOSSEUM+'s call).

## Front end round 12 (2026-12-16)

Files: `src/colosseum/front/{Pick12,PlusMenu12}.lua` (new); `PlusMenu10.lua` (a long field-move name squeezed to the frame);
"-- front r12" lines in `front/Vs10.lua` (3: begin / update / draw of the pick page), `front/BattleMode5.lua` (2: the picked
members into the battle), `front/FrontEnd.lua` (3: keys / pad / touch to the pick page), `field/FieldBag.lua` (1: install
PlusMenu12), `plus/hm/HmPartyMenu.lua` (1: the joined row list; its two old "game's rows" lines removed); test
`tests/colosseum_front12_test.lua`. Kit `scratch_claude/colosseum/front12` on D: (app/steps_pick12.lua = BATTLE NOW -> card ->
the pick page at SPEED 1; appp/parts_f12.lua PART F12 = the + party action window, F12REAL=1 = a real HM teach first).

* USER BUG "taught an HM, can't hit DOWN to SUMMARY" (real + run, slot 1): the arrow keys / D-pad / stick did walk from the
  field move to SUMMARY in the D: tree, but every other key was swallowed while a field move was chosen - W / S (up / down in
  every other field menu) left the cursor on the field move; a tap anywhere on the action window was B (no rows for touch);
  no move sound entering / leaving a field move. Now (front/PlusMenu12) the field moves and the game's four rows are one list:
  keys, W / S, pad, stick step through it with wrap both ways and the window's move sound; taps move the cursor / a second tap
  is A / outside both windows is B; W / S and taps also work in the vanilla action window. Proved with a REAL teach (bag -> HM
  ROCK SMASH -> SKARMORY, forget flow) and fixtures (one field move, two field moves) at SPEED 1.
* THE MEMBER PICK PAGE (FORMATS "Front end round 12"): after the VS card, window 0xC6 over the card's background: both sides'
  bars, the player's six boxes with the button pictures, faces, item marks, names, levels; picks by the game's six buttons
  (D-pad LEFT / UP / DOWN / RIGHT, Y, X; keys also 1-6, Y / X keys; L / Q / Backspace takes back; touch a box), sounds 0x3C3 /
  0x25, the filled marks' slide and fade; the opponent picks its first members one per 0.8 s; the question window 0xC5 (row 2 /
  B reselects); the battle uses both sides' picked members in the picked order (single 3, double 4). Played in the real app
  (BATTLE NOW, SPEED 1 frames).

Not done / next (front round 13):
* The pick page's stats window 0xC7 (R held + a member's button) and its open / close animations; the +0x08 condition of the
  line (0x3C1E vs 0x3DB4); the CPU side's pad number in its name line (2 assumed).
* Dolphin comparisons (OPTIONS' chosen-row TEV colour, blend kind 1 / 2 windows): see the report - no Dolphin kit on C: / D:.
* The four-trainer (gang) panels and the GBA pick path (0x800681B4).
* COLOSSEUM+ JOURNAL list art (proposal for the PLUS agent, not built): the P*DA's mail list (Mail27 / Mail28: the game's
  e-mail list window with its scroll, row bar and sounds) suits the quest list better than the P*DA entry art (four rows):
  quest title in the row, the mail's read / unread mark reused as done / open, the mail page for the quest text.

## Move FX + battle camera (fx round 1, 2026-12-14)

Files: `src/colosseum/battle/fx/` (WzxWalk, Fx1Import, SeqPlayer1, ParticleDraw1, MoveFx1,
MotionRate1, KoOrder1, Fx1), hooks `-- fx` in field/FieldScripts.lua (install), FieldImport.lua
(collect / write), Wzx33Import.lua (texture offsets). Needs a cacheVersion bump (STORY). Tests
`tests/colosseum_fx1_test.lua`. Kit `scratch_claude/colosseum/fx1` (steps_seq = the audit viewer,
steps_ko = the KO order, steps_move = real turns).

### Audit (structure only: what the disc's sequences hold, what the port showed / shows)

Columns: the move (Gen 3 id), its family, the kind-1 (attack) and kind-2 (damage) sequences' record
counts - gen = type-3 generators, stg / own = type-4 colour lists on the stage / the battler, cmd =
other type-4 kinds, snd = sounds, scn = type-2 model scenes - then the port before this round and
now. "Before" for every move: the battler's motion at twice the game's speed, the damage effect on
the damage event; 13 moves (marked r33) had particles (every root generator of the bank, wrong
texture offsets), all others NO effect at all.

| Move | Family | Attack seq | Damage seq | Before | Now | Left |
|---|---|---|---|---|---|---|
| 33 Tackle | contact | snd 1 | gen 1, snd 1 | none | hit burst on the target, sound | - |
| 98 Quick Attack | contact | own 1, cmd 9, snd 2 | gen 1, own 1, snd 1 | none | burst, colours, sounds | cmd 9 |
| 44 Bite | contact | own 1, scn 1, snd 1 | gen 1, own 1, scn 1, snd 1 | r33 | particles, colours | scn (jaws) |
| 7 Fire Punch | contact | gen 2, own 1, snd 2 | gen 1, own 1, snd 1 | none | flames, colours | - |
| 24 Double Kick | multi-hit | snd 1 | gen 1, snd 1 | none | hit burst | class 0x80210B08 order |
| 31 Fury Attack | multi-hit | snd 1 | gen 1, snd 1 | none | hit burst | class order |
| 66 Submission | recoil | gen 1, own 1 | gen 1, own 1 | none | particles, colours | - |
| 52 Ember | projectile | gen 1, own 1 | gen 1, own 1, snd 2 | r33 | embers, colours | travel = generator's own motion |
| 61 Bubble Beam | projectile | gen 1, own 1 | gen 2, own 1, snd 2 | none | bubbles | - |
| 188 Sludge Bomb | projectile | gen 2, own 1 | gen 2, own 1 | none | sludge | - |
| 247 Shadow Ball | projectile | gen 6, own 1, snd 2 | gen 2, own 1 | none | ball glow, burst | - |
| 58 Ice Beam | beam | gen 6, own 1, scn 2 | gen 1, own 1, scn 1 | none | mist, shards, stage dim | scn (the beam model) |
| 63 Hyper Beam | beam | gen 1, own 1, scn 2 | gen 2, own 1, scn 1 | none | glow, stage dim | scn (the beam) |
| 85 Thunderbolt | beam | gen 2, own 1 | gen 1, own 1 | none | bolts, stage dims 128 -> 45, burst | - |
| 94 Psychic | special | gen 1, own 1, cmd 12 | gen 1, own 1, cmd 12 | r33 | particles, colours | cmd 12 |
| 93 Confusion | special | gen 1, own 1, cmd 12 | gen 5, own 1, cmd 12, snd 3 | r33 | particles, colours | cmd 12 |
| 53 Flamethrower | beam | gen 6, own 1 | gen 5, own 1, snd 2 | none | flames | - |
| 57 Surf | field-wide | gen 10, own 1, scn 2, snd 2 | gen 11, own 1, scn 2 | none | spray, foam | scn (the wave) |
| 240 Rain Dance | weather | gen 5, own 1, scn 1 | - | none | rain | scn |
| 241 Sunny Day | weather | gen 1, own 1, scn 1 | - | r33 | glare | scn |
| 201 Sandstorm | weather | gen 1, own 1, cmd 11 | own 1, cmd 11 | none | sand | cmd 11 |
| 258 Hail | weather | gen 2, own 1 | gen 1, own 1 | none | hail | - |
| 14 Swords Dance | self (kind 3) | gen 9, own 1, scn 1, snd 4 | - | none | swords' sparkles, shot | who plays kind 3 |
| 45 Growl | status | gen 1, own 1, scn 1 | - | none | sound rings | scn |
| 86 Thunder Wave | status | gen 1, own 1, cmd 12 | gen 1, own 1, cmd 12 | none | sparks | cmd 12 |
| 77 Poison Powder | status | gen 1, own 1 | gen 2, own 2 | none | powder | - |
| 95 Hypnosis | status | gen 1, own 1, cmd 12 | gen 1, own 1, cmd 12 | none | rings | cmd 12 |
| 104 Double Team | self (kind 3) | own 2, cmd 9, scn 1 | - | none | colours | cmd 9, scn |
| 131 Spike Cannon | multi-hit | scn 1 | gen 1, own 1, scn 1 | none | hits | scn, class order |
| 356 Shadow Rush | Shadow | gen 1, stg 1, snd 1 (row 355 by its key 2355) | gen 1, stg 1, snd 1 | none, camera left on Wes | dark rush + burst, shots on the attacker / target | - |
| 89 Earthquake | field-wide | own 1, scn 1 | gen 1, own 1, scn 1 | none | dust, stage colour | scn, camera shake (cmd?) |
| 105 Recover | healing (kind 3) | gen 1, own 1 | - | none | glow | - |
| 76 Solar Beam | two-turn | gen 1, own 1, scn 2, snd 3 | gen 2, own 1, scn 1 | none | charge glow | scn, charge turn order |
| 19 Fly | two-turn | snd 1, type 6 | gen 1, snd 1 | none | hit | the fly-up turn |
| 91 Dig | two-turn | gen 1, own 2, scn 1, type 6 | gen 1, own 1 | none | dust | scn, dig turn |
| 12 Guillotine | OHKO | own 1, cmd 9 | gen 1, own 1, snd 2 | none | hit | cmd 9 |
| 32 Horn Drill | OHKO | gen 1, own 1 | gen 1, own 1 | none | drill sparks | - |
| 235 Synthesis | healing (kind 3) | gen 1, own 1, snd 2 | - | none | glow | - |
| 143 Sky Attack | two-turn | gen 2, own 1 | gen 1, own 1 | none | glow | charge turn |
| 156 Rest | self (kind 3) | gen 1, own 1, cmd 12, type 6 | - | none | glow | cmd 12 |

(own = model colour lists on the battler (target 2) or the stage (target 1): 836 of the disc's 955
colour lists dim / tint the STAGE, 107 the battler, 12 (the balls' down-in) the screen filter.)

### Next (fx round 2)

1. Type-2 MODEL SCENES (545 records: beams, Surf's wave, Bite's jaws, weather domes, the
   balls): import every sequence's scene DATs as models (Wzx32Import does it for evolution only)
   and play their clips at the record's times, placed like type 3.
2. Type-4 kinds 9 (0x8013D604 keys: a camera shake? 13), 11 (30), 12 (39), 8 (15), 5 (14): read
   their run-time objects (vtables near 0x80314638 / 0x80314AE8) - the screen shakes / flashes.
3. Type 3's role placement (0x801D8E48: position / scale / turn per role, 0x801D9950's scale) and
   the generator flags (body +0x04 bits -> 0x80118CF4 ..); the particle TEV / blend (psdisp.c).
4. The other effect classes (0x80210B08 multi-hit, 0x80210EC8, 0x80210E5C, 0x8020FAC0) and who
   plays kind 3; the two-turn moves' first turn.
6. Glow particles still drawn as squares on some banks (Shadow Ball, Sludge Bomb): the frame /
   group a program picks vs the GX texture-coordinate set-up of 0x8016AB94 (only the mirror part
   is read); the Shadow smoke (wzx_dark_pokemon) is very dense at the battle camera's distance -
   the role scale (0x801D9950) is not ported.
7. Phone: heavy moves cost up to ~10 ms update + ~14 ms draw with JIT off (Surf / Shadow Ball,
   ~1,000 particles) - a particle budget on LOW.
5. Dolphin captures of the same moves (Phenac Stadium kit, gfx9) for side-by-side sheets; the
   battle camera's tightness against them.

## Models audit round 5 (side track)

* Done (NEEDS a cacheVersion bump + re-import - verified on a scratch re-import of the retail disc,
  cache 46 code + this round, 1,530 s on a loaded machine): USER BUGS - Sharpedo white (a TEX_BUMP TObj taken
  as the colour map: 54 MObjs / 10 models; HsdScene meshFor, TevImport, MatAnimImport skip bump TObjs), dark
  Pokemon / Cradily (COLORMAP BLEND at blending 1 or REPLACE on the DIFFUSE lightmap replaces the material
  diffuse: 1,641 model MObjs / 246 models, 781 room MObjs; Duskull's black-diffuse unlit eye part), battle skies
  (models/SkyFar: the stage's sky dome at r 5,000-13,500 was past the battle camera's 4,000 far plane; field
  rooms too), doors (models/PropAnim: door row object id = set k + 1, native 96's clips per row at 0.5 a tick
  held, door sounds 0x44 / 0x4BE, non-door small sets loop clip 1 as the room loader does, native 97's clip modes;
  Door23Import keeps row +5 / +6 / +8). StageAnim checked in real battles (10 stages). Billboards H / R from
  code (0x801985E0 / 0x80197C70). Blinks: Pokemon blinks were never switched off; 90 .pkx carry no blink clip
  index (+0x20 = -1: Umbreon) and the game's battle blink (0x801DF1D0) skips them. FORMATS "Doors and small
  sets, billboards H / R, bump TObjs, blinks".
* Not done (round 6): native 97's character parts (mode 0x20 / the step of modes 1-2: STORY's character code);
  room billboard joints (17 room DATs; baked at rest); field NPC idle / look / talk motions and path clip choice;
  Skin43 sheets; TEV on env-map stages / third TObjs; COLORMAP BLEND with blending strictly between 0 and 1
  (17 MObjs: lerp needs a shader term); the 781 brighter room MObjs re-checked against Dolphin by GRAPHICS;
  BattleApp:play leaves a.clip nil (falls through to FieldActor.clip) for a model with no idle clip (the egg).
* Follow-up (user bug, cutscene T-pose): 98 / 195 character models have a clip 0 whose joint tracks are all
  constant at the bind pose (the T-pose; its material swaps the eyes); scripts play clip 0 through native 51
  (0x8018B76C, no remapping) 153 times, S1_out's main function on Wes at the Stand opening. models/ScenePose
  (RECONSTRUCTED from the Dolphin frame): a bind-pose clip keeps the joints where the last motion left them
  (else the idle clip); runtime only, no import change. Round 6: read why the game never shows it (the
  character motion kind at +0x90, 0x80185B90 / 0x8018F08C) and play each room's scenes in a harness.
* Follow-up (user bug, Loudred's nose): a base map's texel alpha was used although its TObj's ALPHAMAP is
  NONE (113 maps / 71 .pkx). Import records ALPHAMAP (HsdScene / CmdlFormat "-- models r5" lines) - NEEDS a
  cacheVersion bump; models/TexAlpha draws those opaque parts uncut. Missing-part checks in scratch models5/lua
  (parts5, scale5, alpha5).
* Follow-up (user bugs, battle skies / clear colour / lift doors / Spinda): battle stages' SMALL sets (RoomProps,
  e.g. M1_out_bf set 3 = Phenac's turning sky dome, Pyrite's windmill) were never drawn in battles -
  models/StageAnim now draws them looping clip 1 (sky on Phenac, Pyrite, Mt. Battle, Outskirt, D1_out_bf
  verified). The frame clears to black (models/ClearColour; one "-- models" line each in field/Field.lua and
  battle/BattleApp.lua). Door rows may name big sets (lift doors) - held, not looped; come-near door rows fire
  on the plane's enter only (31 flagless rows). OPEN: Loudred's nose (not alpha, not hidden, not a layer - the
  face part is present and drawn: envelope placement to check next), Spinda's eyes = multi-layer TObjs (the
  head MObj has 5 UV layers: REPLACE + ALPHA_MASK + MODULATE; 356 MObjs in 98 files, 41 .pkx) - needs a
  GRAPHICS multi-texture shader term; the lift-door loop is not reproduced in a harness yet.


## Models audit round 6 (side track)

* Done (runtime only, NO import change, no cache bump): LIFT RIDES from the common script (functions 6 / 7 / 12,
  read in common_rel; FORMATS "Lift rides ..."): models/LiftDoors - the lift door set opens (0x44), Wes walks to
  the set's joint and turns, it closes (0x44), the ride clip plays with Wes on the joint (0x45), the fade starts
  0.5 s before the ride clip ends (native 97's returned length / native 157), and on arrival the target lift is
  shut, rides, stops 0x45 + 0x46, opens (0x44), Wes walks out 25 units, it closes (0x44). Realgam Tower's three
  lifts (function 12's door 158 / 159 / 160 branches) ride before round 41's warp. Played by WALKING Wes in
  (held keys, no teleport) in D1_labo_B1 -> D1_labo_1F and D4_tower_2F (both links): no door loop, door state
  changes = open / close / ride only. Round 5's come-near fix holds (standing on the plane fires once).
* Native 96 from code: state 2 on a FLAGLESS row always closes (the 29 lift / inner doors never closed in the
  port); a house door's come-near row shares its plane with the warp row - the door now opens on the touch
  that starts the warp's fade (it never opened before: Door23.touch was skipped once the fade began). Walked:
  M1_out shop + house A doors (0x44), M4_bottom_1F kind-3 door (0x4BE), M2_police_1F inner door (kind 1 with a
  collision object), lab B1's scripted inner door 89 (open / close by the room script).
* Character motion kind (+0x90, 0x80185B90) read: player-control only, speed thresholds 0.4 / 1.5, the
  character table's kind -> byte map (FORMATS); native 51 plays the model's clip directly. The reason the game
  never shows the bind-pose clip 0 is still not in code: models/ScenePose stays RECONSTRUCTED. Scene audit
  harness (scratch models6 field_steps_m6_scenes.lua) ran the 179 room functions that play clips (story
  checkpoint h45f_s06): 300 scripted clips, 1 bind-pose clip (Wobbuffet clip 5, M3_houseB_1F fn 8 - ScenePose
  holds it), 0 actors without a clip, 5 clips past a model's clip count (the game's 0x800ECCA8 skips those
  too: the port's playClip refuses them the same way); 40 functions stopped at their battle. Other story
  points take other branches (S1_out fn 11's Wes clip 0 is not reached at h45f).
* Not done (round 7): Rui riding the lift (0x801C8E14, native 197 kinds 2-5 / partner present), the tower ride
  room (floor 123) and its arrival scripts, field NPC idle / look / talk motion clips (beyond STORY's Idle44 /
  Path44), the 17 rooms' billboard joints, Skin43 sheets, the remaining battle skies (Agate, Gateon, Snagem,
  Battle Mode) and Dolphin compares.


## Models audit round 7 (side track)

* Done (runtime only, NO import change, no cache bump): RUI ON THE LIFTS from code (native 197 0x801C9B6C ->
  0x801C8E14 with the partner flag; Rui's route 0x801C9910: straight / via Wes's spot / ten side steps, else the
  solo native 97): Wes walks to the joint -5, Rui (0.2 s later, 3 s per waypoint) to +5, both turn to the ABSOLUTE
  yaw 0 over 0.5 s (0x8018805C - round 6's "face back out" was a guess), both ride the joint; arrival Wes put +5 /
  Rui -5, both walk 25 out (Rui 0.2 s later), the flag cleared. Played: D1_labo_B1 -> 1F with Rui (models7
  run_lift2). The partner follow (Partner44) is held while a sequence owns Rui.
* THE RIDE ROOM (floor 123, D4_out_2) from code (models/RideRoom7): native 34 only queues a call (0x80426BD0
  +0x18C), native 31 (every main loop's poll) runs it in the next room; every Realgam dome / tower door (common
  function 12) rides through floor 123, whose function 7 plays the trip: the event camera (code = camera DAT ref),
  sound 0x45, native 197 kinds 2..5 (Wes / Rui on door 163's set joint with +-5 offsets, clip 22..26 / 1..), native
  60 turns, 150 ticks, native 34 (common function 7 = the lift arrival) and native 95 to the target. Played by
  walking: D4_tower_2F -> ride (capsule down the column, clip 24) -> 1F lift 158 arrival; 2F -> casino (clip 25,
  up, no arrival); D4_dome_1 -> dome_2 (the walkway, clip 1, kind 5). Natives 114 (field set hide / show) and
  197 kinds 0 / 1 (-> native 97) now handled in field rooms. Common-script refs read 0x059601xx (function xx).
* T-pose (goal 2): scene audits at the new game (r22 d22c_s02: S1_out / S1_shop_1F, 14 functions, 51 clips) and
  the Phenac arrival (d22c_s05: 6 M1 rooms, 28 functions, 37 clips): 0 bind-pose clips, 0 actors without a clip.
  S1_out's clip 0 on Wes is in its main loop (flag 986 clear + Wes in a box -> clip 0 then the Stand scene fn 8);
  0x800ECCA8 skips a clip equal to the current one unless the model flag 0x80. Root cause still not found:
  ScenePose stays RECONSTRUCTED.
* Not done (round 8): Rui's route when he is on another floor level (tower 2F: Rui at y 0 / 40 below Wes - the
  partner placement, he then rides solo per the code's "no route"); the ride room's first-visit fly-by (flag 1118)
  not seen in a run; NPC idle / look / talk clips, the 17 rooms' billboard joints, Skin43 sheets, battle skies
  (Agate, Gateon, Snagem, Battle Mode), interior black-clear shots, Dolphin compares.


## Models audit round 8 (side track)

* Done (runtime only, NO import change, no cache bump): USER BUG "Wes T-posed in the Outskirt Stand scene" - ROOT
  CAUSE FROM CODE (models/LockIdle8, FORMATS "Native 32 / 33, the pad mover"): S1_out's main loop puts Wes on clip 0
  (the bind pose) and calls the Stand scene; the scene's first character native, 32 (0x8012BCA4), runs the pad mover
  0x8012C660 at speed 0 on both pad slots (Wes, the partner): the walk -> idle blend at full idle weight, so the game
  replaces clip 0 before a frame is drawn. The port's native 32 only set "locked"; now it also stands Wes / the shown
  partner on idle (not while a scripted move owns them). Real app (r22 ckpt d22c_s02, Wes WALKED into the box):
  ScenePose + LockIdle8 OFF = 97 sampled T-pose frames (models8 m8before_*), LockIdle8 ON alone = 0 (m8after_*),
  same frame as Dolphin's (tv1 cmp_truck_dolphin_vs_port.png). ScenePose stays as the FALLBACK only.
  Scene audit, all 179 scene functions (r45 h45f_s06, ScenePose OFF to see the code rule alone): 286 clips, 0 Wes /
  character T-poses left except Wobbuffet M3_houseB_1F fn 8 clip 5 (played after 32: the game shows it too; ScenePose
  holds it) and treasure boxes t_box_00 (their bind pose IS the closed box - correct).
* Rui's lift route (models/RuiRoute8): 0x801C9910's tests are 3D segments between the two bodies' middles (+8.5 on
  both ends, radius 2.0), not a line on Rui's own floor; his straight lift walks now keep to the floor under him.
  Tower 2F replayed (models8 run_lift8a): Rui is still left (no route) when Wes RUNS up the ring stairs - Rui lags
  (the follower's stick is capped at 1.0 = walk speed in 0x8012D7F0 / 0x8012CA84) and steers at the newest trail
  point into the stair balustrade, ~28 units off; the remaining fix is the follow itself (Partner44, STORY's code).
* Battle skies checked in real battles (models8 m8_sky_*): Agate M3_out_bf (sky meshes, blue), D1_out_bf, D2_out_bf,
  D2_valley_1_bf, Mt. Battle D2_crater_colo_bf, Battle Mode stages M1_water_colo (starry dome), M2_earth_colo
  (covered dome, the sky set shows through its gaps), M4_cylinder_colo, M4_bottom_colo, D4_casino_colo_bf and the
  interiors S2_building_1F_2_bf (Snagem building) / M4_out_bf (The Under) - nothing missing; no change made. No
  M5-style Gateon stage exists among the 29 *_bf files (its battles use these); T1_ancient_colo / D2_crater_colo /
  D4_casino_colo have no disc battle (Battle Mode picks them elsewhere: not run).
* Not done (round 9): the partner follow on stairs / rings (with STORY), NPC idle / look / talk clips, the 17
  rooms' billboard joints, Skin43 sheets, Dolphin compares of D2_out_bf's grey sky, the hunters left standing when
  the truck drives off in the Stand scene (riders of row 2 not attached - STORY's field code).

## Models audit round 9 (side track)

* Done (runtime only, NO import change, no cache bump): USER BUG "the Outskirt Stand thugs are left standing when
  their truck drives off" - FROM CODE: native 70 (0x801845E4) attaches a character to another model's joint
  (0x800E4AC0 mode 7), 59 / 60 then place it locally, 168 ends it; the port had no native 70. models/Ride9 handles
  70 / 168 and 59 / 60 on riders (FieldCutscene's table wrapped like LockIdle8; installed from models/PropAnim, one
  "-- models"-style line there; no field file touched). Real app r22 d22c_s02: before m9before_0630 (thugs standing
  at (-12, 16) / (15, 14)), after m9after_0570 / m9after_0630 (seated in the truck, leaving with it). FORMATS "Native
  70 / 168" (+ the native table base corrected to 0x802E1CE8 + 12 n).
* Rui's follow: proposal note in FORMATS for STORY's Partner44 (stick capped at 1.0 = walk, so lag on stairs is the
  game's; steer at the newest CLEAR trail point). Not implemented (lives in Partner44).
* Not done (round 10): NPC idle / look / talk clips, the 17 rooms' billboard joints, Skin43 sheets, D2_out_bf grey
  sky vs Dolphin, a Gateon battle stage check, set-object carriers for native 70 (garage / subway lifts: Wes on a
  set's joint 12).

## Models audit round 10 (side track)

* Done (IMPORT CHANGE - needs a cacheVersion bump; STORY owns it): USER BUG "ONIX's textures are broken" - ROOT
  CAUSE from code: round 5 made every TEX_BUMP TObj "never the colour map"; 17 of Onix's 20 MObjs have ONE TObj,
  a bump TObj with COLORMAP BLEND at blending 1.0, so they drew untextured. The game (0x801A7128 MObj make-TExp ->
  0x801BC8BC TObj make-TExp, 0x801BC33C resources) runs bump TObjs through their colour op like any other TObj;
  Sharpedo's bump TObjs are only invisible because they BLEND at 0. models/BumpTObj10 holds the code's rule; the r5
  lines in HsdScene meshFor, TevImport.layers and MatAnimImport layerOf call it. FORMATS "TEX_BUMP TObjs are colour
  layers (models round 10)".
* Sweep (same fault): census over all 1,805 DATs - base map changes on 27 MObjs in 6 models (Onix 17, Registeel 3,
  egg 3, Seedot 2, Torkoal 1 - its shell drew see-through - Huntail 1); 0 MObjs left with TObjs but nothing drawn.
  Contact sheets of all 453 POKeMON models (386 species + forms + pkx_rare_*) through the battle draw path:
  scratch colosseum/models10/shots_app/m10_all_01..12.png; flagged by the white/black share only Houndour /
  Houndoom (black bodies - correct).
* Proof (own appdata, piece re-import under IMPORT_LOCK): battle m5_m10before_pkx_iwark / m5_m10after_pkx_iwark,
  Torkoal m5_m10before/after_pkx_cotoise, Strategy Memo View m10_memo_onix_view_BEFORE / m10_memo_onix_view.
  Test colosseum_models10 25.
* Not done: the emboss relief of bump TObjs (coord + 1 GX_TG_BUMP stage); 7 MObjs whose base TObj has no lightmap /
  colour op NONE (Banette, thief_m_a2, title logos) - 0x801A7128 never builds a colour stage for a lightmap-0
  TObj, check the TObj load's lightmap default before changing; Regirock draws pale (its colour texture is pale
  grey - data, maybe the emboss); NPC idle / look / talk clips, the 17 rooms' billboard joints, Skin43 sheets
  (round-9 leftovers).
* Round 10b (user follow-up "part of Onix is darker than one of his boulders"): ROOT CAUSE = the bump parts' vertices
  carry GX_VA_NBT (25) normals, which HsdScene decodePObj never read -> default (0, 1, 0) normal, flat dark lighting.
  153 PObjs in 24 POKeMON (Onix, Sharpedo, Groudon, Regirock, Kyogre, Rayquaza, Shelgon, Lunatone, Registeel, Corphish,
  Claydol, Deoxys, Metagross, Solrock, Shedinja, Torkoal, Seedot, Huntail, Camerupt, egg + shiny Groudon / Kyogre /
  Rayquaza / Deoxys). Two "-- models r10b" lines in HsdScene; import change (needs a cacheVersion bump). FORMATS
  "GX_VA_NBT vertex normals". Shots: memo View m10b_memo_onix_view_BEFORE / _AFTER, battle m10_nbtafter_pkx_iwark,
  sheets m10_nbtbefore_01 / m10_nbtafter_01 (all 24). Test models10 27.

## Models audit round 11 (side track)

* USER BUG "the POKeMON item boxes with rusty bolts aren't opening before giving the items": the boxes are the
  COLOSSEUM+ Outskirt Stand track-bolt crates (+ props using the disc box t_box_00 next to + triggers; text "a crate of
  rusty parts... TRACK BOLT"): the trigger's script gave the bolt with the crate shut (static bind pose) - reproduced
  (models11/plus run_plus3: message at once, crate shut, still shut after a reload). FIX (models/BoxOpen11, hooked
  from outside the + files: PlusField.update / inject wrappers + the session runner's start): the trigger's script
  runs only after the crate played the game's open sequence (clip 1 at 0.5 a tick + sound 0x3C2, Wes faces it and
  is held), the crate then holds open while the script flag ("ns.name") or the key "ns._box_<trigger>" is set
  (reloads, saves). Played: bolt crates 3 and 1 (opening 11-12 frames, then the line; re-inject and room reload
  open), the Rail Yard tool chest (gym2_yard, log only).
* Disc boxes (field/Box25, round 25) already opened before the give, but at 1 a tick and handed over 1 frame early:
  now 0.5 a tick to the clip's end (0x8018B76C / 0x8018B07C, FORMATS). Checked in the real app (SPEED 1): chests in
  Phenac M1_out, Pyrite M2_building_1F, Agate M3_out, The Under M4_out + M4_houseA_1F, Snagem S2_building_3F_2, Lab
  D1_labo_B3, Outskirt garage D1_garage_1F, D1_out, Mt. Battle D2_crater_colo: all open (lid -1.79 at frame 3), the
  line comes at the clip's end, held open after a reload; e-files (bbook, Pyrite / Agate shrine / cave) and sparkles
  (garage B2) vanish and give at once as the code does; Realgam has no box rows.
* Sweep (same cause "action before the next step"): natives 115 / 116 / 117 (set clips / wait) were stubs in walkable
  rooms (only the train event rooms had them): every script-played room set stood still and 117 returned at once.
  models/SetClip11 (hooked in models/PropAnim's natives wrapper): Pyrite windmill machine, Realgam dome 9 disk slots
  (fn 8: the slot opens 32 ticks before the flags), the mayor's house set (fn 10, 78 ticks), the garage gate, M2_out,
  S2_out_3. PCs / vending machines / switches / lockers: no clip-then-wait code in start.dol besides 0x8018B07C's two
  callers (box, native 117).
* USER BUG "FORRETRESS's model looks glitched": two red rims drawn as long struts. ROOT CAUSE from code: the envelope
  setup 0x801AAEA8 uses the first joint ALONE when its weight is >= 1.0; Forretress's rims carry [joint 10: 1.0,
  joint 12: 1.0] and the port summed them (x2). Two "-- models r11" lines in HsdScene (IMPORT CHANGE - needs a
  cacheVersion bump); census of all 1,627 skinned DATs: Forretress, Rapidash, Porygon only (6 envelopes). Own appdata
  patched under IMPORT_LOCK (pkx_foretos / gallop / porygon). Shots: models11/shots_app m10_m11fore_01 (before),
  m10_m11foreAfter_01, m11_memo_forretress_view_after.
* Not read / left: FieldCutscene's one-shot clips (native 51) still step at 1 a tick (the game: 0.5) and end at len - 1
  - STORY's code, every scene's timing would change; NPC idle / look / talk clips, the 17 rooms' billboard joints,
  Skin43 sheets, Regirock's emboss relief. Test colosseum_models11 40.

## Models audit round 12 (side track)

* USER BUG "many PALM TREES are missing in Phenac City (Colosseum and Colosseum+)": ROOT CAUSE from code - JOBJ_INSTANCE
  joints (flag 0x1000). The game's model display 0x800E9E90 draws an instance joint's child once more under
  jobj.mtx * inverse(child.mtx) (FORMATS "JOBJ_INSTANCE joints"); HsdScene skipped them ("drawn where they really
  live"), so only the palm's original was drawn: Phenac M1_out holds 1 palm + 7 instances (and 1 + 7 planter bases),
  the battle stage M1_out_bf 1 + 9. Same fault everywhere: 63 room DATs, ~1,000 missing copies (Realgam D4_out /
  D4_out_2 desert road tiles drawn black before, Realgam tower stands / rails, labs, garage, The Under M4_out, subway,
  houses, shops). FIX: models/Instance12 + 5 "-- models r12" lines in HsdScene (static decodes only). IMPORT CHANGE:
  needs a cacheVersion bump (own appdata patched under IMPORT_LOCK: 63 rooms re-imported, scratch models12/out/reimp12).
* Colosseum+ uses the same room files: the fix shows there after the bump. The + asset pieces cut by box (phenac.palm
  box around the original at (53, 280)) are unchanged; boxes that now also enclose an instance copy cut it too.
* Not covered: two small skinned prop sets with instances (D4_out_2 set 6, M4_enter_1F set 2), M4_bottom_colo's 2
  moving instances. Test colosseum_models12.


## Move FX round 9 notes (for STORY r52 - flow / timing of the send-out)

* MOVE FX r9 changed only the send-out's pictures and waits (fx/SnagFx1 + fx/SendOut9): one THROW per trainer, each
  stage waited to its end marker, the POKeMON of a side in turn, HP box at OPEN, cry at OUT. A single player's send-out
  is now ~3.5 s (was 7.2 s); a double side ~6.9 s (each POKeMON's OPEN + OUT in turn, as 0x8020CE38 does).
* Flow left to STORY (from code / Dolphin, not changed): (1) the "Go! X!" line goes up WHILE the THROW plays
  (0x8020CFE0 between 0x801FBC20 phases 1 and 2); the port shows it after the send-out as its own msg event (30329 /
  30330 / 30324 after appear:1 / appear:2). (2) Dolphin's BATTLE NOW sends the foe's side out first ("ATHLETE NOMOL
  sent out SHUCKLE!" before "Go! LUDICOLO!"); the port's Intro38 sends the player's first.
* Battle Mode (FRONT's BattleMode5) and the 3D link battle (ONLINE's ColoOnline) now play the battle row's transition
  through fx/Trans9 (one "-- fx r9" line each).

## Models audit round 13 (side track)

* Round 12 leftovers - SKINNED instance sets: JOBJ_INSTANCE copies now also in skinned decodes (models/Instance12
  r13 + 5 "-- models r13" lines in HsdScene.fromJObj, 1 new): the copy goes out in bind space, re-bound to its outermost
  instance joint; a copy draws what its instance joint draws (BigSetImport's jointDraw). D4_out_2 set 6 (Realgam
  jewel lamps: the left lamp of each pair had no crystal), M4_enter_1F set 2 (the lift's corner brackets),
  M4_bottom_colo (the Under colosseum's ceiling panel: 1 -> 3 turning copies in battle). Sweep of every fsys entry
  on the disc: instance joints only in the 64 room DATs, nothing else uncovered. IMPORT CHANGE (3 room records):
  needs a cacheVersion bump (own appdata patched under IMPORT_LOCK, scratch models13/out/reimp13.txt).
* NPC clips from code: the character-table motion kinds (FORMATS "motion kinds"): idle / walk / run from the
  measured speed (already ported: Path44), look-round and talk turns keep the idle clip (no look / talk clip in the
  code; scripted turn 540 deg/s matches), seated clips are kept through turns. NEW: native 178 (Cipher peons drop
  40 units into place: fall clip slot 7, landing slot 8, sound 0x49E) - models/Drop13 + one "-- models r13" line in
  FieldScripts. Native 231 (idle hold flag) not ported (no visible change).
* Skin43: 92 POKeMON .cenv models (no trainers have one) - off / on sheets at the worst pose of 5 battle motions:
  no broken rig; only 7 models ever get a non-identity correction, only Azurill visibly. Regirock's emboss relief:
  not drawn - needs per-vertex tangent / binormal in .cmdl + a TEV bump stage (GRAPHICS; FORMATS has the recipe).
* ROAD r4: FORMATS "Drawing instanced sets cheaply" (import-time bake into the material's mesh: no extra draw calls).
* Test colosseum_models13 (27 checks); colosseum_models12 keeps round 12's rule under Instance12.SKINNED = false.

## Models audit round 14 (side track)

* USER BUGS (vanilla + COLOSSEUM+): palm trees - seen from above, Wes / NPCs drawn ON the fronds; seen from below
  the fronds were gone. The Outskirt Stand woman (obasan_b1, S1_shop_1F; the same file in 6 rooms) had a
  see-through dress / hair. ONE ROOT CAUSE: CmdlMesh never wrote depth for translucent parts, but the game's PE
  setup 0x801B29E4 writes z for XLU materials unless NO_ZUPDATE (no PEDesc: alpha > 0) or per the PEDesc's own
  z-update flag + alpha compare (FORMATS "The z mode and alpha test per material"). The fronds (XLU, cull none)
  were overdrawn by characters drawn after the room and by the sky; hair / double-sided skirts drew their far
  side over the near side. FIX: models/ZMode14 + "-- models r14" lines in HsdScene (key + encode), CmdlFormat
  (flags bits 14+), CmdlMesh (apply + depth mode / alpha cut per part), TexAlpha (keeps the part's cut). Every
  cut-out material class is covered (1,981 no-PEDesc XLU, 338 PEDesc hair / skirt / fur, 72 PEDesc blends).
* IMPORT CHANGE: needs a cacheVersion bump (STORY owns it). Caches without the record use the rule (same depth
  writes, approximate alpha cut: 0.5 for PEDesc parts, so the 92 "> 252" ones are softer until the bump).
  Own appdata patched under IMPORT_LOCK (4 models: M1_out, M1_out_bf, S1_shop_1F, obasan_b1; scratch
  models14/out/reimp14.txt). COLOSSEUM+ "phenac.palm" pieces copy the material records (checked: recorded z mode,
  depth written).
* Also: GX CMPR's transparent texel keeps the average colour (TexCodec / TexFast), not black - less dark fringe on
  every cut-out edge. Not done: the game's opaque-then-translucent pass order across objects; Dolphin side by side
  (no savestates on D:). Test colosseum_models14.

## Move FX round 10 notes (for STORY / FRONT)

* `battle/fx/Side10` mirrors the player's battler-placed / procedural shots like the foe's (one flag per battle, from
  0x8020D1FC); Side10.OFF = true gives round 36's side rule. If a Colosseum mode turns out to have flag 0 (mode
  table rows 0 / 1 / 3), Side10.FLAG = false for it.
* 0x801C3430 places with the SAME row flag for both sides (x = +-40 s by the flag, z = -30 s x the slot sign): the
  round-4 Layout4 proposal reads the flag as "the foe" - re-check before switching Layout4 on.
* Drain10 plays the drain stream at the drained line when the user's HP did not rise (full HP).

## Move FX round 11 notes (for STORY / FRONT / the coordinator)

* **Cache bump needed**: `battle/fx/Side11Import` (FieldImport "-- fx r11" line) writes `colosseum_side11.lua` (each
  battle's mode row). Without it (cache 70) battle/fx/Side11 keeps round 10's flag 1 - the same result for every story
  / colosseum / Battle Mode battle on the USA disc, so the bump can ride with STORY's next one.
* **WES's distance (BattleApp layout, STORY's)**: the game puts a single POKeMON's trainer 25 s behind it along the
  battle axis and 8 s to the side (0x801C3430, ~26 units); the port's `BA.TRAINER_Z = 78` with `MON_X / MON_Z = 22 /
  36` puts him ~47 units away (24 behind, 40 to the side), so the send-out OUT shot (now framed like Dolphin's,
  battle/fx/Box11) shows LUDICOLO without WES, where Dolphin has him just behind-LEFT. Proposal: place each side's
  trainer at its POKeMON's position + 25 x the outward unit (centre -> POKeMON) + 8 x the side unit (left of the
  POKeMON seen from the front), or move TRAINER_Z / the trainers' x toward that; doubles keep the trainer between
  the two. Not changed here (BattleApp / Battle19 / online battles place trainers - FORMATS "The battle layout").
* `battle/fx/Box11` frames the send-out OUT shots (Cam36Battle.start with a "*ball_out" sequence) with the model's
  real skinned box; every other procedural shot keeps Shot6's (twice the model) - both from Dolphin measurements.
* `battle/fx/Trail11` raises Ps35.MAX_PARTICLES to 1000 when the graphics' particle density is 1 (GIGA DRAIN's beam
  keeps ~790 particles); LOW / phones keep 600.
