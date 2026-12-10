-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 136: THE SPIRAL STAIRS' WALK AND PALETTE FILTER (Stair135's module).
--
-- 1. Link's own steps. Every frame of submodule 0x0F (0x08071178) runs
--    Link's stair walk 0x0809DDF4 before the step routine; steps 17 and 18
--    (0x0806E414 / 0x08071144) also run the walk-out 0x0809E034. The stair
--    test sets the walk up (0x0809DC94, from 0x08084C5A): a countdown +0x1803
--    (`movs` 0x0809DCDA), a turn count +0x180A (0x0809DCE2), the target
--    x +0x170C = x + 0xFFF1 (+0xB0A & 4: `movs` 0x0809DDA6 / 0x0809DDA8) or
--    + `movs` 0x0809DD96, the sub-pixels cleared.
--    0x0809DDF4 (while +0x1793 is 0): y velocity +0x16CD = `movs` 0x0809DE4A
--    (0x0809DE98 the other way); when the countdown runs out the x velocity
--    +0x16CE takes the same value (0x0809DE4A, & 4) or `movs` 0x0809DEB4,
--    the y velocity 0 (& 4); the walking step (0x08097024: in submodule 0x0F
--    the step +0x16D4 counts 0..5, each the table at the literal of
--    0x08097100 frames, wrap `cmp` 0x0809712C), the move (0x080978AC: 4.4
--    fixed point, the same as Link_MovePosition); after the countdown the
--    turn count runs out and Link faces `movs` 0x0809DEF0 / 0x0809DF14; when
--    x reaches the target (the low byte), RepositionLinkAfterSpiralStairs
--    (0x0806E5A0: x / y + the tables at the literals of 0x0806E5EE /
--    0x0806E604) moves him, the target becomes x + 0xFFF8 (0x0809DF58 /
--    0x0809DF60) or + `movs` 0x0809DF74, +0x1793 = 1, the turn count
--    `movs` 0x0809DF8E.
--    0x0809E034 (the walk-out): the turn count runs out -> facing `movs`
--    0x0809E084; velocities (y, x) = (`movs` 0x0809E09A, 0x0809E0A2) (& 4)
--    or (0 (0x0809E05C), `movs` 0x0809E0DE); once +0x1793 is 2, y `movs`
--    0x0809E0F4 and x 0; the walking step, the move; x at the target ->
--    +0x1793 = 2.
-- 2. The palette filter 0x08130FF8 (Stair135's steps): the mask is the
--    table at the literal of 0x08131002 [+0xCF8 & 15]; 0x08130ED4 (from
--    0x08131046) steps each component of colour 0, 0x20-0x7F, 0xC0-0xC7,
--    0xCC-0x157, 0x160-0x16F, 0x180-0x1FF by one (down while darkening, up
--    while lightening) when the word for its original level (the table at
--    the literal of 0x08130EE2, two words a level: +0xCF8 <= 15 / above)
--    has no bit of the mask. The colours left out are the HUD's BG rows 0-1,
--    OBJ row 5's second half (sword / shield) and OBJ row 7 (Link). So a
--    level depends only on the original level and the steps taken: one
--    32-entry table per frame, the same for r, g and b.
--
-- Found: Stair135 held Link still on the stair and drew the filter as a black
-- veil of +0xCF8 / end over the whole screen, the HUD included. Now Link walks
-- the cartridge's steps (into the stairwell, the turn, the walk-out facing
-- down) and the field is drawn through the filter's table each frame; Link and
-- the HUD keep their colours.
--
-- OURS: RepositionLinkAfterSpiralStairs' level offsets (+-0x18 by +0x9B4 /
-- +0xB32 / +0xB3A) are not followed: the move at the walk's end is the table's
-- plus what takes the walk-out to the port's landing (Game.startRoomScroll's
-- spiralLanding, which also picks the level); the camera stays where it was
-- for the old room and at the landing's for the new one. The split of the
-- filtered colours is the port's (the field vs Link / the HUD); BG rows 8-11
-- (left out too) hold nothing in a room here.

local bit = require("bit")
local band = bit.band

local M = { NAME = "stair136" }

M.SITES = {
  aCall = 0x0807118A, a = 0x0809DDF4,
  bCall17 = 0x0806E416, bCall18 = 0x08071146, b = 0x0809E034,
  initCall = 0x08084C5A, init = 0x0809DC94,
  wait = 0x0809DCDA, turn = 0x0809DCE2,
  upTgt = 0x0809DDA6, upTgtHi = 0x0809DDA8, dnTgt = 0x0809DD96,
  aVyUp = 0x0809DE4A, aVyDn = 0x0809DE98, aVxDn = 0x0809DEB4,
  aFaceUp = 0x0809DEF0, aFaceDn = 0x0809DF14,
  endUp = 0x0809DF58, endUpHi = 0x0809DF60, endDn = 0x0809DF74, endTurn = 0x0809DF8E,
  repCall = 0x0809DF40, rep = 0x0806E5A0, repX = 0x0806E5EE, repY = 0x0806E604,
  bFace = 0x0809E084, bVyUp = 0x0809E09A, bVxUp = 0x0809E0A2, bVyDn = 0x0809E05C, bVxDn = 0x0809E0DE, bVyOut = 0x0809E0F4,
  moveCall = 0x0809DEB8, move = 0x080978AC, animCall = 0x0809DEBC, anim = 0x08097024,
  animLit = 0x08097100, animWrap = 0x0809712C,
  filtCall = 0x08131046, filtRange = 0x08130ED4, maskLit = 0x08131002, tabLit = 0x08130EE2,
  rFirst = 0x08130F8C, r80 = 0x08130FB6, rC0 = 0x08130FBA,
}

local F = require("src.zelda.alttp.Fairy123")
local imm8, blTarget, lit = F.imm8, F.blTarget, F.lit
local MOVS, CMP = 0x2000, 0x2800
local function off(a) return a - 0x08000000 end
local function s8(v) v = band(v, 0xFF) return v >= 128 and v - 256 or v end
local function s16(v) v = band(v, 0xFFFF) return v >= 32768 and v - 65536 or v end

function M.extract(rom, R, check)
  if not (rom and rom.data and rom.u16 and rom.u32) then return {} end
  local S = M.SITES
  local ok = true
  local function need(v) if v == nil then ok = false end return v end
  local function mv(a) return need(imm8(rom, a, 0xF800, MOVS)) end
  local t = {}
  ok = blTarget(rom, S.aCall) == S.a and blTarget(rom, S.bCall17) == S.b and blTarget(rom, S.bCall18) == S.b
    and blTarget(rom, S.initCall) == S.init and blTarget(rom, S.repCall) == S.rep
    and blTarget(rom, S.moveCall) == S.move and blTarget(rom, S.animCall) == S.anim
    and blTarget(rom, S.filtCall) == S.filtRange
  t.wait, t.turn = mv(S.wait), mv(S.turn)
  local up, upHi = mv(S.upTgt), mv(S.upTgtHi)
  t.tgtUp = up and upHi and s16(upHi * 256 + up)
  t.tgtDn = mv(S.dnTgt)
  t.aVyUp, t.aVyDn, t.aVxDn = mv(S.aVyUp), mv(S.aVyDn), mv(S.aVxDn)
  t.aFaceUp, t.aFaceDn = mv(S.aFaceUp), mv(S.aFaceDn)
  local eu, euHi = mv(S.endUp), mv(S.endUpHi)
  t.endUp = eu and euHi and s16(euHi * 256 + eu)
  t.endDn, t.endTurn = mv(S.endDn), mv(S.endTurn)
  t.bFace, t.bVyUp, t.bVxUp, t.bVyDn, t.bVxDn, t.bVyOut = mv(S.bFace), mv(S.bVyUp), mv(S.bVxUp), mv(S.bVyDn), mv(S.bVxDn), mv(S.bVyOut)
  t.animWrap = need(imm8(rom, S.animWrap, 0xF800, CMP))
  local rx, ry, at = need(lit(rom, S.repX)), need(lit(rom, S.repY)), need(lit(rom, S.animLit))
  local mk, tb = need(lit(rom, S.maskLit)), need(lit(rom, S.tabLit))
  -- the filtered ranges' code (first colour after 0, the jump past 0x80)
  ok = ok and imm8(rom, S.rFirst, 0xF800, MOVS) == 0x20 and imm8(rom, S.r80, 0xF800, CMP) == 0x80
    and imm8(rom, S.rC0, 0xF800, MOVS) == 0xC0
  local inRom = function(a) return a and a >= 0x08000000 and a < 0x08400000 end
  if ok and inRom(rx) and inRom(ry) and inRom(at) and inRom(mk) and inRom(tb) then
    t.repX, t.repY = {}, {}
    for i = 0, 3 do
      t.repX[i] = s16(rom:u16(off(rx) + i * 2)); t.repY[i] = s16(rom:u16(off(ry) + i * 2))
    end
    t.animFrames = {}
    for i = 0, 3 do
      local h = rom:u16(off(at) + i - i % 2)
      t.animFrames[i] = band(i % 2 == 1 and math.floor(h / 256) or h, 0xFF)
    end
    t.mask, t.tab = {}, {}
    for i = 0, 15 do t.mask[i] = rom:u16(off(mk) + i * 2) end
    for v = 0, 31 do t.tab[v] = { rom:u16(off(tb) + v * 4), rom:u16(off(tb) + v * 4 + 2) } end
  else ok = false end
  if ok then
    -- the filter takes every level to 0 over the darkening's steps and back
    -- (checked with Stair135's end / load level when present)
    for i = 0, 15 do if t.mask[i] == 0 then ok = false end end
    for i = 0, 3 do if (t.animFrames[i] or 0) == 0 then ok = false end end
    ok = ok and (t.animWrap or 0) > 0 and (t.wait or 0) > 0 and (t.turn or 0) > 0 and t.tgtUp and t.endUp
  end
  if not ok then if check then check(false, "stair136: the spiral stairs' walk and palette filter") end return {} end
  if check then check(true, "stair136: the spiral stairs' walk and palette filter") end
  t.ok = true
  return t
end

-- ------------------------------------------------------------ run time
local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
local function T135(game)
  local t = game and game.data and game.data.t and game.data.t.stair135
  return t and t.ok and t
end
M.T = T
function M.on(game) return not M.disabled and T(game) ~= nil and T135(game) ~= nil end

-- ---- the walk (relative to nothing: Link's own coordinates)
function M.newWalk(t, up, x, y, facing, steps)
  return { up = up, x = x, y = y, sx = 0, sy = 0, vx = 0, vy = 0, c03 = t.wait, c0A = t.turn, f93 = 0,
           tgt = x + (up and t.tgtUp or t.tgtDn), face = facing or 0, st = ((steps or 0) > 4) and 0 or (steps or 0),
           ac = 0, corrX = 0, corrY = 0 }
end

local function moveAxis(c, sub, vel)
  local tmp = c * 256 + sub + s8(vel) * 16
  return math.floor(tmp / 256), tmp % 256
end
local function anim(t, w)
  if w.st > 5 then w.st = 0 return end
  w.ac = w.ac + 1
  if w.ac >= t.animFrames[math.floor(w.face / 2) % 4] then
    w.ac = 0
    w.st = w.st + 1
    if w.st == t.animWrap then w.st = 0 end
  end
end
local function move(w)
  w.y, w.sy = moveAxis(w.y, w.sy, w.vy)
  w.x, w.sx = moveAxis(w.x, w.sx, w.vx)
end

-- 0x0809DDF4: one frame (returns "end" on the frame the walk reaches its target)
function M.walkA(t, w)
  if w.f93 ~= 0 then return nil end
  w.vy = w.up and t.aVyUp or t.aVyDn
  w.c03 = w.c03 - 1
  if w.c03 < 0 then
    w.c03 = 0
    if w.up then w.vy = 0; w.vx = t.aVyUp else w.vy = t.aVyDn; w.vx = t.aVxDn end
  end
  anim(t, w); move(w)
  if w.c03 == 0 then
    w.c0A = w.c0A - 1
    if w.c0A < 0 then w.c0A = 0; w.face = w.up and t.aFaceUp or t.aFaceDn end
  end
  if band(w.x, 0xFF) == band(w.tgt, 0xFF) then
    local i = w.up and 2 or 0
    w.x = w.x + t.repX[i] + (w.corrX or 0)
    w.y = w.y + t.repY[i] + (w.corrY or 0)
    w.tgt = w.x + (w.up and t.endUp or t.endDn)
    w.f93 = 1
    w.c0A = t.endTurn
    w.ended = true
    return "end"
  end
  return nil
end

-- 0x0809E034: one frame of the walk-out
function M.walkB(t, w)
  w.c0A = w.c0A - 1
  if w.c0A < 0 then w.c0A = 0; w.face = t.bFace end
  if w.up then w.vy, w.vx = t.bVyUp, t.bVxUp else w.vy, w.vx = t.bVyDn, t.bVxDn end
  if w.f93 == 2 then w.vy, w.vx = t.bVyOut, 0 end
  anim(t, w); move(w)
  if band(w.x, 0xFF) == band(w.tgt, 0xFF) then w.f93 = 2 end
end

local function copy(a)
  local b = {}
  for k, v in pairs(a) do b[k] = v end
  return b
end

-- one module frame for both: the walk, Stair135's step, the walk-out in
-- steps 17 / 18; returns Stair135.frame's answer
function M.step(t, t135, st, w)
  local S = require("src.zelda.alttp.Stair135")
  local s0 = st.s
  M.walkA(t, w)
  local r = S.frame(t135, st)
  if s0 == 17 or s0 == 18 then M.walkB(t, w) end
  return r
end

-- where the rest of the module leaves Link (no correction), from a copy
function M.finish(t, t135, st, w)
  local cs, cw = copy(st), copy(w)
  cw.corrX, cw.corrY = 0, 0
  local S = require("src.zelda.alttp.Stair135")
  for _ = 1, 4000 do
    local s0 = cs.s
    M.walkA(t, cw)
    local r = S.frame(t135, cs)
    if s0 == 17 or s0 == 18 then M.walkB(t, cw) end
    if r == "done" then return cw.x, cw.y, cw end
  end
  return nil
end

-- ---- the filter: a 32-entry level table for the module's state (nil: none)
local function loadStep() return require("src.zelda.alttp.Stair135").LOAD_STEP end
local function bitOff(t, v, c) return band(t.tab[v][c > 15 and 2 or 1], t.mask[c % 16]) == 0 end
function M.levels(t, t135, st)
  if not st then return nil end
  local s = st.s
  local key, kind, k
  if s <= 2 and st.cfa == 0 then
    k = st.cf8
    if k <= 0 then return nil end
    kind = "d"
  elseif s <= loadStep() then kind, k = "d", 99
  elseif s <= 15 and st.cfa == 2 then
    kind, k = "u", t135.loadLevel - st.cf8
  else return nil end
  t.cache136 = t.cache136 or {}
  key = kind .. k
  local c = t.cache136[key]
  if c then return c end
  c = {}
  for v = 0, 31 do
    if kind == "d" then
      if k == 99 then c[v] = 0
      else
        local n = 0
        for i = 0, k - 1 do if bitOff(t, v, i) then n = n + 1 end end
        c[v] = math.max(0, v - n)
      end
    else
      local n = 0
      for i = 0, k - 1 do
        local lv = t135.loadLevel - i
        if lv >= 0 and bitOff(t, v, lv) then n = n + 1 end
      end
      c[v] = math.min(v, n)
    end
  end
  t.cache136[key] = c
  return c
end

-- ---- drawing
local SRC = [[
uniform Image lut;
vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
  vec4 p = Texel(tex, tc);
  if (p.a <= 0.0) return vec4(0.0);
  vec3 c = p.rgb / p.a;
  vec3 lv = floor(c * 31.0 + 0.5);
  float r = Texel(lut, vec2((lv.r + 0.5) / 32.0, 0.5)).r;
  float g = Texel(lut, vec2((lv.g + 0.5) / 32.0, 0.5)).r;
  float b = Texel(lut, vec2((lv.b + 0.5) / 32.0, 0.5)).r;
  return vec4(vec3(r, g, b) * p.a, p.a) * color;
}
]]
local D = {}
local function shader()
  if D.failed then return nil end
  if not D.sh then
    local ok, s = pcall(love.graphics.newShader, SRC)
    if not ok then D.failed = true return nil end
    D.sh = s
    D.id = love.image.newImageData(32, 1)
  end
  return D.sh
end
function M.beginCapture(game, lv)
  local lg = love.graphics
  if not (lg and lg.newCanvas and lg.setCanvas) or not shader() then return false end
  local prev = lg.getCanvas()
  local w, h, dpi
  if prev then w, h = prev:getDimensions(); dpi = prev.getDPIScale and prev:getDPIScale() or 1
  else w, h = lg.getDimensions(); dpi = lg.getDPIScale and lg.getDPIScale() or 1 end
  if not D.cv or D.w ~= w or D.h ~= h or D.dpi ~= dpi then
    local ok, cv = pcall(lg.newCanvas, w, h, { dpiscale = dpi })
    if not ok then return false end
    D.cv, D.w, D.h, D.dpi = cv, w, h, dpi
  end
  if D.lv ~= lv then
    for v = 0, 31 do local x = (lv[v] or v) / 31; D.id:setPixel(v, 0, x, x, x, 1) end
    if D.img then pcall(D.img.release, D.img) end
    D.img = love.graphics.newImage(D.id)
    D.img:setFilter("nearest", "nearest")
    D.lv = lv
  end
  lg.setCanvas({ D.cv, stencil = true })
  lg.clear(0, 0, 0, 1)   -- as G:draw clears the screen
  game.cap136 = { prev = prev }
  return true
end
function M.endCapture(game, redraw)
  local cap = game.cap136
  if not cap then return end
  game.cap136 = nil
  local lg = love.graphics
  lg.setCanvas(cap.prev)
  lg.push("all")
  lg.origin()
  lg.setShader(D.sh)
  D.sh:send("lut", D.img)
  lg.setColor(1, 1, 1, 1)
  lg.setBlendMode("alpha", "premultiplied")
  lg.draw(D.cv, 0, 0)
  lg.pop()
  if redraw and game.link and game.drawLink then
    -- Link's OBJ row is left out of the filter: drawn again over the field
    -- (his shadow is a field sprite row: not again)
    local ss = rawget(game, "shadowSprites")
    game.shadowSprites = function() return nil end
    local ok, e = pcall(game.drawLink, game, game.link)
    game.shadowSprites = ss
    if not ok then error(e) end
  end
  game.stair136Drawn = (game.stair136Drawn or 0) + 1
end

function M.install(G)
  if G.stair136Installed then return end
  G.stair136Installed = true
  local S = require("src.zelda.alttp.Stair135")
  local I = require("src.zelda.alttp.Interior")
  -- the camera keeps its spot through the module
  local cam0 = I.camera
  function I:camera(lx, ly, ...)
    local c = self.camAt136
    if c then lx, ly = c[1], c[2] end
    return cam0(self, lx, ly, ...)
  end
  local ur0 = G.updateRoom
  function G:updateRoom(...)
    local st = self.spiral135
    local inside = self.interior
    if not (st and inside and M.on(self) and S.on(self)) then
      if inside and inside.camAt136 and not st then inside.camAt136 = nil end
      return ur0(self, ...)
    end
    local t, t135 = T(self), T135(self)
    local lk = self.link
    local w = st.walk136
    if not w then
      w = M.newWalk(t, band(st.b0a or 0, 4) ~= 0, lk.x, lk.y, lk.facing, lk.steps)
      st.walk136 = w
      inside.camAt136 = { lk.x, lk.y }
    end
    local s0 = st.s
    if M.walkA(t, w) == "end" then self.stair136Ends = (self.stair136Ends or 0) + 1 end
    local loads0 = self.spiral135Loads or 0
    local r = ur0(self, ...)
    inside = self.interior
    if (self.spiral135Loads or 0) ~= loads0 and inside then
      -- the port's landing (and level): where the walk-out ends
      w.landX, w.landY = lk.x, lk.y
      inside.camAt136 = { lk.x, lk.y }
      local fx, fy = M.finish(t, t135, st, w)
      if fx then
        w.corrX, w.corrY = w.landX - fx, w.landY - fy
        self.stair136Rom = { fx, fy, w.landX, w.landY }
        -- (a walk that already ended takes it now, in the dark)
        if w.ended then w.x, w.y, w.tgt = w.x + w.corrX, w.y + w.corrY, w.tgt + w.corrX end
      end
    end
    if s0 == 17 or s0 == 18 then M.walkB(t, w) end
    lk.x, lk.y, lk.facing, lk.steps, lk.counter = w.x, w.y, w.face, w.st, 0
    if not self.spiral135 then
      if w.landX and not w.ended then lk.x, lk.y = w.landX, w.landY end
      if inside then inside.camAt136 = nil end
      self.stair136Done = (self.stair136Done or 0) + 1
    end
    return r
  end
  -- the field through the filter; Link and the HUD after it
  local dr0 = G.drawRoom
  function G:drawRoom(...)
    local st = self.spiral135
    local lv = st and not self.headless and M.on(self) and M.levels(T(self), T135(self), st)
    if not lv or not M.beginCapture(self, lv) then return dr0(self, ...) end
    local res = { pcall(dr0, self, ...) }
    if self.cap136 then M.endCapture(self, false) end
    if not res[1] then error(res[2]) end
    return unpack(res, 2)
  end
  local xf0 = G.drawCrossfade
  function G:drawCrossfade(...)
    if self.cap136 then M.endCapture(self, true) end
    if xf0 then return xf0(self, ...) end
  end
  -- the filter is the stair's fade: no seamless crossfade from the last
  -- (filtered) picture over the loaded room
  local cf0 = G.startCrossfade
  function G:startCrossfade(...)
    if self.spiral135 and M.on(self) then return end
    if cf0 then return cf0(self, ...) end
  end
  S.noVeil = function(game) return M.on(game) end
end

return M
