-- ADVENTURE RED's MEGA EVOLUTION.
--
-- The hack keeps it in the evolution table: a row of method 254 whose parameter is an item is "becomes this while it
-- holds that in battle", and the new form carries a row with parameter 0 that leads back (105 of the first, 107 of the
-- second). READ from the ROM's own code:
--   0x1F0080C  the row a held item opens               0x1F00B70  START in the move menu asks for it, and takes it back
--   0x1F0096C  it happens as the turn begins, before anybody acts; one for each side a battle
--   0x1F00BE8  a trainer's Pokemon that can, always does
--   0x1F00A10  after the battle the whole party goes back
-- The species itself changes, as on the cartridge, so the picture, stats, types and ability all follow from it and a
-- Pokemon that is called back and sent out again is still the new form.

local Strings = require("src.core.Strings")
local M = {}
local METHOD = 254

function M.active() return require("src.core.GameVersion").get() == "adventure_red" end

local function rowFor(data, mon, wanted)
  local def = mon and data and data.pokemon and data.pokemon[mon.species]
  for _, row in ipairs(def and def.evolutions or {}) do
    if tonumber(row.gen3Method or row.method) == METHOD and wanted(tonumber(row.param) or 0) then
      local into = row.into or row.species
      if into and into ~= mon.species and data.pokemon[into] then return into end
    end
  end
end

-- what the held item makes of this Pokemon, or nil
function M.formOf(data, mon)
  if not (mon and M.active()) then return nil end
  local item = mon.item or mon.heldItem
  local def = item and data.items and data.items[item]
  local index = def and tonumber(def.index)
  if not index or index == 0 then return nil end
  return rowFor(data, mon, function(p) return p == index end)
end
-- is it in such a form now? (what it goes back to)
function M.baseOf(data, mon) return rowFor(data, mon, function(p) return p == 0 end) end

local function become(data, mon, species)
  local def = data.pokemon[species]
  local lost = (mon.stats and mon.stats.hp or mon.hp) - mon.hp
  mon.species = species
  mon.stats = require("src.pokemon.Stats").calcGen3(def, mon.level, mon.ivs, mon.evs, mon.nature)
  if mon.hp > 0 then mon.hp = math.max(1, mon.stats.hp - lost) end
end

function M.restore(data, mon)
  -- (MARSHADOW's has no row leading back in the ROM, so what it was is remembered too)
  local base = mon and M.active() and (mon.megaFrom or M.baseOf(data, mon))
  if not base then return false end
  become(data, mon, base)
  mon.megaFrom = nil
  if mon.megaNamed then mon.nickname, mon.megaNamed = nil, nil end
  return true
end
function M.finished(battle)
  if not M.active() then return end
  for _, mon in ipairs(battle.game and battle.game.save and battle.game.save.party or {}) do M.restore(battle.data, mon) end
  if battle.enemy and battle.enemy.mon then M.restore(battle.data, battle.enemy.mon) end -- it may have been caught
end

local function side(b) return b.isPlayer and "player" or "enemy" end
function M.spent(battle, b) return battle.megaSpent ~= nil and battle.megaSpent[side(b)] == true end
function M.can(battle, b)
  return b ~= nil and b.mon ~= nil and b.mon.hp > 0 and not b.transformed and M.formOf(battle.data, b.mon) ~= nil
end

-- START in the move menu. Answers whether the key was used.
function M.press(battle, b)
  if not M.can(battle, b) or M.spent(battle, b) then return false end
  local other = battle.partnerOf and battle:partnerOf(b)
  if other and other.megaWanted then return true end -- the partner has asked already
  b.megaWanted = not b.megaWanted or nil
  require("src.core.Sound").play(battle.data, "Press_AB")
  return true
end

local function moving(action) return type(action) == "table" and action.id ~= nil and not action.special end

-- the change itself; `battle.nextInsert` places everything before whatever is queued next
function M.change(battle, b)
  local data, mon = battle.data, b.mon
  local into = M.formOf(data, mon)
  if not into then return end
  battle.megaSpent = battle.megaSpent or {}
  battle.megaSpent[side(b)] = true
  b.megaWanted = nil
  local who = require("src.battle.BattleText").displayName(b)
  local item = data.items[mon.item or mon.heldItem]
  battle:sayNext(Strings("%s's %s\nis reacting!", who, item.name))
  for step = 1, 8 do battle:actNext(function() b.gen3TransformWhite = step / 8 end); battle:waitNext(3) end
  battle:actNext(function()
    -- the name on the box stays the one it had
    if not mon.nickname then mon.nickname, mon.megaNamed = b.name, true end
    mon.megaFrom = mon.megaFrom or mon.species
    become(data, mon, into)
    local fresh = battle.makeBattler(data, mon, b.isPlayer, b.isPlayer and battle.game.save or nil)
    for _, k in ipairs({ "def", "species", "curStats", "curTypes", "sprite", "picAnim" }) do b[k] = fresh[k] end
    b.abilityOverride, b.shownHP = nil, mon.hp
    if not b.isPlayer then battle.markSeen(battle.game, into, mon) end
    require("src.core.Sound").playCry(data, into)
  end)
  for step = 7, 0, -1 do battle:actNext(function() b.gen3TransformWhite = step > 0 and step / 8 or nil end); battle:waitNext(3) end
  battle:sayNext(Strings("%s\nchanged form!", who))
  battle:actNext(function()
    battle:abilityForecast(b)
    local act = require("src.battle.Abilities").onSwitchIn(b)
    if act then battle:abilitySwitchInEffect(b, act) end
  end)
end

-- the player switched or used an item, so only the foe acts: the same, right before it does
function M.beforeAction(battle, user, target, action)
  if user.isPlayer or not M.active() or not moving(action) or not M.can(battle, user) or M.spent(battle, user) then return false end
  M.change(battle, user)
  battle:actNext(function() battle:executeAction(user, target, action) end)
  return true
end

-- as the turn begins: `actions` is { battler, target, action } for everyone who acts
function M.turn(battle, actions)
  if not M.active() then return end
  for _, entry in ipairs(actions) do
    local b, action = entry[1], entry[3]
    if type(b) == "table" and b.mon and moving(action) and (b.megaWanted or not b.isPlayer or b.ally) and M.can(battle, b) and not M.spent(battle, b) then
      M.change(battle, b)
    end
  end
  for _, entry in ipairs(actions) do if type(entry[1]) == "table" then entry[1].megaWanted = nil end end
end

-- PICTURES ----------------------------------------------------------------------------------------------------------
-- The badge slides out from behind the player's healthbox while a move is being chosen (sprite callback 0x1F00E88):
-- as drawn when it is there for the asking, pale once asked for, grey when this side has had its turn. The small mark
-- stands left of the level while a Pokemon is in such a form (0x1F00C9C).
local function art(battle)
  local rec = battle.data and battle.data.constants and battle.data.constants.adventureRedMega
  return rec and rec.button and rec
end
local quads
function M.drawButton(battle, b, x, y)
  if not M.active() or battle:isDouble() and battle:menuBattler() ~= b then return end
  local rec = art(battle)
  if not rec or not M.can(battle, b) then return end
  local out = battle.phase == "moveSelect"
  battle.megaSlide = math.max(0, math.min(16, (battle.megaSlide or 16) + (out and -1 or 1)))
  if battle.megaSlide >= 16 then return end
  local image = require("src.render.Assets").image(rec.button)
  if not image then return end
  quads = quads or { love.graphics.newQuad(0, 0, 32, 32, 96, 32), love.graphics.newQuad(32, 0, 32, 32, 96, 32), love.graphics.newQuad(64, 0, 32, 32, 96, 32) }
  local state = M.spent(battle, b) and 3 or b.megaWanted and 2 or 1
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(image, quads[state], x - 21 + battle.megaSlide, y)
end
function M.drawMark(battle, b, x, y)
  if not M.active() then return end
  local rec = art(battle)
  if not (rec and b.mon and (b.mon.megaFrom or M.baseOf(battle.data, b.mon))) then return end
  local image = require("src.render.Assets").image(rec.mark)
  if image then love.graphics.setColor(1, 1, 1, 1); love.graphics.draw(image, x, y) end
end

return M
