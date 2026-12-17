-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ ASSET LIBRARY (assets round 1): the room editor's PROPS BROWSER (COLOSSEUM_PLUS.md 17.6).
--
-- In the room editor (PlusEditor, gated as before), B opens the library: every catalog piece
-- (assets/Catalog: disc cuts by reference + original models), filtered by THEME and a SEARCH over
-- id / title / tags, with a live preview of the highlighted piece. Enter places it a step in front of
-- Wes as a + prop `{ id, piece = "<theme>.<id>", x, y, z, f, scale? }` (or gives the selected prop that
-- piece); the editor's own keys then move / turn / raise it (arrows, , . U O, mouse drag) and save /
-- export the room as for any prop. Here also: scale, snap to the grid, the collision shape, and the
-- KIT picker HAND-OFF (Ctrl+I: the picker's current disc room / material / island becomes a new
-- "picked" piece, placed at once; Ctrl+P writes the picked pieces into the repo catalog).
--
--   keyboard   B open (editor on; L is the online LINK key)   letters / digits / _ search   Backspace erase   Esc close
--              Up / Down (PgUp / PgDn) choose   Left / Right theme   Enter place / give to the selection
--              - / = scale the selected prop   Ctrl+G snap (grid 4 u, 15 deg) on / off   Ctrl+C collision
--              Ctrl+I KIT hand-off   Ctrl+P export picked pieces   Ctrl+D duplicate the selected prop at Wes
--              Ctrl+B place a kit BUILDING from the highlighted bk_<style> piece (assets round 2)
--   gamepad    LB held + Y open / close        D-pad up / down choose, left / right theme   A place
--              X collision   Y snap   LB / RB scale down / up   B close

local Catalog = require("src.colosseum.plus.assets.Catalog")

local B = {}
B.__index = B
B.ROWS = 14
B.GRID = 4
B.TURN = 15
B.SCALES = { 0.25, 0.35, 0.5, 0.65, 0.75, 0.85, 1, 1.15, 1.25, 1.5, 1.75, 2, 2.5, 3, 4 }
B.COLLS = { "auto", "none", "box", "cyl" }

function B.new(editor)
  return setmetatable({ ed = editor, open = false, q = "", theme = 0, ix = 1, top = 1, snap = true, placed = 0, handoffs = 0 }, B)
end

function B:themes()
  local out = {}
  local seen = {}
  for _, e in ipairs(Catalog.all()) do
    local th = e.theme.theme
    if not seen[th] then seen[th] = true; out[#out + 1] = th end
  end
  return out
end

function B:list()
  local ths = self:themes()
  local th = self.theme > 0 and ths[self.theme] or nil
  return Catalog.search(self.q, th), th
end

function B:current()
  local l = self:list()
  if #l == 0 then return nil end
  self.ix = math.max(1, math.min(#l, self.ix))
  return l[self.ix]
end

-- while the search box is up the online layer's field keys (L link, T chat) stay off (ColoOnline.fieldFree)
function B:typing()
  local f = self.ed:field()
  if f then f._plusTyping = self.open or nil end
end

function B:toggle()
  self.open = not self.open
  self:typing()
  if self.open then
    local okL = pcall(function() if not Catalog.state.loaded or Catalog.changed() then Catalog.load() end end)
    if not okL then self.ed:say("library: the catalog did not load") end
    -- the PROP layer (layer 4) so the editor's keys act on props
    for i, l in ipairs(self.ed.TYPES or {}) do if l == "props" then self.ed:setLayer(i) end end
    self.ed:say(("LIBRARY: %d pieces  (type to search, Left/Right theme, Enter place, Esc close)"):format(Catalog.count()))
  end
  return true
end

-- the selected prop of the editor (a piece or not)
function B:selectedProp()
  local e, l = self.ed:selected()
  if e and l == "props" then return e end
  return nil
end

local function r1(v) return math.floor(v * 10 + 0.5) / 10 end

function B:snapEntity(e)
  if not self.snap then return end
  local g = B.GRID
  e.x = math.floor(e.x / g + 0.5) * g
  e.z = math.floor(e.z / g + 0.5) * g
  e.f = math.floor((e.f or 0) / B.TURN + 0.5) * B.TURN % 360
end

-- place the highlighted piece in front of Wes, or give it to the selected prop
function B:place(fresh)
  local cur = self:current()
  local f = self.ed:field()
  local w = f and self.ed:work(f)
  if not (cur and f and w and f.player) then self.ed:say("library: nothing to place"); return false end
  self.ed:remember()
  local sel = not fresh and self:selectedProp()
  if sel then
    sel.piece, sel.model = cur.ref, nil
    self.ed:say("prop " .. sel.id .. " -> " .. cur.ref)
  else
    local p = f.player
    local fx, fz = math.sin(math.rad(p.facing)), math.cos(math.rad(p.facing))
    local e = { id = self.ed:freshId("piece"), piece = cur.ref, x = r1(p.x + fx * 20), y = r1(p.y), z = r1(p.z + fz * 20), f = math.floor((p.facing + 180) % 360), solid = true }
    self:snapEntity(e)
    w.props = w.props or {}
    w.props[#w.props + 1] = e
    self.ed.sel = e.id
    self.ed:say("placed " .. cur.ref .. " as " .. e.id)
  end
  self.placed = self.placed + 1
  self.ed:apply()
  return true
end

function B:scale(d)
  local e = self:selectedProp()
  if not e then self.ed:say("library: select a prop to scale"); return end
  self.ed:remember()
  local s = e.scale or 1
  local ix = 7
  for i, v in ipairs(B.SCALES) do if math.abs(v - s) < 1e-3 then ix = i end end
  ix = math.max(1, math.min(#B.SCALES, ix + d))
  e.scale = B.SCALES[ix] ~= 1 and B.SCALES[ix] or nil
  self.ed:apply()
  self.ed:say(("%s scale %g"):format(e.id, e.scale or 1))
end

function B:collision()
  local e = self:selectedProp()
  if not e then self.ed:say("library: select a prop"); return end
  self.ed:remember()
  local cur = type(e.coll) == "table" and e.coll[1] or e.coll or "auto"
  local ix = 1
  for i, v in ipairs(B.COLLS) do if v == cur then ix = i end end
  local nx = B.COLLS[ix % #B.COLLS + 1]
  if nx == "auto" then e.coll = nil
  elseif nx == "box" then e.coll = { "box" }
  elseif nx == "cyl" then e.coll = { "cyl", r = 4 }
  else e.coll = "none" end
  e.solid = nx ~= "none" or nil
  if nx == "none" then e.solid = false end
  self.ed:apply()
  self.ed:say(("%s collision %s"):format(e.id, nx))
end

function B:toggleSnap()
  self.snap = not self.snap
  local e = self:selectedProp()
  if e and self.snap then self.ed:remember(); self:snapEntity(e); self.ed:apply() end
  self.ed:say("snap " .. (self.snap and ("on (" .. B.GRID .. " u, " .. B.TURN .. " deg)") or "off"))
end

function B:duplicate()
  local e = self:selectedProp()
  local f = self.ed:field()
  local w = f and self.ed:work(f)
  if not (e and w and f.player) then return end
  self.ed:remember()
  local c = {}
  for k, v in pairs(e) do c[k] = type(v) == "table" and { unpack(v) } or v end
  c.id = self.ed:freshId(e.piece and "piece" or "prop")
  c.x, c.y, c.z = r1(f.player.x), r1(f.player.y), r1(f.player.z)
  self:snapEntity(c)
  w.props[#w.props + 1] = c
  self.ed.sel = c.id
  self.ed:apply()
  self.ed:say("duplicated as " .. c.id)
end

-- the KIT picker's current surface (room / material / island or rectangle) -> a new "picked" piece
function B:handoff()
  local kit = self.ed.kit
  local s = kit and kit.cur
  local f = self.ed:field()
  if not (s and s.room and s.mat and s.px and f) then self.ed:say("hand-off: open the KIT picker (K) and snap to an island (U) first"); return false end
  local Pieces = require("src.colosseum.plus.assets.Pieces")
  local Dress = require("src.colosseum.plus.hm.HmDress")
  local tex = kit:texOf(f, s)
  local tw, th = Dress.texSize(f, tex)
  if not (tw and th and tw > 0) then self.ed:say("hand-off: no texture size"); return false end
  local uv = { s.px[1] / tw, s.px[2] / th, (s.px[1] + s.px[3]) / tw, (s.px[2] + s.px[4]) / th }
  local g, why = Pieces.roomGeo(f.cache, f.index, s.room)
  if not g then self.ed:say("hand-off: " .. tostring(why)); return false end
  local def, st = Pieces.fromUv(g, s.mat, uv)
  if not def then self.ed:say("hand-off: " .. tostring(st)); return false end
  self.handoffs = self.handoffs + 1
  def.id = ("%s_m%d_%d"):format(s.room:lower():gsub("[^%w_]", "_"), s.mat, self.handoffs)
  def.title = ("Picked: %s material %d island %s"):format(s.room, s.mat, tostring(s.island or "-"))
  def.tags = { "picked", s.room:lower() }
  def.room = s.room
  local ref = Catalog.addLive(def, s.room)
  self.lastPicked = ref
  -- show it: highlight in the list and place it
  self.q, self.theme = "", 0
  for i, e in ipairs(Catalog.search("", nil)) do if e.ref == ref then self.ix = i end end
  self.ed:say(("hand-off: %s (%s, %d triangles)"):format(ref, def.pick, st.tris))
  return self:place(true)
end

-- write the picked theme into the repo catalog (src/colosseum/plus/assets/catalog/picked.lua)
function B:exportPicked()
  local th
  for _, t in ipairs(Catalog.state.themes or {}) do if t.theme == "picked" then th = t end end
  if not (th and #th.list > 0) then self.ed:say("no picked pieces to export"); return false end
  local errs = Catalog.validate(th, "picked")
  if #errs > 0 then self.ed:say("not exported: " .. errs[1]); return false end
  local root = self.ed.repoRoot and self.ed.repoRoot()
  if not root then self.ed:say("not exported: no repo folder"); return false end
  local Save = require("src.colosseum.plus.PlusSave")
  local rec = { kind = "pieces", theme = "picked", title = th.title, room = th.room, list = th.list }
  local text = Save.serialize(rec, "-- COLOSSEUM+ asset library: pieces picked in the room editor (KIT hand-off) - cut definitions only.\n")
  local path = root .. "/" .. Catalog.DIR .. "picked.lua"
  local fh = io.open(path, "wb")
  if not fh then self.ed:say("not exported: cannot write " .. path); return false end
  fh:write(text); fh:close()
  self.ed:say("exported " .. #th.list .. " picked pieces -> catalog/picked.lua")
  return true, path
end

-- ---- input ------------------------------------------------------------------------------------
-- assets round 2: Ctrl+B places a BUILDING (assets/Buildings) from the highlighted kit piece of a bk_<style> theme (a
-- shell, or any kit piece as the body) 40 u in front of Wes, front facing him: the room's `buildings` list gets
-- { id, style, kit, x, z, f } (door, parts and interior are added in the file), the list is expanded into the
-- working copy's props at once (generated "bld_" entities) and the room applies live; export writes `buildings`
-- (rooms keep every key; an overlay's buildings are file-only for now).
function B:placeBuilding()
  local cur = self:current()
  local f = self.ed:field()
  local w = f and self.ed:work(f)
  if not (cur and f and w and f.player) then self.ed:say("building: nothing to place"); return false end
  local th = cur.ref:match("^bk_([%w_]+)%.")
  if not th then self.ed:say("building: pick a piece of a bk_<style> theme (search \"shell\")"); return false end
  self.ed:remember()
  local p = f.player
  local fx, fz = math.sin(math.rad(p.facing)), math.cos(math.rad(p.facing))
  local b = { id = self.ed:freshId("bld"), style = th, kit = cur.def.id, x = r1(p.x + fx * 40), y = r1(p.y), z = r1(p.z + fz * 40),
    f = math.floor((p.facing + 180) % 360) }
  if self.snap then b.x, b.z = math.floor(b.x / B.GRID + 0.5) * B.GRID, math.floor(b.z / B.GRID + 0.5) * B.GRID; b.f = math.floor(b.f / B.TURN + 0.5) * B.TURN % 360 end
  w.buildings = w.buildings or {}
  w.buildings[#w.buildings + 1] = b
  local kind = w.kind
  w.kind = w.kind or "room"
  require("src.colosseum.plus.assets.Buildings").expandRecord(w)
  w.kind = kind
  self.buildings = (self.buildings or 0) + 1
  self.ed:apply()
  self.ed:say(("building %s: %s at %g %g (Ctrl+E exports `buildings`)"):format(b.id, cur.ref, b.x, b.z))
  return true
end

function B:keypressed(key, ctrl, shift)
  if not self.open then
    if key == "b" and not ctrl then return self:toggle() end
    return false
  end
  local l = self:list()
  if ctrl then
    if key == "g" then self:toggleSnap()
    elseif key == "c" then self:collision()
    elseif key == "i" then self:handoff()
    elseif key == "p" then self:exportPicked()
    elseif key == "d" then self:duplicate()
    elseif key == "b" then self:placeBuilding() -- assets round 2: a kit BUILDING (assets/Buildings) from the highlighted shell
    else return false end
    return true
  end
  if key == "escape" then self.open = false; self:typing()
  elseif key == "up" then self.ix = math.max(1, self.ix - 1)
  elseif key == "down" then self.ix = math.min(math.max(1, #l), self.ix + 1)
  elseif key == "pageup" then self.ix = math.max(1, self.ix - B.ROWS)
  elseif key == "pagedown" then self.ix = math.min(math.max(1, #l), self.ix + B.ROWS)
  elseif key == "left" or key == "right" then
    local n = #self:themes()
    self.theme = (self.theme + (key == "left" and -1 or 1)) % (n + 1)
    self.ix = 1
  elseif key == "return" or key == "kpenter" then self:place(shift)
  elseif key == "-" or key == "kp-" then self:scale(-1)
  elseif key == "=" or key == "kp+" then self:scale(1)
  elseif key == "backspace" then self.q = self.q:sub(1, -2); self.ix = 1
  elseif key == "space" then self.q = self.q .. " "; self.ix = 1
  elseif #key == 1 and key:match("[%w_]") then self.q = self.q .. key; self.ix = 1
  elseif key == "f9" or key == "f5" or key == "f1" or key == "delete" or key == "tab" then return false
  end
  return true
end

function B:gamepadpressed(b, lb)
  if b == "y" and lb then return self:toggle() end
  if not self.open then return false end
  if b == "dpup" then self.ix = math.max(1, self.ix - 1)
  elseif b == "dpdown" then self.ix = self.ix + 1; self:current()
  elseif b == "dpleft" or b == "dpright" then
    local n = #self:themes()
    self.theme = (self.theme + (b == "dpleft" and -1 or 1)) % (n + 1); self.ix = 1
  elseif b == "a" then self:place(lb)
  elseif b == "x" then self:collision()
  elseif b == "y" then self:toggleSnap()
  elseif b == "leftshoulder" then self:scale(-1)
  elseif b == "rightshoulder" then self:scale(1)
  elseif b == "b" then self.open = false; self:typing()
  else return false end
  return true
end

-- ---- drawing ----------------------------------------------------------------------------------
local MM = function() return require("src.colosseum.render.ModelMesh") end

-- the highlighted piece turning in a small 3D view (its own canvas)
function B:preview(f, cur, size)
  if not (cur and f and f.cache) then return nil end
  local okM, m = pcall(require("src.colosseum.plus.assets.Pieces").fieldModel, f, cur.ref, 1, self.ed.s and self.ed.s.watcher and self.ed.s.watcher.content)
  if not (okM and m and m.mesh and m.mesh.draw) then return nil end
  local g = love.graphics
  if not self.canvas or self.canvas:getWidth() ~= size then
    self.canvas = g.newCanvas(size, size)
  end
  local bn, bx = m.rec.bmin, m.rec.bmax
  if not (bn and bx) then return nil end
  local cx, cy, cz = (bn[1] + bx[1]) / 2, (bn[2] + bx[2]) / 2, (bn[3] + bx[3]) / 2
  local r = math.max(1, math.sqrt(((bx[1] - bn[1]) / 2) ^ 2 + ((bx[2] - bn[2]) / 2) ^ 2 + ((bx[3] - bn[3]) / 2) ^ 2))
  local fov = math.rad(35)
  local dist = r / math.sin(fov / 2)
  self.spin = ((self.spin or 0) + 0.6) % 360
  local yaw, pitch = math.rad(self.spin), math.rad(22)
  local ex, ey, ez = cx + math.sin(yaw) * math.cos(pitch) * dist, cy + math.sin(pitch) * dist, cz + math.cos(yaw) * math.cos(pitch) * dist
  local view = MM().lookAt(ex, ey, ez, cx, cy, cz)
  local vp = MM().mul4(MM().perspective(fov, 1, math.max(0.5, dist - r * 2), dist + r * 2), view)
  local prev = g.getCanvas()
  local okD = pcall(function()
    g.push("all")
    g.setCanvas({ self.canvas, depth = true })
    g.clear(0.22, 0.24, 0.28, 1, true, true)
    m.mesh:draw(vp, { flipY = -1, view = view, texMatrix = true, lights = m.rec.lights })
    g.pop()
  end)
  g.setCanvas(prev)
  return okD and self.canvas or nil
end

function B:draw(f)
  local g = love.graphics
  local L = f:layout()
  local u = L.u or 1
  local fnt = f:font(12 * u)
  g.setFont(fnt)
  local lh = fnt:getHeight() + 2
  local list, th = self:list()
  local cur = self:current()
  local pw = 420 * u
  local x0, y0 = (L.w or g.getWidth()) - pw - 10 * u, (L.top or 0) + 70 * u
  local rows = B.ROWS
  local ph = (rows + 6) * lh + 190 * u
  g.setColor(0.05, 0.06, 0.08, 0.86)
  g.rectangle("fill", x0, y0, pw, ph, 6, 6)
  g.setColor(1, 0.9, 0.55, 1)
  g.print(("LIBRARY  %s  %d / %d   snap %s"):format(th and th:upper() or "ALL THEMES", #list, Catalog.count(), self.snap and "on" or "off"), x0 + 8, y0 + 6)
  g.setColor(0.85, 0.95, 1, 1)
  g.print("search: " .. self.q .. "_", x0 + 8, y0 + 6 + lh)
  if self.ix < self.top then self.top = self.ix end
  if self.ix >= self.top + rows then self.top = self.ix - rows + 1 end
  for i = self.top, math.min(#list, self.top + rows - 1) do
    local e = list[i]
    local y = y0 + 6 + (i - self.top + 2) * lh
    if i == self.ix then g.setColor(0.3, 0.45, 0.7, 0.9); g.rectangle("fill", x0 + 4, y - 1, pw - 8, lh) end
    g.setColor(e.def.model and { 1, 0.85, 0.45, 1 } or { 1, 1, 1, 1 })
    g.print(e.ref .. (e.def.model and "  *" or "") .. "  " .. tostring(e.def.title or ""), x0 + 8, y)
  end
  local py = y0 + 6 + (rows + 2) * lh + 4
  local size = math.floor(170 * u)
  local cv = self:preview(f, cur, size)
  g.setColor(1, 1, 1, 1)
  if cv then g.draw(cv, x0 + 8, py) end
  local sel = self:selectedProp()
  local info = {
    cur and ("tags: " .. table.concat(cur.def.tags or {}, ", ")) or "no piece",
    cur and (cur.def.model and ("original model " .. cur.def.model) or ("cut from " .. tostring(cur.def.room or cur.theme.room))) or "",
    sel and ("selected " .. sel.id .. ": " .. tostring(sel.piece or sel.model)) or "no prop selected",
    sel and ("scale " .. tostring(sel.scale or 1) .. "  coll " .. (type(sel.coll) == "table" and sel.coll[1] or tostring(sel.coll or "auto"))) or "",
    "Enter place  -/= scale  ^G snap  ^C coll  ^D dup",
    "^I KIT hand-off  ^P export picked  Esc close",
  }
  g.setColor(0.9, 0.9, 0.9, 1)
  for i, s in ipairs(info) do g.print(s, x0 + size + 16, py + (i - 1) * lh) end
end

return B
