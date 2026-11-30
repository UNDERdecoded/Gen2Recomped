-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL'S FORMS AT RUN TIME (round 112).
--
-- The import (src/import/Gen2PolishedForms.lua) gives a species record
-- `forms[form]`: a cosmetic form only has pictures, a variant form
-- (`variant = true`) has its own base data, learnset, evolutions and
-- palette.  `definition` is the species record as that form sees it -- the
-- view Gen4Forms.definition hands to stats, battle, experience and
-- evolution -- and the rest are the cartridge's form rules:
--
--   newForm    the form a newly made mon keeps (Pokemon.new)
--   wildForm   GenerateWildForm (0F:$66BA): an explicit form byte stays,
--              otherwise the species' RandomWildSpeciesForms rule
--   evolve     CheckHowToEvolve.proceed: the target's form, 0 = keep
--
-- Everything is inert on every other cartridge, and on a Polished cache
-- imported before polished-parity112-v1 (no variant records): GSC and Prism
-- never reach a branch here.
local M = {}

local VIEW_KEYS = { "baseStats", "types", "type1", "type2", "catchRate",
  "baseExp", "growthRate", "genderRatio", "eggCycles", "eggGroups", "tmhm",
  "learnset", "level1Moves", "evolutions", "palette", "shinyPalette",
  "spriteFront", "spriteBack", "dexEntry" }

local views = setmetatable({}, { __mode = "k" })

function M.active()
  return require("src.core.GameVersion").get() == "polishedcrystal"
end

local function isUnown(def)
  local f = def and def.forms
  return type(f) == "table" and type(f[1]) == "table" and f[1].letter ~= nil
end
M.isUnown = isUnown

-- the variant record `mon` wears, or nil
function M.record(data, mon)
  if not (M.active() and type(mon) == "table") then return nil end
  local def = data and data.pokemon and data.pokemon[mon.species]
  local f = tonumber(mon.form)
  local rec = def and type(def.forms) == "table" and f and def.forms[f]
  if type(rec) == "table" and rec.variant then return rec, def end
  return nil
end

-- the species record as the mon's form sees it
function M.definition(data, mon, plain)
  local base = plain(data, mon)
  if not base then return base end
  local rec, def = M.record(data, mon)
  if not rec or def ~= base then return base end
  local view = views[rec]
  if view then return view end
  view = {}
  for k, v in pairs(base) do view[k] = v end
  for _, k in ipairs(VIEW_KEYS) do
    if rec[k] ~= nil then view[k] = rec[k] end
  end
  -- the base species' animation strip belongs to the base pic
  view.picAnim = nil
  view.form = rec.form
  views[rec] = view
  return view
end

-- a plain species record (`data.pokemon[...]`) seen through the mon's form;
-- the same as `definition` for callers that only hold the registry
function M.def(data, mon, def)
  if not M.active() then return def end
  local Forms = require("src.pokemon.Gen4Forms")
  return Forms.definition(data, mon) or def
end

-- the form a new mon of `def` keeps: an asked-for form above plain, Unown's
-- letter (or a random unlocked one), otherwise none (plain)
function M.newForm(def, form, rng)
  form = tonumber(form)
  if isUnown(def) then
    return form or require("src.pokemon.PolishedUnown").choose(nil, rng)
  end
  if form and form > 1 then return form end
  return nil
end

-- GenerateWildForm: the explicit form when its low five bits are set, else
-- the species' RandomWildSpeciesForms rule (BattleRandomRange), else plain
function M.wildForm(game, species, form, rng)
  if not M.active() then return form end
  if tonumber(form) and form > 0 then return form end
  local data = game and game.data
  local def = data and data.pokemon and data.pokemon[species]
  if not def then return form end
  rng = rng or love.math.random
  local rule = def.wildForm
  if isUnown(def) then
    return require("src.pokemon.PolishedUnown").choose(game.save, rng)
  end
  if type(rule) ~= "table" then return nil end
  local n = tonumber(rule.count) or 0
  if rule.kind == "range" and n > 0 then
    local f = rng(0, n - 1) + 1
    return f > 1 and f or nil
  elseif rule.kind == "oneIn" and n > 0 and tonumber(rule.form) then
    if rng(0, n - 1) == 0 then return rule.form end
    local f = rule.form - 1
    return f > 1 and f or nil
  end
  return nil
end

-- the evolved mon's form (CheckHowToEvolve.proceed: a target form of 0 keeps
-- the old one); answers the evolved species record as that form sees it
function M.evolve(data, mon, evo)
  if not (M.active() and type(mon) == "table") then return nil end
  local f = evo and tonumber(evo.form)
  if f and f > 0 then mon.form = f > 1 and f or nil end
  local base = data and data.pokemon and data.pokemon[mon.species]
  return require("src.pokemon.Gen4Forms").definition(data, mon) or base
end

-- the palette record for PaletteFX (nil = the species' own)
function M.paletteDef(data, mon)
  local rec = M.record(data, mon)
  return rec and rec.palette and rec or nil
end

return M
