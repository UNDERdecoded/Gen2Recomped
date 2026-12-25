-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- NO T-POSE FROM A BIND-POSE CLIP (models round 5, user bug "Wes T-posed in cutscenes"). No disc data here.
--
-- READ: 98 of the disc's 195 character models (type 0x04: Wes ken_b1, the grunts, townsfolk ...) have a
-- clip 0 whose joint tracks are all CONSTANT AT THE BIND POSE (the T-pose) - a 10-frame clip whose
-- material layer swaps the eyes (models round 2: "clip 1 = blink clip"); 9 more models have such clips
-- elsewhere (scratch models5/lua/restclip5.lua). The scripts play clip 0 on characters through native 51
-- (0x8018B76C: object's clip = the argument, no remapping) about 150 times - S1_out's main function plays
-- it on Wes (0, 100, 0, 0, loop) as the Outskirt Stand opening starts. The port posed the joints from it:
-- Wes and every such NPC stood in a T-pose until another clip came. The real game shows them standing
-- (Dolphin, the same Stand frame: scratch tv1 cmp_truck_dolphin_vs_port.png).
-- RECONSTRUCTED (the game's reason is not read - its character motion code keeps a per-character motion
-- kind, 0x80185B90 / +0x90, that a bind-pose clip never shows through): an actor given a bind-pose clip
-- keeps its joints where its previous motion left them (that motion's clip and frame, held), else its idle
-- clip; the bind-pose clip still runs its frames (waits on it end as before) - only the joints differ.
-- Installed on FieldActor.draw (field, scenes, battles' trainers) by models/PropAnim's install.
-- ROUND 8 - THE CODE'S REASON FOUND (models/LockIdle8): the scene's native 32 (0x8012BCA4) runs the pad mover
-- (0x8012C660, speed 0) on Wes / Rui, which sets their walk -> idle blend at full idle weight: the clip 0 the
-- S1_out main loop gave Wes is replaced before a frame is drawn. This module stays only as the FALLBACK for
-- bind-pose clips a scene plays after native 32 (scene audit round 8: Wobbuffet M3_houseB_1F fn 8; the game
-- would show those as they are).

local M = {}
M.OFF = false
M.EPS = 1e-3
M.stats = { held = 0, idle = 0, clipsChecked = 0, bindClips = 0 }

-- is clip c (a CanmFormat.decodeClip result) all joint tracks constant at the skeleton's bind pose?
function M.isBindClip(c, sk)
  if type(c) ~= "table" or not sk then return false end
  if c._bindPose ~= nil then return c._bindPose end
  local A = require("src.colosseum.HsdAnim")
  local js = sk.joints or {}
  local n, ok = 0, true
  for ji, tracks in pairs(c.tracks or {}) do
    local j = js[ji]
    if not j then ok = false; break end
    local rv = { j.r[1], j.r[2], j.r[3], j.t[1], j.t[2], j.t[3], j.s[1], j.s[2], j.s[3] }
    for ch, tr in pairs(tracks) do
      n = n + 1
      -- every key's value (slope-only keys carry none) at the bind value
      if not rv[ch] or #(tr.keys or {}) == 0 then ok = false; break end
      for _, k in ipairs(tr.keys) do
        if k[4] ~= A.OP_SLP and not (k[2] and math.abs(k[2] - rv[ch]) < M.EPS) then ok = false; break end
      end
      if not ok then break end
    end
    if not ok then break end
  end
  c._bindPose = ok and n > 0
  M.stats.clipsChecked = M.stats.clipsChecked + 1
  if c._bindPose then M.stats.bindClips = M.stats.bindClips + 1 end
  return c._bindPose
end

-- the clip + frame the joints should show for actor a this draw (nil: a's own)
function M.jointsFor(a)
  local c = a.clip
  local sk = a.m and a.m.mesh and a.m.mesh.skin and a.m.mesh.skin.skeleton
  if M.OFF or not c or not sk then return nil end
  if a.prop and a.prop.vis32 then return nil end -- xd32c: a room prop whose clips are BRANCH visibility (RoomProps rec.vis32, XD cache 32): "every joint shown" equals the bind pose but is a real state (the POKe SPOT tray's 10 snacks)
  if not M.isBindClip(c, sk) then
    a._spBase, a._spFrame = c, a.frame
    return nil
  end
  if a._spBase and a._spBase ~= c then M.stats.held = M.stats.held + 1; return a._spBase, a._spFrame or 0 end
  local Actor = require("src.colosseum.field.FieldActor")
  local ok, ix = pcall(Actor.roleClip, a.m, a.crow, "idle")
  local ic = ok and ix and Actor.clip(a.m, ix)
  if ic and ic ~= c and not M.isBindClip(ic, sk) then
    M.stats.idle = M.stats.idle + 1
    a._spBase, a._spFrame = ic, 0
    return ic, 0
  end
  return nil
end

function M.install()
  local FA = package.loaded["src.colosseum.field.FieldActor"] or require("src.colosseum.field.FieldActor")
  if type(FA) ~= "table" or FA._scenePose then return end
  FA._scenePose = true
  local oDraw = FA.draw
  FA.draw = function(self, ...)
    local okJ, bc, bf = pcall(M.jointsFor, self)
    if not (okJ and bc) then return oDraw(self, ...) end
    local c, f = self.clip, self.frame
    self.clip, self.frame = bc, bf
    local ok, r = pcall(oDraw, self, ...)
    self.clip, self.frame = c, f
    if not ok then error(r, 0) end
    return r
  end
end

return M
