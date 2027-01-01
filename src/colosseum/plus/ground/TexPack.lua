-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ PACKED PICTURES (islesground 2026-12-31): a picture painted at load time (a canvas) made into a COMPRESSED texture with
-- all its mipmaps: 4 bits a pixel instead of 32. The GPU does the packing (a shader writes the 4 x 4 blocks' 8 bytes as two pixels of a
-- small canvas), so it takes a few milliseconds and no big copy ever lies in memory. Computers: DXT1; phones: ETC (ETC1's
-- blocks, which every ETC2 phone reads too). Where neither is there, or anything fails, it is a plain picture as before.
--   TexPack.pack(canvas) -> Image, bytes, kind ("DXT1" | "ETC" | "RGBA")   (opaque pictures only)
local M = {}
M.ON = true
M.force = nil -- tests: "DXT1" | "ETC" | "RGBA"
local floor, max, ceil = math.floor, math.max, math.ceil

local HEAD = [[
#define HP LOVE_HIGHP_OR_MEDIUMP
uniform HP Image src;
uniform HP vec2 size;
vec3 px(HP vec2 b, float x, float y) { return Texel(src, (min(b * 4.0 + vec2(x, y), size - 1.0) + 0.5) / size).rgb; }
]]
local DXT = HEAD .. [[
vec4 effect(vec4 col, Image t, vec2 uv, vec2 s) {
  HP vec2 o = floor(s); HP float sel = mod(o.x, 2.0); HP vec2 b = vec2(floor(o.x / 2.0), o.y);
  HP vec3 lo = vec3(1.0), hi = vec3(0.0), mean = vec3(0.0);
  for (int y = 0; y < 4; y++) for (int x = 0; x < 4; x++) { HP vec3 c = px(b, float(x), float(y)); lo = min(lo, c); hi = max(hi, c); mean += c / 16.0; }
  HP float rg = 0.0, gb = 0.0; // (which way the block's colours run)
  for (int y = 0; y < 4; y++) for (int x = 0; x < 4; x++) { HP vec3 c = px(b, float(x), float(y)) - mean; rg += c.r * c.g; gb += c.b * c.g; }
  HP vec3 inset = (hi - lo) / 16.0; lo += inset; hi -= inset;
  if (rg < 0.0) { HP float k = hi.r; hi.r = lo.r; lo.r = k; }
  if (gb < 0.0) { HP float k = hi.b; hi.b = lo.b; lo.b = k; }
  const HP vec3 Q = vec3(31.0, 63.0, 31.0);
  HP vec3 e0 = floor(hi * Q + 0.5), e1 = floor(lo * Q + 0.5);
  HP float v0 = e0.r * 2048.0 + e0.g * 32.0 + e0.b, v1 = e1.r * 2048.0 + e1.g * 32.0 + e1.b;
  if (v0 < v1) { HP vec3 k = e0; e0 = e1; e1 = k; HP float q = v0; v0 = v1; v1 = q; }
  if (sel < 0.5) return vec4(mod(v0, 256.0), floor(v0 / 256.0), mod(v1, 256.0), floor(v1 / 256.0)) / 255.0;
  HP vec3 c0 = e0 / Q, c1 = e1 / Q, d = c0 - c1; HP float dd = dot(d, d);
  HP vec4 r = vec4(0.0);
  if (v0 > v1) for (int y = 0; y < 4; y++) {
    HP float w = 1.0, sum = 0.0;
    for (int x = 0; x < 4; x++) {
      HP float q = floor(clamp(dot(px(b, float(x), float(y)) - c1, d) / dd, 0.0, 1.0) * 3.0 + 0.5);
      sum += w * (q > 2.5 ? 0.0 : (q < 0.5 ? 1.0 : (q > 1.5 ? 2.0 : 3.0))); w *= 4.0;
    }
    if (y == 0) r.x = sum; else if (y == 1) r.y = sum; else if (y == 2) r.z = sum; else r.w = sum;
  }
  return r / 255.0;
}
]]
-- (two halves of 2 x 4 pixels, their middles as 5 bits and a small step between them, one of eight tables of brightness each)
local ETC = HEAD .. [[
vec2 tab(int k) { return k == 0 ? vec2(2.0, 8.0) : k == 1 ? vec2(5.0, 17.0) : k == 2 ? vec2(9.0, 29.0) : k == 3 ? vec2(13.0, 42.0) : k == 4 ? vec2(18.0, 60.0) : k == 5 ? vec2(24.0, 80.0) : k == 6 ? vec2(33.0, 106.0) : vec2(47.0, 183.0); }
HP vec3 wide(HP vec3 q) { return q * 8.0 + floor(q / 4.0); }
HP float lum(HP vec3 c) { return dot(c, vec3(0.3, 0.55, 0.15)) * 255.0; }
HP float pick(HP float d, vec2 m) { HP float a = abs(d); return (a > (m.x + m.y) * 0.5 ? 1.0 : 0.0) + (d < 0.0 ? 2.0 : 0.0); } // bit 0 = the big step, bit 1 = down
HP float best(HP vec2 b, float x0, HP float base) {
  HP float bk = 0.0, be = 1.0e9;
  for (int k = 0; k < 8; k++) {
    vec2 m = tab(k); HP float e = 0.0;
    for (int y = 0; y < 4; y++) for (int x = 0; x < 2; x++) { HP float d = abs(lum(px(b, x0 + float(x), float(y))) - base); HP float r = min(abs(d - m.x), abs(d - m.y)); e += r * r; }
    if (e < be) { be = e; bk = float(k); }
  }
  return bk;
}
vec4 effect(vec4 col, Image t, vec2 uv, vec2 s) {
  HP vec2 o = floor(s); HP float sel = mod(o.x, 2.0); HP vec2 b = vec2(floor(o.x / 2.0), o.y);
  HP vec3 a0 = vec3(0.0), a1 = vec3(0.0);
  for (int y = 0; y < 4; y++) for (int x = 0; x < 2; x++) { a0 += px(b, float(x), float(y)) / 8.0; a1 += px(b, float(x) + 2.0, float(y)) / 8.0; }
  HP vec3 q0 = floor(a0 * 31.0 + 0.5), q1 = floor(a1 * 31.0 + 0.5);
  HP vec3 st = clamp(q1 - q0, -4.0, 3.0); q1 = q0 + st;
  HP float l0 = lum(wide(q0) / 255.0), l1 = lum(wide(q1) / 255.0);
  HP float t0 = best(b, 0.0, l0), t1 = best(b, 2.0, l1);
  if (sel < 0.5) { st = mod(st + 8.0, 8.0); return vec4(q0.r * 8.0 + st.r, q0.g * 8.0 + st.g, q0.b * 8.0 + st.b, t0 * 32.0 + t1 * 4.0 + 2.0) / 255.0; }
  vec2 m0 = tab(int(t0)), m1 = tab(int(t1));
  HP vec4 r = vec4(0.0); // up bits 15 .. 8, 7 .. 0, then the big-step bits
  for (int x = 0; x < 4; x++) for (int y = 0; y < 4; y++) {
    HP float v = pick(lum(px(b, float(x), float(y))) - (x < 2 ? l0 : l1), x < 2 ? m0 : m1);
    HP float w = exp2(float((x < 2 ? x : x - 2) * 4 + y)); w = floor(w + 0.5);
    HP float up = floor(v / 2.0), big = mod(v, 2.0);
    if (x < 2) { r.y += w * up; r.w += w * big; } else { r.x += w * up; r.z += w * big; }
  }
  return r / 255.0;
}
]]
M.SRC = { DXT1 = DXT, ETC = ETC }
local sh = {}

local function le(n) return string.char(n % 256, floor(n / 256) % 256, floor(n / 65536) % 256, floor(n / 16777216) % 256) end
-- pure: the file around the blocks (levels = strings, the biggest first)
function M.dds(w, h, levels)
  return "DDS " .. le(124) .. le(0x000A1007) .. le(h) .. le(w) .. le(#levels[1]) .. le(0) .. le(#levels) .. le(0):rep(11)
    .. le(32) .. le(4) .. "DXT1" .. le(0):rep(5) .. le(0x401008) .. le(0):rep(4) .. table.concat(levels)
end
function M.ktx(w, h, levels, fmt)
  local out = { "\171KTX 11\187\r\n\26\n", le(0x04030201), le(0), le(1), le(0), le(fmt), le(0x1907), le(w), le(h), le(0), le(0), le(1), le(#levels), le(0) }
  for _, l in ipairs(levels) do out[#out + 1] = le(#l); out[#out + 1] = l end
  return table.concat(out)
end

function M.kind()
  if M.force then return M.force end
  if not M.ON then return "RGBA" end
  local ok, F = pcall(love.graphics.getImageFormats)
  if not ok then return "RGBA" end
  return F.DXT1 and "DXT1" or (F.ETC2rgb or F.ETC1) and "ETC" or "RGBA"
end

local function packed(cv, kind)
  local g = love.graphics
  local trash = {}
  local function own(o) trash[#trash + 1] = o; return o end
  g.push("all"); g.reset()
  local ok, res, bytes = pcall(function()
    local s = sh[kind]
    if not s then s = g.newShader(kind == "DXT1" and DXT or ETC); sh[kind] = s end
    g.setBlendMode("replace", "premultiplied")
    local w, h = cv:getDimensions()
    local levels, from = {}, cv
    local lw, lh = w, h
    while true do
      if from ~= cv or lw ~= w then -- the next step down
        local c = own(g.newCanvas(lw, lh, { dpiscale = 1 }))
        g.setCanvas(c); g.setShader(); g.setColor(1, 1, 1, 1); g.draw(from, 0, 0, 0, lw / from:getWidth(), lh / from:getHeight()); g.setCanvas()
        c:setFilter("linear", "linear"); from = c
      end
      local bw, bh = ceil(lw / 4), ceil(lh / 4)
      local o = own(g.newCanvas(bw * 2, bh, { dpiscale = 1 }))
      from:setFilter("nearest", "nearest")
      g.setCanvas(o); g.setShader(s); s:send("src", from); s:send("size", { lw, lh }); g.rectangle("fill", 0, 0, bw * 2, bh); g.setShader(); g.setCanvas()
      from:setFilter("linear", "linear")
      levels[#levels + 1] = own(o:newImageData()):getString()
      if lw == 1 and lh == 1 then break end
      lw, lh = max(1, floor(lw / 2)), max(1, floor(lh / 2))
    end
    local F = g.getImageFormats()
    local file = kind == "DXT1" and M.dds(w, h, levels) or M.ktx(w, h, levels, F.ETC2rgb and 0x9274 or 0x8D64)
    local fd = own(love.filesystem.newFileData(file, kind == "DXT1" and "ground.dds" or "ground.ktx"))
    local cd = own(love.image.newCompressedData(fd))
    local im = g.newImage(cd, { mipmaps = true })
    if im:getMipmapCount() < 2 then im:release(); error("no mipmaps") end
    return im, #file
  end)
  g.pop()
  for i = #trash, 1, -1 do pcall(trash[i].release, trash[i]) end
  if not ok then return nil, res end
  return res, bytes
end

function M.pack(cv)
  local kind = M.kind()
  if kind ~= "RGBA" then
    local im, n = packed(cv, kind)
    if im then return im, n, kind end
    M.lastError = tostring(n)
  end
  local id = cv:newImageData()
  local im = love.graphics.newImage(id, { mipmaps = true })
  id:release()
  return im, floor(cv:getWidth() * cv:getHeight() * 4 * 4 / 3), "RGBA"
end

return M
