-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, BUILD round 4 (COLOSSEUM_PLUS.md 43.29 / 43.33): the editor's PROPERTIES PANEL rebuilt and the BLUEPRINT
-- LIBRARY in it.
--   * the r3 review: "a dense wall of tiny buttons" -> COLLAPSIBLE SECTIONS (TRANSFORM, EDIT, ALIGN, LEVEL, BUILDERS,
--     BLUEPRINTS), each a header you tap / click to fold; two or three big buttons a row (30 u high on a desktop, 42 u by touch
--     - the finger's size - and on phones), the game's own buttons and font; the panel SCROLLS (wheel, a finger drag) when the
--     open sections do not fit; ALIGN starts folded (and LEVEL on phones).
--   * BLUEPRINTS: SAVE the selection / the BUILDING around the first selected piece / the whole BASE; DUPLICATE the building;
--     IMPORT (the clipboard: OBP1 text or a share code; and every file dropped in blueprints/import/); the LIBRARY list
--     (PREFABS, your own, SHARED) - pick one: PLACE (a ghost of the whole blueprint follows the cursor: TURN 90, MIRROR, tap /
--     ENTER / A stamps it - one command, one group - again and again until CANCEL), EXPORT (a file + the clipboard), SHARE
--     (a share code on the clipboard and the online outbox), DELETE (tap twice). Its cost and what is missing in the bag.
--   * hotkeys: CTRL+S save selection, CTRL+SHIFT+S save the building, CTRL+SHIFT+D duplicate the building, CTRL+I import,
--     CTRL+E export, CTRL+L next blueprint (and place it); while placing: R turn, M mirror, ESC cancel. Pad: the radial's
--     SAVE BP / BLUEPRINT (cycles the library and places), LB / RB turn, X mirror, B cancel. Touch: the panel's buttons.

local D = require("src.colosseum.plus.outpost.OutpostData")
local S = require("src.colosseum.plus.outpost.OutpostState")
local E = require("src.colosseum.plus.outpost.OutpostEdit")
local Lib = require("src.colosseum.plus.outpost.OutpostLibrary")

local M = {}
M.stats = { draws = 0, sections = 0, toggles = 0, scrolls = 0, bpPlaced = 0 }
local floor, max, min, abs = math.floor, math.max, math.min, math.abs

M.SECTIONS = { "transform", "edit", "align", "level", "builders", "blueprints" }
M.TITLE = { transform = "TRANSFORM", edit = "EDIT", align = "ALIGN", level = "LEVEL", builders = "ROOF / ARC BUILDERS", blueprints = "BLUEPRINTS" }
function M.defaults(phone)
  return { transform = true, edit = true, align = false, level = not phone, builders = true, blueprints = true }
end

local function shiftDown() local ok, r = pcall(love.keyboard.isDown, "lshift", "rshift"); return ok and r end

-- ---- the library selection / placing --------------------------------------------------------------------------------------
function M.entries() return Lib.list() end
function M.selEntry(Ed)
  local l = M.entries()
  Ed.lib = Ed.lib or { sel = 1 }
  Ed.lib.sel = max(1, min(#l, Ed.lib.sel))
  return l[Ed.lib.sel], l
end
function M.startPlace(Ed, f, e)
  local bp, why = Lib.load(e)
  if not bp then Ed.result(f, false, "BLUEPRINT " .. tostring(why)); return false end
  Ed.bpPlace = { bp = bp, name = bp.name or e.name, turn = 0, mirror = false, entry = e, size = Lib.size(bp) }
  Ed.mode = "place"
  Ed.say(("PLACE %s: %d PIECES - R turn, M mirror, ENTER / A / tap stamps, ESC cancels"):format(Ed.bpPlace.name, #bp.pieces), 4)
  return true
end
function M.stopPlace(Ed) Ed.bpPlace = nil; Ed.plan = nil end

-- the ghost plan of the blueprint at the cursor (Ed.updateGhost's -- build4 branch)
function M.updateGhost(Ed, sx, sy)
  local bpP = Ed.bpPlace
  Ed.ghost, Ed.plan = nil, nil
  local hit = Ed.cursorHit(sx, sy)
  if not hit then return end
  Ed.cursor = { x = hit.x, y = hit.y, z = hit.z }
  local ed = Ed.ed
  local x, z = E.snapXZ(ed, hit.x, hit.z)
  local y = E.levelY(Ed.base, ed.level)
  local key = ("%.2f,%.2f,%.2f,%d,%s,%d"):format(x, y, z, bpP.turn, tostring(bpP.mirror), E.stats.commands + E.stats.undos + E.stats.redos)
  if bpP.key ~= key then
    bpP.key = key
    local list = Lib.planAt(bpP.bp, x, y, z, bpP.turn, bpP.mirror)
    local ok, why = true, nil
    local dig = E.planDig(ed, list) -- (a basement in the blueprint digs its own cells when stamped)
    local saved = Ed.base.dig
    if dig then Ed.base.dig = dig end
    for _, it in ipairs(list) do
      local p = { n = -1, b = it.b, x = it.t.x, z = it.t.z }
      E.setT(p, it.t)
      local okC, w = E.check(ed, p)
      if not okC then ok, why = false, w; break end
    end
    Ed.base.dig = saved
    bpP.list, bpP.ok, bpP.why = list, ok, why
  end
  Ed.plan = { list = bpP.list, name = "BLUEPRINT " .. bpP.name, ok = bpP.ok, why = bpP.why, bp = true }
end

-- ---- commands (Ed.cmd's "bp_*" ids) ----------------------------------------------------------------------------------------
function M.cmd(Ed, f, id, arg)
  local ed = Ed.ed
  if id == "bp_section" then
    Ed.sec = Ed.sec or M.defaults(false)
    Ed.sec[arg] = not Ed.sec[arg]
    M.stats.toggles = M.stats.toggles + 1
    return true
  elseif id == "bp_save" or id == "bp_saveBuilding" or id == "bp_saveBase" then
    local ns
    if id == "bp_saveBase" then ns = {}; for _, p in ipairs(Ed.base.pieces) do ns[#ns + 1] = p.n end
    elseif id == "bp_saveBuilding" then if #ed.sel == 0 then return Ed.result(f, false, "none") end; ns = Lib.building(Ed.base, ed.sel[1])
    else ns = ed.sel end
    if not ns or #ns == 0 then return Ed.result(f, false, "none") end
    local name = Ed.bpName
    if not name or name == "" then
      local p1 = E.pieceAt(Ed.base, ns[1])
      local g = p1 and p1.g and Ed.base.groups and Ed.base.groups[p1.g]
      name = (g and g.name) or ((id == "bp_saveBase") and "MY OUTPOST" or (id == "bp_saveBuilding" and "BUILDING" or "BLUEPRINT"))
    end
    local bp = Lib.capture(Ed.base, ns, name)
    local eid, path = Lib.save(bp, name)
    Ed.bpName = nil
    if not eid then return Ed.result(f, false, "SAVE " .. tostring(path)) end
    for i, e in ipairs(Lib.list()) do if e.id == eid then Ed.lib = { sel = i } end end
    Ed.sec = Ed.sec or M.defaults(false); Ed.sec.blueprints = true
    return Ed.result(f, true, nil, ("SAVED %s: %d PIECES"):format(bp.name, #bp.pieces))
  elseif id == "bp_dupBuilding" then
    if #ed.sel == 0 then return Ed.result(f, false, "none") end
    local ok, r = Lib.dupBuilding(ed, ed.sel[1])
    if ok then Ed.mode = "select" end
    return Ed.result(f, ok, r == "room" and "NO ROOM BESIDE IT" or r, ok and ("DUPLICATED THE BUILDING: " .. #r .. " PIECES"))
  elseif id == "bp_import" then
    local n, bad = Lib.importFolder()
    local eid, bp = Lib.importClipboard()
    if eid then for i, e in ipairs(Lib.list()) do if e.id == eid then Ed.lib = { sel = i } end end end
    local msg = ("IMPORTED %d (folder) %s"):format(n, eid and ("+ " .. bp.name .. " (clipboard)") or "")
    return Ed.result(f, (n > 0) or eid ~= nil, "NOTHING TO IMPORT (copy a blueprint / a share code, or drop .obp files in " .. Lib.IMPORT .. ")", msg)
  elseif id == "bp_pick" then
    Ed.lib = { sel = arg }
    Ed.bpConfirm = nil
    return true
  elseif id == "bp_place" or id == "bp_cycle" then
    local e, l = M.selEntry(Ed)
    if id == "bp_cycle" then
      if Ed.bpPlace then Ed.lib.sel = Ed.lib.sel % #l + 1; e = l[Ed.lib.sel] end
    end
    if not e then return Ed.result(f, false, "none") end
    return M.startPlace(Ed, f, e)
  elseif id == "bp_turn" then
    if not Ed.bpPlace then return false end
    Ed.bpPlace.turn = (Ed.bpPlace.turn + (arg or 1)) % 4
    Ed.say("TURN " .. Ed.bpPlace.turn * 90); return true
  elseif id == "bp_mirror" then
    if not Ed.bpPlace then return false end
    Ed.bpPlace.mirror = not Ed.bpPlace.mirror
    Ed.say(Ed.bpPlace.mirror and "MIRRORED" or "NOT MIRRORED"); return true
  elseif id == "bp_cancel" then M.stopPlace(Ed); Ed.say("PLACING CANCELLED"); return true
  elseif id == "bp_export" then
    local e = M.selEntry(Ed)
    local bp = e and Lib.load(e)
    if not bp then return Ed.result(f, false, "none") end
    local path = Lib.export(bp)
    return Ed.result(f, path ~= nil, "EXPORT FAILED", path and ("EXPORTED (clipboard + file): " .. tostring(path)))
  elseif id == "bp_share" then
    local e = M.selEntry(Ed)
    local bp = e and Lib.load(e)
    if not bp then return Ed.result(f, false, "none") end
    local code, why = Lib.share(bp)
    return Ed.result(f, code ~= nil, "SHARE " .. tostring(why), code and ("SHARE CODE ON THE CLIPBOARD (%d CHARACTERS) - ONLINE SHARING QUEUED"):format(#code))
  elseif id == "bp_delete" then
    local e = M.selEntry(Ed)
    if not (e and e.kind == "saved") then return Ed.result(f, false, "ONLY YOUR OWN BLUEPRINTS CAN BE DELETED") end
    if Ed.bpConfirm ~= e.id then Ed.bpConfirm = e.id; Ed.say("DELETE " .. e.name .. "? TAP DELETE AGAIN", 3); return true end
    Ed.bpConfirm = nil
    local ok = Lib.delete(e)
    return Ed.result(f, ok, "DELETE FAILED", "DELETED " .. e.name)
  elseif id == "bp_name" then
    if Ed.pad or Ed.touchMode then -- build5 (build4 leftover): no keyboard -> the ON-SCREEN KEYBOARD (outpost/OutpostOsk)
      require("src.colosseum.plus.outpost.OutpostOsk").open("NAME THE BLUEPRINT", Ed.bpName or "", 32, function(t) if t then Ed.bpName = t:gsub("^%s+", ""):gsub("%s+$", "") end end)
      return true
    end
    Ed.field = { k = "name", text = Ed.bpName or "", kind = "text" }
    Ed.say("TYPE A NAME, ENTER"); return true
  end
  return false
end

-- the blueprint's cost line (what it takes, red when short)
function M.costLine(Ed, bp)
  bp._cost = bp._cost or Lib.cost(bp) -- (once a blueprint: 4,000 pieces each frame would cost milliseconds)
  local need = bp._cost
  local parts, short = {}, false
  local keys = {}
  for k in pairs(need) do keys[#keys + 1] = k end
  table.sort(keys)
  for _, id in ipairs(keys) do
    local have = S.count(Ed.o, id)
    if have < need[id] then short = true end
    parts[#parts + 1] = ("%d %s"):format(need[id], id:sub(1, 2) == "b:" and (((D.BUILD[id:sub(3)] or {}).name or id) .. " KIT") or require("src.colosseum.plus.outpost.Outpost").matName(id))
  end
  return table.concat(parts, ", "), short
end

-- ---- drawing ---------------------------------------------------------------------------------------------------------------
-- the panel at (rx, ry, rw, rh); btn(x, y, w, h, label, fn, on) is the editor's button (drawn + hit-tested)
function M.draw(Ed, f, sc, rx, ry, rw, rh, Sk)
  local G = love.graphics
  local ed = Ed.ed
  local phone = rh < 420 or Ed.touchMode
  Ed.sec = Ed.sec or M.defaults(rh < 420)
  local bh = floor((phone and 42 or 30) * sc * (rh < 420 and 0.85 or 1))
  local gap = floor(4 * sc)
  local pad = floor(8 * sc)
  local top = ry + floor(28 * sc)
  local clip = { rx, top, rw, ry + rh - top - 6 }
  Ed.propScroll = max(0, Ed.propScroll or 0)
  local y = top + 2 - Ed.propScroll
  local inner = rw - pad * 2
  local fsc = sc * (phone and 0.86 or 0.8)
  G.setScissor(clip[1], clip[2], clip[3], clip[4])
  local function visible(yy, h) return yy + h >= clip[2] and yy <= clip[2] + clip[4] end
  local function button(x, yy, w, h, label, fn, on, dim)
    if not visible(yy, h) then return end
    Sk.button(f, x, yy, w, h, label, fsc, on, dim)
    local cy0, cy1 = max(yy, clip[2]), min(yy + h, clip[2] + clip[4])
    Ed.hits[#Ed.hits + 1] = { x, cy0, w, cy1 - cy0, fn = fn, label = label, panel = true }
  end
  local function row(list, cols)
    cols = cols or #list
    local w = floor((inner - gap * (cols - 1)) / cols)
    for i, b in ipairs(list) do
      local c = (i - 1) % cols
      if c == 0 and i > 1 then y = y + bh + gap end
      button(rx + pad + c * (w + gap), y, w, bh, b[1], b[2], b[3], b[4])
    end
    y = y + bh + gap
  end
  local function label(s, col)
    local h = floor(16 * sc)
    if visible(y, h) then Sk.text(f, s, rx + pad, y, { scale = sc * 0.66, color = col or Sk.COL.dim, w = inner, fit = true }) end
    y = y + h
  end
  local function header(id)
    local open = Ed.sec[id]
    local h = floor(bh * 0.86)
    button(rx + pad, y, inner, h, (open and "-  " or "+  ") .. M.TITLE[id], function(ff) Ed.cmd(ff, "bp_section", id) end, open)
    y = y + h + gap
    M.stats.sections = M.stats.sections + 1
    return open
  end
  local function C(id, arg) return function(ff) Ed.cmd(ff, id, arg) end end

  -- TRANSFORM: the nine numeric fields, three a row
  if header("transform") then
    local list = {}
    for _, k in ipairs(Ed.FIELDS) do
      local focused = Ed.field and Ed.field.k == k
      local v = focused and (Ed.field.text .. "_") or ("%.1f"):format(Ed.fieldValue(k))
      list[#list + 1] = { k:upper() .. " " .. v, function() Ed.field = { k = k, text = "" } end, focused }
    end
    row(list, 3)
    y = y + gap
  end
  if header("edit") then
    row({ { "COPY", C("copy") }, { "PASTE", C("paste") }, { "DUPLICATE", C("dup") } }, 3)
    row({ { "DELETE", C("delete") }, { "GROUP", C("group") }, { "UNGROUP", C("ungroup") } }, 3)
    row({ { "MIRROR X", C("mirror", "x") }, { "MIRROR Z", C("mirror", "z") }, { "MIRROR COPY", function(ff) Ed.mirrorCopy = true; Ed.cmd(ff, "mirror", shiftDown() and "z" or "x") end } }, 3)
    row({ { "TURN 90", C("turn", 90 / (ed.angleOn and ed.angle or 15)) }, { "TILT", C("tilt", 1) }, { "SELECT LEVEL", C("selectAll") } }, 3)
    if require("src.colosseum.plus.outpost.OutpostLevel3").ON then row({ { "LEVEL THIS BUILDING", C("levelBuilding") } }, 1) end -- obuild3
    y = y + gap
  end
  if header("align") then
    label("TO THE FIRST SELECTED PIECE")
    for _, a in ipairs({ "x", "y", "z" }) do
      row({ { a:upper() .. " MIN", C("align", { a, "min" }) }, { a:upper() .. " MID", C("align", { a, "mid" }) }, { a:upper() .. " MAX", C("align", { a, "max" }) } }, 3)
    end
    y = y + gap
  end
  if header("level") then
    local h, t = E.levelDef(Ed.base, ed.level)
    local _, tn = E.levelDef(Ed.base, ed.level + 1)
    label(("LEVEL %d: floor at %d u, ceiling %d u, floor above %d u"):format(ed.level, E.levelY(Ed.base, ed.level), h, tn))
    row({ { "LEVEL -", C("level", -1) }, { "LEVEL +", C("level", 1) } }, 2)
    row({ { "CEILING -", C("levelH", -2) }, { "CEILING +", C("levelH", 2) } }, 2)
    row({ { "FLOOR -", C("levelT", -1) }, { "FLOOR +", C("levelT", 1) } }, 2)
    y = y + gap
  end
  if D.CATS[Ed.cat] == "BUILDERS" and header("builders") then
    local R, A = ed.roof, ed.arc
    label("ROOF over the selection (SHIFT lowers)")
    row({ { "PITCH " .. R.pitch, C("roof", { "pitch", shiftDown() and -5 or 5 }) }, { "PITCH -", C("roof", { "pitch", -5 }) } }, 2)
    row({ { "OVERHANG " .. R.over, C("roof", { "over", shiftDown() and -2 or 2 }) }, { "OVERHANG -", C("roof", { "over", -2 }) } }, 2)
    row({ { "SEGMENTS " .. R.segs, C("roof", { "segs", shiftDown() and -1 or 1 }) }, { "RIDGE " .. tostring(R.axis):upper(), C("roof", "axis") } }, 2)
    label("ARC WALL")
    row({ { "RADIUS " .. A.radius, C("arc", { "radius", shiftDown() and -8 or 8 }) }, { "RADIUS -", C("arc", { "radius", -8 }) } }, 2)
    row({ { "SWEEP " .. A.sweep, C("arc", { "sweep", shiftDown() and -15 or 15 }) }, { "ARC SEGS " .. A.segs, C("arc", { "segs", shiftDown() and -1 or 1 }) } }, 2)
    row({ { "BUILD IT", C("build") } }, 1)
    y = y + gap
  end
  if header("blueprints") then
    local bpP = Ed.bpPlace
    if bpP then
      label(("PLACING %s (%d PIECES, %d x %d u)"):format(bpP.name, #bpP.bp.pieces, floor(bpP.size.w + 0.5), floor(bpP.size.d + 0.5)), Sk.COL.gold)
      local line, short = M.costLine(Ed, bpP.bp)
      label("COST " .. line, short and Sk.COL.red or Sk.COL.text)
      row({ { "TURN 90", C("bp_turn", 1) }, { bpP.mirror and "MIRRORED" or "MIRROR", C("bp_mirror"), bpP.mirror }, { "CANCEL", C("bp_cancel") } }, 3)
    else
      local nm = Ed.field and Ed.field.k == "name"
      row({ { nm and ("NAME: " .. Ed.field.text .. "_") or ("NAME: " .. (Ed.bpName or "(AUTO)")), C("bp_name"), nm } }, 1)
      row({ { "SAVE SELECTION", C("bp_save") }, { "SAVE BUILDING", C("bp_saveBuilding") } }, 2)
      row({ { "DUPLICATE BUILDING", C("bp_dupBuilding") }, { "SAVE WHOLE BASE", C("bp_saveBase") } }, 2)
      row({ { "IMPORT", C("bp_import") } }, 1)
    end
    local e, list = M.selEntry(Ed)
    label(("LIBRARY: %d (PREFABS, YOURS, SHARED)"):format(#list))
    for i, en in ipairs(list) do
      local tag = en.kind == "prefab" and "PREFAB  " or (en.kind == "shared" and "SHARED  " or "")
      local cnt = en.n and ("  (" .. en.n .. ")") or ""
      local h = floor(bh * 0.86)
      local lead = "" -- build5: room at the row's left for its picture (the label is centred: twice the picture's width of spaces)
      do local okW, sw = pcall(Sk.width, f, " ", fsc); if okW and sw and sw > 0 then lead = string.rep(" ", math.ceil(2 * h / sw)) end end
      button(rx + pad, y, inner, h, lead .. tag .. en.name .. cnt, function(ff) Ed.cmd(ff, "bp_pick", i) end, Ed.lib and Ed.lib.sel == i)
      local Th = require("src.colosseum.plus.outpost.OutpostBpThumb")
      if visible(y, h) then pcall(function() -- build5 (build4 leftover): the blueprint's own picture at the row's left (outpost/OutpostBpThumb)
        local bpT = en.bp or Lib.load(en)
        local c = bpT and Th.canvas(f, bpT, h - 4, false, en.id)
        if c then G.setColor(1, 1, 1, 1); G.draw(c, rx + pad + 6, y + 2, 0, (h - 4) / c:getWidth(), (h - 4) / c:getHeight()) end
      end) end
      y = y + h + gap
      if Ed.lib and Ed.lib.sel == i then -- build5: the selected blueprint big, turning
        local big = floor(min(inner, 170 * sc))
        if visible(y, big) then pcall(function()
          local bpT = en.bp or Lib.load(en)
          local c = bpT and Th.canvas(f, bpT, big, true, en.id .. "#big")
          if c then G.setColor(0, 0, 0, 0.25); G.rectangle("fill", rx + pad, y, inner, big, 6, 6); G.setColor(1, 1, 1, 1); G.draw(c, rx + pad + (inner - big) / 2, y, 0, big / c:getWidth(), big / c:getHeight()) end
        end) end
        y = y + big + gap
      end
      if Ed.lib and Ed.lib.sel == i then
        if en.desc then label(en.desc) end
        row({ { "PLACE", C("bp_place") }, { "EXPORT", C("bp_export") }, { "SHARE", C("bp_share") } }, 3)
        if en.kind == "saved" then row({ { Ed.bpConfirm == en.id and "DELETE? AGAIN" or "DELETE", C("bp_delete"), Ed.bpConfirm == en.id } }, 1) end
      end
    end
  end
  G.setScissor()
  -- the scroll range, and a scroll bar when it does not fit
  local content = (y + Ed.propScroll) - top
  Ed.propMax = max(0, content - clip[4] + 10)
  Ed.propScroll = min(Ed.propScroll, Ed.propMax)
  Ed.propRect = clip
  if Ed.propMax > 0 then
    local k = clip[4] / content
    local bhh = max(20, clip[4] * k)
    local by = clip[2] + (clip[4] - bhh) * (Ed.propScroll / Ed.propMax)
    G.setColor(1, 1, 1, 0.25); G.rectangle("fill", rx + rw - 7, clip[2], 3, clip[4])
    G.setColor(1, 0.86, 0.35, 0.85); G.rectangle("fill", rx + rw - 8, by, 5, bhh, 2, 2)
    G.setColor(1, 1, 1, 1)
  end
  M.stats.draws = M.stats.draws + 1
end

-- the panel scrolls by the wheel / a finger: true when (x, y) is over it
function M.over(Ed, x, y)
  local r = Ed.propRect
  return r and x >= r[1] and y >= r[2] and x <= r[1] + r[3] and y <= r[2] + r[4]
end
function M.scroll(Ed, dy)
  Ed.propScroll = max(0, min(Ed.propMax or 0, (Ed.propScroll or 0) + dy))
  M.stats.scrolls = M.stats.scrolls + 1
end

return M
