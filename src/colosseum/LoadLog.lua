-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM LOAD LOG + CRASH LOG (xbox round 1).
--
-- User report (Xbox): after the opening movie the screen stays black for minutes, then COLOSSEUM+ closes. On a
-- console nobody can read stdout, and an out-of-memory kill or a driver fault reaches no Lua handler, so the only
-- evidence that survives such a crash is what was ALREADY on disk. This module writes it as the game goes:
--
--   colosseum_load.txt       this session: a header (OS, renderer, JIT, save folder, memory) and one line per LOAD
--                            STEP (time since the session started, the step, the Lua heap and the texture memory).
--                            Each line is an open-append-close: the file is current even if the next instruction
--                            kills the process. The LAST line is the step the session did not get past.
--   colosseum_load_prev.txt  the previous session's log when that session never reached "SESSION END" (it was
--                            killed or crashed): kept so the next launch cannot overwrite the evidence.
--   colosseum_crash.txt      a Lua error caught by the runtime (ColosseumRuntime's error screen): time, the last load
--                            step, memory, renderer and the traceback. Appended (newest last), capped in size.
--
-- All three are in the game's save folder (love.filesystem.getSaveDirectory(); on Xbox the package's
-- LocalState\<identity>\ folder, reachable from the Xbox Device Portal's File explorer).
--
-- Fine-grained steps (one per model / texture) are only remembered in memory (M.fine) and written with the next
-- coarse step or into the crash file, so a room with hundreds of textures does not cost hundreds of file writes.
-- Everything here is pcall'd: a logger that can raise would turn a load into the crash it exists to explain.

local M = {}
M.ON = true
M.FILE = "colosseum_load.txt"
M.PREV = "colosseum_load_prev.txt"
M.CRASH = "colosseum_crash.txt"
M.CRASH_MAX = 64 * 1024 -- the crash file keeps its newest part
M.END = "SESSION END"
M.last = nil   -- the last coarse step
M.fine = nil   -- the last fine step (in memory)
M.t0 = nil
M.lines = 0
M.MAX_LINES = 4000 -- one session's log is capped (a long session's room changes)
M.stats = { steps = 0, writes = 0, crashes = 0 }

local function now()
  if love and love.timer and love.timer.getTime then return love.timer.getTime() end
  return os.clock()
end

local function fsOk() return love and love.filesystem and love.filesystem.append and love.filesystem.write end

-- pure: one log line
function M.format(t, step, heapMb, texMb, fine)
  local s = ("%9.2f s  %-48s heap %7.1f MB  tex %7.1f MB"):format(t or 0, tostring(step), heapMb or 0, texMb or 0)
  if fine then s = s .. "  (last: " .. tostring(fine) .. ")" end
  return s
end

-- pure: did a log text reach its end mark?
function M.finished(text) return type(text) == "string" and text:find(M.END, 1, true) ~= nil end

-- the memory numbers a line carries
function M.memory()
  local heap = collectgarbage("count") / 1024
  local tex = 0
  pcall(function() local st = love.graphics.getStats(); tex = (st.texturememory or 0) / 1048576 end)
  return heap, tex
end

-- the process' own memory where the OS answers (Windows desktop; a UWP package may refuse: nil)
function M.processMb()
  local ok, mb = pcall(function()
    local ffi = require("ffi")
    if ffi.os ~= "Windows" then return nil end
    pcall(ffi.cdef, [[
      typedef struct { unsigned long cb; unsigned long PageFaultCount; size_t PeakWorkingSetSize; size_t WorkingSetSize;
        size_t QuotaPeakPagedPoolUsage; size_t QuotaPagedPoolUsage; size_t QuotaPeakNonPagedPoolUsage; size_t QuotaNonPagedPoolUsage;
        size_t PagefileUsage; size_t PeakPagefileUsage; size_t PrivateUsage; } colo_pmc_ex;
      void* GetCurrentProcess(void);
      int K32GetProcessMemoryInfo(void* p, colo_pmc_ex* c, unsigned long cb);
    ]])
    local c = ffi.new("colo_pmc_ex")
    c.cb = ffi.sizeof(c)
    if ffi.C.K32GetProcessMemoryInfo(ffi.C.GetCurrentProcess(), c, c.cb) == 0 then return nil end
    return tonumber(c.PrivateUsage) / 1048576, tonumber(c.PeakPagefileUsage) / 1048576
  end)
  if ok then return mb end
  return nil
end

-- One handle kept open for the session: a write + flush per line. (MEASURED: love.filesystem.append - an open,
-- write and close per call - cost 0.5 - 1.0 s per line on a Windows desktop with on-access virus scanning; the
-- flushed handle costs nothing and the line is in the OS's hands even if the process is killed right after.)
local handle = nil
local function openLog(mode, text)
  if handle then pcall(handle.close, handle); handle = nil end
  local ok, f = pcall(love.filesystem.newFile, M.FILE, mode)
  if ok and f then
    handle = f
    if text then pcall(f.write, f, text); pcall(f.flush, f) end
    return true
  end
  if text then pcall(mode == "w" and love.filesystem.write or love.filesystem.append, M.FILE, text) end
  return false
end
local function append(line)
  if not (M.ON and fsOk()) then return end
  if M.lines >= M.MAX_LINES then return end
  M.lines = M.lines + 1
  M.stats.writes = M.stats.writes + 1
  if handle then
    local ok = pcall(handle.write, handle, line .. "\n")
    if ok then pcall(handle.flush, handle); return end
    pcall(handle.close, handle); handle = nil
  end
  openLog("a", line .. "\n")
end

-- the header: one launch of the Colosseum runtime (ColosseumRuntime.boot)
function M.begin(what)
  if not (M.ON and fsOk()) then return end
  if handle then pcall(handle.close, handle); handle = nil end -- (a second Colosseum launch in the same process)
  M.t0 = now()
  M.last, M.fine, M.lines = nil, nil, 0
  M.previous = nil
  pcall(function()
    local prior = love.filesystem.read(M.FILE)
    if type(prior) == "string" and prior ~= "" and not M.finished(prior) then
      love.filesystem.write(M.PREV, prior)
      local lastLine
      for l in prior:gmatch("[^\n]+") do if l:find(" s  ", 1, true) then lastLine = l end end
      M.previous = { last = lastLine, path = M.PREV }
    end
  end)
  local parts = { "---- Pokemon Colosseum load log ----", "date: " .. tostring(os.date and os.date("%Y-%m-%d %H:%M:%S") or "?"),
    "what: " .. tostring(what or "boot") }
  pcall(function() parts[#parts + 1] = "os: " .. tostring(love.system.getOS()) .. "  cpus: " .. tostring(love.system.getProcessorCount()) end)
  pcall(function() local v = require("src.core.Version"); parts[#parts + 1] = "build: " .. tostring(v.engine or v.VERSION or v.version) end)
  pcall(function()
    local n, v, vendor, dev = love.graphics.getRendererInfo()
    parts[#parts + 1] = ("renderer: %s | %s | %s | %s"):format(tostring(n), tostring(v), tostring(vendor), tostring(dev))
    local lim = love.graphics.getSystemLimits()
    parts[#parts + 1] = ("limits: texturesize %s, multicanvas %s, msaa %s"):format(tostring(lim.texturesize), tostring(lim.multicanvas), tostring(lim.canvasmsaa))
  end)
  pcall(function() parts[#parts + 1] = "jit: " .. tostring(jit and jit.status and jit.status()) .. "  " .. tostring(jit and jit.version) end)
  pcall(function() parts[#parts + 1] = "save folder: " .. tostring(love.filesystem.getSaveDirectory()) end)
  pcall(function()
    local GS = require("src.colosseum.GfxSettings")
    local d = GS.doc and GS.doc()
    if type(d) == "table" then parts[#parts + 1] = ("graphics: preset %s, nextgen %s, texQuality %s, shaderWarm %s"):format(tostring(d.preset),
      tostring(d.nextgen), tostring(d.texQuality), tostring(d.shaderWarm)) end
  end)
  do local p, peak = M.processMb(); if p then parts[#parts + 1] = ("process: private %.0f MB (peak %.0f MB)"):format(p, peak or 0) end end
  if M.previous then parts[#parts + 1] = "PREVIOUS SESSION DID NOT FINISH - last step: " .. tostring(M.previous.last) .. " (kept in " .. M.PREV .. ")" end
  openLog("w", table.concat(parts, "\n") .. "\n")
  M.step("boot")
end

-- a coarse step: written now (with the last fine step since the previous coarse one)
function M.step(name)
  if not M.ON then return end
  M.stats.steps = M.stats.steps + 1
  if not M.t0 then M.t0 = now() end
  local heap, tex = M.memory()
  M.last = tostring(name)
  append(M.format(now() - M.t0, M.last, heap, tex, M.fine))
  M.fine = nil
end

-- a fine step: kept in memory only
function M.fineStep(name) M.fine = name end

-- the session ends normally (back to the launcher / the app closes)
function M.finish(why)
  if not M.ON then return end
  M.step(M.END .. (why and (" (" .. tostring(why) .. ")") or ""))
end

-- a Lua error the runtime caught (Host:_fail): the crash file gets the traceback and where the load was
function M.fail(what, err)
  if not (M.ON and fsOk()) then return end
  M.stats.crashes = M.stats.crashes + 1
  pcall(function()
    local heap, tex = M.memory()
    local parts = { "---- " .. tostring(os.date and os.date("%Y-%m-%d %H:%M:%S") or "?") .. " ----",
      "error in: " .. tostring(what), "last load step: " .. tostring(M.last), "last detail: " .. tostring(M.fine),
      ("memory: Lua heap %.1f MB, textures %.1f MB"):format(heap, tex) }
    local p = M.processMb(); if p then parts[#parts + 1] = ("process: private %.0f MB"):format(p) end
    pcall(function() parts[#parts + 1] = "os: " .. tostring(love.system.getOS()) .. ", renderer: " .. table.concat({ love.graphics.getRendererInfo() }, " | ") end)
    pcall(function() parts[#parts + 1] = "jit: " .. tostring(jit and jit.status and jit.status()) end)
    parts[#parts + 1] = ""
    parts[#parts + 1] = tostring(err)
    parts[#parts + 1] = ""
    local text = table.concat(parts, "\n") .. "\n"
    local old = love.filesystem.read(M.CRASH)
    if type(old) == "string" and #old + #text > M.CRASH_MAX then
      old = old:sub(-(M.CRASH_MAX - #text))
      love.filesystem.write(M.CRASH, old .. text)
    else
      love.filesystem.append(M.CRASH, text)
    end
    -- the app-wide crash.txt too (main.lua's handler only sees errors that reach LOVE)
    love.filesystem.append("crash.txt", "---- colosseum ----\n" .. text)
  end)
  M.step("ERROR in " .. tostring(what))
end

-- for the error screen: where the files are
function M.where()
  local dir = "?"
  pcall(function() dir = love.filesystem.getSaveDirectory() end)
  return dir, M.CRASH, M.FILE
end

return M
