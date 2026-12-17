-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 148: A WAIT / END / CHOICE COMMAND RUNS ITS HANDLER ON THE FRAME THE
-- PRINT REACHES IT.
--
-- Traced (the cartridge's message code run frame by frame in a scratch
-- FrontRun, SNES message 388 at NORMAL): the print state dispatches the
-- wait-for-key command 0x7E (0x0812904C), the end 0x7F (0x08129C10) and the
-- choice commands (0x081283E4 and its three twins) through the command
-- table 0x08180B5C, and the handler runs on that same frame: it runs the
-- wait countdown 0x08129578 (Text143) at once -- +0x1AE3 16 -> 15 on the
-- frame the read position reaches the command (the wait at read position 81:
-- the last letter on frame 82, 15 on frame 83, a key taken on frame 99; the
-- choice at 138: the arrow's line and 15 on frame 147, A taken on frame 163,
-- not 162). After a cursor move the cursor message prints over five frames;
-- an A on those frames is dropped (no key is read while printing) and an A
-- on the frame the print reaches the choice again is taken that frame (the
-- countdown is 0 then): frame 175 for a move on frame 170.
-- Found: the port set its wait / choice state on the arrival frame and ran
-- the handler (the countdown, the keys) from the next frame: every wait and
-- choice took its key one frame late, and an A on the frame a cursor message
-- finished was dropped.
-- Now: when Box.update leaves a box newly waiting for a key or choosing, the
-- same frame runs the box once more (Text143's wait / choice step, with the
-- frame's keys kept for it). The timed wait command (Text.lua's `wait`) is
-- not a key wait and is left alone.

local M = { NAME = "text148" }

-- the handlers whose countdown call is checked (Text143's sites: the wait / end / choice call 0x08129578)
function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local T143 = require("src.zelda.alttp.Text143")
  local F = require("src.zelda.alttp.Fairy123")
  local S = T143.SITES
  local ok = F.blTarget(rom, S.waitCall) == S.cdFn and F.blTarget(rom, S.endCall) == S.cdFn
  if check then check(ok == true, "text148: the wait / end handlers call the countdown first (calls checked)") end
  if not ok then return {} end
  return { ok = true }
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T

function M.install(G)
  if G.text148Installed then return end
  G.text148Installed = true
  local Text = require("src.zelda.alttp.Text")
  local T143 = require("src.zelda.alttp.Text143")
  local Box = Text.Box
  if Box.text148 then return end
  Box.text148 = true
  -- the frame's keys, read once (an input that answers a press once must give the second run the same keys)
  local keys0 = T143.keys
  function T143.keys(game, ...)
    local memo = M.memo
    if memo and memo.game == game then
      if not memo.k then memo.k = keys0(game, ...) end
      local c = {}
      for k, v in pairs(memo.k) do c[k] = v end
      return c
    end
    return keys0(game, ...)
  end
  local up0 = Box.update
  function Box:update(confirm, up, down, ...)
    local g = T143.cur
    if M.disabled or not (g and T(g) and T143.T(g)) or self.done then return up0(self, confirm, up, down, ...) end
    local wasW, wasC = self.waitKey, self.choosing
    local prev = M.memo
    M.memo = { game = g }
    local ok, r = pcall(up0, self, confirm, up, down, ...)
    if ok and not self.done and ((self.waitKey and not wasW) or (self.choosing and not wasC)) then
      -- the handler's own frame: the countdown and this frame's keys
      self.arrive148 = (self.arrive148 or 0) + 1
      ok, r = pcall(up0, self, confirm, up, down, ...)
    end
    M.memo = prev
    if not ok then error(r, 0) end
    return r
  end
end

return M
