-- COLOSSEUM+ LEGENDS round 23: side quest SQ15 "Exhibition Night" (TRN, chapter I2; COLOSSEUM_PLUS.md 4 - reward "coupons,
-- TM"; 9 #4 the stadium side wing). With the Waterworks running again (I2 done) Phenac throws an EXHIBITION NIGHT in the
-- stadium's side wing. PROMOTER DESMA (the stadium's entrance hall, overlays/M1_stadium_1F_sq15.lua) needs a headliner:
--   THE EXHIBITION WING (`plus:sq15_wing`): the arrival scene -> three CHALLENGERS on the court (ALDO, PERRIN, SOLLA; any
--   order) -> the MC calls THE STAR (the scene: LIORA steps out on the stage) -> LIORA beaten -> the MC: 500 POKe COUPONS +
--   TM27 RETURN. No Shadows (an exhibition); the STADIUM MEDIC by the door rests the party between bouts.
local OFFER = { flag = "i2.done" }
local function scene(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag and p.flag(flag) then return false end
  if flag then p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  p.speaker(nil)
  return true
end
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
local function three(p) return p.flag("beat_aldo") and p.flag("beat_perrin") and p.flag("beat_solla") end
return {
  kind = "quest",
  id = "sq15",
  title = "Exhibition Night",
  type = "side",
  chapter = "I2",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "M1_stadium_1F", x = 9, z = 160, label = "sq15.where" },
  giver = "desma",
  flags = { "asked", "seen", "three", "star", "done" },
  speakers = { desma = { name = "desma_name", npc = "sq15_desma" }, mc = { name = "mc_name", npc = "sq15_mc" },
    liora = { name = "liora_name", npc = "sq15_liora" }, rui = { name = "rui_name" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "M1_stadium_1F", x = 9, z = 160 } },
    { id = "three", text = "step_three", flag = "three", where = { room = "plus:sq15_wing", x = 0, z = -30 } },
    { id = "star", text = "step_star", flag = "beat_liora", where = { room = "plus:sq15_wing", x = 0, z = -118 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:sq15_wing", x = 34, z = -94 } },
  },
  scripts = {
    talk_desma = function(p)
      p.speaker("desma")
      if p.flag("done") then p.say("desma_after"); return end
      if not p.flag("asked") then
        p.say("desma_1"); p.say("desma_2"); p.say("desma_3")
        p.setFlag("asked"); p.setQuest("active"); return
      end
      p.say("desma_wait")
    end,
    -- the wing's door before DESMA asks (A at the door's card)
    door_closed = function(p, arg)
      p.speaker(nil)
      if p.flag("asked") then return end
      p.say(p.flag("i2.done") and "door_card_open" or "door_card")
    end,
    -- THE EXHIBITION WING: in from the hall (the scene, once)
    wing_in = function(p)
      if p.flag("seen") then return end
      p.setFlag("seen")
      sound(p, 0x3C5)
      scene(p, nil, {
        { on = { "sq15_bench_w2", "sq15_bench_e2" }, frame = "wide", from = 0, elev = 40, secs = 1.8, say = "wing_1" },
        { on = { "sq15_aldo", "sq15_perrin", "sq15_solla" }, frame = "wide", from = 0, elev = 30, secs = 1.6, say = "wing_2" },
        { on = { "sq15_mc", "sq15_screen" }, frame = "medium", from = 10, elev = 18, secs = 1.4, say = "wing_3", who = "mc" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_wing", who = "rui" },
      }, { title = "sq15.scene_wing" })
    end,
    -- the MC: calls THE STAR once the three are beaten; hands out the prize once she is
    talk_mc = function(p)
      p.speaker("mc")
      if p.flag("done") then p.say("mc_after"); return end
      if p.flag("beat_liora") then
        p.say("mc_prize_1"); p.say("mc_prize_2")
        if p.giveCoupons then p.giveCoupons(500); p.speaker(nil); p.say("got_coupons") end
        p.giveItem(315, 1) -- TM27 RETURN (the disc's row: TM01 = 289)
        p.speaker("mc"); p.say("mc_prize_3")
        p.setFlag("done"); p.setQuest("done")
        return
      end
      if p.flag("star") then p.say("mc_star_wait"); return end
      if not three(p) then p.say("mc_wait"); return end
      p.setFlag("three")
      p.say("mc_three")
      sound(p, 0x3CA)
      p.setFlag("star")
      scene(p, nil, {
        { on = { "sq15_screen", "sq15_emblem" }, frame = "medium", from = 0, elev = 20, secs = 1.4, say = "star_1", shake = 0.3 },
        { on = "sq15_liora", frame = "medium", from = 0, elev = 14, secs = 1.6, say = "star_2", who = "liora" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_star", who = "rui" },
      }, { title = "sq15.scene_star" })
    end,
    talk_medic = function(p)
      p.speaker(nil)
      p.say("medic_1")
      if p.yesno("medic_ask") then p.heal(); p.say("medic_rested") end
    end,
    plaque_w = function(p, arg) p.speaker(nil); p.say("plaque_w") end,
    plaque_e = function(p, arg) p.speaker(nil); p.say("plaque_e") end,
    talk_fan_a = function(p) p.speaker(nil); p.say(p.flag("done") and "fan_a_done" or "fan_a") end,
    talk_fan_b = function(p) p.speaker(nil); p.say(p.flag("star") and "fan_b_star" or "fan_b") end,
    talk_fan_c = function(p) p.speaker(nil); p.say("fan_c") end,
    talk_fan_d = function(p) p.speaker(nil); p.say(p.flag("done") and "fan_d_done" or "fan_d") end,
  },
}
