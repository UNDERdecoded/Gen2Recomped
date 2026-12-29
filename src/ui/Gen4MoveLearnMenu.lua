-- -- g4stone1: LEARNING A MOVE OVER A FULL SET, on Platinum and HeartGold /
-- SoulSilver, in their own words on their own screens.
--
-- Reported for Black / White ("when a pokemon learns a move ... not showing
-- the correct art menu"), and the same was true here: with no Gen 4 route,
-- Screens handed "MoveLearnMenu" on a Platinum / HGSS cache to the GAME BOY
-- screen -- pokered's list in a Game Boy box and its "1, 2 and... Poof!".
--
-- The cartridge (field: a TM / HM, a Rare Candy, an evolution's move, a
-- tutor) asks in the message window, then opens the summary's moves page in
-- its select-move mode (SUMMARY_MODE_SELECT_MOVE: the four moves and the one
-- being taught in a fifth row) to pick the one to forget:
--   Platinum  -> Gen4SummaryMenu `choose` (answered since g4stone1)
--   HGSS      -> HgssSummaryMenu `choose`
-- In a battle the pick is the bottom screen's battle party list
-- (BattleState:gen4LearnOnBottom wraps this screen's update and waits for
-- `selecting`), so in a battle the question ends in `selecting` rather than
-- the summary.
--
-- The words are the cartridge's: the party screen's bank in the field
-- (Platinum 453, HeartGold 300: wants to learn / stop teaching? / did not
-- learn / 1, 2, and... Poof! forgot... And... / learned -- FIELD below) and
-- the battle bank in a battle (Platinum 368, HeartGold 197, lines 1193-1202
-- in both). The same flow as Emerald's
-- (src/ui/Gen3MoveLearnMenu.lua, which this rides) and Black / White's
-- (src/ui/Gen5MoveLearnMenu.lua).

local G3 = require("src.ui.Gen3MoveLearnMenu")
local Strings = require("src.core.Strings")

local M = setmetatable({}, { __index = G3 })
M.__index = M

M.PARTY_BANK = { platinum = 453, hgss = 300 }
-- Platinum's bank 453 runs one line ahead of HeartGold's 300 here (read from
-- both caches: 453 line 52 / 300 line 53 "wants to learn the move ... Should a move
-- be deleted and replaced with ...?")
M.FIELD = {
  platinum = { tryingToLearn = { 52 }, stopTeaching = { 55 }, didNotLearn = { 58 },
               forgot = { 60 }, learned = { 61 } },
  hgss = { tryingToLearn = { 53 }, stopTeaching = { 56 }, didNotLearn = { 59 },
           forgot = { 61 }, learned = { 62 } },
}
M.BATTLE_BANK = { platinum = 368, hgss = 197 }
M.BATTLE = {
  hgss = { tryingToLearn = { 1193, 1194, 1195 }, stopTeaching = { 1197 }, didNotLearn = { 1198 },
           forgot = { 1199, 1200, 1201 }, learned = { 1202 } },
  platinum = { tryingToLearn = { 1193, 1194, 1195 }, stopTeaching = { 1197 }, didNotLearn = { 1198 },
               forgot = { 1199, 1200, 1201 }, learned = { 1202 } },
}

local function family(data)
  local v = data and data.gen4_version
  return (v and v.family == "hgss") and "hgss" or "platinum"
end

-- is a battle under this screen? (as Gen5MoveLearnMenu asks)
local function inBattle(game)
  local BS = package.loaded["src.battle.BattleState"]
  local states = game and game.stack and (game.stack.states or game.stack.stack)
  if not (BS and type(states) == "table") then return false end
  for _, s in ipairs(states) do
    local mt = getmetatable(s)
    if mt == BS or (mt and mt.__index == BS) then return true end
  end
  return false
end

function M.new(game, mon, newMoveId, onDone)
  local self = G3.new(game, mon, newMoveId, onDone)
  setmetatable(self, M)
  self.family = family(game and game.data)
  self.battle = inBattle(game)
  return self
end

-- one role's line(s), the Pokemon in slot 0 and the move (or `var2`) in
-- slot 1; "" when the cache has none of them
function M:romText(role, var2)
  local data = self.game and self.game.data
  local T = require("src.import.Gen4Text")
  local bank, lines
  if self.battle then
    bank, lines = M.BATTLE_BANK[self.family], (M.BATTLE[self.family] or {})[role]
  else
    bank, lines = M.PARTY_BANK[self.family], (M.FIELD[self.family] or {})[role]
  end
  if not (bank and lines) then return "" end
  local out = {}
  for _, n in ipairs(lines) do
    pcall(T.buffer, self.game, self:monName(), var2 or self:moveName())
    local okR, s = pcall(T.resolve, data, bank, n, self.game)
    if okR and type(s) == "string" then
      s = s:gsub("{[^}]*}", ""):gsub("[\v\f]+$", "")
      if s:find("%S") then out[#out + 1] = s end
    end
  end
  return table.concat(out, "\f")
end

function M:text(role, var2)
  local s = self:romText(role, var2)
  if s ~= "" then return s end
  return G3.fill(G3.line(self.game, role), self:monName(), var2 or self:moveName())
end

function M:say(role, onClose, opts)
  local TextBox = require("src.render.TextBox")
  self.game.stack:push(TextBox.new(self.game, self:text(role), onClose, opts))
end

-- In a battle the pick belongs to the bottom screen: BattleState's
-- gen4LearnOnBottom has put its own `update` on this instance and opens the
-- battle party list once `selecting` is set. Anywhere else, the summary.
function M:askOnSummary()
  if self.battle and rawget(self, "update") ~= nil then return false end
  return G3.askOnSummary(self)
end

-- the battle wrapper's name for "Stop trying to teach?"
function M:confirmAbandon() return self:confirmStop() end

-- An HM the summary handed back (HGSS's answers any of the four): refused,
-- then the same question again -- never a screen left with nothing to do
function M:forget(index)
  local moves = self.mon.moves or {}
  local old = moves[index]
  if old and require("src.ui.MoveLearnMenu").hmMoves(self.game)[old.id] then
    local TextBox = require("src.render.TextBox")
    self.game.stack:push(TextBox.new(self.game, Strings("HM moves can't be\nforgotten now."),
      function() if not self:askOnSummary() then self.selecting = true end end))
    return false
  end
  return G3.forget(self, index)
end

-- -- g345learn1: THE MOVE LEARNED INTO A FREE SLOT, in the cartridge's words
-- (a TM / HM, a Rare Candy, an evolution's move, a level-up in a battle): the
-- same "learned" line this screen ends on -- the party bank in the field
-- (Platinum 453 line 61, HGSS 300 line 62), the battle bank in a battle
-- (368 / 197 line 1202). nil off a Gen 4 cache or with no line in it, so the
-- caller keeps its own; reached through Gen5MoveLearnMenu.learnedLine, which
-- every free-slot caller already asks. G345LEARN1=0 = nil (the old line).
function M.learnedLine(game, monName, moveName, battle)
  if os.getenv("G345LEARN1") == "0" then return nil end
  local data = game and game.data
  local gen4 = data and data.isGen4Cache
  if not gen4 then
    local okV, V = pcall(require, "src.core.GameVersion")
    gen4 = okV and V.generation and V.get and V.generation(V.get()) == 4
  end
  if not gen4 then return nil end
  local o = setmetatable({ game = game, family = family(data), battle = battle and true or false }, M)
  o.monName = function() return tostring(monName) end
  o.moveName = function() return tostring(moveName) end
  local okR, s = pcall(o.romText, o, "learned")
  return (okR and type(s) == "string" and s ~= "") and s or nil
end

function M:finish(learned)
  local TextBox = require("src.render.TextBox")
  local game = self.game
  self.selecting = false
  game.stack:pop()
  local text
  if learned then
    text = self:text("forgot", self.forgot) .. "\f" .. self:text("learned")
  else
    text = self:text("didNotLearn")
  end
  game.stack:push(TextBox.new(game, text, function()
    if self.onDone then self.onDone(learned) end
  end))
end

return M
