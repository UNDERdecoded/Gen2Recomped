-- COLOSSEUM+ KYOGRE round 12: the KEY QUEST of LQ08 "Silver in the Storm" - "The Storm Glass" -> the STORM GLASS (key item,
-- + row 0x7E38 = 0x7E30 + 8, plus/legends/LegendKeys; COLOSSEUM_PLUS.md 8 keys). Opens at LQ08's own gate (the credits, E5
-- done, the DIVE badge 7). The storm's wall throws back any swimmer (saltwind_isles' ocean lock `lq08k_wall` round the
-- `to_shoals` door) - only one who knows its lulls gets in. Giver: STORMWATCHER OSSIE (new) on the Isles' HEADLAND, who reads
-- the storm with her STORM GLASS - stolen by CAPTAIN MORROW's lookout CRADDOCK. He signals the ship from the LIGHTHOUSE
-- KNOLL with an old FOG LAMP when the storm lulls - TYPE PUZZLE ELECTRIC (`generator`: power the dead lamp; the RANGERS'
-- loan when nobody can) and he comes running (scene) -> + Shadow GYARADOS (sh158) -> the STORM GLASS -> OSSIE reads the
-- first lull (scene; done). Scenes on subjects (SceneCam).
local GATE = { all = { { credits = true }, { flag = "e5.done" }, { flag = "hm.badge_7" } } }
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
local function play(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag then if p.flag(flag) then return false end; p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  return true
end
return {
  kind = "quest",
  id = "lq08k",
  title = "The Storm Glass",
  type = "main",
  chapter = "E5",
  legendKeyOf = "lq08",
  offer = GATE,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:saltwind_isles", x = -226, z = -20, label = "lq08k.where" },
  giver = "ossie",
  flags = { "met", "asked", "ask_scene", "lamp", "lamp_scene", "beat_craddock", "key", "lull_scene", "done" },
  speakers = {
    rui = { name = "rui_name" },
    ossie = { name = "ossie_name", npc = "lq08k_ossie" },
    craddock = { name = "craddock_name", npc = "lq08k_craddock" },
  },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:saltwind_isles", x = -226, z = -20 } },
    { id = "lamp", text = "step_lamp", flag = "lamp", where = { room = "plus:saltwind_isles", x = -236, z = -118 } },
    { id = "craddock", text = "step_craddock", flag = "key", where = { room = "plus:saltwind_isles", x = -244, z = -160 } },
    { id = "ossie", text = "step_ossie", flag = "done", where = { room = "plus:saltwind_isles", x = -226, z = -20 } },
  },
  roomAdds = {
    { room = "plus:saltwind_isles",
      npcs = {
        { id = "lq08k_ossie", char = 43, x = -226, y = 24, z = -20, f = 300, talk = "lq08k.talk_ossie", name = "lq08k.ossie_name", when = { flag = "e5.done" } },
        { id = "lq08k_craddock", char = 30, x = -244, y = 48, z = -160, f = 60, talk = "lq08k.talk_craddock", name = "lq08k.craddock_name",
          when = { all = { { flag = "lq08k.asked" }, { flag = "lq08k.lamp" }, { flag = "lq08k.done", is = false } } } },
      },
      obstacles = {
        -- TYPE PUZZLE ELECTRIC: the lookout's dead FOG LAMP on the knoll (TypePuzzle generator: power, nothing blocks)
        { id = "lq08k_lamp", kind = "type", thing = "generator", x = -236, y = 48, z = -118, flag = "lq08k.lamp", look = "lq08k.lamp_look",
          when = { all = { { flag = "e5.done" }, { flag = "hm.badge_7" } } }, --[[ (obstacles are built on entry: the dead lamp stands from LQ08's gate) ]] uxHint = { icon = "hand" } },
      },
      props = {
        { id = "k12_ossie_scope", piece = "original3.lantern_post", x = -250, y = 24, z = -40, f = 0, when = { flag = "e5.done" } },
        { id = "k12_fog_lamp", piece = "lights.barrel_lantern", x = -244, y = 48, z = -108, f = 0, solid = false, when = { flag = "e5.done" } },
      },
    },
  },
  scripts = {
    -- STORMWATCHER OSSIE (the headland): the storm glass; then THE FIRST LULL
    talk_ossie = function(p)
      p.speaker("ossie")
      if p.flag("done") then p.say("ossie_after"); return end
      if not (p.flag("e5.done") and p.flag("hm.badge_7")) then p.say("ossie_watch"); return end
      if not p.flag("met") then p.setFlag("met") end
      if not p.flag("asked") then
        p.setFlag("asked") -- kyogre13: first, so the far storm (saltwind_isles farStorm `when`) stands on the horizon in her scene
        play(p, "ask_scene", {
          { on = "lq08k_ossie", frame = "two", with = "player", from = 30, who = "ossie", say = "ossie_storm" },
          { on = { x = -600, y = 120, z = -940 }, frame = "ots", secs = 2.2, who = "ossie", say = "ossie_wall" }, -- kyogre13: over Wes's shoulder at the storm wall (SceneCam lifts every other frame to 45 deg in an ocean room: it looked down at the water)
          { on = { x = -200, y = 60, z = -140 }, frame = "medium", dist = 260, elev = 20, from = 120, secs = 1.6, who = "ossie", say = "ossie_craddock" },
          { on = "player", frame = "two", with = "rui", secs = 1.2, who = "rui", say = "rui_ask" },
        }, { title = "lq08k.title" })
        p.setFlag("asked")
        if p.quest() ~= "active" then p.setQuest("active") end
        return
      end
      if not p.flag("key") then p.say(p.flag("lamp") and "ossie_wait_craddock" or "ossie_wait_lamp"); return end
      sound(p, 0x3CA)
      play(p, "lull_scene", {
        { on = "lq08k_ossie", frame = "two", with = "player", from = 30, who = "ossie", say = "ossie_glass" },
        { on = { x = -600, y = 120, z = -940 }, frame = "ots", secs = 2.2, shake = 0.2, say = "lull_opens" },
        { on = "player", frame = "two", with = "rui", secs = 1.2, who = "rui", say = "rui_lull" },
      }, { title = "lq08k.title_lull" })
      p.setFlag("done")
      p.giveItem(2, 5)    -- ULTRA BALL x5
      p.giveItem(19, 1)   -- FULL RESTORE
      if p.quest() ~= "done" then p.setQuest("done") end
      p.speaker(nil); p.say("lq08k_done")
    end,
    -- LOOKOUT CRADDOCK (come running to the lit lamp): + Shadow GYARADOS; the STORM GLASS
    talk_craddock = function(p)
      p.speaker("craddock")
      if p.flag("key") then p.say("craddock_after"); return end
      if not (p.flag("lamp") and p.flag("asked")) then return end -- (he is only here once the lamp is lit)
      play(p, "lamp_scene", {
        { on = "lq08k_craddock", frame = "medium", from = 240, elev = 20, who = "craddock", say = "craddock_lamp" }, -- (from the knoll's open west side: the lamp's generator stands north, the lighthouse east)
        { on = "lq08k_craddock", frame = "close", from = 210, elev = 14, secs = 1.2, who = "craddock", say = "craddock_intro" },
      })
      p.speaker("craddock")
      local r = p.trainer("craddock")
      if r ~= "won" then return end
      p.setFlag("beat_craddock")
      p.speaker("craddock")
      p.say(p.flag("shadow.snag_sh158") and "craddock_beaten" or "craddock_beaten_ko")
      p.speaker(nil)
      p.setFlag("key")
      sound(p, 0x3CA)
      p.say("got_key")
    end,
  },
}
