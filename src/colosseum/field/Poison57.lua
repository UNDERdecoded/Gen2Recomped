-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 57: POISON WHILE WALKING (the third unidentified party-heal caller of round 54, 0x8012AD50).
--
-- From start.dol (USA):
--   * 0x8013024C (run once at boot from 0x80005AAC) puts 0x8012AD50 into the field's step-callback slots
--     (0x80416BD0 + 0x140 + slot * 8); the heart gauge's 0x801ED3B8 sits in the same table. The step
--     dispatcher (0x8012EF14..) adds the leader's walked distance to +0x13C and, for every 7.0 units, calls
--     all eight slots - unless flag 0x8AE (2222) is set (then no slot runs).
--   * 0x8012AD50, once a step: the counter +0x180 goes up; only on the 4th step (counter back to 0) it acts.
--     For the six party slots (0x8012A5B0(0, 3, i)) holding a POKeMON (0x80123FBC) with HP (field 0x83) > 0
--     and status 3 (poison) or 4 (bad poison) (0x80121ADC): HP - 1 (0x801254B4); HP 0 -> the member goes on
--     a "fainted" list; a member still above 0 counts as standing. Any member hurt -> 0x801C409C (the
--     dark-red 0x1F0808 additive pulse over 0.5 s, sound 0x54).
--   * a non-empty list: both characters (Wes, Rui) stop (bits 0x80000008 on, 0x100 / 0x400 off, native
--     151 (.., 0)); per fainted member message 0x444E (17486, var 0x32 = its name, the window waits for
--     its close: 0x801067E8 (id, 1, 0) + 0x801065B8(1)) and its friendship event 7 (0x80122370: the
--     table 0x8035F988 row 7 = -5 / -5 / -10 by the <100 / <200 / >= 200 bands; a Shadow POKeMON's own
--     field 0xC7 instead, only at heart level >= 3).
--   * nobody standing: message 0x444F (17487), the money halved (0x8012A5B0(0, 0xC) / 2 -> 0x80129474),
--     the party healed (0x801D0AFC), every member's Hyper Mode flag (0x3E) cleared, then 0x80113FE8 -
--     the next transition goes to the restart place (native 161's pending one first, else the state words
--     5 / 7 / 8: the same place as round 22's lost-battle whiteout).
--   * the characters get 151 (.., 1), 0x700 and the 0x80000008 bits back.
-- RECONSTRUCTED: the pulse's curve (rises and falls over the 0.5 s) and that it is drawn over the field
-- (0x801C4A44's draw order not read); the stop of Wes / Rui is the open message window (the port's field
-- does not move the leader while a window is up).
--
-- No game data here.

local M = { ENABLED = true }
M.EVERY = 4                   -- the 4th step acts (+0x180)
M.NO_STEP_FLAG = 2222         -- 0x8AE: the dispatcher runs no step slot
M.MSG = { FAINTED = 0x444E, WHITEOUT = 0x444F }
M.CODE_NAME = 0x32
M.SOUND = 0x54
M.PULSE = { 0x1F / 255, 0x08 / 255, 0x08 / 255, 0.5 }
M.FRIEND_FAINT_PSN = { -5, -5, -10 } -- friendship event 7 (0x8035F988 row 7; the Gen 3 rule)
M.POISON = { psn = true, tox = true }
M.stats = { steps = 0, acts = 0, hurt = 0, fainted = 0, whiteouts = 0, pulses = 0 }

local function alive(m) return type(m) == "table" and not m.egg and (m.hp or 0) > 0 end

local function roomOf(f, rid)
  for _, rec in ipairs(f.rooms or {}) do
    if rec.field and rec.field.rid == rid and rec.name == rec.archive then return rec end
  end
  return nil
end

-- the friendship event 7 on one member (0x80122370 (mon, held effect, 7))
function M.friend(f, m)
  if m.shadow and (m.heart or 1) > 0 then
    local ok, lvl = pcall(function()
      local d = require("src.colosseum.battle.Battle20").data(f)
      local row = d and d.heart and d.heart[m.shadow]
      return row and require("src.colosseum.field.Heart44").level(m.heart or row.points * 100, row.points)
    end)
    if not (ok and lvl and lvl >= 3) then return 0 end
    local fr = m.friendship or 70
    local b = M.FRIEND_FAINT_PSN[fr < 100 and 1 or (fr < 200 and 2 or 3)]
    m.friendBonus = math.max(0, math.min(255, (m.friendBonus or 0) + b))
    return b
  end
  local okI, I = pcall(require, "src.colosseum.field.Items51")
  if okI and I.friendDelta then return I.friendDelta(m, M.FRIEND_FAINT_PSN) end
  return 0
end

-- one step's damage (pure: no field needed). party: the members; returns hurt, fainted list, standing count
function M.damage(party)
  local hurt, fainted, standing = 0, {}, 0
  for i = 1, 6 do
    local m = party and party[i]
    if alive(m) then
      if M.POISON[m.status] then
        m.hp = m.hp - 1
        hurt = hurt + 1
        if m.hp <= 0 then m.hp = 0; fainted[#fainted + 1] = m end
      end
      if (m.hp or 0) > 0 then standing = standing + 1 end
    end
  end
  return hurt, fainted, standing
end

-- the step slot (called with the heart gauge's step, every 7.0 units walked)
function M.step(f, members)
  if not M.ENABLED or not f then return end
  local flags = f.flags or (f.scripts and f.scripts.flags)
  if flags and flags.test and flags:test(M.NO_STEP_FLAG) then return end
  M.stats.steps = M.stats.steps + 1
  f.poison57n = (f.poison57n or 0) + 1
  if f.poison57n < M.EVERY then return end
  f.poison57n = 0
  M.stats.acts = M.stats.acts + 1
  local hurt, fainted, standing = M.damage(members)
  if hurt > 0 then
    M.stats.hurt = M.stats.hurt + hurt
    M.stats.pulses = M.stats.pulses + 1
    f.pulse57 = 0
    pcall(function() require("src.colosseum.ColosseumAudio").play(M.SOUND, f.cache) end)
  end
  if #fainted > 0 then M.lines(f, fainted, standing) end
end

-- the fainted members' lines, then (nobody standing) the whiteout
function M.lines(f, fainted, standing)
  local ev = f.events
  local k = 0
  local function nextLine()
    k = k + 1
    local m = fainted[k]
    if not m then
      if standing == 0 then return M.whiteout(f) end
      return
    end
    M.stats.fainted = M.stats.fainted + 1
    pcall(M.friend, f, m)
    if not ev then return nextLine() end
    ev.msgCodes = { [M.CODE_NAME] = m.name }
    if not ev:openText(M.MSG.FAINTED, nil, nextLine) then nextLine() end
  end
  nextLine()
end

function M.whiteout(f)
  local ev, scripts = f.events, f.scripts
  local function go()
    local shop = scripts and scripts.shop
    if shop and shop.st then
      shop.st.money = math.floor((shop.st.money or 0) / 2)
      for _, m in ipairs(shop.st.party or {}) do if type(m) == "table" then m.hyper = nil end end
    end
    if scripts then pcall(function() require("src.colosseum.field.Field21").heal(scripts) end) end
    local F22 = require("src.colosseum.field.Field22")
    local target = scripts and (scripts.loseTo22 or F22.restart(scripts))
    if scripts then scripts.loseTo22 = nil end
    local rec = target and roomOf(f, target.floor)
    M.stats.whiteouts = M.stats.whiteouts + 1
    M.last = { floor = target and target.floor, entry = target and target.entry, room = rec and rec.archive }
    if rec and ev and ev.startWarp then ev:startWarp({ k = "warp", to = rec.archive, e = (target.entry or 0) + 1, t = -1 }) end
  end
  if ev and ev:openText(M.MSG.WHITEOUT, nil, go) then return end
  go()
end

-- the pulse (0x801C4A44): 0.5 s, drawn additive over the field
function M.pulseAlpha(t)
  if not t or t < 0 or t >= M.PULSE[4] then return nil end
  local x = t / M.PULSE[4]
  return x < 0.5 and x * 2 or (1 - x) * 2
end

function M.install(scripts)
  local F20 = require("src.colosseum.field.Field20")
  if not F20._poison57 then
    F20._poison57 = true
    local orig = F20.step
    F20.step = function(f, members)
      local r = orig(f, members)
      pcall(M.step, f, members)
      return r
    end
  end
  local f = scripts and scripts.f
  if not f or f._poison57 then return end
  f._poison57 = true
  local cls = getmetatable(f) and getmetatable(f).__index or {}
  local upd = f.update or cls.update
  f.update = function(self, dt, ...)
    if self.pulse57 then self.pulse57 = self.pulse57 + (dt or 0); if self.pulse57 >= M.PULSE[4] then self.pulse57 = nil end end
    return upd(self, dt, ...)
  end
  local drw = f.draw or cls.draw
  f.draw = function(self, ...)
    local r = drw(self, ...)
    local a = M.pulseAlpha(self.pulse57)
    if a and love and love.graphics then
      local g = love.graphics
      local mode, amode = g.getBlendMode()
      g.push("all")
      g.origin()
      g.setBlendMode("add")
      g.setColor(M.PULSE[1] * a, M.PULSE[2] * a, M.PULSE[3] * a, 1)
      g.rectangle("fill", 0, 0, g.getWidth(), g.getHeight())
      g.pop()
      g.setBlendMode(mode, amode)
    end
    return r
  end
end

return M
