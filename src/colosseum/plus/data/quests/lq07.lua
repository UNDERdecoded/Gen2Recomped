-- COLOSSEUM+ KYOGRE round 8: LQ07 "The Wreck Reef" (LATIOS; COLOSSEUM_PLUS.md 8 - the row and its story line; shadow/
-- legendaries LQ07, roster sh31). Gate: LATIAS snagged (LQ06). At the netting yard's north-east shore LATIAS - purified or
-- not - CALLS to its partner across the reef, and a blue streak answers from the poachers' half-sunk ship (a SceneCam
-- scene). SURF to THE WRECK REEF (plus:wreck_deck): the ship tilted on the reef, DECKHAND TACK on deck, RELL at the hatch -
-- THE CHASE: he runs below (the hatch), down through THE FLOODED HOLD (plus:wreck_hold; DECKHAND BRINE on the catwalk) to
-- his CABIN (plus:wreck_cabin), where LATIOS is held in a cage of nets. RELL: Shadow LATIOS Lv 64 + GYARADOS / OCTILLERY /
-- MIGHTYENA; snagged -> done; knocked out -> the rematch (rell2). Scenes on subjects (SceneCam).
local OFFER = { all = { { credits = true }, { flag = "shadow.snag_sh30" } } }
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
local function play(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag then if p.flag(flag) then return false end; p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  return true
end
return {
  kind = "quest",
  id = "lq07",
  title = "The Wreck Reef",
  type = "main",
  chapter = "E5",
  legend = "LQ07",
  -- kyogre12: the KEY (plus/legends/LegendKeys; COLOSSEUM_PLUS.md 8 keys): the GRAPNEL from lq07k lets Wes up the wreck's
  -- sheer side (saltwind_isles' ocean lock round `to_wreck`); a save already aboard keeps access (migration)
  legendKey = { item = "grapnel", row = 0x7E37, quest = "lq07k", keep = { "lq07.called", "lq07.rell_ran", "lq07.done" },
    locks = { { room = "plus:saltwind_isles", ocean = "lq07k_hull" } } },
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:saltwind_isles", x = 360, z = -555, label = "lq07.where" },
  flags = { "asked", "call_scene", "called", "aboard_scene", "rell_ran", "seen_hold", "hold_scene", "beat_rell", "latios_ko", "done", "cargo", "free_scene" }, -- kyogre11: cargo (the type puzzle), free_scene
  speakers = {
    rui = { name = "rui_name" },
    rell = { name = "rell_name", npc = "lq07_rell" },
  },
  steps = {
    { id = "call", text = "step_call", flag = "asked", where = { room = "plus:saltwind_isles", x = 360, z = -555 } },
    { id = "wreck", text = "step_wreck", flag = "called", where = { room = "plus:saltwind_isles", x = 636, z = -560 } },
    { id = "chase", text = "step_chase", flag = "rell_ran", where = { room = "plus:wreck_deck", x = 0, z = -150 } },
    { id = "hold", text = "step_hold", flag = "seen_hold", where = { room = "plus:wreck_hold", x = -30, z = 100 } },
    { id = "cargo", text = "step_cargo", flag = "cargo", where = { room = "plus:wreck_hold", x = -50, z = -116 } }, -- kyogre11: THE TOPPLED CARGO (FIGHTING)
    { id = "rell", text = "step_rell", flag = "done", where = { room = "plus:wreck_cabin", x = 40, z = -40 } },
  },
  scripts = {
    -- THE CALL (on the Isles, the netting yard's shore): LATIAS calls to its partner across the reef
    call = function(p)
      if p.flag("asked") then return end
      sound(p, 0x3CA)
      play(p, "call_scene", {
        { on = "player", frame = "two", with = "rui", from = 20, say = "call_stirs" },
        { on = { x = 600, y = 10, z = -640 }, frame = "wide", dist = 780, from = 262, secs = 2.0, say = "call_answer" }, -- kyogre9: wide from behind Wes, east across the open sea to the wreck (the Isles' edge is open now)
        { on = "player", frame = "two", with = "rui", secs = 1.2, who = "rui", say = "rui_call" },
      }, { title = "lq07.title" })
      p.setFlag("asked")
      if p.quest() ~= "active" then p.setQuest("active") end
    end,
    -- aboard the wreck: RELL at the hatch
    aboard = function(p)
      p.setFlag("called")
      play(p, "aboard_scene", {
        { on = { x = 0, y = 12, z = 40 }, frame = "wide", from = 0, say = "aboard" },
        { on = "lq07_rell_deck", frame = "medium", from = 20, secs = 1.4, who = "rell", say = "rell_first" },
      }, { title = "lq07.title_wreck" })
    end,
    -- THE CHASE: RELL runs below
    chase1 = function(p)
      if p.flag("rell_ran") then return end
      p.speaker("rell"); p.say("rell_runs")
      p.lock()
      if p.walk then pcall(p.walk, "lq07_rell_deck", 0, -196) end
      p.wait(0.3); sound(p, 0x47)
      p.setFlag("rell_ran")
      p.unlock()
      p.speaker(nil); p.say("rell_hatch")
    end,
    rell_deck = function(p) return nil end,
    hold = function(p)
      p.setFlag("seen_hold")
      play(p, "hold_scene", {
        { on = { x = 60, y = 4, z = 0 }, frame = "wide", from = 0, say = "hold_in" },
        { on = "lq07_cargo", frame = "medium", from = 10, secs = 1.4, say = "hold_cargo" }, -- kyogre11: the toppled cargo (the puzzle)
        { on = "to_cabin", frame = "medium", from = 340, secs = 1.4, say = "hold_door" }, -- kyogre11: on the cabin's door (a subject, not a point)
      })
    end,
    -- RELL's CABIN: Shadow LATIOS; a knocked-out LATIOS is met again
    talk_rell = function(p)
      p.speaker("rell")
      if p.flag("done") then return end
      local again = p.flag("latios_ko")
      if not again then
        play(p, "cabin_scene", { -- kyogre9: a SceneCam scene of its own (played: the cabin talk filmed nothing)
          { on = "latios", frame = "medium", dist = 200, elev = 20, from = 20, say = "cabin_latios" }, -- kyogre11: the captive itself
          { on = "lq07_rell", frame = "medium", from = 340, secs = 1.2, who = "rell", say = "rell_intro" },
        })
      else p.say("rell_again") end
      -- kyogre9 (played: the snag landed, then the battle was lost - a whiteout): a POKeMON already snagged is not fielded
      -- again; the talk goes straight to the end
      local r = p.flag("shadow.snag_sh31") and "won" or p.trainer(again and "rell2" or "rell")
      if r ~= "won" then return end
      p.setFlag("beat_rell")
      if not p.flag("shadow.snag_sh31") then p.setFlag("latios_ko"); p.speaker("rell"); p.say("rell_ko"); return end
      play(p, "end_scene", {
        { on = "lq07_rell", frame = "medium", from = 10, who = "rell", say = "rell_beaten" },
        { on = "c_net", frame = "medium", from = 0, elev = 24, secs = 1.6, say = "latios_free" }, -- kyogre11: THE FREEING - the nets hang empty
        { on = "player", frame = "two", with = "rui", secs = 1.2, who = "rui", say = "rui_latios" },
      })
      p.setFlag("free_scene")
      p.setFlag("done")
      p.giveItem(19, 2)   -- FULL RESTORE x2
      p.giveItem(110, 2)  -- NUGGET x2
      if p.quest() ~= "done" then p.setQuest("done") end
      p.speaker(nil); p.say("lq07_done")
    end,
  },
}
