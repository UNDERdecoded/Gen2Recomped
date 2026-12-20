-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POSTGAME round 4: E12 SUMMIT AND CUPS and LQ16 ASHES ON THE SUMMIT joined to the game (COLOSSEUM_PLUS.md
-- 3.5 E12, 8 LQ16, 9 #23).
--   * apply(c) (content load, from postgame/CellKit.apply's "-- postgame3" line): the summit rooms' organic shapes
--     (plus/lava/LavaShape, as umbral/E4Link does for the caldera);
--   * THE HO-OH GIFT MOMENT (the user's D-DEX1): the disc gives HO-OH from start.dol on the CONTINUE path (STORY r73's
--     field/HoOh73: flag 1144, all 48 disc Shadows purified, flag 2813 clear, value 2222 == 0). Its seam
--     `HoOh73.HOLD(f, why)` is set here (never by editing HoOh73): in a COLOSSEUM+ session (plus/PlusBoot.active) it
--     returns true - the vanilla gift is withheld (no HO-OH, 2813 left clear) - and sets the + flag `lq16.moment`
--     (LQ16's gate: the summit's rainbow drew the Collector's crew first). With no + session (a VANILLA save) it returns
--     false: the disc's gift exactly as is.
-- Nothing of the disc is read or written here.

local M = {}
M.HOOH = 250
M.stats = { applied = 0, shaped = 0, held = 0, passed = 0 }

function M.apply(c)
  local rooms = c and c.rooms
  if type(rooms) ~= "table" then return false end
  for id, room in pairs(rooms) do
    if tostring(id):find("^plus:e12_") and room.shape and not room._lavaShape then
      if pcall(require("src.colosseum.plus.lava.LavaShape").apply, room) then M.stats.shaped = M.stats.shaped + 1 end
    end
  end
  M.installSeam() -- the Ho-Oh gift seam (field/HoOh73.HOLD)
  M.fossils(rooms)
  pcall(require, "src.colosseum.plus.umbral.E12Summit") -- postgame5: the summit rooms' mountain-top backdrop (kind "summit")
  M.stats.applied = M.stats.applied + 1
  return true
end

-- the decision, pure (tests): a + session and a gift row of species 250 -> hold the gift, open LQ16
function M.holdGift(session, giftRow)
  if not (session and session.store and type(giftRow) == "table") then return false end
  if giftRow.species ~= M.HOOH then return false end
  pcall(session.store.setFlag, session.store, "lq16.moment", true)
  session.store.dirty = true
  M.stats.held = M.stats.held + 1
  return true
end

-- the seam's function (exported for the tests): hold in a + session, never in a vanilla one
function M.hold(f, why)
  local okB, PB = pcall(require, "src.colosseum.plus.PlusBoot")
  local session = okB and PB.active or nil
  if not session then M.stats.passed = M.stats.passed + 1; return false end
  local held = M.holdGift(session, { species = M.HOOH })
  if held then pcall(function() require("src.core.Logger").info("colosseum+ lq16: the Ho-Oh gift moment in a + save (" .. tostring(why) .. ") - held; LQ16 opens") end) end
  return held
end
function M.installSeam()
  local ok, H73 = pcall(require, "src.colosseum.field.HoOh73")
  if not (ok and type(H73) == "table") then return false end
  if H73.HOLD ~= M.hold then H73.HOLD = M.hold end
  return true
end

-- postgame5: the FOUR FOSSIL SITES of the E12 FOSSIL REVIVER (COLOSSEUM_PLUS.md 10.7: Helix in the ROCK VAULT, Dome in
-- RUSTGATE's deep shaft, Root in STARFALL BASIN; the Claw in the SUNSCAR caldera's ASH FLATS while the Glass Flats are
-- unbuilt). The rooms belong to other workstreams (LEGENDS / GROUDON-era files, not edited): each gets, by id and once,
-- a glinting rubble mark (non-solid) and a walk-in trigger a few steps in from its entry - quests/e12.lua `fos_<k>`.
local AFTER = { credits = true }
M.FOSSIL_SITES = {
  { k = "helix", room = "plus:lq10_vault", x = 40, y = 0, z = 192 },
  { k = "dome", room = "plus:i3_haulage", x = 36, y = 0, z = 272 },
  { k = "root", room = "plus:e8_basin", x = -40, y = 0, z = 226 },
  { k = "claw", room = "plus:e4_flats", x = 36, y = 0, z = 206 },
}
function M.fossils(rooms)
  local n = 0
  for _, s in ipairs(M.FOSSIL_SITES) do
    local room = rooms[s.room]
    if type(room) == "table" then
      local want = { all = { AFTER, { flag = "e12.fos_" .. s.k, is = false } } }
      local function add(list, e)
        room[list] = room[list] or {}
        for _, o in ipairs(room[list]) do if o.id == e.id then return end end
        room[list][#room[list] + 1] = e
      end
      add("triggers", { id = "e12_fos_" .. s.k, x = s.x, y = s.y, z = s.z, w = 14, d = 14, h = 30, script = "e12.fos_" .. s.k, when = want, uxHint = "clue" })
      add("props", { id = "e12_fos_mark_" .. s.k, piece = "desert.rock_shards", x = s.x, y = s.y, z = s.z - 4, f = 30, scale = 0.5, solid = false, when = want })
      n = n + 1
    end
  end
  M.stats.fossilSites = n
  return n
end

M.installSeam()
return M
