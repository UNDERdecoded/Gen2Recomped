-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 142: LINK IN BED AT THE OPENING (the sleeping / sitting pose, the
-- bedspread, the snores, the getting up).
--
-- Traced on the GBA (zelda3 names for reference):
--   * The entrance load's opening branch (Dark141: progress 0, flag 0x10
--     clear) ends with `bl` 0x0809B7E4 (0x080703EC) = Link_TuckIntoBed:
--     link y (+0x16C0) = the literal of 0x0809B7F0, link x (+0x16C4) = `movs
--     r0, #n` / `lsls #4` (0x0809B7F8 / 0x0809B7FA), the handler state
--     (+0x1718) `movs r0, #n` 0x0809B802 (AsleepInBed), the bed state
--     (+0x180E) and the pose (+0x180F) 0, the countdown (+0x1806) `movs r0,
--     #n` 0x0809B816, then AncillaAdd_Blanket(`movs r0, #n` 0x0809B81A,
--     `bl` 0x080AD294).
--   * AncillaAdd_Blanket (0x080AD294): slot 0, y = the literal of 0x080AD2E0,
--     x = the literal of 0x080AD2E4 `subs r0, #n` (0x080AD2E8).
--   * The bedspread's draw (the literal of 0x0811959C: eight char words, the
--     literal of 0x081195A2: eight flag bytes, ORed with `movs r4, #n`
--     0x081195AC): pose 0 (`cmp r0, #0` 0x0811954A) entries 0-3 in OAM region
--     B (behind Link), else entries `movs r0, #n` (0x0811957C) on in region A
--     (in front); four 16 x 16 at (x, y) (x + 16, y) (x, y + 8) (x + 16,
--     y + 8).
--   * The bed state table (the literal of 0x0809E8DA): state 0 0x0809E8B0
--     snores (frame +0x996 & `movs r0, #n` 0x0809E8BA clear -> AncillaAdd_
--     Snoring(`movs r1, #n` 0x0809E8C4, slot limit `movs r0, #n`
--     0x0809E8C2)); state 1 0x0809B83C: with no submodule (+0x9AD) the
--     countdown runs out, then a newly pressed key ((+0x547 & `movs r0, #n`
--     0x0809B862) | +0x547 << 4 | +0x546) & `movs r1, #n` 0x0809B882 -> the
--     pose + 1, facing `movs r0, #n` 0x0809B898, state 2, countdown `movs
--     r0, #n` 0x0809B8A6; state 2 0x0809B8D0: when the countdown runs out the
--     recoil: vel y / x / z `movs` 0x0809B8E8 / 0x0809B8F0 / 0x0809B8F8, the
--     timer `movs r0, #n` 0x0809B906, the handler state `movs r0, #n`
--     0x0809B916 (RecoilOther).
--   * The uncle's state 1 end (0x080F30A0..0x080F30D8, Dark141's brightening)
--     adds 1 to the pose and the bed state and sets link y's bytes `movs r0,
--     #n` 0x080F30C6 / 0x080F30CE (Link sits up).
--   * LinkOam (0x080A405C): state `cmp r0, #n` and pose `cmp r1, #n`
--     (0x080A4068) not reached -> the pose row `movs r5, #n` 0x080A4060 at
--     the pose; no shadow in that state.
--   * The snore (AncillaAdd_Snoring 0x080AD320: y vel `movs r1, #n`
--     0x080AD352, timer 0x080AD360, x vel 0x080AD36E, step 0x080AD37C, spot
--     link + `adds r0, #n` 0x080AD398 / 0x080AD388; its draw 0x08119640:
--     the frame advances when the timer runs out (`movs r0, #n` 0x08119672,
--     `cmp r0, #n` 0x0811966C), x vel += step, flipped past `cmp r2, #n`
--     0x081196A0, gone at link y `subs r0, #n` 0x081196DE, the item strip's
--     frame from the literal of 0x081196F2, one OAM word the literal of
--     0x08119718).
-- Found: the port started the opening with Link standing beside the bed
-- (starting point 0's spot), walking while the uncle spoke.
-- Now: the opening tucks Link into bed: the sleeping pose and the bedspread
-- behind him with the snores, sitting up (pose 1, the spread in front) when
-- the brightening ends, held until the uncle's text is gone and the countdown
-- out, then a key press -> pose 2 facing right, the countdown, the recoil hop
-- out of bed.
-- OURS: the GBA's key bytes are the port's newly pressed a / b / select / l /
-- r / directions (start left out as the mask leaves the SNES's start out); the
-- item menu keeps its own SELECT check first; the uncle's walk out is not
-- ported (he stays until the room is left, as before).

local bit = require("bit")
local band, rshift = bit.band, bit.rshift

local M = { NAME = "bed142" }

M.SITES = {
  tuckCall = 0x080703EC, tuck = 0x0809B7E4, yLit = 0x0809B7F0, xMovs = 0x0809B7F8, xShift = 0x0809B7FA,
  state = 0x0809B802, cd0 = 0x0809B816, blType = 0x0809B81A, blCall = 0x0809B81C, blAdd = 0x080AD294,
  blY = 0x080AD2E0, blX = 0x080AD2E4, blXSub = 0x080AD2E8,
  charLit = 0x0811959C, flagLit = 0x081195A2, orMovs = 0x081195AC, poseCmp = 0x0811954A, jMovs = 0x0811957C,
  stTab = 0x0809E8DA, s0 = 0x0809E8B0, s1 = 0x0809B83C, s2 = 0x0809B8D0,
  snMask = 0x0809E8BA, snSlot = 0x0809E8C2, snType = 0x0809E8C4,
  keyH = 0x0809B862, keyMask = 0x0809B882, face = 0x0809B898, cd1 = 0x0809B8A6,
  vy = 0x0809B8E8, vx = 0x0809B8F0, vz = 0x0809B8F8, timer = 0x0809B906, next = 0x0809B916,
  awakeLo = 0x080F30C6, awakeHi = 0x080F30CE,
  oamState = 0x080A405C, oamRow = 0x080A4060, oamPose = 0x080A4068,
  zYv = 0x080AD352, zTimer = 0x080AD360, zXv = 0x080AD36E, zStep = 0x080AD37C, zDy = 0x080AD388, zDx = 0x080AD398,
  zReset = 0x08119672, zCap = 0x0811966C, zOsc = 0x081196A0, zRise = 0x081196DE, zFrames = 0x081196F2, zOam = 0x08119718,
}

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit, blTarget = F.imm8, F.lit, F.blTarget
local function off(a) return a - 0x08000000 end
local function s8(v) return v >= 128 and v - 256 or v end

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local t = {}
  local ok = true
  local function need(c, what) if not c then ok = false; check(false, "bed142: " .. what) end end
  local movs, cmp, adds, subs = 0x2000, 0x2800, 0x3000, 0x3800
  local W = 0xF800
  -- the tuck
  need(blTarget(rom, S.tuckCall) == S.tuck, "the opening's call to the tuck")
  t.y = lit(rom, S.yLit)
  local xi, sh = imm8(rom, S.xMovs, W, movs), rom:u16(off(S.xShift))
  need(t.y and xi and band(sh, 0xF83F) == 0, "the bed spot (literal, movs / lsls)")
  if xi then t.x = xi * 2 ^ band(rshift(sh, 6), 31) end
  t.state = imm8(rom, S.state, W, movs)
  t.cd0 = imm8(rom, S.cd0, W, movs)
  t.blType = imm8(rom, S.blType, W, movs)
  need(t.state and t.cd0 and t.blType and blTarget(rom, S.blCall) == S.blAdd, "the state / countdown / bedspread call")
  -- the bedspread
  t.by = lit(rom, S.blY)
  local bx0, bsub = lit(rom, S.blX), rom:u16(off(S.blXSub))
  need(t.by and bx0 and band(bsub, 0xFF00) == subs, "the bedspread's spot")
  if bx0 then t.bx = bx0 - band(bsub, 0xFF) end
  local ca, fa = lit(rom, S.charLit), lit(rom, S.flagLit)
  t.chars, t.flags = {}, {}
  if ca and fa and ca >= 0x08000000 and fa >= 0x08000000 then
    for i = 0, 7 do
      t.chars[i + 1] = rom:u16(off(ca) + i * 2)
      t.flags[i + 1] = rom:u8(off(fa) + i)
    end
  end
  t.orFlags = imm8(rom, S.orMovs, W, movs)
  t.j1 = imm8(rom, S.jMovs, W, movs)
  need(#t.chars == 8 and t.orFlags and t.j1 and imm8(rom, S.poseCmp, W, cmp) == 0, "the bedspread's chars / flags / pose rule")
  -- the bed states
  local tab = lit(rom, S.stTab)
  need(tab and rom:u32(off(tab)) == S.s0 + 1 and rom:u32(off(tab) + 4) == S.s1 + 1 and rom:u32(off(tab) + 8) == S.s2 + 1,
    "the bed state table")
  t.snMask = imm8(rom, S.snMask, W, movs)
  t.snSlot = imm8(rom, S.snSlot, W, movs)
  t.snType = imm8(rom, S.snType, W, movs)
  t.keyH = imm8(rom, S.keyH, W, movs)
  t.keyMask = imm8(rom, S.keyMask, W, movs)
  t.face = imm8(rom, S.face, W, movs)
  t.cd1 = imm8(rom, S.cd1, W, movs)
  need(t.snMask and t.snSlot and t.snType and t.keyH and t.keyMask and t.face and t.cd1, "the snore / key / facing / countdown")
  t.vy, t.vx, t.vz = imm8(rom, S.vy, W, movs), imm8(rom, S.vx, W, movs), imm8(rom, S.vz, W, movs)
  t.timer, t.next = imm8(rom, S.timer, W, movs), imm8(rom, S.next, W, movs)
  need(t.vy and t.vx and t.vz and t.timer and t.next, "the hop out of bed")
  local lo, hi = imm8(rom, S.awakeLo, W, movs), imm8(rom, S.awakeHi, W, movs)
  need(lo and hi, "the sitting spot")
  if lo and hi then t.awakeY = hi * 256 + lo end
  need(imm8(rom, S.oamState, W, cmp) == t.state, "LinkOam's bed state")
  t.row = imm8(rom, S.oamRow, W, movs)
  t.pose2 = imm8(rom, S.oamPose, W, cmp)
  need(t.row and t.pose2, "LinkOam's pose row / pose bound")
  -- the snore
  t.zYv, t.zXv, t.zStep = imm8(rom, S.zYv, W, movs), imm8(rom, S.zXv, W, movs), imm8(rom, S.zStep, W, movs)
  t.zTimer, t.zReset = imm8(rom, S.zTimer, W, movs), imm8(rom, S.zReset, W, movs)
  t.zCap, t.zOsc = imm8(rom, S.zCap, W, cmp), imm8(rom, S.zOsc, W, cmp)
  t.zDy, t.zDx = imm8(rom, S.zDy, W, adds), imm8(rom, S.zDx, W, adds)
  t.zRise = imm8(rom, S.zRise, W, subs)
  local fr = lit(rom, S.zFrames)
  t.zOam = lit(rom, S.zOam)
  t.zFrames = {}
  if fr and fr >= 0x08000000 and t.zCap then
    for i = 0, t.zCap - 1 do t.zFrames[i + 1] = rom:u8(off(fr) + i) end
  end
  need(t.zYv and t.zXv and t.zStep and t.zTimer and t.zReset and t.zCap and t.zOsc and t.zDy and t.zDx and t.zRise
       and t.zOam and #t.zFrames == t.zCap, "the snore's motion / frames / OAM word")
  if t.zYv then t.zYv, t.zXv, t.zStep = s8(t.zYv), s8(t.zXv), s8(t.zStep) end
  if not ok then return {} end
  t.ok = true
  check(true, "bed142: Link in bed at the opening (tuck, bedspread, snore, getting up)")
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T

-- a new bed state (the tuck)
function M.tuck(t)
  return { phase = 0, pose = 0, cd = t.cd0, frames = 0 }
end

-- sat up (the uncle's state 1 end)
function M.awaken(t, st)
  if st.phase ~= 0 then return false end
  st.phase, st.pose = 1, st.pose + 1
  return true
end

-- the GBA's key test: newly pressed (H & keyH) | H << 4 | L, & keyMask
function M.keyHit(t, h, l)
  return band(bit.bor(band(h, t.keyH), band(h * 16, 0xFF), l), t.keyMask) ~= 0
end

-- the port's newly pressed keys as the SNES's two bytes (H: B Y Sel Start
-- Up Down Left Right; L: A X L R)
function M.keyBytes(pressed)
  local h, l = 0, 0
  if pressed("b") then h = h + 0x80 end
  if pressed("select") then h = h + 0x20 end
  if pressed("start") then h = h + 0x10 end
  if pressed("up") then h = h + 0x08 end
  if pressed("down") then h = h + 0x04 end
  if pressed("left") then h = h + 0x02 end
  if pressed("right") then h = h + 0x01 end
  if pressed("a") then l = l + 0x80 end
  if pressed("l") then l = l + 0x20 end
  if pressed("r") then l = l + 0x10 end
  return h, l
end

-- one frame of the bed states; free = no submodule (no text); returns an
-- action: "snore", "up", "hop" or nil
function M.step(t, st, frame, free, h, l)
  st.frames = st.frames + 1
  if st.phase == 0 then
    if band(frame, t.snMask) == 0 then return "snore" end
    return nil
  end
  if st.phase == 1 then
    if not free then return nil end
    st.cd = st.cd - 1
    if st.cd >= 0 then return nil end
    st.cd = 0
    if M.keyHit(t, h, l) then
      st.pose, st.phase, st.cd = st.pose + 1, 2, t.cd1
      return "up"
    end
    return nil
  end
  if st.phase == 2 then
    st.cd = st.cd - 1
    if st.cd < 0 then st.phase = 3 return "hop" end
  end
  return nil
end

-- the hop out of bed: the handler state the cartridge sets is RecoilOther,
-- whose frames skip Link_HandleDiagonalCollision / Link_HandleCardinalCollision
-- (LinkState_Recoil with state 6): the move takes no walls; z rises at vz / 16
-- px, 2 less a frame (Player_ChangeZ, before the move), the timer held at 1 until Link is down
-- (Link_HandleRecoilAndTimer)
function M.hop(t)
  return { vx = t.vx, vy = t.vy, vz = t.vz, t = t.timer, sx = 0, sy = 0, fz = 0, frames = 0 }
end
local function fix16(acc, v)
  acc = acc + v
  local m = (acc >= 0) and math.floor(acc / 16) or -math.floor(-acc / 16)
  return m, acc - m * 16
end
-- one frame; false when Link is down
function M.hopStep(r, lk)
  r.frames = r.frames + 1
  if not (r.vz < 0 and (lk.z or 0) == 0) then r.vz = r.vz - 2 end   -- Player_ChangeZ before the move
  local mz
  mz, r.fz = fix16(r.fz, r.vz)
  lk.z = math.max(0, (lk.z or 0) + mz)
  local mx, my
  mx, r.sx = fix16(r.sx, r.vx)
  my, r.sy = fix16(r.sy, r.vy)
  lk.x, lk.y = lk.x + mx, lk.y + my
  r.t = r.t - 1
  if r.t <= 0 and not ((lk.z or 0) <= 0 and r.vz < 0) then r.t = 1 end
  if r.t <= 0 then lk.z = 0 return false end
  return true
end

-- a snore ancilla at Link's spot
function M.snore(t, lx, ly)
  return { x = lx + t.zDx, y = ly + t.zDy, sx = 0, sy = 0, vx = t.zXv, vy = t.zYv, step = t.zStep, timer = t.zTimer, frame = 0 }
end

-- one frame of a snore; false when it is gone
local function move(pos, sub, vel)
  local v = sub + vel * 16
  local whole = (v >= 0) and math.floor(v / 256) or -math.floor(-v / 256)
  return pos + whole, v - whole * 256
end
function M.snoreStep(t, z, ly)
  z.timer = z.timer - 1
  if z.timer < 0 then
    if z.frame + 1 ~= t.zCap then z.frame = z.frame + 1 end
    z.timer = t.zReset
  end
  z.vx = z.vx + z.step
  if math.abs(z.vx) > t.zOsc then z.step = -z.step end
  z.y, z.sy = move(z.y, z.sy, z.vy)
  z.x, z.sx = move(z.x, z.sx, z.vx)
  if ly - t.zRise >= z.y then return false end
  return true
end

-- the bedspread's four entries for a pose: { dx, dy, char, flags }
function M.spread(t, pose)
  local list = {}
  local j = (pose ~= 0) and t.j1 or 0
  local x, y = 0, 0
  for i = 3, 0, -1 do
    list[#list + 1] = { x, y, t.chars[j + 1], bit.bor(t.flags[j + 1], t.orFlags) }
    j = j + 1
    x = x + 16
    if i == 2 then x, y = x - 32, y + 8 end
  end
  return list
end

local function pressedFn(game)
  local inp = game.input
  return function(b) return inp and inp.wasPressed and inp.wasPressed(b) and true or false end
end

function M.install(G)
  if G.bed142Installed then return end
  G.bed142Installed = true
  -- the tuck at the opening
  local so0 = G.startOpening
  if so0 then
    function G:startOpening(...)
      local r = so0(self, ...)
      local t = T(self)
      if t and not M.disabled and self.opening and self.state == "room" and self.interior then
        local lk = self.link
        lk.x, lk.y, lk.steps = t.x % 512, t.y % 512, 0
        self.bed142 = M.tuck(t)
        self.bed142.inside = self.interior
        self.bed142.bright0 = self.dark141Brightened or 0
        self.blanket142 = { inside = self.interior, x = t.bx % 512, y = t.by % 512 }
        self.bed142Tucks = (self.bed142Tucks or 0) + 1
      end
      return r
    end
  end
  -- sitting up at the brightening's end (or, without Dark141's, at the telepathy's)
  local up0 = G.update
  function G:update(...)
    local r = up0(self, ...)
    local st, bl = self.bed142, self.blanket142
    if bl and (self.interior ~= bl.inside or self.state ~= "room") then self.blanket142 = nil end
    if st then
      local t = T(self)
      if not t or M.disabled or self.interior ~= st.inside or self.state ~= "room" then
        self.bed142 = nil
      elseif st.phase == 0 then
        local bright = (self.dark141Brightened or 0) > st.bright0
        local plain = not self.open141 and self.opening == "uncle"
        if (bright or plain) and M.awaken(t, st) then
          self.link.y = t.awakeY % 512
          self.snore142 = nil
          self.bed142Awake = (self.bed142Awake or 0) + 1
        end
      end
    end
    return r
  end
  -- the bed states run as Link's handler (no walking meanwhile)
  local ef0 = G.escapeRoomFrame
  if ef0 then
    function G:escapeRoomFrame(inp, ...)
      local st = self.bed142
      local t = st and T(self)
      if not (t and st.phase <= 3) or M.disabled then return ef0(self, inp, ...) end
      local lk = self.link
      if st.phase == 3 then
        if not M.hopStep(st.hop, lk) then
          self.bed142 = nil
          self.bed142Landed = (self.bed142Landed or 0) + 1
        end
        return true
      end
      local z = self.snore142
      if z and not M.snoreStep(t, z, lk.y) then self.snore142 = nil end
      local h, l = M.keyBytes(pressedFn(self))
      local act = M.step(t, st, self.frame or 0, not (self.textBox or self.opening), h, l)
      if act == "snore" and not self.snore142 and t.snSlot >= 1 then
        self.snore142 = M.snore(t, lk.x, lk.y)
        self.bed142Snores = (self.bed142Snores or 0) + 1
      elseif act == "up" then
        lk.facing = t.face
        self.bed142Ups = (self.bed142Ups or 0) + 1
      elseif act == "hop" then
        st.hop = M.hop(t)
        self.snore142 = nil
        self.bed142Hops = (self.bed142Hops or 0) + 1
      end
      return true
    end
  end
  -- LinkOam's bed row
  local lp0 = G.linkPose
  function G:linkPose(...)
    local st = self.bed142
    local t = st and T(self)
    if t and not M.disabled and st.pose < t.pose2 then return t.row, st.pose end
    return lp0(self, ...)
  end
  -- no shadow in bed; the bedspread behind (pose 0) / in front of Link; the snore
  local dl0 = G.drawLink
  function G:drawLink(lk, tint, ...)
    local t = T(self)
    local st, bl = self.bed142, self.blanket142
    if not t or M.disabled or lk ~= self.link or tint or not (st or bl) or self.state ~= "room" then
      return dl0(self, lk, tint, ...)
    end
    local spr = self.spriteGfx and self:spriteGfx()
    local cx, cy = self.cam and self.cam.x or 0, self.cam and self.cam.y or 0
    local pose = st and st.pose or t.pose2
    local function spread()
      if not (bl and spr) then return end
      for _, e in ipairs(M.spread(t, pose)) do
        spr:oam(bl.x - cx + e[1], bl.y - cy + e[2], band(e[3], 0xFF), bit.bor(e[4], band(rshift(e[3], 8), 1)), 2)
      end
      self.bed142Spreads = (self.bed142Spreads or 0) + 1
    end
    if pose == 0 then spread() end
    local r
    if st and st.phase <= 2 then
      local ss = rawget(self, "shadowSprites")
      self.shadowSprites = function() return nil end
      local ok, e = pcall(dl0, self, lk, tint, ...)
      self.shadowSprites = ss
      if not ok then error(e, 0) end
      r = e
    else
      r = dl0(self, lk, tint, ...)
    end
    if pose ~= 0 then spread() end
    local z = self.snore142
    if z and spr and spr.pal and self.weapon then M.drawSnore(self, t, z, z.x - cx, z.y - cy, spr) end
    return r
  end
end

-- the snore's 8 x 8: the item strip's tile at the frame's DMA index (Weapon's
-- chars 9 / 10 path), the OAM word's palette row
function M.drawSnore(game, t, z, x, y, spr)
  local W = require("src.zelda.alttp.Weapon")
  local fx = game.data.roomIdx and game.data.roomIdx.combat and game.data.roomIdx.combat.fx
  if not (fx and fx.itemDma) then return false end
  local var5 = t.zFrames[z.frame + 1]
  local src = var5 and fx.itemDma[var5 + 1]
  local m = W.ITEM_CHARS[band(t.zOam, 0x1FF)]
  if not (src and m and m[1] == 0) then return false end
  local sheet, tile = W.itemTile(src + m[2] * 32)
  local row = band(rshift(t.zOam, 9), 7)
  local pal = spr.pal[row]
  local im = sheet and pal and game.weapon:itemImage(sheet, tile, pal, row)
  if not im then return false end
  local hf, vf = band(t.zOam, 0x4000) ~= 0, band(t.zOam, 0x8000) ~= 0
  love.graphics.draw(im, x + (hf and 8 or 0), y + (vf and 8 or 0), 0, hf and -1 or 1, vf and -1 or 1)
  game.bed142SnoreDraws = (game.bed142SnoreDraws or 0) + 1
  return true
end

return M
