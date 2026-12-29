-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD ROUND 20 (STORY): the field natives the story hits from story value 330 on
-- (installed by Xd6Field `-- xd20`). Meanings read from start.dol's handlers
-- (docs/xd/FORMATS.md "Round 20"); RECONSTRUCTED where marked. No love.* in the pure parts.
--
--   43.47 ()   0x801C2268 -> 0x80151304: no argument (the scripts' "push 3" before it is
--              the left side of an == after it). The player controller's state (+0x94C:
--              0x65 / 0x68 / 0x69) picks a u16 flag at 0x804479F0 + 0x24 / 0x44 / 0x64 and
--              answers 1 / 2 / 3 when its bit 0 is set, else 0. The scripts test == 3
--              (D1_labo_B1's hero_main starts LOVRINA's battle on "in the rectangle and
--              43.47 == 3") or != 0 (a trap corridor's door shut). RECONSTRUCTED: the walking
--              player = 3 (the states' meaning is not read).
--   43.64 ()   0x801C265C -> 0x8014BFA8: the party slots 0x8028AF60(i) that hold a
--              POKeMON for which 0x8028B9B8 is true (counted over 0x8028AF58's count) -
--              RECONSTRUCTED as the party's non-egg members.
--   38.16 ()   0x801C05E0 -> 0x80125AE4 -> 0x801262FC: the current floor's id
--              (the floor object at -0x4CD0(r13) -> 0x80127434).
--   38.21 (a, floor, c)  0x801C0644: a -> the floor-change controller's +0x95A (u16),
--              c -> +0x95C (byte) (0x80152938 / 0x80152928) - the object whose +0x94C state
--              43.47 reads. D1_labo_B1's trap corridor sets (9, here, 3) before its trainer
--              battle and (138, here, 2) after: kept in the game state (st.restart20),
--              The battle end 0x801F0D9C reads them back: when the player's side did not win
--              (0x801F2434: result 2 / 3 against the side) and +0x95A is not 0, the game
--              restarts on floor +0x95A at entry +0x95C (0x80120D24 / 0x80126348). So 38.21 =
--              (floor, -, entry): the RESTART SPOT after a lost battle (the scripts set it
--              before a story trainer and put it back after: 138 / 2). Applied here to the
--              trainer battles of 35.73 mode 6 (their scripts have no loss path): the talk ends
--              and the floor changes to the spot (M.whiteout). 42.16 battles keep their
--              scripts' own 42.18 loss path (0x801F16B8's battle test is not read).
--   35.60 (h)  0x801C48D8 -> 0x80298D58: the "!" over a character: its position + h in y
--              (0x8029DD74, +0xC), shown (0x8029DEC0), sound 0x5A2 (0x80183744), then the
--              mark 0x802A00CC(obj, 7). The mark is field_common's `bikkuri00` model; shown
--              EMOTE_T seconds with its first clip (RECONSTRUCTED: the mark's own timing loop
--              after 0x80298DE4 is not read). Trainers do it before their line (talk_113 /
--              talk_108 in D1: 35.88, 35.60(53), then 35.73 mode 6).
--   35.88 ()   0x801C5600 -> 0x8029B6C4: the character's +0x155 = 1, answers 1 (0 when
--              the character is missing) - kept as a flag on the actor (meaning not read).
--   35.40 / 35.41 (bits)  0x801C449C / 0x801C44B8 -> 0x8029762C (or) / 0x8029761C (and-not) on
--              the character's +0x10 word: kept per actor (a.word20); the bits' meanings (2 / 16 /
--              32 in the scripts) are not read.
--   WALK NET, round 20: round 10's net placed a held walker AT its target; scenes that loop
--              "until the walker is inside a rectangle on its way" (D1_labo_B1's
--              move_110_research2_m: 35.36 then 35.25 + 0.18 until inside) never ended - the
--              walker jumped past the rectangle. A held walker now WALKS ON through what holds
--              it (straight to its target at GHOST_SPEED, no collision), so every rectangle on
--              its line is crossed (RECONSTRUCTED; the game's held-walker rule 0x801858C4 is
--              Colosseum's Stall63, not read on XD). The same for FieldCutscene's wall hold
--              (C.STALL: placed at the target after 1 s): an XD walker held by a wall for half
--              of that walks on with the walls off for the rest of that walk (M.unwall).
--   35.48 (x, y, z, speed) / 35.68 (vector, speed)  0x801C4664 / 0x801C46AC -> 0x8029BFE8: turn
--              to face that point (the flat vector from the character, atan2; the speed is the
--              turn's - the port's turn rate stands).
--   38.39 ()   0x801C10D4: floor 0x3A6 (0x80125BC4 / 0x80125D58) - the PURIFY CHAMBER's module
--              (Xd20Chamber); the script waits until it is left. Field steps (7.0 units, as
--              Xd7Heart) feed the chamber's SETS (Xd20Chamber.step).
--   35.54 (n)  0x801C47B8 -> 0x802A3AA0: a PATH of n points on the character (n x 12 bytes at
--              +0x78, the count at +0x74); 35.55 (x, y, z) / 35.69 (vector) (0x802A39FC) add a
--              point; 35.56 (run) (0x802A388C) walks it (FieldCutscene's a.path; 35.39 waits for
--              it). M5_labo_1F's daidanen walks DR. KRANE's helper round the room this way.
--   40.59 (name, array, n, x, y, cursor, n, 1)  0x801C3774: a MENU WINDOW of n message ids from
--              the script's array ("WIN_OPEN_AUTO_CLOSE"; the pick 0-based, B = the last row):
--              M5_labo_1F's relivedanc_explanation loops on it (an answer of 0 for ever repeated
--              "In total, there are nine SETS"). Drawn as the field's choice box (the window's own
--              art / place x, y not ported).
--   35.70 (file)  0x801C4A9C: when the character has no such model yet (0x8029E360), its model
--              becomes file (file id << 16: people_archive's `mage_0100` = 0x1AE6 ...) through
--              0x8011E740. Kept per row (s.model20) and applied after each placing: the field
--              character row whose `file` is that id gives the model (Field:character / modelRec).
--   35.76 ()   0x801C54E8: the character's facing (a float, degrees: its rotation's y through
--              0x80105AEC / 0x800F7BB8); 35.79 (angle, speed) (0x8029C108) turns to that facing.
--              The talks keep 35.76 and turn back with 35.79 after the talk.
--   33.51 ()   0x801BF950 -> 0x80197F3C: the camera's eye as a vector (the scenes keep it and put
--              the camera back with 33.23); here the script camera's eye, else the field camera's.
--   60.x  the POKeSPOTS (class 60 -> 0x801B8500, not read further): 60.19 (spot) the POKe SNACKS
--              lying there (esaba_A's e1_food_set: > 0 -> story 450), 60.16 (spot) puts snacks
--              (esa_set, after the TV crew's snacks: flag 1404), 60.17 (spot) the wild POKeMON there
--              (413 / 414 = the story's SUDOWOODO / MUNCHLAX scenes, else a wild one), 60.20 (spot, k)
--              a state. RECONSTRUCTED: 60.16 puts every POKe SNACK of the bag (item SNACK_ITEM), no wild
--              POKeMON comes by itself (60.17 = 0; the story's own scenes call theirs), 60.20 = 0.
--   43.28 (item)  0x801C1EA4 -> 0x801C829C: read as the bag's count of the item (the scripts give the
--              POKe SNACKS when 43.28 (511) is 0); RECONSTRUCTED from that use.
--   38.19 ()   0x801C061C -> 0x801204C0: the word at 0x80446F2C + 4 = the floor being entered next:
--              the rooms' postprocess compare it with 910 (the WORLD MAP's floor) and with their
--              neighbours (M2_out: 108 -> story 481). Kept at the floor change: the target room's id,
--              910 when the change comes from the world map (the port's map is a screen, not a floor).

local M = {}
M.stats = { calls = {} }

local function VM() return require("src.xd.XdScriptVM") end
local function num(v) if v and type(v.v) == "number" then return v.v end return 0 end
local function A(n, k) return num(n.top(k)) end

-- 43.64 (pure): the party members that are a POKeMON (no egg)
function M.partyCount(party)
  local c = 0
  for i, m in ipairs(party or {}) do if i <= 6 and m and m.species and not m.egg then c = c + 1 end end
  return c
end

M.EMOTE_T = 1.0
M.EMOTE_SOUND = 0x5A2
M.EMOTE_MODEL = "bikkuri00"

-- the "!" mark over an actor (35.60)
function M.emote(s, a, h)
  local f = s.f
  if not (a and f) then return false end
  pcall(function() require("src.xd.Xd19Audio").play(f.cache, M.EMOTE_SOUND) end)
  if not (f.modelRec and f.props and f.props.list) then return false end
  local rec = f:modelRec(M.EMOTE_MODEL, "field_common")
  if not rec then return false end
  local A = require("src.colosseum.field.FieldActor")
  local ok, m = pcall(A.model, f, rec)
  if not (ok and m and m.mesh) then return false end
  local e = A.new(m, nil, a.x, (a.y or 0) + (h or 0), a.z, f.camYaw and math.deg(f.camYaw) or 0)
  local c = A.clip(m, 1)
  if c then e.clip, e.clipIx, e.frame = c, 1, 0 else e.clip, e.frame = false, 0 end
  e.bb4 = true -- xdcut4: a flat card - faces the camera it is drawn with (XdCut3's FieldActor.draw hook)
  f.props.list[#f.props.list + 1] = e
  s.emotes20 = s.emotes20 or {}
  s.emotes20[#s.emotes20 + 1] = { a = e, t = M.EMOTE_T }
  M.count(s, "emote")
  return true
end

-- a scripted walker a wall holds (FieldCutscene's stallT) walks on with the walls off for
-- this walk; put back when the walk ends or changes
function M.unwall(s, a)
  if not a then return end
  if a.noWalls20 and a.move ~= a.noWalls20 then a.noWalls, a.noWalls20 = nil, nil end
  local C = require("src.colosseum.field.FieldCutscene")
  if a.move and not a.noWalls and (a.stallT or 0) > (C.STALL or 1) * 0.5 then
    a.noWalls, a.noWalls20, a.stallT = true, a.move, 0
    M.count(s, "unwall")
    if s.log then s:log(("xd20 walk: %s held by a wall in %s - walks on through"):format(tostring(a.row or "the player"), tostring(s.rec and s.rec.archive))) end
  end
end

M.MAP_FLOOR = 910
M.STEP_UNITS = 7.0
function M.chamberSteps(s)
  local f = s.f
  local p = f and f.player
  if not p or f.battle then s.last20 = nil; return end
  local q = s.last20
  if q and q.rec == f.rec then
    s.walk20 = (s.walk20 or 0) + math.sqrt((p.x - q.x) ^ 2 + (p.z - q.z) ^ 2)
    local n = math.floor(s.walk20 / M.STEP_UNITS)
    if n > 0 and s.state and s.state.chamber20 then
      s.walk20 = s.walk20 - n * M.STEP_UNITS
      local C = require("src.xd.Xd20Chamber")
      s.eff20 = s.eff20 or C.effFor(f)
      C.step(s.state, s.eff20, n)
    elseif n > 0 then s.walk20 = s.walk20 - n * M.STEP_UNITS end
  end
  s.last20 = { x = p.x, z = p.z, rec = f.rec }
end

function M.tick(s, dt)
  local f = s.f
  pcall(M.chamberSteps, s)
  if f then
    pcall(M.unwall, s, f.player)
    for _, a in ipairs(f.npcs or {}) do pcall(M.unwall, s, a) end
  end
  local list = s.emotes20
  if not list then return end
  local props = s.f and s.f.props and s.f.props.list or {}
  for i = #list, 1, -1 do
    local e = list[i]
    e.t = e.t - (dt or 0)
    if e.t <= 0 then
      for k = #props, 1, -1 do if props[k] == e.a then table.remove(props, k) end end
      table.remove(list, i)
    end
  end
end

-- the restart after a lost trainer battle (0x801F0D9C): the floor change to the spot; false
-- when no spot is set (the port's round-6 heal stands alone then)
-- xd20 (r21 XD-STORY): the spot defaults to the new game's (0x801CE9A4 sets floor 0x8A = 138, the HQ LAB, entry 2:
-- the field never has none); before the floor change 0x801F0D18 takes the money (the party's highest level x 16,
-- 0x8014C870 on field 0x0C) and heals the party (0x801CF3A4); after it the common script's fade_in (function 8).
M.DEFAULT_SPOT = { a = 138, mode = 2 }
-- (pure) the money a whiteout takes
function M.whiteoutLoss(party)
  local top = 0
  for _, m in ipairs(party or {}) do if (m.level or 0) > top then top = m.level end end
  return (top * 16) % 4096
end
function M.whiteout(s, th)
  local r = s.state and s.state.restart20
  if not (r and r.a and r.a ~= 0) then r = M.DEFAULT_SPOT end
  M.count(s, "whiteout")
  local st = s.state
  if st then
    local loss = M.whiteoutLoss(st.party)
    st.money = math.max(0, (st.money or 0) - loss)
    for _, m in ipairs(st.party or {}) do if m.max then m.hp = m.max; m.status = nil end end
    st.dirty = true
    s:log(("xd20 whiteout: lost - $%d taken, the party healed"):format(loss))
  end
  s:log(("xd20 whiteout: lost - restart on floor %d entry %d"):format(r.a, r.mode or 0))
  if th then th.done = true end
  s.floorAsked = true
  pcall(s.floorChange, s, r.a, r.mode or 0)
  return true
end

M.GHOST_SPEED = 30
-- the walk net's ghost walk (pure apart from the actor table): true when it ended at the target
function M.ghostStep(a, dt)
  local g, mv = a and a.ghost20, a and a.move
  if not g then return false end
  if mv ~= g.mv then a.ghost20 = nil; return false end
  local dx, dz = mv.x - a.x, mv.z - a.z
  local d = math.sqrt(dx * dx + dz * dz)
  local step = M.GHOST_SPEED * (dt or 0)
  if d <= step or d < 0.05 then
    a.x, a.z = mv.x, mv.z
    if mv.y then a.y = mv.y end
    a.move, a.ghost20, a.net10 = nil, nil, nil
    return true
  end
  a.x, a.z = a.x + dx / d * step, a.z + dz / d * step
  a.facing = math.deg(math.atan2(dx, dz))
  return false
end

-- the field character row whose disc file id is fid (pure over the index)
function M.charByFile(characters, fid, row1)
  for id, row in pairs(characters or {}) do if type(row) == "table" and row.file == fid then return id, row end end
  -- xdplay3: XD's own character row 1 (file 0x16C8 mana_0100 on the USA disc) is not in characters: XdImport puts
  -- the hero's copy at row 1 for the Colosseum field and keeps XD's row 1 as index.xdRow1 (pass it as row1)
  if os.getenv("XDPLAY3") ~= "0" and type(row1) == "table" and row1.file == fid then return "xdRow1", row1 end
  return nil
end

-- 35.70's models on the placed actors
function M.applyModels(s)
  local f = s.f
  if not (f and s.model20 and f.modelRec) then return end
  local A = require("src.colosseum.field.FieldActor")
  for _, a in ipairs(f.npcs or {}) do
    local name = a.row and s.model20[a.row]
    if name and not (a.m and a.m.rec and a.m.rec.name == name) then
      local rec = f:modelRec(name, "people_archive")
      local ok, m = pcall(A.model, f, rec)
      if rec and ok and m and m.mesh then
        a.m, a.clip, a.clipIx, a.role = m, nil, nil, nil
        pcall(function() a:setRole("idle") end)
        M.count(s, "model")
      end
    end
  end
end

-- the PURIFY CHAMBER (38.39) is the story's: a menu stub patched later into the running VM ("not ported") is
-- replaced (checked each frame: the menus' patch may come after the room load)
function M.keepChamber(s)
  local vm = s.vm
  if not (vm and type(vm.natives) == "table") then return end
  if not (s.chamber20fn and s.chamber20vm == vm) then
    local mine = {}
    M.natives(s, mine)
    s.chamber20fn, s.chamber20vm = mine[38][39], vm
  end
  vm.natives[38] = vm.natives[38] or {}
  if vm.natives[38][39] ~= s.chamber20fn then vm.natives[38][39] = s.chamber20fn end
end

M.SNACK_ITEM = 511 -- the POKe SNACK: esaba_A e1_food_get gives 43.27 (511, 10) after 43.28 (511)
function M.spot(st, k)
  st.spots20 = st.spots20 or {}
  st.spots20[k] = st.spots20[k] or { snacks = 0 }
  return st.spots20[k]
end
-- 60.16 (pure): the bag's snacks onto the spot
function M.putSnacks(st, k)
  local sp = M.spot(st, k)
  local n = st.items and st.items[M.SNACK_ITEM] or 0
  if n <= 0 then return 0 end
  sp.snacks = sp.snacks + n
  st.items[M.SNACK_ITEM] = nil
  st.dirty = true
  return n
end

-- THE WORLD MAP ON THE FIRST ROOM. XdFieldScripts.loadRoom puts XD's map screen on the field's map rows
-- only when the field's events exist; after a CONTINUE the first room loads before them, so a map row there
-- opened Colosseum's list stand-in (a continued save standing in a room with a map exit). Installed here
-- once the events exist; plus 38.19's mark (a floor change from the map = floor 910).
function M.hookMap(s)
  local ev = s.f and s.f.events
  if not ev or ev._xd20map then return end
  if not ev._xdMap then
    ev._xdMap = true
    local oldOpen = ev.openMap
    local f = s.f
    ev.openMap = function(e)
      local ok = require("src.xd.XdWorldMap").open(f)
      if not ok and oldOpen then return oldOpen(e) end
    end
  end
  ev._xd20map = true
  local oOpen = ev.openMap
  ev.openMap = function(e, ...) s.mapOpened20 = true; return oOpen(e, ...) end
end

function M.count(s, key) M.stats.calls[key] = (M.stats.calls[key] or 0) + 1 end

function M.natives(s, nat)
  local function cls(c) nat[c] = nat[c] or {}; return nat[c] end
  cls(43)[47] = function() M.count(s, "43.47"); return 3 end
  cls(43)[64] = function() M.count(s, "43.64"); return M.partyCount(s.state and s.state.party) end
  cls(38)[16] = function() M.count(s, "38.16"); local fl = s.rec and s.rec.field; return fl and fl.rid or 0 end
  cls(38)[19] = function() M.count(s, "38.19"); return s.next20 or 0 end
  cls(38)[18] = function() M.count(s, "38.18"); return s.prev20 or 0 end -- xd20 (r21): the floor the player came from
  local o73 = cls(35)[73]
  if o73 then
    cls(35)[73] = function(vm, th, n)
      local mode = A(n, 1)
      local r = o73(vm, th, n)
      if mode == 6 and r ~= VM().BLOCK and s.lastResult == 3 then
        if M.whiteout(s, th) then return VM().BLOCK end
      end
      return r
    end
  end
  cls(35)[40] = function(_, _, n) local a = s:actorOf(n.recv); if a then a.word20 = require("src.colosseum.field.Bits53").bor(a.word20 or 0, A(n, 1)) end; return 0 end
  cls(35)[41] = function(_, _, n) local a = s:actorOf(n.recv); if a then local B = require("src.colosseum.field.Bits53"); local w = a.word20 or 0; a.word20 = w - B.band(w, A(n, 1)) end; return 0 end
  local function facePoint(n, x, z)
    local a = s:actorOf(n.recv)
    if not a then return 0 end
    local dx, dz = x - a.x, z - a.z
    if dx * dx + dz * dz > 1e-4 then a.turnTo = math.deg(math.atan2(dx, dz)) end
    return 0
  end
  cls(35)[48] = function(_, _, n) M.count(s, "35.48"); return facePoint(n, A(n, 1), A(n, 3)) end
  cls(35)[68] = function(_, _, n)
    M.count(s, "35.68")
    local v = n.top(1)
    local p = v and type(v.v) == "table" and v.v or nil
    if not p then return 0 end
    return facePoint(n, p[1], p[3])
  end
  cls(38)[39] = function(_, th)
    M.count(s, "38.39")
    return s:wait(th, "menu", function(w)
      local ok = require("src.xd.Xd20Chamber").open(s, function() w.closed = true end)
      if not ok then w.closed = true; s:log("38.39: the PURIFY CHAMBER did not open") end
    end, function(w) return w.closed end)
  end
  cls(35)[54] = function(_, _, n) local a = s:actorOf(n.recv); if not a then return 0 end; a.path20 = { n = A(n, 1) }; return 1 end
  local function addPoint(n, x, y, z)
    local a = s:actorOf(n.recv)
    if not a then return 0 end
    a.path20 = a.path20 or { n = 99 }
    if #a.path20 >= (a.path20.n or 99) then return 0 end
    a.path20[#a.path20 + 1] = { x = x, y = y, z = z }
    return 1
  end
  cls(35)[55] = function(_, _, n) return addPoint(n, A(n, 1), A(n, 2), A(n, 3)) end
  cls(35)[69] = function(_, _, n)
    local v = n.top(1)
    local p = v and type(v.v) == "table" and v.v or nil
    if not p then return 0 end
    return addPoint(n, p[1], p[2], p[3])
  end
  cls(35)[56] = function(_, _, n)
    M.count(s, "path")
    local a = s:actorOf(n.recv)
    if not (a and a.path20 and #a.path20 > 0) then return 0 end
    local pts = {}
    for i, q in ipairs(a.path20) do pts[i] = q end
    a.move, a.path, a.pathIx, a.stallT = nil, pts, 1, 0
    a.speedK = A(n, 1) ~= 0 and 2 or 1
    a.path20 = nil
    return 1
  end
  cls(40)[59] = function(vm, th, n)
    M.count(s, "40.59")
    return s:wait(th, "menu", function(w)
      local ev = s.f and s.f.events
      local arr = n.top(2)
      local bytes = vm and vm.bytes13 or (s.vm and s.vm.bytes13)
      local ids = (arr and arr.t == 7) and require("src.xd.Xd13Heal").array(bytes, arr.v) or {}
      if arr and arr.t == 7 and os.getenv("XDCUT16") ~= "0" then pcall(function() -- xdcut16: the runtime array (7.17 fills it first: M1_pc_B1 trade_pokemon's TRADE / INFO / EXIT showed "0 0 0")
        local A1 = require("src.xd.XdArr1")
        if not A1.ON then return end
        local t = A1.array(s, vm or s.vm, arr.v)
        local rt = {}
        for i = 0, 15 do local v = t[i]; if type(v) == "number" and v ~= 0 then rt[i + 1] = math.floor(v) elseif i >= #ids then break else rt[i + 1] = ids[i + 1] end end
        if next(rt) and rt[1] then ids = rt end
      end) end
      local count = math.max(0, math.min(A(n, 3), #ids))
      local opts = {}
      for i = 1, count do
        local t = s:text(ids[i]) or ""
        opts[i] = (t:gsub("\1.", ""):gsub("\n.*", ""))
        if opts[i] == "" then opts[i] = tostring(ids[i]) end
      end
      if not ev or #opts == 0 then w.result = 0; w.closed = true; return end
      local sel = math.max(1, math.min(#opts, A(n, 6) + 1))
      ev.choiceBox = { sel = sel, opts = opts, cb = function(pick) w.result = pick or (#opts - 1); w.closed = true end }
    end, function(w) return w.closed end)
  end
  cls(35)[70] = function(_, _, n)
    M.count(s, "35.70")
    local _, kind, row = s:actorOf(n.recv)
    local fid = math.floor(A(n, 1) / 65536)
    local chars = s.f and s.f.index and s.f.index.characters
    local _, crow = M.charByFile(chars, fid, s.f and s.f.index and s.f.index.xdRow1) -- xdplay3: + XD's row 1
    if kind == "row" and row and crow and crow.name then
      s.model20 = s.model20 or {}
      s.model20[row] = crow.name
      pcall(M.applyModels, s)
    end
    return 0
  end
  cls(35)[76] = function(_, _, n) local a = s:actorOf(n.recv); return a and (a.facing or 0) or 0 end
  cls(35)[79] = function(_, _, n) local a = s:actorOf(n.recv); if a then a.turnTo = A(n, 1) end; return 0 end
  cls(33)[51] = function()
    local c = s.cut and s.cut.cam
    local p = c and c.pos
    if not p then
      local f = s.f or {}
      local tgt = f.camTarget or { 0, 0, 0 }
      local cp, d = math.cos(f.camPitch or 0.8), f.camDistEff or f.camDist or 100
      p = { tgt[1] + math.sin(f.camYaw or 0) * cp * d, tgt[2] + math.sin(f.camPitch or 0.8) * d, tgt[3] + math.cos(f.camYaw or 0) * cp * d }
    end
    return VM().V(require("src.xd.XdScriptCode").T.VECTOR, { p[1], p[2], p[3] })
  end
  cls(43)[28] = function(_, _, n) M.count(s, "43.28"); local it = s.state and s.state.items; return it and it[A(n, 1)] or 0 end
  local SP = require("src.xd.Xd35Spot") -- xd35s: the POKe SPOTs from code (60.16 .. 60.20)
  cls(60)[16] = function(_, _, n) M.count(s, "60.16"); return s.state and SP.putSnacks(s.state, A(n, 1)) or 0 end -- xd35s
  cls(60)[19] = function(_, _, n) M.count(s, "60.19"); return s.state and SP.spot(s.state, A(n, 1)).snacks or 0 end
  cls(60)[17] = function(_, _, n) M.count(s, "60.17"); return s.state and SP.spot(s.state, A(n, 1)).species or 0 end -- xd35s
  cls(60)[18] = function(_, _, n) M.count(s, "60.18"); if s.state then SP.setSnacks(SP.spot(s.state, A(n, 1)), A(n, 2)); s.state.dirty = true end; return 0 end -- xd35s
  cls(60)[20] = function(_, _, n) M.count(s, "60.20"); local sp = s.state and SP.spot(s.state, A(n, 1)); if not (sp and sp.species ~= 0) then return 0 end; return SP.shiny(sp.pid or 0, s.state.trainerId or 0) end -- xd35s
  do local o45 = cls(45)[19]; cls(45)[19] = function(vm, th, n) if s.rec and s.rec.archive and SP.ROOMS[s.rec.archive] then M.count(s, "45.19"); pcall(SP.tray, s, A(n, 2), A(n, 1)); return 0 end; return o45 and o45(vm, th, n) or 0 end end -- xd41s: a POKe SPOT room's 45.19 = the tray's clip (snack count, Xd35Spot.tray); xd42s: + the handle (arg 1, the room set)
  cls(35)[60] = function(_, _, n) M.count(s, "35.60"); local a = s:actorOf(n.recv); pcall(M.emote, s, a, A(n, 1)); return 0 end
  cls(35)[88] = function(_, _, n) M.count(s, "35.88"); local a = s:actorOf(n.recv); if not a then return 0 end; a.ready20 = true; return 1 end
  cls(38)[21] = function(_, _, n)
    M.count(s, "38.21")
    if s.state then s.state.restart20 = { a = A(n, 1), floor = A(n, 2), mode = A(n, 3) }; s.state.dirty = true end
    return 0
  end
end

function M.install(XS)
  if XS._xd20 then return end
  XS._xd20 = true
  local oNat = XS.natives
  XS.natives = function(s)
    local nat = oNat(s)
    pcall(M.natives, s, nat)
    return nat
  end
  local oUpd = XS.update
  XS.update = function(s, dt)
    pcall(M.keepChamber, s)
    pcall(M.hookMap, s)
    pcall(M.tick, s, dt)
    return oUpd(s, dt)
  end
  local X10 = require("src.xd.Xd10Field")
  if not X10._xd20 then
    X10._xd20 = true
    local oWS = X10.walkStep
    X10.walkStep = function(s, a, dt)
      if a and a.ghost20 then
        local done = M.ghostStep(a, dt)
        if done then pcall(function() a.role = nil; a:setRole("idle") end) end
        return done
      end
      local mv = a and a.move
      local n = a and a.net10
      if mv and n and n.mv == mv and n.t + (dt or 0) >= X10.WALK_STALL then
        local d = math.sqrt((mv.x - a.x) ^ 2 + (mv.z - a.z) ^ 2)
        if d >= n.best - 0.5 then -- held: walk on through
          a.ghost20 = { mv = mv }
          M.count(s, "ghost")
          if s.log then s:log(("xd20 walk net: %s held %.1f s in %s - walks on through to %.1f,%.1f"):format(tostring(a.row or "the player"), X10.WALK_STALL, tostring(s.rec and s.rec.archive), mv.x, mv.z)) end
          return false
        end
      end
      return oWS(s, a, dt)
    end
  end
  local oLoad = XS.loadRoom
  XS.loadRoom = function(s, rec)
    s.emotes20, s.model20 = nil, nil
    -- xd20 (r21): 38.18 = the floor the player came from (0x80446F2C + 0; 38.19 reads + 4): the old floor, or the
    -- world map's (910) after a map trip - M1_out's ev_return_m1 waits for 38.18 == 35 (out of the PRE GYM)
    s.prev20 = s.mapOpened20 and M.MAP_FLOOR or (s.rec and s.rec.field and s.rec.field.rid) or 0
    if s.log then pcall(s.log, s, ("xd20 floor %s -> %s (38.18 = %s)"):format(tostring(s.rec and s.rec.archive), tostring(rec and rec.archive), tostring(s.prev20))) end
    s.next20 = s.mapOpened20 and M.MAP_FLOOR or (rec and rec.field and rec.field.rid) or 0 -- 38.19 in the old room's postprocess
    s.mapOpened20 = nil
    local f = s.f
    if f and not f._xd20place then -- 35.70's models survive a re-placing of the rows
      f._xd20place = true
      local oPlace = f.placeNpcs
      f.placeNpcs = function(ff, ...)
        local r = oPlace(ff, ...)
        if ff.scripts then pcall(M.applyModels, ff.scripts) end
        return r
      end
    end
    local r = oLoad(s, rec)
    -- the PURIFY CHAMBER (38.39) is the story's: a later menu stub on the running VM ("not ported") is replaced
    pcall(M.keepChamber, s)
    pcall(M.hookMap, s)
    return r
  end
end

return M
