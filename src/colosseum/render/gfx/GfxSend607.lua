-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- WHAT A FRAME TELLS ITS SHADERS, WORKED OUT ONCE (GFX-ANDROID60-7, tag "-- droid607").
--
-- Every scene shader of a frame (the standing one, one per skeleton size) was sent the frame's ~90 values: camera, sun, lights, fog, shadow
-- map, two dozen switches of the settings - worked out anew for each of them (two matrix inversions included) and sent whether they had
-- changed or not. Nearly all of them never do. Now Gfx's own sendFrame speaks to a NOTE-TAKER once a frame; a value that differs from
-- the last one noted gets a new number; a shader is sent the values whose number it has not seen. Same values, same shaders, same
-- picture; a switch that never changes is sent once per shader. OpenGL keeps a shader's values until they are sent again.
--
--   * the frame's state can still grow while it is drawn (the camera, the lights, the shadow maps come in one after the other): a shader
--     that is asked for later is told what is known then, as before (KEYS: any of them changed = noted again)
--   * five values are also set part by part (PARTS): the per-part caches (GfxSurface.sendCache, GfxPbr3) know what the shader holds, so
--     the frame's start only puts back what is not at its start value, and those caches live on from frame to frame
-- M.ON = false = Gfx.sendFrame as it was.

local M = { ON = true }
M.stats = { frames = 0, sent = 0, kept = 0 }

M.PARTS = { ngSurfOn = true, ngSurfGate = true, ngCut606 = true, ngHole606 = true, ngPbrMask = true }
M.KEYS = { "ng", "mrt", "surf", "aux", "vel", "look", "keyView", "keyCol", "upView", "toLight", "cascades", "invProj", "proj", "view", "vp", "shadowTex", "shadowReady", "shadowRes",
  "shadowBias", "pcf", "pcss", "pcssK", "lightU", "fogU", "spot", "jitterNdc", "sunView", "scene", "eff" }

local list, by = {}, {}  -- the values, in the order they were first sent; name -> its record
local type, select = type, select

-- pure: o becomes a copy of v (numbers, or tables of numbers); -> did anything differ?
local function copy(o, v)
  local diff, n = false, #v
  for i = 1, n do
    local x = v[i]
    if type(x) == "table" then
      local y = o[i]
      if type(y) ~= "table" then y = {}; o[i] = y; diff = true end
      if copy(y, x) then diff = true end
    elseif o[i] ~= x then o[i] = x; diff = true end
  end
  for i = #o, n + 1, -1 do o[i] = nil; diff = true end
  return diff
end
M._copy = copy

local Note = {}
Note.__index = Note
function Note:hasUniform() return true end
function Note:send(name, ...)
  if M.PARTS[name] then return end
  local e = by[name]
  if not e then e = { name = name, n = -1, ver = 0, args = {} }; by[name] = e; list[#list + 1] = e end
  local n = select("#", ...)
  local args, diff = e.args, e.n ~= n
  e.n = n
  for i = 1, n do
    local v = (select(i, ...))
    if type(v) == "table" then
      local o = args[i]
      if type(o) ~= "table" then o = {}; args[i] = o; diff = true end
      if copy(o, v) then diff = true end
    elseif args[i] ~= v then args[i] = v; diff = true end
  end
  if diff then e.ver = e.ver + 1 end
end
local note = setmetatable({}, Note)
M.note, M.list, M.by = note, list, by

local seenSt, seen, seenCopy, seenProbe = nil, {}, nil, nil
-- the frame's values noted, unless nothing they are made of came in since
function M.record(st, sendFrame)
  local same, KEYS = seenSt == st, M.KEYS
  for i = 1, #KEYS do local v = st[KEYS[i]]; if seen[i] ~= v then seen[i] = v; same = false end end
  local lk = st.look
  local c, p = lk and lk.copy, lk and lk.probeRec
  if c ~= seenCopy or p ~= seenProbe then seenCopy, seenProbe, same = c, p, false end
  if same then return end
  seenSt = st
  st.sent[note] = nil
  sendFrame(note, st, true)
  M.stats.frames = M.stats.frames + 1
end

local held = setmetatable({}, { __mode = "k" }) -- shader -> { n = how much of the list was looked at, its values, the numbers it has seen }
M.held = held
local Surf, Pbr3
-- a shader's first draw of the frame. -> true when done (else the caller sends as before)
function M.frame(sh, st, sendFrame)
  if not M.ON then
    if held[sh] then held[sh] = nil end -- (sent the old way from here on: nothing kept may outlive it)
    return false
  end
  M.record(st, sendFrame)
  local r = held[sh]
  if not r then r = { n = 0, own = {}, ver = {}, part = {} }; held[sh] = r end
  local own, ver = r.own, r.ver
  if r.n < #list then
    for i = r.n + 1, #list do if sh:hasUniform(list[i].name) then own[#own + 1] = list[i]; ver[#own] = -1 end end
    if r.n == 0 then for k in pairs(M.PARTS) do r.part[k] = sh:hasUniform(k) and true or false end end
    r.n = #list
  end
  local sent = 0
  for i = 1, #own do
    local e = own[i]
    if ver[i] ~= e.ver then
      if e.n == 1 then sh:send(e.name, e.args[1]) else sh:send(e.name, unpack(e.args, 1, e.n)) end
      ver[i] = e.ver
      sent = sent + 1
    end
  end
  M.stats.sent, M.stats.kept = M.stats.sent + sent, M.stats.kept + #own - sent
  Surf = Surf or require("src.colosseum.render.gfx.GfxSurface")
  Pbr3 = Pbr3 or require("src.colosseum.render.gfx.GfxPbr3")
  local c, has = Surf._cacheOf(sh), r.part
  c._r607 = nil -- (GfxBind607: the lines below may change what it was last told)
  if has.ngSurfOn then Surf._s1(sh, c, "ngSurfOn", 0) end
  if has.ngSurfGate then Surf._sv(sh, c, "ngSurfGate", 4, 1, 1, 1, 1) end
  if has.ngCut606 then Surf._s1(sh, c, "ngCut606", -1) end
  if has.ngHole606 then Surf._sv(sh, c, "ngHole606", 2, 0, 1) end
  if has.ngPbrMask then Pbr3.reset607(sh) end
  return true
end

return M
