-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- THE GEN 2 EVOLUTION SCREEN ON THE CARTRIDGE'S OWN TIMELINE (round 157).
--
-- field.gen2RomTables.evoAnim157 (src/import/Gen2Screens157.lua) is
-- EvolutionAnimation's run, frame by frame: which form the pic shows, in
-- which colours (the old form's, the new form's, or the flash's silhouette
-- palette), and the balls of light at the end.  This plays it: the pic at
-- the cartridge's cells, mirrored the way wBoxAlignment lays it out, over the
-- caller's "evolving" text box (EvolveAfterBattle prints it and clears only
-- the rows above before the animation), then the balls of light; the screen
-- is done when the cartridge's run ends.
-- Nothing in this file holds cartridge data.
local Ppu = require("src.render.Gen2Ppu156")
local tableOf = Ppu.tableOf

local M = {}

function M.tables(game)
  if not require("src.core.GameVersion").isGen2() then return nil end
  local d = game and game.data
  local R = d and d.field and d.field.gen2RomTables
  local T = R and R.evoAnim157
  if type(T) ~= "table" or T.error or type(T.segs) ~= "table" then return nil end
  return T
end

local function list(t)
  local o = {}
  for i = 1, 4096 do local v = tableOf(t, i) if v == nil then break end o[#o + 1] = v end
  return o
end

-- the segment on screen at frame t (1-based, the run's first coloured frame)
function M.segment(T, t)
  local segs = list(T.segs)
  local n = 0
  for _, s in ipairs(segs) do
    n = n + (tonumber(s.dur) or 1)
    if t <= n then return s end
  end
  return segs[#segs]
end

function M.length(T) return tonumber(T.frames) or 436 end

-- the sprite recoloured into a 4-colour palette (hex "rrggbb" x 4): the
-- sprite's own colours ranked light to dark
local recolor = setmetatable({}, { __mode = "k" })
local function silhouette(state, path, palHex)
  recolor[state] = recolor[state] or {}
  local key = tostring(path) .. palHex
  if recolor[state][key] ~= nil then return recolor[state][key] or nil end
  local ok, data = pcall(love.image.newImageData, path)
  if not ok or not data then recolor[state][key] = false return nil end
  local cols, seen = {}, {}
  data:mapPixel(function(_, _, r, g, b, a)
    if a > 0.5 then
      local k = string.format("%d,%d,%d", math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
      if not seen[k] then seen[k] = true cols[#cols + 1] = { k, 0.3 * r + 0.59 * g + 0.11 * b } end
    end
    return r, g, b, a
  end)
  table.sort(cols, function(a, b) return a[2] > b[2] end)
  local rank = {}
  for i, c in ipairs(cols) do rank[c[1]] = math.min(4, math.floor((i - 1) * 4 / math.max(1, #cols)) + 1) end
  if #cols <= 4 then for i, c in ipairs(cols) do rank[c[1]] = i + (4 - #cols) end end
  local pal = {}
  for i = 0, 3 do
    local h = palHex:sub(i * 6 + 1, i * 6 + 6)
    pal[i + 1] = { (tonumber(h:sub(1, 2), 16) or 0) / 255, (tonumber(h:sub(3, 4), 16) or 0) / 255, (tonumber(h:sub(5, 6), 16) or 0) / 255 }
  end
  data:mapPixel(function(_, _, r, g, b, a)
    if a <= 0.5 then return r, g, b, a end
    local k = string.format("%d,%d,%d", math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
    local c = pal[rank[k] or 4]
    return c[1], c[2], c[3], a
  end)
  local img = love.graphics.newImage(data)
  img:setFilter("nearest", "nearest")
  recolor[state][key] = img
  return img
end

-- EvolutionState's draw on Gen 2; false = not drawn
function M.draw(state)
  local T = M.tables(state.game)
  if not T then return false end
  local t = math.max(1, state.t)
  local seg = M.segment(T, t)
  local pal = tostring(seg.pal or "old")
  local newForm = seg.pic == "new"
  if state.done then newForm = not state.canceled pal = state.canceled and "old" or "new" end
  -- the background: colour 0 of the palette on screen
  local bg = { 1, 1, 1 }
  if #pal == 24 then
    bg = { tonumber(pal:sub(1, 2), 16) / 255, tonumber(pal:sub(3, 4), 16) / 255, tonumber(pal:sub(5, 6), 16) / 255 }
  end
  love.graphics.setColor(bg[1], bg[2], bg[3], 1)
  love.graphics.rectangle("fill", 0, 0, 160, 144)

  local sprite, path, trueColor
  if newForm then sprite, path, trueColor = state.newSprite, state.newPath, state.newSpriteTrueColor
  else sprite, path, trueColor = state.oldSprite, state.oldPath, state.oldSpriteTrueColor end
  -- the form's own colours (the app's palette for the species) or the
  -- flash's palette, laid over the pic's four shades
  local hexPal = #pal == 24 and pal or nil
  if not hexPal then
    local PFX = require("src.render.PaletteFX")
    local species = newForm and state.newSpecies or state.mon.species
    local okS, shiny = pcall(function() return require("src.pokemon.Pokemon").isShiny(state.mon) end)
    local okP, mp = pcall(PFX.monPal, state.game.data, species, false, okS and shiny or false, state.mon)
    if okP and type(mp) == "table" then
      local o = {}
      for i = 1, 4 do
        local c = mp[i] or {}
        local r, g, b = tonumber(c[1] or c.r) or 0, tonumber(c[2] or c.g) or 0, tonumber(c[3] or c.b) or 0
        if r <= 1 and g <= 1 and b <= 1 then r, g, b = r * 255, g * 255, b * 255 end
        o[i] = string.format("%02x%02x%02x", math.floor(r + 0.5), math.floor(g + 0.5), math.floor(b + 0.5))
      end
      hexPal = table.concat(o)
    end
  end
  if hexPal and path and not trueColor then sprite = silhouette(state, path, hexPal) or sprite end
  if #pal == 24 and path and trueColor then sprite = silhouette(state, path, pal) or sprite end
  local cell = tonumber(T.picCell) or 47
  local x0, y0 = (cell % 20) * 8, math.floor(cell / 20) * 8
  -- a pic changing over (UpdateBGMap copies the map a third at a time):
  -- seg.rows says per pic row which form the screen shows ("o" / "n")
  local rowsMix = (not state.done) and type(seg.rows) == "string" and seg.rows:find("o") and seg.rows:find("n") and seg.rows or nil
  if sprite and rowsMix then
    local other, otherPath = newForm and state.oldSprite or state.newSprite, newForm and state.oldPath or state.newPath
    if hexPal and otherPath then other = silhouette(state, otherPath, hexPal) or other end
    local w, h = sprite:getDimensions()
    -- (a pic smaller than 7 x 7 is padded to it: at the top, and one column
    -- on its left -- 5 x 5 one on each side; mirrored, left and right swap)
    local left = math.min(8, 56 - w)
    local ox, oy = T.mirror and (x0 + 56 - left - w) or (x0 + left), y0 + (56 - h)
    love.graphics.setColor(1, 1, 1, 1)
    for r = 0, 6 do
      local ch = rowsMix:sub(r + 1, r + 1)
      local img = ch == "b" and sprite or ch == "n" and (newForm and sprite or other) or (newForm and other or sprite)
      local sy = img and (r * 8 - (56 - select(2, img:getDimensions())))
      if img and sy >= 0 then
        local iw, ih = img:getDimensions()
        local q = love.graphics.newQuad(0, sy, iw, 8, iw, ih)
        local il = math.min(8, 56 - iw)
        local ix = T.mirror and (x0 + 56 - il - iw) or (x0 + il)
        if T.mirror then love.graphics.draw(img, q, ix + iw, y0 + r * 8, 0, -1, 1) else love.graphics.draw(img, q, ix, y0 + r * 8) end
      end
    end
    sprite = nil
  end
  if sprite then
    local w, h = sprite:getDimensions()
    -- (a pic smaller than 7 x 7 is padded to it: at the top, and one column
    -- on its left -- 5 x 5 one on each side; mirrored, left and right swap)
    local left = math.min(8, 56 - w)
    local ox, oy = T.mirror and (x0 + 56 - left - w) or (x0 + left), y0 + (56 - h)
    love.graphics.setColor(1, 1, 1, 1)
    if T.mirror then love.graphics.draw(sprite, ox + w, oy, 0, -1, 1) else love.graphics.draw(sprite, ox, oy) end
  end
  -- the balls of light (OAM, the run's own sprites)
  local at = tonumber(T.ballsAt)
  if at and t > at and not state.canceled then
    local h = tableOf(T.balls, t - at)
    if type(h) == "string" and #h > 0 then
      local cols = Ppu.palList(T.obp)
      local data = love.image.newImageData(160, 144)
      for n = 0, #h / 8 - 1 do
        local y = tonumber(h:sub(n * 8 + 1, n * 8 + 2), 16)
        local x = tonumber(h:sub(n * 8 + 3, n * 8 + 4), 16)
        local id = tonumber(h:sub(n * 8 + 5, n * 8 + 6), 16)
        local a = tonumber(h:sub(n * 8 + 7, n * 8 + 8), 16)
        local idx = tableOf(T.tiles, 512 + (math.floor(a / 8) % 2 == 1 and 256 or 0) + id)
        local px = Ppu.pixelsOf(idx and tableOf(T.pool, idx))
        if px then
          for yy = 0, 7 do
            for xx = 0, 7 do
              local tx = math.floor(a / 32) % 2 == 1 and 7 - xx or xx
              local ty = math.floor(a / 64) % 2 == 1 and 7 - yy or yy
              local c = px[ty * 8 + tx + 1]
              local X, Y = x - 8 + xx, y - 16 + yy
              if c ~= 0 and X >= 0 and X < 160 and Y >= 0 and Y < 144 then
                local col = cols[(a % 8) * 4 + c + 1]
                data:setPixel(X, Y, col[1], col[2], col[3], 1)
              end
            end
          end
        end
      end
      local img = love.graphics.newImage(data)
      img:setFilter("nearest", "nearest")
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.draw(img, 0, 0)
      img:release()
    end
  end
  -- the caller's text box, still on screen below the pic
  if not state.done then
    local Font = require("src.render.Font")
    local Strings = require("src.core.Strings")
    love.graphics.setColor(1, 1, 1, 1)
    if Font.drawStandardBox then Font.drawStandardBox(0, 12, 20, 6) end
    love.graphics.setColor(0, 0, 0, 1)
    Font.draw(Strings("What? %s is", state.oldName), 8, 112)
    Font.draw(Strings("evolving!"), 8, 128)
  end
  -- (every colour here is the cartridge's: no shade remap over the screen)
  pcall(function() require("src.render.PaletteFX").markTrueColor(0, 0, 160, 144) end)
  love.graphics.setColor(1, 1, 1, 1)
  return true
end

return M
