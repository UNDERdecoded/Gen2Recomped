-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- cphover1 (CPLUS-HOVER-1, user 2026-12-27: "Pokemon in the overworld like koffing that levitate float too high a lot of
-- the time same with birds without their wings out fix this"): HOW HIGH A FIELD POKeMON STANDS over the floor.
-- The field shows the disc battle models; in battle a floater hangs at its own height (KOFFING's lowest point is a whole
-- body height over y = 0, MAGNEMITE's 1.7 x) and the field kept that, so they hung far over Wes's head; birds whose battle
-- idle stands (wings folded: TAILLOW, SWELLOW, MURKROW, NOCTOWL, ALTARIA ...) were flown at the flyers' height anyway.
-- seat(rig, code, dex, low) -> { cls, gap, lift, low, height } in MODEL units:
--   cls  "levitate"  floats a modest, steady gap over the floor (GAP_LEV of its body height, capped)
--        "fly"       a wings-out idle (the battle model flies): a low flight gap (GAP_FLY), capped
--        "ground"    stands its lowest point on the floor (a bird with folded wings perches - no hover)
--   gap  the space under the lowest point; lift = gap - low (add lift x scale to the floor height = the model origin)
-- low = the lowest point over the idle clip (M.lowOf), else the rig's frame-0 ground. Classes come from the body plan
-- (follow/FollowPlans) and the battle idle's own height share (low / height); OVR holds the per-species exceptions -
-- numbers only, no disc data (the measured table: scratch kit cplus/hover1 NOTES).
-- Used by follow/Follow (the walking partner, EnemyCamp's mons) and plus/wild/WildField (wild / claimed POKeMON).
local M = {}
local max, min, huge = math.max, math.min, math.huge

M.OFF = os and os.getenv and os.getenv("FOLLOWHOVER_OFF") == "1" or false -- (the harness's before-frames only)
M.GAP_LEV = { 0.15, 0.35 } -- a levitator's gap: its battle gap clamped to this share of its body height
M.GAP_FLY = { 0.25, 0.60 } -- a wings-out flyer resting / following: low over the floor
M.AIR_SHARE = 0.12         -- a winged idle whose lowest point stands this share of the height over y = 0 flies (wings out)
M.LEV_SHARE = 0.03         -- a floater (h / f) under this share touches the floor in battle: it stands (unless OVR)
M.MAX_LEV_U = 8            -- world units: no levitator's gap is ever more (Wes is ~17 u tall)
M.MAX_FLY_U = 12
M.stats = { seats = 0, lows = 0 }

-- per national dex: cls (l = levitate, y = fly, g = ground) and/or gap (share of the body height). Original choices.
M.OVR = {
  [92] = { cls = "l" },  [187] = { cls = "l" }, [188] = { cls = "l" }, [189] = { cls = "l" }, -- GASTLY's gas trails / HOPPIP line touch y = 0 in battle
  [201] = { cls = "l", gap = 0.2 }, [343] = { cls = "l", gap = 0.2 }, [355] = { cls = "l", gap = 0.2 }, -- UNOWN, BALTOY, DUSKULL float
  [380] = { cls = "l", gap = 0.25 }, [381] = { cls = "l", gap = 0.25 }, -- LATIAS / LATIOS: psychic levitators (winged plan)
  [151] = { cls = "l", gap = 0.3 }, [251] = { cls = "l", gap = 0.3 }, [385] = { cls = "l", gap = 0.3 }, -- MEW, CELEBI, JIRACHI
  [204] = { cls = "g" }, [247] = { cls = "g" }, -- PINECO, PUPITAR sit on the floor
  [71] = { cls = "g" }, [70] = { cls = "g" }, [91] = { cls = "g" }, -- VICTREEBEL / WEEPINBELL / CLOYSTER rest on the floor
}

local function clamp(v, a, b) return max(a, min(b, v)) end

-- pure: the seat of a rig (FollowRig: ground, height) for a plan letter / dex; low = the idle's lowest point (optional)
function M.seat(rig, code, dex, low)
  M.stats.seats = M.stats.seats + 1
  local h = max(0.5, rig and rig.height or 6)
  local g = low or (rig and rig.ground) or 0
  local share = g / h
  local o = M.OVR[tonumber(dex) or -1]
  local cls
  if o and o.cls then cls = (o.cls == "l" and "levitate") or (o.cls == "y" and "fly") or "ground"
  elseif code == "h" or code == "f" then cls = share >= M.LEV_SHARE and "levitate" or "ground"
  elseif code == "w" then cls = share >= M.AIR_SHARE and "fly" or "ground"
  else cls = "ground" end
  local gap = 0
  if cls == "levitate" then
    gap = (o and o.gap) and o.gap * h or clamp(max(0, g), M.GAP_LEV[1] * h, M.GAP_LEV[2] * h)
  elseif cls == "fly" then
    gap = (o and o.gap) and o.gap * h or clamp(max(0, g), M.GAP_FLY[1] * h, M.GAP_FLY[2] * h)
  end
  if M.OFF then cls, gap = "off", max(0, g) end -- (the old look: the battle height kept)
  return { cls = cls, gap = gap, lift = gap - g, low = g, height = h }
end

-- the gap capped in world units for a model scale (returns the capped model-unit gap and lift)
function M.capped(seat, scale)
  local s = max(0.05, scale or 1)
  local cap = (seat.cls == "fly" and M.MAX_FLY_U or M.MAX_LEV_U) / s
  if seat.cls == "off" or seat.gap <= cap then return seat.gap, seat.lift end
  return cap, cap - seat.low
end

-- the lowest point of a model over its idle clip (n frames sampled; model units), cached per file + clip
M.lows = {}
function M.lowOf(m, clip, n)
  local file = m and m.rec and m.rec.file
  local key = file and (file .. "|" .. tostring(clip or "rest"))
  if key and M.lows[key] ~= nil then return M.lows[key] or nil end
  local mesh = m and m.mesh
  local skin = mesh and mesh.skin
  local sk = skin and skin.skeleton
  if not (sk and skin.basePtr and skin.skinPtr and skin.n) then if key then M.lows[key] = false end; return nil end
  local okF, ffi = pcall(require, "ffi")
  local Rig = require("src.colosseum.follow.FollowRig")
  if not okF then return nil end
  local vf = ffi.cast("const float*", skin.basePtr)
  local sp = skin.skinPtr
  local function getV(v)
    local o, s = v * 7, v * 8
    return vf[o], vf[o + 1], vf[o + 2], sp[s], sp[s + 1], sp[s + 2], sp[s + 3], sp[s + 4], sp[s + 5], sp[s + 6], sp[s + 7]
  end
  n = n or 6
  local nf = max(1, clip and clip.frames or 1)
  local lo = huge
  local ok = pcall(function()
    for k = 0, (clip and n - 1 or 0) do
      local pal = sk:pose(clip, math.floor(k * (nf - 1) / max(1, n - 1)))
      local cp = {}
      for i = 1, #pal do cp[i] = pal[i] end
      local _, ys, _, _, cnt = Rig.skinSample(sk, cp, skin.n, getV, 500)
      for i = 1, cnt do if ys[i] < lo then lo = ys[i] end end
    end
  end)
  pcall(sk.pose, sk, nil, 0)
  M.stats.lows = M.stats.lows + 1
  local r = (ok and lo < huge) and lo or false
  if key then M.lows[key] = r end
  return r or nil
end

-- a field actor's seat (WildField): its model + clip -> seat (rig via follow/Follow.rigOf, cached) or nil
function M.ofModel(m, clip, dex, code)
  local okF, F = pcall(require, "src.colosseum.follow.Follow")
  if not (okF and F.rigOf and m) then return nil end
  local okR, rig = pcall(F.rigOf, m, clip, dex)
  if not (okR and rig) then return nil end
  local low = M.lowOf(m, clip)
  if not code then code = require("src.colosseum.follow.FollowPlans").code(dex) end
  return M.seat(rig, code, dex, low)
end

return M
