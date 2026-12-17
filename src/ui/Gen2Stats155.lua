-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- THE GEN 2 STATS SCREEN FROM THE CARTRIDGE'S OWN RUN (round 155).
--
-- field.gen2RomTables.stats155 (src/import/Gen2Screens155.lua) is each page
-- as StatsScreen_InitUpperHalf + the page loader leave it -- tiles, CGB
-- attributes, palettes (the coloured lower half: pink / green / blue), the
-- page squares and arrows, the dividers, every fixed label -- with the
-- mon's own cells blanked.  This draws that chrome tile for tile and puts
-- the mon in the cells the routines print to (pret's hlcoord values, which
-- the pixel compare in the r155 kit checks per game):
--   header  No. at 10,0 (3 digits), level after <LV> 14,0, gender 18,0
--           and the shiny mark 19,0 (the cartridge's own glyph tiles),
--           nickname 8,2, species 10,4; the pic in the 7 x 7 well at 0,0
--   pink    HP bar (DrawBattleHPBar's own rows, HP palette from SetHPPal's
--           thirds), HP 1,10 "%3d/%3d", status 6,13 or the Pokerus line,
--           types 1,15 / 1,16, exp 19,10 and to-next 19,13 right-aligned,
--           next level 17,14, exp bar (PlaceExpBar's own rows)
--   green   item 8,8 ("---"), moves 8,10+2k, PP head 12,11+2k, PP 15,11+2k;
--           an empty slot "-" and "--" (ListMoves / ListMovePP)
--   blue    ID 2,10 (5 digits), OT 2,13, stats right-aligned at 19,9+2k
-- Nothing in this file holds cartridge data.
local M = {}

local function tableOf(T, k)
  if type(T) ~= "table" then return nil end
  local v = T[k]
  if v == nil then v = T[tostring(k)] end
  return v
end

local function rom(game)
  local d = game and game.data
  local f = d and d.field
  return f and f.gen2RomTables or nil
end

function M.tables(game)
  local R = rom(game)
  local T = R and R.stats155
  if type(T) ~= "table" or T.error or type(T.pages) ~= "table" or type(T.pool) ~= "table" then return nil end
  return T
end

function M.pageCount(game)
  local T = M.tables(game)
  if not T then return nil end
  local n = 0
  while tableOf(T.pages, n + 1) do n = n + 1 end
  return n
end

local function codesOf(h)
  local out = {}
  for i = 1, #(h or "") / 2 do out[i] = tonumber(h:sub(i * 2 - 1, i * 2), 16) or 0x7F end
  return out
end

local function pixelsOf(h)
  if type(h) ~= "string" or #h < 32 then return nil end
  local px = {}
  for y = 0, 7 do
    local lo = tonumber(h:sub(y * 4 + 1, y * 4 + 2), 16) or 0
    local hi = tonumber(h:sub(y * 4 + 3, y * 4 + 4), 16) or 0
    for x = 0, 7 do
      local b = 7 - x
      px[y * 8 + x + 1] = math.floor(lo / 2 ^ b) % 2 + (math.floor(hi / 2 ^ b) % 2) * 2
    end
  end
  return px
end

local images = setmetatable({}, { __mode = "k" })

-- the page with `extra` cell overrides and the HP colour (1-3)
local function bake(T, page, extra, hpColor)
  images[T] = images[T] or {}
  local key = page .. "|" .. hpColor .. "|" .. extra
  local cache = images[T]
  if cache[key] ~= nil then return cache[key] or nil end
  cache.n = (cache.n or 0) + 1
  if cache.n > 40 then images[T] = { n = 1 } cache = images[T] end
  if not (love.image and love.image.newImageData) then return nil end
  local S = tableOf(T.pages, page)
  local tm, at = codesOf(S.tm), codesOf(S.at)
  for cell, code in extra:gmatch("(%d+)=(%d+)") do tm[tonumber(cell) + 1] = tonumber(code) end
  local cols = {}
  for i = 1, 32 do
    local c = tableOf(S.pals, i)
    cols[i] = type(c) == "table" and { tableOf(c, 1) or 0, tableOf(c, 2) or 0, tableOf(c, 3) or 0 } or { 255, 255, 255 }
  end
  for _, o in ipairs(tableOf(tableOf(T, "hpPals"), hpColor) or {}) do
    local i = tableOf(o, 1)
    if i then cols[i] = { tableOf(o, 2) or 0, tableOf(o, 3) or 0, tableOf(o, 4) or 0 } end
  end
  local img = love.image.newImageData(160, 144)
  for i = 0, 359 do
    local t, a = tm[i + 1] or 0x7F, at[i + 1] or 0
    local k = (math.floor(a / 8) % 2 == 1 and 256 or 0) + t
    local idx = tableOf(S.tiles, k)
    if idx == nil then idx = tableOf(tableOf(T.pages, 1).tiles, k) end
    local px = pixelsOf(idx and tableOf(T.pool, idx))
    local pal = (a % 8) * 4
    local xf, yf = math.floor(a / 32) % 2 == 1, math.floor(a / 64) % 2 == 1
    local cx, cy = (i % 20) * 8, math.floor(i / 20) * 8
    for yy = 0, 7 do
      for xx = 0, 7 do
        local sx, sy = xf and 7 - xx or xx, yf and 7 - yy or yy
        local col = cols[pal + (px and px[sy * 8 + sx + 1] or 0) + 1]
        img:setPixel(cx + xx, cy + yy, col[1] / 255, col[2] / 255, col[3] / 255, 1)
      end
    end
  end
  local out = love.graphics.newImage(img)
  out:setFilter("nearest", "nearest")
  cache[key] = out
  return out
end

local function hpPixels(mon, n)
  local maxhp = (mon.stats and mon.stats.hp) or 1
  local hp = math.max(0, mon.hp or 0)
  if maxhp <= 0 then return 0 end
  local px = math.floor(hp * n * 8 / maxhp)
  if hp > 0 and px < 1 then px = 1 end
  return math.min(n * 8, px)
end

local function hpColor(game, mon)
  local P = require("src.render.PaletteFX")
  local name = P.barPalName(mon.hp or 0, (mon.stats and mon.stats.hp) or 1)
  return name == "GREENBAR" and 1 or name == "YELLOWBAR" and 2 or 3
end

local function cellXY(cell) return (cell % 20) * 8, math.floor(cell / 20) * 8 end

-- the SummaryMenu's draw for a Gen 2 page the import covers; false when it
-- does not (no table, Prism's notes page)
function M.draw(sm)
  local game = sm.game
  local T = M.tables(game)
  if not T or sm.isEgg then return false end
  local page = sm.page or 1
  local S = tableOf(T.pages, page)
  if not S then return false end
  local Font = require("src.render.Font")
  local mon, data = sm.mon, game.data
  local def = data.pokemon[mon.species] or {}
  def = require("src.pokemon.Gen2PolishedForms").def(data, mon, def)
  local extra = {}
  local function put(cell, code) if cell and code then extra[#extra + 1] = cell .. "=" .. code end end
  local G = T.glyphs or {}
  -- header glyphs
  local gender = require("src.pokemon.DayCare").gender(data, mon)
  if gender == "male" then put(G.genderCell, G.male) elseif gender == "female" then put(G.genderCell, G.female) end
  if require("src.pokemon.Pokemon").isShiny(mon) then put(G.shinyCell, G.shiny) end
  local level = mon.level or 1
  if level >= 100 then put(14, 0x7F) end
  local pk = tonumber(mon.pokerus) or 0
  if page == 1 then
    local HP = T.hp
    if type(HP) == "table" and HP.rows then
      local row = codesOf(tableOf(HP.rows, hpPixels(mon, tonumber(HP.tiles) or 6)))
      for k, c in ipairs(row) do put(HP.cell + k - 1, c) end
    end
    local EX = T.exp
    if type(EX) == "table" and EX.rows then
      local px = require("src.render.HudTiles").expBarPixels(data, mon)
      if level >= 100 then px = 0 end
      local row = codesOf(tableOf(EX.rows, math.max(0, math.min(64, px))))
      for k, c in ipairs(row) do put(EX.cell + k - 1, c) end
    end
    -- r156: a cured Pokerus leaves the cartridge's dot (glyphs.cured)
    if pk % 16 == 0 and pk >= 16 and type(G.cured) == "table" and tonumber(G.cured.cell) then
      put(tonumber(G.cured.cell), tonumber(G.cured.code))
    end
    if pk % 16 ~= 0 and type(G.pkrs) == "table" then
      local row = codesOf(G.pkrs.hex)
      for c = 1, 8 do put(G.pkrs.row * 20 + c, row[c + 1]) end
    end
  end
  local base = codesOf(S.tm)
  if page == 1 and level < 99 then put(14 * 20 + 17, base[15]) end -- the <LV> glyph of 14,0
  if page == 2 then
    -- the PP head of the first move's row, copied to the others in use
    for k = 1, 3 do
      if mon.moves and mon.moves[k + 1] and data.moves[mon.moves[k + 1].id] then
        put((11 + k * 2) * 20 + 12, base[11 * 20 + 13]) put((11 + k * 2) * 20 + 13, base[11 * 20 + 14])
      end
    end
  end
  -- (later entries win)
  local map, order = {}, {}
  for _, e in ipairs(extra) do
    local c, v = e:match("^(%d+)=(%d+)$")
    if map[c] == nil then order[#order + 1] = c end
    map[c] = v
  end
  table.sort(order, function(a, b) return tonumber(a) < tonumber(b) end)
  local ex = {}
  for _, c in ipairs(order) do ex[#ex + 1] = c .. "=" .. map[c] end
  local img = bake(T, page, table.concat(ex, ","), hpColor(game, mon))
  love.graphics.setColor(1, 1, 1, 1)
  if img then love.graphics.draw(img, 0, 0) end
  -- the chrome is in its own colours; the pic's well keeps the mon's zone
  local PF = require("src.render.PaletteFX")
  pcall(PF.markTrueColor, 56, 0, 104, 56)
  pcall(PF.markTrueColor, 0, 56, 160, 88)
  -- the pic: PadFrontpic's 7 x 7 well -- a 5 x 5 or 6 x 6 pic after one
  -- blank column, bottom-aligned
  if sm.picAnim and sm.picAnim.gap == nil and tonumber(T.animWait) then
    sm.picAnim.gap = tonumber(T.animWait) + 2
    -- (first draw: the screen has just opened) the script's lead frames
    if tonumber(T.animLead) then sm.picAnim:lead(tonumber(T.animLead)) end
  end
  if sm.sprite then
    local image = (sm.picAnim and sm.picAnim:image()) or sm.sprite
    local pw, ph = image:getDimensions()
    -- (a still taller than a pic is a frame strip: one square frame)
    if ph > pw and ph >= pw * 2 then ph = pw end
    local n = math.floor(pw / 8 + 0.5)
    local x, y = (n < 7 and 8 or 0), (56 - ph)
    -- which way it faces: the import's run for a healthy and a fainted /
    -- frozen / asleep mon (CheckFaintedFrzSlp picks the path)
    local down = (mon.hp or 0) <= 0 or mon.status == "FRZ" or mon.status == "SLP"
    local mirror = down and T.picMirrorFainted or (not down and T.picMirror)
    -- r156: the species StatsScreen_PlaceFrontpic lays out unflipped (UNOWN
    -- on Gold / Silver / Crystal: field.gen2RomTables.statsPic156)
    local SP = rom(game) and rom(game).statsPic156
    if mirror and SP and tableOf(SP.noMirror, tonumber(def.index) or -1) then mirror = false end
    love.graphics.setColor(1, 1, 1, 1)
    if mirror then love.graphics.draw(image, x + pw, y, 0, -1, 1) else love.graphics.draw(image, x, y) end
    if sm.spriteTrueColor then PF.markTrueColor(x, y, pw, ph) end
  end
  love.graphics.setColor(0, 0, 0, 1)
  local function at(c, r, s) Font.draw(tostring(s), c * 8, r * 8) end
  local function right(c, r, s) s = tostring(s) Font.draw(s, (c + 1) * 8 - Font.width(s), r * 8) end
  -- header
  -- (Prism prints its own regional number: the import's per-species run)
  local num = tonumber(def.dex) or 0
  local dn = tableOf(T.dexNo, tonumber(def.index) or -1)
  if dn then num = tonumber(dn) or num end
  at(10, 0, ("%03d"):format(num))
  at(level >= 100 and 14 or 15, 0, level)
  at(8, 2, mon.nickname or def.name or "?")
  at(10, 4, def.name or "?")
  if page == 1 then
    local hs = tonumber(T.hpSlash) or 204
    at(hs % 20 - 3, math.floor(hs / 20), ("%3d/%3d"):format(math.max(0, mon.hp or 0), (mon.stats and mon.stats.hp) or 0))
    if pk % 16 == 0 then
      local st = (mon.hp or 0) <= 0 and "FNT" or mon.status
      at(6, 13, st or "OK")
    end
    local TypeChart = require("src.battle.TypeChart")
    local t1 = def.types and def.types[1]
    local t2 = def.types and def.types[2]
    local function tname(t)
      local n = TypeChart.displayName(t)
      local own = tableOf(T.typeNames, t) or tableOf(T.typeNames, tostring(n):upper())
      return own or n
    end
    if t1 then at(1, 15, tname(t1)) end
    if t2 and t2 ~= t1 then at(1, 16, tname(t2)) end
    right(19, 10, mon.exp or 0)
    local Growth = require("src.pokemon.Growth")
    local nextExp = level < 100 and (Growth.expForLevel(def.growthRate, level + 1, data.growth_rates) - (mon.exp or 0)) or 0
    right(19, 13, math.max(0, nextExp))
    local nl = math.min(100, level + 1)
    if nl >= 100 then at(17, 14, nl) else at(18, 14, nl) end
  elseif page == 2 then
    local item = mon.item and data.items[mon.item]
    -- the item's cell: the first of the mon's cells on the ITEM row (Gold
    -- and Silver print it two columns left of Crystal)
    local ic = 8
    for _, c in ipairs(tableOf(T.dyn, 2) or {}) do
      c = tonumber(c)
      if c and math.floor(c / 20) == 8 and c % 20 >= 4 then ic = math.min(ic, c % 20) end
    end
    at(ic, 8, item and item.name or "---")
    local Pokemon = require("src.pokemon.Pokemon")
    for k = 0, 3 do
      local mv = mon.moves and mon.moves[k + 1]
      local md = mv and data.moves[mv.id]
      if md then
        at(8, 10 + k * 2, md.name or mv.id)
        at(15, 11 + k * 2, ("%2d/%2d"):format(math.max(0, mv.pp or 0), Pokemon.maxPP(md, mv)))
      else
        at(8, 10 + k * 2, "-")
        at(12, 11 + k * 2, "--")
      end
    end
  elseif page == 4 then
    -- Prism's notes page: its lines (src/ui/Gen2PrismNotes133.lua)
    pcall(require("src.ui.Gen2PrismNotes133").draw, sm)
  elseif page == 3 then
    at(2, 10, ("%05d"):format(tonumber(mon.otId or (game.save.player and game.save.player.id)) or 0))
    at(2, 13, mon.ot or (game.save.player and game.save.player.name) or "")
    local s = mon.stats or {}
    local vals = { s.attack, s.defense, s.spatk or s.special, s.spdef or s.special, s.speed }
    for k, v in ipairs(vals) do right(19, 7 + k * 2, ("%3d"):format(v or 0)) end
  end
  love.graphics.setColor(1, 1, 1, 1)
  return true
end

return M
