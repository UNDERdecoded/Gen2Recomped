-- Round 118: a CUTSCENE_ORCHESTRATOR does not run under a message (EntityDisabled's message rule).
--
-- CARTRIDGE BEHAVIOUR (src/entity.c, src/script.c, src/object/cutsceneOrchestrator.c; checked against the USA build):
--   * EntityDisabled: an entity past action 0 is not updated when the highest of the event / entity priorities -- at
--     least PRIO_MESSAGE (2) while gMessage is active -- is above its updatePriority.
--   * An object starts at gPrioritiesDefault[OBJECT] = PRIO_PLAYER (1), so a CUTSCENE_ORCHESTRATOR ($69) is frozen
--     while a message is up; its script goes on when the message has closed.  Scripts raise it with SetPriorityMessage
--     (2), SetPriorityHighest (PRIO_NO_BLOCK 3), SetPriorityPlayerEvent (6), RequestPriorityOverPlayer (3, the old
--     value kept; RevokePriorityOverPlayer puts it back).
--   * Witch Hut after Kinstone 20 (script_CutsceneOrchestratorPotionRed, and the blue one): MessageFromTargetTable
--     with a Yes / No choice and then CheckTextboxResult with no WaitUntilTextboxCloses between -- the freeze is what
--     makes the script read the answer.  The port ran every script under a text box: the orchestrator read the old
--     choice at once and went on to BuyItem before Link had answered.
-- PORT: only CUTSCENE_ORCHESTRATOR objects are held (the port's NPC / other object scripts keep the round-1 model,
--   "scripts every frame, even under a text box"); the hold is one anchored condition in Field:update's entity loop.
--   The priority natives (Native.lua's no-ops, Story46's two) are wrapped to record the entity's priority.
-- SIMPLIFIED: the event / entity priority requests of other entities (gPriorityHandler) are not modelled; only the
--   message rule is.
local M = {}

M.CUTSCENE_ORCHESTRATOR = 0x69
M.PRIO_PLAYER, M.PRIO_MESSAGE, M.PRIO_NO_BLOCK, M.PRIO_PLAYER_EVENT = 1, 2, 3, 6
M.N_SET_MESSAGE, M.N_SET_PLAYER_EVENT, M.N_SET_HIGHEST = 0x0807F348, 0x0807F354, 0x0807F360
M.N_REQUEST_OVER_PLAYER, M.N_REVOKE_OVER_PLAYER = 0x0807FBC4, 0x0807FBCC

-- the entity's updatePriority (gPrioritiesDefault[OBJECT] until a script raises it)
function M.priority(e)
  return e.prio118 or M.PRIO_PLAYER
end

-- EntityDisabled's message rule for an orchestrator; the first update (action 0, InitScriptForNPC) always runs
function M.blocked(f, e)
  if e.kind ~= 6 or e.id ~= M.CUTSCENE_ORCHESTRATOR then return false end
  if not e.ran118 then e.ran118 = true return false end
  if not f.textbox then return false end
  return M.priority(e) < M.PRIO_MESSAGE
end

-- the priority natives record the entity's priority (their earlier port behaviour kept)
function M.install(N)
  if not N or N.prio118 then return end
  N.prio118 = true
  local function wrap(addr, fn)
    local old = N[addr]
    N[addr] = function(f, e, ...)
      if e then fn(e) end
      if old then return old(f, e, ...) end
    end
  end
  wrap(M.N_SET_MESSAGE, function(e) e.prio118 = M.PRIO_MESSAGE end)
  wrap(M.N_SET_PLAYER_EVENT, function(e) e.prio118 = M.PRIO_PLAYER_EVENT end)
  wrap(M.N_SET_HIGHEST, function(e) e.prio118 = M.PRIO_NO_BLOCK end)
  wrap(M.N_REQUEST_OVER_PLAYER, function(e) e.prioPrev118 = M.priority(e); e.prio118 = M.PRIO_NO_BLOCK end)
  wrap(M.N_REVOKE_OVER_PLAYER, function(e) e.prio118 = e.prioPrev118 or M.PRIO_PLAYER end)
end

do
  local ok, Native = pcall(require, "src.zelda.tmc.Native")
  if ok and type(Native) == "table" then
    pcall(require, "src.zelda.tmc.Story46") -- its two natives first, so the wrap keeps them
    M.install(Native.N)
  end
end

return M
