-- COLOSSEUM+ KYOGRE round 7: LQ06 "Nets over the Isles" (LATIAS; COLOSSEUM_PLUS.md 8, the legendaries table's row and
-- story line; shadow/legendaries LQ06, roster sh30). Gate: E5 done (and SURF: the isles lie across open water). Giver: KEEPER
-- BRAM (SQ53): his relit lamp swept the outer isles last night and showed a RED SHAPE caught in the poachers' nets. Island
-- hopping by SURF across the Saltwind Isles' outer isles (plus:saltwind_isles, extended): GANNET ISLE, THE SKERRY, THE
-- NETTING YARD - HASK's crew on each. The yard's net hangs over LATIAS from three pulley posts - PUZZLE: THE NET PULLEYS
-- (each lever heaves its own corner and slackens the next one round; all three corners up and the net drops slack - a ring
-- of toggles, never a lock). The net drops, HASK turns on Wes with the LATIAS he has already turned (Shadow LATIAS Lv 64).
-- Snagged -> done; knocked out -> HASK's rematch at the yard (hask2), as ONDRA's KYOGRE. Scenes on subjects (SceneCam).
local OFFER = { all = { { credits = true }, { flag = "e5.done" } } }
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
local function play(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag then if p.flag(flag) then return false end; p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  return true
end
-- the pulleys: lever k toggles corner k and corner k+1 (mod 3); the net is slack when all three corners are up
local START = { 0, 1, 0 }
local NAMES = { "north", "east", "south" }
local function corner(p, k) local v = p.var("c" .. k); if v == nil then return START[k] end return v end
local function lever(p, k)
  p.speaker(nil)
  if p.flag("net_down") then p.say("lever_done"); return end
  if not p.flag("seen_net") then p.say("lever_early"); return end
  p.say("lever_" .. k .. "_look")
  if not p.yesno("lever_pull") then return end
  local a, b = k, (k % 3) + 1
  p.setVar("c" .. a, 1 - corner(p, a)); p.setVar("c" .. b, 1 - corner(p, b))
  sound(p, 0x47)
  local up = {}
  for i = 1, 3 do up[i] = corner(p, i) == 1 end
  p.say("net_state", { a = up[1] and "up" or "low", b = up[2] and "up" or "low", c = up[3] and "up" or "low" })
  if up[1] and up[2] and up[3] then
    p.setFlag("net_down")
    sound(p, 0x3CA)
    play(p, "net_scene", {
      { on = "y_post2", frame = "medium", from = 20, shake = 0.5, say = "net_drops" },
      { on = "lq06_hask", frame = "close", from = 340, secs = 1.2, who = "hask", say = "hask_turns" },
    })
  end
end
return {
  kind = "quest",
  id = "lq06",
  title = "Nets over the Isles",
  type = "main",
  chapter = "E5",
  legend = "LQ06",
  -- kyogre12: the KEY (plus/legends/LegendKeys; COLOSSEUM_PLUS.md 8 keys): the BOOM KEY from lq06k opens the raiders' booms
  -- round the three outer isles (saltwind_isles' ocean locks); a save already out on the isles keeps access (migration)
  legendKey = { item = "boom_key", row = 0x7E36, quest = "lq06k", keep = { "lq06.gannet", "lq06.skerry", "lq06.seen_net", "lq06.done" },
    locks = { { room = "plus:saltwind_isles", ocean = "lq06k_boom_g" }, { room = "plus:saltwind_isles", ocean = "lq06k_boom_s" },
      { room = "plus:saltwind_isles", ocean = "lq06k_boom_y" } } },
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:saltwind_light", x = -36, z = 30, label = "lq06.where" },
  giver = "bram",
  flags = { "asked", "ask_scene", "gannet", "skerry", "seen_net", "net_scene", "net_down", "beat_hask", "latias_ko", "hask_gone", "done" },
  speakers = {
    rui = { name = "rui_name" },
    bram = { name = "bram_name", npc = "lq06_bram" },
    hask = { name = "hask_name", npc = "lq06_hask" },
  },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:saltwind_light", x = -36, z = 30 } },
    { id = "gannet", text = "step_gannet", flag = "gannet", where = { room = "plus:saltwind_isles", x = -210, z = -400 } },
    { id = "skerry", text = "step_skerry", flag = "skerry", where = { room = "plus:saltwind_isles", x = 60, z = -400 } },
    { id = "yard", text = "step_yard", flag = "seen_net", where = { room = "plus:saltwind_isles", x = 230, z = -440 } },
    { id = "net", text = "step_net", flag = "net_down", where = { room = "plus:saltwind_isles", x = 318, z = -512 } },
    { id = "hask", text = "step_hask", flag = "done", where = { room = "plus:saltwind_isles", x = 380, z = -470 } },
  },
  scripts = {
    -- KEEPER BRAM (in the lighthouse): the red shape in the nets
    talk_bram = function(p)
      p.speaker("bram")
      if p.flag("done") then p.say("bram_after"); return end
      if not p.flag("e5.done") then p.say("bram_lamp"); return end
      if p.flag("asked") then p.say("bram_wait"); return end
      play(p, "ask_scene", {
        { on = "lq06_bram", frame = "two", with = "player", from = 20, who = "bram", say = "bram_red" },
        { on = "light_window", frame = "medium", from = 300, secs = 1.4, who = "bram", say = "bram_isles" },
        { on = "player", frame = "two", with = "rui", secs = 1.2, who = "rui", say = "rui_ask" },
      }, { title = "lq06.title" })
      p.setFlag("asked")
      if p.quest() ~= "active" then p.setQuest("active") end
    end,
    gannet = function(p) p.setFlag("gannet"); p.speaker(nil); p.say("gannet_arrive") end,
    skerry = function(p) p.setFlag("skerry"); p.speaker(nil); p.say("skerry_arrive") end,
    -- the netting yard: THE NET REVEAL
    yard = function(p)
      if p.flag("seen_net") then return end -- kyogre9: a spent reveal never runs again (an A-press re-run, a re-entry)
      p.setFlag("seen_net")
      play(p, "net_reveal", {
        { on = "y_racks", frame = "wide", from = 0, say = "yard_arrive" },
        { on = { x = 318, y = 20, z = -512 }, frame = "medium", dist = 210, elev = 20, from = 15, secs = 1.6, say = "net_reveal" },
        { on = { x = 318, y = 20, z = -512 }, frame = "medium", dist = 210, elev = 20, from = 340, secs = 1.4, say = "net_latias" },
        -- kyogre8: the net shots pulled back to LATIAS's size (a point subject took the 95 u floor: the wing filled the frame)
        { on = "lq06_hask", frame = "medium", from = 20, secs = 1.2, who = "hask", say = "hask_first" },
        { on = "player", frame = "two", with = "rui", secs = 1.2, who = "rui", say = "rui_net" },
      }, { title = "lq06.title_yard" })
    end,
    lever1 = function(p) return lever(p, 1) end,
    lever2 = function(p) return lever(p, 2) end,
    lever3 = function(p) return lever(p, 3) end,
    -- HASK (after the net drops): Shadow LATIAS; a knocked-out LATIAS is met again
    talk_hask = function(p)
      p.speaker("hask")
      if p.flag("done") then p.say("hask_after"); return end
      if not p.flag("net_down") then p.say("hask_guard"); return end
      local again = p.flag("latias_ko")
      p.say(again and "hask_again" or "hask_intro")
      local r = p.trainer(again and "hask2" or "hask")
      if r ~= "won" then return end
      p.setFlag("beat_hask")
      if not p.flag("shadow.snag_sh30") then
        p.setFlag("latias_ko")
        p.say("hask_ko")
        return
      end
      play(p, nil, {
        { on = "lq06_hask", frame = "medium", from = 10, who = "hask", say = "hask_beaten" },
        { on = "player", frame = "two", with = "rui", secs = 1.2, who = "rui", say = "rui_latias" },
      })
      p.lock()
      if p.walk then pcall(p.walk, "lq06_hask", 440, -600) end
      p.wait(0.6); sound(p, 0x47)
      p.setFlag("hask_gone")
      p.unlock()
      p.speaker(nil); p.say("hask_gone_line")
      p.setFlag("done")
      p.giveItem(19, 2)   -- FULL RESTORE x2
      p.giveItem(68, 1)   -- RARE CANDY
      if p.quest() ~= "done" then p.setQuest("done") end
      p.say("lq06_done")
    end,
  },
}
