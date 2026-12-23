-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- A SMALL HTTP/1.1 SERVER for the Link Hub's Discord pages (the OAuth2
-- callback, invite pages, the bot's interactions endpoint). Non-blocking
-- luasocket, ticked by the hub loop; one request per connection
-- (Connection: close). TLS is the job of a proxy in front (Caddy / nginx;
-- docs/discord-setup.md), so by default it binds 127.0.0.1 only.
--
--   local s = HttpServer.new{ bind, port, handler = fn(req) -> res, log }
--   s:listen() -> ok, err ; s:update() ; s:close()
--   req = { method, path, query = {..}, headers = {lowercase = ..}, body, ip }
--   res = { status = 200, headers = {..}, body = "..." }
--   HttpServer.parse(text) -> req | nil, "incomplete" | why   (pure; tests)
--   HttpServer.render(res) -> the response text                (pure; tests)

local HttpServer = {}
HttpServer.__index = HttpServer

HttpServer.MAX_HEAD = 16384
HttpServer.MAX_BODY = 65536
HttpServer.MAX_CONNS = 64
HttpServer.TIMEOUT = 10

local REASON = { [200] = "OK", [204] = "No Content", [302] = "Found", [400] = "Bad Request",
                 [401] = "Unauthorized", [403] = "Forbidden", [404] = "Not Found",
                 [405] = "Method Not Allowed", [413] = "Payload Too Large", [429] = "Too Many Requests",
                 [500] = "Internal Server Error", [503] = "Service Unavailable" }

local function unescape(s)
  return (tostring(s):gsub("%+", " "):gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end))
end

function HttpServer.parseQuery(q)
  local out = {}
  for pair in tostring(q or ""):gmatch("[^&]+") do
    local k, v = pair:match("^([^=]*)=?(.*)$")
    if k and k ~= "" then out[unescape(k)] = unescape(v) end
  end
  return out
end

function HttpServer.parse(text)
  local headEnd = text:find("\r\n\r\n", 1, true)
  if not headEnd then
    if #text > HttpServer.MAX_HEAD then return nil, "header too large" end
    return nil, "incomplete"
  end
  local head = text:sub(1, headEnd - 1)
  local method, target, ver = head:match("^(%u+) (%S+) HTTP/(%d%.%d)")
  if not method then return nil, "bad request line" end
  local headers = {}
  for line in head:gmatch("\r\n([^\r\n]+)") do
    local k, v = line:match("^([^:]+):%s*(.*)$")
    if k then headers[k:lower()] = v end
  end
  local len = tonumber(headers["content-length"] or "0") or -1
  if len < 0 or len > HttpServer.MAX_BODY then return nil, "body too large" end
  local body = text:sub(headEnd + 4)
  if #body < len then return nil, "incomplete" end
  local path, q = target:match("^([^?#]*)%??([^#]*)")
  return { method = method, path = path, query = HttpServer.parseQuery(q), headers = headers,
           body = body:sub(1, len), version = ver }
end

function HttpServer.render(res)
  local status = tonumber(res.status) or 200
  local body = res.body or ""
  local h = { ("HTTP/1.1 %d %s"):format(status, REASON[status] or "OK") }
  local headers = res.headers or {}
  if not headers["Content-Type"] then headers["Content-Type"] = "text/plain; charset=utf-8" end
  headers["Content-Length"] = tostring(#body)
  headers["Connection"] = "close"
  headers["Cache-Control"] = headers["Cache-Control"] or "no-store"
  headers["X-Content-Type-Options"] = "nosniff"
  headers["Referrer-Policy"] = "no-referrer"
  local keys = {}
  for k in pairs(headers) do keys[#keys + 1] = k end
  table.sort(keys)
  for _, k in ipairs(keys) do h[#h + 1] = k .. ": " .. tostring(headers[k]):gsub("[\r\n]", "") end
  return table.concat(h, "\r\n") .. "\r\n\r\n" .. body
end

function HttpServer.new(o)
  return setmetatable({ bind = o.bind or "127.0.0.1", port = o.port, handler = o.handler, log = o.log,
                        now = o.now or os.time, conns = {} }, HttpServer)
end

function HttpServer:listen()
  local ok, socket = pcall(require, "socket")
  if not ok then return false, "HTTP needs luasocket" end
  local srv = (socket.tcp4 or socket.tcp)()
  pcall(srv.setoption, srv, "reuseaddr", true)
  local ip = (self.bind == "*" or self.bind == "") and "0.0.0.0" or self.bind
  local okB, err = srv:bind(ip, self.port)
  if not okB then srv:close() return false, ("can't open HTTP %s:%d (%s)"):format(ip, self.port, tostring(err)) end
  srv:listen(32)
  srv:settimeout(0)
  self.srv = srv
  local _, port = srv:getsockname()
  self.boundPort = tonumber(port) or self.port
  return true
end

function HttpServer:respond(c, res)
  c.out = HttpServer.render(res)
  c.sent = 0
end

function HttpServer:update()
  if not self.srv then return end
  for _ = 1, 16 do
    local sock = self.srv:accept()
    if not sock then break end
    if #self.conns >= HttpServer.MAX_CONNS then
      pcall(sock.close, sock)
    else
      sock:settimeout(0)
      local ip = sock:getpeername()
      self.conns[#self.conns + 1] = { sock = sock, ip = ip, rx = "", at = self.now() }
    end
  end
  for i = #self.conns, 1, -1 do
    local c = self.conns[i]
    local done = false
    if not c.out then
      local data, err, partial = c.sock:receive(8192)
      local chunk = data or partial
      if chunk and #chunk > 0 then c.rx = c.rx .. chunk end
      local req, why = HttpServer.parse(c.rx)
      if req then
        req.ip = c.ip
        -- behind a proxy on this machine, the player's address is in X-Forwarded-For
        if (c.ip == "127.0.0.1" or c.ip == "::1") and req.headers["x-forwarded-for"] then
          req.ip = req.headers["x-forwarded-for"]:match("^%s*([^,%s]+)") or c.ip
        end
        local ok, res = pcall(self.handler, req)
        if not ok then
          if self.log then self.log:error("http: %s", tostring(res)) end
          res = { status = 500, body = "error" }
        end
        self:respond(c, res or { status = 404, body = "not found" })
      elseif why ~= "incomplete" then
        self:respond(c, { status = (why == "body too large" or why == "header too large") and 413 or 400, body = why })
      elseif err == "closed" or self.now() - c.at > HttpServer.TIMEOUT then
        done = true
      end
    end
    if c.out then
      local n, err, partial = c.sock:send(c.out, c.sent + 1)
      c.sent = n or partial or c.sent
      if c.sent >= #c.out or (err and err ~= "timeout") or self.now() - c.at > HttpServer.TIMEOUT then done = true end
    end
    if done then
      pcall(c.sock.close, c.sock)
      table.remove(self.conns, i)
    end
  end
end

function HttpServer:close()
  for _, c in ipairs(self.conns) do pcall(c.sock.close, c.sock) end
  self.conns = {}
  if self.srv then pcall(self.srv.close, self.srv) end
  self.srv = nil
end

return HttpServer
