-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- .CANM: A MODEL'S JOINT ANIMATIONS, CACHED (cacheVersion 2).
--
-- One file per animated model (next to its .cmdl, same id). The key streams
-- stay in the disc's compact HSD encoding (HsdAnim.decodeKeys reads them at
-- load time, per clip, when the clip is picked): ~3 bytes per key instead
-- of a decoded table, and no Lua per key at import time.
--
-- Layout, little-endian:
--   0x00 "CANM"  0x04 u32 version (1)  0x08 u32 clip count
--   0x0C u32 joint count of the model it animates
--   per clip: f32 end frame, u32 flags (bit 0 loop), u32 track count,
--     u32 set (the model set it came from, 1-based), then per track:
--     u16 joint (1-based, the .cmdl joint order), u8 channel (1-3 rotation,
--     4-6 translation, 7-9 scale), u8 value format, u8 slope format, u8 0,
--     u16 0, f32 start frame, u32 byte length, the key bytes, 0-padded to 4
-- Stored wrapped: "CAND" + zlib (or "CANZ" + lz4, like .cmdl).

local Cmdl = require("src.colosseum.CmdlFormat")

local F = {}
F.MAGIC, F.ZMAGIC, F.VERSION = "CANM", "CANZ", 1

local u32le, f32le, u32at, f32at = Cmdl.u32le, Cmdl.f32le, Cmdl.u32at, Cmdl.f32at
local char, byte = string.char, string.byte

-- clips: { { frames, loop, set, tracks = { {joint, channel, vfmt, sfmt, start, bytes} } } }
function F.build(clips, jointCount)
  local out = { F.MAGIC, u32le(F.VERSION), u32le(#clips), u32le(jointCount or 0) }
  for _, c in ipairs(clips) do
    out[#out + 1] = f32le(c.frames or 0) .. u32le(c.loop and 1 or 0) .. u32le(#c.tracks) .. u32le(c.set or 1)
    for _, t in ipairs(c.tracks) do
      out[#out + 1] = char(t.joint % 256, math.floor(t.joint / 256) % 256, t.channel, t.vfmt, t.sfmt, 0, 0, 0)
        .. f32le(t.start or 0) .. u32le(#t.bytes) .. t.bytes .. string.rep("\0", (4 - #t.bytes % 4) % 4)
    end
  end
  return table.concat(out)
end

-- "CAND" + zlib: the key streams are already packed bytes, lz4 only takes
-- ~half off them; zlib does better and a clip file still inflates in about
-- a millisecond at load. "CANZ" (lz4) still reads.
F.DMAGIC = "CAND"
function F.compress(bytes)
  if love and love.data and love.data.compress then
    local ok, c = pcall(love.data.compress, "string", "zlib", bytes, 6)
    if ok and type(c) == "string" and #c + 4 < #bytes then return F.DMAGIC .. c end
  end
  local c = Cmdl.compress(bytes)
  if c:sub(1, 4) == Cmdl.ZMAGIC then return F.ZMAGIC .. c:sub(5) end
  return bytes
end

function F.decompress(stored)
  if type(stored) ~= "string" then return nil, "no data" end
  local head = stored:sub(1, 4)
  if head == F.ZMAGIC then return Cmdl.decompress(Cmdl.ZMAGIC .. stored:sub(5)) end
  if head == F.DMAGIC then
    if not (love and love.data and love.data.decompress) then return nil, "compressed clips need love.data" end
    local ok, d = pcall(love.data.decompress, "string", "zlib", stored:sub(5))
    if not ok then return nil, d end
    return d
  end
  return stored
end

-- Parse: { jointCount, clips = { { frames, loop, set, tracks = { {joint,
-- channel, vfmt, sfmt, start, offset, length} } } }, bytes } -- track key
-- bytes stay in `bytes` (offset 0-based) until a clip is decoded.
function F.parse(bytes)
  if type(bytes) ~= "string" or #bytes < 16 or bytes:sub(1, 4) ~= F.MAGIC then return nil, "not a CANM file" end
  if u32at(bytes, 4) ~= F.VERSION then return nil, "CANM version " .. u32at(bytes, 4) end
  local n = u32at(bytes, 8)
  local r = { jointCount = u32at(bytes, 12), clips = {}, bytes = bytes }
  local o = 16
  for i = 1, n do
    if o + 16 > #bytes then return nil, "truncated CANM" end
    local c = { frames = f32at(bytes, o), loop = u32at(bytes, o + 4) % 2 == 1, set = u32at(bytes, o + 12), tracks = {} }
    local nt = u32at(bytes, o + 8)
    o = o + 16
    for k = 1, nt do
      if o + 16 > #bytes then return nil, "truncated CANM track" end
      local j0, j1, ch, vf, sf = byte(bytes, o + 1, o + 5)
      local len = u32at(bytes, o + 12)
      c.tracks[k] = { joint = j0 + j1 * 256, channel = ch, vfmt = vf, sfmt = sf, start = f32at(bytes, o + 8),
        offset = o + 16, length = len }
      o = o + 16 + len + (4 - len % 4) % 4
      if o > #bytes then return nil, "truncated CANM keys" end
    end
    r.clips[i] = c
  end
  return r
end

-- Decode one parsed clip's keys (HsdAnim) -> { frames, loop, tracks =
-- { [joint] = { [channel] = { start, keys } } } }; cached on the clip.
function F.decodeClip(parsed, i)
  local c = parsed.clips[i]
  if not c then return nil end
  if c.decoded then return c.decoded end
  local A = require("src.colosseum.HsdAnim")
  local d = { frames = c.frames, loop = c.loop, tracks = {}, keys = 0 }
  for _, t in ipairs(c.tracks) do
    local ok, keys = pcall(A.decodeKeys, parsed.bytes, t.offset, t.length, t.vfmt, t.sfmt)
    if ok and #keys > 0 then
      d.tracks[t.joint] = d.tracks[t.joint] or {}
      d.tracks[t.joint][t.channel] = { start = t.start, keys = keys }
      d.keys = d.keys + #keys
    end
  end
  c.decoded = d
  return d
end

return F
