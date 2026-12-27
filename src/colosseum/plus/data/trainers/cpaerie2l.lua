-- COLOSSEUM+ CPLUS-AERIE2-2 (cpaerie2b): RIMEWATCH STATION's garrison - the backers' TRACKING DIVISION, the scientists who found
-- each legendary for the AERIE II, still wiping their data in the hunters' ice laboratory at the BOARDING TETHER
-- (rooms/aerie2_lab_hall.lua, aerie2_lab_main.lua, aerie2_lab_wing.lua). The post-credits band (road Lv 48-55, the ship's hold
-- 55-58, BRISK 59-60): the station's guards 54-56, the researchers 56-57, DIRECTOR KAEL 58-60. Teams: the guards' hunter
-- POKeMON; the researchers' cold-lab and signal POKeMON (the trackers ran on PORYGON and MAGNETON relays). Species by the
-- disc's index; original data.
local LAB = "D1_labo_B1_bf"
return {
  kind = "trainers",
  ns = "cpaerie2l",
  list = {
    { id = "tove", name = "cpaerie2l.tove_name", model = "pkx_hunter_m_a1", stage = LAB, prize = 7600, intro = "tove_intro", after = "tove_after", beaten = "tove_beaten",
      mons = { { species = 229, level = 54 }, { species = 217, level = 55 }, { species = 215, level = 55 } } },     -- Houndoom, Ursaring, Sneasel
    { id = "marl", name = "cpaerie2l.marl_name", model = "pkx_hunter_f_a2", stage = LAB, prize = 7800, intro = "marl_intro", after = "marl_after", beaten = "marl_beaten",
      mons = { { species = 227, level = 55 }, { species = 221, level = 55 }, { species = 169, level = 56 } } },     -- Skarmory, Piloswine, Crobat
    { id = "ileana", name = "cpaerie2l.ileana_name", model = "pkx_kenkyuin_a1", stage = LAB, prize = 8000, intro = "ileana_intro", after = "ileana_after", beaten = "ileana_beaten",
      mons = { { species = 137, level = 56 }, { species = 82, level = 56 }, { species = 124, level = 57 } } },      -- Porygon, Magneton, Jynx
    { id = "brom", name = "cpaerie2l.brom_name", model = "pkx_kenkyuin_a1", stage = LAB, prize = 8200, intro = "brom_intro", after = "brom_after", beaten = "brom_beaten",
      mons = { { species = 87, level = 56 }, { species = 181, level = 57 }, { species = 91, level = 57 } } },       -- Dewgong, Ampharos, Cloyster
    { id = "kael", name = "cpaerie2l.kael_name", model = "pkx_kenkyuin_a1", stage = LAB, prize = 15000, boss = true, ai = 8, after = "kael_after",
      mons = { { species = 233, level = 58, item = 200 }, { species = 121, level = 58 }, { species = 82, level = 59 }, { species = 124, level = 59 },
        { species = 181, level = 59 }, { species = 230, level = 60, item = 142 } } },                                -- Porygon2, Starmie, Magneton, Jynx, Ampharos, Kingdra
  },
}
