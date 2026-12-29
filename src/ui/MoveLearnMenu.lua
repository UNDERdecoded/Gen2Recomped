-- "Which move should be forgotten?",  replaces a move when a Pokémon with
-- four moves learns a new one (engine/pokemon/learn_move.asm).  Opens
-- with the TryingToLearnText "Delete an older move...?" YES/NO; HM moves
-- can't be forgotten; B / CANCEL gives up on the new move.

local Font = require("src.render.Font")
local Strings = require("src.core.Strings")

local MoveLearnMenu = {}
MoveLearnMenu.__index = MoveLearnMenu

local CURSOR = 0xED

-- data/moves/hm_moves.asm (IsMoveHM); Gen2 adds WHIRLPOOL and WATERFALL.
-- The fallback only: WHICH MOVES ARE HMs IS A PROPERTY OF THE DATASET, not
-- of this screen.  Emerald's eight are CUT, FLY, SURF, STRENGTH, FLASH,
-- ROCK SMASH, WATERFALL and DIVE -- so with this list alone a Gen 3 player
-- could delete DIVE to make room for a level-up move and be sealed out of
-- Sootopolis, while WHIRLPOOL, an ordinary move there, could not be
-- forgotten at all.  constants.machines carries kind = "HM" straight from
-- gTMHMMoves, so ask it whenever the loaded game has one.
local HM_MOVES = {
  CUT = true, FLY = true, SURF = true, STRENGTH = true, FLASH = true,
  WHIRLPOOL = true, WATERFALL = true,
}

-- GEN 2 has no constants.machines: its machines are ITEMS carrying
-- machine = { kind, move } (RomExtractorGen2, counted from the cartridge's
-- own TM pocket code -- Gen2MachineCounts).  Prism's HMs include ROCK SMASH
-- and not FLASH, Polished Crystal's leave FLASH a TM, so the fixed list above
-- protected the wrong moves on both (round 115).
local function gen2ItemHMs(game)
  if not require("src.core.GameVersion").isGen2() then return nil end
  local out, any = {}, false
  for _, def in pairs((game.data and game.data.items) or {}) do
    local m = type(def) == "table" and def.machine
    if type(m) == "table" and m.kind == "HM" and m.move then
      out[m.move] = true
      any = true
    end
  end
  return any and out or nil
end

-- -- g345learn1: GEN 4 AND 5 have no constants.machines either, and their
-- moves are NUMBERS -- so the name list below never matched one and an HM
-- (CUT = 15 ...) could be forgotten on Platinum, HGSS and Black / White.
--   Black / White: items carry machine = { hm = true, move = n } (HM01-06)
--   Platinum / HGSS: constants.tmhmMoves is sTMHMMoves, 92 TMs then 8 HMs
-- G345LEARN1=0 = the old name list.
local function gen45HMs(game)
  if os.getenv("G345LEARN1") == "0" then return nil end
  local okV, V = pcall(require, "src.core.GameVersion")
  local gen = okV and V.generation and V.get and V.generation(V.get())
  if gen ~= 4 and gen ~= 5 then return nil end
  local data = game.data
  local out, any = {}, false
  for _, def in pairs(data.items or {}) do
    local m = type(def) == "table" and def.machine
    if type(m) == "table" and (m.hm == true or m.kind == "HM") and m.move then
      out[m.move] = true
      any = true
    end
  end
  local list = data.constants and data.constants.tmhmMoves
  if not any and type(list) == "table" and #list == 100 then
    for i = 93, 100 do
      if list[i] then out[list[i]] = true; any = true end
    end
  end
  return any and out or nil
end

local function hmMoves(game)
  -- Adventure Red's IsMoveHm (08125A90) answers no for every move: any move can be forgotten
  if require("src.core.GameVersion").get() == "adventure_red" then return {} end
  local machines = game and game.data and game.data.constants
                   and game.data.constants.machines
  if type(machines) ~= "table" then
    return (game and game.data and (gen2ItemHMs(game) or gen45HMs(game))) or HM_MOVES -- g345learn1
  end
  local out, any = {}, false
  for _, entry in pairs(machines) do
    if type(entry) == "table" and entry.kind == "HM" and entry.move then
      out[entry.move] = true
      any = true
    end
  end
  return any and out or HM_MOVES
end
MoveLearnMenu.hmMoves = hmMoves

function MoveLearnMenu.new(game, mon, newMoveId, onDone)
  local self = setmetatable({}, MoveLearnMenu)
  self.game = game
  self.mon = mon
  self.newMoveId = newMoveId
  self.onDone = onDone
  self.index = 1
  -- forget-list UI only after TryingToLearn YES (learn_move.asm .loop)
  self.selecting = false
  return self
end

function MoveLearnMenu:monName()
  return self.mon.nickname or self.game.data.pokemon[self.mon.species].name
end

-- TryingToLearnText + yes/no (learn_move.asm TryingToLearn): NO offers
-- AbandonLearning, whose own NO loops back here (DontAbandonLearning).
-- Use TextBox opts.choice so YES/NO overlays the still-visible prompt;
-- pushing ChoiceBox from onDone pops the text first and leaves YES/NO
-- on "Which move should be forgotten?" (#173).
function MoveLearnMenu:enter()
  local TextBox = require("src.render.TextBox")
  local game = self.game
  local mdef = game.data.moves[self.newMoveId]
  local name = self:monName()
  self.selecting = false
  game.stack:push(TextBox.new(game,
    Strings("%s is\ntrying to learn\v%s!\fBut, %s\ncan't learn more\vthan 4 moves!\f",
            name, mdef.name, name) ..
    Strings("Delete an older\nmove to make room\vfor %s?", mdef.name),
    nil, {
      choice = function(yes)
        if yes then
          self.selecting = true
        else
          self:confirmAbandon()
        end
      end,
    }))
end

function MoveLearnMenu:update(dt)
  if not self.selecting then return end
  local input = self.game.input
  local n = #self.mon.moves + 1 -- moves + CANCEL
  if input:wasPressed("up") then
    self.index = self.index > 1 and self.index - 1 or n
  elseif input:wasPressed("down") then
    self.index = self.index < n and self.index + 1 or 1
  elseif input:wasPressed("b") then
    self:confirmAbandon()
  elseif input:wasPressed("a") then
    if self.index > #self.mon.moves then
      self:confirmAbandon()
    else
      local old = self.mon.moves[self.index]
      if hmMoves(self.game)[old.id] then
        -- HMCantDeleteText, then back to the forget list
        local TextBox = require("src.render.TextBox")
        self.game.stack:push(TextBox.new(self.game,
          Strings("HM techniques\ncan't be deleted!")))
        return
      end
      local mdef = self.game.data.moves[self.newMoveId]
      self.mon.moves[self.index] = { id = self.newMoveId, pp = mdef.pp }
      self.forgot = self.game.data.moves[old.id].name
      self:finish(true)
    end
  end
end

-- AbandonLearning (learn_move.asm): "Abandon learning MOVE?" YES/NO
-- before giving up; NO returns to the TryingToLearn prompt
-- (DontAbandonLearning)
function MoveLearnMenu:confirmAbandon()
  local TextBox = require("src.render.TextBox")
  local game = self.game
  local mdef = game.data.moves[self.newMoveId]
  self.selecting = false
  game.stack:push(TextBox.new(game,
    Strings("Abandon learning\n%s?", mdef.name), nil, {
      choice = function(yes)
        if yes then self:finish(false) else self:enter() end
      end,
    }))
end

function MoveLearnMenu:finish(learned)
  local TextBox = require("src.render.TextBox")
  local game = self.game
  local name = self:monName()
  local mdef = game.data.moves[self.newMoveId]
  self.selecting = false
  game.stack:pop()
  local msg
  if learned then
    -- OneTwoAndText/PoofText/ForgotAndText
    msg = Strings("1, 2 and... Poof!\f%s forgot\n%s!\fAnd...\f%s learned\n%s!",
                  name, self.forgot, name, mdef.name)
  else
    -- DidNotLearnText
    msg = Strings("%s\ndid not learn\v%s!", name, mdef.name)
  end
  game.stack:push(TextBox.new(game, msg, function()
    if self.onDone then self.onDone(learned) end
  end))
end

function MoveLearnMenu:draw()
  if not self.selecting then return end
  -- single-spaced move list box (TryingToLearn: TextBoxBorder at 4,7)
  -- plus the port's extra CANCEL row
  Font.drawBox(4, 5, 16, 7)
  love.graphics.setColor(0, 0, 0, 1)
  for i, mv in ipairs(self.mon.moves) do
    Font.draw(self.game.data.moves[mv.id].name, 48, (5 + i) * 8)
  end
  Font.draw(Strings("CANCEL"), 48, (6 + #self.mon.moves) * 8)
  Font.drawCode(CURSOR, 40, (5 + self.index) * 8)
  -- WhichMoveToForgetText in the bottom dialogue box
  Font.drawBox(0, 12, 20, 6)
  Font.draw(Strings("Which move should"), 8, 14 * 8)
  Font.draw(Strings("be forgotten?"), 8, 16 * 8)
  love.graphics.setColor(1, 1, 1, 1)
end

return MoveLearnMenu
