-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- WHERE AN EFFECT HANGS ON A BATTLER'S JOINT (fx round 3, user bug: "the Snag
-- Ball in Wes's hand is in the wrong place"). The snag sequence puts the ball
-- (and the Snag Machine's glow) on the thrower's motion-row joint slot 6
-- (0x801D97F0: row + 0x4C + 4 x slot); on Wes's battle model (pkx_ken_a1) that
-- slot names joint 1, a locator under the root whose JObj carries a POSITION
-- reference RObj to the snag hand's joint (32): its world position IS the
-- hand's. FROM CODE: HSD evaluates a JObj's references inside its matrix set-up
-- and HSD_RObjGetGlobalPosition (0x801AFCAC) reads the target's matrix after
-- the target's own set-up - i.e. the target's FINAL place in that frame.
-- The port's skeleton pass (field/Rider35 through models/Skin43) applies the
-- constraints in depth-first order, so joint 1 copied the hand BEFORE the arm's
-- own constraint (6 -> 61) moved it: the ball hung 1.5 units above the hand
-- and drifted off it during the throw. Here a joint the effects attach to
-- takes its targets' final position (a chain of references followed, at most
-- 8 deep); its rotation stays its own (a position constraint, flags & 0xF = 1).
-- Used by Place2 (type-2 scenes, the balls) and, through Cam36Battle.jointWorld,
-- by the particles' anchors and the shots' targets. The skeleton itself is not
-- changed (the drawn mesh is the models agent's pass).

local M = {}
M.OFF = false
M.stats = { fixed = 0 }

local function listOf(sk)
  local l = sk and sk.cnst35
  if not l then return nil end
  local by = sk._fx3cnst
  if by and by.n == #l then return by end
  by = { n = #l }
  for _, c in ipairs(l) do
    if c.joint and c.target and (c.flags or 0) % 16 == 1 then by[c.joint] = c.target end
  end
  sk._fx3cnst = by
  return by
end

-- the 1-based joint's world translation after its references (x, y, z) or nil when it has none
function M.position(sk, j1)
  if M.OFF then return nil end
  local by = listOf(sk)
  local t = by and by[j1]
  if not t then return nil end
  for _ = 1, 8 do
    local nxt = by[t]
    if not nxt or nxt == j1 then break end
    t = nxt
  end
  local w = sk.world[t]
  if not w then return nil end
  M.stats.fixed = M.stats.fixed + 1
  return w[4], w[8], w[12]
end

-- a 12-number joint world (1-based skeleton index j1) with its referenced position put in (a copy)
function M.world(sk, j1)
  local w = sk and sk.world and sk.world[j1]
  if not w then return nil end
  local m = { w[1], w[2], w[3], w[4], w[5], w[6], w[7], w[8], w[9], w[10], w[11], w[12] }
  local x, y, z = M.position(sk, j1)
  if x then m[4], m[8], m[12] = x, y, z end
  return m
end

function M.install()
  local C36 = require("src.colosseum.battle.Cam36Battle")
  if C36._fx3attach then return end
  C36._fx3attach = true
  local oJW = C36.jointWorld
  C36.jointWorld = function(a, j, ...)
    local p = oJW(a, j, ...)
    if p and not M.OFF then
      local sk = a and a.m and a.m.mesh and a.m.mesh.skin and a.m.mesh.skin.skeleton
      local x, y, z
      if sk then x, y, z = M.position(sk, j + 1) end
      if x then
        local r = math.rad(a.facing or 0)
        local c, s = math.cos(r), math.sin(r)
        return { (a.x or 0) + c * x + s * z, (a.y or 0) + y, (a.z or 0) - s * x + c * z }
      end
    end
    return p
  end
end

return M
