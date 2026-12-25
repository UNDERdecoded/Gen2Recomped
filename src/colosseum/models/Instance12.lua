-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- JOBJ_INSTANCE JOINTS (flag 0x1000) DRAWN AS THE GAME DRAWS THEM (models round 12, the user bug "many palm trees
-- are missing in Phenac City"). No disc data here; no love.* (import side).
--
-- FROM CODE (start.dol, the model display 0x800E9E90, the only caller of the billboard maker 0x80197B6C besides
-- 0x800EA820): for a joint with flag 0x1000 (and not 0x10 HIDDEN) the game sets up its matrix and its child's
-- (0x8019D9DC), takes inverse(child.mtx) (0x800A2EB4), concatenates jobj.mtx * that (0x800A2D98) and, when it was
-- handed one, the incoming matrix * that; then it draws the CHILD (one joint, not its next siblings) and the child's
-- own subtree under that extra matrix (recursive 0x800E9E90 with r4 = the product). The child is an ordinary joint
-- that also lives somewhere else in the tree (drawn there as usual); every instance draws one more copy of it, placed
-- so the child's world matrix lands on the instance joint's world matrix. An instance whose child is itself an
-- instance nests (the product is passed down).
--
-- Before round 12 HsdScene skipped an instance joint's child ("drawn where it really lives"), so only the original
-- was drawn: Phenac M1_out set 7 holds 7 instances of the palm (a 15-joint IK tree) and 7 of its planter / base,
-- set 8 4 copies of another part; the battle stage M1_out_bf 9 more. Scan: scratch models12 lua/inst12.lua.
--
-- HOW (static path only, i.e. rooms / stages decoded without a skeleton): HsdScene's draw walk queues every
-- (instance joint, child, outer matrix); after the walk each queued child is walked again ALONE (its subtree, not its
-- siblings, a fresh cycle guard) and the vertices it appended to the meshes are moved by
-- M = outer * world(instance) * inverse(world(child)) (positions by M, normals by M's 3x3, renormalised).
-- Round 12 left skinned decodes alone (a baked copy would be pulled back by the skin); round 13 handles them
-- (below, M.SKINNED): the room prop sets and the big sets' moving parts do carry instances; characters / POKeMON
-- do not (disc sweep: scratch models13 lua/inst13sweep.lua).

local M = {}
M.ENABLED = true
M.SKINNED = true -- models r13: skinned decodes (prop sets, the big sets' moving parts) draw their instances too
M.MAX = 4096 -- queue cap (a misread pointer must not loop)
M.stats = { instances = 0, verts = 0, capped = 0 }

-- MODELS ROUND 13: SKINNED decodes (the room prop sets RoomProps decodes with a skeleton - D4_out_2 set 6,
-- M4_enter_1F set 2 - and the big sets' moving-part models, BigSetImport: M4_bottom_colo's two instances of its
-- turning part). There the vertices go out in BIND space and follow joints at run time, so a copy is placed with
-- the bind-space matrices (env.worldOf = HsdScene's bindSpaceOf) and every copied vertex is re-bound to the
-- OUTERMOST instance joint alone (env.skin: mesh.skin[k] = { instance, 1 }). At run time that gives
--   anim(instance) * inverse(bind(child)) * bind(J) * local = anim(instance) * inverse(child) * J * local,
-- the game's own product (jobj.mtx * inverse(child.mtx) * child subtree) whenever the child's subtree does not move
-- against the child itself - exact for every case on the disc (all skinned targets are ONE joint: scan
-- models13 out/inst13sweep.txt). M4_bottom_colo: both instance joints and their child turn with the set's clip,
-- so the three copies (0, 120, 240 degrees) turn together, as in the game.
-- XD-CACHE-31 (-- xd31c): COPY JOINTS for skinned decodes (env.skel). Round 13's re-bind to the owner alone lost
-- what the child's subtree does on its own - a billboard child (XD's chamber stage r_hole_rl: instance joint 37's
-- child is joint 26, a kind-1 billboard glow; it drew as a flat disc turning with the stage, edge-on a white streak)
-- and animated / moving descendants. Now each copy gets its own joints, appended after the decode's joints (the
-- AnimJoint numbering of every set stays as it was: importers find a set's base by its root's skel.index):
--   copy(child) = identity local under the instance joint (or under the copy of a nested instance joint): the game's
--     jobj.mtx * inverse(child.mtx) * child.mtx = jobj.mtx, so the child's own animation cancels; its flags stay
--     (a billboard child is still turned to the camera at draw time, 0x80197B6C runs inside 0x800E9E90);
--   copy(desc) = desc's r / s / t / flags / IK hint under copy(parent), and its clip tracks (M.dupTracks; skel.copies
--     maps copy -> original for descendants only);
--   copy.invBind = invBind(orig) * inverse(m) (m = the copy's placement, the vertices are moved by it as before), so
--     at rest a copied vertex lands at world(inst) * inverse(world(child)) * (the original's place).
-- The copied vertices' influences point to the copy joints (keys "i12:<ix>" in skel.index). Past M.MAX_COPIES copy
-- joints in one decode (palette room) a copy falls back to round 13's re-bind.
M.COPY_JOINTS = true -- xd31c
M.MAX_COPIES = 96 -- xd31c
local function copyJoints(q, env, m, nOrig, before)
  local skel = env.skel
  local idx, J = skel.index, skel.joints
  local ci, ii = idx[q[2]], idx[q[1]]
  if not (ci and ii and J[ci] and ci <= nOrig) then return nil end
  local sub, inSub = { ci }, { [ci] = true } -- depth-first: the child's subtree follows it
  for d = ci + 1, nOrig do
    local p = J[d].parent or 0
    if inSub[p] then sub[#sub + 1] = d; inSub[d] = true else break end
  end
  if (skel.i12copies or 0) + #sub > M.MAX_COPIES then return nil end
  do -- a child with a scale other than 1 hands its HSD scl (HsdScl) / IK hint scale to the descendants; the identity
    -- copy cannot (Colosseum M1_out set 7's palms drew 292 units off at rest): round 13's re-bind for those
    local s = J[ci].s
    if #sub > 1 and not (math.abs(s[1] - 1) < 1e-4 and math.abs(s[2] - 1) < 1e-4 and math.abs(s[3] - 1) < 1e-4) then return nil end
    -- a subtree whose rest pose is not its bind pose (inverse binds that do not invert the rest worlds: the palms'
    -- IK trees, M1_out set 7, 288 units apart): the copy would show the rest pose where round 13 showed the bind
    -- pose - keep round 13 there (Colosseum's look unchanged); single-joint copies are the same either way
    if #sub > 1 then
      for _, o in ipairs(sub) do
        local oj = J[o]
        if oj.world and oj.invBind then
          local w = env.mul(oj.world, oj.invBind)
          local id = { 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0 }
          for k = 1, 12 do
            local tol = (k % 4 == 0) and 1e-2 or 1e-3
            if math.abs((w[k] or 0) - id[k]) > tol then return nil end
          end
        end
      end
    end
  end
  skel.i12copies = (skel.i12copies or 0) + #sub
  local im = env.inverse(m)
  local map, keys = {}, {}
  for _, o in ipairs(sub) do
    local oj = J[o]
    local nix = #J + 1
    local nj = { flags = oj.flags }
    if o == ci then
      nj.parent = (q.pmap and q.pmap[ii]) or ii
      nj.r, nj.s, nj.t = { 0, 0, 0 }, { 1, 1, 1 }, { 0, 0, 0 }
    else
      nj.parent = map[oj.parent] or 0
      nj.r, nj.s, nj.t = { oj.r[1], oj.r[2], oj.r[3] }, { oj.s[1], oj.s[2], oj.s[3] }, { oj.t[1], oj.t[2], oj.t[3] }
      nj.ikLen = oj.ikLen
      skel.copies = skel.copies or {}
      skel.copies[nix] = o
    end
    if oj.world then nj.world = env.mul(m, oj.world) end
    nj.invBind = oj.invBind and env.mul(oj.invBind, im) or (nj.world and env.inverse(nj.world)) or nil
    J[nix] = nj
    keys[o] = "i12:" .. nix
    idx[keys[o]] = nix
    map[o] = nix
  end
  local cache = {}
  for _, mesh in ipairs(env.meshes) do
    local sk = mesh.skin
    if sk then
      for k = (before[mesh] or 0) + 1, #mesh.verts, 12 do
        local vi = (k - 1) / 12 + 1
        local inf = sk[vi]
        if inf then
          local n = cache[inf]
          if not n then
            n = { owner = inf.owner }
            for a = 1, #inf, 2 do
              local o = idx[inf[a]]
              n[a], n[a + 1] = (o and keys[o]) or inf[a], inf[a + 1]
            end
            cache[inf] = n
          end
          sk[vi] = n
        end
      end
    end
  end
  M.stats.copyJoints = (M.stats.copyJoints or 0) + #sub
  return map
end

-- xd31c: the copies' clip tracks (descendants only; the copied child keeps its identity local). clips = the
-- importer's clip list ({ tracks = { { joint, channel, ... } } }); skel.copies = { [copy ix] = original ix }
function M.dupTracks(clips, skel)
  local cp = skel and skel.copies
  if not (cp and next(cp) and clips) then return clips end
  local by = {}
  for c, o in pairs(cp) do by[o] = by[o] or {}; by[o][#by[o] + 1] = c end
  for _, l in pairs(by) do table.sort(l) end
  for _, clip in ipairs(clips) do
    local add = {}
    for _, t in ipairs(clip.tracks or {}) do
      local l = by[t.joint]
      if l then
        for _, c in ipairs(l) do
          local n = {}
          for k, v in pairs(t) do n[k] = v end
          n.joint = c
          add[#add + 1] = n
        end
      end
    end
    for _, n in ipairs(add) do clip.tracks[#clip.tracks + 1] = n end
  end
  return clips
end

-- env: { worldOf, mul, inverse, xform, xformN, meshes, walkOne(child, outerM, inst, owner), skin, skel (xd31c) }
function M.run(queue, env)
  local i = 0
  local nOrig = env.skel and #env.skel.joints or 0 -- xd31c: the decode's own joints (copies go after them)
  while i < #queue do
    i = i + 1
    if i > M.MAX then M.stats.capped = M.stats.capped + 1; break end
    local q = queue[i]
    local inst, child, outer = q[1], q[2], q[3]
    local owner = q[4] or inst -- r13: the outermost instance (a nested copy follows it)
    local m = env.mul(env.worldOf(inst), env.inverse(env.worldOf(child)))
    if outer then m = env.mul(outer, m) end
    local before = {}
    for _, mesh in ipairs(env.meshes) do before[mesh] = #mesh.verts end
    local q0 = #queue -- xd31c
    env.walkOne(child, m, inst, owner)
    local xform, xformN = env.xform, env.xformN
    local inf = env.skin and { owner, 1 } or nil -- r13
    local map = (inf and env.skel and M.COPY_JOINTS) and copyJoints(q, env, m, nOrig, before) or nil -- xd31c
    if map then
      inf = nil
      for k = q0 + 1, #queue do queue[k].pmap = map end -- xd31c: a nested instance's copy hangs under this pass's copy of its instance joint
    end
    for _, mesh in ipairs(env.meshes) do
      local v = mesh.verts
      local s = (before[mesh] or 0)
      for k = s + 1, #v, 12 do
        v[k], v[k + 1], v[k + 2] = xform(m, v[k], v[k + 1], v[k + 2])
        v[k + 9], v[k + 10], v[k + 11] = xformN(m, v[k + 9], v[k + 10], v[k + 11])
        if inf and mesh.skin then mesh.skin[(k - 1) / 12 + 1] = inf end -- r13
        M.stats.verts = M.stats.verts + 1
      end
    end
    M.stats.instances = M.stats.instances + 1
    if env.skin then M.stats.skinned = (M.stats.skinned or 0) + 1 end -- r13
  end
end

return M
