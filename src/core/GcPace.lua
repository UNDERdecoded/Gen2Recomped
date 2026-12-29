-- PACED MEMORY CLEAN-UP (Adventure Red in 3D).
--
-- LuaJIT's collector pays off its whole debt inside one `collectgarbage("step")`: after a map's 3D file is read (tens of megabytes of
-- strings at once) that single call ran 40 to 70 ms, one visible stutter at nearly every map border.  Here the collector's own schedule
-- is switched off and it is walked by hand, a slice of a frame at a time; a finished cycle rests until the heap has grown again.
local M = { SLICE = 0.0012, base = nil, resting = false }
local clock = (love and love.timer and love.timer.getTime) or os.clock

function M.step()
  local gc = collectgarbage
  local heap = gc("count")
  if M.resting then
    if heap < M.base * 1.12 + 8192 then return end
    M.resting = false
  end
  -- far behind (a run of big maps): work harder, still well inside a frame
  local over = M.base and heap / M.base or 1
  local slice = over > 2.2 and 0.010 or over > 1.6 and 0.004 or M.SLICE
  local stop = clock() + slice
  repeat
    if gc("step", 1) then
      M.base, M.resting = gc("count"), true
      break
    end
  until clock() >= stop
  M.base = M.base or heap
  gc("stop")          -- no debt builds up between two frames; `release` hands the collector back
  M.held = true
end

--- The collector's normal schedule again (another game, the launcher, a long import).
function M.release()
  if M.held then M.held, M.resting, M.base = nil, false, nil; collectgarbage("restart") end
end

return M
