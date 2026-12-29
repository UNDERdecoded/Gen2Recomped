# COLOSSEUM+ opening cinematic: "THE AERIE" (cpintro1)

What the user asked for (2026-12-26): a 3D cinematic intro for Colosseum+ that plays **before the prologue and before the
snag-machine theft**. It introduces the main legendaries, **Shadow Mewtwo** and **Shadow Mew**. Their shadow shading differs
from each other's, in the style of XD's Shadow Lugia. They start out held in a **highly polished floating lab**. They break
out, fight their captors, wreck the base and knock it out of the sky. The ruins lie **deep in the desert**. As the base
breaks up, the two rise through the sky fighting each other in a **double helix**, then **split apart in different
directions**. Added the same day: a **capture** act comes before the lab scene. They are **not Shadow when they are caught**.
The captors **turn them into Shadow Pokemon in the lab**, on screen. "Make this extremely polished."

Code: `src/colosseum/plus/intro/` (all new, tagged `-- cpintro1`). Hook: one line in `PlusBoot` (see "Flow").
Nothing taken from the disc is stored in the repo. Mewtwo, Mew, the captors and the sounds are the player's own import,
looked up by id at run time (species 150 / 151 through `FieldSummary17`, sound rows through `ColosseumAudio`). The airship,
the lab, the sky, the clouds, the desert, the particles and the shading are all made in code.

## 1. The look we copy: XD's Shadow Lugia

How XD gives Lugia its Shadow look, as found in this port's XD code:
* **A separately painted model, not a tint.** Species 0xF9 with an unpurified Shadow id is drawn from table row 0x1A1,
  `pkx_darklugia` (start.dol 0x8013EFEC -> 0x80149014 -> 0x8014AEB8; `src/xd/Xd28Dark.lua`). That row's textures are
  repainted. The white body turns a smoky grey-violet. The blue back plates and fin tips turn deep indigo, almost black.
  The belly is the lightest part, a dusty lilac. Overall the hue moves toward violet and the saturation drops, while the
  bright-to-dark structure of the painting is kept.
* **A red eye flare.** Joint 35 has a BRANCH-shown additive billboard (`src/xd/Xd39Xlu16.lua`). It glows over the head and
  ignores depth.
* **The face icon** has a matching dark version (`face249dark`).
* **The battle aura** comes from the Shadow particle banks, not from the model.

We cannot repaint Mewtwo's and Mew's textures (they are disc data), so `CpiShadow` gets the same result at run time with a
**gradient map**:
* Each pixel's lightness is kept. Its colour is replaced from a three-stop ramp: shadow, mid, highlight.
* Pixels with a strong colour of their own (Mewtwo's purple tail and belly, Mew's blue eyes) use a second ramp. This keeps
  the accent areas apart, the way Lugia's plates stay darker than its body.
* An inner rim light picks out the silhouette. Outside it, a soft animated aura of wisps (the Shadow aura) rises from the
  outline.
* The eyes glow red. In screen space, a flare is placed where the head joint projects.
* `amount` (0..1) blends from the normal colours to the shadow look. Act 2's conversion uses it.

| | Mewtwo (Shadow) | Mew (Shadow) |
|---|---|---|
| body ramp (dark -> light) | violet-black #120A1C, ash violet #4A3A63, smoky lilac #9C8BB8 | wine-black #1C0812, dark rose #6E2F55, dusty orchid #C58BB0 |
| accent ramp (tail / belly, eyes) | ink indigo #0A0B26, deep indigo #262B6E, steel blue #5E6BB0 | deep teal #04161A, teal #0F4F55, pale teal #4FA3A0 |
| rim / aura | violet #7A3CFF | magenta #FF3CB4 |
| eye flare | red #FF2A2A | red #FF2A2A |

The two read as one family, Shadow Lugia's family: dark, low saturation, violet-leaning, with red eyes. They are still
told apart at a glance. Mewtwo is cold (violet and indigo). Mew is warm (rose and teal).

## 2. Lore

* **The AERIE** is a floating laboratory owned by the overseas backers the Collector bought from. It is "somebody bigger
  than the Collector", as Rui guesses in SQ56. The Shadow procedure that the Collector later ran was developed there.
  Captain VANE commanded the Aerie's retrieval team.
* **Act 1:** the Aerie's capture rig catches Mew over a sea of clouds, and catches Mewtwo on a glacier peak under an
  aurora. Both are still normal Pokemon.
* **Act 2:** aboard, the lab pumps darkness concentrate into the two containment tubes. Both turn Shadow on screen. The
  procedure "held": their hearts close.
* **Act 3:** they break out, rip the lab apart and bring the Aerie down. It falls far into the Orre desert. Its **ruins lie
  half-buried in the deep desert**, a landmark planned for a deep-desert room (see 5).
* **Act 4:** the two fight upward in a double helix and split. Mewtwo heads west, into the storms that later fuse sand
  into the GLASS LABYRINTH (E14 / LQ18). Mew is weakened in the clash and falls toward the wreck. The Collector's salvage
  crawler pulls it from the ruins, so his "bought from very far away" becomes "salvaged from the Aerie" (E13 / LQ17).

### Text changes (behind the + flag `cpintro.lore`, set when the cinematic plays or is skipped)
Text rows that are swapped while the flag holds. The old lines stay as they are for saves that started before this
(`src/colosseum/plus/intro/CpiLore.lua`; a text override layer, so no data file is edited):

| row | old | new |
|---|---|---|
| lq17.collector_intro[3] | "Let me show you my finest piece - bought from very far away." | "Let me show you my finest piece - pulled from the wreck of the AERIE." |
| lq17.offer_hint | "...a SHADOW MEW in a glass case..." | "The Collector keeps the SHADOW MEW from the AERIE's wreck in a glass case in his crawler's vault." |
| lq18.offer_hint | "Captain VANE's retrieval team has caged a SHADOW MEWTWO..." | "Captain VANE - the AERIE's own hunter - has caged SHADOW MEWTWO in the Glass Labyrinth's heart." |
| lq18.vane_open | "You want SUBJECT 150? It's yours to fight. Cage, release!" | "SUBJECT 150 brought my AERIE down out of the sky. You want it? Fight it. Cage, release!" |
| lq18.lq18_done | "SUBJECT 150 - MEWTWO - is free of the Collector's people." | "SUBJECT 150 - MEWTWO - is free of the AERIE's people at last." |
| e14.rui_heart | "...The Collector's process held after all." | "That's SUBJECT 150... MEWTWO. The one that brought down the AERIE. It's still dark, WES." |
| sq56.rui_dispatch | "...Somebody bigger than the Collector." | "A ship waiting out in a storm... Wes, it's the AERIE's people. The ones who made MEWTWO dark." |

## 3. Flow, skip and replay

* **When it plays:** on every COLOSSEUM+ NEW GAME, at the moment the game's front end would start the opening movie
  (`FrontEnd:go("movie", openingdemo, after = "story")`). That covers both routes. With the prologue, the launcher's
  start row or the "Play the prologue first?" question follows after the cinematic, then P1 "LAST JOB" (the snag-machine
  theft). Without it, the opening movie follows. A vanilla Colosseum run never loads it. A CONTINUE never plays it.
* **Hook:** `PlusBoot.newSession` -> `CpIntro.install(session, req)` (one tagged line, next to the prologue's
  install). `CpIntro` wraps `FrontEnd.go / update / draw / action / touchpressed` at run time, as `Prologue.wrapFront`
  does. It installs after the prologue's wrapper, so it runs first.
* **Skip:** A / START / B / ENTER / ESC / a tap shows "Press again to skip" for 2.5 s. A second press fades out
  (0.6 s) and hands over. The cinematic can always be skipped.
* **Replay:** `CpIntro.replay(fe)` plays it again from the COLOSSEUM+ menu (row "WATCH: THE AERIE" - round 2 adds the
  row to `PlusLauncher`). It is also available from tests and harnesses with `CPI_PLAY=1`.
* **Without a front-end import** the game starts the field directly. The cinematic is skipped, logged in
  `CpIntro.stats.noFront`.

## 4. Storyboard (times in seconds; total about 118 s)

Every shot has a smooth eased camera on Catmull-Rom paths, bloom, a vignette, 2.35:1 letterbox bars, fades or white flashes
between acts, and screen shake on impacts. The music and sound rows are the disc's (by id, `CpiAudio`). The cards are
original text in the CineText style.

### ACT 1 - THE HUNT (normal colours, no aura)
| # | t | shot | camera | action / FX | sound |
|---|---|---|---|---|---|
| 1.1 | 0-6 | DAWN SEA OF CLOUDS | slow crane down through cloud tops, sun low behind | MEW loops and dives through cloud wisps, a pink light trail; god-rays | wind; soft pad |
| 1.2 | 6-11 | THE SHADOW | low under Mew looking up | the AERIE's hull slides over the sun and turns the clouds blue; three capture drones drop out of its belly | engine hum swell |
| 1.3 | 11-17 | THE CHASE | tracking alongside Mew | drones fire lattice beams; Mew weaves; a hexagonal STASIS LATTICE closes round it | beam zaps |
| 1.4 | 17-22 | REELED IN | wide from below | the lattice is winched up a tractor column into the belly hatch; the hatch irises shut | clank |
| 1.5 | 22-27 | GLACIER, NIGHT | slow push in on a peak under the aurora | MEWTWO floats cross-legged, meditating; searchlights sweep the snow | wind |
| 1.6 | 27-33 | THE DAMPER | orbit round Mewtwo | a psychic wave throws two drones into the ice (shake); three damper pylons slam in and raise a field; Mewtwo sinks to one knee | impacts, hum |
| 1.7 | 33-37 | TAKEN | straight up the tractor column | Mewtwo rises limp into the hatch | |
| 1.8 | 37-42 | SEALED | dolly between two tubes | MEW and MEWTWO hang in fluid in two containment tubes, eyes closed; card "THE AERIE" | bubbling |

### ACT 2 - THE PROCEDURE (normal colours -> Shadow, on screen)
| # | t | shot | camera | action / FX | sound |
|---|---|---|---|---|---|
| 2.1 | 42-48 | THE AERIE | slow flyby at sunset | the polished floating lab: white and gunmetal hull, gold running lights, two counter-rotating rotor rings, glass dome, cloud sea below | engine bed |
| 2.2 | 48-53 | THE LAB | dolly along the gallery | polished floor reflections, consoles, scientists and guards (disc NPC models by id), the two tubes on a dais | consoles beep |
| 2.3 | 53-61 | CONVERSION | slow arc round the tubes | dark concentrate pumps up the feed lines; the shading spreads over MEW, then MEWTWO (`amount` 0 -> 1, from the feet up); the aura wisps start; their eyes flare red | rising drone |
| 2.4 | 61-64 | THE EYE | extreme close-up | Mewtwo's eye opens, red; a crack runs across the glass | crack |
| 2.5 | 64-68 | BREAKOUT | wide, slow motion then full speed | both tubes burst outward: glass shards, a fluid burst, red alarm lights start turning | shatter; alarm |

### ACT 3 - THE FALL (Shadow shading from here on)
| # | t | shot | camera | action / FX | sound |
|---|---|---|---|---|---|
| 3.1 | 68-74 | FIGHT | handheld follow | guards' fire splashes off a psychic barrier; crates, consoles and guards are thrown; console sparks | blasts |
| 3.2 | 74-79 | THE CORE | low on the reactor | Mewtwo's dark psychic blast goes through the reactor core; chain explosions run along the gallery (shake, white flash) | explosion |
| 3.3 | 79-85 | LISTING | exterior, wide | the Aerie tilts; a rotor ring shears off; fire and smoke trails; it starts to fall | rumble |

### ACT 4 - THE HELIX
| # | t | shot | camera | action / FX | sound |
|---|---|---|---|---|---|
| 4.1 | 85-95 | DOUBLE HELIX | rising with them, a slow orbit round the axis | two dark streaks (violet / magenta ribbon trails) spiral up round each other; a flash and a shockwave ring at every crossing; the burning Aerie drops away below | clash hits |
| 4.2 | 95-99 | THE SPLIT | top of the helix | a last clash (white flash); they break apart: Mewtwo west, Mew east, trails curving away | boom |
| 4.3 | 99-105 | IMPACT | very wide, low sun | the Aerie falls toward the desert horizon; the impact dome and dust plume | far boom |
| 4.4 | 105-112 | THE RUINS | slow crane over dunes | the wreck half-buried in the sand; card "Years later - deep in the Orre desert" | wind |
| 4.5 | 112-118 | HAND-OFF | fade to black | card "POKeMON COLOSSEUM+"; hands over to the prologue question / P1 / the opening | |

## 5. The ruins in the game (round 2+)
A landmark "AERIE WRECK" in a deep-desert room. Candidates: the deep-desert biome off R1 west (where E14's glass flats
are), or the sq56 wash. A broken rotor ring arching out of a dune, a hull section, the burst tube dais half-filled with
sand, and one readable log in the TouchText A-only style. Built to the build-right standard (`_buildright_msg.txt`),
reusing `CpiSet`'s hull pieces as Blender-made .glb models.
cpintro4: the pieces exist (catalog `aerie.*`, layout `src/colosseum/plus/intro/CpiWreckLayout.lua`, the BREACH as the
walk-in way into the wreck). The playable crash site and the wreck dungeon are being built by CPLUS-CREDITS-1 from these.

## 6. Cost (phones)
The cinematic draws into a canvas at `RENDER_SCALE` (1.0 on desktop, 0.6 on phones; HIGH graphics may raise it). Each frame
uses one shared depth-stencil, one extra colour canvas for the Shadow pass (drawn only while a Shadow Pokemon is on
screen), and a quarter-size bloom pair. On phones the cloud shader uses 3 noise octaves and the particles are capped at
600 (desktop 1600). Frame times are measured per shot in the harness (`CpIntro.stats.ms`).

## 7. Status
* round 1 (cpintro1): survey, the Shadow look (`CpiShadow`), this storyboard, the lore layer, the hook, the
  renderer (sky / clouds / the Aerie / the lab set / particles / bloom / bars), and the shots listed in `CpiShots.BUILT`:
  1.1, 1.8, 2.1, 2.3, 2.5, 4.1, 4.2, 4.4 (about 55 s; they play in storyboard order). The shots are checked in a
  standalone harness. The real-app NEW GAME route through the hook is covered by the unit test only, so far.
* round 2 (cpintro2): the real-app NEW GAME route is proven (cinematic -> name entry -> opening movie -> the prologue's
  P1 start room; skip works; vanilla never loads it). New shots 1.2-1.7 (capture: drones, lattice, tractor beam, the
  glacier peak, the damper field, taken) and 2.2 (the lab with the disc's own researcher / Cipher characters) and 2.4
  (the red eyes), in `CpiShots2` / `CpiSet2`; about 95 s in all. The Shadow skin (`CpiSkin`, user request): Mewtwo's
  and Mew's own disc textures are recoloured at run time by the rule measured from XD's Lugia -> Shadow Lugia (hue to
  violet, less saturated, darker) and the eye textures are repainted with RED irises; kept in memory only. The tubes
  are wider (radius 17) and each Pokemon's whole idle clip is measured and kept inside the glass. 4.1 uses the attack
  clips (Mewtwo 3, Mew 3) timed to each clash, seen side-on.
* round 3 (cpintro3): the Shadow skin's eye textures now use exactly the body recolour, with only the iris texels turned
  red (round 2 recoloured the whole eye texture its own way, so a box-shaped patch showed round Shadow Mew's eyes). The
  red glow sits on the real irises: the Shadow composite finds them on the actor's own canvas. The old head-point flare
  is used only when there is no skin. Shadow Mewtwo is clearly darker and more violet, and Shadow Mew a step darker.
  The 2.2 captors stand on clear floor. Round 2 had put the three Cipher NPCs inside consoles; `CpiShots2.labClear`
  now checks every spot against the consoles, dais, tanks and wall. CONTINUE is proven in the real app (it goes
  straight to the field and the cinematic does not play). New shots in `CpiShots3`: 3.1 FIGHT (barrier, guard fire,
  a psychic wave that throws every captor), 3.2 THE CORE (reactor column, dark beam, white-out, chain explosions),
  3.3 LISTING (outer rotor ring shears off), 4.3 IMPACT (fall to the desert horizon, dome, dust plume) and 4.5 HAND-OFF
  (title card). Every storyboard shot is now built; about 124 s in all.
* next: the 4.4 wreck pieces as Blender models, helix spiral readability, cloud-sea detail, the 1.6 field band, DOF, the
  PlusLauncher replay row, the music choice by ear, the desert ruins landmark, a phone timing. -- cpintro3
* round 4 (cpintro4): Shadow Mew's eye reads as Mew's own eye again. Round 3 coloured each texel alone, so the white of
  the eye turned into skin and the iris was left as a loose red-pink crescent. `CpiSkin.mapEyeGrid` now reads the whole
  eye texture as a picture. The skin is found by a flood fill from the border, stopped by the outline. Inside the outline
  the white stays a dusty Shadow white (the look's `eyeWhite`: Mew 0.75, Mewtwo 0, so Mewtwo's approved dark eye is
  unchanged). The highlight stays bright. The iris turns red with a darker ring and a near-black pupil, and its top end
  is capped below salmon. Mew's iris glow is softer (`eyeGlowK` 0.45). THE AERIE'S WRECK is now six ORIGINAL Blender
  models (`tools/colosseum_plus/assets/make_library_models_cpintro4.py`, `data/models/library_cpintro4.lua`, catalog
  theme `aerie`): a hull wall with a walk-in BREACH (the way into the wreck), the leaning hull section, the rotor-ring
  arch, the burst tube dais, debris and a toppled console. One layout, `intro/CpiWreckLayout.lua` (field units, the way
  in at `ENTRY`), serves both shot 4.4 (loaded by `intro/CpiGlb.lua`, times 2.2) and the playable crash site a field
  room builds. 4.3's impact is a dusty cloud now, no longer a glowing blob, and the 1.6 pylon bands are dimmer.
* next: the PlusLauncher replay row, the music / SE choice by ear, a phone timing, helix readability, cloud-sea detail.
  -- cpintro4
* round 5 (cpintro5): Shadow Mew's iris is a whole red disc. Mew's disc iris is dark teal on top and light cyan below,
  and round 4 sent the dark half to "pupil black", which left a red crescent with stepped edges. `CpiSkin.mapEyeIris`
  (Mew's look `irisFull = 4`) treats each eye as one shape: the iris texels and their highlight are grouped, their convex
  hull is the iris, and the eye texture is rebuilt at 4x. The iris is red by the art's own shading (dark red, never
  black), with a darker ring, a soft dark pupil and a smaller white highlight. Every edge is anti-aliased and the image
  is filtered linear. Mewtwo's eye is unchanged.
  **CINEMATICS:** the launcher's COLOSSEUM+ slot menu has a CINEMATICS row (slots with a save). It lists the entries of
  `intro/CpiReplay.lua`: THE AERIE (always open) and POST-CREDITS (`CpCredits`, locked until `cpcred1.seen`). Choosing one
  boots that slot. The entry plays where the title would first open, then the top menu follows
  (`PlusMode.request(slot, false, nil, id)` -> `CpIntro.install` -> `FrontEnd:go("title")`). Adding an entry takes one line,
  `M.register(id, label, fn | module path, unlockFlag, detail)` in CpiReplay.lua (or `CpIntro.registerReplay(...)`).
  **The crash site, more detailed (the user: "polish the crash site and cutscenes and models in it some more"):**
  `tools/colosseum_plus/assets/make_library_models_cpintro5.py` rebuilds the six wreck models with the same shapes,
  footprints and walk-in opening, and adds vertex-colour soot, rust streaks, wear and sand dust. Each piece also gets a
  DETAIL companion, drawn at the same spot (catalog `aerie.<id>_det`). The companions add panel seams, vents, framed windows,
  jagged torn teeth along every break, bent I-beam girders, inner ribs and dangling cables. The ring gets segment collars,
  fins and light ports. The dais gets broken tube glass, a curved glass fragment, cracks, bolts and conduits. The passage
  gets frames, a grating, cable trays and dim lights. The console gets a cracked screen, keys and a cable bundle. Four
  dressing pieces stand round the site: the scorched impact trench, debris scatters, half-buried crates and tube glass
  (`CpiWreckLayout.DETAIL / DRESSING / FX`, `props(ox, oz, of, { all = true })`). Every model is under 64 KB and 1500
  triangles. Shot 4.4 adds flickering lights, a sparking cable, sand streaming off the crests, dust motes and heat shimmer.
  The breach opening and `ENTRY` have not moved.
  -- cpintro5
* round 6 (cpintro6): **music and sound.** `intro/CpiAudio.lua` holds the score. Every id is a row of the player's own disc
  sound table, played at run time. Nothing from the disc is in the repo. The songs were picked from the disc's 79 song rows by
  their names, lengths and loudness over time. They were rendered once in the round's kit, and those files were deleted.

  | shots | song (disc row) | why |
  |---|---|---|
  | 1.1 | `shinpi_song` 0x44B | "mystery": soft and sparse, for Mew alone above the clouds |
  | 1.2-1.4, 1.6-1.7 | `ev_snatch_song` 0x3FA | the snag event's own theme, a steady drive, for the two captures |
  | 1.5, 4.4 | `wind_atmos_loop_song` 0x22 | wind only: the glacier at night, then the desert years later |
  | 1.8 | `shinpi_song` (quieter) | the sealed tubes, calm again |
  | 2.1-2.3 | `ev_shadow_song` 0x46B | the Shadow-making event theme. It climbs from the flyby into the conversion |
  | 2.4 | `hyper_shiccho_song` 0x49F | the Hyper Mode sting, when Mewtwo's red eye opens |
  | 2.5-3.3 | `ev_kinpaku_song` 0x4D3 | "tension". It is loud from start to end. It starts on the burst and runs through the fight and the fall |
  | 4.1-4.2 | `jyakira_song` 0x496 | the last boss's theme, the loudest on the disc. It plays under the helix and the split |
  | 4.3 | (fades to 30 %, then to silence) | the far impact is heard in near silence |
  | 4.5 | `end_ev_2_song` 0x4BB | a short ending piece (12 s) that resolves under the title card |

  The sound effects are the battle moves' own sounds (the `wzx_*` sequences' sound records): PSYCHIC for Mewtwo's waves
  and throws, EXPLOSION / SELFDESTRUCT for the blasts, the core and the split, SHADOW RUSH for the dark beam through the
  core, REFLECT for the barrier, SCREECH for the alarm, ROCK SMASH for the glass crack and the burst, THUNDER WAVE for the
  stasis lattice, ZAP CANNON's charge for the tractor column, LOCK-ON for the drones, EARTHQUAKE for the pylons and the
  rumble, DISABLE for the damper field, BUBBLE for the tubes, MEAN LOOK for the red eye, PSYCHO BOOST for the helix
  clashes and AEROBLAST for the flights. Round 2's "splash" was 0x47, which is the menus' 0.26 s refuse buzz. Its "chime"
  was 0x3CA, a song row that plays nothing as an effect. Both are replaced. The music fades with the picture on a skip and
  stops at the hand-over.
  **Phone timing.** These runs used the phone settings: `low`, render scale 0.6, a 2340 x 1080 window, and the JIT off as on
  Android. Every frame of every shot was rendered at 1/24 s steps. The desktop frame was 2-5 ms. A GPU stand-in run used the
  render scale x4, which is 16x the phone's pixels on the RTX 3060. Its worst 95th-percentile frame was 10 ms (2.4 THE
  EYE), then 9.3 ms (2.3). The only hitches were 25-160 ms frames when an effect played for the first time, because each
  effect is mixed on first use. The cinematic now mixes its 28 effects ahead, one per frame, during 1.1's fade-in from
  black. After that change no shot hitches. On a phone the render scale now adapts between shots. If the frame-time
  average is over 1/27 s, it steps down by 0.08 (to 0.42 at the lowest). If it is under 1/50 s, it steps back up. Particles
  stay under the 600 cap (the most was 267, in 4.3).
  **Helix and clouds.** In 4.1 each flyer leaves a strand of slowly fading afterimage motes, with a brighter bead every
  0.2 s. The camera orbits slower and sits farther back (210), so about one turn of the twisted double strand is in frame
  below them. The cloud sea now has billows sized in world units (~40 u and ~17 u), so they read even from just above the
  deck. It also has sun-side self-shadowing, a silver rim on the edges that face the sun, a domain warp, and a thin upper
  deck of wisps that drift at their own speed. Phones skip the warp and the fine billow layer.
  **More detail (CpiSet6).** On the Aerie: a command deck ring of modules with lit window bands round the dome, raised hull
  plating with seams and vent hatches, an upper row of portholes, a landing pad, a crane gantry, two sensor dishes and an
  antenna farm, and strobes on the pylon heads. Under the belly: radial ribs, a hangar door, vent grilles and down-lights.
  In the hall: the consoles have dark bezels with split screens showing UI lines, keys, door panels, side vents, a status
  strip, back covers and cable runs. They keep the same footprint. The hall also has wall racks with LED rows, pipe pairs
  at the panel seams, a ceiling truss ring with cables hanging down to the tube caps, floor grates, and hazard stripes on
  the dais edge. All of it is built in code and stays clear of the captors' floor and the 2.2 camera path. No new `.glb`
  was needed, so the assets tests are unchanged.
  **The beasts (CpiShots4).** The user asked to move the legendary dogs into the pre-game cutscene. There they fight, faint,
  and are then caught. Three new shots, 4.8 s each, play between 1.4 REELED IN and 1.5 GLACIER. The hunt music carries on
  under them. Each beast is the player's own disc battle model in its normal colours. Each shot runs the same beat with
  its own place, attack and capture device:

  | shot | place | how the captors fight it | capture |
  |---|---|---|---|
  | 1.4a RAIKOU | a storm plain at dusk: rain, lightning strikes with flashes, tall grass, boulders | a drone volley. Raikou's discharge downs one drone, then an EMP ring hits it | three tether beams lock on and lift it inside a lattice |
  | 1.4b ENTEI | a caldera ridge: lava seams, basalt columns, embers, drifting smoke | an ambush cage from four launchers, which Entei burns open; then suppression mortars | a heavy cage drops from the ship and slams down with a dust ring and a red seal |
  | 1.4c SUICUNE | a mist lake: reeds, shore stones, mist banks | four sonic buoys. Suicune answers with a geyser, then the pulses converge on it | a stasis field freezes the lake outward and an ice dome closes over it |

  The beasts use their own clips: roar, attack, hurt and faint (`M.CLIPS`, checked on the kit's clip sheets). Raikou's and
  Entei's faint clips roll the body onto its side after about 70 % (the post-credits "looks sideways" frame). The intro stops
  those faints at 62 %, slumped but upright, and sinks the body the rest of the way. Suicune's faint ends on its belly,
  upright, and plays in full. Suicune's faint also walks off its mark, so beast actors are pinned (`spec.pin`): the posed
  joints' ground centre is held where it is in idle. The beasts load one per frame during 1.1-1.4, and their three places
  are built one per frame after that, so the first beast shot never hitches. On the phone settings each frame took 1-3 ms
  and the most particles was 120 (the cap is 600). The opening now runs 138 s, up from 123.6 s. Skip works as before.
  -- cpintro6
* round 7 (cpintro7): **the beasts, slower and richer.** Each beast shot is now 6.8 s, up from 4.8 s, so the fight, the
  faint and the capture each have time to read. The fight runs to 3.5 s, the beast is hurt to 4.2 s, it faints by 5.0 s,
  and the capture starts at 4.9 s. Each fight is a short sequence of the beast's own clips (`M.SEQ`): a roar, an attack, a
  second roar, a second attack. So each beast has two exchanges with the captors:

  | shot | first exchange | second exchange | then |
  |---|---|---|---|
  | 1.4a RAIKOU | its discharge downs a drone | its roar calls a lightning bolt down on a second drone, which sparks and trails smoke | the EMP ring, the faint, the tether lift |
  | 1.4b ENTEI | it is free: a flame stream blows up a captor turret on the slope, which keeps burning | four launchers spring the lattice cage at 2.0 s. Entei roars inside it and burns out at 2.95 s | the mortars, the faint, the heavy cage |
  | 1.4c SUICUNE | its geyser throws buoy 2 over | an ice beam freezes buoy 4, which goes dark | the last two buoys' pulses converge, the faint, the frozen lake and the dome |

  **Suicune's lake** has real water now (`intro/CpiWater.lua`). There are no extra render targets, so phones pay for one
  shader. First the water disc is shaded with the sky's reflection along rippled normals: the gradient, the sun's glint
  path and the glow of Suicune's aura. Then the banks, hills, trees and buoys are drawn again, mirrored, through a copy of
  the lit shader that keeps only what lands below the surface. The real lake bed is never drawn (`clipY` 0), so it never
  hides a reflection. Suicune's own reflection is the same actor drawn upside down. Last, a see-through surface goes on top.
  It shows the lake's deep colour where the eye looks down into it (Fresnel), glints, and up to four ring ripples with foam
  crests: from Suicune's paws, the geyser, the buoys and the faint. When the stasis field hits, the water turns to pale
  opaque ice and the reflection goes. Suicune now stands on the water (its legend). A dawn sky sits behind it, with a warm
  horizon and the sun low, so its blue and violet body stands out. It has a cyan aura light, two northern-wind streamers
  and diamond dust round it. The mist only drifts on the far water and the banks, and the camera is closer and lower.
  **The places** come from `intro/CpiBeastLand.lua`. Each place has three parts: ground, props and distance. They are built
  one part per frame ahead of the shots. The ground is a radial grid, dense under the beast and the camera, with smooth
  normals. Its colours are painted per vertex from height, slope and two noise fields: lush and dry grass patches, dirt and
  wet hollows on the storm plain; ash, rust streaks, obsidian slopes and sulphur on the caldera; lake-bed silt, shore sand
  and pebbles, meadow, forest floor, rock and snow at the lake. The props are boulders with noise-pushed faces and mossy or
  ashen tops, grass clumps of tapered blades (rooted in the ground's own colour, lighter at the tip), wildflowers,
  wind-bent broadleaf trees and far tree lines, tiered pines, basalt column clusters, obsidian shards, lava pools in crusted
  rims, burnt tufts, reeds and lily pads. Two rings of distance silhouettes close the horizon: hills and mesas, volcano
  cones with lava streaks, or forested hills with snow peaks. The fog is thinner (0.0015-0.0017, from 0.0024-0.0028) so
  those layers read. The props keep the beast's mark and each camera path clear.
  **3.1 FIGHT** looked washed out pink and white. The two violet tube lights 10 u under the lens lit the dais almost white,
  and the red alarm sweep and a strong bloom (0.9, threshold 0.66) washed the rest pink. Now the tube lights are at 45 %,
  the alarm is a deep red pulse, a cooler overhead fill keeps the captors' own colours, Mewtwo is lit brighter, and the
  bloom is 0.55 with a 0.8 threshold.
  **Phone timing** (low, 2340 x 1080, JIT off, every frame at 1/24 s): the beast shots took a median of 3-4 ms and a 95th
  percentile of 5-7 ms. The GPU stand-in (render scale 2.4) took a 95th percentile of 4.7-5.6 ms. The most particles was 154.
  The opening now runs 144.0 s, up from 138.0 s.
  -- cpintro7
* round 8 (cpintro8): **more detail, and a placement bug fixed.**
  **The Aerie's detail was in the wrong place.** The round-6 pieces (`CpiSet6`) are built in each piece's own frame, but
  the helper that lays them on the curved hull subtracted the pivot radius a second time. So the hull plating, the belly
  ribs, the hangar door and the vent grilles all sat near the hull's axis, buried inside it. That is why the belly read as
  a flat dark disc in 1.2, 1.4 and 1.7. They are now where they were meant to be. A new `intro/CpiSet8.lua` adds more on
  top. Under the belly: lighter steel plates in four offset rings with access hatches, thin cyan seam lights along 24
  ribs, three rings of runway lamps, a hazard-striped hatch collar with amber lamps, heat fins and a white-hot core on each
  engine pod, soot fans behind the pods, red and white beacon bands down the spire, and a grime band under the rim. On the
  white top: soot streaks and grime round the dome collar.
  **The hall** has eight soft light shafts from spot fixtures on the ceiling ring down to the dais edge. They are crossed
  planes, bright on the axis and fading to black at the edges and the floor, so additive blending gives soft edges with
  no extra pass. They are cool white, turn violet with the conversion, and pulse red and flicker once the alarm runs
  (2.5, 3.1). **Two more captors** stand on the far side of the dais, where 2.2, 2.3 and 2.5 look across the hall: a
  researcher and a Cipher agent (`CpiShots2.FAR_CREW`). In 2.3 they watch, then step back from the dais as the conversion
  flares. In 2.5 the burst throws them back, landing short of the wall. 2.2's camera is 5 u higher, so it looks over the
  console backs.
  **Per-act grading** (`CpIntro.actGrade`) is a light layer over each shot's own grade: ACT 1 cool open air, ACT 2
  clinical cyan and a little desaturated, ACT 3 hot red with more contrast, ACT 4 warm gold. The post-credits montage keeps
  its own grades.
  **Fixes from a review of all 24 shots at three moments each:** in 3.1 Mew's figure-eight flew right under the lens (a
  pink blur in the corner), so it now loops beyond Mewtwo, between him and the guards. Entei's burn-out at 3.5 s whited
  the frame out, so the burst is smaller and deeper red, with soot, and Entei's light is lower. The glacier summit has
  boulders, cornices and ice shards round the ledge (`CpiSet8.summit`), and the damper field no longer blows the snow out
  white. The mist lake's hills read lavender, from a pink fog and a sky-blue fill on grey rock. Now they have a warm
  green-gold haze, a leaf-green fill, warmer rock and greener far hills. Raikou's storm plain rolls: there are knolls past
  the camera ring and low grassy rises nearer in, while the beast's mark stays flat. Its grass is denser (1700 clumps),
  with tall tussock patches.
  **3.1's 14.6 ms update** with the JIT off was the test harness, not the shot. Each lone-shot run starts a new player,
  which mixes every sound effect again, one per frame. The real app does that during 1.1's fade-in. With the effects
  warmed first (`CPI_WARM=1`), 3.1's update takes a 95th percentile of 0.3 ms.
  **Phone timing** (low, 2340 x 1080, JIT off, every frame at 1/24 s): every shot's 95th percentile is 3.0-7.6 ms, and
  the most particles was 270. The opening still runs 144.0 s.
  -- cpintro8
* round 9 (cpintro9): **custom animation and live-action-anime direction** (the user: "Add custom animations to make
  the cutscenes more detailed and actiony like a live action anime"), plus fixes.
  **The animation layer** (`CpiRig.lua`) poses the disc models' bones on top of their own clips at run time, using
  original motion data written in code. Each model's rig comes from its rest skeleton, because the joints have no
  names: the head, a spine pivot above the hind legs and tail, the arms, legs and tail. The moves are model-space
  turns: bend a subtree, aim a limb at a direction, or whip a tail with a travelling wave. When a shot switches
  clips, the old clip blends out over 0.22 s.
  **Direction** (`CpiAnime.lua`): hit-stop (at most 0.12 s), a colour-inverted impact frame (at most 0.07 s), and
  impact flash and handheld kick. Also speed lines, crash-zoom and whip-pan smears in the final pass, glints, dust
  kick-ups, speed ramps (slow-mo before a strike, then faster to catch up), barrel rolls about the body centre, and
  hand-keyed poses for the captors (cower, duck, point, fire, run, flail). `CPI_NOACT=1` turns the whole layer off for
  before-and-after frames.
  **Where it plays:**
  * the beasts: every roar rears, every attack is a lunge (wind-up, thrust, follow-through) with dust, and the tail
    whips. On the captors' hit, the beast recoils and skids back, with hit-stop and an impact frame. The tethers draw
    it back to its mark. The beasts stay upright: the lean is only along their facing, never a roll.
  * Mew's chase (1.3): Mew barrel-rolls through the volley. The catch has a slow-mo beat, then the hit.
  * the damper (1.6): Mewtwo winds up, then thrusts a hand at each drone, and his tail lashes. A jolt snaps him back.
    Each pylon kicks up snow.
  * 2.5: the arms burst outward through the glass, Mew corkscrews out, and the shot crash-zooms. The far captors
    flail and then cower.
  * 3.1: Mewtwo coils, then flings both hands. The hand-held camera crash-zooms onto him, with an impact frame on the
    wave. (A low quick cut was tried: every low eye clear of Mew's path was inside the dais set.) Before the wave, the guards fire and the researchers cower; they flail when thrown.
  * 3.2: Mewtwo gathers the sphere and drives it into the core, with hit-stop on the release and an impact frame on the
    blast.
  * 4.1: every clash is a strike: Mewtwo's hands thrust at Mew and Mew rolls into the crossing. Clash 3 cuts over his
    shoulder and clash 4 cuts to a low angle. Clashes 2 and 4 get impact frames.
  * 4.2: a black impact frame on the split, Mewtwo recoils, Mew tumbles away, and the camera whip-pans.
  **Length:** the speed ramps are balanced inside each shot. The hit-stops and the remainder add about 2.4 s of real
  time, so the opening runs about 146 s; the planned shot times are unchanged.
  **Fixes:** 1.8's card sits low on a soft plate (it covered Mew's tube). 2.2's first researcher moved from console 1
  to console 6; at console 1 only his head and shoulders showed in the corner. The glacier summit is smooth: averaged
  vertex normals and blended snow, ice and rock colours on the same grid and heights. 4.3 has a desert floor: crescent
  dunes, wind ripples, rock outcrops and pebbles. That floor is built during 4.2's fade-out to avoid a 60 ms hitch on
  phones.
  **Phone timing** (low, 2340 x 1080, JIT off): the changed shots' 95th percentile is 3.0-7.5 ms, and the most particles
  was 264.
  -- cpintro9
* round 10 (cpintro10): fixes to the animation layer and the flashes, and the captors' own clips.
  **Flashes:** 2.5's burst whited out the frame for about 1.8 s. Its flash ramp ran on the shot's clock, which the
  slow-mo stretches four times. The burst is now a short bright pop (0.55, about 0.5 s real) with a dim tail, and bloom
  is held back while the glass flies. Both silhouettes, the tubes and the crew stay readable. 3.2's core blast had the
  same white disc: its fire puffs are thinner, the white sprite is smaller and violet, the core glow is lower, and the
  flash is a 0.5 pop with a tail.
  **Rigs:** close-up probes confirm Mewtwo's arms are joints 20-27 (right) and 32-40 (left), rooted at the shoulders.
  The hand thrust in 1.6 now aims fully, and the wind-up reaches further. On the beasts, the head-chain rig took a
  crest or ribbon tip as the head (Entei's crest, Suicune's ribbons), so the "spine" pivot sat under it and a rear was
  only a head toss. Raikou's rest skeleton is broken: its whole body read as a "tail". New `CpiRig.quad` finds a
  quadruped from its legs instead: the four feet, each leg's root, the chest (the front legs' common joint), the hips
  (the hind leg roots), the snout, the neck and the tail. A spine bend now turns the whole front body about the hind
  hips, so the hind feet stay planted and the forelegs leave the ground. The head turns about the neck. Raikou is
  classified on its first clip-posed frame.
  **The captors' own clips:** their field models' animation tables were catalogued clip by clip at run time.
  Researcher: idle, walk, run, startled, stagger, collapsed, glasses, explaining. Cipher agents: idle, walk, run, the
  shock leap, arms wide, and a dive into a crouch (agent_m). These now replace hand-keyed poses where they fit:
  * researchers start in 3.1 with their startled clip (under a lighter hunch), and the far researcher does the same
    in 2.3;
  * thrown captors (2.5, 3.1) fly in their dive, shock or startled clips. A researcher lands flat in his collapse clip,
    with his head away from Mewtwo. Agents land on the recoil's last frame.
  The guards' fire and the agent's point stay hand-keyed, because no clip fits them.
  **Phone timing** (low, 2340 x 1080, JIT off; 4.1, 4.2 and 4.3 run in one player as in the app): 4.3 has a median of
  2.0 ms and a 95th percentile of 3.2 ms. Its worst frame is 16 ms: the dunes are prebuilt in 4.2's fade, and the old
  60 ms hitch is gone. For the changed shots, the 95th percentile is 3.4-8.1 ms (3.1 has the highest), and the most
  particles was 273.
  -- cpintro10
* round 11 (cpintro11): the last intro round before the trailer. Grounding, the capsules, Suicune's ribbons and a polish
  pass.
  * **Grounding** (the user said "Raikou looks like he's floating"). Actors were lifted by the bind pose's box. Raikou's
    rest skeleton is broken, so its posed paws hung 4.6-6.7 u above the ground. Entei's hung about 2 u. The new
    `intro/CpiGround.lua` finds the lowest skinned vertex of the current pose, including the CpiRig bends. It tracks a
    candidate set every frame and checks one slice of all vertices per frame; the beasts get one full pass at load.
    `CpIntro.drawActor` puts that vertex on `spec.pos` for `ground` specs. Every beast spec in 1.4a-c is grounded, and
    pos follows the terrain (`cfg.land`). The faint sink and the roar lift are gone, because they buried or floated the
    paws. Each beast now has a soft contact shadow made of three nested discs at its posed contact point. The shadow
    fades as Raikou's tethers lift him. `CpiShots4.GROUND = false` brings back the old behaviour. The montage's specs
    don't set `ground`, so its Raikou still uses the bind box.
  * **Capsules** (`intro/CpiSet11.lua`, `CpiSet.DETAIL11`). The fittings are a flanged plinth with bolts, clamp rings and
    seal lines over both glass edges, a domed cap with a rim, the injector hub, and two coolant conduits per tube. The
    conduits bend off the plinth and run down the dais steps to the floor. Four struts stand on the far side; after the
    burst they become torn stubs. Status lights (a plinth panel, a lamp ring on the cap, an underglow) show green when
    calm, amber to violet through the conversion, and blinking red after the breakout. The glass carries frost bands,
    condensation streaks and drops, and three soft specular strips. After the burst, jagged glass teeth stay in both
    rings, glass pieces lie on the dais and the concentrate spills round each plinth. The 2.5 shards take the glass tint,
    with big panes and frost flecks.
  * **Suicune**. `CpiRig.quad` now finds RIBBONS (single-child chains of 8+ joints outside the legs and the front body:
    Suicune's two streamers) and the CAPE (the mane running back from the head). Through `CpiShots4.FLOW`, the
    ribbons whip in a travelling wave. They move more on the lunges, lash on the hit and hang limp in the faint. The cape
    curls up on every rear and flutters.
  * **Polish sweep** (every shot at 35 % and 70 %, phone layout). Five fixes:
    * 3.2's core column was a flat white bar. It is now a cyan column with a hot filament behind cage bars.
    * 4.4's "Years later" card sat on the bright hull. It now sits in the low band on a plate.
    * The dais top is satin grey, because pearl blew out white in 2.3 and 2.5.
    * 1.1's camera is closer to Mew.
    * 1.8's calm fluid and glass are thinner.
  -- cpintro11
* chase round 1A (cpchase1a): the user asked "Can we add a chase scene for all of them in anime live action style?" and
  chose full chases for all of them. Each beast now gets a 10 s chase shot right before its fight, so a capture runs
  CHASE -> fight -> hurt -> faint -> capture. The fight hard-cuts in: no fade from black and no second name card. The
  opening grows from 144 s to 174 s. The code is in `CpiChase.lua`.
  * **1.4a0 RAIKOU, storm plain.** Two hover-bikes chase it through the rain. One net dart misses right under its nose.
    It leaps a rock ridge in slow motion, then turns its head and blasts the second bike off the plain with a bolt
    (hit-stop and an impact frame). The fight's drones drop in ahead, and it skids onto its mark.
  * **1.4b0 ENTEI, down the caldera.** It bursts out of smoke running downhill. A harpoon gunship hunts it with mortars
    that burst on both sides. One harpoon grazes past its head in slow motion, and it burns through the next line. It
    plants and pours a flame stream into the gunship's engine, and the gunship veers off on fire. It leaps a lava
    channel, then a hover-bike flanks it to its mark.
  * **1.4c0 SUICUNE, across the lake.** It runs on the water with spray, ripples and its reflection. Two jet boats
    chase it, and the first boat's net slaps the water just short. The second boat cuts across, and Suicune leaps clean
    over it. A geyser flips the first boat end over end. The fight's four buoys splash down ahead, and it slides onto its
    mark.
  * **The gallop.** The disc clips have no run cycle, so the legs are posed in code on top of the idle clip. Each leg is
    aimed forward and back with its lower half folding on the recovery, plus spine flex, head counter-bob, tail stream,
    banking in turns and a suspension bob. The legs come from the gait parts that `CpiRig.quad` now finds. The beasts
    stay grounded on their lowest posed vertex, as in round 11.
  * **Paths and vehicles.** The paths stay inside each place's prop-free zones from `CpiBeastLand.clear`, so the
    beasts never run through trees or boulders. The bikes, boats and gunship are original shapes built in code.
  * **Phone cost.** Low preset, 2340x1080, JIT off, P95: 1.4a0 4.6 ms, 1.4b0 3.5 ms, 1.4c0 5.0 ms.
  -- cpchase1a
* chase round 2 + the hunter craft (cpintro12, cpintro13): the user said twice "The ships chasing are still very
  primitive polish the models add more details".
  * **The hunter craft (`CpiCraft.lua`).** The chases' vehicles are now original Blender-script models
    (`tools/colosseum_plus/assets/make_library_models_cpintro12.py` -> `src/colosseum/plus/data/models/lib_craft_*_cpi12.glb`,
    listed in `library_cpintro12.lua`) in a black / gunmetal / red livery with the hunters' red-eye mark: the hover-bike
    with its rider, the harpoon gunship with ducted lift fans, the jet boat with pilot and gunner, the pursuit sub, the
    hunter drone and its far / swarm LOD. Each craft has a glow file (engine light, lamps, visors, nav lights), and the
    rotors and propeller are their own files that spin. A model over 60 KB is written in parts (`_b`, `_c`, ...) at the
    same origin. Round 13's detail pass added vent grilles, diagonal hazard stripes, rivet rows, white unit plates,
    glass glints, muzzle brakes, crew doors, duct safety grilles, a prop shroud, deck gear (life ring, crates, fuel cans),
    a fuller rider kit, white-hot light cores with halo rings for bloom, and a slightly lighter hull black. The parts are
    now: bike 4, gunship 6, boat 3, sub 3, drone 3, all under 55 KB each.
  * **CpiCraft API** (model space +z forward, +y up; add-only, CpcChase uses it too):
    * `CpiCraft.USE` - false falls back to CpiChase's old code-built vehicles.
    * `CpiCraft.KINDS` - `bike`, `gunship`, `boat`, `sub`, `drone`, `swarm`. `CpiCraft.PARTS[kind]` lists the files.
    * `CpiCraft.get(S, kind)` / `CpiCraft.prebuild(S, kinds)` - build the meshes once per play (one craft a frame).
    * `CpiCraft.draw(R, S, kind, pose, o)` - pose `{ pos, fwd, up, k }`; o `{ t, glow, tint, spin, lod, blink }`.
      Returns false when the models are missing, so callers can fall back.
    * `CpiCraft.fx(S, kind, pose, dt, o)` - exhaust and heat shimmer, rotor downwash, boat rooster tails and bow
      spray, sub bubbles; o `{ speed, water, dead, rate }`.
    * `CpiCraft.point(pose, p)` and `CpiCraft.MUZZLE[kind]` - muzzle and lamp points in world space.
    * `CpiCraft.beam(S, kind, pose, target, o)` (round 13) - a searchlight cone from the craft's lamp to a world point:
      soft additive puffs that widen and fade down the beam, plus a lens flare. Call it once a frame. The Entei
      gunship uses it.
  * **Craft detail pass 3 + damage (cpcraft2).** Every craft kind has five extra parts at its body's origin, listed in
    `library_cpcraft2.lua` and made by `make_library_models_cpcraft2.py`. `_x` adds edge trims, panel insets with
    bolts, nozzle petals, cable runs, sensor pods, and gun and landing-gear detail. It is skipped when the craft is
    small on screen (`CpiCraft.XLOD`). `_brk` holds antennae, masts and domes, and `_xg` holds their lights. `_dmg` adds
    soot, torn plates with exposed ribs and bent flaps, hanging cables and snapped antennae. `_emb` holds its burning
    edges. `CpiCraft.dstate(o)` picks the state from `o.dmg`, `o.downed` or the caller's scorch tint (under 0.8 = hit,
    under 0.45 = downed). A hit craft shows the damage. A downed craft also loses its breakables and burns. The far drone
    swarm uses a richer LOD (`lib_craft_drone_lod2_cpc2`), textured like the rest. The open card's texture warm-up
    decodes one PNG in one frame and uploads it in the next. Next-gen stays on for phones (USER 2026-12-27): the low
    preset keeps the normal maps (one mip softer), the light cones and ground spots (a lighter cone mesh) and 5 craft
    lights. Far searchlight cones get brighter and a little wider with distance, so the Lugia storm's beams still read.
    A part over the 60 KB glb budget comes in several files (`_x`, `_x_b`, `_x_c` ...); `library_cpcraft2.parts` names
    them, and the open card builds one file a frame (`CpiCraft.xJobs`). On a wet chase (`o.waterY`) the two nearest
    lamps of each craft lay a soft glint streak on the sea toward the camera (`CpiCraft.waterGlint`).
  * **The chase drums (`CpiDrums.lua`).** A percussion layer synthesized at run time (kick, tom, clap, hat, taiko,
    impact; 22 kHz mono, nothing recorded, nothing from the disc). `CpiDrums.pattern(spec)` builds each chase's cue
    list: an eighth-note groove, a taiko on every camera cut, an impact on every hit, no groove in slow motion, and a
    taiko roll into the hard cut. `CpiDrums.build(name)` / `buildStep()` make one drum per prewarm step, and
    `CpiDrums.play(name, gain)` plays one. CpiAudio's chase cues duck the disc song to 84 and bring it back to 127 for
    the fights.
  * **Fight cuts.** A fight hard-cuts in only when the shot before it was its own chase (`S.prevId`). Played alone, it
    fades in with its name card.
  * **Suicune's leap (round 13).** Camera 3 is a rear three-quarter low on the water. The boat roars past the lens just
    before take-off, and the camera trucks after it at 2/3 of its speed. At the top of the arc the boat spans about 30%
    of the frame width, with the beast above it inside the letterbox.
  * **Phone cost.** Low preset, 2340x1080, JIT off, P95: 1.4a0 4.9 ms, 1.4b0 4.0 ms, 1.4c0 4.5 ms.
  * **Tests.** `tests/colosseum_cpintro12_test.lua` and `tests/colosseum_cpintro13_test.lua`.
  -- cpintro13
  * **Drum mix (round 14).** An offline mixdown of the three chases went through the app's own music path (the
    MusicEngine chunks on the cinematic's clock, plus the drum and effect plays; kit-only WAVs, never in the repo). With
    the layer at full level, the drums ran 8-9 dB over the ducked song and the mix clipped on impacts. `CpiDrums.MIX =
    0.28` (about -11 dB) now puts the groove about 3 dB under the song. Taiko and impact accents come up level with it,
    and the drums never clip. The duck from 127 to 84 (500 ms) and back (700 ms) is a smooth linear ramp. The only
    peaks left near full scale are single disc effects in the Entei chase and the fights.
  * **Searchlight (round 14).** `CpiCraft.beam` gained add-only options: `r0` (the radius at the lens), `core` (a hot
    narrow core down the first 60%) and `pool` (a lit pool where the beam lands). The Entei gunship's beam now reads as a
    clear shaft onto Entei in cameras 1 and 2. Phone cost, low preset at 2340x1080, JIT off, P95: 5.4, 5.5 and 5.9 ms.
    Test: `tests/colosseum_cpintro14_test.lua`.
  -- cpintro14

## 8. Post-credits: "MEANWHILE..." (cpcred1)

**cpwreck6 pass (last montage round before the trailers).** A NEW GAME was driven through the real app (launcher ->
COLOSSEUM+ slot -> NEW GAME -> THE OPENING -> the field; FIXTURE flags for the story to Realgam and the new pre-credits
order; the disc's credits through native 95's own path, Warp24.change to the ending floor) into the montage, the delivery
record (16 real rooms rendered, none failed, slowest 1.7 s) and the disc's save question - that run found a real bug: in a
new game every field A was a stack overflow (plus/jump/WesJump re-wrapped FieldEvents.pressA every frame; follow/Follow wraps
it later in a new game) - fixed, wrapped once per table. Places dressed further (CpcWorld): THE WHIRL SHOALS (broken foam
streaks, spray, gull-roost caps, a snapped channel marker, drifting planks), STARFALL BASIN (scorch streaks, ejecta, smouldering
fragments, an abandoned survey camp), THE THUNDERHEAD CROWN (snapped cables, a toppled mast with insulators, fulgurite glass,
rain pools, boulders), THE EMBER CROWN (smoking vents, basalt shelves, embers), THE MESA OBSERVATORY (the dome moved in front of
the cameras - it sat behind every one and the last shot's eye ended inside it -, a radio dish, steps, rail lamps, the keeper's
hut, an annex for the reverse cuts), Ho-Oh's SUMMIT (banners, stone lanterns, the south stair, streamers). THE AERIE WRECK's
field: wind-cut rock crowds the trail and fills the furrow side (lanes kept to the find, the trainer, the plate) - the
build-right density audit on a played save went from walk 0.84 / 0.90 (default / zoomed) to 0.47 / 0.40. The montage's
legendaries (and the hunters' Shadow Pokemon, and the water reflections) now stand on their posed feet (spec.ground ->
CPLUS-INTRO-11's CpiGround: the pose's lowest skinned vertex, not the bind box; CpcBeat.GROUND = false restores the old
placement for before/after sheets) with soft contact shadows (CpcBeat.contactShadows: three nested discs at the contact
point, fading as the body rises; none for flyers in the air or reflections). -- cpwreck6

**cpchase1b: THE CHASES (user 2026-12-26: "Can we add a chase scene for all of them in anime live action style?" - all,
full chases).** Every montage legendary's beat now follows its own ~10 s CHASE shot `<id>_chase` (CpcChase.lua; listed
right before the beat, which hard-cuts in: no fade-in, the location card reads on the chase). Each chase runs the
legendary along a path through its own place onto the beat's mark, the hunters' craft (hover-bikes, jet boats, gunships,
subs, drones) behind it, with near-miss nets / harpoons / missiles / torpedoes (slow-mo), grapple tethers it snaps, leaps,
barrel rolls and a counter-attack with its own attack clip and element that downs one craft (hit-stop, flash, speed
lines). Cameras cut between side tracking, front dolly, pursuit, over a hunter's shoulder, a fixed whip-pan pass and
aerial views. Runners (GROUDON, the REGIS, DEOXYS) stride on CpiRig leg ops over their idle clip, grounded on their
lowest posed vertex with a contact shadow; fliers / swimmers bank into turns on their flight clip. Ground hunters: GROUDON
(bikes + harpoon gunship, caldera), the REGIS (bikes + drones round the vault, a leap onto the plinth), DEOXYS (bikes +
gunship in the crater). Fliers / swimmers: KYOGRE (subs, the deep), LATIAS (bikes skimming the sea), LATIOS (jet boats +
gunship), LUGIA (gunships over the storm sea), the three birds (drones / gunships through spires, storm and fire rim),
RAYQUAZA (three gunships round the spire), JIRACHI and CELEBI (drone swarms through the observatory / grove), HO-OH
(gunships over the summit). The montage is now ~305 s. JIRACHI's beat caps its framing pull (pullMax: the dark empty
frame at u .46-.54 is gone). -- cpchase1b

**cpworld1: THE PLACES, DETAILED (user 2026-12-26: "Polish and add more detail to all of the post game legendary cutscene
areas"; "The ships chasing are still very primitive polish the models add more details").** CpcWorld gains a second dressing
layer per place (W._X, run after the place's own dressing, every piece outside the cameras' and chase paths' keep-out):
SUNSCAR CALDERA a smoking volcano on the skyline with lava flanks and an ash plume, scorched trees, obsidian, the hunters'
stalled crawler + survey stakes (its tall basalt columns keep wider clear of the eyes - GROUDON's first frame had a dark
pillar at the edge); SALTWIND DEEP a drowned colonnade, glowing crystal clusters, sea fans, the hunters' lost submersible
with a torn net; THE LIGHTHOUSE ISLE far islands with pines, the keeper's lit cottage, a pier and a moored boat, the
hunters' buoy line; THE WRECK REEF spilled containers, coral heads, a lifeboat, the far light; RIMEFROST snow pines, an
icefall, an ice arch, the hunters' snow camp with sled tracks, cracks in the tarn; the THREE VAULTS the hunters' floodlight
rigs with cable runs to a generator, glyph bands, a hoist ring in the lighter roof (the lift's destination) - plus the rock
vault's rockfall and carved face, the ice vault's ice sheets and frozen crate, the deep lab's gantry, chains and hazard
stripes; HIGHMESA SPIRE mesas through the cloud sea, a serpent relief up the pillar, broken arches, grapple lines; THE TIME
GROVE glowing mushrooms, a stream, a mossy log, standing stones, the hunters' felling; STARFALL a containment ring and two
floodlights; far skylines for the storm / ember crowns, the summit, the observatory mesa and the shoals (a sea arch, a
wrecked tanker). Light: a brighter moon over the isles / reef, the vaults and STARFALL lifted (readable on phones, still
night / cave), DEOXYS's first eyes raised out of the crater wall. The carrier is drawn 1.55x (was 1.2: a speck in wide
shots), THE MANIFEST's hold has ribs, a catwalk, consoles and lamps, THE AERIE II rises with a drone escort. The chases draw
the hunter craft through the shared detailed set CpiCraft (cpintro12; CpcChase.CRAFT = false -> the old code-built craft)
with its exhaust / wake / downwash, prebuilt on the montage's open card. Real NEW GAME run to the credits + save: the
montage plays through, the save is written, and the disc's post-game news scene follows (no black screen). -- cpworld1

**cpworld2: THE NATURE KIT + THE CAPTURE DRONES (user 2026-12-26: "In celebisbarea the trees are just sphere blobs on top of
stick we need these models polished in these areas" / "Check other models in the areas for being too primitive as well add
detail and polish" / "The ships chasing are still very primitive polish the models add more details").** An ORIGINAL
Blender-script library (tools/colosseum_plus/assets/make_library_models_cpworld2.py -> lib_*_cpw2.glb, library_cpworld2.lua):
old forest trees (gnarled leaning trunks, flared roots, forked limbs, mossy bark, hanging vines, layered lobed leaf clusters in
several greens with sun-lit tips; 2 variants + a far LOD), conifers and snow-loaded conifers (needle mass + drooping needle
fans, snow drifts on every tier; 2 + LOD each), charred dead trees, fern / shrub / moss, and cleaved boulders with strata
(neutral grey tinted to each place; a mossy one; a fine hero one). CpcWorld swaps them in for the old primitives (W.LIB): the
grove (fewer, fuller trees: 2 hero + LOD, ~45k vertices high), the rime's snow pines, the isles' / far shore's pines, the
caldera's and the ashen steppe's burnt trees, and every boulder except the legendaries' perches. Trees are instances that sway
in the wind (W.drawInst); the grove gets falling leaves on top of its light shafts. The capture beats' drones are CpiCraft's
detailed hunter drone (CpcBeat.CRAFT; nose on the target, banking into the orbit, exhaust / downwash, searchlight cones in the
fight). No textures in the montage renderer, so leaves are cut-silhouette polygons and distant trees use low-poly LODs (no
texture impostors). -- cpworld2

**cpworld3: THE SET-PIECE KIT (user 2026-12-26: "Check other models in the areas for being too primitive as well add detail
and polish").** The last primitive props of the cpworld2 audit are original Blender models
(tools/colosseum_plus/assets/make_library_models_cpworld3.py -> lib_*_cpw3.glb, library_cpworld3.lua): keeper's cottage,
lighthouse, launch + lifeboat, containers, tanker, the freighter wreck (stern / bow), submersible, crawler, dome tents, sled,
crates, generator, control desk, gantry crane, flood rigs, shrine, ruined walls, standing stones, carved face, coral heads,
ice / storm / obsidian spikes, snow drifts, ash plume, vent smoke and the perch rocks (same footprint / top height). Lit
parts are separate "_glow" models baked into the emissive mesh; "_lod" models on the low preset. CpcWorld's W.set3 / frame3 /
spike3 bake them with the old rnd() calls kept in order (the seeded layout is unchanged); W.LIB3 = false or a missing .glb
falls back to the old primitive. Every place stays under 60k vertices high. -- cpworld3

**cpwreck5 pass (user 2026-12-26: "After the new ships hold, then show screenshots of them in their actual map locations" +
"Add custom animations to make the cutscenes more detailed and actiony like a live action anime").** THE DELIVERY RECORD
(CpcStills, 23.8 s, between THE MANIFEST and THE AERIE II): one surveillance still per legendary, in MANIFEST order, rendered at
run time from its REAL C+ room (the quest's last room: lq04_rig, lq05_cage, saltwind_isles, wreck_cabin, whirl_shoals,
lq10_vault, lq11_vault, lq12_chamber, lq09_crown, lq13_dome, lq14_lab3, lq15_heart, e12_crown, lq01_chamber, lq02_mesa,
lq03_depot) by the game's own room code - a light Field (no scripts / events / saves), hm/HmGround + the room's looks + its props
with a stub session that reads the save's + flags and writes nothing - with the legendary at the room's legendShow / captive /
pod spot, framed by a measured probe (the model alone drawn small, its pixel box read back, the camera re-aimed). One room per
frame behind a static burst; kept in memory only. REC frame, lock brackets with the dex tag, the room's real title over its
region; it ends on a 4x4 wall of all sixteen and "SIGNAL: THE AERIE II - LAST FIX - HOLDING LOW OVER <the ice road>"
(CPLUS-AERIE2-1's boarding tether). THE ANIME LAYER (CpcAnime, one STYLE per beat): wind-ups, lunges, a dodge, recoil +
stagger, a last roar, the struggle in the device (model-level motion + a bone tremor through Skeleton.chanHook), disc clips
cross-faded (0.14 s); the agents run in, duck, brace, wave the winch; hit-stop, slow motion into the decisive hit then a speed
ramp, quick hero-angle cuts, a whip pan, crash zooms, handheld shake; speed lines, impact flashes, an inverted ink frame on
the decisive hit (desktop), smear trails, dust, glints. The opening's beasts (same CpcBeat) have no style and are untouched.
Round 2: a still never runs PlusModelImport's convert + disc guard (the first-ever SALTWIND still spent ~100 s converting the
isle's original props; such a prop is left out of the picture), and one still over M.BUDGET_MS (4 s) turns the rest into
SIGNAL LOST cards. LUGIA (the shoals' rock wall) and ARTICUNO (the Cold-Plant's roof) use a THERMAL lock: the room dimmed and
cooled, the body in a heat palette inside a hard cyan outline. Elsewhere in the round: R15 / THE AERIE WRECK density pass
(data/rooms/road_r15.lua, aerie_ruins.lua - seeded rock and crash litter, solid where it stands up, rock shoulders at the ways
in) and the wreck's key-item icons in the bag's square (plus/items/CpwKeyIcons.lua, drawn in code).

**cpwreck4 pass (user 2026-12-26: "Add more details to the cutscenes and polish the models even further").** The camera keeps
each legendary whole: the player measures every beat subject's posed body after drawing it (CpCredits.measure, the skinned
joints' box), and CpcBeat.frame backs the eye off along the view line (and leans the aim to the body) until the box fits the
2.35 letterbox - LATIAS / LATIOS no longer fly out of frame, KYOGRE's fins and LUGIA's rearing head stay in. Rimefrost's snow
and ice were darkened under a softer bloom. The hunters' kit got a detail pass (drone rotor blades, sensor hood, seams, plates,
vents, antenna, running lights; the carrier's bridge window band, nozzles, bay lamps and doors, hull seams, deck turrets, mast
beacon, radiators; pod ribs / latches / bolts / hazard foot; net knots and clamps; crystal clusters; launcher legs, shroud,
muzzle, net drum, sensor). Each beat now shows two hunter AGENTS on dry land at the camera's flanks commanding the capture
(blinking beacons, red targeting beams while they attack), a landing burst when a flyer falls, debris chunks on every ground
impact, and per-place atmosphere (CpcShots.ATMOS: ground fog layers, light shafts down the sun line). Phone low mode keeps
half the fog, no shafts, and the kit's lower-detail versions. The carrier's look is exported (CpcWorld.W.SHIP) for the AERIE II
as a playable place (CPLUS-AERIE2-1). -- cpwreck4

**cpwreck3 rebuild (user 2026-12-26: the dogs move to the opening; every other legendary gets its own beat; "have the
enemies attack them in different ways have the pokemon faint and then play the capture animations").** Sixteen beats, one
per legendary, each with its own place card: GROUDON (Sunscar Caldera), KYOGRE (Saltwind Deep), LATIAS (The Lighthouse Isle),
LATIOS (The Wreck Reef), LUGIA (The Whirl Shoals), ARTICUNO / ZAPDOS / MOLTRES (the Three Crowns), REGIROCK (The Rock Vault),
REGICE (The Ice Vault), REGISTEEL (Rustgate Deep Lab) - one vault after another -, RAYQUAZA (Highmesa Spire), JIRACHI (The Mesa
Observatory), DEOXYS (Starfall Basin), CELEBI (The Time Grove), HO-OH (Mt. Battle Summit); then THE MANIFEST (the sixteen in
their pods in the carrier's hold) and the AERIE II / TO BE CONTINUED. About 119 s. Each beat (CpcBeat.lua) runs in three
stages: FIGHT (the legendary's own disc attack clips + its element - beams, bolts, quakes, orbs, flame / leaf / water - downs a
drone; the hunters attack two different ways per beat: drone volleys, their Shadow Pokemon (HOUNDOOM / SKARMORY / TYRANITAR,
dark violet), net launchers, sonic pulses from the carrier, an ambush from cover, the carrier's cannon), FAINT (hurt clip, then
the disc faint clip by phase, capped per species so nothing rolls onto its side: FAINT_CAP / FAINT_FROM / FAINT_ROLE), CAPTURE
(a different device per beat: containment pod, net, beam tethers, freeze field, stasis lattice, or a STRUGGLE that breaks the
first lattice before a gold one takes it), then the winch up into the hunter carrier. Clips come only from the .pkx motion
table by role (idle / attack / special / damage / faint) - a raw clip number laid RAIKOU on its side in cpwreck2. Places are
real terrain + dressing (CpcWorld.lua: polar height field, skyline, place props, water with reflections over the sea places).
Cards carry a soft backing plate (CpCredits.drawPlate) and fade before any capture device closes. The beasts' beats stay
buildable for the opening (CpcShots.BEASTS / beastShot / beat).

User 2026-12-26: after the game's NORMAL credits (the disc's staff roll at the end of the story, as it plays inside a
COLOSSEUM+ run - not the + League's own credits after the Elite Four) a cutscene shows the others capturing every other
legendary at the place it is caught, to foreshadow what comes next. MEW and MEWTWO are not in it: the user moved their
rescue BEFORE the credits (they are the first legendary rescues; COLOSSEUM_PLUS.md 8), so the player has already seen them.

**Story order now (+ only).** P / I1-I3 -> Agate + Mt. Battle's story (disc 1071) + HM02 STRENGTH + the 2nd badge ->
THE AERIE WRECK (R15 THE CRASH ROAD to the crash site of this cinematic's lab; its records give the TRACKING LOG, later the
PSI TRACE; COLOSSEUM_PLUS.md 8 "the crash site" - MEW / MEWTWO escaped, they are not in it) ->
E13 "The Collector's Crawler" (LQ17 MEW, Lv 34-41) -> E14 "The Glass Flats" (LQ18 MEWTWO, Lv 41-46) -> the three birds
(LQ01-LQ03 now wait for LQ18) -> I8 -> Realgam Tower (a gate on D4_out turns the player back until LQ18 is done:
"Before the Tower") -> the disc's credits -> **this montage** -> the disc's save question -> the post-game. E13 / E14's own
post-game side quests (SQ55, SQ56, SQ70, the crawler's DRIVER, R14) still open after the credits. Old saves: a save past the
credits keeps the old (post-game) offer and lines; a save inside the Realgam rounds is never stopped; a save that already
asked a quest keeps it. Pre-credits lines for E13 / E14 / LQ17 come from plus/intro/CpcLore.lua (the Aerie's salvage, not
the "after the tower" lines).

**Lore.** The AERIE fell, but its backers (the overseas buyers who paid the Collector and Captain VANE) did not. While Wes
fought up Realgam Tower, their drones were out over Orre and beyond. Every legendary they take here later turns up as a
SHADOW in a post-game villain's hands at the same place (LQ04-LQ16) - the montage is the "how". The six ORRE legendaries Wes
already holds (the birds, the beasts) stay his: cpwreck2 shows the backers taking OTHER birds and beasts of their kind far
beyond Orre, then the six on the holo table as the next targets. The captured ones are shown in
their normal colours (they are not Shadows yet).

**Flow.** Ending45's staff roll ends -> Ending46.after is wrapped (plus/intro/CpCredits.lua): in a + field the montage plays
first, then the disc's steps (flag, "save?") run unchanged. A vanilla run never loads PlusBoot, so nothing is wrapped; the
+ League's credits (plus/league) are another path and never reach it. Skip: like the opening (any button -> "Press again to
skip" -> fade). Seen flag `cpcred1.seen`. Replay: `CpCredits.replay(fe)` (front end, the opening's replay slot; the
PlusLauncher row is CPLUS-INTRO's).

**Storyboard (about 79 s).** Every capture beat runs the same grammar, scaled to the place: the legendary at rest in its
place's light (0-30 %) -> three AERIE drones swoop in (12-40 %) -> lattice beams (34-62 %) -> the STASIS LATTICE (the
opening's hex cage) closes from huge and faint to tight and bright, the legendary's idle slows to a stop -> white flash +
clank (62 %) -> a light column winches the cage up out of frame (68-100 %). A small place card bottom-left (place / region).

| # | shot | place card | who | look |
|---|------|------------|-----|------|
| 0 | open (3.4 s) | MEANWHILE... | - | black; the cast loads behind it |
| 1 | groudon (5.6) | SUNSCAR CALDERA / ORRE - THE DEEP DESERT | GROUDON | red dusk, lava cracks, embers |
| 2 | kyogre (5.2) | SALTWIND DEEP / BENEATH THE COVE | KYOGRE | blue-green deep, bubbles |
| 3 | latis (5.6) | SALTWIND ISLES / THE LIGHTHOUSE ISLE - THE WRECK REEF | LATIAS + LATIOS (one cage) | night sea, lighthouse, spray |
| 4 | lugia (5.8) | THE WHIRL SHOALS / BEYOND THE ISLES | LUGIA | storm, rain, lightning |
| 5 | regis (6.0) | THE THREE VAULTS / ROCK VAULT - ICE VAULT - RUSTGATE DEEP LAB | REGIROCK, REGICE, REGISTEEL | dark vault, three plinths, dust |
| 6 | rayquaza (5.8) | HIGHMESA SPIRE / ABOVE THE CLOUDS | RAYQUAZA | sunset over the cloud sea, wind |
| 7 | jirachi (4.6) | THE MESA OBSERVATORY / THE WISHING NIGHT | JIRACHI | dome, starlight motes |
| 8 | deoxys (5.0) | STARFALL BASIN / THE IMPACT SITE | DEOXYS | violet night, meteors, a launch tower |
| 9 | celebi (4.6) | THE TIME GROVE / UNDER THE RELIC FOREST | CELEBI | green gloom, trunks, motes |
| 10 | hooh (6.0) | MT. BATTLE SUMMIT / AT FIRST LIGHT | HO-OH | dawn gold, drifting feathers |
| 11 | orre6 (4.6; cpwreck2, was 7.0) | THE ORRE SIX | ARTICUNO, ZAPDOS, MOLTRES, ENTEI, RAIKOU, SUICUNE as blue holograms | a short tie-in: the backers' holo table, "still with the snag machine boy - for now" |
| 12 | aerie2 (9.0) | TO BE CONTINUED | - | the AERIE II (the opening's ship, violet-lit: its cargo is being turned) rising through red clouds |

Models: the player's own disc battle models by species index at run time (Gen 3 rows by the disc's internal order:
REGIROCK 401 .. DEOXYS 410), loaded one per frame behind the opening card; no disc data in the repo. Places are original
low-poly sets (CpcShots.lua). Shot list, places and cast: plus/intro/CpcShots.lua; hook + player: CpCredits.lua.

**cpwreck2 (USER 2026-12-26: "the birds and the beasts should have their own capture scenes animated").** Six more capture
beats, in the montage's order after LUGIA (the birds, one sweep: the camera keeps travelling left to right over three peaks)
and after RAYQUAZA (the beasts, low and fast). They happen FAR BEYOND ORRE, across the sea, to other birds / beasts of their
kind, so they never contradict C+'s own catches (ARTICUNO I5, LQ02 / LQ03, the disc's Shadow beasts incl. Dakim's ENTEI). Each
legendary is animated with its own disc clips: it lashes out at the drones (clip 3, the special attack) as the beams lock on,
then reels (clip 7, the flinch) and freezes as the lattice seals; the birds bob in flight, RAIKOU / SUICUNE turn to face the
drones. Order now: open, groudon, kyogre, latis, lugia, ARTICUNO, ZAPDOS, MOLTRES, regis, rayquaza, RAIKOU, ENTEI, SUICUNE,
jirachi, deoxys, celebi, hooh, orre6 (4.6), aerie2 (about 101 s).

| shot | place card | who | look |
|------|------------|-----|------|
| articuno (4.0) | THE RIMEFROST CROWN / THE THREE CROWNS - FAR NORTH, BEYOND THE SEA | ARTICUNO | pale cold dawn, snow-capped peaks, blowing snow |
| zapdos (4.0) | THE THUNDERHEAD CROWN / THE THREE CROWNS - THE STORM RIDGE | ZAPDOS | storm ridge, rain, lightning |
| moltres (4.2) | THE EMBER CROWN / THE THREE CROWNS - THE FIRE RIM | MOLTRES | fire-rim dusk, embers |
| raikou (4.0) | THE STORMPLAIN / THE ROAMING LANDS - ACROSS THE SEA | RAIKOU | grass plain under a storm, wind, lightning |
| entei (4.0) | THE ASHEN STEPPE / THE ROAMING LANDS - THE OLD FIRE | ENTEI | burnt trunks, ash glow, embers |
| suicune (4.4) | THE MIRRORLAKE / THE ROAMING LANDS - THE NORTH WIND'S SPRING | SUICUNE | night spring, mist on the water |

* status (cpcred1): all 13 shots built; tests tests/colosseum_cpcred1_test.lua. (cpwreck2: 19 shots; tests/colosseum_cpwreck2_test.lua)
* CPLUS-CUTMODELS-1 (cpcmod1, 2026-12-29): the worst props, scored in their real shots, re-made as original models: the net
  launcher, the carrier, the pier telescope, the REGI portal + plinth, Ho-Oh's gate, banners, lanterns and stage
  (tools/colosseum_plus/assets/make_library_models_cpcmod1.py -> lib_*_cpw9.glb, library_cpcmod1.lua). Same spots, sizes, tops
  and lamps; each has a `_lod` for the low preset. Switch: CpcWorld.CUT9 (env CPCMOD1OFF=1 = the older pieces). Budgets as
  before: a place stays under 60k vertices high and 26k low; no extra draw calls. Test: tests/colosseum_cpcmod1_test.lua.
* CPLUS-CUTMODELS-2 (cpcmod2, 2026-12-29): the places themselves - the birds' perches (also walkable in THE THREE CROWNS), LUGIA's
  sea stacks, RAYQUAZA's crown / pillar / serpent / buttes, DEOXYS' meteorite + crystals, the observatory + railing, LATIOS'
  freighter + containers, MOLTRES' vents + smoke, SUICUNE's stone; lava cracks, scorch marks, foam and water glints are tapered
  strokes on the surface instead of bars (tools/colosseum_plus/assets/make_library_models_cpcmod2.py -> lib_*_cpw8.glb,
  library_cpcmod2.lua). The AERIE wreck's loose crates / scatter / glass are re-made too (lib_aerie_*_cc2.glb). Switches:
  CpcWorld.CUT10 and PlusModelImport.CPCMOD2 (env CPCMOD2OFF=1 = the older pieces). Same seeded layout (the old rnd calls are
  kept), same budgets, no extra draw calls. Test: tests/colosseum_cpcmod2_test.lua.
* **The POKeMON's acting layer (cpcanim2):** plus/intro/CpcAct.lua, called for every POKeMON CpIntro's P:drawActor draws. A runner's
  shot hands it `spec.step` (track, facing, speed) and follow/FollowStride places its feet; the authored trunk clips follow the same
  phase. In its idle a legged one stands on planted feet (weight shift, breath, lunges and recoils over them); all of them watch
  `S.foes`, and head and tail follow through. A shot's own leg poses, leaps and skids stay. Switch: CpcAct.ON (env CPCANIM2=0 =
  as before). Test: tests/colosseum_cpcanim2_test.lua.
* next: place sets as real models (the caldera, the observatory dome, the spire), a capture-specific clip per species, music
  by ear, a PlusLauncher replay row next to the opening's, a phone timing. -- cpcred1
