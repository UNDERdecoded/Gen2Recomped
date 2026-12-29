-- ADVENTURE RED'S AUTOSAVE.  It writes to a file of its own beside the save (<slot>.auto), so it can never replace the save the
-- player made; CONTINUE asks which of the two to load when the autosave is further on (src/ui/Gen3MainMenu.lua).
-- When: a chapter opens or closes, a new place is entered (at most once a minute), and otherwise every five minutes.  It waits
-- for a moment when nothing is going on: no scene, no step, no battle, no menu.
local M = {}

M.PLACE_GAP, M.IDLE_GAP, M.NOTICE = 60, 300, 90

local function clock() return love and love.timer and love.timer.getTime() or os.clock() end

--- Ask for an autosave at the next quiet moment.
function M.ask(ow) M.wanted = true; if ow then M.map = ow.map and ow.map.id or M.map end end

--- Is nothing going on, so that a game loaded from here goes on as if it had never stopped?
function M.quiet(game, ow)
  local p = ow.player
  if game.stack:top() ~= ow or not (p and ow.map) or p.moving or p.inputLocked then return false end
  if ow.runner and ow.runner:isRunning() or ow.scriptMoves and #ow.scriptMoves > 0 then return false end
  if ow.engaging or ow.emote or ow.teleportOut or ow.whirlSpin or ow.transitioning or ow.fieldMoveAnim then return false end
  return not (ow.pendingScripts and ow.pendingScripts[1]) and #((game.save or {}).party or {}) > 0
end

--- Once a frame, from the overworld's own update.
function M.tick(game, ow)
  if M.notice then M.notice = M.notice > 1 and M.notice - 1 or nil end
  if os.getenv("POKEPORT_DRIVER") and not M.FORCE then return end   -- a test run keeps its hands off the save folder
  local id, now = ow.map and ow.map.id, clock()
  if M.save ~= game.save then M.save, M.map, M.last, M.wanted = game.save, id, now, nil end   -- a game was just begun or loaded
  local since = now - (M.last or now)
  if id ~= M.map then
    M.map = id
    if since >= M.PLACE_GAP then M.wanted = true end
  end
  if not (M.wanted or since >= M.IDLE_GAP) or not M.quiet(game, ow) then return end
  M.wanted, M.last = nil, now
  if game:writeAutosave() then M.notice = M.NOTICE end
end

--- "Saved" in the corner for a second and a half.
function M.draw()
  if not M.notice then return end
  local S = require("src.ui.ArStyle")
  local slide = math.max(0, M.notice - (M.NOTICE - 8)) * 6 + math.max(0, 8 - M.notice) * 6
  S.chip("Autosaved", S.GREEN, 180 + slide, 144)
  love.graphics.setColor(1, 1, 1, 1)
end

return M
