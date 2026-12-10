-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL'S FOUR SELECT SLOTS (round 114).
--
-- Gold, Silver and Crystal put ONE key item on SELECT.  The hack keeps four
-- (wRegisteredItems, key item numbers, 0 = empty), read off the ROM at import
-- (field.polished.register114, src/import/Gen2PolishedSave.lua):
--
--   RegisterKeyItem        an item already in a slot is taken out again; else
--                          it goes into the first empty slot; with none empty
--                          the pack says so and nothing changes.  Which key
--                          items may go there at all is KeyItemAttributes'
--                          select byte (`registerable` on the item record).
--   CheckRegisteredItem    counts the slots whose item the player still has
--   UseRegisteredItem      one such item: used straight away; two or more:
--   GetRegisteredItem      a four-row window over the bottom of the screen,
--                          one row a slot, each behind its direction arrow; the
--                          direction picks its slot, A the first filled slot,
--                          B / SELECT / START close it.
--
-- The port keeps the slots as save.g2Registered -- the same four numbers the
-- save codec reads and writes (src/save_convert/Gen2PolishedSave.lua).  Only
-- ever reached for version 'polishedcrystal' with that table imported.
local M = {}

local function tables(game)
  local d = game and game.data
  local f = d and d.field
  local p = type(f) == "table" and f.polished or nil
  local t = type(p) == "table" and p.register114 or nil
  return type(t) == "table" and t or nil
end

function M.active(game)
  local ok, GV = pcall(require, "src.core.GameVersion")
  if not (ok and GV.get and GV.get() == "polishedcrystal") then return false end
  return tables(game) ~= nil
end

function M.slots(game)
  local save = game.save
  local n = tables(game).slots
  save.g2Registered = type(save.g2Registered) == "table" and save.g2Registered or {}
  -- an older save that registered the one GSC way keeps that item in slot 1
  if save.registeredItem and not save.g2RegisteredMigrated then
    local def = game.data.items[save.registeredItem]
    if def and def.keyItemIndex and (tonumber(save.g2Registered[1]) or 0) == 0 then
      save.g2Registered[1] = def.keyItemIndex
    end
    save.g2RegisteredMigrated = true
  end
  for i = 1, n do save.g2Registered[i] = tonumber(save.g2Registered[i]) or 0 end
  return save.g2Registered
end

local function idOf(game, index)
  for id, def in pairs(game.data.items or {}) do
    if type(def) == "table" and def.keyItemIndex == index then return id end
  end
end
M.idOf = idOf

-- save.registeredItem keeps naming the first filled slot: the engine's one
-- SELECT owner, which other code asks before taking SELECT for itself
local function syncLegacy(game)
  local first
  for _, k in ipairs(game.save.g2Registered or {}) do
    if k ~= 0 then first = idOf(game, k) break end
  end
  game.save.registeredItem = first
end
M.syncLegacy = syncLegacy

-- RegisterKeyItem: "registered", "unregistered", "full" or "cant"
function M.toggle(game, id)
  local def = game.data.items[id]
  if not (def and def.keyItemIndex and def.registerable) then return "cant" end
  local s = M.slots(game)
  for i = 1, #s do
    if s[i] == def.keyItemIndex then s[i] = 0 syncLegacy(game) return "unregistered" end
  end
  for i = 1, #s do
    if s[i] == 0 then s[i] = def.keyItemIndex syncLegacy(game) return "registered" end
  end
  return "full"
end

function M.isRegistered(game, id)
  local def = game.data.items[id]
  if not (def and def.keyItemIndex) then return false end
  for _, k in ipairs(M.slots(game)) do if k == def.keyItemIndex then return true end end
  return false
end

-- CheckRegisteredItem: the filled slots whose item is still in the pack
function M.held(game)
  local out = {}
  for i, k in ipairs(M.slots(game)) do
    if k ~= 0 then
      local id = idOf(game, k)
      if id and (game.save.inventory or {})[id] then out[#out + 1] = { slot = i, id = id } end
    end
  end
  return out
end

-- ---------------------------------------------------------------- the window

local Picker = {}
Picker.__index = Picker
Picker.isOpaque = false

function Picker.new(game, use)
  return setmetatable({ game = game, use = use, keys = tables(game).keys }, Picker)
end

function Picker:pick(slot)
  local s = M.slots(self.game)
  local k = s[slot]
  if not k or k == 0 then return false end   -- an empty slot: keep waiting
  local id = idOf(self.game, k)
  if not (id and (self.game.save.inventory or {})[id]) then return false end
  self.game.stack:pop()
  self.use(id)
  return true
end

function Picker:update()
  local input = self.game.input
  -- the SELECT press that opened the window is still this frame's; the
  -- cartridge's joypad loop only answers a NEW press
  -- (a fixed step can run more than once on the frame it arrived): wait
  -- until an update sees it neither pressed nor held
  if not self.armed then
    if input:wasPressed("select") or (input.isDown and input:isDown("select")) then return end
    self.armed = true
  end
  if input:wasPressed("a") then
    for i, k in ipairs(M.slots(self.game)) do
      if k ~= 0 and self:pick(i) then return end
    end
    return
  end
  if input:wasPressed("b") or input:wasPressed("select") or input:wasPressed("start") then
    self.game.stack:pop()
    return
  end
  for i, key in ipairs(self.keys) do
    if input:wasPressed(key) then self:pick(i) return end
  end
end

local ARROWS = { up = "▲", left = "◀", right = "▶", down = "▼" }

function Picker:draw()
  local Font = require("src.render.Font")
  -- the window sits over the bottom four rows (hWY), one row a slot
  local top = 14
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.rectangle("fill", 0, top * 8, 160, 32)
  love.graphics.setColor(0, 0, 0, 1)
  local s = M.slots(self.game)
  for i, key in ipairs(self.keys) do
    local y = (top + i - 1) * 8
    Font.draw(ARROWS[key] or "?", 0, y)
    local id = (s[i] or 0) ~= 0 and idOf(self.game, s[i]) or nil
    local def = id and self.game.data.items[id]
    if def then Font.draw(def.name or id, 16, y) end
  end
  love.graphics.setColor(1, 1, 1, 1)
end

M.Picker = Picker

-- SELECT in the field (UseRegisteredItem); answers whether anything happened
function M.useSelect(game, use)
  local held = M.held(game)
  if #held == 0 then return false end
  if #held == 1 then use(held[1].id) return true end
  game.stack:push(Picker.new(game, use))
  return true
end

return M
