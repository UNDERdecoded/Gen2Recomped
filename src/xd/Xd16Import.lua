-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD ROUND 16'S IMPORT PIECE (cacheVersion 17). No love.* here, no game data in this file.
--
-- THE OPENING'S RIG. The opening floor's character 133 is `null_set`: a DAT with a joint tree and joint
-- animations but no mesh (round 15: the model import keeps nothing without a mesh). Every scene plays its
-- clip k = scene - 1 (play_sceneNN: 35.17 (k, 0, 0) on 133) and the scene's other characters ride its
-- joints (play_init: 35.51 (133, joint, 0) on each rider). Here the rig is BAKED at import: for every clip,
-- every joint's world position and yaw every STEP frames (Skeleton.pose on the clip, HsdAnim keys as the
-- models' clips). Stored in data/generated/xd_r16.lua: rigs[name] = { joints, clips = { [k] = { frames,
-- step, p = { [joint] = { x, y, z, yaw, x, y, z, yaw, ... } } } } } (joint numbers 0-based, the DAT's
-- depth-first JObj order = HsdScene's joint order).

local M = {}
M.PATH = "data/generated/xd_r16.lua"
M.STEP = 2
M.RIGS = { opening_event = { null_set = true } }
M.stats = { rigs = 0, clips = 0 }

local function q(v) return math.floor(v * 10 + 0.5) / 10 end
local function q3(v) return math.floor(v * 1000 + 0.5) / 1000 end -- xd39o3

-- (pure) the world yaw (degrees, FieldActor's facing: 0 = +z) of a 3x4 row-major world matrix
function M.yawOf(w)
  -- the joint's local +z axis in the world: column 3 = (w[3], w[7], w[11])
  return math.deg(math.atan2(w[3], w[11]))
end

-- dat: a HalDat with scene_data -> rig table or nil, why
function M.bake(dat, anims)
  local Scene = require("src.colosseum.HsdScene")
  local ok, res = pcall(Scene.decode, dat, { texDecode = false, skin = true })
  if not ok then return nil, tostring(res) end
  local skel = res.skel
  if not (skel and #skel.joints > 0) then return nil, "no joints" end
  local clips = anims(dat, skel, #skel.joints)
  if #clips == 0 then return nil, "no clips" end
  local Canm = require("src.colosseum.CanmFormat")
  local parsed = Canm.parse(Canm.build(clips, #skel.joints))
  local S = require("src.colosseum.Skeleton")
  local pal = {}
  for i = 1, #skel.joints do pal[i] = i - 1 end
  local okS, sk = pcall(S.new, skel.joints, pal)
  if not okS then return nil, "skeleton: " .. tostring(sk) end
  sk.ik = nil
  local out = { joints = #skel.joints, clips = {} }
  for ci = 1, #clips do
    local clip = Canm.decodeClip(parsed, ci)
    local frames = math.floor((clip and (clip.frames or clip.endFrame)) or clips[ci].frames or clips[ci].endFrame or 0)
    local c = { frames = frames, step = M.STEP, p = {}, r = {} } -- xd39o3 (cache 29): + r = each joint's world rotation
    for j = 1, sk.n do c.p[j - 1] = {}; c.r[j - 1] = {} end
    for fr = 0, frames, M.STEP do
      sk:pose(clip, fr)
      for j = 1, sk.n do
        local w, t = sk.world[j], c.p[j - 1]
        t[#t + 1] = q(w[4]); t[#t + 1] = q(w[8]); t[#t + 1] = q(w[12]); t[#t + 1] = q(M.yawOf(w))
        local rr = c.r[j - 1] -- xd39o3: the rotation's 3 x 3, its columns normalised (no scale), 3 decimals
        for _, col in ipairs({ { 1, 5, 9 }, { 2, 6, 10 }, { 3, 7, 11 } }) do
          local x, y, z = w[col[1]], w[col[2]], w[col[3]]
          local l = math.sqrt(x * x + y * y + z * z); if l < 1e-9 then l = 1 end
          rr[#rr + 1] = q3(x / l); rr[#rr + 1] = q3(y / l); rr[#rr + 1] = q3(z / l)
        end
      end
    end
    out.clips[ci - 1] = c
    M.stats.clips = M.stats.clips + 1
  end
  return out
end

-- xd39o3 (pure) a baked joint's world rotation at a clip time: a row-major 3 x 3 (linear between samples, the
-- columns normalised again) or nil (a cache before 29 has no rotations)
function M.rotAt(rig, clipIx, joint, frame)
  local c = rig and rig.clips and rig.clips[clipIx]
  local t = c and c.r and c.r[joint]
  if not (t and #t >= 9) then return nil end
  local n = #t / 9
  local f = math.max(0, math.min(frame or 0, c.frames)) / c.step
  local i = math.min(n - 1, math.floor(f))
  local k = math.min(1, f - i)
  local a, b = i * 9, math.min(n - 1, i + 1) * 9
  local col = {}
  for m = 0, 2 do
    local x = t[a + m * 3 + 1] + (t[b + m * 3 + 1] - t[a + m * 3 + 1]) * k
    local y = t[a + m * 3 + 2] + (t[b + m * 3 + 2] - t[a + m * 3 + 2]) * k
    local z = t[a + m * 3 + 3] + (t[b + m * 3 + 3] - t[a + m * 3 + 3]) * k
    local l = math.sqrt(x * x + y * y + z * z); if l < 1e-9 then l = 1 end
    col[m + 1] = { x / l, y / l, z / l }
  end
  return { col[1][1], col[2][1], col[3][1], col[1][2], col[2][2], col[3][2], col[1][3], col[2][3], col[3][3] }
end

-- (pure) a baked joint at a clip time: x, y, z, yaw (linear between samples) or nil
function M.at(rig, clipIx, joint, frame)
  local c = rig and rig.clips and rig.clips[clipIx]
  local t = c and c.p[joint]
  if not (t and #t >= 4) then return nil end
  local n = #t / 4
  local f = math.max(0, math.min(frame or 0, c.frames)) / c.step
  local i = math.min(n - 1, math.floor(f))
  local k = math.min(1, f - i)
  local a, b = i * 4, math.min(n - 1, i + 1) * 4
  local function l(o) return t[a + o] + (t[b + o] - t[a + o]) * k end
  local ya, yb = t[a + 4], t[b + 4]
  local d = (yb - ya + 180) % 360 - 180
  return l(1), l(2), l(3), ya + d * k
end

function M.collect(imp, fs, archive)
  local want = M.RIGS[archive]
  if not want then return end
  local HalDat = require("src.colosseum.HalDat")
  imp.xd16 = imp.xd16 or { rigs = {} }
  for _, e in ipairs(fs.entries) do
    if e.fileType == 0x04 and want[e.name] then
      local okR, s = pcall(fs.read, fs, e)
      local dat = okR and HalDat.parse(s)
      local rig, why = nil, "unreadable"
      if dat then
        local okB, r, w = pcall(M.bake, dat, function(d, sk, n) return imp:_anims(d, sk, n) end)
        rig, why = okB and r or nil, okB and w or r
      end
      if rig then imp.xd16.rigs[e.name] = rig; M.stats.rigs = M.stats.rigs + 1
      else imp.log[#imp.log + 1] = "round 16: rig " .. tostring(e.name) .. ": " .. tostring(why) end
    end
  end
end

function M.finish(imp)
  local d = imp.xd16 or { rigs = {} }
  local Base = require("src.colosseum.ColosseumImport")
  imp:_write(M.PATH, "return " .. Base.serialize(d) .. "\n")
  imp.stats.xd16Rigs = M.stats.rigs
  imp.xd16 = nil
end

return M
