-- COLOSSEUM+ LIGHT round 2: chapter I4 "The First Glow" - its MAIN quest (COLOSSEUM_PLUS.md 3.4 I4, 7, 9 #7).
-- Gate: the first purification at the RELIC STONE (the + flag light.first_purify, set by plus/light/LightField when any
-- of the disc's purification flags is set or a party member has been purified - READ ONLY of the disc). The chapter
-- belongs before the Under's lab chain (disc flag 1086); like I2 / I3 it stays open afterwards if never started.
-- Giver: SEFA, Agate's elder-archivist (new character; the disc's old-woman character row by reference) by the RELIC STONE
-- (overlays/M3_shrine_1F_i4.lua). The story: Rui saw a warm gold shimmer when Wes's POKeMON was purified; Sefa explains the
-- old idea of LIGHT and the elders open the RELIC HOLLOW behind the stone (4 rooms: plus:i4_stair, i4_roots, i4_echo,
-- relic_circle). Sefa's verse opens the stair's inner slab, the ROOT GALLERY (Cipher has sniffed it out: VANTE, a 3.7
-- re-issue holder), the ECHO HALL's three stones woken in the verse's order (SUN, HEART, BIRD), and the RELIC CIRCLE: a
-- wild, naturally LIGHT NATU and its BOND encounter (plus/light/LightBond: CALL, show, hold back). The END BEAT: Sefa at
-- the Circle sets light.unlocked (p.lightUnlock: Glow starts for every POKeMON, R2). The Circle's stones then hold the
-- RADIANT TRIAL, the LIGHT RITUAL, the IRIDESCENT PRISM and the Light-move teaching (plus/light/LightRitual / LightField).
-- Side quests: SQ24 Elder's Tea, SQ26 Healing Herbs, SQ27 Grandmother's Wish, SQ28 Archive Gaps, SQ57 First Light.
local OFFER = { flag = "light.first_purify" }
return {
  kind = "quest",
  id = "i4",
  title = "The First Glow",
  type = "main",
  chapter = "I4",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "M3_shrine_1F", x = 26, z = -4, label = "i4.where" },
  giver = "sefa",
  flags = { "asked", "verse", "roots", "s_sun", "s_heart", "s_bird", "echo_open", "circle", "natu", "done",
    "seen_stair", "seen_roots", "seen_echo", "seen_circle", "natu_rest", "rewarded" },
  speakers = {
    sefa = { name = "sefa_name", npc = "i4_sefa" },
    sefa2 = { name = "sefa_name", npc = "i4_sefa_circle" },
    lio = { name = "lio_name", npc = "i4_lio" },
  },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "M3_shrine_1F", x = 26, z = -4 } },
    { id = "verse", text = "step_verse", flag = "verse", where = { room = "plus:i4_stair", x = 60, z = -150 } },
    { id = "roots", text = "step_roots", flag = "roots", where = { room = "plus:i4_roots", x = 0, z = -220 } },
    { id = "echo", text = "step_echo", flag = "echo_open", where = { room = "plus:i4_echo", x = 0, z = -120 } },
    { id = "circle", text = "step_circle", flag = "circle", where = { room = "plus:relic_circle", x = 0, z = 120 } },
    { id = "natu", text = "step_natu", flag = "natu", where = { room = "plus:relic_circle", x = 0, z = -30 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:relic_circle", x = 40, z = 40 } },
  },
  scripts = {
    -- SEFA by the stone: the gold shimmer, the old idea, the Hollow opened
    talk_sefa = function(p)
      p.speaker("sefa")
      if p.flag("done") then p.say("sefa_after"); return end
      if p.flag("asked") then p.say("sefa_wait"); return end
      p.say("sefa_ask")
      p.speaker(nil)
      p.say("rui_glow")
      p.speaker("sefa")
      p.say("sefa_lore")
      p.setFlag("asked"); p.setQuest("active")
    end,
    gate_closed = function(p) if not p.flag("asked") then p.speaker(nil); p.say("gate_locked") end end,
    -- first steps into the rooms
    stair = function(p) if not p.flag("seen_stair") then p.setFlag("seen_stair"); p.speaker(nil); p.say("stair_first") end end,
    roots = function(p) if not p.flag("seen_roots") then p.setFlag("seen_roots"); p.speaker(nil); p.say("roots_first") end end,
    roots_end = function(p) if not p.flag("roots") then p.setFlag("roots") end end,
    echo = function(p) if not p.flag("seen_echo") then p.setFlag("seen_echo"); p.speaker(nil); p.say("echo_first") end end,
    circle = function(p)
      if not p.flag("circle") then p.setFlag("circle") end
      if p.flag("natu_rest") then p.setFlag("natu_rest", false) end -- (the NATU has rested while Wes was away)
      if not p.flag("seen_circle") then p.setFlag("seen_circle"); p.speaker(nil); p.say("circle_first") end
    end,
    -- Sefa's verse: reading it opens the stair's inner slab
    verse = function(p)
      p.speaker(nil)
      p.say("verse_sign")
      if not p.flag("verse") then p.setFlag("verse"); p.say("verse_open") end
    end,
    -- the ECHO HALL's three stones: SUN, HEART, BIRD in this order (a wrong touch puts every glow out)
    stone_sun = function(p)
      p.speaker(nil)
      if p.flag("echo_open") or p.flag("s_sun") then p.say("stone_lit"); return end
      p.say("stone_sun"); p.setFlag("s_sun"); p.say("stone_wake")
    end,
    stone_heart = function(p)
      p.speaker(nil)
      if p.flag("echo_open") or p.flag("s_heart") then p.say("stone_lit"); return end
      p.say("stone_heart")
      if not p.flag("s_sun") then p.setFlag("s_sun", false); p.say("stone_wrong"); return end
      p.setFlag("s_heart"); p.say("stone_wake")
    end,
    stone_bird = function(p)
      p.speaker(nil)
      if p.flag("echo_open") or p.flag("s_bird") then p.say("stone_lit"); return end
      p.say("stone_bird")
      if not (p.flag("s_sun") and p.flag("s_heart")) then p.setFlag("s_sun", false); p.setFlag("s_heart", false); p.say("stone_wrong"); return end
      p.setFlag("s_bird"); p.say("stone_wake")
      p.setFlag("echo_open"); p.say("stone_done")
    end,
    pair_panel = function(p) p.speaker(nil); p.say("pair_panel") end,
    -- the shining NATU on the middle stone: the BOND encounter (encounters/i4.lua `natu`, plus/light/LightBond)
    natu = function(p)
      if p.flag("natu") then return end
      p.speaker(nil)
      if p.flag("natu_rest") then p.say("natu_gone"); return end
      p.say("natu_see")
      p.say("natu_tip")
      if not p.yesno("natu_ready") then return end
      p.wild("natu")
      -- joined: LightBond put it in the party / PC as a LIGHT POKeMON and set i4.natu (the table's bond.flag)
      p.speaker(nil)
      if p.flag("natu") then p.say("natu_joined"); return end
      -- knocked out or left behind: it flies up and comes back after a rest (leaving the Circle and coming back)
      p.setFlag("natu_rest")
      p.say("natu_left")
    end,
    -- the END BEAT: SEFA at the Circle after the NATU chose Wes - Glow starts for every POKeMON
    talk_sefa_circle = function(p)
      p.speaker("sefa2")
      if p.flag("done") then p.say("sefa_after"); return end
      p.say("sefa_circle")
      p.lightUnlock()
      p.speaker(nil)
      p.say("unlocked")
      p.speaker("sefa2")
      if not p.flag("rewarded") then
        p.say("sefa_reward")
        p.giveItem(179, 1) -- BRIGHTPOWDER (the disc's row): a pinch of the Circle's light
        p.setFlag("rewarded")
      end
      p.setFlag("done"); p.setQuest("done")
    end,
    -- the Circle's stones (each its own "light.*" thread, started last)
    trial_stone = function(p)
      p.speaker(nil)
      if not p.lightUnlocked() then p.say("stone_sleeps"); return end
      if p.yesno("trial_stone") then p.lightStart("trial") end
    end,
    ritual_stone = function(p)
      p.speaker(nil)
      if not p.lightUnlocked() then p.say("stone_sleeps"); return end
      if p.yesno("ritual_stone") then p.lightStart("ritual") end
    end,
    prism_stone = function(p)
      p.speaker(nil)
      if not p.lightUnlocked() then p.say("stone_sleeps"); return end
      if p.yesno("prism_stone") then p.lightStart("iridescent") end
    end,
    teach_stone = function(p)
      p.speaker(nil)
      if not p.lightUnlocked() then p.say("stone_sleeps"); return end
      p.say("teach_stone")
      p.lightTeach()
    end,
    talk_lio = function(p) p.speaker("lio"); p.say("lio_hello") end,
    first_aid = function(p)
      p.speaker(nil)
      if p.yesno("first_aid") then p.heal(); p.say("first_aid_done") end
    end,
  },
}
