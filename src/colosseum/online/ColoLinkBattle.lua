-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- A COLOSSEUM LINK BATTLE IN THE GAME'S OWN 3D BATTLE SCENE (online round 3).
--
-- The story's battle/BattleApp draws a battle: the "_bf" / "_colo" stage, the
-- trainers' and POKeMON's disc models with their .pkx motions, the battle
-- camera (Cam36Battle / Cam37Battle: send-out ball sequences, attack shots,
-- the idle camera), the particles (Ps35Battle), the HP boxes / command /
-- move windows (Battle19) and the fight lines (BattleText). This module is a
-- SUBCLASS of it (method lookup falls through to BattleApp, so every story
-- round's wrapper on BattleApp applies) that plays a ColoLink battle:
--
--   * the battle object is ColoLink's (`link.b`, BattleRules on both
--     machines, same seed, the CANONICAL orientation: the inviter's side is
--     side 1 on both machines). The scene shows the local player's side near
--     the camera: on the guest's machine `self.b` is a mirror VIEW
--     ({ sides = { b.sides[2], b.sides[1] } } over b), the canonical events'
--     side numbers / "sent out" lines / end result are mirrored to match.
--   * runTurn: the command windows' choices become ColoLink actions
--     ({ slot, move, tside, tslot }, canonical sides) -> link:choose; the
--     turn's events come back when both machines resolved it (per-turn state
--     hash checked by ColoLink) and play through the scene.
--   * what a story battle does and a link battle must not: no EXP, no
--     prize money, no snag, no items / switching / CALL from the command
--     window (FIGHT only; the 4th entry asks to give up), the KO switch is
--     the rules' pick (both machines), nothing is written back to the party.
--   * the opening plays in round 38's order (the player's side first).
--
-- RECONSTRUCTED (not from the disc): the stage choice (the first battle
-- field whose stage archive is a "_colo" one), which battle model stands for
-- a player (the trainer model whose name matches the MY LOOK person's model
-- name; else the player's own), the "Waiting for ..." line, the give-up
-- confirm. No game data in this file.

local BA = require("src.colosseum.battle.BattleApp")

local LB = setmetatable({}, { __index = BA })
LB.__index = LB

LB.WAIT_END = 12 -- seconds the last line waits for the other machine's last hash

local function clean(s) return ((s or ""):gsub("\1%z", " "):gsub("\1.", ""):gsub("[%z\2-\31]", "")) end

local function loadText(f, name)
  local ok, v = pcall(f.cache.loadLua, f.cache, "data/generated/colosseum_text/" .. name .. ".lua")
  return ok and type(v) == "table" and v or nil
end

-- ---- choices from the cache (pure over the given tables) ------------------------------------

-- the stage: a battle-field row whose archive is a Colosseum stage ("_colo"),
-- the lowest such row (fields = d.b18.fields); nil when none
function LB.defaultStage(fields)
  local best
  for id, row in pairs(fields or {}) do
    local a = type(row) == "table" and row.archive
    if type(id) == "number" and type(a) == "string" and a:find("_colo", 1, true) and (not best or id < best) then best = id end
  end
  return best
end

function LB.stageOk(fields, id)
  return type(id) == "number" and fields and type(fields[id]) == "table" and type(fields[id].archive) == "string"
end

-- the battle model for a MY LOOK person: the field file "<base>_<b|c><n>"
-- -> the trainer model "pkx_<base>_a<n>" (else any "pkx_<base>_a*");
-- models = d.b18.models ({ [id] = { archive } }); nil when none matches
function LB.trainerArchive(models, fieldName)
  if type(fieldName) ~= "string" then return nil end
  local s = fieldName:lower()
  local base, n = s:match("^(.-)_[abc](%d+)$")
  base = base or s
  if not base:match("^[%w_]+$") then return nil end
  local prefix = "pkx_" .. base .. "_a"
  local any
  local ids = {}
  for id in pairs(models or {}) do if type(id) == "number" then ids[#ids + 1] = id end end
  table.sort(ids)
  for _, id in ipairs(ids) do
    local a = type(models[id]) == "table" and models[id].archive
    if type(a) == "string" and a:sub(1, #prefix) == prefix and a:sub(#prefix + 1):match("^%d+$") then
      if n and a:sub(#prefix + 1) == n then return a end
      any = any or a
    end
  end
  return any
end

-- is `a` one of the disc's trainer battle models (a peer's choice, checked)
function LB.knownModel(models, a)
  if type(a) ~= "string" or #a > 40 or not a:match("^pkx_[%w_]+$") then return false end
  for _, m in pairs(models or {}) do if type(m) == "table" and m.archive == a then return true end end
  return false
end

-- the player's own battle model (the field's party leader: trainer 1's model)
function LB.playerModel(d)
  local tr = d and d.b18 and d.b18.trainers and d.b18.trainers[1]
  local m = tr and d.b18.models and d.b18.models[tr.model]
  return m and m.archive or nil
end

-- this player's battle model from MY LOOK (ColoLook's saved row); f = the field
function LB.myModel(f, d)
  local okL, look = pcall(function() return require("src.colosseum.online.ColoLook").saved() end)
  local row = okL and look and look.c
  local okR, r = pcall(function() return row and f:character(row) end)
  local a = okR and r and LB.trainerArchive(d and d.b18 and d.b18.models, r.name)
  return a or LB.playerModel(d)
end

-- ---- the canonical events -> this machine's view ----------------------------------------------

-- mirror = the guest's machine (its own side is canonical side 2)
function LB.viewEvents(events, mirror, names)
  for _, e in ipairs(events or {}) do
    if mirror and e.side then e.side = 3 - e.side end
    if e.t == "end" and mirror and e.result then e.result = e.result == "won" and "lost" or "won" end
    if e.t == "msg" and (e.id == 30330 or e.id == 30326) and e.vars and e.vars[0x0D] then
      -- "Go! X!" for the player's side, "<trainer> sent out X!" for the other
      local mon = e.vars[0x0D]
      local mine = mon and mon.side and ((mon.side == 1) ~= (mirror == true))
      if mine then e.id, e.vars = 30330, { [0x0D] = mon }
      else e.id, e.vars = 30326, { [0x25] = names and names.foe or "", [0x0D] = mon } end
    end
  end
  return events
end

-- the view battle for this machine: canonical b, or its mirror
function LB.view(b, mirror)
  if not mirror then return b end
  return setmetatable({ sides = { b.sides[2], b.sides[1] }, mirror = true }, { __index = b })
end

-- the command windows' choices -> ColoLink actions (canonical sides)
function LB.actions(b, me, choices)
  local mine = b.sides[me]
  local out = {}
  for _, ch in ipairs(choices or {}) do
    local slot
    for i, m in ipairs(mine.active) do if m == ch.mon then slot = i end end
    if slot then
      local tside, tslot = 3 - me, 1
      local t = ch.target
      if t and t.side and b.sides[t.side] then
        tside = t.side
        for i, m in ipairs(b.sides[t.side].active) do if m == t then tslot = i end end
      end
      out[#out + 1] = { slot = slot, move = tonumber(ch.move) or 0, tside = tside, tslot = tslot, locked = ch.locked }
    end
  end
  return out
end

LB.RESULT_TEXT = {
  won = "You won the link battle!", lost = "You lost the link battle.",
  desync = "The link was lost (the two battles differ).", cancelled = "The link battle ended.",
}

-- ---- making one --------------------------------------------------------------------------------
-- link: a ColoLink in phase "battle" (link.b made); opts: { onDone(result, lb), myModel, peerModel }
function LB.new(f, link, opts)
  opts = opts or {}
  local d = BA.data(f)
  if not d then return nil, "battle data missing (re-import the disc)" end
  if not (link and link.b) then return nil, "no link battle" end
  local mirror = link.me ~= 1
  local fields = d.b18.fields
  local stage = link.rules and link.rules.stage
  if not LB.stageOk(fields, stage) then stage = LB.defaultStage(fields) end
  local self = setmetatable({ f = f, d = d, id = -1, row = { field = stage or -1 },
    opts = { autoKo = true, onDone = opts.onDone }, t = 0, queue = {}, actors = {}, phase = "intro", log = {},
    stats = { turns = 0, lines = 0, motions = 0, drawMs = 0, poseMs = 0 },
    link = link, mirror = mirror, linkMode = true }, LB)
  rawset(self, "_paid25", true) -- Prize25: a link battle pays no prize money
  self.b = LB.view(link.b, mirror)
  self.foeName = tostring(link.peerName or "?")
  self.myName = tostring(link.name or "?")
  self.foeTrainer = nil
  local tool = loadText(f, "tool_fight") or {}
  local fight = d.fight
  self.ctx = { fight = setmetatable({}, { __index = function(_, k) return fight[k] or tool[k] end }), common = d.common,
               moveName = function(id) return require("src.colosseum.battle.BattleText").moveName(d.battle.moves, d.common, id) end }
  self.models = { opts.myModel or LB.playerModel(d), opts.peerModel or LB.playerModel(d) }
  self:loadScene()
  -- what Battle19's setup gives a story battle's POKeMON (the boxes read these)
  local sum = d.summary and d.summary.species or {}
  for k = 1, 2 do
    for _, m in ipairs(self.b.sides[k].party) do
      m.disp, m.dispStatus, m.dispSet = m.hp, m.status, true
      m.gender = m.gender or (m.src and m.src.gender)
      local s = sum[m.species]
      m.growth = s and s.g or 0
    end
  end
  -- the opening (round 38's order: the player's side first)
  local me, foe = self.b.sides[1].active, self.b.sides[2].active
  self:push({ t = "msg", id = BA.TEXT.WANTS, vars = { [0x25] = self.foeName } })
  self:push({ t = "appear", side = 1 })
  self:push({ t = "msg", id = #me > 1 and BA.TEXT.GO2 or BA.TEXT.GO1, vars = { [0x15] = me[1], [0x14] = me[2], [0x0D] = me[1] } })
  self:push({ t = "appear", side = 2 })
  self:push({ t = "msg", id = #foe > 1 and BA.TEXT.SENT2 or BA.TEXT.SENT1, vars = { [0x25] = self.foeName, [0x16] = foe[1], [0x17] = foe[2] } })
  self:push({ t = "command" })
  pcall(self.warm, self)
  LB.last = self
  return self
end

-- round 4: the first frames' hitch (r3 saw 3D 77 ms on a command frame; the
-- r4 harness: ~300-400 ms on the first intro frame, ~70-125 ms on the first
-- send-out) is every model's first draw (textures to the GPU, the skin's
-- first pose): one hidden draw of the whole scene - stage, trainers and the
-- hidden POKeMON shown for it - while the battle opens, so it is paid before
-- anything moves. warm.ms = what it cost.
function LB:warm()
  if not (love and love.graphics and love.graphics.getWidth) then return end
  local t0 = love.timer.getTime()
  local hidden = {}
  for m, a in pairs(self.actors or {}) do
    if a and a.hidden then hidden[#hidden + 1] = a; a.hidden = false end
  end
  local w, h = love.graphics.getWidth(), love.graphics.getHeight()
  local ok, err = pcall(self.draw3d, self, { view = { x = 0, y = 0, w = w, h = h } })
  for _, a in ipairs(hidden) do a.hidden = true end
  self.warmed = { ms = (love.timer.getTime() - t0) * 1000, ok = ok, err = not ok and tostring(err) or nil }
end

function LB:loadScene()
  BA.loadScene(self)
  -- the two players' trainer models (the story's scene asks the battle row for them)
  self.trainers[1] = self:actorFor(self.models[1], 0, BA.TRAINER_Z, 180) or self.trainers[1]
  self.trainers[2] = self:actorFor(self.models[2], 0, -BA.TRAINER_Z, 0) or self:actorFor(LB.playerModel(self.d), 0, -BA.TRAINER_Z, 0)
  self.trainerArchive = { self.models[1], self.models[2] }
end

-- ---- the turn ----------------------------------------------------------------------------------
function LB:runTurn()
  local acts = LB.actions(self.link.b, self.link.me, self.choices)
  self.link:choose(acts)
  self.stats.turns = self.stats.turns + 1
  self.phase = "wait"
  self.cmd = nil
  self.choices = {}
  self.msg = { text = ("Waiting for %s..."):format(self.foeName), t = 99, full = true }
end

-- the link's events: a resolved turn, the end
function LB:pump()
  local link = self.link
  pcall(link.update, link)
  local ev = link:popEvent()
  local guard = 0
  while ev and guard < 32 do
    guard = guard + 1
    if ev.kind == "turn" then self:takeTurn(ev.events, ev.partial)
    elseif ev.kind == "pick" then self:push({ t = "pick7", round = ev.round }) -- round 7 (ColoGen3Battle)
    elseif ev.kind == "over" then self:linkOver(ev) end
    ev = link:popEvent()
  end
end

function LB:takeTurn(events, partial)
  LB.viewEvents(events, self.mirror, { foe = self.foeName })
  for _, e in ipairs(events or {}) do self:push(e) end
  -- (a partial turn: a replacement pick comes next, the command after it)
  if not partial and not self.link.b.over and self.link.phase == "battle" then self:push({ t = "command" }) end
  self.phase = "play"
  self.msg = nil
end

-- the link ended outside the rules' own end (a give-up, a desync, a lost link)
function LB:linkOver(ev)
  self.overEv = ev
  -- the rules ended the battle: their "end" (already queued) plays its own lines
  if self.ended or (self.link.b and self.link.b.over and (ev.result == "won" or ev.result == "lost")) then return end
  self.ended = true
  local text = ev.why or LB.RESULT_TEXT[ev.result] or LB.RESULT_TEXT.cancelled
  if ev.result == "won" then text = text .. "\n" .. LB.RESULT_TEXT.won end
  -- what is still queued is dropped (the turn that will not come)
  local keep = {}
  for _, e in ipairs(self.queue) do if e.t ~= "command" then keep[#keep + 1] = e end end
  self.queue = keep
  self.cmd = nil
  if self.phase == "command" or self.phase == "wait" then self.phase = "play" end
  self.result = ev.result == "won" and "won" or "lost"
  self:push({ t = "say", text = text })
  self:push({ t = "finish" })
end

function LB:settled()
  if self.link.phase == "over" then return true end
  self.finishWait = self.finishWait or self.t
  return self.t - self.finishWait > LB.WAIT_END
end

function LB:next()
  local head = self.queue[1]
  -- round 7: a Gen 3 link's replacement pick (the party page, Battle19's KO page)
  if head and head.t == "pick7" then
    table.remove(self.queue, 1)
    if self.link.ask then return self:openPick() end
    return
  end
  -- the last line waits for the other machine's last hash (ColoLink's end)
  if head and head.t == "finish" and not self:settled() then return end
  if head and head.t == "say" then
    table.remove(self.queue, 1)
    self.cur = head
    head.t0, head.t = self.t, "msg"
    self.msg = { text = head.text, t = 0 }
    return
  end
  -- no EXP for a link battle's faint (Battle19 gives none to a "caught" one)
  if head and head.t == "faint" then head.caught = true end
  local isEnd = head and head.t == "end"
  BA.next(self)
  if isEnd then
    self.ended = true
    for i = #self.queue, 1, -1 do
      local e = self.queue[i]
      if e.t == "msg" and e.id == BA.TEXT.WHITED then table.remove(self.queue, i)
      elseif e.t == "msg" and e.id == BA.TEXT.OUT then e.vars = { [0x13] = self.myName } end
    end
  end
end

-- ---- round 7: the replacement pick (ColoGen3Battle: link.ask / link:pick) ------------------------
function LB:openPick()
  local party = self.b.sides[1].party
  local sel = 1
  local bench = self.link.bench and self.link:bench() or {}
  if bench[1] then sel = bench[1] end
  self.pick7 = true
  self.phase = "ko19"
  self.ko = { sel = sel, purpose = "ko", stage = "party", e = { mon = party[sel] }, pick7 = true }
  self.ko.note = "Choose the POKeMON to send out."
end

function LB:closePick()
  self.pick7, self.ko = nil, nil
  if self.phase == "ko19" then self.phase = "play" end
  -- a single waits for the host's state (it says who came out); a double goes on
  if not self.link.b.double and self.link.phase == "battle" and #self.queue == 0 then
    self.phase = "wait"
    self.msg = { text = ("Waiting for %s..."):format(self.foeName), t = 99, full = true }
  end
end

function LB:pickKey(key)
  local k = self.ko
  local list = self.b.sides[1].party
  local n = #list
  if key == "up" or key == "left" or key == "w" or key == "a" then k.sel = (k.sel - 2) % n + 1; k.note = nil end
  if key == "down" or key == "right" or key == "s" or key == "d" then k.sel = k.sel % n + 1; k.note = nil end
  if key == "return" or key == "space" or key == "z" or key == "kpenter" then
    if self.link:pick(k.sel) then
      self:sound(BA.WIN.CMD, "decide")
      if not self.link.ask then self:closePick() end
    else
      k.note = "That POKeMON can't come out."
      self:sound(BA.WIN.CMD, "cancel")
    end
  end
  return true
end

-- the command window skips a POKeMON its lock holds (charge / rampage / recharge:
-- the host's engine plays it)
function LB:nextChooser()
  BA.nextChooser(self)
  local guard = 0
  while self.phase == "command" and self.cmd and self.cmd.mon and self.link.lockedMine and guard < 4 do
    guard = guard + 1
    local slot
    for i, m in ipairs(self.b.sides[1].active) do if m == self.cmd.mon then slot = i end end
    local lock = slot and self.link:lockedMine(slot)
    if not lock then break end
    self.choices[#self.choices + 1] = { kind = "fight", mon = self.cmd.mon, move = lock.slot or 1, locked = true }
    BA.nextChooser(self)
  end
end

function LB:update(dt)
  if not self.finished then self:pump() end
  -- the pick's clock ran out (ColoGen3Battle's time-out) while the page was up
  if self.pick7 and not self.link.ask then self:closePick() end
  return BA.update(self, dt)
end

-- the command window: FIGHT; the other entries are not part of a link battle,
-- the 4th asks to give up (a second A gives up)
local A = { ["return"] = true, space = true, z = true, kpenter = true }
function LB:keypressed(key)
  if self.pick7 and self.ko then return self:pickKey(key) end
  local c = self.cmd
  if self.phase == "command" and c and c.stage == "cmd" then
    if A[key] and c.sel == 4 then
      if c.giveUp then
        c.giveUp = nil
        self.link:forfeit()
        self:pump()
        return true
      end
      c.giveUp = true
      c.note = "Give up the link battle? A: give up"
      self:sound(BA.WIN.CMD, "decide")
      return true
    elseif A[key] and (c.sel == 2 or c.sel == 3) then
      c.note = "Not in a link battle: FIGHT, or the last entry to give up."
      self:sound(BA.WIN.MOVES, "cancel")
      return true
    end
    if not A[key] then c.giveUp = nil end
  end
  return BA.keypressed(self, key)
end

-- nothing goes back into the party after a link battle
function LB:writeBack() end

function LB:hudLine()
  local ok, s = pcall(BA.hudLine, self)
  local l = self.link
  return (ok and s or "link battle") .. ("  LINK %s turn %s ok %s"):format(tostring(l.phase), tostring(l.turn), tostring(l.verified or 0))
end

return LB
