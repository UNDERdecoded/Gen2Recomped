-- COLOSSEUM+ DAYNIGHT round 1: CIPHER RAID parties (COLOSSEUM_PLUS.md 44.5). A raid can come at any point of the game, so the
-- levels here are placeholders: DayNight.scaleRaid sets them from Wes's party (top-three average; lookouts -3, the peon -2,
-- the captain +1) when the battle starts. No Shadow POKeMON (the + roster's rule: one Shadow per species - raids field none).
local function T(id, role, name, prize, intro, after, beaten, mons)
  return { id = id, role = role, name = name, model = "pkx_agent_m_a1", prize = prize, lose = "continue", intro = intro, after = after, beaten = beaten, mons = mons }
end
return {
  kind = "trainers",
  ns = "dnraid",
  list = {
    -- PHENAC MART
    T("pm_g1", "lookout", "lookout_name", 640, "look_intro_a", "look_after_a", "look_beaten", { { species = 286, level = 20 }, { species = 41, level = 20 } }), -- Poochyena, Zubat
    T("pm_g2", "lookout", "lookout_name", 640, "look_intro_b", "look_after_b", "look_beaten", { { species = 109, level = 20 }, { species = 88, level = 20 } }), -- Koffing, Grimer
    T("pm_peon", "peon", "peon_name", 800, "peon_intro", "peon_after", "peon_beaten", { { species = 42, level = 20 }, { species = 228, level = 20 } }), -- Golbat, Houndour
    T("pm_captain", "captain", "captain_pm_name", 2400, nil, nil, nil, { { species = 287, level = 22 }, { species = 110, level = 22 }, { species = 89, level = 22 } }), -- Mightyena, Weezing, Muk
    -- AGATE MART
    T("am_g1", "lookout", "lookout_name", 640, "look_intro_a", "look_after_a", "look_beaten", { { species = 167, level = 20 }, { species = 44, level = 20 } }), -- Spinarak, Gloom
    T("am_g2", "lookout", "lookout_name", 640, "look_intro_b", "look_after_b", "look_beaten", { { species = 377, level = 20 }, { species = 41, level = 20 } }), -- Shuppet, Zubat
    T("am_peon", "peon", "peon_name", 800, "peon_intro", "peon_after", "peon_beaten", { { species = 168, level = 20 }, { species = 109, level = 20 } }), -- Ariados, Koffing
    T("am_captain", "captain", "captain_am_name", 2400, nil, nil, nil, { { species = 378, level = 22 }, { species = 169, level = 22 }, { species = 45, level = 22 } }), -- Banette, Crobat, Vileplume
    -- THE STAND's DINER
    T("sd_g1", "lookout", "lookout_name", 640, "look_intro_a", "look_after_a", "look_beaten", { { species = 344, level = 20 }, { species = 27, level = 20 } }), -- Cacnea, Sandshrew
    T("sd_g2", "lookout", "lookout_name", 640, "look_intro_b", "look_after_b", "look_beaten", { { species = 286, level = 20 }, { species = 66, level = 20 } }), -- Poochyena, Machop
    T("sd_peon", "peon", "peon_name", 800, "peon_intro", "peon_after", "peon_beaten", { { species = 28, level = 20 }, { species = 67, level = 20 } }), -- Sandslash, Machoke
    T("sd_captain", "captain", "captain_sd_name", 2400, nil, nil, nil, { { species = 345, level = 22 }, { species = 319, level = 22 }, { species = 229, level = 22 } }), -- Cacturne, Claydol, Houndoom
  },
}