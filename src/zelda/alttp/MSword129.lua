-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 129: THE MASTER SWORD'S RECEIPT (THE WHITE FLASH, THE HOLD, THE PALETTE FLASH).
--
-- The pedestal (Grove.lua, sprite 0x62 state 4) gives item 1 through
-- Link_ReceiveItem with method 0. AncillaAdd_ItemReceipt (0x080AC8AC) then,
-- for the item `cmp r7, #1` (0x080ACC9C) and a method that is not `cmp r0, #2`
-- (0x080ACCB2):
--   +0xE33 (the receipt's own timer) = `movs r1, #n` 0x080ACCC0,
--   the overworld submodule +0x9AD = `movs r0, #n` 0x080ACCC8, +0xCF8 = 0,
--   AncillaAdd(4, 0x35) (bl 0x080ACCD6: the sword's sparkle ancilla),
--   the flash count +0x1832 = `movs r4, #n` 0x080ACCDA,
--   and the receipt's palette byte +0xDBB = `movs r1, #n` 0x080ACCF2.
-- That submodule is entry [sub] of module 9's table (the literal of
-- 0x080741B0, indexed by +0x9AD): a routine that only calls 0x08132ADC (the
-- white filter): its first frame saves the palette and fills the target with
-- white, the filter's direction +0xCFA = `movs r0, #n` 0x08132B14 and its count
-- +0xCF8 = 0; then each frame 0x08132A48 -> 0x08131AF0 steps every colour one
-- level toward the target and 0x08131A50 counts: toward white until `cmp r0,
-- #0x1f` (0x08131A9E, the direction then ^ `movs r0, #2` 0x08131AA2 = back),
-- back until `cmp r0, #0x42` (0x08131A6E, the direction = 0xFF); 0x08132A48
-- then (`cmp r4, #0xff` 0x08132A56) clears the count and the submodule. Module
-- 9's table runs nothing else meanwhile: Link, the ancillae and the sprites
-- stand still.
-- Back in submodule 0 the ancillae run again; their executor (0x080BF12A)
-- counts +0xE33 down (`subs r0, #1` 0x080BF140) only while the submodule is 0.
-- The receipt's routine for item 1 (0x0811840A..: `cmp r0, #1` 0x08118412,
-- `cmp r2, #2` 0x08118416) waits: at `cmp r0, #0` (0x08118422) it ends, at
-- `cmp r0, #0x11` (0x08118426) it opens the item's message (the common path
-- 0x081186FC); its draw part (0x08118898: `cmp r1, #1` 0x081188A4, `cmp r0, #2`
-- 0x081188BC) puts the palette byte to the first entry of the table at the
-- literal of 0x081188AE every frame and, while +0xE33 is above `cmp r0, #0xf`
-- (0x081188C8), counts +0x1832 down: below 0 it reloads `movs r0, #n`
-- (0x081188DE), steps the index +0x1837 (wrapping at `cmp r1, #n` 0x081188F0)
-- and puts the palette byte to that entry for that frame; at or below the
-- threshold the index is 0. The draw (Receipt127 / Chest128) uses that byte (a
-- negative palette entry: the ancilla's own).
--
-- The port (Grove.receive) held the sword up and opened its message at once,
-- with no white flash, no hold and no sword drawn over Link's head. Now, with
-- the import: the white filter (drawn as DarkWorld's mirror filter: a lighten
-- fill over the field, Link drawn again on top), then the receipt's count from
-- its start, the sword drawn at the person's spot (Gift125) with Chest128's
-- picture in the flashing palette byte, the message at the compare, and the
-- end (Link and the hold freed) when the count reaches 0. The world stands
-- still for the whole receipt outside the text (the receipt's +0x1605, as
-- Gift122). All values from the import; ROM addresses as code constants.
-- OURS: the sparkle ancilla 0x35 is not drawn; the filter's skipped colour
-- ranges (the HUD rows, OBJ row 5's second half, OBJ row 7) are approximated
-- by drawing Link and the sword after the fill; the sword is not drawn during
-- the white filter (the receipt's first draw is its first run). Ambient114's
-- Master Sword writes ride along: the wind with the message, 0xFF and the
-- music at the count's end (0x081184C8.., where the cartridge does them; the
-- port did them when the text closed).

local bit = require("bit")
local band, bxor = bit.band, bit.bxor

local M = { NAME = "msword129" }

M.SITES = {
  item = 0x080ACC9C, method = 0x080ACCB2, timer = 0x080ACCC0, sub = 0x080ACCC8, cnt0 = 0x080ACCDA, pal0 = 0x080ACCF2,
  mod9Lit = 0x080741B0, filter = 0x08132ADC, dir0 = 0x08132B14, stepCall = 0x08132B40, step = 0x08132A48,
  stepCall2 = 0x08132A4A, step2 = 0x08131AF0, endCmp = 0x08132A56, countCall = 0x08131BB4, count = 0x08131A50,
  backEnd = 0x08131A6E, whiteTop = 0x08131A9E, flip = 0x08131AA2, dec = 0x080BF140,
  zero = 0x08118422, msgAt = 0x08118426, fItem = 0x081188A4, fMethod = 0x081188BC, tabLit = 0x081188AE,
  fMin = 0x081188C8, reload = 0x081188DE, wrap = 0x081188F0,
}

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit, blTarget = F.imm8, F.lit, F.blTarget

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local t = {
    item = imm8(rom, S.item, 0xFF00, 0x2F00), method = imm8(rom, S.method, 0xFF00, 0x2800),
    timer = imm8(rom, S.timer, 0xFF00, 0x2100), sub = imm8(rom, S.sub, 0xFF00, 0x2000),
    cnt0 = imm8(rom, S.cnt0, 0xFF00, 0x2400), pal0 = imm8(rom, S.pal0, 0xFF00, 0x2100),
    dir0 = imm8(rom, S.dir0, 0xFF00, 0x2000), endMark = imm8(rom, S.endCmp, 0xFF00, 0x2C00),
    backEnd = imm8(rom, S.backEnd, 0xFF00, 0x2800), whiteTop = imm8(rom, S.whiteTop, 0xFF00, 0x2800),
    flip = imm8(rom, S.flip, 0xFF00, 0x2000), dec = imm8(rom, S.dec, 0xFF00, 0x3800),
    zero = imm8(rom, S.zero, 0xFF00, 0x2800), msgAt = imm8(rom, S.msgAt, 0xFF00, 0x2800),
    fItem = imm8(rom, S.fItem, 0xFF00, 0x2900), fMethod = imm8(rom, S.fMethod, 0xFF00, 0x2800),
    fMin = imm8(rom, S.fMin, 0xFF00, 0x2800), reload = imm8(rom, S.reload, 0xFF00, 0x2000),
    wrap = imm8(rom, S.wrap, 0xFF00, 0x2900),
  }
  local ok = true
  for _, k in ipairs({ "item", "method", "timer", "sub", "cnt0", "pal0", "dir0", "endMark", "backEnd", "whiteTop", "flip",
                       "dec", "zero", "msgAt", "fItem", "fMethod", "fMin", "reload", "wrap" }) do
    if not t[k] then ok = false end
  end
  -- module 9's submodule routine for the receipt's submodule: a call of the white filter
  local tab = ok and lit(rom, S.mod9Lit)
  local h = tab and tab >= 0x08000000 and rom:u32(tab - 0x08000000 + t.sub * 4)
  ok = ok and h and band(h, 1) == 1 and blTarget(rom, h - 1 + 2) == S.filter
    and blTarget(rom, S.stepCall) == S.step and blTarget(rom, S.stepCall2) == S.step2 and blTarget(rom, S.countCall) == S.count
    and t.item == t.fItem and t.method == t.fMethod and t.dec == 1 and t.zero == 0 and t.msgAt > t.fMin
    and t.msgAt < t.timer and t.flip == t.dir0 and t.whiteTop < t.backEnd and t.endMark == 0xFF and t.wrap >= 2 and t.wrap <= 8
  -- the flash table (palette rows)
  local fl = ok and lit(rom, S.tabLit)
  if ok and fl and fl >= 0x08000000 then
    t.pals = {}
    for i = 0, t.wrap - 1 do
      local v = rom:u8(fl - 0x08000000 + i)
      if v > 7 then ok = false end
      t.pals[i + 1] = v
    end
    ok = ok and t.pals[1] == t.pal0
  else
    ok = false
  end
  if not ok then check(false, "msword129: the Master Sword's receipt (white filter, count, flash)") return {} end
  check(true, "msword129: the Master Sword's receipt (white filter, count, flash)")
  return t
end

-- ------------------------------------------------------------ run time
local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.pals and t
end
M.T = T
local function on(game) return not M.disabled and T(game) ~= nil end

-- a new ceremony (the receipt's start; method 0)
function M.new(t)
  return { phase = "white", w = { countdown = 0, dls = t.dir0, init = true }, t = t.timer, cnt = t.cnt0, idx = 0,
           pal = t.pal0, msg = false }
end

-- one frame of the white filter (0x08132ADC); true when it has ended
function M.whiteStep(t, w)
  if w.init then w.init = nil return false end          -- the first frame: save / fill / direction, no step
  if w.dls == t.endMark then return true end
  w.countdown = w.countdown + 1
  if w.dls == 0 then
    if w.countdown == t.backEnd then w.dls = t.endMark end
  elseif w.countdown == t.whiteTop then
    w.dls = bxor(w.dls, t.flip)
  end
  return w.dls == t.endMark
end

-- the white level: the steps taken toward white (one 5-bit colour level a step, as DarkWorld.whiteLevel)
function M.whiteLevel(t, w)
  if not (w and w.countdown) or w.dls == t.endMark then return 0 end
  if w.dls == t.dir0 then return math.min(t.whiteTop, w.countdown) end
  return math.max(0, t.whiteTop - (w.countdown - t.whiteTop))
end

-- one running frame of the receipt (the executor's count, then the routine and its draw part):
-- returns "msg" on the message frame, "end" at the end, else nil; ms.pal is the frame's palette byte
function M.holdStep(t, ms)
  if ms.t > 0 then ms.t = ms.t - t.dec end
  if ms.t == t.zero then return "end" end
  ms.pal = t.pals[1]
  if ms.t <= t.fMin then
    ms.idx = 0
  else
    ms.cnt = ms.cnt - 1
    if ms.cnt < 0 then
      ms.cnt = t.reload
      ms.idx = ms.idx + 1
      if ms.idx == t.wrap then ms.idx = 0 end
      ms.pal = t.pals[ms.idx + 1]
    end
  end
  if ms.t == t.msgAt and not ms.msg then ms.msg = true return "msg" end
  return nil
end

-- Ambient114's Master Sword writes: the wind with its message (0x081187EA), 0xFF and the music at the
-- receipt's end for item 1 (0x081184CC / 0x081184D4) -- here at the count's end, as the cartridge
local function amb(game)
  local A = require("src.zelda.alttp.Ambient114")
  local at = A.T and A.T(game)
  if A.disabled or not (at and at.ms) then return nil end
  return A, at
end
local function finish(game, ended)
  game.msword129 = nil
  game.holdItem, game.groveHold = nil, nil
  game.mswordEnds129 = (game.mswordEnds129 or 0) + 1
  if ended then
    local A, at = amb(game)
    if A then A.off(game); A.music(game, at.ms.music) end
  end
end

-- the sword over Link's raised hand (Gift125's spot, Chest128's picture in the frame's palette byte)
function M.drawSword(game, ms)
  local C = require("src.zelda.alttp.Chest128")
  local g125 = require("src.zelda.alttp.Gift125")
  local t125 = g125.T(game)
  local cam = game.cam
  if not (t125 and cam and C.T(game)) then return false end
  local item = T(game).item
  local x, y = g125.spot(t125, item, game.link.x, game.link.y)
  M.override = { item = item, pal = ms.pal }
  local ok, res = pcall(C.draw, game, { item = item, x = x, y = y }, x - cam.x, y - cam.y)
  M.override = nil
  if ok and res then game.mswordDraws129 = (game.mswordDraws129 or 0) + 1 end
  return ok and res
end

function M.install(G)
  if G.msword129Installed then return end
  G.msword129Installed = true
  local GV = require("src.zelda.alttp.Grove")
  -- the receipt: the ceremony instead of the message at once
  local rc0 = GV.receive
  function GV.receive(game, ...)
    local t = T(game)
    if not (on(game) and t) then return rc0(game, ...) end
    game:getItem(GV.SWORD)
    game.holdItem = { item = GV.SWORD, t = 0 }
    game.groveHold = true
    game.msword129 = M.new(t)
    game.mswords129 = (game.mswords129 or 0) + 1
  end
  -- the flashing palette byte for the sword's picture
  local C = require("src.zelda.alttp.Chest128")
  local pic0 = C.picture
  function C.picture(t, t127, sizeT, item, anim, ...)
    local p = pic0(t, t127, sizeT, item, anim, ...)
    local o = M.override
    if o and type(p) == "table" and item == o.item and o.pal then p.pal = o.pal end
    return p
  end
  -- one frame of the ceremony in place of Link's (he is held; the text stops it)
  local esc0 = G.escapeOwFrame
  function G:escapeOwFrame(inp, ...)
    local ms = self.msword129
    if not ms then return esc0(self, inp, ...) end
    if M.disabled or not T(self) then finish(self) return esc0(self, inp, ...) end
    local t = T(self)
    self.link.moving = false
    if self.textBox then return true end
    if ms.phase == "white" then
      if M.whiteStep(t, ms.w) then ms.phase = "hold" end
      return true
    end
    local r = M.holdStep(t, ms)
    if r == "msg" then
      local msg = self.receiptMessage and self:receiptMessage(GV.SWORD)
      if msg then self:showMessage(msg) end
      self.mswordMsgs129 = (self.mswordMsgs129 or 0) + 1
      local A, at = amb(self)
      if A and msg and self.textBox and msg == require("src.zelda.alttp.Text").bmgIndex(at.ms.msg) then A.set(self, at.wind) end
    elseif r == "end" then
      finish(self, true)
    end
    return true
  end
  -- the world stands still while the receipt runs
  local ow0 = G.updateOwActors
  if ow0 then
    function G:updateOwActors(...)
      if self.msword129 and not M.disabled then return end
      return ow0(self, ...)
    end
  end
  local dr0 = G.updateDrops
  if dr0 then
    function G:updateDrops(...)
      if self.msword129 and not M.disabled then return end
      return dr0(self, ...)
    end
  end
  -- the sword over Link's head, drawn after him (not during the white filter)
  local dl0 = G.drawLink
  function G:drawLink(lk, tint, ...)
    local res = dl0(self, lk, tint, ...)
    local ms = self.msword129
    if ms and ms.phase == "hold" and lk == self.link and not tint and not M.disabled and T(self) then M.drawSword(self, ms) end
    return res
  end
  -- the white filter over the field, Link (and his sword) on top
  local xf0 = G.drawCrossfade
  function G:drawCrossfade(...)
    if xf0 then xf0(self, ...) end
    local ms = self.msword129
    local t = T(self)
    if not (ms and t and ms.phase == "white" and not M.disabled) then return end
    local lv = M.whiteLevel(t, ms.w)
    if lv <= 0 then return end
    local lg = love.graphics
    lg.push("all")
    lg.setBlendMode((M.whiteBlend and M.whiteBlend(t, ms.w, self)) or "lighten", "premultiplied")   -- r130: MSword130 (additive toward white)
    lg.setColor(lv / 31, lv / 31, lv / 31, 1)
    lg.rectangle("fill", -4096, -4096, 8192, 8192)
    lg.pop()
    self:drawLink(self.link)
    self.mswordWhite129 = lv
  end
end

return M
