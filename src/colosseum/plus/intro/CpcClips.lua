-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ CINEMATICS: AUTHORED GAIT CLIPS ON THE DISC SKELETONS (cpgait2). The user (2026-12-27): "If the in game walking
-- animations aren't good enough rig them with new high quality sprinting animations and others etc". No chase model has
-- a walk / run row on the disc (cpgait1), so the hero runners now play ORIGINAL keyframe clips made in Blender
-- (CpcClipData.lua: our own curves keyed by role, sampled N times a cycle) - laid over the idle clip as CpiRig ops, on the
-- model's own joints (CpcGait.RIG + CpiRig's rig). CpcGait stays the fallback (species without clips, CpcGait.CLIPS =
-- false = the cpgait1 look).
--   BIPEDS (groudon, regirock, regice, registeel, deoxys): walk / run / sprint cycles blended by speed (CpcGait's eased
--   walk/run share u and sprint share s), + overlays: turn (side-bend + look into the curve, tail out), accel (lean in),
--   brake (feet planted ahead, trunk back), and the leap clip (crouch, push off, tuck, reach, land squash) over a jump.
--   QUADRUPEDS (raikou, entei, suicune): walk (lateral four-beat) / trot (diagonal) / gallop (rotary, gathered +
--   extended suspensions with spine flex / extension) blended by CpcGait's gait value g, + the turn overlay.
-- Channels (radians unless noted): <leg>.z = the foot fore/aft under the hip in reach units (+1 = full reach ahead; the
-- stance segment is LINEAR so the phase-by-distance keeps the planted foot still), <leg>.fold = knee / hock / carpal tuck,
-- armL / armR = swing (+ = back), spine.x = forward flex / lean, spine.y = twist (+ = shoulders to its left), spine.z =
-- side bend (+ = toward its left), head.x / head.y / head.z = the gaze held level (stabilisation, baked), tail.x = lift,
-- tail.y = sway, body.dy / body.side = x the body height, body.roll / body.pitch.
-- Original code. -- cpgait2

local M = {}
local Gait = require("src.colosseum.plus.intro.CpcGait")
local sin, cos, pi, min, max, abs, sqrt, floor = math.sin, math.cos, math.pi, math.min, math.max, math.abs, math.sqrt, math.floor
local TAU = 2 * pi
M.stats = { biped = 0, quad = 0 }

local DATA
function M.data()
  if DATA == nil then
    local ok, d = pcall(require, "src.colosseum.plus.intro.CpcClipData")
    DATA = (ok and type(d) == "table") and d or false
  end
  return DATA or nil
end
-- the species' clip set when authored clips are on (nil = CpcGait's procedural gait)
function M.on(who)
  if Gait.OFF or Gait.CLIPS == false then return nil end
  local d = M.data()
  return d and d[who] or nil
end

local function clamp(x, a, b) return x < a and a or (x > b and b or x) end
local function lerp(a, b, t) return a + (b - a) * t end

-- one channel's value at phase p (0..1; cyclic arrays wrap, open ones clamp), linear between the samples
function M.sample(arr, p, open)
  local n = #arr - 1
  if n < 1 then return arr[1] or 0 end
  if open then p = clamp(p, 0, 1) else p = p % 1 end
  local x = p * n
  local i = floor(x)
  if i >= n then return arr[n + 1] end
  return arr[i + 1] + (arr[i + 2] - arr[i + 1]) * (x - i)
end

-- the biped clip weights { walk, run, sprint } from the eased walk/run share u and sprint share s
function M.bipedW(u, s, CS)
  u, s = clamp(u or 0, 0, 1), clamp(s or 0, 0, 1)
  if CS and CS.jog then -- cpgait4: the heavy jog takes the middle of the walk -> run band (walk .. jog at u .5 .. run)
    if u < 0.5 then return { walk = 1 - 2 * u, jog = 2 * u, run = 0, sprint = 0 } end
    local r = 2 * u - 1
    return { walk = 0, jog = 1 - r, run = r * (1 - s), sprint = r * s }
  end
  return { walk = 1 - u, run = u * (1 - s), sprint = u * s }
end
-- the quadruped clip weights from the gait value g (0 walk .. 1 trot .. 2 gallop)
function M.quadW(g)
  g = clamp(g or 2, 0, 2)
  if g <= 1 then return { walk = 1 - g, trot = g, gallop = 0 } end
  return { walk = 0, trot = 2 - g, gallop = g - 1 }
end

-- a leg's clip phase for the BLENDED stride: the leg's own phase q (0 = its strike) is warped so the blended stance
-- [0, D) maps onto this clip's stance [0, Dc) and the swing onto its swing - every clip is then mid-stance together and
-- its z falls 1 - 2 q / D: the blend stays one straight line (no foot sliding while two gaits mix)
local function warp(q, D, Dc)
  if q < D then return q / D * Dc end
  return Dc + (q - D) / max(1e-6, 1 - D) * (1 - Dc)
end
M.warp = warp
local BOFF = { legL = 0, legR = 0.5 }
-- blended channels (+ the blended duty / reach / lean) of a clip set CS at phase ph with weights W
function M.mix(CS, W, ph)
  local c, duty, reach, lean, tw = {}, 0, 0, 0, 0
  local offS, offC = {}, {} -- per leg: the blended footfall offset (a weighted circular mean)
  for name, w in pairs(W) do
    local cl = CS[name]
    if cl and w > 1e-4 then
      tw = tw + w
      duty, reach, lean = duty + w * (cl.duty or 0.5), reach + w * (cl.reach or 0.4), lean + w * (cl.lean or 0)
      for leg, o in pairs(cl.off or BOFF) do offS[leg] = (offS[leg] or 0) + w * sin(TAU * o); offC[leg] = (offC[leg] or 0) + w * cos(TAU * o) end
    end
  end
  if tw < 1e-6 then return c, 0.5, 0.4, 0 end
  duty, reach, lean = duty / tw, reach / tw, lean / tw
  local off = {}
  for leg, s in pairs(offS) do off[leg] = (math.atan2 and math.atan2(s, offC[leg]) or math.atan(s, offC[leg])) / TAU % 1 end
  for name, w in pairs(W) do
    local cl = CS[name]
    if cl and w > 1e-4 then
      local co = cl.off or BOFF
      for k, arr in pairs(cl.ch) do
        local leg = k:match("^(%a+)%.[zf]") -- <leg>.z / <leg>.fold: the warped leg phase
        local p = ph
        if leg and co[leg] and off[leg] then p = warp((ph - off[leg]) % 1, duty, cl.duty or duty) + co[leg] end
        c[k] = (c[k] or 0) + w / tw * M.sample(arr, p)
      end
    end
  end
  return c, duty, reach, lean
end

-- the blended stride meta for CpcGait.cycle (biped: u / s; quad: g in u). nil = no clips
function M.meta(who, u, s)
  local CS = M.on(who)
  if not CS then return nil end
  local W = (CS.kind == "quad") and M.quadW(u) or M.bipedW(u, s, CS) -- cpgait4: CS (the heavy jog)
  local duty, reach, tw = 0, 0, 0
  for name, w in pairs(W) do local cl = CS[name]; if cl and w > 1e-4 then tw = tw + w; duty = duty + w * cl.duty; reach = reach + w * cl.reach end end
  if tw < 1e-6 then return nil end
  return duty / tw, reach / tw, CS.kind
end

-- cpgait4: the transition clip playing for a gait state (st.go / st.halt, CpcGait.transit): its channels at that phase +
-- its weight (eased in at the clip's start, out at its end). nil when none plays / the species has no transition clips.
local function smooth(a, b, x) local t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t) end
function M.transition(CS, st)
  if not CS or not st then return nil end
  local cl, q, wt
  if st.halt and CS.stop then cl, q = CS.stop, st.halt; wt = smooth(0, 0.12, q) * (1 - smooth(0.85, 1, q))
  elseif st.go and CS.start then cl, q = CS.start, st.go; wt = smooth(0, 0.08, q) * (1 - smooth(0.6, 1, q)) end
  if not cl or wt < 1e-3 then return nil end
  M.stats.trans = (M.stats.trans or 0) + 1
  local c = {}
  for k, arr in pairs(cl.ch) do c[k] = M.sample(arr, q, true) end
  return c, wt, (cl == CS.stop) and "stop" or "start"
end
-- cpgait4: a quadruped's STOP (skid) clip at phase q (0..1) or START clip at q: channels or nil
function M.quadT(who, name, q)
  local CS = M.on(who)
  local cl = CS and CS.kind == "quad" and CS[name]
  if not cl or not q then return nil end
  local c = {}
  for k, arr in pairs(cl.ch) do c[k] = M.sample(arr, clamp(q, 0, 1), true) end
  return c
end

local function add(c, pose, w)
  if not pose or w == 0 then return end
  for k, v in pairs(pose) do c[k] = (c[k] or 0) + v * w end
end

-- the BIPED's ops + body offsets from its clips (same contract as CpcGait.biped). st = { ph, w, u, s }; o.acc (u/s^2),
-- o.jump (0..1 through a leap, nil outside), o.slope (rad), o.turn (rad/s, + = turning left).
function M.biped(who, st, H, o)
  local CS = M.on(who)
  if not CS or CS.kind ~= "biped" then return Gait.biped(who, st, H, o) end
  o = o or {}
  M.stats.biped = M.stats.biped + 1
  local fx, body = {}, { dy = 0, side = 0, roll = 0, pitch = 0 }
  local w, ph = st.w or 0, st.ph or 0
  local c, _, reach, lean = M.mix(CS, M.bipedW(st.u, st.s, CS), ph) -- cpgait4: CS (the heavy jog)
  local L = Gait.legLen(who, H)
  -- overlays: the turn (into the curve), accel (lean in) / brake (trunk back, feet planted ahead)
  local tw = clamp((o.turn or 0) / 1.2, -1, 1) * w
  local acc = (o.acc or 0) / max(1, L * 4)
  local aw, bw = clamp(acc, 0, 1) * w, clamp(-acc, 0, 1) * w
  for k, v in pairs(c) do if k:sub(1, 3) ~= "leg" then c[k] = v * max(w, 0) end end -- (standing still: the idle shows through)
  -- cpgait4: the START / STOP transition clips (CpcGait.transit's clocks): legs blend onto the clip, the rest adds on
  local tr, trW = M.transition(CS, st)
  if tr then aw, bw = aw * (1 - trW), bw * (1 - trW) end -- (the static accel / brake poses give way to the clip)
  add(c, CS.turn, tw); add(c, CS.accel, aw); add(c, CS.brake, bw)
  if tr then
    for k, v in pairs(tr) do
      if k:sub(1, 3) == "leg" then c[k] = lerp(c[k] or 0, v, trW) else c[k] = (c[k] or 0) + v * trW end
    end
    w = max(w, trW) -- (the legs stay driven while the gait weight eases out)
  end
  -- the leap: its own clip over the jump (crouch, push, tuck, reach, land squash) replaces the cycle
  local j = o.jump and clamp(o.jump, 0, 1) or nil
  local jw = j and 1 or 0
  if j and CS.leap then
    for k, arr in pairs(CS.leap.ch) do
      local v = M.sample(arr, j, true)
      if k:sub(1, 3) == "leg" then c[k] = lerp(c[k] or 0, v, jw) else c[k] = (c[k] or 0) * (1 - jw) + v end
    end
  end
  local ww = max(w, jw)
  local sr = sin(reach)
  for _, side in ipairs({ "L", "R" }) do
    local z = clamp(c["leg" .. side .. ".z"] or 0, -1.25, 1.25)
    local x = clamp(sr * z, -0.95, 0.95)
    local fold = max(0, c["leg" .. side .. ".fold"] or 0)
    if ww > 0.01 then
      fx[#fx + 1] = { "aim", "leg" .. side, { 0, -sqrt(max(0, 1 - x * x)), x }, ww }
      if fold > 0.01 then fx[#fx + 1] = { "bend", "leg" .. side .. "low", fold * ww, { 1, 0, 0 } } end
    end
  end
  if ww < 0.01 then return fx, body end
  fx[#fx + 1] = { "bend", "armL", c.armL or 0, { 1, 0, 0 } }
  fx[#fx + 1] = { "bend", "armR", c.armR or 0, { 1, 0, 0 } }
  local slope = o.slope or 0
  local R = Gait.RIG[who]
  local noSpine = R ~= nil and R.spine == nil -- (no trunk joint above the hips: the lean goes on the whole body)
  local sx = c["spine.x"] or 0
  if noSpine then body.leanP = -0.5 * sx
  else
    fx[#fx + 1] = { "bend", "spine", sx, { 1, 0, 0 } }
    fx[#fx + 1] = { "bend", "spine", c["spine.y"] or 0, { 0, 1, 0 } }
    fx[#fx + 1] = { "bend", "spine", -(c["spine.z"] or 0), { 0, 0, 1 } }
    if not (R and R.noHead) then -- cpgait3: (regice: no skinned head joint)
    fx[#fx + 1] = { "bend", "head", (c["head.x"] or 0) - 0.75 * lean * w - 0.3 * slope, { 1, 0, 0 } } -- (the baked head.x holds the gaze against the stride's flex; this against the run's lean and the slope)
    fx[#fx + 1] = { "bend", "head", c["head.y"] or 0, { 0, 1, 0 } }
    fx[#fx + 1] = { "bend", "head", -(c["head.z"] or 0), { 0, 0, 1 } }
    end
    if R and R.spineFirst then -- cpgait3: the legs / arms hang off the trunk joint (regice's body joint 3): its bends run FIRST, the limbs re-aim after
      local sp2, rest = {}, {}
      for _, op in ipairs(fx) do if op[2] == "spine" then sp2[#sp2 + 1] = op else rest[#rest + 1] = op end end
      for _, op in ipairs(rest) do sp2[#sp2 + 1] = op end
      fx = sp2
    end
  end
  if (R == nil or R.tail) and (c["tail.x"] or 0) ~= 0 then
    fx[#fx + 1] = { "bend", "tail", c["tail.x"], { 1, 0, 0 } }
    fx[#fx + 1] = { "bend", "tail", c["tail.y"] or 0, { 0, 1, 0 } }
    fx[#fx + 1] = { "whip", "tail", 0.06 * ww, TAU * ph * 2 + pi, { 0, 1, 0 } } -- (the tip's follow-through)
  end
  body.dy = (c["body.dy"] or 0) * H
  body.side = (c["body.side"] or 0) * H
  body.roll = c["body.roll"] or 0
  body.pitch = (c["body.pitch"] or 0) + 0.12 * slope + 0.6 * (body.leanP or 0)
  return fx, body
end

-- the QUADRUPED's blended channels at phase ph, gait value g (nil = no clips); + its turn overlay at tw (-1..1)
function M.quad(who, ph, g, tw)
  local CS = M.on(who)
  if not CS or CS.kind ~= "quad" then return nil end
  M.stats.quad = M.stats.quad + 1
  local c, duty, reach = M.mix(CS, M.quadW(g), ph)
  add(c, CS.turn, tw or 0)
  return c, duty, reach
end

return M
