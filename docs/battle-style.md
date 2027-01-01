# BATTLE UI (battle style) - another game's battle screen over this game's battle

User request, 2026-12-19: *"add in a feature to all games in the options that
allows you to use the battle systems ui from any other game similar to the
menus feature ... so long as the pokemon exist in that other games battle
system"*.

OPTIONS -> **BATTLE UI** (every Pokemon generation's OPTIONS: Gen 1/2
`OptionsMenu`, Gen 3 `Gen3Options`, Gen 4/5 `Gen4Options` all build on
`OptionsMenu.buildRows`). Values: **OWN** or any *other imported* Pokemon game.
Stored per game as `options.battleUi[<version>] = <donor>`.

> The key and the label are deliberately NOT `battleStyle` / "BATTLE STYLE":
> that is the Game Boy's SHIFT/SET option and already lives in every options
> file (round 1 found it the hard way: `options.battleStyle` is the string
> `"set"`).

Code: `src/battle/BattleStyle.lua` (installed from the last lines of
`src/battle/BattleState.lua`), `Font.captureState / Font.restoreState`
(`src/render/Font.lua`), the row in `src/ui/OptionsMenu.lua`.
Test: `tests/battle_style_test.lua` (54 checks, headless).
Kit: `scratch_claude/battlestyle1` (real app, real input events).

## 1. Survey - what each game's battle screen is made of

All Pokemon battles in this repo run on ONE engine, `src/battle/BattleState.lua`
(13.7k lines: queue, rules dispatch, menus, input, draw). What differs per
game is (a) which *layout family* draws it and (b) which cache modules that
family reads. Rules are dispatched separately (`GameVersion.isGenN()`,
`Gen4Damage`, `Gen45Abilities`, rulesets).

| family | games | surface | layout code | battle UI pieces | read from the cartridge at import | species a donor can draw |
|---|---|---|---|---|---|---|
| Game Boy (gb1/gb2) | Red/Blue/Yellow; Gold/Silver/Crystal, Prism, Polished | 160x144 (WIDE: 304x144) | `BattleState:drawClassic`, `drawHUDs`, `drawTextArea`, `WideBattle` | tile HUD boxes + HP/EXP bars (`HudTiles`, Gen 2 `Gen2Hud140/141` HUDs run from ROM incl. Prism/Polished, `Gen2HPBar152`), 2x2 FIGHT/PKMN/ITEM/RUN, move list box, GB font (`Font`, `data.font` pages + charmap), SGB/CGB palettes (`PaletteFX`, `data.palettes`), slide-in intro, ball poof, move animations (`AnimPlayer`/`Gen2AnimPlayer`, `data.battle_anims`, `subanims`, `tilesheets`), Crystal pic animations (`PicAnim`) | font, palettes, mon front/back pics (`pokemon.spriteFront/Back`), battle anims, trainer pics, HUD tiles | Gen 1: 1-151; Gen 2: 1-251 (Unown letters as forms) |
| GBA (gba) | Emerald, FireRed | 240x160 (WIDE: window width) | `src/battle/Gen3Battle.lua` (3.1k) | healthboxes + bars from `constants.gen3BattleHud`, message/menu windows (`gen3BattleTextbox`, `gen3BattleMenu`), terrain backdrops + platforms (`gen3BattleTerrain`, `gen3BattleScenes`), elevation (`gen3Elevation`), battler coords, ball throw (`Gen3BallAnim`), move anims (`Gen3MoveAnim`, `gen3BattleAnim*`), Emerald front-pic animations (`MonAnim`), five Latin font faces, FRLG intro (window opening) | all of the above + pics (true colour, shiny = separate pic) | 1-386 (Castform/Deoxys/Unown forms) |
| DS Gen 4 (ds4) | Platinum, Renegade Platinum, HeartGold, SoulSilver | 256x192 top + bottom screen (single-screen: top + `PANEL_H` panel) | `src/battle/Gen4Battle.lua` (4.4k) | Platinum healthboxes, gauges, backgrounds x time of day + platforms (`gen4_graphics`, `gen4_battle_art`), touch subscreen FIGHT/BAG/RUN/POKeMON + move buttons in type colours (`gen4_move_buttons`, `Gen4Subscreen`), type icons, `Gen4BallAnim`, `Gen4MoveAnimPlayer` + particles (`gen4_battle_anims`, `gen4_move_anims`, `gen4_particles`), `Gen4SwitchOut`, Gen 4 fonts (faces `subscreen`, `system`), in-battle bag/party (`Gen4BattleBag`, `Gen4BattleParty`) | all of the above + species sprites/offsets (`gen4_species_sprites`) | 1-493 (+ Gen 4 forms the cache drew) |
| DS Gen 5 (ds5) | Black, White | same DS frame | `Gen4Battle` + `Gen5BattleHud`, `Gen5BattleLayout`, `Gen5BallAnim/Art`, `Gen5MoveAnimPlayer`, `Gen5BattleText` | BW healthboxes/gauges (`gen5_battle_ui`), BW scene, BW dark message frame, BW bag (`Gen5BattleBag`) | `gen5_battle_ui`, `gen5_battle_scene`, `gen5_move_anims`, `gen5_particles`, BW sprites (`Gen5BattleSprites`, form sprites) | 1-649 |
| GameCube (gc) | Colosseum, XD | 3D | `src/colosseum/battle/*` (`BattleApp` + `Battle19/20`, `BattleCam36`, `Intro38`, `Catch39/40`, `fx/`) on the Colosseum runtime (not BattleState) | 3D stage model, POKeMON + trainer models with .pkx motions, camera, windows 0x45-0x50 from start.dol, Colosseum text banks | everything from the disc (models, stages, windows, text) | 1-386 (+ Colosseum/XD forms) |
| Zelda | ALttP, Minish Cap | - | - | not applicable (no Pokemon battles) | - | - |

Where a species lives: Gen 1/2 caches key `pokemon` by `"SPECIES_001"`,
Emerald/FireRed by name (`"PIKACHU"`, national number in `dex`), the DS games by
the national number. The style goes through the national number everywhere
(`BattleStyle.nationalOf`, `BattleStyle.donorKey`).

## 2. Architecture

* **Host keeps the battle**: rules, damage, AI, queue, the text it prints,
  sounds and music, its pushed screens (in-battle party list, bag, level-up
  window, nickname prompt, evolution) and its trainers' pictures.
* **Donor draws the battle screen**: layout family, healthboxes and bars, text
  box and font, command and move menus, intro, ball throw, move animations
  where the donor has them, backdrop/platforms, every POKeMON picture.

How (no fork of BattleState, everything from `BattleStyle.install`):

1. `BattleState:enter` decides the style once (`BattleStyle.decide`); the
   battle gets `battle.battleStyle` and its `data` becomes the **update view**:
   host modules for everything except the presentation modules (`gen3/4/5_*`
   art, move-animation scripts, `font`, `screens`, `icons`, palettes,
   `constants.gen3Battle*/gen4Battle*` layout tables), which come from the
   donor ONLY (a keep-host list protects rule modules such as
   `gen4_trainer_prize`, `gen4_trainer_ai`, `gen5_forms`, music, text banks).
2. The layout predicates `gen3Layout / gen4Layout / isWideBattleLayout` answer
   by the donor's family (Game Boy -> classic, GBA -> Gen 3, DS -> Gen 4 frame
   with Gen 5 art when the donor carries `gen5_battle_ui`).
3. Every presentation method (`draw`, `drawBattleField`, `uiSize`,
   `sgbPalettes`, `colorMode`, `windowStyle`) runs inside **the scope**:
   `GameVersion` answers the donor, `battle.data`/`battle.game` read the
   **draw view** (donor first, host fallback; the host's move/item/trainer
   tables, with move types spelled out in full + `typeId` because Emerald says
   `ELECTR`), the donor's font + theme are in force, each battler wears the
   donor's picture (built with `BattleState.makeBattler` on the draw view,
   kept per species/shiny/form/gender) and the donor's species key, and a
   literal `assets/generated/...` path resolves into the donor's folder when
   the donor has that file. Everything is restored when the draw returns,
   error or not; a donor draw that keeps raising drops the battle to OWN.
4. Messages are encoded into glyph codes when they start; a styled battle
   encodes them in the donor's font (`startMessage` wrapper) - Emerald codes
   through Platinum's charmap printed "eXZPRWj" for PIKACHU.
5. The donor's modules are read straight from `<donor>/data/generated/` and
   re-pointed into `<donor>/assets/generated/` (MenuStyle's method): nothing
   of the donor is mounted, the host's data table is never written.

6. Input: the d-pad walk of the command menu follows the donor's layout (the
   DS's 1+3 grid, Emerald's 2x2, the Game Boy 2x2); a tap is hit-tested inside
   the scope, so a DS donor's touch panel works under a one-screen host
   (`touchpressed` is one of the scoped methods); pads go through the same
   Input path as keys.
7. Mods: an arena mod (DRAMATIC_SHAPE's in-world 3D battle) steps aside for a
   styled battle (`mods/DRAMATIC_SHAPE/lib/OverworldBattle.lua` checks
   `battle.battleStyle`), and its `pokemon.sprite` side swap (front pic for the
   player) is bypassed while the donor's pictures are built.
8. A Game Boy donor on a GBA/DS host draws through the flat path (pre-coloured
   pictures on the surface) rather than the SGB zone pipeline, whose 160x144
   pixel canvas is composited through the Game Boy display scale only a Game
   Boy host has (first run: the HUD came out ~5x).

### Resolution / screens (letterbox + scale rules)

The battle surface is the DONOR's: 160x144 (Game Boy), 240x160 (GBA; WIDE grows
it), 256x192 (DS) - asked through `uiSize` inside the scope, and the renderer
integer-scales/letterboxes it exactly as it does for the donor's own game.
A DS donor on a one-screen host (Gen 1-3) runs the single-screen layout: the
touch menu is the panel under the top screen (`Gen4Battle.singlePanel`); on a
DS host the second-screen mode in force is used. The host's pushed screens
(party, bag) keep their own surface size and are letterboxed inside the
battle's window.

### The per-battle species check (fallback rule)

At the start every POKeMON of both sides (whole party + whole enemy party) is
checked against the donor: national number within the donor's dex (Gen 1 151,
Gen 2 251, Gen 3 386, Gen 4 493, Gen 5 649, GameCube 386), the donor has a
front and a back picture for it, and a non-zero form is one the donor drew.
Any miss -> that battle is drawn as OWN, logged once
(`battle style: <host> battle drawn as OWN, not <donor>: <why>`). The battlers
on the field are checked again every 30 frames (a caught or traded-in mon);
a miss detaches the style for the rest of that battle.

### Online / link battles

Presentation only: nothing in the style touches the battle's wire state or
its rules; each player sees their own BATTLE UI.

## 3. Pairs (round 1)

See the round report table (filled from the kit runs):
`scratch_claude/battlestyle1/RESULTS.txt`.

## 3b. Round 2 (2026-12-19)

Fixes:
* Emerald's move names are set in FONT_NARROW, as the cartridge sets its four
  move windows (they were cut to "THUNDERBO." in the dialogue face). FireRed's
  cache has no narrow face and draws exactly as it did (its own OWN screen
  cuts the same way).
* A Game Boy donor's catch on a non-Game-Boy host hides the caught POKeMON
  (the GB screen loses it into the ball; the host's chain is another
  generation's).
* The Game Boy donor's EXP bar is drawn: the fraction comes from the HOST's
  growth curves (the donor names growth rates its own way) and the length from
  the donor's bar.
* The ball chain is built inside the donor's scope, so a GBA donor's ball
  lands on the foe under a DS host (it came down on the player's HUD row:
  Emerald's elevation table was asked by Black's species key).
* DRAMATIC_SHAPE's native DS arena (NativeGen4 / NativeWide) steps aside for a
  styled battle the way its Game Boy arena does, so a Black host shows the
  donor's backdrop instead of its own field.
* A crash in round 2's own code (the EXP patch read LAYOUT before its
  definition) is covered by tests/battle_style_test.lua.

**COLOSSEUM AS A DONOR** (`src/battle/BattleStyle3D.lua`): offered only when the
Colosseum cache is imported and current (`src/colosseum` isReady); XD is not a
donor yet. A presenter table with BattleApp's metatable is fed every frame from
the host battle and draws with Colosseum's own pieces: a read-only field
stand-in (ColosseumCache, the import index, TexCache, model cache), the stage
(`colosseum_battle18` fields: a trainer battle in the first Colosseum arena, a
wild one on the first open field) loaded as BattleApp:loadScene does
(models/StageAnim: moving parts and the sky sets; models/SkyFar: the far plane
past the sky dome), the POKeMON models (pkx), the battle camera (Cam36:
send-out shots, hit / faint shots, idle shots), the HP boxes / message window
/ command and move windows (GameWindows + GameUi, Colosseum's font). Species:
1-251 directly, 252-386 by name against the disc's own names; > 386 or a form
other than Unown's -> that battle is OWN. RECONSTRUCTED: which motion plays
when (hit / faint off the host's HP numbers), the stage per battle kind, the
trainer models in the intro. Not played: move particle FX, the ball's own
sequence, Colosseum's lighting/fog passes that its Battle Mode installs (the
installs expect BattleApp's own queue; installing them moved the camera off
the shots).

## 3c. Round 3: Colosseum like Colosseum (2026-12-19)

* The host battle is fed into Colosseum's own event queue (BattleApp:next /
  eventDone / update) instead of being drawn frame by frame: a send-out is an
  `appear`, a switch a `switch` (the recall), a move the host performs
  (`BattleState:performMove` hook) a silent `msg` naming the Colosseum move
  (Gen 1-3 numbers are shared; past 354 a move of its type, S3.TYPE_MOVE) plus
  the user's attack / special motion, an HP drop (the battler's real HP) a
  damage motion, 0 HP the faint motion + `faint`, and a throw
  (`ballChain` hook: the host's caught / shakes) the ball steps of
  front/Snag1 for the host ball's row (plain balls; S3.BALL_INDEX).
* Installed on BattleApp: battle/Wzx33, Ps35Battle, Cam36Battle, Cam37Battle,
  battle/fx/Fx1 (and every fx round it chains), front/Snag1; and the
  renderer's global passes (render/gfx/Gfx.installGlobal), which give the
  stage its own lights and fog through Gfx.bind(self, "battle"). Not Battle
  Mode's intro / flow wrappers.
* The camera: Colosseum's shots, then a clip test against the stage's render
  triangles (field/CameraOcclusion): a shot whose sight line hits scenery is
  replaced by the first clear standard shot (BattleApp's view, its mirror, a
  higher one). Logged per battle.
* Trainers: the enemy's Colosseum model by the host trainer's class and gender
  (S3.CLASS_MODELS, S3.FEMALE_OF, S3.FEMALE_NAMES, S3.GENDER_FALLBACK); the
  player's by the host player's gender (S3.PLAYER_MODELS: a female player is
  the Advance-style girl pkx_agb_f_a1, never WES).
* The queue is the presenter's only: a step stuck for 8 s (or 24 queued) is
  dropped and logged; the host's battle never waits on it.

## 3d. Stage C: 2D battle screens inside Colosseum, Colosseum+ and XD (2026-12-22)

OPTIONS -> TEXT & GAMEPLAY -> **BATTLE UI** in the GameCube games
(`ColoOptionsSettings`, the row before SHINY ODDS; XD's own options screen
lists it on its TEXT & GAMEPLAY page, `src/xd/Xd22Options.lua`). Values: OWN or
any imported GB / GBA / DS Pokemon game. Colosseum and Colosseum+ share one
document; XD keeps its own copy (Xd22Settings), so each game remembers its own
choice. A stored donor that is not imported right now is kept and reads as OWN.

Code: `src/battle/BattleStyle2D.lua` (installed from the last lines of
`src/colosseum/battle/BattleApp.lua`; the row from `ColoOptionsSettings`).
Test: `tests/battle_style2d_test.lua`. Kit: `scratch_claude/battlestyle4`.

How: the HOST is Colosseum's battle code (BattleApp + every round's installs;
XD's XdBattle and COLOSSEUM+'s PlusBattle run on it): rules, AI, lines, sounds,
input. On a battle's first update the style is decided; a styled battle gets
instance `draw` / `keypressed` / `touchpressed` fields (ahead of every round's
draw wrappers and XD's own draw). The draw feeds a **puppet BattleState** --
the 2D engine's own screen object built on the donor's data and never run --
with the host's state each frame (who stands in which of the four places, HP
shown while a bar drains, status, the line being typed re-wrapped to the
donor's box, the open menu and its cursor, the chooser in a double) and draws
it inside the donor's scope (GameVersion, font, theme, asset paths, the plain
backdrop) onto the donor's own surface (160x144 / 240x160 / 256x192 + the
touch strip), scaled whole and centred into the battle's view.

* Menus: the command menu shows the host's choice under the donor's cursor; the
  fourth entry is the host's (Colosseum's CALL, drawn in the donor's box). The
  d-pad walks the DONOR's layout (DS: FIGHT over BAG / CALL / POKeMON); a tap
  on a DS donor's touch strip picks that button. Moves: the host's names, PP and
  types (Shadow moves and a Shadow POKeMON's hidden "????" as the host shows
  them). Target choice in a double: the chosen foe blinks.
* Damage blinks the POKeMON hit; a fainted one leaves the field (picture, then
  healthbox).
* Stays Colosseum's: the in-battle party / bag / KO switch / forget-a-move
  screens (drawn by the host over its own scene), the intro trainers, the snag
  / ball sequence, move effects, sounds and music.
* Per-battle check: every POKeMON of both parties must be drawable by the donor
  (dex range, front + back picture; Colosseum's Hoenn numbers matched by name).
  A Game Boy donor has no doubles: a double battle with one is OWN. Logged as
  `battle style 2D: colosseum battle drawn as OWN, not crystal: species 336
  (HARIYAMA) is not in crystal`.

Stage B fix this round: a Colosseum-donor camera shot whose eye is inside a
standing POKeMON / trainer model's bounds is replaced by the first clear
standard shot (`BattleStyle3D.eyeInsideModel`).

## 3e. Round 3 (2026-12-22): Shadow POKeMON, move animations, the ball, XD as a 3D donor

Code: `src/battle/BattleStyle2DFx.lua` (new; called from BattleStyle2D's puppet,
sync, scope and draw, and from a `BattleApp.next` wrapper installed by
`BattleStyle2D.install`), `src/battle/BattleStyle3D.lua` (XD), one fix in
`src/render/Font.lua`. Tag `-- battlestyle3`. Test: `tests/battle_style2d_test.lua`.

* **Shadow POKeMON in a 2D screen.** A Shadow POKeMON's picture is washed
  toward a dark purple that pulses (the GBA BlendPalettes wash the move
  animations use, through `gen3AnimTint`, so every family's picture path takes
  it). Hyper Mode (Colosseum, `m.hyper`) / Reverse Mode (XD, `m.reverse7`):
  the wash turns red and quicker, and a **HYPER** / **REVERSE** tag in the
  donor's font sits over the picture. The colours are RECONSTRUCTED (no 2D
  screen has an aura). The hidden "????" moves (Battle20, move 357, 0 PP,
  unusable) show **PP --/--** in every donor's move window and DS touch strip
  (they read "0/5" before).
* **The donor's move animations.** When the host performs a move (its "used X!"
  line names the move, then the user's attack / special motion starts) the
  donor's own animation engine plays it on the puppet: Crystal's bytecode
  player, Emerald's particle programs (Gen3MoveAnim), Platinum's / Black's
  effect players -- for moves 1-354, which the GameCube games number as the
  cartridges do (Crystal: up to 251). A move the donor has no animation for
  (Shadow moves 355+) flashes its target instead: white, purple for a Shadow
  move. Silent (the sounds stay the host's). The players are ticked at 60 a
  second inside the donor's scope; the host never waits on them.
* **The donor's ball throw.** front/Snag1's steps (every throw: snag or wild
  catch) start the donor's own throw on the donor's screen with the host's
  ball item, shake count and result: Emerald's Gen3BallAnim, the DS's Gen4 /
  Black's Gen5 ball, Crystal's throw script. A SNAG (a trainer's POKeMON) is
  never swatted away and its ball is drawn in the Snag Machine's purple and
  black (a palette swap of the donor's ball, RECONSTRUCTED colours). The target
  stays on the donor's screen while the donor's throw or the host's snag steps
  run.
* **The HP the 2D screen shows** is the first HP change still queued (the
  rules resolve the whole turn at once): a POKeMON knocked out this turn no
  longer vanished before the move that knocks it out had played.
* **XD as a 3D donor (stage B).** OPTIONS -> BATTLE UI on a GB / GBA / DS game
  now offers XD when its cache is imported and current. XD's own scene: its
  battle doc (`XdBattle.data`), its stages (the Pyrite-style arena
  `M2_earth_colo` for a trainer, a Poke Spot `esaba_*` for a wild battle), its
  POKeMON models, its sequences, particles and battle camera (`Xd17Battle.attach`
  on the presenter), its windows (`XdBattleHud`: HP boxes with the faces, ball
  rows, the turn box, the line bubble, the command / move windows with type
  icons). Trainers: Michael (`pkx_rinto_0101`) or the Advance-style girl for the
  player, XD's model for the foe's class (`S3.XD_MODELS`, RECONSTRUCTED like the
  Colosseum table). The command window's 4th entry is the host's (RUN).
* **The Emerald narrow-font sliver** ("HYPNOSIS T", "SHADOW RUSH'"): the
  narrow face's atlas cells are composed 12 wide, and code 205 ('S') carried
  another glyph's pixels in columns 8-11, drawn because a glyph was blitted as
  its whole cell. The cartridge copies only the width table's columns
  (CopyGlyphToWindow), so `Font.load` now cuts a cell wider than 8 to
  `max(8, width)`: every screen that pushes the narrow face (the battle move
  windows, the summary, the bag ...) is fixed; 8-wide faces are unchanged.

## 3f. The GameCube donors paint the window (2026-12-31, battleui1)

* The Colosseum / XD picture used to be drawn at 640x480 on the UI surface: a
  4:3 box on a wide window, and torn to pieces as soon as a party list, bag or
  YES/NO (240x160) resized that surface. Now `BattleState:paintsWindow` /
  `paintWindow` paint ONE canvas of the window's shape before the states draw
  (`Game.windowSceneInStack`), the renderer lays it under the UI canvas with no
  zone shader (`Renderer.sceneBack`), and `uiSize` is the host's own surface.
* `BattleStyle3D.pictureSize`: the window's pixels, short side at most 1080
  (phones 720). Narrower than 4:3 keeps the 4:3 width and shows more above and
  below (`tallView`). HP boxes of Colosseum go to the edges (GfxHud10).
* Doubles: one place per battler (`p.onField[side * 10 + i]`).
* `BattleStyle.covered`: under a whole host screen every donor lets its surface
  go (`holdsUISurface`, `heldPanelRows`, `isWideBattleLayout`), or the host's
  240x160 list is cut by a 144-row or a DS-strip surface.
* HUD tiles, party balls and the substitute doll are kept per game
  (`HudTiles.captureState / restoreState`; sheets by resolved path in
  `BattleState:drawBallRow / drawSubstituteDoll`): one shared set showed the
  host's pictures in a Game Boy donor's HUD.
* DRAMATIC_SHAPE: `forceOG` leaves WIDE alone while BATTLE UI names another
  game (and does not stage that battle); `BattleScene.letterbox` follows
  BATTLE SIZE = FILL; FireRed's opening window (`frlgIntro`) is not drawn over
  a fight staged on the map (`worldStaged`) and spans a wide surface.
* Test: `tests/battleui1_test.lua`.

## 4. Not yet (leftovers)

* Stage C: a COLOSSEUM+ wild throw was not seen to reach the donor's ball in
  the kit (r3b_plus_pt: the bag's USE went through, no throw line / steps
  followed); a fallback starts the donor's ball from the host's throw line +
  hit when no Snag1 steps exist, untested there.
* Stage C: trainer pictures are not shown inside the GameCube games; the
  donor's send-out ball (the battle's start / a switch) is not played (only
  the throws at a foe are).
* Stage B / XD: the camera clip and eye-in-model checks are Colosseum's
  (BattleStyle3D's camera); XD's camera runs as XD's own without them. A
  host's catch is not played as XD's ball sequence (the Colosseum steps need
  Colosseum's ball rows).
* Host pushed screens (party list, bag, level-up box, nickname, evolution)
  stay the host's.
* Trainer pictures (both the foe and the player's back pic) stay the host's.
* Sounds/cries/music stay the host's.
* Red/Blue as donors: Red's cache has an empty prefix (it is the save-dir
  root) and is shadowed by the mounted host tree, so it is never offered.
