-- Original Gold/Silver/Crystal friendship rules (ChangeHappiness and
-- StepHappiness). Keep these separate from Yellow's companion happiness.
local Friendship = {}
-- ROUND 122: the HappinessChanges rows, the bands and every reason number
-- are read off the player's ROM (src/import/Gen2Happiness122.lua ->
-- field.gen2RomTables.happiness122, run by src/pokemon/Gen2Happiness122.lua).
-- The hand-copied rows that stood here are gone; a cache imported before
-- round 122 changes nothing until it is re-imported.

function Friendship.isVanilla()
  return require("src.pokemon.Gen2Breeding").isVanilla()
end

function Friendship.change(mon, reason)
  -- Gen 4 / 5: the TM / HM teach (+1/+1/0, src/pokemon/Gen45Friendship.lua);
  -- every other reason answers "not Gen 2's" so the caller's own path (the
  -- level-up's Evolution.changeHappiness) runs it
  local G45 = require("src.pokemon.Gen45Friendship")
  if G45.applies() then
    if reason == "LEARNMOVE" and mon then G45.update(nil, mon, reason) return true end
    return false
  end
  -- round 122: the cartridge's own ChangeHappiness, read off the ROM
  -- (src/pokemon/Gen2Happiness122.lua) -- every Gen 2 cartridge, hacks too;
  -- the rows below only stand in for a cache that predates it
  local H122 = require("src.pokemon.Gen2Happiness122")
  if H122.rules() then return H122.change(mon, reason) end
  if not Friendship.isVanilla() then return false end
  return true
end

function Friendship.stepCycle(save)
  if not Friendship.isVanilla() then return end
  -- round 122: StepHappiness as the ROM has it
  if require("src.pokemon.Gen2Happiness122").step(save) then return end
  -- CountStep calls this at byte-counter wrap. StepHappiness itself only
  -- raises friendship on every second call, giving +1 per 512 steps.
  save.g2HappinessStepCount = ((save.g2HappinessStepCount or 0) + 1) % 2
  if save.g2HappinessStepCount ~= 0 then return end
  for _, mon in ipairs(save.party or {}) do
    if not require("src.pokemon.Party").isEgg(mon) and mon.happiness ~= nil then
      mon.happiness = math.min(255, mon.happiness + 1)
    end
  end
end

function Friendship.levelUp(data, save, mon)
  local reason = "LEVELUP"
  -- round 122: LevelUpHappinessMod's "at home" reason only where the ROM
  -- has one (Crystal, Prism, Polished -- not Gold / Silver)
  local H122 = require("src.pokemon.Gen2Happiness122")
  local imported = H122.rules() ~= nil
  if (imported and H122.hasReason("LEVELUPATHOME"))
     or (not imported and require("src.core.GameVersion").get() == "crystal") then
    local mapId = save.player and save.player.map
    local map = data.maps and data.maps[mapId]
    local location = map and tonumber(map.landmark)
    -- Crystal stores the caught landmark in the low seven bits; Gold and
    -- Silver have no LevelUpHappinessMod and always use the ordinary row.
    if location and location == (tonumber(mon.caughtData) or 0) % 128 then
      reason = "LEVELUPATHOME"
    end
  end
  return Friendship.change(mon,reason)
end

function Friendship.gymBattle(save)
  for _, mon in ipairs(save.party or {}) do
    if (mon.hp or 0) > 0 then Friendship.change(mon,"GYMBATTLE") end
  end
end

function Friendship.faint(mon, enemyLevel)
  -- Gen 4 / 5 (BattleScript_UpdateFriendship, src/pokemon/Gen45Friendship.lua)
  local G45 = require("src.pokemon.Gen45Friendship")
  if G45.applies() then
    if mon and not require("src.pokemon.Party").isEgg(mon) then G45.faint(nil, mon, enemyLevel) end
    return true
  end
  -- round 122: the margin is the ROM's own `add a, n`
  local r122 = require("src.pokemon.Gen2Happiness122").faintReason(mon, enemyLevel)
  if r122 then return Friendship.change(mon, r122) end
  -- The cartridge compares against (level + 30) as an eight-bit value.
  local threshold = ((mon.level or 0) + 30) % 256
  return Friendship.change(mon, (enemyLevel or 0) >= threshold and "STRONGFOE" or "FAINT")
end

return Friendship
