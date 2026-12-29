# Zallax's Emerald 3DS Voxels (ported by Ceedrack)

The voxel overworld of [Emerald 3DS](https://github.com/ZallaxDev/emerald-3ds)
(Emerald 3DS by Zallax and contributors, used with the developer's personal
permission; licences: `LICENSE-PORT.md` (CC BY-NC-SA 4.0, Emerald 3DS 0.5 and
later), `LICENSE-EMERALD3DS.md` (MIT, the 0.4.x-era code) and
`NOTICE-VOXEL.md`) running on this engine, for Pokémon Emerald only.
<!-- e3ds3 -->
Not for sale: as CC BY-NC-SA asks, this mod is free, credits Emerald 3DS
(<https://github.com/ZallaxDev/emerald-3ds>) and says what was changed (a Lua
port of its generators and renderer for this engine; see below).

What you get is Emerald 3DS's own modelling of Hoenn:

- **Buildings modelled from their own drawing.** Every house, Center, Mart,
  gym, truck, fence and rock in the sea is a mesh that reproduces the art
  pixel for pixel in the GBA's projection. Interiors that Emerald 3DS has
  modelled come along too.
- **Terrain relief.** Mountains, cliffs and ledges are lattices read off the
  drawing, with the rock outlines cut against the sea and the grass behind
  them.
- **Pixel-voxel signposts and lamps**, 2 px thick.
- **Its trees**: original art by the Emerald 3DS author, on fixed planes
  tilted 50°.
- **Its camera and light**: the five 3D ANGLE rungs (34–46°, default 40),
  a 35° lens, a baked north-west sun with cast shadows, characters' own
  shadows, distance haze and the player's silhouette through walls. The
  engine's zoom (mouse wheel, `=` / `-`, the ZOOM row) moves the camera in
  and out.
- **Its 3D battles**: the battle screen stays the game's, and behind it the
  world is drawn from a low battle camera on a stage searched near the
  player (the grass the wild Pokémon came out of, the water you were
  surfing on), gliding in from the field camera.
- **Maps that meet**: each neighbouring map is raised or lowered so its
  ground meets the map you are on along the seam (Route 119 and Fortree,
  Route 111 and Mauville).
- **Indoor furniture**: PCs and televisions stand up as sets, as on the
  3DS, in rooms Emerald 3DS has not modelled yet.

Which maps are modelled, and how completely, is Emerald 3DS's own progress:
see its `docs/VOXEL_STATUS.md`. Anything it has not modelled yet is drawn
flat, as on the 3DS.

## Building the models in the game

The models are made of the cartridge's art, so they are not shipped. The
game builds them from your own ROM, on your device, the first time you
switch **E3DS 3D** on (OPTIONS, or press **0**):

1. **Give the mod your Emerald ROM once.** The mod's **EMERALD ROM** row
   (the launcher's MODS panel, or Mods in the game's menu) takes the same
   Pokémon Emerald (USA, Europe) ROM you imported the game from: a file
   dialog on desktop, the file picker on Android and iOS, or copy it into
   the save folder's `imports/` (consoles). It is checked by MD5 and kept as
   `e3ds_voxel/emerald.gba` in the save folder. A ROM already sitting in
   `imports/` or the save folder is picked up without asking.
2. **Switch E3DS 3D on.** A small box in the corner reads *Building Emerald
   3DS voxels… 42%* and the row reads *E3DS 3D (BUILDING)*; the game stays
   playable, drawn flat. When it finishes the voxels switch on by themselves.
   It takes a few minutes on a desktop (longer on a phone).
3. Emerald 3DS's own tree art and two generator files (about 4 MB, at the
   pinned commit) ship with the mod in `bundled/<commit>/`, shared with
   Zallax's permission under his licence, so the build needs no network. They
   are copied into `e3ds_voxel/cache/` when a build starts; only a mod
   missing them falls back to fetching them from his GitHub repository.
   <!-- e3dsint1 --> <!-- coordfix e3dsbundle -->

The results land in the save folder's `e3ds_voxel/` with a stamp naming the
bake's version, the ROM's SHA-1 and the pinned commits; a newer mod whose
bake differs builds again on its own. **3DS VOXELS** in the mod's options
builds (or rebuilds) on demand and shows how far it is. A failure (no
network, a ROM that does not match) is said on screen and on that row.

The in-game build is the generators ported to Lua (`lib/bake/`, see
`lib/bake/ARCHITECTURE.md`); its output is byte-identical to the Python
bake below.

## Baking the models with Python (developers)

`generated/`, when it holds a complete bake, wins over `e3ds_voxel/` and is
never rebuilt in game. The models can be generated there from your own ROM
by Emerald 3DS's builder, unchanged:

```
python bake/bake.py "Pokemon - Emerald Version (USA, Europe).gba"
```

This needs Python 3.11+ and Pillow (`pip install pillow`). On the first run
it downloads the Emerald 3DS v0.4.0 web payload (about 12 MB) into
`generated/.payload/`. The bake takes about 15 minutes; the terrain relief is
the slow step. Every output is checked against the checksums that release
was built with, and the files land in `generated/`:

| File | What it holds |
|---|---|
| `buildings.bin` | the models, their texture pages, placements and bridge decks |
| `relief.bin` | the per-cell height lattices and the cut tiles |
| `regions.bin` | one role per cell (signposts, cliffs behind trees) |
| `signposts.bin` | the sign and lamp masks |
| `layouts.lua` | the layout table (which tilesets each layout uses) |
| `trees/` | Emerald 3DS's tree art, downloaded from its repository |

### Newer models than the release

Emerald 3DS's `dev` branch models far more than its v0.4.0 release (on
2026-10-24: about 125 more interiors, the Battle Frontier, the Elite Four's
rooms, Lavaridge's mountains on terraces). To bake those, point the tool at
a checkout of the repository; the release's builder still turns the ROM into
the generators' input, then the checkout's own generators run on it:

```
git clone -b dev https://github.com/ZallaxDev/emerald-3ds
python bake/bake.py "Pokemon - Emerald Version (USA, Europe).gba" --generators emerald-3ds
```

That takes about 25 minutes. There are no release checksums for these
outputs, so they are not checked.

These files are made of the cartridge's art and must never be shared.
`generated/` is git-ignored, and `scripts/pack_love.sh` deletes every mod
folder named `generated` (and `tools`) from the builds it makes, so a game
built from this working folder carries none of it either. The game also
looks in `e3ds_voxel/` inside the save folder (where the in-game build
writes). Restart the game after baking with Python.

## Using it

Turn **E3DS 3D** on in OPTIONS, or press **0** to step through
OFF / 34 / 37 / 40 / 43 / 46. When DRAMATIC_SHAPE's VOXEL mode is on as
well, this one draws.

<!-- e3ds5 -->
**EVER GRANDE** (the mod's options, beside 3DS VOXELS): **RETAIL** (the
default) builds Ever Grande as the game you play has it. **EMERALD 3DS**
builds it with Zallax's added content for the voxel look: his enlarged Ever
Grande tileset and its palettes 07 and 12 (Celebi's shrine), and the tiles
his patches append to Meteor Falls and the Abandoned Ship. Switching
rebuilds the voxels in the background (the old ones keep drawing until the
new ones are ready; the corner box says why it is building). Choosing RETAIL
again makes the folder match its old stamp, so nothing is rebuilt for anyone
who never switches.

<!-- e3ds10 -->
**DAY/NIGHT** (the mod's options): **OFF** (the default, as Emerald 3DS's
own DAY/NIGHT option) keeps the 3D outdoors always day. **CLOCK** lights it
by the time of day with Emerald 3DS's palette of the hours
(`3ds_daynight.c`: warm mornings and sunsets, blue moonlit nights, the haze
coloured with them), and from the golden hour to the morning sun lights the
buildings' window glass, the lamps' lanterns and the pools of light the lamps
and lit windows (`windowlights.bin`) throw on the ground, as its renderer
does. The time is the wall clock's (the one set in your bedroom), else this
device's. It costs no rebuild and next to nothing on a phone (lib/Night.lua).

A script that changes the map while you stand on it (`setmetatile`: Fortree's
bridges, gates, switches) now rebuilds only the cells it touched, and the
models that stand only while a cell holds a given metatile appear or vanish
with it (Emerald 3DS's PlacementLive).

His new maps (Victory Road's hidden passage and chamber, Meteor Falls'
Jirachi chamber, the Abandoned Ship's three new rooms) are not built with
either choice: the retail game this launcher plays has no way into them.

<!-- e3ds17 -->
### The other options

All are in the mod's options and follow Emerald 3DS's own settings of the
same name; none of them rebuilds the bake.

- **FACE LEAN** (OFF / 50% / **75%** / 100%; `voxel_face_lean`): how far
  the cliffs' south faces slope back, so mountains, stairs and ledges read
  as slopes. Stairs are drawn as treads and risers, ledges keep their drawn
  shape (with the strips that close them to the ground beside), and a
  tree, sign or walker moves north with the ground under it rather than
  leaning. OFF stands the faces straight up as the GBA picture does.
  Changing it rebuilds the maps on screen (lib/Builder.lua).
- **SHADOW QUALITY** (LOW / HIGH; `voxel_shadows`): LOW bakes simple sun
  shadows into the scenery. HIGH draws a shadow map each time the view
  moves on: shadows with the exact outline of the houses, cliffs and the
  trees' crowns, and the sun weaker at dawn and dusk. A computer starts on
  HIGH, a phone on LOW (as Emerald 3DS starts LOW on an Old 3DS)
  (lib/Shadow.lua).
- **DAY/NIGHT** (**OFF** / CLOCK): above.
- **NIGHT VEIL** (OFF / **ON**; `voxel_night_veil`, `voxel_fireflies`):
  with DAY/NIGHT on CLOCK, the dark gathers at the screen's edges and in
  the distance at night, and fireflies glow on clear nights
  (lib/NightFx.lua).
- **WATER GLITTER** (OFF / **ON**; `voxel_glitter`): the sun's sparkling
  path on seas, lakes and rivers, running towards the sun; with DAY/NIGHT
  on CLOCK it follows the sun through the day and a faint cool one lies
  under the moon. None in rain, fog, sand, ash or snow. Walkers standing
  over water or ice are mirrored in it (always on, as in Emerald 3DS)
  (lib/WaterFx.lua). <!-- e3ds19 -->
- **CAVE VEIL** (OFF / **ON**; `voxel_cave_veil`): caves take their own
  cool light (and keep the hour's tint out); round you the picture dims
  gently to slate towards the edges and a faint warm light breathes.
  Caves that need FLASH keep only a little of the cave light and their own
  dark circle instead of the veil (lib/Cave.lua). <!-- e3ds19 -->
- **3D BLUR** (OFF / 10% .. **100%**; `voxel_blur`): the miniature's
  tilt-shift -- the distance at the top of the screen and the nearest
  ground at the bottom softly blurred, the band round you sharp. The
  brightest parts of the picture (sunlit sand, white walls, water catching
  the light) always glow softly, more in fog and snow, as in Emerald 3DS
  (lib/Diorama.lua). <!-- e3ds20 -->
- **SPEED EFFECTS** (OFF / **ON**; `battle_speed_fx`): the zoom blur and
  speed lines as the camera flies into a 3D battle. Either way the entrance
  frames itself with cinema bars and a dark vignette and lands with a white
  flash and a burst of glow; the battlers stand on soft contact shadows, a
  move that shakes the battle ground shakes the world, and 3D BLUR and the
  glow apply in battle too (lib/BattleFx.lua). <!-- e3ds21 -->
- Switching E3DS 3D off or on swoops between the two: the camera tilts up
  to the 2D field's framing as the 2D picture fades in, or the world rises
  out of the map and the camera settles back (lib/Swoop.lua). <!-- e3ds20 -->
- Outdoors the sunlight comes through in soft drifting patches of light and
  shade, as under broken cloud or leaves, faint warm rays fall from the
  sun's corner of the screen (with DAY/NIGHT on CLOCK they follow the sun,
  and at night the moon sends a faint blue glow), and specks of dust glint
  in the sunlit air; in caves a little still dust hangs round you (with
  CAVE VEIL on). None in rain or sandstorms; always on, as in Emerald 3DS
  (lib/LightFx.lua). <!-- e3ds22 -->
- Neighbouring maps seen across a connection are drawn as their own script
  would leave them, as in Emerald 3DS: no Mirage Tower over the desert seen
  from Mauville or Route 112 on the days it is gone, Mirage Island out in
  Route 130's sea on the days it is there, Sky Pillar off Route 131
  (lib/Swaps.lua). People stay in front of the furniture they stand at (the
  nurse behind her counter, someone seated at a table, you at the PC), and
  whoever walks through a door fades into the dark of the doorway
  (lib/CardPush.lua). <!-- e3ds24 -->
- **ENHANCED FLYING** (OFF / CLOUDS / **FULL**; `fly_enhanced`): CLOUDS
  plays Fly in 3D, the camera climbing over the world towards where you go,
  through the cloud and down over the landing. FULL adds the open sky
  scene above the clouds -- you ride your Pokemon past the region's wild
  flyers -- and the landing then shows the region's weather for a few
  seconds (Fortree's storm, Lavaridge's ash) where the map has none of its
  own. Its actors are HeartGold / SoulSilver follower sprites, read only
  from your own HeartGold or SoulSilver import in this launcher; without
  one FULL plays as CLOUDS. Nothing of them ships with the mod
  (lib/Fly.lua, lib/FlySky.lua).

## Not ported yet

<!-- e3ds17: night lighting and lit windows are ported (DAY/NIGHT) -->
The sun moving across the sky with the hours (Emerald 3DS's SunPath: the
port keeps its fixed sun), the border belt's steps, the clouds of SUNNY_CLOUDS lying on the water (the GBA's cloud sprites are not imported) <!-- e3ds19: water reflections ported --> <!-- e3ds20: the tilt-shift blur ported -->,
the diagonal clipping of cut tiles, cards pushed in front of furniture, and
in battles the intro's cinema bars and the battlers' contact shadows.

## Which Emerald 3DS this follows
<!-- e3ds3 (replaces e3ds2's "and why not newer") -->

Zallax gave this project his personal permission to use the voxels, and the
mod ships with Emerald 3DS's current licence: `LICENSE-PORT.md` (CC BY-NC-SA
4.0, verbatim from `dev` 3410f93) beside the MIT copy of the 0.4.x-era
licence (`LICENSE-EMERALD3DS.md`) and the pokeemerald-multiplatform notice
(`NOTICE-VOXEL.md`, MIT either way).

<!-- e3dsint1 -->
The in-game bake follows Emerald 3DS `dev` **3410f93** (2026-12-19). Every
generator (`gen_voxel_regions`, `gen_voxel_sign_masks`,
`gen_voxel_buildings`, `gen_voxel_relief` with `voxel_terraces`) and its
helpers were ported module by module and checked byte for byte against
Emerald 3DS's own Python on the same ROM, for both EVER GRANDE choices, and
the whole bake once more end to end. The bake runs in 3410f93's order (the
buildings before the relief, which reads them), writes 3410f93's fifth file
`windowlights.bin`, and downloads 3410f93's `relief_fixes.json`; the bake
version moved with it, so a voxel folder made by an older mod is built
again on its own. The tree art follows 3410f93 too (35 pictures: Fortree's
shrub and long grass, Mossdeep's and Birth Island's large round trees,
Fallarbor's and Jagged Pass's ashen trees, the trunks on each town's own
ground); a folder an older mod made fetches only the new pictures, no
re-bake. A script's screen shake moves the 3D camera as upstream does, and
the walkers' shadows fade in the scenery's shade. Shadow maps and Fly come
after. <!-- e3ds12 -->

The developer bake above (`--generators` on a `dev` checkout) runs whatever
that checkout holds, on your own machine.

<!-- e3ds5 -->
Emerald 3DS adds content as decomp patches (`patches/pokeemerald` 0097,
0098, 0099), and its release recipe carries what they add to the voxel
inputs: a tileset a patch extends is the original from your ROM plus the
appended tail, a palette in a slot the original leaves empty is carried
whole. The mod carries exactly that, converted once from the public patches
(no release download) into `lib/bake/recipes/added.vtree`: only Zallax's
added bytes, every original byte referenced from your ROM and checked
before anything is appended (`lib/bake/added.lua`). It is used only with
EVER GRANDE: EMERALD 3DS. Mauville Gym's electric-gate frames, which the
newer generators read and the shipped recipes lack, are found in your ROM
at bake time.

## Maps Emerald 3DS has not modelled

**Switched off.** Every map is drawn with Emerald 3DS's own data only; the
maps it has not modelled stay flat, as on the 3DS. The modelling described
below is still in `lib/Generic.lua` and comes back with
`Generic.ENABLED = true` at the top of that file.

Where Emerald 3DS has neither relief nor a single model for a map (about 175
of them: Meteor Falls, Granite Cave, Mt. Pyre, the hideouts, the sea floor
under every dive spot, Navel Rock, the secret bases...) and for Fortree's
tree houses, this mod stands the map up itself (`lib/Generic.lua`). It is
this mod's own modelling, not Emerald 3DS's, and is replaced by Emerald
3DS's wherever a later bake has it:

- Emerald 3DS's own reading of every cell (`regions.bin`) says which cells
  are rock faces and which are rock tops. Everything is built on Emerald
  3DS's 45-degree rule, so it lines up exactly with the GBA picture: a point
  lifted h is drawn h further south. A run of face cells above open ground
  drops a level a row, which on that rule stands vertical where the GBA draws
  the face; the rock behind stands on top. Every other wall drops straight
  down in the drawn picture, and the floor the rock moved off is laid under
  it, so nothing shows as a slant.
- Fortree's plank decks and walkways are thin planks at one height (the
  tallest ladder's), raised and moved south like everything else, so they
  sit where the GBA draws them. Each ladder drops a level a row and so
  stands vertical, exactly where it is drawn, and whoever climbs it is on it.
  Square posts stand under each deck's front edge, down to the ground drawn
  below it, and each hut stands on its deck.
- Raised floors: a band of face cells with floor both north and south of it
  lifts the northern floor that many levels, and where the band is walkable
  instead it is a staircase, drawn as a ramp between the two floors. Each
  floor's level is found by following those steps from the largest floor.
- Caves where Emerald 3DS has placed a few models but not stood the rock up
  (Meteor Falls 1F) get their rock stood up around its models.
- Surfable water always lies at the bottom, while puddles and shallow streams
  are the floor they lie on, and a one-way ledge is a lip on its floor, not a
  level (as Emerald 3DS's own relief has them); rock no face rises from
  stands, a mass at a time, at the height most of the rock round it does; a column of cliff with no cliff beside it
  is a plateau's side wall, not a step; one band is at most 3 levels and no
  floor stands more than 8 up. Walls are the map's own cliff face, a tile a
  level.
- The cartridge's own elevation of each cell keeps floors at different
  elevations apart even where they touch, so the floor on top of a cliff and
  the one below it get different levels (Victory Road), and where a bridge
  crosses over a path (elevation 15) it is thin planks with the path's floor
  under it. Plank bridges are found by their shape too: a raised walkable
  cell lower on both sides across it.
- The Battle Pyramid's floor is put together while the game runs; each
  quarter is matched against the 16 squares it is built from, and its walls
  stand a level high where they are drawn.
- Sootopolis: Emerald 3DS's relief for it reaches one level at most (its
  crater is not on terraces yet), so the town is stood up here instead,
  keeping Emerald 3DS's buildings.

## Files

| File | Role |
|---|---|
| `main.lua` | registers the `e3ds_voxel` render pipeline |
| `lib/Data.lua` | parses the four baked files |
| `lib/Atlas.lua` | the metatile atlas per tileset pair, including ground variants, cut tiles and animated tiles |
| `lib/Builder.lua` | one map's geometry: ground pass, relief, cliffs, signs, trees, buildings, the border belt, and the baked sun |
| `lib/Render.lua` | the camera, the shader, the seams between maps and the frame |
| `lib/Generic.lua` | this mod's own modelling of the maps Emerald 3DS has not done |
| `lib/Battle.lua` | the 3D battle: stage search, battle camera and glide |
| `lib/Trees.lua` | the tree sheet (Emerald 3DS's tree art, fetched by the bake into `generated/trees/` or `e3ds_voxel/trees/`) |
| `lib/TreeArt.lua` | which cells are trees and how each stands (3410f93's voxel_tree.c) <!-- e3ds12 --> |
| `lib/BakeJob.lua` | the in-game build: finding the ROM, the stamp, starting and watching the bake thread |
| `lib/BakeThread.lua` | the bake thread: asset fetch through the engine's HTTP, `lib/bake` Bake.run, the writes |
| `lib/BakeUI.lua` | the progress box and the E3DS 3D row's BUILDING label |
| `lib/bake/` | Emerald 3DS's generators ported to Lua (ships; `ARCHITECTURE.md`) |
| `lib/bake/added.lua`, `lib/bake/recipes/added.vtree` | Zallax's added content for EVER GRANDE: EMERALD 3DS (his bytes only, CC BY-NC-SA 4.0) and the gate-frame finder <!-- e3ds5 --> |
| `lib/bake/gen_voxel_relief_v2.lua`, `reliefbin.lua`, `voxel_building_specs_v2a/b/c.lua`, `voxel_windows.lua`, `voxel_cable.lua`, `voxel_fence.lua`, `voxel_floor.lua`, `voxel_fortree.lua`, `voxel_image.lua` | the 3410f93 generators (relief, buildings, window lights, cable car, fences, floors, Fortree) the shipping bake runs <!-- e3dsaud1 --> |
| `lib/Bin.lua` | little-endian reads and the PICA texture de-swizzle |
| `lib/Night.lua` | the DAY/NIGHT option: Emerald 3DS's hours, the night's glow (window glass, lamps, pools) <!-- e3ds10 --> |
| `lib/NightFx.lua` | NIGHT VEIL: the night's vignette and fireflies <!-- e3ds17 --> |
| `lib/Shadow.lua` | SHADOW QUALITY: HIGH's shadow map, the sun's strength by the hour <!-- e3ds17 --> |
| `lib/Fly.lua`, `lib/FlySky.lua` | ENHANCED FLYING: the 3D Fly, the sky scene and the landing's weather <!-- e3ds17 --> |
| `lib/Weather3D.lua` | the weather in the 3D world: rain, sand and ash particles, fog banks, the sand's dust, each weather's light and the lightning's flash <!-- e3ds18 --> |
| `lib/FlashLight.lua` | a dark cave's circle of light round the player (the game's Flash radius, soft amber edge, warm pool) <!-- e3ds18 --> |
| `lib/WaterFx.lua` | WATER GLITTER: the sun's (or moon's) sparkling path on open water; walkers' reflections on water and ice <!-- e3ds19 --> |
| `lib/Cave.lua` | CAVE VEIL: the cave's own cool light (dimmer under Flash's dark, none for caves under the open sky) and the veil round the player <!-- e3ds19 --> |
| `lib/Swoop.lua` | the swoop between the 2D field and the voxel world when E3DS 3D is switched (camera, projection, crossfade) <!-- e3ds20 --> |
| `lib/Diorama.lua` | 3D BLUR: the tilt-shift; the bloom; the swoop's softening (one post-pass over the voxel picture) <!-- e3ds20 --> |
| `lib/LightFx.lua` | the sun dapples on the world, the sun / moon rays, the sunlit dust and the cave's still air <!-- e3ds22 --> |
| `lib/Swaps.lua` | neighbouring maps drawn with the layout their script swaps in (Mirage Tower, Mirage Island, Sky Pillar) <!-- e3ds24 --> |
| `lib/CardPush.lua` | walkers' cards in front of furniture models; walkers fading through doorways <!-- e3ds24 --> |
| `lib/BattleFx.lua` | SPEED EFFECTS: the 3D battle's contact shadows, its entrance (zoom blur, speed lines, vignette, cinema bars, landing flash), the scenery's sway, 3D BLUR and glow on the battle's world <!-- e3ds21 --> |
| `lib/Clouds.lua` | SUNNY_CLOUDS's clouds lying on the water (the cartridge's own cloud picture, imported from your ROM) <!-- e3ds23 --> |
| `lib/BattleTaunt.lua` | IDLE TAUNTS (OFF / FOE / YOURS / BOTH, default FOE) and SLOW FAINT (default ON): idle picture animations and taunts at the action menu, a fainting foe's picture winding down during its cry <!-- e3ds25 --> |
| `lib/SpriteFilter.lua` | SPRITE FILTER (default OFF): the 3D world's character cards sampled smoothly, each frame with a bled one-texel gutter. 3D BATTLE (default ON) is a row of lib/Battle.lua <!-- e3ds25 --> |
| `lib/CutDiag.lua` | diagonal cut tiles: relief quads clipped along the cut and the rock fringe drawn on the atlas (upstream CutHull / CutClear / CutFringe) <!-- e3ds27: row for e3ds26 --> |
| `lib/Belt.lua` | the belt past the last map at its edges' levels: each cell's owner map (the corner rule), its border block and edge fills, seas level with the owner's, ramps followed, steps along the belt faced with the owner's cliff (upstream BeltOwner / BorderLevel / BorderWaterLevel / EmitBorderSteps / EmitBorderNorth) <!-- e3ds28 --> |
| `lib/NameTag3D.lua` | online players' name tags in the 3D view: the base game's own tag (Presence.drawTag) on a small card over each nearby player's head, hidden behind walls <!-- e3ds28 --> |
| `lib/BackAnim.lua` | the player's Pokemon's back animations for IDLE TAUNTS (the cartridge's own sets, imported from your ROM, stepped like pokemon_animation.c) - now a shim onto the base game's `src/pokemon/Gen3BackAnim.lua`, which also plays them at every send-out <!-- e3ds27 g3send1 --> |
| `bake/bake.py` | ROM → `generated/` (ships with the mod) |
| `tools/shots.lua` | screenshot driver (`POKEPORT_DRIVER`) (`tools/` is development-only: git-ignored and never packed) <!-- e3dsaud1 --> |
| `tools/battle_shots.lua` | the same for a wild battle |
| `tools/audit.lua` | builds every map and writes what the data holds for it against what is drawn |
| `LICENSE-PORT.md` | Emerald 3DS's current licence (CC BY-NC-SA 4.0), verbatim <!-- e3ds3 --> |
| `LICENSE-EMERALD3DS.md` | the MIT licence of Emerald 3DS 0.4.x (the older commits the bake still follows) |
| `NOTICE-VOXEL.md` | the pokeemerald-multiplatform voxel logic's MIT notice |
