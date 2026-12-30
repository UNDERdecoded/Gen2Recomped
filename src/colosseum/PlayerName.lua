-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE PLAYER'S OWN NAME, EVERYWHERE (tag "-- myname1"; reported by players: "their character is showing as Wes even though they
-- set their name to something else"). The name typed at NEW GAME (front/Name60, one per run) reached the disc's own messages
-- only: the battle lines and Heart of Orre's texts had WES written into them.
--   get()    the typed name (WES when none was typed)
--   fix(s)   a text, or a list of them, with the word Wes / WES replaced (never changed in place; West, Wesley: other words)
-- Not a love.* module (tests run it under plain Lua).

local M = { DEFAULT = "WES", KEEP = 1 }

local function now() return love and love.timer and love.timer.getTime and love.timer.getTime() or os.clock() end

function M.get()
  local t = now()
  if M._name and M._at and t >= M._at and t - M._at < M.KEEP then return M._name end
  local ok, n = pcall(function() local sv = require("src.colosseum.front.Name60").load(); return sv and sv.player end)
  M._name, M._at = ok and type(n) == "string" and n:match("%S") and n or M.DEFAULT, t
  return M._name
end

function M.forget() M._name = nil end

function M.fix(s, name)
  if type(s) == "table" then
    local out
    for k, v in pairs(s) do
      local w = M.fix(v, name)
      if w ~= v then
        if not out then out = {}; for a, b in pairs(s) do out[a] = b end end
        out[k] = w
      end
    end
    return out or s
  end
  if type(s) ~= "string" or not (s:find("Wes", 1, true) or s:find("WES", 1, true)) then return s end
  name = name or M.get()
  if name == M.DEFAULT then return s end
  local function put() return name end
  return (s:gsub("%f[%w]Wes%f[%W]", put):gsub("%f[%w]WES%f[%W]", put))
end

return M
