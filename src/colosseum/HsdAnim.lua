-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- SYSDOLPHIN JOINT ANIMATION (AnimJoint / AObj / FObj): decode + evaluate.
--
-- No love.* here: the importer, tests and the runtime all use it.
--
--   AnimJointDesc: 0x00 child, 0x04 next, 0x08 AObjDesc*, 0x0C RObj anim,
--     0x10 u32 flags. The tree mirrors the JObj tree (child/next), one node
--     per joint, in the same order.
--   AObjDesc: 0x00 u32 flags (bit 29 loop, bit 30 no anim), 0x04 f32 end
--     frame, 0x08 FObjDesc*, 0x0C u32 object id
--   FObjDesc: 0x00 next, 0x04 u32 data length, 0x08 f32 start frame,
--     0x0C u8 track type, 0x0D u8 value format (bits 5-7) | frac bits (0-4),
--     0x0E u8 slope format | frac, 0x10 data*
--   track types (joint): 1-3 rotation x/y/z, 4 path, 5-7 translation x/y/z,
--     8-10 scale x/y/z, 11+ node/branch/user (ignored)
--   value formats: 0x00 f32, 0x20 s16, 0x40 u16, 0x60 s8, 0x80 u8; the
--     value is raw / 2^frac. Multi-byte values in the key stream are
--     LITTLE-endian (the stream is parsed byte by byte).
--   key stream: a packed header (op in bits 0-3, node count - 1 in bits 4-6,
--     more count bits in 7-bit continuation bytes), then per node: value
--     (all ops but SLP), slope (SPL, SLP), wait in frames as a 7-bit packed
--     varint (CON, LIN, SPL0, SPL). Ops: 1 CON (step), 2 LIN, 3 SPL0
--     (hermite, slope 0), 4 SPL (hermite with slope), 5 SLP (slope only),
--     6 KEY (value, no wait).
--
-- A decoded clip: { frames = endFrame, loop = bool, tracks = { [jointIndex]
--   = { [channel 1..9] = track } } }, channel 1-3 rotation, 4-6 translation,
--   7-9 scale; track = { start = f, keys = { {frame, value, slope, op}... } }.

local A = {}

A.OP_NONE, A.OP_CON, A.OP_LIN, A.OP_SPL0, A.OP_SPL, A.OP_SLP, A.OP_KEY = 0, 1, 2, 3, 4, 5, 6
-- track type -> channel (1-3 rot, 4-6 trans, 7-9 scale)
A.CHANNEL = { [1] = 1, [2] = 2, [3] = 3, [5] = 4, [6] = 5, [7] = 6, [8] = 7, [9] = 8, [10] = 9 }

local floor = math.floor

local function f32le(b0, b1, b2, b3)
  local v = b0 + b1 * 256 + b2 * 65536 + b3 * 16777216
  local sign = v >= 2147483648 and -1 or 1
  local e = floor(v / 8388608) % 256
  local m = v % 8388608
  if e == 0 then return sign * m * 2 ^ -149 end
  if e == 255 then return 0 end
  return sign * (1 + m / 8388608) * 2 ^ (e - 127)
end

-- Decode an FObj key stream (bytes `s` from 0-based offset `o`, `len` bytes).
-- vfmt / sfmt: the format bytes (0x0D / 0x0E). Returns keys or nil, err.
function A.decodeKeys(s, o, len, vfmt, sfmt)
  local p, stop = o, o + len
  local function byte_()
    if p >= stop then error("FObj read past its data", 0) end
    p = p + 1
    return s:byte(p)
  end
  local function packed()
    local v, shift = 0, 0
    for _ = 1, 5 do
      local b = byte_()
      v = v + (b % 128) * 2 ^ shift
      if b < 128 then return v end
      shift = shift + 7
    end
    return v
  end
  local function value(fmt)
    local kind, frac = fmt - fmt % 32, fmt % 32
    local v
    if kind == 0x00 then return f32le(byte_(), byte_(), byte_(), byte_())
    elseif kind == 0x20 then v = byte_() + byte_() * 256; if v >= 32768 then v = v - 65536 end
    elseif kind == 0x40 then v = byte_() + byte_() * 256
    elseif kind == 0x60 then v = byte_(); if v >= 128 then v = v - 256 end
    elseif kind == 0x80 then v = byte_()
    else error(("FObj value format 0x%02X"):format(fmt), 0) end
    return v / 2 ^ frac
  end
  local keys = {}
  local clock = 0
  local guard = 0
  while p < stop do
    guard = guard + 1
    if guard > 100000 then error("FObj key stream too long", 0) end
    -- header: op in bits 0-3, count-1 in bits 4-6 (+ continuation bits)
    local b = byte_()
    local op = b % 16
    local count = floor(b / 16) % 8
    if b >= 128 then
      local shift = 3
      for _ = 1, 4 do
        local c = byte_()
        count = count + (c % 128) * 2 ^ shift
        shift = shift + 7
        if c < 128 then break end
      end
    end
    count = count + 1
    if op == A.OP_NONE then break end
    for _ = 1, count do
      local v, sl, wait = 0, 0, 0
      if op == A.OP_CON or op == A.OP_LIN or op == A.OP_SPL0 then
        v = value(vfmt); wait = packed()
      elseif op == A.OP_SPL then
        v = value(vfmt); sl = value(sfmt); wait = packed()
      elseif op == A.OP_SLP then
        sl = value(sfmt)
      elseif op == A.OP_KEY then
        v = value(vfmt)
      else
        error("FObj op " .. op, 0)
      end
      keys[#keys + 1] = { clock, v, sl, op }
      clock = clock + wait
    end
  end
  return keys, clock
end

-- Evaluate keys at `frame` (HSD interpreter rules: the segment's
-- interpolation is the op of the key that ENDS it; SLP keys change the
-- outgoing slope of the current segment).
function A.evaluate(keys, frame)
  local n = #keys
  if n == 0 then return nil end
  local p0, p1, d0, d1, t0, t1 = 0, 0, 0, 0, 0, 0
  local opI, op = A.OP_CON, A.OP_CON
  for i = 1, n do
    local k = keys[i]
    opI = op
    op = k[4]
    if op == A.OP_CON or op == A.OP_LIN then
      p0 = p1; p1 = k[2]
      if opI ~= A.OP_SLP then d0 = d1; d1 = 0 end
      t0 = t1; t1 = k[1]
    elseif op == A.OP_SPL0 then
      p0 = p1; d0 = d1; p1 = k[2]; d1 = 0
      t0 = t1; t1 = k[1]
    elseif op == A.OP_SPL then
      p0 = p1; p1 = k[2]; d0 = d1; d1 = k[3]
      t0 = t1; t1 = k[1]
    elseif op == A.OP_SLP then
      d0 = d1; d1 = k[3]
    elseif op == A.OP_KEY then
      p1 = k[2]; p0 = k[2]
    end
    if t1 > frame and op ~= A.OP_SLP then break end
    opI = op
  end
  if t1 <= frame then return p1 end
  if t1 == t0 or opI == A.OP_CON or opI == A.OP_KEY then return p0 end
  local d = t1 - t0
  local x = frame - t0
  if opI == A.OP_LIN then return p0 + (p1 - p0) * x / d end
  -- hermite with slopes per frame (HSD splGetHelmite)
  local t = x / d
  local t2, t3 = t * t, t * t * t
  return p0 * (2 * t3 - 3 * t2 + 1) + p1 * (-2 * t3 + 3 * t2) + d0 * d * (t3 - 2 * t2 + t) + d1 * d * (t3 - t2)
end

-- Decode one AnimJoint tree against a joint order: jointList is the JObj
-- offsets in the order the model's joints are numbered (depth-first, child
-- before next, the same walk as the AnimJoint tree). Returns a clip.
function A.decodeAnimJoint(dat, root, jointCount)
  local clip = { frames = 0, loop = false, tracks = {}, trackCount = 0 }
  local index = 0
  local guard = 0
  local errors = 0
  local function walk(n)
    while n do
      guard = guard + 1
      if guard > 8192 then return end
      index = index + 1
      local ji = index
      local aobj = dat:ptr(n + 8)
      if aobj and (jointCount == nil or ji <= jointCount) then
        local flags, ef = dat:u32(aobj), dat:f32(aobj + 4)
        if ef > clip.frames then clip.frames = ef end
        if floor(flags / 2 ^ 29) % 2 == 1 then clip.loop = true end
        local f = dat:ptr(aobj + 8)
        local fg = 0
        while f and fg < 64 do
          fg = fg + 1
          local ty = dat:u8(f + 0x0C)
          local ch = A.CHANNEL[ty]
          local data = dat:ptr(f + 0x10)
          if ch and data then
            local ok, keys = pcall(A.decodeKeys, dat.raw, 0x20 + data, dat:u32(f + 4), dat:u8(f + 0x0D), dat:u8(f + 0x0E))
            if ok and #keys > 0 then
              clip.tracks[ji] = clip.tracks[ji] or {}
              clip.tracks[ji][ch] = { start = dat:f32(f + 8), keys = keys }
              clip.trackCount = clip.trackCount + 1
            elseif not ok then errors = errors + 1; clip.lastError = keys end
          end
          f = dat:ptr(f)
        end
      end
      local c = dat:ptr(n)
      if c then walk(c) end
      n = dat:ptr(n + 4)
    end
  end
  walk(root)
  clip.nodes = index
  clip.errors = errors
  return clip
end

-- The same walk, keeping each track's key stream as stored (the compact
-- form the cache keeps; decodeKeys runs at load time). Returns
-- { frames, loop, nodes, tracks = { { joint, channel, vfmt, sfmt, start,
-- bytes } } } with joints numbered from 1 in walk order.
function A.rawAnimJoint(dat, root)
  local clip = { frames = 0, loop = false, tracks = {} }
  local index, guard = 0, 0
  local function walk(n)
    while n do
      guard = guard + 1
      if guard > 8192 then return end
      index = index + 1
      local aobj = dat:ptr(n + 8)
      if aobj then
        local flags, ef = dat:u32(aobj), dat:f32(aobj + 4)
        if ef == ef and ef > clip.frames then clip.frames = ef end
        if floor(flags / 2 ^ 29) % 2 == 1 then clip.loop = true end
        local f = dat:ptr(aobj + 8)
        local fg = 0
        while f and fg < 64 do
          fg = fg + 1
          local ch = A.CHANNEL[dat:u8(f + 0x0C)]
          local data = dat:ptr(f + 0x10)
          local len = dat:u32(f + 4)
          if ch and data and len > 0 and 0x20 + data + len <= #dat.raw then
            clip.tracks[#clip.tracks + 1] = { joint = index, channel = ch, vfmt = dat:u8(f + 0x0D),
              sfmt = dat:u8(f + 0x0E), start = dat:f32(f + 8), bytes = dat:bytes(data, len) }
          end
          if dat:u8(f + 0x0C) == 4 then local okP, tr = pcall(require("src.colosseum.models.PathAnimC").tracks, dat, aobj, f, index, A); if okP and tr then for _, t in ipairs(tr) do clip.tracks[#clip.tracks + 1] = t end end end -- polishC2: HSD_A_J_PATH (the doors along a spline: models/PathAnimC)
          f = dat:ptr(f)
        end
      end
      local c = dat:ptr(n)
      if c then walk(c) end
      n = dat:ptr(n + 4)
    end
  end
  walk(root)
  clip.nodes = index
  return clip
end

-- The AnimJoint roots of every model set of a scene_data DAT:
-- { [setIndex] = { animJointOffset, ... } }
function A.sceneAnims(dat)
  local sd = dat:root("scene_data")
  local out = {}
  if not sd then return out end
  local list = dat:ptr(sd)
  for i = 0, 255 do
    local set = list and dat:ptr(list + i * 4)
    if not set then break end
    local aj = dat:ptr(set + 4)
    local anims = {}
    for k = 0, 255 do
      local a = aj and dat:ptr(aj + k * 4)
      if not a then break end
      anims[#anims + 1] = a
    end
    out[i + 1] = anims
  end
  return out
end

-- Sample a track at a clip frame. The FObj start frame is where this
-- track's key timeline is entered (keys run from 0; the clip's frame 0 is
-- key time `start`). Verified on the disc: see FORMATS.md.
function A.sample(track, frame)
  return A.evaluate(track.keys, frame + (A.startSign or 1) * track.start)
end

return A
