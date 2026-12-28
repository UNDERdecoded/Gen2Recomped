-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-CUTSCENES-11 (-- xdcut11): 45.16 TEMPORARY MODEL SPAWN + 0.158 (its CHARACTER value) + 45.17 (its
-- removal). Installed from XdCut1.install after XdCut12. Env XDCUT11=0 = before (45.16 / 45.17 Xd15Opening's stubs, 0.158
-- unhandled).
-- FROM CODE (start.dol USA; class 45 table 0x8040BAA0, class 0 0x8040BBD8):
--   * 45.16 (id) -> 0x801C97F0: a model object made from model id hi16 = the file (the room / people archive), answers its
--     room handle; 35.61 (XdCut3) uses the same spawn for the "!" mark.
--   * 0.158 (handle) = case 0x801BDE20: (room handle, id) added to the list at [r13 - 0x4460] + 0x18 (0x8023EBCC /
--     0x8023EC0C) -> a CHARACTER value (type 0x23) naming the spawned model, so the class-35 natives drive it.
--   * 45.17 (handle): the object released (the scene's end, after its fade).
-- Scripts (census, shared_xd41): 45.16 in M5_labo_1F snactch_machine_put (0x20800000 = file 0x2080 = character row 256
-- snatch_0100, the SNAG MACHINE: 0.158 -> 35.16 (1), 35.29 (-99.59, 8, -60.9), 35.31 facing -89 = set on the lab's
-- machine while the player's model is swapped (35.70) to the one without it; 45.17 at the end), opening_event
-- (0x20530000) and ending_Scene05_1 (0x208C0000) - those two files are room-archive models, not character rows.
-- PORT: only an id whose file is a CHARACTER row (index.characters / xdRow1) spawns here (a FieldActor drawn through the
-- room's prop list, hidden until 35.16 (1)); any other id keeps the old stub (the opening's 45.19 (0, ...) object-0 rule in
-- Xd39Lights needs 45.16 to answer 0). RECONSTRUCTED: the handle numbers (M.BASE + k) and the clip held at its first
-- frame (the game's spawn plays the model's default clip; snatch_0100 has no slots).
-- No game data here.

local M = { ON = os.getenv("XDCUT11") ~= "0" }
M.BASE = 0x7FFE0000 -- port handle / CHARACTER value range (XdNat6's treasures use 0x7FFF0000+)
M.stats = { spawn = 0, char = 0, show = 0, hide = 0, free = 0, miss = 0, other = 0 }

local function num(v) return type(v) == "number" and v or 0 end
local function argN(n, k)
  local v = n and n.top and n.top(k)
  return v and type(v.v) == "number" and v.v or 0
end
local function log(s, line) if s and s.log then pcall(s.log, s, "xdcut11: " .. line) end end

-- ---- pure ---------------------------------------------------------------------------------------------------
function M.fileOf(id) return math.floor(num(id) / 65536) % 65536 end
function M.isHandle(v) v = num(v); return v >= M.BASE and v < M.BASE + 0x10000 end

-- the character row for a 45.16 id (nil when the file is not a character row)
function M.rowOf(index, id)
  if not index then return nil end
  local X20 = require("src.xd.Xd20Story")
  local _, row = X20.charByFile(index.characters, M.fileOf(id), index.xdRow1)
  return row
end

-- ---- room state -----------------------------------------------------------------------------------------------
local function list(s) s.temp16 = s.temp16 or { n = 0, by = {} }; return s.temp16 end

local function shown(s, e, on)
  local f = s.f
  local props = f and f.props and f.props.list
  if not props then return end
  local at
  for k = #props, 1, -1 do if props[k] == e then at = k end end
  if on and not at then props[#props + 1] = e end
  if not on and at then table.remove(props, at) end
  e.shown16 = on
end

function M.spawn(s, id)
  local f = s.f
  local row = f and M.rowOf(f.index, id)
  if not (row and row.name and f.modelRec) then return nil end
  local t = list(s)
  t.n = t.n + 1
  local h = M.BASE + t.n
  local rec = f:modelRec(row.name, "people_archive") or (f.rec and f:modelRec(row.name, f.rec.archive))
  local A = require("src.colosseum.field.FieldActor")
  local e
  if rec then
    local ok, m = pcall(A.model, f, rec)
    if ok and m and m.mesh then
      e = A.new(m, row, 0, 0, 0, 0)
      e.frame, e.temp16 = 0, h
    end
  end
  t.by[h] = { e = e, id = id, name = row.name }
  if not e then M.stats.miss = M.stats.miss + 1 end
  M.stats.spawn = M.stats.spawn + 1
  log(s, ("45.16 0x%08X -> %s handle 0x%08X%s"):format(num(id) % 0x100000000, row.name, h, e and "" or " (no model)"))
  return h
end

function M.free(s, h)
  local t = s.temp16
  local r = t and t.by[h]
  if not r then return false end
  if r.e then shown(s, r.e, false) end
  t.by[h] = nil
  M.stats.free = M.stats.free + 1
  return true
end

function M.tick(s, dt)
  local t = s.temp16
  if not t then return end
  for _, r in pairs(t.by) do
    local e = r.e
    if e and e.shown16 and e.clip and e.clip16 then e:update(dt or 0) end -- only a clip a script started (35.17) runs
  end
end

-- ---- natives -------------------------------------------------------------------------------------------------
function M.natives(s, nat)
  if not M.ON then return end
  local VM = require("src.xd.XdScriptVM")
  local T = require("src.xd.XdScriptCode").T
  for _, c in ipairs({ 0, 35, 45 }) do nat[c] = nat[c] or {} end
  local c0, ch, c45 = nat[0], nat[35], nat[45]
  local function prev(fn, vm, th, n) if type(fn) == "function" then return fn(vm, th, n) end; return 0 end

  local o16 = c45[16]
  c45[16] = function(vm, th, n)
    local id = argN(n, 1)
    local h = M.spawn(s, id)
    if h then return VM.V(T.INT, h) end
    M.stats.other = M.stats.other + 1
    return prev(o16, vm, th, n)
  end
  local o17 = c45[17]
  c45[17] = function(vm, th, n)
    if M.isHandle(argN(n, 1)) then M.free(s, argN(n, 1)); return 0 end
    return prev(o17, vm, th, n)
  end
  local o158 = c0[158]
  c0[158] = function(vm, th, n)
    local h = argN(n, 1)
    if M.isHandle(h) then M.stats.char = M.stats.char + 1; return VM.V(T.CHARACTER, h) end
    return prev(o158, vm, th, n)
  end
  local s16 = ch[16]
  ch[16] = function(vm, th, n)
    local a, kind = s:actorOf(n.recv)
    if kind == "temp16" then
      local on = argN(n, 1) ~= 0
      if a then shown(s, a, on) end
      if on then M.stats.show = M.stats.show + 1 else M.stats.hide = M.stats.hide + 1 end
      return 0
    end
    return prev(s16, vm, th, n)
  end
  local s17 = ch[17]
  ch[17] = function(vm, th, n)
    local a, kind = s:actorOf(n.recv)
    if kind == "temp16" then
      local A = require("src.colosseum.field.FieldActor")
      local c = a and A.clip(a.m, math.floor(argN(n, 1)) + 1)
      if c then a.clip, a.clipIx, a.frame, a.clip16 = c, math.floor(argN(n, 1)) + 1, argN(n, 2), true end
      return 0
    end
    return prev(s17, vm, th, n)
  end
end

function M.install(XS)
  if XS._xdcut11 then return end
  XS._xdcut11 = true
  local o = XS.natives
  XS.natives = function(s)
    local nat = o(s)
    pcall(M.natives, s, nat)
    return nat
  end
  local oA = XS.actorOf
  XS.actorOf = function(s, v)
    if M.ON and type(v) == "table" and v.t == require("src.xd.XdScriptCode").T.CHARACTER and M.isHandle(v.v) then
      local r = s.temp16 and s.temp16.by[v.v]
      return r and r.e or nil, "temp16", nil
    end
    return oA(s, v)
  end
  local oU = XS.update
  XS.update = function(s, dt)
    local r = oU(s, dt)
    if M.ON then pcall(M.tick, s, dt) end
    return r
  end
  local oL = XS.loadRoom
  XS.loadRoom = function(s, rec)
    s.temp16 = nil -- a new floor: the spawned objects are gone with the old room
    return oL(s, rec)
  end
end

function M.hudLine()
  local t = M.stats
  return ("xdcut11: 45.16 spawn %d (other %d, no model %d) 0.158 %d 35.16 show %d hide %d 45.17 %d"):format(
    t.spawn, t.other, t.miss, t.char, t.show, t.hide, t.free)
end

return M
