-- COLOSSEUM+ LEGENDS round 18: chapter E11 "The Deepest Light" - the lower Relic Depths (COLOSSEUM_PLUS.md 3.5: "below the Time
-- Grove, the lower Depths. Wes needs a Radiant POKeMON to carry the light through ... Afterwards the elders seal the Light
-- archive (7.1)"; 8: Mew is no longer here - the Collector's ace, E13). Gate: E10 done (`e10.done`).
-- THE WAY: the GROVE'S HEART's east bay -> the ROOT STAIR (plus:e11_stair: three landings round a shaft, each flight closed by
-- a ROOT CURTAIN that draws back when the landing's GLOW-MOSS is woken by a LIGHT lead - tier >= 1; REMNANT DELVER KESS,
-- Shadow ALAKAZAM) -> the LIGHT ARCHIVE (plus:e11_archive: the keepers' record stones; the three RECORD STONES before the
-- inner seal take light only from a RADIANT lead - tier >= 2 - in the LINTEL's order SUN, LEAF, STAR; the PRISM ALCOVE answers
-- an IRIDESCENT lead - tier >= 3; BINDER OSK, Shadow GENGAR) -> THE DEEPEST LIGHT (plus:e11_deep: ARCHIVIST VORN's drain rig
-- over the LIGHT WELL - the boss, Shadow GARDEVOIR) -> SEFA and the keepers come down; Wes's brightest POKeMON gives the light
-- back to the well and the keepers SEAL THE ARCHIVE (the scene). E11 DONE.
-- CUTSCENES (plus/scene/SceneCam): the stair, each curtain, the abyss, the archive, the record stones / the seal, the well and
-- the rig, VORN, the keepers' arrival, the sealing.
local OFFER = { flag = "e10.done" }
local ORDER = { "sun", "leaf", "star" }
local function scene(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag and p.flag(flag) then return false end
  if flag then p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  p.speaker(nil)
  return true
end
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
local function lead(p)
  local t, name = 0, nil
  if p.lightLead then t = p.lightLead() or 0 end
  if p.lightLeadName then name = p.lightLeadName() end
  return t, name or "Your POKeMON"
end
local function lamp(k)
  return function(p)
    p.speaker(nil)
    if p.flag("lamp" .. k) then p.say("lamp_lit"); return end
    p.say("lamp_look")
    local t, name = lead(p)
    if t < 1 then p.say("lamp_dark"); return end
    p.setFlag("lamp" .. k)
    if k == 1 and not p.flag("went") then p.setFlag("went"); p.setQuest("active") end
    sound(p, 0x3CA)
    scene(p, nil, {
      { on = "st_lamp" .. k, frame = "medium", from = 0, elev = 16, say = "lamp_wake" },
      { on = "e11_curtain" .. k, frame = "medium", from = 10, elev = 18, secs = 1.6, say = "curtain_open", shake = 0.4 },
    })
  end
end
local function record(which)
  return function(p)
    p.speaker(nil)
    if p.flag("seal") then p.say("rs_done"); return end
    if p.flag("rs_" .. which) then p.say("rs_holds"); return end
    p.say("rs_look_" .. which)
    local t, name = lead(p)
    if t < 1 then p.say("rs_dark"); return end
    if t < 2 then p.say("rs_flicker", { mon = name }); return end
    local n = 0
    for _, w in ipairs(ORDER) do if p.flag("rs_" .. w) then n = n + 1 end end
    if ORDER[n + 1] ~= which then
      sound(p, 0x44)
      p.say("rs_wrong")
      for _, w in ipairs(ORDER) do p.setFlag("rs_" .. w, false) end
      return
    end
    p.setFlag("rs_" .. which)
    sound(p, 0x3B)
    p.say("rs_fill", { mon = name })
    if n + 1 < #ORDER then return end
    p.setFlag("seal")
    sound(p, 0x3CA)
    scene(p, nil, {
      { on = { "ar_rs_sun", "ar_rs_leaf", "ar_rs_star" }, frame = "wide", from = 0, elev = 24, secs = 1.8, say = "rs_all" },
      { on = "e11_seal", frame = "medium", from = 0, elev = 20, secs = 1.8, say = "seal_opens", shake = 0.8 },
      { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_seal", who = "rui" },
    })
  end
end
return {
  kind = "quest",
  id = "e11",
  title = "The Deepest Light",
  type = "main",
  chapter = "E11",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:lq15_heart", x = 150, z = -215, label = "e11.where" },
  giver = "sefa",
  flags = { "went", "seen_stair", "lamp1", "lamp2", "lamp3", "seen_abyss", "seen_archive", "read", "rs_sun", "rs_leaf", "rs_star", "seal",
    "prism", "seen_deep", "beat_vorn", "snagged", "sealed", "done" },
  speakers = {
    rui = { name = "rui_name" },
    vorn = { name = "vorn_name", npc = "e11_vorn" },
    sefa = { name = "sefa_name", npc = "e11_sefa" },
    keeper = { name = "keeper_name", npc = "e11_keeper1" },
  },
  steps = {
    { id = "go", text = "step_go", flag = "went", where = { room = "plus:lq15_heart", x = 150, z = -215 } },
    { id = "stair", text = "step_stair", flag = "lamp3", where = { room = "plus:e11_stair", x = -176, z = 14 } },
    { id = "archive", text = "step_archive", flag = "seal", where = { room = "plus:e11_archive", x = 0, z = -142 } },
    { id = "vorn", text = "step_vorn", flag = "beat_vorn", where = { room = "plus:e11_deep", x = 0, z = -40 }, npc = "e11_vorn" },
    { id = "seal", text = "step_seal", flag = "sealed", where = { room = "plus:e11_deep", x = 0, z = -66 } },
  },
  scripts = {
    stair_in = function(p)
      if p.flag("seen_stair") then return end
      p.setFlag("seen_stair")
      if not p.flag("went") then p.setFlag("went"); p.setQuest("active") end
      scene(p, nil, {
        { on = "player", frame = "high", from = 0, elev = 40, dist = 260, say = "stair_first" },
        { on = { "st_hang1", "st_hang3" }, frame = "wide", from = 20, elev = 30, secs = 2.0, say = "stair_roots" },
        { on = "e11_curtain1", frame = "medium", from = 0, elev = 16, secs = 1.6, say = "stair_curtain" },
        { on = { "player", "rui" }, frame = "two", secs = 1.2, say = "rui_stair", who = "rui" },
      }, { title = "e11.scene_stair" })
    end,
    lamp1 = lamp(1), lamp2 = lamp(2), lamp3 = lamp(3),
    abyss = function(p)
      if p.flag("seen_abyss") then return end
      scene(p, "e11.seen_abyss", {
        { on = "player", frame = "high", from = 30, elev = 50, dist = 220, say = "abyss_look" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_abyss", who = "rui" },
      })
    end,
    aid = function(p)
      p.speaker(nil)
      p.say("aid_look")
      if p.yesno("aid_ask") then p.heal(); p.say("aid_rested") end
    end,
    archive_in = function(p)
      if p.flag("seen_archive") then return end
      scene(p, "e11.seen_archive", {
        { on = "player", frame = "high", from = 0, elev = 36, dist = 260, say = "archive_first" },
        { on = { "ar_col1", "ar_col3" }, frame = "wide", from = -20, elev = 24, secs = 1.8, say = "archive_shelves" },
        { on = { "ar_rs_sun", "ar_rs_star" }, frame = "wide", from = 0, elev = 22, secs = 2.0, say = "archive_stones" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_archive", who = "rui" },
      }, { title = "e11.scene_archive" })
    end,
    tablets = function(p)
      p.speaker(nil)
      p.say("tablets_read")
      if not p.flag("read") then p.setFlag("read") end
    end,
    rs_sun = record("sun"), rs_leaf = record("leaf"), rs_star = record("star"),
    prism = function(p)
      p.speaker(nil)
      if p.flag("prism") then p.say("prism_after"); return end
      p.say("prism_look")
      local t, name = lead(p)
      if t < 3 then p.say("prism_dull"); return end
      p.setFlag("prism")
      sound(p, 0x3CA)
      p.say("prism_wake", { mon = name })
      p.giveItem(71, 1) -- PP MAX
      if p.lightAward then pcall(p.lightAward, 600, "e11 prism") end
    end,
    deep_in = function(p)
      if p.flag("seen_deep") then return end
      scene(p, "e11.seen_deep", {
        { on = "player", frame = "high", from = 0, elev = 40, dist = 280, say = "deep_first" },
        { on = "e11_well", frame = "wide", from = 0, elev = 30, secs = 2.2, say = "deep_well" },
        { on = { "dp_gen", "dp_pipes1" }, frame = "wide", from = 20, elev = 22, secs = 1.8, say = "deep_rig" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_deep", who = "rui" },
      }, { title = "e11.scene_deep" })
    end,
    -- ARCHIVIST VORN: the boss
    vorn = function(p)
      p.speaker("vorn")
      if p.flag("beat_vorn") then return end
      scene(p, nil, {
        { on = "e11_vorn", frame = "medium", from = 0, elev = 12, say = "vorn_first", who = "vorn" },
        { on = { "e11_vorn", "e11_well" }, frame = "wide", from = 20, elev = 20, secs = 1.6, say = "vorn_plan", who = "vorn" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_vorn", who = "rui" },
      })
      p.speaker("vorn")
      local r = p.trainer("vorn")
      if p.flag("shadow.snag_sh148") then p.setFlag("snagged") end
      if r ~= "won" then return end
      p.setFlag("beat_vorn")
      p.speaker("vorn")
      p.say(p.flag("snagged") and "vorn_snagged" or "vorn_lost")
      sound(p, 0x44)
      scene(p, nil, {
        { on = "e11_vorn", frame = "medium", from = 15, elev = 12, secs = 1.2, say = "vorn_flees", who = "vorn" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_after_vorn", who = "rui" },
      })
      p.walk("e11_vorn", 0, 240)
      p.wait(1.0)
      scene(p, nil, {
        { on = "e11_sefa", frame = "medium", from = 0, elev = 14, secs = 1.6, say = "keepers_come", who = "sefa" },
        { on = { "e11_sefa", "e11_keeper1" }, frame = "two", secs = 1.4, say = "keepers_seal_ask", who = "sefa" },
      }, { title = "e11.scene_keepers" })
    end,
    sefa = function(p)
      p.speaker("sefa")
      if p.flag("sealed") then p.say("sefa_after"); return end
      p.say("sefa_well")
    end,
    keeper = function(p)
      p.speaker("keeper")
      if p.flag("sealed") then p.say("keeper_after"); return end
      p.say("keeper_talk")
    end,
    -- THE SEALING: Wes's brightest POKeMON gives the light back to the well; the keepers close the archive
    well = function(p)
      p.speaker(nil)
      if p.flag("sealed") then p.say("well_sealed"); return end
      if not p.flag("beat_vorn") then return end
      p.say("well_look")
      local t, name = lead(p)
      if t < 2 then p.say("well_need"); return end
      if not p.yesno("well_ask", { mon = name }) then return end
      sound(p, 0x3CA)
      scene(p, nil, {
        { on = "e11_well", frame = "medium", from = 0, elev = 24, secs = 1.8, say = "seal_give", shake = 0.4 },
        { on = { "dp_seal1", "dp_seal2", "dp_seal3" }, frame = "wide", from = 0, elev = 30, secs = 2.0, say = "seal_stones" },
        { on = { "e11_sefa", "e11_keeper1" }, frame = "two", secs = 1.6, say = "seal_words", who = "sefa" },
        { on = "e11_well", frame = "wide", from = 20, elev = 40, secs = 2.4, say = "seal_done", shake = 0.8 },
        { on = { "player", "rui" }, frame = "two", secs = 1.2, say = "rui_sealed", who = "rui" },
      }, { title = "e11.scene_seal" })
      p.setFlag("sealed")
      p.setFlag("done")
      p.setQuest("done")
      p.giveItem(68, 3) -- RARE CANDY x3
      p.giveItem(25, 1) -- MAX REVIVE
      if p.lightAward then pcall(p.lightAward, 1500, "e11 the deepest light") end
      p.speaker("sefa")
      p.say("sefa_thanks")
      p.speaker(nil)
      p.say("e11_end")
    end,
  },
}
