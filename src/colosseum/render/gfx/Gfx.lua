-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE COLOSSEUM GRAPHICS SETTINGS AT RUN TIME (graphics round 1).
--
-- Reads GfxSettings' effective values and applies them:
--
--   hook lines (marked "-- gfx" in the shared files):
--     ColosseumRuntime.boot  -> Gfx.install(host): frame cap, v-sync, the
--                               performance overlay, the GFX screen (F10)
--     Field / BattleApp draw3d, after the scene canvas is bound:
--                            -> Gfx.bind(owner, kind): the scene canvas
--                               remade with MSAA / an HDR format, the depth
--                               texture + normal target for next-gen
--     ... before the canvas is unbound
--                            -> Gfx.finish(owner, vp, view): blob shadows,
--                               the post chain (GfxPost) written back into
--                               the scene canvas (the screens' own blit then
--                               shows it)
--     CmdlSkin: CS.VERTEX exported (the skinned vertex stage, for the variant)
--
--   wrappers installed once (no file edits): CmdlMesh.draw / CM.shader /
--   CmdlSkin:shader (the shader variant, the shadow pass, the normal
--   target), TexCache.new / get (texture size, filtering, mipmaps,
--   anisotropy), Field.layout / action / camera (GFX button, UI scale, FOV,
--   draw distance), FieldActor.draw (character distance), Ps35Draw.draw
--   (particle density); Field.SCALES / Viewer.SCALES set from the render
--   scale + 3D resolution every frame (every screen that sizes its scene
--   canvas from them follows: field, battle, event rooms, world map).
--
-- Approximations (docs/colosseum/GRAPHICS.md): the key light is the
-- brightest infinite light of the characters' own light sets (rooms carry
-- none in the cache), lifted to at least 30 degrees; normals for "surface
-- detail" are bumps from texel brightness; reflections are screen-space
-- ray marches in the depth buffer (not ray tracing: only what is on screen
-- reflects); AO is screen-space (SSAO).

local GS = require("src.colosseum.GfxSettings")
local GM = require("src.colosseum.render.gfx.GfxMath")
local Sh = require("src.colosseum.render.gfx.GfxShaders")
local Plain606 = require("src.colosseum.render.gfx.GfxPlain606") -- droid606: the scene shader without what a plain model never uses
local Send607 = require("src.colosseum.render.gfx.GfxSend607") -- droid607: a frame's values, worked out once for all its shaders

local Gfx = {}
Gfx.frame = nil -- the frame being drawn (bind .. finish)
Gfx.stats = { frames = 0, shadowMs = 0, postMs = 0, variant = "-", errors = {} }
Gfx.profile = false -- wait on the GPU after each pass (measuring)
Gfx.CLEAR = { field = { 0.36, 0.42, 0.5, 1 }, battle = { 0.05, 0.05, 0.08, 1 } }
Gfx.SHADOW_RADIUS = { field = 150, battle = 170 }

local function g() return love.graphics end
local function now() return love.timer.getTime() end

local function err(where, e)
  local s = tostring(e)
  if Gfx.stats.errors[where] ~= s then
    Gfx.stats.errors[where] = s
    print("colosseum gfx " .. where .. ": " .. s)
    pcall(function() require("src.core.Logger").warn("colosseum gfx %s: %s", where, s) end)
  end
end
Gfx._err = err

-- gfxperf2: SCRATCH MATRICES. Per-frame / per-draw intermediates go through reused tables instead of a new 16-number
-- table each (measured desktop HIGH: 200 - 760 KB of garbage a frame in Phenac / canal / grove / salv_camp; GC cycles
-- 13 - 17 per 240 frames in Phenac / grove). Only matrices that are consumed at once (sent to a shader, multiplied,
-- copied by CmdlMesh.draw) use them: a matrix handed to a caster's / prop's draw as ITS vp / view stays a new table
-- (OutpostPerf.frame and FieldFoliage cache per vp TABLE). mul4i(o, a, b): o = a x b, o must not be a or b.
Gfx.SCRATCH = true -- gfxperf2: false = every matrix a new table again (tests / A-B runs)
local function mul4i(o, a, b) -- gfxperf2
  for r = 0, 12, 4 do
    local a1, a2, a3, a4 = a[r + 1], a[r + 2], a[r + 3], a[r + 4]
    o[r + 1] = a1 * b[1] + a2 * b[5] + a3 * b[9] + a4 * b[13]
    o[r + 2] = a1 * b[2] + a2 * b[6] + a3 * b[10] + a4 * b[14]
    o[r + 3] = a1 * b[3] + a2 * b[7] + a3 * b[11] + a4 * b[15]
    o[r + 4] = a1 * b[4] + a2 * b[8] + a3 * b[12] + a4 * b[16]
  end
  return o
end
Gfx._mul4i = mul4i -- gfxperf2 (tests)
local function orthoi(o, l, r, b, t, n, f) -- gfxperf2: GfxMath.ortho into o
  o[1], o[2], o[3], o[4] = 2 / (r - l), 0, 0, -(r + l) / (r - l)
  o[5], o[6], o[7], o[8] = 0, 2 / (t - b), 0, -(t + b) / (t - b)
  o[9], o[10], o[11], o[12] = 0, 0, -2 / (f - n), -(f + n) / (f - n)
  o[13], o[14], o[15], o[16] = 0, 0, 0, 1
  return o
end
local function m16() return { 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1 } end -- gfxperf2
local IDO = GM.ortho(-1, 1, -1, 1, -1, 1) -- gfxperf2: sendFrame's "no map" matrix, made once (never written)
local ROWS = { { 0, 0, 0, 0 }, { 0, 0, 0, 0 }, { 0, 0, 0, 0 }, { 0, 0, 0, 0 } } -- gfxperf2: Shader:send "row" scratch (send copies)
local function rowsi(m) -- gfxperf2: GfxMath.rows into the scratch (consume before the next call)
  if not Gfx.SCRATCH then return GM.rows(m) end
  local R = ROWS
  R[1][1], R[1][2], R[1][3], R[1][4] = m[1], m[2], m[3], m[4]
  R[2][1], R[2][2], R[2][3], R[2][4] = m[5], m[6], m[7], m[8]
  R[3][1], R[3][2], R[3][3], R[3][4] = m[9], m[10], m[11], m[12]
  R[4][1], R[4][2], R[4][3], R[4][4] = m[13], m[14], m[15], m[16]
  return R
end
Gfx._rowsi = rowsi -- gfxperf2 (tests)
-- gfxperf2: the CmdlMesh.draw wrapper's scratch per nesting depth (a draw inside a draw gets its own): opts copies, jittered vp
local drawDepth, drawOpts, drawVps = 0, {}, {}
function Gfx._drawDepth() return drawDepth end -- gfxperf2 (tests)

-- gfxperf3: LAZY MRT. A next-gen model draw binds the model set (scene + normal [+ velocity / aux]) and used to put
-- the scene-only set back after EVERY model draw: 2 canvas switches per model (phone proxy, grove: setCanvas 675 a
-- frame, ~12 % of the CPU frame; on a phone's tiled GPU each switch is a render-pass break). Now the model set stays
-- bound across back-to-back model draws; the scene-only set goes back right before anything else draws or touches the
-- canvas state (love.graphics draw / clear / push / pop / getCanvas / stencil / Canvas:renderTo hooks; a setCanvas
-- just drops it) and at the frame's finish. Gfx.LAZY_MRT = false = the old switch-back after every model draw.
Gfx.LAZY_MRT = true
local mrtPend, mrtDepth, mrtHooked, mrtRealSet = nil, 0, false, nil
local D60 = require("src.colosseum.render.gfx.GfxDroid60") -- droid60: the same picture for less work (each saving has its own switch)
Gfx.D60 = D60
local function mrtResolve() -- gfxperf3: the scene-only set back (what the old code bound right after the model draw)
  if D60.shPend then D60.resolveShader() end -- droid60: and the default shader
  local s = mrtPend
  if s then
    mrtPend = nil
    if s._oneSet then (mrtRealSet or love.graphics.setCanvas)(s._oneSet) end
  end
end
Gfx._mrtResolve = mrtResolve
function Gfx._mrtPending() return mrtPend end -- gfxperf3 (tests)
function Gfx._mrtTestPend(st) mrtPend = st end -- gfxperf3 (tests: as a model draw leaves it)
function Gfx.mrtKeep(st) if mrtHooked then mrtPend = st end; return mrtHooked end -- cptrees3: a leaf-card tree draw takes / leaves the lazy model set like a model draw
local MRT_HOOKS = { "draw", "drawInstanced", "drawLayer", "rectangle", "circle", "ellipse", "arc", "polygon", "line", "points",
  "print", "printf", "clear", "discard", "stencil", "push", "pop", "getCanvas", "captureScreenshot", "present" }
local function mrtHook(sceneCanvas) -- gfxperf3: once, at the first lazy model draw (wraps whatever is installed by then)
  if mrtHooked then return end
  mrtHooked = true
  local G = love.graphics
  mrtRealSet = G.setCanvas
  for _, nm in ipairs(MRT_HOOKS) do
    local o = G[nm]
    if type(o) == "function" then G[nm] = function(...) if mrtPend then mrtResolve() end return o(...) end end
  end
  local oSet = G.setCanvas
  G.setCanvas = function(...) if D60.shPend and mrtDepth == 0 then D60.resolveShader() end mrtPend = nil; return oSet(...) end -- droid60: + the shader
  D60.hookShader() -- droid60
  pcall(function() -- Canvas:renderTo binds in C: the model set must not be what it restores to
    local mt = getmetatable(sceneCanvas)
    local idx = mt and mt.__index
    local oR = type(idx) == "table" and rawget(idx, "renderTo")
    if type(oR) == "function" then rawset(idx, "renderTo", function(...) if mrtPend then mrtResolve() end return oR(...) end) end
  end)
end
Gfx._mrtHook = mrtHook -- gfxperf3 (tests)

-- ---- effective settings (cached until a change) ------------------------------------------
local effCache
Gfx.override = nil -- { id = value } on top of the settings (measuring harnesses)
Gfx.HI_CAP = require("src.colosseum.render.gfx.GfxTone").HI_CAP -- round 4: the soft cap on a pixel's summed highlights
local Build4 = require("src.colosseum.render.gfx.GfxBuild4") -- hitch1: shaders built by the driver's own threads; a changed row waits for its shaders
local function freshEff() -- hitch1: (was Gfx.eff's body)
    local effCache = GS.eff() -- hitch1: (its own, not the kept one above)
    for k, v in pairs(Gfx.override or {}) do effCache[k] = v end
    pcall(function() -- tex r7: limited to what this GPU / driver has (GfxCaps7: shadow size, MSAA, render size, NEXT-GEN, depth write)
      local C7 = require("src.colosseum.render.gfx.GfxCaps7")
      local out, ch = C7.clamp(effCache, C7.probe(), love.graphics.getDimensions())
      if #ch > 0 then effCache = out; Gfx.capped = table.concat(ch, ",") end
    end)
    return effCache
end
function Gfx.eff()
  if not effCache then effCache = freshEff() end -- hitch1: freshEff
  return effCache
end
GS.onChange(function(id) Gfx.changed(id) end)

-- ---- capabilities ------------------------------------------------------------------------
local caps
function Gfx.caps()
  if caps then return caps end
  caps = { msaa = 0, hdr = false, depthTex = false, mrt = false, aniso = 1, phone = false }
  pcall(function()
    local lim = love.graphics.getSystemLimits()
    caps.msaa = lim.canvasmsaa or 0
    caps.mrt = (lim.multicanvas or 1) >= 2
    caps.mrtCount = lim.multicanvas or 1
    caps.aniso = lim.anisotropy or 1
    local f = love.graphics.getCanvasFormats(true) -- readable formats
    caps.hdr = f.rgba16f == true
    caps.depthTex = f.depth24 == true or f.depth32f == true
    caps.depthFmt = f.depth24 and "depth24" or (f.depth32f and "depth32f" or nil)
    local sup = love.graphics.getSupported()
    caps.glsl3 = sup.glsl3 == true
    caps.phone = GS.isPhone(love.system.getOS())
    caps.renderer = table.concat({ love.graphics.getRendererInfo() }, " ")
  end)
  caps.nextgen = caps.depthTex and caps.mrt
  return caps
end

-- what the settings ask for, clamped to the GPU
function Gfx.want(eff)
  eff = eff or Gfx.eff()
  local c = Gfx.caps()
  local ng = eff.nextgen and c.nextgen or false
  local msaa = math.min(eff.msaa or 0, c.msaa or 0)
  if msaa < 2 then msaa = 0 end
  local shadowMap = eff.shadows == "map" and c.depthTex and not (ng and eff.ngShadows == "off")
  return { ng = ng, msaa = ng and 0 or msaa, fmt = (ng and c.hdr) and "rgba16f" or "normal", hdr = ng and c.hdr,
    shadowMap = shadowMap, blob = eff.shadows == "blob" or (eff.shadows == "map" and not shadowMap) }
end

-- gfxfieldng1: a model drawn WITH its own light set is a person / POKeMON only when it has a skeleton. The
-- COLOSSEUM+ rooms (HmGround's room model), every converted COLOSSEUM+ prop (PlusModelImport gives each a light
-- set) and XD's scene-lit rooms (lights39) are static meshes with a light set: before this they were classed
-- "person" (GfxMatClass: no surface map, no parallax / relief, character sheen) - next-gen looked the same as
-- off in every COLOSSEUM+ room. opts.env = true / false forces it; Gfx.PROP_ENV = false = the old rule.
Gfx.PROP_ENV = true
function Gfx.envWithLights(model, opts)
  if opts and opts.env ~= nil then return opts.env == true end
  if Gfx.PROP_ENV == false or type(model) ~= "table" then return false end
  if model.skin or model.skinError then return false end
  return true
end

-- ---- settings changed ----------------------------------------------------------------------
function Gfx.changed(id)
  if id ~= "vsync" and Build4.HOLD and effCache and not Gfx.disabled then local ok4, later = pcall(Build4.changed, id, effCache, freshEff()); if ok4 and later then return end end -- hitch1: the old settings, whole, until the new ones' shaders are there
  return Gfx.apply4(id)
end
function Gfx.apply4(id) -- hitch1: (was Gfx.changed's body)
  Plain606.changed() -- droid606
  effCache = nil
  local eff = Gfx.eff()
  if id == nil or id == "vsync" then Gfx.applyVsync(eff) end
  if id == nil or id == "filter" or id == "anisotropy" or id == "mipmaps" or id == "preset" then Gfx.applyFilters(eff) end
  if id == "texQuality" or id == "preset" then Gfx.stats.roomNote = "texture size: next room" end
  pcall(function() require("src.colosseum.render.gfx.GfxTev").apply_settings(eff) end) -- round 10
  pcall(function() require("src.colosseum.render.gfx.GfxLayers").apply_settings(eff) end) -- round 11
  pcall(function() require("src.colosseum.render.gfx.GfxHud10").apply_settings(eff) end) -- round 10
  if id == nil or id == "crispUi" or id == "preset" then pcall(function() require("src.colosseum.render.gfx.GfxUi10").apply_settings(eff, Gfx.caps().phone) end) end -- round 10: CRISP UI
  Gfx.applyScales()
end

function Gfx.applyVsync(eff)
  eff = eff or Gfx.eff()
  if not (love.window and love.window.setVSync) then return end
  local v = eff.vsync == "off" and 0 or (eff.vsync == "adaptive" and -1 or 1)
  pcall(love.window.setVSync, v)
end

local A60 = require("src.colosseum.render.gfx.GfxAuto60") -- droid60
local R60 = require("src.colosseum.render.gfx.GfxRec60") -- droid60
-- droid60: once per screen frame (Gfx.capFrame): the automatic scale's evidence, the recorder's row
function Gfx.tick60(dt)
  local eff, s = Gfx.eff(), Gfx.stats
  local drew = s.frames ~= Gfx._seen60 -- a 3D picture was drawn this frame
  Gfx._seen60 = s.frames
  local last = s.last
  if drew and last then
    A60.room(last.roomName)
    A60.frame(dt, eff, Gfx.caps().phone or GS.isLowPlatform(love.system.getOS()), Gfx._lines60)
  elseif not A60.wanted(eff, Gfx.caps().phone) then A60.k = 1 end
  if R60.messageT then R60.messageT = R60.messageT - dt; if R60.messageT <= 0 then R60.messageT, R60.message = nil, nil end end
  if not R60.active() then return end
  local gs = love.graphics.getStats()
  local f = Gfx._f60 or {}; Gfx._f60 = f
  f.room, f.kind = drew and last and (tostring(last.kind) .. " " .. tostring(last.roomName or "")) or "menu / loading", nil
  f.upd, f.drw = Gfx._upd60, Gfx._drw60
  f.shadow, f.spot, f.post = drew and s.shadowMs or 0, drew and last and last.spot and s.spotMs or 0, drew and s.postMs or 0
  local Sf = package.loaded["src.colosseum.render.gfx.GfxSurface"]
  f.build = drew and Sf and Sf.buildMs or 0
  f.calls, f.canv, f.shsw = Gfx._calls60 or gs.drawcalls, Gfx._canv60 or gs.canvasswitches, Gfx._shsw60 or gs.shaderswitches
  f.scale, f.lua, f.tex, f.shaders = Gfx.scale, collectgarbage("count") / 1024, gs.texturememory / 1048576, s.compiled60 or 0
  if last then f.w, f.h = last.w, last.h; R60.state.info.size = R60.state.info.size or (last.w .. "x" .. last.h) end
  if R60.frame(dt, f) then R60.finish() end
end
function Gfx.startRecord()
  local eff = Gfx.eff()
  local nm, ver, vend, dev = love.graphics.getRendererInfo()
  local w, h = love.graphics.getDimensions()
  local _, _, fl = love.window.getMode()
  local set = {}
  for _, e in ipairs(GS.SCHEMA) do local v = eff[e.id]; if v ~= nil then set[#set + 1] = e.id .. "=" .. tostring(v) end end
  local a, b, c = love.getVersion()
  R60.start({ gpu = tostring(vend) .. " " .. tostring(dev), driver = tostring(nm) .. " " .. tostring(ver), os = love.system.getOS(),
    engine = ("LOVE %d.%d.%d, JIT %s"):format(a, b, c, tostring(jit and jit.status and (jit.status()))), cpu = love.system.getProcessorCount() .. " threads",
    screen = ("%dx%d, %s Hz"):format(w, h, tostring(fl and fl.refreshrate)), cap = eff.fpsCap, auto = A60.wanted(eff, Gfx.caps().phone),
    game = Gfx.host and Gfx.host.xd and "xd" or "colosseum", settings = table.concat(set, " ") })
end
-- the REC button / F8 / the options row: starts a run, or ends the running one early
function Gfx.toggleRecord()
  if R60.active() then R60.finish() else Gfx.startRecord() end
end
-- the render scale for the field / battle canvases: every screen sizes its
-- scene canvas as view * SCALES[scaleIx]; the entries are set in place
function Gfx.applyScales(vh)
  local eff = Gfx.eff()
  if not vh then
    local ok, _, h = pcall(love.graphics.getDimensions)
    vh = ok and h or 720
  end
  local _, _, s = GS.renderSize(eff, 100, vh)
  Gfx._lines60 = vh * s -- droid60: the 3D picture's height before the automatic step
  s = s * A60.k -- droid60: AUTO RENDER SCALE (1 unless it acts)
  if Gfx.disabled then s = nil end
  for _, name in ipairs({ "src.colosseum.field.Field", "src.colosseum.ui.Viewer" }) do
    local m = package.loaded[name]
    if m and type(m.SCALES) == "table" then
      if not m._gfxScales then m._gfxScales = { unpack(m.SCALES) } end
      for i = 1, #m.SCALES do m.SCALES[i] = s or m._gfxScales[i] end
    end
  end
  Gfx.scale = s or 1
  return s or 1
end

-- ---- textures (TexCache wrappers) -----------------------------------------------------------
local texCaches = setmetatable({}, { __mode = "k" })
function Gfx.filterImage(img, eff)
  if Gfx.disabled then return end
  eff = eff or Gfx.eff()
  local c = Gfx.caps()
  local f = eff.filter == "nearest" and "nearest" or "linear"
  local an = math.min(eff.anisotropy or 1, c.aniso or 1)
  pcall(img.setFilter, img, f, f, math.max(1, an))
  if eff.mipmaps == false then
    pcall(img.setMipmapFilter, img)
  else
    pcall(img.setMipmapFilter, img, eff.filter == "trilinear" and "linear" or "nearest")
  end
end
function Gfx.applyFilters(eff)
  for tc in pairs(texCaches) do
    for _, img in pairs(tc.images or {}) do if img then Gfx.filterImage(img, eff) end end
  end
end

-- ---- the shader variants --------------------------------------------------------------------
-- keyed by stage (static / skin bucket) x targets (mrt: colour + normal for
-- next-gen, single: the colour only) x shadow sampling (hardware PCF or not)
local variants = {}
Gfx.SLOW_COMPILE_MS = 250 -- ngdefault2: one scene variant compiling this long marks a slow-compile driver (ANGLE / phone GLES)
Gfx.compileMs = {} -- ngdefault2: key -> ms of each variant compile (harnesses)
local function compile(src, name)
  src = require("src.render.ClipSpaceCompat").shader(src)
  if Gfx.grab4 then Gfx.grab4.src = src; return nil end -- hitch1: (GfxBuild4 only wants the finished text)
  local t0 = now() -- ngdefault2
  local ok, made = pcall(love.graphics.newShader, src)
  local ms = (now() - t0) * 1000 -- ngdefault2
  Gfx.compileMs[name] = ms
  if ms >= Gfx.SLOW_COMPILE_MS then Gfx.stats.slowCompile = ms end -- ngdefault2
  if not ok then err("variant " .. name, made); return false end
  return made
end
function Gfx.variantOpts(mrt, st)
  local c = Gfx.caps()
  local eff = (st and st.eff) or Gfx.eff()
  -- round 3: the material colour rules, PCSS (software comparisons), motion vectors
  local pcss = st and st.pcss or false
  return { cons = (mrt and st and st.surf and st.surf.pomz and require("src.colosseum.render.gfx.GfxScene64").consOn()) and true or false, -- droid604: hidden pixels thrown out before the shader
    mrt = mrt and true or false, hwPcf = (Gfx.hwPcf() and not pcss) and true or false, nlocal = c.phone and 4 or 8,
    rules = (eff.matColours == "game" and not Gfx.disabled) and true or false, pcss = pcss and true or false,
    motion = (mrt and st and st.vel) and true or false,
    -- round 5: the material AO target (AO MIX = MIN: combined with SSAO in the composite)
    aux = (mrt and st and st.aux) and true or false,
    -- round 6: parallax depth written to the depth buffer (gl_FragDepth)
    pomz = (mrt and st and st.surf and st.surf.pomz and require("src.colosseum.render.gfx.GfxCaps7").probe().fragDepth ~= false) and true or false } -- tex r7: no gl_FragDepth on GLSL ES 1 (GfxCaps7)
end
local function variantKey(bucket, o) -- ngdefault2: (was inline in Gfx.variant)
  return tostring(bucket or "static") .. (o.mrt and "|m" or "|s") .. (o.hwPcf and "|h" or "|p")
    .. (o.rules and "|g" or "") .. (o.pcss and "|c" or "") .. (o.motion and "|v" or "") .. (o.aux and "|o" or "")
    .. (o.pomz and (o.cons and "|zd" or "|z") or "") -- droid604: cons
    .. (o.sig606 and ("#" .. o.sig606) or "") -- droid606: a plain variant's settings, written in as constants
end
local function warmKey0(mrt, st) -- droid607: (was Gfx.warmKey's body)
  local o = Gfx.variantOpts(mrt, st)
  return (o.mrt and "m" or "s") .. (o.hwPcf and "h" or "p") .. (o.rules and "g" or "") .. (o.pcss and "c" or "")
    .. (o.motion and "v" or "") .. (o.aux and "o" or "") .. (o.pomz and (o.cons and "zd" or "z") or "") -- droid604: cons
end
local function plainOpts(bucket, mrt, st) -- droid606: the options + a plain bucket's settings (nil = this state has no plain variant)
  local o = Gfx.variantOpts(mrt, st)
  if not Plain606.IS[bucket] then
    if st and st.ng then o.sig606, o.set606 = Plain606.fold607(st, warmKey0(mrt, st)) end -- droid607: the settings written into the full variants
    return o
  end
  if not (mrt and st) then return nil end
  local sig, set = Plain606.sig(st, warmKey0(mrt, st)) -- droid607: warmKey0 (was Gfx.warmKey)
  if not sig then return nil end
  o.sig606, o.set606 = sig, set
  return o
end
-- ngdefault2: whether this variant was built already (compiled or failed)
function Gfx.hasVariant(bucket, mrt, st) local o = plainOpts(bucket, mrt, st); return o == nil or variants[variantKey(bucket, o)] ~= nil end -- droid606: plainOpts
function Gfx.key4(bucket, mrt, st) local o = plainOpts(bucket, mrt, st); return o and not (o.cons and o.pomz) and variantKey(bucket, o) or nil end -- hitch1: the shader's name (nil = not one for GfxBuild4)
function Gfx.variant(bucket, mrt, st)
  local o = plainOpts(bucket, mrt, st) -- droid606 (was Gfx.variantOpts)
  if not o then return nil end -- droid606
  local key = variantKey(bucket, o) -- ngdefault2
  local j4 = variants[key] == nil and not Gfx.grab4 and Build4.count() > 0 and Build4.finish(key) or nil -- hitch1: the driver is on it already
  local plain606 = Plain606.IS[bucket] and bucket or nil -- droid606: the static source, its switches written in
  if plain606 then bucket = nil end -- droid606
  local v = variants[key]
  if v == nil then
    local CM = require("src.colosseum.render.CmdlMesh")
    local src, why
    if bucket then
      local CS = require("src.colosseum.render.CmdlSkin")
      if CS.VERTEX then src, why = Sh.variant((CS.VERTEX:gsub("NBONES", tostring(bucket * 3))), CM.PIXEL, o)
      else why = "CmdlSkin has no CS.VERTEX" end
    else
      src, why = Sh.variant(CM.VERTEX, CM.PIXEL, o)
    end
    -- round 4: the texture agent's map patch (TexEnhance wraps Sh.variant) is
    -- in the source: the variant's own NG_TEXPBR blocks read its maps too
    if src then src = require("src.colosseum.render.gfx.GfxTone").texPbrDefine(src) end
    -- round 5: surface maps, parallax occlusion, self-shadow, AO mix (GfxSurface), after the texture agent's patch
    if src then
      local okS, p2, sst = pcall(function() return require("src.colosseum.render.gfx.GfxSurface").patch(src) end)
      if okS and p2 then src = p2; Gfx.stats.surfPatch = sst and sst.core or "?" else err("surface patch", p2) end
    end
    -- round 6: material kinds + water (GfxPbr6), after GfxSurface's; the parallax depth write
    if src then
      local okP, p3, pst = pcall(function() return require("src.colosseum.render.gfx.GfxPbr6").patch(src) end)
      if okP and p3 then src = p3; Gfx.stats.pbrPatch = pst and pst.core or "?" else err("pbr patch", p3) end
      -- round 7: atlas kinds, water look, room probe (GfxLook7), after GfxPbr6's
      local okL, p4, lst = pcall(function() return require("src.colosseum.render.gfx.GfxLook7").patch(src) end)
      if okL and p4 then src = p4; Gfx.stats.lookPatch = lst and lst.core or "?" else err("look patch", p4) end
      local okP1, p5, p1st = pcall(function() return require("src.colosseum.render.gfx.GfxPbr1").patch(src) end) -- pbr1: depth + per-pixel light
      if okP1 and p5 then src = p5; Gfx.stats.pbr1Patch = p1st and p1st.core or "?" else err("pbr1 patch", p5) end
      if o.pomz then
        local z, nz = src:gsub("(\n%s*love_Canvases%[0%] = c;)", "%1\n    gl_FragDepth = clamp(gl_FragCoord.z + ngSurfDz, 0.0, 1.0);", 1)
        if nz == 1 and src:find("float ngSurfDz", 1, true) then
          local z2, okPre = require("src.colosseum.render.gfx.GfxScene64").patchPre(z) -- droid604: hidden pixels given up first (PRE)
          src = "#define NG_POMZ 1\n" .. (okPre and z2 or z) end
      end
    end
    local full607 = o.sig606 and not plain606 and src or nil -- droid607
    if src and (plain606 or o.sig606) then src = Plain606.fold(src, plain606 or "all", o.set606) end -- droid606; droid607: or "all" = the settings only
    if not src then err("variant " .. key, why); v = false elseif o.cons and o.pomz then v = require("src.colosseum.render.gfx.GfxScene64").compile(src, key, compile) -- droid604
    else v = compile(src, key) end
    if v == false and full607 then v = compile(full607, key) end -- droid607: a driver that refuses the short one gets the shader as it was
    if Gfx.grab4 then return nil end -- hitch1
    variants[key] = v
    if j4 then Build4.free(j4) end -- hitch1
    if plain606 and v then Plain606.shaders[v] = plain606 end -- droid606
    Gfx.stats.compiled60 = (Gfx.stats.compiled60 or 0) + 1 -- droid60: (the recorder's "shader built")
  end
  return v or nil
end
-- gfxperf2: the variant a frame's draws ask for, looked up once per frame per (mrt, bucket): Gfx.variant builds a
-- variantOpts table + key string per call and was called per model draw (grove: 330 KB of garbage a frame in
-- CmdlMesh.shader alone). Everything variantOpts reads is fixed for the frame (st.mrt / pcss / vel / aux / surf, the
-- caps, the settings). A miss still goes through Gfx.variant (its wrappers: GfxLiteEs, GfxGuardFc1).
function Gfx.frameVariant(bucket, mrt, st)
  if not (st and Gfx.SCRATCH) then return Gfx.variant(bucket, mrt, st) end
  local vc = st._vc
  if not vc then vc = { m = {}, s = {} }; st._vc = vc end
  local t = mrt and vc.m or vc.s
  local k = bucket or 0
  local v = t[k]
  if v == nil then v = Gfx.variant(bucket, mrt, st) or false; t[k] = v end
  return v or nil
end
-- round 8: SHADER WARM-UP: every variant of the current option set (static + every skin bucket) in one
-- go, the first time that option set draws (a room load, a settings change), so a model with a new bone
-- count does not stall a later frame for 0.2 - 0.4 s (measured: one NG variant compiles in 190 - 430 ms)
Gfx.warmed = {}
function Gfx.warmKey(mrt, st)
  local k = warmKey0(mrt, st) -- droid607
  if st and st.ng and Plain606.fold607(st, k) then k = k .. "#" end -- droid607: the set with the settings written in is a set of its own
  return k
end
function Gfx.prewarm(st)
  if not st or Gfx.disabled then return 0 end
  local eff = st.eff or Gfx.eff()
  if eff.shaderWarm == false then return 0 end
  local key = Gfx.warmKey(st.mrt, st)
  if Gfx.warmed[key] then return 0 end
  if st.ng and st.mrt and Plain606.FOLD607 and Plain606.usable() and next(Gfx.warmed) and key:sub(-1) ~= "#" then -- droid607: a row changed in the menu: what is on screen is built when drawn, the rest one a frame
    local ok7, CS7 = pcall(require, "src.colosseum.render.CmdlSkin")
    if not Gfx.hasVariant(nil, st.mrt, st) then Gfx.variant(nil, st.mrt, st); return 1 end
    for _, b in ipairs(ok7 and CS7.BUCKETS or {}) do if not Gfx.hasVariant(b, st.mrt, st) then Gfx.variant(b, st.mrt, st); return 1 end end
    Gfx.warmed[key] = true
    return 0
  end
  Gfx.warmed[key] = true
  if st.mrt and Gfx.stats.warmAheadKey and Gfx.stats.warmAheadKey ~= key then Gfx.stats.warmMiss = key end -- ngdefault2: the ahead-of-time set was not this frame's
  local t0 = now()
  local n = 0
  local okC, CS = pcall(require, "src.colosseum.render.CmdlSkin")
  Gfx.variant(nil, st.mrt, st); n = n + 1
  for _, b in ipairs(okC and CS.BUCKETS or {}) do Gfx.variant(b, st.mrt, st); n = n + 1 end
  for _, b in ipairs(Plain606.buckets(st)) do Gfx.variant(b, st.mrt, st); n = n + 1 end -- droid606
  Gfx.stats.warmMs = (now() - t0) * 1000
  Gfx.stats.warmed = (Gfx.stats.warmed or 0) + n
  return n
end

-- ---- ngdefault2: NEXT-GEN SHADER WARM-UP AHEAD OF THE FIELD ------------------------------------------
-- (user 2026-12-27: next-gen ships ON on every platform.) The six next-gen scene variants (static + 5 skin
-- buckets) are the big compiles (MEASURED desktop GL 19 - 22 ms each, the post shaders ~2 ms; Xbox / ANGLE
-- 2 - 5 s each). They are compiled AHEAD of the field: on the front end's idle screens (title / top menu, one
-- per frame), behind the LOADING screen when it is on (LoadSlice.warmList), and - on a slow-compile driver
-- (OpenGL ES / ANGLE, or one variant measured >= SLOW_COMPILE_MS) - while the field already runs: until the
-- set is complete the scene draws with the classic shaders + blob shadows (no stall), one variant compiled per
-- frame, then next-gen switches on by itself. Every effect ends ON; nothing is turned off in the settings.
-- the frame state the field's Gfx._bind will make for these settings (only what the variant key reads)
function Gfx.predictState(eff)
  eff = eff or Gfx.eff()
  local want = Gfx.want(eff)
  local c = Gfx.caps()
  local st = { eff = eff, ng = want.ng and true or false }
  st.mrt = st.ng
  st.pcss = (st.ng and eff.ngPcss and c.depthTex) and true or false
  if st.mrt and eff.ngMotion and eff.ngAa == "taa" and c.hdr then st.vel = true end
  st.surf = require("src.colosseum.render.gfx.GfxSurface").frameState(st, eff, c)
  if st.mrt and st.surf.aoMin and eff.ngSsao ~= "off" and (c.mrtCount or 4) >= (st.vel and 4 or 3) then st.aux = true end
  return st
end
-- the next-gen variants still to compile for these settings: { { bucket, mrt, st, key } ... }, key
function Gfx.warmJobs(eff)
  if Gfx.disabled then return {} end
  eff = eff or Gfx.eff()
  if eff.shaderWarm == false then return {} end
  local st = Gfx.predictState(eff)
  if not st.ng then return {} end
  local key = Gfx.warmKey(st.mrt, st)
  if Gfx.warmed[key] then return {}, key end
  local list = {}
  local okC, CS = pcall(require, "src.colosseum.render.CmdlSkin")
  if not Gfx.hasVariant(nil, st.mrt, st) then list[#list + 1] = { bucket = nil, mrt = st.mrt, st = st, key = key } end
  for _, b in ipairs(okC and CS.BUCKETS or {}) do
    if not Gfx.hasVariant(b, st.mrt, st) then list[#list + 1] = { bucket = b, mrt = st.mrt, st = st, key = key } end
  end
  for _, b in ipairs(Plain606.buckets(st)) do if not Gfx.hasVariant(b, st.mrt, st) then list[#list + 1] = { bucket = b, mrt = st.mrt, st = st, key = key } end end -- droid606
  if #list == 0 then Gfx.warmed[key] = true end
  return list, key
end
-- compile queued variants: at least one, more while under maxMs; returns how many, and whether the set is done
Gfx.warmQ = nil
function Gfx.warmTick(maxMs)
  local q = Gfx.warmQ
  if not q then
    local list, key = Gfx.warmJobs()
    if #list == 0 then return 0, true end
    q = { list = list, key = key, t0 = now(), n = #list }
    Gfx.warmQ = q
  end
  local t0, n = now(), 0
  if Build4.can() then -- hitch1: handed to the driver's threads, one a frame; Build4.pump takes them when they are done
    local keep, sent, lone = {}, false, false
    for _, j in ipairs(q.list) do
      local r, new4
      if not sent or Build4.flying(Gfx.key4(j.bucket, j.mrt, j.st) or "") or Gfx.hasVariant(j.bucket, j.mrt, j.st) then r, new4 = Build4.ahead(j.bucket, j.mrt, j.st) end
      if r == "there" then n = n + 1 else keep[#keep + 1] = j end
      if new4 then sent = true elseif r == nil and not sent then lone = true; break end
    end
    if not lone then q.list = keep; if #keep > 0 then return n, false end end
  end
  while #q.list > 0 do
    local j = table.remove(q.list, 1)
    Gfx.variant(j.bucket, j.mrt, j.st)
    n = n + 1
    if (now() - t0) * 1000 >= (maxMs or 0) then break end
  end
  Gfx.stats.warmAhead = (Gfx.stats.warmAhead or 0) + n
  if #q.list == 0 then
    Gfx.warmed[q.key] = true
    Gfx.warmQ = nil
    Gfx.stats.warmAheadKey = q.key
    pcall(function() require("src.colosseum.LoadLog").step(("next-gen shaders ready ahead: %d in %.1f s"):format(q.n, now() - q.t0)) end)
    return n, true
  end
  return n, false
end
-- a driver whose compiles stall for seconds (OpenGL ES / ANGLE, or measured)
Gfx.SLOW_FORCE = nil -- true / false: overrides the detection (tests, harnesses)
function Gfx.slowCompile()
  if Gfx.SLOW_FORCE ~= nil then return Gfx.SLOW_FORCE end
  if Gfx.stats.slowCompile then return true end
  local okP, p = pcall(function() return require("src.colosseum.render.gfx.GfxCaps7").probe() end)
  if okP and type(p) == "table" and p.es then return true end
  local r = tostring(Gfx.caps().renderer or "")
  return r:find("ANGLE", 1, true) ~= nil or r:find("Direct3D", 1, true) ~= nil
end
-- the field's bind on a slow-compile driver: true = draw this frame without the next-gen variants (one more compiled)
function Gfx.holdNg(eff)
  if not Gfx.slowCompile() then return false end
  local drawNo = Gfx._drawNo or 0
  if Gfx._holdDraw == drawNo then return Gfx._holdLast end -- once per screen frame (a frame can bind twice)
  Gfx._holdDraw = drawNo
  local list = Gfx.warmQ and Gfx.warmQ.list or Gfx.warmJobs(eff)
  if #list == 0 then Gfx._holdLast = false; return false end
  local _, done = Gfx.warmTick(0)
  Gfx._holdLast = not done
  if not done then Gfx.stats.ngHeld = (Gfx.stats.ngHeld or 0) + 1 end
  return not done
end
-- the front end's idle screens (title, top menu): one variant per frame (several per frame on a fast driver)
Gfx.FRONT_WARM = { title = true, top = true, nlogo = true }
function Gfx.frontWarm(host)
  local gm = host and host.game
  if not gm or gm.mode == "field" or not Gfx.FRONT_WARM[gm.state or ""] then return end
  if Gfx._frontIdle and not Gfx.warmQ then
    Gfx._frontIdle = Gfx._frontIdle - 1 -- (set done: looked at again every 60 frames - a settings change)
    if Gfx._frontIdle > 0 then return end
  end
  local t7 = now() -- droid607: between two long builds the title moves and answers for as long as one took (they came frame after frame)
  if Gfx._frontRest and t7 < Gfx._frontRest then return end
  local _, done = Gfx.warmTick(Gfx.slowCompile() and 0 or 8)
  Gfx._frontIdle = done and 60 or nil
  local d7 = now() - t7
  Gfx._frontRest = d7 > 0.05 and now() + math.min(d7, 0.5) or nil -- droid607
end

-- round-1 names (tools / tests)
function Gfx.variantStatic() return Gfx.variant(nil, true) end
function Gfx.variantSkin(bucket) return Gfx.variant(bucket, true) end

-- whether shadow maps can be compared in hardware (a depth canvas with a
-- comparison mode and a sampler2DShadow that compiles)
local hwPcf
function Gfx.hwPcf()
  if Gfx.forceNoHwPcf then return false end
  if hwPcf ~= nil then return hwPcf end
  hwPcf = false
  local c = Gfx.caps()
  if not c.depthTex then return false end
  pcall(function()
    local d = love.graphics.newCanvas(4, 4, { format = c.depthFmt, readable = true, dpiscale = 1 })
    d:setDepthSampleMode("lequal")
    local sh = love.graphics.newShader([[
uniform sampler2DShadow sm;
#if __VERSION__ >= 130
float tap(vec3 c) { return texture(sm, c); }
#else
float tap(vec3 c) { return shadow2D(sm, c).r; }
#endif
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen) { return vec4(tap(vec3(uv, 0.5))); }
]])
    sh:send("sm", d)
    hwPcf = true
    d:release()
    sh:release()
  end)
  return hwPcf
end

local function vec3s(list, n, fill)
  local out = {}
  for i = 1, n do out[i] = list[i] or fill end
  return out
end

Gfx._hasU = setmetatable({}, { __mode = "k" }) -- ngdefault2: shader -> { uniform name -> bool }
Gfx._sendWrap = setmetatable({}, { __mode = "k" }) -- gfxperf2: shader -> its send wrapper (sendFrame)
-- the per-frame uniforms, once per shader per frame
local function sendFrame(sh, st)
  if st.sent[sh] then return end
  st.sent[sh] = true
  st.roomSent[sh] = nil
  if type(sh) == "userdata" then -- droid607: the frame's values are worked out once, a shader is sent those that changed (GfxSend607)
    local ok7, e7 = pcall(Send607.frame, sh, st, Gfx._sendFrame)
    if ok7 and e7 then return end
    if not ok7 then err("send once", e7); Send607.held[sh] = nil end
  end
  local ok, e = pcall(function()
    local eff = st.eff
    -- uniforms a variant does not use are optimised out (the single-target
    -- one has no normal / reflectivity output): skipped
    local raw = sh
    -- ngdefault2: hasUniform answered once per shader and name (was ~360 C calls a frame on the phone proxy)
    local hu = Gfx._hasU[raw]
    if not hu then hu = {}; Gfx._hasU[raw] = hu end
    local wrap = Gfx._sendWrap[raw] -- gfxperf2: the send wrapper made once per shader (was a table + closure per shader per frame)
    if not wrap then
      wrap = { send = function(_, name, ...)
        local h = hu[name]
        if h == nil then h = raw:hasUniform(name) and true or false; hu[name] = h end
        if h then raw:send(name, ...) end
      end }
      Gfx._sendWrap[raw] = wrap
    end
    sh = wrap
    sh:send("ngOn", st.ng and 1 or 0)
    sh:send("ngLight", (st.ng and eff.ngLighting) and 1 or 0)
    sh:send("ngBump", (st.ng and eff.ngNormals) and 0.55 or 0)
    sh:send("ngSpec", (st.ng and eff.ngSpecular) and 0.55 or 0)
    sh:send("ngShadowOn", st.shadowReady and 1 or 0)
    sh:send("ngRefl", (st.ng and eff.ngSsr ~= "off") and 0.55 or 0)
    sh:send("ngKeyDir", st.keyView or { 0, 1, 0 })
    sh:send("ngKeyCol", st.keyCol or { 1, 1, 1 })
    sh:send("ngUpView", st.upView or { 0, 1, 0 })
    local id = Gfx.SCRATCH and IDO or GM.ortho(-1, 1, -1, 1, -1, 1) -- gfxperf2: IDO / rowsi (were 1 + 3 x 5 new tables per shader per frame)
    sh:send("ngToLight0", "row", rowsi(st.toLight and st.toLight[1] or id))
    sh:send("ngToLight1", "row", rowsi(st.toLight and (st.toLight[2] or st.toLight[1]) or id))
    sh:send("ngCascades", st.cascades or 1)
    sh:send("ngInvProj", "row", rowsi(st.invProj or GM.inverse(GM.perspective(1, 1, 2, 4000))))
    sh:send("ngShadowMap", st.shadowTex or (st.pcss and Gfx.dummyImage() or Gfx.dummyShadow()))
    sh:send("ngShadowTexel", { 1 / (st.shadowRes or 1024), 1 / (st.shadowRes or 1024) })
    sh:send("ngShadowBias", st.shadowBias or 0.0012)
    sh:send("ngPcf", st.pcf or 1)
    -- the room's own lights (view space)
    local R = st.lightU
    if R then
      sh:send("ngAmb", R.amb)
      sh:send("ngInfDir", unpack(vec3s(R.infDir, 3, { 0, 1, 0 })))
      sh:send("ngInfCol", unpack(vec3s(R.infCol, 3, { 0, 0, 0 })))
      sh:send("ngInfCount", #R.infDir)
      local n = #R.loc
      if n > 0 then
        local pos, col, k, a, dir = {}, {}, {}, {}, {}
        for i, l in ipairs(R.loc) do
          pos[i], col[i], k[i], a[i], dir[i] = l.pos, l.col, l.k, l.a, { l.dir[1], l.dir[2], l.dir[3] }
        end
        sh:send("ngLocPos", unpack(pos))
        sh:send("ngLocCol", unpack(col))
        sh:send("ngLocK", unpack(k))
        sh:send("ngLocA", unpack(a))
        sh:send("ngLocDir", unpack(dir))
      end
      sh:send("ngLocCount", n)
    else
      sh:send("ngInfCount", 0)
      sh:send("ngLocCount", 0)
    end
    local fog = st.fogU
    sh:send("ngFog", fog and { fog[1], fog[2], 1 } or { 0, 1, 0 })
    sh:send("ngFogCol", fog and { fog[3], fog[4], fog[5] } or { 0, 0, 0 })
    -- graphics round 3
    local RS = st.lightU
    sh:send("ngInfSpec", RS and RS.infSpec or { 0, 0, 0 })
    if RS and #RS.loc > 0 then
      local fl = {}
      for i, l in ipairs(RS.loc) do fl[i] = l.spec or 0 end
      sh:send("ngLocSpec", unpack(fl))
    end
    sh:send("ngRoomSpec", (st.ng and eff.ngRoomSpec) and 1 or 0)
    sh:send("ngPcssK", st.pcssK or { 0, 0 })
    local sp = st.spot
    sh:send("ngSpotIdx", sp and sp.idx or -1)
    sh:send("ngToSpot", "row", rowsi(sp and sp.toSpot or id)) -- gfxperf2: rowsi
    sh:send("ngSpotMap", sp and sp.tex or Gfx.dummyImage())
    sh:send("ngSpotTexel", sp and { 1 / sp.res, 1 / sp.res } or { 1, 1 })
    sh:send("ngSpotBias", sp and sp.bias or 0.002)
    sh:send("ngCharShade", (st.ng and eff.ngCharShade) and 1 or 0)
    sh:send("ngJitter", st.jitterNdc or { 0, 0 })
    -- graphics round 4: the highlight model and its soft cap
    sh:send("ngSpecModel", eff.ngHighlights == "r3" and 0 or 1)
    sh:send("ngHiCap", Gfx.HI_CAP)
    -- graphics round 5: surface maps / parallax / AO mix (GfxSurface)
    require("src.colosseum.render.gfx.GfxSurface").sendFrame(raw, st)
  end)
  if not ok then err("send", e) end
end

Gfx._sendFrame = sendFrame -- droid606 (GfxPlain606.record reads the settings' switches off it)

-- per draw: whether this draw is the room (its own lights) or a character
local function sendDraw(sh, st)
  local v = st.drawRoom and 1 or 0
  if st.roomSent[sh] ~= v then
    st.roomSent[sh] = v
    if sh:hasUniform("ngRoomLit") then pcall(sh.send, sh, "ngRoomLit", v) end
  end
  require("src.colosseum.render.gfx.GfxScene64").sendDraw(sh, st) -- droid604: PRE
  -- round 3: this draw's last-frame camera x model (motion vectors)
  if st.vel and sh:hasUniform("ngPrevVP") then
    local m = st.drawMotion
    pcall(sh.send, sh, "ngPrevVP", "row", rowsi(m and m.prev or st.drawVp or st.vp)) -- gfxperf2: rowsi (was 5 new tables per draw)
    if sh:hasUniform("ngHasVel") then pcall(sh.send, sh, "ngHasVel", m and 1 or 0) end
  end
end
Gfx._sendDraw = sendDraw

local dummyImage
function Gfx.dummyImage()
  if not dummyImage then
    local d = love.image.newImageData(1, 1)
    d:setPixel(0, 0, 1, 1, 1, 1)
    dummyImage = love.graphics.newImage(d)
  end
  return dummyImage
end

local dummyShadow, dummyShadowHw
function Gfx.dummyShadow()
  if Gfx.hwPcf() then
    if not dummyShadowHw then
      local c = Gfx.caps()
      dummyShadowHw = love.graphics.newCanvas(4, 4, { format = c.depthFmt, readable = true, dpiscale = 1 })
      love.graphics.push("all")
      love.graphics.setCanvas({ depthstencil = dummyShadowHw })
      love.graphics.clear(false, false, true)
      love.graphics.pop()
      dummyShadowHw:setDepthSampleMode("lequal")
    end
    return dummyShadowHw
  end
  if not dummyShadow then
    local d = love.image.newImageData(1, 1)
    d:setPixel(0, 0, 1, 1, 1, 1)
    dummyShadow = love.graphics.newImage(d)
  end
  return dummyShadow
end

-- ---- canvases for a frame -------------------------------------------------------------------
local managed = setmetatable({}, { __mode = "k" })
local targets = {} -- depth / normal by size
local function target(name, w, h, opts)
  local t = targets[name]
  if t and t.w == w and t.h == h then return t.c end
  if t then pcall(t.c.release, t.c) end
  local ok, c = pcall(love.graphics.newCanvas, w, h, opts)
  if not ok then err("canvas " .. name, c); targets[name] = nil; return nil end
  pcall(c.setFilter, c, "nearest", "nearest")
  pcall(c.setWrap, c, "clamp", "clamp")
  targets[name] = { c = c, w = w, h = h }
  return c
end

function Gfx.releaseTargets()
  for _, t in pairs(targets) do pcall(t.c.release, t.c) end
  targets = {}
  pcall(function() require("src.colosseum.render.gfx.GfxPost").release() end)
  pcall(function() require("src.colosseum.render.gfx.GfxProbe7").release() end) -- round 7
end

-- ---- bind (after the screen bound its scene canvas, before it clears) -------------------------
function Gfx.bind(owner, kind)
  local ok, e = pcall(Gfx._bind, owner, kind)
  if not ok then err("bind", e); Gfx.frame = nil end
end

function Gfx._bind(owner, kind)
  Gfx.frame = nil
  drawDepth = 0 -- gfxperf2: a frame starts at depth 0 whatever the last one did
  if mrtPend then mrtResolve() end; mrtDepth = 0 -- gfxperf3: an unfinished frame's model set: put back what the old code had bound
  if kind == "battle" and not Gfx._hud10 then -- round 10: HUD LAYOUT (GfxHud10)
    Gfx._hud10 = true
    pcall(function() local Hd = require("src.colosseum.render.gfx.GfxHud10"); Hd.install(); Hd.apply_settings(Gfx.eff()) end)
  end
  -- inert until installed (ColosseumRuntime / a harness): tools that draw a
  -- Field without the runtime keep the round-36 picture
  local c = owner.canvas
  if not c then return end
  if Gfx.disabled or not Gfx._global then
    Gfx.stats.last = nil
    if managed[c] then -- back to the plain canvas the screen would make
      local w, h = c:getDimensions()
      owner.canvas = love.graphics.newCanvas(w, h, { dpiscale = 1 })
      love.graphics.setCanvas({ owner.canvas, depth = true })
    end
    return
  end
  local eff = Gfx.eff()
  local want = Gfx.want(eff)
  -- ngdefault2: a slow-compile driver with next-gen variants still compiling: this frame classic + blob shadows
  -- (scene canvas kept as it is: no re-make when next-gen comes on a few frames later)
  if want.ng and (kind == "field" or kind == "battle" or kind == "event") then
    local okH, held = pcall(Gfx.holdNg, eff)
    if okH and held then
      want = { ng = false, msaa = want.msaa, fmt = want.fmt, hdr = false, shadowMap = false,
        blob = eff.shadows == "map" or eff.shadows == "blob" }
    end
  end
  local G = g()
  local w, h = c:getDimensions()
  local m = managed[c]
  if not (m and m.msaa == want.msaa and m.fmt == want.fmt) then
    local opts = { dpiscale = 1 }
    if want.msaa > 0 then opts.msaa = want.msaa end
    if want.fmt ~= "normal" then opts.format = want.fmt end
    local ok, made = pcall(G.newCanvas, w, h, opts)
    if not ok then
      err("scene canvas", made)
      ok, made = pcall(G.newCanvas, w, h, { dpiscale = 1 })
      want.msaa, want.fmt, want.ng, want.hdr = 0, "normal", false, false
    end
    if ok then
      managed[made] = { msaa = want.msaa, fmt = want.fmt }
      owner.canvas = made
      c = made
      G.setCanvas({ c, depth = true })
    end
  end
  local st = { owner = owner, kind = kind, eff = eff, ng = want.ng, hdr = want.hdr, scene = c, sent = {}, roomSent = {},
    blob = want.blob, scale = Gfx.scale or 1, profile = Gfx.profile, debugView = Gfx.debugView, t0 = now() }
  if want.ng then
    local caps = Gfx.caps()
    st.depth = target("depth", w, h, { format = caps.depthFmt, readable = true, dpiscale = 1 })
    st.normal = target("normal", w, h, { dpiscale = 1 })
    if st.depth and st.normal then
      if not D60.CLEARS then -- droid60: (cleared together with the other targets below)
      G.setCanvas(st.normal)
      G.clear(0.5, 0.5, 0, 1)
      end
      G.setCanvas({ c, depthstencil = st.depth })
    else
      st.ng = false
      st.depth, st.normal = nil, nil
    end
  end
  st.mrt = (st.ng and st.normal) and true or false
  -- round 3: motion vectors (an rgba16f target) for TAA, PCSS
  st.pcss = (st.ng and eff.ngPcss and Gfx.caps().depthTex) and true or false
  if st.mrt and eff.ngMotion and eff.ngAa == "taa" and Gfx.caps().hdr then
    st.vel = target("velocity", w, h, { format = "rgba16f", dpiscale = 1 })
    if st.vel and not D60.CLEARS then -- droid60
      G.setCanvas(st.vel)
      G.clear(0, 0, 0, 0)
      G.setCanvas({ c, depthstencil = st.depth })
    end
  end
  -- round 5: surface maps (GfxSurface / GfxHeight); the material AO target
  -- (rgba8, white) when AO MIX = MIN and the GPU has a canvas to spare
  local Surf = require("src.colosseum.render.gfx.GfxSurface")
  st.surf = Surf.frameState(st, eff, Gfx.caps())
  if st.mrt and st.surf.aoMin and eff.ngSsao ~= "off" and (Gfx.caps().mrtCount or 4) >= (st.vel and 4 or 3) then
    st.aux = target("aux", w, h, { dpiscale = 1 })
    if st.aux and not D60.CLEARS then -- droid60
      G.setCanvas(st.aux)
      G.clear(1, 1, 1, 1)
      G.setCanvas({ c, depthstencil = st.depth })
    end
  end
  if D60.CLEARS and st.normal then -- droid60: one set, one clear (2 - 3 render passes less on a tile GPU)
    local set, cols = { st.normal }, { { 0.5, 0.5, 0, 1 } }
    if st.vel then set[#set + 1] = st.vel; cols[#cols + 1] = { 0, 0, 0, 0 } end
    if st.aux then set[#set + 1] = st.aux; cols[#cols + 1] = { 1, 1, 1, 1 } end
    G.setCanvas(set)
    G.clear(unpack(cols))
    G.setCanvas({ c, depthstencil = st.depth })
  end
  local okSF, eSF = pcall(Surf.frameStart, st)
  if not okSF then err("surface maps", eSF) end
  -- round 7: the look (GfxLook7): water depth target, the room probe (one face a frame)
  local L7 = require("src.colosseum.render.gfx.GfxLook7")
  st.look = L7.frameState(st, eff)
  local okL7, eL7 = pcall(L7.frameStart, st)
  if not okL7 then err("look", eL7) end
  -- (the probe draws its faces with its own canvases: the scene target again)
  if st.ng and st.normal then G.setCanvas({ c, depthstencil = st.depth }) end
  st.useVariant = (st.ng or want.shadowMap) and true or false
  -- TAA: a sub-pixel camera offset per frame (Halton 2, 3 over 8 frames)
  Gfx.frameNo = (Gfx.frameNo or 0) + 1
  if st.ng and eff.ngAa == "taa" then
    local i = Gfx.frameNo % 8 + 1
    local function halton(n, b) local f, r = 1, 0; while n > 0 do f = f / b; r = r + f * (n % b); n = math.floor(n / b) end return r end
    local jx, jy = (halton(i, 2) - 0.5) * 2 / w, (halton(i, 3) - 0.5) * 2 / h
    st.jitter = { 1, 0, 0, jx, 0, 1, 0, jy, 0, 0, 1, 0, 0, 0, 0, 1 }
    st.jitterPx = { jx * w / 2, jy * h / 2 }
    st.jitterNdc = { jx, jy }
  end
  -- particles drawn inside the scene pass (next-gen)
  Gfx.particlesInScene = st.ng and eff.ngParticles and st.depth ~= nil or false
  st.shadowPending = want.shadowMap
  st.shadowRes = math.max(256, math.min(eff.shadowRes or 1024, 4096))
  -- round 4: ENHANCED TEXTURE MAPS: the texture agent's binder reads TE.active
  -- (only when its module is loaded; its files are not edited)
  local TE = package.loaded["src.colosseum.tex.TexEnhance"]
  if type(TE) == "table" then TE.active = (st.ng and eff.ngTexMaps ~= false and eff.ngSurfMaps ~= "off") and true or false end
  Gfx.frame = st
end

-- the camera of the frame (from the first model draw with a view: the room /
-- the battle stage), the key light, the matrices the variant needs
function Gfx._frameCamera(st, vp, view)
  st.cam = true
  st.vp, st.view = vp, view
  local iv = GM.inverse(view)
  local proj = iv and GM.mul4(vp, iv)
  st.proj = proj
  st.invProj = proj and GM.inverse(proj)
  st.invVp = GM.inverse(vp)
  st.eye = iv and { iv[4], iv[8], iv[12] } or { 0, 0, 0 }
  local owner, kind = st.owner, st.kind
  -- outdoors (rooms named *_out*, open-air stages, the world map): the room
  -- casts shadows too; indoors only people / props cast (room shells hide
  -- ceilings and outer walls)
  local name = tostring((owner.rec and owner.rec.name) or (owner.stageRec and owner.stageRec.name) or owner.stageName or "")
  if kind == "event" then name = tostring(owner._ev34 and owner._ev34.archive or "") end
  st.outdoor = kind == "world" or Gfx.isOutdoor(name)
  -- the focus (shadow maps, local lights): the field camera's target, the
  -- battle's middle, else the point the camera looks at
  local fx, fy, fz
  if kind == "field" and owner.camTarget then fx, fy, fz = owner.camTarget[1], owner.camTarget[2], owner.camTarget[3]
  elseif kind == "field" and owner.player then fx, fy, fz = owner.player.x, owner.player.y, owner.player.z
  elseif kind == "battle" then
    local n = 0
    fx, fy, fz = 0, 0, 0
    for _, a in pairs(owner.actors or {}) do if a and a.x then fx, fy, fz, n = fx + a.x, fy + a.y, fz + a.z, n + 1 end end
    for _, a in pairs(owner.trainers or {}) do if a and a.x then fx, fy, fz, n = fx + a.x, fy + a.y, fz + a.z, n + 1 end end
    if n > 0 then fx, fy, fz = fx / n, fy / n, fz / n else fx = nil end
  end
  if not fx then
    local d = st.outdoor and 160 or 90
    local e = st.eye
    -- -z of the view = forward
    fx, fy, fz = e[1] - view[9] * d, e[2] - view[10] * d, e[3] - view[11] * d
  end
  st.focus = { fx, fy, fz }
  st.roomName = name -- round 6: material kinds (lab / garage panels)
  -- the room's own lights (GfxLights; cacheVersion 38)
  local GL = require("src.colosseum.render.gfx.GfxLights")
  local rec = (st.eff.roomLights ~= false or st.eff.fog ~= false) and GL.forOwner(owner, kind) or nil
  -- round 3: the light sets' clips the scripts play (natives 191 / 190 / 193)
  if rec and rec.clips and st.eff.lightAnim ~= false then
    local okA, r2, n = pcall(function() return GL.animate(rec, GL.requests(owner, kind, Gfx.time or 0)) end)
    if okA and r2 then rec = r2; st.lightsAnimated = n end
  end
  st.roomRec = rec
  st.roomLights = (rec and st.eff.roomLights ~= false) and GL.classic(rec) or nil
  -- key light: the room's brightest infinite light; without one the
  -- characters' light sets (round 1)
  local rdir, rcol = nil, nil
  if rec then rdir, rcol = GL.key(rec) end
  -- round 6: RELIEF LIGHT = ROOM SUN - the room's own directional light, not lifted
  st.sunView = nil
  if rdir then
    local okS, sv = pcall(function() return { GM.normalize(GM.rotate(view, rdir[1], rdir[2], rdir[3])) } end)
    if okS and sv and sv[1] == sv[1] then st.sunView = sv end
  end
  local dir, col
  if rdir then
    dir, col = GM.keyLight({ inf = { { rdir[1], rdir[2], rdir[3], rcol[1], rcol[2], rcol[3] } } }, st.outdoor and 0.5 or 0.6)
    st.keyFrom = "room"
  else
    local lights
    local p = owner.player
    if p and p.m and p.m.rec then lights = p.m.rec.lights end
    if not lights then
      for _, a in pairs(owner.trainers or {}) do if a and a.m and a.m.rec and a.m.rec.lights then lights = a.m.rec.lights; break end end
    end
    if not lights then
      for _, a in pairs(owner.actors or owner.npcs or {}) do if a and a.m and a.m.rec and a.m.rec.lights then lights = a.m.rec.lights; break end end
    end
    dir, col = GM.keyLight(lights, st.outdoor and 0.5 or 0.92)
    st.keyFrom = lights and "characters" or "default"
  end
  st.keyWorld, st.keyCol = dir, col
  st.keyView = { GM.normalize(GM.rotate(view, dir[1], dir[2], dir[3])) }
  st.upView = { GM.normalize(GM.rotate(view, 0, 1, 0)) }
  -- view-space light uniforms for the variant
  if st.roomLights then
    local L = { amb = st.roomLights.amb, infDir = {}, infCol = {}, loc = {}, infSpec = { 0, 0, 0 } }
    for i, l in ipairs(st.roomLights.inf) do
      L.infDir[i] = { GM.normalize(GM.rotate(view, l[1], l[2], l[3])) }
      L.infCol[i] = { l[4], l[5], l[6] }
      L.infSpec[i] = l.spec and 1 or 0
    end
    L.loc = GL.locals(rec, view, st.focus, Gfx.variantOpts(false).nlocal)
    -- round 4: what-if probes for the GX channel questions (harness overrides
    -- only, not settings): gxAttn = "none" (the channel's attenuation off, as
    -- 0x800D892C's GXSetChanCtrl argument 2 asks), gxAmb = a scale on the
    -- ambient (0.5 = HSD's material ambient 0x80 x the ambient light)
    require("src.colosseum.render.gfx.GfxTone").probeLights(L, st.eff)
    st.lightU = L
    if #L.loc > 0 then st.useVariant = true end
    -- round 3: the strongest spot light near the focus casts its own shadow map
    if st.ng and st.eff.ngSpotShadows and Gfx.caps().depthTex then
      for i, l in ipairs(L.loc) do
        -- (a spot left at the origin is parented to something the port does not place: skipped)
        local w = l.l
        if l.pos[4] > 1.5 and w and w.dir and (w[1] * w[1] + w[2] * w[2] + w[3] * w[3]) > 4 then
          st.spotPending = { idx = i - 1, l = w }; break
        end
      end
    end
  end
  -- fog: the room's, or the event camera's
  local fog = (st.eff.fog ~= false) and GL.fog(rec) or nil
  if not fog and st.eff.fog ~= false and kind == "field" then
    local cut = owner.scripts and owner.scripts.cut
    local cam = cut and cut.cam
    local nm = type(cam) == "table" and (cam.name or cam.file) or nil
    local f2 = nm and GL.cameraFog(owner, nm)
    if f2 then fog = GL.fog({ fog = f2 }) end
  end
  st.fogU = fog
  if fog then st.useVariant = true end
  -- depth of field: script scenes only (the field's scene camera, event rooms)
  if st.ng and st.eff.ngDof then
    local cut = owner.scripts and owner.scripts.cut
    if (cut and cut.cam) or kind == "event" then st.dofFocus = true end
  end
end

function Gfx.isOutdoor(name)
  name = tostring(name or "")
  return name:find("_out", 1, true) ~= nil or name:find("cloud", 1, true) ~= nil or name:find("valley", 1, true) ~= nil
    or name:find("_colo", 1, true) ~= nil
end

-- casters for the shadow map
local riderO, riderV, riderVp = {}, m16(), m16() -- gfxperf2: the journey rider's shadow draw scratch (opts, view x W, vp x W)
local function casters(owner, kind, out)
  local list = out or {} -- gfxperf2: out = a reused list (the shadow pass), cleared here
  if out then for i = #out, 1, -1 do out[i] = nil end end
  local function add(a)
    if a and not a.hidden and (a.fade == nil or a.fade > 0.5) and a.draw and not a.noCast77 then list[#list + 1] = a end -- xdcatch17: XD battlers / trainers cast the game's own silhouette shadow (src/xd/Xd77BattlerShadow), not a second shadow-map one
  end
  if kind == "event" then
    local ev = owner._ev34
    for _, s in pairs(ev and ev.sets or {}) do
      local a = s.a
      local r = a and a.m and a.m.rec
      if s.shown and a and r and r.type ~= 0x02 then add(a) end
    end
    return list
  end
  if kind == "world" then
    -- the rider only (the journey's land is baked like a room's)
    local j = owner.events and owner.events._travel34
    local r = j and j.rider
    if r and r.m and r.m.mesh and j.pathMatrix then
      list[#list + 1] = { x = nil, draw = function(_, vp, view, opts)
        local W = j:pathMatrix()
        if not W then return end
        if Gfx.SCRATCH then -- gfxperf2: shadow-pass only (CmdlMesh.draw copies the numbers at once): scratch opts + matrices
          local o = riderO
          for k in pairs(o) do o[k] = nil end
          for k, v in pairs(opts or {}) do o[k] = v end
          o.view = mul4i(riderV, view, W)
          o.noSort = true
          r.m.mesh:draw(mul4i(riderVp, vp, W), o)
          return
        end
        local o = {}
        for k, v in pairs(opts or {}) do o[k] = v end
        o.view = GM.mul4(view, W)
        o.noSort = true
        r.m.mesh:draw(GM.mul4(vp, W), o)
      end }
    end
    return list
  end
  if owner.player and not owner.playerHidden then add(owner.player) end
  for _, n in ipairs(owner.npcs or {}) do add(n) end
  if owner.partner and owner.scripts and owner.scripts.cut and owner.scripts.cut.partnerShown
      and owner.scripts.cut:partnerShown() then add(owner.partner) end
  for _, a in pairs(owner.trainers or {}) do add(a) end
  for _, a in pairs(owner.actors or {}) do add(a) end
  do local FW = package.loaded["src.colosseum.follow.Follow"]; if FW and FW.shadowCasters then pcall(FW.shadowCasters, owner, add) end end -- fgait3: the walking POKeMON (yours, other players') are no NPCs: they had no shadow
  do -- cptrees2: the ROAD's leaf-card trees (road decor, plus/foliage/FieldFoliage) cast too - only hero / mid ones (an impostor casts nothing); shadowCull trims them per cascade
    local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
    local rs = RP and RP.state
    if rs and rs.f == owner and rs.decor then for _, a in ipairs(rs.decor) do local t = a.cpTree; if t and t.tier ~= "far" and not a.merged then add(a) end end end
  end
  return list
end
Gfx._casters = casters

-- the cascades: { radius, centre } around the focus; the second one (outdoors,
-- SHADOW CASCADES 2) is wider and pushed forward along the view
function Gfx.cascadeSet(st)
  local R = Gfx.SHADOW_RADIUS[st.kind] or 150
  local f = st.focus
  local n = (st.outdoor and (st.eff.cascades or 1) >= 2 and st.kind ~= "battle") and 2 or 1
  if n == 1 then return { { r = R, c = f } } end
  local v = st.view
  local fx, fz = -(v and v[9] or 0), -(v and v[11] or 1)
  local l = math.sqrt(fx * fx + fz * fz)
  if l < 1e-6 then fx, fz, l = 0, 1, 1 end
  local R1 = R * 2.2
  return { { r = R * 0.55, c = f }, { r = R1, c = { f[1] + fx / l * R1 * 0.45, f[2], f[3] + fz / l * R1 * 0.45 } } }
end

-- ngdefault2: a caster whose whole body is outside this cascade's square (seen along the light) puts nothing
-- in the map: not drawn into it (it was posed and drawn for nothing; JIT-off phones). Distance across the
-- light direction from the cascade centre vs the square's half side + the model's own radius (bounds x scale).
Gfx.SHADOW_CULL = true
function Gfx.casterRadius(a)
  local r = a._ng2Rad
  if r == nil then
    r = 150
    local info = a.m and a.m.mesh and a.m.mesh.info
    local mn, mx = info and info.bmin, info and info.bmax
    if mn and mx then
      local dx, dy, dz = mx[1] - mn[1], mx[2] - mn[2], mx[3] - mn[3]
      r = math.sqrt(dx * dx + dy * dy + dz * dz) * 0.5 + 20
    end
    a._ng2Rad = r
  end
  local s = type(a.scale) == "number" and math.abs(a.scale) or 1
  return r * math.max(s, 1)
end
function Gfx.shadowCull(a, f, L, R, phone) -- gfxperf3: + phone (the small / far static props rule below)
  if not Gfx.SHADOW_CULL or type(a) ~= "table" or type(a.x) ~= "number" or type(a.z) ~= "number" or not (f and L) then return false end
  local vx, vy, vz = a.x - f[1], (type(a.y) == "number" and a.y or f[2]) - f[2], a.z - f[3]
  local ll = math.sqrt(L[1] * L[1] + L[2] * L[2] + L[3] * L[3])
  if ll < 1e-6 then return false end
  local t = (vx * L[1] + vy * L[2] + vz * L[3]) / ll
  local perp2 = vx * vx + vy * vy + vz * vz - t * t
  local lim = R + Gfx.casterRadius(a)
  if perp2 > lim * lim then Gfx.stats.shadowCulled = (Gfx.stats.shadowCulled or 0) + 1; return true end
  if phone and Gfx.PHONE_SHADOW_SMALL and Gfx.phoneSmallFar(a, f, R) then Gfx.stats.shadowPhoneCulled = (Gfx.stats.shadowPhoneCulled or 0) + 1; return true end -- gfxperf3
  return false
end
-- gfxperf3: PHONES leave SMALL STATIC props far from the shadow focus out of the shadow map (phone proxy, grove: ~170
-- shadow draws a redrawn frame, 3/4 of them bushes / stones placed as field actors). A caster with no skeleton (not a
-- person / POKeMON) whose radius (Gfx.casterRadius: half its box diagonal + 20) is under PHONE_SHADOW_SMALL, standing
-- further than PHONE_SHADOW_NEAR x the cascade radius from the focus (on the ground plane), casts nothing there; big
-- props (trees, houses, walls) and everything near the player keep their shadows. nil PHONE_SHADOW_SMALL = off.
Gfx.PHONE_SHADOW_SMALL = 60
Gfx.PHONE_SHADOW_NEAR = 0.45
function Gfx.phoneSmallFar(a, f, R)
  local m = a.m
  if type(m) ~= "table" or not m.mesh or m.mesh.skin or a.cpTree then return false end -- (FieldFoliage trees pick their own shadow tier)
  if Gfx.casterRadius(a) >= Gfx.PHONE_SHADOW_SMALL then return false end
  local dx, dz = a.x - f[1], a.z - f[3]
  local near = (Gfx.PHONE_SHADOW_NEAR or 0.45) * R
  return dx * dx + dz * dz > near * near
end

local shadowOnly -- whether a depth-only canvas works
-- gfxperf2: the shadow pass's scratch: tl[n] = st.toLight for n cascades (sendFrame reads [1] / [2] the same frame)
local shadowScratch = { lp = m16(), lvp = { m16(), m16() }, A = m16(), cl = {}, tl = { { m16() }, { m16(), m16() } } }
Gfx._shadowScratch = shadowScratch -- gfxperf2 (tests)
Gfx.PHONE_SHADOW_EVERY = 2 -- gfxperf2: phones redraw the shadow map every 2nd frame (1 = every frame)
local shadowKeep = { frame = -1 } -- gfxperf2: the last drawn shadow map's state (owner kept weakly below)
setmetatable(shadowKeep, { __mode = "v" }) -- gfxperf2: no screen / map kept alive by it
Gfx._shadowKeep = shadowKeep -- gfxperf2 (tests)
function Gfx._shadowPass(st)
  st.shadowPending = false
  if not st.cam then return end
  if st.profile then pcall(function() require("src.colosseum.render.gfx.GfxPost").sync(true) end) end
  local t0 = now()
  local G = g()
  local caps = Gfx.caps()
  local res = st.shadowRes
  local set = Gfx.cascadeSet(st)
  local n = #set
  local tex = target("shadow" .. n, res * n, res, { format = caps.depthFmt, readable = true, dpiscale = 1 })
  if not tex then return end
  local hw = Gfx.hwPcf() and not st.pcss
  pcall(tex.setDepthSampleMode, tex, hw and "lequal" or nil)
  local L = st.keyWorld
  -- gfxperf2: PHONES redraw the shadow map every PHONE_SHADOW_EVERY frames (measured phone proxy, grove: the shadow
  -- pass = 15 % of the frame, ~420 extra draws). In between, the kept map is used with its kept light matrices x THIS
  -- frame's inverse camera (the map is world-anchored, texel-snapped): static shadows stay exact, moving characters'
  -- shadows are one frame behind (their pose already is: CM.setPose). Same map / size / room / light only.
  local keep = shadowKeep
  local every = (caps.phone and Gfx.SCRATCH) and (Gfx.PHONE_SHADOW_EVERY or 1) or 1
  local fno = Gfx.frameNo or 0
  if every > 1 and keep.tex == tex and keep.n == n and keep.owner == st.owner and keep.roomName == st.roomName and keep.kind == st.kind
      and keep.L1 == L[1] and keep.L2 == L[2] and keep.L3 == L[3] and fno > keep.frame and fno - keep.frame < every then
    st.toLight = shadowScratch.tl[n]
    for i = 1, n do mul4i(st.toLight[i], keep.lvp[i], st.invVp or GM.inverse(st.vp)) end
    st.shadowTex, st.shadowReady, st.cascades = tex, true, n
    st.pcf, st.shadowBias, st.pcssK = keep.pcf, keep.bias, keep.pcssK
    Gfx.stats.shadowReused = (Gfx.stats.shadowReused or 0) + 1
    Gfx.stats.cascades = n
    return
  end
  G.push("all")
  local ok = false
  if shadowOnly ~= false then
    ok = pcall(G.setCanvas, { depthstencil = tex })
    if shadowOnly == nil then shadowOnly = ok end
  end
  if not ok then
    local dummy = target("shadowColour" .. n, res * n, res, { format = "r8", dpiscale = 1 }) or target("shadowColour" .. n, res * n, res, { dpiscale = 1 })
    G.setCanvas({ dummy, depthstencil = tex })
  end
  G.clear(false, false, true)
  st.inShadow = true
  local SC = Gfx.SCRATCH and shadowScratch -- gfxperf2: lp / lvp / A / toLight through per-cascade scratch (were 4 + 1 new tables per cascade per frame)
  st.toLight = SC and SC.tl[n] or {}
  local okd, e = pcall(function()
    for i, cs in ipairs(set) do
      local R, f = cs.r, cs.c
      local D = math.max(R, 150) * 2
      local lv = GM.lookAt(f[1] + L[1] * D, f[2] + L[2] * D, f[3] + L[3] * D, f[1], f[2], f[3])
      -- snap the light's origin to whole texels (no shimmer while walking)
      local tx = 2 * R / res
      local ox, oy = GM.transform(lv, f[1], f[2], f[3])
      lv[4] = lv[4] - (ox - math.floor(ox / tx) * tx)
      lv[8] = lv[8] - (oy - math.floor(oy / tx) * tx)
      local lp, lvp, A, avp
      if SC then -- gfxperf2: scratch (avp and lv stay new tables: they are the casters' / props' vp and view)
        lp = orthoi(SC.lp, -R, R, -R, R, 1, D * 2.2)
        lvp = mul4i(SC.lvp[i], lp, lv)
        mul4i(st.toLight[i], lvp, st.invVp or GM.inverse(st.vp))
        A = SC.A
        A[1], A[4] = 1 / n, (2 * (i - 1) + 1) / n - 1
        avp = GM.mul4(A, lvp)
      else
      lp = GM.ortho(-R, R, -R, R, 1, D * 2.2)
      lvp = GM.mul4(lp, lv)
      st.toLight[i] = GM.mul4(lvp, st.invVp or GM.inverse(st.vp))
      -- into its slot of the map: x squeezed to 1/n of the width
      A = { 1 / n, 0, 0, (2 * (i - 1) + 1) / n - 1, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1 }
      avp = GM.mul4(A, lvp)
      end
      G.setScissor((i - 1) * res, 0, res, res)
      local opts = { flipY = -1, texMatrix = true, noCull = true }
      -- round 9: ROOM SHADOWS = GAME: rooms / stages keep the game's painted shadows
      -- and cast none (the real game's Phenac Stadium floor has no roof shadow)
      if st.outdoor and st.eff.roomShadows == "cast" and (st.eff.ngShadows == "all" or not st.ng) then
        local room = st.owner.room or st.owner.stage
        if st.kind == "field" or st.kind == "battle" then
          if room and (st.eff.ngShadows == "all" or not st.ng) then room:draw(avp, { flipY = -1, texMatrix = true, view = lv, noCull = true, noSort = true }) end
        end
      end
      local cl = casters(st.owner, st.kind, SC and SC.cl or nil) -- gfxperf2: + the reused list
      for _, a in ipairs(cl) do
        if not Gfx.lodSkip(a) and not (st.kind == "field" and Gfx.shadowCull(a, f, L, R, caps.phone)) then a:draw(avp, lv, opts) end -- gfxperf3: + caps.phone -- ngdefault2: + shadowCull (field actors: world x / y / z)
      end
      if (st.kind == "field") and st.owner.props and st.owner.props.draw and not (st.owner.room and st.owner.room.terrain) then st.owner.props:draw(avp, lv, opts) end -- under1: not on a + road (room.terrain): the hidden base room's big door is never drawn there, but its shadow lay on the land as a long dark slab
    end
    if SC then for k = #SC.cl, 1, -1 do SC.cl[k] = nil end end -- gfxperf2: the reused list holds no actor past the pass
  end)
  G.setScissor()
  st.inShadow = false
  if st.profile then pcall(function() require("src.colosseum.render.gfx.GfxPost").sync(true) end) end
  G.pop()
  -- the pass runs before the frame's first model: restoring the scene target
  -- (a temporary depth buffer with `depth = true`) may hand back another
  -- buffer, so its depth is cleared again here
  G.clear(false, false, true)
  if not okd then err("shadow pass", e); return end
  st.shadowTex = tex
  st.shadowReady = true
  st.cascades = n
  st.pcf = (res >= 2048 or st.ng) and 2 or 1
  st.shadowBias = 0.0009 + 0.25 / res
  -- PCSS: texels of penumbra per unit of the map's depth (an angular light size
  -- of ~1.2 degrees): depth range D * 2.2 world units, a texel 2R / res
  local pk = {}
  for i, cs in ipairs(set) do
    local D = math.max(cs.r, 150) * 2
    pk[i] = (D * 2.2) * 0.021 / (2 * cs.r / res)
  end
  st.pcssK = { pk[1] or 0, pk[2] or pk[1] or 0 }
  if SC then -- gfxperf2: what a phone's next frame may reuse (lvp = the scratch per cascade, kept until the next redraw)
    local kp = shadowKeep
    kp.tex, kp.n, kp.owner, kp.roomName, kp.kind, kp.frame = tex, n, st.owner, st.roomName, st.kind, Gfx.frameNo or 0
    kp.L1, kp.L2, kp.L3, kp.lvp = L[1], L[2], L[3], shadowScratch.lvp
    kp.pcf, kp.bias, kp.pcssK = st.pcf, st.shadowBias, st.pcssK
  end
  Gfx.stats.shadowMs = (now() - t0) * 1000
  Gfx.stats.cascades = n
end

-- round 3: the spot light's shadow map: a perspective depth map from the
-- spot's position along its direction, the cone's own angle (where the GX
-- angle attenuation a0 + a1 c + a2 c^2 reaches 0), people and props only
function Gfx.spotCone(a)
  a = a or { 1, 0, 0 }
  local best = 0.5
  for k = 0, 200 do
    local c = 1 - k / 200
    if a[1] + a[2] * c + a[3] * c * c <= 0.001 then best = c; break end
  end
  return math.acos(math.max(-1, math.min(1, best)))
end
function Gfx._spotPass(st)
  local sp = st.spotPending
  st.spotPending = nil
  if not (sp and st.cam) then return end
  local t0 = now()
  local G = g()
  local caps = Gfx.caps()
  local res = st.eff.shadowRes and math.min(1024, st.eff.shadowRes) or 1024
  local tex = target("spotShadow", res, res, { format = caps.depthFmt, readable = true, dpiscale = 1 })
  if not tex then return end
  pcall(tex.setDepthSampleMode, tex, nil)
  local l = sp.l
  local d = l.dir
  local half = Gfx.spotCone(l.a)
  local fov = math.min(math.rad(150), math.max(math.rad(10), half * 2 * 1.15))
  local far = 900
  local lv = GM.lookAt(l[1], l[2], l[3], l[1] + d[1] * 100, l[2] + d[2] * 100, l[3] + d[3] * 100)
  local lp = GM.perspective(fov, 1, 2, far)
  local lvp = GM.mul4(lp, lv)
  G.push("all")
  local ok = pcall(G.setCanvas, { depthstencil = tex })
  if not ok then
    local dummy = target("spotColour", res, res, { dpiscale = 1 })
    G.setCanvas({ dummy, depthstencil = tex })
  end
  G.clear(false, false, true)
  st.inShadow = true
  local okd, e = pcall(function()
    local opts = { flipY = -1, texMatrix = true, noCull = true }
    for _, a in ipairs(casters(st.owner, st.kind)) do
      if not Gfx.lodSkip(a) then a:draw(lvp, lv, opts) end
    end
    if st.kind == "field" and st.owner.props and st.owner.props.draw then st.owner.props:draw(lvp, lv, opts) end
  end)
  st.inShadow = false
  G.pop()
  G.clear(false, false, true)
  if not okd then err("spot shadow", e); return end
  st.spot = { idx = sp.idx, tex = tex, res = res, toSpot = GM.mul4(lvp, st.invVp or GM.inverse(st.vp)), bias = 0.0015 }
  Gfx.stats.spotMs = (now() - t0) * 1000
end

-- ---- the CmdlMesh wrappers ---------------------------------------------------------------------
function Gfx.installGlobal()
  if Gfx._global then return end
  Gfx._global = true
  local CM = require("src.colosseum.render.CmdlMesh")
  local CS = require("src.colosseum.render.CmdlSkin")
  -- round 10: the TObj TEV colour stage in CM.PIXEL before any scene shader is built (GfxTev)
  pcall(function() local T = require("src.colosseum.render.gfx.GfxTev"); T.install(); T.apply_settings(Gfx.eff()) end)
  -- round 11: the extra TObj layers (Spinda's eyes ...) in CM.VERTEX / CM.PIXEL, after the TEV stage (GfxLayers)
  pcall(function() local Ly = require("src.colosseum.render.gfx.GfxLayers"); Ly.install(); Ly.apply_settings(Gfx.eff()) end)
  pcall(function() require("src.colosseum.plus.legends.CanopyFade").installShader() end) -- legends20: the leaves' screen door in front of Wes (plus/legends/CanopyFade), in CM.PIXEL before any scene shader
  pcall(function() require("src.colosseum.render.gfx.GfxMood10").install() end) -- round 10: AREA MOOD in the tone-map pass
  local oDraw, oShader, oSkinShader = CM.draw, CM.shader, CS.shader
  local GMat = require("src.colosseum.render.gfx.GfxMaterial")
  GMat.install()
  pcall(function() require("src.colosseum.render.gfx.GfxLights").install() end)
  pcall(D60.install) -- droid60
  local function rulesOn(st)
    return not Gfx.disabled and Gfx.eff().matColours == "game" and not (st and st.inShadow)
  end
  Gfx._rulesOn = rulesOn
  CM.shader = function(...)
    local st = Gfx.frame
    if st and st.useVariant and not st.inShadow then
      if not st.warmChecked then local ok4, r4 = pcall(Build4.prewarm, st); if ok4 and r4 then st.warmChecked = true end end -- hitch1: handed to the driver's threads where it has them
      if not st.warmChecked then st.warmChecked = true; pcall(Gfx.prewarm, st) end -- round 8
      if not st.warm606 then st.warm606 = true; pcall(Plain606.warm, st) end -- droid606
      local b6 = st.drawModel and Plain606.pick(st, st.drawModel) or nil -- droid606: a plain model: the shader without what it never uses
      local v = b6 and Gfx.frameVariant(b6, st.mrt, st) or Gfx.frameVariant(nil, st.mrt, st) -- gfxperf2: once per frame per bucket (was Gfx.variant per draw)
      if v then sendFrame(v, st); sendDraw(v, st); return v end
    end
    if rulesOn(st) then
      local c = GMat.classic(nil)
      if c then return c end
    end
    return oShader(...)
  end
  CS.shader = function(self, ...)
    local st = Gfx.frame
    if st and st.useVariant and not st.inShadow and self.mode == "gpu" then
      local b = CS.bucketFor and CS.bucketFor(self.np)
      local v = b and Gfx.frameVariant(b, st.mrt, st) -- gfxperf2: once per frame per bucket
      if v then sendFrame(v, st); sendDraw(v, st); return v end
    end
    if self.mode == "gpu" and rulesOn(st) then
      local b = CS.bucketFor and CS.bucketFor(self.np)
      local c = b and GMat.classic(b)
      if c then return c end
    end
    return oSkinShader(self, ...)
  end
  -- round 3: last frame's bone palette (motion vectors): copied before each pose
  local oSkinPose, oSkinSend = CS.pose, CS.send
  local ffi = require("ffi")
  CS.pose = function(self, ...)
    if D60.REPOSE and D60.posed(self, Gfx.frame, ...) then return end -- droid602: the bones already hold this very pose (a mirror image, two people of one model in step)
    if self.mode == "gpu" and self.boneData and Gfx._motionWanted then
      local size = self.boneData:getSize()
      if not self._gfxPrevBones or self._gfxPrevBones:getSize() ~= size then
        self._gfxPrevBones = love.data.newByteData(size)
        ffi.copy(self._gfxPrevBones:getFFIPointer(), self.boneData:getFFIPointer(), size)
      elseif self._gfxPoseFrame ~= Gfx.frameNo then
        ffi.copy(self._gfxPrevBones:getFFIPointer(), self.boneData:getFFIPointer(), size)
      end
      self._gfxPoseFrame = Gfx.frameNo
    end
    return oSkinPose(self, ...)
  end
  CS.send = function(self, sh, ...)
    local r = oSkinSend(self, sh, ...)
    local st = Gfx.frame
    if st and st.vel and self.mode == "gpu" and sh and sh.hasUniform and sh:hasUniform("ngPrevBones") then
      -- not posed since last frame: it did not move (the current palette is the previous one)
      local prev = (self._gfxPrevBones and self._gfxPoseFrame == Gfx.frameNo) and self._gfxPrevBones or self.boneData
      pcall(sh.send, sh, "ngPrevBones", prev)
    end
    return r
  end
  -- the shadow pass draws people again: they keep the pose of their last
  -- draw (one frame behind in the shadow) instead of being posed twice
  local oPose = CM.setPose
  CM.setPose = function(self, ...)
    local st = Gfx.frame
    if st and st.inShadow and self.skin and self._gfxPosed then return true end
    self._gfxPosed = true
    return oPose(self, ...)
  end
  local function plainDraw(self, vp, opts)
    if rulesOn(Gfx.frame) then return GMat.with(self, oDraw, self, vp, opts) end
    return oDraw(self, vp, opts)
  end
  CM.draw = function(self, vp, opts)
    local st = Gfx.frame
    if not st or st.inShadow then
      if st and st.inShadow then return oDraw(self, vp, opts) end
      return plainDraw(self, vp, opts)
    end
    if not st.cam and opts and opts.view and st.preview then
      -- round 7: a menu 3D picture's own small frame (GfxPreview7)
      local ok, e = pcall(function() require("src.colosseum.render.gfx.GfxPreview7").camera(st, vp, opts) end)
      if not ok then err("preview camera", e); st.cam = false end
    elseif not st.cam and opts and opts.view then
      local ok, e = pcall(Gfx._frameCamera, st, vp, opts.view)
      if not ok then err("camera", e); st.cam = false end
    end
    if st.shadowPending and st.cam then
      local ok, e = pcall(Gfx._shadowPass, st)
      if not ok then err("shadow", e) end
    end
    if st.spotPending and st.cam then
      local ok, e = pcall(Gfx._spotPass, st)
      if not ok then err("spot", e) end
    end
    -- round 3: motion vectors - this draw's camera x model of last frame
    -- (only for a model drawn once a frame: a shared mesh has no single past)
    st.drawMotion, st.drawVp = nil, vp
    if st.vel then
      local fno = Gfx.frameNo
      if self._gfxFrame == fno then self._gfxMulti = fno
      else
        if self._gfxFrame == fno - 1 and self._gfxVp and self._gfxMulti ~= fno - 1 and self.skin then
          st.drawMotion = { prev = self._gfxVp }
        end
        self._gfxFrame = fno
      end
      self._gfxVp = vp
    end
    -- the room / stage / props (no light set of their own): the room's own
    -- lights, on the materials the game lights (graphics round 2)
    st.drawRoom = false
    st.drawEnv = not (opts and opts.lights) -- round 5: room / stage / props (surface maps)
    if not st.drawEnv and Gfx.envWithLights(self, opts) then st.drawEnv = true end -- gfxfieldng1: COLOSSEUM+ rooms / props (and XD scene-lit rooms) bring their own light set: still the room, not a person
    -- gfxperf2: the room-lights opts copy and the jittered vp go through per-nesting-depth scratch (were a new opts
    -- table + a new 16-number table per model draw); CmdlMesh.draw reads / copies both at once and keeps neither
    local sd = Gfx.SCRATCH and (drawDepth + 1) or nil
    if sd then drawDepth = sd end
    if st.roomLights and not (opts and opts.lights) then
      local o
      if sd then
        o = drawOpts[sd]
        if not o then o = {}; drawOpts[sd] = o end
        for k in pairs(o) do o[k] = nil end
      else o = {} end
      for k, v in pairs(opts or {}) do o[k] = v end
      o.lights = st.roomLights
      opts = o
      st.drawRoom = true
    end
    -- TAA: the whole scene a sub-pixel off, a different offset each frame
    if st.jitter then
      if sd then
        local jm = drawVps[sd]
        if not jm then jm = m16(); drawVps[sd] = jm end
        vp = mul4i(jm, st.jitter, vp)
      else vp = GM.mul4(st.jitter, vp) end
    end
    if st.ng and st.mrt and mrtDepth == 0 and opts and opts.view and not self.skin then -- droid604: PRE: a big standing model's solid parts, depth only, first
      local S64 = require("src.colosseum.render.gfx.GfxScene64")
      if S64.PRE and ((self._pre604 ~= st and self._big604 ~= false) or st.ahead604) then
        local okP, eP = pcall(S64.first, st, self, vp, opts)
        if not okP then err("depth first", eP); S64.PRE = false; st.preZ = nil end
      end
    end
    -- round 6: the parts this draw will bind (GfxMatClass.partFor follows them in order)
    -- (CmdlMesh.draw sorts self.sorted itself when it has a view: resolved at the first bind)
    st.drawModel = self
    st.drawPartIx = 0
    st.drawSortPending = (opts and opts.view and not opts.noSort) and true or false
    st.drawParts = nil
    st.drawPass = opts and opts.pass or nil -- pbr3 (r3b): XluPass77's "opa" / "xlu" draw binds only that pass's parts (GfxMatClass.partFor follows the same list)
    if st.ng and st.normal then
      local G = g()
      -- ngdefault2: the two canvas sets made once per frame (were two new tables per model draw)
      local mset = st._mrtSet
      if not mset then
        if st.vel and st.aux then mset = { st.scene, st.normal, st.vel, st.aux, depthstencil = st.depth }
        elseif st.vel then mset = { st.scene, st.normal, st.vel, depthstencil = st.depth }
        elseif st.aux then mset = { st.scene, st.normal, st.aux, depthstencil = st.depth }
        else mset = { st.scene, st.normal, depthstencil = st.depth } end
        st._mrtSet, st._oneSet = mset, { st.scene, depthstencil = st.depth }
      end
      local lazy = Gfx.LAZY_MRT -- gfxperf3: the model set stays bound to the next model draw (mrtHook puts it back)
      if lazy and not mrtHooked then mrtHook(st.scene) end
      if lazy and mrtPend == st then mrtPend = nil -- gfxperf3: still bound since the last model draw: no switch
      else
        mrtPend = nil
        G.setCanvas(mset)
        Gfx.stats.mrtBinds = (Gfx.stats.mrtBinds or 0) + 1 -- gfxperf3
      end
      Gfx.stats.mrtDraws = (Gfx.stats.mrtDraws or 0) + 1 -- gfxperf3
      mrtDepth = mrtDepth + 1
      if mrtDepth == 1 then D60.keepShader = lazy and D60._shHook or false end -- droid60: SHADER (outermost draw only)
      if mrtDepth > 1 then D60.keepShader = false end -- droid60
      local ok, r = pcall(plainDraw, self, vp, opts)
      mrtDepth = mrtDepth - 1
      D60.keepShader = false -- droid60
      if lazy then
        if mrtDepth <= 0 then mrtDepth = 0; mrtPend = st end -- gfxperf3: a nested draw leaves the set bound for its caller's parts
      else G.setCanvas(st._oneSet) end
      st.drawRoom = false
      st.drawModel, st.drawParts = nil, nil
      if sd then drawDepth = sd - 1 end -- gfxperf2
      if not ok then error(r, 0) end
      return r
    end
    local ok2, r = pcall(plainDraw, self, vp, opts) -- gfxperf2: pcall so the scratch depth is always given back
    st.drawRoom = false
    st.drawModel, st.drawParts = nil, nil
    if sd then drawDepth = sd - 1 end -- gfxperf2
    if not ok2 then error(r, 0) end
    return r
  end

  -- textures
  local TC = require("src.colosseum.render.TexCache")
  local oNew, oGet = TC.new, TC.get
  TC.new = function(cache, index, opts)
    opts = opts or {}
    local q = Gfx.eff().texQuality
    if (q == "half" or q == "full") and not Gfx.disabled then
      local o = {}
      for k, v in pairs(opts) do o[k] = v end
      o.quality = q
      opts = o
    end
    local tc = oNew(cache, index, opts)
    texCaches[tc] = true
    return tc
  end
  TC.get = function(self, hash)
    local fresh = self.images[hash] == nil
    local img = oGet(self, hash)
    if not texCaches[self] then
      -- a cache made before install: its images take the settings once
      texCaches[self] = true
      for _, im in pairs(self.images) do if im then Gfx.filterImage(im) end end
    elseif fresh and img then
      Gfx.filterImage(img)
    end
    return img
  end

  -- particles: density; with PARTICLES IN THE SCENE the calls are kept and
  -- drawn inside the next 3D pass (GfxParticles) instead of over the screen
  local okP, PD = pcall(require, "src.colosseum.render.Ps35Draw")
  if okP and PD and PD.draw then
    local oPs = PD.draw
    PD.draw = function(sys, project, groups, image, opts)
      local d = Gfx.eff().particles or 1
      local proxy = sys
      if d < 0.999 and not Gfx.disabled and type(sys) == "table" and type(sys.particles) == "table" then
        local keep = {}
        for _, p in ipairs(sys.particles) do
          local k = p._gfxKeep
          if k == nil then k = math.random() < d; p._gfxKeep = k end
          if k then keep[#keep + 1] = p end
        end
        proxy = setmetatable({ particles = keep }, { __index = sys })
      end
      if Gfx.particlesInScene and not Gfx.disabled and type(proxy) == "table" and type(proxy.particles) == "table" then
        local q = Gfx.pendingParticles
        q[#q + 1] = { sys = proxy, groups = groups, image = image, opts = opts }
        return
      end
      -- round 3: PARTICLE BLENDING = GAME RULES: each particle's own blend (kind bits 22-23)
      if not Gfx.disabled and Gfx.eff().ptBlend == "game" and type(proxy) == "table" and type(proxy.particles) == "table" then
        local GP = require("src.colosseum.render.gfx.GfxParticles")
        if GP.hasGameBlends(proxy) then
          local ok, e = pcall(GP.drawScreen, proxy, project, groups, image, opts, oPs)
          if ok then return end
          err("particles (screen)", e)
        end
      end
      return oPs(proxy, project, groups, image, opts)
    end
  end

  -- characters: draw distance
  local FA = require("src.colosseum.field.FieldActor")
  local oA = FA.draw
  FA.draw = function(self, ...)
    if Gfx.lodSkip(self) then return 0 end
    local st6 = Gfx.frame -- droid60: far outside the picture: no pose, no draw
    if D60.ACTORS and st6 and st6.kind == "field" and not st6.inShadow and self._gfxDrawn60 and D60.actorOut(self, (...), st6.owner) then return 0 end
    self._gfxDrawn60 = true
    return oA(self, ...)
  end

  -- the field: GFX button, UI scale, FOV, draw distance
  local F = require("src.colosseum.field.Field")
  local oLayout, oAction, oCamera = F.layout, F.action, F.camera
  F.layout = function(self, ...)
    local s = Gfx.eff().uiScale or 1
    local L
    if s ~= 1 then
      local G = love.graphics
      local real = G.getDimensions
      local w, h = real()
      G.getDimensions = function() return math.floor(w / s), math.floor(h / s) end
      local ok, r = pcall(oLayout, self, ...)
      G.getDimensions = real
      if not ok then error(r, 0) end
      L = Gfx.scaleLayout(r, s)
    else
      L = oLayout(self, ...)
    end
    Gfx.addButton(L)
    return L
  end
  F.action = function(self, id, ...)
    if id == "gfx" then return Gfx.openOptions(self) end
    return oAction(self, id, ...)
  end
  F.camera = function(self, vw, vh, ...)
    local vp, view = oCamera(self, vw, vh, ...)
    local cut = self.scripts and self.scripts.cut
    if cut and cut.cam then return vp, view end
    local eff = Gfx.eff()
    local fov, dd = eff.fov or 45, eff.drawDistance or 1
    if Gfx.disabled then return vp, view end
    if (fov ~= 45 or dd < 1) and view then
      local far = (self.far or 4000) * dd
      vp = GM.mul4(GM.perspective(math.rad(fov), vw / vh, 2, math.max(200, far)), view)
    end
    return vp, view
  end
  -- while a frame is bound with the depth texture, love.graphics.getCanvas
  -- returns the render-target table; code inside the 3D pass that asks for
  -- the canvas's size (Bike35's particles) gets the scene canvas itself
  local G = love.graphics
  local oGetCanvas = G.getCanvas
  G.getCanvas = function(...)
    local r = oGetCanvas(...)
    if Gfx.frame and type(r) == "table" and not (r.typeOf and r:typeOf("Canvas")) then
      local c = r[1]
      if type(c) == "table" and not (c.typeOf and c:typeOf("Canvas")) then c = c[1] end
      return c or Gfx.frame.scene
    end
    return r
  end
  -- the field menu's OPTIONS entry (src/ui/colosseum/ColoOptionsMenu)
  pcall(function() require("src.ui.colosseum.ColoOptionsMenu").install() end)
  pcall(function() require("src.colosseum.field.QuitToLauncher1").install() end) -- quit1: QUIT under EXIT (back to the launcher)
  -- round 3: the menus' 3D pictures (P*DA, summary / storage POKeMON) with MSAA
  pcall(function() require("src.colosseum.render.gfx.GfxPreview").install() end)
  Gfx.applyScales()
  Gfx.applyVsync()
end
Gfx.pendingParticles = {}

-- people beyond CHARACTER DISTANCE from the camera's target are not drawn
-- (field only; the player and the partner always are)
function Gfx.lodSkip(a)
  local st = Gfx.frame
  if not st or st.kind ~= "field" then return false end
  local lod = st.eff.lod or 0
  if lod <= 0 then return false end
  local o = st.owner
  if a == o.player or a == o.partner then return false end
  if a.role == "prop" or a.role == "ambient" then return false end -- xd39s: the room's doors / moving sets (FieldProps, models/Ambient) stand at the ORIGIN with room-space geometry (XD D2_valley_1: lift door + propellers ~1700 u out) - part of the room, never a person to cull by distance
  if o.scripts and o.scripts.cut and (o.scripts.cut.evcam or o.scripts.cut.xd39o5hold) then return false end -- xd39o5: or its last frame held (XD opening, Xd15Opening). xd39o2: a scene's file camera shows what it frames (XD's opening: the S.S. Libra 5,000 units out was never drawn)
  local c = o.camTarget
  if not (c and a.x) then return false end
  local dx, dz = a.x - c[1], a.z - c[3]
  return dx * dx + dz * dz > lod * lod
end

-- UI scale: the layout was made for a smaller (s > 1) / larger screen; scale it back up
function Gfx.scaleLayout(L, s)
  local seen = {}
  local function sc(t, depth)
    if type(t) ~= "table" or seen[t] or depth > 2 then return end
    seen[t] = true
    for k, v in pairs(t) do
      if type(v) == "number" and (k == "x" or k == "y" or k == "w" or k == "h" or k == "top" or k == "u" or k == "stickR"
          or k == "width" or k == "height" or k == "cx" or k == "cy" or k == "r") then
        t[k] = (k == "u") and v * s or math.floor(v * s + 0.5)
      elseif type(v) == "table" then sc(v, depth + 1) end
    end
  end
  sc(L, 0)
  return L
end

function Gfx.addButton(L)
  if type(L) ~= "table" or type(L.buttons) ~= "table" then return end
  for _, b in ipairs(L.buttons) do if b.id == "gfx" then return end end
  local last = L.buttons[#L.buttons]
  if not last then return end
  local bw = last.w + 4
  L.buttons[#L.buttons + 1] = { id = "gfx", label = "GFX", x = last.x - bw, y = last.y, w = last.w, h = last.h }
end

-- ---- blob shadows ------------------------------------------------------------------------------
local blobMesh
local function blob()
  if blobMesh == nil then
    local ok, sh = pcall(love.graphics.newShader, require("src.render.ClipSpaceCompat").shader(Sh.BLOB))
    if not ok then err("blob shader", sh); blobMesh = false; return nil end
    local mesh = love.graphics.newMesh({ { "VertexPosition", "float", 3 } },
      { { -1, 0, -1 }, { 1, 0, -1 }, { 1, 0, 1 }, { -1, 0, 1 } }, "fan", "dynamic")
    blobMesh = { sh = sh, mesh = mesh }
  end
  return blobMesh or nil
end

function Gfx._blobs(st, vp)
  local b = blob()
  if not b then return end
  local G = g()
  G.push("all")
  local ok, e = pcall(Gfx._blobsDraw, st, vp, b, G)
  G.pop()
  if not ok then error(e, 0) end
end

function Gfx._blobsDraw(st, vp, b, G)
  G.setShader(b.sh)
  G.setDepthMode("lequal", false)
  G.setBlendMode("alpha")
  G.setMeshCullMode("none")
  b.sh:send("viewProj", "row", GM.rows(vp))
  b.sh:send("flipY", -1)
  for _, a in ipairs(casters(st.owner, st.kind)) do
    if a.x and not Gfx.lodSkip(a) and not a.noBlob16 then -- xdcatch16: a sequence's scene model (XD's catch ball: a 6-unit dark disc under the shaking ball) opts out
      local r = math.max(3, (a.radius or 4) * 1.5)
      local y = (a.y or 0) + 0.35
      b.mesh:setVertices({ { a.x - r, y, a.z - r }, { a.x + r, y, a.z - r }, { a.x + r, y, a.z + r }, { a.x - r, y, a.z + r } })
      b.sh:send("blob", { a.x, a.z, r, 0 })
      b.sh:send("strength", 0.42)
      G.draw(b.mesh)
    end
  end
end

-- ---- finish (scene drawn, its canvas still bound) ---------------------------------------------
function Gfx.finish(owner, vp, view)
  local cm1 = package.loaded["src.colosseum.render.CmdlMesh"]; if cm1 and cm1.cut then cm1.cut = nil end -- cptc1: the hole round Wes (plus/polish/CutAway1) belongs to this field frame only
  local st = Gfx.frame
  if not st or st.owner ~= owner then Gfx.frame = nil; return end
  local ok, e = pcall(Gfx._finish, st, vp, view)
  if not ok then err("finish", e) end
  Gfx.frame = nil
end

function Gfx._finish(st, vp, view)
  if mrtPend then mrtResolve() end -- gfxperf3: the scene-only set back before the frame's own passes
  if st.profile then -- the scene pass (shadow + spot passes + every model draw), GPU-synced
    pcall(function() require("src.colosseum.render.gfx.GfxPost").sync(true) end)
    Gfx.stats.sceneMs = (now() - st.t0) * 1000
  end
  Gfx._motionWanted = st.vel ~= nil
  Gfx._lastVel = st.vel -- (harness probes)
  st.usedVariant = st.useVariant
  st.useVariant = false
  if st.blob and vp then Gfx._blobs(st, vp) end
  if not st.cam and vp and view then Gfx._frameCamera(st, vp, view) end
  -- particles kept from the last screen pass (or this frame's 3D pass)
  local q = Gfx.pendingParticles
  if #q > 0 then
    Gfx.pendingParticles = {}
    if st.ng and st.depth and st.cam then
      local okp, ep = pcall(function() require("src.colosseum.render.gfx.GfxParticles").draw(st, q) end)
      if not okp then err("particles", ep) end
    end
  end
  local t0 = now()
  local P = require("src.colosseum.render.gfx.GfxPost")
  local ran = P.run(st)
  Gfx.stats.postMs = ran and (now() - t0) * 1000 or 0
  Gfx.stats.post = P.times
  Gfx.stats.frames = Gfx.stats.frames + 1
  Gfx.prevVp = st.vp
  -- EDGE-ADAPTIVE upscale: the screen's next draw of this canvas goes
  -- through the FSR1-style filter instead (GfxPost.upscale)
  if st.eff.upscale == "fsr" and (st.scale or 1) < 0.999 then Gfx.armUpscale(st.scene) end
  Gfx.stats.last = { roomName = st.roomName, -- droid60: + roomName
    ng = st.ng, hdr = st.hdr, shadow = st.shadowReady, w = st.scene:getWidth(), h = st.scene:getHeight(),
    msaa = st.scene.getMSAA and st.scene:getMSAA() or 0, kind = st.kind, frameMs = (now() - st.t0) * 1000,
    room = st.roomRec ~= nil, lit = st.roomLights ~= nil, locals = st.lightU and #st.lightU.loc or 0, fog = st.fogU ~= nil,
    key = st.keyFrom, cascades = st.shadowReady and st.cascades or 0, variant = st.usedVariant, taa = st.jitter ~= nil,
    vel = st.vel ~= nil, pcss = st.pcss, spot = st.spot ~= nil, animated = st.lightsAnimated or 0,
    aux = st.aux ~= nil, surf = st.surf and st.surf.on and st.surf.mode or "off" }
end

-- ---- EDGE-ADAPTIVE upscale: a one-shot catch of the screen's blit ------------------------------
-- The field / battle / event screens draw their scene canvas to the window
-- right after finish (g.draw(canvas, x, y, 0, sx, sy)). With UPSCALE =
-- EDGE-ADAPTIVE the next love.graphics.draw of exactly that canvas is
-- replaced by GfxPost.upscale (EASU-like + RCAS-like at the window size);
-- any other first draw puts love.graphics.draw back untouched.
function Gfx.armUpscale(canvas)
  if Gfx._armed then return end
  local G = love.graphics
  local real = G.draw
  Gfx._armed = { canvas = canvas, real = real }
  G.draw = function(obj, ...)
    local a = Gfx._armed
    G.draw = real
    Gfx._armed = nil
    if a and obj == a.canvas then
      local ok, done = pcall(require("src.colosseum.render.gfx.GfxPost").upscale, obj, real, ...)
      if ok and done then return end
      if not ok then err("upscale", done) end
    end
    return real(obj, ...)
  end
end
function Gfx.disarmUpscale()
  local a = Gfx._armed
  if a then love.graphics.draw = a.real; Gfx._armed = nil end
end

-- ---- the host (ColosseumRuntime): frame cap, overlay, the GFX screen -------------------------
function Gfx.install(host)
  Gfx.installGlobal()
  pcall(function() require("src.colosseum.render.gfx.GfxJit62").install() end) -- droid602: room for LuaJIT's compiled code (it was thrown away and made again all the time)
  -- round 5: the surface-map binder (Mesh:setTexture, chained) + run-time map release
  pcall(function() require("src.colosseum.render.gfx.GfxSurface").install() end)
  -- round 6: material kinds (model files), the surface-map disk cache (texture hashes, CLEAR)
  pcall(function() require("src.colosseum.render.gfx.GfxMatClass").install() end)
  pcall(function() require("src.colosseum.render.gfx.GfxMapCache").install() end)
  -- round 7: next-gen light on the menus' 3D pictures
  pcall(function() require("src.colosseum.render.gfx.GfxPreview7").install() end)
  -- round 10: CRISP UI (the texture agent's UI scaler through its switch), HUD LAYOUT
  pcall(function() require("src.colosseum.render.gfx.GfxUi10").apply_settings(Gfx.eff(), Gfx.caps().phone) end)
  -- the OPTIONS hub's other pages (sound, text, camera) applied at boot
  pcall(function() require("src.colosseum.ColoOptionsSettings").apply(nil) end)
  if not host or host._gfx then return end
  host._gfx = true
  local okR, R = pcall(require, "src.colosseum.ColoRumble")
  Gfx._rumble = okR and R or nil
  local okV, v = pcall(function() local _, _, f = love.window.getMode(); return f.vsync end)
  Gfx.origVsync = okV and v or nil
  local okF, FC = pcall(require, "src.core.FrameCap")
  Gfx.origCap = okF and FC and FC.current or nil
  Gfx.host = host
  local oDraw, oUpdate, oKey, oPad, oTp, oTm, oTr, oWheel, oQuit = host.draw, host.update, host.keypressed,
    host.gamepadpressed, host.touchpressed, host.touchmoved, host.touchreleased, host.wheelmoved, host.quit
  local frameT = { last = now(), ms = {}, i = 0 }
  Gfx.frameTimes = frameT
  host.update = function(h, dt, ...)
    -- round 3: the pad's rumble timeline (ColoRumble) and the animated room lights
    if Gfx._rumble then pcall(Gfx._rumble.update, dt) end
    Gfx.time = (Gfx.time or 0) + (dt or 0)
    pcall(Gfx.frontWarm, h) -- ngdefault2: next-gen variants compiled on the front end's idle screens
    if Gfx.options then
      local O = Gfx.options
      if O.update then pcall(O.update, O, dt) end
      if O.closed then Gfx.options = nil end
      return
    end
    local t60 = now() -- droid60
    local ru = oUpdate(h, dt, ...)
    Gfx._upd60 = (now() - t60) * 1000
    return ru
  end
  host.draw = function(h, ...)
    Gfx._drawNo = (Gfx._drawNo or 0) + 1 -- ngdefault2: screen frames (Gfx.holdNg: one compile per frame)
    pcall(Build4.step) -- hitch1: finished shaders taken over; a changed row put through once its shaders are there
    Gfx.applyScales()
    local t60 = now() -- droid60
    local r = oDraw(h, ...)
    Gfx._drw60 = (now() - t60) * 1000 -- droid60
    if R60.active() then local gs = love.graphics.getStats(); Gfx._calls60, Gfx._canv60, Gfx._shsw60 = gs.drawcalls, gs.canvasswitches, gs.shaderswitches end -- droid60
    Gfx.disarmUpscale()
    if Gfx.options then pcall(Gfx.options.draw, Gfx.options) end
    pcall(Gfx.drawOverlay)
    Gfx.capFrame()
    return r
  end
  host.keypressed = function(h, key, ...)
    if Gfx.options then return Gfx.options:keypressed(key) end
    if key == "f10" then return Gfx.openOptions() end
    if key == "f8" then return Gfx.toggleRecord() end -- droid60: the 60 s frame log
    if key == "f9" then
      local cur = Gfx.eff().perf
      return GS.change("perf", cur == "off" and "fps" or (cur == "fps" and "full" or "off"))
    end
    if oKey then return oKey(h, key, ...) end
  end
  host.gamepadpressed = function(h, j, b, ...)
    if Gfx.options then return Gfx.options:gamepadpressed(b) end
    if oPad then return oPad(h, j, b, ...) end
  end
  host.touchpressed = function(h, id, x, y, ...)
    if Gfx.options then return Gfx.options:touchpressed(id, x, y) end
    local b60 = Gfx._recRect -- droid60: the overlay's REC button
    if b60 and Gfx.eff().perf == "full" and x >= b60[1] and y >= b60[2] and x <= b60[1] + b60[3] and y <= b60[2] + b60[4] then return Gfx.toggleRecord() end
    if oTp then return oTp(h, id, x, y, ...) end
  end
  host.touchmoved = function(h, id, x, y, ...)
    if Gfx.options then return Gfx.options:touchmoved(id, x, y) end
    if oTm then return oTm(h, id, x, y, ...) end
  end
  host.touchreleased = function(h, id, x, y, ...)
    if Gfx.options then return Gfx.options:touchreleased(id, x, y) end
    if oTr then return oTr(h, id, x, y, ...) end
  end
  host.wheelmoved = function(h, x, y, ...)
    if Gfx.options then return Gfx.options:wheelmoved(x, y) end
    if oWheel then return oWheel(h, x, y, ...) end
  end
  host.quit = function(h, ...)
    Gfx.options = nil
    if Gfx._rumble then pcall(Gfx._rumble.stop) end
    if Gfx.origVsync ~= nil then pcall(love.window.setVSync, Gfx.origVsync) end
    if Gfx.origCap then pcall(function() require("src.core.FrameCap").apply(Gfx.origCap) end) end
    Gfx.releaseTargets()
    if oQuit then return oQuit(h, ...) end
  end
end

-- the OPTIONS hub (GfxOptions): F10 / the GFX button / OPTIONS in the field menu
function Gfx.openOptions(field, page, onClose)
  local ok, O = pcall(require, "src.ui.colosseum.GfxOptions")
  if not ok then err("options", O); return end
  if not (type(field) == "table" and field.cache) then
    local h = Gfx.host
    local app = h and (h.app or h.field or h.fieldApp)
    field = app and app.screen or nil
    if field and not field.cache then field = nil end
  end
  Gfx.options = O.new({ field = field, page = page, onClose = function()
    Gfx.options = nil
    if onClose then pcall(onClose) end
  end })
  return true
end

-- the frame cap: main.lua's run loop paces to src/core/FrameCap.current
-- (max 160); the setting sets it while Colosseum runs (restored on quit).
-- UNCAPPED = FrameCap's ceiling. Also records the frame times for the overlay.
function Gfx.capFrame()
  local ft = Gfx.frameTimes
  local t = now()
  local cap = Gfx.eff().fpsCap or 60
  local okF, FC = pcall(require, "src.core.FrameCap")
  if okF and FC then
    local want = cap > 0 and cap or FC.MAX
    if FC.current ~= want then pcall(FC.apply, want) end
  end
  local dt = t - ft.last
  ft.last = t
  ft.i = ft.i % 120 + 1
  ft.ms[ft.i] = dt * 1000
  local ok6, e6 = pcall(Gfx.tick60, dt) -- droid60
  if not ok6 then err("tick60", e6) end
end

function Gfx.frameStats()
  local ft = Gfx.frameTimes
  if not ft then return 0, 0 end
  local s, n, mx = 0, 0, 0
  for _, v in pairs(ft.ms) do s, n = s + v, n + 1; if v > mx then mx = v end end
  return n > 0 and s / n or 0, mx
end

local overlayFont = {}
function Gfx.drawOverlay()
  local eff = Gfx.eff()
  Gfx._recRect = nil -- droid60
  if eff.perf == "off" and not R60.active() and not R60.message then return end -- droid60: a running / just saved log is shown without the overlay
  local G = g()
  local w = G.getDimensions()
  local s = eff.uiScale or 1
  local size = math.max(10, math.floor(13 * s))
  overlayFont[size] = overlayFont[size] or G.newFont(size)
  G.push("all")
  G.origin()
  G.setShader()
  G.setCanvas()
  G.setFont(overlayFont[size])
  local avg, mx = Gfx.frameStats()
  local lines = eff.perf ~= "off" and { ("%d fps  %.1f ms (max %.1f)"):format(love.timer.getFPS(), avg, mx) } or {} -- droid60: off + recording
  if eff.perf ~= "off" and A60.acting() then lines[#lines + 1] = ("AUTO RENDER SCALE %d%% (%s)"):format(math.floor(A60.k * 100 + 0.5), A60.state.note) end -- droid60
  if R60.active() then lines[#lines + 1] = ("RECORDING %d s"):format(math.ceil(R60.left())) elseif R60.message then lines[#lines + 1] = R60.message end -- droid60
  if eff.perf == "full" then
    local last = Gfx.stats.last or {}
    local st = G.getStats()
    lines[#lines + 1] = ("%s  3D %dx%d (%d%%)%s%s"):format(tostring(eff.preset):upper(), last.w or 0, last.h or 0,
      math.floor((Gfx.scale or 1) * 100 + 0.5), (last.msaa or 0) > 1 and (" MSAA " .. last.msaa .. "x") or "",
      last.ng and (last.hdr and "  NEXT-GEN HDR" or "  NEXT-GEN") or "")
    lines[#lines + 1] = ("draws %d  tex %.0f MB  canvases %d  lua %.0f MB"):format(st.drawcalls, st.texturememory / 1048576,
      st.canvases or 0, collectgarbage("count") / 1024)
    local p = Gfx.stats.post or {}
    local parts = {}
    for _, k in ipairs({ "env", "ssao", "ssr", "dof", "composite", "taa", "bloom", "tonemap", "fxaa", "output", "upscale" }) do
      if p[k] then parts[#parts + 1] = ("%s %.2f"):format(k, p[k]) end
    end
    lines[#lines + 1] = ("shadow %.2f ms  post %.2f ms%s"):format(last.shadow and Gfx.stats.shadowMs or 0, Gfx.stats.postMs or 0,
      Gfx.profile and " (GPU-synced)" or " (CPU submit)")
    if #parts > 0 then lines[#lines + 1] = table.concat(parts, "  ") end
    lines[#lines + 1] = ("lights %s  key %s  lamps %d  fog %s  cascades %d  %s  pcf %s"):format(last.lit and "ROOM" or "off",
      tostring(last.key or "-"), last.locals or 0, last.fog and "on" or "off", last.cascades or 0, last.taa and "TAA" or "",
      Gfx.hwPcf() and "HW" or "SW")
    for k, e in pairs(Gfx.stats.errors) do lines[#lines + 1] = ("! %s: %s"):format(k, tostring(e):sub(1, 80)) end
  end
  local f = G.getFont()
  local lh = f:getHeight() + 2
  local bw = 0
  for _, l in ipairs(lines) do bw = math.max(bw, f:getWidth(l)) end
  local x, y = w - bw - 14 * s, 50 * s
  G.setColor(0, 0, 0, 0.6)
  G.rectangle("fill", x - 6, y - 4, bw + 12, #lines * lh + 8, 4, 4)
  G.setColor(0.7, 1, 0.75, 1)
  for i, l in ipairs(lines) do G.print(l, x, y + (i - 1) * lh) end
  if eff.perf == "full" then -- droid60: the REC button (touch; F8 on a keyboard)
    local bh, bx, by = math.max(lh * 2, 40 * s), x - 6, y + #lines * lh + 10
    local lab = R60.active() and "STOP" or "REC 60 S"
    local bw2 = math.max(90 * s, f:getWidth(lab) + 24)
    G.setColor(R60.active() and 0.75 or 0.12, 0.12, 0.14, 0.85); G.rectangle("fill", bx, by, bw2, bh, 6, 6)
    G.setColor(1, 1, 1, 1); G.print(lab, bx + (bw2 - f:getWidth(lab)) / 2, by + (bh - f:getHeight()) / 2)
    Gfx._recRect = { bx, by, bw2, bh }
  end
  G.pop()
end

return Gfx
