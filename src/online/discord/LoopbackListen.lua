-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- adl2: THE BROWSER'S RETURN FROM DISCORD, answered at once.
--
-- The direct sign-in (Auth.lua) listens on http://127.0.0.1:<port>/discord/callback.
-- On a phone the game is in the background while the browser is up, and
-- LOVE's main loop is paused there: a listener polled from the frame never
-- answered, so the browser said "127.0.0.1 took too long to respond" and the
-- game stayed on FINISH IN BROWSER. Now the listener runs in its own
-- love.thread (loopback_worker.lua), which keeps running while the main loop
-- is paused: it answers the browser immediately and hands the code to the
-- main thread through a channel; the main thread checks it again and does the
-- token exchange when the game is back.
--
-- This file is the love-free part (tests drive it with fake sockets):
--   L.bind(socket, ports)                 -> server, port | nil, why
--   L.handle(conn, { path, state })        -> reply | nil (not the callback: keep listening)
--        reply = { kind = "reply", code, state, error, ok, why }   (the page was already sent)
--   L.run(args, out, inbox, socket, clock) the thread's loop
--   L.parsePasted(text)                    -> { code, state } | nil   (PASTE BROWSER ADDRESS)

local DiscordApi = require("src.online.discord.DiscordApi")

local L = {}

L.PAGE = "HTTP/1.1 200 OK\r\nContent-Type: text/html; charset=utf-8\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n"
  .. "<!doctype html><html><head><meta charset=\"utf-8\"><meta name=\"viewport\" content=\"width=device-width,initial-scale=1\">"
  .. "<title>RetroRecomped</title><style>body{font-family:system-ui,"
  .. "sans-serif;background:#16181f;color:#eceef4;display:grid;place-items:center;min-height:100vh;margin:0;padding:16px;"
  .. "box-sizing:border-box}h1{color:#5865f2}</style></head><body><div style=\"text-align:center\"><h1>%s</h1><p>%s</p>"
  .. "</div></body></html>"

local function htmlEscape(s)
  return (tostring(s):gsub("[&<>\"]", { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;", ['"'] = "&quot;" }))
end
L.htmlEscape = htmlEscape

function L.page(title, text) return L.PAGE:format(htmlEscape(title), htmlEscape(text)) end

-- the same checks the main thread makes (Auth.acceptReply): ok, why
function L.check(params, state)
  if params.state ~= state then return false, "The sign-in reply did not match. Try again." end
  if params.error then
    return false, params.error == "access_denied" and "You cancelled the sign-in." or "Discord did not sign you in."
  end
  if type(params.code) ~= "string" or params.code == "" or #params.code > 128 then return false, "Discord sent no code." end
  return true
end

function L.bind(socket, ports)
  for _, port in ipairs(ports or {}) do
    local srv = socket.bind("127.0.0.1", port)
    if srv then
      srv:settimeout(0)
      return srv, port
    end
  end
  return nil, "no free port (" .. table.concat(ports or {}, ", ") .. ")"
end

-- one accepted connection: read the request line, answer, close
function L.handle(c, ctx)
  pcall(c.settimeout, c, 2)
  local line = c:receive("*l") or ""
  local path, q = line:match("^GET%s+([^%s?]*)%??([^%s]*)")
  local params = DiscordApi.parseQuery(q or "")
  if path ~= ctx.path or not (params.code or params.error) then
    pcall(c.send, c, L.page("RetroRecomped", "Waiting for Discord..."))
    pcall(c.close, c)
    return nil
  end
  local ok, why = L.check(params, ctx.state)
  pcall(c.send, c, ok and L.page("Approved!", "Switch back to RetroRecomped: it finishes signing you in by itself. You can close this tab.")
                     or L.page("Sign-in stopped", why))
  pcall(c.close, c)
  return { kind = "reply", code = params.code, state = params.state, error = params.error, ok = ok, why = why }
end

-- the thread: bind, say which port, answer the browser, hand over the code.
-- args = { ports, path, state, giveUp }; out / inbox: channels (push / pop)
-- bind and say which port: srv | nil
function L.start(args, out, socket)
  local srv, port = L.bind(socket, args.ports)
  if not srv then out:push({ kind = "error", why = port }) return nil end
  out:push({ kind = "port", port = port })
  srv:settimeout(0.25)
  return srv
end

-- one turn of the loop: true when the thread is done
function L.turn(srv, args, out, inbox, elapsed)
  local m = inbox:pop()
  if m == "stop" then return true end
  if elapsed > (tonumber(args.giveUp) or 600) then out:push({ kind = "timeout" }) return true end
  local c = srv:accept()
  if c then
    local ok, reply = pcall(L.handle, c, args)
    if ok and reply then out:push(reply) return true end
  end
  return false
end

function L.run(args, out, inbox, socket, clock)
  local srv = L.start(args, out, socket)
  if not srv then return end
  local started = clock()
  while not L.turn(srv, args, out, inbox, clock() - started) do end
  pcall(srv.close, srv)
end

-- PASTE BROWSER ADDRESS: the browser's address bar after Discord sent it
-- back (whatever page it shows): ...?code=...&state=... ; or a bare code
function L.parsePasted(text)
  text = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if text == "" then return nil end
  local q = text:match("%?(.*)$") or (text:find("code=", 1, true) and text) or nil
  if q then
    q = q:gsub("#.*$", "")
    local p = DiscordApi.parseQuery(q)
    if p.code or p.error then return { code = p.code, state = p.state, error = p.error } end
    return nil
  end
  if text:match("^[%w%-_]+$") and #text >= 16 and #text <= 128 then return { code = text } end
  return nil
end

return L
