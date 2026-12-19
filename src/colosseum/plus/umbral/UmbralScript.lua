-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ UMBRAL round 1: what the Umbral Works' scripts (chapter E17, quests/e17.lua) may ASK about Light. Two hook
-- lines install it ("-- umbral1"): PlusScript's api (p.*) and PlusField's script host (h.*). READ ONLY: nothing here
-- changes a member, a Glow value or a tier (plus/umbral/LightSeam is the one seam to the Light system).
--
--   p.light()        -> { radiant, light, lead, leadName, best, bestName, bestTier }   the PARTY now (the puzzles: the
--                       Light POKeMON that steps forward is the lead if it is Light, else the strongest Light one)
--   p.lightOwned()   -> { radiant, light }   party + PC boxes (the chapter's gate, 21.2)
--   p.lightGate()    -> true / false        LightSeam.gateOk(p.lightOwned())
--   p.sound(id)      -> plays a disc sound row by reference (the takeover's chime)
-- UMBRAL round 2:
--   p.light().iridescent / .leadTier / .iridName   the IRIDESCENT count (tier 3, LIGHT r2), the LEAD's tier (P5's fog)
--   p.umbralPlace(x, z, facing?) -> Wes to a spot of the same room (P5's dead-end reset; a same-room warp hung the runner)
--   p.umbralMirrors() -> n   the room's GymMech14 mirrors back to their data states (P4's RESET LEVER; mirrors only -
--                       a latched junction lens stays lit, its flag is the save's)
-- UMBRAL round 3:
--   p.lightOverride() -> LightSeam.override + names { ok, radiant, light, need, why, crownName, side1Name, side2Name }
--                       (P6 THE FINAL OVERRIDE: a RADIANT at the crown + two LIGHT at the side lenses, together)
--   p.lightTiers()   -> { tier of member 1, 2, ... } (SQ63's Glow gift to the LIGHT ones; the gift itself is LIGHT's
--                       p.lightAward -> LightField.award)

local Seam = require("src.colosseum.plus.umbral.LightSeam")
local M = {}

-- the host side (PlusField's hostApi): the party and the PC, read only
function M.host(h, F)
  function h.umbralParty()
    local f = F()
    local shop = f and f.scripts and f.scripts.shop
    return shop and shop.st and shop.st.party or {}
  end
  function h.umbralBoxes()
    local f = F()
    local shop = f and f.scripts and f.scripts.shop
    local st = shop and shop.st
    if not st then return {}, {} end
    return type(st.pc33) == "table" and st.pc33 or {}, type(st.box19) == "table" and st.box19 or {}
  end
  function h.umbralName(m)
    if type(m) ~= "table" then return "" end
    if m.name and m.name ~= "" then return tostring(m.name) end
    return h.speciesName and h.speciesName(m.species) or ("#" .. tostring(m.species))
  end
  -- umbral2: every mirror of the room back to its data state (HmObstacles' state, GymMech14's mirrors)
  function h.umbralMirrors()
    local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
    local st = HO and HO.state
    if not (st and st.list) then return 0 end
    local n = 0
    for _, o in ipairs(st.list) do
      if o.kind == "mirror" and (o.state or 0) ~= (o.def.state or 0) then
        o.state = o.def.state or 0
        pcall(HO.refreshModel, st, o)
        n = n + 1
      end
    end
    if st.g14 then st.g14.beamT = 1 end
    return n
  end
  -- umbral2: put Wes back at a spot of the SAME room (P5's dead ends). Played: a same-room p.warp left the script runner
  -- waiting for an arrival that never came (the round-11 same-room warp note) - so the dead end moves Wes in place
  function h.umbralPlace(x, z, facing)
    local f = F()
    if not (f and f.player) then return false end
    local p = f.player
    p.x, p.z = x, z
    if facing then p.facing = facing end
    if f.partner then f.partner.x, f.partner.z = x, z + 8 end
    if f.camTarget then f.camTarget = { x, (p.y or 0) + 20, z } end
    if f.autoMove then f.autoMove = nil end
    return true
  end
  function h.umbralSound(id)
    local f = F()
    pcall(function() require("src.colosseum.ColosseumAudio").play(id, f and f.cache) end)
  end
end

-- the script side (PlusScript's api)
function M.script(p, host)
  function p.light()
    local party = host.umbralParty and host.umbralParty() or {}
    local pw = Seam.party(party)
    local out = { radiant = pw.radiant, light = pw.light, lead = pw.lead, bestTier = pw.bestTier }
    local function nm(i) return i and party[i] and host.umbralName and host.umbralName(party[i]) or nil end
    out.leadName = nm(pw.leadIx)
    out.best = pw.best
    -- the one that steps forward: the lead when it glows, else the strongest Light one
    if pw.lead >= 1 then out.stepIx, out.stepTier = pw.leadIx, pw.lead else out.stepIx, out.stepTier = pw.best, pw.bestTier end
    out.stepName = nm(out.stepIx)
    out.leadTier = pw.lead or 0
    out.iridescent = pw.iridescent or 0
    for i, m in ipairs(party) do
      local t = (type(m) == "table" and m.hp ~= nil and m.hp <= 0) and 0 or Seam.tier(m)
      if t >= 3 and not out.iridName then out.iridName = nm(i) end
    end
    out.bestName = nm(pw.best)
    -- the strongest RADIANT one (the purge) and the first LIGHT-only one (the ritual's partner)
    for i, m in ipairs(party) do
      local t = (type(m) == "table" and m.hp ~= nil and m.hp <= 0) and 0 or Seam.tier(m) -- a fainted one gives no light
      if t >= 2 and not out.radiantName then out.radiantName = nm(i) end
      if t == 1 and not out.lightName then out.lightName = nm(i) end
    end
    return out
  end
  function p.lightOwned()
    local party = host.umbralParty and host.umbralParty() or {}
    local boxes, side = {}, {}
    if host.umbralBoxes then boxes, side = host.umbralBoxes() end
    return Seam.owned(party, boxes, side)
  end
  function p.lightGate() return Seam.gateOk(p.lightOwned()) end
  -- umbral3: P6 THE FINAL OVERRIDE - the ritual rule as a lock (LightSeam.override: LightRules.ritualOk / radiantsNeeded)
  function p.lightOverride()
    local party = host.umbralParty and host.umbralParty() or {}
    local o = Seam.override(party)
    local function nm(i) return i and party[i] and host.umbralName and host.umbralName(party[i]) or "" end
    o.crownName = nm(o.crown)
    o.side1Name, o.side2Name = nm(o.sides[1]), nm(o.sides[2])
    return o
  end
  -- umbral3: each party member's tier, in party order (SQ63's Glow gift picks the LIGHT ones; read only)
  function p.lightTiers()
    local t = {}
    for i, m in ipairs(host.umbralParty and host.umbralParty() or {}) do t[i] = Seam.tier(m) end
    return t
  end
  function p.umbralMirrors() return host.umbralMirrors and host.umbralMirrors() or 0 end
  function p.umbralPlace(x, z, facing) return host.umbralPlace and host.umbralPlace(x, z, facing) or false end
  function p.sound(id) if host.umbralSound and type(id) == "number" then host.umbralSound(id) end end
end

return M
