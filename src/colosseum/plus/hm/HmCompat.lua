-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 8: WHO CAN LEARN AN HM (user decision D-G2, COLOSSEUM_PLUS.md 16.6 / 16.12): the
-- TM / HM compatibility of the OTHER POKeMON games the player has imported into this launcher (their
-- own caches: a Gen 3, 4 or 5 game's data/generated/pokemon.lua `tmhm` lists), read at RUN TIME and
-- kept only in memory - nothing is copied into the repo or the + save. A species no imported game
-- covers falls back to the type rule of hm/hms.lua (`learn.types`).
--
-- Matching: species by NAME (the disc's species name against the cartridge's key / name, letters and
-- digits only, the gender signs as F / M), moves by their national move number or name, so the Gen 3
-- index orders, Gen 4 / 5 national orders and the GBA games' internal Hoenn order never matter.
-- Several games: a species can learn the move when ANY game that has the move as a machine says so
-- (union). A move no imported game has as a machine (ROCK CLIMB and DEFOG are not Gen 3 machines)
-- uses 16.6's derived rule: ROCK CLIMB = can learn STRENGTH or ROCK SMASH and is not FLYING only;
-- DEFOG = can learn FLY or is FLYING; else the type rule.

local M = {}
M.stats = { builds = 0, games = 0, species = 0, reads = 0 }

-- the eight field moves: national move number and normalized name
M.MOVES = {
  rock_smash = { 249, "ROCKSMASH" }, strength = { 70, "STRENGTH" }, flash = { 148, "FLASH" }, surf = { 57, "SURF" },
  rock_climb = { 431, "ROCKCLIMB" }, defog = { 432, "DEFOG" }, dive = { 291, "DIVE" }, fly = { 19, "FLY" },
}
M.SOURCE_ORDER = { "emerald", "firered", "leafgreen", "ruby", "sapphire", "platinum", "heartgold", "soulsilver", "diamond", "pearl",
  "renegadeplatinum", "black", "white", "black2", "white2" }

-- pure: "Nidoran♀" / "NIDORAN_F" / "Mr. Mime" -> "NIDORANF" / "MRMIME"
function M.norm(s)
  if type(s) ~= "string" then return nil end
  s = s:gsub("\226\153\128", "F"):gsub("\226\153\130", "M") -- U+2640 / U+2642
  s = s:upper():gsub("^SPECIES_", ""):gsub("^MOVE_", ""):gsub("[^%w]", "")
  return s ~= "" and s or nil
end

local byNum, byName = {}, {}
for id, m in pairs(M.MOVES) do byNum[m[1]] = id; byName[m[2]] = id end

-- pure: a tmhm list element (a number, a name, or a record) -> our HM id or nil
function M.hmOf(v, moves)
  if type(v) == "number" then return byNum[v] end
  if type(v) == "table" then return M.hmOf(v.move or v.id or v.name, moves) end
  if type(v) == "string" then
    local id = byName[M.norm(v)]
    if id then return id end
    local def = moves and moves[v]
    if type(def) == "table" then return byNum[tonumber(def.index) or tonumber(def.num) or -1] or byName[M.norm(def.name)] end
  end
  return nil
end

-- pure: one game's tables -> { [species name] = { [hm id] = true } }, { [hm id] = true } (machines it has)
function M.fromGame(data)
  local reg = data and data.pokemon
  if type(reg) ~= "table" then return nil end
  -- a Gen 4 / 5 cache may keep the bits instead of the list (pokemon/Gen4MachineLearnsets)
  local any = false
  for _, def in pairs(reg) do if type(def) == "table" and def.tmhm then any = true; break end end
  if not any then pcall(function() require("src.pokemon.Gen4MachineLearnsets").fill(data) end) end
  local out, has = {}, {}
  for key, def in pairs(reg) do
    if type(def) == "table" and type(def.tmhm) == "table" then
      local name = M.norm(type(def.name) == "string" and def.name or (type(key) == "string" and key or nil))
      if name then
        local set = out[name] or {}
        for _, v in ipairs(def.tmhm) do
          local id = M.hmOf(v, data.moves)
          if id then set[id] = true; has[id] = true end
        end
        out[name] = set
      end
    end
  end
  return out, has
end

-- pure: merge games { { name = version, species = ..., has = ... } } -> the compat record
function M.merge(games)
  local c = { species = {}, has = {}, games = {} }
  for _, g in ipairs(games) do
    c.games[#c.games + 1] = g.name
    for id in pairs(g.has or {}) do c.has[id] = true end
    for name, set in pairs(g.species or {}) do
      local cur = c.species[name]
      if not cur then cur = { _by = {} }; c.species[name] = cur end
      cur._by[g.name] = true
      for id in pairs(set) do cur[id] = true end
    end
  end
  return c
end

-- pure: can species `name` learn HM `id`? true / false, or nil (no imported game covers it -> type rule)
function M.learn(c, name, id, types)
  local n = M.norm(name)
  local sp = c and n and c.species[n]
  if not sp then return nil end
  if c.has[id] then return sp[id] == true end
  -- a move no imported game has as a machine: 16.6's derived rule
  local FLYING = 2
  if id == "rock_climb" then
    local flyingOnly = types and types[1] == FLYING and (types[2] == nil or types[2] == FLYING)
    if c.has.strength or c.has.rock_smash then return (sp.strength or sp.rock_smash or false) and not flyingOnly end
    return nil
  end
  if id == "defog" then
    local flying = types and (types[1] == FLYING or types[2] == FLYING)
    if c.has.fly then return (sp.fly or flying) and true or false end
    return nil
  end
  return nil
end

-- ---- run time: the launcher's caches ----------------------------------------------------------
-- read one cached table of another game (the SaveConvert way: borrow CacheFs.prefix)
function M.readTable(version, rel)
  local okc, CacheFs = pcall(require, "src.import.CacheFs")
  local okg, GV = pcall(require, "src.core.GameVersion")
  if not (okc and okg and type(CacheFs) == "table" and GV.VERSIONS) then return nil end
  local info = GV.VERSIONS[version]
  if not (info and info.cachePrefix) then return nil end
  local saved = CacheFs.prefix
  CacheFs.prefix = info.cachePrefix
  local okr, bytes = pcall(CacheFs.read, rel)
  CacheFs.prefix = saved
  if not (okr and type(bytes) == "string" and #bytes > 0) then return nil end
  M.stats.reads = M.stats.reads + 1
  local chunk = loadstring(bytes, "=" .. version .. "/" .. rel)
  if not chunk then return nil end
  setfenv(chunk, {})
  local okx, t = pcall(chunk)
  return okx and type(t) == "table" and t or nil
end

-- the imported games (once per run; M.reset() forgets); reader(version) -> { pokemon, moves?, items?, constants? }
M.current = nil
function M.get(reader)
  if M.current ~= nil then return M.current or nil end
  reader = reader or function(v)
    local p = M.readTable(v, "data/generated/pokemon.lua")
    if not p then return nil end
    local d = { pokemon = p }
    local any = false
    for _, def in pairs(p) do if type(def) == "table" and def.tmhm then any = true; break end end
    if not any then
      d.constants = M.readTable(v, "data/generated/constants.lua")
      d.items = M.readTable(v, "data/generated/items.lua")
    end
    return d
  end
  local games = {}
  local okg, GV = pcall(require, "src.core.GameVersion")
  for _, v in ipairs(M.SOURCE_ORDER) do
    local gen = okg and GV.VERSIONS and GV.VERSIONS[v] and GV.generation and GV.generation(v)
    if gen and gen >= 3 and gen <= 5 then
      local okR, data = pcall(reader, v)
      if okR and data then
        local sp, has = M.fromGame(data)
        if sp and next(sp) then games[#games + 1] = { name = v, species = sp, has = has } end
      end
    end
  end
  local c = M.merge(games)
  M.stats.builds = M.stats.builds + 1
  M.stats.games = #games
  local n = 0
  for _ in pairs(c.species) do n = n + 1 end
  M.stats.species = n
  M.current = (#games > 0) and c or false
  pcall(function() require("src.core.Logger").info("colosseum+ HM compatibility: %d imported game(s) [%s], %d species", #games, table.concat(c.games, ", "), n) end)
  return M.current or nil
end

function M.reset() M.current = nil end

-- the HmCore.canLearn seam: { learn(member, def, types) } over the imported games (species names from
-- the host: the disc's own species names), or nil when no game is imported (the type rule decides)
function M.forHost(host)
  local c = M.get()
  if not c then return nil end
  return { compat = c, learn = function(member, def, types)
    local name = host and host.speciesName and host.speciesName(member.species) or member.name
    return M.learn(c, name, def.id, types)
  end }
end

return M
