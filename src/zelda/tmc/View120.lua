-- Round 120: the widescreen / zoomed view's other windows of the live room keep its tile edits.
--
-- View.drawLayer (OURS: the zoomed-out and widescreen views) draws a room with a tileset manager (Hyrule Town,
-- Minish Village, ...) window by window, each with the swap a camera there would load.  Round 119 (View119) draws
-- the live room for the window whose swap is the live one; every other window was a fresh copy of the ROM's map
-- with only the oracle's house applied.  So in the 1280 x 720 app the live room's own tile edits -- cut grass and
-- bushes, lifted rocks and pots, a dug mound, a blown wall, a pushed block's tiles, a chest opened -- vanished in
-- any window whose swap differed from the field's, while the 240 x 160 view (no View.drawLayer) showed them.  The
-- window holding the cartridge's own camera can differ too: the field's swap comes from its unaligned camera, a
-- window's from the window's aligned one.
-- Now (not the cartridge's code; the cartridge has one camera and its map is one map): a window of the live room
-- whose swap differs draws a copy whose map is the live room's map (the same metatiles, special tiles and type-only
-- cells; Room:applySwap changes only the pixels), refreshed whenever the live room rebuilds its batches.  For Hyrule
-- Town the oracle's lot follows View119's rule: built (Field.buildOracleHouse) where the window's slot 2 holds group
-- 2, the ROM's lot cells elsewhere.  Rooms other than the live one keep View119.pick.
-- One anchored line in View.drawLayer calls install(): View119.pick becomes this pick (the original kept for the rest).
local M = {}

local cache, nCache = {}, 0
M.MAX = 16

local function V119() return require("src.zelda.tmc.View119") end
-- View119's own pick (the original, before install)
local function pick119(...) local V = V119() return (V._pick119 or V.pick)(...) end
local function F() return require("src.zelda.tmc.Field") end

local function isTown(room) return room and room.area == 0x02 and room.room == 0x00 end

-- the cells Field.buildOracleHouse may write: { layer, x0, y0, x1, y1 }
M.LOT = { { 1, 2, 23, 5, 28 }, { 2, 2, 23, 5, 28 } }

local function copyInto(dst, src)
  for k in pairs(dst) do dst[k] = nil end
  for k, v in pairs(src or {}) do dst[k] = v end
end

-- the live room's map (both layers, the kept graphics of special tiles, the type-only cells) into v
function M.sync(v, live)
  v.maps.bottom = v.maps.bottom or {}
  v.maps.top = v.maps.top or {}
  copyInto(v.maps.bottom, live.maps.bottom)
  copyInto(v.maps.top, live.maps.top)
  v.keepGfx = live.keepGfx and {} or nil
  if v.keepGfx then copyInto(v.keepGfx, live.keepGfx) end
  v.typeOnly = live.typeOnly and {} or nil
  if v.typeOnly then copyInto(v.typeOnly, live.typeOnly) end
end

-- the lot cells back to the ROM's (rom = the map tables of a fresh Room.load)
function M.restoreLot(v, rom)
  for _, c in ipairs(M.LOT) do
    local name = c[1] == 2 and "top" or "bottom"
    for ty = c[3], c[5] do for tx = c[2], c[4] do
      local i = ty * v.tw + tx
      v.maps[name][i] = rom[name][i]
      if v.keepGfx then v.keepGfx[name .. i] = nil end
      if v.typeOnly then v.typeOnly[name .. i] = nil end
    end end
  end
end

-- the copy of the live room `room` for swap `spec` (groups = the window's slot groups)
local function liveVariant(f, room, spec, groups, house, tochu)
  local k = (room.area * 256 + room.room) .. "|" .. spec.key .. "|" .. (groups[2] == 2 and "2" or "-")
  local e = cache[k]
  if e and e.src ~= room then e = nil end
  if not e then
    local Room = require("src.zelda.tmc.Room")
    local ok, r = pcall(Room.load, f.assets, room.area, room.room)
    if not (ok and r) then return nil end
    local rom = { bottom = {}, top = {} }
    copyInto(rom.bottom, r.maps.bottom); copyInto(rom.top, r.maps.top)
    e = { room = r, src = room, rom = rom }
    if nCache >= M.MAX then cache, nCache = {}, 0 end
    cache[k], nCache = e, nCache + 1
  end
  if e.sig ~= room.batches or room.dirty or e.house ~= house or e.tochu ~= tochu then
    local r = e.room
    M.sync(r, room)
    if isTown(room) then
      if groups[2] == 2 then
        if not room._oracleBuilt then pcall(F().buildOracleHouse, r, house, tochu) end
      elseif room._oracleBuilt then
        M.restoreLot(r, e.rom)
      end
    end
    local a0 = r.atlas
    if not pcall(r.applySwap, r, spec) then return nil end
    if r.atlas == a0 then r:buildBatches() end -- (applySwap rebuilds only for a new atlas)
    e.sig, e.house, e.tochu = room.batches, house, tochu
  end
  return e.room
end

-- the room to draw for the window whose camera is (camX, camY)
function M.pick(f, room, camX, camY)
  if not (f and room and f.room == room and room.maps and room.maps.bottom) then return pick119(f, room, camX, camY) end
  local house, tochu = V119().oracle(f, room)
  local groups = { oracle = house or nil }
  local spec = F().swapFor(f.assets, room, camX, camY, groups)
  if not spec then return room end
  if spec.key == V119().liveKey(f, room) then return room end
  return liveVariant(f, room, spec, groups, house, tochu) or pick119(f, room, camX, camY)
end

-- View119.pick -> M.pick (once per loaded View119; its original kept as View119._pick119)
function M.install()
  local V = V119()
  if V._pick119 then return end
  V._pick119 = V.pick
  V.pick = M.pick
end

-- (tests) forget the copies
function M.reset() cache, nCache = {}, 0 end

return M
