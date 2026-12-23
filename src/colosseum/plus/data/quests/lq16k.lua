-- COLOSSEUM+ KYOGRE round 14 (owner of the line while POSTGAME works on roads): the KEY QUEST of LQ16 "Ashes on the Summit" -
-- "The Crown Stair" -> the CROWN STAIR KEY (key item, + row 0x7E40 = 0x7E30 + 16, plus/legends/LegendKeys; COLOSSEUM_PLUS.md 8
-- keys). Opens at LQ16's own gate (the credits + the summit's rainbow: `lq16.moment`). The Collector's crew chained the
-- CROWN STAIR at the ridge's top while the rainbow burns (e12_ridge's `to_crown` wants the key while the crew holds the
-- summit; E12's own climbs are unchanged outside it). Giver: MASTER HOLLIS (new), a tournament master at the summit trail's
-- foot. The crew's sentry KELD holds the stair's key (+ Shadow TYPHLOSION, sh160); the chain's padlock is rusted solid with
-- ash - TYPE PUZZLE POISON (`rusted_lock`; the RANGERS' loan when nobody can) -> the stair opens -> HOLLIS (done).
local GATE = { all = { { credits = true }, { flag = "lq16.moment" } } }
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
local function play(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag then if p.flag(flag) then return false end; p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  return true
end
local CREW = { all = { { flag = "lq16.moment" }, { flag = "lq16.done", is = false } } }
return {
  kind = "quest",
  id = "lq16k",
  title = "The Crown Stair",
  type = "main",
  chapter = "E12",
  legendKeyOf = "lq16",
  offer = GATE,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:e12_trail", x = -36, z = 180, label = "lq16k.where" },
  giver = "hollis",
  flags = { "met", "asked", "ask_scene", "beat_keld", "key", "chain", "done_scene", "done" },
  speakers = {
    rui = { name = "rui_name" },
    hollis = { name = "hollis_name", npc = "lq16k_hollis" },
    keld = { name = "keld_name", npc = "lq16k_keld" },
  },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:e12_trail", x = -36, z = 180 } },
    { id = "keld", text = "step_keld", flag = "key", where = { room = "plus:e12_ridge", x = 20, z = -268 } },
    { id = "chain", text = "step_chain", flag = "chain", where = { room = "plus:e12_ridge", x = 0, z = -296 } },
    { id = "hollis", text = "step_hollis", flag = "done", where = { room = "plus:e12_trail", x = -36, z = 180 } },
  },
  roomAdds = {
    { room = "plus:e12_trail",
      npcs = { { id = "lq16k_hollis", char = 29, x = -36, y = 0, z = 180, f = 0, talk = "lq16k.talk_hollis", name = "lq16k.hollis_name", when = { flag = "lq16.moment" } } },
    },
    { room = "plus:e12_ridge",
      npcs = { { id = "lq16k_keld", char = 108, x = 20, y = 0, z = -268, f = 0, talk = "lq16k.talk_keld", name = "lq16k.keld_name", when = CREW } },
      obstacles = {
        -- TYPE PUZZLE POISON: the crew's chain across the crown stair, its padlock rusted solid with ash
        { id = "lq16k_chain", kind = "type", thing = "rusted_lock", x = 0, y = 0, z = -296, f = 0, w = 46, flag = "lq16k.chain", look = "lq16k.chain_look",
          when = CREW, uxHint = { icon = "hand" } },
      },
      triggers = {
        -- the chain gone but no key: the stair's gate still padlocked (A only)
        { id = "lq16k_stair_shut", x = 26, y = 0, z = -306, w = 16, d = 8, h = 30, script = "lq16k.stair_shut",
          when = { all = { CREW, { flag = "lq16k.key", is = false }, { flag = "lq16.seen", is = false } } } },
      },
    },
  },
  scripts = {
    stair_shut = function(p) p.speaker(nil); p.say("stair_line") end,
    talk_hollis = function(p)
      p.speaker("hollis")
      if p.flag("done") then p.say("hollis_after"); return end
      if not p.flag("met") then p.setFlag("met") end
      if not p.flag("asked") then
        play(p, "ask_scene", {
          { on = "lq16k_hollis", frame = "two", with = "player", from = 20, who = "hollis", say = "hollis_rainbow" },
          { on = "e12_cairn", frame = "wide", from = 15, secs = 1.8, who = "hollis", say = "hollis_crew" },
          { on = "player", frame = "two", with = "rui", secs = 1.2, who = "rui", say = "rui_ask" },
        }, { title = "lq16k.title" })
        p.setFlag("asked")
        if p.quest() ~= "active" then p.setQuest("active") end
        return
      end
      if not (p.flag("key") and p.flag("chain")) then p.say(p.flag("key") and "hollis_wait_chain" or "hollis_wait_keld"); return end
      play(p, "done_scene", {
        { on = "lq16k_hollis", frame = "two", with = "player", from = 20, who = "hollis", say = "hollis_open" },
        { on = "player", frame = "two", with = "rui", secs = 1.2, who = "rui", say = "rui_open" },
      }, { title = "lq16k.title" })
      p.setFlag("done")
      p.giveItem(2, 5)    -- ULTRA BALL x5
      p.giveItem(19, 1)   -- FULL RESTORE
      if p.quest() ~= "done" then p.setQuest("done") end
      p.speaker(nil); p.say("lq16k_done")
    end,
    -- SENTRY KELD at the crown stair: + Shadow TYPHLOSION; the CROWN STAIR KEY
    talk_keld = function(p)
      p.speaker("keld")
      if p.flag("key") then p.say("keld_after"); return end
      if not p.flag("asked") then p.say("keld_shoo"); return end
      p.say("keld_intro")
      local r = p.trainer("keld")
      if r ~= "won" then return end
      p.setFlag("beat_keld")
      p.speaker("keld")
      p.say(p.flag("shadow.snag_sh160") and "keld_beaten" or "keld_beaten_ko")
      p.speaker(nil)
      p.setFlag("key")
      sound(p, 0x3CA)
      p.say("got_key")
    end,
  },
}
