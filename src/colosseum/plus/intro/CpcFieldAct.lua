-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+: THE CINEMATICS' ACTING, FOR A POKeMON THAT STANDS IN A ROOM (cpcanim3). The user (2026-12-29): "implement better
-- walking animations for every follower pokemon as well as the cutscene pokemon animations". A legendary in its hall, a captive
-- in a cellar, a homecoming (legends/LegendField, LegendGems.spawn) played its battle idle and nothing else. CpcAct's layer goes
-- on here too: planted feet and a weight that shifts, breath, eyes that find Wes when he comes near, head and tail that follow.
--   M.attach(a, species, sc, f) once, on the field actor (field/FieldActor) after its own world function is set.
-- The actor's place, size, clip and height stay the caller's. Off: CpcAct.ON = false, or M.ON = false (env CPCANIM3=0).

local M = {}
M.ON = not (os and os.getenv and os.getenv("CPCANIM3") == "0")
M.SEE = 170 -- u: nearer than this it looks at Wes
M.FAR = 700 -- u: farther than this only its clip plays
M.stats = { attached = 0, err = nil }
local sin, cos, rad = math.sin, math.cos, math.rad

function M.attach(a, species, sc, f)
  if not M.ON or not a or rawget(a, "cpFA") then return false end
  local Act = require("src.colosseum.plus.intro.CpcAct")
  local mesh = a.m and a.m.mesh
  if not (Act.ON and mesh and mesh.skin and a.clip and a.clipIx) then return false end
  local pa = { m = a.m, species = species, idle = a.clipIx }
  local ok, act = pcall(Act.setup, pa)
  if not ok or not act then M.stats.err = not ok and tostring(act) or M.stats.err; return false end
  pa.act = act
  local eye = { 0, 0, 0 }
  local near, none = { eye }, {}
  local pl = { T = 0, S = { foes = none } }
  local spec = { pos = { 0, 0, 0 }, fwd = { 0, 0, 1 }, ground = true, foes = none }
  local rigG = act.rig.ground or 0
  a.cpFA = { pl = pl, pa = pa, spec = spec, act = act }
  local world0, upd0, draw0 = a.world, a.update, a.draw
  local cur -- this draw's placed matrix
  a.world = function(self)
    if cur and self == a then return cur end
    return world0(self)
  end
  a.update = function(self, dt)
    pl.T = pl.T + math.min(dt or 0, 0.1)
    return upd0(self, dt)
  end
  a.draw = function(self, vp, view, opts)
    cur = nil
    local p = f and f.player
    local dx, dz = p and p.x - self.x or 1e9, p and p.z - self.z or 1e9
    local d2 = dx * dx + dz * dz
    if not (M.ON and Act.ON) or d2 > M.FAR * M.FAR then return draw0(self, vp, view, opts) end
    local r = rad(self.facing)
    spec.fwd[1], spec.fwd[3] = sin(r), cos(r)
    spec.pos[1], spec.pos[2], spec.pos[3] = self.x, self.y + rigG * sc, self.z
    if d2 < M.SEE * M.SEE then eye[1], eye[2], eye[3] = p.x, (p.y or 0) + 13, p.z; spec.foes = near else spec.foes = none end
    local Rig = require("src.colosseum.plus.intro.CpiRig")
    Rig.hook(pa)
    local w0 = world0(self)
    local A = Act.draw(pl, pa, spec, sc, w0)
    if A and A.w then cur = Act.matrix(A, spec, w0) end
    local okD, n = pcall(draw0, self, vp, view, opts)
    mesh.skin.skeleton.cpAct = nil -- (the skeleton is the model's: a follower of the same species draws without this layer)
    cur = nil
    if not okD then error(n, 0) end
    return n
  end
  M.stats.attached = M.stats.attached + 1
  return true
end

-- a start (its own cry, a call): the head goes up, the breath quickens
function M.stir(a, k)
  local c = a and rawget(a, "cpFA")
  if not c then return end
  local A = c.act
  k = k or 1
  A.effort = math.min(1, A.effort + 0.6 * k)
  A.hpv = A.hpv - 3.4 * k
  A.tpv = A.tpv + 2.2 * k
end

return M
