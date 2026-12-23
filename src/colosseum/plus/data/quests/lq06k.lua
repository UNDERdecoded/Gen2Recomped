-- COLOSSEUM+ KYOGRE round 12: the KEY QUEST of LQ06 "Nets over the Isles" - "The Boom Key" -> the BOOM KEY (key item, + row
-- 0x7E36 = 0x7E30 + 6, plus/legends/LegendKeys; COLOSSEUM_PLUS.md 8 keys). Opens at LQ06's own gate (the credits + E5 done).
-- The net raiders left their BOOMS round the three OUTER ISLES - float lines hung with net that tangle anything swimming
-- through (saltwind_isles' ocean locks `lq06k_boom_g / _s / _y`, the floats drawn as buoys): LegendKeys opens them for the
-- BOOM KEY. Giver: NET-MENDER SORREL (new) at the raiders' old camp. The key went with the booms' warden, GRISK, who
-- holds the camp's JETTY behind a burning line of tar barrels - TYPE PUZZLE WATER (`fire_wall`; the RANGERS' loan when
-- nobody can) -> GRISK: + Shadow TENTACRUEL (sh156) -> the BOOM KEY -> SORREL: THE BOOMS CAST OFF (scene).
-- Scenes on subjects (SceneCam). Original text; the people are disc characters by reference.
local GATE = { all = { { credits = true }, { flag = "e5.done" } } }
local KEY = { flag = "lq06k.key" }
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
local function play(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag then if p.flag(flag) then return false end; p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  return true
end
-- THE BOOMS: floats along the three lock rects (saltwind_isles ocean.locks), drawn until the key (or a save already through)
local SHUT = { all = { { flag = "lq06k.key", is = false }, { flag = "lq06.gannet", is = false }, { flag = "lq06.skerry", is = false },
  { flag = "lq06.seen_net", is = false }, { flag = "lq06.done", is = false } } }
local RECTS = {
  g = { -345, -585, -90, -362 },   -- GANNET ISLE
  s = { -25, -505, 180, -358 },    -- THE SKERRY
  y = { 165, -635, 458, -375 },    -- THE NETTING YARD
}
local function booms()
  local out = {}
  for _, k in ipairs({ "g", "s", "y" }) do
    local r = RECTS[k]
    local x0, z0, x1, z1 = r[1] + 4, r[2] + 4, r[3] - 4, r[4] - 4
    local sides = { { x0, z0, x1, z0 }, { x1, z0, x1, z1 }, { x1, z1, x0, z1 }, { x0, z1, x0, z0 } }
    local n = 0
    for si, s in ipairs(sides) do
      local len = math.sqrt((s[3] - s[1]) ^ 2 + (s[4] - s[2]) ^ 2)
      local m = math.max(2, math.floor(len / 42))
      for i = 0, m - 1 do
        local t = i / m
        n = n + 1
        out[#out + 1] = { id = ("k12_boom_%s%02d"):format(k, n), seat = false, piece = "original2.buoy", x = math.floor(s[1] + (s[3] - s[1]) * t),
          y = 0, z = math.floor(s[2] + (s[4] - s[2]) * t), f = (si * 90 + i * 37) % 360, scale = (i % 2 == 0) and 0.9 or 0.7, solid = false, when = SHUT }
      end
    end
  end
  return out
end
local PROPS = booms()
-- the tar barrels' burnt staves once the fire is out, and GRISK's skiff at the jetty's end
PROPS[#PROPS + 1] = { id = "k12_grisk_skiff", seat = false, piece = "original2.rowboat", x = 232, y = 1, z = -248, f = 10, solid = false, when = { all = { { flag = "e5.done" }, { flag = "lq06k.cast_scene", is = false } } } }
PROPS[#PROPS + 1] = { id = "k12_tar_rope", piece = "original2.rope_coil", x = 190, y = 6, z = -186, f = 40, solid = false, when = { flag = "e5.done" } }
return {
  kind = "quest",
  id = "lq06k",
  title = "The Boom Key",
  type = "main",
  chapter = "E5",
  legendKeyOf = "lq06",
  offer = GATE,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:saltwind_isles", x = 176, z = -70, label = "lq06k.where" },
  giver = "sorrel",
  flags = { "met", "asked", "ask_scene", "fire", "beat_grisk", "key", "key_scene", "cast_scene", "done" },
  speakers = {
    rui = { name = "rui_name" },
    sorrel = { name = "sorrel_name", npc = "lq06k_sorrel" },
    grisk = { name = "grisk_name", npc = "lq06k_grisk" },
  },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:saltwind_isles", x = 176, z = -70 } },
    { id = "fire", text = "step_fire", flag = "fire", where = { room = "plus:saltwind_isles", x = 200, z = -206 } },
    { id = "grisk", text = "step_grisk", flag = "key", where = { room = "plus:saltwind_isles", x = 200, z = -244 } },
    { id = "cast", text = "step_cast", flag = "done", where = { room = "plus:saltwind_isles", x = 176, z = -70 } },
  },
  -- the people and the fire, added to the Isles (LegendKeys.roomAdd; the room file keeps its own lists)
  roomAdds = {
    { room = "plus:saltwind_isles",
      npcs = {
        { id = "lq06k_sorrel", char = 49, x = 176, y = 6, z = -70, f = 20, talk = "lq06k.talk_sorrel", name = "lq06k.sorrel_name", when = { flag = "e5.done" } },
        { id = "lq06k_grisk", char = 29, x = 200, y = 6, z = -244, f = 0, --[[ (at the jetty's end, well past the cooled grate: its A look would take the press) ]] talk = "lq06k.talk_grisk", name = "lq06k.grisk_name",
          when = { all = { { flag = "e5.done" }, { flag = "lq06k.cast_scene", is = false } } } }, -- (he holds the jetty from E5's end)
      },
      obstacles = {
        -- TYPE PUZZLE WATER: the tar barrels GRISK fired across the jetty (TypePuzzle fire_wall; the RANGERS' loan if no WATER type)
        { id = "lq06k_fire", kind = "type", thing = "fire_wall", x = 200, y = 6, z = -206, f = 0, w = 30, flag = "lq06k.fire", look = "lq06k.fire_look",
          when = { flag = "e5.done" }, --[[ (HmObstacles builds a room's obstacles on entry: the fire burns from E5's end, not from the ask) ]] uxHint = { icon = "hand" } },
      },
      props = PROPS,
    },
  },
  scripts = {
    -- NET-MENDER SORREL (the raiders' old camp): the booms; later THE BOOMS CAST OFF
    talk_sorrel = function(p)
      p.speaker("sorrel")
      if p.flag("done") then p.say("sorrel_after"); return end
      if not p.flag("met") then p.setFlag("met") end
      if not p.flag("asked") then
        play(p, "ask_scene", {
          { on = "lq06k_sorrel", frame = "two", with = "player", from = 20, who = "sorrel", say = "sorrel_booms" },
          { on = "k12_boom_s01", frame = "wide", dist = 420, elev = 22, from = 200, secs = 1.8, who = "sorrel", say = "sorrel_floats" },
          { on = "lq06k_grisk", frame = "medium", elev = 24, from = 10, secs = 1.6, who = "sorrel", say = "sorrel_grisk" }, -- GRISK at the jetty's end, the burning barrels before him
          { on = "player", frame = "two", with = "rui", secs = 1.2, who = "rui", say = "rui_ask" },
        }, { title = "lq06k.title" })
        p.setFlag("asked")
        if p.quest() ~= "active" then p.setQuest("active") end
        return
      end
      if not p.flag("key") then p.say(p.flag("fire") and "sorrel_wait_grisk" or "sorrel_wait_fire"); return end
      -- THE BOOMS CAST OFF: the key turns in the chain's lock; the floats slip away on the tide
      sound(p, 0x47)
      play(p, "cast_scene", {
        { on = "lq06k_sorrel", frame = "two", with = "player", from = 20, who = "sorrel", say = "sorrel_key" },
        { on = { x = 300, y = 4, z = -500 }, frame = "wide", dist = 560, elev = 24, from = 190, secs = 2.2, shake = 0.3, say = "booms_slip" },
        { on = "player", frame = "two", with = "rui", secs = 1.2, who = "rui", say = "rui_cast" },
      }, { title = "lq06k.title_cast" })
      p.setFlag("done")
      p.giveItem(2, 5)    -- ULTRA BALL x5
      p.giveItem(19, 1)   -- FULL RESTORE
      if p.quest() ~= "done" then p.setQuest("done") end
      p.speaker(nil); p.say("lq06k_done")
    end,
    -- BOOM WARDEN GRISK at the jetty's end: + Shadow TENTACRUEL; the BOOM KEY
    talk_grisk = function(p)
      p.speaker("grisk")
      if p.flag("key") then p.say("grisk_after"); return end
      if not (p.flag("fire") and p.flag("asked")) then p.say("grisk_shout"); return end
      play(p, "key_scene", {
        { on = "lq06k_grisk", frame = "medium", from = 10, who = "grisk", say = "grisk_intro" },
        { on = "k12_grisk_skiff", frame = "two", with = "lq06k_grisk", from = 300, secs = 1.4, who = "grisk", say = "grisk_skiff" },
      })
      p.speaker("grisk")
      local r = p.trainer("grisk")
      if r ~= "won" then return end
      p.setFlag("beat_grisk")
      p.speaker("grisk")
      p.say(p.flag("shadow.snag_sh156") and "grisk_beaten" or "grisk_beaten_ko")
      p.speaker(nil)
      p.setFlag("key")
      sound(p, 0x3CA)
      p.say("got_key")
    end,
  },
}
