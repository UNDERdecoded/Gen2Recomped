-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ SANDBOX SAFETY (foundation round 2): a runaway + script can never
-- freeze the game.
--
-- Round 1 stopped a runaway script with a debug COUNT HOOK. Under LuaJIT that
-- does not work in the app: the hook is global, it is not called inside
-- compiled traces, and turning it on / off every frame threw the VM out of its
-- traces (seconds of frame time), so it was left OFF in the app - and a
-- `while true do end` in a quest froze the game.
--
-- The fix needs no hook at all. Every + data file is INSTRUMENTED when it is
-- loaded (a small Lua lexer; strings, long strings and comments are skipped):
--   * after every `do` (while / for / plain do blocks) and `repeat`,
--   * after the parameter list of every `function`,
--   * before every `goto`,
-- one call `__plus_tick();` is inserted, on the same line (line numbers in
-- errors stay right). Every loop iteration, every backward jump and every call
-- of a + function therefore passes a tick. The tick counts down a BUDGET that
-- the runner gives each resume (M.begin); when it runs out - or when the
-- resume has run longer than M.SECONDS of CPU time - the tick raises an
-- error, and keeps raising it on every later tick of that resume (a script
-- cannot swallow it: the loop's own tick sits outside any pcall in its body,
-- and the sandbox's pcall re-raises a tripped budget). The runner then ends
-- the thread with a message (PlusScript) and the game goes on.
--
-- The tick is a local of the instrumented chunk (passed in as `...`), so a
-- script cannot reach or replace it; a source that names anything starting
-- with "__plus" is refused. It is plain Lua: it works the same with the JIT on
-- or off and costs one call per loop iteration.
--
-- Not covered (documented risk): a single C call that runs long on its own
-- (a pathological string pattern). string.rep is capped in the sandbox's
-- string table; scripts get COPIES of math / string / table, so they cannot
-- change the game's libraries.

local M = {}

M.TICK = "__plus_tick"
M.STEP_CAP = 1000000   -- ticks between two waits of a script
M.LOAD_CAP = 200000    -- ticks while a data file's top level runs
M.SECONDS = 0.25       -- CPU seconds one resume may take (checked every 1024 ticks)
M.REP_CAP = 1000000    -- string.rep result bytes
M.stats = { instrumented = 0, inserted = 0, trips = 0, refused = 0 }

-- ---- the lexer + instrumenter -------------------------------------------------------------
local KEYWORD_INSERT_AFTER = { ["do"] = true, ["repeat"] = true }

-- long bracket at i ("[[", "[=[", ...): returns the index after its close, or nil when i is not one
local function longBracket(src, i)
  local eq = src:match("^%[(=*)%[", i)
  if not eq then return nil end
  local close = "]" .. eq .. "]"
  local s, e = src:find(close, i + #eq + 2, true)
  if not s then return #src + 1, "unfinished long string" end
  return e + 1
end

-- instrument a Lua source: returns the new source, or nil + an error
function M.instrument(src)
  if type(src) ~= "string" then return nil, "no source" end
  if src:byte(1) == 27 then return nil, "binary chunks are refused" end
  local out, n, i, len = {}, 0, 1, #src
  local inserted = 0
  local function emit(s) n = n + 1; out[n] = s end
  local awaitParams = false
  local T = " " .. M.TICK .. "();"
  while i <= len do
    local c = src:sub(i, i)
    if c == "-" and src:sub(i + 1, i + 1) == "-" then
      -- a comment: long or to the end of the line
      local j = longBracket(src, i + 2)
      local stop
      if j then stop = j else
        local nl = src:find("\n", i + 2, true)
        stop = nl or (len + 1)
      end
      emit(src:sub(i, stop - 1)); i = stop
    elseif c == "[" and src:match("^%[=*%[", i) then
      local j = longBracket(src, i)
      emit(src:sub(i, j - 1)); i = j
    elseif c == "\"" or c == "'" then
      local j = i + 1
      while j <= len do
        local d = src:sub(j, j)
        if d == "\\" then j = j + 2
        elseif d == c then j = j + 1; break
        elseif d == "\n" then break -- unfinished: let the parser report it
        else j = j + 1 end
      end
      emit(src:sub(i, j - 1)); i = j
    elseif c:match("[%a_]") then
      local name = src:match("^[%a_][%w_]*", i)
      if name:sub(1, 6) == "__plus" then
        M.stats.refused = M.stats.refused + 1
        return nil, ("the name %s is reserved for the sandbox"):format(name)
      end
      if name == "goto" then emit(T .. " "); inserted = inserted + 1 end
      emit(name); i = i + #name
      if KEYWORD_INSERT_AFTER[name] then emit(T); inserted = inserted + 1
      elseif name == "function" then awaitParams = true end
    elseif c:match("%d") or (c == "." and src:sub(i + 1, i + 1):match("%d")) then
      local j = i
      while j <= len do
        local d = src:sub(j, j)
        if d:match("[%w_%.]") then j = j + 1
        elseif (d == "+" or d == "-") and src:sub(j - 1, j - 1):match("[eEpP]") and not src:sub(i, i + 1):match("^0[xX]") then j = j + 1
        elseif (d == "+" or d == "-") and src:sub(j - 1, j - 1):match("[pP]") then j = j + 1
        else break end
      end
      emit(src:sub(i, j - 1)); i = j
    elseif c == ")" then
      emit(c); i = i + 1
      if awaitParams then awaitParams = false; emit(T); inserted = inserted + 1 end
    else
      -- any other character (operators, white space) passes through as it is
      local j = i
      while j <= len do
        local d = src:sub(j, j)
        if d:match("[%w_\"'%)]") or d == "-" or d == "[" or (d == "." and src:sub(j + 1, j + 1):match("%d")) then break end
        j = j + 1
      end
      if j == i then j = i + 1 end
      emit(src:sub(i, j - 1)); i = j
    end
  end
  M.stats.instrumented = M.stats.instrumented + 1
  M.stats.inserted = M.stats.inserted + inserted
  -- the tick arrives as the chunk's vararg: a local nothing else can name
  return "local " .. M.TICK .. " = ...; " .. table.concat(out), nil, inserted
end

-- ---- the budget ---------------------------------------------------------------------------------
local B = { left = math.huge, tripped = false, msg = nil, what = nil, deadline = nil, n = 0 }
M._budget = B
local clock = os.clock

local function trip(level)
  if not B.tripped then
    B.tripped = true
    M.stats.trips = M.stats.trips + 1
    B.msg = ("COLOSSEUM+ %s ran too long without waiting (stopped)"):format(tostring(B.what or "script"))
  end
  error(B.msg, level)
end

-- the tick every instrumented chunk calls
function M.tick()
  if B.tripped then trip(3) end
  local left = B.left - 1
  B.left = left
  if left < 0 then trip(3) end
  local n = B.n + 1
  B.n = n
  if n % 1024 == 0 and B.deadline and clock() > B.deadline then trip(3) end
end
local tick = M.tick

-- a budget for one resume / one file load
function M.begin(cap, what, seconds)
  B.left, B.tripped, B.msg, B.what, B.n = cap or M.STEP_CAP, false, nil, what, 0
  B.deadline = clock() + (seconds or M.SECONDS)
end

-- end of the resume: no budget (code outside a resume never trips)
function M.stop()
  local was = B.tripped
  B.left, B.tripped, B.msg, B.what, B.deadline, B.n = math.huge, false, nil, nil, nil, 0
  return was
end

function M.tripped() return B.tripped end
function M.ticks() return B.n end

-- ---- the environment -------------------------------------------------------------------------
local function copy(t) local o = {} for k, v in pairs(t) do o[k] = v end return o end

local function reraise(ok, ...)
  if B.tripped then error(B.msg, 0) end
  return ok, ...
end

-- the sandbox every + data file runs in (no io / os / require / love / load* / debug / coroutine)
function M.env()
  local str = copy(string)
  str.rep = function(s, n, sep)
    n = tonumber(n) or 0
    local each = #tostring(s) + (sep and #tostring(sep) or 0)
    if n > 0 and each * n > M.REP_CAP then error("string.rep result too large", 2) end
    return string.rep(s, n, sep)
  end
  local env = {
    math = copy(math), string = str, table = copy(table),
    pairs = pairs, ipairs = ipairs, type = type, tostring = tostring, tonumber = tonumber,
    select = select, unpack = unpack, next = next, error = error, assert = assert,
    pcall = function(...) return reraise(pcall(...)) end,
  }
  env._G = env
  return env
end

-- load an instrumented chunk into env: returns the function or nil + error
function M.load(src, name, env)
  local inst, err = M.instrument(src)
  if not inst then return nil, err end
  local chunk, perr = loadstring(inst, "=" .. tostring(name))
  if not chunk then return nil, perr end
  setfenv(chunk, env or M.env())
  return function() return chunk(tick) end
end

-- load and run a data file under a budget: returns its value or nil + error
function M.run(src, name, env, cap)
  local fn, err = M.load(src, name, env)
  if not fn then return nil, err end
  M.begin(cap or M.LOAD_CAP, "data file " .. tostring(name))
  local ok, v = pcall(fn)
  M.stop()
  if not ok then return nil, v end
  return v
end

return M
