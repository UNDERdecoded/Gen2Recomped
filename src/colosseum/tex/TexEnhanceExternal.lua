-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE OPTIONAL EXTERNAL UPSCALER (texture round 1): an ESRGAN-family command
-- line tool the PLAYER installs (realesrgan-ncnn-vulkan), either one they
-- already have (its path typed in the ENHANCE TEXTURES screen) or the
-- official Real-ESRGAN release fetched by the screen when they ask for it.
-- Nothing of it is shipped in the repo or a package.
--
-- Runner: the pre-processed textures (TexEnhance.prep) are written as PNGs
-- (alpha 1, a MARGIN of the texture's own wrap around them so tiling textures
-- come back seamless) to <store>/enhanced/ext_tmp/in, the tool runs once per
-- chunk on the folder (in a LOVE thread, so the screen keeps drawing), the
-- results are read back, cropped and handed to TexEnhance.finish (alpha + PBR)
-- exactly like the built-in path's.
--
-- Download (only after the player confirms size, source and licence):
--   * a pinned URL and a pinned SHA-256 per OS (TOOLS); an OS without a
--     pinned hash is "not available yet", phones are not offered;
--   * curl (the launcher's own transport, HostShell) in a thread, in ranged
--     chunks: progress, cancel between chunks, resume from the partial file,
--     each chunk retried; a server that ignores ranges is taken whole;
--   * the SHA-256 of the whole file must match or nothing is unpacked or run
--     (the file is deleted);
--   * unpacked with LOVE's own zip mount into <save>/tools/realesrgan/, the
--     tool marked executable on Unix; REMOVE TOOL deletes it again.

local External = {}

External.MARGIN = 8
External.CHUNK_BYTES = 4 * 1048576
External.SAVE_DIR = "tools/realesrgan/"
External.PART = "tools/realesrgan_download.part"
External.ZIP = "tools/realesrgan_download.zip"
External.LICENCE_URL = "https://github.com/xinntao/Real-ESRGAN/blob/master/LICENSE"
External.SOURCE = "github.com/xinntao/Real-ESRGAN"

-- pinned per OS (love.system.getOS names). Hashes are pinned only after being
-- checked on the real file; an empty hash = "not available yet".
External.TOOLS = {
  Windows = {
    url = "https://github.com/xinntao/Real-ESRGAN/releases/download/v0.2.5.0/realesrgan-ncnn-vulkan-20220424-windows.zip",
    sha256 = "abc02804e17982a3be33675e4d471e91ea374e65b70167abc09e31acb412802d",
    size = 45474481, exe = "realesrgan-ncnn-vulkan.exe",
  },
  ["OS X"] = {
    url = "https://github.com/xinntao/Real-ESRGAN/releases/download/v0.2.5.0/realesrgan-ncnn-vulkan-20220424-macos.zip",
    sha256 = "", exe = "realesrgan-ncnn-vulkan",
  },
  Linux = {
    url = "https://github.com/xinntao/Real-ESRGAN/releases/download/v0.2.5.0/realesrgan-ncnn-vulkan-20220424-ubuntu.zip",
    sha256 = "", exe = "realesrgan-ncnn-vulkan",
  },
}

External.NOTICE = {
  "Real-ESRGAN is not part of this program. If you choose to download it, it",
  "comes straight from its authors' official release on GitHub",
  "(" .. "github.com/xinntao/Real-ESRGAN" .. ", release v0.2.5.0) and is stored",
  "only on this device. Its code and released models are under the",
  "BSD 3-Clause licence:",
  "  Copyright (c) 2021, Xintao Wang. All rights reserved.",
  "Redistribution and use are permitted provided the copyright notice, the",
  "list of conditions and the disclaimer are kept; the software is provided",
  "\"as is\", without any warranty. Full text: " .. "github.com/xinntao/Real-ESRGAN/blob/master/LICENSE",
}

-- test / harness override (never set by the UI): { url = ..., sha256 = ..., size = ... }
External.override = nil

local function osName()
  return (love and love.system and love.system.getOS and love.system.getOS()) or "Unknown"
end

-- the pinned entry for this OS (or nil, why)
function External.toolFor(os_)
  os_ = os_ or osName()
  if os_ == "Android" or os_ == "iOS" then return nil, "not offered on phones (no build exists)" end
  local t = External.TOOLS[os_]
  if not t then return nil, "no build for " .. tostring(os_) end
  local o = External.override
  if o then
    local c = {}
    for k, v in pairs(t) do c[k] = v end
    for k, v in pairs(o) do c[k] = v end
    t = c
  end
  if type(t.sha256) ~= "string" or not t.sha256:match("^%x+$") or #t.sha256 ~= 64 then
    return nil, "not available yet (no pinned checksum)", t
  end
  return t
end

-- shell quoting (pure; os_ = "Windows" or other)
function External.quote(s, os_)
  s = tostring(s)
  if (os_ or osName()) == "Windows" then return '"' .. s:gsub('"', '') .. '"' end
  return "'" .. s:gsub("'", "'\\''") .. "'"
end

-- cmd.exe strips the first and last quote of a command that starts with one
function External.wrapCmd(cmd, os_)
  if (os_ or osName()) == "Windows" then return '"' .. cmd .. '"' end
  return cmd
end

-- the tool's command line for a folder (pure)
function External.command(exe, inDir, outDir, model, os_)
  local dir = exe:match("^(.*)[/\\][^/\\]+$") or "."
  local q = function(s) return External.quote(s, os_) end
  return External.wrapCmd(q(exe) .. " -i " .. q(inDir) .. " -o " .. q(outDir) .. " -n " .. tostring(model)
    .. " -s 4 -m " .. q(dir .. "/models") .. " -f png", os_) .. " 2>&1"
end

local function fileExists(p)
  if type(p) ~= "string" or p == "" then return false end
  local f = io.open(p, "rb")
  if f then f:close(); return true end
  return false
end
External.fileExists = fileExists

-- the downloaded copy's exe (absolute) when it is there
function External.downloadedExe()
  if not (love and love.filesystem) then return nil end
  if External.installedExe and fileExists(External.installedExe) then return External.installedExe end
  local t = External.TOOLS[osName()]
  if not t then return nil end
  local rel = External.SAVE_DIR .. t.exe
  if love.filesystem.getInfo(rel, "file") then return love.filesystem.getSaveDirectory() .. "/" .. rel end
  return nil
end

-- the tool to use: the typed path, else the downloaded copy; nil when none
function External.exe(settings)
  local p = settings and settings.toolPath
  if type(p) == "string" and p ~= "" and fileExists(p) then return p end
  return External.downloadedExe()
end

-- which of the known models sit next to the exe
function External.models(exe)
  local out = {}
  if not exe then return out end
  local dir = (exe:match("^(.*)[/\\][^/\\]+$") or ".") .. "/models/"
  for _, m in ipairs(require("src.colosseum.tex.TexEnhanceStore").MODELS) do
    if (fileExists(dir .. m .. ".param") and fileExists(dir .. m .. ".bin"))
        or (fileExists(dir .. m .. "-x4.param") and fileExists(dir .. m .. "-x4.bin")) then out[#out + 1] = m end
  end
  return out
end

-- ---- running the tool in a thread ------------------------------------------------------------------
local RUN_THREAD = [[
local cmd, ch = ...
local p = io.popen(cmd, "r")
local out = p and p:read("*a") or "could not start"
if p then p:close() end
ch:push(out or "")
]]

-- start cmd in a thread; returns a poll function -> nil (running) | output string
function External.spawn(cmd)
  local ch = love.thread.newChannel()
  local th = love.thread.newThread(RUN_THREAD)
  th:start(cmd, ch)
  return function()
    local v = ch:pop()
    if v then return v end
    local err = th:getError()
    if err then return "thread error: " .. err end
    return nil
  end, th
end

-- the per-size subfolder name (pure)
function External.sizeKey(w, h) return ("%dx%d"):format(w, h) end

local Runner = {}
Runner.__index = Runner

-- opts: exe, tmpDir (absolute, real), log
function External.newRunner(opts)
  return setmetatable({ exe = opts.exe, tmp = opts.tmpDir, log = opts.log or print, maxSeconds = opts.maxSeconds or 3600 }, Runner)
end

local function rmFiles(dir, names)
  for _, n in ipairs(names) do os.remove(dir .. "/" .. n) end
end

-- batch: { {hash, plan, pre (rgba16f canvas, wrap set)} }; yieldFn() -> cancelled
-- returns results[hash] = { canvas, seconds } | { error }
function Runner:run(batch, settings, yieldFn)
  local TE = require("src.colosseum.tex.TexEnhance")
  local Net = require("src.colosseum.tex.TexEnhanceNet")
  local Store = require("src.colosseum.tex.TexEnhanceStore")
  local inRoot, outRoot = self.tmp .. "/in", self.tmp .. "/out"
  Store.mkdirs(inRoot); Store.mkdirs(outRoot)
  local M = External.MARGIN
  local names = {}
  local px = 0
  -- texture round 3: ONE TOOL RUN PER INPUT SIZE. realesrgan-ncnn-vulkan
  -- v0.2.5.0 given a folder of mixed sizes returned noise / black for every
  -- image after the first size change on this PC (RTX 3060, driver 591.86;
  -- the same files one by one, or a folder of one size, came back right).
  local groups, order = {}, {}
  for _, b in ipairs(batch) do
    local key = External.sizeKey(b.plan.w + 2 * M, b.plan.h + 2 * M)
    if not groups[key] then groups[key] = {}; order[#order + 1] = key end
    table.insert(groups[key], b)
    b.sub = key
  end
  for _, key in ipairs(order) do Store.mkdirs(inRoot .. "/" .. key); Store.mkdirs(outRoot .. "/" .. key) end
  for _, b in ipairs(batch) do
    local inDir = inRoot .. "/" .. b.sub
    local w, h = b.plan.w, b.plan.h
    local c = love.graphics.newCanvas(w + 2 * M, h + 2 * M, { format = "rgba8", dpiscale = 1 }) -- texture round 6
    local g = love.graphics
    g.push("all"); g.reset()
    g.setCanvas(c)
    g.setBlendMode("replace", "premultiplied")
    g.setShader(TE.shader("OPAQUE"))
    b.pre:setFilter("nearest", "nearest")
    g.draw(b.pre, love.graphics.newQuad(-M, -M, w + 2 * M, h + 2 * M, w, h), 0, 0)
    g.pop()
    local s = c:newImageData():encode("png"):getString()
    c:release()
    local f = io.open(inDir .. "/" .. b.hash .. ".png", "wb")
    if f then f:write(s); f:close(); names[#names + 1] = b.sub .. "/" .. b.hash .. ".png" end
    px = px + w * h
  end
  local results = {}
  local t0 = love.timer.getTime()
  local out
  for _, key in ipairs(order) do
    local cmd = External.command(self.exe, inRoot .. "/" .. key, outRoot .. "/" .. key, settings.model or "realesr-animevideov3")
    self.log("external: " .. cmd)
    local poll = External.spawn(cmd)
    local guard = 0
    while true do
      out = poll()
      if out then break end
      guard = guard + 1
      if love.timer.getTime() - t0 > self.maxSeconds or guard > 5000000 then
        self.log("external: gave up waiting after " .. math.floor(love.timer.getTime() - t0) .. " s")
        out = "timeout"
        break
      end
      love.timer.sleep(0.004)
      if yieldFn and yieldFn() then self.log("external: cancel asked; letting the running chunk finish") end
    end
    if out == "timeout" then break end
  end
  self.runs = (self.runs or 0) + #order
  local seconds = love.timer.getTime() - t0
  self.lastOutput = out
  self.lastSeconds = seconds
  self.toolSeconds = (self.toolSeconds or 0) + seconds
  self.log(("external: %d textures, the tool ran %.1f s"):format(#batch, seconds))
  for _, b in ipairs(batch) do
    local w, h = b.plan.w, b.plan.h
    local f = io.open(outRoot .. "/" .. b.sub .. "/" .. b.hash .. ".png", "rb")
    local s = f and f:read("*a")
    if f then f:close() end
    if s and #s > 0 then
      local ok, img = pcall(function() return love.graphics.newImage(love.image.newImageData(love.filesystem.newFileData(s, "o.png"))) end)
      if ok and img and img:getWidth() == (w + 2 * M) * 4 then
        local c4 = love.graphics.newCanvas(w * 4, h * 4, { format = "rgba16f", dpiscale = 1 })
        local g = love.graphics
        g.push("all"); g.reset()
        g.setCanvas(c4)
        g.setBlendMode("replace", "premultiplied")
        img:setFilter("nearest", "nearest")
        g.draw(img, love.graphics.newQuad(M * 4, M * 4, w * 4, h * 4, img:getWidth(), img:getHeight()), 0, 0)
        g.pop()
        img:release()
        local c = c4
        if b.plan.scale == 2 then c = Net.halve(c4); c4:release() end
        results[b.hash] = { canvas = c, seconds = seconds * (w * h) / math.max(1, px) }
      else
        results[b.hash] = { error = "bad output " .. tostring(ok and img and img:getWidth() or img) }
      end
    else
      results[b.hash] = { error = "no output (" .. tostring(out):sub(1, 200) .. ")" }
    end
  end
  rmFiles(inRoot, names)
  rmFiles(outRoot, names)
  for _, key in ipairs(order) do
    local ok, CacheFs = pcall(require, "src.import.CacheFs")
    if ok and CacheFs.rmdirReal then
      pcall(CacheFs.rmdirReal, inRoot .. "/" .. key); pcall(CacheFs.rmdirReal, outRoot .. "/" .. key)
    end
  end
  return results
end

-- ---- the download -----------------------------------------------------------------------------------
-- thread: ranged chunks with curl into an absolute part file; then the SHA-256
local DL_THREAD = [[
local url, part, size, chunk, isWin, cmdCh, outCh = ...
require("love.data")
local function q(s) if isWin then return '"' .. s:gsub('"', '') .. '"' end return "'" .. s:gsub("'", "'\\''") .. "'" end
local function wrap(c) if isWin then return '"' .. c .. '"' end return c end
local function fsize(p) local f = io.open(p, "rb"); if not f then return 0 end local n = f:seek("end"); f:close(); return n end
local have = fsize(part)
local tmp = part .. ".chunk"
local guard = 0
local whole = false
while (size == 0 or have < size) do
  guard = guard + 1
  if guard > 20000 then outCh:push({ kind = "error", msg = "gave up: too many chunks" }); return end
  if cmdCh:pop() == "cancel" then outCh:push({ kind = "cancelled", bytes = have }); return end
  local last = size > 0 and math.min(size - 1, have + chunk - 1) or (have + chunk - 1)
  local ok = false
  local said = ""
  for attempt = 1, 3 do
    os.remove(tmp)
    local cmd = wrap("curl -fsSL --connect-timeout 15 --max-time 300 -r " .. have .. "-" .. last .. " -o " .. q(tmp) .. " " .. q(url)) .. " 2>&1"
    local p = io.popen(cmd, "r")
    said = p and p:read("*a") or "could not start curl"
    if p then p:close() end
    local n = fsize(tmp)
    if n > 0 then ok = true; break end
    outCh:push({ kind = "retry", attempt = attempt, msg = said })
  end
  if not ok then outCh:push({ kind = "error", msg = "download failed: " .. tostring(said):sub(1, 300), bytes = have }); return end
  local n = fsize(tmp)
  local f = io.open(tmp, "rb"); local data = f:read("*a"); f:close()
  if n > last - have + 1 then
    -- the server ignored the range: it sent the whole file
    if have == 0 and (size == 0 or n == size) then
      local o = io.open(part, "wb"); o:write(data); o:close(); have = n; whole = true
    else
      outCh:push({ kind = "error", msg = "the server does not take ranged requests", bytes = have }); return
    end
  else
    local o = io.open(part, "ab"); o:write(data); o:close(); have = have + n
  end
  os.remove(tmp)
  outCh:push({ kind = "progress", bytes = have, whole = whole })
  if size == 0 and n < chunk then break end
  if whole then break end
end
local f = io.open(part, "rb"); local all = f:read("*a"); f:close()
local raw = love.data.hash("sha256", all)
local hex = (raw:gsub(".", function(c) return string.format("%02x", c:byte()) end))
outCh:push({ kind = "hashed", bytes = #all, sha256 = hex })
]]

local DL = {}
DL.__index = DL

-- opts: tool (from toolFor), log
function External.newDownload(opts)
  local self = setmetatable({ tool = opts.tool, log = opts.log or print, state = "idle", bytes = 0, retries = 0 }, DL)
  return self
end

function External.partBytes()
  if not (love and love.filesystem) then return 0 end
  local info = love.filesystem.getInfo(External.PART, "file")
  return info and info.size or 0
end

function DL:start()
  local t = self.tool
  if not t then self.state, self.error = "error", "no tool for this platform"; return end
  love.filesystem.createDirectory("tools")
  local part = love.filesystem.getSaveDirectory() .. "/" .. External.PART
  self.cmdCh, self.outCh = love.thread.newChannel(), love.thread.newChannel()
  self.thread = love.thread.newThread(DL_THREAD)
  self.bytes = External.partBytes()
  self.thread:start(t.url, part, t.size or 0, External.CHUNK_BYTES, osName() == "Windows", self.cmdCh, self.outCh)
  self.state = "downloading"
  self.log("tex download: " .. t.url .. " from byte " .. self.bytes)
end

function DL:cancel()
  if self.cmdCh then self.cmdCh:push("cancel") end
end

-- poll once per frame; returns the state
function DL:update()
  if self.state ~= "downloading" then return self.state end
  local guard = 0
  while true do
    guard = guard + 1
    if guard > 1000 then break end
    local m = self.outCh:pop()
    if not m then break end
    if m.kind == "progress" then self.bytes = m.bytes
    elseif m.kind == "retry" then self.retries = self.retries + 1; self.log("tex download retry " .. m.attempt .. ": " .. tostring(m.msg))
    elseif m.kind == "cancelled" then self.state = "cancelled"; self.bytes = m.bytes
    elseif m.kind == "error" then self.state, self.error = "error", m.msg
    elseif m.kind == "hashed" then
      self.bytes = m.bytes
      self.sha256 = m.sha256
      if m.sha256 ~= self.tool.sha256 then
        self.state = "refused"
        self.error = "checksum mismatch: the file was deleted and nothing was unpacked or run"
        love.filesystem.remove(External.PART)
        self.log("tex download refused: sha256 " .. m.sha256 .. " ~= pinned " .. self.tool.sha256)
      else
        local ok, why = External.unpack(self.tool)
        if ok then self.state = "installed" else self.state, self.error = "error", why end
      end
    end
  end
  local err = self.thread and self.thread:getError()
  if err and self.state == "downloading" then self.state, self.error = "error", err end
  return self.state
end

-- the verified zip -> <save>/tools/realesrgan/ (LOVE's zip mount; no unzip tool)
function External.unpack(tool)
  local fs = love.filesystem
  fs.remove(External.ZIP)
  local data = fs.read(External.PART)
  if not data then return nil, "the download is gone" end
  fs.write(External.ZIP, data)
  fs.remove(External.PART)
  local mp = "texdl_mount"
  if not fs.mount(External.ZIP, mp) then return nil, "not a zip" end
  local n = 0
  local exeRel
  local guard = 0
  local function copy(src, dst)
    guard = guard + 1
    if guard > 5000 then return end
    for _, item in ipairs(fs.getDirectoryItems(src)) do
      local s, d = src .. "/" .. item, dst .. item
      local info = fs.getInfo(s)
      if info and info.type == "directory" then
        fs.createDirectory(d)
        copy(s, d .. "/")
      elseif info then
        fs.write(d, fs.read(s))
        n = n + 1
        if item == tool.exe then exeRel = d end
      end
    end
  end
  fs.createDirectory(External.SAVE_DIR)
  copy(mp, External.SAVE_DIR)
  fs.unmount(External.ZIP)
  fs.remove(External.ZIP)
  if not exeRel then return nil, "the archive has no " .. tostring(tool.exe) end
  -- a nested folder: move nothing, just remember where the exe is
  External.installedExe = fs.getSaveDirectory() .. "/" .. exeRel
  if osName() ~= "Windows" then os.execute("chmod +x " .. External.quote(External.installedExe)) end
  return true, n
end

-- bytes on disk of the downloaded tool
function External.toolBytes()
  if not (love and love.filesystem) then return 0 end
  local fs, n, guard = love.filesystem, 0, 0
  local function walk(d)
    guard = guard + 1
    if guard > 5000 then return end
    for _, item in ipairs(fs.getDirectoryItems(d)) do
      local p = d .. "/" .. item
      local info = fs.getInfo(p)
      if info and info.type == "directory" then walk(p) elseif info then n = n + (info.size or 0) end
    end
  end
  if fs.getInfo("tools/realesrgan") then walk("tools/realesrgan") end
  return n + External.partBytes()
end

function External.removeTool()
  local fs, guard = love.filesystem, 0
  local function walk(d)
    guard = guard + 1
    if guard > 5000 then return end
    for _, item in ipairs(fs.getDirectoryItems(d)) do
      local p = d .. "/" .. item
      local info = fs.getInfo(p)
      if info and info.type == "directory" then walk(p) end
      fs.remove(p)
    end
  end
  if fs.getInfo("tools/realesrgan") then walk("tools/realesrgan"); fs.remove("tools/realesrgan") end
  fs.remove(External.PART)
  fs.remove(External.ZIP)
  External.installedExe = nil
end

return External
