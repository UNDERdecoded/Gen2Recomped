-- e3ds23: WEATHER_SUNNY_CLOUDS's clouds lying on the water (Emerald 3DS     -- e3ds23
-- 3410f93 voxel_entities.c EmitCloudPiece / EmitCloud / EmitClouds,
-- voxel_world.c VoxelWorld_UnderGroundMask, ctr_voxel.c's reflection pass).
--
-- The GBA draws the weather's three 64x64 cloud sprites at OBJ priority 3,
-- under the ground's own layers, so they only show through the water,
-- drifting west a pixel every other frame.  Here each one lies on the
-- water's cells alone, at the water's height, and in each cell only where
-- the GBA shows it: nothing on a NORMAL metatile (its lower layer is over the
-- sprite), and on a COVERED / SPLIT one only where its upper layer draws
-- nothing.  A cloud repeats on a lattice 32 cells across and 16 down (the
-- GBA's 512 x 256 screen wrap), laid wherever it meets the view.  Drawn
-- with the reflections: 0x60 alpha in the day's light, depth tested,
-- writing none.  The picture is the cartridge's own (gWeatherCloudTiles,
-- imported from the player's ROM: data/generated/gen3_e3ds_art.lua); with
-- no picture the engine's flat streaks stay as before.  No option (upstream
-- has none).  A/B: E3DS_CLOUDS23=0.

local V = ...

local WaterFx = V.require("WaterFx")
local Weather3D = V.require("Weather3D")

local Clouds = {}
local floor, ceil, max, min = math.floor, math.ceil, math.max, math.min

Clouds.PERIOD_X, Clouds.PERIOD_Z = 32, 16             -- VOXEL_CLOUD_PERIOD_X / _Z
Clouds.MAX_QUADS = 256                                -- VOXEL_CLOUD_VERTICES / 6
Clouds.READS_PER_FRAME = 4                            -- metatile masks read back a frame (phones)
Clouds.last = { ms = 0, quads = 0, cells = 0 }

function Clouds.enabled() return os.getenv("E3DS_CLOUDS23") ~= "0" end

-- ── the picture ─────────────────────────────────────────────────────────────
local art                                             -- { rec, img } / false
function Clouds.art()
  if art ~= nil then return art or nil end
  local okG, Game = pcall(require, "src.core.Game")
  local rec = okG and Game and Game.data and Game.data.gen3_e3ds_art
  rec = type(rec) == "table" and rec.cloud or nil
  if not (rec and rec.image and type(rec.coords) == "table") then art = false return nil end
  local okA, Assets = pcall(require, "src.render.Assets")
  local okI, img = false, nil
  if okA then okI, img = pcall(Assets.image, rec.image) end
  if not (okI and img and img.getWidth and img:getWidth() == (rec.width or 64)) then art = false return nil end
  img:setFilter("nearest", "nearest")
  img:setWrap("clamp", "clamp")
  art = { rec = rec, img = img }
  Weather3D.cloudArt = true                           -- the flat streaks are left out from now on
  return art
end
function Clouds.forget() art = nil; Weather3D.cloudArt = nil end

-- ── where the sprites are: the map they were made on, and the drift ────────
-- CreateCloudSprites: SetSpritePosToMapCoords(coords + MAP_OFFSET) puts a
-- sprite's centre on the left edge of cell x and the middle of row y + 0.5;
-- placed from the player (voxel_entities.c), its picture's north-west corner
-- is (x - 2, y - 1.5) on that map.  UpdateCloudSprite: x - 1 px every 2nd frame.
local origin = { mapId = nil, ticks = 0 }
Clouds.origin = origin
function Clouds.corner(coord, ticks, size)
  local half = (size or 64) / 32
  return coord[1] - half - floor((ticks or 0) / 2) / 16, coord[2] - half + 0.5
end

-- EmitClouds' lattice: the copies of a cloud with corner (left, top) that
-- meet the view round (tx, tz); calls fn(left, top) for each
function Clouds.lattice(left, top, w, h, tx, tz, fn)
  local PX, PZ = Clouds.PERIOD_X, Clouds.PERIOD_Z
  local minX, maxX, minZ, maxZ = tx - 16, tx + 16, tz - 20, tz + 10
  left = left - PX * floor((left + w - minX) / PX)
  top = top - PZ * floor((top + h - minZ) / PZ)
  local z = top
  while z < maxZ do
    local x = left
    while x < maxX do fn(x, z); x = x + PX end
    z = z + PZ
  end
end

-- ── which cells show it ─────────────────────────────────────────────────────
local cellCache = setmetatable({}, { __mode = "k" })   -- inst -> { patch, [k] = bool }
local function reflective(r, e, lx, lz)
  local inst = e.inst
  local c = cellCache[inst]
  if not c or c.patch ~= inst.patchGround then c = { patch = inst.patchGround }; cellCache[inst] = c end
  local k = lz * 4096 + lx
  local hit = c[k]
  if hit ~= nil then return hit end
  local map = inst.map
  local okB, b = pcall(map.cellBehaviour, map, lx, lz)
  local metatile
  if okB then
    local okM, id = pcall(map.blockAt, map, lx, lz)
    metatile = okM and id and id % 1024 or nil
  end
  hit = okB and WaterFx.visibleReflective(r.set, b, inst.sec, metatile) and (metatile or -1) or false
  c[k] = hit
  return hit
end

-- VoxelWorld_UnderGroundMask: per metatile, rows[y] bit x set where the cloud
-- shows (an empty mask on NORMAL; the upper layer's clear pixels otherwise).
-- The upper sheet is a GPU image, so a metatile is read back once, a few a frame.
local masks = setmetatable({}, { __mode = "k" })       -- record -> { [metatile] = rows | false }
local readCanvas
local FULL = {}
for y = 0, 15 do FULL[y] = 0xFFFF end
Clouds.FULL = FULL
function Clouds.maskFromData(data, ox, oy)            -- tests: rows from an ImageData's alpha
  local rows = {}
  for y = 0, 15 do
    local bits = 0
    for x = 0, 15 do
      local _, _, _, a = data:getPixel(ox + x, oy + y)
      if a < 0.5 then bits = bits + 2 ^ x end
    end
    rows[y] = bits
  end
  return rows
end
local function maskOf(inst, metatile, budget)
  local map = inst.map
  local record = map and map.renderer and map.renderer.gen3
  if not (record and record.top and record.attributes) or metatile < 0 then return FULL end
  local m = masks[record]
  if not m then m = {}; masks[record] = m end
  local hit = m[metatile]
  if hit ~= nil then return hit end
  local okL, _, layer = pcall(record.attributes, metatile)
  if okL and layer == 0 then m[metatile] = false return false end       -- NORMAL: over the sprite
  if budget.n <= 0 then return nil end                                  -- next frame
  budget.n = budget.n - 1
  local ok, rows = pcall(function()
    if not readCanvas then readCanvas = love.graphics.newCanvas(16, 16, { dpiscale = 1 }) end
    local cols = record.cols or require("src.render.Gen3Tiles").SHEET_COLS
    local q = love.graphics.newQuad((metatile % cols) * 16, floor(metatile / cols) * 16, 16, 16,
                                    record.top:getWidth(), record.top:getHeight())
    love.graphics.push("all")
    love.graphics.setShader()
    love.graphics.setCanvas(readCanvas)
    love.graphics.clear(0, 0, 0, 0)
    love.graphics.setBlendMode("replace")
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(record.top, q, 0, 0)
    love.graphics.pop()
    return Clouds.maskFromData(readCanvas:newImageData(), 0, 0)
  end)
  rows = ok and rows or FULL
  m[metatile] = rows
  return rows
end

-- EmitCloudPiece: the part of the cloud (corner left, top; w x h cells) over
-- (x0, z0)-(x1, z1), at height y, shifted south by shift -> quads[#+1]
function Clouds.piece(quads, left, top, w, h, x0, z0, x1, z1, y, shift)
  x0, x1 = max(x0, left), min(x1, left + w)
  z0, z1 = max(z0, top), min(z1, top + h)
  if x1 <= x0 or z1 <= z0 then return end
  local u0, u1 = (x0 - left) / w, (x1 - left) / w
  local v0, v1 = (z0 - top) / h, (z1 - top) / h
  quads[#quads + 1] = { x0, y, z0 + shift, u0, v0, x1, z1 + shift, u1, v1 }
end

-- EmitCloud: one copy, every water cell under it
function Clouds.emitCloud(quads, r, left, top, w, h, budget)
  for z = floor(top), ceil(top + h) - 1 do
    for x = floor(left), ceil(left + w) - 1 do
      if #quads >= Clouds.MAX_QUADS then return end
      local e, lx, lz = r.instanceAt(r.list, x, z)
      local metatile = e and reflective(r, e, lx, lz)
      if metatile then
        local rows = maskOf(e.inst, metatile, budget)
        if rows then
          local lift, shift = r.reliefAt(r.list, x + 0.5, z + 0.5)
          local y = lift + 0.035
          if rows == FULL then
            Clouds.piece(quads, left, top, w, h, x, z, x + 1, z + 1, y, shift)
          else
            local r0 = 0
            while r0 < 16 do
              local mask = rows[r0]
              local r1 = r0 + 1
              while r1 < 16 and rows[r1] == mask do r1 = r1 + 1 end
              local a = 0
              while a < 16 do
                if floor(mask / 2 ^ a) % 2 == 0 then a = a + 1
                else
                  local b = a + 1
                  while b < 16 and floor(mask / 2 ^ b) % 2 == 1 do b = b + 1 end
                  Clouds.piece(quads, left, top, w, h, x + a / 16, z + r0 / 16, x + b / 16, z + r1 / 16, y, shift)
                  a = b
                end
              end
              r0 = r1
            end
          end
        end
      end
    end
  end
end

local mesh, meshCap
-- the pass: sh = the world shader; r = Render's wfx (list, instanceAt,
-- reliefAt, state, format); tx, tz = the camera's target; wst = Weather3D's
-- state; dt = the frame's seconds.  Returns the quads drawn.
function Clouds.draw(sh, r, tx, tz, wst, dt)
  Clouds.last.quads, Clouds.last.ms = 0, 0
  if not (Clouds.enabled() and wst and wst.name == "SUNNY_CLOUDS") then origin.mapId = nil return 0 end
  local a = Clouds.art()
  if not a then return 0 end
  local t0 = love.timer.getTime()
  local state = r.state
  local okSet, set = pcall(state.reflectiveBehaviours, state)
  r.set = okSet and set or nil
  if not r.set then return 0 end
  -- the map they were made on (kept while the weather goes on across a seam)
  local home
  for _, e in ipairs(r.list) do
    if origin.mapId and e.inst.map and e.inst.map.def and e.inst.map.def.id == origin.mapId then home = e break end
  end
  if not home then
    home = r.list[1]
    origin.mapId = home and home.inst.map and home.inst.map.def and home.inst.map.def.id
    origin.ticks = 0
  end
  if not home then return 0 end
  origin.ticks = origin.ticks + (dt or 0) * 60
  local rec = a.rec
  local w, h = (rec.width or 64) / 16, (rec.height or 64) / 16
  local quads, budget = {}, { n = Clouds.READS_PER_FRAME }
  for _, coord in ipairs(rec.coords) do
    local cx, cz = Clouds.corner({ coord[1] + home.ox, coord[2] + home.oy }, floor(origin.ticks), rec.width)
    Clouds.lattice(cx, cz, w, h, tx, tz, function(left, top)
      Clouds.emitCloud(quads, r, left, top, w, h, budget)
    end)
  end
  local n = #quads
  if n > 0 then
    if not mesh or meshCap < n * 6 then
      meshCap = max(64, n) * 6
      local blank = {}
      for i = 1, meshCap do blank[i] = { 0, 0, 0, 0, 0, 1, 1, 1, 1 } end
      mesh = love.graphics.newMesh(r.format, blank, "triangles", "stream")
    end
    local verts = {}
    for i, q in ipairs(quads) do
      local x0, y, z0, u0, v0, x1, z1, u1, v1 = q[1], q[2], q[3], q[4], q[5], q[6], q[7], q[8], q[9]
      local b = (i - 1) * 6
      verts[b + 1] = { x0, y, z0, u0, v0, 1, 1, 1, 1 }
      verts[b + 2] = { x1, y, z0, u1, v0, 1, 1, 1, 1 }
      verts[b + 3] = { x1, y, z1, u1, v1, 1, 1, 1, 1 }
      verts[b + 4] = { x0, y, z0, u0, v0, 1, 1, 1, 1 }
      verts[b + 5] = { x1, y, z1, u1, v1, 1, 1, 1, 1 }
      verts[b + 6] = { x0, y, z1, u0, v1, 1, 1, 1, 1 }
    end
    mesh:setVertices(verts)
    mesh:setDrawRange(1, n * 6)
    mesh:setTexture(a.img)
    love.graphics.setDepthMode("lequal", false)
    love.graphics.setBlendMode("alpha")
    sh:send("fadeOut", 1 - WaterFx.ALPHA)
    sh:send("shadowOn", 0)
    love.graphics.draw(mesh)
    sh:send("fadeOut", 0)
    love.graphics.setDepthMode("lequal", true)
    love.graphics.setBlendMode("replace")
  end
  Clouds.last.quads, Clouds.last.ms = n, (love.timer.getTime() - t0) * 1000
  return n
end

return Clouds
