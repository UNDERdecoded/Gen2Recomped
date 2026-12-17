-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE BOX A PROCEDURAL SHOT FRAMES (move fx round 11: the OUT shot framed the POKeMON at about half Dolphin's size;
-- small battlers like SHUCKLE).
--
-- FROM CODE (start.dol): the character's box (+0x4C) is grown by 0x80191358 only from the box walk's vertex
-- callback 0x800EB464 (the one data reference to it is the walk's attribute table 0x803155A0; the walk callback
-- 0x800EB414 is only passed by 0x800EB268 and 0x800EB340). Both FIRST set the box's reset byte (+0x01 = 1,
-- 0x80191460: the next vertex starts the box again), then walk every shown JObj's display lists once:
--   * 0x800EB268 - when a battle handler is made (0x801DD45C, from 0x801D5A94 / 0x801DE190 / 0x801DE418): the
--     character's clip replayed (0x800ECCA8), and with the character flag 4 the first kind-0 motion row (the idle)
--     at frame 0 (0x800ECA78 / 0x800EC134);
--   * 0x800EB340 - when a character is made (0x800E51A4, from 0x800E4C98 / 0x800E4D18), the same walk.
-- So the box is NOT grown by drawing (nothing else adds to it; no per-frame reset is needed): it is the shown model
-- measured once per character / handler.
-- MEASURED (Dolphin BATTLE NOW, fx5 movies): the send-out OUT shots frame the POKeMON with the model's real size
-- (LUDICOLO f2 q0015..q0022 ~70-75 % of the view height, SHUCKLE q0004 ~40 %: inside the fov rule 0x801D44C4's range
-- - the box fills 1 / 2.4 .. 1 / 1.2 of the view x the size class - only with the real box), while move shots frame
-- it about twice as wide (GIGA DRAIN's attack f3 q0033: LUDICOLO ~34 %; round 6's Shot6.gameBox, a box about twice
-- the model, matches those). The same fov rule and zoom bits (sequence flag 0x800 -> mode 0x40, timeline 6) serve
-- both, so the game's box must differ between the send-out and later shots; which handler / measure makes the
-- difference is NOT found (0x801DD45C runs from the battle set-up 0x801D624C for every team member AND from the
-- battle script 0x80207C6C; 0x800EB268 measures the CURRENT pose unless the character flag 4 is set).
-- RECONSTRUCTED here: the OUT shots (a "*ball_out" sequence's camera, battle/Cam37Battle) frame the model's real
-- skinned box at the idle's frame 0; every other procedural shot keeps Shot6's box. Box11.OFF = true: round 6's
-- box everywhere; Box11.ALL = true: the real box for every shot.

local M = {}
M.OFF = false
M.ALL = false
M.stats = { boxes = 0, outShots = 0 }
M.active = false

-- is a camera sequence (BattleCam36 data's D.seqs entry) a Poke Ball's OUT
local outSet = setmetatable({}, { __mode = "k" })
function M.isOut(D, seq)
  if not (D and seq) then return false end
  local set = outSet[D]
  if not set then
    set = {}
    for name, id in pairs(D.names or {}) do
      if type(name) == "string" and name:match("^wzx_.*ball_out$") and D.seqs and D.seqs[id] then set[D.seqs[id]] = true end
    end
    outSet[D] = set
  end
  return set[seq] == true
end

function M.box(a)
  local mesh = a and a.m and a.m.mesh
  local skin = mesh and mesh.skin
  if not (skin and skin.basePtr and skin.skinPtr and skin.skeleton) then return nil end
  if a._fx11box and a._fx11boxM == a.m then return a._fx11box end
  local BA = require("src.colosseum.battle.BattleApp")
  local FA = require("src.colosseum.field.FieldActor")
  local idx = BA.motionClip and BA.motionClip(a.info, 0)
  local clip = idx and FA.clip(a.m, idx) or a.clip
  local sk = skin.skeleton
  local ffi = require("ffi")
  sk:pose(clip, 0)
  local pal = sk.pal
  local bf, sp = ffi.cast("float*", skin.basePtr), skin.skinPtr
  local mn1, mn2, mn3, mx1, mx2, mx3 = math.huge, math.huge, math.huge, -math.huge, -math.huge, -math.huge
  for v = 0, skin.n - 1 do
    local fo, so = v * 7, v * 8
    local x, y, z = bf[fo], bf[fo + 1], bf[fo + 2]
    local px, py, pz, wsum = 0, 0, 0, 0
    for k = 0, 3 do
      local wt = sp[so + 4 + k]
      if wt > 0 then
        local b, f = sp[so + k] * 12, wt / 255
        px = px + f * (pal[b + 1] * x + pal[b + 2] * y + pal[b + 3] * z + pal[b + 4])
        py = py + f * (pal[b + 5] * x + pal[b + 6] * y + pal[b + 7] * z + pal[b + 8])
        pz = pz + f * (pal[b + 9] * x + pal[b + 10] * y + pal[b + 11] * z + pal[b + 12])
        wsum = wsum + f
      end
    end
    if wsum > 0 then
      px, py, pz = px / wsum, py / wsum, pz / wsum
      if px < mn1 then mn1 = px end; if px > mx1 then mx1 = px end
      if py < mn2 then mn2 = py end; if py > mx2 then mx2 = py end
      if pz < mn3 then mn3 = pz end; if pz > mx3 then mx3 = pz end
    end
  end
  pcall(sk.pose, sk, a.clip, a.frame or 0)
  if mn1 > mx1 then return nil end
  a._fx11box, a._fx11boxM = { min = { mn1, mn2, mn3 }, max = { mx1, mx2, mx3 } }, a.m
  M.stats.boxes = M.stats.boxes + 1
  return a._fx11box
end

function M.install()
  local S6 = require("src.colosseum.battle.fx.Shot6")
  if S6._fx11box then return end
  S6._fx11box = true
  local oBox = S6.gameBox
  S6.gameBox = function(a, ...)
    if not M.OFF and (M.active or M.ALL) then
      local ok, b = pcall(M.box, a)
      if ok and b then return b end
      if not ok then M.lastError = tostring(b) end
    end
    return oBox(a, ...)
  end
  local C = require("src.colosseum.battle.Cam36Battle")
  if C._fx11box then return end
  C._fx11box = true
  local oStart = C.start
  C.start = function(self, a, side, seq, ...)
    local on = false
    if not M.OFF and seq then
      local ok, D = pcall(function() return require("src.colosseum.battle.BattleCam36").data(self.f) end)
      on = ok and M.isOut(D, seq) or false
    end
    if on then M.stats.outShots = M.stats.outShots + 1 end
    local prev = M.active
    M.active = on
    local ok, r = pcall(oStart, self, a, side, seq, ...)
    M.active = prev
    if not ok then error(r, 0) end
    return r
  end
end

return M
