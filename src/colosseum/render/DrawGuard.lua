-- KYOGRE round 2 (the DIVE crash, user-facing: "Cannot render a Canvas to itself" in Field.draw3d): the field's draws
-- (Field.draw3d, HmGround.draw3d, RoadPatch.draw3d) run many passes inside pcall. A pass that does g.push("all"), binds
-- something and then errors before its g.pop() leaves the graphics stack one level deep too many; the draw's own g.pop()
-- then restores THAT pass's state - the field's canvas still bound - and the final g.draw(self.canvas) draws the canvas
-- into itself (the app stops; with the canvas bound, present() refuses too). Seen: QuestMarkers.draw3d on a person
-- without a skin, on the sea while surfing / diving and in HOLLOWMERE.
--
-- DrawGuard.depth() at a draw's start, DrawGuard.unwind(d0) before it blits its canvas: pops whatever a failed pass left
-- (the state - and so the bound canvas - is back to what it was before the draw's own push), so one broken pass can never
-- stop the app or leak a stack level per frame.
local M = {}

M.stats = { unwound = 0, frames = 0, lastDepth = 0 }

function M.depth()
  local g = love.graphics
  return (g.getStackDepth and g.getStackDepth()) or 0
end

-- pop back to d0 (the depth recorded before the draw's own push); returns the levels popped
function M.unwind(d0)
  local g = love.graphics
  if not g.getStackDepth then return 0 end
  local n = 0
  while g.getStackDepth() > (d0 or 0) and n < 64 do g.pop(); n = n + 1 end
  if n > 0 then
    M.stats.unwound = M.stats.unwound + n
    M.stats.frames = M.stats.frames + 1
    M.stats.lastDepth = n
  end
  return n
end

-- run a pass like pcall, then pop whatever it left (a pass that errors between its push and pop)
function M.pcall(fn, ...)
  local d0 = M.depth()
  local res = { pcall(fn, ...) }
  M.unwind(d0)
  return unpack(res)
end

return M
