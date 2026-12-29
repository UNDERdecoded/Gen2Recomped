-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- A SCENE'S OWN SCRATCH GLOBALS DON'T HOLD THE SAVE (CPLUS-S1RESUME-1, the user's "scenes replay after reloading"). -- s1res1
--
-- field/SaveRules43 holds every automatic save once a talk / plane / spawned thread has CHANGED the room script's
-- globals, until Wes leaves the room: that state is lost on a reload (Realgam dome 11: EIN's talk sets global 0, the
-- room's main loop reads it and sends mail 2 when Wes crosses the line - a save there + CONTINUE = a soft lock).
-- But many scenes keep only their OWN working values in globals: the Outskirt Stand's scene 986 (S1_out: the room's
-- main loop calls the scene's function while a plane / talk thread runs) asks the engine for its people and keeps the
-- handles in globals 1 and 2 (written and read by that one function, nowhere else).
-- With those two changed, every save after 986 was held; a quit right after the scene lost 986 and the scene played
-- again on CONTINUE (Colosseum and Heart of Orre alike; TESS / P2 waited for 986 again).
--
-- THE RULE (read from the room's own script at run time - no game data here): a changed global k is the scene's
-- scratch, and the save need not wait for it, when ALL of these hold in the room's script:
--   * every access to k uses a constant index (a script with ANY computed global index, or an expression the walk
--     below can't follow around a global access, is not judged: everything holds as before);
--   * k is touched (read, written) by ONE function only, which writes it, and k is never passed by reference (a
--     native could write it);
--   * that function has RETURNED: it is on no live thread's call stack (a scene still under way keeps its globals).
-- Such a value is only that function's working memory; the next call of it after a reload starts from 0, exactly as
-- the GameCube's every room entry does (a fresh script instance). Anything else (k used by a second function: the
-- main loop, another talk - Realgam dome 11's global 0) still holds the save until the room is left, as before.
-- And the save then LANDS: a sequence that set story flags and changed only scratch globals asks SaveRules43 for an
-- automatic save (made once the room is at rest, through the shop's save: both halves in a Heart of Orre run), so a quit
-- right after the scene keeps it. Switch: M.ON (env S1RES1=0 = off).

local SC = require("src.colosseum.ScriptCode")

local M = {}
M.ON = os.getenv("S1RES1") ~= "0"
M.SAVE_AFTER = true
M.RESIDENT = { main = true, behaviour = true, setup = true, post = true }
M.stats = { analyzed = 0, judged = 0, accepted = 0, refused = 0, unjudged = 0, saves = 0 }
M.log = {}
local cache = setmetatable({}, { __mode = "k" })

local function u16(s, o) local a, b = s:byte(o + 1, o + 2); return b and a * 256 + b or nil end
local function u32(s, o)
  local a, b, c, d = s:byte(o + 1, o + 4)
  if not d then return nil end
  return ((a * 256 + b) * 256 + c) * 256 + d
end
local function s32(v) if v and v >= 0x80000000 then return v - 0x100000000 end; return v end
local function isGlobal(t) return t ~= nil and t < 0x80 and t % 128 < 64 end

-- one decoded instruction: op, at, and what the stack walk needs
local function decode(s, I)
  local p, op = I.at, I.op
  local d = { at = p, op = op }
  if op == 0x08 then
    local t = s:byte(p + 2)
    d.const = t ~= 3 and s32(u32(s, p + 2)) or nil
    d.push, d.pop = 1, 0
  elseif op == 0x10 then
    d.t = s:byte(p + 2); local n = u16(s, p + 2) or 1
    d.n = math.max(1, n); d.push, d.pop = d.n, 1
  elseif op == 0x0F or op == 0x11 then d.t = s:byte(p + 2); d.push, d.pop = 1, 1
  elseif op >= 0x14 and op <= 0x22 then d.t1, d.t2 = s:byte(p + 2), s:byte(p + 3); d.push, d.pop = 1, 2
  elseif op == 0x25 then d.push, d.pop = 1, (u16(s, p + 3) or 0) + 1
  elseif op == 0x03 then d.push, d.pop = 0, u16(s, p + 2) or 0
  elseif op == 0x04 then d.f = u32(s, p + 1) -- a call: the walk stops here
  end
  return d
end

-- the instruction that pushed the need-th value below the stack top just before L[i] (nil: can't tell)
local function producer(L, i, need)
  for k = i - 1, math.max(1, i - 64), -1 do
    local d = L[k]
    if not d.push then return nil end -- a call, a jump, a return: not followed
    if need <= d.push then return d.push == 1 and d or nil end
    need = need - d.push + d.pop
  end
  return nil
end

-- PURE: the room script's global accesses. { bad = why|nil, touch = { [k] = { [fn] = true } }, firstW = { [fn] = { [k] = at } },
-- firstR = { [fn] = { [k] = at } }, ref = { [k] = true }, calls = { [fn] = { [callee] = true } } }
function M.analyze(s)
  local h = SC.parse(s)
  local A = { touch = {}, firstW = {}, firstR = {}, ref = {}, calls = {} }
  if not h then A.bad = "no script"; return A end
  M.stats.analyzed = M.stats.analyzed + 1
  local function mark(fn, k, w, at)
    A.touch[k] = A.touch[k] or {}; A.touch[k][fn] = true
    local t = w and A.firstW or A.firstR
    t[fn] = t[fn] or {}
    if not t[fn][k] or at < t[fn][k] then t[fn][k] = at end
  end
  for fn = 0, h.count - 1 do
    local ins = SC.instructions(s, h, fn)
    local L = {}
    for i, I in ipairs(ins) do L[i] = decode(s, I) end
    A.calls[fn] = {}
    for i, d in ipairs(L) do
      local op = d.op
      if op == 0x04 then A.calls[fn][d.f] = true
      elseif (op == 0x10 or op == 0x0F or op == 0x11) and isGlobal(d.t) then
        local P = producer(L, i, 1)
        if not (P and P.op == 0x08 and P.const) then A.bad = ("computed global index fn %d at %d"):format(fn, d.at); return A end
        for k = P.const, P.const + (op == 0x10 and d.n or 1) - 1 do
          mark(fn, k, false, d.at)
          if op == 0x0F then A.ref[k] = true end
        end
      elseif op >= 0x14 and op <= 0x22 then
        if isGlobal(d.t2) then
          local P = producer(L, i, 2)
          if not (P and P.op == 0x08 and P.const) then A.bad = ("computed global index fn %d at %d"):format(fn, d.at); return A end
          mark(fn, P.const, op == 0x1F, d.at)
        end
        if isGlobal(d.t1) then
          local P = producer(L, i, 1)
          if not (P and P.op == 0x08 and P.const) then A.bad = ("computed global index fn %d at %d"):format(fn, d.at); return A end
          mark(fn, P.const, false, d.at)
        end
      end
    end
  end
  return A
end

-- the functions a set of entry functions reaches (calls followed)
local function closure(A, roots)
  local seen, todo = {}, {}
  for fn in pairs(roots) do todo[#todo + 1] = fn end
  while #todo > 0 do
    local fn = table.remove(todo)
    if not seen[fn] then
      seen[fn] = true
      for c in pairs(A.calls[fn] or {}) do todo[#todo + 1] = c end
    end
  end
  return seen
end

-- PURE: is global k the scratch of one function that is not running now? (true, fn | false, why)
-- running = { [fn] = true } for every function on a live thread's call stack (nil: not checked)
function M.scratch(A, k, running)
  if A.bad then return false, A.bad end
  if A.ref[k] then return false, "passed by reference" end
  local fns = A.touch[k]
  if not fns then return false, "no constant access" end
  local only, n = nil, 0
  for fn in pairs(fns) do only = fn; n = n + 1 end
  if n ~= 1 then return false, ("used by %d functions"):format(n) end
  if not (A.firstW[only] and A.firstW[only][k]) then return false, "never written" end
  if running and running[only] then return false, ("fn %d still running"):format(only) end
  return true, only
end
M.closure = closure

-- the room's analysis (once per script instance)
function M.of(vm)
  if not (vm and vm.s) then return nil end
  local A = cache[vm]
  if not A then A = M.analyze(vm.s); cache[vm] = A end
  return A
end

-- SaveRules43.track: the sequence ended with globals changed (ref -> now). true = only scratch changed: don't hold.
function M.accept(vm, ref, now)
  if not M.ON then return false end
  local A = M.of(vm)
  if not A then return false end
  M.stats.judged = M.stats.judged + 1
  if A.bad then M.stats.unjudged = M.stats.unjudged + 1; return false, A.bad end
  local res = {} -- every function on a live thread's call stack (a scene still under way keeps its globals)
  for _, th in ipairs(vm.threads or {}) do
    if th.state ~= "done" then
      if th.fn then res[th.fn] = true end
      for _, fr in ipairs(th.frames or {}) do if fr.fn then res[fr.fn] = true end end
    end
  end
  local keys = {}
  for k, v in pairs(now or {}) do if ((ref or {})[k] or 0) ~= v then keys[#keys + 1] = k end end
  for k, v in pairs(ref or {}) do if (now or {})[k] == nil and v ~= 0 then keys[#keys + 1] = k end end
  table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
  local wait
  for _, k in ipairs(keys) do
    local ok, why = M.scratch(A, k, nil)
    if not ok then M.stats.refused = M.stats.refused + 1; return false, ("global %s: %s"):format(tostring(k), tostring(why)) end
    if res[why] then wait = ("global %s: fn %s still running"):format(tostring(k), tostring(why)) end
  end
  -- third value true: only "still running" stands in the way - ask again next frame (the sequence isn't over yet)
  if wait then M.stats.waits = (M.stats.waits or 0) + 1; return false, wait, true end
  M.stats.accepted = M.stats.accepted + 1
  local line = ("%s: globals %s are the scene's own scratch - the save need not wait"):format(tostring(vm.name), table.concat(keys, " "))
  if #M.log < 50 then M.log[#M.log + 1] = line end
  pcall(function() require("src.core.Logger").info("s1res1: %s", line) end)
  return true, keys
end

-- story flags changed so far (StoryFlags keeps its own count of changes)
function M.flagCount(flags) return type(flags) == "table" and tonumber(rawget(flags, "changes")) or 0 end

return M
