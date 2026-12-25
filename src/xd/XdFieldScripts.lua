-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE ROOM SCRIPTS RUN IN THE FIELD (round 3).
--
-- Takes the place of the Colosseum field's FieldScripts on an XD cache
-- (field/Field.lua, `-- xd3`), with the same face (loadRoom / afterLoad /
-- update / busy / hasTalk / talkTo / runFunction / visible / hudLine and a
-- `cut` scene object: the Colosseum FieldCutscene, used for its actor walks,
-- turns, clips, the script camera and the fade - none of its natives).
-- The VM is XdScriptVM on the room's TCOD (the cache keeps it as read:
-- rec.xd.file); the game state is XdState (flags, values, the name).
--
-- What runs (start.dol's floor load / loop, docs/xd/FORMATS.md "Room scripts"):
--   * preprocess when the floor loads (who stands where, facing where);
--   * postprocess when the floor is left;
--   * hero_main as a thread for as long as the room is up: the room's loop
--     (it waits a frame with 0.18 each turn) and its scenes;
--   * a character's talk function when A is pressed at it (the REL row's
--     0x0100xxxx = FTBL row xxxx, the character as its argument);
--   * a room function an interaction row names (walk-on planes).
-- ARGUMENT ORDER: the scripts push a call's arguments last-to-first; the
-- natives read the first argument at +8 (start.dol 0x801C4278: 35.29 reads
-- x at +8, y at +0x10, z at +0x18; 0x801BE870: the camera's x at +8), so
-- A(n, 1) below = the value pushed last = the first argument.
-- The natives (class.function; meanings from start.dol's handlers where
-- noted, the rest from the scripts' use - RECONSTRUCTED where marked):
--   0.18 (frames) wait          0.129 / 0.130 (id) flag on / off
--   0.131 (id, v) set a value   0.132 / 0.133 (id) a flag / a value
--   35.16 (on) shown            35.17 (clip, ?, loop) a clip (0x8029DA58;
--                               the clip names: FORMATS.md "Motions")
--   35.20 (?) wait for the clip (RECONSTRUCTED)
--   35.21 (msg, k) a message that keeps the box (no end call 0x80298224)
--   35.22 () the kept box closed
--   35.25 (x1, z1, x2, z2) in that rectangle (0x802A4678: min / max per axis)
--   35.29 (x, y, z) / 35.30 (v) placed     35.31 (rx, ry, rz) turned (degrees)
--   35.36 (mode, x, y, z) / 35.37 (mode, v) walk there (mode 2+: run, RECONSTRUCTED)
--   35.38 (char, dist, mode) walk to a character (RECONSTRUCTED)
--   35.39 (k) wait for the walk / turn       35.47 (deg) turn to
--   35.49 (char, speed) turn to face         35.73 (mode, msg [, x]) a message
--     box: the mode switch 0x8040C080 (0x801C4B24): 1 plain, 2 / 7 / 10 with
--     talk clips, 8 + YES / NO (0x801172AC: the pick, 0 = YES), 16 a narration
--     box (round 4; round 3 read it as a menu), the rest a message with extras
--   33.23 (x, y, z) the camera's eye / 33.25 (rx, ry, rz) its rotation, radians
--   (0x80197F5C / 0x80196D70 -> 0x800EC76C)   33.48 the script camera on
--   33.36 (mode, x, y, z, t) / 33.38 (mode, rx, ry, rz, t) the eye / rotation move
--   33.40 (k) wait for the camera       33.46 the field camera back
--   38.18 () the previous floor         38.49 (room, entry, a, b) the floor change
--   38.24 (room, door row, mode) the door control (round 5; round 4 read a floor change)
--   39.17 (fn, ...) a room function as a thread (RECONSTRUCTED)
--   39.21 (s) wait s seconds (0x801C7E98; RECONSTRUCTED as a wait)
--   40.28 (code, v) a message value (\1M = code 0x4D)
--   41.16 (kind, t) a fade (3 = to black, 2 = back)   41.17 (k) wait for it
--   42.16 / 42.17 a battle (not ported: counted as won)  42.18 () its result (2)
--   43.18 / 43.19 the player's control off / on   43.17 the loop's poll
--   47.* sound, 58.* windows: kept as a log
-- Everything else returns 0 (logged once).

local VM = require("src.xd.XdScriptVM")
local C = require("src.xd.XdScriptCode")
local St = require("src.xd.XdState")
local T = C.T

local XS = {}
XS.__index = XS

XS.HZ = 60
XS.PLAYER_INDEX = 0x64
XS.SETUP, XS.LEAVE, XS.MAIN = "preprocess", "postprocess", "hero_main"
XS.ROOM_SCRIPT = 0x0100
XS.LOG_MAX = 400
XS.WAIT_CAP = 20 -- seconds: a wait that never ends gives up (logged)
XS.WAIT_CAPS = { battle = 3600, message = 3600, menu = 3600 } -- xd4: the player's own pace
XS.BATTLE_WON = 2
XS.CODE_M = 0x4D

local function num(v) if v and type(v.v) == "number" then return v.v end return 0 end
local function A(n, k) return num(n.top(k)) end

function XS.new(field)
  local self = setmetatable({ f = field, acc = 0, logLines = {}, vis = nil, frame = 0, saveT = 0 }, XS)
  self.state = St.get()
  -- the Colosseum scene object for walks / turns / clips / camera / fade
  self.flags = { test = function() return false end, count = function() return 0 end, storyPoint = function() return 0 end }
  field.partnerOn = false -- XD has no partner who follows
  self.cut = require("src.colosseum.field.FieldCutscene").new(self)
  field.names = { player = St.playerName(self.state, field.cache), partner = "?", fromDisc = true }
  self.codes = {}
  self.stats = { talks = 0, messages = 0, choices = 0, floors = 0, battles = 0 }
  return self
end

function XS:log(line)
  local nat = line:match("native (%d+%.%d+) not modelled")
  if nat then
    self.seenUnknown = self.seenUnknown or {}
    if self.seenUnknown[nat] then return end
    self.seenUnknown[nat] = true
  end
  if #self.logLines >= XS.LOG_MAX then table.remove(self.logLines, 1) end
  self.logLines[#self.logLines + 1] = line
  local h = self.f.host
  if h and h.log then pcall(h.log, h, "[xd] " .. line) end
end

-- ---- characters ---------------------------------------------------------------------------
-- a character value -> actor (or nil), kind, REL row (1-based)
function XS:actorOf(v)
  if not v or v.t ~= T.CHARACTER or type(v.v) ~= "number" then return nil end
  local k, row = v.v, nil
  if k < 0 then row = -k
  else
    local g = self.sc and self.sc.giri[k]
    if not g then return nil end
    if g.group == 0 and g.index == XS.PLAYER_INDEX then return self.f.player, "player" end
    if g.group ~= self.group then return nil, "other" end
    row = g.index + 1
  end
  for _, a in ipairs(self.f.npcs or {}) do if a.row == row then return a, "row", row end end
  return nil, "row", row
end

-- the character value of REL row r (1-based): its GIRI row, else -r
function XS:charValue(r)
  for k, g in pairs(self.sc and self.sc.giri or {}) do
    if g.group == self.group and g.index == r - 1 then return VM.V(T.CHARACTER, k) end
  end
  return VM.V(T.CHARACTER, -r)
end

function XS:setRow(row, on)
  if not (self.vis and row) then return end
  if self.vis[row] ~= on then self.vis[row] = on; self.visChanged = true end
end

function XS:visible(i) return self.vis and self.vis[i] == true end

-- xd37s: a row's state at the floor load. Byte 0 bit 0x40 places the row (0x801226E4); bit 0x80 (0x8012270C)
-- is handed to 0x8029DEC0 - the same setter as native 35.16 - by the placing's setup 0x8011FCE4 (0x8011FDC0),
-- so a placed row with 0x80 clear stands HIDDEN until a script shows it (M1_pc_1F's nurse: preprocess
-- 35.16 (1) at story >= 630; M6_junk_1F's sailor and D5_factory_1F's peons stay hidden at story 990, as in Dolphin)
function XS.rowShown(fl)
  local b0 = math.floor((fl or 0) / 0x1000000) % 256
  return math.floor(b0 / 0x40) % 2 == 1 and math.floor(b0 / 0x80) % 2 == 1
end

-- ---- waits --------------------------------------------------------------------------------
-- a native that waits: start(w) once, then test(w) each frame until true
-- (the VM runs the instruction again while it returns BLOCK)
function XS:wait(th, kind, start, test)
  local w = th.xw
  if not w or w.pc ~= th.pc or w.kind ~= kind then
    w = { pc = th.pc, kind = kind, t0 = self.frame }
    th.xw = w
    if start then start(w) end
  end
  if test(w) then th.xw = nil; return w.result or 0 end
  if self.frame - w.t0 > (XS.WAIT_CAPS[kind] or XS.WAIT_CAP) * XS.HZ then -- xd4: per-kind caps
    th.xw = nil
    self:log(("wait %s gave up after %d s"):format(kind, XS.WAIT_CAP))
    return w.result or 0
  end
  return VM.BLOCK
end

-- ---- messages -----------------------------------------------------------------------------
function XS:text(id)
  local ev = self.f.events
  local t = ev and ev:text(self.f.rec)
  local s = t and t[id]
  if not s and ev then
    if ev.common == nil then
      local ok, v = pcall(self.f.cache.loadLua, self.f.cache, "data/generated/colosseum_text/common.lua")
      ev.common = ok and type(v) == "table" and v or false
    end
    s = ev.common and ev.common[id]
  end
  return s
end

-- xd5: the SPEAKER's name for \1Y (code 0x59): start.dol's message box (0x802A3258)
-- takes the speaker's room REL row, its name-table row (+0x08, 0x80122558), and sets
-- the code to the row's name when the row's "known" game value is set (0x801A02F0),
-- else to the generic speaker mark (message 0x1772: dropped with its ": " here).
-- The player speaks with the player's own name (RECONSTRUCTED: the player's
-- record is built at run time). Names become known in battle (0x801F8DDC: the
-- trainer's name row) and by the message code 0x6D (0x802A3174: the speaker's).
function XS:speakerName(n)
  local a, kind, row = self:actorOf(n and n.recv)
  if kind == "player" then return self.f.names and self.f.names.player end
  if kind ~= "row" or not row then return nil end
  local npc = self.rec and self.rec.field and self.rec.field.npcs and self.rec.field.npcs[row]
  local nr = npc and npc.ch
  local doc = self:r5()
  local nm = doc and doc.names and nr and doc.names[nr]
  if not (nm and nm.n and nm.n ~= 0 and nm.v and nm.v ~= 0) then return nil end
  if not St.known(self.state, nm.v) then return nil end
  local s = self:text(nm.n)
  return s and (s:gsub("\1.", "")) or nil
end

function XS:r5()
  if self._r5 == nil then self._r5 = require("src.xd.Xd5Import").load(self.f.cache) or false end
  return self._r5 or nil
end

-- xd5: a name becomes known (the battle path 0x801F8DDC / code 0x6D): the name row's value
function XS:learnName(nameId)
  local doc = self:r5()
  for _, nm in pairs(doc and doc.names or {}) do
    if nm.n == nameId and nm.v and nm.v ~= 0 then St.setVal(self.state, nm.v, 1); return true end
  end
  return false
end

-- a message box; after it closes, a YES / NO (choice) when asked
function XS:message(th, id, speaker, choice, name)
  return self:wait(th, "message", function(w)
    local ev = self.f.events
    if not ev then w.closed = true; return end
    ev.msgCodes = self.codes
    ev.speaker = name and { xdName = name } or nil -- xd5: \1Y = the speaker's name (FieldNames)
    local ok = ev:openText(id, speaker, function()
      if choice then
        self.stats.choices = self.stats.choices + 1
        ev:openChoice(function(pick) w.result = pick; w.closed = true end)
      else w.closed = true end
    end)
    self.stats.messages = self.stats.messages + 1
    if not ok then w.closed = true; self:log(("message %s not in the room's text"):format(tostring(id))) end
  end, function(w) return w.closed end)
end

-- a menu from a message's lines (35.73 mode 16): the pick, 0-based
function XS:menu(th, id)
  return self:wait(th, "menu", function(w)
    local ev = self.f.events
    local s = self:text(id)
    if not (ev and s) then w.closed = true; return end
    local Msg = require("src.colosseum.MsgTable")
    local opts = {}
    for _, pg in ipairs(Msg.pages(s, { player = self.f.names and self.f.names.player })) do
      for _, l in ipairs(pg) do if l ~= "" then opts[#opts + 1] = l end end
    end
    if #opts == 0 then w.closed = true; return end
    ev.choiceBox = { sel = 1, opts = opts, cb = function(pick) w.result = pick; w.closed = true end }
  end, function(w) return w.closed end)
end

-- ---- the script camera ---------------------------------------------------------------------
-- a point 100 units along the camera's current view
function XS:interestOf(c)
  local p, r = c.pos, c.rot or { 0, 0, 0 }
  local cp = math.cos(r[1])
  return { p[1] - math.sin(r[2]) * cp * 100, p[2] + math.sin(r[1]) * 100, p[3] - math.cos(r[2]) * cp * 100 }
end

-- pitch / yaw (FieldCutscene:camera's) from the eye to the interest
function XS:aim(c)
  local a = c and c.at
  if not (a and c.pos) then return end
  local dx, dy, dz = a[1] - c.pos[1], a[2] - c.pos[2], a[3] - c.pos[3]
  local d = math.sqrt(dx * dx + dy * dy + dz * dz)
  if d < 1e-4 then return end
  c.rot = { math.asin(math.max(-1, math.min(1, dy / d))), math.atan2(-dx, -dz), 0 }
end

function XS:cameraStep(dt)
  local c = self.cut.cam
  if not c then return end
  if c.ta then
    c.ta.t = c.ta.t + dt
    local k = math.max(0, math.min(1, c.ta.t / c.ta.d))
    k = k * k * (3 - 2 * k)
    local f, t = c.ta.from, c.ta.to
    c.at = { f[1] + (t[1] - f[1]) * k, f[2] + (t[2] - f[2]) * k, f[3] + (t[3] - f[3]) * k }
    if c.ta.t >= c.ta.d then c.at, c.ta = t, nil end
  end
  self:aim(c)
end

-- ---- the natives ----------------------------------------------------------------------------
function XS:natives()
  local s = self
  local nat = {}
  local function cls(c) nat[c] = nat[c] or {}; return nat[c] end
  local function logOnly(c, fn, what)
    cls(c)[fn] = function() s:log(("%d.%d %s (logged)"):format(c, fn, what)); return 0 end
  end
  -- class 0: the core
  local c0 = cls(0)
  c0[18] = function(_, th, n)
    local k = math.max(1, math.floor(A(n, 1)))
    return s:wait(th, "frames", nil, function(w) return s.frame - w.t0 >= k end)
  end
  c0[129] = function(_, _, n) St.setFlag(s.state, A(n, 1), true); return 0 end
  c0[130] = function(_, _, n) St.setFlag(s.state, A(n, 1), false); return 0 end
  c0[131] = function(_, _, n) St.setVal(s.state, A(n, 1), A(n, 2)); return 0 end
  c0[132] = function(_, _, n) return St.flag(s.state, A(n, 1)) end
  c0[133] = function(_, _, n) return St.val(s.state, A(n, 1)) end
  c0[136] = function(_, _, n) local v = n.top(1); s:log("print " .. tostring(v and v.v)); return 0 end
  -- class 35: characters (the receiver)
  local ch = cls(35)
  local function who(n) return s:actorOf(n.recv) end
  ch[16] = function(_, _, n)
    local a, kind, row = who(n)
    local on = A(n, 1) ~= 0
    if kind == "player" then s.f.playerHidden = (not on) or nil
    elseif row then s:setRow(row, on) end
    return 0
  end
  local function place(n, x, y, z)
    local a, kind, row = who(n)
    if a then a.x, a.y, a.z = x, y, z end
    if kind == "row" and row then s.cut:placeRow(row, x, y, z) end
    if kind == "row" and row and not a and s.vis and s.vis[row] then s.visChanged = true end -- xd39o3: a shown row with no actor yet (it stood at the origin: placeNpcs skips those) gets one now it is placed (M5_out story 90: the CIPHER truck, shown before 35.29 put it on the road)
    if kind == "player" and not a then s.cut.playerPlace = { x = x, y = y, z = z } end
  end
  ch[29] = function(_, _, n) place(n, A(n, 1), A(n, 2), A(n, 3)); return 0 end
  ch[30] = function(_, _, n)
    local v = n.top(1)
    local p = v and type(v.v) == "table" and v.v or { 0, 0, 0 }
    place(n, p[1], p[2], p[3]); return 0
  end
  ch[31] = function(_, _, n)
    local a, kind, row = who(n)
    local fac = A(n, 2)
    if a then a.facing, a.turnTo = fac, nil end
    if kind == "row" and row then s.cut:placeRow(row, nil, nil, nil, fac) end
    return 0
  end
  ch[17] = function(_, _, n)
    local a, kind, row = who(n)
    -- xd39o4: a row shown (35.16 (1)) in this same step has no actor until placeNpcs runs after the VM step, and its
    -- clip request was lost: the opening's SHADOW LUGIA (35.16 (1) then 35.17 (8 / 3 / 75 / 76)) kept its default
    -- clip (the swoop) in every scene. In the game a shown row is an object at once (Colosseum's Round51 rule 1).
    if not a and kind == "row" and row and s.vis and s.vis[row] and s.visChanged then
      s.visChanged = false
      s.f:placeNpcs()
      a = who(n)
    end
    if a then s.cut:playClip(a, A(n, 1), A(n, 3) ~= 0) end
    return 0
  end
  ch[20] = function(_, th, n)
    local a = who(n)
    if not (a and a.oneShot) then return 0 end
    return s:wait(th, "clip", nil, function() return not a.oneShot or a.oneShotDone end)
  end
  ch[21] = function(_, th, n) return s:message(th, A(n, 1), who(n), false, s:speakerName(n)) end -- xd5: the speaker's name
  ch[22] = function(_, th)
    local ev = s.f.events
    if not (ev and ev.box) then return 0 end
    return s:wait(th, "box", nil, function() return not ev.box end)
  end
  ch[25] = function(_, _, n)
    local a = who(n)
    if not a then return 0 end
    local x1, z1, x2, z2 = A(n, 1), A(n, 2), A(n, 3), A(n, 4)
    local inX = a.x >= math.min(x1, x2) and a.x <= math.max(x1, x2)
    local inZ = a.z >= math.min(z1, z2) and a.z <= math.max(z1, z2)
    return (inX and inZ) and 1 or 0
  end
  local function walk(n, mode, x, y, z)
    local a = who(n)
    if not a then return 0 end
    a.move = { x = x, y = y, z = z }
    a.speedK = mode >= 2 and 2 or 1
    a.stallT = 0
    return 0
  end
  ch[36] = function(_, _, n) return walk(n, A(n, 1), A(n, 2), A(n, 3), A(n, 4)) end
  ch[37] = function(_, _, n)
    local v = n.top(2)
    local p = v and type(v.v) == "table" and v.v or nil
    if not p then return 0 end
    return walk(n, A(n, 1), p[1], p[2], p[3])
  end
  ch[38] = function(_, _, n)
    local a = who(n)
    local b = s:actorOf(n.top(1))
    if not (a and b) then return 0 end
    local dx, dz = b.x - a.x, b.z - a.z
    local d = math.sqrt(dx * dx + dz * dz)
    local keep = math.max(A(n, 2), (a.radius or 4) + (b.radius or 4))
    if d <= keep then return 0 end
    a.move = { x = b.x - dx / d * keep, y = b.y, z = b.z - dz / d * keep }
    a.speedK = A(n, 3) >= 2 and 2 or 1
    return 0
  end
  ch[39] = function(_, th, n)
    local a = who(n)
    if not a then return 0 end
    return s:wait(th, "walk", nil, function() return not s.cut:busyActor(a) end)
  end
  ch[47] = function(_, _, n) local a = who(n); if a then a.turnTo = A(n, 1) end; return 0 end
  ch[49] = function(_, _, n)
    local a = who(n)
    local b = s:actorOf(n.top(1))
    if a and b then
      local dx, dz = b.x - a.x, b.z - a.z
      if dx * dx + dz * dz > 1e-4 then a.turnTo = math.deg(math.atan2(dx, dz)) end
    end
    return 0
  end
  ch[73] = function(_, th, n)
    local mode, msg = A(n, 1), A(n, 2)
    -- xd4: mode 16 is a NARRATION box (0x801C5140: 0x80117310(msg, 1, 0) -> the system window
    -- 0x80117494(3, msg, ...) + its wait 0x801172AC): the item-get and room-description lines
    -- (round 3 read it as a menu); no speaker
    if mode == 16 then return s:message(th, msg, nil, false) end
    -- xd5: mode 6 (6, msg, battle) = the trainer's line, then battle `battle` (0x801C4C9C: the box,
    -- its wait, its end, then the battle start 0x801C7F40 - whose only other caller is 42.16:
    -- XD has no sight code of its own; the rooms' loops spot Michael with rectangles (35.25))
    if mode == 6 then
      local m6 = th.m6
      if not m6 or m6.pc ~= th.pc then m6 = { pc = th.pc, step = 1 }; th.m6 = m6 end
      if m6.step == 1 then
        local r = s:message(th, msg, who(n), false, s:speakerName(n))
        if r == VM.BLOCK then return r end
        m6.step = 2
      end
      local r = s:battle(th, A(n, 3), function(id) s:log("battle " .. tostring(id) .. " (counted as won)") end)
      if r == VM.BLOCK then return r end
      th.m6 = nil
      return 0
    end
    return s:message(th, msg, who(n), mode == 8, s:speakerName(n)) -- xd5: the speaker's name
  end
  -- class 33: the camera
  local cam = cls(33)
  local function camOf()
    local c = s.cut.cam
    if not c then
      local f = s.f
      local tgt = f.camTarget or { 0, 0, 0 }
      local cp = math.cos(f.camPitch or 0.8)
      local d = f.camDistEff or f.camDist or 100
      c = { pos = { tgt[1] + math.sin(f.camYaw or 0) * cp * d, tgt[2] + math.sin(f.camPitch or 0.8) * d,
        tgt[3] + math.cos(f.camYaw or 0) * cp * d }, rot = { -(f.camPitch or 0.8), f.camYaw or 0, 0 } }
      s.cut.cam = c
    end
    return c
  end
  -- 33.23 the eye (0x801BE870 -> 0x80197F5C: camera +4 -> the CObj's +0x6C), 33.25 the
  -- rotation (0x801BE9E0 -> 0x80196D70: camera +0x10 -> 0x800EC76C: the CObj's +0x84 and its
  -- mode byte +2 = 1): rx = pitch, ry = yaw in radians (yaw 0 looks along -z), rz unused here
  -- (scripts pass the eye's z there: RECONSTRUCTED); aim() serves an interest point (none yet)
  cam[23] = function(_, _, n) local c = camOf(); c.pos = { A(n, 1), A(n, 2), A(n, 3) }; c.tp = nil; s:aim(c); return 0 end
  cam[25] = function(_, _, n) local c = camOf(); c.at = nil; c.ta = nil; c.rot = { A(n, 1), A(n, 2), 0 }; return 0 end
  cam[36] = function(_, _, n)
    local c = camOf()
    local t = A(n, 5)
    local to = { A(n, 2), A(n, 3), A(n, 4) }
    if t <= 0 then c.pos, c.tp = to, nil else c.tp = { from = { c.pos[1], c.pos[2], c.pos[3] }, to = to, t = 0, d = t } end
    s:aim(c)
    return 0
  end
  cam[38] = function(_, _, n)
    local c = camOf()
    local t = A(n, 5)
    local to = { A(n, 2), A(n, 3), 0 }
    c.at, c.ta = nil, nil
    if t <= 0 then c.rot, c.tr = to, nil else c.tr = { from = { c.rot[1], c.rot[2], 0 }, to = to, t = 0, d = t } end
    return 0
  end
  cam[40] = function(_, th)
    local c = s.cut.cam
    if not c then return 0 end
    return s:wait(th, "camera", nil, function() return not (c.tp or c.tr or c.ta) end)
  end
  logOnly(33, 44, "camera value (0x800EC6DC; not the field of view: kept as a log)")
  cam[48] = function() camOf(); return 0 end
  cam[46] = function() s.cut.cam = nil; return 0 end
  cam[47] = function() return 0 end
  -- class 38: the floor
  local fl = cls(38)
  fl[18] = function() return s.f.prevRid or 0 end
  fl[49] = function(_, th, n)
    local rid, entry = A(n, 1), A(n, 2)
    if not s.floorAsked then
      s.floorAsked = true
      s.stats.floors = s.stats.floors + 1
      s:floorChange(rid, entry)
    end
    th.done = true
    return VM.BLOCK
  end
  -- xd5: 38.24 (room, door row, mode) is the DOOR control, not a floor change (round 4's
  -- reading: M5_out's preprocess calls it with the floor it came from - that "floor change"
  -- set floorAsked and every later change of floor in the room was dropped: the apartment's
  -- door never led in). 0x801C0824 -> 0x80121ED8(room, row, mode) on the door rows
  -- (Xd5Import.doors): mode 0 = open it if it may (its OPEN flag set already: 0; its LOCK
  -- flag named and clear: 1 = locked; else the OPEN flag is set: 0), mode 1 = open it
  -- (the OPEN flag set; the room you came out of leaves its door open). The door itself
  -- (XdDoors) opens when its flag is set; walking in is the room's door link.
  fl[24] = function(_, _, n) return s:doorControl(A(n, 1), A(n, 2), A(n, 3)) end
  -- class 39: time / threads
  local tm = cls(39)
  tm[21] = function(_, th, n)
    local secs = A(n, 1)
    return s:wait(th, "sleep", nil, function(w) return (s.frame - w.t0) / XS.HZ >= secs end)
  end
  tm[17] = function(_, _, n)
    local id = A(n, 1)
    if math.floor(id / 65536) == XS.ROOM_SCRIPT then
      local fn = s.sc.funcs[id % 65536 + 1]
      if fn then s.vm:spawn(fn.at, {}); s:log("39.17 started " .. tostring(fn.name)) end
    end
    return 0
  end
  -- class 40: message values
  cls(40)[28] = function(_, _, n)
    local code, v = A(n, 1), A(n, 2)
    v = v >= 0 and math.floor(v) or math.ceil(v) -- xd32s: an int argument (a float cut toward 0: MT. BATTLE's 200 x 0.85^n coupons)
    local str = s:text(v)
    s.codes[code] = str and require("src.colosseum.MsgTable").pages(str, {})[1] and
      table.concat(require("src.colosseum.MsgTable").pages(str, {})[1], " ") or tostring(v)
    return 0
  end
  -- class 41: the fade
  local fd = cls(41)
  fd[16] = function(_, _, n)
    local kind, t = A(n, 1), A(n, 2)
    s.cut.fadeTo = (kind % 2 == 1) and 1 or 0
    s.cut.fadeRate = t > 0 and 1 / t or 0
    s.cut.fadeWhite = false
    return 0
  end
  fd[17] = function(_, th)
    local c = s.cut
    return s:wait(th, "fade", nil, function() return c.fadeA == c.fadeTo end)
  end
  -- class 42: battles (not ported yet)
  local bt = cls(42)
  local function battle(id)
    s.stats.battles = s.stats.battles + 1
    s.lastBattle = id
    local ev = s.f.events
    if ev then ev:say({ ("Battle %d - battles are not ported yet (counted as won)."):format(id) }, 2.5) end
    s:log("battle " .. tostring(id) .. " (counted as won)")
    return 0
  end
  bt[16] = function(_, th, n) return s:battle(th, A(n, 1), battle) end -- xd4: XdBattle (the Colosseum battle engine on XD's data)
  bt[17] = function(_, th, n) return s:battle(th, A(n, 1), battle) end -- xd4
  bt[18] = function() return s.lastResult or XS.BATTLE_WON end -- xd4: the last battle's result (2 won, 3 lost)
  -- class 43: the player's control
  local pl = cls(43)
  pl[17] = function() s.polled = s.frame; return 0 end
  pl[18] = function() s.cut.locked = true; return 0 end
  pl[19] = function() s.cut.locked = false; return 0 end
  -- logged only
  for _, fn in ipairs({ 16, 18, 23, 24, 25, 27, 31 }) do logOnly(47, fn, "sound") end
  -- xd5: 47.16 (sound, ?, volume) plays a sound (0x801B95E8 -> 0x80183744 -> the sound table
  -- 0x80183768); 47.18 (sound, ?) the same with its own start (RECONSTRUCTED: the rooms'
  -- preprocess calls it with their songs). A STREAM row is a song: XdMusic plays it (the
  -- current song kept when it is the same); other kinds (MusyX effects) stay logged
  local snd = cls(47)
  for _, fn in ipairs({ 16, 18 }) do
    snd[fn] = function(_, _, n)
      local id = A(n, 1)
      local okM, played = pcall(require("src.xd.XdMusic").play, s.f.cache, id, fn == 16 and A(n, 3) or nil) -- xdaud2: 47.16's volume (0x801861C4)
      if okM and played then s.song = id else s:log(("47.%d sound %d (not a song: logged)"):format(fn, id)) end
      return 0
    end
  end
  local win = cls(58)
  win[16] = function() s.windows = (s.windows or 0) + 1; return s.windows end
  for _, fn in ipairs({ 17, 18, 19, 22 }) do logOnly(58, fn, "window") end
  return nat
end

-- xd4: a battle runs over the field (XdBattle); the thread waits for its end; without the
-- battle data (an old cache) the round-3 note (counted as won)
function XS:battle(th, id, fallback)
  return self:wait(th, "battle", function(w)
    self.stats.battles = self.stats.battles + 1
    self.lastBattle = id
    local prevSong = self.song -- xd5: the battle's song (its row's sound), then the room's again
    local ok, why = require("src.xd.XdBattle").start(self, id, function(result)
      if prevSong then pcall(require("src.xd.XdMusic").play, self.f.cache, prevSong) end -- xd5
      self.lastResult = result
      w.ended = true
      self:log(("battle %d ended: %s"):format(id, result == XS.BATTLE_WON and "won" or "lost"))
    end)
    local b = ok and self.f.battle -- xd5: the foe trainer's name becomes known (0x801F8DDC)
    if b and b.xdBattle and b.xdBattle.music and b.xdBattle.music > 0 then pcall(require("src.xd.XdMusic").play, self.f.cache, b.xdBattle.music) end
    if b and b.xdFoe and b.xdFoe.row and b.xdFoe.row.name then self:learnName(b.xdFoe.row.name) end
    if not ok then
      self:log(("battle %d not started (%s)"):format(id, tostring(why)))
      self.stats.battles = self.stats.battles - 1
      fallback(id)
      self.lastResult = XS.BATTLE_WON
      w.ended = true
    end
  end, function(w) return w.ended end)
end

-- ---- xd5: doors (38.24; 0x80121ED8) ----------------------------------------------------------
function XS:doorControl(room, row, mode)
  local doc = self:r5()
  local r = doc and doc.doorRows and doc.doorRows[row]
  if not r then self:log(("38.24 door row %s not in the cache"):format(tostring(row))); return -1 end
  local st = self.state
  if mode == 0 then
    if r.open and r.open > 0 and St.known(st, r.open) then return 0 end
    if r.lock and r.lock > 0 and not St.known(st, r.lock) then self:log(("door row %d locked (flag %d)"):format(row, r.lock)); return 1 end
  elseif mode == 2 or mode == 3 then return self:doorShut40(r, row, mode) -- xd40s: 0x80121ED8 modes 2 (close clip, row +1) / 3 (shut at once) clear the open flag; its collision object comes back (XdDoors.syncCollision)
  elseif mode ~= 1 then
    self:log(("38.24 door row %d mode %d (logged)"):format(row, mode))
    return 0
  end
  if r.open and r.open > 0 then St.setFlag(st, r.open, true) end
  self:log(("door row %d (room %d, door %d) open (flag %d)"):format(row, r.room or -1, r.index or -1, r.open or 0))
  local props = self.f.props
  if props and props.xdDoors then pcall(require("src.xd.XdDoors").refresh, props.xdDoors, st) end
  return 0
end

-- xd40s: 38.24 MODES 2 / 3 SHUT A DOOR (start.dol 0x80121ED8: mode 2 returns at once when the row's open flag
-- +0x0E is already clear, else - and mode 3 always - clears it (0x801A031C), puts the row's collision object
-- +0x0A back (0x801C8274 (obj, 1)), then mode 2 plays the row's close clip (+0x01) with the kind's sound and
-- waits for it, mode 3 poses clip +0x03 (or +0x01 at its last frame): shut at once). The port: the flag is
-- cleared, the room's door of that row (its prop set) closes (mode 2: FieldProps:close; mode 3: the bind
-- pose = closed), the lock is refreshed; the collision follows the flag (XdDoors.syncCollision). The wait
-- for mode 2's clip is not kept (the script goes on).
function XS:doorShut40(r, row, mode)
  local st = self.state
  if mode == 2 and not (r.open and r.open > 0 and St.flag(st, r.open) == 1) then return 0 end
  if r.open and r.open > 0 then St.setFlag(st, r.open, false) end
  local props = self.f and self.f.props
  local rid = self.rec and self.rec.field and self.rec.field.rid
  local n = 0
  if props and r.set and (not rid or not r.room or r.room == rid) then
    for _, a in ipairs(props.xdDoors or props.list or {}) do
      if a.prop and a.prop.set == r.set then
        n = n + 1
        if mode == 2 and props.close and a.state ~= "closed" then pcall(props.close, props, a)
        else a.clip, a.clipIx, a.frame, a.state, a.loop = false, nil, 0, "closed", nil end
      end
    end
  end
  if props and props.xdDoors then pcall(require("src.xd.XdDoors").refresh, props.xdDoors, st) end
  pcall(require("src.xd.XdDoors").syncCollision, self)
  self:log(("xd40s: door row %d (room %d, door %d) %s (flag %d cleared, %d door model(s))"):format(row, r.room or -1, r.index or -1, mode == 2 and "closes" or "shut at once", r.open or 0, n))
  return 0
end

-- xd5: WALKING IN AT AN OPEN DOOR. A table door (XdDoors) has no come-near door row of the
-- Colosseum kind: the room's warp plane sits in the doorway, behind the closed door's
-- collision, so the player stopped short of it (the apartment never let Michael in). When
-- the player stands within DOOR_REACH of a warp plane whose nearest table door is open
-- (its flag set: 38.24), the warp starts and the door plays its open clip (RECONSTRUCTED:
-- the game's door task 0x80121ED8 -> 0x80117C34 is not read further).
XS.DOOR_REACH, XS.DOOR_NEAR = 9, 40
function XS:doorWalkIn()
  local f = self.f
  local ev, p, props = f.events, f.player, f.props
  if not (ev and p and props and props.xdDoors and ev.armed) or ev.phase or ev.box or self.cut.locked then return end
  if self.talk and not self.talk.done then return end
  -- armed only once the player has been away from every such plane since the floor loaded
  -- (the arrival spot of a door you came out of is next to its plane)
  local near = false
  for _, k in ipairs(self.rec and self.rec.field and self.rec.field.links or {}) do
    local t = k.k == "warp" and k.to and f.triggerList and f.triggerList[k.t]
    local c = t and t.center
    if c then
      local dx, dz = p.x - c[1], p.z - c[3]
      if dx * dx + dz * dz <= (XS.DOOR_REACH + 4) ^ 2 then near = true end
    end
  end
  if not near then self.doorArmed = true end
  if not self.doorArmed then return end
  for _, k in ipairs(self.rec and self.rec.field and self.rec.field.links or {}) do
    local t = k.k == "warp" and k.to and f.triggerList and f.triggerList[k.t]
    local c = t and t.center
    if c then
      local dx, dz = p.x - c[1], p.z - c[3]
      if dx * dx + dz * dz <= XS.DOOR_REACH * XS.DOOR_REACH and math.abs(p.y - c[2]) < 20 then
        for _, a in ipairs(props.xdDoors) do
          local pc = a.prop and (a.prop.center or (a.prop.bmin and a.prop.bmax and { (a.prop.bmin[1] + a.prop.bmax[1]) / 2, 0, (a.prop.bmin[3] + a.prop.bmax[3]) / 2 }))
          local ddx, ddz = pc and pc[1] - c[1] or math.huge, pc and pc[3] - c[3] or math.huge
          if not a.locked and ddx * ddx + ddz * ddz <= XS.DOOR_NEAR * XS.DOOR_NEAR then
            pcall(props.open, props, a)
            self:log(("door walk-in -> %s (trigger %s)"):format(tostring(k.to), tostring(k.t)))
            self.doorArmed = false
            ev:startWarp(k)
            return
          end
        end
      end
    end
  end
end

-- the room's door rows: the import's (round 3's scan) + the slot table's (Xd5Import)
function XS:doorRowsOf(rec)
  local fl = rec and rec.field or {}
  local out, seen = {}, {}
  local doc = self:r5()
  for _, d in ipairs(doc and doc.doorsByRoom and fl.rid and doc.doorsByRoom[fl.rid] or {}) do
    if d.set then out[#out + 1] = { index = d.index, flag = d.flag, set = d.set }; seen[d.set] = true end
  end
  for _, d in ipairs(fl.doors or {}) do if not (d.set and seen[d.set]) then out[#out + 1] = d end end
  return #out > 0 and out or nil
end

-- ---- floors ---------------------------------------------------------------------------------
function XS:roomOfRid(rid)
  for i, rec in ipairs(self.f.rooms or {}) do
    if rec.field and rec.field.rid == rid and rec.name == rec.archive then return i, rec end
  end
  return nil
end

function XS:floorChange(rid, entry)
  local ev = self.f.events
  local i, rec = self:roomOfRid(rid)
  self:log(("floor change -> room %d entry %d (%s)"):format(rid, entry, rec and rec.archive or "not in the cache"))
  if not (ev and rec) then
    if ev then ev:say({ ("Room %d is not in the cache."):format(rid) }) end
    return
  end
  ev:startWarp({ to = rec.archive, e = entry + 1, t = -1, k = "warp" })
end

-- ---- rooms ----------------------------------------------------------------------------------
function XS:leaveRoom()
  local vm = self.vm
  if vm and vm:hasFunction(XS.LEAVE) then pcall(vm.call, vm, XS.LEAVE, {}, VM.STEP_CAP) end
  St.save(self.state) -- (the player's spot was kept by the last update)
end

function XS:loadRoom(rec)
  if self.vm then self:leaveRoom() end
  self.rec, self.vm, self.sc, self.talk, self.mainTh, self.visChanged = rec, nil, nil, nil, nil, false
  self.floorAsked = false
  self.doorArmed = false -- xd5: the door walk-in waits until the player has left the arrival planes
  self.cut:reset()
  self.cut.playerPlace = nil
  self.vis = {}
  self.codes = {}
  local area = rec.archive and rec.archive:match("^(%u%d)_") -- xd4: the areas entered (XdWorldMap's open places)
  if area then self.state.visited = self.state.visited or {}; if not self.state.visited[area] then self.state.visited[area] = true; self.state.dirty = true end end
  local ev = self.f.events -- xd4: the map links open XD's world map screen (XdWorldMap) in place of the list stand-in
  if ev and not ev._xdMap then
    ev._xdMap = true
    local oldOpen = ev.openMap
    ev.openMap = function(e)
      local ok = require("src.xd.XdWorldMap").open(self.f)
      if not ok and oldOpen then return oldOpen(e) end
    end
  end
  local field = rec.field or {}
  self.group = field.giri
  -- xd20 (r21 XD-STORY): the floor load places a character row when its flag byte (+0x00) has 0x40 (start.dol
  -- 0x8011FBB8 -> 0x801226E4: bit 6 of the row's first byte; 0x80 is tested by 0x8012270C, not the placing):
  -- round 1's bit-31 reading hid M1_pc_1F's nurse (0x78..: 0x40 set, 0x80 clear)
  for i, n in ipairs(field.npcs or {}) do self.vis[i] = XS.rowShown(n.fl) end -- xd37s: placed (0x40) AND shown (0x80)
  local path = rec.xd and rec.xd.file
  if not path then self.status = "no script"; return end
  local bytes = self.f.cache:read(path)
  if not bytes then self.status = "script missing"; return end
  local vm, err = VM.new(bytes, { natives = self:natives(), name = rec.archive, log = function(l) self:log(l) end })
  if not vm then self.status = "script: " .. tostring(err); return end
  self.vm, self.sc = vm, vm.sc
  self.status = ("script %d functions"):format(#vm.sc.funcs)
  local t0 = love and love.timer and love.timer.getTime() or os.clock()
  if vm:hasFunction(XS.SETUP) then
    local th = vm:call(XS.SETUP, {}, VM.STEP_CAP)
    if th and th.state == "blocked" then th.done = true; self:log("preprocess waited: stopped") end
  end
  vm.threads = {}
  self.setupMs = ((love and love.timer and love.timer.getTime() or os.clock()) - t0) * 1000
  self.visChanged = false
  self.state.at = { room = rec.archive }
end

function XS:afterLoad()
  local f = self.f
  local pp = self.cut.playerPlace
  if pp and f.player then
    if pp.x then f.player.x, f.player.y, f.player.z = pp.x, pp.y, pp.z end
    if pp.f then f.player.facing = pp.f end
  end
  local okD, nd = pcall(require("src.xd.XdDoors").apply, f.props, self.state, self:doorRowsOf(self.rec)) -- xd5: + the slot table's rows
  self.doorRows = okD and nd or 0
  if self.vm and self.vm:hasFunction(XS.MAIN) then
    self.mainTh = self.vm:spawn(XS.MAIN, {})
    self.mainTh.tag = "main"
  end
end

function XS:reload()
  local f = self.f
  if not f.rec then return end
  f.npcs = {}
  self.vm = nil
  self:loadRoom(f.rec)
  f:placeNpcs()
  self:afterLoad()
end

-- ---- talk -------------------------------------------------------------------------------------
function XS:talkFn(n)
  local sid = n and n.source and n.source.s or 0
  if not (self.sc and math.floor(sid / 65536) == XS.ROOM_SCRIPT) then return nil end
  return self.sc.funcs[sid % 65536 + 1]
end

function XS:hasTalk(n) return self.vm ~= nil and self:talkFn(n) ~= nil end

function XS:talkTo(n)
  local fn = self:talkFn(n)
  if not fn then return false end
  n.homeFacing = n.homeFacing or n.facing
  self.talkNpc = n
  self.talk = self.vm:spawn(fn.at, { self:charValue(n.row or 1) })
  if self.talk then self.talk.tag = "talk" end
  self.stats.talks = self.stats.talks + 1
  self:step()
  return self.talk ~= nil
end

function XS:runFunction(fn, tag)
  local f = self.sc and type(fn) == "number" and self.sc.funcs[fn + 1]
  if not f then return false end
  self.talk = self.vm:spawn(f.at, {})
  if self.talk then self.talk.tag = tag or "link" end
  self:step()
  return self.talk ~= nil
end

function XS:busy()
  if self.cut.locked then return true end
  local th = self.talk
  if th and not th.done then return true end
  if th then
    self.talk = nil
    local n = self.talkNpc
    if n and n.homeFacing then n.facing = n.homeFacing end
    self.talkNpc = nil
  end
  return false
end

-- ---- frames ------------------------------------------------------------------------------------
function XS:step()
  local vm = self.vm
  if not vm then return 0 end
  local before = vm.stats.steps
  vm:update()
  if self.visChanged then
    self.visChanged = false
    self.f:placeNpcs()
  end
  return vm.stats.steps - before
end

function XS:save(force)
  local st = self.state
  local p = self.f.player
  if p and self.f.rec then st.at = { room = self.f.rec.archive, x = p.x, y = p.y, z = p.z, f = p.facing } end
  if force or st.dirty then St.save(st) end
end

function XS:update(dt)
  if not self.vm then return end
  local t0 = love and love.timer and love.timer.getTime() or os.clock()
  self.acc = math.min(self.acc + dt, 4 / XS.HZ)
  local used = 0
  while self.acc >= 1 / XS.HZ do
    self.acc = self.acc - 1 / XS.HZ
    self.frame = self.frame + 1
    used = used + self:step()
  end
  self.lastSteps = used
  self.cut:update(dt)
  self:cameraStep(dt)
  self.vmMs = (self.vmMs or 0) * 0.9 + ((love and love.timer and love.timer.getTime() or os.clock()) - t0) * 1000 * 0.1
  if self.f.props and self.f.props.xdDoors then require("src.xd.XdDoors").refresh(self.f.props.xdDoors, self.state) end
  pcall(require("src.xd.XdDoors").syncCollision, self) -- xd39s: an open door's collision object leaves the collision (XdDoors.syncCollision)
  pcall(self.doorWalkIn, self) -- xd5: an open table door leads in
  self.saveT = self.saveT + dt
  if self.saveT >= 1 and self.state.dirty then self.saveT = 0; self:save() end
  self:busy()
end

function XS:keypressed() return false end

function XS:hudLine()
  local vm = self.vm
  local shown = 0
  for _, v in pairs(self.vis or {}) do if v then shown = shown + 1 end end
  local unknown = 0
  if vm then for _ in pairs(vm.unknown) do unknown = unknown + 1 end end
  local nf, nv = 0, 0
  for _ in pairs(self.state.flags) do nf = nf + 1 end
  for _ in pairs(self.state.vals) do nv = nv + 1 end
  return ("XD script: %s  threads %d  main %s  steps/frame %d  vm %.3f ms  setup %.2f ms  rows shown %d  flags %d values %d  unknown natives %d%s"):format(
    self.status or "-", vm and #vm.threads or 0, self.mainTh and (self.mainTh.done and "done" or "running") or "-",
    self.lastSteps or 0, self.vmMs or 0, self.setupMs or 0, shown, nf, nv, unknown,
    vm and vm.stats.runaways > 0 and ("  RUNAWAYS " .. vm.stats.runaways) or "")
end

pcall(function() require("src.xd.Xd6Field").install(XS) end) -- xd6: the floor songs, the P*DA, the bag adapter, the pickup natives
pcall(function() require("src.xd.XdRun").install(XS) end) -- xdrun1: SHINY ODDS / NUZLOCKE / RANDOMIZER in XD (src/xd/XdRun)

return XS
