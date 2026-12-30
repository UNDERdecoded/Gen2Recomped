-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE PLAYER'S OWN NAME, EVERYWHERE (tag "-- myname1"; reported by players: "their character is showing as Wes even though they
-- set their name to something else"). The name typed at NEW GAME (front/Name60, one per run) reached the disc's own messages
-- only: the battle lines and Heart of Orre's texts had WES written into them.
--   get()    the typed name (WES when none was typed)
--   partner()  the same for Rui (named in her own scene in Phenac; RUI until then)
--   fix(s)   a text, or a list of them, with the words Wes / WES and Rui / RUI replaced (never changed in place; West, Ruins: other words)
-- Not a love.* module (tests run it under plain Lua).

local M = { DEFAULT = "WES", PARTNER = "RUI", KEEP = 1 }

local function now() return love and love.timer and love.timer.getTime and love.timer.getTime() or os.clock() end

local function read()
  local t = now()
  if M._name and M._at and t >= M._at and t - M._at < M.KEEP then return end
  local ok, sv = pcall(function() return require("src.colosseum.front.Name60").load() end)
  sv = ok and type(sv) == "table" and sv or {}
  local function pick(n, d) return type(n) == "string" and n:match("%S") and n or d end
  M._name, M._partner, M._at = pick(sv.player, M.DEFAULT), pick(sv.partner, M.PARTNER), t
end

function M.get() read(); return M._name end
function M.partner() read(); return M._partner end
function M.forget() M._name = nil end

function M.fix(s, name, partner)
  if type(s) == "table" then
    local out
    for k, v in pairs(s) do
      local w = M.fix(v, name, partner)
      if w ~= v then
        if not out then out = {}; for a, b in pairs(s) do out[a] = b end end
        out[k] = w
      end
    end
    return out or s
  end
  if type(s) ~= "string" then return s end
  local wes = s:find("Wes", 1, true) or s:find("WES", 1, true)
  local rui = s:find("Rui", 1, true) or s:find("RUI", 1, true)
  if not (wes or rui) then return s end
  name, partner = wes and (name or M.get()) or M.DEFAULT, rui and (partner or M.partner()) or M.PARTNER
  if name == M.DEFAULT and partner == M.PARTNER then return s end
  -- one pass over the words: a player called RUI is not renamed again
  return (s:gsub("%f[%w]%a+%f[%W]", function(w)
    if name ~= M.DEFAULT and (w == "Wes" or w == "WES") then return name end
    if partner ~= M.PARTNER and (w == "Rui" or w == "RUI") then return partner end
  end))
end

-- pure: the ORIGINAL TRAINER a POKeMON's summary shows -> name, id text | nil (nil: the player himself). A traded one keeps the
-- name it came with (m.ot: field / online trades; m.otName: XD's gifts); one that left as WES before the name was kept is his own
function M.trainer(m, own)
  local n = type(m) == "table" and (type(m.ot) == "string" and m.ot or type(m.otName) == "string" and m.otName) or nil
  if not n or not n:match("%S") or n:upper() == M.DEFAULT or own and n:upper() == own:upper() then return nil end
  local id = tonumber(m.otId or m.otTid)
  return n, id and ("%05d"):format(id % 65536) or nil
end

return M
