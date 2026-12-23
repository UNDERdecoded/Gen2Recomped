-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- XD ROUND 27 (XD-STORY, -- xd27s): THE PURIFICATION CEREMONY (the Purify Chamber's PURIFY). No game data here.
-- READ (the disc's files; docs/xd/FORMATS.md "Round 27 (XD-STORY)"): the chamber's archive set holds the ceremony's own
-- pieces - the battle-sequence archive wzx_relive_main (its models, camera, particles: the hologram ceremony), the song
-- stm_bgm_relive_ceremony and the fanfare stm_me_me_relive; the chamber's message table has no ceremony line (the
-- ceremony is wordless; 53597 / 53598 are its refusals). The sequence plays through the port's battle sequence player
-- (battle/fx/SeqPlayer1, as XD-MENUS' Xd30Evo plays the evolution's) with the POKeMON as its battler, its camera and
-- live models through Xd30Evo.render; when it ends the fanfare plays and the POKeMON is purified (Xd20Chamber.purify:
-- Xd8Field.purify -> the EXP release, the moves, the evolution check).
-- RECONSTRUCTED (the chamber module's own code is not read past the step / tempo functions): the order (sequence, then
-- the fanfare, then the purification), the hold after the sequence (FANFARE_HOLD s), no fade timings of its own.

local M = { ON = true }
M.SEQ = "wzx_relive_main"
M.SONG, M.FANFARE = "stm_bgm_relive_ceremony", "stm_me_me_relive"
M.MAX_TIME = 40 -- s: the sequence's cap
M.FANFARE_HOLD = 3.0
M.stats = { started = 0, ended = 0, noSeq = 0 }

local function SP() return require("src.colosseum.battle.fx.SeqPlayer1") end

-- (pure) a song's sound id by its stream name in XdMusic's doc
function M.soundByName(doc, name)
  if not (doc and doc.sounds and doc.streams) then return nil end
  for id, k in pairs(doc.sounds) do local st = doc.streams[k]; if st and st.name == name then return id end end
  return nil
end

local function playSong(f, name)
  local ok = pcall(function()
    local Mu = require("src.xd.XdMusic")
    local d = require("src.xd.Xd5Import").load(f.cache) -- XdMusic's own doc (sounds -> streams)
    local id = M.soundByName(d, name)
    if id then Mu.play(f.cache, id) end
  end)
  return ok
end

function M.new(f, m, onDone)
  local c = { f = f, m = m, onDone = onDone, t = 0, phase = "run", hold = { f = f } }
  M.stats.started = M.stats.started + 1
  playSong(f, M.SONG)
  local okD, D = pcall(SP().data, f)
  local id = okD and D and D.names and D.names[M.SEQ]
  if id then
    pcall(function() require("src.xd.Xd17Battle").install() end) -- XD's particle banks (as Xd30Evo)
    local app = { f = f, t = 0 }
    local a = { x = 0, y = 0, z = 0, facing = 0 }
    local okV, st = pcall(require("src.xd.Xd11Summary").modelView, c.hold, m)
    if okV and st and st.model then a.archive, a.m, a.clip, a.frame, a.st34 = st.archive, st.model, st.clip, st.frame, st end
    local s = SP().new(app, id, a)
    if s then c.e = { name = M.SEQ, id = id, app = app, a = a, s = s, t = 0 } end
  end
  if not c.e then M.stats.noSeq = M.stats.noSeq + 1 end
  return setmetatable(c, { __index = M })
end

function M:update(dt)
  dt = math.min(dt or 0, 0.1)
  self.t = self.t + dt
  if self.phase == "run" then
    local e = self.e
    local alive = false
    if e then
      e.t = e.t + dt
      e.app.t = e.t
      local P = SP()
      local cap = P.MAX_TIME
      P.MAX_TIME = M.MAX_TIME
      local ok, al = pcall(P.update, e.app, e.s)
      P.MAX_TIME = cap
      alive = ok and al
    end
    if not alive or self.t >= M.MAX_TIME then
      self.phase, self.t2 = "fanfare", 0
      playSong(self.f, M.FANFARE)
    end
  elseif self.phase == "fanfare" then
    self.t2 = self.t2 + dt
    if self.t2 >= M.FANFARE_HOLD then
      self.phase = "done"
      M.stats.ended = M.stats.ended + 1
      if self.onDone then self.onDone() end
    end
  end
end

function M:draw(L)
  local g = love.graphics
  g.setColor(0, 0, 0, 1)
  g.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h)
  local okV, st = pcall(require("src.xd.Xd11Summary").modelView, self.hold, self.m)
  if not (okV and st and st.model and st.cam) then return end
  local e = self.e
  if e and e.a and e.a.st34 == st then e.a.clip, e.a.frame = st.clip, st.frame end
  local w, h = math.max(32, math.floor(L.view.w)), math.max(32, math.floor(L.view.h))
  local X = require("src.xd.Xd30Evo")
  self.scene = self.scene or { f = self.f }
  local ok, cv, vp = pcall(X.render, self.hold, st, nil, w, h, e, self.scene)
  if not (ok and cv) then return end
  g.setColor(1, 1, 1, 1)
  g.draw(cv, L.view.x, L.view.y)
  if e and vp then
    e.app.project = function(_, _, _, px, py, pz)
      local cx = vp[1] * px + vp[2] * py + vp[3] * pz + vp[4]
      local cy = vp[5] * px + vp[6] * py + vp[7] * pz + vp[8]
      local cw = vp[13] * px + vp[14] * py + vp[15] * pz + vp[16]
      if cw <= 0.001 then return nil end
      return L.view.x + (cx / cw * 0.5 + 0.5) * w, L.view.y + (0.5 - cy / cw * 0.5) * h
    end
    g.push("all")
    pcall(SP().draw, e.app, e.s, L, { s = 1, ox = 0, oy = 0 })
    g.pop()
  end
  if self.phase == "fanfare" then -- the white flash of the opened heart (RECONSTRUCTED)
    local a = math.max(0, 1 - (self.t2 or 0) / 1.0)
    if a > 0 then g.setBlendMode("add"); g.setColor(a, a, a, 1); g.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h); g.setBlendMode("alpha") end
  end
  g.setColor(1, 1, 1, 1)
end

return M
