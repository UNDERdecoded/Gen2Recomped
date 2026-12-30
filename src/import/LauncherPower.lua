-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE LAUNCHER'S SIDE OF ITS IDLE MODE (launcherpower1; the loop's side is
-- src/core/LauncherIdle.lua, asked from main.lua's love.run):
--
--   * LAUNCHER ANIMATIONS: ON / REDUCED / OFF in the launcher's Settings,
--     under BACKGROUND MUSIC (default REDUCED on phones, ON elsewhere);
--   * the `pulse` clock (logo shine, glows, caret) runs only while animating
--     and rests at the end of a shine sweep;
--   * the work that shows progress (an import, a ROM scan / probe, a data-
--     folder move, a cloud sign-in, a Discord sign-in, the hub starting) keeps
--     the loop in its "busy" rate;
--   * the launcher's settings table is handed to LauncherIdle for the mode.
--
--   require("src.import.LauncherPower").install(RomImporter)   (once)

local LI = require("src.core.LauncherIdle")

local P = {}

P.LABELS = { on = "On", reduced = "Reduced", off = "Off" }

function P.busy(self)
  if not self then return false end
  if self.workState == "working" or self.worker or self.moveWorker
     or self.scanTask or self.probeTask or self._cloudFlow then
    return true
  end
  -- (launcherpower2: a second display is no work on screen any more -- its taps
  -- are read by P.secondScreen, ten times a second, without drawing a frame)
  local LH = package.loaded["src.online.LauncherHub"]
  if LH and LH.phase and LH.phase() == "starting" then return true end
  local Auth = package.loaded["src.online.discord.Auth"]
  if Auth and Auth.busy then
    local ok, b = pcall(Auth.busy)
    if ok and b then return true end
  end
  return false
end

-- launcherpower2: the AYN Thor's lower panel. It used to hold the launcher at 15
-- frames a second for ever just so its taps were read; now an idle launcher
-- looks for them on its updates (LI.KEEPALIVE) and wakes when there is one.
function P.secondScreen(self)
  local LSS = package.loaded["src.ui.LauncherSecondScreen"]
  if not (LSS and LSS.active and LSS.poll) then return end
  local ok, on = pcall(LSS.active)
  if not (ok and on) then return end
  LI.keepalive(0.5)
  local okP, taps = pcall(LSS.poll, self)
  if okP and (tonumber(taps) or 0) > 0 then LI.poke() end
end

function P.install(RI)
  if RI._launcherPowerInstalled then return end
  RI._launcherPowerInstalled = true

  local origUpdate = RI.update
  RI.update = function(self, dt, ...)
    LI.options = self:_settings()
    if not self._lpBusyHooked then
      self._lpBusyHooked = true
      local me = self
      LI.addBusy("launcher", function() return P.busy(me) end)
    end
    local p0 = self.pulse or 0
    local r = origUpdate(self, dt, ...)
    -- the original advanced it by dt; the idle mode decides instead
    self.pulse = LI.pulse(p0, dt)
    P.secondScreen(self) -- launcherpower2
    return r
  end

  -- the Settings row, right under BACKGROUND MUSIC
  local origRows = RI._launcherSettingsRows
  if origRows then
    RI._launcherSettingsRows = function(self, ...)
      local rows = origRows(self, ...)
      local row = { kind = "option", scope = "launcher", label = "LAUNCHER ANIMATIONS",
                    row = { id = "launcherAnimations", values = LI.MODES, labels = P.LABELS } }
      local at
      for i, r in ipairs(rows) do
        if r.row and r.row.id == "launcherBgMusic" then at = i + 1 end
      end
      if at then table.insert(rows, at, row) else rows[#rows + 1] = row end
      return rows
    end
  end

  local origValue = RI._settingValue
  if origValue then
    RI._settingValue = function(self, entry, ...)
      if entry and entry.scope == "launcher" and entry.row and entry.row.id == "launcherAnimations" then
        local v = self:_settings().launcherAnimations
        if v == "on" or v == "reduced" or v == "off" then return v end
        return LI.defaultMode()
      end
      return origValue(self, entry, ...)
    end
  end
end

return P
