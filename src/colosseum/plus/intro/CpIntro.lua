-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPENING CINEMATIC "THE AERIE" (cpintro1; docs/colosseum/CPLUS_INTRO.md). The user (2026-12-26): a 3D
-- cinematic before the prologue and before the snag-machine theft: Mew and Mewtwo caught (normal), turned Shadow in a
-- polished floating lab, breaking out, bringing it down into the desert, rising in a double helix and splitting apart.
--
-- FLOW: PlusBoot.newSession calls M.install (one "-- cpintro1" line). We wrap the game's front end at run time (as
-- prologue/Prologue.wrapFront does, installed after it so we run first): when a + run's NEW GAME would start the opening
-- movie (FrontEnd:go("movie", openingdemo, after = "story")), the front end enters our state "cpintro" instead; at the
-- end (or a skip) we call FrontEnd:go again with the same arguments and the prologue question / P1 / the opening carry on
-- untouched. CONTINUE never reaches that call; a vanilla run never loads this file.
-- PLAYER: M.new(pf, opts) -> player:update(dt) (true when done) / :draw(x, y, w, h) / :press(action) / :release().
-- pf = the front end's own pseudo-field { cache, index, texCache }: Mewtwo / Mew are the player's own disc models by
-- species id (FieldSummary17, like the + rooms' captives); nothing from the disc is stored in the repo.
-- SKIP: any button shows "Press again to skip" (2.5 s); a second press fades out (0.6 s). REPLAY: M.replay(fe).
-- Original code. -- cpintro1

local Cam = require("src.colosseum.plus.intro.CpiCam")
local Gfx = require("src.colosseum.plus.intro.CpiGfx")
local Shadow = require("src.colosseum.plus.intro.CpiShadow")
local Set = require("src.colosseum.plus.intro.CpiSet")
local Shots = require("src.colosseum.plus.intro.CpiShots")
local Skin = require("src.colosseum.plus.intro.CpiSkin") -- cpintro2
local Audio = require("src.colosseum.plus.intro.CpiAudio") -- cpintro6
local Rig = require("src.colosseum.plus.intro.CpiRig") -- cpintro9: the custom bone layer
local Act = require("src.colosseum.plus.intro.CpcAct") -- cpcanim2: the POKeMON's acting layer
local Anime = require("src.colosseum.plus.intro.CpiAnime") -- cpintro9: hit-stop, impact frames, speed lines
local Trail4 = require("src.colosseum.plus.intro.CpiTrail4") -- cptrail4: Mew / Mewtwo trails from rig joints

local M = {}
M.OFF = false
M.SPECIES = { mewtwo = 150, mew = 151 }
M.SKIP_WINDOW = 2.5
M.SKIP_FADE = 0.6
M.ASPECT = 2.35 -- the letterbox
M.PHONE_SLOW, M.PHONE_FAST, M.PHONE_MIN_SCALE = 1 / 27, 1 / 50, 0.42 -- cpintro6: the phone's adaptive render scale
M.stats = { installs = 0, plays = 0, skips = 0, finished = 0, noFront = 0, models = {}, ms = {}, err = nil, shots = 0 }
M.session = nil

local function isPhone()
  local ok, os_ = pcall(function() return love.system.getOS() end)
  return ok and (os_ == "Android" or os_ == "iOS")
end
M.isPhone = isPhone

-- ==== actors (the disc's battle models by species, posed with their idle clip) ===============================================
local function loadActor(pf, species, height)
  local S = require("src.colosseum.field.FieldSummary17")
  local d = S.data(pf)
  local archive = d and S.archiveFor(d, species, 0)
  local rec = archive and S.record(pf, archive)
  if not rec then return nil, "no record for species " .. tostring(species) end
  local A = require("src.colosseum.field.FieldActor")
  local ok, mdl = pcall(A.model, pf, rec)
  if not (ok and mdl and mdl.mesh) then return nil, "no model " .. tostring(archive) end
  local a = { m = mdl, rec = rec, archive = archive, frame = 0, species = species }
  local info = d.models and d.models[archive]
  local nClips = mdl.anims and #mdl.anims.clips or 0
  a.idle = (info and info.idle and info.idle + 1 <= nClips) and info.idle + 1 or (nClips > 0 and 1 or nil)
  a.clip = a.idle and A.clip(mdl, a.idle) or nil
  local mh = (rec.bmax and rec.bmin) and (rec.bmax[2] - rec.bmin[2]) or 17
  a.k = height / math.max(1, mh)
  a.baseY = rec.bmin and rec.bmin[2] or 0
  M.stats.models[archive] = { clips = nClips, idle = a.idle, h = mh }
  -- cpintro2 (the user: "mewtwos tail seems to escape the glass capsule"): the idle clip's animated reach in the ground
  -- plane over EVERY frame (all joints, model units); the tube shots centre this box on the tube axis and size to it
  pcall(function()
    local sk = mdl.mesh.skin and mdl.mesh.skin.skeleton
    if not (sk and a.clip) then return end
    local x0, x1, z0, z1 = 1e9, -1e9, 1e9, -1e9
    for f = 0, math.max(0, (a.clip.frames or 1) - 1) do
      mdl.mesh:setPose(a.clip, f)
      for j = 1, sk.n do local w = sk.world[j]; if w then x0, x1, z0, z1 = math.min(x0, w[4]), math.max(x1, w[4]), math.min(z0, w[12]), math.max(z1, w[12]) end end
    end
    a.fit = { cx = (x0 + x1) / 2, cz = (z0 + z1) / 2, half = math.sqrt(((x1 - x0) / 2) ^ 2 + ((z1 - z0) / 2) ^ 2), k = a.k }
    M.stats.models[archive].fit = a.fit
  end)
  if species == 243 or species == 244 or species == 245 then -- cpintro11: the beasts' one full skinning pass for CpiGround at
    pcall(function() -- load time (it hitched the shot's first frame: 57 ms with the JIT off)
      if a.clip and mdl.mesh.skin then mdl.mesh:setPose(a.clip, 0); require("src.colosseum.plus.intro.CpiGround").lowY(a) end
    end)
  end
  Act.warm(a) -- cpcanim2: its rig, here in the load queue
  return a
end

M.loadActor = loadActor -- cpintro6 (harnesses / the beast queue)
-- cpintro6 (the user: "move the legendary dogs to the pre game cutscene"): RAIKOU / ENTEI / SUICUNE, the player's own disc
-- battle models by species, loaded one per frame while the opening's first shots play (normal colours, no Shadow skin)
M.BEASTS = { { "raikou", 243 }, { "entei", 244 }, { "suicune", 245 } }

-- cpintro2: a disc character (the captors: index.characters row by id, model looked up by name as Field:modelRec does)
local function loadChar(pf, id, height)
  local row = pf.index and pf.index.characters and pf.index.characters[id]
  if not row then return nil, "no character row " .. tostring(id) end
  local rec
  for _, list in ipairs({ pf.index.models or {}, pf.index.trainers or {} }) do
    for _, r in ipairs(list) do
      if r.name == row.name and r.anim and (not rec or r.archive == "people_archive" or r.archive == "field_common") then rec = r end
    end
  end
  if not rec then return nil, "no model for " .. tostring(row.name) end
  local A = require("src.colosseum.field.FieldActor")
  local ok, mdl = pcall(A.model, pf, rec)
  if not (ok and mdl and mdl.mesh) then return nil, "no mesh for " .. tostring(row.name) end
  local nClips = mdl.anims and #mdl.anims.clips or 0
  -- the row's animation slots (0-based clip numbers; slot 1 = standing idle, as the field's NPCs use them)
  local s1 = row.slots and row.slots[1]
  local idle = (s1 and s1 >= 0 and s1 + 1 <= nClips) and s1 + 1 or (nClips > 0 and 1 or nil)
  local a = { m = mdl, rec = rec, frame = 0, char = id, name = row.name, idle = idle }
  a.clip = a.idle and A.clip(mdl, a.idle) or nil
  local mh = (rec.bmax and rec.bmin) and (rec.bmax[2] - rec.bmin[2]) or (row.height or 13)
  a.k = height / math.max(1, mh)
  a.baseY = rec.bmin and rec.bmin[2] or 0
  M.stats.models[row.name] = { clips = nClips, h = mh, char = id }
  return a
end

-- the highest joint in the idle pose (the head: the eye flare's anchor), model space
local function headJoint(a)
  local sk = a.m.mesh.skin and a.m.mesh.skin.skeleton
  if not sk then return nil end
  local best, by = nil, -math.huge
  for j = 1, sk.n do local w = sk.world[j]; if w and w[8] > by then by = w[8]; best = j end end
  return best
end

-- ==== the player ===============================================================================================================
local P = {}
P.__index = P
M._P = P -- cpintro11: the player's methods (tests drive drawActor with a fake mesh)

function M.new(pf, opts)
  opts = opts or {}
  local self = setmetatable({ pf = pf, t = 0, T = 0, shotIx = 1, lt = 0, skipAsk = nil, out = nil, done = false }, P)
  self.low = opts.low; if self.low == nil then self.low = isPhone() end
  self.scale = opts.scale or (self.low and 0.6 or 1.0)
  self.fixedScale = opts.fixedScale -- cpintro6: harnesses (fixed steps) keep their scale
  self.list = opts.only and {} or Shots.list()
  if opts.only then for _, id in ipairs(opts.only) do local s = Shots.shots[id]; if s then s.id = id; self.list[#self.list + 1] = s end end end
  self.pool = Gfx.pool(self.low and 600 or 1600)
  self.sets = {}
  for _, nm in ipairs({ "aerie", "lab", "wreck" }) do -- cpintro2: a failed set build is reported (stats.setErr)
    local okB, e = pcall(function() self.sets[nm] = Set[nm](self.low) end)
    if not okB then M.stats.setErr = nm .. ": " .. tostring(e) end
  end
  self.actors = {}
  for who, sp in pairs(M.SPECIES) do
    local ok, a, err = pcall(loadActor, pf, sp, Shots.H[who])
    if ok and a then self.actors[who] = a else M.stats.err = tostring(err or a) end
  end
  -- cpintro2: the Shadow skins (CpiSkin: the models' own textures recoloured, red eyes) and the captors (disc characters)
  self.fit, self.heads = {}, {}
  for who, a in pairs(self.actors) do
    pcall(Skin.build, a, Shadow.look(M.SPECIES[who]))
    self.fit[who] = a.fit
  end
  for _, id in ipairs(Shots.CHARS or {}) do
    local ok, a = pcall(loadChar, pf, id, Shots.H.npc or 17)
    if ok and a then self.actors["npc" .. id] = a end
  end
  -- cpintro6: the beasts load lazily (P:update, one per frame) when a beast shot is in the list
  for _, s in ipairs(self.list) do if s.beasts then self.beastQ = {}; for _, b in ipairs(M.BEASTS) do self.beastQ[#self.beastQ + 1] = b end; break end end
  if self.beastQ and self.list[1] and self.list[1].beasts then -- (a list that starts on a beast shot: no time to spread the loads)
    for _, b in ipairs(self.beastQ) do local okB, a = pcall(loadActor, pf, b[2], Shots.H[b[1]] or 16); if okB and a then self.actors[b[1]] = a end end
    self.beastQ = nil
  end
  self.sound = function(id, gain) pcall(function() local sh = self:shot(); gain = Audio.trim(sh and sh.id, id, gain); require("src.colosseum.ColosseumAudio").play(id, pf and pf.cache, gain) end) end -- cpintro6: + gain -- cpintro15: per-effect trims (CpiAudio.TRIM)
  do local snd0 = self.sound; self.sound = function(id, gain) local F5 = package.loaded["src.colosseum.plus.intro.CpcFx5"]; if F5 and F5.onFx then F5.emit("se", id, nil, gain) end; return snd0(id, gain) end end -- cptrail5: a shot's sound for a recorder (onFx nil in the game)
  self.S = { mem = {}, pool = self.pool, low = self.low, sound = self.sound, sets = self.sets, T = 0, fit = self.fit, heads = self.heads }
  self.post = {}
  M.stats.plays = M.stats.plays + 1
  return self
end

function P:shot() return self.list[self.shotIx] end

function P:update(dt)
  if self.done then return true end
  if self.beastQ and #self.beastQ > 0 then -- cpintro6
    local b = table.remove(self.beastQ, 1)
    local okB, a = pcall(loadActor, self.pf, b[2], Shots.H[b[1]] or 16)
    if okB and a then self.actors[b[1]] = a else M.stats.beastErr = tostring(a) end
    if #self.beastQ == 0 then self.beastBuild = true end
  elseif self.beastBuild then -- then their three places, one a frame
    local okP, fin = pcall(require("src.colosseum.plus.intro.CpiShots4").prebuild, self.S)
    if not okP or fin then self.beastBuild = nil; self.craftBuild = true end -- cpintro12: then the hunter craft
  elseif self.craftBuild then -- cpintro12: the chases' craft models, one a frame (CpiCraft)
    local okC, finC = pcall(require("src.colosseum.plus.intro.CpiCraft").prebuild, self.S, { "bike", "gunship", "boat", "drone" })
    if not okC or finC then self.craftBuild = nil end
  end
  dt = math.min(dt, 0.1)
  local sh = self:shot()
  if not sh then self.done = true; return true end
  Anime.step(self, self.S, dt) -- cpintro9: the shot's hit requests (hit-stop, impact frames) on the real clock
  local scale = (self.S.timeScale or 1) * Anime.scale(self) -- cpintro9: 0 while a hit-stop holds
  local sdt = dt * scale
  self.t = self.t + dt
  self.lt = self.lt + sdt
  self.T = self.T + sdt
  self.S.T = self.T
  if self.skipAsk then self.skipAsk = self.skipAsk - dt; if self.skipAsk <= 0 then self.skipAsk = nil end end
  if self.out then
    self.out = self.out + dt
    if self.out >= M.SKIP_FADE then self.done = true; M.stats.skips = M.stats.skips + 1; return true end
  end
  Gfx.step(self.pool, sdt)
  for _, a in pairs(self.actors) do
    if a.clip then
      local nf = a.frame + sdt * 60 * 0.5 * (a.rate or 1)
      if a.once then a.frame = math.min(nf, math.max(0, a.clip.frames - 1)) else a.frame = nf % math.max(1, a.clip.frames) end -- cpintro2: once
    end
  end
  -- cpintro6: phones keep ~30 fps: the frame time's running average steps the render scale down (0.08, to 0.42) or back
  -- up (0.05, to the base) - only between shots, so the canvases are rebuilt during a cut
  self.dtAvg = (self.dtAvg or dt) * 0.92 + dt * 0.08
  if self.lt >= sh.dur and self.low and not self.fixedScale then
    self.baseScale = self.baseScale or self.scale
    if self.dtAvg > M.PHONE_SLOW and self.scale > M.PHONE_MIN_SCALE then
      self.scale = math.max(M.PHONE_MIN_SCALE, self.scale - 0.08); M.stats.scaleDown = (M.stats.scaleDown or 0) + 1
    elseif self.dtAvg < M.PHONE_FAST and self.scale < self.baseScale then
      self.scale = math.min(self.baseScale, self.scale + 0.05)
    end
  end
  if self.lt >= sh.dur then
    self.shotIx = self.shotIx + 1
    self.lt = 0
    self.S = { mem = {}, pool = self.pool, low = self.low, sound = self.sound, sets = self.sets, T = self.T, fit = self.fit, heads = self.heads } -- cpintro2: fit / heads
    self.S.prevId = sh.id -- cpintro12: the shot that just ended (a fight hard-cuts in only after its own chase)
    self.pool.list = {}
    self.hist, self.centers = {}, {}
    self.hist4, self.anch4 = {}, {} -- cptrail4: no trail carried across a cut
    sh = self:shot()
    if not sh then self.done = true; M.stats.finished = M.stats.finished + 1; return true end
  end
  -- the shot fills the frame state once per update (draw only renders it)
  local S = self.S
  -- cpintro6: the shot's music / sound cues (CpiAudio; the disc's own songs and move sounds by id)
  if not self.warmed and sh.id and Audio.CUES[sh.id] then self.warmed = Audio.prewarmStep(self) end -- cpintro6: the effects mixed ahead, one per frame
  if sh.id then
    local t0 = (self.cueShot == self.shotIx) and (self.cueLt or -1) or -1
    self.cueShot, self.cueLt = self.shotIx, self.lt
    pcall(Audio.step, self, sh.id, t0, self.lt)
  end
  S.set, S.glass, S.ribbons, S.card, S.shake, S.actors = nil, nil, nil, nil, 0, {}
  if S.anime and S.anime.hits then Anime.step(self, S, 0) end -- cpintro9: (a shot change's first frame) nothing lost
  S.anime = nil -- cpintro9: the per-frame accents (lines, glints, smear) are set again by the shot
  S.centers = self.centers
  S.bodies, S.bodyT = self.bodies, self.T -- cpgait4: the posed body boxes from the last draw (bodyBox actors: capture shells / tether targets)
  local okRun, errRun = pcall(sh.run, S, self.lt, sdt)
  if not okRun then M.stats.err = tostring(errRun) end
  -- the actors' trail history (their posed centres, from the last draw; a shot's ribbon may name an actor)
  self.hist = self.hist or {}
  for _, spec in ipairs(S.actors or {}) do
    local c = self.centers and self.centers[spec.who]
    if c then local h = self.hist[spec.who] or {}; self.hist[spec.who] = h; h[#h + 1] = c; if #h > 90 then table.remove(h, 1) end end
    local an4 = self.anch4 and self.anch4[spec.who] -- cptrail4: the anchors' histories (fresh draws only, like the centres)
    if an4 then self.hist4 = self.hist4 or {}; Trail4.push(self.hist4, spec.who, an4, Shots.H[spec.who]) end
  end
  self.anch4 = {} -- cptrail4
  self.centers = {} -- only centres from a fresh draw join a trail (no stale point from an earlier shot or a skipped frame)
  return false
end

-- any button: the first shows the skip prompt, the second (within the window) fades out
function P:press(a)
  if self.out or self.done then return end
  if self.skipAsk then self.out = 0; Audio.fade(M.SKIP_FADE * 1000) else self.skipAsk = M.SKIP_WINDOW end -- cpintro6: the music fades with the picture
end

-- ---- render ----------------------------------------------------------------------------------------------------------------
local function depthFormat()
  local fm = love.graphics.getCanvasFormats and love.graphics.getCanvasFormats() or {}
  if fm.depth24 then return "depth24" end
  if fm.depth24stencil8 then return "depth24stencil8" end
  return "depth16"
end

function P:canvases(w, h)
  local cw, ch = math.max(64, math.floor(w * self.scale)), math.max(64, math.floor(h * self.scale))
  if self.main and self.main:getWidth() == cw and self.main:getHeight() == ch then return cw, ch end
  self:releaseCanvases()
  local g = love.graphics
  self.main = g.newCanvas(cw, ch)
  self.actorC = g.newCanvas(cw, ch)
  self.depth = g.newCanvas(cw, ch, { format = depthFormat() })
  self.main:setFilter("linear", "linear")
  return cw, ch
end
function P:releaseCanvases()
  for _, k in ipairs({ "main", "actorC", "depth" }) do if self[k] then pcall(self[k].release, self[k]); self[k] = nil end end
  if self.post.b1 then pcall(self.post.b1.release, self.post.b1); pcall(self.post.b2.release, self.post.b2); self.post = {} end
end
function P:release()
  self:releaseCanvases()
  for _, a in pairs(self.actors or {}) do pcall(Skin.release, a) end -- cpintro2
end

-- R:lit(mesh, model, alpha, emit, tint) - for the shots' set functions
function P:lit(mesh, model, alpha, emit, tint)
  if not mesh then return end
  Gfx.drawLit(self.litSh, mesh, model, alpha, emit, tint)
end

function P:drawActor(spec, vp, view, skin)
  local a = self.actors[spec.who]
  if not a then return end
  local hb = Shots.H[spec.who] or Shots.H.npc or 17 -- cpintro2: captors (npc<id>) too
  local k = a.k * (spec.h and spec.h / hb or 1)
  -- cpintro2: a shot may pick the clip (spec.clip = n), hold a phase (spec.hold = 0..1), play it once (spec.once)
  local want = spec.clip or a.idle
  local oldClip, oldFrame = a.clip, a.frame -- cpintro9: the crossfade's source
  if want and want ~= (a.clipN or a.idle) then
    a.clips = a.clips or {}
    a.clips[want] = a.clips[want] or require("src.colosseum.field.FieldActor").clip(a.m, want)
    if a.clips[want] then a.clip, a.clipN, a.frame = a.clips[want], want, 0 end
  end
  a.once = spec.once
  if spec.hold and a.clip then a.frame = spec.hold * math.max(0, a.clip.frames - 1) end
  local saveFrame = a.frame
  if spec.phase and a.clip then a.frame = (a.frame + spec.phase * a.clip.frames) % math.max(1, a.clip.frames) end
  if skin then Skin.swap(a, true) end
  -- the model's feet at pos: lift by -bmin.y
  local up = spec.up or { 0, 1, 0 }
  local w = Cam.model(spec.pos, spec.fwd or { 0, 0, 1 }, up, k)
  local lift = -a.baseY * k
  w[4], w[8], w[12] = w[4] + w[2] / k * lift, w[8] + w[6] / k * lift, w[12] + w[10] / k * lift
  local mesh = a.m.mesh
  a.rate = spec.rate
  if mesh.skin then Rig.before(a, spec, self.T, a.clip, oldClip, oldFrame) end -- cpintro9: custom bone ops + clip crossfade
  local act = mesh.skin and a.species and a.clip and Act.draw(self, a, spec, k, w) or nil -- cpcanim3: + w -- cpcanim2: placed feet, eyes, breath, follow-through (CpcAct)
  if mesh.skin and a.clip then mesh:setPose(a.clip, a.frame) end
  if mesh.skin then Rig.after(a) end -- cpintro9 (the ops are applied inside the pose: nothing stays on the skeleton)
  local lowY, gcx, gcz
  local placed = act and act.w and act.plant > 0.998 -- cpcanim2: (the placed feet know the ground: no search for the lowest point)
  if spec.ground and mesh.skin then -- cpintro11 (the user: "Raikou looks like he's floating"): the feet on pos from THIS pose's
    local okG, y0, cx0, cz0 = pcall(placed and Act.none or require("src.colosseum.plus.intro.CpiGround").lowY, a) -- lowest skinned vertex, not the bind box
    if okG and y0 then
      lowY, gcx, gcz = y0, cx0, cz0
      local d = (-lowY * k) - lift
      w[4], w[8], w[12] = w[4] + w[2] / k * d, w[8] + w[6] / k * d, w[12] + w[10] / k * d
      spec.bindGap = (lowY - a.baseY) * k -- (how far the bind-box lift left the feet off the ground: harness / tests)
    end
  end
  if spec.pin and a.fit and mesh.skin then -- cpintro6: cancel a clip's root travel (Suicune's faint walks off its mark):
    local sk = mesh.skin.skeleton       -- the posed joints' ground box centre is held on the idle's
    local x0, x1, z0, z1 = 1e9, -1e9, 1e9, -1e9
    for j = 1, sk.n do local q = sk.world[j]; if q then x0, x1, z0, z1 = math.min(x0, q[4]), math.max(x1, q[4]), math.min(z0, q[12]), math.max(z1, q[12]) end end
    if x1 >= x0 then
      local dx, dz = (x0 + x1) / 2 - a.fit.cx, (z0 + z1) / 2 - a.fit.cz
      if act and act.gripped and act.pinX then dx, dz = act.pinX, act.pinZ end -- cpcanim3: (measured before the legs reached for their spots)
      w[4], w[8], w[12] = w[4] - (w[1] * dx + w[3] * dz), w[8] - (w[5] * dx + w[7] * dz), w[12] - (w[9] * dx + w[11] * dz)
    end
  end
  if lowY and gcx and not spec.reflection then -- cpintro11: the contact point (world) for the shot's contact shadow (next frame)
    local x, y, z = gcx, lowY, gcz
    a.contactW = { w[1] * x + w[2] * y + w[3] * z + w[4], w[5] * x + w[6] * y + w[7] * z + w[8], w[9] * x + w[10] * y + w[11] * z + w[12] }
    spec.contactW = a.contactW
  end
  if act and act.w then -- cpcanim2: the matrix the feet were placed with + the contact point under the body
    w = Act.matrix(act, spec, w)
    if not spec.reflection and not lowY then a.contactW = { act.x, act.y + (act.jy or 0), act.z }; spec.contactW = a.contactW end
  end
  a.drawW = w -- cpcanim2 (harness probe)
  local lights = a.rec.lights
  if not lights and self.actors.mewtwo then lights = self.actors.mewtwo.rec.lights end -- cpintro2: captors borrow the battle model's rig
  if lights and spec.light then
    local L = { amb = lights.amb and { lights.amb[1] * spec.light[1], lights.amb[2] * spec.light[2], lights.amb[3] * spec.light[3] } or nil, inf = {} }
    for i, l in ipairs(lights.inf or {}) do L.inf[i] = { l[1], l[2], l[3], l[4] * spec.light[1], l[5] * spec.light[2], l[6] * spec.light[3] } end
    lights = L
  end
  local okD, eD = pcall(mesh.draw, mesh, Cam.mul4(vp, w), { view = Cam.mul4(view, w), flipY = -1, texMatrix = true, lights = lights, noSort = true })
  if not okD then M.stats.drawErr = tostring(eD) end -- cpintro2
  if skin then Skin.swap(a, false) end -- cpintro2
  a.frame = saveFrame
  love.graphics.setDepthMode("lequal", true)
  if a.char then return end -- cpintro2: captors need no head / trail anchors
  -- the head (eye flare) in world space
  a.head = a.head or headJoint(a)
  local sk = mesh.skin and mesh.skin.skeleton
  local hw = sk and a.head and sk.world[a.head]
  if hw then
    local hp = Shots.apply(w, { hw[4], hw[8], hw[12] })
    local fwd = Cam.norm(spec.fwd or { 0, 0, 1 })
    local hh = Shots.H[spec.who]
    spec.headW = { hp[1] + fwd[1] * hh * 0.06, hp[2] - hh * 0.08, hp[3] + fwd[3] * hh * 0.06 }
    if self.heads then self.heads[spec.who] = spec.headW end -- cpintro2 (close-ups aim at it)
  end
  -- the posed body centre (between the root joint and the head): the trails start here, not at the model's origin
  -- (Mew's idle hovers well above its origin)
  local rw = sk and sk.world[1]
  if rw and spec.headW then
    local rp = Shots.apply(w, { rw[4], rw[8], rw[12] })
    self.centers = self.centers or {}
    self.centers[spec.who] = Cam.lerp3(rp, spec.headW, 0.35)
  end
  if spec.bodyBox and sk and not spec.reflection then -- cptrail5: the POSED joint box in world space (a shot asks for it: the
    -- capture spheres centre on it and fit round it each frame - the user: Mew's sphere "isn't around him like it should be")
    local x0, y0, z0, x1, y1, z1 = 1e9, 1e9, 1e9, -1e9, -1e9, -1e9
    local pts = {}
    for j = 1, sk.n do
      local q = sk.world[j]
      if q then
        local p = Shots.apply(w, { q[4], q[8], q[12] })
        pts[#pts + 1] = p
        x0, y0, z0 = math.min(x0, p[1]), math.min(y0, p[2]), math.min(z0, p[3])
        x1, y1, z1 = math.max(x1, p[1]), math.max(y1, p[2]), math.max(z1, p[3])
      end
    end
    if x1 >= x0 then
      local c, r = { (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2 }, 0
      for _, p in ipairs(pts) do local dx, dy, dz = p[1] - c[1], p[2] - c[2], p[3] - c[3]; r = math.max(r, math.sqrt(dx * dx + dy * dy + dz * dz)) end
      r = r + 0.12 * (spec.h or Shots.H[spec.who] or 10) -- (the skin reaches past the joints)
      self.bodies = self.bodies or {}
      self.bodies[spec.who] = { c = c, r = r, T = self.T }
      -- cpgait4: a ROBUST box too (the beasts' skeletons carry stray / effect joints far off the body - Raikou's max radius
      -- swelled its capture shell to twice its size): the trimmed box's centre and the 85th-percentile radius + the skin margin
      local xs, ys, zs = {}, {}, {}
      for k2, p in ipairs(pts) do xs[k2], ys[k2], zs[k2] = p[1], p[2], p[3] end
      table.sort(xs); table.sort(ys); table.sort(zs)
      local lo, hi = math.max(1, math.floor(#pts * 0.08 + 0.5)), math.max(1, math.ceil(#pts * 0.92)) -- (the trimmed box: 8 % off each end per axis)
      local cm = { (xs[lo] + xs[hi]) / 2, (ys[lo] + ys[hi]) / 2, (zs[lo] + zs[hi]) / 2 }
      local ds = {}
      for k2, p in ipairs(pts) do local dx, dy, dz = p[1] - cm[1], p[2] - cm[2], p[3] - cm[3]; ds[k2] = math.sqrt(dx * dx + dy * dy + dz * dz) end
      table.sort(ds)
      self.bodies[spec.who].cm = cm
      self.bodies[spec.who].r85 = (ds[math.max(1, math.floor(#ds * 0.85))] or 0) + 0.12 * (spec.h or Shots.H[spec.who] or 10)
    end
  end
  local okT4, eT4 = pcall(Trail4.capture, self, a, spec, w) -- cptrail4: the trail anchors (core / tail tip / hands) of this pose
  if not okT4 then Trail4.stats.err = tostring(eT4) end
  spec.feetW = { spec.pos[1], spec.pos[2], spec.pos[3] }
  spec.topW = { spec.pos[1] + up[1] * Shots.H[spec.who], spec.pos[2] + up[2] * Shots.H[spec.who], spec.pos[3] + up[3] * Shots.H[spec.who] }
end

-- cpintro8: per-act colour grading (the opening's own shots only; the post-credits montage keeps its grades). A light
-- layer over each shot's grade so the four acts read as four moods: ACT 1 THE HUNT cool open air, ACT 2 THE PROCEDURE
-- clinical cyan-green and a touch desaturated, ACT 3 THE FALL hot red-magenta with more contrast, ACT 4 THE HELIX warm
-- gold. Multiplies gain / sat, adds lift; returns a new table (the shot's own stays untouched).
M.ACT_GRADE = {
  ["1"] = { gain = { 0.97, 1.0, 1.04 }, lift = { 0.0, 0.004, 0.012 }, sat = 1.04 },
  ["2"] = { gain = { 0.96, 1.01, 1.02 }, lift = { 0.0, 0.008, 0.01 }, sat = 0.95 },
  ["3"] = { gain = { 1.04, 0.97, 0.97 }, lift = { 0.01, 0.0, 0.004 }, sat = 1.06 },
  ["4"] = { gain = { 1.04, 1.0, 0.94 }, lift = { 0.01, 0.005, 0.0 }, sat = 1.05 },
}
local introIds
function M.actGrade(id, g0)
  if not introIds then introIds = {}; for _, s in ipairs(Shots.ORDER or {}) do introIds[s] = true end end
  local A = id and introIds[id] and M.ACT_GRADE[tostring(id):sub(1, 1)]
  local g = {}
  for k, v in pairs(g0) do g[k] = v end
  if not A then return g end
  local gn, lf = g0.gain or { 1, 1, 1 }, g0.lift or { 0, 0, 0 }
  g.gain = { gn[1] * A.gain[1], gn[2] * A.gain[2], gn[3] * A.gain[3] }
  g.lift = { lf[1] + A.lift[1], lf[2] + A.lift[2], lf[3] + A.lift[3] }
  g.sat = (g0.sat or 1) * A.sat
  return g
end

function P:draw(x, y, w, h)
  local g = love.graphics
  local t0 = love.timer.getTime()
  local sh = self:shot()
  if not sh then g.clear(0, 0, 0, 1); return end
  -- the letterbox: the picture's rect inside (x, y, w, h)
  local ph = math.min(h, math.floor(w / M.ASPECT))
  local py = y + math.floor((h - ph) / 2)
  local cw, ch = self:canvases(w, ph)
  local S = self.S
  local cam = S.cam or { eye = { 0, 0, 100 }, at = { 0, 0, 0 }, fov = 45 }
  local eye = cam.eye
  local shk = (S.shake or 0) + Anime.kick(self) -- cpintro9: + the impacts' handheld kick
  if shk > 0 then local s = Cam.shake(self.t, shk, 22); eye = Cam.add(eye, s) end -- cpintro9: real clock (a hit-stop's frozen frame still shudders)
  local view, r, u, f = Cam.lookAt(eye, cam.at, cam.roll)
  local proj = Cam.perspective(cam.fov or 45, cw / ch, 1, 24000)
  local vp = Cam.mul4(proj, view)
  self.vp = vp
  g.push("all")
  g.setCanvas({ self.main, depthstencil = self.depth })
  g.clear(0, 0, 0, 1, false, 1)
  -- 1. the sky
  g.setDepthMode("always", false)
  if S.sky then
    local s = S.sky
    s.camR, s.camU, s.camF, s.fov, s.aspect, s.eye, s.time = r, u, f, cam.fov or 45, cw / ch, eye, self.T
    s.octaves = self.low and 3 or 5
    Gfx.drawSky(s, cw, ch)
  end
  -- 2. the opaque set
  g.setDepthMode("lequal", true)
  g.setMeshCullMode("none")
  local env = S.env or {}
  env.vp, env.eye, env.flipY = vp, eye, -1
  self.litSh = Gfx.beginLit(env)
  self.craftGlass = {} -- cpintro15: CpiCraft queues its canopy / windscreen glass here (drawn after the actors, step 4)
  if S.set and self.litSh then local ok, e = pcall(S.set, self); if not ok then M.stats.err = tostring(e) end end
  g.setShader()
  -- 3. the actors: normal ones straight in, Shadow ones through their own canvas and the look's composite
  local flares = {}
  for _, spec in ipairs(S.actors or {}) do
    if (spec.shadow or 0) > 0 and self.actors[spec.who] then
      -- cpintro2: with a Shadow skin the model draws with it; while the change climbs (sweep < 1) the normal model is
      -- drawn first and the skinned one is masked over it from the feet up
      local hasSkin = self.actors[spec.who].skin ~= nil and next(self.actors[spec.who].skin) ~= nil
      if hasSkin and (spec.sweep or 1) < 1 then g.setDepthMode("lequal", true); self:drawActor(spec, vp, view) end
      g.setCanvas({ self.actorC, depthstencil = self.depth })
      g.clear(0, 0, 0, 0, false, false)
      g.setDepthMode("lequal", true)
      self:drawActor(spec, vp, view, hasSkin)
      g.setCanvas({ self.main, depthstencil = self.depth })
      g.setDepthMode("always", false)
      local fr, hr = 0, 0
      if spec.feetW and spec.topW then
        local _, fy = Cam.project(vp, spec.feetW); local _, hy = Cam.project(vp, spec.topW)
        fr, hr = fy or 0, hy or 0
      end
      Shadow.composite(self.actorC, Shadow.look(M.SPECIES[spec.who]), { amount = spec.shadow, time = self.T, sweep = spec.sweep or 1,
        feetRow = (spec.sweep and spec.sweep < 1) and fr or 0, headRow = (spec.sweep and spec.sweep < 1) and hr or 0, auraPx = math.max(2.5, ch / 150),
        skin = hasSkin, eye = spec.eye or 0 }) -- cpintro2; cpintro3: eye = the glow on the skin's own red irises
      spec.eyeOnSkin = hasSkin -- cpintro3
      g.setDepthMode("lequal", true)
    else
      g.setDepthMode("lequal", true)
      self:drawActor(spec, vp, view)
    end
    -- cpintro3: the screen-space flare (one dot at a guessed head point: it landed beside Mew's head and on Mewtwo's chin)
    -- only when there is no Shadow skin; with the skin the composite glows on the real red irises
    if (spec.eye or 0) > 0 and spec.headW and not spec.eyeOnSkin then flares[#flares + 1] = { spec.headW, spec.eye, spec.who } end
  end
  -- 4. glass, particles, ribbons
  self.litSh = Gfx.beginLit(env)
  if S.glass and self.litSh then g.setDepthMode("lequal", false); local ok, e = pcall(S.glass, self); if not ok then M.stats.err = tostring(e) end end
  if self.craftGlass and #self.craftGlass > 0 and self.litSh then -- cpintro15: the craft glass, translucent over the crew
    g.setDepthMode("lequal", false)
    for _, q in ipairs(self.craftGlass) do Gfx.drawLit(self.litSh, q[1], q[2], q[3], 0, q[4]) end
  end
  self.craftGlass = nil -- cpintro15
  g.setShader()
  for _, rb in ipairs(S.ribbons or {}) do
    local pts = rb.pts
    local x4 = rb.actor and Trail4.ON and Trail4.expand(self.hist4, rb, eye, Shots.H[rb.actor]) -- cptrail4: anchored trails replace the centre line
    if x4 then
      for _, q in ipairs(x4) do Gfx.drawRibbon(q.pts, eye, vp, q.w, q.col, q.a) end
      pts = nil
    elseif rb.actor then
      local h = self.hist and self.hist[rb.actor] or {}
      pts = {}
      for i = math.max(1, #h - (rb.len or 40) + 1), #h do pts[#pts + 1] = h[i] end
    end
    if pts then Gfx.drawRibbon(pts, eye, vp, rb.w, rb.col, rb.a) end
  end
  Gfx.drawPool(self.pool, vp, r, u, eye) -- cpfxp3 (eye: the field's particle painter)
  -- 5. the red eye flares (screen space, additive: XD's Shadow Lugia eye)
  g.setDepthMode("always", false)
  g.setShader()
  g.setBlendMode("add")
  for _, fl in ipairs(flares) do
    local sx, sy = Cam.project(vp, fl[1])
    if sx then
      local rr = ch * (fl[3] == "mewtwo" and 0.018 or 0.012) * (0.85 + 0.15 * math.sin(self.T * 7))
      for i = 4, 1, -1 do g.setColor(1, 0.12, 0.1, 0.16 * fl[2] * (5 - i) / 4); g.circle("fill", sx * cw, sy * ch, rr * i * 0.7) end
      g.setColor(1, 0.85, 0.8, 0.9 * fl[2]); g.circle("fill", sx * cw, sy * ch, rr * 0.25)
      g.setColor(1, 0.2, 0.15, 0.5 * fl[2]); g.rectangle("fill", sx * cw - rr * 3, sy * ch - rr * 0.06, rr * 6, rr * 0.12) -- the anamorphic streak
    end
  end
  g.setBlendMode("alpha")
  g.setCanvas()
  g.pop()
  -- 6. post: bloom + grade onto the screen, inside the bars
  local grade = M.actGrade(sh.id, S.grade or {}) -- cpintro8: the act's colour grade on top of the shot's
  grade.time = self.T
  if self.out then grade.fade = math.max(grade.fade or 0, self.out / M.SKIP_FADE) end
  local bloomTex = Gfx.post(self.main, self.post, grade)
  g.setColor(0, 0, 0, 1)
  g.rectangle("fill", x, y, w, h)
  Anime.grade(self, S, grade, vp) -- cpintro9: impact flash / inverted frame / crash-zoom and whip smear
  Gfx.final(self.main, bloomTex, grade, x, py, w, ph)
  pcall(Anime.overlay, self, S, vp, self.t, x, py, w, ph) -- cpintro9: speed lines, glints
  -- 7. cards and the skip prompt (screen space, crisp fonts)
  self:drawCard(S.card, x, py, w, ph)
  if self.skipAsk then self:drawSkip(x, y, w, h, ph) end
  M.stats.ms[sh.id] = (love.timer.getTime() - t0) * 1000
  M.stats.shots = self.shotIx
end

local fonts = {}
local function font(px)
  px = math.max(8, math.floor(px + 0.5))
  local f = fonts[px]
  if not f then f = love.graphics.newFont(px); f:setFilter("linear", "linear"); fonts[px] = f end
  return f
end
function P:drawCard(card, x, y, w, h)
  if not (card and (card.a or 0) > 0.01) then return end
  local g = love.graphics
  local big = font(h * (card.small and 0.06 or 0.085))
  local a = card.a
  local n = #card.lines
  local lh = big:getHeight() * 1.15
  local top = card.low and (y + h * 0.8 - lh * n / 2) or (y + h * 0.5 - lh * n / 2 - (card.sub and lh * 0.3 or 0))
  if card.lowY then top = y + h * card.lowY - lh * n / 2 end -- cpintro9: a free height (fraction of the picture)
  if card.plate then -- cpintro9: a soft dark band behind the text so it reads over bright glass / floor glow
    local bh = lh * n + (card.sub and h * 0.075 or h * 0.02) + 10
    for k = 0, 3 do
      local pad = k * h * 0.012
      g.setColor(0.0, 0.02, 0.05, card.plate * a * 0.26)
      g.rectangle("fill", x, top - 6 - pad, w, bh + pad * 2)
    end
  end
  for i, line in ipairs(card.lines) do
    local spaced = line:gsub("(.)", "%1 "):sub(1, -2)
    local tw = big:getWidth(spaced)
    local tx, ty = x + (w - tw) / 2, top + (i - 1) * lh + (1 - a) * 6
    g.setFont(big)
    g.setColor(0, 0, 0, 0.5 * a); g.print(spaced, tx + 2, ty + 2)
    g.setColor(1, 0.97, 0.9, a); g.print(spaced, tx, ty)
  end
  local ry = top + n * lh + 4
  local rw = w * 0.22 * a
  g.setColor(0.85, 0.68, 0.3, 0.9 * a); g.rectangle("fill", x + (w - rw) / 2, ry, rw, math.max(1, h * 0.004))
  if card.sub then
    local sm = font(h * 0.04)
    g.setFont(sm)
    local tw = sm:getWidth(card.sub)
    g.setColor(0.9, 0.9, 0.95, 0.85 * a); g.print(card.sub, x + (w - tw) / 2, ry + h * 0.02)
  end
  g.setColor(1, 1, 1, 1)
end
function P:drawSkip(x, y, w, h, ph)
  local g = love.graphics
  local f = font(math.max(14, h * 0.028))
  local text = "Press again to skip"
  local a = math.min(1, self.skipAsk / 0.4)
  g.setFont(f)
  local tw = f:getWidth(text)
  local bx, by = x + w - tw - w * 0.04, y + h - (h - ph) / 4 - f:getHeight() / 2
  g.setColor(0, 0, 0, 0.45 * a); g.rectangle("fill", bx - 10, by - 6, tw + 20, f:getHeight() + 12, 6, 6)
  g.setColor(1, 1, 1, 0.92 * a); g.print(text, bx, by)
  g.setColor(1, 1, 1, 1)
end

-- ==== the hook into the front end ==============================================================================================
local function plusFront(fe)
  local PR = package.loaded["src.colosseum.plus.prologue.Prologue"]
  if PR and PR.plusFront then return PR.plusFront(fe) end
  local B = package.loaded["src.colosseum.plus.PlusBoot"]
  return B ~= nil and B.active ~= nil and fe ~= nil and fe.host ~= nil and fe.host.plus == B.active
end
M.plusFront = plusFront

function M.start(fe, arg)
  local ok, pl = pcall(M.new, fe.pf, {})
  if not ok then M.stats.err = tostring(pl); return false end
  fe:musicStop()
  -- the state we interrupted (the top menu / name entry): restored before the movie call, so the prologue's own wrapper
  -- (which asks its question only from "top") sees the front end as it was
  fe.state, fe.st = "cpintro", { t = 0, arg = arg, intro = pl, prevState = fe.state, prevSt = fe.st }
  fe.fade.a, fe.fade.to = 0, 0
  local s = M.session
  if s and s.store then pcall(s.store.setFlag, s.store, "cpintro.lore", true); pcall(s.store.setFlag, s.store, "cpintro.seen", true); pcall(s.store.save, s.store) end
  return true
end

function M.wrapFront()
  local okF, FE = pcall(require, "src.colosseum.front.FrontEnd")
  if not okF or type(FE) ~= "table" or FE._cpintro1 then return false end
  FE._cpintro1 = true
  local oGo, oUpd, oDraw, oAct = FE.go, FE.update, FE.draw, FE.action
  FE.go = function(self, state, arg)
    local s = M.session
    -- cpintro5: a launcher CINEMATICS boot (PlusMode.request(..., cinema)): the entry plays where the title would first open
    if state == "title" and s and s.cpCinema and plusFront(self) and self.pf then
      local id = s.cpCinema
      s.cpCinema = nil
      if require("src.colosseum.plus.intro.CpiReplay").play(id, self) then M.stats.cinema = id; return end
    end
    if not M.OFF and state == "movie" and arg and arg.name == "openingdemo" and arg.after == "story" and s and not s.cpIntroDone
      and plusFront(self) and self.pf then
      s.cpIntroDone = true
      if M.start(self, arg) then return end
    end
    return oGo(self, state, arg)
  end
  FE.update = function(self, dt)
    if self.state == "cpintro" and not self.next then
      local st = self.st
      pcall(function() require("src.colosseum.ColosseumAudio").update() end)
      local okU, done = pcall(st.intro.update, st.intro, dt)
      if not okU then M.stats.err = tostring(done); done = true end
      if done then
        pcall(st.intro.release, st.intro)
        Audio.stop() -- cpintro6: the cinematic's song ends here (the movie / the top menu start their own)
        local arg = st.arg
        if st.replay then self:go("top")
        else
          self.state, self.st = st.prevState or "top", st.prevSt or { t = 0 }
          if self.st.ask then self.st.ask = nil end
          self:go("movie", arg)
        end
      end
      return
    end
    return oUpd(self, dt)
  end
  FE.draw = function(self)
    if self.state == "cpintro" and not self.next then
      local g = love.graphics
      g.clear(0, 0, 0, 1)
      local w, h = g.getDimensions()
      local ok, e = pcall(self.st.intro.draw, self.st.intro, 0, 0, w, h)
      if not ok then
        -- cpintro5: a draw error midway left the player's canvas bound and love.graphics.present() then crashed the app
        M.stats.err = tostring(e); M.stats.drawErrs = (M.stats.drawErrs or 0) + 1
        pcall(g.setCanvas); pcall(g.setShader); pcall(g.setDepthMode); pcall(g.setBlendMode, "alpha"); pcall(g.origin)
        if M.stats.drawErrs == 1 then print("[cpintro] draw error: " .. M.stats.err) end
      end
      return
    end
    return oDraw(self)
  end
  FE.action = function(self, a)
    if self.state == "cpintro" then pcall(self.st.intro.press, self.st.intro, a); return end
    return oAct(self, a)
  end
  return true
end

-- PlusBoot.newSession ("-- cpintro1" line)
function M.install(session, req)
  M.stats.installs = M.stats.installs + 1
  M.session = session
  if session and req and req.cinema and not req.newGame then session.cpCinema = req.cinema end -- cpintro5: the launcher's CINEMATICS row
  pcall(function() require("src.colosseum.plus.intro.CpiLore").install() end)
  pcall(M.wrapFront)
  return true
end

-- the replay (the + menu's row, round 2): plays the cinematic from the game's top menu and comes back there
function M.replay(fe)
  if not (fe and fe.pf) then return false end
  local ok, pl = pcall(M.new, fe.pf, {})
  if not ok then return false end
  fe:musicStop()
  fe.state, fe.st = "cpintro", { t = 0, intro = pl, replay = true }
  return true
end

M.P = P -- cpintro5: the player's methods (CPLUS-CREDITS-1 asked for them: CpCredits reuses this player)

-- cpintro5: the CINEMATICS registry (CpiReplay; the launcher lists it): M.registerReplay(id, label, fn, unlockFlag, detail)
function M.registerReplay(...) return require("src.colosseum.plus.intro.CpiReplay").register(...) end

return M
