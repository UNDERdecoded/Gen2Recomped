-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: A SHINY POKeMON LOOKS SHINY (-- xdrun4, XD-RUNMODES-4). The rule is XD's own code (XdShinyImport has
-- the addresses): the model maker 0x801D8E20 takes the species' own shiny model (pkx_rare_*) when start.dol's shiny
-- table has a row, else recolours the ordinary model with the .pkx's block (file +0x70); the send-out plays kind-4
-- event 0x67 (the sparkle) for a shiny POKeMON (0x8020687C); the summary's nickname turns gold (Xd38Summary).
-- The drawing is Colosseum's battle/Shiny1Look, unchanged: XD's doc (data/generated/xd_shiny1.lua, the same shape as
-- colosseum_shiny1.lua) is handed to it through its per-field doc slot (f._shiny1Doc) for XD's caches only.
--   * no xd_shiny1.lua in the cache (caches up to 33) -> nothing here does anything;
--   * XdBattle.new wrapped (outside XdRun's roll): the player's shiny members are marked shiny in battle (their
--     record's flag), Shiny1Look is installed and dresses the actors loadScene already made;
--   * Xd38Summary.modelView wrapped: the shiny model / the recolour in the summary picture (Shiny1Look's
--     FieldSummary17.render wrap draws st.shiny1).
-- Colosseum: Shiny1Look.data is wrapped to look for xd_shiny1.lua first - never in a Colosseum cache, so the
-- Colosseum doc and behaviour are unchanged. Off switch: XDSHINY_OFF=1. No love.* at load.

local M = {}
M.OFF = os.getenv and os.getenv("XDSHINY_OFF") ~= nil
M.stats = { docs = 0, battles = 0, dressed = 0, members = 0, summary = 0, summaryRare = 0 }

local function XS() return require("src.xd.XdShinyImport") end
local function L() return require("src.colosseum.battle.Shiny1Look") end

local done = setmetatable({}, { __mode = "k" })
local function wrap(tbl, key, make)
  if type(tbl) ~= "table" or type(tbl[key]) ~= "function" then return end
  done[tbl] = done[tbl] or {}
  if done[tbl][key] then return end
  done[tbl][key] = true
  tbl[key] = make(tbl[key])
end

-- XD's doc for a field (nil = none: the cache has no xd_shiny1.lua); cached on the cache object
local docs = setmetatable({}, { __mode = "k" })
function M.data(f)
  if M.OFF or not (f and f.cache) then return nil end
  local c = f.cache
  local d = docs[c]
  if d == nil then
    d = XS().load(c) or false
    docs[c] = d
    if d then M.stats.docs = M.stats.docs + 1 end
  end
  return d or nil
end

-- (pure) the archive a shiny member is drawn with: its own shiny model, or nil (= the ordinary one, recoloured)
function M.rareArchive(doc, species)
  return doc and doc.rare and species and doc.rare[species] or nil
end
-- (pure) the recolour of an archive (nil = none)
function M.recolour(doc, archive)
  return doc and doc.models and archive and doc.models[archive] or nil
end

-- Shiny1Look's doc slot: XD's doc for an XD cache (Colosseum caches never hold xd_shiny1.lua)
function M.wrapLook()
  local Lk = L()
  wrap(Lk, "data", function(o) return function(f, ...)
    if f and f._shiny1Doc == nil then
      local d = M.data(f)
      if d then f._shiny1Doc = d end
    end
    return o(f, ...)
  end end)
end

-- a new XD battle: the player's shiny members, then Shiny1Look's look on the actors already made
function M.onBattle(self)
  if M.OFF or not (self and self.xd and self.f) then return 0 end
  if not M.data(self.f) then return 0 end
  M.wrapLook()
  pcall(function() L().install() end)
  M.stats.battles = M.stats.battles + 1
  for k = 1, 2 do
    for _, m in ipairs(self.b and self.b.sides and self.b.sides[k] and self.b.sides[k].party or {}) do
      local mem = m.src and m.src.member
      if mem and mem.shiny == true and not m.shiny then m.shiny = true; M.stats.members = M.stats.members + 1 end
    end
  end
  local ok, n = pcall(function() return L().dress(self) end)
  if ok and n then M.stats.dressed = M.stats.dressed + n end
  return ok and n or 0
end

-- the summary picture: the shiny model / the recolour
function M.wrapSummary()
  local okS, S38 = pcall(require, "src.xd.Xd38Summary")
  if not okS then return end
  wrap(S38, "modelView", function(o) return function(bag, m, w, h, ...)
    local f = bag and bag.f
    local doc = (m and m.shiny == true) and M.data(f) or nil
    local tag = doc and "s" or ""
    if bag and bag._sum38 and (bag._sum38.xdShiny or "") ~= tag then bag._sum38 = nil end -- shiny / plain of one species
    if not doc then return o(bag, m, w, h, ...) end
    M.wrapLook()
    pcall(function() L().install() end)
    local rare = M.rareArchive(doc, m.species)
    local st
    if rare then
      local okD, d = pcall(require("src.xd.XdBattle").data, f)
      local pk = okD and d and d.pkx
      local S17 = require("src.colosseum.field.FieldSummary17")
      if pk and pk.species and S17.record(f, rare) then
        local orig = pk.species
        pk.species = setmetatable({ [m.species] = rare }, { __index = orig })
        local ok, r = pcall(o, bag, m, w, h, ...)
        pk.species = orig
        if ok then st = r; M.stats.summaryRare = M.stats.summaryRare + 1 end
      end
    end
    if not st then
      st = o(bag, m, w, h, ...)
      if st and st.archive and not st.shiny1 then st.shiny1 = M.recolour(doc, st.archive) end
    end
    if st then st.xdShiny = tag; M.stats.summary = M.stats.summary + 1 end
    return st
  end end)
end

function M.install()
  if M.OFF or M._done then return end
  M._done = true
  local okB, XB = pcall(require, "src.xd.XdBattle")
  if okB then
    wrap(XB, "new", function(o) return function(f, id, opts, ...)
      local self, why = o(f, id, opts, ...)
      if self then pcall(M.onBattle, self) end
      return self, why
    end end)
  end
  pcall(M.wrapSummary)
end

return M
