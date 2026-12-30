-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE SUMMARY (round 11): four pages as the game shows them - POKeMON INFO,
-- STATUS, MOVES, RIBBONS (the Dolphin reference, kit xd11 dolphin/shots/u1-u4.png).
--
-- From the disc (the player's cache): the page titles are uv_pkm_status_00's own word
-- pictures (pocket_menu art: its four widest parts in the lower left, top to bottom MOVES,
-- STATUS, INFO, RIBBONS), the type names the battle data's, the moves' names and PP the
-- move table's, the stats from the species' base stats (Gen 3 formula, individual values
-- and effort 0, no nature - RECONSTRUCTED), the face poke_face's (in place of the 3D model).
-- The places, colours and stripes are measured on the reference frames - RECONSTRUCTED
-- (the screen's code is not read). Left / right turn the page; A / B close it.

local M = {}

M.PAGES = 4
M.ORDER = { 3, 2, 1, 4 } -- page k (INFO, STATUS, MOVES, RIBBONS) -> the title part (top-down order in the atlas)
M.RIGHT = { x = 327, w = 293, rows = { 119, 161, 203, 245, 287 }, h = 27 }

-- Gen 3 stats at a level from base stats (pure; IV / EV 0, neutral nature)
function M.stats(base, level)
  if not base then return nil end
  local out = { math.floor(2 * base[1] * level / 100) + level + 10 }
  for i = 2, 6 do out[i] = math.floor(2 * base[i] * level / 100) + 5 end
  return out
end

-- the four titles' boxes in uv_pkm_status_00 (its letters are apart, so not found as parts):
-- measured on the picture as decoded (MOVES, STATUS, INFO, RIBBONS)
M.TITLE_BOXES = { { 3, 262, 241, 290 }, { 3, 290, 251, 318 }, { 3, 318, 210, 346 }, { 3, 346, 267, 374 } }
local function titles(ui)
  local p = require("src.xd.Xd11Party").pic(ui, "uv_pkm_status_00")
  if not p then return nil end
  if not p.titles11 then p.titles11 = M.TITLE_BOXES end
  return p
end

-- the EXP for a level (pure; Gen 3's six growth groups, the species row's +0x00)
function M.expAt(group, n)
  n = math.max(1, n or 1)
  local n3 = n * n * n
  if group == 1 then
    if n <= 50 then return math.floor(n3 * (100 - n) / 50) elseif n <= 68 then return math.floor(n3 * (150 - n) / 100)
    elseif n <= 98 then return math.floor(n3 * math.floor((1911 - 10 * n) / 3) / 500) end
    return math.floor(n3 * (160 - n) / 100)
  elseif group == 2 then
    if n <= 15 then return math.floor(n3 * (math.floor((n + 1) / 3) + 24) / 50) elseif n <= 36 then return math.floor(n3 * (n + 14) / 50) end
    return math.floor(n3 * (math.floor(n / 2) + 32) / 50)
  elseif group == 3 then return math.max(0, math.floor(6 * n3 / 5 - 15 * n * n + 100 * n - 140))
  elseif group == 4 then return math.floor(4 * n3 / 5)
  elseif group == 5 then return math.floor(5 * n3 / 4) end
  return n3
end
-- the gender (pure): the species' ratio (+0x02: 255 none, 254 female, 0 male); others: the
-- member's own when kept, else male (RECONSTRUCTED: the personality value is not kept)
function M.gender(ratio, m)
  if ratio == 255 then return nil end -- xd38m: a genderless species never shows a mark (Dolphin: LUGIA), whatever was rolled
  if m and m.gender then return m.gender end
  if ratio == 255 or ratio == nil then return nil end
  if ratio == 254 then return "f" end
  return "m"
end
-- a type's tag from fight_common's uv_icn_type_big_00 (two columns of nine, measured on it)
M.TAG_CELL = { [0] = { 0, 6 }, { 0, 4 }, { 0, 8 }, { 1, 7 }, { 0, 2 }, { 1, 2 }, { 0, 7 }, { 1, 1 }, { 1, 3 }, { 1, 8 },
  { 0, 3 }, { 0, 1 }, { 0, 0 }, { 1, 4 }, { 1, 0 }, { 1, 6 }, { 1, 5 }, { 0, 5 } }
function M.typeTag(ui, t, x, y, w, h)
  ui.tags12 = ui.tags12 or (function()
    local ok, doc = pcall(ui.f.cache.loadLua, ui.f.cache, require("src.xd.XdUiImport").PATH)
    local rel = ok and doc and doc.fight_common and doc.fight_common.uv_icn_type_big_00
    local raw = rel and ui.f.cache:read(rel)
    local okD, rgba, pw, ph = false, nil, nil, nil
    if raw then okD, rgba, pw, ph = pcall(require("src.xd.XdGtx").decode, raw) end
    if not (okD and rgba) then return false end
    return { img = love.graphics.newImage(love.image.newImageData(pw, ph, "rgba8", rgba)), w = pw, h = ph }
  end)()
  local p = ui.tags12
  local c = M.TAG_CELL[t]
  if not (p and c) then return false end
  local cw, ch = p.w / 2, 20
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(p.img, love.graphics.newQuad(c[1] * cw, c[2] * ch, cw, ch, p.w, p.h), x, y, 0, w / cw, h / ch)
  return true
end

-- xd13: THE LIVE MODEL in the picture window. Colosseum's summary viewer (FieldSummary17: the
-- species' .pkx model posed with its idle and framed from its bounding box - fov 35, the eye
-- at (1, centre y, d), d = 0.8 x size / tan 17.5 deg - drawn into a canvas) fed with XD's
-- data: the species -> pkx_ archive table and the .pkx's idle row (row 0's first part) from
-- xd_battle4. RECONSTRUCTED: XD's own viewer numbers are not read (Colosseum's defaults).
function M.modelView(bag, m)
  local S = require("src.colosseum.field.FieldSummary17")
  local f = bag.f
  local okD, d = pcall(require("src.xd.XdBattle").data, f)
  local pk = okD and d and d.pkx
  if not (pk and pk.species) then return nil end
  local dark28 = require("src.xd.Xd28Dark").archive(pk, m) -- xd28s: an unpurified Shadow LUGIA = row 0x1A1 (pkx_darklugia)
  local key = tostring(m.species) .. (dark28 and "d" or "")
  local st = bag._sum13
  if st and st.key == key then return st end
  local archive = dark28 or pk.species[m.species]
  local rec = S.record(f, archive)
  st = { key = key, archive = archive, rec = rec, frame = 0, t = love.timer.getTime() }
  bag._sum13 = st
  if not rec then return st end
  local A = require("src.colosseum.field.FieldActor")
  local okm, model = pcall(A.model, f, rec)
  if not (okm and model and model.mesh) then return st end
  st.model = model
  local info = pk.models and pk.models[archive]
  local r0 = info and info.mot and info.mot[0]
  local idle = r0 and r0.a and r0.a[1]
  st.clipIx = (idle and model.anims and idle + 1 <= #model.anims.clips) and idle + 1 or A.roleClip(model, nil, "idle")
  st.clip = A.clip(model, st.clipIx)
  st.cam = S.frame({ view = { rotX = math.rad(-5), rotY = math.rad(15) }, models = {} }, rec, m.species, S.RT_W / S.RT_H)
  return st
end
-- xdnat17: the record page / grid / PC / evo viewers are the game's ONE viewer object (window inst +0xC8; its turn vector
-- 0x801123E4 is Xd38Summary.TURN) - framed like the summary (Xd38Summary.modelView: the posed box, the viewer's turn and
-- zoom; the old rest-box fit put CARVANHA high and DEWGONG out of the box). A box wider than WIDE x its height (the record
-- page's 269 x 127) renders into a centred WIDE x h canvas (the model is fitted on its height - nothing is lost) so the
-- Shadow aura gathers round the model as Dolphin s11's SPHEAL / VULPIX, not across the whole frame. XDNAT17=0 = before.
M.NAT17 = os.getenv("XDNAT17") ~= "0" -- xdnat17
M.WIDE = 1.45 -- xdnat17: RECONSTRUCTED (the posed fit keeps a model's width inside ~1.25 x its box height)
M.FRAME17 = "first" -- xdnat17: Xd38Summary.FRAME_BOX for this viewer (not "rest" / "minpose" -> the posed box at POSE_FRAME or 0)
M.NEAR_K = 0.6 -- xdnat17: RECONSTRUCTED (the eye stays >= 0.6 x its distance from a deep model's near face)
M.PAGE_FRONT = 0.35 -- xdnat17: RECONSTRUCTED: the record page's wisps in front of the model are sparse (Dolphin s11: SPHEAL's face clear)
-- xdnat17: THE VIEWER'S CAMERA FIT (0x80113E2C .. 0x80114094 + its draw 0x80114220): dist = 0.8 x max(box w, box h) / class
-- scale / tan(35 / 2) x the species' scale (0x80234578, 1 by default) / the viewer's zoom (+0x7C: 0x801123C0; the record page
-- 0x800502A0 passes r2-0x79C8 = 0.85); projection fovy 35 at aspect 4/3 into a VIEWPORT THAT COVERS the element's rect
-- (r13-0x4D94 clear: w >= h -> height = w x 3/4, else width = h x 4/3, centred, scissored to the rect) - so a wide box (the
-- record page's 269 x 127) shows the middle of a 269 x 202 frame and the model is ~1.6x larger than a height fit (Dolphin s11:
-- SPHEAL / VULPIX ~85 % of the box's height). The port: the same fit (Xd38Summary.modelView) with the frustum narrowed to
-- the rect's share of the cover viewport, the eye pulled back by 1 / zoom. vz = the viewer's zoom (nil = 1).
function M.coverFov(fovy, w, h) -- xdnat17 (pure): the vertical fov the rect sees of the 4:3 cover viewport
  local vh = math.max(h, w * 0.75)
  return 2 * math.atan(math.tan(fovy / 2) * h / vh)
end
function M.drawModel(bag, m, x, y, w, h, vz)
  local S = require("src.colosseum.field.FieldSummary17")
  local w0, h0 = w, h -- xdnat17: the element's own rect (the cover viewport is fitted on it)
  if M.NAT17 and w > h * M.WIDE then x = x + (w - h * M.WIDE) / 2; w = h * M.WIDE end -- xdnat17: centred sub-box
  local ok, st
  if M.NAT17 then -- xdnat17: the summary viewer's fit, on the box at the clip's FIRST frame (the game measures it once, at load:
    -- 0x80113EF0 poses frame 0, 0x80113F20 0x801A120C the extents; Xd38's "minpose" pick let DEWGONG's rear-up overflow the box)
    local X38 = require("src.xd.Xd38Summary")
    local fb = X38.FRAME_BOX
    X38.FRAME_BOX = M.FRAME17
    if not (bag._view17 and bag._view17.f == bag.f) then bag._view17 = { f = bag.f } end -- its own cache slot (a PC bag may also hold the summary's _sum38)
    ok, st = pcall(X38.modelView, bag._view17, m, w, h)
    X38.FRAME_BOX = fb
  end
  if not (ok and st and st.model and st.cam) then ok, st = pcall(M.modelView, bag, m) end
  if not (ok and st and st.model and st.cam) then return false end
  st.cam.aspect = math.max(32, math.floor(w)) / math.max(32, math.floor(h)) -- coordfix: projection matches the canvas (the Shadow Monitor page's wide 269x127 box stretched models sideways)
  local cam17 = st.cam -- xdnat17: the cover viewport + the viewer's zoom on a copy (the cached fit stays as built)
  if M.NAT17 and st.near17 == nil then -- xdnat17: the posed model's near face (a model long along z, DEWGONG, reached past the lens)
    st.near17 = false
    pcall(function()
      local mn, mx = require("src.colosseum.plus.legends.LegendSummary").posedBounds(st.model.mesh, st.clip, 0)
      if mn and mx then st.near17 = mx[3] - cam17.target[3] end
    end)
  end
  if M.NAT17 then
    local c = setmetatable({}, { __index = cam17 })
    c.fovy = M.coverFov(cam17.fovy, w0, h0)
    local z = (vz and vz > 0) and vz or 1
    local near = st.near17 or 0 -- xdnat17: RECONSTRUCTED guard: keep the near face at least NEAR_K of the way from the eye
    if cam17.dist and cam17.dist > 0 and near > (1 - M.NEAR_K) * cam17.dist / z then z = z * ((1 - M.NEAR_K) * cam17.dist / z) / near end
    if z ~= 1 then
      c.eye = { cam17.eye[1], cam17.eye[2], cam17.target[3] + (cam17.eye[3] - cam17.target[3]) / z }
      c.dist = cam17.dist / z
    end
    st.cam = c
  end -- xdnat17
  local okr, cv = pcall(S.render, st, math.max(32, math.floor(w)), math.max(32, math.floor(h)))
  st.cam = cam17 -- xdnat17
  if not (okr and cv) then return false end
  local S3 = require("src.xd.XdShadow3") -- xdnat17
  if M.NAT17 and S3.ON and m.shadow and not m.purified then -- xdnat17: XD's own aura (blue-violet wisps over and round the model, Dolphin s11), not Colosseum's dark halo
    local gw, gh = love.graphics.getDimensions()
    local s17 = math.min(gw / 640, gh / 480)
    pcall(S3.aura, cv, x, y, cv:getWidth(), cv:getHeight(), 1, s17, false)
    love.graphics.setColor(1, 1, 1, 1); love.graphics.draw(cv, x, y)
    pcall(S3.aura, cv, x, y, cv:getWidth(), cv:getHeight(), vz and M.PAGE_FRONT or 1, s17, true) -- xdnat17: the record page (vz given) lighter in front
    M.stats28 = M.stats28 or { models = 0 }; M.stats28.models = M.stats28.models + 1; M.stats28.last = st.archive; M.stats28.aura17 = (M.stats28.aura17 or 0) + 1
    return true
  end -- xdnat17
  if m.shadow and not m.purified then pcall(require("src.colosseum.field.Field20").aura, cv, { x = x, y = y, w = cv:getWidth(), h = cv:getHeight() }, cv:getWidth(), cv:getHeight(), m) end -- xd20 (r28 menus): a Shadow member's aura round its model (Colosseum's summary rule, Field20)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(cv, x, y)
  M.stats28 = M.stats28 or { models = 0 }; M.stats28.models = M.stats28.models + 1; M.stats28.last = st.archive -- xd20 (r28 menus)
  return true
end

function M.draw(ui, bag, L)
  do local X38 = require("src.xd.Xd38Summary"); if X38.ON then local ok38, d38 = pcall(X38.draw, ui, bag, L); if ok38 and d38 then return true end end end -- xd38m: the summary from its own windows (0x5E + the page window)
  local u = bag.ui
  local f = ui.f
  local g = love.graphics
  local vx, vy, vw, vh = L.view.x, L.view.y, L.view.w, L.view.h
  local s = math.min(vw / 640, vh / 480)
  local ox, oy = vx + (vw - 640 * s) / 2, vy + (vh - 480 * s) / 2
  local function X(v) return ox + v * s end
  local function Y(v) return oy + v * s end
  local function say(t, x, y, sc, col) sc = sc * 1.22; ui.g:text(0, tostring(t), X(x), Y(y), { scale = sc * s, color = col or { 1, 1, 1, 1 } }) end -- xd12: the game's text is a size larger
  local function sayR(t, x, y, sc, col) t = tostring(t); sc = sc * 1.22; ui.g:text(0, t, X(x) - ui.g:textWidth(0, t) * sc * s, Y(y), { scale = sc * s, color = col or { 1, 1, 1, 1 } }) end
  local party = u.party20 or bag:party() -- xd20: a PC box member through a one-member list (Xd20MenuPc)
  local m = party[u.mon or 1]
  if not m then return false end
  u.page = u.page or 1
  local X20 = require("src.xd.Xd20Menu")
  if not u.ensured20 then u.ensured20 = true; if X20.ensure(f, m, nil, f.rec and f.rec.archive) and f.scripts and f.scripts.state then f.scripts.state.dirty = true end end -- xd20: the member's own IVs / nature / met data (0x801413A4)
  -- the striped red ground
  g.setColor(0.45, 0.05, 0.05, 1); g.rectangle("fill", vx, vy, vw, vh) -- xd12: the whole screen, as the game
  g.setColor(0.32, 0.02, 0.02, 1)
  for yy = 0, vh, 4 * s do g.rectangle("fill", vx, vy + yy, vw, 2 * s) end
  -- the title, the page numbers, CANCEL
  local tp = titles(ui)
  local tb = tp and tp.titles11[M.ORDER[u.page]]
  if tb then
    g.setColor(1, 1, 1, 1)
    local k = 24 * s / (tb[4] - tb[2])
    g.draw(tp.img, g.newQuad(tb[1], tb[2], tb[3] - tb[1], tb[4] - tb[2], tp.w, tp.h), X(74), Y(46), 0, k, k)
  end
  for k = 1, 4 do say(k, 346 + (k - 1) * 30, 42, 1.0, k == u.page and { 1, 1, 1, 1 } or { 0.55, 0.55, 0.55, 1 }) end
  local m10 = require("src.xd.Xd10Menu").get(ui)
  if m10 then g.setColor(1, 1, 1, 1); require("src.xd.Xd10Menu").capsule(m10, "ROW", X(478), Y(60), 130 * s, 24 * s) end
  require("src.xd.Xd10Menu").glyph(ui, "B", X(486), Y(63), 18 * s) -- xd13: the game's B button
  say("CANCEL", 508, 61, 0.75)
  if u.page == 3 then -- xd13: A INFO over the CANCEL (the game's moves page)
    if m10 then g.setColor(1, 1, 1, 1); require("src.xd.Xd10Menu").capsule(m10, "ROW", X(478), Y(34), 130 * s, 24 * s) end
    require("src.xd.Xd10Menu").glyph(ui, "A", X(486), Y(37), 18 * s)
    say(u.learn35 and require("src.xd.Xd20Menu").flat(require("src.xd.Xd20Menu").pm(f, 15419) or "SET") or "INFO", 508, 35, 0.75) -- xd35: the move-replace screen's A SET
  end
  do -- xd13: the left column of the markings (circle, square, triangle, heart) beside the picture
    g.setColor(0.07, 0.07, 0.07, 0.95); g.rectangle("fill", X(36), Y(120), 18 * s, 187 * s, 6 * s, 6 * s)
    g.setColor(0.55, 0.55, 0.55, 1)
    local cx = X(45)
    g.circle("fill", cx, Y(228), 5 * s)
    g.rectangle("fill", cx - 5 * s, Y(243), 10 * s, 10 * s)
    g.polygon("fill", cx, Y(259), cx - 6 * s, Y(270), cx + 6 * s, Y(270))
    g.circle("fill", cx - 2.6 * s, Y(280), 3 * s); g.circle("fill", cx + 2.6 * s, Y(280), 3 * s)
    g.polygon("fill", cx - 5.4 * s, Y(281), cx + 5.4 * s, Y(281), cx, Y(288))
  end
  -- the left: Lv and name over the picture window (the face in place of the model)
  g.setColor(0.12, 0.12, 0.12, 0.95); g.rectangle("fill", X(40), Y(83), 280 * s, 30 * s, 12 * s, 12 * s)
  say("Lv" .. tostring(m.level or "?"), 86, 88, 0.72, { 1, 0.75, 0.2, 1 })
  say(m.name or "?", 130, 88, 0.72)
  local sp = (function() local okS, dS = pcall(require("src.xd.XdBattle").data, f); return okS and dS and dS.xd and dS.xd.species and dS.xd.species[m.species] end)() -- xd20: the species row (was read before it was set: the mark only showed for kept genders)
  local gm = M.gender(sp and sp.r, m) -- xd12: the gender mark
  if gm then say(gm == "m" and "♂" or "♀", 290, 88, 0.72, gm == "m" and { 0.3, 0.55, 1, 1 } or { 1, 0.45, 0.6, 1 }) end
  g.setColor(0.25, 0.25, 0.25, 1); g.rectangle("fill", X(56), Y(120), 240 * s, 187 * s, 6 * s, 6 * s)
  local okF, img = pcall(require("src.xd.XdBattleHud").face, { f = f, _faces8 = ui.faces11 or {} }, m.species, m) -- xd38m
  if M.drawModel(bag, m, X(56), Y(120), 240 * s, 187 * s) then okF = false end -- xd13: the live model; the face only without it
  if okF and img then
    local side = math.min(img:getWidth(), img:getHeight())
    if img:getWidth() == img:getHeight() and side >= 84 then side = side / 2 end
    g.setColor(1, 1, 1, 1)
    g.draw(img, g.newQuad(0, 0, side, side, img:getWidth(), img:getHeight()), X(116), Y(153), 0, 120 * s / side, 120 * s / side)
  end
  -- the right: the page's rows (orange labels in dark capsules, white values)
  local R = M.RIGHT
  local function row(i, label, value, valueRight)
    local y = R.rows[i]
    g.setColor(0.1, 0.1, 0.1, 0.92); g.rectangle("fill", X(R.x), Y(y), R.w * s, R.h * s, 6 * s, 6 * s)
    if label then say(label, R.x + 14, y + 4, 0.75, { 1, 0.65, 0.1, 1 }) end
    if value then if valueRight then sayR(value, R.x + R.w - 16, y + 4, 0.75) else say(value, R.x + 110, y + 4, 0.75) end end
  end
  local okD, d = pcall(require("src.xd.XdBattle").data, f)
  local sp = okD and d and d.xd and d.xd.species and d.xd.species[m.species]
  if u.page == 1 then
    local typeName = ""
    local types = d and d.b18 and d.b18.types
    if sp and sp.t and types then
      local tr = types[sp.t[1]] or types[sp.t[1] + 1]
      local nm = tr and tr.name and d.common and d.common[tr.name]
      typeName = nm and (nm:gsub("[%z\1-\31]", "")) or ""
    end
    local St = require("src.xd.XdState")
    row(1, "NAME", m.name or "?")
    row(2, "TYPE", nil)
    if sp and sp.t then -- xd12: the type tags (fight_common's uv_icn_type_big_00)
      M.typeTag(ui, sp.t[1], X(R.x + 110), Y(R.rows[2] + 5), 70 * s, 18 * s)
      if sp.t[2] ~= sp.t[1] then M.typeTag(ui, sp.t[2], X(R.x + 186), Y(R.rows[2] + 5), 70 * s, 18 * s) end
    end
    local me = St.playerName(f.scripts and f.scripts.state or St.get(), f.cache) or ""
    local otName, otId = require("src.colosseum.PlayerName").trainer(m, me) -- myname2: a gift's / a traded POKeMON's own trainer
    row(3, "OT", otName or me)
    row(4, "ID No.", otName and (otId or "?????") or tostring((f.scripts and f.scripts.state and f.scripts.state.trainerId) or ""))
    row(5, "ITEM", nil)
    do -- xd20: the held item's name (or pocket_menu 15386 None)
      local sh = bag.shop and bag:shop()
      local name = (m.item and m.item ~= 0 and sh and sh:itemName(m.item)) or X20.flat(X20.pm(f, 15386) or "None")
      say(name, R.x + 110, R.rows[5] + 4, 0.75)
    end
    -- xd12: the trainer memo: the nature (common 3201 + nature)
    g.setColor(0.08, 0.08, 0.08, 0.92); g.rectangle("fill", X(20), Y(340), 380 * s, 72 * s, 8 * s, 8 * s)
    say("TRAINER MEMO", 50, 330, 0.62)
    local okMemo, memo = pcall(X20.memo, f, m) -- xd20: the game's memo lines (0x80035088: nature + met level, the met place; a Shadow POKeMON's heart line)
    if okMemo and memo and #memo > 0 then
      for i, l in ipairs(memo) do say(l, 34, 352 + (i - 1) * 22, 0.78) end
    else
      local nat = m.nature and d and d.common and d.common[3201 + m.nature]
      if nat then nat = nat:gsub("[%z\1-\31]", ""); say(nat, 34, 354, 0.85); say("nature.", 34 + ui.g:textWidth(0, nat) * 0.85 + 8, 354, 0.85, { 1, 0.65, 0.1, 1 }) end
    end
  elseif u.page == 2 then
    local st = M.stats(sp and sp.b, m.level or 1) or {}
    do -- xd20: the member's own IVs / EVs / nature (Battle20.statsFor)
      local okR, real = pcall(X20.statsOf, f, m)
      if okR and real then st = { real.hp, real.atk, real.def, real.spa, real.spd, real.spe } end
    end
    row(1, nil, ("%d/ %d"):format(m.hp or 0, m.max or 0), true)
    local names = { "ATTACK", "DEFENSE", "SP. ATK", "SP. DEF", "SPEED" }
    for i = 1, 5 do local l = X20.label(f, 15065 + i); if l then names[i] = l end end -- xd20: pocket_menu 15066..15070
    local order = { 2, 3, 4, 5, 6 } -- the base stats' order (XD's species rows): HP, Atk, Def, SpA, SpD, Speed
    for i = 1, 5 do
      local y = R.rows[1] + 34 + (i - 1) * 34
      g.setColor(0.1, 0.1, 0.1, 0.92); g.rectangle("fill", X(R.x), Y(y), R.w * s, R.h * s, 6 * s, 6 * s)
      say(names[i], R.x + 14, y + 4, 0.75, { 1, 0.65, 0.1, 1 })
      sayR(st[order[i]] or "-", R.x + R.w - 16, y + 4, 0.75)
    end
    -- xd12: EXP (the growth group's table at the level; the member's own points are not kept),
    -- the ability (common 3100 + id) and its description (3300 + id)
    local lv = m.level or 1
    local e0, e1 = M.expAt(sp and sp.g, lv), M.expAt(sp and sp.g, lv + 1)
    local have = m.exp or e0
    g.setColor(0.08, 0.08, 0.08, 0.92); g.rectangle("fill", X(54), Y(318), 260 * s, 40 * s, 6 * s, 6 * s)
    say("EXP.POINTS", 70, 320, 0.72, { 1, 0.65, 0.1, 1 }); sayR(have, 300, 320, 0.72)
    say("NEXT LV.", 70, 338, 0.72, { 1, 0.65, 0.1, 1 }); sayR(math.max(0, e1 - have), 300, 338, 0.72)
    say("EXP", 366, 362, 0.72)
    g.setColor(0.25, 0.25, 0.25, 1); g.rectangle("fill", X(420), Y(366), 190 * s, 8 * s)
    g.setColor(0.2, 0.45, 0.95, 1); g.rectangle("fill", X(420), Y(366), 190 * s * math.max(0, math.min(1, (have - e0) / math.max(1, e1 - e0))), 8 * s)
    local ab = sp and sp.a and sp.a[1]
    if ab and ab > 0 and d and d.common then
      local an, ad = d.common[3100 + ab], d.common[3300 + ab]
      g.setColor(0.08, 0.08, 0.08, 0.92); g.rectangle("fill", X(20), Y(384), 380 * s, 40 * s, 6 * s, 6 * s)
      if an then say((an:gsub("[%z\1-\31]", "")), 50, 376, 0.75) end
      if ad then say((ad:gsub("[%z\1-\31]", " ")), 34, 400, 0.8) end
    end
  elseif u.page == 3 and u.learn35 then pcall(require("src.xd.Xd35Learn").movesPage, ui, bag, u, X, Y, s, say, sayR) -- xd35: the move-replace screen (five rows, the description, the chart)
  elseif u.page == 3 then
    local ids = require("src.xd.Xd10Field").ids(m)
    for i = 1, 4 do
      local id = ids[i]
      local y = R.rows[1] + (i - 1) * 44
      g.setColor(0.1, 0.1, 0.1, 0.92); g.rectangle("fill", X(R.x), Y(y), R.w * s, 40 * s, 6 * s, 6 * s)
      if id then
        local mv = okD and d and d.battle and d.battle.moves and d.battle.moves[id]
        if mv and mv.type then M.typeTag(ui, mv.type, X(R.x + 6), Y(y + 4), 64 * s, 16 * s) end -- xd12
        say(require("src.xd.Xd10Field").moveName(f, id), R.x + 76, y + 2, 0.75)
        local pp = mv and (mv.pp or mv.p)
        if pp then sayR(("%d/ %d"):format(pp, pp), R.x + R.w - 16, y + 20, 0.72) end
      end
    end
  else
    row(1, "RIBBONS TOTAL", "0", true)
  end
  return true
end

-- left / right turn the page (the summary keeps its A / B close)
function M.key(bag, key)
  local u = bag.ui
  if not (u and u.kind == "summary") then return false end
  do local X38 = require("src.xd.Xd38Summary"); if X38.ON and not u.learn35 then local ok38, used38 = pcall(X38.key, bag, key); if ok38 then return used38 end end end -- xd38m: pages 1 .. 4 (no wrap), the move-info mode, the closing fade
  u.page = u.page or 1
  if key == "right" or key == "d" then u.page = u.page % M.PAGES + 1; return true end
  if key == "left" or key == "a" then u.page = (u.page - 2) % M.PAGES + 1; return true end
  return false
end

return M
