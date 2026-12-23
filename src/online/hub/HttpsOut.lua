-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- OUTGOING HTTPS FROM THE LINK HUB (Discord's token endpoint, the CDN for
-- avatars, registering the bot's commands), without blocking the hub loop:
-- curl runs in the background (POSIX `sh ... &`) and writes its answer to
-- files the hub polls. Headers and bodies -- the client secret and the bot
-- token among them -- go through a curl config file (-K) in the hub's data
-- folder, never on a command line (`ps` would show it), and the files are
-- removed as soon as the answer is read.
--
--   local job = HttpsOut.start{ method, url, headers = {..}, body = "...", dir = tmpDir }
--   job:poll() -> nil (running) | { status = n, body = "..." } | false, why
--
-- HttpsOut.fake = function(req) -> { status, body } | nil, why   (tests: answered
-- on the first poll, no process started)

local HttpsOut = {}

HttpsOut.TIMEOUT = 20
HttpsOut.fake = nil

local Job = {}
Job.__index = Job

local counter = 0

local function quoteCfg(v) return '"' .. tostring(v):gsub("\\", "\\\\"):gsub('"', '\\"'):gsub("[\r\n]", "") .. '"' end

local function writeFile(path, text)
  local f = io.open(path, "wb")
  if not f then return false end
  f:write(text)
  f:close()
  return true
end

local function readFile(path)
  local f = io.open(path, "rb")
  if not f then return nil end
  local t = f:read("*a")
  f:close()
  return t
end

local function isWindows() return package.config:sub(1, 1) == "\\" end

function HttpsOut.start(req)
  if HttpsOut.fake then
    return setmetatable({ req = req, fake = true }, Job)
  end
  if type(req.url) ~= "string" or not req.url:match("^https://") then
    return setmetatable({ result = false, why = "https only" }, Job)
  end
  counter = counter + 1
  local dir = (req.dir or "."):gsub("\\", "/")
  local base = ("%s/https_%d_%d"):format(dir, os.time(), counter)
  local cfg = { "silent", "show-error", "max-time = " .. HttpsOut.TIMEOUT, "proto = \"=https\"",
                "request = " .. quoteCfg(req.method or "GET"), "url = " .. quoteCfg(req.url),
                "output = " .. quoteCfg(base .. ".out"), "write-out = \"%{http_code}\"" }
  for k, v in pairs(req.headers or {}) do cfg[#cfg + 1] = "header = " .. quoteCfg(k .. ": " .. v) end
  if req.body then
    writeFile(base .. ".body", req.body)
    cfg[#cfg + 1] = "data-binary = " .. quoteCfg("@" .. base .. ".body")
  end
  if not writeFile(base .. ".cfg", table.concat(cfg, "\n") .. "\n") then
    return setmetatable({ result = false, why = "can't write the request" }, Job)
  end
  local job = setmetatable({ base = base, started = os.time() }, Job)
  if isWindows() then
    -- (a hub on Windows: blocking, but only for sign-ins and avatars)
    local p = io.popen(('curl -K "%s"'):format(base .. ".cfg"))
    local code = p and p:read("*a") or ""
    if p then p:close() end
    writeFile(base .. ".code", code)
    writeFile(base .. ".done", "1")
  else
    os.execute(("(curl -K '%s' > '%s' 2>/dev/null; echo 1 > '%s') >/dev/null 2>&1 &")
      :format(base .. ".cfg", base .. ".code", base .. ".done"))
  end
  return job
end

function Job:cleanup()
  if not self.base then return end
  for _, ext in ipairs({ ".cfg", ".body", ".out", ".code", ".done" }) do os.remove(self.base .. ext) end
  self.base = nil
end

function Job:poll()
  if self.result ~= nil then
    if self.result == false then return false, self.why end
    return self.result
  end
  if self.fake then
    local res, why = HttpsOut.fake(self.req)
    if not res then self.result, self.why = false, why or "failed" return false, self.why end
    self.result = res
    return res
  end
  if not readFile(self.base .. ".done") then
    if os.time() - self.started > HttpsOut.TIMEOUT + 10 then
      self:cleanup()
      self.result, self.why = false, "timed out"
      return false, self.why
    end
    return nil
  end
  local code = tonumber((readFile(self.base .. ".code") or ""):match("(%d%d%d)%s*$"))
  local body = readFile(self.base .. ".out") or ""
  self:cleanup()
  if not code or code == 0 then self.result, self.why = false, "network error" return false, self.why end
  self.result = { status = code, body = body }
  return self.result
end

return HttpsOut
