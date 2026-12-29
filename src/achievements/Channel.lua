-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ACHIEVEMENTS: the line protocol RecompLauncher's "Recomp Achievements" speaks
-- (ach1). Our own code, written from its documentation; no library, nothing
-- downloaded. One JSON object per line, both ways, over whatever
-- src/achievements/Transport.lua opened (a local pipe / socket on this machine).
--
-- It exists only when RecompLauncher started us (RL_SESSION is set). Nothing
-- here ever waits: the lines that matter (event, save_loaded, casual, lboard)
-- are kept in order for the whole session and told again from the start after a
-- dropped connection (duplicates are harmless there, a lost unlock is not);
-- presence is only the newest line, and is dropped while disconnected.
-- The session address and key are never logged.

local Json = require("src.link.Json")

local Channel = {}
Channel.__index = Channel

Channel.RETRY = 2          -- seconds between looks for the launcher
Channel.PRESENCE_EVERY = 5 -- seconds
Channel.MAX_JOURNAL = 2000
Channel.MAX_LINE = 1024 * 1024
Channel.WRITE_BUDGET = 16384 -- bytes a tick
Channel.READ_BUDGET = 65536

-- opts: open() -> conn | nil; game; version; now() -> seconds
-- conn: write(str) -> bytes taken | nil when dead; read(max) -> str ("" = nothing) | nil when dead; close()
function Channel.new(opts)
  return setmetatable({
    open = opts.open, now = opts.now, game = opts.game, version = opts.version,
    journal = {}, at = 1, replies = {}, inbuf = {}, inlen = 0, nextTry = 0,
    quiet = false, stats = { connects = 0, sent = 0, received = 0, garbage = 0 },
  }, Channel)
end

function Channel:connected() return self.conn ~= nil end

function Channel:push(msg)
  if #self.journal >= Channel.MAX_JOURNAL then return false end
  self.journal[#self.journal + 1] = Json.encode(msg) .. "\n"
  return true
end

function Channel:presence(text)
  if type(text) ~= "string" or text == "" or text == self.presText then return end
  self.presText, self.presNew = text, true
end

local function drop(self)
  if self.conn then pcall(self.conn.close, self.conn) end
  self.conn, self.cur, self.off = nil, nil, 0
  self.at, self.replies = 1, {}
  self.inbuf, self.inlen, self.skipping = {}, 0, nil
  self.quiet, self.list = false, nil
  if self.presText then self.presNew = true end
  self.nextTry = self.now() + Channel.RETRY
end
Channel._drop = drop

local function nextLine(self)
  if self.hello then
    self.hello = nil
    return Json.encode({ t = "hello", sdk = "gen2recomped-lua/1", console = "", memory = false,
      game = self.game, version = self.version }) .. "\n"
  end
  if #self.replies > 0 then return table.remove(self.replies, 1) end
  if self.at <= #self.journal then
    self.at = self.at + 1
    return self.journal[self.at - 1]
  end
  if self.presNew and self.now() >= (self.presAt or 0) then
    self.presNew, self.presAt = false, self.now() + Channel.PRESENCE_EVERY
    return Json.encode({ t = "presence", text = self.presText }) .. "\n"
  end
end

function Channel:handle(line)
  local msg = Json.decode(line)
  if type(msg) ~= "table" or type(msg.t) ~= "string" then
    if line:match("%S") then self.stats.garbage = self.stats.garbage + 1 end
    return
  end
  self.stats.received = self.stats.received + 1
  if msg.t == "quiet" then self.quiet = true
  elseif msg.t == "list" then
    self.list = type(msg.achievements) == "table" and msg.achievements or {}
  elseif msg.t == "peek" then
    -- source "events": there is no console memory to show
    if type(msg.seq) == "number" and #self.replies < 32 then
      self.replies[#self.replies + 1] = Json.encode({ t = "mem", seq = msg.seq, hex = "" }) .. "\n"
    end
  end
end

local function feed(self, data)
  local from = 1
  while true do
    local nl = data:find("\n", from, true)
    local part = data:sub(from, (nl or #data + 1) - 1)
    if not self.skipping then
      self.inbuf[#self.inbuf + 1] = part
      self.inlen = self.inlen + #part
      if self.inlen > Channel.MAX_LINE then
        self.skipping, self.inbuf, self.inlen = true, {}, 0
        self.stats.garbage = self.stats.garbage + 1
      end
    end
    if not nl then return end
    if self.skipping then self.skipping = nil
    else
      local line = table.concat(self.inbuf)
      self.inbuf, self.inlen = {}, 0
      self:handle(line)
    end
    from = nl + 1
  end
end

function Channel:tick()
  if not self.conn then
    if self.now() < self.nextTry then return end
    self.nextTry = self.now() + Channel.RETRY
    local conn = self.open()
    if not conn then return end
    self.conn, self.hello, self.cur, self.off, self.at = conn, true, nil, 0, 1
    self.stats.connects = self.stats.connects + 1
  end
  local got = self.conn:read(Channel.READ_BUDGET)
  if got == nil then return drop(self) end
  if got ~= "" then feed(self, got) end
  local budget = Channel.WRITE_BUDGET
  while budget > 0 do
    if not self.cur then
      self.cur, self.off = nextLine(self), 0
      if not self.cur then return end
    end
    local n = self.conn:write(self.cur:sub(self.off + 1, self.off + budget))
    if n == nil then return drop(self) end
    if n == 0 then return end -- a slow reader: the rest waits, the game does not
    self.off, budget = self.off + n, budget - n
    if self.off >= #self.cur then self.cur = nil; self.stats.sent = self.stats.sent + 1 end
  end
end

function Channel:close()
  if self.conn then pcall(self.tick, self); drop(self) end
end

return Channel
