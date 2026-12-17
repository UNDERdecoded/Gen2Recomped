-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 150: THE DUNGEON CAMERA AS THE CARTRIDGE MOVES IT (bounds, triggers,
-- the entrance's first screen).
--
-- Traced (scratch r150 kit, py145/tdis.py on the GBA code):
--   * The entrance loader (0x08078AC8, records of `movs r0, #0x2c` bytes at
--     the literal of 0x08078ACE): BG2VOFS (+0x958, the literal of 0x08078AF8)
--     = record +0x14 (`ldrh` 0x08078AF6), BG2HOFS = +0x12 (0x08078B14); the
--     camera's y trigger +0xB8C = record +0x1A plus `adds #0x20` (0x08078C30),
--     `#0x30` for the entrances of the `cmp r1, #n` chain 0x08078BA8.. and of
--     0x5C..0x5E / 0x63 / 0x71 (0x08078B80..), `#0x40` for entrance `cmp r1,
--     #0x59` (0x08078B52), `subs #0x10` when the scroll is 0x2000 (0x08078B46
--     / 0x08078C40); +0xB8E = it + `adds #2` (0x08078C50); the x trigger
--     +0xB90 = record +0x1C (0x08078C5C), +0xB92 = it + 2; the bound words
--     +0xB74..+0xB82 = record +2..+0x10 (0x08078CAA..0x08078CE4).
--   * The dungeon camera (0x0806CAC8..): y12 = ((link y - z) & `0x1FF`) +
--     `#0xc` (0x0806CB0C); moving up, while +0xB8C >= y12, moving down while
--     y12 >= +0xB8E (`adds r2, #4`, 0x0806CBA6), the scroll steps one pixel a
--     pixel of Link's speed toward the bound +0xB74[quadrant_fullsize_y / 2]
--     (up) / +0xB78[..] (down) (the literal of 0x0806CBB0): at the bound no
--     step, past it (down / up) set to it; each step moves +0xB8C by the step
--     and +0xB8E = +0xB8C + `#2` (0x0806CC4C). The x axis the same with
--     x8 = (link x & 0x1FF) + `#8` (0x0806CC6E), +0xB90 / +0xB92 and the
--     bounds +0xB7C[quadrant_fullsize_x / 2] / +0xB80[..] (0x0806CD18).
--   * Every entrance record's bound words (137, read at import): a quadrant
--     scrolls y from its top to top + 0x50, a full-height room 0 .. 0x150; a
--     quadrant holds x at its left + 8, a full-width room 8 .. 0x108 (Link's
--     house's record: its top at 0x130). The trigger sits 87 rows (y12) / 119
--     columns (x8) below / right of the scroll for most entrances.
-- Found: the port's camera centred Link (y + 12 at row 80, x + 8 at column
-- 120) every frame and clamped to the whole quadrant: it showed the room's
-- last 16 rows (a quadrant 96 rows down, a room 352) and the quadrant's
-- outer 8 columns (x 0 .. 16 in a quadrant), and the first screen of an
-- entrance was the centred one (a shop: camera y 352 instead of the
-- record's 336, Link at row 120 instead of 136; the clerk under the HUD).
-- Now: an entered room starts at its record's scroll / triggers / bounds;
-- the camera moves only when Link passes a trigger and stops at the
-- cartridge's bounds; a new room / quadrant (OURS: the port's transitions)
-- starts with Link just inside the most common triggers (87 / 119) and the
-- bounds the records give for its quadrant / full size.
-- OURS: Link's z is not subtracted (the port passes his ground spot); the
-- triggers set by the cartridge's own transitions / stairs (0x080722F0) are
-- not ported (the start above stands in); start points / continues use the
-- generic start.

local bit = require("bit")
local band = bit.band

local M = { NAME = "cam150" }

M.SITES = {
  recLen = 0x08078ACA, recLit = 0x08078ACE, recs = 0x08150EC4,
  scrY = 0x08078AF6, vofsLit = 0x08078AF8, scrX = 0x08078B14,
  trigY = 0x08078C2E, add20 = 0x08078C30, trigY30 = 0x08078C14, add30 = 0x08078C16,
  trigY40 = 0x08078B56, add40 = 0x08078B58, cmp59 = 0x08078B52,
  sub5c = 0x08078B80, cmpRange = 0x08078B86, cmp63 = 0x08078B8A, cmp71 = 0x08078B8E,
  scrTest = 0x08078B44, movs80 = 0x08078B46, lsls6 = 0x08078B48, trigYm = 0x08078C3E, sub10 = 0x08078C40,
  chain = 0x08078BA8, hiAdd = 0x08078C50, trigX = 0x08078C5C,
  bounds = { 0x08078CAA, 0x08078CB2, 0x08078CBA, 0x08078CC2, 0x08078CCA, 0x08078CD4, 0x08078CDC, 0x08078CE4 },
  spLit = 0x08078F7A, spRecs = 0x08150D24, spScr = 0x08078F98, spTrig = 0x08079022, spTrigLit = 0x08079024, spHi = 0x0807902E,
  spOpenLit = 0x08078FD0, spOpenCmp = 0x08078FD8, spOpenScr = 0x08078FDC,
  mask = 0x0806CB06, add12 = 0x0806CB0C, add8 = 0x0806CC6E, hi2 = 0x0806CC4C,
  trigLit = 0x0806CB36, yBoundLit = 0x0806CBB0, downY = 0x0806CBA6, xBoundLit = 0x0806CD18, rightX = 0x0806CD0E,
}
M.COUNT = 0x89
M.SP_COUNT = 8   -- the starting points' records (RomMap's 7 and Start140's record 7)

local F
local function helpers() F = F or require("src.zelda.alttp.Fairy123"); return F end
local function off(a) return a - 0x08000000 end
-- ldrh rd, [rn, #imm]: the offset, else nil
local function ldrhOff(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x8800 then return nil end
  return band(bit.rshift(h, 6), 31) * 2
end

local function mostCommon(list)
  local n, best, bn = {}, nil, -1
  for _, v in ipairs(list) do n[v] = (n[v] or 0) + 1; if n[v] > bn then best, bn = v, n[v] end end
  return best
end

function M.extract(rom, R, check)
  if not (rom and rom.data) then if check then check(false, "cam150: no ROM") end return {} end
  local H = helpers()
  local imm8, lit = H.imm8, H.lit
  local S = M.SITES
  local t = {}
  local len = imm8(rom, S.recLen, 0xFF00, 0x2000)
  local ok = len == 0x2C and lit(rom, S.recLit) == S.recs and lit(rom, S.vofsLit) == 0x958
    and ldrhOff(rom, S.scrY) == 0x14 and ldrhOff(rom, S.scrX) == 0x12
    and ldrhOff(rom, S.trigY) == 0x1A and ldrhOff(rom, S.trigY30) == 0x1A and ldrhOff(rom, S.trigY40) == 0x1A
    and ldrhOff(rom, S.trigYm) == 0x1A and ldrhOff(rom, S.trigX) == 0x1C and ldrhOff(rom, S.scrTest) == 0x14
  local a20, a30, a40 = imm8(rom, S.add20, 0xFF00, 0x3000), imm8(rom, S.add30, 0xFF00, 0x3100), imm8(rom, S.add40, 0xFF00, 0x3000)
  local s10 = imm8(rom, S.sub10, 0xFF00, 0x3800)
  local e59 = imm8(rom, S.cmp59, 0xFF00, 0x2900)
  local r0, rn = imm8(rom, S.sub5c, 0xFF00, 0x3800), imm8(rom, S.cmpRange, 0xFF00, 0x2800)
  local e63, e71 = imm8(rom, S.cmp63, 0xFF00, 0x2900), imm8(rom, S.cmp71, 0xFF00, 0x2900)
  local m80 = imm8(rom, S.movs80, 0xFF00, 0x2000)
  local sh = rom:u16(off(S.lsls6))
  local hiAdd = imm8(rom, S.hiAdd, 0xFF00, 0x3000)
  ok = ok and a20 and a30 and a40 and s10 and e59 and r0 and rn and e63 and e71 and m80 and band(sh, 0xF83F) == 0 and hiAdd and true or false
  local scr2000 = m80 and m80 * 2 ^ band(bit.rshift(sh, 6), 31)
  -- the +0x30 chain: `cmp r1, #n` / `beq` pairs, the last one followed by `bne`
  local list = {}
  do
    local a = S.chain
    for _ = 1, 64 do
      local c, b = rom:u16(off(a)), rom:u16(off(a) + 2)
      if band(c, 0xFF00) ~= 0x2900 then ok = false break end
      list[band(c, 0xFF)] = true
      if band(b, 0xFF00) == 0xD100 then break end
      if band(b, 0xFF00) ~= 0xD000 then ok = false break end
      a = a + 4
    end
  end
  local bOff = {}
  for i, a in ipairs(S.bounds) do bOff[i] = ldrhOff(rom, a); ok = ok and bOff[i] == i * 2 end
  -- the dungeon camera
  t.mask = lit(rom, S.mask)
  t.add12 = imm8(rom, S.add12, 0xFF00, 0x3000)
  t.add8 = imm8(rom, S.add8, 0xFF00, 0x3000)
  t.hi = imm8(rom, S.hi2, 0xFF00, 0x3000)
  ok = ok and t.mask == 0x1FF and t.add12 and t.add8 and t.hi and lit(rom, S.trigLit) == 0xB8C
    and lit(rom, S.yBoundLit) == 0xB74 and lit(rom, S.xBoundLit) == 0xB7C
    and imm8(rom, S.downY, 0xFF00, 0x3200) == 4 and imm8(rom, S.rightX, 0xFF00, 0x3200) == 4 and hiAdd == t.hi
  if ok then
    t.ent = {}
    local qy, fy, qx, fx, oy, ox = {}, {}, {}, {}, {}, {}
    for i = 0, M.COUNT - 1 do
      local o = off(S.recs) + i * len
      local w = function(k) return rom:u16(o + k) end
      local sy = w(0x14)
      local adj = a20
      if sy == scr2000 then adj = -s10
      elseif i == e59 then adj = a40
      elseif (i - r0 >= 0 and i - r0 <= rn) or i == e63 or i == e71 or list[i] then adj = a30 end
      local e = { sy = band(sy, 0x1FF), sx = band(w(0x12), 0x1FF), ty = band(w(0x1A) + adj, 0x1FF), tx = band(w(0x1C), 0x1FF),
                  by = {}, bx = {}, room = w(0), ly = band(w(0x16), 0x1FF), lx = band(w(0x18), 0x1FF) }
      for k = 0, 3 do e.by[k] = band(w(2 + k * 2), 0x1FF); e.bx[k] = band(w(0xA + k * 2), 0x1FF) end
      t.ent[i] = e
      -- the quadrant span (a1 - a0) and the full room's ends, the trigger offsets
      qy[#qy + 1] = (e.by[2] - e.by[0]) % 0x200; fy[#fy + 1] = e.by[3]
      qx[#qx + 1] = e.bx[0] % 0x100; fx[#fx + 1] = e.bx[3]
      oy[#oy + 1] = (e.ty - e.sy) % 0x200; ox[#ox + 1] = (e.tx - e.sx) % 0x200
    end
    -- the starting points' loader (0x08078F7A..): the same record fields, the trigger without an adjustment, the opening's
    -- scroll (story byte +0x165E `cmp r0, #0`) from the literal of 0x08078FDC
    local spOk = lit(rom, S.spLit) == S.spRecs and ldrhOff(rom, S.spScr) == 0x14 and ldrhOff(rom, S.spTrig) == 0x1A
      and lit(rom, S.spTrigLit) == 0xB8C and imm8(rom, S.spHi, 0xFF00, 0x3100) == hiAdd and lit(rom, S.spOpenLit) == 0x165E
      and imm8(rom, S.spOpenCmp, 0xFF00, 0x2800) == 0
    local openScr = lit(rom, S.spOpenScr)
    ok = ok and spOk and openScr ~= nil and true or false
    if ok then
      t.openScrollY = band(openScr, 0x1FF)
      t.sp = {}
      for i = 0, M.SP_COUNT - 1 do
        local o = off(S.spRecs) + i * len
        local w = function(k) return rom:u16(o + k) end
        local e = { sy = band(w(0x14), 0x1FF), sx = band(w(0x12), 0x1FF), ty = band(w(0x1A), 0x1FF), tx = band(w(0x1C), 0x1FF),
                    by = {}, bx = {}, room = w(0), ly = band(w(0x16), 0x1FF), lx = band(w(0x18), 0x1FF) }
        for k = 0, 3 do e.by[k] = band(w(2 + k * 2), 0x1FF); e.bx[k] = band(w(0xA + k * 2), 0x1FF) end
        t.sp[i] = e
      end
    end
    t.qSpanY, t.fullBottom, t.qLeftX, t.fullRight = mostCommon(qy), mostCommon(fy), mostCommon(qx), mostCommon(fx)
    t.offY, t.offX = mostCommon(oy), mostCommon(ox)
    ok = ok and t.qSpanY > 0 and t.qSpanY < 0x100 and t.fullBottom > 0x100 and t.qLeftX < 0x40 and t.fullRight > 0x100
      and t.offY > 0 and t.offY < 160 and t.offX > 0 and t.offX < 240
  end
  if check then check(ok == true, "cam150: the entrance loader's camera fields / adjustments and the dungeon camera's mask / triggers / bounds (immediates, literals, record offsets checked)") end
  if not ok then return {} end
  t.ok = true
  return t
end

local function T(data)
  local t = data and data.t and data.t[M.NAME]
  return t and t.ok and t
end
M.T = T

-- the bounds (top, bottom, left, right) for an Interior's area: the entered record's words while in its first
-- quadrant, else the records' common rule
function M.bounds(t, inside, rec)
  local x0, y0, x1, y1 = inside:area()
  local fullY, fullX = (y1 - y0) > 256, (x1 - x0) > 256
  local top, bottom, left, right
  if fullY then top, bottom = 0, t.fullBottom else top, bottom = y0, y0 + t.qSpanY end
  if fullX then left, right = t.qLeftX, t.fullRight else left = x0 + t.qLeftX; right = left end
  if rec then
    local iy, ix = fullY and 1 or 0, fullX and 1 or 0
    local rt, rb, rl, rr = rec.by[iy], rec.by[iy + 2], rec.bx[ix], rec.bx[ix + 2]
    -- (a record pair used only in its own quadrant: right < left in a few)
    if rt <= rb and rt >= y0 and rb <= y1 then top, bottom = rt, rb end
    if rl <= rr and rl >= x0 and rr <= x1 then left, right = rl, rr end
  end
  return top, bottom, left, right
end

-- one axis of the dungeon camera for a move of d pixels: v = scroll, tr = the low trigger, p = y12 / x8
function M.axis(t, v, tr, p, d, lo, hi)
  local n = math.abs(d)
  for _ = 1, n do
    local hit
    if d < 0 then hit = tr >= p else hit = p >= tr + t.hi end
    if hit then
      local bound = d < 0 and lo or hi
      if v ~= bound then
        if d > 0 and v >= bound then v = bound
        elseif d < 0 and v < bound then v = bound
        else
          v = v + (d < 0 and -1 or 1)
          tr = tr + (d < 0 and -1 or 1)
        end
      end
    end
  end
  return v, tr
end

local function keyOf(inside)
  local x0, y0, x1, y1 = inside:area()
  return inside.room * 65536 + x0 * 1024 + y0 * 4 + ((x1 - x0) > 256 and 2 or 0) + ((y1 - y0) > 256 and 1 or 0)
end

-- the starting point record an Interior was made from (nil: an entrance's)
local function spIndex(t, inside)
  local list = inside.data and inside.data.roomIdx and inside.data.roomIdx.startPoints
  if not (list and t.sp) or type(inside.entrance) ~= "table" then return nil end
  for i = 0, M.SP_COUNT - 1 do if list[i + 1] == inside.entrance then return i end end
  return nil
end
M.spIndex = spIndex

-- the camera state for Link at (lx, ly): a new one for a new room / area, the entered record's at an entrance or a
-- starting point (ctx.open: the opening, story byte 0 -> the loader's own scroll); commit marks the first start done
function M.start(t, inside, lx, ly, commit, ctx)
  local rec
  local spi = not inside.cam150Started and spIndex(t, inside)
  if spi and t.sp[spi] and t.sp[spi].room == inside.room then
    rec = t.sp[spi]
    if ctx and ctx.open then
      local r2 = {}
      for k, v in pairs(rec) do r2[k] = v end
      r2.sy = t.openScrollY
      rec = r2
    end
  elseif inside.entranceId and not inside.cam150Started then
    local e = t.ent[inside.entranceId]
    -- (Link at the record's own spot: an entrance, not a starting point / continue / checkpoint elsewhere)
    -- (the opening's entrance load tucks Link into bed after it: the record holds there too)
    if e and e.lx and e.room == inside.room and ((math.abs(lx - e.lx) <= 16 and math.abs(ly - e.ly) <= 16) or (ctx and ctx.open)) then rec = e end
  end
  if commit then inside.cam150Started = true end
  local top, bottom, left, right = M.bounds(t, inside, rec)
  local y12, x8 = band(ly, t.mask) + t.add12, band(lx, t.mask) + t.add8
  local st = { key = keyOf(inside), top = top, bottom = bottom, left = left, right = right, lx = lx, ly = ly, rec = rec and true }
  if rec then
    st.vy, st.ty, st.vx, st.tx = rec.sy, rec.ty, rec.sx, rec.tx
  else
    st.vy = math.max(top, math.min(bottom, y12 - t.offY - 1))
    st.vx = math.max(left, math.min(right, x8 - t.offX - 1))
    st.ty, st.tx = st.vy + t.offY, st.vx + t.offX
  end
  return st
end

-- the state after Link moved to (lx, ly) (pure)
function M.advance(t, st, lx, ly)
  local dy, dx = ly - st.ly, lx - st.lx
  if dy == 0 and dx == 0 then return st end
  local n = { key = st.key, top = st.top, bottom = st.bottom, left = st.left, right = st.right, lx = lx, ly = ly, rec = st.rec }
  n.vy, n.ty = M.axis(t, st.vy, st.ty, band(ly, t.mask) + t.add12, dy, st.top, st.bottom)
  n.vx, n.tx = M.axis(t, st.vx, st.tx, band(lx, t.mask) + t.add8, dx, st.left, st.right)
  return n
end

M.JUMP = 24   -- a move longer than this (stairs, pits, a reload) starts a new state (OURS)

-- the state for this call: the kept one advanced, or a new one
function M.stateFor(t, inside, lx, ly, commit, ctx)
  local st = inside.cam150
  if not st or st.key ~= keyOf(inside) or math.abs(lx - st.lx) > M.JUMP or math.abs(ly - st.ly) > M.JUMP then
    return M.start(t, inside, lx, ly, commit, ctx), true
  end
  return M.advance(t, st, lx, ly), false
end

function M.install(G)
  if G.cam150Installed then return end
  G.cam150Installed = true
  local I = require("src.zelda.alttp.Interior")
  local cam0 = I.camera
  function I:camera(lx, ly, W, H, ...)
    local t = not M.disabled and T(self.data)
    if not (t and W == 240 and H == 160) then return cam0(self, lx, ly, W, H, ...) end
    -- the holds of the spiral stairs (Stair136) and a Wallmaster's grab (Wm92) keep the camera's input
    local c = self.camAt136
    if c then lx, ly = c[1], c[2] end
    local okW, Wm = pcall(require, "src.zelda.alttp.Wm92")
    if okW and Wm.camPos then lx, ly = Wm.camPos(self, lx, ly) end
    local st = M.stateFor(t, self, lx, ly, false, self.cam150Ctx)
    return st.vx, st.vy
  end
  -- the state moves with Link once a frame (after the frame's update)
  local up0 = G.update
  function G:update(...)
    local r = up0(self, ...)
    local inside = self.interior
    local t = not M.disabled and inside and self.state == "room" and T(self.data)
    if t and not self.roomScroll and self.link then
      local lx, ly = self.link.x, self.link.y
      if inside.camAt136 then lx, ly = inside.camAt136[1], inside.camAt136[2] end
      local okW, Wm = pcall(require, "src.zelda.alttp.Wm92")
      if okW and Wm.camPos then lx, ly = Wm.camPos(inside, lx, ly) end
      if not inside.cam150Started and not inside.cam150Ctx then
        -- the opening: the story byte 0 (the port's opening / Link in bed)
        inside.cam150Ctx = { open = (self.opening ~= nil or self.bed142 ~= nil) and (self.progress and not self.progress.sword) }
      end
      inside.cam150 = M.stateFor(t, inside, lx, ly, true, inside.cam150Ctx)
      self.cam150Steps = (self.cam150Steps or 0) + 1
    end
    return r
  end
end

return M
