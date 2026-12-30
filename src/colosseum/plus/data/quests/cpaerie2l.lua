-- COLOSSEUM+ CPLUS-AERIE2-2 (cpaerie2b, user 2026-12-26: "Make sure we're actually showing the ship and a lab that's next to it
-- both enterable with polished rooms inside and enemies to fight"). SIDE QUEST "Rimewatch Station" (docs/colosseum/
-- COLOSSEUM_PLUS.md 8 "cpaerie2").
-- RIMEWATCH STATION is the backers' TRACKING DIVISION's ground laboratory at THE BOARDING TETHER (the Frostline Road's end,
-- plus:ice_road, road units: its door at x 560 z 15990, 460 u south of the moored AERIE II's centre; its power line runs up to
-- the hull). Its trackers found the sixteen legendaries the ship carried; its garrison is still wiping them. Three rooms:
--   plus:aerie2_lab_hall  THE SECURITY HALL (checkpoint, lockers, servers; guards TOVE, MARL)
--   plus:aerie2_lab_main  THE TRACKING LAB (the TRACKING BOARD, the holo table, SIXTEEN TRACKING CONSOLES = one tip per
--                         legendary, the same live status as the ship's record terminals; researchers ILEANA, BROM - they
--                         hold the wing's codes)
--   plus:aerie2_lab_wing  THE CONTAINMENT WING (test tanks, server stacks; DIRECTOR KAEL, the boss: a MASTER BALL)
-- The split (cpaerie2b): the TIPS live in the station (the trackers' own data; the ship's deck keeps its manifest record
-- terminals as the copy - DR. ISCA points here); DR. ISCA, the quartermaster's mart and the medic (rest + PC) stay on the
-- ship's deck, the safe Ranger-held hub; the station is hostile ground (fights, finds, the boss).
-- Opens with THE AERIE II (cpcred1.seen; old saves past the credits: the credits flag). No legendary quest's order or gate
-- changes: the consoles only READ their flags.
local OPEN = { any = { { flag = "cpcred1.seen" }, { credits = true } } }
local WING = { all = { { flag = "cpaerie2l.beat_ileana" }, { flag = "cpaerie2l.beat_brom" } } }
local function scene(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag then if p.flag(flag) then return false end; p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  p.speaker(nil)
  return true
end
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
-- the sixteen (the same order / villains as quests/cpaerie2.lua's terminals; the tip / need lines are cpaerie2's)
local LIST = {
  { "groudon", "lq04", "DR. KESSIT" }, { "kyogre", "lq05", "CAPTAIN ONDRA" }, { "latias", "lq06", "HASK" }, { "latios", "lq07", "RELL" },
  { "lugia", "lq08", "CAPTAIN MORROW" }, { "articuno", "lq01", "ADMIN HALVARD" }, { "zapdos", "lq02", "LIESEL" }, { "moltres", "lq03", "KILNER" },
  { "regirock", "lq10", "CRAG" }, { "regice", "lq11", "RIME" }, { "registeel", "lq12", "VOSSLER" }, { "rayquaza", "lq09", "SKELL" },
  { "jirachi", "lq13", "VESK" }, { "deoxys", "lq14", "MARRICK" }, { "celebi", "lq15", "FENN" }, { "hooh", "lq16", "CINDER" },
}
local NAMES = { groudon = "GROUDON", kyogre = "KYOGRE", latias = "LATIAS", latios = "LATIOS", lugia = "LUGIA", articuno = "ARTICUNO",
  zapdos = "ZAPDOS", moltres = "MOLTRES", regirock = "REGIROCK", regice = "REGICE", registeel = "REGISTEEL", rayquaza = "RAYQUAZA",
  jirachi = "JIRACHI", deoxys = "DEOXYS", celebi = "CELEBI", hooh = "HO-OH" }
local function state(p, lq)
  if p.flag(lq .. ".done") or p.flag(lq .. ".snagged") then return "done" end
  if p.flag(lq .. ".asked") or p.flag(lq .. "k.key") or p.flag(lq .. "k.asked") or p.flag(lq .. "k.done") then return "open" end
  return "locked"
end
local function recovered(p)
  local n = 0
  for _, e in ipairs(LIST) do if state(p, e[2]) == "done" then n = n + 1 end end
  return n
end
local function entered(p)
  if not p.flag("entered") then p.setFlag("entered") end
  if p.quest() ~= "active" and p.quest() ~= "done" then p.setQuest("active") end
end
local scripts = {
  -- the station's door before THE AERIE II opens (walk-in box at the portal)
  station_closed = function(p)
    if p.flag("cpcred1.seen") or p.discFlag(1144) then return end
    p.speaker(nil); p.say("cpaerie2.tether_closed")
  end,
  -- THE SECURITY HALL's arrival (SceneCam: the checkpoint, the guards, the lab door)
  hall_in = function(p)
    entered(p)
    scene(p, "hall_scene", {
      { on = { "l2_desk", "l2_gate2" }, frame = "wide", from = 0, secs = 2.0, say = "hall_1" },
      { on = "l2_tove", frame = "medium", from = 30, secs = 1.3 },
      { on = { "l2_tank1", "l2_tank2" }, frame = "medium", from = 0, secs = 1.4, say = "hall_2" },
    }, { skip = true })
  end,
  desk_look = function(p) p.speaker(nil); p.say("desk_look") end,
  locker_look = function(p) p.speaker(nil); p.say("locker_look") end,
  -- THE TRACKING LAB
  main_in = function(p)
    entered(p)
    scene(p, "main_scene", {
      { on = "l2_board", frame = "medium", from = 0, elev = 14, secs = 2.2, say = "lab_1" },
      { on = { "l2_track1", "l2_track9" }, frame = "wide", from = 0, secs = 1.6, say = "lab_2" },
      { on = "l2_ileana", frame = "medium", from = 20, secs = 1.2 },
    }, { skip = true })
  end,
  board_look = function(p) p.speaker(nil); p.say("board_look", { n = recovered(p) }) end,
  holo_look = function(p) p.speaker(nil); p.say("holo_look") end,
  wing_locked = function(p)
    if p.flag("beat_ileana") and p.flag("beat_brom") then return end
    p.speaker(nil); p.say("wing_locked")
  end,
  -- THE CONTAINMENT WING
  wing_in = function(p)
    entered(p)
    scene(p, "wing_scene", {
      { on = { "l2_tank3", "l2_tank6" }, frame = "wide", from = 0, secs = 2.0, say = "wing_1" },
      { on = "l2_kael", frame = "medium", from = 0, secs = 1.4, push = 0.7, say = "wing_2" },
    }, { skip = true })
  end,
  tank_look = function(p) p.speaker(nil); p.say("tank_look") end,
  server_look = function(p) p.speaker(nil); p.say("server_look") end,
  talk_kael = function(p)
    p.speaker("kael")
    if p.flag("beat_kael") then p.say("kael_after"); return end
    p.say("kael_intro")
    local r = p.trainer("cpaerie2l.kael")
    if r ~= "won" then return end
    p.setFlag("beat_kael")
    p.speaker("kael"); p.say("kael_beaten")
    sound(p, 0x41)
    if not p.flag("kael_gift") then
      p.speaker(nil); p.say("kael_gift")
      if p.giveItem(1, 1) then p.setFlag("kael_gift") end   -- MASTER BALL (the prototype the trackers served)
    end
    p.say("kael_done")
    if not p.flag("done") then p.setFlag("done") end
    if p.quest() ~= "done" then p.setQuest("done") end
  end,
}
-- one script per TRACKING CONSOLE: track_1 .. track_16 (the tip + what stands in the way + the live status)
for i, e in ipairs(LIST) do
  local id, lq, who = e[1], e[2], e[3]
  scripts["track_" .. i] = function(p)
    p.speaker(nil)
    p.say("track_head", { i = i, name = NAMES[id] })
    p.say("cpaerie2.tip_" .. id)
    local st = state(p, lq)
    if st == "done" then p.say("cpaerie2.st_done", { who = who })
    elseif st == "open" then p.say("cpaerie2.st_open")
    else p.say({ "cpaerie2.st_locked", "cpaerie2.need_" .. id }) end
    if not p.flag("track_" .. i) then p.setFlag("track_" .. i) end
  end
end
local flags = { "entered", "hall_scene", "main_scene", "wing_scene", "beat_kael", "kael_gift", "done" }
for i = 1, #LIST do flags[#flags + 1] = "track_" .. i end
return {
  kind = "quest",
  id = "cpaerie2l",
  title = "Rimewatch Station",
  type = "side",
  offer = OPEN,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:ice_road", x = 560, z = 15990, label = "cpaerie2l.where" },
  flags = flags,
  speakers = { kael = { name = "kael_name", npc = "l2_kael" } },
  steps = {
    { id = "enter", text = "step_enter", flag = "entered", where = { room = "plus:ice_road", x = 560, z = 15990 } },
    { id = "lab", text = "step_lab", flag = "main_scene", where = { room = "plus:aerie2_lab_hall", x = 0, z = -200 } },
    { id = "kael", text = "step_kael", flag = "beat_kael", where = { room = "plus:aerie2_lab_wing", x = 0, z = -190 } },
  },
  -- RIMEWATCH STATION on the ice road (legends/LegendRoad; road units, z north; LegendEntries reserves
  -- "cpaerie2l:to_aerie2_lab" after cpaerie2's): the station south of the moored ship, its portal to the road's riders (f 0);
  -- the station's collision = hidden BLOCKERS inside its walls (road decor collides as one circle at a piece's origin - the
  -- station's origin is its door, kept walkable by LegendRoad's walk lane)
  roadMark = {
    room = "plus:ice_road", door = "to_aerie2_lab", open = OPEN,
    newDoor = { x = 560, y = 0, z = 15984, r = 14, h = 4000, to = { room = "plus:aerie2_lab_hall", entry = 1 } },
    newEntry = { at = { 560, 0, 15950, 180 }, backDoor = { room = "plus:aerie2_lab_hall", door = "to_ice_road" } },
    decor = {
      -- (r l2: at facing 0 the road frame turned the station round - its portal faced the ship and its back wall the road;
      -- facing 180 puts the portal to the riders and the block north of it)
      { "aerie2b.station", 560, 15990, 180, 1.0 }, { "aerie2b.station_det", 560, 15990, 180, 1.0 },
      -- the blockers (x, z = the station's own x / y + its origin): the main block, the west wing, the east annexe
      { "aerie2b.blocker", 524, 16041, 0, 1.0 }, { "aerie2b.blocker", 560, 16041, 0, 1.0 }, { "aerie2b.blocker", 596, 16041, 0, 1.0 },
      { "aerie2b.blocker_s", 456, 16018, 0, 1.0 }, { "aerie2b.blocker_s", 456, 16054, 0, 1.0 },
      { "aerie2b.blocker_s", 659, 16030, 0, 1.0 }, { "aerie2b.blocker_s", 659, 16062, 0, 1.0 },
      { "original3.lantern_post", 520, 15950, 0, 1.0 }, { "original3.lantern_post", 600, 15950, 0, 1.0 },
      { "cipher_lab.metal_crates", 700, 15960, 340, 0.9 }, { "outskirt.crate_weathered_b", 420, 15960, 20, 1.0 },
    },
    trigger = { id = "l2_station_closed", x = 560, z = 15970, w = 24, d = 10, script = "cpaerie2l.station_closed" },
  },
  roadAdds = {
    room = "plus:ice_road",
    obstacles = { { id = "l2_sign_station", kind = "sign", x = 500, y = 0, z = 15930, f = 200, look = "cpaerie2l.sign_station", piece = "original3.signpost_old" } },
  },
  scripts = scripts,
}
