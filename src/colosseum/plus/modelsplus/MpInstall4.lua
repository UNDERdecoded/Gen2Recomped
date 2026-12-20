-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ MODELS+ round 4: the one entry point PlusBoot calls ("-- modelsplus4"), after MpInstall3. Installs the round's
-- rebuilt pieces whose owners are idle: the blob / bridge / ramp puzzle kinds, the Rock Climb face, the lift, the belt and
-- the fire-gym vent (MpGym4, joining MpGym2's HmModels patch). HIGHMESA SPIRE's pieces (MpSpire4) are PROVIDED only (the
-- running RAYQUAZA owner adds its lines to spire/SpireLook.lua); the white-town extras are catalog pieces (mp_town2) that
-- KYOGRE places.
local M = {}
M.done = {}
function M.install()
  for _, nm in ipairs({ "MpGym4" }) do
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
