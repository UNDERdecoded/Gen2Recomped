-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ WILDMON round 1: the ANIMATION SEAM for POKeMON in the field (COLOSSEUM_PLUS.md 33.4).
--
-- Field POKeMON (wild/WildField: wild ones and claimed ones) are the species' disc battle models BY REFERENCE (.pkx,
-- as the Day-Care yard and LegendField show them). A battle model has no walk cycle; the FOLLOW agent builds walk /
-- swim cycles for every species (its own module, running in parallel). Until that lands every field POKeMON uses this
-- seam's FALLBACK: the model's idle clip, the body GLIDES along its path with a small bob (a hop for hoppers, a
-- float for flyers / floaters, a slow roll on the water).
--
-- THE PLUG (one place): a walk-cycle module registers itself with
--     require("src.colosseum.plus.wild.WildAnim").use({
--       attach = function(actor, species, plan) return handle end,   -- once per actor (nil = not for this species)
--       step   = function(actor, handle, mode, speed, dt) end,        -- every frame; mode = idle | walk | run | swim | fly | hover | dive
--     })
-- or is found by name: the first module in M.CANDIDATES that loads and has `attach` + `step` (looked up at most once a
-- minute, so a module that lands later is picked up without a restart of the seam). The driver then owns the clip /
-- frame; this seam still places the body (x, y, z, facing) and adds the bob only when the driver asks for it
-- (handle.bob ~= false).

local M = {}
M.CANDIDATES = { "src.colosseum.follow.FollowWild", "src.colosseum.follow.WildWalk", "src.colosseum.plus.follow.FollowAnim",
  "src.colosseum.plus.follow.WalkCycle" } -- (FOLLOW round 1 lives in src/colosseum/follow: Follow / FollowRig / FollowGait / FollowPlans)
M.PROBE_EVERY = 60 -- s
M.stats = { fallback = 0, driven = 0, attached = 0, probes = 0 }
M.driver = nil

function M.use(driver)
  if type(driver) == "table" and type(driver.attach) == "function" and type(driver.step) == "function" then M.driver = driver; return true end
  M.driver = nil
  return false
end

-- the registered driver, else a candidate module (probed at most once per PROBE_EVERY s)
function M.find(now)
  if M.driver then return M.driver end
  now = now or 0
  if M.lastProbe and now - M.lastProbe < M.PROBE_EVERY then return nil end
  M.lastProbe = now
  M.stats.probes = M.stats.probes + 1
  for _, n in ipairs(M.CANDIDATES) do
    local mod = package.loaded[n]
    if mod == nil then local ok, r = pcall(require, n); mod = ok and r or nil end
    if type(mod) == "table" and type(mod.attach) == "function" and type(mod.step) == "function" then M.driver = mod; return mod end
  end
  return nil
end

-- pure: the fallback bob (u above the base y) for a plan / mode at time t with speed v
function M.bob(plan, mode, t, v)
  if plan == "fly" then return math.sin(t * 2.2) * 2.5 end
  if plan == "hover" then return 1.5 + math.sin(t * 1.7) * 1.5 end
  if plan == "dive" then return math.sin(t * 1.1) * 3 end
  if plan == "swim" then return math.sin(t * 1.6) * 0.6 end
  if mode == "idle" then return 0 end
  if plan == "hop" then return math.abs(math.sin(t * 7)) * 2.4 end
  return math.abs(math.sin(t * 9)) * math.min(1, (v or 0) / 30) * 0.9 -- a walker's small step bob
end

-- once per actor: hand it to the driver when there is one
function M.attach(actor, species, plan, now)
  local d = M.find(now)
  if not d then return nil end
  local ok, h = pcall(d.attach, actor, species, plan)
  if ok and h then M.stats.attached = M.stats.attached + 1; return h end
  return nil
end

-- every frame: the driver's step, else the fallback (the idle clip runs; returns the bob in u)
function M.step(actor, handle, plan, mode, speed, t, dt)
  if handle and M.driver then
    local ok = pcall(M.driver.step, actor, handle, mode, speed, dt)
    if ok then
      M.stats.driven = M.stats.driven + 1
      if handle.bob == false then return 0 end
      return M.bob(plan, mode, t, speed)
    end
  end
  M.stats.fallback = M.stats.fallback + 1
  -- the idle clip at a pace that reads as effort when moving (FieldActor.update advances the frame with actor.rate)
  actor.rate = (mode == "idle") and 1 or math.min(1.8, 1 + (speed or 0) / 60)
  return M.bob(plan, mode, t, speed)
end

return M
