# Pokemon Colosseum: graphics settings and the next-gen mode

This file covers the plan and the structure. It holds no game data and no text
taken from the game. Every texture, model and light comes from the player's own
disc, at import time or at run time.

## Where graphics round 1 left it (2026-12-13; round 2 below)

* **The settings model** is `src/colosseum/GfxSettings.lua`. It holds the
  schema, the LOW / MEDIUM / HIGH / CUSTOM presets and the next-gen switches.
  It saves to `colosseum_gfx.lua` in the save folder, as plain data that is
  read back with no globals. The model is pure Lua, so tests can run it.
* **The runtime** is `src/colosseum/render/gfx/`:
  * `Gfx.lua` installs everything, sets up each frame, draws the shadow map,
    draws blob shadows, and runs the overlay and the frame cap.
  * `GfxPost.lua` runs the post chain.
  * `GfxShaders.lua` patches the uber-shader into a variant and holds the post
    shaders.
  * `GfxMath.lua` has the matrix and key-light helpers.
* **The UI** is `src/ui/colosseum/GfxOptions.lua`. It provides the in-game
  GFX screen and the rows in the launcher's settings drawer.
* **Tests** are in `tests/colosseum_gfx1_test.lua`: 232 checks, all on
  invented data.

### Hook lines in shared files

Every hook line is marked `-- gfx`.

| file | where | what it does |
| --- | --- | --- |
| `src/colosseum/field/Field.lua` | `draw3d`, after `setCanvas({ self.canvas, depth = true })` | `Gfx.bind(self, "field")` |
| `src/colosseum/field/Field.lua` | `draw3d`, before `g.setCanvas()` | `Gfx.finish(self, vp, view)` |
| `src/colosseum/battle/BattleApp.lua` | the same two places in `draw3d` | `bind(self, "battle")` / `finish` |
| `src/colosseum/ColosseumRuntime.lua` | `boot`, after the online install | `Gfx.install(host)` |
| `src/colosseum/render/CmdlSkin.lua` | after the `VERTEX` source | `CS.VERTEX = VERTEX` (exported for the variant) |
| `src/import/RomImporter.lua` | end of `_settingsRows` | the Colosseum graphics rows |
| `src/import/RomImporter.lua` | top of `_settingsAction` | the `coloGfx` action |

Everything else is done with wrappers that `Gfx.installGlobal` puts in place
once, with no file edits:

* `CmdlMesh.draw`, `CmdlMesh.shader`, `CmdlMesh.setPose` and
  `CmdlSkin:shader`
* `TexCache.new` and `TexCache:get`
* `Field.layout`, `Field.action` and `Field.camera`
* `FieldActor.draw`
* `Ps35Draw.draw`

`Gfx.bind` and `Gfx.finish` do nothing until `install` has run, so tools and
harnesses that draw a Field without the runtime keep the round-36 picture.

### How a frame runs

1. The screen sizes its scene canvas as view × `Field.SCALES[scaleIx]`. Gfx
   sets those entries every frame from RENDER SCALE and 3D RESOLUTION. The
   field, the battle, event rooms, the world map and the viewer all follow
   them.
2. The screen binds its canvas, and then **bind** runs:
   * If the MSAA or format setting changed, bind remakes the canvas with the
     new MSAA count or an `rgba16f` HDR format.
   * With next-gen on, bind attaches a readable `depth24` texture and clears an
     `rgba8` normal target.
3. **The first model draw of the frame** carries the camera: the room or the
   battle stage, with its view matrix. At that point:
   * The key light and the matrices are worked out.
   * The **shadow pass** runs: people, props and, outdoors, the room are drawn
     into a depth-only shadow map with an orthographic light camera. The light
     camera is snapped to whole texels so the shadows do not shimmer.
   * Then the depth of the scene target is cleared again.
4. Every model draws through the **shader variant**. The variant is the game
   uber-shader, patched as text:
   * The vertex stage also hands over the clip position.
   * The final colour goes through `ngShade`.
   * A second output writes the view normal and a reflectivity.

   With next-gen on, every model draw binds `{scene, normal, depth}`.
5. The screen calls **finish**, which draws the blob shadows and then runs the
   post chain:
   1. SSAO
   2. SSR
   3. depth of field
   4. composite
   5. bloom
   6. tone map and grade
   7. FXAA
   8. sharpen, or a plain copy, back into the scene canvas

   The screen's own blit then puts the result on screen, so no other file
   needed a change.

The host wrapper draws the GFX screen and the overlay, and sets
`src/core/FrameCap.current`. The run loop in `main.lua` paces to that value.

## The settings

"Preset" means the row is part of LOW / MEDIUM / HIGH; changing it by hand
turns the preset into CUSTOM. The other rows are personal, and presets never
touch them.

| row | values | what it changes | applies | preset |
| --- | --- | --- | --- | --- |
| PRESET | LOW / MEDIUM / HIGH / CUSTOM | every preset row | now | |
| 3D RESOLUTION | WINDOW, 360p … 2160p | a cap on the 3D target's height; menus stay at window size | now | yes |
| RENDER SCALE | 50 % … 200 % | × the window or the cap; above 100 % supersamples | now | yes |
| UPSCALE | SMOOTH / SMOOTH + SHARPEN / PIXELS | SHARPEN adds the contrast-adaptive sharpen when the 3D is below window size (not AI) | now | yes |
| FRAME RATE CAP | 30 / 60 / 120 / MAX (160) | `FrameCap.current` while Colosseum runs, restored on quit | now | yes |
| V-SYNC | ON / OFF / ADAPTIVE | `love.window.setVSync`, restored on quit | now | |
| UI SCALE | 75 % … 150 % | the field's top bar, stick and HUD (the layout is made for a smaller or larger screen and scaled back), the GFX screen, the overlay | now | |
| PERFORMANCE OVERLAY | OFF / FPS / FULL (F9 cycles) | fps, frame ms, 3D size, MSAA, next-gen, draw calls, texture MB, shadow and post ms | now | |
| TEXTURE SIZE | HALF / FULL | `TexCache` quality (HALF = the round-2 phone path: DDS without mip 0) | next room | yes |
| FILTERING | NEAREST / BILINEAR / TRILINEAR | the filter and mipmap filter on every room and model texture | now | yes |
| ANISOTROPY | OFF … 16x | anisotropic filtering, clamped to the GPU limit | now | yes |
| MIPMAPS | ON / OFF | OFF stops mipmap sampling | now | yes |
| MSAA | OFF / 2x / 4x / 8x | the scene canvas's MSAA, clamped to `canvasmsaa` | now | yes |
| SHADOWS | OFF / BLOB / SHADOW MAP | BLOB: a soft disc under each person. MAP: shadow map from people and props (+ the room outdoors), sampled by the variant (3×3 PCF). MAP falls back to BLOB without a readable depth format | now | yes |
| SHADOW MAP SIZE | 512 … 4096 | the shadow map's resolution (field radius 150 units, battle 170) | now | yes |
| DRAW DISTANCE | 40 … 100 % | the walking camera's far plane | now | yes |
| CHARACTER DISTANCE | NEAR 150 / MID 300 / FAR 600 / ALL | people further than this from the camera target are not drawn or shadowed (the player and partner always are) | now | yes |
| PARTICLES | 25 … 100 % | the share of Ps35 particles drawn (a stable random pick per particle) | now | yes |
| FIELD OF VIEW | 35 … 70 | the walking camera (45 = the port's default); scene and battle cameras keep the game's own | now | |
| BLOOM | ON / OFF | bright pass + 4-level dual-filter pyramid | now | yes |
| TONE MAPPING | OFF / NEUTRAL / FILMIC (ACES fit) | NEUTRAL is the identity up to 0.8, then a soft shoulder (keeps the game's colours) | now | yes |
| COLOUR GRADE | ON / OFF | saturation +8 %, a mild S-curve, warm highlights / cool shadows, vignette | now | yes |
| FXAA | ON / OFF | FXAA-style edge blend at the 3D resolution | now | yes |
| SHARPEN | OFF / LOW / HIGH | the contrast-adaptive sharpen | now | yes |
| NEXT-GEN MODE | ON (default, every platform) / OFF | the rows below (needs readable depth + 2 render targets) | now | |
| PER-PIXEL LIGHTING | ON / OFF | the key light per pixel, with shadows | now | |
| SURFACE DETAIL | ON / OFF | bumps from texel brightness | now | |
| SPECULAR | ON / OFF | Blinn-Phong with a guessed gloss | now | |
| SOFT SHADOW MAPS | OFF / CHARACTERS / CHARACTERS + ROOM | 5×5 PCF; the room casts outdoors only | now | |
| AMBIENT OCCLUSION (SSAO) | OFF / LOW (8) / HIGH (16 samples) | half-resolution SSAO plus a depth-aware blur | now | |
| SCREEN-SPACE REFLECTIONS | OFF / LOW (24) / HIGH (40 steps) | half-resolution ray march | now | |
| DEPTH OF FIELD (SCENES) | ON / OFF | in script scenes only: auto focus at the screen centre | now | |
| EXPOSURE | 80 … 125 % | before the tone map | now | |

### The presets

| | LOW | MEDIUM | HIGH |
| --- | --- | --- | --- |
| 3D | 75 %, capped at 720p | 100 % | 100 % + SHARPEN when scaled down |
| frame cap | 30 | 60 | 60 |
| textures | HALF, bilinear, no AF | FULL, trilinear, 4x AF | FULL, trilinear, 16x AF |
| MSAA | off | 2x | 4x |
| shadows | off | blob | shadow map 2048 |
| draw / people / particles | 60 % / 300 / 50 % | 100 % / 600 / 100 % | 100 % / all / 100 % |
| post | none | none | bloom, NEUTRAL tone map, grade, sharpen LOW |

Phones start on LOW. Desktops start on MEDIUM, which is the round-36 desktop
picture plus MSAA 2x and blob shadows. NEXT-GEN is ON by default on every
platform (ngdefault1, 2026-12-27: "Ship the game with next gen on even for
phones"); a GPU without readable depth textures / 2 render targets still falls
back to the preset picture (GfxCaps7.clamp). Phones and the Switch keep every
next-gen effect at cheaper settings of the same effect (GfxSettings.PHONE_NG):
SSAO LOW, reflections LOW, FXAA instead of TAA, PARALLAX without self-shadow at
8 steps, room probe LOW, soft shadows on CHARACTERS (no contact hardening, no
motion vectors), WATER SURFACE = FRESNEL + GLINT; the LOW preset's render size
(720p cap x 75 %) sizes the next-gen buffers too. A settings file saved before
this (version 1) moves to NEXT-GEN ON once - version-1 files saved every row,
so an OFF left at the old default and an OFF chosen by hand look the same; the
next save writes version 2 and turning it off again sticks. With NEXT-GEN on,
MSAA is off (the depth texture cannot be MSAA here) and FXAA on (TAA on
desktops), a tone map stays on, and shadow maps are used unless SOFT SHADOW
MAPS is OFF. XD shares these settings (its own file, the same defaults).

Next-gen shader warm-up and CPU cost (ngdefault2, 2026-12-27). The six next-gen
scene variants (static + 5 skin buckets) are the big compiles (measured: 20 ms
each with a warm driver cache, 0.47 - 0.92 s each cold on desktop GL, 2 - 5 s
each through ANGLE). They are compiled ahead of the field: one per frame on the
front end's title / top menu (Gfx.frontWarm), behind the LOADING screen when it
is on (LoadSlice.warmList), and otherwise at the first field frame as before. On
a slow-compile driver (OpenGL ES / ANGLE, or one variant measured at 250 ms or
more) the field never waits for them: it draws with the classic shaders and blob
shadows while one variant compiles per frame, then switches to next-gen by
itself (Gfx.holdNg; the settings are not touched). The per-frame CPU cost of the
next-gen path was cut without turning anything off: per-part uniforms go through
send caches (GfxSurface.bind, CmdlMesh:draw - a send that would not change the
value is skipped), hasUniform answers are kept per shader, material uniforms and
draw matrices no longer make new tables per part, and the shadow pass skips
field characters wholly outside the cascade (Gfx.shadowCull).

## What each effect really is

These are approximations, stated plainly.

* **Lighting.** The cache holds no room lights. Rooms are imported static and
  their vertex colours carry the game's baked light. The key light is the
  brightest infinite light of the characters' own light sets, which are on
  disc and in the cache.
  * Outdoors it is lifted to at least 30°. Rooms named `*_out*`, cloud,
    valley and `_colo` stages count as outdoors.
  * Indoors it is lifted to about 67° (nearly overhead), and only people and
    props cast shadows.
  * Per-pixel lighting re-lights the baked colour around 1.0: an ambient part
    plus N·L × shadow. It does not replace the baked light.
* **Normals.** The geometric normal comes from screen-space derivatives of the
  view position. A vertex normal is used when it agrees with it. SURFACE DETAIL
  is a surface-gradient bump from the texel's brightness, also from
  derivatives. These are not real normal maps: there are none on the disc.
* **Specular.** Blinn-Phong. Gloss is guessed from the texel: bright,
  unsaturated surfaces shine.
* **Shadows.** One orthographic shadow map around the camera target, with PCF.
  It is not cascaded. The shadow pass draws people in last frame's pose (one
  frame behind) rather than posing them twice.
* **SSAO.** Screen-space ambient occlusion: a 16-sample hemisphere kernel, a
  random rotation per pixel, and a depth-aware blur.
* **SSR.** Screen-space reflections. A view-space ray march through the depth
  buffer, refined by bisection, and faded at screen edges, with distance and
  with Fresnel.
  * This is not ray tracing. Only what is on screen can be reflected.
  * Rays that leave the screen, such as most rays from a floor under the
    steep walking camera, reflect nothing.
  * Reflectivity is (surface faces up) × gloss, so floors reflect and walls do
    not.
* **Depth of field.** A half-resolution blur mixed in by depth, with auto focus
  at the screen centre. Script scenes only.
* **AA.** MSAA in the non-next-gen presets. FXAA-style in next-gen. There is no
  TAA yet.
* **Bloom and tone mapping.** In next-gen the target is HDR: specular can go
  past 1, and bloom picks it up. In the other presets the target is 8-bit and
  bloom thresholds at 0.78.
* **Particles.** Ps35 particles are still drawn by their own code. In battle
  they are drawn after the post chain, onto the screen, so they are not tone
  mapped. Better particle blending is round-2 work.

## Measured costs (round 1)

The machine was the user's PC: RTX 3060, OpenGL 3.3, LÖVE 11.5. Each number is
the average frame time over 180 frames, with v-sync off and no cap, so it
covers CPU and GPU. The "per pass" numbers come from `Gfx.profile`: `glFinish`
after each pass, so they are real GPU time plus submit time.

| 720p (1280×720) avg ms | Phenac M1_out | Phenac Pokémon Center | Outskirt D1_out | battle |
| --- | --- | --- | --- | --- |
| round 36 (gfx off) | 3.68 | 3.37 | 2.62 | 3.25 |
| LOW | 3.15 | 3.23 | 2.26 | 3.55 |
| MEDIUM | 4.29 | 3.61 | 2.34 | 3.86 |
| HIGH | 6.67* | 3.22 | 3.06 | 4.42 |
| HIGH + NEXT-GEN | 5.07 | 3.65 | 3.30 | 3.67 |

| 1080p (1920×1080) avg ms | Phenac M1_out | Phenac Pokémon Center | Outskirt D1_out | battle |
| --- | --- | --- | --- | --- |
| round 36 | 3.29 | 2.68 | 2.27 | 2.98 |
| LOW | 3.02 | 2.66 | 2.30 | 3.00 |
| MEDIUM | 3.58 | 2.95 | 2.32 | 3.13 |
| HIGH | 4.68 | 3.49 | 3.08 | 3.82 |
| HIGH + NEXT-GEN | 4.98 | 3.33 | 3.19 | 3.81 |

\* This sample had a stall (max 16 ms). The other runs of the same
configuration measured 4.4 to 5.1 ms.

Per pass, GPU-synced, in ms (720p / 1080p, Phenac M1_out with next-gen):

| pass | 720p | 1080p |
| --- | --- | --- |
| shadow pass (CPU + GPU) | 1.0 | 0.9 |
| SSAO | 0.23 | 0.37 |
| SSR | 0.10 | 0.15 |
| composite | 0.13 | 0.11 |
| bloom | 0.25 | 0.26 |
| tone map | 0.08 | 0.10 |
| FXAA | 0.08 | 0.11 |
| output | 0.07 | 0.10 |

Across all four places, the shadow pass took 0.3 to 2.0 ms and SSAO 0.22 to
0.61 ms. Turning a single effect off changes the frame by less than the
run-to-run noise (about ±0.5 ms), except shadow maps, which save about 0.5 to
1 ms outdoors.

All of these are far below 16.7 ms. On this PC, 60 fps with next-gen on holds
at 720p and at 1080p with a wide margin. The frame is CPU-bound: Lua draw
submission and posing.

**Phone (LOW).** These runs used the harness with JIT off and the OS faked as
Android, at 1280×720 on the desktop GPU. They are not a real phone. The
round-36 phone path and LOW both draw the 3D at 960×507.

| JIT off, avg ms | M1_out | Pokémon Center | battle |
| --- | --- | --- | --- |
| round-36 phone path (gfx not installed) | 4.21 | 3.31 | 3.67 |
| LOW | 3.45 | 3.11 | 3.77 |

LOW is equal to the round-36 phone path or cheaper. The battle difference is
within the noise. LOW also caps at 30 fps. No real-device run was possible this
round.

## Testing kit

The kit is in `G:/Gen2Recomped/scratch_claude/colosseum/gfx1`:

* `fh/` is the harness: FieldApp on a copied cache, with a stand-in host that
  goes through `Gfx.install`.
* `fh.sh STEPS` runs it: one LÖVE process at BelowNormal priority, with
  `APPDATA` under gfx1.
* Steps:
  * `steps_presets.lua`: configurations × rooms × battle, `RESULT` and
    `PROFILE` lines, shots. The battle camera is frozen on the round-35
    overview so every configuration shows the same shot.
  * `steps_debug.lua`: buffer views through `Gfx.debugView` = normal, ao,
    ssr or shadow.
  * `steps_ui.lua`: the GFX screen, the overlay, the top-bar button.
* Environment variables:
  * `CONFIGS`: r36, low, medium, high, ultra, and `ng_no_<id>`.
  * `ROOMS`, `BATTLE`, `NFRAMES`, `W`, `H`.
  * `PHONE=1` turns JIT off and fakes Android. `NOGFX=1` skips the install.
  * `PROFILE=1` adds the GPU-synced per-pass times.

## Graphics round 2 (2026-12-13)

### What was added

* **Each room's own lights and fog** (`src/colosseum/GfxLightsImport.lua`,
  cacheVersion 38). The importer reads every room scene DAT (file type 0x02)
  and every event camera (0x18) as it walks the archives and writes
  `data/generated/colosseum_lights.lua`: per DAT the ambient colour, the
  infinite lights (direction, colour, specular / hidden flags), the point and
  spot lights (position, colour, the GX distance terms k0 k1 k2, the spot's
  direction and angle terms a0 a1 a2) and the fog.
  * Layout read from the disc: scene_data +0x08 is a list of light sets
    { LObjDesc*, LightAnim** }; an LObjDesc chains more through +0x04; +0x08
    u16 flags (bits 0-1 kind; 0x04 diffuse, 0x08 specular, 0x10 alpha, 0x20
    hidden, 0x40 raw), +0x0C RGBA, +0x10 / +0x14 position / interest WObj,
    +0x18 the kind's parameters (point: f32 ref brightness, f32 ref distance,
    u32 GX distance function; spot: f32 cut-off, u32 GX spot function, then
    the point's three). scene_data +0x0C is a fog set { FogDesc* } with
    FogDesc { u32 GX fog type, adjust*, f32 start, f32 end, RGBA }.
  * On the USA disc: 208 files carry lights, 31 carry fog (1 room,
    S2_building_2F_2, and 30 event cameras). 668 of 3,839 room materials
    ask for GX lighting (render mode DIFFUSE): mostly the Cipher labs,
    garages and some buildings; the towns are baked (vertex colours).
  * k / a terms use the GX library's public formulas
    (GXInitLightDistAttn, GXInitLightSpot).
* **Room lights at run time** (`render/gfx/GfxLights.lua`). The record for
  the screen's room / battle stage / event room / world map is found by
  archive and name.
  * Classic path (every preset, ROOM LIGHTS on): draws with no light set of
    their own (the room, the stage, props) get the room's ambient + three
    brightest infinite lights through CmdlMesh's own `lit` path, so exactly
    the materials the game lights are lit.
  * When the room has point / spot lights (or fog, or shadow maps / next-gen
    are on) the draws go through the shader variant, which sums ambient +
    3 infinite + up to 8 local lights (4 on phones) per pixel with the GX
    attenuation, clamped like GX. The GameCube lights per vertex; per pixel
    is the smoother form of the same sum.
  * The key light (shadows, per-pixel relighting, specular) is now the
    room's brightest infinite light (lifted to at least 30 degrees outdoors,
    37 indoors); the characters' light sets are only the fallback.
  * GX fog (perspective linear on the eye distance) in the variant, from the
    room or the playing event camera.
* **Shadows**: two cascades outdoors (SHADOW CASCADES 2: a sharp one around
  the camera target, a 2.2x wider one pushed forward along the view), side
  by side in one depth map, each snapped to whole texels (no shimmer).
  Hardware PCF: the map is a comparison sampler (`sampler2DShadow`,
  `setDepthSampleMode("lequal")`) when the GPU takes it; each tap is a
  bilinear 2x2 comparison (4 taps, 9 at 2048+ / next-gen). Software 3x3 /
  5x5 PCF stays as the fallback.
* **SSR** (`GfxShaders.SSR2`): a view-space march that takes long steps while
  the ray is in front of the closest surface of a pyramid cell (a 5-level
  closest-depth pyramid, "Hi-Z accelerated"; HIGH only), bisection
  refinement, reflectivity from the material (sphere / environment-mapped =
  metal, see-through = water, otherwise gloss squared, from the texel), and
  an environment fallback: the scene blurred down to 40 x 23, read where the
  ray leaves the screen. Still screen space: what is not on screen is
  approximated by the blurred screen, never traced.
* **TAA** (next-gen, ANTI-ALIASING = TAA, the default): the camera is
  jittered by a Halton(2, 3) sub-pixel offset per frame (in the CmdlMesh.draw
  wrapper), the HDR composite is blended with a history canvas reprojected
  through the depth buffer with last frame's view-projection, clamped to the
  3x3 neighbourhood (YCoCg mean +- 1.25 sd), luminance-weighted; a camera
  cut drops the history. No motion vectors for skinned people: the clamp
  keeps their ghosting short. MSAA stays off with next-gen (LOVE cannot
  resolve a readable MSAA depth buffer).
* **Particles in the scene** (next-gen, `render/gfx/GfxParticles.lua`): the
  Ps35Draw calls are kept and drawn into the scene canvas before the post
  chain, with the frame's camera, soft against the depth buffer (6 units),
  additive ones at x1.7 in the HDR target (they bloom). Battle particles are
  one frame behind (they come from the screen pass after draw3d).
* **Scene ambient** (next-gen): the occluded part of SSAO is lifted by the
  scene's own average colour (a one-texel image-based ambient).
* **Event rooms and the world-map journey** take the same two hooks
  (Event34 / World34 draw3d), so they get MSAA / HDR / shadows / post /
  room lights. The journey's land does not cast (it is baked); the rider
  does.
* **EDGE-ADAPTIVE upscale** (UPSCALE = EDGE-ADAPTIVE (FSR1-STYLE)): when the
  3D is drawn below window size, the screen's blit of the scene canvas is
  caught once (Gfx.armUpscale) and replaced by an EASU-like pass (12 taps,
  a Lanczos-2-like kernel stretched along the luma edge, clamped to the
  nearest 2x2) and an RCAS-like sharpen at the window size. Hand-written,
  not AMD's code and not AI.
* **OPTIONS** (user request): the field menu (window 0x41 / 0x109) gains an
  OPTIONS button before EXIT, built from EXIT's own pieces
  (`ui/colosseum/ColoOptionsMenu`); its label is the game's own word
  (common text 6450). It opens the OPTIONS hub (`ui/colosseum/GfxOptions`):
  GRAPHICS / SOUND / TEXT & GAMEPLAY / CONTROLS / ONLINE pages. The online
  agent's LINK entry (P*DA list) is untouched; both show.
* **Other options** (`src/colosseum/ColoOptionsSettings.lua`, saved as
  `colosseum_options.lua`):

  | row | works end to end | how |
  | --- | --- | --- |
  | MUSIC VOLUME | yes | ColosseumMusic.MASTER x 0.75 default |
  | SOUND EFFECTS | yes | ColosseumAudio.VOLUME (next sound) |
  | POKEMON CRIES | saved only | cries are sound effects in the port |
  | SOUND (STEREO / MONO; the game's option, its words 6400 / 6401) | saved only | the mixer has no mono switch |
  | TEXT SPEED | yes | FieldEvents.CPS + BattleApp.TYPE_SPEED |
  | BATTLE ANIMATIONS | yes | Wzx33.onEvent starts no move effect |
  | VIBRATION (the game's option, its word 1625) | saved only | the port has no rumble |
  | CAMERA SPEED / LEFT-RIGHT / UP-DOWN | yes | the walking camera's turn per frame / drag |
  | ONLINE SETTINGS / LINK MENU | yes | ColoOnline.current: ColoScreens.settings(), openLink |

  The Colosseum runtime reads raw keys: there is no key / pad bindings
  screen to link (the BindingsMenu belongs to the Game Boy engine).
* **Launcher**: the Colosseum rows are steppers (< and >) and there is a
  RESET TO PRESET row.

### Hook lines added in round 2 (all marked `-- gfx`)

| file | what |
| --- | --- |
| `src/colosseum/FieldImport.lua` | `GfxLightsImport.collect` in `collect`, `.write` in `finish` |
| `src/colosseum/init.lua` | cacheVersion 37 -> 38 (+ its comment line) |
| `src/colosseum/field/Event34.lua` | `Gfx.bind(self, "event")` / `Gfx.finish` in the event draw3d |
| `src/colosseum/field/World34.lua` | `Gfx.bind(self, "world")` / `Gfx.finish` in the journey draw3d |
| `src/import/RomImporter.lua` | top of `_entryLabel` and `_stepSetting` (the coloGfx steppers) |

Run-time wraps (no file edits): GameWindows.get (the menu window's
elements + OPTIONS label), FieldBag.keypressed, FieldWindows.MENU_KEYS,
Wzx33.onEvent, Field.update / touchmoved (camera options),
love.graphics.getCanvas while a frame is bound (code inside the 3D pass
that asks the canvas size), love.graphics.draw once per frame for the
edge-adaptive upscale.

### New settings rows

| row | values | preset | notes |
| --- | --- | --- | --- |
| UPSCALE | + EDGE-ADAPTIVE (FSR1-STYLE) | yes | |
| SHADOW CASCADES | 1 / 2 (OUTDOORS) | LOW 1, MEDIUM 1, HIGH 2 | |
| ROOM LIGHTS | OFF / FROM THE DISC | on in every preset | the classic path costs nothing; LOW measured below |
| FOG | ON / OFF | on in every preset | |
| ANTI-ALIASING (next-gen) | FXAA / TAA | personal, TAA | |
| PARTICLES IN THE SCENE (next-gen) | ON / OFF | personal, ON | |
| SCENE AMBIENT (next-gen) | ON / OFF | personal, ON | |

### Measured (round 2, RTX 3060, LOVE 11.5, v-sync off, 180 frames)

Average frame ms (the whole app frame; the frame is CPU-bound):

| 720p | M1_out | M1_pc_1F | D1_out | M2_out | battle | event room | journey |
| --- | --- | --- | --- | --- | --- | --- | --- |
| round 36 (no gfx) | 3.51 | 2.50 | 2.67 | 3.23 | 3.12 | 3.18 | 3.28 |
| LOW | 3.00 | 2.86 | 2.23 | 3.12 | 3.60 | 3.33 | 3.11 |
| MEDIUM | 3.91 | 2.91 | 2.59 | 3.35 | 3.31 | 3.25 | 3.25 |
| HIGH | 5.47 | 3.37 | 3.32 | 5.29 | 4.13 | 3.84 | 3.98 |
| HIGH + NEXT-GEN | 6.19 | 3.95 | 3.67 | 6.01 | 4.30 | 4.13 | 4.13 |

| 1080p | M1_out | M1_pc_1F | D1_out | M2_out | battle | event room | journey |
| --- | --- | --- | --- | --- | --- | --- | --- |
| round 36 (no gfx) | 3.50 | 2.79 | 2.32 | 3.37 | 3.41 | 3.13 | 3.14 |
| LOW | 3.05 | 2.86 | 2.60 | 3.04 | 3.25 | 3.32 | 3.29 |
| MEDIUM | 3.80 | 3.11 | 2.48 | 3.19 | 3.47 | 3.30 | 3.10 |
| HIGH | 5.63 | 3.29 | 3.50 | 5.38 | 4.40 | 3.80 | 4.00 |
| HIGH + NEXT-GEN | 6.42 | 3.99 | 3.82 | 6.04 | 4.25 | 4.14 | 4.32 |

Per pass, GPU-synced (Gfx.profile), ms, M1_out (the heaviest place) 720p /
1080p: shadow pass (2 cascades, CPU + GPU) 2.3 / 3.5, environment probe
0.17 / 0.20, SSAO 0.27 / 0.45, SSR (Hi-Z) 0.31 / 0.53, composite 0.10 /
0.14, TAA 0.11 / 0.21, bloom 0.28 / 0.30, tone map 0.09 / 0.13, output
0.09 / 0.11. Edge-adaptive upscale (640 x 338 -> 1280 x 676): measured
inside the same frame budget, no change above noise. Turning a single
effect off changes the frame by less than the run-to-run noise except the
shadows: one cascade instead of two saves about 0.7-0.8 ms outdoors,
shadow maps off about 0.8-1.6 ms.

**Phone (LOW)**, the harness with JIT off and Android faked, 1280 x 720,
desktop GPU (not a phone): round-36 phone path 4.13 / 3.07 / 3.08 / 3.78 ms
(M1_out / M1_pc_1F / D1_garage_B2_2 / battle), LOW 3.30 / 3.12 / 3.06 /
3.82, LOW without room lights 3.41 / 3.26 / 3.04 / 3.86. LOW does not
regress. An OpenGL ES 3.2 context (`LOVE_GRAPHICS_USE_OPENGLES=1` on the
desktop driver) runs LOW, MEDIUM and next-gen with no shader errors; a true
GLES 2 device was not available.

### Kit

`G:/Gen2Recomped/scratch_claude/colosseum/gfx2` (NOTES.txt): `fh/`
harness (steps_presets with `cfg:key=value` overrides, steps_scenes = the
event room + the journey, steps_battlefx, steps_menu, steps_debug with the
env / shadow views), `app/` real-app driver (OPTIONS + LINK entries, the
hub, ONLINE SETTINGS), `lua/lights_into_cache.lua` (adds the lights file to
a scratch cache copy and stamps it 38; the real path is a re-import).

## Round 3: what remains

1. Animated room lights (the LightAnim clips the event rooms play: natives
   190 / 191 / 193) and the room-light colour per story point.
2. Specular per room light (the 0x08 flag) and the light's alpha channel
   (0x10) - read, not used.
3. Motion vectors for skinned people (TAA without the clamp's softness) and
   a TAA-friendly sharpen.
4. PCSS-style contact-hardening shadows; spot-light shadow maps for the lab
   spots.
5. Particles: the game's particle TEV / blend set-up (psdisp.c) is still
   reconstructed; draw the field's particles (bike) in the same pass.
6. The sound mode (mono), vibration and the cry volume need mixer / rumble
   support in the port's audio and input.
7. A real Android run (LOW / MEDIUM), a true GLES 2 device.
8. The P*DA gadget's own 3D pass (pda_00) does not go through the hooks.

## Graphics round 3 (2026-12-13)

### Options that were placeholders, now real

| row | how | where |
| --- | --- | --- |
| POKEMON CRIES | a cry bus: a sound id that is some species' cry (the species row's +0x0E, Round30Import's `cry`) plays at the cry volume instead of SOUND EFFECTS | `src/colosseum/ColoAudioMix.lua` wraps `ColosseumAudio.play / setVolume / attach` at run time |
| SOUND STEREO / MONO | MONO folds each 32 kHz stereo music chunk to (L + R) / 2 before it is queued (0.013 ms a chunk); the effects are rendered mono already | `ColoAudioMix` + one hook line in `ColosseumMusic.lua` `queue()` |
| VIBRATION | the pad rumbles where the game rumbles (`src/colosseum/ColoRumble.lua`, love.joystick vibration on every pad that has it) | see below |

The rumble, from code (start.dol, USA). The game's only rumble setter is
0x800F78A4 (pad, skip, strength u8, frames, mode): the pad record
(0x80401C10 + n x 0x6C) +0x5C on, +0x60 strength x 15, +0x64 frames; the
pad task 0x800F8428 runs the motor on when strength x 15 > 3600, off under
100, a duty cycle in between. Option 9 is VIBRATION (0 = ON). Its callers -
start.dol and all 169 REL modules on the disc were scanned:

* 0x80020618, the options screen: switching VIBRATION on rumbles once,
  strength 255, 30 frames (ported: `ColoOptionsSettings.apply("vibration")`).
* 0x80022B3C = **script native 163** (two ints): when the option is on,
  21 frames, again at frame 60, 48 frames at frame 120, then (after 96
  frames) the POKeMON's cry. Ported as a rumble-only handler, added to a
  VM's natives table only when it has none (the story agent owns natives);
  the waits are not added to the script.
* 0x801D2404, the e-mail notice (`field/Mail28`, round 28): its strength is
  255 (round 28 guessed 0.6; set to 1.0 at run time) and VIBRATION OFF now
  stops it.

### The lit labs / garages checked against the game's values

* **Material colour source (fixed).** The GameCube channel takes one
  material colour: the register (the material diffuse) or the vertex colour.
  The game's render-state code (0x800D892C, flushed by 0x800D923C into
  GXSetChanCtrl 0x800BA6F4) picks GX_SRC_REG or GX_SRC_VTX from one flag.
  The MObj render mode names it: bits 0-1 (1 = material, 2 = vertex,
  3 = both), alpha bits 13-14 (0 = follow, 1 material, 2 vertex, 3 both).
  Round 2 multiplied texture x vertex x diffuse always. On the disc the lit
  VERTEX materials whose diffuse is grey or coloured carry the already
  darkened colour in their vertex colours (garage B2: diffuse 128 grey with
  vertex ~178; lab: vertex 88,52,0 under diffuse 153,76,0), and CONSTANT
  ones repeat the diffuse darker in unused vertex colours (196,22,22 under
  255,0,0): those surfaces were darkened twice. `render/gfx/GfxMaterial.lua`
  (MATERIAL COLOURS = GAME RULES, default) uses the named source: each
  part's diffuse is swapped during the draw for an encoded copy (alpha + 2 x
  (code + 1)) that a patched `CM.PIXEL` decodes (`gxMaterial`), in the
  plain shaders and in the variant. 117 of 120 parts of the two lab /
  garage rooms tested take a code. The shadow pass keeps the plain shader.
* **The blue garage is what the values say.** D1_garage_B2_2's ambient is
  (0.19, 0.35, 0.50) and it has two white lamps (k2 = 0.0001) over the two
  doors, plus a spot left at the origin (its WObj is parented to something
  the port does not place). At the room's entry the GX sum gives
  ambient + 0.15 from the nearer lamp: the floor is blue there; near the
  lamps it saturates to white. The clamp (min(sum, 1)) and the k / a terms
  match GX. Not verified: whether the material's own ambient (0x80 grey on
  almost every lit material) scales the ambient light - the code that loads
  the channel's ambient colour register was not found (GXSetChanAmbColor
  0x800BA4C8 has four callers, none in the model path, none in the RELs).
* **The alarm.** The lab and garage light sets have CLIPS (below): clip 1
  of set 1 / 2 is the alarm (red pulsing 0.2 -> 1 -> 0.2 every 84 frames),
  played by native 191 once flag 2643 is set. With ANIMATED LIGHTS on the
  room turns red and pulses, as the scripts ask.

### Next-gen and the rest

* **Animated room lights.** A light set's +0x04 list is its clips (natives
  191 / 190 / 193 pick one by number); each clip's LightAnim chain follows
  the set's lights. `GfxLightsImport.readClips` keeps colour tracks 9 / 10 /
  11 and position tracks 5 / 6 / 7 (flat keys, HsdAnim's decoder) per light
  (`set`, `slot`); 13 room files carry clips on the USA disc (the Cipher lab
  and garages, M4 subway/bottom, S1 shop, the P*DA). No cacheVersion bump:
  an older cache has no clips and its lights stay still. At run time
  (`GfxLights.requests / animate`) a field room's native-191 request
  (`scripts.light191`, kept by the story agent's Round38) or an event
  room's light time (`_ev34.lights`, the clip number from a wrapped native
  191) runs the clip at 0.5 frame per 60 Hz tick (round 37's rate).
  Not kept: tracks 12 (alpha), 20 / 22 (spot / distance terms).
* **Specular per room light** (ROOM LIGHT SPECULAR): every room light with
  the LObj 0x08 flag (infinite and local) adds a Blinn-Phong highlight on
  the surfaces the game lights, gloss guessed from the texel as before.
* **Motion vectors** (MOTION VECTORS (TAA)): a third rgba16f target. A
  skinned model drawn once a frame writes (this clip position - jitter) -
  (last frame's bone palette x last frame's camera-model matrix): the
  palette is copied before each pose (`CS.pose` wrapped), the variant's
  vertex stage skins twice. TAA uses the vector where one is written and the
  depth reprojection elsewhere. Measured: a player moved 0.8 units a frame
  writes ~1,800 (1/16-sampled) pixels with a mean of 10 px a frame.
* **PCSS** (CONTACT-HARDENING SHADOWS): a 12-tap blocker search (golden-angle
  spiral, a rotation per pixel) gives the blockers' mean depth; the filter
  radius is (receiver - blocker) x a per-cascade scale (an orthographic
  light of ~1.2 degrees), 0.75 - 10 texels, 16 taps. It needs raw depth, so
  with PCSS on the shadow map is not a hardware comparison sampler.
* **Spot light shadows**: the strongest spot near the focus (a placed one:
  not at the origin) gets a 1024 perspective depth map along its direction,
  its cone from where a0 + a1 c + a2 c^2 reaches 0 (15 degrees for the
  garage's cos-squared spots), people and props as casters, 3x3 PCF in the
  variant's light sum. Pass cost 0.19 - 0.28 ms.
* **Particles' blend from code** (PARTICLE BLENDING = GAME RULES): the
  particle draw 0x8016AB94 reads (kind >> 22) & 3 and calls GXSetBlendMode
  (0x800BCDDC): 0 alpha, 1 add (SRCALPHA, ONE), 2 subtract, 3 multiply
  (DSTCLR, ZERO); bits 5 / 6 are the mirror wraps. GfxParticles draws each
  particle with its own mode, in the scene pass (next-gen) and on the
  screen path (a Ps35Draw wrapper that replaces the draw only for systems
  with a non-alpha particle). Ps35's core is not edited.
* **Character shading** (CHARACTER SHADING = RIM + GLOSS, off by default):
  on draws with their own light set (people, POKeMON): a rim light, a skin
  gloss and a cloth sheen from a per-pixel class of the texel (warm and
  softly saturated = skin; the rest not metal = cloth).
* **The menus' 3D pictures** (`render/gfx/GfxPreview.lua`, 3D PREVIEWS AA:
  LOW off, MEDIUM 4x, HIGH 8x): the P*DA (FieldGadget Gd:render) and the
  summary / storage / evolution / name-entry POKeMON (FieldSummary17
  S.render) get an MSAA canvas made just before their render (same size,
  so the original uses it); the material rules and filtering already apply.
  Not done: next-gen lighting on them (no frame of their own).

### New rows

| row | values | preset | default |
| --- | --- | --- | --- |
| ANIMATED LIGHTS | OFF / ON | yes (on in all) | |
| MATERIAL COLOURS | ROUND 36 / GAME RULES | personal | GAME RULES |
| PARTICLE BLENDING | ROUND 35 / GAME RULES | personal | GAME RULES |
| 3D PREVIEWS AA | OFF / 2x / 4x / 8x | LOW 0, MEDIUM 4, HIGH 8 | |
| ROOM LIGHT SPECULAR (next-gen) | OFF / ON | personal | ON |
| CONTACT-HARDENING SHADOWS (next-gen) | OFF / ON | personal | ON |
| SPOT LIGHT SHADOWS (next-gen) | OFF / ON | personal | ON |
| MOTION VECTORS (TAA) (next-gen) | OFF / ON | personal | ON |
| CHARACTER SHADING (next-gen) | GAME / RIM + GLOSS | personal | GAME |

The in-game OPTIONS hub and the launcher's Colosseum rows are built from the
schema, so they show the new rows with no UI change.

### Hook lines added in round 3 (marked `-- gfx`)

| file | what |
| --- | --- |
| `src/colosseum/ColosseumMusic.lua` | `queue()`: `if M.mixHook then sd = M.mixHook(sd) or sd end` |

Run-time wraps (no file edits): `ColosseumAudio.play / setVolume / attach`,
`ScriptVM.new` (native 163 when absent; native 191's clip number),
`Mail28.noticeStep / noticeEnd` + its strength field, `CmdlMesh.fromBytes`
(render modes per part), `CmdlSkin.pose / send` (last palette),
`FieldGadget.render`, `FieldSummary17.render`.

### Measured (round 3, RTX 3060, LOVE 11.5, v-sync off, no cap, 180 frames)

Whole-app frame ms (CPU-bound; other agents' LOVE processes ran on the same
PC, so the round-36 column is ~0.3 ms above round 2's). "round-2 switches" =
HIGH + NEXT-GEN with every round-3 row off.

1280 x 720:

| config | M1_out | M1_pc_1F | D1_garage_B2_1 | D1_labo_B1 | battle |
|---|---|---|---|---|---|
| r36 | 3.93 | 3.19 | 2.97 | 3.18 | 3.57 |
| low | 3.09 | 3.08 | 3.13 | 3.05 | 3.60 |
| medium | 4.18 | 3.30 | 3.04 | 3.27 | 3.44 |
| high | 6.46 | 3.98 | 3.67 | 4.21 | 5.09 |
| ultra | 7.69 | 4.36 | 5.01 | 5.54 | 5.57 |
| ultra:ngCharShade=true | 7.71 | 4.45 | 4.30 | 4.92 | 6.55 |
| ultra (round-2 switches) | 7.10 | 4.37 | 5.08 | 4.29 | 6.02 |
| ultra:ngPcss=false | 7.22 | 4.23 | 4.29 | 4.46 | 6.40 |
| ultra:ngMotion=false | 7.19 | 4.34 | 4.45 | 4.47 | 7.24 |
| ultra:ngSpotShadows=false | 7.44 | 4.55 | 4.19 | 4.54 | 6.62 |
| ultra:ngRoomSpec=false | 7.14 | 4.25 | 4.18 | 4.47 | 6.57 |
| ultra:matColours=r36 | 7.14 | 4.32 | 4.25 | 4.24 | 6.57 |

1920 x 1080:

| config | M1_out | M1_pc_1F | D1_garage_B2_1 | D1_labo_B1 | battle |
|---|---|---|---|---|---|
| r36 | 3.77 | 2.94 | 2.18 | 2.98 | 3.05 |
| low | 3.03 | 3.01 | 3.03 | 3.20 | 3.21 |
| medium | 3.62 | 3.04 | 2.94 | 3.06 | 3.39 |
| high | 5.53 | 3.65 | 3.25 | 3.86 | 3.84 |
| ultra | 6.82 | 4.21 | 3.88 | 4.66 | 4.35 |
| ultra:ngCharShade=true | 6.41 | 3.86 | 4.00 | 4.43 | 4.25 |
| ultra (round-2 switches) | 6.51 | 4.08 | 3.59 | 4.11 | 4.83 |
| ultra:ngPcss=false | 6.73 | 4.01 | 3.80 | 4.32 | 4.42 |
| ultra:ngMotion=false | 6.15 | 3.93 | 3.83 | 4.34 | 4.58 |
| ultra:ngSpotShadows=false | 6.36 | 4.20 | 3.83 | 4.41 | 4.26 |
| ultra:ngRoomSpec=false | 6.40 | 3.95 | 3.86 | 4.30 | 4.44 |
| ultra:matColours=r36 | 6.30 | 3.94 | 3.86 | 4.56 | 4.27 |

Per effect, GPU-synced (`Gfx.profile`, the mean of the middle half of 40
frames): the scene pass = shadow + spot passes + every model draw, then the
post passes. ms at 720p / 1080p.

| | M1_out | D1_garage_B2_1 (spots) | battle |
| --- | --- | --- | --- |
| scene, round-2 switches | 4.83 / 5.12 | 1.49 / 1.56 | 2.22 / 2.38 |
| scene, all round-3 rows + CHARACTER SHADING | 4.81 / 5.21 | 1.83 / 2.00 | 2.33 / 2.45 |
| spot-light shadow pass | - | 0.22 / 0.25 | - |
| shadow pass (2 cascades outdoors) | 1.8 - 2.3 | 0.3 - 0.4 | 0.4 - 0.5 |
| SSAO / SSR / TAA / bloom / tone map | 0.40 / 0.31 / 0.12 / 0.24 / 0.08 (720p); 0.55 / 0.47 / 0.18 / 0.28 / 0.10 (1080p) | | |

Each single round-3 switch (PCSS, motion vectors, room specular, material
rules, character shading) moved the scene pass by less than the run-to-run
noise (about +-0.3 ms); together they cost 0 - 0.44 ms. 60 fps (16.7 ms)
with every next-gen effect on holds at 720p and 1080p with a wide margin.

**Phone (LOW)**: the harness with JIT off and Android faked, desktop GPU (no
device or emulator was available: `adb devices` empty, no SDK emulator /
AVD installed). Average frame ms:

| | M1_out | M1_pc_1F | D1_garage_B2_1 | battle |
| --- | --- | --- | --- | --- |
| round-36 phone path, 1280x720 / 1920x1080 | 4.11 / 4.13 | 3.15 / 3.15 | 2.58 / 2.96 | 3.59 / 3.68 |
| LOW round 3, 1280x720 / 1920x1080 | 3.27 / 3.09 | 3.14 / 3.06 | 3.00 / 3.01 | 4.40 / 4.76 |
| LOW with the round-3 rows off | 3.23 / 3.40 | 3.15 / 3.02 | 3.06 / 3.00 | 4.12 / 4.03 |
| MEDIUM round 3 | 4.50 / 4.45 | 3.20 / 3.71 | 3.05 / 3.04 | 4.02 / 4.26 |

The first LOW battle numbers led to a fix (GfxMaterial.with made no table
per draw any more); re-measured alternating in one process, 300 frames:
LOW 4.07 / 3.90 ms vs LOW without the round-3 rows 4.22 / 4.26 ms (battle),
3.38 / 3.27 vs 3.56 / 3.11 (M1_out): no regression from round 3. LOW's
battle stays ~0.3 - 0.5 ms above the round-36 phone path (round 2's room
lights / the variant), M1_out below it.

### Kit

`G:/Gen2Recomped/scratch_claude/colosseum/gfx3` (NOTES.txt).

## Round 4: what remains

1. The ambient register: whether the material's own ambient (0x80 grey)
   scales the room's ambient light (the code that loads it was not found).
2. Native 163's cry and its waits; native 218 (a cry) is still a no-op
   (the story agent's natives).
3. LightAnim tracks 12 / 20 / 22 (alpha, spot / distance terms); spots
   parented to joints (the garage's spot at the origin); spot shadows from
   the room geometry.
4. Motion vectors for props / doors (only skinned models write them).
5. The particles' TEV colour combine (primary / environment) from 0x8016AB94.
6. Next-gen lighting on the menus' 3D pictures; the P*DA's own pass.
7. A real Android device / emulator run.

## Graphics round 4 (2026-12-13)

### The over-bright lab wall (fixed)

The round-3 shot of `D1_labo_B1` with next-gen + CHARACTER SHADING blew the
right wall out to white. Turning effects off one at a time (harness
overrides, same frame) found the cause: **the key light's specular**
(SPECULAR off removed every clipped pixel; ROOM LIGHT SPECULAR, CHARACTER
SHADING, bloom and the tone map were not it - bloom only spread the glow).
Round 3's highlight was `cos^n x (0.25 + gloss) x 0.55` with the gloss
guessed from the texel, so a bright, unsaturated wall facing the key light
got up to ~0.7 added on top of its own ~0.9 colour, over a whole flat face.

The fix (`render/gfx/GfxTone.lua` holds the numbers in Lua, the shaders the
same math):

* **HIGHLIGHTS = PHYSICAL** (new row, default): energy-normalised
  Blinn-Phong ((n + 8) / 8 pi x cos^n x N.L) x Schlick's Fresnel at the half
  vector, F0 = 4 % for non-metals and the surface colour for metals (sphere /
  environment-mapped materials, or the texture agent's metal map); the
  grazing reflectance is capped by the gloss. The room lights' specular uses
  the same lobe x F0. A pixel's summed highlights are softly capped
  (s / (1 + s / 1.2)). CHARACTER SHADING's rim is scaled by the headroom the
  lit colour has left. ROUND 3 keeps the old sum (for comparison).
* **HIGHLIGHT GUARD** (new row, default ON): a 32 x 18 copy of the HDR frame;
  the share of texels whose brightest channel (x exposure) is past 0.95
  (smooth to 1.25, centre weighted double) sets a factor
  clamp(1 - 1.1 x max(share - 4 %, 0), 0.7, 1), followed over ~0.35 s and
  applied after the exposure in the tone map. It only lowers the exposure.
  Cost 0.11 - 0.26 ms.

Checked the same way: Phenac plaza (M1_out), the Outskirt Stand (S1_out),
Pyrite (M2_out), the Pokemon Center and battle 22: no large clipped area with
round 4 (near-white pixel share 0.0 - 0.1 %; the 4 % of single-channel clip
on S1_out is the saturated sand, the same in round 36). The guard stayed at
1.0 in every room tested: the physical highlights alone fixed the lab.

### The GX channel ambient (what the code says)

* HSD's own rule exists in start.dol: `HSD_SetupChannelMode` (0x801B2F1C)
  sets the channel ambient = material ambient x the ambient LObj colour / 255
  (0x801BF16C), only when the ambient light has its DIFFUSE flag (0x04), else
  black (r13 - 0x7B88 = 000000FF). With 0x80 material ambient that halves the
  room ambient. **But** its only caller, HSD_MObjSetup (0x801A6E24), is
  referenced nowhere: no call, no pointer in start.dol, no relocation in any
  of the 169 RELs. In this game it is dead code.
* The game's live path (Genius Sonority's state cache, 0x800D892C, flushed by
  0x800D923C) sets GXSetChanCtrl with ambient source = REGISTER, material
  source = VERTEX or REGISTER, diffuse = CLAMP and **attenuation function 2
  (GX_AF_NONE)**. Nothing in that path writes the ambient or material colour
  registers: GXSetChanAmbColor (0x800BA4C8) / GXSetChanMatColor (0x800BA5BC)
  are called only by GXInit (0x800B6724: ambient black, material white), the
  particle draw (0x8016AB94 / 0x8016E814, which multiplies the particle
  colour by the ambient LObj) and HSD's dead channel cache. No raw XF write
  to 0x100A was found either.
* So the code does not answer "x 0.5"; it raises two open points: the room
  ambient may never reach lit materials (black register), and local lights
  may be unattenuated. Harness probes (`Gfx.override.gxAmb`, `gxAttn`,
  `GfxTone.probeLights`; not settings) render each reading; the defaults are
  unchanged (round 3's ambient x 1 with the GX k / a terms) until a capture
  of the real game settles it.

### The texture agent's maps

The texture agent (`src/colosseum/tex`) patches the next-gen variant by text
(normal map, roughness -> gloss, AO). Round 4 adds a guarded hook on our
side: when the compiled variant carries its `texMapOn` uniform, Gfx puts
`#define NG_TEXPBR 1` in front (`GfxTone.texPbrDefine`), and the variant's
own `#ifdef NG_TEXPBR` blocks then use the baked roughness / metal for the
room-light specular and the PHYSICAL Fresnel too. **ENHANCED TEXTURE MAPS**
(new row, default ON) sets `TexEnhance.active` each frame (no edit of their
files); with it OFF their binder sends texMapOn = 0. The anchor lines their
patch needs are kept (checked by tests/colosseum_gfx4_test.lua).

### Hook lines

None added in shared files this round. Edited only the graphics files
(Gfx, GfxPost, GfxShaders, GfxSettings) and added GfxTone + the test.

### Measured (RTX 3060, v-sync off, no cap, 180 frames; minimum of two runs
per cell: other agents' LOVE processes shared the GPU)

| 720p | M1_out | M1_pc_1F | D1_labo_B1 | S1_out | M2_out | battle |
|---|---|---|---|---|---|---|
| r36 | 3.58 | 2.94 | 3.26 | 2.62 | 3.98 | 3.99 |
| LOW | 3.08 | 2.92 | 3.45 | 2.74 | 3.13 | 4.43 |
| MEDIUM | 3.91 | 2.93 | 3.42 | 2.93 | 3.25 | 4.19 |
| HIGH | 5.73 | 3.73 | 4.76 | 3.56 | 5.28 | 5.36 |
| HIGH + NG, round-3 highlights, no guard | 6.95 | 4.15 | 5.61 | 3.55 | 6.51 | 6.23 |
| HIGH + NG round 4 | 6.81 | 4.17 | 5.36 | 3.50 | 6.52 | 6.33 |

| 1080p | M1_out | M1_pc_1F | D1_labo_B1 | S1_out | M2_out | battle |
|---|---|---|---|---|---|---|
| r36 | 3.57 | 2.76 | 3.06 | 2.14 | 3.95 | 3.39 |
| LOW | 3.26 | 3.00 | 3.18 | 2.49 | 3.24 | 3.75 |
| MEDIUM | 4.23 | 3.08 | 3.25 | 2.64 | 3.46 | 3.67 |
| HIGH | 6.08 | 3.76 | 4.11 | 3.29 | 5.64 | 4.70 |
| HIGH + NG, round-3 highlights, no guard | 7.40 | 4.28 | 5.25 | 3.47 | 7.26 | 4.63 |
| HIGH + NG round 4 | 7.12 | 4.67 | 4.98 | 3.69 | 7.23 | 5.21 |

Per pass (GPU-synced, M1_out, 720p / 1080p): shadow 2.25 / 2.86, SSAO 0.28 /
0.61, SSR 0.35 / 1.21, env 0.18 / 0.33, composite 0.11 / 0.34, TAA 0.14 /
0.39, guard 0.11 / 0.26, bloom 0.25 / 0.49, tone map 0.09 / 0.20. The
PHYSICAL highlights cost nothing measurable (scene pass within noise).
60 fps holds everywhere with a wide margin.

Phone: no device or emulator (adb found, `adb devices` empty, no emulator /
AVD installed). The JIT-off, Android-faked harness at 1280 x 720: round-36
phone path 5.62 / 3.68 / 3.23 / 4.95 ms (M1_out / M1_pc_1F / D1_garage_B2_1 /
battle), LOW 4.19 / 3.85 / 3.74 / 5.47 - the round-3 pattern; every round-4
change is next-gen only, so LOW is untouched.

Kit: `G:/Gen2Recomped/scratch_claude/colosseum/gfx4` (NOTES.txt).

## Round 5: what remains

1. The ambient register in the live GS path: a capture (Dolphin) of a lit
   room to decide between the three readings (ambient x 1 / black register /
   attenuation off); then make it the default.
2. The texture agent's AO map stacks with SSAO; balance them (SSAO lower
   where an AO map exists).
3. The rest of round 4's list: native 163's cry, LightAnim tracks 12 / 20 /
   22, props' motion vectors, the particles' TEV colour combine, next-gen on
   the menus' 3D pictures, a real Android run.

## Texture round 1: ENHANCED TEXTURES (2026-12-13)

The player can turn the game's textures into larger ones with PBR maps, on
their own machine, from their own disc. Nothing is shipped. Every file goes
to the player's cache, or to a folder they pick. The repo holds only code
and the network weights.

### Where it lives

| file | what |
| --- | --- |
| `src/colosseum/tex/TexEnhance.lua` | the pipeline, the batch job, the run-time loading, the shader patch, the OPTIONS row |
| `src/colosseum/tex/TexEnhanceNet.lua` | the built-in CNN as GLSL passes |
| `src/colosseum/tex/TexEnhanceWeights.lua` | the network weights (code constants) and their BSD-3 notice |
| `src/colosseum/tex/TexEnhanceShaders.lua` | the pre-process, PBR and variant-patch shaders |
| `src/colosseum/tex/TexEnhanceStore.lua` | the settings (`colosseum_tex.lua`), the index, the cache and folder backends |
| `src/colosseum/tex/TexEnhanceExternal.lua` | the optional Real-ESRGAN tool: the runner and the pinned download |
| `src/ui/colosseum/TexEnhanceScreen.lua` | the ENHANCE TEXTURES screen and the launcher integration |
| `tests/colosseum_tex1_test.lua` | the checks (invented data only) |

Hook lines (all marked `-- tex`, one line each):

| file | what |
| --- | --- |
| `src/colosseum/ColosseumRuntime.lua` | `TexEnhance.install(self)` after the gfx install |
| `src/ui/colosseum/GfxOptions.lua` | `TexEnhance.optionRows(rows, O)` at the end of the GRAPHICS page |
| `src/import/RomImporter.lua` | `TexEnhanceScreen.launcherRows` at the end of `_settingsRows` |
| `src/import/RomImporter.lua` | the `coloTex` action at the top of `_settingsAction` |

Run-time wraps (no file edits):

* `TexCache._load` loads the enhanced albedo when there is one.
* `TexCache.release` also frees the maps.
* `GfxShaders.variant` patches the variant's text to read the maps. If a
  pattern is missing, the variant is left exactly as the graphics code made
  it, and `TexEnhance.patchStatus` says why.
* `Mesh:setTexture` (the Mesh type's method) binds the part's maps when the
  current shader has `texMapOn`.
* The launcher's draw and input methods hand off to the screen while it is
  open.

### The network (built-in upscale)

* **realesr-animevideov3** from Real-ESRGAN
  (https://github.com/xinntao/Real-ESRGAN).
  * Licence: **BSD 3-Clause**, Copyright (c) 2021, Xintao Wang. The full
    notice is in the weights file.
  * Taken from the released model as converted for
    realesrgan-ncnn-vulkan v0.2.5.0. That is the player-approved copy on
    this PC, not downloaded by the code.
  * The x2, x3 and x4 model files hold the same weights.
* **Architecture: SRVGGNetCompact.**
  * conv 3→64, then 16 × conv 64→64, then conv 64→48. Every layer but the
    last has a per-channel PReLU.
  * Pixel shuffle ×4, plus the nearest-upscaled input.
  * 619,200 weights, 1,136 biases and 1,088 slopes. That is 1.25 MB as
    fp16 + fp32, and 1.6 MB of base64 in the Lua file.
  * 619,200 multiply-adds per source pixel.
* **As shaders.**
  * Activations live in two rgba16f array canvases (16 layers = 64
    channels). Weights are a 576 × 284 rgba32f image of mat4 columns.
  * 8 output blocks per pass through MRT (4 where the GPU has fewer draw
    buffers).
  * Tiles are 192 px, with a 10 px margin taken from the texture's own wrap
    mode. Repeating textures come back seamless.
  * 2x is the 4x result halved with ncnn's bicubic (A = -0.75). The
    realesrgan-ncnn-vulkan x2 model does the same.
* **Checked against the tool**, on an invented 64 × 48 image:
  * x4 interior: PSNR 50.8 dB, max difference 5/255.
  * x2 interior: PSNR 50.5 dB.
  * The edges differ on purpose: the tool zero-pads at the image edge, while
    this port extends the image by its wrap mode.

### Each step, and what is approximate

1. **Decode and pre-process** (rgba16f all the way):
   * BLEED: see-through texels take the colour of their opaque neighbours,
     6 passes, so no dark fringe reaches the network.
   * DEBLOCK (CMPR only): a weak filter across the 4×4 block borders where
     the step is small, as video codecs do it.
   * DEBAND: a 5×5 range filter at the format's quantisation step (I4 1/15,
     C4 1/20, C8 1/48, RGB565 1/31, CMPR 1/40).
   * DE-LIGHT: frequency separation. The log-luminance is blurred wide and
     edge-aware (a separable cross-bilateral filter, radius about a sixth of
     the texture). The colour is multiplied by (mean / blur)^k, with the
     gain clamped to ±0.55 stops.
     * k depends on the material: lit 0.6, baked rooms 0.35, characters
       0.3, metal 0.2. Effects, reflection maps and smooth-alpha textures
       get 0.
     * **Approximate.** There is no lighting model behind it; it only takes
       the low-frequency part of the painted shading away.
2. **Upscale.**
   * RGB goes through the network.
   * Alpha is upscaled separately with Catmull-Rom. Cut-outs (binary alpha)
     are re-sharpened to an edge one source texel wide, so there are no
     halos.
3. **PBR maps**, from the upscaled albedo. At 4x the maps stay at 2x.
   * Height: a band-pass stack of the luminance pyramid (6 levels), each
     band clamped, with saturated colour edges damped.
   * Normal: Sobel at two scales.
   * AO: the height's coarser levels above the texel.
   * Roughness: a base from the material kind, read from every cached
     model's materials:
     * metal (sphere / environment-mapped) 0.3
     * characters 0.6
     * lit 0.65
     * baked 0.75
     
     It is then refined by brightness, saturation and fine detail.
   * Metal comes from the kind.
   * A procedural tileable detail normal map (256², value noise, made here)
     is optional.
   * **Approximate.** The height is a guess from brightness, and the disc
     has no real normal maps.
4. **Engine.**
   * The albedo is RGBA8 (sRGB) with mipmaps. The maps are loaded `linear`
     with mipmaps. Gfx's own wrapper applies FILTERING and ANISOTROPY to
     the albedo; the maps get `Gfx.filterImage`.
   * The variant patch:
     * the normal map through a cotangent frame from screen derivatives
       (the vertex data has no tangents);
     * the brightness bump is skipped where maps exist;
     * the gloss is mixed towards 1 - roughness;
     * AO multiplies the colour.
   * Everything else (shadows, lights, SSR) is the graphics code's own.

### Storage, settings, the screen

* **Layout:** `<root>/enhanced/index.lua` holds
  `{ version, scale, method, entries[hash] = { w, h, ow, oh, mw, mh, kind, alpha, scale, bytes, maps } }`.
  The PNGs are `enhanced/t/<hash>.a.png`, `.n.png` (normal + height) and
  `.m.png` (AO / roughness / metal).
  * The key is the import's own texture hash, a digest of the texture bytes
    and palette.
  * A new scale or method replaces the set.
  * A cancelled run keeps what it finished and resumes from there.
* **Where it can live:**
  * `<root>` is the cache's `colosseum/` folder: the save folder, the
    portable folder, or the launcher's custom data folder (CacheFs).
  * Or any absolute folder the player types, written and read with io.*.
    That works on desktops, and on Android only for folders the app may
    write.
  * love.filesystem itself writes only inside the save folder, which is why
    the other folder goes through io.
* **Settings:** `colosseum_tex.lua` in the save folder.
  * ENHANCED TEXTURES on / off: in the screen, and in OPTIONS > GRAPHICS.
    The LOW preset and TEXTURE SIZE HALF keep the originals.
  * Also: SCALE, QUALITY, EXTERNAL MODEL, DE-LIGHT, PBR MAPS, DETAIL MAP,
    STORE IN / FOLDER, TOOL PATH.
* **The screen** (launcher > settings > POKEMON COLOSSEUM: TEXTURES >
  ENHANCE TEXTURES):
  * the size on disk and the location;
  * the estimate (count, MB, time) in the rows and again in the START
    confirmation;
  * a progress bar with time left, and CANCEL;
  * REMOVE ENHANCED TEXTURES;
  * the external tool rows.
* **PNG encoding** runs in 3 LOVE threads. The GPU passes and readbacks stay
  on the main thread, in 40 ms steps, so the launcher keeps drawing.

### The external tool (optional)

* **Runner:**
  * The pre-processed textures go out as PNGs (alpha 1, with an 8 px margin
    from the texture's own wrap) to `<root>/enhanced/ext_tmp/in`.
  * The tool runs once per 48 textures, in a LOVE thread:
    `-n <model> -s 4 -m <exe dir>/models -f png`.
  * The results are cropped, halved for 2x, and go through the same alpha
    and PBR steps.
* **Download**, only after a confirm that shows the size, the source and the
  licence (with a link to the licence text):
  * Windows pins
    `https://github.com/xinntao/Real-ESRGAN/releases/download/v0.2.5.0/realesrgan-ncnn-vulkan-20220424-windows.zip`,
    45,474,481 bytes, SHA-256
    `abc02804e17982a3be33675e4d471e91ea374e65b70167abc09e31acb412802d`.
  * macOS and Ubuntu have their URLs, but no hash is pinned yet, so they
    show as "not available yet". Phones are not offered (no build exists).
  * curl (the launcher's transport) runs in a thread, in 4 MB ranged chunks:
    progress, cancel between chunks, resume from the partial file, 3 tries
    per chunk. A server that ignores ranges is taken whole.
  * The SHA-256 of the whole file must match. If it does not, the file is
    deleted and nothing is unpacked or run.
  * Unpacking uses LOVE's own zip mount into `<save>/tools/realesrgan/`.
    On Unix the tool is then marked executable.
  * REMOVE TOOL deletes it again. The screen shows the tool's size.

### Measured (RTX 3060, LOVE 11.5, the USA disc's 5,226 cached textures)

Whole disc, built-in network:

* 4,731 textures were enhanced.
* 495 were kept as they are: under 8 px, or a single colour.
* PNG encoding runs in 3 threads.

| | time | on disk |
| --- | --- | --- |
| 2x | 482 s (8.0 min) | 1,813 MB: albedo 691, normal + height 778, AO / roughness / metal 344 |
| 4x | 585 s (9.8 min) | 2,575 MB (maps at 2x) |

* **Per texture** (GPU passes and readback, 2x): median 16 ms, mean 71 ms,
  max 2.0 s (a 1024² atlas).
* **The network alone:** a 256² texture to 1024² takes 0.10 s, about
  4 × 10^11 multiply-adds a second.
* **Calibration:** the screen's estimate uses these measurements. It is
  within about 5 % for disk and about 15 % for time.

The 116 textures the comparison spots use, through the same pipeline:

| path | total | the tool itself | on disk |
| --- | --- | --- | --- |
| built-in 2x | 20.5 s | - | 61 MB |
| built-in 4x | 21.5 s | - | 87 MB |
| external realesr-animevideov3 (2x) | 16.4 s | 8.3 s | 63 MB |
| external realesrgan-x4plus-anime (4x) | 30.9 s | 23.7 s | 63 MB |
| external realesrgan-x4plus (4x) | 80.3 s | 72.2 s | 89 MB |

About 5 s of each total is the material scan over all 1,151 models.

The external animevideov3 is the same network as the built-in one, so the
two give the same pictures; the tool is a little faster. x4plus keeps
photographic grain and invents crisp detail. For the whole disc that is
about an hour, extrapolated from 1.3 µs per 4x pixel, against 8 minutes
built-in.

How the paths look, from the shots and the texel crops:

* **Walls and floors.** x4plus keeps the stone and concrete grain and makes
  the sharpest edges. The animevideov3 paths (built-in and external) give
  clean edges and a smoother, slightly painted surface. x4plus-anime
  flattens the grain the most.
* **Characters, faces and text-like detail** (the eyes on face textures,
  the P.C. sign):
  * The animevideov3 paths and x4plus-anime are the cleanest: crisp lines,
    no ringing.
  * x4plus adds slightly over-sharpened outlines on painted lines.
* **Phones.** No real-device run was made. The network needs GLES 3
  (array canvases, MRT, rgba16f). It runs in 192 px tiles, so memory stays
  under about 30 MB.
* **VRAM.** An enhanced room's textures take about 4 times (2x) or 16 times
  (4x) the original memory, plus the maps. LOW keeps the originals.

### Kit

`G:/Gen2Recomped/scratch_claude/colosseum/tex1` (see NOTES.txt there).

## Graphics round 5: surface maps that show (2026-12-14)

The report: "the PBR maps don't seem to be working - the bricks aren't
raised" (Phenac plaza, `M1_out`). New files `render/gfx/GfxSurface.lua`
(the shader patch, the binder, the debug views) and
`render/gfx/GfxHeight.lua` (run-time height maps); test
`tests/colosseum_gfx5_test.lua` (92 checks, invented data). No file of the
texture agent's was edited.

### What was wrong (checked end to end with the new debug views)

1. **Bound, but sampled with CLAMP.** The texture agent's binder hands the
   normal / ORM maps over with LOVE's default wrap. The albedo repeats
   (CmdlMesh sets the part's GX wrap on it), so on every tiled surface each
   repeat after the first read the maps' edge texels: a constant normal.
   MAPS BOUND showed the maps were bound for 79 of 111 draws in M1_out.
2. **The cotangent frame is mirrored.** Their patch builds the frame from
   screen derivatives (Schuler's method) without the sign of the
   determinant. Drawn into a canvas (flipY) the determinant is negative on
   every pixel (FRAME SIGN view: all red), so both tangents point the wrong
   way and the relief is lit from the opposite side.
3. **The height is upside down on bricks.** The bake turns brightness into
   height. On the disc's brick, tile and paving textures the mortar is
   lighter than the bricks, so the mortar came out as raised ridges and the
   bricks as dips (visible in the "maps off" and "round 4" crops: white
   ridges along the joints). Points 2 and 3 partly cancelled each other,
   which is why round 4 looked "nearly the same".
4. **Weak response on baked surfaces.** Most town surfaces are baked
   (vertex-lit, no GX light channel). The next-gen path re-lit them by
   0.5 x N.L only, so a tilted normal moved the colour a few percent. With
   a high sun, N.L barely changes at all.
5. **The AO stacked.** Their AO map (coarse height levels) multiplied the
   colour and SSAO multiplied it again: the smudges on the lab walls.

sRGB / linear: the app does not run gamma-correct, so the maps' `linear`
flag changes nothing and the values are read as stored. Mips: their maps and
ours have mipmaps with Gfx's trilinear / anisotropic filter.

### What round 5 does

* **Run-time height maps (GfxHeight, SURFACE MAPS = RUN TIME, default).**
  Built on the GPU from the bound texture (enhanced or original), at the
  start of a frame, 6 ms per frame budget, kept per image and released with
  the texture cache. Grey-scale morphology finds THIN LINES of either
  polarity (white top-hat for light mortar, black top-hat for dark mortar and
  outlines) at 1.5 and 3 original texels, divided by the local range and
  gated by an absolute contrast; a line-support pass keeps a groove only
  where it continues on both sides along one of four directions (mortar,
  junctions, cracks stay; specks and stains go); 10 % of the luminance's own
  detail on top; a half-texel bevel blur; the slope by central differences.
  Output rg = slope x 4, a = height. Originals are worked on at 2x with a
  higher contrast gate (their block noise). M1_out: 7 maps, 25.6 MB (enhanced
  2x; originals worked at 2x: 25.8 MB), 25 - 50 ms of build time spread over
  the first frames (6 ms a frame at most). **Approximate**: a thin-line classifier, not geometry.
* **The surface normal through a correct frame.** The gradients of u and v
  on the surface are solved from the screen derivatives and divided by the
  determinant; the normal is N - depth x (slope_u T_u + slope_v T_v)
  (surface gradient), the depth in texels being SURFACE DEPTH x 2 original
  texels. Room / stage / prop draws only; characters keep the texture
  agent's normals (their frame sign is fixed by a guarded text patch,
  `ngSurfFix`; ROUND 4 keeps it as it was).
* **PARALLAX OCCLUSION MAPPING** (PARALLAX row): a linear march of 8 - 24
  steps (PARALLAX STEPS) through the height map along the view ray, with
  the hit refined between the last two samples; the offset is limited to
  three times the depth, faded out where a map texel is smaller than about
  a quarter of a pixel, beyond 1200 - 2200 units and at grazing angles
  (silhouettes are never changed: POM cannot move them).
* **SELF-SHADOW** (PARALLAX + SELF-SHADOW): from the hit point a second
  march towards the key light / sun in the height map; occluded texels lose
  up to 80 % of the key light (room-lit surfaces: the key's diffuse and its
  highlight; baked surfaces: through the relief).
* **CONTACT AO** from the height: the height against its own blurred mip.
* **BAKED SURFACE RELIEF**: baked surfaces get the game's colour times
  (0.45 + 0.55 Nmap.L x self-shadow) / (0.45 + 0.55 Nflat.L), clamped to
  0.45 - 1.6. L is the key light / sun with its elevation held at 45 degrees
  or lower (a sun at the zenith shows no relief); the mean colour stays the
  game's.
* **SURFACE AO + SSAO = MIN + MULTI-BOUNCE** (default): the material AO (the
  store's AO at half strength, min'd with the contact AO) goes to a third
  render target (rgba8, white); the composite takes min(SSAO, material AO)
  and applies Jimenez's multi-bounce fit with the surface colour, so the two
  never multiply. With SSAO off the same min + multi-bounce is done in the
  scene pass. MULTIPLY keeps round 4.
* **The texture agent's maps**: ENHANCED STORE uses their normal + height
  through the round-5 path (wrap, frame, relief, parallax); their roughness
  and metal are read in every mode. ROUND 4 (AS BAKED) is round 4 exactly
  (their patch, clamp wrap, mirrored frame, multiplied AO). OFF turns all
  maps off.
* **SURFACE DEBUG VIEW**: NORMALS, HEIGHT, MATERIAL AO, ROUGHNESS, MAPS BOUND
  (R = store maps, G = surface map, B = room-lit), PARALLAX OFFSET (R, G =
  fade), SELF-SHADOW, RELIEF, SLOPE, FRAME SIGN.

### New rows (NEXT-GEN, personal; LOW / MEDIUM / HIGH unchanged)

| row | values (default first in bold) |
| --- | --- |
| SURFACE MAPS | OFF / ROUND 4 (AS BAKED) / ENHANCED STORE / **RUN TIME (GROOVE-AWARE)** |
| PARALLAX | OFF / PARALLAX / **PARALLAX + SELF-SHADOW** |
| SURFACE DEPTH | 50 / **100** / 150 / 200 % |
| PARALLAX STEPS | 8 / **12** / 16 / 24 (self-shadow 6, 8 from 16) |
| BAKED SURFACE RELIEF | OFF / **ON** |
| SURFACE AO + SSAO | MULTIPLY (ROUND 4) / **MIN + MULTI-BOUNCE** |
| SURFACE DEBUG VIEW | **OFF** / 10 views |

### Hook lines

None in shared files. In the graphics files: `Gfx.lua` (variant: GfxSurface
patch after the texture agent's + key `|o`; sendFrame; bind: frame state,
the aux target, queued map builds; CM.draw: `st.drawEnv`, the aux canvas;
TE.active also off with SURFACE MAPS OFF; install: the binder),
`GfxShaders.lua` (`ngAux`, the aux entry, COMPOSITE2 min + multi-bounce),
`GfxPost.lua` (aux into the composite, debug view `aux`), `GfxSettings.lua`
(rows). The texture agent's four anchor lines are untouched (gfx4 and gfx5
tests check them); our patch runs on their output and every anchor is
optional (GfxSurface.status).

### Measured (RTX 3060, v-sync off, no cap, 180 frames; scene = the GPU-synced 3D pass)

Frame average, ms (HIGH + next-gen; "off" = no maps at all):

| 720p | M1_out | lab B1 | PC 1F | battle 22 |
| --- | --- | --- | --- | --- |
| LOW | 3.01 | 2.95 | 2.82 | 3.22 |
| HIGH | 5.74 | 3.93 | 3.72 | 4.16 |
| NG, maps off | 6.78 | 4.43 | 4.03 | 4.92 |
| NG, round 4 | 7.10 | 4.77 | 4.24 | 4.64 |
| NG, round-5 normals | 7.20 | 4.83 | 4.19 | 5.26 |
| + parallax | 7.43 | 4.77 | 4.32 | 4.87 |
| + self-shadow (default) | 7.21 | 4.58 | 4.35 | 4.80 |
| + 24 steps | 7.34 | 4.50 | 4.27 | 5.15 |

| 1080p | M1_out | lab B1 | PC 1F | battle 22 |
| --- | --- | --- | --- | --- |
| LOW | 3.17 | 2.97 | 3.05 | 3.35 |
| HIGH | 5.86 | 4.01 | 3.40 | 4.33 |
| NG, maps off | 6.78 | 4.45 | 4.20 | 4.61 |
| NG, round 4 | 6.58 | 4.50 | 4.20 | 4.51 |
| NG, round-5 normals | 7.19 | 4.84 | 4.29 | 5.10 |
| + parallax | 7.17 | 4.69 | 4.23 | 4.78 |
| + self-shadow (default) | 7.07 | 4.53 | 4.07 | 4.42 |
| + 24 steps | 7.99 | 4.56 | 4.18 | 5.08 |

Scene pass (GPU-synced) per effect, from the same runs (noise about 0.3 ms):

| | 720p M1_out / lab / PC / battle | 1080p M1_out / lab / PC / battle |
| --- | --- | --- |
| round-5 normals vs round 4 | -0.43 / +0.14 / +0.14 / +0.15 | +0.29 / +0.28 / +0.27 / +0.14 |
| parallax (12 steps) | +0.57 / +0.13 / +0.35 / +1.0 | +0.12 / +0.19 / +0.71 / +1.5 |
| self-shadow | -0.06 / +0.14 / +0.18 / -0.6 | -0.02 / +0.13 / +0.16 / -0.6 |
| 24 steps vs 12 | +0.16 / +0.38 / +0.23 / +0.48 | +1.22 / +0.56 / +0.66 / +0.65 |
| AO min in the composite | composite 0.09 -> 0.10 | 0.13 -> 0.13 |

All of round 5 together: about +0.3 - 1.1 ms of scene time at 1080p; the
frame stays under 8 ms (above 120 fps). The battle rows wander most (the
battle camera's idle motion).

Phone path (JIT off, Android faked, 1280 x 720, LOW): M1_out 3.30, PC 3.04,
garage 3.11, battle 4.27 ms (round 4: 4.19 / 3.85 / 3.74 / 5.47 on the same
harness, other agents' load differs). Nothing of round 5 runs below next-gen.

### For the texture agent's next bake (proposals; nothing of theirs was changed)

1. Height: replace brightness with a polarity-independent groove measure
   (white + black top-hat at 1.5 / 3 original texels, divided by the local
   range, with line support) - GfxHeight's passes can be lifted as they are.
2. Store the slope (or a 16-bit height): 8-bit height + Sobel quantises.
3. Wrap: set the maps' wrap to the albedo's (or bind them through our binder).
4. Cotangent frame: multiply the tangents by sign(det) (or drop their normal
   block and use ours: their maps go through `ngSurfMap` in ENHANCED STORE).
5. AO: keep only the high-frequency (cavity) part; the coarse levels
   duplicate SSAO.
6. `kind`: the brick atlas 05295481... is tagged `char` though M1_out's
   room uses it; take the kind from room use first.

### Kit

`G:/Gen2Recomped/scratch_claude/colosseum/gfx5` (NOTES.txt): fh/steps_surf.lua
(SPOTS / CONFIGS off, r4, r5n, r5p, r5s, st5s / DEBUG views / timing),
py/cmpgrid.py (labelled grids and zoom crops), shots/full_*.png,
zoom_*.png, debug_views_def.png, zoom_orig_*.png (originals, no enhanced
store).

## Round 6: what remains

1. Run-time maps: a per-texture polarity / "is this a tiled surface" vote
   (signs, painted lines on props also become grooves), a denoise pass for
   CMPR originals, a disk cache of the built maps (rebuilt each room now).
2. Self-shadow is faint under a high sun: a stronger relief light option,
   or the room's second light for the self-shadow.
3. POM on characters' clothing seams (needs a material class), POM depth
   written to the depth buffer (contact with props, SSAO / SSR see the
   relief).
4. Round 4's list: the ambient register capture (Dolphin), native 163's
   cry, LightAnim tracks 12 / 20 / 22, props' motion vectors, particles' TEV
   combine, next-gen on the menus' 3D pictures, a real Android run.

## Graphics round 6: material kinds, water, parallax depth (2026-12-14)

New files: `render/gfx/GfxMatClass.lua` (material kinds), `render/gfx/GfxPbr6.lua`
(the variant patch after GfxSurface's), `render/gfx/GfxMapCache.lua` (disk cache of
run-time surface maps); test `tests/colosseum_gfx6_test.lua` (112 checks, invented
data). Edited only graphics files (Gfx, GfxSurface, GfxHeight, GfxSettings,
GfxOptions). No hook lines in shared files; run-time wraps added: `CmdlMesh.load`
(tags the model's file), `TexCache.get` (texture hash of each image). The texture
agent's anchors are untouched (gfx4 / gfx5 tests still pass). No cacheVersion bump.

### What it does

* **Material kinds** (MATERIALS = PER MATERIAL KIND). Each drawn part gets a kind
  from what the disc data says about it: people vs POKeMON (draws with a light set;
  POKeMON = the files the cache index lists under `pokemon`), the part's GX flags
  (sphere / env map = metal; see-through with alpha < 0.92, a blue tint and a
  repeating texture = water; a light grey pane = glass), a 16 x 16 GPU reduction of
  the texture (hue, saturation, brightness: wood; sandy + "not tiled" vote =
  ground), and the room (grey textures in `*labo*` / `*garage*` rooms = metal
  panels). Kinds set roughness, metalness, highlight strength, sheen, how much
  surface-map normal they take, whether parallax / baked relief apply, and their
  reflectivity (`GfxMatClass.KIND`). Metal reflections are scaled by the albedo's
  brightness (a black groove in a metal floor stays black). POKeMON are capped at
  gloss 0.32, no metal, faint sheen (never plastic).
* **Water** (WATER = AS PAINTED / RIPPLES / RIPPLES + REFLECTIONS). Five
  directional waves in texel space, animated, each faded out where it is smaller
  than ~3 pixels; the water writes its own depth and a full-alpha normal /
  reflectivity so the SSR ray march starts on the water (screen space only).
* **Characters** (CHARACTER DETAIL = OFF / NORMALS / NORMALS + SHEEN). A DETAIL
  run-time map (luminance detail only, no grooves) on people and POKeMON: normal
  detail, never parallax or relief; cloth sheen at grazing angles in its own colour,
  a soft wrap of the key light on skin (off while CHARACTER SHADING is on).
* **Run-time maps** (GfxHeight): MAP DENOISE (an edge-aware 5 x 5 bilateral on
  original textures before the morphology), MAP POLARITY VOTE (white / black
  top-hat sums over the texture: a 1.5 x winner damps the other polarity to 35 %;
  groove share outside 1.2 - 55 % = not a tiled surface: half normal, no parallax),
  maps rebuilt automatically when the vote / denoise settings change.
* **Disk cache** (SURFACE MAP CACHE = OFF / ON / CLEAR NOW):
  `<cache>/colosseum/gfxmaps/<texture hash>_<w>x<h>_<kind+flags>_<version>.png` +
  `index.lua`; PNG encode / decode in one LOVE thread. The row shows maps and MB.
  Phenac + lab + PC + battle 22: 61 maps, 11.2 MB.
* **Parallax depth** (PARALLAX DEPTH = WRITTEN TO DEPTH): the POM hit point's depth
  goes to `gl_FragDepth` (variant `|z`, `#define NG_POMZ`), so SSAO, SSR and contact
  see the grooves. See-through parts and strips under 32 texels (trims / lines laid
  over a floor) keep their surface depth - with it, the lab floor's black lines
  (an 8 x 256 strip texture) failed the depth test against the floor.
* **Relief light** (RELIEF LIGHT = KEY (ROUND 5) / STRONG / ROOM SUN): STRONG holds
  the light at 30 degrees or lower and raises the relief ratio to the power 1.7
  (clamp 0.3 - 2.0); ROOM SUN uses the room's own directional light (unlifted) when
  the room has one. The self-shadow march uses the same light.
* **Debug views** added: MATERIAL KIND, MAP VOTE (R light, G tiled, B dark),
  PARALLAX DEPTH.

### Measured (RTX 3060, v-sync off, no cap, 180 frames; other agents' LOVE processes
shared the GPU - noise about +-1.5 ms; the GPU-synced per-pass profile carried ~2 ms of
sync overhead per pass at 720p this run, so per-pass numbers are not comparable with
round 5's)

Frame average ms, M1_out / lab B1 / PC 1F / battle 22:

| | 720p | 1080p |
| --- | --- | --- |
| LOW | 3.20 / 4.05 / 4.55 / 5.47 | 3.70 / 3.60 / 3.35 / 4.49 |
| HIGH | 6.72 / 6.59 / 5.69 / 6.67 | 7.64 / 5.29 / 4.75 / 4.67 |
| NG round 5 | 8.99 / 8.54 / 7.37 / 8.13 | 9.63 / 6.55 / 4.91 / 5.35 |
| NG round 6 (defaults) | 8.35 / 8.09 / 6.88 / 7.46 | 8.80 / 5.90 / 4.81 / 5.33 |
| - MATERIALS off | 7.96 / 10.32 / 7.14 / 8.92 | 9.16 / 5.81 / 4.63 / 5.33 |
| - WATER off | 7.91 / 9.44 / 8.05 / 10.67 | 10.29 / 6.00 / 4.81 / 6.27 |
| - CHARACTER DETAIL off | 7.23 / 8.84 / 8.02 / 7.72 | 8.31 / 5.80 / 4.47 / 5.67 |
| - RELIEF LIGHT key | 7.65 / 7.73 / 7.36 / 9.88 | 8.23 / 5.71 / 4.78 / 5.25 |
| - PARALLAX DEPTH off | 8.77 / 11.72 / 10.48 / 9.76 | 9.27 / 6.47 / 4.67 / 5.33 |
| - map cache off (rebuild) | 14.49 / 11.80 / 7.63 / 10.59 | 12.28 / 5.74 / 4.54 / 5.60 |

No single round-6 effect is above the noise; round 6 as a whole is at or below
round 5. Everything stays under 12 ms (above 80 fps). Map building (cache off)
costs the first frames of a room (6 ms a frame budget); with the cache the maps load
in a thread. The CHARACTER DETAIL maps add ~36 maps on M1_out (people's textures).

Phone path (JIT off, Android faked, 1280 x 720, LOW, gfx6/logs/phone720.log):
round-36 path 6.01 / 3.62 / 4.10 / 5.33, LOW 4.70 / 4.44 / 4.16 / 6.98 ms
(M1_out / PC / garage / battle). Round 6 adds nothing to the LOW path except four
table writes per model draw and one wrapper call per texture load.

### Approximations (plainly)

Kinds are classified from flags and colour statistics, not material data; atlases
that mix kinds take one kind. Water ripples are procedural waves, not a simulation;
its reflections are screen-space (only what is on screen). Parallax depth is the POM
hit of a height map guessed from the texture. Character normal detail is luminance
detail, not sculpted normals.

### Kit

`G:/Gen2Recomped/scratch_claude/colosseum/gfx6` (NOTES.txt): fh/steps_surf6.lua
(configs off / r5 / r6 / r6nc + overrides, ANIM, GVIEW, VOTES, PARTS), timing.sh,
py/fin.py; shots gfx6_cmp_<spot>.png (maps off / round 5 / round 6 for def, pool,
lab, gar, pc, chr, mon, bfl) and gfx6_debug_views.png.

## Round 7: what remains

1. A capture of the real game (Dolphin) for water / metal looks and the ambient
   register question (round 4).
2. Kinds per texel inside atlases (the Phenac brick atlas also holds sand); a
   glass kind for the Pokemon Center doors checked against the game.
3. The battle stage floors show little relief (smooth textures): a stage-floor
   detail pass.
4. Parallax depth on opaque coplanar decals larger than 32 texels (none seen yet).
5. Round 4's list: native 163's cry, LightAnim tracks 12 / 20 / 22, props' motion
   vectors, particles' TEV combine, next-gen on the menus' 3D pictures, a real
   Android run.

## Texture round 2: maps that agree with the graphics code (2026-12-14)

Adopts graphics round 5's proposals in the bake, makes ENHANCED STORE a real
option, runs on GLES 3, and adds a light budget, a disk-space prompt, a full
REMOVE and an in-game per-room preview. No file of the graphics agent's was
edited; the `-- tex` hook lines are the same four as round 1.

### Files

| file | what |
| --- | --- |
| `src/colosseum/tex/TexEnhanceBake.lua` | NEW: the round-2 map bake (shaders + decisions) |
| `src/colosseum/tex/TexEnhanceDisk.lua` | NEW: free space, drives, folder listing (FFI, windowless) |
| `src/colosseum/tex/TexEnhance.lua` | kind from use, plan, budgets, phone estimate, preview, wrap / frame fix in the binder |
| `src/colosseum/tex/TexEnhanceShaders.lua` | the variant patch: `texFrameFix` (sign of the determinant) |
| `src/colosseum/tex/TexEnhanceNet.lua` | GLSL 3 pragma + constant-index outputs (GLES 3), per-tile push / yield |
| `src/colosseum/tex/TexEnhanceStore.lua` | VERSION 2, `budget` setting, `rawIndex`, REMOVE of any version + sweep |
| `src/ui/colosseum/TexEnhanceScreen.lua` | WORK BUDGET, FREE THERE, TIME BY GPU, low-space prompt, PAUSE, old-store REMOVE |
| `tests/colosseum_tex2_test.lua` | 65 checks, invented data |

### The bake (each step; what is approximate)

1. Luminance, saturation and the alpha mask at the map size (2x original).
2. Grey-scale morphology at 1.5 and 3 original texels (GfxHeight's passes, in rgba16f).
3. WHITE top-hat (thin light lines: light mortar) and BLACK top-hat (dark
   mortar, panel seams, cracks), each over the local range and gated - kept
   apart.
4. Line support for each (the line goes on at both sides in one of four directions).
5. Statistics by a mip reduction (one 1x1 readback): white / black line
   support, saturation, local contrast, blueness, greyness.
6. POLARITY VOTE per texture: white only / black only when one has 1.6x the
   other's support, otherwise a LOCAL vote over about 16 original texels
   (the line support's mip) - atlases mix both (M1_out's brick atlas: light
   mortar on the bricks, dark gaps between the cobbles).
7. Height in 16-bit float: 1 - depth x groove + 10 % fine detail, bevel blur.
   Depth per MATERIAL CLASS (stone 1.0, panel 0.9, metal 0.8, paint 0.7,
   wood 0.6, fabric 0.5, skin 0.3, water 0.15).
8. Normal from the float height (central differences), encoded so that
   GfxSurface's ENHANCED STORE decode (slope = -n.xy / n.z / depth texels)
   returns the exact slope (DT = 2 original texels). The 8-bit normal is the
   stored SLOPE; the float height is never quantised before differencing.
   Alpha = height (8 bit, parallax).
9. ORM: AO = cavity only (height under its 1.5-texel blur; no coarse levels,
   so no stacking with SSAO); roughness / metal per class, per texel: paint
   on metal is dielectric, fine detail rougher, dark crevices rougher.
10. KIND FROM USE: index rooms / props / people / Pokemon lists; room or prop
    use wins over a skinned prop (the brick atlas 05295481 is now
    `room / baked / stone`, not `char`). A tiling see-through room surface
    that is blue is WATER (rough 0.06, shallow); otherwise effects get no maps.

Classes are heuristics (game material flags: env / sphere map = metal,
blend, skinning, room use; plus the statistics). Not measured materials.

### Run-time fixes in our own path (ROUND 4 / AS BAKED, characters)

* Maps take the albedo's wrap in our binder (round 1 left them on CLAMP).
* Cotangent frame x sign(det) via `texFrameFix`; sent 0 when GfxSurface's
  own `ngSurfFix` is on this frame, so the sign is never applied twice.

### Phones / GLES 3

Round 1 had never run on GLES: on a GLES 3.2 context (desktop,
`LOVE_GRAPHICS_USE_OPENGLES=1`) the network failed (no `#pragma language
glsl3`: array constructors; dynamic index into `love_Canvases`). Both fixed.
GLES 3.2 vs desktop GL on the 116 spot textures: albedo PSNR median 54 dB,
maps 54-57 dB; one polarity vote differed.

WORK BUDGET: AUTO (= LIGHT on Android / iOS), FULL, LIGHT. LIGHT = 96 px
tiles, 2x only, one encoder thread, 12 ms steps, a yield between tiles and
between bake steps, PAUSE.

### Storage / UX

* FREE THERE row; START on a drive that would keep less than 2 GB free
  opens a prompt: USE <the drive with most room> (a folder
  `<drive>:/RetroRecomped/ColosseumTextures`), START ANYWAY, CANCEL.
* REMOVE reads any index version and sweeps `enhanced/t` and the tool's
  scratch, then removes the folders.
* PREVIEW: ENHANCE THIS ROOM (OPTIONS > GRAPHICS): the textures the live
  TexCache holds, LIGHT budget, into the same store (its scale / method
  kept); each finished texture replaces its original on screen at once
  (swap in our Mesh:setTexture wrapper). Progress bottom-right.

### Measured (RTX 3060, LOVE 11.5, the USA disc's 5,226 cached textures, built-in network, FULL budget)

| | time | on disk | albedo | normal + height | AO / rough / metal |
| --- | --- | --- | --- | --- | --- |
| round 1, 2x | 482 s | 1,813 MB | 691 | 778 | 344 |
| round 2, 2x | 631 s | 1,323 MB | 691 | 439 | 193 |
| round 2, 4x (maps at 2x) | 550 s | 2,093 MB | 1,469 | 433 | 191 |

4,731 enhanced, 495 kept (small / one colour), 0 failed. Classes (2x):
skin 2,581, fabric 864, stone 460, metal 257, panel 56, none 29, matte 25,
water 13, paint 9, wood 1. The maps are smaller than round 1's (flat areas
compress). The estimate was recalibrated (PER_PX 2.4e-7, map bytes 0.71 /
0.31 per pixel): 1,324 MB / 601 s predicted for 2x.

116 spot textures (2x): desktop GL FULL 15.7 s; GLES 3.2 FULL 14.3 s; GLES
LIGHT 24.9 s; GLES LIGHT + JIT off + Android faked 23.6 s.

Whole disc by GPU class (2x, the screen's TIME BY GPU row; APPROXIMATE,
the measured rate scaled by FP32 throughput, CPU-side work x4 on phones, no
phone measured): desktop 10 min, high-end phone 51 min, mid-range 1.8 h,
low-end 5.4 h. The room preview (about 20-55 textures) is the practical
path on phones: M1_out 53 textures 9 s here (mid-range phone: about 2 min,
extrapolated).

Preview (desktop): M1_pc_1F 18 textures 5.1 s; M1_out 53 textures 9.2 s,
mean frame 45 ms during the run, worst frame about 1.2 s (the network's
one-time weight upload).

### Comparison with the run-time maps (GfxHeight) on the same textures

Map sheets (`shots/ms_*.png` in the kit: albedo, height round 1 / round 2 /
run time, relief lit from the top-left for each, AO, roughness, metal):

* Brick / paving atlas (M1_out): mortar sunk, bricks raised in both; the
  bake has fewer specks inside the bricks and on flat tiles, the run time has
  thicker cobble gaps. Some short mortar segments drop out in the bake.
* Metal panel: same seams, the bake has fewer specks; metal 0.35, rough 0.42.
* Pokemon eye / skin: the run time grooves the iris outline deeply; the bake
  (skin, depth 0.3) keeps it shallow.
* Water caustic lines: the run time turns them into deep grooves; the bake
  (water, depth 0.15, rough 0.06) keeps them nearly flat and glossy.
* In the scene (M1_out, HIGH + NEXT-GEN + PARALLAX + SELF-SHADOW): ENHANCED
  STORE shows the tile joints and the step bricks recessed like RUN TIME,
  with less noise on the flat tiles and no grooves on the blue waterfall.

### Kit

`G:/Gen2Recomped/scratch_claude/colosseum/tex2` (fh/steps_enhance, steps_surf,
steps_maps, steps_preview, steps_est; ui/ screen harness SCEN main / space /
pause / remove; py/mapsheet.py, py/cmpgrid.py; stores/ full_b2, full_b4,
v2_b2 and the GLES stores).

## Texture round 3: what remains

1. A real phone run (no device here); the weight upload hitch on the first
   preview (pre-warm it when the OPTIONS page opens).
2. Short mortar segments that the line support drops (a directional closing).
3. Roughness from the 3-texel local range shows square blocks on panels.
4. The external tool path is unchanged (round 1): not re-run this round.

## Graphics round 7: a look that shows (2026-12-14)

The report on round 6: "mostly subtle". Round 7 aims at what is seen at normal viewing
distance: relief on town ground and battle floors, water that reads as water in a still
image, metal / metal panels that reflect the room, plus the round-6 vote fix and next-gen
light on the menus' 3D pictures. New files: `render/gfx/GfxLook7.lua` (the variant patch
after GfxPbr6's + per-frame state: atlas kinds, relief boost, water look, probe lookup,
debug views; the water depth copy), `render/gfx/GfxProbe7.lua` (the room probe: a cube map
rendered with the round-36 path, one face a frame), `render/gfx/GfxPreview7.lua` (menu 3D
pictures in a small next-gen frame); test `tests/colosseum_gfx7_test.lua` (119 checks,
invented data). Edited graphics files only (Gfx, GfxSurface, GfxHeight, GfxMatClass,
GfxSettings). No hook lines in shared files, no cacheVersion bump; the texture agent's
four anchors are untouched.

### What it does

* **MAP LOCAL VOTE** (the round-6 flattening, fixed). Round 6 voted the polarity once per
  texture: M1_out's brick atlas `05295481...` voted DARK (cobble gaps, ratio 0.50), so the
  light mortar of the bricks in the same atlas was damped to 35 % - the flatter left side
  of `gfx6_cmp_def.png`. Now the white / black groove measure is also averaged over about
  16 original texels (a halving chain, read bilinear) and the GROOVE pass takes the
  area's own polarity where it has evidence (light wins at 1.15 - 1.8 x, dark the same),
  the texture's vote only where the area has none. Same spot, same camera:
  `gfx7_cmp_vote.png` (left: round-6 vote, right: local vote; the bricks left of the path
  are raised again). Map VERSION 7 (old disk-cache maps are rebuilt once).
* **ATLAS KINDS (PER TEXEL)**. Inside a stone / ground part each texel gets a GROUND
  weight: sandy hue (about 20 - 65 degrees), moderate saturation and brightness, and no
  grooves nearby (the height map's blurred mip). Ground texels: gloss 0.04, 35 % of the
  groove normal, no probe reflection. Debug view ATLAS KIND (yellow = ground).
* **RELIEF STRENGTH** (ROUND 6 / STRONGER default / STRONGEST): the surface depth x 1.5
  / x 2 on stone, ground, wood and panels, the relief light's gain x (1 + 0.5 (b - 1))
  with a wider clamp.
* **STAGE FLOOR DETAIL**: battle stage parts get their own run-time map kind `stage`
  (radii x 2.5, a lower contrast gate, 22 % fine detail, longer line support): the soft,
  wide seams of the stage textures become grooves. Its own table / disk-cache signature.
* **WATER SURFACE** (ROUND 6 / FRESNEL + GLINT / + DEPTH TINT / + EDGE FOAM default):
  ripple amplitude x 2.6; Fresnel (opaque and reflective at grazing angles); a sharp sun
  glint; DEPTH TINT: before the first water draw of a frame the opaque depth is copied
  (linear view depth, r32f) and the water reads the depth difference under each pixel
  (along the surface normal): red absorbed first, shallow water clear (alpha x 0.45 at
  zero depth), deep water dark blue-green and opaque; EDGE FOAM where that depth runs out
  fast on screen (depth < 2.5 units and a steep screen gradient - a large shallow step
  does not foam) in a moving cell pattern. Steep water (the falls) keeps its painted look
  (no depth to measure there), only Fresnel and the glint. Debug view WATER DEPTH.
* **ROOM PROBE REFLECTIONS** (OFF / LOW 64 / HIGH 128): a cube map of the room (field) or
  stage (battle) drawn with the round-36 path (the game's baked colours and the room's
  light set, no people, no post), from 22 units above the camera's target (battle: the
  stage centre), one face per frame (about 0.4 - 0.6 ms a face), re-rendered on a room
  change or after 260 units of walking; mipmapped. Metal, metal panels (0.55), glass,
  water and glossy stone / wood floors look it up along the reflected view ray,
  parallax-corrected against a sphere (420 field / 520 battle units), blurred by
  roughness (mip bias). Metal reflects in its own colour (f0 = albedo, dark seams stay
  dark). SSR still comes on top where its ray hits (G-buffer reflectivity lowered where
  the probe already reflects). Debug view ROOM PROBE. The face orientation was checked on
  the GPU (kit `cubetest/`: worst error 0.003 over eight directions).
* **MENU 3D PICTURES** (GAME LIGHT / NEXT-GEN LIGHT default with next-gen on): the summary
  / storage / evolution POKeMON and the P*DA render inside a small next-gen frame: the
  single-target variant, the picture's own light as the key, CHARACTER DETAIL maps and
  sheen; kind forced (POKeMON: pokemon, P*DA: panel). No SSAO / SSR / shadows / post on
  them (no depth texture). `gfx7_prev_*.png`.

### New rows (NEXT-GEN, personal; LOW / MEDIUM / HIGH unchanged)

| row | values (default in bold) |
| --- | --- |
| MAP LOCAL VOTE | OFF / **ON** |
| ATLAS KINDS | ONE PER PART (ROUND 6) / **PER TEXEL** |
| RELIEF STRENGTH | ROUND 6 / **STRONGER** / STRONGEST |
| STAGE FLOOR DETAIL | OFF / **ON** |
| WATER SURFACE | ROUND 6 / FRESNEL + GLINT / + DEPTH TINT / **+ EDGE FOAM** |
| ROOM PROBE REFLECTIONS | OFF / LOW (64) / **HIGH (128)** |
| MENU 3D PICTURES | GAME LIGHT / **NEXT-GEN LIGHT** |
| SURFACE DEBUG VIEW | + ATLAS KIND, ROOM PROBE, WATER DEPTH |

The tuned default look for HIGH + NEXT-GEN is these defaults (the round 5 / 6 rows keep
theirs). Every round-7 effect has its own row; ROUND 6 values give round 6 back.

### Approximations (plainly)

Atlas kinds are a colour + groove-density guess per texel, not material data. The water
depth is a screen-space depth difference against what was drawn before the water (no
data off screen, a person standing in the water counts as the bed). The foam is a
procedural cell pattern, not a simulation. The probe is a static cube map of the room
from one point (no people, no animated props, refreshed on room change / long walks),
parallax-corrected against a sphere, not the room's real shape. None of it is ray
tracing. The stage maps are the same thin-line classifier with wider radii.

### Measured (RTX 3060, v-sync off, no cap; MEDIAN frame ms of 120 frames - other agents' LOVE
processes shared the GPU and 1.8 s stalls hit some runs in every config, LOW included, so
averages are useless this round; medians are quantised near 1 ms; noise about +-2 ms)

Frame median ms, M1_out / pool / lab B1 / PC 1F / battle 22:

| | 720p | 1080p |
| --- | --- | --- |
| LOW | 3.0 / 4.0 / 4.0 / 5.0 / 5.0 | 3.0 / 4.0 / 4.0 / 3.0 / 5.0 |
| HIGH | 7.0 / 7.0 / 5.6 / 6.0 / 7.0 | 7.9 / 10.5 / 6.0 / 6.0 / 6.0 |
| NG, round-7 rows off | 13.0 / 8.7 / 7.3 / 7.0 / 8.0 | 8.0 / 12.2 / 10.0 / 7.0 / 8.0 |
| NG round 7 (defaults) | 8.5 / 8.0 / 8.0 / 6.5 / 7.0 | 8.0 / 12.0 / 12.0 / 6.0 / 7.0 |
| - ROOM PROBE off | 8.0 / 9.0 / 8.0 / 6.0 / 7.0 | 8.0 / 12.0 / 8.0 / 6.0 / 7.7 |
| - WATER SURFACE round 6 | 13.0 / 9.5 / 6.0 / 6.0 / 7.0 | 8.0 / 12.0 / 8.0 / 6.1 / 8.5 |
| - ATLAS KINDS off | 8.5 / 14.0 / 6.0 / 6.0 / 7.0 | 8.0 / 12.5 / 8.0 / 6.0 / 8.0 |
| - RELIEF STRENGTH round 6 | 8.0 / 12.5 / 6.0 / 6.0 / 7.2 | 8.0 / 12.0 / 8.0 / 6.0 / 7.0 |
| - STAGE FLOOR DETAIL off | 8.0 / 9.0 / 8.9 / 6.0 / 7.1 | 8.1 / 12.0 / 8.0 / 7.0 / 7.5 |
| - MAP LOCAL VOTE off | 12.0 / 8.6 / 8.0 / 6.0 / 8.1 | 13.0 / 11.0 / 7.0 / 6.0 / 8.0 |

No round-7 effect stands out of the noise; NG round 7 stays at or under 12 ms median (83+
fps) at both sizes. Measured directly: a probe face costs 0.4 - 0.6 ms of CPU (six faces
on a room change / long walk, one a frame), the water depth copy one full-screen pass per
frame with water on screen. Logs: kit logs/time_720.log, time_1080.log (py/timing.py).

Phone path (JIT off, Android faked, 1280 x 720, kit logs/phone720.log; average ms, M1_out /
PC 1F / garage / battle): round-36 path 5.19 / 3.88 / 2.84 / 4.65, LOW 3.79 / 3.52 / 3.23 /
5.51 (round 6: 4.70 / 4.44 / 4.16 / 6.98). Nothing of round 7 runs below next-gen: LOW
adds a frame-state table per frame and one flag test per menu picture.

### Kit

`G:/Gen2Recomped/scratch_claude/colosseum/gfx7` (NOTES.txt): fh/steps_look7.lua (configs
r6x = every round-7 row off, r7 = defaults, high / low, ":key=value" overrides; DEBUG
atlas, probe, water), fh/steps_preview.lua (menu pictures), cubetest/ (cube face
orientation on the GPU), timing.sh, py/pair.py, py/timing.py; shots/gfx7_cmp_*.png
(HIGH / next-gen round 6 / next-gen round 7 for def, pool, lab, gar, pc, bat, bfl),
gfx7_cmp_vote.png, gfx7_cmp_poolzoom.png, gfx7_prev_game.png / gfx7_prev_ng.png.

## Round 8: what remains

1. The 1.8 s frame stalls seen in some timing runs (all configs, other LOVE processes
   running): find whether ours (map cache thread, probe) or the machine's.
2. Probe: a second probe per large town (blend by distance), animated props / doors in
   it, box projection from the room's collision bounds instead of a sphere.
3. Water: refraction (offset the bed by the ripple normal: needs a colour copy too),
   foam on falls' landing spots, caustics on the bed under clear water.
4. Atlas kinds beyond ground (wood / metal trims inside stone atlases).
5. Round 4's list: native 163's cry, LightAnim tracks 12 / 20 / 22, props' motion
   vectors, particles' TEV colour combine, a real Android run, a Dolphin capture (needs
   the user's approval).
6. The garage walls (metal panels) come out paler with the probe (gfx7_cmp_gar.png): panel
   reflectivity per room, or the probe from the room centre instead of the player.

## Texture round 3: material ids, short mortar, AUTO (2026-12-14)

No file of the graphics agent's was edited and no hook line was added: the
four `-- tex` lines of round 1 are still the only ones. New work is in new
files; the texture agent's own files got anchored edits.

### Files

| file | what |
| --- | --- |
| `src/colosseum/tex/TexMatId.lua` | NEW: the per-texel material-id shader, the ids, the per-texel rule in Lua (tests), families |
| `src/colosseum/tex/TexMaterial.lua` | NEW: the accessor the graphics code reads (below) |
| `src/colosseum/tex/TexEnhanceBake.lua` | VERSION 3: LINE3 (short mortar segments), the id map, per-pass yields on big maps, `statsOnly` |
| `src/colosseum/tex/TexEnhanceStore.lua` | VERSION 3, `.k.png`, quality `auto`, REMOVE sweeps the runner's per-size folders |
| `src/colosseum/tex/TexEnhance.lua` | AUTO route, effective settings, estimate (+ id maps, AUTO), prewarm queue, frame-ending yields, per-layer MAC budget, per-class phone estimate |
| `src/colosseum/tex/TexEnhanceNet.lua` | prewarm thread + `initStep`, `onLayer` callback |
| `src/colosseum/tex/TexEnhanceExternal.lua` | one tool run per input size |
| `src/ui/colosseum/TexEnhanceScreen.lua` | QUALITY AUTO, one estimate for every figure, PREPARING line, prewarm on open |
| `tests/colosseum_tex3_test.lua` | 120 checks, invented data |

### Per-texel material ids (for the graphics code)

Each enhanced texture now has `enhanced/t/<hash>.k.png` (rgba8, the maps'
size = 2x the original; glass panes a flat quarter-size map):

* r = id byte: `id = floor(r * 255 + 0.5)`
* g = confidence 0..1
* b = the texture's whole-texture class id (same table)

| id | name | how it is chosen (rooms / props unless said) |
| --- | --- | --- |
| 0 | none | see-through texels of a cut-out, textures with no family |
| 1 | brick | a block between supported grooves, whatever its colour: groove share > 0.08 over ~16 original texels, > 0.02 within ~6, and grooves on BOTH opposite sides ~4 texels away (bricks, cobbles, tiles) |
| 2 | mortar | the voted groove measure the height uses > 0.35 |
| 3 | sand | beige (hue 20-70, sat 0.06-0.5, lum > 0.4), smooth, no grooves near |
| 4 | stone | grey (sat < 0.18), or the fallback of a stone / matte texture |
| 5 | metal | metal / panel family (env or sphere mapped, grey panels), unsaturated |
| 6 | paint | saturated and flat; paint on metal (sat > 0.35 in the metal family) |
| 7 | wood | dark warm brown with no grooves near |
| 8 | fabric | people's textures outside skin hues or with detail |
| 9 | skin | people's smooth skin hues; all Pokemon bodies |
| 10 | water | the bake's water class (blue tiling see-through room surface) |
| 11 | glass | a light, unsaturated, smooth-alpha see-through room part (no other maps) |

The ids are stable (`TexMatId.IDS`). **Approximate**: colour and groove
rules, not measured materials; the confidence channel says how close the call
was (the fallback to the texture class has 0.3).

**The interface** (`src/colosseum/tex/TexMaterial.lua`; read it guarded):

```lua
local okM, TM = pcall(require, "src.colosseum.tex.TexMaterial")
local mat = okM and TM.forImage(img)   -- img = the bound albedo; nil: no id map
if mat then sh:send("matIdTex", mat.image) end   -- nearest, the albedo's wrap
-- mat.hash, mat.w, mat.h, mat.class (texture class), mat.mix (id shares)
-- TM.mixOf(img): { brick = 0.21, mortar = 0.10, ... } from the index, no file read
-- TM.IDS / TM.NAMES / TM.COLOURS (debug colours); TM.GLSL_DECODE:
--   float texMatId(Image m, vec2 uv); float texMatConf(Image m, vec2 uv);
```

Only enhanced images have one (the store keys them by texture hash); the
image is loaded lazily, once, and freed with TexCache.release. The index entry
carries `mat = true`, `kw / kh` and `mix` (shares >= 0.5 %).

### Short mortar segments (line support, LINE3)

Round 2 kept a groove texel only where the groove went on 2.5 original texels
to BOTH sides, so head joints of 3-4 texels dropped (the r2 crops show them
dotted). LINE3 also keeps:

* an ELONGATED half-reach support: the best direction's support at 1.25
  texels minus the worst direction's (a speck has support everywhere, a
  short line only along itself);
* a directional CLOSING: a texel between two groove texels about one
  original texel away on opposite sides (one-texel breaks in a joint).

Against GfxHeight (the graphics agent's run-time map) built on the same
enhanced albedo; groove = height < 0.55 (GfxHeight) / < 0.7 (bake), matched
with a one-texel tolerance:

| texture | class | GfxHeight groove share | round 2 recall / precision | round 3 recall / precision |
| --- | --- | --- | --- | --- |
| Phenac brick / paving atlas 05295481 | stone | 8.6 % | 0.89 / 0.98 | **0.96** / 0.92 |
| atlas 6b318324 | stone | 13.7 % | 0.94 / 0.97 | **0.98** / 0.93 |
| atlas 2f5dad21 | stone | 6.9 % | 0.96 / 0.97 | **0.98** / 0.93 |
| 4cdcf851 | stone | 9.2 % | 0.96 / 0.93 | **0.98** / 0.89 |
| 91ce708b | stone | 5.3 % | 0.93 / 0.92 | **0.99** / 0.88 |
| 82c234b9 (trim strip) | stone | 53 % | 0.98 / 0.98 | **1.00** / 0.96 |
| metal panel 5ba065a1 | panel | 2.9 % | 0.97 / 0.97 | **1.00** / 0.89 |

Recall (GfxHeight's grooves the bake also has) rises on every masonry
texture; precision drops 3 - 8 points (the bake now also keeps short
segments GfxHeight does not). People / Pokemon / water are shallow classes
in the bake on purpose (not compared). The head joints in the crops
(`mortar_crop_bricks.png`) are continuous in round 3 and dotted in round 2.

### AUTO quality and the external models

The external tool ran on the same textures (round 1's tool copy on this PC,
nothing downloaded). Test: each spot texture box-downscaled 4x, upscaled 4x
by each path, compared with the original (interior, 8 px border dropped;
inputs with a side under 12 px left out: the tool returns noise for them).
SSIM / PSNR (fidelity) and "detail" = mean gradient of the result / of the
original (1.0 = the original's grain; less = smoother):

| class (n) | built-in (= external animevideov3) | x4plus-anime | x4plus |
| --- | --- | --- | --- |
| stone (9) | 25.1 dB, SSIM 0.737, detail 0.49 | 23.2 dB, 0.688, 0.63 | 23.9 dB, 0.697, 0.65 |
| skin (19) | 26.7 dB, 0.857, 0.83 | 23.0 dB, 0.781, 1.16 | 24.0 dB, 0.794, 1.09 |
| fabric (28) | 22.1 dB, 0.742, 0.57 | 20.7 dB, 0.696, 0.72 | 21.6 dB, 0.712, 0.72 |
| water (4) | 17.6 dB, 0.653, 0.59 | 15.9 dB, 0.542, 0.67 | 17.2 dB, 0.564, 0.65 |
| panel / paint / matte (1 each) | 31.9 / 32.6 / 34.9 dB | 30.1 / 31.3 / 36.3 dB | 31.7 / 31.9 / 38.6 dB |

Tool time for the 107 inputs (4x, one run per size): animevideov3 49.8 s,
x4plus-anime 63.3 s, x4plus 103.4 s.

* Fidelity: the animevideov3 network (built-in = external, same weights) is
  best everywhere, stone included.
* Grain: x4plus restores the most of the original's gradient energy on
  stone, panels and fabric (detail 0.65 vs 0.49 on stone) and draws crisp
  joints (shots `ext_atlas_cobbles_crop.png`, `ext_stone_crop.png`), but the
  shapes are its own (lower PSNR). x4plus-anime flattens everything.
* Per kind: stone / brick -> x4plus when the look matters more than
  fidelity; everything else -> the built-in network.

**QUALITY = AUTO** (screen row; needs the tool, otherwise it runs the
built-in network everywhere): room / prop textures (baked / lit / other, not
smooth see-through) get a statistics-only bake pass at their own size
(`TexEnhance.preClass`); class `stone` goes to the tool with
`realesrgan-x4plus` (`TexEnhance.AUTO_MODEL`), the rest to the built-in
network. The index method is `auto:realesrgan-x4plus`; each entry says
`up = "ext" | "net"`.

**External runner fix**: realesrgan-ncnn-vulkan v0.2.5.0 given a folder of
MIXED input sizes returned noise or black for the images after a size change
on this PC (RTX 3060, driver 591.86; the same files one by one or a folder of
one size were right). The runner now runs once per input size (subfolders
`ext_tmp/in/<w>x<h>`), and the job sorts external work by size.

AUTO on the 124 spot textures (2x, FULL): 8 stone textures went to the
tool (5 tool runs, one per size, 30.6 s of tool time), 108 to the network;
50.5 s in all against 24.0 s built-in. Crop: `auto_vs_builtin_cobbles.png`
(the x4plus cobbles keep their grain). Whole disc, estimated: about 42 min
(stone = 62 % of the source pixels: the big room atlases).

### Cut-outs (palm fronds, fences, grates)

Checked after the palm report: 8 cut-out ROOM textures were baked as
`stone` in round 2 (deep grooves along the leaf edges, maps for parallax
on a cut-out). They are now class `cutout` (shallow, amp 0.3, rough 0.7)
and id family `cutout` (no mortar / brick / sand; see-through texels = 0).
The rest of the cut-out path was read and is unchanged: alpha upscaled
with Catmull-Rom from the original and re-sharpened to one source texel,
de-light 0 only for SMOOTH alpha (cut-outs keep it: colour only), the
albedo PNG keeps the alpha, mipmaps as TexCache's originals, the maps take
the albedo's wrap, and the variant patch touches only the normal / gloss /
AO, never alpha or discard. **The palm itself is not a texture problem**:
`tex3_palm2_pd_*.png` / `palm_check.png` show its fronds displaced outside
the plaza wall on a long stalk in EVERY path - the round-36 path with the
graphics module off and no enhanced textures, HIGH, NEXT-GEN, and the same
with the enhanced store. The fronds render; their placement is a geometry /
skinning matter (the gfx7 shot frames only the trunk; the fronds are off
screen).

### The estimate and the low-space prompt

Round 2's prompt shot showed 1,809 MB because it was taken before the
recalibration. Every figure the screen shows now comes from one call
(`Scr:currentEstimate`) made from `TexEnhance.effectiveSettings` (the budget
caps the scale: LIGHT = 2x, so a phone asking for 4x is shown the 2x run it
will get) and the current constants; the prompt and the START confirm
recompute it when they open. The estimate includes the id maps and AUTO.

The 2x estimate is now 1,411 MB / 9 min against a measured 1,442 MB /
544 s (round 3, below); the prompt shows the same 1,411 MB
(`tex3_ui_space.png`; AUTO's confirm: `tex3_ui_auto_confirm.png`).

### The first-frame preview hitch

Measured, the hitch was NOT the weight upload: the weights take 0.045 s in
a thread (base64 + fp16 + packing) and 0.09 - 0.14 s to the GPU in 3 one-frame
steps. What stalled frames:

1. **Yields did not end the frame.** `Job:step` resumed the coroutine again
   while its 12 ms CPU slice lasted, so a "yield between tiles" still put
   several tiles (16 ms of GPU each) in one frame. Yields that mean "a frame
   boundary" now set `frameYield` and the step returns.
2. The network yields between layers under LIGHT, counted in multiply-adds
   (start 1.5e9 = about 4 ms on the RTX 3060; halved after a frame over 50 ms,
   raised by a quarter under 25 ms).
3. Big maps (over 512 x 512) yield after every bake pass and before readbacks.
4. The swapped preview image is made from the albedo data before PNG
   encoding (round 2 decoded the PNG it had just written).
5. Prewarm: the weights thread and ~20 shader compiles are queued when the
   OPTIONS graphics page or the ENHANCE TEXTURES screen opens, one piece a
   frame (max 6 ms); a job that starts earlier shows PREPARING THE NETWORK.

M1_out preview (53 textures, NEXT-GEN on, other LOVE processes sharing the GPU):

| | frames over 100 ms | worst frame | mean frame | time |
| --- | --- | --- | --- | --- |
| round 2 (its numbers) | - | 1.18 - 1.61 s | 44 - 46 ms | 8.2 - 9.2 s |
| round 2 code path, measured here | 9 - 13 | 0.63 - 0.96 s | 34 - 48 ms | 8.4 - 12 s |
| round 3 | 4 | 0.40 - 0.43 s | 18 - 20 ms | 11.5 - 13 s |

The run takes longer because each frame now carries less. The remaining
stalls are inside our step (readbacks / encoder writes around the larger
textures) or a GPU wait at present after a big texture; not solved.

### Phones

No device and no emulator here (the Android SDK has platform-tools but no
emulator or system image; `adb devices` lists nothing); nothing was
downloaded. The per-GPU estimate is refined instead (TIME BY GPU row,
APPROXIMATE): LIGHT's 96 px tiles run at 0.75 of the 192 px rate (measured
here: 3.4e11 vs 4.6e11 MAC/s), LIGHT's yields cost 1.6x (round 2's
measurement), and the CPU side scales per class (1.7 / 3 / 6x) instead of a
flat 4x. The light budget's per-layer MAC allowance adapts to the device's
own frame time, so a slow GPU gets less work per frame without a table.

TIME BY GPU (2x, whole disc) is now DESKTOP 9 MIN / PHONE HI 78 MIN / MID
3.5 H / LOW 11.6 H (round 2: 51 MIN / 1.8 H / 5.4 H). Longer, because LIGHT's
real costs are now in it; still APPROXIMATE. The room preview remains the
practical phone path.

### Measured (RTX 3060, LOVE 11.5, the USA disc, built-in network, FULL)

| | time | on disk | albedo | normal + height | AO / rough / metal | material ids |
| --- | --- | --- | --- | --- | --- | --- |
| round 2, 2x | 631 s | 1,323 MB | 691 | 439 | 193 | - |
| round 3, 2x | 544 s | 1,442 MB | 691 | 450 | 198 | 103 |
| round 3, 4x (maps at 2x) | 540 s | 2,248 MB | 1,469 | 468 | 202 | 110 |

(The 4x run was made before the last two bake adjustments - the cut-out
class and the speck test - which change the 2x maps by under 3 %.)
4,731 enhanced, 495 kept, 0 failed. Classes (2x): skin 2,581, fabric 864,
stone 458, metal 257, panel 49, none 29, matte 22, cutout 13, water 13,
paint 8, wood 1. Estimate constants recalibrated (bytes per estimated pixel
a 1.02 / n 0.75 / m 0.33 / k 0.17; the per-pixel work counts the albedo at
its 2x size, `TexEnhance.workPx`).

### Kit

`G:/Gen2Recomped/scratch_claude/colosseum/tex3` (NOTES.txt).

## Texture round 4: what remains

1. A real phone run (still no device).
2. Material ids: rock cliffs and cracked ground come out brick + mortar
   (cracks are grooves); painted footprints on the desert sand become small
   grooves (as in GfxHeight's run-time maps).
3. The remaining preview stalls (0.3 - 0.9 s, two or three per room) sit in a
   GPU sync around readbacks of large textures; a fence-like wait (poll a
   1x1 readback a frame later) could hide them.
4. AUTO on the whole disc was not run (estimated 42 min); its share (62 %)
   comes from the bake's classes, while AUTO routes by a pre-pass at the
   original size, which may differ.
5. Material ids: thick dark painted stripes (panel art) read as brick
   between their two edges.
6. The palm's fronds are placed outside the plaza in every render path
   (not a texture matter; for the graphics / story side).

## Graphics round 8: palm leaves, game colours, stalls, pad / keyboard (2026-12-14)

New files: `src/ui/colosseum/GfxLauncherKeys.lua` (keyboard focus + right-stick scroll for the
launcher's Colosseum graphics rows), `tests/colosseum_gfx8_test.lua` (84 checks, invented data).
Edited graphics files only (Gfx, GfxLook7, GfxHeight, GfxSurface, GfxShaders, GfxSettings,
GfxOptions; gfx6 / gfx7 tests set `H.opts.paint = false` for their old signatures). One new hook
line: `src/import/RomImporter.lua:8153` (top of `keypressed`, after the text-entry blocks) `-- gfx`.
No cacheVersion bump.

### The palm leaves (not a graphics or texture fault)

The Phenac palm's fronds were drawn in EVERY path (round-36 path with the graphics runtime not even
installed, every preset, next-gen, with and without enhanced textures) at the end of a long thin
stalk running out of the plaza. Found by hiding props / NPCs / room parts one by one: room material
22 (texture 48d2...), 192 of its 240 vertices at z ~480-525 instead of around the trunk (z ~280).
Cause, from the disc (read only, scratch tools): the crown is an IK chain under a SKELETON_ROOT
owner: JOINT1 (flag 0x200000) -> JOINT2 (0x400000) -> **EFFECTOR (0x600000)** whose translation
(53.55, 40.28, 279.84) is the effector's position in model space, but HsdScene multiplied it under
its parent like any joint, so the frond joints under it got the palm's position twice (world x
inverse bind = +(27, 16, 225) instead of the owner's matrix). Rule tested: an effector's world
translation = its own T (rotation / scale from the parent chain): the frond vertices land on the
trunk (`gfx8/shots/gfx8_palm_before_after.png`); a scan of all 178 room models moves vertices only
in M1_out and M1_out_bf (845 each). The MODELS audit agent owns HsdScene and fixed it in its import
for cacheVersion 42 (checked: `gfx8_c42_p3_r7.png`). Cut-out / see-through materials checked in
Phenac, Agate (trees), Pyrite, Outskirt Stand, Gateon (railings), the garage, the Pokemon Center at
r36 / LOW / MEDIUM / HIGH / next-gen and with the enhanced store: no other fault
(`gfx8_cut_sheetA.png`, `gfx8_cut_sheetB.png`).

### Game colours (LOOK BALANCE, default GAME COLOURS)

* Water: the round-7 DEPTH TINT made shallow water clearer (alpha x 0.45) so the sandy bed washed the
  painted blue out; now shallow water is never clearer than the game drew it, absorption is 35 %,
  the probe's share is capped at 0.35, and the game's hue comes back (55 %) at the new brightness.
* Reflections are lit like the surface: the probe colour is multiplied by the pixel's own light
  (lit colour / albedo), so a dark corner or the garage's red alarm pulse also tints what it
  reflects; metal panels reflect 0.3 (was 0.55), metal mixes at most 45 %.
* ROUND 7 gives round 7 back. `gfx8_fin_pool.png`, `gfx8_fin_gar.png` (HIGH / NG round 7 / NG round 8).

### Two more looks fixed

* **MAP PAINT GUARD** (default ON): saturated paint that is not a sandy / stone hue (the Pokemon
  Center's red ball logos) carries no relief in the run-time maps; parallax had pulled the wall's
  grey over the red fill. Maps built with it carry `p` in their disk-cache key. `gfx8_fin_logo.png`.
* **Sky domes** (models taller than 900 units) are drawn in the game's colour in next-gen (no
  per-pixel light on their facets): the faceted dome showed bright vertical panels. `gfx8_sky_fix.png`.

### The stalls

Every frame over 100 ms was logged with what ran in it (wraps in the scratch harness only): shader
compiles, map builds, probe faces, map cache, post. Findings:
* the 1-5 s stalls had NOTHING of ours in them: room loads (CmdlMesh / collision / textures, 1-2.7 s,
  up to 6 s while 4-5 other LOVE processes of other agents ran at the same priority) and the
  harness's own PNG screenshots (250-400 ms); measured windows had none;
* ours: each next-gen shader variant compiles in 190-430 ms the first time it is used, and there are
  six per option set (static + five skin sizes), so a model with a new bone count stalled a later
  frame. **SHADER WARM-UP** (DISPLAY, default ON) compiles all six together on the first variant draw
  of an option set (after a room load or a settings change: one pause of ~1.5-2 s), and no variant
  compile happened later in the field or the battle (`gfx8/logs/fin.log`).

### Measured (RTX 3060, v-sync off, no cap, 120 frames, median; other agents' LOVE processes on the GPU)

Frame median ms, def / pool / lab / pc / garage / battle (`gfx8/logs/time8_*.log`, py/timing8.py):

| | 1280 x 720 | 1920 x 1080 |
| --- | --- | --- |
| LOW | 3.0 / 4.0 / 3.0 / 3.0 / 3.5 / 4.0 | 4.0 / 4.0 / 4.5 / 3.5 / 3.5 / 5.5 |
| MEDIUM | 4.0 / 5.0 / 3.0 / 3.0 / 3.0 / 4.0 | 5.0 / 5.5 / 4.0 / 3.5 / 4.0 / 6.0 |
| HIGH | 6.5 / 10.1 / 5.0 / 4.5 / 4.0 / 5.0 | 10.5 / 10.1 / 7.1 / 5.5 / 5.0 / 7.0 |
| NG round 7 | 8.0 / 8.0 / 5.5 / 5.0 / 6.4 / 7.1 | 7.9 / 11.5 / 7.9 / 8.5 / 9.5 / 8.0 |
| NG round 8 | 8.1 / 8.5 / 5.5 / 5.2 / 6.0 / 7.0 | 8.5 / 12.5 / 7.5 / 8.5 / 9.3 / 8.3 |
| - probe off | 8.0 / 8.0 / 6.0 / 5.0 / 6.0 / 7.5 | 12.5 / 12.7 / 8.2 / 8.5 / 8.5 / 10.5 |
| - water round 6 | 8.1 / 8.5 / 5.5 / 5.0 / 4.0 / 7.4 | 12.1 / 12.5 / 7.5 / 8.5 / 6.5 / 8.5 |
| - paint guard off | 8.1 / 8.0 / 5.3 / 5.0 / 4.0 / 7.7 | 12.8 / 12.5 / 7.7 / 8.5 / 6.0 / 8.0 |

Per pass (GPU-synced, mean of the spots, NG round 8): 720p shadow 1.24, SSR 0.40, SSAO 0.36, bloom
0.32, env 0.25, TAA 0.14, guard 0.14, composite 0.13, tone map 0.11; 1080p shadow 2.12, SSR 1.25,
SSAO 0.86, bloom 0.71, env 0.64, TAA 0.60, guard 0.56, composite 0.55, tone map 0.50. GAME COLOURS
and the paint guard are within the noise (no extra pass). Next-gen stays at or under 12.8 ms median
(78+ fps) at both sizes. Phone path (JIT off, Android faked, 720p, average ms; def / pc / garage /
battle): LOW 3.70 / 3.20 / 3.20 / 5.09 (round 7: 3.79 / 3.52 / 3.23 / 5.51) - nothing of round 8 runs
on LOW except the options screen's input poll while it is open.

### Pad and keyboard only

| screen | keyboard | pad | touch / mouse |
| --- | --- | --- | --- |
| OPTIONS hub (F10, GFX, field menu OPTIONS) | Up/Down (W/S) row, Left/Right (A/D) or Enter/Space change, Q/E/Tab/PgUp/PgDn page, R/Home preset rows back, Esc/F10/Backspace/X close; held arrows repeat | D-pad or left stick (held: 0.4 s, then 0.1 s repeat), A change, B/Start/Back close, L/R shoulders or triggers page, Y preset rows back; face buttons through GamepadMap (Switch) | tap row halves, tabs, CLOSE; drag scrolls |
| field menu -> OPTIONS | Enter on OPTIONS | START, D-pad, A (B back to the menu) | tap |
| launcher Colosseum rows | F10 opens the settings drawer on the first Colosseum row, Up/Down move, Left/Right step, Enter/Space step / RESET, Esc closes, Tab drops the focus | the launcher's own cursor (D-pad / left stick, A clicks), right stick now scrolls the Settings page / drawer | as before |

Checked in the harness with key / pad events only (`steps_pad.lua`: 30 checks; stick, held D-pad and
triggers through a fake joystick) and in the real launcher (`gfx8/app`: 12 checks, no mouse events).
The ONLINE page opens the online agent's screens and ENHANCED TEXTURES the texture agent's (their pad
handling is theirs).

### Realgam dome 5: the blue box over the PC

From our MATERIAL COLOURS = GAME RULES (round 3), in MEDIUM / HIGH / next-gen; ROUND 36 hides it. It
is the PC prop's part 10, a 2-triangle quad with render mode 0x60004011 (colour from the material
register = white, alpha from the vertex = 0.52), texture d8900cca... whose used corner is solid blue,
vertex colours (0, 0, 0, 132). By the game's channel rule (0x800D892C) the vertex colour is not used,
so it is a 52 % blue panel - most likely the terminal's screen glow; round 36 multiplied by the black
vertex colour and hid it. Left as the rule says until a capture of the real game shows otherwise.

### Kit

`G:/Gen2Recomped/scratch_claude/colosseum/gfx8` (NOTES.txt).

## Round 9: what remains

1. A capture of the real game (needs the user's approval) for the PC panel, the water and the lit labs.
2. Probe: a second probe per large town, box projection from collision bounds, animated props.
3. Water refraction / foam on the falls' landing spots.
4. The paint guard's white outline (the logos' dark outline is still read as a groove).
5. Warm-up in a loading moment the player expects (room fade) rather than the first frame.

## Texture round 4: texture-aware upscaling, the safety check (2026-12-14)

User report: "these textures look rough" (round 3's shrink-4x test strip of a metal panel). On the
REAL disc textures (not shrunk) at 2x / 4x the network output was checked at 1:1 and 400 %: on
panels, machines, signs, screen text, icons and C8 palette textures the built-in network recolours
(pink noise on the PC atlas, orange eyes on faces), merges small shapes (the garage keyboard keys)
and draws worm-like strokes into noisy texels; x4plus and x4plus-anime invent "0101" glyphs in the
screens' small text and outlines around the P.C. sign. Round 4 fixes this in new files; the four
`-- tex` hook lines of round 1 are still the only ones in shared files.

### Files

| file | what |
| --- | --- |
| `src/colosseum/tex/TexEdge.lua` | NEW: the per-texture refine (ids, region, prior, edge scaler, back-projection, blend, safety check), CPU mirrors for the tests |
| `src/colosseum/tex/TexEdgeShaders.lua` | NEW: EDGE_UP, REGION, PRIOR, BLEND, RESID, BACKPROJ, DOWN, CMP, MASK, SAFEMIX |
| `src/colosseum/tex/TexEnhance.lua` | `finish` calls TexEdge with the pre-processed source; `prepAware` (DE-LIGHT cut on mechanical textures); method `+e4`; AUTO = built-in when TEXTURE-AWARE is on; the material animation's swap images take the kind of the face they replace; estimate x1.63 |
| `src/colosseum/tex/TexEnhanceBake.lua` | `idsOnly` (the id map at the original size) |
| `src/colosseum/tex/TexEnhanceStore.lua` | setting `edge` (default on), `MODEL_WARN` |
| `src/ui/colosseum/TexEnhanceScreen.lua` | TEXTURE-AWARE row, x4plus-anime warning, AUTO note |
| `tests/colosseum_tex4_test.lua` | 75 checks, invented data |

### Each step (TexEdge.refine, per texture, on the GPU)

1. **Ids at the original size**: the round-3 TexMatId rules (Bake `idsOnly`) and the texture class.
2. **REGION** (original size): per texel, a two-colour model of its 4x4 neighbourhood - the inner
   2x2's farthest colour pair, every texel projected onto that axis; trusted when bimodal, small
   off-axis residual in the inner 2x2, contrast over 0.05 - 0.12 ("hard"), and "flat" when the 4x4
   range is under 0.04 - 0.16.
3. **PRIOR** (original size): metal / paint ids 1.0; unclassified texels of a panel / metal / paint /
   matte texture 0.8; glass 0.5; water 0.4 (the bake also calls blue see-through screens water);
   mortar 0.35; fabric 0.3; brick / skin 0.25; stone / wood 0.2; sand 0. Palette formats C4 / C8 /
   I4 / IA4 at least 0.9; a room / prop texture whose texels are over 60 % strictly flat (range
   under 0.02 - 0.05) or hard at least 0.8 (the lab's vent panel, which the bake calls stone).
4. **EDGE_UP** (target size), written here from first principles (no xBRZ / ScaleFX / MMPX code or
   rule tables): the two cluster colours, switched where the membership crosses 1/2 - membership =
   Catmull-Rom of the projections mixed 70 % with a Gaussian (sigma 0.9 texel; only when the minority
   colour has 2+ texels, so one-texel dots keep their size) so staircases come out as straight
   diagonals - anti-aliased over one output pixel from the analytic gradient. Elsewhere Catmull-Rom
   clamped to the inner 2x2 (no ringing); flat or mottled windows go through a bilateral filter
   (range sigma 0.06). Output colours are always mixes of colours in the 4x4 window.
5. **BACKPROJ**: the network output, twice: + Catmull-Rom of (source - box-down(result)), clamped to
   the local source colours (4x4 without corners) +- 0.04. It keeps the network's sharpening and
   organic grain but removes its colour shifts and overshoots.
6. **BLEND**: w = prior x (0.6 + 0.4 max(hard, flat)) + (1 - prior) x hard x 0.5; network where w = 0.
7. **SAFETY CHECK**: the result, the raw network, the edge scaler and plain Catmull-Rom (the neutral
   reference) are box-downscaled to the original size and compared with the pre-processed source per
   texel: 3x3 luminance SSIM, colour MSE, edge displacement (a source edge found at the texel 0, one
   texel away 1, missing or an edge the source does not have 2) and INVENTED STRUCTURE (luminance
   variance inside each source texel's block over 3x that of Catmull-Rom / the edge scaler + 0.003).
   Per region (3x3 dilated): worse than the reference by SSIM 0.10, MSE x2 + 0.0025, displacement
   0.9, or invented -> the edge scaler's pixels. Whole texture: still more than 2.5 dB PSNR, 0.04 SSIM
   or 0.25 displacement under the reference -> the edge scaler everywhere. The numbers go into the
   index entry (`e4`).
8. **DE-LIGHT on mechanical textures** (`TexEnhance.prepAware`): a quarter strength when the pre-pass
   class is panel / metal / paint / matte or the shares above say mechanical: its gain map showed as
   grey blotches on the lab's flat panels in game.

**Approximate**: the region / prior rules and thresholds are heuristics tuned on 23 textures; the
SSIM is a 3x3 luminance SSIM at the source size; the invented-structure test only sees structure
finer than one source texel (the network's larger worms in noisy textures are only damped by the
back-projection and the blend, `final_banner.png`).

### The external models and AUTO

On the 23 real-use textures (2x), refused by the per-region check if used raw (share of texels) /
PSNR of the raw output against the source after box-downscaling: built-in 3.5 - 76 % / 21 - 39 dB,
x4plus 7 - 96 % / 20 - 41 dB, **x4plus-anime 7 - 98 % / 18 - 40 dB** (the most refused and the
lowest PSNR of the three on 18 of 23). After TEXTURE-AWARE all three end within about 1 dB of each
other (final 31 - 55 dB) and look alike: on the three stone textures the tool's x4plus gives
46.2 / 48.9 / 55.0 dB against the built-in's 47.1 / 48.5 / 55.1 at 2 - 4x the time. (These external
runs used mid-round TexEdge parameters, before the bilateral flat filter and the mechanical shares.) So:

* x4plus-anime stays selectable (EXTERNAL MODEL) but shows `(!)` and a warning; AUTO never uses it.
* AUTO with TEXTURE-AWARE on runs the built-in network everywhere (no tool time, no tool needed);
  with TEXTURE-AWARE off it is round 3's AUTO (x4plus for stone).
* The external tool path is unchanged and still runs through TexEdge (the runner and the pinned
  download as round 1; nothing was downloaded this round; the copy at
  `G:/Gen2Recomped/scratch_claude/tools/realesrgan` from round 1 was used).

### Material animation (models round 2, cache 43)

* Image swaps go through `TexCache:get`, i.e. our `_load` wrap: an enhanced eye atlas blinks with
  enhanced frames. The blink-only images (e.g. 2ec77090 / 2d6c70db on agb_f_a1) are new index
  textures in cache 43 that no model material uses: the job now reads each model's `.cman` and gives
  the swap images the kind of the texture they replace (char / wrap / use), 3,020 links on the disc.
  Checked on the final whole-disc store: 3 trainer models' blink clips with the live TexCache, all 4
  images of each enhanced, the 2 blink-only ones included (`steps_blink.lua`, `blink_final.log`).
* UV translate / scale are part uniforms (`uvScale` / `uvOffset`) in normalised UV, independent of
  the texture size; our variant patch reads `buv` after them. Checked in game: M1_out 11 parts with
  moving UV on enhanced textures, the lab 6, M2_out 4, S1_out 1, with no MatAnim errors
  (`matanim.log`, `matanim2.log`, `matanim_final.log`); in NEXT-GEN the maps still bind (`te` binds in
  `surf_r4f.log`).

### Measured (RTX 3060, LOVE 11.5, the USA disc's 5,402 textures in cache 43, built-in, FULL)

| | time | on disk | albedo | normal + height | AO / rough / metal | ids |
| --- | --- | --- | --- | --- | --- | --- |
| round 3, 2x (cache 40) | 544 s | 1,442 MB | 691 | 450 | 198 | 103 |
| round 4, 2x | 944 s | 1,436 MB | 603 | 507 | 231 | 95 |
| round 4, 4x (maps at 2x) | 841 s | 2,071 MB | 1,240 | 506 | 230 | 95 |

4,907 enhanced, 495 kept, 0 failed. Safety check (2x): 4,394 textures kept as blended, 474 with
regions replaced by the edge scaler, 39 replaced whole (4x: 4,428 / 460 / 19). Mean edge-scaler share
by class: metal 0.91, panel 0.92, paint 0.92, matte 0.65, skin 0.41, fabric 0.46, stone 0.44. Raw
network against the source (box-down) PSNR / SSIM by class -> final: skin 34.3 / 0.970 -> 51.7 / 0.998,
fabric 31.6 / 0.949 -> 45.6 / 0.997, stone 34.0 / 0.950 -> 45.3 / 0.995, metal 32.1 / 0.957 -> 43.9 /
0.994, panel 34.6 / 0.962 -> 44.6 / 0.990. The estimate now multiplies the time by 1.63 with
TEXTURE-AWARE on (2x: 944 s predicted for 944 s; 4x: 944 s for 841 s); its bytes matched (1,436 /
2,199 MB predicted for 1,436 / 2,071 MB).

### Kit

`G:/Gen2Recomped/scratch_claude/colosseum/tex4` (NOTES.txt). Crops `shots/final_*.png` (original
nearest | round-3 built-in | round-3 x4plus | round-3 x4plus-anime | round-4), in game `shots/ab_*.png`.

## Texture round 5: what remains

1. The network's larger worm structures in noisy textures (the Poke Ball banner a8dd203f) are damped,
   not removed: a structure test at 2 - 4 texel scale.
2. The region / prior thresholds were tuned on 23 textures; a wider sample (Pokemon bodies, signs in
   Pyrite / Agate) should be checked at 4x.
3. A real phone run (still no device); TEXTURE-AWARE's cost on LIGHT is extrapolated (x1.63).
4. The preview (ENHANCE THIS ROOM) reads only the models whose materials use the room's textures, so a
   blink image there is baked with kind "other" until a whole run.

## Graphics round 9: the real game in Dolphin, and the remaster (2026-12-14)

Ground truth this round comes from the real game: the official Dolphin 2609b (portable, scratch only,
never in the repo) running the user's own disc, driven by hand-built input movies (DTM) and captured
from its render window at the end of each movie (Dolphin pauses there). Kit: `scratch_claude/colosseum/gfx9`
(`NOTES.txt`). Changed graphics files only (GfxSettings, Gfx, GfxPost, GfxOptions); new test
`tests/colosseum_gfx9_test.lua` (85 checks). No hook lines in shared files, no cacheVersion bump.

### Reaching the spots in the real game

* A DTM movie per spot, built from a tiny input script (`dol/dtm.py`: wait / tap / hold / stick). Two
  header fields matter for a hand-made movie: `tickCount` (playback ends when the CPU's ticks pass it:
  0 ends it at once and Dolphin silently switches to recording) and the controller bit for port 1.
  The pad's stick 0 is not "full down" for this game (it reads as centre); 40 is.
* Reached: the title, the menus, the opening scenes, **Outskirt Stand** (S1_out) with Wes in control,
  the Outskirt Stand bar scene, and a **battle in Phenac Stadium** (M1_water_colo, BATTLE NOW from the
  main menu, command phase). Captured at 1x and at 3x internal resolution.
* Not reached: Phenac plaza, the Pokemon Center, a lab / garage, Realgam dome 5. Each needs the story
  played on (Willie, the drive to Phenac, ...) through blind input; the bar's talk loop cost ten runs
  already. With no memory-card save of the user's to load (and none written: the movies answer NO to
  creating a save so every run starts the same), these are left for a round with a save file.

### What the real game shows, and what changed

| spot | real game | ours before | round 9 |
| --- | --- | --- | --- |
| Phenac Stadium floor (centre, mean RGB) | 236, 229, 203 | MEDIUM 237, 229, 203; HIGH 252, 243, 223; NG 254, 246, 228 | HIGH 240, 229, 201; NG REMASTER 245, 235, 210 |
| Phenac Stadium, HIGH / next-gen | no stage shadow on the floor | the roof ring's shadow map shadow over half the floor | gone (ROOM SHADOWS = GAME) |
| Phenac Stadium, classic (round 36) | flat floor | dark wedge shapes (vertex x material product) | unchanged: MATERIAL COLOURS = GAME RULES (MEDIUM and up) already matches |
| Outskirt Stand sky | bright blue, white clouds | round 36 grey-dark sky | MEDIUM and up already right (GAME RULES) |
| Outskirt Stand train window | dirty glass over the whole window, light band at the top | black band at the top | open (below) |
| Phenac fountain / channels | scrolling water | - | the models agent's UV scroll shows in classic, HIGH and next-gen (`gfx9/shots/ma_diff.png`) |

Rules behind the fixes:
* **ROOM SHADOWS = GAME** (SCENE, default): the game paints rooms' and stages' shadows into their
  vertex colours / textures (the Outskirt Stand wheel and ramp shadows are there in the round-36 path,
  which has no shadow code) and the real Phenac Stadium floor has none from its roof ring, so rooms and
  battle stages no longer cast into the shadow map; people, POKeMON and field props still do. CAST
  FROM ROOMS keeps round 8.
* **BLOOM FROM = HIGHLIGHTS ONLY** (POST, default): the bright pass started at 0.78 (LDR) / 0.9 (HDR)
  with a 0.25 knee, so a white stadium floor bloomed into itself and lifted the whole picture 13-18
  levels. Now only what is brighter than the game's white blooms (0.96 / 1.05, knee 0.08). ROUND 1
  keeps the old pass.
* **NEXT-GEN STYLE = REMASTER** (NEXT-GEN, default): see "Remaster".

Still different (evidence in the kit, not fixed):
1. **The Outskirt Stand train window**: in the real game the window is covered by its glass (room part
   with render mode 0x60006012, texture 146ba04a..., alpha 0.4, vertex colour source) showing the dirty
   glass picture with a light band at the top; ours shows the interior with a black band at the top.
   Making that part opaque in our harness did not change the window, so the window we see is another
   part or the glass is placed / culled differently - for the MODELS agent (geometry / UVs), with
   `gfx9/shots/win_cmp.png`.
2. **Outskirt Stand pavement** reads brighter and warmer in the real game (216, 218, 183 vs ~176-212,
   184-216, 176-200 here) and the distant cliffs are hazier in the real cut-scene view; no fog for
   S1_out is on the disc (rooms / event cameras), and the camera framings differ, so this is noted, not
   tuned.
3. Our walking camera is the port's follow camera (the game's field camera is code, not ported), so
   field comparisons are close framings, not the same picture. The battle comparison uses the port's
   battle camera on a double battle while the real capture is a single battle.

### Remaster

The direction: the real game's art and mood, at modern quality. What a REMASTER means here:

| feature | state |
| --- | --- |
| Faithful base colours (GAME RULES material source, GAME COLOURS reflections/water) | done (r3, r8), checked against Dolphin this round |
| No double shadows: baked room shadows kept, dynamic shadows only from people / POKeMON / props | done (r9 ROOM SHADOWS) |
| Bloom only on real highlights | done (r9 BLOOM FROM) |
| NEXT-GEN STYLE = REMASTER: relief 1.0, surface depth 0.5, parallax without self-shadow, SSAO low, probe low, stage floor detail off, CHARACTER SHADING (rim light, skin / cloth sheen) on - only for rows the player has not changed | done (r9) |
| 60 fps / high-refresh animation | already smooth: joint clips are sampled at fractional frames (dt x 60) and the HSD curves interpolate (linear / spline keys); constant keys step as in the game. Material clips step by the game's rule (0.5 frames a tick, image swaps) |
| Per-pixel light, shadow maps, SSAO, SSR, probe reflections, TAA, DoF in scenes, HDR + tone map | done (r1-r8), every row toggleable |
| Higher internal resolution / upscale | done (RENDER SCALE, 3D RESOLUTION, UPSCALE FSR-style) |
| Crisp UI art (upscaled window / font art through the texture agent's accessor) | next |
| Widescreen-safe HUD | next (the HUD is the story agent's; the 3D views already fill any aspect) |
| Smoother silhouettes (normal smoothing / subdivision on people and POKeMON) | next (LOVE 11 has no tessellation; needs a load-time mesh step) |
| Per-area mood grading from real-game captures | next (needs captures of more areas: a save file) |

Triptychs (real game | our classic | our HIGH + next-gen REMASTER), same spots:
* Phenac Stadium battle: `gfx9/shots/tri_bat.png`
* Outskirt Stand: `gfx9/shots/tri_out.png`
* Round 8 vs 9 at HIGH and NG ENHANCED in the stadium: `gfx9/shots/fix_bat_high.png`

### Measured

RTX 3060, LOVE 11.5, v-sync off, no cap, the run loop's 1 ms sleep switched off in the harness
(NOSLEEP; it measured 1.9 ms per sleep here, and 15.6 ms while the harness window was hidden - which
capped round 9's first run at 64 fps), 120 frames, MEDIAN frame ms; other agents' LOVE processes on
the GPU. Spots def (Phenac plaza with its people) / pool / lab / pc / garage / battle
(`gfx9/logs/time9_*.log`, `py/timing9.py`):

| | 1280 x 720 | 1920 x 1080 |
| --- | --- | --- |
| LOW | 1.3 / 1.4 / 1.5 / 1.7 / 2.2 / 3.9 | 2.3 / 2.2 / 2.5 / 2.2 / 2.1 / 3.9 |
| MEDIUM | 2.4 / 2.5 / 1.6 / 1.4 / 2.5 / 4.5 | 3.6 / 3.9 / 2.5 / 2.3 / 2.3 / 3.7 |
| HIGH | 6.2 / 5.7 / 3.0 / 2.5 / 3.3 / 5.7 | 8.2 / 8.2 / 4.9 / 4.2 / 3.2 / 4.9 |
| NG REMASTER | 6.3 / 6.5 / 4.0 / 4.0 / 4.7 / 6.1 | 10.5 / 10.6 / 6.6 / 5.1 / 4.3 / 5.4 |
| NG ENHANCED | 6.1 / 6.2 / 3.8 / 5.3 / 4.7 / 6.2 | 10.4 / 19.3* / 6.4 / 5.6 / 5.0 / 6.4 |

(* one noisy spot.) Per pass, GPU-synced, mean of the spots, NG REMASTER: 720p scene 5.33, shadow
0.98, SSR 0.38, bloom 0.30, SSAO 0.26, probe/env 0.22, TAA 0.14, guard 0.13, composite 0.12, tone map
0.10, output 0.09; 1080p scene 8.09, shadow 1.47, SSR 0.62, bloom 0.43, SSAO 0.40, env 0.29, TAA 0.25,
composite 0.18, guard 0.17, output 0.15, tone map 0.15. REMASTER is 0.5-0.6 ms cheaper than ENHANCED
in the scene pass (gentler parallax, SSAO low). Every config stays under 11 ms at 1080p (90+ fps).

Phenac at 46 fps (the models agent's run): the material animation costs nothing measurable here
(MatAnim off: def MEDIUM 3.9 / NG 10.8 ms vs on 2.4 / 6.3, i.e. noise from other GPU users), and the
plaza draws in 2.4 ms (MEDIUM) / 6.3 ms (NG). With the run loop's sleep left on, the same spot read 9.0
ms (battle 15.2): the per-frame `love.timer.sleep(0.001)` takes 1.9 ms on this PC with the window shown
and 15.6 ms when Windows throttles a hidden / background window, which is what a 46 fps reading looks
like. That is main.lua's run loop (not a graphics pass); noted for the owner of main.lua.

### Phones / LOW

Phone path (JIT off, Android faked, LOW, 1280 x 720, average ms; def / pc / garage / battle): 3.32 /
2.75 / 2.78 / 5.43 (round 8: 3.70 / 3.20 / 3.20 / 5.09). Nothing of round 9 runs on LOW (no shadows, no
bloom, no next-gen); the battle's +0.3 ms comes with the models agent's 20 animated models (blinks).

### Pad and keyboard

The three new rows are ordinary OPTIONS / launcher rows: Up/Down or D-pad / left stick to reach,
Left/Right or A to change (no new input code).

### Kit

`G:/Gen2Recomped/scratch_claude/colosseum/gfx9` (NOTES.txt): `dol/` (DTM builder, Dolphin runner,
captures), `fh/` (LOVE harness: CLEAN full-window view, spot player offsets + FOV, STAGE swap,
STAGEHIDE / HIDEPARTS, MAOFF, NOSLEEP), `timing9.sh`, `py/` (sheets, timing tables).

## Round 10: what remains

1. A memory-card save of the user's (or a longer movie) to reach Phenac plaza, the Pokemon Center, a
   lab / garage and Realgam dome 5 in Dolphin (the PC panel, the lit labs, the water).
2. The train window (MODELS agent lead above) and the Outskirt Stand pavement / haze.
3. Remaster: crisp UI art via the texture agent's accessor, normal smoothing on low-poly people /
   POKeMON, per-area mood from captures, the widescreen HUD with the story agent.
4. Round 8 leftovers: a second probe per large town, refraction / foam at the falls, the paint guard's
   white outline, warm-up during the room fade.

## Texture round 5: crisp mechanical edges, organic grain, one readback (2026-12-14)

User report after round 4: faithful but SOFT on panels, keys, signs and screen text; the network's
worm-like strokes still visible on noisy textures (the Poke Ball banner, sand, stone); 2x went from
544 s to 944 s. Round 5 is in new files (`TexEdge5`, `TexEdge5Shaders`, `TexUi5`); the only changes to
round-4 files are the dispatch line in `TexEdge.refine` and the job / plan / store / screen hooks in
the texture agent's own files. No hook lines in shared files were added.

### Files

| file | what |
| --- | --- |
| `src/colosseum/tex/TexEdge5.lua` | NEW: the round-5 refine (analyse, denoise, crisp edge scaler, back-projection, blend + sharpen, safety check with ONE readback, grain), CPU mirrors for the tests |
| `src/colosseum/tex/TexEdge5Shaders.lua` | NEW: AXIS (test), EDGE_UP5, REGION5, BLEND5, SHARPEN, DENOISE, GRAIN, RESID5, STAT, UI_UP, UNPREMUL |
| `src/colosseum/tex/TexUi5.lua` | NEW: crisp UI / window art and fonts for the remaster (edge scaler in premultiplied RGBA, no network) |
| `src/colosseum/tex/TexEdge.lua` | `refine` hands over to TexEdge5 when the plan has `crisp` |
| `src/colosseum/tex/TexEnhance.lua` | plan `crisp` / `grain` (no grain on characters); `prepAware5` (one bake run for class + ids, shares kept); the network sees the denoised source; method `+e5g`; encoders up to 6 (FULL); the encoder thread writes the PNG itself on a real folder; back-pressure 3 per thread; the source class hints the maps' class |
| `src/colosseum/tex/TexEnhanceBake.lua` | `classify`: `p.classHint` (a mechanical source class) wins for room / prop surfaces |
| `src/colosseum/tex/TexEnhanceStore.lua` | settings `crisp`, `grain` (default on) |
| `src/colosseum/tex/TexMaterial.lua` | `TM.uiImage(img, scale)`, `TM.uiScaleFor(screenH)` (VERSION 2) |
| `src/ui/colosseum/TexEnhanceScreen.lua` | rows CRISP EDGES, ORGANIC GRAIN |
| `tests/colosseum_tex5_test.lua` | 71 checks, invented data; `colosseum_tex4_test` method checks now pass `crisp = false` |

### Each step (TexEdge5.refine, per texture)

A. **Analyse** (original size, before the network): ids + class from ONE bake run (round 4 ran the
   bake twice: the class in `prepAware`, the ids again in the refine); REGION5; PRIOR (round 4).
B. **Denoise** (organic, ORGANIC GRAIN): where the 3x3 residual RMS is over 0.02 - 0.05, the 5x5
   structure tensor is NOT coherent (coherence under 0.2 - 0.5: a dither or speckle, not an edge or a
   line) and the prior is under 0.55 - 0.85, the network sees a 5x5 bilateral whose range sigma grows
   with the noise (max(0.2, 2.5 x RMS)). The first try gated on the two-colour hardness: a black /
   white dither IS two colours, so the banner was never denoised. Not on characters (the residual
   near a 1-texel eyebrow came back as a staircase).
C. **EDGE_UP5**: round 4's two-colour scaler plus the AXIS TEST: the binary membership's transitions
   per row / per column of the 4x4 window; when every row that has one has it at the same column (and
   the same for columns) the shape is axis-aligned (a rectangle, an L corner, a 1-texel line or dot)
   and the coverage is the NEAREST texel's membership - at an integer scale every texel boundary is an
   output-pixel boundary, so that is the exact area coverage: square corners (Catmull-Rom's 0.5
   contour rounds an outer corner), straight seams, lines and dots at full contrast in place. Only on
   mechanical texels (prior 0.5 - 0.8) and never on characters. A staircase (the transition moves from
   row to row) still gets round 4's Gaussian (straight diagonals). The contrast gate falls to 0.03 -
   0.06 on very clean windows (bimodality 0.85 - 0.97; round 4: 0.05 - 0.12): the lab's light-grey
   seams. AA ramp 0.75 output pixels (characters 1.0). The flat bilateral no longer touches hard texels.
D. **Back-projection** (round 4) toward the (denoised) source.
E. **BLEND5** (mechanical base 0.75, round 4 0.6) + **SHARPEN**: unsharp mask (5x5 taps spaced
   max(1, scale/2) output pixels) clamped to the per-channel range of the 2x2 source texels around the
   pixel (it can only push a soft step toward the source's own colours; a pixel already outside is not
   pushed further). Amount 1.4 x smoothstep(0.45, 0.8, prior); 0 on organic texels and characters
   (sharpening a drawn curve toward the 2x2 texels re-draws the staircase).
F. **Safety check** (round 4's DOWN / CMP / MASK / SAFEMIX and decision; the whole-texture fallback
   now takes the better of the edge scaler and the Catmull-Rom reference, and keeps the result when
   neither is better - round 4 always took the edge scaler, which on very smooth textures (reference
   ~60 dB) was worse still) against the source the refine
   used; every mean is drawn into a 10 x 1 rgba32f statistics canvas (`textureLod` of the last mip) and
   read back ONCE (round 4: ~12 readbacks). The reference is now plain clamped Catmull-Rom with every
   uniform sent (round 4's reference inherited the edge scaler's flat filter through the shader's
   leftover uniforms).
G. **Grain** (organic): the residual the denoise removed (source - network input) is put back so every
   source texel's block averages EXACTLY that texel's residual (the box-downscale returns the real
   source): 75 % Catmull-Rom of the residual re-centred per block + 25 % nearest, plus cells (1 output
   pixel at 2x, 2 at 4x) each copying the residual of a source texel picked by a hash within 6 texels
   (the source's own grain values and colours) minus the mean of the block's cells, x 0.85 x the grain
   weight; clamped to the 3x3 source range +- 0.03. The report's final numbers are measured AFTER the
   grain against the real source.

**Approximate**: all thresholds are heuristics tuned on the round-4 real set (23 textures) by eye and
by the check's numbers; the axis test sees a 4x4 window only (a stepped curve whose steps are 2+ texels
long reads as corners on mechanical textures - kept square there on purpose); the grain is a
statistical copy (value distribution, colour, locality), not detail the disc has; the grain feeds the
PBR bake, so sand / stone heights carry more speckle than round 4.

### Remaster accessor (UI art, fonts)

`TM.uiImage(img | imageData, scale)` -> an Image with `dpiscale = scale` (getDimensions = the
original size: quads, sprite batches and nine-slices keep working) made by `UI_UP` + `UNPREMUL`
(two-colour model in premultiplied RGBA, axis test, Gaussian on staircases, nothing invented).
`TexUi5.installGameUi(scale)` patches `field/GameUi.image` so every menu atlas and font loads crisp;
the game does not call it - it is the graphics agent's remaster switch. Cost on this PC: all 52 menu
atlases at 2x in 0.73 s (0.46 s GPU + readback), once.

## Graphics round 10: the TEV colour stage, widescreen HUD, crisp UI, area mood (2026-12-14)

New files: `render/gfx/GfxTev.lua` (the TObj TEV colour stage), `render/gfx/GfxHud10.lua` (HUD LAYOUT),
`render/gfx/GfxUi10.lua` (CRISP UI), `render/gfx/GfxMood10.lua` (AREA MOOD), `tests/colosseum_gfx10_test.lua`
(143 checks, invented data). Changed graphics files: `GfxSettings` (4 rows), `Gfx` (installs), `GfxPost`
(mood uniforms). One hook line in a shared file:

| file | where | what it does |
| --- | --- | --- |
| `src/colosseum/render/CmdlMesh.lua` | `CM:draw`, the per-part loop, after `sh:send("rgbMask", ...)` | `if CM.partHook then CM.partHook(sh, p) end -- gfx` (per-part uniforms: GfxTev) |

No cacheVersion bump by graphics (44 stays; the MODELS agent's `.ctev` files are in 44 imports made
after its round-4 code landed - an older 44 cache simply has no TEV records and draws as round 9).

### TEV COLOURS (SCENE row, default GAME, every preset incl. LOW)

The game's TObj TEV colour stage (FORMATS "TObj TEV colours", "The .ctev file"): the texel colour becomes
`D + lerp(A, B, C)` before the colour map - on the disc always A = TEV0, B = KONST, C = the texel colour,
D = 0. Interface with the MODELS agent (they own the import and the animation):
`models/TevColor` puts the base map's record on the CmdlMesh part (`part.tev`), MatAnim plays the KONST /
TEV0 tracks into it (lab / garage pulses) and `TevColor.term(part)` reduces it; GfxTev sends that term
per draw. How it reaches every path: CM.PIXEL (the source every scene shader is built from: classic,
GAME RULES, next-gen variants, skinned buckets, previews, probes) gets five uniforms and one line after
the texel fetch at install, before any shader is built; CmdlMesh's own round-2 shader is rebuilt through
the CM.shader wrapper. Uniforms are sent only for parts with a stage (and once to switch off), no table
per draw. Not drawn: the alpha stage (none active on the disc), stages on environment maps (5 descs) and
third TObjs (not drawn by the port).

Seen in the harness (cache 44 with `.ctev`; `gfx10/shots`): the lab / garage light strips pulse with the
game's KONST tracks (`fin_gar_pulse.png`; `fin_med_gar1.png`: the D1_garage_1F walls lit by the KONST
255 phase, grey see-through in round 9 - 27 % of the pixels change), the hotel and the Pyrite PC panels
take their tints (`fin_med_hotel.png`, `fin_med_pc2.png`: 2-5 % of the pixels); Pyrite's town
(`fin_med_mtn.png`) barely changes (3 parts). Not checked
against Dolphin: none of these rooms is reachable without a save (below). The rooms that are (Outskirt
Stand, its bar, Phenac Stadium) have 0-2 TEV parts and do not change (mean pixel difference < 0.4).

Cost: within noise (A/B in one session, 1280 x 720, median ms: Phenac MEDIUM 3.03 on / 3.12 off, lab
1.62 / 1.46, garage 1.01 / 1.13; NG REMASTER Phenac 9.20 / 9.17).

### More real-game ground truth (Dolphin)

* **No save file**: the memory card is empty and saving needs a PC in the game; four more movies (w1-w4,
  `gfx10/dol`) from the bar did not get Wes out of the bar's talk loop (the TV news scene plays, then A
  re-opens the barmaid's talk; the stick does nothing while it is open). Phenac plaza, the Pokemon
  Center, a lab / garage and Realgam dome 5 stay uncaptured. **A memory-card save of the user's** (a
  Dolphin GCI folder or a .raw card with a Colosseum save past Phenac) would let the next round capture
  them directly; asked for in the round report.
* **Re-checked after the PEDesc fix (cache 44)**: the Outskirt Stand train window now matches the real
  game (dirty glass, the light band at the top, the seats faint behind it: `win_cmp10.png`; round 9's
  black band is gone). Phenac Stadium (`tri_bat10.png`): MEDIUM / HIGH / NG unchanged by the fix (the
  stage's additive parts are the screens and the waterfall). Outskirt Stand (`tri_out10.png`): sand
  matches at MEDIUM / HIGH (220, 219, 155 real vs 219, 220, 167 / 223, 217, 155); the pavement stays
  cooler and darker (217, 218, 174 real vs 201, 200, 182 HIGH) - a per-material difference, not a grade.
  NG REMASTER's sand is too yellow (blue 139 vs 155): the next-gen light, not the area.
* The bar (S1_shop_1F, `gt3_probe.png`): the whole-interior mean matches (118, 92, 44 real vs 117, 94, 47);
  the real game clears to black behind the room (the harness clears to blue-grey) and its TV shows a
  picture (ours: a plain green screen - the TV's image animation is the MODELS agent's).

### HUD LAYOUT (DISPLAY row, default WIDESCREEN)

The game's windows sit in a 640 x 480 space centred in the view. WIDESCREEN moves each battle HP box
sideways by the extra width on its side, so it keeps the game's distance to the screen edge; message
boxes and the command menu stay where the game put them in the 4:3 frame; at 4:3 nothing moves. No
story-agent file is edited: Battle19's `hpBox` (called through its module table) is wrapped with a
`translate` inside GameUi's transform (`hudcmp.png`, 1920 x 1080). The field's bar already uses the
full width (FieldSkin). GAME keeps round 9.

### CRISP UI (DISPLAY row, default AUTO)

The texture agent's UI edge scaler (tex/TexUi5, round 5: no network, every output colour a mix of the
source's) through its own switch `installGameUi(scale)`: menu atlases and fonts at 2x up to 1440 px tall,
4x above. AUTO skips phones and screens up to ~504 px tall; ON forces 2x; OFF = the game's atlases.
Guarded: without the module nothing happens.

### AREA MOOD (POST row, default FROM REAL-GAME CAPTURES)

A per-area gain / saturation / gamma in the tone-map pass (HIGH and next-gen; MEDIUM / LOW have no post
pass), only for captured areas. Measured honestly it is nearly neutral: Outskirt Stand stays at 1.0 (a
warm gain fixed the pavement as much as it spoiled the sand: mean error 7.2 vs 7.5 levels), the bar
1.01 / 0.99 / 0.95, the stadium 1.0. The mechanism is there for the areas a save file will let us
capture.

### Not done this round

* Smoother low-poly silhouettes: LOVE 11 has no tessellation; needs a load-time subdivision of skinned
  meshes (weights interpolated) - round 11, off on LOW / phones.
* Per-area mood for Phenac / labs / Pyrite / Realgam: needs captures (a save).

### Measured

RTX 3060, LOVE 11.5, v-sync off, no cap, run-loop sleep off (NOSLEEP), 120 frames, MEDIAN frame ms, other
agents' LOVE processes on the GPU (round 9's numbers were taken with fewer). Spots def (Phenac plaza) /
pool / lab / pc / garage / battle (`gfx10/logs/time9_*_r10.log`):

| | 1280 x 720 | 1920 x 1080 |
| --- | --- | --- |
| LOW | 2.3 / 2.9 / 2.3 / 2.2 / 1.8 / 4.5 | 1.8 / 1.4 / 2.6 / 2.1 / 1.6 / 3.0 |
| MEDIUM | 3.8 / 4.1 / 2.5 / 2.4 / 2.0 / 3.7 | 3.0 / 2.7 / 2.5 / 2.0 / 1.6 / 3.2 |
| HIGH | 8.9 / 8.2 / 4.9 / 4.8 / 3.1 / 5.4 | 5.6 / 7.2 / 4.9 / 4.1 / 2.6 / 4.0 |
| NG REMASTER | 10.2 / 10.0 / 6.3 / 5.3 / 4.3 / 6.1 | 7.1 / 7.9 / 6.3 / 4.6 / 3.7 / 5.1 |
| NG ENHANCED | 9.9 / 10.4 / 6.3 / 5.1 / 4.7 / 6.1 | 7.4 / 10.8 / 6.4 / 4.5 / 3.9 / 5.4 |

(1080p reading lower than 720p = GPU sharing noise between runs.) Per pass, GPU-synced, mean of the spots,
NG REMASTER 720p: scene 7.05, shadow 1.48, SSR 0.43, bloom 0.38, SSAO 0.35, probe/env 0.29, TAA 0.17, guard
0.16, composite 0.14, tone map (+ mood) 0.13, output 0.11; 1080p: scene 6.67, shadow 1.12, SSR 0.52, SSAO
0.39, bloom 0.37, env 0.25, TAA 0.23, composite 0.17, guard 0.14, tone map 0.14, output 0.14. TEV: within
noise (above). Every config under 11 ms (90+ fps).

Phone path (JIT off, Android faked, LOW, 1280 x 720, median ms; def / pc / garage / battle): 2.85 / 1.71 /
1.45 / 3.11, with the round-10 rows off 2.67 / 1.67 / 1.32 / 2.72; a second battle run with the order
swapped: on 3.18 / 2.76, off 2.42 / 2.80 - noise of +-0.4 ms, no measurable cost (round 9: 3.32 / 2.75 /
2.78 / 5.43).

### Kit

`G:/Gen2Recomped/scratch_claude/colosseum/gfx10` (`NOTES.txt`): own cache 44 import (`app/`, `run_imp.sh`),
`fh/` harness (TEVSCAN = the scratch stand-in TEV data from `lua/tevscan10.lua` keyed by texture hash -
only for before the import; ambiguous in most rooms), `dol/` (movies w1-w4), `py/` (pair / tri sheets,
timing tables), `logs/`, `shots/`.

## Round 11: what remains

1. A save file (the user's, or a longer movie that gets past the bar) -> Phenac plaza, the Pokemon
   Center, a lab / garage, Realgam dome 5, Pyrite in Dolphin; check the TEV tints and pulses there,
   then per-area mood from those captures.
2. The Outskirt Stand pavement (per-material: its material colour / vertex colours vs the game's), NG
   REMASTER's over-yellow sand, the bar's black clear colour.
3. Smoother silhouettes (load-time subdivision, desktop only); TEV on environment maps (5 descs).
4. Round 8 leftovers: a second probe per large town, refraction / foam at the falls, the paint guard's
   white outline, warm-up during the room fade.

### Measured (RTX 3060, LOVE 11.5, the USA disc's 5,402 textures in cache 43, built-in, FULL)

The kit's store is on an external USB HDD that other agents' runs were also writing to (disk queue
over 1,400 %, GPU 5 % busy during the slow stretches), so whole-run wall times are NOT comparable
with round 4's. The same 600 textures (the first 600 by hash), runs back to back:

| 600-texture sample, 2x | wall | GPU-side refine per texture | encoder wait |
| --- | --- | --- | --- |
| round-4 code (start of round) | 90.8 s | refine 42 ms + ids bake 24 ms (no sync) | 7.7 s |
| round-3 path (start of round) | 80.0 s | - | 10.4 s |
| round 5 (final job) | 90.9 - 91.6 s | refine 26 ms + ids bake 7.7 ms | 27.9 s |
| round-4 refine, round-5 job | 95.9 s | refine 39.5 ms + ids 23.8 ms | 27.8 s |

GPU work per texture is down by about a third (one bake run instead of two, one readback instead of
~12, no report-only passes); what remains is the network (~55 ms) and PNG encoding + writing (now in
up to 6 threads, written by the threads). Whole disc 2x: 4,907 enhanced, 495 kept, 0 failed,
1,449 MB (round 4: 1,436 MB); wall ~3,350 s on the contended HDD (not representative). 4x on the
sample: 257 MB vs 191 MB at 2x -> whole disc ~1,950 MB (round 4: 2,071 MB); 295 s for the sample.
Safety check on the whole disc (2x): 2,913 kept, 1,576 with regions replaced, 160 whole by the edge
scaler, 258 whole by Catmull-Rom (smooth textures); 238 textures carry a grain weight over 0.05.
The real set (box-down PSNR vs the source): panels / machines / signs +4 - 6 dB (lab panel 44.0 ->
49.7, garage atlas 40.9 -> 45.9, PC sign 40.4 -> 45.6), banner 31.3 -> 32.1, sand 53.5 -> 54.1, faces
-1.5 to -1.7 dB (42.3 -> 40.6; same look in the crops - the stricter plain reference masks more
regions). The external tool path (realesrgan-x4plus, the round-1 copy, nothing downloaded) runs
through the round-5 refine (3 textures, 0 failed; no grain - its input is not denoised).

### Kit

`G:/Gen2Recomped/scratch_claude/colosseum/tex5` (NOTES.txt). Crops `shots/final5_mech_b2.png`,
`final5_org_b2.png`, `final5_mech_b4.png`, `final5_org_b4.png` (original | round 4 | round 5), in game
`shots/ingame5_lab_wall.png`, `ingame5_gar.png`, `ingame5_lab.png`, `ingame5_pc.png`, UI
`shots/ui5_atlas_pieces.png`, `ui5_fonts_zoom.png`, maps `shots/pbr_grid_r5_b2.png`.

## Texture round 6: what remains

1. The banner at 4x still shows some worm shapes (the grain cells are 2 pixels; the Catmull-Rom part of
   the residual reads as blobs): a structure test at 2 - 4 texel scale or a smaller cell.
2. The axis test squares stepped arcs on mechanical textures (the PC sign's circle at 4x): a longer
   window (6x6) to tell a corner from a curve.
3. Faces lose 1.5 dB against the plain reference (look unchanged): re-tune the per-region margins for
   characters.
4. The grain feeds the PBR bake (more speckle in sand / stone heights): bake from the pre-grain albedo.
5. Speed is now bound by PNG encoding / disk; a faster encoder (or fewer map files) is the next step.
6. Round 5 leftovers of round 4: a real phone run; the preview's blink images.

## Texture round 6: Android black textures (2026-12-17)

USER BUG: "ENHANCING TEXTURES on ANDROID turns EVERYTHING BLACK." Desktop works.

**Cause.** Phones run LOVE highdpi (conf.lua: Android always does; iOS sets it), and a canvas made
without `dpiscale` takes the screen's DPI scale (2 - 3.5 on a phone, 1 on a desktop window). The
enhancer's own canvases named none - TexEnhance's pass canvases (pre-process, alpha, COMBINE), the
network's two activation arrays + input tile + output, the 2x halving, the 8-bit readback canvas, the
detail map. Each was DPI times bigger in pixels than in units; the shaders mix pixel coordinates
(`love_PixelCoord`, `screen`) with sizes sent in units, and the readback returns the full pixel size.
Every stored albedo came out DPI times too big with the real picture in its top-left 1 / DPI^2 and the
rest (0, 0, 0, 1): ~97 % black. Reproduced on the desktop with the phone emulation below: at DPI 2.75
a 128 px texture's albedo was 704 x 704 (planned 256), mean 1.8 / 255; the PC room, the summary's Espeon
and the battle went black (`shots/tex6_old_*_enh.png`). TexEdge / TexEdge5 / the bake already used
`dpiscale = 1` (as the rest of the port does), so only the albedo path broke.

**Fix** (`src/colosseum/tex/TexCaps.lua`, new; anchored edits in the tex files only):
* `dpiscale = 1` on every enhancer canvas (TexEnhance, TexEnhanceNet, TexEnhanceExternal).
* A store entry whose albedo / maps are not the planned size (`w x scale`, maps `w x mapScale`) is never
  loaded (`TexCaps.entryOk`; the decoded PNG's size is checked too) and a run / room preview makes it
  again - stores the old code wrote on a phone heal themselves. The ENHANCE TEXTURES screen counts them
  ("MADE WRONG BY AN OLDER VERSION").
* SELF-TEST before every job / room preview (`TexCaps.selfTest`, cached per session and settings): a
  32 x 32 invented texture through the very path the run uses (pre-process, network, TexEdge5, bake);
  result size, mean colour (+-0.08), near-black share (< 2 %), maps' size and normal z are judged. On a
  fail - and when the static check fails (GLSL 3 / GLES 3, array textures, rgba16f render targets,
  rgba32f images, 4 draw buffers, texture size) - ENHANCED TEXTURES switches itself off, the settings
  keep `unsupported = "<TexCaps.VERSION>|why"`, the originals stay, and OPTIONS / the screen / the
  preview corner say "NOT AVAILABLE ON THIS DEVICE: why". START tests again; a newer TexCaps.VERSION
  re-tests a device marked by an older one. 36 ms on the RTX 3060 (0.1 s in the GLES context).
* GLES precision: LOVE's GLES pixel header is `precision mediump float` (fp16 on Mali / Adreno) with
  lowp samplers. Every enhancer shader is built through `TexCaps.glsl3`: on GLES only, highp defaults
  after the pragma, and `effect()` keeps LOVE's prototype precisions (mediump / lowp) but reads uv and
  screen again in highp (`VaryingTexCoord.st`, `love_PixelCoord`). Desktop GL: the source is byte-for-
  byte round 5's. The scene patch's cotangent frame uses `TEXHP` (highp on GLES, empty on desktop):
  in fp16 its squared length (~1e-6) flushed to 0 and phones never showed the baked normal map.
* GLES has no rgba32f render targets (NVIDIA's GLES context neither): TexEdge5's statistics canvas is
  rgba16f there (`TexCaps.statsFormat`) - before, the whole texture-aware path failed on phones and
  quietly fell back to the plain network.

**Phone emulation** (scratch `tex6/fh/esshim.lua`, harness only): NVIDIA's GLES 3.2 context
(`LOVE_GRAPHICS_USE_OPENGLES=1`), JIT off, getOS = Android, plus: canvases without dpiscale get DPI
2.75 (SHIMDPI); texture lookups and the pixel coordinate rounded to fp16 (11-bit mantissa, range,
flushed subnormals); a phone's format answers (no DXT / BC, no 32-bit float canvases, 4 draw buffers,
4096 px); mode `nohalf` also drops rgba16f canvases. Arithmetic between lookups is not rounded (the
shim is a lower bound of fp16 loss). Note: NVIDIA's GLES driver does compute some mediump maths in
fp16 (a divide by 6e-8 gave inf in the shim's first version).

**Results** (kit `tex6`): phone path before | after - PC room `tex6_old_field_enh.png` (black) |
`tex6_new_field_enh.png`; summary `tex6_old_summary_enh.png` (black Espeon) | `tex6_new_summary_enh.png`;
battle `tex6_old_battle_enh.png` | `tex6_new_battle_enh.png`; no-rgba16f device: original textures +
"NOT AVAILABLE ON THIS DEVICE: NO 16-BIT FLOAT RENDER TARGETS" (`tex6_pv_nohalf_after.png`); an old
black store loads as the originals and the preview remakes it (`tex6_s_heal_load.png`,
`tex6_pv_heal_after.png`). Desktop GL: the room preview's 60 store PNGs are pixel-identical before /
after; scene shots differ only at the run-to-run noise level. Tests: `tests/colosseum_tex6_test.lua`.

## Texture round 7: what remains

1. A real phone run (Mali, Adreno, PowerVR): the fp16 arithmetic the shim does not round, lowp
   samplers on PowerVR, the self-test's one-frame hitch (estimated 0.5 - 2 s), driver shader compile
   of the highp sources.
2. iOS (Metal-backed GLES, Retina DPI): same fix by construction, never run.
3. Round 6's list (banner worms at 4x, stepped arcs, faces, grain into the bake, encoder speed).

## Texture + platform round 7: phones show the store, the import thread, the Switch (2026-12-18)

USER REPORTS: (1) "ENHANCED TEXTURES on ANDROID: it builds, but the game looks like nothing changed";
(2) Android 17: "module 'src.colosseum' not found" from the import worker thread; (3) make the
renderer and texture options work within the Switch's GPU / driver limits.

**1. Cause.** `TexEnhance.wanted()` refused every texture cache on TEXTURE SIZE HALF and every frame on
the LOW preset ("LOW keeps the originals"). A phone starts on LOW (`GfxSettings.defaultPreset`) and
LOW is TEXTURE SIZE HALF, so on Android / iOS the store was built and counted, and no room, battle or
summary ever loaded an enhanced texture; the in-game PREVIEW's swaps were refused by the same check
("DONE: 0 SHOWN"). Round 6 proved its fix on MEDIUM and never met it. **Fix** (`src/colosseum/tex/
TexFit7.lua`, new; anchored edits in TexEnhance): ENHANCED TEXTURES ON shows them on every preset.
On HALF the enhanced albedo is drawn once into a canvas of half its size (GPU 2x2 box, GPU mips;
dpiscale 1) - a 2x store shows at the original's full size, a quarter of the memory (PC room: 8.8 MB
instead of 35.1 MB). At LOW's 540-line render the halved and the full-size store look the same
(crop mean difference 0.01). Notes on the OPTIONS row and the ENHANCE TEXTURES screen updated.

**2.** The coordinator's change (cacheVersion in `ColosseumLauncher.manifest`, fallback require of
`src.colosseum.init`) verified. Proof (kit `tex7/imp`): the real `rom_import_worker.lua` (loaded from
its source, every require logged) in a love.thread with `love.filesystem.setRequirePath("?.lua")` and
`package.path = "?.lua"`, graphics module off: the probe `require("src.colosseum")` fails with the
Android message; the full import of the USA disc COMPLETES (117 src modules, 126 requires, none
failed; 68 s; 13,676 files = shared_cache72 minus the launcher's marker; done stamp cacheVersion 72).
Without the manifest value the fallback loads `src.colosseum.init` and also completes. No module on
the import path requires a package by its directory (`tests/colosseum_tex7_test.lua` scans them).
Also: iOS opens its picker bridge for a disc (it copies any file to picked_rom.gb, as Android's);
the Switch imports with the phones' memory caps (`import/Speed`).

**3. Switch / GLES renderer** (`src/colosseum/render/gfx/GfxCaps7.lua`, new): the device is asked once
(compile / create the smallest thing per feature) and `Gfx.eff()` is limited to it (shadow map and
render size under the texture limit, MSAA / anisotropy within the device, NEXT-GEN only with readable
depth + 2 draw buffers, room probes only with cube canvases, PARALLAX DEPTH only where a GLSL 1 pixel
shader may write `gl_FragDepth`). On every GLES context the "|z" next-gen variants failed to compile
("'gl_FragDepth' : undeclared identifier": the variants are GLSL ES 1.00 sources) and the models fell
back to the classic shader; now the variants compile and next-gen draws (`tex7_ng_es_phone_*`).
Desktop GL: nothing clamped (`capped nil`). The round-6 HIGH + NEXT-GEN black frame (mean 1.1) does not
reproduce on today's tree (mean 59.7 before the fix, 53.2 after). The Switch (`getOS() == "NX"`) starts
on LOW and builds enhanced textures with the LIGHT budget, as a phone.

**Emulation** (kit `tex7`, SPEED 1, judged shots): phone = NVIDIA GLES 3.2 + tex6 esshim fp16 + DPI 2.75 +
getOS Android + JIT off + the cache in the save folder; graphics settings NOT forced (fresh file = LOW).
Before: PREVIEW "DONE: 0 SHOWN", the room loaded again with 0 enhanced (`wanted false`). After: field
18 shown, reload 18 loaded (8.8 MB, 34 halved), summary 7, battle 40; crops `crop_fit_table.png`,
`crop_field_floor.png`. Switch (getOS NX, desktop GL, JIT off): LOW, 18 / 7 / 40 shown, self-test ok.

## Texture round 8: what remains

1. Real devices: an Android phone (the store showing on LOW; the halving canvas on Mali / Adreno /
   PowerVR), an iOS device (picker bridge with a 1.4 GB disc copy), a Switch (which context love-nx
   gives - desktop GL or GLES -, the probe answers, LOW's frame rate, the homebrew heap during import),
   the PS5 runtime (ps5-opengl).
2. NEXT-GEN on fp16 phones: the shim shows banded walls / speckled floors (mediump maths + lowp
   samplers in the variants); highp defaults for the variants on GLES, as TexCaps.glsl3 does for the
   enhancer.
3. Linux without zenity / kdialog: IMPORT DISC opens nothing (cancel and "no dialog" look the same, as
   for cartridges); dropping the file on the window works.
4. Round 7's list above (round 6 leftovers).

## Graphics round 11: the multi-texture TObj chain, ALPHAMAP NONE, HIGH's grade (2026-12-15)

### TEXTURE LAYERS (user bug: Spinda's eyes)

An MObj's TObjs form a chain; the port drew two of them (the base map and the first reflection /
highlight map). 488 MObjs on the disc (108 DATs; 44 POKeMON incl. Spinda, Groudon, Rayquaza,
Magcargo, Cacnea, Kirlia, Deoxys, Entei; rooms incl. Phenac's fountains, the Realgam domes / tower /
outside, the magma and cloud stages) stack up to five more, each with its own texture, UV set
(TObjDesc +0x0C: GX_TG_TEX0 + n -> the vertex's TEXn), matrix, colour / alpha map op, blending, TEV
desc. Census: scratch `gfx11/lua/census11.lua` (none comes before the base in the chain; sets TEX1 -
TEX5; DIFFUSE layers ALPHA_MASK / BLEND / MODULATE / ADD with alpha NONE / MODULATE, 28 SPECULAR
BLEND maps (Groudon, Magcargo), 17 EXT reflection ADD layers; 122 with an active TEV colour stage).

* Import (`render/gfx/GfxLayersImport.lua`, no love.*): HsdScene keeps the extra layers per material
  (at most 4; 5 MObjs have a 5th, dropped) and, per vertex, the UV pair each layer reads (slot k =
  layer k's set). CmdlFormat.build appends a `GXL2` trailer (FORMATS ".cmdl layer trailer"); a model
  without layers is byte-identical. MatAnimImport numbers an extra layer's TexAnim target 2 + k.
* Run time (`render/gfx/GfxLayers.lua`): CM.VERTEX / CmdlSkin's vertex stage get `GxUvA` / `GxUvB`
  (two vec4 attributes attached from a second mesh) and pass them on; CM.PIXEL gets the DIFFUSE layers
  after the base colour + its TEV stage, the EXT layers after the environment map, and the SPECULAR
  chain after lighting (material specular colour -> its SPECULAR maps' ops -> times the GX specular
  light: x^2 / (s/2 + (1 - s/2) x^2), x = N.H, eye at infinity, per infinite light). CmdlSkin's classic
  skinned builder is replaced by the same code on the patched source; GfxTev's classic, GAME RULES,
  next-gen variants, previews and probes all build from the patched sources. Per part the layer
  uniforms are sent only for parts with layers (and switched off once on the next part without).
  MatAnim: `GfxLayers.anim` applies an extra layer's image / translate / scale / TEV tracks (Spinda's
  eye strip, Cacnea's mouth strip, Phenac's scrolling caustics); `restore` puts it back.
* Ops (HSD colour map / alpha map): colour 1 ALPHA_MASK lerp(prev, t, t.a), 2 RGB_MASK lerp(prev, t,
  t), 3 BLEND lerp(prev, t, blending), 4 MODULATE prev * t, 5 REPLACE t, 6 PASS, 7 ADD prev + t * t.a,
  8 SUB; alpha 1 ALPHA_MASK, 2 BLEND, 3 MODULATE, 4 REPLACE, 5 PASS, 6 ADD, 7 SUB. RECONSTRUCTED (not
  traced in start.dol): ADD / SUB weighting the texel by its alpha; the specular light formula is the
  GX SDK's GXInitLightShininess with the battle's infinite lights (which lights the game marks specular
  is not read). Next-gen variants skip the GX specular (their own highlights light the colour).
* Row TEXTURE LAYERS (SCENE, GAME / OFF; default GAME, personal).
* Before / after (gfx11 kit): battle draw `shots/sheet_spinda_loudred_r11.png` (before | after MEDIUM |
  after HIGH + next-gen), `zoom_bat_patcheel.png` (spiral eyes, ear spirals, mouth), `zoom_bat_magcargot.png`
  (specular sheen), `zoom_bat_sabonea.png` (Cacnea's face marks + mouth: NOT Dolphin-checked),
  `crop_groudon.png` (SPECULAR maps), `cmp_view_rayquaza.png` (small); rooms `cmp_l11c_M1_out_medium.png`
  (fountain caustics: two scrolled copies multiplied - sparser, darker than round 10's single copy),
  `cmp_l11c_D4_dome_5_medium.png`, `cmp_l11c_D4_tower_1F_1_ultra.png` (floor light layers). None of these
  is in Dolphin's reach without a save (Dolphin only gets to the Outskirt Stand bar).

### Loudred's nose (user bug)

Not a layer: Loudred's snout is an RGBA8 32x32 whose top two thirds are alpha 0 over an opaque
material with ALPHAMAP NONE. models/TexAlpha (models r5) drew it with no alpha cut and the "replace"
blend - which writes the texel's alpha 0 into the battle canvas, and the canvas is composited by
alpha: the snout came out see-through (black clear behind = the "dark notch"). GfxLayers now sets the
texel alpha to 1 for such parts in the shader (`gxlNoTexA`), so the fragment alpha is the material's,
as GX outputs it. The same holds for all 113 base maps of that kind (71 .pkx incl. Whismur, Wes, the
gym leaders, Pidgeot, Gyarados, Rayquaza). Works on the existing cache (no re-import needed).

### Rooms after models r5 + the black clear colour, against Dolphin

* Outskirt Stand (Dolphin s24): sand / pavement means real (218, 216, 153) / (209, 213, 198); MEDIUM
  (218, 216, 153) / (210, 212, 195) - exact; HIGH was (221, 214, 141) / (218, 215, 193): HIGH's
  colour GRADE (saturation 1.08 + warm-highlight split) - not the models r5 rule. The grade is now
  hue-neutral (contrast curve + vignette kept): HIGH (214, 213, 151) / (211, 213, 198).
  `logs/sand.log`, `sand2.log`, shots `g10_sand_e_*.png`, `g10_sand2_e_*.png`.
* The bar: clears to black like the real game (`tri_bar11.png`); interior means unchanged from round 10.
* Phenac / PC / lab / dome 5: no Dolphin capture (still needs a memory-card save).

### Measured (RTX 3060; mean / median ms per frame, layers OFF -> ON)

720p MEDIUM Phenac 4.04 / 4.00 -> 3.94 / 4.00, Realgam outside 3.04 / 3.00 -> 3.33 / 3.01; NG
(HIGH + next-gen) Phenac 7.78 / 7.57 -> 7.25 / 7.01, Realgam 4.41 / 4.13 -> 4.92 / 5.00. 1080p NG
Phenac 8.21 / 8.00 -> 7.94 / 8.00, Realgam 4.55 / 4.74 -> 4.91 / 5.00. Phone emulation (JIT off, LOW):
Phenac 3.50 / 3.51 -> 3.58 / 3.54, Realgam 3.07 / 3.00 -> 3.12 / 3.00, tower 5.88 / 6.00 -> 6.18 / 6.00.
Medians move by at most one ms step; the cost is the layered parts' texture fetches only.

## Round 12: what remains

1. Dolphin captures of a battle with Spinda / Cacnea / Groudon (Cacnea's face marks are unverified).
2. Which lights the game marks specular (the SPECULAR chain uses the battle's infinite lights); the
   specular chain in next-gen variants; Groudon's bump TObj (GX indirect stage) still not drawn.
3. A 5th extra layer (5 MObjs); a base map whose UV set is not TEX0 (44 MObjs) still reads TEX0.
4. NG REMASTER sand still too yellow (blue 136 vs 153): the next-gen key light, not the grade.
5. Round 10 leftovers: smoother silhouettes, TEV on environment maps, the save-file captures.

## Graphics PBR round 1: surface depth that shows, NPC brightness (2026-12-22)

User reports: "the PBR textures aren't actually showing the depth, the textures look like they're baked with them
and flat though with the graphic enhancements on"; "with next gen mode on some npcs look darker than they should".
New file `render/gfx/GfxPbr1.lua`; test `tests/colosseum_pbr1_test.lua` (72 checks inside LOVE, 65 in plain Lua).
Anchored `-- pbr1` lines in Gfx (variant patch after GfxLook7's), GfxSurface (frame state, depth per kind, per-draw
character flag, debug ids, sendFrame), GfxHeight (bevelled height pass, cache key `b<MAPV>`), GfxSettings (row,
debug views, REMASTER exception, PARALLAX cost note); `tests/colosseum_gfx9_test.lua` updated for the REMASTER
exception (reason in the test). No cacheVersion change; nothing read from the disc.

### What was wrong (measured with debug views, kit `scratch_claude/colosseum/pbr1`)

1. **The maps were bound and the frame was right, but the height was only groove lines.** MAPS BOUND: 98 of 114 draws
   in M1_out carry a run-time map; FRAME SIGN is correct (round 5). The NORMALS / RELIEF views show the height map
   (GfxHeight) is `1 - groove + 10 % luminance detail`: brick, paving and stone faces were perfectly flat between
   1 - 2 texel mortar lines. The lit result is an emboss filter on a flat picture - the "baked" look.
2. **Baked (vertex-lit) surfaces - almost every town surface - were re-lit by ONE light** (key / sun, colour ratio,
   45 % ambient floor). The room's point / spot lights never touched their normals, their highlights came from the
   key only, and the base light term also used the perturbed normal (relief counted twice in places).
3. **REMASTER halved SURFACE DEPTH** (1 original texel): parallax over a 1-texel groove moves nothing visible.
4. **The material AO (cavity) darkened the whole lit colour** (min with SSAO in the composite), not the ambient.
   TexEnhanceBake does NOT bake AO or height into the albedo (its DE-LIGHT even removes baked shading); the store's
   ORM AO went through the same path as the cavity.
5. **NPCs:** people / POKeMON with their own light set (all checked had the GX light channel: DRAW FLAGS view) were
   additionally darkened by the shadow map's self-shadow at a 0.62 floor on the side away from the key light - on top
   of the game's own light that already shades that side (back-lit NPCs 7 - 12 % darker than NEXT-GEN off, more in
   ENHANCED style without the rim light). SSAO, the character detail maps and the tone map were ruled out (each turned
   off: no change). The other suspects (material kind, skinned normals, ignored light set) were checked: kind = person
   / pokemon, normals fine (WORLD NORMAL view), the light set is used (the `l` term is the game's).

### What PBR round 1 does

* **Height (SURFACE RELIEF MODEL = DEPTH + PER-PIXEL LIGHT, default):** the line-supported groove is blurred wide
  (2 original texels) into a **bevel**: faces slope down towards their mortar; plus a third of the band-passed
  luminance (the GROOVE pass's fine band and a ring of 8 taps at 1.5 texels): grain, pits, chips. Built in the same
  GPU passes (3 more), same budget, disk-cached under a new key.
* **Light on baked surfaces:** the game's colour times (A x AO + sun N.L x self-shadow + sum of point lights' w N.L) /
  (A + sun Nflat.L + sum w Nflat.L): per-pixel normals for the sun (elevation held low, the round-6 relief light) AND
  every room point / spot light (weighted by attenuation x brightness), relative to the flat surface so the game's
  mean colour stays; the cavity AO only in the ambient share (A = 0.3). The base term uses the flat normal.
* **Highlights:** the room's point lights add Blinn-Phong x Fresnel highlights on baked surfaces too (key light as
  before), the gloss varied per texel by the height (crevices rougher, raised faces a little smoother).
* **Depth per material kind** (x SURFACE DEPTH x RELIEF STRENGTH): stone 1.6, ground 1.2, wood 0.85, panel 0.5, metal
  0.35 - masonry and rock strongest, painted panels and metal subtle. REMASTER no longer halves SURFACE DEPTH with the
  new model (`GfxSettings.REMASTER_PBR_KEEP`); ROUND 9 keeps it.
* **Parallax occlusion mapping** is round 5's (PARALLAX / PARALLAX STEPS rows, distance / grazing / texel-size fades,
  silhouettes unchanged); with the bevelled height it now shows. Its cost is in the row's help text.
* **NPC fix:** character draws (`ngPbrChar`, not room / stage / prop) keep a mean-keeping shading term: shadow-map
  self-shadow floor 0.85 instead of 0.62, characters without a light channel 0.9 + 0.2 N.L instead of 0.66 + 0.5 N.L.
* **Debug views** (SURFACE DEBUG VIEW): ALBEDO ONLY, WORLD NORMALS, N.L (RELIEF LIGHT), HIGHLIGHTS ONLY, DRAW FLAGS
  (R character, G light channel, B room-lit), RE-LIGHT FACTOR, FINAL / GAME COLOUR.
* **OFF:** SURFACE RELIEF MODEL = ROUND 9 sends `ngPbrOn = 0`; every new term is a mix / branch on it (inside LOVE the
  test draws a triangle through the variant with and without the patch: identical pixels). Below next-gen nothing of
  this runs. **OpenGL ES:** the point-light loops (and the function indexing uniform arrays by a parameter) are
  compiled out (`#ifndef GL_ES`); the bevelled height, sun relief and ambient AO remain. The three height shaders use
  the plain `effect()` prototype (LOVE's mediump one on ES).

### Measured (RTX 3060, 1280 x 720, v-sync off, no cap, run-loop sleep off, 120 frames, MEDIAN frame ms, SPEED 1)

| spot | NEXT-GEN off (HIGH) | NG REMASTER, round 9 relief | NG REMASTER, PBR round 1 | + PARALLAX + SELF-SHADOW, 24 steps |
| --- | --- | --- | --- | --- |
| Phenac plaza M1_out (run 1 / run 2) | 7.98 / 5.91 | 10.29 / 7.83 | 10.22 / 10.34 | 10.62 / 10.46 |
| Outskirt Stand S1_out | 2.56 | 3.37 | 2.70 | 3.21 |

GPU-synced scene pass, M1_out: round 9 12.4 / 10.1 ms, PBR round 1 11.9 / 11.3, + POM 24 steps 11.7 / 12.3 (other
agents' LOVE processes shared the GPU: noise about +-2 ms). The new model is within the noise; parallax with
self-shadow at 24 steps adds about 0.3 - 0.5 ms. Not measured: a Colosseum+ road (`road_r1` is not a vanilla room the
field harness can load) and a battle (the harness's battle start stays in the intro phase this round - its frames were
not drawn, numbers discarded).

### Kit

`scratch_claude/colosseum/pbr1`: fh/ (field harness, steps_pbr.lua: SPOTS with an NPC index, configs, debug views,
timing), app/ (real-app driver, field_steps_chars.lua: Colosseum+ NPCs NG off / on + mask), xd/ (XD driver, tourp.lua),
lg/ + lgrun.ps1 (the test inside LOVE), py/charlum.py (character-pixel brightness from the DRAW FLAGS mask).
Sheets: shots/sheet_pbr1_before_after.png, sheet_pbr1_debug_views.png, sheet_npc_before_after.png.

### What remains

1. A Colosseum+ road and a battle in the timing table (harness battle start, + rooms in the field harness).
2. The cobble plaza (dense dark-gap texture) was already strongly raised in round 9 and changes little.
3. Short / dotted mortar still reads as pits on some paving (line support keeps fragments).
4. Stone kinds are rough: highlights on masonry are faint by design; wet / polished stone has no kind.
5. XD (same runtime, kit pbr1/xd, cache 22 pinned in scratch): characters go through the variant (the NPC fix
   applies: within -8 % .. +19 % of NEXT-GEN off), but XD ROOM geometry does not reach the next-gen variant at all
   (the debug views leave it untouched in M5_out): no surface maps / relief on XD rooms yet - an XD room draw path item.


## Texture round texwhole1: ENHANCE WHOLE GAME in game, Pokemon XD's textures (2026-12-22)

User request: "Add the enhance whole game row to the in game graphics menu also set it up for xD gale of darkness as well".

**In game** (`src/colosseum/tex/TexWhole1.lua`, new; one `-- texwhole1` line at the end of `TexEnhance.optionRows`):
OPTIONS > GRAPHICS > ENHANCED TEXTURES has ENHANCE WHOLE GAME right after PREVIEW: ENHANCE THIS ROOM. Its value is the
store's state: NONE / PARTIAL n % (entries against the estimate's count) / DONE, with the size. A (Enter, tap) opens the
launcher's whole-game screen (`ui/colosseum/TexEnhanceScreen`) over the paused game, on START with the estimate (disk + time)
above it; START asks, then runs with the progress bar, PAUSE (P / pad Y) and CANCEL (Esc / B). Closing returns to the
menu. A finished run writes `whole = { done, scale, method, count, total, seconds, at }` into the store index (an extra
field; the bake / map formats are unchanged), switches ENHANCED TEXTURES on and swaps the room on screen at once
(`TexEnhance.swap`, the preview's mechanism: 49 textures in M1_out); every later room loads the store. GfxOptions'
methods are wrapped while the screen is open (draw over, keys / pad / mouse / touch / wheel / text to the screen).
TexEnhanceScreen: the chosen row is scrolled into view (pad and keyboard reach START / REMOVE on any window size),
`opts.title` (the game's name), `opts.focus`.

**Pokemon XD, per game, never mixed**: while XD runs (`Xd22Settings.activate / deactivate`, one line each) the enhancer
reads `xd_save/xd_tex.lua` (seeded once from `colosseum_tex.lua`), the store in the cache is `xd/enhanced/` (the cache's
prefix), a picked folder gets an `xd` subfolder (`Store.backend` wrapped; Colosseum's folder layout unchanged). The
pipeline (decode, de-light, upscale, PBR maps, material kinds from XD's own models) reads XD's index unchanged - XdImport
writes the Colosseum index shape. The run-time load wrap (`TexCache._load`) already serves XD's field, battles and menus
(XD loads through TexCache). XD's OPTIONS > GRAPHICS page (`Xd22Options`, `-- texwhole1` lines) has ENHANCED TEXTURES
on / off (A or LEFT / RIGHT), PREVIEW: ENHANCE THIS ROOM, ENHANCE WHOLE GAME; the launcher's drawer has ENHANCE TEXTURES
(XD) once XD is imported (the same screen on XD's cache + settings, Colosseum's back on close). XD's GRAPHICS HUB (F10)
shows the Colosseum rows, on XD's store.

**Store index past LuaJIT's limit** (`src/colosseum/tex/TexIndexIo.lua`, new; two lines in TexEnhanceStore): XD's whole
store (8,032 entries, 6.3 MB index) did not load ("main function has more than 65536 constants") - the store read as
NONE and nothing loaded enhanced. `saveIndex` now writes the same data with the entries filled by closures of 400
(5.3 MB, loads in 0.19 s); an older single-table index past the limit is read by a small parser of the store's own
format (0.7 s, no code run from the file). Colosseum's 5,223-entry index was just under the limit.

**Measured** (kit `scratch_claude/texwhole1`, RTX 3060, built-in 2x, FULL budget, every default, run from the in-game
screen with the field drawn under it; up to six other agents' LOVE processes shared the GPU / disk):

| game | textures (made / kept) | time | store | estimate shown |
|---|---|---|---|---|
| Colosseum (cache 78) | 5,223 / 497 | 827 s (14 min) | 1,470 MB | 1,493 MB, 16 min |
| XD (cache 22) | 8,032 / 515 | 3,936 s (64 min) | 1,977 MB | 2,199 MB, 24 min |

XD's run was disk-bound: the cold reads of the in-place shared cache took ~1 s a file (warm: 0 ms), so the model scan
alone took 700 s (Colosseum's cache was warm). Close-ups (SPEED 1, fixed frame step): `shots/sheet_colosseum_closeups.png`,
`sheet_xd_closeups.png`, full frames `sheet_*_onoff.png`; field M1_out / M5_out, a battle each; field 49 / 117 and battle
96 / 194 textures loaded enhanced.

**What remains**: XD ROOMS do not reach the next-gen variant (GFX-PBR r1's finding), so XD rooms show the enhanced
ALBEDO only - their normal / height / roughness maps are made and stored but not bound until the XD room path draws
through the next-gen variant (PBR r2). XD characters / Pokemon go through the variant and bind their maps. Estimate
constants are Colosseum's (XD's time was 2.7x the estimate here, mostly cold disk). Not run live: the launcher drawer's
XD entry (tests only).

## Graphics PBR round 2: XD rooms through NEXT-GEN, the missing timings, slabs not pits (2026-12-22)

New file `render/gfx/GfxPbr2.lua`; test `tests/colosseum_pbr2_test.lua` (31 checks inside LOVE, 26 in plain Lua, XD
owners included). Anchored `-- pbr2` lines: GfxSurface (the two whole-model backdrop tests go through
`GfxPbr2.backdrop`), GfxPbr1 (the height model's LINE pass + tuning, `MAPV` 3 -> 4: maps cached by round 1 are rebuilt
once). No cacheVersion change; nothing read from the disc.

### 1. XD rooms through the next-gen path

**Why XD rooms never reached it.** XD's rooms take Colosseum's draw path all the way (Field.loadRoom -> CmdlMesh.load,
Field.draw -> CmdlMesh.draw -> the variant, GfxSurface.bind per part) - no separate XD draw path, no other material
class. What differs is the MODEL: graphics round 8 made any model taller than 900 units a SKY / BACKDROP model
(`GfxSurface.isBackdrop`: drawn in the game's colour - no surface map, no per-pixel light, no debug view). Colosseum's
sky domes are models of their own; XD keeps its sky dome / mountain panorama INSIDE the room model, so the whole room
passes 900 and every one of its parts was drawn as a backdrop. Measured (kit pbr2/xd, tourq.lua): M5_out's bounds are
6,000 x 1,323 x 6,000 - 120 of its 159 draws went the backdrop way, the surface maps bound only on the 34 character
draws; the battle stage T1_ancient_colo: 46 of 82 draws backdrop. The other XD rooms checked (M1_out Phenac 134 tall,
M2_out 488, M5_labo_1F 125) were not caught by the rule and already bind maps.

A second, settings-only cause in round 1's XD kit: XD keeps its own GRAPHICS document (`xd_save/xd_gfx.lua`, seeded
from Colosseum's on first run) and the kit's copy had SURFACE MAPS = OFF / ENHANCED TEXTURE MAPS = OFF (not the
defaults). With the shipped defaults (RUN TIME) every XD room binds its maps; this round's runs use them.

**Now (GfxPbr2):** the room of an XD field and the stage of an XD battle are never a backdrop AS A WHOLE; their sky /
panorama PARTS still are, through models/Sky23 (XD r23's per-part shell test). Every other part takes Colosseum's
rules: surface maps (run-time height or the store's maps when SURFACE MAPS = ENHANCED STORE - the TEX-WHOLE XD maps
can now bind on rooms), baked surfaces re-lit by the per-pixel normal (sun + room lights), AO on the ambient only,
material kinds from the part's GX flags and texture (GfxMatClass: M5_out stone 125 / ground 4 / metal 3 / wood 2,
the lab's panels 129). Colosseum / COLOSSEUM+ models keep round 8's rule. NEXT-GEN off: the backdrop test only runs in
the next-gen variant - identical. `GfxPbr2.ON = false` restores the old rule (comparisons).

After: M5_out 149 of 159 draws bind maps (5 sky parts backdrop), T1_ancient_colo 57 of 82 (23 sky parts). Sheets:
`shots/sheet_xd_before_after.png` (M5_out + the stage: colour, RELIEF, DRAW FLAGS / WORLD NORMALS - untouched before),
`shots/sheet_xd_rooms_after.png` (M5_out, M1_out, M2_out, M5_labo_1F, the stage: HIGH / NEXT-GEN / RELIEF).

### 2. Timings (RTX 3060, 1280 x 720, v-sync off, frame cap lifted in the kit, run-loop sleep off, 120 frames, MEDIAN ms, SPEED 1)

The real app this time (launcher -> COLOSSEUM+ slot / XD save): the field harness's battle never left the intro
because the app's own key events drive it (the harness sent keypresses to the field object); `road_r1` loads through
`PlusField:roomIndex("plus:road_r1")`. FrameCap's 160 fps ceiling quantised round 2's first numbers (6.25 ms) - the
kit lifts it. Other agents' LOVE processes shared the GPU: about +-2 ms of noise, compare within a row.

| spot | NEXT-GEN off (HIGH) | round 9 relief | PBR (round 1 + 2) | + PARALLAX + SELF-SHADOW 24 |
| --- | --- | --- | --- | --- |
| Colosseum M1_out (the + slot, real app) | 16.55 | 22.33 | 26.13 | 23.62 |
| COLOSSEUM+ road_r1 | 12.37 | 14.04 | 16.97 | 17.87 |
| Colosseum battle (id 22, M1_gym_1F_bf, command phase; the idle camera moves) | 5.27 | 5.09 | 5.99 | 6.11 |
| XD M5_out | 6.96 | 8.13 | 6.74 | 7.00 |
| XD M1_out (Phenac) | 9.81 | 12.46 | 12.18 | 10.94 |
| XD M2_out | 7.54 | 9.63 | 9.70 | 9.69 |
| XD M5_labo_1F | 7.15 | 9.26 | 9.52 | 8.80 |
| XD battle (id 14, T1_ancient_colo) | 5.14 | 4.42 | 4.17 | 4.53 |

The PBR model costs about what round 9 does (within the noise either way); parallax with self-shadow at 24 steps adds
0 - 1 ms. The Colosseum app numbers are higher than round 1's field-harness ones (the whole app: COLOSSEUM+ systems,
HUD, the loaded machine).

### 3. Dotted mortar read as pits

The bevel (round 1) blurred EVERY groove fragment into a slope: on paving whose texture has short dark dashes (the
pink brick ring and slab margins of Phenac's plaza) each dash became a round dimple - pits instead of slabs. Now the
LINE pass tells lines from fragments: the line support is tested again at 2.2 x the reach on both sides of the texel
(4 directions). Only LINES feed the bevel and keep the full groove depth; a FRAGMENT keeps 30 % of its groove and no
bevel (a shallow mark); the luminance detail keeps 50 % where it goes DOWN (dark specks) and all of it where it goes up
(`P1.LINE_LONG`, `P1.FRAG`, `P1.PIT`; 1 / 1 / 1 = round 1 exactly - the test checks both). A first try, a gap bridge
closing dashes into lines, joined neighbouring dashes into bigger blotches (dropped). Sheets: `shots/sheet_pbr2_pits.png`
(round 1 / round 2 on two views + the HEIGHT view), `shots/sheet_pbr2_pits_zoom.png`.

### 4. Earlier user-visible fixes still hold

* **Sky (XD r23 Sky23):** the sky parts stay backdrops (5 in M5_out, 23 on the stage); no black wedge or sky over
  the foreground in the shots. (A black band along the horizon behind M2_out's rocks is the same in NEXT-GEN off.)
* **NPC brightness (Colosseum, round 1's fix):** character pixels (DRAW FLAGS mask), COLOSSEUM+ slot in M2_out, 4 NPCs
  from two sides: NEXT-GEN / NEXT-GEN off = -2 % .. +23 % (one back-lit view 2 % darker, the rest brighter)
  (`shots/sheet_colo_npc.png`).
* **XD characters, no darkening:** character pixels (DRAW FLAGS mask), M2_out, 4 NPCs + the player from two sides:
  NEXT-GEN / NEXT-GEN off = +0.3 % .. +24 % brighter in all 11 views, none darker (`shots/sheet_xd_npc.png`).

### Kit

`scratch_claude/colosseum/pbr2` (lean: shared_cache78 copy, shared_xd23 copy, the + slot): fh/ (field harness:
PBR2BEFORE=1 = round 1's height), app/ (real app: field_steps_time.lua timings + battle, field_steps_chars.lua,
field_steps_combo.lua), xd/app/tourq.lua (XD rooms + battle: BEFORE=1 = GfxPbr2 off, TIMING=1) and tourp.lua (XD
characters), py/charlum.py.

### What remains

1. The XD rooms' kinds are Colosseum's classifier (flags + texture statistics); XD-only materials (the lab's glass
   walls, metal grating) have no kind of their own.
2. Short dashes now read as shallow marks; a dash pattern that IS the joint layout (dotted mortar between every slab)
   loses its bevel - flatter slabs rather than pits.
3. Timings on this machine are noisy (shared GPU); a quiet-machine pass would tighten the table.
4. The exemption covers the field's room and the battle's stage; a scene-set model drawn by an event player (Event34
   sets) still follows round 8's whole-model rule (not checked in XD).

## Graphics PBR round 3: the PBR model's cost (2026-12-22; finished in round 3b, below)

New `render/gfx/GfxPbr3.lua`; test `tests/colosseum_pbr3_test.lua` (21 checks plain Lua, 26 inside LOVE). `-- pbr3`
lines: GfxPbr1 (light loops, debug-value guard, sendFrame), GfxSurface (sendDraw per part), CmdlMesh (each part's exact
reach at load).

**Where the time goes.** Phenac (M1_out), the + road (road_r1) and the D1 lab have NO point / spot lights (100 disc
rooms have 1 - 4; none has more): the PBR light loops run 0 times there. Round 2's "26 vs 22 ms" was one 120-frame
sample taken right after switching to the new height model, while its bevelled maps were still being built (the
first `pbr` block after `r9`). Back-to-back blocks on this machine drift by 5 - 10 ms within minutes, so the numbers
below alternate the configurations in short blocks (12 rounds x 12 frames each, after 6 settle frames, in one process:
medians and quartiles of 144 frames each; round 2's shader and round 3's both compiled and swapped in place).

| real app, COLOSSEUM+ slot | ROUND 9 | PBR, round 2 shader | PBR, round 3 |
| --- | --- | --- | --- |
| M1_out frame ms (q1 - q3) | 42.08 (35.8 - 49.8) | 41.71 (35.9 - 50.1) | 38.64 (34.8 - 46.2) |
| M1_out scene ms, GPU-synced | 34.40 (29.8 - 40.6) | 34.46 (29.8 - 40.5) | 31.84 (28.8 - 37.3) |
| road_r1 frame ms | 26.62 (22.7 - 32.6) | 26.47 (23.6 - 30.8) | 27.64 (24.9 - 32.4) |
| road_r1 scene ms | 19.75 (16.0 - 24.2) | 19.55 (16.9 - 23.0) | 20.61 (18.4 - 24.3) |

(The machine was heavily loaded: absolute numbers are 2 - 3x a quiet run; the three columns are within each other's
quartiles.) Field harness, M1_out, GPU-synced scene medians over 3 alternations: ROUND 9 10.65, round 2 shader 11.51,
round 3 10.21 ms; D1 lab 5.59 / 5.69 / 6.05.

**What changed (look kept):** the debug views' per-pixel values (KSeen / SpecSeen / LSeen) are computed only while a
debug view is shown; a light with zero weight skips its lobe / Fresnel; per-part light culling (`ngPbrMask`) for the
room / stage parts - a light whose bound on the part (nearest point of the part's exact bounding sphere, angular term at
its maximum, times its brightest channel) is under 2e-4 is skipped. The test draws one triangle with 3 point lights
through round 2's and round 3's shader: identical pixels; mask 0 equals no point light.

**Not finished this round** (the session's shell was lost when the G: drive dropped): the full suite after the pbr3
edits, the frame-level pixel diff (FREEZE in the field harness, kit ready), XD timing with the round-3 shader, and the
XD shot with TEX-WHOLE's stored maps (tourq.lua TEXSTORE / SURFMODE=store ready). Nothing of GFX-PBR reads the enhanced
store's index (TexIndexIo): the binder uses `TexEnhance.maps` / `mapsFor` only.

## Graphics PBR round 3b: the proofs, XD glass and grating, the XLU pass's kinds (2026-12-22)

New `render/gfx/GfxXdKinds.lua`; test `tests/colosseum_pbr3_test.lua` now 41 checks in plain Lua, 46 inside LOVE.
Anchored `-- pbr3 (r3b)` lines: GfxPbr3 (mask cache key, part boxes), GfxMatClass (partFor follows a one-pass draw;
the GfxXdKinds hook), Gfx (`st.drawPass`). No cacheVersion change; nothing read from the disc. Kit
`scratch_claude/colosseum/pbr2` (fh FREEZE / LOOPS / PF configs, xd/app/tourq.lua TEXSTORE / KLOG / BDLOG / XKOFF,
py/sheet_*.py); XD runs on cache 24 (`xd/appdata24`, a copy of shared_xd24).

**FREEZE pixel diff (the look is identical).** Field harness, time stopped (`FREEZE=1`), material animation held
(`MAOFF=1`), TAA off (FXAA: TAA's per-frame jitter alone changes 20 - 40 % of the pixels between two frozen frames),
round 2's light loops and round 3's (skips + per-part mask) swapped in one process, alternated: **0 of 921,600 pixels
differ** in D4_dome_1, M4_subway_1F, D2_magma_2, M3_cave_1F_1, M4_junk_1F, M3_pc_1F (3 point lights each), and in
D4_tower_1F_1 / 2F outside one HUD icon (a blinking mail toast, 0.37 %; round 3 with the mask off = round 3 with it
on, 0 pixels). Sheet `shots/sheet_pbr3_freeze.png`.

**The per-part light cull never culls a disc room.** All 229 disc lights fall off as `1 + k2 d^2` with k2 between
1e-10 and 8e-4 (`lua/scank.lua`): the bound drops under CULL_EPS only 2,500 - 70,000 units away, farther than any
room. It stays (correct and cheap) for the + rooms / mods; the measured gain of round 3 is the skipped zero-weight
highlights and the debug values. Fixed on the way: the parts' mask cache was keyed on the frame's light table (a new
table every frame: every part recomputed every frame); it is keyed on the lights themselves now (record, position,
kind, colour, falloff - `GfxPbr3.sig`).

**XD with TEX-WHOLE's stored textures + maps.** TEX-WHOLE's XD store (texwhole1/stores/xd, 7,211 entries with maps)
in folder mode, SURFACE MAPS = ENHANCED STORE: XD's rooms bind the store's normal maps through GfxPbr2 - M5_out 103
store binds, M1_out 26, M2_out 38, M5_labo_1F 128, the stage T1_ancient_colo 23 (`te` 123 / 106 / 98 / 172 / 70
enhanced textures). (Harness note: the store must be set AFTER XD activates its own settings, and
`TexEnhance.forgetLoaded()` called, as the options screen does - else the backend cached for XD's cache store is
reused.) Parts whose store entry has no normal map get none in STORE mode (M1_out: 26 of 152 room binds) - the
store mode's rule, as in Colosseum. Sheet `xd/shots/sheet_xd_texwhole_pbr.png` (run time / store, colour + RELIEF).

**XD timing with the round-3 shader** (real app, cache 23, 120 frames x 3 alternations, median of the 3 medians, ms):

| XD scene | ROUND 9 | PBR, round 2 shader | PBR, round 3 |
| --- | --- | --- | --- |
| M5_out | 9.47 | 7.62 | 7.82 |
| M1_out (Phenac) | 15.49 | 14.80 | 13.98 |
| M2_out | 16.46 | 17.45 | 14.22 |
| M5_labo_1F | 14.51 | 15.22 | 15.03 |
| battle T1_ancient_colo | 6.88 | 6.26 | 6.82 |

XD's rooms have no point / spot lights in the port (locals 0: GfxLights' document is Colosseum's), so the two PBR
shaders run the same code there; the spread is the loaded machine (rounds alternate within +-2 ms).

**XD material kinds (GfxXdKinds).** Measured with tourq KLOG (every drawn environment part: flags, tint, texture
statistics, box):
* GLASS WALLS read as WATER. XD's labs build glass from untextured translucent parts with a blue / cyan / green
  colour (Krane's lab 2F lift rings, the Cipher lab's capsules and coloured floor panes) - Colosseum's rule calls that
  water (waves, full reflection). XD's outdoor water is drawn the same way (Gateon's harbour) and stays water. Now:
  in a lab / base interior (room name: labo, garage, factory, fort, ship_) such a part is glass; elsewhere a prop
  whose box stands up (height >= 0.6 x its larger side: tanks, capsules) is glass. Part boxes come from GfxPbr3.measure
  (`part.ext3`, at load).
* METAL GRATING read as PANEL / STONE: the Kids' Grid lab floors and fences are a grey lattice texture with alpha holes
  (mean alpha 0.25 - 0.59, spread 0.30 - 0.47). Now: a textured, non-additive part with a grey texture (saturation <
  0.2), holes (mean alpha 0.15 - 0.85), strong lattice contrast (spread >= 0.25) and a light, unsaturated material
  colour is metal (dark tints = the grates' shadow decals, saturated = indicator lamps: unchanged).
Counts: M5_labo_2F water 2 -> 0 (glass 4 -> 6), D1_labo_B1 water 12 -> 0 (glass 4 -> 16), D1_labo_1F water 3 -> 0,
S3_labo_B1up metal 3 -> 6, M6_out (harbour) unchanged. Colosseum untouched; `GfxXdKinds.ON = false` = before. Sheet
`xd/shots/sheet_xd_kinds.png` (before / after, colour + CLASS view).

**Translucent parts took another part's kind (Colosseum and XD).** Story 77's XluPass77 draws a plain room twice
(OPA parts, then the XLU parts after the actors); GfxMatClass.partFor followed the whole part list, so in the XLU pass
it was out of step from the first bind and fell back to "the first part with this texture" - every translucent room
part was classified as (and kept the cache entry of) an opaque part sharing its texture, or the first untextured part.
Gfx now records the draw's pass (`st.drawPass`) and partFor follows that pass's list. Effect on Colosseum (same process,
time stopped): Phenac 9,269 faint pixels (its translucent panes now glass), the D1 lab 64, Pyrite / Agate 0
(`shots/sheet_pbr3_passfix_colo.png`). `GfxMatClass.PASS_FIX = false` = before.

**Event34 sets in XD.** XD has no Event34 event rooms: Ev34Import runs only in Colosseum's FieldImport and XD's cache has
no `colosseum_ev34.lua`, so no Event34 set is ever drawn in XD - nothing to exempt. Every whole-model backdrop XD draws
(tourq BDLOG over 21 rooms + the stage) is a real sky / panorama model: M1_out 1,453 tall, M2_out 2,886, M6_out 2,229,
D3_out / D3_ship_deck 7,652, the stage's 2,061; every room / stage itself is exempt (GfxPbr2) and every prop is under
170 tall. XD r24's TV sets (Xd24StoryImport sets114) are materials of the room model, so they take the room's rule.

### What remains

1. The XD kinds are rules from measured flags / statistics (no material data on the disc): a lab outside the LABS
   names keeps round 2's kinds; standing room water in a lab would read as glass (none seen).
2. XD rooms have no local lights in the port (GfxLights reads Colosseum's light document only) - see round 4.
3. Timings stay noisy on the shared machine.

## Graphics PBR round 4: XD's field rooms lit by their own light sets (2026-12-22, waits for the next XD cache bump)

<!-- pbr4 -->
**Why XD's rooms had no room lights.** XD's cache already HAS Colosseum's light document
(`data/generated/colosseum_lights.lua`, GfxLightsImport): XD r18 (`src/xd/XdImport.lua`, the `-- xd18` collect line)
fills it for the battle-stage archives only (`_bf`, `_colo`: 52 files). GfxLights.forOwner(field) finds nothing for a
field room, so every XD field draws with no ambient / infinite / point / spot light of its own - NEXT-GEN off (CmdlMesh's
classic lit path) and NEXT-GEN alike.

**On the disc.** XD's field rooms keep their lights exactly as Colosseum's: the type-0x02 scene DAT's `scene_data +0x08`
light sets (LObjDesc chains: ambient / infinite / point / spot, GX distance / spot functions) and `+0x0C` fog, plus the
light-set clips (LightAnims). Colosseum's reader (`GfxLightsImport.read`) reads them unchanged. Measured on the USA disc
(kit `lua/xdlights.lua`: the import's own reader over every archive, the disc in place, 2 s): 220 room scene files, every
one with an ambient, 116 with point / spot lights (162 points, 12 spots), 567 infinite lights, clips in the Cipher garages
/ lab, fog in M5_out and the ending scenes.

**Import (NOT done here - for the coordinator's next XD bump, docs/xd/PLAN.md "For the next cache bump"):** drop the
xd18 line's archive filter so `GfxLightsImport.collect` runs for every archive (it already skips `wzx_*`). Same file,
same keys (archive/name); the document grows 29 KB -> 142 KB. No run-time change is needed: GfxLights.forOwner already
finds a field room by its record's archive / name (pinned by `tests/colosseum_pbr4_test.lua`, invented data, 5 checks).

**Verified in the kit with that document** (written to the kit's own XD cache copy as `colosseum_lights_pbr4.lua` and
swapped in / out in one process, tourq `LIGHTS4=1 LSWAP=1`, configs `high` / `highL` / `rem` / `remL`):
* NEXT-GEN off and NEXT-GEN both take the room lights (`room true lit true`; point / spot lights per pixel in NEXT-GEN:
  M3_pc_1F 3, D1_garage_B2_1 2). The Pokemon HQ lab's single point light per floor is black on the disc (a placeholder
  its clips would colour) and is skipped.
* **Dolphin check** (NEXT-GEN off, M5_labo_2F, the player moved to xd11's Dolphin state s10 view): the room lights bring
  the port closer to the disc - mean luminance 60.6 -> 63.2 (Dolphin 77.1; the frames are not pixel-matched: different
  framing, Dolphin's 4:3 picture), contrast 42.8 -> 46.2 (Dolphin 44.5); the panels' lit faces and the floor's light pool
  read as on the disc. `xd/shots/sheet_xd_roomlights_dolphin.png`.
* The Cipher garage B2 (D1_garage_B2_1): ambient 0.10, a dim blue infinite light and two RED spots - the base colours
  of its alarm light sets; the room goes from flat grey to red / blue (the clips' pulse is not played: XD's script VM does
  not feed GfxLights' 191 requests yet).
* Pyrite (M2_out): XD's Pyrite has no night light set (ambient 0.30, white sun + 3 fill lights): slightly darker, warmer.
* Sheet `xd/shots/sheet_xd_roomlights.png` (labs 2F / 1F, the Agate PC M3_pc_1F, the garage, Pyrite: NEXT-GEN off / on,
  before / after).

**Timing** (real app, cache 24, 120 frames x 3 alternations in one process, median of medians, ms):

| XD room | NEXT-GEN off | + room lights | NEXT-GEN | + room lights |
| --- | --- | --- | --- | --- |
| M5_labo_2F | 8.58 | 8.61 | 9.25 | 9.82 |
| M5_labo_1F | 7.81 | 8.15 | 9.35 | 9.37 |
| M3_pc_1F (3 points) | 3.77 | 3.11 | 3.78 | 4.06 |
| D1_garage_B2_1 (2 spots) | 1.50 | 1.54 | 2.28 | 2.21 |
| M2_out | 8.21 | 8.50 | 10.54 | 10.15 |

The room lights cost 0 - 0.6 ms (within the noise).

### What remains

1. The import line (above) - the coordinator's bump; until then XD rooms stay unlit as before.
2. XD's light-set clips (alarms, pulses) need XD's light natives fed into GfxLights.requests.
3. A pixel-matched Dolphin comparison needs a Dolphin state per room (only the opening lab has one).
