-- e3ds3: port of 3ds_port/scripts/voxel_fence.py (Emerald 3DS dev 3410f93):
-- fences built post by post from their drawing (gen_voxel_buildings). See the
-- Python docstring; function and class names are the same.
--
-- Lua shapes:
--   * layout: voxel_building.LayoutArt (subtiles(m, layer) -> 1-based q of
--     {rgb = [0..63] packed, idx = [0..63]})
--   * cells / spec.owned / spec.north / spec.south: {[py.key(i, j)] = {i, j}}
--     (the gen_voxel_buildings.lua convention); spec.rect = {x, y, w, h}
--   * family: the Python dict's keys; tuples are 1-based arrays
--   * colour sets {[rgb] = true}; foreign: any table of {X, Y} (pairs)
--   * pixel sets inside a block: {[v * W + u] = true}
--   * build(...) -> tex, parts, reference (as Python's tuple)

local V, S, M = ...
M = M or {}
local py = V.require("bake/py")
local Image = V.require("bake/Image")
local floor = math.floor
local key = py.key

local CELL = 16
M.CELL = CELL

local function vbm() return S.import("voxel_building") end

local function ceil_int(v) return py.int(0 - floor(0 - v)) end

local function has(set, i, j) return set ~= nil and set[key(i, j)] ~= nil end

function M._compose(layout, cells, x0, y0, w, h, keep)
  local img = Image.new("RGBA", w * CELL, h * CELL, { 0, 0, 0, 0 })
  for _, c in pairs(cells) do
    local X, Y = c[1], c[2]
    local i, j = X - x0, Y - y0
    if (0 <= i and i < w and 0 <= j and j < h) and (0 <= X and X < layout.w and 0 <= Y and Y < layout.h) then
      local m = layout:metatile(X, Y)
      local low, high = layout:subtiles(m, 0), layout:subtiles(m, 1)
      for q = 0, 3 do
        local hq, lq = high[q + 1], low[q + 1]
        for k = 0, 63 do
          local u = i * CELL + (q % 2) * 8 + k % 8
          local v = j * CELL + floor(q / 2) * 8 + floor(k / 8)
          local rgb1, i1 = hq.rgb[k], hq.idx[k]
          local rgb0, i0 = lq.rgb[k], lq.idx[k]
          if i1 ~= 0 then
            local r, g, b = Image.unpack_rgb(rgb1)
            img:put(u, v, r, g, b, 255)
          elseif i0 ~= 0 and keep[rgb0] then
            local r, g, b = Image.unpack_rgb(rgb0)
            img:put(u, v, r, g, b, 255)
          end
        end
      end
    end
  end
  return img
end

function M._ref_image(layout, metatile)
  local img = Image.new("RGBA", CELL, CELL, { 0, 0, 0, 0 })
  for q, sub in ipairs(layout:subtiles(metatile, 1)) do
    q = q - 1
    for k = 0, 63 do
      if sub.idx[k] ~= 0 then
        local r, g, b = Image.unpack_rgb(sub.rgb[k])
        img:put((q % 2) * 8 + k % 8, floor(q / 2) * 8 + floor(k / 8), r, g, b, 255)
      end
    end
  end
  return img
end

function M._rect_colours(img, rect)
  local out = {}
  for v = rect[2], rect[4] - 1 do
    for u = rect[1], rect[3] - 1 do
      if img:getalpha(u, v) >= 128 then out[img:getrgb(u, v)] = true end
    end
  end
  return out
end

-- every {u, v} where the pattern (1-based rows of packed rgb) is drawn whole
function M._find(img, pattern)
  local W, H = img.width, img.height
  local ph, pw = #pattern, #pattern[1]
  local out = {}
  for v = 0, H - ph do
    for u = 0, W - pw do
      local ok = true
      for b = 0, ph - 1 do
        local row = pattern[b + 1]
        for a = 0, pw - 1 do
          if not (img:getalpha(u + a, v + b) >= 128 and img:getrgb(u + a, v + b) == row[a + 1]) then
            ok = false; break
          end
        end
        if not ok then break end
      end
      if ok then out[#out + 1] = { u, v } end
    end
  end
  return out
end

local Post = py.class("Post")
M.Post = Post

function Post:__init(x0, x1, z0, z1, h, own, log)
  self.x0, self.x1, self.z0, self.z1, self.h, self.own = x0, x1, z0, z1, h, own
  self.log = log    -- {cx, cz, rx, rz} for a log
end

function Post:covers()
  return py.int(self.x0), py.int(self.z0 - self.h), ceil_int(self.x1), ceil_int(self.z1)
end

function M._strip(ref, rect)
  local u0, v0, u1, v1 = rect[1], rect[2], rect[3], rect[4]
  local out = Image.new("RGBA", u1 - u0, CELL, { 0, 0, 0, 0 })
  for v = 0, CELL - 1 do
    local r = v0 + v % (v1 - v0)
    out:paste(ref:crop({ u0, r, u1, r + 1 }), { 0, v })
  end
  return out
end

function M._foot(img, u, v, trunk, body, drawn)
  local H = img.height
  while v < H and img:getalpha(u, v) >= 128 and trunk[img:getrgb(u, v)] do v = v + 1 end
  if v >= H or not has(drawn, floor(u / CELL), floor(v / CELL)) then return nil end
  if img:getalpha(u, v) >= 128 and body[img:getrgb(u, v)] then return nil end
  return v
end

-- the art pixels the parts draw in the GBA's 45-degree view: {[k] = true},
-- k = v * W + u (Python's {(k % W, k // W)})
function M._drawn_by(parts, tex, W, H)
  local vb = vbm()
  local model = vb.Model("fence", tex, parts, { 1, 1 }, 0)
  local ras = vb.Raster(W, H, { bg = { 0, 0, 0 } })
  for _, t in ipairs(model.mesh.tris) do
    local tri, shade, tag = t[1], t[2], t[3]
    if not tag:find("~behind", 1, true) then
      local vs = {}
      for k = 1, 3 do
        local p = tri[k]
        local x, y, z, u, v = p[1], p[2], p[3], p[4], p[5]
        vs[k] = { x, z - y, y + z, 1.0, u, v }
      end
      ras:draw(vs, tex, shade, tag)
    end
  end
  local out = {}
  for i, o in ipairs(ras.owner) do
    if o ~= false and o ~= nil then out[i - 1] = true end
  end
  return out
end

local function spans_of(cols)
  local out = {}
  local sorted = {}
  for i = 1, #cols do sorted[i] = cols[i] end
  table.sort(sorted)
  for _, u in ipairs(sorted) do
    local last = out[#out]
    if last and last[2] == u then last[2] = u + 1 else out[#out + 1] = { u, u + 1 } end
  end
  return out
end

-- cells of the block and the run's cells north and south of it
local function block_cells(spec, x, y)
  local cells = {}
  for _, p in pairs(spec.owned) do cells[key(x + p[1], y + p[2])] = { x + p[1], y + p[2] } end
  for _, p in pairs(spec.north or {}) do cells[key(x + p[1], y + p[2] - 1)] = { x + p[1], y + p[2] - 1 } end
  for _, p in pairs(spec.south or {}) do cells[key(x + p[1], y + p[2] + 1)] = { x + p[1], y + p[2] + 1 } end
  return cells
end

local function union(a, b)
  local out = {}
  for k in pairs(a) do out[k] = true end
  for k in pairs(b) do out[k] = true end
  return out
end

-- grouped columns, sorted by their key tuple (Python's sorted(d.items()))
local function group_sorted(groups)
  local list = {}
  for _, g in pairs(groups) do list[#list + 1] = g end
  return py.sorted(list, function(g) return g.k end)
end

function M._build_beam(layout, spec, family, foreign)
  local vb = vbm()
  foreign = foreign or {}
  local x, y, w, h = spec.rect[1], spec.rect[2], spec.rect[3], spec.rect[4]
  local ref = M._ref_image(layout, family.ref)
  local Y, F = family.height, family.front
  local post_rgb = M._rect_colours(ref, family.post)
  local body = union(M._rect_colours(ref, family.body), post_rgb)
  local cells = block_cells(spec, x, y)
  local ext = M._compose(layout, cells, x, y - 1, w, h + 2, {})
  local W, H0 = w * CELL, h * CELL
  local E = ext.height
  for v = 0, E - 1 do
    for u = 0, W - 1 do
      if ext:getalpha(u, v) >= 128 and not body[ext:getrgb(u, v)] then ext:put(u, v, 0, 0, 0, 0) end
    end
  end
  for _, f in pairs(foreign) do
    local u, v = f[1] - x * CELL, f[2] - (y - 1) * CELL
    if 0 <= u and u < W and 0 <= v and v < E then ext:put(u, v, 0, 0, 0, 0) end
  end
  local beams, posts, north = {}, {}, {}
  local function add(groups, k, kk, u)
    local g = groups[kk]
    if not g then g = { k = k, cols = {} }; groups[kk] = g end
    g.cols[#g.cols + 1] = u
  end
  for u = 0, W - 1 do
    local v = 0
    while v < E do
      if ext:getalpha(u, v) < 128 then
        v = v + 1
      else
        local a = v
        while v < E and ext:getalpha(u, v) >= 128 and not post_rgb[ext:getrgb(u, v)] do v = v + 1 end
        local f = v - F
        local e = v
        while e < E and ext:getalpha(u, e) >= 128 and post_rgb[ext:getrgb(u, e)] do e = e + 1 end
        v = e
        if not (f < a) then
          a, f, e = a - CELL, f - CELL, e - CELL
          if f <= 0 then
            for r = math.max(0, f), math.min(H0, e) - 1 do north[r * W + u] = true end
          elseif a >= H0 then
            -- the block south's
          else
            a = math.max(a, 0)
            if f > H0 then
              add(beams, { a, H0 }, key(a, H0), u)
            else
              add(beams, { a, f }, key(a, f), u)
              if e > f + F then add(posts, { f }, f, u) end
            end
          end
        end
      end
    end
  end
  local art = ext:crop({ 0, CELL, W, CELL + H0 + CELL })
  local o = H0 + CELL
  local R = o + H0
  local strip = M._strip(ref, family.strip)
  local tex = Image.new("RGBA", math.max(W, strip.width), R + CELL, { 0, 0, 0, 0 })
  tex:paste(art, { 0, 0 })
  tex:paste(strip, { 0, R })
  local side = { 0, strip.width, R + CELL }
  local parts = {}
  for _, g in ipairs(group_sorted(beams)) do
    local a, f = g.k[1], g.k[2]
    for _, s in ipairs(spans_of(g.cols)) do
      local u0, u1 = s[1], s[2]
      parts[#parts + 1] = vb.PlanPrism("beam", { { u0, a + Y }, { u1, a + Y }, { u1, f + Y }, { u0, f + Y } },
        Y - F, Y, side, { art = tex })
    end
  end
  local d = family.depth
  for _, g in ipairs(group_sorted(posts)) do
    local f = g.k[1]
    for _, s in ipairs(spans_of(g.cols)) do
      local u0, u1 = s[1], s[2]
      parts[#parts + 1] = vb.PlanPrism("post", { { u0, f + Y - d }, { u1, f + Y - d }, { u1, f + Y }, { u0, f + Y } },
        -1.0, Y - F, side, { art = tex })
    end
  end
  local reference = tex:copy()
  for k in pairs(north) do reference:put(k % W, floor(k / W), 0, 0, 0, 0) end
  return tex, parts, reference
end

function M.build(layout, spec, family, foreign)
  if family.kind == "beam" then return M._build_beam(layout, spec, family, foreign) end
  local vb = vbm()
  foreign = foreign or {}
  local x, y, w, h = spec.rect[1], spec.rect[2], spec.rect[3], spec.rect[4]
  local owned = spec.owned
  local ref = M._ref_image(layout, family.ref)
  local fu, fv, fw, fh = family.find[1], family.find[2], family.find[3], family.find[4]
  local pattern = {}
  for b = 0, fh - 1 do
    local row = {}
    for a = 0, fw - 1 do row[a + 1] = ref:getrgb(fu + a, fv + b) end
    pattern[b + 1] = row
  end
  local body = M._rect_colours(ref, family.body)
  local trunk = M._rect_colours(ref, family.trunk)
  local cells = block_cells(spec, x, y)
  local ext = M._compose(layout, cells, x, y - 1, w, h + 2, body)
  for _, f in pairs(foreign) do
    local u, v = f[1] - x * CELL, f[2] - (y - 1) * CELL
    if 0 <= u and u < w * CELL and 0 <= v and v < (h + 2) * CELL then ext:put(u, v, 0, 0, 0, 0) end
  end
  local drawn = {}
  for _, c in pairs(cells) do drawn[key(c[1] - x, c[2] - y + 1)] = true end
  local W, H0 = w * CELL, h * CELL
  local posts = {}
  for _, hit in ipairs(M._find(ext, pattern)) do
    local u, v = hit[1], hit[2]
    local r = v - CELL
    local own = 0 <= r and r < H0 and has(owned, floor(u / CELL), floor(r / CELL))
    if family.kind == "box" then
      local px0 = u - fu + family.post[1]
      local px1 = u - fu + family.post[2]
      local d = family.depth
      local top = r - fv + family.top
      local foot = M._foot(ext, u - fu + family.scan, v - fv + family.top + d, trunk, body, drawn)
      local hgt
      if foot ~= nil then hgt = foot - CELL - top - d else hgt = family.hidden end
      local z0 = top + hgt
      posts[#posts + 1] = Post(px0, px1, z0, z0 + d, hgt, own)
    else
      local dx, rx, rz = family.log[1], family.log[2], family.log[3]
      local cx = u - fu + dx
      local mid = r - fv + family.top
      local foot = M._foot(ext, u - fu + family.scan, v - fv + family.trunk_row, trunk, body, drawn)
      local cz
      if foot ~= nil then cz = foot - CELL - rz else cz = mid + family.hidden end
      local hgt = cz - mid
      posts[#posts + 1] = Post(cx - rx, cx + rx, cz - rz, cz + rz, hgt, own, { cx, cz, rx, rz })
    end
  end
  local art = ext:crop({ 0, CELL, W, CELL + H0 + CELL })
  local o = H0 + CELL
  local R = o + H0
  local strip = M._strip(ref, family.strip)
  local tex = Image.new("RGBA", math.max(W, strip.width), R + CELL, { 0, 0, 0, 0 })
  tex:paste(art, { 0, 0 })
  tex:paste(strip, { 0, R })
  local side = { 0, strip.width, R + CELL }
  local parts = {}
  local rails = {}
  if family.kind == "box" then
    local ry0, ry1 = family.rail[1], family.rail[2]
    for _, p in ipairs(posts) do
      if p.own then
        parts[#parts + 1] = vb.PlanPrism("post", { { p.x0, p.z0 }, { p.x1, p.z0 }, { p.x1, p.z1 }, { p.x0, p.z1 } },
          -1.0, p.h, side, { art = tex })
      end
    end
    -- rails along a row
    local lv, seen = {}, {}
    for _, p in ipairs(posts) do
      if p.own then
        local kk = key(p.z0, p.z1)
        if not seen[kk] then seen[kk] = true; lv[#lv + 1] = { p.z0, p.z1 } end
      end
    end
    for _, zz in ipairs(py.sorted(lv)) do
      local z0, z1 = zz[1], zz[2]
      local r0, r1 = py.int(z0 - ry1), py.int(z1 - ry1) + 1    -- range(r0, r1)
      if not (r0 < 0) then
        local inside = {}
        for _, p in ipairs(posts) do
          if p.z0 == z0 and p.z1 == z1 then inside[#inside + 1] = { p.x0, p.x1 } end
        end
        local run = {}
        for u = 0, W do
          local ok = u < W
          if ok then
            for v = r0, r1 - 1 do
              if not (art:getalpha(u, v) >= 128) then ok = false; break end
            end
          end
          if ok then
            for _, ab in ipairs(inside) do
              if ab[1] <= u and u < ab[2] then ok = false; break end
            end
          end
          if ok then
            run[#run + 1] = u
          else
            if #run > 0 then rails[#rails + 1] = { run[1], run[#run] + 1, z0, z1 } end
            run = {}
          end
        end
      end
    end
    -- rails down a column
    local by_x = py.dict()
    for _, p in ipairs(posts) do
      local kk = key(p.x0, p.x1)
      local g = by_x:get(kk)
      if not g then g = { p.x0, p.x1, {} }; by_x:set(kk, g) end
      g[3][#g[3] + 1] = p
    end
    for _, g in by_x:iter() do
      local a, b = g[1], g[2]
      local line = py.sorted(g[3], function(p) return p.z0 end)
      for i = 1, #line - 1 do
        local p, q = line[i], line[i + 1]
        if p.own and not (q.z0 <= p.z1) then
          local u = py.int(a) + 1
          local v0, v1 = py.int(p.z0 - p.h), py.int(q.z0 - q.h)
          local ok = not (v1 - v0 > 2 * CELL)
          if ok then
            for vv = math.max(0, v0), v1 - 1 do
              if not (0 <= vv and vv < art.height and art:getalpha(u, vv) >= 128) then ok = false; break end
            end
          end
          if ok then
            local inset = family.rail_inset
            if inset == nil then inset = 1 end
            rails[#rails + 1] = { a + inset, b - inset, p.z1, q.z0 }
          end
        end
      end
    end
    for _, rl in ipairs(rails) do
      local a, b, z0, z1 = rl[1], rl[2], rl[3], rl[4]
      parts[#parts + 1] = vb.PlanPrism("rail", { { a, z0 }, { b, z0 }, { b, z1 }, { a, z1 } }, ry0, ry1, side,
        { art = tex })
    end
  else
    local bark = vb.Tile(0, R, strip.width, R + CELL)
    for _, p in ipairs(posts) do
      if p.own then
        local cx, cz, rx, rz = p.log[1], p.log[2], p.log[3], p.log[4]
        parts[#parts + 1] = vb.Cylinder("log", cx, cz, rx, rz, -1.0, p.h, bark, { sides = family.sides or 16 })
      end
    end
  end
  local covered = M._drawn_by(parts, tex, W, H0)
  local north = {}
  for _, p in ipairs(posts) do
    if not p.own then
      local a, b, c, d = p:covers()
      for v = math.max(0, b), math.min(H0, d) - 1 do
        for u = math.max(0, a), math.min(W, c) - 1 do north[v * W + u] = true end
      end
    end
  end
  for _, c in pairs(owned) do
    local i, j = c[1], c[2]
    if not (has(owned, i, j - 1) or has(spec.north, i, j)) then
      for u = i * CELL, i * CELL + CELL - 1 do
        for v = j * CELL, j * CELL + CELL - 1 do
          if covered[v * W + u] then break end
          if art:getalpha(u, v) >= 128 and body[art:getrgb(u, v)] then north[v * W + u] = true end
        end
      end
    end
  end
  for k in pairs(covered) do north[k] = nil end
  local decal, dcells = {}, {}
  for v = 0, H0 - 1 do
    for u = 0, W - 1 do
      local r, g, b, a = art:get(u, v)
      local k = v * W + u
      if not (a < 128 or covered[k] or north[k] or body[Image.rgb(r, g, b)]) then
        tex:put(u, o + v, r, g, b, a)
        local ci, cj = floor(u / CELL), floor(v / CELL)
        local ck = key(ci, cj)
        local bx = decal[ck]
        local lu, lv = u % CELL, v % CELL
        if bx == nil then
          decal[ck] = { lu, lv, lu + 1, lv + 1 }
          dcells[#dcells + 1] = { ci, cj }
        else
          decal[ck] = { math.min(bx[1], lu), math.min(bx[2], lv), math.max(bx[3], lu + 1), math.max(bx[4], lv + 1) }
        end
      end
    end
  end
  if #dcells > 0 then
    parts[#parts + 1] = vb.Decal("shadow", py.sorted(dcells), o, { boxes = decal })
  end
  local reference = tex:copy()
  for k in pairs(north) do reference:put(k % W, floor(k / W), 0, 0, 0, 0) end
  return tex, parts, reference
end

return M
