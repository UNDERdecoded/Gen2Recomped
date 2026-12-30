-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- SCENE SHADERS WITHOUT THE STOPS (HITCH-1, tag "-- hitch1").
--
-- One scene shader takes the driver 0.4 - 2 s and LOVE waits for it. Two things here:
--
--   BUILD AHEAD (M.PAR). Many drivers build shaders on threads of their own (GL_KHR_parallel_shader_compile). LOVE never makes use
--     of it: it asks for the result at once. So the same finished text is first handed to the driver from here, nobody asks, and once
--     the driver says "done" LOVE builds the same shader: the driver has it already. MEASURED (PC, NVIDIA, cold): 420 - 450 ms of
--     standstill -> 17 ms to hand it over + 23 ms at the end. The driver's own store is what makes this work, so it is watched: a
--     driver whose second build is as long as the first is not asked again (M.off).
--   THE OLD PICTURE STAYS (M.HOLD). A graphics row that needs other shaders (parallax, shadows, motion ...) switched at once and the
--     picture stood still for every one of them. Now the frame goes on with the settings it had, whole, until the new shaders are
--     there; then all changes together. Without the driver's threads the builds come one at a time with as long a rest between them.
--
-- Same shaders, same text, same picture. M.PAR = false / M.HOLD = false = as before (env HITCH1SH=0: both).

local M = { PAR = true, HOLD = true }
if os and os.getenv and os.getenv("HITCH1SH") == "0" then M.PAR, M.HOLD = false, false end
M.LATE = 20       -- s: a build the driver has not finished by then is made by LOVE as before
M.BLOCK_MS = 150  -- a hand-over this long, twice: the driver has no threads for it
M.HOLD_MAX = 60  -- s the old settings stay at most
M.stats = { sent = 0, done = 0, waited = 0, late = 0, held = 0, applied = 0, sendMs = 0, endMs = 0 }

local function now() return love.timer.getTime() end
local function gfx() return require("src.colosseum.render.gfx.Gfx") end

-- ---- the driver's threads -------------------------------------------------------------------------------------------------------
local gl
local function resolve()
  if gl ~= nil then return gl or nil end
  gl = false
  pcall(function()
    local G = love.graphics
    if type(G._shaderCodeToGLSL) ~= "function" then return end
    local name = tostring((G.getRendererInfo()))
    if not name:find("OpenGL", 1, true) then return end
    local r = tostring(gfx().caps().renderer or "")
    if r:find("ANGLE", 1, true) or r:find("Direct3D", 1, true) then return end
    local ffi = require("ffi")
    pcall(ffi.cdef, "void *SDL_GL_GetProcAddress(const char *proc);")
    pcall(ffi.cdef, "int SDL_GL_ExtensionSupported(const char *extension);")
    local lib
    for _, n in ipairs({ "SDL2", "libSDL2.so", "" }) do
      local ok, l = pcall(function() local x = n == "" and ffi.C or ffi.load(n); return x.SDL_GL_GetProcAddress and x.SDL_GL_ExtensionSupported and x end)
      if ok and l then lib = l; break end
    end
    if not lib then return end
    if lib.SDL_GL_ExtensionSupported("GL_KHR_parallel_shader_compile") == 0 and lib.SDL_GL_ExtensionSupported("GL_ARB_parallel_shader_compile") == 0 then return end
    local cc = ffi.os == "Windows" and "__stdcall " or ""
    local t = { ffi = ffi, es = name:find("ES", 1, true) ~= nil }
    for n, ty in pairs({ CreateShader = "unsigned int (%s*)(unsigned int)", ShaderSource = "void (%s*)(unsigned int, int, const char **, const int *)",
      CompileShader = "void (%s*)(unsigned int)", CreateProgram = "unsigned int (%s*)(void)", AttachShader = "void (%s*)(unsigned int, unsigned int)",
      BindAttribLocation = "void (%s*)(unsigned int, unsigned int, const char *)", LinkProgram = "void (%s*)(unsigned int)",
      GetProgramiv = "void (%s*)(unsigned int, unsigned int, int *)", GetShaderiv = "void (%s*)(unsigned int, unsigned int, int *)", DeleteProgram = "void (%s*)(unsigned int)", DeleteShader = "void (%s*)(unsigned int)" }) do
      local p = lib.SDL_GL_GetProcAddress("gl" .. n)
      if p == nil then return end
      t[n] = ffi.cast(ty:format(cc), p)
    end
    t.iv = ffi.new("int[1]")
    -- "as many threads as you like": NVIDIA's driver starts with none and then builds inside the call (MEASURED: 360 ms, not 17)
    local mt = lib.SDL_GL_GetProcAddress("glMaxShaderCompilerThreadsKHR")
    if mt == nil then mt = lib.SDL_GL_GetProcAddress("glMaxShaderCompilerThreadsARB") end
    if mt ~= nil then ffi.cast("void (" .. cc .. "*)(unsigned int)", mt)(0xFFFFFFFF) end
    gl = t
  end)
  return gl or nil
end
-- a phone's driver that takes the whole app down here must not do so at every start: a small file is written before the first try and
-- taken away after the first shader; found twice in a row = never tried again on this machine (not a computer: its driver is known)
M.TRY = "colosseum_build4.txt"
function M.guard(phone)
  if M.guarded or not phone then M.guarded = true; return true end
  M.guarded = true
  local F = love.filesystem
  local ok, s = pcall(F.read, M.TRY)
  local n = ok and tonumber(s) or 0
  if n >= 2 then M.off = "stopped here twice"; return false end
  pcall(F.write, M.TRY, tostring(n + 1))
  M.trying = true
  return true
end
local function tried() if M.trying then M.trying = nil; pcall(love.filesystem.remove, M.TRY) end end
-- coordfix build4: THE DRIVER'S THREADS ON COMPUTERS ONLY, until a real phone / console has tried them (an answer a driver does
-- not like closes the app, and no pcall sees that). Everywhere else the builds come one at a time through LOVE, the old picture
-- staying meanwhile. HITCH1SH=all lets every system try it.
M.SYSTEMS = { Windows = true, Linux = true }
function M.systemOk()
  if os and os.getenv and os.getenv("HITCH1SH") == "all" then return true end
  local ok, n = pcall(function() return love.system.getOS() end)
  return ok and M.SYSTEMS[n] == true
end
function M.can()
  if not M.systemOk() then return false end -- coordfix build4
  if not M.PAR or M.off or not resolve() then return false end
  if not M.guarded then local ok, os_ = pcall(love.system.getOS); M.guard(ok and (os_ == "Android" or os_ == "iOS")) end
  return not M.off
end

-- the very text LOVE's newShader would hand to the driver for `src` (whatever wraps newShader has its say: GfxEsPrecision on phones).
-- newShader runs with LOVE's translator tapped: the finished text is kept and a one-line shader is built in its place
local tiny
M.TINY = "vec4 effect(vec4 c, Image t, vec2 u, vec2 s) { return c; }"
function M.text(src)
  local G = love.graphics
  local o = G._shaderCodeToGLSL
  local v, p
  G._shaderCodeToGLSL = function(...)
    local a, b = o(...)
    if v or type(a) ~= "string" or type(b) ~= "string" then return a, b end
    v, p = a, b
    if not tiny then local x, y = o((...), M.TINY); tiny = { v = x, p = y } end -- (no vertex stage of its own on a computer: nil)
    return tiny.v, tiny.p
  end
  M.tapped = true
  local ok, sh = pcall(G.newShader, src)
  M.tapped = nil
  G._shaderCodeToGLSL = o
  if ok and sh and sh.release then pcall(sh.release, sh) end
  if ok and v then return v, p end
  error("text: " .. tostring(sh):sub(1, 300), 0)
end

local jobs, order = {}, {} -- key -> what the driver is working on
function M.flying(key) return jobs[key] ~= nil end
function M.count() return #order end
local ATTR = { "VertexPosition", "VertexTexCoord", "VertexColor", "ConstantColor" } -- (LOVE's own places: they are part of what is built)
local function link(j) -- (asked for before the two halves are done, the driver waits for them inside this call: 30 ms)
  local t = gl
  j.prog = t.CreateProgram()
  t.AttachShader(j.prog, j.v); t.AttachShader(j.prog, j.p)
  for i, n in ipairs(ATTR) do t.BindAttribLocation(j.prog, i - 1, n) end
  t.LinkProgram(j.prog)
end
-- hand the finished text to the driver; done() is called from M.pump when it is ready
function M.send(key, src, done)
  if jobs[key] then return true end
  local t = M.can() and resolve()
  if not t then return false end
  local t0 = now()
  local j = { key = key, t0 = t0, done = done }
  local ok, why = pcall(function()
    local v, p = M.text(src)
    if type(v) ~= "string" or type(p) ~= "string" then error("text") end
    local function stage(kind, code)
      local s = t.CreateShader(kind)
      t.ShaderSource(s, 1, t.ffi.new("const char*[1]", { code }), t.ffi.new("int[1]", #code))
      t.CompileShader(s)
      return s
    end
    j.v, j.p = stage(0x8B31, v), stage(0x8B30, p)
  end)
  if not ok then M.lastError = tostring(why); M.off = "text"; return false end
  j.sendMs = (now() - t0) * 1000
  if j.sendMs > M.BLOCK_MS then M.blocks = (M.blocks or 0) + 1; if M.blocks >= 2 then M.off = "builds inside the call" end end -- (no threads after all: MEASURED on NVIDIA's OpenGL ES)
  M.stats.sent = M.stats.sent + 1
  M.stats.sendMs = M.stats.sendMs + j.sendMs
  jobs[key] = j
  order[#order + 1] = j
  return true
end
function M.free(j)
  tried()
  local t = gl
  if t and j and j.v then pcall(function() if j.prog then t.DeleteProgram(j.prog) end; t.DeleteShader(j.v); t.DeleteShader(j.p) end); j.prog, j.v, j.p = nil, nil, nil end
end
local function drop(j)
  jobs[j.key] = nil
  for i = 1, #order do if order[i] == j then table.remove(order, i); break end end
end
local function ready(j) -- (0x91B1 = COMPLETION_STATUS)
  local t = gl
  if not j.prog then
    for _, s in ipairs({ j.v, j.p }) do t.iv[0] = 0; t.GetShaderiv(s, 0x91B1, t.iv); if t.iv[0] == 0 then return false end end
    link(j)
    return false
  end
  t.iv[0] = 0; t.GetProgramiv(j.prog, 0x91B1, t.iv)
  return t.iv[0] ~= 0
end

-- the shader is wanted now: the driver finishes it first (it is on it already), then LOVE's own build is short. -> the job (M.free it
-- after that build: the driver's store is asked while its own copy still lives)
function M.finish(key)
  local j = jobs[key]
  if not j then return nil end
  if not j.ending then M.stats.waited = M.stats.waited + 1 end
  pcall(function() if not j.prog then link(j) end; gl.iv[0] = 0; gl.GetProgramiv(j.prog, 0x8B82, gl.iv) end) -- (LINK_STATUS waits)
  drop(j)
  return j
end

-- once a frame, outside any drawing: one finished build becomes LOVE's
function M.pump()
  for i = 1, #order do
    local j = order[i]
    local ok, r = pcall(ready, j)
    local late = not (ok and r) and now() - j.t0 > M.LATE
    if (ok and r) or late then
      local wall = (now() - j.t0) * 1000
      local t0 = now()
      j.ending = true
      if j.done then pcall(j.done) end
      local ms = (now() - t0) * 1000
      if jobs[j.key] then drop(j) end
      M.free(j)
      tried()
      M.stats.done = M.stats.done + 1
      M.stats.endMs = M.stats.endMs + ms
      if late then M.stats.late = M.stats.late + 1 end
      -- (no store in this driver: both builds took their full time)
      if late or (ms > 120 and ms > wall * 0.5) then M.miss = (M.miss or 0) + 1; if M.miss >= 2 then M.off = late and "late" or "no store" end end
      return true
    end
  end
  return false
end

-- a scene shader: "there" | "flying" | nil = not this way (LOVE builds it)
function M.ahead(bucket, mrt, st)
  local Gfx = gfx()
  if Gfx.hasVariant(bucket, mrt, st) then return "there" end
  if not M.can() then return nil end
  local key = Gfx.key4(bucket, mrt, st)
  if not key then return nil end
  if jobs[key] then return "flying" end
  local g = {}
  Gfx.grab4 = g
  pcall(Gfx.variant, bucket, mrt, st)
  Gfx.grab4 = nil
  if not g.src then return nil end
  if M.send(key, g.src, function() Gfx.variant(bucket, mrt, st) end) then return "flying", true end -- (true = handed over just now)
  return nil
end

-- the frame is about to draw with a set of settings (`st`): its shaders are handed over all at once, the ones it draws with are waited
-- for (Gfx.variant), the rest come when they are done. true = taken care of
function M.prewarm(st)
  if not (st and st.ng and st.mrt) then return false end
  M.seen()
  local Gfx = gfx()
  if not M.can() or (st.eff or Gfx.eff()).shaderWarm == false then return false end
  local key = Gfx.warmKey(st.mrt, st)
  if Gfx.warmed[key] then return true end
  local left = 0
  local P6 = require("src.colosseum.render.gfx.GfxPlain606")
  for _, l in ipairs({ M.buckets(), P6.buckets(st) }) do
    for _, b in ipairs(l) do
      local r = M.ahead(b or nil, st.mrt, st)
      if r == nil then return false end
      if r == "flying" then left = left + 1 end
    end
  end
  if left == 0 then Gfx.warmed[key] = true end
  return true
end

-- ---- a row changed: the old settings until the new shaders are there -------------------------------------------------------------
local H
function M.holding() return H ~= nil end
function M.left() return H and #H.list or 0 end
function M.seen() M.seenAt = now() end -- (a next-gen scene frame is being drawn)

function M.buckets() -- the standing shader (false) and one per skeleton size
  local ok, CS = pcall(require, "src.colosseum.render.CmdlSkin")
  local l = { false }
  for _, b in ipairs(ok and CS.BUCKETS or {}) do l[#l + 1] = b end
  return l
end
-- the shaders the settings `eff` need and that are not there: list, state
function M.missing(eff)
  local Gfx = gfx()
  if not (eff and eff.nextgen) or eff.shaderWarm == false then return {} end
  local st = Gfx.predictState(eff)
  if not (st.ng and st.mrt) then return {} end
  local P6 = require("src.colosseum.render.gfx.GfxPlain606")
  if P6.ON and P6.usable() then local set, sig = P6.record(st); st.sig606, st.set606 = sig or false, set end -- (its own settings, not the ones on screen)
  local list = {}
  for _, b in ipairs(M.buckets()) do if not Gfx.hasVariant(b or nil, st.mrt, st) then list[#list + 1] = b end end
  return list, st
end
-- Gfx.changed asks: true = not yet (M.step puts it through)
function M.changed(id, old, fresh)
  if not (M.HOLD and old and old.nextgen and M.seenAt and now() - M.seenAt < 1) then H = nil; return false end
  local ok, list, st = pcall(M.missing, fresh)
  if not ok or #list == 0 then H = nil; return false end
  local ids = H and H.ids or {}
  ids[#ids + 1] = id or false
  if not H then M.stats.held = M.stats.held + 1 end
  H = { list = list, st = st, ids = ids, t0 = H and H.t0 or now() }
  return true
end
local function apply()
  local ids = H.ids
  H = nil
  M.stats.applied = M.stats.applied + 1
  local one = ids[1]
  for _, id in ipairs(ids) do if id ~= one then one = false end end
  gfx().apply4(one or nil)
end

-- once a frame, before the game draws
function M.step()
  if #order > 0 then M.pump() end
  if not H then return end
  local t = now()
  if not M.HOLD or t - H.t0 > M.HOLD_MAX or t - (M.seenAt or 0) > 1.5 then return apply() end
  local Gfx = gfx()
  local sent
  for i = #H.list, 1, -1 do if Gfx.hasVariant(H.list[i] or nil, H.st.mrt, H.st) then table.remove(H.list, i) end end
  for _, b in ipairs(H.list) do
    local key = Gfx.key4(b or nil, H.st.mrt, H.st)
    if not (key and jobs[key]) then
      if sent then break end -- (one a frame)
      if M.can() then
        if M.ahead(b or nil, H.st.mrt, H.st) == "flying" then sent = true end
      end
      if not sent then
        if H.rest and t < H.rest then break end
        Gfx.variant(b or nil, H.st.mrt, H.st)
        H.rest = now() + math.min(1, now() - t)
        break
      end
    end
  end
  if #H.list == 0 then apply() end
end

M.NOTE = "Getting the new graphics ready: the picture changes in a moment."
function M.report()
  local s = M.stats
  return ("build4: %s sent %d (%.0f ms) done %d (%.0f ms) waited %d late %d | held %d applied %d%s"):format(M.can() and "driver threads" or "one at a time", s.sent, s.sendMs, s.done, s.endMs, s.waited, s.late,
    s.held, s.applied, M.off and (" OFF " .. M.off) or "")
end

return M
