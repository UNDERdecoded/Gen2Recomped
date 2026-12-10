-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 124: THE FOURTH PIECE OF HEART, A FLOOR ITEM'S SPOT, THE RECEIPT'S RISE.
--
-- 1. The piece of heart (item 0x17). Link_ReceiveItem's start (0x080ACBE4
--    `cmp r7, #0x17`) counts the pieces (0x0200234B, the table at 0x0816E344
--    + 0x5C) up by `adds r0, #1` and `movs r1, #3` / ands (Gear.lua does
--    this). The receipt's message (0x0811879C `cmp r2, #0x17`) is not the
--    item's own: the table at the literal of 0x081187A6 indexed by the new
--    count (the literal of 0x081187A0), 0xFFFF = none -- the fourth piece
--    (count 0) has no message. When the receipt ends (0x0811851E `cmp r0,
--    #0x17`, the count at the literal of 0x08118522 is 0) the method byte
--    (the literal of 0x0811850C) is cleared (`movs r0, #0` 0x08118510) and
--    Link_ReceiveItem(`movs r0, #n` 0x0811852A, bl 0x0811852C) starts a
--    second receipt: the heart container 0x26, method 0 (held up, the
--    item's own short timer -- Gift121 -- and the item-get sound `movs r1,
--    #n` 0x080ACE82, then its message). That receipt's end (`cmp r1, #n`
--    0x0811857C): the health (the literal of 0x081185B6) is kept, capacity
--    (the literal of 0x081185C2) not `cmp r0, #max` (0x081185C6) -> += `adds
--    r0, #n` (0x081185CA), the hearts filler (the literal of 0x081185D2) +=
--    capacity - health, sound `movs r0, #id` (0x081185DA): the HUD counts the
--    hearts up to the capacity (Fill121); at the cap nothing.
--    The port (Gear.lua) gave capacity + 8 and full health at once with the
--    fourth piece and showed the item's own message for every piece.
-- 2. A floor item's spot (method 2, the boss's heart container: Heal123).
--    AncillaAdd_ItemReceipt for a method that is not a chest's: y = Link's y
--    + `ldr =0xFFF2` (0x080ACF10) for method 0, else 0xFF00 | the byte of the
--    table at the literal of 0x080ACF1C [item]; method 2 (`cmp r7, #2`
--    0x080ACEF0) adds `movs r0, #0xF8` (0x080ACEF4: -8); x = Link's x + the
--    byte of the table at the literal of 0x080ACF46 [item] for a method that
--    is not 0. Heal123's spot (Link's x, y - 12) is now that.
-- 3. The rise (chest and floor items: 0x081186A4, methods 1 / 2): the timer
--    counts down; while it is above `cmp r0, #0x17` (0x08118812) the y speed
--    goes down one a frame to `cmp r0, #0xF7` + 1 (0x08118824) and the item
--    moves (Ancilla_MoveY, bl 0x0811882C); at 0x17 and below it stands still.
--    The port's chest receipt (Escape.lua) kept moving at the last speed
--    until the message (24 frames, 12 px too high). Now it stops.
-- All read at import (data.t.piece124) and checked.
-- OURS: the second receipt's heart container is drawn with sprite 0xEA's
-- picture (as Heal123's), over Link's head as Gift121's held gifts.

local bit = require("bit")
local band = bit.band

local M = { NAME = "piece124" }

M.SITES = {
  startCmp = 0x080ACBE4, startAdd = 0x080ACBEE, startMask = 0x080ACBF0,
  msgCmp = 0x0811879C, msgCountLit = 0x081187A0, msgTabLit = 0x081187A6,
  endCmp = 0x0811851E, endCountLit = 0x08118522, methodLit = 0x0811850C, methodClr = 0x08118510,
  give = 0x0811852A, giveCall = 0x0811852C,
  getSfx = 0x080ACE82, getSfxCall = 0x080ACE84,
  end26 = 0x0811857C, healthLit = 0x081185B6, capLit = 0x081185C2, capCmp = 0x081185C6, capAdd = 0x081185CA,
  fillLit = 0x081185D2, sfx = 0x081185DA, sfxCall = 0x081185DE,
  yDefLit = 0x080ACF10, yTabLit = 0x080ACF1C, xTabLit = 0x080ACF46, m2Cmp = 0x080ACEF0, m2Y = 0x080ACEF4,
  riseCmp = 0x08118812, velCmp = 0x08118824, moveCall = 0x0811882C,
}
M.RECEIVE, M.PLAYER, M.ANC_SFX = 0x080A1588, 0x0812A324, 0x080C19F8
M.PIECES, M.CAPACITY, M.HEALTH, M.HEARTS_FILLER, M.METHOD = 0x0200234B, 0x0200234C, 0x0200234D, 0x02002352, 0x1776
M.COUNT = 76     -- the receipt ids (Gear.lua's tables)

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit, blTarget = F.imm8, F.lit, F.blTarget

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local t = {
    piece = imm8(rom, S.startCmp, 0xF800, 0x2800), mask = imm8(rom, S.startMask, 0xF800, 0x2000),
    give = imm8(rom, S.give, 0xF800, 0x2000), item26 = imm8(rom, S.end26, 0xF800, 0x2800),
    cap = imm8(rom, S.capCmp, 0xF800, 0x2800), add = imm8(rom, S.capAdd, 0xF800, 0x3000),
    sfx = imm8(rom, S.sfx, 0xF800, 0x2000), getSfx = imm8(rom, S.getSfx, 0xF800, 0x2000),
    riseTop = imm8(rom, S.riseCmp, 0xF800, 0x2800), velCmp = imm8(rom, S.velCmp, 0xF800, 0x2800),
    m2 = imm8(rom, S.m2Cmp, 0xF800, 0x2800), m2y = imm8(rom, S.m2Y, 0xF800, 0x2000),
  }
  local ok = t.piece and t.mask and t.give and t.give == t.item26 and t.cap and t.add and t.add > 0 and t.sfx and t.getSfx
    and t.riseTop and t.velCmp and t.velCmp >= 0x80 and t.m2 and t.m2y and t.m2y >= 0x80
    and imm8(rom, S.startAdd, 0xF800, 0x3000) == 1
    and imm8(rom, S.msgCmp, 0xF800, 0x2800) == t.piece and imm8(rom, S.endCmp, 0xF800, 0x2800) == t.piece
    and lit(rom, S.msgCountLit) == M.PIECES and lit(rom, S.endCountLit) == M.PIECES
    and lit(rom, S.methodLit) == M.METHOD and imm8(rom, S.methodClr, 0xF800, 0x2000) == 0
    and blTarget(rom, S.giveCall) == M.RECEIVE and blTarget(rom, S.getSfxCall) == M.ANC_SFX
    and lit(rom, S.healthLit) == M.HEALTH and lit(rom, S.capLit) == M.CAPACITY and lit(rom, S.fillLit) == M.HEARTS_FILLER
    and blTarget(rom, S.sfxCall) == M.PLAYER and blTarget(rom, S.moveCall) ~= nil
  local tab = ok and lit(rom, S.msgTabLit)
  local ytab, xtab, ydef = ok and lit(rom, S.yTabLit), ok and lit(rom, S.xTabLit), ok and lit(rom, S.yDefLit)
  ok = ok and tab and ytab and xtab and ydef and ydef >= 0x8000 and ydef < 0x10000
  if ok then
    t.msgs = {}
    for i = 0, t.mask do t.msgs[i + 1] = rom:u16(tab - 0x08000000 + i * 2) end
    t.yTab, t.xTab = {}, {}
    for i = 0, M.COUNT - 1 do
      t.yTab[i + 1] = rom:u8(ytab - 0x08000000 + i)
      t.xTab[i + 1] = rom:u8(xtab - 0x08000000 + i)
    end
    t.yDef = ydef - 0x10000
    t.m2y = t.m2y - 0x100
    t.riseMin = t.riseTop + 1
    t.velMin = t.velCmp + 1 - 0x100
    -- the fourth piece has no message of its own; the others do
    ok = t.msgs[1] == 0xFFFF and t.msgs[2] ~= 0xFFFF
  end
  if not ok then check(false, "piece124: the piece of heart's receipt, the floor item's spot, the rise") return {} end
  check(true, "piece124: the piece of heart's receipt, the floor item's spot, the rise")
  return t
end

-- ------------------------------------------------------------ run time
local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.msgs and t
end
M.T = T
local function sfx(game, id) if id then pcall(require("src.zelda.alttp.Sfx").start, game, id, "piece124") end end
local function on(game) return not M.disabled and T(game) ~= nil end

-- the pieces byte (Gear.lua's address for the piece's receipt)
function M.pieces(game)
  local t = T(game)
  local g = game.data and game.data.t and game.data.t.gear
  local addr = g and g.addr and g.addr[t.piece + 1]
  if not addr then return nil end
  local inv = require("src.zelda.alttp.Menu").inventory(game)
  return inv[addr] or 0
end

-- the piece's message by the count (nil: none)
function M.pieceMessage(game)
  local t = T(game)
  local n = M.pieces(game)
  local v = n and t.msgs[band(n, t.mask) + 1]
  if not v or v == 0xFFFF then return nil end
  return require("src.zelda.alttp.Text").bmgIndex(v)
end

-- the spot of a receipt that is not a chest's (method 0 / 2 / 3), Link at (lx, ly)
function M.spot(t, item, method, lx, ly)
  if method == 3 then method = 0 end
  local y = t.yDef
  local x = 0
  if method ~= 0 then
    y = (t.yTab[item + 1] or 0) - 0x100
    x = t.xTab[item + 1] or 0
  end
  if method == 2 then y = y + t.m2y end
  return lx + x, ly + y
end

-- the heart container's end (0x26): capacity + n, the filler takes Link up to it
function M.containerEnd(game)
  local t = T(game)
  local st = game.stats
  if not (t and st) then return end
  local hp = st.health or 0
  local cap = st.healthMax or 24
  if cap ~= t.cap then
    cap = cap + t.add
    st.healthMax = cap
    game.heartFill = band((game.heartFill or 0) + band(cap - hp, 0xFF), 0xFF)
    sfx(game, t.sfx)
  end
  game.containerEnds124 = (game.containerEnds124 or 0) + 1
end

-- the second receipt (method 0): held over Link's head for the item's own timer
function M.startContainer(game)
  local t = T(game)
  local G121 = require("src.zelda.alttp.Gift121")
  local t121 = G121.T(game)
  local lk = game.link
  game.receipt = { item = t.give, x = lk.x, y = lk.y - 12, sub = 0, vel = 0,
                   t = t121 and G121.timer(t121, t.give, false) or 2, gift121 = true, piece124 = true }
  game.receipts = (game.receipts or 0) + 1
  game.piece124r = game.receipt
  game.containerReceipts124 = (game.containerReceipts124 or 0) + 1
  sfx(game, t.getSfx)
end

-- the container after the fourth piece: its receipt in a room (the room frame runs receipts);
-- outdoors (OURS: the port's receipt is a room's) its end at once
function M.container(game)
  if game.state == "room" then return M.startContainer(game) end
  M.containerEnd(game)
end

function M.install(G)
  if G.piece124Installed then return end
  G.piece124Installed = true
  -- the fourth piece: no capacity at once
  local get0 = G.getItem
  function G:getItem(id, ...)
    local t = T(self)
    if M.disabled or not t or id ~= t.piece or not self.stats then return get0(self, id, ...) end
    local st = self.stats
    local mx, hp = st.healthMax, st.health
    local r = get0(self, id, ...)
    if M.pieces(self) == 0 then
      st.healthMax, st.health = mx, hp
      self.piece124 = { frame = self.frame }
      self.fourthPieces124 = (self.fourthPieces124 or 0) + 1
    end
    return r
  end
  -- the piece's message by the count
  local msg0 = G.receiptMessage
  if msg0 then
    function G:receiptMessage(item, ...)
      local t = T(self)
      if not M.disabled and t and item == t.piece then return M.pieceMessage(self) end
      return msg0(self, item, ...)
    end
  end
  -- the piece's receipt object (for its end)
  local start0 = G.startReceipt
  if start0 then
    function G:startReceipt(item, ...)
      local res = start0(self, item, ...)
      local pc = self.piece124
      if pc and on(self) and item == T(self).piece and not pc.r then pc.r = self.receipt end
      return res
    end
  end
  -- the rise: chest / floor receipts stand still at the timer's low frames
  local upd0 = G.updateReceipt
  if upd0 then
    function G:updateReceipt(...)
      local r = self.receipt
      local t = T(self)
      if M.disabled or not t or not r or r.waiting or r.gift121 or self.textBox then return upd0(self, ...) end
      local y0, s0 = r.y, r.sub
      local res = upd0(self, ...)
      if self.receipt == r and (r.t or 0) < t.riseMin and (r.y ~= y0 or r.sub ~= s0) then
        r.y, r.sub = y0, s0
        self.riseHeld124 = (self.riseHeld124 or 0) + 1
      end
      return res
    end
  end
  -- the floor item's spot: Heal123's heart container
  local H = require("src.zelda.alttp.Heal123")
  local take0 = H.takeHeart
  function H.takeHeart(game, ...)
    local res = take0(game, ...)
    local t = T(game)
    local r = game.receipt
    if res and on(game) and r and r.heart123 then
      local m = H.T(game) and H.T(game).method or 2
      r.x, r.y = M.spot(t, r.item, m, game.link.x, game.link.y)
      game.floorSpots124 = (game.floorSpots124 or 0) + 1
    end
    return res
  end
  -- the heart container held up: sprite 0xEA's picture (OURS, as Heal123)
  local dr0 = G.drawReceipt
  if dr0 then
    function G:drawReceipt(cx, cy, ...)
      local r = self.receipt
      if r and r.piece124 and on(self) and self.state == "room" and self.spriteGfx then
        local spr = self:spriteGfx()
        if spr and spr.drawActor then
          spr:drawActor({ type = H.SITES.heartType, palace = true, z = 0 }, r.x - cx, r.y - cy, self.frame, self.interior and self.interior.room)
          return
        end
      end
      return dr0(self, cx, cy, ...)
    end
  end
  local up0 = G.update
  function G:update(dt, ...)
    local res = up0(self, dt, ...)
    if on(self) then
      -- the piece's receipt is over: the heart container's receipt
      local pc = self.piece124
      if pc and not pc.r and self.receipt and self.receipt.item == T(self).piece then pc.r = self.receipt end
      if pc and pc.r and self.receipt ~= pc.r and not self.textBox then
        self.piece124 = nil
        if not self.receipt and M.pieces(self) == 0 then M.container(self) end
      elseif pc and not pc.r and not self.textBox and self.frame and pc.frame and self.frame - pc.frame > 2 then
        self.piece124 = nil    -- a piece without a receipt (not a chest's): its container at once
        if not self.receipt then M.container(self) end
      end
      -- the heart container's receipt is over: capacity and filler
      local h = self.piece124r
      if h and self.receipt ~= h then
        self.piece124r = nil
        M.containerEnd(self)
      end
    end
    return res
  end
end

return M
