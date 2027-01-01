-- OBEDIENCE (IsMonDisobedient, ROM 0x1D444), the level limit the badges lift.
--
-- A Pokemon with another original Trainer listens up to level 10, to 30 with the second badge, 50 with the fourth, 70 with
-- the sixth and always with the eighth. Above that, L being the limit and v its own level:
--   rand256 * (v + L) / 256 below L        it obeys
--   the same roll again below L            it uses another of its moves instead
--   rand256 below v - L                    it takes a nap (not with a status, INSOMNIA, VITAL SPIRIT or an uproar)
--   the rest below v - L                   it will not obey and hurts itself, as in confusion
--   else                                   it does nothing
local Strings = require("src.core.Strings")
local M = {}
local BADGES = { { 0x827, math.huge }, { 0x825, 70 }, { 0x823, 50 }, { 0x821, 30 } }

function M.limit(save)
  for _, row in ipairs(BADGES) do if save and save.flags and save.flags[("FLAG_G3_%04X"):format(row[1])] then return row[2] end end
  return 10
end

-- nil: it does as it is told. false: it does not. A move: what it uses instead.
function M.check(battle, user, target, action)
  if not (user.isPlayer and not user.ally and user.mon.traded and action.id) or require("src.core.GameVersion").get() ~= "adventure_red" then return nil end
  if battle.kind ~= "wild" and battle.kind ~= "trainer" then return nil end
  local limit, level = M.limit(battle.game and battle.game.save), user.mon.level
  if level <= limit then return nil end
  local function listens() return math.floor(battle.rng(0, 255) * (level + limit) / 256) < limit end
  if listens() then return nil end
  local who = require("src.battle.BattleText").displayName(user)
  if user.mon.status == "SLP" and (action.id == "SNORE" or action.id == "SLEEP_TALK") then
    battle:sayNext(Strings("%s ignored\norders while asleep!", who)); return false
  end
  local function idle()
    local lines = { require("src.core.Strings").source("%s is\nloafing around!"), require("src.core.Strings").source("%s won't\nobey!"), "%s turned away!", require("src.core.Strings").source("%s pretended\nnot to notice!") }
    battle:sayNext(Strings(lines[battle.rng(0, 3) + 1], who)); return false
  end
  if listens() and action.id ~= "FOCUS_PUNCH" then
    local others = {}
    for i, m in ipairs(user.curMoves) do
      local def = battle.data.moves[m.id]
      if m ~= action and m.id ~= action.id and (m.pp or 0) > 0 and user.disabledSlot ~= i and not battle:tauntBlocks(user, def) then others[#others + 1] = m end
    end
    if #others == 0 then return idle() end
    battle:sayNext(Strings("%s ignored\norders!", who))
    return others[battle.rng(1, #others)]
  end
  local over, roll = level - limit, battle.rng(0, 255)
  if roll < over then
    local ability, loud = require("src.battle.Abilities").of(user), false
    for _, b in battle:activeBattlers() do if b and b.uproarTurns then loud = true end end
    if not user.mon.status and ability ~= "INSOMNIA" and ability ~= "VITAL_SPIRIT" and not loud then
      battle:sayNext(Strings("%s began to nap!", who))
      user.mon.status, user.sleepTurns = "SLP", battle.rng(2, 5)
      return false
    end
  end
  if roll - over >= 0 and roll - over < over or roll < over then
    battle:sayNext(Strings("%s won't\nobey!", who))
    local hurt = battle:computeDamage(user, user, { id = "CONFUSED", power = 40, type = "NORMAL", accuracy = 100 },
      { rng = battle.rng, forceCrit = false, typeless = true, screens = target })
    battle:sayNext(battle:romText("_HurtItselfText", "It hurt itself in\nits confusion!"))
    battle:applyDamage(user, hurt); battle:drainNext()
    if user.mon.hp <= 0 then battle:onFaint(user) end
    return false
  end
  return idle()
end

return M
