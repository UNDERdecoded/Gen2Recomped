-- Round 111: Minish Link is not an interaction partner for the people of the big world.  Found in a spot check
-- (r55_h_minish, area $22 room 6): Minish Link pressed A next to a townsperson and got her whole dialogue
-- (TEXT_TOWN8 $10), and the fusion bubble showed over her.
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc src/playerUtils.c sub_080784E4 / AddInteractable*, src/script.c
-- MakeInteractableAsMinish, src/npc/*.c):
--   * Every interactable registers with a type.  With PL_MINISH set, sub_080784E4 skips INTERACTION_TALK (1),
--     INTERACTION_OPEN_CHEST, INTERACTION_LIFT_SHOP_ITEM and INTERACTION_CHECK; INTERACTION_TALK_MINISH (7) answers
--     only to Minish Link; INTERACTION_FUSE (2) answers to both.
--   * The NPCs' own code registers INTERACTION_TALK (AddInteractableWhenBigObject / AddInteractableWhenBigFuser: the
--     townspeople, Gorons, Minish of the Minish-scale rooms, ...).  The exceptions: CAT $2C, COW $31, DOG $35,
--     CUCCO $54, CUCCO_CHICK $55 and EPONA $1F switch to AddInteractableAsMinishFuser (type 7) while Link is Minish;
--     NPC_UNK_4E uses AddInteractableFuser (type 2); a script's MakeInteractableAsMinish ($0807F924, e.g.
--     script_SmallTownMinish) registers type 7, its ScriptCommand_AddInteractableFuser ($58: the Castor Wilds
--     statues) type 2; ScriptCommand_AddInteractableWhenBigObject / _WhenBigFuser ($53 / $55) type 1 again (an
--     entity has one entry: the last registration wins).
--   * The fusion bubble (CAMERA_TARGET) and L follow the same gPossibleInteraction.
-- PORT: every NPC is `talkable`; while Link is Minish an NPC answers (A / R, the bubble, L) only when its id is one of
-- the exceptions above or its last registration was type 7 / 2 (e.minishTalk111).  Objects keep the port's rule
-- (Field:tryInteract already skips kind 6 for Minish Link).
local M = {}
M.MINISH_NPCS = { [0x1F] = true, [0x2C] = true, [0x31] = true, [0x35] = true, [0x54] = true, [0x55] = true, [0x4E] = true }
M.MAKE_AS_MINISH = 0x0807F924

function M.answers(e, player)
  if not (player and player.minish) then return true end
  if not e or e.kind ~= 7 then return true end
  return e.minishTalk111 == true or M.MINISH_NPCS[e.id or -1] == true
end

-- run fn with the NPCs Minish Link cannot talk to made non-talkable
local function masked(f, player, fn, ...)
  if not (f and f.entities and player and player.minish) then return fn(...) end
  local off = {}
  for _, e in ipairs(f.entities) do
    if e.talkable and not M.answers(e, player) then off[#off + 1] = e e.talkable = false end
  end
  local ok, r = pcall(fn, ...)
  for _, e in ipairs(off) do e.talkable = true end
  if not ok then error(r, 0) end
  return r
end
M.masked = masked

do
  local Field = require("src.zelda.tmc.Field")
  if not Field._tryInteract111 then
    Field._tryInteract111 = Field.tryInteract
    Field.tryInteract = function(self, player, ...)
      return masked(self, player, Field._tryInteract111, self, player, ...)
    end
  end
  local FB = require("src.zelda.tmc.FuseBubble")
  if not FB._update111m then
    FB._update111m = FB.update
    FB.update = function(field, ...)
      return masked(field, field and field.player, FB._update111m, field, ...)
    end
  end
  local K = require("src.zelda.tmc.Kinstone")
  if not K._openFuse111 then
    K._openFuse111 = K.openFuse
    K.openFuse = function(self, ...)
      local f = self.field
      return masked(f, f and f.player, K._openFuse111, self, ...)
    end
  end
  -- MakeInteractableAsMinish
  require("src.zelda.tmc.Native").N[M.MAKE_AS_MINISH] = function(f, e)
    if e then e.talkable = true e.minishTalk111 = true end
  end
  -- the script commands' registrations
  local C = require("src.zelda.tmc.Script").commands
  if not M._cmd111 then
    M._cmd111 = true
    for op, v in pairs({ [0x53] = false, [0x55] = false, [0x58] = true }) do
      local c0 = C[op]
      if c0 then C[op] = function(e, ...) local r = c0(e, ...) if e then e.minishTalk111 = v end return r end end
    end
  end
end

return M
