-- ADVENTURE RED'S OWN PICTURES, READ FROM THE PLAYER'S CARTRIDGE.
--
-- Red's walking sheets, the trainer card front, the battle rain, the red and
-- grey bag, the dark party screen and the clouds behind the name question.
-- Everything lands in the import cache under assets/generated/adventure_red/,
-- so nothing from the ROM ships with the game.
--
-- `ex` is the running RomExtractorGen3: it lends `rom` and `saveImage`.

local ImageWriter = require("src.import.ImageWriter")
local Logger = require("src.core.Logger")
local RomGba = require("src.import.RomGba")

local Art = {}

Art.DIR = "assets/generated/adventure_red/"

-- Every address below was found by comparing decompressed ROM data with the
-- original game's video memory.
local WALK_PALETTE = 0x35B968
local WALKS = {
  -- the art is stored in another order than the engine's nine-frame rows
  { name = "red_player.png", frames = 0x3A0188, order = { 0, 1, 2, 3, 5, 7, 4, 6, 8 } },
  -- graphics info records; +28 points at the frame list
  { name = "red_player_original.png", info = 0x3A3BB0, order = { 0, 1, 2, 3, 5, 7, 4, 6, 8 } },
  { name = "red_child.png", infoTable = 0x1000000, row = 127, order = { 0, 1, 2, 3, 4, 5, 6, 7, 8 } },
}
local CARD = { pics = 0x1100000, palettes = 0x1200000, row = 135 }
local RAIN = { tiles = 0xD115CC, palette = 0xD02894, frames = 7 }
local CLOUDS = { tiles = 0x3C2D40, x = 22, y = 56, height = 112,
  greys = { [4] = 148, [5] = 197, [6] = 214, [7] = 222, [8] = 165, [12] = 181, [13] = 230, [14] = 247, [15] = 255 },
  below = 150 }
local BAG = {
  tiles = 0x1407ED8, map = 0x1408178, palette = 0xE835B4,
  sprite = 0x14082E4, spritePalette = 0xE84560, spriteX = 8, spriteY = 36,
  arrow = 0x463328, arrowPalette = 0x463308, arrowY = 64, leftX = 2, rightX = 62,
  close = 0xE870B4, closePalette = 0xE8713C, closeX = 8, closeY = 124,
  pockets = {
    { name = "bag_items.png", frame = 4096, right = true },
    { name = "bag_key_items.png", frame = 6144, left = true, right = true },
    { name = "bag_balls.png", frame = 2048, left = true },
  },
}
local PARTY = {
  tiles = 0x149E62C, map = 0x149EA2C, palette = 0x149E91C,
  ball = 0xE82BE8, ballPalette = 0xE82E7C,
  cols = 14, rows = 5,
  -- The game recolours the panels while it runs.  These are the palette
  -- entries each panel ends up wearing.
  panels = {
    { name = "party_normal.png", map = 0x45A180, bank = 4 },
    { name = "party_egg.png", map = 0x45A1C8, bank = 4 },
    { name = "party_empty.png", map = 0x45A210, bank = 5 },
    { name = "party_selected.png", map = 0x45A180,
      entries = { 48, 97, 50, 51, 116, 117, 118, 1, 104, 57, 58, 59, 60, 61, 62, 63 } },
  },
}

local function unpacked(ex, at)
  local ok, data = pcall(ex.rom.lz77, ex.rom, at)
  if ok and type(data) == "table" then return data end
  error(("no packed data at %07X"):format(at), 0)
end

-- raw BGR555 bytes -> 0-based list of {r,g,b} in 0-1
local function colours(raw)
  local out = {}
  for i = 0, math.floor(#raw / 2) - 1 do
    local r, g, b = RomGba.bgr555(raw[i * 2 + 1] + raw[i * 2 + 2] * 256)
    out[i] = { r / 255, g / 255, b / 255 }
  end
  return out
end

-- One 8x8 tile.  `palette` answers a colour for an index, or nil for clear.
local function tile(image, tiles, at, px, py, palette, flipX, flipY)
  for y = 0, 7 do
    for x = 0, 7 do
      local byte = tiles[at + y * 4 + math.floor(x / 2) + 1]
      if not byte then return end
      local index = x % 2 == 0 and byte % 16 or math.floor(byte / 16)
      local c = palette(index)
      if c then
        image:setPixel(px + (flipX and 7 - x or x), py + (flipY and 7 - y or y), c[1], c[2], c[3], 1)
      end
    end
  end
end

local function sprite(image, tiles, at, cols, rows, px, py, set, flipX)
  local function palette(index) return index ~= 0 and set[index] or nil end
  for t = 0, cols * rows - 1 do
    local cx = t % cols
    if flipX then cx = cols - 1 - cx end
    tile(image, tiles, at + t * 32, px + cx * 8, py + math.floor(t / cols) * 8, palette, flipX)
  end
end

local function background(tiles, map, set)
  local image = ImageWriter.blank(240, 160)
  for ty = 0, 19 do
    for tx = 0, 29 do
      local i = (ty * 32 + tx) * 2
      local e = map[i + 1] + map[i + 2] * 256
      local bank = math.floor(e / 4096) * 16
      tile(image, tiles, e % 1024 * 32, tx * 8, ty * 8, function(index) return set[bank + index] end,
           math.floor(e / 1024) % 2 == 1, math.floor(e / 2048) % 2 == 1)
    end
  end
  return image
end

local steps = {}

function steps.walks(ex)
  local rom = ex.rom
  local set = colours(rom:bytes(WALK_PALETTE, 32))
  for _, walk in ipairs(WALKS) do
    local info = walk.info or (walk.infoTable and assert(rom:pointer(walk.infoTable + walk.row * 4)))
    local frames = walk.frames or assert(rom:pointer(info + 28))
    local image = ImageWriter.blank(16, 32 * #walk.order)
    for i, frame in ipairs(walk.order) do
      local art = rom:bytes(assert(rom:pointer(frames + frame * 8)), 256)
      sprite(image, art, 0, 2, 4, 0, (i - 1) * 32, set)
    end
    ex:saveImage(image, "adventure_red/" .. walk.name)
  end
end

function steps.card(ex)
  local art = unpacked(ex, assert(ex.rom:pointer(CARD.pics + CARD.row * 8)))
  local set = colours(unpacked(ex, assert(ex.rom:pointer(CARD.palettes + CARD.row * 8))))
  local image = ImageWriter.blank(64, 64)
  sprite(image, art, 0, 8, 8, 0, 0, set)
  ex:saveImage(image, "adventure_red/red_trainer_card.png")
end

function steps.rain(ex)
  local art = unpacked(ex, RAIN.tiles)
  local set = colours(unpacked(ex, RAIN.palette))
  local image = ImageWriter.blank(16 * RAIN.frames, 32)
  for f = 0, RAIN.frames - 1 do sprite(image, art, f * 256, 2, 4, f * 16, 0, set) end
  ex:saveImage(image, "adventure_red/battle_rain.png")
end

-- The fog sprite, tiled over the upper screen.
function steps.clouds(ex)
  local art = ex.rom:bytes(CLOUDS.tiles, 2048)
  local below = CLOUDS.below / 255
  local image = ImageWriter.blank(240, 160, below, below, below, 1)
  for y = 0, CLOUDS.height - 1 do
    for x = 0, 239 do
      local u, v = (x - CLOUDS.x) % 64, (y - CLOUDS.y) % 64
      local at = (math.floor(v / 8) * 8 + math.floor(u / 8)) * 32 + v % 8 * 4 + math.floor(u % 8 / 2)
      local byte = art[at + 1]
      local grey = CLOUDS.greys[u % 2 == 0 and byte % 16 or math.floor(byte / 16)]
      grey = (grey or CLOUDS.below) / 255
      image:setPixel(x, y, grey, grey, grey, 1)
    end
  end
  ex:saveImage(image, "adventure_red/clouds.png")
end

function steps.bag(ex)
  local tiles, map = unpacked(ex, BAG.tiles), unpacked(ex, BAG.map)
  local set = colours(unpacked(ex, BAG.palette))
  local bag, bagSet = unpacked(ex, BAG.sprite), colours(unpacked(ex, BAG.spritePalette))
  local arrow, arrowSet = unpacked(ex, BAG.arrow), colours(ex.rom:bytes(BAG.arrowPalette, 32))
  local close, closeSet = unpacked(ex, BAG.close), colours(unpacked(ex, BAG.closePalette))
  for _, pocket in ipairs(BAG.pockets) do
    local image = background(tiles, map, set)
    sprite(image, bag, pocket.frame, 8, 8, BAG.spriteX, BAG.spriteY, bagSet)
    if pocket.left then sprite(image, arrow, 0, 2, 2, BAG.leftX, BAG.arrowY, arrowSet) end
    if pocket.right then sprite(image, arrow, 0, 2, 2, BAG.rightX, BAG.arrowY, arrowSet, true) end
    sprite(image, close, 0, 3, 3, BAG.closeX, BAG.closeY, closeSet)
    ex:saveImage(image, "adventure_red/ui/" .. pocket.name)
  end
end

function steps.party(ex)
  local tiles = unpacked(ex, PARTY.tiles)
  local set = colours(unpacked(ex, PARTY.palette))
  ex:saveImage(background(tiles, unpacked(ex, PARTY.map), set), "adventure_red/ui/party_background.png")
  for _, panel in ipairs(PARTY.panels) do
    -- outside the selected panel, only the first, third and fourth entries
    -- differ between the banks
    local entries = panel.entries
    if not entries then
      local base = panel.bank * 16
      entries = { base, 49, base + 2, base + 3, 52, 53, 54, 55, 56, 57, 58, 59, 60, 18, 62, 63 }
    end
    local map = ex.rom:bytes(panel.map, PARTY.cols * PARTY.rows)
    local image = ImageWriter.blank(PARTY.cols * 8, PARTY.rows * 8)
    for i, id in ipairs(map) do
      tile(image, tiles, id * 32, (i - 1) % PARTY.cols * 8, math.floor((i - 1) / PARTY.cols) * 8,
           function(index) return index ~= 0 and set[entries[index + 1]] or nil end)
    end
    ex:saveImage(image, "adventure_red/ui/" .. panel.name)
  end
  local ball, ballSet = unpacked(ex, PARTY.ball), colours(unpacked(ex, PARTY.ballPalette))
  local image = ImageWriter.blank(64, 32)
  for f = 0, 1 do sprite(image, ball, f * 512, 4, 4, f * 32, 0, ballSet) end
  ex:saveImage(image, "adventure_red/ui/party_ball.png")
end

function Art.extract(ex)
  local failed = 0
  for _, name in ipairs({ "walks", "card", "rain", "clouds", "bag", "party" }) do
    local ok, err = pcall(steps[name], ex)
    if not ok then
      failed = failed + 1
      Logger.warn("Adventure Red art: %s not written: %s", name, tostring(err))
    end
  end
  Logger.info("Adventure Red art: %d of 6 groups written", 6 - failed)
  return failed == 0
end

return Art
