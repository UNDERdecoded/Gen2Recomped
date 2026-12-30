-- A map instance's geometry, built the way Emerald 3DS builds a chunk
-- (voxel_mesh_builder.c, voxel_relief.c, voxel_building.c, voxel_tree.c,
-- voxel_sign.c): the ground pass cell by cell, then the trees, then the
-- buildings.  Units are cells (16 px); X east, Y up, Z south; coordinates are
-- MAP-LOCAL (the renderer translates an instance by its origin).
--
-- Three meshes come out, one per texture: the ground on the pair's atlas,
-- the trees on the tree sheet, and the buildings on the layout's page.
-- Shading is baked per vertex exactly as the 3DS bakes it: the drawn face
-- constants, the sun's facing term, and outdoors a cast-shadow ray marched
-- toward a fixed north-west sun against the trees' crowns, the models'
-- heights and the drawn relief.

local V = ...
local Data = V.require("Data")
local Atlas = V.require("Atlas")
local Generic = V.require("Generic")
local Trees = V.require("Trees")
local Bin = V.require("Bin")

local Builder = {}

local floor, max, min, sqrt = math.floor, math.max, math.min, math.sqrt

local FORMAT = {
  { "VertexPosition", "float", 3 },
  { "VertexTexCoord", "float", 2 },
  { "VertexColor", "byte", 4 },
}
Builder.FORMAT = FORMAT

-- face shades (voxel_mesh_builder.h)
local SHADE_TOP, SHADE_SOUTH, SHADE_NORTH, SHADE_WEST, SHADE_EAST = 1.00, 0.60, 0.50, 0.65, 0.55

-- the default sun (gVoxelSun) and the light model (voxel_lighting.c)
local SUN_DX, SUN_DZ, AMBIENT = 0.85, 0.55, 0.70
-- e3ds16: SHADOW QUALITY HIGH (lib/Shadow.lua): no baked rays, HIGH's ambient
-- (0.62) for this build; AMBIENT is set per build (and per live patch)
local Shadow = V.require("Shadow")                                   -- e3ds16
local CutDiag = V.require("CutDiag")                                 -- e3ds26: cut tiles along their diagonals
local Belt = V.require("Belt")                                       -- e3ds28: the belt's levels (3410f93)

-- Emerald metatile behaviours the ground pass asks about
local WATER = { [0x10] = true, [0x11] = true, [0x12] = true, [0x14] = true, [0x15] = true,
                [0x16] = true, [0x17] = true, [0x18] = true, [0x19] = true, [0x1A] = true,
                [0x22] = true, [0x28] = true, [0x2A] = true, [0x2B] = true, [0x50] = true,
                [0x51] = true, [0x52] = true, [0x53] = true }
local MB_COUNTER = 0x80
-- the behaviours Emerald 3DS stands up as a television (BehaviorShape):
-- PC, cable box, television, secret base PC
local FURNITURE = { [0x83] = true, [0x84] = true, [0x86] = true, [0xB0] = true }

-- ------------------------------------------------------------ buffers --

local function newBuf() return { n = 0 } end

-- e3ds11: THE LEAN of the faces (voxel_relief.h VoxelRelief_Lean, settings.txt
-- voxel_face_lean, upstream default 0.75).  The drawing is the 45-degree view
-- (a point h up stands h further south); then the world is sheared: a point
-- h up in the world is drawn lean * h further NORTH, so every south face a
-- level tall falls back over `lean` of a tile.  The relief's own points lean
-- each by its own height (VoxelBuilder.slope); what stands on the ground (a
-- tree, a model, a sign, a walker) does not lean, it moves north whole with
-- the ground under its foot (VoxelBuilder_StretchZ: lean x (base + lift)).
-- Each vertex carries the height it leans by ([10]); toMesh applies it.
local LEAN = 0                                                       -- e3ds11: this build's lean
local leanFoot = nil                                                 -- e3ds11: nil = the slope (own height)
Builder.LEAN_KEY = "facelean"                                        -- e3ds11: the mod option, percent
Builder.LEAN_DEFAULT = "75"                                          -- e3ds11: VOXEL_RELIEF_LEAN_DEFAULT
function Builder.leanValue()                                         -- e3ds11
  local env = tonumber(os.getenv("E3DS_LEAN") or "")                 -- (as upstream's VOXEL_LEAN host switch)
  local n = env
  if not n then
    local options = V.mod and V.mod.options
    local value = options and options.get and options:get(Builder.LEAN_KEY)
    n = tonumber(value or Builder.LEAN_DEFAULT) or 0
  end
  return n < 0 and 0 or (n > 100 and 1 or n / 100)
end

local function vert(buf, x, y, z, u, v, s, foot, placed)
  local c = s > 1 and 1 or (s < 0 and 0 or s)
  buf.n = buf.n + 1
  -- e3ds11: [10] the height it leans by; [11] a z already placed (the steps)
  buf[buf.n] = { x, y, z, u, v, c, c, c, 1, foot or leanFoot or y, placed }
end

local function tri(buf, a, b, c)
  vert(buf, a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8])         -- e3ds11: [7] own foot, [8] placed z
  vert(buf, b[1], b[2], b[3], b[4], b[5], b[6], b[7], b[8])
  vert(buf, c[1], c[2], c[3], c[4], c[5], c[6], c[7], c[8])
end

local function quad(buf, a, b, c, d)
  tri(buf, a, b, c)
  tri(buf, a, c, d)
end

-- Where a map's points are drawn north-south (voxel_relief.c, dev): as far
-- south as they stand high in the world, so the map's base counts as well
-- as its relief, and through its south seam's ease.  Set for one build.
local zMap = nil

local function toMesh(buf)
  if buf.n == 0 then return nil end
  buf.n = nil
  if zMap then
    for i = 1, #buf do
      local b = buf[i]
      b[3] = b[11] or (zMap(b[3]) - LEAN * (b[10] or b[2]))          -- e3ds11: and the lean
      b[10], b[11] = nil, nil
    end
  else
    for i = 1, #buf do buf[i][10], buf[i][11] = nil, nil end         -- e3ds11
  end
  local ok, mesh = pcall(love.graphics.newMesh, FORMAT, buf, "triangles", "static")
  return ok and mesh or nil
end

-- --------------------------------------------------------------- light --

local function faceTerm(nx, ny, nz)
  local len = sqrt(nx * nx + ny * ny + nz * nz)
  if len < 1e-9 then return 1 end
  local f = (ny - SUN_DX * nx - SUN_DZ * nz) / len
  if f <= 0 then return AMBIENT end
  if f >= 1 then return 1 end
  return AMBIENT + (1 - AMBIENT) * f
end
Builder.faceTerm = faceTerm

-- The model shade (VoxelLighting_ModelShade): the stored drawn shade says
-- which side of an inconsistently wound triangle is the outside.
local function modelShade(ax, ay, az, bx, by, bz, cx, cy, cz, drawn)
  local ux, uy, uz = bx - ax, by - ay, bz - az
  local vx, vy, vz = cx - ax, cy - ay, cz - az
  local nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
  local flip
  if math.abs(drawn - 0.90) < 0.02 then flip = false
  elseif math.abs(drawn - 0.80) < 0.02 then flip = nx > 0
  elseif math.abs(drawn - 0.72) < 0.02 then flip = nx < 0
  elseif math.abs(drawn - 0.66) < 0.02 then flip = ny + nz > 0
  else flip = ny + nz < 0 end
  if flip then nx, ny, nz = -nx, -ny, -nz end
  return faceTerm(nx, ny, nz)
end

-- ---------------------------------------------------------------- trees --

-- VoxelTree_Part: -1 none, 0..3 large-tree quadrant (row*2+col), 4 small,
-- 5 long grass, 6 a 3x3 tree's trunk row.  e3ds12: dev 3410f93's trees
-- (lib/TreeArt.lua); `sec` the map's secondary tileset, `full` the whole
-- 3410f93 tree sheet is there (else b198c08's trees only)
local TreeArt = V.require("TreeArt")                                     -- e3ds12
local function treePart(sec, id, full) return TreeArt.part(sec, id, full) end        -- e3ds12
local function treeGround(sec, id, full) return TreeArt.ground(sec, id, full) end    -- e3ds12
Builder.treePart, Builder.treeGround = treePart, treeGround

-- ------------------------------------------------------------ the build --

-- e3ds11: a plain face (voxel_relief.c PlainFace): every column falls from the
-- north row to the south row by the same amount > 0, rows level, evenly spaced
-- (the test the generator lists STEP cells by, checked again at run time).
function Builder.plainFace(g)
  local fall = g[0] - g[20]
  local step = (fall - fall % 4) / 4
  if fall <= 0 or step * 4 ~= fall then return false end
  for j = 0, 4 do
    for i = 0, 4 do if g[j * 5 + i] ~= g[0] - j * step then return false end end
  end
  return true
end

-- e3dsaud1: the layout a map is drawn from now: a script's setmaplayoutindex
-- (the engine's map.gen3LayoutOverride: Route 111 without the Mirage Tower,
-- Sootopolis' legends layout, Route 130's Mirage Island) when the bake holds
-- that layout, else the header's -- as upstream's voxel_world.c sLayoutSwaps.
function Builder.layoutOf(map)
  local def = map and map.def
  local over = map and tonumber(map.gen3LayoutOverride)
  if over and Data.layouts and Data.layouts[over] then return over end
  return def and def.layoutId
end

-- small1: is the map built (and lit) as outdoors?  The engine's maps.lua
-- spells the types without the prefix ("INDOOR", "SECRET_BASE"), so the old
-- tests (== "MAP_TYPE_INDOOR" only) never matched and an indoor layout listed
-- in relief_fixes.json "open_air" would have been lit as outdoors.  Emerald
-- 3DS's rule (voxel_world.c / ctr_voxel.c: indoor = MAP_TYPE_INDOOR ||
-- MAP_TYPE_SECRET_BASE, lighting = !indoor): a room is never lit as outdoors;
-- "open_air" lifts only a cave (Navel Rock's top) to the sun and HIGH's shadow
-- map.  The ROM types Faraway Island, Birth Island and Navel Rock's foot as
-- INDOOR: they stay rooms (as before, and as upstream).
-- Builder.SMALL1 = false (or E3DS_SMALL1=0): the old tests.
Builder.SMALL1 = os.getenv("E3DS_SMALL1") ~= "0"                    -- small1
function Builder.outdoorFor(def, layout)                             -- small1
  def = def or {}
  local room
  if Builder.SMALL1 then room = Belt.indoorType(def.mapType)
  else room = def.mapType == "MAP_TYPE_INDOOR" end
  local outdoor = def.outdoor ~= false and not room
  if def.outdoor == false then outdoor = false end
  -- e3ds26: a cave under the open sky (relief_fixes.json "open_air", Navel
  -- Rock's top) is built as any map outdoors: the baked sun, HIGH's shadow
  -- map (ctr_voxel.c: lighting = !indoor; the map only for !Underground)
  if not outdoor and not room and Data.openAir(layout)
     and os.getenv("E3DS_OPENAIR26") ~= "0" then outdoor = true end -- e3ds26
  return outdoor
end

-- `map` is the engine's Map (blockAt, def, renderer); returns the instance
-- record the renderer draws, or nil when the map cannot be built.
function Builder.build(map)
  local def = map and map.def
  local layout = Builder.layoutOf(map)                               -- e3dsaud1 (was def.layoutId)
  if not layout then return nil end
  local atlas = Atlas.forMap(map)
  if not atlas then return nil end
  local L = Data.layouts and Data.layouts[layout] or {}
  local W, H = def.width or 0, def.height or 0
  local outdoor = Builder.outdoorFor(def, layout)                    -- small1 (was the inline MAP_TYPE_INDOOR tests below)
  local trees = outdoor and L.primary == "gTileset_General"
  local dewford = L.secondary == "gTileset_Dewford"
  local sec = L.secondary                                            -- e3ds12
  local fullTrees = trees and Trees.full() or false                  -- e3ds12: the 3410f93 sheet
  Generic.checkOverride(layout)
  local RL = Data.reliefLayout(layout)
  local base = RL and RL.base or 0
  local record = atlas.record
  local lean = Builder.leanValue()                                   -- e3ds11: built with this lean
  LEAN, leanFoot = lean, nil
  local high = outdoor and Shadow.high() or false                    -- e3ds16: HIGH: the shadow map casts
  AMBIENT = high and Shadow.AMBIENT_HIGH or Shadow.AMBIENT_LOW       -- e3ds16

  local function block(x, y)
    if x < 0 or y < 0 or x >= W or y >= H then return nil end
    local ok, id = pcall(map.blockAt, map, x, y)
    return ok and id or nil
  end
  local function behaviour(id)
    local t = record.tiles
    if not (t and t.attributes) then return 0 end
    local ok, b = pcall(t.attributes, t, id)
    return ok and b or 0
  end
  local function variantFits(var) return Atlas.variantFits(var, layout) end
  Data.setLiveBlock(layout, block)   -- e3dsint1: VXB9 placements' conditions read this map's blocks

  -- a map Emerald 3DS has not modelled: stood up here (lib/Generic.lua)
  local fortree = outdoor and L.secondary == "gTileset_Fortree"
  Data.generic[layout] = nil
  local cave = def.mapType == "UNDERGROUND" or def.mapType == "MAP_TYPE_UNDERGROUND"
  if Generic.applies(layout, fortree, cave) then
    local okG, cells = pcall(Generic.build, layout, W, H, {
      block = block, behaviour = behaviour,
      walkable = function(x, y)
        local ok, w = pcall(map.isWalkableCell, map, x, y)
        return ok and w or false
      end,
      owned = function(x, y, id) return Data.buildingCell(layout, x, y, id, variantFits) ~= nil end,
      fortree = fortree,
      roleAt = Generic.pyramidRoles(map, W, H),
      inPlaceWalls = def.id == "MAP_G26_N26",
      elevation = def.elevationCells and function(x, y)
        if x < 0 or y < 0 or x >= W or y >= H then return 0 end
        return def.elevationCells[y * W + x + 1] or 0
      end or nil,
    })
    if okG then Data.generic[layout] = cells else V.log("generic relief failed: %s", tostring(cells)) end
  end

  local function cellLift(x, y)
    local g, d = Data.reliefCell(layout, x, y)
    if not g then return 0, 0 end
    return g[12] / 16, d[12] / 16
  end

  -- ---------------------------------------------- casters (outdoor sun) --
  local caster = {}         -- y*1024+x -> function(px, py, pz) occludes
  local function addCaster(x, y, f) caster[y * 1024 + x] = f end
  local buildingTop = {}

  for y = 0, H - 1 do
    for x = 0, W - 1 do
      local id = block(x, y)
      if id then
        local ground, top = Data.buildingCell(layout, x, y, id, variantFits)
        if ground then
          local lift = cellLift(x, y)
          buildingTop[y * 1024 + x] = true
          local roof = base + lift + top
          addCaster(x, y, function(_, py) return py < roof end)
        elseif trees then
          local p = treePart(sec, id, fullTrees)                    -- e3ds12
          local cx, cy, cz, rx, ry, rz
          if p >= 0 then cx, cy, cz, rx, ry, rz = TreeArt.caster(sec, id, p, x, y, fullTrees) end   -- e3ds12
          if cx then                                                 -- e3ds12 (long grass casts none)
            local lift = cellLift(x, y)
            cy = cy + base + lift
            addCaster(x, y, function(px, py, pz)
              local a, b, c = (px - cx) / rx, (py - cy) / ry, (pz - cz) / rz
              return a * a + b * b + c * c < 1
            end)
          end
        end
      end
    end
  end
  if RL and RL.drawn then
    for y = 0, H - 1 do
      for x = 0, W - 1 do
        if not caster[y * 1024 + x] then
          local g = Data.reliefCell(layout, x, y)
          if g then
            addCaster(x, y, function(px, py, pz)
              local fx, fy = (px - x) * 4, (pz - y) * 4
              local i, j = min(3, floor(fx)), min(3, floor(fy))
              fx, fy = fx - i, fy - j
              local a = g[j * 5 + i] * (1 - fx) + g[j * 5 + i + 1] * fx
              local b = g[(j + 1) * 5 + i] * (1 - fx) + g[(j + 1) * 5 + i + 1] * fx
              return py < base + (a * (1 - fy) + b * fy) / 16
            end)
          end
        end
      end
    end
  end

  local function occluded(px, py, pz)
    local f = caster[floor(pz) * 1024 + floor(px)]
    return f ~= nil and px >= 0 and pz >= 0 and px < W and pz < H and f(px, py, pz)
  end
  local function lit(px, py, pz)
    if high then return true end                                     -- e3ds16: HIGH casts no ray
    for s = 1, 32 do
      local t = s / 4
      if occluded(px - SUN_DX * t, py + t + 0.08, pz - SUN_DZ * t) then return false end
    end
    return true
  end
  -- VoxelLighting_Sample: sun or ambient, times the contact darkening
  local function sample(px, py, pz)
    if not outdoor then return 1 end
    local contact = 1
    if py - base <= 0.41 then
      local n = 0
      if occluded(px + 0.28, py + 0.3, pz) then n = n + 1 end
      if occluded(px - 0.28, py + 0.3, pz) then n = n + 1 end
      if occluded(px, py + 0.3, pz + 0.28) then n = n + 1 end
      if occluded(px, py + 0.3, pz - 0.28) then n = n + 1 end
      contact = 1 - 0.035 * n
    end
    return (lit(px, py, pz) and 1 or AMBIENT) * contact
  end

  local ground, treeBuf, buildBuf = newBuf(), newBuf(), newBuf()
  local shadowBuf = newBuf()                                         -- e3ds16: HIGH's turned crowns

  -- A flat top, each corner lit by its own sample: the soft-edged shadow.
  local function top(buf, x, z, y, u0, v0, u1, v1, inset, shift)
    inset, shift = inset or 0, shift or 0
    local x0, x1, z0, z1 = x + inset, x + 1 - inset, z + inset + shift, z + 1 - inset + shift
    local function c(px, pz, u, v)
      return { px, y, pz, u, v, outdoor and sample(px, y, pz) or SHADE_TOP }
    end
    quad(buf, c(x0, z0, u0, v0), c(x1, z0, u1, v0), c(x1, z1, u1, v1), c(x0, z1, u0, v1))
  end

  -- an upright face, lit by the sun's facing term only
  local function wall(buf, p, shadeConst, nx, nz)
    local s = outdoor and (faceTerm(nx, 0, nz) * (lit(
      (p[1][1] + p[3][1]) / 2 + nx * 0.05, (p[1][2] + p[3][2]) / 2, (p[1][3] + p[3][3]) / 2 + nz * 0.05)
      and 1 or AMBIENT)) or shadeConst
    for i = 1, 4 do p[i][6] = s end
    quad(buf, p[1], p[2], p[3], p[4])
  end

  local function uvOf(id) return Atlas.uv(atlas, id) end

  -- ------------------------------------------------------- voxel signs --
  -- VoxelSign_EmitSign: the opaque pixels of the mask as a 2 px board, each
  -- pixel row merged into runs, faces only where the neighbour pixel is empty.
  local emitSign0
  local function emitSign(rec, x, y, lift, shift)                    -- e3ds11: a sign stands, it does not lean
    leanFoot = base + lift
    emitSign0(rec, x, y, lift, shift)
    leanFoot = nil
  end
  emitSign0 = function(rec, x, y, lift, shift)
    local u0, v0, u1, v1 = uvOf(block(x, y) or 0)
    if not u0 then return end
    local rows, uvRow = {}, {}
    local du, dv = (u1 - u0) / 16, (v1 - v0) / 16
    local wz = y
    if rec.hasHead and y > 0 then
      local hu0, hv0 = uvOf(block(x, y - 1) or 0)
      if hu0 then
        for r = 0, 15 do rows[r] = rec.head[r]; uvRow[r] = { hu0, hv0 + r * dv } end
        for r = 0, 15 do rows[r + 16] = rec.rows[r]; uvRow[r + 16] = { u0, v0 + r * dv } end
        wz = y - 1
      end
    end
    if not rows[0] then
      for r = 0, 15 do rows[r] = rec.rows[r]; uvRow[r] = { u0, v0 + r * dv } end
    end
    local n = #rows + 1
    local maxY = 0
    for r = 0, n - 1 do if rows[r] ~= 0 then maxY = r end end
    local depth = 2 / 16
    local za = wz + floor(maxY / 8) * 0.5 + 0.25 - depth * 0.5 + shift
    local zb = za + depth
    local light = outdoor and sample(x + 0.5, base + lift + 0.5, wz + 0.5 + shift) or 1
    local function bit(r, c)
      if r < 0 or r >= n or c < 0 or c > 15 then return false end
      return floor(rows[r] / 2 ^ c) % 2 == 1
    end
    for r = 0, n - 1 do
      local c = 0
      while c <= 15 do
        if bit(r, c) then
          local c1 = c
          while c1 + 1 <= 15 and bit(r, c1 + 1) do c1 = c1 + 1 end
          local ya = base + lift + (maxY - r) / 16
          local yb = ya + 1 / 16
          local xa, xb = x + c / 16, x + (c1 + 1) / 16
          local ru, rv = uvRow[r][1], uvRow[r][2]
          local ua, ub, va, vb = ru + c * du, ru + (c1 + 1) * du, rv, rv + dv
          local function s(k) return light > AMBIENT and light * k or light * min(k, 1) end
          -- front (south) and back (north)
          quad(ground, { xa, ya, zb, ua, vb, s(1) }, { xb, ya, zb, ub, vb, s(1) },
                       { xb, yb, zb, ub, va, s(1) }, { xa, yb, zb, ua, va, s(1) })
          quad(ground, { xb, ya, za, ua, vb, s(0.68) }, { xa, ya, za, ub, vb, s(0.68) },
                       { xa, yb, za, ub, va, s(0.68) }, { xb, yb, za, ua, va, s(0.68) })
          -- the run's two ends
          quad(ground, { xa, ya, za, ua, vb, s(0.78) }, { xa, ya, zb, ua, vb, s(0.78) },
                       { xa, yb, zb, ua, va, s(0.78) }, { xa, yb, za, ua, va, s(0.78) })
          quad(ground, { xb, ya, zb, ub, vb, s(0.78) }, { xb, ya, za, ub, vb, s(0.78) },
                       { xb, yb, za, ub, va, s(0.78) }, { xb, yb, zb, ub, va, s(0.78) })
          -- top and bottom, pixel by pixel where the row above / below is empty
          for k = c, c1 do
            local pu, pu1 = ru + k * du, ru + (k + 1) * du
            local px0, px1 = x + k / 16, x + (k + 1) / 16
            if not bit(r - 1, k) then
              quad(ground, { px0, yb, za, pu, va, s(1) }, { px1, yb, za, pu1, va, s(1) },
                           { px1, yb, zb, pu1, vb, s(1) }, { px0, yb, zb, pu, vb, s(1) })
            end
            if not bit(r + 1, k) then
              quad(ground, { px0, ya, zb, pu, vb, s(0.55) }, { px1, ya, zb, pu1, vb, s(0.55) },
                           { px1, ya, za, pu1, va, s(0.55) }, { px0, ya, za, pu, va, s(0.55) })
            end
          end
          c = c1 + 1
        else
          c = c + 1
        end
      end
    end
  end

  -- ------------------------------------------------------------ relief --
  local function emitRelief(x, y, g, d, id, dl, ref, buf, uv, cutRows)   -- e3ds11: ref = a ledge's lean heights
    -- e3ds14: buf/uv: another buffer and texture (a trunk's ground on the
    -- relief, VoxelMesh_ReliefGround: the trees' sheet into the tree buffer)
    -- e3ds26: cutRows: the cut tile's background rows -- its quads cut along
    -- the rock's straight diagonals (EmitReliefUV / EmitCutQuad)
    local u0, v0, u1, v1
    if uv then u0, v0, u1, v1 = uv[1], uv[2], uv[3], uv[4] else u0, v0, u1, v1 = uvOf(id) end   -- e3ds14
    if not u0 then return end
    local ground = buf or ground                                     -- e3ds14
    local base = base + (dl or 0)
    local cd = cutRows and CutDiag.on() and CutDiag.diagonals(cutRows) or nil   -- e3ds26
    if cd and cd.count == 0 then cd = nil end                        -- e3ds26
    local slope = false
    for i = 1, 24 do if g[i] ~= g[0] or d[i] ~= d[0] then slope = true break end end
    if not slope then
      local h, dz = base + g[0] / 16, d[0] / 16
      if cd then                                                     -- e3ds26: kWhole cut
        local function c(px, pz, u, v) return { px, h, pz, u, v, outdoor and sample(px, h, pz) or SHADE_TOP } end
        CutDiag.quad(quad, tri, ground, c(x, y + dz, u0, v0), c(x + 1, y + dz, u1, v0),
                     c(x + 1, y + 1 + dz, u1, v1), c(x, y + 1 + dz, u0, v1),
                     { { 0, 0 }, { 16, 0 }, { 16, 16 }, { 0, 16 } }, cd)
        return
      end
      top(ground, x, y, h, u0, v0, u1, v1, 0, dz)
      return
    end
    -- per-lattice-point light: the slope's own facing over +-2 points
    local shade = {}
    for c = 0, 4 do
      for a = 0, 4 do
        local i = c * 5 + a
        local px, py, pz = x + a / 4, base + g[i] / 16, y + c / 4 + d[i] / 16
        if outdoor then
          local aL, aR = max(0, a - 2), min(4, a + 2)
          local cU, cD = max(0, c - 2), min(4, c + 2)
          local hu = (g[c * 5 + aR] - g[c * 5 + aL]) / 16 / ((aR - aL) / 4)
          local hv = (g[cD * 5 + a] - g[cU * 5 + a]) / 16 / ((cD - cU) / 4)
          local f = faceTerm(-hu, 1 + hv, -hv)
          shade[i] = (lit(px, py, pz) and f or AMBIENT)
        else
          shade[i] = 1
        end
      end
    end
    local DI, DJ = { 0, 1, 1, 0 }, { 0, 0, 1, 1 }
    for j = 0, 3 do
      for i = 0, 3 do
        local p = {}
        for k = 1, 4 do
          local a, c = i + DI[k], j + DJ[k]
          local idx = c * 5 + a
          p[k] = { x + a / 4, base + g[idx] / 16, y + c / 4 + d[idx] / 16,
                   u0 + (u1 - u0) * a / 4, v0 + (v1 - v0) * c / 4, shade[idx], ref and ref[idx] }
        end
        if cd then                                                   -- e3ds26: EmitCutQuad
          local px = {}
          for k = 1, 4 do px[k] = { 4 * (i + DI[k]), 4 * (j + DJ[k]) } end
          if g[j * 5 + i] == g[(j + 1) * 5 + i + 1] and g[j * 5 + i + 1] ~= g[(j + 1) * 5 + i] then
            CutDiag.quad(quad, tri, ground, p[2], p[3], p[4], p[1], { px[2], px[3], px[4], px[1] }, cd)
          else
            CutDiag.quad(quad, tri, ground, p[1], p[2], p[3], p[4], px, cd)
          end
        elseif g[j * 5 + i] == g[(j + 1) * 5 + i + 1] and g[j * 5 + i + 1] ~= g[(j + 1) * 5 + i] then
          quad(ground, p[2], p[3], p[4], p[1])
        else
          quad(ground, p[1], p[2], p[3], p[4])
        end
      end
    end
  end

  -- Cliff walls on the south, west and east edges where this cell's lattice
  -- edge stands above the neighbour's (EmitCliffWalls, first version: the
  -- face metatile on the south, the cell's own art down the sides).
  local function emitCliffs(x, y, g, d, id)
    local cut = Data.cutAt(layout, x, y)
    local faceId = (cut and cut.wall < 0xFFFE) and cut.wall or id
    local fu0, fv0, fu1, fv1 = uvOf(faceId)
    local u0, v0, u1, v1 = uvOf(id)
    if not (fu0 and u0) then return end
    -- south
    local gs, ds = Data.reliefCell(layout, x, y + 1)
    for a = 0, 3 do
      local i0, i1 = 20 + a, 21 + a
      local n0 = gs and gs[a] or 0
      local n1 = gs and gs[a + 1] or 0
      local drop = max(g[i0] - n0, g[i1] - n1) / 16
      -- (a stood-up map closes its last row too: nothing south covers it)
      if drop > 0.01 and (y + 1 < H or Data.generic[layout]) then
        local nd0, nd1 = ds and ds[a] or 0, ds and ds[a + 1] or 0
        local xa, xb = x + a / 4, x + (a + 1) / 4
        local vSpan = (fv1 - fv0) * min(1, drop)
        local ua, ub = fu0 + (fu1 - fu0) * a / 4, fu0 + (fu1 - fu0) * (a + 1) / 4
        wall(ground, {
          { xa, base + n0 / 16, y + 1 + nd0 / 16, ua, fv0 + vSpan, 0 },
          { xb, base + n1 / 16, y + 1 + nd1 / 16, ub, fv0 + vSpan, 0 },
          { xb, base + g[i1] / 16, y + 1 + d[i1] / 16, ub, fv0, 0 },
          { xa, base + g[i0] / 16, y + 1 + d[i0] / 16, ua, fv0, 0 } }, SHADE_SOUTH, 0, 1)
      end
    end
    -- west and east: the drawing's edge column hung down
    for side = 0, 1 do
      local nx = side == 0 and x - 1 or x + 1
      local gn, dn = Data.reliefCell(layout, nx, y)
      local col, ncol = side == 0 and 0 or 4, side == 0 and 4 or 0
      local eu = side == 0 and (u0 + (u1 - u0) / 32) or (u1 - (u1 - u0) / 32)
      for c = 0, 3 do
        local i0, i1 = c * 5 + col, (c + 1) * 5 + col
        local n0 = gn and gn[c * 5 + ncol] or 0
        local n1 = gn and gn[(c + 1) * 5 + ncol] or 0
        if max(g[i0] - n0, g[i1] - n1) > 1 and nx >= 0 and nx < W then
          local px = side == 0 and x or x + 1
          local va, vb = v0 + (v1 - v0) * c / 4, v0 + (v1 - v0) * (c + 1) / 4
          local nd0, nd1 = dn and dn[c * 5 + ncol] or 0, dn and dn[(c + 1) * 5 + ncol] or 0
          wall(ground, {
            { px, base + n0 / 16, y + c / 4 + nd0 / 16, eu, va, 0 },
            { px, base + n1 / 16, y + (c + 1) / 4 + nd1 / 16, eu, vb, 0 },
            { px, base + g[i1] / 16, y + (c + 1) / 4 + d[i1] / 16, eu, vb, 0 },
            { px, base + g[i0] / 16, y + c / 4 + d[i0] / 16, eu, va, 0 } },
            side == 0 and SHADE_WEST or SHADE_EAST, side == 0 and -1 or 1, 0)
        end
      end
    end
  end

  -- ------------------------------------------- the lean's cells (e3ds11) --
  local function zmap(z) return Data.stretchZ(layout, z) + base end

  local plainFace = Builder.plainFace

  -- VoxelRelief_Steps: the cell's STEP risers mask (bit r = pixel row r, 0 north)
  -- when the bake lists it, its lattice is still a plain face and the lean is on.
  local function stepRisers(x, y, g)
    if LEAN <= 0 or not g then return nil end
    local mask = Data.stepMask(layout, x, y)
    if not mask or mask == 0 or not plainFace(g) then return nil end
    return mask
  end

  -- EmitSteps (voxel_mesh_builder.c): a plain face listed as stairs drawn as
  -- treads and risers along the leant slope -- each run of tread rows a level
  -- strip taking its share of the slope's depth, each run of riser rows a
  -- vertical strip taking its share of the fall; both ends the lattice's own
  -- edge points, so a flight meets the ground and the next cell exactly.  The
  -- sides close the steps to the slope's line where the cell beside is not a
  -- step cell drawn alike.  Points are placed (drawn) z.  False: the ramp.
  local function emitSteps(x, y, g, d, id, risers)
    local nR = 0
    for r = 0, 15 do if floor(risers / 2 ^ r) % 2 == 1 then nR = nR + 1 end end
    local nT = 16 - nR
    if nR == 0 or nT == 0 then return false end
    for j = 0, 4 do
      for i = 0, 4 do
        if d[j * 5 + i] ~= d[j * 5] or g[j * 5 + i] ~= g[j * 5]
           or 4 * d[j * 5] ~= d[0] * (4 - j) + d[20] * j then return false end
      end
    end
    local u0, v0, u1, v1 = uvOf(id)
    if not u0 then return false end
    local hN, hS = base + g[0] / 16, base + g[20] / 16
    local zN, zS = y + d[0] / 16, y + 1 + d[20] / 16
    local pN, pS = zmap(zN) - LEAN * hN, zmap(zS) - LEAN * hS
    local fall, depth = hN - hS, pS - pN
    if fall <= 1e-4 or depth <= 1e-4 then return false end
    -- the profile's corners, north to south
    local pt, isRiser = { { p = pN, h = hN, v = 0 } }, {}
    local tc, rc, r = 0, 0, 0
    while r < 16 do
      local ri = floor(risers / 2 ^ r) % 2 == 1
      local e = r
      while e < 16 and (floor(risers / 2 ^ e) % 2 == 1) == ri do e = e + 1 end
      if ri then rc = rc + e - r else tc = tc + e - r end
      isRiser[#isRiser + 1] = ri
      pt[#pt + 1] = { h = rc == nR and hS or hN - fall * rc / nR,
                      p = tc == nT and pS or pN + depth * tc / nT, v = e / 16 }
      r = e
    end
    -- the old-space z under a placed point (for the sun only)
    local function oldZ(p) return zN + (zS - zN) * (p - pN) / depth end
    local function light(px, py, p, k)
      return outdoor and sample(px, py, oldZ(p)) * (k or 1) or (k and SHADE_SOUTH or SHADE_TOP)
    end
    for k = 1, #isRiser do
      local a, c = pt[k], pt[k + 1]
      local va, vc = v0 + (v1 - v0) * a.v, v0 + (v1 - v0) * c.v
      if not isRiser[k] then
        quad(ground, { x, a.h, 0, u0, va, light(x, a.h, a.p), nil, a.p },
                     { x + 1, a.h, 0, u1, va, light(x + 1, a.h, a.p), nil, a.p },
                     { x + 1, c.h, 0, u1, vc, light(x + 1, c.h, c.p), nil, c.p },
                     { x, c.h, 0, u0, vc, light(x, c.h, c.p), nil, c.p })
      else
        -- a south wall, upright at its run's placed z
        local zr = k == #isRiser and c.p or a.p
        local s = outdoor and faceTerm(0, 0, 1) * (lit(x + 0.5, (a.h + c.h) / 2, oldZ(zr) + 0.05) and 1 or AMBIENT) or SHADE_SOUTH
        quad(ground, { x, c.h, 0, u0, vc, s, nil, zr }, { x + 1, c.h, 0, u1, vc, s, nil, zr },
                     { x + 1, a.h, 0, u1, va, s, nil, zr }, { x, a.h, 0, u0, va, s, nil, zr })
      end
    end
    -- the sides: between the staircase and the slope's line, in the plane of
    -- the cell's edge, where the cell beside it is not steps drawn alike
    -- (cut along each tread into the strip over or under the line)
    for side = 0, 1 do
      local nx = side == 0 and x - 1 or x + 1
      local edge, other = side == 0 and 0 or 4, side == 0 and 4 or 0
      local gn, dn = Data.reliefCell(layout, nx, y)
      local alike = gn ~= nil and nx >= 0 and nx < W and stepRisers(nx, y, gn) == risers
      for j = 0, 4 do
        if not alike then break end
        alike = gn[j * 5 + other] == g[j * 5 + edge] and dn[j * 5 + other] == d[j * 5 + edge]
      end
      if not alike then
        local xe = side == 0 and x or x + 1
        local ue = side == 0 and (u0 + (u1 - u0) / 32) or (u1 - (u1 - u0) / 32)
        local sh = outdoor and faceTerm(side == 0 and -1 or 1, 0, 0) or (side == 0 and SHADE_WEST or SHADE_EAST)
        local function L(p) return hN - fall * (p - pN) / depth end
        local function V(p) return v0 + (v1 - v0) * (p - pN) / depth end
        local function piece(pa, pb, h)
          if pb - pa < 1e-6 then return end
          quad(ground, { xe, h, 0, ue, V(pa), sh, nil, pa }, { xe, h, 0, ue, V(pb), sh, nil, pb },
                       { xe, L(pb), 0, ue, V(pb), sh, nil, pb }, { xe, L(pa), 0, ue, V(pa), sh, nil, pa })
        end
        for k = 1, #isRiser do
          if not isRiser[k] then
            local a, c, h = pt[k], pt[k + 1], pt[k].h
            local fa, fc = h - L(a.p), h - L(c.p)
            if fa * fc < 0 then
              local pm = a.p + (c.p - a.p) * fa / (fa - fc)
              piece(a.p, pm, h); piece(pm, c.p, h)
            else
              piece(a.p, c.p, h)
            end
          end
        end
      end
    end
    return true
  end

  -- LedgeCell / LedgeRef: a ledge keeps its drawn shape under the lean -- its
  -- cell leans by each column's line from its north point to its south point
  -- instead of each point's own height (C's leanRef; the neighbours' edge
  -- matching and the side stitches are not ported).
  local function ledgeRole(x, y)
    return x >= 0 and y >= 0 and x < W and y < H and Data.roleAt(layout, x, y) == Data.ROLE.LEDGE
  end
  -- e3ds17: the neighbours' edge matching (voxel_mesh_builder.c 2467-2640:
  -- LedgeStraight / LedgeTurn / LedgeEdges / LedgeRowOwn / LedgeRef): a row
  -- shared with another ledge cell where the ledge turns leans as one, at its
  -- highest point (Route 112 (17, 43)), unless LedgeRowOwn finds the inner
  -- corner where it must lean by its own heights after all (Granite Cave 1F
  -- (13, 9)).  E3DS_LEDGE17=0: the e3ds11 column lines only (A/B).
  local LEDGE17 = os.getenv("E3DS_LEDGE17") ~= "0"                   -- e3ds17
  local function ledgeCell(x, y)                                     -- e3ds17: LedgeCell
    return ledgeRole(x, y) or ((ledgeRole(x - 1, y) or ledgeRole(x + 1, y)) and (ledgeRole(x, y - 1) or ledgeRole(x, y + 1)))
  end
  local function ledgeLattice(x, y)                                  -- e3ds17: LedgeLattice (this map's cells only)
    if x < 0 or y < 0 or x >= W or y >= H then return nil end
    return (Data.reliefCell(layout, x, y))
  end
  local function ledgeStraight(g)                                    -- e3ds17: LedgeStraight
    for k = 5, 24 do if g[k] ~= g[k % 5] then return false end end
    return true
  end
  local function ledgeTurn(x, y, g, d)                               -- e3ds17: LedgeTurn
    local ny = y + (d == 0 and -1 or 1)
    local o = ledgeLattice(x, ny)
    return o ~= nil and ledgeCell(x, ny) and not (ledgeStraight(g) and ledgeStraight(o))
  end
  -- e3ds17: LedgeEdges: the north (e[1]) and south (e[2]) rows' references,
  -- pixels; row `own` (0, 1; -1 none) by its own heights whatever turns there
  local function ledgeEdges(x, y, g, own)
    local e = { {}, {} }
    for d = 0, 1 do
      local row = d == 0 and 0 or 20
      local turn = d ~= own and ledgeTurn(x, y, g, d)
      local top = g[row]
      for i = 1, 4 do if g[row + i] > top then top = g[row + i] end end
      for i = 0, 4 do e[d + 1][i] = turn and top or g[row + i] end
    end
    return e
  end
  -- e3ds17: LedgeRowOwn: a turning row that leans by its own heights after all
  local function ledgeRowOwn(x, y, g, d)
    local n, R = 4, 5
    local row, oy = d == 0 and 0 or n * R, y + (d == 0 and -1 or 1)
    local meets = false
    if g[row] == g[row + n] or not ledgeTurn(x, y, g, d) then return false end
    if ledgeRole(x, y) and ledgeRole(x, oy) then return false end
    for k = 0, 1 do
      local cy, cd = k == 0 and y or oy, k == 0 and d or 1 - d
      local rc = cd == 0 and 0 or n * R
      local c = k == 0 and g or ledgeLattice(x, cy)
      if c == nil then return false end
      local old, own = ledgeEdges(x, cy, c, -1), ledgeEdges(x, cy, c, cd)
      for w = 0, 1 do
        local qx = x + (w == 0 and -1 or 1)
        local i = w == 0 and 0 or n
        local qi = n - i
        local q = ledgeLattice(qx, cy)
        local ledge = q ~= nil and ledgeCell(qx, cy)
        local same, wasOn, nowOn, wasOut, nowOut = q ~= nil, true, true, 0, 0
        for j = 0, n do
          if not same then break end
          same = c[j * R + i] == q[j * R + qi]
        end
        local side = (ledge and same) and ledgeEdges(qx, cy, q, -1) or nil
        for j = 0, n do
          local t, h = j / n, c[j * R + i]
          local was = old[1][i] + (old[2][i] - old[1][i]) * t
          local now = own[1][i] + (own[2][i] - own[1][i]) * t
          local rq = side and (side[1][qi] + (side[2][qi] - side[1][qi]) * t) or h
          if math.abs(was - rq) > 1e-4 * 16 then wasOn = false end
          if math.abs(now - rq) > 1e-4 * 16 then nowOn = false end
          wasOut, nowOut = wasOut + math.abs(was - rq), nowOut + math.abs(now - rq)
        end
        if nowOut > wasOut + 1e-4 * 16 then return false end
        if side and not wasOn and nowOn
           and c[(cd == 0 and 0 or n) * R + i] < c[(cd == 0 and n or 0) * R + i] then
          local jr, ir = cd == 0 and 1 or n - 1, i == 0 and 1 or n - 1
          local top = c[rc]
          for a = 1, n do if c[rc + a] > top then top = c[rc + a] end end
          if c[jr * R + ir] < top then meets = true end
        end
      end
    end
    return meets
  end
  -- e3ds17: LedgeRef's lines (pixels), nil when every point is on them already
  local function ledgeLines(x, y, g)
    local e = ledgeEdges(x, y, g, -1)
    for d = 0, 1 do
      if ledgeRowOwn(x, y, g, d) then e[d + 1] = ledgeEdges(x, y, g, d)[d + 1] end
    end
    local r, any = {}, false
    for j = 0, 4 do
      for i = 0, 4 do
        local v = e[1][i] + (e[2][i] - e[1][i]) * j / 4
        r[j * 5 + i] = v
        if math.abs(v - g[j * 5 + i]) > 1e-4 * 16 then any = true end
      end
    end
    return any and r or nil
  end
  local function ledgeRef(x, y, g)
    if LEAN <= 0 then return nil end
    if not (ledgeRole(x, y) or ((ledgeRole(x - 1, y) or ledgeRole(x + 1, y)) and (ledgeRole(x, y - 1) or ledgeRole(x, y + 1)))) then
      return nil
    end
    if LEDGE17 then                                                  -- e3ds17
      local r = ledgeLines(x, y, g)
      if not r then return nil end
      local ref = {}
      for k = 0, 24 do ref[k] = base + r[k] / 16 end
      return ref, r
    end
    local ref, any = {}, false
    for j = 0, 4 do
      for i = 0, 4 do
        local r = g[i] + (g[20 + i] - g[i]) * j / 4
        ref[j * 5 + i] = base + r / 16
        if math.abs(r - g[j * 5 + i]) > 1e-3 then any = true end
      end
    end
    return any and ref or nil
  end

  -- e3ds17: EmitLedgeStitches (voxel_mesh_builder.c 2642-2704): where a
  -- ledge's west or east edge, displaced by its reference, is not the leant
  -- edge of the cell beside it, a strip closes the two, textured with the
  -- cell's own edge column as the cliff walls take it.  Not across an edge
  -- shared with another ledge's cell with the same column of heights: that
  -- one is displaced the same way.  r = this cell's lines (pixels).
  local function emitLedgeStitches(x, y, g, d, id, r)
    if LEAN <= 0 or not LEDGE17 then return end
    local u0, v0, u1, v1 = uvOf(id)
    if not u0 then return end
    local n, R = 4, 5
    for side = 0, 1 do
      local nx = x + (side == 0 and -1 or 1)
      local edge, other = side == 0 and 0 or n, side == 0 and n or 0
      local ng = ledgeLattice(nx, y)
      local ue = side == 0 and (u0 + (u1 - u0) / 32) or (u1 - (u1 - u0) / 32)
      local same = ng ~= nil and ledgeCell(nx, y)
      for j = 0, n do
        if not same then break end
        same = ng[j * R + other] == g[j * R + edge]
      end
      local nref = same and (ledgeLines(nx, y, ng) or ng) or nil
      local xe = side == 0 and x or x + 1
      for j = 0, n - 1 do
        local at, bt = j * R + edge, (j + 1) * R + edge
        local ea = same and LEAN * (g[at] - nref[j * R + other]) / 16 or 0
        local eb = same and LEAN * (g[bt] - nref[(j + 1) * R + other]) / 16 or 0
        local da = LEAN * (g[at] - r[at]) / 16 - ea
        local db = LEAN * (g[bt] - r[bt]) / 16 - eb
        if not ((math.abs(da) < 1e-6 and math.abs(db) < 1e-6) or g[at] == g[bt]) then
          local ha, hb = base + g[at] / 16, base + g[bt] / 16
          local za, zb = y + j / n + d[at] / 16, y + (j + 1) / n + d[bt] / 16
          local va, vb = v0 + (v1 - v0) * j / n, v0 + (v1 - v0) * (j + 1) / n
          wall(ground, {
            { xe, ha, za + ea, ue, va, 0 },
            { xe, hb, zb + eb, ue, vb, 0 },
            { xe, hb, zb + eb + db, ue, vb, 0 },
            { xe, ha, za + ea + da, ue, va, 0 } },
            side == 0 and SHADE_WEST or SHADE_EAST, side == 0 and -1 or 1, 0)
          Builder.stitches = (Builder.stitches or 0) + 1
        end
      end
    end
  end

  -- ------------------------------------------------------------- trees --
  -- e3ds14: VoxelMesh_TreeOnRock: a tree's cell drawn as the rock its cut
  -- record names (wall with VOXEL_RELIEF_FACE_TOP): a wood on a mountain's band
  local function treeOnRock(x, y)                                    -- e3ds14
    if not Data.reliefCell(layout, x, y) then return false end
    local cut = Data.cutAt(layout, x, y)
    return cut and math.floor((cut.flags or 0) / 16) % 2 == 1 and cut.wall < 0xFFFE or false
  end
  -- e3ds14: OneLevelSlope (voxel_tree.c): the cell's relief spans one level
  local function oneLevelSlope(g)                                    -- e3ds14
    local lo, hi = g[0], g[0]
    for i = 1, 24 do lo, hi = min(lo, g[i]), max(hi, g[i]) end
    return hi - lo == 16
  end
  -- e3ds12: dev 3410f93's voxel_tree.c through lib/TreeArt.lua; the crowns
  -- lit as before (a sample at the crown's middle, the rounded crown's term)
  local treeE = {
    sec = sec, full = fullTrees, block = block,
    lift = function(x, y) return cellLift(x, y) end,
    rock = function(x, y)
      local role = Data.roleAt(layout, x, y)
      return (role == Data.ROLE.CLIFF and "cliff") or (role == Data.ROLE.SHELF and "shelf") or nil
    end,
    ground = function(x, y, u0, v0, u1, v1, decal)
      -- e3ds14: EmitGround (voxel_tree.c): on a mountain's rock the ground
      -- pass lays the rock (emitTreeStep); on a piece of slope one level tall
      -- the relief itself with the trunk's drawing laid on it; else a plate
      if not decal then                                              -- e3ds14
        if treeOnRock(x, y) then return end
        local g, d = Data.reliefCell(layout, x, y)
        if g and oneLevelSlope(g) then
          local lf = leanFoot
          leanFoot = nil                                             -- the slope leans point by point
          emitRelief(x, y, g, d, nil, nil, nil, treeBuf, { u0, v0, u1, v1 })
          leanFoot = lf
          return
        end
      end                                                            -- e3ds14
      local lift, shift = cellLift(x, y)
      top(treeBuf, x, y, base + lift + (decal and 0.02 or 0), u0, v0, u1, v1, 0, shift)
    end,
    card = function(v, lift, shift, kind, foot)                      -- e3ds16: + the tree's foot
      local y0 = base + lift
      local small = kind == "small" or kind == "grass"
      local mx, mz = (v[1][1] + v[2][1]) * 0.5, (v[1][3] + v[3][3]) * 0.5 + shift
      local light = outdoor and sample(mx, y0 + (small and 0.9 or 1.1), mz) or 1
      local s = light > AMBIENT and light * (small and faceTerm(0, 1.77, 0.64) or faceTerm(0, 1.64, 0.77)) or light
      quad(treeBuf, { v[1][1], y0 + v[1][2], v[1][3] + shift, v[1][4], v[1][5], s },
                    { v[2][1], y0 + v[2][2], v[2][3] + shift, v[2][4], v[2][5], s },
                    { v[3][1], y0 + v[3][2], v[3][3] + shift, v[3][4], v[3][5], s },
                    { v[4][1], y0 + v[4][2], v[4][3] + shift, v[4][4], v[4][5], s })
      -- e3ds16 (TreeShadowCards): on HIGH a crown (not long grass) casts as
      -- its card turned across the sun about the foot, into the map only
      if high and foot and kind ~= "grass" then
        local c = {}
        for i = 1, 4 do c[i] = { v[i][1], y0 + v[i][2], v[i][3] + shift, v[i][4], v[i][5] } end
        local t = Shadow.turnCard(c, { foot[1], y0 + foot[2], foot[3] + shift }, LEAN)
        if t then
          quad(shadowBuf, { t[1][1], t[1][2], t[1][3], t[1][4], t[1][5], 0 }, { t[2][1], t[2][2], t[2][3], t[2][4], t[2][5], 0 },
                          { t[3][1], t[3][2], t[3][3], t[3][4], t[3][5], 0 }, { t[4][1], t[4][2], t[4][3], t[4][4], t[4][5], 0 })
        end
      end
    end,
  }
  local function emitTree(x, y, part, id)                            -- e3ds12
    TreeArt.cell(treeE, x, y, id, part)
  end

  local genericWalls
  -- the floors laid on under a stood-up map's rock (lib/Generic.lua)
  local G = Data.generic[layout]
  for _, f in ipairs(G and G.fills or {}) do
    local fid = block(f.fromX, f.fromY)
    local fu0, fv0, fu1, fv1
    if fid then fu0, fv0, fu1, fv1 = uvOf(fid) end
    if fu0 then top(ground, f.x, f.y, base + f.level - 1 / 64, fu0, fv0, fu1, fv1, 0, f.level) end
  end
  -- posts under Fortree's decks: square, straight down in the drawn picture
  -- from the planks to the ground the GBA shows below them
  for _, p in ipairs(G and G.posts or {}) do
    local pu0, pv0, pu1, pv1
    if p.art then pu0, pv0, pu1, pv1 = uvOf(p.art) end
    if pu0 then
      local r0 = 0.07
      local zc = p.y + p.high          -- drawn: as far south as the deck is high
      local y0, y1 = base, base + p.high - 0.1
      local x0, x1, z0, z1 = p.x - r0, p.x + r0, zc - r0, zc + r0
      local um = (pu0 + pu1) / 2
      local function side(ax, az, bx, bz, sh)
        quad(ground, { ax, y0, az, um, pv1, sh }, { bx, y0, bz, um + 0.0001, pv1, sh },
                     { bx, y1, bz, um + 0.0001, pv0, sh }, { ax, y1, az, um, pv0, sh })
      end
      side(x0, z1, x1, z1, SHADE_SOUTH)
      side(x1, z1, x1, z0, SHADE_EAST)
      side(x0, z0, x0, z1, SHADE_WEST)
    end
  end

  -- ---------------------------------------- walls of a stood-up map --
  -- The sheared vertical walls of lib/Generic.lua's maps: wherever a cell's
  -- edge stands over its neighbour's, a wall from the neighbour's height up
  -- to its own (each point moved south by its height, as the relief is),
  -- textured with the map's own cliff face one tile a level, so a tall drop
  -- is a stack of rock rather than one tile pulled long.
  local G0 = Data.generic[layout]
  local function edgeOf(nx, ny, idx)
    if nx < 0 or ny < 0 or nx >= W or ny >= H then return nil end
    local gn = Data.reliefCell(layout, nx, ny)
    return gn and gn[idx] or 0
  end
  local EDGES = {
    -- own lattice index, neighbour, its facing index, point position, normal
    { dx = 0, dy = 1, own = function(i) return 20 + i end, their = function(i) return i end,
      at = function(x, y, i) return x + i / 4, y + 1 end, nx = 0, nz = 1, shade = SHADE_SOUTH },
    { dx = 0, dy = -1, own = function(i) return i end, their = function(i) return 20 + i end,
      at = function(x, y, i) return x + i / 4, y end, nx = 0, nz = -1, shade = SHADE_NORTH },
    { dx = -1, dy = 0, own = function(i) return i * 5 end, their = function(i) return i * 5 + 4 end,
      at = function(x, y, i) return x, y + i / 4 end, nx = -1, nz = 0, shade = SHADE_WEST },
    { dx = 1, dy = 0, own = function(i) return i * 5 + 4 end, their = function(i) return i * 5 end,
      at = function(x, y, i) return x + 1, y + i / 4 end, nx = 1, nz = 0, shade = SHADE_EAST },
  }
  genericWalls = function(x, y, g, gid, gc)
    local art = G0 and G0.faceArt or gid
    local u0, v0, u1, v1 = uvOf(art)
    if not u0 then u0, v0, u1, v1 = uvOf(gid) end
    if not u0 then return end
    local function artUV(id)
      local a0, b0, a1, b1 = nil, nil, nil, nil
      if id then a0, b0, a1, b1 = uvOf(id) end
      if a0 then return a0, b0, a1, b1 end
      return u0, v0, u1, v1
    end
    for _, e in ipairs(EDGES) do
      for i = 0, 3 do
        local a0, a1 = g[e.own(i)], g[e.own(i + 1)]
        local b0 = edgeOf(x + e.dx, y + e.dy, e.their(i))
        local b1 = edgeOf(x + e.dx, y + e.dy, e.their(i + 1))
        if b0 == nil then b0, b1 = (e.dy == 1) and 0 or nil, (e.dy == 1) and 0 or nil end
        -- a plank deck's edge is the planks' thickness, not a wall
        if b0 and gc and gc.thin then
          b0, b1 = max(b0, a0 - 2), max(b1, a1 - 2)
        elseif b0 then
          -- (a wall stands on the ground, the neighbour's lowest point)
          b0, b1 = min(b0, b1), min(b0, b1)
        end
        if b0 and max(a0 - b0, a1 - b1) > 0.5 then
          local px0, pz0 = e.at(x, y, i)
          local px1, pz1 = e.at(x, y, i + 1)
          local n = math.max(1, math.ceil(max(a0 - b0, a1 - b1) / 16 - 0.01))
          for j = 0, n - 1 do
            local t0, t1 = j / n, (j + 1) / n
            local lo0, lo1 = b0 + (a0 - b0) * t0, b1 + (a1 - b1) * t0
            local hi0, hi1 = b0 + (a0 - b0) * t1, b1 + (a1 - b1) * t1
            local wu0, wv0, wu1, wv1 = u0, v0, u1, v1
            if gc and gc.thin then wu0, wv0, wu1, wv1 = artUV(gid) end
            local ua, ub = wu0 + (wu1 - wu0) * i / 4, wu0 + (wu1 - wu0) * (i + 1) / 4
            -- On the 45-degree rule every point is drawn as far south as it
            -- is high.  The faces are the face cells themselves (a level a
            -- row, vertical on the rule); every other wall drops straight
            -- down in the drawn picture, its foot as far south as its top, so
            -- nothing is a slant -- the floor laid under the rock (the fills)
            -- is what shows round its foot.
            local dd = gc and gc[2] or g
            local zl0, zl1 = pz0 + dd[e.own(i)] / 16, pz1 + dd[e.own(i + 1)] / 16
            local zh0, zh1 = zl0, zl1
            wall(ground, {
              { px0, base + lo0 / 16, zl0, ua, wv1, 0 },
              { px1, base + lo1 / 16, zl1, ub, wv1, 0 },
              { px1, base + hi1 / 16, zh1, ub, wv0, 0 },
              { px0, base + hi0 / 16, zh0, ua, wv0, 0 } }, e.shade, e.nx, e.nz)
          end
        end
      end
    end
  end

  -- ------------------------------------------------------- furniture --
  local function solidBox(x, y, k, x0, z0, x1, z1, y0, y1)
    local u0, v0, u1, v1 = Atlas.solidUV(atlas, k)
    local X0, X1, Z0, Z1, Y0, Y1 = x + x0, x + x1, y + z0, y + z1, base + y0, base + y1
    quad(ground, { X0, Y1, Z0, u0, v0, SHADE_TOP }, { X1, Y1, Z0, u1, v0, SHADE_TOP },
                 { X1, Y1, Z1, u1, v1, SHADE_TOP }, { X0, Y1, Z1, u0, v1, SHADE_TOP })
    quad(ground, { X0, Y0, Z1, u0, v1, SHADE_SOUTH }, { X1, Y0, Z1, u1, v1, SHADE_SOUTH },
                 { X1, Y1, Z1, u1, v0, SHADE_SOUTH }, { X0, Y1, Z1, u0, v0, SHADE_SOUTH })
    quad(ground, { X1, Y0, Z0, u0, v1, SHADE_NORTH }, { X0, Y0, Z0, u1, v1, SHADE_NORTH },
                 { X0, Y1, Z0, u1, v0, SHADE_NORTH }, { X1, Y1, Z0, u0, v0, SHADE_NORTH })
    quad(ground, { X0, Y0, Z0, u0, v1, SHADE_WEST }, { X0, Y0, Z1, u1, v1, SHADE_WEST },
                 { X0, Y1, Z1, u1, v0, SHADE_WEST }, { X0, Y1, Z0, u0, v0, SHADE_WEST })
    quad(ground, { X1, Y0, Z1, u0, v1, SHADE_EAST }, { X1, Y0, Z0, u1, v1, SHADE_EAST },
                 { X1, Y1, Z0, u1, v0, SHADE_EAST }, { X1, Y1, Z1, u0, v0, SHADE_EAST })
  end
  local function emitFurniture(x, y, u0, v0, u1, v1)
    local stand, topH = 0.3, 1.0
    solidBox(x, y, Atlas.SOLID.GREY, 0, 0, 1, 1, 0, stand)
    solidBox(x, y, Atlas.SOLID.BLACK, 0, 0.3, 1, 0.8, stand, topH)
    quad(ground, { x, base + stand, y + 0.79, u0, v1, SHADE_SOUTH }, { x + 1, base + stand, y + 0.79, u1, v1, SHADE_SOUTH },
                 { x + 1, base + topH, y + 0.79, u1, v0, SHADE_SOUTH }, { x, base + topH, y + 0.79, u0, v0, SHADE_SOUTH })
  end

  -- e3ds14: EmitTufts (voxel_mesh_builder.c): a tall grass cell's tufts on
  -- the ground laid under them -- the tile less its ground (atlas tuft id) in
  -- TUFT_ROWS cards, each stood up TUFT_HEIGHT with its foot where its rows
  -- end, its top where the drawing puts a point that high, less the lean.
  -- It stands (moves north whole with the ground under it), it does not lean.
  local function emitTufts(x, y, lift, shift, u0, v0, u1, v1)        -- e3ds14
    local h, rows = TreeArt.TUFT_HEIGHT, TreeArt.TUFT_ROWS
    local back = h * (1 - LEAN)
    local y0 = base + lift
    local s = outdoor and sample(x + 0.5, y0 + 0.05, y + 0.5 + shift) or SHADE_TOP
    leanFoot = y0
    for k = 0, rows - 1 do
      local r0, r1 = k / rows, (k + 1) / rows
      local zt, zf = y + r0 + back + shift, y + r1 + shift
      local vt, vf = v0 + (v1 - v0) * r0, v0 + (v1 - v0) * r1
      quad(ground, { x, y0 + h, zt, u0, vt, s }, { x + 1, y0 + h, zt, u1, vt, s },
                   { x + 1, y0, zf, u1, vf, s }, { x, y0, zf, u0, vf, s })
    end
    leanFoot = nil
  end
  -- e3ds14: TuftCell: the tuft atlas id and its floor's for a ground id, when
  -- this pair has both (else nil)
  local function tuftCell(gid)                                       -- e3ds14
    if not trees then return nil end
    local ti, tf = TreeArt.tuft(sec, gid)
    if ti < 0 or not uvOf(Atlas.TUFT_FIRST + ti) or not uvOf(tf) then return nil end
    return Atlas.TUFT_FIRST + ti, tf
  end
  -- e3ds14: EmitTreeStep (voxel_mesh_builder.c): a tree's cell where a wood
  -- climbs a step: its ground is the tree pass's, but the step is the
  -- relief's -- the lower ground run on under the cell, the rock's drawing on
  -- its relief where the tree stands on the rock, and the cliff walls
  local function emitTreeStep(x, y)                                  -- e3ds14
    local g, d = Data.reliefCell(layout, x, y)
    if not g then return end
    local cut = Data.cutAt(layout, x, y)
    if not cut then return end
    if cut.variant == 0xFFFF and cut.ground ~= 0xFFFF then
      local bu0, bv0, bu1, bv1 = uvOf(cut.ground)
      if bu0 then
        local fshift = (RL and not RL.level) and cut.foot or 0
        top(ground, x, y, base + cut.foot - (2 + 0.125 * ((x + y) % 2)) / 16, bu0, bv0, bu1, bv1, -2 / 16, fshift)
      end
    end
    if treeOnRock(x, y) and uvOf(cut.wall) then emitRelief(x, y, g, d, cut.wall) end
    if cut.wall < 0xFFFE and uvOf(cut.wall) then emitCliffs(x, y, g, d, cut.wall) end
  end

  -- ------------------------------------------------------ ground pass --
  -- e3ds10: one cell's ground and trees as a function, so a script's
  -- setmetatile rebuilds only the cells it touched (Builder.patch below)
  local function emitCell(x, y)                                      -- e3ds10
      local id = block(x, y)
      if id then
        local part = trees and treePart(sec, id, fullTrees) or -1   -- e3ds12
        local lift, shift = cellLift(x, y)
        if part >= 0 then
          leanFoot = base + lift                                     -- e3ds11: a tree stands, it does not lean
          emitTree(x, y, part, id)                                   -- e3ds12
          leanFoot = nil
          if TreeArt.laysGround(sec, id, fullTrees) then emitTreeStep(x, y) end   -- e3ds14
        end                                                          -- e3ds12
        -- e3ds12: a trunk in the shallows: the ground pass lays the water
        -- under its roots (VoxelTree_LaysGround)
        if part < 0 or not TreeArt.laysGround(sec, id, fullTrees) then   -- e3ds12
          local gid = trees and treeGround(sec, id, fullTrees) or id  -- e3ds12
          local g, d = Data.reliefCell(layout, x, y)
          local bground, modelTop = Data.buildingCell(layout, x, y, id, variantFits)
          local sign = Data.signAt(layout, x, y)
          -- a model lower than a level standing on a one-level slope
          -- (Lavaridge's benches) keeps the slope under it (dev)
          local keepRelief = false
          if g and bground then
            local lo, hi = g[0], g[0]
            for i = 1, 24 do lo, hi = min(lo, g[i]), max(hi, g[i]) end
            keepRelief = modelTop and modelTop > 0 and modelTop < 1 and hi - lo == 16
          end
          if g and (not bground or keepRelief) then
            -- A CUT cell (voxel_relief.c, first version): the rock's drawing
            -- with its background cleared, over the ground that runs on
            -- behind it laid flat at the rock's foot.  Without it a rock in
            -- the sea lifts its own patch of sea up the mountainside.
            local cut = not sign and Data.cutAt(layout, x, y)
            local reliefId = gid
            local cutRows26 = nil                                    -- e3ds26: the cut variant's rows
            local flags = cut and cut.flags or 0
            -- a canopy cleared (VOXEL_RELIEF_CANOPY, dev): its variant drawn
            -- whole on the relief over a plate of `wall` a pixel under it;
            -- the rest as a cell with no variant
            if cut and math.floor(flags / 128) % 2 == 1 and cut.variant ~= 0xFFFF and uvOf(1152 + cut.variant) then
              if cut.wall < 0xFFFE and uvOf(cut.wall) then emitRelief(x, y, g, d, cut.wall, -1 / 16) end
              reliefId = 1152 + cut.variant
              cut = { variant = 0xFFFF, foot = cut.foot, ground = cut.ground, wall = 0xFFFF, flags = flags }
            end
            -- a tree's cell on the rock (VOXEL_RELIEF_FACE_TOP, dev): the
            -- rock's face, not the leaves
            if cut and math.floor(flags / 16) % 2 == 1 and not uvOf(gid) and cut.wall < 0xFFFE and uvOf(cut.wall) then
              reliefId = cut.wall
            end
            if cut then
              local foot = base + cut.foot
              local fshift = (RL and not RL.level) and cut.foot or 0
              local cutId = cut.variant ~= 0xFFFF and 1152 + cut.variant or nil
              if cutId and uvOf(cutId) then
                reliefId = cutId
                local cv26 = Data.relief and Data.relief.cutVariants and Data.relief.cutVariants[cut.variant]   -- e3ds26
                cutRows26 = cv26 and cv26.rows                       -- e3ds26
                local behind = cut.ground ~= 0xFFFF and cut.ground or gid
                local bu0, bv0, bu1, bv1 = uvOf(behind)
                if bu0 then top(ground, x, y, foot - 1 / 16, bu0, bv0, bu1, bv1, -2 / 16, fshift) end
              elseif cut.ground ~= 0xFFFF then
                local bu0, bv0, bu1, bv1 = uvOf(cut.ground)
                if bu0 then
                  top(ground, x, y, foot - (2 + 0.125 * ((x + y) % 2)) / 16, bu0, bv0, bu1, bv1, -2 / 16, fshift)
                end
              end
            end
            -- e3ds14: tall grass on level ground: the ground it grows on, and
            -- its tufts standing on it (no sign, no cut record, no head ground)
            local tuftId
            if not sign and not cut and reliefId == gid and not Data.signHeadAt(layout, x, y) then   -- e3ds14
              local tid, tfloor = tuftCell(gid)
              if tid then
                local level = true
                for i = 1, 24 do if g[i] ~= g[0] then level = false break end end
                if level then tuftId, reliefId = tid, tfloor end
              end
            end
            local gc = G0 and G0[y * 256 + x]
            if gc then
              emitRelief(x, y, g, d, reliefId, nil, nil, nil, nil, cutRows26)   -- e3ds26
              genericWalls(x, y, g, gid, gc)
            else
              -- e3ds11: a ledge leans by its reference line; stairs listed in
              -- STEP are steps (the ground pass's conditions: no sign, no cut
              -- record, no head ground, no model, not a ledge)
              local ref, refPx = nil, nil                            -- e3ds17: + the lines in pixels
              if not sign then ref, refPx = ledgeRef(x, y, g) end
              local risers = not sign and not ref and not cut and not bground and reliefId == gid
                             and not Data.signHeadAt(layout, x, y) and stepRisers(x, y, g)
              if not (risers and emitSteps(x, y, g, d, reliefId, risers)) then
                emitRelief(x, y, g, d, reliefId, nil, ref, nil, nil, cutRows26)   -- e3ds26
              end
              if refPx then emitLedgeStitches(x, y, g, d, reliefId, refPx) end   -- e3ds17
              emitCliffs(x, y, g, d, gid)
            end
            if tuftId then                                           -- e3ds14
              local tu0, tv0, tu1, tv1 = uvOf(tuftId)
              emitTufts(x, y, lift, shift, tu0, tv0, tu1, tv1)
            end
            if sign then emitSign(sign, x, y, lift, shift) end
          elseif bground then
            -- e3ds11 (voxel_mesh_builder.c): a face a level tall behind a model
            -- (the Pokemon Center against Lilycove's cliff).  Leant, the face
            -- stands back from the model and the plate left a strip of void past
            -- the roof: the relief stays, drawn with the rock -- its cut record's
            -- wall, else a one-level face beside it on the row with no model
            local rock
            if LEAN > 0 and g then
              local lo, hi = g[0], g[0]
              for i = 1, 24 do lo, hi = min(lo, g[i]), max(hi, g[i]) end
              if hi - lo == 16 then
                local cr = Data.cutAt(layout, x, y)
                if cr and cr.wall < 0xFFFE and uvOf(cr.wall) then rock = cr.wall end
                for dd = 1, 4 do
                  for s = -1, 1, 2 do
                    local nx = x + s * dd
                    local ng = not rock and nx >= 0 and nx < W and Data.reliefCell(layout, nx, y)
                    if ng then
                      local nlo, nhi = ng[0], ng[0]
                      for i = 1, 24 do nlo, nhi = min(nlo, ng[i]), max(nhi, ng[i]) end
                      local nb = block(nx, y)
                      if nhi - nlo == 16 and nb and not Data.buildingCell(layout, nx, y, nb, variantFits) and uvOf(nb) then rock = nb end
                    end
                  end
                end
              end
            end
            if rock then emitRelief(x, y, g, d, rock) else                  -- e3ds11
            local u0, v0, u1, v1 = uvOf(bground)
            if not u0 then u0, v0, u1, v1 = uvOf(gid) end
            if u0 then top(ground, x, y, base + lift, u0, v0, u1, v1, 0, shift) end
            end                                                              -- e3ds11
          elseif sign then
            local gu0, gv0, gu1, gv1 = uvOf(sign.ground)
            if not gu0 then gu0, gv0, gu1, gv1 = uvOf(block(x, y + 1) or gid) end
            if gu0 then top(ground, x, y, base + lift, gu0, gv0, gu1, gv1, 0, shift) end
            emitSign(sign, x, y, lift, shift)
          else
            local head = Data.signHeadAt(layout, x, y)
            local hid = head and head.headGround or gid
            local u0, v0, u1, v1 = uvOf(hid)
            if not u0 then u0, v0, u1, v1 = uvOf(gid) end
            if u0 then
              local beh = behaviour(id)
              leanFoot = base                                        -- e3ds11: counters, furniture, posts stand
              if not outdoor and beh == MB_COUNTER then
                local hgt = base + 0.70
                top(ground, x, y, hgt, u0, v0, u1, v1)
                local function side(dx, dy) local n = block(x + dx, y + dy); return n and behaviour(n) ~= MB_COUNTER end
                if side(0, 1) then quad(ground, { x, base, y + 1, u0, v1, SHADE_SOUTH }, { x + 1, base, y + 1, u1, v1, SHADE_SOUTH },
                  { x + 1, hgt, y + 1, u1, v0, SHADE_SOUTH }, { x, hgt, y + 1, u0, v0, SHADE_SOUTH }) end
                if side(-1, 0) then quad(ground, { x, base, y, u0, v1, SHADE_WEST }, { x, base, y + 1, u1, v1, SHADE_WEST },
                  { x, hgt, y + 1, u1, v0, SHADE_WEST }, { x, hgt, y, u0, v0, SHADE_WEST }) end
                if side(1, 0) then quad(ground, { x + 1, base, y + 1, u0, v1, SHADE_EAST }, { x + 1, base, y, u1, v1, SHADE_EAST },
                  { x + 1, hgt, y, u1, v0, SHADE_EAST }, { x + 1, hgt, y + 1, u0, v0, SHADE_EAST }) end
              elseif not outdoor and FURNITURE[beh] then
                -- EmitFurniture: a grey stand, a black body, the metatile's
                -- own art as the screen facing south
                emitFurniture(x, y, u0, v0, u1, v1)
              elseif Data.roleAt(layout, x, y) == Data.ROLE.SIGNPOST then
                -- a sign with no record: its metatile stood upright mid-cell
                local su0, sv0, su1, sv1 = uvOf(block(x, y + 1) or gid)
                if su0 then top(ground, x, y, base + lift, su0, sv0, su1, sv1) end
                quad(ground, { x, base, y + 0.5, u0, v1, 1 }, { x + 1, base, y + 0.5, u1, v1, 1 },
                             { x + 1, base + 1, y + 0.5, u1, v0, 1 }, { x, base + 1, y + 0.5, u0, v0, 1 })
              else
                -- e3ds14: tall grass: the ground it grows on, and its tufts
                local tid, tfloor = nil, nil
                if not head then tid, tfloor = tuftCell(gid) end
                if tid then
                  local fu0, fv0, fu1, fv1 = uvOf(tfloor)
                  top(ground, x, y, base + lift, fu0, fv0, fu1, fv1, 0, shift)
                  local tu0, tv0, tu1, tv1 = uvOf(tid)
                  emitTufts(x, y, lift, shift, tu0, tv0, tu1, tv1)
                else                                                 -- e3ds14
                top(ground, x, y, base + lift, u0, v0, u1, v1, 0, shift)
                end                                                  -- e3ds14
              end
              leanFoot = nil                                         -- e3ds11
            end
          end
        end
      end
  end                                                                -- e3ds10: emitCell
  -- e3ds10: where each cell's vertices lie in the ground and tree buffers
  local cellRange = {}
  for y = 0, H - 1 do
    for x = 0, W - 1 do
      local g0, t0, s0 = ground.n, treeBuf.n, shadowBuf.n           -- e3ds17: + the turned crowns
      emitCell(x, y)
      if ground.n > g0 or treeBuf.n > t0 or shadowBuf.n > s0 then
        cellRange[y * 1024 + x] = { g0 + 1, ground.n, t0 + 1, treeBuf.n, s0 + 1, shadowBuf.n }
      end
    end
  end

  -- ---------------------------------------------------------- buildings --
  local page
  local B = Data.buildings
  local condRange = {}                                               -- e3ds10: p.index -> {first, last, live}
  for _, p in ipairs(Data.placements(layout) or {}) do
   local conditional = B.conditions and p.index and B.conditions[p.index] ~= nil   -- e3ds10
   local live = Data.placementLive(p, block)
   local first = buildBuf.n + 1                                      -- e3ds10
   if live or conditional then                              -- e3dsint1: VXB9 conditions (e3ds10: all conditional ones built, hidden while not live)
    local pm = B.pageModels[p.pageModel]
    local m = B.models[pm.model]
    local P = B.pages[pm.page]
    page = page or pm.page
    local lift, shift = cellLift(p.x, p.y + m.h - 1)
    local yb = base + lift
    leanFoot = yb                                                    -- e3ds11: a model moves north whole with its foot
    local su, sv = 1 / P.w, 1 / P.h
    local verts = B.verts
    local F = Bin.float
    -- e3dsint1 (VXB9 spans, voxel_building.c EmitSome): a model hung between
    -- two cells (the cable car's cable) stands on cell A at x0 px, on cell
    -- B at x1, and between them on both by how far along it is
    -- (lift and depth shift both from the cells, no lean here: C's
    -- spanShift - VoxelRelief_Lean() * spanLift with a lean of 0)
    local span = B.spans and B.spans[pm.model] and B.spans[pm.model][1]
    if span and span.x1 == span.x0 then span = nil end      -- C: m->span = x1 ~= x0
    local la, lb, sa, sb
    if span then
      la, sa = cellLift(p.x + span.ax, p.y + span.ay)
      lb, sb = cellLift(p.x + span.bx, p.y + span.by)
    end
    -- the model's triangles
    for t = 0, floor(m.count / 3) - 1 do
      local pts = {}
      for k = 0, 2 do
        local o = (m.first + t * 3 + k) * 6
        local vy, vs = yb, shift
        if span then                                         -- e3dsint1
          local px = F(verts, o) * 16
          local f = (px - span.x0) / (span.x1 - span.x0)
          f = f < 0 and 0 or (f > 1 and 1 or f)
          vy = base + la + (lb - la) * f
          vs = sa + (sb - sa) * f
        end
        pts[k + 1] = { F(verts, o) + p.x, F(verts, o + 1) + vy, F(verts, o + 2) + p.y + vs,
                       (pm.ox + F(verts, o + 3)) * su, (pm.oy + F(verts, o + 4)) * sv, F(verts, o + 5),
                       span and vy or nil }                          -- e3ds11: a span leans by its spanLift (C spanShift)
      end
      if outdoor then
        local a, b, c = pts[1], pts[2], pts[3]
        local s = modelShade(a[1], a[2], a[3], b[1], b[2], b[3], c[1], c[2], c[3], a[6])
        a[6], b[6], c[6] = s, s, s
      end
      tri(buildBuf, pts[1], pts[2], pts[3])
    end
    -- its ground patches: quads of 6, page pixels, lit like ground
    for q = 0, floor(p.extraCount / 6) - 1 do
      local t = {}
      for k = 0, 5 do
        local o = (p.extraFirst + q * 6 + k) * 6
        local px, py, pz = F(verts, o) + p.x, F(verts, o + 1) + yb, F(verts, o + 2) + p.y + shift
        t[k] = { px, py, pz, F(verts, o + 3) * su, F(verts, o + 4) * sv,
                 outdoor and sample(px, py, pz) or 1 }
      end
      quad(buildBuf, t[0], t[1], t[2], t[5])
    end
    leanFoot = nil                                                   -- e3ds11
   end                                                       -- e3dsint1
   if conditional and buildBuf.n >= first then condRange[p.index] = { first, buildBuf.n, live, p = p } end   -- e3ds10
  end

  zMap = function(z) return Data.stretchZ(layout, z) + base end
  local okM, groundMesh, treeMesh, buildMesh, shadowMesh = pcall(function()   -- e3ds16: + treeShadow
    return toMesh(ground), toMesh(treeBuf), toMesh(buildBuf), toMesh(shadowBuf)
  end)
  zMap = nil
  if not okM then error(groundMesh, 0) end
  -- e3ds10: the conditional placements' own vertices, kept to show them again
  local condVerts = {}
  for idx, r in pairs(condRange) do
    local list = {}
    for i = r[1], r[2] do list[#list + 1] = buildBuf[i] end
    condVerts[idx] = list
  end
  ground, treeBuf, buildBuf = newBuf(), newBuf(), newBuf()          -- e3ds10: the closures below keep no big buffers
  local inst = {
    map = map, layout = layout, width = W, height = H, base = base, outdoor = outdoor,
    atlas = atlas, ground = groundMesh, trees = treeMesh,
    buildings = buildMesh, page = page and Data.pageImage(page) or nil,
    usesTrees = trees, dewford = dewford, relief = RL,
    sec = sec, fullTrees = fullTrees,                                -- e3ds12
    -- e3ds12: the sun's rays at run time (the walkers' cast shadows fade in
    -- the scenery's shade, voxel_entities.c CastShadowStrength)
    sunLit = outdoor and function(px, py, pz) return lit(px, py, pz) end or nil,
    pageNumber = page,                                               -- e3ds10 (the glass mask)
    block = block, cellRange = cellRange, condRange = condRange, condVerts = condVerts,   -- e3ds10
    patchSeen = Builder.snapshot(map.blockPatch),                    -- e3ds10
    lean = lean,                                                     -- e3ds11
    high = high, treeShadow = shadowMesh,                            -- e3ds16: HIGH, its turned crowns
  }
  shadowBuf = newBuf()                                               -- e3ds16
  for _, r in pairs(condRange) do                                    -- e3ds10: not live: hidden
    if not r[3] then Builder.hideRange(buildMesh, r[1], r[2]) end
  end
  -- e3ds10: some cells' ground and trees built again, as two small meshes
  -- (the patch Render draws over the map's, whose cells it hides)
  inst.emitCells = function(cells)
    Data.setLiveBlock(layout, block)
    LEAN, leanFoot = lean, nil                                       -- e3ds11: the instance's own lean
    AMBIENT = high and Shadow.AMBIENT_HIGH or Shadow.AMBIENT_LOW     -- e3ds16: and its own ambient
    ground, treeBuf, shadowBuf = newBuf(), newBuf(), newBuf()        -- e3ds17: + HIGH's turned crowns
    for _, c in ipairs(cells) do emitCell(c[1], c[2]) end
    zMap = function(z) return Data.stretchZ(layout, z) + base end
    local ok, gm, tm, sm = pcall(function() return toMesh(ground), toMesh(treeBuf), toMesh(shadowBuf) end)
    zMap = nil
    ground, treeBuf, shadowBuf = newBuf(), newBuf(), newBuf()        -- e3ds17
    if not ok then error(gm, 0) end
    return gm, tm, sm
  end
  return inst
end

-- ------------------------------------------- live map changes (e3ds10) --
-- A script's setmetatile on a map already built (Map:setBlock writes
-- map.blockPatch): upstream rebuilds the chunks it touched and works the
-- conditional placements out again (voxel_building.c PlacementLive,
-- VoxelBuildings_MapChanged).  Here: the touched cells (and their ring, whose
-- cliffs, counters and signs read them) are hidden in the map's meshes and
-- built again into a small patch; a conditional placement whose condition
-- flipped is shown or hidden in place and its footprint's ground rebuilt.
-- The baked sunlight is left as it was built.

function Builder.snapshot(t)
  local c = {}
  for k, v in pairs(t or {}) do c[k] = v end
  return c
end

local DEGENERATE = { 0, -1000, 0, 0, 0, 0, 0, 0, 0 }
function Builder.hideRange(mesh, a, b)
  if not mesh or b < a then return end
  local list = {}
  for i = 1, b - a + 1 do list[i] = DEGENERATE end
  mesh:setVertices(list, a)
end

-- The cells whose block changed since the instance last looked, or nil.
function Builder.changedCells(inst)
  local patch = inst.map and inst.map.blockPatch
  if patch == nil then return nil end
  local seen, out = inst.patchSeen or {}, nil
  for i, v in pairs(patch) do
    if seen[i] ~= v then out = out or {}; out[#out + 1] = i end
  end
  for i in pairs(seen) do
    if patch[i] == nil then out = out or {}; out[#out + 1] = i end
  end
  if not out then return nil end
  inst.patchSeen = Builder.snapshot(patch)
  local W, cells = inst.width, {}
  for _, i in ipairs(out) do cells[#cells + 1] = { (i - 1) % W, floor((i - 1) / W) } end
  return cells
end

function Builder.patch(inst, cells)
  if not inst.emitCells then return false end
  local W, H = inst.width, inst.height
  local dirty = inst.dirty or {}
  inst.dirty = dirty
  local add = {}
  local function mark(x, y)
    if x >= 0 and y >= 0 and x < W and y < H then
      local k = y * 1024 + x
      if not dirty[k] then dirty[k] = true; add[#add + 1] = k end
    end
  end
  for _, c in ipairs(cells) do
    for dy = -1, 1 do
      for dx = -1, 1 do mark(c[1] + dx, c[2] + dy) end
    end
  end
  local B = Data.buildings
  Data.setLiveBlock(inst.layout, inst.block)
  local flipped = 0
  for idx, r in pairs(inst.condRange or {}) do
    local live = Data.placementLive(r.p, inst.block)
    if live ~= r[3] then
      r[3] = live
      flipped = flipped + 1
      if live then inst.buildings:setVertices(inst.condVerts[idx], r[1])
      else Builder.hideRange(inst.buildings, r[1], r[2]) end
      local m = B.models[B.pageModels[r.p.pageModel].model]
      for cy = 0, m.h - 1 do
        for cx = 0, m.w - 1 do mark(r.p.x + cx, r.p.y + cy) end
      end
    end
  end
  for _, k in ipairs(add) do
    local r = inst.cellRange[k]
    if r then
      Builder.hideRange(inst.ground, r[1], r[2])
      Builder.hideRange(inst.trees, r[3], r[4])
      if r[5] then Builder.hideRange(inst.treeShadow, r[5], r[6]) end   -- e3ds17: its turned crowns too
    end
  end
  inst.patches = (inst.patches or 0) + 1
  inst.flipped = (inst.flipped or 0) + flipped
  if #add == 0 then return flipped > 0 end
  local list = {}
  for k in pairs(dirty) do list[#list + 1] = { k % 1024, floor(k / 1024) } end
  table.sort(list, function(a, b) return a[2] < b[2] or (a[2] == b[2] and a[1] < b[1]) end)
  for _, old in ipairs({ inst.patchGround or false, inst.patchTrees or false, inst.patchShadow or false }) do   -- e3ds17
    if old then pcall(old.release, old) end
  end
  inst.patchGround, inst.patchTrees, inst.patchShadow = inst.emitCells(list)   -- e3ds17: + the turned crowns
  inst.patchCells = #list
  return true
end

-- ------------------------------------------------------ night (e3ds10) --
-- VoxelSign_EmitNight for one outdoor instance, built the first time the
-- night's glow is up: the lamps' lantern glass (quads drawn in the lamps'
-- warm colour) and every pool of light on the ground -- the lamps'
-- (LampGround, a disc VOXEL_LAMP_POOL_RADIUS round) and the lit windows'
-- (windowlights.bin, WindowPool: half a disc stretched along the window,
-- brightest at the wall) -- each on the cells it may light (LampLit), one
-- piece a cell at that cell's own lift and shift, exactly as upstream lays
-- its pool quads.  The pools are not drawn as quads over the ground: they are
-- summed into a small light map (8 texels a cell) the ground's shader reads,
-- which gives upstream's blend (ground x (1 + light)) without reading the
-- target back.  Returns { glass = mesh|nil, pool = canvas|nil, rect = {x0,
-- z0, 1/w, 1/h} } or false.

local POOL_RADIUS, PINNED_DEPTH, PPC = 1.75, 2, 8
local falloffImage
local function falloff()
  if falloffImage == nil then
    local ok, data = pcall(love.image.newImageData, 64, 64)
    if not ok then falloffImage = false return false end
    data:mapPixel(function(x, y)
      local dx, dy = (x + 0.5) / 32 - 1, (y + 0.5) / 32 - 1
      local w = 1 - (dx * dx + dy * dy)
      local v = w > 0 and floor(w * w * 255 + 0.5) / 255 or 0
      return v, v, v, 1
    end)
    local okI, img = pcall(love.graphics.newImage, data)
    falloffImage = okI and img or false
    if falloffImage then falloffImage:setFilter("linear", "linear"); falloffImage:setWrap("clamp", "clamp") end
  end
  return falloffImage
end

local function lantern(head)                                         -- VoxelSign_IsLantern
  local top, middle, width = head[0], head[4], 0
  for c = 0, 15 do width = width + floor(middle / 2 ^ c) % 2 end
  if top == 0 or width < 7 then return false end
  while top % 2 == 0 do top = top / 2 end
  return top == 1                                                    -- one pixel on the top row
end
Builder.lantern = lantern

function Builder.nightPieces(layout, W, H)
  local R = Data.ROLE
  local function litAt(x, z)                                         -- LampLit
    if x < 0 or z < 0 or x >= W or z >= H then return false end
    local role = Data.roleAt(layout, x, z)
    return role == R.FLOOR or role == R.WATER or role == R.SIGNPOST or role == R.FENCE or role == R.PROP
  end
  local function cellLS(x, z)
    local g, d = Data.reliefCell(layout, x, z)
    if not g then return 0, 0 end
    return g[12] / 16, d[12] / 16
  end
  local rects, glass = {}, {}
  -- a pool rectangle on one cell: x0..x1, z0..z1 in the map's cells, its
  -- falloff UVs, lifted/shifted as that cell
  local function piece(cx, cz, x0, z0, x1, z1, u0, v0, u1, v1)
    local lift, shift = cellLS(cx, cz)
    rects[#rects + 1] = { x0, z0 + shift, x1, z1 + shift, u0, v0, u1, v1, lift = lift }
  end
  -- the lamps
  for _, rec in pairs(Data.signs and Data.signs.byKey or {}) do
    if rec.layout == layout and rec.hasHead and lantern(rec.head)
       and Data.roleAt(layout, rec.x, rec.y) == R.SIGNPOST then
      local x, z = rec.x, rec.y
      local last = 16
      for r = 0, 15 do if rec.rows[r] ~= 0 then last = r + 16 end end
      local back = z - 1 + floor(last / 8) * 0.5 + 0.25 - PINNED_DEPTH / 32
      local front = back + PINNED_DEPTH / 16
      local lift, shift = cellLS(x, z)
      for row = 6, 10 do
        local bits = rec.head[row]
        local left, right = 0, 15
        while left < 16 and floor(bits / 2 ^ left) % 2 == 0 do left = left + 1 end
        while right >= left and floor(bits / 2 ^ right) % 2 == 0 do right = right - 1 end
        left, right = left + 2, right - 2
        if left <= right then
          local lx, rx = x + left / 16, x + (right + 1) / 16
          local bottom = (last - row) / 16
          glass[#glass + 1] = { lx, rx, bottom, bottom + 1 / 16, front + shift, back + shift, lift }
        end
      end
      local cxp, czp = x + 0.5, (front + back) * 0.5
      local scale = 0.5 / POOL_RADIUS
      for zc = floor(czp - POOL_RADIUS), floor(czp + POOL_RADIUS) do
        for xc = floor(cxp - POOL_RADIUS), floor(cxp + POOL_RADIUS) do
          local nx = cxp < xc and xc or (cxp > xc + 1 and xc + 1 or cxp)
          local nz = czp < zc and zc or (czp > zc + 1 and zc + 1 or czp)
          if (nx - cxp) ^ 2 + (nz - czp) ^ 2 < POOL_RADIUS ^ 2 and litAt(xc, zc) then
            piece(xc, zc, xc, zc, xc + 1, zc + 1, 0.5 + (xc - cxp) * scale, 0.5 + (zc - czp) * scale,
                  0.5 + (xc + 1 - cxp) * scale, 0.5 + (zc + 1 - czp) * scale)
          end
        end
      end
    end
  end
  -- the lit windows
  for _, w in ipairs(Data.windowLights(layout) or {}) do
    local left, right = w.x0 / 16 - 0.25, w.x1 / 16 + 0.25
    local wall = w.z / 16
    local out = wall + w.depth / 16
    if right > left and out > wall then
      for zc = floor(wall + 0.001), floor(out - 0.001) do
        for xc = floor(left), floor(right - 0.001) do
          if litAt(xc, zc) then
            local ax, bx = math.max(left, xc), math.min(right, xc + 1)
            local az, bz = math.max(wall, zc), math.min(out, zc + 1)
            piece(xc, zc, ax, az, bx, bz, (ax - left) / (right - left), 0.5 + 0.5 * (az - wall) / (out - wall),
                  (bx - left) / (right - left), 0.5 + 0.5 * (bz - wall) / (out - wall))
          end
        end
      end
    end
  end
  return rects, glass
end

function Builder.night(inst)
  if not (inst.outdoor and love.graphics) then return false end
  local layout, base = inst.layout, inst.base
  local rects, glass = Builder.nightPieces(layout, inst.width, inst.height)
  local function zm(z) return Data.stretchZ(layout, z) + base end
  local out = { pools = #rects, lamps = #glass }
  -- the lanterns' glass: both faces of each lit row, in world cells
  if #glass > 0 then
    local buf = newBuf()
    for _, g in ipairs(glass) do
      local lx, rx, b, t, front, back, lift = g[1], g[2], g[3], g[4], g[5], g[6], g[7]
      for _, depth in ipairs({ front, back }) do
        local z = zm(depth) - (inst.lean or 0) * (base + lift)       -- e3ds11: the lamp stands on its foot
        quad(buf, { lx, base + lift + b, z, 0, 0, 1 }, { rx, base + lift + b, z, 1, 0, 1 },
                  { rx, base + lift + t, z, 1, 1, 1 }, { lx, base + lift + t, z, 0, 1, 1 })
      end
    end
    buf.n = nil
    local ok, mesh = pcall(love.graphics.newMesh, FORMAT, buf, "triangles", "static")
    out.glass = ok and mesh or nil
  end
  -- the pools, summed into the light map
  local img = #rects > 0 and falloff()
  if img then
    local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
    for _, r in ipairs(rects) do
      local back = (inst.lean or 0) * (base + (r.lift or 0))         -- e3ds11: the ground it lights, leant
      r[2], r[4] = zm(r[2]) - back, zm(r[4]) - back
      x0, x1 = min(x0, r[1]), max(x1, r[3])
      z0, z1 = min(z0, r[2]), max(z1, r[4])
    end
    x0, z0, x1, z1 = floor(x0) - 1, floor(z0) - 1, floor(x1) + 2, floor(z1) + 2
    local ppc = PPC
    while (x1 - x0) * ppc > 1024 or (z1 - z0) * ppc > 1024 do ppc = ppc / 2 end
    local cw, ch = math.max(1, floor((x1 - x0) * ppc)), math.max(1, floor((z1 - z0) * ppc))
    local okC, canvas = pcall(love.graphics.newCanvas, cw, ch, { dpiscale = 1 })
    if okC and canvas then
      canvas:setFilter("linear", "linear")
      canvas:setWrap("clamp", "clamp")
      local verts = {}
      for _, r in ipairs(rects) do
        local ax, az = (r[1] - x0) * ppc, (r[2] - z0) * ppc
        local bx, bz = (r[3] - x0) * ppc, (r[4] - z0) * ppc
        local a = { ax, az, r[5], r[6] }
        local b = { bx, az, r[7], r[6] }
        local c = { bx, bz, r[7], r[8] }
        local d = { ax, bz, r[5], r[8] }
        for _, v in ipairs({ a, b, c, a, c, d }) do verts[#verts + 1] = v end
      end
      local okM, mesh = pcall(love.graphics.newMesh, verts, "triangles", "static")
      if okM and mesh then
        mesh:setTexture(img)
        love.graphics.push("all")
        love.graphics.origin()
        love.graphics.setDepthMode()                                 -- made mid-frame: the 3D pass's depth test off
        love.graphics.setCanvas(canvas)
        love.graphics.clear(0, 0, 0, 1)
        love.graphics.setShader()
        love.graphics.setBlendMode("add")
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(mesh)
        -- alpha: the height of the ground each piece was laid on, (y + 4) / 16,
        -- so the shader lights only that ground and not what stands on it
        love.graphics.setColorMask(false, false, false, true)
        love.graphics.setBlendMode("replace")
        for _, r in ipairs(rects) do
          local a = (base + r.lift + 4) / 16
          love.graphics.setColor(0, 0, 0, a < 0 and 0 or (a > 1 and 1 or a))
          love.graphics.rectangle("fill", (r[1] - x0) * ppc, (r[2] - z0) * ppc, (r[3] - r[1]) * ppc, (r[4] - r[2]) * ppc)
        end
        love.graphics.pop()
        mesh:release()
        out.pool = canvas
        out.rect = { x0, z0, 1 / (x1 - x0), 1 / (z1 - z0) }
        out.size = { cw, ch }
      end
    end
  end
  return out
end

-- ------------------------------------------------------------- the belt --

-- VoxelMesh_EmitBorder: the ring of cells no instance covers, around the
-- current map, laid with that map's 2x2 border block -- two courses high,
-- water flat, trees as trees.  `covered(wx, wy)` says whether some instance
-- owns a world cell; `reach` is how far out the ring goes.
function Builder.belt(inst, covered, reach, list)
  if list and Belt.on() then return Builder.belt28(inst, reach, list) end   -- e3ds28: at its edges' levels (lib/Belt.lua)
  local map, atlas = inst.map, inst.atlas
  local border = map.def and map.def.border
  if not (inst.outdoor and type(border) == "string" and #border >= 8) then return nil end
  local function borderAt(x, y)
    local i = (x % 2) + 2 * (y % 2)
    return (border:byte(i * 2 + 1) + border:byte(i * 2 + 2) * 256) % 1024
  end
  local record = atlas.record
  local function isWater(id)
    local t = record.tiles
    if not (t and t.attributes) then return false end
    local ok, b = pcall(t.attributes, t, id)
    return ok and WATER[b] or false
  end
  local W, H, base = inst.width, inst.height, inst.base
  AMBIENT = inst.high and Shadow.AMBIENT_HIGH or Shadow.AMBIENT_LOW   -- e3ds17: the belt's turned faces at its map's quality's ambient
  local belt = inst.relief and inst.relief.belt or 0
  local courses = belt > 0 and belt or 2
  local ground, treeBuf = newBuf(), newBuf()
  -- e3ds12: the belt's trees (lib/TreeArt.lua), no relief, a little shade
  local beltE = {
    sec = inst.sec, full = inst.fullTrees, border = true,
    block = function(x, y) return borderAt(x, y) end,
    lift = function() return 0, 0 end,
    rock = function() return nil end,
    ground = function(x, y, u0, v0, u1, v1, decal)
      local yy = base + (decal and 0.02 or 0)
      quad(treeBuf, { x, yy, y, u0, v0, 1 }, { x + 1, yy, y, u1, v0, 1 },
                    { x + 1, yy, y + 1, u1, v1, 1 }, { x, yy, y + 1, u0, v1, 1 })
    end,
    card = function(v)
      quad(treeBuf, { v[1][1], base + v[1][2], v[1][3], v[1][4], v[1][5], 0.95 },
                    { v[2][1], base + v[2][2], v[2][3], v[2][4], v[2][5], 0.95 },
                    { v[3][1], base + v[3][2], v[3][3], v[3][4], v[3][5], 0.95 },
                    { v[4][1], base + v[4][2], v[4][3], v[4][4], v[4][5], 0.95 })
    end,
  }
  local function isBelt(x, y)
    return not (x >= 0 and y >= 0 and x < W and y < H) and not covered(x, y)
  end
  for y = -reach, H + reach - 1 do
    for x = -reach, W + reach - 1 do
      if isBelt(x, y) then
        local id = borderAt(x, y)
        local part = inst.usesTrees and treePart(inst.sec, id, inst.fullTrees) or -1   -- e3ds12
        if part >= 0 then
          -- e3ds12: VoxelTree_EmitBorder through lib/TreeArt.lua, flat at the base
          TreeArt.borderCell(beltE, x, y, id, part)
          if not TreeArt.laysGround(inst.sec, id, inst.fullTrees) then
            local wu0, wv0, wu1, wv1 = Atlas.uv(atlas, treeGround(inst.sec, id, inst.fullTrees))
            if wu0 then quad(ground, { x, base, y, wu0, wv0, 1 }, { x + 1, base, y, wu1, wv0, 1 },
                                     { x + 1, base, y + 1, wu1, wv1, 1 }, { x, base, y + 1, wu0, wv1, 1 }) end
          end
        else
          local u0, v0, u1, v1 = Atlas.uv(atlas, id)
          if u0 then
            if isWater(id) then
              quad(ground, { x, base, y, u0, v0, 1 }, { x + 1, base, y, u1, v0, 1 },
                           { x + 1, base, y + 1, u1, v1, 1 }, { x, base, y + 1, u0, v1, 1 })
            elseif belt > 0 then
              local hy, sz = base + courses, belt
              quad(ground, { x, hy, y + sz, u0, v0, 1 }, { x + 1, hy, y + sz, u1, v0, 1 },
                           { x + 1, hy, y + 1 + sz, u1, v1, 1 }, { x, hy, y + 1 + sz, u0, v1, 1 })
            else
              local hy = base + courses
              local tu0, tv0, tu1, tv1 = Atlas.uv(atlas, borderAt(x, y - 1))
              tu0 = tu0 or u0; tv0 = tv0 or v0; tu1 = tu1 or u1; tv1 = tv1 or v1
              quad(ground, { x, hy, y, tu0, tv0, 1 }, { x + 1, hy, y, tu1, tv0, 1 },
                           { x + 1, hy, y + 1, tu1, tv1, 1 }, { x, hy, y + 1, tu0, tv1, 1 })
              local function open(dx, dy)
                if not isBelt(x + dx, y + dy) then return true end
                local n = borderAt(x + dx, y + dy)
                return isWater(n)
              end
              for h = 0, courses - 1 do
                local fu0, fv0, fu1, fv1 = Atlas.uv(atlas, borderAt(x, y - h))
                if fu0 then
                  local y0, y1 = base + h, base + h + 1
                  if open(0, 1) then
                    quad(ground, { x, y0, y + 1, fu0, fv1, SHADE_SOUTH }, { x + 1, y0, y + 1, fu1, fv1, SHADE_SOUTH },
                                 { x + 1, y1, y + 1, fu1, fv0, SHADE_SOUTH }, { x, y1, y + 1, fu0, fv0, SHADE_SOUTH })
                  end
                  if open(-1, 0) then
                    quad(ground, { x, y0, y, fu0, fv1, 0.85 }, { x, y0, y + 1, fu1, fv1, 0.85 },
                                 { x, y1, y + 1, fu1, fv0, 0.85 }, { x, y1, y, fu0, fv0, 0.85 })
                  end
                  if open(1, 0) then
                    quad(ground, { x + 1, y0, y + 1, fu0, fv1, AMBIENT }, { x + 1, y0, y, fu1, fv1, AMBIENT },
                                 { x + 1, y1, y, fu1, fv0, AMBIENT }, { x + 1, y1, y + 1, fu0, fv0, AMBIENT })
                  end
                end
              end
            end
          end
        end
      end
    end
  end
  -- the belt stands round the map on its base: as far south as that is high
  local base = inst.base or 0
  zMap = function(z) return z + base end
  LEAN = inst.lean or 0                                              -- e3ds11: the belt leans as the map does
  for i = 1, treeBuf.n or #treeBuf do treeBuf[i][10] = base end      -- e3ds11: its trees stand on the base
  local okM, g, t = pcall(function() return toMesh(ground), toMesh(treeBuf) end)
  zMap = nil
  if not okM then error(g, 0) end
  return { ground = g, trees = t }
end

-- e3ds28: VoxelMesh_EmitBorder + VoxelTree_EmitBorder of 3410f93 (lib/Belt.lua):
-- every map but a room gets the belt (a cave's too, as upstream's !indoor),
-- each cell at its owner's edge level, the border block its owner's, the
-- edge fills laid, steps along it faced.  `list` is Render's instance list.
function Builder.belt28(inst, reach, list)
  local map, atlas = inst.map, inst.atlas
  local def = map and map.def or {}
  if Belt.indoorType(def.mapType) then return nil end                -- e3dsin1 (was the MAP_TYPE_ names only)
  if not (type(def.border) == "string" and #def.border >= 8) then return nil end
  AMBIENT = inst.high and Shadow.AMBIENT_HIGH or Shadow.AMBIENT_LOW
  local clock = love and love.timer and love.timer.getTime
  local t0 = clock and clock() or 0
  local W = Belt.world(list, {
    water = function(I, id)
      local rec = I.inst and I.inst.atlas and I.inst.atlas.record
      local t = rec and rec.tiles
      if not (t and t.attributes) then return false end
      local ok, b = pcall(t.attributes, t, id)
      return ok and WATER[b] or false
    end,
    treePart = function(id)
      if not id or id < 0 or not inst.usesTrees then return -1 end
      return treePart(inst.sec, id, inst.fullTrees)
    end,
  })
  local base = inst.base or 0
  local ground, treeBuf = newBuf(), newBuf()
  local function lifted(a) return { a[1], base + a[2], a[3], a[4], a[5], a[6] } end
  local out = {
    shades = { SHADE_TOP, SHADE_SOUTH, SHADE_NORTH, 0.85, AMBIENT },   -- (the old belt's turned faces)
    uv = function(id) if not id or id < 0 then return nil end return Atlas.uv(atlas, id) end,
    quad = function(a, b, c, d) quad(ground, lifted(a), lifted(b), lifted(c), lifted(d)) end,
  }
  local x0, y0, x1, y1 = -reach, -reach, inst.width + reach, inst.height + reach
  Belt.emit(W, out, x0, y0, x1, y1)
  -- e3ds28: EmitSeamSkirt's belt half - an edge lowered under the belt closed by a wall of its own drawing
  out.tileUV = function(I, x, y)                                       -- e3ds28
    local bi = I.inst and I.inst.block
    local ok, id = pcall(bi or function() return nil end, x - I.x, y - I.y)
    if not (ok and id) then return nil end
    return Atlas.uv(atlas, id)
  end
  local skirtFrom, skirtOk, skirtErr = ground.n, true, nil
  if os.getenv("E3DS_SKIRT28") ~= "0" then skirtOk, skirtErr = pcall(Belt.skirts, W, out) end   -- e3ds28
  Builder.skirtStats28 = { quads = (ground.n - skirtFrom) / 6, err = not skirtOk and tostring(skirtErr) or nil }
  -- the trees at their cells' levels, standing whole (foot = their ground)
  local function levelOf(x, y)
    local _, l, s = Belt.level(W, x, y)
    return l, s
  end
  local beltE = {
    sec = inst.sec, full = inst.fullTrees, border = true,
    block = function(x, y) return Belt.metatile(W, x, y) end,
    lift = levelOf,
    rock = function() return nil end,
    ground = function(x, y, u0, v0, u1, v1, decal)
      local l, s = levelOf(x, y)
      local f = base + l
      local yy = f + (decal and 0.02 or 0)
      quad(treeBuf, { x, yy, y + s, u0, v0, 1, f }, { x + 1, yy, y + s, u1, v0, 1, f },
                    { x + 1, yy, y + 1 + s, u1, v1, 1, f }, { x, yy, y + 1 + s, u0, v1, 1, f })
    end,
    card = function(v, lift, shift)
      local f = base + (lift or 0)
      local s = shift or 0
      quad(treeBuf, { v[1][1], f + v[1][2], v[1][3] + s, v[1][4], v[1][5], 0.95, f },
                    { v[2][1], f + v[2][2], v[2][3] + s, v[2][4], v[2][5], 0.95, f },
                    { v[3][1], f + v[3][2], v[3][3] + s, v[3][4], v[3][5], 0.95, f },
                    { v[4][1], f + v[4][2], v[4][3] + s, v[4][4], v[4][5], 0.95, f })
    end,
  }
  if inst.usesTrees then
    for y = y0, y1 - 1 do
      for x = x0, x1 - 1 do
        if Belt.treeAt(W, x, y) then
          local id = Belt.metatile(W, x, y)
          local part = treePart(inst.sec, id, inst.fullTrees)
          TreeArt.borderCell(beltE, x, y, id, part)
          if not TreeArt.laysGround(inst.sec, id, inst.fullTrees) then
            local wu0, wv0, wu1, wv1 = Atlas.uv(atlas, treeGround(inst.sec, id, inst.fullTrees))
            if wu0 then
              local l, s = levelOf(x, y)
              local f = base + l
              quad(ground, { x, f, y + s, wu0, wv0, 1 }, { x + 1, f, y + s, wu1, wv0, 1 },
                           { x + 1, f, y + 1 + s, wu1, wv1, 1 }, { x, f, y + 1 + s, wu0, wv1, 1 })
            end
          end
        end
      end
    end
  end
  Builder.beltStats28 = { cells = (x1 - x0) * (y1 - y0), quads = (ground.n + treeBuf.n) / 6,
                          ms = clock and (clock() - t0) * 1000 or 0 }
  zMap = function(z) return z + base end
  LEAN = inst.lean or 0
  local okM, g, t = pcall(function() return toMesh(ground), toMesh(treeBuf) end)
  zMap = nil
  if not okM then error(g, 0) end
  return { ground = g, trees = t, world = W }                        -- (world: the probes' and tests')
end                                                                  -- e3ds28

return Builder
