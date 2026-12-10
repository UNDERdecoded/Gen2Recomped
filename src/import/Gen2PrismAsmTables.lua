-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- PRISM: the tables its inline asm blocks read (src/script/Gen2PrismAsmBlocks),
-- off the player's ROM.  Registered into Gen2PrismParity.extenders as
-- field.prismParity.asm110; a routine whose bytes are not laid out the way
-- this build's are contributes nothing.
--
--   merson   MersonGoldTokenExchange_EventFlags (dw flags to $FFFF) and the
--            `ld a, e / cp n` milestone count the block compares against
--   blocks   BB:AAAA of each block the runtime ports, by name, so the VM
--            rows follow the ROM's own addresses
local M = {}

local function hex(bank, address) return string.format("%02X:%04X", bank, address) end

local function merson(x)
  local flags = x:symbol("MersonGoldTokenExchange_EventFlags")
  local npc = x:symbol("MersonGoldTokenExchangeNPC")
  if not (flags and npc) then return nil end
  local list = {}
  for i = 0, 31 do
    local v = x.rom:word(flags.bank, flags.address + i * 2)
    if v == 0xFFFF then break end
    list[#list + 1] = v
  end
  if #list == 0 then return nil end
  -- the two blocks: the first `scriptstartasm` after the NPC's `siffalse`,
  -- and the one that follows its ScriptStopASM continuation; each opens with
  -- `ld hl, MersonGoldTokenExchange_EventFlags`
  local starts = {}
  for at = npc.address, flags.address - 3 do
    if x.rom:byte(npc.bank, at) == 0x21 and x.rom:word(npc.bank, at + 1) == flags.address then
      starts[#starts + 1] = at
    end
  end
  if #starts < 2 then return nil end
  local check, mark = starts[1], starts[2]
  -- `call CountEventFlagsFromList / ld a, e / cp n`
  if x.rom:byte(npc.bank, check + 3) ~= 0xCD or x.rom:byte(npc.bank, check + 6) ~= 0x7B
     or x.rom:byte(npc.bank, check + 7) ~= 0xFE then return nil end
  -- the texts' own asm (MersonGoldTextExchange_GetMilestoneNumber) prints
  -- the variable'th of MersonGoldTokenExchange_Text_OrdinalNumbers, $50-ended
  -- strings read with GetNthString, into wStringBuffer1
  local ordinals
  local ord = x:symbol("MersonGoldTokenExchange_Text_OrdinalNumbers")
  local after = x:symbol("MersonGoldTokenExchange_Text_FinishedDex")
  if ord and after and after.bank == ord.bank and after.address > ord.address then
    ordinals = {}
    local charmap
    pcall(function() charmap = x:readSourceTable("charmap") end)
    local cur = {}
    for at = ord.address, after.address - 1 do
      local b = x.rom:byte(ord.bank, at)
      if b == 0x50 then
        local okS, str = pcall(x.gen2GlyphBytes, x, cur, charmap)
        ordinals[#ordinals + 1] = okS and str or ""
        cur = {}
      else
        cur[#cur + 1] = b
      end
    end
  end
  return {
    flags = list, full = x.rom:byte(npc.bank, check + 8),
    check = hex(npc.bank, check), mark = hex(npc.bank, mark),
    ordinals = ordinals,
  }
end

-- SpurgeGymGetPokemon's block (the byte after its `scriptstartasm`) and the
-- gym's no-egg check: `ld hl, wPartySpecies / xor a / ldh [hScriptVar], a /
-- .loop ld a, [hl+] / cp EGG / ret z` -- found as the callasm target in
-- SpurgeGym1FLeader that opens that way
local function spurge(x)
  local get = x:symbol("SpurgeGymGetPokemon")
  if not get then return nil end
  local out = { reveal = hex(get.bank, get.address + 1) }
  local leader = x:symbol("SpurgeGym1FLeader")
  if leader then
    for at = leader.address, leader.address + 0x80 do
      local b = x.rom:byte(leader.bank, at)
      -- the callasm operand: bank, address (Prism's `callasm` takes dba)
      if b == leader.bank then
        local w = x.rom:word(leader.bank, at + 1)
        if w >= 0x4000 and w < 0x8000 and x.rom:byte(leader.bank, w) == 0x21
           and x.rom:byte(leader.bank, w + 3) == 0xAF and x.rom:byte(leader.bank, w + 4) == 0xE0
           and x.rom:byte(leader.bank, w + 9) == 0xC8 then
          out.noEgg = hex(leader.bank, w)
          out.egg = x.rom:byte(leader.bank, w + 8)
          break
        end
      end
    end
  end
  return out
end

-- OwsauriGameCorner_TMExchange_DoExchange's block (`ldh a, [hScriptVar] /
-- ld [wCurTMHM], a / ...`): the machine the menu picked
local function tmExchange(x)
  local s = x:symbol("OwsauriGameCorner_TMExchange_DoExchange")
  if not s then return nil end
  local at = s.address + 1
  if x.rom:byte(s.bank, at) ~= 0xF0 or x.rom:byte(s.bank, at + 2) ~= 0xEA then return nil end
  -- the `ld [addr], a` stores it makes (wCurTMHM, wNamedObjectIndex), which
  -- the script reads back with `copybytetovar` before `givetm $80`
  local stores = { x.rom:word(s.bank, at + 3) }
  if x.rom:byte(s.bank, at + 5) == 0xEA then stores[2] = x.rom:word(s.bank, at + 6) end
  return hex(s.bank, at), stores
end

function M.extend(x)
  local out = {}
  local okT, tm, stores = pcall(tmExchange, x)
  if okT and tm then out.tmExchange, out.tmExchangeStores = tm, stores end
  local ok, v = pcall(merson, x)
  if ok and v then out.merson = v end
  ok, v = pcall(spurge, x)
  if ok and v then out.spurge = v end
  return next(out) and out or nil
end

function M.register(parity)
  parity.extenders[#parity.extenders + 1] = function(x)
    return "asm110", M.extend(x)
  end
end

-- ---------------------------------------------------------------------------
-- ROUND 113: SMALL BLOCKS RECOGNISED BY THEIR BYTES, attached to the
-- map_scripts row as `asmOps` (RomExtractorGen2, Prism only) and run by
-- Gen2PrismAsmBlocks' g2_pr_asm_ops.  Each must end in `call ScriptStopASM`.
--   inc_fill  ld hl, a / inc [hl] / inc hl / ld bc, n / xor a / call ByteFill
--             (a counter bumped and the n bytes after it cleared)
--   inc16     ld hl, a / inc [hl] / jr nz / inc hl / inc [hl] / jr nz /
--             dec [hl] / dec hl / dec [hl]  (a 16-bit count that sticks at
--             $FFFF)
--   obj_sprite  ld a, [g] / and m / add LOW(t) / ld l, a / adc HIGH(t) /
--             sub l / ld h, a / ld a, [hl] / ld [s], a -- table t (bank 0)
--             indexed by the masked byte, stored into map object n's sprite
--             (s = GetMapObject's base + n * 16 + 1)
-- ---------------------------------------------------------------------------
function M.blockOps(x, bank, address)
  local ok, out = pcall(function()
    local stop = x:symbol("ScriptStopASM")
    if not stop then return nil end
    local function b(i) return x.rom:byte(bank, address + i) end
    local function w(i) return x.rom:word(bank, address + i) end
    local function stopAt(i) return b(i) == 0xCD and w(i + 1) == stop.address end
    local fill = x:symbol("ByteFill")
    if b(0) == 0x21 and b(3) == 0x34 and b(4) == 0x23 and b(5) == 0x01 and b(7) == 0x00 and b(8) == 0xAF
       and b(9) == 0xCD and fill and w(10) == fill.address and stopAt(12) then
      return { "inc_fill", w(1), b(6) }
    end
    local inc16 = { 0x34, 0x20, 0x07, 0x23, 0x34, 0x20, 0x03, 0x35, 0x2B, 0x35 }
    if b(0) == 0x21 then
      local same = true
      for i, v in ipairs(inc16) do if b(2 + i) ~= v then same = false break end end
      if same and stopAt(13) then return { "inc16", w(1) } end
    end
    if b(0) == 0xFA and b(3) == 0xE6 and b(5) == 0xC6 and b(7) == 0x6F and b(8) == 0xCE and b(10) == 0x95
       and b(11) == 0x67 and b(12) == 0x7E and b(13) == 0xEA and stopAt(16) then
      local mask, tbl, store = b(4), b(6) + b(9) * 256, w(14)
      local gmo = x:symbol("GetMapObject")
      if not (gmo and tbl < 0x4000 and mask < 64) then return nil end
      if x.rom:byte(0, gmo.address) ~= 0x21 or x.rom:byte(0, gmo.address + 3) ~= 0x01
         or x.rom:word(0, gmo.address + 4) ~= 16 then return nil end
      local base = x.rom:word(0, gmo.address + 1)
      local rel = store - base
      if rel < 0 or rel % 16 ~= 1 then return nil end
      return { "obj_sprite", w(1), mask, x.rom:bytes(0, tbl, mask + 1), math.floor(rel / 16) }
    end
    return nil
  end)
  return ok and out or nil
end

return M
