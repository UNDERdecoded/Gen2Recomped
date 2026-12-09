-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 122: THE REFILLS COUNT UP THROUGH THE HUD FILLERS (Hud_RefillHealth).
--
-- Round 121 (Fill121) ported Hud_RefillLogic (0x080A7228): every frame the
-- hearts filler 0x02002352 turns into health one step of 8 at a time (sound
-- 0x6F, then the heart animation +0xA56 / +0xA54 runs before the next step)
-- and the magic filler 0x02002353 one point a frame. The full refills feed
-- those fillers too (Link's block 0x03002230):
--   * Hud_RefillHealth (0x080AA748): health below the capacity -> the hearts
--     filler = `movs r0, #n` (0x080AA75A), not done; else health = capacity,
--     filler 0, done once the heart animation has stopped (0x080AA77A);
--   * Hud_RefillMagic (0x080AA794): a magic byte that is not negative -> the
--     magic filler = `movs r0, #n` (0x080AA7A4), not done; else done.
--   Their callers wait on them every frame with the game held: the refill
--   submodules 0x08074AC8 (health: done -> +0x16E8 & 0xBF, back to the saved
--   module), 0x08075048 (magic) and 0x08075B08 (both: the two together, then
--   whichever is left) -- the potions' refills (zelda3: Module0E submodules 4 / 8 / 9) --
--   and the menu's 0x0806AE18 (both, +0xA4C while either is not done).
--   The people who refill Link just set the hearts filler and let the HUD
--   count it: the old man (sprite 0xAD's state 2, `movs r1, #n` 0x080DD08A),
--   the fortune teller (0x31: 0x080D416A / 0x080D42AE), the Dark World
--   storytellers' paid rest (0x28: 0x080DE226), the fountain's big fairy
--   (0xC8: `adds r0, #n` 0x080DDC54, added to the filler).
-- Here the two routines run at import (FrontRun) from made-up states: the
-- fillers they set, the "done" answers (below / at the capacity, the heart
-- animation running / stopped; magic below / at the top), checked against
-- the immediates; the refill submodules' calls are checked to reach them and
-- the people's immediates to equal the health filler. data.t.refill122.
-- At run time:
--   * a potion (Cape.drink: red / green / blue) starts a refill: every frame
--     the game is held (no sprites, no Link, as module 0x0E), the routine(s)
--     set the fillers and Fill121's Hud_RefillLogic step counts them up, until
--     the routine answers done (both: together, then the one left, 0x08075B08);
--   * the old man, the fortune teller, the paid rest set the hearts filler
--     (OldMan / Townsfolk30, anchored calls); the big fairy's filler
--     (Sprites31's s31Fill, OURS one health a frame) goes into the hearts
--     filler (Sprites31, anchored call).
-- The HUD's heart-refill picture (0x080A797C, run every frame while +0xA56
-- is set): each heart step sets the countdown +0xA54 = `movs r0, #n`
-- (0x080A7446) and the step's HUD hearts are not redrawn; when the countdown
-- runs out the heart just filled (HUD buffer at the literal of 0x080A797E,
-- word (health & 0xF8) / 8 - 1, past `cmp r3, #0x13` 0x080A79A2 one row down,
-- `adds r5, #0x40` 0x080A79AE) gets the word of the table at the literal of
-- 0x080A79C0 [i], the countdown the byte of the table at the literal of
-- 0x080A79B0 [i], i = (i + 1) & `movs r1, #3` (0x080A79D0); back at 0 the
-- picture is over. Read at import; drawn over the port's HUD words (the
-- heart shows its old word until the first write).
-- The receipt of the shop's heart (0x081183E4's logic: the item of `cmp r0,
-- #n` 0x081185F4 adds `adds r0, #n` 0x081185FC to the hearts filler) goes
-- through the filler too (Shop.lua's heart ware, anchored call).
-- OURS: the bottle's fairy still heals 7 hearts at once (ReleaseFairy's
-- flying fairy is not ported).

local bit = require("bit")
local band, bor = bit.band, bit.bor

local M = { NAME = "refill122" }

M.HEALTH = 0x080AA748
M.MAGIC = 0x080AA794
M.SITES = {
  hFill = 0x080AA75A, mFill = 0x080AA7A4,
  subHealth = 0x08074ACA, subMagic = 0x0807504A, subBothH = 0x08075B0A, subBothM = 0x08075B14,
  menuM = 0x0806AE1A, menuH = 0x0806AE2E,
  people = { oldMan = 0x080DD08A, fortune1 = 0x080D416A, fortune2 = 0x080D42AE, rest = 0x080DE226 },
  bigFairy = 0x080DDC54,
  rcptHeart = 0x081185F4, rcptHeartAdd = 0x081185FC,
  anim = { start = 0x080A7446, buf = 0x080A797E, row = 0x080A79A2, rowAdd = 0x080A79AE, durs = 0x080A79B0, words = 0x080A79C0, mask = 0x080A79D0 },
}
M.HUD_BUF = 0x0200B180   -- the HUD map words (Hud.lua's 6 x 32)

local function off(a) return a - 0x08000000 end
local function imm8(rom, a, mask, op)
  local h = rom:u16(off(a))
  if band(h, mask) ~= op then return nil end
  return band(h, 0xFF)
end
-- a Thumb bl's target
local function blTarget(rom, a)
  local h, l = rom:u16(off(a)), rom:u16(off(a) + 2)
  if band(h, 0xF800) ~= 0xF000 or band(l, 0xF800) ~= 0xF800 then return nil end
  local hi = band(h, 0x7FF)
  if hi >= 0x400 then hi = hi - 0x800 end
  return a + 4 + hi * 4096 + band(l, 0x7FF) * 2
end

-- one call of a refill routine from a made-up state: returns done, hearts filler, magic filler, health
function M.run(romStr, fn, st)
  local FR = require("src.zelda.alttp.FrontRun")
  local F = require("src.zelda.alttp.Fill121")
  local S = FR.new(romStr)
  local r = S.r
  local E, I = F.EW, F.IW
  local function ew(a, v) S.ew[a - 0x02000000] = v end
  ew(E.cap, st.cap); ew(E.health, st.health); ew(E.magic, st.magic or 0)
  ew(E.hearts, st.hearts or 0x55); ew(E.magicFill, st.magicFill or 0x55)
  S.iw[F.LINK - 0x03000000 + I.anim] = st.anim or 0
  r[13] = 0x03007E00
  if not pcall(S.call, fn, 20000) then return nil end
  return band(r[0], 0xFF) ~= 0, S.ew[E.hearts - 0x02000000], S.ew[E.magicFill - 0x02000000], S.ew[E.health - 0x02000000]
end

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local s = rom.data
  local t = {}
  -- health: below the capacity (not done, filler set), at it (done, filler 0), at it with the animation (not done)
  local d1, h1 = M.run(s, M.HEALTH, { cap = 0x50, health = 0x18 })
  local d2, h2, _, hp2 = M.run(s, M.HEALTH, { cap = 0x50, health = 0x50 })
  local d3 = M.run(s, M.HEALTH, { cap = 0x50, health = 0x50, anim = 1 })
  local ok = d1 == false and d2 == true and d3 == false and h2 == 0 and hp2 == 0x50 and h1 and h1 > 0
  if ok then t.healthFill = h1 end
  -- magic: low (not done, filler set), at the top (done, filler untouched)
  local m1, _, f1 = M.run(s, M.MAGIC, { cap = 0x50, health = 0x50, magic = 0x10 })
  local m2, _, f2 = M.run(s, M.MAGIC, { cap = 0x50, health = 0x50, magic = 0x80 })
  ok = ok and m1 == false and m2 == true and f1 and f1 > 0 and f2 == 0x55
  if ok then t.magicFill = f1 end
  -- against the immediates
  local S = M.SITES
  ok = ok and imm8(rom, S.hFill, 0xFF00, 0x2000) == t.healthFill and imm8(rom, S.mFill, 0xFF00, 0x2000) == t.magicFill
  -- the refill submodules and the menu wait on these two
  ok = ok and blTarget(rom, S.subHealth) == M.HEALTH and blTarget(rom, S.subMagic) == M.MAGIC
          and blTarget(rom, S.subBothH) == M.HEALTH and blTarget(rom, S.subBothM) == M.MAGIC
          and blTarget(rom, S.menuH) == M.HEALTH and blTarget(rom, S.menuM) == M.MAGIC
  -- the people set the hearts filler to the same amount (movs rX, #n); the big fairy adds it (adds r0, #n)
  if ok then
    t.people = {}
    for k, a in pairs(S.people) do
      local v = imm8(rom, a, 0xF800, 0x2000)
      ok = ok and v == t.healthFill
      t.people[k] = v
    end
    t.bigFairy = imm8(rom, S.bigFairy, 0xF800, 0x3000)
    ok = ok and t.bigFairy == t.healthFill
  end
  -- the receipt ancilla's heart (its logic 0x081183E4: `cmp r0, #item` 0x081185F4 -> the hearts filler
  -- `adds r0, #n` 0x081185FC): the shop's heart ware goes through the filler too
  if ok then
    t.rcptHeart = { item = imm8(rom, S.rcptHeart, 0xF800, 0x2800), add = imm8(rom, S.rcptHeartAdd, 0xF800, 0x3000) }
    ok = t.rcptHeart.item and t.rcptHeart.add and t.rcptHeart.add > 0 and true
  end
  -- the heart-refill picture: countdown start, HUD slot, the two tables (4 steps)
  if ok then
    local A = S.anim
    local function lit(a)
      local h = rom:u16(off(a))
      if band(h, 0xF800) ~= 0x4800 then return nil end
      return rom:u32(off(band(a + 4, 0xFFFFFFFC) + band(h, 0xFF) * 4))
    end
    local mask = imm8(rom, A.mask, 0xF800, 0x2000)
    local an = { start = imm8(rom, A.start, 0xF800, 0x2000), row = imm8(rom, A.row, 0xF800, 0x2800),
                 rowAdd = imm8(rom, A.rowAdd, 0xF800, 0x3000), steps = mask and mask + 1, durs = {}, words = {} }
    local buf, dt, wt = lit(A.buf), lit(A.durs), lit(A.words)
    ok = an.start and an.row and an.rowAdd and an.steps and buf and dt and wt and buf >= M.HUD_BUF and buf < M.HUD_BUF + 0x180
         and band(an.steps, an.steps - 1) == 0 and an.steps <= 8
    if ok then
      an.slot = (buf - M.HUD_BUF) / 2            -- the first heart's word in the HUD map
      an.perRow = (an.row + 1) / 2                -- hearts a row
      an.rowWords = an.rowAdd / 2
      for i = 1, an.steps do
        an.durs[i] = rom:u8(off(dt) + i - 1)
        an.words[i] = rom:u16(off(wt) + (i - 1) * 2)
        ok = ok and an.durs[i] > 0
      end
      t.anim = an
    end
  end
  if not ok then check(false, "refill122: Hud_RefillHealth / Hud_RefillMagic") return {} end
  check(true, "refill122: Hud_RefillHealth / Hud_RefillMagic")
  return t
end

-- ------------------------------------------------------------ run time
local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.healthFill and t
end
M.T = T
local function F121(game)
  local F = require("src.zelda.alttp.Fill121")
  return (not F.disabled) and F.T(game) and F or nil
end
M.available = function(game) return not M.disabled and T(game) ~= nil and F121(game) ~= nil end

-- Hud_RefillHealth: true when done
function M.refillHealth(game, t)
  local st = game.stats
  if (st.health or 0) < (st.healthMax or 24) then
    game.heartFill = t.healthFill
    return false
  end
  st.health = st.healthMax or 24
  game.heartFill = 0
  return (game.heartAnim121 or 0) == 0
end
-- Hud_RefillMagic: true when done
function M.refillMagic(game, t)
  local st = game.stats
  if (st.magic or 0) < 0x80 then
    game.magicFill = t.magicFill
    return false
  end
  return true
end

-- a refill held over frames: what = "health" / "magic" / "both"
function M.start(game, what)
  game.refill122 = { what = what, frames = 0 }
  game.refills122 = (game.refills122 or 0) + 1
end

-- one held frame (true when it ended)
function M.frame(game)
  local rf = game.refill122
  local t = T(game)
  local F = F121(game)
  if not (rf and t and F) then game.refill122 = nil return true end
  rf.frames = rf.frames + 1
  local done
  if rf.what == "health" then done = M.refillHealth(game, t)
  elseif rf.what == "magic" then done = M.refillMagic(game, t)
  else
    -- 0x08075B08: health and magic together; once health is done, magic alone (submodule 8),
    -- once magic is done, health alone (submodule 4)
    if not M.refillHealth(game, t) then
      if M.refillMagic(game, t) then rf.what = "health" end
      done = false
    else rf.what = "magic"; done = M.refillMagic(game, t) end
  end
  F.step(game)
  if done then
    game.refill122 = nil
    game.lastRefill122 = rf.frames
    return true
  end
  -- frames cap (a broken state must not hold the game forever)
  if rf.frames > 4000 then game.refill122 = nil; game.refillGaveUp122 = true; return true end
  return false
end

-- the people: the hearts filler set (else the old instant refill)
function M.fillHearts(game)
  local t = T(game)
  if M.available(game) then
    game.heartFill = t.healthFill
    game.peopleFills122 = (game.peopleFills122 or 0) + 1
    return true
  end
  game.stats.health = game.stats.healthMax
  return false
end

-- a receipt's hearts (the shop's heart ware): added to the hearts filler (true when taken)
function M.addHearts(game, item)
  local t = T(game)
  if not (M.available(game) and t.rcptHeart and item == t.rcptHeart.item) then return false end
  game.heartFill = band((game.heartFill or 0) + t.rcptHeart.add, 0xFF)
  game.receiptHearts122 = (game.receiptHearts122 or 0) + 1
  return true
end

-- Sprites31's big fairy filler into the hearts filler (true when taken)
function M.takeS31(game)
  if not M.available(game) then return false end
  local n = game.s31Fill or 0
  if n <= 0 then return false end
  game.heartFill = band((game.heartFill or 0) + n, 0xFF)
  game.s31Fill = 0
  game.bigFairyFills122 = (game.bigFairyFills122 or 0) + 1
  return true
end

-- the heart-refill picture: one frame (after Fill121's step of this frame)
function M.animFrame(game)
  local t = T(game)
  local an = t and t.anim
  if M.disabled or not (an and game.stats) then game.heartPic122 = nil return end
  local n = game.heartSteps121 or 0
  local seen = game.heartStepsSeen122
  game.heartStepsSeen122 = n
  if seen and n > seen then
    -- a step this frame: the heart just filled, its old word kept until the first write
    local st = game.stats
    local h = math.floor(band(st.health or 0, 0xF8) / 8) - 1
    if h >= 0 then
      local slot = an.slot + h
      if h >= an.perRow then slot = an.slot + an.rowWords + (h - an.perRow) end
      local prev = setmetatable({ health = (st.health or 0) - (M.stepSize(game) or 8) }, { __index = st })
      local w0 = M.hudWords0 and M.hudWords0(game.data.ui, prev)
      game.heartPic122 = { slot = slot, cd = an.start, i = 0, word = w0 and w0[slot + 1] or nil }
      game.heartPics122 = (game.heartPics122 or 0) + 1
    end
  end
  local p = game.heartPic122
  if not p then return end
  p.cd = p.cd - 1
  if p.cd <= 0 then
    p.word = an.words[p.i + 1]
    p.cd = an.durs[p.i + 1]
    p.i = band(p.i + 1, an.steps - 1)
    p.writes = (p.writes or 0) + 1
    if p.i == 0 then game.heartPic122 = nil end
  end
end
-- (Fill121's heart step size, for the old word)
function M.stepSize(game)
  local t = require("src.zelda.alttp.Fill121").T(game)
  return t and t.heartStep
end

function M.install(G)
  if G.refill122Installed then return end
  G.refill122Installed = true
  -- the HUD: the heart-refill picture's word over the heart just filled
  local Hud = require("src.zelda.alttp.Hud")
  M.hudWords0 = M.hudWords0 or Hud.words
  local words0 = Hud.words
  function Hud.words(ui, st)
    local w = words0(ui, st)
    local p = M.pendingPic
    if p and p.word and w[p.slot + 1] then w[p.slot + 1] = p.word end
    return w
  end
  local hud0 = G.drawHud
  if hud0 then
    function G:drawHud(...)
      M.pendingPic = (not M.disabled) and self.heartPic122 or nil
      local r = hud0(self, ...)
      M.pendingPic = nil
      return r
    end
  end
  -- the potions
  local CP = require("src.zelda.alttp.Cape")
  local drink0 = CP.drink
  function CP.drink(game, slot)
    if not M.available(game) then return drink0(game, slot) end
    local b = CP.BOTTLE_SLOTS[slot]
    local iv = require("src.zelda.alttp.Menu").inventory(game)
    local v = b and iv[b] or 0
    local s = game.stats
    local full = (s.health or 0) >= (s.healthMax or 24)
    local magicFull = (s.magic or 0) >= 0x80
    local what
    if v == 3 and not full then what = "health"
    elseif v == 4 and not magicFull then what = "magic"
    elseif v == 5 and not (full and magicFull) then what = "both" end
    if not what then return drink0(game, slot) end
    game.progress.inv = game.progress.inv or {}
    game.progress.inv[b] = 2
    game.progress.inv[tostring(b)] = nil
    game.bottlesDrunk = (game.bottlesDrunk or 0) + 1
    M.start(game, what)
    return true
  end
  -- the held frames: only the refill runs
  local up0 = G.update
  function G:update(dt, ...)
    if self.refill122 and (self.state == "play" or self.state == "room") and not self.textBox and not self.menu then
      self.frame = self.frame + 1
      if self.music and self.music.update then self.music:update() end
      M.frame(self)
      M.animFrame(self)
      return
    end
    local r = up0(self, dt, ...)
    if (self.state == "play" or self.state == "room") and not self.menu then M.animFrame(self) end
    return r
  end
end

return M
