-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- GAMECUBE MEMORY CARD CONTAINERS (-- gcsave1). No love.* here.
--
-- Reads and writes the two ways a GameCube save leaves an emulator or a real
-- card:
--   * a .gci file (Dolphin "GCI folder" mode, and every save manager's
--     export): a 0x40-byte directory entry followed by the file's blocks;
--   * a raw memory card image (.raw / .mcr, Dolphin's "Memory Card" mode,
--     59 / 251 / 1019 block cards): block 0 header, blocks 1-2 directory
--     (two copies, the newer valid one wins), blocks 3-4 block allocation
--     table (two copies), data from block 5. Files are chains in the table.
-- Also .gcs (GameShark: 0x110-byte header, the entry at 0x80) and .sav
-- (MaxDrive: 0x80-byte header, the entry at 0x80 with byte-swapped words)
-- on import.
--
-- Layout from the public GameCube memory card notes (YAGCD ch. 12, Dolphin's
-- GCMemcard sources): every number big-endian, blocks of 0x2000 bytes,
-- directory / table checksums = (sum of the u16 words, sum of their
-- complements), a sum of 0xFFFF stored as 0.

local M = {}

M.BLOCK = 0x2000
M.DENTRY = 0x40
M.SYS_BLOCKS = 5

-- ---- byte helpers ---------------------------------------------------------------------------
local byte, char, sub = string.byte, string.char, string.sub
local floor = math.floor

local function u8(s, o) return byte(s, o + 1) or 0 end
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); return (a or 0) * 256 + (b or 0) end
local function u32(s, o)
  local a, b, c, d = byte(s, o + 1, o + 4)
  return (((a or 0) * 256 + (b or 0)) * 256 + (c or 0)) * 256 + (d or 0)
end
local function p16(v) v = floor(v) % 65536; return char(floor(v / 256), v % 256) end
local function p32(v)
  v = floor(v) % 4294967296
  return char(floor(v / 16777216) % 256, floor(v / 65536) % 256, floor(v / 256) % 256, v % 256)
end
M.u8, M.u16, M.u32, M.p16, M.p32 = u8, u16, u32, p16, p32

-- replace bytes [o, o + #rep) of s (0-based o)
local function put(s, o, rep) return sub(s, 1, o) .. rep .. sub(s, o + #rep + 1) end
M.put = put

local function cstr(s) return (s:gsub("%z.*$", "")) end

-- ---- directory entry --------------------------------------------------------------------------
function M.parseEntry(s, o)
  o = o or 0
  if #s < o + M.DENTRY then return nil end
  local e = {
    gamecode = sub(s, o + 1, o + 4),
    maker = sub(s, o + 5, o + 6),
    bannerFmt = u8(s, o + 7),
    filename = cstr(sub(s, o + 9, o + 40)),
    modTime = u32(s, o + 0x28),
    imageOffset = u32(s, o + 0x2C),
    iconFmt = u16(s, o + 0x30),
    animSpeed = u16(s, o + 0x32),
    permissions = u8(s, o + 0x34),
    copyCounter = u8(s, o + 0x35),
    firstBlock = u16(s, o + 0x36),
    blockCount = u16(s, o + 0x38),
    commentOffset = u32(s, o + 0x3C),
    raw = sub(s, o + 1, o + M.DENTRY),
  }
  e.empty = byte(e.gamecode, 1) == 0xFF or e.gamecode == "\255\255\255\255"
  return e
end

-- the 0x40 bytes of an entry (every field is modelled; unused bytes are 0xFF)
function M.packEntry(e)
  local name = (e.filename or ""):sub(1, 32)
  name = name .. string.rep("\0", 32 - #name)
  local out = (e.gamecode or "\0\0\0\0"):sub(1, 4) .. (e.maker or "01"):sub(1, 2) .. "\255"
    .. char((e.bannerFmt or 0) % 256) .. name .. p32(e.modTime or 0) .. p32(e.imageOffset or 0)
    .. p16(e.iconFmt or 0) .. p16(e.animSpeed or 0) .. char((e.permissions or 4) % 256)
    .. char((e.copyCounter or 0) % 256) .. p16(e.firstBlock or 0) .. p16(e.blockCount or 0)
    .. "\255\255" .. p32(e.commentOffset or 0)
  assert(#out == M.DENTRY)
  return out
end

-- seconds since 2000-01-01 00:00 (the GameCube clock) from a unix time
function M.gcTime(unix) return math.max(0, floor((unix or os.time()) - 946684800)) end

-- ---- .gci ---------------------------------------------------------------------------------------
-- returns { entry = e, data = string } or nil, why
function M.parseGci(s)
  if type(s) ~= "string" or #s < M.DENTRY + M.BLOCK then return nil, "not a GCI file (too short)" end
  local e = M.parseEntry(s, 0)
  local n = e.blockCount
  if n == 0 or #s ~= M.DENTRY + n * M.BLOCK then
    return nil, ("not a GCI file (size %d does not match %d blocks)"):format(#s, n)
  end
  return { entry = e, data = sub(s, M.DENTRY + 1) }
end

function M.buildGci(entry, data)
  assert(#data % M.BLOCK == 0, "GCI data must be whole blocks")
  local e = {}
  for k, v in pairs(entry) do e[k] = v end
  e.blockCount = #data / M.BLOCK
  e.firstBlock = e.firstBlock or 0
  return M.packEntry(e) .. data
end

-- Dolphin's GCI folder file name: "01-GXXE-PokemonXD.gci"
function M.gciName(entry)
  local fname = (entry.filename or "save"):gsub("[^%w%._%-]", "_")
  return ("%s-%s-%s.gci"):format(entry.maker or "01", entry.gamecode or "GXXX", fname)
end

-- .gcs (GameShark) / .sav (MaxDrive): import only
local function swapPairs(s)
  return (s:gsub("(.)(.)", "%2%1"))
end
function M.parseGcs(s)
  if sub(s, 1, 6) == "GCSAVE" and #s >= 0x110 + M.BLOCK then
    local e = M.parseEntry(s, 0x80)
    local data = sub(s, 0x111)
    if e and #data == e.blockCount * M.BLOCK then return { entry = e, data = data } end
  end
  if sub(s, 1, 8) == "DATELGC_" and #s >= 0x80 + M.BLOCK then
    local ent = sub(s, 0x81, 0xC0)
    ent = sub(ent, 1, 6) .. swapPairs(sub(ent, 7, 8)) .. sub(ent, 9, 0x2C) .. swapPairs(sub(ent, 0x2D, 0x40))
    local e = M.parseEntry(ent, 0)
    local data = sub(s, 0x81 + 0x40)
    if e and #data == e.blockCount * M.BLOCK then return { entry = e, data = data } end
  end
  return nil, "not a GameShark / MaxDrive save"
end

-- ---- checksums ----------------------------------------------------------------------------------
-- (sum of BE u16 words, sum of complements) over [o, o + len)
function M.checksum(s, o, len)
  local c1, c2 = 0, 0
  for i = o, o + len - 2, 2 do
    local a, b = byte(s, i + 1, i + 2)
    local w = a * 256 + b
    c1 = c1 + w
    c2 = c2 + (65535 - w)
  end
  c1, c2 = c1 % 65536, c2 % 65536
  if c1 == 0xFFFF then c1 = 0 end
  if c2 == 0xFFFF then c2 = 0 end
  return c1, c2
end

-- ---- raw card image -------------------------------------------------------------------------------
local function dirValid(s, base)
  local c1, c2 = M.checksum(s, base, 0x1FFC)
  return c1 == u16(s, base + 0x1FFC) and c2 == u16(s, base + 0x1FFE)
end
local function batValid(s, base)
  local c1, c2 = M.checksum(s, base + 4, 0x1FFC)
  return c1 == u16(s, base) and c2 == u16(s, base + 2)
end

-- returns card = { bytes, blocks, dirBase, batBase, files = { {slot, entry, data} } } or nil, why
function M.parseCard(s)
  if type(s) ~= "string" or #s < M.SYS_BLOCKS * M.BLOCK or #s % M.BLOCK ~= 0 then
    return nil, "not a memory card image (size)"
  end
  local blocks = #s / M.BLOCK
  local dA, dB = M.BLOCK, 2 * M.BLOCK
  local bA, bB = 3 * M.BLOCK, 4 * M.BLOCK
  local vdA, vdB = dirValid(s, dA), dirValid(s, dB)
  local vbA, vbB = batValid(s, bA), batValid(s, bB)
  if not (vdA or vdB) or not (vbA or vbB) then return nil, "not a memory card image (bad directory checksums)" end
  local dirBase
  if vdA and vdB then dirBase = (u16(s, dB + 0x1FFA) > u16(s, dA + 0x1FFA)) and dB or dA else dirBase = vdA and dA or dB end
  local batBase
  if vbA and vbB then batBase = (u16(s, bB + 4) > u16(s, bA + 4)) and bB or bA else batBase = vbA and bA or bB end
  local card = { bytes = s, blocks = blocks, dirBase = dirBase, batBase = batBase, files = {} }
  for slot = 0, 126 do
    local e = M.parseEntry(s, dirBase + slot * M.DENTRY)
    if e and not e.empty and e.blockCount > 0 then
      local chain, b, guard = {}, e.firstBlock, 0
      while b >= M.SYS_BLOCKS and b < blocks and #chain < e.blockCount and guard < blocks do
        chain[#chain + 1] = b
        b = u16(s, batBase + 0x0A + (b - M.SYS_BLOCKS) * 2)
        guard = guard + 1
      end
      if #chain == e.blockCount then
        local parts = {}
        for i, blk in ipairs(chain) do parts[i] = sub(s, blk * M.BLOCK + 1, (blk + 1) * M.BLOCK) end
        card.files[#card.files + 1] = { slot = slot, entry = e, data = table.concat(parts), chain = chain }
      end
    end
  end
  return card
end

-- the card's files whose game code starts with `prefix` (e.g. "GXX", "GC6")
function M.findFiles(card, prefix)
  local out = {}
  for _, f in ipairs(card.files) do
    if prefix == nil or f.entry.gamecode:sub(1, #prefix) == prefix then out[#out + 1] = f end
  end
  return out
end

-- Write `data` (whole blocks) under `entry` into the card: replaces the file with the same
-- game code + maker + file name (in place when it has the same block count), else allocates
-- free blocks. Both directory and table copies are rewritten with a higher update counter.
-- Returns the new card bytes or nil, why.
function M.writeFile(cardBytes, entry, data)
  local card, why = M.parseCard(cardBytes)
  if not card then return nil, why end
  assert(#data % M.BLOCK == 0)
  local need = #data / M.BLOCK
  local s = cardBytes
  local dir = sub(s, card.dirBase + 1, card.dirBase + M.BLOCK)
  local bat = sub(s, card.batBase + 1, card.batBase + M.BLOCK)
  local blocks = card.blocks
  local function batGet(b) return u16(bat, 0x0A + (b - M.SYS_BLOCKS) * 2) end
  local function batSet(b, v) bat = put(bat, 0x0A + (b - M.SYS_BLOCKS) * 2, p16(v)) end
  -- find an existing file / free slot
  local oldSlot, oldChain
  for _, f in ipairs(card.files) do
    if f.entry.gamecode == entry.gamecode and f.entry.maker == entry.maker and f.entry.filename == entry.filename then
      oldSlot, oldChain = f.slot, f.chain
    end
  end
  local chain
  if oldChain and #oldChain == need then
    chain = oldChain
  else
    if oldChain then for _, b in ipairs(oldChain) do batSet(b, 0) end end
    chain = {}
    for b = M.SYS_BLOCKS, blocks - 1 do
      if #chain == need then break end
      if batGet(b) == 0 then chain[#chain + 1] = b end
    end
    if #chain < need then return nil, ("the card has no room: %d free blocks, the save needs %d"):format(#chain, need) end
    for i, b in ipairs(chain) do batSet(b, chain[i + 1] or 0xFFFF) end
  end
  local slot = oldSlot
  if not slot then
    for i = 0, 126 do
      local e = M.parseEntry(dir, i * M.DENTRY)
      if e.empty then slot = i; break end
    end
    if not slot then return nil, "the card's directory is full" end
  end
  local e = {}
  for k, v in pairs(entry) do e[k] = v end
  e.firstBlock, e.blockCount = chain[1], need
  dir = put(dir, slot * M.DENTRY, M.packEntry(e))
  -- free count / last allocated
  local free = 0
  for b = M.SYS_BLOCKS, blocks - 1 do if batGet(b) == 0 then free = free + 1 end end
  bat = put(bat, 6, p16(free))
  local last = u16(bat, 8)
  for _, b in ipairs(chain) do if b > last then last = b end end
  bat = put(bat, 8, p16(last))
  -- counters + checksums
  local dcount = (math.max(u16(s, M.BLOCK + 0x1FFA), u16(s, 2 * M.BLOCK + 0x1FFA)) + 1) % 65536
  dir = put(dir, 0x1FFA, p16(dcount))
  local c1, c2 = M.checksum(dir, 0, 0x1FFC)
  dir = put(dir, 0x1FFC, p16(c1) .. p16(c2))
  local bcount = (math.max(u16(s, 3 * M.BLOCK + 4), u16(s, 4 * M.BLOCK + 4)) + 1) % 65536
  bat = put(bat, 4, p16(bcount))
  c1, c2 = M.checksum(bat, 4, 0x1FFC)
  bat = put(bat, 0, p16(c1) .. p16(c2))
  -- assemble
  local parts = { sub(s, 1, M.BLOCK), dir, dir, bat, bat }
  local byBlock = {}
  for i, b in ipairs(chain) do byBlock[b] = sub(data, (i - 1) * M.BLOCK + 1, i * M.BLOCK) end
  for b = M.SYS_BLOCKS, blocks - 1 do
    parts[#parts + 1] = byBlock[b] or sub(s, b * M.BLOCK + 1, (b + 1) * M.BLOCK)
  end
  return table.concat(parts)
end

-- a blank formatted card (tests; a real card keeps its own serial/format time)
function M.blankCard(blocks)
  blocks = blocks or 64
  local hdr = string.rep("\0", 0x20) .. p16(0) .. p16(floor(blocks / 16)) .. p16(0)
  hdr = hdr .. string.rep("\255", 0x1FC - #hdr)
  local c1, c2 = M.checksum(hdr, 0, 0x1FC)
  hdr = hdr .. p16(c1) .. p16(c2)
  hdr = hdr .. string.rep("\255", M.BLOCK - #hdr)
  local dir = string.rep("\255", 0x1FFA) .. p16(0)
  local d1, d2 = M.checksum(dir, 0, 0x1FFC)
  dir = dir .. p16(d1) .. p16(d2)
  local bat = "\0\0\0\0" .. p16(0) .. p16(blocks - M.SYS_BLOCKS) .. p16(M.SYS_BLOCKS - 1)
  bat = bat .. string.rep("\0", M.BLOCK - #bat)
  local b1, b2 = M.checksum(bat, 4, 0x1FFC)
  bat = p16(b1) .. p16(b2) .. sub(bat, 5)
  return hdr .. dir .. dir .. bat .. bat .. string.rep("\0", (blocks - M.SYS_BLOCKS) * M.BLOCK)
end

-- Any container -> list of { entry, data, source } (a .gci gives one; a card all its files)
function M.readAny(s)
  local g = M.parseGci(s)
  if g then g.source = "gci"; return { g } end
  local c = M.parseCard(s)
  if c then
    local out = {}
    for _, f in ipairs(c.files) do out[#out + 1] = { entry = f.entry, data = f.data, source = "card", slot = f.slot } end
    return out, c
  end
  local x = M.parseGcs(s)
  if x then x.source = "gcs"; return { x } end
  return nil, "not a GameCube save (expected a .gci, a memory card image .raw/.mcr, or a .gcs/.sav)"
end

return M
