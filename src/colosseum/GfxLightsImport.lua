-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- EACH ROOM'S OWN LIGHTS AND FOG, AT IMPORT (graphics round 2, cacheVersion
-- 38). No love.* here. Read from the player's disc while the importer walks
-- the archives (FieldImport.collect), written once at the end (FieldImport
-- .finish) to data/generated/colosseum_lights.lua.
--
-- What the disc holds (docs/colosseum/FORMATS.md "Lights and fog"):
--
--   scene_data +0x08: a NULL-terminated list of light sets { LObjDesc*,
--     LightAnim** }; each LObjDesc may chain more through +0x04.
--   LObjDesc: +0x08 u16 flags (bits 0-1 kind: 0 ambient, 1 infinite,
--     2 point, 3 spot; 0x04 diffuse, 0x08 specular, 0x10 alpha, 0x20 hidden,
--     0x40 raw parameters), +0x0C RGBA, +0x10 position WObj* (position at
--     +4), +0x14 interest WObj*, +0x18 the kind's parameters:
--       point: f32 reference brightness, f32 reference distance, u32 the GX
--              distance function (0 off, 1 gentle, 2 medium, 3 steep)
--       spot:  f32 cut-off (degrees), u32 the GX spot function, then the
--              point's three fields
--       raw (0x40): f32 a0 a1 a2 k0 k1 k2 (none on the USA disc)
--   scene_data +0x0C: a fog set { FogDesc*, ... }; FogDesc +0x00 u32 GX fog
--     type (2 = perspective linear), +0x04 adjust*, +0x08 f32 start,
--     +0x0C f32 end (kept as `stop`), +0x10 RGBA. Few files carry one (on the USA disc one
--     room and about 30 event cameras).
--
-- The distance / angle attenuations are worked out here with the formulas of
-- the GX library's GXInitLightDistAttn / GXInitLightSpot (public SDK
-- behaviour), so the renderer gets k0 k1 k2 and a0 a1 a2 directly.
--
-- Kept per scene DAT as archive/name -> { amb, inf, pts, spots, fog, anim }
-- (rooms: file type 0x02; event cameras: type 0x18, their fog only).
--
-- Graphics round 3 (no cacheVersion change: an older cache simply has no
-- clips and its lights stay still): each light keeps its light set and its
-- place in the set's chain (`set`, `slot`; ambient lights in `ambs`), and
-- `clips[set][clip]` keeps the set's LightAnims - the list at the set's +0x04
-- is the set's CLIPS (native 191 / 190 / 193 pick one by number; e.g. the
-- Cipher lab's set 1: clip 0 steady white, clip 1 the alarm, red pulsing).
-- A LightAnim: +0x00 next (the next light of the chain), +0x04 AObjDesc
-- (flags bit 29 loop, +0x04 end frame, +0x08 FObjDesc list), +0x08 the
-- position WObjAnim (+0x00 its AObjDesc), +0x0C the interest's. Tracks kept:
-- light 9 / 10 / 11 colour R / G / B (0..1), position 5 / 6 / 7 x / y / z;
-- the rest (12 alpha, 20 / 22 the spot / distance terms) are not kept.
-- Keys: flat { frame, value, slope, op, ... } (HsdAnim's FObj decoder).

local M = {}
M.PATH = "data/generated/colosseum_lights.lua"
M.VERSION = 1
M.ROOM_TYPE = 0x02
M.CAMERA_TYPE = 0x18
M.MAX_LIGHTS = 48 -- per file (guard against a bad chain)

function M.key(archive, name) return tostring(archive) .. "/" .. tostring(name) end

local function r3(x) return math.floor(x * 1000 + 0.5) / 1000 end

-- GXInitLightDistAttn: ref brightness at ref distance, by function
function M.distAttn(refBr, refDist, fn)
  if not (refBr and refDist) or refDist < 0 or refBr <= 0 or refBr >= 1 then return 1, 0, 0 end
  if fn == 1 then return 1, (1 - refBr) / (refBr * refDist), 0 end
  if fn == 2 then
    return 1, 0.5 * (1 - refBr) / (refBr * refDist), 0.5 * (1 - refBr) / (refBr * refDist * refDist)
  end
  if fn == 3 then return 1, 0, (1 - refBr) / (refBr * refDist * refDist) end
  return 1, 0, 0
end

-- GXInitLightSpot: the angle attenuation a0 + a1 cos + a2 cos^2 for a cut-off (degrees)
function M.spotAttn(cutoff, fn)
  if not cutoff or cutoff <= 0 or cutoff > 90 then return 1, 0, 0 end
  local cr = math.cos(math.rad(cutoff))
  if fn == 1 then return -1000 * cr, 1000, 0 end
  if fn == 2 then return -cr / (1 - cr), 1 / (1 - cr), 0 end
  if fn == 3 then return 0, -cr / (1 - cr), 1 / (1 - cr) end
  if fn == 4 then local d = (1 - cr) * (1 - cr); return cr * (cr - 2) / d, 2 / d, -1 / d end
  if fn == 5 then local d = (1 - cr) * (1 - cr); return -4 * cr / d, 4 * (1 + cr) / d, -4 / d end
  if fn == 6 then local d = (1 - cr) * (1 - cr); return 1 - 2 * cr * cr / d, 4 * cr / d, -2 / d end
  return 1, 0, 0
end

local function wobj(dat, w)
  if not w then return nil end
  return dat:f32(w + 4), dat:f32(w + 8), dat:f32(w + 12)
end

local function finite(...)
  for i = 1, select("#", ...) do
    local v = select(i, ...)
    if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return false end
  end
  return true
end

-- one scene DAT (HalDat with a scene_data root) -> the record or nil
function M.read(dat)
  local sd = dat and dat:root("scene_data")
  if not sd then return nil end
  local out = { amb = nil, inf = {}, pts = {}, spots = {}, anim = false }
  local list = dat:ptr(sd + 8)
  local n = 0
  for i = 0, 31 do
    local ls = list and dat:ptr(list + i * 4)
    if not ls then break end
    if dat:ptr(ls + 4) then
      out.anim = true
      local okC, clips = pcall(M.readClips, dat, dat:ptr(ls + 4))
      if okC and clips then out.clips = out.clips or {}; out.clips[i] = clips end
    end
    local l = dat:ptr(ls)
    local guard = 0
    local slot = -1
    while l and guard < 16 and n < M.MAX_LIGHTS do
      guard, n = guard + 1, n + 1
      slot = slot + 1
      local fl = dat:u16(l + 8)
      local kind = fl % 4
      local hidden = math.floor(fl / 0x20) % 2 == 1
      local r, g, b = dat:u8(l + 12) / 255, dat:u8(l + 13) / 255, dat:u8(l + 14) / 255
      local raw = math.floor(fl / 0x40) % 2 == 1
      local u = dat:ptr(l + 0x18)
      if kind == 0 then
        local a = out.amb or { 0, 0, 0 }
        out.amb = { r3(math.min(1, a[1] + r)), r3(math.min(1, a[2] + g)), r3(math.min(1, a[3] + b)) }
        out.ambs = out.ambs or {}
        out.ambs[#out.ambs + 1] = { r3(r), r3(g), r3(b), set = i, slot = slot }
      elseif kind == 1 then
        local x, y, z = wobj(dat, dat:ptr(l + 0x10))
        local ix, iy, iz = wobj(dat, dat:ptr(l + 0x14))
        if x and ix then x, y, z = x - ix, y - iy, z - iz end
        if x and finite(x, y, z) then
          local len = math.sqrt(x * x + y * y + z * z)
          if len > 1e-6 then
            out.inf[#out.inf + 1] = { r3(x / len), r3(y / len), r3(z / len), r3(r), r3(g), r3(b),
              spec = math.floor(fl / 8) % 2 == 1 or nil, hidden = hidden or nil, set = i, slot = slot }
          end
        end
      else
        local x, y, z = wobj(dat, dat:ptr(l + 0x10))
        if x and finite(x, y, z) then
          local k0, k1, k2, a0, a1, a2 = 1, 0, 0, 1, 0, 0
          if raw and u then
            a0, a1, a2 = dat:f32(u), dat:f32(u + 4), dat:f32(u + 8)
            k0, k1, k2 = dat:f32(u + 12), dat:f32(u + 16), dat:f32(u + 20)
          elseif u and kind == 2 then
            k0, k1, k2 = M.distAttn(dat:f32(u), dat:f32(u + 4), dat:u32(u + 8))
          elseif u and kind == 3 then
            a0, a1, a2 = M.spotAttn(dat:f32(u), dat:u32(u + 4))
            k0, k1, k2 = M.distAttn(dat:f32(u + 8), dat:f32(u + 12), dat:u32(u + 16))
          end
          if finite(k0, k1, k2, a0, a1, a2) then
            local rec = { r3(x), r3(y), r3(z), r3(r), r3(g), r3(b), k = { k0, k1, k2 }, hidden = hidden or nil, set = i, slot = slot,
              spec = math.floor(fl / 8) % 2 == 1 or nil }
            if kind == 3 then
              local ix, iy, iz = wobj(dat, dat:ptr(l + 0x14))
              local dx, dy, dz = 0, -1, 0
              if ix and finite(ix, iy, iz) then dx, dy, dz = ix - x, iy - y, iz - z end
              local len = math.sqrt(dx * dx + dy * dy + dz * dz)
              if len < 1e-6 then dx, dy, dz, len = 0, -1, 0, 1 end
              rec.dir = { r3(dx / len), r3(dy / len), r3(dz / len) }
              rec.a = { a0, a1, a2 }
              out.spots[#out.spots + 1] = rec
            else
              out.pts[#out.pts + 1] = rec
            end
          end
        end
      end
      l = dat:ptr(l + 4)
    end
  end
  local fs = dat:ptr(sd + 0x0C)
  local fd = fs and dat:ptr(fs)
  if fd then
    local t, s, e = dat:u32(fd), dat:f32(fd + 8), dat:f32(fd + 12)
    if t > 0 and finite(s, e) and e > s then
      out.fog = { type = t, start = r3(s), stop = r3(e),
        dat:u8(fd + 16) / 255, dat:u8(fd + 17) / 255, dat:u8(fd + 18) / 255 }
    end
  end
  if not out.amb and #out.inf == 0 and #out.pts == 0 and #out.spots == 0 and not out.fog then return nil end
  return out
end

-- one AObjDesc's kept tracks: { frames, loop, [type] = flat keys } (nil when none)
local KEEP = { [5] = "x", [6] = "y", [7] = "z", [9] = "r", [10] = "g", [11] = "b" }
function M.readAObj(dat, ao, keep)
  if not ao then return nil end
  local A = require("src.colosseum.HsdAnim")
  local fl, ef = dat:u32(ao), dat:f32(ao + 4)
  local out = { frames = r3(ef or 0), loop = math.floor(fl / 2 ^ 29) % 2 == 1 or nil }
  local f, guard, any = dat:ptr(ao + 8), 0, false
  while f and guard < 32 do
    guard = guard + 1
    local ty = dat:u8(f + 12)
    local name = keep[ty]
    local dp = dat:ptr(f + 16)
    if name and dp then
      local keys = A.decodeKeys(dat.raw, dp + 0x20, dat:u32(f + 4), dat:u8(f + 13), dat:u8(f + 14))
      local start = dat:f32(f + 8) or 0
      local flat = {}
      for _, k in ipairs(keys or {}) do
        flat[#flat + 1] = r3(k[1] + start); flat[#flat + 1] = k[2]; flat[#flat + 1] = k[3]; flat[#flat + 1] = k[4]
      end
      if #flat > 0 then out[name] = flat; any = true end
    end
    f = dat:ptr(f)
  end
  return any and out or nil
end

-- a light set's LightAnim list -> clips { [clip 0..] = { [slot 0..] = { frames, loop, r/g/b, pos = { frames, x/y/z } } } }
function M.readClips(dat, al)
  local clips, any = {}, false
  for c = 0, 15 do
    local la = dat:ptr(al + c * 4)
    if not la then break end
    local clip, slot, guard = {}, 0, 0
    while la and guard < 16 do
      guard = guard + 1
      local col = M.readAObj(dat, dat:ptr(la + 4), { [9] = "r", [10] = "g", [11] = "b" })
      local wa = dat:ptr(la + 8)
      local pos = wa and M.readAObj(dat, dat:ptr(wa), { [5] = "x", [6] = "y", [7] = "z" })
      if col or pos then
        local e = col or { frames = pos.frames, loop = pos.loop }
        e.pos = pos
        clip[slot] = e
        clip.frames = math.max(clip.frames or 0, e.frames or 0, pos and pos.frames or 0)
        any = true
      end
      slot = slot + 1
      la = dat:ptr(la)
    end
    clips[c] = clip
  end
  return any and clips or nil
end
M.KEEP = KEEP

function M.collect(imp, fs, archive)
  if type(archive) ~= "string" or archive:match("^wzx_") then return end
  local HalDat = require("src.colosseum.HalDat")
  for _, e in ipairs(fs.entries) do
    if e.fileType == M.ROOM_TYPE or e.fileType == M.CAMERA_TYPE then
      local ok, data = pcall(fs.read, fs, e)
      if ok and type(data) == "string" then
        local dat = HalDat.parse(data)
        if not (dat and dat:root("scene_data")) and #data > 0x40 then dat = HalDat.parse(data:sub(0x41)) end
        local okR, rec = pcall(M.read, dat)
        if okR and rec then
          if e.fileType == M.CAMERA_TYPE then
            -- an event camera: only its fog is new (its lights repeat the room's)
            rec = rec.fog and { fog = rec.fog, camera = true } or nil
          end
          if rec then
            imp.lights38 = imp.lights38 or { files = {}, count = 0, fogs = 0 }
            local d = imp.lights38
            d.files[M.key(archive, e.name)] = rec
            d.count = d.count + 1
            if rec.fog then d.fogs = d.fogs + 1 end
          end
        end
      end
    end
  end
end

function M.write(imp)
  local d = imp.lights38 or { files = {}, count = 0, fogs = 0 }
  local doc = { version = M.VERSION, files = d.files, count = d.count, fogs = d.fogs }
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  imp.stats.lights38Files, imp.stats.lights38Fogs = d.count, d.fogs
  imp.lights38 = nil
end

-- the record for a room / scene: archive/name, then any name match
function M.find(doc, archive, name)
  if type(doc) ~= "table" or type(doc.files) ~= "table" then return nil end
  local r = doc.files[M.key(archive, name)]
  if r then return r end
  if name then
    for k, v in pairs(doc.files) do
      if not v.camera and k:match("/(.+)$") == name then return v end
    end
  end
  if archive then
    for k, v in pairs(doc.files) do
      if not v.camera and k:match("^(.-)/") == archive then return v end
    end
  end
  return nil
end

return M
