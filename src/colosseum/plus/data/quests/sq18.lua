-- COLOSSEUM+ LEGENDS round 25: side quest SQ18 "Cart Time Trial" (TRN, chapter I3; COLOSSEUM_PLUS.md 4 - Rustgate, reward
-- "bike part"). With the mine clear (I3 done) the miners' OLD ORE LINE off the No. 3 gallery's head (east) runs again for
-- sport: TIMEKEEPER PIKE times a run from the START line - the CLIMB CART up to the junction shelf, the POINTS (the SHORT CUT
-- live) or the slow LONG LOOP, down to the FINISH line. Inside the mark (MARK s of play time - the + state's clock, so a menu
-- or a text box in the run counts too) PIKE hands over his ORE SPRINGS (a + key item, row 0x7E6E by plus/legends/LegendKeys'
-- pattern, owned = sq18.key): the old ore truck's springs, fitted to Wes's bike (the journey bike has no tuning system: the
-- part is recorded, its line in the bag). A run that skipped the shelf (walked straight to the finish) does not count.
local MARK = 30 -- (played r25: the short cut 26.8 s with the points thrown on the run, the long loop 33.3 s before it was slowed)
local function now(p) return (p.lightPlayTime and p.lightPlayTime()) or 0 end
local function secs(t) return ("%.1f"):format(math.max(0, t)) end
local function scene(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag and p.flag(flag) then return false end
  if flag then p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  p.speaker(nil)
  return true
end
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
local function toFinish(p) if p.warp then p.warp("plus:sq18_line", 3) end end
-- the crews' stair barrier (an HmObstacles gate, OPEN while no clock runs): its `when` is read as the room is built, so PIKE
-- walks Wes back to the line (a warp into the room) to start a run, and to the finish's platform after one - the barrier drops
-- or lifts with it
return {
  kind = "quest",
  id = "sq18",
  title = "Cart Time Trial",
  type = "side",
  chapter = "I3",
  MARK = MARK,
  offer = { flag = "i3.done" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:i3_gallery", x = 120, z = -170, label = "sq18.where" },
  giver = "pike",
  flags = { "asked", "seen", "running", "points", "key", "done" },
  legendKey = { item = "ore_springs", row = 0x7E6E, quest = "sq18", keep = {} },
  speakers = { pike = { name = "pike_name", npc = "sq18_pike" }, rui = { name = "rui_name" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:sq18_line", x = -72, z = 140 } },
    { id = "run", text = "step_run", flag = "done", where = { room = "plus:sq18_line", x = 100, z = 156 } },
  },
  scripts = {
    -- THE OLD ORE LINE: in from the gallery (the scene, once)
    line_in = function(p)
      if p.flag("seen") then return end
      p.setFlag("seen")
      scene(p, nil, {
        { on = { "sq18_cart_a", "sq18_pike" }, frame = "wide", from = 0, elev = 34, secs = 1.6, say = "line_1" },
        { on = { "sq18_points", "sq18_cart_short" }, frame = "wide", from = 10, elev = 40, secs = 1.8, say = "line_2" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_line", who = "rui" },
      }, { title = "sq18.scene_line" })
    end,
    talk_pike = function(p)
      p.speaker("pike")
      local best = p.var("best")
      if not p.flag("asked") then
        p.say("pike_1"); p.say("pike_2"); p.say("pike_3", { mark = MARK })
        p.setFlag("asked"); p.setQuest("active")
      elseif p.flag("done") then
        p.say("pike_after", { best = secs(best or 0) })
      elseif best then
        p.say("pike_best", { best = secs(best), mark = MARK })
      end
      if p.flag("running") then p.say("pike_running"); return end
      if not p.yesno(p.flag("done") and "pike_again" or "pike_ask") then p.say("pike_later"); return end
      local run = (tonumber(p.var("run")) or 0) + 1
      p.setVar("run", run)
      p.setVar("cp", 0)
      p.setFlag("running")
      if p.warp then p.warp("plus:sq18_line", 2) end
      p.speaker("pike"); p.say("pike_go")
      sound(p, 0x3CA)
      p.setVar("t0", now(p))
    end,
    -- the junction shelf (only the climb cart reaches it)
    check = function(p)
      if not p.flag("running") then return end
      local run = tonumber(p.var("run")) or 0
      if (tonumber(p.var("cp")) or 0) ~= run then p.setVar("cp", run) end
    end,
    finish = function(p)
      if not p.flag("running") then return end
      p.setFlag("running", false)
      p.speaker(nil)
      local run = tonumber(p.var("run")) or 0
      if (tonumber(p.var("cp")) or 0) ~= run then p.say("finish_skipped"); toFinish(p); return end
      local t = now(p) - (tonumber(p.var("t0")) or now(p))
      local best = tonumber(p.var("best"))
      if not best or t < best then p.setVar("best", t) end
      sound(p, 0x3C5)
      p.say("finish_time", { t = secs(t), mark = MARK })
      if t <= MARK then
        if p.flag("key") then p.say("finish_again"); toFinish(p); return end
        p.speaker("pike"); p.say("pike_win_1"); p.say("pike_win_2")
        p.setFlag("key")
        p.speaker(nil); p.say("got_springs")
        p.setFlag("done"); p.setQuest("done")
        toFinish(p)
        return
      else
        p.say(p.flag("points") and "finish_slow" or "finish_slow_hint")
      end
      toFinish(p) -- (the stair's barrier lifts: the room rebuilt with no clock running)
    end,
    first_aid = function(p, arg)
      p.speaker(nil)
      p.say("aid_look")
      if p.yesno("aid_ask") then p.heal(); p.say("aid_rested") end
    end,
  },
}
