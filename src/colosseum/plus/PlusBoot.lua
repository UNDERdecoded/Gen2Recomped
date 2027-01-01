-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ BOOT: the one seam in the runtime.
--
-- ColosseumRuntime.boot calls M.preBoot(host) ("-- plus" line) BEFORE the
-- field opens. With no launch request from the COLOSSEUM+ button it returns
-- at once and changes nothing (vanilla Colosseum). With one it:
--   1. points the port's save files at the chosen slot (PlusSave.activate);
--      a NEW GAME slot is empty, so the field starts a new game exactly as the
--      vanilla NEW GAME does; CONTINUE finds that slot's files;
--   2. opens the + state (flags / vars / quests) and the content (validated;
--      hot-reloaded in development);
--   3. wraps the host's update / draw / input for the + layer (PlusField and
--      the room editor) and its quit (save, then vanilla paths back).

local Mode = require("src.colosseum.plus.PlusMode")
local Save = require("src.colosseum.plus.PlusSave")
local Content = require("src.colosseum.plus.PlusContent")
local Script = require("src.colosseum.plus.PlusScript")

local M = {}
M.stats = { boots = 0 }
M.active = nil -- the running session (tests / harnesses read it)

local S = {}
S.__index = S
M.Session = S

function S:toast(text, secs)
  text = require("src.colosseum.PlayerName").fix(text) -- myname1
  self.toastText, self.toastT = tostring(text), secs or 3
  pcall(function() require("src.core.Logger").info("colosseum+ %s", tostring(text)) end)
end

-- req = { slot, newGame }; opts = { fs, contentOpts } (tests)
function M.newSession(host, req, opts)
  opts = opts or {}
  local self = setmetatable({ host = host, slot = req.slot, newGame = req.newGame, time = 0 }, S)
  local dir = Mode.slotDir(req.slot)
  if req.newGame and not opts.keepFiles then Mode.clearSlot(req.slot) end
  self.store = Save.open(Mode.statePath(req.slot), opts.io)
  if req.newGame then self.store.doc.start = req.start or "normal"; self.store.dirty = true end
  self.editorOn = Mode.editorEnabled()
  local copts = opts.contentOpts or {}
  if self.editorOn and copts.devDir == nil then copts.devDir = Mode.DEV_DIR .. "/overlays" end
  self.watcher = Content.watcher(copts, function() if self.field then self.field.dirty = true end; self:toast("COLOSSEUM+ data reloaded", 2) end)
  local c = self.watcher.content
  do local okU, CS = pcall(require, "src.colosseum.plus.ux.ContentSafety"); if okU then pcall(CS.report, self, c) elseif #c.errors > 0 then self:toast(("COLOSSEUM+ data: %d error(s): %s"):format(#c.errors, c.errors[1]), 8) end end -- plusux1: content errors logged; their toast only in the developer view (plus/ux/ContentSafety)
  self.field = require("src.colosseum.plus.PlusField").new(self)
  self.runner = Script.newRunner(c, self.store, self.field:hostApi())
  if not req.newGame then pcall(function() require("src.colosseum.plus.SaveSplit1").onBoot(self.store, c.quests, dir) end) end -- cpsplit1: an old split save (+ quest ahead of the game save) rolled back on CONTINUE (plus/SaveSplit1)
  pcall(function() require("src.colosseum.plus.ux.ContentSafety").install(self) end) -- plusux1: missing talk scripts / trainers -> a logged warning + a fallback line; error toasts dev-only
  if self.editorOn then self.editor = require("src.colosseum.plus.PlusEditor").new(self) end
  -- round 2: the P*DA's JOURNAL entry, the + save rules, the NEW GAME start option
  pcall(function() require("src.colosseum.plus.PlusJournal").installRows() end)
  self.startOpt = req.start
  -- round 8 (user feedback): the game's title / top menu first, a "+" beside the logo (plus/PlusFront)
  do local okF, PF = pcall(require, "src.colosseum.plus.PlusFront"); if okF then self.front = PF.wants(req); pcall(PF.install, self) end end
  pcall(function() require("src.colosseum.plus.prologue.Prologue").install(self, req) end) -- plus17: the PROLOGUE P1 (opt-in start "prologue"; plus/prologue)
  pcall(function() require("src.colosseum.plus.intro.CpIntro").install(self, req) end) -- cpintro1: the opening cinematic THE AERIE (before the prologue / the opening movie; plus/intro, docs/colosseum/CPLUS_INTRO.md)
  pcall(function() require("src.colosseum.plus.intro.CpCredits").install(self, req) end) -- cpcred1: E13/E14 before the credits (lines: plus/intro/CpcLore) + the post-credits montage after the disc's ending credits
  self.saveRules = require("src.colosseum.plus.PlusSaveRules").new(self)
  -- round 3: + mails on the P*DA, quest markers on the world map, where the + people are
  pcall(function() require("src.colosseum.plus.PlusMail").install() end)
  pcall(function() require("src.colosseum.plus.PlusMap").install() end)
  -- round 8: badge obedience in battle (D-G4; does nothing outside a live + session)
  pcall(function() require("src.colosseum.plus.PlusObey").install() end)
  pcall(function() require("src.colosseum.plus.XpRate1").install() end) -- cpxp1: OPTIONS EXP RATE - NORMAL (new) / FAST (old) (plus/XpRate1)
  -- round 8 (user feedback): field moves from the POKeMON menu (hm/HmPartyMenu; nothing outside a + run)
  pcall(function() require("src.colosseum.plus.hm.HmPartyMenu").install() end)
  -- round 8 (user feedback): HM01..HM08 as items in the bag's TMs pocket (hm/HmItems)
  pcall(function() require("src.colosseum.plus.hm.HmItems").install() end)
  pcall(function() require("src.colosseum.plus.items.PlusItems").install(self) end) -- items: + rows (LINK CORD, rods), REPELs / flutes / ESCAPE ROPE, fishing, + evolutions, placement (plus/items)
  pcall(function() require("src.colosseum.plus.bag.BagUpgrade").install(self) end) -- cpbag1: pocket sizes in a + run (the disc's, full = to the PC) + the BAG UPGRADES crafted at a WORKBENCH (plus/bag)
  pcall(function() require("src.colosseum.plus.outpost.OutpostGoods1").install(self) end) -- ocraft1: the SUPPLIES tab - bag items, TMs and our KEY ITEMS made at a WORKBENCH (after BagUpgrade: it asks its pocket sizes; outpost/OutpostGoods1)
  pcall(function() require("src.colosseum.plus.weather.Weather").install(self) end) -- weather: wind-blown sand, dust bunnies, area sandstorms (plus/weather)
  pcall(function() require("src.colosseum.plus.desert.DesertStorm").install(self) end) -- desert: the deep desert's storm wall, the DUST GOGGLES (plus/desert)
  pcall(function() require("src.colosseum.plus.ice.IceRegion").install(self) end) -- ice: THE NORTHREACH - the road north from Agate, snow, ice, blizzards, aurora (plus/ice)
  pcall(function() require("src.colosseum.plus.weather.Weather2").install(self) end) -- weather2: EXTREME HEAT (mirage), RAIN, HAILSTORM zones carried into battle (plus/weather/Weather2)
  pcall(function() require("src.colosseum.plus.lights.NightLights").install(self) end) -- lights1: windows, lamps, lanterns, fires, neon, screens give light at night (plus/lights)
  pcall(function() require("src.colosseum.plus.daynight.DayNight").install(self) end) -- daynight1: day / night life - schedules, night people, Cipher raids, roaming Shadows (plus/daynight)
  pcall(function() require("src.colosseum.plus.light.LightField").install(self) end) -- light1: Glow, LIGHT / RADIANT POKeMON, Light moves + Burst, the ritual (plus/light)
  pcall(function() require("src.colosseum.plus.modelsplus.MpInstall2").install() end) -- modelsplus2: the rebuilt gym / HM pieces + road gate / cave mouths / barricade / prologue stairwell (plus/modelsplus)
  pcall(function() require("src.colosseum.plus.modelsplus.MpInstall3").install() end) -- modelsplus3: the rebuilt puzzle kinds + BuildKit fences / LegendLife birds + flags (plus/modelsplus)
  pcall(function() require("src.colosseum.plus.modelsplus.MpInstall4").install() end) -- modelsplus4: the rebuilt blob / bridge / ramp puzzle kinds, climb face, lift, belt, vent (plus/modelsplus)
  pcall(function() require("src.colosseum.plus.fx.FlameFx").install() end) -- flamefx1: flames from MOLTRES's head generators (plus/fx/FlameFx)
  pcall(function() require("src.colosseum.plus.fx.FieldFx").install() end) -- cpfxp1: our field effects' painter (smash, push, flash, smoke, puzzles, landing dust, splashes)
  pcall(function() require("src.colosseum.plus.summon.SummonField").install(self) end) -- summon1: THE SUMMONING SIGNAL - tomes, the signal (an outpost buildable), summon battles, special eggs (plus/summon)
  pcall(function() require("src.colosseum.plus.enemycamp.EnemyCamp").install(self) end) -- camp1: the enemy camps' trainer levels follow the party (plus/enemycamp)
  if req.newGame then
    local okT, line = pcall(function() return Content.text(c, "plus", "first_notice", "en") end)
    if okT and type(line) == "string" then self.firstNotice = line end
  end
  -- last: from here on the port's save files are this slot's
  if not opts.noRedirect then Save.activate(dir) end
  return self
end

function S:update(dt)
  self.time = self.time + dt
  self.store.doc.time = (self.store.doc.time or 0) + dt
  if self.editorOn and not (self.editor and self.editor.active) then
    local ok, changed = pcall(self.watcher.poll, self.watcher, dt)
    if ok and changed then self.runner.content = self.watcher.content end
  end
  if self.editor and self.editor.active then
    self.editor:update(dt)
    self.field.editing = true -- the overlays follow the edits; triggers / doors / scripts wait
    self.field:update(dt)
    return
  end
  self.field.editing = false
  local f = self.field:field()
  if f then
    pcall(require("src.colosseum.plus.PlusJournal").attach, self, f)
    if self.startOpt and not self.startDone then
      local okS, errS = pcall(require("src.colosseum.plus.PlusStart").apply, self, f, self.startOpt)
      if not okS then self.startDone = true; self:toast("COLOSSEUM+ start: " .. tostring(errS), 8) end
    end
  end
  pcall(function() require("src.colosseum.plus.assets.GlbStore4").tick(self, f) end) -- hitch1: our own models converted in the background, once (assets/GlbStore4)
  self.runner:update(dt)
  do local PR = package.loaded["src.colosseum.plus.prologue.Prologue"]; if PR then pcall(PR.tick, self, f, dt) end end -- plus17: the prologue's first scene, card and hand-off to the opening
  self.field:update(dt)
  if self._afterScript and self.runner and not self.runner:busy() and f and not f.battle then local s = self._afterScript; self._afterScript = nil; pcall(self.runner.start, self.runner, s, { interactive = true }) end -- pitegg1
  pcall(function() require("src.colosseum.plus.ux.InputWatch1").tick(self, f, dt) end) -- cpflow1: input locked with nothing running -> logged (+ a dev-view toast), plus/ux/InputWatch1
  pcall(function() require("src.colosseum.plus.ux.QuestMarkers").tick(self, f, dt) end) -- plusux1: side-quest markers (plus/ux/QuestMarkers)
  do local okQB, eQB = pcall(function() require("src.colosseum.plus.ux.QuestBeacon").tick(self, f, dt) end); if not okQB then self.beaconError = tostring(eQB) end end -- qmark1: the tracked quest's waypoint (plus/ux/QuestBeacon)
  -- round 4: the open-road test patch (a + room with `road =`: road/RoadPatch swaps terrain, collision, sky, the bike)
  do local okR, eR = pcall(require("src.colosseum.plus.road.RoadPatch").tick, self, f, dt); if not okR then self.roadError = tostring(eR) end end
  -- round 7: original-geometry rooms (`ground =`, hm/HmGround: gym halls, the HM test canyon / cave)
  do local okG, eG = pcall(require("src.colosseum.plus.hm.HmGround").tick, self, f, dt); if not okG then self.groundError = tostring(eG) end end
  do local okD, eD = pcall(require("src.colosseum.plus.daycare.DayCarePlus").tick, self, f, dt); if not okD then self.daycareError = tostring(eD) end end -- dex2: the Agate Day-Care (steps, eggs, hatch, yard)
  pcall(require("src.colosseum.plus.items.PlusItems").tick, self, f, dt) -- items: late wraps (gifts, marts, finds, steps)
  do local okL, eL = pcall(require("src.colosseum.plus.light.LightField").tick, self, f, dt); if not okL then self.lightError = tostring(eL) end end -- light1: Glow sources, tiers, seals (plus/light)
  pcall(function() require("src.colosseum.plus.scene.SceneCam").tick(self, f, dt) end) -- scenes1: the scene camera stepped in every room, START-skip, first-entry road tours (plus/scene)
  do local okW, eW = pcall(function() require("src.colosseum.plus.wild.WildField").tick(self, f, dt) end); if not okW then self.wildError = tostring(eW) end end -- wildmon1: POKeMON in the field - wild ones to battle, claimed ones to talk to (plus/wild)
  pcall(function() require("src.colosseum.plus.desert.SandDrift1").tick(self, f, dt) end) -- sanddig1: diggable sand drifts (mounds, colliders, the dig) (plus/desert/SandDrift1)
  do local okO, eO = pcall(function() require("src.colosseum.plus.outpost.Outpost").tick(self, f, dt) end); if not okO then self.outpostError = tostring(eO) end end -- build1: ORRE OUTPOSTS - gathering, bases, machines, POKeMON work, power (plus/outpost)
  do local okJ, eJ = pcall(function() require("src.colosseum.plus.jump.WesJump").tick(self, f, dt) end); if not okJ then self.jumpError = tostring(eJ) end end -- jump1: WES's JUMP (TRAIL BOOTS), the road jump blocks, the companions' hops (plus/jump)
  do local okRS, eRS = pcall(function() require("src.colosseum.plus.shoes.RunShoes").tick(self, f, dt) end); if not okRS then self.shoesError = tostring(eRS) end end -- shoes1: the RUNNING SHOES (hold B) and how Wes gets them
  do local okEC, eEC = pcall(function() require("src.colosseum.plus.enemycamp.EnemyCamp").tick(self, f, dt) end); if not okEC then self.campError = tostring(eEC) end end -- camp1: the enemy camps on the roads - structures, cage, captive, the lookout's alarm, reveal, FLY once cleared (plus/enemycamp)
  do local okHF, eHF = pcall(function() require("src.colosseum.plus.finds.FindSparkle").tick(self, f, dt) end); if not okHF then self.findFxError = tostring(eHF) end end -- hidfx1: every hidden find shows the disc's ground sparkle (kirari); one A rule for them (plus/finds/FindSparkle)
  -- round 9: the + moves' rows in this field's battle data (ROCK CLIMB / DEFOG, 16.6; + runs only)
  if f and not (f._battle18 and f._battle18.battle and f._battle18.battle.moves and f._battle18.battle.moves._plusMoves) then
    pcall(require("src.colosseum.plus.PlusMoves").install, f, self.watcher.content)
  end
  -- round 3: + mails arrive at rest; the NEW GAME's notice once the field is up
  if f and self.field:idle(f) then
    pcall(require("src.colosseum.plus.PlusMail").update, self, f, dt)
    -- pt_h1: never in the prologue (Wes has no P*DA in Snagem's hideout; the notice speaks of Phenac) - held for the story;
    -- and only on a field still on screen (the theft's hand-off frame swaps in the opening movie: no toast over the movie)
    if self.firstNotice and not (f.events and f.events.phase) and self.prologue ~= true and self.field:field() == f then self:toast(self.firstNotice, 8); self.firstNotice = nil end
  end
  self.saveRules:update(dt, f)
  if self.toastT then self.toastT = self.toastT - dt; if self.toastT <= 0 then self.toastT, self.toastText = nil, nil end end
end

function S:draw()
  self.field:draw()
  do local QB = package.loaded["src.colosseum.plus.ux.QuestBeacon"]; if QB then pcall(QB.draw, self) end end -- qmark1: the tracked quest's waypoint over the finished field frame (through walls / ground)
  do
    local f = self.field:field()
    if f then pcall(require("src.colosseum.plus.PlusJournal").draw, self, f, f:layout()) end
  end
  do local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]; local f = self.field:field(); if RP and RP.state and f and RP.state.f == f then pcall(RP.drawHud, RP.state, f) end end -- round 4
  do local RG = package.loaded["src.colosseum.plus.road.RoadGate"]; if RG and RG.handoff then pcall(RG.draw, self.field:field()) end end -- round 6: road -> town dissolve
  do local WF = package.loaded["src.colosseum.plus.wild.WildField"]; if WF and WF.draw then pcall(WF.draw) end end -- wildmon3: the battle flash, sleeping field POKeMON's "Z" (plus/wild)
  do local OP = package.loaded["src.colosseum.plus.outpost.Outpost"]; if OP then pcall(OP.draw, self) end end -- build1: the outpost HUD, menu, placement (plus/outpost)
  do local WJ = package.loaded["src.colosseum.plus.jump.WesJump"]; if WJ then pcall(WJ.draw, self) end end -- jump1: the landing dust, the touch JUMP button, the prompt (plus/jump)
  do local DC = package.loaded["src.colosseum.plus.daycare.DayCarePlus"]; if DC and DC.scene then pcall(DC.draw, self) end end -- dex2: the hatch scene
  do local LF = package.loaded["src.colosseum.plus.light.LightField"]; if LF and LF.scene then pcall(LF.draw, self) end end -- light1: the tier-up bloom
  do local PR = package.loaded["src.colosseum.plus.prologue.Prologue"]; if PR and PR.cardState then pcall(PR.draw, self) end end -- plus17: the prologue's chapter card
  if self.editor then self.editor:draw() end
  if self.toastText then
    local g = love.graphics
    local w, h = g.getDimensions()
    local f = g.getFont()
    local tw = math.min(w - 40, f:getWidth(self.toastText) + 24)
    g.setColor(0, 0, 0, 0.75)
    g.rectangle("fill", (w - tw) / 2, h - 90, tw, f:getHeight() * 2 + 12, 6, 6)
    g.setColor(1, 0.85, 0.4, 1)
    g.printf(self.toastText, (w - tw) / 2 + 12, h - 84, tw - 24, "center")
    g.setColor(1, 1, 1, 1)
  end
end

-- input: true = taken by the + layer
function S:keypressed(key)
do local PP = package.loaded["src.colosseum.plus.ui.PlusPanels"]; if PP and PP.keypressed(key) then return true end end -- legends31: an open + panel (research board, raid den) takes the keys
  do local SC = package.loaded["src.colosseum.plus.scene.SceneCam"]; if SC and SC.keypressed(key) then return true end end -- scenes1: START during a scene (held = skip)
  do local DC = package.loaded["src.colosseum.plus.daycare.DayCarePlus"]; if DC and DC.scene and DC.keypressed(key) then return true end end -- dex2: the hatch scene takes the keys
  do local OP = package.loaded["src.colosseum.plus.outpost.Outpost"]; if OP then local okO, used = pcall(OP.keypressed, self, key); if okO and used then return true end end end -- build1: the outpost menu / placement keys (plus/outpost)
  do local WJ = package.loaded["src.colosseum.plus.jump.WesJump"]; if WJ then local okJ, used = pcall(WJ.keypressed, self, key); if okJ and used then return true end end end -- jump1: J = JUMP (plus/jump)
  if self.editor and self.editor:keypressed(key) then return true end
  return self.field:keypressed(key)
end
function S:gamepadpressed(b)
do local PP = package.loaded["src.colosseum.plus.ui.PlusPanels"]; if PP and PP.gamepadpressed(b) then return true end end -- legends31: an open + panel takes the buttons
  do local SC = package.loaded["src.colosseum.plus.scene.SceneCam"]; if SC and SC.gamepadpressed(b) then return true end end -- scenes1: START during a scene (held = skip)
  do local DC = package.loaded["src.colosseum.plus.daycare.DayCarePlus"]; if DC and DC.scene and DC.gamepadpressed(b) then return true end end -- dex2
  do local OP = package.loaded["src.colosseum.plus.outpost.Outpost"]; if OP then local okO, used = pcall(OP.gamepadpressed, self, b); if okO and used then return true end end end -- build1: the outpost menu / placement buttons (plus/outpost)
  do local WJ = package.loaded["src.colosseum.plus.jump.WesJump"]; if WJ then local okJ, used = pcall(WJ.gamepadpressed, self, b); if okJ and used then return true end end end -- jump1: LB = JUMP (plus/jump)
  if self.editor and self.editor:gamepadpressed(b) then return true end
  return self.field:gamepadpressed(b)
end
function S:touchpressed(id, x, y)
do local PP = package.loaded["src.colosseum.plus.ui.PlusPanels"]; if PP and PP.touchpressed(id, x, y) then return true end end -- legends31: an open + panel takes the taps
  do local OP = package.loaded["src.colosseum.plus.outpost.Outpost"]; if OP then local okO, used = pcall(OP.touchpressed, self, id, x, y); if okO and used then return true end end end -- build1: the outpost chip / menu / placement buttons (plus/outpost)
  do local WJ = package.loaded["src.colosseum.plus.jump.WesJump"]; if WJ then local okJ, used = pcall(WJ.touchpressed, self, id, x, y); if okJ and used then return true end end end -- jump1: the touch JUMP button (plus/jump)
  if self.editor and self.editor:touchpressed(id, x, y) then return true end
  return self.field:touchpressed(x, y)
end

function S:quit()
  pcall(function() self.saveRules:quit() end)
  do local G4 = package.loaded["src.colosseum.plus.assets.GlbStore4"]; if G4 then pcall(G4.stop) end end -- hitch1: the converting worker ends with the session
  Save.deactivate()
  if M.active == self then M.active = nil end
  pcall(function() require("src.colosseum.QuitMem1").release(self.host, self) end) -- cpqmem1: the + modules' M.session / install-time refs to this session let go
end

-- ---- the seam ------------------------------------------------------------------------
function M.preBoot(host)
  local req = Mode.take()
  if not req then return nil end
  M.stats.boots = M.stats.boots + 1
  local okS, session = pcall(M.newSession, host, req)
  if not okS then
    -- never fall back to a vanilla boot (it would write the vanilla save): the
    -- runtime shows this on its error screen instead of opening the field
    Save.deactivate()
    local why = tostring(session)
    if host.extra then host.extra.module = { isReady = function() return true end,
      newGame = function() error("HEART OF ORRE could not start: " .. why, 0) end } end -- cprename1
    return nil
  end
  M.active = session
  host.plus = session
  local function wrap(name, fn)
    local orig = host[name]
    host[name] = function(h, ...) return fn(orig, h, ...) end
  end
  wrap("update", function(orig, h, dt)
    if h.plus and h.plus.editor and h.plus.editor.active then
      pcall(h.plus.update, h.plus, dt)
      -- the field still animates but does not move the player
      return orig(h, dt)
    end
    local r = orig(h, dt)
    if h.plus and not h.error then
      local ok, err = pcall(h.plus.update, h.plus, dt)
      if not ok then h.plus:toast("HEART OF ORRE error: " .. tostring(err), 8) end -- cprename1
    end
    return r
  end)
  wrap("draw", function(orig, h)
    local r = orig(h)
    if h.plus and not h.error then pcall(h.plus.draw, h.plus) end
    return r
  end)
  wrap("keypressed", function(orig, h, key, ...)
    if h.plus and not h.error then
      local ok, used = pcall(h.plus.keypressed, h.plus, key)
      if ok and used then return end
    end
    return orig(h, key, ...)
  end)
  wrap("gamepadpressed", function(orig, h, j, b, ...)
    if h.plus and not h.error then
      local ok, used = pcall(h.plus.gamepadpressed, h.plus, b)
      if ok and used then return end
    end
    return orig(h, j, b, ...)
  end)
  wrap("touchpressed", function(orig, h, id, x, y, ...)
    if h.plus and not h.error then
      local ok, used = pcall(h.plus.touchpressed, h.plus, id, x, y)
      if ok and used then return end
    end
    return orig(h, id, x, y, ...)
  end)
  for _, name in ipairs({ "touchmoved", "touchreleased", "wheelmoved", "keyreleased" }) do
    wrap(name, function(orig, h, ...)
      local ed = h.plus and h.plus.editor
      if ed and ed.active and ed[name] then
        local ok, used = pcall(ed[name], ed, ...)
        if ok and used then return end
      end
      return orig(h, ...)
    end)
  end
  wrap("quit", function(orig, h, ...)
    local plus = h.plus
    if plus and not h.quitting then
      -- the field's own quit saves (and flushes the queued writer) while the
      -- slot paths are still on; then the vanilla paths come back. (round 2: the
      -- session is held in a local - the field's quit can come back here)
      h.plus = nil
      local g = h.game
      h.game = nil
      if g and g.quit then pcall(g.quit, g) end
      pcall(plus.quit, plus)
    end
    return orig(h, ...)
  end)
  return session
end

return M
