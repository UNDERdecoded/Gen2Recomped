-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 146: A CHOICE'S CURSOR MESSAGE PRINTS BY THE TEXT SPEED.
--
-- Traced (the cartridge's message code run frame by frame in a scratch
-- FrontRun, SNES message 388 at SLOW / NORMAL): when the cursor moves, the
-- cursor message is loaded on that frame and nothing is drawn; then the
-- print state runs it as any message -- every command its own frame, the
-- letters by the delay in force (+0x1ACD is not reset: the message's own
-- speed command, or the one before, holds) -- writing over the old lines
-- (read position 0, 2, 3, 10, 16, 18 over five frames for message 388's
-- second choice). The wait countdown goes on as it was.
-- Found: the port loaded the cursor message and printed all of it in the
-- same frame (Text.lua's speed 0; Text145 left cursor messages alone).
-- Also: the message copy (0x08127670 `cmp r4, #0x44`) puts a speed command
-- with argument 0 (`movs r1, #0x7a` 0x08127680, `movs r1, #0` 0x0812768A)
-- before the choice arrow (symbol 0x44): the arrow and the rest of the
-- message print with no delay (message 388's first print at SLOW: the
-- arrow's line in one frame), and the command takes its own frame. The
-- port's tokens (the BMG's) had no such command.
-- Now: the load frame keeps the old picture, and Text145's print step runs
-- the cursor message from the next frame with the delay in force; a speed-0
-- command goes before every arrow (a box's message and its cursor messages).
-- OURS: the two-tile symbols' speed 0 / restore pair (the copy's second
-- branch, symbols whose table word has a high byte) is not added.

local M = { NAME = "text146" }

M.SITES = { cmp = 0x08127670, speedOp = 0x08127680, speedArg = 0x0812768A }
local F = require("src.zelda.alttp.Fairy123")
local imm8 = F.imm8

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local arrow = imm8(rom, S.cmp, 0xFF00, 0x2C00)          -- cmp r4, #n
  local op = imm8(rom, S.speedOp, 0xFF00, 0x2100)         -- movs r1, #n
  local arg = imm8(rom, S.speedArg, 0xFF00, 0x2100)
  local CMD = require("src.zelda.alttp.Text").CMD
  local ok = arrow ~= nil and op == CMD.speed and arg ~= nil
  if check then check(ok == true, "text146: the message copy's speed command before the choice arrow (compare / immediates checked)") end
  if not ok then return {} end
  return { ok = true, arrow = arrow, arg = arg }
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T

-- the tokens with the copy's speed command before each choice arrow (the parser's symbol 0x44 = Text.BUTTON's tile)
function M.withSpeed(toks, t)
  if not (t and toks) or toks.speed146 then return toks end
  local Text = require("src.zelda.alttp.Text")
  local tile = Text.BUTTON[t.arrow]
  local out = { speed146 = true }
  for _, tk in ipairs(toks) do
    if tk.k == "ch" and tile ~= nil and tk.c == tile then
      out[#out + 1] = { k = "cmd", code = Text.CMD.speed, arg = t.arg, ins146 = true }
    end
    out[#out + 1] = tk
  end
  return out
end

local function copyGlyphs(gl)
  local o = {}
  for i, g in ipairs(gl) do o[i] = { line = g.line, x = g.x, c = g.c } end
  return o
end

function M.install(G)
  if G.text146Installed then return end
  G.text146Installed = true
  local Text = require("src.zelda.alttp.Text")
  local Box = Text.Box
  if Box.text146 then return end
  Box.text146 = true
  local open0 = Text.open
  function Text.open(data, n, opts, ...)
    local box = open0(data, n, opts, ...)
    local t = not M.disabled and data and data.t and data.t[M.NAME]
    if box and t and t.ok then box.toks = M.withSpeed(box.toks, t) end
    return box
  end
  local up0 = Box.update
  function Box:update(confirm, up, down, ...)
    local s = self.s145
    if not (self.choosing and s and not M.disabled) then return up0(self, confirm, up, down, ...) end
    local toks0 = self.toks
    local snap = { glyphs = copyGlyphs(self.glyphs), line = self.line, x = self.x }
    local r = up0(self, confirm, up, down, ...)
    if self.toks ~= toks0 and not self.done then
      -- the cursor message: loaded this frame, printed from the next by the delay in force
      self.glyphs, self.line, self.x = snap.glyphs, snap.line, snap.x
      self.i, self.choosing, self.waitKey, self.closing, self.pendingNl = 1, nil, false, false, false
      self.scroll145 = nil
      local t = T({ data = self.data })
      if t then self.toks = M.withSpeed(self.toks, t) end
      s.toks, s.open = self.toks, 0
      self.version = self.version + 1
      self.text146Loads = (self.text146Loads or 0) + 1
    end
    return r
  end
end

return M
