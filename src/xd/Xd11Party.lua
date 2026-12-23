-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE POKeMON (PARTY) SCREEN FROM pocket_menu's OWN ART (round 11).
--
-- The art (pocket_menu.fsys, imported as read into xd_ui4/pocket_menu by XdUiImport):
--   uv_pkm_panel_00 the brushed-metal member panels (the big one, the small one; their parts
--     found by their opaque bounds), _01 the same in Shadow purple, _04 the white frames
--     the selected member wears, _02 the HP strip.
-- The layout, measured on the game's own frame (Dolphin, kit xd11 dolphin/shots/m3.png;
-- RECONSTRUCTED from the frame - the screen's REL code is not read): members 1 and 2 on
-- big panels at the left, 3 to 6 on small panels at the right, the prompt window under them
-- ("Choose a POKeMON." - pocket_menu text 15041 from the cache) and a CANCEL capsule. The
-- faces are poke_face's (XdBattleHud.face), the text the disc font.

local M = {}
M.PROMPT_SCALE = 1.0 -- xd43m: the party's prompt ("Choose a POKeMON." / "Do what with X?") is the message font at its own size (Dolphin a43c f321: 1.19 x round 11's 0.9)

M.BIG = { { 41, 70, 237, 111 }, { 41, 239, 237, 105 } }
M.BIG = { { 22, 70, 252, 111 }, { 22, 239, 252, 105 } } -- xd43m: Dolphin a43c f201: the big panels from x 22, 252 wide
M.NAME_FONT, M.NAME_SCALE, M.NUM_SCALE, M.LV_SCALE, M.HP_LABEL = 1, 1.0, 1.0, 0.9, 0.75 -- xd43m: name / level number / HP in the narrow font 1 (RECONSTRUCTED scales, by eye on f201)
M.SMALL = { { 283, 55, 327, 58 }, { 283, 137, 327, 58 }, { 283, 220, 327, 58 }, { 283, 302, 327, 58 } }
M.PROMPT = { 35, 371, 268, 69 }
M.CANCEL = { 445, 395, 134, 34 }
M.SUBWIN = { 381, 301, 219, 139 } -- xd12: the action window (the game's frame m4)

-- the boxes (pure): member slot k (1..6) -> { x, y, w, h, big }
function M.slot(k)
  if k <= 2 then local b = M.BIG[k]; return { b[1], b[2], b[3], b[4], true } end
  local b = M.SMALL[k - 2]
  return b and { b[1], b[2], b[3], b[4], false } or nil
end

local function ui4(f)
  if f._ui4 == nil then
    local ok, v = pcall(f.cache.loadLua, f.cache, require("src.xd.XdUiImport").PATH)
    f._ui4 = ok and type(v) == "table" and v or false
  end
  return f._ui4 or nil
end

function M.pic(ui, name)
  ui.p11 = ui.p11 or {}
  if ui.p11[name] ~= nil then return ui.p11[name] or nil end
  local doc = ui4(ui.f)
  local rel = doc and doc.pocket_menu and doc.pocket_menu[name]
  local s = rel and ui.f.cache:read(rel)
  local ok, rgba, w, h = false, nil, nil, nil
  if s then ok, rgba, w, h = pcall(require("src.xd.XdGtx").decode, s) end
  if not (ok and rgba) then ui.p11[name] = false; return nil end
  local data = love.image.newImageData(w, h, "rgba8", rgba)
  local p = { data = data, img = love.graphics.newImage(data), w = w, h = h }
  -- its parts, largest first by area
  local Mn = require("src.xd.Xd10Menu")
  p.parts = Mn.parts(w, h, function(x, y) local _, _, _, a = data:getPixel(x, y); return a end, 200)
  table.sort(p.parts, function(a, b) return (a[2] < b[2]) end) -- top part (the big one) first
  ui.p11[name] = p
  return p
end

local function drawPart(p, k, x, y, w, h)
  local b = p and p.parts[k]
  if not b then return false end
  p.q = p.q or {}
  p.q[k] = p.q[k] or love.graphics.newQuad(b[1], b[2], b[3] - b[1], b[4] - b[2], p.w, p.h)
  love.graphics.draw(p.img, p.q[k], x, y, 0, w / (b[3] - b[1]), h / (b[4] - b[2]))
  return true
end

function M.draw(ui, bag, L, age)
  local panel = M.pic(ui, "uv_pkm_panel_00")
  if not panel or #panel.parts < 2 then return false end
  local shadowP = M.pic(ui, "uv_pkm_panel_01")
  local frame = M.pic(ui, "uv_pkm_panel_04")
  local g = love.graphics
  local u = bag.ui
  local vx, vy, vw, vh = L.view.x, L.view.y, L.view.w, L.view.h
  local s = math.min(vw / 640, vh / 480)
  local ox, oy = vx + (vw - 640 * s) / 2, vy + (vh - 480 * s) / 2
  local slide = require("src.xd.Xd10Menu").slide(age, 0.25) -- xd13: the panels slide in from their sides (the game's frame m2 shows them on the way)
  local function R(b) local dx = (b[1] < 200 and -300 or 360) * slide; return ox + (b[1] + dx) * s, oy + b[2] * s, b[3] * s, b[4] * s end
  local party = bag:party()
  local fake = { f = ui.f, _faces8 = ui.faces11 }
  ui.faces11 = fake._faces8 or {}
  fake._faces8 = ui.faces11
  local function text(t, x, y, sc, col, font) ui.g:text(font or 0, t, x, y, { scale = sc * s, color = col or { 1, 1, 1, 1 }, shadow = { 0, 0, 0, 0.6 } }) end -- xd43m: + font
  local NF, NS = M.NAME_FONT, M.NAME_SCALE -- xd43m
  for k = 1, 6 do
    local b = M.slot(k)
    local x, y, w, h = R(b)
    local m = party[k]
    local p = (m and m.shadow and not m.purified and shadowP) or panel
    g.setColor(0, 0, 0, 1) -- the panel's round window is black where no face shows
    g.circle("fill", x + (b[5] and 32 or 28) * s, y + (b[5] and 57 or 29) * s, (b[5] and 22 or 19) * s)
    g.setColor(1, 1, 1, 1)
    drawPart(p, b[5] and 1 or 2, x, y, w, h)
    if k == u.sel and frame then drawPart(frame, b[5] and 1 or 2, x - 3 * s, y - 3 * s, w + 6 * s, h + 6 * s) end
    if m then
      local cx, cy, r = x + (b[5] and 32 or 28) * s, y + (b[5] and 57 or 29) * s, (b[5] and 21 or 18) * s
      local okF, img = pcall(require("src.xd.XdBattleHud").face, fake, m.species, m) -- xd38m: + the member (XD001's dark face)
      if okF and img then
        local iw = math.min(img:getWidth(), img:getHeight())
        if img:getWidth() == img:getHeight() and iw >= 84 then iw = iw / 2 end -- a square sheet of four faces: the first
        local q = g.newQuad(0, 0, iw, iw, img:getWidth(), img:getHeight())
        g.setColor(1, 1, 1, 1)
        g.draw(img, q, cx - r, cy - r, 0, 2 * r / iw, 2 * r / iw)
      end
      local tx = x + (b[5] and 62 or 62) * s
      text(tostring(m.name or "?"), tx, y + (b[5] and 12 or 6) * s, NS, nil, NF) -- xd43m
      do -- xd13: the gender mark after the name (the species' ratio; Xd11Summary.gender)
        local okD, d = pcall(require("src.xd.XdBattle").data, ui.f)
        local sp = okD and d and d.xd and d.xd.species and d.xd.species[m.species]
        local gm = require("src.xd.Xd11Summary").gender(sp and sp.r, m)
        if gm then text(gm == "m" and "♂" or "♀", tx + ui.g:textWidth(NF, tostring(m.name or "?")) * NS * s + 6 * s, y + (b[5] and 12 or 6) * s, 0.8, gm == "m" and { 0.3, 0.55, 1, 1 } or { 1, 0.45, 0.6, 1 }) end
      end
      text("Lv", tx, y + (b[5] and 36 or 30) * s, M.LV_SCALE) -- xd43m: "Lv" in font 0, the number in font 1 (Dolphin f201)
      text(tostring(m.level or "?"), tx + ui.g:textWidth(0, "Lv") * M.LV_SCALE * s + 4 * s, y + (b[5] and 35 or 29) * s, M.NUM_SCALE, nil, NF)
      -- the HP strip (green over dark), the numbers right
      local bx, by, bw, bh = tx, y + (b[5] and 62 or 46) * s, (b[5] and 156 or 140) * s, 7 * s
      if b[5] then
        text("HP", bx, by - 5 * s, M.HP_LABEL, { 0.9, 0.25, 0.15, 1 }) -- xd43m: Dolphin f201 HP mark ~1.25 x
        bx, bw = bx + 20 * s, bw - 20 * s
        g.setColor(0.05, 0.05, 0.05, 1); g.rectangle("fill", bx, by, bw, bh)
        local fr = (m.max and m.max > 0) and math.max(0, math.min(1, (m.hp or 0) / m.max)) or 0
        g.setColor(fr > 0.5 and 0.1 or fr > 0.2 and 0.95 or 0.95, fr > 0.5 and 0.85 or fr > 0.2 and 0.8 or 0.2, 0.15, 1)
        g.rectangle("fill", bx + 1, by + 1, (bw - 2) * fr, bh - 2)
        local hp = ("%d/ %d"):format(m.hp or 0, m.max or 0)
        text(hp, x + (b[3] - 18) * s - ui.g:textWidth(NF, hp) * M.NUM_SCALE * s, y + 78 * s, M.NUM_SCALE, nil, NF) -- xd43m
      else
        local hp = ("%d/ %d"):format(m.hp or 0, m.max or 0)
        text(hp, x + (b[3] - 16) * s - ui.g:textWidth(NF, hp) * M.NUM_SCALE * s, y + 28 * s, M.NUM_SCALE, nil, NF) -- xd43m
      end
    end
  end
  -- the prompt window and CANCEL (xd12: the action window instead of CANCEL while it is open)
  if u.bare38 then return true end -- xd38m: the panels only (behind the move-learn lines: the talk box covers the prompt, Dolphin l3)
  local px, py, pw, ph = R(M.PROMPT)
  g.setColor(0.35, 0.35, 0.37, 0.95); g.rectangle("fill", px, py, pw, ph, 8 * s, 8 * s)
  g.setColor(ui.col.body); g.rectangle("fill", px + 6 * s, py + 6 * s, pw - 12 * s, ph - 12 * s, 6 * s, 6 * s)
  local X12 = require("src.xd.Xd12Menu")
  local prompt = u.prompt or require("src.xd.Xd8Field").prompt(ui.f)
  if u.sub and party[u.sel] then prompt = { "Do what with", tostring(party[u.sel].name or "?") .. "?" } end
  if u.switch then prompt = X12.text(ui.f, "pocket_menu", 15043, "Move to where?") end
  if u.item20 then prompt = { "Do what with", "an item?" }; pcall(function() local X20 = require("src.xd.Xd20Menu"); prompt = X20.fmt(X20.pm(ui.f, 15044))[1] or prompt end) end -- xd20: 15044
  if u.msg20 then prompt = u.msg20 end -- xd20: the GIVE / TAKE line
  local psc = M.PROMPT_SCALE or 0.9 -- xd43m
  if type(prompt) == "table" then for i, l in ipairs(prompt) do text(l, px + 18 * s, py + (10 + (i - 1) * 24) * s, psc) end
  else text(prompt, px + 18 * s, py + 14 * s, psc) end
  if u.item20 or u.sub then -- xd20: the windows' own elements (0x4F SUMMARY / SWITCH / ITEM / CANCEL, 0x5D GIVE / TAKE / CANCEL)
    local okW = pcall(function()
      local X20 = require("src.xd.Xd20Menu")
      local E = u.item20 and X20.EL.ITEM or X20.EL.ACTION
      local labels = {}
      for i, id in ipairs(E.texts) do labels[i] = X20.label(ui.f, id) or X12.text(ui.f, "pocket_menu", id, X12.SUB[i] or "?") end
      X20.rowsWindow(ui, E, labels, (u.item20 or u.sub).sel, ox, oy, s, u.item20 or u.sub) -- xd20 (r21 menus): + the state for the window from its own data
    end)
    if okW then return true end
  end
  if u.sub then
    local sx, sy, sw, sh = R(M.SUBWIN)
    g.setColor(0.35, 0.35, 0.37, 0.95); g.rectangle("fill", sx, sy, sw, sh, 10 * s, 10 * s)
    g.setColor(ui.col.body); g.rectangle("fill", sx + 7 * s, sy + 7 * s, sw - 14 * s, sh - 14 * s, 8 * s, 8 * s)
    local ids = { 15011, 15012, nil, 15006 }
    for i, e in ipairs(X12.SUB) do
      local ry = sy + (12 + (i - 1) * 30) * s
      if i == u.sub.sel then
        g.setColor(0.85, 0.85, 0.85, 1); g.setLineWidth(1.5 * s); g.rectangle("line", sx + 24 * s, ry, sw - 48 * s, 25 * s, 12 * s, 12 * s); g.setLineWidth(1)
        require("src.xd.Xd10Menu").cursor(ui, sx + 27 * s, ry + 3 * s, 19 * s)
      end
      text(ids[i] and X12.text(ui.f, "pocket_menu", ids[i], e) or e, sx + 46 * s, ry + 1 * s, 0.95)
    end
    return true
  end
  local m10 = require("src.xd.Xd10Menu").get(ui)
  if m10 then
    local cx, cy, cw, chh = R(M.CANCEL)
    g.setColor(1, 1, 1, 1)
    require("src.xd.Xd10Menu").capsule(m10, (u.sel or 1) > #party and "SEL" or "ROW", cx, cy, cw, chh)
    local lbl = bag:common(require("src.colosseum.field.FieldBag").TEXT.CANCEL, "CANCEL")
    text(lbl, cx + (cw - ui.g:textWidth(0, lbl) * 0.8 * s) / 2, cy + 6 * s, 0.8)
  end
  return true
end

-- the touch rows (FieldBag.rects' shape): the members' panels, then CANCEL
function M.rects(bag, L)
  local vx, vy, vw, vh = L.view.x, L.view.y, L.view.w, L.view.h
  local s = math.min(vw / 640, vh / 480)
  local ox, oy = vx + (vw - 640 * s) / 2, vy + (vh - 480 * s) / 2
  local rows = {}
  local n = #bag:party()
  for k = 1, n do local b = M.slot(k); if b then rows[#rows + 1] = { i = k, x = ox + b[1] * s, y = oy + b[2] * s, w = b[3] * s, h = b[4] * s } end end
  local c = M.CANCEL
  rows[#rows + 1] = { i = n + 1, x = ox + c[1] * s, y = oy + c[2] * s, w = c[3] * s, h = c[4] * s }
  return { panel = { x = ox + 35 * s, y = oy + 50 * s, w = 580 * s, h = 400 * s }, rows = rows, tabs = {}, lh = 40 * s }
end

return M
