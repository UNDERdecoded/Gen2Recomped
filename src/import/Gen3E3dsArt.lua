-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- e3ds23: TWO PICTURES THE EMERALD 3DS VOXEL MOD DRAWS, OUT OF THE PLAYER'S   -- e3ds23
-- OWN CARTRIDGE (mods/EMERALD_3DS_VOXEL: lib/Clouds.lua, lib/FlySky.lua).
--
--  * THE SUNNY_CLOUDS CLOUD.  WEATHER_SUNNY_CLOUDS (field_weather_effect.c)
--    is three 64x64 OBJ sprites of one picture (gWeatherCloudTiles in
--    gCloudsWeatherPalette), created on the map grid at
--    sCloudSpriteMapCoords and drifting west a pixel every other frame.  The
--    engine's flat weather draws six invented streaks for it; Emerald 3DS
--    (voxel_entities.c EmitClouds) lays the real sprite on the water.  Both
--    need the picture, which no other stage reads.
--
--  * THE RIDER'S SEAT.  The surfing graphics rows carry three more frames
--    than the walk set the overworld stage keeps: the GET ON / OFF poses
--    (anim slots 20-22 of sAnimTable_Surfing, frames 9-11: south, north,
--    west; east is west mirrored).  Emerald 3DS seats the player on the Fly
--    sky scene's bird with the west one (3ds_fly_sky.c CtrFlySky_RiderSprite:
--    the LAST frame of ANIM_GET_ON_OFF_POKEMON_WEST / _EAST).
--
-- WHERE THE ADDRESSES COME FROM.  As src/import/Gen3TradeArt.lua: pret's
-- pokeemerald.sym for the ROM-matching build, keyed by game code and
-- revision, and every blob checked against the decomp's shape before it is
-- written (the sprite sheet record must name the tiles at their size and the
-- cloud's GFXTAG, the palette must be BGR555 with bit 15 clear, the map
-- coordinates must be three small grid cells).  A cartridge the table does
-- not name gets no cloud; the riders are found structurally (any 32x32 row
-- whose slots 20-22 are single still frames past the walk set) and need no
-- address.
--
--  * THE BACK ANIMATIONS (e3ds27).  Emerald 3DS's IDLE TAUNTS move the
--    player's Pokemon with the cartridge's own BattleAnimateBackSprite
--    (3ds_battle_taunt.c Act): GetSpeciesBackAnimSet reads
--    sSpeciesToBackAnimSet[species] (BACK_ANIM_*, 0 = none), and
--    LaunchAnimationTaskForBackSprite picks one of that set's three ANIM_*
--    ids out of sBackAnimationIds by sBackAnimNatureModTable[nature]
--    (pokemon_animation.c).  The three tables are found by shape, no
--    address: sBackAnimationIds is 75 bytes that open on BACK_ANIM_H_VIBRATE's
--    triple (ANIM_H_VIBRATE_FASTEST, _FAST, ANIM_H_VIBRATE = 96, 95, 2) and
--    close on BACK_ANIM_SHAKE_GLOW_BLUE's (148, 149, 150), straight followed
--    by the 25 nature bytes, each 0-2; sSpeciesToBackAnimSet is 412 bytes of
--    0-25 indexed by species number with the 25 unassigned OLD_UNOWN slots
--    (252-276) zero, proved on five species the decomp names.  The movement
--    itself is mods/EMERALD_3DS_VOXEL/lib/BackAnim.lua.   -- e3ds27
--
-- Writes data/generated/gen3_e3ds_art.lua, assets/generated/weather/
-- g3_cloud.png and assets/generated/overworld/g3_NNN_mount.png.  Nothing of
-- it ships: it is read from the player's ROM at import time.

local RomGba = require("src.import.RomGba")
local Logger = require("src.core.Logger")

local Gen3E3dsArt = {}

Gen3E3dsArt.ROMS = {
  -- pokeemerald.sym, Emerald (USA, Europe) BPEE rev 0
  BPEE0 = {
    cloudSheet  = 0x54FB5C,   -- sCloudSpriteSheet { gWeatherCloudTiles, 0x800, GFXTAG_CLOUD }
    cloudTiles  = 0x54D2D0,   -- gWeatherCloudTiles
    cloudPal    = 0x54C290,   -- gCloudsWeatherPalette
    cloudCoords = 0x54FB50,   -- sCloudSpriteMapCoords[3] (struct Coords16)
  },
}
Gen3E3dsArt.CLOUD = { size = 64, bytes = 0x800, tag = 0x1200, count = 3 }   -- GFXTAG_CLOUD
-- anim slots ANIM_GET_ON_OFF_POKEMON_SOUTH / NORTH / WEST (event_object_movement.h)
Gen3E3dsArt.MOUNT_SLOTS = { 20, 21, 22 }
Gen3E3dsArt.MOUNT_FIRST = 9

function Gen3E3dsArt.romKey(rom)
  local ok, key = pcall(function()
    local code = {}
    for i = 0, 3 do code[#code + 1] = string.char(rom:u8(0xAC + i)) end
    return table.concat(code) .. tostring(rom:u8(0xBC))
  end)
  return ok and key or nil
end

local function sheetOf(x, w, h)
  return x:objectGfxSheet(w, h)
end

local function paint(image, px, colors, top, w, h)
  for y = 1, h do
    for xx = 1, w do
      local index = px[y][xx]
      local c = colors[index + 1]
      if index ~= 0 and c then
        image:setPixel(xx - 1, top + y - 1, c[1] / 255, c[2] / 255, c[3] / 255, 1)
      else
        image:setPixel(xx - 1, top + y - 1, 0, 0, 0, 0)
      end
    end
  end
end

-- the cloud: { image, width, height, coords = {{x, y}, ...} } or nil, why
function Gen3E3dsArt.cloud(x, spec)
  local rom, C = x.rom, Gen3E3dsArt.CLOUD
  local tiles = rom:pointer(spec.cloudSheet)
  if tiles ~= spec.cloudTiles then
    return nil, ("sCloudSpriteSheet at %07X does not name the tiles at %07X"):format(spec.cloudSheet, spec.cloudTiles)
  end
  if rom:u16(spec.cloudSheet + 4) ~= C.bytes or rom:u16(spec.cloudSheet + 6) ~= C.tag then
    return nil, "sCloudSpriteSheet's size / tag are not 0x800 / GFXTAG_CLOUD"
  end
  local palRaw = rom:bytes(spec.cloudPal, 32)
  for i = 1, 32, 2 do
    if palRaw[i + 1] >= 0x80 then return nil, "gCloudsWeatherPalette has bit 15 set" end
  end
  local coords = {}
  for i = 0, C.count - 1 do
    local cx, cy = rom:s16(spec.cloudCoords + i * 4), rom:s16(spec.cloudCoords + i * 4 + 2)
    if cx < 0 or cx > 255 or cy < 0 or cy > 255 then return nil, "sCloudSpriteMapCoords is not grid cells" end
    coords[#coords + 1] = { cx, cy }
  end
  local colors = RomGba.palette(palRaw)
  local px = RomGba.tiles4bpp(rom:bytes(tiles, C.bytes), C.size / 8, C.size / 8)
  local image = sheetOf(x, C.size, C.size)
  if not image then return nil, "no image to draw into" end
  paint(image, px, colors, 0, C.size, C.size)
  x:saveImage(image, "weather/g3_cloud.png")
  return {
    image = "assets/generated/weather/g3_cloud.png",
    width = C.size, height = C.size, coords = coords,
    -- field_weather_effect.c: MAP_OFFSET 7 added to each before
    -- SetSpritePosToMapCoords; UpdateCloudSprite x-- every other frame;
    -- OBJ blend BLDALPHA(12, 8)
    mapOffset = 7, driftFrames = 2, blend = { 12, 8 },
    source = ("ROM:%07X (gWeatherCloudTiles) in %07X (gCloudsWeatherPalette), coords %07X")
             :format(spec.cloudTiles, spec.cloudPal, spec.cloudCoords),
  }
end

-- the riders: { ["SPRITE_G3_NNN"] = { image, frames = 3, frameWidth, frameHeight, order } }
function Gen3E3dsArt.mounts(x)
  local rom = x.rom
  local table_ = x:symbol("gObjectEventGraphicsInfoPointers")
  local palTable = x:symbol("sObjectEventSpritePalettes")
  if not (table_ and palTable) then return {} end
  local count = x:layoutValue("objectEventGfxCount", 0)
  local palCount = x:layoutValue("objectEventPaletteCount", 0)
  local palettes = x:objectGfxPalettes(palTable, palCount)
  local out = {}
  for id = 0, math.min(count, 240) - 1 do
    pcall(function()
      local info = rom:pointer(table_ + id * 4)
      if not info then return end
      local width = rom:u16(info + 8)
      local images, anims = rom:pointer(info + 28), rom:pointer(info + 24)
      local colors = palettes[rom:u16(info + 2)]
      if width ~= 32 or not (images and anims and colors) then return end
      local frameBytes = rom:u16(images + 4)
      local height = math.floor(frameBytes * 2 / width)
      if height ~= 32 then return end
      local frames = {}
      for i, slot in ipairs(Gen3E3dsArt.MOUNT_SLOTS) do
        local n = x:animLength(anims, slot)
        if n ~= 1 then return end
        local f = x:animFirstFrame(anims, slot)
        if not f or f < Gen3E3dsArt.MOUNT_FIRST then return end
        local at = rom:pointer(images + f * 8)
        if not at or rom:u16(images + f * 8 + 4) ~= frameBytes then return end
        frames[i] = at
      end
      local image = sheetOf(x, width, height * #frames)
      if not image then return end
      for i, at in ipairs(frames) do
        local px = x:overworldFramePixels(rom:bytes(at, frameBytes), width, height, rom:pointer(info + 20))
        paint(image, px, colors, (i - 1) * height, width, height)
      end
      local file = ("overworld/g3_%03d_mount.png"):format(id)
      x:saveImage(image, file)
      out[("SPRITE_G3_%03d"):format(id)] = {
        image = "assets/generated/" .. file, frames = #frames,
        frameWidth = width, frameHeight = height, order = { "south", "north", "west" },
        source = ("ROM:gObjectEventGraphicsInfoPointers[%d], anim slots 20-22 (GET_ON_OFF)"):format(id),
      }
    end)
  end
  return out
end

-- e3ds27: the back animation tables (see the header)
Gen3E3dsArt.BACK = {
  species = 412, holeFirst = 252, holeLast = 276, sets = 25,
  ids = 75, natures = 25, maxAnim = 150,
  first = { 96, 95, 2 }, last = { 148, 149, 150 },
}
-- species number -> BACK_ANIM_* (pokemon_animation.c sSpeciesToBackAnimSet)
Gen3E3dsArt.BACK_PROOF = {
  [1] = 19,     -- BULBASAUR  BACK_ANIM_DIP_RIGHT_SIDE
  [249] = 25,   -- LUGIA      BACK_ANIM_SHAKE_GLOW_BLUE
  [251] = 24,   -- CELEBI     BACK_ANIM_SHAKE_GLOW_GREEN
  [410] = 20,   -- DEOXYS     BACK_ANIM_SHRINK_GROW_VIBRATE
  [411] = 17,   -- CHIMECHO   BACK_ANIM_CONVEX_DOUBLE_ARC
}

-- { sets = {[1..411] = 0-25}, ids = {[1..75] = ANIM_*}, natureMod = {[1..25] = 0-2} } or nil, why
function Gen3E3dsArt.backAnims(x)   -- e3ds27
  local B = Gen3E3dsArt.BACK
  local data, byte = x.rom.data, string.byte
  local size = #data
  -- sBackAnimationIds + sBackAnimNatureModTable
  local idsAt
  local tail = string.char(B.last[1], B.last[2], B.last[3])
  local from = 1
  while true do
    local s = string.find(data, tail, from, true)
    if not s then break end
    local base = s - 1 - (B.ids - 3)           -- 0-based start of the 75 bytes
    local ok = base >= 0 and base + B.ids + B.natures <= size
    if ok then
      for i = 1, 3 do
        if byte(data, base + i) ~= B.first[i] then ok = false break end
      end
    end
    if ok then
      for i = 1, B.ids do
        if byte(data, base + i) > B.maxAnim then ok = false break end
      end
    end
    if ok then
      local seen = {}
      for i = 1, B.natures do
        local v = byte(data, base + B.ids + i)
        if v > 2 then ok = false break end
        seen[v] = true
      end
      ok = ok and seen[0] and seen[1] and seen[2] or false
    end
    if ok then
      if idsAt then return nil, ("sBackAnimationIds at both %07X and %07X"):format(idsAt, base) end
      idsAt = base
    end
    from = s + 1
  end
  if not idsAt then return nil, "no sBackAnimationIds" end
  -- sSpeciesToBackAnimSet: a run of exactly 25 zeros at species 252
  local setsAt
  local zeros = string.rep("\0", B.holeLast - B.holeFirst + 1)
  from = 1
  while true do
    local s = string.find(data, zeros, from, true)
    if not s then break end
    local e = s + #zeros - 1
    while e < size and byte(data, e + 1) == 0 do e = e + 1 end
    if e - s + 1 == #zeros then
      local base = s - 1 - B.holeFirst
      local ok = base >= 0 and base + B.species <= size and byte(data, base + 1) == 0
      if ok then
        for i = 1, B.species - 1 do
          if byte(data, base + i + 1) > B.sets then ok = false break end
        end
      end
      if ok then
        for sp, want in pairs(Gen3E3dsArt.BACK_PROOF) do
          if byte(data, base + sp + 1) ~= want then ok = false break end
        end
      end
      if ok then
        if setsAt then return nil, ("sSpeciesToBackAnimSet at both %07X and %07X"):format(setsAt, base) end
        setsAt = base
      end
    end
    from = e + 1
  end
  if not setsAt then return nil, "no sSpeciesToBackAnimSet" end
  local out = { sets = {}, ids = {}, natureMod = {} }
  for i = 1, B.species - 1 do out.sets[i] = byte(data, setsAt + i + 1) end
  for i = 1, B.ids do out.ids[i] = byte(data, idsAt + i) end
  for i = 1, B.natures do out.natureMod[i] = byte(data, idsAt + B.ids + i) end
  out.source = ("ROM:sSpeciesToBackAnimSet %07X, sBackAnimationIds %07X, sBackAnimNatureModTable %07X")
               :format(setsAt, idsAt, idsAt + B.ids)
  return out
end

function Gen3E3dsArt.extract(x)
  local result = { mounts = {} }
  do   -- e3ds27
    local okB, back, why = pcall(Gen3E3dsArt.backAnims, x)
    if okB and back then result.backAnims = back
    else Logger.warn("gen3 e3ds art: no back animations (%s)", tostring(okB and why or back)) end
  end
  local key = Gen3E3dsArt.romKey(x.rom)
  local spec = key and Gen3E3dsArt.ROMS[key]
  if spec then
    local ok, cloud, why = pcall(Gen3E3dsArt.cloud, x, spec)
    if ok and cloud then result.cloud = cloud
    else Logger.warn("gen3 e3ds art: no SUNNY_CLOUDS cloud (%s)", tostring(ok and why or cloud)) end
  else
    Logger.info("gen3 e3ds art: cartridge %s is not in the table, no cloud", tostring(key))
  end
  local okM, mounts = pcall(Gen3E3dsArt.mounts, x)
  if okM and mounts then result.mounts = mounts else Logger.warn("gen3 e3ds art: riders failed (%s)", tostring(mounts)) end
  local n = 0
  for _ in pairs(result.mounts) do n = n + 1 end
  x:write("gen3_e3ds_art", result)
  Logger.info("Gen3 e3ds art: cloud %s, %d rider sheet(s), back animations %s", result.cloud and "yes" or "no", n,
              result.backAnims and "yes" or "no")   -- e3ds27
  return result
end

return Gen3E3dsArt
