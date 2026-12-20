-- COLOSSEUM+ KYOGRE round 10: TIDEWRACK ATOLL - "The Tidewrack Hoard" (ns "tw"; COLOSSEUM_PLUS.md 9 #31, the dex plan's
-- `tidewrack`: E5 (after), Lv 60-66). Beyond the Whirl Shoals, a ring of reef and wreckage round a lagoon. NELL the
-- beachcomber's grandfather, the old light's keeper, left a sea chest in the DROWNED CAVE, whose mouth is under water but at
-- the lowest tide. PUZZLE - THE SLUICES (the tide worked by hand, ocean/OceanField tide.low): shut the REEF GATE on the west
-- channel (the sea kept out) and open the OUTLET on the south-east reef: the lagoon drains, the causeway north rises, the
-- cave opens (and the tide pools dry - "Tide Pool Treasures", quests/tw_shells). In the cave SALVAGER DREDGE with Shadow
-- KINGDRA (roster sh145). Scenes on subjects (SceneCam).
local OFFER = { all = { { credits = true }, { flag = "e5.done" } } }
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
local function play(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag then if p.flag(flag) then return false end; p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  return true
end
-- the sluices' state -> the tide (var tw.low: 1 = drained) and the drain / flood scenes
local function settle(p)
  local a = p.var("gate_a"); if a == nil then a = 1 end
  local b = p.var("gate_b"); if b == nil then b = 0 end
  local low = (a == 0 and b == 1) and 1 or 0
  local was = p.var("low") or 0
  p.setVar("low", low)
  p.setFlag("low", low == 1)          -- (rooms read flags: the door, the locks, the tide)
  p.setFlag("gate_a_shut", a == 0)
  if low == 1 and was ~= 1 then
    sound(p, 0x47)
    p.wait(1.5)
    if not p.flag("drained") then
      p.setFlag("drained")
      play(p, "drain_scene", {
        { on = { x = 0, y = 4, z = -40 }, frame = "wide", dist = 620, elev = 30, from = 170, say = "drain" },
        { on = { x = 200, y = 4, z = -270 }, frame = "medium", dist = 260, elev = 22, from = 150, secs = 1.6, say = "drain" , hold = 0.3 },
        { on = "player", frame = "two", with = "rui", secs = 1.2, who = "rui", say = "rui_drain" },
      }, { title = "tw.title_atoll" })
      if p.quest() ~= "done" then p.setQuest("active") end
    end
  elseif low == 0 and was == 1 then
    p.speaker(nil); p.say("flood")
  elseif low == 0 and b == 1 and a == 1 then
    p.speaker(nil); p.say("gate_wrong")
  end
end
return {
  kind = "quest",
  id = "tw",
  title = "The Tidewrack Hoard",
  type = "main",
  chapter = "E5",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  giver = "nell",
  where = { room = "plus:tidewrack_atoll", x = 40, z = 520, label = "tw.where" },
  flags = { "arrived", "arrive_scene", "met_nell", "drained", "drain_scene", "seen_cave", "cave_scene", "hoard_scene",
    "dredge_scene", "beat_dredge", "kingdra_ko", "hoard", "low", "gate_a_shut", "done" },
  speakers = {
    rui = { name = "rui_name" },
    nell = { name = "nell_name", npc = "tw_nell" },
    oswin = { name = "oswin_name", npc = "tw_oswin" },
    dredge = { name = "dredge_name", npc = "tw_dredge" },
  },
  steps = {
    { id = "arrive", text = "step_arrive", flag = "arrived", where = { room = "plus:whirl_shoals", x = -500, z = -680 } },
    { id = "nell", text = "step_nell", flag = "met_nell", where = { room = "plus:tidewrack_atoll", x = 40, z = 520 } },
    { id = "tide", text = "step_tide", flag = "drained", where = { room = "plus:tidewrack_atoll", x = -470, z = 70 } },
    { id = "cave", text = "step_cave", flag = "seen_cave", where = { room = "plus:tidewrack_atoll", x = 90, z = -222 } },
    { id = "dredge", text = "step_dredge", flag = "done", where = { room = "plus:tidewrack_cave", x = 0, z = -170 } },
  },
  scripts = {
    arrive = function(p)
      if p.flag("arrived") then return end
      p.setFlag("arrived")
      play(p, "arrive_scene", {
        { on = { x = 0, y = 4, z = 0 }, frame = "wide", dist = 900, elev = 34, from = 180, say = "arrive" },
        { on = "player", frame = "two", with = "rui", secs = 1.2, who = "rui", say = "rui_arrive" },
      }, { title = "tw.title_atoll" })
    end,
    talk_nell = function(p)
      p.speaker("nell")
      if p.flag("done") then p.say("nell_after"); return end
      if p.flag("hoard") then
        p.say("nell_done")
        p.giveItem(19, 2)   -- FULL RESTORE x2
        p.giveItem(109, 2)  -- STAR PIECE x2
        p.giveItem(110, 2)  -- NUGGET x2
        p.setFlag("done")
        if p.quest() ~= "done" then p.setQuest("done") end
        p.speaker(nil); p.say("tw_done")
        return
      end
      if not p.flag("met_nell") then
        p.say("nell_1"); p.say("nell_2")
        p.setFlag("met_nell")
        if p.quest() ~= "active" then p.setQuest("active") end
        return
      end
      p.say("nell_again")
    end,
    talk_oswin = function(p) p.speaker("oswin"); p.say("oswin") end,
    -- THE SLUICES (A on a wheel or walking onto its platform)
    gate_a = function(p, arg)
      if arg and not arg.byA then return end -- (A on the wheel only: walking past must not turn it - plus/ux ObjectPrompts)
      local a = p.var("gate_a"); if a == nil then a = 1 end
      p.lock()
      sound(p, 0x3CA)
      if a == 1 then p.setVar("gate_a", 0); p.speaker(nil); p.say("gate_a_shut") else p.setVar("gate_a", 1); p.speaker(nil); p.say("gate_a_open") end
      settle(p)
      p.unlock()
    end,
    gate_b = function(p, arg)
      if arg and not arg.byA then return end -- (A on the wheel only: walking past must not turn it - plus/ux ObjectPrompts)
      local b = p.var("gate_b"); if b == nil then b = 0 end
      p.lock()
      sound(p, 0x3CA)
      if b == 0 then p.setVar("gate_b", 1); p.speaker(nil); p.say("gate_b_open") else p.setVar("gate_b", 0); p.speaker(nil); p.say("gate_b_shut") end
      settle(p)
      p.unlock()
    end,
    cave_in = function(p)
      if p.flag("seen_cave") then return end
      p.setFlag("seen_cave")
      play(p, "cave_scene", {
        { on = "player", frame = "wide", from = 0, say = "cave_in" },
        { on = { x = 0, y = 20, z = -190 }, frame = "medium", dist = 220, elev = 20, from = 10, secs = 1.6, say = "hoard_seen" },
      }, { title = "tw.title_cave" })
    end,
    -- SALVAGER DREDGE: Shadow KINGDRA; a knocked-out KINGDRA is met again; a snagged one is never fielded again
    talk_dredge = function(p)
      p.speaker("dredge")
      if p.flag("beat_dredge") and p.flag("shadow.snag_sh145") then p.say("dredge_after"); return end
      local again = p.flag("kingdra_ko")
      if not again then
        play(p, "dredge_scene", {
          { on = "tw_dredge", frame = "medium", from = 350, secs = 1.0, who = "dredge", say = "dredge_intro" },
        })
      else p.say("dredge_again") end
      local r = p.flag("shadow.snag_sh145") and "won" or p.trainer(again and "dredge2" or "dredge")
      if r ~= "won" then return end
      p.setFlag("beat_dredge")
      if not p.flag("shadow.snag_sh145") then p.setFlag("kingdra_ko"); p.speaker("dredge"); p.say("dredge_ko"); return end
      p.speaker("dredge"); p.say("dredge_beaten")
    end,
    -- the hoard (the chest on the dry shelf): open once DREDGE is beaten
    hoard = function(p)
      if p.flag("hoard") or not p.flag("beat_dredge") then return end
      play(p, "hoard_scene", {
        { on = { x = 0, y = 20, z = -214 }, frame = "medium", dist = 160, elev = 24, from = 10, say = "hoard_open" },
      })
      p.setFlag("hoard")
      p.giveItem(110, 1)  -- NUGGET
    end,
  },
}
