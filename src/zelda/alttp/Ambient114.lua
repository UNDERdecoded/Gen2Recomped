-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 114: THE REST OF THE AMBIENT WRITERS (+0xA3E, Ambient113's state)
-- and the sounds / music requests that go with them, traced with the r114
-- kit. r113's labels "medallion / Link-state rumbles" and "the tagalong's
-- writes" were wrong: those writers are the entrance animations and the item
-- receipt ancilla.
--
--   The Light World flute boy (sprite 0x2E subtype 0, FluteKid_Human,
--     0x080D21AC; Games31 ports him): drawn on screen (+0xF82 = the draw's
--     off-screen bits +0x961 | +0x965 == 0), his latch +0xF72 clear and no
--     music request pending (+0xA3C == 0xFFFF): +0xA3E = the tune (`movs r0,
--     #7` 0x080D2210), the latch = 11 (0x080D2214), the music lowered
--     (+0xA3C = the literal 0xFFF2 at 0x080D2218). When his 176-frame hold
--     ends (0x080D2314: the delay +0xFC2 at 0 -> state + 1): +0xA3E = 0xFF
--     (0x080D2380), his sound (`movs r1, #0x4c` 0x080D2386, sprite pan), the
--     music back up (0xFFF3, 0x080D2390). Nothing else ends the tune; a
--     scroll out of area 0x2A keeps it (LoadOverlays2 only writes the rain).
--   The stump kid (0x2E subtype 1, Dark World 0x6A; Flute.lua): state 3
--     with the flute held and played (0x080D23D4): state 4, the music
--     lowered (0xFFF2 0x080D240E), the tune (`movs r0, #0x4b` 0x080D2412,
--     play-by-id); each dance step past the third (`cmp r0, #2` 0x080D246E)
--     plays 0x4C (0x080D2474); the end (gfx < 0): the music back (0xFFF3
--     0x080D2496).
--   Link's flute (LinkItem_Flute, 0x080A296C): countdown 0x80 (0x080A29D4);
--     its sound (`movs r0, #0x2e` 0x080A2ABE, Ancilla_Sfx2_Near) unless the
--     weathervane blew up this press (r6 + 1, 0x080A2A6A); the vane spot is
--     area 0x18 (`cmp r0, #0x18` 0x080A2A2A), (y - 0x760) <= 0x58 (the
--     literal -0x760 at 0x080A2A34, `cmp r0, #0x58` 0x080A2A40), 0x1CE < x
--     <= 0x22F (`movs r0, #0xe7; lsls #1` 0x080A2A4C, `adds r0, #0x61`
--     0x080A2A54). The port had the SNES's y < 0x7E0.
--   The Mire's entrance (Overworld_AnimateEntrance table 0x08153B80; the
--     port's OwEvents stages): case 1/2 (0x0808DE04) at counter 0x10 (`cmp
--     r0, #0x10` 0x0808DE18) the rumble (`movs r0, #5` 0x0808DE2A); at 0x48
--     the boom: sounds 0x29 / 0x58 (0x0808DE42 / 0x0808DE4A; cases 3 / 4 the
--     same at 0x0808DF42 / 4A, 0x0808E04E / 56); case 5 (0x0808F340): at
--     0x80 (0x0808F352) OverworldEntrance_PlayJingle (0x0808D788: sound
--     0x7B) and +0xA3E = 0xFF (0x0808F35E).
--   Ganon's Tower: the crystals' ancilla 0x43 starts id 2 once its four
--     crystals are out (`movs r1, #2` 0x08124CD6) and 0xFF when they are done
--     (0x08124FAE); the entrance routine's own writes (the rumble at 0x0808E688,
--     0xFF at 0x0808EBF4, the wind and music 0x0F at 0x0808EC86 / 0x0808EC8E)
--     are recorded frame by frame from Gt88's run of the routine at import.
--   Module 0x15 (the warp to the pyramid after Agahnim): 0x0806C124 shows
--     message 0x38 (`movs r0, #0x38` 0x0806C136) and counts +0x9E8 = 0x18
--     (0x0806C154) frames, then the wind (0x0806B0D6); when the text is done
--     (0x0806B0F0) 0xFF (0x0806B112) and without the Moon Pearl (the literal
--     0x0200233B, inventory byte 0x3B) message 0x39 (0x0806B11E). The port
--     had neither message.
--   Ganon (0xD6) state 16, landing (0x08109060): the delay 0x60 (0x0810907C),
--     the rumble (0x08109084) and sound 0x29 (`movs r1, #0x29` 0x0810908A,
--     sprite pan); at the delay's last frame 0xFF (0x081090F0).
--   The item receipt (Ancilla22_ItemReceipt, 0x081183E4): message 0x73 (the
--     Master Sword's; `cmp r2, #0x73` 0x081187E2) -> the wind (0x081187EA);
--     its end for item 1 -> 0xFF (0x081184CC) and music 7 (0x081184D4).
--   The bat crash's debris (0x0810BC40, after sounds 0x78 / 0x6D): 0xFF
--     (0x0810BC58).
--
-- OURS: the off-screen test is the actor's screen spot in 0..255 (the GBA's
-- OAM off-screen bits); the stump kid's tune is a sound start (the
-- cartridge's play-by-id 0x4B); the crystals' id 2 runs for the port's
-- crystal phase (its timer only); the Mire's tail counts from the port's
-- last stage; module 0x15's wind starts 0x18 frames after the landing frame
-- (the GBA counts from its text start); the bat's own 0xFF (0x0810B81C) is
-- not mirrored.

local bit = require("bit")
local band, bnot = bit.band, bit.bnot

local M = { NAME = "ambient114" }

local A113 = require("src.zelda.alttp.Ambient113")
local imm8, lit = A113.imm8, A113.lit

-- (address, opcode high byte) -> the 8-bit immediate
M.IMM = {
  fbTune = { 0x080D2210, 0x2000 }, fbLatch = { 0x080D2214, 0x2000 }, fbEnd = { 0x080D2380, 0x2000 },
  fbSfx = { 0x080D2386, 0x2100 },
  stSfx = { 0x080D2412, 0x2000 }, stStep = { 0x080D246E, 0x2800 }, stStepSfx = { 0x080D2474, 0x2100 },
  flSfx = { 0x080A2ABE, 0x2000 }, flCount = { 0x080A29D4, 0x2000 }, flArea = { 0x080A2A2A, 0x2800 },
  flYSpan = { 0x080A2A40, 0x2800 }, flX = { 0x080A2A4C, 0x2000 }, flXSpan = { 0x080A2A54, 0x3000 },
  mRumAt = { 0x0808DE18, 0x2800 }, mRum = { 0x0808DE2A, 0x2000 }, mAt = { 0x0808DE30, 0x2800 },
  mBoomA = { 0x0808DE42, 0x2000 }, mBoomB = { 0x0808DE4A, 0x2000 },
  mBoomA3 = { 0x0808DF42, 0x2000 }, mBoomB3 = { 0x0808DF4A, 0x2000 },
  mBoomA4 = { 0x0808E04E, 0x2000 }, mBoomB4 = { 0x0808E056, 0x2000 },
  mTail = { 0x0808F352, 0x2800 }, mTailOff = { 0x0808F35E, 0x2000 }, jingle = { 0x0808D78A, 0x2000 },
  gtCrys = { 0x08124CD6, 0x2100 }, gtCrysEnd = { 0x08124FAE, 0x2000 },
  agMsg = { 0x0806C136, 0x2000 }, agWait = { 0x0806C154, 0x2000 }, agWind = { 0x0806B0D6, 0x2000 },
  agOff = { 0x0806B112, 0x2000 }, agMsg2 = { 0x0806B11E, 0x2000 },
  gnDelay = { 0x0810907C, 0x2000 }, gnRum = { 0x08109084, 0x2000 }, gnSfx = { 0x0810908A, 0x2100 },
  gnOff = { 0x081090F0, 0x2000 },
  msMsg = { 0x081187E2, 0x2A00 }, msWind = { 0x081187EA, 0x2000 }, msOff = { 0x081184CC, 0x2000 },
  msMusic = { 0x081184D4, 0x2000 },
  batOff = { 0x0810BC58, 0x2000 },
}
-- pc-relative loads -> their literals
M.LIT = {
  fbLow = 0x080D2218, fbBack = 0x080D2390, stLow = 0x080D240E, stBack = 0x080D2496, flY = 0x080A2A34,
  agPearl = 0x0806B116,
}
-- every site that must load +0xA3E (the ambient byte) / +0xA3C (the music request)
M.A3E = { fbOn = 0x080D220C, fbOff = 0x080D237C, mOn = 0x0808DE26, mOff = 0x0808F35A, gtOn = 0x08124CD2,
          gtOff = 0x08124FAA, agOn = 0x0806B0D2, agOff = 0x0806B108, gnOn = 0x08109080, gnOff = 0x081090EC,
          msOn = 0x081187E6, msOff = 0x081184C8, batOff = 0x0810BC54 }
M.A3C = { fbLow = 0x080D2200, fbBack = 0x080D238C, stLow = 0x080D240A, stBack = 0x080D2490, msMusic = 0x081184D0 }

local function off(a) return a - 0x08000000 end

-- Gt88's run of the tower's entrance routine with +0xA3E / +0xA3C read
-- after every frame (sentinels written before it)
function M.runGt(rom, gt)
  if not (gt and gt.area and gt.trigger and rom.data) then return nil end
  local FR = require("src.zelda.alttp.FrontRun")
  local Gt88 = require("src.zelda.alttp.Gt88")
  local base = Gt88.A.base
  local new0 = FR.new
  local rec = { amb = {}, mus = {}, frames = 0 }
  FR.new = function(...)
    local S = new0(...)
    local call0 = S.call
    local f = 0
    S.call = function(...)
      local iw = S.iw
      local function at(o) return (base + o - 0x03000000) % 0x8000 end
      iw[at(0xA3E)] = 0xFE
      iw[at(0xA3C)], iw[at(0xA3D)] = 0xFF, 0xFF
      local r = call0(...)
      f = f + 1
      local a = iw[at(0xA3E)]
      if a ~= 0xFE then rec.amb[f] = a end
      local m = iw[at(0xA3C)] + iw[at(0xA3D)] * 256
      if m ~= 0xFFFF then rec.mus[f] = m end
      rec.frames = f
      return r
    end
    return S
  end
  local ok, seq = pcall(Gt88.runSequence, rom.data, gt.area, gt.trigger)
  FR.new = new0
  if not ok or not seq then return nil end
  return rec
end

function M.extract(rom, R, check)
  if not rom then return {} end
  local v, L, ok = {}, {}, true
  for k, s in pairs(M.IMM) do v[k] = imm8(rom, s[1], s[2]); if v[k] == nil then ok = false end end
  for k, a in pairs(M.LIT) do L[k] = lit(rom, a); if not L[k] then ok = false end end
  for _, a in pairs(M.A3E) do if lit(rom, a) ~= 0xA3E then ok = false end end
  for _, a in pairs(M.A3C) do if lit(rom, a) ~= 0xA3C then ok = false end end
  if not ok then check(false, "ambient114: the +0xA3E / +0xA3C writers (immediates / literals)") return {} end
  local a113 = A113.extract(rom, R, function() end)
  ok = a113.rumble and v.mRum == a113.rumble and v.gnRum == a113.rumble and v.agWind == a113.wind and v.msWind == a113.wind
       and v.fbEnd == a113.none and v.mTailOff == a113.none and v.gtCrysEnd == a113.none and v.agOff == a113.none
       and v.gnOff == a113.none and v.msOff == a113.none and v.batOff == a113.none
       and v.fbTune < A113.IDS and v.gtCrys < A113.IDS and v.fbTune ~= a113.rain and v.gtCrys ~= a113.rain
       and L.fbLow == L.stLow and L.fbBack == L.stBack and L.fbLow >= 0xFFF0 and L.fbBack == L.fbLow + 1
       and v.mBoomA == v.mBoomA3 and v.mBoomA == v.mBoomA4 and v.mBoomB == v.mBoomB3 and v.mBoomB == v.mBoomB4
       and v.fbSfx == v.stStepSfx and v.gnSfx == v.mBoomA and L.flY >= 0x80000000
       and band(L.agPearl, 0xFFFFFF00) == 0x02002300 and v.agMsg2 == v.agMsg + 1
       and v.flArea == require("src.zelda.alttp.Flute").VANE_AREA and v.flCount == 0x80
  check(ok, "ambient114: the ids / sounds / requests agree (Ambient113's rumble, wind and none)")
  if not ok then return {} end
  local t = {
    none = a113.none, rumble = a113.rumble, wind = a113.wind, low = L.fbLow, back = L.fbBack,
    fb = { tune = v.fbTune, latch = v.fbLatch, sfx = v.fbSfx },
    st = { sfx = v.stSfx, step = v.stStep, stepSfx = v.stStepSfx },
    flute = { sfx = v.flSfx, count = v.flCount, area = v.flArea, y0 = 0x100000000 - L.flY, ySpan = v.flYSpan,
              x0 = v.flX * 2, xSpan = v.flXSpan },
    mire = { rumAt = v.mRumAt, at = v.mAt, boom = { v.mBoomA, v.mBoomB }, tail = v.mTail, jingle = v.jingle },
    gtCrys = v.gtCrys,
    aga = { msg = v.agMsg, wait = v.agWait, msg2 = v.agMsg2, pearl = band(L.agPearl, 0xFF) },
    ganon = { delay = v.gnDelay, sfx = v.gnSfx },
    ms = { msg = v.msMsg, music = v.msMusic },
  }
  -- the tower's entrance writes, frame by frame
  local GS = require("src.zelda.alttp.Gt88").SITES
  local gt = { area = imm8(rom, GS.area, 0x2800), trigger = imm8(rom, GS.trigger, 0x2000) }
  local rec = M.runGt(rom, gt)
  local okGt = rec ~= nil
  if rec then
    local n = 0
    for _, id in pairs(rec.amb) do
      n = n + 1
      if not (id == a113.rumble or id == a113.wind or id == a113.none) then okGt = false end
    end
    okGt = okGt and n >= 3 and rec.frames >= 100
    t.gt = rec
  end
  check(okGt, "ambient114: Ganon's Tower entrance writes recorded from the routine's run")
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.fb and t
end
M.T = T

-- ------------------------------------------------------------ the shared writes
function M.set(game, id)
  local st = game.amb113 or { slot = 0 }
  game.amb113 = st
  st.id = id
  game.amb114Writes = (game.amb114Writes or 0) + 1
  game.amb114Log = game.amb114Log or {}
  local log = game.amb114Log
  log[#log + 1] = { frame = game.frame or 0, id = id }
  if #log > 32 then table.remove(log, 1) end
end
function M.off(game) M.set(game, nil) end

local function sfx(game, id, ev)
  if id then pcall(require("src.zelda.alttp.Sfx").start, game, id, ev or "amb114") end
end
local function music(game, id)
  game.amb114Music = game.amb114Music or {}
  local l = game.amb114Music
  l[#l + 1] = id
  if #l > 16 then table.remove(l, 1) end
  if game.music and game.music.playId then pcall(game.music.playId, game.music, id) end
end
M.sfx, M.music = sfx, music

-- ------------------------------------------------------------ the flute boy / the stump kid
local function onScreen(game, a)
  local c = game.cam or { x = 0, y = 0 }
  local sx, sy = a.x - c.x, a.y - c.y
  return sx >= 0 and sx < 256 and sy >= 0 and sy < 256
end
M.onScreen = onScreen

function M.fluteBoy(game, t, a)
  if a.ai ~= 3 and not a.b114 and not a.dead and onScreen(game, a) then
    a.b114 = t.fb.latch
    M.set(game, t.fb.tune)
    music(game, t.low)
    game.amb114Tunes = (game.amb114Tunes or 0) + 1
  end
  if a.p114 == 1 and a.ai == 2 then
    M.off(game)
    sfx(game, t.fb.sfx, "fluteboy114")
    music(game, t.back)
  end
  a.p114 = a.ai
end

function M.stumpy(game, t, a)
  local p = a.p114
  if p == 3 and a.ai == 4 then
    music(game, t.low)
    sfx(game, t.st.sfx, "stumpy114")
    game.amb114Stumpy = (game.amb114Stumpy or 0) + 1
  end
  if (a.ai == 4 or p == 4) and a.pA114 and a.A ~= a.pA114 and a.pA114 > t.st.step then sfx(game, t.st.stepSfx, "stumpy114") end
  if p == 4 and a.ai == 5 then music(game, t.back) end
  a.p114, a.pA114 = a.ai, a.A
end

-- ------------------------------------------------------------ one frame (after the game's)
function M.frame(game)
  local t = T(game)
  if not t or M.disabled then return end
  local s = game.amb114 or {}
  game.amb114 = s
  -- overworld actors
  if game.state == "play" and game.owActors and not game.textBox then
    for _, a in ipairs(game.owActors.list or {}) do
      if a.fluteBoy then M.fluteBoy(game, t, a) elseif a.stumpy then M.stumpy(game, t, a) end
    end
  end
  -- the Mire's entrance (OwEvents' stages)
  local e = game.owEntrance
  local EV = require("src.zelda.alttp.OwEvents")
  local mire = e and e.spec == EV.MIRE
  if mire then
    -- r118: stage 1 now holds the cartridge's whole lead-in (OwEvents118); the rumble is t.mire.at before its end + rumAt
    local st1 = e.spec.stages and e.spec.stages[1]
    local lead = st1 and math.max(0, st1.at - t.mire.at) or 0
    if e.stage == 1 and e.ctr == lead + t.mire.rumAt then M.set(game, t.rumble) end
    if s.mStage and e.stage ~= s.mStage then for _, id in ipairs(t.mire.boom) do sfx(game, id, "mire114") end end
    s.mStage = e.stage
  elseif s.mStage then
    for _, id in ipairs(t.mire.boom) do sfx(game, id, "mire114") end
    s.mStage, s.mTail = nil, 0
  end
  if s.mTail then
    s.mTail = s.mTail + 1
    if s.mTail >= t.mire.tail then
      sfx(game, t.mire.jingle, "mire114")
      M.off(game)
      s.mTail = nil
      game.amb114MireDone = (game.amb114MireDone or 0) + 1
    end
  end
  -- module 0x15: the pyramid after Agahnim
  local w = game.agahnimWarps or 0
  if s.aga0 == nil then s.aga0 = w end
  if w ~= s.aga0 then s.aga0 = w; s.aga = { phase = "land" } end
  local ag = s.aga
  if ag and game.state == "play" and not game.roomScroll and (game.exitWalk or 0) == 0 then
    if ag.phase == "land" and not game.textBox then
      -- r115: the immediates are the GBA's runtime ids; showMessage takes the table index (Text.bmgIndex)
      if game:showMessage(require("src.zelda.alttp.Text").bmgIndex(t.aga.msg)) then ag.phase, ag.n = "text", t.aga.wait else s.aga = nil end
      game.amb114Aga = (game.amb114Aga or 0) + 1
    elseif ag.phase == "text" then
      if ag.n then
        ag.n = ag.n - 1
        if ag.n <= 0 then ag.n = nil; M.set(game, t.wind) end
      end
      if not game.textBox then
        M.off(game)
        local inv = game.progress and game.progress.inv or {}
        if (inv[t.aga.pearl] or inv[tostring(t.aga.pearl)] or 0) == 0 then game:showMessage(require("src.zelda.alttp.Text").bmgIndex(t.aga.msg2)) end
        s.aga = nil
      end
    end
  end
  -- Ganon's landing (state 16)
  local slams = game.ganonSlams or 0
  if s.slams == nil then s.slams = slams end
  if slams ~= s.slams then
    s.slams = slams
    M.set(game, t.rumble); sfx(game, t.ganon.sfx, "ganon114")
    game.amb114Slams = (game.amb114Slams or 0) + 1
  end
  if game.state == "room" and game.actors then
    for _, a in ipairs(game.actors.list or {}) do
      if a.type == 0xD6 and not a.dead then
        if a.pai114 == 16 and (a.pd114 or 0) > 0 and ((a.delay or 0) == 0 or a.ai ~= 16) then M.off(game) end
        a.pai114, a.pd114 = a.ai, a.delay
      end
    end
  end
  -- the bat crash's debris
  local lg = game.sfxLog or {}
  for i = #lg, math.max(1, #lg - 7), -1 do
    local e1 = lg[i]
    if e1.frame ~= (game.frame or 0) then break end
    if e1.ev == "debris100" and s.debris ~= game.frame then
      s.debris = game.frame
      M.off(game)
    end
  end
end

-- the tower: the crystals' id and the entrance routine's frames (wraps Gt88.frame)
function M.gtFrame(game, t, before, r)
  local s = game.gt88
  if before == nil and s and s.phase == "crystals" then M.set(game, t.gtCrys) end
  if before and before.phase == "crystals" and s and s.phase == "entrance" then M.off(game) end
  if before and before.phase == "entrance" and t.gt then
    local k = before.t + 1
    local id = t.gt.amb[k]
    if id then if id == t.none then M.off(game) else M.set(game, id) end end
    local m = t.gt.mus[k]
    if m then music(game, m) end
  end
  return r
end

-- Link's flute: the sound, the GBA's weathervane spot
function M.applyVane(game, t)
  local F = require("src.zelda.alttp.Flute")
  local f = t.flute
  F.VANE_AREA = f.area
  F.VANE = { x0 = f.x0 + 1, x1 = f.x0 + f.xSpan + 1, y0 = f.y0, y1 = f.y0 + f.ySpan + 1 }
end

function M.install(G)
  if G.ambient114Installed then return end
  G.ambient114Installed = true
  local up0 = G.update
  function G:update(dt, ...)
    local r = up0(self, dt, ...)
    pcall(M.frame, self)
    return r
  end
  local F = require("src.zelda.alttp.Flute")
  local play0 = F.play
  function F.play(game, ...)
    local t = T(game)
    if not t or M.disabled then return play0(game, ...) end
    M.applyVane(game, t)
    local had = game.vane
    local r = play0(game, ...)
    if not (game.vane and game.vane ~= had) then sfx(game, t.flute.sfx, "flute114") end
    game.amb114Flutes = (game.amb114Flutes or 0) + 1
    return r
  end
  local Gt = require("src.zelda.alttp.Gt88")
  local gtf0 = Gt.frame
  function Gt.frame(game, inp)
    local t = T(game)
    local s = game.gt88
    local before = s and { phase = s.phase, t = s.t } or nil
    local r = gtf0(game, inp)
    if t and not M.disabled then pcall(M.gtFrame, game, t, before, r) end
    return r
  end
  local Gv = require("src.zelda.alttp.Grove")
  local recv0 = Gv.receive
  function Gv.receive(game, ...)
    local t = T(game)
    local msg
    if t and game.receiptMessage then
      local ok, m = pcall(game.receiptMessage, game, Gv.SWORD)
      msg = ok and m or nil
    end
    local r = recv0(game, ...)
    if t and not M.disabled then
      -- r115: receiptMessage gives the table index (Text.bmgIndex), the GBA's compare is on its runtime id
      if msg == require("src.zelda.alttp.Text").bmgIndex(t.ms.msg) and game.textBox then M.set(game, t.wind) end
      local prev = game.onTextDone
      if game.textBox then
        game.onTextDone = function(g)
          if prev then prev(g) end
          M.off(g); music(g, t.ms.music)
        end
      end
    end
    return r
  end
end

return M
