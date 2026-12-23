-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ ENEMY CAMPS round 1 (COLOSSEUM_PLUS.md 47): the camps' script api (one "-- camp1" line in PlusScript, after
-- SUMMON's), used by data/quests/camp1.lua (quest scripts have no `require`):
--   p.campReveal(id)        the first approach: a camera sweep of the camp, the cage, the lookout ("!")
--   p.campAlarm(id)         the lookout saw Wes: the bell, the "!" over the camp, the boss's shout (the camp on alert)
--   p.campLookout(id)       A at the tower's ladder / the lookout: climb up - unseen (no alarm: he is caught napping) or not
--   p.campGrunt(id, role)   the gate guard / the patrol (their sight battle or A)
--   p.campBoss(id)          the RING BOSS: intro scene, battle, the defeat and escape scene, the camp CLEARED
--   p.campCage(id)          the cage: guarded / the types it needs / the no-match hint / the BREAK scene / the freed captive
--                           joins (party, or the PC when six are along - said on screen), its memo, mark, the journal step
-- Every scene runs on SceneCam (p.scenePlay / p.shot: subjects, guarded eyes) with the scene lock; none can soft-lock (a
-- refused battle, a cancelled choice or a missing model ends the script with the camp as it was).

local D = require("src.colosseum.plus.enemycamp.CampData")

local M = {}
M.stats = { reveals = 0, alarms = 0, bosses = 0, breaks = 0, hints = 0, joined = 0, pc = 0 }

local function EC() return require("src.colosseum.plus.enemycamp.EnemyCamp") end
local function field(runner)
  local B = package.loaded["src.colosseum.plus.PlusBoot"]
  local s = B and B.active
  return s and s.field and s.field:field() or nil, s
end
local function typesOf(f, sp)
  local ok, t = pcall(function()
    local d = require("src.colosseum.battle.BattleApp").data(f)
    local row = d and d.summary and d.summary.species and d.summary.species[sp]
    return row and row.t
  end)
  return ok and t or nil
end
local function sound(f, id) pcall(function() require("src.colosseum.ColosseumAudio").play(id, f and f.cache) end) end
local function cry(f, sp) pcall(function() require("src.colosseum.field.Evo31").cry(f, sp) end) end

-- a camp-local point as a SceneCam subject (road units)
local function pt(c, u, v, y)
  local x, z = D.toRoad(c, c._roadX or 0, u, v)
  return { x = x, z = z, y = y, road = true, id = "camp1_pt_" .. c.id }
end
-- the bearing (world, deg) from a camp-local point toward the road side (the eye stands between the camp and the road)
local function roadSide(c)
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local st = RP and RP.state
  if not (st and st.frame and c._roadX) then return nil end
  local ax, az = st.frame:toWorld(D.toRoad(c, c._roadX, 0, 0))
  local bx, bz = st.frame:toWorld(D.toRoad(c, c._roadX, -100, 0))
  return math.deg(math.atan2(bx - ax, bz - az))
end

-- camp2: a CampData.SHOTS entry -> the SceneCam bearing (world deg) of its local eye direction
local function shotFrom(c, sh)
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local st = RP and RP.state
  if not (st and st.frame and c._roadX and sh) then return nil end
  local ax, az = st.frame:toWorld(D.toRoad(c, c._roadX, sh.at[1], sh.at[2]))
  local bx, bz = st.frame:toWorld(D.toRoad(c, c._roadX, sh.at[1] + sh.dir[1] * 50, sh.at[2] + sh.dir[2] * 50))
  return math.deg(math.atan2(bx - ax, bz - az))
end
local function shotOf(c, name, extra)
  local sh = D.SHOTS[name]
  local t = { on = pt(c, sh.at[1], sh.at[2], sh.at[3]), from = shotFrom(c, sh), elev = sh.elev, dist = sh.dist }
  for k, v in pairs(extra or {}) do t[k] = v end
  return t
end
M.shotFrom, M.shotOf = shotFrom, shotOf

function M.script(p, runner, th, host)
  local function put(name, fn) if p[name] == nil then p[name] = fn end end
  local function camp(id) local c = D.BY_ID[id]; if not c then error("camp1: no camp " .. tostring(id), 3) end; return c end
  local function fl(c, what) return D.flag(c, what) end
  local function npc(c, role) return D.npcId(c, role) end
  local function vars(c, extra)
    local v = { camp = c.title, mon = c.captive.name, cage = D.CAGES[c.cage].name, types = D.typeWords(c.cage), boss = c.boss.name, road = c.roadName }
    for k, x in pairs(extra or {}) do v[k] = x end
    return v
  end
  local function start(c)
    if p.quest() ~= "active" and p.quest() ~= "done" then p.setQuest("active") end
  end

  -- ---- the first approach ------------------------------------------------------------------------------------------------
  put("campReveal", function(id)
    local c = camp(id)
    if p.flag(fl(c, "seen")) or p.flag(fl(c, "cleared")) then return end
    M.stats.reveals = M.stats.reveals + 1
    local from = roadSide(c)
    p.scenePlay(fl(c, "seen"), {
      shotOf(c, "revealWide", { frame = "wide", say = "reveal_" .. c.id }),
      shotOf(c, "cage", { frame = "medium", secs = 1.8, say = "reveal_cage_" .. c.id }),
      shotOf(c, "look", { on = npc(c, "lookout"), frame = "medium", secs = 1.4, alert = npc(c, "lookout"), say = "reveal_look" }),
    }, { skip = true, title = c.title })
    start(c)
  end)

  -- ---- the lookout's alarm --------------------------------------------------------------------------------------------------
  put("campAlarm", function(id)
    local c = camp(id)
    if p.flag(fl(c, "alarm")) or p.flag(fl(c, "cleared")) or p.flag("beat_" .. D.trainerId(c, "lookout")) then return end
    p.setFlag(fl(c, "alarm"))
    M.stats.alarms = M.stats.alarms + 1
    local f = field(runner)
    sound(f, 0x47)
    p.speaker("look_" .. c.id)
    p.scenePlay(nil, {
      shotOf(c, "look", { on = npc(c, "lookout"), frame = "medium", alert = npc(c, "lookout"), shake = 0.25, say = "alarm_look", who = "look_" .. c.id }),
      shotOf(c, "camp", { frame = "wide", secs = 1.2, alert = npc(c, "guard"), say = "alarm_camp" }),
      shotOf(c, "boss", { on = npc(c, "boss"), frame = "medium", secs = 1.2, alert = npc(c, "boss"), say = "alarm_boss_" .. c.id, who = "boss_" .. c.id }),
    })
    p.speaker(nil)
    start(c)
  end)

  -- ---- the lookout, reached by the tower's ladder ---------------------------------------------------------------------------
  put("campLookout", function(id)
    local c = camp(id)
    local tid = D.trainerId(c, "lookout")
    if p.flag(fl(c, "cleared")) then return end
    if p.flag("beat_" .. tid) then p.speaker("look_" .. c.id); p.say("look_beaten"); p.speaker(nil); return end
    if not p.yesno("ladder_ask") then return end
    p.fade("out", 0.3); p.wait(0.2); p.fade("in", 0.3)
    p.speaker("look_" .. c.id)
    if p.flag(fl(c, "alarm")) then p.say("look_intro_alarm") else p.say("look_intro_sneak") end
    local r = p.trainer(tid)
    if r == "won" then p.say("look_after") end
    p.speaker(nil)
    start(c)
  end)

  -- ---- the gate guard / the patrol -------------------------------------------------------------------------------------------
  put("campGrunt", function(id, role)
    local c = camp(id)
    local tid = D.trainerId(c, role)
    if p.flag(fl(c, "cleared")) then return end
    p.speaker(role .. "_" .. c.id)
    if p.flag("beat_" .. tid) then p.say(role .. "_beaten"); p.speaker(nil); return end
    p.say(p.flag(fl(c, "alarm")) and (role .. "_intro_alarm") or (role .. "_intro"))
    local r = p.trainer(tid)
    if r == "won" then p.say(role .. "_after") end
    p.speaker(nil)
    start(c)
  end)

  -- ---- the RING BOSS --------------------------------------------------------------------------------------------------------
  put("campBoss", function(id)
    local c = camp(id)
    if p.flag(fl(c, "cleared")) then return end
    local bn = npc(c, "boss")
    local who = "boss_" .. c.id
    p.speaker(who)
    p.scenePlay(nil, {
      shotOf(c, "boss", { on = bn, frame = "medium", alert = bn, say = p.flag(fl(c, "alarm")) and ("boss_intro_alarm_" .. c.id) or ("boss_intro_" .. c.id), who = who }),
      shotOf(c, "bossTwo", { frame = "two", secs = 1.0, say = "boss_dare", who = who }),
    })
    local r = p.trainer(D.trainerId(c, "boss"))
    if r ~= "won" then p.speaker(who); p.say("boss_won"); p.speaker(nil); return end
    M.stats.bosses = M.stats.bosses + 1
    p.scenePlay(nil, {
      shotOf(c, "boss", { on = bn, frame = "medium", say = "boss_lose_" .. c.id, who = who }),
      shotOf(c, "camp", { frame = "wide", secs = 1.2, shake = 0.35, say = "boss_smoke" }),
    })
    -- the escape: the boss and his RINGHANDS run for the gate, a fade; the camp is CLEARED
    p.lock()
    local gx, gz = D.toRoad(c, c._roadX or 0, D.GATE_AT[1] - 30, 0)
    local f = field(runner)
    local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
    local st = RP and RP.state
    if st and st.frame then
      local wx, wz = st.frame:toWorld(gx, gz)
      p.walk(bn, wx, wz)
    end
    p.fade("out", 0.35)
    p.setFlag(fl(c, "cleared"))
    p.wait(0.3)
    p.fade("in", 0.35)
    p.unlock()
    p.speaker(nil)
    p.say("cleared", vars(c))
    p.giveItem(110, 1) -- NUGGET (the disc's item row by number)
    p.say("cage_hint_after", vars(c))
    local n = (p.var("cleared_n") or 0) + 1
    p.setVar("cleared_n", n)
    start(c)
  end)

  -- ---- the cage ------------------------------------------------------------------------------------------------------------
  put("campCage", function(id, arg)
    local c = camp(id)
    local cg = D.CAGES[c.cage]
    local v = vars(c)
    if p.flag(fl(c, "claimed")) then p.say("cage_empty", v); return end
    if not p.flag(fl(c, "cleared")) then p.say("cage_guarded", v); p.say("cage_needs", v); return end
    local f = field(runner)
    if not p.flag(fl(c, "broken")) then
      p.say("cage_look_" .. c.cage, v)
      p.say("cage_needs", v)
      local party = host.party and host.party() or {}
      local cands, why = D.candidates(c.cage, party, function(sp) return typesOf(f, sp) end)
      local pick
      if arg and arg.member then -- camp2: thrown at the cage: that POKeMON, no prompt
        for _, cd in ipairs(cands) do if cd.member == arg.member then pick = cd end end
        if not pick then p.say("cage_none", v); return end
      elseif #cands == 1 then
        if not p.yesno("cage_ask_one", vars(c, { helper = tostring(cands[1].member.name), type = cands[1].type })) then return end
        pick = cands[1]
      elseif #cands > 1 then
        local labels = {}
        for i, cd in ipairs(cands) do labels[i] = ("%s (%s)"):format(tostring(cd.member.name), cd.type) end
        labels[#labels + 1] = "CANCEL"
        local i = p.choose("cage_ask_many", labels, v)
        if not i or i > #cands then return end
        pick = cands[i]
      else
        M.stats.hints = M.stats.hints + 1
        p.say(why == "fainted" and "cage_none_fainted" or "cage_none", v)
        return
      end
      -- THE BREAK: the helper comes out, its move, the cage breaks, the captive steps out
      M.stats.breaks = M.stats.breaks + 1
      local helper = tostring(pick.member.name)
      local fxKind = cg.fx[pick.type] or "impact"
      p.lock(); p.wait(0.1); p.sceneBars(true)
      local cagePt = pt(c, D.CAGE_AT[1], D.CAGE_AT[2], 8)
      local sh0 = shotOf(c, "breakTwo", { frame = "two", secs = 0, wait = true, hold = 0.3 })
      sh0.from = shotFrom(c, D.SHOTS.breakTwo) -- (camp2: from the gate side, inside the ring - the lane the test keeps clear)
      p.shot(sh0)
      p.say("break_go", vars(c, { helper = helper }))
      local Anim = require("src.colosseum.plus.hm.HmAnim")
      local TP = require("src.colosseum.plus.puzzle.TypePuzzle")
      local x, y, z = nil, nil, nil
      do
        local rt = EC().rt
        local k = rt and rt.camps[c.id]
        if k then x, y, z = k.ground(D.CAGE_AT[1] - 6, D.CAGE_AT[2]) end
      end
      if x then
        local a = Anim.start(f, pick.member, { x, y + 6, z }, (TP.PHYSICAL[D.TYPE_IDS[pick.type]] and "smash") or "flash")
        a.hit, a.parts = true, {}
        a.kind = "camp1" -- (the motion row is chosen; no FLASH pulse over the screen - the cage's own effect plays)
        if a.actor then EC().fitActor(f, a.actor, pick.member.species) end -- camp2: the breaker at its field (follower) size
        cry(f, pick.member.species)
      end
      p.shot(shotOf(c, "cage", { frame = "medium", secs = 0.6, wait = true, hold = 0.1 }))
      p.wait(Anim.HIT_AT)
      EC().burst(c.id, fxKind, 60)
      sound(f, cg.sound or 0x44)
      if p.sceneShake then p.sceneShake(0.45, 0.6) end
      p.setFlag(fl(c, "broken"))
      p.wait(0.5)
      EC().burst(c.id, fxKind, 30)
      p.say("brk_" .. c.cage .. "_" .. pick.type:lower(), vars(c, { helper = helper }))
      p.wait(math.max(0.1, Anim.DURATION - Anim.HIT_AT - 0.4))
      -- the captive steps out
      EC().freeing = { id = c.id, t = 0 }
      p.wait(0.2)
      cry(f, c.captive.species)
      p.shot(shotOf(c, "freed", { frame = "two", secs = 1.4, wait = true, hold = 0.2 }))
      p.say("freed_" .. (c.captive.shadow and "shadow" or "plain"), v)
      p.sceneEnd(0.6); p.wait(0.7); p.sceneBars(false)
      p.unlock()
    end
    -- THE CAPTIVE JOINS (pending -> given -> claimed: a reload in between finishes it once, EnemyCamp.recoverPending)
    p.setFlag(fl(c, "pending"))
    local B = package.loaded["src.colosseum.plus.PlusBoot"]
    local s = B and B.active and B.active.store
    if s then pcall(s.save, s) end
    local okG, where = pcall(EC().give, f, c, s)
    if not okG or not where then
      p.say("join_failed", v)
      return
    end
    p.setFlag(fl(c, "claimed"))
    p.setFlag(fl(c, "pending"), false)
    if s then pcall(s.save, s) end
    local fr = EC().freeing
    if fr and fr.id == c.id then fr.joined = true end
    if where == "pc" then M.stats.pc = M.stats.pc + 1; p.say("join_pc", v) else p.say("join_party", v) end
    M.stats.joined = M.stats.joined + 1
    p.say("join_memo", vars(c, { mark = D.MARK }))
    if c.captive.shadow then p.say("join_shadow", v) end
    local n = (p.var("freed_n") or 0) + 1
    p.setVar("freed_n", n)
    if n >= #D.CAMPS and p.quest() ~= "done" then p.say("all_freed"); p.giveItem(109, 2); p.setQuest("done") -- STAR PIECE x2 (the disc's row 109)
    elseif p.quest() ~= "done" then p.setQuest("active") end
    EC().freeing = nil
  end)
end

return M
