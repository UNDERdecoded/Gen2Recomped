-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ MODELS+ round 2: the one entry point PlusBoot calls ("-- modelsplus2"). Installs the rebuilt pieces whose
-- owners are idle: the gym / HM obstacle kinds (MpGym2: hm/HmModels, hm/HmGym11, puzzle/GymMech14, puzzle/TypePuzzle) and
-- the road / prologue pieces (MpRoad2: road/RoadGate, RoadEntrances, RoadEvents, prologue/P1Backdrop). The space /
-- umbral additions ride on round 1's hooks (MpSpace / MpUmbral's NAMES). The running owners' swaps (MpLava2 for
-- LavaLook, MpOcean2 for OceanLook) are NOT installed here: each is one line for its owner (see their headers).
local M = {}
M.done = {}
function M.install()
  for _, nm in ipairs({ "MpGym2", "MpRoad2" }) do
    if not M.done[nm] then
      local ok, mod = pcall(require, "src.colosseum.plus.modelsplus." .. nm)
      if ok and mod and mod.install then
        local okI, r = pcall(mod.install)
        M.done[nm] = okI and (r ~= false)
        if not okI then M.lastError = nm .. ": " .. tostring(r) end
      else M.lastError = nm .. ": " .. tostring(mod) end
    end
  end
  return M.done
end
return M
