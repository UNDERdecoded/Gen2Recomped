-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 55: CRASH-SAFE SAVE FILES (players' real saves come first).
--
-- Round 54's worker (SaveQueue42) wrote a save to "<name>.tmp54", then REMOVED
-- the save and renamed the .tmp over it (Windows' rename cannot overwrite): a
-- crash or a power loss between the two left no save at all, only the .tmp.
-- PlusSaveAsync (COLOSSEUM+'s slot state, ROAD's file) has the same pattern.
--
-- M.put(dir, name, data) - the one write every save file goes through now:
--   1. the bytes go to "<name>.tmp55" and are flushed to the disk
--      (FlushFileBuffers on Windows, fsync on Linux / Android / macOS);
--   2. the .tmp55 is read back and must equal the bytes (size + content), and a
--      ".lua" save must still compile (unless the bytes given did not);
--   3. the swap - the previous save stays until the new one is in place:
--        Windows: MoveFileExW(tmp, name, REPLACE_EXISTING | WRITE_THROUGH)
--                 (one atomic replace, no moment without a save);
--        POSIX:   rename(2) (atomic replace);
--        otherwise (no FFI, or the replace failed): the old save is RENAMED to
--        "<name>.bak55", the .tmp55 renamed to the name, then the .bak55
--        removed - if the second rename fails the .bak55 goes back.
-- M.recover(dir) - at boot (ColosseumRuntime.boot, before anything reads a
--   save) every save file with a leftover .tmp55 / .bak55 (or round 54's
--   .tmp54, ROAD's .tmp5): when the save itself is missing, empty or does not
--   compile, the newest COMPLETE candidate takes its place (a .tmp55 that
--   compiles - it was verified before any swap began - else the .bak55, else
--   an old .tmp); when the save is fine the leftovers are removed. Run over the
--   save root and every COLOSSEUM+ slot folder (colosseum_plus/slot*).
--
-- Works in a love.thread (the worker requires this file) and in plain LuaJIT
-- (tests). Test hooks (never set by the game): opt.fault = a step name to stop
-- at as if the process died there; opt.stepDelay = seconds to sleep between
-- the steps and opt.progress(step) called at each (the real-app kill test).
--
-- No game data here.

local M = {}
M.TMP, M.BAK = ".tmp55", ".bak55"
M.OLD = { ".tmp54", ".tmp5" } -- round 54's worker, ROAD round 5's PlusSaveAsync worker
M.PREFIX = "colosseum_"
M.DURABLE = true -- story56: flush to the disk + write-through renames (tests set false: same steps, no disk-speed wait)
M.stats = { puts = 0, replaced = 0, bakSwaps = 0, verifyFails = 0, recovered = 0, cleaned = 0, lastError = nil, recoverLog = {} }

local okFfi, ffi = pcall(require, "ffi")
if not okFfi then ffi = nil end
local IS_WIN = ffi and ffi.os == "Windows" or (not ffi and package.config:sub(1, 1) == "\\")

-- ---- the platform layer -------------------------------------------------------------------------------
local W, P -- Win32 / POSIX function tables (FFI), false when unavailable
local function win()
  if W ~= nil then return W end
  W = false
  if not (ffi and ffi.os == "Windows") then return W end
  local ok = pcall(ffi.cdef, [[
    int __stdcall sw55_MultiByteToWideChar(unsigned int cp, unsigned long fl, const char *s, int n, uint16_t *w, int wn) __asm__("MultiByteToWideChar");
    void * __stdcall sw55_CreateFileW(const uint16_t *name, unsigned long acc, unsigned long share, void *sa, unsigned long disp, unsigned long fl, void *tpl) __asm__("CreateFileW");
    int __stdcall sw55_WriteFile(void *h, const void *buf, unsigned long n, unsigned long *done, void *ov) __asm__("WriteFile");
    int __stdcall sw55_ReadFile(void *h, void *buf, unsigned long n, unsigned long *done, void *ov) __asm__("ReadFile");
    int __stdcall sw55_FlushFileBuffers(void *h) __asm__("FlushFileBuffers");
    int __stdcall sw55_CloseHandle(void *h) __asm__("CloseHandle");
    int __stdcall sw55_GetFileSizeEx(void *h, int64_t *size) __asm__("GetFileSizeEx");
    int __stdcall sw55_MoveFileExW(const uint16_t *from, const uint16_t *to, unsigned long fl) __asm__("MoveFileExW");
    int __stdcall sw55_DeleteFileW(const uint16_t *name) __asm__("DeleteFileW");
    unsigned long __stdcall sw55_GetFileAttributesW(const uint16_t *name) __asm__("GetFileAttributesW");
    int __stdcall sw55_CreateDirectoryW(const uint16_t *name, void *sa) __asm__("CreateDirectoryW");
    int __stdcall sw55_RemoveDirectoryW(const uint16_t *name) __asm__("RemoveDirectoryW");
    unsigned long __stdcall sw55_GetLastError(void) __asm__("GetLastError");
    void __stdcall sw55_Sleep(unsigned long ms) __asm__("Sleep");
  ]])
  if not ok then
    -- declared already in this Lua state (a second copy of this file): the names are ours, so they match
    local ok2 = pcall(function() return ffi.C.sw55_CloseHandle end)
    if not ok2 then return W end
  end
  local C = ffi.C
  -- xbsave1 (user's Xbox: "cannot resolve symbol 'GetFileAttributesW'"): an Xbox / UWP app does not get every Win32 call, and a
  -- missing one raised at its first use: the save worker died, its rescue raised too, and the save was not written. Every call is
  -- looked up here once: one of the core set missing = the plain io way below; only GetFileAttributesW missing = exists() opens.
  local function have(name) return not (M._missing and M._missing[name]) and (pcall(function() return C["sw55_" .. name] end)) end
  for _, name in ipairs({ "MultiByteToWideChar", "CreateFileW", "WriteFile", "ReadFile", "FlushFileBuffers", "CloseHandle", "GetFileSizeEx",
    "MoveFileExW", "DeleteFileW", "CreateDirectoryW", "RemoveDirectoryW", "GetLastError", "Sleep" }) do
    if not have(name) then M.stats.noWin = name; return W end
  end
  local hasAttr = have("GetFileAttributesW")
  local INVALID = ffi.cast("void *", -1)
  local function wide(s)
    local n = C.sw55_MultiByteToWideChar(65001, 0, s, #s, nil, 0)
    local buf = ffi.new("uint16_t[?]", n + 1)
    if n > 0 then C.sw55_MultiByteToWideChar(65001, 0, s, #s, buf, n) end
    buf[n] = 0
    return buf
  end
  W = {}
  function W.write(path, data, cut)
    local h = C.sw55_CreateFileW(wide(path), 0x40000000, 0, nil, 2, 0x80, nil) -- GENERIC_WRITE, CREATE_ALWAYS, NORMAL
    if h == INVALID or h == nil then return false, "CreateFileW " .. tonumber(C.sw55_GetLastError()) end
    local n = cut or #data
    local done = ffi.new("unsigned long[1]")
    local off, okAll = 0, true
    while off < n do
      if C.sw55_WriteFile(h, ffi.cast("const char *", data) + off, n - off, done, nil) == 0 or done[0] == 0 then okAll = false; break end
      off = off + done[0]
    end
    if cut then C.sw55_CloseHandle(h); return false, "fault" end -- (test: the process "died" mid-write: half the bytes, no flush)
    local okF = not M.DURABLE or C.sw55_FlushFileBuffers(h) ~= 0 -- story56: (tests: M.DURABLE = false, no disk-speed dependency)
    local flushErr = (not okF) and tonumber(C.sw55_GetLastError()) or nil -- story56
    if not okF and okAll then okF = C.sw55_FlushFileBuffers(h) ~= 0 end -- story56: the flush once more
    local okC = C.sw55_CloseHandle(h) ~= 0
    if not (okAll and okC) then return false, "WriteFile/Close " .. tonumber(C.sw55_GetLastError()) end -- story56: (was "WriteFile/Flush")
    -- story56: written and closed but not flushed (FlushFileBuffers failed, e.g. 483 on a busy disk): the bytes are in
    -- the system's cache; put() reads them back and swaps by the .bak protocol, KEEPING the .bak55 (boot recovery)
    if not okF then M.stats.flushFails = (M.stats.flushFails or 0) + 1; M.stats.lastError = "Flush " .. tostring(flushErr); return true, "noflush" end -- story56
    return true
  end
  function W.read(path)
    local h = C.sw55_CreateFileW(wide(path), 0x80000000, 1, nil, 3, 0x80, nil) -- GENERIC_READ, SHARE_READ, OPEN_EXISTING
    if h == INVALID or h == nil then return nil end
    local sz = ffi.new("int64_t[1]")
    if C.sw55_GetFileSizeEx(h, sz) == 0 then C.sw55_CloseHandle(h); return nil end
    local n = tonumber(sz[0])
    local buf = ffi.new("char[?]", math.max(1, n))
    local done = ffi.new("unsigned long[1]")
    local off = 0
    while off < n do
      if C.sw55_ReadFile(h, buf + off, n - off, done, nil) == 0 or done[0] == 0 then break end
      off = off + done[0]
    end
    C.sw55_CloseHandle(h)
    return ffi.string(buf, off)
  end
  function W.replace(from, to) return C.sw55_MoveFileExW(wide(from), wide(to), 0x1 + (M.DURABLE and 0x8 or 0)) ~= 0 end -- REPLACE_EXISTING | WRITE_THROUGH (story56: tests without)
  function W.rename(from, to) return C.sw55_MoveFileExW(wide(from), wide(to), M.DURABLE and 0x8 or 0) ~= 0 end
  function W.remove(path) return C.sw55_DeleteFileW(wide(path)) ~= 0 end
  function W.exists(path)
    if hasAttr then return C.sw55_GetFileAttributesW(wide(path)) ~= 0xFFFFFFFF end
    local h = C.sw55_CreateFileW(wide(path), 0x80000000, 3, nil, 3, 0x80, nil) -- xbsave1
    if h == INVALID or h == nil then return false end
    C.sw55_CloseHandle(h)
    return true
  end
  function W.mkdir(path) return C.sw55_CreateDirectoryW(wide(path), nil) ~= 0 end
  function W.rmdir(path) return C.sw55_RemoveDirectoryW(wide(path)) ~= 0 end
  function W.sleep(s) C.sw55_Sleep(math.floor(s * 1000)) end
  return W
end

local function posix()
  if P ~= nil then return P end
  P = false
  if not ffi or ffi.os == "Windows" then return P end
  local flags = ffi.os == "OSX" and { creat = 0x200, trunc = 0x400 } or ffi.os == "Linux" and { creat = 0x40, trunc = 0x200 } or nil
  if not flags then return P end
  local ok = pcall(ffi.cdef, [[
    int sw55_open(const char *p, int fl, int mode) __asm__("open");
    long sw55_write(int fd, const void *b, unsigned long n) __asm__("write");
    int sw55_fsync(int fd) __asm__("fsync");
    int sw55_close(int fd) __asm__("close");
  ]])
  if not ok and not pcall(function() return ffi.C.sw55_fsync end) then return P end
  local C = ffi.C
  P = {}
  function P.write(path, data, cut)
    local fd = C.sw55_open(path, 1 + flags.creat + flags.trunc, 420) -- O_WRONLY|O_CREAT|O_TRUNC, 0644
    if fd < 0 then return false, "open" end
    local n, off = cut or #data, 0
    while off < n do
      local w = tonumber(C.sw55_write(fd, ffi.cast("const char *", data) + off, n - off))
      if w <= 0 then break end
      off = off + w
    end
    if cut then C.sw55_close(fd); return false, "fault" end
    local okS = not M.DURABLE or C.sw55_fsync(fd) == 0 -- story56
    local okC = C.sw55_close(fd) == 0
    if off < n or not okS or not okC then return false, "write/fsync" end
    return true
  end
  return P
end

local function sleep(s)
  if not s or s <= 0 then return end
  local w = win()
  if w then w.sleep(s) return end
  if love and love.timer and love.timer.sleep then love.timer.sleep(s) return end
  local t = os.clock() + s
  while os.clock() < t do end
end

-- plain io.* fallbacks
local function ioWrite(path, data, cut)
  local h = io.open(path, "wb")
  if not h then return false, "io.open" end
  local okW = h:write(cut and data:sub(1, cut) or data)
  if cut then h:close(); return false, "fault" end
  local okF = h:flush()
  local okC = h:close()
  if not (okW and okF and okC) then return false, "io.write" end
  return true
end
local function ioRead(path)
  local h = io.open(path, "rb")
  if not h then return nil end
  local s = h:read("*a")
  h:close()
  return s
end

function M.writeRaw(path, data, cut)
  local w = win() or posix()
  if w and w.write then return w.write(path, data, cut) end
  return ioWrite(path, data, cut)
end
function M.read(path)
  local w = win()
  if w then return w.read(path) end
  return ioRead(path)
end
function M.exists(path)
  local w = win()
  if w then local okE, r = pcall(w.exists, path); if okE then return r end end -- xbsave1
  local h = io.open(path, "rb")
  if h then h:close(); return true end
  return false
end
function M.remove(path)
  local w = win()
  if w then return w.remove(path) end
  return os.remove(path) and true or false
end
-- a plain rename (the target must not exist on Windows)
function M.rename(from, to)
  local w = win()
  if w then return w.rename(from, to) end
  return os.rename(from, to) and true or false
end
-- an atomic replace where the platform has one: nil = not available here (use the .bak swap)
function M.replace(from, to)
  local w = win()
  if w then return w.replace(from, to) end
  if posix() or not IS_WIN then return os.rename(from, to) and true or false end -- rename(2) replaces atomically
  return nil
end
function M.mkdir(path)
  local w = win()
  if w then return w.mkdir(path) end
  return os.execute(('mkdir "%s" 2>/dev/null'):format(path)) == 0
end
function M.rmdir(path)
  local w = win()
  if w then return w.rmdir(path) end
  return os.remove(path) and true or false
end

-- ---- what counts as a complete save ------------------------------------------------------------------
-- a ".lua" save must compile (every save file is "return { ... }" style Lua); anything else must be non-empty
function M.valid(name, bytes)
  if type(bytes) ~= "string" or #bytes == 0 then return false end
  if name:match("%.lua$") then
    local load = loadstring or load
    return load(bytes) ~= nil
  end
  return true
end

-- ---- the write ---------------------------------------------------------------------------------------
-- xbsave1: THE LAST WAY, for a system where neither the Win32 calls nor plain renames work in the save folder (Xbox): LOVE's own
-- file calls. The save that is there is copied to .bak55 first and read back, so a write cut half way is put right at the next start.
function M.loveWrite(dir, name, data)
  local fs = love and love.filesystem
  if not (fs and fs.write and fs.read and fs.getSaveDirectory) then return false, "no love.filesystem" end
  local root = tostring(fs.getSaveDirectory()):gsub("\\", "/"):gsub("/+$", "")
  local d = tostring(dir):gsub("\\", "/"):gsub("/+$", "")
  if d:sub(1, #root):lower() ~= root:lower() then return false, "not the save folder" end
  local rel = d:sub(#root + 2)
  rel = (rel ~= "" and rel .. "/" or "") .. name
  local old = fs.getInfo and fs.getInfo(rel) and fs.read(rel) or nil
  if type(old) == "string" and M.valid(name, old) then
    if not fs.write(rel .. M.BAK, old) or fs.read(rel .. M.BAK) ~= old then return false, "love bak" end
  end
  if not fs.write(rel, data) or fs.read(rel) ~= data then
    if type(old) == "string" then fs.write(rel, old) end
    return false, "love write"
  end
  if fs.remove then fs.remove(rel .. M.BAK); fs.remove(rel .. M.TMP) end
  M.stats.loveWrites = (M.stats.loveWrites or 0) + 1
  return true
end

-- returns true (written), or false + reason; opt (tests): fault / stepDelay / progress / forceBak
function M.put(dir, name, data, opt)
  local okP, r, why = pcall(M.put0, dir, name, data, opt) -- xbsave1: never an error out of here
  if okP and (r or why == "fault") then return r, why end
  if not okP then M.stats.lastError = tostring(r) end
  if IS_WIN and not (opt and opt.fault) then
    local okL, l, lw = pcall(M.loveWrite, dir, name, data)
    if okL and l then return true end
    if okL and not okP then why = lw end
  end
  return false, okP and why or why or tostring(r)
end
function M.put0(dir, name, data, opt)
  opt = opt or {}
  M.stats.puts = M.stats.puts + 1
  local path = dir .. "/" .. name
  local tmp, bak = path .. M.TMP, path .. M.BAK
  local function step(s)
    if opt.progress then pcall(opt.progress, s, name) end
    sleep(opt.stepDelay)
    return opt.fault == s
  end
  local dataOk = M.valid(name, data)
  if step("begin") then return false, "fault" end
  -- 1. the .tmp, flushed
  local ok, err = M.writeRaw(tmp, data, opt.fault == "tmp_partial" and math.floor(#data / 2) or nil)
  if opt.fault == "flush_fail" and ok then err = "noflush" end -- story56: test: FlushFileBuffers failed
  local unflushed = ok and err == "noflush" -- story56
  if not ok then
    if err ~= "fault" then M.remove(tmp) end
    M.stats.lastError = err
    return false, err
  end
  if step("tmp_written") then return false, "fault" end
  -- 2. verified: the same bytes, and a .lua save still compiles
  local back = M.read(tmp)
  if back ~= data or (dataOk and not M.valid(name, back)) then
    M.stats.verifyFails = M.stats.verifyFails + 1
    M.stats.lastError = "verify " .. name
    M.remove(tmp)
    return false, "verify"
  end
  if step("tmp_verified") then return false, "fault" end
  -- 3. the swap
  if not opt.forceBak and not unflushed then -- story56: an unflushed .tmp55 goes by the .bak swap (the .bak55 is kept)
    local r = M.replace(tmp, path)
    if r then
      M.stats.replaced = M.stats.replaced + 1
      if step("swapped") then return false, "fault" end
      return true
    end
  end
  -- the .bak swap: the old save is never removed before the new one is in place
  M.stats.bakSwaps = M.stats.bakSwaps + 1
  local hadOld = M.exists(path)
  if hadOld then
    if M.exists(bak) then M.remove(bak) end
    if not M.rename(path, bak) then M.remove(tmp); M.stats.lastError = "rename old"; return false, "rename old" end
  end
  if step("old_to_bak") then return false, "fault" end
  if not M.rename(tmp, path) then
    if hadOld then M.rename(bak, path) end
    M.remove(tmp)
    M.stats.lastError = "rename tmp"
    return false, "rename tmp"
  end
  if step("tmp_to_name") then return false, "fault" end
  if hadOld and not unflushed then M.remove(bak) end -- story56: unflushed: the old save stays as .bak55 until the next boot's recovery finds the new one complete
  if unflushed then M.stats.keptBak = (M.stats.keptBak or 0) + 1 end -- story56
  step("bak_removed")
  return true
end

-- ---- boot recovery -----------------------------------------------------------------------------------
local function suffixes()
  local s = { M.TMP, M.BAK }
  for _, o in ipairs(M.OLD) do s[#s + 1] = o end
  return s
end

-- one folder: items = its file names (from love.filesystem.getDirectoryItems or a test); returns the actions taken
-- newer(base) (xbsave1, recoverAll): true when the .tmp55 was written after the save: a complete newer save whose swap never came
function M.recoverDir(dir, items, log, anyName, newer)
  log = log or M.stats.recoverLog
  local groups = {}
  for _, it in ipairs(items or {}) do
    for _, sfx in ipairs(suffixes()) do
      if #it > #sfx and it:sub(-#sfx) == sfx then
        local base = it:sub(1, -#sfx - 1)
        if anyName or base:sub(1, #M.PREFIX) == M.PREFIX then -- (a + slot folder: its plus_state.lua too)
          groups[base] = groups[base] or {}
          groups[base][sfx] = true
        end
        break
      end
    end
  end
  local actions = {}
  local names = {}
  for base in pairs(groups) do names[#names + 1] = base end
  table.sort(names)
  for _, base in ipairs(names) do
    local g = groups[base]
    local path = dir .. "/" .. base
    local main = M.read(path)
    local act
    if M.valid(base, main) and newer and g[M.TMP] and newer(base) then
      local tmp = M.read(path .. M.TMP)
      if tmp ~= main and M.valid(base, tmp) then
        local ok = M.put(dir, base, tmp)
        if ok then M.stats.recovered = M.stats.recovered + 1; main = tmp; log[#log + 1] = base .. ": a newer complete save was waiting -> taken"; if not M.exists(path .. M.TMP) then g[M.TMP] = nil end end
      end
    end
    if not M.valid(base, main) then
      -- the newest complete candidate: the .tmp55 (verified before the swap began), then the .bak55, then old .tmps
      local order = { M.TMP, M.BAK }
      for _, o in ipairs(M.OLD) do order[#order + 1] = o end
      for _, sfx in ipairs(order) do
        if g[sfx] and M.valid(base, M.read(path .. sfx)) then
          local moved = M.replace(path .. sfx, path) -- (atomic where the platform has it)
          if not moved then
            if main ~= nil then M.remove(path) end
            moved = M.rename(path .. sfx, path)
          end
          if moved then
            act = ("%s: save %s -> restored from %s"):format(base, main == nil and "missing" or (#main == 0 and "empty" or "broken"), sfx)
            M.stats.recovered = M.stats.recovered + 1
            g[sfx] = nil
          end
          break
        end
      end
      if not act then act = ("%s: save %s, no complete copy to restore"):format(base, main == nil and "missing" or "broken") end
    else
      act = base .. ": save fine"
    end
    -- leftovers go (a save that could not be restored keeps them for a later look)
    if M.valid(base, M.read(path)) then
      for sfx in pairs(g) do
        if M.remove(path .. sfx) then M.stats.cleaned = M.stats.cleaned + 1 end
      end
      act = act .. ", leftovers removed"
    end
    actions[#actions + 1] = act
    log[#log + 1] = act
  end
  return actions
end

-- the save root and every COLOSSEUM+ slot folder (needs love.filesystem; raw paths through the save directory)
function M.recoverAll()
  if not (love and love.filesystem and love.filesystem.getSaveDirectory and love.filesystem.getDirectoryItems) then return {} end
  local okD, root = pcall(love.filesystem.getSaveDirectory)
  if not okD or type(root) ~= "string" or root == "" then return {} end
  local all = {}
  local function one(rel)
    local okI, items = pcall(love.filesystem.getDirectoryItems, rel)
    if not okI or type(items) ~= "table" then return end
    -- only folders PhysFS finds in the save directory itself (not the game's own files)
    if rel ~= "" and love.filesystem.getRealDirectory then
      local okR, r = pcall(love.filesystem.getRealDirectory, rel)
      if okR and r ~= root then return end
    end
    local dir = rel == "" and root or (root .. "/" .. rel)
    for _, a in ipairs(M.recoverDir(dir, items, nil, rel ~= "", function(base)
      local p = (rel == "" and "" or rel .. "/") .. base
      local a, b = love.filesystem.getInfo(p .. M.TMP), love.filesystem.getInfo(p)
      return a and b and tonumber(a.modtime) and tonumber(b.modtime) and a.modtime > b.modtime
    end)) do all[#all + 1] = (rel == "" and "" or rel .. "/") .. a end
  end
  one("")
  local okS, slots = pcall(love.filesystem.getDirectoryItems, "colosseum_plus")
  if okS and type(slots) == "table" then
    for _, s in ipairs(slots) do if s:match("^slot") then one("colosseum_plus/" .. s) end end
  end
  if #all > 0 then
    pcall(function() require("src.core.Logger").info("colosseum save recovery: %s", table.concat(all, "; ")) end)
  end
  return all
end

return M
