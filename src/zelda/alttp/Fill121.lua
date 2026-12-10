-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 121: HEARTS AND MAGIC FILL UP OVER FRAMES (the HUD's fillers).
--
-- On the GBA a picked-up heart / fairy / magic jar does not change the
-- health or the magic: its absorption routine adds to (or sets) the HUD
-- fillers -- hearts 0x02002352, magic 0x02002353 -- and Hud_RefillLogic
-- (0x080A7228, every frame; Link's block 0x03002230) turns them into health
-- and magic:
--   * magic (0x080A7230..): while the filler is not 0, a magic byte that is
--     negative (0x80 and up) is set to 0x80 and the filler cleared; else the
--     filler goes down one and the magic up one, with sound 0x26 when the
--     frame counter (+0x996) & 3 is 0 (0x080A7254 / 0x080A725C);
--   * hearts (0x080A73AC..): only while the heart animation (+0xA56) is not
--     running; a filler that is not 0 adds 8 to the health (0x080A7420), plays
--     0x6F (0x080A7424), clamps to the capacity, takes 8 off the filler and
--     starts the animation (+0xA56 += 1, +0xA54 = 7: 0x080A7446), whose steps
--     (0x080A797C: the countdown +0xA54 reloaded from the table at the
--     literal of 0x080A79B0 four times) end it; at full health the filler is
--     cleared.
-- So a heart is one step of 8 every so many frames, magic one a frame.
--
-- Here the routine itself runs at import (FrontRun, frame by frame, the
-- frame counter stepped, the sound player caught): with health below the
-- capacity and the filler at four hearts the frames of the steps, their size
-- and sound are measured (the gap must be constant), then at full health
-- (the filler cleared); magic the same way (the step, the sound frames'
-- mask, the cap rule). The absorbables' routines (Absorb120's table) are run
-- once more with the fillers preset to 1: a filler that is added to or set.
-- data.t.fill121. At run time the port's drops put hearts / magic into
-- game.heartFill / game.magicFill (Drops' absorb, anchored), and every frame
-- (as Receipt52's bombs / arrows: in play or in a room, no menu) this module
-- steps them as the cartridge does.
-- OURS: the HUD's own heart-refill picture (the animation's frames) is not
-- drawn; the potions / fairies / refills that use Hud_RefillHealth
-- (0x080AA748) still fill at once.

local bit = require("bit")
local band = bit.band

local M = { NAME = "fill121" }

M.REFILL = 0x080A7228
M.PLAYER = 0x0812A324
M.EW = { cap = 0x0200234C, health = 0x0200234D, magic = 0x0200234E, hearts = 0x02002352, magicFill = 0x02002353 }
M.LINK = 0x03002230
M.IW = { counter = 0x996, anim = 0xA56, animT = 0xA54, animI = 0xA55, beep = 0x1770 }
M.CHECK = { heartSfx = 0x080A7424, magicSfx = 0x080A725C, magicMask = 0x080A7254 }

local function off(a) return a - 0x08000000 end
local function imm8(rom, a, op)
  local h = rom:u16(off(a))
  if band(h, 0xFF00) ~= op then return nil end
  return band(h, 0xFF)
end

-- run Hud_RefillLogic for n frames from a state; per frame { health, magic, hearts filler, magic filler, sounds }
function M.frames(romStr, st, n)
  local FR = require("src.zelda.alttp.FrontRun")
  local S = FR.new(romStr)
  local r = S.r
  local snd = {}
  S.hooks[M.PLAYER] = function() snd[#snd + 1] = r[0]; r[15] = r[14] - r[14] % 2; return true end
  local E, I = M.EW, M.IW
  local function ew(a, v) S.ew[a - 0x02000000] = v end
  local function iw(o, v) S.iw[M.LINK - 0x03000000 + o] = v end
  ew(E.cap, st.cap); ew(E.health, st.health); ew(E.magic, st.magic or 0)
  ew(E.hearts, st.hearts or 0); ew(E.magicFill, st.magicFill or 0)
  iw(I.beep, 1); iw(I.anim, 0); iw(I.animT, 0); iw(I.animI, 0)
  local out = {}
  for f = 0, n - 1 do
    snd = {}
    iw(I.counter, f % 256)
    r[13] = 0x03007E00
    local ok = pcall(S.call, M.REFILL, (S.steps or 0) + 200000)   -- (the cap counts all the steps so far)
    if not ok then return nil end
    out[f] = { S.ew[E.health - 0x02000000], S.ew[E.magic - 0x02000000], S.ew[E.hearts - 0x02000000],
               S.ew[E.magicFill - 0x02000000], snd }
  end
  return out
end

-- an absorbable's routine with the fillers preset: what lands in them
function M.absorbRun(romStr, fn, typ, pre, own)
  local FR = require("src.zelda.alttp.FrontRun")
  local A = require("src.zelda.alttp.Absorb120")
  local S = FR.new(romStr)
  local r = S.r
  local function ret() r[15] = r[14] - r[14] % 2; return true end
  for _, a in ipairs(A.SKIP) do S.hooks[a] = ret end
  S.hooks[A.ADD_RUPEES] = ret
  S.iw[A.TYPE_VAR - 0x03000000] = typ
  S.iw[A.AMOUNT_VAR - 0x03000000] = own or 0   -- the sprite's own amount byte (slot 0)
  S.ew[M.EW.hearts - 0x02000000] = pre
  S.ew[M.EW.magicFill - 0x02000000] = pre
  r[13] = 0x03007E00
  if not pcall(S.call, fn, 20000, 0) then return nil end
  local E = function(a) return S.ew[a - 0x02000000] end
  return E(M.EW.hearts), E(M.EW.magicFill), E(A.FILL.arrows), E(A.FILL.bombs)
end

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local s = rom.data
  local t = {}
  -- hearts: 0x18 of 0x50, filler 0x20 (four steps), then at full health
  local h = M.frames(s, { cap = 0x50, health = 0x18, hearts = 0x20 }, 160)
  local steps, ok = {}, h ~= nil
  if ok then
    local prev = 0x18
    for f = 0, 159 do
      local e = h[f]
      if e[1] ~= prev then steps[#steps + 1] = { f, e[1] - prev, e[5][1] }; prev = e[1] end
    end
    ok = #steps == 4 and h[159][1] == 0x38 and h[159][3] == 0
    if ok then
      t.heartStep, t.heartSfx, t.heartFirst = steps[1][2], steps[1][3], steps[1][1]
      t.heartGap = steps[2][1] - steps[1][1]
      for i = 2, 4 do
        ok = ok and steps[i][2] == t.heartStep and steps[i][3] == t.heartSfx and steps[i][1] - steps[i - 1][1] == t.heartGap
      end
      ok = ok and t.heartSfx ~= nil and t.heartStep > 0 and t.heartGap > 1 and t.heartGap < 64
    end
  end
  if ok then
    local f2 = M.frames(s, { cap = 0x50, health = 0x48, hearts = 0x20 }, 2 * t.heartGap + 2)
    ok = f2 ~= nil and f2[#f2][1] == 0x50 and f2[#f2][3] == 0
  end
  -- magic: 0x10, filler 8; then near the cap
  local mg = ok and M.frames(s, { cap = 0x50, health = 0x50, magic = 0x10, magicFill = 8 }, 12)
  if mg then
    t.magicStep = mg[0][2] - 0x10
    local sfxFrames, sfx = {}, nil
    for f = 0, 11 do if #mg[f][5] > 0 then sfxFrames[#sfxFrames + 1] = f; sfx = mg[f][5][1] end end
    t.magicSfx = sfx
    ok = ok and t.magicStep == 1 and mg[7][2] == 0x18 and mg[8][2] == 0x18 and mg[7][4] == 0 and sfx ~= nil
    -- the sound frames: every (mask + 1)-th counter value
    if ok then
      local gap = sfxFrames[2] and sfxFrames[2] - sfxFrames[1]
      ok = gap and sfxFrames[1] % gap == 0 and band(gap, gap - 1) == 0
      if ok then t.magicMask = gap - 1 end
    end
    local mc = ok and M.frames(s, { cap = 0x50, health = 0x50, magic = 0x7E, magicFill = 0x10 }, 4)
    ok = mc and mc[1][2] == 0x80 and mc[2][2] == 0x80 and mc[2][4] == 0 and mc[1][4] ~= 0
    if ok then t.magicCap = mc[2][2] end   -- (where the cap rule leaves it)
  else
    ok = false
  end
  -- the code's own immediates, against the run
  ok = ok and imm8(rom, M.CHECK.heartSfx, 0x2000) == t.heartSfx and imm8(rom, M.CHECK.magicSfx, 0x2000) == t.magicSfx
          and imm8(rom, M.CHECK.magicMask, 0x2000) == t.magicMask
  -- the absorbables: added to (pre 1 -> n + 1) or set (pre 1 -> n)
  if ok then
    local A = require("src.zelda.alttp.Absorb120")
    local tab = A.lit and A.lit(rom, A.SITES.tab)
    if not tab then
      local hh = rom:u16(off(A.SITES.tab))
      tab = rom:u32(off(band(A.SITES.tab + 4, 0xFFFFFFFC) + band(hh, 0xFF) * 4))
    end
    t.set, t.own = {}, {}
    for i = 0, A.COUNT - 1 do
      local typ = A.FIRST + i
      local fn = rom:u32(off(tab) + i * 4)
      local h0, m0 = M.absorbRun(s, fn, typ, 0)
      local h1, m1 = M.absorbRun(s, fn, typ, 1)
      if h0 == nil or h1 == nil then ok = false break end
      if h0 ~= 0 then t.set[typ] = (h1 == h0) and "hearts" or nil end
      if m0 ~= 0 and m1 == m0 then t.set[typ] = "magic" end
      -- the sprite's own amount byte (+0x1082): a made-up 3 there; a type whose filler then gets 3 reads it
      local a0 = { M.absorbRun(s, fn, typ, 0, 0) }
      local a1 = { M.absorbRun(s, fn, typ, 0, 3) }
      for j, kk in ipairs({ "hearts", "magic", "arrows", "bombs" }) do
        if a0[j] ~= a1[j] and a1[j] == 3 then t.own[typ] = kk end
      end
    end
  end
  ok = ok and t.own ~= nil and next(t.own) ~= nil
  if not ok then check(false, "fill121: Hud_RefillLogic's heart / magic steps") return {} end
  check(true, "fill121: Hud_RefillLogic's heart / magic steps")
  return t
end

-- ------------------------------------------------------------ run time
local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.heartGap and t
end
M.T = T

local function sfx(game, id) if id then pcall(require("src.zelda.alttp.Sfx").start, game, id, "fill121") end end

-- the drop's own amount byte (the GBA's +0x1082 of its slot, sprite_head_dir): a type that reads it
-- (t.own, found at import) gives that amount instead when it is not 0. d.own1082 is set by a spawner
-- that keeps the slot's byte (on the GBA the prize spawn 0x080C66A4 -> 0x080CEB84 clears it through
-- 0x080CEC80, so a dying enemy's 5-arrow prize gives 5); returns the amounts to use
function M.ownAmount(game, d, am)
  local t = T(game)
  local own = d and d.own1082
  if M.disabled or not (t and t.own and own and own ~= 0 and am) then return am end
  local what = t.own[d.type]
  if not what then return am end
  local c = {}
  for k, v in pairs(am) do c[k] = v end
  c[what] = band(own, 0xFF)
  game.ownAmounts121 = (game.ownAmounts121 or 0) + 1
  return c
end

-- Drops' absorb: the amounts into the fillers (true when taken)
function M.absorb(game, kind, am, typ)
  local t = T(game)
  if M.disabled or not t or not am then return false end
  if kind == "heart" or kind == "fairy" then
    local n = am.hearts or 0
    if t.set[typ] == "hearts" then game.heartFill = band(n, 0xFF) else game.heartFill = band((game.heartFill or 0) + n, 0xFF) end
    return true
  elseif kind == "magic" or kind == "magicFull" then
    if am.magicSet then game.magicFill = band(am.magicSet, 0xFF)
    else game.magicFill = band((game.magicFill or 0) + (am.magicAdd or 0), 0xFF) end
    return true
  end
  return false
end

-- one frame of Hud_RefillLogic's magic and hearts parts
function M.step(game)
  local t = T(game)
  local st = game.stats
  if not (t and st) then return end
  local mf = game.magicFill or 0
  if mf > 0 then
    if (st.magic or 0) >= t.magicCap then st.magic, game.magicFill = t.magicCap, 0
    else
      game.magicFill = mf - 1
      st.magic = (st.magic or 0) + t.magicStep
      if band(game.frame or 0, t.magicMask) == 0 then sfx(game, t.magicSfx) end
    end
  end
  if (game.heartAnim121 or 0) > 0 then
    game.heartAnim121 = game.heartAnim121 - 1
    return
  end
  local hf = game.heartFill or 0
  if hf > 0 then
    local max = st.healthMax or 24
    if (st.health or 0) < max then
      st.health = math.min(max, (st.health or 0) + t.heartStep)
      sfx(game, t.heartSfx)
      game.heartFill = band(hf - t.heartStep, 0xFF)
      game.heartAnim121 = t.heartGap - 1
      game.heartSteps121 = (game.heartSteps121 or 0) + 1
    else
      st.health, game.heartFill = max, 0
    end
  end
end

function M.install(G)
  if G.fill121Installed then return end
  G.fill121Installed = true
  local up0 = G.update
  if up0 then
    function G:update(dt, ...)
      local r = up0(self, dt, ...)
      if T(self) and not M.disabled and (self.state == "play" or self.state == "room") and not self.menu then M.step(self) end
      return r
    end
  end
end

return M
