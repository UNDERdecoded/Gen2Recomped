-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, BUILD round 13 (COLOSSEUM_PLUS.md 43.48, tag "-- build13"): the run-time side of the GAME PROPS and the new
-- pieces (tables: outpost/OutpostData13).
--   * available(f, bd): a GAME PROP is offered only when its catalog ref exists and its source room is in the player's
--     imported cache (the field's import index); otherwise it is HIDDEN everywhere (CRAFT / UNLOCK / BUILD rows, cards).
--   * measure(f, bd): the first time a prop's model loads, its real bounds (the cut, after the catalog's yaw / scale and the
--     row's scale) replace the row's first-guess w / d / h (footprint, snapping, collision boxes all read them).
--   * install(Menu): the menus' chips for the new rows (HOUSES), the hidden props filtered out of every tab's rows, and the
--     UNLOCK tab drawn by outpost/OutpostUnlock13 (the level rows) instead of the card grid.
local M = {}
M.avail = {}     -- [catalog ref] = true | false
M.measured = {}  -- [build id] = true
M.stats = { hidden = 0, measured = 0, misses = 0 }

local function D() return require("src.colosseum.plus.outpost.OutpostData") end

function M.available(f, bd)
  if not bd or not bd.game then return true end
  local v = M.avail[bd.piece]
  if v ~= nil then return v end
  local okC, Catalog = pcall(require, "src.colosseum.plus.assets.Catalog")
  local def, theme
  if okC then def, theme = Catalog.get(bd.piece) end
  if not def then M.avail[bd.piece] = false; M.stats.hidden = M.stats.hidden + 1; return false end
  local idx = f and f.index
  if not idx then return true end -- (no import index: the pure tests; not remembered)
  local room = def.room or (theme and theme.room)
  local rec = require("src.colosseum.plus.assets.Pieces").roomRec(idx, room)
  v = (rec ~= nil and rec.file ~= nil)
  M.avail[bd.piece] = v
  if not v then M.stats.hidden = M.stats.hidden + 1 end
  return v
end

-- a recipe / kit row of a hidden prop?
function M.hiddenId(f, id)
  local bd = id and D().BUILD[id]
  return bd ~= nil and bd.game == true and not M.available(f, bd)
end
function M.hiddenRecipe(f, r)
  local out = r and r.out and r.out[1]
  if type(out) ~= "string" or out:sub(1, 2) ~= "b:" then return false end
  return M.hiddenId(f, out:sub(3))
end

-- the cut's real bounds -> the row's w / d / h (and a post / trunk collider's height)
function M.applyBounds(bd, bmin, bmax)
  if not (bd and bmin and bmax) then return false end
  local w, h, d = bmax[1] - bmin[1], bmax[2] - bmin[2], bmax[3] - bmin[3]
  if not (w > 0.5 and d > 0.5 and h > 0.2) then return false end
  bd.w, bd.d, bd.h = math.max(3, w), math.max(3, d), math.max(1, h)
  if bd.boxes and bd.gameBoxes then local b = bd.boxes[1]; b[5] = bd.h end
  M.measured[bd.id] = true
  M.stats.measured = M.stats.measured + 1
  return true
end

function M.measure(f, bd)
  if not (bd and bd.game) or M.measured[bd.id] then return end
  if not M.available(f, bd) then return end
  M.measured[bd.id] = true -- (once, even when the cut fails)
  local okS, s = pcall(function() return require("src.colosseum.plus.PlusBoot").active end)
  local content = okS and s and s.watcher and s.watcher.content
  local ok, m = pcall(require("src.colosseum.plus.assets.Pieces").fieldModel, f, bd.piece, bd.scale or 1, content)
  if not (ok and m and m.rec) then M.stats.misses = M.stats.misses + 1; M.avail[bd.piece] = false; return end
  M.measured[bd.id] = nil
  M.applyBounds(bd, m.rec.bmin, m.rec.bmax)
end

-- ---- the menus -------------------------------------------------------------------------------------------------------------
local function addChip(list, id, after)
  for _, c in ipairs(list or {}) do if c.id == id then return end end
  local at = #list + 1
  for i, c in ipairs(list) do if c.id == after then at = i + 1 end end
  table.insert(list, at, { id = id, label = id })
end

function M.install(Menu)
  if Menu._b13 then return end
  Menu._b13 = true
  local DD = D()
  for _, bd in ipairs(DD.BUILDS) do if bd.b13 and bd.cat then Menu.CAT_OF[bd.id] = bd.cat end end
  addChip(Menu.CHIPS.CRAFT, "BASE GEAR", "MACHINES")
  addChip(Menu.CHIPS.BUILD, "BASE GEAR", "MACHINES") -- outunlock1
  addChip(Menu.CHIPS.CRAFT, "HOUSES", "ALL")
  addChip(Menu.CHIPS.BUILD, "HOUSES", "ALL")
  -- every tab's rows without the hidden game props
  local rows0 = Menu.rows
  Menu.rows = function(f, ...)
    local rows = rows0(f, ...)
    local out = {}
    for _, r in ipairs(rows or {}) do
      local hide = (r.recipe and M.hiddenRecipe(f, r.recipe)) or (r.kit and M.hiddenId(f, r.kit))
      if not hide then out[#out + 1] = r end
    end
    return out
  end
  -- the kit / recipe cards say what a house kit or a game prop is
  local items0 = Menu.cardItems
  Menu.cardItems = function(f, tab, chip, ...)
    local out = items0(f, tab, chip, ...)
    for _, it in ipairs(out or {}) do
      local bd
      for _, b in ipairs(DD.BUILDS) do if b.b13 and b.name == it.title then bd = b; break end end
      if bd and it.detail then
        if bd.does then table.insert(it.detail, 1, bd.does) end -- outunlock1: what the gear does
        if bd.game then it.detail[#it.detail + 1] = "A PIECE OF THE GAME'S OWN TOWNS." end
        if bd.house then it.detail[#it.detail + 1] = "HOUSE KIT: placed whole, with a front door." end
      end
    end
    return out
  end
  -- the UNLOCK tab: level rows (outpost/OutpostUnlock13) in place of the card grid
  local Cards = require("src.colosseum.plus.outpost.OutpostCards")
  if not Cards._b13 then
    Cards._b13 = true
    local U = function() return require("src.colosseum.plus.outpost.OutpostUnlock13") end
    for _, fn in ipairs({ "draw", "key", "pad", "stick", "press", "moved", "released", "wheel" }) do
      local orig = Cards[fn]
      Cards[fn] = function(g, ...)
        if g and g.id == "UNLOCK" and M.UNLOCK13 ~= false then
          local ok, r = pcall(U()[fn], g, ...)
          if ok then return r end
          M.lastError = tostring(r)
        end
        return orig(g, ...)
      end
    end
  end
end
M.UNLOCK13 = true -- (false = the round-3 card grid for UNLOCK)

return M
