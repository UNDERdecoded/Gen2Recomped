-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- PRISM, ROUND 118: THE PROVINCIAL PARK MINIGAME, THE QR CODE SIGNS AND
-- SMELTING ASH.  The tables come from the player's ROM
-- (field.prismParity.park118 / qr118 / smelt118, src/import/
-- Gen2PrismField118.lua) and the inline blocks reach here as the IR's
-- `asmOps` (g2_pr_asm_ops).  Nothing here holds cartridge data.
--
-- THE PARK, as the cartridge runs it (StartParkMinigameScript and the
-- routines after it):
--   start   the game row the menu picked: its price (x the price unit) is
--           taken, or the script ends with the variable 0 ("not enough
--           money"); the clock starts at the row's minutes, every spot is
--           empty and due, the encounter table is the row's (or the time of
--           day's), and the variable is the Park Balls bought
--   BackupPlayerPokeballs   the ball pocket is set aside and every party
--           mon's held ball taken (the variable: slot numbers, swapped in
--           nibbles, so a single mon reads 1..6)
--   GiveInitialParkBalls    the Park Balls, then every kept-ball stock;
--           the variable counts the stocks given
--   spots   a spot is empty (with the time it is due back), a mon (species,
--           level, DVs) or balls (item, count).  An empty spot that is due
--           rolls the table: a mon at the table's chance, at the party's
--           best level x (base + Random & mask) / 100, else a ball tier and
--           count; once used it rests (base + Random & mask) seconds
--   the overworld loop   leaving the park map ends the game; so does the
--           clock reaching zero (ParkMinigameTimeUpScript)
--   StoreAndRemoveParkBalls / RestorePlayerPokeballs   the kept-ball kinds
--           left in the pocket (and on the party) go back to their stocks;
--           the pocket is put back and the held balls go to the bag
--
-- Gotcha kept from Gen2HackParity: a command's numeric return value is read
-- by ScriptRunner as a row to jump to, so every command returns nothing or
-- a label.

local Commands = require("src.script.Commands")
local bit = require("bit")

local M = {}

local function prism(ctx, key)
  local data = ctx and ctx.game and ctx.game.data
  local f = data and data.field
  local p = f and f.prismParity
  return p and p[key] or nil
end

local function now() return os.time() end

local function itemNumber(id)
  return tonumber(tostring(id or ""):match("(%d+)%s*$")) or 0
end

local function isBall(data, id)
  local def = data and data.items and data.items[id]
  return def and def.pocket == "BALL" or false
end

local function rand(n) return love.math.random(0, n - 1) end

-- the clock: seconds left (CalculateRemainingParkMinigameTime)
local function remaining(state)
  if not state then return 0 end
  return math.max(0, (tonumber(state.minutes) or 0) * 60 - (now() - (tonumber(state.startedAt) or now())))
end
M.remaining = remaining

local function pick(rows)
  local r = rand(100)
  for _, row in ipairs(rows or {}) do
    r = r - row[1]
    if r < 0 then return row[2] end
  end
  local last = rows and rows[#rows]
  return last and last[2] or nil
end

-- ResetParkSpot: empty, due back after a short rest (0 when the clock would
-- run past zero first)
local function resetSpot(P, state, n)
  local cd = P.cooldown or {}
  local due = remaining(state) - ((tonumber(cd.base) or 0) + rand((tonumber(cd.mask) or 0) + 1))
  state.spots[n] = { 0, math.max(0, due), 0, 0 }
end

-- the stock a kept-ball kind goes to, or nil for the Park Ball
local function stockOf(P, item)
  for _, row in ipairs(P.balls or {}) do
    if row.item == item and row.stock then return row.stock end
  end
  return nil
end

function M.install(H)
  local setVar = H.setVar
  local wram = H.wram

  local function park(ctx) return prism(ctx, "park118") end
  local function state(ctx) return ctx.save and ctx.save.g2Park or nil end
  local function stocks(ctx)
    ctx.save.g2ParkStock = ctx.save.g2ParkStock or {}
    return ctx.save.g2ParkStock
  end
  local function exitBy(ctx, cond)
    local AB = require("src.script.Gen2PrismAsmBlocks")
    return AB.exitBy and AB.exitBy(ctx, cond) or nil
  end
  local function var(ctx) return math.floor(tonumber(ctx.g2Var) or 0) % 256 end
  local function setBuffer(ctx, n, s)
    local G = require("src.script.Gen2Commands")
    if G.setStringBuffer then G.setStringBuffer(ctx.game, n, s) end
  end
  local function ram(ctx, name, value)
    if not name then return end
    ctx.g2RamValues = ctx.g2RamValues or {}
    ctx.g2RamValues[name] = value
  end
  local function itemName(ctx, id)
    local def = ctx.game.data.items and ctx.game.data.items[id]
    return def and def.name or tostring(id)
  end

  -- -------------------------------------------------------------------------
  -- the park's blocks
  local function parkStart(ctx, ops)
    local P = park(ctx)
    if not P then return end
    local i = var(ctx)
    setVar(ctx, 0)
    local g = P.games and P.games[i + 1]
    local price = g and (tonumber(g.price) or 0) * (tonumber(P.priceUnit) or 0)
    if not g or (tonumber(ctx.save.money) or 0) < price then return exitBy(ctx, "c") or "end" end
    ctx.save.money = (tonumber(ctx.save.money) or 0) - price
    -- InitializeParkMinigame
    local s = { minutes = tonumber(g.minutes) or 0, startedAt = now(), spots = {}, held = {},
                timeUp = ops[2], over = ops[3] }
    for n = 1, tonumber(P.spots) or 0 do s.spots[n] = { 0, s.minutes * 60, 0, 0 } end
    if g.table == 0xFF then
      local tod = ctx.overworld and ctx.overworld.timeOfDay and ctx.overworld:timeOfDay() or "DAY"
      s.table = ({ MORN = 0, DAY = 1, NITE = 2 })[tostring(tod):upper()] or 1
    else
      s.table = g.table
    end
    ctx.save.g2Park = s
    setVar(ctx, tonumber(g.balls) or 0)
  end

  local function parkNick(ctx, ops)
    local mon = ctx.save.party and ctx.save.party[var(ctx)]
    if mon then
      local def = ctx.game.data.pokemon and ctx.game.data.pokemon[mon.species]
      setBuffer(ctx, tonumber(ops[2]) or 1, mon.nickname or (def and def.name) or "")
    end
  end

  local function parkWild(ctx)
    local s = state(ctx)
    local b = s and s.cur and s.spots[s.cur]
    if not b or b[1] == 0 or b[1] == 0xFF then return end
    -- GenerateParkMinigameDVs' two bytes: attack/defense, speed/special
    local dvs = { attack = math.floor(b[3] / 16), defense = b[3] % 16,
                  speed = math.floor(b[4] / 16), special = b[4] % 16 }
    dvs.hp = (dvs.attack % 2) * 8 + (dvs.defense % 2) * 4 + (dvs.speed % 2) * 2 + (dvs.special % 2)
    ctx.g2ParkWild = { species = string.format("SPECIES_%03d", b[1]), level = b[2], dvs = dvs }
    ctx.g2Wild = { species = ctx.g2ParkWild.species, level = b[2] }
  end

  local function parkReset(ctx)
    local P, s = park(ctx), state(ctx)
    if P and s and s.cur then resetSpot(P, s, s.cur) end
    return exitBy(ctx, "") or "end"
  end

  local function parkItem(ctx, ops)
    local P, s = park(ctx), state(ctx)
    local b = s and s.cur and s.spots[s.cur]
    if not (P and b) then return end
    local item, qty = string.format("ITEM_%03d", b[2]), b[3]
    resetSpot(P, s, s.cur)
    local Bag = require("src.inventory.Bag")
    if not Bag.add(ctx.save, item, qty, ctx.game.data) then
      -- `ld hl, <bag full> / ret nc`: that script is one `jumptext`
      local pool = ctx.game.data.map_scripts
      local rows = pool and ops[2] and (pool[ops[2]] or (pool.scripts and pool.scripts[ops[2]]))
      local first = type(rows) == "table" and rows[1]
      if type(first) == "table" and first[1] == "jumptext" then Commands.show_text(ctx, first[2]) end
      return "end"
    end
    setBuffer(ctx, 1, itemName(ctx, item))
    ram(ctx, ops[3], qty)
  end

  local function parkGen(ctx)
    local P, s = park(ctx), state(ctx)
    if not (P and s and s.cur) then return end
    local n = s.cur
    -- `ld a, [current spot] / ldh [hScriptVar], a`: ParkSpotScript, which the
    -- block hands back to, loads the spot the variable names
    setVar(ctx, n)
    local row = P.tables and (P.tables[s.table] or P.tables[tostring(s.table)])
    if row then
      if rand(100) < (tonumber(row.chance) or 0) then
        local species = pick(row.mons)
        local best = 0
        for _, mon in ipairs(ctx.save.party or {}) do best = math.max(best, tonumber(mon.level) or 0) end
        local lv = P.level or {}
        local level = math.floor(best * ((tonumber(lv.base) or 0) + rand((tonumber(lv.mask) or 0) + 1)) / 100)
        if level < 1 then level = 1 end
        -- GenerateParkMinigameDVs: c = Random; b = hRandomSub | 8; when
        -- hRandomSub & $11 is set c |= $99, else b |= $10 and c = (c | $88)
        -- & $EE
        local r, sub = rand(256), rand(256)
        local bb, c = bit.bor(sub, 0x08), nil
        if bit.band(sub, 0x11) ~= 0 then
          c = bit.bor(r, 0x99)
        else
          bb = bit.bor(bb, 0x10)
          c = bit.band(bit.bor(r, 0x88), 0xEE)
        end
        s.spots[n] = { itemNumber(species), level, bb, c }
      else
        local v = tonumber(pick(row.items)) or 0
        local c, b = v % 16, math.floor(v / 16)
        if b == 0 then
          resetSpot(P, s, n)
        else
          local r = rand(32)
          if r < 3 then
            if r == 0 then b, c = b + 1, 1 else c = c + r end
          end
          local idx = math.min(b - 1, #(P.tiers or {}) - 1)
          s.spots[n] = { 0xFF, itemNumber(P.tiers[idx + 1]), c, 0 }
        end
      end
    end
    return exitBy(ctx, "")
  end

  local baseOps = Commands.g2_pr_asm_ops
  function Commands.g2_pr_asm_ops(ctx, ops)
    local kind = type(ops) == "table" and ops[1] or nil
    if kind == "park_start" then return parkStart(ctx, ops)
    elseif kind == "park_nick" then return parkNick(ctx, ops)
    elseif kind == "park_wild" then return parkWild(ctx)
    elseif kind == "park_reset" then return parkReset(ctx)
    elseif kind == "park_item" then return parkItem(ctx, ops)
    elseif kind == "park_gen" then return parkGen(ctx)
    elseif kind == "qr" then return M.showQr(ctx, ops)
    elseif kind == "ash" then return M.giveAsh(ctx, ops, wram)
    end
    if baseOps then return baseOps(ctx, ops) end
  end

  -- -------------------------------------------------------------------------
  -- the park's callasm routines
  function Commands.g2_pr118_backup_balls(ctx)
    local data, save = ctx.game.data, ctx.save
    local s = save.g2Park or {}
    save.g2Park = s
    local Bag = require("src.inventory.Bag")
    s.pocket = {}
    for _, id in ipairs(Bag.order(save)) do
      if isBall(data, id) then s.pocket[#s.pocket + 1] = { id, save.inventory[id] } end
    end
    for _, row in ipairs(s.pocket) do save.inventory[row[1]] = nil end
    s.held = {}
    local d = 0
    for i, mon in ipairs(save.party or {}) do
      if i > 6 then break end
      if mon.item and isBall(data, mon.item) then
        s.held[i] = mon.item
        mon.item = nil
        d = ((d % 16) * 16 + math.floor(d / 16) + i) % 256
      end
    end
    setVar(ctx, d)
  end
  H.ASM.BackupPlayerPokeballs = { "g2_pr118_backup_balls" }

  function Commands.g2_pr118_give_balls(ctx)
    local P = park(ctx)
    if not P then return end
    local Bag = require("src.inventory.Bag")
    local st = stocks(ctx)
    local d = 0
    for e, row in ipairs(P.balls or {}) do
      local count = row.fromVar and var(ctx) or (tonumber(st[row.stock]) or 0)
      if count > 0 then
        Bag.add(ctx.save, row.item, count, ctx.game.data)
        if e > 1 then d = d + 1 end
      end
    end
    setVar(ctx, d)
  end
  H.ASM.GiveInitialParkBalls = { "g2_pr118_give_balls" }

  function Commands.g2_pr118_start_timer(ctx)
    local s = state(ctx)
    if s then s.loop = true end
  end
  H.ASM.StartParkGameTimer = { "g2_pr118_start_timer" }

  function Commands.g2_pr118_end(ctx)
    local s = state(ctx)
    if s then s.loop = nil end
  end
  H.ASM.EndParkMinigame = { "g2_pr118_end" }

  function Commands.g2_pr118_load_spot(ctx)
    local P, s = park(ctx), state(ctx)
    if not (P and s) then return setVar(ctx, 0) end
    local n = var(ctx)
    s.cur = n
    local b = s.spots[n] or { 0, 0, 0, 0 }
    local mem = wram(ctx)
    local r = P.ram or {}
    if r.spot then mem[r.spot] = n end
    for k = 0, 3 do if r.buffer then mem[r.buffer + k] = b[k + 1] % 256 end end
    local names = r.names or {}
    ram(ctx, names[1], n)
    for k = 1, 4 do ram(ctx, names[k + 1], b[k]) end
  end
  H.ASM.LoadCurrentParkSpot = { "g2_pr118_load_spot" }

  function Commands.g2_pr118_spot_due(ctx)
    local s = state(ctx)
    local b = s and s.cur and s.spots[s.cur]
    if not b then return setVar(ctx, 0) end
    if b[1] ~= 0 then return setVar(ctx, 1) end
    setVar(ctx, remaining(s) <= (tonumber(b[2]) or 0) and 1 or 0)
  end
  H.ASM.CheckCurrentParkSpotCooldownExpired = { "g2_pr118_spot_due" }

  function Commands.g2_pr118_store_balls(ctx)
    local P = park(ctx)
    if not P then return setVar(ctx, 0) end
    local data, save = ctx.game.data, ctx.save
    local st = stocks(ctx)
    local d = 0
    local function add(key, n)
      local v = (tonumber(st[key]) or 0) + n
      if v > 255 then v = 255 d = bit.bor(d, 2) end
      st[key] = v
      d = bit.bor(d, 1)
    end
    for _, id in ipairs(require("src.inventory.Bag").order(save)) do
      local key = isBall(data, id) and stockOf(P, id)
      local qty = tonumber(save.inventory[id]) or 0
      if key and qty > 0 then add(key, qty) end
    end
    for _, mon in ipairs(save.party or {}) do
      if mon.item and isBall(data, mon.item) then
        local key = stockOf(P, mon.item)
        mon.item = nil
        if key then add(key, 1) end
      end
    end
    setVar(ctx, math.min(d, 2))
  end
  H.ASM.StoreAndRemoveParkBalls = { "g2_pr118_store_balls" }

  function Commands.g2_pr118_restore_balls(ctx)
    local data, save = ctx.game.data, ctx.save
    local s = save.g2Park or {}
    local Bag = require("src.inventory.Bag")
    for _, id in ipairs(Bag.order(save)) do
      if isBall(data, id) then save.inventory[id] = nil end
    end
    for _, row in ipairs(s.pocket or {}) do
      if row[1] and (tonumber(row[2]) or 0) > 0 then Bag.add(save, row[1], row[2], data) end
    end
    local d = 0
    for i = 1, 6 do
      local item = s.held and s.held[i]
      if item then
        d = bit.bor(d, 1)
        if not Bag.add(save, item, 1, data) then d = bit.bor(d, 2) end
      end
    end
    save.g2Park = nil
    setVar(ctx, math.min(d, 2))
  end
  H.ASM.RestorePlayerPokeballs = { "g2_pr118_restore_balls" }

  -- a spot's battle may be lost without a whiteout: the script branches on
  -- the result itself (`reloadmap / if_equal LOSE, <defeated>`)
  local baseStart = Commands.g2_start_battle
  Commands.g2_start_battle = function(ctx, ...)
    local w = ctx.g2ParkWild
    if not w then return baseStart(ctx, ...) end
    ctx.g2ParkWild, ctx.g2Wild = nil, nil
    Commands.start_battle(ctx, "wild", w.species, w.level, { canLose = true, dvs = w.dvs })
    ctx.g2Var = Commands.G2_BATTLE_RESULT and Commands.G2_BATTLE_RESULT[ctx.lastBattleResult] or 0
    ctx.lastCheck = ctx.g2Var ~= 0
  end
end

-- ---------------------------------------------------------------------------
-- the overworld loop (ParkGameOverworldLoop): off the park map, or out of
-- time, the game ends through the cartridge's own scripts
function M.overworldTick(ow, game)
  local save = game and game.save
  local s = save and save.g2Park
  if not (s and s.loop) then return end
  if not (ow and ow.map) or (ow.runner and ow.runner:isRunning()) or ow.transitioning then return end
  local f = game.data and game.data.field
  local P = f and f.prismParity and f.prismParity.park118
  if not P then return end
  local label
  if ow.map.id ~= P.map then
    label = s.over
  elseif remaining(s) <= 0 then
    label = s.timeUp
  else
    return
  end
  s.loop = nil
  if not label then return end
  local ok, rows = pcall(require("src.script.Gen2ScriptVM").compile, game.data, label)
  if ok and rows then ow:queueScript(rows, { mapId = ow.map.id }) end
end

-- ---------------------------------------------------------------------------
-- QR CODE SIGNS: the sign's 1bpp picture over the open box, held until a
-- button (`waitbutton`)
function M.showQr(ctx, ops)
  local qr = prism(ctx, "qr118")
  local path = qr and qr[string.format("%04X", math.floor(tonumber(ctx.g2HalfwordVar) or 0) % 65536)]
  local ow, game = ctx.overworld, ctx.game
  if not (path and ow and game) then return end
  local w, h = tonumber(ops[4]) or 4, tonumber(ops[5]) or 4
  local box = require("src.ui.PicBox").new(game, {
    path = path, passive = true, overworld = ow, picTiles = math.max(w, h),
    box = { x = (tonumber(ops[2]) or 8) - 1, y = (tonumber(ops[3]) or 13) - 1, w = w + 2, h = h + 2 },
  })
  game.stack:push(box)
  local runner = ctx.runner
  box:arm(function() runner:resume() end)
  runner:yield()
  box:remove()
end

-- PRISM'S SCRIPT ITEMS: a key item whose ItemEffects routine queues a script
-- (SmelterItem -> SmeltingScript; field.prismParity.itemScripts118) closes
-- the menus and runs it on the map, as `call FarQueueScript / ld a, $80 /
-- ldh [hMenuReturn], a` does.  False for every other item and cartridge.
function M.useItem(game, list, id)
  local data = game and game.data
  local f = data and data.field
  local t = f and f.prismParity and f.prismParity.itemScripts118
  local label = t and t[id]
  local ow = game and game.overworld
  if not (label and ow) then return false end
  local ok, rows = pcall(require("src.script.Gen2ScriptVM").compile, data, label)
  if not (ok and rows) then return false end
  if list and list.close then pcall(list.close, list) end
  for _ = 1, 12 do
    local top = game.stack:top()
    if top == nil or top == ow then break end
    game.stack:pop()
  end
  ow:queueScript(rows, { mapId = ow.map and ow.map.id })
  return true
end

-- SMELTING: `ld bc, <amount> / farcall GiveAsh` -- the two bytes there are
-- added to the Soot Sack's ash, capped
function M.giveAsh(ctx, ops, wram)
  local sm = prism(ctx, "smelt118")
  local mem = wram(ctx)
  if not (sm and mem and ops[2]) then return end
  local a = tonumber(ops[2])
  local amount = (tonumber(mem[a]) or 0) * 256 + (tonumber(mem[a + 1]) or 0)
  local width = tonumber(sm.width) or 2
  local ash = 0
  for i = 0, width - 1 do ash = ash * 256 + (tonumber(mem[sm.address + i]) or 0) end
  ash = math.min(ash + amount, tonumber(sm.cap) or ash + amount)
  for i = width - 1, 0, -1 do
    mem[sm.address + i] = ash % 256
    ash = math.floor(ash / 256)
  end
  if ops[3] then
    ctx.g2RamValues = ctx.g2RamValues or {}
    ctx.g2RamValues[ops[3]] = amount
  end
end

return M
