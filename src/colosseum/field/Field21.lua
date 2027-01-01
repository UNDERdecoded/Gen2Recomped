-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE FLOOR'S PHASES, THE NEW GAME AND FIVE NATIVES FROM THE GAME'S CODE
-- (round 21), installed by field/FieldScripts (and Field.new for the start).
--
-- From start.dol (FORMATS.md "Floors", "Natives read in round 21"):
--   * PHASES: the floor table names each room's Sound / Modify / Pre / Main /
--     Post functions (Floor21; 0 / 1 / 2 / main / 3 on every room). The floor
--     manager (0x800FF970 / 0x80100B24) runs Sound + Modify at the load, the
--     Pre threads before the fade-in, Main as the room's loop and POST WHEN
--     THE FLOOR IS LEFT (round 6 read function 3 as "entry bookkeeping" and ran
--     it at the load: the Outskirt Stand's shop sets 988 there - leaving it).
--     A floor pushed for a battle comes back without Pre and its threads
--     resume (the port keeps the room loaded during a battle: the same).
--   * 118 (k, on) is NOT a character group: it sets / clears the hidden bit of
--     the k-th 0x28-byte object of the room's collision objects (0x8010C844).
--     Round 6's "the rows whose flag bit k is set" hid every Pyrite character
--     (M2_out's setup calls it with 26 / 27 / 28 / 31: bits 28 / 31 are on
--     every row) - Calda was never shown. Here the k-th object of the room's
--     .ccd (its parts) leaves / rejoins the collision (Phenac's gate:
--     objects 40-45 of 46). RECONSTRUCTED: that the runtime list is the
--     .ccd's object list in order (the counts fit; the model's matching
--     piece is not hidden).
--   * 216 (k): k = 0 heals the party (0x801D0AFC: HP to the max, status and PP
--     cleared, every slot) unless flag 2222 (0x8AE) is set; k = 1 clears two
--     per-POKeMON states = poison / bad poison (story56: M.curePoison). The Pyrite Colosseum calls it
--     between its rounds, Phenac's PRE GYM after a loss.
--   * 158 (k) opens window 0x43 (its three choosable elements: messages 347 /
--     348 / 349 on the USA disc) and returns the pick 0 / 1 / 2.
--   * 180 () reads the transition record's floor (0x80408378 + 4): during Post
--     it is the floor being entered (Phenac's gym clears its challenge flags
--     when the way out is floor 3, the town).
--   * 161 (floor, entry, k) sets where the next transition goes instead of the
--     saved floor - before trainer battles: the place a lost battle sends the
--     player (Phenac: floor 4, the POKeMON Center). Kept; the warp after a lost
--     102 battle is not ported (the party is healed in place).
--   * THE NEW GAME (0x80128E38, run by native 21): floor 2 (the Outskirt
--     Stand's shop), entry 1, no story milestone, the bag from that code.
-- RECONSTRUCTED: the win line's "Player" (fight text 30268 / 30316 say
-- "Player defeated"): the player's name is put in its place.

local M = {}
M.N = { OBJECT = 118, HEAL = 216, MENU3 = 158, FLOOR = 180, LOSE_TO = 161 }
M.NO_HEAL_FLAG = 2222
M.MENU_WINDOW = 0x43
M.WIN_LINES = { [30268] = true, [30316] = true }
M.stats = { posts = 0, heals = 0, menus = 0, objects = 0, newGame = false }

local function num(v) return type(v) == "number" and v or 0 end

-- the floor document (cache), once per field
function M.doc(f)
  if not (f and f.cache) then return nil end
  if f.floor21 ~= nil then return f.floor21 or nil end
  local ok, d = pcall(f.cache.loadLua, f.cache, require("src.colosseum.Floor21").PATH)
  f.floor21 = (ok and type(d) == "table" and d) or false
  return f.floor21 or nil
end

function M.floorOf(f, rec)
  local d = M.doc(f)
  local rid = rec and rec.field and rec.field.rid
  return d and rid and d.floors and d.floors[rid] or nil
end

-- ---- the new game ----------------------------------------------------------------------------
-- Field.new calls this before picking the start room: without a saved state the
-- game starts where the disc's new-game code puts it.
function M.beforeStart(field, opts)
  if opts.room then return end
  local Shop = require("src.colosseum.field.FieldShop")
  if Shop.NO_LOAD then return end
  local has = love and love.filesystem and love.filesystem.getInfo and love.filesystem.getInfo(Shop.SAVE_FILE)
  if has then pcall(function() require("src.colosseum.field.SceneRepair1").run() end) end -- cpcoopscene1: a save left half-way through a scene (Pyrite's windmill) repaired once, before it is read
  if has then pcall(function() require("src.colosseum.field.Field22").continueAt(field, opts) end); return end -- round 22: continue where saved
  local d = M.doc(field)
  local ng = d and d.newGame
  if not (ng and ng.archive) then return end
  local found
  for _, rec in ipairs(field.rooms or {}) do if rec.archive == ng.archive and rec.name == ng.archive then found = rec end end
  if not found then return end
  opts.room = ng.archive
  local n = found.field and found.field.entries and #found.field.entries or 1
  opts.entry = math.max(1, math.min(n, (ng.k8 or ng.entry or 0) + 1)) -- round 22: state 8 is the entry index (7 = the floor come from)
  pcall(function() require("src.colosseum.field.Field22").newGame() end)
  local SF = require("src.colosseum.StoryFlags")
  SF.START_POINT = SF.STORY_FIRST - 1 -- no milestone yet
  M.newBag = ng.bag
  M.stats.newGame = true
  -- the bag of a fresh state: the new game's items
  if not Shop._fresh21 then
    local fresh = Shop.fresh
    Shop._fresh21 = fresh
    Shop.fresh = function(...)
      local st = fresh(...)
      if M.newBag and st and st.bag and next(st.bag) == nil then
        for _, b in ipairs(M.newBag) do st.bag[b[1]] = (st.bag[b[1]] or 0) + b[2] end
      end
      return st
    end
  end
end

-- ---- phases ------------------------------------------------------------------------------------
local function patchScripts(S)
  if S._r21 then return end
  S._r21 = true
  S.SETUP_LAST = 2 -- Sound, Modify, Pre at the load; Post (3) when the floor is left
  local load = S.loadRoom
  S.loadRoom = function(self, rec)
    local vm, old = self.vm, self.rec
    if vm and old and old ~= rec then
      local fl = M.floorOf(self.f, old)
      local post = fl and fl.sct and fl.sct.post or 3
      if post and (vm.h.funcs[post] or 0) >= 0x18 then
        self.leavingTo = rec and rec.field and rec.field.rid or -1
        pcall(vm.call, vm, post, { [0] = S.ROOM, [1] = S.NPC, [2] = S.PLAYER }, { tag = "post" })
        self.leavingTo = nil
        M.stats.posts = M.stats.posts + 1
      end
    end
    M.mainOverride = nil
    local fl = M.floorOf(self.f, rec)
    if fl and fl.sct and fl.sct.main then M.mainOverride = fl.sct.main end
    return load(self, rec)
  end
  -- the room's main function: the floor table's when the room is named there
  local C = require("src.colosseum.field.FieldCutscene")
  if not C._r21 then
    C._r21 = true
    local find = C.findMain
    C.findMain = function(s, h)
      local m = M.mainOverride
      if m and h and (h.funcs[m] or 0) >= 0x18 then return m end
      return find(s, h)
    end
  end
end

-- the trainer's win line names the player
local function patchText()
  local T = require("src.colosseum.battle.BattleText")
  if not T._r21 then
    T._r21 = true
    local fmt = T.format
    T.format = function(ctx, id, vars, ...) -- r90: (+ BattleText's pages flag)
      local s = fmt(ctx, id, vars, ...) -- r90
      if s and M.WIN_LINES[id] and M.playerName then s = s:gsub("^Player", M.playerName) end
      return s
    end
  end
end

-- ---- 118: a collision object shown / hidden ----------------------------------------------------
-- the room's .ccd objects in order are the list native 118 indexes (M1_out: 46 objects, the gate's
-- parts among the last); a hidden object's parts leave the collision's slots (kept to come back)
function M.objectParts(coll)
  if coll._parts21 then return coll._parts21 end
  local map, n = {}, {}
  for oi, obj in ipairs(coll.decoded and coll.decoded.objects or {}) do
    local list = {}
    for slot in pairs(obj.parts) do
      n[slot] = (n[slot] or 0) + 1
      list[#list + 1] = { slot = slot, P = coll.slots[slot][n[slot]] }
    end
    map[oi - 1] = list
  end
  coll._parts21 = map
  return map
end

function M.setObject(f, k, on)
  local coll = f and f.coll
  if not (coll and coll.slots and coll.decoded) then return false end
  local parts = M.objectParts(coll)[k]
  if not parts then return false end
  for _, e in ipairs(parts) do
    local list = coll.slots[e.slot]
    local at
    for i, P in ipairs(list) do if P == e.P then at = i end end
    if on and not at then list[#list + 1] = e.P
    elseif not on and at then table.remove(list, at) end
  end
  coll.keyed = false -- round 22: a part shown again gets a stamp key (FieldCollision:_keys)
  -- wallkey1 (user's crash in Heart of Orre's Phenac): a room with obstacles wraps its collision (plus/hm/HmGround.proxy):
  -- the line above only marked the wrapper, and the part had no key in the room's own collision under it
  local base = rawget(coll, "hmBase")
  while type(base) == "table" do base.keyed = false; base = rawget(base, "hmBase") end
  if f.triggerList and coll.triggerList then f.triggerList = coll:triggerList() end
  return true
end

-- ---- natives -------------------------------------------------------------------------------------
function M.heal(scripts)
  local shop = scripts.shop
  for _, m in ipairs(shop and shop.st and shop.st.party or {}) do
    if m.max then m.hp = m.max; m.status = nil end
  end
  if shop and shop.save then pcall(shop.save, shop) end
  M.stats.heals = M.stats.heals + 1
end

-- story56: native 216 (1) = 0x801C857C: for each of the 6 party members that holds a POKeMON (0x80123FBC: field
-- 0x6E), member statuses 3 and 4 are cleared when set (0x80121ADC test, 0x80121B4C clear). The status table
-- 0x8035BBA8 (0x14 a row): 3 and 4 share message 0x76D3, sleep is 8 - 3 = poison, 4 = bad poison. Nothing else
-- (no HP, no PP, no save: the ROM writes nothing). Called by M2_windmill_1F fn 12, M3_houseC_1F fn 9, M4_labo_B1 fn 8.
M.POISON = { psn = true, tox = true } -- story56
function M.curePoison(scripts) -- story56
  local shop = scripts.shop -- story56
  local n = 0 -- story56
  for _, m in ipairs(shop and shop.st and shop.st.party or {}) do -- story56
    if m and m.status and M.POISON[m.status] then m.status = nil; m.toxic = nil; n = n + 1 end -- story56
  end -- story56
  M.stats.poisonCures = (M.stats.poisonCures or 0) + n -- story56
  return n -- story56
end -- story56

-- the three choices of window 0x43 (their messages from the cache)
function M.menuOptions(f)
  local W = require("src.colosseum.field.GameWindows").get(f)
  local opts = {}
  if W then
    for _, el in ipairs(W:choices(M.MENU_WINDOW)) do
      local s = el.e.m and W:label(el.e.m)
      if s then opts[#opts + 1] = s end
    end
  end
  return opts
end

function M.install(scripts, t)
  local VM = require("src.colosseum.ScriptVM")
  local H = require("src.colosseum.ScriptNatives").HANDLED
  local function h(n, fn) t[n] = fn; H[n] = true end
  pcall(patchText)
  pcall(patchScripts, getmetatable(scripts) and getmetatable(scripts).__index or require("src.colosseum.field.FieldScripts"))
  local f = scripts.f
  local ok, names = pcall(function() return require("src.colosseum.field.FieldNames").get(f) end)
  if ok and names and names.player then M.playerName = names.player end
  scripts.objects21 = scripts.objects21 or {}
  local fl = M.floorOf(f, scripts.rec)
  M.mainOverride = fl and fl.sct and fl.sct.main or nil
  h(M.N.OBJECT, function(_, _, a)
    scripts.objects21[num(a[2])] = num(a[3]) ~= 0
    M.stats.objects = M.stats.objects + 1
    pcall(M.setObject, f, num(a[2]), num(a[3]) ~= 0)
    return 0
  end)
  h(M.N.HEAL, function(_, _, a)
    local k = num(a[2])
    if k == 0 and not (scripts.flags and scripts.flags:test(M.NO_HEAL_FLAG)) then M.heal(scripts) end
    if k == 1 and not (scripts.flags and scripts.flags:test(M.NO_HEAL_FLAG)) then M.curePoison(scripts) end -- story56: k = 1 (0x801C857C)
    return 0
  end)
  h(M.N.MENU3, function(vm, th, a)
    local ev = f and f.events
    local opts = M.menuOptions(f)
    if not ev or #opts == 0 then return 0 end
    ev.choiceBox = { sel = 1, opts = opts, cb = function(pick) if vm == scripts.vm then vm:resume(th, pick) end end }
    M.stats.menus = M.stats.menus + 1
    return VM.block(th, "menu43")
  end)
  local oldFloor = t[M.N.FLOOR]
  h(M.N.FLOOR, function(vm, th, a, recv)
    if scripts.leavingTo then return scripts.leavingTo end
    return oldFloor and oldFloor(vm, th, a, recv) or 0
  end)
  h(M.N.LOSE_TO, function(_, _, a)
    scripts.loseTo21 = { floor = num(a[2]), entry = num(a[3]), k = num(a[4]) }
    return 0
  end)
end

return M
