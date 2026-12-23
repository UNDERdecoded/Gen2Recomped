-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 21 (XD-MENUS): THE BATTLE COMMAND WINDOW'S RULE, READ (start.dol window 0x3A,
-- element group 5; its callback 0x8001D088). The window is a 2 x 2 grid of element rows: FIGHT
-- (el 0x133, 17052) / ITEM (0x135, 17053) on the top row, POKeMON (0x134, 17054) / CALL (0x136,
-- 17056) under them; the cursor rows 0x12C / 0x12E / 0x130 / 0x132 (part 0xC2). The callback
-- relabels by the battle kind (0x801EF640(k): the battle's kind == k) and a byte of the window's
-- 0x18-byte parameters (+0x16; the battle code fills it):
--   kind 0x0F / 0x0E (the opening sim, the tutorial): 0x136 = GIVE IN (17055), the 4th stop on;
--   kind 0x0D (Battle Bingo): 0x135 = GIVE IN, 0x134 = 5001, 0x136 = 17468 BINGO, the 4th stop on;
--   kind 6 / 7: 0x135 = GIVE IN, 0x136 empty, the 4th stop off (0x8007CAFC (win, 0x132, 0));
--   else +0x16 set: 0x135 = ITEM, 0x136 = CALL, the 4th stop on;
--   else: 0x135 = GIVE IN, 0x136 empty, the 4th stop off.
-- RECONSTRUCTED: what sets +0x16 (the port: every battle of the story, where the game's frames show
-- ITEM and CALL).

local B = {}
B.TEXT = { FIGHT = 17052, ITEM = 17053, POKEMON = 17054, GIVEIN = 17055, CALL = 17056, BINGO = 17468 }

-- (pure) the four commands in the port's order { FIGHT, ITEM-slot, POKeMON, 4th }; nil = an empty slot
function B.commands(kind, flag16)
  local T = B.TEXT
  if kind == 0x0F or kind == 0x0E then return { T.FIGHT, T.ITEM, T.POKEMON, T.GIVEIN } end
  if kind == 0x0D then return { T.FIGHT, T.GIVEIN, 5001, T.BINGO } end
  if kind == 6 or kind == 7 then return { T.FIGHT, T.GIVEIN, T.POKEMON, nil } end
  if flag16 then return { T.FIGHT, T.ITEM, T.POKEMON, T.CALL } end
  return { T.FIGHT, T.GIVEIN, T.POKEMON, nil }
end

-- the labels for the HUD (XdBattleHud): the names from start.dol's table, fallbacks the round-12 spellings
function B.labels(f, kind, flag16, fallback)
  local ids = B.commands(kind, flag16)
  local out = {}
  for i = 1, 4 do
    local id = ids[i]
    local s
    if id then
      local ok, X20 = pcall(require, "src.xd.Xd20Menu")
      s = ok and f and X20.label(f, id) or nil
      s = s or ({ [B.TEXT.FIGHT] = "FIGHT", [B.TEXT.ITEM] = "ITEM", [B.TEXT.POKEMON] = "POKéMON", [B.TEXT.GIVEIN] = "GIVE IN", [B.TEXT.CALL] = "CALL", [B.TEXT.BINGO] = "BINGO" })[id] or (fallback and fallback[i])
    end
    out[i] = s or ""
  end
  return out
end

return B
