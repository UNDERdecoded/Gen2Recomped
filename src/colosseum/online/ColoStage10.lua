-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- BATTLE MODE'S COLOSSEUM -> FIELD FROM THE GAME'S CODE (online round 10).
--
-- Round 7 offered the battle-field rows whose own names say "tool" (rows
-- 43-48) and named them by the stage archive's area prefix (RECONSTRUCTED).
-- Round 10 found the code that picks the field (ColoImport10: start.dol's
-- Battle Mode battle builder and its colosseum menu): a menu index -> a
-- field row (u16 table) and -> the entry's name (the menu's 8-byte rows). On
-- the USA disc: PHENAC STADIUM 43, PYRITE COLOSSEUM 44, THE UNDER COLOSSEUM
-- 45, ORRE COLOSSEUM 48, TOWER COLOSSEUM 47, ORRE COLOSSEUM (Lv 100) 48, and
-- index 6 (Mt. Battle's challenge: 40 / 41 / 42 / 46 by the round; 42 for
-- any other mode). Row 46 (the crater) is Mt. Battle's final round only.
--
-- Here: ColoLobby.stages (the counter's COLOSSEUM list) is the menu's own
-- list - one entry per distinct field, in the menu's order, named by the
-- menu's own text - plus Mt. Battle (field 42; its name stays ours: the
-- menu has no row for it); ColoLinkBattle.defaultStage (a battle with no
-- stage chosen: Gen 3 battles, the direct LINK) is the menu's first entry.
-- A cache imported before round 10 has no colosseum_online10.lua: round 7's
-- list stays (nothing changes for it).

local S = {}

S.ENABLED = true
S.MT_BATTLE_NAME = "MT. BATTLE" -- ours (no menu row names it)
S.stats = { lists = 0, fallbacks = 0 }

local docCache = setmetatable({}, { __mode = "k" })
S._co = nil

-- the cache's doc (nil when the cache predates round 10)
function S.doc(f)
  f = f or (S._co and S._co.field and S._co:field())
  local cache = f and f.cache
  if not cache then return nil end
  if docCache[cache] == nil then
    local ok, d = pcall(function() return cache:loadLua(require("src.colosseum.online.ColoImport10").PATH) end)
    docCache[cache] = (ok and type(d) == "table" and type(d.battleMode) == "table" and #(d.battleMode.fields or {}) > 0) and d or false
  end
  return docCache[cache] or nil
end

-- the menu's entries (pure): { { index, id = field row, nameId, archive } }, distinct fields, menu order,
-- then the extra index (Mt. Battle) when its field is a row of `fields`
function S.entries(doc, fields)
  local bm = type(doc) == "table" and doc.battleMode
  if type(bm) ~= "table" or type(bm.fields) ~= "table" then return {} end
  local out, seen = {}, {}
  local names = type(bm.names) == "table" and bm.names or {}
  for i, id in ipairs(bm.fields) do
    local row = fields and fields[id]
    if type(id) == "number" and type(row) == "table" and type(row.archive) == "string" and not seen[id] then
      seen[id] = true
      out[#out + 1] = { index = i - 1, id = id, nameId = names[i], archive = row.archive, extra = #names > 0 and i > #names }
    end
  end
  return out
end

-- the counter's list: { { id, archive, name, index } }
function S.stages(doc, fields, nameOf, fallbackName)
  local list = {}
  for _, e in ipairs(S.entries(doc, fields)) do
    local name
    if e.nameId and nameOf then
      local ok, s = pcall(nameOf, e.nameId)
      if ok and type(s) == "string" and s ~= "" then name = s end
    end
    if not name and e.extra then name = S.MT_BATTLE_NAME end
    name = name or (fallbackName and fallbackName(e.archive)) or e.archive
    list[#list + 1] = { id = e.id, archive = e.archive, name = name, index = e.index, fromDisc = true }
  end
  return list
end

function S.install(co)
  if S._installed then S._co = co or S._co; return end
  S._installed = true
  S._co = co
  local okL, Lobby = pcall(require, "src.colosseum.online.ColoLobby")
  if okL and type(Lobby) == "table" and not Lobby._stage10 then
    local orig = Lobby.stages
    Lobby._stage10 = orig
    Lobby.stages = function(fields, nameOf, ...)
      local d = S.ENABLED and S.doc()
      if d then
        local list = S.stages(d, fields, nameOf, function(a) return Lobby.tidy(a) end)
        if #list > 0 then S.stats.lists = S.stats.lists + 1; return list end
      end
      S.stats.fallbacks = S.stats.fallbacks + 1
      return orig(fields, nameOf, ...)
    end
  end
  local okB, LB = pcall(require, "src.colosseum.online.ColoLinkBattle")
  if okB and type(LB) == "table" and not LB._stage10 then
    local orig = LB.defaultStage
    LB._stage10 = orig
    LB.defaultStage = function(fields, ...)
      local d = S.ENABLED and S.doc()
      local e = d and S.entries(d, fields)[1]
      if e then return e.id end
      return orig(fields, ...)
    end
  end
end

return S
