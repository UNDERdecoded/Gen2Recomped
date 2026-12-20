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
| e-Reader card menu (carde_menu, scene 0x393) | MISSING | front r1 imports its art; 0x80034FB4 / 0x80033278 not ported; whether the USA top menu offers it is not read |
| GBA link: trade with Ruby / Sapphire, Pokémon Box | MISSING | no GBA link; the port's online link (ONLINE rounds) replaces it |

## 2. Battle Mode (front end)

| Item | Status | Evidence |
|---|---|---|
| COLOSSEUM BATTLE / BATTLE NOW pages, rules, VS card, team pick | PLAYED | front r5-r10 `BattleMode5/6/9`, `Vs10`, `Rules6` |
| BATTLE NOW random teams (foe-first intro order) | PORTED | r53 `Intro38` order; Dolphin compared in r53 |
| Link battle with another console | RECON | ONLINE rounds: the port's own network link instead of the GameCube's |

## 3. Battles

| Item | Status | Evidence |
|---|---|---|
| Battle engine (Gen 3 rules, damage, status, abilities) | PLAYED | rounds 18-50; Mt. Battle's 100 battles r69-r72; story to the credits r45 |
| Trainer AI (the disc's point tables) | PLAYED | rounds 24-25 / 50 (`Battle24AI`, `Battle25AI`); the AI's item reads were still open after r51 |
| Held items | PLAYED | r50 `Held50` (8+ items shown in the app) |
| Snag Machine, catch formula, snag order | PLAYED | rounds 21-45; front r1 `Snag1` |
| Shadow POKéMON: Hyper Mode, heart gauge, Shadow moves, reveal | PLAYED | r44 `Heart44`, r45 Hyper; fx `Hyper3`, `ShadowReveal` |
| Double battles | PLAYED | r58-r59 (double hang fixed), Mt. Battle |
| Layout (trainers behind their POKéMON, size classes) | PLAYED | fx r4 `Layout4`, switched on in r54 (bn54c) |
| Battle camera per move, move FX (wzx, particles, beams) | RECON | fx rounds 1-12 and GFX: many effects from the disc, some streams / generators still open (PROGRESS fx rounds) |
| Win / prize money, EXP, level-up, evolution | PLAYED | rounds 18-31 (`Evo30` / `Evo31`), r72 prizes |
| **Battle-win flag table** (606 rows, flags 2910-3585) | PORTED | r77: cache 76 `BattleWin77Import` + `field/BattleWin77` (a won field battle sets its flag, 0x8020DAD0); played in r77 (see PROGRESS). The trainer talk's name variable 0x59 (0x8018A21C) not wired |
| Whiteout | PORTED | r22 `Field22`; native 161's warp not ported (r21) |

## 4. Field systems

| Item | Status | Evidence |
|---|---|---|
| Walking, run / walk, collision (walls one sphere, front side only) | PLAYED | r58 `Walls58`, r72-r73 (crossing walk-in rows, step 18.5) |
| Step fallback (the highest floor when none is under the limit) | RECON | r73 / r74: held back (2 rooms affected); Dolphin check not made |
| Rui following, her arrival spot, her collision | PLAYED | r44 / r60 / r70 (`Partner44`, `Place70`), r74 `Partner74` |
| Doors (come-near, locks by flags, animated) | PLAYED | r23 `Door23`, r64 / r66 / r68, r72 (locked doors stay locked) |
| Room changes, fades, the floor task | PLAYED | r67 |
| Scripts (room + common), cutscenes, scripted walks | PLAYED | rounds 5-60 |
| NPC talk, text, names, speaker codes | PLAYED | r72-r75 talk passes (Phenac, Pyrite, Agate, the Under, Realgam) |
| Field text in fight_common (rest stops, crater) | PLAYED | r72 `FightText72` |
| World map (markers, unlock rule) | PLAYED | worldmap r1, r27, r57 |
| Lifts, the F-DISK / M-DISK / L-DISK rides | PLAYED | r42 / r53 / r69 |
| Treasure boxes | PLAYED | r25 `Box25`; r69 `openbox` |
| Marts, coupon exchange | PLAYED | r17 `FieldShop17`, front r9 `Coupon9` |
| Heal machines and nurses (native 83 / 216) | PLAYED | rounds 21 / 54 / 56 |
| PC: item storage, POKéMON storage, Bill-style boxes, save | PLAYED | rounds 33 / 58 (`Pc33`, `PcSave58`) |
| P*DA: e-mail, snag list, strategy memo | PLAYED | rounds 13 / 17 / 27-29 (`Mail27`/`28`/`29`, `Memo2`) |
| Automatic e-mails | PLAYED | r28 `Mail28.autoCheck` |
| Party menu, summary picture, bag, items in the field | PLAYED | rounds 11-17 / 51 |
| Heart gauge, scents, purification by walking / battling | PLAYED | r44-r45 (`Heart44`, `Scent45`) |
| Relic Stone purification (Agate) | PLAYED | r29 `Relic29`, r46 (relic scene) |
| Gifts (native 217: Plusle and others) | PLAYED | rounds 9 / 11 |
| Autosave / save rules, crash-safe save | PLAYED | r43 / r55 |
| TVs, the Outskirt Stand TV | PLAYED | video r1, r60 |

## 5. Areas and rooms (the story's places)

| Area | Status | Evidence |
|---|---|---|
| Outskirt Stand (shop, truck, TV) | PLAYED | r60 (t60 runs), r72 / r73 sweeps |
| Phenac City (every house, PC + B1, mart, gym, stadium, mayor's scenes) | PLAYED | r55 new-game route, r60 bugs, r72-r74 sweeps + talk pass |
| Phenac Stadium challenge | PLAYED | r55 c55b / c55d |
| Pyrite Town (police, guild, windmill, fortune teller, hotel, building 1F-4F, cave) | PLAYED | r29-r31, r57, r72-r74 sweeps + talk pass; the building door is locked until flag 1034 (r72) |
| Pyrite Colosseum challenge | PLAYED | r48 / r49 (`Round48Import`, presentation) |
| Agate Village (villagers since cache 75, houses, shrine, Relic, cave) | PLAYED | r74 (12 villagers), r29 / r46, r73-r75 sweeps |
| Shadow lab (D1, garage, train) | PLAYED | rounds 30-40 |
| The Under (four walk areas: main street, hotel deck, the south, house A's street; subway, Deep Colosseum entrance) | PLAYED | r75 (u75a-e), rounds 31-33 |
| Under Colosseum challenge | PLAYED | r67 / r69 |
| Snagem Hideout (S2) | PLAYED | rounds 41 / 69 |
| Realgam Tower: domes 1-11 (story) | PLAYED | r41-r42 (d41h, d42a-f), r75 d75a |
| Realgam Tower 1F / 2F, Realgam Colosseum (NASCOUR, EVICE), ending | PLAYED | r42-r47; story to the credits r45-r47 |
| Realgam dome 9 → tower door (door 130) | PLAYED | r77 k77a (post-game, SPEED 1, no fixture): the four ID badges are used from the bag at the four wall slots (planes 1 / 3 / 2 / 0: items 534 / 535 / 536 / 533 -> fns 9 / 10 / 11 / 8 set 2532 / 2533 / 2534 / 2763; the last one sets 2764). Door 130 opens and Wes walks into D4_tower_1F_1. No port change was needed: native 17 + `field/Link23` already handled it. The r76 search missed it because the setters are those item functions, not a panel |
| Realgam dome 9 slot balls (XLU room parts behind the opaque slot plates) | PLAYED | r77 (user report "see-through Poké Balls"): fixed by `render/XluPass77` (the room's translucent parts are drawn after the props and actors). Filmed rb77b / rb77c / k77a |

## 6. Ending, credits, post-game

| Item | Status | Evidence |
|---|---|---|
| Ending scenes, staffroll movie | PLAYED | r45-r48 (`Ending45`/`46`/`48`) |
| Post-game CONTINUE (flag 1143 / 1144) | PLAYED | rounds 47 / 71 |
| Mt. Battle: 100 battles, area coupons, rest stops, teleport question | PLAYED | r69-r72 (battles 220-319), r72k3 |
| HO-OH gift (code 0x800886D0 at CONTINUE) | RECON | r73 / r74: the conditions are from code and the scene was played with a fixture (f74b). The model's motion 161 / camera were not read |
| Re-challenge, the counter's area choice | PORTED | r73 (read; not played) |
| Realgam post-game domes (DAKIM rematch, ...) | PLAYED | r75 d75b (domes 1-9) |
| Deep Colosseum / D-DISK chain (flag 2683) | BLOCKED | r69-r71: 2683 has no setter on the disc; waits on the user's post-game card save |

## 7. Data the importer does not keep (known)

| Item | Status | Evidence |
|---|---|---|
| Room REL character tables with trailing bytes | PLAYED | r74 (M3_out), cache 75 |
| 0x18-row box tables with trailing bytes (M1_out 14 rows, M2_enter_1F_2 3 rows) | PORTED | r77 cache 76: `RoomRel.boxRows` (stored as `marks`, still read by nothing) |
| Battle-win flag table | PORTED | r77 cache 76 (section 3) |

## Summary

- **PLAYED:** most of the vanilla game, from boot to the post-game Mt. Battle.
- **BLOCKED:** 1 item.
  - **The Deep Colosseum chain** (flag 2683).
- r77: the dome 9 → tower door is PLAYED (badges at the slots), the battle-win table and the box tables are PORTED (cache 76).
- **MISSING:** 3 items.
  - The e-Reader menu.
  - GBA link / trade.
  - Native 161's whiteout warp.
- **RECON:** 5 items.
  - Move FX / camera parts.
  - The step fallback.
  - The HO-OH scene's motion / camera.
  - The online link in place of the GameCube link.
  - The message box marks.
