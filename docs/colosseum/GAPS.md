# Pokémon Colosseum (vanilla) — gap audit

Story round 76, 2026-12-19. This audit covers only the vanilla game read from the disc. COLOSSEUM+ content is not part of it.

**How to read the Status column:**
- **PLAYED**: ported and played in the real app.
- **PORTED**: in code, but not played end to end (or untested).
- **RECON**: works, but some part is reconstructed rather than read from the disc.
- **MISSING**: not in the port.
- **BLOCKED**: a player cannot get past it in the port.

**Where the evidence comes from:**
- `rNN` = the story round of that number (PROGRESS / PLAN).
- Run tags (like `r72c`) are scratch `colosseum/rNN` runs.
- `ckpt` = a checkpoint tag.
- `tests/...` = the Lua checks.

Exact disc addresses and formats are in FORMATS.md.

## 1. Front end, boot, options

| Item | Status | Evidence |
|---|---|---|
| Boot logos (Nintendo, Genius Sonority + its jingle as music), the tpc / gs_logo movies | PLAYED | r70 f70d-h (SPEED 1) next to Dolphin's boot movies; front rounds 1-13 |
| Title (word slides, START) | PLAYED | front r2 `Title2`, f70 / f73 runs |
| Top menu (CONTINUE / NEW GAME / Battle Mode / OPTIONS / quit), menu_bg00 backdrop | PLAYED | r70 (ribbon alpha from the material), f71 |
| CONTINUE summary (name, time, snagged, purified row rule, disc band alpha) | PLAYED | r71 `PURIFIED_ROW71`, `SPRITE_ALPHA71`; f71a / f71b |
| NEW GAME name entry (keyboard art, pad / keys / touch) | PLAYED | r60 `front/Name60`, n60a |
| Opening movie (openingdemo THP) | PLAYED | r45 / r60 |
| OPTIONS (message speed, sound, rumble, the + rows) | PLAYED | front r2 `Options2`, f-runs |
| Button remap screen | PORTED | front r13 `Remap13` (a port extra; the game has none) |
| e-Reader counters (Phenac M1_carde_1: native 200 registration, 201 capsule, 202 record screen, 212, scene 0x393) | RECON | r78 `field/Link78` + import piece `CardE78Import` (card_e text, cache 78 pending): the registration talk in code order (15201 / 15202 / 15203 / 15204 / 15208 / 15234 retry / 15235), the information counter (its script menu through native 199: RECORD -> 15207 -> the record screen's 15552, PANEL 15214, ENDLESS 15217, CANCEL 15219). No card can be read: offline lines only. Filmed g78j (placement fixture pc78_s00). **r79: the room is NOT REACHABLE in the USA game** - no interaction row (common_rel 0x147CE4..0x1482CC: only M1_carde_1's own rows name floor 128), no script warp (natives 95 / 125 / 161 / 246 over all 130 scripts) and no floor-table link lead into floor 128; the stadium's doors 6 / 7 are the CHALLENGE doors (needed flag 2487 = fn 7's registration, fn 4's box test on both door fronts starts the four rounds, fn 10 shuts both after it - "enter the STADIUM through the doors to the right or left side", 23450 / 23665). The port's locked door 7 is the game's rule; only the placement fixture reaches the counters |
| GBA link: trade with Ruby / Sapphire (Phenac PC B1 trade desk: natives 199 menu, 123 party count, 235 save, 198 trade scene) | RECON | r78 `field/Link78`: TRADE / INFO / CANCEL menu, the save question + save (235 sets the restart place as the PC), the trade scene's lost-link line 17480, the goodbye; INFO's topics play from the script. Pokémon Box: none. Filmed g78g. **r79** `field/TradeDesk79` (+ two lines Link78): TRADE with a link partner online (a world with another player) opens the port's own trade (the world's trade invite -> ColoLinkScreens.trade / ColoTradeScene; a pick window for two or more players); offline the disc's 17480. Natives 92 / 94 / 128 read (M1_pc_B1 0x41D-0x4EE): not a walk - native 128 = 0x801141D8 stores (this floor, the floor come from, entry 1) at 0x80408378 +0x3C / +0x40 / +0x44 (the place the trade scene's floor hands back to); kept as `f.ret128`. Tests colosseum_round79 (27 checks). **r80 PLAYED with a partner** (two processes, scratch r79/online80 td80e: desk A -> TRADE -> save -> invite -> accept -> SKARMORY <-> ESPEON -> the disc trade scene -> goodbye). r80 fix: the host's trade was not saved while the desk's talk ran (SaveRules43 held it) - `online/ColoRound9.saveShop` saves explicitly (td80g). r81: the trade list's long names no longer run into SHADOW (`ColoUi.list`) |

## 2. Battle Mode (front end)

| Item | Status | Evidence |
|---|---|---|
| COLOSSEUM BATTLE / BATTLE NOW pages, rules, VS card, team pick | PLAYED | front r5-r10 `BattleMode5/6/9`, `Vs10`, `Rules6` |
| BATTLE NOW random teams (foe-first intro order) | PLAYED | r53 `Intro38` order; Dolphin compared in r53. r89 played from the title (scratch r79 run bn89b, real keys): BATTLE NOW -> DOUBLE BATTLE -> the random team (name, six members) -> YES -> VS card -> the member pick (front/Pick12: keys 1-4, both bars fill, "Is this okay?" YES) -> the trainer line, both sides sent out ("Go! SCEPTILE and GRANBULL!") -> the command window. The older r55 driver stalled only on the pick page (it pressed RETURN; the page takes the box keys). **r90 played to a finished battle** (scratch r90 run bn90c, SPEED 1, real keys through the launcher's Play button): 5 turns, won, FLEGAL's line, the WIN / LOSE card, back to the top menu. Found and fixed: Battle Mode gave EXP ("SUICUNE gained 1119 EXP. Points!") - the game's EXP routine 0x802232F4 needs battle flag 0x24 (the kind row's +0x08), which is 0 for Battle Mode's kind 12 (`Battle19.expAllowed90`; Box25Import keeps the byte from the next import). Open: the win line reads "Player defeated FLEGAL!" (no class, no team name) - no Dolphin Battle Mode reference yet |
| Link battle with another console | RECON | ONLINE rounds: the port's own network link instead of the GameCube's |

## 3. Battles

| Item | Status | Evidence |
|---|---|---|
| Battle engine (Gen 3 rules, damage, status, abilities) | PLAYED | rounds 18-50; Mt. Battle's 100 battles r69-r72; story to the credits r45 |
| Trainer AI (the disc's point tables) | PLAYED | rounds 24-25 / 50 (`Battle24AI`, `Battle25AI`); the AI's item reads were still open after r51 |
| Held items | PLAYED | r50 `Held50` (8+ items shown in the app) |
| Snag Machine, catch formula, snag order | PLAYED | rounds 21-45; front r1 `Snag1` |
| Shadow POKéMON: Hyper Mode, heart gauge, Shadow moves, reveal | PLAYED | r44 `Heart44`, r45 Hyper; fx `Hyper3`, `ShadowReveal`. **r90 reveal vs Dolphin** (dolphin2 c56 -> c57 / c58 = TRUDLY's MAKUHITA, frames scratch r90/dol90 r90a / r90b; port fh runs rv90b before / rv90d after, sheets r90/sheets/sbs_r90_reveal_1/2.png): fixed (1) the first-Shadow-battle test is the battle ROW 17 (accessor kind 0x0D), not the kind byte - TRUDLY now gets 0x7729 / 0x772A, not 0x7717; (2) the aura runs UNDER its line and goes at once when the line closes (0x80208404 START / line / STOP 4 or WAIT 2 + REMOVE 3), not before the line, fading; two auras in the first battle with WES's motions between; (3) the sequences are wzx_dark_pokemon_battle / _battle02 (kind 0 / 3), not wzx_dark_pokemon; (4) a switch-in's reveal comes after its send-out line; (5) multi-box battle lines page (BattleText 0x02 / 0x03); the HUD stays hidden under the lines; no aura in the command phase. Left: the reveal's camera shots 1-4 (Dolphin frames WES + the POKéMON close; the port keeps the sequence camera / idle), the smoke's particle look (fx), the speaker reads "RUI:" (Dolphin's save shows "A:"). **r91** (rv91c, sheet r90/sheets/sbs_r91_reveal.png): between battle 17's lines the Shadow POKéMON plays MOVE 1's attack sequence + motion (0x80208750 / 0x802085C4 / 0x80208554, its shot) and WES gets his shot for motions 1 / 2; the smoke is drawn in the 3D pass, depth-tested (fx/AuraDepth91; its colours already matched Dolphin: p50 (44,16,62) vs (43,20,63)); the foe's 0x25 is class + name ("MIROR B.PEON TRUDLY sent out MAKUHITA!", battle/FoeName91). Still: the aura shot's framing (Dolphin closer, from the foe's side), the puffs still cover more of the POKéMON than in Dolphin |
| Double battles | PLAYED | r58-r59 (double hang fixed), Mt. Battle |
| Layout (trainers behind their POKéMON, size classes) | PLAYED | fx r4 `Layout4`, switched on in r54 (bn54c) |
| Battle camera per move, move FX (wzx, particles, beams) | RECON | fx rounds 1-12 and GFX: many effects from the disc, some streams / generators still open (PROGRESS fx rounds). **r93**: left for a Colosseum FX round - Dolphin states past Pyrite can now be built (scratch r90 dol90 py/colram.py: story flags + a floor change; battles still need a trainer met there). The reveal smoke (r93 rv93a trace): anchor = the foe's root on the floor, scale 0.75, puffs +-4 around it in x / z and -3..8.6 in y, so about half sit between the camera and the body; Dolphin shows the body uncovered - the generator's attach / spread is the open part |
| Win / prize money, EXP, level-up, evolution | PLAYED | rounds 18-31 (`Evo30` / `Evo31`), r72 prizes |
| **Battle-win flag table** (606 rows, flags 2910-3585) | PLAYED (r91) | r77: cache 76 `BattleWin77Import` + `field/BattleWin77` (a won field battle sets its flag, 0x8020DAD0); played in r77 (see PROGRESS). The trainer talk's name variable 0x59 (0x8018A21C): wired in r78 (`field/Speaker78`); **r91 played on cache 78** (scratch r79 run w91a from d77a_s20, SPEED 1: DAKIM after battle 214, D4_dome_4 row 1: every line "DAKIM: ..." from code 0x59, GRN ID BADGE given; sheet r90/sheets/sheet_w91a_dakim_name.png) |
| Whiteout | PLAYED | r22 `Field22` (native 161's one-shot place: ported in r22, this row was stale); fix-core 1 `field/FixCore1`: the PC's SAVE sets the restart place to its room (0x80038A0C / native 235 -> state words 5 / 7 / 8), so a loss without 161 goes back to the last PC saved at, not the Outskirt Stand (run wa: M2_police_1F 16 / 15 / 0) |
| Faint -> party choice -> send-out (one battler per slot, the HP box) | PLAYED | fix-core 1 `battle/FixCore1`: the page before the switch event (fh ko_on / ko_off). r80 `battle/KoSpike80`: Spikes hurt the CHOSEN replacement (the page opened on a POKeMON Spikes had already knocked out), a Spikes KO is replaced again / loses; r81: its switch-in ability too (`Weather1` skips the rules' pick). r81: no "Use next POKeMON?" (30013): start.dol has no reference to it (code immediates, u16 / u32 data, room scripts) while 30012 / 30014 are in data tables - the game opens the party page directly, as the port. Tests colosseum_round80 |
| Transform (Gen 3 effect 57: look, types, stats, moves at 5 PP) | PLAYED | fix-core 1 `battle/FixCore1` (fh dit_on: DITTO -> BARBOACH; was "But it failed!" + Ditto hidden) |
| Snag: the ball during the shakes, the target's HP box until the result | PLAYED | fix-core 1 (fh snag_on / snag_off) |
| Multi-turn / stateful move effects (Bide, rampage, Rollout, Fury Cutter, recharge, Uproar, Rage, Counter / Mirror Coat, Focus Punch, Future Sight, Perish Song, Wish, Stockpile, Encore / Disable / Taunt / Torment, Leech Seed, binding moves, Protect / Endure, Destiny Bond, Grudge, Yawn, Spikes) | RECON | fix-core 2 `battle/Turns2`: Gen 3 rules with the disc's lines (the effect scripts not traced byte by byte); tests colosseum_fixcore2; Bide / Solar Beam filmed |

## 4. Field systems

| Item | Status | Evidence |
|---|---|---|
| Walking, run / walk, collision (walls one sphere, front side only) | PLAYED | r58 `Walls58`, r72-r73 (crossing walk-in rows, step 18.5) |
| Step fallback (the highest floor when none is under the limit) | PLAYED (r93) | **r93**: Dolphin state built past Pyrite (K13 + d77a_s20's flags poked + a floor change to M3_out, scratch r90 dol90 py/colram.py; Wes moved by py/wesmove.py): from (-22.47, -5.04, 133.5) +z Wes ends at (-22.5, 41.0, 140.0) - lifted onto the bridge (w93qD, sheet r90/sheets/dol_w93q_step_fallback.png). `Floor72.FALLBACK` ported; the port's fh run fb93_M3_on ends at (-22.47, 41.00, 139.98) (off: refused at z 136). Held back: "no floor at all -> y 0". r73 / r74: held back before |
| Rui following, her arrival spot, her collision | PLAYED | r44 / r60 / r70 (`Partner44`, `Place70`), r74 `Partner74` |
| Doors (come-near, locks by flags, animated) | PLAYED | r23 `Door23`, r64 / r66 / r68, r72 (locked doors stay locked) |
| Room changes, fades, the floor task | PLAYED | r67 |
| Scripts (room + common), cutscenes, scripted walks | PLAYED | rounds 5-60 |
| NPC talk, text, names, speaker codes | PLAYED | r72-r75 talk passes; r78: control code 0x59 = the speaker row's name once its battle-win flag is set (`field/Speaker78`, start.dol 0x8018A1FC; needs the battle-win piece v2, cache 78 pending), else message 0xFA3 = the mark; the U+2031 mark is the game font's SPEECH BUBBLE glyph, drawn (g78d) |
| Field text in fight_common (rest stops, crater) | PLAYED | r72 `FightText72` |
| World map (markers, unlock rule) | PLAYED | worldmap r1, r27, r57 |
| Lifts, the F-DISK / M-DISK / L-DISK rides | PLAYED | r42 / r53 / r69 |
| Treasure boxes | PLAYED | r25 `Box25`; r69 `openbox` |
| Marts, coupon exchange | PLAYED | r17 `FieldShop17`, front r9 `Coupon9` |
| Heal machines and nurses (native 83 / 216) | PLAYED | rounds 21 / 54 / 56 |
| PC: item storage, POKéMON storage, Bill-style boxes, save | PLAYED | rounds 33 / 58 (`Pc33`, `PcSave58`) |
| P*DA: e-mail, strategy memo | PLAYED | rounds 13 / 17 / 27-29 (`Mail27`/`28`/`29`, `Memo2`) |
| P*DA: SNAG LIST (was empty) | PLAYED (r92, layout vs Dolphin r93, same state r94, detail page r95, order / page change r96) | **r96**: the list's ORDER = the save's met order (0x8003CF38 shell-sorts by 0x801EE0BC = section 0xF +0x4A4 + id x 0x18, signed; given at the first meeting by 0x801EE958 / 0x801EE67C from the section's +0 counter; Dolphin K13: MAKUHITA 0, BAYLEEF 1, counter 2 at 0x80423474) - port `st.snag95[id].order` (SnagDetail95.remember, met call only), `SnagList1.rows(..., order)`; old saves without orders = by id. The PAGE CHANGE (0x8003C7C0 states 2 / 4): A = sound row 0x24 + list fade out / page in, B = 0x25 + page out / list in, 0.25 s each (step 0x24(r31) / 0.25), the cursor kept (state 0 never resets +0) - Dolphin snag96a frame dump vs port s96b (sheet r90/sheets/sbs_s96_detail_fade.png; the r95 sheet's "row 1 after B" was the harness opening MAKUHITA). The portrait haze rebuilt to Dolphin's measured cover / colour (builds up over 0.6 s; RECON). **r97**: keys ignored while fading; the text fades, the frames + portrait stay up for the first half (sheet r90/sheets/sbs_s97_detail_fade.png). **r95 the detail page** (`field/SnagDetail95`, A on a row; B back to the list): windows 0x33 / 0x34 with the element callbacks read from start.dol (0x8003AFDC portrait / STATS / ball, 0x8003B2D8 trainer, 0x8003B478 gender, 0x8003B6D0 name, 0x8003AEF0 message). The message is the Shadow row's +0x1E run of the table at r13 - 0x78BC (0x801EE544: the last row whose flag value matches - "No information" / "Encountered in <place>! But SNAG failed!" / "SNAG succeeded in <place>!" / 19 rumour lines; `Shadow22Import` r95 writes `msgs` + the purified flag `pur`, **next import**; older caches use the three flag lines). The place = the floor kept in the SAVE's Shadow record (+0xC, written at met 0x801EE958 / snag 0x801EEB34) -> floor21 `place`; the port keeps `st.snag95` { room, gender } in field_state. Correction: +0x0A is the row's own id (the save record's index), not a place. Dolphin K13 MAKUHITA (snag93d) and BAYLEEF (new snag95b) vs port s95c: same text, ball, gender, trainer, heart line (sheet r90/sheets/sbs_s95_detail.png); met / snag recording played in battle 17 (fh sn95c: room M1_houseA_1F -> MAYOR'S HOUSE). RECON: the portrait's violet haze + sparkles and the Shadow tint (measured), the list order (the game's is the order met, save +0x4A4; the port's by id). **r94**: run s94a in K13's Shadow state (met 1, 2; snagged 1) = Dolphin's two rows, BAYLEEF without a ball; X / Search, the arrows and the knob hidden when the list fits (sheet r90/sheets/sbs_s94_snaglist_k13.png). **r93** Dolphin reference (scratch r90 dol90 snag93b / snag93c from K13_gym_done_outside: START -> P*DA -> Snag List): rows MAKUHITA "MIROR B.PEON TRUDLY" + the purple ball (snagged), BAYLEEF "MYSTERY TROOP VERDE" (met, no ball), yellow text, the cursor = window 0x2E moved per row, no counts line. Port now the same (`SnagList1` M.GAME: font 4, the trainer of the lowest battle holding the Shadow id at its species + level, the cursor window moved, numbers / state words / counts line gone - M.LEGACY = r92's); run s93c, sheet r90/sheets/sbs_s93_snaglist.png. A on a row = the game's detail page (portrait, TRAINER, STATS "Heart closed", "SNAG succeeded in <place>!" - Dolphin snag93d): **not made** (A now does nothing; B leaves). **r92** (scratch r90 run s92a, SPEED 1, keys: field menu -> P*DA -> SNAG LIST from d77a_s20 in D4_dome_4): 19 rows (SNAGGED 19, PURIFIED 5), scrolled; sheet r90/sheets/sheet_s92a_snaglist.png. Seen: the first row keeps a box highlight besides the cursor's; the long names (SUDOWOODO) touch the TRAINER column; the counts line overlaps the title bar's marker. fix-core 2 `field/SnagList1`: the Shadow table's met / snagged flags (0x8003C7C0), purified from the members, old saves rebuilt; OPTIONS SNAG LIST = FULL POKeDEX and COLOSSEUM+ show the dex (Memo2) with Shadow marks |
| Automatic e-mails | PLAYED | r28 `Mail28.autoCheck` |
| Party menu, summary picture, bag, items in the field | PLAYED | rounds 11-17 / 51 |
| Heart gauge, scents, purification by walking / battling | PLAYED | r44-r45 (`Heart44`, `Scent45`) |
| Relic Stone purification (Agate) | PLAYED | r29 `Relic29`, r46 (relic scene) |
| Gifts (native 217: Plusle and others) | PLAYED | rounds 9 / 11 |
| Autosave / save rules, crash-safe save | PLAYED | r43 / r55; fix-core 1: OPTIONS AUTOSAVE (default ON; OFF = only the PC / the game's saves, Colosseum and Colosseum+), run wa |
| The A press talks only from the room loop (native 31) | PLAYED | fix-core 1 `field/FixCore1` (the Phenac peon's second battle, Rui's follow: p4 before / p6 after) |
| Characters' clip rate (0.5 a tick) | PLAYED | fix-core 1 `FieldActor.CLIP_RATE` (0x80185B90 / 0x800EC9DC); fb / fa |
| NEXT GEN on OpenGL ES (phones) | PORTED | fix-core 1 `render/gfx/GfxGuardFc1`: 8-bit scene target on ES, no normal-based pass over an unwritten normal target; played under an ES 3.2 context on desktop (gcfg runs), not on an Android device |
| TVs, the Outskirt Stand TV | PLAYED | video r1, r60; fix-core 1: natives 228 / 138 (the news song ends with the broadcast) |

## 5. Areas and rooms (the story's places)

| Area | Status | Evidence |
|---|---|---|
| Outskirt Stand (shop, truck, TV) | PLAYED | r60 (t60 runs), r72 / r73 sweeps |
| Phenac City (every house, PC + B1, mart, gym, stadium, mayor's scenes) | PLAYED | r55 new-game route, r60 bugs, r72-r74 sweeps + talk pass |
| Phenac Stadium challenge | PLAYED | r55 c55b / c55d; **r80** r80b / r80d at SPEED 1 from c55c_s05: registration, door 7, battles 37-40, champion, cash, prize (the prize line printed "a 306!": native 132 code 0x2D is now the item NAME, `field/FieldScene8` -> "a TM18!"). The challenge needs value 2464 (CAIL's win in Pyrite, M2_out fn 7, only while 2523 is set and 2570 clear): a save past that point gets "the current challenge has already started" - the game's rule. CONTINUE clears the registration (fn 2 clears 2487), as the game |
| Pyrite Town (police, guild, windmill, fortune teller, hotel, building 1F-4F, cave) | PLAYED | r29-r31, r57, r72-r74 sweeps + talk pass; the building door is locked until flag 1034 (r72). r80: door 15 from 4 saves at different story points (p57a_s01 / c55b_s09 / f66a_s12 shut and not enterable; f66a_s17 opens and enters), each before and after the world map - right. The user's "shown open but not enterable" was COLOSSEUM+'s E2 cell buildings beside it (fixed r80: bk_pyrite door panel, hm/DoorShut80) |
| Pyrite Colosseum challenge | PLAYED | r48 / r49 (`Round48Import`, presentation) |
| Agate Village (villagers since cache 75, houses, shrine, Relic, cave) | PLAYED | r74 (12 villagers), r29 / r46, r73-r75 sweeps. **r95 vs Dolphin** (colram state w93a, Wes at entry 0 (-127.7, 0, 171.4); port real app g95a from t83b_s18 at the same spot, SPEED 1; sheet r90/sheets/sbs_r95_gaps_rooms.png): the room, bridge and cliffs match; **open**: the port's camera is nearer and lower (Dolphin sees the whole bridge and the lawn's villager), and the stream reads as blue with white net lines where Dolphin's is a smooth grey-blue flow. **r96 read** (scratch r90 py/cman96.lua, cloud95.lua M3_out): the stream = materials 4 / 5 / 6 (one geometry three times, texture 1, XLU 0x60006011 ALPHA_BOTH; 4 has ALPHAMAP NONE, 5 / 6 ALPHAMAP 3 at material alpha 178) + 7 (untextured blue, alpha 77); the .cman scrolls 4 / 6 by 1 and 5 by 2 (u and v) per 299 frames - the scroll is there. Tried: texel alpha off for XLU ALPHAMAP-NONE parts (TexAlpha / GfxLayers gxlNoTexA) - no visible change in the real app (g96a), reverted. Still open (the layers' TEV / blend), and the camera |
| Pyrite cave (M2_cave_1F_1) | PLAYED (r95 compare) | r95: Dolphin w93cave vs the port at the same spot (4.8, 0, -87.1): same camera, walls, rails, floor (sheet r90/sheets/sbs_r95_gaps_rooms.png) |
| Realgam Tower 1F / 2F rooms vs Dolphin | PLAYED (r95 compare) | r95: new Dolphin state w95t1f (colram warp 114, entry 0) and w93t2f vs the port's real app at the same spots (g95t1 from l85a_s03, g95t2 from e83a_s01, SPEED 1): 1F's stair, rails, fountains, lamps and camera match; 2F's lift and stairs match, the port's camera a little farther back. The NPC sets differ only by story state (Dolphin = K13 + d77a_s20's flags) |
| Mt. Battle D2_cloud_1 (the cloud layer under the walkway) | PLAYED (r95 compare) | r95: XD's `CmdlMesh.OPAQUE_ALPHA` is RIGHT for the low-alpha region: it is material 7 (the room's main geometry, render mode 0x2012 = ALPHA_MAT, PE type 0 = no blend, not XLU) - the GX ignores its vertex alpha, there is no "blend with vertex alpha" bit to exempt (ALPHA_VTX 0x4000 / ALPHA_BOTH 0x6000 only feed the TEV alpha, which only an XLU / blended or alpha-tested part uses). With the camera turned to Dolphin w93cloud's view (fh cl95, harness yaw -0.6) the port with OPAQUE_ALPHA shows the light cloud below the walkway as Dolphin; without it a black void (sheet r90/sheets/sbs_cl95_cloud.png). No CmdlMesh change. **Open**: in the field harness (FieldApp, no launcher) the camera here looks straight across the walkway (Dolphin: diagonal from behind) - not yet checked in the real app (no checkpoint in this room); the turntable's red Cipher mark (materials 9 / 10, additive red, PE ONE/ONE) is missing in the port. **r96 correction** (scratch r90 py/mark96.lua): materials 9 / 10 are NOT the turntable's mark - their geometry is a vertical 53 x 38 quad set at x 1399..1453, y 153..191, z -974..-964 (beside the room's set-1 prop at 1426, 167, -964: a far sign / light), sampling one texel (uv 0.378..0.385); Dolphin's mark is flat (255, 0, 0) over the grey top (an additive red over grey would read pink), so it is a texture layer / TEV stage of the turntable's own material (a second or third TObj: GfxLayers / "third TObjs not drawn"). Not found yet |
| Shadow lab (D1, garage, train) | PLAYED | rounds 30-40 |
| The Under (four walk areas: main street, hotel deck, the south, house A's street; subway, Deep Colosseum entrance) | PLAYED | r75 (u75a-e), rounds 31-33 |
| Under Colosseum challenge | PLAYED | r67 / r69 |
| Snagem Hideout (S2) | PLAYED | rounds 41 / 69 |
| Realgam Tower: domes 1-11 (story) | PLAYED | r41-r42 (d41h, d42a-f), r75 d75a |
| Realgam Tower 1F / 2F, Realgam Colosseum (NASCOUR, EVICE), ending | PLAYED | r42-r47; story to the credits r45-r47. **r84 (soft-lock fixed)**: the 2F cabin to the casino is the common script's function 12 row with METHOD 2 (come near, the swept sphere); its trigger plane (collision object 11, slot 3, plane 2) stands on the cabin's glass wall (object 4, slot 2, z -32.1). field/Round42 hands it on as a warp (near42) and since r69 / r72 every method-1 warp fired on a crossing only (Cross69) - never on a plane that stands on a wall. The game's wall test (0x8010F320 -> 0x8010EFE4: slot 2 for characters, an object skipped when its state bit 0 is set, 0x8010C7BC / 0x8010C844 = native 118) and its walk-into test (0x8018EBCC -> 0x801101B4 after the wall push) read; the story toggles object 11 (fn 2 hides it before the cabin scene, fn 7 shows it at GONZAP's scene; a fresh load shows it). The game cannot save in D4_tower_2F (no PC); the port's autosave can, and CONTINUE there now works: e84h (k47e_s58, SPEED 1) cabin -> D4_casino_colo -> EVICE won (16 turns) -> credits -> save question -> native 95 -> S1_shop_1F. `field/Cross69` (one line), tests colosseum_round84 r85-r88: the tower's three come-near lifts (the only method-2 function-12 rows on the disc) played; field/Lift86 fires them on any move that touches them (0x8011163C, no arm). Riding 2F -> 1F and turning straight back: Rui backs into the 1F lift's doorway (Partner44, 0x8012DB94) and Wes's 4.0 sphere cannot reach the plane - by the disc's rules, **unverified vs Dolphin** (walking away first works) |
| Realgam dome 9 → tower door (door 130) | PLAYED | r77 k77a (post-game, SPEED 1, no fixture): the four ID badges are used from the bag at the four wall slots (planes 1 / 3 / 2 / 0: items 534 / 535 / 536 / 533 -> fns 9 / 10 / 11 / 8 set 2532 / 2533 / 2534 / 2763; the last one sets 2764). Door 130 opens and Wes walks into D4_tower_1F_1. No port change was needed: native 17 + `field/Link23` already handled it. The r76 search missed it because the setters are those item functions, not a panel |
| Realgam dome 9 slot balls (XLU room parts behind the opaque slot plates) | PLAYED | r77 (user report "see-through Poké Balls"): fixed by `render/XluPass77` (the room's translucent parts are drawn after the props and actors). Filmed rb77b / rb77c / k77a |

## 6. Ending, credits, post-game

| Item | Status | Evidence |
|---|---|---|
| Ending scenes, staffroll movie | PLAYED | r45-r48 (`Ending45`/`46`/`48`) |
| Post-game CONTINUE (flag 1143 / 1144) | PLAYED | rounds 47 / 71 |
| Mt. Battle: 100 battles, area coupons, rest stops, teleport question | PLAYED | r69-r72 (battles 220-319), r72k3 |
| HO-OH gift (code 0x800886D0 at CONTINUE) | PLAYED (r92, fixture save) | **r92** (scratch r90 run ho92b, SPEED 1, real keys: title -> CONTINUE -> YES on the fixture r73fx_s00 = every Shadow purified + 1144, the party full): HO-OH full screen, 17594 "To celebrate your mastery...", 17595 "HO-OH was transferred to the PC!", then the save's room (Mt. Battle final); HoOh73 stats eligible 1 given 1 pc 1; sheet r90/sheets/sheet_ho92b_hooh.png. No real all-purified save exists to play it without the fixture. r78: "motion 161" is kind-4 sequence 161 = `wzx_present_00`, a camera + light set with no records; `HoOh78Import` (cache 78 pending) + `field/HoOh78` draw the model full screen through that camera (f78a, fixture r73fx_s00). The model keeps its own idle clip |
| Re-challenge, the counter's area choice | PLAYED | r82: every room change asked by a script (native 125 / 95) ends the room's script threads at once, as the game's 0x800FF58C (-> 0x800F7274 on each script task of the floor: state 4) - the port kept them running through the fade, so D2_pc_1F's main loop (fn 16 under 3535) cleared 3564 that fn 18 had just set (ield/Warp82; FieldScene8 / Warp24 one line each). Pre-r82 saves stuck at 2500 without 3564 are repaired on load / at the scripted warp. Played at SPEED 1 from the 100-win save (m81b_s03): welcome back 21310 (2500 / 3564 cleared) -> counter 21257 -> new challenge 21262 / 21266 -> Rui 21246 -> fn 18 (2611, 3564 set and kept) -> valley 21416 -> battle 220 won (m82b / m82c). The game's NEW / RESUME menu row picked was the first (new) |
| Realgam post-game domes (DAKIM rematch, ...) | PLAYED | r75 d75b (domes 1-9) |
| Deep Colosseum / D-DISK chain (flag 2683) | BLOCKED | r69-r71: 2683 has no setter on the disc; waits on the user's post-game card save |

## 7. Data the importer does not keep (known)

| Item | Status | Evidence |
|---|---|---|
| Room REL character tables with trailing bytes | PLAYED | r74 (M3_out), cache 75 |
| 0x18-row box tables with trailing bytes (M1_out 14 rows, M2_enter_1F_2 3 rows) | PORTED | r77 cache 76: `RoomRel.boxRows` (stored as `marks`, still read by nothing) |
| Battle-win flag table | PORTED | r77 cache 76 (section 3) |
| Room sets with no animation that a script hides / shows with native 114 (D4_out set 2 = the stolen GEAR, S2_building_1F_2 set 7; S1_out set 1 only shown) | PORTED, needs the next import | fixcore2 round 2: `models/SetHide114` (import: `rec.sets114`, own materials; field: native 114 hides them). A cache imported before it keeps the gear visible |

## Summary

- **PLAYED:** most of the vanilla game, from boot to the post-game Mt. Battle.
- **BLOCKED:** 1 item.
  - **The Deep Colosseum chain** (flag 2683).
- r77: the dome 9 → tower door is PLAYED (badges at the slots), the battle-win table and the box tables are PORTED (cache 76).
- fix-core 2 (2026-12-22): the multi-turn / stateful move effects (battle/Turns2), the SNAG LIST (field/SnagList1).
- fix-core 1 (2026-12-21, the user's play reports): the whiteout place (PC save), the peon's second battle (A from the room loop), the KO choice, Transform, the snag ball / box, the news song, AUTOSAVE option, the clip rate, NEXT GEN on OpenGL ES (PROGRESS "Fix-core 1").
- r78: the speaker's name (code 0x59) and the speech-bubble mark, the HO-OH camera (sequence 161) are in; the e-Reader counters and the GBA trade desk play the game's own offline lines (RECON); cache 78 pending for their three import pieces (battle-win v2 rows, colosseum_hooh78, card_e text). Saves made before r77 have no battle-win flags: their beaten trainers still show the mark.
- **MISSING:** none of the round-76 list (the e-Reader and the GBA trade are RECON now; the online trade is not wired to the desk).
- **RECON:** 4 items.
  - The e-Reader counters, the GBA trade desk (no hardware: the offline lines).
  - Move FX / camera parts (r78: not compared - no Dolphin state past Pyrite on D:; the fx workstream's).
  - The step fallback. (r93: checked in Dolphin and ported - see its row.)
  - The online link in place of the GameCube link.
- The message box marks: DONE r78 (the speech-bubble glyph); the HO-OH scene's camera: DONE r78.
- **r79 sweep (RECON / MISSING / STUB rows; no MISSING or STUB rows were left):**
  - e-Reader counters: stay RECON, and are UNREACHABLE in the USA game (no row / script / floor link into floor
    128; the stadium's doors 6 / 7 are the challenge doors). Native 200's state machine (0x801C89F8, a jump table on
    the link poll 0x8007AB10, states 0-0x13) was opened but its offline state not traced - moot while the room is
    unreachable.
  - GBA trade desk: stays RECON (the port's online link stands in for the cable) - now wired to the online trade
    (`field/TradeDesk79`); natives 92 / 94 / 128 read and ported (128 = the return place).
  - Link battle with another console: RECON by design (the port's own network link).
  - Move FX / battle camera: the fx / UIFX workstreams' (not this round's files).
  - Multi-turn move effects (`battle/Turns2`): the effect scripts are not traced byte by byte - left (fix-core's).
  - Step fallback: the rule IS read from code (0x8018E9B4: the highest floor below the raised point + 10, else the
    highest, else y 0); it stays held back because it would lift Wes 35-46 onto ledges in D4_tower_2F / M3_out and
    no Dolphin state reaches those rooms (states end at Pyrite, K17).
  - A static native-coverage scan (scratch r79 py/natcov79.py: natives the 130 scripts call vs handler-looking
    definitions) was started; it is rough (named constants are missed) and was not finished in the app.
