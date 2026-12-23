-- COLOSSEUM+ LEGENDS round 19: side quest SQ69 "The Old Bloom" (TRN, chapter E6; COLOSSEUM_PLUS.md 9 #29 BLOOMVALE BASIN, 10.5
-- `bloomvale`). Offered once the HIGHMESA plateau is reached (lq09.scene_mesa): the plateau's west rim gets a climbers' notch
-- down into the basin (legends/LegendKeys roomAdds on plus:lq09_mesa: the door, a sign, the way back).
-- BOTANIST WILLA has watched the OLD BLOOM for years - a tree that flowers once a decade; this is its year, and the
-- Collector's crew has rowed onto its island to strip the buds for their master's garden.
--   the climbers' ledge (ROCK CLIMB, HM05) -> the moat (GRASS: the vine bridge) -> COLLECTOR VESNA (+ Shadow BELLOSSOM
--   sh150) -> the OLD BLOOM: Wes lays a hand on the trunk and it opens (the scene) -> WILLA: a SOOTHE BELL.
-- Era battles in the basin: hikers BRIN and ORA.
local OFFER = { flag = "lq09.scene_mesa" }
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
  id = "sq69",
  title = "The Old Bloom",
  type = "side",
  chapter = "E6",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:bv_basin", x = -190, z = -10, label = "sq69.where" },
  giver = "willa",
  flags = { "seen", "asked", "vines", "beat_thessaly", "snagged", "bloom", "done" },
  speakers = {
    rui = { name = "rui_name" },
    willa = { name = "willa_name", npc = "sq69_willa" },
    thessaly = { name = "thessaly_name", npc = "sq69_thessaly" },
  },
  steps = {
    { id = "go", text = "step_go", flag = "seen", where = { room = "plus:lq09_mesa", x = -200, z = -104 } },
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:bv_basin", x = -190, z = -10 }, npc = "sq69_willa" },
    { id = "isle", text = "step_isle", flag = "vines", where = { room = "plus:bv_basin", x = 0, z = 12 } },
    { id = "bloom", text = "step_bloom", flag = "bloom", where = { room = "plus:bv_basin", x = -26, z = -26 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:bv_basin", x = -190, z = -10 }, npc = "sq69_willa" },
  },
  -- the climbers' notch on the HIGHMESA's west rim (RAYQUAZA's room: nothing in its file changes)
  roomAdds = {
    { room = "plus:lq09_mesa",
      doors = { { id = "to_bloomvale", x = -204, y = 0, z = -106, r = 14, to = { room = "plus:bv_basin", entry = 1 }, when = OFFER } },
      entries = { { key = "sq69_back", at = { -190, 0, -84, 0 }, backDoor = { room = "plus:bv_basin", door = "to_mesa" } } },
      obstacles = { { id = "sq69_mesa_sign", kind = "sign", x = -176, y = 0, z = -100, f = 0, look = "sq69.mesa_sign", piece = "original3.signpost_old" } },
      props = { { id = "sq69_mesa_rope", piece = "original2.rope_coil", x = -220, y = 0, z = -90, f = 0, scale = 0.7, solid = false } },
    },
  },
  scripts = {
    arrive = function(p)
      if p.flag("seen") then return end
      p.setFlag("seen")
      scene(p, nil, {
        { on = "player", frame = "high", from = 0, elev = 40, dist = 280, say = "arrive_first" },
        { on = { "bv_bloom", "bv_moat3" }, frame = "wide", from = 0, elev = 30, secs = 2.2, say = "arrive_bloom" },
        { on = { "bv_tent", "bv_bench" }, frame = "wide", from = -20, elev = 24, secs = 1.6, say = "arrive_camp" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_arrive", who = "rui" },
      }, { title = "sq69.scene_title" })
    end,
    talk_willa = function(p)
      p.speaker("willa")
      if p.flag("done") then p.say("willa_after"); return end
      if p.flag("bloom") then
        p.say("willa_thanks")
        p.giveItem(184, 1) -- SOOTHE BELL
        p.setFlag("done"); p.setQuest("done")
        p.say("willa_keep")
        return
      end
      if not p.flag("asked") then
        p.say("willa_ask")
        p.setFlag("asked"); p.setQuest("active")
        return
      end
      p.say("willa_wait")
    end,
    thessaly = function(p)
      p.speaker("thessaly")
      if p.flag("beat_thessaly") then return end
      scene(p, nil, {
        { on = "sq69_thessaly", frame = "medium", from = 0, elev = 12, say = "thessaly_first", who = "thessaly" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_thessaly", who = "rui" },
      })
      p.speaker("thessaly")
      local r = p.trainer("thessaly")
      if p.flag("shadow.snag_sh150") then p.setFlag("snagged") end
      if r ~= "won" then return end
      p.setFlag("beat_thessaly")
      p.speaker("thessaly")
      p.say(p.flag("snagged") and "thessaly_snagged" or "thessaly_lost")
    end,
    bloom = function(p)
      p.speaker(nil)
      if p.flag("bloom") then p.say("bloom_open"); return end
      p.say("bloom_look")
      if not p.flag("beat_thessaly") then p.say("bloom_wait"); return end
      if not p.yesno("bloom_ask") then return end
      p.setFlag("bloom")
      sound(p, 0x3CA)
      scene(p, nil, {
        { on = "bv_bloom", frame = "medium", from = 0, elev = 30, secs = 1.6, say = "bloom_wake", shake = 0.3 },
        { on = { "bv_bloom", "bv_moat2", "bv_moat5" }, frame = "wide", from = 20, elev = 40, secs = 2.4, say = "bloom_flowers" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_bloom", who = "rui" },
      }, { title = "sq69.scene_bloom" })
    end,
    aid = function(p)
      p.speaker(nil)
      p.say("aid_look")
      if p.yesno("aid_ask") then p.heal(); p.say("aid_rested") end
    end,
  },
}
