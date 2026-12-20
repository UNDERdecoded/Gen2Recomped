-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE ROOM SCRIPT AS THE FIELD'S FIRST HOST (round 2). No love.* here.
--
-- Runs a room's TCOD functions in XdScriptVM with a small field host:
--   * preprocess (the room's setup, run by the floor load before the room
--     shows): which characters stand, where, facing where;
--   * a character's talk function (the REL row's 0x0100xxxx = FTBL row xxxx)
--     up to its first message;
--   * the opening event's floor change (the new game's first field room).
-- The natives modelled (classes / numbers from the census, meanings from
-- the scripts' own use; docs/xd/FORMATS.md "Natives"):
--   0.131 set a game value (id on top, value under it)  0.132 a flag (id)
--   0.133 a game value (id)  0.136 a debug print
--   35.16 (on) a character shown / hidden   35.29 (x, y, z) placed (pushed z, y, x: xd3)
--   35.31 (rx, ry, rz) turned (degrees; ry = the facing)
--   35.73 (message, k) a message box (the talk's first message)
--   38.49 (a, b, entry, room) the floor change
-- A character is a GIRI row (level-3 0x80 + row): rows whose group is the
-- floor's GIRI group are the room REL's characters (index = REL row), group
-- 0 index 0x64 is the player. Everything else returns 0 (VM log).
-- THE GAME STATE: a new game's (every flag and value 0) unless the caller
-- hands flags / vals.

local VM = require("src.xd.XdScriptVM")
local C = require("src.xd.XdScriptCode")

local X = {}
X.PLAYER_INDEX = 0x64
X.N = { SET_VAL = 131, FLAG = 132, VAL = 133, PRINT = 136, SHOW = 16, PLACE = 29, TURN = 31, MESSAGE = 73, FLOOR = 49 }
X.CLASS = { CHARACTER = 35, FLOOR = 38 }
X.SETUP = "preprocess"
X.MAIN = "hero_main"
X.ROOM_SCRIPT = 0x0100

local function natives(host)
  local N = X.N
  local nat = { [0] = {}, [X.CLASS.CHARACTER] = {}, [X.CLASS.FLOOR] = {} }
  nat[0][N.FLAG] = function(_, _, n) return host.flags[VM.num(n.top(1))] or 0 end
  nat[0][N.VAL] = function(_, _, n) return host.vals[VM.num(n.top(1))] or 0 end
  nat[0][N.SET_VAL] = function(_, _, n) host.vals[VM.num(n.top(1))] = VM.num(n.top(2)); return 0 end
  nat[0][N.PRINT] = function(_, _, n) host.prints[#host.prints + 1] = n.top(1) and n.top(1).v; return 0 end
  local ch = nat[X.CLASS.CHARACTER]
  local function who(n)
    local r = n.recv
    if not (r and r.t == C.T.CHARACTER) then return nil end
    return host:character(r.v)
  end
  ch[N.SHOW] = function(_, _, n) local c = who(n); if c then c.visible = VM.num(n.arg(1, 1)) ~= 0 end; return 0 end
  ch[N.PLACE] = function(_, _, n)
    local c = who(n)
    if c then c.x, c.y, c.z = VM.num(n.top(1)), VM.num(n.top(2)), VM.num(n.top(3)); c.placed = true end -- xd3: x is the value pushed last (start.dol 0x801C4278 reads x at +8)
    return 0
  end
  ch[N.TURN] = function(_, _, n) local c = who(n); if c then c.facing = VM.num(n.arg(2, 3)); c.turned = true end; return 0 end
  ch[N.MESSAGE] = function(vm, th, n)
    host.messages[#host.messages + 1] = { msg = VM.num(n.arg(1, 2)), who = n.recv and n.recv.v }
    if host.stopAtMessage then th.done = true; return VM.BLOCK end
    return 0
  end
  nat[X.CLASS.FLOOR][N.FLOOR] = function(_, _, n)
    host.floors[#host.floors + 1] = { room = VM.num(n.arg(4, 4)), entry = VM.num(n.arg(3, 4)),
      a = VM.num(n.arg(1, 4)), b = VM.num(n.arg(2, 4)) }
    return 0
  end
  return nat
end

-- a host over one room: sc (XdScriptCode), group = the floor's GIRI group
local Host = {}
Host.__index = Host
function X.host(sc, group, opts)
  opts = opts or {}
  return setmetatable({ sc = sc, group = group, flags = opts.flags or {}, vals = opts.vals or {}, prints = {},
    chars = {}, player = nil, messages = {}, floors = {} }, Host)
end

-- the record of GIRI row k: { row = REL row (0-based) | player = true }
function Host:character(k)
  local c = self.chars[k]
  if c then return c end
  local g = self.sc.giri[k]
  c = { giri = k }
  if g and g.group == self.group and self.group and self.group ~= 0 then c.row = g.index
  elseif g and g.group == 0 and g.index == X.PLAYER_INDEX then c.player = true end
  self.chars[k] = c
  return c
end

-- the GIRI row of REL row r (0-based), nil when the script names none
function Host:giriOf(r)
  for k, g in pairs(self.sc.giri) do
    if g.group == self.group and g.index == r then return k end
  end
  return nil
end

local function newVm(bytes, host, name)
  local vm, err = VM.new(bytes, { natives = natives(host), name = name })
  return vm, err
end

-- Run the room's setup. npcs = the REL rows (RoomRel.npc shape). Returns
-- { rows = { [row+1] = { visible, x, y, z, facing } }, player = {...}, log, steps }
function X.setup(bytes, group, opts)
  local sc, err = C.parse(bytes)
  if not sc then return nil, err end
  local host = X.host(sc, group, opts)
  local vm = newVm(bytes, host, "setup")
  local res = { rows = {}, log = vm.logLines, steps = 0 }
  if vm:hasFunction(X.SETUP) then
    local th = vm:call(X.SETUP, {}, (opts and opts.cap) or VM.STEP_CAP)
    res.state = th and th.state
  end
  res.steps = vm.stats.steps
  for _, c in pairs(host.chars) do
    local o = { visible = c.visible, x = c.placed and c.x or nil, y = c.placed and c.y or nil, z = c.placed and c.z or nil,
      facing = c.turned and c.facing or nil }
    if c.row then res.rows[c.row + 1] = o elseif c.player then res.player = o end
  end
  res.unknown = vm.stats.unknown
  return res
end

-- The first message REL row r's talk function shows (nil when none):
-- runs the function the row names (0x0100xxxx) with the character as its
-- argument, stops at the first message box.
function X.firstMessage(bytes, group, row, script, opts)
  if type(script) ~= "number" or math.floor(script / 65536) ~= X.ROOM_SCRIPT then return nil end
  local sc = C.parse(bytes)
  if not sc then return nil end
  local f = sc.funcs[script % 65536 + 1]
  if not f then return nil end
  local host = X.host(sc, group, opts)
  host.stopAtMessage = true
  local vm = newVm(bytes, host, "talk")
  local k = host:giriOf(row)
  local th = vm:call(f.at, { VM.V(C.T.CHARACTER, k or 0) }, (opts and opts.cap) or VM.STEP_CAP)
  local m = host.messages[1]
  return m and m.msg or nil, f.name, th and th.state
end

-- The floor changes a function makes (the opening event's hero_main ->
-- the new game's first field room): { {room, entry} } in call order.
function X.floorChanges(bytes, fn, opts)
  local sc = C.parse(bytes)
  if not sc then return {} end
  local host = X.host(sc, 0, opts)
  local vm = newVm(bytes, host, "floor")
  if not vm:hasFunction(fn or X.MAIN) then return {} end
  vm:call(fn or X.MAIN, {}, (opts and opts.cap) or VM.STEP_CAP)
  return host.floors
end

return X
