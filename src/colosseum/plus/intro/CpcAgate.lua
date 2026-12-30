-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially without the author's written permission.
-- Disc-derived data is excluded and is not the copyright holder's to license.
-- Original code. -- cpworld6
--
-- AGATE'S WATERFALL LOOK FOR THE MONTAGE'S GROVE FALL (CPLUS-WORLD-6, 2026-12-27). USER: "The waterfall needs work should look like
-- the ones in agate". Agate Village (disc room M3_out) draws its cliff waterfalls with TWO materials on one sheet, read here from the
-- player's own cache at run time (BY REFERENCE - nothing from the disc is stored in the repo; without the cache this returns nil and
-- the grove keeps its procedural fall):
--   * material 7: an untextured translucent BLUE underlay (diffuse 128,179,230 alpha 77 on the disc), alpha-blended over the rock;
--   * material 8: the 256 x 256 ripple texture as the base map times an extra TObj layer of the same texture (colour op MODULATE),
--     alpha 178, PE blend SRCALPHA + ONE (ADDITIVE) - the white falling lines are the two layers' interference;
--   * the room's material animation (.cman): base TRAU/TRAV 0 -> 2, layer TRAU 0.28 -> -0.72 / TRAV 0.28 -> 2.28 over 299 frames,
--     looping, at the slow floor rate (0.35 frames a tick = 21 frames a second, models/RoomAnim): both layers fall DOWN the sheet
--     at the same speed and drift sideways in opposite directions (the shimmer);
--   * the UV mapping: one texture tile ~45 u across and ~267 u down the sheet (stretched 6:1 along the fall), +v pointing down -
--     measured from the room's triangles at load (the Jacobian of position over uv), with those numbers as the fallback.
-- M.look(pf) -> { base, lay (Images, wrap repeat), under = { r, g, b, a }, addA, tile = { across, down }, ... } or nil, why.
-- M.offsets(look, t) -> base u, v, layer u, v (the tracks' values at the room clock for t seconds).
-- CpcGfx4.draw (opts.fall) draws the sheet with it; CpcGfx4.AGATE = false / M.OFF = true -> the old procedural fall.
local M = {}
M.OFF = false
M.ROOM, M.SHEET_MAT, M.UNDER_MAT = "M3_out", 8, 7
M.SCALE = 0.55 -- grove units per Agate unit (Agate's upper fall ~150 u tall x ~25 wide; the grove's 74 x ~17)
M.FALLBACK = { tile = { 45, 267 }, under = { 128 / 255, 179 / 255, 230 / 255, 77 / 255 }, addA = 178 / 255, rate = 21, frames = 299 }
M.stats = { loaded = 0, why = nil, ms = 0, measured = false }
M.STREAM_MATS = { 12, 17, 18 } -- cpworld7: Agate's stream cascades (128 px texture, ~15 x 220 u tiles, v -4 tiles a loop); the first textured one
M.STREAM_FALLBACK = { tile = { 15, 220 } }
-- cpworld7: the look's build cost ~120 ms in one frame (the montage's celebi_chase@0.00 spike, 227 ms): M.warmStep(pf) runs the same
-- build as a coroutine, one phase per call (parse / measure / tracks / base texture / layer texture / stream), from CpCredits'
-- prebuild frames. M._yield7 is a no-op outside that coroutine (M.look still builds at once when asked first).
local warmCo
function M._yield7() if warmCo and coroutine.running() == warmCo then coroutine.yield() end end
M.warm = { steps = 0, maxMs = 0, done = false }

local cacheKey, look = nil, nil

local function roomRec(pf, name)
  for _, r in ipairs(pf.index.rooms or {}) do if r.name == name and r.archive == name and r.ccd and not r.plusRoom then return r end end
  for _, r in ipairs(pf.index.rooms or {}) do if r.name == name and r.ccd and not r.plusRoom then return r end end
  return nil
end

-- the UV Jacobian of a material's steep triangles: mean world length of one uv unit along u and along v
local function measure(bytes, m, mat)
  local vo, io, isz = m.vertexOffset, m.indexOffset, m.indexSize
  local byte = string.byte
  local function f32(o)
    local a, b, c, d = byte(bytes, o + 1, o + 4)
    local mant = a + b * 256 + (c % 128) * 65536
    local ex = (d % 128) * 2 + math.floor(c / 128)
    local sg = d >= 128 and -1 or 1
    if ex == 0 then return sg * mant * 2 ^ -149 end
    return sg * (1 + mant / 8388608) * 2 ^ (ex - 127)
  end
  local function idx(k)
    local o = io + k * isz
    if isz == 2 then local a, b = byte(bytes, o + 1, o + 2); return a + b * 256 end
    local a, b, c, d = byte(bytes, o + 1, o + 4); return a + b * 256 + c * 65536 + d * 16777216
  end
  local n, su, sv = 0, 0, 0
  for t = 0, math.floor(mat.count / 3) - 1 do
    local P, U = {}, {}
    for c = 0, 2 do
      local o = vo + idx(mat.first + t * 3 + c) * 28
      P[c + 1] = { f32(o), f32(o + 4), f32(o + 8) }; U[c + 1] = { f32(o + 12), f32(o + 16) }
    end
    local e1 = { P[2][1] - P[1][1], P[2][2] - P[1][2], P[2][3] - P[1][3] }
    local e2 = { P[3][1] - P[1][1], P[3][2] - P[1][2], P[3][3] - P[1][3] }
    local ny = e1[3] * e2[1] - e1[1] * e2[3]
    local nx, nz = e1[2] * e2[3] - e1[3] * e2[2], e1[1] * e2[2] - e1[2] * e2[1]
    local len = math.sqrt(nx * nx + ny * ny + nz * nz)
    local du1, dv1, du2, dv2 = U[2][1] - U[1][1], U[2][2] - U[1][2], U[3][1] - U[1][1], U[3][2] - U[1][2]
    local det = du1 * dv2 - du2 * dv1
    if len > 0 and math.abs(ny / len) < 0.9 and math.abs(det) > 1e-6 then -- (the falling part only)
      local lu, lv = 0, 0
      for k = 1, 3 do
        local pu, pv = (e1[k] * dv2 - e2[k] * dv1) / det, (e2[k] * du1 - e1[k] * du2) / det
        lu, lv = lu + pu * pu, lv + pv * pv
      end
      n, su, sv = n + 1, su + math.sqrt(lu), sv + math.sqrt(lv)
    end
  end
  if n < 8 then return nil end
  return { su / n, sv / n }
end

-- a TObj target's TRAU / TRAV at frame 0 and at its end (the loop), for material `mi` and base (0) or extra (> LAYER_NONE) layer
local function drift(doc, Fmt, mi, extra)
  local HA = require("src.colosseum.HsdAnim")
  for _, cl in ipairs(doc.clips or {}) do
    for _, t in ipairs(cl.targets or {}) do
      local hit = false
      for _, mm in ipairs(t.mats or {}) do if mm == mi then hit = true end end
      if hit and t.kind == Fmt.KIND_TOBJ and ((extra and t.layer > Fmt.LAYER_NONE) or (not extra and t.layer == Fmt.LAYER_BASE)) then
        local e = t.ending or cl.frames or 0
        local r = { u0 = t.rest and t.rest[5] or 0, v0 = t.rest and t.rest[6] or 0, du = 0, dv = 0, frames = e }
        for _, tr in ipairs(t.tracks or {}) do
          if tr.type == Fmt.T.TRAU or tr.type == Fmt.T.TRAV then
            local keys = Fmt.keys(doc, tr)
            local a = keys and HA.evaluate(keys, (tr.start or 0))
            local b = keys and HA.evaluate(keys, math.max(0, e) + (tr.start or 0))
            if a and b then
              if tr.type == Fmt.T.TRAU then r.u0, r.du = a, b - a else r.v0, r.dv = a, b - a end
            end
          end
        end
        if e > 0 then return r end
      end
    end
  end
  return nil
end

local function build(pf)
  local rec = roomRec(pf, M.ROOM)
  if not (rec and rec.file) then return nil, "room " .. M.ROOM .. " not in the cache" end
  local Cmdl = require("src.colosseum.CmdlFormat")
  local stored = pf.cache:read(rec.file)
  local bytes = stored and Cmdl.decompress(stored)
  local m = bytes and Cmdl.parse(bytes)
  local mat = m and m.materials[M.SHEET_MAT]
  if not (mat and mat.texture) then return nil, "no sheet material" end
  M._yield7() -- cpworld7: (a warm step ends here when run by M.warmStep)
  local L = { addA = (mat.diffuse[4] or 178) / 255, tile = M.FALLBACK.tile, under = M.FALLBACK.under, rate = M.FALLBACK.rate }
  local um = m.materials[M.UNDER_MAT]
  if um and not um.texture and um.diffuse and um.diffuse[4] then L.under = { um.diffuse[1] / 255, um.diffuse[2] / 255, um.diffuse[3] / 255, um.diffuse[4] / 255 } end
  local okJ, jac = pcall(measure, bytes, m, mat)
  if okJ and jac then L.tile = jac; M.stats.measured = true end
  M._yield7() -- cpworld7
  -- the extra layer's texture + rest transform (render/gfx/GfxLayersImport's trailer)
  local layHash, layScale = nil, { 1, 1 }
  local okL, tr = pcall(require("src.colosseum.render.gfx.GfxLayersImport").parse, bytes)
  local list = okL and tr and tr.entries and tr.entries[M.SHEET_MAT]
  local l1 = list and list[1]
  if l1 then
    layHash = l1.slot and m.textures[l1.slot + 1]
    layScale = { (l1.uvScale and l1.uvScale[1]) or 1, (l1.uvScale and l1.uvScale[2]) or 1 }
  end
  local baseHash = m.textures[mat.texture + 1]
  -- the tracks (.cman) and the room clock
  local MA, Fmt = require("src.colosseum.models.MatAnim"), require("src.colosseum.models.MatAnimFormat")
  local path = MA.pathFor(rec.file)
  local cs = path and pf.cache:read(path)
  local doc = cs and Fmt.parse(Fmt.decompress(cs))
  L.l0 = doc and drift(doc, Fmt, M.SHEET_MAT, false) or { u0 = 0, v0 = 0, du = 2, dv = 2, frames = M.FALLBACK.frames }
  L.l1 = doc and drift(doc, Fmt, M.SHEET_MAT, true) or { u0 = 0.28, v0 = 0.28, du = -1, dv = 2, frames = M.FALLBACK.frames }
  local RA = require("src.colosseum.models.RoomAnim")
  local okR, slow = pcall(RA.slowMat, RA.doc(pf), rec.archive, rec.field and rec.field.rid)
  L.rate = RA.matRate(okR and slow or false)
  L.layScale = layScale
  M._yield7() -- cpworld7
  -- the images: our own TexCache (wrap repeat on our own Image objects; the field's are left alone)
  local TC = require("src.colosseum.render.TexCache")
  local tc = TC.new(pf.cache, pf.index, {})
  L.base = tc:get(baseHash)
  M._yield7() -- cpworld7
  L.lay = (layHash and tc:get(layHash)) or L.base
  M._yield7() -- cpworld7
  if not L.base then return nil, "texture " .. tostring(baseHash) end
  for _, img in ipairs({ L.base, L.lay }) do pcall(img.setWrap, img, "repeat", "repeat") end
  L.tc = tc
  pcall(function() -- cpworld7: Agate's small STREAM material (the cascades between its ponds) for the grove brook's cascades
    for _, mi in ipairs(M.STREAM_MATS) do
      local sm = m.materials[mi]
      local sh = sm and sm.texture and m.textures[sm.texture + 1]
      local img = sh and tc:get(sh)
      if img then
        pcall(img.setWrap, img, "repeat", "repeat")
        local okS, js = pcall(measure, bytes, m, sm)
        L.stream = { tex = img, mat = mi, addA = (sm.diffuse and sm.diffuse[4] or 200) / 255, tile = (okS and js) or M.STREAM_FALLBACK.tile,
          l0 = (doc and drift(doc, Fmt, mi, false)) or { u0 = 0, v0 = 0, du = 0, dv = -4, frames = M.FALLBACK.frames }, measured = okS and js ~= nil }
        return
      end
    end
  end)
  return L
end

function M.look(pf)
  if M.OFF then return nil, "off" end
  if not (pf and pf.cache and pf.index and love and love.graphics) then return nil, "no cache" end
  if cacheKey == pf.cache then return look or nil, look == false and M.stats.why or nil end
  cacheKey, look = pf.cache, false
  local t0 = love.timer.getTime()
  local ok, res, why = pcall(build, pf)
  if ok and res then look = res; M.stats.loaded = M.stats.loaded + 1; M.stats.why = nil
  else M.stats.why = tostring(ok and why or res) end
  M.stats.ms = (love.timer.getTime() - t0) * 1000
  return look or nil, M.stats.why
end

-- cpworld7: one warm phase per call; true once the look is ready (or failed / off / no cache)
function M.warmStep(pf)
  if M.OFF or not (pf and pf.cache and pf.index and love and love.graphics) then M.warm.done = true; return true end
  if cacheKey == pf.cache then warmCo = nil; M.warm.done = true; return true end
  local t0 = love.timer.getTime()
  if not warmCo then warmCo = coroutine.create(function() return pcall(build, pf) end) end
  local okR, ok, res, why = coroutine.resume(warmCo)
  local ms = (love.timer.getTime() - t0) * 1000
  M.warm.steps = M.warm.steps + 1; M.warm.maxMs = math.max(M.warm.maxMs, ms); M.stats.ms = (M.stats.ms or 0) + ms
  if coroutine.status(warmCo) ~= "dead" then return false end
  warmCo = nil
  if cacheKey == pf.cache then M.warm.done = true; return true end -- (M.look built it meanwhile)
  cacheKey, look = pf.cache, false
  if okR and ok and res then look = res; M.stats.loaded = M.stats.loaded + 1; M.stats.why = nil
  else M.stats.why = tostring((not okR and ok) or (ok and why) or res) end
  M.warm.done = true
  return true
end

-- the tracks at the room clock: t seconds -> frame t * rate, looping over each target's frames (integer tile drifts: seamless)
function M.offsets(L, t)
  local function at(l)
    local fr = (l.frames and l.frames > 0) and l.frames or 299
    local f = ((t or 0) * (L.rate or 21)) % fr
    return l.u0 + l.du * f / fr, l.v0 + l.dv * f / fr
  end
  local a, b = at(L.l0)
  local c, d = at(L.l1)
  return a, b, c, d
end

-- cpworld7: the stream material's base offset at the room clock (u, v)
function M.streamOffsets(L, t)
  local l = L and L.stream and L.stream.l0
  if not l then return 0, 0 end
  local fr = (l.frames and l.frames > 0) and l.frames or 299
  local f = ((t or 0) * (L.rate or 21)) % fr
  return l.u0 + l.du * f / fr, l.v0 + l.dv * f / fr
end

function M.reset() cacheKey, look = nil, nil end

return M
