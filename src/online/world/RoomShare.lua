-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- SISTER VERSIONS IN ONE WORLD (onlmods2, USER 2026-12-26: "games like silver
-- gold and crystal should be able to see other players since they share the
-- same maps, as well as heartgold and soul silver, and black and white").
--
-- A world used to admit only players whose whole MAP SET (MapSet.digest)
-- equals the host's, so Gold and Crystal (Crystal adds the Battle Tower ...)
-- never met.  Now the sister versions of one link family (CompatRules.FAMILY:
-- R/B/Y, G/S/C, R/S/E, FR/LG, D/P/Pt, HG/SS, B/W) share a world, and each MAP
-- decides for itself whether two players on it are on the same place:
--
--   * every position a current build sends names its map as "<id>~<sig>",
--     sig = a short digest of that map's own ground in the sender's data
--     (size, tileset, layout number: RoomShare.FIELDS) -- data-driven: the
--     same map in two versions has the same sig, a map one version changed
--     (Platinum's reworked routes, a BW version-exclusive area that shares
--     its zone id) has two different sigs, and a map only one version has
--     is an id the other never stands on;
--   * two positions are on the same map when the ids agree and the sigs
--     agree; a position without a sig (an older build, a Colosseum room, a
--     link-room lobby) matches its id alone, exactly as before;
--   * a player on a map the other's version lacks or changed is simply not
--     shown there (no ghost on an unknown floor); the world's PLAYERS list
--     still lists them, with the place their own game would name.
--
-- Older hosts compare the whole string: two current builds of the same
-- version (same sigs) still meet there; a current build and an older one
-- meet on a host that runs this file.  Admission (WorldHost.admission):
-- a different map set is let in only when both hellos say `roomShare`
-- (this build) and are of one family.  Pure; hub-safe; no game data.

local RoomShare = {}

RoomShare.VERSION = 1
RoomShare.SEP = "~"
RoomShare.SIG_LEN = 6
RoomShare.MAX_M = 48 -- WorldProtocol.cleanPos keeps map ids up to 48 bytes

local bit = bit or (pcall(require, "bit") and require("bit")) or nil

local function fnv(text, h)
  for i = 1, #text do
    h = bit.bxor(h, text:byte(i))
    local lo = bit.band(h, 0xFFFF)
    local hi = bit.rshift(h, 16) % 65536
    h = bit.tobit(lo * 403 + bit.lshift((hi * 403 + lo * 256) % 65536, 16))
  end
  return h
end

-- the fields that decide whether a player standing on (x, y) of this map is
-- on the same ground in another version: the map's size, its tileset and
-- its layout number (Gen 3 / 4 / 5).  NPCs, signs, scripts and music are
-- left out (Crystal's extra people do not make Goldenrod another town), and
-- so are single block edits (Crystal's mobile counter in the POKeMON CENTER
-- upstairs, a moved tree): measured on the user's own caches, Gold and
-- Crystal differ in the blocks of 58 maps, all with the same size and
-- tileset -- the same town to both players.  A map that was rebuilt (other
-- size / tileset / layout) is a different place.  FINE_FIELDS (blocks and
-- collision) are kept for RoomShare.compare's "minor" list.
RoomShare.FIELDS = { "width", "height", "tileset", "layout", "layoutId" }
RoomShare.FINE_FIELDS = { "blocks", "collisionCells", "behaviorCells", "border" }

local function piece(v)
  local t = type(v)
  if t == "number" or t == "boolean" then return tostring(v) end
  if t == "string" then return v end
  if t == "table" then
    local out = {}
    for i = 1, #v do
      local e = v[i]
      out[i] = type(e) == "table" and ("{" .. piece(e) .. "}") or tostring(e)
    end
    return table.concat(out, ",")
  end
  return ""
end

local sigCache = setmetatable({}, { __mode = "k" })
local fineCache = setmetatable({}, { __mode = "k" })

local function digestOf(def, fields)
  local h, any = bit.tobit(2166136261), false
  for _, k in ipairs(fields) do
    local v = def[k]
    if v ~= nil then
      any = true
      h = fnv(k .. "=" .. piece(v) .. ";", h)
    end
  end
  return any and ("%06x"):format((h % 4294967296) % 16777216) or false
end

-- the map's ground digest (6 hex digits), nil for a def with no layout fields
function RoomShare.sig(def)
  if type(def) ~= "table" or not bit then return nil end
  local hit = sigCache[def]
  if hit ~= nil then return hit or nil end
  local out = digestOf(def, RoomShare.FIELDS)
  sigCache[def] = out
  return out or nil
end

-- the blocks / collision digest (tools: which shared maps have small edits)
function RoomShare.fineSig(def)
  if type(def) ~= "table" or not bit then return nil end
  local hit = fineCache[def]
  if hit ~= nil then return hit or nil end
  local out = digestOf(def, RoomShare.FINE_FIELDS)
  fineCache[def] = out
  return out or nil
end

-- "<id>~<sig>" for the wire (the bare id when there is no sig or it would
-- not fit the protocol's 48 bytes)
function RoomShare.tag(id, def)
  id = id ~= nil and tostring(id) or nil
  if not id then return nil end
  local s = RoomShare.sig(def)
  if not s then return id end
  local m = id .. RoomShare.SEP .. s
  if #m > RoomShare.MAX_M then return id end
  return m
end

-- a wire map -> id, sig (sig nil when there is none)
function RoomShare.split(m)
  if type(m) ~= "string" then return m, nil end
  local id, s = m:match("^(.-)~(%x+)$")
  if id and id ~= "" then return id, s end
  return m, nil
end

-- the map id alone (what a viewer looks names up by)
function RoomShare.base(m)
  local id = RoomShare.split(m)
  return id
end

-- are two wire maps the same place?
function RoomShare.same(a, b)
  if a == b then return a ~= nil end
  if type(a) ~= "string" or type(b) ~= "string" then return false end
  local ia, sa = RoomShare.split(a)
  local ib, sb = RoomShare.split(b)
  if ia ~= ib then return false end
  if sa == nil or sb == nil then return true end
  return sa == sb
end

-- the sig of map `id` in a dataset (nil when unknown)
function RoomShare.sigOf(data, id)
  local maps = data and data.maps
  local def = maps and id ~= nil and maps[id]
  return def and RoomShare.sig(def) or nil
end

-- what a viewer with `data` makes of a wire map: "shared" (the same ground
-- here), "changed" (same id, other ground), "missing" (not in this version)
function RoomShare.status(data, m)
  local id, s = RoomShare.split(m)
  local maps = data and data.maps
  local def = maps and maps[id]
  if not def then return "missing" end
  if s == nil then return "shared" end
  return RoomShare.sig(def) == s and "shared" or "changed"
end

-- the two datasets' map lists compared: { shared = {ids}, changed = {ids},
-- onlyA = {ids}, onlyB = {ids}, minor = {ids: shared, but with block edits} }
-- (sorted; tools and tests)
function RoomShare.compare(dataA, dataB)
  local out = { shared = {}, changed = {}, onlyA = {}, onlyB = {}, minor = {} }
  local ma, mb = (dataA and dataA.maps) or {}, (dataB and dataB.maps) or {}
  local seen = {}
  for k, def in pairs(ma) do
    local id = type(def) == "table" and def.id or k
    if not seen[id] then
      seen[id] = true
      local other = mb[id]
      if not other then out.onlyA[#out.onlyA + 1] = tostring(id)
      elseif RoomShare.sig(def) == RoomShare.sig(other) then
        out.shared[#out.shared + 1] = tostring(id)
        if RoomShare.fineSig(def) ~= RoomShare.fineSig(other) then out.minor[#out.minor + 1] = tostring(id) end
      else out.changed[#out.changed + 1] = tostring(id) end
    end
  end
  local seenB = {}
  for k, def in pairs(mb) do
    local id = type(def) == "table" and def.id or k
    if not seenB[id] then
      seenB[id] = true
      if not ma[id] then out.onlyB[#out.onlyB + 1] = tostring(id) end
    end
  end
  for _, l in pairs(out) do table.sort(l) end
  return out
end

-- may a hello with another map set join a world whose host said `mine`?
-- (both this build, one family: the sister versions)
function RoomShare.sisters(mine, theirs)
  if type(mine) ~= "table" or type(theirs) ~= "table" then return false end
  if not (tonumber(mine.roomShare) and tonumber(theirs.roomShare)) then return false end
  if mine.family == nil or theirs.family ~= mine.family then return false end
  return true
end

return RoomShare
