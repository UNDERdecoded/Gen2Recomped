-- COLOSSEUM+ RAYQUAZA round 7: LQ18 "The Glass Labyrinth" (MEWTWO) - the LEGENDARY quest inside chapter E14 (COLOSSEUM_PLUS.md
-- 8 LQ18, 3.5 E14, 31.18). Its KEY is the retrieval team tracker's PSI COMPASS (E14 is its key quest: `e14.key`, + item row
-- 0x7E42 = 0x7E30 + 18): the labyrinth's inner door opens only for a mind the compass follows. The Collector's Shadow process
-- did hold: CAPTAIN VANE has recaptured SUBJECT 150 - SHADOW MEWTWO (sh46, Lv 78, a SEALED heart that needs THREE RADIANT
-- POKeMON to open - 7.6 R6, LightData.ritual.multiRadiant).
--   THE HEART: VANE opens the PSI CAGE for the battle (lq18.freed) - Shadow MEWTWO + ALAKAZAM / GARDEVOIR / HYPNO / MR. MIME;
--   the cage's damper surges at half HP (UmbralPhase). Snagged -> lq18.snagged; knocked out -> lq18.mewtwo_ko (3.7: owed to a
--   later holder). Either way VANE walks into the mirror and is gone. A lost battle: the cage closes (the next try starts
--   over); after a snag and a loss, `vane2` (no MEWTWO).
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
local function play(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag then if p.flag(flag) then return false end; p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  return true
end
return {
  kind = "quest",
  id = "lq18",
  title = "The Glass Labyrinth",
  type = "main",
  chapter = "E14",
  legend = "LQ18",
  offer = { flag = "e14.key" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:e14_heart", x = 0, z = -92, label = "lq18.where" },
  -- the area KEY (plus/legends/LegendKeys): the PSI COMPASS from E14's tracker; the labyrinth's inner door opens only with it
  legendKey = {
    item = "psi_compass", row = 0x7E42, quest = "e14",
    keep = { "e14.mirrors_scene", "lq18.done" },
    locks = { { room = "plus:e14_gate", door = "to_mirrors" } },
  },
  flags = { "asked", "freed", "beat_vane", "snagged", "mewtwo_ko", "vane_gone", "done" },
  speakers = { rui = { name = "rui_name" }, vane = { name = "vane_name", npc = "e14_vane" } },
  steps = {
    { id = "heart", text = "step_heart", flag = "asked", where = { room = "plus:e14_gate", x = 40, z = -272 } },
    { id = "vane", text = "step_vane", flag = "done", where = { room = "plus:e14_heart", x = 0, z = -92 } },
  },
  scripts = {
    talk_vane = function(p)
      p.speaker("vane")
      if p.flag("beat_vane") then p.say("vane_gone_line"); return end
      if not p.flag("asked") then p.setFlag("asked"); if p.quest() ~= "active" then p.setQuest("active") end end
      play(p, nil, {
        { on = { "player", "e14_vane" }, frame = "two", from = 80, elev = 14, say = "vane_intro", who = "vane" },
        { on = { "mewtwo", "e14_h_cage" }, frame = "wide", from = 340, elev = 16, secs = 1.4, say = "vane_open", who = "vane" },
      })
      p.setFlag("freed")
      sound(p, 0x3CA)
      local snaggedBefore = p.flag("shadow.snag_sh46")
      local r = p.trainer(snaggedBefore and "vane2" or "vane")
      if p.flag("shadow.snag_sh46") and not p.flag("snagged") then p.setFlag("snagged") end
      if r ~= "won" then
        if not p.flag("snagged") then p.setFlag("freed", false) end -- (the cage closes: the next try starts over)
        return
      end
      p.setFlag("beat_vane")
      p.speaker("vane")
      if p.flag("snagged") then p.say("vane_beaten") else p.setFlag("mewtwo_ko"); p.say("vane_ko") end
      -- the exit: into the mirror behind the dais (the labyrinth lets him go - MEWTWO's mind wanted him gone)
      p.lock()
      p.say("vane_go")
      -- (e14fin: the camera follows him to the glass - the shot after his walk only found an empty pane)
      -- (a fixed shot on his way - from his spot by the dais to the pane: a two-subject "wide" pulled the eye over the walls)
      if p.shot then pcall(p.shot, { on = { x = 50, y = 22, z = -165 }, from = 340, elev = 16, dist = 230, secs = 1.0, wait = false }) end
      if p.walk then pcall(p.walk, "e14_vane", 100, -232) end
      p.setFlag("vane_gone")
      sound(p, 0x44)
      play(p, nil, { { on = "e14_h_mirror8", frame = "medium", from = 10, elev = 20, secs = 1.8, shake = 0.6, say = "vane_escape" } })
      p.speaker("rui"); p.say("rui_escape"); p.speaker(nil)
      p.setFlag("done")
      if p.quest() ~= "done" then p.setQuest("done") end
      p.say("lq18_done")
      p.unlock()
    end,
  },
}
