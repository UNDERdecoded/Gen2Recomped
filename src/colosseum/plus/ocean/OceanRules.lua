-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ KYOGRE round 1: the DEEP OCEAN's rules (LQ05 "The Tide Cave", COLOSSEUM_PLUS.md, LQ05 as built). Pure:
-- no love, no session - the tests run them directly.
--   * THE JET MANIFOLD (the Kelp Steps): the remnant divers' current pump drives ONE jet; two valve wheels pick the
--     outlet (table lookup: "00" -> outlet); a current is live while its outlet is the manifold's;
--   * CURRENTS: a band carries whoever swims into it along its direction (speed u/s); an UNDERTOW sweeps Wes back to
--     its `back` point (the Blackwater maze: wrong water returns him to the last beacon, never a fall);
--   * THE DARK: the deep's pressure-dark; the circle Wes can see by the LEAD - a WATER type or a LIGHT / RADIANT /
--     IRIDESCENT POKeMON pushes it back (LightRules' tiers, read by the caller);
--   * SONAR: a ping at a buoy shows its beacon line bright for `show` s, then faint for good;
--   * THE SIPHON (the Mere Tunnel): the tunnel breathes - a PULL phase drags Wes back toward the cave's mouth unless
--     he holds in an AIR POCKET; a SLACK phase lets him swim on. Never a soft-lock: the pull only ever moves him back to
--     the previous pocket's side, and every phase comes round again.
--   * kyogre2: THE TIDE (HOLLOWMERE's mere breathes with the tunnel): a slow cycle; the TIDE BELL answers only at HIGH
--     water (M.tide); a wrong strike only fades - ring it again when the water stands high;
--   * kyogre2: THE BALLAST (the dome's ballast hall): three tanks, always exactly TWO flooded (the dome's water stays in
--     it): a pump station between two tanks moves the dry one across (M.ballast); a platform rises while its tank is
--     flooded. From every state every tank can be dried again from some station - never a soft-lock;
--   * kyogre2: THE PRESSURE LENSES (the takeover): three lenses; a LIGHT lead re-tunes the first two, the crown's last
--     one needs a RADIANT one (M.lensNeed).

local M = {}
local floor, min, max, sqrt = math.floor, math.min, math.max, math.sqrt

function M.rect(c) return { c.x0 or c[1], c.z0 or c[2], c.x1 or c[3], c.z1 or c[4] } end
function M.inRect(x, z, r, pad)
  pad = pad or 0
  return x >= min(r[1], r[3]) - pad and x <= max(r[1], r[3]) + pad and z >= min(r[2], r[4]) - pad and z <= max(r[2], r[4]) + pad
end

-- the manifold's outlet for valve readings (a, b each 0 / 1)
function M.outlet(man, a, b)
  if not man then return nil end
  local k = tostring(a and a ~= 0 and 1 or 0) .. tostring(b and b ~= 0 and 1 or 0)
  return (man.table or {})[k]
end
-- every outlet a manifold has, and the settings that reach it (for the board / the tests)
function M.settings(man)
  local out = {}
  for _, k in ipairs({ "00", "01", "10", "11" }) do
    local o = (man.table or {})[k]
    if o then out[o] = out[o] or {}; out[o][#out[o] + 1] = k end
  end
  return out
end

-- a current's step: where a swimmer at (x, z) is after dt (nil if not in the band)
function M.carry(cur, x, z, dt)
  local r = M.rect(cur)
  if not M.inRect(x, z, r) then return nil end
  local dx, dz = cur.dir[1], cur.dir[2]
  local l = sqrt(dx * dx + dz * dz)
  if l <= 0 then return nil end
  local s = (cur.speed or 110) * dt
  return x + dx / l * s, z + dz / l * s
end

-- the dark: the radius of Wes's sight by the lead (tier 0..3, water = a WATER type)
M.DARK = { none = 18, water = 46, light = 52, radiant = 78, irid = 96 }
function M.darkRadius(tier, water, radii)
  radii = radii or M.DARK
  local r = radii.none or M.DARK.none
  if water then r = max(r, radii.water or M.DARK.water) end
  tier = tier or 0
  if tier >= 3 then r = max(r, radii.irid or M.DARK.irid)
  elseif tier >= 2 then r = max(r, radii.radiant or M.DARK.radiant)
  elseif tier >= 1 then r = max(r, radii.light or M.DARK.light) end
  if water and tier >= 1 then r = r + 10 end
  return r
end
-- may the lead push the BLACKWATER back (a pressure wall that only a WATER type or a LIGHT POKeMON holds open)?
function M.pressureOk(tier, water) return (water == true) or (tier or 0) >= 1 end

-- sonar: 0..1 brightness of a pinged line `since` s after the ping (nil = never pinged -> 0)
function M.sonar(since, show)
  if not since then return 0 end
  show = show or 9
  if since < 0 then return 0 end
  if since < 0.4 then return since / 0.4 end
  if since < show then return 1 end
  return max(0.22, 1 - (since - show) / 2.5 * 0.78)
end

-- the siphon's phase at time t: "pull" (the tunnel draws back) or "slack"; and the seconds left in it
function M.siphon(sp, t)
  local period = sp.period or 7
  local pull = sp.pull or 3
  local ph = ((t + (sp.phase or 0)) % period + period) % period
  if ph < pull then return "pull", pull - ph end
  return "slack", period - ph
end
-- in an air pocket?
function M.pocketAt(sp, x, z)
  for _, pk in ipairs(sp.pockets or {}) do
    if (x - pk[1]) ^ 2 + (z - pk[2]) ^ 2 <= (pk[3] or 18) ^ 2 then return pk end
  end
  return nil
end
-- inside the siphon's water?
function M.inSiphon(sp, x, z)
  for _, r in ipairs(sp.rects or {}) do if M.inRect(x, z, M.rect(r)) then return true end end
  return false
end

-- a hit: hp lost by one member (a fraction of max HP, never a faint: leaves at least 1)
function M.hurt(m, frac)
  local mx = m.maxhp or m.maxHp or m.hpMax or (m.stats and m.stats.hp) or m.hp or 0
  local d = floor(mx * (frac or 0.06) + 0.5)
  if d < 1 then d = 1 end
  local hp = m.hp or 0
  if hp <= 1 then return 0 end
  return min(d, hp - 1)
end

-- the condition test on the + store (PlusCond-like, the subset the ocean data uses)
function M.test(c, store)
  if c == nil then return true end
  if c == false then return false end
  if type(c) ~= "table" then return true end
  if c.all then for _, x in ipairs(c.all) do if not M.test(x, store) then return false end end; return true end
  if c.any then for _, x in ipairs(c.any) do if M.test(x, store) then return true end end; return false end
  if c["not"] then return not M.test(c["not"], store) end
  if c.flag then
    local ok, v = pcall(store.flag, store, c.flag)
    v = ok and v or false
    if c.is == false then return not v end
    return v and true or false
  end
  if c.var then
    local ok, v = pcall(store.var, store, c.var)
    v = ok and v or nil
    if v == nil then v = c.default end
    if c.eq ~= nil then return v == c.eq end
    if c.ge ~= nil then return (tonumber(v) or 0) >= c.ge end
    return v ~= nil and v ~= 0
  end
  return true
end


-- ---- kyogre2: the tide --------------------------------------------------------------------------------------------
M.TIDE = { period = 36, high = 0.72 }
-- level in [-1, 1] at time t (s), its phase: "high" | "falling" | "low" | "rising"
function M.tide(t, period, high)
  period = period or M.TIDE.period
  high = high or M.TIDE.high
  local a = ((t or 0) % period) / period * 2 * math.pi
  local lv = math.sin(a)
  local rising = math.cos(a) > 0
  local ph
  if lv >= high then ph = "high" elseif lv <= -high then ph = "low" elseif rising then ph = "rising" else ph = "falling" end
  return lv, ph
end

-- ---- kyogre2: the ballast tanks -----------------------------------------------------------------------------------
M.TANKS = { "a", "b", "c" }
-- the dry tank after the pump station between tanks x and y ("a".."c"): the dry one crosses; else nothing moves
function M.ballast(dry, x, y)
  if dry == x then return y, true end
  if dry == y then return x, true end
  return dry, false
end
function M.flooded(dry, tank) return tank ~= dry end

-- ---- kyogre2: the pressure lenses -----------------------------------------------------------------------------------
-- the tier a lens needs (LightRules' tiers): 1 = LIGHT, 2 = RADIANT
function M.lensNeed(lens) return (lens and lens.radiant) and 2 or 1 end
function M.lensOk(lens, tier) return (tier or 0) >= M.lensNeed(lens) end

return M
