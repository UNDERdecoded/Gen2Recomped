-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 121: A GIFT IS HELD UP BEFORE ITS TEXT OPENS (and the chest's timer from the cartridge).
--
-- Every item Link receives goes through AncillaAdd_ItemReceipt (GBA
-- 0x080AC8AC; Link's block 0x03002230): the receipt ancilla 0x22 gets a
-- timer (+0x1844[slot], stored at 0x080ACD6C) of
--   `movs r7, #n` 0x080ACCF8 (n: an item from a person -- method 0),
--   `movs r7, #n` 0x080ACD12 when the method byte (+0xE1F) is not 0 (a chest),
--   `movs r7, #n` 0x080ACD30 for the items of `cmp r4, #i` 0x080ACD20 /
--     0x080ACD24 / 0x080ACD28 / 0x080ACD2C (the crystal and the pendants),
--   `movs r7, #n` 0x080ACD68 for the item of `cmp r4, #i` 0x080ACD64;
-- its logic (0x081183E4) counts it down (0x08118460..0x0811846A) and opens
-- the item's message when it reaches 0. Until then Link holds the item up and
-- the sprites stand still (Receipt120).
--
-- The port's chest receipt (Escape.lua) waits G.RECEIPT_FRAMES (a literal of
-- the chest timer) before its message: now bound from the import. A person's
-- gift (Townsfolk30 / Sprites31 / Npc / OldMan ... : getItem, then the
-- receipt message on the same frame) opened its message at once. Here that
-- message is held: the port's receipt (G.receipt, Receipt120's hold) is
-- started with the person's timer, the item over Link's head, no rise, and
-- the message opens when it runs out (the caller's onTextDone is kept).
-- OURS: the item's spot over Link's head (his x, 12 px above his
-- y); only in rooms (the port's receipt is updated and drawn by the room frame: an outdoor
-- gift still opens its text at once); the Master Sword's pedestal and the fairies' pond keep their own holds.

local bit = require("bit")
local band = bit.band

local M = { NAME = "gift121" }

M.SITES = {
  npc = 0x080ACCF8, chest = 0x080ACD12, long = 0x080ACD30, short = 0x080ACD68,
  longItems = { 0x080ACD20, 0x080ACD24, 0x080ACD28, 0x080ACD2C }, shortItem = 0x080ACD64,
  store = 0x080ACD6C, count = 0x08118460,
}
M.TIMER = 0x1844

local function off(a) return a - 0x08000000 end
local function imm8(rom, a, op)
  local h = rom:u16(off(a))
  if band(h, 0xFF00) ~= op then return nil end
  return band(h, 0xFF)
end
local function lit(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x4800 then return nil end
  return rom:u32(off(band(a + 4, 0xFFFFFFFC) + band(h, 0xFF) * 4))
end

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local t = {
    npc = imm8(rom, S.npc, 0x2700), chest = imm8(rom, S.chest, 0x2700),
    longT = imm8(rom, S.long, 0x2700), shortT = imm8(rom, S.short, 0x2700),
    long = {}, short = {},
  }
  local ok = t.npc and t.chest and t.longT and t.shortT and lit(rom, S.store) == M.TIMER and lit(rom, S.count) == M.TIMER
  for _, a in ipairs(S.longItems) do
    local v = imm8(rom, a, 0x2C00)
    ok = ok and v ~= nil
    if v then t.long[v] = true end
  end
  local s = imm8(rom, S.shortItem, 0x2C00)
  ok = ok and s ~= nil and t.npc ~= t.chest
  if s then t.short[s] = true end
  if not ok then check(false, "gift121: AncillaAdd_ItemReceipt's timers") return {} end
  check(true, "gift121: AncillaAdd_ItemReceipt's timers")
  return t
end

-- ------------------------------------------------------------ run time
local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.npc and t
end
M.T = T

-- the receipt timer for an item (chest: method not 0)
function M.timer(t, item, chest)
  if t.long[item] or t.long[tostring(item)] then return t.longT end
  if t.short[item] or t.short[tostring(item)] then return t.shortT end
  return chest and t.chest or t.npc
end

-- a held gift: the port's receipt, no rise, the message when the timer runs out
function M.hold(game, item, msg)
  local t = T(game)
  local lk = game.link
  game.receipt = { item = item, x = lk.x, y = lk.y - 12, sub = 0, vel = 0, t = M.timer(t, item, false), gift121 = true }
  game.receipts = (game.receipts or 0) + 1
  game.giftHolds121 = (game.giftHolds121 or 0) + 1
  game.lastGift121 = { item = item, msg = msg, frame = game.frame, t = game.receipt.t }
end

function M.install(G)
  if G.gift121Installed then return end
  G.gift121Installed = true
  -- the chest's timer from the import (Escape's literal kept as the fallback)
  local start0 = G.startReceipt
  if start0 then
    function G:startReceipt(item, chest)
      local t = T(self)
      if t and not M.disabled then G.RECEIPT_FRAMES = M.timer(t, item, true) end
      return start0(self, item, chest)
    end
  end
  local get0 = G.getItem
  function G:getItem(id, ...)
    local had = self.receipt
    local r = get0(self, id, ...)
    if not had and not self.receipt then self.gift121 = { id = id, frame = self.frame } else self.gift121 = nil end
    return r
  end
  local show0 = G.showMessage
  function G:showMessage(n, ...)
    local gf = self.gift121
    if gf and not M.disabled and T(self) and gf.frame == self.frame and not self.receipt and not self.textBox and self.state == "room"
       and not self.groveHold and not self.pondHold and self.receiptMessage and n == self:receiptMessage(gf.id) then
      self.gift121 = nil
      M.hold(self, gf.id, n)
      return true
    end
    return show0(self, n, ...)
  end
  local upd0 = G.updateReceipt
  if upd0 then
    function G:updateReceipt(...)
      local r = self.receipt
      if not (r and r.gift121) then return upd0(self, ...) end
      local y0 = r.y
      local res = upd0(self, ...)
      if self.receipt == r then r.y, r.sub, r.vel = y0, 0, 0 end   -- held over Link's head: no rise
      return res
    end
  end
end

return M
