-- COLOSSEUM+ POSTGAME round 4: chapter E12 "Summit and Cups" - its MAIN quest (COLOSSEUM_PLUS.md 3.5 E12, 9 #23).
-- Gate: the credits. The NINE TOURNAMENT MASTERS run the post-game's tiers: at REALGAM the CUPS - BRONZE (three masters),
-- SILVER (three), GOLD (two) - each a bracket fought in a row (the cup's medics rest the party before every match; a lost
-- match sends Wes back to the bracket's start, never a lock), the prizes EEVEE / LAPRAS / AERODACTYL (5.x). The GOLD cup
-- opens MT. BATTLE's SUMMIT TRAIL (overlays/D2_out_e12): three rooms up the old peak (plus:e12_trail, plus:e12_ridge,
-- plus:e12_crown) to the ninth master, ORLA, on the crown - the SUMMIT MATCH: E12 DONE.
-- The summit is also LQ16's ground (quests/lq16.lua, the Collector's crew and Shadow HO-OH) - in a + save the disc's
-- Ho-Oh gift moment starts it (umbral/E12Link); E12's own climb never needs it.
-- Puzzles on the climb (pad / keyboard / touch: walking + A; never a soft-lock): ROCK CLIMB faces (HM05 - post-credits),
-- the RIDGE GALES (two wind gusts across the ridge path pushing Wes back; a WINDBREAK lever for each), the crown's
-- ROCKFALL across the stair (TypePuzzle `rubble`, ROCK; the RANGERS' loan).
local OFFER = { credits = true }
local CUPS = {
  bronze = { "brine", "cass", "tolly" },
  silver = { "vane", "marrow", "elsin" },
  gold = { "kestrel", "ambrose" },
}
local PRIZE = { bronze = { 133, 25 }, silver = { 131, 40 }, gold = { 142, 45 } } -- EEVEE 25, LAPRAS 40, AERODACTYL 45 (dex = the disc's index)
-- postgame5: the FOSSIL REVIVER's fossils -> POKeMON (the disc's species index), revived at Lv 20
local FOSSILS = { helix = { 138, 20 }, dome = { 140, 20 }, root = { 388, 20 }, claw = { 390, 20 } } -- OMANYTE, KABUTO, LILEEP, ANORITH
local FOSSIL_ORDER = { "helix", "dome", "root", "claw" }
local function fossil(p, k)
  if p.flag("fos_" .. k) then return end
  p.setFlag("fos_" .. k)
  p.speaker(nil); p.say("fos_" .. k); p.say("fos_hint")
end
local function scene(p, shots)
  if not (p.sceneCam and p.lock) then return false end
  p.lock(); p.wait(0.2); p.sceneBars(true)
  for i, s in ipairs(shots) do
    p.sceneCam({ eye = s.eye, at = s.at, on = s.on, frame = s.frame, from = s.from, elev = s.elev, dist = s.dist, secs = (i == 1) and 0 or (s.secs or 1.6) })
    p.wait(((i == 1) and 0 or (s.secs or 1.6)) + (s.hold or 0.5))
    if s.say then p.speaker(s.who); p.say(s.say) end
    for _, ln in ipairs(s.lines or {}) do p.speaker(ln[1]); p.say(ln[2]) end
  end
  p.sceneEnd(0.8); p.wait(0.9); p.sceneBars(false); p.unlock()
  return true
end
local function cup(tier, prev)
  return function(p)
    p.speaker("clerk")
    if p.flag(tier) then p.say("cup_won_" .. tier); return end
    if prev and not p.flag(prev) then p.say("cup_locked_" .. tier); return end
    if not p.flag("asked") then p.setFlag("asked"); p.setQuest("active") end
    p.say("cup_intro_" .. tier)
    if not p.yesno("cup_yesno") then p.say("cup_no"); return end
    -- postgame5: every entry starts the bracket over. A whiteout mid-cup ends the script inside p.trainer (the field
    -- takes Wes to the medics), so the "lost" branch below never ran and the bracket kept its beaten masters.
    for _, id2 in ipairs(CUPS[tier]) do p.setFlag("beat_" .. id2, false) end
    for i, id in ipairs(CUPS[tier]) do
      do
        p.heal()
        p.speaker("clerk"); p.say("cup_match", { n = i, of = #CUPS[tier] })
        p.speaker(id); p.say(id .. "_intro")
        local r = p.trainer(id)
        if r ~= "won" then
          for _, id2 in ipairs(CUPS[tier]) do p.setFlag("beat_" .. id2, false) end
          p.speaker("clerk"); p.say("cup_fell")
          return
        end
        p.setFlag("beat_" .. id)
        p.speaker(id); p.say(id .. "_beaten")
      end
    end
    p.setFlag(tier)
    p.speaker("clerk"); p.say("cup_champion_" .. tier)
    local pz = PRIZE[tier]
    local got = p.givePokemon(pz[1], pz[2])
    p.speaker(nil); p.say(got and ("prize_" .. tier) or "prize_full")
    if tier == "gold" then
      p.speaker("clerk"); p.say("summit_call")
      p.setFlag("summit_open")
    end
  end
end

return {
  kind = "quest",
  id = "e12",
  title = "Summit and Cups",
  type = "main",
  chapter = "E12",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "D4_out", x = -48, z = 170, label = "e12.where" },
  giver = "clerk",
  flags = { "asked", "bronze", "silver", "gold", "summit_open", "seen_trail", "seen_ridge", "seen_crown", "break1", "break2",
    "rockfall", "beat_orla", "done",
    "met_fenwick", "fos_helix", "fos_dome", "fos_root", "fos_claw", "rev_helix", "rev_dome", "rev_root", "rev_claw" }, -- postgame5: the FOSSIL REVIVER
  speakers = {
    rui = { name = "rui_name" },
    clerk = { name = "clerk_name", npc = "e12_clerk" },
    orla = { name = "orla_name", npc = "e12_orla" },
    brine = { name = "brine_name" }, cass = { name = "cass_name" }, tolly = { name = "tolly_name" },
    vane = { name = "vane_name" }, marrow = { name = "marrow_name" }, elsin = { name = "elsin_name" },
    kestrel = { name = "kestrel_name" }, ambrose = { name = "ambrose_name" },
    fenwick = { name = "fenwick_name", npc = "e12_fenwick" },
  },
  steps = {
    { id = "bronze", text = "step_bronze", flag = "bronze", where = { room = "D4_out", x = -48, z = 170 } },
    { id = "silver", text = "step_silver", flag = "silver", where = { room = "D4_out", x = -48, z = 170 } },
    { id = "gold", text = "step_gold", flag = "gold", where = { room = "D4_out", x = -48, z = 170 } },
    { id = "trail", text = "step_trail", flag = "seen_ridge", where = { room = "plus:e12_trail", x = 0, z = 200 } },
    { id = "ridge", text = "step_ridge", flag = "seen_crown", where = { room = "plus:e12_ridge", x = 0, z = -280 } },
    { id = "orla", text = "step_orla", flag = "done", where = { room = "plus:e12_crown", x = 0, z = -150 } },
  },
  typePuzzles = {
    { id = "e12p3", wired = true, obstacle = "e12_rockfall", type = "ROCK", room = "plus:e12_crown", at = "the crown's stair",
      what = "a ROCK-type POKeMON shoulders the rockfall aside", alt = "no ROCK type: the ORRE RANGERS' loan POKeMON" },
  },
  scripts = {
    -- postgame5: the FOSSIL REVIVER (DR. FENWICK, overlays/D4_out_e12) and the four fossil sites (umbral/E12Link)
    talk_fenwick = function(p)
      p.speaker("fenwick")
      if not p.flag("met_fenwick") then p.setFlag("met_fenwick"); p.say("fenwick_intro") end
      local held = {}
      for _, k in ipairs(FOSSIL_ORDER) do if p.flag("fos_" .. k) and not p.flag("rev_" .. k) then held[#held + 1] = k end end
      if #held == 0 then
        local all = true
        for _, k in ipairs(FOSSIL_ORDER) do if not p.flag("rev_" .. k) then all = false end end
        p.say(all and "fenwick_all" or "fenwick_none"); return
      end
      local opts = {}
      for i, k in ipairs(held) do opts[i] = "opt_" .. k end
      opts[#opts + 1] = "opt_cancel"
      local i = p.ask("fenwick_which", opts)
      local k = held[i or 0]
      if not k then p.say("fenwick_cancel"); return end
      p.say("fenwick_go")
      local fz = FOSSILS[k]
      local got = p.givePokemon(fz[1], fz[2])
      if not got then p.say("fenwick_full"); return end
      p.setFlag("rev_" .. k)
      p.say(got == "pc" and "fenwick_pc" or "fenwick_done") -- (six along: the host sends it to the PC)
    end,
    fos_helix = function(p) fossil(p, "helix") end,
    fos_dome = function(p) fossil(p, "dome") end,
    fos_root = function(p) fossil(p, "root") end,
    fos_claw = function(p) fossil(p, "claw") end,
    look_reviver = function(p) p.speaker(nil); p.say("reviver_look") end,
    cup_bronze = cup("bronze"),
    cup_silver = cup("silver", "bronze"),
    cup_gold = cup("gold", "silver"),
    talk_clerk = function(p)
      p.speaker("clerk")
      if p.flag("done") then p.say("clerk_after"); return end
      if not p.flag("asked") then p.setFlag("asked"); p.setQuest("active") end
      p.say(p.flag("gold") and "clerk_summit" or "clerk_board")
    end,
    cairn = function(p) p.speaker(nil); p.say("cairn_look") end,
    trail_closed = function(p) p.speaker(nil); if not (p.flag("summit_open") or p.flag("lq16.moment")) then p.say("trail_closed") end end,
    trail_in = function(p)
      if p.flag("seen_trail") then return end
      p.setFlag("seen_trail")
      if not scene(p, { { eye = { 0, 120, 330 }, at = { 0, 30, 60 }, hold = 0.5 },
          { on = "e12_cairn", frame = "wide", from = 15, secs = 2.0, hold = 0.3, say = "trail_in" } }) then
        p.speaker(nil); p.say("trail_in")
      end
    end,
    ridge_in = function(p)
      if p.flag("seen_ridge") then return end
      p.setFlag("seen_ridge")
      if not scene(p, { { eye = { 0, 120, 300 }, at = { 0, 40, 100 }, hold = 0.4 },
          { on = "e12_gale_a", frame = "medium", from = 20, secs = 1.8, hold = 0.3, say = "ridge_in" } }) then
        p.speaker(nil); p.say("ridge_in")
      end
    end,
    windbreak1 = function(p) p.speaker(nil); p.say(p.flag("break1") and "break_done" or "break_look") end,
    windbreak2 = function(p) p.speaker(nil); p.say(p.flag("break2") and "break_done" or "break_look") end,
    crown_in = function(p)
      if p.flag("seen_crown") then return end
      p.setFlag("seen_crown")
      if not scene(p, { { eye = { 0, 160, 260 }, at = { 0, 70, -120 }, hold = 0.5 },
          { on = "e12_orla", frame = "medium", from = 10, secs = 1.8, hold = 0.3, say = "crown_in" } }) then
        p.speaker(nil); p.say("crown_in")
      end
    end,
    talk_orla = function(p)
      p.speaker("orla")
      if p.flag("done") then p.say("orla_after"); return end
      if not p.flag("gold") then p.say("orla_wait"); return end
      p.say("orla_intro")
      local r = p.trainer("orla")
      if r ~= "won" then return end
      p.setFlag("beat_orla")
      p.speaker("orla"); p.say("orla_beaten")
      p.speaker("rui"); p.say("rui_orla")
      p.giveItem(68, 3) -- RARE CANDY x3
      p.giveItem(71, 1) -- PP MAX
      p.speaker(nil); p.say("e12_done")
      p.setFlag("done"); p.setQuest("done")
    end,
    look_crown = function(p) scene(p, { { eye = { 0, 160, 260 }, at = { 0, 70, -120 }, hold = 0.5 }, { on = "e12_orla", frame = "medium", from = 10, secs = 1.8, hold = 0.6 } }) end,
  },
}
