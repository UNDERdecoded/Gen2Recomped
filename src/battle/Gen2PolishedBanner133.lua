-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL'S ABILITY BANNER (round 133).
--
-- Polished never prints "X's STATIC!".  ShowAbilityActivation runs
-- PerformAbilityGFX: an 11 x 2 tile overlay (the player's at (0,8), the
-- foe's at (9,3) -- PerformAbilityGFX.WriteTilemap) slides out over eleven
-- frames (OverlaySlideout, a slanted edge leading), in the battle text
-- palette (SetUserAbilityOverlayAttributes, palette 7: SetBattlePal_Text's
-- white / colour 1 / colour 2 / black), and AbilityVWF types two lines into
-- it one glyph a frame in the variable-width font -- the mon's name with
-- the "'s" glyph, then the ability's name -- the first starting at
-- AbilityVWF's left offset, the second ending at its right one.  EndAbility
-- (DismissAbilityOverlays) takes it away once the ability has spoken.
--
-- Everything drawn comes from field.gen2RomTables.polishedBanner133
-- (src/import/Gen2Parity133.lua): the cells, the size, the slide length, the
-- glyphs and their widths, the suffix glyph, the centring numbers, the
-- colours.  The port's own "X's\nABILITY!" line is what triggers it (the
-- line is swallowed and the banner queued in its place); the dismissal is
-- the port's -- when the battle's queue runs dry or the next banner starts.
-- Polished only; any other cartridge, or a cache without the table, keeps
-- the line.
local M = {}
local installed = false

local function isPolished()
  local ok, GV = pcall(require, "src.core.GameVersion")
  return ok and GV.get and GV.get() == "polishedcrystal" or false
end

local function tables(data)
  local f = type(data) == "table" and data.field
  local t = type(f) == "table" and type(f.gen2RomTables) == "table" and f.gen2RomTables.polishedBanner133 or nil
  return type(t) == "table" and t or nil
end
M.tables = tables

local function displayName(b)
  return b.isPlayer and b.name or ("Enemy " .. b.name)
end

-- the cartridge's character codes for a port string: the font's own
-- charmap spans (Font.split), as the text box draws it
local function codes(data, s)
  local Font = require("src.render.Font")
  local text = tostring(s or "")
  local out = {}
  for _, sp in ipairs(Font.split(text)) do
    out[#out + 1] = sp.code or 0x7F
  end
  return out
end

local function width(T, list)
  local w = 0
  for _, c in ipairs(list) do w = w + (T.widths[c - T.firstChar] or 0) end
  return w
end

-- the banner for `battler`, its lines measured the way AbilityVWF does
function M.make(data, battler)
  local T = tables(data)
  if not T then return nil end
  local H = require("src.battle.Gen2PolishedAbilityHooks")
  local t113 = H.tables(data)
  local id = H.abilityId(data, battler.mon)
  local abName = t113 and t113.names and id and t113.names[id]
  if not abName then return nil end
  local line1 = codes(data, battler.name)
  if T.suffix then line1[#line1 + 1] = T.suffix end
  local line2 = codes(data, abName)
  local w1, w2 = width(T, line1), width(T, line2)
  local b, c
  local a = w1 + w2 - (T.lenAdjust or 10)
  local maxW = T.maxWidth or 80
  if a >= maxW then b, c = 0, maxW
  else
    c = math.floor(a / 2) + (T.half or 40)
    b = maxW - c
  end
  local off = battler.isPlayer and (T.offsetPlayer or 1) or (T.offsetEnemy or 8)
  return { player = battler.isPlayer and true or false, cell = battler.isPlayer and T.player or T.enemy,
    line1 = line1, line2 = line2, x1 = b + off, x2 = c + off - w2, frame = 0 }
end

-- frames the banner takes before the next line may print
function M.duration(data, banner)
  local T = tables(data)
  if not (T and banner) then return 0 end
  return (T.slideFrames or 11) + #banner.line1 + #banner.line2
end

local function drawGlyphs(T, list, x0, y0, limit)
  local x = x0
  local n = 0
  local g = love.graphics
  for _, c in ipairs(list) do
    if limit and n >= limit then break end
    local i = c - T.firstChar
    local rows = T.glyphs[i]
    if rows then
      for r = 1, 8 do
        local bits = rows[r] or 0
        for px = 0, 7 do
          if bits >= 128 then g.rectangle("fill", x + px, y0 + r - 1, 1, 1) end
          bits = (bits * 2) % 256
        end
      end
    end
    x = x + (T.widths[i] or 0)
    n = n + 1
  end
  return n
end

function M.draw(battle)
  local banner = battle.banner133
  if not banner then return end
  local T = tables(battle.data)
  if not (T and banner.cell) then return end
  local g = love.graphics
  local w, h = (T.width or 11) * 8, (T.height or 2) * 8
  local x0, y0 = banner.cell.x * 8, banner.cell.y * 8
  local frames = T.slideFrames or 11
  local f = math.min(frames, banner.frame)
  -- OverlaySlideout: a column a frame, the leading one cut on a slant
  local shown = math.floor(w * f / frames)
  g.push("all")
  g.setScissor(x0, y0, w, h)
  g.setColor(0, 0, 0, 1)
  if banner.player then
    g.rectangle("fill", x0, y0, shown, h)
    if f < frames then
      for r = 0, h - 1 do g.rectangle("fill", x0 + shown, y0 + r, math.max(0, 8 - (r % 8)), 1) end
    end
  else
    g.rectangle("fill", x0 + w - shown, y0, shown, h)
    if f < frames then
      for r = 0, h - 1 do local k = 8 - (r % 8) g.rectangle("fill", x0 + w - shown - k, y0 + r, k, 1) end
    end
  end
  -- AbilityVWF, a glyph a frame once the box is out
  if banner.frame >= frames then
    local typed = banner.frame - frames
    local c = T.colors and T.colors[1] or { 255, 255, 255 }
    g.setColor(c[1] / 255, c[2] / 255, c[3] / 255, 1)
    local n = drawGlyphs(T, banner.line1, x0 + banner.x1, y0, typed)
    drawGlyphs(T, banner.line2, x0 + banner.x2, y0 + 8, math.max(0, typed - n))
  end
  g.pop()
end

-- the line's battler: "<name>'s\n<LABEL>!" where LABEL is that battler's
-- ability
local function owner(battle, text)
  if type(text) ~= "string" then return nil end
  local who, label = text:match("^(.-)'s\n([^\n]+)!$")
  if not who then return nil end
  local A = require("src.battle.Abilities")
  local cands = { battle.player, battle.enemy, battle.playerRight, battle.enemyRight }
  for _, b in ipairs(cands) do
    if type(b) == "table" and b.mon and displayName(b) == who then
      local slug = A.of(b)
      if slug and (label:upper():gsub("[^%w]+", "_") == slug or label:upper():gsub("[^%w]+", "") == slug:gsub("_", "")) then
        return b
      end
    end
  end
  return nil
end
M.owner = owner

function M.install(BattleState)
  if installed then return end
  installed = true
  local baseSay = BattleState.sayNext
  BattleState.sayNext = function(self, text)
    if isPolished() and tables(self.data) then
      local b = owner(self, text)
      local banner = b and M.make(self.data, b)
      if banner then
        self.nextInsert = (self.nextInsert or 0) + 1
        table.insert(self.queue, self.nextInsert, { fn = function() self.banner133 = banner end })
        self.nextInsert = self.nextInsert + 1
        table.insert(self.queue, self.nextInsert, { wait = M.duration(self.data, banner) })
        return
      end
    end
    return baseSay(self, text)
  end
  local baseUpdate = BattleState.update
  BattleState.update = function(self, dt)
    local r = baseUpdate(self, dt)
    local banner = self.banner133
    if banner then
      banner.frame = banner.frame + 1
      -- EndAbility: gone once the ability's lines are through
      -- (the queue empty and no line still on screen)
      if banner.frame > M.duration(self.data, banner) and #(self.queue or {}) == 0 and not self.current then
        self.banner133 = nil
      end
    end
    return r
  end
  local baseDraw = BattleState.drawClassic
  BattleState.drawClassic = function(self, ...)
    local r = baseDraw(self, ...)
    if self.banner133 then pcall(M.draw, self) end
    return r
  end
end

return M
