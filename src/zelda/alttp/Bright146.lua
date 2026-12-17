-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 146: ADJUST BRIGHTNESS IN THE GAME.
--
-- Read on the cartridge: every colour the game puts on screen goes through
-- a 5-bit curve per channel picked by IWRAM +7 (the file's ADJUST
-- BRIGHTNESS, OPTIONS beside a used file; the record's +0x25): the palette
-- converter 0x08130D9C (the master palettes into 0x02030000, `ldrb r4,
-- [0x03000000, #7]`, table literal 0x08130DAE) and the single-colour filter
-- 0x08133468 (the HUD, the world map; table literal 0x08133476) index the
-- same table of three 32-entry u16 curves by +7 * 64. Played in the front
-- end (scratch FrontRun, fe145 plan b1): DARK = 0 (the identity), NORMAL = 1
-- (a fresh file's value), BRIGHT = 2.
-- Found: the port drew the raw colours -- the DARK setting -- whatever the
-- file's choice; a fresh file is NORMAL, a brighter curve.
-- Now: the game's picture is drawn through the file's curve (a canvas and a
-- 32-entry lookup per channel, as Stair136's filter); the live front end is
-- left alone (the cartridge's own code converts its colours). The world
-- map's fades (OwMap146) step the converted colours, as the GBA's fade
-- steps the converted palette: they are drawn after the curve.
-- OURS: other fades drawn inside the game's picture (Start143's quit, the
-- dark rooms' steps) take the curve after their step.

local bit = require("bit")
local band = bit.band

local M = { NAME = "bright146" }

M.SITES = {
  conv = 0x08130D9C, convLit = 0x08130DAE, convIw = 0x08130DC4, filter = 0x08133468, filterLit = 0x08133476, filterIw = 0x08133472,
}
M.IW_BRIGHT = 0x03000007
M.REC_BRIGHT = 0x25

local F = require("src.zelda.alttp.Fairy123")
local lit = F.lit
local function off(a) return a - 0x08000000 end

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local t = { curves = {} }
  local a, b = lit(rom, S.convLit), lit(rom, S.filterLit)
  -- ldrb r4, [r0, #7] / ldrb r3, [r0, #7] (r0 = 0x03000000 from movs #0xC0 / lsls #0x12)
  local ok = a ~= nil and a == b and rom:u16(off(S.convIw)) == 0x79C4 and rom:u16(off(S.filterIw)) == 0x79C3
    and rom:u16(off(S.conv)) == 0xB5F0 and rom:u16(off(S.filter)) == 0xB510
  if ok then
    for lv = 0, 2 do
      local c = {}
      for i = 0, 31 do
        local v = rom:u16(off(a) + lv * 64 + i * 2)
        if v > 31 then ok = false end
        c[i] = v
      end
      t.curves[lv] = c
    end
  end
  if ok then
    -- the levels as the front end shows them: 0 the identity, each curve rising
    for i = 0, 31 do if t.curves[0][i] ~= i then ok = false end end
    for lv = 1, 2 do for i = 1, 31 do if t.curves[lv][i] < t.curves[lv][i - 1] then ok = false end end end
  end
  if check then check(ok == true, "bright146: the ADJUST BRIGHTNESS curves (both converters' literal / IWRAM +7 loads checked, three monotonic curves, level 0 = identity)") end
  if not ok then return {} end
  t.ok = true
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T

-- the file's level: IWRAM +7 at the front end's hand-over (Text145 keeps it), else the record's +0x25, else NORMAL
function M.levelOf(game)
  local v = game.bright145
  if v == nil then
    local rec = game.front144Rec or (type(game.opts) == "table" and type(game.opts.save) == "table" and game.opts.save.front144Rec)
    if type(rec) == "table" then v = rec[M.REC_BRIGHT + 1] end
  end
  if type(v) ~= "number" or v < 0 or v > 2 then v = 1 end
  return v
end

-- a colour (0..1 per channel, from 5 bits) through the curve
function M.apply(t, lv, c)
  local cv = t.curves[lv] or t.curves[0]
  local i = math.floor(c * 31 + 0.5)
  if i < 0 then i = 0 elseif i > 31 then i = 31 end
  return cv[i] / 31
end

local SRC = [[
uniform Image lut;
vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
  vec4 p = Texel(tex, tc);
  if (p.a <= 0.0) return vec4(0.0);
  if (abs(p.a - 0.5) < 0.02) return vec4(p.rgb, 1.0) * color;   // r147 (Order147): already through the curve
  vec3 c = p.rgb / p.a;
  vec3 lv = floor(c * 31.0 + 0.5);
  float r = Texel(lut, vec2((lv.r + 0.5) / 32.0, 0.5)).r;
  float g = Texel(lut, vec2((lv.g + 0.5) / 32.0, 0.5)).r;
  float b = Texel(lut, vec2((lv.b + 0.5) / 32.0, 0.5)).r;
  return vec4(vec3(r, g, b) * p.a, p.a) * color;
}
]]
local D = {}
M.D = D   -- r147: Order147 reads the capture canvas / lookup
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

-- an overlay to draw after the curve (the world map's fades); drawn at once when no capture runs
function M.post(game, fn)
  if game.bright146Cap then
    local l = game.bright146Cap.post
    l[#l + 1] = fn
  else
    fn()
  end
end

local function wanted(game)
  if M.disabled or game.headless or game.bright146Cap then return nil end
  if game.state == "front" or game.state == "fs" then return nil end
  local t = T(game)
  if not t then return nil end
  local lv = M.levelOf(game)
  if lv == 0 then return nil end
  return t, lv
end

function M.install(G)
  if G.bright146Installed then return end
  G.bright146Installed = true
  local dr0 = G.draw
  function G:draw(...)
    local t, lv = wanted(self)
    local lg = love and love.graphics
    if not (t and lg and lg.newCanvas and lg.setCanvas and shader()) then return dr0(self, ...) end
    local prev = lg.getCanvas()
    local w, h, dpi
    if prev then w, h = prev:getDimensions(); dpi = prev.getDPIScale and prev:getDPIScale() or 1
    else w, h = lg.getDimensions(); dpi = lg.getDPIScale and lg.getDPIScale() or 1 end
    if not D.cv or D.w ~= w or D.h ~= h or D.dpi ~= dpi then
      local ok, cv = pcall(lg.newCanvas, w, h, { dpiscale = dpi })
      if not ok then return dr0(self, ...) end
      if D.cv then pcall(D.cv.release, D.cv) end
      D.cv, D.w, D.h, D.dpi = cv, w, h, dpi
    end
    if D.lv ~= lv or D.t ~= t then
      local cv = t.curves[lv]
      for v = 0, 31 do local x = cv[v] / 31; D.id:setPixel(v, 0, x, x, x, 1) end
      if D.img then pcall(D.img.release, D.img) end
      D.img = lg.newImage(D.id)
      D.img:setFilter("nearest", "nearest")
      D.lv, D.t = lv, t
    end
    local cap = { post = {} }
    self.bright146Cap = cap
    lg.setCanvas({ D.cv, stencil = true })
    lg.clear(0, 0, 0, 1)   -- as G:draw clears the screen
    local ok, r = pcall(dr0, self, ...)
    self.bright146Cap = nil
    lg.setCanvas(prev)
    lg.push("all")
    lg.origin()
    lg.setShader(D.sh)
    D.sh:send("lut", D.img)
    lg.setColor(1, 1, 1, 1)
    lg.setBlendMode("alpha", "premultiplied")
    lg.draw(D.cv, 0, 0)
    lg.pop()
    for _, fn in ipairs(cap.post) do fn() end
    self.bright146Drawn = (self.bright146Drawn or 0) + 1
    if not ok then error(r, 0) end
    return r
  end
end

return M
