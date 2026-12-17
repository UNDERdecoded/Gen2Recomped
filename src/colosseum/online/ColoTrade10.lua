-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE TRADE IN THE GAME'S ORDER (online round 10, a user bug: "the POKeMON
-- already show as moved before the trade; the animation does not play right").
--
-- From start.dol (USA addresses for reference): the trade menu's state machine
-- (0x80031B4C, its state in r13 - 0x63F4) after both players said YES:
--   1. window 0xDE opens with TWO SUMMARY PANELS (0x8010A5BC, 0xE8 x 0x11C):
--      this player's member (party slot r13 - 0x63FC) and the partner's (slot
--      r13 - 0x6400); line 17366 "Start trading! <2> will be sent to <M>. <3>
--      will be sent to <+>." (variables set just before it: M = the partner's
--      name, 2 = my member, 3 = theirs), then line 17368 "Bye-bye, <2>!
--      Bye-bye, <3>!"; each waits for A.
--   2. the scene state (0x8002E26C): the two members are SWAPPED in memory
--      (0x8011F5FC three times through a temporary), the window closes, the
--      screen fades out, sound 0x4C8 (0x80166AB8, the field's sound table) and
--      the trade scene (0x801CB834 / 0x80176E0C) play and the menu WAITS for its
--      end (0x80176B48); no POKeMON model and no text is put in the scene by
--      this code; fade, the two panels again - now showing the SWAPPED slots.
--   3. variables again (M = partner, 2 = what is now in MY slot = the one
--      received, 3 = what is now in theirs = the one given), line 17370 "<2>
--      was traded to <+>. <3> was traded to <M>." (A); then the menu's next
--      questions.
-- The port's link swaps (and journals, crash-safe: ColoLink / ColoEscrow /
-- ColoGen3Link) as soon as both said YES; that stays. What changes here is
-- only what is SHOWN: the trade window keeps showing the parties as they were
-- before the trade until the sequence above has finished (the window's lists
-- draw from a snapshot taken while picking), and the scene is the game's
-- order: panels + start line + bye line (A each) -> the scene alone (no
-- floating picture, no text; sound 0x4C8) -> the panels swapped + the traded
-- line (A) -> the live parties. Round 4's on-scene lines and round 4's
-- summary picture sliding down the tube (both RECONSTRUCTED) are gone.
-- RECONSTRUCTED still: the panels' place and look (two summary pictures with
-- name / level, left = this player's slot), the fades' lengths (0.3 s).
-- Used for Colosseum <-> Colosseum and Colosseum <-> Gen 3 trades (both use
-- ColoLinkScreens.trade). The story has no NPC trade using this code (Duking's
-- PLUSLE is a gift, field/Gift26).

local M = {}

M.ENABLED = true
M.SOUND = 0x4C8
M.FADE = 0.3
M.LINES = { start = 17366, bye = 17368, done = 17370 }
M.stats = { sequences = 0, frozenDraws = 0, sounds = 0 }

local function now() return love.timer.getTime() end

-- the variables of each line (pure): who = { me, peer, gave, got } names
function M.vars(key, who)
  if key == "done" then return { ["M"] = who.peer, ["+"] = who.me, ["2"] = who.got, ["3"] = who.gave } end
  return { ["M"] = who.peer, ["+"] = who.me, ["2"] = who.gave, ["3"] = who.got }
end

-- the phases (pure order)
M.PHASES = { "start", "bye", "scene", "done", "finished" }

local Seq = {}
Seq.__index = Seq

function M.newSequence(co, link, scene)
  local tr = link.traded or {}
  local who = { me = tostring(link.name or "?"), peer = tostring(link.peerName or "?"),
                gave = tostring(tr.gave and tr.gave.name or "?"), got = tostring(tr.got and tr.got.name or "?") }
  local self = setmetatable({ co = co, link = link, scene = scene, who = who, phase = "start", t = now(),
                              gave = tr.gave, got = tr.got }, Seq)
  M.stats.sequences = M.stats.sequences + 1
  -- the scene's sound rendered now (its first render cost seconds on the scene's first frame, x10g)
  pcall(function() local f = co:field(); require("src.colosseum.ColosseumAudio").prewarm({ M.SOUND }, f and f.cache) end)
  return self
end

-- the scene's clock: advances by the frame's time, at most MAX_STEP a frame, so a slow
-- frame (a first-draw hitch, a busy disk) pauses the scene instead of skipping it
M.MAX_STEP = 1 / 20
function Seq:tick()
  local t = now()
  local dt = self.lastTick and (t - self.lastTick) or 0
  self.lastTick = t
  self.clock = (self.clock or 0) + math.max(0, math.min(dt, M.MAX_STEP))
  return self.clock
end

function Seq:finished() return self.phase == "finished" end

function Seq:line(key)
  local T = require("src.colosseum.online.ColoTradeScene")
  local raw = self.co.discLineRaw and self.co:discLineRaw(M.LINES[key], "p_exchange")
  local s = T.fill(raw, M.vars(key, self.who))
  if s then return s end
  local w = self.who
  if key == "start" then return ("Start trading!\n%s will be sent to %s.\n%s will be sent to %s."):format(w.gave, w.peer, w.got, w.me) end
  if key == "bye" then return ("Bye-bye, %s!\nBye-bye, %s!"):format(w.gave, w.got) end
  return ("%s was traded to %s.\n%s was traded to %s."):format(w.got, w.me, w.gave, w.peer)
end

function Seq:go(phase)
  self.phase, self.t = phase, now()
  if phase == "scene" then
    self.clock, self.lastTick = 0, nil
    local f = self.co:field()
    local okA = pcall(function() require("src.colosseum.ColosseumAudio").play(M.SOUND, f and f.cache) end)
    if okA then M.stats.sounds = M.stats.sounds + 1 end
  end
end

-- A on a line: the next phase; the scene runs on its own
function Seq:button(b)
  if b ~= "a" then return end
  if now() - self.t < 0.25 then return end
  if self.phase == "start" then self:go("bye"); self.co:sound("decide")
  elseif self.phase == "bye" then self:go("scene"); self.co:sound("decide")
  elseif self.phase == "done" then self:go("finished"); self.co:sound("decide") end
end

function Seq:update()
  if self.phase == "scene" then
    local dur = self.scene and self.scene:duration() or 2.6
    if (self.clock or 0) >= M.FADE + dur + M.FADE then self:go("done") end
  end
end

-- a summary picture (FieldSummary17), memoised per member
function Seq:picture(m, size)
  if not m then return nil end
  self.pics = self.pics or {}
  local key = tostring(m) .. ":" .. size
  if self.pics[key] ~= nil then return self.pics[key] or nil end
  local okS, S = pcall(require, "src.colosseum.field.FieldSummary17")
  local pic
  if okS then
    self.holder = self.holder or { f = self.co:field() }
    local ok, st = pcall(S.view, self.holder, m)
    if ok and st and st.model and st.cam then
      local okr, cv = pcall(S.render, st, size, size)
      pic = okr and cv or nil
    end
  end
  self.pics[key] = pic or false
  return pic
end

-- the two panels: left = this player's slot, right = the partner's
function Seq:drawPanels(ctx, left, right, t)
  local U = require("src.ui.online.colosseum.ColoUi")
  local g = love.graphics
  local pw, ph = 232, 284 -- 0xE8 x 0x11C, the game's panel size
  local y = 40
  for k, m in ipairs({ left, right }) do
    local x = k == 1 and (640 / 2 - pw - 12) or (640 / 2 + 12)
    U.window(ctx, x, y, pw, ph, t)
    local pic = self:picture(m, 256)
    if pic then
      g.setColor(1, 1, 1, 1)
      local s = (pw - 24) / pic:getWidth()
      g.draw(pic, x + 12, y + 12, 0, s, s)
    end
    U.text(ctx, U.fit(ctx, tostring(m and m.name or "?"), pw - 90), x + 16, y + ph - 44, U.WHITE)
    U.text(ctx, "Lv" .. tostring(m and m.level or "?"), x + pw - 80, y + ph - 44, U.WHITE, { align = "right", w = 64 })
  end
end

function Seq:drawLine(ctx, text, t, showA)
  local U = require("src.ui.online.colosseum.ColoUi")
  local x0, _, x1, y1 = U.space(ctx)
  local w = math.min(600, x1 - x0 - 24)
  local lines = {}
  for part in tostring(text):gmatch("[^\n]+") do for _, l in ipairs(U.wrap(ctx, part, w - 48)) do lines[#lines + 1] = l end end
  local lh = U.lineHeight(ctx) + 4
  local h = 26 + math.min(3, #lines) * lh
  local y = math.min(480, y1) - h - 14
  U.window(ctx, (640 - w) / 2, y, w, h, t)
  for i = 1, math.min(3, #lines) do U.text(ctx, lines[i], (640 - w) / 2 + 24, y + 12 + (i - 1) * lh, U.WHITE) end
  if showA then U.text(ctx, "A", (640 + w) / 2 - 36, y + h - lh, U.DIM) end
end

function Seq:draw(ctx)
  self:update()
  local t = now() - self.t
  local g = love.graphics
  if self.phase == "start" or self.phase == "bye" then
    -- the scene's model / canvas / particles made once now, off screen (not on its first frame)
    if self.scene and not self.warm then self.warm = true; pcall(M.sceneOnly, self.scene, ctx, 0, true) end
    self:drawPanels(ctx, self.gave, self.got, t)
    self:drawLine(ctx, self:line(self.phase), t, t > 0.25)
  elseif self.phase == "scene" then
    t = self:tick()
    if self.scene then M.drawScene(self.scene, ctx, math.max(0, t - M.FADE)) end
    -- the fades (in at the start, out at the end)
    local dur = self.scene and self.scene:duration() or 2.6
    local a = 0
    if t < M.FADE then a = 1 - t / M.FADE
    elseif t > M.FADE + dur then a = math.min(1, (t - M.FADE - dur) / M.FADE) end
    if a > 0 then
      local U = require("src.ui.online.colosseum.ColoUi")
      local x0, y0, x1, y1 = U.space(ctx)
      g.setColor(0, 0, 0, a)
      g.rectangle("fill", x0, y0, x1 - x0, y1 - y0)
      g.setColor(1, 1, 1, 1)
    end
  elseif self.phase == "done" or self.phase == "finished" then
    self:drawPanels(ctx, self.got, self.gave, t)
    self:drawLine(ctx, self:line("done"), t, t > 0.25)
  end
end

-- the scene alone: round 4's tube (clip + camera) and round 7's particles, nothing over it
function M.drawScene(sc, ctx, st)
  local saved = sc.pics
  local savedLine = sc.line
  sc.pics = {}                       -- no floating picture
  sc.line = function() return "" end -- no text
  local okD = pcall(M.sceneOnly, sc, ctx, st)
  sc.pics, sc.line = saved, savedLine
  return okD
end

-- the 3D part of ColoTradeScene:draw (its canvas, the clip at 60 Hz, the camera, the particles)
function M.sceneOnly(sc, ctx, st, noBlit)
  local T = require("src.colosseum.online.ColoTradeScene")
  local g = love.graphics
  local MM = require("src.colosseum.render.ModelMesh")
  local EC = require("src.colosseum.EventCamera")
  local t = math.max(0, st or 0)
  local frame = math.min(sc.frames, t * T.FPS)
  sc.frame = frame
  local v = ctx.L.view
  local cw, ch = math.max(16, math.floor(v.w)), math.max(16, math.floor(v.h))
  if not sc.canvas or sc.canvas:getWidth() ~= cw or sc.canvas:getHeight() ~= ch then
    sc.canvas = g.newCanvas(cw, ch, { dpiscale = 1 })
  end
  local ex, ey, ez, ax, ay, az, fov = EC.at(sc.cam, frame)
  local view = MM.lookAt(ex, ey, ez, ax, ay, az)
  local proj = MM.perspective(math.rad(fov), cw / ch, sc.cam.near or 0.1, 1000)
  local a = sc.actor
  a.frame = math.min(frame, (a.clip and a.clip.frames or 1) - 0.001)
  g.push("all")
  g.origin()
  g.setScissor()
  g.setCanvas({ sc.canvas, depth = true })
  g.clear(0.02, 0.03, 0.06, 1, true, 1)
  g.setColor(1, 1, 1, 1)
  local vp = MM.mul4(proj, view)
  pcall(a.draw, a, vp, view, { flipY = -1, texMatrix = true })
  if sc.ps then
    local e = sc.ps
    if e.starts < 2 and frame >= sc.frames / 2 then sc:startParticles() end
    local want = math.floor(frame)
    for _ = e.done + 1, math.min(want, e.done + 8) do pcall(e.sys.update, e.sys) end
    e.done = math.max(e.done, math.min(want, e.done + 8))
    local ui = require("src.colosseum.field.GameUi").get(sc.f)
    if ui then
      local function project(x, y, z)
        local cx = vp[1] * x + vp[2] * y + vp[3] * z + vp[4]
        local cy = vp[5] * x + vp[6] * y + vp[7] * z + vp[8]
        local w = vp[13] * x + vp[14] * y + vp[15] * z + vp[16]
        if w <= T.PS_NEAR then return nil end
        return (cx / w * 0.5 + 0.5) * cw, (0.5 + cy / w * 0.5) * ch, w
      end
      g.setDepthMode()
      pcall(require("src.colosseum.render.Ps35Draw").draw, e.sys, project, e.groups, function(file) return ui:image(file) end, {})
    end
  end
  g.setCanvas()
  g.pop()
  if noBlit then return end
  g.push("all")
  g.origin()
  g.setColor(1, 1, 1, 1)
  g.draw(sc.canvas, v.x, v.y)
  g.pop()
end

-- a shallow copy of the party as it is (the window's lists draw from it while the trade plays)
local function snap(party)
  local out = {}
  for i, m in ipairs(party or {}) do out[i] = m end
  return out
end

-- the live phases (the parties may be shown as they are)
local LIVE = { hello = true, pick = true, confirm = true }

function M.wrapWindow(win)
  if not (M.ENABLED and type(win) == "table" and win.link) or win._trade10 then return win end
  win._trade10 = true
  local link = win.link
  local oUpdate, oDraw, oButton, oRows = win.update, win.draw, win.button, win.rows
  local function shown()
    -- the snapshot from the last live frame, until the sequence finished and the window closes
    if LIVE[link.phase] then
      win.snap10 = snap(link.opts and link.opts.party and link.opts.party() or {})
      return nil
    end
    if win.seq10 and win.seq10:finished() then return nil end
    return win.snap10
  end
  local function withSnapshot(fn, ...)
    local s = shown()
    if not (s and link.opts) then return fn(...) end
    local real = link.opts.party
    link.opts.party = function() return s end
    M.stats.frozenDraws = M.stats.frozenDraws + 1
    local r = { pcall(fn, ...) }
    link.opts.party = real
    if not r[1] then error(r[2], 0) end
    return unpack(r, 2)
  end
  win.update = function(w, co, ...)
    -- the parties as they were: taken while live (before the commit swaps / removes)
    if LIVE[link.phase] then shown() end
    local r = { oUpdate(w, co, ...) }
    if w.tscene ~= nil and not w.seq10 and (link.phase == "done" or link.phase == "over") then
      w.seq10 = M.newSequence(co, link, w.tscene)
      w.tscene._seq10 = w.seq10
    end
    -- no disc scene: the sequence still runs (panels / lines), the scene part is the fade only
    if not w.seq10 and w.scene and not w.tscene and (link.phase == "done" or link.phase == "over") and link.traded then
      w.seq10 = M.newSequence(co, link, nil)
    end
    return unpack(r)
  end
  win.draw = function(w, co, ctx, ...)
    if w.seq10 and (link.phase == "done" or (link.phase == "over" and link.result == "traded")) then
      local ok = pcall(w.seq10.draw, w.seq10, ctx)
      if ok then return end
    end
    return withSnapshot(oDraw, w, co, ctx, ...)
  end
  win.button = function(w, co, b, ...)
    if w.seq10 and not w.seq10:finished() and (link.phase == "done" or (link.phase == "over" and link.result == "traded")) then
      w.seq10:button(b)
      return
    end
    if w.seq10 and w.seq10:finished() and link.phase == "over" and link.result == "traded" and (b == "a" or b == "b") then
      -- the host's link ended on its own (c_fin): the window closes on A like the guest's
      co:closeLink(w)
      return
    end
    return oButton(w, co, b, ...)
  end
  if oRows then win.rows = function(...) return withSnapshot(oRows, ...) end end
  -- the round-4 scene object answers "finished" from the sequence (the window's own close test)
  return win
end

function M.install()
  local okS, LS = pcall(require, "src.ui.online.colosseum.ColoLinkScreens")
  if not (okS and type(LS) == "table" and type(LS.trade) == "function") or LS._trade10 then return false end
  local orig = LS.trade
  LS._trade10 = orig
  LS.trade = function(link, ...)
    local win = orig(link, ...)
    local ok, w = pcall(M.wrapWindow, win)
    return ok and w or win
  end
  -- ColoTradeScene: the sequence decides when the window may close
  local okT, T = pcall(require, "src.colosseum.online.ColoTradeScene")
  if okT and type(T) == "table" and not T._trade10 then
    local oFin = T.finished
    T._trade10 = oFin
    T.finished = function(self, ...)
      if self._seq10 then return self._seq10:finished() end
      return oFin(self, ...)
    end
  end
  return true
end

return M
