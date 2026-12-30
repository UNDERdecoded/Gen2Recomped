-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- WES'S SNAG THROW OUTSIDE A BATTLE (cptrail4). The user (2026-12-27): "Wes throwing the ball in the trailer isn't
-- animated nor shows the snag fx and he looks like a black silhouette". A cinematic (the trailer's closing shot, or any
-- CpIntro-style shot) can play the game's OWN snag order on a cinematic Wes and a target point:
--   * the throw clip: the .pkx motion row 1 (BattleApp.MOTION.throw) of Wes's battle model, its release mark from the
--     row's second timing word (as BattleApp:play reads them) - the head motion of each snag sequence is used as well;
--   * the steps: front/Snag1.steps(row, caught = true, 3) on the ball row (ATTACK on the thrower: the Snag Machine arm, the
--     beam and the ball; SNATCH, LAND, SHAKE x3 on the target, then the caught event) - each one a battle sequence played
--     by battle/fx/SeqPlayer1 on a small stand-in for the battle app (its clock, vp and project), as field/Relic46 does;
--     a step ends at its sequence's wait (battle/fx/Snag9.waitOf), LAND / SHAKE models stay held until the next ball step;
--   * the scene models (arm, beam, ball) are drawn into the caller's 3D pass, the particles over the picture (2D, as the
--     battle draws them); every sound record that starts is logged in s.sounds = { { t, id, step } } (a recorder can mix
--     them; nothing plays unless the caller asks).
-- Disc data is read at run time from the player's cache only. Original code. -- cptrail4

local M = {}
M.OFF = false
M.FALLBACK_CLIP = 3
M.STEP_CAP = 6   -- seconds a step may take at most
M.PLAY_SOUNDS = false
-- the waits of the snag order (battle/fx/Snag9 notes, FROM CODE: SNATCH / LAND / SHAKE waited 180 / 85 / 80 ticks); the
-- thrower's ATTACK is cut at MAX (the game waits 217 of its 502 ticks; a cinematic needs the ball's flight only)
M.MIN_TICKS = { snatched = 170, land = 85, shake = 80, caught = 30 }
M.MAX_TICKS = { attack = 270 }
M.stats = { steps = 0, missing = 0, err = nil }

local function SP() return require("src.colosseum.battle.fx.SeqPlayer1") end

-- the .pkx row of a battle model archive (motion rows: clips + timing words)
function M.info(f, archive)
  if f._cpt4pkx == nil then
    local ok, d = pcall(f.cache.loadLua, f.cache, require("src.colosseum.PkxImport").PATH)
    f._cpt4pkx = (ok and type(d) == "table") and d or false
  end
  local d = f._cpt4pkx
  return d and d.models and d.models[archive] or nil
end

-- the throw: (1-based clip, release frame in clip frames or nil); pure (info = the .pkx row)
function M.throwClip(info, nClips)
  local mr = info and info.mot and info.mot[1]
  local idx = mr and mr.a and mr.a[1] and mr.a[1] + 1 or nil
  local mark = mr and mr.t and (mr.t[2] or mr.t[1])
  if not idx or (nClips and idx > nClips) then return M.FALLBACK_CLIP, nil end
  return idx, mark and mark / 2 or nil
end

-- the clip of any motion row (the sequences' head motions); pure
function M.motionClip(info, motion, nClips)
  local mr = info and info.mot and motion and info.mot[motion]
  local idx = mr and mr.a and mr.a[1] and mr.a[1] + 1 or nil
  if idx and nClips and idx > nClips then return nil end
  return idx
end

-- the ball row (the standard ball: index 0) and its snag steps
function M.steps(f)
  local ok, doc = pcall(function() return require("src.colosseum.front.Front1Import").load(f.cache) end)
  local row = ok and doc and doc.balls and (doc.balls[0] or doc.balls[1]) or nil
  if not row then return {} end
  local okS, st = pcall(require("src.colosseum.front.Snag1").steps, row, true, 3)
  return okS and st or {}
end

local App = {}
App.__index = App
function App:project(ui, L, x, y, z) return require("src.colosseum.battle.BattleApp").project(self, ui, L, x, y, z) end

-- wes / mon: battle-style actors { m, clip, frame, x, y, z, facing, info } (mon may have no model: a point target)
-- opts.speed = { [step] = time factor } ; opts.log = function(msg)
function M.new(f, wes, mon, opts)
  opts = opts or {}
  local s = setmetatable({ f = f, t = 0, vp = nil, fx1seqs = {}, wes = wes, mon = mon, steps = M.steps(f), i = 0,
    speed = opts.speed or {}, log = opts.log or function() end, sounds = {}, held = nil, cur = nil, done = false, motion = nil }, App)
  s.log(("cptrail4 snag: %d steps"):format(#s.steps))
  return s
end

local function startNext(s)
  local P = SP()
  while s.i < #s.steps do
    s.i = s.i + 1
    local st = s.steps[s.i]
    local a = (st.who == "trainer") and s.wes or s.mon
    local other = (st.who == "trainer") and s.mon or s.wes
    local seq = P.new(s, st.seq, a, other)
    if seq then
      seq.step4, seq.started4 = st.step, s.t
      if s.cur and (s.cur.step4 == "land" or s.cur.step4 == "shake") and st.step ~= "land" and st.step ~= "shake" then s.held = nil end
      if s.cur and (s.cur.step4 == "land" or s.cur.step4 == "shake") then s.held = s.cur end -- (frozen on its last frame)
      s.cur = seq
      if st.who == "trainer" and seq.def and seq.def.kind then
        s.motion = M.motionClip(s.wes.info, seq.def.kind, s.wes.nClips) or s.motion
        s.motionT = s.t
      end
      M.stats.steps = M.stats.steps + 1
      s.log(("cptrail4 snag step %s seq %s kind %s len %d wait %d t %.2f motion %s"):format(st.step, tostring(st.seq),
        tostring(seq.def and seq.def.kind), seq.len or 0, require("src.colosseum.battle.fx.Snag9").waitOf(seq), s.t, tostring(s.motion)))
      return true
    end
    M.stats.missing = M.stats.missing + 1
    s.log("cptrail4 snag: sequence missing " .. tostring(st.seq) .. " (" .. tostring(st.step) .. ")")
  end
  s.cur = nil
  s.done = true
  return false
end

-- advance by dt seconds (the step's speed factor applies)
function M.update(s, dt)
  if M.OFF or s.done then return end
  if not s.cur and s.i == 0 then startNext(s) end
  local cur = s.cur
  if not cur then return end
  local k = s.speed[cur.step4] or 1
  s.t = s.t + dt * k
  local P = SP()
  local was = cur.clock or -1
  local mute0 = P.MUTE
  P.MUTE = not M.PLAY_SOUNDS
  local ok, alive = pcall(P.update, s, cur)
  P.MUTE = mute0 -- (the battle's own flag is left as it was)
  if not ok then M.stats.err = tostring(alive); alive = false end
  for i, r in ipairs(cur.def.recs) do -- the sound records that started this step (for the recorder's mix)
    if r.type == 5 and r.sound and r.sound > 0 and cur.starts[i] > was and cur.starts[i] <= (cur.clock or 0) then
      s.sounds[#s.sounds + 1] = { t = s.t, id = r.sound, step = cur.step4 }
    end
  end
  local wait = require("src.colosseum.battle.fx.Snag9").waitOf(cur)
  local lo, hi = M.MIN_TICKS[cur.step4], M.MAX_TICKS[cur.step4]
  if hi and wait > hi then wait = hi end
  if wait > 0 and (cur.clock or 0) >= wait then alive = false end
  if lo and (cur.clock or 0) < lo then alive = true end -- (LAND / SHAKE sequences end at once: the game waits 85 / 80 ticks)
  if (s.t - (cur.started4 or s.t)) > M.STEP_CAP then alive = false end
  s.fx1seqs = { cur }
  if s.held then table.insert(s.fx1seqs, 1, s.held) end
  if not alive then startNext(s) end
end

function M.step(s) return s.cur and s.cur.step4 or (s.done and "done" or "none") end

-- the live scene models into the caller's 3D pass (vp / view row-major, flipY -1 as the cinematics draw)
function M.draw3d(s, vp, view, opts)
  local P = SP()
  for _, ma in ipairs(P.liveModels(s.fx1seqs or {})) do pcall(ma.draw, ma, vp, view, opts or { flipY = -1, texMatrix = true }) end
end

-- the particles over the picture: vp = the frame's view-projection, (x, y, w, h) = the picture rect; returns the screen
-- colour key { r, g, b, a } (0..255) when a sequence sets one
function M.drawFx(s, vp, x, y, w, h)
  local P = SP()
  s.vp = vp
  local L, ui = { view = { x = x, y = y, w = w, h = h } }, { s = 1, ox = 0, oy = 0 }
  for _, q in ipairs(s.fx1seqs or {}) do
    local ok, err = pcall(P.draw, s, q, L, ui)
    if not ok then M.stats.err = tostring(err) end
  end
  local screen = (#(s.fx1seqs or {}) > 0) and P.colours(s.fx1seqs) or nil
  return screen
end

return M
