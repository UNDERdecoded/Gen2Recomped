-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 50 (XD-MENUS, -- xd50m): THE OPENING SIM BATTLE's FIRST SECONDS (Xd41Text.simOut47's "sim47" hold).
-- Filmed densely in Dolphin (kit xd/menus50: open1's o1 start played to the opening's last sea shot = states/s50a.sav, one A,
-- frames/s50c): black, then the picture fades in over ~10 frames (f280 .. f289) on a shot from BEHIND the player's POKeMON
-- (SALAMENCE large at the lower left, METAGROSS far ahead, the arena's stands behind it); at f290 a cut to a shot from behind
-- the FOE (METAGROSS in the middle, the sim's trainer at the right, SALAMENCE far beyond, the canyon's rock pillars behind)
-- that creeps slowly (f290 .. f330) until the command (f365, the wide side shot with the HUD). The port held its idle wide
-- shot (r47). The stage is the same one from both sides (stands on one, rock on the other): no stage change.
-- RECONSTRUCTED: the two shots' places (by eye on s50c f289 / f300 / f330; the sim's camera data are not read), the creep.

local M = {}
M.ON = true
M.FADE = 10 / 60   -- the fade from black (s50c f280 .. f289)
M.CUT = 11 / 60    -- the cut to the foe's side (f290)
M.CREEP = 0.08     -- the second shot's slow push in over the hold (by eye, f290 .. f330)
M.stats = { shots = 0 }
M.BACK1_52, M.UP1_52 = 80, 46 -- xd52m: the first shot's distance / height (RECONSTRUCTED: 58 / 38 x ~1.35)
M.CREEP, M.CREEP_T = 0.3, 75 / 60 -- xd52m: Dolphin s50c pushes in ~25% (METAGROSS's size) from the cut f290 to f340 (0.83 s), the command at f365: distance x 0.8 at 0.83 s
M.BACK51, M.UP51 = 170, 66 -- xd51m: the second shot's distance / height (RECONSTRUCTED: 125 / 50 x 1.35 by the METAGROSS size in run o51a vs s50c f300)

local function unit(x, z) local d = math.sqrt(x * x + z * z); if d < 1e-6 then return 0, 1, 1 end return x / d, z / d, d end

-- (pure) the two shots: mine / foe = { x, z, h } (h = the model's height); age = seconds into the hold
function M.shot(mine, foe, age)
  local dx, dz, d = unit(foe.x - mine.x, foe.z - mine.z)
  local sx, sz = -dz, dx -- the side
  if age < M.CUT then -- behind the player's POKeMON, the foe ahead
    local s = math.max(0.6, math.min(2, (mine.h or 17) / 20))
    local b1, u1 = M.BACK1_52, M.UP1_52 -- xd52m (was 58 / 38: run o51b framed SALAMENCE ~1.4 x Dolphin s50c f286, the wing over the lower half)
    return { mine.x - dx * b1 * s + sx * 16 * s, u1 * s, mine.z - dz * b1 * s + sz * 16 * s }, { mine.x + dx * d * 0.7, 6, mine.z + dz * d * 0.7 }, 40, true -- (run o50b: 34 / 26 framed the wing over half the screen)
  end
  local s = math.max(0.6, math.min(2, (foe.h or 17) / 20))
  local k = 1 - M.CREEP * math.min(1, (age - M.CUT) / M.CREEP_T) -- xd52m: CREEP_T (was 1.2 s)
  local back = M.BACK51 * s * k -- (run o50b: 70 / 30 framed METAGROSS twice Dolphin's size; xd51m run o51a: 125 / 50 still ~1.4 x Dolphin s50c f300)
  return { foe.x + dx * back - sx * 24 * s, M.UP51 * s * k, foe.z + dz * back - sz * 24 * s }, { foe.x - dx * d * 0.35, 4, foe.z - dz * d * 0.35 }, 40, true
end

local function place(self, m)
  local a = m and self.actors and self.actors[m]
  if not a then return nil end
  return { x = a.x or 0, z = a.z or 0, h = a.height }
end

function M.install()
  if M._done then return end
  M._done = true
  local X17 = require("src.xd.Xd17Battle")
  local oT = X17.target
  X17.target = function(self, ...)
    if M.ON and self and self.sim47 and self.sim50t0 then
      local mine = place(self, self.b and self.b.sides[1].active[1])
      local foe = place(self, self.b and self.b.sides[2].active[1])
      if mine and foe then M.stats.shots = M.stats.shots + 1; return M.shot(mine, foe, (self.t or 0) - self.sim50t0) end
    end
    return oT(self, ...)
  end
  local BA = require("src.colosseum.battle.BattleApp") -- the fade over the stage (XdBattle's own draw calls BA.draw first; set after apply)
  local oD = BA.draw
  BA.draw = function(me, L, ...)
    local r = oD(me, L, ...)
    if M.ON and me.sim47 and me.sim50t0 and L and L.view then
      local a = 1 - ((me.t or 0) - me.sim50t0) / M.FADE
      if a > 0 then
        love.graphics.setColor(0, 0, 0, math.min(1, a)); love.graphics.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h); love.graphics.setColor(1, 1, 1, 1)
      end
    end
    return r
  end
end

-- XdBattle.new: on the sim's hold, the shots and the fade
function M.apply(self)
  if not (M.ON and self) then return false end
  local has = false
  for _, e in ipairs(self.queue or {}) do if e.t == "sim47" then has = true end end
  if not has then return false end
  M.install()
  local oNext = self.next
  self.next = function(s, ...)
    local r = oNext(s, ...)
    if s.cur and s.cur.t == "sim47" then s.sim50t0 = s.t or 0 end
    return r
  end
  return true
end

return M
