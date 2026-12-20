-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE GAME'S FRONT END (front round 1): boot logos, the title, PRESS START,
-- the attract movie, the top menu (STORY MODE: CONTINUE / NEW GAME, BATTLE
-- MODE, OPTIONS, Quit) and the opening movie - from start.dol's scene code
-- (docs/colosseum/FORMATS.md "The front end"):
--
--   boot (0x800057B0's task 0x800366A8): window 0x85 (the Nintendo logo),
--     fade in 0.5 s (kind 2), held while the game loads, fade out 0.5 s;
--   scene 0x399 (0x80036640): movie/tpc.thp, then scene 0x39A (0x800364C8):
--     movie/gs_logo.thp with sound 0x4D1, then scene 0x384 (the title);
--   the title (native 21, 0x8001FD48): music 0x46A; logo_demo's clip 0, then
--     clip 1, then (camera cam_logo_demo_stop) clip 2 looping, the first
--     shots with cam_logo_demo_start; fade in kind 4 0.5 s; sound 0x46E at
--     the clip frames the sdata2 pair gives (task 0x800203B4); window 0x13
--     (the "vs" pictures + the copyright line) and 0x15 (PRESS START, its
--     scale 1.1 + 0.1 sin(2 pi t), t in seconds: 0x8002092C); START: the
--     memory card check (not in the port: the port's save is always there),
--     then scene 0x3A1; no START for the timer's run: scene 0x39C
--     (movie/autodemo01.thp + music 0x494 + its 33 sound cues, A / B / START
--     skip) and back to the title (state 7: no logo animation);
--   the top menu (scene 0x3A1: init 0x80021644, flow 0x800210F0): music 0x446,
--     menu_bg00 + cam_menu_bg00 behind, windows 0x7F (the help box: the line
--     per choice from the table at 0x802E4ED8) and 0xAA (six choices: NEW GAME,
--     CONTINUE, COLOSSEUM BATTLE, BATTLE NOW, OPTIONS, Quit); NEW GAME asks
--     (0x3C3A without a save, 0x3C35 with one) with the YES / NO window 0x11
--     at (0x3C, 0xA6), then music off and scene 0x3A0: movie/openingdemo.thp
--     + music 0x495 + its cues, then the story; CONTINUE: no save -> 0x444B,
--     else the summary window 0x16 (name, play time, snagged, purified) and
--     0x3C22 + YES / NO at (0x3C, 0xD6) -> the story from the save; Quit /
--     B -> the title (state 7).
--
-- The port's save model: one vanilla run (the colosseum_* files at the save
-- root). CONTINUE opens it; NEW GAME moves it to colosseum_front1/prev/ (one
-- level kept, the previous one replaced) so the field starts a new game.
-- BATTLE MODE (round 5): COLOSSEUM BATTLE / BATTLE NOW open the game's Battle
-- Mode pages (front/BattleMode5: scene 0x395's windows, ending in the port's
-- battles); round 1-4 only showed a port line here.
-- OPTIONS: the port's OPTIONS screen is the game's own (ColoOptionsSettings);
-- it opens after the story starts (F10 / the field menu) - the top menu shows
-- the game's help line only (RECONSTRUCTED: the game opens its options page).

local Import = require("src.colosseum.front.Front1Import")

local FE = {}
FE.__index = FE
FE.FPS = 60
FE.SND = { GS = 0x4D1, TITLE_MUSIC = 0x46A, TITLE_SFX = 0x46E, TOP_MUSIC = 0x446, AUTO_MUSIC = 0x494, OPEN_MUSIC = 0x495,
  CURSOR = 0x23, DECIDE = 0x24, CANCEL = 0x25, OPEN = 0x27, CLOSE = 0x28 }
FE.WIN = { NLOGO = 0x85, VS = 0x13, START = 0x15, SUMMARY = 0x16, TOP = 0xAA, HELP = 0x7F, YESNO = 0x11, MSG = 0x40 }
FE.TEXT = { NEW_NOSAVE = 0x3C3A, NEW_SAVE = 0x3C35, CONTINUE = 0x3C22, NOSAVE = 0x444B }
FE.CAM = { START = 0x0B55, STOP = 0x0B56, MENU = 0x0FFF }
FE.IDLE = 300 -- round 2: the game starts the attract movie when the title music ends (0x801666BC); this is only a fallback when the music never reports its end
FE.LOGO_HOLD = 1.5 -- the Nintendo logo's hold (the game holds it while it loads: RECONSTRUCTED length)
FE.CHOICES = { "new", "continue", "colosseum", "now", "options", "quit" }
FE.stats = { built = 0, handoffs = 0, movies = 0, states = {} }

-- the run files a NEW GAME moves away (the player's settings stay)
FE.KEEP = { colosseum_options = true, colosseum_gfx = true, colosseum_tex = true, colosseum_front = true, colosseum_online = true }

-- ---- the launcher's option (colosseum_front.lua: { skip = bool }) ------------------------------
FE.OPT_FILE = "colosseum_front.lua"
function FE.options()
  local ok, t = pcall(function()
    if not (love and love.filesystem and love.filesystem.getInfo(FE.OPT_FILE)) then return nil end
    local chunk = love.filesystem.load(FE.OPT_FILE)
    return chunk and chunk()
  end)
  return (ok and type(t) == "table") and t or { skip = false }
end
function FE.setSkip(v)
  pcall(love.filesystem.write, FE.OPT_FILE, ("return { skip = %s }\n"):format(v and "true" or "false"))
end

-- ---- saves --------------------------------------------------------------------------------
function FE.runFiles()
  local out = {}
  if not (love and love.filesystem) then return out end
  for _, n in ipairs(love.filesystem.getDirectoryItems("") or {}) do
    local stem = n:match("^(colosseum_[%w_]+)%.lua$")
    if stem and not FE.KEEP[stem] and not stem:match("^colosseum_front") then out[#out + 1] = n end
  end
  table.sort(out)
  return out
end

function FE.hasSave()
  return love and love.filesystem and love.filesystem.getInfo("colosseum_field_state.lua") ~= nil
end

-- NEW GAME: the current run moves to colosseum_front1/prev/ (replacing the one there)
function FE.newGameFiles()
  local fs = love.filesystem
  local dir = "colosseum_front1/prev"
  fs.createDirectory(dir)
  for _, n in ipairs(fs.getDirectoryItems(dir) or {}) do fs.remove(dir .. "/" .. n) end
  local moved = 0
  for _, n in ipairs(FE.runFiles()) do
    local data = fs.read(n)
    if data and fs.write(dir .. "/" .. n, data) then fs.remove(n); moved = moved + 1 end
  end
  return moved
end

-- the summary's four values from the save (name, seconds, snagged, purified)
function FE.summary(cache)
  local out = { name = "WES", seconds = 0, snagged = 0, purified = 0 }
  local function load(n)
    local ok, t = pcall(function() local c = love.filesystem.load(n); return c and c() end)
    return ok and type(t) == "table" and t or nil
  end
  local card = load("colosseum_card.lua")
  if card and card.seconds then out.seconds = card.seconds end
  local st = load("colosseum_field_state.lua")
  local flags = st and st.flags or {}
  local okS, sh = pcall(cache.loadLua, cache, require("src.colosseum.Shadow22Import").PATH)
  if okS and type(sh) == "table" then
    for _, r in ipairs(sh.flags or {}) do if r.snag and flags[r.snag] and flags[r.snag] ~= 0 then out.snagged = out.snagged + 1 end end
  end
  -- story r71: 0x801EF214 counts the Shadow rows whose +0x14 PURIFIED flag is set - one per Shadow id (m.purified = the id)
  local seen = {}
  local function count(list) for _, m in pairs(list or {}) do if type(m) == "table" and m.purified and not (FE.PURIFIED_ROW71 and seen[m.purified]) then seen[m.purified] = true; out.purified = out.purified + 1 end end end
  count(st and st.party)
  local pc = load("colosseum_pc33.lua")
  if pc then for _, box in pairs(pc.boxes or pc) do if type(box) == "table" then count(box) end end end
  pcall(function() local N = require("src.colosseum.field.FieldNames").get({ cache = cache }); if N and N.player then out.name = N.player end end)
  return out
end

-- ---- construction -------------------------------------------------------------------------
-- opts: the runtime's newGame opts; real: the real game module; host: the runtime host
function FE.new(opts, real, host)
  local self = setmetatable({ opts = opts, real = real, host = host, cache = opts.cache, mode = "front", t = 0, acc = 0,
    fade = { a = 1, to = 1, rate = 0, white = false } }, FE)
  self.screen = self
  self.doc = Import.load(self.cache)
  FE.stats.built = FE.stats.built + 1
  if not self.doc then self.noFront = true; return self end
  self.pf = { cache = self.cache }
  local okI, idx = pcall(self.cache.loadLua, self.cache, require("src.colosseum.ColosseumImport").INDEX)
  self.pf.index = okI and idx or {}
  local okT, TC = pcall(require, "src.colosseum.render.TexCache")
  if okT then pcall(function() self.pf.texCache = TC.new(self.cache, self.pf.index, {}) end) end
  local GameUi = require("src.colosseum.field.GameUi")
  self.ui = GameUi.get(self.pf)
  self.W = require("src.colosseum.field.GameWindows").get(self.pf)
  if self.ui then for name, t in pairs(self.doc.textures or {}) do self.ui.doc.textures[name] = self.ui.doc.textures[name] or t end end
  -- round 3: the DOL's own menu textures (0x031A: the YES / NO frame) and their sprite rows (Front1Import v4)
  pcall(function() local BF = require("src.colosseum.front.BattleFix1"); if self.W then BF.addSprites(self.W, self.doc); BF.addDolSprites(self.W, self.doc) end; BF.addDolTex(self.ui, self.doc) end)
  pcall(function() require("src.colosseum.ColosseumAudio").attach(self.cache) end)
  pcall(function() require("src.colosseum.ColosseumMusic").attach(self.cache) end)
  local okC, cams = pcall(self.cache.loadLua, self.cache, require("src.colosseum.EventCamera").PATH)
  self.cams = okC and type(cams) == "table" and cams or {}
  self.visit = 3 -- r13 - 0x7FA8 starts at 3 (front round 2: Title2)
  self:go("nlogo")
  return self
end

-- a sprite row whose named texture cannot hold its rectangle (or is not loaded here) is drawn from the
-- scene's own atlas whose picture islands match the rectangle (UiAssets' parts) - RECONSTRUCTED (the same
-- kind of fix as Battle19.atlasFix: which texture the game binds for these rows is not read)
FE.FIT_SPRITES = false -- round 2: off (see openTop)
FE.ATLASES = { "menu_033", "menu_032", "menu_031", "menu_016", "menu_018", "menu_042", "menu_020", "menu_019", "menu_021" }
local function coverOf(tt, sp)
  local cover = 0
  for _, p in ipairs(tt.parts or {}) do
    local px, py, pw, ph = p.x or p[1], p.y or p[2], p.w or p[3], p.h or p[4]
    if px and pw then
      local ox = math.max(0, math.min(px + pw, sp.x + sp.w) - math.max(px, sp.x))
      local oy = math.max(0, math.min(py + ph, sp.y + sp.h) - math.max(py, sp.y))
      cover = cover + ox * oy
    end
  end
  return cover / math.max(1, sp.w * sp.h)
end
FE.coverOf = coverOf

function FE:fitSprites(winId)
  local W, ui = self.W, self.ui
  self.fixed = self.fixed or {}
  for _, el in ipairs(W:elements(winId)) do
    for _, s in ipairs({ el.e.s }) do -- the hand (second sprites) keeps its own texture
      local sp = s and s > 0 and W.doc.sprites[s]
      if sp and not self.fixed[s] then
        self.fixed[s] = true
        local t = type(sp.t) == "string" and ui.doc.textures[sp.t]
        local fits = t and t.w and sp.x + sp.w <= t.w and sp.y + sp.h <= t.h
        local own = (fits and t.parts) and coverOf(t, sp) or 0
        local best, bestCover
        for _, name in ipairs(FE.ATLASES) do
          local tt = ui.doc.textures[name]
          if tt and tt.w and sp.x + sp.w <= tt.w and sp.y + sp.h <= tt.h then
            local c = coverOf(tt, sp)
            if not bestCover or c > bestCover then best, bestCover = name, c end
          end
        end
        if best and bestCover > 0.3 and bestCover > own + 0.3 then sp.t = best; FE.stats.atlasFixed = (FE.stats.atlasFixed or 0) + 1 end
      end
    end
  end
end

-- a message from the front end's tables: system_tool (the menus' archive text) first, then the windows' texts
function FE:text(id)
  if not self.sysText then
    local ok, t = pcall(self.cache.loadLua, self.cache, "data/generated/colosseum_text/system_tool.lua")
    self.sysText = ok and type(t) == "table" and t or {}
  end
  local s = self.sysText[id]
  if type(s) == "string" then
    return (s:gsub("\1%z", "\n"):gsub("\1.", ""):gsub("[%z\2-\9\11-\31]", ""))
  end
  return self.W and self.W:label(id, self.ui, 1) or ""
end

function FE:sound(id) pcall(function() require("src.colosseum.ColosseumAudio").play(id, self.cache) end) end
function FE:music(id) pcall(function() require("src.colosseum.ColosseumMusic").request(id, 0, 127, self.cache) end) end
function FE:musicStop() pcall(function() require("src.colosseum.ColosseumMusic").stop() end) end

-- fades as native 28 / 0x801C41C8: kind 2 from black, 3 to black, 4 from white, 5 to white (4 / 5: RECONSTRUCTED colour)
function FE:fadeKind(kind, secs)
  local f = self.fade
  f.white = (kind == 4 or kind == 5)
  if kind == 2 or kind == 4 then f.a, f.to = 1, 0 else f.a, f.to = f.a or 0, 1 end
  f.rate = 1 / math.max(0.01, secs or 0.5)
end
function FE:fadeDone() return self.fade.a == self.fade.to end

function FE:go(state, arg)
  self.state, self.st = state, { t = 0, arg = arg }
  FE.stats.states[state] = (FE.stats.states[state] or 0) + 1
  local st = self.st
  if state == "nlogo" then
    self:fadeKind(2, 0.5)
  elseif state == "movie" then
    local name = arg.name
    local rec = self.doc.movies and self.doc.movies[name]
    if rec then rec = setmetatable({ name = name }, { __index = rec }) end
    local cues = self.doc.cues and self.doc.cues[name]
    local me = self
    local mopts = { cues = cues, onCue = function(id) me:sound(id) end }
    -- the TV / video agent's player (src/colosseum/video, "-- tv") when it exists: same calls (open -> update /
    -- draw / stop); else front/ThpMovie
    local okV, V = pcall(require, "src.colosseum.video")
    if okV and type(V) == "table" and type(V.openMovie) == "function" and rec then
      local okO, mv = pcall(V.openMovie, self.cache, rec, mopts)
      st.movie = okO and mv or nil
    end
    if not st.movie then st.movie = rec and require("src.colosseum.front.ThpMovie").open(self.cache, rec, mopts) end
    if arg.music then self:music(arg.music) end
    if arg.sound then self:sound(arg.sound) end
    self.fade.a, self.fade.to = 0, 0
    FE.stats.movies = FE.stats.movies + 1
  elseif state == "title" then
    self:openTitle(arg)
  elseif state == "top" then
    self:openTop()
  end
end

-- ---- 3D scenes (logo_demo, menu_bg00) --------------------------------------------------------
function FE:scene(name)
  self.scenes = self.scenes or {}
  local s = self.scenes[name]
  if s ~= nil then return s or nil end
  local rec = self.doc.models and self.doc.models[name]
  s = false
  if rec and self.pf.texCache then
    local A = require("src.colosseum.field.FieldActor")
    local ok, m = pcall(A.model, self.pf, rec)
    if ok and m and m.mesh then
      -- round 2: a scene with material clips but no joint clips (menu_bg00's scrolling layers) plays its
      -- first material clip looping in time (models/MatAnim.ambient), after the pose the actor sets
      if m.mesh.matAnim and not m.anims and not m.mesh._feAmbient then
        m.mesh._feAmbient = true
        local MA = require("src.colosseum.models.MatAnim")
        local oPose = m.mesh.setPose
        m.mesh.setPose = function(mesh, ...) local r = oPose(mesh, ...); pcall(MA.ambient, mesh); return r end
      end
      if not FE.TEXALPHA_SKIP[name] then pcall(FE.texAlphaFix, m.mesh, rec) end
      local a = A.new(m, nil, 0, 0, 0, 0)
      a.clip, a.frame = false, 0
      s = { m = m, a = a, rec = rec }
    end
  end
  self.scenes[name] = s
  return s or nil
end

-- story r70 (user bug: "a background that's not showing" behind CONTINUE / the top menu): menu_bg00's two ribbon
-- layers (materials 2 / 3, the 64 x 64 stripe texture, the TEV colour stage only - .ctev active 0x40000000, no alpha
-- stage) were forced to alpha 1 by texAlphaFix and covered the 640 x 480 Poke Ball backdrop (material 1). Dolphin
-- (r70 kit dol/, c2 / c4: the top menu and the CONTINUE screen) shows the backdrop with faint ribbons: the
-- material's own alpha (0.302 from the material clip) reaches them. RECONSTRUCTED: Front1Import.texAlpha reads the
-- alpha-map field with the colour-map numbers (HSD's alpha map has no RGB_MASK: 3 = MODULATE, 4 = REPLACE, 5 = PASS),
-- so the import list is not trusted for this scene; logo_demo (the case Dolphin proved in front r2) keeps the fix.
FE.TEXALPHA_SKIP = { menu_bg00 = true }

-- round 2: parts whose alpha is the texture's (Front1Import.texAlpha: alpha map REPLACE / BLEND at 1) keep
-- alpha 1 after the material animation runs (it writes the material alpha the GX stage does not use)
function FE.texAlphaFix(mesh, rec)
  if not (mesh and rec and rec.texAlpha and mesh.info and mesh.info.materials) or mesh._feTexAlpha then return 0 end
  mesh._feTexAlpha = true
  local firsts = {}
  for _, k in ipairs(rec.texAlpha) do local mat = mesh.info.materials[k]; if mat then firsts[mat.first + 1] = true end end
  local list = {}
  for _, p in ipairs(mesh.parts or {}) do if firsts[p.first] then list[#list + 1] = p end end
  if #list == 0 then return 0 end
  local function fix()
    for _, p in ipairs(list) do
      local d = p.diffuse
      if d and d[4] ~= 1 then p.diffuse = { d[1], d[2], d[3], 1 } end
    end
  end
  fix()
  local oPose = mesh.setPose
  mesh.setPose = function(self, ...) local r = oPose(self, ...); fix(); return r end
  FE.stats.texAlpha = (FE.stats.texAlpha or 0) + #list
  return #list
end

function FE:setClip(s, i, loop)
  local A = require("src.colosseum.field.FieldActor")
  s.a.clip = A.clip(s.m, i) or false
  s.a.frame, s.loop, s.clipIx = 0, loop, i
end

-- advance a scene's clip in game frames; returns true when a non-looping clip ended
function FE:stepScene(s, frames)
  if not (s and s.a.clip) then return true end
  local len = math.max(1, s.a.clip.frames)
  s.a.frame = s.a.frame + frames
  if s.a.frame >= len - 1 then
    if s.loop then s.a.frame = s.a.frame % len else s.a.frame = len - 1; return true end
  end
  return false
end

function FE:drawScene(s, camId, camFrame, L)
  if not s then return end
  local g = love.graphics
  local cam = self.cams[camId]
  local MM = require("src.colosseum.render.ModelMesh")
  local v = L.view
  local w, h = math.max(16, math.floor(v.w)), math.max(16, math.floor(v.h))
  if not self.canvas or self.canvas:getWidth() ~= w or self.canvas:getHeight() ~= h then
    self.canvas = g.newCanvas(w, h, { dpiscale = 1 })
  end
  local ex, ey, ez, ax, ay, az, fov = 0, 0, 100, 0, 0, 0, 45
  if cam then
    local EC = require("src.colosseum.EventCamera")
    local fr = math.min(camFrame or 0, math.max(0, (cam.frames or 0)))
    ex, ey, ez, ax, ay, az, fov = EC.at(cam, fr)
  end
  local view = MM.lookAt(ex, ey, ez, ax, ay, az)
  -- the game's 4:3 picture: the vertical field of view fits 480 lines; wider windows show more sideways
  local proj = MM.perspective(math.rad(fov or 45), w / h, math.max(0.1, (cam and cam.near) or 1), math.min(40000, (cam and cam.far) or 10000))
  g.push("all")
  g.setCanvas({ self.canvas, depth = true })
  g.clear(0, 0, 0, 1, true, 1)
  g.setColor(1, 1, 1, 1)
  pcall(s.a.draw, s.a, MM.mul4(proj, view), view, { flipY = -1, texMatrix = true })
  g.setCanvas()
  g.pop()
  g.setColor(1, 1, 1, 1)
  g.draw(self.canvas, v.x, v.y, 0, v.w / w, v.h / h)
end

-- ---- the title (round 2: front/Title2 - the "vs" sets, slides, PRESS START and the music timer from code) ----
local Title2 = require("src.colosseum.front.Title2")

function FE:openTitle(back)
  local st = self.st
  self.visit = Title2.nextSet(self.visit) -- r13 - 0x7FA8: starts at 3, +1 per visit (the first title shows set 0)
  self:music(FE.SND.TITLE_MUSIC)
  local okM, Mu = pcall(require, "src.colosseum.ColosseumMusic")
  st.musicEnded0 = okM and Mu.endedCount or 0
  st.logo = self:scene("logo_demo")
  st.sfxAt = 1
  st.slides = Title2.newSlides()
  st.bandP = 0
  if back or not st.logo then
    -- state 7: straight to the looping clip under cam_logo_demo_stop
    self:titleLoop()
  else
    st.phase = 0
    self:setClip(st.logo, 1, false)
    st.cam, st.camT = FE.CAM.START, 0
    self:fadeKind(4, Title2.FADE)
  end
end

-- state 7: clip 2 looping, cam_logo_demo_stop, fade kind 4 (from white) -> 0x1E
function FE:titleLoop()
  local st = self.st
  st.phase = 30
  if st.logo then self:setClip(st.logo, 3, true) end
  st.cam, st.camT = FE.CAM.STOP, 0
  self:fadeKind(4, Title2.FADE)
end

function FE:titleFrame()
  local st = self.st
  local s = st.logo
  local dt = 1 / FE.FPS
  st.camT = st.camT + 1
  st.bandP = Title2.stepPhase(st.bandP, dt)
  if st.phase == 0 then
    -- the clip frames with sound 0x46E (task 0x800203B4: clips 0 and 1 count as one timeline here)
    if s and s.a.clip then
      local frames = self.doc.titleSfxFrames or {}
      local at = frames[st.sfxAt]
      if at and s.a.frame >= at then self:sound(FE.SND.TITLE_SFX); st.sfxAt = st.sfxAt + 1 end
    end
    if self:stepScene(s, 1) then
      if s and s.clipIx == 1 then self:setClip(s, 2, false) else self:titleLoop() end
    end
  elseif st.phase == 4 then
    -- states 4 / 6: the white fade out, then state 7
    self:stepScene(s, 1)
    if self:fadeDone() then self:titleLoop() end
  else
    self:stepScene(s, 1)
    Title2.stepSlides(st.slides, dt)
    if st.phase == 30 then st.phase, st.idle = 31, 0 end
    st.idle = (st.idle or 0) + dt
    if st.phase == 32 then
      -- state 0x1F: one second, then the top menu (0xC8: the memory card check is the port's save)
      st.after = (st.after or 0) + dt
      if st.after >= Title2.AFTER_START then self:go("top") end
      return
    end
    -- the attract movie when the title music has ended (0x801666BC); FE.IDLE only if the music never reports
    local okM, Mu = pcall(require, "src.colosseum.ColosseumMusic")
    local ended = okM and (Mu.endedCount or 0) > (st.musicEnded0 or 0) and Mu.endedId == FE.SND.TITLE_MUSIC
    if ended or st.idle >= FE.IDLE then
      FE.stats.attractBy = ended and "music" or "fallback"
      self:go("movie", { name = "autodemo01", music = FE.SND.AUTO_MUSIC, skip = true, after = "titleback" })
    end
  end
end

-- one window element drawn at an x offset (its own sprite)
function FE:drawEl(e, dx, alpha)
  local tex, sp = self.W:sprite(e.s)
  if not (tex and sp) then return end
  local g = love.graphics
  if alpha then g.setColor(1, 1, 1, alpha) end
  self.ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, e.x + (dx or 0), e.y, e.w, e.h)
  if alpha then g.setColor(1, 1, 1, 1) end
end

function FE:drawTitle(L)
  local st = self.st
  self:drawScene(st.logo, st.cam, st.camT, L)
  if st.phase and st.phase >= 30 and self.ui and self.W then
    self.ui:begin(L)
    -- window 0x13: this visit's set at its slide offsets, then the copyright line
    local shown = Title2.shown(self.visit or 0, st.slides)
    for _, el in ipairs(self.W:elements(FE.WIN.VS)) do
      local dx = shown[el.i]
      if dx then self:drawEl(el.e, dx) elseif el.i == Title2.COPY_EL then self:drawEl(el.e, 0) end
    end
    -- window 0x15: the light outline words at the pulsing alpha, the dark words over them
    local W = self.W.doc.elements
    -- (the window's order: element 3834 first, the words 708 over it)
    if W[Title2.BAND_EL] then self:drawEl(W[Title2.BAND_EL], 0, Title2.bandAlpha(st.bandP, st.phase == 32) / 255) end
    if W[Title2.WORDS_EL] then self:drawEl(W[Title2.WORDS_EL], 0) end
    self.ui:finish()
  end
end

-- ---- the top menu ---------------------------------------------------------------------------
function FE:openTop()
  local st = self.st
  self:music(FE.SND.TOP_MUSIC)
  st.bg = self:scene("menu_bg00")
  if st.bg then self:setClip(st.bg, 1, true) end
  st.camT = 0
  -- round 2: no atlas guessing (FE.fitSprites) - the sprite table now names every row's own texture (UiSprites /
  -- UiLayout read the texture word after the rectangle); guessing put menu art into the YES / NO frame
  if self.W and self.ui and FE.FIT_SPRITES then self:fitSprites(FE.WIN.TOP); self:fitSprites(FE.WIN.HELP); self:fitSprites(FE.WIN.SUMMARY); self:fitSprites(FE.WIN.YESNO) end
  st.sel = FE.hasSave() and 2 or 1 -- the cursor starts on CONTINUE with a save (-0x64C8 from the title)
  self:sound(FE.SND.OPEN)
  self:fadeKind(2, 0.5)
end

function FE:topRects()
  local out = {}
  for k, el in ipairs(self.W and self.W:choices(FE.WIN.TOP) or {}) do out[k] = { x = el.e.x, y = el.e.y, w = el.e.w, h = el.e.h, i = el.i } end
  return out
end

-- the next choice in a direction: the window system's default mover 0x80102F38 (front round 6, front/Cursor6:
-- element top-left corners, 16 / 12 px bands widening per pass, wrap only in input mode 2)
function FE.neighbour(rects, sel, dx, dy, wrap)
  return require("src.colosseum.front.Cursor6").move(rects, sel, dx, dy, wrap)
end

function FE:drawTop(L)
  local st = self.st
  st.camT = st.camT + 0
  if st.bm and self.ui and self.W then
    -- round 5: BATTLE MODE's pages / battle replace the top menu while it is up
    local okB, errB = pcall(st.bm.draw, st.bm, L)
    if not okB then FE.stats.bmError = tostring(errB) end
    return
  end
  self:drawScene(st.bg, FE.CAM.MENU, st.camT, L)
  if not (self.ui and self.W) then return end
  self.ui:begin(L)
  if st.options then
    -- round 2: the OPTIONS page replaces the top menu's windows while it is up
    st.options.t = self.t
    local okO, errO = pcall(require("src.colosseum.front.Options2").draw, st.options, self.W, self.ui, self.doc.help and self:text(self.doc.help[5]), function(id) return self:text(id) end) -- front r9: the rows' help lines
    if not okO then FE.stats.optionsError = errO end
    self.ui:finish()
    return
  end
  local rects = self:topRects()
  local cur = rects[st.sel]
  local skip = {}
  -- story r70 (user bug: the CONTINUE screen's background): CONTINUE closes the top menu's windows first -
  -- 0x800213D4: 0x80102568(0xAA, 0, 1) and (0x7F, 0, 1) - then opens window 0x16 (0x8010264C) over menu_bg00 alone;
  -- the port kept drawing 0xAA / 0x7F under the summary (its multiply disc darkened the menu cards instead)
  local closed = st.summary ~= nil and FE.SUMMARY_CLOSES ~= false
  if not closed then self.W:drawWindow(self.ui, FE.WIN.TOP, { skip = skip }) end
  -- the hand cursor (the chosen element's second sprite, 606)
  if cur and not closed then
    local e = self.W.doc.elements[cur.i]
    local tex, sp = self.W:sprite(e.s2)
    local bx, by = require("src.colosseum.front.WinAnim7").cursor(self.W, FE.WIN.TOP, cur.i) -- round 7: the hand's sprite animation (0x186, the bob; 0x80104CA0)
    if tex and sp then self.ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, e.x + bx, e.y + by, e.w, e.h) end
  end
  if st.summary then pcall(require("src.colosseum.front.Wes4").draw, self) end -- round 4: Wes in element 722 (the member viewer's character path 0x8010A010), under the message box
  if not closed then self.W:drawWindow(self.ui, FE.WIN.HELP, {}) end
  local help = (not st.ask) and (not closed) and self.doc.help and self.doc.help[st.sel]
  local line = help and self:text(help)
  if line then
    local he = self.W.doc.elements[2698]
    local x, y = he and he.x or 95, he and he.y or 375
    local yy = y
    for part in (line .. "\n"):gmatch("([^\n]*)\n") do self.ui:text(1, part, x, yy, { color = { 1, 1, 1, 1 } }); yy = yy + 32 end
  end
  if st.ask then self:drawAsk(st.ask) end
  if st.summary then self:drawSummary(st.summary) end
  self.ui:finish()
end

-- the message box (window 0x40) + YES / NO (window 0x11 at the code's spot)
function FE:drawAsk(a)
  local W, ui = self.W, self.ui
  -- front r9: the question in the message window 0x10 (0x80106D3C kind 2; Dolphin's top menu save questions), else
  -- (older cache / B9.MSG_OFF) in the bottom box
  local okM, shown = true, false
  if a.text and a.text ~= "" then okM, shown = pcall(require("src.colosseum.front.BattleMode9").msgWindow, self, a.text, a.win) end
  if not (okM and shown) and a.text and a.text ~= "" then
    local he = W.doc.elements[2698]
    local x, y = he and he.x or 95, he and he.y or 375
    for part in ((a.text or "") .. "\n"):gmatch("([^\n]*)\n") do ui:text(1, part, x, y, { color = { 1, 1, 1, 1 } }); y = y + 28 end
  end
  if a.yesno then
    local yn = W:window(FE.WIN.YESNO)
    local ox, oy = a.x or 0x3C, a.y or 0xA6
    local o = { win = { x = ox, y = oy, hx = yn and yn.x or 0, hy = yn and yn.y or 0, r = 255, g = 255, b = 255, a = 255 } }
    -- round 2: the frame's pieces (sprites 183-189) name texture 0x031A, which no archive on the disc holds (a
    -- picture made at run time, not read): the port's own dark frame stands in under the game's labels
    local sp = W.doc.sprites[187]
    -- round 3: texture 0x031A is a DOL blob the window set-up registers (Front1Import v4): the game's frame is drawn
    -- when the cache has it; the inner box (elements 130 / 131: no sprite, a callback not read) keeps the port's fill
    local box = W.doc.elements[130]
    -- round 5: the box is element callback 0x80105634's gradient quad (top / bottom colours from the DOL,
    -- BattleMode5Import boxFill); the port's own fill only on an older cache
    local fill = self.doc and self.doc.battleMode5 and self.doc.battleMode5.boxFill
    if box and fill then FE.gradientBox(ox + box.x, oy + box.y, box.w, box.h, fill[1], fill[2], (box.a or 255) / 255)
    elseif box then pcall(function() require("src.colosseum.field.FieldSkin").window(ui, ox + box.x, oy + box.y, box.w, box.h) end) end
    if not (sp and type(sp.t) == "string") then
      o.skip = {}
      for _, el in ipairs(W:elements(FE.WIN.YESNO)) do if el.e.s > 0 then o.skip[el.i] = true end end
    end
    o.label = function(el, kk)
      if math.floor(el.e.f / 0x80) % 2 == 1 then
        local txt = W:label(el.e.m, ui, 1) or (kk == 1 and "YES" or "NO")
        return txt, { 1, 1, 1, 1 }, 1 -- front r9: both white, the pointer marks the choice (Dolphin)
      end
    end
    W:drawWindow(ui, FE.WIN.YESNO, o)
    -- front r9: the chosen row's pointer (its second sprite at the sprite row's cursor offset, 0x80104CA0; Dolphin)
    local okP, errP = pcall(function()
      local ch = W:choices(FE.WIN.YESNO)
      local c = ch and ch[a.sel or 1]
      local A7 = require("src.colosseum.front.WinAnim7")
      local cx, cy, cw, chh = A7.cursorRect(W, c and c.e)
      local tex, sp
      if c then tex, sp = W:sprite(c.e.s2, W:windowTexture(FE.WIN.YESNO)) end
      if cx and tex and sp then
        local bx, by = A7.cursor(W, FE.WIN.YESNO, c.i)
        ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, ox + cx + bx, oy + cy + by, cw, chh)
        FE.stats.askPointer = (FE.stats.askPointer or 0) + 1
      end
    end)
    if not okP then FE.stats.askPointerError = tostring(errP) end
  end
end

-- a quad, top edge colour c1, bottom edge c2 (RGBA words), times alpha a (0x80105634's first case)
function FE.gradientBox(x, y, w, h, c1, c2, a)
  local function rgba(c) local r = math.floor(c / 0x1000000) % 256; local g = math.floor(c / 0x10000) % 256; local b = math.floor(c / 0x100) % 256; return r / 255, g / 255, b / 255, (c % 256) / 255 end
  local r1, g1, b1, a1 = rgba(c1)
  local r2, g2, b2, a2 = rgba(c2)
  FE._gradMesh = FE._gradMesh or love.graphics.newMesh({ { 0, 0 }, { 1, 0 }, { 1, 1 }, { 0, 1 } }, "fan", "dynamic")
  local m = FE._gradMesh
  m:setVertex(1, 0, 0, 0, 0, r1, g1, b1, a1 * a); m:setVertex(2, 1, 0, 0, 0, r1, g1, b1, a1 * a)
  m:setVertex(3, 1, 1, 0, 0, r2, g2, b2, a2 * a); m:setVertex(4, 0, 1, 0, 0, r2, g2, b2, a2 * a)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(m, x, y, 0, w, h)
end

-- story r70: the summary's four labels start with colour code 0x08 (its RGBA is dropped by the cache's text decoder);
-- Dolphin's CONTINUE screen (r70 dol/c4) draws them orange: RECONSTRUCTED as the sampled (253, 172, 0); values white
FE.SUMMARY_LABEL = { 253 / 255, 172 / 255, 0, 1 }
FE.TIME_FMT = "%02d:%02d" -- story r70: Dolphin's summary shows "00:40" (two-digit hours)
FE.CONTINUE_MSG_WIN = 0x0F -- story r70: the CONTINUE question's message window (0x80106D3C kind 1); nil = window 0x10
-- story r71: the PURIFIED row's rule from code: window 0x16's element callback 0x80020F54 runs for elements 717 (label
-- 0x2CD) and 721 (value 0x2D1) and clears their show bit (+0x04 bit 1) while 0x801EF214 - the count of Shadow table rows
-- 1 .. n-1 whose +0x14 PURIFIED flag is set (0x801EEC74) - is 0. false = always shown (round 70)
FE.PURIFIED_ROW71 = true
function FE.purifiedRowShown(sm) return not FE.PURIFIED_ROW71 or ((sm and sm.purified) or 0) > 0 end
function FE:drawSummary(sm)
  local W, ui = self.W, self.ui
  W:drawWindow(ui, FE.WIN.SUMMARY, { label = function(el)
    local m = el.e.m
    if (m == 6034 or m == 6038) and not FE.purifiedRowShown(sm) then return nil end
    if m == 6031 or m == 6032 or m == 6033 or m == 6034 then return (W:label(m, ui, 1) or ""):gsub("^8", ""), FE.SUMMARY_LABEL, 1, "left" end
    if m == 6035 then return sm.name, { 1, 1, 1, 1 }, 1, "left" end
    if m == 6036 then local s = math.floor(sm.seconds or 0); return (FE.TIME_FMT or "%d:%02d"):format(math.floor(s / 3600), math.floor(s / 60) % 60), { 1, 1, 1, 1 }, 1, "left" end
    if m == 6037 then return tostring(sm.snagged), { 1, 1, 1, 1 }, 1, "left" end
    if m == 6038 then return tostring(sm.purified), { 1, 1, 1, 1 }, 1, "left" end
  end })
end

function FE:ask(text, yesno, x, y, onAnswer)
  self.st.ask = { text = text, yesno = yesno, x = x, y = y, sel = 2, onAnswer = onAnswer }
  self:sound(FE.SND.OPEN)
end


function FE:choose(k)
  local c = FE.CHOICES[k]
  local st = self.st
  if c == "new" then
    self:sound(FE.SND.DECIDE)
    local has = FE.hasSave()
    self:ask(self:text(has and FE.TEXT.NEW_SAVE or FE.TEXT.NEW_NOSAVE), true, 0x3C, 0xA6, function(yes)
      if yes then
        self:musicStop()
        self.newGame = true
        self:go("movie", { name = "openingdemo", music = FE.SND.OPEN_MUSIC, after = "story" })
      end
    end)
  elseif c == "continue" then
    self:sound(FE.SND.DECIDE)
    if not FE.hasSave() then
      self:ask(self:text(FE.TEXT.NOSAVE), false)
    else
      st.summary = FE.summary(self.cache)
      self:ask(self:text(FE.TEXT.CONTINUE), true, 0x3C, 0xD6, function(yes)
        st.summary = nil
        if yes then self:handoff(false) end
      end)
      st.ask.win = FE.CONTINUE_MSG_WIN -- story r70: 0x80021490 asks with 0x80106D3C KIND 1 = window 0x0F
    end
  elseif c == "options" then
    -- round 2: the game's OPTIONS page (0x80020C9C, front/Options2)
    self:sound(FE.SND.DECIDE)
    st.options = require("src.colosseum.front.Options2").new(self.host ~= nil and self.host.plus ~= nil) -- front r10: a + run gets the SHINY ODDS row
  elseif c == "colosseum" or c == "now" then
    -- round 5: the game's Battle Mode (0x8005CEE8(0 / 3) -> scene 0x395, front/BattleMode5)
    self:sound(FE.SND.DECIDE)
    local okB, bm = pcall(require("src.colosseum.front.BattleMode5").new, self, c == "now" and 3 or 0)
    if okB and bm then st.bm = bm else FE.stats.bmError = tostring(bm); self:ask("BATTLE MODE could not open: " .. tostring(bm), false) end
  elseif c == "quit" then
    self:sound(FE.SND.CANCEL)
    self:go("title", true)
  end
end

-- ---- leaving the front end ------------------------------------------------------------------
function FE:handoff(newGame)
  if self.left then return end
  self.left = true
  FE.stats.handoffs = FE.stats.handoffs + 1
  self:musicStop()
  if self.st and self.st.movie then self.st.movie:stop() end
  if newGame then pcall(FE.newGameFiles) end
  if not newGame then pcall(function() require("src.colosseum.field.HoOh73").pending = true end) end -- story73: 0x80062948 -> 0x800886D0 (field/HoOh73)
  local host = self.host
  local ok, g = xpcall(function() return self.real.newGame(self.opts) end, debug.traceback)
  self:release()
  if not ok then
    if host and host._fail then host:_fail("could not start", g) end
    return
  end
  if host then host.game = g end
  self.next = g
end

function FE:release()
  if self.canvas then pcall(self.canvas.release, self.canvas); self.canvas = nil end
  self.scenes = nil
end

-- ---- the loop -------------------------------------------------------------------------------
function FE:update(dt)
  if self.next then return self.next:update(dt) end
  if self.noFront then return self:handoff(false) end
  dt = math.min(dt, 0.1)
  self.t = self.t + dt
  local f = self.fade
  if f.a ~= f.to then
    local d = f.rate * dt
    if f.a < f.to then f.a = math.min(f.to, f.a + d) else f.a = math.max(f.to, f.a - d) end
  end
  pcall(function() require("src.colosseum.ColosseumMusic").update(dt) end)
  pcall(function() require("src.colosseum.ColosseumAudio").update() end)
  local st = self.st
  st.t = st.t + dt
  if self.state == "nlogo" then
    if st.t >= 0.5 + FE.LOGO_HOLD and not st.out then st.out = true; self:fadeKind(3, 0.5) end
    if st.out and self:fadeDone() then self:go("movie", { name = "tpc", after = "gs" }) end
  elseif self.state == "movie" then
    local m = st.movie
    local done = (not m) or m:update(dt)
    if done then
      if m then m:stop() end
      local after = st.arg.after
      -- story r70 (user bug: no Genius Sonority jingle): 0x800364C8 starts the movie (0x801E189C), then
      -- 0x80165A20(0x4D1, 0, 0x7F) = the MUSIC request (0x80165A44 with r6 = 1, native 104's call). 0x4D1 is a song
      -- row (song 75): the effect player (ColosseumAudio.play) only logged it as "a song row", so the logo was silent.
      -- FE.GS_AS_MUSIC = false: the old call
      if after == "gs" then self:go("movie", FE.GS_AS_MUSIC == false and { name = "gs_logo", sound = FE.SND.GS, after = "title" } or { name = "gs_logo", music = FE.SND.GS, after = "title" })
      elseif after == "title" then self:go("title")
      elseif after == "titleback" then self:musicStop(); self:go("title", true)
      elseif after == "story" then self:handoff(true) end
    end
  elseif self.state == "title" then
    self.acc = self.acc + dt
    local n = 0
    -- story r68: stop the catch-up loop once a frame leaves the title (START's second -> "top", the music's end -> "movie"):
    -- a slow frame (2+ frames owed) used to run titleFrame on the NEW state's table (slides nil -> Title2.lua:68)
    local st0 = st
    while self.acc >= 1 / FE.FPS and n < 6 and self.state == "title" and self.st == st0 do self.acc = self.acc - 1 / FE.FPS; n = n + 1; self:titleFrame() end
  elseif self.state == "top" then
    if st.bg then self:stepScene(st.bg, dt * FE.FPS) end
    st.camT = st.camT + dt * FE.FPS
    if st.leaving and self:fadeDone() then self:go("title", true) end
    if st.bm then
      pcall(st.bm.update, st.bm, dt)
      if st.bm.closed then st.bm = nil; self:music(FE.SND.TOP_MUSIC) end
    end
  end
end

function FE.layout()
  local w, h = love.graphics.getDimensions()
  return { view = { x = 0, y = 0, w = w, h = h } }
end

function FE:draw()
  if self.next then return self.next:draw() end
  local g = love.graphics
  g.clear(0, 0, 0, 1)
  local L = FE.layout()
  local st = self.st or {}
  if self.state == "nlogo" and self.ui and self.W then
    -- window 0x85's element is a picture made at run time from logo_nintendo (0x80103CD8 loads it)
    self.ui:begin(L)
    local t = self.ui.doc.textures.logo_nintendo
    if t and t.w then self.ui:drawRect("logo_nintendo", 0, 0, t.w, t.h, (640 - t.w) / 2, (480 - t.h) / 2, t.w, t.h) end
    self.ui:finish()
  elseif self.state == "movie" and st.movie then
    st.movie:draw(L.view.x, L.view.y, L.view.w, L.view.h)
  elseif self.state == "title" then
    self:drawTitle(L)
  elseif self.state == "top" then
    self:drawTop(L)
  end
  local f = self.fade
  if f.a > 0 then
    if f.white then g.setColor(1, 1, 1, f.a) else g.setColor(0, 0, 0, f.a) end
    g.rectangle("fill", 0, 0, L.view.w, L.view.h)
    g.setColor(1, 1, 1, 1)
  end
end

-- ---- input: one set of actions for keys, pads and touch ---------------------------------------
FE.KEYS = { up = "up", down = "down", left = "left", right = "right", w = "up", s = "down", a = "left", d = "right",
  ["return"] = "a", kpenter = "a", z = "a", space = "a", x = "b", backspace = "b", escape = "b" }
FE.PAD = { dpup = "up", dpdown = "down", dpleft = "left", dpright = "right", a = "a", b = "b", start = "start", back = "b" }

function FE:action(a)
  local st = self.st
  if self.state == "movie" then
    if st.arg and st.arg.skip and (a == "a" or a == "b" or a == "start") then st.movie = st.movie and (st.movie:stop() or nil); st.movie = nil end
    return
  end
  if self.state == "title" then
    if st.phase == 31 and (a == "a" or a == "start") then
      self:sound(Title2.SND_START) -- 0x4C2, then state 0x1F (one second)
      st.phase, st.after = 32, 0
    elseif st.phase == 0 and (a == "a" or a == "start" or a == "b") then
      -- 0x8001F1E8: sound 0x46E, state 4 (fade to white), then state 7
      self:sound(Title2.SND_SKIP)
      st.sfxAt = 99
      st.phase = 4
      self:fadeKind(5, Title2.FADE)
    end
    return
  end
  if self.state == "top" then
    if st.leaving then return end
    if st.bm then return st.bm:action(a) end -- round 5: BATTLE MODE
    if st.options then
      local O = require("src.colosseum.front.Options2")
      local me = self
      if O.action(st.options, a, function(what) me:sound(FE.SND[({ move = "CURSOR", decide = "DECIDE", cancel = "CANCEL" })[what] or "CURSOR"]) end) == "close" then st.options = nil end
      return
    end
    local ask = st.ask
    if ask then
      if ask.yesno and (a == "up" or a == "down") then ask.sel = ask.sel == 1 and 2 or 1; self:sound(FE.SND.CURSOR); return end
      if a == "a" or a == "start" or a == "b" then
        local yes = ask.yesno and a ~= "b" and ask.sel == 1
        st.ask = nil
        self:sound((a == "b" or not yes) and FE.SND.CANCEL or FE.SND.DECIDE)
        if ask.onAnswer then ask.onAnswer(yes) end
        if not ask.yesno then st.summary = nil end
      end
      return
    end
    local rects = self:topRects()
    local dirs = { up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }
    if dirs[a] then
      local n = FE.neighbour(rects, st.sel, dirs[a][1], dirs[a][2], require("src.colosseum.front.Cursor6").mode(self.W:window(FE.WIN.TOP)) == 2)
      if n ~= st.sel then st.sel = n; self:sound(FE.SND.CURSOR) end
    elseif a == "a" or a == "start" then self:choose(st.sel)
    elseif a == "b" then self:sound(FE.SND.CANCEL); st.leaving = true; self:fadeKind(3, 0.3) end
  end
end

function FE:keypressed(key)
  if self.next then return self.next:keypressed(key) end
  if self.state == "top" and self.st.bm and self.st.bm.battle then return self.st.bm:keypressed(key) end -- round 5: a Battle Mode battle takes the keys
  if self.state == "top" and self.st.bm and self.st.bm.pick12 then return require("src.colosseum.front.Pick12").key(self.st.bm, key) end -- front r12: the member pick page's own buttons
  local a = FE.KEYS[key]
  if a then self:action(a) end
end
function FE:gamepadpressed(j, b)
  if self.next then return self.next:gamepadpressed(j, b) end
  if self.state == "top" and self.st.bm and self.st.bm.battle then return self.st.bm:gamepadpressed(b) end -- round 5
  if self.state == "top" and self.st.bm and self.st.bm.pick12 then return require("src.colosseum.front.Pick12").pad(self.st.bm, b) end -- front r12: the member pick page's own buttons
  local a = FE.PAD[b]
  if a then self:action(a) end
end
function FE:touchpressed(id, x, y)
  if self.next then return self.next:touchpressed(id, x, y) end
  if self.state == "top" and self.st.bm and self.st.bm.pick12 and not self.st.bm.battle then return require("src.colosseum.front.Pick12").touch(self.st.bm, x, y) end -- front r12: the member pick page's boxes
  if self.state == "top" and self.st.bm then local b = self.st.bm.battle; if b then return b:touchpressed(id, x, y) end; return self:action("a") end -- round 5
  if self.state == "top" and self.ui and not self.st.ask then
    local s, ox, oy = self.ui.s or 1, self.ui.ox or 0, self.ui.oy or 0
    local gx, gy = (x - ox) / s, (y - oy) / s
    for k, r in ipairs(self:topRects()) do
      if gx >= r.x - 40 and gx <= r.x + r.w + 160 and gy >= r.y and gy <= r.y + r.h then
        if self.st.sel == k then return self:action("a") end
        self.st.sel = k; self:sound(FE.SND.CURSOR); return
      end
    end
    return
  end
  self:action("a")
end
-- the rest go to the game once it runs
for _, name in ipairs({ "keyreleased", "textinput", "gamepadreleased", "gamepadaxis", "focus", "visible", "touchmoved",
  "touchreleased", "wheelmoved", "resize" }) do
  FE[name] = function(self, ...) local n = self.next; if n and type(n[name]) == "function" then return n[name](n, ...) end end
end

function FE:quit()
  if self.next and self.next.quit then return self.next:quit() end
  self:musicStop()
  if self.st and self.st.movie then self.st.movie:stop() end
  self:release()
  if self.host and self.host.quit then return self.host:quit() end
end

pcall(function() require("src.colosseum.runmodes.ColoRun").installFront(FE) end) -- nuz: NEW GAME -> RUN MODES (Nuzlocke / randomizer)
pcall(function() require("src.colosseum.front.Name60").installFront(FE) end) -- story60: NEW GAME's name entry (0x80029760(0, 0)) before the opening
return FE
