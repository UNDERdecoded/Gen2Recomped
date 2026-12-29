-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ CINEMATICS: WALK-INS IN THE CAPTURE BEATS (cpgait3). The user (2026-12-27): "many of the pokemon in the capture
-- and chase scenes need better walking/running animations should be more relistic". The legendary is delivered onto its
-- mark by its own chase (CpcChase eases it in and the beat hard-cuts from it), but the hunters' Shadow Pokemon stood frozen
-- on their marks from the first frame. Now each one ARRIVES: it comes in along its facing (closing on the legendary),
-- decelerating on a linear speed ramp so it is on the mark before the hunters' first attack, brakes (the quadruped skids,
-- fore legs braced; the biped plants and leans back), then settles into its idle (CpcGait's eased gait weight lets the
-- idle clip show through). Phase by distance (no foot sliding), the ground followed along the approach.
--   QUADRUPED (houndoom): CpiChase.gait (CpcGait's walk / trot / gallop footfalls on CpiRig's quadruped legs) + its skid.
--   BIPED (tyranitar): CpcClips.biped (CpcGait's procedural heavy gait where no clips are authored) + the brake overlay.
-- Original code. -- cpgait3

local M = {}
local Gait = require("src.colosseum.plus.intro.CpcGait")
local Clips = require("src.colosseum.plus.intro.CpcClips")
local sqrt, min, max = math.sqrt, math.min, math.max

M.ON = true -- false = the old frozen hunters (before sheets)
M.KIND = { houndoom = "quad", tyranitar = "biped", skarmory = "flier" } -- cptrail6: + skarmory (flies in and lands)
M.V0 = { houndoom = 34, tyranitar = 13, skarmory = 40 } -- (cptrail6: skarmory glides in at 40) the speed (u/s) it comes in at (houndoom charges in at a gallop, tyranitar a heavy jog) (h1: 26 / 10 covered too little ground to read in the wide openings)
M.ARRIVE = 0.19 -- the share of the beat by which it stands on its mark (the hunters' first attack window opens at ~0.17, its shadow beams leave the mark from ~0.22)
M.SETTLE = 0.8 -- s after the arrival while the gait weight eases out (then no ops: the plain idle)
M.stats = { calls = 0 }

local function clamp(x, a, b) return x < a and a or (x > b and b or x) end
local function smooth(a, b, x) local t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t) end

function M.active(who) return M.ON and not Gait.OFF and M.KIND[who] ~= nil end

-- the approach at time t (s) over T (s) from speed v0: the distance still to go and the speed (a linear ramp down to 0)
function M.profile(t, T, v0)
  local q = clamp(t / max(T, 1e-3), 0, 1)
  local D = v0 * T / 2
  return D * (1 - q) * (1 - q), v0 * (1 - q), D
end

-- cptrail6: the FLIER's landing (skarmory; GAIT-4 item 3). It glides down along its facing on the same speed ramp, beating
-- its wings (a quick downstroke, a slower recovery; the body lifts on each downstroke), body pitched forward and legs tucked
-- back; then it FLARES (nose up, wings cupped forward, faster back-beats, tail fanned down, legs swung forward to reach the
-- ground), touches down on its mark (a crouch that absorbs the landing), holds its wings up for balance with a last beat or
-- two and FOLDS them (the aim weight eases out into the clip's own folded idle). Wings = CpcGait.WING / WING_FAN (all four
-- blade chains per side turn together). Flap / landing moments go to CpcFx5.emit (nil hook in the game).
M.FLY = { skarmory = { alt = 1.7, hz = 2.4, hzF = 4.4, flare = 0.6, pitch = -0.55, pitchF = 0.24, legT = 0.95, legF = -0.5,
  legs = { 24, 49 }, tail = 45, crouch = 0.07 } }
local WD = { up = { 0.5, 0.82, -0.2 }, dn = { 0.8, -0.56, 0.2 }, flare = { 0.7, 0.4, 0.55 }, bal = { 0.8, 0.58, -0.12 } } -- its LEFT wing (model space, +x = its left, +z forward)
local function nrm(v) local l = sqrt(v[1] * v[1] + v[2] * v[2] + v[3] * v[3]); return { v[1] / l, v[2] / l, v[3] / l } end
local function mix(a, b, t) return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t } end
-- the stroke s (1 = wings up .. 0 = down) at wing phase f (0..1): the downstroke over the first 42 %, the recovery after
function M.stroke(f)
  f = f - math.floor(f)
  if f < 0.42 then return 0.5 + 0.5 * math.cos(math.pi * f / 0.42) end
  return 0.5 - 0.5 * math.cos(math.pi * (f - 0.42) / 0.58)
end
local function flyIn(spec, who, H, lt, d, mem, key, fh, at)
  local F = M.FLY[who]
  local T = M.ARRIVE * d
  local q = clamp(lt / max(T, 1e-3), 0, 1)
  local rest, v = M.profile(lt, T, M.V0[who] or 30)
  local m = mem[key]
  if not m or lt < m.t then m = { t = 0, ph = 0, n = 0, landed = false }; mem[key] = m end
  local Fx = package.loaded["src.colosseum.plus.intro.CpcFx5"]
  while m.t < lt do
    local h = min(1 / 60, lt - m.t)
    local qq = clamp(m.t / max(T, 1e-3), 0, 1)
    local hz = (m.t < T) and (F.hz + (F.hzF - F.hz) * smooth(F.flare - 0.1, F.flare + 0.1, qq)) or F.hzF * 0.75 * (1 - smooth(T + 0.3, T + 0.6, m.t))
    local ph0 = m.ph
    m.ph = m.ph + h * hz
    m.t = m.t + h
    if math.floor(m.ph) > math.floor(ph0) and Fx and Fx.emit and (Fx.on and Fx.on() or Fx.onFx) then Fx.emit("flap", who, nil, H / 12) end -- a downstroke starts (cptrail7: game hears it too)
    if not m.landed and m.t >= T then m.landed = true; if Fx and Fx.emit and (Fx.on and Fx.on() or Fx.onFx) then Fx.emit("land", who, nil, H / 12) end end -- cptrail7
  end
  local fl = smooth(F.flare - 0.08, F.flare + 0.14, q) * (1 - smooth(T, T + 0.3, lt)) -- the flare
  local post = lt >= T
  local wA = 1 - smooth(T + 0.25, T + M.SETTLE, lt) -- the wings' aim weight (0 = the clip's folded idle)
  local s = M.stroke(m.ph)
  local alt = F.alt * H * (1 - q) ^ 1.7
  local crouch = post and smooth(T, T + 0.1, lt) * (1 - smooth(T + 0.1, T + 0.5, lt)) or 0
  local air = 1 - smooth(0.85, 1, q)
  local bob = 0.035 * H * math.sin(2 * math.pi * m.ph) * air
  local p = { at[1] - fh[1] * rest, at[2] + alt + bob - crouch * F.crouch * H, at[3] - fh[3] * rest }
  local pitch = post and (F.pitchF * (1 - smooth(T, T + 0.4, lt)) - 0.12 * crouch) or (F.pitch + (F.pitchF - F.pitch) * fl)
  -- the wing direction: the stroke, cupped forward in the flare, held up for balance after touchdown
  local dir = mix(WD.dn, WD.up, s)
  local dF = nrm({ WD.flare[1], WD.flare[2] + (s - 0.5) * 0.9, WD.flare[3] })
  dir = mix(dir, dF, fl)
  if post then dir = mix(nrm({ WD.bal[1], WD.bal[2] + (s - 0.5) * 0.6 * (1 - smooth(T + 0.3, T + 0.6, lt)), WD.bal[3] }), dir, 1 - smooth(T, T + 0.2, lt)) end
  dir = nrm(dir)
  -- the legs: tucked back in the glide, swung forward in the flare, planted under the body at touchdown
  local leg = F.legT + (F.legF - F.legT) * smooth(0.5, 0.82, q)
  leg = leg * (1 - smooth(0.9, 1.0, q))
  if post then leg = -0.25 * crouch end -- (the shins take the crouch)
  local tail = post and -0.3 * (1 - smooth(T, T + 0.5, lt)) or (0.15 - 0.6 * fl)
  local fx = {
    { "aim", "wingL", dir, wA }, { "aim", "wingR", { -dir[1], dir[2], dir[3] }, wA },
    { "bend", F.legs[1], leg, { 1, 0, 0 } }, { "bend", F.legs[2], leg, { 1, 0, 0 } },
    { "bend", F.tail, tail, { 1, 0, 0 } },
  }
  spec.fx = fx
  spec.fwd, spec.up = Gait.frame(fh, 0, pitch)
  spec.rigFix = who
  spec.pos = p
  spec.walkIn = { rest = rest, v = v, w = wA, brake = fl, alt = alt, stroke = s, flare = fl, kind = "flier" }
  return true
end
M.flyIn = flyIn

-- lay the walk-in onto a hunter's actor spec (pos / fwd / up / fx) at beat time lt of a beat lasting d seconds.
-- spec.pos = the mark, spec.fwd = its facing; mem = the shot's memory table, key = a unique key, gAt(x, z) = ground height | nil
function M.apply(spec, who, H, lt, d, mem, key, gAt)
  if not M.active(who) then return false end
  local T = M.ARRIVE * d
  if lt > T + M.SETTLE then return false end
  M.stats.calls = M.stats.calls + 1
  local v0 = M.V0[who] or 12
  local f = spec.fwd
  local fl = sqrt(f[1] * f[1] + f[3] * f[3])
  local fh = { f[1] / max(fl, 1e-6), 0, f[3] / max(fl, 1e-6) }
  local at = spec.pos
  if M.KIND[who] == "flier" then return flyIn(spec, who, H, lt, d, mem, key, fh, at) end -- cptrail6
  local rest, v = M.profile(lt, T, v0)
  local p = { at[1] - fh[1] * rest, at[2], at[3] - fh[3] * rest }
  if gAt then p[2] = at[2] + (gAt(p[1], p[3]) - gAt(at[1], at[3])) end -- (relative: the mark itself stays exact)
  -- the gait state, stepped from the beat's start (phase by distance)
  local m = mem[key]
  if not m or lt < m.t then m = { t = 0, G = Gait.fresh(who, H, v0) }; mem[key] = m end
  local reachQ = nil
  local CH
  if M.KIND[who] == "quad" then
    local okC, c = pcall(require, "src.colosseum.plus.intro.CpiChase")
    CH = okC and c or nil
    local G = CH and CH.GAIT and (CH.GAIT[who] or CH.GAIT.raikou)
    reachQ = G and G.reach or nil
  end
  while m.t < lt do
    local h = min(1 / 60, lt - m.t)
    local _, vv = M.profile(m.t, T, v0)
    Gait.advance(m.G, h, vv, who, H, reachQ)
    m.t = m.t + h
  end
  local G = m.G
  local q = clamp(lt / max(T, 1e-3), 0, 1)
  local brake = smooth(0.55, 0.95, q) * (1 - smooth(T, T + 0.45, lt)) -- the skid / plant over the last of the approach
  spec.step = { x = p[1], y = p[2], z = p[3], face = math.atan2(fh[1], fh[3]), v = v, w = (M.KIND[who] == "quad") and 1 - smooth(0, 0.35, brake) or 1, G = m.G } -- cpcanim2: its feet are placed on the ground (CpcAct); the skid keeps its pose
  if M.KIND[who] == "quad" then
    if not CH then return false end
    local brakeQ = clamp((lt - 0.55 * T) / max(1e-3, 0.45 * T + 0.45), 0, 1) -- cpgait4: the skid clip's phase (monotonic: skid -> settle square)
    local fx = CH.gait(who, G.ph, G.w, { g = G.u, brake = brake, brakeQ = brakeQ })
    spec.fx = fx
    spec.up = { -fh[1] * 0.12 * brake, 1, -fh[3] * 0.12 * brake } -- (nose dips into the skid)
  else
    local acc = (lt < T) and -(v0 / max(T, 1e-3)) or 0
    local fx, body = Clips.biped(who, G, H, { acc = acc * (1 - smooth(T, T + 0.3, lt)) })
    spec.fx = fx
    spec.fwd, spec.up = Gait.frame(fh, body.roll or 0, body.pitch or 0)
    p[2] = p[2] + (body.dy or 0)
    local sd = { fh[3], 0, -fh[1] }
    p[1], p[3] = p[1] + sd[1] * (body.side or 0), p[3] + sd[3] * (body.side or 0)
  end
  spec.rigFix = who
  spec.pos = p
  spec.walkIn = { rest = rest, v = v, w = G.w, brake = brake } -- (tests / harness log)
  return true
end

return M
