-- Round 111: world events 12 / 14 / 17 / 18 / 23 as the cartridge plays them (round 110 left them in Fusion32's plain
-- room view), and sub_08018C58 in Hyrule Town's room code (the port never ran it: the festival's leaning plank stayed
-- in the cucco pen's fence all game).
--
-- CARTRIDGE BEHAVIOUR (zeldaret/tmc src/worldEvent/worldEvent12.c / 14.c / 17.c / 23.c, src/gameData.c
-- gWorldEventFunctions (type 18 runs WorldEvent_17 too), src/kinstone.c sub_08018C58 / sub_08018710,
-- src/roomInit.c sub_StateChange_HyruleTown_0 / sub_0804BF38, src/manager/bombableWallManager.c):
--   * sub_08018C58(pos): SetTileType(TILE_TYPE_608 + i, pos, bottom), SetTileType(TILE_TYPE_609 + i, pos + 1, bottom)
--     for i = 0, 2, 4, one map row apart.  sub_StateChange_HyruleTown_0 runs it at $DB4 whenever global progress != 1.
--   * WorldEvent_12_0: LoadRoomEntityList(gUnk_080FF2C0: HOUSE_DOOR_EXT, GORMAN with script_GormanFirstAppearance,
--     NPC_UNK_4F), progress != 9 -> sub_08018C58($DB4), sub_08055B70(id, 1, 0, 0).  WorldEvent_14_0: the same with
--     gUnk_080FF17C (GHOST_BROTHERS with script_GhostBrotherKinstone, two HOUSE_DOOR_EXTs, NPC_UNK_4F) and spark 0.
--   * WorldEvent_17_0 (types 17 / 18): LoadRoomEntityList(gUnk_080FF108[entity_idx]) (the Goron who blasts the cave
--     open, or the Gorons digging the cave further), sub_08055B70(id, entity_idx ? 3 : 0, 0, 0); field_0xa = local
--     GORON_DOUKUTU_01_T1 ($77, FLAG_BANK_4) and area $2F; WorldEvent_17_1: field_0xa -> TILE_TYPE_116 at (7, 16)
--     (the opened 200-Rupee chest: the aux room reloads the map with it closed), once.
--   * WorldEvent_23_0: sub_0804B0B0(area, room), LoadRoomEntityList(gUnk_080FF298: FOREST_MINISH type2 1 =
--     script_BombMinishKinstone through gUnk_08109D18), spark 0.
--   * Every one of these lists' scripts waits for the spark's room flag $FF and ends with sub_08054968.
--   * sub_08054974 (the event room's load) runs sub_08018710(id): every other fused / unfused Kinstone's state in
--     the room, NOT the event's own one.
--   * The Goron natives: sub_08054EB8 (a BOMBABLE_WALL_MANAGER at the Goron's x, y - 16, layer 1, flag $79 (USA)),
--     sub_08054EFC (SPECIAL_TILE_116 one tile above the Goron, his collision layer 2, FX_BIG_EXPLOSION 16 px up,
--     SFX_ITEM_BOMB_EXPLODE), sub_08054F64 (wait until every sync flag of type2 is set, then clear them and go on),
--     sub_0804BF38 (gUnk_080D8E50[intVariable] = { tiles, x, y, count, shake time, shake magnitude, sfx }:
--     sub_0807BB68(tiles, the tile at x, y, bottom), `count` FX_ROCK_SMALL + FX_WHITE_PUFF (direction 0, speed $100)
--     pairs 16 px apart, InitScreenShake, SoundReq).
-- PORT: the five types run through WorldEvent110's aux room (WorldEvent110.EVENTS, its listOf / init / sparkOf
-- hooks); gUnk_080FF108 and gUnk_080D8E50 (and the tile lists they point to) are read from the imported entity region
-- (entities.bin, $080D4000 .. $08100000) -- nothing new is imported.
local bit = require("bit")
local band = bit.band

local M = {}
M.HOUSE_POS = 0xDB4          -- sub_08018C58's tile ($34, $36)
M.TT_HOUSE = 608             -- TILE_TYPE_608
M.GORON_LISTS = 0x080FF108   -- gUnk_080FF108 (6 entries)
M.DIG = 0x080D8E50           -- gUnk_080D8E50 (sub_0804BF38)
M.FLAG_CHEST, M.FLAG_BANK_4, M.AREA_GORON_CAVE = 0x77, 0x400, 0x2F
M.TT_CHEST_OPEN = 116        -- TILE_TYPE_116
M.SPECIAL_TILE_116 = 0x4074
M.WALL_FLAG = 0x79           -- sub_08054EB8's flag (USA)
M.SPECIAL_FX, M.FX_BIG_EXPLOSION, M.FX_ROCK_SMALL, M.FX_WHITE_PUFF = 0x0F, 0x35, 0x0F, 0x54
M.SFX_ITEM_BOMB_EXPLODE = 0xFD

-- the importer's entity region (entities.bin): little-endian reads at a cartridge address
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
local function s16(v) return v and (v >= 0x8000 and v - 0x10000 or v) end
M.u16, M.u32 = u16, u32

-- sub_08018C58(pos)
function M.houseTiles(f, pos)
  local O = f.objects and f:objects()
  if not O then return end
  pos = pos or M.HOUSE_POS
  for i = 0, 4, 2 do
    O:setTileType(1, pos % 64, math.floor(pos / 64) % 64, M.TT_HOUSE + i)
    O:setTileType(1, (pos + 1) % 64, math.floor((pos + 1) / 64) % 64, M.TT_HOUSE + 1 + i)
    pos = pos + 0x40
  end
end

-- sub_0807BB68(rows, base, layer): { s16 type, s16 offset } until type -1
function M.patchRows(f, addr, base, layer)
  local O = f:objects()
  local n = 0
  for i = 0, 255 do
    local t = s16(u16(f, addr + 4 * i))
    if t == nil or t == -1 then break end
    local p = base + s16(u16(f, addr + 4 * i + 2))
    O:setTileType(layer, p % 64, math.floor(p / 64) % 64, band(t, 0xFFFF))
    n = n + 1
  end
  return n
end

-- gUnk_080D8E50[i]
function M.digRow(f, i)
  local a = M.DIG + 16 * i
  local p = u32(f, a)
  if not p then return nil end
  return { tiles = p, x = u16(f, a + 4), y = u16(f, a + 6), count = u16(f, a + 8), shakeTime = u16(f, a + 10),
           shakeMag = u16(f, a + 12), sfx = u16(f, a + 14) }
end

-- ------------------------------------------------------------------ the events (WorldEvent110.EVENTS)
local function progress(f) return (f.save and f.save.progress) or 1 end
local function houseInit(aux) if progress(aux) ~= 9 then M.houseTiles(aux, M.HOUSE_POS) end end

local goron = {
  listOf = function(aux, c) return u32(aux, M.GORON_LISTS + 4 * (c.we.entity or 0)) end,
  sparkOf = function(c) return (c.we.entity or 0) ~= 0 and 3 or 0 end,
  init = function(aux, c)
    -- WorldEvent_17_0's field_0xa
    c.chest111 = aux:flag("bank", M.FLAG_CHEST, M.FLAG_BANK_4) and c.we.area == M.AREA_GORON_CAVE or false
  end,
}
M.EVENTS = {
  [12] = { list = 0x080FF2C0, spark = 1, init = houseInit },
  [14] = { list = 0x080FF17C, spark = 0, init = houseInit },
  [17] = goron,
  [18] = goron,
  [23] = { prop1 = true, list = 0x080FF298, spark = 0 },
}
do
  local W = require("src.zelda.tmc.WorldEvent110")
  for t, cfg in pairs(M.EVENTS) do W.EVENTS[t] = cfg end
  -- sub_08018710 skips the event's own world event: the aux room's Kinstone pass is run with it unfused (none of
  -- these types changes the room while unfused)
  if not W._start111 then
    W._start111 = W.start
    W.start = function(f, id, ev, we, weId)
      M.current = weId
      local ok, r = pcall(W._start111, f, id, ev, we, weId)
      M.current = nil
      if not ok then error(r, 0) end
      return r
    end
  end
  local K = require("src.zelda.tmc.Kinstone")
  if not K._apply111 then
    K._apply111 = K.applyWorldEvents
    K.applyWorldEvents = function(self, ...)
      local cur = M.current
      if not (cur and self.field and self.field.save and self.field.save.aux107) then return K._apply111(self, ...) end
      local isF = self.isFused
      self.isFused = function(s, id)
        local ev = s.data and s.data.events and s.data.events[id]
        if ev and ev.worldEvent == cur then return false end
        return isF(s, id)
      end
      local ok, r = pcall(K._apply111, self, ...)
      self.isFused = nil
      if not ok then error(r, 0) end
      return r
    end
  end
end

-- No fusion bubble in an aux room: CAMERA_TARGET follows gPossibleInteraction, which only the player's own code fills
-- (Subtask_WorldEvent / AuxCutscene run no player).  The port's hidden aux player still found the Goron's offer
-- and drew the bubble over him during world event 17.
do
  local FB = require("src.zelda.tmc.FuseBubble")
  if not FB._update111 then
    FB._update111 = FB.update
    FB.update = function(field, ...)
      if field and field.isAux107 then field.fuseBubble = nil return end
      return FB._update111(field, ...)
    end
  end
end

-- WorldEvent_17_1 (R27A frame hook; the aux field is a Field too)
function M.frame(f)
  local c = f.isAux107 and f.we110
  if c and c.chest111 then
    c.chest111 = false
    f:objects():setTileType(1, 7, 16, M.TT_CHEST_OPEN)
  end
  return nil
end

-- ------------------------------------------------------------------ the natives
do
  local N = require("src.zelda.tmc.Native").N
  local Script = require("src.zelda.tmc.Script")
  -- sub_08054EB8: a BOMBABLE_WALL_MANAGER under the Goron
  N[0x08054EB8] = function(f, e)
    require("src.zelda.tmc.Bombs").addWall(f, math.floor(e.x), math.floor(e.y) - 0x10, 1, M.WALL_FLAG)
  end
  -- sub_08054EFC: the blast
  N[0x08054EFC] = function(f, e)
    local tx, ty = band(math.floor(e.x / 16), 0x3F), band(math.floor(e.y / 16), 0x3F) - 1
    if ty >= 0 then f.room:setTile(1, tx, ty, M.SPECIAL_TILE_116) end
    e.layer = 2
    local n0 = #f.entities
    f:addFx(math.floor(e.x), math.floor(e.y), M.SPECIAL_FX, M.FX_BIG_EXPLOSION)
    local fx = f.entities[n0 + 1]
    if fx and n0 + 1 == #f.entities then fx.y = fx.y - 0x10 fx.layer = e.layer end
    f:sound(M.SFX_ITEM_BOMB_EXPLODE)
  end
  -- sub_08054F64: WaitForSyncFlagAndClear(type2)
  N[0x08054F64] = function(f, e, ctx, a)
    local t2 = band(e.param or 0, 0xFF)
    a = a or Script.active
    if band(a.syncFlags, t2) ~= t2 then a.commandSize = 0
    else
      a.syncFlags = band(a.syncFlags, bit.bnot(t2))
      a.flags = bit.bor(a.flags, 1)
    end
  end
  -- sub_0804BF38: the Gorons dig (gUnk_080D8E50[intVariable])
  N[0x0804BF38] = function(f, e, ctx)
    local r = M.digRow(f, ctx and ctx.intVariable or 0)
    if not r then return end
    M.patchRows(f, r.tiles, band(math.floor(r.x / 16), 0x3F) + band(math.floor(r.y / 16), 0x3F) * 64, 1)
    for i = 0, r.count - 1 do
      f:addFx(r.x + i * 0x10, r.y + band(i, 1) * 8, M.SPECIAL_FX, M.FX_ROCK_SMALL)
      local n0 = #f.entities
      f:addFx(r.x + i * 0x10, r.y - 0x0C + band(i, 1) * 8, M.SPECIAL_FX, M.FX_WHITE_PUFF)
      local fx = f.entities[n0 + 1]
      if fx and n0 + 1 == #f.entities then fx.puff109 = 0 end -- direction 0, speed $100 (Biggoron109's mover)
    end
    if f.shake then f:shake(r.shakeTime, r.shakeMag) end
    f:sound(r.sfx)
  end
end

return M
