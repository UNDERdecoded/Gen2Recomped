-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- WALKING POKeMON (FOLLOW round 1): THE GENERATED WALK FOR EVERY FIELD POKeMON - the adapter WILDMON round 1's
-- animation seam looks for (plus/wild/WildAnim.CANDIDATES[1]; COLOSSEUM_PLUS.md 33.4 / 32.6).
--   attach(actor, species, plan) -> handle: the actor's model (a disc battle model by reference) gets its rig
--     (follow/FollowRig, cached per model file) and a gait (follow/FollowGait) by the species' body plan
--     (follow/FollowPlans); the actor's draw is wrapped on the instance so the gait poses ITS frame only (models are
--     shared by every actor of a species: the gait rides on the skeleton during this actor's draw, then comes off).
--   step(actor, handle, mode, speed, dt): the gait's phase / blend by the seam's mode (idle / walk / run / swim / fly /
--     hover / dive) and speed; the actor's own clip keeps running (Field updates its NPC list); flyers beat faster.
-- The seam keeps placing the body (x, y, z, facing) and its bob; the gait moves legs / spine / tail.
-- No disc data here.

local W = {}
W.stats = { attached = 0, steps = 0, noRig = 0 }
W.LOD_FAR = 260 -- no gait past this from the camera target (phones: the same as the follower's LOD)

local Gait = require("src.colosseum.follow.FollowGait")
local Plans = require("src.colosseum.follow.FollowPlans")

-- the seam's mode -> the gait's water mode
local WATER = { swim = "surf", dive = "dive" }

-- r3: is the actor's model one a room change released? (the CmdlMesh lost its mesh, or the field's models table holds
-- another model for the file - the field of the follower system or the actor's own)
function W.stale(actor, f)
  local m = actor and actor.m
  if not m then return false end
  if type(m.mesh) == "table" and m.mesh.mesh == nil and m.mesh.parts ~= nil then return true end
  if not f then local F = package.loaded["src.colosseum.follow.Follow"]; f = F and F.state and F.state.f end
  local fm = f and f.models
  local cur = fm and m.rec and m.rec.file and fm[m.rec.file]
  return cur ~= nil and cur ~= m
end

function W.attach(actor, species, plan)
  local F = require("src.colosseum.follow.Follow")
  if not (actor and actor.m and actor.m.mesh) then return nil end
  pcall(F.install)
  local code, _, dex = Plans.of(species)
  local rig = F.rigOf(actor.m, actor.clip or nil, dex)
  if not rig then W.stats.noRig = W.stats.noRig + 1; return nil end
  local h = { gait = Gait.new(rig, code), code = code, species = species }
  -- the seam's bob stays (it places the body); the gait moves the joints
  local cls = getmetatable(actor) and getmetatable(actor).__index
  local prev = rawget(actor, "draw")
  actor.draw = function(self, vp, view, opts, ...)
    local base = prev or (cls and cls.draw)
    if not base then return 0 end
    -- r3: a model from a room that has gone (Field:unloadRoom released its meshes + the TexCache): not drawn (the e6_camp
    -- "Cannot use object after it has been released" crash; WildField keeps no model across rooms now either)
    if W.stale(self) then W.stats.stale = (W.stats.stale or 0) + 1; return 0 end
    local mesh = self.m and self.m.mesh
    local sk = mesh and mesh.skin and mesh.skin.skeleton
    local far = false
    local f = F.state and F.state.f
    local c = f and f.camTarget
    if c and self.x then far = (self.x - c[1]) ^ 2 + (self.z - c[3]) ^ 2 > W.LOD_FAR * W.LOD_FAR end
    if sk and not far then sk.follow1 = h.gait end
    local ok, r = pcall(base, self, vp, view, opts, ...)
    if sk then sk.follow1 = nil end
    if not ok then error(r, 0) end
    return r
  end
  W.stats.attached = W.stats.attached + 1
  return h
end

function W.step(actor, h, mode, speed, dt)
  if not h then return end
  local g = h.gait
  g.mode = WATER[mode] or "land"
  local v = (mode == "idle") and 0 or (speed or 0)
  Gait.step(g, dt or 0, v * (dt or 0), v, 30, 70)
  actor.rate = Gait.clipRate(g)
  W.stats.steps = W.stats.steps + 1
end

return W
