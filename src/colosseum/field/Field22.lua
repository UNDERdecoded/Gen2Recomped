-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE LOST TRAINER BATTLE'S WARP (round 22), installed by field/FieldScripts
-- after round 21's natives. From start.dol (FORMATS.md "Transitions"):
--
--   * THE TRANSITION RECORD (0x80408378): +0 the floor left ("from"), +4 the
--     floor to load, +8 a pending byte, +0xC the ENTRY POINT (an index into
--     the room's entry list). A door's WARP (native 125: room, entry, k)
--     fills it with the entry; the restart place (state words 5 / 7 / 8)
--     fills +4 / +0 / +0xC - i.e. 5 = the floor, 7 = the floor "came from",
--     8 = the entry index. The new game sets 2 / 1 / 1 (the Outskirt Stand's
--     shop, as if come in from outside, entry 1); native 246 (floor, from,
--     entry) changes it later in the story.
--   * 161 (floor, from, entry) stores a ONE-SHOT override of that restart
--     place (+0x48 / +0x4C / +0x50, pending byte +0x51), set by the scripts
--     before a trainer battle.
--   * NATIVE 102 after its battle (0x8020DAD0): when the battle row's byte
--     +2 is set (338 of the 345 story-trainer rows) and the player has no
--     POKeMON left standing: flag 0xE05 (3589) is set, the money is halved,
--     the party is healed (0x801D0AFC), the next transition is the restart
--     place - 161's when pending (then cleared), else the state words - and
--     the common script's function 8 runs on arrival (a 0.5 s fade from
--     black). Flag 0xE05 (3589) is CLEARED on that path (native 79's
--     function). Won: flag 0x9B0 (2480, cleared when the battle starts) is
--     set and 161's override is dropped; the script carries on with 103.
--   * THE SNAGGED FLAG: a caught Shadow POKeMON sets its Shadow table row's
--     +0x12 flag (Shadow22Import; 0x801232E0 from the battle's snag).
-- The port: the blocked thread is not resumed (the floor is left), the
-- field's warp (fade out, load, fade in) goes to the room / entry.
-- RECONSTRUCTED: the order of the heal / money / warp within the frame;
-- the warp's sound (none).

local M = {}
M.N = { LOSE_TO = 161, RESTART = 246 }
M.LOST_FLAG = 3589 -- 0xE05, cleared by the whiteout
M.WON_FLAG = 2480 -- 0x9B0: cleared at 102's start, set when it is won
M.SAVE = "colosseum_field22.lua"
M.stats = { whiteouts = 0, overrides = 0, restarts = 0 }

local function num(v) return type(v) == "number" and v or 0 end

-- the restart place: { floor, from, entry } (in memory + a small file beside the save)
function M.restart(scripts)
  if scripts.restart22 then return scripts.restart22 end
  local r
  if love and love.filesystem and love.filesystem.getInfo and love.filesystem.getInfo(M.SAVE) then
    local ok, src = pcall(love.filesystem.read, M.SAVE)
    local chunk = ok and type(src) == "string" and loadstring(src)
    if chunk then
      setfenv(chunk, {})
      local ok2, doc = pcall(chunk)
      if ok2 and type(doc) == "table" and type(doc.floor) == "number" then r = { floor = doc.floor, from = doc.from, entry = doc.entry } end
    end
  end
  if r and type(r.floor) ~= "number" then r = nil end
  if not r then
    local d = require("src.colosseum.field.Field21").doc(scripts.f)
    local ng = d and d.newGame
    if ng then r = { floor = ng.floor, from = ng.entry, entry = ng.k8 or 0 } end
  end
  scripts.restart22 = r
  return r
end

-- the file beside the save: the restart place + where the save was made (room, position)
function M.writeFile(scripts)
  if not (love and love.filesystem) then return end
  local r = scripts.restart22 or {}
  local at = scripts.at22
  local s = ("return { floor = %s, from = %s, entry = %s"):format(tostring(r.floor), tostring(r.from), tostring(r.entry))
  if at then s = s .. (", at = { room = %q, x = %.3f, y = %.3f, z = %.3f, f = %.1f%s }"):format(at.room, at.x, at.y, at.z, at.f,
    (at.prev and (", prev = %d"):format(at.prev) or "") .. (at.entry and (", entry = %d"):format(at.entry) or "")) end -- cpcoopscene2: + the room it was entered from / the entry (native 94 / 180 after a continue)
  pcall(love.filesystem.write, M.SAVE, s .. " }\n")
end

function M.setRestart(scripts, floor, from, entry)
  scripts.restart22 = { floor = floor, from = from, entry = entry }
  M.writeFile(scripts)
  M.stats.restarts = M.stats.restarts + 1
end

-- CONTINUE: a saved game starts where it was saved (the room and spot the save
-- was made in; RECONSTRUCTED: the port keeps them beside its save, the game in its
-- own save block). Called by Field21.beforeStart when a save exists.
function M.continueAt(field, opts)
  if opts.room or not (love and love.filesystem and love.filesystem.getInfo and love.filesystem.getInfo(M.SAVE)) then return end
  local ok, src = pcall(love.filesystem.read, M.SAVE)
  local chunk = ok and type(src) == "string" and loadstring(src)
  if not chunk then return end
  setfenv(chunk, {})
  local ok2, doc = pcall(chunk)
  local at = ok2 and type(doc) == "table" and doc.at
  if type(at) ~= "table" or type(at.room) ~= "string" then return end
  for _, rec in ipairs(field.rooms or {}) do
    if rec.name == at.room and rec.archive == at.room then
      opts.room = at.room
      M.continued = at
      M.stats.continued = (M.stats.continued or 0) + 1
      return
    end
  end
end

-- a new game: no restart place carried over from an old file
function M.newGame()
  if love and love.filesystem and love.filesystem.getInfo and love.filesystem.getInfo(M.SAVE) then
    pcall(love.filesystem.remove, M.SAVE)
  end
end

local function battleRow(f, id)
  if f.b18rows22 == nil then
    local ok, d = pcall(f.cache.loadLua, f.cache, require("src.colosseum.BattleImport").PATH)
    f.b18rows22 = ok and type(d) == "table" and d.battles or false
  end
  return f.b18rows22 and f.b18rows22[id] or nil
end

local function roomOf(f, rid)
  for _, rec in ipairs(f.rooms or {}) do
    if rec.field and rec.field.rid == rid and rec.name == rec.archive then return rec end
  end
  return nil
end

-- FieldBattle18's lost-102 hook: true when the whiteout took over (the thread stays blocked)
function M.onLost(scripts, vm, th, id)
  local f = scripts.f
  local row = f and battleRow(f, id)
  if not (row and (row.style or 0) ~= 0) then
    scripts.loseTo22 = nil
    return false
  end
  local target = scripts.loseTo22 or M.restart(scripts)
  scripts.loseTo22 = nil
  local rec = target and roomOf(f, target.floor)
  local ev = f.events
  if not (rec and ev) then return false end
  if scripts.flags then scripts.flags:clear(M.LOST_FLAG) end
  local shop = scripts.shop
  if shop and shop.st then shop.st.money = math.floor((shop.st.money or 0) / 2) end
  require("src.colosseum.field.Field21").heal(scripts)
  -- cbfx14: a caller may pass a stand-in VM without :kill (harness stubs { resume = fn }); end the thread the way VM:kill does
  if vm and th then
    if type(vm.kill) == "function" then vm:kill(th, "whiteout") else th.state = "done"; th.why = "whiteout" end -- cbfx14
  end
  if scripts.cut then scripts.cut.locked = false end
  ev:startWarp({ k = "warp", to = rec.archive, e = (target.entry or 0) + 1, t = -1 })
  M.stats.whiteouts = M.stats.whiteouts + 1
  M.last = { battle = id, floor = target.floor, entry = target.entry, room = rec.archive }
  return true
end

function M.install(scripts, t)
  local H = require("src.colosseum.ScriptNatives").HANDLED
  local function h(n, fn) t[n] = fn; H[n] = true end
  h(M.N.LOSE_TO, function(_, _, a)
    scripts.loseTo22 = { floor = num(a[2]), from = num(a[3]), entry = num(a[4]) }
    scripts.loseTo21 = scripts.loseTo22
    M.stats.overrides = M.stats.overrides + 1
    return 0
  end)
  h(M.N.RESTART, function(_, _, a)
    M.setRestart(scripts, num(a[2]), num(a[3]), num(a[4]))
    return 0
  end)
  local B = require("src.colosseum.field.FieldBattle18")
  B.onLost = M.onLost
  B.onWon = function(s)
    s.loseTo22 = nil
    if s.flags then s.flags:set(M.WON_FLAG, 1) end
  end
  local old102 = t[102]
  h(102, function(vm, th, a, recv)
    if scripts.flags then scripts.flags:clear(M.WON_FLAG) end
    return old102 and old102(vm, th, a, recv) or 0
  end)
  pcall(M.patchSnag)
  -- a save remembers where it was made
  local shop = scripts.shop
  if shop and not shop._r22 then
    shop._r22 = true
    local save = shop.save
    shop.save = function(self, ...)
      local ok = save(self, ...)
      local f, p = scripts.f, scripts.f and scripts.f.player
      if ok and p and f.rec then
        M.restart(scripts)
        scripts.at22 = { room = f.rec.archive, x = p.x, y = p.y, z = p.z, f = p.facing or 0,
          prev = type(f.prevRid) == "number" and f.prevRid or nil, entry = type(f.entryIx) == "number" and f.entryIx or nil } -- cpcoopscene2: EntryKeep (field/SceneChain2)
        M.writeFile(scripts)
      end
      return ok
    end
  end
  -- continuing: the spot the save was made at (once, in that room)
  local at = M.continued
  local f = scripts.f
  if at and at.x and f and f.rec and f.rec.archive == at.room and f.player then -- gcsave3: an imported GameCube save has a room, no spot (the room's own entry)
    local p = f.player
    p.x, p.y, p.z, p.facing = at.x, at.y, at.z, at.f
    f._continueAt = at -- round 24: the room's spawn runs after this install (field/Warp24 keeps the spot)
    pcall(function() require("src.colosseum.field.SceneChain2").onContinue(f, at) end) -- cpcoopscene2: the room it was entered from / entry back (native 94 / 180); a scene-only spot = an origin arrival
    M.continued = nil
  end
end

-- the snagged flag (Shadow table +0x12) when a Shadow POKeMON is caught
function M.snagFlag(f, shadowId)
  if not (f and f.cache and shadowId) then return nil end
  if f.shadow22 == nil then
    local ok, d = pcall(f.cache.loadLua, f.cache, require("src.colosseum.Shadow22Import").PATH)
    f.shadow22 = ok and type(d) == "table" and d.flags or false
  end
  local r = f.shadow22 and f.shadow22[shadowId]
  return r and r.snag or nil
end

function M.patchSnag()
  local B19 = require("src.colosseum.battle.Battle19")
  if B19._r22 then return end
  B19._r22 = true
  local snagged = B19.snagged
  B19.snagged = function(self, m, item)
    local r = snagged(self, m, item)
    local f = self.f
    local id = M.snagFlag(f, m and m.shadowId)
    local flags = f and f.scripts and f.scripts.flags
    if id and flags then flags:set(id, 1); M.stats.snagFlags = (M.stats.snagFlags or 0) + 1 end
    return r
  end
end

return M
