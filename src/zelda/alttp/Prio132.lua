-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 132: A DARK ROOM'S OBJ PRIORITY STEP FOR EVERY OAM ENTRY, LIT TORCHES OR NOT.
--
-- Round 131 (Prio131) followed 0x080A452C's step for the actors only, by their
-- init palette. The step is made per OAM entry: every SNES OAM entry the frame
-- built goes through 0x080A452C, so the drops (absorbables), the debris, the
-- ancillae (arrows, bombs, the lamp's flame) and the death puffs take it too,
-- each entry by its own palette bits -- an arrow (palette 2) goes one up, a
-- drop's shadow (palette 4) stays at the floor's priority.
--
-- Lit torches. The torch routine changes the fixed colour only (the darkness
-- levels Items.lua draws); the colour math shadow +0x9D4 keeps the dark load's
-- 0xB3. Its writers, read through their `ldr rX, =0x9D4` sites, are the room
-- loads, the overlay / message setups, LayerEffect_Ganon (the table at
-- 0x0816E058's eighth entry, Ganon's own torches) and the transitions' first
-- submodule 0x0806D93C. So Prio131's test is the room's lights-out bit, not the
-- port's darkness level (which is none from the third lit torch on).
--
-- 0x0806D93C (ResetTransitionProps). It sets CGADSUB 0xB3 (rooms by its `cmp
-- r0, #n` list from 0x0806D984) or 0xB0 only while +0xB00 is set -- the lamp
-- cone flag: 0x0808AB34 (called by the header apply 0x0806D598) sets it in a
-- lights-out room with the lamp, 0x0808ABA4 orients the cone while it is set
-- -- and clears it. It is the first submodule of every transition table (the
-- submodule dispatch 0x0806D914 through the literal 0x0814CB98: entry 0 is
-- 0x08070DC4, which keeps +0xB00 around the call; the other tables' first
-- entries call it too), and the room load that follows (0x0806D334 /
-- 0x0806C620 -> 0x0806C544) writes the new room's value over it: 0xB3 in a
-- lights-out room. So after any transition a dark room is back at 0xB3 and the
-- step holds, lamp or not; the reset's value lasts only the frames between the
-- two submodules (OURS: not drawn -- the port's room scroll keeps the step).
--
-- All values from the import (Prio131's checked data); no ROM reads here. ROM
-- addresses as code constants. OURS: the follower keeps Link's priority
-- (Tagalong_Draw's palette not read); a puff's body (the dying sprite) is drawn
-- at the actor's priority (Prio131); an entry reaching priority 0 is still
-- drawn under the HUD.

local bit = require("bit")
local band, rshift = bit.band, bit.rshift

local M = { NAME = "prio132" }

M.SITES = {
  reset = 0x0806D93C, resetRooms = 0x0806D984, b00Set = 0x0808AB34, cone = 0x0808ABA4, headerApply = 0x0806D598,
  dispatch = 0x0806D914, table0 = 0x0814CB98, keepCall = 0x08070DD0, load = 0x0806D334, darkLoad = 0x0806C544,
  ganonEffect = 0x080AB674,
}

-- no import data of its own (Prio131's data drives it)
function M.extract(rom, R, check) return nil end

local P = require("src.zelda.alttp.Prio131")

-- the colour math shadow is 0xB3: a room with the lights-out bit (header byte 0 bit 0), torches or not
function M.dark(game)
  if M.disabled then return nil end
  local inside = game and game.interior
  if not (game.state == "room" and inside and inside.hdr) then return false end
  return band(inside.hdr[1] or 0, 1) == 1
end

-- the floor's GBA priority and the stepped one for a SNES OAM entry of this floor
function M.prios(game, lower)
  local lt = game.data and game.data.t and game.data.t.layers
  local t = P.T(game)
  if not (lt and t) then return nil end
  local snes = rshift(lt.spritePrios[(lower and 1 or 0) + 1] or 0x20, 4)
  return P.objPrio(lt, t, snes, 4, false), P.objPrio(lt, t, snes, 0, true), t
end

-- is anything of this floor drawn in the current pass (the floor's or the stepped priority)
function M.inPass(game, lower)
  local p = game.prioPass
  if p == nil or M.disabled or not M.dark(game) then return false end
  local pf, ps = M.prios(game, lower)
  return pf ~= nil and (pf == p or ps == p)
end

-- an OAM entry's priority: palettes without the palette bit go one up
function M.entryPrio(pf, ps, t, flags)
  local pal = band(rshift(flags or 0, 1), 7)
  if band(pal, t.palBit) == 0 then return ps end
  return pf
end

-- draw through spr:oam with only this pass's entries (returns the undo, nil when nothing to filter)
function M.filter(game, spr, lower)
  local p = game.prioPass
  if p == nil or not spr or M.disabled or not M.dark(game) then return nil end
  local pf, ps, t = M.prios(game, lower)
  if not pf then return nil end
  local own = rawget(spr, "oam")
  local base = own or spr.oam
  spr.oam = function(s, x, y, ch, fl, big)
    if M.entryPrio(pf, ps, t, fl) ~= p then
      game.prio132Skipped = (game.prio132Skipped or 0) + 1
      return
    end
    if pf ~= ps and p == ps then game.prio132Raised = (game.prio132Raised or 0) + 1 end
    return base(s, x, y, ch, fl, big)
  end
  return function() spr.oam = own end
end

function M.install(G)
  if G.prio132Installed then return end
  G.prio132Installed = true
  local L = require("src.zelda.alttp.Layers")
  P.darkTest = function(game) return M.dark(game) end
  L.pass132 = function(game, lower) return M.inPass(game, lower) end
  L.filter132 = function(game, spr, lower) return M.filter(game, spr, lower) end
end

return M
