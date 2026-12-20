-- COLOSSEUM+ RAYQUAZA round 5: LQ17 "The Collector's Prize" (MEW) - the LEGENDARY quest inside chapter E13 (COLOSSEUM_PLUS.md
-- 8 LQ17, 3.5 E13, 31.14). Its KEY is the crawler scout's SIGNAL LAMP (E13 is its key quest: `e13.key`, + item row 0x7E41 =
-- 0x7E30 + 17): only a lamp stops the crawler, so only its holder boards (the boarding doors - plus/spire/SpireLink - are
-- locked on it). The Collector's ace is a SHADOW MEW from an overseas deal (sh45, Lv 74, a SEALED heart - 7.7).
--   THE VAULT: the Collector releases MEW from its display case (lq17.released) - a battle: Shadow MEW + GENGAR / METAGROSS /
--   SALAMENCE / TYRANITAR / KANGASKHAN; MEW's case vents at half HP (UmbralPhase). Snagged -> lq17.snagged; knocked out ->
--   lq17.mew_ko (3.7: owed to a later holder). Either way the Collector ESCAPES out of the bow hatch with THANE (as E13).
--   A lost battle: the case closes again (the next try starts over); after a snag and a loss, `collector2` (no MEW).
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
local function play(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag then if p.flag(flag) then return false end; p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  return true
end
return {
  kind = "quest",
  id = "lq17",
  title = "The Collector's Prize",
  type = "main",
  chapter = "E13",
  legend = "LQ17",
  offer = { flag = "e13.boarded" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:e13_vault", x = 0, z = -170, label = "lq17.where" },
  -- the area KEY (plus/legends/LegendKeys): the SIGNAL LAMP from E13's scout; the crawler's boarding doors open only with it
  legendKey = {
    item = "signal_lamp", row = 0x7E41, quest = "e13",
    keep = { "e13.boarded", "lq17.done" },
    locks = { { room = "plus:e13_flats", door = "board_w" }, { room = "plus:e13_flats", door = "board_n" }, { room = "plus:e13_flats", door = "board_e" } },
  },
  flags = { "asked", "released", "beat_collector", "snagged", "mew_ko", "collector_gone", "done", "key" },
  speakers = { rui = { name = "rui_name" }, collector = { name = "collector_name", npc = "e13_collector" }, thane = { name = "thane_name", npc = "e13_thane" } },
  steps = {
    { id = "board", text = "step_board", flag = "asked", where = { room = "plus:e13_flats", x = -392, z = -40 } },
    { id = "collector", text = "step_collector", flag = "done", where = { room = "plus:e13_vault", x = 0, z = -170 } },
  },
  scripts = {
    talk_collector = function(p)
      p.speaker("collector")
      if p.flag("beat_collector") then p.say("collector_gone_line"); return end
      if not p.flag("asked") then p.setFlag("asked"); if p.quest() ~= "active" then p.setQuest("active") end end
      play(p, nil, {
        { on = { "player", "e13_collector" }, frame = "two", from = 80, elev = 14, say = "collector_intro", who = "collector" },
        { on = "e13_mew_pod", frame = "medium", from = 300, elev = 14, secs = 1.4, say = "collector_release", who = "collector" },
      })
      p.setFlag("released")
      sound(p, 0x3CA)
      local snaggedBefore = p.flag("shadow.snag_sh45")
      local r = p.trainer(snaggedBefore and "collector2" or "collector")
      if p.flag("shadow.snag_sh45") and not p.flag("snagged") then p.setFlag("snagged") end
      if r ~= "won" then
        if not p.flag("snagged") then p.setFlag("released", false) end -- (the case closes: the next try starts over)
        return
      end
      p.setFlag("beat_collector")
      p.speaker("collector")
      if p.flag("snagged") then p.say("collector_beaten") else p.setFlag("mew_ko"); p.say("collector_ko") end
      -- the escape: out of the bow hatch with THANE (the remnant's leader gets away - room for what comes after)
      p.lock()
      p.speaker("thane"); p.say("thane_go")
      if p.walk then pcall(p.walk, "e13_collector", 0, -262); pcall(p.walk, "e13_thane", -20, -262) end
      p.setFlag("collector_gone")
      sound(p, 0x44)
      play(p, nil, { { on = "e13_proto", frame = "wide", from = 0, elev = 26, secs = 2.0, shake = 1.2, say = "collector_escape" } })
      p.speaker("rui"); p.say("rui_escape"); p.speaker(nil)
      -- THE COLLECTOR's COAT, left on the dais in his hurry (the chapter's outfit: e13's legendKey, owned = lq17.key)
      p.setFlag("key")
      sound(p, 0x3CA)
      p.say("got_coat")
      p.setFlag("done")
      if p.quest() ~= "done" then p.setQuest("done") end
      p.say("lq17_done")
      p.unlock()
    end,
  },
}
