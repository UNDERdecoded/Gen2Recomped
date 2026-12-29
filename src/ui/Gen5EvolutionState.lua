-- BLACK AND WHITE'S EVOLUTION SCENE (overlay 195: shinka_demo.c and its
-- _view / _effect modules; scratch_claude/evolution_map.md), on the shared
-- transaction in Gen3EvolutionState.
--
-- What is BW's here is the picture and its clock:
--   * black letterbox bars 24 px deep (BG2, /a/1/8/2 members 3-5), the
--     cylinder of white light streaks round the Pokemon (member 8, turning),
--     and its particle set (member 10) fired on the frame table _02208ED0 --
--     emitters 0-4 at frame 0, 5-6 at 500, 7 at 755, 8 at 783;
--   * "What? X is evolving!" (system bank 172 #0), the old form's cry; the
--     picture fading to white one sixteenth a frame; 8 frames; the effect
--     starts (SE SHDEMO_01) and the frame counter with it -- SHDEMO_02 at
--     90, SHDEMO_03 on the beats 530 / 585 / 640 / 695, SHDEMO_05 at 740;
--   * between the beats the two silhouettes trade places TILE BY TILE over
--     an 18 x 18 grid (the view module's morph); at 740 the climax (SE
--     SHDEMO_04) leaves the new form; 30 frames; the fade back from white,
--     two frames a step; 30 more; the new cry and "Congratulations! Your X
--     evolved into Y!" (#2);
--   * B while the forms trade (when it may be stopped): the effect is cut,
--     the old form fades back, its cry, "Huh? X stopped evolving!" (#1).
--
-- APPROXIMATE, and said so: the morph's exact tile order and its glow quad
-- (thresholds 100 / 200 / 240, the radius tables) are only partly read out of
-- the overlay, so the tiles here swap in a random order on each beat; the
-- cylinder turns rather than scrolling its texture; the camera is the
-- effect module's (0, 0, 13) with a 30-degree view, by eye beyond that.

local Base = require("src.ui.Gen3EvolutionState")
local Strings = require("src.core.Strings")
local State = {}; State.__index = State
setmetatable(State, { __index = Base }); State.isOpaque = true

local W, H = 256, 192
local MON_X, MON_Y = 128, 96

-- -- g5evo1: GEN5-EVO-ART-1, checked against overlay 195 (Black's ROM, read
-- at run time only; scratch_claude/gen5/stones1/NOTES.md "GEN5-EVO-ART-1"):
--   * THE MESSAGE WINDOW is BmpWin (x 1, y 19, 30 x 4) on main BG1
--     (0x02205248) framed by ARM9 0x0201F5DC with frame TYPE 0 -- the table
--     at 0x0209E8C8 makes that /a/0/0/5 tileset 9 palette 3, the system
--     window (Font's `frames` nine-slice), not the field's talk window. The
--     box is therefore tiles (0, 18) 32 x 6 on the 256 x 192 screen.
--   * "What? X is evolving!" waits for A / B (state 5, 0x0220546C); only
--     then does the view start, with the OLD FORM'S CRY first -- the cry was
--     played under the text here before.
--   * B is honoured only when the caller allows it (param +0x10, read at
--     0x022043BC): a stone from the Bag passes no method, which Gen 4 / 5
--     treat as forced (Gen45Evolution.forced, as EvolutionState does).
--   * The two forms are MCSS objects (their fade to white is the MCSS
--     palette fade 0x02015F50), so they move like everywhere else in BW:
--     the old one until it is white, the new one from the fade back.
-- G5EVO1=0 in the environment puts the old behaviour back (before / after runs).
local G5EVO1 = os.getenv("G5EVO1") ~= "0"
State.G5EVO1 = G5EVO1
-- a composed screen, like the battle: its text box stays where the screen
-- draws it instead of being pulled to the window's edge (Renderer
-- setUIAnchor; with UI LAYOUT = DYNAMIC the box was half off the bottom)
if G5EVO1 then State.holdsUIAnchors = true end
State.BOX = { tx = 0, ty = 18, tw = 32, th = 6 }

-- -- g5evo2: GEN5-EVO-ART-2, checked against the cartridge (/a/1/8/2) and
-- melonDS 1.1 (scratch_claude/gen5/stones1/NOTES.md "GEN5-EVO-ART-2"):
--   * THE BACKDROP IS THE 3D MODEL m8, drawn with its own VERTEX COLOURS. Its
--     three shapes are half cylinders round the Pokemon, axis vertical: the
--     outer one (node pasted01, texture demo_sinka03: plain white) carries
--     the colour -- black at the top ring, brown, orange, yellow, white
--     below -- which is the amber gradient; the middle one (pCylinder1,
--     demo_sinka01, A5I3) the white streaks, translucent over it; the inner
--     one (pasted1, untextured) is invisible until the climax. The camera is
--     the effect module's (0, 0, 13) looking down -z.
--   * m9 BTA scrolls both textures' V once a 100 frames, looped; at the
--     climax m6 BCA / m7 BMA run forward 5 frames a frame (the outer
--     cylinder stretches and rises, the streaks fade out, the inner white
--     cylinder fades in), hold 3, then back 2 a frame to their rest.
--   * The animations come with the cache (Gen5EvolutionArt `anims`, NEXT
--     CACHE); an older cache draws the rest pose with the BTA's scroll rate.
-- G5EVO2=0 puts GEN5-EVO-ART-1's flat strip back (before / after runs).
local G5EVO2 = G5EVO1 and os.getenv("G5EVO2") ~= "0"
State.G5EVO2 = G5EVO2
-- -- g5evo2: eye (0,0,13) is the overlay's; the view (55 deg, aimed 1 unit low) was fitted against
-- melonDS frames of the real scene (mean error 11/255 vs 22 at 30 deg), since the overlay's fovy word is a table index
State.CAMERA = { eye = { 0, 0, 13 }, at = { 0, -1, 0 }, fov = 55, near = 1, far = 1024 }
State.CLIMAX_STEP, State.CLIMAX_BACK, State.CLIMAX_HOLD = 5, 2, 3
local GRID = 18
local BEATS = { 530, 585, 640, 695 }
local CLIMAX = 740
local START = 0
-- -- g5evo3: GEN5-EVO-ART-3, checked against melonDS (Black; a Rare Candy
-- Tepig and a Leaf Stone Pansage, scratch_claude/gen5/stones1/out/mel/s7, s8):
--   * THE START IS NOT A WHITE SILHOUETTE FOR LONG. Emitter 1 (texture 1,
--     the soft glow, 50 frames, scale 1.78 x 1 -> 1.96 -> 1.19, alpha in and
--     out) is a white ball BEHIND the form, ~95 px across; the form, white
--     after the opening's fade, comes back to colour under it (two frames a
--     step) and is whitened again from about clock WHITE_FROM (by eye from
--     the emulator bursts: in colour near clock 250, white by about 285 --
--     APPROXIMATE, the overlay's own frames for both were not read).
--   * The particles are drawn in this scene's view (PX_PER_UNIT), not the
--     battle's 32 px a unit: they were half size and spread twice as far.
-- G5EVO3=0 puts GEN5-EVO-ART-2's silhouette start back (before / after runs).
local G5EVO3 = G5EVO2 and os.getenv("G5EVO3") ~= "0"
State.G5EVO3 = G5EVO3
State.WHITE_FROM = 254
-- -- g5evo4: GEN5-EVO-ART-4, timed against melonDS at 12 fps (Black, a Rare
-- Candy Tepig, scratch_claude/gen5/evo4/NOTES.md; frames after the button
-- that closes the opening line):
--   * START: the view plays the old cry and WAITS for it to end (view state
--     1 polls the cry), then the BGM starts, then the whitening AND the
--     effect (particles, the frame clock) start together: the cartridge's
--     Tepig stays still in colour for 72 frames. The port started all three
--     at the close and the effect 24 frames after the whitening.
--   * CLIMAX at effect clock 714 (melonDS: the 3D layer goes white at frame
--     786 = clock 714), not at 740 (that is SE 05 only); the clock keeps
--     running after it, so emitter 7 (THE YELLOW RING, clock 755) and 8 (783)
--     fire -- the port stopped the clock at 740 and never drew them -- and
--     the new form fades in from clock 750, two frames a step.
--   * THE RAYS (emitter 6) are directional billboards: each one drawn along
--     its own direction from the centre, one end at the particle (polygonY
--     1); the port drew them all upright, a single vertical streak.
--   * CANCEL: B plays the climax animation (the 3D layer flashes white, +5 /
--     3 held / -2 back), the form returns to colour while it goes back, the
--     particles stop spawning and fade over 30 frames; the old cry at its
--     end and "stopped evolving" 22 frames later. The port had no flash.
--   * After the reveal: 30 frames, the new cry, its end, then the line.
-- G5EVO4=0 puts GEN5-EVO-ART-3's timing back.
local G5EVO4 = G5EVO3 and os.getenv("G5EVO4") ~= "0"
State.G5EVO4 = G5EVO4
State.CLIMAX4, State.UNWHITE4 = 714, 750
State.CRY_FALLBACK, State.CRY_TAIL, State.CRY_MAX = 64, 8, 240
State.CANCEL_LINE, State.CANCEL_FADE = 22, 30

local function image(path)
  if type(path) ~= "string" then return nil end
  local ok, img = pcall(require("src.render.Assets").image, path)
  if ok and img then img:setFilter("nearest", "nearest"); return img end
end

local function se(self, name)
  local ok, Sound = pcall(require, "src.core.Sound")
  if ok and Sound.playSe then pcall(Sound.playSe, self.game.data, name) end
end

local TEXT = { evolving = 0, stopped = 1, congratulations = 2 }
local FALLBACK = {
  evolving = Strings.source("What?\n{VAR1} is evolving!"),
  stopped = Strings.source("Huh? {VAR1}\nstopped evolving!"),
  congratulations = Strings.source("Congratulations! Your {VAR1}\nevolved into {VAR2}!"),
}

function State.text(game, role, one, two)
  local key = ("TEXT_G5S_0172_%05d"):format(TEXT[role])
  local s = ((game.data or {}).text or {})[key] or Strings(FALLBACK[role] or "")
  local function safe(v) return (tostring(v or ""):gsub("%%", "%%%%")) end
  s = s:gsub("{VAR1}", safe(one)):gsub("{VAR2}", safe(two))
  return (s:gsub("{[^}]*}", ""))
end

function State.new(game, mon, species, onDone, via, evo)
  local self = Base.new(game, mon, species, onDone, via, evo)
  setmetatable(self, State)
  local Sprites = require("src.pokemon.Sprites")
  local function front(id)
    return image(Sprites.path(game.data, id, "front", { mon = mon, kind = "evolution" }))
  end
  self.oldSprite, self.newSprite = front(mon.species), front(species)
  -- -- g5evo1: the forms' own MCSS animation (Gen5MonAnimPlayer, as battle
  -- and the egg hatch draw them); nil keeps the still picture
  if State.G5EVO1 then
    self.oldAnim, self.newAnim = State.anim(game, mon, mon.species), State.anim(game, mon, species)
    -- a stone from the Bag passes no method: forced in Gen 4 / 5
    local okF, F = pcall(require, "src.pokemon.Gen45Evolution")
    if self.cancelable and okF and F.forced and F.forced(via) then self.cancelable = false end
  end
  self.art = (game.data or {}).gen5_evolution or {}
  self.systems = {}
  self.white = 0                  -- the picture's fade toward white, 0..16
  self.flip = {}                  -- which tiles show the new form
  self.order = {}
  for i = 1, GRID * GRID do self.order[i] = i end
  self.t, self.f = 0, 0
  return self
end

-- -- g5evo1: a live MCSS player for one form, started on its first frame
-- (only the BW multi-cell player: anything else keeps the still picture)
function State.anim(game, mon, species)
  local okP, PicAnim = pcall(require, "src.pokemon.PicAnim")
  if not okP then return nil end
  local okN, p = pcall(PicAnim.new, game.data, species, mon, "front")
  if not (okN and type(p) == "table" and p.liveMultiCell) then return nil end
  p:start()
  return p
end

-- -- g5evo1: which form moves now: the old one until it has gone white (and
-- again once a stop has faded it back), the new one from its fade back on
function State:moving()
  local p = self.phase
  if self.canceled then return "old" end
  if p == nil or p == "opening" or (p == "whiten" and self.white < 16) then return "old" end
  if State.G5EVO3 and p == "effect" and self.white < 16 then return "old" end -- -- g5evo3: in colour, still moving
  if p == "unwhite" or p == "hold" or p == "done" then return "new" end
  if p == "crywait" then return "old" end -- -- g5evo4
  if p == "newcry" then return "new" end -- -- g5evo4
  return nil
end

-- -- g5evo4: has the cry (crySrc, from Sound.playCry) ended, CRY_TAIL frames
-- ago (the BGM's start)? With no source (no audio, no cry) a fixed wait:
-- the cartridge's Tepig took 72 frames from the closing button to the white.
function State:cryWaitDone()
  local src = self.crySrc
  if src then
    local ok, playing = pcall(src.isPlaying, src)
    if ok and playing and self.t < State.CRY_MAX then return false end
    self.cryEnd = self.cryEnd or self.t
    if self.t - self.cryEnd < State.CRY_TAIL then return false end
    self.cryEnd, self.crySrc = nil, nil
    return true
  end
  return self.t >= State.CRY_FALLBACK + State.CRY_TAIL
end

-- one tick a drawn frame: the state is under a text box while the forms
-- move (the opening line, the congratulations), when update() is not called
function State:tickAnims()
  local which = self:moving()
  local a = (which == "old" and self.oldAnim) or (which == "new" and self.newAnim) or nil
  if a then pcall(a.update, a, 1 / 60) end
end

function State:pic(which)
  local a = (which == "new") and self.newAnim or self.oldAnim
  if a then
    local ok, img = pcall(a.image, a)
    if ok and img then return img end
  end
  return (which == "new") and self.newSprite or self.oldSprite
end

function State:uiSize() return W, H end

-- -- g5evo1: the whole DS screen is true colour. The base class's zone is the
-- GBA's 240 x 160, so everything right of x 240 and below y 160 -- the lower
-- half of the message window, its lines -- went through the shade remap and
-- came out black (the "cut off" box)
function State:sgbPalettes()
  if not State.G5EVO1 then return Base.sgbPalettes(self) end
  local P = require("src.render.PaletteFX")
  return { P.trueColorZone(0, 0, W / 8 - 1, H / 8 - 1) }
end
function State:wantsFillScale() return true end

-- -------------------------------------------------------------- the effect

function State:emit(ids)
  local P = require("src.battle.Gen4ParticleSystem")
  for _, id in ipairs(ids) do
    local sys = self.art.emitters and P.resource(self.art.emitters, id)
    if sys then
      sys:start(97 + id)
      sys.emitterX, sys.emitterY = 0, 0
      sys.g5id = id -- -- g5evo3: which emitter (1 = the glow ball, drawn behind the form)
      -- -- g5evo4: drawType (flags bits 4-5) 1 = directional billboard, and its polygon offset
      local fl = State.G5EVO4 and ((self.art.emitters[id + 1] or {}).fields or {}) or nil
      if fl and math.floor((tonumber(fl.flags) or 0) / 16) % 4 == 1 then
        sys.g5dir, sys.g5polyY = true, tonumber(fl.polygonY) or 0
      end
      self.systems[#self.systems + 1] = sys
    end
  end
end

-- a beat: every tile not yet on the other form goes over, in a fresh random
-- order spread across 20 frames
function State:beat()
  self.toNew = not self.toNew
  for i = #self.order, 2, -1 do
    local j = love.math.random(1, i)
    self.order[i], self.order[j] = self.order[j], self.order[i]
  end
  self.sweep = 0
end

function State:tickSweep()
  if not self.sweep then return end
  self.sweep = self.sweep + 1
  local upto = math.floor(#self.order * math.min(1, self.sweep / 20))
  for k = 1, upto do self.flip[self.order[k]] = self.toNew or nil end
  if self.sweep >= 20 then self.sweep = nil end
end

-- ------------------------------------------------------------------- flow

-- -- g5evo1: the opts that put the text in BW's window: the 30 x 4 BmpWin
-- at (1, 19) inside its frame, on this screen's own 256 x 192 surface (the
-- shared box sat on the theme's geometry and ran off the bottom); the frame
-- itself is drawn by draw() below the text
function State.boxOpts()
  local b = State.BOX
  return { box = { tx = b.tx, ty = b.ty, tw = b.tw, th = b.th, maxCols = b.tw - 2 },
           maxPixels = (b.tw - 2) * 8, uiWidth = W, uiHeight = H, drawFrame = false }
end

function State:say(role, onDone)
  local TextBox = require("src.render.TextBox")
  local text = State.text(self.game, role, self.oldName, self.newName)
  if not State.G5EVO1 then
    self.game.stack:push(TextBox.new(self.game, text, onDone))
    return
  end
  self.boxUp = true
  self.game.stack:push(TextBox.new(self.game, text, function()
    self.boxUp = false
    if onDone then onDone() end
  end, State.boxOpts()))
end

function State:begin()
  if self.began then return end
  self.began = true
  self.phase = "opening"
  -- -- g5evo1: the old cry belongs to the view's start, after the line
  if not State.G5EVO1 then require("src.core.Sound").playCry(self.game.data, self.mon.species) end
  self:say("evolving", function()
    -- -- g5evo4: the cry first, and nothing else until it has ended (update's "crywait")
    if State.G5EVO4 then
      self.crySrc = require("src.core.Sound").playCry(self.game.data, self.mon.species)
      self.phase, self.t = "crywait", 0
      return
    end
    if State.G5EVO1 then require("src.core.Sound").playCry(self.game.data, self.mon.species) end
    local Music = require("src.core.Music")
    pcall(Music.play, self.game.data, Music.special(self.game.data, "evolution"))
    self.phase, self.t = "whiten", 0
  end)
end

function State:stop()
  self.phase, self.t, self.canceled = "cancel", 0, true
  -- -- g5evo4: the cartridge's cancel flash = the climax animation; the
  -- particles stop spawning and fade (update / drawParticles) instead of going at once
  if State.G5EVO4 then
    self.climax = { f = 0, dir = 1, hold = 0 }
    for _, sys in ipairs(self.systems) do
      -- spawning only: copies of its emitters whose life has run out (the
      -- live particles keep the shared originals)
      for slot, e in ipairs(sys.emitters or {}) do
        local c, fl = {}, {}
        for k, v in pairs(e) do c[k] = v end
        for k, v in pairs(e.fields or {}) do fl[k] = v end
        fl.startDelay, fl.emitterLifeTime = 0, 1
        c.fields = fl
        sys.emitters[slot] = c
      end
    end
    self.flip, self.sweep = {}, nil
    return
  end
  self.systems = {}
  self.flip = {}
  self.sweep = nil
end

function State:finish()
  local game = self.game
  local Evolution = require("src.pokemon.Evolution")
  local Music = require("src.core.Music")
  Evolution.apply(game, self.mon, self.newSpecies, self.via, self.evo)
  local fanfare = Music.special(game.data, "evolved")
  if fanfare then pcall(Music.playOnce, game.data, fanfare) end
  self:say("congratulations", function()
    pcall(Music.restoreMap, game.data)
    game.stack:pop()
    Evolution.learnEvolutionMoves(game, self.mon, self.onDone)
  end)
end

function State:update()
  if not self.began then return self:begin() end
  self.f = self.f + 1
  self.t = self.t + 1
  local live = {}
  for _, sys in ipairs(self.systems) do if sys:update() then live[#live + 1] = sys end end
  self.systems = live
  self:tickSweep()
  -- -- g5evo2: the backdrop's clock goes with the frame; draw() keeps it
  -- going while a text box is on top and update() is not called
  if State.G5EVO2 then self:tickClimax(); self.cylF = (self.cylF or 0) + 1; self.cylTicked = true end

  local p = self.phase
  -- -- g5evo4: the effect's clock runs from the whitening to the end (the
  -- effect phase below keeps its own step; the ring at 755 and 783 come after the climax)
  if State.G5EVO4 and self.clock and p ~= "effect" and p ~= "cancel" and p ~= "done" then
    local c = self.clock
    for _, row in ipairs(self.art.schedule or {}) do
      if row[1] == c and c > START then self:emit(row[2]) end
    end
    if c == CLIMAX then se(self, "SEQ_SE_SHDEMO_05") end
    self.clock = c + 1
  end
  if p == "crywait" then
    -- -- g5evo4: the old cry to its end, then the BGM, then whitening + effect together
    if self:cryWaitDone() then
      local Music = require("src.core.Music")
      pcall(Music.play, self.game.data, Music.special(self.game.data, "evolution"))
      self.phase, self.t, self.clock = "whiten", 0, START
      for _, row in ipairs(self.art.schedule or {}) do
        if row[1] == START then self:emit(row[2]) end
      end
      se(self, "SEQ_SE_SHDEMO_01")
    end
  elseif p == "whiten" then
    -- one sixteenth a frame, then 8 frames
    if self.white < 16 then self.white = self.white + 1 ; self.t = 0
    elseif self.t >= 8 then
      if State.G5EVO4 then self.phase = "effect" -- -- g5evo4: the clock is already running
      else
      self.phase, self.clock = "effect", START
      se(self, "SEQ_SE_SHDEMO_01")
      end
    end
  elseif p == "effect" then
    local c = self.clock
    for _, row in ipairs(self.art.schedule or {}) do
      if row[1] == c then self:emit(row[2]) end
    end
    -- -- g5evo3: back to colour under the glow ball, two frames a step, then
    -- white again from WHITE_FROM for the trade of forms
    if State.G5EVO3 and c < State.WHITE_FROM and c % 2 == 0 and self.white > 0 then
      self.white = self.white - 1
    elseif State.G5EVO3 and c >= State.WHITE_FROM and (c - State.WHITE_FROM) % 2 == 0 and self.white < 16 then
      self.white = self.white + 1
    end
    if c == 90 then se(self, "SEQ_SE_SHDEMO_02") end
    for _, b in ipairs(BEATS) do
      if c == b then self:beat(); se(self, "SEQ_SE_SHDEMO_03") end
    end
    if c == (State.G5EVO4 and State.CLIMAX4 or CLIMAX) then
      if not State.G5EVO4 then se(self, "SEQ_SE_SHDEMO_05") end -- -- g5evo4: SE 05 at 740 (the clock above)
      se(self, "SEQ_SE_SHDEMO_04")
      for i = 1, GRID * GRID do self.flip[i] = true end
      self.sweep = nil
      -- -- g5evo2: the effect module's climax: BCA / BMA forward
      if State.G5EVO2 then self.climax = { f = 0, dir = 1, hold = 0 } end
      self.phase, self.t = "settle", 0
    end
    if self.cancelable and self.game.input and self.game.input:wasPressed("b") then return self:stop() end
    self.clock = c + 1
  elseif p == "settle" then
    -- -- g5evo4: the new form fades in at clock 750, with the ring
    if State.G5EVO4 then
      if self.clock >= State.UNWHITE4 then self.phase, self.t = "unwhite", 0 end
    elseif self.t >= 30 then self.phase, self.t = "unwhite", 0 end
  elseif p == "unwhite" then
    -- two frames a step back from white
    if self.t % 2 == 0 and self.white > 0 then self.white = self.white - 1 end
    if self.white == 0 then self.phase, self.t = "hold", 0 end
  elseif p == "hold" then
    if self.t >= 30 and State.G5EVO4 then
      -- -- g5evo4: the new cry, and the line once it has ended
      self.crySrc = require("src.core.Sound").playCry(self.game.data, self.newSpecies)
      self.phase, self.t = "newcry", 0
    elseif self.t >= 30 then
      require("src.core.Sound").playCry(self.game.data, self.newSpecies)
      self.phase = "done"
      self:finish()
    end
  elseif p == "newcry" then
    if self:cryWaitDone() then
      self.phase = "done"
      self:finish()
    end
  elseif p == "cancel" and State.G5EVO4 then
    -- -- g5evo4: the flash (climax animation) out and back; the form back to
    -- colour on the way back (16 steps over its 50 frames); the particles fade
    if self.t >= State.CANCEL_FADE then self.systems = {} end
    local cl = self.climax
    if cl and cl.dir < 0 and self.t % 3 == 0 and self.white > 0 then self.white = self.white - 1 end
    if not cl then
      if self.white > 0 and self.t % 2 == 0 then self.white = self.white - 1 end
      if not self.cancelEnd then
        self.cancelEnd = self.t
        pcall(require("src.core.Music").restoreMap, self.game.data)
        require("src.core.Sound").playCry(self.game.data, self.mon.species)
      end
      if self.white == 0 and self.t - self.cancelEnd >= State.CANCEL_LINE and not self.stoppedSaid then
        self.stoppedSaid = true
        self.phase = "done"
        self:say("stopped", function()
          self.game.stack:pop()
          if self.onDone then self.onDone() end
        end)
      end
    end
  elseif p == "cancel" then
    if self.white > 0 then
      if self.t % 2 == 0 then self.white = self.white - 1 end
    elseif not self.stoppedSaid then
      self.stoppedSaid = true
      pcall(require("src.core.Music").restoreMap, self.game.data)
      require("src.core.Sound").playCry(self.game.data, self.mon.species)
      self.phase = "done"
      self:say("stopped", function()
        self.game.stack:pop()
        if self.onDone then self.onDone() end
      end)
    end
  end
end

-- -------------------------------------------------------------------- draw

local tintShader
local function tint()
  if tintShader == nil then
    local ok, sh = pcall(love.graphics.newShader, [[
      extern float amount;
      vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 sc) {
        vec4 p = Texel(tex, uv);
        return vec4(mix(p.rgb, vec3(1.0), amount), p.a) * colour;
      }
    ]])
    tintShader = ok and sh or false
  end
  return tintShader or nil
end

-- THE CYLINDER OF LIGHT, seen from inside: its texture (demo_sinka01, white
-- streaks carried in the alpha of an A5I3 picture) scrolling past at the
-- BTA's +1 a frame. Drawn flat, wrapped round the field, because the model
-- path draws A5I3 opaque and the cylinder is only ever seen from its axis.
function State:drawCylinder()
  local rec = self.art.model
  local path
  for _, shape in ipairs(rec and rec.shapes or {}) do
    if shape.texture == "demo_sinka01" then path = shape.image end
  end
  if not path then return end
  self.streaks = self.streaks or image(path)
  local img = self.streaks
  if not img then return end
  img:setWrap("repeat", "repeat")
  local g = love.graphics
  local iw, ih = img:getDimensions()
  local bar = self.art.letterbox or 24
  local band = H - 2 * bar
  local k = band / ih
  local scroll = (self.f % iw)
  self.streakQuad = self.streakQuad or g.newQuad(0, 0, W / k, ih, iw, ih)
  self.streakQuad:setViewport(scroll, 0, W / k, ih, iw, ih)
  g.setColor(1, 1, 1, 0.85)
  g.draw(img, self.streakQuad, 0, bar, 0, k, k)
  g.setColor(1, 1, 1, 1)
end

-- -- g5evo2: THE 3D BACKDROP (see the note at the top) ---------------------

-- the climax clock: BCA / BMA frame 0..100, +5 a frame, 3 held, -2 back
function State:tickClimax()
  local c = self.climax
  if not c then return end
  local last = self:animFrames() - 1
  if c.dir > 0 then
    c.f = math.min(last, c.f + State.CLIMAX_STEP)
    if c.f >= last then c.dir = 0 end
  elseif c.dir == 0 then
    c.hold = c.hold + 1
    if c.hold >= State.CLIMAX_HOLD then c.dir = -1 end
  else
    c.f = math.max(0, c.f - State.CLIMAX_BACK)
    if c.f <= 0 then self.climax = nil end
  end
end

function State:animFrames()
  local a = self.art.anims
  return math.max(1, tonumber(a and a.motion and a.motion.frames) or 101)
end

function State:cylModel()
  if self.cyl == nil then
    local rec = self.art.model
    local ok, m = false, nil
    if rec then ok, m = pcall(require("src.render.Gen4Model").new, rec) end
    self.cyl = (ok and m) or false
    if self.cyl then
      -- the materials' own alphas (the cache's: the inner cylinder's is 0),
      -- which the BMA replaces at the climax
      self.cylAlpha = {}
      for i, shape in ipairs(self.cyl.shapes) do
        local own = rec.shapes[i]
        self.cylAlpha[i] = (own and own.alpha) or shape.alpha
      end
    end
  end
  return self.cyl or nil
end

-- a BMA record's alpha (0..31) for one material at `frame`, or nil
local function bmaAlpha(records, name, frame)
  for _, rec in ipairs(records or {}) do
    if rec.kind == "BMA0" then
      for _, t in ipairs(rec.colour or {}) do
        if t.name == name and type(t.alpha) == "table" and t.alpha[1] then
          local n = #t.alpha
          return tonumber(t.alpha[math.max(1, math.min(n, frame + 1))])
        end
      end
    end
  end
end

-- the scroll: m9 BTA at its own frame (looped), or, on a cache without the
-- animations, the same rate (one texture height a 100 frames) on both
function State:cylMaterials(m)
  local anims = self.art.anims
  local f = self.cylF or 0
  if anims and anims.records then
    local bta
    for _, rec in ipairs(anims.records) do if rec.kind == "BTA0" then bta = rec end end
    if bta then
      local period = math.max(1, (tonumber(bta.frames) or 101) - 1)
      return require("src.render.Gen4TexAnim").materials({ bta }, f % period)
    end
  end
  local out = {}
  for _, shape in ipairs(m.shapes) do
    if shape.image and shape.material then out[shape.material] = { uv = { 1, 0, 0, 1, 0, (f % 100) / 100 } } end
  end
  return out
end

function State:drawCylinder3D()
  local m = self:cylModel()
  if not m then return false end
  local Model = require("src.render.Gen4Model")
  if self.cylColour == nil then
    local colour, depth = Model.newTarget(W, H)
    self.cylColour, self.cylDepth = colour or false, depth
  end
  if not self.cylColour then return false end
  local g = love.graphics
  local cam = State.CAMERA
  local flip = { 1, 0, 0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1 }
  local vp = Model.multiply(flip, Model.multiply(Model.perspective(math.rad(cam.fov), W / H, cam.near, cam.far),
                                                 Model.lookAt(cam.eye, cam.at)))
  local anims = self.art.anims
  local cf = self.climax and math.floor(self.climax.f) or 0
  local motion = anims and anims.motion
  local pose
  if motion and cf > 0 then
    local Anim = require("src.import.Gen4Anim")
    pose = m:posed(function(node)
      local track = motion.tracks[node]
      return track and Anim.unpackFrame(track, cf) or nil
    end)
  end
  -- the BMA's alphas replace the materials' (the inner cylinder's own is 0)
  for i, shape in ipairs(m.shapes) do
    local a = anims and bmaAlpha(anims.records, shape.material, cf)
    shape.alpha = a or self.cylAlpha[i]
  end
  local mats = self:cylMaterials(m)
  g.push("all")
  g.setCanvas({ self.cylColour, depthstencil = self.cylDepth })
  g.clear(0, 0, 0, 1, true, true)
  g.origin(); g.setScissor(); g.setColor(1, 1, 1, 1)
  local soft, fog = Model.softAlpha, Model.depthFog
  Model.depthFog = nil
  -- opaque first with depth, then the translucent ones over them (the DS
  -- sorts its translucent polygons after the opaque)
  local all = m.shapes
  local opaque, clear = {}, {}
  for _, shape in ipairs(all) do
    local a = tonumber(shape.alpha) or 31
    if a <= 0 then -- alpha 0: nothing (the DS's wireframe never shows here)
    elseif a >= 31 and not (shape.image and shape.texture == "demo_sinka01") then opaque[#opaque + 1] = shape
    else clear[#clear + 1] = shape end
  end
  local ok, err = pcall(function()
    Model.softAlpha = nil; m.shapes = opaque; m:draw(vp, pose, mats)
    Model.softAlpha = true; m.shapes = clear; m:draw(vp, pose, mats)
  end)
  m.shapes = all
  Model.softAlpha, Model.depthFog = soft, fog
  g.pop()
  if not ok then
    require("src.core.Logger").warn("bw evolution: cylinder draw failed: %s", tostring(err))
    self.cyl = false
    return false
  end
  g.setColor(1, 1, 1, 1)
  g.draw(self.cylColour, 0, 0)
  return true
end

-- the two forms, tile by tile: a tile shows the new form once it has flipped
function State:drawMorph()
  local g = love.graphics
  local old, new = self.oldSprite, self.newSprite
  -- -- g5evo1: the moving forms where there are any
  if State.G5EVO1 then old, new = self:pic("old") or old, self:pic("new") or new end
  if not old then return end
  local w, h = old:getDimensions()
  local size = math.min(w, h)
  local cell = size / GRID
  local x0, y0 = MON_X - size / 2, MON_Y - size / 2
  local sh = self.white > 0 and tint()
  local prevShader = g.getShader()
  if sh then sh:send("amount", self.white / 16); g.setShader(sh) end
  g.setColor(1, 1, 1, 1)
  self.cellQuads = self.cellQuads or {}
  -- -- g5evo4: the tiles' flight (State:orbit), drawn back to front
  local fly = State.G5EVO4 and self:orbiting()
  local list = {}
  for ty = 0, GRID - 1 do
    for tx = 0, GRID - 1 do
      local i = ty * GRID + tx + 1
      local dx, dy, s, depth = 0, 0, 1, 0
      if fly then dx, dy, s, depth = self:orbit(i, tx, ty, cell, size) end
      list[#list + 1] = { i = i, tx = tx, ty = ty, dx = dx, dy = dy, s = s, d = depth }
    end
  end
  if fly then table.sort(list, function(a, b) return a.d < b.d end) end
  for _, t in ipairs(list) do
    local i, tx, ty = t.i, t.tx, t.ty
      local img = (self.flip[i] and new) or old
      local iw, ih = img:getDimensions()
      local key = tostring(img) .. i
      local q = self.cellQuads[key]
      if not q then
        q = g.newQuad(tx * cell, ty * cell, cell, cell, iw, ih)
        self.cellQuads[key] = q
      end
      if fly then
        g.draw(img, q, x0 + (tx + 0.5) * cell + t.dx, y0 + (ty + 0.5) * cell + t.dy, 0, t.s, t.s, cell / 2, cell / 2)
      else
      g.draw(img, q, x0 + tx * cell, y0 + ty * cell)
      end
  end
  g.setShader(prevShader)
end

-- -- g5evo4: THE TILES FLY. melonDS (out/mel/s1 e0/e1): from about clock 100
-- the 18 x 18 tiles leave the form, top rows first, and swing out into a
-- tall turning column of horizontal bars round the vertical axis (the view's
-- 3D tile quads); they go white with the form from WHITE_FROM and gather
-- into the new form's silhouette between clock 555 and 600. A visual match
-- by eye (the view's own paths, FUN_02207868 / tables _02208E38/_02208E4C,
-- are not decoded): ORBIT_* below.
State.ORBIT_FROM, State.ORBIT_RISE, State.ORBIT_GATHER, State.ORBIT_HOME = 90, 45, 555, 600
State.ORBIT_STRETCH = 2.0       -- the column's height over the form's
State.ORBIT_TURN = 100          -- frames a turn
function State:orbiting()
  local c = self.clock
  return c ~= nil and (self.phase == "whiten" or self.phase == "effect") and c >= State.ORBIT_FROM
    and c < State.ORBIT_HOME
end

local function ease(k) k = math.max(0, math.min(1, k)) return k * k * (3 - 2 * k) end

function State:orbit(i, tx, ty, cell, size)
  self.orb = self.orb or {}
  local rnd = love.math.random
  -- a ROW stays a bar: a flat strip at its own distance from the axis,
  -- turning round it; its tiles leave one by one (top first) to join it
  local row = self.orb[-ty - 1]
  if not row then
    row = { r = 8 + rnd() * 18, lift = (rnd() - 0.5) * 10, a0 = rnd() * 2 * math.pi }
    self.orb[-ty - 1] = row
  end
  local o = self.orb[i]
  if not o then
    o = { rel = State.ORBIT_FROM + (ty / (GRID - 1)) * 40 + rnd() * 15 }
    self.orb[i] = o
  end
  local c = self.clock
  local hx, hy = (tx + 0.5) * cell - size / 2, (ty + 0.5) * cell - size / 2
  if c < o.rel then return 0, 0, 1, 0 end
  local k = ease((c - o.rel) / State.ORBIT_RISE)
  -- the strip's turn (0 at its release: tiles start where they are)
  local ang = (row.a0 + 2 * math.pi * (c - State.ORBIT_FROM) / State.ORBIT_TURN) * k
  local ca, sa = math.cos(ang), math.sin(ang)
  local x = hx * ca + row.r * k * sa
  local y = hy + ((hy * State.ORBIT_STRETCH - 14 + row.lift) - hy) * k
  local depth = (row.r * k * ca - hx * sa) / 40
  local s = 1 + (0.25 + 0.12 * math.max(-1, math.min(1, depth))) * k -- a little larger in flight
  if c >= State.ORBIT_GATHER then
    local g = ease((c - State.ORBIT_GATHER) / (State.ORBIT_HOME - State.ORBIT_GATHER))
    x, y, s, depth = x + (hx - x) * g, y + (hy - y) * g, s + (1 - s) * g, depth * (1 - g)
  end
  return x - hx, y - hy, s, depth
end

-- -- g5evo3: the particles sit in THIS scene's 3D view, not the battle's 32 px
-- a unit: (0, 0, 13) at 55 degrees is 96 / (13 tan 27.5) = 14.19 px a unit at
-- z 0, and a particle of scale s is a quad 2 s units across (the glow ball,
-- 1.78 x 1.96 at its largest, measured ~95 px wide on melonDS; 99 here).
State.PX_PER_UNIT = 96 / (13 * math.tan(math.rad(27.5)))
function State:drawParticles(which)
  local g = love.graphics
  self.particleImages = self.particleImages or {}
  local G3 = State.G5EVO3
  local k = State.PX_PER_UNIT / require("src.battle.Gen4ParticleSystem").UNITS_TO_PIXELS
  for _, sys in ipairs(self.systems) do
    local behind = G3 and sys.g5id == 1
    if (which == "behind") == (behind and true or false) then
    sys:draw(MON_X, MON_Y, function(texture, x, y, sx, sy, alpha, rotation, colour, tileS, tileT, part)
      local rec = self.art.images and self.art.images[("particle_%d"):format(texture)]
      if not (rec and rec.path) then return end
      local img = self.particleImages[rec.path]
      if img == nil then img = image(rec.path) or false; self.particleImages[rec.path] = img end
      if not img then return end
      local iw, ih = img:getDimensions()
      if G3 then -- -- g5evo3: this view's units and quad size
        x, y = MON_X + (x - MON_X) * k, MON_Y + (y - MON_Y) * k
        -- both branches below draw iw * sx pixels across (tiled or not)
        sx = 2 * State.PX_PER_UNIT * (sx or 1) / iw
        sy = 2 * State.PX_PER_UNIT * (sy or 1) / ih
      end
      local c = colour or { 255, 255, 255 }
      -- -- g5evo4: a cancel fades the particles out over CANCEL_FADE frames
      if State.G5EVO4 and self.phase == "cancel" then
        alpha = (tonumber(alpha) or 1) * math.max(0, 1 - self.t / State.CANCEL_FADE)
      end
      g.setColor(c[1] / 255, c[2] / 255, c[3] / 255, math.max(0, math.min(1, tonumber(alpha) or 1)))
      -- -- g5evo4: a directional billboard lies along its own direction from
      -- the centre (velocity, else position), its polygon offset (polygonY 1)
      -- putting one end at the particle: the rays
      if G3 and sys.g5dir and part then
        local dx, dy = tonumber(part.vx) or 0, tonumber(part.vy) or 0
        if dx * dx + dy * dy < 1e-12 then dx, dy = tonumber(part.x) or 0, tonumber(part.y) or 0 end
        if dx * dx + dy * dy > 1e-12 then
          local oy = ih * (1 + math.max(-1, math.min(1, sys.g5polyY or 0))) / 2
          g.draw(img, x, y, math.atan2(dx, dy), sx or 1, sy or 1, iw / 2, oy)
          return
        end
      end
      -- a quarter-circle texture repeated 2 x 2 with the flip bits set is a
      -- whole glow or ring (the DS texture's flipS / flipT), as Platinum's
      -- scene draws them
      tileS = math.max(1, math.floor(tonumber(tileS) or 1))
      tileT = math.max(1, math.floor(tonumber(tileT) or 1))
      if tileS > 1 or tileT > 1 then
        local bits = (self.art.textures or {})[texture + 1] or {}
        img:setWrap(bits.flipS and "mirroredrepeat" or "repeat", bits.flipT and "mirroredrepeat" or "repeat")
        local key = iw .. ":" .. ih .. ":" .. tileS .. ":" .. tileT
        self.tileQuads = self.tileQuads or {}
        local q = self.tileQuads[key]
        if not q then q = g.newQuad(0, 0, iw * tileS, ih * tileT, iw, ih); self.tileQuads[key] = q end
        g.draw(img, q, x, y, rotation or 0, (sx or 1) / tileS, (sy or 1) / tileT, iw * tileS / 2, ih * tileT / 2)
      else
        g.draw(img, x, y, rotation or 0, sx or 1, sy or 1, iw / 2, ih / 2)
      end
    end)
    end -- g5evo3: behind / in front
  end
  g.setColor(1, 1, 1, 1)
end

function State:draw()
  local g = love.graphics
  if State.G5EVO1 then self:tickAnims() end -- -- g5evo1
  g.setColor(0, 0, 0, 1)
  g.rectangle("fill", 0, 0, W, H)
  if State.G5EVO2 then
    -- -- g5evo2: the model, from the first frame to the last (a draw a frame)
    if not self.cylTicked then self.cylF = (self.cylF or 0) + 1 end
    self.cylTicked = false
    if not self:drawCylinder3D() and (self.phase == "effect" or self.phase == "settle") then self:drawCylinder() end
  elseif self.phase == "effect" or self.phase == "settle" then self:drawCylinder() end
  if State.G5EVO3 then self:drawParticles("behind") end -- -- g5evo3: the glow ball, behind the form
  self:drawMorph()
  self:drawParticles()
  -- the letterbox, over everything but the text
  local bar = self.art.letterbox or 24
  g.setColor(0, 0, 0, 1)
  g.rectangle("fill", 0, 0, W, bar)
  g.rectangle("fill", 0, H - bar, W, bar)
  g.setColor(1, 1, 1, 1)
  -- -- g5evo1: the system window (frame type 0) round the text box's lines
  if State.G5EVO1 and self.boxUp then
    local b = State.BOX
    pcall(require("src.render.Font").drawBox, b.tx, b.ty, b.tw, b.th, 1)
    g.setColor(1, 1, 1, 1)
  end
end

return State
