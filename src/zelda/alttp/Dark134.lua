-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 134: THE DARK ROOMS ROUND 133 LEFT ON THE PORT'S OLD DARKNESS --
-- GANON'S ROOM (BLDY), THE HEADER APPLY'S OWN ROOMS (0x0D / 0x90), BLIND'S.
--
-- What the cartridge does (all from its code, read at import):
--
-- * Ganon's room (room 0: `cmp r0, #0` 0x0806AD26 / 0x0806ADCE). Module
--   0x11's fall (the table entry 0x0806ACFC) clears the colour math, puts
--   BLDCNT's shadow +0x51E = `movs r0, #n` (0x0806AD36: brightness decrease,
--   first targets BG2 / BG3) and BLDY +0x99A = `movs r0, #n` (0x0806AD3E):
--   Link falls into a room whose maps are black; the landing (0x0806AD68)
--   writes the same BLDCNT (0x0806ADDC) and BLDY = r2 (`movs r2, #n`
--   0x0806ADB8, none). BG1 (the lower map), the sprites and the backdrop are
--   no targets: they stay lit.
--   A torch lit / burnt out (0x0808A3E8 / 0x0808A600) sets the target +0xD08
--   from the Ganon table (Dark133's ganonLevels, 0x0806C4EC's room 0 branch)
--   and submodule 0x0B; there (0x0806E060) the approach 0x0806DFFC's room 0
--   branch (`cmp r0, #0` 0x0806E006, BLDY via the literal of 0x0806E00A)
--   steps BLDY down when above the target, else up (`adds r0, r1, #1`
--   0x0806E01A -- no equality test), and the submodule ends when BLDY equals
--   the target (0x0806E072 .. 0x0806E082). Everything else is held.
--   The VBlank writes BLDY & 0x1F (0x08068A96); the PPU caps EVY at 16.
-- * The header apply 0x0806D598 first sets BG2's priority to r8 (`movs r2,
--   #n` 0x0806D5AE) and runs the cone setup, then:
--   room 0x0D (`cmp r0, #n` 0x0806D5C2): BLDCNT `movs r0, #n` (0x0806D5CA: no
--   blend mode), EVA / EVB 0, BG1's priority the shared tail's `movs r1, #n`
--   (0x0806D7BE) -- an ordinary opaque BG1 at the back;
--   room 0x90 (0x0806D604): BLDCNT the literal of 0x0806D60C, EVA = EVB =
--   `movs r1, #n` (0x0806D614), BG2's priority `movs r1, #n` (0x0806D624),
--   BG1's r8 -- BG1 (the room's lower map: Vitreous's slime) half over the
--   rest; the room is lights-out but neither the dark display setup nor the
--   cone (0x0808AB3E) runs: it is drawn lit;
--   the BG2-property 2 / 7 path (0x0806D72C: alpha EVA 14 / EVB 16) clears
--   BG1's priority to 0 in room `cmp r0, #n` (0x0806D74A, Blind's) instead
--   of 1 (0x0806D78E).
-- * 0x080A452C's OBJ step compares the colour math with 0xB3 only: none in
--   Ganon's room (cleared at the fall) or in 0x90 (the dark load's 0xB0).
--
-- The port drew Ganon's room with round 7's darkness on every layer and the
-- SNES's levels as a share of 31 (Items.darkFactor), 0x90 with the lamp
-- circle, 0x0D's / Blind's BG1 as a property-2 room's (priority 1, added).
-- Now: Ganon's room darkens its two target maps by min(BLDY, 16) / 16, BLDY
-- black during the fall, none at the landing, stepped a frame at a time with
-- the room held after a torch changes; 0x90 / 0x0D / Blind's take the header
-- apply's priorities and blend; Prio132's step is off in Ganon's room / 0x90.
--
-- ROM addresses as code constants; every value from the import. OURS: the
-- fall is the port's drop (pitFall.drop); a room-0 entry without a fall
-- starts at the landing's value; 0x90's EVB is the header apply's (a later
-- writer in another transition is not followed).

local bit = require("bit")
local band, rshift = bit.band, bit.rshift

local M = { NAME = "dark134" }

M.SITES = {
  gRoom1 = 0x0806AD26, gRoom2 = 0x0806ADCE, fallCnt = 0x0806AD36, fallY = 0x0806AD3E, fallYLit = 0x0806AD3A,
  landCnt = 0x0806ADDC, landY = 0x0806ADB8, landYLit = 0x0806ADE0,
  apRoom = 0x0806E006, apLit = 0x0806E00A, apUp = 0x0806E01A, apDown = 0x0806E054,
  subRoom = 0x0806E072, subLit = 0x0806E076,
  bg2r8 = 0x0806D5AE, d0Cnt = 0x0806D5CA, tail3 = 0x0806D7BE,
  n90Cnt = 0x0806D60C, n90Ev = 0x0806D614, n90Bg2 = 0x0806D624,
  blindCmp = 0x0806D74A, blindPrio1 = 0x0806D78E,
}

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit = F.imm8, F.lit
local function off(a) return a - 0x08000000 end

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local t = {}
  local ok = true
  local function need(c, what) if not c then ok = false; check(false, "dark134: " .. what) end end
  local cmp, movs = 0x2800, 0x2000
  need(rom:u16(off(S.gRoom1)) == 0x2800 and rom:u16(off(S.gRoom2)) == 0x2800, "Ganon's room compares (cmp r0, #0)")
  t.cnt = imm8(rom, S.fallCnt, 0xFF00, movs)
  need(t.cnt and imm8(rom, S.landCnt, 0xFF00, movs) == t.cnt and band(rshift(t.cnt, 6), 3) == 3, "BLDCNT: brightness decrease (fall / landing)")
  t.fall = imm8(rom, S.fallY, 0xFF00, movs)
  local ly = rom:u16(off(S.landY))
  need(band(ly, 0xFF00) == 0x2200, "the landing's BLDY (movs r2, #n)")
  t.land = band(ly, 0xFF)
  need(t.fall and t.fall > t.land and lit(rom, S.fallYLit) == 0x99A and lit(rom, S.landYLit) == 0x99A, "the fall's / landing's BLDY")
  need(rom:u16(off(S.apRoom)) == 0x2800 and lit(rom, S.apLit) == 0x99A and rom:u16(off(S.apUp)) == 0x1C48
       and rom:u16(off(S.apDown)) == 0x1E48, "the approach's room 0 branch")
  need(rom:u16(off(S.subRoom)) == 0x2A00 and lit(rom, S.subLit) == 0x99A, "submodule 0x0B's room 0 end test")
  -- the targets: BG0..BG3 bits -> the port's layers (BG1 "bg3", BG2 "bg2", BG3 "bg1")
  t.targets = {}
  local names = { [1] = "bg3", [2] = "bg2", [3] = "bg1" }
  if t.cnt then
    for b = 1, 3 do if band(t.cnt, 2 ^ b) ~= 0 then t.targets[names[b]] = true end end
    need(band(t.cnt, 0x30) == 0, "the backdrop / OBJ are not targets")
  end
  -- the header apply's own rooms
  local r8 = rom:u16(off(S.bg2r8))
  need(band(r8, 0xFF00) == 0x2200, "the header apply's BG2 priority (movs r2, #n)")
  t.r8 = band(r8, 3)
  local d0 = imm8(rom, S.d0Cnt, 0xFF00, movs)
  need(d0 and band(rshift(d0, 6), 3) == 0, "0x0D's BLDCNT (no blend)")
  local tail = rom:u16(off(S.tail3))
  need(band(tail, 0xFF00) == 0x2100, "the shared tail's BG1 priority (movs r1, #n)")
  t.d0Bg1 = band(tail, 3)
  local c90 = lit(rom, S.n90Cnt)
  need(c90 and band(rshift(c90, 6), 3) == 1 and band(c90, 2) ~= 0, "0x90's BLDCNT (alpha, BG1 first)")
  local ev = rom:u16(off(S.n90Ev))
  need(band(ev, 0xFF00) == 0x2100, "0x90's EVA / EVB (movs r1, #n)")
  t.ev90 = band(ev, 0x1F)
  local b2 = rom:u16(off(S.n90Bg2))
  need(band(b2, 0xFF00) == 0x2100, "0x90's BG2 priority (movs r1, #n)")
  t.bg2p90 = band(b2, 3)
  t.blind = imm8(rom, S.blindCmp, 0xFF00, cmp)
  local p1 = rom:u16(off(S.blindPrio1))
  need(t.blind and band(p1, 0xFF00) == 0x2100, "Blind's room compare / the other rooms' priority")
  t.blindOther = band(p1, 3)
  if not ok then return {} end
  t.ok = true
  check(true, "dark134: Ganon's BLDY, the header apply's own rooms")
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T
local function T3(game)
  local t = game and game.data and game.data.t and game.data.t.dark133
  return t and t.ok and t
end

-- ------------------------------------------------------------ Ganon's room
function M.ganonRoom(game)
  if M.disabled then return false end
  local t, t3 = T(game), T3(game)
  local inside = game and game.interior
  return (t and t3 and game.state == "room" and inside and inside.room == 0 and inside.hdr) and true or false
end

local function litNow(game)
  return (game.litTorches and game:litTorches()) or 0
end

-- BLDY's target for n lit torches (0x0806C4EC's room 0 branch)
function M.ganonTarget(t3, n)
  return t3.ganonLevels[math.min(n or 0, 4) + 1] or t3.ganonLevels[5]
end

-- the room's state: on entry the landing's (or the fall's) value
function M.ganonSync(game)
  if not M.ganonRoom(game) then game.dark134g = nil return nil end
  local t, t3 = T(game), T3(game)
  local inside = game.interior
  local st = game.dark134g
  local falling = game.pitFall and game.pitFall.drop and true or false
  if not st or st.inside ~= inside or st.room ~= inside.room then
    st = { inside = inside, room = inside.room, n = litNow(game), falling = falling }
    st.level = falling and t.fall or t.land
    st.target = M.ganonTarget(t3, st.n)
    game.dark134g = st
    game.dark134Rooms = (game.dark134Rooms or 0) + 1
  end
  if falling then
    st.level, st.falling = t.fall, true
  elseif st.falling then
    st.level, st.falling = t.land, false        -- the landing (0x0806AD68)
  end
  return st
end

-- one frame: a torch change starts submodule 0x0B; true while the room is held
function M.ganonStep(game)
  local st = M.ganonSync(game)
  if not st then return false end
  local n = litNow(game)
  if n ~= st.n then
    st.n = n
    st.target = M.ganonTarget(T3(game), n)
    st.held = true
    game.dark134Events = (game.dark134Events or 0) + 1
  end
  if not st.held then return false end
  -- 0x0806DFFC: down when above, else up; then 0x0806E082's test
  if st.level > st.target then st.level = st.level - 1 else st.level = st.level + 1 end
  st.level = band(st.level, 0xFF)
  game.dark134Steps = (game.dark134Steps or 0) + 1
  if st.level == st.target then st.held = false end
  return true
end

-- a target map's brightness now (nil: not one)
function M.ganonFactor(game, layer)
  local t, st = T(game), game.dark134g
  if not (t and st and t.targets[layer]) then return nil end
  local y = math.min(band(st.level, 0x1F), 16)
  return (16 - y) / 16
end

-- -------------------------------------------------- the header apply's rooms
-- the GBA's priorities / blend for a room the header apply treats on its own
-- (nil: the port's Layers.roomBg)
function M.roomPr(t, room, pr0)
  if not t or M.disabled then return nil end
  local t3 = t.t3
  if not t3 then return nil end
  if room == t3.special[2] then
    return { bg1 = 1, bg2 = t.bg2p90, bg3 = t.r8, blend = { layer = "bg3", a = t.ev90 / 16, b = t.ev90 / 16 } }
  elseif room == t3.special[1] then
    return { bg1 = 1, bg2 = t.r8, bg3 = t.d0Bg1 }
  elseif room == t.blind and pr0 and pr0.blend and pr0.blend.layer == "bg3" and pr0.bg3 == t.blindOther and pr0.blend.b >= 1 then
    local p = {}
    for k, v in pairs(pr0) do p[k] = v end
    p.bg3 = 0
    return p
  end
  return nil
end

-- is this room lit by the header apply although lights-out (0x90)?
function M.litOwn(game)
  local t, t3 = T(game), T3(game)
  local inside = game and game.interior
  if M.disabled or not (t and t3 and game.state == "room" and inside) then return false end
  return inside.room == t3.special[2]
end

-- the EVA the last header apply left (+0x998): a blended room's EVA, else
-- none; a 0xB3 room leaves it as it was (nil: not known, the import's)
function M.trackEva(game)
  local t3 = T3(game)
  local inside = game and game.interior
  if M.disabled or not (t3 and game.state == "room" and inside and inside.hdr) then return end
  if game.eva134Room == inside.room and game.eva134Inside == inside then return end
  game.eva134Room, game.eva134Inside = inside.room, inside
  local dark = band(inside.hdr[1] or 0, 1) == 1
  if dark and t3.b3Rooms and t3.b3Rooms[inside.room] then return end
  local pr = require("src.zelda.alttp.Layers").roomBg(inside.hdr)
  game.eva134 = (pr and pr.blend and math.floor(pr.blend.a * 16 + 0.5)) or 0
end

local hdrRoom = setmetatable({}, { __mode = "k" })
local hdrT = setmetatable({}, { __mode = "k" })
local function mapHeaders(game)
  local t, t3 = T(game), T3(game)
  local idx = game.data and game.data.roomIdx
  if not (t and t3 and idx and idx.headers) or idx.headers[1] and hdrRoom[idx.headers[1]] then return end
  t.t3 = t3
  for r = 0, #idx.headers - 1 do
    local h = idx.headers[r + 1]
    if type(h) == "table" then hdrRoom[h], hdrT[h] = r, t end
  end
end
M.mapHeaders = mapHeaders

function M.install(G)
  if G.dark134Installed then return end
  G.dark134Installed = true
  local L = require("src.zelda.alttp.Layers")
  -- the header apply's own rooms' priorities / blend
  local rb0 = L.roomBg
  L.roomBg = function(hdr, ...)
    local pr = rb0(hdr, ...)
    local r = hdr and hdrRoom[hdr]
    if r then
      local p2 = M.roomPr(hdrT[hdr], r, pr)
      if p2 then M.roomPrUsed = (M.roomPrUsed or 0) + 1 return p2 end
    end
    return pr
  end
  -- the darkness: Ganon's maps by BLDY, 0x90 lit
  local df0 = G.darkFactor
  function G:darkFactor(...)
    if M.ganonRoom(self) and self.dark134g then return self.dark134k end
    if M.litOwn(self) then return nil end
    return df0(self, ...)
  end
  local bl0 = G.drawBgLayer
  function G:drawBgLayer(im, x, y, blend, ...)
    if M.ganonRoom(self) and self.dark134g then
      local ri = self.roomImages
      local layer
      if ri then for _, k in ipairs({ "bg1", "bg2", "bg3" }) do if ri[k] == im then layer = k end end end
      self.dark134k = layer and M.ganonFactor(self, layer) or nil
      if self.dark134k and self.dark134k < 1 then self.dark134Draws = (self.dark134Draws or 0) + 1 end
      if self.dark134k == 1 then self.dark134k = nil end
      local r = bl0(self, im, x, y, blend, ...)
      self.dark134k = nil
      return r
    end
    return bl0(self, im, x, y, blend, ...)
  end
  local field0 = G.drawRoomField
  function G:drawRoomField(...)
    mapHeaders(self)
    M.ganonSync(self)
    return field0(self, ...)
  end
  -- BLDY steps a frame at a time with the room held (submodule 0x0B)
  local ur0 = G.updateRoom
  function G:updateRoom(...)
    mapHeaders(self)
    M.trackEva(self)
    if not self.roomScroll and M.ganonStep(self) then return end
    return ur0(self, ...)
  end
  -- a 0xB3 room's EVA is the one the room before it left (the 0xB3 setup
  -- does not write +0x998)
  local D3 = require("src.zelda.alttp.Dark133")
  local am0 = D3.applyMask
  D3.applyMask = function(game, ...)
    local t3 = T3(game)
    local v = t3 and game.eva134
    if not (v and D3.cgadsub(game) == t3.b3 and not M.disabled) then return am0(game, ...) end
    local e0 = t3.eva
    t3.eva = v
    local ok, r = pcall(am0, game, ...)
    t3.eva = e0
    if not ok then error(r, 0) end
    return r
  end
  -- 0x080A452C's step only at 0xB3: none in Ganon's room / 0x90
  local P2 = require("src.zelda.alttp.Prio132")
  local dark0 = P2.dark
  P2.dark = function(game)
    local r = dark0(game)
    if r and (M.ganonRoom(game) or M.litOwn(game)) then return false end
    return r
  end
end

return M
