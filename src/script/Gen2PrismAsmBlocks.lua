-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- PRISM'S INLINE ASM BLOCKS WITH MORE THAN ONE WAY OUT, and the routines
-- around them.
--
-- Script_scriptstartasm runs the bytes after the opcode as machine code and
-- takes HL, when it returns, as the next script position: `call
-- ScriptStopASM` carries on right after the call, `ld hl, <script> / ret cc`
-- leaves for another script, `ld hl, 0 / ret` ends.  The importer lists the
-- `ld hl / ret` ways out in code order (RomExtractorGen2:gen2AsmExits, row
-- `exits`); the VM hands them to `g2_asm_exits` ahead of the block's row, and
-- a block's port below answers the label of the exit the ROM would have
-- taken -- or nothing, to fall through to its ScriptStopASM continuation.
--
--   MERSON'S GOLD TOKEN EXCHANGE (MersonGoldTokenExchangeNPC)
--     block 1: e = how many of MersonGoldTokenExchange_EventFlags are set
--              (CountEventFlagsFromList); e == n -> exit `ret z`; e > n ->
--              `ret nc`; else the variable is e, and fewer than (e + 1) * 30
--              caught (CountSetBits over wPokedexCaught) -> `ret c`;
--              otherwise on to the milestone gift
--     block 2: sets the first of those flags still clear, then ends
--   THE SPURGE GYM (Prism's party swap)
--     SpurgeGym1FLeader's egg check (no EGG in wPartySpecies -> 1)
--     SpurgeHidePokemon  the party sorted weakest first and hidden (count 0)
--     SpurgeGymGetPokemon's block: the next hidden mon joins; its species is
--                        the variable, its nickname wStringBuffer1
--     UnhideParty        every hidden mon back
--
-- Tables come from the player's ROM (field.prismParity.asm110,
-- src/import/Gen2PrismAsmTables); nothing here holds cartridge data.
local Commands = require("src.script.Commands")

local M = {}

function M.install(H)
  local setVar = H.setVar

  local function asm110(ctx)
    local data = ctx.game and ctx.game.data
    local f = data and data.field
    local p = f and f.prismParity
    return p and p.asm110 or nil
  end

  function Commands.g2_asm_exits(ctx, exits)
    ctx.g2AsmExits = type(exits) == "table" and exits or nil
  end

  -- the label of the n-th exit (in code order) that returns with `cond`
  local function exitBy(ctx, cond, nth)
    local n = 0
    for _, e in ipairs(ctx.g2AsmExits or {}) do
      if e[2] == cond then
        n = n + 1
        if n == (nth or 1) then return e[1] or nil end
      end
    end
    return nil
  end
  M.exitBy = exitBy

  local function flagSet(ctx, n)
    local Flags = require("src.script.Flags")
    return Flags.get(ctx.save, require("src.script.Gen2Flags").eventFlag(n)) and true or false
  end
  local function setFlag(ctx, n)
    local Flags = require("src.script.Flags")
    Flags.set(ctx.save, require("src.script.Gen2Flags").eventFlag(n), true)
  end

  local function caught(ctx)
    local owned = ctx.save and ctx.save.pokedex and ctx.save.pokedex.owned or {}
    local n = 0
    for _, v in pairs(owned) do if v then n = n + 1 end end
    return n % 256
  end

  -- MERSON, block 1 (CountEventFlagsFromList / CountSetBits)
  function Commands.g2_pr_merson_check(ctx)
    local t = asm110(ctx)
    local m = t and t.merson
    if not m then return end
    local e = 0
    for _, flag in ipairs(m.flags) do if flagSet(ctx, flag) then e = e + 1 end end
    if e == m.full then return exitBy(ctx, "z") end
    if e > m.full then return exitBy(ctx, "nc") end
    setVar(ctx, e)
    -- `inc a / ld b, a / swap a / sub b / add a, a`: (e + 1) * 30, a byte
    local need = ((e + 1) * 16 - (e + 1)) % 256 * 2 % 256
    -- what the two texts' own asm prints: the same number into hTemp, and
    -- the e'th ordinal into wStringBuffer1 (GetMilestoneNumber)
    ctx.g2RamValues = ctx.g2RamValues or {}
    ctx.g2RamValues.hTemp = need
    local ord = m.ordinals and m.ordinals[e + 1]
    local G = require("src.script.Gen2Commands")
    if ord and G.setStringBuffer then G.setStringBuffer(ctx.game, 1, ord) end
    if caught(ctx) < need then return exitBy(ctx, "c") end
  end

  -- MERSON, block 2: the first clear flag of the list is set; `ld hl, 0`
  function Commands.g2_pr_merson_mark(ctx)
    local t = asm110(ctx)
    local m = t and t.merson
    if m then
      for _, flag in ipairs(m.flags) do
        if not flagSet(ctx, flag) then setFlag(ctx, flag) break end
      end
    end
    return exitBy(ctx, "") or "end"
  end

  -- THE SPURGE GYM ------------------------------------------------------------
  function Commands.g2_pr_spurge_no_egg(ctx)
    for _, mon in ipairs(ctx.save and ctx.save.party or {}) do
      if mon.isEgg or mon.egg then return setVar(ctx, 0) end
    end
    setVar(ctx, 1)
  end

  -- SortPartyFromWeakestToStrongest: by level, then (under level 100) by how
  -- much of the way to the next level the mon still has to go -- the most
  -- left to go first -- and at level 100 by a Random byte; a bubble sort,
  -- so equal keys keep their party order
  local function weakestFirst(ctx, party)
    local data = ctx.game and ctx.game.data
    local Growth = require("src.pokemon.Growth")
    local rows = {}
    for i, mon in ipairs(party) do
      local key2
      local level = tonumber(mon.level) or 1
      if level >= 100 then
        key2 = love.math.random(0, 255)
      else
        local def = data and data.pokemon and data.pokemon[mon.species]
        local okA, lo = pcall(Growth.expForLevel, def and def.growthRate, level)
        local okB, hi = pcall(Growth.expForLevel, def and def.growthRate, level + 1)
        local span = (okA and okB and hi and lo and hi > lo) and (hi - lo) or 1
        local left = math.max(0, (okB and hi or 0) - (tonumber(mon.exp) or 0))
        key2 = 255 - math.min(255, math.floor(left * 255 / span))
      end
      rows[i] = { level, key2, i }
    end
    local swapped = true
    while swapped do
      swapped = false
      for i = 1, #rows - 1 do
        local a, b = rows[i], rows[i + 1]
        if a[1] > b[1] or (a[1] == b[1] and a[2] > b[2]) then
          rows[i], rows[i + 1] = b, a
          swapped = true
        end
      end
    end
    local out = {}
    for i, r in ipairs(rows) do out[i] = party[r[3]] end
    return out
  end
  M.weakestFirst = weakestFirst

  function Commands.g2_pr_spurge_hide(ctx)
    local save = ctx.save
    if not save then return end
    save.g2SpurgeHidden = weakestFirst(ctx, save.party or {})
    save.party = {}
  end

  function Commands.g2_pr_spurge_reveal(ctx)
    local save = ctx.save
    local hidden = save and save.g2SpurgeHidden
    if not hidden then return setVar(ctx, 0) end
    local n = #(save.party or {}) + 1
    local mon = hidden[n]
    if not mon then return setVar(ctx, 0) end
    save.party[n] = mon
    local data = ctx.game.data
    local def = data.pokemon and data.pokemon[mon.species]
    setVar(ctx, H.speciesNumber(mon.species) % 256)
    local G = require("src.script.Gen2Commands")
    if G.setStringBuffer then
      G.setStringBuffer(ctx.game, 1, mon.nickname or (def and def.name) or mon.species)
    end
  end

  function Commands.g2_pr_spurge_unhide(ctx)
    local save = ctx.save
    local hidden = save and save.g2SpurgeHidden
    if not hidden then return end
    local party = {}
    for i, mon in ipairs(hidden) do party[i] = mon end
    save.party = party
    save.g2SpurgeHidden = nil
  end

  -- OWSAURI'S TM EXCHANGE (OwsauriGameCorner_TMExchange_DoExchange): the
  -- machine is the variable; already owned (CHECK_FLAG on wTMsHMs) -> the
  -- block's `ret nz` exit, else its move's name into wStringBuffer1
  -- (GetTMHMMove / GetMoveName) and on to the offer
  local function machineItem(ctx, n)
    local id = string.format("TM_%02d", tonumber(n) or 0)
    local data = ctx.game and ctx.game.data
    return data and data.items and data.items[id] and id or nil
  end
  function Commands.g2_pr_tm_exchange(ctx)
    local n = tonumber(ctx.g2Var) or 0
    local t = asm110(ctx) or {}
    local mem = H.wram(ctx)
    for _, addr in ipairs(t.tmExchangeStores or {}) do mem[addr] = n end
    local id = machineItem(ctx, n)
    if id and (tonumber((ctx.save.inventory or {})[id]) or 0) > 0 then return exitBy(ctx, "nz") end
    local data = ctx.game.data
    local m = id and data.items[id].machine
    local mv = m and data.moves and data.moves[m.move]
    local G = require("src.script.Gen2Commands")
    if G.setStringBuffer then G.setStringBuffer(ctx.game, 1, (mv and mv.name) or (m and m.move) or "") end
  end
  -- `givetm $80`: Script_giveTM with the machine in hScriptVar
  function Commands.g2_givetm_var(ctx)
    local id = machineItem(ctx, ctx.g2Var)
    if id then return Commands.give_item(ctx, id, 1) end
  end

  -- round 113: the small blocks the importer recognised by their bytes
  -- (Gen2PrismAsmTables.blockOps); every number in `ops` is the ROM's
  function Commands.g2_pr_asm_ops(ctx, ops)
    if type(ops) ~= "table" then return end
    local mem = H.wram(ctx)
    local kind = ops[1]
    if kind == "inc_fill" and mem then
      local a = tonumber(ops[2]) or 0
      mem[a] = ((tonumber(mem[a]) or 0) + 1) % 256
      for i = 1, tonumber(ops[3]) or 0 do mem[a + i] = 0 end
    elseif kind == "inc16" and mem then
      local a = tonumber(ops[2]) or 0
      local lo, hi = ((tonumber(mem[a]) or 0) + 1) % 256, tonumber(mem[a + 1]) or 0
      if lo == 0 then
        hi = (hi + 1) % 256
        if hi == 0 then hi, lo = 255, 255 end
      end
      mem[a], mem[a + 1] = lo, hi
    elseif kind == "obj_sprite" then
      -- the masked byte: the WRAM mirror's when it holds one, else the
      -- save's gender (0 / 1), which is what the cartridge keeps there
      local g = mem and tonumber(mem[tonumber(ops[2]) or -1])
      if g == nil then g = (ctx.save and ctx.save.player and ctx.save.player.gender == "girl") and 1 or 0 end
      local list = type(ops[4]) == "table" and ops[4] or {}
      local value = list[(g % ((tonumber(ops[3]) or 0) + 1)) + 1]
      local data = ctx.game and ctx.game.data
      local spriteId
      for id, rec in pairs((data and data.sprites) or {}) do
        if type(rec) == "table" and rec.index == value and type(id) == "string" and id:match("^SPRITE_") then
          if not spriteId or id < spriteId then spriteId = id end
        end
      end
      local ow = ctx.overworld
      local objects = ow and ow.map and ow.map.def and ow.map.def.objects
      local slot = tonumber(ops[5])
      local obj = type(objects) == "table" and slot and objects[slot]
      if obj and spriteId then
        obj.sprite = spriteId
        local npc = ow.npcByIndex and ow:npcByIndex(slot) or nil
        if npc and npc.refreshSprite then npc:refreshSprite(data) end
      end
    end
  end

  H.ASM.SpurgeHidePokemon = { "g2_pr_spurge_hide" }
  H.ASM.UnhideParty = { "g2_pr_spurge_unhide" }

  H.dynamic[#H.dynamic + 1] = function(f, target)
    local t = f.prismParity and f.prismParity.asm110
    if not t then return nil end
    local m, s = t.merson, t.spurge
    if m and target == m.check then return { "g2_pr_merson_check" } end
    if m and target == m.mark then return { "g2_pr_merson_mark" } end
    if s and target == s.reveal then return { "g2_pr_spurge_reveal" } end
    if s and target == s.noEgg then return { "g2_pr_spurge_no_egg" } end
    if t.tmExchange and target == t.tmExchange then return { "g2_pr_tm_exchange" } end
    return nil
  end
end

return M
