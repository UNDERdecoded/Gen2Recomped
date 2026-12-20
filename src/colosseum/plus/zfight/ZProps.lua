-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ ZFIGHT round 1: DUPLICATE PROPS (pure, no love.*). Two placements of the same library piece at the same
-- spot, turn and scale draw the same triangles twice: every face of the pair ties in the depth test (the flicker of a
-- whole object). A room's `props` (and an overlay's), after PolishEdge / PolishPatch have added their dressing.
--   M.duplicates(list) -> { { a, b } } (a = the earlier placement)
--   M.scan(content)    -> { { where, a, b } } over every + room and overlay
-- The fix at draw time (plus/zfight/ZProps.dedupe, from assets/PiecesField's placement): a later duplicate is skipped.

local M = {}
M.POS = 0.5    -- u
M.Y = 0.25     -- u
M.DEG = 2      -- degrees
M.stats = { skipped = 0 }

local abs = math.abs
local function deg(a) return ((a or 0) % 360 + 360) % 360 end

function M.same(a, b)
  if type(a) ~= "table" or type(b) ~= "table" then return false end
  if a.piece == nil or a.piece ~= b.piece then return false end
  if abs((a.x or 0) - (b.x or 0)) > M.POS or abs((a.z or 0) - (b.z or 0)) > M.POS then return false end
  if abs((a.y or 0) - (b.y or 0)) > M.Y then return false end
  local d = abs(deg(a.f) - deg(b.f)); if d > 180 then d = 360 - d end
  if d > M.DEG then return false end
  if abs((a.scale or 1) - (b.scale or 1)) > 0.01 then return false end
  return true
end

function M.duplicates(list)
  local out, cells = {}, {}
  for _, p in ipairs(list or {}) do
    if type(p) == "table" and type(p.x) == "number" and type(p.z) == "number" then
      local key = math.floor(p.x / 4) .. ":" .. math.floor(p.z / 4)
      local hit
      for dx = -1, 1 do for dz = -1, 1 do
        for _, q in ipairs(cells[(math.floor(p.x / 4) + dx) .. ":" .. (math.floor(p.z / 4) + dz)] or {}) do
          if not hit and M.same(q, p) then hit = q end
        end
      end end
      if hit then out[#out + 1] = { hit, p } end
      cells[key] = cells[key] or {}
      table.insert(cells[key], p)
    end
  end
  return out
end

function M.scan(c)
  local out = {}
  local function walk(rec, where)
    for _, d in ipairs(M.duplicates(rec.props)) do out[#out + 1] = { where = where, a = d[1], b = d[2] } end
  end
  local ids = {}
  for id in pairs(c.rooms or {}) do ids[#ids + 1] = id end
  table.sort(ids)
  for _, id in ipairs(ids) do walk(c.rooms[id], id) end
  local ov = {}
  for id in pairs(c.overlays or {}) do ov[#ov + 1] = id end
  table.sort(ov)
  for _, id in ipairs(ov) do walk(c.overlays[id], "overlay " .. id) end
  return out
end

-- the props of a room minus later duplicates (a copy; the data is left alone)
function M.dedupe(list)
  local d = M.duplicates(list)
  if #d == 0 then return list end
  local drop = {}
  for _, pr in ipairs(d) do drop[pr[2]] = true end
  local out = {}
  for _, p in ipairs(list) do if not drop[p] then out[#out + 1] = p end end
  M.stats.skipped = M.stats.skipped + #d
  return out
end

return M
