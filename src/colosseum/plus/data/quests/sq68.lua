-- COLOSSEUM+ LEGENDS round 19: side quest SQ68 "The Steppe Fires" (TRN, chapter E4; COLOSSEUM_PLUS.md 9 #30 EMBER STEPPE,
-- 10.5 `embersteppe`). Offered once Wes has climbed onto the SUNSCAR CALDERA's rim trail (e4.seen_rim): the trailhead camp's
-- east side opens onto the steppe (legends/LegendKeys roomAdds on plus:e4_rim: the turn-off, its sign and the way back).
-- DROVER MAREN's hot springs went dry the day the caldera woke; the grass browned and fires keep starting on the steppe.
--   the THORN GULLY (FIRE: brambles) -> the HOT CHANNEL (SURF) -> the SPRING SHELF: COLE, a drover who has been setting the
--   fires to clear grazing for himself (+ Shadow FLAREON sh149) -> the OLD VENT's valve, choked with ash: open it (the scene:
--   steam roars up, the springs fill) -> back to MAREN: a CHARCOAL and her thanks. The EMBER STONE on its rise: lore.
-- Era battles on the plain: drovers HOLLIS and TAM.
local OFFER = { flag = "e4.seen_rim" }
local function scene(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag and p.flag(flag) then return false end
  if flag then p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  p.speaker(nil)
  return true
end
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
return {
  kind = "quest",
  id = "sq68",
  title = "The Steppe Fires",
  type = "side",
  chapter = "E4",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:es_steppe", x = 150, z = 90, label = "sq68.where" },
  giver = "maren",
  flags = { "seen", "asked", "thorns", "beat_cole", "snagged", "vent", "done", "stone" },
  speakers = {
    rui = { name = "rui_name" },
    maren = { name = "maren_name", npc = "sq68_maren" },
    cole = { name = "cole_name", npc = "sq68_cole" },
  },
  steps = {
    { id = "go", text = "step_go", flag = "seen", where = { room = "plus:e4_rim", x = 128, z = 194 } },
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:es_steppe", x = 150, z = 90 }, npc = "sq68_maren" },
    { id = "gully", text = "step_gully", flag = "thorns", where = { room = "plus:es_steppe", x = -212, z = -112 } },
    { id = "vent", text = "step_vent", flag = "vent", where = { room = "plus:es_steppe", x = -252, z = -238 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:es_steppe", x = 150, z = 90 }, npc = "sq68_maren" },
  },
  -- the turn-off on the rim trail's trailhead (POSTGAME's room: nothing in its file changes)
  roomAdds = {
    { room = "plus:e4_rim",
      doors = { { id = "to_steppe", x = 138, y = 0, z = 186, r = 14, to = { room = "plus:es_steppe", entry = 1 }, when = OFFER } },
      entries = { { key = "sq68_back", at = { 116, 0, 180, 270 }, backDoor = { room = "plus:es_steppe", door = "to_rim" } } },
      obstacles = { { id = "sq68_rim_sign", kind = "sign", x = 86, y = 0, z = 150, --[[ cpmap6: was 108,172, right in front of ODELL ]] f = 270, look = "sq68.rim_sign", piece = "original3.signpost_old" } },
      props = { { id = "sq68_rim_post", piece = "original3.lantern_post", x = 122, y = 0, z = 214, f = 0, scale = 0.8 } },
    },
  },
  scripts = {
    arrive = function(p)
      if p.flag("seen") then return end
      p.setFlag("seen")
      scene(p, nil, {
        { on = "player", frame = "high", from = 0, elev = 36, dist = 260, say = "arrive_first" },
        { on = { "es_tent1", "es_wagon" }, frame = "wide", from = 20, elev = 24, secs = 1.8, say = "arrive_camp" },
        { on = { "es_stone", "es_spire1" }, frame = "wide", from = -20, elev = 26, secs = 2.0, say = "arrive_stone" },
        { on = { "es_channel1", "es_channel2" }, frame = "wide", from = 0, elev = 30, secs = 2.0, say = "arrive_springs" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_arrive", who = "rui" },
      }, { title = "sq68.scene_title" })
    end,
    talk_maren = function(p)
      p.speaker("maren")
      if p.flag("done") then p.say("maren_after"); return end
      if p.flag("vent") then
        p.say("maren_thanks")
        p.giveItem(215, 1) -- CHARCOAL
        p.setFlag("done"); p.setQuest("done")
        p.say("maren_keep")
        return
      end
      if not p.flag("asked") then
        p.say("maren_ask")
        p.setFlag("asked"); p.setQuest("active")
        return
      end
      p.say("maren_wait")
    end,
    cole = function(p)
      p.speaker("cole")
      if p.flag("beat_cole") then return end
      scene(p, nil, {
        { on = "sq68_cole", frame = "medium", from = 0, elev = 12, say = "cole_first", who = "cole" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_cole", who = "rui" },
      })
      p.speaker("cole")
      local r = p.trainer("cole")
      if p.flag("shadow.snag_sh149") then p.setFlag("snagged") end
      if r ~= "won" then return end
      p.setFlag("beat_cole")
      p.speaker("cole")
      p.say(p.flag("snagged") and "cole_snagged" or "cole_lost")
    end,
    vent = function(p)
      p.speaker(nil)
      if p.flag("vent") then p.say("vent_open"); return end
      p.say("vent_look")
      if not p.flag("beat_cole") then p.say("vent_cole"); return end
      if not p.yesno("vent_ask") then return end
      p.setFlag("vent")
      sound(p, 0x3CA)
      scene(p, nil, {
        { on = "es_oldvent", frame = "medium", from = 10, elev = 14, secs = 1.4, say = "vent_turn", shake = 0.6 },
        { on = { "es_channel1", "es_pool1" }, frame = "wide", from = 20, elev = 30, secs = 2.2, say = "vent_roar", shake = 1.0 },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_vent", who = "rui" },
      }, { title = "sq68.scene_vent" })
    end,
    stone = function(p)
      p.speaker(nil)
      p.say("stone_look")
      if not p.flag("stone") then p.setFlag("stone"); p.speaker("rui"); p.say("rui_stone") end
    end,
    aid = function(p)
      p.speaker(nil)
      p.say("aid_look")
      if p.yesno("aid_ask") then p.heal(); p.say("aid_rested") end
    end,
  },
}
