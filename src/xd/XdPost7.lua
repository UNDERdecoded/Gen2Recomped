-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-POSTGAME-7 (-- xdpost7): 43.67, THE GIVE WITH A KIND (the last BATTLE CD source the port lacked).
-- Installed by Xd28Post after XdPost6. Env XDPOST7=0: off (43.67 unhandled, as before: "native 43.67 not modelled").
-- FROM CODE (start.dol USA; class 43 table 0x8040BE60, entry = fn - 16):
--   * 43.67 (kind, item, n, jingle) = 0x801C2754: the four arguments (int / float / object read) -> 0x80121418
--     (kind & 0xFF, item, n, jingle != 0). 0x80121418 is 0x80121668's body (Xd21Box.give) with a wait for sound 0x3CE's
--     load first and the jingle (0x3CE through 0x80125E00) only when the 4th argument is set; then the same kinds:
--     1 / 4 an item (1 with the "found" line), 2 money, 3 and >= 5 nothing.
--   The scripts' two uses (census of every room script): M1_gym_B1 talk_305_kirari 43.67 (1, 568, 1, 1) = BATTLE CD 35
--   (a sparkle in PHENAC STADIUM B1) and S2_building_1F_2 talk_110_takara 43.67 (1, 318, 1, 1). Both pass jingle 1.
-- THE 17 CDs XD-POSTGAME-6 found no source for (its scan looked for an immediate CD id before 43.26 / 40.28 only):
--   14 / 15: 43.27 (item, n) = 0x801C82C8, the silent bag add after the talk's own line (M3_houseB_1F talk_118_pokemon,
--   M1_out talk_104_powalen) - the port's Xd6Field 43.27 adds it. 21 / 22 / 24 / 36 / 38 / 40 (PYRITE bookshelves:
--   M2_building_2F / M2_guild_1F_1 / M2_building_1F / _4F / _3F / M2_houseA_1F check_bookshelf) and 31 (D6_out_foot
--   talk_108_sailor1): 35.73 mode 14 (msg, item, n) - Xd29Colo's mode 14. 34 / 37 / 39 / 41 / 43 / 45 / 48: D4_tower_1F_3
--   other_side (called from talk_112_info and from first_clear): for each of CDs 33 / 36 / 38 / 40 / 42 / 44 / 47 (array
--   0x202) whose CLEARED flag (1788 + CD) is set and whose partner (array 0x203) is not in the bag -> 35.73 mode 14
--   (33031, partner, 1); XdArr1 holds the arrays' disc values. 35: 43.67 above (was unhandled - fixed here).
-- No game data here.

local M = { ON = os.getenv("XDPOST7") ~= "0" }
M.stats = { give67 = 0, items = 0 }
M.KINDS = { ITEM = 1, MONEY = 2, NONE = 3, ITEM_QUIET = 4 }

local function log(s, line) if s and s.log then pcall(s.log, s, "xdpost7 " .. line) end end
local function argN(n, k)
  local v = n and n.top and n.top(k) or nil
  return v and type(v.v) == "number" and math.floor(v.v) or 0
end

-- (pure) 0x80121418's kind byte -> the Xd21Box.give kind it runs (kinds >= 5 and 3 give nothing)
function M.kindOf(k)
  k = (k or 0) % 256
  if k == 1 or k == 2 or k == 4 then return k end
  return 3
end

function M.natives(s, nat)
  if not M.ON then return end
  nat[43] = nat[43] or {}
  nat[43][67] = function(_, th, n)
    local kind, item, qty, jingle = M.kindOf(argN(n, 1)), argN(n, 2), argN(n, 3), argN(n, 4)
    return s:wait(th, "message", function(w)
      M.stats.give67 = M.stats.give67 + 1
      if kind == 1 or kind == 4 then M.stats.items = M.stats.items + 1 end
      log(s, ("43.67: give kind %d item %d x%d jingle %d"):format(kind, item, qty, jingle))
      local ok = pcall(require("src.xd.Xd21Box").give, s, kind, item, qty, function() w.closed = true end)
      if not ok then w.closed = true end
    end, function(w) return w.closed end)
  end
end

function M.install(XS)
  if XS._xdpost7 then return end
  XS._xdpost7 = true
  local o = XS.natives
  XS.natives = function(s)
    local nat = o(s)
    pcall(M.natives, s, nat)
    return nat
  end
end

function M.summary()
  return ("xdpost7: 43.67 gives %d (items %d)"):format(M.stats.give67, M.stats.items)
end

return M
