-- Phase 26: Chapter 3-5 mini-systems run through the REAL extracted scripts (ScriptRunner on the generated cache), one
-- section per registry id.  A cache imported before Phase 26 lacks HM01..HM07 and the formerly cut scripts, so those
-- sections SKIP on it.
--   python tools/run_lua_headless.py tools/test_adventure_red_ch345_flows.lua
package.path='./?.lua;./?/init.lua;'..package.path
love=require('tests.love_stub')
require('src.core.GameVersion').set('adventure_red')
local Data=require('src.core.Data');Data:load()
local Commands=require('src.script.Commands')
local G3=require('src.script.Gen3Commands')
local VM=require('src.script.Gen3ScriptVM')
local Pokemon=require('src.pokemon.Pokemon')
local ScriptRunner=require('src.script.ScriptRunner')
local checks=0
local function ok(cond,msg) assert(cond,'FAIL '..msg); checks=checks+1; print('PASS '..msg) end
local order=Data.constants.speciesOrder
local stale = not (Data.items and Data.items.HM01)

-- run a script label against a fresh save; returns the log of g3_ verbs and shown texts
local function run(label, setup, stopAt)
  local log = {}
  local originals = {}
  for k, f in pairs(Commands) do
    if type(f) == 'function' and (k:match('^g3_') or k == 'show_text') then
      originals[k] = f
      Commands[k] = function(ctx, ...)
        log[#log+1] = { k, ... }
        return f(ctx, ...)
      end
    end
  end
  local save = { party = { Pokemon.new(Data, order[19], 10) }, bag = {}, inventory = {}, flags = {}, gen3Vars = {},
                 player = { name = 'RED' }, pokedex = { seen = {}, owned = {} }, money = 3000 }
  local pending = {}
  local g = { data = Data, save = save, stack = { states = {}, push = function(_, s) pending[#pending+1] = s end, pop = function() end } }
  if setup then setup(save, g) end
  local ow = { map = { id = 'MAP_G03_N20', def = (Data.maps or {}).MAP_G03_N20 or {} }, player = { cellX = 5, cellY = 5, facing = 'up',
               facingCell = function() return 5, 4 end }, objects = {}, scriptPause = function(_, e, frames, advance) if advance then advance() end end,
               scriptMove = function(_, e, dir, count, advance) if advance then advance() end end,
               scriptEmote = function(_, e, role, advance) if advance then advance() end end,
               npcByIndex = function() return {} end }
  ow.startWarpTo = function(_, id, x, y, f, done) log[#log+1] = { 'warp', id, x, y }; pending[#pending+1] = { onDone = done } end
  local rows = VM.compile(Data, label)
  local runner = ScriptRunner.new(g, ow)
  runner:run(rows)
  local ticks = 0
  while runner:isRunning() and ticks < 3000 do
    ticks = ticks + 1
    if stopAt and (function() for _, r in ipairs(log) do if r[1] == stopAt[1] and r[2] == stopAt[2] then return true end end end)() then break end
    local screen = table.remove(pending, 1)
    if screen then
      if screen.choice then screen.choice(true) elseif screen.onDone then screen.onDone() end
    end
    runner:update()
  end
  for k, f in pairs(originals) do Commands[k] = f end
  return log, save, ticks < 3000, runner
end
local function saw(log, verb, a) for _, r in ipairs(log) do if r[1] == verb and (a == nil or r[2] == a) then return r end end end

if stale then
  print('SKIP flow checks: the generated cache predates Phase 26 (no HM01); re-import the ROM')
  print(('ALL %d CHECKS PASSED'):format(checks)); return
end

-- FR-item-437 (HM01), FR-item-440 (HM04), FR-item-442 (HM06): the HM records exist, in the TM/HM pocket, as key items
for _, id in ipairs({ 437, 440, 442 }) do
  local rec
  for _, it in pairs(Data.items) do if type(it) == 'table' and it.index == id then rec = it end end
  ok(rec and rec.pocket == 'TM_HM' and rec.keyItem, ('FR-item-%d: the ROM item record %d (%s) is imported into the TM/HM pocket'):format(id, id, tostring(rec and rec.name)))
end

-- FR-sys-hm-cut: the shared cut-tree script S08118EA.  Without HM01 the tree only "looks like it can be cut"
local log, save, finished = run('S08118EA')
ok(finished, 'FR-sys-hm-cut: the cut-tree script finishes without HM01')
ok(saw(log, 'show_text', 'TEXT_8119B0'), 'FR-sys-hm-cut: no HM01 -> the "can be cut down" text')
ok(not saw(log, 'g3_field_effect'), 'FR-sys-hm-cut: no HM01 -> no cut animation')
ok(saw(log, 'g3_release'), 'FR-sys-hm-cut: the player is released')
-- WITH HM01 IN THE BAG.  Adventure Red replaced FireRed's "badge + a party mon that knows CUT" test with `checkitem HM01`
-- (script 094F7353): holding the item is the whole gate, no party move is looked at.  The question is asked for the
-- first party mon and the cut effect (id 2) starts.
log, save, finished = run('S08118EA', function(s) s.inventory.HM01 = 1 end, { 'g3_field_effect', 2 })
ok(saw(log, 'g3_field_effect', 2), 'FR-sys-hm-cut: HM01 alone (a Rattata that has never heard of CUT) starts field effect 2 (cut on tree)')
ok(not saw(log, 'show_text', 'TEXT_8119B0'), 'FR-sys-hm-cut: with HM01 the "can be cut down" text is not shown')

-- FR-sys-hm-rock-smash: the breakable-rock script S081ADB7 (Route 3 root, shared by 18 maps) gates on HM06 (item 442)
log, save, finished = run('S081ADB7')
ok(finished and saw(log, 'g3_release') and not saw(log, 'g3_field_effect'), 'FR-sys-hm-rock-smash: no HM06 -> a message, no smash, released')
log, save, finished = run('S081ADB7', function(s) s.inventory.HM06 = 1 end, { 'g3_field_effect', 0x25 })
ok(saw(log, 'g3_field_effect', 0x25), 'FR-sys-hm-rock-smash: HM06 in the bag -> field effect 0x25 (rock smash) starts')

-- Pikachu catch (Chapter 4, Pewter; FR-species-1082): S0816AC3 -- with a Bulbasaur in the party the scene starts the
-- scripted Lv15 wild fight (no running, no catching: VAR_0x8001/0x8003 = 0xFF) and afterwards gives the Pikachu
local fights = {}
local realStart = Commands.start_battle
Commands.start_battle = function(ctx, kind, species, level, opts)
  fights[#fights+1] = { kind = kind, species = species, level = level, opts = opts }
end
log, save, finished = run('S0816AC3', function(s) s.party = { Pokemon.new(Data, order[1], 12) } end, { 'g3_give_pokemon', 1082 })
Commands.start_battle = realStart
ok(saw(log, 'g3_give_pokemon', 1082), 'Pikachu catch: the scene reaches the gift (givemon 1082)')
ok(#fights == 1 and fights[1].kind == 'wild' and fights[1].species == order[25] and fights[1].level == 15,
   'Pikachu catch: one scripted wild battle, PIKACHU (stand-in for 1082) at level 15')
ok(fights[1].opts and fights[1].opts.noRun and fights[1].opts.noCatch, 'Pikachu catch: the fight cannot be fled or caught (0xFF scratch vars)')
ok(save.party[2] and save.party[2].species == order[25] and save.party[2].level == 15, 'Pikachu catch: afterwards the party holds the Level 15 Pikachu')
ok(save.party[1].species == order[1], 'Pikachu catch: the Bulbasaur is untouched')

-- Pewter guards (Chapter 4; S0816DD0): "We are Brock's guards" -- a plain talk that locks, speaks and releases (the block
-- itself is the guards' object flag, which the flag-hide system already drives)
log, save, finished = run('S0816DD0')
ok(finished and saw(log, 'show_text', 'TEXT_816DDA') and saw(log, 'g3_release'), 'Pewter guards: the guard talks and releases the player')

-- Marts (Viridian/Pewter, FR-sys-poke-mart): the clerk script S146740C opens the stock for the current story flags; with no
-- progress flag it is the Chapter 1-5 list at 0880EE2E (Poke Ball, Potion, Antidote, Paralyze Heal, Revive)
local mart
local realMart = Commands.g3_mart
Commands.g3_mart = function(ctx, addr) mart = addr end
log, save, finished = run('S146740C')
Commands.g3_mart = realMart
ok(mart == 0x0880EE2E, 'FR-sys-poke-mart: with no story flag the clerk opens the stock at 0880EE2E')

print(('ALL %d CHECKS PASSED'):format(checks))
