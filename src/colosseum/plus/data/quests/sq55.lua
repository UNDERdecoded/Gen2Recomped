-- COLOSSEUM+ POSTGAME round 7: side quest SQ55 "Glass Shards" (INV, chapter E14; COLOSSEUM_PLUS.md 4 - "desert, Labyrinth
-- map"). Offered after E14 (`e14.done`): with MEWTWO gone from the Glass Labyrinth, GLASSWRIGHT TEO (a Pyrite glassblower who
-- came out for the storm glass) has set up her bench at the GLASS FLATS' track. Some of the storm's glass SINGS when the wind
-- crosses it - four shards ring at a pitch she has never heard, and she thinks they remember the place they were struck in.
--   TEO (the flats' south track) -> four SINGING SHARDS (walk-up glints, uxHint clue; any order): the SHARD FIELD under the
--   storm and the west scar (the flats), the FULGURITE GROVE and the east overlook (the SCORCH WASH, SQ56's room) -> TEO lays
--   them on her bench: they ring together and their echo charts the labyrinth (a scene) -> the LABYRINTH MAP (a key item,
--   + row 0x7E78, legends/LegendKeys' row pattern) + STAR PIECE x2.
-- The flats' room file (RAYQUAZA's) is not edited: TEO, her bench and the two flats shards are joined here (roomAdds); the
-- wash's two shards are in rooms/sq56_wash.lua.
local OFFER = { all = { { flag = "e14.done" }, { credits = true } } } -- cpcred1: E14 moved before the credits; this side quest stays post-game
local function scene(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag and p.flag(flag) then return false end
  if flag then p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  p.speaker(nil)
  return true
end
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
local function count(p) local n = 0; for k = 1, 4 do if p.flag("s" .. k) then n = n + 1 end end; return n end
local function shard(p, k)
  p.speaker(nil)
  if not p.flag("asked") or p.flag("done") then p.say("shard_plain"); return end
  if p.flag("s" .. k) then p.say("shard_taken"); return end
  p.lock(); for i = 1, k do sound(p, 0x47); p.wait(0.4) end; p.unlock()
  p.say("shard_" .. k)
  p.setFlag("s" .. k)
  local n = count(p)
  p.say(n < 4 and "shard_count" or "shard_all", { n = n })
  if n == 4 then p.speaker("rui"); p.say("rui_all"); p.speaker(nil) end
end
return {
  kind = "quest",
  id = "sq55",
  title = "Glass Shards",
  type = "side",
  chapter = "E14",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:e14_flats", x = -70, z = 330, label = "sq55.where" },
  giver = "teo",
  flags = { "asked", "s1", "s2", "s3", "s4", "rang", "key", "done" },
  speakers = {
    rui = { name = "rui_name" },
    teo = { name = "teo_name", npc = "sq55_teo" },
  },
  legendKey = { item = "labyrinth_map", row = 0x7E78, quest = "sq55", keep = {} },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:e14_flats", x = -70, z = 330 }, npc = "sq55_teo" },
    { id = "s1", text = "step_s1", flag = "s1", where = { room = "plus:e14_flats", x = -250, z = -236 } },
    { id = "s2", text = "step_s2", flag = "s2", where = { room = "plus:e14_flats", x = -160, z = 190 } },
    { id = "s3", text = "step_s3", flag = "s3", where = { room = "plus:sq56_wash", x = 176, z = 112 } },
    { id = "s4", text = "step_s4", flag = "s4", where = { room = "plus:sq56_wash", x = 186, z = -290 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:e14_flats", x = -70, z = 330 }, npc = "sq55_teo" },
  },
  roomAdds = {
    { room = "plus:e14_flats",
      npcs = { { id = "sq55_teo", char = 75, x = -70, y = 0, z = 330, f = 90, talk = "sq55.talk_teo", name = "sq55.teo_name", when = OFFER } },
      props = {
        { id = "sq55_bench", piece = "original3.workbench", x = -100, y = 0, z = 312, f = 90, scale = 0.8, when = OFFER },
        { id = "sq55_bench_glass", piece = "glasslab.shards", x = -102, y = 0, z = 340, f = 40, scale = 0.6, solid = false, when = OFFER },
        { id = "sq55_lamp", piece = "lights.glass_lamp", x = -96, y = 0, z = 290, f = 0, solid = false, when = OFFER },
        { id = "sq55_crates", piece = "glasslab.crates", x = -122, y = 0, z = 330, f = 90, scale = 0.6, when = OFFER },
        -- the two singing shards on the flats (a glint of their own by the struck glass; the triggers' `when` is read on entry,
        -- so they stand from E14's end and the script says "plain glass" until TEO has asked); the glass lies just NORTH of
        -- the A spot (a prop on the approach side is what A faces first - ux/ObjectPrompts takes the actor before the trigger)
        { id = "sq55_shard1", piece = "glasslab.shards", x = -250, y = 0, z = -250, f = 200, scale = 0.6, solid = false, when = OFFER },
        { id = "sq55_shard2", piece = "glasslab.shards", x = -160, y = 0, z = 176, f = 20, scale = 0.6, solid = false, when = OFFER },
      },
      triggers = {
        { id = "sq55_shard1_at", x = -250, y = 0, z = -236, w = 12, d = 10, script = "sq55.shard1", when = OFFER, uxHint = { icon = "clue", spent = { flag = "sq55.s1" } } },
        { id = "sq55_shard2_at", x = -160, y = 0, z = 190, w = 12, d = 10, script = "sq55.shard2", when = OFFER, uxHint = { icon = "clue", spent = { flag = "sq55.s2" } } },
      },
    },
  },
  scripts = {
    talk_teo = function(p)
      p.speaker("teo")
      if p.flag("done") then p.say("teo_after"); return end
      if not p.flag("asked") then
        for _, l in ipairs({ "teo_1", "teo_2", "teo_3", "teo_4" }) do p.say(l) end
        p.setFlag("asked"); p.setQuest("active")
        return
      end
      local n = count(p)
      if n < 4 then p.say("teo_wait", { n = n }); return end
      p.say("teo_back_1")
      -- THE FOUR SHARDS RING TOGETHER on her bench: the chord, the echo, the map drawn from it (the chapter's ending beat)
      p.lock(); for i = 1, 4 do sound(p, 0x47); p.wait(0.35) end; p.unlock()
      sound(p, 0x3CA)
      scene(p, "sq55.rang", {
        { on = { "sq55_teo", "sq55_bench" }, frame = "two", from = 20, elev = 16, secs = 0, say = "ring_1" },
        { on = "sq55_bench", frame = "close", from = 40, elev = 24, secs = 1.2, say = "ring_2", shake = 0.25 },
        { on = "e14_gate_arch", frame = "wide", from = 0, elev = 20, secs = 2.2, say = "ring_3" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_ring", who = "rui" },
        { on = "sq55_teo", frame = "medium", from = 30, elev = 12, secs = 1.0, say = "teo_back_2", who = "teo" },
      }, { title = "sq55.scene_title" })
      p.speaker("teo")
      p.say("teo_map")
      p.setFlag("key")
      p.giveItem(109, 2) -- STAR PIECE
      p.setFlag("done"); p.setQuest("done")
      p.say("teo_keep")
    end,
    shard1 = function(p) shard(p, 1) end,
    shard2 = function(p) shard(p, 2) end,
    shard3 = function(p) shard(p, 3) end,
    shard4 = function(p) shard(p, 4) end,
  },
}
