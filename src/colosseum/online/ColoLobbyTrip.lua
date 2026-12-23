-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- LINK > GO TO THE LOBBY: AN ONLINE-ONLY TRIP TO PYRITE COLOSSEUM'S COUNTER
-- (online round 5).
--
-- The link counter (ColoLobby) is in Pyrite Colosseum's hall (M2_enter_1F),
-- which the story only opens a few hours in. The trip takes any player there
-- and back without moving the story:
--
--   go     remembers where Wes stands (room, spot, facing) and the story
--          flags, then warps to the hall with the field's own warp (the fade)
--   in the hall: the room runs as always (the receptionist, the other
--          players there: presence keys on the room), the counter works; the
--          field state still saves (a trade made there is kept) but always
--          as if Wes were still where he left: the pre-trip story flags and
--          the pre-trip room go into the save file (FieldShop:save wrapped
--          per instance)
--   back   LINK > LEAVE THE LOBBY, or any door out of the hall: the story
--          flags are put back BEFORE the return room's setup runs (Field
--          :loadRoom wrapped per instance), then Wes stands where he was
--
-- RECONSTRUCTED: the game has no such trip (its Battle Mode is a separate
-- menu, not a walk to the hall); the hall is the story's own room.
-- No game data in this file.

local T = {}

T.ROOM = "M2_enter_1F"
T.ENTRY = 1
T.stats = { trips = 0, returns = 0, saves = 0, redirected = 0 }

local function copy(v, depth)
  if type(v) ~= "table" or (depth or 0) > 12 then return v end
  local out = {}
  for k, x in pairs(v) do out[k] = copy(x, (depth or 0) + 1) end
  return out
end

function T.active(f) return f ~= nil and f._coloTrip ~= nil end

-- onlinebusy1: the link counter answers only after LINK > GO TO THE LOBBY (ColoLobby.tryTalk). A player
-- already standing in the hall chooses it too: no trip, the counter is the lobby's until LEAVE THE
-- LOBBY or the room changes (`_coloLobbyHere` = the room record it was chosen in)
function T.hereOffer(f)
  return f ~= nil and f.rec ~= nil and f.rec.archive == T.ROOM and not f._coloTrip and f._coloLobbyHere ~= f.rec
end
function T.enterHere(f)
  if not T.hereOffer(f) then return nil, "not in the hall" end
  f._coloLobbyHere = f.rec
  T.stats.here = (T.stats.here or 0) + 1
  return true
end
function T.inLobby(f)
  if T.active(f) then return true end
  return f ~= nil and f._coloLobbyHere ~= nil and f._coloLobbyHere == f.rec and f.rec.archive == T.ROOM
end

-- may the player go? (true | nil, why)
function T.offer(f)
  if not (f and f.rec and f.player and f.events) then return nil, "no field" end
  if f._coloTrip then return nil, "on a trip" end
  if f.rec.archive == T.ROOM then return nil, "already here" end
  if f.battle then return nil, "a battle" end
  if f._ev34 then return nil, "a ride" end
  local cut = f.scripts and f.scripts.cut
  if cut and cut.locked then return nil, "a scene" end
  if f.events.roomIndex and not f.events:roomIndex(T.ROOM) then return nil, "the hall is not in the cache" end
  return true
end

local function flagsOf(f)
  local fl = f.scripts and f.scripts.flags
  if not (fl and fl.dump) then return nil end
  local ok, d = pcall(fl.dump, fl)
  return ok and copy(d) or nil
end

function T.go(f, onDone)
  local ok, why = T.offer(f)
  if not ok then return nil, why end
  local p = f.player
  local trip = { from = f.rec.archive, ix = f.roomIx, x = p.x, y = p.y, z = p.z, facing = p.facing,
                 flags = flagsOf(f), onDone = onDone }
  f._coloTrip = trip
  -- the save keeps the story where it was (the pre-trip flags and room)
  local shop = f.scripts and f.scripts.shop
  if shop then
    trip.shop, trip.shopSave = shop, rawget(shop, "save")
    local base = shop.save
    shop.save = function(sh, ...)
      local s = sh.s
      local realFlags, realRec = s and s.flags, sh.f and sh.f.rec
      if s and realFlags and trip.flags then
        s.flags = setmetatable({ dump = function() return copy(trip.flags) end }, { __index = realFlags })
      end
      if sh.f then sh.f.rec = setmetatable({ archive = trip.from }, { __index = realRec }) end
      local okS, r = pcall(base, sh, ...)
      if s then s.flags = realFlags end
      if sh.f then sh.f.rec = realRec end
      T.stats.saves = T.stats.saves + 1
      return okS and r or false
    end
  end
  -- every room load while on the trip: the hall, or home
  trip.loadRoom = rawget(f, "loadRoom")
  local baseLoad = f.loadRoom
  f.loadRoom = function(self, i, entryIx)
    local rooms = self.rooms or {}
    local rec = #rooms > 0 and rooms[(i - 1) % #rooms + 1] or nil
    if not trip.returning and rec and rec.archive == T.ROOM then
      return baseLoad(self, i, entryIx)
    end
    -- leaving the hall (LEAVE THE LOBBY or a door): home, story flags first
    if not trip.returning then T.stats.redirected = T.stats.redirected + 1; T.stats.lastRedirect = rec and rec.archive end
    trip.returning = true
    local fl = self.scripts and self.scripts.flags
    if fl and fl.load and trip.flags then pcall(fl.load, fl, copy(trip.flags)) end
    local home = trip.ix
    if not (rooms[home] and rooms[home].archive == trip.from) and self.events and self.events.roomIndex then
      home = self.events:roomIndex(trip.from) or home
    end
    local r = baseLoad(self, home, 1)
    local pl = self.player
    if pl and self.rec and self.rec.archive == trip.from then
      pl.x, pl.y, pl.z, pl.facing = trip.x, trip.y, trip.z, trip.facing
      self.camTarget = { pl.x, pl.y + 9, pl.z }
    end
    T.finish(self)
    return r
  end
  f.events:startWarp({ k = "warp", to = T.ROOM, e = T.ENTRY, t = -1 })
  T.stats.trips = T.stats.trips + 1
  return trip
end

-- LINK > LEAVE THE LOBBY
function T.back(f)
  local trip = f and f._coloTrip
  if not trip and f and f._coloLobbyHere then f._coloLobbyHere = nil return true end -- (entered in place: just the counter back)
  if not trip then return nil, "not on a trip" end
  if f.events and f.events.phase then return nil, "busy" end
  trip.returning = true
  f.events:startWarp({ k = "warp", to = trip.from, e = 1, t = -1 })
  return true
end

-- the trip is over: the wraps come off (the class methods again)
function T.finish(f)
  local trip = f and f._coloTrip
  if not trip then return false end
  f.loadRoom = trip.loadRoom
  if trip.shop then trip.shop.save = trip.shopSave end
  f._coloTrip = nil
  T.stats.returns = T.stats.returns + 1
  if trip.onDone then pcall(trip.onDone, trip) end
  return true
end

return T
