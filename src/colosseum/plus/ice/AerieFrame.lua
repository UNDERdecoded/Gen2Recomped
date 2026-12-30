-- COLOSSEUM+ CPLUS-AERIE2-2 (cpaerie2b, user 2026-12-26: "Make sure we're actually showing the ship"): THE AERIE II's FRAMING
-- ZONE on the Frostline Road. The ship is moored at the road's end (quests/cpaerie2.lua SHIP: road 520, 16450; its rim 115 u
-- up, its top ~218 u), but the road's foot camera looks down at Wes (pitch ~0.3-0.6 rad) - from anywhere near the tether the
-- hull sat above the top of the frame and only the lift showed. Inside the zone (on foot, THE AERIE II open, between NEAR and
-- FAR road units of the mooring point) the camera eases to a level, wider view (PITCH / DIST) so the whole hull reads over
-- the snow; leaving the zone (or riding) eases the player's own pitch / distance back (LegendLook's framing-camera rule).
-- One "-- cpaerie2b" line in ice/IceRegion.update calls M.update(st, f, dt, lx, lz). Pure helpers (M.zoneK) are tested in
-- tests/colosseum_cpaerie2b_test.lua. Original code.
local M = {}
M.OFF = false
M.SHIP = { x = 520, z = 16450 }
M.NEAR = 110          -- under the hull (the lift): the player's own camera (looking up from under the belly shows only it)
M.FAR = 900           -- beyond this the hull is small on the skyline anyway
M.PITCH = 0.1         -- rad: nearly level (the field's foot camera rests at 0.3-0.6)
M.DIST = 150
M.stats = { frames = 0, eased = 0 }

-- 0..1: how much of the framing applies at road distance d (full from NEAR + 60 to FAR - 200, eased at both ends)
function M.zoneK(d)
  if d <= M.NEAR or d >= M.FAR then return 0 end
  local a = math.min(1, (d - M.NEAR) / 60)
  local b = math.min(1, (M.FAR - d) / 200)
  return math.min(a, b)
end

local function open(s, f)
  local store = s and s.store
  if store and store:flag("cpcred1.seen") then return true end
  local ok, v = pcall(function() return f.flags:test(1144) end)
  return ok and v == true
end

function M.update(st, f, dt, lx, lz)
  if M.OFF or not (st and f and f.player and lx and lz) then return end
  local IR = package.loaded["src.colosseum.plus.ice.IceRegion"]
  local s = IR and IR.session
  M.stats.frames = M.stats.frames + 1
  local busy = f.battle or (f.events and (f.events.phase or f.events.box)) or (s and s.runner and s.runner:busy())
  local SC = package.loaded["src.colosseum.plus.scene.SceneCam"]
  if busy or (SC and SC.holds and SC.holds(f)) then return end   -- a scene / a battle owns the camera
  local k = 0
  if st.mode ~= "ride" and open(s, f) then
    k = M.zoneK(math.sqrt((lx - M.SHIP.x) ^ 2 + (lz - M.SHIP.z) ^ 2))
  end
  local e = math.min(1, (dt or 0) * 1.6)
  if k > 0 then
    if not M.saved then M.saved = { f.camDist or 95, f.camPitch or 0.3 } end
    local wantP = M.saved[2] + (M.PITCH - M.saved[2]) * k
    local wantD = M.saved[1] + (M.DIST - M.saved[1]) * k
    f.camPitch = (f.camPitch or 0.3) + (wantP - (f.camPitch or 0.3)) * e
    f.camDist = (f.camDist or 95) + (wantD - (f.camDist or 95)) * e
    M.stats.eased = M.stats.eased + 1
  elseif M.saved then
    f.camPitch = f.camPitch + (M.saved[2] - f.camPitch) * e
    f.camDist = f.camDist + (M.saved[1] - f.camDist) * e
    if math.abs(f.camDist - M.saved[1]) < 0.5 and math.abs(f.camPitch - M.saved[2]) < 0.01 then M.saved = nil end
  end
end

return M
