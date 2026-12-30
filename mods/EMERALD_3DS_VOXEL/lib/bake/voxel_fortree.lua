-- e3ds3: port of 3ds_port/scripts/voxel_fortree.py (Emerald 3DS dev 3410f93):
-- Fortree City's tree houses, rope bridges, ladders, deck table and palms.
-- See the Python docstring; names are the same.
--
-- Lua shapes: plans / points are 1-based arrays ({x, z}, {x, y, z});
-- plank_runs -> array of {u0, u1}; bridge_cells -> array of {x, y};
-- deck_table -> array of {layout, x, y, top, bottom, elevation};
-- palm(art, trunk_cells) -> parts, tex with trunk_cells array of {cx, cy, m};
-- treehouse_exact -> array of rects.

local V, S, M = ...
M = M or {}
local py = V.require("bake/py")
local Image = V.require("bake/Image")
local bit = require("bit")
local band, bor, bnot, rshift = bit.band, bit.bor, bit.bnot, bit.rshift
local floor = math.floor

local function vbm() return S.import("voxel_building") end

M.LAYOUT = "LAYOUT_FORTREE_CITY"
local LAYOUT = M.LAYOUT
M.DECK, M.SLAB, M.PLANK, M.CLIMB, M.WALL, M.EAVE = 28, 3, 2, 2, 25, 21
local DECK, SLAB, PLANK, CLIMB, WALL, EAVE = 28, 3, 2, 2, 25, 21

local ROPE = Image.rgb(65, 74, 106)
local PLANK_RGB = {
  [Image.rgb(65, 74, 106)] = true, [Image.rgb(238, 246, 189)] = true, [Image.rgb(205, 213, 164)] = true,
  [Image.rgb(172, 180, 123)] = true, [Image.rgb(131, 139, 74)] = true,
}
M.PLANK_RGB = PLANK_RGB

M.DECK_TILES = { [0x233] = true, [0x237] = true, [0x23B] = true, [0x23C] = true, [0x23D] = true,
                 [0x23E] = true, [0x23F] = true }
M.DOOR = 0x235
M.BRIDGE_TILES = { [0x256] = true, [0x24E] = true }
M.BRIDGE_LOWERED = { [0x256] = 0x257, [0x24E] = 0x24F }
M.LADDER_TOP, M.LADDER_FOOT = 0x245, 0x24D

local function floats(list)
  local out = {}
  for i, p in ipairs(list) do
    local q = {}
    for k = 1, #p do q[k] = p[k] + 0.0 end
    out[i] = q
  end
  return out
end

local ProjPoly = py.class("ProjPoly")
M.ProjPoly = ProjPoly

function ProjPoly:__init(name, pts) self.name, self.pts = name, floats(pts) end

function ProjPoly:emit(mesh)
  local q = {}
  for i, p in ipairs(self.pts) do q[i] = { p[1], p[2], p[3], p[1], p[3] - p[2] } end
  mesh:poly(q, vbm().SHADE_ART, self.name .. "~proj")
end

local function dot3(a, b) return py.sumv(a[1] * b[1], a[2] * b[2], a[3] * b[3]) end

local function _unit(v)
  local L = math.sqrt(py.sumv(v[1] * v[1], v[2] * v[2], v[3] * v[3]))
  return { v[1] / L, v[2] / L, v[3] / L }
end
M._unit = _unit

local LeafRoof = py.class("LeafRoof")
M.LeafRoof = LeafRoof

function LeafRoof:__init(name, base, y0, run, y1, cols, foot)
  self.name = name
  self.base = floats(base)
  self.top = vbm().inset_plan(self.base, run)
  self.y0, self.y1 = y0 + 0.0, y1 + 0.0
  self.cols, self.foot = cols, foot
end

function LeafRoof:emit(mesh)
  local vb = vbm()
  local ptri = vb.PlanPrism._tri
  local b, t, n = self.base, self.top, #self.base
  local xs, zs = {}, {}
  for i = 1, n do xs[i] = b[i][1]; zs[i] = b[i][2] end
  local cx, cz = py.sum(xs) / n, py.sum(zs) / n
  for i0 = 0, n - 1 do
    local i, j = i0 + 1, (i0 + 1) % n + 1
    local f = { { b[i][1], self.y0, b[i][2] }, { b[j][1], self.y0, b[j][2] },
                { t[j][1], self.y1, t[j][2] }, { t[i][1], self.y1, t[i][2] } }
    local e1 = { f[2][1] - f[1][1], f[2][2] - f[1][2], f[2][3] - f[1][3] }
    local e2 = { f[4][1] - f[1][1], f[4][2] - f[1][2], f[4][3] - f[1][3] }
    local nrm = { e1[2] * e2[3] - e1[3] * e2[2], e1[3] * e2[1] - e1[1] * e2[3], e1[1] * e2[2] - e1[2] * e2[1] }
    local mx, mz = (f[1][1] + f[2][1]) / 2 - cx, (f[1][3] + f[2][3]) / 2 - cz
    if nrm[1] * mx + nrm[3] * mz < 0 then nrm = { -nrm[1], -nrm[2], -nrm[3] } end
    local L = math.sqrt(py.sumv(nrm[1] * nrm[1], nrm[2] * nrm[2], nrm[3] * nrm[3]))
    if nrm[3] / L > 0.3 then
      local q = {}
      for k = 1, 4 do local p = f[k]; q[k] = { p[1], p[2], p[3], p[1], p[3] - p[2] } end
      ptri(mesh, { q[1], q[2], q[3] }, nrm, vb.SHADE_ART, self.name .. "~proj")
      ptri(mesh, { q[1], q[3], q[4] }, nrm, vb.SHADE_ART, self.name .. "~proj")
    else
      local P0 = f[1]
      local h = _unit({ f[2][1] - f[1][1], f[2][2] - f[1][2], f[2][3] - f[1][3] })
      local rise = { f[4][1] - f[1][1], f[4][2] - f[1][2], f[4][3] - f[1][3] }
      local hr = dot3(rise, h)
      local up = { rise[1] - hr * h[1], rise[2] - hr * h[2], rise[3] - hr * h[3] }
      local D = math.sqrt(py.sumv(up[1] * up[1], up[2] * up[2], up[3] * up[3]))
      up = { up[1] / D, up[2] / D, up[3] / D }
      local beta = py.asin(math.min(1.0, py.hypot(nrm[1], nrm[3]) / L))
      local k = py.cos(beta) + py.sin(beta)
      local tile = vb.Tile(self.cols[1], self.foot - D * k, self.cols[2], self.foot, 7.0 * i0)
      local loc = {}
      for c = 1, 4 do
        local p = f[c]
        local d = { p[1] - P0[1], p[2] - P0[2], p[3] - P0[3] }
        loc[c] = { dot3(d, h), (D - dot3(d, up)) * k }
      end
      local shade
      if nrm[1] / L > 0.5 then shade = vb.SHADE_EAST
      elseif nrm[1] / L < -0.5 then shade = vb.SHADE_WEST
      else shade = vb.SHADE_BACK end
      for _, piece in ipairs(vb.tile_pieces(loc, tile, nil, nil)) do
        local pts = {}
        for pi, pc in ipairs(piece) do
          local ps, pt, u, v = pc[1], pc[2], pc[3], pc[4]
          local p = {}
          for c = 1, 3 do p[c] = P0[c] + ps * h[c] + (D - pt / k) * up[c] end
          pts[pi] = { p[1], p[2], p[3], u, v }
        end
        for m = 2, #pts - 1 do
          ptri(mesh, { pts[1], pts[m], pts[m + 1] }, nrm, shade, self.name .. ".side~behind")
        end
      end
    end
  end
  local seam = t[1][2]
  local edge = seam - self.y1
  local top = {}
  for i = 1, n do
    local x, z = t[i][1], t[i][2]
    top[i] = { x, self.y1, z, x, edge + (seam - z) }
  end
  for k = 2, n - 1 do
    ptri(mesh, { top[1], top[k], top[k + 1] }, { 0.0, 1.0, 0.0 }, vb.SHADE_ART, self.name .. ".top~behind")
  end
end

function M.plank_runs(art, row, x0, x1)
  x0 = x0 or 0
  local W = x1 == nil and art.width or x1
  local runs, start = {}, nil
  for u = x0, W do
    local on = u < W and art:getalpha(u, row) >= 128 and PLANK_RGB[art:getrgb(u, row)] == true
    if on and start == nil then
      start = u
    elseif not on and start ~= nil then
      if u - start >= 4 then runs[#runs + 1] = { start, u } end
      start = nil
    end
  end
  return runs
end

function M.bridge_planks(art, top, x0, x1)
  local vb = vbm()
  x0 = x0 or 0
  local parts = {}
  for k, r in ipairs(M.plank_runs(art, top + 6, x0, x1)) do
    local u0, u1 = r[1], r[2]
    parts[#parts + 1] = vb.PlanPrism(("plank%d_%d"):format(top, k - 1),
      { { u0, top }, { u1, top }, { u1, top + 12 }, { u0, top + 12 } },
      -PLANK, 0, { u0, u1, top + 12 + PLANK })
  end
  local W = x1 == nil and art.width or x1
  for _, r in ipairs({ top + 3, top + 9 }) do
    local run = nil
    for u = x0, W do
      local on = u < W and art:getalpha(u, r) >= 128 and art:getrgb(u, r) == ROPE
      if on and run == nil then
        run = u
      elseif not on and run ~= nil then
        parts[#parts + 1] = ProjPoly(("rope%d_%d"):format(r, run),
          { { run, -0.2, r }, { u, -0.2, r }, { u, -0.2, r + 1 }, { run, -0.2, r + 1 } })
        run = nil
      end
    end
  end
  return parts
end

function M.treehouse(art, front, ladder)
  local vb = vbm()
  local deck_back = 19
  local hut_front, hut_back = 48, 16
  local deck = vb.PlanPrism("deck", { { 8, deck_back }, { 72, deck_back }, { 72, front }, { 8, front } },
    -SLAB, 0, { 9, 17, front + SLAB })
  local hut = vb.PlanPrism("hut", { { 24.5, hut_front }, { 55.5, hut_front }, { 62, hut_front - 6.5 },
                                    { 62, hut_back }, { 18, hut_back }, { 18, hut_front - 6.5 } },
    0, WALL, { 27, 31, hut_front })
  local roof = LeafRoof("roof", { { 24.5, 44 }, { 55.5, 44 }, { 63.5, 41 }, { 63.5, 11 }, { 56, 8 }, { 24, 8 },
                                  { 16.5, 11 }, { 16.5, 41 } }, EAVE, 8, EAVE + 13, { 26, 54 }, 23)
  local lifted = { deck, hut, roof }
  for _, p in ipairs(M.bridge_planks(art, front - 15, 0, 8)) do lifted[#lifted + 1] = p end
  for _, p in ipairs(M.bridge_planks(art, front - 15, 72, 80)) do lifted[#lifted + 1] = p end
  local parts = {}
  for i, p in ipairs(lifted) do parts[i] = vb.Lifted(p, DECK) end
  if ladder ~= nil then
    local z = front + DECK + 0.5
    parts[#parts + 1] = ProjPoly("ladder", { { ladder, 0, z }, { ladder + 16, 0, z },
                                             { ladder + 16, DECK + 2, z }, { ladder, DECK + 2, z } })
  end
  return parts
end

function M.treehouse_exact(front, ladder)
  local out = { { 18, 0, 62, 17 }, { 0, 17, 80, front + SLAB } }
  if ladder ~= nil then out[#out + 1] = { ladder, front, ladder + 16, front + DECK } end
  return out
end

function M.plank_top(art)
  local r = M.plank_runs(art, 7)[1]
  if r == nil then error("IndexError: list index out of range") end
  local u = floor((r[1] + r[2]) / 2)
  for v = 0, art.height - 1 do
    if art:getalpha(u, v) >= 128 and art:getrgb(u, v) == ROPE then return v end
  end
  error("StopIteration")
end

function M.bridge_cell(art)
  local vb = vbm()
  local top = M.plank_top(art)
  local out = {}
  for i, p in ipairs(M.bridge_planks(art, top)) do out[i] = vb.Lifted(p, DECK + 1 - top) end
  return out
end

local _LA = nil
local function _layout()
  if _LA == nil then _LA = vbm().LayoutArt(LAYOUT) end
  return _LA
end
M._layout = _layout

function M.bridge_cells(raised)
  local la = _layout()
  local out = {}
  for y = 0, la.h - 1 do
    for x = 0, la.w - 1 do
      if la:metatile(x, y) == raised then out[#out + 1] = { x, y } end
    end
  end
  return out
end

function M.lowered_art(raised)
  local la = vbm().LayoutArt(LAYOUT)
  local blocks = {}
  for i, b in ipairs(la.blocks) do blocks[i] = b end
  la.blocks = blocks
  for _, c in ipairs(M.bridge_cells(raised)) do
    local k = c[2] * la.w + c[1] + 1
    blocks[k] = bor(band(blocks[k], bnot(0x3FF)), M.BRIDGE_LOWERED[raised])
  end
  return la
end

function M.deck_table()
  local la = vbm().LayoutArt(LAYOUT)
  local out = {}
  for y = 0, la.h - 1 do
    for x = 0, la.w - 1 do
      local m = la:metatile(x, y)
      local elev = band(rshift(la.blocks[y * la.w + x + 1], 12), 0xF)
      if M.DECK_TILES[m] or M.BRIDGE_TILES[m] or m == M.DOOR then
        out[#out + 1] = { LAYOUT, x, y, DECK, DECK, elev == 15 and 4 or 0 }
      elseif m == M.LADDER_TOP then
        out[#out + 1] = { LAYOUT, x, y, DECK + CLIMB, DECK - 16 + CLIMB, 0 }
      elseif m == M.LADDER_FOOT then
        out[#out + 1] = { LAYOUT, x, y, DECK - 16 + CLIMB, CLIMB, 0 }
      end
    end
  end
  return out
end

M.PALM_TILT = 50.0
M.PALM_TRUNKS = { [0x25C] = 0x241, [0x273] = 0x273 }

function M.palm(art, trunk_cells)
  local la = _layout()
  local tex = art:copy()
  for _, tc in ipairs(trunk_cells) do
    local cx, cy, m = tc[1], tc[2], tc[3]
    local low = la:subtiles(M.PALM_TRUNKS[m], 0)
    for q = 0, 3 do
      for k = 0, 63 do
        local r, g, b = Image.unpack_rgb(low[q + 1].rgb[k])
        tex:put(cx * 16 + (q % 2) * 8 + k % 8, cy * 16 + floor(q / 2) * 8 + floor(k / 8), r, g, b, 255)
      end
    end
  end
  local W, H = tex.width, tex.height
  local a = py.radians(M.PALM_TILT)
  local s = H / (py.cos(a) + py.sin(a))
  local top_y, top_z = s * py.sin(a), H - s * py.cos(a)
  local card = ProjPoly("palm", { { 0, 0, H }, { W, 0, H }, { W, top_y, top_z }, { 0, top_y, top_z } })
  -- e3ds8: Python's (parts, tex) as the specs' tuple form (gen reads is_tuple;
  -- two return values lost the texture)
  return { { card }, tex, is_tuple = true }                                  -- e3ds8
end

return M
