-- Boot breadcrumbs for platforms where you cannot watch the app die.
--
-- On desktop a crash is self-explanatory: the blue error screen names the file
-- and the line.  On Android and the Switch it is not.  The window is up for
-- about a second and then the process is gone, and the two things that would
-- normally tell you why are both unavailable -- logcat needs a cable and adb,
-- and love.errorhandler's crash.txt only ever fires for a LUA error.  A native
-- abort (an OOM kill, a JNI check failure, a driver fault) reaches no Lua
-- handler at all, so it leaves crash.txt completely empty and the absence
-- looks identical to "nothing went wrong".
--
-- This closes that gap from the other side: instead of recording the failure,
-- record the PROGRESS, so the last line written is the stage the process did
-- not survive.  Every mark is an open-write-close, never a buffered handle, so
-- the file on disk is current even when the next instruction kills us.
--
-- The player can read it with a file manager, no cable:
--   Android  Android/data/<package>/files/boot_trace.txt
--   Switch   <SD>/switch/gen2recomp/Gen2Recomp/boot_trace.txt
--   desktop  the LOVE save folder, beside save.lua
--
-- Deliberately cheap and deliberately always-on: a dozen short lines per
-- launch, truncated at the start of each run, so it can never grow without
-- bound and there is never a "turn it on and reproduce it" round trip -- the
-- run that failed has already written it.

local BootTrace = {}

local PATH = "boot_trace.txt"

local started = false
local t0 = nil

-- Handed across a self-update handoff.  src/update/Boot.lua's chainload purges
-- every `src.*` module so the payload can re-resolve its own, which means the
-- payload gets a FRESH copy of this file with `started` false -- and the first
-- mark it writes would otherwise call begin(), read the bundled half of THIS
-- launch out of the file, and truncate it.
--
-- That read is what put "PREVIOUS LAUNCH DID NOT FINISH" on screen at every
-- launch of an updated build: the bundled prefix legitimately has no "booted"
-- line yet -- booting is what it was in the middle of -- so the payload
-- diagnosed the launch it was itself part of as a failed one.  The trace shown
-- was always the same handful of lines ending at "save identity", because that
-- is the last mark before Boot.run hands over.
--
-- Globals survive the purge (they live in _G, not package.loaded), so the state
-- rides across in one: the previous run's verdict is inherited rather than
-- re-derived, and the trace is APPENDED to, so the bundled breadcrumbs and the
-- payload's land in one file -- which is exactly what you want when the thing
-- being diagnosed is the handoff.
local HANDOFF = "POKEPORT_BOOT_TRACE"

-- The PREVIOUS launch's trace, captured before this launch truncates the file,
-- and whether it ended with "clean exit".
--
-- This exists because on Android the file is written somewhere the player
-- cannot open.  t.externalstorage puts the save directory under
-- Android/data/<package>/files/, and since Android 11 that path is off limits
-- to every third-party file manager -- the app can write it, nobody can read
-- it without adb.  So the trace has to come back to the player through the one
-- channel that always works: the app's own screen, on the next launch.
local previousText = nil
local previousClean = nil

local function now()
  if love and love.timer and love.timer.getTime then
    return love.timer.getTime()
  end
  return os.time()
end

-- Everything here runs inside pcall.  A tracer that can raise is worse than no
-- tracer at all: it would turn a clean boot into the very crash it exists to
-- explain, on exactly the platforms that cannot show the error.
-- hitch1: one handle, flushed after every line, instead of an open and a
-- close per mark (with a virus scanner watching, each open of the file cost
-- a load up to half a second; the flushed line is with the system just the
-- same when the next instruction kills us). The handle rides in the global
-- across a chainload, and a changed save folder gets a new one.
-- BootTrace.KEEP = false = open and close per mark, as before.
BootTrace.KEEP = true
local HANDLE = "POKEPORT_BOOT_TRACE_FILE"
local function closeHandle()
  local h = rawget(_G, HANDLE)
  rawset(_G, HANDLE, nil)
  if h and h.file then pcall(h.file.close, h.file) end
end
local function appendKept(text)
  if not (BootTrace.KEEP and love.filesystem.newFile and love.filesystem.getSaveDirectory) then return false end
  local dir = love.filesystem.getSaveDirectory()
  local h = rawget(_G, HANDLE)
  if h and h.dir ~= dir then closeHandle(); h = nil end
  if not h then
    local ok, f = pcall(love.filesystem.newFile, PATH, "a")
    if not (ok and f) then return false end
    h = { file = f, dir = dir }
    rawset(_G, HANDLE, h)
  end
  local ok, wrote = pcall(h.file.write, h.file, text)
  if ok and wrote then pcall(h.file.flush, h.file); return true end
  closeHandle()
  return false
end

local function write(line, append)
  pcall(function()
    if not (love and love.filesystem) then return end
    if append and appendKept(line .. "\n") then return end -- hitch1
    closeHandle() -- hitch1
    if append and love.filesystem.append then
      love.filesystem.append(PATH, line .. "\n")
    else
      love.filesystem.write(PATH, line .. "\n")
    end
  end)
end

-- One header per launch, and the truncation that keeps the file to one launch.
-- The header is the part that makes a returned trace diagnosable on its own:
-- which build, which platform, fused or loose.
local function begin()
  started = true
  t0 = now()

  -- Continuing a launch that has already begun tracing -- i.e. we are the
  -- payload after a chainload.  Inherit, do not re-derive, and do not truncate.
  local prior = rawget(_G, HANDOFF)
  if type(prior) == "table" and prior.begun then
    previousText, previousClean = prior.previousText, prior.previousClean
    t0 = tonumber(prior.t0) or t0
    write("---- payload chainload ----", true)
    return
  end

  -- Read the last run out before the header below overwrites it.  A run that
  -- ended without "clean exit" is one that died, and that is what the caller
  -- puts on screen.
  pcall(function()
    if not (love and love.filesystem and love.filesystem.read) then return end
    local prior = love.filesystem.read(PATH)
    if type(prior) == "string" and prior ~= "" then
      previousText = prior
      -- "Nothing to report" is either an orderly exit OR a run that got past
      -- boot without raising -- see BootTrace.booted.  An "ERROR" mark
      -- overrides both: love.errorhandler writes one, so a real Lua error is
      -- always worth showing no matter how late it happened.
      local booted = prior:find("clean exit", 1, true) ~= nil
        or prior:find("\n%s*%d+ ms  booted") ~= nil
      previousClean = booted and prior:find("ms  ERROR ", 1, true) == nil
    end
  end)
  local parts = {}
  local ok, Version = pcall(require, "src.core.Version")
  parts[#parts + 1] = "engine " .. ((ok and Version and tostring(Version.engine)) or "?")
  pcall(function()
    parts[#parts + 1] = "os " .. tostring(love.system and love.system.getOS
      and love.system.getOS() or love._os or "?")
  end)
  pcall(function()
    parts[#parts + 1] = "fused " .. tostring(love.filesystem.isFused
      and love.filesystem.isFused())
  end)
  pcall(function()
    parts[#parts + 1] = "date " .. tostring(os.date("%Y-%m-%d %H:%M:%S"))
  end)
  write("---- boot " .. table.concat(parts, "  ") .. " ----", false)
  -- Publish the verdict for whatever instance of this file comes after a
  -- handoff.  `begun` is what tells that instance the launch is already under
  -- way, so its own begin() inherits instead of reading the file back.
  rawset(_G, HANDOFF, {
    begun = true, previousText = previousText, previousClean = previousClean,
    t0 = t0,
  })
end

-- BootTrace.mark(stage) -- record that execution reached `stage`.
--
-- Read the result as "the last line is where it died": if the file ends at
-- "launcher: images loaded" then the launcher's constructor got that far and
-- no further, which is a far tighter answer than any amount of reading the
-- source can give you.
function BootTrace.mark(stage)
  pcall(function()
    if not started then begin() end
    local ms = math.floor((now() - (t0 or now())) * 1000 + 0.5)
    write(("%6d ms  %s"):format(ms, tostring(stage)), true)
    -- upd6: the same line in log.txt (the file players send), once Logger is up
    local Logger = package.loaded["src.core.Logger"]
    if type(Logger) == "table" and Logger.info then pcall(Logger.info, "boot %6d ms  %s", ms, tostring(stage)) end
  end)
end

-- upd6: BootTrace.timed(name, fn, ...) -> fn's results. Times one step that
-- could block the main thread and marks it when it took 20 ms or more, so a
-- "not responding" launch names its culprit in log.txt.
BootTrace.SLOW_MS = 20
function BootTrace.timed(name, fn, ...)
  local t = now()
  local r = { pcall(fn, ...) }
  local ms = (now() - t) * 1000
  if ms >= BootTrace.SLOW_MS then BootTrace.mark(("%s took %d ms"):format(tostring(name), math.floor(ms + 0.5))) end
  if not r[1] then error(r[2], 0) end
  return unpack(r, 2, table.maxn(r))
end

-- Frame counter, so the trace shows whether the loop ran at all and for how
-- long.  Marks the first few frames and then thins out to powers of ten: a
-- process that dies "about a second in" is somewhere between frame 1 and frame
-- 60, and that range is what needs the resolution.
local frames = 0
local NOTABLE = { [1] = true, [2] = true, [3] = true, [10] = true,
                  [30] = true, [60] = true, [120] = true, [300] = true,
                  [600] = true }

function BootTrace.frame()
  frames = frames + 1
  if NOTABLE[frames] then
    BootTrace.mark("frame " .. frames)
  end
end

-- Called from love.quit, so an orderly exit is distinguishable from a
-- disappearance.  A trace with no "clean exit" line and no crash.txt beside it
-- is the signature of a native abort.
function BootTrace.finish()
  BootTrace.mark("clean exit")
  pcall(closeHandle) -- hitch1
end

-- The boot succeeded: the launcher is up, or the game has loaded.
--
-- Without this, "did the last run end cleanly?" is the wrong question to gate
-- the on-screen report on, because the answer is no far more often than a
-- crash happens.  Swiping the app away, Android reclaiming it in the
-- background, pulling the USB cable mid-session -- none of them reach
-- love.quit, so none of them write "clean exit", and every subsequent launch
-- would open with a failure report for a session that was fine.  The report
-- is about failing to BOOT; once we are past that, a later disappearance is
-- not this file's business (a real error still lands in crash.txt and is
-- marked below, so genuine mid-session crashes are still reported).
function BootTrace.booted()
  BootTrace.mark("booted")
end

-- coordfix hang: A STEP OF THE LAUNCH THAT IS NOT NEEDED TO GET IN, and that
-- skips itself where it once stopped the app. Reported with a photo: the tap on
-- the crash report worked, and the launcher hung after "launcher: versions
-- scanned", at every start, for ever. Now each such step leaves its name first;
-- when the last launch ended right there, it is left out for SKIP_DAYS, or until
-- the app is updated (then it gets one more try).
--   BootTrace.step(name, fn, ...) -> true, fn's results | false (left out)
local SKIP_PATH = "launch_skip.txt"
local STEP = "launcher step: "
local SKIP_DAYS = 3
local function engineNow()
  local ok, V = pcall(require, "src.core.Version")
  return ok and type(V) == "table" and tostring(V.engine) or "?"
end
-- the last line of the launch before this one, when that one did not get in
function BootTrace.lastStage()
  if not started then begin() end
  if not previousText or previousClean then return nil end
  local last
  for line in previousText:gmatch("[^\r\n]+") do last = line:match("^%s*%d+ ms%s+(.-)%s*$") or last end
  return last
end
local skips
local function readSkips()
  if skips then return skips end
  skips = {}
  pcall(function()
    for engine, at, name in (love.filesystem.read(SKIP_PATH) or ""):gmatch("([^\t\r\n]+)\t(%d+)\t([^\r\n]+)") do
      local age = os.time() - tonumber(at)
      if engine == engineNow() and age >= 0 and age < SKIP_DAYS * 86400 then skips[name] = tonumber(at) end
    end
  end)
  local last = BootTrace.lastStage()
  local name = last and last:sub(1, #STEP) == STEP and last:sub(#STEP + 1) or nil
  if name and not skips[name] then
    skips[name] = os.time()
    pcall(function()
      local out = {}
      for n, at in pairs(skips) do out[#out + 1] = engineNow() .. "\t" .. at .. "\t" .. n end
      love.filesystem.write(SKIP_PATH, table.concat(out, "\n") .. "\n")
    end)
  end
  return skips
end
function BootTrace.step(name, fn, ...)
  if readSkips()[name] then
    BootTrace.mark("left out (stopped here before): " .. name)
    return false
  end
  BootTrace.mark(STEP .. name)
  return true, fn(...)
end

function BootTrace.path()
  return PATH
end

-- BootTrace.previousRun() -> text|nil, endedCleanly|nil
--
-- nil text means this is a first launch (or the file was unreadable), which is
-- NOT a failure -- do not report anything in that case.
function BootTrace.previousRun()
  if not started then begin() end
  return previousText, previousClean
end

-- The report the player sees on screen after a launch that died: last run's
-- breadcrumbs, plus the tail of crash.txt when a Lua error was caught (that
-- file holds the actual traceback; the trace only holds the stage).  Returns
-- nil when the previous launch ended cleanly or never happened.
function BootTrace.previousFailureReport()
  local text, clean = BootTrace.previousRun()
  if not text or clean then return nil end
  local out = { "PREVIOUS LAUNCH DID NOT FINISH", "", text }
  pcall(function()
    local crash = love.filesystem.read("crash.txt")
    if type(crash) == "string" and crash ~= "" then
      -- Tail only: crash.txt is appended to across runs and the newest entry
      -- is the one that matters on a phone screen.
      if #crash > 1800 then crash = "..." .. crash:sub(-1800) end
      out[#out + 1] = ""
      out[#out + 1] = "---- crash.txt (tail) ----"
      out[#out + 1] = crash
    end
  end)
  return table.concat(out, "\n")
end

return BootTrace
