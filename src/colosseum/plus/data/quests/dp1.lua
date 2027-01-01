-- COLOSSEUM+ DEEP1 (user 2026-12-31: "Make underwater caves, ravines, etc to explore add intems to find, the fitting overworld pokemon and wild pokemon for the
-- areas, underwater whirlpools that have to be cleared to pass through, think of some more fitting things to add too"): side quest "The Unmapped Deep".
-- PELAGIA, who draws the sea's floor, stands on SALTWIND COVE's shore with five white spots on her chart: Wes sets a lamp stake in the middle of
-- each deep place. The places are open to anyone who can DIVE, asked or not; everything behind a whirlpool is extra except the ravine's floor.
-- Here too: the clams, chests, crates and shells of plus/deepsea/DeepSea, the diver COBB's trades, the timed swim's record board.
local DIVE = { flag = "hm.has_dive" }
local MARKS = { "rav", "coral", "glow", "vill", "cargo" }
local CLAMS = { c1 = { 107, 1 }, c2 = { 106, 2 }, c3 = { 106, 1 }, v1 = { 107, 1 }, s1 = { 106, 1 } }                            -- PEARLs and BIG PEARLs (as rooms/dp_*: deep.clams)
local CHESTS = { split = { 209, 1 }, shelf = { 305, 1 }, lamp = { 304, 1 }, hall = { 303, 1 }, captain = { 219, 1, "key" }, spring = { 220, 1 } } -- MYSTIC WATER, TM17 PROTECT, TM16 LIGHT SCREEN, TM15 HYPER BEAM, SHELL BELL (locked), SEA INCENSE
local CRATES = { { 106, 1 }, { 7, 3 }, "wild", { 21, 2 }, { 108, 2 }, "boot" }
local SHELLS = { "r1", "r2", "f1", "c1", "c2", "g1", "g2", "v1", "v2", "k1", "k2", "s1" }
local PRIZES = { { 3, 7, 5 }, { 6, 97, 1 }, { 9, 71, 1 }, { 12, 200, 1 } }  -- shells brought in all -> DIVE BALL x5, WATER STONE, PP MAX, LEFTOVERS
local TARGET = 360                                                                -- COBB's own best round through the rings (tenths of a second)
local flags = { "asked", "done", "trial", "key", "shade", "shade_rest", "lamp", "lamp_rest", "shy_out", "air_seen", "swim_prize", "cobb_met",
  "whirl_rav1", "whirl_rav2", "whirl_rav3", "whirl_hall", "whirl_spring" }
local steps = { { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:saltwind_cove" } } }
local WHERE = { rav = { room = "plus:dp_rav1" }, coral = { room = "plus:dp_coral" }, glow = { room = "plus:dp_glow" }, vill = { room = "plus:dp_vill" }, cargo = { room = "plus:dp_cargo" } }
local scripts = {}
for _, m in ipairs(MARKS) do
  flags[#flags + 1] = "m_" .. m
  steps[#steps + 1] = { id = m, text = "step_" .. m, flag = "m_" .. m, where = WHERE[m] }
  scripts["mark_" .. m] = function(p)
    if p.flag("m_" .. m) then return end
    p.speaker(nil)
    if not p.yesno("mark_ask") then return end
    p.setFlag("m_" .. m); p.say("mark_" .. m)
    local n = 0; for _, k in ipairs(MARKS) do if p.flag("m_" .. k) then n = n + 1 end end
    p.say(n == #MARKS and "mark_all" or "mark_count", { n = tostring(#MARKS - n) })
  end
end
steps[#steps + 1] = { id = "tell", text = "step_tell", flag = "done", where = { room = "plus:saltwind_cove" } }
for id, c in pairs(CLAMS) do
  flags[#flags + 1] = "clam_" .. id
  scripts["clam_" .. id] = function(p)
    if p.flag("clam_" .. id) then return end
    p.speaker(nil)
    if p.deepClam and p.deepClam(id) ~= "open" then p.say("clam_shut"); return end
    p.say("clam_open")
    if p.giveItem(c[1], c[2]) then p.setFlag("clam_" .. id) end
    if p.deepSnap then p.deepSnap(id) end
  end
end
for id, c in pairs(CHESTS) do
  flags[#flags + 1] = "chest_" .. id
  scripts["chest_" .. id] = function(p)
    if p.flag("chest_" .. id) then return end
    p.speaker(nil)
    if c[3] and not p.flag(c[3]) then p.say("chest_locked"); return end
    p.say(c[3] and "chest_key" or "chest_open")
    if p.giveItem(c[1], c[2]) then p.setFlag("chest_" .. id) end
  end
end
for i, c in ipairs(CRATES) do
  flags[#flags + 1] = "crate_" .. i
  scripts["crate_" .. i] = function(p)
    if p.flag("crate_" .. i) then return end
    p.speaker(nil)
    if not p.yesno("crate_ask") then return end
    if c == "wild" then p.say("crate_wild"); p.setFlag("crate_" .. i); p.wild("crate"); return end
    if c == "boot" then p.say("crate_boot"); p.setFlag("crate_" .. i); return end
    p.say("crate_open")
    if p.giveItem(c[1], c[2]) then p.setFlag("crate_" .. i) end
  end
end
for _, id in ipairs(SHELLS) do
  flags[#flags + 1] = "shell_" .. id
  scripts["shell_" .. id] = function(p)
    if p.flag("shell_" .. id) then return end
    p.setFlag("shell_" .. id); p.setVar("shells", (p.var("shells") or 0) + 1)
    p.speaker(nil); p.say("shell_got", { n = tostring(p.var("shells") or 1) })
  end
end
for i in ipairs(PRIZES) do flags[#flags + 1] = "prize_" .. i end
local function clock(t) t = tonumber(t) or 0; return ("%d.%d"):format(math.floor(t / 10), t % 10) end
-- a one-off that waits: fought once per visit, back after the room is left, gone once caught
local function oneOff(p, id)
  if p.flag(id) or p.flag(id .. "_rest") then return end
  p.speaker(nil); p.say(id .. "_see")
  if not p.yesno(id .. "_ask") then return end
  local r = p.wild(id)
  if r == "caught" then p.setFlag(id); p.say(id .. "_joined"); return end
  p.setFlag(id .. "_rest"); p.say(id .. "_left")
end
scripts.shade = function(p) oneOff(p, "shade") end
scripts.lamp = function(p) oneOff(p, "lamp") end
scripts.shade_leave = function(p) if p.flag("shade_rest") then p.setFlag("shade_rest", false) end end
scripts.lamp_leave = function(p) if p.flag("lamp_rest") then p.setFlag("lamp_rest", false) end end
scripts.key = function(p) if p.flag("key") then return end; p.setFlag("key"); p.speaker(nil); p.say("key_got") end
scripts.well = function(p) p.speaker(nil); p.say("well_look") end
for _, k in ipairs({ "whale", "school", "village" }) do scripts["paint_" .. k] = function(p) p.speaker(nil); p.say("paint_" .. k) end end
scripts.bones = function(p) p.speaker(nil); p.say("bones_look") end
scripts.vent_look = function(p) p.speaker(nil); p.say("vent_look") end
scripts.air_first = function(p) if p.flag("air_seen") then return end; p.setFlag("air_seen"); p.speaker("rui"); p.say("air_rui") end
scripts.air_rest = function(p) p.speaker(nil); if p.yesno("rest_ask") then p.fade("out", 0.5); p.heal(); p.wait(0.6); p.fade("in", 0.5); p.say("rest_done") end end
scripts.board = function(p) p.speaker(nil); local b = p.var("best") or 0; p.say("board_look", { cobb = clock(TARGET) }); if b > 0 then p.say(b < TARGET and "board_first" or "board_you", { t = clock(b) }) else p.say("board_none") end end
scripts.swim_done = function(p)
  local t, b = p.var("last") or 0, p.var("best") or 0
  p.speaker(nil); p.say("swim_time", { t = clock(t) })
  if t <= 0 then return end
  if b == 0 or t < b then p.setVar("best", t); p.say("swim_best") end
  if t < TARGET and not p.flag("swim_prize") then p.say("swim_beat") end
end
scripts.talk_cobb = function(p)
  p.speaker("cobb")
  if not p.flag("cobb_met") then p.setFlag("cobb_met"); p.say("cobb_hello") end
  local got, gave = p.var("shells") or 0, false
  for i, z in ipairs(PRIZES) do
    if got >= z[1] and not p.flag("prize_" .. i) then p.say("cobb_trade", { n = tostring(z[1]) }); if p.giveItem(z[2], z[3]) then p.setFlag("prize_" .. i); gave = true end end
  end
  local b = p.var("best") or 0
  if b > 0 and b < TARGET and not p.flag("swim_prize") then p.say("cobb_beaten", { t = clock(b) }); if p.giveItem(68, 2) then p.setFlag("swim_prize"); gave = true end end
  if gave then p.say("cobb_more"); return end
  local nextAt
  for i, z in ipairs(PRIZES) do if not p.flag("prize_" .. i) then nextAt = z[1]; break end end
  if nextAt then p.say("cobb_count", { n = tostring(got), k = tostring(nextAt) }) else p.say("cobb_all") end
end
scripts.talk_pelagia = function(p)
  p.speaker("pelagia")
  if p.flag("done") then p.say("pel_after"); return end
  if not p.flag("asked") then
    p.say("pel_ask")
    if not p.yesno("pel_q") then p.say("pel_no"); return end
    p.setFlag("asked"); p.setQuest("active"); p.say("pel_go")
    return
  end
  local left = {}
  for _, m in ipairs(MARKS) do if not p.flag("m_" .. m) then left[#left + 1] = m end end
  if #left > 0 then p.say("pel_wait", { n = tostring(#left) }); p.say("hint_" .. left[1]); return end
  p.say("pel_thanks"); p.giveItem(68, 3); p.giveItem(193, 1); p.setFlag("done"); p.setQuest("done"); p.say("pel_map")
end
return {
  kind = "quest", id = "dp1", title = "The Unmapped Deep", type = "side", chapter = "E5",
  offer = DIVE, offerHint = "offer_hint", doneHint = "done_hint",
  where = { room = "plus:saltwind_cove", label = "dp1.where" }, giver = "pelagia",
  flags = flags, vars = { "shells", "best", "last" },
  speakers = { pelagia = { name = "pelagia_name", npc = "dp_pelagia" }, cobb = { name = "cobb_name", npc = "dp_cobb" }, rui = { name = "rui_name" } },
  steps = steps, scripts = scripts,
  -- the ways in (plus/desert/DesertLink's adds; the ways back = legends/LegendEntries keys "desert:<door id>")
  adds = {
    { id = "dp1", road = "plus:sea_s1_deep",
      doors = {
        { id = "to_dp_rav1", x = -2850, z = 2480, r = 26, to = { room = "plus:dp_rav1", entry = 1 }, back = { -2850, 2560, 0 }, backFor = { room = "plus:dp_rav1", door = "rav1_out" } },
        { id = "to_dp_coral", x = 2050, z = 4470, r = 15, to = { room = "plus:dp_coral", entry = 1 }, back = { 2050, 4540, 0 }, backFor = { room = "plus:dp_coral", door = "coral_out" } },
        { id = "to_dp_glow", x = -2350, z = 6470, r = 15, to = { room = "plus:dp_glow", entry = 1 }, back = { -2350, 6540, 0 }, backFor = { room = "plus:dp_glow", door = "glow_out" } },
        { id = "to_dp_vill", x = 3150, z = 9400, r = 15, to = { room = "plus:dp_vill", entry = 1 }, back = { 3150, 9470, 0 }, backFor = { room = "plus:dp_vill", door = "vill_out" } },
        { id = "to_dp_cargo", x = 2550, z = 7370, r = 15, to = { room = "plus:dp_cargo", entry = 1 }, back = { 2550, 7440, 0 }, backFor = { room = "plus:dp_cargo", door = "cargo_out" } },
      },
      decor = { -- (a piece on the seabed gets ONE round collider: the mouths are open to swim into, the reef heads beside them hold him)
        { "deep1.split_lip", -2850, 2480, 0, 1, solid = false }, { "deep1.cave_mouth_sea", 2050, 4450, 0, 1, solid = false }, { "reef1.reef_head", 1988, 4456, 40, 0.62 }, { "reef1.reef_head", 2112, 4454, 200, 0.55 }, { "deep1.cave_mouth_sea", -2350, 6450, 0, 1, solid = false }, { "reef1.reef_head", -2412, 6456, 40, 0.62 }, { "reef1.reef_head", -2288, 6454, 200, 0.55 }, { "deep1.cave_mouth_sea", 3150, 9380, 0, 1, solid = false }, { "reef1.reef_head", 3088, 9386, 40, 0.62 }, { "reef1.reef_head", 3212, 9384, 200, 0.55 }, { "deep1.cave_mouth_sea", 2550, 7350, 0, 1, solid = false }, { "reef1.reef_head", 2488, 7356, 40, 0.62 }, { "reef1.reef_head", 2612, 7354, 200, 0.55 },
        { "reef1.coral_stag", 1950, 4500, 0, 1.2, solid = false }, { "reef1.coral_table", 2150, 4500, 40, 1.3, solid = false }, { "reef1.sea_fan", 1980, 4530, 20, 1.2, solid = false }, { "reef1.coral_brain", 2120, 4540, 0, 1, solid = false },
        { "deep1.glow_tree", -2440, 6500, 0, 0.9, solid = false }, { "reef1.glow_bulbs", -2262, 6500, 0, 1, solid = false }, { "reef1.orre_guardian", 3070, 9430, 20, 1, solid = false }, { "reef1.orre_guardian", 3230, 9430, 340, 1, solid = false },
        { "deep1.sea_container", 2680, 7420, 320, 1 }, { "deep1.sea_crate", 2450, 7420, 20, 0.9, solid = false }, { "deep1.dive_sign", -2780, 2560, 340, 1.2, solid = false },
      } },
    { id = "dp1s", road = "plus:oasis_r2_deep",
      doors = { { id = "to_dp_spring", x = -30, z = -190, r = 13, to = { room = "plus:dp_spring", entry = 1 }, back = { -30, -150, 0 }, backFor = { room = "plus:dp_spring", door = "spring_out" } } },
      props = { { id = "dp_spring_mouth", piece = "deep1.cave_mouth_sea", x = -30, y = 0, z = -200, f = 0, scale = 0.62 } } },
    { id = "dp1c", road = "plus:saltwind_cove",
      npcs = { { id = "dp_pelagia", char = 25, x = -62, y = 0, z = -92, f = 0, talk = "dp1.talk_pelagia", name = "dp1.pelagia_name", when = DIVE } } },
  },
}
