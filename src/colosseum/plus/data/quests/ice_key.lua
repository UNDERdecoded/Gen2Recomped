-- COLOSSEUM+ NORTHERN ICE REGION, round 1: the KEY QUEST of the ICE VAULT (LQ11 Regice's entrance in THE DEEP RIME) - "The Rime
-- Seal" -> the RIME KEY (key item, + row 0x7E3B = LEGENDS' reserved LQ11 row; plus/legends/LegendKeys' pattern, COLOSSEUM_PLUS.md
-- 8 "keys" and 15.23). GATE: the plan's LQ11 conditions as far as they exist (after the credits + STRENGTH's badge 2; E3 is not
-- built - LQ11's round adds its flag) AND the region's main quest done. Giver: OLD VIDAR, an ice-cutter in the warden's lodge at
-- RIMEHOLD (new character; the disc's old-man row by reference). Steps: VIDAR (the diggers who came up the glacier) -> ORRIN,
-- the Snagem vault digger in THE DEEP RIME (a battle) -> the diggers' cache frozen under a SNOW PILE (FIRE, TypePuzzle) ->
-- back to VIDAR, who knows the key they cut: the RIME KEY. The seal then answers (ice.vault_seal) - the vault itself is LQ11's.
-- legendKey here (the LQ11 file does not exist yet): LQ11's round moves it into lq11.lua with locks / keep flags.
local GATE = { all = { { credits = true }, { badges = 2 }, { flag = "ice.done" } } }
return {
  kind = "quest",
  id = "ice_key",
  title = "The Rime Seal",
  type = "main",
  offer = GATE,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:rimehold_lodge", label = "ice_key.where" },
  giver = "vidar",
  legendKey = { item = "rime_key", row = 0x7E3B, quest = "ice_key", keep = {}, locks = {} },
  flags = { "asked", "beat_orrin", "cache_thawed", "key", "migrated" },
  speakers = { vidar = { name = "vidar_name", npc = "rimehold_elder" }, orrin = { name = "orrin_name", npc = "ice_orrin" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:rimehold_lodge" } },
    { id = "orrin", text = "step_orrin", flag = "beat_orrin", where = { room = "plus:ice_cave2" } },
    { id = "cache", text = "step_cache", flag = "cache_thawed", where = { room = "plus:ice_cave2" } },
    { id = "key", text = "step_key", flag = "key", where = { room = "plus:rimehold_lodge" } },
  },
  typePuzzles = {
    { id = "cache", wired = true, obstacle = "cache", type = "FIRE", room = "plus:ice_cave2", at = "the diggers' camp",
      what = "a FIRE-type POKeMON melts the snow pile over the diggers' cache", alt = "the ORRE RANGERS' loan POKeMON" },
  },
  scripts = {
    talk_vidar = function(p)
      p.speaker("vidar")
      if p.flag("key") then p.say("vidar_after"); return end
      if not (p.flag("ice.done") and p.discFlag(1144)) then p.say("vidar_idle"); return end
      if p.badges() < 2 then p.say("vidar_not_yet"); return end
      if not p.flag("asked") then
        p.say("vidar_ask")
        p.setFlag("asked")
        p.setQuest("active")
        return
      end
      if p.flag("cache_thawed") and p.flag("beat_orrin") then
        p.say("vidar_key")
        p.setFlag("key")
        p.speaker(nil)
        p.say("got_key")
        p.speaker("vidar")
        p.say("vidar_go")
        p.setQuest("done")
        return
      end
      if p.flag("beat_orrin") then p.say("vidar_cache"); return end
      p.say("vidar_wait")
    end,
    talk_orrin = function(p)
      p.speaker("orrin")
      if p.flag("cache_thawed") then p.say("orrin_after"); return end
      if p.flag("beat_orrin") then p.say("orrin_cache"); return end
      p.say("orrin_intro")
      local r = p.trainer("orrin")
      if r ~= "won" then return end
      p.speaker("orrin")
      p.say("orrin_beaten")
      p.setFlag("beat_orrin")
    end,
  },
}
