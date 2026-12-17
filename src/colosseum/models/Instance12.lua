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
-- env: { worldOf, mul, inverse, xform, xformN, meshes, walkOne(child, outerM, inst, owner), skin }
function M.run(queue, env)
  local i = 0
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
    env.walkOne(child, m, inst, owner)
    local xform, xformN = env.xform, env.xformN
    local inf = env.skin and { owner, 1 } or nil -- r13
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
