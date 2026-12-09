-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 122: the cartridge's own ChangeHappiness / StepHappiness /
-- haircut specials, run on the rules the import read off the ROM
-- (src/import/Gen2Happiness122.lua -> field.gen2RomTables.happiness122).
-- Gold / Silver / Crystal, Polished Crystal and Prism each bring their own
-- table, bands, reason numbers and gain bonuses; with no imported rules
-- (an old cache, a test) every function answers nil and the caller keeps
-- its previous path.  Nothing here holds cartridge data.
local M = {}

local function game(g)
  return g or package.loaded["src.core.Game"]
end

function M.rules(g)
  local G = game(g)
  if not require("src.core.GameVersion").isGen2() then return nil end
  local R = require("src.import.Gen2RomTables").get(G, "happiness122")
  if type(R) ~= "table" or type(R.rows) ~= "table" or type(R.bands) ~= "table" then return nil end
  return R
end

local function isEgg(mon)
  local ok, Party = pcall(require, "src.pokemon.Party")
  if ok and Party.isEgg then return Party.isEgg(mon) end
  return mon.isEgg or mon.egg
end

local function itemDef(data, id)
  if id == nil or not (data and data.items) then return nil end
  local def = data.items[id]
  if type(def) == "table" then return def end
  return nil
end
local function itemIndex(data, id)
  local def = itemDef(data, id)
  local n = def and tonumber(def.index)
  if n then return n end
  if type(id) == "string" then return tonumber(id:match("^ITEM_(%d+)$")) end
  return tonumber(id)
end

-- ChangeHappiness with reason byte `c` on `mon` (data: for the held item and
-- the caught ball)
function M.byIndex(R, mon, c, data)
  if not (R and mon and c) then return false end
  if isEgg(mon) then return true end
  local h = tonumber(mon.happiness)
  if h == nil then return true end
  local b = R.bands
  local band = h < (b[1] or 100) and 1 or h < (b[2] or 200) and 2 or 3
  local row = R.rows[(c - (R.base or 0)) % 256] or R.rows[tostring((c - (R.base or 0)) % 256)]
  if not row then return true end
  local d = tonumber(row[band]) or 0
  if d >= (R.neg or 0x80) then
    -- `add a, [hl] / jr c, .done / xor a`: a loss that carries keeps the
    -- wrapped byte, one that does not floors at zero
    local s = h + d
    mon.happiness = s >= 256 and s - 256 or 0
    return true
  end
  local G = game()
  data = data or (G and G.data)
  -- Prism: the held effect's gain is half again (`srl a / add [hl]`)
  if R.boost and R.boost.effect then
    local def = itemDef(data, mon.item)
    if def and tonumber(def.heldEffect) == R.boost.effect then d = (d + math.floor(d / 2)) % 256 end
  end
  local s = h + d
  if s >= 256 then
    mon.happiness = 255
    return true
  end
  -- Polished: GetExtraHappiness on the sum -- +1 for the held item, +1 for
  -- the caught ball, each only while the value is below 255
  local e = R.extra
  if e then
    if e.item and s < 255 and itemIndex(data, mon.item) == e.item then s = s + 1 end
    if e.ball and s < 255 then
      local bi = itemIndex(data, mon.ball or mon.pokeball)
      if bi and bi % ((e.ballMask or 0x1F) + 1) == e.ball then s = s + 1 end
    end
  end
  mon.happiness = math.min(255, s)
  return true
end

-- by the port's reason name; nil when there are no imported rules, true when
-- handled (a reason the cartridge never raises changes nothing)
function M.change(mon, reason, g)
  local R = M.rules(g)
  if not R then return nil end
  local c = R.reasons and R.reasons[reason]
  if c == nil then return true end
  local G = game(g)
  M.byIndex(R, mon, c, G and G.data)
  return true
end

function M.hasReason(reason, g)
  local R = M.rules(g)
  return R ~= nil and R.reasons ~= nil and R.reasons[reason] ~= nil
end

-- PlayerMonFaintHappinessMod: a much stronger foe is `level + n` (8-bit)
function M.faintReason(mon, enemyLevel, g)
  local R = M.rules(g)
  if not (R and R.strongAdd) then return nil end
  local threshold = ((mon and mon.level or 0) + R.strongAdd) % 256
  return (enemyLevel or 0) >= threshold and "STRONGFOE" or "FAINT"
end

-- StepHappiness (once per 256-step CountStep wrap)
function M.step(save, g)
  local R = M.rules(g)
  local st = R and R.step
  if not (st and save) then return nil end
  local G = game(g)
  local data = G and G.data
  if st.mode == "change" then
    for _, mon in ipairs(save.party or {}) do M.byIndex(R, mon, st.reason, data) end
    return true
  end
  -- the toggle: every other call raises the whole party by one; Prism lets a
  -- held-effect mon through on the other calls too
  save.g2HappyToggle122 = ((tonumber(save.g2HappyToggle122) or 0) + 1) % 2
  local odd = save.g2HappyToggle122 ~= 0
  for _, mon in ipairs(save.party or {}) do
    if not isEgg(mon) and mon.happiness ~= nil then
      local up = not odd
      if odd and st.boostEffect then
        local def = itemDef(data, mon.item)
        up = def ~= nil and tonumber(def.heldEffect) == st.boostEffect
      end
      if up then mon.happiness = math.min(255, (tonumber(mon.happiness) or 0) + 1) end
    end
  end
  return true
end

-- a hack's own 256-step counter (Gold / Silver / Crystal count theirs in
-- Gen2Breeding.advanceEggs): true when this took the step
function M.walked(save, g)
  local R = M.rules(g)
  if not (R and R.step and save) then return false end
  if require("src.pokemon.Gen2Breeding").isVanilla() then return true end
  save.g2HappyStepByte122 = ((tonumber(save.g2HappyStepByte122) or 0) + 1) % 256
  if save.g2HappyStepByte122 == 0 then M.step(save, g) end
  return true
end

-- the haircut / grooming specials: the picked mon (nil = backed out), the
-- answer for wScriptVar; rng(n) -> 0..n-1
function M.haircut(key, mon, rng, g)
  local R = M.rules(g)
  local H = R and R.haircuts
  local bytes = H and H[key]
  if not bytes then return nil end
  if not mon then return 0 end
  if isEgg(mon) then return 1 end
  local a = rng(H.roll == "percent" and 100 or 256)
  local i = 1
  -- `sub [hl] / jr c, .ok / inc hl x3`: walk the rows until one carries
  while i + 2 <= #bytes do
    local chance = bytes[i]
    if a < chance then break end
    a = a - chance
    i = i + 3
  end
  if i + 2 > #bytes then return 2 end
  local G = game(g)
  M.byIndex(R, mon, bytes[i + 2], G and G.data)
  return bytes[i + 1]
end

return M
