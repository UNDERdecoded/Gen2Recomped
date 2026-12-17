-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- MY LOOK'S NAMES FROM THE DISC'S TRAINER CLASSES (online round 4).
--
-- The disc names its people by file only ("hunter_f_b2"); the names a player
-- sees in battle are the TRAINER CLASSES ("HUNTER"). The chain, all from the
-- player's cache (nothing here is disc data):
--   field person "<base>_<b|c><n>"  ->  trainer battle model "pkx_<base>_a<n>"
--     (ColoLinkBattle.trainerArchive: the same match the link battle uses)
--   trainer battle model  ->  the trainers that use it (battle18 trainers[i].model
--     -> models[k].archive)  ->  their CLASS (box25 trainerClass[i]; the most
--     common one when a model serves several)
--   class  ->  its name's text id (ColoImport4: the class table's +0x04)
--     ->  the common text line
-- A person with no trainer model, or a cache without the round-4 table,
-- keeps the tidied file name (ColoLook.prettyName).

local N = {}

N.ONLINE4 = "data/generated/colosseum_online4.lua"
N.BOX25 = "data/generated/colosseum_box25.lua"
N.BATTLE18 = "data/generated/colosseum_battle18.lua"
N.COMMON = "data/generated/colosseum_text/common.lua"

-- a common-text line as plain upper text (control codes dropped)
function N.clean(s)
  if type(s) ~= "string" then return nil end
  s = s:gsub("\1[%z\2\3]", " "):gsub("\1.", ""):gsub("[%z\2-\31]", ""):gsub("%s+", " ")
  s = s:gsub("^%s+", ""):gsub("%s+$", "")
  if s == "" then return nil end
  return s
end

-- model archive -> class (pure): trainerClass { [trainer] = class },
-- trainers { [trainer] = { model = k } }, models { [k] = { archive } }
function N.modelClasses(trainerClass, trainers, models)
  local votes = {}
  for i, t in pairs(trainers or {}) do
    local cls = trainerClass and trainerClass[i]
    local m = type(t) == "table" and models and models[t.model]
    local a = type(m) == "table" and m.archive
    if type(a) == "string" and type(cls) == "number" and cls > 0 then
      votes[a] = votes[a] or {}
      votes[a][cls] = (votes[a][cls] or 0) + 1
    end
  end
  local out = {}
  for a, v in pairs(votes) do
    local best, bn
    for cls, n in pairs(v) do
      if not bn or n > bn or (n == bn and cls < best) then best, bn = cls, n end
    end
    out[a] = best
  end
  return out
end

-- the tables a field's cache holds (memoised per field); nil when the round-4 table is missing
function N.tables(f)
  if not f then return nil end
  if f._coloClassNames ~= nil then return f._coloClassNames or nil end
  local function load(p)
    local ok, v = pcall(f.cache.loadLua, f.cache, p)
    return ok and type(v) == "table" and v or nil
  end
  local o4, box, b18, common = load(N.ONLINE4), load(N.BOX25), load(N.BATTLE18), load(N.COMMON)
  local classText = o4 and require("src.colosseum.online.ColoImport4").classMap(o4)
  if not (classText and next(classText) and box and b18 and common) then f._coloClassNames = false return nil end
  local t = { classText = classText, common = common, models = b18.models,
              byModel = N.modelClasses(box.trainerClass, b18.trainers, b18.models) }
  f._coloClassNames = t
  return t
end

-- the class name for a field person's file name, or nil (pure on t)
function N.forName(t, fieldName)
  if not (t and fieldName) then return nil end
  local LB = require("src.colosseum.online.ColoLinkBattle")
  local a = LB.trainerArchive(t.models, fieldName)
  local cls = a and t.byModel[a]
  local id = cls and t.classText[cls]
  return id and N.clean(t.common[id]) or nil, cls
end

-- labels for MY LOOK's choices (ColoLook.choices rows: { name, label }):
-- the class name where there is one; repeats numbered in row order
function N.label(t, rows)
  local seen = {}
  for _, r in ipairs(rows or {}) do
    local name, cls = N.forName(t, r.name)
    if name then
      local k = name
      seen[k] = (seen[k] or 0) + 1
      r.className, r.class = name, cls
      r.label = seen[k] > 1 and (name .. " " .. seen[k]) or name
    end
  end
  return rows
end

return N
