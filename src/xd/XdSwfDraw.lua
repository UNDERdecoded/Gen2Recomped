-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: DRAWING A 0x30 SET'S TIMELINE (round 4; XdSwf30 reads it).
--
--   local D = XdSwfDraw.new(bytes)       -- parse + decode the pictures (love images)
--   D:play("start", "window")             -- play from a label up to (not including) another
--   D:loop("end", "window")               -- then loop between two labels
--   D:update(dt); D:draw(ox, oy, k)       -- the set's 640 x 480 screen at (ox, oy), scale k
-- Sprites run their own frame counter from the frame they were placed on and
-- loop. Picture fills draw the picture through the fill matrix (1/20 px per
-- unit, as the set stores it); solid and gradient fills draw the outlines'
-- polygons (gradients by colour at the vertices); colour transforms multiply
-- (the adds are 0 in every set seen and are not drawn).

local S = require("src.xd.XdSwf30")
local D = {}
D.__index = D

function D.new(bytes, opts)
  local mv, why = S.parse(bytes)
  if not mv then return nil, why end
  local self = setmetatable({ mv = mv, opts = opts or {}, images = {}, polys = {}, frame = 1, t = 0, playing = false,
    player = S.player(mv.main) }, D)
  local P = require("src.xd.XdPic30")
  for id, r in pairs(mv.pics) do
    local ok, img = pcall(function()
      local w, h, px = P.decode(bytes, r)
      local data = love.image.newImageData(w, h, "rgba8", px)
      if w <= 16 and h <= 16 then -- a colour swatch (the full-screen fades): its colour fills the whole window
        self.solid = self.solid or {}
        self.solid[id] = { data:getPixel(0, 0) }
      end
      local im = love.graphics.newImage(data)
      im:setFilter("linear", "linear")
      return im
    end)
    if ok and img then self.images[id] = img end
  end
  return self
end

function D:label(name) return self.mv.main.labels[name] end

-- play frames [from, to) once, then stop at to - 1 (or loop when loop = true); names or numbers
function D:play(from, to, loop)
  local L = self.mv.main.labels
  local a = type(from) == "number" and from or L[from] or 1
  local b = (type(to) == "number" and to or L[to] or (self.mv.frames + 1)) - 1
  self.from, self.to, self.looping, self.frame, self.t, self.playing = a, math.max(a, b), loop and true or false, a, 0, true
  self.done = false
end
function D:loop(from, to) self:play(from, to, true) end

function D:update(dt)
  if not self.playing then return end
  self.t = self.t + (dt or 0) * (self.mv.fps or 60)
  self.clock = (self.clock or 0) + (dt or 0) * (self.mv.fps or 60)
  while self.t >= 1 do
    self.t = self.t - 1
    if self.frame < self.to then self.frame = self.frame + 1
    elseif self.looping then self.frame = self.from
    else self.done = true; break end
  end
end

-- ---- drawing ------------------------------------------------------------------------------------
local function transform(m)
  local t = love.math.newTransform()
  t:setMatrix(m[1], m[3], 0, m[5], m[2], m[4], 0, m[6], 0, 0, 1, 0, 0, 0, 0, 1)
  return t
end

local function fillColour(f, cx)
  local c = f.colour or (f.stops and f.stops[1] and f.stops[1].colour) or { 255, 255, 255, 255 }
  local r, g, b, a = c[1] / 255, c[2] / 255, c[3] / 255, c[4] / 255
  if cx then r, g, b, a = r * cx[2], g * cx[3], b * cx[4], a * cx[1] end
  return r, g, b, a
end

-- an outline's triangles (cached per shape / outline)
function D:_tris(sh, k, o)
  local key = sh.id * 64 + k
  local t = self.polys[key]
  if t == nil then
    local pts = {}
    for i = 1, #o.points do pts[i] = o.points[i] end
    local n = #pts
    if n >= 4 and pts[1] == pts[n - 1] and pts[2] == pts[n] then pts[n], pts[n - 1] = nil, nil end
    local ok, tris = pcall(love.math.triangulate, pts)
    t = ok and tris or false
    self.polys[key] = t
  end
  return t
end

local function gradColour(f, x, y)
  -- the gradient square spans -819.2 .. 819.2 px on x in the gradient's own space
  local m = f.m
  local a, b, c, d = m[1] / 20, m[2] / 20, m[3] / 20, m[4] / 20
  local det = a * d - b * c
  local gx = 0
  if det ~= 0 then
    local px, py = x - m[5], y - m[6]
    gx = (d * px - c * py) / det
  end
  local r = math.max(0, math.min(255, (gx + 819.2) / 1638.4 * 255))
  local st = f.stops
  local lo, hi = st[1], st[#st]
  for i = 1, #st - 1 do if r >= st[i].ratio and r <= st[i + 1].ratio then lo, hi = st[i], st[i + 1] end end
  local u = hi.ratio > lo.ratio and (r - lo.ratio) / (hi.ratio - lo.ratio) or 0
  u = math.max(0, math.min(1, u))
  local out = {}
  for i = 1, 4 do out[i] = (lo.colour[i] + (hi.colour[i] - lo.colour[i]) * u) / 255 end
  return out
end

-- a picture fill's texture coordinates: the inverse of the fill matrix (1/20 px units -> pixels)
local function uvOf(f, im)
  local m = f.m
  local a, b, c, d = m[1] / 20, m[2] / 20, m[3] / 20, m[4] / 20
  local det = a * d - b * c
  if det == 0 then return nil end
  local iw, ih = im:getDimensions()
  return function(x, y)
    local px, py = x - m[5], y - m[6]
    return (d * px - c * py) / det / iw, (-b * px + a * py) / det / ih
  end
end

function D:_shape(sh, m, cx)
  local g = love.graphics
  local r, gg, b, a = 1, 1, 1, 1
  if cx then r, gg, b, a = cx[2], cx[3], cx[4], cx[1] end
  if a <= 0.003 then return end
  for k, o in ipairs(sh.outlines) do
    local f = o.style
    local tris = f and self:_tris(sh, k, o)
    if tris and #tris > 0 then
      g.push()
      g.applyTransform(transform(m))
      local im = f.pic and self.images[f.pic]
      local sw = f.pic and self.solid and self.solid[f.pic]
      local box = sh.box
      if sw and box and box[1] <= 0 and box[2] <= 0 and box[3] >= 640 and box[4] >= 480 and self.window then
        -- a full-screen swatch: past the 4:3 screen too (the window may be wider)
        g.pop()
        g.push()
        g.origin()
        g.setColor(sw[1] * r, sw[2] * gg, sw[3] * b, sw[4] * a)
        g.rectangle("fill", 0, 0, self.window[1], self.window[2])
      elseif f.pic then
        -- a clipped picture fill: the outline textured through the fill matrix; outside the
        -- picture its edge pixels repeat (the texture clamps), as the movie format draws it
        local uv = im and uvOf(f, im)
        if uv then
          self.meshes = self.meshes or {}
          local key = sh.id * 64 + k
          local mesh = self.meshes[key]
          if not mesh then
            local verts = {}
            for _, tr in ipairs(tris) do
              for v = 0, 2 do
                local x, y = tr[v * 2 + 1], tr[v * 2 + 2]
                local u, w = uv(x, y)
                verts[#verts + 1] = { x, y, u, w, 1, 1, 1, 1 }
              end
            end
            mesh = g.newMesh(verts, "triangles", "static")
            mesh:setTexture(im)
            self.meshes[key] = mesh
          end
          g.setColor(r, gg, b, a)
          g.draw(mesh)
        end
      elseif f.stops and #f.stops >= 2 then
        local verts = {}
        for _, tr in ipairs(tris) do
          for v = 0, 2 do
            local x, y = tr[v * 2 + 1], tr[v * 2 + 2]
            local c = gradColour(f, x, y)
            if cx then c[1], c[2], c[3], c[4] = c[1] * cx[2], c[2] * cx[3], c[3] * cx[4], c[4] * cx[1] end
            verts[#verts + 1] = { x, y, 0, 0, c[1], c[2], c[3], c[4] }
          end
        end
        local mesh = g.newMesh(verts, "triangles", "stream")
        g.setColor(1, 1, 1, 1)
        g.draw(mesh)
        mesh:release()
      else
        g.setColor(fillColour(f, cx))
        for _, tr in ipairs(tris) do g.polygon("fill", tr) end
      end
      g.pop()
    end
  end
end

-- draw a timeline's display list with a parent matrix / colour transform
function D:_list(list, m, cx, mainFrame)
  for _, depth in ipairs(S.depths(list)) do
    local e = list[depth]
    local em = e.m and S.mul(m, e.m) or m
    local ecx = S.cxmul(cx, e.cx)
    local visible = not ecx or ecx[1] > 0.003
    local ch = e.char
    if visible and ch then
      local sh = self.mv.shapes[ch]
      if sh then self:_shape(sh, em, ecx)
      else
        local sp = self.mv.sprites[ch]
        if sp and #sp.frames > 0 then
          local age = math.max(0, mainFrame - (e.born or mainFrame))
          local f = age % #sp.frames + 1
          self.sprites = self.sprites or {}
          local key = e.key or tostring(e)
          local pl = self.sprites[key]
          if not pl then pl = S.player(sp); self.sprites[key] = pl end
          self:_list(pl:to(f), em, ecx, mainFrame)
        elseif self.images[ch] then
          local r, gg, b, a = 1, 1, 1, 1
          if ecx then r, gg, b, a = ecx[2], ecx[3], ecx[4], ecx[1] end
          love.graphics.setColor(r, gg, b, a)
          love.graphics.push(); love.graphics.applyTransform(transform(em)); love.graphics.draw(self.images[ch]); love.graphics.pop()
        end
      end
    end
  end
end

-- the frame's absolute clock for sprites: sprites age with the main timeline's own frame count,
-- and in a loop they keep running (the loop's turns are added)
function D:draw(ox, oy, k)
  local list = self.player:to(self.frame)
  local clockFrame = math.floor(self.clock or 0) + 1
  -- sprites placed before now: age by the running clock (a held / looping section keeps them moving)
  local m = { k, 0, 0, k, ox, oy }
  self.window = { love.graphics.getDimensions() }
  -- a sprite's age counts from the first frame its depth showed it (kept across loops of a section)
  self._born = self._born or {}
  local seen = {}
  for _, depth in ipairs(S.depths(list)) do
    local e = list[depth]
    if e.char and self.mv.sprites[e.char] then
      local key = depth .. ":" .. e.char
      seen[key] = true
      self._born[key] = self._born[key] or clockFrame
      e.born, e.key = self._born[key], key
    end
  end
  for key in pairs(self._born) do if not seen[key] then self._born[key] = nil end end
  self:_list(list, m, nil, clockFrame)
  love.graphics.setColor(1, 1, 1, 1)
end

function D:release()
  for _, im in pairs(self.images) do pcall(im.release, im) end
  for _, me in pairs(self.meshes or {}) do pcall(me.release, me) end
  self.images, self.meshes = {}, {}
end

return D
