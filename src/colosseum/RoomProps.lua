-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROOM PROPS (round 8, cacheVersion 7): the animated parts of a room model.
--
-- No love.* here. A room DAT's scene_data holds several MODEL SETS (FORMATS.md
-- "Scene / model graph"): the big ones are the room itself, and the small
-- ones with their own AnimJoints are its props - every automatic door is a
-- set of 2-4 joints with two clips (1 opens it, 2 closes it: 19-20 frames;
-- sliding doors move a joint, swinging ones turn it), a few are other props
-- (a lift, a crane, a fan: clips of 70+ frames).
--
-- The importer keeps the room STATIC (one merged mesh, as before: the field
-- draws it with no per-frame work) minus the prop sets, and writes each
-- prop set as its own small skinned model (.cmdl v2 + .canm, the character
-- path): rec.props = { { file, anim, clips, joints, skin, center, set } }.
-- The field poses a prop only while a clip plays (field/FieldProps).
--
-- A prop set: at least one AnimJoint and at most MAX_JOINTS joints. Big
-- sets with an AnimJoint (the main room's fans and water, 4-17 animated
-- joints of 100-280) stay static: animating them means skinning the whole
-- room (PLAN.md).

local P = {}

P.MAX_JOINTS = 24

-- the joints under a JObj (child +0x08, next +0x0C), capped
local function countJoints(dat, j, guard)
  guard = guard or { n = 0 }
  local n = 0
  while j and guard.n < 4096 do
    guard.n = guard.n + 1
    n = n + 1
    local child = dat:ptr(j + 8)
    if child and math.floor(dat:u32(j + 4) / 0x1000) % 2 == 0 then n = n + countJoints(dat, child, guard) end
    j = dat:ptr(j + 0x0C)
  end
  return n
end
P.countJoints = countJoints

-- The model sets of a scene_data DAT: { { index (1-based, scene order),
-- root (JObj), anims = { AnimJoint offsets }, joints } }
function P.sets(dat)
  local sd = dat:root("scene_data")
  local list = sd and dat:ptr(sd)
  local out = {}
  for i = 0, 255 do
    local set = list and dat:ptr(list + i * 4)
    if not set then break end
    local root = dat:ptr(set)
    local aj = dat:ptr(set + 4)
    local anims = {}
    for k = 0, 255 do
      local a = aj and dat:ptr(aj + k * 4)
      if not a then break end
      anims[#anims + 1] = a
    end
    out[#out + 1] = { index = i + 1, root = root, anims = anims, joints = root and countJoints(dat, root) or 0 }
  end
  return out
end

-- which sets are props: { [set index] = set }
function P.propSets(dat)
  local out, n = {}, 0
  for _, s in ipairs(P.sets(dat)) do
    if s.root and #s.anims > 0 and s.joints > 0 and s.joints <= P.MAX_JOINTS then out[s.index] = s; n = n + 1 end
  end
  return out, n
end

-- the clips of one prop set (joints numbered inside the set, as its own
-- skeleton numbers them: HsdScene, depth first)
function P.clips(dat, set, jointCount, skel, branch) -- xd31c: skel (optional) = the decode's skeleton (Instance12 copy joints' tracks); xd32c: branch = models/BranchVis32 tracks
  local A = require("src.colosseum.HsdAnim")
  local clips = {}
  for _, root in ipairs(set.anims) do
    local ok, c = pcall(A.rawAnimJoint, dat, root)
    if ok and c then
      local kept = {}
      for _, t in ipairs(c.tracks) do if t.joint <= jointCount then kept[#kept + 1] = t end end
      c.tracks, c.set = kept, 1
      clips[#clips + 1] = c
    end
  end
  if branch then pcall(require("src.colosseum.models.BranchVis32").addTracks, dat, set, clips, jointCount) end -- xd32c: BRANCH (visibility) tracks -> scale tracks (XD only: env.branchVis)
  if skel then pcall(require("src.colosseum.models.Instance12").dupTracks, clips, skel) end -- xd31c
  return clips
end

-- Build every prop of a room DAT. env = { texture(tex) -> name, write(path,
-- bytes), digest(bytes) -> hex, modelDir, animDir, compress(bytes),
-- compressAnim(bytes) }. Returns the prop records (sorted by set) and
-- the sets to leave out of the static room ({ [root JObj] = true }:
-- HsdScene.decode's opts.skipRoots).
function P.build(dat, env)
  local Scene = require("src.colosseum.HsdScene")
  local Cmdl = require("src.colosseum.CmdlFormat")
  local Canm = require("src.colosseum.CanmFormat")
  local sets = P.propSets(dat)
  local props, skip = {}, {}
  local order = {}
  for si in pairs(sets) do order[#order + 1] = si end
  table.sort(order)
  for _, si in ipairs(order) do
    local set = sets[si]
    local show = env.branchVis and require("src.colosseum.models.BranchVis32").showJoints(dat, set) or nil -- xd32c: XD only (XdImport opts.branchVis32): the HIDDEN joints a BRANCH track shows
    Scene._p4props = true -- xdplay4: shape-anim PObjs of a prop set are skipped (HsdScene SHAPE_SKIP_P4)
    local ok, res = pcall(Scene.fromJObj, dat, set.root, { texDecode = false, skin = true, showHidden = show })
    Scene._p4props = nil -- xdplay4
    if ok and res and #res.meshes > 0 then
      local bytes, info = Cmdl.build(res, function(tex) return env.texture(tex.image) end)
      if info and info.joints and info.joints > 0 then
        local clips = P.clips(dat, set, info.joints, res.skel, show ~= nil) -- xd31c: res.skel; xd32c: BRANCH tracks
        local id = env.digest(bytes):sub(1, 20)
        local file = env.modelDir .. id .. ".cmdl"
        env.write(file, env.compress(bytes))
        local rec = { set = si, file = file, joints = info.joints, skin = info.palette, verts = info.verts,
          bmin = info.bmin, bmax = info.bmax, tex = info.textures, mats = info.materials }
        if show then rec.vis32 = true end -- xd32c: its clips carry BRANCH visibility as scale tracks (a clip showing every joint is no "bind-pose clip": models/ScenePose)
        if env.branchVis and require("src.xd.XdCnst8").CNST_IMPORT then local okC, cn = pcall(require("src.xd.XdCnst8").collect, dat, set.root); if okC and cn then rec.cnst = cn end end -- xdcut8: NEXT CACHE (XDCUT8CNST=1, XD only): the set's RObj position constraints (the crane's rider locator)
        if info.bmin and info.bmax then
          rec.center = { (info.bmin[1] + info.bmax[1]) / 2, (info.bmin[2] + info.bmax[2]) / 2, (info.bmin[3] + info.bmax[3]) / 2 }
        end
        if #clips > 0 then
          rec.anim = env.animDir .. id .. ".canm"
          env.write(rec.anim, env.compressAnim(Canm.build(clips, info.joints)))
          rec.clips = {}
          for i, c in ipairs(clips) do rec.clips[i] = math.floor(c.frames + 0.5) end
        end
        props[#props + 1] = rec
        skip[set.root] = true
      end
    end
  end
  return props, skip
end

-- A door's prop: the one whose centre is nearest (x, z), within reach.
P.DOOR_REACH = 45
function P.nearest(props, x, y, z, reach)
  reach = reach or P.DOOR_REACH
  local best, bd
  for i, p in ipairs(props or {}) do
    local c = p.center
    if c then
      local dx, dy, dz = c[1] - x, (c[2] - y) * 0.5, c[3] - z
      local d = math.sqrt(dx * dx + dy * dy + dz * dz)
      if d <= reach and (not bd or d < bd) then best, bd = i, d end
    end
  end
  return best, bd
end

return P
