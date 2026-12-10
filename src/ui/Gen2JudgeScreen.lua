-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL'S JUDGE SCREEN (JudgeSystem, 13:$5FB8), round 111.
--
-- Row 0 holds the up/down hint, the nickname, the level, gender and shiny
-- marks; row 2 the left/right hint and the chart's heading; the front pic
-- sits at (0,6) with the dex number under it; the radar chart is the 10x12 tile
-- block at (8,4), JudgeSystemGFX's hexagon with the stat polygon painted into
-- it the way OutlineRadarChart does it -- a Bresenham walk round the six
-- vertices, each edge pixel filled toward its sector's axis by setting the
-- high bitplane (so white turns colour 2) -- and each stat's name and value
-- round it, the value's palette raised / lowered by the nature.
--
-- LEFT / RIGHT flip EVs and IVs (hChartScreen), UP / DOWN walk the party
-- skipping eggs, B leaves.  The art, palettes, strings and the chart's
-- geometry tables are the player's ROM's (field.polished.judge111, read by
-- src/import/Gen2PolishedJudge.lua); the tile and attribute positions below
-- are JudgeSystem's and _CGB_JudgeSystem's own instruction operands.
local Font = require("src.render.Font")

local S = {}
S.__index = S
S.isOpaque = true

local CHART_X, CHART_Y, CHART_W, CHART_H = 8, 4, 10, 12   -- `ld hl, $c1f8` / 12 rows of 10
local BLANK = 0x65                                         -- the chart cells cleared to $65
local BLANKS = { { 9, 4 }, { 10, 4 }, { 15, 4 }, { 16, 4 }, { 9, 15 }, { 10, 15 },
                 { 15, 15 }, { 16, 15 }, { 9, 5 }, { 16, 5 }, { 16, 14 } }
-- PrintTopStat / PrintBottomStat: the name at (x, y), the value a row below /
-- above it; c is GetNatureStatMultiplier's stat index (FillStat)
local STATS = {
  { key = "hp", x = 12, y = 2, top = true },
  { key = "attack", x = 17, y = 4, top = true },
  { key = "defense", x = 17, y = 15, top = false },
  { key = "speed", x = 12, y = 17, top = false },
  { key = "spatk", x = 6, y = 4, top = true },
  { key = "spdef", x = 6, y = 15, top = false },
}
local EV_KEYS = { "hp", "attack", "defense", "speed", "spatk", "spdef" }
local SHADES = { [0] = 1, 2 / 3, 1 / 3, 0 }

function S.new(game, opts)
  local self = setmetatable({}, S)
  self.game = game
  self.cfg = opts.judge or {}
  self.party = opts.party or {}
  self.index = opts.index or 1
  self.iv = false
  self.onClose = opts.onClose
  self:loadArt()
  self:render()
  return self
end

function S:loadArt()
  local path = self.cfg.gfx and self.cfg.gfx.path
  if not path then return end
  local ok, data = pcall(love.image.newImageData, path)
  if not ok then return end
  self.gfxData = data
  self.gfx = love.graphics.newImage(data)
  self.gfx:setFilter("nearest", "nearest")
  self.quads = {}
end

function S:tile(id, tx, ty)
  if not self.gfx then return end
  local q = self.quads[id]
  if not q then
    local iw, ih = self.gfx:getDimensions()
    q = love.graphics.newQuad(id % 10 * 8, math.floor(id / 10) * 8, 8, 8, iw, ih)
    self.quads[id] = q
  end
  love.graphics.draw(self.gfx, q, tx * 8, ty * 8)
end

local function shadeOf(r)
  return r > 5 / 6 and 0 or r > 1 / 2 and 1 or r > 1 / 6 and 2 or 3
end

-- hChart* for the current screen: EVs `or 3`, IVs a nibble doubled into a byte
function S:values()
  local mon = self.party[self.index] or {}
  local out = {}
  for c, key in ipairs(EV_KEYS) do
    if self.iv then
      local dv = (tonumber((mon.dvs or {})[key]) or 0) % 16
      out[c] = dv * 16 + dv
    else
      local ev = tonumber((mon.statExp or {})[key]) or 0
      out[c] = math.min(255, math.floor(ev) % 256)
      out[c] = out[c] - out[c] % 4 + 3          -- `or 3`
    end
  end
  return out
end

-- OutlineRadarChart + DrawAndFillRadarEdge + the four fills, on a shade grid
function S.paint(shade, g, v)
  local function point(b, c)
    if b < 0 or c < 0 or b >= CHART_W * 8 or c >= CHART_H * 8 then return end
    local i = c * 80 + b
    shade[i] = (shade[i] or 0) % 2 + 2          -- set the high bitplane bit
  end
  local function fillVertical(tbl)
    return function(b, c)
      local e = tbl[b] or c
      if c > e then c, e = e, c end
      for y = c, e do point(b, y) end
    end
  end
  local function fillHorizontal(tbl)
    return function(b, c)
      local d = tbl[c - g.fillXBase] or b
      if b > d then b, d = d, b end
      for x = b, d do point(x, c) end
    end
  end
  local up, down = fillVertical(g.lower), fillVertical(g.upper)
  local left, right = fillHorizontal(g.right), fillHorizontal(g.left)
  local function edge(b, c, d, e, fill)
    local dx, dy = math.abs(d - b), math.abs(e - c)
    if dy < dx then
      if b >= d then b, c, d, e = d, e, b, c end
      if c == e then
        for x = b, d do fill(x, c) end
        return
      end
      local step = c < e and 1 or -1
      local err = (2 * dy - dx) % 256
      while true do
        fill(b, c)
        if err < 0x80 then
          c = c + step
          err = (err - 2 * dx) % 256
        end
        err = (err + 2 * dy) % 256
        b = b + 1
        if not (d >= b) then break end
      end
    else
      if c >= e then b, c, d, e = d, e, b, c end
      if b == d then
        for y = c, e do fill(b, y) end
        return
      end
      local step = b < d and 1 or -1
      local err = (2 * dx - dy) % 256
      while true do
        fill(b, c)
        if err < 0x80 then
          b = b + step
          err = (err - 2 * dy) % 256
        end
        err = (err + 2 * dx) % 256
        c = c + 1
        if not (e >= c) then break end
      end
    end
  end
  local function over(b, c) return math.floor(b * c / 256) end
  local hp = { g.cx, (g.cy - 1 - over(v[1], g.ry)) % 256 }
  local atkX = over(v[2], g.rx) + g.cx2
  local atk = { atkX, g.forward[atkX] or g.cy }
  local defX = over(v[3], g.rx) + g.cx2
  local def = { defX, g.backslash[defX] or g.cy }
  local spe = { g.cx, over(v[4], g.ry) + g.cy }
  local sdfX = (g.cx2 - 2 - over(v[6], g.rx)) % 256
  local sdf = { sdfX, g.forward[sdfX] or g.cy }
  local satX = (g.cx2 - 2 - over(v[5], g.rx)) % 256
  local sat = { satX, g.backslash[satX] or g.cy }
  edge(hp[1], hp[2], atk[1], atk[2], down)
  edge(atk[1], atk[2], def[1], def[2], left)
  edge(def[1], def[2], spe[1], spe[2], up)
  edge(spe[1], spe[2], sdf[1], sdf[2], up)
  edge(sdf[1], sdf[2], sat[1], sat[2], right)
  edge(sat[1], sat[2], hp[1], hp[2], down)
end

function S:render()
  local g = self.cfg.chart
  if not (g and self.gfxData) then return end
  local shade = {}
  for y = 0, CHART_H * 8 - 1 do
    for x = 0, CHART_W * 8 - 1 do
      local r = self.gfxData:getPixel(x, y)
      shade[y * 80 + x] = shadeOf(r)
    end
  end
  S.paint(shade, g, self:values())
  local img = love.image.newImageData(CHART_W * 8, CHART_H * 8)
  for y = 0, CHART_H * 8 - 1 do
    for x = 0, CHART_W * 8 - 1 do
      local s = SHADES[shade[y * 80 + x]] or 1
      img:setPixel(x, y, s, s, s, 1)
    end
  end
  if self.chart then self.chart:release() end
  self.chart = love.graphics.newImage(img)
  self.chart:setFilter("nearest", "nearest")
  self.shade = shade
  -- the front pic
  local mon = self.party[self.index]
  self.pic, self.picTrue = nil, false
  if mon then
    -- the mon itself, so its form's pic and a shiny's are the ones drawn
    local path, trueColor = require("src.pokemon.Sprites").path(self.game.data, mon.species, "front",
      { mon = mon, kind = "summary" })
    if path then
      local ok, im = pcall(love.graphics.newImage, path)
      if ok then self.pic, self.picTrue = im, trueColor and true or false end
    end
  end
end

function S:update()
  self.t = (self.t or 0) + 1                    -- hVBlankCounter for the marks' orbit
  local input = self.game.input
  if input:wasPressed("b") then
    self.game.stack:pop()
    if self.onClose then self.onClose() end
    return
  end
  if input:wasPressed("left") or input:wasPressed("right") then
    self.iv = not self.iv
    self:render()
  elseif input:wasPressed("up") or input:wasPressed("down") then
    local step = input:wasPressed("up") and -1 or 1
    local Party = require("src.pokemon.Party")
    local i = self.index + step
    while self.party[i] and Party.isEgg(self.party[i]) do i = i + step end
    if self.party[i] then
      self.index = i
      self:render()
    end
  end
end

local function nature(self, mon, c)
  local ok, PS = pcall(require, "src.pokemon.Gen2PolishedStats")
  local m = ok and PS.multiplier(mon.pcNature or 0, c) or 10
  return m < 10 and 3 or m > 10 and 4 or 2
end

-- four 0..255 colours (the import rounds the CGB palettes the way CardFlip's are)
local function bytes(pal)
  return type(pal) == "table" and #pal >= 4 and pal or nil
end

function S:sgbPalettes()
  local P = require("src.render.PaletteFX")
  local pals = self.cfg.pals or {}
  local set = self.iv and pals.iv or pals.ev
  if not set then return nil end
  local function bg(i) return bytes(set[i + 1]) end
  local zones = { P.zone(bg(0), 0, 0, 19, 17), P.zone(bg(1), 0, 0, 19, 1) }
  if pals.gender then zones[#zones + 1] = P.zone(bytes(pals.gender), 18, 0, 18, 0) end
  zones[#zones + 1] = P.zone(bg(5), 9, 4, 16, 15)
  zones[#zones + 1] = P.zone(bg(5), 8, 6, 8, 13)
  zones[#zones + 1] = P.zone(bg(5), 17, 6, 17, 13)
  local mon = self.party[self.index]
  if mon then
    for c, st in ipairs(STATS) do
      local vy = st.top and st.y + 1 or st.y - 1
      zones[#zones + 1] = P.zone(bg(nature(self, mon, c)), st.x, vy, st.x + 2, vy)
    end
    if self.picTrue then
      zones[#zones + 1] = P.trueColorZone(0, 6, 6, 12)
    else
      -- the form's pair, nudged by the DVs (VaryBGPalByTempMonDVs; round 112)
      local pal = P.monPal(self.game.data, mon.species, nil,
        require("src.pokemon.Pokemon").isShiny(mon), mon)
      -- (monPal applies VaryColorsByDVs itself since round 113)
      zones[#zones + 1] = P.zone(pal, 0, 6, 6, 12)
    end
  end
  return zones
end

function S:draw()
  local data = self.game.data
  local mon = self.party[self.index] or {}
  local def = data.pokemon[mon.species] or {}
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.rectangle("fill", 0, 0, 160, 144)
  -- row 0: the up/down hint, then the nickname; row 1 the rule; row 2 the
  -- left/right hint before the heading; row 3 the bar under it
  self:tile(0x00, 0, 0)
  for col = 0, 19 do self:tile(0x0B, col, 1) end
  self:tile(0x0A, 0, 2)
  for col = 0, 9 do self:tile(0x01, col, 3) end
  self:tile(0x02, 10, 3)
  -- the chart block, then the cells JudgeSystem clears back to $65
  if self.chart then love.graphics.draw(self.chart, CHART_X * 8, CHART_Y * 8) end
  for _, b in ipairs(BLANKS) do self:tile(BLANK, b[1], b[2]) end
  -- gender (GetGender: none $64, male 7, female 8) and the shiny star
  local gender = require("src.pokemon.Pokemon").genderOf(data, mon)
  if gender == "male" then self:tile(0x07, 18, 0) elseif gender == "female" then self:tile(0x08, 18, 0) end
  if require("src.pokemon.Pokemon").isShiny(mon) then self:tile(0x09, 19, 0) end
  love.graphics.setColor(0, 0, 0, 1)
  Font.draw(mon.nickname or def.name or "", 8, 0)
  if (mon.level or 1) < 100 then
    love.graphics.setColor(1, 1, 1, 1)
    require("src.render.HudTiles").tile(0x6E, 112, 0)
    love.graphics.setColor(0, 0, 0, 1)
    Font.draw(tostring(mon.level or 1), 120, 0)
  else
    Font.draw(tostring(mon.level), 112, 0)
  end
  local heading = self.cfg.headings and (self.iv and self.cfg.headings.iv or self.cfg.headings.ev)
  if heading then Font.draw(heading, 8, 16) end
  -- the stats round the chart
  local stats = mon.stats or {}
  -- (PlaceString / PrintNum write whole tiles: the chart cells they land on
  -- are replaced, not drawn over)
  local function cells(text, tx, ty)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.rectangle("fill", tx * 8, ty * 8, math.max(1, Font.width(text)), 8)
    love.graphics.setColor(0, 0, 0, 1)
    Font.draw(text, tx * 8, ty * 8)
  end
  for c, st in ipairs(STATS) do
    local label = (self.cfg.labels or {})[c]
    if label then cells(label, st.x, st.y) end
    local vy = st.top and st.y + 1 or st.y - 1
    local value = c == 1 and (mon.maxHp or stats.hp) or stats[st.key]
    cells(string.format("%3d", tonumber(value) or 0), st.x, vy)
  end
  -- the dex number under the pic
  local dex = tonumber(def.dex) or 0
  for i, code in ipairs(self.cfg.dexGlyphs or {}) do Font.drawCode(code, i * 8, 104) end
  Font.draw(string.format("%03d", dex), 8 + #(self.cfg.dexGlyphs or {}) * 8, 104)
  love.graphics.setColor(1, 1, 1, 1)
  if self.pic then
    local w, h = self.pic:getDimensions()
    love.graphics.draw(self.pic, 0 + math.floor((56 - w) / 2), 48 + (56 - h))
  end
  self:drawMarks()
end

-- RenderEVChart / RenderIVChart's sprites (round 112, judge112.marks): the
-- max-stat sparkle where the chart value is $ff, the bottle cap on a
-- hyper-trained stat's IV; each at its struct's (x, y) plus its OAM row's
-- offset (OAM x - 8, y - 16 on screen), circling as AnimSeq_MaxStatSparkle
-- moves it (Sine / Cosine of hVBlankCounter)
function S.marksFor(cfg, mon, iv)
  local m = cfg and cfg.marks
  if not (m and mon) then return {} end
  local out = {}
  local hyper = tonumber((mon.statExp or {}).hyper) or 0
  for c, key in ipairs(EV_KEYS) do
    local kind
    if iv then
      local dv = (tonumber((mon.dvs or {})[key]) or 0) % 16
      if dv == 15 then kind = "sparkle"
      elseif math.floor(hyper / 2 ^ (8 - c)) % 2 == 1 then kind = "cap" end
    else
      local ev = math.floor(tonumber((mon.statExp or {})[key]) or 0) % 256
      if ev - ev % 4 + 3 == 255 then kind = "sparkle" end
    end
    local at = (iv and m.iv or m.ev)[c]
    if kind and at then out[#out + 1] = { kind = kind, x = at.x, y = at.y, stat = c } end
  end
  return out
end

function S:drawMarks()
  local j = self.game.data.field and self.game.data.field.polished and self.game.data.field.polished.judge112
  local m = j and j.marks
  if not (m and self.gfxData) then return end
  local mon = self.party[self.index]
  local list = S.marksFor(j, mon, self.iv)
  if #list == 0 then return end
  if not self.markImgs then
    self.markImgs = {}
    for _, kind in ipairs({ "sparkle", "cap" }) do
      local o = m[kind]
      local pal = (m.pals or {})[(o.pal or 0) + 1]
      local tile = (m.tileBase or 0) + (o.tile or 0)
      local img = love.image.newImageData(8, 8)
      for y = 0, 7 do
        for x = 0, 7 do
          local r = self.gfxData:getPixel(tile % 10 * 8 + x, math.floor(tile / 10) * 8 + y)
          local idx = r > 5 / 6 and 0 or r > 1 / 2 and 1 or r > 1 / 6 and 2 or 3
          local col = pal and pal[idx + 1] or { 0, 0, 0 }
          -- colour 0 is transparent on a sprite
          img:setPixel(x, y, col[1] / 255, col[2] / 255, col[3] / 255, idx == 0 and 0 or 1)
        end
      end
      local im = love.graphics.newImage(img)
      im:setFilter("nearest", "nearest")
      self.markImgs[kind] = im
    end
  end
  local o = m.orbit
  local t = self.t or 0
  local function wave(angle, amp)
    local period = o and o.period or 64
    return math.floor(amp * math.sin(2 * math.pi * (angle % period) / period) + 0.5)
  end
  local ox = o and wave(t + (o.quarter or 16), o.x or 0) or 0
  local oy = o and wave(t, o.y or 0) or 0
  love.graphics.setColor(1, 1, 1, 1)
  for _, e in ipairs(list) do
    local spr = m[e.kind]
    local im = self.markImgs[e.kind]
    if im then love.graphics.draw(im, e.x + ox + spr.dx - 8, e.y + oy + spr.dy - 16) end
  end
end

return S
