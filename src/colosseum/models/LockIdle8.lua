-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- WHY THE GAME NEVER SHOWS WES IN THE BIND POSE (models round 8, user bug "Wes T-posed in cutscenes", e.g. the
-- Outskirt Stand thugs leaving the Stand and driving off). No disc data here.
--
-- FROM CODE (start.dol, read with the scratch disassembler; FORMATS "Native 32 ..."):
--   * S1_out's main loop (function 11) puts Wes (scope 0, id 100) on clip 0 (native 51 = 0x8018B76C: the model's
--     joint clip k, no remapping) when flag 986 is clear and Wes is in the box (-45, -45)..(0, 40), then calls the
--     Stand scene (function 8). Wes's clip 0 IS the bind pose (a 10-frame clip whose joint tracks are constant at
--     the joints' own values, an eye-material clip) - the game attaches it (0x800ECCA8 only skips a clip equal to
--     the current one).
--   * The scene's first character native is 32 (script native table 0x802E1D00 + 12 x 32 -> 0x8012BCA4). For each
--     of the two PAD slots (0x80426BD0 + 0x20 x slot, +4 bit 0 = in use: slot 0 Wes, slot 1 Rui) it runs the pad
--     mover 0x8012C660(model, slot, speed 0.0), sets the character flags 0x80000008 (flag 8 = the motion kind
--     follows the speed, 0x80185B90 every frame), clears 0x100 / 0x400 and calls 0x8018CA20(.., 0).
--   * The pad mover reads the character-table clips of kinds 1..4 (0x8018F4C8: idle, walk, run, back) and, for a
--     speed in [0, 0.4), sets the BLEND PAIR walk -> idle (0x800EC5FC) with the weight 1 - 2.5 x speed (0x800EC5B8)
--     unless that pair already plays (0x800EC578). At speed 0 that is the IDLE clip at full weight: whatever clip
--     the scripts put on Wes / Rui before native 32 (the main loop's clip 0) is replaced in the same frame.
--   * Native 33 (0x8012BBA8, the scene's end) sets 0x700 and clears 0x80000008 (the pad drives the clip again).
-- So the PORT: native 32 (FieldCutscene's LOCK) also stands Wes and the shown partner on their idle clip, unless a
-- scripted move / path owns them (a walk keeps its clip; at the end of the move the port stands them). Clips the
-- scene plays AFTER native 32 are kept, as in the game. models/ScenePose stays as a fallback for the remaining
-- bind-pose clips played inside scenes (logged by the scene audit; the game would show those).

local M = {}
M.OFF = false
M.stats = { locks = 0, stood = 0, scriptClips = 0, bindClips = 0 }

local function isBind(a)
  local sk = a and a.m and a.m.mesh and a.m.mesh.skin and a.m.mesh.skin.skeleton
  local ok, SP = pcall(require, "src.colosseum.models.ScenePose")
  return ok and a.clip and SP.isBindClip(a.clip, sk) or false
end

-- native 32 on a cutscene c: the pad slots' characters to the idle clip (0x8012C660 at speed 0)
function M.onLock(c)
  if M.OFF or not c then return end
  M.stats.locks = M.stats.locks + 1
  local f = c.f
  if not f then return end
  local slots = { f.player }
  if f.partner and c.partnerShown and c:partnerShown() then slots[2] = f.partner end
  for _, a in ipairs(slots) do
    if a and a.m and not (a.move or a.path) and a.role ~= "idle" then
      if a.role == "script" then M.stats.scriptClips = M.stats.scriptClips + 1 end
      if isBind(a) then M.stats.bindClips = M.stats.bindClips + 1 end
      a.oneShot, a.oneShotDone = nil, nil
      a.role = nil
      a:setRole("idle")
      M.stats.stood = M.stats.stood + 1
    end
  end
end

function M.install()
  local C = package.loaded["src.colosseum.field.FieldCutscene"] or require("src.colosseum.field.FieldCutscene")
  if type(C) ~= "table" or C._lockIdle8 then return end
  C._lockIdle8 = true
  local oNat = C.natives
  C.natives = function(self, t, ...)
    local r = oNat(self, t, ...)
    local n = C.N and C.N.LOCK or 32
    local h = t[n]
    if type(h) == "function" then
      local selfRef = self
      t[n] = function(vm, th, a, recv)
        local v = h(vm, th, a, recv)
        local ok, e = pcall(M.onLock, selfRef)
        if not ok then M.stats.lastError = e end
        return v
      end
    end
    return r
  end
end

function M.hudLine()
  local s = M.stats
  return ("lock-idle8 locks %d stood %d (scripted %d, bind %d)%s"):format(s.locks, s.stood, s.scriptClips, s.bindClips, M.OFF and " OFF" or "")
end

return M
