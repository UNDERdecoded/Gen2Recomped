-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- POKEMON COLOSSEUM / XD SAVE SLOT CIPHERS AND CHECKSUMS (-- gcsave1). No love.* here.
--
-- Both games keep a 0x6000-byte memory card header (banner, icon, comment)
-- followed by save slots; the newest slot (highest big-endian counter at slot
-- +0x04) is the live one. Written from the public save research (PKHeX's
-- documented layouts: XDCrypto / GeniusCrypto / ColoCrypto), re-implemented
-- here:
--
-- XD (GXXE): 2 slots of 0x28000. Keys = the four BE u16 at slot +0x08. Bytes
--   [0x10, 0x27FD8) are 8-byte blocks of four BE u16; decrypt subtracts key j
--   from word j (mod 2^16), encrypt adds; after each block every key gets
--   +0x43 / +0x29 / +0x17 / +0x13 and the 4x4 nibble matrix is transposed.
--   Checksums (on the plain slot): the header word at sub-block-0 + 0xA8 +
--   0x38 = the byte sum of slot [0, 8); the body = four BE-u16-word sums over
--   0x9FF4-byte chunks from +0x08 (the 16 bytes at +0x10 zeroed first), stored
--   at +0x10 as eight BE u16 in reverse half order.
-- Colosseum (GC6E): 3 slots of 0x1E000. The SHA-1 of the plain slot
--   [0, 0x1DFD8) (header checksum word +0x0C zeroed) is stored at +0x1DFEC and
--   is the cipher seed: key = NOT digest; each 20-byte block from +0x18 is
--   XORed with the key, the next key is SHA-1 of the cipher block (6141
--   blocks; the 16-byte tail and the header stay plain). Header checksum at
--   +0x0C = -(sum of the six BE i32 at 0..0x14) - (w18 ^ ~H0) - (w1C ^ ~H1).

local bit = require("bit")
local band, bor, bxor, bnot, lshift, rshift, tobit = bit.band, bit.bor, bit.bxor, bit.bnot, bit.lshift, bit.rshift, bit.tobit
local byte, char, sub, concat = string.byte, string.char, string.sub, table.concat
local floor = math.floor
local Sha1 = require("src.colosseum.Sha1Stream")

local M = {}

M.XD = { slotStart = 0x6000, slotSize = 0x28000, slots = 2, total = 0x56000 }
M.COLO = { slotStart = 0x6000, slotSize = 0x1E000, slots = 3, total = 0x60000 }

-- ---- byte array helpers ------------------------------------------------------------------------
function M.toArray(s, i, j)
  i, j = i or 1, j or #s
  local t, n = {}, 0
  for k = i, j, 4096 do
    local e = math.min(j, k + 4095)
    local chunk = { byte(s, k, e) }
    for q = 1, #chunk do n = n + 1; t[n] = chunk[q] end
  end
  return t
end
function M.toString(t, i, j)
  i, j = i or 1, j or #t
  local parts = {}
  local unpack = unpack or table.unpack
  for k = i, j, 4096 do parts[#parts + 1] = char(unpack(t, k, math.min(j, k + 4095))) end
  return concat(parts)
end
-- 0-based big-endian helpers on arrays
local function g16(t, o) return t[o + 1] * 256 + t[o + 2] end
local function s16(t, o, v) v = v % 65536; t[o + 1] = floor(v / 256); t[o + 2] = v % 256 end
local function g32(t, o) return ((t[o + 1] * 256 + t[o + 2]) * 256 + t[o + 3]) * 256 + t[o + 4] end
local function s32(t, o, v) v = floor(v) % 4294967296; t[o + 1] = floor(v / 16777216); t[o + 2] = floor(v / 65536) % 256; t[o + 3] = floor(v / 256) % 256; t[o + 4] = v % 256 end
M.g16, M.s16, M.g32, M.s32 = g16, s16, g32, s32

local function i32(v) if v >= 2147483648 then return v - 4294967296 end return v end

-- newest slot by the counter at +0x04 (ties: the lower index); returns index (0-based), counter
function M.latest(file, layout)
  local best, idx = -1, -1
  for i = 0, layout.slots - 1 do
    local o = layout.slotStart + i * layout.slotSize
    local a, b, c, d = byte(file, o + 5, o + 8)
    if a then
      local n = i32(((a * 256 + b) * 256 + c) * 256 + d)
      if n > best then best, idx = n, i end
    end
  end
  return idx, best
end

function M.slotBytes(file, layout, i)
  local o = layout.slotStart + i * layout.slotSize
  return sub(file, o + 1, o + layout.slotSize)
end

-- ---- XD: the Genius word cipher ------------------------------------------------------------------
local function advance(k)
  local k0, k1, k2, k3 = k[1] + 0x43, k[2] + 0x29, k[3] + 0x17, k[4] + 0x13
  k[1] = bor(band(k0, 0xF), band(lshift(k1, 4), 0xF0), band(lshift(k2, 8), 0xF00), band(lshift(k3, 12), 0xF000))
  k[2] = bor(band(rshift(k0, 4), 0xF), band(k1, 0xF0), band(lshift(k2, 4), 0xF00), band(lshift(k3, 8), 0xF000))
  k[3] = bor(band(rshift(k0, 8), 0xF), band(rshift(k1, 4), 0xF0), band(k2, 0xF00), band(lshift(k3, 4), 0xF000))
  k[4] = bor(band(rshift(k0, 12), 0xF), band(rshift(k1, 8), 0xF0), band(rshift(k2, 4), 0xF00), band(k3, 0xF000))
end
M._advance = advance

-- in place on array t (0-based range [from, to)), keys read from t at keyAt; sign -1 decrypt / +1 encrypt
local function genius(t, keyAt, from, to, sign)
  local k = { g16(t, keyAt), g16(t, keyAt + 2), g16(t, keyAt + 4), g16(t, keyAt + 6) }
  local o = from
  while o < to do
    for j = 1, 4 do
      local w = (t[o + 1] * 256 + t[o + 2] + sign * k[j]) % 65536
      t[o + 1] = floor(w / 256); t[o + 2] = w % 256
      o = o + 2
    end
    advance(k)
  end
end
M._genius = genius

M.XD_DATA_FROM, M.XD_DATA_TO = 0x10, 0x27FD8

function M.xdDecrypt(slot) local t = M.toArray(slot); genius(t, 8, M.XD_DATA_FROM, M.XD_DATA_TO, -1); return t end
function M.xdEncrypt(t) local c = {}; for i = 1, #t do c[i] = t[i] end; genius(c, 8, M.XD_DATA_FROM, M.XD_DATA_TO, 1); return M.toString(c) end

-- the sub-block table of a plain XD slot: lengths at 0x20 (16 x u16), offsets at 0x40 (16 x (u16 lo, u16 hi))
function M.xdSubOffsets(t)
  local off, len = {}, {}
  for i = 0, 15 do
    len[i] = g16(t, 0x20 + 2 * i)
    off[i] = g16(t, 0x40 + 4 * i) + g16(t, 0x40 + 4 * i + 2) * 65536
  end
  return off, len
end

local function xdBodySums(t)
  local sums = {}
  for c = 0, 3 do
    local s, from = 0, 0x08 + c * 0x9FF4
    for o = from, from + 0x9FF4 - 2, 2 do s = s + t[o + 1] * 256 + t[o + 2] end
    sums[c] = s % 4294967296
  end
  return sums
end

-- set both checksums on a plain slot array (in place)
function M.xdSetChecksums(t)
  local off = M.xdSubOffsets(t)
  local hs = 0
  for i = 1, 8 do hs = hs + t[i] end
  s32(t, 0xA8 + off[0] + 0x38, hs)
  for i = 0x11, 0x20 do t[i] = 0 end
  local sums = xdBodySums(t)
  -- halves: [hi0, lo0, hi1, lo1, hi2, lo2, hi3, lo3], written reversed
  local h = {}
  for c = 0, 3 do h[#h + 1] = floor(sums[c] / 65536); h[#h + 1] = sums[c] % 65536 end
  for i = 0, 7 do s16(t, 0x10 + 2 * i, h[8 - i]) end
end

function M.xdVerify(t)
  local c = {}
  for i = 1, #t do c[i] = t[i] end
  M.xdSetChecksums(c)
  local off = M.xdSubOffsets(t)
  local ho = 0xA8 + off[0] + 0x38
  local header = g32(c, ho) == g32(t, ho)
  local body = true
  for i = 0x11, 0x20 do if c[i] ~= t[i] then body = false end end
  return header and body, header, body
end

-- ---- Colosseum: the SHA-1 chain --------------------------------------------------------------------
local function sha1raw(s) return Sha1.new():update(s):digest() end
M.sha1 = sha1raw
M.COLO_DATA_FROM, M.COLO_DATA_TO, M.COLO_DIGEST = 0x18, 0x1DFEC, 0x1DFEC
M.COLO_HASHED = 0x1DFD8

function M.coloDecrypt(slot)
  local t = M.toArray(slot)
  local key = {}
  for i = 0, 19 do key[i + 1] = 255 - t[M.COLO_DIGEST + i + 1] end
  local o = M.COLO_DATA_FROM
  while o + 20 <= M.COLO_DATA_TO do
    local d = sha1raw(sub(slot, o + 1, o + 20))
    for i = 1, 20 do t[o + i] = bxor(t[o + i], key[i]) end
    key = { byte(d, 1, 20) }
    o = o + 20
  end
  return t
end

function M.coloEncrypt(t)
  local c = {}
  for i = 1, #t do c[i] = t[i] end
  local key = {}
  for i = 0, 19 do key[i + 1] = 255 - c[M.COLO_DIGEST + i + 1] end
  local o = M.COLO_DATA_FROM
  while o + 20 <= M.COLO_DATA_TO do
    for i = 1, 20 do c[o + i] = bxor(c[o + i], key[i]) end
    key = { byte(sha1raw(M.toString(c, o + 1, o + 20)), 1, 20) }
    o = o + 20
  end
  return M.toString(c)
end

local function coloHeader(t, digest)
  local r = 0
  for o = 0, 0x14, 4 do r = r - i32(g32(t, o)) end
  local h0 = ((byte(digest, 1) * 256 + byte(digest, 2)) * 256 + byte(digest, 3)) * 256 + byte(digest, 4)
  local h1 = ((byte(digest, 5) * 256 + byte(digest, 6)) * 256 + byte(digest, 7)) * 256 + byte(digest, 8)
  r = r - tobit(bxor(tobit(g32(t, 0x18)), bnot(tobit(h0))))
  r = r - tobit(bxor(tobit(g32(t, 0x1C)), bnot(tobit(h1))))
  return r % 4294967296
end

local function coloDigest(t)
  local saved = { t[13], t[14], t[15], t[16] }
  t[13], t[14], t[15], t[16] = 0, 0, 0, 0
  local d = sha1raw(M.toString(t, 1, M.COLO_HASHED))
  t[13], t[14], t[15], t[16] = saved[1], saved[2], saved[3], saved[4]
  return d
end

function M.coloSetChecksums(t)
  s32(t, 0x0C, 0)
  local d = coloDigest(t)
  for i = 1, 20 do t[M.COLO_DIGEST + i] = byte(d, i) end
  s32(t, 0x0C, coloHeader(t, d))
end

function M.coloVerify(t)
  local d = coloDigest(t)
  local body = sub(M.toString(t, M.COLO_DIGEST + 1, M.COLO_DIGEST + 20), 1, 20) == d
  local saved = g32(t, 0x0C)
  s32(t, 0x0C, 0)
  local hv = coloHeader(t, d)
  s32(t, 0x0C, saved)
  local header = hv == saved
  return header and body, header, body
end

-- ---- whole save files ------------------------------------------------------------------------------
-- game = "xd" | "colo"; returns { game, layout, index, counter, plain = array } or nil, why
function M.open(file, game)
  local L = game == "xd" and M.XD or M.COLO
  if #file ~= L.total then return nil, ("%s save data must be 0x%X bytes, got 0x%X"):format(game, L.total, #file) end
  local idx, counter = M.latest(file, L)
  if idx < 0 then return nil, "no save slot in this file (the game was never saved)" end
  -- gcsave8: like the game, a damaged newest slot falls back to the newest slot that passes its checksum (the game's
  -- own backup); a slot whose sub-block table is garbage (a file the game created but never saved into) no longer
  -- throws out of xdVerify - it just counts as damaged.
  local function try(i)
    local plain = game == "xd" and M.xdDecrypt(M.slotBytes(file, L, i)) or M.coloDecrypt(M.slotBytes(file, L, i))
    local okC, ok = pcall(game == "xd" and M.xdVerify or M.coloVerify, plain)
    return plain, okC and ok == true
  end
  local plain, ok = try(idx)
  if not ok then
    local order = {}
    for i = 0, L.slots - 1 do
      local a, b, c, d = byte(file, L.slotStart + i * L.slotSize + 5, L.slotStart + i * L.slotSize + 8)
      if i ~= idx and a then order[#order + 1] = { i = i, n = i32(((a * 256 + b) * 256 + c) * 256 + d) } end
    end
    table.sort(order, function(x, y) if x.n ~= y.n then return x.n > y.n end return x.i < y.i end)
    for _, e in ipairs(order) do
      local p2, ok2 = try(e.i)
      if ok2 then return { game = game, layout = L, index = e.i, counter = math.max(counter, e.n), plain = p2, valid = true, fellBack = idx } end
    end
  end
  return { game = game, layout = L, index = idx, counter = counter, plain = plain, valid = ok } -- gcsave8
end

-- write `plain` back as the NEWEST slot (the next one round-robin, counter + 1), so the game
-- keeps the previous slot as its backup exactly as its own save does. Returns the file bytes.
function M.close(file, opened, plain)
  local L = opened.layout
  local t = {}
  for i = 1, #plain do t[i] = plain[i] end
  s32(t, 4, (opened.counter + 1) % 2147483648)
  local idx = (opened.index + 1) % L.slots
  local enc
  if opened.game == "xd" then M.xdSetChecksums(t); enc = M.xdEncrypt(t)
  else M.coloSetChecksums(t); enc = M.coloEncrypt(t) end
  local o = L.slotStart + idx * L.slotSize
  return sub(file, 1, o) .. enc .. sub(file, o + L.slotSize + 1)
end

return M
