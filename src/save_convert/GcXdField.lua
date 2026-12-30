-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE SAVE'S FIELD SNAPSHOT (-- xdnpc1). No game data here; no love.* at load.
--
-- FROM DOLPHIN (XD-NPCS-1, kit scratch_claude/xd/npc1 NOTES CKPT 1-2): an XD save's sub-block 15 (decrypted slot, the
-- sub-block table at 0x40, each + 0xA8; RAM 0x8048A2C0 after CONTINUE) is a snapshot of the field the player saved in:
-- a header ('ANSW', ..., u16 room id at +0x18) and chunks; the 'FLOR' chunk holds the field characters as they stood
-- (0x62-byte records: group u32 = the room's GIRI group, id u32 = the REL row, position, ...). CONTINUE restores the room's
-- characters FROM those records (a record's x edited in the save moved that character in Dolphin's RAM) and does not
-- check the header's room or magic. With the 'FLOR' tag cleared the game builds the room's characters from the room
-- REL instead (Dolphin: D7_out group 0x8DC rows 0 / 1 at (359.3, -23.8) / (430.5, -31.3), the port's two NPCs).
-- So a card exported over a base save from another room (or another story point) showed the BASE save's characters
-- (M5_labo_2F's nine, at their saved spots) in every room - the "missing NPCs" the Dolphin ladder sheets suggested.
-- Export rule: clear the 'FLOR' tag whenever the port writes the room (the game then places the room's REL rows and
-- runs the room's setup with the exported story flags, as the port does at a room load).

local M = {}

M.SUB = 15 -- the snapshot sub-block
M.TAG = { 0x46, 0x4C, 0x4F, 0x52 } -- 'FLOR'
M.ROOM = 0x18 -- u16 room id in the snapshot header
M.SCAN = 0xC000 -- bytes searched for the chunk when the table gives no length

-- (pure) where the 'FLOR' tag starts (0-based byte offset into t, a 1-based byte array), or nil.
-- off / len = GcSaveCrypto.xdSubOffsets(t)
function M.findFlor(t, off, len)
  local base = off and off[M.SUB] and off[M.SUB] + 0xA8
  if not base then return nil end
  local n = (len and len[M.SUB] and len[M.SUB] > 0) and len[M.SUB] or M.SCAN
  local last = math.min(#t - 4, base + n)
  local a, b, c, d = M.TAG[1], M.TAG[2], M.TAG[3], M.TAG[4]
  for i = base, last do
    if t[i + 1] == a and t[i + 2] == b and t[i + 3] == c and t[i + 4] == d then return i end
  end
  return nil
end

-- (pure) the snapshot header's room id (u16), or nil
function M.room(t, off)
  local base = off and off[M.SUB] and off[M.SUB] + 0xA8
  if not base or not t[base + M.ROOM + 2] then return nil end
  return t[base + M.ROOM + 1] * 256 + t[base + M.ROOM + 2]
end

-- clear the 'FLOR' tag in place (the game then builds the room's characters from its REL); true when cleared
function M.dropFlor(t, off, len)
  local i = M.findFlor(t, off, len)
  if not i then return false end
  for k = 1, 4 do t[i + k] = 0 end
  return true
end

-- gcsave11: THE 'FLOR' BLOB IS THE FIELD TASKS' SNAPSHOT, and the camera's rows hang on it. start.dol 0x80128000 (CONTINUE)
-- checks the magic 'FLOR', reads u32 total, then entries { u32 task id, u32 size incl. these 8, data } and hands each to the
-- task whose id callback (+0x28) matches, through its loader (+0x20, mode 3). A real save holds three: 0x13 = the field
-- characters (0x8029F36C; the NPC records), 0x14 = 0x80118324's 'AA55' block, 0x15 = the field camera (0x80123360). At
-- CONTINUE (mode 3) the characters' room start (0x802983E0) still builds the room's REL rows, but the camera's (0x80123308)
-- runs only in modes 0 / 1: its rows ([r13-0x4D1C] count, [r13-0x4D18] rows) come ONLY from its loader 0x80123494, which
-- takes the room's own rows (0x80122E0C) when the entry is there. So a card with the whole 'FLOR' dropped (xdnpc1) continued
-- with 0 camera rows (Dolphin, XD-NATIVES-12: camera stuck at A50 B20 C0 fov50 in M6_out) while a real save's CONTINUE has
-- them (the user's lab card: 4 rows; kept-snapshot keep990 in D7_out: D7_out's 4 rows).
-- The camera entry (writer 0x801235D8): u16 0x3C7, u8 0, u8 x3 = on [r13-0x4D14], placed [-0x4D12], [-0x4D10], u16 zone
-- [-0x4D0E], 11 floats = B start / now, A start / now, C start / now, fov start / now, ease, [-0x4CF0], [-0x7A90].
-- Export rule: rebuild 'FLOR' with ONLY the camera entry in the room-start state (0x801236FC: on 1, placed 0, zone 0):
-- the characters come from the room's REL as before, and the loader's first update (0x801237C4 with placed = 0) snaps the
-- camera to the room's rows at the player, as a real room entry does.
M.KEEP_CAMERA = true -- gcsave11: false = the old full drop
M.ANSW = { 0x41, 0x4E, 0x53, 0x57 } -- gcsave11: sub-block 15's own magic; +0x08 u32 = bytes before 'FLOR' (from +0x20)
M.CAM_TASK, M.CAM_TAG, M.CAM_SIZE = 0x15, 0x3C7, 0x3C -- gcsave11
local function put32(t, o, v) t[o + 1] = math.floor(v / 16777216) % 256; t[o + 2] = math.floor(v / 65536) % 256; t[o + 3] = math.floor(v / 256) % 256; t[o + 4] = v % 256 end -- gcsave11
local function get32(t, o) return ((t[o + 1] * 256 + t[o + 2]) * 256 + t[o + 3]) * 256 + t[o + 4] end -- gcsave11

-- (pure) where the blob starts even when an older export zeroed its tag: the 'FLOR' tag, else 'ANSW' header +0x20 + u32 +8 -- gcsave11
function M.florAt(t, off, len)
  local i = M.findFlor(t, off, len)
  if i then return i end
  local base = off and off[M.SUB] and off[M.SUB] + 0xA8
  if not (base and t[base + 0x10]) then return nil end
  for k = 1, 4 do if t[base + k] ~= M.ANSW[k] then return nil end end
  local at = base + 0x20 + get32(t, base + 8)
  local n = (len and len[M.SUB] and len[M.SUB] > 0) and len[M.SUB] or M.SCAN
  if at + M.CAM_SIZE + 8 > base + n or at + M.CAM_SIZE + 8 > #t then return nil end
  return at
end

-- rebuild the blob in place with only the camera entry (room-start state); true when written -- gcsave11
function M.cameraFlor(t, off, len)
  local i = M.florAt(t, off, len)
  if not i then return false end
  local old = get32(t, i + 4) -- (an older export zeroed only the tag: its total is still there)
  local total = 8 + M.CAM_SIZE
  if old < total or old > 0x4000 or i + old > #t then old = total end
  for k = 1, old do t[i + k] = 0 end -- the old tasks' data goes
  for k = 1, 4 do t[i + k] = M.TAG[k] end
  put32(t, i + 4, total)
  put32(t, i + 8, M.CAM_TASK); put32(t, i + 12, M.CAM_SIZE)
  local o = i + 16
  t[o + 1], t[o + 2] = math.floor(M.CAM_TAG / 256), M.CAM_TAG % 256
  t[o + 3] = 0 -- the entry's version byte (the loader wants 0)
  t[o + 4], t[o + 5], t[o + 6] = 1, 0, 0 -- on, not placed, [-0x4D10] 0
  t[o + 7], t[o + 8] = 0, 0 -- zone 0
  -- B, B, A, A, C, C, fov, fov, ease, [-0x4CF0], [-0x7A90]: replaced by the first update (placed = 0); sane values kept
  local f = { 50, 50, 150, 150, 0, 0, 30, 30, 0, 0, 0 }
  for k, v in ipairs(f) do M._putf(t, o + 8 + (k - 1) * 4, v) end -- (putf is declared below)
  return true
end

-- THE CONTINUE SPOT: sub-block 1 (trainer) +0x93C = x, y, z (big-endian floats). Dolphin: a card with the 'FLOR' tag
-- cleared and +0x93C = (470, 0, -3) continued with the player at (470, 0, -3) in D7_out (s990spot); the ladder cards'
-- (44, 2, 16) there (and in the snapshot's player record) is the base save's spot in M5_labo_2F.
M.SPOT_SUB, M.SPOT = 1, 0x93C

local function getf(t, o)
  local b1, b2, b3, b4 = t[o + 1], t[o + 2], t[o + 3], t[o + 4]
  if not b4 then return nil end
  local sign = b1 >= 128 and -1 or 1
  local ex = (b1 % 128) * 2 + math.floor(b2 / 128)
  local mant = ((b2 % 128) * 256 + b3) * 256 + b4
  if ex == 0 then return sign * mant * 2 ^ -149 end
  if ex == 255 then return nil end -- inf / nan: no spot
  return sign * (1 + mant / 0x800000) * 2 ^ (ex - 127)
end

local function putf(t, o, v)
  local b1, b2, b3, b4 = 0, 0, 0, 0
  if v ~= 0 then
    local s = v < 0 and 128 or 0
    local m, e = math.frexp(math.abs(v)) -- v = m * 2^e, 0.5 <= m < 1
    local ex = e + 126
    if ex <= 0 then ex, m = 0, math.abs(v) * 2 ^ 126 / 2 else m = m * 2 - 1 end -- (no denormals expected; kept sane)
    local mant = math.floor(m * 0x800000 + 0.5)
    if mant >= 0x800000 then mant, ex = 0, ex + 1 end
    b1 = s + math.floor(ex / 2)
    b2 = (ex % 2) * 128 + math.floor(mant / 65536)
    b3, b4 = math.floor(mant / 256) % 256, mant % 256
  end
  t[o + 1], t[o + 2], t[o + 3], t[o + 4] = b1, b2, b3, b4
end
M._getf, M._putf = getf, putf

-- (pure) the save's CONTINUE spot { x, y, z } or nil
function M.readSpot(t, off)
  local base = off and off[M.SPOT_SUB] and off[M.SPOT_SUB] + 0xA8 + M.SPOT
  if not base then return nil end
  local x, y, z = getf(t, base), getf(t, base + 4), getf(t, base + 8)
  if not (x and y and z) or math.abs(x) > 1e5 or math.abs(y) > 1e5 or math.abs(z) > 1e5 then return nil end
  if x == 0 and y == 0 and z == 0 then return nil end -- a blank block (never written): no spot
  return { x = x, y = y, z = z }
end

-- write the CONTINUE spot in place; true when written
function M.writeSpot(t, off, spot)
  local base = off and off[M.SPOT_SUB] and off[M.SPOT_SUB] + 0xA8 + M.SPOT
  if not (base and type(spot) == "table" and tonumber(spot.x) and tonumber(spot.z)) then return false end
  putf(t, base, tonumber(spot.x)); putf(t, base + 4, tonumber(spot.y) or 0); putf(t, base + 8, tonumber(spot.z))
  return true
end

-- gcsave5: THE CONTINUE FACING: sub-block 1 +0x93A, s16 whole degrees. start.dol 0x80152E2C stores it at a save as
-- fctiwz(player angle (rad) * 57.29578) (truncated), next to the spot; 0x80152E08 hands both back at CONTINUE.
-- Dolphin: a card with +0x93A = -65 continued with the player's rotation (character +0x40) = -1.1345 rad. The game's
-- degrees are the port's facing degrees (REL rows: port f 270 / 90 / 180 = RAM -90 / 90 / 180 degrees).
M.FACE = 0x93A -- gcsave5

-- (pure) the save's CONTINUE facing in degrees (-180..180), or nil when the spot is blank -- gcsave5
function M.readFacing(t, off)
  local base = off and off[M.SPOT_SUB] and off[M.SPOT_SUB] + 0xA8 + M.FACE
  if not (base and t[base + 2]) then return nil end
  if not M.readSpot(t, off) then return nil end
  local v = t[base + 1] * 256 + t[base + 2]
  if v >= 0x8000 then v = v - 0x10000 end
  return v
end

-- gcsave5: THE PLAYER'S RECORD IN A KEPT SNAPSHOT. With the 'FLOR' chunk present CONTINUE puts the player where the
-- snapshot's player record says (FLOR +0x8A and +0x96 = x, y, z twice, +0xA2 = angle in radians; real lab saves:
-- 44, 2, 16 / -1.150 = sub-block 1's spot and -65 degrees), so a spot written only to +0x93C came back as the old one.
-- Written only when the record holds the save's old spot (so an unknown layout is never touched).
M.FLOR_POS1, M.FLOR_POS2, M.FLOR_ROT = 0x8A, 0x96, 0xA2
function M.writeFlorPlayer(t, off, len, old, spot, deg)
  local i = M.findFlor(t, off, len)
  if not (i and type(old) == "table" and type(spot) == "table" and tonumber(spot.x) and tonumber(spot.z)) then return false end
  local function near(o) local x, y, z = getf(t, i + o), getf(t, i + o + 4), getf(t, i + o + 8)
    return x and y and z and math.abs(x - old.x) < 0.01 and math.abs(y - old.y) < 0.01 and math.abs(z - old.z) < 0.01 end
  if not (near(M.FLOR_POS1) and near(M.FLOR_POS2)) then return false end
  for _, o in ipairs({ M.FLOR_POS1, M.FLOR_POS2 }) do
    putf(t, i + o, tonumber(spot.x)); putf(t, i + o + 4, tonumber(spot.y) or 0); putf(t, i + o + 8, tonumber(spot.z))
  end
  if tonumber(deg) then putf(t, i + M.FLOR_ROT, math.rad(((tonumber(deg) + 180) % 360) - 180)) end
  return true
end

-- gcsave6: THE SNAG MACHINE = sub-block 1 +0x959 (the player record's "outfit" byte; setter start.dol 0x80152A50).
-- Battle ITEM > BALL (0x800A4C40) snags only when the battle's copy of the record has +0x959 == 2 (or the battle kind is
-- 12 / 13), else msg 20480 "It's no good! You need the SNAG MACHINE"; the room load picks Michael's model from it too
-- (0 rinto_0000, 1 rinto_2000, 2 rinto_1000 = the machine on his arm). Scripts set it with native 43.65 (value, update):
-- M5_labo_1F snatch_give 2 (story 80, before kidnap sets 90), D3_ship_bridge recovery_rinto 1 with story 750 (Team
-- Snagem took it), S2_building_2F_2 snatch_put 2 with story 800 (common24 flagshop = debug). No story flag holds it,
-- so cards exported over an early base (0) had no Snag Machine. Dolphin (kit gc/gcsave6): the exported story-90 battle
-- 224 state with the battle copy's +0x959 poked to 2 threw a SNAG BALL; unpoked it showed msg 20480.
-- +0x958 (0x80153138 / 0x80153140, set with the partner's model 0x16C80400; only the menu / card read it) is written 0.
M.SNAG, M.PARTNER958 = 0x959, 0x958 -- gcsave6
function M.snagForStory(story) -- gcsave6: (pure) +0x959 for a story value (964), nil when unknown
  story = tonumber(story)
  if not story then return nil end
  if story >= 800 then return 2 elseif story >= 750 then return 1 elseif story >= 90 then return 2 end
  return 0
end
function M.readSnag(t, off) -- gcsave6: (pure) the base save's +0x959, or nil
  local base = off and off[M.SPOT_SUB] and off[M.SPOT_SUB] + 0xA8
  return base and t[base + M.SNAG + 1] or nil
end
-- xdmich1: (pure) a card's +0x959 the port keeps (XdState.snag), or nil = derive from the story. A real save can't
-- hold 0 at story >= 90 (snatch_give sets 2 at story 80 before the kidnap sets 90): such a byte came from a port export
-- made before gcsave6 (they all wrote the base's 0), so it is ignored.
function M.snagFromCard(v, story)
  v, story = tonumber(v), tonumber(story) or 0
  if not (v == 0 or v == 1 or v == 2) then return nil end
  if v == 0 and story >= 90 then return nil end
  return v
end
function M.writePlayerState(t, off, story, snag) -- gcsave6: +0x958 = 0, +0x959 from the story; true when written; xdmich1: + the port's own byte (snag) when known
  local base = off and off[M.SPOT_SUB] and off[M.SPOT_SUB] + 0xA8
  local v = M.snagForStory(story)
  if tonumber(snag) == 0 or tonumber(snag) == 1 or tonumber(snag) == 2 then v = tonumber(snag) end -- xdmich1
  if not (base and v and t[base + M.SNAG + 1]) then return false end
  t[base + M.PARTNER958 + 1] = 0
  t[base + M.SNAG + 1] = v
  return true
end

-- write the CONTINUE facing (port degrees, any range) in place; true when written -- gcsave5
function M.writeFacing(t, off, deg)
  local base = off and off[M.SPOT_SUB] and off[M.SPOT_SUB] + 0xA8 + M.FACE
  deg = tonumber(deg)
  if not (base and deg and deg == deg and math.abs(deg) < 1e6) then return false end
  deg = (deg + 180) % 360 - 180 -- the game's range
  local v = deg < 0 and -math.floor(-deg) or math.floor(deg) -- truncated toward 0, as fctiwz
  if v < 0 then v = v + 0x10000 end
  t[base + 1], t[base + 2] = math.floor(v / 256), v % 256
  return true
end

return M
