-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ACHIEVEMENTS: the Zelda runtime (src/zelda/ZeldaRuntime.lua) as a source:
-- A Link to the Past and The Minish Cap (ach4).
--
--   install(host)        one line at the end of the runtime's boot
--   rows / step          the two rows of the system menu
--
-- Nothing is hooked into a game: every condition is read from the live save
-- table the port itself keeps and writes, so an old save earns what it already
-- did. host.update looks for a newly opened save every POLL frames.
--
-- What a list can read (save = the view below):
--   flag "i:39"     an inventory byte / item number (hex) is there
--   flag "name"     a note of that name in the save (progress / the save itself)
--   flag 0xC8       A Link to the Past: the boss of that room is beaten;
--                   The Minish Cap: that global story flag
--   value "i:3D"    the inventory byte itself; value "name" = M.VALUES, else
--                   the number of that name

local A = require("src.achievements.Achievements")
local Lists = require("src.achievements.Lists")

local M = { POLL = 15 }

-- one table, refilled when a save opens. notes = where names live, inv = the
-- inventory, old = what the save has only in the older item list
local view = { game = "alttp", notes = false, inv = false, old = false, stats = false, save = false }
M.view = view
local NONE = {}

-- "i:39" -> 0x39, built once: a check makes no new strings
local BYTE = setmetatable({}, { __index = function(t, id)
  local h = type(id) == "string" and id:match("^i:(%x+)$")
  t[id] = h and tonumber(h, 16) or false
  return t[id]
end })
local TEXT = {} -- a number key, or the same as text (an older save file)
for i = 0, 0xFF do TEXT[i] = tostring(i) end
local function byte(v, k)
  local inv = v.inv or NONE
  return tonumber(inv[k] or inv[TEXT[k]] or (v.old or NONE)[k]) or 0
end

local BOTTLES = { alttp = { 0x25, 0x2B, 0x31, 0x37 }, minishcap = { 0x1C, 0x1D, 0x1E, 0x1F } }
local function set(t) local n = 0; for _, on in pairs(t or NONE) do if on then n = n + 1 end end return n end

M.VALUES = {
  bottles = function(v)
    local n = 0
    local empty = v.game == "alttp" and 2 or 1 -- A Link to the Past counts an empty bottle as 2
    for _, k in ipairs(BOTTLES[v.game]) do if byte(v, k) >= empty then n = n + 1 end end
    return n
  end,
  hearts = function(v) return math.floor((tonumber(v.stats.healthMax or v.stats.maxHealth) or 0) / 8) end,
  rupees = function(v) return tonumber(v.stats.rupees) or 0 end,
  swordLevel = function(v) return math.max(tonumber(v.notes.swordLevel) or 0, byte(v, 0x3D)) end,
  shieldLevel = function(v) return math.max(tonumber(v.notes.shieldLevel) or 0, byte(v, 0x3E)) end,
  -- the twenty things of the item screen that are not bottles; bombs are a count
  tools = function(v)
    local n = 0
    for k = 0x20, 0x36 do
      if k ~= 0x25 and k ~= 0x2B and k ~= 0x31 and (byte(v, k) > 0 or k == 0x23 and (tonumber(v.stats.bombs) or 0) > 0) then n = n + 1 end
    end
    return n
  end,
  -- The Minish Cap
  stage = function(v) return tonumber(v.notes.progress) or 1 end,
  skills = function(v) local n = 0; for k = 0x48, 0x4F do if byte(v, k) > 0 then n = n + 1 end end return n end,
  fusions = function(v) return set(v.notes.kinstones and v.notes.kinstones.fused) end,
  figurines = function(v) return v.notes.figurines32 and set(v.notes.figurines32.owned) or 0 end,
  shells = function(v) return tonumber(v.stats.shells) or 0 end,
  kills = function(v) return tonumber(v.stats.kills) or 0 end,
}

M.adapter = {
  -- the same file whatever the player renames: the game, the slot, the file's name
  saveKey = function(v) return v.game .. "|" .. tostring(v.slot) .. "|" .. tostring(v.name) end,
  saveName = function(v) return v.slot and ("File " .. tostring(v.slot)) or nil end, -- achsave1
  flag = function(v, id)
    if type(id) == "number" then
      local g
      if v.game == "alttp" then g = v.notes.bossBeaten else g = v.notes.flags and v.notes.flags.global end
      return g ~= nil and (g[id] or g[TEXT[id]]) and true or false
    end
    local k = BYTE[id]
    if k then return byte(v, k) > 0 end
    if id == "smithHome" then return math.floor((tonumber(v.notes.smith) or 0) / 0x20) % 2 == 1 end
    return v.notes[id] == true
  end,
  value = function(v, name)
    local k = BYTE[name]
    if k then return byte(v, k) end
    local fn = M.VALUES[name]
    if fn then return fn(v) end
    return tonumber(v.notes[name]) or 0
  end,
  volume = function() return M.host and M.host.volume and M.host:volume("sfx") or 1 end,
}

------------------------------------------------------------------ the running game

local host, opened, wait = nil, nil, 0

local function save() return opened and view or nil end

-- the table a running save lives in, or nil while no file is being played
local function live(g)
  if not g then return nil end
  if g.progress and g.stats then
    return (g.state == "play" or g.state == "room") and g.progress or nil -- A Link to the Past
  end
  local s = g.saveData -- The Minish Cap: field, then its own screens (the credits) over the same save
  if type(s) == "table" and type(s.items) == "table" and type(s.stats) == "table" and (g.state == "field" or s == opened) then return s end
end

function M.fill(v, h, notes)
  local g = h.game
  v.game, v.slot, v.notes = h.version, h.slot, notes
  if notes == g.progress then
    v.name, v.stats, v.inv, v.old = g.playerName, g.stats, notes.inv, false
    -- items an older save only has in its list of receipts
    local ok, inv = pcall(function() return require("src.zelda.alttp.Menu").inventory(g) end)
    v.old = ok and inv or false
  else
    v.name, v.stats, v.inv, v.old = notes.name, notes.stats, notes.items, false
  end
end

local function look()
  local g = host.game
  local notes = live(g)
  if not notes then
    if g and g.saveData ~= opened then opened = nil end -- back on the title or in the file list
    return
  end
  if notes == opened then
    -- these can be made or swapped under the same save
    if notes == g.progress then view.inv, view.stats = notes.inv, g.stats else view.inv, view.stats = notes.items, notes.stats end
    return
  end
  M.fill(view, host, notes)
  opened = notes
  A.saveLoaded()
  A.presence(Lists.get(host.version).name)
end

local function begin() return A.begin(host.version, { save = save, adapter = M.adapter }) end

-- the on-screen buttons, plus the runtime's own MENU button
local function touchBoxes(out)
  local TC = package.loaded["src.core.TouchControls"]
  if not (TC and TC.visible and TC:visible()) then return end
  for _, z in pairs(TC:layout()) do
    if type(z) == "table" and z.cx and z.cy then
      local w = z.w or (z.r and z.r * 2) or 0
      local h = z.h or (z.r and z.r * 2) or w
      out[#out + 1] = { x = z.cx - w / 2, y = z.cy - h / 2, w = w, h = h }
    end
  end
  if host and host.menuButtonRect then out[#out + 1] = host:menuButtonRect() end
end

function M.install(h)
  host, opened, wait, M.host = h, nil, 0, h
  if not Lists.FILES[h.version] then return false end
  begin()
  require("src.achievements.Overlay").extraBoxes = touchBoxes
  local update, quit = h.update, h.quit
  h.update = function(self, dt)
    update(self, dt)
    if self ~= host or self.quitting then return end
    wait = wait - 1
    if wait <= 0 then wait = M.POLL; pcall(look) end
  end
  h.quit = function(self, ...)
    if self == host then
      A.leave()
      host, opened, M.host = nil, nil, nil
      view.notes, view.inv, view.old, view.stats = false, false, false, false
      require("src.achievements.Overlay").extraBoxes = nil
    end
    return quit(self, ...)
  end
  return true
end

------------------------------------------------------------------ the system menu

function M.rows(rows)
  if not (host and Lists.FILES[host.version]) then return end
  rows[#rows + 1] = { id = "ach", label = "ACHIEVEMENTS", value = A.enabled() and "ON" or "OFF" }
  local S = A.session()
  if S and A.enabled() then
    rows[#rows + 1] = { id = "achList", label = "ACHIEVEMENT LIST", value = A.count() }
  end
end

function M.listOpen()
  local O = package.loaded["src.achievements.Overlay"]
  return O ~= nil and O.isOpen()
end

-- true = the row was one of ours
function M.step(row)
  if row.id == "achList" then
    require("src.achievements.Overlay").openList()
  elseif row.id == "ach" then
    local on = not A.enabled()
    local SaveData = require("src.core.SaveData") -- the launcher-wide switch, and this host's own copy of the options
    local opts = SaveData.loadOptions()
    A.setEnabled(on, opts)
    SaveData.saveOptions(opts)
    host.options.achievements = on
    if not on then A.leave() elseif begin() then opened, wait = nil, 0 end
  else
    return false
  end
  return true
end

return M
