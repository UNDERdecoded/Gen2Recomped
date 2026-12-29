-- -- tr2: GEN 1/2 TERMS POKEAPI HAS NO TABLE FOR.
--
-- PokeAPI's name tables (Glossary.lua) cover Pokémon, moves, items and
-- places.  Story words the old games print in capitals -- TEAM ROCKET, RADIO
-- TOWER, the Gym titles -- are not in them, so the model translated them as
-- plain words ("ÉQUIPE FUSÉE", "TOUR DE LA RADIO") and each line came out
-- different.  This short hand-made list keeps them fixed.
--
-- EVERY ENTRY NEEDS AN OFFICIAL SPELLING CHECK (check = true): they were
-- written from memory of the localized releases, not read from a cartridge.
-- A player's own localized copy (Official.lua) always wins over this list,
-- and PokeAPI's tables win over it too (Glossary.combine).
--
-- Matching is case-insensitive and whole-word (Plan.build), so one spelling
-- per term is enough.

local H = {}

H.NEEDS_OFFICIAL_SPELLING = true

H.TERMS = {
  { en = "TEAM ROCKET", check = true, fr = "TEAM ROCKET", de = "TEAM ROCKET", it = "TEAM ROCKET", es = "TEAM ROCKET", ja = "ロケットだん" },
  { en = "RADIO TOWER", check = true, fr = "TOUR RADIO", de = "RADIOTURM", it = "TORRE RADIO", es = "TORRE RADIO", ja = "ラジオとう" },
  { en = "GYM LEADER", check = true, fr = "CHAMPION D'ARÈNE", de = "ARENALEITER", it = "CAPOPALESTRA", es = "LÍDER DE GIMNASIO", ja = "ジムリーダー" },
  { en = "GYM", check = true, fr = "ARÈNE", de = "ARENA", it = "PALESTRA", es = "GIMNASIO", ja = "ジム" },
  { en = "ELITE FOUR", check = true, fr = "CONSEIL 4", de = "TOP VIER", it = "SUPERQUATTRO", es = "ALTO MANDO", ja = "してんのう" },
  { en = "POKéMON LEAGUE", check = true, fr = "LIGUE POKéMON", de = "POKéMON-LIGA", it = "LEGA POKéMON", es = "LIGA POKéMON", ja = "ポケモンリーグ" },
  { en = "POKéDEX", check = true, fr = "POKéDEX", de = "POKéDEX", it = "POKéDEX", es = "POKéDEX", ja = "ポケモンずかん" },
  { en = "POKéGEAR", check = true, fr = "POKéMATOS", de = "POKéCOM", it = "POKéGEAR", es = "POKéGEAR", ja = "ポケギア" },
  { en = "PROF.OAK", check = true, fr = "PROF.CHEN", de = "PROF.EICH", it = "PROF.OAK", es = "PROF.OAK", ja = "オーキドはかせ" },
  { en = "PROF. OAK", check = true, fr = "PROF. CHEN", de = "PROF. EICH", it = "PROF. OAK", es = "PROF. OAK", ja = "オーキドはかせ" },
  { en = "PROF.ELM", check = true, fr = "PROF.ORME", de = "PROF.LIND", it = "PROF.ELM", es = "PROF.ELM", ja = "ウツギはかせ" },
  { en = "PROF. ELM", check = true, fr = "PROF. ORME", de = "PROF. LIND", it = "PROF. ELM", es = "PROF. ELM", ja = "ウツギはかせ" },
  { en = "SAFARI ZONE", check = true, fr = "PARC SAFARI", de = "SAFARI-ZONE", it = "ZONA SAFARI", es = "ZONA SAFARI", ja = "サファリゾーン" },
  { en = "DAY-CARE", check = true, fr = "PENSION", de = "PENSION", it = "ASILO", es = "GUARDERÍA", ja = "そだてや" },
  { en = "KANTO", check = true, fr = "KANTO", de = "KANTO", it = "KANTO", es = "KANTO", ja = "カントー" },
  { en = "JOHTO", check = true, fr = "JOHTO", de = "JOHTO", it = "JOHTO", es = "JOHTO", ja = "ジョウト" },
  { en = "TRAINER", check = true, fr = "DRESSEUR", de = "TRAINER", it = "ALLENATORE", es = "ENTRENADOR", ja = "トレーナー" },
}

-- { [english] = localized } for `target` (only the languages written above).
function H.terms(target)
  local out = {}
  for _, row in ipairs(H.TERMS) do
    local v = row[target]
    if type(v) == "string" and v ~= "" then out[row.en] = v end
  end
  return out
end

return H
