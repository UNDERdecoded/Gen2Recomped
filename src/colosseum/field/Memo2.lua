-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE P*DA's STRATEGY MEMO WITH EVERY POKeMON (front round 2c, user request), over field/FieldWindows'
-- memo page (one "-- front" hook there and one in FieldPdaScreen's keys).
--
-- FROM THE GAME'S CODE (start.dol, USA):
--   * the memo is save section 0x0C (0x80129280(0, 0xC)): u16 count, then 500 (0x1F4, cleared by
--     0x80260070) rows of 12 bytes: +0x00 u16 species | 0x8000, +0x04 u32, +0x08 u32 (0x8011F520 / 0x8011F5B0
--     of the POKeMON met). 0x8025FF9C appends the POKeMON's species when it is not in the list yet - the
--     memo is the order the player MET them, one row per species. A debug filler (0x8025FBCC) appends every
--     species index 1..0xFB and 0x115..0x19B (the 386: the Gen 2 -> Gen 3 gap skipped), so the list and its
--     page are built for all of them; the game itself only fills what the player met.
--   * the page (0x80044630; list builder 0x80048918: a 0x400-byte u16 buffer, count 0x8025FEE4) runs
--     windows 0x35 (the scroll track), 0x36 (the list panel, "No."), 0x3A (ten rows 27 px apart), 0x37
--     (the scroll thumb), 0x38 / 0x39 (the up / down arrows), 0x96 (the tabs + the counts) and 0xA1
--     (Zoom / Turn); the chosen POKeMON's .pkx model stands on pda_bg / pda2_bg (the summary's viewer).
-- ADDED (the user's request, not the game's): the list holds EVERY species with a model on the disc
-- (all 386: each maps to its own pkx_* archive; Unown's 28 letters count as one), in national order; a
-- row is CAUGHT (party / PC now, or ever recorded), SEEN (a foe sent out in a battle, recorded here) or not
-- met yet. -- dexw1 (user 2026-12-29: "it shows the names and models even if I haven't seen them or caught them yet"): NOT
-- MET = its number, "?????" and a dark shape, nothing else; SEEN = name + model; CAUGHT = everything (types, size). In
-- HEART OF ORRE A opens the AREA page (plus/dex/DexArea), for a POKeMON not met too. Seen / caught are kept in colosseum_memo2.lua beside the save. The 3D model is the
-- summary's (FieldSummary17) in the box left of the list; up / down a row, left / right ten rows, B back.

local M = {}
M.FILE = "colosseum_memo2.lua"
M.ROWS_WIN, M.TRACK, M.THUMB, M.UP, M.DOWN, M.TABS = 0x3A, 797, 799, 0x38, 0x39, 0x96
M.VISIBLE = 10
M.TOTAL_EL, M.SEEN_EL = 1754, 1755
M.BOX = { x = 34, y = 140, w = 300, h = 245 }
M.CURSOR_ROW = 5 -- the window's chosen-row pill (0x3A's fifth row from the top) stays put: the list moves under it
M.COLORS = { caught = { 1, 1, 1, 1 }, seen = { 0.62, 0.85, 1, 1 }, none = { 0.45, 0.5, 0.55, 1 }, sel = { 1, 0.86, 0.35, 1 } }
M.stats = { built = 0, seenAdded = 0 }
M.HIDDEN = "?????" -- dexw1: the name of a POKeMON not met yet
M.AREA_BTN = { x = 222, y = 126, w = 116, h = 28 } -- dexw1: the AREA button (HEART OF ORRE)
-- front round 3, the title bar (FROM CODE): window 0x96's callback 0x80043FA8 - the tab pictures 0x6D9 / 0x6D8 /
-- 0x6D7 (x 73 / 186 / 299) are visible only for the page's tab (0x80396818 +0x28 = 0 / 1 / 2: Detail / View /
-- Size), alpha clamp(256 + 128 sin(2 pi p), 0, 255); the labels 0x10C7..0x10C9 = messages 0x3717..0x3719 centred,
-- font colour 0x14 on the chosen tab, 0x4A on the others (the colour values are the port's own); the P*DA bar's
-- own title (element 0x435) is hidden on this page (0x800499BC: hidden when the P*DA's page byte is 2), so the
-- tabs no longer sit on the "Strategy Memo" letters (front round 2's garbled title bar). The port has the
-- Detail tab only in round 3; round 5: View (zoom / turn, window 0xA1) and Size (unknown lines only), see M.ZOOM_BAR. The phase's rate (+0x40) is not read: 1 a second (RECONSTRUCTED).
M.TAB_EL = { [0] = 0x6D9, [1] = 0x6D8, [2] = 0x6D7 }
M.TAB_LABEL = { [0x10C7] = { 0x3717, 0 }, [0x10C8] = { 0x3718, 1 }, [0x10C9] = { 0x3719, 2 } }
M.TAB_HZ = 1
M.TOP_TITLE_EL = 0x435
-- front round 5: the View tab (window 0xA1: Zoom with L / R, Turn with the C stick). The zoom range / step and the
-- turn rate are the port's (RECONSTRUCTED: the viewer's input code is not read); the camera itself stays the
-- member viewer's (0x8010AB00 via FieldSummary17), moved along its own line of sight.
M.ZOOM_BAR = 0xA1
M.ZOOM_MIN, M.ZOOM_MAX, M.ZOOM_STEP, M.TURN_STEP, M.TURN_RATE = 0.55, 1.6, 0.15, 15, 120
M.VIEW_BOX = { x = 24, y = 96, w = 316, h = 296 }
function M.clampZoom(z) return math.max(M.ZOOM_MIN, math.min(M.ZOOM_MAX, z)) end
-- held keys / the right stick turn the model (degrees a second)
function M.turnInput()
  local v = 0
  pcall(function()
    local k = love.keyboard
    if k.isDown("j") or k.isDown(",") then v = v - 1 end
    if k.isDown("l") or k.isDown(".") then v = v + 1 end
    for _, j in ipairs(love.joystick.getJoysticks()) do
      if j:isGamepad() then local x = j:getGamepadAxis("rightx"); if math.abs(x) > 0.25 then v = v + x end end
    end
  end)
  return v
end
function M.tabAlpha(p) return math.max(0, math.min(255, math.floor(256 + 128 * math.sin(2 * math.pi * (p or 0))))) end

-- ---- the record (seen / caught) ---------------------------------------------------------------
local rec
function M.load()
  if rec then return rec end
  rec = { seen = {}, caught = {}, order = {} }
  pcall(function()
    if love and love.filesystem and love.filesystem.getInfo(M.FILE) then
      local t = love.filesystem.load(M.FILE)()
      if type(t) == "table" then rec.seen, rec.caught, rec.order = t.seen or {}, t.caught or {}, t.order or {} end
    end
  end)
  return rec
end
function M._reset(r) rec = r end
local function keys(t) local o = {} for k, v in pairs(t) do if v then o[#o + 1] = k end end table.sort(o) return o end
function M.save()
  if not (rec and love and love.filesystem) then return false end
  local s = "return { seen = {" .. table.concat((function() local o = {} for _, k in ipairs(keys(rec.seen)) do o[#o + 1] = ("[%d]=true"):format(k) end return o end)(), ",")
    .. "}, caught = {" .. table.concat((function() local o = {} for _, k in ipairs(keys(rec.caught)) do o[#o + 1] = ("[%d]=true"):format(k) end return o end)(), ",")
    .. "}, order = {" .. table.concat(rec.order, ",") .. "} }\n"
  return (pcall(love.filesystem.write, M.FILE, s))
end
-- like 0x8025FF9C: one row per species, in the order met
function M.meet(sp, caught)
  local r = M.load()
  if type(sp) ~= "number" or sp <= 0 then return false end
  local new = not r.seen[sp]
  if new then r.seen[sp] = true; r.order[#r.order + 1] = sp; M.stats.seenAdded = M.stats.seenAdded + 1 end
  if caught and not r.caught[sp] then r.caught[sp] = true; new = true end
  if new then M.dirty = true end
  return new
end

-- ---- the list --------------------------------------------------------------------------------
-- pure: the species with a model (pkx doc), sorted by national number; toDex = { [species] = dex }
function M.list(pkx, have, toDex, valid)
  local out = {}
  for sp, archive in pairs(pkx and pkx.species or {}) do
    if type(sp) == "number" and (have == nil or have[archive]) and (valid == nil or valid[sp]) then out[#out + 1] = sp end
  end
  if pkx and pkx.unown and #pkx.unown > 0 then
    local found = false
    for _, sp in ipairs(out) do if sp == 201 then found = true end end
    if not found then out[#out + 1] = 201 end
  end
  table.sort(out, function(a, b)
    local da, db = toDex and toDex[a] or a, toDex and toDex[b] or b
    if da ~= db then return da < db end
    return a < b
  end)
  return out
end

-- pure: a row's state
function M.state(sp, r, owned)
  if (owned and owned[sp]) or (r and r.caught[sp]) then return "caught" end
  if r and r.seen[sp] then return "seen" end
  return "none"
end

-- pure: the first visible row for a cursor: the chosen POKeMON sits on the window's fixed pill row
function M.scroll(top, sel, n, vis)
  return sel - (M.CURSOR_ROW - 1)
end

local function clean(s) return ((s or ""):gsub("\1.", ""):gsub("[%z\2-\31]", "")) end

-- the page's data (built once per field)
function M.data(f)
  if f._memo2 ~= nil then return f._memo2 or nil end
  f._memo2 = false
  local ok, d = pcall(function()
    local S17 = require("src.colosseum.field.FieldSummary17")
    local pkx = S17.data(f)
    local have = {}
    for _, r in ipairs(f.index and f.index.pokemon or {}) do have[r.archive] = true end
    if not next(have) then have = nil end
    local toDex = {}
    local okN, on4 = pcall(f.cache.loadLua, f.cache, "data/generated/colosseum_online4.lua")
    if okN and type(on4) == "table" then toDex = require("src.colosseum.online.ColoGen3").tables(on4) end
    -- dexw1: the disc's number column is the national number up to #251 only (online/ColoGen3's round 6 note), so everything
    -- after CELEBI had a wrong number and place in the list: the species' own numbers from the dex plan
    pcall(function() for n, s in pairs(require("src.colosseum.plus.data.encounters.dex_plan").species) do if n > 251 then toDex[s.index] = n end end end)
    local okP, party = pcall(f.cache.loadLua, f.cache, "data/generated/colosseum_party.lua")
    local okS, sum = pcall(f.cache.loadLua, f.cache, "data/generated/colosseum_summary.lua")
    local okT, common = pcall(f.cache.loadLua, f.cache, "data/generated/colosseum_text/common.lua")
    -- the species the game has: a name and not the Gen 2 -> Gen 3 gap (252..276; 0x8025FBCC's ranges)
    local valid = {}
    for sp, s in pairs(okP and party and party.species or {}) do
      if type(sp) == "number" and s.n and s.n > 0 and (sp <= 0xFB or (sp >= 0x115 and sp <= 0x19B)) then valid[sp] = true end
    end
    local d = { list = M.list(pkx, have, toDex, next(valid) and valid or nil), toDex = toDex, party = okP and party or {}, sum = okS and sum or {},
      text = okT and common or {} }
    return d
  end)
  if ok and d then f._memo2 = d; M.stats.built = M.stats.built + 1 end
  return f._memo2 or nil
end

function M.name(d, sp)
  local s = d.party.species and d.party.species[sp]
  local t = s and s.n and d.text[s.n]
  return type(t) == "string" and clean(t) or ("#" .. sp)
end
-- dexw1: the name the player may read (state = M.state's)
function M.shownName(d, sp, state) return state == "none" and M.HIDDEN or M.name(d, sp) end
-- dexw1: an EGG in the party / PC says nothing about what is in it
function M.isEgg(m) return m.egg == true or m.isEgg == true or m.species == 412 end
-- dexw1: the AREA page (HEART OF ORRE only), or nil
function M.area()
  local PB = package.loaded["src.colosseum.plus.PlusBoot"]
  if not (PB and PB.active) then return nil end
  local ok, A = pcall(require, "src.colosseum.plus.dex.DexArea")
  return ok and type(A) == "table" and A.on() and A or nil
end
-- dexw1: the model as a dark shape (a flat colour with the picture's own edge)
function M.shape()
  if M._shape == nil then
    local ok, s = pcall(function() return love.graphics.newShader("vec4 effect(vec4 c, Image t, vec2 p, vec2 q) { return vec4(c.rgb, Texel(t, p).a * c.a); }") end)
    M._shape = ok and s or false
  end
  return M._shape or nil
end
function M.types(d, sp)
  local s = d.sum.species and d.sum.species[sp]
  local out = {}
  for i, t in ipairs(s and s.t or {}) do
    if i == 1 or t ~= s.t[1] then
      local id = d.sum.types and d.sum.types[t]
      local w = id and d.text[id]
      out[#out + 1] = type(w) == "string" and clean(w) or nil
    end
  end
  return out
end

-- the species the player owns now (party + the PC's boxes)
function M.owned(bag)
  local out = {}
  local shop = bag and bag:shop()
  local st = shop and shop.st
  for _, m in ipairs(st and st.party or {}) do if m.species and not M.isEgg(m) then out[m.species] = true end end -- dexw1: (not an egg)
  pcall(function() for _, box in ipairs(require("src.colosseum.field.Pc33").boxes(st)) do for _, m in pairs(box) do if type(m) == "table" and m.species and not M.isEgg(m) then out[m.species] = true end end end end) -- dexw1: (not an egg)
  return out
end

-- ---- keys / draw (hooks) ---------------------------------------------------------------------
local AK = { ["return"] = true, space = true, z = true, kpenter = true }
local BK = { escape = true, backspace = true, x = true }

function M.key(bag, u, key)
  local d = M.data(bag.f)
  if not d then return false end
  u.memo = u.memo or { sel = 1, top = 1, turn = 0 }
  local m = u.memo
  local n = #(m.filter or d.list) -- front round 6: a search's result replaces the list (field/Memo6)
  local function snd(what) pcall(function() require("src.colosseum.field.FieldPartyActions").sound({ f = bag.f }, require("src.colosseum.field.GameWindows").get(bag.f), M.ROWS_WIN, what) end) end
  if m.area then return require("src.colosseum.plus.dex.DexArea").key(bag, u, key) end -- dexw1: the AREA page has the keys
  local M6 = require("src.colosseum.field.Memo6")
  if m.search then
    -- front round 6: window 0xCE (Search) takes the keys
    local r = M6.key(m.search, key, M6.lists(bag.f))
    if r == "close" then m.search = nil; snd("cancel")
    elseif r == "run" then
      local rec1, own1 = M.load(), M.owned(bag) -- dexw1: the search knows only what the memo shows
      local out = M6.run(bag.f, d, m.search, function(sp) return M.name(d, sp) end, function(sp) return M.state(sp, rec1, own1) end)
      if #out == 0 then m.search.msg = M6.text(bag.f, M6.NONE); snd("cancel")
      else m.filter, m.sel, m.top, m.search, m.found = out, 1, 1, nil, M6.text(bag.f, M6.DONE); snd("decide") end
    else snd("move") end
    return true
  end
  if M6.isSearchKey(key) then m.search = { row = 1, name = 0, color = 0, t1 = 0, t2 = 0, order = 0 }; snd("decide"); return true end
  if m.filter and (BK[key]) then m.filter, m.sel, m.top, m.found = nil, 1, 1, nil; snd("cancel"); return true end
  if key == "up" or key == "w" then m.sel = (m.sel - 2) % n + 1; snd("move")
  elseif key == "down" or key == "s" then m.sel = m.sel % n + 1; snd("move")
  -- front round 5: left / right change the tab (Detail / View / Size: window 0x96's tabs); L / R (Q / E, PageUp /
  -- PageDown, LB / RB) zoom on the View tab (window 0xA1: "L up / R down: Zoom", "C: Turn"), else page the list
  elseif key == "left" or key == "a" then m.tab = ((m.tab or 0) + 2) % 3; snd("move")
  elseif key == "right" or key == "d" then m.tab = ((m.tab or 0) + 1) % 3; snd("move")
  elseif (m.tab or 0) == 1 and (key == "pageup" or key == "q") then m.zoom = M.clampZoom((m.zoom or 1) - M.ZOOM_STEP)
  elseif (m.tab or 0) == 1 and (key == "pagedown" or key == "e") then m.zoom = M.clampZoom((m.zoom or 1) + M.ZOOM_STEP)
  elseif (m.tab or 0) == 1 and (key == "j" or key == ",") then m.turn = ((m.turn or 0) - M.TURN_STEP) % 360
  elseif (m.tab or 0) == 1 and (key == "l" or key == ".") then m.turn = ((m.turn or 0) + M.TURN_STEP) % 360
  elseif key == "pageup" or key == "q" then m.sel = math.max(1, m.sel - M.VISIBLE); snd("move")
  elseif key == "pagedown" or key == "e" then m.sel = math.min(n, m.sel + M.VISIBLE); snd("move")
  elseif AK[key] and M.area() and M.area().open(bag, u, (m.filter or d.list)[m.sel]) then snd("decide"); return true -- dexw1: A = AREA (HEART OF ORRE)
  elseif BK[key] or AK[key] then u.page = nil; u.memo = nil; snd("cancel"); return true
  else return true end
  m.top = M.scroll(m.top, m.sel, n)
  return true
end

function M.draw(bag, W, ui, u, opts)
  local d = M.data(bag.f)
  if not d then return false end
  local r = M.load()
  if M.dirty then M.dirty = false; M.save() end
  local owned = M.owned(bag)
  for sp in pairs(owned) do if not r.caught[sp] then M.meet(sp, true) end end
  u.memo = u.memo or { sel = 1, top = 1, turn = 0 }
  local m = u.memo
  if m.area then return require("src.colosseum.plus.dex.DexArea").draw(bag, W, ui, u) end -- dexw1: the AREA page
  local list = m.filter or d.list -- front round 6: a search's result (field/Memo6)
  local n = #list
  m.top = M.scroll(m.top, m.sel, n)
  local nSeen, nCaught = 0, 0
  for _, sp in ipairs(d.list) do local s = M.state(sp, r, owned); if s ~= "none" then nSeen = nSeen + 1 end; if s == "caught" then nCaught = nCaught + 1 end end
  local g = love.graphics
  if not opts then g.setColor(0, 0, 0, 0.55); g.rectangle("fill", 0, 0, 640, 480); g.setColor(1, 1, 1, 1) end -- (FieldWindows' path; the P*DA screen has its backdrop)
  -- the chosen POKeMON's model (the summary's viewer) and its card
  local sp = list[m.sel]
  local B = M.BOX
  local viewTab = (m.tab or 0) == 1
  if viewTab then
    B = M.VIEW_BOX
    local now = love.timer.getTime()
    local dt = math.min(0.1, now - (m.lastT or now)); m.lastT = now
    m.turn = ((m.turn or 0) + M.turnInput() * M.TURN_RATE * dt) % 360
  end
  pcall(function()
    local S17 = require("src.colosseum.field.FieldSummary17")
    local st = S17.view(bag, { species = sp, pid = 0 })
    if st and st.model and st.cam then
      local s = math.min(S17.MAX_SCALE, ui.s or 1)
      local c = st.cam
      local oRot, oEye = c.rotY, c.eye
      if viewTab then
        c.rotY = (oRot or 0) + (m.turn or 0)
        local z = m.zoom or 1
        c.eye = { oEye[1] * z, oEye[2], oEye[3] * z }
      end
      local cv = S17.render(st, math.floor(B.w * s), math.floor(B.h * s))
      c.rotY, c.eye = oRot, oEye
      if cv then
        local state = M.state(sp, r, owned)
        g.setColor(1, 1, 1, 1)
        local hid = state == "none" -- dexw1: not met yet = a dark shape
        local sh = hid and M.shape() or nil
        if hid then g.setColor(0.015, 0.03, 0.035, 1) end -- dexw1
        if sh then g.setShader(sh) end -- dexw1
        g.draw(cv, B.x, B.y, 0, B.w / cv:getWidth(), B.h / cv:getHeight())
        if sh then g.setShader() end -- dexw1
        g.setColor(1, 1, 1, 1)
      end
    end
  end)
  local th = ui:lineHeight(1)
  local dex = d.toDex[sp] or sp
  local st = M.state(sp, r, owned)
  local ty = 100
  ui:text(1, ("No.%03d  %s"):format(dex, M.shownName(d, sp, st)), B.x, ty, { color = M.COLORS.sel })
  if st == "caught" then ui:text(1, table.concat(M.types(d, sp), " / "), B.x, ty + th + 2, { color = M.COLORS.caught }) end -- dexw1: (caught only)
  ui:text(1, st == "caught" and "CAUGHT" or (st == "seen" and "SEEN" or "NOT MET"), B.x, ty + 2 * (th + 2), { color = M.COLORS[st] == M.COLORS.none and M.COLORS.none or M.COLORS.seen })
  if not viewTab then ui:text(0, ("SEEN %d  CAUGHT %d  ALL %d"):format(nSeen, nCaught, n), B.x, B.y + B.h - th, { color = M.COLORS.seen }) end
  if M.area() then -- dexw1: the AREA button
    local K = M.AREA_BTN
    g.setColor(0.08, 0.32, 0.2, 0.92); g.rectangle("fill", K.x, K.y, K.w, K.h, 6, 6)
    g.setColor(0.35, 0.95, 0.55, 0.9); g.setLineWidth(1.5); g.rectangle("line", K.x, K.y, K.w, K.h, 6, 6); g.setLineWidth(1)
    g.setColor(1, 1, 1, 1)
    ui:text(1, "A  AREA", K.x + 13, K.y + (K.h - th) / 2, { color = M.COLORS.caught })
  end
  if viewTab then
    -- window 0xA1: the Zoom / Turn bar with its own labels (messages 0x36E3 / 0x36E4)
    W:drawWindow(ui, M.ZOOM_BAR, { label = function(el) local e = el.e; if e.m and e.m > 0 then return W:label(e.m, ui, 1), { 1, 1, 1, 1 }, 1, "left" end end })
  elseif (m.tab or 0) == 2 then
    -- front round 6: the Size tab's height / weight (species rows +0x0A / +0x0C, field/Memo6); an entry only SEEN
    -- keeps the game's unknown lines (messages 0x371B / 0x371A)
    local M6 = require("src.colosseum.field.Memo6")
    local row = (st == "caught") and (M6.species(bag.f) or {})[sp] or nil
    local hs, ws = row and M6.height(row.h), row and M6.weight(row.w)
    ui:text(1, hs or W:label(0x371B, ui, 1) or "", B.x, ty + 3 * (th + 2), { color = hs and M.COLORS.caught or M.COLORS.none })
    ui:text(1, ws or W:label(0x371A, ui, 1) or "", B.x, ty + 4 * (th + 2), { color = ws and M.COLORS.caught or M.COLORS.none })
  end
  -- the game's windows; the rows' texts from the list
  local rowsEls = {}
  for _, el in ipairs(W:elements(M.ROWS_WIN)) do if el.e.w > 0 and el.e.h > 0 and el.e.x == 430 then rowsEls[#rowsEls + 1] = el end end
  table.sort(rowsEls, function(a, b) return a.e.y < b.e.y end)
  local rowOf = {}
  for k, el in ipairs(rowsEls) do rowOf[el.i] = k end
  local frac = n > 1 and (m.sel - 1) / (n - 1) or 0
  for _, id in ipairs(u.page.windows) do
    local skip, els = {}, {}
    if id == M.UP and m.sel <= 1 then skip[801] = true end
    if id == M.DOWN and m.sel >= n then skip[803] = true end
    if id == M.TABS then
      -- front round 3: the tabs (0x80043FA8): only the chosen tab's picture is visible, its alpha
      -- clamp(256 + 128 sin(2 pi p), 0, 255); the three labels (messages 0x3717..0x3719) centred
      local pick = M.TAB_EL[m.tab or 0]
      for _, te in pairs(M.TAB_EL) do if te ~= pick then skip[te] = true end end
      local tx = W.doc.elements[pick]
      if tx then
        local o = require("src.colosseum.field.GameWindows").newObj(tx.x, tx.y)
        o.a = M.tabAlpha(love.timer.getTime() * M.TAB_HZ)
        els[pick] = o
      end
    end
    if id == 0x37 then
      local track = W.doc.elements[M.TRACK]
      local th2 = W.doc.elements[M.THUMB]
      if track and th2 then
        local o = require("src.colosseum.field.GameWindows").newObj(th2.x, track.y + (track.h - th2.h) * frac)
        els[M.THUMB] = o
      end
    end
    W:drawWindow(ui, id, { skip = skip, els = els, label = function(el)
      local e = el.e
      if e.m and e.m > 0 then return W:label(e.m, ui, 1), { 1, 1, 1, 1 }, 1, "left" end
      local tl = M.TAB_LABEL[el.i]
      if id == M.TABS and tl then
        local chosen = tl[2] == (m.tab or 0)
        return W:label(tl[1], ui, 1), chosen and M.COLORS.caught or M.COLORS.none, 1, "center"
      end
      if id == M.ROWS_WIN and rowOf[el.i] then
        local i = m.top + rowOf[el.i] - 1
        local s2 = list[i]
        if not s2 then return nil end
        local state = M.state(s2, r, owned)
        local label = state == "none" and ("%03d  %s"):format(d.toDex[s2] or s2, M.HIDDEN) or M.name(d, s2) -- dexw1: (not met: its number only)
        local col = i == m.sel and M.COLORS.caught or M.COLORS[state]
        -- a long name is condensed sideways to the row's width (the port's font is wider than the game's)
        local tw = ui:textWidth(1, label)
        local lim = e.w - 4
        local g2 = love.graphics
        local y0 = e.y + (e.h - ui:lineHeight(1)) / 2
        g2.push(); g2.translate(e.x, y0); if tw > lim then g2.scale(lim / tw, 1) end
        ui:text(1, label, 0, 0, { color = col })
        g2.pop()
        return nil
      end
    end })
  end
  if m.search then pcall(require("src.colosseum.field.Memo6").draw, bag.f, W, ui, m.search, m.search.msg) end -- front round 6: Search (window 0xCE)
  return true
end

-- dexw1: a tap / click on the memo (x, y in the 640 x 480 space): the list, the arrows, the tabs, AREA, Search and its rows
function M.touch(bag, u, x, y)
  local d = M.data(bag.f)
  local W = require("src.colosseum.field.GameWindows").get(bag.f)
  if not (d and W) then return false end
  u.memo = u.memo or { sel = 1, top = 1, turn = 0 }
  local m = u.memo
  if m.area then return require("src.colosseum.plus.dex.DexArea").touch(bag, u, x, y) end
  local E = W.doc.elements
  local function hit(e, pad)
    pad = pad or 0
    if type(e) == "number" then e = E[e] end
    return e and x >= e.x - pad and y >= e.y - pad and x < e.x + math.abs(e.w) + pad and y < e.y + math.abs(e.h) + pad
  end
  if m.search then
    local M6 = require("src.colosseum.field.Memo6")
    for k = 1, 5 do
      local v = M6.EL.VALUE[k]
      if k == 3 and hit(M6.EL.TYPE2) then m.search.row = 3; return M.key(bag, u, "e") end
      if v and hit(v) then m.search.row = k; return M.key(bag, u, x < E[v].x + E[v].w * 0.35 and "left" or "right") end
      if hit(M6.EL.LABEL[k], 4) then m.search.row = k; if k == 5 then return M.key(bag, u, "return") end; return true end
    end
    return true
  end
  if M.area() and hit(M.AREA_BTN, 4) then return M.key(bag, u, "return") end
  for k, el in pairs(M.TAB_LABEL) do if hit(el[2] and M.TAB_EL[el[2]] or k) or hit(k) then m.tab = el[2]; return true end end
  for _, id in ipairs({ M.UP, M.DOWN }) do
    for _, el in ipairs(W:elements(id)) do if el.e.w > 0 and el.e.h > 0 and hit(el.e, 6) then return M.key(bag, u, id == M.UP and "pageup" or "pagedown") end end
  end
  local rows = {}
  for _, el in ipairs(W:elements(M.ROWS_WIN)) do if el.e.w > 0 and el.e.h > 0 and el.e.x == 430 then rows[#rows + 1] = el.e end end
  table.sort(rows, function(a, b) return a.y < b.y end)
  for k, e in ipairs(rows) do
    if x >= e.x - 40 and y >= e.y and y < e.y + 27 then
      local i = m.top + k - 1
      if i == m.sel then return M.area() and M.key(bag, u, "return") or true end
      if (m.filter or d.list)[i] then m.sel = i; m.top = M.scroll(m.top, m.sel, #(m.filter or d.list)) end
      return true
    end
  end
  for i in pairs(require("src.colosseum.field.FieldPdaScreen").HIDE_TOP or {}) do if hit(i, 4) then return M.key(bag, u, "c") end end -- the bar's X Search
  if (x < 0 or x > 640 or y < 0 or y > 480) and not bag.padUp() then return M.key(bag, u, "escape") end
  return true
end

-- the battles' foes on the field: seen (the game appends a species when it meets it)
function M.install()
  if M.installed then return end
  local okA, BA = pcall(require, "src.colosseum.battle.BattleApp")
  if not (okA and BA and BA.update) then return end
  M.installed = true
  local oUp = BA.update
  BA.update = function(self, dt, ...)
    local r = oUp(self, dt, ...)
    if self.f and self.f.battleMode5 then return r end -- round 5: Battle Mode's teams are not the story's memo
    pcall(function()
      for _, mon in ipairs(self.b and self.b.sides and self.b.sides[2] and self.b.sides[2].active or {}) do
        if mon and mon.species then M.meet(mon.species, false) end
      end
      for _, mon in ipairs(self.b and self.b.sides and self.b.sides[1] and self.b.sides[1].party or {}) do
        if mon and mon.species and not M.isEgg(mon) then M.meet(mon.species, true) end -- dexw1: (not an egg)
      end
    end)
    if M.dirty then M.dirty = false; M.save() end -- dexw1: every new one is kept at once (was once a battle: a later foe's was lost if the game closed)
    return r
  end
end

return M
