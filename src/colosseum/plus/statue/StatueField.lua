-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ CPLUS-STATUES-1 ("-- cpstat1"): the POKeMON STATUE on each pedestal. On entering a room of statue/StatuePlaces
-- (or an Outpost with statue decor: StatueField.place), each species' disc battle model (.pkx by reference, as
-- legends/LegendField shows a legendary) stands on the pedestal's top, frozen in a pose of its idle clip, scaled to the
-- statue height and the pedestal's width, drawn with statue/StatueMat (the family's material, never the model's textures).
-- Scenery: radius 0 (the pedestal prop blocks), no talk (the pedestal's A sign shows the plaque). No disc cache / no model:
-- nothing is drawn - the pedestal stands alone (stats.missing). Called from hm/HmGround.tick (one "-- cpstat1" line).
local P = require("src.colosseum.plus.statue.StatuePlaces")

local M = {}
M.stats = { shown = 0, missing = 0, removed = 0 }
M.POSE = 0.3          -- where in the idle clip the statue is frozen (fraction of the clip)
M.H = 24              -- default statue height (u)
M.WIDTH = 2.3         -- the statue may be at most this x the pedestal's half width across (wide species are scaled down)

-- pure (tests): the uniform scale for a model of rest-pose bounds (bmin, bmax) on a pedestal of half width `half`
function M.scaleFor(bmin, bmax, h, half)
  local mh = (bmin and bmax) and (bmax[2] - bmin[2]) or 17
  if not (mh and mh > 0) then mh = 17 end
  local sc = (h or M.H) / mh
  if bmin and bmax then
    local wide = math.max(bmax[1] - bmin[1], bmax[3] - bmin[3])
    local cap = (half or 10.5) * M.WIDTH
    if wide > 0 and wide * sc > cap then sc = cap / wide end
  end
  return math.max(0.05, math.min(6, sc))
end

-- cphover1: the frozen pose's own shape (model units): lowest point, height, the BASE's centre (the samples in the lowest
-- BASE_BAND of the height) and its radius, the whole pose's radius about that centre. nil without a skinned mesh.
M.BASE_BAND = 0.2
M.BASE_FIT = 0.85 -- the base's radius <= this x the pedestal's half width (a margin on the top)
M.OVER = 1.7      -- the whole pose's radius <= this x the half width (wings / tails may reach past the rim, not far)
function M.posed(m, clip, frame)
  local mesh = m and m.mesh
  local skin = mesh and mesh.skin
  local sk = skin and skin.skeleton
  if not (sk and skin.basePtr and skin.skinPtr and skin.n) then return nil end
  local okF, ffi = pcall(require, "ffi")
  if not okF then return nil end
  local Rig = require("src.colosseum.follow.FollowRig")
  local vf = ffi.cast("const float*", skin.basePtr)
  local sp = skin.skinPtr
  local function getV(v)
    local o, s = v * 7, v * 8
    return vf[o], vf[o + 1], vf[o + 2], sp[s], sp[s + 1], sp[s + 2], sp[s + 3], sp[s + 4], sp[s + 5], sp[s + 6], sp[s + 7]
  end
  local ok, xs, ys, zs, n = pcall(function()
    local pal = sk:pose(clip, frame or 0)
    local cp = {}
    for i = 1, #pal do cp[i] = pal[i] end
    local x, y, z, _, cnt = Rig.skinSample(sk, cp, skin.n, getV, 1500)
    return x, y, z, cnt
  end)
  pcall(sk.pose, sk, nil, 0)
  if not (ok and n and n > 0) then return nil end
  local low, top = math.huge, -math.huge
  for i = 1, n do low = math.min(low, ys[i]); top = math.max(top, ys[i]) end
  local h = math.max(0.5, top - low)
  local band = low + h * M.BASE_BAND
  local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
  for i = 1, n do
    if ys[i] <= band then x0, x1, z0, z1 = math.min(x0, xs[i]), math.max(x1, xs[i]), math.min(z0, zs[i]), math.max(z1, zs[i]) end
  end
  local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
  local rb, ro = 0, 0
  for i = 1, n do
    local d = math.sqrt((xs[i] - cx) ^ 2 + (zs[i] - cz) ^ 2)
    if ys[i] <= band and d > rb then rb = d end
    if d > ro then ro = d end
  end
  return { low = low, top = top, height = h, cx = cx, cz = cz, rBase = rb, rAll = ro, n = n }
end
-- pure (tests): the scale of a posed shape on a pedestal: the statue height, then the base / the whole pose fitted
function M.fitScale(pz, h, half)
  half = half or 10.5
  local sc = (h or M.H) / math.max(0.5, pz.height)
  if pz.rBase > 0 and pz.rBase * sc > half * M.BASE_FIT then sc = half * M.BASE_FIT / pz.rBase end
  if pz.rAll > 0 and pz.rAll * sc > half * M.OVER then sc = half * M.OVER / pz.rAll end
  return math.max(0.05, math.min(6, sc))
end

-- cphover1: StatuePlaces names NATIONAL dex numbers; the disc's model table is keyed by its internal index (Hoenn 277..411)
function M.indexOf(dex)
  dex = tonumber(dex)
  if not dex or dex <= 251 then return dex end
  local ok, plan = pcall(require, "src.colosseum.plus.data.encounters.dex_plan")
  local s = ok and type(plan) == "table" and plan.species and plan.species[dex]
  return (s and s.index) or dex
end

local function modelFor(f, sp, isIndex)
  if not isIndex then sp = M.indexOf(sp) end -- cphover1 (cpstat2: an outpost statue already holds the disc index, as the party does)
  local S = require("src.colosseum.field.FieldSummary17")
  local okD, d = pcall(S.data, f) -- cpstat2: no cache at all (a visitor's / a test's field) = no statue, never an error
  if not okD then return nil end
  local archive = d and S.archiveFor(d, sp, 0)
  local rec = archive and S.record(f, archive)
  if not rec then return nil end
  local ok, m = pcall(require("src.colosseum.field.FieldActor").model, f, rec)
  if not (ok and m and m.mesh) then return nil end
  return m, archive, d
end

-- cpstat2 (HOVER-1's leftover: "statue stems for levitators (they rest on their lowest point instead)"): a species that
-- floats in its battle pose (national dex) stands on a slim STEM - the family's own round pedestal drawn thin, in the statue
-- material - so it hovers over the pedestal as the POKeMON does, instead of resting its lowest point on the top.
M.LEVITATE = { [81] = true, [82] = true, [92] = true, [93] = true, [109] = true, [110] = true, [137] = true, [151] = true, [200] = true,
  [201] = true, [233] = true, [251] = true, [292] = true, [337] = true, [338] = true, [343] = true, [344] = true, [353] = true,
  [355] = true, [358] = true, [374] = true, [375] = true, [380] = true, [381] = true, [385] = true }
M.STEM = 0.3       -- the stem's height as a share of the statue height
M.STEM_R = 0.16    -- the stem's width as a share of the round pedestal's (10.5 u -> ~1.7 u)
M.STEM_TOP = 18    -- the round pedestal model's top (catalog statues.<fam>_round `top`)
-- pure (tests): the national dex of a statue entry (an outpost statue holds the disc index)
function M.dexOf(s)
  if not (s and s.species) then return nil end
  if s.isIndex then return require("src.colosseum.plus.statue.StatueDecor").dexOf(s.species) end
  return tonumber(s.species)
end
function M.levitates(s) local dex = M.dexOf(s); return dex ~= nil and M.LEVITATE[dex] == true end
-- pure (tests): the stem's height for a statue of height h
function M.stemHeight(s) return M.levitates(s) and (s.h or M.H) * M.STEM or 0 end
-- the stem: a draw table for StatueMat (m, facing, world) or nil (no library model)
local function stemFor(f, s, top, hs)
  local okC, content = pcall(function() return require("src.colosseum.plus.PlusBoot").active.watcher.content end)
  local ok, m = pcall(require("src.colosseum.plus.assets.Pieces").fieldModel, f, "statues." .. tostring(s.fam or "stone") .. "_round", 1, okC and content or nil)
  if not (ok and m and m.mesh) then return nil end
  local r = math.rad(s.f or 0)
  local k = M.STEM_R * (s.scale or 1)
  local sy = hs / M.STEM_TOP
  local c, sn = math.cos(r) * k, math.sin(r) * k
  local W = { c, 0, sn, s.x, 0, sy, 0, top, -sn, 0, c, s.z, 0, 0, 0, 1 }
  return { m = m, facing = s.f or 0, world = function() return W end, cpStem = true }
end

-- one statue actor (s: species, fam, x, z, f, h; top = the world height of the pedestal's top; half = its half width)
function M.make(f, s, top, half)
  local mdl, archive, d = modelFor(f, s.species, s.isIndex) -- cpstat2: + isIndex
  if not mdl then M.stats.missing = M.stats.missing + 1; return nil end
  local stem, hs = nil, M.stemHeight(s) -- cpstat2: a levitator's stem
  if hs > 0 then stem = stemFor(f, s, top, hs); if stem then top = top + hs else hs = 0 end end
  local A = require("src.colosseum.field.FieldActor")
  local a = A.new(mdl, nil, s.x, top, s.z, s.f or 0)
  local info = d and d.models and d.models[archive]
  local ci = (info and info.idle and mdl.anims and info.idle + 1 <= #mdl.anims.clips) and info.idle + 1 or nil
  a.clipIx = ci
  a.clip = ci and A.clip(mdl, ci) or false
  a.frame = a.clip and math.max(0, (a.clip.frames or 1) * (s.pose or M.POSE)) or 0
  local rb = mdl.rec or {}
  local sc = M.scaleFor(rb.bmin, rb.bmax, s.h, half)
  a.y = top - ((rb.bmin and rb.bmin[2]) or 0) * sc
  -- cphover1 (user 2026-12-27: "The pedestal pokemon aren't sitting perfectly on the pedestal"): seated by THE FROZEN POSE
  -- itself (skinned, M.posed): its lowest point exactly on the top (no gap, no sinking - a levitator / a flyer rests on its
  -- lowest point), its base centred on the plinth, scaled to the statue height and so the base fits the top with a margin
  local ox, oz = 0, 0
  local pz = M.SEAT ~= false and M.posed(mdl, a.clip or nil, a.frame) or nil
  if pz then
    sc = M.fitScale(pz, s.h, half)
    a.y = top - pz.low * sc
    local r = math.rad(s.f or 0)
    local c, sn = math.cos(r), math.sin(r)
    ox, oz = -(c * pz.cx + sn * pz.cz) * sc, -(-sn * pz.cx + c * pz.cz) * sc
    a.cpSeat = pz
  end
  a.world = function(self)
    local r = math.rad(self.facing)
    local c, sn = math.cos(r) * sc, math.sin(r) * sc
    return { c, 0, sn, self.x + ox, 0, sc, 0, self.y, -sn, 0, c, self.z + oz, 0, 0, 0, 1 }
  end -- cphover1 (+ ox / oz)
  a.update = function() end -- frozen
  a.draw = function(self, vp, view, opts)
    local SM = require("src.colosseum.plus.statue.StatueMat")
    if stem then pcall(SM.draw, stem, vp, view, opts, s.fam, s.shadow) end -- cpstat2: the levitator's stem
    return SM.draw(self, vp, view, opts, s.fam, s.shadow) -- cpstat2: + the purified rim
  end
  a.radius, a.cpStatue, a.cpScale, a.cpFam, a.cpSpecies = 0, true, sc, s.fam, s.species
  a.cpStem, a.cpStemH, a.cpShadow, a.cpTop = stem, hs, s.shadow, top -- cpstat2
  M.stats.shown = M.stats.shown + 1
  return a
end

-- put a list of statues into the field (each: species, fam, shape, x, y, z, f, scale?, h?); `key` marks whose they are
function M.place(f, list, key)
  if not (f and f.npcs) then return 0 end
  local n = 0
  for _, s in ipairs(list or {}) do
    if s.species then
      local a = M.make(f, s, (s.y or 0) + P.top(s), P.half(s))
      if a then a.cpKey = key; a.cpRec = f.rec; f.npcs[#f.npcs + 1] = a; n = n + 1 end
    end
  end
  return n
end

-- remove the statues placed under `key` (nil = all)
function M.clear(f, key)
  if not (f and f.npcs) then return end
  local keep = {}
  for _, a in ipairs(f.npcs) do
    if a.cpStatue and (key == nil or a.cpKey == key) then M.stats.removed = M.stats.removed + 1 else keep[#keep + 1] = a end
  end
  f.npcs = keep
end

function M.tick(session, f, dt)
  if not (f and f.npcs and f.rec) then return end
  for _, a in ipairs(f.npcs) do
    if a.cpStatue and a.cpRec ~= f.rec then M.clear(f); break end
  end
  if f._cpstat1 == f.rec then return end
  f._cpstat1 = f.rec
  local pr = f.rec.plusRoom
  local list = pr and pr.id and P.ROOMS[pr.id]
  if list then M.place(f, list, "room") end
end

return M
