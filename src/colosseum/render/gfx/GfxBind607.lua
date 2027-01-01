-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- WHAT A PART TELLS ITS SHADER, WORKED OUT ONCE (GFX-ANDROID60-7, tag "-- droid607").
--
-- GfxSurface.bind runs for every part drawn: which material kind is it, which height map, how deep, which gate, is it a sky, does it lie
-- on another surface ... thirty questions, two dozen calls, and the answers are the same frame after frame. On a phone (no JIT) that was a
-- quarter of a road's processor time (MEASURED, stand-in, R4: 3.1 of 14.5 ms). Now the answers are kept with the part, and used again
-- as long as nothing they are made of changed:
--   * the frame's part of it (settings, room, kind of scene, look, map options, the room / stage model): M.epoch, looked at once a frame;
--   * the maps let go or rebuilt: GfxHeight.gen607;
--   * the part's part of it: its picture, enhanced maps, light set (drawEnv), model, sky test, see-through, pull, cut, layers.
-- Kept only when every answer is final (kind known, height map there, wrap known) and never for water (it copies the depth and sets a
-- depth mode of its own). A shader that was last told the very same answers is told nothing.
-- M.ON = false = every part asks again, as before.

local M = { ON = true, TRIES = 400 }
M.stats = { hit = 0, keep = 0, epochs = 0 }

local WEAK = { __mode = "k" }
-- roadleak1: the model an answer was made for is named weakly: it holds the part, the part is the key, so neither ever went (Lua 5.1)
local WEAKV = { __mode = "v" }
local memo = setmetatable({}, WEAK) -- part -> picture -> its answers
M.memo = memo
local V, now = {}, 0
local MC, H, P1, P3, HO, D60, S23, P6
local function mods()
  MC = require("src.colosseum.render.gfx.GfxMatClass")
  H = require("src.colosseum.render.gfx.GfxHeight")
  P1 = require("src.colosseum.render.gfx.GfxPbr1")
  P3 = require("src.colosseum.render.gfx.GfxPbr3")
  HO = require("src.colosseum.render.gfx.GfxHoles606")
  D60 = require("src.colosseum.render.gfx.GfxDroid60")
  P6 = require("src.colosseum.render.gfx.GfxPlain606")
end

-- the number of the frame's state: another one as soon as anything the answers are made of differs from the frame before
local NONE = {}
local W = {}
local function put(i, v) W[i] = v end
function M.epoch(st)
  local e = st.ep607
  if e then return e end
  if not MC then mods() end
  local s, lk, o, Surf = st.surf, st.look or NONE, st.owner, require("src.colosseum.render.gfx.GfxSurface")
  local ot = type(o) == "table" and o or NONE
  put(1, s.on); put(2, s.mode); put(3, s.char); put(4, s.depth); put(5, s.pom); put(6, s.mat); put(7, s.water)
  put(8, lk.on); put(9, lk.boost); put(10, lk.stage); put(11, st.kind); put(12, st.roomName); put(13, st.eff); put(14, o)
  put(15, ot.room); put(16, ot.stage); put(17, P1.on(st)); put(18, P6.gen); put(19, MC.partKind); put(20, H.sig("groove")); put(21, H.sig("detail"))
  put(22, H.sig("stage")); put(23, Surf.CUT606); put(24, Surf.HOLES606); put(25, Surf.PULL_KEEPS_DEPTH); put(26, Surf.SINK_MAX); put(27, ot.index); put(28, ot.rec)
  put(29, Surf.PLUS_DEPTH); put(30, Surf.PLUS_LIGHT_GROUT); put(31, Surf.DEPTH_TEXELS); put(32, H.opts.pbr)
  local same = true
  for i = 1, 32 do if V[i] ~= W[i] then V[i] = W[i]; same = false end end
  if not same then now = now + 1; M.stats.epochs = M.stats.epochs + 1 end
  st.ep607 = now
  return now
end

-- are the kept answers good for this part now? then they are told to the shader (what it does not hold already) -> true
function M.hit(sh, st, part, img, m, sc, lastBd)
  local r = memo[part]
  r = r and r[img] -- (by picture too: people of one model blink on their own, each blink another picture)
  if not r or r.m ~= m or r.env ~= st.drawEnv or r.model[1] ~= st.drawModel or r.ep ~= M.epoch(st) or r.gen ~= H.gen607 or (m and r.nrm ~= m.nrm)
    or r.xlu ~= part.translucent or r.zb ~= part.zBias or r.cut ~= part.alphaCut or r.lay ~= part.layers or r.nta ~= part.noTexAlpha or r.mask ~= part.mask then return false end
  if not r.fin then -- its kind can still change with its height map or its colour
    local d = part.diffuse
    if H.maps[img] ~= r.hm or d ~= r.df or d[1] ~= r.d1 or d[2] ~= r.d2 or d[3] ~= r.d3 or d[4] ~= r.d4 then return false end
  end
  S23 = S23 or package.loaded["src.colosseum.models.Sky23"]
  local c23 = S23 and S23.cur
  if (c23 and c23.sky23 or false) ~= r.sky or r.hole ~= HO.of[img] then return false end
  -- the maps follow the picture's wrap (parts with the same picture can differ in it)
  local wS, wT = D60._wS, D60._wT
  local ws, wt = wS[img], wT[img]
  if ws == nil then ws, wt = img:getWrap() end
  local a = r.map; if a and (wS[a] ~= ws or wT[a] ~= wt) then pcall(a.setWrap, a, ws, wt) end
  a = r.nrm; if a and r.wrapM and (wS[a] ~= ws or wT[a] ~= wt) then pcall(a.setWrap, a, ws, wt) end
  a = r.orm; if a and r.wrapM and (wS[a] ~= ws or wT[a] ~= wt) then pcall(a.setWrap, a, ws, wt) end
  if lastBd[sh] ~= r.bd then lastBd[sh] = r.bd; pcall(sh.send, sh, "ngBackdrop", r.bd) end
  if sc._r607 ~= r then
    local Surf = M.Surf
    local s1, sv = Surf._s1, Surf._sv
    if r.on == 1 then
      if sc.ngSurfMap ~= r.map then s1(sh, sc, "ngSurfMap", r.map) end
      local o = sc.ngSurfSize
      if not o or o[1] ~= r.mw or o[2] ~= r.mh then sv(sh, sc, "ngSurfSize", 2, r.mw, r.mh) end
      if sc.ngSurfEnc ~= r.enc then s1(sh, sc, "ngSurfEnc", r.enc) end
      if sc.ngSurfDt ~= r.dt then s1(sh, sc, "ngSurfDt", r.dt) end
      if sc.ngCut606 ~= r.cut6 then s1(sh, sc, "ngCut606", r.cut6) end
      if r.holeOn == 1 then pcall(sh.send, sh, "gxlTex0", r.hole.img) end
      o = sc.ngHole606
      if not o or o[1] ~= r.holeOn or o[2] ~= r.holeW then sv(sh, sc, "ngHole606", 2, r.holeOn, r.holeW) end
    end
    if sc.ngSurfOn ~= r.on then s1(sh, sc, "ngSurfOn", r.on) end
    local g = sc.ngSurfGate
    if not g or g[1] ~= r.g1 or g[2] ~= r.g2 or g[3] ~= r.g3 or g[4] ~= r.g4 then sv(sh, sc, "ngSurfGate", 4, r.g1, r.g2, r.g3, r.g4) end
    if sc.ngSurfZK ~= r.zk then s1(sh, sc, "ngSurfZK", r.zk) end
    if sc._p607 ~= r.P then
      local P, Q = r.P, r.Q
      sv(sh, sc, "ngMatP", 4, P[1], P[2], P[3], P[4])
      sv(sh, sc, "ngMatQ", 4, Q[1], Q[2], Q[3], Q[4])
      s1(sh, sc, "ngMatR", r.R)
      sc._p607 = P
    end
    if sc._v607 ~= r.vk then sv(sh, sc, "ngVote", 3, r.v1, r.v2, r.v3); sc._v607 = r.vk end
    sc._r607 = r
  end
  P1.sendDraw(sh, st)
  P3.sendDraw(sh, st, part)
  M.stats.hit = M.stats.hit + 1
  return true
end

-- GfxSurface.bind worked everything out (sc = what the shader holds now): kept, if it is all final
function M.keep(st, part, img, m, sc, bd, kind, on, map, rec, wrapM, g1, g2, g3, g4, zk, P, Q, R, vote)
  if kind == "water" or st.forceKind or part.image ~= img then return end
  if not MC then mods() end
  local c = MC.partKind[part]
  local fin = part.ngKind and true or c and c.final and c.env == (st.drawEnv and true or false) or false
  local df = part.diffuse
  if not fin and not (type(MC.stats[img]) == "table" and df) then return end -- (its picture is not measured yet)
  if rec == "wait" then return end
  local c23 = S23 and S23.cur
  if not S23 then S23 = package.loaded["src.colosseum.models.Sky23"]; c23 = S23 and S23.cur end
  local h = on == 1 and sc.ngHole606 or nil
  local z = on == 1 and sc.ngSurfSize or nil
  local v1, v2, v3 = 0, 0, 0
  if vote then v1, v2, v3 = vote.light and 1 or 0, vote.tiled and 1 or 0, vote.dark and 1 or 0 end
  local all = memo[part]
  if not all then all = setmetatable({}, WEAK); memo[part] = all end
  local n = all[img] and all[img].n + 1 or 1
  if n > M.TRIES then return end -- (its answers keep changing: not worth keeping)
  local r = { n = n, fin = fin } -- (always a new one: a shader may still name the old one as what it holds)
  if not fin then r.hm, r.df, r.d1, r.d2, r.d3, r.d4 = H.maps[img], df, df[1], df[2], df[3], df[4] end
  r.m, r.env, r.model, r.ep, r.gen = m, st.drawEnv, setmetatable({ st.drawModel }, WEAKV), M.epoch(st), H.gen607
  r.xlu, r.zb, r.cut, r.lay, r.nta, r.mask = part.translucent, part.zBias, part.alphaCut, part.layers, part.noTexAlpha, part.mask
  r.nrm, r.orm, r.wrapM = m and m.nrm, m and m.orm or nil, wrapM
  r.sky, r.bd = c23 and c23.sky23 or false, bd
  r.on, r.map, r.mw, r.mh, r.enc, r.dt = on, map, z and z[1], z and z[2], sc.ngSurfEnc, sc.ngSurfDt
  r.cut6, r.hole, r.holeOn, r.holeW = sc.ngCut606, HO.of[img], h and h[1] or 0, h and h[2] or 1
  r.g1, r.g2, r.g3, r.g4, r.zk = g1, g2, g3, g4, zk
  r.P, r.Q, r.R, r.v1, r.v2, r.v3, r.vk = P, Q, R, v1, v2, v3, v1 + 2 * v2 + 4 * v3
  all[img] = r
  M.stats.keep = M.stats.keep + 1
end

return M
