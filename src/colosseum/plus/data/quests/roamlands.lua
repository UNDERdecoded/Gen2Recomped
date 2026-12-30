-- COLOSSEUM+ CPLUS-PLACES-2 (-- cpplaces2; USER 2026-12-26: "make sure the places in the cutscenes we made are accessible"):
-- SIDE QUEST "The Roaming Lands" - the opening cinematic's beasts act (intro/CpiShots4 LAND storm / caldera / lake; the
-- montage cards THE STORMPLAIN / THE ASHEN STEPPE / THE MIRRORLAKE) as places Wes can stand on: plus:rl_stormplain (RAIKOU),
-- plus:rl_ashen (ENTEI), plus:rl_mirrorlake (SUICUNE). GIVERS (QUEST DELIVERY RULE): NAVIGATOR KIT's mail once Wes has flown
-- the drop skiff once (THE THREE CROWNS) and KIT herself on the AERIE II's research deck - her skiff menu (quests/crowns.lua
-- talk_kit) lists the three lands from then on. The skiff's pilot RENN waits at every landing: back to the deck, or on to
-- another land (no way to be stranded). Once a land is visited it is a FLY marker on the world map (townMap, FLY only).
-- On each land the hunters' CAPTURE SITE (A: the log + what the beast left behind). The beasts themselves are the disc's
-- story Shadows (Cipher bought them from the hunters); this quest is where they were taken.
local OPEN = { all = { { flag = "cpaerie2.done" }, { flag = "crowns.arrived" } } }
local SITES = {
  storm = { item = 96 },    -- THUNDERSTONE
  ashen = { item = 95 },    -- FIRE STONE
  mirror = { item = 97 },   -- WATER STONE
}
local function scene(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag then if p.flag(flag) then return false end; p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  p.speaker(nil)
  return true
end
local function fly(p, line, go)
  p.lock()
  if line then p.say(line) end
  p.fade("out", 0.5)
  go()
  p.fade("in", 0.5)
end
local function activate(p) if p.quest() ~= "active" and p.quest() ~= "done" then p.setQuest("active") end end
-- the skiff's pilot: the deck, or another land (literal p.warp("plus:...") calls so DexAudit's link scan sees every way)
local function pilotMenu(p)
  local i = p.choose("pilot_where", { "THE AERIE II", "THE STORMPLAIN", "THE ASHEN STEPPE", "THE MIRRORLAKE", "STAY HERE" })
  if i == 1 then fly(p, nil, function() p.warp("plus:aerie2_deck", 1) end)
  elseif i == 2 then fly(p, nil, function() p.warp("plus:rl_stormplain", 1) end)
  elseif i == 3 then fly(p, nil, function() p.warp("plus:rl_ashen", 1) end)
  elseif i == 4 then fly(p, nil, function() p.warp("plus:rl_mirrorlake", 1) end)
  else p.say("pilot_stay") end
end
local scripts = {
  talk_pilot = function(p) p.speaker("pilot"); pilotMenu(p) end,
  -- (KIT's skiff menu with the three lands is quests/crowns.lua talk_kit: KIT's own lines are this quest's text, ns roamlands)
}
-- off the skiff the first time: the land's sweep (the intro's own framing: the beast's place, then its mark)
local ARRIVE = {
  storm = { site = "rs_mast", mark = { x = 0, y = 30, z = -236, id = "rs_mark" }, wide = { x = 0, y = 30, z = -80, id = "rs_plain" } },
  ashen = { site = "ra_tent", mark = { x = 0, y = 26, z = -236, id = "ra_mark" }, wide = { x = 0, y = 30, z = -90, id = "ra_flats" } },
  mirror = { site = "rm_sled", focus = "rm_stone", mark = { x = 0, y = 8, z = -256, id = "rm_mark" }, wide = { x = 0, y = 20, z = -140, id = "rm_water" } },
}
for id, a in pairs(ARRIVE) do
  scripts["arrive_" .. id] = function(p)
    if not p.flag(id .. "_arrived") then p.setFlag(id .. "_arrived") end
    if not p.flag("flown") then p.setFlag("flown") end
    activate(p)
    scene(p, id .. "_scene", {
      { on = a.wide, frame = "wide", from = 0, elev = 14, dist = 520, fixed = true, secs = 0, hold = 0.8, say = id .. "_arrive_1" },
      { on = a.focus or a.mark, frame = "wide", from = 15, elev = 10, dist = 240, fixed = true, secs = 2.6, say = id .. "_arrive_2" },
      { on = a.site, frame = "wide", from = -20, elev = 10, dist = 220, fixed = true, secs = 2.4, say = id .. "_arrive_3" },
    }, { skip = true })
  end
end
local function allRead(p) return p.flag("storm") and p.flag("ashen") and p.flag("mirror") end
for id, s in pairs(SITES) do
  scripts["site_" .. id] = function(p)
    p.speaker(nil)
    if p.flag(id) then p.say("site_read"); return end
    p.say("site_" .. id)
    p.say("got_" .. id)
    p.giveItem(s.item, 1)
    p.setFlag(id)
    activate(p)
    if allRead(p) and not p.flag("done") then
      p.setFlag("done"); p.setQuest("done")
      p.say("done_line")
    end
  end
end
return {
  kind = "quest",
  id = "roamlands",
  title = "The Roaming Lands",
  type = "side",
  chapter = "W",
  offer = OPEN,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  giver = "kit",
  where = { room = "plus:aerie2_deck", x = 84, z = -60, label = "roamlands.where" },
  flags = { "flown", "storm_arrived", "storm_scene", "storm", "ashen_arrived", "ashen_scene", "ashen", "mirror_arrived", "mirror_scene", "mirror", "done" },
  speakers = {
    kit = { name = "kit_name", npc = "a2_kit" },
    pilot = { name = "pilot_name" },
  },
  mails = {
    { id = "roamlands", from = "kit_name", subject = "mail_subject", body = "mail_body", when = OPEN },
  },
  steps = {
    { id = "fly", text = "step_fly", flag = "flown", where = { room = "plus:aerie2_deck", x = 84, z = -60 } },
    { id = "storm", text = "step_storm", flag = "storm", where = { room = "plus:rl_stormplain", x = 0, z = -214 } },
    { id = "ashen", text = "step_ashen", flag = "ashen", where = { room = "plus:rl_ashen", x = 0, z = -214 } },
    { id = "mirror", text = "step_mirror", flag = "mirror", where = { room = "plus:rl_mirrorlake", x = 0, z = -256 } },
  },
  scripts = scripts,
}
