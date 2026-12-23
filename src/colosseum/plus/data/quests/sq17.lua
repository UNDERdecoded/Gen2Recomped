-- COLOSSEUM+ LEGENDS round 22: side quest SQ17 "Miner's Lament" (NPC, chapter I3; COLOSSEUM_PLUS.md 4 - reward "trade: Onix";
-- 9 #5 THE RUSTGATE MINE, rooms 6-7). OLD JEB worked the mine's No. 1 shaft with his partner AMOS. The day the sump flooded
-- AMOS's ONIX would not leave the shaft bottom - it is still down there, beside the old cage, guarding his tally tag on the
-- miners' board. Once the mine is clear (I3 done) JEB asks Wes down the old No. 1 drift off the No. 3 ORE GALLERY's head:
--   THE FLOODED SUMP (`plus:i3_sump`): the old steam pump's dynamo (TYPE PUZZLE: ELECTRIC - the RANGERS' loan otherwise) ->
--   the pump lever drains the drift's black water (the scene) -> THE OLD SHAFT BOTTOM (`plus:i3_shaft`): the cage wreck, the
--   ONIX (the scene), AMOS's tally tag on the miners' board -> back to JEB: AMOS's tag stays with him, the ONIX goes with Wes
--   (section 4's "trade"; the in-field trade system is not built, so it is JEB's side of the bargain only).
local OFFER = { flag = "i3.done" }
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
  id = "sq17",
  title = "Miner's Lament",
  type = "side",
  chapter = "I3",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "M2_out", x = 40, z = 200, label = "sq17.where" },
  giver = "jeb",
  flags = { "asked", "seen_sump", "power", "drained", "seen_shaft", "tag", "done" },
  speakers = { jeb = { name = "jeb_name", npc = "sq17_jeb" }, rui = { name = "rui_name" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "M2_out", x = 40, z = 200 } },
    { id = "sump", text = "step_sump", flag = "drained", where = { room = "plus:i3_sump", x = -84, z = 10 } },
    { id = "shaft", text = "step_shaft", flag = "tag", where = { room = "plus:i3_shaft", x = 70, z = -120 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "M2_out", x = 40, z = 200 } },
  },
  scripts = {
    talk_jeb = function(p)
      p.speaker("jeb")
      if p.flag("done") then p.say("jeb_after"); return end
      if not p.flag("asked") then
        p.say("jeb_1"); p.say("jeb_2"); p.say("jeb_3")
        p.setFlag("asked"); p.setQuest("active"); return
      end
      if not p.flag("tag") then p.say("jeb_wait"); return end
      p.say("jeb_thanks_1"); p.say("jeb_thanks_2")
      -- legends28: section 4's "trade: Onix" is a real trade now (plus/trade/FieldTrade): JEB keeps one of Wes's POKeMON for
      -- the old shed and AMOS's ONIX goes with Wes; a host without p.trade (or Wes saying no to every pick) falls back to the gift
      if p.trade then
        p.say("jeb_trade")
        local r = p.trade({ id = "sq17_onix", species = 95, level = 30, nickname = "AMOS", ot = "JEB", otId = 0x7E17, pick = "jeb_pick", ask = "jeb_ask",
          lines = { last = "jeb_no_last", shadow = "jeb_no_shadow", egg = "jeb_no_egg" } })
        if r == "traded" then p.speaker(nil); p.say("onix_traded"); p.setFlag("done"); p.setQuest("done"); return end
        p.say("jeb_trade_later"); return
      end
      local got = p.givePokemon(95, 30) -- ONIX (the disc's species row); six along: the PC
      if got then
        p.say(got == "pc" and "onix_pc" or "onix_joined")
        p.setFlag("done"); p.setQuest("done")
      else
        p.say("onix_full")
      end
    end,
    -- THE FLOODED SUMP: in from the gallery (the scene, once)
    sump_in = function(p)
      if p.flag("seen_sump") then return end
      p.setFlag("seen_sump")
      scene(p, nil, {
        { on = "player", frame = "high", from = 0, elev = 34, dist = 220, say = "sump_1" },
        { on = { "sq17_pump_engine", "sq17_pump_beam" }, frame = "wide", from = 20, elev = 24, secs = 1.8, say = "sump_2" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_sump", who = "rui" },
      }, { title = "sq17.scene_sump" })
    end,
    -- the pump lever: runs only with the dynamo powered (the ELECTRIC type puzzle's flag)
    pump = function(p, arg)
      if not (arg and arg.byA) then return end
      p.speaker(nil)
      if p.flag("drained") then p.say("pump_done"); return end
      p.say("pump_look")
      if not p.flag("power") then p.say("pump_dead"); return end
      if not p.yesno("pump_ask") then return end
      sound(p, 0x3CA)
      p.setFlag("drained")
      scene(p, nil, {
        { on = { "sq17_pump_engine", "sq17_pump_beam" }, frame = "medium", from = 10, elev = 18, secs = 1.6, say = "pump_run", shake = 0.6 },
        { on = "sq17_sump_grate", frame = "wide", from = 0, elev = 40, secs = 2.2, say = "pump_drains" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_drained", who = "rui" },
      }, { title = "sq17.scene_drain" })
    end,
    -- THE OLD SHAFT BOTTOM: in from the drift (the scene, once)
    shaft_in = function(p)
      if p.flag("seen_shaft") then return end
      p.setFlag("seen_shaft")
      sound(p, 0x3C5)
      scene(p, nil, {
        { on = { "sq17_cage", "sq17_headgear" }, frame = "wide", from = 0, elev = 40, secs = 1.8, say = "shaft_1" },
        { on = { x = -60, y = 20, z = -104 }, frame = "medium", from = -20, elev = 16, secs = 1.6, say = "shaft_onix", shake = 0.4 },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_shaft", who = "rui" },
      }, { title = "sq17.scene_shaft" })
    end,
    -- the miners' board: AMOS's tally tag (A)
    board = function(p, arg)
      if not (arg and arg.byA) then return end
      p.speaker(nil)
      if p.flag("tag") then p.say("board_after"); return end
      p.say("board_look")
      if not p.flag("asked") then return end
      p.say("board_take")
      p.setFlag("tag")
      p.say("onix_follows")
      p.speaker("rui"); p.say("rui_tag")
    end,
    first_aid = function(p)
      p.speaker(nil)
      p.say("aid_look")
      if p.yesno("aid_ask") then p.heal(); p.say("aid_rested") end
    end,
  },
}
