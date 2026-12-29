-- Retro Recomped
-- Copyright (c) 2026 Retro Recomped contributors
-- Licensed under the Apache License, Version 2.0 (see LICENSE). No game data here.
--
-- POKEMON XD, XD-CUTSCENES-8 (-- xdcut8): A ROOM SET'S POSITION CONSTRAINTS (HSD RObj) - why the crane carries Michael.
-- FROM CODE (start.dol USA) + DISC DATA (read at run time by the kit probe; nothing from the disc here):
--   * 35.74 (char, flag, joint, id) -> 0x802994E8 -> 0x80299594: 0x800FC918(set model, joint) = the joint by DEPTH-FIRST
--     index (0x800FF7E8 walks 0x80252E40 with 0x80101044 counting; index 0 = the root; a model whose root was wrapped
--     (+0 bit 0x20000, set at 0x800FA82C with the new root at +0xC) adds 1 - the script's index stays the file's).
--     0x800F8110 keeps +0x5AC = the set model, +0x5B0 = the index; every frame 0x800F4F94 re-finds the joint
--     (0x800FC918) and takes its WORLD place / turn / scale (0x801002C8): the rider = the joint's world (+) its local.
--   * crane_move (S3_labo_B1up / D6_fort_5F, all ten crane_move_* callers): 35.74 (player, 1, joint 1, set 1/2..),
--     33.62 (set, joint 2) + 33.63 (3.5, 14, 0). Joint 1 is a bare locator under the root (JObj flags 0, no DObj) with
--     NO track in any of the set's 15 AnimJoint clips; joint 2 is the trolley. What moves joint 1 is its RObj
--     (JObjDesc +0x3C): flags 0x90000001 = active | REFTYPE_JOBJ | CNST_POS, target = the claw's grab locator
--     (S3_labo_B1up set 1: joint 7 under the hook; D6_fort_5F sets 1 / 2: joint 5). Its rest world place equals the
--     target's at the clip start (S3: both (0, 17.7, -3.5) in the set's frame). D1_labo_B1 set 3, D6_out_dome set 4,
--     M6_out set 1, D4_out_2 set 3 (the other 35.74 sets) have no RObj: their joint moves itself.
-- PORT (xdre41: in the cache since v41; XDCUT8CNST=0 = off): RoomProps / BigSetImport write
--   rec.cnst = { { joint, target, kind } } (1-based, kind 1 = position) from M.collect. At run time M.target(act, j)
--   (0-based, the natives' numbering) answers the joint whose place to use: rec.cnst when the cache has it, else the
--   RECONSTRUCTED rest-place rule below (the v40 cache): a locator (flags 0) that no clip of the set animates and
--   whose rest world place equals exactly one other locator's (not its ancestor / child) follows that locator.
--   Riders (XdCut8 35.74), the follow camera (XdCut10 33.62) and 45.26 (XdNat5: the joint's place - crane_move
--   walks the player there with 35.37 first; in D6_fort_5F the claw waits at the far pad, not at the rest place) ask
--   it. Env XDCUT8=0 = before.

local M = { ON = os.getenv("XDCUT8") ~= "0" }
M.CNST_IMPORT = os.getenv("XDCUT8CNST") ~= "0" -- NEXT CACHE candidate (importer side); xdre41: cache 41 default ON (XDCUT8CNST=0 = off)
M.LOG = os.getenv("XDCUT8LOG") == "1"
M.EPS = 0.05          -- RECONSTRUCTED: rest places equal to 0.05 units (the disc's are exact to float noise)
M.ROBJ_ACTIVE, M.REF_JOBJ, M.CNST_POS = 0x80000000, 0x10000000, 1
M.stats = { asked = 0, cnst = 0, rest = 0 }

local floor = math.floor

-- ---- importer (NEXT CACHE) -------------------------------------------------------------------------------
-- the position constraints of a JObjDesc tree: { { joint = i, target = k, kind = 1 } } (1-based depth-first,
-- instance children skipped like HsdScene / RoomProps.countJoints) or nil
function M.collect(dat, root)
  if not (dat and root) then return nil end
  local at, list, n = {}, {}, 0
  local function walk(j)
    while j and n < 4096 do
      n = n + 1
      at[j] = n
      list[#list + 1] = j
      local c = dat:ptr(j + 8)
      if c and floor(dat:u32(j + 4) / 0x1000) % 2 == 0 then walk(c) end
      j = dat:ptr(j + 0x0C)
    end
  end
  walk(root)
  local out
  for _, j in ipairs(list) do
    local r, g = dat:ptr(j + 0x3C), 0
    while r and g < 16 do
      g = g + 1
      local fl = dat:u32(r + 4)
      local tg = dat:ptr(r + 8)
      local ty = floor(fl / 0x10000000) % 8 -- 1 = a JObj reference
      if fl >= M.ROBJ_ACTIVE and ty == 1 and fl % 0x10000000 == M.CNST_POS and tg and at[tg] then
        out = out or {}
        out[#out + 1] = { joint = at[j], target = at[tg], kind = M.CNST_POS }
      end
      r = dat:ptr(r)
    end
  end
  return out
end

-- ---- pure --------------------------------------------------------------------------------------------------
-- rec.cnst -> the 1-based target of 1-based joint i, or nil
function M.fromRec(cnst, i)
  for _, c in ipairs(type(cnst) == "table" and cnst or {}) do
    if c.joint == i and (c.kind or 1) == M.CNST_POS and type(c.target) == "number" then return c.target end
  end
  return nil
end

local function isAncestor(joints, a, b) -- a above b?
  local p, g = joints[b] and joints[b].parent, 0
  while p and p > 0 and g < 4096 do
    if p == a then return true end
    g = g + 1
    p = joints[p] and joints[p].parent
  end
  return false
end

-- the RECONSTRUCTED rest rule. joints = CmdlFormat skin joints ({ parent, flags }), rest = Skeleton.restWorld (3x4
-- row-major, place at [4] / [8] / [12]), moved = { [i] = true } joints some clip animates. -> 1-based target or nil
function M.fromRest(joints, rest, moved, i)
  local ji = joints and joints[i]
  if not (ji and rest and rest[i]) or (ji.flags or 0) ~= 0 or (moved and moved[i]) then return nil end
  local w = rest[i]
  local hit
  for k, jk in ipairs(joints) do
    if k ~= i and (jk.flags or 0) == 0 and rest[k] and not isAncestor(joints, i, k) and not isAncestor(joints, k, i) then
      local r = rest[k]
      if math.abs(r[4] - w[4]) <= M.EPS and math.abs(r[8] - w[8]) <= M.EPS and math.abs(r[12] - w[12]) <= M.EPS then
        if hit then return nil end -- two candidates: no guess
        hit = k
      end
    end
  end
  return hit
end

-- the joints any decoded clip of a model turns or moves: { [i] = true } (scale channels 7-9 left out: XD's BRANCH
-- visibility arrives as scale tracks - models/BranchVis32)
function M.movedJoints(clips)
  local s = {}
  for _, c in pairs(clips or {}) do
    for ji, tr in pairs(type(c) == "table" and c.tracks or {}) do
      for ch in pairs(type(tr) == "table" and tr or {}) do if type(ch) == "number" and ch <= 6 then s[ji] = true end end
    end
  end
  return s
end

-- ---- runtime -----------------------------------------------------------------------------------------------
-- the 0-based joint whose place the natives should use for 0-based joint j of room set actor act
function M.target(act, j)
  if not M.ON or type(j) ~= "number" then return j end
  local m = act and act.m
  if not m then return j end
  M.stats.asked = M.stats.asked + 1
  m._cnst8 = m._cnst8 or {}
  local hit = m._cnst8[j]
  if hit == nil then
    local i = j + 1
    local t = M.fromRec(m.rec and m.rec.cnst, i)
    if t then M.stats.cnst = M.stats.cnst + 1
    else
      local sk = m.mesh and m.mesh.skin and m.mesh.skin.skeleton
      if sk and sk.joints and sk.restWorld then
        local FA = require("src.colosseum.field.FieldActor")
        local clips = {}
        for ci = 1, math.min(128, m.anims and m.anims.clips and #m.anims.clips or 0) do
          local ok, c = pcall(FA.clip, m, ci)
          if ok and c then clips[ci] = c end
        end
        local mv = M.movedJoints(clips)
        t = M.fromRest(sk.joints, sk.restWorld, mv, i)
        if t then M.stats.rest = M.stats.rest + 1 end
        if M.LOG then print(("xdcut8: cnst joint %d flags %s moved %s -> %s"):format(i, tostring(sk.joints[i] and sk.joints[i].flags), tostring(mv[i]), tostring(t))) end
      end
    end
    hit = t and (t - 1) or false
    m._cnst8[j] = hit
  end
  return hit or j
end

function M.summary()
  local s = M.stats
  return ("xdcut8: cnst asked %d rec %d rest %d"):format(s.asked, s.cnst, s.rest)
end

return M
