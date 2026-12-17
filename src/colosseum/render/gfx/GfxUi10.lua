-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- CRISP UI (graphics round 10, remaster): the game's menu / window atlases and
-- bitmap fonts drawn from crisp copies made by the texture agent's UI edge
-- scaler (tex/TexUi5 through its documented switch installGameUi(scale); no
-- network, nothing written, every output colour a mix of the source's own).
--
-- CRISP UI = AUTO: on when the screen is tall enough for the 640 x 480 menus to be
-- scaled up at least ~1.05x (scale 2 up to 1440 px, 4 above - TexUi5.scaleFor) and
-- the device is not a phone (LOW / phones keep the plain atlases: no extra GPU
-- work, no extra memory). ON: also on phones. OFF: the round-9 atlases.
-- The switch is guarded: without the texture agent's module nothing happens.

local M = {}
M.stats = { scale = 1, installed = false, why = nil }

function M.want(mode, phone, screenH)
  if mode == "off" then return 1 end
  if mode == "auto" and phone then return 1 end
  local okU, U = pcall(require, "src.colosseum.tex.TexUi5")
  if not okU or type(U) ~= "table" or not U.scaleFor then return 1 end
  local s = U.scaleFor(screenH or 720, 480)
  if mode == "on" and s < 2 then s = 2 end
  return s
end

function M.apply_settings(eff, phone)
  local mode = eff and eff.crispUi or "auto"
  local h = 720
  pcall(function() h = love.graphics.getHeight() end)
  local s = M.want(mode, phone, h)
  local okU, U = pcall(require, "src.colosseum.tex.TexUi5")
  if not okU or type(U) ~= "table" or not U.installGameUi then M.stats.why = "no TexUi5"; return false end
  if s >= 2 then
    local ok, r = pcall(U.installGameUi, s)
    M.stats.installed = ok and r and true or false
    M.stats.scale = s
    if not (ok and r) then M.stats.why = tostring(r) end
  elseif M.stats.installed then
    pcall(U.uninstallGameUi)
    M.stats.installed, M.stats.scale = false, 1
  end
  return M.stats.installed
end

return M
