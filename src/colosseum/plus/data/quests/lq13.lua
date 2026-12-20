-- COLOSSEUM+ LEGENDS round 14: LQ13 "The Wishing Night" - JIRACHI's legendary quest, chapter E8 (COLOSSEUM_PLUS.md 3.5 E8,
-- 8 LQ13: "the astronomers' star chart (as E8); on the event night Vesk's team (Shadow Porygon2) traps the falling star in
-- the dome; the dome's catwalks"). Section 8: every legendary is a SHADOW held by a villain - VESK, the remnant's signals
-- chief, makes the star that falls into the dome a SHADOW JIRACHI (Lv 66; normal heart, very large gauge) and is snagged
-- back from him.
-- Gate: E8 done (IDA's STAR CHART). KEY (plus/legends/LegendKeys, section 8 keys): the STAR CHART (row 0x7E3D = 0x7E30 + 13)
-- from E8 (`e8.key`) - the dome's door on the grounds opens only with it AND once the night watch began.
-- THE WISHING NIGHT: IDA keeps the watch with Wes at her camp (the real clock's night, or the watch kept until it falls: the
-- dark falls in a fade, no clock is changed); the shower peaks, one star curves down INTO the dome's open slit - VESK's men
-- caught it in a STAR NET under the telescope. In the GREAT DOME (plus:lq13_dome):
--   SIGNALS TECH NOLL (Shadow PORYGON2, sh37) -> the DOME MOTOR (TYPE PUZZLE ELECTRIC `generator`) -> the DOME'S PUZZLE: the
--   catwalk's two SWING BRIDGES turn with the dome - a CRANK turns it a quarter (the slit to the KILN north, the LANTERN east,
--   the HUNTER south, the CROWN west); bridge A meets the ring under the HUNTER, bridge B under the KILN; crank 1 at the
--   stair head, crank 2 between the bridges -> SIGNALS HAND LORN (Shadow HOOTHOOT) -> VESK on the EYEPIECE PLATFORM: Shadow
--   JIRACHI + PORYGON2 / MAGNETON / CLAYDOL / LUNATONE (the net flares at half HP) -> the snag (`lq13.snagged`) -> VESK
--   escapes down the dome's service ladder -> IDA: rewards, LQ13 DONE (`lq13.done`) - LQ14's gate (quests/lq14k.lua reads
--   `lq13.snagged` / `lq13.done`) opens by play.
-- 3.7: a knocked-out JIRACHI is drawn back into the net - its field fields it ONCE more, a little higher (`netguard`);
-- knocked out again it is gone (`lq13.gone`); LQ13 still ends with IDA.
-- CUTSCENES (plus/scene/SceneCam: shots on SUBJECTS): the WISHING NIGHT (the watch, the fall into the slit), the dome's first
-- sight (the telescope, the net and JIRACHI, VESK), VESK's intro, his escape, the net breaking, the end.
local CAPTIVE_SHOTS = "captives:1"
local AZ = { "az_n", "az_e", "az_s", "az_w" }
local SIGN = { az_n = "slit_n", az_e = "slit_e", az_s = "slit_s", az_w = "slit_w" }
local function scene(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag and p.flag(flag) then return false end
  if flag then p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  p.speaker(nil)
  return true
end
local function nightNow()
  local ok, PI = pcall(require, "src.colosseum.plus.items.PlusItems")
  if ok and PI and PI.isNight then local ok2, v = pcall(PI.isNight); return ok2 and v and true or false end
  return false
end
-- the dome's current bearing: one of az_n / az_e / az_s / az_w set (none = parked EAST, as VESK's men left it)
local function azNow(p)
  for _, a in ipairs(AZ) do if p.flag(a) then return a end end
  return "az_e"
end
return {
  kind = "quest",
  id = "lq13",
  title = "The Wishing Night",
  type = "main",
  chapter = "E8",
  legend = "LQ13",
  offer = { flag = "e8.done" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:e8_grounds", x = -96, z = -24, label = "lq13.where" },
  -- the area KEY (plus/legends/LegendKeys; COLOSSEUM_PLUS.md 8 keys): the dome's door opens only with the STAR CHART from E8.
  -- `keep` = the migration rule (a save already in the dome keeps access).
  legendKey = {
    item = "star_chart", row = 0x7E3D, quest = "e8",
    keep = { "lq13.asked", "lq13.beat_vesk", "lq13.done" },
    locks = { { room = "plus:e8_grounds", door = "to_dome" } },
  },
  giver = "ida",
  flags = { "asked", "night", "seen_dome", "power", "az_n", "az_e", "az_s", "az_w", "bridge_a", "beat_noll", "beat_lorn", "seen_vesk",
    "beat_vesk", "vesk_gone", "jirachi_ko", "resnag_done", "gone", "snagged", "done", "rewarded" },
  speakers = {
    ida = { name = "ida_name", npc = "lq13_ida" },
    vesk = { name = "vesk_name", npc = "lq13_vesk" },
    rui = { name = "rui_name" },
  },
  steps = {
    { id = "watch", text = "step_watch", flag = "asked", where = { room = "plus:e8_grounds", x = -96, z = -24 } },
    { id = "dome", text = "step_dome", flag = "seen_dome", where = { room = "plus:e8_grounds", x = 0, z = -100 } },
    { id = "power", text = "step_power", flag = "power", where = { room = "plus:lq13_dome", x = -60, z = 70 } },
    { id = "bridges", text = "step_bridges", flag = "seen_vesk", where = { room = "plus:lq13_dome", x = -131, z = 76 } },
    { id = "vesk", text = "step_vesk", flag = "beat_vesk", where = { room = "plus:lq13_dome", x = 0, z = -166 } },
    { id = "ida", text = "step_ida", flag = "done", where = { room = "plus:lq13_dome", x = 30, z = 90 } },
  },
  typePuzzles = {
    { id = "motor", wired = true, obstacle = "lq13_motor", type = "ELECTRIC", room = "plus:lq13_dome", at = "the dome's motor VESK's men cut",
      what = "an ELECTRIC-type POKeMON starts the dome motor: the cranks turn the dome again",
      alt = "no ELECTRIC type: the ORRE RANGERS' loan POKeMON (the kit's no-soft-lock rule)" },
  },
  scripts = {
    -- IDA at her camp once the chart is done: THE WISHING NIGHT
    talk_ida = function(p)
      p.speaker("ida")
      if p.flag("asked") then p.say("ida_go_in"); return end
      p.say("ida_watch_ask")
      if not p.yesno("ida_watch_will") then p.say("ida_watch_later"); return end
      p.setFlag("asked"); p.setQuest("active")
      local night = nightNow()
      if not night then
        -- the watch kept until dark (no clock is changed - the real clock's night plays the full sky scene below): a fade for
        -- the hours, then the fall told at the camp's fire, framed down on the camp (play r14: lines over a full fade are not
        -- drawn - the fade covers the text box)
        p.lock()
        p.fade("out", 0.8); p.wait(0.8); p.fade("in", 0.8)
        p.unlock()
        p.setFlag("night")
        scene(p, nil, {
          { on = { "camp_fire", "lq13_ida" }, frame = "high", from = 0, elev = 62, say = "watch_wait" },
          { on = "obs_dome", frame = "high", from = 0, elev = 55, secs = 2.0, shake = 1.0, say = "night_fall_watch" },
          { on = { "lq13_ida", "player" }, frame = "two", secs = 1.2, say = "ida_night", who = "ida" },
          { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_night", who = "rui" },
        })
      else
        -- SCENE 1 - THE WISHING NIGHT (under the real night sky): the dome, the shower, the one star that curves into the slit
        scene(p, "lq13.night", {
          { on = "obs_dome", frame = "wide", from = 0, elev = 10, say = "night_sky" },
          { on = { { x = 0, y = 160, z = -230 }, "obs_dome" }, frame = "wide", from = 0, elev = 4, secs = 2.6, say = "night_shower" },
          { on = "obs_dome", frame = "medium", from = 0, elev = 26, secs = 1.6, shake = 1.0, say = "night_fall" },
          { on = { "lq13_ida", "player" }, frame = "two", secs = 1.2, say = "ida_night", who = "ida" },
          { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_night", who = "rui" },
        }, { title = "lq13.scene_title" })
      end
      p.speaker("ida"); p.say("ida_go_in"); p.speaker(nil)
    end,
    -- SCENE 2 - THE GREAT DOME: the telescope under the open slit, JIRACHI in the STAR NET, VESK on the eyepiece platform
    dome_in = function(p)
      -- (a snag whose battle then whited out: the snag stands - played r14, JIRACHI snagged, VESK's last four won)
      if p.flag("shadow.snag_sh38") and not p.flag("snagged") then p.setFlag("snagged") end
      if p.flag("seen_dome") then return end
      scene(p, "lq13.seen_dome", {
        { on = "scope", frame = "wide", from = 0, elev = 24, say = "dome_first" },
        { on = CAPTIVE_SHOTS, frame = "close", from = 0, elev = 14, secs = 1.8, shake = 0.6, say = "dome_jirachi" },
        { on = "lq13_vesk", frame = "medium", from = 0, elev = 10, secs = 1.6, alert = "lq13_vesk", say = "vesk_reveal", who = "vesk" },
        { on = { "lq13_bridge_a", "lq13_bridge_b" }, frame = "high", from = 0, elev = 40, secs = 2.0, say = "dome_bridges" },
        { on = { "player", "rui" }, frame = "two", secs = 1.2, say = "rui_dome", who = "rui" },
      })
      p.setFlag("seen_dome")
    end,
    first_aid = function(p)
      p.speaker(nil)
      p.say("aid_look")
      if p.yesno("aid_ask") then p.heal(); p.say("aid_rested") end
    end,
    -- a CRANK: turns the dome a quarter (north -> east -> south -> west -> north); the swing bridges ride with it
    crank = function(p)
      p.speaker(nil)
      if not p.flag("power") then p.say("crank_dead"); return end
      local cur = azNow(p)
      p.say("crank_now")
      p.say(SIGN[cur])
      if not p.yesno("crank_ask") then return end
      local i = 1
      for k, a in ipairs(AZ) do if a == cur then i = k end end
      local nxt = AZ[(i % 4) + 1]
      p.lock()
      for _, a in ipairs(AZ) do if p.flag(a) then p.setFlag(a, false) end end
      p.setFlag(nxt)
      if p.sound then pcall(p.sound, 0x44) end
      if p.sceneShake then p.sceneShake(0.8, 0.8) end
      p.wait(0.9)
      p.unlock()
      p.say("crank_turned")
      p.say(SIGN[nxt])
    end,
    bridge_a = function(p)
      if p.flag("bridge_a") then return end
      if p.flag("az_s") then p.setFlag("bridge_a"); p.speaker(nil); p.say("bridge_a_met"); return end
      p.speaker(nil); p.say("bridge_a_out")
    end,
    -- VESK on the eyepiece platform
    talk_vesk = function(p)
      p.speaker("vesk")
      if p.flag("beat_vesk") then p.say("vesk_after"); return end
      if not p.flag("seen_vesk") then
        -- SCENE 3 - VESK at the eyepiece: the net humming below him, the star in it
        scene(p, nil, {
          { on = "lq13_vesk", frame = "medium", from = 0, elev = 12, say = "vesk_intro", who = "vesk" },
          { on = CAPTIVE_SHOTS, frame = "close", from = 330, elev = 20, secs = 1.4, say = "vesk_net", who = "vesk" },
        })
        p.setFlag("seen_vesk")
      else
        p.say("vesk_again")
      end
      local snaggedBefore = p.flag("shadow.snag_sh38")
      local r = p.trainer(snaggedBefore and "vesk2" or "vesk")
      if p.flag("shadow.snag_sh38") and not p.flag("snagged") then p.setFlag("snagged") end
      if r ~= "won" then return end
      p.setFlag("beat_vesk")
      p.speaker("vesk")
      if p.flag("shadow.snag_sh38") then p.setFlag("snagged"); p.say("vesk_snagged")
      else p.setFlag("jirachi_ko"); p.say("vesk_ko") end
      -- SCENE 4 - THE ESCAPE: VESK backs along the platform to the service ladder and is gone; the net's lines run gold
      scene(p, nil, {
        { on = "lq13_vesk", frame = "medium", from = 20, elev = 12, say = "vesk_escape", who = "vesk" },
      })
      p.walk("lq13_vesk", 120, -170)
      if p.sound then pcall(p.sound, 0x44) end
      p.setFlag("vesk_gone")
      scene(p, nil, {
        { on = CAPTIVE_SHOTS, frame = "medium", from = 0, elev = 24, secs = 1.4, shake = 0.8, say = "net_breaks" },
        { on = "lq13_ida2", frame = "medium", from = 0, elev = 14, secs = 1.4, say = "ida_arrives", who = "ida" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_vesk", who = "rui" },
      })
    end,
    -- THE STAR NET's foot: a knocked-out JIRACHI drawn back into the net (3.7: fielded ONCE more), else the net's look
    net = function(p)
      p.speaker(nil)
      if p.flag("jirachi_ko") and not p.flag("resnag_done") then
        p.say("net_rebinds")
        if not p.yesno("net_fight") then return end
        local r = p.trainer("netguard")
        if r ~= "won" then return end
        p.setFlag("resnag_done")
        if p.flag("shadow.snag_sh38") then p.setFlag("snagged"); p.say("net_snagged")
        else p.setFlag("gone"); p.say("net_lost") end
        return
      end
      if p.flag("snagged") then p.say("net_empty"); return end
      if p.flag("beat_vesk") then p.say("net_broken"); return end
      p.say("net_look")
    end,
    -- THE END: IDA on the dome floor - rewards, LQ13 DONE (LQ14's gate)
    talk_ida2 = function(p)
      if p.flag("shadow.snag_sh38") and not p.flag("snagged") then p.setFlag("snagged") end
      p.speaker("ida")
      if p.flag("done") then p.say("ida_end_after"); return end
      if p.flag("jirachi_ko") and not p.flag("resnag_done") then p.say("ida_net_hint"); return end
      p.say(p.flag("snagged") and "ida_end_snagged" or "ida_end_gone")
      if not p.flag("rewarded") then
        p.giveItem(109, 3)  -- STAR PIECE x3
        p.giveItem(19, 2)   -- FULL RESTORE x2
        p.giveItem(71, 1)   -- PP MAX
        p.setFlag("rewarded")
      end
      p.say("ida_range")
      p.setFlag("done")
      p.setQuest("done")
      p.speaker(nil)
      p.say("lq13_done")
    end,
  },
}
