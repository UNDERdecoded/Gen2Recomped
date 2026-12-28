-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE ROOMS' BIG-SET ANIMATIONS AT IMPORT (models round 2, cacheVersion 43). No love.* here.
--
-- A room DAT's big model sets (more than RoomProps.MAX_JOINTS joints: the room itself)
-- carry AnimJoints too: fans, windmill blades, conveyor rollers, blinking lamps (scale
-- tracks), the magma / cloud caves' drifting parts, the PC's lights. Over the disc
-- (scratch models2/lua/bigset2.lua): 96 big sets with AnimJoints in 81 rooms, 91 of them
-- with joints whose keys really change; few DObjs hang under those joints (1-117 per set).
--
-- What is cut out: for every big set with AnimJoints (round 4: multi-clip ones too - the PC's 7
-- clips, the tower's 4: the room loader plays clip 1 of EVERY set, see below), the joints whose
-- tracks take two or more values in any clip, with their subtrees. They become one SKINNED model of the whole set's
-- skeleton drawing only those joints' DObjs (HsdScene opts.jointDraw) + its clip (.canm) +
-- its material clips (.cman), written as rec.ambient = { { set, file, anim, clips, mat,
-- hide = { room material numbers } } }. The static room keeps every DObj, the moving ones in
-- materials of their own (HsdScene opts.jointTag: the "|g<set>" mesh key), so every path that
-- draws the room alone (viewer, battle stages, events) still draws them at rest; the field
-- hides those materials while it plays the ambient model (models/Ambient).
-- FROM CODE (round 4, start.dol "floorReadMapPostFunc" 0x80114AE0 -> 0x801134E4 -> 0x80113D58,
-- FORMATS "The room loader's own call"): every model set of a room becomes a model object; one with
-- AnimJoints plays its FIRST clip (0x800ECCA8 clip 0, 0x800EC9DC rate 0.5 a tick, looping: the
-- object's set-up 0x800E51A4 sets loop mode 1), its material clip 1 likewise (0x800EC35C / 0x800EC308
-- 0.5); in 15 floors (models/RoomAnim.SLOW_MAT_FLOORS) the material layer runs on its own at 0.35.
-- M.ONE_CLIP_ONLY = true restores round 2's rule (one-clip sets only).

local M = {}
M.stats = { sets = 0, joints = 0, dobjs = 0 }
M.ONE_CLIP_ONLY = false
-- xdnat13 (NEXT CACHE candidate, XD only, default OFF until the next XD re-import turns it on): a big set's SHAPE-ANIM
-- PObjs decoded like RoomProps' (HsdScene._p4props -> SHAPE_REST_L1: shape 0, owned by the PObj's joint). Without it the
-- big-set decode read them rigid (+0x14 = the ShapeSet taken as a joint, the display list's POS index straight into the
-- array): M6_out set 12's three black vertex-alpha XLU sheets (render mode 0x60004002, ShapeSet flags 5, 3 shapes) came
-- out at y 0 over the pier's lower deck, bound to the root (a dark wedge; Dolphin shows nothing). Dolphin m6pier_end RAM:
-- their JObjs (set 12 j3 / j4 / j43, trans (0.1, -35, 0) under (-240, -9, +-110 / -90)) have world y -44 = under the
-- water, blend 0 (-0.0155). On: the sheets decode at y -44, x -260..-145 bound to j3 / j4 / j43. Only M6_out set 12 (and
-- ending_Scene04 / 05_1 / 05_2's M6_out copies) has a shape-anim part in a big set (whole-disc scan). Colosseum: never
-- (env.branchVis is XdImport's only).
-- xdre40: ON in XD cache v40 (XD-REIMPORT-40); XDNAT13SH=0 = the old rigid read
M.SHAPE13 = not (os.getenv and os.getenv("XDNAT13SH") == "0") -- xdre40: was os.getenv("XDNAT13SH") == "1" (default off)

local floor = math.floor

local function moving(dat, aj)
  local A = require("src.colosseum.HsdAnim")
  local ok, c = pcall(A.rawAnimJoint, dat, aj)
  local out = {}
  if not ok then return out, 0 end
  for _, t in ipairs(c.tracks) do
    local okK, keys = pcall(A.decodeKeys, t.bytes, 0, #t.bytes, t.vfmt, t.sfmt)
    if okK and #keys > 1 then
      local v0 = keys[1][2]
      for _, k in ipairs(keys) do if math.abs(k[2] - v0) > 1e-4 then out[t.joint] = true; break end end
    end
  end
  return out, c.frames
end

-- the sets to cut: { { set (RoomProps.sets row), under = { [JObj] = true }, dobjs } }
function M.plan(dat, skipRoots)
  local RP = require("src.colosseum.RoomProps")
  local out = {}
  for _, s in ipairs(RP.sets(dat)) do
    if s.root and #s.anims >= 1 and (not M.ONE_CLIP_ONLY or #s.anims == 1)
      and s.joints > RP.MAX_JOINTS and not (skipRoots and skipRoots[s.root]) then
      -- r4: every clip's moving joints (the loader plays clip 1; a script may pick another)
      local mv = moving(dat, s.anims[1])
      for k = 2, #s.anims do for j in pairs((moving(dat, s.anims[k]))) do mv[j] = true end end
      -- the set's joints in the AnimJoint walk order (depth first, child before next)
      local order, guard = {}, 0
      local function dfs(j)
        while j and guard < 8192 do
          guard = guard + 1
          order[#order + 1] = j
          local c = dat:ptr(j + 8)
          if c and floor(dat:u32(j + 4) / 0x1000) % 2 == 0 then dfs(c) end
          j = dat:ptr(j + 0x0C)
        end
      end
      dfs(s.root)
      local under, g2 = {}, 0
      local function mark(j)
        under[j] = true
        local c = floor(dat:u32(j + 4) / 0x1000) % 2 == 0 and dat:ptr(j + 8) or nil
        while c and g2 < 8192 do g2 = g2 + 1; mark(c); c = dat:ptr(c + 0x0C) end
      end
      local nm = 0
      for ji in pairs(mv) do if order[ji] then mark(order[ji]); nm = nm + 1 end end
      local nd = 0
      for j in pairs(under) do
        local fl = dat:u32(j + 4)
        if floor(fl / 0x4000) % 2 == 0 and floor(fl / 0x20) % 2 == 0 and floor(fl / 0x10) % 2 == 0 and dat:ptr(j + 0x10) then nd = nd + 1 end
      end
      if nd > 0 then out[#out + 1] = { set = s, under = under, dobjs = nd, moving = nm } end
    end
  end
  return out
end

-- env as RoomProps.build's (+ env.texture). Returns the ambient records and jointTag(j)
-- (HsdScene opts.jointTag for the static room: the set index of a cut joint).
function M.build(dat, env, skipRoots)
  local Scene = require("src.colosseum.HsdScene")
  local Cmdl = require("src.colosseum.CmdlFormat")
  local Canm = require("src.colosseum.CanmFormat")
  local RP = require("src.colosseum.RoomProps")
  local MI = require("src.colosseum.models.MatAnimImport")
  local Fmt = require("src.colosseum.models.MatAnimFormat")
  local recs, tagOf = {}, {}
  for _, pl in ipairs(M.plan(dat, skipRoots)) do
    local set = pl.set
    local under = pl.under
    if M.SHAPE13 and env.branchVis then Scene._p4props = true end -- xdnat13: XD only (env.branchVis = XdImport); see M.SHAPE13
    local ok, res = pcall(Scene.fromJObj, dat, set.root, { texDecode = false, skin = true, jointDraw = function(j) return under[j] == true end })
    Scene._p4props = nil -- xdnat13
    if ok and res and #res.meshes > 0 then
      local bytes, info = Cmdl.build(res, function(tex) return env.texture(tex.image) end)
      if info and info.joints and info.joints > 0 then
        local clips = RP.clips(dat, set, info.joints, res.skel) -- xd31c: res.skel (Instance12 copy joints' tracks)
        local id = env.digest(bytes):sub(1, 20)
        local file = env.modelDir .. id .. ".cmdl"
        env.write(file, env.compress(bytes))
        local rec = { set = set.index, file = file, joints = info.joints, skin = info.palette, verts = info.verts,
          bmin = info.bmin, bmax = info.bmax, tex = info.textures, mats = info.materials, ambient = true, moving = pl.moving }
        if env.branchVis and require("src.xd.XdCnst8").CNST_IMPORT then local okC, cn = pcall(require("src.xd.XdCnst8").collect, dat, set.root); if okC and cn then rec.cnst = cn end end -- xdcut8: NEXT CACHE (XDCUT8CNST=1, XD only): the set's RObj position constraints (the crane's rider locator)
        if #clips > 0 then
          rec.anim = env.animDir .. id .. ".canm"
          env.write(rec.anim, env.compressAnim(Canm.build(clips, info.joints)))
          rec.clips = {}
          for i, c in ipairs(clips) do rec.clips[i] = floor(c.frames + 0.5) end
        end
        local okM, doc = pcall(MI.collect, dat, res, function(tex) return env.texture(tex) end, set.index - 1)
        if okM and doc then
          rec.mat = env.animDir .. id .. ".cman"
          env.write(rec.mat, Fmt.compress(Fmt.build(doc)))
        end
        -- models r4: the parts' TObj TEV / KONST colours (.ctev, models/TevImport)
        local TI = require("src.colosseum.models.TevImport")
        local okT, entries = pcall(TI.collect, dat, res)
        if okT and entries and #entries > 0 then
          rec.tev = env.animDir .. id .. ".ctev"
          env.write(rec.tev, TI.build(entries))
        end
        recs[#recs + 1] = rec
        for j in pairs(under) do tagOf[j] = set.index end
        M.stats.sets = M.stats.sets + 1
        M.stats.dobjs = M.stats.dobjs + pl.dobjs
      end
    end
  end
  return recs, function(j) return tagOf[j] end
end

-- after the room's .cmdl is built: each ambient record's room materials (the "|g<set>" ones)
function M.hideLists(res, recs)
  local bySet = {}
  for _, r in ipairs(recs or {}) do bySet[r.set] = r; r.hide = {} end
  local n = 0
  for _, m in ipairs(res.meshes or {}) do
    if m.verts and #m.verts >= 12 then
      n = n + 1
      local r = m.tag and bySet[m.tag]
      if r then r.hide[#r.hide + 1] = n end
    end
  end
end

return M
