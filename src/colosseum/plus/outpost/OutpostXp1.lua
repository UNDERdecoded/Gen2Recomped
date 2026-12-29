-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, OUTPOST-LEVEL-1 (tag "-- obxp1"; user 2026-12-28: "the progression could be adjusted you seem to level up
-- really quick" = the BUILDER LEVEL): slower levels, XP paid once for a piece, unlocks at every level, saves converted.
-- Pure (no love.*). M.ON = the switch (M.set turns the rules on / off; saves convert either way at their next load).
--   * PAY: gathering 1 per unit; a crafted material 1, a kit / tool by what it is made of; a placed piece 2, only when your
--     outposts hold MORE pieces than ever before (stats.xpp) - placing, picking up and placing again pays nothing; battles,
--     catches and missions pay more, so they count next to chopping.
--   * CURVE: XP_K * (level - 1) ^ XP_P, fitted to mixed play: L5 ~1 h, L10 ~3.5 h, L20 ~11 h, L30 ~21 h, L40 ~35 h.
--   * UNLOCKS: only decor, game props and house kits move later; tools, machines, walls, doors, bags stay where they were.
--   * SAVES: OutpostState.clean -> M.onLoad: a stored total becomes the same level and the same share of its bar on the
--     other curve, once. The marker lives in o.stats (xpv): an older build's load filter keeps any number in there, so a save
--     that went through an older build is not converted twice. Recipes open at the old level stay open (o.unlocked).

local M = {}
M.ON = true
M.V = 2 -- stats.xpv: 2 = this curve, none = the first one
local floor, max, min, ceil = math.floor, math.max, math.min, math.ceil

M.PAY = { gather = 1, craft = 1, place = 2, wildWin = 20, catch = 40, CATCH_BASE = 40, snag = 100, XP_K = 440, XP_P = 1.5 }
M.CRAFT_MAX, M.TOOL_MIN = 20, 5
M.MISSION_K = { starter = 5, daily = 4, milestone = 5 } -- x the reward's first XP

-- recipe -> its new level (every one of these is decor, a game prop or a house kit; none needed by a quest or a mission)
M.LEVELS = {
  g_pyrite_crate_stack_a = 5, g_outskirt_drums_green_pair = 7, g_pyrite_barrel_group = 9, g_pyrite_crates_red_teal = 10, g_furnish_trash_bin = 11,
  g_phenac_planter_round = 13, g_pyrite_barrel_sheet = 13, g_outskirt_drums_green_trio = 14, g_outskirt_wagon_wheel = 15, g_under_barrels_pair = 15,
  g_pyrite_crate_stack_barrel = 16, g_interiors_vase_red = 17, g_interiors_vase_green = 17, g_outskirt_fence_corner = 17,
  g_agate_plank_square = 18, g_furnish_wardrobe = 18, g_interiors_locker = 19, g_interiors_armchair = 19, g_furnish_bonsai = 21, g_snagem_scrap_seat = 21,
  g_pyrite_crates_barrel = 22, g_under_crates_barrels = 23, g_furnish_under_drums = 23, h_greenhouse = 24, g_furnish_mart_shelf_wood = 24,
  g_lights_street_lamp = 25, g_agate_deck_a = 27, g_outskirt_crate_wheel = 29, h_garage = 30, g_pyrite_crate_pair = 31, g_outskirt_crate_weathered_a = 32,
  g_realgam_planter_box = 33, g_furnish_pc_terminal = 34, g_outskirt_generator_slab = 35, g_phenac_palm_planter = 37, g_phenac_palm = 38,
  g_pyrite_water_tank = 39, g_phenac_fountain = 40,
}

-- ---- the tables (OutpostData's last "-- obxp1" line) -----------------------------------------------------------------------
function M.extend(D)
  M.D = D
  if not M.OLD then
    M.OLD = {}
    for k in pairs(M.PAY) do M.OLD[k] = D.XP[k] end
    M.OLD_LVL = {}
    for k, v in pairs(D.RECIPE_LVL) do M.OLD_LVL[k] = v end
  end
  M.apply()
  return D
end
function M.apply()
  local D = M.D
  for k, v in pairs(M.ON and M.PAY or M.OLD) do D.XP[k] = v end
  for id, L in pairs(M.LEVELS) do if M.OLD_LVL[id] then D.RECIPE_LVL[id] = M.ON and L or M.OLD_LVL[id] end end
  if M.missions then M.scaleMissions(M.missions) end
end
function M.set(on) M.ON = on and true or false; M.apply() end
-- the missions' XP (OutpostProgress' "-- obxp1" line)
function M.scaleMissions(list)
  M.missions = list
  for _, m in ipairs(list) do
    m.xp0 = m.xp0 or (m.reward and m.reward.xp) or 0
    if m.reward then m.reward.xp = M.ON and m.xp0 * (M.MISSION_K[m.kind] or 1) or m.xp0 end
  end
end

-- ---- pay ------------------------------------------------------------------------------------------------------------------
-- a craft of recipe r: a material 1; a kit, tool or bag by what it takes (half its units, 1..20)
function M.craftXp(r)
  local D = M.D
  if not M.ON then return D.XP.craft end
  local out = r.out[1]
  if D.MAT[out] then return D.XP.craft end
  local n = 0
  for _, k in pairs(r.need or {}) do n = n + k end
  return max(out:sub(1, 2) == "t:" and M.TOOL_MIN or 1, min(M.CRAFT_MAX, ceil(n / 2)))
end

-- every piece standing in every outpost
function M.standing(o)
  local n = 0
  for _, b in pairs(o.bases or {}) do n = n + #(b.pieces or {}) end
  return n
end
-- n pieces were just put down -> how many of them count (the outposts grew past their largest size so far), XP paid for those
function M.placed(o, n)
  o.stats = o.stats or {}
  local total, paid = M.standing(o), o.stats.xpp or 0
  local k = min(floor(n or 1), total - paid)
  if k <= 0 then return 0 end
  o.stats.xpp = total
  require("src.colosseum.plus.outpost.OutpostState").addXp(o, k * M.D.XP.place, "place")
  return k
end

-- ---- saves ----------------------------------------------------------------------------------------------------------------
function M.curve(c, level) if level <= 1 then return 0 end return floor(c.XP_K * (level - 1) ^ c.XP_P) end
function M.levelIn(c, xp) local L = 1; while L < M.D.XP.MAX_LEVEL and xp >= M.curve(c, L + 1) do L = L + 1 end return L end
-- XP on curve a -> the same level and share of the bar on curve b (past the last level: the same share of the next bar)
function M.convert(xp, a, b)
  xp = max(0, floor(tonumber(xp) or 0))
  local L = M.levelIn(a, xp)
  local a1, a2, b1, b2 = M.curve(a, L), M.curve(a, L + 1), M.curve(b, L), M.curve(b, L + 1)
  return b1 + floor((xp - a1) / (a2 - a1) * (b2 - b1) + 1e-6), L
end

-- a loaded record (OutpostState.clean's end; o = the cleaned one) -> true when it was converted
function M.onLoad(o)
  local st = o.stats
  local isNew = (tonumber(st.xpv) or 0) >= M.V
  local done = false
  if isNew ~= M.ON then
    local from, to = isNew and M.PAY or M.OLD, M.ON and M.PAY or M.OLD
    local L
    o.xp, L = M.convert(o.xp, from, to)
    if M.ON then -- a recipe this level had already opened stays open
      for id, new in pairs(M.LEVELS) do
        local was = M.OLD_LVL[id]
        if was and was <= L and new > L then o.unlocked = o.unlocked or {}; o.unlocked[id] = true end
      end
    end
    st.xpv = M.ON and M.V or nil
    o.level = L
    done = true
  end
  if M.ON and not st.xpp then st.xpp = M.standing(o) end -- the pieces already standing were paid when they were placed
  return done
end

return M
