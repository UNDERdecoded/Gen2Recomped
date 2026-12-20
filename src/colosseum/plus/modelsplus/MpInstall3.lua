-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ MODELS+ round 3: the one entry point PlusBoot calls ("-- modelsplus3"), after MpInstall2. Installs the round's
-- rebuilt pieces whose owners are idle: the puzzle kinds (MpGym3, joining MpGym2's HmModels patch) and the BuildKit fence /
-- LegendLife birds + flags (MpBuild3). The Deep Lab (MpDeep3) and the lava span / grates (MpLava3) ride on "-- modelsplus3"
-- lines in DeepLook / LavaLook. KYOGRE's white-town kit (MpTown3) is PROVIDED only (KYOGRE places the pieces).
local M = {}
M.done = {}
function M.install()
  for _, nm in ipairs({ "MpGym3", "MpBuild3" }) do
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
