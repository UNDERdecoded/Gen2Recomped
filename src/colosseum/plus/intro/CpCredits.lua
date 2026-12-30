-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ POST-CREDITS MONTAGE "MEANWHILE..." (cpcred1; docs/colosseum/CPLUS_INTRO.md "Post-credits").
-- Plays right after the DISC's own ending credits (field/Ending45's staff roll) when they roll inside a COLOSSEUM+ run - before
-- the disc's "save?" question (field/Ending46.after). Never in vanilla (PlusBoot never loads there, so nothing is wrapped) and
-- never after the + League's own credits (plus/league: a different path). Skippable like the opening (any button -> "Press
-- again to skip"), replayable with M.replay(fe) from the front end (the same slot the opening's replay uses).
-- Drawn by the opening cinematic's own player (CpIntro: letterbox, bloom, cards, skip prompt) with this montage's shot list
-- (CpcShots) and cast (the legendaries' disc battle models by species index, loaded one per frame behind the black card).
-- Also installs CpcLore (the pre-credits lines of E13 / E14 / LQ17).
-- Original code. -- cpcred1

local M = {}
M.FLAG = "cpcred1.seen"
M.OFF = false
M.stats = { installs = 0, hooks = 0, plays = 0, finished = 0, skipped = 0, replays = 0, loaded = 0, err = nil }

local function plusField(f)
  local B = package.loaded["src.colosseum.plus.PlusBoot"]
  local s = B and B.active
  if s == nil or f == nil then return false, s end
  if f.host ~= nil and f.host.plus == s then return true, s end
  local h = s.host -- the session's runtime host: its game's screen is the + field (PlusField P:field)
  return h ~= nil and h.plus == s and h.game ~= nil and h.game.screen == f, s
end
M.plusField = plusField

-- the cast loader (the disc's battle model by species, posed with its idle clip; drawn at the height the shot asks for)
local function loadCast(pf, species)
  local S = require("src.colosseum.field.FieldSummary17")
  local d = S.data(pf)
  local archive = d and S.archiveFor(d, species, 0)
  local rec = archive and S.record(pf, archive)
  if not rec then return nil end
  local A = require("src.colosseum.field.FieldActor")
  local ok, mdl = pcall(A.model, pf, rec)
  if not (ok and mdl and mdl.mesh) then return nil end
  local a = { m = mdl, rec = rec, archive = archive, frame = 0, species = species, char = species } -- char: no head / trail anchors
  local info = d.models and d.models[archive]
  local nClips = mdl.anims and #mdl.anims.clips or 0
  a.idle = (info and info.idle and info.idle + 1 <= nClips) and info.idle + 1 or (nClips > 0 and 1 or nil)
  a.clip = a.idle and A.clip(mdl, a.idle) or nil
  local mh = (rec.bmax and rec.bmin) and (rec.bmax[2] - rec.bmin[2]) or 17
  a.k = 17 / math.max(1, mh) -- the player scales by spec.h / 17 (CpiShots2: H.npc)
  a.baseY = rec.bmin and rec.bmin[2] or 0
  a.info, a.nClips = info, nClips -- cpwreck3: the motion table (CpcBeat.register: clips by role)
  require("src.colosseum.plus.intro.CpcAct").warm(a) -- cpcanim2: its rig, here in the load queue
  return a
end
M.loadCast = loadCast

-- a montage player: the opening's player object, re-listed with this montage's shots and cast
function M.new(pf, opts)
  opts = opts or {}
  local CpIntro = require("src.colosseum.plus.intro.CpIntro")
  local Shots = require("src.colosseum.plus.intro.CpcShots")
  local pl = CpIntro.new(pf, { only = {}, low = opts.low })
  pl.agatePf7 = pf -- cpworld7: for CpcAgate.warmStep
  pl.list = Shots.list()
  pl.cpcQueue = {}
  if Shots.castNames then for _, who in ipairs(Shots.castNames()) do pl.cpcQueue[#pl.cpcQueue + 1] = { who, Shots.SPECIES[who][1] } end -- cpwreck3: only the drawn cast
  else for who, v in pairs(Shots.SPECIES) do pl.cpcQueue[#pl.cpcQueue + 1] = { who, v[1] } end end
  table.sort(pl.cpcQueue, function(a, b) return a[1] < b[1] end)
  -- cpwreck3: a card with plate = true gets a soft dark band behind it (readable over bright cages, snow, flashes)
  local oCard = pl.drawCard
  pl.drawCard = function(self, card, x, y, w, h)
    if card and card.plate and (card.a or 0) > 0.01 then pcall(M.drawPlate, card, x, y, w, h) end
    if card and card.plate == true then -- cpwreck5: CpIntro's drawCard now reads a NUMERIC plate (cpintro9); ours is drawn above
      local c2 = {}; for k, v in pairs(card) do c2[k] = v end; c2.plate = nil; card = c2
    end
    return oCard(self, card, x, y, w, h)
  end
  -- cpwreck4: after a beat subject (spec.measure) is drawn, its posed world box goes to S.mem.bnd[who] (CpcBeat frames on it)
  local oDA = pl.drawActor
  pl.drawActor = function(self, spec, vp, view, skin)
    local sk -- cpwreck5: the anime layer's bone pass (clip cross-fade + tremor) for this draw only (CpcAnime.chanHook)
    if spec and spec.anim then
      local a = self.actors[spec.who]
      sk = a and a.m and a.m.mesh and a.m.mesh.skin and a.m.mesh.skin.skeleton
      if sk then local okH, h = pcall(function() return require("src.colosseum.plus.intro.CpcAnime").chanHook(a, spec) end); sk.chanHook = okH and h or nil end
    end
    local okR, r = pcall(oDA, self, spec, vp, view, skin)
    if sk then sk.chanHook = nil end
    if not okR then error(r, 0) end
    if spec and spec.measure then pcall(M.measure, self, spec) end
    return r
  end
  -- cpwreck5: a shot with its own 2D draw (CpcStills: THE DELIVERY RECORD's surveillance stills) replaces the 3D pass; the skip
  -- prompt still shows. The stills' canvases go with the player (release) or once the shot is over (update below).
  local oDraw, oRel = pl.draw, pl.release
  pl.draw = function(self, x, y, w, h)
    local sh = self:shot()
    if sh and sh.draw2d then
      local okD, eD = pcall(sh.draw2d, self, sh, x, y, w, h)
      if not okD then M.stats.err = tostring(eD) end
      if self.skipAsk and self.drawSkip then local ph = math.min(h, math.floor(w / 2.35)); pcall(self.drawSkip, self, x, y, w, h, ph) end
      if self.out then love.graphics.setColor(0, 0, 0, math.min(1, self.out / 0.6)); love.graphics.rectangle("fill", x, y, w, h); love.graphics.setColor(1, 1, 1, 1) end
      return
    end
    if self.cpcStills then pcall(function() require("src.colosseum.plus.intro.CpcStills").release(self) end) end
    local an = self.S and self.S.anime -- cpwreck5: the anime accents (CpcAnime.accents)
    if an and an.invert and not self.low then
      local okI = pcall(M.drawInverted, self, oDraw, x, y, w, h)
      if okI then pcall(M.drawAccents, self, an, x, y, w, h); return end
    end
    local r = oDraw(self, x, y, w, h)
    if an then pcall(M.drawAccents, self, an, x, y, w, h) end
    return r
  end
  pl.release = function(self, ...)
    pcall(function() require("src.colosseum.plus.intro.CpcStills").release(self) end)
    pcall(function() require("src.colosseum.plus.intro.CpcSound").stop() end) -- cpworld5
    return oRel(self, ...)
  end -- cpwreck5
  -- one model per update while the black card plays (keeps the first frames smooth)
  local oUpd = pl.update
  pl.update = function(self, dt)
    local q = self.cpcQueue
    if q and #q > 0 then
      local n = (self.shotIx == 1) and 1 or #q -- past the card: whatever is left, now
      for _ = 1, n do
        local e = table.remove(q, 1)
        if not e then break end
        local ok, a = pcall(loadCast, pf, e[2])
        if ok and a then self.actors[e[1]] = a; M.stats.loaded = M.stats.loaded + 1
          pcall(function() require("src.colosseum.plus.intro.CpcBeat").register(e[1], a.info, a.nClips) end) end -- cpwreck3
      end
    elseif self.shotIx == 1 and self.sets and not self.craftReady then -- cpworld1: the chases' detailed craft (CpiCraft), one a frame on the open card
      local okP, done = pcall(function() return require("src.colosseum.plus.intro.CpiCraft").prebuild({ sets = self.sets }, { "bike", "gunship", "boat", "sub", "drone" }) end)
      self.craftReady = (not okP) or done
    elseif self.shotIx == 1 and self.craftReady and not self.peonWarm then -- cpchase2: the Cipher peon crews' rigs + first draw, a step a frame on the open card
      local okW, dW = pcall(function() return require("src.colosseum.plus.intro.CpiCraft").warmPeonsStep(self) end)
      self.peonWarm = (not okW) or dW
    end
    if not (q and #q > 0) and self.sets and not self.cpcPreDone then -- cpworld4: the places, built ahead a slice a frame (CpcShots.prebuildStep; alongside the craft)
      local okS, d = pcall(function() return require("src.colosseum.plus.intro.CpcShots").prebuildStep(self.sets, self.list, self.low, self.low and 4 or 5) end)
      self.cpcPreDone = (not okS) or d
    elseif self.cpcPreDone and not self.agateWarm7 then -- cpworld7: Agate's fall look (CpcAgate), one phase a frame after the places (was one ~120 ms frame at the grove)
      local okA, dA = pcall(function() return require("src.colosseum.plus.intro.CpcAgate").warmStep(self.agatePf7) end)
      self.agateWarm7 = (not okA) or dA
    end
    pcall(function() require("src.colosseum.plus.intro.CpcSound").tick(dt) end) -- cpworld5: the waterfall loop fades when the falls leave the picture
    return require("src.colosseum.plus.intro.CpcStillsAhead").update(self, dt, oUpd) -- cpcanim4: + the delivery record's pictures, a slice a frame
  end
  M.stats.plays = M.stats.plays + 1
  return pl
end

-- cpwreck5: THE ANIME ACCENTS over a beat's picture - the inverted impact frame (the whole frame drawn into a canvas, shown
-- through a negative / ink shader for a few frames on the decisive hit; desktop only), speed lines (radial to the subject on
-- impacts, horizontal on a whip pan; kept off the card's band while a card reads) and the impact flash
local invSh, invCv
function M.drawInverted(pl, oDraw, x, y, w, h)
  local g = love.graphics
  if not invSh then
    invSh = g.newShader([[
      vec4 effect(vec4 col, Image tex, vec2 uv, vec2 sc) {
        vec3 n = 1.0 - Texel(tex, uv).rgb;
        float l = smoothstep(0.2, 0.8, dot(n, vec3(0.3, 0.59, 0.11)));
        return vec4(mix(vec3(l), n, 0.4), 1.0) * col;
      }]])
  end
  local W, H = g.getDimensions()
  if not invCv or invCv:getWidth() ~= W or invCv:getHeight() ~= H then if invCv then invCv:release() end; invCv = g.newCanvas(W, H) end
  g.push("all"); g.setCanvas(invCv); g.clear(0, 0, 0, 1); oDraw(pl, x, y, w, h); g.pop()
  g.push("all"); g.setShader(invSh); g.setColor(1, 1, 1, 1); g.draw(invCv, 0, 0); g.pop()
end
local lineSeed, lineT = {}, -1
function M.drawAccents(pl, an, x, y, w, h)
  local g = love.graphics
  local ph = math.min(h, math.floor(w / 2.35))
  local py = y + math.floor((h - ph) / 2)
  local la = an.lines or 0
  if la > 0.02 then
    local cx, cy = 0.5, 0.45
    local Cam = require("src.colosseum.plus.intro.CpiCam")
    if pl.vp and an.center then local sx, sy = Cam.project(pl.vp, an.center); if sx then cx, cy = sx, sy end end
    local T = pl.T or 0
    if math.floor(T * 30) ~= lineT then lineT = math.floor(T * 30); for i = 1, 40 do lineSeed[i] = love.math.random() end end
    g.push("all")
    local card = pl.S and pl.S.card
    g.setScissor(x, py, w, (card and (card.a or 0) > 0.1) and ph * 0.68 or ph)
    local col = an.col or { 1, 1, 1 }
    g.setBlendMode("add")
    local n = pl.low and 18 or 34
    if an.kind == "h" then
      for i = 1, n do
        local yy = py + lineSeed[i] * ph
        local len = w * (0.3 + 0.5 * lineSeed[(i % 40) + 1])
        g.setColor(col[1], col[2], col[3], 0.22 * la)
        g.polygon("fill", x + w - len * lineSeed[(i + 7) % 40 + 1], yy, x + w, yy - 1.2, x + w, yy + 1.2)
        g.polygon("fill", x, yy - 1, x, yy + 1, x + len * lineSeed[(i + 3) % 40 + 1], yy)
      end
    else
      local ox, oy = x + cx * w, py + cy * ph
      local R = math.sqrt(w * w + ph * ph)
      for i = 1, n do
        local a = lineSeed[i] * 2 * math.pi
        local r0 = ph * (0.28 + 0.18 * lineSeed[(i + 11) % 40 + 1])
        local wd = 0.006 + 0.01 * lineSeed[(i + 5) % 40 + 1]
        g.setColor(col[1], col[2], col[3], 0.3 * la)
        g.polygon("fill", ox + math.cos(a) * r0, oy + math.sin(a) * r0, ox + math.cos(a - wd) * R, oy + math.sin(a - wd) * R, ox + math.cos(a + wd) * R, oy + math.sin(a + wd) * R)
      end
    end
    g.pop()
  end
  if (an.flash or 0) > 0.02 then
    g.push("all"); g.setBlendMode("add"); g.setColor(1, 0.97, 0.9, 0.45 * an.flash); g.rectangle("fill", x, py, w, ph); g.pop()
  end
  g.setColor(1, 1, 1, 1)
end

-- cpwreck3: the card's backing plate (the same layout maths as CpIntro's drawCard: big line h * 0.06 / 0.085, sub h * 0.04)
local plateFonts = {}
function M.drawPlate(card, x, y, w, h)
  local g = love.graphics
  local px = math.max(8, math.floor(h * (card.small and 0.06 or 0.085) + 0.5))
  local f = plateFonts[px]
  if not f then f = g.newFont(px); plateFonts[px] = f end
  local n = #(card.lines or {})
  local lh = f:getHeight() * 1.15
  local top = card.low and (y + h * 0.8 - lh * n / 2) or (y + h * 0.5 - lh * n / 2 - (card.sub and lh * 0.3 or 0))
  local bot = top + n * lh + 4 + (card.sub and (h * 0.02 + h * 0.04 * 1.3) or 0)
  local pad = h * 0.03
  local y0, y1 = top - pad, bot + pad
  local a = card.a or 1
  for i = 0, 7 do -- soft top / bottom edges, solid middle
    local k = i / 8
    g.setColor(0, 0, 0, 0.07 * a)
    g.rectangle("fill", x + w * 0.08 * (1 - k), y0 + (y1 - y0) * k * 0.15, w * (1 - 0.16 * (1 - k)), (y1 - y0) * (1 - k * 0.3))
  end
  g.setColor(0, 0, 0, 0.3 * a)
  g.rectangle("fill", x + w * 0.16, y0 + pad * 0.5, w * 0.68, y1 - y0 - pad)
  g.setColor(1, 1, 1, 1)
end

-- cpwreck4: the posed world box of a drawn actor (the same model matrix as CpIntro P:drawActor: feet at pos, k from spec.h;
-- the skinned joints' box, padded by 18% of the height for fins / wings beyond the joints; unskinned: the record's box)
function M.measure(pl, spec)
  local a = pl.actors[spec.who]
  local S = pl.S
  if not (a and S and S.mem) then return end
  local Cam = require("src.colosseum.plus.intro.CpiCam")
  local H = require("src.colosseum.plus.intro.CpiShots").H
  local hb = H[spec.who] or H.npc or 17
  local k = a.k * (spec.h and spec.h / hb or 1)
  local w = Cam.model(spec.pos, spec.fwd or { 0, 0, 1 }, spec.up or { 0, 1, 0 }, k)
  local lift = -a.baseY * k
  w[4], w[8], w[12] = w[4] + w[2] / k * lift, w[8] + w[6] / k * lift, w[12] + w[10] / k * lift
  local pts = {}
  local sk = a.m.mesh and a.m.mesh.skin and a.m.mesh.skin.skeleton
  if sk and sk.world then
    for j = 1, sk.n or #sk.world do local q = sk.world[j]; if q then pts[#pts + 1] = { q[4], q[8], q[12] } end end
  end
  if #pts == 0 and a.rec.bmin and a.rec.bmax then
    local b0, b1 = a.rec.bmin, a.rec.bmax
    for i = 0, 7 do pts[#pts + 1] = { (i % 2 == 0) and b0[1] or b1[1], (i % 4 < 2) and b0[2] or b1[2], (i < 4) and b0[3] or b1[3] } end
  end
  if #pts == 0 then return end
  local x0, y0, z0, x1, y1, z1 = 1e9, 1e9, 1e9, -1e9, -1e9, -1e9
  for _, p in ipairs(pts) do
    local x = w[1] * p[1] + w[2] * p[2] + w[3] * p[3] + w[4]
    local y = w[5] * p[1] + w[6] * p[2] + w[7] * p[3] + w[8]
    local z = w[9] * p[1] + w[10] * p[2] + w[11] * p[3] + w[12]
    x0, y0, z0, x1, y1, z1 = math.min(x0, x), math.min(y0, y), math.min(z0, z), math.max(x1, x), math.max(y1, y), math.max(z1, z)
  end
  local pad = (spec.h or 17) * 0.18
  S.mem.bnd = S.mem.bnd or {}
  S.mem.bnd[spec.who] = { x0 - pad, y0 - pad, z0 - pad, x1 + pad, y1 + pad, z1 + pad }
end

local function markSeen(s)
  local st = s and s.store
  if st then pcall(st.setFlag, st, M.FLAG, true); pcall(st.save, st) end
end

-- the field's update / draw / keys go to the montage while it runs (wrapped once per field, outermost)
local function hookField(f)
  if f._cpcred1 then return end
  f._cpcred1 = true
  local oUpd, oDraw, oKey = f.update, f.draw, f.keypressed
  f.update = function(self, dt, ...)
    local c = self.cpcred
    if c and not c.finished then
      pcall(function() require("src.colosseum.ColosseumAudio").update() end)
      local ok, done = pcall(c.pl.update, c.pl, dt)
      if not ok then M.stats.err = tostring(done); done = true end
      if done then
        c.finished = true
        if c.pl.out then M.stats.skipped = M.stats.skipped + 1 else M.stats.finished = M.stats.finished + 1 end
        pcall(c.pl.release, c.pl)
        c.pl = nil
        local E46 = require("src.colosseum.field.Ending46")
        if c.after then c.after(self) else pcall(E46.after, self) end
      end
      return
    end
    return oUpd(self, dt, ...)
  end
  f.draw = function(self, ...)
    local c = self.cpcred
    if c and not c.finished and c.pl then
      local g = love.graphics
      g.clear(0, 0, 0, 1)
      local w, h = g.getDimensions()
      local ok, e = pcall(c.pl.draw, c.pl, 0, 0, w, h)
      if not ok then M.stats.err = tostring(e) end
      return
    end
    return oDraw(self, ...)
  end
  f.keypressed = function(self, key, ...)
    local c = self.cpcred
    if c and not c.finished then if c.pl then pcall(c.pl.press, c.pl, key) end; return end
    return oKey(self, key, ...)
  end
  for _, nm in ipairs({ "gamepadpressed", "mousepressed", "touchpressed" }) do
    local o = f[nm]
    if type(o) == "function" then
      f[nm] = function(self, ...)
        local c = self.cpcred
        if c and not c.finished then if c.pl then pcall(c.pl.press, c.pl, nm) end; return end
        return o(self, ...)
      end
    end
  end
end

-- Ending46.after (the disc's steps after the staff roll): in a + run the montage plays first, then the steps run as before
function M.wrapEnding()
  local okE, E46 = pcall(require, "src.colosseum.field.Ending46")
  if not okE or type(E46) ~= "table" or E46._cpcred1 then return false end
  E46._cpcred1 = true
  local oAfter = E46.after
  M.origAfter = oAfter
  E46.after = function(f, ...)
    if f and f.cpcred then
      if f.cpcred.finished then return oAfter(f, ...) end
      return -- playing (Ending46's hook asks every frame until after46 is set)
    end
    local plus, s = plusField(f)
    if M.OFF or not plus or f.after46 then return oAfter(f, ...) end
    local ok, pl = pcall(M.new, f.pf or f, {}) -- the field has .cache / .index: all the model loaders read
    if not ok or not pl then M.stats.err = tostring(pl); return oAfter(f, ...) end
    pcall(function() require("src.colosseum.ColosseumMusic").stop() end)
    f.cpcred = { pl = pl, after = oAfter }
    M.stats.hooks = M.stats.hooks + 1
    hookField(f)
    markSeen(s)
  end
  return true
end

-- PlusBoot.newSession ("-- cpcred1" line)
function M.install(session, req)
  M.stats.installs = M.stats.installs + 1
  M.session = session
  pcall(function() require("src.colosseum.plus.intro.CpcLore").install() end)
  pcall(M.wrapEnding)
  return true
end

-- the replay (from the front end's top menu, like CpIntro.replay; the front end's "cpintro" state plays any such player)
function M.replay(fe)
  if not (fe and fe.pf) then return false end
  local ok, pl = pcall(M.new, fe.pf, {})
  if not ok or not pl then return false end
  pcall(function() fe:musicStop() end)
  fe.state, fe.st = "cpintro", { t = 0, intro = pl, replay = true }
  M.stats.replays = M.stats.replays + 1
  return true
end

return M
