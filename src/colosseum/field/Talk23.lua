-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ONE MESSAGE WINDOW, ONE TALK AT A TIME (round 23).
-- Round 22's "talk thread busy for minutes after battle 27" was found in the
-- real app (scratch r23 run d23f): A pressed while the Cipher Peon's talk
-- thread was still running started a SECOND talk to him; its first message
-- opened a box over the one another thread had open (FieldEvents.openText
-- replaced the box, so the replaced thread's onClose never ran) and a thread
-- stayed blocked on a message no window showed. Two fixes, RECONSTRUCTED from
-- the game's behaviour (one message window; A does not start a talk while an
-- event runs):
--   * a message asked for while a box is up waits its turn (a queue) and
--     opens when the box closes - no thread loses its window;
--   * A starts no talk / interaction while a talk thread is still running
--     (it still pages the box when one is up).

local M = {}
M.stats = { queued = 0, refused = 0 }

function M.install()
  local E = require("src.colosseum.field.FieldEvents")
  if E._talk23 then return end
  E._talk23 = true
  local openText, closeBox, pressA = E.openText, E.closeBox, E.pressA
  E.openText = function(self, id, speaker, onClose)
    if self.box then
      self.queue23 = self.queue23 or {}
      local q = self.queue23
      q[#q + 1] = { id = id, speaker = speaker, onClose = onClose, sp = self.speaker, codes = self.msgCodes }
      self.speaker, self.msgCodes = nil, nil
      M.stats.queued = M.stats.queued + 1
      return true
    end
    return openText(self, id, speaker, onClose)
  end
  E.closeBox = function(self, ...)
    local r = closeBox(self, ...)
    local q = self.queue23
    while q and #q > 0 and not self.box do
      local e = table.remove(q, 1)
      self.speaker, self.msgCodes = e.sp, e.codes
      if not openText(self, e.id, e.speaker, e.onClose) and e.onClose then e.onClose() end
    end
    return r
  end
  E.pressA = function(self, ...)
    if not self.box and not self.phase then
      local sc = self.f and self.f.scripts
      local th = sc and sc.talk
      if th and th.state ~= "done" then M.stats.refused = M.stats.refused + 1; return true end
    end
    return pressA(self, ...)
  end
end

return M
