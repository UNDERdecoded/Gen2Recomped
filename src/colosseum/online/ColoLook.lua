-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- MY LOOK FOR COLOSSEUM (online round 1): which of the disc's own people
-- other players see you as, and a colour over it.
--
-- The choices are the field CHARACTER TABLE's rows (common_rel, decoded at
-- import into the cache index: index.characters[id] = { name, file, slots,
-- fl, radius, height }) whose model is in one of the always-loaded field
-- archives and has its walk clips -- the same models the town's NPCs walk
-- with. Row 1 is the player (Wes): the default.
--
-- On the wire it is the shared online look (src/online/world/Avatar.lua's
-- `av`, which WorldProtocol.cleanLook keeps):
--   av = { v = 1, g = "colosseum", s = "c<row>", r = "npc", t = { h, k, m } }
-- (look2: now v = 2 and g = "xd" from XD -- see L.rowFits)
-- A viewer that is not Colosseum ignores `s` (not one of its sheets); a
-- Colosseum viewer whose disc lacks that row shows Wes. The colour is a
-- multiply tint (the hue at strength k%), drawn by the field's own shader
-- (CmdlMesh multiplies by the draw colour).
--
-- Round 2: per-part colours (ColoLookParts: SKIN / HAIR / TOP / BOTTOM /
-- SHOES / ACCESSORIES painted into the model's own textures). Saved as
-- look.p; on the wire SKIN / HAIR / TOP / ACCESSORIES in av.c (the shared
-- part slots s / h / o / a), BOTTOM / SHOES after the row in av.s
-- ("c12:b216_70_0:f230_12_n55").

local L = {}

L.GAME = "colosseum"
L.PLAYER_ROW = 1
L.ARCHIVES = { field_common = true, people_archive = true }
L.MIN_HEIGHT, L.MAX_HEIGHT = 12, 30

-- round 2: "c<row>" may carry the BOTTOM / SHOES colours after it
-- (ColoLookParts.encodeKey); round-1 viewers read only a bare "c<row>"
local function rowOf(s)
  local row = require("src.colosseum.online.ColoLookParts").decodeKey(s)
  return row
end
L.rowOf = rowOf

-- a readable name for a character-table row's model file (round 2): the
-- disc names its people by file only ("hunter_f_b2"), so the file name is
-- tidied: the variant suffix becomes a number, _m / _f a sign. Round 4: the
-- fallback only - a person with a trainer battle model shows its TRAINER
-- CLASS name from the disc (ColoClassNames)
function L.prettyName(file)
  local s = tostring(file or "?"):lower()
  local base, kind, n = s:match("^(.-)_([abc])(%d+)$")
  if not base then base, n = s, nil end
  local sex
  base = base:gsub("_([mf])$", function(x) sex = x == "m" and "M" or "F" return "" end)
  local out = base:gsub("_", " "):upper()
  if sex then out = out .. " (" .. sex .. ")" end
  if n and tonumber(n) and tonumber(n) > 1 then out = out .. " " .. n end
  return out
end

-- the rows a player may pick, from the field's index (field: field/Field)
function L.choices(field)
  if field and field._coloLookChoices then return field._coloLookChoices end
  local out = {}
  local chars = field and field.index and field.index.characters or {}
  local ids = {}
  for id in pairs(chars) do if type(id) == "number" then ids[#ids + 1] = id end end
  table.sort(ids)
  local seen = {}
  for _, id in ipairs(ids) do
    local row = chars[id]
    local rec = row and row.name and field.modelRec and field:modelRec(row.name, "field_common")
    local walk = row and row.slots and row.slots[2] and row.slots[2] >= 0
    -- round 2: a row whose idle, walk and run are one clip (the battle / cutscene
    -- models, stood in their bind pose) is no walker
    if walk and row.slots[1] == row.slots[2] and row.slots[2] == row.slots[3] then walk = false end
    -- people, not the town's small creatures or giants: the model's height
    -- (its bounds in the index) within a trainer's range
    local h = rec and rec.bmin and rec.bmax and (rec.bmax[2] - rec.bmin[2]) or nil
    local person = not h or (h >= L.MIN_HEIGHT and h <= L.MAX_HEIGHT)
    if rec and rec.anim and L.ARCHIVES[rec.archive] and walk and person and not seen[rec.file] then
      seen[rec.file] = true
      out[#out + 1] = { id = id, name = tostring(row.name), label = L.prettyName(row.name),
                        female = row.fl and math.floor(row.fl / 64) % 2 == 1 }
    end
  end
  -- the player first
  table.sort(out, function(a, b)
    if (a.id == L.PLAYER_ROW) ~= (b.id == L.PLAYER_ROW) then return a.id == L.PLAYER_ROW end
    return a.id < b.id
  end)
  -- round 4: the disc's TRAINER CLASS names where the person has a battle model (ColoClassNames)
  pcall(function()
    local CN = require("src.colosseum.online.ColoClassNames")
    CN.label(CN.tables(field), out)
  end)
  if field then field._coloLookChoices = out end
  return out
end

-- look1: EACH GAME ITS OWN MY LOOK. XD runs on this runtime and opens the same MY LOOK screen
-- (Xd22Options -> ColoScreens.look), and both wrote online/colosseum.json's one `look`, so a change in
-- XD changed Colosseum (and the rows are each game's own character table, so the same row is a
-- different person). Now the key follows the running game: Colosseum (and COLOSSEUM+) keep `look`
-- (unchanged, older builds still read it), XD keeps `lookXd`. Migration, once (doc.lookSplit = 1):
-- an existing shared `look` is COPIED into `lookXd`, so neither game loses the look it had. -- look1
L.KEYS = { colosseum = "look", xd = "lookXd" } -- look1
function L.slot() -- look1: "xd" while XD's documents are active (XdRuntime -> Xd22Settings.activate)
  local X = package.loaded["src.xd.Xd22Settings"]
  if type(X) == "table" and type(X.active) == "function" then
    local ok, on = pcall(X.active)
    if ok and on then return "xd" end
  end
  return "colosseum"
end
local function copyLook(lk) -- look1: a plain deep copy (the doc is JSON: tables / numbers / strings)
  if type(lk) ~= "table" then return lk end
  local o = {}
  for k, v in pairs(lk) do o[k] = copyLook(v) end
  return o
end
function L.split(doc) -- look1: the one-time migration; returns true when it copied (doc saved)
  if type(doc) ~= "table" or doc.lookSplit == 1 then return false end
  doc.lookSplit = 1
  if type(doc.look) == "table" and type(doc.lookXd) ~= "table" then
    doc.lookXd = copyLook(doc.look)
    pcall(require("src.colosseum.online.ColoOptions").save)
    return true
  end
  return false
end

-- what MY LOOK saved (ColoOptions.look; look1: the running game's key) -> { c = row, t = tint, p = parts } or nil
function L.saved(slot)
  local O = require("src.colosseum.online.ColoOptions")
  local doc = O.load()
  L.split(doc) -- look1
  local lk = doc[L.KEYS[slot or L.slot()] or "look"] -- look1
  if type(lk) ~= "table" then return nil end
  local c = tonumber(lk.c)
  local Avatar = require("src.online.world.Avatar")
  return { c = c and math.floor(c) or nil, t = Avatar.cleanTint(lk.t),
           p = require("src.colosseum.online.ColoLookParts").clean(lk.p) }
end

function L.store(look, slot)
  local O = require("src.colosseum.online.ColoOptions")
  local doc = O.load()
  L.split(doc) -- look1: migrate before the first per-game write (so the other game keeps the shared look)
  local key = L.KEYS[slot or L.slot()] or "look" -- look1
  if look == nil then doc[key] = nil
  else doc[key] = { c = look.c, t = look.t, p = require("src.colosseum.online.ColoLookParts").clean(look.p) } end
  O.save()
end

-- the look this player sends (WorldProtocol look table). Round 2: the
-- per-part colours: skin / hair / top / accessories in the shared av.c (the
-- 2D games read those four as SKIN / HAIR / OUTFIT / ACCENT), bottom and
-- shoes after the row in av.s
-- look2: THE GAME ON THE WIRE. A row is a row of ONE game's character table (Colosseum's row 7 is not
-- XD's row 7), so the wire now says whose: g = "colosseum" or g = "xd" (L.slot(): the running game),
-- and v = 2 (L.WIRE_V) marks a look whose g is truthful. Old builds (v = 1) said "colosseum" from XD
-- too; XD's worlds hold XD players only (ColoCompat: family "xd" pairs with itself), so an XD viewer
-- reads a v = 1 "colosseum" row as an old XD build's (the row it always meant). A row from the other
-- game is never looked up: the viewer's own player row stands in, still wearing the colours.
-- Old viewers: Avatar.clean keeps any v 1..999 and g; an old Colosseum viewer shows an XD player as
-- Wes in their colours (it used to show whoever had that row number in Colosseum). -- look2
L.XD = "xd" -- look2
L.WIRE_V = 2 -- look2: v >= 2 = g names the game that owns the row
L.GC = { colosseum = true, xd = true } -- look2: the looks this runtime's games send
function L.isGc(av) return type(av) == "table" and L.GC[av.g] == true end -- look2
-- look2: may a viewer running `viewer` ("colosseum" / "xd") look this av's row up in its own table?
function L.rowFits(av, viewer)
  if type(av) ~= "table" or type(av.g) ~= "string" then return false end
  viewer = viewer or L.slot()
  if av.g == viewer then return true end
  -- an old XD build (v 1) sent "colosseum" for its XD row
  return viewer == L.XD and av.g == L.GAME and (tonumber(av.v) or 1) < L.WIRE_V
end

function L.wire(saved)
  saved = saved or L.saved()
  local LP = require("src.colosseum.online.ColoLookParts")
  local av = { v = L.WIRE_V, g = (L.slot() == L.XD) and L.XD or L.GAME, r = "npc" } -- look2 (was v = 1, g = L.GAME)
  local parts = saved and LP.clean(saved.p)
  av.s = LP.encodeKey((saved and saved.c) or L.PLAYER_ROW, parts)
  if saved and saved.t then av.t = saved.t end
  if parts then
    local c = {}
    for _, id in ipairs({ "s", "h", "o", "a" }) do c[id] = parts[id] end
    if next(c) then av.c = c end
  end
  -- round 9: a COLOSSEUM+ run's look says so (":plus" after the key; ColoPlus9)
  return require("src.colosseum.online.ColoPlus9").tagLook({ av = av })
end

-- the row + tint + parts a received look asks for: row id (the player row
-- when none), tint, parts ({ s, h, o, b, f, a } or nil)
-- look2: viewer = the viewer's game ("colosseum" / "xd"; default L.slot()). A row from the other GC
-- game is not used (the player row stands in) but its BOTTOM / SHOES colours still are.
function L.resolve(look, viewer)
  local av = type(look) == "table" and look.av or nil
  if type(av) ~= "table" then return L.PLAYER_ROW, nil, nil end
  local LP = require("src.colosseum.online.ColoLookParts")
  local row, extra
  if L.rowFits(av, viewer) then row, extra = LP.decodeKey(av.s) -- look2 (was: av.g == L.GAME)
  elseif L.isGc(av) then local _; _, extra = LP.decodeKey(av.s) end -- look2: the other game's colours
  local parts = {}
  -- colours from any game's look (a 2D player's SKIN / HAIR / OUTFIT / ACCENT)
  for _, id in ipairs({ "s", "h", "o", "a" }) do
    if type(av.c) == "table" and av.c[id] then parts[id] = av.c[id] end
  end
  for id, p in pairs(extra or {}) do parts[id] = p end
  return row or L.PLAYER_ROW, av.t, LP.clean(parts)
end

-- a tint -> the draw colour { r, g, b } (multiply): the hue at full
-- saturation, mixed with white by strength k% (k 100 = a strong cast)
function L.colour(t)
  if type(t) ~= "table" or not tonumber(t.h) or not tonumber(t.k) or t.k <= 0 then return nil end
  local Avatar = require("src.online.world.Avatar")
  local r, g, b = Avatar.hsvToRgb(t.h % 360, 1, 1)
  local k = math.min(1, math.max(0, t.k / 100)) * 0.75
  return { 1 - k + k * r, 1 - k + k * g, 1 - k + k * b }
end

function L.signature(look)
  local row, t, parts = L.resolve(look)
  return ("%s|%s|%s|%s"):format(tostring(row), t and tostring(t.h) or "", t and tostring(t.k) or "",
    require("src.colosseum.online.ColoLookParts").signature(parts))
end

return L
