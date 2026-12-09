-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 131: A DARK ROOM'S SPRITES IN PALETTES 0-3 ONE OBJ PRIORITY UP.
--
-- The GBA converts a SNES OAM entry in 0x080A452C: the GBA OBJ priority is
-- oamPrioMap[SNES priority] (the literal of 0x080A45BE, RomMap.layers), but
-- while the colour math shadow +0x9D4 (+0x484 of 0x03002780) holds `cmp r0, #n`
-- (0x080A4578, 0xB3: the SNES's subtract on BG1 / BG2 / OBJ / backdrop) and the
-- entry's palette has no `movs r0, #n` bit (0x080A457C, 4: palettes 0-3, the
-- ones the SNES's colour math leaves out), the index goes one up (`adds r7, #n`
-- 0x080A4586) -- the table's next entry. A dungeon room's load (0x0806C544)
-- writes that value first (`movs r0, #n` 0x0806C554) and keeps it only while
-- +0xCF5 is set (the literal of 0x0806C55E, `cmp r4, #0` 0x0806C566: the
-- lights-out rooms); otherwise the BG2 property's value replaces it. Layers.lua
-- (round 14) left the + 1 out: a dark room drew every sprite at its floor's
-- priority. Now an actor in a dark room whose palette (kSpriteInit_Flags3's
-- palette bits) is 0-3 is drawn at the next entry's priority: an upper-floor
-- one in front of the high-priority map (door frames, wall tops), a lower-floor
-- one in front of the upper map.
--
-- All values from the import; ROM addresses as code constants.
-- OURS: the palette is the type's init palette (a sprite that changes its
-- palette keeps the init one here); drops, ancillae and the follower keep the
-- floor's priority; an entry reaching priority 0 (only a SNES priority 3
-- one) is still drawn under the HUD; the lit-torch rooms' later colour math
-- (0x0806D93C) is not followed -- a dark room stays dark here (Layers.darkFactor).

local bit = require("bit")
local band, rshift = bit.band, bit.rshift

local M = { NAME = "prio131" }

M.SITES = {
  cmpB3 = 0x080A4578, palBit = 0x080A457C, inc = 0x080A4586, mapLit = 0x080A45BE,
  cmpBase = 0x080A453E, cmpLit = 0x080A4572,
  darkW = 0x0806C554, darkBase = 0x0806C546, darkLit = 0x0806C550, cfLit = 0x0806C55E, cfCmp = 0x0806C566,
}

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit = F.imm8, F.lit

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local t = {
    cgadsub = imm8(rom, S.cmpB3, 0xFF00, 0x2800),    -- cmp r0, #n
    palBit = imm8(rom, S.palBit, 0xFF00, 0x2000),    -- movs r0, #n
    add = imm8(rom, S.inc, 0xFF00, 0x3700),          -- adds r7, #n
    darkW = imm8(rom, S.darkW, 0xFF00, 0x2000),      -- movs r0, #n (the dark room's value)
    cfCmp = imm8(rom, S.cfCmp, 0xFF00, 0x2C00),      -- cmp r4, #n
  }
  local mapAt = lit(rom, S.mapLit)
  local ok = t.cgadsub and t.palBit and t.add and t.darkW and t.cfCmp
    and t.darkW == t.cgadsub and t.cfCmp == 0 and t.add == 1 and (t.palBit == 1 or t.palBit == 2 or t.palBit == 4)
    and mapAt == 0x08000000 + R.layers.oamPrioMap
    and lit(rom, S.cfLit) ~= nil
  -- the same byte: the dark room's store (base literal of 0x0806C546 + 0x0806C550's) is the one compared
  -- (base literal of 0x080A453E + 0x080A4572's)
  local b1, o1, b2, o2 = lit(rom, S.darkBase), lit(rom, S.darkLit), lit(rom, S.cmpBase), lit(rom, S.cmpLit)
  ok = ok and b1 and o1 and b2 and o2 and b1 + o1 == b2 + o2
  if not ok then check(false, "prio131: the dark room's OBJ priority step") return {} end
  t.ok = true
  check(true, "prio131: the dark room's OBJ priority step")
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T

-- the GBA OBJ priority of a SNES priority and palette, with the colour math's step
function M.objPrio(lt, t, snes, pal, dark)
  local i = band(snes, 3)
  if dark and band(pal, t.palBit) == 0 then i = i + t.add end
  return band(lt.oamPrioMap[i + 1] or 2, 3)
end

-- an actor's priority in a dark room (nil: the floor's, Layers.spritePrio)
function M.actorPrio(game, a)
  if M.disabled or not a then return nil end
  local t = T(game)
  local lt = game.data and game.data.t and game.data.t.layers
  -- r132: Prio132's test (the lights-out bit, lit torches or not) when installed
  local dk = M.darkTest and M.darkTest(game)
  if dk == nil then dk = game.darkFactor and game:darkFactor() ~= nil end
  if not (t and lt and dk) then return nil end
  local info = game.data.sprInfo
  local f3 = info and info.flags3 and a.type and info.flags3[a.type + 1]
  if not f3 then return nil end
  local pal = band(rshift(band(f3, 0x0F), 1), 7)
  if band(pal, t.palBit) ~= 0 then return nil end
  local snes = rshift(lt.spritePrios[(a.lower and 1 or 0) + 1] or 0x20, 4)
  local p = M.objPrio(lt, t, snes, pal, true)
  game.prio131Raised = (game.prio131Raised or 0) + 1
  return p
end

function M.install(G)
  if G.prio131Installed then return end
  G.prio131Installed = true
  local L = require("src.zelda.alttp.Layers")
  L.actorPrio = function(game, a) return M.actorPrio(game, a) end
end

return M
