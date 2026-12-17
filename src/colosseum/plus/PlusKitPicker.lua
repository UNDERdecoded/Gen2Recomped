-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 8: the room editor's KIT picker (COLOSSEUM_PLUS.md 16.5 / 16.11): choose, per
-- surface of an assembled room (floor, wall, band, trim, plate), ONE sub-texture of a disc room's own
-- atlas BY REFERENCE (the room, its material, a texel rectangle), see it applied live, export it with
-- the room (`ground.dress`, hm/HmDress). Only names and numbers are written; the picture is the
-- player's cache.
--
-- The rectangle can be set by hand or SNAPPED to an "island": the UV rectangle one group of the disc
-- model's own triangles really uses in that atlas (the triangles' UV boxes, merged where they touch) -
-- i.e. exactly the sub-texture the disc room shows on one of its surfaces.
--
--   keyboard   K open / close (editor on, a + room with `ground`)   Tab / Shift+Tab surface
--              R / Shift+R disc room   M / Shift+M material   U / Shift+U snap to the next / previous island
--              arrows move the rectangle (8 texels, Shift 32)   Ctrl+arrows resize   - = tile size
--              Enter apply (rebuild the room)   Ctrl+E / F9 export (the editor's export)   Esc close
--   gamepad    LB held + X open   X surface   Y room (LB held: back)   L3 material   R3? no - RB island
--              D-pad move (LB held: resize)   A apply   B close   START export
--   mouse      drag on the atlas to draw the rectangle

local Dress = require("src.colosseum.plus.hm.HmDress")

local K = {}
K.__index = K
K.SURF = Dress.SURFACES
K.PREVIEW = 420
K.ROOM_PREFIX = { "M1_", "M2_", "M3_", "M4_", "S1_", "S2_", "D1_", "D2_", "D3_", "D4_", "D5_", "D6_", "D7_" }

function K.new(editor) return setmetatable({ ed = editor, open = false, surf = 1, applied = 0, exported = 0 }, K) end

local function copy(t) if type(t) ~= "table" then return t end local o = {}; for k, v in pairs(t) do o[k] = copy(v) end; return o end

-- the assembled room under edit: { st (HmGround state), def (live ground record) }
function K:room()
  local G = require("src.colosseum.plus.hm.HmGround")
  local st = G.state
  local f = self.ed:field()
  if not (st and f and st.f == f) then return nil end
  return st, st.def, f
end

-- disc rooms with a model (sorted, the town / dungeon prefixes)
function K:rooms(f)
  if self._rooms then return self._rooms end
  local list = {}
  for _, r in ipairs(f.rooms or {}) do
    if r.file and not r.plusRoom and r.name and not r.name:match("_bf$") then list[#list + 1] = r.name end
  end
  table.sort(list)
  self._rooms = list
  return list
end

function K:toggle()
  if self.open then self.open = false; return true end
  local st, def, f = self:room()
  if not st then self.ed:say("KIT: only in a + room built with `ground` (an assembled room)"); return false end
  def.dress = def.dress or {}
  self.open = true
  self.surf = 1
  self:ensure(f, def)
  self.ed:say("KIT picker: Tab surface  R room  M material  U snap  arrows move  Ctrl+arrows size  Enter apply")
  return true
end

-- the current surface record (made from the floor's, or the first room, when missing)
function K:ensure(f, def)
  local k = K.SURF[self.surf]
  local s = def.dress[k]
  if not s then
    local base = def.dress.floor or def.dress.wall
    s = base and copy(base) or { room = self:rooms(f)[1], mat = 1, px = { 0, 0, 64, 64 }, tile = 32 }
    if k == "band" then s.h = s.h or 6 end
    s._new = true
  end
  self.cur = s
  return s
end

-- the material list of the record's room (largest first)
function K:mats(f, s)
  local list = Dress.materials(f, s.room) or {}
  local out = {}
  for _, m in ipairs(list) do out[#out + 1] = m end
  table.sort(out, function(a, b) return a.count > b.count end)
  return out
end

function K:texOf(f, s)
  for _, m in ipairs(Dress.materials(f, s.room) or {}) do if m.index == s.mat then return m.tex end end
  return nil
end

-- ---- islands: the UV boxes the disc model's own triangles use in this material --------------------------
local byte = string.byte
local function f32(s, o)
  local a, b, c, d = byte(s, o + 1, o + 4)
  if not d then return 0 end
  local sign = d >= 128 and -1 or 1
  local e = (d % 128) * 2 + math.floor(c / 128)
  local mant = (c % 128) * 65536 + b * 256 + a
  if e == 0 or e == 255 then return 0 end
  return sign * (1 + mant / 8388608) * 2 ^ (e - 127)
end

-- pure over .cmdl bytes: { { x0, y0, x1, y1 } in UV } islands of material `mat` (1-based), largest first
function K.islands(bytes, mat, cap)
  local Cmdl = require("src.colosseum.CmdlFormat")
  local m = Cmdl.parse(bytes)
  local mt = m and m.materials[mat]
  if not mt then return {} end
  local function idx(i)
    local o = m.indexOffset + i * m.indexSize
    if m.indexSize == 2 then local a, b = byte(bytes, o + 1, o + 2); return a + b * 256 end
    local a, b, c, d = byte(bytes, o + 1, o + 4); return a + b * 256 + c * 65536 + d * 16777216
  end
  local boxes = {}
  local n = math.floor(mt.count / 3)
  local step = math.max(1, math.floor(n / (cap or 4000)))
  for t = 0, n - 1, step do
    local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
    for k = 0, 2 do
      local vi = idx(mt.first + t * 3 + k)
      local uo = m.vertexOffset + vi * 28 + 12
      local u, v = f32(bytes, uo), f32(bytes, uo + 4)
      if u < x0 then x0 = u end; if u > x1 then x1 = u end
      if v < y0 then y0 = v end; if v > y1 then y1 = v end
    end
    -- a repeating (tiled) triangle spans past one tile: wrap it into 0..1 as one whole-texture island
    if x1 - x0 > 1.001 or y1 - y0 > 1.001 then x0, y0, x1, y1 = 0, 0, 1, 1 end
    if x0 < 0 or x1 > 1 then local o = math.floor(x0); x0, x1 = x0 - o, x1 - o end
    if y0 < 0 or y1 > 1 then local o = math.floor(y0); y0, y1 = y0 - o, y1 - o end
    boxes[#boxes + 1] = { x0, y0, math.min(1, x1), math.min(1, y1) }
  end
  -- merge touching boxes (a small tolerance), a few passes
  local EPS = 0.004
  local merged = true
  local pass = 0
  while merged and pass < 6 do
    merged, pass = false, pass + 1
    local out = {}
    for _, b in ipairs(boxes) do
      local hit
      for _, o in ipairs(out) do
        if b[1] <= o[3] + EPS and b[3] >= o[1] - EPS and b[2] <= o[4] + EPS and b[4] >= o[2] - EPS then hit = o; break end
      end
      if hit then
        hit[1], hit[2], hit[3], hit[4] = math.min(hit[1], b[1]), math.min(hit[2], b[2]), math.max(hit[3], b[3]), math.max(hit[4], b[4])
        merged = true
      else out[#out + 1] = { b[1], b[2], b[3], b[4] } end
    end
    boxes = out
  end
  table.sort(boxes, function(a, b) return (a[3] - a[1]) * (a[4] - a[2]) > (b[3] - b[1]) * (b[4] - b[2]) end)
  return boxes
end

function K:islandList(f, s)
  local key = s.room .. "#" .. tostring(s.mat)
  self._isl = self._isl or {}
  if self._isl[key] then return self._isl[key] end
  local list = {}
  for _, r in ipairs(f.rooms or {}) do
    if r.name == s.room and r.file and not r.plusRoom then
      local Cmdl = require("src.colosseum.CmdlFormat")
      local stored = f.cache:read(r.file)
      local bytes = stored and Cmdl.decompress(stored)
      if bytes then local ok, l = pcall(K.islands, bytes, s.mat); if ok then list = l end end
      break
    end
  end
  self._isl[key] = list
  return list
end

-- ---- edits -----------------------------------------------------------------------------------------
function K:step(field, d)
  local st, def, f = self:room()
  if not st then return end
  local s = self.cur
  if field == "surf" then
    self.surf = (self.surf - 1 + d) % #K.SURF + 1
    self:ensure(f, def)
  elseif field == "room" then
    local list = self:rooms(f)
    local ix = 1
    for i, n in ipairs(list) do if n == s.room then ix = i end end
    s.room = list[(ix - 1 + d) % #list + 1]
    local mats = self:mats(f, s)
    s.mat = mats[1] and mats[1].index or 1
    s.island = nil
  elseif field == "mat" then
    local mats = self:mats(f, s)
    if #mats == 0 then return end
    local ix = 1
    for i, m in ipairs(mats) do if m.index == s.mat then ix = i end end
    s.mat = mats[(ix - 1 + d) % #mats + 1].index
    s.island = nil
  elseif field == "island" then
    local isl = self:islandList(f, s)
    if #isl == 0 then self.ed:say("KIT: no islands in this material"); return end
    s.island = ((s.island or 0) - 1 + d) % #isl + 1
    local b = isl[s.island]
    local tex = self:texOf(f, s)
    local w, h = Dress.texSize(f, tex)
    s.px = { math.floor(b[1] * w + 0.5), math.floor(b[2] * h + 0.5), math.max(4, math.floor((b[3] - b[1]) * w + 0.5)), math.max(4, math.floor((b[4] - b[2]) * h + 0.5)) }
  end
end

function K:moveRect(dx, dy, resize)
  local s = self.cur
  if not s then return end
  local _, _, f = self:room()
  local w, h = Dress.texSize(f, self:texOf(f, s))
  local px = s.px or { 0, 0, 64, 64 }
  if resize then
    px[3] = math.max(4, math.min(w - px[1], px[3] + dx))
    px[4] = math.max(4, math.min(h - px[2], px[4] + dy))
  else
    px[1] = math.max(0, math.min(w - px[3], px[1] + dx))
    px[2] = math.max(0, math.min(h - px[4], px[2] + dy))
  end
  s.px = px
end

-- write the record into the live ground def and the editor's work copy, rebuild the room
function K:apply()
  local st, def, f = self:room()
  if not st then return false end
  local s = self.cur
  local k = K.SURF[self.surf]
  local rec = { room = s.room, mat = s.mat, px = copy(s.px), tile = s.tile, h = s.h }
  def.dress[k] = rec
  s._new = nil
  local w = self.ed:work(f)
  if w then
    w.ground = w.ground or copy(def)
    w.ground.dress = w.ground.dress or {}
    w.ground.dress[k] = copy(rec)
  end
  local G = require("src.colosseum.plus.hm.HmGround")
  local ok, why = G.rebuild()
  self.applied = self.applied + 1
  self.ed:say(ok and ("KIT: %s applied (%s #%d)"):format(k, s.room, s.mat) or ("KIT: not applied: " .. tostring(why)))
  return ok
end

-- ---- input -----------------------------------------------------------------------------------------
function K:keypressed(key)
  if not self.open then return false end
  local shift = love.keyboard.isDown("lshift", "rshift")
  local ctrl = love.keyboard.isDown("lctrl", "rctrl")
  local st = shift and 32 or 8
  local d = shift and -1 or 1
  if key == "tab" then self:step("surf", d)
  elseif key == "r" then self:step("room", d)
  elseif key == "m" then self:step("mat", d)
  elseif key == "u" then self:step("island", d)
  elseif key == "left" then self:moveRect(-st, 0, ctrl)
  elseif key == "right" then self:moveRect(st, 0, ctrl)
  elseif key == "up" then self:moveRect(0, -st, ctrl)
  elseif key == "down" then self:moveRect(0, st, ctrl)
  elseif key == "-" then self.cur.tile = math.max(4, (self.cur.tile or 32) - 4)
  elseif key == "=" then self.cur.tile = (self.cur.tile or 32) + 4
  elseif key == "return" or key == "kpenter" then self:apply()
  elseif key == "escape" or key == "k" then self.open = false
  else return false end
  return true
end

function K:gamepadpressed(b, lb)
  if not self.open then return false end
  if b == "x" then self:step("surf", lb and -1 or 1)
  elseif b == "y" then self:step("room", lb and -1 or 1)
  elseif b == "leftstick" then self:step("mat", lb and -1 or 1)
  elseif b == "rightshoulder" then self:step("island", 1)
  elseif b == "dpleft" then self:moveRect(-8, 0, lb)
  elseif b == "dpright" then self:moveRect(8, 0, lb)
  elseif b == "dpup" then self:moveRect(0, -8, lb)
  elseif b == "dpdown" then self:moveRect(0, 8, lb)
  elseif b == "a" then self:apply()
  elseif b == "b" then self.open = false
  else return false end
  return true
end

-- the preview's screen box
function K:box(L)
  local S = K.PREVIEW * (L.u or 1)
  return L.view.x + L.view.w - S - 16, L.view.y + 60, S
end

-- mouse: drag on the atlas draws the rectangle (polled: the editor owns the click events)
function K:update(dt, f)
  if not self.open then return end
  local L = f:layout()
  local bx, by, S = self:box(L)
  local mx, my = love.mouse.getPosition()
  local down = love.mouse.isDown(1)
  local s = self.cur
  local w, h = Dress.texSize(f, self:texOf(f, s))
  local inside = mx >= bx and mx <= bx + S and my >= by and my <= by + S
  if down and inside and not self.drag then self.drag = { mx, my } end
  if self.drag and down then
    local x0, y0 = math.min(self.drag[1], mx), math.min(self.drag[2], my)
    local x1, y1 = math.max(self.drag[1], mx), math.max(self.drag[2], my)
    local function tx(x) return math.floor((x - bx) / S * w + 0.5) end
    local function ty(y) return math.floor((y - by) / S * h + 0.5) end
    s.px = { math.max(0, tx(x0)), math.max(0, ty(y0)), math.max(4, tx(x1) - tx(x0)), math.max(4, ty(y1) - ty(y0)) }
  elseif self.drag and not down then self.drag = nil end
end

function K:draw(f)
  if not self.open then return end
  local g = love.graphics
  local L = f:layout()
  local bx, by, S = self:box(L)
  local s = self.cur
  local tex = self:texOf(f, s)
  local img = tex and f.texCache and f.texCache:get(tex)
  g.setColor(0, 0, 0, 0.72)
  g.rectangle("fill", bx - 8, by - 8, S + 16, S + 16)
  if img then g.setColor(1, 1, 1, 1); g.draw(img, bx, by, 0, S / img:getWidth(), S / img:getHeight()) end
  local w, h = Dress.texSize(f, tex)
  -- the islands (thin), the rectangle (thick)
  local isl = self._isl and self._isl[s.room .. "#" .. tostring(s.mat)]
  if isl then
    g.setColor(0.4, 0.9, 1, 0.5); g.setLineWidth(1)
    for i = 1, math.min(#isl, 60) do local b = isl[i]; g.rectangle("line", bx + b[1] * S, by + b[2] * S, (b[3] - b[1]) * S, (b[4] - b[2]) * S) end
  end
  if s.px then
    g.setLineWidth(3); g.setColor(1, 0.85, 0.2, 1)
    g.rectangle("line", bx + s.px[1] / w * S, by + s.px[2] / h * S, s.px[3] / w * S, s.px[4] / h * S)
  end
  -- the panel
  local fnt = f:font(13 * (L.u or 1))
  g.setFont(fnt)
  local lines = { "KIT PICKER (ORRE LOOK, disc atlas by reference)" }
  local _, def = self:room()
  for i, k in ipairs(K.SURF) do
    local r = (i == self.surf) and s or (def and def.dress and def.dress[k])
    local txt = r and ("%s #%s  px %s  tile %s%s"):format(tostring(r.room), tostring(r.mat), r.px and table.concat(r.px, ",") or "-", tostring(r.tile), r.h and ("  h " .. r.h) or "") or "(colour)"
    lines[#lines + 1] = (i == self.surf and "> " or "  ") .. k:upper() .. "  " .. txt .. ((i == self.surf and s._new) and "  (new: Enter applies)" or "")
  end
  lines[#lines + 1] = ("islands %d  island %s  applied %d"):format(isl and #isl or 0, tostring(s.island or "-"), self.applied)
  lines[#lines + 1] = "Tab surface  R room  M material  U snap island  arrows move  Ctrl+arrows size  - = tile  Enter apply  F9 export  K close"
  lines[#lines + 1] = "pad: X surface  Y room  L3 material  RB island  D-pad move (LB: size)  A apply  START export  B close"
  local px, py = L.view.x + 16, by
  local wMax = 0
  for _, l in ipairs(lines) do wMax = math.max(wMax, fnt:getWidth(l)) end
  wMax = math.min(wMax, bx - px - 24)
  -- (wrapped rows: each line takes as many rows as it wraps into)
  local wrapped, total = {}, 0
  for i, l in ipairs(lines) do local _, wl = fnt:getWrap(l, wMax); wrapped[i] = math.max(1, #wl); total = total + wrapped[i] end
  g.setColor(0, 0, 0, 0.72)
  g.rectangle("fill", px - 8, py - 8, wMax + 16, total * (fnt:getHeight() + 3) + 12)
  local y = py
  for i, l in ipairs(lines) do
    g.setColor(i == 1 and 1 or 0.9, i == 1 and 0.85 or 0.95, i == 1 and 0.3 or 0.9, 1)
    g.printf(l, px, y, wMax, "left")
    y = y + wrapped[i] * (fnt:getHeight() + 3)
  end
  g.setLineWidth(1)
  g.setColor(1, 1, 1, 1)
end

return K
