-- e3ds3: port of 3ds_port/scripts/voxel_cable.py (Emerald 3DS dev 3410f93):
-- the cable car's poles and cable (Route 112, Mt. Chimney) as models. See
-- the Python docstring; names are the same (no main).
--
-- Lua shapes:
--   * drawn(layout) -> py.dict, key y*65536 + x (insertion order as Python's
--     dict) -> {x, y, rgb, kind}
--   * a pole: {cell = {x, y}, rect = {x, y, 1, 3}, pixels = array of {x, y},
--     top, bottom, axis, foot, x0, x1}
--   * a span: {pixels = array of {x, y}, line = {a, b}, a = end, b = end,
--     x0, x1}; an end = {kind, x, h, cell}
--   * spec tables as voxel_building_specs.lua's (parts a function; owned
--     {[py.key(i, j)] = {i, j}}; at = {{lid, x, y}}; span 6 numbers)
-- Set order: _components floods in a fixed order where Python pops a set;
-- only the order of poles sharing one axis could show it (none drawn).

local V, S, M = ...
M = M or {}
local py = V.require("bake/py")
local Image = V.require("bake/Image")
local bit = require("bit")
local band, bor, bnot, rshift = bit.band, bit.bor, bit.bnot, bit.rshift
local floor = math.floor

local function vbm() return S.import("voxel_building") end

M.SECONDARY = "gTileset_Lavaridge"
M.PALETTE = 8
local PALETTE = 8
local POLE_TILES = { [521] = true, [522] = true, [537] = true, [538] = true,
                     [553] = true, [554] = true, [569] = true, [570] = true }
local CABLE_TILES = { [768] = true, [769] = true, [784] = true, [785] = true, [786] = true }
M.POLE_TILES, M.CABLE_TILES = POLE_TILES, CABLE_TILES

M.RADIUS_BAR = 2.5
M.BAR_DROP = 3.0
M.RADIUS_POST = 3.0
M.RADIUS_FOOT = 4.0
M.SLEEVE_AT = 23
M.SQUASH = 0.75
M.FRONT = 1.0
M.RADIUS_CABLE = 1.25
local RADIUS_BAR, BAR_DROP, RADIUS_POST, RADIUS_FOOT = 2.5, 3.0, 3.0, 4.0
local SLEEVE_AT, SQUASH, FRONT, RADIUS_CABLE = 23, 0.75, 1.0, 1.25

function M._layouts()
  local out = {}
  for _, e in ipairs(vbm()._layouts_json()) do
    if e.id and e.id ~= "" and e.secondary_tileset == M.SECONDARY and e.blockdata_filepath ~= nil then
      out[#out + 1] = e
    end
  end
  return out
end

local function pkey(x, y) return y * 65536 + x end

function M.drawn(layout)
  local out = py.dict()
  for cy = 0, layout.h - 1 do
    for cx = 0, layout.w - 1 do
      local m = layout:metatile(cx, cy)
      local ent = layout:entries(m)
      local kinds, any = {}, false
      for q = 0, 3 do
        local e = ent[5 + q]
        local t, pal = band(e, 0x3FF), band(rshift(e, 12), 0xF)
        local k = false
        if POLE_TILES[t] and pal == PALETTE then k = "pole"
        elseif CABLE_TILES[t] and pal == PALETTE then k = "cable" end
        kinds[q + 1] = k
        if k then any = true end
      end
      if any then
        local up = layout:cell_image(m, { 1 }):convert("RGBA")
        local lo = layout:cell_image(m, { 0 }):convert("RGBA")
        for j = 0, 15 do
          for i = 0, 15 do
            local kind = kinds[floor(j / 8) * 2 + floor(i / 8) + 1]
            if kind and up:getalpha(i, j) >= 128 and up:getrgb(i, j) ~= lo:getrgb(i, j) then
              local x, y = cx * 16 + i, cy * 16 + j
              out:set(pkey(x, y), { x, y, up:getrgb(i, j), kind })
            end
          end
        end
      end
    end
  end
  return out
end

-- 8-connected components of an array of {x, y}: array of arrays
function M._components(pixels)
  local left = {}
  for _, p in ipairs(pixels) do left[pkey(p[1], p[2])] = p end
  local out = {}
  for _, start in ipairs(pixels) do
    local sk = pkey(start[1], start[2])
    if left[sk] then
      left[sk] = nil
      local comp, todo = { start }, { start }
      while #todo > 0 do
        local p = todo[#todo]
        todo[#todo] = nil
        for dx = -1, 1 do
          for dy = -1, 1 do
            local nk = pkey(p[1] + dx, p[2] + dy)
            local n = left[nk]
            if n then
              left[nk] = nil
              comp[#comp + 1] = n
              todo[#todo + 1] = n
            end
          end
        end
      end
      out[#out + 1] = comp
    end
  end
  return out
end

function M.find(layout_id)
  local vb = vbm()
  local layout = vb.LayoutArt(layout_id)
  local px = M.drawn(layout)
  if px:len() == 0 then return {}, {} end
  local polepx, cable = {}, {}
  for _, d in px:iter() do
    if d[4] == "pole" then polepx[#polepx + 1] = { d[1], d[2] } else cable[#cable + 1] = { d[1], d[2] } end
  end
  local poles = {}
  for _, comp in ipairs(M._components(polepx)) do
    local minx, maxx, miny, maxy = math.huge, -math.huge, math.huge, -math.huge
    for _, p in ipairs(comp) do
      if p[1] < minx then minx = p[1] end
      if p[1] > maxx then maxx = p[1] end
      if p[2] < miny then miny = p[2] end
      if p[2] > maxy then maxy = p[2] end
    end
    local cx = floor(floor((minx + maxx) / 2) / 16)
    local fy = floor(maxy / 16)
    poles[#poles + 1] = {
      cell = { cx, fy }, rect = { cx, fy - 2, 1, 3 }, pixels = comp,
      top = miny, bottom = maxy, axis = cx * 16 + 8.0,
      foot = maxy - FRONT - RADIUS_FOOT * SQUASH + 0.5,
      x0 = cx * 16, x1 = cx * 16 + 16,
    }
  end
  poles = py.sorted(poles, function(p) return p.axis end)
  local W = layout.w * 16
  local bounds = { { -1, nil } }
  for _, p in ipairs(poles) do bounds[#bounds + 1] = { p.x0, p } end
  bounds[#bounds + 1] = { W + 1, nil }
  local spans = {}
  for bi = 1, #bounds - 1 do
    local pa = bounds[bi][2]
    local xb, pb = bounds[bi + 1][1], bounds[bi + 1][2]
    local lo = pa and pa.x1 or 0
    local hi = xb
    local pts = {}
    for _, p in ipairs(cable) do
      if lo <= p[1] and p[1] < hi then pts[#pts + 1] = p end
    end
    if #pts > 0 then
      local cols, xs = {}, {}
      for _, p in ipairs(pts) do
        local c = cols[p[1]]
        if not c then c = {}; cols[p[1]] = c; xs[#xs + 1] = p[1] end
        c[#c + 1] = p[2]
      end
      table.sort(xs)
      local vs, cxs = {}, {}
      for i, x in ipairs(xs) do
        local s = 0
        for _, y in ipairs(cols[x]) do s = s + y end
        vs[i] = s / #cols[x] + 0.5
        cxs[i] = x + 0.5
      end
      local n = #xs
      local mx, mv = py.sum(cxs) / n, py.sum(vs) / n
      local sq, cr = {}, {}
      for i = 1, n do
        local dx = cxs[i] - mx
        sq[i] = dx * dx
        cr[i] = dx * (vs[i] - mv)
      end
      local sxx = py.sum(sq)
      local b = sxx ~= 0 and py.sum(cr) / sxx or 0.0
      local a = mv - b * mx
      local minxs, maxxs = xs[1], xs[#xs]
      local function endof(pole, side)
        if pole ~= nil then
          local x = pole.axis
          return { "pole", x, pole.foot - (a + b * x), pole.cell }
        end
        if (side == 0 and minxs == 0) or (side == 1 and maxxs == W - 1) then
          local x = side == 0 and 0.0 or W + 0.0
          local X = side == 0 and 0 or layout.w - 1
          local yv = a + b * x
          if not (yv >= 0) then yv = 0 end            -- max(a + b x, 0)
          yv = math.min(yv, layout.h * 16 - 1)
          return { "edge", x, nil, { X, floor(py.int(yv) / 16) } }
        end
        return { "free", (side == 0 and minxs or maxxs + 1) + 0.0, nil, nil }
      end
      local ea, eb = endof(pa, 0), endof(pb, 1)
      if ea[1] == "pole" or eb[1] == "pole" then
        if ea[1] ~= "pole" then
          ea = { ea[1], ea[2], eb[3], ea[1] == "edge" and ea[4] or eb[4] }
        end
        if eb[1] ~= "pole" then
          eb = { eb[1], eb[2], ea[3], eb[1] == "edge" and eb[4] or ea[4] }
        end
        spans[#spans + 1] = { pixels = pts, line = { a, b }, a = ea, b = eb, x0 = minxs, x1 = maxxs + 1 }
      end
    end
  end
  return poles, spans
end

local _TWINS = {}

function M.overlay_twins(art)
  local vb = vbm()
  local tkey = tostring(art.primary) .. "|" .. tostring(art.secondary) .. "|" .. tostring(art.id)
  local hit = _TWINS[tkey]
  if hit ~= nil then return hit end
  local out = {}
  if art.secondary == M.SECONDARY then
    local count = {}
    for _, b in ipairs(art.blocks) do
      local m = band(b, 0x3FF)
      count[m] = (count[m] or 0) + 1
    end
    local ids = {}
    for m = 0, vb.NUM_PRIMARY - 1 do ids[#ids + 1] = m end
    for m = vb.NUM_PRIMARY, vb.NUM_PRIMARY + floor(#art.sm / 8) - 1 do ids[#ids + 1] = m end
    local overlays, is_overlay = {}, {}
    for _, m in ipairs(ids) do
      local ents = art:entries(m)
      for e = 5, #ents do
        local en = ents[e]
        local t = band(en, 0x3FF)
        if (POLE_TILES[t] or CABLE_TILES[t]) and band(rshift(en, 12), 0xF) == PALETTE then
          overlays[#overlays + 1] = m
          is_overlay[m] = true
          break
        end
      end
    end
    if #overlays > 0 then
      local drawn_as = {}
      for _, m in ipairs(ids) do
        if not is_overlay[m] then
          local k = art:cell_image(m):convert("RGB"):tobytes()
          local l = drawn_as[k]
          if not l then l = {}; drawn_as[k] = l end
          l[#l + 1] = m
        end
      end
      for _, m in ipairs(overlays) do
        local twins = drawn_as[art:cell_image(m, { 0 }):convert("RGB"):tobytes()]
        if twins and #twins > 0 then
          out[m] = py.max_by(twins, function(t) return { count[t] or 0, 0 - t } end)
        end
      end
    end
  end
  _TWINS[tkey] = out
  return out
end

function M.plain(art)
  local twins = M.overlay_twins(art)
  if next(twins) ~= nil then
    local blocks = {}
    for i, b in ipairs(art.blocks) do
      local t = twins[band(b, 0x3FF)]
      if t ~= nil then blocks[i] = bor(band(b, bnot(0x3FF)), t) else blocks[i] = b end
    end
    art.blocks = blocks
  end
  return art
end

local function ring_poly(mesh, lo, hi, n, tag)
  for i = 1, n do
    mesh:poly({ lo[i], lo[i % n + 1], hi[i % n + 1], hi[i] }, 1.0, tag)
  end
  local rev = {}
  for i = n, 1, -1 do rev[#rev + 1] = lo[i] end
  mesh:poly(rev, 1.0, tag)
  mesh:poly(hi, 1.0, tag)
end

local PoleBar = py.class("PoleBar")
M.PoleBar = PoleBar

function PoleBar:__init(name, x0, x1, y, z, r, seg)
  self.name, self.x0, self.x1, self.y, self.z, self.r, self.seg = name, x0, x1, y, z, r, seg or 8
end

function PoleBar:emit(mesh)
  local r = self.r / py.cos(math.pi / self.seg)
  local tag = self.name .. "~proj"
  local function ring(x)
    local out = {}
    for i = 0, self.seg - 1 do
      local a = 2 * math.pi * i / self.seg
      local y, z = self.y + r * py.cos(a), self.z + r * py.sin(a)
      out[#out + 1] = { x, y, z, x, z - y }
    end
    return out
  end
  ring_poly(mesh, ring(self.x0), ring(self.x1), self.seg, tag)
end

local Decal = py.class("Decal")
M.Decal = Decal

function Decal:__init(name, x0, x1, z0, z1, y)
  self.name, self.x0, self.x1, self.z0, self.z1, self.y = name, x0, x1, z0, z1, y or 0.1
end

function Decal:emit(mesh)
  local y = self.y
  local pts = { { self.x0, y, self.z0 }, { self.x1, y, self.z0 }, { self.x1, y, self.z1 }, { self.x0, y, self.z1 } }
  local out = {}
  for k = 1, 4 do
    local x, y_, z = pts[k][1], pts[k][2], pts[k][3]
    out[k] = { x, y_, z, x, z - y_ }
  end
  mesh:poly(out, 1.0, self.name .. "~proj")
end

local Cable = py.class("Cable")
M.Cable = Cable

function Cable:__init(name, x0, x1, line, h0, h1, r, seg)
  self.name, self.x0, self.x1, self.line = name, x0, x1, line
  self.h0, self.h1, self.r, self.seg = h0, h1, r or RADIUS_CABLE, seg or 6
end

function Cable:point(x)
  local a, b = self.line[1], self.line[2]
  local f = (x - self.x0) / (self.x1 - self.x0)
  local h = self.h0 + (self.h1 - self.h0) * f
  return { x, h, a + b * x + h }
end

function Cable:emit(mesh)
  local p0, p1 = self:point(self.x0), self:point(self.x1)
  local d = { p1[1] - p0[1], p1[2] - p0[2], p1[3] - p0[3] }
  local L = math.sqrt(py.sumv(d[1] * d[1], d[2] * d[2], d[3] * d[3]))
  d = { d[1] / L, d[2] / L, d[3] / L }
  local up = { 0.0, 1.0, 0.0 }
  local e1 = { up[2] * d[3] - up[3] * d[2], up[3] * d[1] - up[1] * d[3], up[1] * d[2] - up[2] * d[1] }
  local n1 = math.sqrt(py.sumv(e1[1] * e1[1], e1[2] * e1[2], e1[3] * e1[3]))
  e1 = { e1[1] / n1, e1[2] / n1, e1[3] / n1 }
  local e2 = { d[2] * e1[3] - d[3] * e1[2], d[3] * e1[1] - d[1] * e1[3], d[1] * e1[2] - d[2] * e1[1] }
  local r = self.r / py.cos(math.pi / self.seg)
  local tag = self.name .. "~proj"
  local function ring(p)
    local out = {}
    for i = 0, self.seg - 1 do
      local t = 2 * math.pi * (i + 0.5) / self.seg
      local ct, st = py.cos(t), py.sin(t)
      local q = {}
      for k = 1, 3 do q[k] = p[k] + r * (ct * e1[k] + st * e2[k]) end
      out[#out + 1] = { q[1], q[2], q[3], q[1], q[3] - q[2] }
    end
    return out
  end
  ring_poly(mesh, ring(p0), ring(p1), self.seg, tag)
end

-- pixels: array of {x, y, rgb}
function M._art(pixels, rect)
  local x, y, w, h = rect[1], rect[2], rect[3], rect[4]
  local art = Image.new("RGBA", w * 16, h * 16, { 0, 0, 0, 0 })
  for _, p in ipairs(pixels) do
    local r, g, b = Image.unpack_rgb(p[3])
    art:put(p[1] - x * 16, p[2] - y * 16, r, g, b, 255)
  end
  return art
end

function M._rect_of(points)
  local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
  for _, p in ipairs(points) do
    local cx, cy = floor(p[1] / 16), floor(p[2] / 16)
    if cx < x0 then x0 = cx end
    if cx > x1 then x1 = cx end
    if cy < y0 then y0 = cy end
    if cy > y1 then y1 = cy end
  end
  return { x0, y0, x1 - x0 + 1, y1 - y0 + 1 }
end

local function with_rgb(px, list)
  local out = {}
  for _, p in ipairs(list) do out[#out + 1] = { p[1], p[2], px:get(pkey(p[1], p[2]))[3] } end
  return out
end

function M._model(spec, name, lid, rect, art, parts)
  local x, y, w, h = rect[1], rect[2], rect[3], rect[4]
  local owned = {}
  for j = 0, h - 1 do
    for i = 0, w - 1 do
      local any = false
      for v = 0, 15 do
        for u = 0, 15 do
          if art:getalpha(i * 16 + u, j * 16 + v) ~= 0 then any = true; break end
        end
        if any then break end
      end
      if any then owned[py.key(i, j)] = { i, j } end
    end
  end
  local tops = {}
  for i = 1, w * h do tops[i] = 0 end
  return {
    name = name, layout = lid, rect = rect, ground = spec.ground, art = art,
    drawing = art, parts = parts, exact = { { 0, 0, w * 16, h * 16 } },
    at = { { lid, x, y } }, owned = owned, relief_bare = true,
    tops = tops, clip_art = true,
  }
end

function M.specs(spec)
  local vb = vbm()
  local out = {}
  -- Python's pole lambda reads `h` late: the value specs()'s `h` holds when
  -- parts() is called (after specs returns: the last rect unpacked, a span's
  -- or a pole's). H mirrors that variable.
  local H
  for _, entry in ipairs(M._layouts()) do
    local lid = entry.id
    local layout = vb.LayoutArt(lid)
    local px = M.drawn(layout)
    local poles, spans = M.find(lid)
    local short = lid:sub(#"LAYOUT_" + 1):lower()
    for _, pole in ipairs(poles) do
      local x, y = pole.rect[1], pole.rect[2]
      H = pole.rect[4]
      local art = M._art(with_rgb(px, pole.pixels), pole.rect)
      local ox, oy = x * 16, y * 16
      local top = pole.top - oy
      local cx, cz = pole.axis - ox, pole.foot - oy
      local bar_y = cz - (top + BAR_DROP)
      local sleeve = cz + RADIUS_FOOT * SQUASH - (top + SLEEVE_AT)
      local parts = function()
        return {
          vb.ProjLathe("post", cx, cz, { { 0.0, RADIUS_FOOT }, { sleeve, RADIUS_FOOT },
                                         { sleeve, RADIUS_POST }, { bar_y, RADIUS_POST } }, SQUASH, 12),
          PoleBar("bar", cx - 7.5, cx + 7.5, bar_y, cz, RADIUS_BAR),
          Decal("shadow", cx - 5.5, cx + 5.5, cz - 1.0, H * 16.0),
        }
      end
      out[#out + 1] = M._model(spec, ("%s_pole_%s_%d_%d"):format(spec.name, short, x, y), lid, pole.rect, art, parts)
    end
    for _, s in ipairs(spans) do
      local rect = M._rect_of(s.pixels)
      local x, y = rect[1], rect[2]
      H = rect[4]
      local ox, oy = x * 16, y * 16
      local art = M._art(with_rgb(px, s.pixels), rect)
      local a, b = s.line[1], s.line[2]
      local line = { a + b * ox - oy, b }
      local ka, xa, ha, ca = s.a[1], s.a[2], s.a[3], s.a[4]
      local kb, xb, hb, cb = s.b[1], s.b[2], s.b[3], s.b[4]
      local t0 = (s.x0 - (ka == "pole" and 2 or 0)) - ox
      local t1 = (s.x1 + (kb == "pole" and 2 or 0)) - ox
      local hA = ha + (hb - ha) * (t0 + ox - xa) / (xb - xa)
      local hB = ha + (hb - ha) * (t1 + ox - xa) / (xb - xa)
      local parts = function() return { Cable("cable", t0, t1, line, hA, hB) } end
      local m = M._model(spec, ("%s_cable_%s_%d_%d"):format(spec.name, short, x, y), lid, rect, art, parts)
      local same = ca[1] == cb[1] and ca[2] == cb[2]
      local ra = py.int(py.round(xa - ox))
      m.span = { ca[1] - x, ca[2] - y, cb[1] - x, cb[2] - y, ra,
                 (not same) and py.int(py.round(xb - ox)) or ra + 16 }
      out[#out + 1] = m
    end
  end
  return out
end

return M
