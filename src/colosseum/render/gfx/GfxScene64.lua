-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE SCENE PASS, SAME PICTURE FOR LESS GPU TIME (GFX-ANDROID60-4, tag "-- droid604"). Each saving has a switch (true = on).
--
--   CONS   PARALLAX DEPTH writes gl_FragDepth, and a shader that does so is run for every pixel of every triangle, hidden or
--          not: the GPU cannot know the depth before it has run (measured: 1/3 - 1/2 of the scene pass in the league lobby and
--          Phenac). The relief only ever pushes a pixel AWAY from the eye, so the depth is declared "never nearer than the
--          triangle" (ARB / EXT_conservative_depth): what already lies behind the picture is thrown out before the shader
--          runs, what is drawn is worked out as before. The probe asks the driver once; one that refuses keeps the old shader.

local S = { CONS = true }
S.stats = { cons = 0, refused = 0 }

S.EXT = "#extension GL_ARB_conservative_depth : enable\n"
S.REDECL = "\n#ifdef GL_ARB_conservative_depth\nlayout(depth_greater) out float gl_FragDepth;\n#endif\n"

-- pure: LOVE's finished GLSL with the extension line right after #version (it must stand before any code)
function S.withExt(code)
  if type(code) ~= "string" then return code end
  local v = code:match("^%s*#version[^\n]*\n")
  if not v then return code end
  return v .. S.EXT .. code:sub(#v + 1)
end

-- run fn with every pixel stage LOVE builds given the extension line
local function withHook(fn)
  local G = love.graphics
  local o = G._shaderCodeToGLSL
  if type(o) ~= "function" then return fn() end
  G._shaderCodeToGLSL = function(...)
    local vs, ps = o(...)
    return vs, S.withExt(ps)
  end
  local ok, a, b = pcall(fn)
  G._shaderCodeToGLSL = o
  if not ok then error(a, 0) end
  return a, b
end

local can
-- does this driver take the declaration, in the scene shader's own language? (asked once)
function S.can()
  if can == nil then
    can = false
    pcall(function()
      if type(love.graphics._shaderCodeToGLSL) ~= "function" then return end
      -- (LOVE's own GLSL checker does not know the extension's name and skips the block; the driver does not. A driver without
      -- it skips the block too: the shader is the old one then, so "true" here means "safe", not "faster")
      local src = "#ifdef PIXEL" .. S.REDECL
        .. "uniform float k604;\nvoid effect() { love_Canvases[0] = vec4(1.0); love_Canvases[1] = vec4(1.0); gl_FragDepth = clamp(gl_FragCoord.z + k604, 0.0, 1.0); }\n#endif\n"
      local ok, sh = pcall(withHook, function() return love.graphics.newShader(src) end)
      can = ok and sh and true or false
      if not can then S.why = tostring(sh):sub(1, 400) end
      if can then sh:release() end
    end)
  end
  return can
end

function S.consOn() return S.CONS and S.can() and true or false end

-- pure: a "|z" variant's source with the declaration in front of its entry -> source, done?
function S.patchCons(src)
  local a = src:find("uniform Image MainTex;\nvoid effect()", 1, true)
  if not a then return src, false end
  local out = src:sub(1, a - 1) .. S.REDECL .. src:sub(a)
  local n
  out, n = out:gsub("gl_FragDepth = clamp%(gl_FragCoord%.z %+ ngSurfDz, 0%.0, 1%.0%);", "gl_FragDepth = clamp(gl_FragCoord.z + max(ngSurfDz, 0.0), 0.0, 1.0);", 1)
  if n ~= 1 then return src, false end
  return out, true
end

-- Gfx.variant's compile of such a source: with the extension, else the source as it was
function S.compile(src, key, compile)
  local p, ok = S.patchCons(src)
  if not ok then return compile(src, key) end
  local okH, sh = pcall(withHook, function() return compile(p, key) end)
  if okH and sh then S.stats.cons = S.stats.cons + 1; return sh end
  S.stats.refused = S.stats.refused + 1
  can = false
  return compile(src, key)
end

return S
