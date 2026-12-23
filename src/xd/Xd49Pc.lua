-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 49 (XD-MENUS, -- xd49m): THE PC BOX SCREEN'S DETAILS AGAINST DOLPHIN (kit xd/menus48 frames/g48pcm 421 / 1081 /
-- 1381, read in place; sheet kit xd/menus49 out/r49_pc_sbs.png).
--   * THE INFO PANEL from window 0x80's own text elements (start.dol, Xd27Pc.list): the nickname at element 986 (30, 269), the
--     gender at 1474 (154, 268), the SPECIES' name at 988 (30, 291), "Lv" (15317, orange) + the level at 987 (30, 313); the
--     type badges at 1472 / 1473 (33 / 115, 242, 72 x 18 - one type: centred between them, as Dolphin f1081's NORMAL); the
--     held item = the bag icon part 0x1DC at 975 (26, 365) + its name at 984 (50, 364), only when an item is held (the port
--     showed "None" in orange at 313 and the icon always). The four marks (0x1E5 .. 0x1E8) only while a member is shown
--     (Dolphin f421, an empty cell: none). The left column under the picture is black (the circuit backdrop showed through).
--   * "Continue BOX operations?" (15326): Dolphin f1381 - a small Yes / No window at the right (rim 483 .. 607 x 246 .. 327,
--     the start.dol texts 15327 / 15328 "Yes" / "No") and the line in a box at the bottom right (288 .. 613 x 340 .. 446); the
--     box screen is not dimmed. Its window lives in the pcbox REL (not read): RECONSTRUCTED, measured on f1381.

local M = {}
M.ON = true
M.EL = { nick = { 30, 269 }, gender = { 154, 268 }, species = { 30, 291 }, lv = { 30, 313 }, types = { { 33, 242 }, { 115, 242 }, w = 72, h = 18 },
  icon = { 26, 365, 20, 15, part = 0x1DC }, item = { 50, 364 } }
M.MARKS = { [0x1E5] = true, [0x1E6] = true, [0x1E7] = true, [0x1E8] = true }
M.CONT = { yn = { 483, 246, 124, 81 }, rows = { { 508, 258, 78, 27 }, { 508, 290, 78, 27 } }, csr = { 511, 262, 19 }, label = { 534, 258 },
  box = { 288, 340, 325, 106 }, text = { 326, 362 }, pitch = 33, rim = { 107 / 255, 107 / 255, 107 / 255, 1 }, body = { 24 / 255, 24 / 255, 24 / 255, 1 } }
M.stats = { info = 0, cont = 0 }

local function H() return require("src.xd.Xd20Menu") end

-- (pure) the parts Xd27Pc.main leaves out: the item icon always (drawn here when held), the marks without a member
function M.skip(hasMember)
  local t = { [M.EL.icon.part] = true }
  if not hasMember then for p in pairs(M.MARKS) do t[p] = true end end
  return t
end

-- (pure) the type badges' x for one / two types
function M.typeXs(n)
  local T = M.EL.types
  if n <= 1 then return { (T[1][1] + T[2][1] + T.w) / 2 - T.w / 2 } end
  return { T[1][1], T[2][1] }
end

-- the left column black under the picture box (0 .. 214 x 236 .. 264)
function M.blackColumn(ox, oy, s)
  love.graphics.setColor(0, 0, 0, 1)
  love.graphics.rectangle("fill", ox + 0, oy + 236 * s, 214 * s, 28 * s)
  love.graphics.setColor(1, 1, 1, 1)
end

-- the info panel for member m (screen space); true = drawn
function M.info(ui, f, m, ox, oy, s, sh)
  if not (M.ON and m) then return false end
  local E = M.EL
  local function say(t, x, y, sc, col) ui.g:text(0, tostring(t), ox + x * s, oy + y * s, { scale = (sc or 0.9) * s, color = col or { 1, 1, 1, 1 } }) end
  local okD, d = pcall(require("src.xd.XdBattle").data, f)
  local sp = okD and d and d.xd and d.xd.species and d.xd.species[m.species]
  if sp and sp.t then
    local ts = { sp.t[1] }
    if sp.t[2] ~= nil and sp.t[2] ~= sp.t[1] then ts[2] = sp.t[2] end
    for i, x in ipairs(M.typeXs(#ts)) do pcall(require("src.xd.Xd11Summary").typeTag, ui, ts[i], ox + x * s, oy + E.types[1][2] * s, E.types.w * s, E.types.h * s) end
  end
  say(m.name or "?", E.nick[1], E.nick[2])
  local gm = require("src.xd.Xd11Summary").gender(nil, m)
  if gm == "m" or gm == "f" then say(gm == "m" and "\226\153\130" or "\226\153\128", E.gender[1], E.gender[2], 0.9, gm == "m" and { 0.3, 0.55, 1, 1 } or { 1, 0.45, 0.6, 1 }) end
  local spName = (function() local ok, n = pcall(require("src.xd.Xd8Field").speciesName, f, m.species); return ok and n or nil end)()
  if spName then say(spName, E.species[1], E.species[2]) end
  local lvT = H().flat(H().sys(f, 15317) or "Lv"):gsub("^%d", "")
  if lvT == "" then lvT = "Lv" end
  say(lvT, E.lv[1], E.lv[2], 0.9, { 1, 0.65, 0.1, 1 })
  say(tostring(m.level or "?"), E.lv[1] + 36, E.lv[2])
  if m.item and m.item ~= 0 and sh then
    local okI = pcall(function()
      local doc = require("src.xd.Xd21Win").doc(f.cache)
      require("src.xd.Xd21Win").drawPart(f, doc, E.icon.part, E.icon[1], E.icon[2], E.icon[3], E.icon[4], { 255, 255, 255, 255 }, ox, oy, s)
    end)
    say(sh:itemName(m.item), E.item[1], E.item[2], 0.85)
    M.stats.icon = okI
  end
  M.stats.info = M.stats.info + 1
  return true
end

-- "Continue BOX operations?": the line's box + the Yes / No window (screen space); true = drawn
function M.continueBox(ui, f, yes, lines, ox, oy, s)
  if not M.ON then return false end
  local g = love.graphics
  local C = M.CONT
  local function X(v) return ox + v * s end
  local function Y(v) return oy + v * s end
  local function frame(r)
    g.setColor(C.rim); g.rectangle("fill", X(r[1]), Y(r[2]), r[3] * s, r[4] * s, 10 * s, 10 * s)
    g.setColor(C.body); g.rectangle("fill", X(r[1] + 20), Y(r[2] + 4), (r[3] - 40) * s, (r[4] - 8) * s, 8 * s, 8 * s)
  end
  frame(C.box)
  for i, l in ipairs(lines or {}) do ui.g:text(0, l, X(C.text[1]), Y(C.text[2] + (i - 1) * C.pitch), { scale = 1.05 * s, color = { 1, 1, 1, 1 } }) end
  frame(C.yn)
  for i = 1, 2 do
    local r = C.rows[i]
    if (i == 1) == (yes == true) then
      g.setColor(0.85, 0.85, 0.85, 1); g.setLineWidth(1.5 * s)
      g.rectangle("line", X(r[1]), Y(r[2]), r[3] * s, r[4] * s, r[4] / 2 * s, r[4] / 2 * s); g.setLineWidth(1)
      pcall(require("src.xd.Xd10Menu").cursor, ui, X(C.csr[1]), Y(C.csr[2] + (i - 1) * (C.rows[2][2] - C.rows[1][2])), C.csr[3] * s)
    end
    local t = H().label(f, i == 1 and 15327 or 15328, i == 1 and "Yes" or "No")
    ui.g:text(0, t, X(C.label[1] + (i == 2 and 2 or 0)), Y(C.label[2] + (i - 1) * (C.rows[2][2] - C.rows[1][2])), { scale = 1.1 * s, color = { 1, 1, 1, 1 } })
  end
  g.setColor(1, 1, 1, 1)
  M.stats.cont = M.stats.cont + 1
  return true
end

return M
