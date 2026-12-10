-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 130: THE MASTER SWORD'S SPARKLE (ANCILLA 0x35) AND THE WHITE FILTER'S STEPS.
--
-- r129 (MSword129) left two parts of the Master Sword's receipt to the port:
--
-- 1. The sparkle. AncillaAdd_ItemReceipt (0x080AC8AC) for the Master Sword
--    calls AncillaAdd_MSCutscene(4, `movs r1, #n` 0x080ACCD4) (bl 0x080ACCD6 ->
--    0x080AD164): a free slot, its frame index +0xE29 = 0, its delay +0x1844 =
--    `movs r1, #n` 0x080AD196, its timer +0xE33 = `movs r1, #n` 0x080AD1A4, at
--    Link's y `subs r0, #n` (0x080AD1B0) and x `adds r0, #n` (0x080AD1C0).
--    The ancillae's executor (0x080BF12A) counts the timer down only in
--    submodule 0 (MSword129's `dec`), so the sparkle waits through the white
--    filter (submodule 0x2B runs nothing but the filter). Its routine (entry
--    type - 1 of the ancilla table 0x081717C4 -> 0x0811626C): a timer of 0
--    ends it (no draw); else the delay goes down a frame (`subs r0, #1`
--    0x081162A8) and while it is negative (s8, never reloaded) the frame
--    index steps (`cmp r0, #2` 0x081162BA -> 0, then + 1: 1, 2, 1, 2 ..);
--    Ancilla_PrepOamCoord (bl 0x081162CA -> 0x080C177C) gives the screen spot
--    and the floor's OAM priority (the table at the literal of 0x080BF17C);
--    with an index the routine puts `cmp r0, #n` (0x08116380) 8 x 8 OAMs:
--    entry (index - 1) * 4 + j of the y / x words and the char / flag bytes
--    at the literals of 0x08116312 / 0x08116326 / 0x0811633E / 0x08116344,
--    flags & `movs r4, #n` (0x0811634A) | the priority | `movs r6, #n`
--    (0x08116354, the palette).
-- 2. The white filter's colours. Its step (0x08131AF0) by direction (`cmp
--    r0, #2` 0x08131AFE): toward white (bl 0x08131B06 -> 0x081318E0) every
--    5-bit component that is not the target's goes up one level (`adds r0,
--    #1` 0x0813193E, the green / blue at + 0x20 / + 0x400): after n steps
--    min(c + n, 31) -- an additive fill, not the max of r129's lighten fill;
--    at the turn (`cmp r0, #0x1f` 0x08132AAE) the saved palette is copied back
--    into the target (bl 0x08132ABA, the literals of 0x08132AB2 / 0x08132AB4),
--    and back (bl 0x08131B44 -> 0x08131998) every component above it goes down
--    one level (`subs r0, #1` 0x081319F6) -- max(c, 31 - m): the lighten fill.
--    The five ranges stepped (the immediates of the calls at 0x08131B06 ..
--    0x08131B32) leave out BG colours 1-0x20 (the HUD's rows), OBJ row 5's
--    second half (the sword / shield colours) and OBJ row 7 (Link's): the
--    port's draw (the fill over the field, then the HUD, Link redrawn on top)
--    is that split when the imported ranges say so (checked at import).
--
-- All values from the import; ROM addresses as code constants.
-- OURS: the sparkle is drawn after the held sword (the OAM order of the two
-- slots is not traced); Link is drawn during the filter as r129 does.

local bit = require("bit")
local band, bor = bit.band, bit.bor

local M = { NAME = "msword130" }

M.SITES = {
  type = 0x080ACCD4, addCall = 0x080ACCD6, add = 0x080AD164, slotCall = 0x080AD172, slotFn = 0x080AB89C,
  delay0 = 0x080AD196, timer0 = 0x080AD1A4, dy = 0x080AD1B0, dx = 0x080AD1C0,
  ancTab = 0x081717C4, fn = 0x0811626C, dec = 0x081162A8, wrap = 0x081162BA, prepCall = 0x081162CA, prep = 0x080C177C,
  prepCall2 = 0x080C1794, prep2 = 0x080BF174, prioLit = 0x080BF17C,
  yLit = 0x08116312, xLit = 0x08116326, chLit = 0x0811633E, flLit = 0x08116344, mask = 0x0811634A, pal = 0x08116354,
  count = 0x08116380,
  dirCmp = 0x08131AFE, upCall = 0x08131B06, up = 0x081318E0, upAdd = 0x0813193E, backCall = 0x08131B44,
  back = 0x08131998, backSub = 0x081319F6, turnCmp = 0x08132AAE, restoreCall = 0x08132ABA, copy = 0x08135B7C,
  saveLit = 0x08132AB2, targetLit = 0x08132AB4, firstSave = 0x08132AEE, firstSrc = 0x08132AEC,
}
-- the five range calls: { r0 site, r1 site, call site } (movs, optionally followed by lsls)
M.RANGES = {
  { 0x08131B02, 0x08131B04, 0x08131B06 }, { 0x08131B0A, 0x08131B0C, 0x08131B0E }, { 0x08131B12, 0x08131B16, 0x08131B1A },
  { 0x08131B1E, 0x08131B22, 0x08131B26 }, { 0x08131B2A, 0x08131B2E, 0x08131B32 },
}

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit, blTarget = F.imm8, F.lit, F.blTarget
local function off(a) return a - 0x08000000 end
local function s16(v) return v >= 0x8000 and v - 0x10000 or v end

-- `movs rd, #a` (+ `lsls rd, rd, #s` right after it) -> a << s
local function movsVal(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x2000 then return nil end
  local rd, v = band(bit.rshift(h, 8), 7), band(h, 0xFF)
  local n = rom:u16(off(a) + 2)
  if band(n, 0xF800) == 0x0000 and band(n, 7) == rd and band(bit.rshift(n, 3), 7) == rd then
    v = bit.lshift(v, band(bit.rshift(n, 6), 0x1F))
  end
  return v
end
M.movsVal = movsVal

-- is colour index c (0..511: BG 0-255, OBJ 256-511) stepped by the filter?
function M.stepped(ranges, c)
  for _, r in ipairs(ranges or {}) do if c >= r[1] and c < r[2] then return true end end
  return false
end

-- the split the port draws: the field's BG rows 2-7 and the OBJ rows but Link's whitened, the HUD's rows and
-- Link's row / the sword-shield half row not
function M.splitOk(ranges)
  local S = M.stepped
  for c = 0x21, 0x7F do if not S(ranges, c) then return false end end
  for c = 1, 0x1F do if S(ranges, c) then return false end end
  for c = 0x170, 0x17F do if S(ranges, c) then return false end end
  for c = 0x158, 0x15F do if S(ranges, c) then return false end end
  for c = 0x100, 0x14F do if not S(ranges, c) then return false end end
  return true
end

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local t = {
    type = imm8(rom, S.type, 0xFF00, 0x2100), delay0 = imm8(rom, S.delay0, 0xFF00, 0x2100),
    timer0 = imm8(rom, S.timer0, 0xFF00, 0x2100), dy = imm8(rom, S.dy, 0xFF00, 0x3800), dx = imm8(rom, S.dx, 0xFF00, 0x3000),
    dec = imm8(rom, S.dec, 0xFF00, 0x3800), wrap = imm8(rom, S.wrap, 0xFF00, 0x2800), mask = imm8(rom, S.mask, 0xFF00, 0x2400),
    pal = imm8(rom, S.pal, 0xFF00, 0x2600), count = imm8(rom, S.count, 0xFF00, 0x2800),
    dirUp = imm8(rom, S.dirCmp, 0xFF00, 0x2800), upAdd = imm8(rom, S.upAdd, 0xFF00, 0x3000),
    backSub = imm8(rom, S.backSub, 0xFF00, 0x3800), turn = imm8(rom, S.turnCmp, 0xFF00, 0x2800),
  }
  local ok = true
  for _, k in ipairs({ "type", "delay0", "timer0", "dy", "dx", "dec", "wrap", "mask", "pal", "count", "dirUp", "upAdd",
                       "backSub", "turn" }) do
    if not t[k] then ok = false end
  end
  ok = ok and blTarget(rom, S.addCall) == S.add and blTarget(rom, S.slotCall) == S.slotFn
    and rom:u32(off(S.ancTab + (t.type - 1) * 4)) == S.fn + 1
    and blTarget(rom, S.prepCall) == S.prep and blTarget(rom, S.prepCall2) == S.prep2
    and blTarget(rom, S.upCall) == S.up and blTarget(rom, S.backCall) == S.back and blTarget(rom, S.restoreCall) == S.copy
    and t.dec == 1 and t.upAdd == 1 and t.backSub == 1 and t.wrap >= 2 and t.wrap <= 4 and t.count >= 1 and t.count <= 4
    and t.timer0 > 0 and t.pal % 2 == 0 and t.pal <= 14
  -- the turn copies the saved palette back into the target the first frame filled
  ok = ok and lit(rom, S.saveLit) and lit(rom, S.saveLit) == lit(rom, S.firstSave) and lit(rom, S.targetLit) == lit(rom, S.firstSrc)
  -- the white filter's own turn (MSword129's)
  local m129 = require("src.zelda.alttp.MSword129")
  ok = ok and t.turn == rom:u8(off(m129.SITES.whiteTop)) and t.dirUp == rom:u8(off(m129.SITES.dir0))
  -- the floor priority table, the OAM tables
  local pr = ok and lit(rom, S.prioLit)
  local L = {}
  for _, k in ipairs({ "yLit", "xLit", "chLit", "flLit" }) do L[k] = ok and lit(rom, S[k]) end
  if ok and pr and pr >= 0x08000000 and L.yLit and L.xLit and L.chLit and L.flLit then
    t.prio = { [0] = rom:u8(off(pr)), rom:u8(off(pr) + 1) }
    t.y, t.x, t.ch, t.fl = {}, {}, {}, {}
    for i = 0, t.wrap * t.count - 1 do
      t.y[i] = s16(rom:u16(off(L.yLit) + i * 2)); t.x[i] = s16(rom:u16(off(L.xLit) + i * 2))
      t.ch[i] = rom:u8(off(L.chLit) + i); t.fl[i] = rom:u8(off(L.flLit) + i)
      if math.abs(t.y[i]) > 32 or math.abs(t.x[i]) > 32 then ok = false end
    end
  else
    ok = false
  end
  -- the filter's ranges
  if ok then
    t.ranges = {}
    for _, r in ipairs(M.RANGES) do
      local a, b = movsVal(rom, r[1]), movsVal(rom, r[2])
      if not (a and b and a < b and b <= 0x200 and blTarget(rom, r[3]) == S.up) then ok = false break end
      t.ranges[#t.ranges + 1] = { a, b }
    end
    t.split = ok and M.splitOk(t.ranges) or false
  end
  if not ok then check(false, "msword130: the Master Sword's sparkle and the white filter's steps") return {} end
  check(true, "msword130: the Master Sword's sparkle and the white filter's steps")
  return t
end

-- ------------------------------------------------------------ run time
local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ch and t
end
M.T = T

-- AncillaAdd_MSCutscene at Link's spot
function M.new(t, lk)
  return { timer = t.timer0, delay = t.delay0, idx = 0, x = (lk.x or 0) + t.dx, y = (lk.y or 0) - t.dy, lower = lk.lower and true or false }
end

-- one executor frame (the timer first, then the routine); false once it ended
function M.step(t, s)
  if s.timer > 0 then s.timer = s.timer - 1 end
  if s.timer == 0 then s.idx = 0 return false end
  s.delay = s.delay - t.dec
  if s.delay < -128 then s.delay = s.delay + 256 end     -- the s8 byte
  if s.delay < 0 then
    if s.idx == t.wrap then s.idx = 0 end
    s.idx = s.idx + 1
  end
  return true
end

-- the OAMs at camera (cx, cy): { { x, y, char, flags }, ... }
function M.oams(t, s, cx, cy)
  local out = {}
  if (s.idx or 0) < 1 then return out end
  local pr = t.prio[s.lower and 1 or 0] or 0x20
  for j = 0, t.count - 1 do
    local i = (s.idx - 1) * t.count + j
    out[#out + 1] = { s.x + t.x[i] - cx, s.y + t.y[i] - cy, t.ch[i], bor(band(t.fl[i], t.mask), bor(pr, t.pal)) }
  end
  return out
end

function M.draw(game, s)
  local t = T(game)
  local cam = game.cam
  local spr = game.shadowSprites and game:shadowSprites()
  if not (t and s and cam and spr and spr.oam) then return 0 end
  local n = 0
  for _, o in ipairs(M.oams(t, s, cam.x, cam.y)) do
    if pcall(spr.oam, spr, o[1], o[2], o[3], o[4], 0) then n = n + 1 end
  end
  game.msSparkDraws130 = (game.msSparkDraws130 or 0) + n
  return n
end

-- the white fill's blend: additive toward white, lighten on the way back (when the ranges are the port's split)
function M.blend(game, t129, w)
  local t = T(game)
  if M.disabled or not (t and t.split and t129 and w) then return nil end
  if w.dls == t129.dir0 then return "add" end
  return "lighten"
end

function M.install(G)
  if G.msword130Installed then return end
  G.msword130Installed = true
  local m129 = require("src.zelda.alttp.MSword129")
  local GV = require("src.zelda.alttp.Grove")
  -- the sparkle starts with the receipt (it runs only after the filter)
  local rc0 = GV.receive
  function GV.receive(game, ...)
    local r = rc0(game, ...)
    local ms, t = game.msword129, T(game)
    if ms and t and not M.disabled and not ms.spark130 then
      ms.spark130 = M.new(t, game.link)
      game.msSparks130 = (game.msSparks130 or 0) + 1
    end
    return r
  end
  -- one executor frame with the receipt's own (submodule 0, no text)
  local hs0 = m129.holdStep
  function m129.holdStep(t129, ms, ...)
    local r = hs0(t129, ms, ...)
    local s = ms and ms.spark130
    if s and ms.t130 then   -- the import, handed over by the ceremony's frame below
      if not M.step(ms.t130, s) then ms.spark130 = nil end
    end
    return r
  end
  -- the ceremony's frame: hand the import to the step above
  local esc0 = G.escapeOwFrame
  function G:escapeOwFrame(inp, ...)
    local ms = self.msword129
    if ms and ms.spark130 then ms.t130 = (not M.disabled) and T(self) or nil end
    return esc0(self, inp, ...)
  end
  -- the sparkle after Link and the held sword
  local dl0 = G.drawLink
  function G:drawLink(lk, tint, ...)
    local res = dl0(self, lk, tint, ...)
    local ms = self.msword129
    local s = ms and ms.spark130
    if s and ms.phase == "hold" and lk == self.link and not tint and not M.disabled and (s.idx or 0) > 0 then
      pcall(M.draw, self, s)
    end
    return res
  end
  -- the white fill's blend
  m129.whiteBlend = function(t129, w, game) return M.blend(game, t129, w) end
end

return M
