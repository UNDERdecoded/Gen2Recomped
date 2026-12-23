-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- LIGHTER SCENE SHADERS ON OPENGL ES WHILE NEXT-GEN IS OFF (xbox round 1).
--
-- User report (Xbox): a black screen for minutes after the opening movie. The Xbox build draws through ANGLE
-- (OpenGL ES over Direct3D 11): every GLSL shader is translated to HLSL and compiled by the D3D compiler, and the
-- scene shader variant (Gfx.variant: the model shader with every NEXT-GEN block patched in - GfxSurface, GfxPbr6,
-- GfxLook7) is large. MEASURED on desktop through ANGLE (Chrome's libGLESv2, D3D11, kit xbox1): one variant compiles
-- in 2.2 - 5.4 s (desktop GL: 0.03 - 0.35 s), and the first field frame compiles six of them (SHADER WARM-UP: the
-- static one + the five skin buckets) = 15 - 25 s in ONE frame, before any Xbox CPU slowdown.
--
-- With NEXT-GEN off (the default), Gfx's sendFrame sends ngOn, ngLight, ngBump, ngSpec, ngRefl, ngRoomSpec and
-- ngCharShade as 0 every frame (each is `st.ng and ... or 0`). Declaring exactly those seven as `const float = 0.0`
-- gives the same pixels and lets the shader compiler drop the next-gen code: MEASURED 4.0 s -> 0.8 s per variant
-- through ANGLE (shprobe, the dumped static variant). So, on OpenGL ES only, a frame that is not next-gen gets such
-- a LITE variant:
--   * Gfx.variant is wrapped; a non-next-gen, single-target request on ES compiles through the original with the
--     source rewritten (love.graphics.newShader is wrapped for the duration of that one call);
--   * the original keeps its own cache for FULL variants only: the entry the lite compile added there is moved
--     into this module's cache, so turning NEXT-GEN on later compiles the full variant as before;
--   * anything unexpected (no `uniform float ngOn;` in the source, the original's cache not found, a compile
--     error) falls back to the original call unchanged.
-- Desktop GL (not ES) never takes this path.

local M = {}
M.ON = true
M.CONSTS = { "ngOn", "ngLight", "ngBump", "ngSpec", "ngRefl", "ngRoomSpec", "ngCharShade" }
M.MARK = "uniform float ngOn;"
M.stats = { lite = 0, passed = 0, compiled = 0, compileMs = 0, noop = 0, failed = 0 }
M.off = nil -- why the module is not active

local lite = {}  -- lite key -> shader | false
local noop = {}  -- lite keys whose source had nothing to rewrite (the original's own variant is used)

-- pure: the source with the seven next-gen switches as constants; -> src, replacements
function M.transform(src)
  local total = 0
  for _, u in ipairs(M.CONSTS) do
    local n
    src, n = src:gsub("uniform float " .. u .. ";", "const float " .. u .. " = 0.0;")
    total = total + n
  end
  return src, total
end

-- pure: does this request take the lite path? p = GfxCaps7.probe()
function M.wanted(mrt, st, p)
  if not M.ON or M.off then return false end
  if mrt or (st and (st.ng or st.mrt)) then return false end
  return (p and p.es) == true
end

local function caps()
  local ok, C = pcall(require, "src.colosseum.render.gfx.GfxCaps7")
  local p = ok and C.probe and C.probe() or {}
  if not p.es and not p.renderer then
    -- no probe yet: the renderer name alone
    local okR, name = pcall(function() return (love.graphics.getRendererInfo()) end)
    if okR and name == "OpenGL ES" then return { es = true } end
  end
  return p
end

-- the original Gfx.variant's cache (its upvalue `variants`), searched through the wrappers' upvalues
local function findCache(fn, depth, seen)
  depth, seen = depth or 0, seen or {}
  if type(fn) ~= "function" or seen[fn] or depth > 5 then return nil end
  seen[fn] = true
  local i = 1
  while true do
    local n, v = debug.getupvalue(fn, i)
    if not n then break end
    if n == "variants" and type(v) == "table" then return v end
    i = i + 1
  end
  i = 1
  while true do
    local n, v = debug.getupvalue(fn, i)
    if not n then break end
    if type(v) == "function" then local r = findCache(v, depth + 1, seen); if r then return r end end
    i = i + 1
  end
  return nil
end
M._findCache = findCache

-- xbox r5 (coordinator: with LOADING SCREEN = OFF the Xbox froze 5 - 9 s on the first field frame): on GLES the
-- SHADER WARM-UP (Gfx.prewarm: the static variant + every skin bucket, all inside one draw) compiles ONE variant per
-- frame instead; the option set counts as warm once all are built. A frame still compiles what it draws at once
-- (Gfx.variant), so only the variants nobody draws yet are spread. Desktop GL calls the original unchanged.
M.SPREAD = true
M.spreadStats = { frames = 0, compiled = 0 }
local spread = {} -- warm key -> buckets still to build ({ b = bucket | false })
function M.installSpread(Gfx)
  if Gfx._liteSpread or type(Gfx.prewarm) ~= "function" then return end
  Gfx._liteSpread = true
  local oPre = Gfx.prewarm
  Gfx.prewarm = function(st, ...)
    if not (M.ON and M.SPREAD and caps().es) then return oPre(st, ...) end
    if not st or Gfx.disabled then return 0 end
    local eff = st.eff or Gfx.eff()
    if eff.shaderWarm == false then return 0 end
    local okK, key = pcall(Gfx.warmKey, st.mrt, st)
    if not okK or (Gfx.warmed and Gfx.warmed[key]) then return 0 end
    local q = spread[key]
    if not q then
      q = { { b = false } }
      local okC, CS = pcall(require, "src.colosseum.render.CmdlSkin")
      for _, b in ipairs(okC and CS.BUCKETS or {}) do q[#q + 1] = { b = b } end
      spread[key] = q
    end
    local item = table.remove(q, 1)
    if item then
      Gfx.variant(item.b or nil, st.mrt, st)
      M.spreadStats.compiled = M.spreadStats.compiled + 1
    end
    M.spreadStats.frames = M.spreadStats.frames + 1
    if #q == 0 then if Gfx.warmed then Gfx.warmed[key] = true end; spread[key] = nil end
    return item and 1 or 0
  end
end

function M.install()
  pcall(function() require("src.colosseum.render.gfx.GfxEsPrecision").install() end) -- xbox r5: GLES post passes in highp, bounded hashes (the black wedge)
  local okG, Gfx = pcall(require, "src.colosseum.render.gfx.Gfx")
  if not okG or type(Gfx) ~= "table" or type(Gfx.variant) ~= "function" then M.off = "no Gfx"; return false end
  if Gfx._liteEs then return true end
  local cacheT = findCache(Gfx.variant)
  if not cacheT then M.off = "the variant cache was not found"; return false end
  Gfx._liteEs = true
  pcall(M.installSpread, Gfx) -- xbox r5: the SHADER WARM-UP one variant per frame on GLES
  local oVariant = Gfx.variant
  Gfx.variant = function(bucket, mrt, st, ...)
    if not M.wanted(mrt, st, caps()) then return oVariant(bucket, mrt, st, ...) end
    local okK, wk = pcall(Gfx.warmKey, mrt, st)
    if not okK then return oVariant(bucket, mrt, st, ...) end
    local key = tostring(bucket or "static") .. "|" .. tostring(wk)
    if noop[key] then M.stats.passed = M.stats.passed + 1; return oVariant(bucket, mrt, st, ...) end
    local v = lite[key]
    if v ~= nil then M.stats.lite = M.stats.lite + 1; return v or nil end
    -- compile it: the original builds the source; newShader rewrites it for this one call
    local before = {}
    for k in pairs(cacheT) do before[k] = true end
    local G = love.graphics
    local oNew = G.newShader
    local changed = 0
    G.newShader = function(a, ...)
      if type(a) == "string" and a:find(M.MARK, 1, true) then
        local n
        a, n = M.transform(a)
        changed = changed + n
      end
      return oNew(a, ...)
    end
    local t0 = love.timer and love.timer.getTime() or os.clock()
    local okV, res = pcall(oVariant, bucket, mrt, st, ...)
    G.newShader = oNew
    if not okV then M.stats.failed = M.stats.failed + 1; return oVariant(bucket, mrt, st, ...) end
    local added = {}
    for k in pairs(cacheT) do if not before[k] then added[#added + 1] = k end end
    if changed == 0 then
      -- nothing to rewrite (or the original had it cached already): the original's own variant, as always
      noop[key] = true
      M.stats.noop = M.stats.noop + 1
      return res
    end
    -- the lite shader leaves the original's cache (which keeps FULL variants only) and lives here
    for _, k in ipairs(added) do cacheT[k] = nil end
    if not res then
      -- the rewritten source did not compile here: the full variant, as before this module
      M.stats.failed = M.stats.failed + 1
      noop[key] = true
      return oVariant(bucket, mrt, st, ...)
    end
    lite[key] = res or false
    M.stats.compiled = M.stats.compiled + 1
    M.stats.compileMs = M.stats.compileMs + ((love.timer and love.timer.getTime() or os.clock()) - t0) * 1000
    pcall(function() require("src.colosseum.LoadLog").fineStep(("lite shader %s (%.0f ms)"):format(key, ((love.timer and love.timer.getTime() or os.clock()) - t0) * 1000)) end)
    return res
  end
  return true
end

-- installed and on an OpenGL ES renderer (LoadSlice's shader step asks)
function M.active()
  if not M.ON or M.off then return false end
  local G = package.loaded["src.colosseum.render.gfx.Gfx"]
  if not (G and G._liteEs) then return false end
  return caps().es == true
end

-- tests / settings: forget the lite variants (they are rebuilt on use)
function M.flush()
  for _, v in pairs(lite) do if v then pcall(v.release, v) end end
  lite, noop = {}, {}
end

return M
