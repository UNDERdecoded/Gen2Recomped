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

-- what MY LOOK saved (ColoOptions.look) -> { c = row, t = tint, p = parts } or nil
function L.saved()
  local O = require("src.colosseum.online.ColoOptions")
  local lk = O.load().look
  if type(lk) ~= "table" then return nil end
  local c = tonumber(lk.c)
  local Avatar = require("src.online.world.Avatar")
  return { c = c and math.floor(c) or nil, t = Avatar.cleanTint(lk.t),
           p = require("src.colosseum.online.ColoLookParts").clean(lk.p) }
end

function L.store(look)
  local O = require("src.colosseum.online.ColoOptions")
  local doc = O.load()
  if look == nil then doc.look = nil
  else doc.look = { c = look.c, t = look.t, p = require("src.colosseum.online.ColoLookParts").clean(look.p) } end
  O.save()
end

-- the look this player sends (WorldProtocol look table). Round 2: the
-- per-part colours: skin / hair / top / accessories in the shared av.c (the
-- 2D games read those four as SKIN / HAIR / OUTFIT / ACCENT), bottom and
-- shoes after the row in av.s
function L.wire(saved)
  saved = saved or L.saved()
  local LP = require("src.colosseum.online.ColoLookParts")
  local av = { v = 1, g = L.GAME, r = "npc" }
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
function L.resolve(look)
  local av = type(look) == "table" and look.av or nil
  if type(av) ~= "table" then return L.PLAYER_ROW, nil, nil end
  local LP = require("src.colosseum.online.ColoLookParts")
  local row, extra
  if av.g == L.GAME then row, extra = LP.decodeKey(av.s) end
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
