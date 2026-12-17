-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 20 ON TOP OF ROUNDS 18 / 19 (battle/BattleApp + battle/Battle19):
-- installed once by BattleApp (its last lines). New code only; the older
-- methods are wrapped.
--
-- FROM THE DISC (Battle20Import, cacheVersion 19) AND start.dol's CODE:
--   * the trainers' POKeMON carry their rows' IVs / EVs (0 / 0 on the early
--     story trainers: round 18 gave them IV 15) and natures; IVs 0xFF (Shadow
--     rows) are drawn 0..31 per stat at the battle's start; the player's
--     POKeMON use their nature (the summary's) in battle too
--   * SHADOW POKeMON (both sides; 0x8011F260): slot 1 shows SHADOW RUSH (move
--     356), slots 2 / 3 / 4 show "????" (357, unusable) until heart level 2 /
--     4 / 5; a foe's gauge is full (level 0: SHADOW RUSH only)
--   * THE HEART GAUGE: points x 100 (0x8011FCA4), the HP box's heart strip is
--     counter / max wide (0x80012758); a change per action from the heart
--     tables x the nature's pair (0x8011F910): 0 when it is sent into a battle
--     (once a battle: 0x8022E6F0), 2 when a CALL brings it out of Hyper Mode
--     (0x80212D6C), 1 every 256 steps in the party (field/Field20)
--   * HYPER MODE (the player's Shadow POKeMON): using SHADOW RUSH, it enters
--     Hyper Mode when rand % 100 < the nature's chance for its heart level
--     (0x8022EDEC, 0x8011F6D8; line 30491); in Hyper Mode an order that is
--     not SHADOW RUSH becomes one of eight outcomes by the nature's chances,
--     in the code's order (0x8022A6C8: lines 30476, 30477, 30478, 30479,
--     30480, 30481 / 30482, 30483, 30484); CALL ends it (30471)
--   * the catch rate is the Shadow table's first byte (the ball code reads it
--     for a Shadow target: 0x80213FD4) - round 19's reading, now verified
-- RECONSTRUCTED: SHADOW RUSH's damage (its row's power and recoil effect;
-- type byte 0 is taken as typeless: x1 on every POKeMON, no STAB), what the
-- eight Hyper Mode outcomes do beyond their lines ("selfishly used" a random
-- usable move, "attacked itself" 40-power typeless, "returned to its BALL"
-- shown as line 30484 since no switch is made, the rest nothing), a
-- Shadow POKeMON's EXP kept back (not shown, stored on the member), the
-- forget-a-move menu's layout (a list on the field's window art; the lines
-- 30009 / 30010 / 30012 are the disc's).
--
-- SMALL FIXES: a move whose only foe already fainted this turn is skipped
-- silently (round 18 said "But it failed!"); the gender mark never runs into
-- the box's "Lv" (Battle19's name branch).

local R = require("src.colosseum.battle.BattleRules")
local B20 = require("src.colosseum.Battle20Import")

local M = {}
M.TEXT = { HYPER_ENTER = 30491, HYPER_IS = 30492, CAME_TO = 30471, DELETE = 30009, FORGOT = 30010, NOT_LEARN = 30012,
  LEARNED = 30006, HYPER = { 30476, 30477, 30478, 30479, 30480, 30482, 30484, 30484 } }
M.SHADOW_TYPE = -1 -- SHADOW RUSH's damage type here (typeless: RECONSTRUCTED)
M.BLINK = 0.36     -- a hit's blink, seconds (RECONSTRUCTED)
M.counts = { hyper = 0, hyperActs = 0, heartChanges = 0, forgets = 0, shadowRush = 0, skipped = 0 }

local WHITE, GOLD, GREY, SHADOW = { 1, 1, 1, 1 }, { 1, 0.86, 0.35, 1 }, { 0.55, 0.55, 0.55, 1 }, { 0, 0, 0, 0.6 }
local A = { ["return"] = true, space = true, z = true, kpenter = true }
local Bk = { escape = true, backspace = true, x = true }

-- ---- data ------------------------------------------------------------------------------------
function M.data(f)
  if f._battle20 ~= nil then return f._battle20 or nil end
  local ok, v = pcall(f.cache.loadLua, f.cache, B20.PATH)
  f._battle20 = ok and type(v) == "table" and v or false
  return f._battle20 or nil
end

-- ---- pure rules (tested headless) --------------------------------------------------------------
-- Gen 3 stats with IVs / EVs: (2B + IV + EV/4) L / 100 + 5, HP + L + 10; nature as BattleRules
local NATURE_ORDER = { "atk", "def", "spe", "spa", "spd" }
local IV_ORDER = { "hp", "atk", "def", "spa", "spd", "spe" } -- the rows' order (HP Atk Def SpA SpD Spe)
local BASE_ORDER = { hp = 1, atk = 2, def = 3, spa = 4, spd = 5, spe = 6 }
function M.statsFor(base, level, nature, iv, ev)
  local st = {}
  for i, k in ipairs(IV_ORDER) do
    local b = base[BASE_ORDER[k]] or 50
    local v = (iv and iv[i]) or 15
    local e = math.floor(((ev and ev[i]) or 0) / 4)
    local core = math.floor((2 * b + v + e) * level / 100)
    st[k] = k == "hp" and core + level + 10 or core + 5
  end
  if nature and nature >= 0 and nature < 25 then
    local up, down = NATURE_ORDER[math.floor(nature / 5) + 1], NATURE_ORDER[nature % 5 + 1]
    if up ~= down then st[up] = math.floor(st[up] * 11 / 10); st[down] = math.floor(st[down] * 9 / 10) end
  end
  return st
end

-- the IVs a row gives: 0xFF -> drawn 0..31 with rand(n)
function M.rowIvs(iv, rand)
  local out = {}
  for i = 1, 6 do
    local v = iv and iv[i] or 15
    if v == 0xFF then v = rand(32) end
    out[i] = v
  end
  return out
end

-- the moves a Shadow POKeMON shows for its heart level: { ids }, real list kept
function M.shadowMoves(real, level)
  local out = {}
  for k = 1, 4 do
    local shown = B20.shownMove(k, level)
    if shown then out[k] = shown elseif real[k] then out[k] = real[k] end
  end
  return out
end

-- Hyper Mode: does it enter (r = 0..99)?; which outcome (1..8) for r by the nature's chances
function M.enters(nat, level, r)
  local c = nat and nat.enter and nat.enter[level] or 0
  return r < c
end
function M.outcome(nat, r)
  local acc = 0
  for i = 1, 7 do
    acc = acc + ((nat and nat.hyper and nat.hyper[i]) or 0)
    if r < acc then return i end
  end
  return 8
end

-- ---- the battle's POKeMON ---------------------------------------------------------------------------
local function moveSlots(self, ids, keep)
  local out = {}
  for i, id in ipairs(ids) do
    local row = self.b.data.moves[id]
    if row then
      local old = keep and keep[i]
      local pp = (old and old.id == id) and old.pp or row.pp
      out[#out + 1] = { id = id, pp = id == B20.HIDDEN_MOVE and 0 or pp, max = row.pp, hidden = id == B20.HIDDEN_MOVE or nil }
    end
  end
  return out
end

function M.heartLevel(m)
  if not m.heartPts then return 0 end
  return B20.level(m.heartCounter, m.heartPts)
end

-- a Shadow POKeMON's shown moves from its real ones and its heart level
function M.applyShadowMoves(self, m)
  if not (m.shadowId and m.realMoves) then return end
  m.moves = moveSlots(self, M.shadowMoves(m.realMoves, M.heartLevel(m)), m.moves)
end

function M.heartChange(self, m, action)
  local d = M.data(self.f)
  if not (d and m.heartPts and m.side == 1) then return end
  local before = m.heartCounter
  m.heartCounter = B20.change(d, m.heartCounter, m.nature or 0, action)
  if m.heartCounter ~= before then M.counts.heartChanges = M.counts.heartChanges + 1 end
end

function M.setup(self)
  local d20 = M.data(self.f)
  local d = self.d
  self.b.data.moves = setmetatable({}, { __index = d.battle.moves })
  for id, row in pairs(d20 and d20.moves or {}) do
    local r = {}
    for k, v in pairs(row) do r[k] = v end
    if id == B20.SHADOW_RUSH then r.type = M.SHADOW_TYPE end
    self.b.data.moves[id] = r
    d.battle.moves[id] = d.battle.moves[id] or r -- the menus and the lines look moves up here
  end
  -- the foes: the rows' IVs / EVs / natures
  local T = d.tables
  local bt = T and T.battles and T.battles[self.id]
  local rows = {}
  if bt then
    for k = 2, #bt.sides do
      local tr = bt.sides[k] and bt.sides[k] > 0 and T.trainers[bt.sides[k]]
      if tr then
        for j = 0, 5 do if T.mons[tr.first + j] then rows[#rows + 1] = tr.first + j end end
      end
    end
  end
  for i, m in ipairs(self.b.sides[2].party) do
    local x = d20 and rows[i] and d20.mons[rows[i]]
    local src = m.src or {}
    m.nature = src.nature
    if x and src.base then
      m.ivs, m.evs = M.rowIvs(x.iv, self.b.rand), x.ev
      m.stats = M.statsFor(src.base, m.level, src.nature, m.ivs, m.evs)
      m.max, m.hp = m.stats.hp, m.stats.hp
      m.disp = m.hp
      m.item = x.item
    end
    if m.shadowId and d20 and d20.heart[m.shadowId] then
      m.heartPts = d20.heart[m.shadowId].points
      m.heartCounter = m.heartPts * 100
      m.realMoves = {}
      for _, s in ipairs(m.moves) do m.realMoves[#m.realMoves + 1] = s.id end
      M.applyShadowMoves(self, m)
    end
  end
  -- the player's: nature (the summary's), Shadow members' gauge + shown moves
  for _, m in ipairs(self.b.sides[1].party) do
    local mem = m.src and m.src.member
    if mem then
      local nat = mem.nature or (mem.pid and mem.pid % 25)
      if nat and m.src.base then
        m.nature, m.src.nature = nat, nat
        local st = R.stats(m.src.base, m.level, nat)
        st.hp = m.max
        m.stats = st
      end
      if m.shadowId and d20 and d20.heart[m.shadowId] then
        m.heartPts = d20.heart[m.shadowId].points
        m.heartCounter = mem.heart or m.heartPts * 100
        m.realMoves = {}
        for _, id in ipairs(mem.moves or {}) do m.realMoves[#m.realMoves + 1] = id end
        M.applyShadowMoves(self, m)
        m.hyper = mem.hyper or nil
      end
    end
  end
  -- sent into the battle: action 0, once a battle
  for _, m in ipairs(self.b.sides[1].active) do M.sentOut(self, m) end
end

function M.sentOut(self, m)
  if not (m and m.heartPts) or m.sent20 then return end
  m.sent20 = true
  M.heartChange(self, m, 0)
end

-- ---- the turn: Hyper Mode, SHADOW RUSH, fainted targets ------------------------------------------
local function foesAlive(b, m)
  for _, x in ipairs(b.sides[R.foe(m.side)].active) do if R.alive(x) then return true end end
  return false
end

function M.wrapRules()
  if R._r20 then return end
  R._r20 = true
  local oAct = R.act
  function R.act(b, a, ev, say)
    local m = a.mon
    local mv = a.mv or {}
    local t = mv.target or 0
    local needsFoe = t ~= R.TARGET.SELF
    -- round 20: the only foe fell earlier this turn: nothing happens (no "But it failed!")
    if needsFoe and (mv.power or 0) > 0 and not foesAlive(b, m) then M.counts.skipped = M.counts.skipped + 1; return end
    local slot = m.moves[a.move]
    local isRush = slot and slot.id == B20.SHADOW_RUSH
    if m.hyper and not isRush and b.hyper20 then
      return M.hyperTurn(b, a, ev, say, oAct)
    end
    local n0 = #ev
    oAct(b, a, ev, say)
    if isRush then
      M.counts.shadowRush = M.counts.shadowRush + 1
      -- entering Hyper Mode (the player's Shadow POKeMON that used SHADOW RUSH)
      local h = b.hyper20
      if h and m.side == 1 and m.heartPts and not m.hyper and m.status ~= "slp" and R.alive(m) then
        local used = false
        for i = n0 + 1, #ev do if ev[i].t == "motion" and ev[i].mon == m and ev[i].motion == "attack" then used = true end end
        if used and M.enters(h.nature(m), M.heartLevel(m), b.rand(100)) then
          m.hyper = true
          M.counts.hyper = M.counts.hyper + 1
          ev[#ev + 1] = { t = "hyper20", mon = m, on = true }
          ev[#ev + 1] = { t = "msg", id = M.TEXT.HYPER_ENTER, vars = { [0x0F] = m } }
        end
      end
    end
  end
end

-- one Hyper Mode turn for an order that is not SHADOW RUSH (0x8022A6C8's eight outcomes)
function M.hyperTurn(b, a, ev, say, oAct)
  local m = a.mon
  local h = b.hyper20
  M.counts.hyperActs = M.counts.hyperActs + 1
  local k = M.outcome(h.nature(m), b.rand(100))
  if k == 1 then
    -- "selfishly used <move> without orders": a random usable move
    local can = {}
    for i, s in ipairs(m.moves) do if s.pp > 0 then can[#can + 1] = i end end
    if #can == 0 then say(M.TEXT.HYPER[5], { [0x0F] = m }); return end
    local i = can[b.rand(#can) + 1]
    local mv = b.data.moves[m.moves[i].id]
    say(M.TEXT.HYPER[1], { [0x0F] = m, [0x28] = { move = m.moves[i].id } })
    local tgt
    for _, x in ipairs(b.sides[R.foe(m.side)].active) do if R.alive(x) then tgt = x; if b.rand(2) == 0 then break end end end
    local hy = m.hyper
    m.hyper = nil -- the move itself runs normally
    oAct(b, { mon = m, move = i, target = tgt, mv = mv }, ev, say)
    m.hyper = hy
  elseif k == 4 then
    say(M.TEXT.HYPER[4], { [0x0F] = m })
    local d = R.damage(b, m, m, { power = 40, type = M.SHADOW_TYPE, acc = 0 }, { roll = 100 })
    ev[#ev + 1] = { t = "motion", mon = m, motion = "damage" }
    R.hurt(b, m, d, ev)
  else
    say(M.TEXT.HYPER[k], { [0x0F] = m, [0x13] = "WES" })
  end
end

-- ---- CALL ------------------------------------------------------------------------------------------
function M.doCall(self, ch, ev, orig)
  local m = ch.mon
  if m and m.hyper then
    ev[#ev + 1] = { t = "msg", id = require("src.colosseum.battle.Battle19").TEXT.CALLED, vars = { [0x13] = "WES", [0x0F] = m } }
    m.hyper = nil
    ev[#ev + 1] = { t = "hyper20", mon = m, on = false }
    ev[#ev + 1] = { t = "msg", id = M.TEXT.CAME_TO, vars = { [0x0F] = m } }
    M.heartChange(self, m, 2)
    return
  end
  return orig(self, ch, ev)
end

-- ---- the forget-a-move menu -----------------------------------------------------------------------
function M.levelUpWrap(orig)
  return function(self, m, lv)
    local out = orig(self, m, lv)
    local B19 = require("src.colosseum.battle.Battle19")
    for i = #out, 1, -1 do
      local e = out[i]
      if e.t == "msg" and e.id == B19.TEXT.NOT_LEARN and not m.heartPts and not self.opts.noForget20 then
        out[i] = { t = "forget20", mon = m, move = e.vars[0x0E].move }
      end
    end
    return out
  end
end

function M.startForget(self, e)
  self.phase = "forget20"
  self.forget = { e = e, stage = "ask", sel = 1 }
  self.msg = { text = self:line(M.TEXT.DELETE, { [0x0D] = e.mon, [0x0E] = { move = e.move } }), t = 99, full = true }
end

local function front(self, list)
  for i = #list, 1, -1 do table.insert(self.queue, 1, list[i]) end
end

function M.forgetKey(self, key)
  local fg = self.forget
  local e = fg.e
  local up, down = key == "up" or key == "w", key == "down" or key == "s"
  local function done(list)
    self.forget = nil
    self.phase = "play"
    e.done = true
    front(self, list)
  end
  if fg.stage == "ask" then
    if up or down then fg.sel = 3 - fg.sel; self:sound(self.WIN.CMD, "move") end
    if Bk[key] or (A[key] and fg.sel == 2) then
      self:sound(self.WIN.CMD, "cancel")
      return done({ { t = "msg", id = M.TEXT.NOT_LEARN, vars = { [0x0D] = e.mon, [0x0E] = { move = e.move } } } })
    end
    if A[key] then self:sound(self.WIN.CMD, "decide"); fg.stage, fg.sel = "pick", 1 end
    return true
  end
  local n = #e.mon.moves + 1
  if up then fg.sel = (fg.sel - 2) % n + 1; self:sound(self.WIN.CMD, "move") end
  if down then fg.sel = fg.sel % n + 1; self:sound(self.WIN.CMD, "move") end
  if Bk[key] then fg.stage, fg.sel = "ask", 1; self:sound(self.WIN.CMD, "cancel"); return true end
  if A[key] then
    self:sound(self.WIN.CMD, "decide")
    if fg.sel == n then
      return done({ { t = "msg", id = M.TEXT.NOT_LEARN, vars = { [0x0D] = e.mon, [0x0E] = { move = e.move } } } })
    end
    local old = e.mon.moves[fg.sel]
    local row = self.d.battle.moves[e.move]
    e.mon.moves[fg.sel] = { id = e.move, pp = row and row.pp or 1, max = row and row.pp or 1 }
    M.counts.forgets = M.counts.forgets + 1
    return done({ { t = "msg", id = M.TEXT.FORGOT, vars = { [0x0D] = e.mon, [0x0E] = { move = old.id } } },
      { t = "msg", id = M.TEXT.LEARNED, vars = { [0x0D] = e.mon, [0x0E] = { move = e.move } } } })
  end
  return true
end

function M.drawForget(self, ui)
  local fg = self.forget
  if not fg then return end
  local K = require("src.colosseum.field.FieldSkin")
  local function moveName(id) return self.ctx.moveName(id) end
  if fg.stage == "ask" then
    local x, y, w, h = 470, 270, 130, 84
    if not K.window(ui, x, y, w, h) then
      love.graphics.setColor(0.02, 0.05, 0.12, 0.85); love.graphics.rectangle("fill", x, y, w, h, 8, 8); love.graphics.setColor(1, 1, 1, 1)
    end
    local cm = self.d.common
    local yes = cm and cm[1004] -- not looked up: plain words below
    for i, s in ipairs({ "YES", "NO" }) do
      ui:text(1, s, x + 34, y + 14 + (i - 1) * 30, { color = i == fg.sel and GOLD or WHITE, shadow = SHADOW })
      if i == fg.sel then ui:text(1, ">", x + 14, y + 14 + (i - 1) * 30, { color = GOLD, shadow = SHADOW }) end
    end
    return
  end
  local mon = fg.e.mon
  local x, y, w = 330, 70, 270
  local n = #mon.moves + 1
  local h = 24 + n * 32
  if not K.window(ui, x, y, w, h) then
    love.graphics.setColor(0.02, 0.05, 0.12, 0.85); love.graphics.rectangle("fill", x, y, w, h, 8, 8); love.graphics.setColor(1, 1, 1, 1)
  end
  for i = 1, n do
    local id = i < n and mon.moves[i].id or fg.e.move
    local yy = y + 12 + (i - 1) * 32 + (i == n and 6 or 0)
    local c = i == fg.sel and GOLD or (i == n and GREY or WHITE)
    ui:text(1, moveName(id), x + 36, yy, { color = c, shadow = SHADOW })
    local row = self.d.battle.moves[id]
    if row then ui:text(1, ("PP %d"):format(row.pp or 0), x + 180, yy, { color = c, shadow = SHADOW, scale = 0.8 }) end
    if i == fg.sel then ui:text(1, ">", x + 14, yy, { color = GOLD, shadow = SHADOW }) end
  end
end

-- ---- install ------------------------------------------------------------------------------------
function M.install(BA)
  if BA._r20 then return end
  BA._r20 = true
  M.wrapRules()
  local B19 = require("src.colosseum.battle.Battle19")
  local oNew, oNext, oKey, oDone, oWriteBack, oDraw = BA.new, BA.next, BA.keypressed, BA.eventDone, BA.writeBack, BA.draw
  B19.levelUp = M.levelUpWrap(B19.levelUp)
  local oCall = B19.doCall
  B19.doCall = function(self, ch, ev) return M.doCall(self, ch, ev, oCall) end
  local oExp = B19.expEvents
  B19.expEvents = function(self, foe)
    local out = {}
    for _, e in ipairs(oExp(self, foe)) do
      -- a Shadow POKeMON's EXP is kept back (RECONSTRUCTED: stored on the member, not shown)
      if e.mon and e.mon.heartPts then
        local mem = e.mon.src and e.mon.src.member
        if mem then mem.storedExp = (mem.storedExp or 0) + (e.amount or 0) end
      else out[#out + 1] = e end
    end
    return out
  end
  local oSnag = B19.snagged
  B19.snagged = function(self, m, item)
    oSnag(self, m, item)
    local mem = self.snaggedList and self.snaggedList[#self.snaggedList]
    if mem and m.realMoves then
      mem.moves = {}
      for _, id in ipairs(m.realMoves) do mem.moves[#mem.moves + 1] = id end
      mem.heart = m.heartCounter
      mem.nature = m.nature
      mem.ivs, mem.evs = m.ivs, m.evs
    end
  end

  function BA.new(f, battleId, opts)
    local self, err = oNew(f, battleId, opts)
    if not self then return self, err end
    local ok, e2 = pcall(M.setup, self)
    if not ok then print("battle20 setup: " .. tostring(e2)) end
    local d20 = M.data(f)
    self.b.hyper20 = d20 and { nature = function(m) return d20.natures and d20.natures[m.nature or 0] end } or nil
    return self
  end

  function BA:next()
    oNext(self)
    local e = self.cur
    if not e then return end
    if e.t == "forget20" then M.startForget(self, e)
    elseif e.t == "hyper20" then e.done = true
    elseif e.t == "switch" and e.side == 1 and e.mon then M.sentOut(self, e.mon)
    end
    -- the trainer's throw when its POKeMON come out (the trainer .pkx's motion row 1: RECONSTRUCTED pick,
    -- the row whose timing words mark a release); a hit blinks the POKeMON (RECONSTRUCTED: the move
    -- effects' .wzx scenes are not decoded)
    if e.t == "appear" or (e.t == "switch" and e.out and not R.alive(e.out)) then
      local tr = self.trainers and self.trainers[e.side]
      if tr then self:play(tr, "throw"); M.counts.throws = (M.counts.throws or 0) + 1 end
    elseif e.t == "motion" and e.motion == "damage" then
      local a = self.actors[e.mon]
      if a then a.blink20 = self.t end
    end
  end

  local oUpdate = BA.update
  function BA:update(dt)
    oUpdate(self, dt)
    for _, a in pairs(self.actors) do
      if a and a.blink20 then
        local age = self.t - a.blink20
        if age > M.BLINK then a.blink20, a.fade = nil, 1
        else a.fade = (math.floor(age * 20) % 2 == 0) and 0.2 or 1 end
      end
    end
  end

  function BA:eventDone(e, dt)
    if self.phase == "forget20" then return false end
    return oDone(self, e, dt)
  end

  function BA:keypressed(key)
    if self.phase == "forget20" and self.forget then return M.forgetKey(self, key) end
    return oKey(self, key)
  end

  function BA:draw(L)
    oDraw(self, L)
    if self.phase == "forget20" and self.forget then
      local ui = require("src.colosseum.field.GameUi").get(self.f)
      if ui then ui:begin(L); pcall(M.drawForget, self, ui); ui:finish() end
    end
  end

  function BA:writeBack()
    oWriteBack(self)
    for _, m in ipairs(self.b.sides[1].party) do
      local mem = m.src and m.src.member
      if mem then
        if m.realMoves then
          -- the shown list (SHADOW RUSH / ????) never replaces the real moves
          mem.moves = {}
          for _, id in ipairs(m.realMoves) do mem.moves[#mem.moves + 1] = id end
        end
        if m.heartPts then mem.heart = m.heartCounter end
        mem.hyper = nil -- RECONSTRUCTED: Hyper Mode ends with the battle
        if m.nature and not mem.nature then mem.nature = m.nature end
      end
    end
  end
end

return M
