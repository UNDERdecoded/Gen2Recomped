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
-- follow6 (round 6): the wild POKeMON walk on the SAME battle-clip poses as the follower (follow/FollowClips: the clips'
-- planted forward / back / lifted leg poses, the walk check FollowGait.verifyKeys, the sitting rules; the generated
-- walk meanwhile and where nothing walks), at their own scale (the stride matched to the ground they cover), and the
-- gait's body motion (bob, a sitter's stand-up lift / tip, a stub's waddle) rides in the actor's matrix for the legged
-- walkers - as the follower's (Follow.worldOf).

local W = {}
W.stats = { attached = 0, steps = 0, noRig = 0, keyed = 0, surveyed = 0 }
W.LOD_FAR = 260 -- no gait past this from the camera target (phones: the same as the follower's LOD)
W.CLIP_BUDGET = 0.003 -- follow6: s of battle-clip survey a frame, for all the field's POKeMON together
W.BODY = true -- follow6: the gait's body motion in a legged walker's matrix
W._clipT = -math.huge
local function now() local t = love and love.timer and love.timer.getTime; return t and t() or os.clock() end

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
  -- follow6: the actor's scale (WildField's world matrix) - the gait's stride is in model units
  local sc = actor.wildMon and actor.wildMon.sc
  if not sc and actor.world then local okW, M0 = pcall(actor.world, actor); if okW and type(M0) == "table" and M0[6] then sc = M0[6] end end
  h.sc = sc or 1
  h.gait.scale = h.sc
  h.dex, h.m, h.actor = dex, actor.m, actor
  -- follow6: the battle clips surveyed for the legs' own walking poses (FollowClips.job, cached per model file: the
  -- follower and every wild one of the species share one survey); stepped a few ms a frame by W.step
  if F.BATTLE_CLIPS ~= false then
    local okC, Clips = pcall(require, "src.colosseum.follow.FollowClips")
    if okC and Clips.job then
      local sit = h.gait.sit
      local okJ, job = pcall(Clips.job, actor.m, W.infoOf(actor, species), rig, code, actor.clipIx, actor.clip or nil,
        { sitLift = sit and not sit.pitch and sit.lift or 0, noKeys = (sit and sit.pitch) and true or nil,
          stand = (rig.sitting or (sit and (sit.pitch or not sit.crouch)) or F.standPick(dex)) and true or nil, dex = dex }) -- fgait2; fgait3: + picked frames
      if okJ and job then h.clipJob = job end
    end
  end
  -- follow6: a legged walker's body motion rides in its matrix (the seam's own step bob gives way to it)
  if W.BODY and h.gait.legged and h.gait.P.swing then
    h.bob = false
    local baseWorld = actor.world
    actor.world = function(self, ...)
      local g = h.gait
      if not (g.mode == "land" and ((g.walk or 0) > 0.01 or (g.stand or 0) > 0.01 or (g.v2 and (g.v2.w > 0.01 or (g.v2.pk or 0) > 0.01)))) then -- fgait2: + its settling steps
        if baseWorld then return baseWorld(self, ...) end
        return nil
      end
      local dy, pitch, roll, yaw, sy, sxz, side, fwd, sz = Gait.body(g) -- fgait2: + fwd, sz
      return F.matrix(self.x, self.y, self.z, self.facing or 0, yaw, pitch, roll, h.sc, sy, sxz, dy, side, fwd, sz)
    end
  end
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

-- follow6: the species' .pkx model row (its motion rows name the clips' roles for the survey)
function W.infoOf(actor, species)
  local F = package.loaded["src.colosseum.follow.Follow"]
  local f = F and F.state and F.state.f
  local ok, info = pcall(function()
    local S17 = require("src.colosseum.field.FieldSummary17")
    local d = f and (S17.data(f) or F.pkxData(f)) -- fgait3: + XD's table
    local archive = d and S17.archiveFor(d, species, 0)
    return archive and d.models and d.models[archive] or nil
  end)
  return ok and info or nil
end

-- follow6: step a handle's survey (one budget a frame for all of them) and take its poses (Follow.clipStep: the walk
-- check on the shared result)
function W.clipStep(h)
  if not h.clipJob then return end
  local t = now()
  if t - W._clipT < 1 / 60 then return end
  W._clipT = t
  local F = require("src.colosseum.follow.Follow")
  F.clipStep(h, W.CLIP_BUDGET)
  if not h.clipJob then
    W.stats.surveyed = W.stats.surveyed + 1
    if h.gait.keys then W.stats.keyed = W.stats.keyed + 1 end
  end
end

function W.step(actor, h, mode, speed, dt)
  if not h then return end
  local g = h.gait
  g.mode = WATER[mode] or "land"
  if h.clipJob then W.clipStep(h) end -- follow6
  local v = (mode == "idle") and 0 or (speed or 0)
  if actor.x then Gait.track(g, actor.x, actor.z, actor.facing, actor.y) end -- fgait2
  Gait.step(g, dt or 0, v * (dt or 0), v, 30, 70)
  actor.rate = Gait.clipRate(g)
  W.stats.steps = W.stats.steps + 1
end

return W
