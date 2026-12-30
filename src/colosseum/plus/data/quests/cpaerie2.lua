-- COLOSSEUM+ CPLUS-AERIE2-1 (cpaerie2, user 2026-12-26: "make the new ship a location they have to go to accessible via a
-- location in the ice route to a town or laboratory that is highly polished detailed etc, where they get items and tips on
-- where each legendary is"). MAIN QUEST "The Aerie II" (docs/colosseum/COLOSSEUM_PLUS.md 8 "cpaerie2").
-- THE AERIE II is the backers' hunter carrier of the post-credits montage (plus/intro/CpcShots "manifest" / "aerie2"): it
-- carried the sixteen legendaries and shipped each to its buyer - the villains of LQ01-LQ16. Its crew ran when the AERIE's
-- records went public; the ship rides at anchor over THE NORTHREACH's GREAT GLACIER (the cold kept the pods stable). The
-- Rangers hold its RESEARCH DECK with the ship's own scientists - a LABORATORY hub (not a town: a flying carrier moored on
-- cables has no streets; its research deck is where the capture records - the "where is each legendary" - actually live).
-- THE WAY IN: THE BOARDING TETHER at the FROSTLINE ROAD's end (R15 in the ice road's own numbering; plus:ice_road, road units:
-- 520 u east of the road at z 16450, clear of the glacier's face): the ship, its mooring lines and the lift stand there as
-- this quest's roadMark decor; the lift is the door into plus:aerie2_hold. It opens AFTER THE POST-CREDITS SCENE
-- (cpcred1.seen; old saves past the credits from before the scene existed: the credits flag).
-- Order: (the credits -> the montage) -> mail from RANGER HILDE -> R15 north (ice quest's road, opened by HILDE at Agate) -> the
-- tether -> THE CARGO HOLD (VASK, RHEA, HOLD MASTER BRISK) -> THE RESEARCH DECK (DR. ISCA: the MANIFEST key item + the deck
-- stores; the 16 record terminals = one tip per legendary from the real quest gates; quartermaster, medic, PC).
-- No legendary quest's order or gate changes: the terminals only READ their flags.
local OPEN = { any = { { flag = "cpcred1.seen" }, { credits = true } } }
local function scene(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag then if p.flag(flag) then return false end; p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  p.speaker(nil)
  return true
end
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
-- the sixteen manifest entries: species name, its legendary quest, the villain who bought it (the terminal order = the
-- montage's order); the tip / need lines are text keys tip_<id> / need_<id>
local LIST = {
  { "groudon", "lq04", "DR. KESSIT" }, { "kyogre", "lq05", "CAPTAIN ONDRA" }, { "latias", "lq06", "HASK" }, { "latios", "lq07", "RELL" },
  { "lugia", "lq08", "CAPTAIN MORROW" }, { "articuno", "lq01", "ADMIN HALVARD" }, { "zapdos", "lq02", "LIESEL" }, { "moltres", "lq03", "KILNER" },
  { "regirock", "lq10", "CRAG" }, { "regice", "lq11", "RIME" }, { "registeel", "lq12", "VOSSLER" }, { "rayquaza", "lq09", "SKELL" },
  { "jirachi", "lq13", "VESK" }, { "deoxys", "lq14", "MARRICK" }, { "celebi", "lq15", "FENN" }, { "hooh", "lq16", "CINDER" },
}
local NAMES = { groudon = "GROUDON", kyogre = "KYOGRE", latias = "LATIAS", latios = "LATIOS", lugia = "LUGIA", articuno = "ARTICUNO",
  zapdos = "ZAPDOS", moltres = "MOLTRES", regirock = "REGIROCK", regice = "REGICE", registeel = "REGISTEEL", rayquaza = "RAYQUAZA",
  jirachi = "JIRACHI", deoxys = "DEOXYS", celebi = "CELEBI", hooh = "HO-OH" }
-- the state of one entry from the legendary quest's own flags (read only): done / the trail open (asked, its key, or the
-- key quest under way) / not yet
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
-- cpaerie2b: the SHIP SHOTS. On a road SceneCam takes a point's height as `h` over the ground (its `y` is dropped: r11's
-- y = 150 aimed at the snow + 12, and the wide eye sat inside the belly). The hull's centre is the mooring point (road 520,
-- 16450), its rim 115 u up; the eye stands on the rider's side (the bearing from the hull to Wes), low and looking up, so the
-- whole hull reads against the sky.
local SHIP = { x = 520, z = 16450, h = 112, road = true, r = 240, id = "a2_ship" }
local LIFT = { x = 520, z = 16450, h = 26, road = true, id = "a2_lift_pt" }
local STATION = { x = 560, z = 15990, h = 30, road = true, id = "a2_station_pt" }
local function bearing(p)
  local ok, sx, _, sz = pcall(function() return p.sceneSubject(SHIP) end)
  local ok2, px, _, pz = pcall(function() return p.sceneSubject("player") end)
  if ok and ok2 and sx and px then return math.deg(math.atan2(px - sx, pz - sz)) end
  return 0
end
local scripts = {
  -- cpaerie2b: THE REVEAL on the way north (a walk-in / ride-in strip across the road ~600 u short of the tether): the moored
  -- hull side-on against the sky, a slow push in, then down the cable to the lift and across to RIMEWATCH STATION
  reveal = function(p)
    if p.flag("reveal_scene") then return end
    local b = bearing(p)
    scene(p, "reveal_scene", {
      { on = SHIP, frame = "wide", from = b + 18, elev = -4, dist = 760, fixed = true, secs = 0, hold = 1.0, say = "reveal_1" },
      { on = SHIP, frame = "wide", from = b - 22, elev = 5, dist = 560, fixed = true, push = 0.72, secs = 3.2, say = "reveal_2" },
      -- (r l2: one pan lift -> station ended over the station's roof) down the cable to the lift, then the station front-on
      { on = LIFT, frame = "medium", from = b, elev = 10, dist = 300, fixed = true, secs = 2.2, hold = 0.5 },
      { on = STATION, frame = "wide", from = b - 8, elev = 12, dist = 440, fixed = true, secs = 2.4, say = "reveal_3" },
    }, { skip = true })
    if not p.flag("ship_scene") then p.setFlag("ship_scene") end   -- (LIO's own look-up is the same view: not twice)
  end,
  -- the road's lift (before the scene / credits: the closed line; walk-in box at the lift, A-free contact event)
  tether_closed = function(p)
    if p.flag("cpcred1.seen") or p.discFlag(1144) then return end
    p.speaker(nil); p.say("tether_closed")
  end,
  talk_lio = function(p)
    p.speaker("lio")
    if not p.flag("at_tether") then p.setFlag("at_tether") end
    if not p.flag("asked") then p.setFlag("asked") end
    if p.quest() ~= "active" and p.quest() ~= "done" then p.setQuest("active") end
    -- (harness r5: the field / road camera never lifts far enough to show the hull - the first talk plays a SceneCam
    -- look up at the moored ship: the hull from below, the cable down to the lift, LIO)
    if not p.flag("ship_scene") then
      local b = bearing(p)   -- cpaerie2b: h, not y (see SHIP); the eye on Wes's side, low, the hull against the sky
      scene(p, "ship_scene", {
        { on = SHIP, frame = "wide", from = b + 15, elev = -3, dist = 720, fixed = true, secs = 2.2, who = "lio", say = "lio_line" },
        { on = LIFT, frame = "medium", from = b, elev = 10, dist = 220, fixed = true, secs = 1.4, pan = "a2_lio" },
      }, { skip = true })
      return
    end
    p.say("lio_line")
  end,
  -- the hold's arrival: a SceneCam scene (the empty cradles, the rearguard, the hold master at the deck hatch)
  hold_in = function(p)
    if not p.flag("asked") then p.setFlag("asked") end
    if not p.flag("at_tether") then p.setFlag("at_tether") end
    if not p.flag("boarded") then p.setFlag("boarded") end
    if p.quest() ~= "active" and p.quest() ~= "done" then p.setQuest("active") end
    scene(p, "hold_scene", {
      { on = { "a2_cradle1", "a2_cradle4" }, frame = "wide", secs = 2.0, say = "hold_arrive" },
      { on = { "a2_cradle6", "a2_cradle7" }, frame = "medium", say = "hold_cradles" },
      { on = "a2_brisk", frame = "medium", secs = 1.4, say = "hold_boss" },
    }, { skip = true })
  end,
  talk_brisk = function(p)
    p.speaker("brisk")
    if p.flag("beat_brisk") then p.say("brisk_after"); return end
    p.say("brisk_intro")
    local r = p.trainer("cpaerie2.brisk")
    if r ~= "won" then return end
    p.setFlag("beat_brisk")
    p.speaker("brisk"); p.say("brisk_beaten")
    sound(p, 0x41)
  end,
  door_locked = function(p)
    if p.flag("beat_brisk") then return end
    p.speaker(nil); p.say("hold_door_locked")
  end,
  -- the deck's arrival
  deck_in = function(p)
    scene(p, "deck_scene", {
      { on = "a2_holo", frame = "high", secs = 2.0, say = "deck_arrive" },
      { on = { "a2_term1", "a2_term8" }, frame = "wide", secs = 1.6 },
      { on = "a2_isca", frame = "medium", secs = 1.2 },
    }, { skip = true })
  end,
  -- DR. ISCA (her talk is cpaerie2k.talk_isca: the MANIFEST key item is that quest's flag - a quest sets only its own
  -- flags); this quest closes through the walk-in box round her desk once the MANIFEST is in the bag
  deck_done = function(p)
    if p.flag("done") or not p.flag("cpaerie2k.key") then return end
    p.setFlag("done"); if p.quest() ~= "done" then p.setQuest("done") end
  end,
  talk_oren = function(p)
    p.speaker("oren")
    if p.flag("oren_gift") then p.say("oren_after"); return end
    p.say("oren_hello")
    p.speaker(nil)
    if p.giveItem(2, 10) then p.setFlag("oren_gift") end   -- ULTRA BALL x10 (the backers' field kit)
    p.speaker("oren"); p.say("oren_after")
  end,
  talk_sora = function(p)
    p.speaker("sora"); p.say("sora_hello")
    if p.mart then p.mart(8) end
    p.speaker("sora"); p.say("sora_bye")
  end,
  talk_ansel = function(p)
    p.speaker("ansel"); p.say("medic_hello")
    if p.yesno("medic_rest") then p.heal(); p.say("medic_done") end
    if p.pc and p.yesno("medic_pc") then p.pc() end
  end,
  cradle_look = function(p) p.speaker(nil); p.say("hold_cradle_look") end,
  talk_tamsin = function(p) p.speaker("tamsin"); p.say("tamsin_line") end,
  talk_pell = function(p) p.speaker("pell"); p.say("pell_line") end,
  talk_kit = function(p) p.speaker("kit"); p.say("kit_line") end,
  holo = function(p)
    p.speaker(nil)
    p.say("holo_look", { n = recovered(p) })
  end,
}
-- one script per record terminal: tip_1 .. tip_16
for i, e in ipairs(LIST) do
  local id, lq, who = e[1], e[2], e[3]
  scripts["term_" .. i] = function(p)
    p.speaker(nil)
    p.say("term_head", { i = i, name = NAMES[id] })
    p.say("tip_" .. id)
    local st = state(p, lq)
    if st == "done" then p.say("st_done", { who = who })
    elseif st == "open" then p.say("st_open")
    else p.say({ "st_locked", "need_" .. id }) end
    if not p.flag("read_" .. i) then p.setFlag("read_" .. i) end
  end
end
local flags = { "asked", "at_tether", "boarded", "hold_scene", "beat_brisk", "deck_scene", "met_isca", "oren_gift", "done", "ship_scene",
  "reveal_scene" }   -- cpaerie2b
for i = 1, #LIST do flags[#flags + 1] = "read_" .. i end
return {
  kind = "quest",
  id = "cpaerie2",
  title = "The Aerie II",
  type = "main",
  chapter = "W",
  offer = OPEN,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  martApi = true,           -- p.mart / p.pc for the quartermaster and the medic (assets/Buildings wraps this quest's scripts)
  where = { room = "plus:ice_road", x = 520, z = 16450, label = "cpaerie2.where" },
  flags = flags,
  speakers = {
    lio = { name = "lio_name", npc = "a2_lio" }, brisk = { name = "brisk_name", npc = "a2_brisk" },
    oren = { name = "oren_name", npc = "a2_oren" }, sora = { name = "sora_name", npc = "a2_sora" }, ansel = { name = "medic_name", npc = "a2_ansel" },
    tamsin = { name = "tamsin_name", npc = "a2_tamsin" }, pell = { name = "pell_name", npc = "a2_pell" }, kit = { name = "kit_name", npc = "a2_kit" },
  },
  mails = {
    { id = "aerie2", from = "hilde_name", subject = "mail_subject", body = "mail_body", when = OPEN },
  },
  steps = {
    { id = "north", text = "step_north", flag = "at_tether", where = { room = "plus:ice_road", x = 520, z = 16450 } },
    { id = "board", text = "step_board", flag = "boarded", where = { room = "plus:ice_road", x = 520, z = 16450 } },
    { id = "hold", text = "step_hold", flag = "beat_brisk", where = { room = "plus:aerie2_hold", x = -30, z = -132 } }, -- cpmap5: at BRISK (was behind the locked door)
    { id = "deck", text = "step_deck", flag = "done", where = { room = "plus:aerie2_deck", x = 60, z = -60 } },
  },
  -- THE BOARDING TETHER on the ice road (legends/LegendRoad; road units, z north; LegendEntries reserves
  -- "cpaerie2:to_aerie2_hold" on plus:ice_road after camp1's): the ship moored over the snow east of the road's end, its
  -- four mooring lines on ice bollards, the lift under the belly hatch = the door. The ranger post beside it.
  roadMark = {
    room = "plus:ice_road", door = "to_aerie2_hold", open = OPEN,
    -- (harness r2: with the lift at x 1300 / z 16900 the hull hung right over the road's end - from the road it read as a
    -- dark ceiling. Now the lift stands 520 u east of the road at z 16450 (r4: at 820 the hull was out of the road
    -- camera's frame) - riding north the ship shows on the right, its mooring lines and the cable down to the lift.)
    newDoor = { x = 520, y = 0, z = 16450, r = 16, h = 4000, to = { room = "plus:aerie2_hold", entry = 1 } },
    newEntry = { at = { 460, 0, 16400, 270 }, backDoor = { room = "plus:aerie2_hold", door = "to_ice_road" } },
    stop = { id = "aerie2_tether", title = "THE BOARDING TETHER" },
    decor = {
      { "aerie2.ship", 520, 16450, 0, 1.0 }, { "aerie2.ship_det", 520, 16450, 0, 1.0 }, { "aerie2.lift", 520, 16450, 0, 1.0 },
      { "glasslab.tent", 400, 16310, 60, 1.0 }, { "original.campfire", 440, 16250, 0, 1.0 }, { "outskirt.crate_weathered_b", 370, 16380, 20, 1.0 },
      { "original3.lantern_post", 480, 16350, 0, 1.0 }, { "original3.lantern_post", 560, 16350, 0, 1.0 }, { "cipher_lab.steel_cylinders", 640, 16370, 300, 0.9 },
    },
    trigger = { id = "a2_tether_closed", x = 520, z = 16420, w = 30, d = 14, script = "cpaerie2.tether_closed" },
  },
  roadAdds = {
    room = "plus:ice_road",
    obstacles = { { id = "a2_sign_tether", kind = "sign", x = 440, y = 0, z = 16340, f = 200, look = "cpaerie2.sign_tether", piece = "original3.signpost_old" } },
    npcs = { { id = "a2_lio", char = 19, x = 590, y = 0, z = 16340, f = 200, talk = "cpaerie2.talk_lio", name = "cpaerie2.lio_name", when = OPEN } },
    -- cpaerie2b: the reveal strip across the road ~600 u short of the tether (on foot or on the bike: a scene stops it)
    triggers = { { id = "a2_reveal", x = 150, y = 0, z = 15820, w = 260, d = 30, script = "cpaerie2.reveal", walkIn = true,
      when = { all = { OPEN, { flag = "cpaerie2.reveal_scene", is = false } } } } },
  },
  scripts = scripts,
}
