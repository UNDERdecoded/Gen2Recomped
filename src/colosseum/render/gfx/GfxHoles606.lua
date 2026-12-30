-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE HOLES OF A CUT-OUT PICTURE, KNOWN AHEAD (GFX-ANDROID60-6, tag "-- droid606").
--
-- MEASURED (PC, 1440p, road R4): the ground cover's cards were 12 of the scene's 19 ms: they run the scene shader 4 x the picture's
-- pixels, and 83 % of those runs end in a hole of the plant's picture. The hole was only found after the relief march (up to 12
-- texture reads) and the 16-tap picture read. This map answers "whatever is read near here is a hole" with ONE plain read.
--
-- hole map = the picture's size, four answers a texel (1 = something may show, 0 = certainly a hole), each for a reach and a scale:
--   r: the picture is read within  3 texels, shown at up to  2 texels a pixel (its levels 0 .. 2)
--   g: within  6, up to  4 texels a pixel (levels 0 .. 3)      b: within 10, up to 8 (levels 0 .. 4)
--   a: within 17, up to 16 (levels 0 .. 5)
-- "Something may show" = the alpha the sampler can return somewhere in reach is not surely under the cut. So a pixel given up on the
-- map's word is one the old shader threw away too; everything else goes on as before (GfxSurface, ngHole606). The levels are the
-- picture's own mipmaps, handed in by whoever made them. Built once on the GPU, read back into a plain Image (a canvas would be lost
-- with an Android app's surface). Any failure = no map = the old way.

local M = { ON = true }
M.REACH = { 3, 6, 10, 17 }
M.LEVEL = { 2, 3, 4, 5 }
M.SPAN = { 2, 4, 8, 16 }
M.MARGIN = 0.03 -- under the cut by this much (8-bit alpha, the sampler's own rounding)
M.stats = { maps = 0, ms = 0 }
M.of = setmetatable({}, { __mode = "k" }) -- picture -> { img = map, w = its width }

-- where can the sampler return something? Bilinear blending is largest at the corners of a level's cells: all of them lie on half texels
M.FIND = [[
uniform Image lv0; uniform Image lv1; uniform Image lv2; uniform Image lv3; uniform Image lv4; uniform Image lv5;
uniform vec2 px;
uniform float cut;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 sc)
{
    float m2 = 0.0; float m3 = 0.0; float m4 = 0.0; float m5 = 0.0;
    for (int y = -1; y <= 1; y++) {
        for (int x = -1; x <= 1; x++) {
            vec2 q = uv + vec2(float(x), float(y)) * 0.5 * px;
            float a = max(max(Texel(lv0, q).a, Texel(lv1, q).a), Texel(lv2, q).a);
            m2 = max(m2, a);
            a = max(a, Texel(lv3, q).a); m3 = max(m3, a);
            a = max(a, Texel(lv4, q).a); m4 = max(m4, a);
            a = max(a, Texel(lv5, q).a); m5 = max(m5, a);
        }
    }
    return vec4(step(cut, m2), step(cut, m3), step(cut, m4), step(cut, m5));
}
]]
-- widened by each answer's reach, one direction at a time
M.GROW = [[
uniform vec2 dir;
uniform vec4 reach;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 sc)
{
    vec4 m = vec4(0.0);
    for (int i = -17; i <= 17; i++) {
        m = max(m, Texel(tex, clamp(uv + dir * float(i), vec2(0.0), vec2(1.0))) * step(vec4(abs(float(i))), reach + vec4(0.5)));
    }
    return m;
}
]]

-- img: the picture as it is drawn; levels: its ImageData levels, full size first; cut: the alpha under which a texel is thrown away
function M.build(img, levels, cut)
  if not M.ON or M.of[img] then return M.of[img] end
  local G = love.graphics
  local t0 = love.timer.getTime()
  local ok, made = pcall(function()
    local w, h = levels[1]:getDimensions()
    if #levels < 6 or w ~= h then return nil end
    local lv = {}
    for k = 1, 6 do lv[k] = G.newImage(levels[k]); lv[k]:setFilter("linear", "linear"); lv[k]:setWrap("clamp", "clamp") end
    local find, grow = G.newShader(M.FIND), G.newShader(M.GROW)
    local a, b = G.newCanvas(w, h, { dpiscale = 1 }), G.newCanvas(w, h, { dpiscale = 1 })
    a:setFilter("nearest", "nearest"); b:setFilter("nearest", "nearest")
    G.push("all")
    local okD, e = pcall(function()
      G.reset(); G.setBlendMode("replace", "premultiplied")
      G.setCanvas(a); G.setShader(find)
      for k = 1, 6 do find:send("lv" .. (k - 1), lv[k]) end
      find:send("px", { 1 / w, 1 / h }); find:send("cut", cut - M.MARGIN)
      G.draw(lv[1])
      G.setShader(grow); grow:send("reach", M.REACH)
      G.setCanvas(b); grow:send("dir", { 1 / w, 0 }); G.draw(a)
      G.setCanvas(a); grow:send("dir", { 0, 1 / h }); G.draw(b)
      G.setCanvas()
    end)
    G.pop()
    if not okD then error(e, 0) end
    local d = a:newImageData()
    local map = G.newImage(d)
    map:setFilter("nearest", "nearest"); map:setWrap("clamp", "clamp")
    for k = 1, 6 do lv[k]:release() end
    find:release(); grow:release(); a:release(); b:release()
    M.lastData = M.KEEP and d or nil -- (tests)
    return { img = map, w = w }
  end)
  if not ok then M.lastError = tostring(made); return nil end
  if made then M.of[img] = made; M.stats.maps = M.stats.maps + 1 end
  M.stats.ms = M.stats.ms + (love.timer.getTime() - t0) * 1000
  return made
end

return M
