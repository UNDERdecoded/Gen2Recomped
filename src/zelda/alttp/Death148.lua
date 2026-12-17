-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 148: THE GAME OVER'S FADES FROM THE CARTRIDGE'S OWN RUN.
--
-- Traced: module 0x12 (0x080B1728: the state +0x9AD through the table at the
-- literal of 0x080B172A) run a frame at a time in a scratch FrontRun with a
-- grey ramp in the palette buffers (scratch go148.lua):
--   states 0 / 1 / 2 on the first frame, then +0xA02 = 32 counts down (the
--   picture held); state 3 (0x080B0D78) steps the BG colours 0x20-0x7F (the
--   SNES layout of the working palette 0x02000C00: the field's BG palettes;
--   the HUD's colours 0x00-0x1F and the sprites' 0x80-0xFF are left alone)
--   one down a channel a frame for 16 frames, then fills them and the
--   backdrop with the colour filter 0x08133468 of 0x18 (`movs r0, #0x18`
--   0x080B0DA2: red 24 through ADJUST BRIGHTNESS's curve, 29 at NORMAL),
--   sound 8, and starts Link's spin (0x080AF204 / 0x080AF310: 14 steps by the
--   timer table, 80 frames); state 5 holds 64 frames (a fairy in a bottle is
--   taken here, Revive105), then takes the red down one curve step a frame to
--   black (24 frames); 8 frames later state 6 / 7: the GAME OVER letters.
-- Found: the port faded the whole picture (HUD and sprites too) to black over
-- 58 frames and continued at frame 96 (Escape.lua, round 7).
-- Now: the import runs the module the same way (FrontRun, each brightness
-- level) and keeps per frame the dim step, the red level and the sounds; the
-- game over draws them: the field's BG through the curve and the dim step,
-- then all red, with the sprites drawn over it as they are (a second sprites-
-- only pass of the field); the HUD as it is; the continue at the letters'
-- frame.
-- OURS: Link's spin poses (the pose table at 0x0816E868) are not drawn (he
-- keeps his last picture); the GAME OVER letters and the save / continue menu
-- (states 7..) are not ported (the continue follows at once); a sprite behind
-- a BG layer shows over the dimmed BG; the backdrop is dimmed with the BG.

local bit = require("bit")
local band, rshift = bit.band, bit.rshift

local M = { NAME = "death148" }

M.SITES = { modLit = 0x080B172A, table = 0x0816E924, st3 = 0x080B0D79, st4 = 0x080B1835, red = 0x080B0DA2,
  entry = 0x080B1728, player = 0x0812A324, pan = 0x080BEA28, song = 0x08134708, lz = 0x08135B8C }
local B = 0x03002230
local CAP = 600

-- the module run on a made-up machine at one brightness level: per frame { st, k (dim), red (nil before the fill) }, sounds
function M.run(bytes, lv)
  local FR = require("src.zelda.alttp.FrontRun")
  local S = FR.new(bytes)
  local r = S.r
  local function ret() r[15] = r[14] - r[14] % 2; return true end
  local snd = {}
  local fr = 0
  local S2 = M.SITES
  S.hooks[S2.player] = function() snd[#snd + 1] = { fr, r[0] }; return ret() end
  S.hooks[S2.pan] = function() snd[#snd + 1] = { fr, r[0] }; return ret() end
  S.hooks[S2.song] = ret
  S.hooks[S2.lz] = ret
  for i = 0, 511 do local v = i % 32; S.w16(0x02000C00 + i * 2, v + v * 32 + v * 1024); S.w16(0x02001000 + i * 2, v + v * 32 + v * 1024) end   -- both palette buffers (the working one and the target)
  S.w8(0x03000007, lv)
  S.w8(B + 0x9AD, 0)
  local frames, cont = {}, nil
  for f = 0, CAP do
    fr = f
    local ok = pcall(S.call, S2.entry, 5000000)
    if not ok then return nil end
    local st = S.r8(B + 0x9AD)
    if st >= 7 then cont = f; break end
    local bg = band(S.r16(0x02000C00 + 0x5F * 2), 31)   -- a BG colour (31 in the ramp)
    local e0 = S.r16(0x02000C00)
    local red = (st >= 4) and band(e0, 31) or nil
    frames[f + 1] = { st, red and 0 or (31 - bg), red }
  end
  if not cont then return nil end   -- (gave up: no letters' state within the cap)
  return { frames = frames, cont = cont, snd = snd }
end

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local F = require("src.zelda.alttp.Fairy123")
  local S = M.SITES
  local ok = F.lit(rom, S.modLit) == S.table and rom:u32(S.table - 0x08000000 + 3 * 4) == S.st3
    and rom:u32(S.table - 0x08000000 + 4 * 4) == S.st4 and F.imm8(rom, S.red, 0xFF00, 0x2000) == 0x18
  local t = { lv = {} }
  if ok then
    for lv = 0, 2 do
      local run = M.run(rom.data, lv)
      if not run then ok = false break end
      -- relations: a 16-step dim before the fill, red > 0 at the fill, black before the letters
      local maxK, firstRed, lastRed = 0, nil, nil
      for _, e in ipairs(run.frames) do
        if not e[3] then maxK = math.max(maxK, e[2]) end
        if e[3] and not firstRed then firstRed = e[3] end
        if e[3] then lastRed = e[3] end
      end
      if not (maxK == 16 and firstRed and firstRed > 0 and lastRed == 0) then ok = false break end
      t.lv[lv] = run
    end
  end
  if check then check(ok == true, "death148: module 0x12's fades from its own run (table / states / red immediate checked; dim / red / black relations)") end
  if not ok then return {} end
  t.ok = true
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T

local function level(game)
  local okB, Bh = pcall(require, "src.zelda.alttp.Bright146")
  return (okB and Bh.levelOf and Bh.levelOf(game)) or 0, okB and Bh or nil
end

-- the run for this game's brightness level
function M.runOf(game)
  local t = T(game)
  if not t then return nil end
  local lv = level(game)
  return t.lv[lv] or t.lv[0]
end

-- the frame's entry for the game over's counter t (t = 1 on the first module frame)
function M.entry(run, t)
  local f = math.max(1, math.min(#run.frames, t))
  return run.frames[f]
end

-- the effect wanted this frame: nil, or { k = dim steps, red = level or nil }
function M.effect(game)
  local go = game.gameOver
  if M.disabled or not go or go.revive105 then return nil end
  local run = M.runOf(game)
  if not run then return nil end
  local e = M.entry(run, go.t or 0)
  if not e then return nil end
  if (e[2] or 0) == 0 and not e[3] then return nil end
  return { k = e[2] or 0, red = e[3] }
end

local SRC = [[
uniform Image lut;
uniform float useLut;
uniform float k;
uniform float hasRed;
uniform float red;
uniform float outA;
vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
  vec4 p = Texel(tex, tc);
  if (hasRed > 0.5) return vec4(red / 31.0, 0.0, 0.0, outA);
  if (p.a <= 0.0) return p;
  vec3 c;
  if (abs(p.a - 0.5) < 0.02) { c = p.rgb; }
  else {
    c = p.rgb / p.a;
    if (useLut > 0.5) {
      vec3 lv = floor(c * 31.0 + 0.5);
      c = vec3(Texel(lut, vec2((lv.r + 0.5) / 32.0, 0.5)).r, Texel(lut, vec2((lv.g + 0.5) / 32.0, 0.5)).r,
               Texel(lut, vec2((lv.b + 0.5) / 32.0, 0.5)).r);
    }
  }
  vec3 q = max(floor(c * 31.0 + 0.5) - k, 0.0) / 31.0;
  return vec4(q, outA);
}
]]
local O = {}
local function shader()
  if O.failed then return nil end
  if not O.sh then
    local ok, s = pcall(love.graphics.newShader, SRC)
    if not ok then O.failed = true return nil end
    O.sh = s
  end
  return O.sh
end
M.O = O

local function canvasLike(key, cv)
  local lg = love.graphics
  local w, h, dpi = cv:getWidth(), cv:getHeight(), cv.getDPIScale and cv:getDPIScale() or 1
  local c = O[key]
  if c and O[key .. "w"] == w and O[key .. "h"] == h and O[key .. "d"] == dpi then return c end
  local ok, n = pcall(lg.newCanvas, w, h, { dpiscale = dpi })
  if not ok then return nil end
  if c then pcall(c.release, c) end
  O[key], O[key .. "w"], O[key .. "h"], O[key .. "d"] = n, w, h, dpi
  return n
end

-- the field drawn so far (the current canvas: BG and sprites) through the curve and the dim step, or all red; marked
-- as curved (alpha 0.5) inside Bright146's capture
function M.post(game, eff)
  local lg = love and love.graphics
  if not (lg and lg.getCanvas and shader()) then return false end
  local cv = lg.getCanvas()
  if not cv then return false end
  local _, Bh = level(game)
  local D = Bh and Bh.D
  local capt = game.bright146Cap and D and D.cv == cv and D.img
  local tmp = canvasLike("tmp", cv)
  if not tmp then return false end
  if not O.idLut then
    local id = love.image.newImageData(32, 1)
    for v = 0, 31 do id:setPixel(v, 0, v / 31, v / 31, v / 31, 1) end
    O.idLut = lg.newImage(id)
    O.idLut:setFilter("nearest", "nearest")
  end
  lg.push("all")
  lg.setScissor()
  lg.origin()
  lg.setShader()
  lg.setColor(1, 1, 1, 1)
  lg.setCanvas(tmp)
  lg.setBlendMode("replace", "premultiplied")
  lg.draw(cv, 0, 0)
  lg.setCanvas({ cv, stencil = true })
  lg.setShader(O.sh)
  O.sh:send("lut", capt and D.img or O.idLut)
  O.sh:send("useLut", capt and 1 or 0)
  O.sh:send("k", eff.k or 0)
  O.sh:send("hasRed", eff.red and 1 or 0)
  O.sh:send("red", eff.red or 0)
  O.sh:send("outA", capt and 0.5 or 1)
  lg.draw(tmp, 0, 0)
  lg.pop()
  game.death148Post = (game.death148Post or 0) + 1
  return true
end

-- the sprites again over it: the field drawn with its BG off (rooms: bgOff; outdoors: blank screens) into a clear
-- canvas, without the HUD, then laid over
function M.sprites(game, draw0)
  local lg = love.graphics
  local cv = lg.getCanvas()
  if not cv then return false end
  local sp = canvasLike("spr", cv)
  if not sp then return false end
  local clear0 = lg.clear
  local view = game.view
  local had = view and rawget(view, "screen")
  local ob, rn, cf = rawget(game, "drawOverlayBack"), rawget(game, "drawRain"), rawget(game, "drawCrossfade")
  O.blank = O.blank or lg.newImage(love.image.newImageData(1, 1))
  local blank = { bg1 = O.blank, bg2 = O.blank }
  lg.push("all")
  lg.setCanvas({ sp, stencil = true })
  clear0(0, 0, 0, 0)
  lg.clear = function() clear0(0, 0, 0, 0) end
  if view then rawset(view, "screen", function() return blank end) end
  game.drawOverlayBack, game.drawRain, game.drawCrossfade = false, false, false
  game.death148Pass2 = true
  local ok, err = pcall(draw0, game)
  game.death148Pass2 = nil
  lg.clear = clear0
  if view then rawset(view, "screen", had) end
  game.drawOverlayBack, game.drawRain, game.drawCrossfade = ob, rn, cf
  lg.pop()
  if not ok then error(err, 0) end
  lg.push("all")
  lg.setScissor()
  lg.origin()
  lg.setShader()
  lg.setColor(1, 1, 1, 1)
  lg.setBlendMode("alpha", "premultiplied")
  lg.draw(sp, 0, 0)
  lg.pop()
  game.death148Spr = (game.death148Spr or 0) + 1
  return true
end

function M.install(G)
  if G.death148Installed then return end
  G.death148Installed = true
  -- the timing: the cartridge's frame of the letters' state (set when an import is bound, the same at every level);
  -- its sounds on their frames
  require("src.zelda.alttp.RomTables").onBind(function(all)
    local d = all and all[M.NAME]
    local run = d and d.ok and d.lv and (d.lv[1] or d.lv[0])
    if run and not M.disabled then G.GAMEOVER_FRAMES = run.cont + 1 end
  end)
  local go0 = G.updateGameOver
  if go0 then
    function G:updateGameOver(...)
      local run = not M.disabled and M.runOf(self)
      local go = self.gameOver
      if run and go and not go.revive105 then
        G.GAMEOVER_FRAMES = run.cont + 1
        local f = (go.t or 0)   -- the frame about to run (go0 adds 1): run frame f
        for _, s in ipairs(run.snd) do
          if s[1] == f then
            local okS, Sfx = pcall(require, "src.zelda.alttp.Sfx")
            if okS and Sfx.start and self.data.t and self.data.t.sfx then Sfx.start(self, s[2], "death148") end
            self.death148Snd = (self.death148Snd or 0) + 1
          end
        end
      end
      return go0(self, ...)
    end
  end
  -- no black overlay over the HUD: the field takes the fades (below)
  local dg0 = G.drawGameOver
  function G:drawGameOver(...)
    if not M.disabled and M.runOf(self) and self.gameOver and not self.gameOver.revive105 then return end
    if dg0 then return dg0(self, ...) end
  end
  -- the field's pass: after the field (the crossfade's call ends both field paths, also in a zoomed / wide view where
  -- the HUD is drawn apart), else before the HUD; no HUD in the sprites-only pass
  local function fieldPass(self)
    local eff = self.death148Eff
    if eff and self.death148Draw0 and not self.death148Pass2 and not self.death148Posted then
      self.death148Posted = true
      if M.post(self, eff) then M.sprites(self, self.death148Draw0) end
    end
  end
  local xf0 = G.drawCrossfade
  function G:drawCrossfade(...)
    local r
    if xf0 then r = xf0(self, ...) end
    fieldPass(self)
    return r
  end
  local dh0 = G.drawHud
  function G:drawHud(...)
    if self.death148Pass2 then return end
    fieldPass(self)
    return dh0(self, ...)
  end
  local field0 = G.drawRoomField
  function G:drawRoomField(rooms, sprites, bgOff, ...)
    if self.death148Pass2 then return field0(self, rooms, sprites, true, ...) end
    return field0(self, rooms, sprites, bgOff, ...)
  end
  local dr0 = G.draw
  function G:draw(...)
    local eff = M.effect(self)
    local lg = love and love.graphics
    if self.death148Pass2 or not (eff and lg and lg.newCanvas and lg.getCanvas) then return dr0(self, ...) end
    self.death148Eff, self.death148Draw0, self.death148Posted = eff, dr0, nil
    -- a level with no curve has no capture canvas (Bright146): the frame gets this module's own
    local lv = level(self)
    local prev = lg.getCanvas()
    local own = (lv == 0) and (prev and canvasLike("own", prev) or nil)
    if lv == 0 and not prev then
      O.scr = O.scr or {}
      local w, h = lg.getDimensions()
      if not O.own or O.ownw ~= w or O.ownh ~= h then
        local okc, c = pcall(lg.newCanvas, w, h)
        if okc then O.own, O.ownw, O.ownh = c, w, h; own = c end
      else own = O.own end
    end
    if own then lg.setCanvas({ own, stencil = true }); lg.clear(0, 0, 0, 1) end
    local ok, r = pcall(dr0, self, ...)
    if own then
      lg.setCanvas(prev)
      lg.push("all"); lg.origin(); lg.setShader(); lg.setColor(1, 1, 1, 1)
      lg.setBlendMode("alpha", "premultiplied")
      lg.draw(own, 0, 0)
      lg.pop()
    end
    self.death148Eff, self.death148Draw0, self.death148Posted = nil, nil, nil
    if not ok then error(r, 0) end
    return r
  end
end

return M
