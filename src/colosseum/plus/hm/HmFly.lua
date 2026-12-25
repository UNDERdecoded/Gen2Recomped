-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 8: FLY in the field (COLOSSEUM_PLUS.md 16.3 / 16.9, user decision D-G5).
--
-- Outdoors only (a disc town's outdoor room, a road segment, a + room with `outdoors = true`), keyboard F or
-- pad Y asks "Use FLY?" when the FLY badge and a POKeMON that knows the move are there; YES: the POKeMON
-- steps out (HmAnim) and the game's own WORLD MAP opens in the open road's FAST TRAVEL mode
-- (road/RoadNet: only places already visited can be picked; the journey cutscene of the vanilla map
-- carries Wes there). Indoors (interiors, gyms, caves, underwater, dark rooms) it is refused with the game's
-- message box. The POKeMON menu offers it too (hm/HmPartyMenu).
-- D-G5 (towns AND camps): towns are the world map's markers (built); camps (road stops with a rest
-- spot) need markers of their own on the map - the next step (16.13 gaps).

local M = {}
M.KEYS = { f = true }
M.PAD = "y"
M.stats = { asked = 0, flights = 0, refused = 0 }

-- pure: is this room outdoors? (user rule 2026-12-16: FLY never works inside houses, buildings, gyms, caves,
-- underwater or dark rooms.) Disc rooms: the exterior floors (`*_out`, `*_out_<n>`); + rooms: a road segment,
-- or an explicit `outdoors = true` in the room file (default false: halls, caves, underwater rooms)
function M.outdoors(rec)
  if not rec then return false end
  local def = rec.plusRoom
  if def then
    if def.underwater or def.dark then return false end
    if def.segment then return true end
    return def.outdoors == true
  end
  local n = rec.name or ""
  return n:match("_out$") ~= nil or n:match("_out_%d$") ~= nil
end

function M.trigger(session)
  local pf = session.field
  local f = pf:field()
  if not (f and f.player and f.events and pf:idle(f)) then return false end
  local Core = require("src.colosseum.plus.hm.HmCore")
  local content = session.watcher.content
  local hm = Core.def(content, "fly")
  if not hm then return false end
  if not M.outdoors(f.rec) then
    -- indoors: refused with the game's message box when someone knows FLY (silent otherwise)
    local knows = false
    local shop = f.scripts and f.scripts.shop
    for _, m in ipairs(shop and shop.st and shop.st.party or {}) do if Core.knows(m, hm.move) then knows = true end end
    if not knows then return false end
    M.stats.refused = M.stats.refused + 1
    M.stats.indoors = (M.stats.indoors or 0) + 1
    session.runner:start("hm.fly_indoors", { interactive = true, fn = function(p) p.say("hm.cant_here") end })
    return true
  end
  M.stats.asked = M.stats.asked + 1
  local HO = require("src.colosseum.plus.hm.HmObstacles")
  session.runner:start("hm.use_fly", { interactive = true, fn = function(p)
    local u = HO.canUse(session, f, "fly")
    local title = HO.hmTitleOf(content, hm)
    if not u.ok then local RC = require("src.colosseum.plus.ranger.RangerCall"); u = RC.standIn(session, f, p, "fly", u, title) or u; if u.declined then return end end -- ranger4: the RANGER CALL SOAR (the partner carries Wes to the FLY map)
    if not u.ok then
      M.stats.refused = M.stats.refused + 1
      if u.why == "no_badge" then p.say("hm.needs_badge", { move = title, badge = hm.badge })
      elseif u.why == "fainted" then p.say("hm.needs_awake", { move = title, mon = tostring(u.member and u.member.name) })
      else p.say("hm.needs_mon", { move = title }) end
      return
    end
    local mon = tostring(u.member.name)
    if not (u.ranger or p.yesno("hm.fly_ask", { move = title, mon = mon })) then return end -- ranger4
    p.say("hm.used", { mon = mon, move = title })
    local Anim = require("src.colosseum.plus.hm.HmAnim")
    local pl = f.player
    Anim.start(f, u.member, { pl.x, pl.y, pl.z }, "fly")
    p.wait(Anim.DURATION)
    M.stats.flights = M.stats.flights + 1
    M.open(session, f)
  end })
  return true
end

-- the world map in FAST TRAVEL mode (visited places only), from wherever Wes stands
function M.open(session, f)
  local Net = require("src.colosseum.plus.road.RoadNet")
  pcall(function() require("src.colosseum.plus.hm.HmFlyCamps").install() end) -- round 9: camps on the FLY map (D-G5)
  local E = f.events
  local tr = { mode = "fast", here = f.rec and f.rec.name, fly = true }
  E._plusTravel = tr
  Net.pending = tr
  E._plusTravelGo = true
  E.armed = false
  local ok, err = pcall(E.openMap, E)
  if not ok then pcall(function() session:toast("FLY: " .. tostring(err), 5) end) end
  return ok
end

return M
