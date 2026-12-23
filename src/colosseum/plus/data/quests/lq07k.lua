-- COLOSSEUM+ KYOGRE round 12: the KEY QUEST of LQ07 "The Wreck Reef" - "The Boarding Line" -> the GRAPNEL (key item, + row
-- 0x7E37 = 0x7E30 + 7, plus/legends/LegendKeys; COLOSSEUM_PLUS.md 8 keys). Opens at LQ07's own gate (the credits + LATIAS
-- snagged). The wreck's side rises sheer out of the sea - its boarding spot (saltwind_isles' ocean lock `lq07k_hull` round
-- the `to_wreck` door) needs a line and grapnel. Giver: SALVAGER MAEVE (new) on the NETTING YARD isle, come to strip the
-- poachers' racks. HASK's crew boarded by grapnel; their runner TAPP took it and hides out at sea - he answers only the crew
-- BEACON on THE SKERRY: TYPE PUZZLE FIRE (`brazier`: light the beacon's fire basket; the RANGERS' loan when nobody can) ->
-- TAPP rows in (scene) -> + Shadow SEADRA (sh157) -> the GRAPNEL -> MAEVE (done). Scenes on subjects (SceneCam).
local GATE = { all = { { credits = true }, { flag = "shadow.snag_sh30" } } }
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
local function play(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag then if p.flag(flag) then return false end; p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  return true
end
return {
  kind = "quest",
  id = "lq07k",
  title = "The Boarding Line",
  type = "main",
  chapter = "E5",
  legendKeyOf = "lq07",
  offer = GATE,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:saltwind_isles", x = 300, z = -444, label = "lq07k.where" },
  giver = "maeve",
  flags = { "met", "asked", "ask_scene", "beacon", "tapp_scene", "beat_tapp", "key", "done_scene", "done" },
  speakers = {
    rui = { name = "rui_name" },
    maeve = { name = "maeve_name", npc = "lq07k_maeve" },
    tapp = { name = "tapp_name", npc = "lq07k_tapp" },
  },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:saltwind_isles", x = 300, z = -444 } },
    { id = "beacon", text = "step_beacon", flag = "beacon", where = { room = "plus:saltwind_isles", x = 120, z = -440 } },
    { id = "tapp", text = "step_tapp", flag = "key", where = { room = "plus:saltwind_isles", x = 94, z = -426 } },
    { id = "maeve", text = "step_maeve", flag = "done", where = { room = "plus:saltwind_isles", x = 300, z = -444 } },
  },
  roomAdds = {
    { room = "plus:saltwind_isles",
      npcs = {
        { id = "lq07k_maeve", char = 43, x = 300, y = 5, z = -444, f = 270, talk = "lq07k.talk_maeve", name = "lq07k.maeve_name", when = { flag = "lq06.done" } },
        { id = "lq07k_tapp", char = 29, x = 94, y = 4, z = -426, f = 90, --[[ (on the Skerry's flat, by the beacon: the rim is no place to stand) ]] talk = "lq07k.talk_tapp", name = "lq07k.tapp_name",
          when = { all = { { flag = "lq07k.asked" }, { flag = "lq07k.beacon" }, { flag = "lq07k.done", is = false } } } },
      },
      obstacles = {
        -- TYPE PUZZLE FIRE: the crew BEACON's fire basket on THE SKERRY (TypePuzzle brazier: power, nothing blocks)
        { id = "lq07k_beacon", kind = "type", thing = "brazier", x = 120, y = 4, z = -440, flag = "lq07k.beacon", look = "lq07k.beacon_look",
          when = { flag = "shadow.snag_sh30" }, --[[ (obstacles are built on entry: the cold beacon stands from LQ06's end) ]] uxHint = { icon = "hand" } },
      },
      props = {
        { id = "k12_tapp_boat", seat = false, piece = "original2.rowboat", x = 70, y = 1, z = -492, f = 20, solid = false, when = { all = { { flag = "lq07k.asked" }, { flag = "lq07k.beacon" } } } },
        { id = "k12_maeve_crates", piece = "pyrite.crate_pair", x = 348, y = 5, z = -426, f = 10, --[[ (clear of MAEVE: scan PROP) ]] when = { flag = "lq06.done" } },
        { id = "k12_maeve_rope", piece = "original2.rope_coil", x = 284, y = 5, z = -424, f = 0, solid = false, when = { flag = "lq06.done" } },
      },
    },
  },
  scripts = {
    -- SALVAGER MAEVE (the netting yard): the crew's grapnel; then the end
    talk_maeve = function(p)
      p.speaker("maeve")
      if p.flag("done") then p.say("maeve_after"); return end
      if not p.flag("shadow.snag_sh30") then p.say("maeve_salvage"); return end
      if not p.flag("met") then p.setFlag("met") end
      if not p.flag("asked") then
        play(p, "ask_scene", {
          { on = "lq07k_maeve", frame = "two", with = "player", from = 20, who = "maeve", say = "maeve_wreck" },
          { on = { x = 640, y = 14, z = -600 }, frame = "wide", dist = 520, elev = 14, from = 250, secs = 2.0, who = "maeve", say = "maeve_sheer" },
          { on = "s_beacon", frame = "medium", dist = 220, elev = 18, from = 170, secs = 1.6, who = "maeve", say = "maeve_tapp" },
          { on = "player", frame = "two", with = "rui", secs = 1.2, who = "rui", say = "rui_ask" },
        }, { title = "lq07k.title" })
        p.setFlag("asked")
        if p.quest() ~= "active" then p.setQuest("active") end
        return
      end
      if not p.flag("key") then p.say(p.flag("beacon") and "maeve_wait_tapp" or "maeve_wait_beacon"); return end
      play(p, "done_scene", {
        { on = "lq07k_maeve", frame = "two", with = "player", from = 20, who = "maeve", say = "maeve_grapnel" },
        { on = { x = 640, y = 14, z = -600 }, frame = "wide", dist = 520, elev = 14, from = 250, secs = 1.8, who = "maeve", say = "maeve_throw" },
      }, { title = "lq07k.title" })
      p.setFlag("done")
      p.giveItem(2, 5)    -- ULTRA BALL x5
      p.giveItem(68, 1)   -- RARE CANDY
      if p.quest() ~= "done" then p.setQuest("done") end
      p.speaker(nil); p.say("lq07k_done")
    end,
    -- RUNNER TAPP (rowed in to the beacon): + Shadow SEADRA; the GRAPNEL
    talk_tapp = function(p)
      p.speaker("tapp")
      if p.flag("key") then p.say("tapp_after"); return end
      if not (p.flag("beacon") and p.flag("asked")) then return end -- (he is only here once the beacon burns)
      play(p, "tapp_scene", {
        { on = "k12_tapp_boat", frame = "two", with = "lq07k_tapp", from = 200, elev = 16, who = "tapp", say = "tapp_rows" },
        { on = "lq07k_tapp", frame = "medium", from = 20, secs = 1.2, who = "tapp", say = "tapp_intro" },
      })
      p.speaker("tapp")
      local r = p.trainer("tapp")
      if r ~= "won" then return end
      p.setFlag("beat_tapp")
      p.speaker("tapp")
      p.say(p.flag("shadow.snag_sh157") and "tapp_beaten" or "tapp_beaten_ko")
      p.speaker(nil)
      p.setFlag("key")
      sound(p, 0x3CA)
      p.say("got_key")
    end,
  },
}
