-- Finish a render deadline without a chain of one-millisecond OS wakeups.
-- A short sleep can lose an entire scheduler slice on Windows. Yield most
-- of the budget once, then use the monotonic clock for the final <=2ms.
local Pacer={}
local FINISH_MARGIN=0.001
local MIN_SLEEP=0.001

function Pacer.waitUntil(deadline,timer,precise)
  while true do
    local remaining=deadline-timer.getTime()
    if remaining<=0 then return end
    if precise==false then
      timer.sleep(math.min(remaining,MIN_SLEEP))
    elseif remaining>FINISH_MARGIN+MIN_SLEEP then
      timer.sleep(remaining-FINISH_MARGIN)
    end
  end
end

return Pacer
