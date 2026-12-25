-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ RANGER round 1 (COLOSSEUM_PLUS.md 49.5): the RANGER REACH AUDIT - pure Lua over the loaded + content (no
-- love.*; tests/colosseum_ranger1_test.lua and scratch tools drive it). The user's rule (2026-12-24): every ranger call
-- is unlocked BEFORE the first place that needs it, and nothing soft-locks a player with no POKeMON that can learn an HM.
--   1. coverage   every HM (StrengthReach34.HM_ORDER) and every obstacle kind an HM crosses has a call
--   2. order      a call backing up HM n unlocks at stage <= n (its spot quest opens with badge n); a no-HM call
--                 (relay / jet / bramble) unlocks at or before the stage of every room that holds its obstacle
--   3. spots      each spot opens at its calls' stage, in a place open by then (roads R1-R9 from the start; R10-R14 with
--                 their chapter's badge), its room needs no call of its own to reach
--   4. rooms      for every staged + room with ground: what the HM set of its stage reaches, the CALL set of that stage
--                 reaches too (hm/StrengthReach34.reach, the same flood + blockers; the no-HM ranger obstacles block
--                 unless their call is held) -> a missing target is a soft-lock for a player without HM users
--   5. map        one row per obstacle in every + room (kind, the HM, the call, the room's stage, ok / why)
-- The Victory Road (CPLUS-LEAGUE) rooms join through M.STAGES ("^plus:vr_" = stage 9: every HM and every call).

local R = require("src.colosseum.plus.hm.StrengthReach34")
local Calls = require("src.colosseum.plus.ranger.RangerCalls")

local M = {}
M.RANGER_KINDS = { relay = true, jet = true, bramble = true }
-- the stage of the rooms StrengthReach34 does not stage (post-credits chapters, roads): the badge their chapter opens with
M.STAGES = {
  { "^plus:road_r[1-9]$", 0 }, { "^plus:road_r10$", 5 }, { "^plus:road_r11$", 7 }, { "^plus:road_r12$", 6 }, { "^plus:road_r1[34]$", 8 },
  { "^plus:gym5_", 5 }, { "^plus:e4_", 5 }, { "^plus:cinder", 5 },
  { "^plus:gym6_", 6 },
  { "^plus:gym7_", 7 }, { "^plus:e5_", 7 }, { "^plus:saltwind", 7 }, { "^plus:sea_", 7 }, { "^plus:whirl_", 7 },
  { "^plus:gym8_", 8 }, { "^plus:e6_", 8 }, { "^plus:lq09_", 8 },
  { "^plus:vr_", 9 }, { "^plus:league_", 9 },
}
M.POST = 8 -- any other unstaged + room: post-credits, every badge assumed (optional content)
M.OVERLAY_STAGE = 0 -- ranger4: an unstaged disc room's overlay (open from the start; a `when` badge raises an entity's stage)

function M.stageOf(id)
  local s, main = R.stageOf(id)
  if s then return s, main end
  for _, row in ipairs(M.STAGES) do if tostring(id):match(row[1]) then return row[2], row[1] == "^plus:vr_" end end
  return nil
end

-- the call an obstacle needs (nil = not a field-move matter: signs, puzzles, quest gates)
function M.callOf(room, o)
  local c = Calls.forKind(o.kind)
  if c then return c end
  local need = R.needOf(room, o) -- (a gate a boulder's switch opens: STRENGTH)
  if need then return Calls.forHm(need) end
  return nil
end

-- ranger3: the badge an obstacle's `when` needs (an obstacle that only exists from badge N sits at stage >= N): the
-- highest hm.badge_N flag that must hold (all / plain conditions; an `any` branch counts only if every branch has one)
function M.whenStage(w)
  if type(w) ~= "table" then return nil end
  if type(w.flag) == "string" and w.is ~= false then local n = tonumber(w.flag:match("^hm%.badge_(%d)$")); if n then return n end end
  if type(w.all) == "table" then local best; for _, c in ipairs(w.all) do local n = M.whenStage(c); if n and (not best or n > best) then best = n end end; return best end
  if type(w.any) == "table" then local low; for _, c in ipairs(w.any) do local n = M.whenStage(c); if not n then return nil end; if not low or n < low then low = n end end; return low end
  return nil
end

-- the no-HM ranger obstacles as blockers for a call set
local function extraFor(calls)
  return function(room)
    local out = {}
    for _, o in ipairs(room.obstacles or {}) do
      if M.RANGER_KINDS[o.kind] then
        local c = Calls.forKind(o.kind)
        if not (c and calls[c.id]) then
          if o.w then local w, d = o.w / 2, (o.d or o.w) / 2; out[#out + 1] = { o.x - w, o.z - d, o.x + w, o.z + d }
          else out[#out + 1] = { x = o.x, z = o.z, r = o.r or 12 } end
        end
      end
    end
    return out
  end
end
M.extraFor = extraFor

-- reach with a CALL set (the HMs the calls stand in for + the ranger obstacles)
function M.reachCalls(room, calls)
  return R.reach(room, Calls.hmsOf(calls), { extra = extraFor(calls) })
end
-- reach with an HM set where the ranger obstacles are crossed by the party (a POKeMON with the move: the HM player)
function M.reachHms(room, hms, stage)
  return R.reach(room, hms, { extra = extraFor(Calls.setAt(stage)) })
end

-- 1 + 2 + 3: the static rules
function M.rules()
  local bad = {}
  for i, hm in ipairs(R.HM_ORDER) do
    local c = Calls.forHm(hm)
    if not c then bad[#bad + 1] = "coverage: no call for HM " .. hm
    elseif c.stage > i then bad[#bad + 1] = ("order: call %s unlocks at stage %d, after HM %s (stage %d)"):format(c.id, c.stage, hm, i) end
  end
  for _, k in ipairs({ "crack", "boulder", "crevice", "stepslot", "water", "deep", "shaft", "climb" }) do
    if not Calls.forKind(k) then bad[#bad + 1] = "coverage: no call for obstacle kind " .. k end
  end
  if not Calls.forRoom("dark") then bad[#bad + 1] = "coverage: no call for dark rooms (FLASH)" end
  if not Calls.forRoom("fog") then bad[#bad + 1] = "coverage: no call for fog rooms (DEFOG)" end
  for _, c in ipairs(Calls.CALLS) do
    local s = Calls.SPOTS[c.spot]
    if not s then bad[#bad + 1] = "spot: call " .. c.id .. " has no spot"
    else
      if s.stage > c.stage then bad[#bad + 1] = ("spot: %s opens at stage %d, after its call %s (%d)"):format(c.spot, s.stage, c.id, c.stage) end
      local badge = type(s.offer) == "table" and s.offer.flag and tonumber(tostring(s.offer.flag):match("hm%.badge_(%d)"))
      if badge and badge > c.stage then bad[#bad + 1] = ("spot: %s's quest opens with badge %d, after call %s (stage %d)"):format(c.spot, badge, c.id, c.stage) end
      if type(s.room) == "string" and s.room:sub(1, 5) == "plus:" then
        local rs = M.stageOf(s.room)
        if rs and rs > s.stage then bad[#bad + 1] = ("spot: %s stands in %s (stage %d), not open at its stage %d"):format(c.spot, s.room, rs, s.stage) end
      end
    end
  end
  return bad
end

-- 4 + 5: the rooms. -> { map = rows, violations = { strings }, rooms = n, checked = n }
function M.audit(c, opts)
  opts = opts or {}
  local out = { map = {}, violations = {}, rooms = 0, checked = 0, byCall = {} }
  for _, s in ipairs(M.rules()) do out.violations[#out.violations + 1] = s end
  local ids, rooms = {}, {}
  for id, r in pairs(c.rooms or {}) do ids[#ids + 1] = id; rooms[id] = r end
  -- ranger4: the OVERLAYS too (+ entities on disc rooms: towns, outposts, gyms) - "overlay:<disc room>", staged by the
  -- disc room's StrengthReach34 stage, else 0 (a disc place is open from the start; an entity's `when` badge raises it)
  for did, ov in pairs(c.overlays or {}) do
    if type(ov) == "table" and type(ov.obstacles) == "table" and #ov.obstacles > 0 then
      local id = "overlay:" .. tostring(did)
      ids[#ids + 1] = id
      rooms[id] = { obstacles = ov.obstacles, dark = ov.dark, fog = ov.fog, _rgOverlay = true, _rgDisc = did }
    end
  end
  table.sort(ids)
  out.overlays = 0
  for _, id in ipairs(ids) do
    local room = rooms[id]
    local stage, main = M.stageOf(id)
    if room._rgOverlay then stage, main = (M.stageOf(room._rgDisc) or M.OVERLAY_STAGE), false; out.overlays = out.overlays + 1 end -- ranger4
    local st = stage or M.POST
    local any = false
    for _, o in ipairs(room.obstacles or {}) do
      local call = M.callOf(room, o)
      if call then
        any = true
        local ok, why = true, nil
        local ost = math.max(st, M.whenStage(o.when) or 0) -- ranger3: an obstacle shown only from badge N
        if call.stage > ost then
          -- held later than the room opens: fine only if the room's targets do not need it (checked in 4); a ranger-only
          -- obstacle earlier than its call is always flagged
          if M.RANGER_KINDS[o.kind] then ok, why = false, ("ranger obstacle before its call (room stage %d < %d)"):format(st, call.stage)
          else why = ("optional until stage %d"):format(call.stage) end
        end
        out.map[#out.map + 1] = { room = id, stage = stage, main = main, id = o.id, kind = o.kind, call = call.id, hm = call.hm, ok = ok, why = why }
        out.byCall[call.id] = (out.byCall[call.id] or 0) + 1
        if not ok then out.violations[#out.violations + 1] = id .. ":" .. tostring(o.id) .. " " .. why end
      end
    end
    for _, need in ipairs({ "dark", "fog" }) do
      if room[need] then
        any = true
        local call = Calls.forRoom(need)
        out.map[#out.map + 1] = { room = id, stage = stage, main = main, id = need, kind = need, call = call and call.id, hm = call and call.hm, ok = true,
          why = call and call.stage > st and ("optional until stage %d"):format(call.stage) or nil }
        if call then out.byCall[call.id] = (out.byCall[call.id] or 0) + 1 end
      end
    end
    if any then out.rooms = out.rooms + 1 end
    if room._rgOverlay then goto continue end -- ranger4: an overlay (disc ground: no assembled floor to reach-check)
    -- 4: the reach comparison (rooms with an assembled ground only)
    if any and stage and type(room.ground) == "table" and not opts.noReach then
      out.checked = out.checked + 1
      local rh = M.reachHms(room, R.hmSet(math.min(stage, #R.HM_ORDER)), stage)
      local rc = M.reachCalls(room, Calls.setAt(stage))
      if rh and rc then
        local got = {}
        for _, t in ipairs(rc.targets) do if t.reached then got[t.kind .. ":" .. tostring(t.id)] = true end end
        for _, t in ipairs(rh.targets) do
          local k = t.kind .. ":" .. tostring(t.id)
          if t.required and t.reached and not got[k] then out.violations[#out.violations + 1] = ("%s (stage %d): %s reached with the HMs but not with the calls"):format(id, stage, k) end
        end
      end
    end
    ::continue::
  end
  return out
end

-- a text report (scratch tools / the doc's table)
function M.report(a)
  local lines = {}
  lines[#lines + 1] = ("RANGER REACH AUDIT: %d rooms with field obstacles, %d reach-checked, %d violations (%d overlay rooms walked)"):format(a.rooms, a.checked, #a.violations, a.overlays or 0) -- ranger4: + overlays
  local ids = {}
  for id, n in pairs(a.byCall) do ids[#ids + 1] = id .. "=" .. n end
  table.sort(ids)
  lines[#lines + 1] = "obstacles per call: " .. table.concat(ids, " ")
  for _, v in ipairs(a.violations) do lines[#lines + 1] = "VIOLATION " .. v end
  for _, r in ipairs(a.map) do
    lines[#lines + 1] = ("%-24s st=%-3s %-2s %-18s %-9s -> %-6s %s%s"):format(r.room, tostring(r.stage or "post"), r.main and "M" or "",
      tostring(r.id), r.kind, tostring(r.call), r.ok and "ok" or "BAD", r.why and (" (" .. r.why .. ")") or "")
  end
  return table.concat(lines, "\n")
end

return M
