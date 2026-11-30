-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 100: what happens after Agahnim 2 falls (Ganon's Tower room 0x0D),
-- ported from the GBA (zelda3 names as a guide only; the GBA's code and
-- tables win). Every number below is a code address; the values (tables,
-- immediates, literals) are read from the player's ROM at import.
--
-- 1. PHANTOM GANON (Sprite_C9 with anim_clock 1, 0x080EE7D4; spawned by
--    Agahnim's ai 8 at delay 1 through 0x080DB5C4: flags2 2, ignore
--    projectiles 2, anim_clock 1, oam flags 0). ai 0 rises: PhantomGanon_Draw
--    (0x080EF050: 8 pieces of 0x08178AE0 by gfx), Sprite_MoveY, every 32nd
--    frame (subtype2 & 0x1F) y speed - 1; at 0xFC the GBA calls
--    SpawnBossPoof (0x08100840: sprite 0xCE at x + 16, y + 40, sound 0x29)
--    TWICE (the SNES once, 20 px higher); at 0xFB ai 1, delay 0xFF, y speed
--    0xFC. ai 1 is the bat (GanonBat_Draw 0x080EF024: 2 pieces of
--    0x08178AB0): gfx = 0x08178AA8[frame >> 2 & 3]; while delay < 0xD0 the
--    y speed swings by 0x08178AA4[head_dir & 1] to 0x08178AAE (head_dir + 1)
--    and the x speed by the same steps to 0x08178AAC (D + 1, sound 0x64 at
--    x speed 0); with delay it flies at its speed + the projection (speed
--    5) towards (link_x & 0xFF00 | 0x78, link_y & 0xFF00 | 0x50); at delay
--    0 it moves and its x speed climbs to 0x40 (y speed - 1 each). When
--    Sprite_PrepOamCoord pauses it (off screen) the bat is gone and
--    dung_savegame_state_bits |= 0x8000 (the room's boss bit: here
--    progress.bossBeaten[room]).
-- 2. RoomTag_Agahnim (tag 0x38, the tag table 0x08152AC4 -> 0x0807B650):
--    save_ow_event_info[0x5B] (0x020022DB) without 0x20 and the boss bit
--    0x8000 -> dung_hdr_tag[0] = 0, PrepareDungeonExitFromBossFight
--    (0x08075804): SaveDungeonKeys, the bit 0x8000, the room's quadrants
--    kept, kDungeonExit_From / _To (0x0814DB0C / 0x0814DB18, 12 rooms):
--    room 0x0D -> module 0x18, overworld_map_state 0.
-- 3. MODULE 0x18, GANON EMERGES (0x0806B3D8: Sprite_Main, the state table
--    0x0814C9F8 by +0xA4C, LinkOam_Main):
--    0 CallForDuckIndoors (the bird comes into the room), SaveDungeonKeys,
--      Link immobilized; 1 until the bird has carried Link off (submodule
--      0x0A): overworld screen 0x5B, outdoors; 2 the screen fades out (the
--      GBA's palette fade 0x08069F08: 4 per colour step a frame); 3
--      FluteMenu_LoadSelectedScreen with bird spot 9 (the GBA's landing
--      table 0x150B18, Flute.lua) and the Dark World song (the GBA's 0x0E);
--      4 the area's map; 5 the fade in (0x08069FF4); then the boss bits
--      cleared, Sprite_SpawnBatCrashCutscene (0x0810BB04), Link faces down,
--      0x80 frames for state 7; 6 waits for the bat; 7 counts the 0x80
--      frames; 8 BirdTravel_Finish_Doit: the bird brings Link in.
--    Sprite_BatCrash (sprite 0x37 subtype2 1, 0x0810B7E4) from (0x7CC,
--    0x632): flaps (gfx + 1 & 3 every 0x0817CBB8[D] frames, sound 0x69),
--    BG offset 0x0817CBB4[aux3 & 1] while aux3 runs; state 0 steers past
--    the waypoints 0x0817CBD0 / 0x0817CBD8 (y speed +-1 every 8th frame
--    towards the waypoint's y, x speed + 1 every 16th; past the 3rd: aux1
--    0xD0, state 1); state 1 x speed - 1 every 4th frame, then sound 0x2C,
--    D + 1, the dive from (0x7E8, 0x5E0) at y speed 0x40 for 0x2D frames;
--    state 2 at aux1 9 the debris (0x0810BBB0: 30 garnishes 0x13 from
--    0x0817CC00.., 8x8 char 0xAC, gravity 3) and CreatePyramidHole
--    (0x0808ECAC: map16 0xE3F.. on the 3x3 at 0x3BC, and the GBA's two
--    extra rows at 0x53C / 0x5BC; sounds 0x4A / 0x2D / 0x78; 0x020022DB
--    |= 0x20); then 0x60 frames and state 3 ends it (overworld_map_state +
--    1). RetreatBat_Draw: the pointer / count tables 0x0817CD08 / 0x0817CD58
--    by D * 4 + gfx, oam flags 1.
--
-- OURS: the boss poof is Blind's poof since r109 (Poof109; the death puff
-- without its tables); the bird
-- indoors is Bird34's picture over the room (its palette row is the room's);
-- the fades are a black veil stepped like the GBA's colour fades (8
-- frames); the BG offset of the bat crash is applied to the whole view
-- (sprites too); the GBA's state-5 window / blend registers (0x514 / 0x518)
-- and the scroll copies of states 4 / 8 are not ported; the GBA's state 8
-- also writes room 0x20 to the dungeon room index (not used by the port);
-- the panned sounds play without pan.

local bit = require("bit")
local band, bor, rshift, lshift = bit.band, bit.bor, bit.rshift, bit.lshift

local M = { NAME = "ganon100" }

-- code sites (GBA addresses): literal pools (ldr) and immediates (movs / cmp)
M.LIT = {
  phGfx = 0x080EE834, phStep = 0x080EE8BE, phTgtY = 0x080EE8CA, phTgtX = 0x080EE908,
  phDmd = 0x080EF068, batDmd = 0x080EF036,
  tagEvent = 0x0807B652, exitFrom = 0x0807582A, exitTo = 0x08075838, modTable = 0x0806B46E,
  bcShake = 0x0810B824, bcDelay = 0x0810B874, bcWayX = 0x0810B8D2, bcWayY = 0x0810B964,
  bcPtrs = 0x0810BE02, bcCounts = 0x0810BE0A,
  dbX = 0x0810BBC6, dbY = 0x0810BBDC, dbXv = 0x0810BBE8, dbYv = 0x0810BBF4,
  hTile0 = 0x0808ECC0, hPos1 = 0x0808ECC6, hRow2 = 0x0808ECE2, hRow3 = 0x0808ECFE,
  hRow4 = 0x0808ED1A, hTile4 = 0x0808ED1E, hRow5 = 0x0808ED3C, hTile5 = 0x0808ED40, hTile5c = 0x0808ED58,
  hEvent = 0x0808ED7C,
}
M.IMM = {
  phAnim = 0x080DB5F8, phMask = 0x080EE9E0, phPoofAt = 0x080EE9F8, phBatAt = 0x080EEA0A,
  phBatDelay = 0x080EEA1A, phBatYv = 0x080EEA1E, phSwing = 0x080EE8A4, phXcap = 0x080EE862,
  phTx = 0x080EE920, phTy = 0x080EE928, phSpeed = 0x080EE946, phSfx = 0x080EE902,
  phDmdN = 0x080EF06C, batDmdN = 0x080EF03A,
  poofSfx = 0x08100848, poofX = 0x08100862, poofY = 0x08100884, poofDelay = 0x081008BA,
  tagMask = 0x0807B656, tagBit = 0x0807B66A,
  exitN = 0x08075824, exitRoom = 0x080758EC, exitModule = 0x080758F4,
  m18Sub = 0x0806B2E6, m18Area = 0x0806B2F0, m18Spot = 0x0806C298, m18Music = 0x0806C2A6,
  m18Face = 0x0806B356, m18Delay = 0x0806B376,
  bcX = 0x0810BB5A, bcXh = 0x0810BB64, bcY = 0x0810BB6E, bcYh = 0x0810BB78, bcFlap = 0x0810B866,
  bcAux0 = 0x0810B90E, bcSfx1 = 0x0810BA3E, bcDx = 0x0810BA56, bcDxh = 0x0810BA60, bcDy = 0x0810BA6A,
  bcDyh = 0x0810BA74, bcDyv = 0x0810BA86, bcAux1 = 0x0810BA8A, bcAux2 = 0x0810BACE, bcHoleAt = 0x0810BAE0,
  dbN = 0x0810BBBC, dbXo = 0x0810BCB0, dbYo = 0x0810BCC0, dbSfx1 = 0x0810BC42, dbSfx2 = 0x0810BC4A,
  gChar = 0x080CE17E, gFlags = 0x080CE178, gGrav = 0x080CE110,
  hPos0 = 0x0808ECB0, hTile1 = 0x0808ECCA, hSfx1 = 0x0808ED64, hSfx2 = 0x0808ED6C, hSfx3 = 0x0808ED74,
  hEvBit = 0x0808ED80, hAdd5 = 0x0808ED4C,
  hOff4a = 0x0808ED22, hOff4b = 0x0808ED2C, hOff4c = 0x0808ED36,
  hOff5a = 0x0808ED44, hOff5b = 0x0808ED52, hOff5c = 0x0808ED5E,
}
M.TAG = 0x38
M.EVENTS = 0x02002280   -- save_ow_event_info on the GBA (the event bytes above are this + area)

local function off(a) return a - 0x08000000 end
local function lit(rom, a)
  local o = off(a)
  local h = rom:u16(o)
  if band(h, 0xF800) ~= 0x4800 then return nil end
  return rom:u32(band(o + 4, bit.bnot(3)) + band(h, 0xFF) * 4)
end
-- movs / cmp / adds / subs rN, #imm8 (001xx nnn iiiiiiii) -> imm, op
local function imm(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xE000) ~= 0x2000 then return nil end
  return band(h, 0xFF), rshift(h, 11)
end
-- movs rN, #imm then lsls rN, rN, #s
local function immShift(rom, a)
  local v, op = imm(rom, a)
  local h = rom:u16(off(a) + 2)
  if not v or op ~= 4 or band(h, 0xF800) ~= 0 then return nil end
  return lshift(v, band(rshift(h, 6), 0x1F))
end
M.lit, M.imm, M.immShift = lit, imm, immShift
local function i8(v) v = band(v, 0xFF); return v >= 128 and v - 256 or v end
local function bytes(rom, a, n) local t = {} for i = 1, n do t[i] = rom:u8(off(a) + i - 1) end return t end
local function words(rom, a, n) local t = {} for i = 1, n do t[i] = rom:u16(off(a) + (i - 1) * 2) end return t end
local function dmd(rom, a, n)
  local t = {}
  for i = 0, n - 1 do
    local p = off(a) + i * 8
    local x, y = rom:u16(p), rom:u16(p + 2)
    t[i + 1] = { x >= 0x8000 and x - 0x10000 or x, y >= 0x8000 and y - 0x10000 or y, rom:u8(p + 4), rom:u8(p + 5), rom:u8(p + 7) }
  end
  return t
end

function M.extract(rom, R, check)
  if not rom then return {} end
  local L, I = M.LIT, M.IMM
  local t = { ph = {}, bc = {}, db = {}, hole = {}, m18 = {}, exit = {}, sfx = {} }
  local function iv(k) return (imm(rom, I[k])) end
  local ok = true
  local function need(v) if v == nil then ok = false end return v end
  -- Phantom Ganon
  local ph = t.ph
  ph.anim, ph.mask, ph.poofAt, ph.batAt = need(iv("phAnim")), need(iv("phMask")), need(iv("phPoofAt")), need(iv("phBatAt"))
  ph.batDelay, ph.batYv, ph.swing, ph.xcap = need(iv("phBatDelay")), need(iv("phBatYv")), need(iv("phSwing")), need(iv("phXcap"))
  ph.tx, ph.ty, ph.speed = need(iv("phTx")), need(iv("phTy")), need(iv("phSpeed"))
  local a = need(lit(rom, L.phGfx)); if a then ph.gfx = bytes(rom, a, 4) end
  a = need(lit(rom, L.phStep)); if a then ph.step = bytes(rom, a, 2) end
  a = need(lit(rom, L.phTgtY)); if a then ph.tgtY = bytes(rom, a, 2) end
  a = need(lit(rom, L.phTgtX)); if a then ph.tgtX = bytes(rom, a, 2) end
  local n1, n2 = need(iv("phDmdN")), need(iv("batDmdN"))
  a = need(lit(rom, L.phDmd)); if a and n1 then ph.dmd, ph.dmdN = dmd(rom, a, n1 * 2), n1 end
  a = need(lit(rom, L.batDmd)); if a and n2 then ph.batDmd, ph.batN = dmd(rom, a, n2 * 3), n2 end
  t.sfx.phantom = need(iv("phSfx"))
  t.sfx.poof = need(iv("poofSfx"))
  ph.poofX, ph.poofY, ph.poofDelay = need(iv("poofX")), need(iv("poofY")), need(iv("poofDelay"))
  -- the tag and the exit
  local ev = need(lit(rom, L.tagEvent))
  t.tagArea = ev and ev - M.EVENTS
  t.tagMask = need(iv("tagMask"))
  t.bossBit = lshift(need(iv("tagBit")) or 0, 8)
  local en = need(iv("exitN"))
  local fa, ta = need(lit(rom, L.exitFrom)), need(lit(rom, L.exitTo))
  if en and fa and ta then t.exit.from, t.exit.to = bytes(rom, fa, en), bytes(rom, ta, en) end
  t.exit.room, t.exit.module = need(iv("exitRoom")), need(iv("exitModule"))
  -- module 0x18
  local m = t.m18
  m.sub, m.area, m.spot, m.music = need(iv("m18Sub")), need(iv("m18Area")), need(iv("m18Spot")), need(iv("m18Music"))
  m.face, m.delay = need(iv("m18Face")), need(iv("m18Delay"))
  -- the bat crash
  local bc = t.bc
  bc.x = bor(need(iv("bcX")) or 0, lshift(need(iv("bcXh")) or 0, 8))
  bc.y = bor(need(iv("bcY")) or 0, lshift(need(iv("bcYh")) or 0, 8))
  bc.dx = bor(need(iv("bcDx")) or 0, lshift(need(iv("bcDxh")) or 0, 8))
  bc.dy = bor(need(iv("bcDy")) or 0, lshift(need(iv("bcDyh")) or 0, 8))
  bc.aux0, bc.dyv, bc.aux1, bc.aux2, bc.holeAt = need(iv("bcAux0")), need(iv("bcDyv")), need(iv("bcAux1")), need(iv("bcAux2")), need(iv("bcHoleAt"))
  t.sfx.flap, t.sfx.dive = need(iv("bcFlap")), need(iv("bcSfx1"))
  a = need(lit(rom, L.bcShake)); if a then bc.shake = words(rom, a, 2) end
  a = need(lit(rom, L.bcDelay)); if a then bc.delays = bytes(rom, a, 5) end
  a = need(lit(rom, L.bcWayX)); if a then bc.wayX = words(rom, a, 4) end
  a = need(lit(rom, L.bcWayY)); if a then bc.wayY = words(rom, a, 4) end
  local pa, ca = need(lit(rom, L.bcPtrs)), need(lit(rom, L.bcCounts))
  if pa and ca then
    local first
    bc.ptr, bc.count = {}, bytes(rom, ca, 20)
    for i = 1, 20 do
      bc.ptr[i] = rom:u32(off(pa) + (i - 1) * 4)
      first = first and math.min(first, bc.ptr[i]) or bc.ptr[i]
    end
    local last = 0
    for i = 1, 20 do
      bc.ptr[i] = (bc.ptr[i] - first) / 8
      last = math.max(last, bc.ptr[i] + bc.count[i])
    end
    bc.dmd = dmd(rom, first, last)
  end
  -- the debris
  local db = t.db
  db.n = (need(iv("dbN")) or 0) + 1
  for _, k in ipairs({ "X", "Y", "Xv", "Yv" }) do
    a = need(lit(rom, L["db" .. k])); if a then db[k] = bytes(rom, a, db.n) end
  end
  db.xo, db.yo = need(iv("dbXo")), need(iv("dbYo"))
  db.char, db.flags, db.grav = need(iv("gChar")), need(iv("gFlags")), need(iv("gGrav"))
  t.sfx.debris1, t.sfx.debris2 = need(iv("dbSfx1")), need(iv("dbSfx2"))
  -- CreatePyramidHole: (byte position, map16) pairs in the GBA's order
  local h = t.hole
  local p0, t0 = immShift(rom, I.hPos0), lit(rom, L.hTile0)
  local p1, t1 = lit(rom, L.hPos1), immShift(rom, I.hTile1)
  local r2, r3 = lit(rom, L.hRow2), lit(rom, L.hRow3)
  local r4, t4, r5, t5, t5c = lit(rom, L.hRow4), lit(rom, L.hTile4), lit(rom, L.hRow5), lit(rom, L.hTile5), lit(rom, L.hTile5c)
  local add5 = iv("hAdd5")
  if p0 and t0 and p1 and t1 and r2 and r3 and r4 and t4 and r5 and t5 and t5c and add5 then
    h.list = {}
    local function put(p, tile) h.list[#h.list + 1] = { p, rshift(tile, 2) } end
    put(p0, t0)
    local tile = t1
    put(p1, tile); tile = tile + 4
    put(p1 + 2, tile); tile = tile + 4
    for _, row in ipairs({ r2, r3 }) do
      for k = 0, 2 do put(row + k * 2, tile); tile = tile + 4 end
    end
    for _, k in ipairs({ "hOff4a", "hOff4b", "hOff4c" }) do put(r4 + (iv(k) or 0), t4) end
    put(r5 + (iv("hOff5a") or 0), t5)
    put(r5 + (iv("hOff5b") or 0), t5 + add5)
    put(r5 + (iv("hOff5c") or 0), t5c)
    h.map16 = {}
    if R and R.map16 then
      for _, e in ipairs(h.list) do
        local o = R.map16 + e[2] * 8
        h.map16[e[2]] = { rom:u16(o), rom:u16(o + 2), rom:u16(o + 4), rom:u16(o + 6) }
      end
    end
  else ok = false end
  local he = lit(rom, L.hEvent)
  t.holeArea = he and he - M.EVENTS
  t.holeBit = iv("hEvBit")
  t.sfx.hole = { iv("hSfx1"), iv("hSfx2"), iv("hSfx3") }
  -- shape checks (no expected cartridge values: the cross-checks the code implies)
  ok = ok and t.tagArea == t.holeArea and t.tagMask == t.holeBit and m.area == t.tagArea
       and ph.dmd ~= nil and ph.batDmd ~= nil and bc.dmd ~= nil and h.list ~= nil and #h.list == 15
       and t.exit.from ~= nil and t.exit.room ~= nil
  if ok then
    local found = false
    for i, r in ipairs(t.exit.from) do if r == t.exit.room then found = t.exit.to[i] == r end end
    ok = found
  end
  if check then check(ok, "ganon100: Phantom Ganon, RoomTag_Agahnim, module 0x18, the bat crash and the pyramid hole") end
  if not ok then return {} end
  return t
end

local function tabs(game) local t = game and game.data and game.data.t and game.data.t.ganon100 return t and t.ph and t or nil end
M.tabs = tabs

local function sfx(game, id, name)
  if id then pcall(require("src.zelda.alttp.Sfx").start, game, id, name) end
end

-- ------------------------------------------------------------ the events
local function events(game)
  game.progress.owEvents = game.progress.owEvents or {}
  return game.progress.owEvents
end
function M.holeOpen(game, t)
  t = t or tabs(game)
  return t ~= nil and band(events(game)[tostring(t.holeArea)] or 0, t.holeBit) ~= 0
end

-- ------------------------------------------------------------ Phantom Ganon
function M.spawnPhantom(actors, ag)
  local Gn = require("src.zelda.alttp.Ganon")
  local D = require("src.zelda.alttp.Dungeons26")
  Gn._part = { anim = tabs(actors.game).ph.anim, ganon = ag }
  local ok, p = pcall(D.spawn, actors, 0xC9, ag.x, ag.y, ag.lower)
  Gn._part = nil
  if not ok or not p then return nil end
  p.phantom100, p.ai, p.vx, p.vy, p.sub2, p.gfx, p.D, p.hd, p.oamF = true, 0, 0, 0, 0, 0, 0, 0, 0
  p.noTouch, p.untouchable = true, true
  actors.game.phantoms100 = (actors.game.phantoms100 or 0) + 1
  return p
end

local function poof(game, p, t)
  local E = require("src.zelda.alttp.Effects")
  -- r109: Blind's poof (sprite 0xCE, A 1), as SpawnBossPoof spawns it (Poof109); else the death puff
  local P9 = require("src.zelda.alttp.Poof109")
  if not P9.boss(game, p.x + t.ph.poofX, p.y + t.ph.poofY, p.lower, t.ph.poofDelay) then
    pcall(E.death, game, { type = 0x00, x = p.x + t.ph.poofX, y = p.y + t.ph.poofY, z = 0, lower = p.lower })
  end
  sfx(game, t.sfx.poof, "poof100")
  game.poofs100 = (game.poofs100 or 0) + 1
end

-- one frame of the phantom (timers already counted); returns nothing
function M.phantomFrame(actors, p, lk)
  local game = actors.game
  local t = tabs(game)
  local ph = t.ph
  local H = require("src.zelda.alttp.Palace")._h
  if (p.ai or 0) == 0 then
    -- Sprite_MoveY, then every 32nd frame the climb speeds up
    local vx = p.vx; p.vx = 0; H.moveXY(p); p.vx = vx
    p.sub2 = band((p.sub2 or 0) + 1, 0xFF)
    if band(p.sub2, ph.mask) == 0 then
      p.vy = i8(p.vy - 1)
      local u = band(p.vy, 0xFF)
      if u == ph.poofAt then poof(game, p, t); poof(game, p, t)
      elseif u == ph.batAt then
        p.ai, p.delay, p.vy = 1, ph.batDelay, i8(ph.batYv)
        game.phantomBat100 = (game.phantomBat100 or 0) + 1
      end
    end
    return
  end
  p.gfx = ph.gfx[band(rshift(band(game.frame or 0, 0xFF), 2), 3) + 1]
  if (p.delay or 0) ~= 0 then
    if p.delay <= ph.swing then
      local j = band(p.hd or 0, 1)
      p.vy = i8(p.vy + i8(ph.step[j + 1]))
      if band(p.vy, 0xFF) == ph.tgtY[j + 1] then p.hd = (p.hd or 0) + 1 end
      j = band(p.D or 0, 1)
      p.vx = i8(p.vx + i8(ph.step[j + 1]))
      if band(p.vx, 0xFF) == 0 then sfx(game, t.sfx.phantom, "phantom100") end
      if band(p.vx, 0xFF) == ph.tgtX[j + 1] then p.D = (p.D or 0) + 1 end
    end
    local A = require("src.zelda.alttp.Actors")
    local tx = bor(band(lk.x, 0xFF00), ph.tx)
    local ty = bor(band(lk.y, 0xFF00), ph.ty)
    local px, py = A.project(p.x, p.y, tx, ty, ph.speed)
    local vx, vy = p.vx, p.vy
    p.vx, p.vy = i8(vx + px), i8(vy + py)
    H.moveXY(p)
    p.vx, p.vy = vx, vy
  else
    H.moveXY(p)
    if band(p.vx, 0xFF) ~= ph.xcap then p.vx, p.vy = i8(p.vx + 1), i8(p.vy - 1) end
  end
end

-- the bat leaves the screen: gone, and the room's boss bit (0x8000)
function M.phantomGone(game, p)
  p.dead, p.phantomGone100 = true, true
  local room = game.interior and game.interior.room
  if room then
    game.progress.bossBeaten = game.progress.bossBeaten or {}
    game.progress.bossBeaten[room] = true
  end
  game.phantomGone100 = (game.phantomGone100 or 0) + 1
end

-- Sprite_PrepOamCoord's off-screen test (Pause97's numbers; a headless game: the same margins)
function M.offscreen(game, p, cx, cy)
  local P = require("src.zelda.alttp.Pause97")
  local T = P.tabs(game)
  if T and T.margin and T.span then return P.offscreen(T, p, cx, cy) end
  return band(p.x - cx + 0x40, 0xFFFF) > 0x16F or band(p.y - (p.z or 0) - cy + 0x40, 0xFFFF) > 0x16F
end

function M.drawPhantom(spr, p, x, y, game)
  local t = tabs(game)
  if not t then return false end
  local ph = t.ph
  local f = p.oamF or 0
  if (p.ai or 0) == 0 then
    spr:drawDmd(p, ph.dmd, (p.gfx or 0) * ph.dmdN, ph.dmdN, x, y, f)
  else
    spr:drawDmd(p, ph.batDmd, (p.gfx or 0) * ph.batN, ph.batN, x, y, f)
  end
  return true
end

-- ------------------------------------------------------------ the tag / the exit
-- RoomTag_Agahnim: true when it fired (PrepareDungeonExitFromBossFight)
function M.tagAgahnim(game, inside)
  local t = tabs(game)
  if not t or M.holeOpen(game, t) then return false end
  local room = inside.room
  local p = game.progress
  if not (p.bossBeaten and p.bossBeaten[room]) then return false end
  M.exitFromBoss(game, room)
  return true
end

function M.exitFromBoss(game, room)
  local t = tabs(game)
  local p = game.progress
  if game.syncKeys then pcall(game.syncKeys, game) end          -- SaveDungeonKeys
  p.bossBeaten = p.bossBeaten or {}
  p.bossBeaten[room] = true                                      -- dung_savegame_state_bits |= 0x8000
  local to
  for i, r in ipairs(t.exit.from) do if r == band(room, 0xFF) then to = t.exit.to[i] end end
  if to == t.exit.room then
    p.agahnim2 = true
    game.ganon100 = { st = 0, t = 0, bright = 31 }
    game.ganonEmerges100 = (game.ganonEmerges100 or 0) + 1
    return true
  end
  return false
end

-- ------------------------------------------------------------ the bat crash
function M.spawnBat(game)
  local bc = tabs(game).bc
  game.bat100 = { x = bc.x, y = bc.y, fx = 0, fy = 0, vx = 0, vy = 0, A = 0, D = 0, ai = 0, gfx = 0,
                  delay = 0, aux1 = 0, aux3 = 0 }
  return game.bat100
end

local function wayStep(game, b, bc)
  local fc = band(game.frame or 0, 0xFF)
  if band(fc, 7) == 0 then
    local wy = bc.wayY[(b.A or 0) + 1] or 0
    b.vy = i8(b.vy + ((wy >= b.y) and 1 or -1))
  end
  if band(fc, 15) == 0 then b.vx = i8(b.vx + 1) end
end

-- CreatePyramidHole
function M.makeHole(game, quiet)
  local t = tabs(game)
  local h = t.hole
  local idx = game.data.roomIdx
  if idx and idx.map16 then
    for k, v in pairs(h.map16 or {}) do if not idx.map16[k] then idx.map16[k] = v end end
  end
  if not (game.area and game.area.parent == t.holeArea and game.link.world == "dw") then return false end
  local x0, y0 = game.area.x, game.area.y
  for _, e in ipairs(h.list) do
    local pos = e[1]
    game:owSetMap16(x0 + (pos % 128) / 2 * 16, y0 + math.floor(pos / 128) * 16, e[2])
  end
  if not quiet then
    local ev = events(game)
    ev[tostring(t.holeArea)] = bor(ev[tostring(t.holeArea)] or 0, t.holeBit)
    for _, id in ipairs(t.sfx.hole) do sfx(game, id, "hole100") end
    game.holes100 = (game.holes100 or 0) + 1
  end
  return true
end

local function spawnDebris(game)
  local t = tabs(game)
  local db = t.db
  sfx(game, t.sfx.debris1, "debris100"); sfx(game, t.sfx.debris2, "debris100")
  game.debris100 = game.debris100 or {}
  local Drops = require("src.zelda.alttp.Drops")
  for j = db.n, 1, -1 do
    local r = 0
    pcall(function() r = Drops.rng(game:dropRng()) end)
    game.debris100[#game.debris100 + 1] = {
      x = band(db.X[j] - db.xo, 0xFF) * 256, y = band(db.Y[j] + db.yo, 0xFF) * 256,
      vx = i8(db.Xv[j]), vy = i8(db.Yv[j]), n = band(r, 31) + 48 }
  end
end

local function debrisFrame(game, cx, cy)
  local db = tabs(game).db
  local keep = {}
  for _, d in ipairs(game.debris100 or {}) do
    d.y = band(d.y + d.vy * 16, 0xFFFF)
    d.x = band(d.x + d.vx * 16, 0xFFFF)
    d.vy = i8(d.vy + db.grav)
    d.n = d.n - 1
    local sx, sy = band(rshift(d.x, 8) - cx, 0xFF), band(rshift(d.y, 8) - cy, 0xFF)
    if d.n > 0 and sx < 248 and sy < 240 then d.sx, d.sy = sx, sy; keep[#keep + 1] = d end
  end
  game.debris100 = keep
end

-- one frame of Sprite_BatCrash; returns true when it is done (state 3 over)
function M.batFrame(game)
  local b = game.bat100
  if not b then return true end
  local t = tabs(game)
  local bc = t.bc
  for _, k in ipairs({ "delay", "aux1", "aux3" }) do if b[k] > 0 then b[k] = b[k] - 1 end end
  require("src.zelda.alttp.Palace")._h.moveXY(b)
  b.shake = 0
  if b.aux3 ~= 0 then
    local v = bc.shake[band(b.aux3, 1) + 1]
    b.shake = v >= 0x8000 and v - 0x10000 or v
  end
  if b.delay == 0 then
    b.gfx = band(b.gfx + 1, 3)
    if b.gfx == 0 and b.ai <= 1 then sfx(game, t.sfx.flap, "flap100") end
    b.delay = bc.delays[b.D + 1] or 0
  end
  if b.ai == 0 then
    if bc.wayX[b.A + 1] < b.x then
      if b.A * 2 > 3 then b.ai, b.aux1 = 1, bc.aux0 end
      b.A, b.D = b.A + 1, b.D + 1
    end
    wayStep(game, b, bc)
  elseif b.ai == 1 then
    if b.aux1 ~= 0 then
      if band(band(game.frame or 0, 0xFF), 3) == 0 then b.vx = i8(b.vx - 1) end
      wayStep(game, b, bc)
    else
      b.ai = 2
      sfx(game, t.sfx.dive, "dive100")
      b.D = b.D + 1
      b.x, b.y, b.fx, b.fy = bc.dx, bc.dy, 0, 0
      b.vx, b.vy, b.aux1 = 0, i8(bc.dyv), bc.aux1
    end
  elseif b.ai == 2 then
    if b.aux1 == 0 then b.vy, b.aux1, b.ai = 0, bc.aux2, 3 end
    if b.aux1 == bc.holeAt then
      spawnDebris(game)
      b.aux3 = 32
      M.makeHole(game)
    end
  elseif b.ai == 3 then
    if b.aux1 == 0 then game.bat100 = nil return true end
  end
  return false
end

function M.drawBat(game, spr, cx, cy)
  local b = game.bat100
  local t = tabs(game)
  if b and spr then
    local bc = t.bc
    local j = band(b.D * 4 + b.gfx, 0xFF) + 1
    local first, n = bc.ptr[j], bc.count[j]
    if first and n then spr:drawDmd(b, bc.dmd, first, n, b.x - cx, b.y - cy, 1) end
  end
  if spr and game.debris100 then
    local db = t.db
    for _, d in ipairs(game.debris100) do
      if d.sx then
        local f = bor(band(lshift(band(game.frame or 0, 0xFF), 3), 0xC0), db.flags)
        spr:oam(d.sx, d.sy, db.char, f, 0)
      end
    end
  end
end

-- ------------------------------------------------------------ module 0x18
local STUB = { isDown = function() return false end, wasPressed = function() return false end }
M.STUB = STUB

-- FluteMenu_LoadSelectedScreen with the bird spot (the GBA's landing table)
local function loadPyramid(game, m)
  local t = tabs(game)
  local fl = game.data.t and game.data.t.flute
  local e = fl and fl.land and fl.land[t.m18.spot + 1]
  if not e then return false end
  local lk = game.link
  if game.dropCarry then pcall(game.dropCarry, game) end
  lk.world, lk.x, lk.y, lk.facing = "dw", e[5], e[4], 2   -- words +8 / +6 (Flute.land, r100)
  lk.z, lk.moving, lk.steps = 0, false, 0
  game.state = "play"
  game.interior, game.roomImages, game.roomScroll, game.roomGlide = nil, nil, nil, nil
  game.owActors, game.oweState, game.drops = nil, nil, nil
  game.area = game.ow:area(game:screen())
  game.cam = game:cameraFor(game.area)
  if game.music and game.music.playId then pcall(game.music.playId, game.music, t.m18.music) end
  game.lastBirdSpot = t.m18.spot
  return true
end

-- one frame of the module: runs the game's own update with no input (Sprite_Main /
-- LinkOam keep running), then the state's step
-- outdoors (states 3..8) only Sprite_Main and LinkOam_Main run: no Link_Main
-- (no movement, no pit under the landing spot)
local function outdoorFrame(game)
  game.frame = (game.frame or 0) + 1
  pcall(require("src.zelda.alttp.Effects").update, game)
  pcall(require("src.zelda.alttp.AnimTiles").tick, game.frame)
  if game.music and game.music.update then pcall(game.music.update, game.music) end
  if game.updateOwActors then pcall(game.updateOwActors, game) end
  if game.area and game.cameraFor then game.cam = game:cameraFor(game.area) end
end
M.outdoorFrame = outdoorFrame

function M.moduleFrame(game, upd0, dt)
  local m = game.ganon100
  local t = tabs(game)
  if m.st >= 3 and game.state == "play" then
    outdoorFrame(game)
  else
    local inp = game.input
    game.input = STUB
    local ok, err = pcall(upd0, game, dt)
    game.input = inp
    if not ok then error(err, 0) end
  end
  if game.ganon100 ~= m then return end
  m.t = m.t + 1
  local B = require("src.zelda.alttp.Bird34")
  if m.st == 0 then
    -- CallForDuckIndoors (the bird over the room, Bird34's take-off)
    local cam = game.cam
    if game.interior and game.interior.camera then
      local cx, cy = game.interior:camera(game.link.x, game.link.y, 240, 160)
      game.cam = { x = cx, y = cy }
    end
    if B.T(game) then B.spawn(game, false) end
    game.cam = cam
    m.st = 1
  elseif m.st == 1 then
    local r
    if game.bird34 then
      local cam = game.cam
      if game.interior and game.interior.camera then
        local cx, cy = game.interior:camera(game.link.x, game.link.y, 240, 160)
        game.cam = { x = cx, y = cy }
      end
      r = B.frame(game)
      game.cam = cam
    else
      r = "menu"
    end
    if r == "menu" or r == "gone" then m.st = 2; m.hide = true end
  elseif m.st == 2 then
    m.bright = math.max(0, m.bright - 4)
    if m.bright == 0 then m.st = 3 end
  elseif m.st == 3 then
    loadPyramid(game, m)
    m.st = 4
  elseif m.st == 4 then
    m.st = 5
  elseif m.st == 5 then
    m.bright = math.min(31, m.bright + 4)
    if m.bright == 31 then
      M.spawnBat(game)
      game.link.facing = t.m18.face
      m.st, m.wait = 6, t.m18.delay
    end
  elseif m.st == 6 then
    if M.batFrame(game) then m.st = 7 end
  elseif m.st == 7 then
    m.wait = m.wait - 1
    if m.wait <= 0 then m.st = 8 end
  elseif m.st == 8 then
    -- BirdTravel_Finish_Doit: the bird brings Link in
    m.hide = nil
    game.ganon100 = nil
    game.ganonEmerged100 = true
    if B.T(game) and game.cam then B.spawn(game, true) end
  end
  if game.debris100 and game.cam then debrisFrame(game, game.cam.x, game.cam.y) end
end

-- ------------------------------------------------------------ install
function M.install(G)
  if G.ganon100Installed then return end
  G.ganon100Installed = true
  local Gn = require("src.zelda.alttp.Ganon")
  -- Phantom Ganon runs here (Ganon.lua's 0xC9 parts are its trident / bats)
  local gu0, gd0, gs0 = Gn.update, Gn.draw, Gn.swordImmune
  function Gn.update(self, a, lk)
    if a.phantom100 then
      if tabs(self.game) then M.phantomFrame(self, a, lk) end
      return
    end
    return gu0(self, a, lk)
  end
  function Gn.draw(spr, a, x, y, frame, game)
    if a.phantom100 then return M.drawPhantom(spr, a, x, y, game or a.game) end
    return gd0(spr, a, x, y, frame, game)
  end
  function Gn.swordImmune(a, how)
    if a.phantom100 then return true end
    return gs0(a, how)
  end
  -- Agahnim's ai 8 at delay 1: Sprite_SpawnPhantomGanon (Agahnim.lua sets
  -- game.phantomGanon there; the sprite is spawned here)
  local Ag = require("src.zelda.alttp.Agahnim")
  local au0 = Ag.update
  if au0 then
    function Ag.update(self, a, lk)
      local r = au0(self, a, lk)
      if a.type == 0x7A and not a.clone and a.dark and a.ai == 8 and a.delay == 1 and not a.phantom100Spawned
         and tabs(self.game) then
        a.phantom100Spawned = true
        M.spawnPhantom(self, a)
      end
      return r
    end
  end
  -- the bat off screen (the prep's sprite_pause): gone + the boss bit
  local A = require("src.zelda.alttp.Actors")
  local pz0 = A.pause97
  function A:pause97(a, cx, cy)
    if a.phantom100 then
      if not M.offscreen(self.game, a, cx, cy) then return false end
      require("src.zelda.alttp.Pause97").tick(a)
      if (a.ai or 0) ~= 0 then M.phantomGone(self.game, a) end
      return true
    end
    if pz0 then return pz0(self, a, cx, cy) end
    return false
  end
  -- RoomTag_Agahnim (tag 0x38)
  local Pm = require("src.zelda.alttp.Palace")
  local rt0 = Pm.roomTags
  function Pm.roomTags(self, lk)
    rt0(self, lk)
    local inside, game = self.inside, self.game
    if not (inside and tabs(game)) or game.ganon100 then return end
    local hdr = inside.hdr or {}
    inside.mem.tagDone = inside.mem.tagDone or {}
    for slot, tag in ipairs({ hdr[6] or 0, hdr[7] or 0 }) do
      if tag == M.TAG and not inside.mem.tagDone[slot] and M.tagAgahnim(game, inside) then
        inside.mem.tagDone[slot] = true
        return
      end
    end
  end
  -- the module, the hole kept on the map
  local upd0 = G.update
  function G:update(dt)
    if self.ganon100 and tabs(self) then return M.moduleFrame(self, upd0, dt) end
    local r = upd0(self, dt)
    if self.state == "play" and self.area and self.link and self.link.world == "dw" and tabs(self) then
      local t = tabs(self)
      if self.area.parent == t.holeArea and self.hole100Area ~= self.area and M.holeOpen(self, t) then
        self.hole100Area = self.area
        M.makeHole(self, true)
      elseif self.area.parent ~= t.holeArea then
        self.hole100Area = nil
      end
    end
    return r
  end
  -- Link hidden from the take-off until the bird brings him
  local dl0 = G.drawLink
  function G:drawLink(lk, tint)
    if lk == self.link and self.ganon100 and self.ganon100.hide and not self.bird34Pose then return end
    return dl0(self, lk, tint)
  end
  -- the bird indoors, the bat and its debris (sprite layer)
  local xf0 = G.drawCrossfade
  function G:drawCrossfade()
    if xf0 then xf0(self) end
    if not tabs(self) then return end
    if self.state == "room" and self.bird34 and self.ganon100 and self.cam then
      require("src.zelda.alttp.Bird34").draw(self, self:shadowSprites(), self.cam.x, self.cam.y)
    end
    if self.state == "play" and (self.bat100 or self.debris100) and self.cam then
      M.drawBat(self, self:shadowSprites(), self.cam.x, self.cam.y)
    end
  end
  -- the fades (a black veil)
  local dr0 = G.draw
  function G:draw()
    local r = dr0(self)
    local m = self.ganon100
    if m and (m.bright or 31) < 31 and not self.headless then
      love.graphics.setColor(0, 0, 0, 1 - m.bright / 31)
      love.graphics.rectangle("fill", -4096, -4096, 8192, 8192)
      love.graphics.setColor(1, 1, 1, 1)
    end
    return r
  end
  -- the bat's BG offset (bg1_y_offset)
  local E = require("src.zelda.alttp.Effects")
  local so0 = E.shakeOffset
  function E.shakeOffset(game)
    local sx, sy = so0(game)
    local b = game.bat100
    if b and b.shake and b.shake ~= 0 then sy = sy + b.shake end
    return sx, sy
  end
end

return M
