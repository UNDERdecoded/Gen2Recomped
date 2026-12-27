-- COLOSSEUM+ CPLUS-PLACES-1 (-- cpplaces1; USER 2026-12-26: "make sure the places in the cutscenes we made are accessible"):
-- SIDE QUEST "The Three Crowns" - the post-credits montage's birds sequence (THE RIMEFROST / THUNDERHEAD / EMBER CROWN) as a
-- place Wes can stand on: plus:three_crowns. GIVERS (QUEST DELIVERY RULE): NAVIGATOR KIT's mail once the AERIE II's research
-- deck is safe (cpaerie2.done), and KIT herself on the deck (rooms/aerie2_deck.lua a2_kit talks through this quest's talk_kit:
-- before the deck is safe she says her old line). She flies Wes out on the drop skiff (a scripted ride, like the annex UFO);
-- the skiff's pilot RENN flies him back. On each crown the hunters' CAPTURE SITE (A: the log + what the bird left behind).
-- Gems / homecomings stay where CPLUS-HOMECOMING put them (the birds' Orre rooms lq01-03); this place is the montage's.
local OPEN = { flag = "cpaerie2.done" }
local SITES = {
  rime = { item = 212 },     -- NEVERMELTICE
  thunder = { item = 208 },  -- MAGNET
  ember = { item = 215 },    -- CHARCOAL
}
local function scene(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag then if p.flag(flag) then return false end; p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  p.speaker(nil)
  return true
end
-- the skiff ride: the warp is passed in as a literal p.warp("plus:x") call so DexAudit's link scan sees both ways (run c)
local function fly(p, line, go)
  p.lock()
  if line then p.say(line) end
  p.fade("out", 0.5)
  go()
  p.fade("in", 0.5)
end
local function allRead(p) return p.flag("rime") and p.flag("thunder") and p.flag("ember") end
local scripts = {
  talk_kit = function(p)
    p.speaker("kit")
    if not (p.flag("cpaerie2.done") or p.flag("asked")) then p.say("kit_pre"); return end
    if not p.flag("asked") then
      p.say("kit_intro")
      p.setFlag("asked")
      if p.quest() ~= "active" and p.quest() ~= "done" then p.setQuest("active") end
    end
    -- cpplaces2: after the first flight (crowns.arrived) the skiff's menu lists THE ROAMING LANDS too (quests/roamlands.lua:
    -- the intro's beast lands; KIT's lines for them are ns roamlands)
    if p.flag("arrived") then
      if not p.flag("lands_told") then p.say("roamlands.kit_intro"); p.setFlag("lands_told") end -- cpplaces2
      local i = p.choose("roamlands.kit_where", { "THE THREE CROWNS", "THE STORMPLAIN", "THE ASHEN STEPPE", "THE MIRRORLAKE", "NOT NOW" }) -- cpplaces2
      if i == 1 then fly(p, "fly_go", function() p.warp("plus:three_crowns", 1) end) -- cpplaces2
      elseif i == 2 then fly(p, "fly_go", function() p.warp("plus:rl_stormplain", 1) end) -- cpplaces2
      elseif i == 3 then fly(p, "fly_go", function() p.warp("plus:rl_ashen", 1) end) -- cpplaces2
      elseif i == 4 then fly(p, "fly_go", function() p.warp("plus:rl_mirrorlake", 1) end) -- cpplaces2
      else p.say("fly_later") end -- cpplaces2
      return -- cpplaces2
    end -- cpplaces2
    if p.yesno("fly_ask") then fly(p, "fly_go", function() p.warp("plus:three_crowns", 1) end) else p.say("fly_later") end
  end,
  talk_pilot = function(p)
    p.speaker("pilot")
    -- cpplaces2: RENN flies on to THE ROAMING LANDS as well (quests/roamlands.lua); the first choice stays the deck
    local i = p.choose("roamlands.pilot_where", { "THE AERIE II", "THE STORMPLAIN", "THE ASHEN STEPPE", "THE MIRRORLAKE", "STAY HERE" }) -- cpplaces2
    if i == 1 then fly(p, nil, function() p.warp("plus:aerie2_deck", 1) end) -- cpplaces2
    elseif i == 2 then fly(p, nil, function() p.warp("plus:rl_stormplain", 1) end) -- cpplaces2
    elseif i == 3 then fly(p, nil, function() p.warp("plus:rl_ashen", 1) end) -- cpplaces2
    elseif i == 4 then fly(p, nil, function() p.warp("plus:rl_mirrorlake", 1) end) -- cpplaces2
    else p.say("pilot_stay") end -- cpplaces2
  end,
  -- off the skiff the first time: the montage's sweep, west to east over the three crowns
  arrive = function(p)
    if not p.flag("arrived") then p.setFlag("arrived") end
    if p.quest() ~= "active" and p.quest() ~= "done" then p.setQuest("active") end
    scene(p, "arrive_scene", {
      { on = { x = 0, y = 30, z = -120, id = "cr_saddle" }, frame = "wide", from = 0, elev = 14, dist = 520, fixed = true, secs = 0, hold = 0.8, say = "arrive_1" },
      { on = "cr_r_perch", frame = "wide", from = 20, elev = 10, dist = 220, fixed = true, secs = 2.4, say = "arrive_2" },
      { on = "cr_t_perch", frame = "wide", from = 0, elev = 8, dist = 230, fixed = true, secs = 2.4, say = "arrive_3" },
      { on = "cr_e_perch", frame = "wide", from = -20, elev = 10, dist = 220, fixed = true, secs = 2.4, say = "arrive_4" },
    }, { skip = true })
  end,
}
for id, s in pairs(SITES) do
  scripts["site_" .. id] = function(p)
    p.speaker(nil)
    if p.flag(id) then p.say("site_read"); return end
    p.say("site_" .. id)
    p.say("got_" .. id)
    p.giveItem(s.item, 1)
    p.setFlag(id)
    if p.quest() ~= "active" and p.quest() ~= "done" then p.setQuest("active") end
    if allRead(p) and not p.flag("done") then
      p.setFlag("done"); p.setQuest("done")
      p.say("done_line")
    end
  end
end
return {
  kind = "quest",
  id = "crowns",
  title = "The Three Crowns",
  type = "side",
  chapter = "W",
  offer = OPEN,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  giver = "kit",
  where = { room = "plus:aerie2_deck", x = 84, z = -60, label = "crowns.where" },
  flags = { "asked", "arrived", "arrive_scene", "rime", "thunder", "ember", "done", "lands_told" }, -- cpplaces2: + lands_told
  speakers = {
    kit = { name = "kit_name", npc = "a2_kit" },
    pilot = { name = "pilot_name", npc = "cr_pilot" },
  },
  mails = {
    { id = "crowns", from = "kit_name", subject = "mail_subject", body = "mail_body", when = OPEN },
  },
  steps = {
    { id = "fly", text = "step_fly", flag = "arrived", where = { room = "plus:aerie2_deck", x = 84, z = -60 } },
    { id = "rime", text = "step_rime", flag = "rime", where = { room = "plus:three_crowns", x = -235, z = -192 } },
    { id = "thunder", text = "step_thunder", flag = "thunder", where = { room = "plus:three_crowns", x = 0, z = -214 } },
    { id = "ember", text = "step_ember", flag = "ember", where = { room = "plus:three_crowns", x = 235, z = -192 } },
  },
  scripts = scripts,
}
