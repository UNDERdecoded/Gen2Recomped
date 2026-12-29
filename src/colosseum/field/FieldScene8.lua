-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- MORE SCENE NATIVES (round 8): what the scenes of Pyrite, Agate and The
-- Under use beyond round 7's set (field/FieldCutscene), for
-- field/FieldScripts. Read from how the room scripts use them (FORMATS.md
-- "Scripts"); arguments after the native's number:
--
--   54 / 7           messages: the speaker (scope, id) goes to the text box
--                    for its name (field/FieldNames)
--   63 / 64 (s, id, bits)  character flag bits. Bit 0x20 SHOWS a row whatever
--                    its row / group visibility says: Pyrite's first scene
--                    sets it on a townsman (whose group the setup hides) before he
--                    talks and clears it behind a fade at the end (he is
--                    gone then); the raid's thugs get it before they walk in
--   65 (s, id)       back to the character's own behaviour (after a scene:
--                    follows a "bit 0x20 off" 22 times) - idle here
--   67 (s, id)       stop now: whatever move / clip runs ends, idle (before
--                    a placement or a new walk; after a talk ends)
--   165 (s, id, s2, id2, t)  turn to face character 2 (t seconds); 62 waits
--   181 (s, id, s2, id2 [, k])  look at character 2 (turns here)
--   177 (s, id, s2, id2, 1, 1)  face character 2 and keep it as the target of
--   232 (s, id)      walk up to that target (a trainer who spotted the player)
--   169 (s, id)      does the character see the player (in front, near)?
--   168 (s, id)      stop and reset before a placement (idle)
--   151 (s, id, on)  the character's collision with walls on / off (scripted
--                    walks respect walls while on)
--   125 (room, entry, k)  go to room id (matched rooms) at entry point (0-based)
--   217 (k)          a gift POKeMON (k = the gift table's row: not decoded, a
--                    placeholder party member); -1 when the party is full
--   223 ()           save (after a YES to "save?")
--   132 (code, value) the value the next message prints for control code
--                    `code` (0x4E a POKeMON: its name from the common text)
--   17 (item, fn)    using `item` here runs room function fn (the bag's USE)
--   137 (song, ms, v) / 95 (sound, ?) music fade / a sound (no audio yet:
--                    counted)
--   42 (s, file, 0, 0) / 46 (1)  play an event camera (the room archive's
--                    camera DAT: FieldEventCam) / wait for it
--   98 (913) / 153 (0) / 209 (engine fn) / 171 (on)  bookkeeping with no
--                    visible effect here (counted)
-- Doors / props (95-97): field/FieldProps.

local VM = require("src.colosseum.ScriptVM")
local H = require("src.colosseum.ScriptNatives").HANDLED

local S8 = {}

S8.SHOW_BIT = 0x20
-- r52: natives 63 / 64 are 0x8018C7C8 / 0x8018C69C (native table 0x802E1CE8 + 12 n): OR / AND-NOT the bits into
-- the character's flag word +0x24 (0x8018FBBC / 0x8018FBAC) - the word that holds the talk bits 0x10 look / 0x20 turn /
-- 0x40 turn back and the step's 0x100 walls / 0x200 floor / 0x400 characters. Bit 0x20 never showed a row; round 8 had
-- the two natives the wrong way round as well. false = round 8's reading.
S8.R52_POLARITY = true
S8.SIGHT, S8.SIGHT_DEG = 60, 30
S8.APPROACH_GAP = 6
S8.PARTY_MAX = 6
S8.SPECIES_TEXT = 1000 -- common text id of species n's name = 1000 + n (checked on the gift / story species)
S8.CODE_POKEMON = 0x4E
S8.QUIET = { 137, 95, 98, 153, 209, 171 }

local function num(v) return type(v) == "number" and v or 0 end
local function hasBit(v, b) return math.floor((v or 0) / b) % 2 == 1 end

-- install the round-8 natives into the table FieldScripts builds
function S8.install(scripts, t)
  local f = scripts.f
  local cut = scripts.cut
  local stats = { calls = {} }
  scripts.s8 = stats
  scripts.rowBits = scripts.rowBits or {}
  local function h(n, fn)
    t[n] = function(vm, th, a, recv)
      stats.calls[n] = (stats.calls[n] or 0) + 1
      return fn(vm, th, a, recv)
    end
    H[n] = true
  end
  local function log(line) scripts:log(line) end
  -- messages: the speaker for the name
  local msg54, msg7 = t[54], t[7]
  h(54, function(vm, th, a, recv)
    if f.events then f.events.speaker = { num(a[2]), num(a[3]) } end
    return msg54(vm, th, a, recv)
  end)
  h(7, function(vm, th, a, recv)
    if f.events then f.events.speaker = nil end
    return msg7(vm, th, a, recv)
  end)
  -- character flag bits (0x20: shown)
  local function bits(a, set)
    local who, kind, row = cut:who(a[2], a[3])
    local b = num(a[4])
    if who then who.cflags = who.cflags or 0 end
    if kind == "row" and row then
      local old = scripts.rowBits[row] or 0
      -- bit by bit (some calls name several bits: 0x700)
      local new = 0
      for k = 0, 15 do
        local m = 2 ^ k
        local on = hasBit(old, m)
        if hasBit(b, m) then on = set end
        if on then new = new + m end
      end
      scripts.rowBits[row] = new
      if hasBit(old, S8.SHOW_BIT) ~= hasBit(new, S8.SHOW_BIT) then scripts.visChanged = true end
    end
    return 0
  end
  h(64, function(_, _, a) return bits(a, S8.R52_POLARITY == false) end) -- r52: 64 = 0x8018C69C CLEARS (0x8018FBAC andc)
  h(63, function(_, _, a) return bits(a, S8.R52_POLARITY ~= false) end) -- r52: 63 = 0x8018C7C8 SETS (0x8018FBBC or)
  -- stand
  h(67, function(_, _, a)
    local who = cut:who(a[2], a[3])
    if who then cut:stand(who) end
    return 0
  end)
  h(65, function(_, _, a)
    local who = cut:who(a[2], a[3])
    if who and not cut:busyActor(who) and not (who.oneShot and not who.oneShotDone) then cut:stand(who) end
    return 0
  end)
  h(168, function(_, _, a)
    local who = cut:who(a[2], a[3])
    if who and who.ride9 then pcall(function() require("src.colosseum.models.Ride9").detach(who) end) end -- r49: 168 also ENDS A RIDE (0x80184470); this handler shadowed models/Ride9's, riders stayed on the UFO's joint (user bug: invisible at the next stop)
    if who then cut:stand(who) end
    return 0
  end)
  -- turns toward another character
  local function faceOther(a)
    local who = cut:who(a[2], a[3])
    local other = cut:who(a[4], a[5])
    if who and other and who ~= other then
      local dx, dz = other.x - who.x, other.z - who.z
      if dx * dx + dz * dz > 1e-4 then who.turnTo = math.deg(math.atan2(dx, dz)) end
    end
    return who, other
  end
  h(165, function(_, _, a) faceOther(a); return 0 end)
  h(181, function(_, _, a) faceOther(a); return 0 end)
  h(177, function(_, _, a)
    local who, other = faceOther(a)
    if who then who.approach = other end
    return 0
  end)
  h(232, function(_, _, a)
    local who = cut:who(a[2], a[3])
    local o = who and who.approach
    if who and o then
      local dx, dz = o.x - who.x, o.z - who.z
      local d = math.sqrt(dx * dx + dz * dz)
      local stop = (who.radius or 4) + (o.radius or 4) + S8.APPROACH_GAP
      if d > stop + 1 then
        who.path = nil
        who.move = { x = who.x + dx / d * (d - stop), y = who.y, z = who.z + dz / d * (d - stop) }
      end
    end
    return 0
  end)
  h(169, function(_, _, a)
    local who = cut:who(a[2], a[3])
    local p = f.player
    if not (who and p) or cut.locked then return 0 end
    local dx, dz = p.x - who.x, p.z - who.z
    local d = math.sqrt(dx * dx + dz * dz)
    if d > S8.SIGHT or math.abs(p.y - who.y) > 20 then return 0 end
    local bearing = math.deg(math.atan2(dx, dz))
    local diff = ((bearing - (who.facing or 0) + 180) % 360) - 180
    if math.abs(diff) > S8.SIGHT_DEG then return 0 end
    -- pt_c2: 0x80186284's last test - the sight line through the walls (0x8010F188; field/SightWall)
    local okW, wall = pcall(function() return require("src.colosseum.field.SightWall").blockedFor(f, who, p) end)
    if okW and wall then return 0 end
    return 1
  end)
  h(151, function(_, _, a)
    local who = cut:who(a[2], a[3])
    if who then who.noWalls = num(a[4]) == 0 end
    return 0
  end)
  -- a scripted room change
  h(125, function(_, _, a)
    local rid, entry = num(a[2]), num(a[3])
    local ev = f.events
    local target
    for _, rec in ipairs(f.rooms or {}) do
      if rec.field and rec.field.rid == rid and rec.name == rec.archive then target = rec; break end
    end
    if not (ev and target) then log(("room change to id %d: room not matched"):format(rid)); return 0 end
    cut.locked = false
    ev:startWarp({ k = "warp", to = target.archive, e = entry + 1, t = -1 })
    pcall(require("src.colosseum.field.Warp82").kill, f, "native 125") -- r82: the room's threads end with the room change (0x800FF58C), the caller too
    stats.roomChanges = (stats.roomChanges or 0) + 1
    return 0
  end)
  -- a gift POKeMON
  h(217, function(_, _, a)
    local shop = scripts.shop
    if not shop then return -1 end
    local party = shop.st.party
    if #party >= S8.PARTY_MAX then return -1 end
    party[#party + 1] = { name = ("GIFT %d"):format(num(a[2])), hp = 30, max = 30, gift = num(a[2]) }
    shop:save()
    return #party - 1
  end)
  h(223, function()
    local shop = scripts.shop
    if shop then shop:save() end
    if f.events then f.events:say({ "The game was saved." }, 1.5) end
    stats.saves = (stats.saves or 0) + 1
    return 0
  end)
  h(132, function(_, _, a)
    local code, v = num(a[2]), num(a[3])
    local ev = f.events
    if not ev then return 0 end
    ev.msgCodes = ev.msgCodes or {}
    local s = tostring(v)
    if code == S8.CODE_POKEMON and scripts.shop then
      local c = scripts.shop:common()
      local name = c and c[S8.SPECIES_TEXT + v]
      if type(name) == "string" and #name > 0 then s = name:gsub("[%z\1-\31]", "") end
    end
    if code == 0x2D and v > 0 and scripts.shop and scripts.shop.itemName then local okI, nm = pcall(scripts.shop.itemName, scripts.shop, v); if okI and type(nm) == "string" and #nm > 0 then s = nm end end -- r80: code 0x2D = an item's NAME (Phenac Stadium's prize line 23484 printed "a 306!")
    ev.msgCodes[code] = s
    return 0
  end)
  h(17, function(_, _, a)
    scripts.itemUse = scripts.itemUse or {}
    scripts.itemUse[num(a[2])] = num(a[3])
    return 0
  end)
  -- an event camera (the room archive's camera DATs: FieldEventCam)
  local EvCam = require("src.colosseum.field.FieldEventCam")
  h(42, function(_, _, a)
    if not EvCam.start(cut, num(a[3])) then log(("event camera %08x: not in the cache"):format(num(a[3]))) end
    return 0
  end)
  h(46, function(_, th)
    if EvCam.idle(cut) then return 0 end
    return cut:block(th, "event camera", function() return EvCam.idle(cut) end)
  end)
  for _, n in ipairs(S8.QUIET) do h(n, function() return 0 end) end
  -- doors / props (field/FieldProps)
  if f.props then f.props:natives(t, log) end
end

-- is row i shown by its flag bits (64 / 63: bit 0x20)?
function S8.shownByBits(scripts, i)
  if S8.R52_POLARITY ~= false then return false end -- r52: +0x24 bit 0x20 is the talk TURN bit (0x80189990), not "shown"; only native 50 shows a row
  local b = scripts.rowBits and scripts.rowBits[i]
  return b ~= nil and hasBit(b, S8.SHOW_BIT)
end

function S8.hudLine(scripts)
  local st = scripts.s8
  if not st then return "-" end
  local n, total = 0, 0
  for _, c in pairs(st.calls) do n = n + 1; total = total + c end
  return ("round-8 natives used %d (%d calls)  room changes %d  saves %d"):format(n, total, st.roomChanges or 0, st.saves or 0)
end

return S8
