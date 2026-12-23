-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- upd6: A GET THAT NEVER BLOCKS THE FRAME.
--
--   local job = AsyncGet.start(url, userAgent[, accept])
--   each frame: local done, body, why = job:poll()   -- done == false while running
--
-- One love.thread per request (src/net/http_get_worker.lua) running the same
-- HostShell.httpGet the launcher used to call on the main thread -- the
-- launcher's news fetch was two of those in a row inside love.update, up to
-- 2 x 40 s of "Not Responding" with a slow or missing network. Without
-- love.thread (a headless test) the GET runs inline on the first poll, which
-- is what callers did before.

local AsyncGet = {}

local seq = 0

function AsyncGet.start(url, userAgent, accept)
  local job = { url = url, ua = userAgent, accept = accept }
  if love and love.thread and love.thread.newThread then
    seq = seq + 1
    local name = ("asyncget_%d_%d"):format(seq, math.floor((love.timer and love.timer.getTime() or os.time()) * 1000) % 100000)
    local ok, th = pcall(love.thread.newThread, "src/net/http_get_worker.lua")
    if ok and th and pcall(function() th:start(name, url, userAgent or "", accept or "") end) then
      job.thread, job.channel = th, love.thread.getChannel(name)
    end
  end
  function job:poll()
    if self.done then return true, self.body, self.why end
    if self.channel then
      local m = self.channel:pop()
      if not m then
        local err = self.thread:getError()
        if not err then return false end
        m = { ok = false, why = "thread: " .. tostring(err) }
      end
      self.done, self.body, self.why = true, m.ok and m.body or nil, (not m.ok) and m.why or nil
      return true, self.body, self.why
    end
    local HostShell = require("src.core.HostShell")
    local okG, body, why = pcall(HostShell.httpGet, self.url, self.ua, self.accept)
    self.done = true
    if okG and type(body) == "string" then self.body = body else self.why = tostring(okG and why or body) end
    return true, self.body, self.why
  end
  return job
end

return AsyncGet
