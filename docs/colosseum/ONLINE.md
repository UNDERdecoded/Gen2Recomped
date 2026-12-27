# Pokemon Colosseum online

The online / MMO features every other game in the launcher has, built into
the Colosseum runtime and driven from the launcher's **Online Hub** (never
from `mods/gen2recomped-online`). Plan and structure only: no disc data, no
extracted text in this file or in the code it names.

## Goal (the user's request)

* other players walking in the same Orre room as 3D characters (the disc's
  own models), with name tags
* chat (typed line) and quick chat (pad / touch), talking to a player you face
* HOST WITH FRIENDS / JOIN FRIEND / share code + QR from the launcher hub
* a LINK entry in the game's own menu (the P\*DA)
* MY LOOK: pick a character model from the disc's trainers / NPCs + colours
* link battles (single / double) and trades between two Colosseum players
* later: cross-play with Gen 3 (Ruby / Sapphire / Emerald / FireRed /
  LeafGreen) where MonCodec allows

## How Colosseum plugs into the online layer

Colosseum does not run on `Game.lua`: no state stack, no Runtime hook buses,
no `Game:load`. The seams the cartridge games use (LauncherHub.installGame,
OnlineWorld's `input.step` / `render.hud` hooks, HotActions, OnlineGate's
`screen.pushed`, `OverworldState.remotePlayerSeam`) do not exist there.
Instead:

| seam | where | what |
| --- | --- | --- |
| runtime host object | `ColosseumRuntime.boot` (one hook line) -> `ColoOnline.install(host)` | wraps that instance's update / draw / key / text / pad / axis / touch / quit |
| the 3D pass | `field.props.draw` wrapped per field instance | ghosts drawn inside `Field:draw3d`'s canvas with the camera's matrices |
| the P\*DA entries | `FieldPdaScreen.rows` wrapped at run time | an "Online Link" entry before Cancel (slot spacing kept) |
| the P\*DA's A press | `field.bag.keypressed` wrapped per instance | A on the entry opens LINK |
| entry text | the field's `GameWindows` instance `label` wrapped | two non-disc ids for the label + description |

No file in `src/colosseum/field` is edited. Shared files carry one line each,
marked `-- online`:

* `src/colosseum/ColosseumRuntime.lua` (install)
* `src/online/LauncherHub.lua` (`installedGames` lists Colosseum when its
  cache is imported, so HUB SETTINGS can give the hub world to it)
* `src/online/hub/WorldEmbed.lua` (a Colosseum hub world runs on the
  stand-in data, not GameData's `pokemon.lua`)
* `src/ui/online/LauncherHubScreen.lua` (`readyGames` offers Colosseum)

## Modules (round 1; round 2 below)

`src/colosseum/online/`

* `ColoOnline` - install, per-frame pump, pending launcher action, input
  routing, the P\*DA entry, HUD (name tags, chat bubbles, chat log, the
  ONLINE / CHAT / LINK pills = touch targets), MY LOOK preview
* `ColoWorld` - the world session (WorldHost / WorldClient of WS8) without
  the 2D stack: host, join, tick, leave, invite code, notices
* `ColoPresence` - ghosts: a FieldActor per member in Wes's room, glide /
  teleport, idle / walk / run clips, floor from the local collision, draw in
  the 3D pass, projection for tags, the ghost Wes faces
* `ColoPos` - position packing into the unchanged `w_pos` fields
* `ColoLook` - MY LOOK choices (character-table rows in the field archives,
  person-sized), store, wire, tint
* `ColoCompat` - the "colosseum" link family (registered at run time into
  CompatRules), the world hello, the shared map set
* `ColoOptions` - `online/colosseum.json` in the save folder: the same
  `options.online` keys every game has + the look
* `ColoHubWorld` - the hub hooks (data stand-in, installed games, pickers)

`src/ui/online/colosseum/`

* `ColoUi` - drawing in the game's 640 x 480 space with the disc's window
  piece, pointing hand and font 1 (FieldSkin / GameUi), plain fallbacks
* `ColoScreens` - LINK, code entry, players, chat line, quick chat, ask
  (a player you face), MY LOOK, info, ONLINE SETTINGS (the shared
  `OnlineSettings` screen drawn into a canvas)

## Wire format decisions

* **Positions** ride the existing `w_pos` keys (hosts and the official hub
  drop unknown keys): `m` = room name (interest filter unchanged), `x`/`y`
  = round(x)/round(z) in field units, `f` = nearest four-way facing (for
  any viewer that only knows four), `d` = facing in 64 steps, `mv` = walk /
  run. Height is not sent: the receiver stands the ghost on its own copy of
  the room's collision (nearest floor to its last height). Known limit: a
  room with two floors at one x/z may pick the wrong one on arrival.
* **Look** = the shared `av` (`Avatar.clean` keeps it): `g = "colosseum"`,
  `s = "c<row>"`, `t = {h,k,m}`. Non-Colosseum viewers ignore `s`.
* **Family**: `colosseum` pairs only with itself (CompatRules LINKS
  registered at run time). A Colosseum world refuses cartridge players and
  cartridge worlds refuse Colosseum players (family / map set).
* **Map set**: digest of a fixed one-entry set, identical on every
  Colosseum copy and on a hub hosting a Colosseum world.

## Launcher flows (round 1, all tested on loopback)

* HOST WITH FRIENDS > KEEP A HUB RUNNING with HUB SETTINGS world = Pokemon
  Colosseum: the hub thread hosts an always-on Colosseum world; the host
  plays Colosseum and picks LINK > JOIN HUB WORLD; friends paste the hub
  code in JOIN FRIEND > JOIN THEIR WORLD > Pokemon Colosseum (pending
  `world` action runs on the field).
* HOST WITH FRIENDS > JUST PLAY NOW > Pokemon Colosseum: pending `host`:
  Colosseum hosts a world and LINK shows the code (+ copy); a friend pastes
  it in JOIN FRIEND (a world code) > Pokemon Colosseum.
* A trade / battle game code given to Colosseum: a message (worlds only for
  now).

## Round 2 (done): per-part looks, trades, link battles

### MY LOOK per-part colours (`ColoLookParts`)

Parts: SKIN, HAIR, TOP, BOTTOM, SHOES, ACCESSORIES, found on the model
itself at run time (nothing stored):

1. the model posed at rest by its own skeleton (CmdlFormat joints +
   palette, `Skeleton.pose(nil, 0)`) gives every vertex a height 0..1
2. each material's triangles are rasterised into its texture's UV space
   (grid <= 128 x 128): every used texel gets the mean height of the surface
   it lands on
3. the textures are read back from the GPU (drawn into a canvas once) and
   every texel classified: SKIN = skin-like and close to the face's own skin
   (head band); HAIR = head band outside a face texture (+ long hair matching
   the head's hair colour); TOP / BOTTOM / SHOES by height (0.46 / 0.075);
   ACCESSORIES = reflective (sphere / env-mapped) materials and small
   materials below the head; small head materials (eyes) and the non-skin
   texels of a face texture are never touched
4. paint: the part's hue, its saturation scaled by the texel's place in the
   part, lightness carried to the chosen value (so black hair can go blonde);
   new images per look, cached per room (24 looks, LRU)

The ghost draws a PROXY of the shared CmdlMesh (`setmetatable({ parts =
painted }, { __index = mesh })`): `CmdlMesh:draw` reads `self.parts`, so no
shader or field file changes. A model with fewer than two parts found falls
back to the round-1 whole-model tint in the TOP colour. On the r18 cache
all 96 walkers dress (the probe: `scratch_claude/colosseum/online2/probe`,
~17 ms per model the first time). Rows whose idle / walk / run are one clip
(battle / cutscene models standing in their bind pose) are no longer offered.

Model names: the disc names its people by file only; MY LOOK shows the file
name tidied (`hunter_f_b2` -> `HUNTER (F) 2`). The trainer CLASS names are in
the common text (ids ~4729..4799) but the class -> text table is not
imported (it needs an import change = a cache bump; left for a round that
owns the importer).

Wire (compatible): `av.c = { s, h, o, a }` (AvatarParts' SKIN / HAIR / OUTFIT
/ ACCENT, which `Avatar.clean` keeps), BOTTOM and SHOES after the row in
`av.s`: `c<row>:b<h>_<s>_<b>:f<h>_<s>_<b>` (negative as `n55`), within
Avatar's key rule (`[%w_:-]`, 64 chars). A look without bottom / shoes is the
bare `c<row>`. Round-1 builds (never shipped) read only a bare key and show
Wes for an extended one.

### Trades and link battles (`ColoMonCodec`, `ColoLink`, `ColoLinkScreens`)

* `ColoMonCodec` (wire `colo1`): the port's own party member (species,
  level, EXP, personality, nature, ability, gender, name / nickname, met
  level, OT, moves, HP, stats, status, item, friendship, IVs / EVs, ribbons,
  and the Colosseum part: shadow id, heart counter, Hyper Mode, purified,
  stored EXP, caught). Allowlist + ranges both ways; `validate` adds species
  / moves against the cache when there is one.
* `ColoLink` over the world's invite channel (WS8 `w_invite` -> `w_session`,
  inviter = host side): `c_hello`, `c_party`, then TRADE `c_offer` /
  `c_ok` / `c_done` (both sides swap the member and save the field state) or
  BATTLE `c_rules` (host: format + seed) / `c_act` / `c_hash` / `c_forfeit`.
* Battles: `battle/BattleRules` (`R.new` / `R.turn`) on both machines with
  the same seed and the CANONICAL orientation (the host's side is side 1
  everywhere, its actions first; WS5's trick), a state hash per turn,
  mismatch = "The link was lost". DOUBLE by default (Colosseum's own style),
  SINGLE from the BATTLE menu. Link battles never write back to the party.
  Drawn by a 2D window screen (HP boxes, the disc's battle lines through
  BattleText, FIGHT / target / GIVE UP), not the 3D BattleApp scene yet.
* Rules: a SHADOW POKeMON can't be traded (the disc's TRADE CENTER line, id
  15254, for its GBA trades: applied here by us; the start.dol check was not
  located); "at least two POKeMON with you to make a trade" (the disc's line
  17641, shown from the cache); SHADOW POKeMON stay out of link battles
  (RECONSTRUCTED: no battle-mode rule found on the disc this round).
* Host checks: `ColoLink.installHostCheck` wraps `WorldHost.inspect` at run
  time (game host: `ColoWorld.hostWorld`; hub thread: `ColoHubWorld.data`):
  every `c_party` packet `ColoMonCodec.validate`d, no SHADOW POKeMON, offers
  inside the party, at most two actions a turn. Cartridge messages go to the
  old check unchanged.
* The trade scene is RECONSTRUCTED (two POKe BALLs cross): the disc's trade
  sequence was not searched.
* Launcher: trades and battles run inside a world joined from the launcher
  (HOST WITH FRIENDS / JOIN FRIEND); a direct trade / battle CODE given to
  Colosseum still says "worlds only".

## Round 3 (done): the 3D link battle, direct codes, the escrow trade, floors

### The link battle in the game's own 3D scene (`ColoLinkBattle`)

A subclass of `battle/BattleApp` (method lookup falls through, so every
story round's wrapper on BattleApp applies: Battle19's HP boxes / command
and move windows, Battle20, Cam36Battle / Cam37Battle's battle camera and
ball send-out sequences, Ps35Battle's particles, Intro38's order). It runs
over the field exactly as a story battle does (`FieldBattle18.hookField`,
`f.battle = lb`), so the stage (`_colo` / `_bf` archives), the trainers' and
POKeMON's disc models and motions, the camera and the fight lines are the
game's own.

* The battle object is ColoLink's (`link.b`, BattleRules, same seed, the
  canonical orientation). The guest's machine sees a MIRROR VIEW
  (`{ sides = { b.sides[2], b.sides[1] } }` over b) and mirrored events
  (switch sides, the "Go!" / "<trainer> sent out" lines, the end result).
* `runTurn` turns the command windows' choices into ColoLink actions
  (canonical `tside` / `tslot`) -> `link:choose`; the resolved turn's events
  come back when both machines agree (per-turn hash unchanged) and play
  through the scene. "Waiting for <name>..." while the other player picks.
* No EXP, no prize money (`_paid25`), no snag, nothing written back; the KO
  switch is the rules' pick on both machines (`autoKo`); ITEMS / PKMN are
  refused in a link battle, the 4th entry (CALL) asks to give up (a second A
  gives up: `c_forfeit`).
* The stage: the host's pick rides in `c_rules.stage` (a battle-field row);
  default = the lowest field row whose stage archive is a `_colo` one
  (RECONSTRUCTED choice). Each player's trainer model rides in `c_hello.tm`:
  the MY LOOK person's field file `<base>_<b|c><n>` -> the disc's trainer
  model `pkx_<base>_a<n>` (else the player's own); the receiver takes it only
  when its own disc has that model.
* The 2D window of round 2 stays as the fallback (no battle data / the scene
  failed): `ColoOnline:battle3d` hands over on the link's `battle` event.
* World notices are held while a battle is on screen; the battle says how
  its link ended (a give-up, a desync, a lost link) and the result window
  follows.

### Direct trade / battle codes, no world (`ColoDirect`)

* HOST: `Connector.host` (one guest, never the relay) -> an InviteCode
  SESSION code (kind 0) -> when the guest is in, ColoLink as the inviter with
  the host's mode / format. JOIN: `Connector.join`; the host's first message
  (`c_hello`) gives the mode, so the guest never picks; anything else first
  (a cartridge game's hello) ends it ("That code is from another game.").
  Messages read before the mode was known are replayed (`D.replay`).
* The launcher: HOST WITH FRIENDS > JUST PLAY NOW > Pokemon Colosseum now
  opens the game's HOST window: A WORLD / TRADE / DOUBLE BATTLE / SINGLE
  BATTLE (the last three show a code + copy, CANCEL); JOIN FRIEND with that
  code -> Pokemon Colosseum (pending `join`) links straight in. A world code
  still joins the world. In game: LINK > TRADE / BATTLE (a code) and ENTER A
  CODE (a world code or a friend's trade / battle code).
* Not while in a world (both want the port); the LINK lobby room (Pyrite
  Colosseum's counter) is not done: the link starts where the players stand.

### The escrow trade (`ColoEscrow`, ColoLink v2)

Two-step commit, the inviter as coordinator, a journal in the save folder
(`online/colosseum_trades.json`) written before each step:
both OK -> host ESCROW (its POKeMON leaves the party into the journal, saved)
-> `c_commit` -> guest COMMITTED + swap + save -> `c_done` -> host takes the
guest's POKeMON + closes its entry -> `c_fin` -> guest closes. A lost link
leaves the host's POKeMON in escrow (in neither party) or the guest
COMMITTED; the next link between the same two players (any mode, world or
direct: `c_hello.pid` = each player's random id) sends `c_resume` and settles
(finish / abort / drop). Every settle step is idempotent against the party
(`repair`), and `repairAll` runs when a field loads (a crash between the
journal write and the save). A guest that turns the commit down says `nc`
(not committed) and the host's POKeMON comes back at once. Round-2 builds
(v1) are refused ("update it to link").

### Stacked floors and event rooms (`ColoPos`, `ColoPresence`)

* `d` = 1 + 2 * (facing in 32 steps) + UPPER, UPPER = the sender stands on a
  floor that has another floor under it at x, z. The receiver lists the
  floors under x, z in its own collision (`Pos.floors`, floors closer than
  10 units are one) and stands the ghost on the lowest, or (UPPER) the upper
  floor nearest its last height (the topmost on arrival). The interest filter
  is unchanged (same `m`), so no host / hub / official-server change.
* Event rooms (Event34's train rides, drawn over the walkable room): the
  player's room is `ev:<archive>`, ghosts of players in the same ride are
  drawn in the event scene's pass (its `draw` wrapped per instance) at the
  local player's height (the scene has no collision). Not seen in a harness
  yet (needs a train ride).

### From the disc vs reconstructed (round 3)

* Disc: the 3D scene end to end (stage, models, motions, camera, particles,
  windows, lines), the trainer models offered for players (the disc's
  `pkx_*` trainer models matched by name).
* RECONSTRUCTED / not found: the shadow trade ban (the disc's line 15254 is
  in a room script for its GBA trades; no start.dol code references it as an
  immediate) and the shadow battle ban (no battle-mode rule text in the
  imported text: the Battle Mode menus' text files are not in the cache);
  the trade scene (two POKe BALLs); the stage pick; the give-up confirm.
* Not done: trainer CLASS names for MY LOOK (needs the class -> text table in
  the importer = a cache bump; left to the round that owns the importer).

## Round 4 (done): class names, the Pyrite lobby, the disc's trade scene, rules

### The import piece (`ColoImport4`, cacheVersion 40)

One "-- online" line in `FieldImport.finish`; init.lua's cacheVersion 39 -> 40
(the story agent's 39 + this). Into the player's cache, from the disc:

* the TRAINER CLASS table (common_rel slot r13 - 0x7904, 0x0C rows, +0x04 =
  the class name's common-text id; 37 classes) as `classList` pairs
* `colosseumbattle_menu.fsys` `system_tool` and `pokemonchange_menu.fsys`
  `p_exchange` (.msg) as `colosseum_text/system_tool.lua` / `p_exchange.lua`:
  the Battle Mode's colosseum names, SINGLE / DOUBLE BATTLE, Max. Lv 50 /
  100, "SHADOW POKeMON cannot be entered!", the level-rule line; the trade
  menu's TRADE / CANCEL, "A SHADOW POKeMON can't be traded.", its lines
* the trade SCENE `poke_exchange_dat` (scene DAT, 12 joints, one 240-frame
  clip) imported as a skinned model (as a type-0x02 room it decodes empty)
* the species rows' NATIONAL dex column (+0xF6, checked by the row's own
  index at +0x16; 386 rows) for Gen 3 cross-play

### MY LOOK names (`ColoClassNames`)

Field person `<base>_b<n>` -> trainer model `pkx_<base>_a<n>` (the link
battle's match) -> the trainers using it (battle18) -> their class (box25,
majority vote) -> the class name. 96 walkers: HUNTER, COOLTRAINER, RICH BOY,
CIPHER PEON, ...; repeats numbered ("HUNTER 2"); people with no trainer
model keep the tidied file name (KEN, OBASAN, COOK, ...).

### The link lobby: Pyrite Colosseum's counter (`ColoLobby`, `ColoLobbyScreens`)

* In a world, A on the receptionist of `M2_enter_1F` opens the counter (out
  of a world she runs the story as always). She is found from the room
  script: the NPC whose talk function shows the welcome line (ScriptCode
  calls, native 54), not by position.
* Her welcome line (room text), then TRADE / SINGLE BATTLE / DOUBLE BATTLE /
  CANCEL in the disc's words (the style descriptions under them), a player in
  the room, and for a battle the host's COLOSSEUM ("Which COLOSSEUM do you
  want to battle in?") and rule ("Choose the rules.": Max. Lv 50 / Max. Lv
  100). The invite carries them; `c_rules` gains `lv`.
* Stages: one per `_colo` battle-field archive, named by the Battle Mode's
  colosseum names by area prefix (M1 Phenac, M2 Pyrite, M4 The Under, D4
  Tower, T1 Orre; D2 = "MT. BATTLE", our words) - the mapping is
  RECONSTRUCTED (the Battle Mode's colosseum -> field table not located).
* Level rule: members over it stay out on both machines (`ColoLink.underRule`,
  same verdict both sides); none left = the disc's level-rule line.
  RECONSTRUCTED: the disc refuses the whole entry at registration.
* Shadow rules: the refusal lines are now the disc's (opts.lines); where
  start.dol checks them is still not located.

### The disc's trade sequence (`ColoTradeScene`)

After the escrow commit both machines play the trade menu's scene: the
tube model's 240-frame clip, filmed by `cam_poke_exchange_dat`, with the
lines "Start trading! ...", "Bye-bye, ...!", "... was traded to ..." (name
codes  2 / 3 / + / M filled). RECONSTRUCTED: 60 Hz rate, the POKeMON as
their summary pictures (mine sinks, theirs rises), the particle bank
`poke_exchange_gpt` not drawn. Older caches keep the round-2 stand-in.

### The first-frame hitch (`ColoLinkBattle:warm`)

The r4 harness saw 290-414 ms on the first intro frame and 70-125 ms on the
first send-out (every model's first draw: textures, first pose), not on a
command frame (1.4-2 ms there). One hidden draw of the whole scene when the
battle opens: now one ~50 ms frame at the start, none later.

### Event rooms (train ride) seen

Ghosts in an event room ride with Wes: the ride's own matrix, one seat
aside each (RECONSTRUCTED: positions in the walkable room mean nothing
there). Seen in the harness (two players on the subway train). Name tags
there use the event camera; not seen on screen yet.

### Gen 3 cross-play prototype (`ColoGen3`, OFF)

colo1 <-> MonCodec gen-3 packets: species index <-> national dex (the disc's
column), moves by number, nature / ability slot from the personality, IVs /
EVs reordered (Colosseum HP/Atk/Def/SpA/SpD/Spe), the item by NAME or
dropped, shadow / egg / unknown species refused; `resolveSpecies` gives the
receiving port its own species id + full PP; MonCodec.unpack accepts it
(unit test, invented data). `ENABLED = false`; `compat()` is the entry it
would register (colosseum -> rse / frlg "family").

## Round 5 (done): Gen 3 cross-play live, the lobby trip, the counter camera, rules

### Gen 3 cross-play (`ColoGen3`, `ColoGen3Link`; GEN 3 LINKS setting, default OFF)

* Colosseum speaks the CARTRIDGE link protocol: the Handshake hello
  (game / family `colosseum`, gen 3, nationalDex), Protocol.TradeSession's
  `party` / `pick` / `confirm` / `bye`. The cartridge side runs its own
  LinkState + TradeSession unchanged.
* `colo1` gains `tid` / `sid` (the OT's trainer id / secret id: the member's
  own, else the player's P*DA card id + a secret id made once and kept in
  `online/colosseum.json`) and `bl` (the ball item id).
* Colosseum -> cartridge: `toGen3` writes a packet in NUMBERS (dex, move
  numbers, item / ball names + numbers, nature number) marked `coloWire`;
  the receiver's `MonCodec.unpack` resolves it into its own keys
  (`ColoGen3.resolve`: species by dex, moves by number with full PP, item /
  ball by name, nature by number, EXP put inside the port's band).
* Cartridge -> Colosseum: `fromGen3` (species by national number from the
  disc's column, nature by the disc's own nature names, ability from the
  species row by slot, item / ball by the disc's item names, stats by the
  Gen 3 rules from the disc's base stats).
* CompatRules: `colosseum` <-> `rse` / `frlg` = "family" (trade), gates: no
  EGG / dex > 386 to Colosseum; FR/LG without the NATIONAL DEX takes Kanto
  only (its own rule). Battles with a Gen 3 game are NOT offered (the
  cartridge's family battles are host-authoritative snapshots of its own
  engine).
* Direct codes: a Colosseum guest with GEN 3 LINKS on says its hello at once
  (a cartridge host decides on the first message); a Colosseum TRADE host
  listens 1.5 s for a cartridge guest's hello. Worlds stay Colosseum-only.
* RECONSTRUCTED: a port-made member (starters, snagged) has no personality /
  IVs / EVs: IVs 15 / EVs 0 (the port's stat rule), a personality made from
  the member (stable, neutral nature); the secret id.

### The lobby trip (`ColoLobbyTrip`), the counter camera (`ColoLobbyCam`)

* LINK > GO TO THE LOBBY: the field's own warp to M2_enter_1F; while there
  the field saves with the PRE-TRIP story flags and room (a trade made there
  is kept); LINK > LEAVE THE LOBBY or any door out: flags put back before
  the home room's setup, Wes on his old spot. RECONSTRUCTED (the game has no
  such trip).
* While the counter windows are up: a two-shot camera, the clearest of 16
  bearings around Wes and the receptionist (the room's own render triangles
  decide), preferring square-on. RECONSTRUCTED (no event camera for the
  counter on the disc's room).
* Stage names: Mt. Battle's and The Under's lower colosseum by the disc's own
  place names (common text location list); never a raw archive name.
* Level rule: an entry with a POKeMON over it is REFUSED (the disc's line),
  at the counter for the inviter's own party and on both machines for the
  link; nobody is dropped.
* Name tags on rides (the train): drawn with the event camera.
* The trade scene's lines: the receiver names were swapped in round 4.

## Round 6 (done): Gen 3 battles, the game's own POKeMON values, the counter shot, options

### Gen 3 BATTLES (`ColoGen3Battle`)

A Gen 3 cartridge port HOSTS (its LinkBattleModern host mode: its engine is
the authority and streams its state after every turn); Colosseum joins and
shows the battle in its own 3D scene (ColoLinkBattle, unchanged):

* wire: the cartridge's own messages. Colosseum's hello (features trade +
  battle) -> the host's hello with mode "battle" -> verdict `family` ->
  LinkBattle.modeFor = "host" on the cartridge. Parties: ours at once
  (gen-3 packets), the host's after its rules picker ({ mons, seed, rules }).
  Each turn: `action` (kind move / struggle / locked / switch / run; a double:
  kind "double", acts keyed by the sender's own positions, targets in its
  numbering), the host's `state` (the canonical snapshot: parties' HP /
  status / PP, who stands where, stages).
* Colosseum simulates the turn with its own BattleRules (the KO switch held
  back) so the scene has moves to play, then ADOPTS the host's state: HP /
  status / PP / stages / actives, differences played as correction events (HP
  bars, a faint, a send-out). The result is the host's.
* replacement rounds: Colosseum answers every round up front with an empty
  pick ({} = the first healthy, the cartridge's own time-out rule), so the
  host never waits on it; its next state says who came out.
* the end: LinkBattleModern's ONE "-- online" line sends a Colosseum guest
  (only: `peerHello.family == "colosseum"`) a `final` { result, snap } when
  the battle ends without a turn state (a KO that decides it, a forfeit).
* rules both ways: SHADOW POKeMON stay out (the disc's line), a move past 354,
  a held item without a Gen 3 name, an EGG, a species without a national
  number never enter; the host's BattleRules (format, level, team size,
  clauses, heal) apply to both teams on both machines.
* the other player's battle model: the disc's own GBA trainers
  (`pkx_agb_m_a1` / `pkx_agb_f_a1`) by the hello's look gender.
* GIVE UP = the cartridge's time-out `forfeit` (the host wins at once).
* NOT possible: Colosseum HOSTING a Gen 3 battle (the cartridge guest needs
  its own engine's snapshots); a Colosseum BATTLE code given to a cartridge
  is refused with "ask your friend for their BATTLE code".
* Played (2 LOVE processes, loopback): Emerald hosts, Colosseum joins from
  the code -> single and double battles in the 3D scene to the end.
  Headless round trips (real Emerald / FireRed engines + the real cache):
  every POKeMON's HP agrees at the end, both results agree.

### Species past #251 (a round-5 bug, fixed in `ColoGen3`)

The disc's "national" column (ColoImport4, species row +0xF6) is the national
number only up to #251: after it, it runs in the GBA games' INTERNAL order
(TREECKO .. CHIMECHO = 252 .. 386 by row). Round 5's trades were right only
for TREECKO .. SHIFTRY (where the two orders agree): e.g. a TAILLOW (276)
arrived as NINCADA. Now: Colosseum -> cartridge carries the species row's own
index (`gen3Index` = the GBA internal number, which the cartridge's data has
as `index`) and name; cartridge -> Colosseum finds species past #251 by the
disc's own NAME. No national table was found on the disc (start.dol and
common_rel searched for both orders).

### The game's own POKeMON values (`ColoMake`)

start.dol's constructor (0x801240C4) and re-roll (0x80124410), read from the
code: personality = rand << 16 | rand; IVs from two draws (HP / Atk / Def,
then Spe / SpA / SpD in 5-bit fields); rand & 1 = the second ability; EVs 0;
nature = personality % 25; the re-roll holds a gender / nature / not-shiny
(shiny = hi ^ lo ^ TID ^ SID < 8); rand = the GameCube LCG (0x801ADCD8).
Callers: the starters (male, not shiny against the player's id word), the
battle's POKeMON (the deck's gender / nature), the Ho-Oh gift (its own OT id).
Every port-made member (party, at field load and before any link) gets them
ONCE from a seed made from the member + the player's ids (deterministic: the
same save migrates the same way everywhere; identical members numbered).
RECONSTRUCTED: the seed (the real RNG state is not known), the gender ask (the
species' gender ratio, row +0x13, is not in the cache), a snag's id word, the
secret id. The port's own stat numbers are left alone (IV 15).

### The counter camera, the options

* `ColoLobbyCam`: the pair framed in the screen's LEFT part (middle at NDC x
  -0.62, at most 0.62 wide) so the counter's lists (right) and line box
  (bottom) cover neither; the bearing ~55 degrees off the pair's axis (both
  faces, narrower spread), the distance chosen to fit (62..120 units).
* `ColoOnlineOptions` (LINK > COLOSSEUM OPTIONS): GEN 3 LINKS, NAME TAGS
  (ALL / OFF), MY NAME (SHOWN / HIDDEN = "TRAINER" in worlds), LOBBY TRIP -
  each row explained under the list; GEN 3 LINKS ON explains itself once.
* Trade-scene particles: `poke_exchange_gpt` is still not in the cache
  (cacheVersion 40; the story agent's bump has not come) - not drawn.

## Round 7 (done): any pad / keyboard alone, picks and locks, gender, particles, emotes

### Every online feature with any pad, or the keyboard alone (`ColoInput7`, `ColoPadInput`, `ColoPadKeys`, `HubKeys7`)

One vocabulary reaches the online windows: up / down / left / right / a / b /
start / select / x / y / l / r. A pad SDL does not know (generic /
DirectInput) arrives as gamepad events through the story round's
`PadInput41` (ColosseumRuntime's host; not translated a second time here).

| feature | pad (Xbox-style) | generic (raw) pad | keyboard | touch / mouse |
| --- | --- | --- | --- | --- |
| LINK menu | RT, right-stick click, START > P*DA > Online Link | START > P*DA > Online Link (hat + button 1) | L | LINK pill |
| quick chat | LT, left-stick click, LINK > QUICK CHAT | LINK > QUICK CHAT | Y, LINK > QUICK CHAT | CHAT pill |
| typed chat | TYPE A LINE / CHAT + the pad keyboard (A types, X / B delete, Y space, LB / RB page, START says it) | the same keyboard (hat + buttons) | T, then type | the pad keyboard's keys are tappable |
| code entry | the pad keyboard (A-Z 0-9 -, PASTE) | same | type, Ctrl+V | tap the keys |
| lists (LINK, lobby, counter, trade, battle windows, options) | d-pad or left stick (repeats), A / B, LB / RB page | hat, buttons 1 / 2, 5 / 6 page | arrows / WASD, Enter / Space / Z, Esc / Backspace / X, Q / E / PageUp / PageDown page | tap rows |
| MY LOOK | LB / RB change the model on any row, left / right a part | same | Q / E, arrows | tap |
| talking to a player | face them + A | face them + button 1 | face them + Enter | click / tap the player or the name tag (the same window: `CO:talkTo`) |
| the 3D link battle, the Gen 3 pick page | BattleApp's own d-pad / A / B (+ the stick through PadInput41) | same | arrows / Enter / Esc | tap = A |
| launcher hub (HOST WITH FRIENDS / JOIN FRIEND / share code) | the launcher's pad pointer + A; a PAD KEYBOARD under a code field while typing | same | arrows / Tab focus ring, Enter presses, Esc back | as before |

The status pills name their pad / keyboard way ("LT CHAT", "RT LINK" / "Y
CHAT", "L LINK") once the last input was a pad / the keyboard.
Played (3 LOVE processes, loopback, touch disabled): HOST keyboard only, ANNA
an Xbox-style pad (events), BEN keyboard only in the launcher and a generic
pad in the game (raw button / hat events).

### Gen 3 battles: the player's pick, the host's locks (`ColoGen3Battle`, `ColoLinkBattle`)

* Replacement rounds are no longer answered up front: a round that needs our
  slots opens Battle19's party page in the 3D scene (`pick7`), the pick goes
  as `replace { round, picks }` in our numbering; the cartridge's own time-out
  (30 s) gives the first healthy. The host's round count is followed: a round
  after its state (doubles always; singles too - played: the host sends the
  state BEFORE the faint's round), a round that ran before the state (its
  faint + send-out in the state), the host's own `replace` numbers as a floor,
  a simulation faint the host did not have dropped; a round the simulation
  missed is answered with the time-out pick after 30 s without a state.
* Locks from the host's state (`battlers[i].vars`: chargeReady, thrashTurns,
  mustRecharge, bideTurns, lastMove): our locked POKeMON skip the command
  window and go as `kind = "locked"`; the host's locked turns use its
  lastMove (matched by name to the slot), recharge = no action; a two-turn
  move's first turn (Gen 3 effects 39 / 75 / 145 / 151 / 155) does not hit in
  the simulation (one correction fewer every charge).
* Headless with the real Emerald / FireRed engines (`online7/lua/gen3_battle7.lua`):
  round counts equal the cartridge's, every pick came out on the cartridge,
  HP agree, locks seen; Emerald 113/113 (3 seeds, picks), 105/105 (locks),
  64/64 (time-outs), FireRed 111/111 (locks + picks).

### Cache 41 (the story's Round41Import): gender, trade particles

* `ColoMake`: the re-roll holds a gender from the species' gender ratio
  (pid & 0xFF < ratio = female; starters male; a member's known gender kept);
  the member's `gender` is then the personality's (0 / 1, Battle19's numbers).
  Members made before keep theirs.
* `ColoTradeScene`: `poke_exchange_gpt` runs on Ps35 inside the trade scene.
  RECONSTRUCTED: every root generator at the start and at the half, at the
  scene's origin, particles nearer the camera than 8 units left out (they
  washed the screen white), no depth test.

### MY LOOK on Wes, emotes, Battle Mode's stages

* `ColoSelfLook` (COLOSSEUM OPTIONS > WES WEARS, default HIS OWN): the
  player actor's draw wrapped per room: the look's disc model, dressed, same
  place / facing / role.
* `ColoEmote7`: the "!" emote shows the disc's own surprise balloon
  (`bikkuri00`, field_common) over the player (and over Wes for his own); the
  other emotes keep the text bubble (no balloon on the disc). RECONSTRUCTED:
  turned to the camera, 2 units over the head, 1.6 s.
* Battle Mode's stages: the battle-field table's own row names mark Battle
  Mode's copies (the "tool" prefix): six rows, one per colosseum; the lobby
  offers those (`ColoLobby.isToolRow`). The English name per archive stays
  reconstructed. start.dol's Colosseum CHALLENGE list (0x80268070, menu code
  0x8006FEE4, 0x54-byte rule records at 0x80268940) has names and rules, no
  field ids: the code that picks the field was not found.

### The official hub's Colosseum world (plan; nothing contacted)

* The hub server already runs Colosseum worlds on the stand-in data
  (`ColoHubWorld.data`, `WorldEmbed`'s one line): no disc data on the server.
* Steps for the VPS (the user's): add a `worlds` entry `{ game =
  "colosseum", family = "colosseum", port = <the next free world port>, name
  = "ORRE PLAZA", cap = 64 }` to the hub config, ship `src/colosseum/online`
  (ColoCompat / ColoHubWorld / ColoLink's host check only) with the hub's src
  tree, restart. No gamedata folder.
* Client side: `CO:hubWorldCode` already picks a `colosseum` world from the
  friend hub's pong; the official hub needs the same from `LH.worldFor` (the
  OFFICIAL SERVER entry) - a round 8 hook. Tests: loopback only (the
  launcherhub kit with `POKEPORT_NO_OFFICIAL_HUB=1`); never show its address
  (OfficialHub.mask).

## Round 8 (done): stick clicks on generic pads, the hub server's worlds, Gen 3 players in the hall, no dressing hitch

### Generic pads reach LINK / QUICK CHAT directly (`ColoInput8`)

PadInput41 (the story's raw-pad adapter) names a generic pad's buttons
through `GamepadMap.mapRawToGamepadButton` + 3 = x / 4 = y; raw 11 / 12 (the
stick clicks in the common DirectInput order) had no name, so a generic pad
reached the online windows only through START > P*DA. `ColoInput8` wraps
`PadInput41.rawName` once from outside (no edit to PadInput41): 11 =
leftstick (QUICK CHAT), 12 = rightstick (LINK), only where the story's map
has no name (its names always win), never on the Switch (its own raw
numbering). Played (3 LOVE processes, touch off): the generic-pad player
opened LINK with raw 12 and QUICK CHAT with raw 11 (`r8b_f2_raw_r3_link`,
`r8b_f2_raw_l3_quick`); the launcher hub's focus ring is on the code field
(`r8b_f2_kb_launcher_codefield`).

### The official hub's Colosseum world (client entry + a loopback server test)

* LINK > **OFFICIAL WORLD** (`ColoCross8.joinOfficial`, shown while
  `OfficialHub.enabled()`): `LH.probe(OfficialHub.invite())`, then the
  world `LH.worldFor(pong, "colosseum")` names; with GEN 3 LINKS on and no
  Colosseum world, the hub's Gen 3 world. Every message goes through
  `OfficialHub.mask`; no row shows an address. The launcher's own JOIN
  FRIEND > OFFICIAL SERVER > JOIN A WORLD > Pokemon Colosseum path needed
  nothing new (`LH.worldFor` matches the world's `game`).
* Tested against the real server code on loopback, never the official hub:
  `tools/online-hub --config online8/hub/hub_config.lua` (bind 127.0.0.1,
  `worlds = { { game = "colosseum", data = "", port, name = "ORRE PLAZA",
  cap = 64 }, { game = "emerald", data = <the user's cache>, ... } }`), the
  clients' `OfficialHub.invite/address` pointed at it. KAI joined through the
  LINK row, MIA through the launcher; both in ORRE PLAZA, each sees the
  other, MIA's typed line printed (`s8a_c1_official_two_chat`).
* **Config note for the VPS:** a `worlds` entry needs a `data` string, so
  Colosseum's is `data = ""` (ColoHubWorld's stand-in data is used; the hub
  reads nothing). Ship `src/colosseum/online` (ColoCompat, ColoHubWorld,
  ColoLink, ColoGen3, ColoCross8) with the hub's src tree.

### Cross-play worlds: Gen 3 and Colosseum players together (`ColoCross8`)

* **Admission** (`WorldHost.admission`'s one "-- online" line): a Colosseum
  hello in a Gen 3 (R/S/E, FR/LG) world or a Gen 3 hello in a Colosseum
  world skips the family / map-set test and gets every other check
  (protocol, the WS3 verdict - "refused" refuses -, modded in a public
  world, id, bans, cap). Opt-in: a Link Hub's worlds (`opts.serverCap`)
  unless `crossPlay = false` / `POKEPORT_HUB_CROSSPLAY=0`; a Colosseum
  player's own world while its host has GEN 3 LINKS on
  (`ColoWorld.hostWorld` sets `world.crossPlay`); a Gen 3 player's own world
  never.
* **The meeting room**: the cartridge ports' UNION ROOM screen publishes
  `"@union"` for everyone on it and lists those members (A = TRADE /
  BATTLE). Pyrite Colosseum's hall is that room: while a non-Colosseum
  member is in the world, a player in the hall publishes `"@union"` (x / z
  kept); the hall shows `"@union"` members - Colosseum players at their own
  spots, Gen 3 players as VISITORS in a row 34 units before the counter
  (RECONSTRUCTED spots; their model a person from MY LOOK's list by gender +
  name). `ColoLobby.partners` (the counter) still finds Colosseum players.
* **Talking / linking**: chat, quick chat, emotes are world-wide; PLAYERS
  tags "(GEN 3)", shows UNION ROOM, and A on a name opens the ask window.
  TRADE with a visitor: Colosseum hosts (ColoGen3Link). BATTLE: a cartridge
  hosts its battles, so the window asks the visitor to invite; their invite
  is accepted and ColoGen3Battle joins. The world session's cartridge
  handshake (`ColoCross8.takeSession` from ColoOnline's session event):
  guest = our hello first, host = their hello first, then `startGen3`.
* Played (hub server + Colosseum + a headless Emerald port running its own
  OnlineWorld / LinkRooms.Union / GhostInteract / LinkState): WES joined
  HOENN PLAZA through LINK > GEN 3 PLAZA, MAY saw WES in her Union Room
  list, chat both ways (`x8a_cg_hall_visitor_chat`), MAY's TRADE invite
  accepted, the cartridge trade done both sides (ESPEON <-> LEAFY); then
  MAY's BATTLE invite accepted and the battle played in Colosseum's 3D
  scene (ColoGen3Battle as the guest of her LinkBattleModern): 10 turns
  verified, Colosseum won, every HP equal on both ends (x8d, cache 43).
  One earlier run (x8c) lost the session after turn 8 (Colosseum "The link
  was lost", the cartridge a draw; the hub logged no session end) - not
  reproduced in x8d; watch it in round 9.

### No hitch when a player appears or a look changes (`ColoDress8`, `ColoOptions`)

* Measured (online8 p8 kit): the 0.8 - 3.6 s freezes after MY LOOK's SAVE
  were `ColoOptions.save` - `love.filesystem.write` syncs the disk on close
  (1.8 - 2.9 s a save on a busy disk). It now writes the same bytes with
  plain io.* (a .tmp renamed over), proven once by reading the .tmp back
  through love.filesystem, else the old road: ~1 ms.
* Dressing a model (part map + painted images) cost 16 - 82 ms in one
  frame. `ColoDress8` queues it: a look not cached shows in its whole-model
  tint, the job runs in a coroutine for <= 6 ms a frame (ColoLookParts
  yields through `LP.slice` between triangle batches, read-backs and
  16-row paint stripes; `plan.done` marks a finished map), then the waiting
  ghost / Wes is dressed in place. After: game work per frame <= 25 ms
  (update) / 13 ms (draw) for three looks on Wes, three players appearing
  and a look change (frame outliers left were outside the game's update and
  draw: the harness's own log flushes on a busy disk).

### Gen 3 battles: the rest of the host's locks (`ColoGen3Battle`)

The host engine's `lockedAction` also holds a battler for its own trapping
move (`trappingTurns > 0`), ENCORE (`encoreTurns` + `encoreMove` with PP)
and BOUND (the other lead's `trappingTurns` set at all, even 0, unless the
battler is in Bide); those now go as `kind = "locked"` (ENCORE to the
encored move's slot), BOUND and Bide storing do not hit in the simulation.
Headless with the real Emerald engine (`online8/lua/gen3_battle8.lua`,
LOCKS=2: BIDE / WRAP / ENCORE / FIRE SPIN both sides): 107/107, HP agree,
Encore + Bide locks seen (the Gen 3 engine's WRAP traps the target only, so
no trapping / BOUND locks came up there).

## Round 9 (done): why a link ends, GBA visitors, an Emerald player in a Colosseum world, COLOSSEUM+

### The x8c world-battle drop: found, told to the player (`ColoLinkWhy9`)

* Repeated with logging on both clients and the hub (online9 kit, `DIAG=1`:
  every Transport disconnect, ENet event, w_end / w_left, session close, ENet
  RTT every 5 s; hub log at debug). Plain repeats (x9a) ran clean: 9 turns,
  Colosseum won. The x8c signature (Colosseum "The link was lost.", the
  cartridge a draw, no hub line) comes back exactly when the CARTRIDGE PEER
  STOPS PUMPING ITS WORLD for longer than ENet's timeout (x9b, x9c:
  `E3STALL=25` at the replacement round): the hub drops the silent member
  after ~9 s (ENet defaults: 32 retries, 5 - 30 s; the port sets no
  `peer:timeout`), `WorldHost:remove(..., "connection lost")` ends the
  session ("partner left" w_end to Colosseum, then w_left with the reason),
  and the cartridge, still in its battle, notices its own dead link ~75 s
  later and calls it a draw (LinkBattleModern's rule). Round 8's x8c e3
  driver had exactly that gap: its battle loop pumped the world only through
  the battle screen, not while the replacement pick was up (fixed in the
  driver before x8d; the real cartridge game pumps from `input.step` every
  step). So: not a Colosseum or protocol bug; a peer that stalls (a frozen
  game, a phone put in the background) loses its world, and the partner
  must be told why.
* THE SAME TIMEOUT ON THE COLOSSEUM SIDE (x9d, x9e - the real bug): the
  Colosseum player was dropped ("WES left (connection lost)") right after the
  world trade. Logged frame times: the trade's end froze the frame for 9.4 s
  (x9d) and 39 s (x9e, a heavily loaded disk: `colosseum_card` 24.8 s,
  `field22` 9.3 s ...): the trade's field save (FieldShop:save, four or five
  `love.filesystem.write`s, each synced to disk) ran on the frame, ENet got no
  service, the hub timed the player out. Fixed: the trade's save goes through
  the story's SaveQueue42 worker (`ColoRound9.saveShop` -> its public
  `deferred`; order kept), and the trade journal (ColoEscrow) writes like
  ColoOptions does since round 8 (io.* to a .tmp renamed over, proven once;
  `ColoOptions.fastWrite`). x9g (after that fix) still had a 16.9 s frame
  at the trade's end with no slow write: the trade scene's loads from the
  same busy disk. So, generally: `ColoKeepAlive9` services the open world's
  ENet transports (our client's, the host's when hosting) from inside long
  frames - at every Colosseum cache read / loadLua and love.filesystem read
  / write, at most every 0.25 s (acks and keep-alives out, arrivals queued
  for the next frame; no game logic inside). The hub still has no grace for
  a player whose game is frozen with no file access at all.
* Repeats: x9a clean (9 turns, won); x9b / x9c the cartridge stall (x8c's
  signature, then the reason shown); x9d / x9e the Colosseum trade-save
  freeze (dropped); x9f no world at all (a 105 s boot, the machine's disk
  saturated by other processes); x9g trade kept its link through the 16.9 s
  frame, then the cartridge left at its rules picker (under the same load);
  x9h never reached a world (132 s boot, the hub probe timed out). The
  keep-alive is unit-tested but NOT yet seen holding a link in play: repeat
  x9 on a quiet machine (round 10, first item).
* `ColoLinkWhy9`: one run-time wrap of `WorldClient.handle` keeps each
  w_left's reason per pid; a closed link channel becomes the sentence the
  end window shows: "MAY's connection to the world was lost.", "MAY left the
  world.", "MAY ended the link.", "Your connection to the world was lost.",
  "The world stopped the link: <host's reason>", "KAI's game closed the
  link." (direct links). After a "partner left" close it waits up to 0.8 s
  for the w_left that explains it. Used by `ColoGen3Battle`, `ColoGen3Link`,
  `ColoLink` (the escrow line keeps "held safe until you link again").
  Played (x9c): `why=MAY's connection to the world was lost.` on the battle's
  end window.
* The hub: `W.installHostLog` (from `ColoHubWorld.data`, the hub's own Lua
  state) logs every session end with who and why:
  `world: session 4 ended (partner left: MAY, connection lost)`.

### Gen 3 visitors as the disc's GBA trainers (`ColoVisitor9`)

* A Gen 3 visitor in Pyrite's hall is now `pkx_agb_f_a1` / `pkx_agb_m_a1`
  (the Battle Mode link trainers round 6's battles already use) by the
  cartridge hello's gender, instead of a MY LOOK person.
* Their clips: ten (10, 30, 35, 30 x4, 15, 30, 30 frames), every one named
  by a .pkx motion row; none is called a walk. `V.pick` measures each clip's
  in-place foot speed (FieldActor.clipSpeed) and leaves out the battle's
  actions (rows 1-5 throw / attacks, row 10 lose: the girl's throw steps at
  13 u/s); left: clip 7 (15 frames, rows 8 / 9), feet ~50 u/s, both models -
  used for walk / run. RECONSTRUCTED (the game never walks a GBA trainer);
  with no such clip the visitor glides on its idle clip. Seen side by side
  (`v9c_girl_sheet.png`); the hall shots show MAY as the GBA girl.

### An Emerald player in a Colosseum player's OWN world (played)

LINK > HOST A WORLD with GEN 3 LINKS on (`world.crossPlay`, round 8's
admission): the Emerald port (its own OnlineWorld) joined with the code the
LINK window shows, stood in its UNION ROOM ("@union"), saw WES in its list;
chat both ways, its TRADE invite accepted, the cartridge trade done (ESPEON
<-> LEAFY) (h9a). Nothing new was needed in the code.

### Online in COLOSSEUM+ (`ColoPlus9`, `ColoLight9`)

* While a + run is active (PlusSave's slot map on): MY LOOK / name / options
  in `online/colosseum_plus.json` (seeded once from the vanilla file), the
  trade journal per slot (`colosseum_plus/slot<N>/online_trades.json`: an
  escrow belongs to the run whose party started it), the world identity
  salted "plus" (a + run and a vanilla run are two players), ":plus" after
  the look key (every build's `decodeKey` skips it: vanilla players see the
  same person; this build shows "(+)" in PLAYERS), `plus = { v, light }` in
  ColoLink's c_hello (older builds ignore it). + and vanilla players share
  every world (same family / map set). With no + run nothing changes.
* The Light ledger's wire, designed and OFF (`ColoLight9.ENABLED = false`,
  no Light gameplay): an optional `lx = { v, t, g, w, sw, k }` block on the
  colo1 packet; the packet itself always carries the ORDINARY member (Light
  moves swapped back), so a vanilla build (its unpack drops unknown keys) or
  a Gen 3 peer gets an ordinary POKeMON, and a + build restores from `lx`
  (Light moves back into the slots that still hold the replaced move; others
  offered). The ledger (`lightLedger` in the + state) keys a sent member by
  (pid, OT id, secret id, line), restores on its return, keeps 256 rows.
  `battleLight`: on only when both hellos say + with Light and the room rule
  is not classic (off for both sides otherwise: one lockstep hash).
* Played (r9a, launcher hub + 3 Colosseum processes): HOST (launcher's
  HOST WITH FRIENDS, LINK > JOIN HUB WORLD by keyboard) and ANNA (JOIN
  FRIEND, vanilla) and BEN (JOIN FRIEND after the COLOSSEUM+ request: slot 1,
  NEW GAME) in ORRE PLAZA, Phenac: all three see each other, both typed lines
  printed in full, HOST's PLAYERS shows "BEN (+)"; BEN's paths
  `online/colosseum_plus.json` / `colosseum_plus/slot1/online_trades.json`,
  look `c1:plus`, another world id, hello `{ v = 1 }`; ANNA's the vanilla
  ones. Seen: two chat bubbles at the same height overlap (cosmetic).

### A new person row's model in the queue (`ColoDressQ9`)

A ghost wearing a row nobody in the room uses yet now waits for its model
in ColoDress8's queue (mesh, .canm inflate, parse, role clips: one step a
slice) instead of loading it inside makeGhost. Measured: 4 steps, the
heaviest 8 ms (h9a); on a busy disk the mesh step alone took 226 ms (x9c,
texture reads) - one step cannot be split further.

### Not done this round

* Battle Mode's field choice in code: still not found. Leads: the battle
  table has no Battle Mode rows (no battle uses fields 40-48), so the field
  is set at run time; the "tool" field rows' own dev names say which
  colosseum each is (water = Phenac, globe = Pyrite, cylinder = The Under,
  crater = Mt. Battle, casino = Realgam, Orre = the Battle Mode one) - the
  archive-prefix mapping agrees; 0x8003C7C0 loads / frees ids 43-48 and 50
  through 0x80102568 / 0x8010264C (order 48, 47, 45, 43, 44, 46) - a
  preload list, not the menu's choice; the CHALLENGE list (0x80268070) names
  Phenac, Pyrite, Under, Orre, Tower, Orre (no field ids).
* The trade scene's particle placement from the menu code: not started.

## Round 10 (done): what really drops a link, stacked bubbles, Battle Mode's fields from code, no mouse anywhere

### Link loss, measured (scratch online10: `x10*` Colosseum vs Emerald through the Link Hub server, `c10*` two Colosseum players through the launcher's hub)

Forced long IO frames (`lua/stall10.lua`, installed below ColoKeepAlive9:
every file read / write slowed 0.35 s for 10 s after a trade, then one 12 s
frame made of file calls; a 12 s frame at a battle turn). Findings:

* ColoKeepAlive9 HOLDS: every forced frame was serviced (x10c / x10d / x10e:
  "12.1 s, 39 file calls, keep-alive pulses 39"; a 10.1 s trade-scene frame
  and a 12 s battle-turn frame inside one battle, x10e), no drop from them.
* THE HUB ITSELF froze: a tick timer around `Hub:update` (scratch
  `hubwrap/`) showed `status.json` refreshes taking 0.6 - 17 s and log lines
  2.6 - 4.8 s on the busy disk - ENet unserviced for everyone, and both
  players dropped in the same second (x10c). Fixed by `src/online/hub/HubIo10`
  (status file + log lines written by a worker thread; worst tick after: 3 ms,
  x10e).
* WHOLE PROCESSES STOP on this machine (BelowNormal LOVE processes under heavy
  load from other work): a client's 12.5 s frame with no file call in it, the
  launcher hub's world thread answering 1.3 s late (c10d). No keep-alive can
  run then; ENet's defaults (minimum 5 s) dropped the peer. Fixed as far as a
  client can: `src/online/net/EnetTimeout10` gives every ENet peer
  `timeout(32, 15000, 40000)` on connect (Colosseum clients and both hubs), so
  a peer must be silent 15 s before it is dropped; a game that really closed
  is noticed 15 - 40 s later and ColoLinkWhy9 says why.
* `ColoKeep10`: story r43's SaveQueue42 now WAITS for its worker before a
  later "colosseum_" write and on the field's quit (`flush`, up to 5 s) with
  no file call inside: the wait is sliced (0.25 s) with keep-alive pulses
  between. The trade's deferred save (ColoRound9.saveShop -> SaveQueue42
  deferred) still goes to the worker in a run with r43 (sq42 stats: queued 4,
  written 4).

### The trade in the game's order (`ColoTrade10`; a user bug)

Reported: the POKeMON showed as moved before the trade, and the trade
animation did not play right. From start.dol: the trade menu's state machine
(0x80031B4C, state in r13 - 0x63F4), after both said YES: window 0xDE with two
summary panels (0x8010A5BC, 0xE8 x 0x11C: my slot r13 - 0x63FC, theirs r13 -
0x6400), line 17366 (variables set right before it: M = the partner, 2 = mine,
3 = theirs) and 17368, each waiting for A; then the scene state 0x8002E26C:
the two members SWAPPED in memory (0x8011F5FC x3 through a temporary), window
closed, fade, sound 0x4C8 (0x80166AB8), the scene (0x801CB834 / 0x80176E0C)
and a WAIT for its end (0x80176B48) - this code puts no POKeMON and no text
into the scene; fade, the panels again showing the swapped slots; variables
(2 = the one now in my slot, 3 = the one given) and line 17370 (A).

The port's links swap + journal as soon as both said YES (crash-safe, kept).
ColoTrade10 (wraps `ColoLinkScreens.trade`, so Colosseum <-> Colosseum and
Colosseum <-> Gen 3 alike): the window's lists draw from a snapshot of the
party taken while picking until the sequence has finished; the sequence is the
game's: panels + start line (A) -> bye line (A) -> the scene alone (round 4's
tube clip + camera, round 7's particles; sound 0x4C8; fades) -> the swapped
panels + the traded line (A) -> the live parties. Gone: round 4's lines over
the scene and its summary picture sliding down the tube (both reconstructed),
and its line variables (the start line read "mine will be sent to ME").
RECONSTRUCTED: the panels' place / look, the fade lengths. The story has no
NPC trade on this code (Duking's PLUSLE is a gift: field/Gift26).

### Chat bubbles (`ColoBubble10`)

CO.drawTags replaced at run time: the nearest player's tag + bubble keep
their spot, a farther box that touches a placed one moves to the nearest
free spot (up preferred, else below / beside; c10e's first version threw one
past the next player), a stem points back when it moved; all boxes inside
the visible screen and off the corner pills (ONLINE / CHAT / LINK - a portrait
phone put a bubble over them); long words broken; three lines at most; bubble
width capped at 46 % of the visible width; text grows on small windows (line
height >= 13 px on screen). Seen at 1024 x 640 and 844 x 390 (0 overlaps).

### Battle Mode's colosseum -> field, from code (`ColoImport10`, `ColoStage10`)

0x80069C0C builds Battle Mode's battle (battle row 0x20A + mode) and writes
the field (battle row +0x04 u16, 0x8020DF90): a u16 table indexed by the
colosseum menu's index (asserted < 7) - USA: Phenac 43, Pyrite 44, The Under
45, Orre 48, Tower 47, Orre (Lv 100) 48, index 6 (Mt. Battle) 42; mode 1 at
index 6 (the Mt. Battle challenge) picks 40 / 41 / 42 / 46 by the round (< 30,
< 60, < 99, else). The colosseum menu (0x8006FEE4) names index 0-5 from
8-byte rows (+0x04 the system_tool line; locked = "?????"). Both are found by
instruction shape at import (ColoImport10, one line in FieldImport.lua) into
`colosseum_online10.lua`; cacheVersion NOT bumped (a cache without the file
keeps round 7's list). The counter's COLOSSEUM list = the menu's entries in
its order and words, plus Mt. Battle (ours: no menu row names it);
LB.defaultStage = the menu's first entry (Phenac). 0x8003C7C0 (round 9's
lead) is the P\*DA's Snag List page; its 43-48 are window ids.

### No mouse (`LauncherKeys10`, the pad / keyboard pass)

Found: the sidebar launcher had no key that changes section, so a
keyboard-only player could not reach ONLINE HUB. PgUp / PgDn (Ctrl+Tab) now
step the sections (the pad's LB / RB path), never while typing; one line in
RomImporter:keypressed. Played (c10*): keyboard PgDn to the hub, Tab / Enter
on JOIN FRIEND, the code typed, JOIN THEIR WORLD, Pokemon Colosseum; pad RB to
the hub, the launcher's pointer by the left stick, the pad keyboard for the
code, OK; in game L / RT LINK, MY LOOK colours (arrows / d-pad), T chat, LT
quick chat.

### Not done this round

* the Gen 3 visitor's walk from the disc: trainer motion rows are chosen by
  the battle sequences' motion field (Cam37Battle); a scan of the .wzx heads
  for motion 8 / 9 needs the raw sequence files (not in the cache) - clip 7
  stays reconstructed
* the trade scene's particle placement from the menu code

## Round 11 (done): CO-OP teams and co-op story battles

The user's request: a CO-OP option in a shared world, turned on by the host;
the host invites players onto a co-op team (they accept or decline; players
can be added and removed, members can leave); team members fight the story's
trainer battles together.

### Teams (`CoopService` on the world host, `CoopTeam` on each player; game-neutral)

* A world service "coop" (WorldHost `registerService`): a Colosseum-hosted
  world registers it (ColoCoop11 wraps `ColoWorld.hostWorld`, `hostPid = 1`:
  only that world's host turns co-op on); the launcher's hub world and the
  Link Hub server register it with one line in `src/online/hub/WorldEmbed.lua`
  (no hostPid: any member leads their own team - several teams per world).
  Nothing else in the world protocol changed; an older hub simply has no
  "coop" service (CO-OP TEAM says so).
* A team = leader + up to 3 members (TEAM SIZE 2-4, default 2). INVITE
  (leader, to a player with the service open and on no team, while there is
  room), ACCEPT / DECLINE within 30 s, REMOVE (leader), LEAVE (member), the
  leader leaving or turning CO-OP off ends the team, ANY MEMBER STARTS (may a
  member, not only the leader, call the team into a battle).
* Wire (all `tm_*`, inside the service channel): member -> service `tm_on
  { max, anyStarts }`, `tm_off`, `tm_set`, `tm_invite { to }`, `tm_answer
  { leader, ok }`, `tm_remove { pid }`, `tm_leave`, `tm_to { to, m }`;
  service -> member `tm_hi { you, hostPid }`, `tm_state { teams }`,
  `tm_asked { leader, name, n, max }`, `tm_note { text, code }`,
  `tm_msg { from, m }`. `tm_to` passes only between members of one team.
* UI (`ColoCoopScreens`, on ColoOnline's window stack: d-pad / stick + A / B
  or arrows + Enter / Esc, taps too): LINK > CO-OP TEAM (CO-OP ON / OFF, the
  team with A: REMOVE on a member, INVITE A PLAYER, ANY MEMBER STARTS, TEAM
  SIZE, LEAVE THE TEAM, HOW CO-OP WORKS); walk up to a player + A: INVITE TO
  CO-OP TEAM / REMOVE FROM CO-OP TEAM in the ask window; the invite window
  (ACCEPT / DECLINE, B = decline); name tags and PLAYERS rows marked (LEAD) /
  (TEAM). An invite arriving during a battle / menu waits until the field is
  free.

### Co-op story battles (`ColoCoopBattle`)

* Colosseum's story battles are doubles (557 / 566 rows); a single battle
  stays a one-player battle. When a player who may start battles (the leader,
  or any member with ANY MEMBER STARTS) enters a trainer / story battle
  (FieldBattle18.start: sight lines, scripts), ColoCoop11 puts a GATE in
  `f.battle` (the story's own opts kept): the team mates in the world are
  asked JOIN BATTLE? (20 s; B on the gate = battle alone); the first JOIN
  makes the co-op battle, the others hear "someone else joined first"; no
  join -> the story's own battle with the same opts. A mate who is busy (a
  menu, a talk, a link, the NUZLOCKE agent's run panels) answers no at once.
* Each player brings their first 3 able POKeMON (fainted, eggs and - the
  NUZLOCKE agent's `ColoRun.usable` / `RunModes.usable` - dead ones stay
  home). The side: host lead, partner lead, host's others, partner's others;
  the host's POKeMON is on the left, the partner's on the right; the partner's
  trainer model (MY LOOK) stands beside the host's.
* HOST AUTHORITATIVE: the host's game runs the story's own BattleApp (every
  story round's wrapper: trainer AI, Shadow rules, Snag, EXP, prize money);
  its command windows skip the partner's POKeMON and each turn waits for the
  partner's choice (`co_act`); the host resolves the turn and sends what it
  queued + the whole battle state after it (`co_turn`, one CoopWire string:
  numbers, strings, tables, POKeMON references; no code, size / depth caps).
  The partner's game shows the same story scene (its own BattleApp over the
  same battle row) and plays those events; its own per-event code (EXP
  lines, level-ups, the forget-a-move menu for ITS POKeMON, prize money)
  runs there as on the host; the state it adopts is the host's (display
  fields - the HP shown while a bar moves - stay its own).
* Rules (ours; the game has no co-op): a fainted POKeMON is replaced from its
  OWNER's (BattleRules.checkEnd wrapped for co-op battles only; no page);
  the side loses when all of it is down; only the host whites out, the
  partner keeps its fainted POKeMON fainted; EXP is the game's own split over
  the POKeMON out, each game keeps its own POKeMON's EXP / levels / moves (a
  forget-a-move pick on the partner's game goes to the host with the next
  act); each game pays its own prize money.
* SNAG (the user's decision): every Shadow POKeMON on the foe's side is
  there once per co-op player - the original (the host's to snag) and a copy
  (the partner's), same species / level / moves / heart gauge, its own HP,
  right after the original in the foe's list (a leading Shadow POKeMON comes
  out with its copy in the double; otherwise the copy is the trainer's next
  POKeMON). A player may throw only at their own one, from their own bag (the
  partner's game takes the ball from the partner's bag; its ITEMS are balls
  only), judged by their own run's NUZLOCKE area rule; the catch is rolled on
  the host; the snag event says who threw (`coopBy`) and only that player's
  game keeps the POKeMON: its save, its story snag flag (Field22) and its
  run's area. A copy that faints is missed by its player.
* Randomized runs (the NUZLOCKE agent's `ColoRun.linkSummary / linkAllowed`):
  a co-op battle only between the same randomizer (the foes are each game's
  own tables).
* Link loss: the host's game goes on when the partner drops (the AI picks
  for the partner's POKeMON; a banner names who left; one-way drops keep
  sending the turns); the partner's battle ends when the host drops
  ("The link to HOST was lost.", kept: the HP / EXP of the turns played; no
  prize, no whiteout). Neither save ever holds the other player's POKeMON
  (the copies are marked `coopCopy` and only the owner's game writes them).
* Wire (`tm_to` payloads): `co_call { bid, battle, name, rm }`, `co_join
  { bid, party, model }` / `co_no`, `co_go { bid, battle, host, model, name }`,
  `co_full`, `co_cancel`, `co_act { bid, turn, acts, moves }`, `co_turn { bid,
  turn, data }`, `co_bye`.

### Proof runs (scratch online11; launcher hub world on loopback, BelowNormal, at most 3 of ours)

The machine was heavily loaded by other work all round: whole-process
stalls of 30 - 205 s hit every process at once (C: had 2.6 GB free); several
runs lost the world to them (k11c/d/e, s11c/d/e: killed, own PIDs). AIDS in
the harness: `FPSCAP=40` (hidden windows run unthrottled otherwise),
`POKEPORT_ENET_MIN_MS / MAX_MS` (a new env override in EnetTimeout10, for
harnesses), co-op waits stretched (ACT_WAIT 400 / TURN_WAIT 500 / JOIN_WAIT
60), FieldBattle18.start(id, 102) to start battle 17 / 110 directly (as the
native does), one MASTER BALL each in the snag run, parties healed before
each battle.

* k11b (3 players; HOST keyboard, ANNA keyboard in an 844 x 390 window, BEN
  pad only): CO-OP on, TEAM SIZE 3, walk up + Enter on ANNA > INVITE TO
  CO-OP TEAM, ANNA ACCEPT (Enter); BEN invited from LINK > CO-OP TEAM >
  INVITE A PLAYER, DECLINE with B, invited again, ACCEPT with A; BEN
  REMOVED from his team row (he sees "You were taken off the co-op team.");
  HOST walks into Pyrite building 2F's sight line -> gate -> ANNA JOIN ->
  battle 110 (GEATS); ANNA's ITEMS refused. A 46 s / 91 s stall dropped
  ANNA's world at turn 5: the host's battle went on ("ANNA left the world:
  their POKeMON fight on.", won), ANNA's ended with "The link to HOST was
  lost." and kept the HP of the turns played. (This run still had the
  pid-vs-owner bug: the partner's choices were replaced by the AI's; fixed,
  and the unit test now uses a pid that is not 2.)
* s11f (2 players): battle 17 (TRUDLY): two MAKUHITA on the foe's side; the
  host snags the original ("WES threw a SNAG BALL! Gotcha!"), ANNA her copy
  ("ANNA threw a SNAG BALL! Gotcha!"); won; each save afterwards: ESPEON,
  UMBREON, MAKUHITA (Shadow) and the story snag flag 2126 = 1 in each game,
  prize money 3000 -> 3300 in each.
* h11a (2 players): battle 110, ANNA joins; the host's game closes at co-op
  turn 1 (its hub goes with it): ANNA plays the turn already sent, chooses
  turn 2, her world drops, the battle ends with "CO-OP BATTLE: The link to
  HOST was lost. Your POKeMON keep what they earned." (party unchanged, no
  whiteout, no prize).

### Files and hook lines

New: `src/colosseum/online/{CoopWire, CoopService, CoopTeam, ColoCoopBattle,
ColoCoop11}.lua`, `src/ui/online/colosseum/ColoCoopScreens.lua`,
`tests/colosseum_online11_test.lua`. Lines marked `-- online r11`:
`ColoOnline.lua` (install; `fieldFree` false while a NUZLOCKE run panel is
up), `ColoScreens.lua` (LINK row, ask rows, PLAYERS mark),
`src/online/hub/WorldEmbed.lua` (the service on hub worlds),
`src/online/net/EnetTimeout10.lua` (env override of the timeout, harnesses). Run-time wraps
(ColoCoop11): `ColoWorld.hostWorld`, the ColoOnline instance's
`postUpdate`, `FieldBattle18.start`, `ColoPresence.tags`,
`BattleRules.checkEnd`, `Battle19.levelUp`; per battle instance:
`nextChooser`, `runTurn`, `update`, `next`, `keypressed`, `draw`,
`hudLine`; for one host turn only: `Battle19.doBall` (outermost).

## Next rounds

### Round 12

* co-op on a quiet machine: the whole k11 scenario in one run (team,
  sight-line battle, snag, both drops), BEN's pad JOIN + game close
* co-op: a partner who drops rejoins the same battle (the host keeps the
  seat; the turns replay from the last state)
* co-op for the Pyrite / Phenac Colosseum rounds (native 158 ENTER) and the
  Mt. Battle challenge; four players (2 + 2) only if a battle row with two
  player trainers exists on the disc
* the trade scene's particle placement from the menu code; the .wzx motion
  scan for the GBA trainers' rows 8 / 9 (from round 10's list)

## Risks

* The story agent edits `src/colosseum/field` every round: the run-time
  wraps (props.draw, bag.keypressed, FieldPdaScreen.rows, GameWindows label)
  depend on those names. Each is guarded (pcall / existence checks) and
  covered by `tests/colosseum_online1_test.lua` (the P\*DA row) and the
  online1 harness.
* Event / cutscene rooms (`_ev34`): round 3 draws ghosts in the event
  scene's pass (its `draw` wrapped per instance); untested in a harness.
* Round 3 subclasses `BattleApp` (ColoLinkBattle) and relies on its method
  names (`loadScene`, `next`, `runTurn`, `startCommand`, `keypressed`,
  `eventDone`, `update`, `writeBack`, `actorFor`), its fields (`queue`,
  `cur`, `phase`, `cmd`, `choices`, `msg`, `actors`, `trainers`, `row`,
  `opts.autoKo`, `_paid25`), Battle19's `e.caught` (no EXP) and
  `FieldBattle18.hookField`. A story-round wrapper that consumes the battle's
  random numbers differently on one machine shows as a desync.
* `ColosseumRuntime.boot` is the only install point: a harness or tool that
  builds FieldApp directly has no online layer (by design).
* Round 2 reads more of the story agent's code at run time: `CmdlMesh`'s
  `parts` / `info` fields (the dressed proxy), `CmdlFormat.parse` +
  `Skeleton` (the rest pose), `TexCache:get`, `FieldShop` `st.party` /
  `save()` (trades), `BattleApp.data` / `BattleApp.src`, `BattleRules`
  `R.new` / `R.turn` / `R.foe` and `BattleText.format` (battles). A
  rename there breaks these quietly (each is pcall-guarded); the round-2
  test and harness cover them.
* A `R.turn` wrap that consumes random numbers differently in the two
  processes (e.g. a story-round wrapper installed in only one) shows as a
  desync, never as a silent split.
* Round 4: cacheVersion 40 is ours on top of the story's 39 (init.lua's one
  line); ColoLobby reads `f.scripts.vm` (`s`, `h`), `f.npcs[].source.s`,
  `f.events:facingNpc`; ColoTradeScene reads FieldSummary17 `view` /
  `render`, FieldEventCam `cameras`; ColoPresence reads Event34's
  `rideMatrix`; ColoLinkBattle:warm calls BattleApp `draw3d` once off-frame.
* Round 7: `src/ui/online/LauncherHubScreen.lua` carries a second "-- online"
  line at its end (HubKeys7.install wraps draw / keypressed). ColoInput7
  relies on the story's PadInput41 (raw pads, the stick in the game's menus)
  and stands aside while `PadInput41.menuUp` is true; ColoSelfLook wraps the
  player actor's `draw` per room; ColoGen3Battle reads the cartridge
  battler scalars chargeReady / thrashTurns / mustRecharge / bideTurns /
  lastMove from the snapshot's `vars` (a rename there drops the locks
  quietly) and the replacement-round order of LinkBattleModern (state, then
  round).
* Round 6: `src/online/LinkBattleModern.lua` carries one "-- online" line
  (the `final` message, sent only when the guest's hello says
  `family == "colosseum"`); a rewrite of its `endWith` / `snapshot` drops it
  quietly (ColoGen3Battle then decides the last turn from its own copy).
  ColoGen3Battle reads LinkBattleModern's wire (action / state / replace /
  forfeit / bye) and its snapshot layout (parties, active, battlers.stages):
  a change there shows as corrections, then a lost link after 90 s.
  It wraps `BattleRules.checkEnd` for the length of one `R.turn` call (put
  back at once). ColoMake writes `pid / nature / ivs / evs / ability / otId /
  otSid / metLevel / made6` into party members (once) and saves the field:
  a story round that rebuilds members from scratch drops them (they are made
  again from the same seed). ColoLobbyCam's solve costs ~130 ms once when the
  counter's windows open (~900 ray casts).
* Round 8: `src/online/world/WorldHost.lua` carries one "-- online" line
  (the first line of `admission`: ColoCross8.admit, pcall-guarded; nil =
  the host's own rules). ColoCross8 wraps `ColoPos.ofField`,
  `ColoWorld.membersIn` and `ColoLobby.partners` (online's own) and reads
  `LinkRooms`' "@union" convention and `WorldProtocol.publicMember`
  (no family on the roster: a member's game is read off `look.av.g`).
  ColoInput8 wraps the story's `PadInput41.rawName` (a module field; a
  local copy there would bypass it). ColoDress8 wraps
  `ColoPresence.dressed / makeGhost` and `ColoSelfLook.actorFor`; a story
  change to `FieldActor`'s `m` field (the actor's model) breaks the in-place
  swap (the look then stays tinted). ColoOptions writes through io.* after
  a read-back proof.
* Round 9: `ColoLinkWhy9` wraps `WorldClient.handle` (w_left) and, in the
  hub, `WorldHost.remove` / `endSession` (logging only); `ColoVisitor9` and
  `ColoDressQ9` wrap `ColoPresence.makeGhost` (DressQ9 outermost, after
  Visitor9) and reproduce `FieldActor.model`'s record shape (`rec, mesh,
  err, clips, speeds, anims, animErr`) - a story change to that shape shows
  as visitors / new rows not appearing; `ColoPlus9` wraps `ColoOptions.load`
  and `ColoEscrow.default.doc` and reads `PlusSave.activeDir` /
  `PlusBoot.active.store.doc` (the COLOSSEUM+ agent's names).
* Round 10: `ColoBubble10` replaces `CO.drawTags` (pcall-guarded, falls back
  to round 1's); `ColoStage10` wraps `ColoLobby.stages` / `ColoLinkBattle.
  defaultStage`; `ColoKeep10` wraps `SaveQueue42.flush` (its `FLUSH_TIMEOUT`,
  `_state` untouched); `EnetTimeout10` wraps `Transport.handleEvent` (connect)
  - a rewrite of the event path drops the longer timeout quietly; `HubIo10`
  wraps `Hub.writeStatus` and `Log.write` (it re-formats the log line the way
  Log:write does: a change of that format must be made in both). Anchored
  lines: ColoOnline.lua (ColoRound10), FieldImport.lua (ColoImport10),
  RomImporter.lua keypressed (LauncherKeys10), hub/Main.lua and
  hub/HubThread.lua (HubIo10).
* Round 11: ColoCoop11 wraps `FieldBattle18.start` (Evo30 wraps it too;
  either order works) and replaces `BattleApp.new` for ONE call while the
  gate is offered (put back at once); the host's turn capture expects the
  story's `runTurn` to append its events to `queue` (an inserted-at-front
  event would not reach the partner); `Battle19.doBall` is wrapped for one
  host turn (outermost) and patches the shop's `add` and `ColoRun.rm` only
  around a partner's throw; `BattleRules.checkEnd` is wrapped for co-op
  battles only (b.coopOwner); `Battle19.levelUp` turns another player's
  forget-a-move into the "did not learn" line; per-instance overrides use
  BattleApp's `nextChooser`, `runTurn`, `update`, `next`, `keypressed`,
  `draw`, `cmd` / `choices` / `phase` / `queue`; the partner's snapshot
  adoption copies every scalar field of a battler except display fields
  (disp / dispStatus / dispSet / shown) - a story field that must stay
  machine-local needs adding to CoopBattle.SKIP. Field22's snag flag and
  ColoRun's area rule run through the snagger's own Battle19.snagged.

## Hub worlds for XD and the Zelda games (hubw1, 2026-12-23)

<!-- hubw1 -->
The Link Hub now runs a world for Pokemon XD, A Link to the Past and The
Minish Cap beside Colosseum's (tools/online-hub/README.md "More worlds").

* **XD is its own family.** XD runs on this runtime (ColoOnline installs in
  XD), and until now its world hello was Colosseum's, so XD players landed in
  Colosseum worlds (where no room name matched) and could link Colosseum
  players, which the discs never do. `ColoCompat.worldGame()` is "xd" while XD
  runs; the WORLD hello (`ColoWorld.newClient`) then says game / family "xd"
  with its own map set ("orre_xd"); `ColoCompat.register` adds the family
  (links with itself only). The cartridge-style hellos (ColoGen3Link /
  ColoGen3Battle) are unchanged. `CO:hubWorldCode`, `ColoCross8.officialWorld`
  ask for the running game's world; XD never falls back to a Gen 3 world.
  The launcher's game pickers now offer XD (LauncherHubScreen.readyGames).
* **Server:** `WorldEmbed` gives game "xd" its stand-in data
  (`ColoHubWorld.data("xd")`) and XD's hello; games of the Zelda series go to
  `src/online/hub/ZeldaEmbed.lua`: a hub-hosted ZeldaSession room
  (`server = true`: the hub takes no seat, ids 2..65, snapshots relayed only
  to players near the sender - same Minish Cap room, or the same ALttP world
  within a 3x3 block of 512-px squares - plus one last update to the players
  left behind; broadcast events limited to hi / emote / chat, chat cleaned +
  ChatFilter, names filtered, per-player rate limits). Same face as a WS8
  world, so pong.worlds / status / the Discord bot list it.
* **Zelda clients:** the launcher's pending "world" opens LINK PLAY and joins
  the room (`ZeldaRuntime._launcherHub`); LINK PLAY lists **HUB WORLD** when a
  known hub has a world for the game; in a room, **SAY SOMETHING** sends a
  chat line (typed or a phrase), shown to everyone as a toast. Four Swords'
  mini-game needs a player host, so it is not offered in a hub world.
* **One bad world never stops the hub** (`Hub.start`): a world whose data
  path is not its game's cache, or whose port is taken, is SKIPPED (error
  logged, `status.json skippedWorlds`); the others start. `data = ""` is
  always fine for colosseum / xd / alttp / minishcap.
* **GTS:** no Colosseum / XD pool. Neither runtime has a GTS client, and the
  GTS checks deposits against a pool's `pokemon.lua` (a disc cache has none).
  Colosseum already trades with R/S/E and FR/LG directly and in worlds
  (ColoGen3Link, GEN 3 LINKS; the hub's Colosseum world admits Gen 3 players,
  ColoCross8). XD has no Gen 3 codec yet (ColoGen3 needs the national-number
  table `colosseum_online4.lua`, which XD's import does not write), so XD
  trades with XD only. The real XD trades with the GBA games: that is a port
  gap (an XD national table + ColoGen3 for XD), not a hub change.
* **VPS (the user's):** copy the uploaded data into place and add four
  `worlds` entries on free ports (7779 and 7781-7790 are used):

```sh
for g in colosseum xd alttp minishcap; do
  mkdir -p /opt/linkhub/gamedata/$g
  cp -a /root/gd/$g/data/generated/. /opt/linkhub/gamedata/$g/
done
```

```lua
  { game = "colosseum", data = "/opt/linkhub/gamedata/colosseum", port = 7791, name = "ORRE (COLOSSEUM)", cap = 1000, public = true },
  { game = "xd",        data = "/opt/linkhub/gamedata/xd",        port = 7792, name = "ORRE (XD)",        cap = 1000, public = true },
  { game = "alttp",     data = "/opt/linkhub/gamedata/alttp",     port = 7793, name = "HYRULE (A LINK TO THE PAST)", cap = 64, public = true },
  { game = "minishcap", data = "/opt/linkhub/gamedata/minishcap", port = 7794, name = "HYRULE (THE MINISH CAP)",     cap = 64, public = true },
```

  Open UDP 7791-7794 in the firewall, redeploy src/ + tools/online-hub
  (update_vps.ps1), restart the service; the log prints each world's code
  and `SKIPPED` for any bad entry. Tests: tests/online_hubworlds_test.lua
  (headless) and a live loopback run (kit scratch_claude/hubw1/live: the real
  hub, two UDP clients per world, presence + chat).

## Colosseum+ outposts between players in a world (obase1, 2026-12-23)

<!-- obase1 -->
A world service `obase` (`ObaseService`; registered by `ColoWorld.hostWorld`
and by the hub's `WorldEmbed`, one line each) carries each Colosseum+
player's own bases (OB2 + the claim's plot) to the other members on the
same road; without it, co-op team mates exchange them over `tm_to`. The
client is `plus/outpost/OutpostPeer1` (checks every base it receives).
Details: COLOSSEUM_PLUS.md 43.47. An older host / hub simply has no
`obase` service; the Link Hub needs WorldEmbed.lua + ObaseService.lua
redeployed for its worlds.

## Mods on the official Link Hub (onlmods1, 2026-12-26)

USER: "we also want the official servers to work with mods". Before this, a
public world (the official hub's) refused every non-translation mod, cosmetic
voxels included, and short codes / tournaments asked to restart vanilla.
Now (`src/online/ModSets.lua`):

- Every mod has an ONLINE CLASS, manifest `"online": "cosmetic" | "gameplay"
  | "offline-only"`. Without it: translations, run-rules mods and GRAPHICS /
  AUDIO / UI categories are cosmetic, anything else gameplay. A cosmetic claim
  is checked (a mod that writes species / moves / items / learnsets /
  evolutions / rules records is gameplay).
- Cosmetic mods never block or narrow anything. Gameplay mods (and an active
  COLOSSEUM+ run) ride `hello.modset` (id + version + content hash; the key is
  recomputed from the list, never trusted). Players meet, see each other, chat,
  invite and TRADE whatever their sets (every POKeMON checked by the receiving
  game: an unknown species / move is refused); they BATTLE only with the same
  gameplay set (`Handshake` verdict reason `mod_mismatch`, `LinkBattle.modeFor`
  nil, the world host answers a battle invite "mods differ", ColoLink refuses
  a + vs vanilla battle). Tournaments: the hub admits only the creator's set.
  Only an "offline-only" mod keeps a game out (restart prompt names it).
- Presence: `publicMember.mk` = a short tag of the gameplay set; the walk-up
  menu shows BATTLE (MODS) and says why.
- Older clients: no `modset` = their `mods` array is read the old way on both
  sides; older hosts keep their own rules. Hub files to redeploy:
  src/online/ModSets.lua (new), src/link/Handshake.lua, src/online/world/
  WorldHost.lua, src/online/world/WorldProtocol.lua, src/online/hub/
  Tournaments.lua, src/online/hub/Config.lua (comment),
  src/colosseum/online/ColoCross8.lua, ColoCompat.lua, ColoPlus9.lua,
  ColoLink.lua (loaded by the hub's Colosseum world).

## Sister versions, Colosseum+ battles, visual mods (onlmods2, 2026-12-26)

USER: "colloseum and colloseum+ should be able to play online together in
maps they share"; "If someone's using a voxel mod on our official servers they
should still be able to see eachother"; "silver gold and crystal ... heartgold
and soul silver, and black and white" should see each other.

- COLOSSEUM + COLOSSEUM+ (same family, same world, already). Shared rooms come
  from the data: a room is its record's name, the disc rooms (172 in cache 80)
  exist in both, the 256 + rooms are `plus:<id>` (data/rooms; some borrow a
  disc room's geometry but are still their own room), so a + player in a +
  room is in none of the vanilla player's rooms (no ghost, no steps). They now
  also BATTLE: `ModSets.CLASSIC = { colosseum_plus }` -- an entry a battle can
  leave behind against a player without it (`battleCompatible`, `battleKey` =
  the presence tag `mk`, the host's "mods differ" only for other gameplay
  mods; Handshake `pair.modClassic`). The battle runs the ORIGINAL rules on
  both machines (ColoLink `classic`: no Light layer; the link battle object
  never carries the + battle phases); a + move (0x200.., Light moves 0x210..)
  stops it with the POKeMON and move named (`ColoPlus9.classicBlock`; the
  vanilla side names it too); the hub's packet check lets + move numbers
  through so the two games decide. Two + players still need the same + build.
- VISUAL MODS: `"online": "cosmetic"` in DRAMATIC_SHAPE, EMERALD_3DS_VOXEL and
  HOENN_RELIEF; a verified cosmetic mod now also leaves the link fingerprint
  alone (`Handshake.mods` affectsLink = false), so a third-party GRAPHICS mod
  without `"affects_link": false` still battles lockstep with vanilla. Unknown
  third-party mods keep onlmods1's default (category rule, claim check).
- SISTER VERSIONS (`src/online/world/RoomShare.lua`): one world per link
  family (CompatRules: R/B/Y, G/S/C, R/S/E, FR/LG, D/P/Pt, HG/SS, B/W). The
  launcher picks the hub's first world of its family; the world host admits a
  different map set when both hellos say `roomShare` and share the family
  (older builds still need the same set). Positions name the map as
  `<id>~<sig>`, sig = size + tileset + layout number of the map in the
  sender's data; same id + same sig = same place (a sig-less older build or a
  Colosseum room matches by id). A map the other version lacks or rebuilt is
  never shown; block-only edits (Crystal's mobile counter) count as the same
  ground. Measured on the user's caches: Gold/Crystal 368 shared (58 with
  block edits), Crystal-only 21 (Battle Tower x5 + gate, Dragon Shrine, dept
  store roof, the 3 mobile rooms, Poke Seer's house, 8 Ruins of Alph item /
  word rooms, Wise Trio's room), Gold-only 1 (Tin Tower back entrance); HG/SS
  540 identical; B/W 427 identical (Black City and White Forest are different
  zone ids, so each version's own area is never shared); Red/Yellow 221
  shared (27 with block edits), Red-only 1, Yellow-only 2. Place names, the
  friends list and Discord come from each player's own game (the sig is
  stripped for the PLAYERS list).
- Hub files to redeploy (onlmods2): src/online/world/RoomShare.lua (new),
  src/online/world/WorldHost.lua, src/online/ModSets.lua, src/link/Handshake.lua,
  src/colosseum/online/ColoLink.lua, ColoPlus9.lua. Until then two current
  builds of the same version still meet (same sig strings); a current and an
  older build don't see each other on the map on an old hub.

## Nuzlocke and randomizer with friends, settings never split the world (onlmods3, 2026-12-26)

<!-- onlmods3 -->
USER: "make sure the nuzlock and randomizer mods work too for people that want
to play that with their friends"; "Make it so even if they have different
settings they can still see eachother".

- SEEING EACH OTHER never depends on settings or mod sets. A world admits
  every player of its link family (vanilla, any randomizer seed, Nuzlocke /
  Soul Link, cosmetic or gameplay mods); only an `"online": "offline-only"`
  mod, another family, or a non-sister map set keeps someone out (unchanged).
  Who is on the same map is the RoomShare map sig alone: a randomizer that
  rebuilds a map (other size / tileset / layout) puts it elsewhere; anything
  else is the same place, so walking, emotes, chat and presence reach across
  settings.
- ONLY LINK ACTIONS ARE GATED, and only where the two games would really
  disagree. The randomizer is a save setting (save.runModes, OPTIONS ->
  RANDOMIZER), not a mod. Its DATA options (`RandomOptions.DATA_KEYS`:
  learnsets, TM / tutor compatibility, move power / accuracy / PP / type /
  category, types, abilities, base stats, evolutions, held items, prices,
  field items, trainer names) change the species / move tables, so two games
  with different data would compute different damage and legal moves (a
  lockstep battle desyncs) and show each other's POKeMON with the wrong types
  and stats. `SeedCode.linkSig` = 8 hex digits of the seed + data options
  (`hello.runSig`, roster `rs`; nil when no data option is on). The world host
  refuses a TRADE or BATTLE invite between different signatures with
  "seed differs" (the client says it first: "... trades and battles need the
  same SEED CODE (OPTIONS > RANDOMIZER)"). Options that only pick what you
  meet (wild, starters, statics, trainer teams, marts, relearner, starting
  moves) put nothing on the wire: such a save links like vanilla. Different
  GAMEPLAY mod sets still trade (every mon checked) but not battle
  ("mods differ", onlmods1).
- NUZLOCKE / SOUL LINK (the NUZLOCKE mod, `run_rules`) never joins the
  gameplay mod set and never gates a link: two Nuzlocke players, or a Nuzlocke
  player and a normal one, see, trade and battle. The rules stay on each side:
  a fainted-for-good POKeMON is never offered to a trade / battle / GTS
  (`RunModes.usable`), a received POKeMON goes through the mod's own
  `pokemon.received` seam, link battles never touch the run's record.
- SHARE A SEED: OPTIONS -> RANDOMIZER (and the NEW GAME randomizer screen) has
  PLAY WITH A FRIEND: SEED CODE (14 symbols, e.g. `ABCD-EFGH-JKMN-PQ`, the
  invite codes' alphabet with no 0/O/1/I/L and their check symbol; A copies
  it) and ENTER SEED CODE (the invite-code entry screen with a seed codec: pad
  grid, keyboard, touch / phone keyboard, paste out of a chat line). Entering
  a code takes the friend's seed and every option; Nuzlocke / Soul Link keys
  stay. Code layout: version, seed (7 base-31 symbols), the 24 options (mixed
  radix, 5 symbols), check. A new option means code version 2.
- EMERALD 3DS VOXELS (Zallax): `"online": "cosmetic"` in its manifest; at run
  time it registers a render pipeline only (no gameplay registry), so the
  claim verifies; its EVER GRANDE option (RETAIL / EMERALD 3DS) is a mod
  option, not part of the manifest or any registry, so it cannot change the
  class; a launcher copy (`EMERALD_3DS_VOXEL-1`, install_source_id) keeps the
  manifest's `online` field. Same link fingerprint and battle key as vanilla.
- Hub `--selftest` now has a MODS section (`tools/online-hub/selftest_mods.lua`):
  cosmetic vs gameplay mod sets, the CLASSIC Colosseum+ battle key, the +
  move packet check, roomShare family admission and the map sig, on a
  loopback world. On the VPS after redeploying: `love tools/online-hub
  --selftest` (or `luajit tools/online-hub/run.lua --selftest`) must end with
  "LINK HUB SELFTEST: ALL PASSED".
- Hub files to redeploy (onlmods3, on top of onlmods1/2): src/runmodes/SeedCode.lua
  (new), src/online/world/WorldHost.lua, src/online/world/WorldProtocol.lua,
  src/link/Handshake.lua, tools/online-hub/selftest.lua,
  tools/online-hub/selftest_mods.lua (new). An old hub never refuses a
  different-seed trade (the clients' own pre-check still does).

## COLOSSEUM / XD randomizer, the GTS per family, interior place names (onlmods4, 2026-12-26)

<!-- onlmods4 -->
- COLOSSEUM / XD send `hello.runSig` too (`ColoCompat.runSig` -> `SeedCode.orreLinkSig`), same rule as the
  cartridge games: only a randomizer option that changes SHARED data splits trades / battles. Every current
  COLOSSEUM / XD option (Shadow / trainer / gift / POKe SPOT species, random move sets, items, marts, BST band,
  keep legends) only picks what you meet, so `SeedCode.ORRE_DATA_KEYS` is empty and every run links with
  everyone; seeing each other is never gated. The Colosseum link's own `c_hello` gate (`ColoRun.dataLinkAllowed`)
  follows the same rule for trades and battles; co-op battles (`ColoCoop11`) keep the strict same-randomizer rule.
- SEED CODE in both games' RUN MODES (NEW GAME) and RUN OPTIONS (running save): A copies the code (code version 2,
  `SeedCode.encodeOrre`: seed + switches), PASTE SEED CODE (NEW GAME only) reads a friend's code from the clipboard.
  A Game Boy / DS code is refused in COLOSSEUM / XD (and the other way) with a clear message. XD's NEW GAME now
  keeps the chosen seed.
- GTS: pools were already per family (G/S/C, D/P/Pt + HG/SS, B/W, R/S/E + FR/LG, R/B/Y). New: D/P can't hold
  Platinum's forms (ROTOM appliance, GIRATINA ORIGIN, SHAYMIN SKY; `CompatRules.PLATINUM_FORMS`) - hidden from
  their search, refused on offer, greyed in link trades. Randomizer data: `gts_hello.runSig`; another seed's
  deposits are hidden from the search, an offer across it is refused (`gts_refused` code `seed`), and the client
  refuses such a claimed mail. Deposits are never blocked.
- Place names: interiors get their kind - "Goldenrod City - Pokemon Center", "Pyrite Town - Hotel" (Gen 1/2 map
  ids, Gen 4 header labels PC/FS/GYM, R/S/E shared interior layouts, Colosseum / XD room ids). Gen 5 zones and
  FR/LG layouts carry no kind (plain town name). `PLACES_NO_SUFFIX=1` turns it off. Client-only.
- Hub files to redeploy (onlmods4, on top of onlmods1-3): src/runmodes/SeedCode.lua, src/online/CompatRules.lua,
  src/online/gts/GtsService.lua, src/online/gts/GtsRules.lua, src/colosseum/online/ColoCompat.lua,
  tools/online-hub/selftest_mods.lua.

## SHOW MY LOCATION, FR/LG + B/W interiors, long place names (onlmods5, 2026-12-26)

<!-- onlmods5 -->
- SHOW MY LOCATION (a device setting, `Discord.settings().showLocation`, default ON = the old behaviour): a row in
  the DISCORD menu and in FRIENDS > PRIVACY & GROUP. OFF hides where you are from every audience, on top of the
  existing privacy modes (MY GAME PRIVATE / GROUP ONLY / FRIENDS ONLY still hide it as before):
  - Discord shows "<game> - Playing" (`PlaceNames.hidden`).
  - The Link Hub friends list / PUBLIC GAMES get no place: the game leaves it out and sends `presence.loc = false`;
    the hub drops any place in such a presence (`AccountFriends.list`, `AccountSocial.poll`), so an old or
    modified client can't leak it through the hub.
  - A world (hub or player-hosted): the game says `noloc` in `w_hello` / `w_look`; the world host tells only the
    players on the SAME map where you are (they need it to see you walk) and sends everyone else the map
    `?hidden` (no ghost, PLAYERS says HIDDEN): at join, in rosters, on map changes, when someone leaves your map,
    and when you flip the setting in the world. A player-hosted world's HOST still knows your map (it relays it).
    An old world host ignores `noloc` (shows the place as before) until the hub is redeployed.
- Interior kinds now also for FR/LG (shared layouts 6/7/11/21 house, 8/9 Pokemon Center, 10 Poke Mart) and B/W
  Pokemon Centers (every one plays music 1060; most use matrix 13). Other Gen 5 zones stay plain. Client-only.
- Long names fit: the cartridge world PLAYERS list no longer cuts every place at 14 characters; a row's place is
  shortened the readable way when the row is narrow (`PlaceNames.shorten`: "AZALEA TOWN - PC", then "AZALEA - PC",
  then the town) and never drawn over the name (`WorldUi.fitRow`); the Colosseum PLAYERS list does the same.
- Hub files to redeploy (onlmods5, on top of onlmods1-4): src/online/hub/AccountFriends.lua,
  src/online/hub/AccountSocial.lua, src/online/world/WorldHost.lua, src/online/world/WorldProtocol.lua,
  src/online/world/WorldVis.lua, src/online/world/WorldClient.lua (hub worlds' shared code), tools/online-hub/selftest_mods.lua.

## Two real windows on a loopback official hub (onlmods6, 2026-12-26)

<!-- onlmods6 -->
Checked with the real app (two LOVE windows, `POKEPORT_DRIVER` pressing buttons only) against `tools/online-hub` on
127.0.0.1 (the official-server path: START > LINK > WORLDS > JOIN A WORLD > OFFICIAL SERVER, `OfficialHub` pointed at
loopback in the test only; every other connect was refused by a test guard).
- Gold + Crystal (hub world "crystal"): both in one world, Azalea Town is the same map for both (RoomShare), each sees
  the other walk with a name tag; walk up + A = TRADE / BATTLE / CANCEL, ACCEPT on the other side, the trade screen and
  the full trade animation run; the two mons swap.
- Emerald + Emerald with EMERALD_3DS_VOXEL (3D on): the voxel mod is cosmetic, the gameplay sets match, both see each
  other and the trade invite arrives.
- Randomizer, different seeds (one also a Nuzlocke): both see each other; TRADE says "... plays another randomizer
  seed: trades and battles need the same SEED CODE (OPTIONS, RANDOMIZER)." Fix: that line ran off the bottom of a
  Game Boy screen and closed after 3 s - the walk-up window now grows the box upward to fit
  (`WorldUi.textHeight`), keeps a long line up long enough to read, the cartridge-look frames keep a full tile clear
  above and below the text, and the line no longer uses ">" (missing from the Game Boy font). Client-only: no hub
  redeploy for onlmods6.
- Not done yet: Colosseum + Colosseum+ in two windows; ghost name tags under the 3DS voxel view, and a tag hidden by a
  tall object in front of the ghost.

## Colosseum + Colosseum+ in two real windows, name tags over the scenery (onlmods7, 2026-12-26)

<!-- onlmods7 -->
- Played on a loopback official hub (two real app windows, every socket guarded to 127.0.0.1): KAI (vanilla) and MIA
  (COLOSSEUM+ slot 1) both LINK > OFFICIAL WORLD, Phenac (M1_out): each sees the other walk; MIA's ESPEON given a +
  move (ROCK CLIMB) -> KAI's BATTLE > SINGLE BATTLE / MIA's ACCEPT ends with the reason on both screens (MIA: the move
  named, KAI: "Their ESPEON knows a COLOSSEUM+ move ..."); with it removed, a classic link battle in the 3D scene ran
  turns in lockstep on both machines, then a give-up. PLAYERS on both: KAI / MIA (+) at PHENAC CITY.
- Fix: the 2D link window's message box (`ColoLinkScreens` battle + trade) drew only 3 lines, so the + move refusal lost
  its end and "A: OK"; it now grows upward to `S.MSG_MAX_LINES` (8).
- Fix: Discord's activity for a COLOSSEUM+ run said "Pokemon Colosseum - ..."; now "Pokemon Colosseum+ - Phenac City"
  (`Discord.playing`, the runtime host's `.plus`).
- Fix (all cartridge games, flat field view): another player's name tag / chat bubble / emote / busy mark rode the
  sprite's z-sorted draw, so a taller object in front (Littleroot's moving truck) or the map's top layer (roofs, tree
  tops) hid it. They now draw last in the world pass, over the scenery and under the UI, like the cartridge's own
  overlays (`Presence.beginOverhead / flushOverhead`, three lines in `OverworldController:drawWorld`); tilt billboards,
  free cameras and pipeline mods keep drawing them in place (E3DS has its own `NameTag3D`).
- Client-only: no hub redeploy for onlmods7. Test: tests/online_mods7_test.lua.
