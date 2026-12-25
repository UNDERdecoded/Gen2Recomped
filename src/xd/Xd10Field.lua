-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: ROUND 10'S FIELD NATIVES - THE MOVE TEACHER (D2_pc_1F talk_103_research1_m).
-- No love.* here (the lists are the field's choice boxes).
--
-- Read from start.dol (docs/xd/FORMATS.md "Round 10"):
--   * 40.64 (index) (0x801C3AC4 -> 0x8005ED48 -> 0x8005E5D8): the teacher's move window
--     for party member `index`. Its list (0x8005E6BC): the member's level-up moves at or
--     under its level, each once (Xd10Import.teachable). The answer: the move picked, -1
--     when backed out, 0 when the list is empty (the script then says "There are no moves
--     that I can teach your ...").
--   * the script's own checks around it: 37.35 (move, 1) the member knows the move (1);
--     43.61 the POKe COUPONS (>= 1000 to teach); 37.20 the member's move count; 37.34
--     (move, 0) learns it; 37.38 (move) the move to forget (0..3; 4 = the new one; -1 =
--     backed out); 37.17 (slot) forgets a slot; 43.63 (n) adds n coupons (-1000 to pay).
-- RECONSTRUCTED: the windows' look (the field's choice box with the move names + CANCEL /
-- the four moves + the new one); the move window's own art is not ported.

local M = {}

local function num(v) if v and type(v.v) == "number" then return v.v end return 0 end
local function A(n, k) return num(n.top(k)) end

M.stats = { taught = 0, forgot = 0 }

function M.moveName(f, id)
  local ok, d = pcall(require("src.xd.XdBattle").data, f)
  if not (ok and d) then return "#" .. tostring(id) end
  local okN, nm = pcall(require("src.colosseum.battle.BattleText").moveName, d.battle.moves, d.common, id)
  return (okN and nm) or ("#" .. tostring(id))
end

-- (pure) a member's moves as ids
function M.ids(mem)
  local out = {}
  for _, mv in ipairs(mem and mem.moves or {}) do
    local id = type(mv) == "table" and mv.id or mv
    if type(id) == "number" and id > 0 then out[#out + 1] = id end
  end
  return out
end
function M.knows(mem, id)
  for _, v in ipairs(M.ids(mem)) do if v == id then return true end end
  return false
end
-- learn: into the first free slot (pure); returns the slot (1-based) or nil when full
function M.learn(mem, id)
  mem.moves = mem.moves or {}
  local list = M.ids(mem)
  if #list >= 4 then return nil end
  list[#list + 1] = id
  mem.moves = list
  return #list
end
function M.forget(mem, slot0)
  local list = M.ids(mem)
  if not list[slot0 + 1] then return false end
  table.remove(list, slot0 + 1)
  mem.moves = list
  return true
end

-- the teacher's list for a member (Xd10Import data)
function M.list(f, mem)
  local d = require("src.xd.Xd10Import").load(f.cache)
  local learn = d and d.learn and d.learn[mem and mem.species or -1]
  return require("src.xd.Xd10Import").teachable(learn, mem and mem.level or 0)
end

local function choose(s, th, opts, onPick)
  return s:wait(th, "menu", function(w)
    local ev = s.f and s.f.events
    if not ev then w.result = -1; w.closed = true; return end
    ev.choiceBox = { sel = 1, opts = opts, cb = function(pick) w.result = onPick(pick); w.closed = true; s.choice8 = (s.choice8 or 0) + 1 end }
  end, function(w) return w.closed end)
end

function M.natives(s, nat)
  local function cls(c) nat[c] = nat[c] or {}; return nat[c] end
  local function party() return s.state and s.state.party or {} end
  local function member(recv) local k = recv and type(recv.v) == "number" and recv.v or 0; return party()[k] end
  -- 40.64 (index): the move window
  cls(40)[64] = function(_, th, n)
    local mem = party()[A(n, 1) + 1]
    if not mem then return -1 end
    local list = M.list(s.f, mem)
    if #list == 0 then return 0 end
    local opts = {}
    for i, id in ipairs(list) do opts[i] = M.moveName(s.f, id) end
    opts[#opts + 1] = "CANCEL"
    return choose(s, th, opts, function(pick)
      local id = type(pick) == "number" and list[pick + 1]
      return id or -1
    end)
  end
  -- xd11: 40.28 (code, v) with code 57 names move v (the teacher's "It already knows the move ...",
  -- "So, I should teach the move ...?"); code 50 stays Xd8Field's species name
  local o28 = cls(40)[28]
  cls(40)[28] = function(vm, th, n)
    if A(n, 1) == 57 then s.codes = s.codes or {}; s.codes[57] = M.moveName(s.f, A(n, 2)); return 0 end
    return o28 and o28(vm, th, n) or 0
  end
  -- xd13: A CHARACTER'S ROUTE, read: 35.55 (x, y, z) (0x801C47E4 -> 0x802A39FC) appends a waypoint
  -- to the character's list (+0x78, 12-byte points, the count at +0x76); 35.54 (0x801C47B8 ->
  -- 0x802A3AA0) starts the list again; 35.56 (run) (0x801C4864 -> 0x802A388C) sets the
  -- character walking it (state 8; +0x54 = 2 walk, 3 run) - D1_labo_B2's np_lovelina_talk sends
  -- NAPS out that way and waits for him to reach the doorway's rectangle
  local ch = cls(35)
  local function chr(n) return s.actorOf and s:actorOf(n.recv) end
  ch[54] = function(_, _, n) local a = chr(n); if a then a.route13 = {} end; return 0 end
  ch[55] = function(_, _, n)
    local a = chr(n)
    if not a then return 0 end
    a.route13 = a.route13 or {}
    a.route13[#a.route13 + 1] = { x = A(n, 1), y = A(n, 2), z = A(n, 3) }
    return 1
  end
  ch[56] = function(_, _, n)
    local a = chr(n)
    if not (a and a.route13 and #a.route13 > 0) then return 0 end
    a.move = nil
    a.path, a.pathIx = a.route13, 1
    a.speedK = A(n, 1) ~= 0 and 2 or 1
    a.route13 = nil
    return 1
  end
  local pk = cls(37)
  pk[20] = function(_, _, n) return #M.ids(member(n.recv)) end
  pk[35] = function(_, _, n) return M.knows(member(n.recv), A(n, 1)) and 1 or 0 end
  pk[34] = function(_, _, n)
    local mem = member(n.recv)
    if mem and M.learn(mem, A(n, 1)) then M.stats.taught = M.stats.taught + 1; if s.state then s.state.dirty = true end end
    return 0
  end
  pk[17] = function(_, _, n)
    local mem = member(n.recv)
    if mem and M.forget(mem, A(n, 1)) then M.stats.forgot = M.stats.forgot + 1; if s.state then s.state.dirty = true end end
    return 0
  end
  -- 37.38 (move): which move to forget: the four, then the new one (4); B = -1
  pk[38] = function(_, th, n)
    local mem = member(n.recv)
    if not mem then return -1 end
    local ids = M.ids(mem)
    local opts = {}
    for i, id in ipairs(ids) do opts[i] = M.moveName(s.f, id) end
    opts[#opts + 1] = M.moveName(s.f, A(n, 1))
    return choose(s, th, opts, function(pick)
      if type(pick) ~= "number" or pick < 0 then return -1 end
      if pick >= #ids then return 4 end
      return pick
    end)
  end
  -- xd10: 38.22 (room, entry) moves the player to room `room` (a floor id: the rooms' rid),
  -- as the scenes do after their last line (D2_valley_1's booth_battle_3 -> 21 = D2_pc_1F;
  -- check_shrine -> 129). The entry: RECONSTRUCTED as the room's entry (1-based, at least 1)
  cls(38)[22] = function(_, th, n)
    local f = s.f
    local ev = f and f.events
    local rid, entry = A(n, 1), A(n, 2)
    if ev and ev.phase and th and s.wait then -- xd45s: a warp still fading in (D6_out_all right after the ROBO KYOGRE) dropped this floor change and the room waited for ever: wait for it instead
      local r = s:wait(th, "floor22", nil, function() return not ev.phase end)
      if r == require("src.xd.XdScriptVM").BLOCK then return r end
    end
    for i, rec in ipairs(f and f.rooms or {}) do
      if rec.field and rec.field.rid == rid and rec.archive == rec.name then
        if ev and not ev.phase then
          ev.phase, ev.fade, ev.target = "out", 0, { ix = i, entry = math.max(1, entry), from = f.rec and f.rec.archive, trig = -1 }
          s:log(("38.22 -> room %d (%s) entry %d"):format(rid, tostring(rec.archive), math.max(1, entry)))
        end
        return 0
      end
    end
    s:log(("38.22 room %d not found"):format(rid))
    return 0
  end
  local pl = cls(43)
  pl[61] = function() return s.state and s.state.coupons or 0 end
  pl[63] = function(_, _, n)
    -- xd32s: an integer argument (the native reads an int: a float is cut toward 0). MT. BATTLE's area prize is
    -- 200 x 0.85^(43.53) - a float (75.43 with 6 members): "received 75.429915819512 POKe COUPONS" and a fractional total
    local v = A(n, 1); v = v >= 0 and math.floor(v) or math.ceil(v)
    if s.state then s.state.coupons = math.max(0, math.floor((s.state.coupons or 0) + v)); s.state.dirty = true end
    return 0
  end
  return nat
end

-- xd10: THE WALK SAFETY NET. A scripted walk (a character's a.move: 35.36 / 35.37 / 35.38)
-- that gets no closer to its target for M.WALK_STALL seconds ends AT its target and is
-- logged loudly (the room, the character, the target), so no scene waits on it for ever.
-- (The game's own rule, 0x801858C4 via Colosseum's Stall63, places a walker held 60
-- frames; this net also catches a walker that jitters against another character.)
M.WALK_STALL = 2.0
function M.walkStep(s, a, dt)
  local mv = a and a.move
  if not mv then if a then a.net10 = nil end; return false end
  local d = math.sqrt((mv.x - a.x) ^ 2 + (mv.z - a.z) ^ 2)
  local n = a.net10
  if not n or n.mv ~= mv then n = { mv = mv, best = d, t = 0 }; a.net10 = n end
  if d < n.best - 0.5 then n.best, n.t = d, 0; return false end
  n.t = n.t + (dt or 0)
  if n.t < M.WALK_STALL then return false end
  a.x, a.z = mv.x, mv.z
  if mv.y then a.y = mv.y end
  a.move, a.net10 = nil, nil
  pcall(function() a.role = nil; a:setRole("idle") end)
  M.stats.walkNets = (M.stats.walkNets or 0) + 1
  local line = ("WALK SAFETY NET: %s's scripted walk made no progress for %.1f s in %s - placed at its target %.1f,%.1f"):format(tostring(a.row or (a == (s.f and s.f.player) and "the player") or "?"), M.WALK_STALL, tostring(s.rec and s.rec.archive), mv.x, mv.z)
  if s.log then s:log(line) end
  print("[xd] " .. line)
  return true
end
-- xd10: THE E-MAIL'S FLAG. A mail row's +0x10 flag (Xd6Import: mail k's flag, e.g. mail 3 ->
-- 1662) is what the rooms test before they send the mail again: D2_out's hero_main runs
-- 49.20 (3) every tick while story >= 310 and flag 1662 is clear. Receiving a mail sets its
-- flag (RECONSTRUCTED: the code that sets it is not read; the scripts' own test says so) -
-- without it the P*DA opened again after every close ("XD is looping in the P*DA menu").
function M.mailFlag(s, k)
  local okD, doc = pcall(function() return require("src.xd.Xd6Field").doc(s) end)
  local row = okD and doc and doc.mails and doc.mails[k]
  return row and row.flag and row.flag > 0 and row.flag or nil
end
-- THE MENU SAFETY NET: a P*DA a script opens (49.20 / 49.18) is refused when the same
-- script opening already happened since the player's last input (a key, a pad button or a
-- touch), logged loudly - a script can never trap the player in a menu loop.
function M.pdaGuard(s, key)
  local g = s.pda10
  if g and g.key == key and g.input == (s.input10 or 0) then
    M.stats.pdaNets = (M.stats.pdaNets or 0) + 1
    local line = ("MENU SAFETY NET: the P*DA (%s) opened again by a script with no player input since it closed - refused (%s)"):format(tostring(key), tostring(s.rec and s.rec.archive))
    if s.log then s:log(line) end
    print("[xd] " .. line)
    return false
  end
  s.pda10 = { key = key, input = s.input10 or 0 }
  s.down10 = true -- a key held through the P*DA (its own close) is no fresh press
  return true
end

-- any key / pad button / touch held now (love; false without love)
local KEYS = { "return", "space", "z", "x", "escape", "backspace", "p", "m", "tab", "up", "down", "left", "right", "w", "a", "s", "d" }
function M.anyInput()
  local L = love
  if not L then return false end
  if L.keyboard and L.keyboard.isDown(unpack(KEYS)) then return true end
  if L.touch and #L.touch.getTouches() > 0 then return true end
  if L.mouse and L.mouse.isDown(1) then return true end
  for _, j in ipairs(L.joystick and L.joystick.getJoysticks() or {}) do
    for b = 1, j:getButtonCount() do if j:isDown(b) then return true end end
  end
  return false
end

function M.install(XS)
  if XS._xd10 then return end
  XS._xd10 = true
  local X6 = require("src.xd.Xd6Field")
  local oRecv = X6.receiveMail
  X6.receiveMail = function(s, k)
    local r = oRecv(s, k)
    local fl = M.mailFlag(s, k)
    if fl and s.state then require("src.xd.XdState").setFlag(s.state, fl, true) end
    return r
  end
  local oOpen = X6.openPda
  X6.openPda = function(s, opts)
    if opts and opts.onClose and not M.pdaGuard(s, opts.mail or "menu") then return false end -- a script's opening
    return oOpen(s, opts)
  end
  local oKey = XS.keypressed
  XS.keypressed = function(s, ...) s.input10 = (s.input10 or 0) + 1; return oKey(s, ...) end
  local oUpd = XS.update
  XS.update = function(s, dt)
    local r = oUpd(s, dt)
    local f = s.f
    local okI, down = pcall(M.anyInput)
    if okI then
      if down and not s.down10 then s.input10 = (s.input10 or 0) + 1 end -- a fresh press (any device): the menu net's "player input"
      s.down10 = down
    end
    if f then
      pcall(M.walkStep, s, f.player, dt)
      for _, a in ipairs(f.npcs or {}) do pcall(M.walkStep, s, a, dt) end
    end
    return r
  end
end

return M
