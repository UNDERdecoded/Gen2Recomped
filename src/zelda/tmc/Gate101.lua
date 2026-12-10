-- gate101 (user report: "some areas are accessible without doing prior steps, like a block in the middle of an area
-- warping me ... and trees with vines in the front"): places the cartridge keeps shut until a story step, an item or
-- a flag, which the port left open.
--
-- 1. Area warps (exit-list warp types 1 / 3, the rectangles).  The cartridge takes one only from
--    UpdateDoorTransition (scroll.c): Link's camera-target action is NORMAL / MINISH / ROOM_EXIT / ROLL /
--    USEENTRANCE, he is not in a jump, and the act tile under him (his collision layer) is ACT_TILE_63 / 241 / 40 /
--    41; then DoApplicableTransition(x, y, $FF, 10) looks the rectangle up.  The port warped as soon as Link stood in
--    the rectangle, on any tile.  The rectangles that sit on plain ground are shut on the cartridge until something
--    lays a door tile there: HIDDEN_LADDER_DOWN (a bush / rock lifted off TILE_TYPE_422 -> the ladder; North Hyrule
--    Field to the Boomerang cave, the Castle Garden's two ladders), a BEANSTALK grown from a bean (SPECIAL_TILE_20 at
--    its top: Minish Woods -> the Eastern Hills beanstalk), LADDER_UP / FURNITURE ladders (SPECIAL_TILE_20), the
--    WATERFALL_BOTTOM_MANAGER, PALACE_ARCHWAY / MINISH_SIZED_ARCHWAY (SPECIAL_TILE_105), a bombed wall (the blast's
--    tiles), a Kinstone fusion's world event (a house built, a cave opened).  M.areaExitOk is that test.
--    Act tiles: the imported gMapTileTypeToActTile (assets.actTile) and gMapSpecialTileToActTile
--    (RomTables Climb.SPECIAL_TO_ACT).  A cell with no tile information (the 8bpp special-BG Minish rooms, whose
--    map the port does not keep) keeps the old test.
-- 2. Room code (roomInit.c sub_unk3_* / sub_StateChange_*) the port never ran, so the lists / tiles that close a
--    place until a step were missing: M.roomInit (in R27A.MODULES, after RoomCode / R26 / the other R27A ports).
--    Lists and tiles are read at the player's ROM addresses; only the addresses, flag ids and tile positions are here.
local bit = require("bit")
local band = bit.band

local M = {}

M.DOOR_ACTS = { [0x3F] = true, [0xF1] = true, [0x28] = true, [0x29] = true } -- ACT_TILE_63 / 241 / 40 / 41

-- the act tile at pixel (x, y) on a layer; nil = no tile information
function M.actAt(f, layer, x, y)
  local r = f.room
  if not (r and r.tileType) then return nil end
  local tx, ty = math.floor(x / 16), math.floor(y / 16)
  if tx < 0 or ty < 0 or (r.tw and tx >= r.tw) or (r.th and ty >= r.th) then return nil end
  local tt = r:tileType(layer == 2 and 2 or 1, tx, ty)
  if tt == nil or tt == 0xFFFF then return nil end
  -- SetActTileAtTilePos (Push34.actTile: a staircase's top, the shelves' row) wins over the tile type
  local ov = r.actOverride34 and r.actOverride34[(layer == 2 and 2 or 1) * 0x10000 + ty * 64 + tx]
  if ov then return ov end
  if tt >= 0x4000 then
    local SP = require("src.zelda.tmc.RomTables").t("Climb.SPECIAL_TO_ACT")
    return SP and SP[tt] or 0
  end
  local A = f.assets
  return A and A.actTile and (A.actTile[tt] or 0) or nil
end

-- UpdateDoorTransition's tile test for Link at (x, y): true when the warp may run
function M.doorTile(f, p, x, y)
  local L = p and p.layer or 1
  local a1 = M.actAt(f, L == 2 and 2 or 1, x, y)
  if a1 == nil then return true end
  if M.DOOR_ACTS[a1] then return true end
  -- Link on both layers (3, the stairs) or the port's layer guess on the other one: the door may be on the other layer
  local a2 = M.actAt(f, L == 2 and 1 or 2, x, y)
  return a2 ~= nil and M.DOOR_ACTS[a2] == true
end

-- Field:checkExits: the area warp `e` under Link may run
function M.areaExitOk(f, p, e)
  if not e then return false end
  if e.warpType ~= 1 and e.warpType ~= 3 then return true end
  if f.gateOff then return true end -- tests / harness switch (the old behaviour)
  return M.doorTile(f, p, math.floor(p.x), math.floor(p.y))
end

-- ---------------------------------------------------------------- room code
-- ids (include/flags.h USA values, include/item.h, include/kinstone.h)
local TABIDACHI, LV2_CLEAR, LV4_CLEAR, TINGLE_TALK1ST, SOUGEN_06_HASHIGO = 0x15, 0x03, 0x05, 0x5C, 0x57
local SOUGEN_06_AKINDO, SOUGEN_06_SAIKAI, SOUGEN_06_SLIDE = 0x8B, 0x8C, 0x8E -- local (Hyrule Field)
local MHOUSE08_03, FLAG_BANK_2 = 0x42, 0x200
local SHOP05_OPEN, FLAG_BANK_1 = 0xCC, 0x100 -- LocalFlags1 (USA count)
local ITEM_RED_SWORD, ITEM_FOURSWORD, ITEM_MAGIC_BOOMERANG, ITEM_GUST_JAR, ITEM_PACCI_CANE = 0x03, 0x06, 0x0C, 0x11, 0x12
local KINSTONE_21 = 0x21
local SPECIAL_TILE_114, SPECIAL_TILE_144 = 0x4072, 0x4090
M.FLAGS = { TABIDACHI = TABIDACHI, LV2_CLEAR = LV2_CLEAR, LV4_CLEAR = LV4_CLEAR, TINGLE_TALK1ST = TINGLE_TALK1ST,
  SOUGEN_06_HASHIGO = SOUGEN_06_HASHIGO, SOUGEN_06_AKINDO = SOUGEN_06_AKINDO, SOUGEN_06_SAIKAI = SOUGEN_06_SAIKAI,
  SOUGEN_06_SLIDE = SOUGEN_06_SLIDE, MHOUSE08_03 = MHOUSE08_03, SHOP05_OPEN = SHOP05_OPEN }

local function inv(f, i) return (f:inventory(i) or 0) ~= 0 end
local function g(f, i) return f:flag("global", i) end
local function loc(f, i) return f:flag("local", i) end
local function tt(f, layer, x, y, t) f:objects():setTileType(layer, x, y, t) end
local function sp(f, x, y, t) f.room:setTile(1, x, y, t) end

-- a base list the room's sub_unk3 replaced: the entities it made go (they were spawned just before)
local function dropList(f, list)
  if not list then return end
  for _, d in ipairs(list) do
    for _, e in ipairs(f.entities or {}) do
      if not e.deleted and (e.data == d or (e.id == d.id and e.x == d.x and e.y == d.y and (e.kind or -1) == (d.kind or -1))) then
        e.deleted = true
      end
    end
  end
end
local function list(f, addr) f:loadEntityList(addr) end
-- property 2 (the enemies) replaced: sub_0804B058 loads it once TABIDACHI is set (RoomMemory49)
local function swapEnemies(f, addr)
  local r = f.room
  dropList(f, r.entities and r.entities[2])
  if addr and g(f, TABIDACHI) then
    require("src.zelda.tmc.RoomMemory49").loadList(f, f:entityListAt(addr))
  end
end

local rooms = {}
M.rooms = rooms
local function reg(area, room, fn) rooms[area * 256 + room] = fn end

-- HyruleField_EasternHillsNorth ($03:04): sub_unk3 (the Gust Jar and no Cane of Pacci: property 2 = gUnk_080F7680)
-- + sub_StateChange: progress > 3 gUnk_080F7500; the Gust Jar and no Cane: gUnk_080F7550 and SPECIAL_TILE_114 at
-- (17, 12) (17, 13) (25, 15) (25, 16)
reg(0x03, 0x04, function(f)
  local jarNoCane = inv(f, ITEM_GUST_JAR) and not inv(f, ITEM_PACCI_CANE)
  if jarNoCane then swapEnemies(f, 0x080F7680) end
  if (f.save.progress or 1) > 3 then list(f, 0x080F7500) end
  if jarNoCane then
    list(f, 0x080F7550)
    sp(f, 17, 12, SPECIAL_TILE_114); sp(f, 17, 13, SPECIAL_TILE_114)
    sp(f, 25, 15, SPECIAL_TILE_114); sp(f, 25, 16, SPECIAL_TILE_114)
  end
end)

-- HyruleField_OutsideCastle ($03:06; North Hyrule Field).  sub_unk3: TABIDACHI and no Gust Jar -> list 0
-- gUnk_080F7CD0 + room code sub_0804F5E8 (the rock band: Stall94.lua); LV2_CLEAR, the red sword and not
-- SOUGEN_06_SAIKAI -> list 0 gUnk_080F7C80, no property 2, room code sub_0804F4E4.  sub_0804F4E4 = the cloud
-- overlay + sub_0804F578 (not SOUGEN_06_SLIDE: gUnk_080F7DC0, else TILE_TYPE_55 at (10..12, 37..38) -- the
-- shortcut bridge).  sub_StateChange: sub_0804F4E4 + not SOUGEN_06_AKINDO: gUnk_080F7D70 (the Business Scrub)
-- and TILE_TYPE_372 at (34, 30) (35, 30) (37, 30) (38, 30) (39, 30).
local function slide(f)
  if not loc(f, SOUGEN_06_SLIDE) then list(f, 0x080F7DC0)
  else for y = 37, 38 do for x = 10, 12 do tt(f, 1, x, y, 55) end end end
end
M.slide = slide
reg(0x03, 0x06, function(f)
  local saikai = g(f, LV2_CLEAR) and inv(f, ITEM_RED_SWORD) and not loc(f, SOUGEN_06_SAIKAI)
  local rocks = g(f, TABIDACHI) and not inv(f, ITEM_GUST_JAR)
  if saikai then
    -- round 107: gUnk_080F7C80 = script_CutsceneOrchestratorVaatiAppears (VaatiAppears107.lua: Vaati, the walls,
    -- the Moblins, Ezlo's origin story); the rest of the room code is the cartridge's (sub_0804F4E4: no scrub list).
    require("src.zelda.tmc.VaatiAppears107").loadScene(f)
    slide(f)
  elseif rocks then
    slide(f) -- (the rest of sub_0804F5E8: Stall94.roomInit)
  else
    slide(f)
    if not loc(f, SOUGEN_06_AKINDO) then
      list(f, 0x080F7D70)
      for _, x in ipairs({ 34, 35, 37, 38, 39 }) do tt(f, 1, x, 30, 372) end
    end
  end
end)

-- HyruleField_TrilbyHighlands ($03:07): progress > 3 and TINGLE_TALK1ST -> gUnk_080F806C
reg(0x03, 0x07, function(f)
  if (f.save.progress or 1) > 3 and g(f, TINGLE_TALK1ST) then list(f, 0x080F806C) end
end)

-- HyruleField_WesternWoodsCenter ($03:09): KINSTONE_21 fused and not MHOUSE08_03 (bank 2) -> gUnk_080F8430
reg(0x03, 0x09, function(f)
  if f:kinstoneFused(KINSTONE_21) and not f:flag("bank", MHOUSE08_03, FLAG_BANK_2) then list(f, 0x080F8430) end
end)

-- LakeHylia_Main ($0B:00) sub_unk3: LV4_CLEAR and not local 4 -> property 2 = gUnk_080F3EA4
reg(0x0B, 0x00, function(f)
  if g(f, LV4_CLEAR) and not loc(f, 4) then swapEnemies(f, 0x080F3EA4) end
end)

-- Caves_Boomerang ($32:00): SOUGEN_06_HASHIGO -> gUnk_080F85D8 (the LADDER_UP out), else gUnk_080F85F8 (the
-- camera target + the spawn manager that brings the ladder); no Magic Boomerang -> local flag 8 cleared
reg(0x32, 0x00, function(f)
  if g(f, SOUGEN_06_HASHIGO) then list(f, 0x080F85D8) else list(f, 0x080F85F8) end
  if not inv(f, ITEM_MAGIC_BOOMERANG) then f:setFlag("local", 8, false) end
end)

-- TreeInteriors_PercysTreehouse ($24:11): KINSTONE_21 not fused -> gUnk_080FA5D0
reg(0x24, 0x11, function(f)
  if not f:kinstoneFused(KINSTONE_21) then list(f, 0x080FA5D0) end
end)

-- HyruleCastleCellar room 1 ("GreatFairies_Exit", $43:01): the Four Sword -> SPECIAL_TILE_114 at (13, 5) (12, 4),
-- SPECIAL_TILE_144 at (12, 5) (12, 6) and gUnk_080D7D34
reg(0x43, 0x01, function(f)
  if inv(f, ITEM_FOURSWORD) then
    sp(f, 13, 5, SPECIAL_TILE_114); sp(f, 12, 4, SPECIAL_TILE_114)
    sp(f, 12, 5, SPECIAL_TILE_144); sp(f, 12, 6, SPECIAL_TILE_144)
    list(f, 0x080D7D34)
  end
end)

-- HouseInteriors4_Carpenter ($28:00): the Cane of Pacci -> gUnk_080F3260 and SPECIAL_TILE_114 at (2, 8) (2, 9)
-- (4, 8) (4, 9)
reg(0x28, 0x00, function(f)
  if inv(f, ITEM_PACCI_CANE) then
    list(f, 0x080F3260)
    sp(f, 2, 8, SPECIAL_TILE_114); sp(f, 2, 9, SPECIAL_TILE_114); sp(f, 4, 8, SPECIAL_TILE_114); sp(f, 4, 9, SPECIAL_TILE_114)
  end
end)

-- HouseInteriors3_FigurineHouse ($23:05): not SHOP05_OPEN (bank 1) -> gUnk_080F5E68 (the shut inner door)
reg(0x23, 0x05, function(f)
  if not f:flag("bank", SHOP05_OPEN, FLAG_BANK_1) then list(f, 0x080F5E68) end
end)

-- CaveOfFlames_BeforeGleerok ($50:12) sub_unk3: LV2_CLEAR -> property 1 = gUnk_080E103C
reg(0x50, 0x12, function(f)
  if g(f, LV2_CLEAR) then
    local r = f.room
    dropList(f, r.entities and r.entities[1])
    list(f, 0x080E103C)
  end
end)

function M.roomInit(f)
  local r = f.room
  if not r or f.gateOff then return end
  local fn = rooms[r.area * 256 + r.room]
  if fn then fn(f) end
end

return M
