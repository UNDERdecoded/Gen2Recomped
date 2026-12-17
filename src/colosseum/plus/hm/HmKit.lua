-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 7: the ORRE LOOK for assembled rooms (user decisions 2026-12-16, COLOSSEUM_PLUS.md
-- 15.9.2 / 16.4): a NEW room layout (hm/HmGround: its own floor plan, walls, collision, doors) dressed
-- with the DISC'S OWN TEXTURES, BY REFERENCE: the textures of a named disc room (the "kit") are looked
-- up in the player's cache at run time, and the room's floor / wall surfaces are textured with the
-- kit's floor-like and wall-like textures. Nothing is copied: only the 32-character cache names of
-- the textures are used, and the images are the player's own (TexCache).
--
-- Which texture is "floor" and which is "wall" is read from the kit room's own model: for every
-- textured material, the mean |normal.y| of a sample of its triangles' vertices and its triangle count;
-- floor = the largest material that faces up (|ny| > 0.8), wall = the largest that stands (|ny| < 0.35).
-- `ground.kit = { room = "<disc room>", floor = k?, wall = k? }` may pin a material by its 1-based
-- index instead.

local M = {}
M.SAMPLE = 400
M.cache = {}

local byte = string.byte
M.MIN_SPAN = 1.5 -- a texture that repeats at least this many tiles in its own room (not an atlas)
local function f32(s, o)
  local a, b, c, d = byte(s, o + 1, o + 4)
  local sign = d >= 128 and -1 or 1
  local e = (d % 128) * 2 + math.floor(c / 128)
  local mant = (c % 128) * 65536 + b * 256 + a
  if e == 0 then return 0 end
  if e == 255 then return 0 end
  return sign * (1 + mant / 8388608) * 2 ^ (e - 127)
end

-- pure: { { tex = name, count = triangles, ny = mean |ny| } } from .cmdl bytes
function M.surfaces(bytes)
  local Cmdl = require("src.colosseum.CmdlFormat")
  local m, err = Cmdl.parse(bytes)
  if not m then return nil, err end
  local out = {}
  local function u16(o) local a, b = byte(bytes, o + 1, o + 2); return a + b * 256 end
  local function u32(o) local a, b, c, d = byte(bytes, o + 1, o + 4); return a + b * 256 + c * 65536 + d * 16777216 end
  for i, mat in ipairs(m.materials) do
    if mat.texture and not mat.translucent then
      local n = mat.count
      local step = math.max(1, math.floor(n / M.SAMPLE))
      local sum, k = 0, 0
      local umin, umax, vmin, vmax = math.huge, -math.huge, math.huge, -math.huge
      for j = 0, n - 1, step do
        local io = m.indexOffset + (mat.first + j) * m.indexSize
        local vi = m.indexSize == 2 and u16(io) or u32(io)
        local vo = m.vertexOffset + vi * 28 + 24 -- the normal's u8 x4
        local ny = byte(bytes, vo + 2)
        if ny then sum = sum + math.abs((ny - 127.5) / 127.5); k = k + 1 end
        -- the UVs (f32 x2 at +12): a REPEATING texture spans more than one tile; an atlas stays inside 0..1
        local uo = m.vertexOffset + vi * 28 + 12
        local okU, uu, vv = pcall(function() return f32(bytes, uo), f32(bytes, uo + 4) end)
        if okU and uu and vv and uu == uu and vv == vv then
          umin, umax = math.min(umin, uu), math.max(umax, uu)
          vmin, vmax = math.min(vmin, vv), math.max(vmax, vv)
        end
      end
      local span = (umax > umin and vmax > vmin) and math.max(umax - umin, vmax - vmin) * math.max(mat.uvScale and math.abs(mat.uvScale[1]) or 1, 1) or 0
      -- the texture rectangle this material really uses: an atlas patch (inside one tile) as sampled, a
      -- repeating texture as one whole tile; a new surface maps each quad onto it (no atlas bleed)
      local rect
      if umax > umin and vmax > vmin then
        if span >= M.MIN_SPAN then rect = { 0, 1, 0, 1 } else rect = { umin, umax, vmin, vmax } end
      end
      out[#out + 1] = { index = i, tex = m.textures[mat.texture + 1], count = n / 3, ny = k > 0 and sum / k or 0, span = span, rect = rect }
    end
  end
  return out
end

-- pick floor / wall textures from a surface list (pins: 1-based material indexes)
function M.pick(list, pin)
  local floor, wall
  for _, s in ipairs(list or {}) do
    if pin and pin.floor == s.index then floor = s end
    if pin and pin.wall == s.index then wall = s end
  end
  for _, s in ipairs(list or {}) do
    -- a repeating texture, or an atlas patch big enough to show (its own rectangle is mapped per quad)
    local tiles = (s.span or M.MIN_SPAN) >= M.MIN_SPAN or (s.rect and (s.rect[2] - s.rect[1]) >= 0.12 and (s.rect[4] - s.rect[3]) >= 0.12)
    if tiles and not (pin and pin.floor) and s.ny > 0.8 and (not floor or s.count > floor.count) then floor = s end
    if tiles and not (pin and pin.wall) and s.ny < 0.35 and (not wall or s.count > wall.count) then wall = s end
  end
  return floor and floor.tex, wall and wall.tex, floor, wall
end

-- run time: the kit's textures (cached per kit): kit = { room = "<disc room>", also = { more rooms }?,
-- floor / wall pins? } - rooms are tried in order until a tiling floor and wall texture are found
function M.textures(f, kit)
  if type(kit) == "string" then kit = { room = kit } end
  if not (kit and kit.room and f and f.cache) then return nil end
  local rooms = { kit.room }
  for _, r in ipairs(kit.also or {}) do rooms[#rooms + 1] = r end
  local key = table.concat(rooms, "+") .. "/" .. tostring(kit.floor) .. "/" .. tostring(kit.wall)
  if M.cache[key] ~= nil then return M.cache[key] or nil end
  local Cmdl = require("src.colosseum.CmdlFormat")
  local fl, wl, from = nil, nil, {}
  for i, name in ipairs(rooms) do
    local rec
    for _, r in ipairs(f.rooms or {}) do if r.name == name and not r.plusRoom then rec = r; break end end
    if rec and rec.file then
      local stored = f.cache:read(rec.file)
      local bytes = stored and Cmdl.decompress(stored)
      local list = bytes and M.surfaces(bytes)
      if list then
        local a, b, sa, sb = M.pick(list, i == 1 and kit or nil)
        if not fl and a then fl = a; from.floor = name; from.floorRect = sa.rect end
        if not wl and b then wl = b; from.wall = name; from.wallRect = sb.rect end
      end
    end
    if fl and wl then break end
  end
  local res = fl and { floor = fl, wall = wl or fl, room = kit.room, from = from,
    floorRect = from.floorRect or { 0, 1, 0, 1 }, wallRect = from.wallRect or from.floorRect or { 0, 1, 0, 1 } } or false
  M.cache[key] = res
  return res or nil
end

return M
