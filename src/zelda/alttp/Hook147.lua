-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 147: THE HOOKSHOT'S CHAIN SOUND.
--
-- Traced on the GBA: the ancilla executor 0x080BF12A counts +0xE33 (the aux
-- timer) down by one before an ancilla's routine when the submodule +0x9AD is
-- 0 (0x080BF13C / 0x080BF140). Ancilla1F_Hookshot, in submodule 0
-- (0x0811CBB6), with the timer at 0 sets it to `movs r0, #7` (0x0811CBC8) and
-- starts `movs r1, #n` 0x0811CBCE (Sfx "hookshot") through the ancilla pan
-- wrapper (`bl` 0x0811CBD0 -> 0x080C19F8: the hook's spot): the timer is back
-- at 0 seven frames later (the executor counts down before the routine), so
-- the sound every 7 frames for as long as the hook is out (flying, coming
-- back, pulling).
-- Found: the port never started it (Sfx.lua had the site, no caller).
-- Now: a live hook's own timer (starting at 0: its first frame sounds) runs
-- the same rule each play frame.
-- OURS: the wall hit's spark sounds (0x0811CEA2 / 0x0811CECE, by R14's bits
-- 0x30) are not started.

local M = { NAME = "hook147" }

M.SITES = { exec = 0x080BF13C, dec = 0x080BF140, sub = 0x0811CBB6, reload = 0x0811CBC8, id = 0x0811CBCE, call = 0x0811CBD0, wrap = 0x080C19F8 }

local F = require("src.zelda.alttp.Fairy123")
local imm8, blTarget = F.imm8, F.blTarget
local function off(a) return a - 0x08000000 end

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local reload = imm8(rom, S.reload, 0xFF00, 0x2000)
  local id = imm8(rom, S.id, 0xFF00, 0x2100)
  local ok = reload ~= nil and id ~= nil and blTarget(rom, S.call) == S.wrap and rom:u16(off(S.dec)) == 0x3801
    and rom:u16(off(S.exec)) == 0x2800 and rom:u16(off(S.sub)) == 0x2800
  if check then check(ok == true, "hook147: the hookshot's chain sound (the executor's aux-timer step, the reload, the id and pan wrapper checked)") end
  if not ok then return {} end
  return { ok = true, reload = reload, id = id }
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T

-- one play frame of a hook: the executor's step, then the routine's test; true when the sound starts
function M.step(t, a)
  local n = a.t147 or 0
  if a.seen147 and n > 0 then n = n - 1 end
  a.seen147 = true
  local snd = false
  if n == 0 then n = t.reload; snd = true end
  a.t147 = n
  return snd
end

function M.install(G)
  if G.hook147Installed then return end
  G.hook147Installed = true
  local up0 = G.update
  function G:update(...)
    local r = up0(self, ...)
    local t = not M.disabled and T(self)
    if t and self.state ~= "menu" and self.anc then
      for _, a in ipairs(self.anc) do
        if a.kind == "hook" and not a.gone and M.step(t, a) then
          local Sfx = require("src.zelda.alttp.Sfx")
          local P = require("src.zelda.alttp.Pan141")
          pcall(Sfx.start, self, t.id, "hookshot", P.spot(self, a.x, a.y))
          self.hook147Sounds = (self.hook147Sounds or 0) + 1
        end
      end
    end
    return r
  end
end

return M
