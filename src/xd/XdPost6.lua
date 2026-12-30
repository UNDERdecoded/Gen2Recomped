-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-POSTGAME-6 (-- xdpost6): THE KNOCKOUT CHALLENGE'S PRIZE MONEY (PYRITE / REALGAM COLOSSEUM receptions).
-- Installed by Xd28Post after XdPost5. Env XDPOST6=0: all of it off (43.31 / 43.32 / 43.33 unhandled, as before).
-- FROM CODE (start.dol USA; class 43 table 0x8040BE60, entry = fn - 16):
--   * 43.31 () = 0x801C1F50 -> 0x801C8194: value 0x319 (793) through the one flag / value store (0x801A0364).
--   * 43.32 (v) = 0x801C1F64 -> 0x801C816C: value 793 = v (0x801A03A4).
--   * 43.33 (n) = 0x801C1FA4 -> 0x801C8128: value 793 += n, returns the new total.
--   * 0x8021A790 (the battle's prize command): when the battle kind's +0x0A byte is set (0x801F732C (0) ->
--     0x801EF8E0) the prize (factor 4) goes to 0x801C8128 - value 793 - instead of the wallet (0x8014C8C0).
--   The scripts: M2_enter_1F / D4_tower_1F_1 info_reception_talk sets 43.32 (0) after "I'll show you in." (50454);
--   colosiamu_result (flag 1852 = won) reads 43.31 -> 40.28 code 75 (50457 "your prize money of $...") -> 43.29 (pays it).
--   The port had 43.31 / 43.32 unhandled (the prize line said $0 and paid nothing) and Xd24Story only logged the banked
--   prize; Xd24Story.pay now calls M.bank (one line, -- xdpost6).
-- No game data here.

local M = { ON = os.getenv("XDPOST6") ~= "0" }
M.VALUE = 0x319 -- 793: the knockout's running prize total
M.MAX = 9999999 -- FITTED: the wallet's cap (the store's own width is not read)
M.stats = { get31 = 0, set32 = 0, add33 = 0, banked = 0, total = 0 }

local function log(s, line) if s and s.log then pcall(s.log, s, "xdpost6 " .. line) end end
local function argN(n, k)
  local v = n and n.top and n.top(k) or nil
  return v and type(v.v) == "number" and v.v or 0
end

-- (pure) value 793 after adding n (0x801C8128; clamped to 0 .. MAX)
function M.add(st, n)
  local St = require("src.xd.XdState")
  local v = math.floor(St.val(st, M.VALUE) + (n or 0))
  if v < 0 then v = 0 elseif v > M.MAX then v = M.MAX end
  St.setVal(st, M.VALUE, v)
  return v
end

-- Xd24Story.pay's banked branch: a won battle of a bank kind adds its prize to the running total
function M.bank(st, prize)
  if not (M.ON and st and type(prize) == "number" and prize > 0) then return nil end
  M.stats.banked = M.stats.banked + 1
  local v = M.add(st, prize)
  M.stats.total = v
  return v
end

function M.natives(s, nat)
  if not M.ON then return end
  nat[43] = nat[43] or {}
  local c = nat[43]
  local St = require("src.xd.XdState")
  c[31] = function()
    M.stats.get31 = M.stats.get31 + 1
    local v = s.state and St.val(s.state, M.VALUE) or 0
    log(s, ("43.31: knockout prize total %d"):format(v))
    return v
  end
  c[32] = function(_, _, n)
    M.stats.set32 = M.stats.set32 + 1
    if s.state then St.setVal(s.state, M.VALUE, math.floor(argN(n, 1))) end
    log(s, ("43.32: knockout prize total = %d"):format(math.floor(argN(n, 1))))
    return 0
  end
  c[33] = function(_, _, n)
    M.stats.add33 = M.stats.add33 + 1
    return s.state and M.add(s.state, argN(n, 1)) or 0
  end
end

-- ---- the REALGAM BATTLE CD shop (0x8006314C: shop id 16 is replaced by 0x80063334's pick) ----
-- FROM CODE: 0x80063334 reads shops 16 / 17 / 18's item lists (0x80060A10, the ids at 0x803C25B4) and takes each one's first
-- three items - 533 = BATTLE CD numbers; 0x8028C010 (n) = CD row n's CLEARED flag (+0x1C, 0x801A02F0). Any of shop 16's three
-- not cleared -> 16; else any of shop 17's three not cleared -> 17; else 18 (shop 18's own three are read but not tested).
M.CD_SHOPS = { 16, 17, 18 }
M.CD_ITEM0 = 533
-- (pure) the shop id for a 40.39 (16): shops = { [id] = { items = { item ids } } }, cleared(n) -> bool
function M.cdShop(shops, cleared)
  for k = 1, 2 do
    local id = M.CD_SHOPS[k]
    local items = shops and shops[id] and shops[id].items or {}
    for i = 1, 3 do
      local it = items[i]
      if not it or not cleared(it - M.CD_ITEM0) then return id end
    end
  end
  return M.CD_SHOPS[3]
end

function M.installShop()
  local okM, Mart = pcall(require, "src.xd.Xd20MenuMart")
  if not okM or Mart._xdpost6 then return end
  Mart._xdpost6 = true
  local o = Mart.open
  Mart.open = function(bag, shopId, ...)
    if M.ON and shopId == M.CD_SHOPS[1] then
      local okS, pick = pcall(function()
        local marts = require("src.xd.Xd20MenuData").marts(bag.f)
        local rows = require("src.xd.XdPost5").load(bag.f)
        local sh = bag.shop and bag:shop()
        local st = sh and sh.st
        local St = require("src.xd.XdState")
        if not (marts and marts.shops and rows and st and st.flags) then return nil end
        return M.cdShop(marts.shops, function(n) local r = rows[n]; return r and r.flag and St.flag(st, r.flag) == 1 or false end)
      end)
      if okS and pick and pick ~= shopId then
        M.stats.shop = (M.stats.shop or 0) + 1
        local sc = bag.f and bag.f.scripts
        log(sc, ("40.39 (16): BATTLE CD shop -> %d (0x80063334)"):format(pick))
        shopId = pick
      end
    end
    return o(bag, shopId, ...)
  end
end

function M.install(XS)
  if XS._xdpost6 then return end
  XS._xdpost6 = true
  pcall(M.installShop)
  local o = XS.natives
  XS.natives = function(s)
    local nat = o(s)
    pcall(M.natives, s, nat)
    return nat
  end
end

function M.summary()
  local t = M.stats
  return ("xdpost6: 43.31 %d 43.32 %d 43.33 %d banked %d total %d"):format(t.get31, t.set32, t.add33, t.banked, t.total)
end

return M
