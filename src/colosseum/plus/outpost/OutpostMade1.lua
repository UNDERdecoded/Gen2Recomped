-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- cpopux1 (user 2026-12-28: "when making something it's not apparent that it was made, make a popup on screen when spending
-- resources to make something that tells the users it was made"): the MADE / BUILT toasts.
--   * M.push(kind, name, spent, opts): kind = "made" (a craft) | "built" (a piece from the editor / a kit placed) |
--     "repaired"; name = what; spent = { [mat id] = n } taken from the bag; opts.ref / opts.scale = a model for the icon
--     (the menu's turntable), opts.n = how many came out.
--   * the same thing made again while its toast is still up STACKS on it (x2, x3 ..., the spent summed, its timer restarts);
--     up to M.MAX toasts show at once (newest at the top), the rest wait in the queue.
--   * drawn over the menus / the editor (Outpost.draw's "-- cpopux1" lines), never takes input.
-- Pure bookkeeping (push / tick / visible) is testable without love.*; draw needs love.graphics.

local M = {}
M.ON = true
M.LIFE = 2.6   -- s a toast stays (after its last stack)
M.MAX = 3      -- toasts shown at once
M.list = {}    -- the live + waiting toasts, oldest first
M.stats = { pushed = 0, stacked = 0, drawn = 0 }

local VERB = { made = "MADE!", built = "BUILT!", repaired = "REPAIRED!", found = "FOUND!" } -- outunlock1: found (OutpostDig1)
M.VERB = VERB

local function sound(id) pcall(function() local O = package.loaded["src.colosseum.plus.outpost.Outpost"]; local s = O and O.session and O.session(); local f = s and s.field and s.field:field(); require("src.colosseum.ColosseumAudio").play(id, f and f.cache) end) end

function M.push(kind, name, spent, opts)
  if not M.ON then return nil end
  opts = opts or {}
  kind = VERB[kind] and kind or "made"
  name = tostring(name or "?"):upper()
  M.stats.pushed = M.stats.pushed + 1
  -- stack on a live toast of the same thing
  for i = #M.list, 1, -1 do
    local t = M.list[i]
    if t.kind == kind and t.name == name and t.t < M.LIFE - 0.05 then
      t.count = t.count + (opts.n or 1)
      for id, n in pairs(spent or {}) do if n > 0 then t.spent[id] = (t.spent[id] or 0) + n end end
      t.t, t.pop = 0, 0
      M.stats.stacked = M.stats.stacked + 1
      return t
    end
  end
  local t = { kind = kind, name = name, count = opts.n or 1, spent = {}, ref = opts.ref, scale = opts.scale, mat = opts.mat, goods = opts.goods, t = 0, pop = 0, id = M.stats.pushed } -- ocraft1: + goods (a bag item's icon)
  for id, n in pairs(spent or {}) do if n > 0 then t.spent[id] = n end end
  M.list[#M.list + 1] = t
  if opts.sound ~= false then sound(0x3CA) end
  return t
end

-- the toasts on screen now (the first M.MAX of the queue)
function M.visible()
  local out = {}
  for i = 1, math.min(#M.list, M.MAX) do out[i] = M.list[i] end
  return out
end

function M.tick(dt)
  local n = math.min(#M.list, M.MAX)
  for i = 1, n do local t = M.list[i]; t.t = t.t + dt; t.pop = t.pop + dt end
  local i = 1
  while i <= #M.list do
    if i <= M.MAX and M.list[i].t >= M.LIFE then table.remove(M.list, i) else i = i + 1 end
  end
end

-- the spent line: "-2 WOOD  -1 STONE"
function M.spentText(t)
  local keys = {}
  for k in pairs(t.spent or {}) do keys[#keys + 1] = k end
  table.sort(keys)
  local parts = {}
  local O = package.loaded["src.colosseum.plus.outpost.Outpost"]
  for _, k in ipairs(keys) do
    local nm = k
    if k:sub(1, 2) == "b:" then local D = require("src.colosseum.plus.outpost.OutpostData"); nm = ((D.BUILD[k:sub(3)] or {}).name or k:sub(3)) .. " KIT"
    elseif O and O.matName then local ok, s = pcall(O.matName, k); if ok and s then nm = s end end
    parts[#parts + 1] = ("-%d %s"):format(t.spent[k], tostring(nm):upper())
  end
  return table.concat(parts, "   ")
end

function M.draw(f, L, sc)
  if not M.ON or #M.list == 0 then return end
  local G = love.graphics
  local Sk = require("src.colosseum.plus.outpost.OutpostSkin")
  local Cards = package.loaded["src.colosseum.plus.outpost.OutpostCards"]
  local view = L and L.view or { x = 0, y = 0, w = G.getWidth(), h = G.getHeight() }
  local w = math.min(view.w - 20, math.floor(420 * sc))
  local h = math.floor(70 * sc)
  local x = view.x + view.w - w - 14 * sc
  local y = view.y + 58 * sc
  G.push("all")
  for _, t in ipairs(M.visible()) do
    local a = math.min(1, t.pop / 0.12, (M.LIFE - t.t) / 0.35)
    local slide = math.max(0, 1 - t.pop / 0.18) * 40 * sc
    local pop = 1 + 0.08 * math.max(0, 1 - t.pop / 0.2)
    local xx = x + slide
    G.setColor(1, 1, 1, a)
    pcall(Sk.window, f, xx - (pop - 1) * w / 2, y, w * pop, h)
    -- the icon: the thing's model turning (the menu's turntable), else a material swatch
    local isz = h - 14 * sc
    local okI = false
    if t.ref and a > 0.6 then
      local Mn = package.loaded["src.colosseum.plus.outpost.OutpostMenu"]
      if Mn and Mn.turntable then okI = pcall(Mn.turntable, f, t.ref, t.scale or 1, xx + 8 * sc, y + 7 * sc, isz, isz) end
    end
    if not okI and t.goods and Cards and Cards.drawIcon then okI = pcall(Cards.drawIcon, f, "goods", xx + 8 * sc + isz / 2, y + 7 * sc + isz / 2, isz * 0.38, sc, t) end -- ocraft1: a bag item's own icon
    if not okI then
      local col = { 0.75, 0.6, 0.4, 1 }
      if Cards and Cards.MATCOL and t.mat and Cards.MATCOL[t.mat] then local r, g, b = Cards.MATCOL[t.mat]:match("#(%x%x)(%x%x)(%x%x)"); if r then col = { tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(b, 16) / 255, 1 } end end
      G.setColor(col[1], col[2], col[3], a); G.rectangle("fill", xx + 12 * sc, y + 11 * sc, isz - 8 * sc, isz - 8 * sc, 6 * sc, 6 * sc)
    end
    local tx = xx + isz + 18 * sc
    local tw = w - isz - 28 * sc
    pcall(Sk.text, f, VERB[t.kind] .. "  " .. t.name .. (t.count > 1 and ("  x" .. t.count) or ""), tx, y + 9 * sc, { scale = sc * 0.95, color = { 0.55, 1, 0.7, a }, w = tw, fit = true })
    local sp = M.spentText(t)
    if sp ~= "" then pcall(Sk.text, f, sp, tx, y + 38 * sc, { scale = sc * 0.72, color = { 1, 0.86, 0.6, a }, w = tw, fit = true }) end
    y = y + h + 6 * sc
    M.stats.drawn = M.stats.drawn + 1
  end
  G.pop()
end

return M
