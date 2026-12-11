-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- WHICH DISC IS THIS: the quick answer and the exact one.
--
--   * quick(disc)  -- the header (game id, disc number, version) plus the
--     SHA-1 of the FST. Instant; enough for the launcher to recognise a disc
--     and to key the cache. Every rip of the same retail disc, scrubbed or
--     not, has the same FST.
--   * redumpSha1(disc, progress) -- the SHA-1 of the full plain 1.4 GB image
--     as Redump lists it. A scrubbed CISO has zeros where the retail disc has
--     junk padding; those blocks are regenerated with GcJunk while hashing,
--     so a scrubbed rip of the retail disc hashes to the Redump value. Takes
--     a while (streams the whole disc) -- an optional "verify" step, never on
--     the launcher's hot path.

local Sha1 = require("src.colosseum.Sha1Stream")
local Junk = require("src.colosseum.GcJunk")

local Identity = {}

function Identity.quick(disc)
  local h = disc.header
  return {
    gameId = h.gameId, gameCode = h.gameCode, discNumber = h.discNumber,
    version = h.version, name = h.name,
    fstSha1 = Sha1.hash(disc.fstRaw),
    fileCount = #disc.files,
  }
end

-- progress(fraction, label) is called every chunk; return false from it to
-- cancel (the function then returns nil, "cancelled"). maxChunks caps the
-- loop (harnesses); nil = whole disc.
function Identity.redumpSha1(disc, progress, maxChunks)
  local img = disc.img
  local total = img.size
  local chunk = img.blockSize or 0x200000
  local ranges = img.kind == "ciso" and disc:junkRanges() or {}
  local id4, dn = disc.header.gameCode, disc.header.discNumber
  local h = Sha1.new()
  local off, n = 0, 0
  local cap = maxChunks or math.huge
  while off < total do
    n = n + 1
    if n > cap then return nil, "gave up after " .. cap .. " chunks" end
    local len = math.min(chunk, total - off)
    local data = img:read(off, len)
    -- only blocks the scrubber dropped need their junk back
    if not img:isStored(off) then
      for _, r in ipairs(ranges) do
        local s, e = math.max(off, r[1]), math.min(off + len, r[2])
        if s < e then
          data = data:sub(1, s - off) .. Junk.bytes(id4, dn, s, e - s) .. data:sub(e - off + 1)
        end
      end
    end
    h:update(data)
    off = off + len
    if progress and progress(off / total, "hashing disc") == false then return nil, "cancelled" end
  end
  return h:hex()
end

return Identity
