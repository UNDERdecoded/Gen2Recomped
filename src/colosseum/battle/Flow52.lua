-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE INTRO'S "GO! ..." / "... SENT OUT ..." LINE GOES UP WITH THE THROW (round 52, start.dol USA).
--
-- The intro 0x8020CA98, per side (Intro38 has the order): 0x801FBC20(.., 1) starts the trainer's THROW, then
-- 0x8020CFE0(.., r9 = 1) puts the side's line up through 0x802624CC -> 0x80106394(id, 1, 1) and returns at once
-- (no wait for the text or a button), then 0x801FBC20(.., 2) waits for the THROW and each POKeMON's send-out
-- (0x80208C18 phases 1-4) runs; the next side's line replaces it. The line ids: 0x7673 / 0x7674 (one / two
-- POKeMON, the other side), 0x7678 / 0x7679 (the player's side), 0x7670 / 0x7671 (no trainer name).
-- The port queued the line AFTER the side's send-out ("appear" then "msg"): the line typed and held 1.1 s once the
-- run had ended - about 1.6 s per side added to the opening. Now the line that follows an opening "appear" is
-- shown when that "appear" starts and types while the send-out runs; the "appear" ends when the send-out has
-- ended AND the line is fully printed (the line is short; the run is longer).
-- RECONSTRUCTED: nothing beyond the order (the typing speed is the port's BA.TYPE_SPEED).
-- No game data here.

local M = {}
M.ON = true
M.stats = { attached = 0, shown = 0 }

local function lineIds(BA)
  local T = BA.TEXT or {}
  return { [T.GO1 or -1] = true, [T.GO2 or -1] = true, [T.SENT1 or -1] = true, [T.SENT2 or -1] = true }
end

-- the opening queue: an "appear" directly followed by its side's line -> the line rides on the "appear"
function M.attach(BA, queue)
  local ids = lineIds(BA)
  local i, n = 1, 0
  while i < #queue do
    local e, nx = queue[i], queue[i + 1]
    if e.t == "command" then break end
    if e.t == "appear" and nx and nx.t == "msg" and ids[nx.id] and not e.line52 then
      e.line52 = nx
      table.remove(queue, i + 1)
      n = n + 1
    end
    i = i + 1
  end
  M.stats.attached = M.stats.attached + n
  return n
end

function M.install(BA)
  BA = BA or require("src.colosseum.battle.BattleApp")
  if BA._flow52 then return end
  BA._flow52 = true
  local oNext, oDone = BA.next, BA.eventDone
  function BA:next(...)
    -- the first event of a battle: every opening rule (Intro38's order, the trainer's line, the Shadow line) is in
    if M.ON and not rawget(self, "_flow52q") and type(self.queue) == "table" then rawset(self, "_flow52q", true); pcall(M.attach, BA, self.queue) end
    local r = oNext(self, ...)
    local e = self.cur
    if e and e.line52 and self.line then
      self.msg = { text = self:line(e.line52.id, e.line52.vars), t = 0 }
      e.msg52 = self.msg
      M.stats.shown = M.stats.shown + 1
    end
    return r
  end
  -- the line types while the "appear" runs (the send-out's own eventDone wrapper, fx/SnagFx1, does not call the
  -- port's typing step): every update moves it on
  local oUpdate = BA.update
  function BA:update(dt, ...)
    local e = self.cur
    local m = e and e.msg52
    if m and m == self.msg then
      m.t = math.max(m.t or 0, (self.t or 0) - (e.t0 or self.t or 0)) -- the battle clock (BA:update can run more than once a frame)
      if math.floor(m.t * (BA.TYPE_SPEED or 50)) >= #(m.text or "") then m.full = true end
    end
    return oUpdate(self, dt, ...)
  end
  function BA:eventDone(e, dt)
    local done = oDone(self, e, dt)
    local m = e and e.msg52
    if done and m and not m.full then return false end -- the line is printed before the next side starts
    return done
  end
end

return M
