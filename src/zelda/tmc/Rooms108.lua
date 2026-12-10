-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- Round 108: the rest of round 107's room-code scan (r107/covscan.py: every room's sub_unk3 / sub_StateChange in the
-- player's ROM, the entity-list literals no port names).  Each function read in zeldaret/tmc src/roomInit.c and
-- checked against its Thumb code in the USA ROM (flag ids, list addresses, branches).  Only addresses, flag ids and
-- tile positions are here; every list and table is read from the importer's entity region (entities.bin covers
-- $080D4000 .. $08100000: the lists, the Inn's tile-entity tables, Simon's Simulation's tables).
--
-- CARTRIDGE BEHAVIOUR (USA):
--   $21:05 / $21:06 / $21:07 the Inn's rooms (InnWestRoom / InnMiddleRoom / InnEastRoom):
--     sub_unk3: local YADO_CHECKIN ($91) -> index = Random() % 3 (the middle room: Random() & 1) and the room's chest
--     flag (local 1 / 2 / 3: BILL05 / 06 / 07_YADO1F_*_T0) cleared, else index 0 and the flag set; room property 3
--     (the tile entities) = gUnk_080D6A74 / 080D6B18 / 080D6BB8[index]: the chest's SMALL_CHEST entry (a Kinstone
--     piece of a random kind each stay).
--     sub_StateChange: YADO_CHECKIN -> cleared, SetFade(FADE_IN_OUT | FADE_INSTANT, 256), Link at the room's origin +
--     ($50 / $50 / $60, $38), sub_080751E8(1, 2, script_PlayerSleepingInn ($08010A5C)): asleep in the bed (Bed104).
--   $23:04 Simon: global MAROYA_WAKEUP ($50, set by sub_0806C280 on the way back from the Simulation) ->
--     sub_080751E8(1, 2, script_PlayerWakingUpAtSimons ($08011C50)) after Rooms107's list; script_Simon waits for
--     its sync flag 4 (the wake script's last command) before he talks (without the bed he never did).
--   $44:00 SimonsSimulation_Main: sub_unk3 ClearLocalFlag(1); sub_StateChange: k = 0 / 1 (LV4_CLEAR $05) / 2
--     (LV5_CLEAR $06) / 3 (GAMECLEAR $55); r = Random(); i = gUnk_080F0D58[k][r &
--     $1F]; LoadRoomEntityList(gUnk_080F0CB8[i & $F]) (the fight managers); j = gUnk_080F0E08[i >> 4][(r >> 8) & $1F];
--     not local $C6 -> set it, j = $E (the first prize); LoadSmallChestTile2(&gUnk_080F0E1C[j]) (8 bytes each);
--     SONG_STOP_BGM.  Without it the orchestrator (script_CutsceneOrchestratorSimonsSimulation) waited for room flag
--     $64 forever: Link stood frozen in the Simulation.
--   $22:08 Percy: the gUnk_additional_9 branch also LoadRoomTileEntities(gUnk_080F2860): a DARKNESS tile entity
--     (level $80); Objects39's darkness set-up runs again with it.
--   $25:05 Grimblade's dojo: local 3 -> UnDarkRoom() (gArea.lightType 0) before Rooms107's two tiles.
--   $2D:12 the Minish hole under Rem's shop: last, LoadRoomEntityList(gUnk_080DBB90): CUTSCENE_ORCHESTRATOR
--     script_CutsceneOrchestratorRem (until local $62 the camera follows a point kept at y >= origin + $A8).
--   $11:04 MinishPaths_MayorsCabin: Link's y - origin_y > $40 -> gUnk_080D6138 (five Pestos); sub_080575C8($20)
--     is PathBg37's.
--   $1A:00 VeilFallsTop_Main: sub_unk3: KINSTONE_E ($0E) not fused -> room property 0 = gUnk_080F9BF8 (in place of
--     the room's list 0).
--   $80:00 HyruleCastle_0: not LV2_CLEAR ($03) -> gUnk_080D7328 (a LOCKED_DOOR); CASTLE_BGM ($64) -> queued BGM $1B
--     (BGM_HYRULE_CASTLE_NOINTRO), else ENDING -> the playing BGM kept.
--   $80:01 HyruleCastle_1: not ENDING: not LV2_CLEAR -> gUnk_080D73B0 (two LOCKED_DOORs); not LV1_CLEAR ($02) and
--     TABIDACHI ($15) -> gUnk_080D73E0 (two guards); CASTLE_BGM -> the playing BGM kept.  (ENDING: Ending.lua.)
--   $80:03 HyruleCastle_3: local SOUGEN_08_TORITSUKI ($9C) -> room property 8 (three LOCKED_DOORs).
-- Checked and already ported elsewhere (the scan names their computed / property lists): $02:00 (Area_HyruleTown
--   [progress]: only Room_HyruleTown_8's sub_unk1 differs, RoomCode.lua), $0B:00 (Gate101), $21:03 / $2D:10 / $22:06
--   (Story54: properties 8 / 9 / 10 / 12), $49:00 (RoomCode), $70:00 (BossGyorg), $21:01 / $23:06 (Rooms107).
-- SIMPLIFIED / NOT PORTED: SchoolWest's SetWorldMapPos(2, 0, $2C8, $A8) (no port field: the map menu places Link by
--   his room); VeilFallsTop's LoadStaticBackground(2) / sub_0806D0B0(0).  DeepwoodShrineBoss's first-entry aux
--   cutscene (MenuFadeIn(5, 0): CHUCHU_BOSS_CUTSCENE in the Minish Woods) is Chuchu108.lua.
local bit = require("bit")
local band, rshift = bit.band, bit.rshift

local M = {}

M.YADO_CHECKIN = 0x91
M.INN = {
  [0x05] = { table = 0x080D6A74, n = 3, flag = 1, x = 0x50 },
  [0x06] = { table = 0x080D6B18, n = 2, flag = 2, x = 0x50, mask = true },
  [0x07] = { table = 0x080D6BB8, n = 3, flag = 3, x = 0x60 },
}
M.SCRIPT_INN, M.SCRIPT_SIMON = 0x08010A5C, 0x08011C50
M.MAROYA_WAKEUP = 0x50
M.SIM = { D58 = 0x080F0D58, CB8 = 0x080F0CB8, E08 = 0x080F0E08, E1C = 0x080F0E1C, FIRST = 0xC6, CHEST_FLAG = 1 }
M.G = { LV1_CLEAR = 0x02, LV2_CLEAR = 0x03, LV4_CLEAR = 0x05, LV5_CLEAR = 0x06, TABIDACHI = 0x15, ENDING = 0x51,
        CASTLE_BGM = 0x64 }
M.BGM_CASTLE_NOINTRO = 0x1B
M.LISTS = { REM = 0x080DBB90, PESTOS = 0x080D6138, VEIL = 0x080F9BF8, CASTLE0 = 0x080D7328, CASTLE1 = 0x080D73B0,
            CASTLE1_GUARDS = 0x080D73E0, PERCY_DARK = 0x080F2860 }
M.KINSTONE_E, M.KINSTONE_21 = 0x0E, 0x21
M.L = { MHOUSE08_03 = 0x42, MHOUSE08_04 = 0x43, GRIM_3 = 3, SOUGEN_08_TORITSUKI = 0x9C }
M.G.GAMECLEAR = 0x55 -- as sub_StateChange_SimonsSimulation_Main tests it (USA)

local function g(f, i) return f:flag("global", i) end
local function loc(f, i) return f:flag("local", i) end
local function list(f, addr) if addr then f:loadEntityList(addr) end end
local function rand(f) local D = require("src.zelda.tmc.Drops") return D.random(D.rngOf(f)) end
M.rand = rand

-- the importer's entity region (entities.bin): bytes at a cartridge address
local function blob(f)
  local A = f.assets
  local reg = A and A.manifest and A.manifest.entityRegion
  if not reg then return nil end
  A.entityBlob = A.entityBlob or (A.store and A.store:read("entities.bin")) or ""
  return A.entityBlob, reg.base
end
local function u8(f, addr)
  local b, base = blob(f)
  if not b then return nil end
  return b:byte(addr - base + 1)
end
local function u16(f, addr) local a, c = u8(f, addr), u8(f, addr + 1) return a and c and a + 256 * c end
local function u32(f, addr) local a, c = u16(f, addr), u16(f, addr + 2) return a and c and a + 65536 * c end
M.u8, M.u32 = u8, u32

-- one TileEntity (8 bytes) at addr
function M.tileEntityAt(f, addr)
  local ty = u8(f, addr)
  if not ty or ty == 0 then return nil end
  return { type = ty, flag = u8(f, addr + 1), a = u8(f, addr + 2), b = u8(f, addr + 3), pos = u16(f, addr + 4),
           c = u8(f, addr + 6), d = u8(f, addr + 7) }
end
-- a TileEntity list (type 0 ends it)
function M.tileEntities(f, addr)
  local t = {}
  for i = 0, 31 do
    local te = M.tileEntityAt(f, addr + 8 * i)
    if not te then break end
    t[#t + 1] = te
  end
  return t
end

-- the room's tile entities as a new list (the header's list is shared by every load)
local function setTileEntities(f, list) f.room.tileEntities = list end
local function addTileEntities(f, add)
  local t = {}
  for _, te in ipairs(f.room.tileEntities or {}) do t[#t + 1] = te end
  for _, te in ipairs(add) do t[#t + 1] = te end
  f.room.tileEntities = t
end
M.addTileEntities = addTileEntities

local function dropList(f, l)
  local ok, D = pcall(require, "src.zelda.tmc.DHCObjects")
  if ok and D.dropList then D.dropList(f, l) end
end

-- sub_080751E8(1, 2, script) at room (x, y): Bed104 with the type-0 cover
local function sleepIn(f, script, x, y)
  f.fadeLevel, f.fadeTarget = 1, 1 -- SetFade(FADE_IN_OUT | FADE_INSTANT, 256) (PlayerSleep's own too)
  f:startIntro(script, x, y)
end
M.sleepIn = sleepIn

-- ---------------------------------------------------------------- the Inn
function M.innIndex(f, inn)
  if loc(f, M.YADO_CHECKIN) then
    local r = rand(f)
    f:setFlag("local", inn.flag, false)
    if inn.mask then return band(r, 1) end
    return r % inn.n
  end
  f:setFlag("local", inn.flag, true)
  return 0
end
local function inn(f, room)
  local I = M.INN[room]
  local idx = M.innIndex(f, I) -- sub_unk3
  local p = u32(f, I.table + 4 * idx)
  if p then setTileEntities(f, M.tileEntities(f, p)) end
  if loc(f, M.YADO_CHECKIN) then -- sub_StateChange
    f:setFlag("local", M.YADO_CHECKIN, false)
    sleepIn(f, M.SCRIPT_INN, I.x, 0x38)
  end
end

-- ---------------------------------------------------------------- Simon's Simulation
function M.simIndex(f)
  local k = 0
  if g(f, M.G.LV4_CLEAR) then k = 1 end
  if g(f, M.G.LV5_CLEAR) then k = 2 end
  if g(f, M.G.GAMECLEAR) then k = 3 end
  return k
end
function M.simulation(f, r)
  f:setFlag("local", M.SIM.CHEST_FLAG, false) -- sub_unk3
  r = r or rand(f)
  local row = u32(f, M.SIM.D58 + 4 * M.simIndex(f))
  local i = row and u8(f, row + band(r, 0x1F)) or 0
  local lp = u32(f, M.SIM.CB8 + 4 * band(i, 0xF))
  list(f, lp)
  local row2 = u32(f, M.SIM.E08 + 4 * rshift(i, 4))
  local j = row2 and u8(f, row2 + band(rshift(r, 8), 0x1F)) or 0
  if not loc(f, M.SIM.FIRST) then
    f:setFlag("local", M.SIM.FIRST, true)
    j = 0xE
  end
  local te = M.tileEntityAt(f, M.SIM.E1C + 8 * j)
  if te then addTileEntities(f, { te }) end -- LoadSmallChestTile2
  f.queuedBgm = 0 -- SONG_STOP_BGM
  M.last = { i = i, j = j, list = lp, chest = te }
  return i, j, te
end

-- ---------------------------------------------------------------- rooms
local rooms = {}
M.rooms = rooms
local function reg(area, room, fn) rooms[area * 256 + room] = fn end

for room in pairs(M.INN) do reg(0x21, room, function(f) inn(f, room) end) end
reg(0x23, 0x04, function(f)
  if g(f, M.MAROYA_WAKEUP) then sleepIn(f, M.SCRIPT_SIMON, f.player.x, f.player.y) end
end)
reg(0x44, 0x00, function(f) M.simulation(f) end)
reg(0x22, 0x08, function(f)
  if f:kinstoneFused(M.KINSTONE_21) and not loc(f, M.L.MHOUSE08_03) and not loc(f, M.L.MHOUSE08_04) then
    addTileEntities(f, M.tileEntities(f, M.LISTS.PERCY_DARK))
    local ok, O39 = pcall(require, "src.zelda.tmc.Objects39")
    if ok and O39.roomInit then pcall(O39.roomInit, f) end
  end
end)
reg(0x25, 0x05, function(f)
  if loc(f, M.L.GRIM_3) then -- UnDarkRoom
    local l = f._todLight
    if l and l.type ~= 0 then l.type = 0 end
  end
end)
reg(0x2D, 0x12, function(f) list(f, M.LISTS.REM) end)
reg(0x11, 0x04, function(f) if f.player and f.player.y > 0x40 then list(f, M.LISTS.PESTOS) end end)
reg(0x1A, 0x00, function(f)
  if not f:kinstoneFused(M.KINSTONE_E) then
    dropList(f, f.room.entities and f.room.entities[0])
    list(f, M.LISTS.VEIL)
  end
end)
reg(0x80, 0x00, function(f)
  if not g(f, M.G.LV2_CLEAR) then list(f, M.LISTS.CASTLE0) end
  if g(f, M.G.CASTLE_BGM) then f.queuedBgm = M.BGM_CASTLE_NOINTRO end
end)
reg(0x80, 0x01, function(f)
  if g(f, M.G.ENDING) then return end
  if not g(f, M.G.LV2_CLEAR) then list(f, M.LISTS.CASTLE1) end
  if not g(f, M.G.LV1_CLEAR) and g(f, M.G.TABIDACHI) then list(f, M.LISTS.CASTLE1_GUARDS) end
end)
reg(0x80, 0x03, function(f)
  if loc(f, M.L.SOUGEN_08_TORITSUKI) then
    local h = f.room.maps and f.room.maps.header
    list(f, h and h.props and h.props[8])
  end
end)

-- bigGoron.c's small script natives (the Veil Falls top's Biggoron scripts called them; BIG_GORON itself, a BG-drawn
-- multi-part NPC, is not ported): sub_0806D638 / 640 (y -= / += $20, the latter INTERACTION_NONE), sub_0806D650
-- (subAction 2: the hiding Goron's voice timer), sub_0806D658 (subAction = intVariable), sub_0806D660 / 66C (flipY 3 / 2:
-- the OAM priority, round 109; BIG_GORON itself is Biggoron109.lua)
do
  local N = require("src.zelda.tmc.Native").N
  N[0x0806D638] = N[0x0806D638] or function(f, e) e.y = e.y - 0x20 end
  N[0x0806D640] = N[0x0806D640] or function(f, e) e.y = e.y + 0x20; e.interactType = 0 end -- round 109: INTERACTION_NONE only (the box stays interactable; clearing `talkable` made the Biggoron answer once a visit)
  N[0x0806D650] = N[0x0806D650] or function(f, e) e.subAction = 2 end
  N[0x0806D658] = N[0x0806D658] or function(f, e, ctx) e.subAction = ctx and ctx.intVariable or 0 end
  N[0x0806D660] = N[0x0806D660] or function(f, e) e.oamPrio = 3 end -- round 109: spriteOrientation.flipY is the OAM priority (e.flipY drew the sprite upside down)
  N[0x0806D66C] = N[0x0806D66C] or function(f, e) e.oamPrio = 2 end
end

function M.roomInit(f)
  local r = f.room
  if not r or f.isAux107 or (f.save and f.save.aux107) then return end
  local fn = rooms[r.area * 256 + r.room]
  if fn then fn(f) end
end

return M
