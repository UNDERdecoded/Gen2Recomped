-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, BUILD round 5 (COLOSSEUM_PLUS.md 43.37): A WHOLE BLUEPRINT AS A PICTURE - every piece's library model at its
-- own transform (lift / datum height, three-axis turn, size, mirror, colour) rendered into a small cached canvas, framed on the
-- blueprint's box; `spin` re-renders it turning (the card grid's selected card and its big DETAIL turntable). Used by the HUB
-- tab's cards (outpost/OutpostHubCards) and the editor's BLUEPRINT library list (its thumbnails, build4's leftover).
-- -- build5

local D = require("src.colosseum.plus.outpost.OutpostData")
local S = require("src.colosseum.plus.outpost.OutpostState")

local M = {}
M.CAP = 48          -- canvases kept
M.MAX_DRAW = 900    -- pieces drawn per render (a 4,000-piece base: every 4th... see `step`)
M.cache, M.order = {}, {}
M.stats = { renders = 0, spins = 0, pieces = 0 }
local floor, max, min, sin, cos = math.floor, math.max, math.min, math.sin, math.cos

M.models = {}
local function modelOf(f, ref, scale)
  local k = ref .. "@" .. tostring(scale or 1)
  local m = M.models[k]
  if m == nil then
    local okS, s = pcall(function() return require("src.colosseum.plus.PlusBoot").active end)
    local content = okS and s and s.watcher and s.watcher.content
    local ok, mm = pcall(require("src.colosseum.plus.assets.Pieces").fieldModel, f, ref, scale or 1, content)
    m = (ok and mm and mm.mesh) and mm or false
    M.models[k] = m
  end
  return m or nil
end

-- the blueprint's box (x / z about its origin, y from its lowest piece) -> { x0, y0, z0, x1, y1, z1 }; with `f` the pieces'
-- own model bounds at their transforms (exact), else their footprints
function M.box(bp, f)
  local b = { 1e9, 1e9, 1e9, -1e9, -1e9, -1e9 }
  local n = #(bp.pieces or {})
  local step = math.max(1, math.ceil(n / 600))
  for i = 1, n, step do
    local q = bp.pieces[i]
    local bd = D.BUILD[q.b]
    local m = f and bd and modelOf(f, bd.piece, bd.scale or 1)
    local info = m and ((m.piece and m.piece.info) or m.rec)
    if info and info.bmin and info.bmax then
      local W = S.matrix(q, q.x, q.dy or q.y or 0, q.z, 0)
      local ks = bd.scale or 1 -- (the model's bounds are its unscaled ones; the field model is drawn at the build's scale)
      for c = 0, 7 do
        local x = ((c % 2 == 0) and info.bmin[1] or info.bmax[1]) * ks
        local y = ((floor(c / 2) % 2 == 0) and info.bmin[2] or info.bmax[2]) * ks
        local z = ((floor(c / 4) == 0) and info.bmin[3] or info.bmax[3]) * ks
        local wx, wy, wz = W[1] * x + W[2] * y + W[3] * z + W[4], W[5] * x + W[6] * y + W[7] * z + W[8], W[9] * x + W[10] * y + W[11] * z + W[12]
        b[1], b[2], b[3] = min(b[1], wx), min(b[2], wy), min(b[3], wz)
        b[4], b[5], b[6] = max(b[4], wx), max(b[5], wy), max(b[6], wz)
      end
    end
    if bd then -- (and its footprint: the union frames it either way)
      local y = q.dy or q.y or 0
      local hw = max(bd.w or 8, bd.d or 8) / 2 * max(q.sx or 1, q.sz or 1)
      b[1], b[3] = min(b[1], q.x - hw), min(b[3], q.z - hw)
      b[4], b[6] = max(b[4], q.x + hw), max(b[6], q.z + hw)
      b[2], b[5] = min(b[2], y), max(b[5], y + (bd.h or 14) * (q.sy or 1))
    end
  end
  if b[1] > b[4] then return { -10, 0, -10, 10, 20, 10 } end
  return b
end

local function render(f, c, bp, ang)
  local G = love.graphics
  local MM = require("src.colosseum.render.ModelMesh")
  local b = bp._box or M.box(bp, f)
  bp._box = b
  local cx, cy, cz = (b[1] + b[4]) / 2, (b[2] + b[5]) / 2, (b[3] + b[6]) / 2
  local r = math.sqrt((b[4] - b[1]) ^ 2 + (b[5] - b[2]) ^ 2 + (b[6] - b[3]) ^ 2) * 0.45 + 2 -- (most of the box's own sphere: a little tighter than the whole)
  local dist = r / math.sin(math.rad(18)) * 0.84 + 4 -- (the box's sphere a little past the 36 degree view: a building's corners stay in, it fills the card - build6, r5 review "most of the panel empty")
  local view = MM.lookAt(cx + sin(ang) * dist, cy + r * 1.0, cz + cos(ang) * dist, cx, cy, cz)
  local w, h = c:getWidth(), c:getHeight()
  local proj = MM.perspective(math.rad(36), w / h, 0.5, dist * 4 + 80)
  local PV = MM.mul4(proj, view)
  local lights = { amb = { 0.55, 0.55, 0.55 }, inf = { { 0.4, 0.7, 0.5, 0.78, 0.74, 0.66 } } }
  require("src.core.GfxStack").run(function() -- canvasleak1
  G.origin(); G.setScissor()
  G.setCanvas({ c, depth = true })
  G.clear(0, 0, 0, 0, true, 1)
  local n = #bp.pieces
  local step = max(1, math.ceil(n / M.MAX_DRAW))
  for i = 1, n, step do
    local q = bp.pieces[i]
    local bd = D.BUILD[q.b]
    local m = bd and modelOf(f, bd.piece, bd.scale or 1)
    if m then
      local W = S.matrix(q, q.x, q.dy or q.y or 0, q.z, 0)
      local tr, tg, tb = D.tintOf(q)
      G.setColor(tr or 1, tg or 1, tb or 1, 1)
      pcall(m.mesh.draw, m.mesh, MM.mul4(PV, W), { flipY = -1, texMatrix = true, view = view, lights = lights })
      M.stats.pieces = M.stats.pieces + 1
    end
  end
  end)
end

-- the canvas of blueprint `bp` (cached under `key`); spin = turning now
function M.canvas(f, bp, size, spin, key)
  if not (bp and love and love.graphics and #(bp.pieces or {}) > 0) then return nil end
  size = max(32, floor(size))
  key = tostring(key or tostring(bp)) .. "#" .. size
  local e = M.cache[key]
  if not e then
    local ok, c = pcall(love.graphics.newCanvas, size, size, { dpiscale = 1 })
    if not ok then return nil end
    e = { canvas = c }
    M.cache[key] = e
    M.order[#M.order + 1] = key
    if #M.order > M.CAP then local old = table.remove(M.order, 1); local o = M.cache[old]; if o and o.canvas then pcall(o.canvas.release, o.canvas) end; M.cache[old] = nil end
    render(f, e.canvas, bp, 0.75)
    M.stats.renders = M.stats.renders + 1
  elseif spin then
    -- (a big blueprint turns at 15 frames a second: hundreds of draws per render)
    local t = love.timer.getTime()
    if #bp.pieces < 200 or t - (e.t or 0) > 1 / 15 then e.t = t; render(f, e.canvas, bp, 0.75 + t * 0.8); e.spun = true; M.stats.spins = M.stats.spins + 1 end
  elseif e.spun then render(f, e.canvas, bp, 0.75); e.spun = nil end
  return e.canvas
end

return M
