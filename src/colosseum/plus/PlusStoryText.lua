-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ FIX-PLUS round 1 (user 2026-12-20: R8's lines speak of REALGAM TOWER while, at that point of the story,
-- it is only the construction site): STORY-AWARE TEXT.
--
-- A text file may give a line a second version for the time BEFORE a disc story flag is set, under the key
-- "<key>@pre<flag>" (e.g. `busstop_folk1_line@pre1117`): PlusContent's loader files it apart (c.textPre) and
-- PlusContent.text hands it out instead of the line while that flag is still clear. The flag is READ ONLY (the
-- running + session's field flags); with no running field (tests, the editor) the ordinary line is used.
-- The same rule for a road end's title (segment.a / b `pre = { flag = n, title = "..." }`, scene/SceneTour).

local M = {}
M.stats = { variants = 0 }
M.override = nil -- tests: function(flag) -> true / false (the flag's state)

-- the running field (the active + session's), or nil
local function field()
  local B = package.loaded["src.colosseum.plus.PlusBoot"]
  local s = B and B.active
  if type(s) ~= "table" then return nil end
  local ok, f = pcall(function() return s.field and s.field:field() end)
  if ok and type(f) == "table" then return f end
  return nil
end

-- the disc flag's state: true / false, or nil when it cannot be read
function M.flag(id, f)
  if M.override then return M.override(id) end
  f = f or field()
  local fl = f and f.flags
  if not (fl and fl.test) then return nil end
  local ok, v = pcall(fl.test, fl, id)
  if not ok then return nil end
  return v and true or false
end

-- split a text key: "key@pre1117" -> "key", 1117 (else nil)
function M.split(key)
  if type(key) ~= "string" then return nil end
  local base, n = key:match("^(.-)@pre(%d+)$")
  if base and base ~= "" then return base, tonumber(n) end
  return nil
end

-- the variant for a line: list = { { flag = n, s = text }, ... } -> text or nil (the flag clear = the variant)
function M.pick(list, f)
  if type(list) ~= "table" then return nil end
  for _, v in ipairs(list) do
    if M.flag(v.flag, f) == false then M.stats.variants = M.stats.variants + 1; return v.s end
  end
  return nil
end

-- a road end's title (segment.a / b): its `pre.title` while `pre.flag` is clear
function M.endTitle(e, f)
  if type(e) ~= "table" then return "" end
  local p = e.pre
  if type(p) == "table" and p.title and p.flag and M.flag(p.flag, f) == false then return p.title end
  return e.title or ""
end

return M
