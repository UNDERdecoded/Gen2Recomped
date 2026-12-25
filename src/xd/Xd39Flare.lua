-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-OPENING r7 (-- xd39o7): THE OPENING's LENS FLARE (op_lensflare, file type 0x22, cache 30's raw copy).
-- No game data here (read from the cache at run time).
-- FROM THE SCRIPT: play_scene01 calls 0.157 (0x22072200, 1, x, y, z) - the flare's file, on, the sun's place (its local
--   vector's three components, operators 22 / 23 / 24 read as x / y / z); play_scene02 calls 0.157 (0x22072200, 0, 0, 0,
--   0) - off.
-- READ FROM THE FILE (the USA disc's only type-0x22 file; the loader is not found in start.dol, so the meanings are
-- read from the data): u32 tag 0x7B1EE3F2; u16 4; u16 the element count (20); u32 the texture row count (6); u32 800,
--   u32 500, u32 380 (unused here); f32 0.04, 0.1, 1.0, 50.0, 1.0 (unused here); at +0x2C the ELEMENTS, 16 bytes each
--   { u32 flags << 24 | texture id, f32 place along the flare's line, f32 size, u8 r, g, b, a }; then the TEXTURE ROWS
--   (8 bytes: u16 id, u16 -, u32 offset of a texture header - the 3.2 banks' header: Xd37Tex.header).
-- RECONSTRUCTED (fitted by eye to Dolphin's scene 1, kit xd/open1 frames/o2 s00081): an element sits on the line from
--   the screen's centre through the sun at t = place x LINE (0.2; t = 1 is the sun: Dolphin's discs at t 0.17, -0.15,
--   -0.3, the rainbow ring at -0.45, the soft circle at -0.92), radius = size x SIZE (0.16) of the view's height, colour
--   bytes / 255, drawn additive over the 3D picture; an element with flag 1 sits on the sun itself; drawn while the
--   sun is in front of the camera.

local M = { ON = true, LINE = 0.2, SIZE = 0.1, GAIN = 0.5 } -- xd39o7: SIZE / GAIN by eye (r47_sbs_ptcl_c: 0.16 / 1.0 drew one orange blob)
M.stats = { on = 0, drawn = 0 }
M.TAG = 0x7B1EE3F2

local byte = string.byte
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function u32(s, o) local a, b, c, d = byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end

-- (pure) the file -> { elements = { { tex, flag, place, size, r, g, b, a } }, textures = { [id] = offset } }
function M.parse(s)
  if type(s) ~= "string" or u32(s, 0) ~= M.TAG then return nil, "tag" end
  local n, nt = u16(s, 6) or 0, u32(s, 8) or 0
  if n > 256 or nt > 64 then return nil, "count" end
  local f32 = require("src.xd.Xd18Ptcl").f32
  local out = { elements = {}, textures = {} }
  for i = 0, n - 1 do
    local o = 0x2C + i * 16
    local w = u32(s, o)
    if not w then return nil, "short" end
    out.elements[#out.elements + 1] = { tex = w % 65536, flag = math.floor(w / 16777216), place = f32(s, o + 4), size = f32(s, o + 8),
      r = byte(s, o + 13), g = byte(s, o + 14), b = byte(s, o + 15), a = byte(s, o + 16) }
  end
  local t0 = 0x2C + n * 16
  for i = 0, nt - 1 do
    local id, off = u16(s, t0 + i * 8), u32(s, t0 + i * 8 + 4)
    if id and off and off > 0 then out.textures[id] = off end
  end
  return out
end

-- (pure) an element's screen centre / radius: sun (sx, sy), centre (cx, cy), view height h
function M.place(e, sx, sy, cx, cy, h)
  local t = (e.flag % 2 == 1) and 1 or e.place * M.LINE
  return cx + (sx - cx) * t, cy + (sy - cy) * t, math.abs(e.size) * M.SIZE * h
end

local function load(f, ref)
  f._xd39flare = f._xd39flare or {}
  local hit = f._xd39flare[ref]
  if hit ~= nil then return hit or nil end
  hit = false
  local d = require("src.xd.Xd30Import").load(f.cache)
  local id = math.floor(ref / 65536) % 65536
  for _, r in pairs(d and d.opening and d.opening.raw or {}) do
    if r.id == id then
      local ok, s = pcall(f.cache.read, f.cache, r.file)
      local fl = ok and M.parse(s)
      if fl and love and love.image then
        fl.images = {}
        for tid, off in pairs(fl.textures) do
          local h = require("src.xd.Xd37Tex").header(s, off)
          if h then
            local okD, rgba = pcall(require("src.colosseum.GxTexture").decode, s, h.image, h.w, h.h, h.fmt)
            if okD and type(rgba) == "string" and #rgba >= h.w * h.h * 4 then
              local okI, data = pcall(love.image.newImageData, h.w, h.h, "rgba8", rgba:sub(1, h.w * h.h * 4))
              if okI then fl.images[tid] = love.graphics.newImage(data); fl.images[tid]:setFilter("linear", "linear") end
            end
          end
        end
      end
      hit = fl or false
      break
    end
  end
  f._xd39flare[ref] = hit
  return hit or nil
end

-- the 3D pass's end (Gfx.finish): the flare over the picture
function M.draw(vp)
  local c = M.cur
  if not (c and c.fl and c.fl.images and vp) then return end
  local x, y, z = c.x, c.y, c.z
  local cx_ = vp[1] * x + vp[2] * y + vp[3] * z + vp[4]
  local cy_ = vp[5] * x + vp[6] * y + vp[7] * z + vp[8]
  local w = vp[13] * x + vp[14] * y + vp[15] * z + vp[16]
  if w <= 0.01 then return end
  local g = love.graphics
  local cv = g.getCanvas()
  local W, H = cv and cv:getWidth() or g.getWidth(), cv and cv:getHeight() or g.getHeight()
  local sx, sy = (cx_ / w * 0.5 + 0.5) * W, (0.5 - cy_ / w * 0.5) * H
  g.push("all")
  g.setShader(); g.setDepthMode(); g.origin()
  g.setBlendMode("add", "alphamultiply")
  for _, e in ipairs(c.fl.elements) do
    local img = c.fl.images[e.tex]
    if img then
      local px, py, r = M.place(e, sx, sy, W / 2, H / 2, H)
      g.setColor(e.r / 255 * M.GAIN, e.g / 255 * M.GAIN, e.b / 255 * M.GAIN, e.a / 255)
      g.draw(img, px, py, 0, 2 * r / img:getWidth(), 2 * r / img:getHeight(), img:getWidth() / 2, img:getHeight() / 2)
      M.stats.drawn = M.stats.drawn + 1
    end
  end
  g.pop()
end

function M.natives(s, nat)
  local VM = require("src.xd.XdScriptVM")
  local c0 = nat[0] or {}
  nat[0] = c0
  -- 35.111 (joint) on the opening's rig: the joint's place (play_scene01 asks joint 16's: the sun the flare comes from).
  -- RECONSTRUCTED: 35.111 read as "a character's joint position" from this one use (its code not read); the rig's
  -- current clip / time (Xd16Opening), clip 0 at its start when no clip runs yet.
  local c35 = nat[35] or {}
  nat[35] = c35
  local o111 = c35[111]
  c35[111] = function(vm, th, n)
    local O = require("src.xd.Xd16Opening")
    local rig = s.xd16rigV ~= nil and n.recv and n.recv.v == s.xd16rigV and O.rigOf(s)
    if rig then
      local st = s.xd16rig or { clip = 0, t = 0 }
      local x, y, z = require("src.xd.Xd16Import").at(rig, st.clip, math.floor(VM.num(n.top(1)) or 0), st.t)
      if x then M.stats.joint = (M.stats.joint or 0) + 1; return VM.V(require("src.xd.XdScriptCode").T.VECTOR, { x, y, z }) end
    end
    return o111 and o111(vm, th, n) or 0
  end
  local o157 = c0[157]
  c0[157] = function(vm, th, n)
    if not M.ON then return o157 and o157(vm, th, n) or 0 end
    local ref, on = VM.num(n.top(1)), VM.num(n.top(2)) -- pushed: z (op 24), y (23), x (22), on, ref (last = top 1)
    if on and on ~= 0 and ref and s.f then
      local fl = load(s.f, math.floor(ref))
      M.cur = fl and { fl = fl, x = VM.num(n.top(3)) or 0, y = VM.num(n.top(4)) or 0, z = VM.num(n.top(5)) or 0 } or nil
      if fl then M.stats.on = M.stats.on + 1 end
    else
      M.cur = nil
    end
    return 0
  end
end

function M.install(XS)
  if XS._xd39flare then return end
  XS._xd39flare = true
  local oNat = XS.natives
  XS.natives = function(s)
    local nat = oNat(s)
    pcall(M.natives, s, nat)
    return nat
  end
  local oLoad = XS.loadRoom
  XS.loadRoom = function(s, rec, ...) M.cur = nil; return oLoad(s, rec, ...) end
  local Gx = require("src.colosseum.render.gfx.Gfx")
  local oFinish = Gx.finish
  Gx.finish = function(owner, vp, view, ...)
    if M.cur then local ok, err = pcall(M.draw, vp); if not ok then M.err = tostring(err) end end
    return oFinish(owner, vp, view, ...)
  end
end

return M
