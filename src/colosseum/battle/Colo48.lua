-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 48: THE COLOSSEUM CHALLENGES' PRESENTATION IN BATTLE (user question: "the round 1, semi
-- finals and finals and the cameras"). Data: Round48Import (cacheVersion 59).
--
-- FROM CODE (start.dol USA, see Round48Import's header):
--   * battle start (0x801EFA08): the FIELD row's +0x10 in the music call's second slot - the
--     colosseums' crowd loop (an effect row: played as native 105 plays one, field/FieldSound15);
--   * phase 0x8020C15C, before the sides are set up and before the send-outs:
--       1. with the field row's +0x08 (the colosseum's fly-over, wzx_colo_intro_<arena>): it and
--          the battle row's +0x14 (the round's name, wzx_battle_name_01 / 02 / semi / final
--          _scenario on the story's challenge rows) start TOGETHER on the foe trainer's handler;
--          the fly-over carries its own camera animation (absolute: sequence flag 4); the step
--          waits for the fly-over, then for the round's name; A skips (fade out, both stopped,
--          fade in);
--       2. with the battle kind row's +0x17: one of the trainer-entrance sequences
--          (wzx_trainer_enter_a..e, picked at random) with the line 30317 (variable 0x22, the foe
--          trainer) shown while it plays (0x80262490 / 0x8026246C);
--       3. the battle's MUSIC (0x8020DD80): the battle row's song (+0x0C), else the field row's
--          +0x0C, then 0x80165A20 (song, 0, 0xFF).
-- RECONSTRUCTED: the line's variable 0x22 is the trainer's name alone (0x801F8000's class part is
-- not imported); the crowd loop stops and the room's last music comes back when the battle ends
-- (the game's own stop / restore is not traced); the fade on a skip is 0.5 s each way; the
-- third case of 0x8020DD80 (the trainers' own song, accessor 4) is not ported (no song then);
-- wzx_intro_zako (sequence 0x5F with the trainer's field 8 line) is not ported.
local M = { ENABLED = true }
M.ENTER_LINE = 30317
M.CAP = 15 -- seconds a part may last before it is given up (logged)
M.FADE = 0.5
M.stats = { battles = 0, intros = 0, names = 0, enters = 0, skips = 0, crowds = 0, songs = 0, gaveUp = 0, missing = 0, restores = 0, lastErr = nil }

local A = { ["return"] = true, space = true, z = true, kpenter = true }

function M.data(f)
  if not (f and f.cache) then return nil end
  if f._r48 == nil then f._r48 = require("src.colosseum.Round48Import").load(f.cache) or false end
  return f._r48 or nil
end

function M.data49(f)
  if not (f and f.cache) then return nil end
  if f._r49 == nil then f._r49 = require("src.colosseum.Round49Import").load(f.cache) or false end
  return f._r49 or nil
end

-- what the battle shows: { name = archive, intro = archive, enter = bool, crowd = id, song = id } (pure)
function M.plan(d48, row, battleId)
  if type(d48) ~= "table" or type(row) ~= "table" then return nil end
  local fr = d48.fields and d48.fields[row.field or -1] or nil
  local p = {}
  local nm = d48.battles and d48.battles[battleId]
  if nm then p.name = nm end
  if fr and fr.intro then p.intro = fr.intro end
  if fr and (fr.crowd or 0) > 0 then p.crowd = fr.crowd end
  local k = d48.kinds and d48.kinds[row.kind or -1]
  if k and k ~= 0 and d48.enter and #d48.enter > 0 then p.enter = true end
  local song = (row.raw0c or 0) > 0 and row.raw0c or (fr and (fr.song or 0) > 0 and fr.song) or nil
  p.song = song
  return p
end

-- r49 (0x8020C15C / 0x8020DD80, Round49Import): the trainer's pre-battle line over wzx_intro_zako, the trainer's own
-- entrance sequence (trainer +0x0C, else 0x5F) for the line-0x766D part, the class songs' fallback (pure)
function M.plan49(p, d49, row, fieldSong, foeTrainer, preLine)
  if type(p) ~= "table" then return p end
  if type(d49) == "table" then
    p.song = require("src.colosseum.Round49Import").songFor(row, fieldSong, d49)
    p.zako = d49.zako or nil
    if preLine and preLine > 0 and d49.zako then p.zakoLine = preLine end
    if p.enter then p.enterSeq = (foeTrainer and d49.trainerSeq and d49.trainerSeq[foeTrainer]) or d49.zako or nil end
  end
  return p
end

-- the random pick of the entrance list (0x800E0C54 mod count)
function M.pickEnter(d48, r)
  local list = d48 and d48.enter or {}
  local live = {}
  for _, a in ipairs(list) do if a then live[#live + 1] = a end end
  if #list == 0 then return nil end
  local i = math.floor((r or math.random()) * #list) + 1
  return list[math.min(i, #list)] or live[1]
end

local function seqData(self)
  local SP = require("src.colosseum.battle.fx.SeqPlayer1")
  return SP, SP.data(self.f)
end

local function startSeq(self, archive, actor)
  local SP, D = seqData(self)
  if not (archive and D and D.seqs and D.seqs[archive] and actor) then M.stats.missing = M.stats.missing + 1; return nil end
  local s = SP.new(self, archive, actor)
  if s then
    self.fx1seqs = self.fx1seqs or {}
    self.fx1seqs[#self.fx1seqs + 1] = s
  end
  -- a sequence's start places its camera shot (0x801DBCCC -> 0x801D30BC): the fly-over's animation
  local okC, Cam = pcall(require, "src.colosseum.battle.BattleCam36")
  local CD = okC and Cam.data(self.f)
  local cseq = CD and CD.seqs and CD.seqs[archive]
  if cseq and cseq.cam then
    pcall(require("src.colosseum.battle.Cam36Battle").start, self, actor, 2, cseq, "idle")
  end
  return s
end

local function alive(self, s)
  if not s then return false end
  for _, x in ipairs(self.fx1seqs or {}) do if x == s then return true end end
  return false
end

local function stop(self, s)
  if not s then return end
  local keep = {}
  for _, x in ipairs(self.fx1seqs or {}) do if x ~= s then keep[#keep + 1] = x end end
  self.fx1seqs = keep
end

local function log(self, s)
  M.stats.log = s
  local f = self.f
  if f and f.host and f.host.log then pcall(f.host.log, f.host, "[colo48] " .. s) end
end

-- ---- the camera-front cards (type-4 kind 11: the round's name, the colosseum's card) -------------
-- The sequences' only picture is a kind-11 command: a 40 x 30 card model drawn just in front of the
-- camera, filling the view (0x8013FF0C; battle/fx/Cmd4). The card has no joint animation, only a
-- material one (.cman): Cmd4 shows a clip-less card for one tick, so here the card stays while its
-- material clips play (0.5 frames a tick, models/MatAnim.RATE). RECONSTRUCTED: the card's length =
-- its longest material clip (0x801DA94C's "still playing" for a kind-11 card is not traced further).
M.CARD_FPS = 30
function M.cards(self, archive)
  local out = {}
  local okC, Cmd4 = pcall(require, "src.colosseum.battle.fx.Cmd4")
  local okD, D = false, nil
  if okC then okD, D = pcall(Cmd4.data, self.f) end
  if not okD then D = nil end
  local cmds = D and D.seqs and D.seqs[archive]
  if type(cmds) ~= "table" then return out end
  for _, c in pairs(cmds) do
    if type(c) == "table" and c.kind == 11 and c.model then
      local m = Cmd4.modelOf(self.f, c.model)
      local cm = m and m.mesh
      if cm then
        local frames = 0
        local ma = cm.matAnim
        for _, cl in pairs(ma and ma.doc and ma.doc.clips or {}) do if (cl.frames or 0) > frames then frames = cl.frames end end
        out[#out + 1] = { cm = cm, rec = c.model, t0 = self.t, frames = frames, len = math.max(0.5, frames / M.CARD_FPS) }
        M.stats.cards = (M.stats.cards or 0) + 1
      end
    end
  end
  return out
end

local function cardsLive(self)
  for _, c in ipairs(self.cards48 or {}) do if self.t - c.t0 < c.len then return true end end
  return false
end

-- r49: the cards are drawn into a canvas of their own (cleared clear, its own depth), with the graphics frame's
-- scene state set aside, then put over the view: drawn straight onto the screen they took the battle pass's state
-- (the Under's cards lost their shadow band and the round line in play, m49a); the canvas path is CmdlMesh's own
-- (flipY -1, no cull swap). Falls back to the direct draw when no canvas can be made.
M.OWN_CANVAS = true
function M.drawCards(self, L)
  local list = self.cards48
  if not (list and #list > 0 and L and L.view) then return end
  local g = love.graphics
  if M.OWN_CANVAS and g.newCanvas and not M._inOwn then
    local w, h = math.max(1, math.floor(L.view.w)), math.max(1, math.floor(L.view.h))
    local cv = M._cv
    if not cv or cv:getWidth() ~= w or cv:getHeight() ~= h then
      if cv then pcall(cv.release, cv) end
      local okC, c2 = pcall(g.newCanvas, w, h, { dpiscale = 1 })
      cv = okC and c2 or nil
      M._cv = cv
    end
    if cv then
      local Gfx = package.loaded["src.colosseum.render.gfx.Gfx"]
      local oFrame = type(Gfx) == "table" and Gfx.frame or nil
      if oFrame then Gfx.frame = nil end
      g.push("all")
      g.setCanvas({ cv, depth = true })
      g.clear(0, 0, 0, 0, true, 1)
      M._inOwn = true
      local ok, err = pcall(M.drawCards, self, { view = { x = 0, y = 0, w = w, h = h } })
      M._inOwn = false
      g.setCanvas()
      g.pop()
      if type(Gfx) == "table" and oFrame then Gfx.frame = oFrame end
      if not ok then M.stats.lastErr = tostring(err) end
      g.push("all")
      g.setBlendMode("alpha", "premultiplied")
      g.setColor(1, 1, 1, 1)
      g.draw(cv, L.view.x, L.view.y, 0, L.view.w / w, L.view.h / h)
      g.pop()
      M.stats.ownCanvas = (M.stats.ownCanvas or 0) + 1
      return
    end
  end
  local g = love.graphics
  local MM = require("src.colosseum.render.ModelMesh")
  local MA = require("src.colosseum.models.MatAnim")
  for _, c in ipairs(list) do
    local age = self.t - c.t0
    local rec = c.rec
    if age < c.len and rec.bmin and rec.bmax then
      local w, h = rec.bmax[1] - rec.bmin[1], rec.bmax[2] - rec.bmin[2]
      if w > 1e-4 and h > 1e-4 then
        local cx, cy = (rec.bmin[1] + rec.bmax[1]) / 2, (rec.bmin[2] + rec.bmax[2]) / 2
        local sx, sy = 2 / w, 2 / h
        local vp = { sx, 0, 0, -cx * sx,  0, sy, 0, -cy * sy,  0, 0, 0, -1,  0, 0, 0, 1 }
        local cv = g.getCanvas()
        local W, H = g.getDimensions()
        if cv then W, H = cv:getDimensions() end
        local tx, ty = L.view.x + L.view.w / 2, L.view.y + L.view.h / 2
        local P = { L.view.w / W, 0, 0, (tx / W) * 2 - 1,  0, L.view.h / H, 0, 1 - (ty / H) * 2,  0, 0, 1, 0,  0, 0, 0, 1 }
        g.push("all")
        g.setScissor(L.view.x, L.view.y, L.view.w, L.view.h)
        local fr = math.min(age * M.CARD_FPS, math.max(0, c.frames - 0.001))
        local ma = c.cm.matAnim
        local list
        if ma and ma.doc and ma.doc.clips then
          list = {}
          for i in pairs(ma.doc.clips) do list[#list + 1] = i; list[#list + 1] = fr end
        end
        -- as FieldActor:draw (the pose, the model's lights, no sorting); the pose's material step
        -- (MatAnim.posed) is replaced for this draw by the card's own material frame
        local oPosed = MA.posed
        MA.posed = function(cm, ...) if cm == c.cm then if list then MA.apply(cm, list) end return end return oPosed(cm, ...) end
        -- r49: the card is drawn after the battle's 3D canvas is on the screen (no canvas bound): there
        -- CmdlMesh's GX cull mapping (checked for canvases, flipY -1) culls the card's front faces - the
        -- whole card vanished (round 48's "drawn but invisible"). The game culls the card's back faces
        -- (MObj cull 2): on the screen the mapping is the other way round.
        local CMm = require("src.colosseum.render.CmdlMesh")
        local oSwap = CMm.cullSwap
        if not cv then CMm.cullSwap = not oSwap end
        local ok, err = pcall(function()
          if c.cm.skin then c.cm:setPose(false, 0) end
          if list and not c.cm.skin then MA.apply(c.cm, list) end
          return c.cm:draw(MM.mul4(P, vp), { flipY = cv and -1 or 1, texMatrix = true, lights = rec.lights, noSort = true,
            view = { 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1 } })
        end)
        MA.posed = oPosed
        CMm.cullSwap = oSwap
        if not ok then M.stats.lastErr = tostring(err) end
        g.pop()
        M.stats.cardDraws = (M.stats.cardDraws or 0) + 1
      end
    end
  end
end

-- ---- the events ------------------------------------------------------------------------------
function M.begin(self, e)
  local p = self.colo48
  local foe = self.trainers and self.trainers[2]
  if e.part == "intro" then
    e.intro = p.intro and startSeq(self, p.intro, foe)
    e.name = p.name and startSeq(self, p.name, foe)
    self.cards48 = {}
    for _, a in ipairs({ p.intro, p.name }) do
      if a then for _, c in ipairs(M.cards(self, a)) do self.cards48[#self.cards48 + 1] = c end end
    end
    if e.intro then M.stats.intros = M.stats.intros + 1 end
    if e.name then M.stats.names = M.stats.names + 1 end
    log(self, ("battle %s: fly-over %s %s, round name %s %s"):format(tostring(self.id), tostring(p.intro), tostring(e.intro ~= nil), tostring(p.name), tostring(e.name ~= nil)))
    -- r49: the random entrance pick (LOAD 0x8020C9A8) plays INSIDE the fly-over block, after the fly-over, no line
    if p.enter then e.pick = M.pickEnter(M.data(self.f), love and love.math and love.math.random() or nil) end
  elseif e.part == "zako" then
    e.seq = p.zako and startSeq(self, p.zako, foe)
    if e.seq then
      M.stats.zakos = (M.stats.zakos or 0) + 1
      self.msg = { text = self:line(p.zakoLine, { [0x59] = self.foeName, [0x25] = self.foeName }), t = 0, colo48 = true }
    end
    log(self, ("battle %s: trainer line %s over %s %s"):format(tostring(self.id), tostring(p.zakoLine), tostring(p.zako), tostring(e.seq ~= nil)))
  elseif e.part == "enter" then
    local a = p.enterSeq or (not M.data49(self.f) and M.pickEnter(M.data(self.f), love and love.math and love.math.random() or nil)) or nil
    e.seq = a and startSeq(self, a, foe)
    if e.seq then
      M.stats.enters = M.stats.enters + 1
      self.msg = { text = self:line(M.ENTER_LINE, { [0x22] = self.foeName }), t = 0, colo48 = true }
    end
    log(self, ("battle %s: trainer entrance %s %s"):format(tostring(self.id), tostring(a), tostring(e.seq ~= nil)))
  elseif e.part == "music" then
    if p.song then
      local ok = pcall(require("src.colosseum.ColosseumMusic").request, p.song, 0, 127, self.f and self.f.cache)
      if ok then M.stats.songs = M.stats.songs + 1 end
      log(self, ("battle %s: music 0x%x"):format(tostring(self.id), p.song))
    end
    e.done = true
  end
end

function M.done(self, e, dt)
  local age = self.t - (e.t0 or self.t)
  if e.part == "music" then return true end
  if e.skip and not e.skipped then
    e.skipped, e.fadeT = true, 0
    M.stats.skips = M.stats.skips + 1
    self.fade48 = { t = 0, out = true }
  end
  if e.skipped then
    -- fade out, then both stopped and the fade back in (0x801C41C8 (3) / 0x801DA9B4 / (2))
    if self.fade48 and self.fade48.out and self.fade48.t < M.FADE then return false end
    stop(self, e.intro); stop(self, e.name); stop(self, e.seq); stop(self, e.pickSeq or nil)
    self.cards48 = nil
    if self.msg and self.msg.colo48 then self.msg = nil end
    self.fade48 = { t = 0, out = false }
    return true
  end
  if age > M.CAP then
    M.stats.gaveUp = M.stats.gaveUp + 1
    log(self, "a part ran past " .. M.CAP .. " s: given up")
    stop(self, e.intro); stop(self, e.name); stop(self, e.seq)
    return true
  end
  if e.part == "intro" then
    -- the fly-over plays while its sequence, its camera animation or a card still runs
    if alive(self, e.intro) then return false end
    local cam = self.cam36
    if cam and cam.anim and cam.type == 8 and not cam.anim.done then return false end
    -- r49: then the random entrance pick (0x8020C338), then the round's name (0x8020C3B8)
    if e.pick and not e.pickSeq then
      e.pickSeq = startSeq(self, e.pick, self.trainers and self.trainers[2]) or false
      if e.pickSeq then M.stats.picks = (M.stats.picks or 0) + 1 end
      log(self, ("battle %s: entrance pick %s %s"):format(tostring(self.id), tostring(e.pick), tostring(e.pickSeq ~= false)))
    end
    if e.pickSeq and alive(self, e.pickSeq) then return false end
    if alive(self, e.name) then return false end
    if cardsLive(self) then return false end
    do
      local fr = {}
      for _, c in ipairs(self.cards48 or {}) do fr[#fr + 1] = tostring(c.frames) end
      log(self, ("battle %s: fly-over over after %.1f s; cards %d (material frames %s), card draws %d, err %s"):format(tostring(self.id), age,
        #(self.cards48 or {}), table.concat(fr, "/"), M.stats.cardDraws or 0, tostring(M.stats.lastErr)))
    end
    self.cards48 = nil
    return true
  elseif e.part == "enter" or e.part == "zako" then
    if self.msg and self.msg.colo48 then self.msg.t = (self.msg.t or 0) + (dt or 0) end -- the line types out as a message's does
    if alive(self, e.seq) then return false end
    if self.msg and self.msg.colo48 then self.msg = nil end
    return true
  end
  return true
end

-- ---- install ---------------------------------------------------------------------------------
function M.install()
  if M.installed or not M.ENABLED then return end
  local okB, BA = pcall(require, "src.colosseum.battle.BattleApp")
  if not okB then return end
  M.installed = true
  local oNew = BA.new
  BA.new = function(f, battleId, opts, ...)
    local self, err = oNew(f, battleId, opts, ...)
    if not self then return self, err end
    local ok, e2 = pcall(function()
      local p = M.plan(M.data(f), self.row, battleId)
      if not p then return end
      do -- r49: the rest of 0x8020C15C (Round49Import)
        local d49 = M.data49(f)
        local d48 = M.data(f)
        local fr = d48 and d48.fields and self.row and d48.fields[self.row.field or -1]
        local T = self.d and self.d.tables
        local tr = type(T) == "table" and T.trainers and T.trainers[self.foeTrainer or -1]
        M.plan49(p, d49, self.row, fr and fr.song, self.foeTrainer, tr and tr.t and tr.t[1])
        if p.zakoLine then
          for i = #self.queue, 1, -1 do local q = self.queue[i]; if q.t == "msg" and q.id == p.zakoLine then table.remove(self.queue, i) end end
        end
      end
      self.colo48 = p
      p.before = require("src.colosseum.ColosseumMusic").currentId -- the song playing when the battle began
      M.stats.battles = M.stats.battles + 1
      -- the crowd (battle start, before anything)
      if p.crowd then
        local Music = require("src.colosseum.ColosseumMusic")
        Music.attach(f.cache)
        local d = Music.index()
        local r = d and d.rows and d.rows[p.crowd]
        if r and r.fx then
          local Audio = require("src.colosseum.ColosseumAudio")
          pcall(Audio.play, p.crowd, f.cache)
          M.stats.crowds = M.stats.crowds + 1
        end
      end
      -- the presentation's parts in front of the opening lines
      local pre = {}
      if p.intro then pre[#pre + 1] = { t = "colo48", part = "intro" } end -- the round's name plays only with a fly-over (0x8020C278)
      if p.zakoLine then pre[#pre + 1] = { t = "colo48", part = "zako" } end -- r49: the trainer's line over 0x5F (0x8020C4A8)
      pre[#pre + 1] = { t = "colo48", part = "music" }
      if p.enter and (p.enterSeq or not M.data49(f)) then pre[#pre + 1] = { t = "colo48", part = "enter" } end -- r49: after the music (0x8020C534)
      for i = #pre, 1, -1 do table.insert(self.queue, 1, pre[i]) end
    end)
    if not ok then M.stats.lastErr = tostring(e2) end
    return self
  end
  local oNext, oDone, oKey, oUpdate, oDraw, oRelease = BA.next, BA.eventDone, BA.keypressed, BA.update, BA.draw, BA.release
  function BA:next(...)
    local r = oNext(self, ...)
    local e = self.cur
    if e and e.t == "colo48" then
      local ok, err = pcall(M.begin, self, e)
      if not ok then M.stats.lastErr = tostring(err); e.done = true end
    end
    return r
  end
  function BA:eventDone(e, dt, ...)
    if e and e.t == "colo48" then
      local ok, d = pcall(M.done, self, e, dt)
      if not ok then M.stats.lastErr = tostring(d); return true end
      return d
    end
    return oDone(self, e, dt, ...)
  end
  function BA:keypressed(key, ...)
    local e = self.cur
    if e and e.t == "colo48" and A[key] then e.skip = true; return true end
    return oKey(self, key, ...)
  end
  function BA:update(dt, ...)
    local fd = self.fade48
    if fd then fd.t = fd.t + math.min(dt or 0, 1 / 20); if not fd.out and fd.t >= M.FADE then self.fade48 = nil end end
    local r = oUpdate(self, dt, ...)
    if self.finished and self.colo48 and not self.colo48.after then
      self.colo48.after = true
      pcall(M.after, self)
    end
    return r
  end
  function BA:draw(L, ...)
    local r = oDraw(self, L, ...)
    if self.cards48 then pcall(M.drawCards, self, L) end
    local fd = self.fade48
    if fd and L and L.view then
      local a = math.min(1, fd.t / M.FADE)
      if not fd.out then a = 1 - a end
      local g = love.graphics
      g.setColor(0, 0, 0, a)
      g.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h)
      g.setColor(1, 1, 1, 1)
    end
    return r
  end
  local oHud = BA.hudLine
  if oHud then
    function BA:hudLine(...)
      local h = oHud(self, ...)
      if self.cards48 then
        h = h .. ("  cards %d draws %d err %s"):format(#self.cards48, M.stats.cardDraws or 0, tostring(M.stats.lastErr or "-"):sub(1, 60))
      end
      return h
    end
  end
  if oRelease then
    function BA:release(...)
      if self.colo48 and not self.colo48.after then self.colo48.after = true; pcall(M.after, self) end
      return oRelease(self, ...)
    end
  end
end

-- after the battle: the crowd stops, the song that played before the battle comes back (RECONSTRUCTED)
function M.after(self)
  local p = self.colo48
  if p.crowd then pcall(require("src.colosseum.ColosseumAudio").stop, p.crowd) end
  if p.song then
    local S14 = require("src.colosseum.field.FieldSound14")
    local Music = require("src.colosseum.ColosseumMusic")
    local back = p.before or S14.lastMusic
    if back and Music.currentId == p.song then
      pcall(Music.request, back, 0, 127, self.f and self.f.cache)
      M.stats.restores = M.stats.restores + 1
    end
  end
end

function M.hudLine(self)
  local p = self and self.colo48
  if not p then return nil end
  local e = self.cur
  return ("COLO48 %s %s"):format(tostring(e and e.t == "colo48" and e.part or "-"), tostring(p.name or p.intro or ""))
end

return M
