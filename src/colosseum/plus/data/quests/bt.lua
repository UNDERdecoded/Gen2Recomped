-- COLOSSEUM+ LEGENDS round 29: THE ORRE BATTLE HALL (post-game; COLOSSEUM_PLUS.md 19.42k; user-approved idea list 2026-12-22) at
-- CINDERSTEP, under Mt. Battle (its building on T0's east bank: rooms/cinderstep.lua; plus:bt_lobby, plus:bt_arena).
--   * the RECEPTIONIST: four formats - SINGLES, DOUBLES, the SHADOW CUP (only once-Shadow POKeMON, purified: Wes's own
--     work), RENTAL (the Hall lends three Lv 50 POKeMON, rotating by the day; Wes's party is held - plus/facility/BattleHall);
--     a STREAK of battles in the ARENA, seven to a set, the HALL CHIEF every seventh; a loss ends the streak (never a whiteout),
--     between battles Wes may REST (the streak kept for next time). Opponents rotate by the date and the streak.
--   * BATTLE POINTS: 1 a win, 3 more for a set; the BP COUNTER trades them for items; the STREAK BOARD keeps the bests.
--   * the arrival scene (SceneCam) in the lobby, the arena's (the court, the scoreboard, the REFEREE).
local OPEN = { credits = true }
local FORMATS = {
  { id = "singles", label = "SINGLES", t1 = { "s1", "s2", "s3", "s4", "s5" }, t2 = { "s6", "s7", "s8", "s9", "s10" }, chief = "cs" },
  { id = "doubles", label = "DOUBLES", t1 = { "d1", "d2", "d3", "d4", "d5" }, t2 = { "d6", "d7", "d8", "d9", "d10" }, chief = "cd" },
  { id = "shadow", label = "SHADOW CUP", t1 = { "s1", "s2", "s3", "s4", "s5" }, t2 = { "s6", "s7", "s8", "s9", "s10" }, chief = "cs" },
  { id = "rental", label = "RENTAL", t1 = { "r1", "r2", "r3", "r4", "r5" }, t2 = { "r1", "r2", "r3", "r4", "r5" }, chief = "cr" },
}
-- the RENTAL teams by the day's slot (PlusBattle.daySlot: 1 MON / THU, 2 TUE / FRI, 3 WED / SAT / SUN)
local RENTALS = {
  { { species = 59, level = 50 }, { species = 134, level = 50 }, { species = 103, level = 50 } },    -- ARCANINE, VAPOREON, EXEGGUTOR
  { { species = 68, level = 50 }, { species = 181, level = 50 }, { species = 227, level = 50 } },    -- MACHAMP, AMPHAROS, SKARMORY
  { { species = 143, level = 50 }, { species = 196, level = 50 }, { species = 130, level = 50 } },   -- SNORLAX, ESPEON, GYARADOS
}
-- the BP COUNTER (the disc's item rows)
local PRIZES = {
  { item = 64, bp = 4, label = "PROTEIN" }, { item = 65, bp = 4, label = "IRON" }, { item = 70, bp = 4, label = "ZINC" },
  { item = 69, bp = 8, label = "PP UP" }, { item = 68, bp = 16, label = "RARE CANDY" }, { item = 198, bp = 32, label = "SCOPE LENS" },
  { item = 196, bp = 32, label = "FOCUS BAND" }, { item = 186, bp = 48, label = "CHOICE BAND" }, { item = 200, bp = 48, label = "LEFTOVERS" },
}
local SET = 7
local function scene(p, flag, shots, opts)
  if p.scenePlay then return p.scenePlay(flag, shots, opts) end
  if flag and p.flag(flag) then return false end
  if flag then p.setFlag(flag) end
  for _, s in ipairs(shots) do if s.say then p.speaker(s.who); p.say(s.say) end end
  p.speaker(nil)
  return true
end
local function daynum(p) local d = tostring(p.today and p.today() or "0"):gsub("%D", ""); return tonumber(d) or 0 end
local function fit(p, fmt)
  local party = p.btParty and p.btParty() or {}
  local n, pure = 0, true
  for _, m in ipairs(party) do if not m.egg then n = n + 1; if not m.purified or m.shadow then pure = false end end end
  if fmt.id == "rental" then return nil end
  if n < (fmt.id == "doubles" and 2 or 3) then return "too_few" end
  if fmt.id == "shadow" and not pure then return "not_pure" end
  return nil
end
-- pure: the opponent of streak position `st` (0-based) on day `day`
local function opponent(fmt, st, day)
  local n = (st % SET) + 1
  if n == SET then return fmt.chief, n end
  local pool = (st >= SET) and fmt.t2 or fmt.t1
  return pool[((day + st * 3) % #pool) + 1], n
end
return {
  kind = "quest",
  id = "bt",
  title = "The Orre Battle Hall",
  type = "side",
  chapter = "E12",
  SET = SET, FORMATS = FORMATS, RENTALS = RENTALS, PRIZES = PRIZES, opponent = opponent,
  offer = OPEN,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:cinderstep", x = 225, z = 210, label = "bt.where" },
  giver = "host",
  flags = { "asked", "seen", "arena", "inrun", "set_any", "done" },
  speakers = { host = { name = "host_name", npc = "bt_host" }, clerk = { name = "clerk_name", npc = "bt_clerk" }, ref = { name = "ref_name", npc = "bt_ref" },
    medic = { name = "medic_name", npc = "bt_medic" }, rui = { name = "rui_name" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:bt_lobby", x = 0, z = -40 } },
    { id = "set", text = "step_set", flag = "set_any", where = { room = "plus:bt_lobby", x = 0, z = -40 } },
  },
  scripts = {
    -- the lobby, every arrival: a rental team collected (a crash / a quit mid-rental never strands the party); the scene once
    lobby_in = function(p)
      if p.btReturn and p.btReturn() then p.speaker("host"); p.say("rental_back") end
      if p.flag("inrun") then p.setFlag("inrun", false) end
      if p.flag("seen") then return end
      p.setFlag("seen")
      scene(p, nil, {
        { on = { "bt_host", "bt_desk" }, frame = "wide", from = 0, elev = 34, secs = 1.6, say = "lobby_1" },
        { on = { "bt_board", "bt_clerk" }, frame = "wide", from = -20, elev = 30, secs = 1.6, say = "lobby_2" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_lobby", who = "rui" },
      }, { title = "bt.scene_lobby" })
    end,
    talk_host = function(p)
      p.speaker("host")
      if not p.flag("asked") then p.say("host_1"); p.say("host_2"); p.setFlag("asked"); p.setQuest("active") end
      p.say("host_bp", { bp = tonumber(p.var("bp")) or 0 })
      local labels = {}
      for i, f in ipairs(FORMATS) do labels[i] = ("%s  (streak %d)"):format(f.label, tonumber(p.var("streak_" .. f.id)) or 0) end
      labels[#labels + 1] = "CANCEL"
      local i = p.choose("host_which", labels)
      local fmt = i and FORMATS[i]
      if not fmt then p.say("host_later"); return end
      local why = fit(p, fmt)
      if why then p.say("no_" .. why); return end
      p.say("rules_" .. fmt.id)
      if not p.yesno("host_ready") then p.say("host_later"); return end
      if fmt.id == "rental" then
        local slot = p.btDaySlot and p.btDaySlot() or 1
        if not (p.btRent and p.btRent(RENTALS[slot])) then p.say("rental_fail"); return end
        p.say("rental_given")
      end
      p.setFlag("inrun")
      p.setVar("fmt", fmt.id)
      if p.warp then p.warp("plus:bt_arena", 1) end
      if not p.flag("arena") then
        p.setFlag("arena")
        scene(p, nil, {
          { on = { "bt_ring_post_1", "bt_ring_post_4" }, frame = "wide", from = 0, elev = 40, secs = 1.8, say = "arena_1" },
          { on = { "bt_ref", "bt_scoreboard" }, frame = "medium", from = 10, elev = 20, secs = 1.4, say = "arena_2", who = "ref" },
        }, { title = "bt.scene_arena" })
      end
      local day = daynum(p)
      local st = tonumber(p.var("streak_" .. fmt.id)) or 0
      while true do
        local opp, n = opponent(fmt, st, day)
        p.heal()
        p.speaker("ref"); p.say("ref_battle", { n = n, streak = st })
        local r = p.trainer(opp)
        if r ~= "won" then
          p.speaker("ref"); p.say("ref_lost", { streak = st })
          st = 0
          p.setVar("streak_" .. fmt.id, 0)
          break
        end
        st = st + 1
        p.setVar("streak_" .. fmt.id, st)
        local best = tonumber(p.var("best_" .. fmt.id)) or 0
        if st > best then p.setVar("best_" .. fmt.id, st) end
        local bp = (tonumber(p.var("bp")) or 0) + 1 + (n == SET and 3 or 0)
        p.setVar("bp", bp)
        if n == SET then p.setFlag("set_any"); p.speaker("ref"); p.say("ref_set", { streak = st, bp = bp }) else p.speaker("ref"); p.say("ref_won", { streak = st, bp = bp }) end
        if not p.yesno("ref_go_on") then p.speaker("ref"); p.say("ref_rest", { streak = st }); break end
      end
      p.setFlag("inrun", false)
      if fmt.id == "rental" and p.btReturn then p.btReturn() end
      if p.warp then p.warp("plus:bt_lobby", 2) end
      p.speaker("host"); p.say("host_back", { bp = tonumber(p.var("bp")) or 0 })
    end,
    talk_clerk = function(p)
      p.speaker("clerk")
      local bp = tonumber(p.var("bp")) or 0
      p.say("clerk_hi", { bp = bp })
      local labels = {}
      for i, z in ipairs(PRIZES) do labels[i] = ("%s  %d BP"):format(z.label, z.bp) end
      labels[#labels + 1] = "CANCEL"
      local i = p.choose("clerk_which", labels)
      local z = i and PRIZES[i]
      if not z then p.say("clerk_bye"); return end
      if bp < z.bp then p.say("clerk_short", { bp = bp }); return end
      p.setVar("bp", bp - z.bp)
      p.giveItem(z.item, 1)
      p.say("clerk_done", { bp = bp - z.bp })
      p.setFlag("done")
    end,
    board = function(p, arg)
      p.speaker(nil)
      p.say("board", { s = tonumber(p.var("best_singles")) or 0, d = tonumber(p.var("best_doubles")) or 0, sh = tonumber(p.var("best_shadow")) or 0, r = tonumber(p.var("best_rental")) or 0 })
    end,
    talk_medic = function(p)
      p.speaker("medic")
      p.say("medic_1")
      if p.yesno("medic_ask") then p.heal(); p.say("medic_done") end
    end,
    door_card = function(p, arg) p.speaker(nil); p.say("door_card") end,
    talk_ref = function(p) p.speaker("ref"); p.say("ref_idle") end,
    talk_fan = function(p) p.speaker(nil); p.say(((tonumber(p.var("best_singles")) or 0) + (tonumber(p.var("best_doubles")) or 0) > 0) and "fan_b" or "fan_a") end,
  },
}