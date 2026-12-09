-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 133: A DARK ROOM AS THE GBA DRAWS IT -- THE LOWER MAP IS THE MASK.
--
-- What the cartridge does (all from its code, read at import):
--
-- * The dark load 0x0806C544 writes the colour math shadow +0x9D4 = 0xB3
--   (`movs r0, #n` 0x0806C554) and, in a lights-out room (+0xCF5, header byte
--   0 bit 0, set at 0x08080E74), ends at 0x0806C5C8: still 0xB3 (`cmp r0, #n`
--   0x0806C5CE) and the room (+0x9DA) none of six (`cmp r0, #n` 0x0806C5D8 ..
--   0x0806C5EC) -> 0xB0 (`movs r0, #n` 0x0806C5F0). So only those six rooms
--   keep 0xB3; every other lights-out room has 0xB0.
-- * The display setup 0x0806DF4C (from the header apply 0x0806D598): for 0xB3
--   (`cmp r0, #n` 0x0806DF58) BLDCNT's shadow +0x51E = the literal of 0x0806DF6A
--   and BG1CNT's priority bits = `movs r1, #n` (0x0806DF78); for 0xB0 (`cmp r0,
--   #n` 0x0806DF9C) BLDCNT = the literal of 0x0806DFB0, BG1CNT's priority bits
--   cleared (0), EVA +0x998 = `movs r2, #n` (0x0806DFA4), EVB +0x999 = `movs
--   r0, #n` (0x0806DFBE), then 0x08070CC8 puts the torch level in EVB. The
--   VBlank copies BLDALPHA = +0x999 << 8 | +0x998 (0x08068AA4). BLDCNT 0x3C42:
--   alpha blending, BG1 the first target, BG2 / BG3 / OBJ / backdrop the
--   second. BG1 holds the room's lower map (0x0201A000, our "bg3", loaded from
--   the room table at 0x0807FFD0): in most dark rooms the lamp-cone map, black
--   with four cones; in some a blank map; in two a solid one.
--   So: where the lower map has a pixel, what is under it is shown at EVB / 16
--   (plus the map's colour at EVA / 16); where it is clear, at full strength.
--   In a 0xB0 room the map is at priority 0, over every sprite; in a 0xB3 room
--   at 1, and 0x080A452C's step (Prio131 / Prio132) lifts the palette 0-3
--   entries in front of it.
-- * The torch level 0x0806C4EC (n = lit torches, +0xB02): room 0 (`cmp r3, #0`
--   0x0806C4F8, Ganon's) takes the table at the literal of 0x0806C4FC into BLDY
--   (+0x99A, not ported here); every other room the table at the literal of
--   0x0806C51C into the target +0xD08, with a level `cmp r0, #n` (0x0806C528) in
--   room `cmp r3, #n` (0x0806C52C) made `movs r0, #n` (0x0806C530). A room
--   change sets EVB to it at once (0x0806D50A / 0x08070CC8; a room that is not
--   dark: level `movs r0, #n` 0x0806D508). A torch lit / burnt out
--   (0x0808A3E8 / 0x0808A600) sets the target and submodule 0x0B, which runs
--   only the cone orienter and the approach 0x0806DFFC (one step a frame,
--   0x0806E046 / 0x0806E054) until EVB reaches it.
-- * The cone 0x0808AB34: a lights-out room that is not `cmp r0, #n`
--   (0x0808AB3E), with the lamp (the literal of 0x0808AB42) and no lit torch
--   (+0xB02) at the load sets +0xB00. While it is set 0x0808ABA4 scrolls BG1
--   from Link's spot: the direction (+0x16D5), or in a doorway (+0x172C) the
--   doorway's axis (`movs r0, #n` 0x0808ABE0) and Link's half of the screen
--   (`adds r2, #n` 0x0808ABF8, `cmp r0, #n` 0x0808AC32); up / down: H = BG2H -
--   (x - `subs r3, #n` 0x0808AC42) + tab0, V = clamp(BG2V - (y - `subs r1, #n`
--   0x0808AC70) + tab1 + tab2 + tab3, 0, tab4) - tab3; left / right the same
--   with the axes swapped (`subs r4, #n` 0x0808ACEA, `subs r1, #n` 0x0808AD14),
--   the five tables via their literals. Without the cone BG1 scrolls with BG2
--   (0x0806D36E).
--
-- The port (Layers.lua, round 7 / 14) darkened every BG layer to 25 % (or a
-- soft 40 px light round Link with the lamp), kept the sprites lit, applied the
-- Ganon's room's torch levels (as a share of 31) to every room and drew the lower map as an
-- ordinary layer. Now, in a dark room this module handles, the BG layers are
-- drawn as in a lit room, the lower map is left out of them and applied at its
-- priority as the mask (a multiply of 1 where it is clear, EVB / 16 where it
-- has a pixel), the cone scrolls it, and the level steps toward its target one
-- a frame with the room held, as the cartridge's submodule does.
--
-- Also: the actors' OAM entries each by their own palette in a 0xB3 room
-- (Escape.drawActors through Prio132's passes / filter): a stepped body's
-- shadow (palette 4) stays at the floor's priority, under the mask; and
-- Prio132's step is off in 0xB0 rooms (0x080A452C compares 0xB3 only).
--
-- ROM addresses as code constants; every value from the import. OURS: Ganon's
-- room (BLDY) and the rooms the header apply treats on their own (`cmp r0, #n`
-- 0x0806D5C2 / 0x0806D604) keep the port's darkness; a 0xB3 room's EVA is
-- taken as the 0xB0 value (its setup leaves +0x998 as it was); the frames
-- between a transition's two submodules are not drawn; the room being left in
-- a scroll keeps its own picture without a mask.

local bit = require("bit")
local band, bor, rshift = bit.band, bit.bor, bit.rshift

local M = { NAME = "dark133" }

M.SITES = {
  darkW = 0x0806C554, endCmp = 0x0806C5CE, demote = 0x0806C5F0,
  rooms = { 0x0806C5D8, 0x0806C5DC, 0x0806C5E0, 0x0806C5E4, 0x0806C5E8, 0x0806C5EC },
  b3Cmp = 0x0806DF58, b3Cnt = 0x0806DF6A, b3Prio = 0x0806DF78,
  b0Cmp = 0x0806DF9C, b0Cnt = 0x0806DFB0, b0Eva = 0x0806DFA4, b0Evb = 0x0806DFBE, b0Level = 0x0806DFC2,
  ganonCmp = 0x0806C4F8, ganonTab = 0x0806C4FC, tab = 0x0806C51C, capCmp = 0x0806C528, roomCmp = 0x0806C52C, capW = 0x0806C530,
  litIdx = 0x0806D508, alphaLit = 0x08068AA4,
  stepUp = 0x0806E046, stepDown = 0x0806E054,
  special1 = 0x0806D5C2, special2 = 0x0806D604,
  coneRoom = 0x0808AB3E, lampLit = 0x0808AB42,
  doorMask = 0x0808ABE0, halfAdd = 0x0808ABF8, halfCmp = 0x0808AC32,
  udX = 0x0808AC42, udY = 0x0808AC70, lrY = 0x0808ACEA, lrX = 0x0808AD14,
  udTabs = { 0x0808AC52, 0x0808AC7A, 0x0808AC84, 0x0808AC8C, 0x0808AC9E },
  lrTabs = { 0x0808AD1E, 0x0808ACFA, 0x0808AD28, 0x0808AD30, 0x0808AD42 },
}
M.INV_BASE = 0x02002300

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit, blTarget = F.imm8, F.lit, F.blTarget

local function off(a) return a - 0x08000000 end
local function s16(v) v = band(v, 0xFFFF) if v >= 0x8000 then v = v - 0x10000 end return v end

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local t = { b3Rooms = {} }
  local ok = true
  local function need(c, what) if not c then ok = false; check(false, "dark133: " .. what) end end
  local cmp, movs = 0x2800, 0x2000
  t.b3 = imm8(rom, S.darkW, 0xFF00, movs)
  need(t.b3 and imm8(rom, S.endCmp, 0xFF00, cmp) == t.b3 and imm8(rom, S.b3Cmp, 0xFF00, cmp) == t.b3, "the dark value")
  for _, a in ipairs(S.rooms) do
    local r = imm8(rom, a, 0xFF00, cmp)
    need(r ~= nil, "the dark rooms' compares")
    if r then t.b3Rooms[r] = true end
  end
  t.b0 = imm8(rom, S.demote, 0xFF00, movs)
  need(t.b0 and t.b0 ~= t.b3 and imm8(rom, S.b0Cmp, 0xFF00, cmp) == t.b0, "the demoted value")
  t.cnt = lit(rom, S.b3Cnt)
  need(t.cnt and lit(rom, S.b0Cnt) == t.cnt and band(rshift(t.cnt, 6), 3) == 1 and band(t.cnt, 2) ~= 0
       and band(rshift(t.cnt, 8), 0x3C) == 0x3C, "BLDCNT: alpha, BG1 over BG2 / BG3 / OBJ / backdrop")
  local p3 = rom:u16(off(S.b3Prio))
  need(band(p3, 0xFF00) == 0x2100, "the 0xB3 BG1 priority (movs r1, #n)")
  t.b3Prio, t.b0Prio = band(p3, 3), 0
  local ea = rom:u16(off(S.b0Eva))
  need(band(ea, 0xFF00) == 0x2200, "the 0xB0 EVA (movs r2, #n)")
  t.eva = band(ea, 0xFF)
  t.evb0 = imm8(rom, S.b0Evb, 0xFF00, movs)
  need(t.evb0 ~= nil and blTarget(rom, S.b0Level) == 0x08070CC8, "the 0xB0 EVB and the level call")
  need(lit(rom, S.alphaLit) == 0x999, "the VBlank's BLDALPHA source")
  -- the torch levels
  need(rom:u16(off(S.ganonCmp)) == 0x2B00, "Ganon's room compare (cmp r3, #0)")
  local gt, tt = lit(rom, S.ganonTab), lit(rom, S.tab)
  need(gt and tt and gt >= 0x08000000 and tt >= 0x08000000, "the level tables' literals")
  if gt and tt then
    t.levels, t.ganonLevels = {}, {}
    for i = 0, 4 do t.levels[i + 1] = rom:u8(off(tt) + i); t.ganonLevels[i + 1] = rom:u8(off(gt) + i) end
    for i = 2, 5 do need(t.levels[i] >= t.levels[i - 1], "the levels rise") end
    need(t.levels[1] == 0 and t.levels[5] >= 16, "the levels' ends (none / full)")
  end
  t.capCmp = imm8(rom, S.capCmp, 0xFF00, cmp)
  t.capRoom = imm8(rom, S.roomCmp, 0xFF00, 0x2B00)
  t.capW = imm8(rom, S.capW, 0xFF00, movs)
  need(t.capCmp and t.capRoom and t.capW and t.capW > t.capCmp, "the one room's level")
  t.notDark = imm8(rom, S.litIdx, 0xFF00, movs)
  need(t.notDark and blTarget(rom, S.litIdx + 2) == 0x0806C4EC, "the room change's level call")
  need(rom:u16(off(S.stepUp)) == 0x1C48 and rom:u16(off(S.stepDown)) == 0x1E48, "the approach's steps (adds / subs r0, r1, #1)")
  t.special = { imm8(rom, S.special1, 0xFF00, cmp), imm8(rom, S.special2, 0xFF00, cmp) }
  need(t.special[1] and t.special[2], "the header apply's own rooms")
  -- the cone
  t.coneRoom = imm8(rom, S.coneRoom, 0xFF00, cmp)
  local lamp = lit(rom, S.lampLit)
  local give = rom:u32(0x16E344 + 0x12 * 4)
  need(t.coneRoom and lamp and lamp == give, "the cone's room / the lamp byte (the receipt's own address)")
  t.doorMask = imm8(rom, S.doorMask, 0xFF00, movs)
  t.halfAdd = imm8(rom, S.halfAdd, 0xFF00, 0x3200)
  t.halfCmp = imm8(rom, S.halfCmp, 0xFF00, cmp)
  t.udX = imm8(rom, S.udX, 0xFF00, 0x3B00)
  t.udY = imm8(rom, S.udY, 0xFF00, 0x3900)
  t.lrY = imm8(rom, S.lrY, 0xFF00, 0x3C00)
  t.lrX = imm8(rom, S.lrX, 0xFF00, 0x3900)
  need(t.doorMask and t.halfAdd and t.halfCmp and t.udX and t.udY and t.lrY and t.lrX, "the cone's immediates")
  t.tabs = {}
  for k = 1, 5 do
    local a, b = lit(rom, S.udTabs[k]), lit(rom, S.lrTabs[k])
    need(a and a == b and a >= 0x08000000, "the cone's tables (both branches)")
    if a then
      local v = {}
      for i = 0, 3 do v[i + 1] = s16(rom:u16(off(a) + i * 2)) end
      t.tabs[k] = v
    end
  end
  if not ok then return {} end
  t.ok = true
  check(true, "dark133: the dark room's mask, levels and cone")
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T

-- the colour math value of the room now (nil: not a dark room this module draws)
function M.cgadsub(game)
  if M.disabled then return nil end
  local t = T(game)
  local inside = game and game.interior
  if not (t and game.state == "room" and inside and inside.hdr) then return nil end
  if band(inside.hdr[1] or 0, 1) ~= 1 then return nil end
  local room = inside.room or 0
  if room == 0 or room == t.special[1] or room == t.special[2] then return nil end
  return t.b3Rooms[room] and t.b3 or t.b0
end

-- the lower map's GBA priority (BG1CNT's bits) in this room
function M.maskPrio(game)
  local t, v = T(game), M.cgadsub(game)
  if not v then return nil end
  return v == t.b3 and t.b3Prio or t.b0Prio
end

-- the torch level's target for n lit torches in this room
function M.target(t, room, n)
  local v = t.levels[math.min(n or 0, 4) + 1] or t.levels[5]
  if v == t.capCmp and room == t.capRoom then v = t.capW end
  return v
end

local function litNow(game)
  return (game.litTorches and game:litTorches()) or 0
end

-- the room's state: set at once on a room change (with the cone's flag)
function M.sync(game)
  if not M.cgadsub(game) then game.dark133 = nil return nil end
  local t = T(game)
  local inside = game.interior
  local st = game.dark133
  local n = litNow(game)
  if not st or st.inside ~= inside or st.room ~= inside.room then
    local tg = M.target(t, inside.room, n)
    st = { inside = inside, room = inside.room, level = tg, target = tg,
           cone = (game.hasLamp and game:hasLamp() or false) and inside.room ~= t.coneRoom and n == 0 }
    game.dark133 = st
    game.dark133Rooms = (game.dark133Rooms or 0) + 1
  end
  st.target = M.target(t, inside.room, n)
  return st
end

-- one frame of the approach (0x0806DFFC): true while the room is held
function M.step(game)
  local st = M.sync(game)
  if not st or st.level == st.target then return false end
  st.level = st.level + (st.level < st.target and 1 or -1)
  game.dark133Steps = (game.dark133Steps or 0) + 1
  return true
end

-- BG1's scroll (H, V) for the cone (0x0808ABA4); nil without it
function M.coneScroll(game, bx, by)
  local t, st = T(game), game.dark133
  if not (t and st and st.cone) then return nil end
  local lk = game.link
  local d = lk.facing or 2
  local dw = lk.doorway or 0
  if dw ~= 0 then
    local r6 = band(dw, t.doorMask) * 2
    if r6 ~= 0 then
      if d <= 3 then
        d = r6
        if band(lk.x + t.halfAdd, 0xFF) > t.halfCmp then d = d + 2 end
      end
    elseif d > 3 then
      d = 0
      if band(lk.y, 0xFF) > t.halfCmp then d = 2 end
    end
  end
  local k = math.floor(d / 2) + 1
  local tb = t.tabs
  local function clamp(v)
    v = s16(v)
    if v < 0 then v = 0 end
    if v >= tb[5][k] then v = tb[5][k] end
    return v - tb[4][k]
  end
  if d <= 3 then
    local h = bx - (lk.x - t.udX) + tb[1][k]
    local v = clamp(by - (lk.y - t.udY) + tb[2][k] + tb[3][k] + tb[4][k])
    return h, v
  end
  local v = by - (lk.y - t.lrY) + tb[2][k]
  local h = clamp(bx - (lk.x - t.lrX) + tb[1][k] + tb[3][k] + tb[4][k])
  return h, v
end

local shader
local function maskShader()
  if shader == nil then
    local ok, s = pcall(love.graphics.newShader, [[
      extern number k;
      vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
        float a = Texel(tex, tc).a;
        return vec4(mix(vec3(1.0), vec3(k), a), 1.0);
      }
    ]])
    shader = ok and s or false
  end
  return shader or nil
end

-- the mask over everything drawn so far (the lower map at BG1's scroll)
function M.applyMask(game, vx, vy)
  local t, st = T(game), game.dark133
  local im = game.roomImages and game.roomImages.bg3
  if not (t and st and im) then return false end
  local sh = maskShader()
  if not sh then return false end
  local h, v = M.coneScroll(game, vx, vy)
  if not h then h, v = vx, vy end
  local k = math.min(st.level, 16) / 16
  local lg = love.graphics
  local vw, vh = game.viewW or 240, game.viewH or 160
  local ox, oy = -(h % 512), -(v % 512)
  lg.push("all")
  lg.setShader(sh)
  sh:send("k", k)
  lg.setBlendMode("multiply", "premultiplied")
  lg.setColor(1, 1, 1, 1)
  for y = oy - 512, vh + 512, 512 do
    for x = ox - 512, vw + 512, 512 do lg.draw(im, x, y) end
  end
  lg.setShader()
  if t.eva > 0 then
    lg.setBlendMode("add")
    lg.setColor(math.min(t.eva, 16) / 16, math.min(t.eva, 16) / 16, math.min(t.eva, 16) / 16, 1)
    for y = oy - 512, vh + 512, 512 do
      for x = ox - 512, vw + 512, 512 do lg.draw(im, x, y) end
    end
  end
  lg.pop()
  game.dark133Masks = (game.dark133Masks or 0) + 1
  game.dark133Last = { h = h, v = v, k = k, prio = M.maskPrio(game) }
  return true
end

function M.install(G)
  if G.dark133Installed then return end
  G.dark133Installed = true
  -- the BG layers as in a lit room; the mask does the darkness
  local df0 = G.darkFactor
  function G:darkFactor(...)
    if M.cgadsub(self) and self.roomImages and self.roomImages.bg3 then return nil end
    return df0(self, ...)
  end
  -- the lower map left out of the layers and applied at its priority
  local field0 = G.drawRoomField
  function G:drawRoomField(rooms, sprites, bgOff, ...)
    local pm = (not bgOff) and M.maskPrio(self)
    if not (pm and M.sync(self) and self.roomImages and self.roomImages.bg3) then return field0(self, rooms, sprites, bgOff, ...) end
    local cur = rooms[#rooms]
    if cur and cur.im == self.roomImages then
      local pr = {}
      for kk, vv in pairs(cur.pr) do pr[kk] = vv end
      pr.bg3 = nil
      local c2 = {}
      for kk, vv in pairs(cur) do c2[kk] = vv end
      c2.pr = pr
      rooms[#rooms] = c2
    end
    local vx, vy = self.cam and self.cam.x or 0, self.cam and self.cam.y or 0
    local done = false
    local function spr(p)
      if not done and p <= pm then done = true; M.applyMask(self, vx, vy) end
      return sprites(p)
    end
    return field0(self, rooms, spr, bgOff, ...)
  end
  -- the level steps a frame at a time with the room held (submodule 0x0B)
  local ur0 = G.updateRoom
  function G:updateRoom(...)
    if not self.roomScroll and M.step(self) then return end
    return ur0(self, ...)
  end
  -- Prio132's step only where the colour math is 0xB3
  local P2 = require("src.zelda.alttp.Prio132")
  -- an actor's OAM entries each by its own palette (0x080A452C converts every
  -- entry): drawn in the floor's and the stepped pass through Prio132's
  -- filter, so a body in palettes 0-3 steps up while its shadow (SpriteDraw_
  -- Shadow's flags, palette 4) stays at the floor's priority (Escape.drawActors)
  local Ly = require("src.zelda.alttp.Layers")
  Ly.pass133 = function(game, a) return P2.inPass(game, a.lower) end
  Ly.filter133 = function(game, spr, a) return P2.filter(game, spr, a.lower) end
  local dark0 = P2.dark
  P2.dark = function(game)
    local r = dark0(game)
    if r then
      local t, v = T(game), M.cgadsub(game)
      if t and v and v ~= t.b3 then return false end
    end
    return r
  end
end

return M
