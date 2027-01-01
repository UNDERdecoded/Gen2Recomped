-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ OPEN ROAD: ONE PICTURE FOR A ROAD'S PLACES (tag "-- roadspeed1").
--
-- A dressed place (data/roadmore, RoadMore1: every piece carries rk = <site id>) is made of pieces from a dozen libraries, each with
-- small pictures of its own: road/RoadMerge baked them into one mesh, but every picture was a draw call. Here the small pictures of all
-- places of a road are laid side by side in one or two larger ones (pages) at the road's load, and every model gets a second set of
-- texture coordinates for it (M:derive): then parts that differed only in picture or colour are one draw.
--   * REPEATED pictures: a triangle that runs over the edge of its picture is cut there (corner values in between are mixed), so the
--     page holds every picture once. Pictures over MAX_AREA, special parts (layers, TEV, reflections) and thin strips keep their own.
--   * COLOURS: a part's material colour goes into its corners (GfxMaterial's rule), an ALPHAMAP NONE picture into a page without holes.
--   * THE SAME SURFACE: next-gen works per picture (material kind: GfxMatClass; relief map and its vote: GfxHeight). Once those are known
--     for every picture (M.tick, a step a frame), the relief maps are laid side by side the same way and a draw is split where kind or
--     vote differ. Until then the places have no relief, as every newly loaded picture.
--   * mip maps: pictures sit GUTTER texels apart (filled with what lies next to them in the picture) and on multiples of ALIGN, so the first
--     mip levels are texel by texel those of the picture itself.
-- ROADSPEED=0 / M.ON = false: every picture for itself, as before.

local M = {}
M.ON = not (os.getenv and os.getenv("ROADSPEED") == "0")
M.GUTTER, M.ALIGN = 16, 16
M.WIDTH, M.HEIGHT = 1024, 2048
M.MAX_AREA = 65536 -- texels of one picture's used part
M.EXTRA = 1500     -- triangles a place on average may gain for one picture (rock walls repeat theirs a dozen times: a draw of its own is cheaper)
M.SMALL = 1800     -- indices (600 triangles a place): fewer than that are no draw of their own (M.split)
M.MIN_SIDE = 32    -- (GfxSurface: smaller pictures are trims, drawn by rules of their own)
M.stats = { pages = 0, cells = 0, models = 0, before = 0, after = 0, ms = 0, finished = 0 }
local At = {}
At.__index = At
local floor, ceil, min, max = math.floor, math.ceil, math.min, math.max
local EPS = 1e-4

local function solidSet() return require("src.colosseum.render.gfx.GfxDroid60").solid end

-- pure: may this part's picture move into a page?
function M.eligible(p)
  if not p.image or p.env or (p.sphere or 0) ~= 0 or p.mask or p.blend or p.layers or p.tev or p.noZUpdate or p.sky23 then return false end
  if p.wrapS ~= "repeat" and p.wrapS ~= "clamp" or p.wrapT ~= "repeat" and p.wrapT ~= "clamp" then return false end
  local d = p.diffuse
  if not d or d[1] > 1 or d[2] > 1 or d[3] > 1 or (d[4] or 1) < 1 then return false end
  return true
end

-- pure: the colour a corner has under the game's material rule (GfxMaterial.code): v = corner colour, d = material colour
function M.tint(code, v, d)
  code = code or 0
  local cs, as = code % 3, floor(code / 3)
  local r, g, b, a
  if cs == 1 then r, g, b = d[1], d[2], d[3] elseif cs == 2 then r, g, b = v[1], v[2], v[3] else r, g, b = v[1] * d[1], v[2] * d[2], v[3] * d[3] end
  if as == 1 then a = d[4] or 1 elseif as == 2 then a = v[4] else a = v[4] * (d[4] or 1) end
  return r, g, b, a
end

-- pure: cut a polygon (corners = lists of numbers, [ax] = the coordinate) at the line [ax] = k -> the part below, the part above
local function cut(poly, ax, k)
  local lo, hi = {}, {}
  local n = #poly
  for i = 1, n do
    local a, b = poly[i], poly[i % n + 1]
    local da, db = a[ax] - k, b[ax] - k
    if da <= 0 then lo[#lo + 1] = a end
    if da >= 0 then hi[#hi + 1] = a end
    if (da < 0 and db > 0) or (da > 0 and db < 0) then
      -- (from the lower corner to the upper one, whichever comes first: both triangles at an edge find the very same point)
      local p, q, t = a, b, da / (da - db)
      if da > 0 then p, q, t = b, a, db / (db - da) end
      local v = {}
      for j = 1, #a do v[j] = p[j] + (q[j] - p[j]) * t end
      v[ax] = k
      lo[#lo + 1], hi[#hi + 1] = v, v
    end
  end
  return lo, hi
end
M._cut = cut

-- pure: a triangle cut along the whole numbers of u and v (only the axes that repeat) -> { polygon, tile u, tile v } ...
function M.tiles(tri, ru, rv)
  local out = {}
  local function along(poly, ax, on, fn)
    local a, b = math.huge, -math.huge
    for _, v in ipairs(poly) do a, b = min(a, v[ax]), max(b, v[ax]) end
    if not on then return fn(poly, 0) end
    local t0 = floor(a + EPS)
    local t1 = max(t0, ceil(b - EPS) - 1)
    for t = t0, t1 do
      local lo = poly
      if t < t1 then lo, poly = cut(poly, ax, t + 1) end
      if #lo >= 3 then fn(lo, t) end
    end
  end
  along(tri, 4, ru, function(p, tu) along(p, 5, rv, function(q, tv) out[#out + 1] = { q, tu, tv } end) end)
  return out
end

-- roadspeed2: the work may be spread over frames (road/RoadMerge, the worker): a place where the frame can be given back
local function step(what) local s = M.step; if s then s(what) end end
M._step = step

local function sourceOf(cm) return require("src.colosseum.plus.road.RoadMerge").source(cm) end

-- the pieces of one part, in the picture's own 0..1: { { corners..., } } triangles; bounds
local function pieces(p, src)
  local su, sv = p.uvScale and p.uvScale[1] or 1, p.uvScale and p.uvScale[2] or 1
  local ou, ov = p.uvOffset and p.uvOffset[1] or 0, p.uvOffset and p.uvOffset[2] or 0
  local ru, rv = p.wrapS == "repeat", p.wrapT == "repeat"
  local tri, u0, v0, u1, v1 = {}, 1, 1, 0, 0
  local memo = {}
  local function corner(j)
    local c = memo[j]
    if not c then
      c = {}
      local s = src.v[j]
      for k = 1, 13 do c[k] = s[k] or (k >= 6 and 1 or 0) end
      if not s[10] then c[10], c[11], c[12] = 0.5, 1, 0.5 end
      c[4], c[5] = c[4] * su + ou, c[5] * sv + ov
      memo[j] = c
    end
    return c
  end
  local shift = {} -- (a corner in a tile: one table, so corners stay shared)
  local function at(c, tu, tv)
    local t = shift[c]; if not t then t = {}; shift[c] = t end
    local k = tu * 4096 + tv
    local r = t[k]
    if not r then
      r = {}
      for q = 1, 13 do r[q] = c[q] end
      r[4], r[5] = c[4] - tu, c[5] - tv
      if ru then r[4] = min(1, max(0, r[4])) end
      if rv then r[5] = min(1, max(0, r[5])) end
      u0, u1, v0, v1 = min(u0, r[4]), max(u1, r[4]), min(v0, r[5]), max(v1, r[5])
      t[k] = r
    end
    return r
  end
  for i = p.first, p.first + p.count - 1, 3 do
    if (i - p.first) % 192 == 0 then step("cut") end -- roadspeed2
    for _, q in ipairs(M.tiles({ corner(src.map[i]), corner(src.map[i + 1]), corner(src.map[i + 2]) }, ru, rv)) do
      local poly = q[1]
      for k = 2, #poly - 1 do tri[#tri + 1] = { at(poly[1], q[2], q[3]), at(poly[k], q[2], q[3]), at(poly[k + 1], q[2], q[3]) } end
    end
  end
  return tri, u0, v0, u1, v1
end

-- pure: about how many triangles cutting adds to this part
function M.extra(p, src)
  local su, sv = p.uvScale and p.uvScale[1] or 1, p.uvScale and p.uvScale[2] or 1
  local ou, ov = p.uvOffset and p.uvOffset[1] or 0, p.uvOffset and p.uvOffset[2] or 0
  local ru, rv = p.wrapS == "repeat", p.wrapT == "repeat"
  local n = 0
  local v, map = src.v, src.map
  local function span(a, b, c) return max(0, ceil(max(a, b, c) - EPS) - 1 - floor(min(a, b, c) + EPS)) end
  for i = p.first, p.first + p.count - 1, 3 do
    if (i - p.first) % 3072 == 0 then step("extra") end -- roadspeed2
    local a, b, c = v[map[i]], v[map[i + 1]], v[map[i + 2]]
    if ru then n = n + 2 * span(a[4] * su + ou, b[4] * su + ou, c[4] * su + ou) end
    if rv then n = n + 2 * span(a[5] * sv + ov, b[5] * sv + ov, c[5] * sv + ov) end
  end
  return n
end

-- pure: shelves. cells = { { w, h } } (with their gutter) -> each gets x, y (multiples of ALIGN); -> height, how many found no room
function M.pack(cells, W, H)
  local order = {}
  for i, c in ipairs(cells) do order[i] = c; c.ord = i end
  table.sort(order, function(a, b) if a.h ~= b.h then return a.h > b.h end if a.w ~= b.w then return a.w > b.w end return a.ord < b.ord end)
  local function up(v) return ceil(v / M.ALIGN) * M.ALIGN end
  local x, y, row, out = 0, 0, 0, 0
  for _, c in ipairs(order) do
    local w, h = up(c.w), up(c.h)
    if x + w > W then x, y, row = 0, y + row, 0 end
    if w > W or y + h > H then c.x = nil; out = out + 1 else c.x, c.y = x, y; x = x + w; row = max(row, h) end
  end
  return y + row, out
end

-- the pages for these models (CmdlMesh objects of the places' pieces); count[mesh] = how often it stands, places = in how many places
-- hold (roadspeed2) = the worker's table: what is being made hangs there (at, cv, data), so that work cut short leaves nothing behind
function M.new(meshes, count, places, hold)
  if not (M.ON and love and love.graphics and love.graphics.newCanvas) then return nil end
  local t0 = love.timer.getTime()
  local self = setmetatable({ parts = {}, cells = {}, pages = {}, done = {} }, At)
  if hold then hold.at = self end -- roadspeed2
  local solid = solidSet()
  local TE = package.loaded["src.colosseum.tex.TexEnhance"]
  local H = require("src.colosseum.render.gfx.GfxHeight")
  local byKey = {}
  local more = {} -- picture -> triangles it would add on the road
  for _, cm in ipairs(meshes) do
    local src = sourceOf(cm)
    if src then for _, p in ipairs(cm.parts) do if M.eligible(p) then more[p.image] = (more[p.image] or 0) + M.extra(p, src) * (count and count[cm] or 1) end end end
  end
  local yield = M.yield or function() end
  for _, cm in ipairs(meshes) do
    local src = sourceOf(cm)
    yield()
    if src and not self.parts[cm] then
      self.parts[cm] = {}
      for _, p in ipairs(cm.parts) do
        local ok = M.eligible(p) and not (TE and TE.maps and TE.maps[p.image])
        local w, h
        if ok and more[p.image] > M.EXTRA * (places or 1) then ok = false; M.stats.left = (M.stats.left or 0) + 1 end
        if ok then w, h = p.image:getDimensions(); ok = min(w, h) >= M.MIN_SIDE end
        if ok then
          local tri, u0, v0, u1, v1 = pieces(p, src)
          -- the used part of the picture, whole texels, one to spare
          local x0, y0, x1, y1 = floor(u0 * w) - 1, floor(v0 * h) - 1, ceil(u1 * w) + 1, ceil(v1 * h) + 1
          if u0 < -EPS or v0 < -EPS or u1 > 1 + EPS or v1 > 1 + EPS then ok = false end -- (clamped beyond its edge)
          x0, y0, x1, y1 = max(0, x0), max(0, y0), min(w, x1), min(h, y1)
          if ok and #tri > 0 and (x1 - x0) * (y1 - y0) <= M.MAX_AREA then
            local plain = solid[p.image] or p.noTexAlpha or false
            local mips = p.image:getMipmapCount() > 1
            local mw = H.sizeFor(w, h, H.curCap or H.CAP, w)
            local key = ("%s|%s|%s|%s|%s"):format(tostring(p.image), p.wrapS, p.wrapT, plain and "s" or "a", tostring(p.noTexAlpha and not solid[p.image]))
            local c = byKey[key]
            if not c then
              c = { img = p.image, iw = w, ih = h, wS = p.wrapS, wT = p.wrapT, x0 = x0, y0 = y0, x1 = x1, y1 = y1,
                page = ("%s|%s|%g"):format(plain and "s" or "a", mips and "m" or "o", mw / w), plain = plain and true or false, mips = mips, ratio = mw / w }
              byKey[key] = c; self.cells[#self.cells + 1] = c
            else c.x0, c.y0, c.x1, c.y1 = min(c.x0, x0), min(c.y0, y0), max(c.x1, x1), max(c.y1, y1) end
            self.parts[cm][p] = { cell = c, tri = tri }
          end
        end
      end
    end
  end
  local lists, order = {}, {}
  for _, c in ipairs(self.cells) do
    if (c.x1 - c.x0) * (c.y1 - c.y0) <= 2 * M.MAX_AREA then
      if not lists[c.page] then lists[c.page] = {}; order[#order + 1] = c.page end
      -- (the picture's own grid is kept: its texel 0 lies on a multiple of ALIGN)
      c.px, c.py = c.x0 % M.ALIGN, c.y0 % M.ALIGN
      c.w, c.h = c.x1 - c.x0 + c.px + 2 * M.GUTTER, c.y1 - c.y0 + c.py + 2 * M.GUTTER
      table.insert(lists[c.page], c)
    end
  end
  local lim = love.graphics.getSystemLimits and love.graphics.getSystemLimits().texturesize or 4096
  for _, k in ipairs(order) do
    local l = lists[k]
    local r = max(1, l[1].ratio)
    local maxH = min(M.HEIGHT, floor(lim / r))
    local h = M.pack(l, M.WIDTH, maxH)
    if #l >= 2 and h > 0 then
      local pg = { key = k, w = M.WIDTH, h = h, cells = {}, ratio = l[1].ratio, plain = l[1].plain }
      for _, c in ipairs(l) do if c.x then c.on = pg; pg.cells[#pg.cells + 1] = c end end
      local ok, img = pcall(M.paint, pg, hold)
      if ok and img then
        pg.img = img; self.pages[#self.pages + 1] = pg
        if pg.plain then solid[img] = true end
      else M.lastError = tostring(img); for _, c in ipairs(pg.cells) do c.on = nil end end
    end
  end
  M.stats.pages, M.stats.cells = #self.pages, #self.cells
  M.stats.ms = (love.timer.getTime() - t0) * 1000
  return self
end

-- draw a cell's picture (or its relief map: k = map texels per texel) into the page that is the canvas now
local function lay(c, tex, k)
  local g = love.graphics
  local G = M.GUTTER
  local fm, fx, an = tex:getFilter()
  local ws, wt = tex:getWrap()
  tex:setFilter("nearest", "nearest"); tex:setWrap(c.wS, c.wT)
  local tw, th = tex:getDimensions()
  local sx, sy = tw / c.iw, th / c.ih -- (its own texels per texel of the picture)
  local x, y, w, h = c.x0 - G, c.y0 - G, c.x1 - c.x0 + 2 * G, c.y1 - c.y0 + 2 * G
  g.draw(tex, g.newQuad(x * sx, y * sy, w * sx, h * sy, tw, th), (c.x + c.px) * k, (c.y + c.py) * k, 0, k / sx, k / sy)
  tex:setFilter(fm, fx, an); tex:setWrap(ws, wt)
end

function M.paint(pg, hold)
  hold = hold or {} -- roadspeed2
  step("page")
  local g = love.graphics
  local cv = g.newCanvas(pg.w, pg.h, { dpiscale = 1 })
  g.push("all")
  local ok, e = pcall(function()
    g.setCanvas(cv); g.clear(0, 0, 0, pg.plain and 1 or 0)
    g.origin(); g.setScissor(); g.setShader(); g.setDepthMode(); g.setMeshCullMode("none"); g.setBlendMode("replace", "premultiplied"); g.setColor(1, 1, 1, 1)
    for _, c in ipairs(pg.cells) do lay(c, c.img, 1) end
    if pg.plain then g.setColorMask(false, false, false, true); g.rectangle("fill", 0, 0, pg.w, pg.h); g.setColorMask() end
  end)
  g.pop()
  if not ok then cv:release(); error(e, 0) end
  hold.cv = cv; step("page drawn") -- roadspeed2
  local d = cv:newImageData()
  cv:release()
  hold.cv, hold.data = nil, d; step("page read") -- roadspeed2
  local s = pg.cells[1].img
  local img = g.newImage(d, { mipmaps = s:getMipmapCount() > 1 })
  d:release(); hold.data = nil
  local a, b, an = s:getFilter()
  img:setFilter(a, b, an)
  if img:getMipmapCount() > 1 then pcall(img.setMipmapFilter, img, (s:getMipmapFilter())) end
  img:setWrap("clamp", "clamp")
  return img
end

local WHITE = { 1, 1, 1, 1 }
local DROP = { first = true, count = true, gxDiffuse = true, centroid = true, depth = true }
-- a model as the bake sees it: the same shape, its parts on the pages (or itself, when nothing of it can move)
function At:derive(cm)
  local d = self.done[cm]
  if d then return d end
  d = cm
  local src = sourceOf(cm)
  local ps = src and self.parts[cm]
  if ps and not cm.tevParts then
    local MEAS = require("src.colosseum.plus.road.RoadMerge")._MEASURE
    local v, map, parts, any = {}, {}, {}, false
    for _, p in ipairs(cm.parts) do
      local e = ps[p]
      local c = e and e.cell.on and e.cell or nil
      local np = {}
      for k, val in pairs(p) do if not DROP[k] and not MEAS[k] then np[k] = val end end
      np.first = #map + 1
      local seen = {}
      if c then
        any = true
        local W, H = c.on.w, c.on.h
        local ax, ay = c.x + c.px + M.GUTTER - c.x0, c.y + c.py + M.GUTTER - c.y0
        for ti, t in ipairs(e.tri) do
          if ti % 256 == 0 then step("derive") end -- roadspeed2
          for i = 1, 3 do
            local q = t[i]
            local ix = seen[q]
            if not ix then
              local r, g, b, a = M.tint(p.gxCode, { q[6], q[7], q[8], q[9] }, p.diffuse)
              if p.noTexAlpha and not p.translucent then a = 1 end
              v[#v + 1] = { q[1], q[2], q[3], (ax + q[4] * c.iw) / W, (ay + q[5] * c.ih) / H, r, g, b, a, q[10], q[11], q[12], q[13] }
              ix = #v; seen[q] = ix
            end
            map[#map + 1] = ix
          end
        end
        np.image, np.wrapS, np.wrapT, np.uvScale, np.uvOffset = c.on.img, "clamp", "clamp", { 1, 1 }, { 0, 0 }
        np.diffuse = WHITE
        np.gxCode, np.gxMode = 0, 4
        if not p.translucent then
          np._ta, np.noTexAlpha, np.colormap40, np.peSrc, np.alphaCut = nil, nil, nil, nil, nil
          if p.zRec and p.zFunc == "lequal" and p.zWrite == true then np.zRec, np.zFunc, np.zWrite, np.xluZ = nil, nil, nil, nil end
        end
        np.ngKind = p.ngKind or "stone"
        np.rec1 = false
        np.src1 = nil
        d = nil
      else
        -- (a part that keeps its picture, or has none: only its colour goes into its corners, where the rule allows it)
        local df = p.diffuse
        local bake = df and (df[1] ~= 1 or df[2] ~= 1 or df[3] ~= 1) and (p.gxCode or 0) == 0 and not p.env and (p.sphere or 0) == 0 and not p.tev and not p.layers and df and df[1] <= 1 and df[2] <= 1 and df[3] <= 1
        for i = p.first, p.first + p.count - 1 do
          if (i - p.first) % 1024 == 0 then step("derive") end -- roadspeed2
          local j = src.map[i]
          local ix = seen[j]
          if not ix then
            local s = src.v[j]
            if bake then
              local n = {}
              for k = 1, 13 do n[k] = s[k] end
              n[6], n[7], n[8] = (s[6] or 1) * df[1], (s[7] or 1) * df[2], (s[8] or 1) * df[3]
              s = n
            end
            v[#v + 1] = s; ix = #v; seen[j] = ix
          end
          map[#map + 1] = ix
        end
        if bake then np.diffuse = { 1, 1, 1, df[4] or 1 }; any = true end
        np.gxDiffuse = nil
      end
      np.count = #map - np.first + 1
      -- what the draw asks its source part for every frame (RoadMerge.draw): the light switch lives on the model's own part
      np.live1, np.cell1 = p, c
      if np.count > 0 then parts[#parts + 1] = np end
    end
    if any then
      d = { info = cm.info, parts = parts, mesh = cm.mesh, tevParts = nil, _mergeSrc = { n = #v, v = v, map = map }, vertices = #v, triangles = #map / 3 }
      M.stats.models = M.stats.models + 1
      M.stats.before, M.stats.after = M.stats.before + #src.map / 3, M.stats.after + #map / 3
    else d = cm end
  end
  self.done[cm] = d
  return d
end

-- ---- the surfaces --------------------------------------------------------------------------------------------------------
-- what the kinds and relief maps depend on besides the pictures
local function sigNow()
  local G = package.loaded["src.colosseum.render.gfx.Gfx"]
  local fr = G and G.frame
  local s = fr and fr.surf
  if not s then return nil end
  local H = require("src.colosseum.render.gfx.GfxHeight")
  return ("%s|%s|%s|%s"):format(tostring(fr.ng), tostring(s.on), tostring(s.mode), tostring(H.sig("groove"))), s.on and s.mode ~= "store" and fr.ng, fr
end
M._sig = sigNow

-- a step a frame (RoadMerge.draw, inside the next-gen frame): -> true when a group's draws were ordered anew
function At:tick(groups, f)
  self.n = (self.n or 0) + 1
  local want, relief, fr = sigNow()
  if not want then return false end
  if self.sig == want then
    if self.n % 60 ~= 0 then return false end
    for _, c in ipairs(self.cells) do -- (a relief map let go or built anew: laid out again)
      if c.on and c.rec and require("src.colosseum.render.gfx.GfxHeight").maps[c.img] ~= c.rec then self.sig = nil; break end
    end
    return false
  end
  if self.n % 4 ~= 0 then return false end
  local MC, H = require("src.colosseum.render.gfx.GfxMatClass"), require("src.colosseum.render.gfx.GfxHeight")
  local ready = true
  for _, c in ipairs(self.cells) do
    if c.on then
      if not MC.statsOf(c.img) then ready = false end
      c.rec = nil
      if relief then
        local rec, never = H.get(c.img, c.iw, "groove", f)
        if rec then c.rec = rec elseif not never then ready = false end
      end
    end
  end
  if not ready then return false end
  for _, pg in ipairs(self.pages) do
    if pg.map then pcall(pg.map.release, pg.map); pg.map = nil end
    local any = false
    for _, c in ipairs(pg.cells) do if c.rec then any = true end end
    if any then
      local ok, e = pcall(M.relief, pg)
      if not ok then M.lastError = tostring(e); pg.map = nil end
    end
  end
  for _, g in ipairs(groups) do M.splitGroup(g, fr) end
  self.sig = want
  M.stats.finished = M.stats.finished + 1
  return true
end

function M.splitGroup(g, fr) -- (roadspeed2: its own function, for a place that is finished later)
  local MC = require("src.colosseum.render.gfx.GfxMatClass")
  local st = { drawEnv = true, roomName = fr.roomName, owner = fr.owner }
  for i = 1, 3 do
    local o = i == 1 and g.obj or i == 2 and g.far1 or i == 3 and g.obOrig ~= g.obj and g.obOrig -- (obOrig: OutpostClear keeps the first bake)
    if o and o.at1 then local ok, e = pcall(M.split, o, st, MC); if not ok then M.lastError = tostring(e) end end
  end
end

-- roadspeed2: may a newly baked place be shown? "plain" = as it is (no next-gen surfaces now), "split" = the surfaces are known, false = not yet
function At:ready()
  local want, _, fr = sigNow()
  if not want then return "plain" end
  return self.sig == want and "split", fr
end

function M.relief(pg)
  local g = love.graphics
  local k = pg.ratio
  local w, h = floor(pg.w * k + 0.5), floor(pg.h * k + 0.5)
  local cv = g.newCanvas(w, h, { mipmaps = "auto", dpiscale = 1 })
  g.push("all")
  local ok, e = pcall(function()
    g.setCanvas(cv); g.clear(0.5, 0.5, 1, 1)
    g.origin(); g.setScissor(); g.setShader(); g.setDepthMode(); g.setMeshCullMode("none"); g.setBlendMode("replace", "premultiplied"); g.setColor(1, 1, 1, 1)
    for _, c in ipairs(pg.cells) do if c.rec then lay(c, c.rec.map, k); pg.like = c.rec.map end end
  end)
  g.pop()
  if not ok then cv:release(); error(e, 0) end
  local a, b, an = pg.like:getFilter()
  cv:setFilter(a, b, an); pcall(cv.setMipmapFilter, cv, "linear")
  cv:setWrap("clamp", "clamp")
  pg.map = cv
end

-- the draws of a baked mesh split by surface: obj.at1 = { ib = its indices (ByteData), n, parts = { part, runs = { first (from 0), count, derived part, rank, box } } }
function M.split(obj, st, MC)
  local ffi = require("ffi")
  local at = obj.at1
  local out = love.data.newByteData(at.n * 4)
  local s, d = nil, ffi.cast("uint32_t*", out:getFFIPointer())
  if at.ib then s = ffi.cast("uint32_t*", at.ib:getFFIPointer()) else -- (a second time, the settings changed: read back from the mesh)
    s = ffi.new("uint32_t[?]", at.n)
    for i, v in ipairs(obj.mesh:getVertexMap()) do s[i - 1] = v - 1 end
  end
  local w, parts = 0, {}
  for _, b in ipairs(at.parts) do
    local cls, order = {}, {}
    for _, r in ipairs(b.runs) do
      local c = r[3].cell1
      local k, kind = "", nil
      if c then
        local p = r[3].live1
        local okK, kd = pcall(MC.kindOf, st, p, c.img)
        kind = okK and kd or "stone"
        local vo = c.rec and c.rec.vote
        k = ("%s|%s|%s|%s"):format(kind, tostring(c.rec ~= nil), tostring(vo and vo.light and true), tostring(vo and vo.tiled ~= false)) -- (vote.dark is only told to the debug view)
      end
      local q = cls[k]
      if not q then q = { runs = {}, kind = kind, cell = c }; cls[k] = q; order[#order + 1] = q end
      q.runs[#q.runs + 1] = r
    end
    -- (a surface that covers next to nothing - a sign's board, a pad's rim - is drawn with the largest of its kind rather than alone)
    if #order > 1 then
      local big
      for _, q in ipairs(order) do q.n = 0; for _, r in ipairs(q.runs) do q.n = q.n + r[2] end; if not big or q.n > big.n then big = q end end
      local keep = {}
      for _, q in ipairs(order) do
        local to = q ~= big and q.n < M.SMALL and big or nil
        if to then for _, e in ipairs(order) do if e ~= q and e.kind == q.kind and e.n >= M.SMALL and (to.kind ~= q.kind or e.n > to.n) then to = e end end end
        if to and to.cell and q.cell then for _, r in ipairs(q.runs) do to.runs[#to.runs + 1] = r end else keep[#keep + 1] = q end
      end
      for _, q in ipairs(keep) do table.sort(q.runs, function(x, y) if x[4] ~= y[4] then return x[4] > y[4] end return x[1] < y[1] end) end
      order = keep
    end
    for _, q in ipairs(order) do
      local np = {}
      for k, v in pairs(b.part) do np[k] = v end
      np.first, np.bb60 = w + 1, nil
      np.lim1 = {}
      for _, r in ipairs(q.runs) do
        ffi.copy(d + w, s + r[1], r[2] * 4)
        r[1] = w
        w = w + r[2]
        local b, e = np.bb60, r[5]
        if not b then b = { e[1], e[2], e[3], e[4], e[5], e[6], np.first, 0 }; np.bb60 = b end
        for i = 1, 3 do b[i], b[i + 3] = min(b[i], e[i]), max(b[i + 3], e[i + 3]) end
        np.lim1[r[4]] = w - np.first + 1
      end
      np.count = w - np.first + 1
      np.bb60[8] = np.count
      if q.cell then
        np.ngKind = q.kind
        local rec, pg = q.cell.rec, q.cell.on
        np.rec1 = rec and pg.map and { map = pg.map, w = pg.map:getWidth(), h = pg.map:getHeight(), vote = rec.vote, k = pg.ratio } or false
      end
      parts[#parts + 1] = np
    end
  end
  obj.mesh:setVertexMap(out, "uint32")
  if at.ib then at.ib:release() end
  at.ib = out -- roadspeed2: kept (4 bytes an index): a change of the settings on the road read a million numbers back from the mesh
  M.adopt(obj, parts)
end

-- a mesh takes these draws; obj.lv1[k] = the same mesh with only what is still seen at reach k (1 = everything)
function M.adopt(obj, parts)
  table.sort(parts, function(x, y)
    if x.translucent ~= y.translucent then return not x.translucent end
    return x.first < y.first
  end)
  obj.parts, obj._gxList, obj.lv1, obj._box60 = parts, nil, nil, nil
end

-- the version of a mesh for a camera from which only pieces with a reach of at least `rank` are seen
function M.level(obj, rank)
  if rank <= 1 or not obj.at1 then return obj end
  local lv = obj.lv1; if not lv then lv = {}; obj.lv1 = lv end
  local o = lv[rank]
  if o then return o end
  local parts = {}
  for _, p in ipairs(obj.parts) do
    local n = 0
    for r, c in pairs(p.lim1 or {}) do if r >= rank and c > n then n = c end end
    if not p.lim1 then n = p.count end
    if n > 0 then
      local q = {}
      for k, v in pairs(p) do q[k] = v end
      q.count = n
      if p.bb60 then local b = p.bb60; q.bb60 = { b[1], b[2], b[3], b[4], b[5], b[6], q.first, n } end
      parts[#parts + 1] = q
    end
  end
  o = {}
  for k, v in pairs(obj) do o[k] = v end
  o.parts, o._gxList, o.lv1, o.at1, o.sorted, o._out60, o._box60 = parts, nil, nil, nil, nil, nil, nil
  lv[rank] = setmetatable(o, getmetatable(obj))
  return lv[rank]
end

function At:release()
  for _, pg in ipairs(self.pages) do
    if pg.img then solidSet()[pg.img] = nil; pcall(pg.img.release, pg.img); pg.img = nil end
    if pg.map then pcall(pg.map.release, pg.map); pg.map = nil end
  end
  self.pages, self.cells, self.parts, self.done = {}, {}, {}, {}
end

return M
