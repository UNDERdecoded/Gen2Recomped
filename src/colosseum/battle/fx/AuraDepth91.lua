-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE SHADOW REVEAL'S SMOKE BEHIND THE POKeMON (story r91, -- r91). Dolphin (scratch colosseum/r90 dol90 r90a
-- f860-f1020): the smoke of wzx_dark_pokemon_battle(02) sits AROUND the Shadow POKeMON - its body stays in front of
-- the puffs behind it (the GX particle draw compares Z). The port drew every battle sequence's particles after the
-- 3D pass, over the picture (SeqPlayer1.draw from MoveFx1: no depth test), so 400 dark puffs covered the whole
-- POKeMON: the "black blobs". The colours were already the game's (measured: the smoke's purple pixels p10 / p50 /
-- p90 within a few levels of Dolphin's, kit r90 py/col91.py) - the TEV (ParticleDraw1, FROM CODE) is unchanged.
-- Here a sequence marked `depth91` (ShadowReveal's auras) is drawn INSIDE the battle's 3D pass, before Gfx.finish,
-- each quad at its own depth against the scene's depth buffer (no write) - fx/Ptcl12.drawVp's per-quad trick -
-- and skipped by the later overlay draw. M.OFF = the old overlay draw.

local M = {}
M.OFF = false
M.stats = { drawn = 0, skipped = 0, errors = 0 }

local function drawSeq(app, s, vp, cw, ch)
  local SP = require("src.colosseum.battle.fx.SeqPlayer1")
  local P12 = require("src.colosseum.battle.fx.Ptcl12")
  local k = SP.genScale and SP.genScale(app, s) or 1
  local yaw = math.rad(s.a and s.a.facing or 0)
  local cy, sy = math.cos(yaw), math.sin(yaw)
  local oImage = P12.image
  P12.image = function(f, key) return SP.image(f, key) end
  for _, e in ipairs(s.systems or {}) do
    if e.sys and #e.sys.particles > 0 then
      local x, y, z = SP.anchorOf(app, s, e.r)
      local saved = {}
      for i, p in ipairs(e.sys.particles) do
        saved[i] = { p.x, p.y, p.z, p.size }
        local px, py, pz = p.x or 0, p.y or 0, p.z or 0
        p.x, p.y, p.z = x + k * (px * cy + pz * sy), y + k * py, z + k * (-px * sy + pz * cy)
        p.size = (p.size or 1) * k
      end
      if M.TRACE then -- r93: where the puffs sit (harness trace: anchor, scale, the puffs' box in world units)
        local b = { 1e9, 1e9, 1e9, -1e9, -1e9, -1e9 }
        for _, p in ipairs(e.sys.particles) do
          b[1], b[2], b[3] = math.min(b[1], p.x), math.min(b[2], p.y), math.min(b[3], p.z)
          b[4], b[5], b[6] = math.max(b[4], p.x), math.max(b[5], p.y), math.max(b[6], p.z)
        end
        M.last = { t = app.t, r = e.r, x = x, y = y, z = z, k = k, n = #e.sys.particles, box = b }
      end
      local ok, err = pcall(P12.drawVp, app.f, { sys = e.sys, groups = e.groups }, vp, cw, ch, false, true)
      for i, p in ipairs(e.sys.particles) do local v = saved[i]; if v then p.x, p.y, p.z, p.size = v[1], v[2], v[3], v[4] end end
      if not ok then M.stats.errors = M.stats.errors + 1; M.lastError = tostring(err) end
    end
  end
  P12.image = oImage
  s.depth91at = app.t
  M.stats.drawn = M.stats.drawn + 1
end

-- cbfx1: COLOSSEUM draws the reveal smoke BEFORE the battlers (stage -> smoke -> POKeMON / trainers): depth-tested
-- against the stage, no depth write, so every battler drawn after it covers the puffs in front of it. Dolphin (kit
-- colosseum/cbfx1 dol frames r90a/m*: f0 the end of the reveal) shows the smoke round and behind the POKeMON with its
-- whole body clear; r93's trace put half the puffs between the camera and the body (they covered it). RECONSTRUCTED
-- order (the GX draw list not traced). Called by BattleApp.draw3d right after the stage; XD battles (app.xd17) keep the
-- r91 draw after the actors. M.PRE_OFF = the r91 order.
M.PRE_OFF = false
function M.preActors(app, vp)
  if M.OFF or M.PRE_OFF or not (type(app) == "table" and app.fx1seqs and vp) or app.xd17 then return end
  local g = love.graphics
  local cv = g.getCanvas()
  local cw, ch = cv and cv:getWidth() or g.getWidth(), cv and cv:getHeight() or g.getHeight()
  for _, s in ipairs(app.fx1seqs) do
    if s.depth91 then
      local ok, err = pcall(drawSeq, app, s, vp, cw, ch)
      if not ok then M.stats.errors = M.stats.errors + 1; M.lastError = tostring(err) end
      M.stats.pre = (M.stats.pre or 0) + 1
    end
  end
  g.setColor(1, 1, 1, 1)
end

function M.install()
  if M._installed then return end
  M._installed = true
  local Gx = require("src.colosseum.render.gfx.Gfx")
  local oFinish = Gx.finish
  Gx.finish = function(owner, vp, view, ...)
    if not M.OFF and type(owner) == "table" and owner.fx1seqs and vp then
      local g = love.graphics
      local cv = g.getCanvas()
      local cw, ch = cv and cv:getWidth() or g.getWidth(), cv and cv:getHeight() or g.getHeight()
      for _, s in ipairs(owner.fx1seqs) do
        if s.depth91 and s.depth91at ~= owner.t then -- cbfx1: not when preActors drew it this frame
          local ok, err = pcall(drawSeq, owner, s, vp, cw, ch)
          if not ok then M.stats.errors = M.stats.errors + 1; M.lastError = tostring(err) end
        end
      end
    end
    do local okD, errD = pcall(function() require("src.colosseum.battle.fx.SeqDepth9").finish(owner, vp) end); if not okD then M.lastError = tostring(errD) end end -- cbfx9: every Colosseum move sequence's particles depth-tested (FROM CODE 0x8016B4A0: GXSetZMode LEQUAL)
    return oFinish(owner, vp, view, ...)
  end
  local SP = require("src.colosseum.battle.fx.SeqPlayer1")
  local oDraw = SP.draw
  SP.draw = function(app, s, ...)
    if not M.OFF and s and s.depth91 and app and s.depth91at == app.t then M.stats.skipped = M.stats.skipped + 1; return end
    local D9 = package.loaded["src.colosseum.battle.fx.SeqDepth9"] -- cbfx9: drawn in the 3D pass this frame -> the overlay call runs (Cmd4's pre-draw) with no systems
    if D9 and D9.drawnThisFrame(app, s) then
      local sv = s.systems; s.systems = {}
      local okD, r = pcall(oDraw, app, s, ...)
      s.systems = sv
      if not okD then M.lastError = tostring(r) end
      return
    end
    return oDraw(app, s, ...)
  end
end

return M
