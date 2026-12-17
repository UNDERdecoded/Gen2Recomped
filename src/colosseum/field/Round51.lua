-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 51'S PIECES, installed with the room's natives (FieldScripts), after round 49's (start.dol USA):
--
-- 1. A ROW SHOWN BY A SCRIPT EXISTS AT ONCE. In the game a room's characters are objects whether shown or not
--    (native 50 = 0x8018C1E8 only flips the shown flag), so the natives that follow a show in the same frame
--    (51 clip, 53 clip wait, 59 / 61 / 66 ...) reach it. The port made the row's actor only after the VM's step
--    (Field.placeNpcs on visChanged), so they found nothing: RUI'S RESCUE (M1_out fn 6: hide the bag row 0, show
--    row 1 = Rui in the bag (hizuki_b2) at the bag's spot, clip 2 once = out of the bag, 53 waits, clip 1 loops)
--    showed her already standing (user bug). Now a row shown outside the setup is placed in that step.
--
-- 2. TALKS (native 54 = 0x80189990 (s, id, message), 55 = 0x80189490 (s, id), the A-press talk 0x8012C0B4):
--    * the character's flag word (+0x24) holds the talk rule; the room's placement 0x80113248 sets it from the
--      REL row's flag byte 1: bits 6-7 = 1 -> 0x10 (LOOK: the head turns to the player while it speaks), 2 ->
--      0x20 (TURN: the body turns to face the player; the message waits for the turn), bits 4-5 = 1 -> 0x40 (turn
--      BACK at the talk's end), 0 -> 0x40 clear; natives 63 / 64 SET / CLEAR bits later (r52: round 51 had them swapped);
--    * neither bit: the speaker does not move at all (a SEATED customer keeps his pose - user bug: the port turned
--      every talked-to row and native 67 "stood" it);
--    * 55 and the end of an A-press talk (0x8012C0B4 -> 0x80189490): 0x20 + 0x40 -> back to the saved facing
--      (+0x98); 0x10 -> the head's previous look again (+0x1C -> +0x18);
--    * the A press itself turns the PLAYER to face the talked-to character (0x8012C0B4 -> 0x80187D48 = native 164),
--      not the character (the port snapped the NPC round and restored it after).
--    The player and the partner as speakers: their flag words are set by code the port does not run (none here).
--
-- 3. HEAD LOOKS (field/Look51): natives 65 / 66 / 67 / 181, the REL row's byte-0 bit 5 (look at the player from
--    the placement), the partner's follow (126: on -> Rui looks at Wes, off -> look off). Natives the port ran
--    as "stand" (65 / 67) or body turns (66 / 181) no longer move the body: 65 / 67 / 66 / 181 = 0x80188F78 /
--    0x80188AF4 / 0x80188CA0 / 0x80188FA0.
--
-- 4. Native 164 = 0x80187D48 (s, id, x, y, z, rate): the body turns to face a point (no handler in the port; the
--    A press uses the same code to turn the player toward the talked-to character).
--
-- RECONSTRUCTED: the speaker's turn speed (the port's scripted turn rate; the game's +0x44 = 1.0 rate is not
-- read), a cap of 2 s on the turn wait.
-- No game data here.

local VM = require("src.colosseum.ScriptVM")
local Look = require("src.colosseum.field.Look51")

local M = {}
M.ENABLED = true       -- talks + looks from code (off: round 50's port behaviour, 65 / 67 stand, 66 / 181 turn)
M.SHOW_NOW = true      -- a shown row placed in the same step
M.TURN_CAP = 120       -- frames the speaker's turn may hold the message
M.F_LOOK, M.F_TURN, M.F_BACK = 0x10, 0x20, 0x40
M.stats = { shownNow = 0, turns = 0, looks = 0, backs = 0, talks = 0, held = 0 }

local function num(v) return type(v) == "number" and v or 0 end
local function bit(v, b) return math.floor(num(v) / b) % 2 == 1 end
local function angDiff(a, b) return ((b - a + 180) % 360) - 180 end

-- the character flag word a REL row starts with (0x80113248): bits 4 | 8, then byte 1's look / turn / back
function M.rowWord(fl)
  fl = num(fl)
  local b1 = math.floor(fl / 65536) % 256
  local w = 4 + 8
  local t = math.floor(b1 / 64) % 4
  if t == 1 then w = w + M.F_LOOK elseif t == 2 then w = w + M.F_TURN end
  if math.floor(b1 / 16) % 4 == 1 then w = w + M.F_BACK end
  return w
end
-- byte 0 bit 5: the row looks at the player from its placement
function M.rowLooks(fl)
  return bit(math.floor(num(fl) / 16777216) % 256, 32)
end

-- the room's state (reset with each room's natives)
M.room = { words = {}, pendingLook = {}, turns = {}, init = setmetatable({}, { __mode = "k" }) }

function M.word(scripts, row)
  local w = M.room.words[row]
  if w == nil then
    local rows = scripts.rec and scripts.rec.field and scripts.rec.field.npcs or {}
    local n = rows[row]
    w = n and M.rowWord(n.fl) or (4 + 8)
    M.room.words[row] = w
  end
  return w
end

-- ---- the talk rule ---------------------------------------------------------------------------------------
local function bearing(from, to) return math.deg(math.atan2(num(to.x) - num(from.x), num(to.z) - num(from.z))) end

-- native 54's rule on the speaker before its message: returns true when the message waits for a turn
function M.speak(scripts, who, row)
  local f = scripts.f
  local p = f.player
  if not (who and p and row) then return false end
  local w = M.word(scripts, row)
  M.stats.talks = M.stats.talks + 1
  if bit(w, M.F_TURN) then
    if not who.saved51 then who.saved51 = { facing = who.facing } end -- +0x94 / +0x98
    local b = bearing(who, p)
    if math.abs(angDiff(who.facing or 0, b)) > 0.5 then
      who.turnTo = b
      M.stats.turns = M.stats.turns + 1
      return true
    end
  elseif bit(w, M.F_LOOK) then
    if not who.saved51 then who.saved51 = { look = Look.get(who), hadLook = true } end -- +0x1C <- +0x18
    Look.set(who, 1, p)
    M.stats.looks = M.stats.looks + 1
  end
  return false
end

-- native 55's / the talk end's rule
function M.endSpeak(scripts, who, row)
  if not (who and row and who.saved51) then return end
  local s = who.saved51
  who.saved51 = nil
  local w = M.word(scripts, row)
  if bit(w, M.F_TURN) and bit(w, M.F_BACK) and s.facing then
    who.turnTo = s.facing
    M.stats.backs = M.stats.backs + 1
  end
  if bit(w, M.F_LOOK) and s.hadLook then Look.put(who, s.look) end
end

-- ---- per frame (FieldCutscene.update) ---------------------------------------------------------------------
function M.tick(cut, dt)
  local f = cut.f
  -- messages held for the speaker's turn
  local keep = {}
  for _, q in ipairs(M.room.turns) do
    q.n = q.n + 1
    if q.th.state ~= "block" then -- the thread went on (a room change)
    elseif not q.who.turnTo or q.n >= M.TURN_CAP or q.vm ~= (cut.s and cut.s.vm) then
      if q.n >= M.TURN_CAP then q.who.facing, q.who.turnTo = q.who.turnTo or q.who.facing, nil end
      local r = q.o54(q.vm, q.th, q.a, q.recv)
      if r ~= VM.BLOCK and q.th.state == "block" then q.vm:resume(q.th, r or 0) end
    else
      keep[#keep + 1] = q
    end
  end
  M.room.turns = keep
  -- rows as they appear: the placement's look (byte 0 bit 5), then the looks the scripts gave before
  local p = f.player
  for _, a in ipairs(f.npcs or {}) do
    if a.row and not M.room.init[a] then
      M.room.init[a] = true
      if a.source and M.rowLooks(a.source.fl) and p and not a.look51 then Look.set(a, 1, p) end
      local pl = M.room.pendingLook[a.row]
      if pl then M.room.pendingLook[a.row] = nil; pl(a) end
    end
  end
  -- the partner's follow: on -> looks at the player (0x8012F008 / the room's follow restart), off -> look off
  local pa = f.partner
  if pa and p then
    local on = cut.follow and cut:partnerShown() and true or false
    if pa.follow51 ~= on then
      if on then if not pa.look51 or (pa.look51.mode or 0) == 0 then Look.set(pa, 1, p) end
      elseif pa.follow51 ~= nil then Look.off(pa) end
      pa.follow51 = on
    end
  end
end

-- ---- install ---------------------------------------------------------------------------------------------
function M.install(scripts, t)
  if not (scripts and t) then return end
  local f = scripts.f
  local cut = scripts.cut
  M.room = { words = {}, pendingLook = {}, turns = {}, init = setmetatable({}, { __mode = "k" }) }
  pcall(Look.install, f)
  local C = require("src.colosseum.field.FieldCutscene")
  if not C._r51 then
    C._r51 = true
    local oUpdate = C.update
    C.update = function(self, dt, ...)
      local r = oUpdate(self, dt, ...)
      if M.ENABLED then local ok, e = pcall(M.tick, self, dt); if not ok then M.lastError = e end end
      return r
    end
  end
  -- 1. a shown row exists at once
  local o50 = t[50]
  if o50 then
    t[50] = function(vm, th, a, recv)
      local r = o50(vm, th, a, recv)
      if M.SHOW_NOW and num(a[4]) ~= 0 and not scripts.inSetup and scripts.visChanged and f.coll and f.rec then
        local who = cut:who(a[2], a[3])
        if not who and not (num(a[2]) == 0 and (num(a[3]) == 100 or num(a[3]) == 101)) then
          scripts.visChanged = false
          local ok, e = pcall(f.placeNpcs, f)
          if ok then M.stats.shownNow = M.stats.shownNow + 1 else M.lastError = e end
        end
      end
      return r
    end
  end
  if not M.ENABLED then return end
  -- the flag word's bits from 63 / 64 (FieldScene8 keeps its own reading for the shown bit)
  for _, n in ipairs({ 63, 64 }) do
    local o = t[n]
    if o then t[n] = function(vm, th, a, recv)
      local _, kind, row = cut:who(a[2], a[3])
      if kind == "row" and row then
        local w, b = M.word(scripts, row), math.floor(num(a[4]))
        local out = 0
        for k = 0, 31 do
          local m = 2 ^ k
          local on = bit(w, m)
          if bit(b, m) then on = (n == (M.R52_OLD and 64 or 63)) end -- r52: 63 sets (0x8018C7C8 -> 0x8018FBBC or), 64 clears (0x8018C69C -> 0x8018FBAC andc)
          if on then out = out + m end
        end
        M.room.words[row] = out
      end
      return o(vm, th, a, recv)
    end end
  end
  -- 2. talks
  local o54 = t[54]
  if o54 then
    t[54] = function(vm, th, a, recv)
      local who, kind, row = cut:who(a[2], a[3])
      if kind == "row" and who and M.speak(scripts, who, row) then
        M.room.turns[#M.room.turns + 1] = { th = th, vm = vm, a = a, recv = recv, who = who, o54 = o54, n = 0 }
        M.stats.held = M.stats.held + 1
        return VM.block(th, "turn51")
      end
      return o54(vm, th, a, recv)
    end
  end
  local o55 = t[55]
  t[55] = function(vm, th, a, recv)
    local who, kind, row = cut:who(a[2], a[3])
    if kind == "row" then M.endSpeak(scripts, who, row) end
    return o55 and o55(vm, th, a, recv) or 0
  end
  -- 3. head looks: 65 at the player, 181 at a character, 66 at a point, 67 off (no body moves)
  local function lookOrHold(a, fn)
    local who, kind, row = cut:who(a[2], a[3])
    if who then fn(who) elseif kind == "row" and row then M.room.pendingLook[row] = fn end
  end
  t[65] = function(_, _, a) lookOrHold(a, function(w) Look.set(w, 1, f.player) end); return 0 end
  t[181] = function(_, _, a)
    local other = cut:who(a[4], a[5])
    lookOrHold(a, function(w) local o = other or cut:who(a[4], a[5]); if o and o ~= w then Look.set(w, 1, o) end end)
    return 0
  end
  t[66] = function(_, _, a) local pt = { x = num(a[4]), y = num(a[5]), z = num(a[6]) }; lookOrHold(a, function(w) Look.set(w, 2, pt) end); return 0 end
  t[67] = function(_, _, a) lookOrHold(a, function(w) Look.off(w) end); return 0 end
  -- 164 = 0x80187D48 (s, id, x, y, z, rate): the body turns to face a point (the port had no handler; the
  -- A press turns the player with it). The rate is the port's scripted turn (RECONSTRUCTED).
  t[164] = function(_, _, a)
    local pt = { x = num(a[4]), z = num(a[6]) }
    lookOrHold(a, function(w)
      local dx, dz = pt.x - num(w.x), pt.z - num(w.z)
      if dx * dx + dz * dz > 1e-4 then w.turnTo = math.deg(math.atan2(dx, dz)) end
    end)
    return 0
  end
  -- the A press (0x8012C0B4): the player turns to the character; the character's own turn is native 54's;
  -- the talk's end runs 55's rule on it
  local E = require("src.colosseum.field.FieldEvents")
  if not E._r51 then
    E._r51 = true
    local oPress = E.pressA
    E.pressA = function(self, ...)
      local sc = self.f and self.f.scripts
      local n0, fac0
      if M.ENABLED and not self.box and not self.phase and sc and sc.vm and not (sc.cut and sc.cut.locked) then
        local okN, n = pcall(self.facingNpc, self)
        if okN and n and sc:hasTalk(n) then n0, fac0 = n, n.facing end
      end
      local r = oPress(self, ...)
      if n0 and sc.talkNpc == n0 then
        n0.facing, n0.homeFacing = fac0, nil
        local p = self.f.player
        if p then p.turnTo = bearing(p, n0) end
      end
      return r
    end
  end
  local S = require("src.colosseum.field.FieldScripts")
  if not S._r51 then
    S._r51 = true
    local oEnd = S.talkEnd
    S.talkEnd = function(self, ...)
      local n = self.talkNpc
      if M.ENABLED and n and n.row and n.saved51 then M.endSpeak(self, n, n.row) end
      return oEnd(self, ...)
    end
  end
end

return M
