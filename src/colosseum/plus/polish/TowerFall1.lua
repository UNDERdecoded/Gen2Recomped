-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ fos1 (user 2026-12-30: "you should be able to pick two and then the castle should crumble leaving a ruin in its
-- wake and you at the entrance of where it was"):
--   * a road's decor may carry `when` (a + condition) and `far` (its own draw distance): road/RoadDecor registers it here and
--     its visibility pass keeps a `gone` piece hidden;
--   * THE COILSTONE TOWER's fall: quests/fos1 sets fos1.fallen, holds the tower up (p.towerHold), warps Wes to its door and
--     plays p.towerFall: the tower sinks into its own dust while the ground shakes, the ruin comes out of it.

local M = {}
M.OFF = false
M.TOWER, M.RUIN = "fossil1.sand_tower", "fossil1.sand_ruin"
M.SECS, M.DEPTH = 5.2, 500
M.EVERY = 15
M.stats = { conds = 0, falls = 0 }

function M.register(st, a, p)
  if not a or M.OFF then return end
  if p.far then a.drawFar = p.far end
  if p.when then
    a.noMerge = true
    st.whenDecor = st.whenDecor or {}
    st.whenDecor[#st.whenDecor + 1] = { a = a, when = p.when }
    st.whenT = 0
  end
end

-- pure: how far down the tower is at t (0 .. 1): it shivers, then goes faster and faster
function M.sink(t)
  if t <= 0.12 then return 0 end
  local u = math.min(1, (t - 0.12) / 0.88)
  return u * u * (0.55 + 0.45 * u)
end

local function piece(st, ref) for _, w in ipairs(st and st.whenDecor or {}) do if w.a.pieceRef == ref then return w.a end end end

function M.tick(session, f, st, dt)
  if not (st and st.whenDecor) then return end
  st.whenT = (st.whenT or 0) - 1
  if st.whenT <= 0 then
    st.whenT = M.EVERY
    M.stats.conds = M.stats.conds + 1
    for _, w in ipairs(st.whenDecor) do
      local on = session.field:cond(w.when, f) and true or false
      if M.hold or M.fall then if w.a.pieceRef == M.TOWER then on = true elseif w.a.pieceRef == M.RUIN then on = M.fall ~= nil and M.fall.t / M.SECS > 0.45 end end
      w.a.gone = not on
      if w.a.gone then w.a.hidden = true end
      for _, c in ipairs(w.a.collCover or {}) do c.r = on and c.r0 or 0 end -- roadsolid2: what is not there is not solid
    end
  end
  local fl = M.fall
  if not fl then return end
  local a = fl.a
  if fl.st ~= st then M.fall, M.hold = nil, nil; return end
  fl.t = fl.t + dt
  local k = M.sink(fl.t / M.SECS)
  a.y = fl.y0 - k * M.DEPTH
  a.x = fl.x0 + math.sin(fl.t * 41) * 1.1 * (1 - k); a.z = fl.z0 + math.cos(fl.t * 37) * 1.1 * (1 - k)
  fl.puff = fl.puff - dt
  if fl.puff <= 0 then
    fl.puff = 0.16
    fl.n = fl.n + 1
    local an = fl.n * 2.4
    pcall(function() require("src.colosseum.plus.puzzle.GymMech14").dust(f, { fl.x0 + math.cos(an) * 104, fl.y0 + 8, fl.z0 + math.sin(an) * 104 }) end)
    if fl.n % 4 == 1 then pcall(function() require("src.colosseum.ColosseumAudio").play(0x2C, f.cache) end) end
  end
  if fl.t >= M.SECS then
    a.x, a.y, a.z = fl.x0, fl.y0, fl.z0
    M.fall, M.hold = nil, nil
    st.whenT = 0
  end
end

local function state() local R = package.loaded["src.colosseum.plus.road.RoadPatch"]; return R and R.state end

-- the script side (PlusScript): p.towerHold() before the warp, p.towerFall() once Wes stands outside
function M.script(p)
  function p.towerHold() M.hold = true; M.fall = nil end
  function p.towerFall()
    local st = state()
    local a = piece(st, M.TOWER)
    if not a then M.hold = nil; return false end
    local shot = function(dy, secs, dist, elev) if p.shot then p.shot({ on = { x = a.x, y = a.y + dy, z = a.z, r = 200, id = "coilstone" }, from = 288, elev = elev, dist = dist, secs = secs, wait = false }) end end
    if p.sceneBars then p.sceneBars(true) end
    shot(235, 0, 940, 4); p.wait(0.9)
    if p.sceneShake then p.sceneShake(1.6, 1.0) end
    p.wait(1.0)
    M.fall = { a = a, st = st, t = 0, x0 = a.x, y0 = a.y, z0 = a.z, puff = 0, n = 0 }
    M.stats.falls = M.stats.falls + 1
    st.whenT = 0
    shot(150, M.SECS * 0.8, 800, 8)
    for _ = 1, 5 do if p.sceneShake then p.sceneShake(3.2, M.SECS / 5 + 0.1) end; p.wait(M.SECS / 5) end
    p.wait(1.4)
    if p.sceneEnd then p.sceneEnd(0.9); p.wait(1.0); p.sceneBars(false) end
    return true
  end
end

return M
