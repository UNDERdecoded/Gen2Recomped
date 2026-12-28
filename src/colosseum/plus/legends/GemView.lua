-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ CPLUS-HOMECOMING-2 (-- cphome2): THE GEMS ON SCREEN. USER (verbatim): "Make them all elemental and fitting in look
-- to the pokemon themselves if possible and polished high detail meshes" + "Pictures of the gems".
-- The eighteen original gem models (data/models/library_cphome2.lua; tools/colosseum_plus/assets/make_library_models_cphome2.py)
-- are drawn:
--   * IN THE FIELD: over each legendary's capture spot while its gem can be taken (LegendGems.findable) - the gem floats at
--     HOVER u, spins and bobs, its elemental aura ring turning the other way; the high model near, the low one past LOD_FAR;
--     gone the moment it is taken (the disc's hidden-item twinkle stays on the floor under it - the A press is LegendGems');
--   * IN THE GET-ITEM SCENE (LegendGems.takeGem, wrapped): held up over Wes, spinning faster, while the lines play;
--   * IN THE BAG: its turning icon in the KEY ITEMS square (data/textures/gem_icons_cph2.png, 18 rows x 4 turn frames - original
--     renders of the models; one "-- cphome2" line in items/CpwKeyIcons' bag hook calls M.bagIcon);
--   * the DIM + GLOW of Homecoming2's call scene (M.dimTo; drawn under the text box through SpaceScene.drawScreen, wrapped).
-- Materials *_glow / *_vein draw unlit (PlusModelImport, "-- cphome2"), *_shell see-through. Original code; no disc data.

local M = {}
M.OFF = false
M.SCALE = 1.9        -- the ~6 u model -> ~12 u in the field (Wes ~17.5 u; reads from the rooms' wide cameras)
M.HOVER = 13         -- u over the floor (the centre of the gem)
M.BOB = 1.3
M.SPIN = 0.9         -- rad / s
M.LOD_FAR = 150      -- u: past this the low model
M.SHOW_SCALE = 1.25
M.ICON_FILE = "src/colosseum/plus/data/textures/gem_icons_cph2.png"
M.ICON_CELL = 64
M.stats = { spawned = 0, failed = 0, shows = 0, icons = 0, lodSwaps = 0, err = nil }

local LG = require("src.colosseum.plus.legends.LegendGems")
local sin, cos, min, max = math.sin, math.cos, math.min, math.max

-- lq -> model key ("gem_rime" -> "rime"); row -> index (the icon sheet's row = LegendGems.GEMS order)
M.KEY, M.INDEX, M.BY_ROW = {}, {}, {}
for i, g in ipairs(LG.GEMS) do
  M.KEY[g.lq] = (g.key:gsub("^gem_", ""))
  M.INDEX[g.lq] = i
  M.BY_ROW[g.row or (LG.ROW_BASE + i)] = g
end
-- the glow colour of each gem (the dim scene's light, the aura's hue)
M.COLOR = {
  rime = { 0.74, 0.92, 1 }, storm = { 1, 0.95, 0.54 }, ember = { 1, 0.6, 0.23 }, magma = { 1, 0.42, 0.13 }, tide = { 0.56, 0.9, 1 },
  eon_rose = { 1, 0.66, 0.75 }, eon_azure = { 0.66, 0.85, 1 }, silver = { 0.89, 0.93, 1 }, sky = { 0.61, 1, 0.72 },
  boulder = { 1, 0.72, 0.38 }, glacier = { 0.89, 0.97, 1 }, iron = { 1, 0.48, 0.42 }, wish = { 1, 0.94, 0.63 },
  meteor = { 0.91, 0.66, 1 }, time = { 0.78, 1, 0.56 }, rainbow = { 1, 0.82, 0.48 }, gene = { 1, 0.78, 0.89 }, psyche = { 0.78, 0.56, 1 },
}

function M.modelId(key, part)
  return "plus:lib_cph2_" .. key .. ((part == "lo" and "_lo") or (part == "aura" and "_aura") or "")
end

-- pure: the spin / bob at time t for gem i -> yaw (rad), dy (u)
function M.pose(t, i, spin)
  local ph = (i or 1) * 0.7
  return t * (spin or M.SPIN) + ph, sin(t * 1.7 + ph) * M.BOB
end

-- pure: row-major model matrix, yaw about +y, uniform scale sc
function M.matrix(x, y, z, yaw, sc)
  local c, s = cos(yaw) * sc, sin(yaw) * sc
  return { c, 0, s, x, 0, sc, 0, y, -s, 0, c, z, 0, 0, 0, 1 }
end

local function now() return (love and love.timer and love.timer.getTime) and love.timer.getTime() or os.clock() end

local function contentOf(session)
  local pf = session and session.field
  if pf and pf.content then local ok, c = pcall(pf.content, pf); if ok and c then return c end end
  return session and session.watcher and session.watcher.content
end

local function model(f, content, id)
  local MI = require("src.colosseum.plus.PlusModelImport")
  local ok, m, why = pcall(MI.fieldModel, f, id, content)
  if ok and m and m.mesh then return m end
  M.stats.failed = M.stats.failed + 1
  M.stats.err = tostring(ok and why or m)
  return nil
end

-- one floating actor (gem or aura) - FieldActor with our own world matrix
function M.actor(m, x, y, z, i, spin, sc, bob)
  local A = require("src.colosseum.field.FieldActor")
  local a = A.new(m, nil, x, y, z, 0)
  a.radius, a.gemView = 0, true
  a._gi, a._spin, a._sc, a._bob = i or 1, spin or M.SPIN, sc or M.SCALE, bob ~= false
  a.world = function(self)
    local yaw, dy = M.pose(now(), self._gi, self._spin)
    return M.matrix(self.x, self.y + (self._bob and dy or 0), self.z, yaw, self._sc)
  end
  return a
end

local function inList(list, a) for _, b in ipairs(list or {}) do if b == a then return true end end return false end
local function drop(f, a) if f and f.npcs and a then for i, b in ipairs(f.npcs) do if b == a then table.remove(f.npcs, i); return end end end end
local function add(f, a) f.npcs = f.npcs or {}; if not inList(f.npcs, a) then f.npcs[#f.npcs + 1] = a end end

function M.clear()
  local st = M.state
  if st then for _, a in ipairs({ st.gem, st.aura, st.show, st.showAura }) do drop(st.f, a) end end
  M.state = nil
end

-- per frame (Homecoming2.tick calls it): the field gem of this room + the get-item showcase
function M.tick(session, f, dt)
  if M.OFF or not (session and session.store) then return end
  M.install()
  if not (f and f.player and f.rec) then return end
  local st = M.state
  if not st or st.f ~= f or st.rec ~= f.rec or st.models ~= f.models then
    if st then M.clear() end
    st = { f = f, rec = f.rec, models = f.models, t = 1 }
    M.state = st
  end
  st.t = st.t + (dt or 0)
  -- the showcase over Wes while the gem's scene runs
  local sh = M.showing
  if sh and sh.f == f then
    if not st.show then
      local content = contentOf(session)
      local m = model(f, content, M.modelId(sh.key))
      local ma = model(f, content, M.modelId(sh.key, "aura"))
      if m then st.show = M.actor(m, sh.x, sh.y, sh.z, sh.i, 2.2, M.SHOW_SCALE, false); add(f, st.show); M.stats.shows = M.stats.shows + 1 end
      if ma then st.showAura = M.actor(ma, sh.x, sh.y, sh.z, sh.i, -1.2, M.SHOW_SCALE, false); add(f, st.showAura) end
    end
    local busy = session.runner and session.runner.busy and session.runner:busy()
    sh.t = (sh.t or 0) + (dt or 0)
    if (not busy and sh.t > 0.5) or sh.t > 30 then
      drop(f, st.show); drop(f, st.showAura); st.show, st.showAura = nil, nil; M.showing = nil
    end
  end
  if st.t < 0.25 then return end
  st.t = 0
  local pf = session.field
  local def = f.rec.plusRoom and pf and pf.roomSet and pf:roomSet(f)
  local g = def and LG.BY_ROOM[def.id]
  local want = g and LG.findable(session.store, g)
  if not want then
    if st.gem then drop(f, st.gem); drop(f, st.aura); st.gem, st.aura = nil, nil end
    return
  end
  if not st.gem and not st.failed then
    local x, z, y = LG.spotOf(def, g)
    if not x then st.failed = true; return end
    local content = contentOf(session)
    local key = M.KEY[g.lq]
    st.mHi = model(f, content, M.modelId(key))
    st.mLo = model(f, content, M.modelId(key, "lo")) or st.mHi
    local ma = model(f, content, M.modelId(key, "aura"))
    if not st.mHi then st.failed = true; return end
    local gy = (y or (f.player.y or 0)) + M.HOVER
    st.gem = M.actor(st.mHi, x, gy, z, M.INDEX[g.lq])
    st.aura = ma and M.actor(ma, x, gy, z, M.INDEX[g.lq], -0.55) or nil
    st.lq = g.lq
    M.stats.spawned = M.stats.spawned + 1
  end
  if st.gem then
    add(f, st.gem); if st.aura then add(f, st.aura) end   -- (a room re-inject can drop them: put them back)
    local dx, dz = f.player.x - st.gem.x, f.player.z - st.gem.z
    local want_m = (dx * dx + dz * dz > M.LOD_FAR * M.LOD_FAR) and st.mLo or st.mHi
    if st.gem.m ~= want_m then st.gem.m = want_m; M.stats.lodSwaps = M.stats.lodSwaps + 1 end
  end
end

-- ---- hooks (installed once) -------------------------------------------------------------------------------------------
-- cphome3: the floor twinkle (finds/FindSparkle) steps aside while this room's floating gem is drawn over its find
function M.skipFind(session, f, h)
  local st = M.state
  local e = h and h.e
  return (type(e) == "table" and e.gem ~= nil and st ~= nil and st.f == f and st.gem ~= nil and st.lq == e.gem) and true or false
end
function M.install()
  if not M._skipIn then
    local okF, FS = pcall(require, "src.colosseum.plus.finds.FindSparkle")
    if okF and type(FS) == "table" and type(FS.skip) == "table" then FS.skip[#FS.skip + 1] = M.skipFind; M._skipIn = true end
  end -- cphome3
  if LG.takeGem and LG.takeGem ~= M._take then
    local o = LG.takeGem
    M._take = function(s, f, g, ...)
      local r = o(s, f, g, ...)
      if r and f and f.player and g then
        local pl = f.player
        M.showing = { f = f, key = M.KEY[g.lq], i = M.INDEX[g.lq], x = pl.x, y = (pl.y or 0) + 21, z = pl.z, t = 0 }
      end
      return r
    end
    LG.takeGem = M._take
  end
  local okS, SS = pcall(require, "src.colosseum.plus.space.SpaceScene")
  if okS and type(SS) == "table" and SS.drawScreen and SS.drawScreen ~= M._ds then
    local o = SS.drawScreen
    M._ds = function(s, f, vw, vh, ...)
      pcall(M.drawDim, vw, vh)
      return o(s, f, vw, vh, ...)
    end
    SS.drawScreen = M._ds
  end
end

-- ---- the call scene's dim + glow -------------------------------------------------------------------------------------
M.dim = { k = 0, want = 0, col = { 1, 1, 1 }, t = nil }
function M.dimTo(want, key)
  M.dim.want = want or 0
  if key and M.COLOR[key] then M.dim.col = M.COLOR[key] end
end
function M.drawDim(vw, vh)
  local D = M.dim
  local t = now()
  local dt = D.t and min(0.1, t - D.t) or 0
  D.t = t
  D.k = D.k + (D.want - D.k) * min(1, dt * 2.5)
  if D.k < 0.01 then return end
  local g = love.graphics
  g.push("all")
  g.setColor(0, 0, 0, 0.62 * D.k)
  g.rectangle("fill", 0, 0, vw, vh)
  g.setBlendMode("add")
  local c = D.col
  local pulse = 0.85 + 0.15 * sin(t * 2.2)
  for r = 1, 9 do
    local rr = vh * (0.05 + 0.045 * r) * pulse
    g.setColor(c[1], c[2], c[3], 0.05 * D.k * (1 - r / 10))
    g.circle("fill", vw * 0.5, vh * 0.42, rr, 48)
  end
  g.pop()
end

-- ---- the bag icon (items/CpwKeyIcons' hook calls this for a row that isn't its own) ------------------------------------
M.ICON_BOX = { x = 28, y = 238, w = 80, h = 80 } -- cphome3: GameUi 640 x 480 units (above the description box, clear of Wes)
-- cpiconmap1: the ONE icon card every KEY ITEMS picture sits on (gems here, GemCrafts3's charms + HEART CREST, items/CpwKeyIcons'
-- AERIE LOG / PSI TRACE): the framed card at ICON_BOX, clear of the pocket strip. pure: the card + its inner square (GameUi units)
M.ICON_PAD = 6 -- cpiconmap1
function M.iconCardRects() -- cpiconmap1
  local IB, p = M.ICON_BOX, M.ICON_PAD
  return { x = IB.x, y = IB.y, w = IB.w, h = IB.h }, { x = IB.x + p, y = IB.y + p, w = IB.w - 2 * p, h = IB.h - 2 * p }
end
-- draws the card on ui (GameUi) -> the inner square in screen pixels { x, y, w, h } (nil: no ui) -- cpiconmap1
function M.iconCard(ui)
  if not (ui and ui.toScreen and love and love.graphics) then return nil end
  local card, inner = M.iconCardRects()
  local ib, b = ui:toScreen(card), ui:toScreen(inner)
  local g = love.graphics
  g.push("all")
  g.setColor(0.08, 0.1, 0.16, 0.9); g.rectangle("fill", ib.x, ib.y, ib.w, ib.h, 8, 8)
  g.setColor(0.78, 0.76, 0.92, 0.95); g.setLineWidth(math.max(1, ib.w / 40)); g.rectangle("line", ib.x, ib.y, ib.w, ib.h, 8, 8)
  g.pop()
  M.stats.cards = (M.stats.cards or 0) + 1
  return b
end
function M.iconRect(i, frame)
  local C = M.ICON_CELL
  return (frame % 4) * C, (i - 1) * C, C, C
end
function M.bagIcon(bag, u, row)
  local g0 = M.BY_ROW[row or -1]
  if not g0 then local okC, r = pcall(function() return require("src.colosseum.plus.legends.GemCrafts3").bagIcon(bag, u, row) end); return okC and r or false end -- cpgems3: a CHARM's / the HEART CREST's icon
  if not (love and love.graphics) then return false end
  local GameUi = require("src.colosseum.field.GameUi")
  local ui = GameUi.get(bag.f)
  if not (ui and ui.toScreen) then return false end
  if M.icons == nil then
    local ok, img = pcall(love.graphics.newImage, M.ICON_FILE)
    M.icons = ok and img or false
    if ok then img:setFilter("linear", "linear") end
  end
  if not M.icons then return false end
  local g = love.graphics
  -- cphome3: the square sits on its own card above the description box (window 0x59's text area 26, 343): the old spot
  -- (452, 98 - FieldSkin's ICONBOX) now lies over the pocket strip and the list frame of the game's bag window
  local b = M.iconCard(ui) -- cpiconmap1: the shared card (was drawn inline here)
  local i = M.INDEX[g0.lq]
  local fr = math.floor(now() / 0.45) % 4
  g.push("all")
  local c = M.COLOR[M.KEY[g0.lq]] or { 1, 1, 1 }
  g.setBlendMode("add"); g.setColor(c[1], c[2], c[3], 0.10 + 0.05 * sin(now() * 3)); g.circle("fill", b.x + b.w / 2, b.y + b.h / 2, b.w * 0.42, 32)
  g.setBlendMode("alpha"); g.setColor(1, 1, 1, 1)
  local qx, qy, qw, qh = M.iconRect(i, fr)
  M._quads = M._quads or {}
  local key = i * 4 + fr
  M._quads[key] = M._quads[key] or g.newQuad(qx, qy, qw, qh, M.icons:getDimensions())
  g.draw(M.icons, M._quads[key], b.x, b.y, 0, b.w / qw, b.h / qh)
  g.pop()
  M.stats.icons = M.stats.icons + 1
  return true
end

return M
