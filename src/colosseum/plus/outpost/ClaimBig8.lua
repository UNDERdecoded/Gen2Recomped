-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, BUILD round 8 (COLOSSEUM_PLUS.md 43.42; tag "-- build8"): the BIG CLAIM (user 2026-12-23: "allow for
-- larger base building area, maybe an upgrade available that costs more to build a bigger claim").
--
-- A planted claim can be widened once from 192 x 192 u to 320 x 320 u (OutpostData8.BIG: base.plot = 160, its half size)
-- for a stack of materials. The wider square must pass the same claim rule as a new claim (outpost/ClaimRule8: clear of
-- the road, stops, camps, keep circles, nodes; near-flat), so a base squeezed beside a settlement can't grow into it. The
-- base keeps its centre; pieces and dug cells stay where they are (OutpostEdit.cellRange widens the dig grid only); the
-- claim's grass clearing follows base.plot (OutpostClear.boxes) and so do the plot tests (D.plotOf / base.plot).
-- OutpostMenu's BUILD tab shows the row ("-- build8" line).

local M = {}
M.stats = { upgrades = 0, refused = 0 }

local function D() return require("src.colosseum.plus.outpost.OutpostData") end
local function S() return require("src.colosseum.plus.outpost.OutpostState") end
local function OP() return require("src.colosseum.plus.outpost.Outpost") end

function M.isBig(base) return type(base) == "table" and tonumber(base.plot) ~= nil and tonumber(base.plot) > D().RULES.plot end

-- "STONE 12/40  PLANK 3/30 ..." (have / need)
function M.needText(o, need)
  local keys = {}
  for k in pairs(need or {}) do keys[#keys + 1] = k end
  table.sort(keys)
  local parts = {}
  for _, k in ipairs(keys) do
    local m = D().MAT[k]
    parts[#parts + 1] = ("%s %d/%d"):format(m and m.name or k:upper(), S().count(o, k), need[k])
  end
  return table.concat(parts, "  ")
end

-- may this base grow? (pure but for the land test `landOk(P)` -> ok, why) -> ok, why
function M.can(o, base, landOk)
  local B = D().BIG_CLAIM
  if not base then return false, "NO CLAIM ON THIS ROAD" end
  if M.isBig(base) then return false, "ALREADY A BIG CLAIM" end
  if not S().has(o, B.need) then return false, "NOT ENOUGH MATERIALS" end
  if landOk then
    local ok, why = landOk(B.plot)
    if not ok then return false, "CAN'T GROW HERE: " .. tostring(why) end
  end
  return true
end

-- widen it (pays) -> ok, why
function M.upgrade(o, base, landOk)
  local ok, why = M.can(o, base, landOk)
  if not ok then M.stats.refused = M.stats.refused + 1; return false, why end
  S().take(o, D().BIG_CLAIM.need)
  base.plot = D().BIG_CLAIM.plot
  M.stats.upgrades = M.stats.upgrades + 1
  return true
end

-- the field's land test for a base on the current road
function M.landTest(base)
  return function(P)
    local op = OP()
    local st = op.st
    if not st then return false, "NOT ON THE ROAD" end
    return require("src.colosseum.plus.outpost.ClaimRule8").claimOk(op, st, base.x, base.z, P)
  end
end

-- OutpostMenu's BUILD-tab row (f = field, o = outpost state, b = this road's base; close = the menu's close)
function M.menuRow(f, o, b, close)
  local B = D().BIG_CLAIM
  if not b then return nil end
  if M.isBig(b) then
    return { bigClaim = true, text = B.name, right = ("%d x %d u plot"):format(b.plot * 2, b.plot * 2), on = false, desc = "This claim is already the big one." }
  end
  local okMat = S().has(o, B.need)
  return { bigClaim = true, need = B.need, text = "UPGRADE TO " .. B.name, right = M.needText(o, B.need), on = okMat,
    desc = ("Widens this claim from %d x %d u to %d x %d u (same centre). The wider plot must keep clear of the road, stops and camps."):format(
      D().RULES.plot * 2, D().RULES.plot * 2, B.plot * 2, B.plot * 2),
    act = function()
      local ok, why = M.upgrade(o, b, M.landTest(b))
      local s = OP().session()
      if ok then
        pcall(function() OP().store().dirty = true end)
        pcall(function() require("src.colosseum.plus.outpost.OutpostWalk").dirty() end)
        pcall(function() require("src.colosseum.ColosseumAudio").play(0x3CA, f and f.cache) end)
        if s then s:toast(("CLAIM WIDENED: %d x %d u"):format(B.plot * 2, B.plot * 2), 3) end
        if close then close() end
      else
        pcall(function() require("src.colosseum.ColosseumAudio").play(0x47, f and f.cache) end)
        if s then s:toast(why, 3) end
      end
    end }
end

return M
