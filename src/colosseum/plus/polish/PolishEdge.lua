-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POLISH round 8: THE CAMERA-SIDE EDGE of an open + room (COLOSSEUM_PLUS.md 17.2x).
--
-- Round 7 fixed one room (the canal terrace) whose south perimeter - the wall between the camera and Wes - stood 56 u
-- tall: from the default camera it filled the whole frame whenever Wes walked near it, zoomed out it was a slab across
-- the lower third with nothing (a pale void) below it. Round 8's sweep (the polish8 audit) found the same wall in six more
-- open rooms (the Day-Care meadow, the junk market, the quarry, the fog flats, the oasis and its sunken spring, the
-- freight depot). The disc's own outdoor rooms never put a wall on the camera side: the ground ends at a low edge and
-- drops away. A room's `ground.polish.edge` record says how its south side ends; this module turns it, at content load
-- (one "-- polish8" line in PlusContent), into the pieces the existing builders already draw:
--   ground.southH            the perimeter's camera-side wall kept as a lip (HmGround / HmDress / PolishTerrain honour it)
--   ground.polish.hall.boxes a low parapet (wall, coping) on the lip's outer side, the retaining face below it, a footing
--   ground.polish.hall.posts piers in the parapet's rhythm, clear of the way out
--   ground.polish.hall.apron the land beyond, `drop` u below the room's floor, fading out (no void past the edge)
--
--   edge = {
--     h = 5,             -- the parapet's height over the floor (0 = no parapet: the lip and the face only)
--     s = "wall",        -- the parapet's surface (a name in ground.dress / terrain.surfaces / hall.surfaces)
--     cap = "trim",      -- the coping's surface (false = none)
--     face = "wall",     -- the retaining face's surface
--     drop = 16,         -- how far the land beyond lies below the floor
--     tint = {..}?, capTint = {..}?, faceTint = {..}?,
--     posts = { every = 48, w = 6, h = 12, s?, cap? }?,   -- piers (skipped within `clear` u of the way-out x)
--     clear = { x, ... }?,                               -- way-out x positions (no pier in front of them)
--     apron = { s = "floor", depth = 420, tint?, hold = 0.55 }?,
--     lip = 1,           -- the kept wall's height (ground.southH)
--   camCut = { h = 12, keep = { wall indices }?, south = "split"?, pitch = rad? }   -- see M.cutWalls (polish9: pitch = the
--                                                                                   room's own framing camera, e.g. roadCam)
--   polish9: the apron and the rim (a default one when the edge names none) are SOLID land (PolishHall `solid`): no fade
--   into the clear colour, which zoomed out read as a pale void below the parapet and past the corners.
--     rim = { w, s, tint }?,  -- PolishHall's rim (the wall tops carried outward) when the room has none
--   }
-- Visual only: the collision is the room's own (the perimeter box still holds Wes in). Pure Lua (no love.*): the
-- content tests run it.

local M = {}
M.stats = { applied = 0 }

local function hallOf(g)
  g.polish = g.polish or {}
  if g.polish.hall == nil or g.polish.hall == false then g.polish.hall = {} end
  return g.polish.hall
end

-- the pieces for one ground record (pure: returns boxes, posts, apron; does not touch `g`)
function M.pieces(g, e)
  local G = require("src.colosseum.plus.hm.HmGround")
  local P = g.perim or G.PERIM
  local x0, x1, z1 = g.x0 - P, g.x1 + P, g.z1
  local zo = z1 + P                 -- the lip's outer face
  local h = e.h or 5
  local drop = e.drop or 16
  local boxes, posts = {}, {}
  if h > 0 then
    boxes[#boxes + 1] = { x0, 0, zo - 7, x1, h, zo, e.s or "wall", tint = e.tint }
    if e.cap ~= false then boxes[#boxes + 1] = { x0, h, zo - 7.6, x1, h + 1.2, zo + 0.8, e.cap or "trim", tint = e.capTint or e.tint } end
  end
  boxes[#boxes + 1] = { x0, -drop, zo, x1, 0.2, zo + 1.6, e.face or "wall", tint = e.faceTint or e.tint }
  boxes[#boxes + 1] = { x0, -drop, zo + 1.6, x1, -drop + 2.4, zo + 4.4, e.face or "wall", tint = e.faceTint or e.tint }
  local pp = e.posts
  if pp and h > 0 then
    local every, w = pp.every or 48, pp.w or 6
    local n = math.floor((x1 - x0) / every)
    local start = (x0 + x1) / 2 - n * every / 2
    for i = 0, n do
      local x = start + i * every
      local ok = x - w / 2 >= x0 and x + w / 2 <= x1
      for _, cx in ipairs(e.clear or {}) do if math.abs(x - cx) < (pp.gap or 20) then ok = false end end
      if ok then posts[#posts + 1] = { x = x, z = zo - 3.5, w = w, h = pp.h or (h + 7), s = pp.s or e.s or "wall", cap = pp.cap ~= false and (pp.cap or e.cap or "trim") or nil, tint = pp.tint or e.tint } end
    end
  end
  local a = e.apron or {}
  local apron = { depth = a.depth or 420, s = a.s or "floor", y = -drop, tint = a.tint, hold = a.hold or 0.55, side = a.side or 260, -- (wide sides: the zoomed-out corners see land, not sky)
    solid = a.solid ~= false } -- polish9: solid land to the frame edge (the fade into the clear colour read as a pale void zoomed out)
  return boxes, posts, apron
end

-- THE CAMERA CUT (ground.camCut = { h = 12 }?): an inner wall block (ground.walls) south of a walk hides Wes from the
-- field camera (pitch 0.85: the line from Wes to the eye rises tan 0.85 = 1.14 u per u toward the camera) - in the
-- caves and halls the sweep found Wes fully hidden behind 40-90 u partitions for whole stretches of floor. The disc's
-- rooms keep every camera-side wall low; here each such block keeps its full height where it does not hide anyone
-- and drops to a rock shelf / low wall (`h`) along its north side, D u deep - deep enough that the line of sight from
-- Wes standing against it clears the tall part (8 + 1.14 D >= the block's height). A block on the room's south edge
-- (a shoulder of the way in) or one too shallow to keep a tall part is drawn low as a whole. Visual only: ground.walls is
-- not touched (the collision boxes and the rooms' layout signatures stay); the drawing reads M.drawWalls. Pure.
M.SLOPE = math.tan(0.85)
function M.cutWalls(g, k)
  local G = require("src.colosseum.plus.hm.HmGround")
  local H = g.wallH or G.WALL_H[g.kind or "hall"] or 34
  local ch = (type(k) == "table" and k.h) or 12
  local out, n, low = {}, 0, {}
  local skip = {}
  for _, i in ipairs((type(k) == "table" and k.keep) or {}) do skip[i] = true end -- walls kept tall on purpose (indices)
  for i, w in ipairs(g.walls or {}) do
    local h = w[5] or H
    local x0, z0, x1, z1 = w[1], w[2], w[3], w[4]
    if h <= ch + 2 or z0 <= g.z0 + 0.01 or skip[i] then out[#out + 1] = w
    else
      local slope = (type(k) == "table" and k.pitch) and math.tan(k.pitch) or M.SLOPE -- polish9: a room framed by its own camera (the road caves' roadCam, pitch 0.62) cuts deeper
      local D = math.ceil((h - 8) / slope) + 2
      local splitSouth = type(k) == "table" and k.south == "split" -- (a room whose south shoulders frame its way in: split them too)
      if (z1 >= g.z1 - 0.01 and not splitSouth) or (z1 - z0) <= D + 16 then -- (no thin tall sliver left behind)
        local c = { x0, z0, x1, z1, ch, cut8 = true }; for kk, v in pairs(w) do if type(kk) ~= "number" then c[kk] = v end end
        out[#out + 1] = c; n = n + 1; low[#low + 1] = c
      else
        local a = { x0, z0, x1, z0 + D, ch, cut8 = true }; local b = { x0, z0 + D, x1, z1, h }
        for kk, v in pairs(w) do if type(kk) ~= "number" then a[kk] = v; b[kk] = v end end
        out[#out + 1] = a; out[#out + 1] = b; n = n + 1; low[#low + 1] = a
      end
    end
  end
  return out, n, low
end

-- the walls a room DRAWS (HmGround strata, HmDress boxes, PolishTerrain faces): the camera cut when the room has one
function M.drawWalls(def, forDraw)
  local list = M.drawWalls8(def)
  -- polish12: the drawing (HmGround / HmDress / PolishTerrain: forDraw = true) leaves out the walls polish/PolishSculpt
  -- draws as one sculpted rock surface; the audit and the tests (forDraw nil) still see every box
  if forDraw then
    local okS, Sc = pcall(require, "src.colosseum.plus.polish.PolishSculpt")
    if okS and Sc.active(def) then
      local keep = {}
      for _, w in ipairs(list) do if not Sc.sculpted(def, w) then keep[#keep + 1] = w end end
      list = keep
    end
    if def and def._cell6 then local okC6, C6 = pcall(require, "src.colosseum.plus.polish.CellTop6"); if okC6 then list = C6.expand(def, list) end end -- cpmap6: wide cut blocks drawn as the unlit rooms they stand for
    -- zfight1: the DRAWN walls set apart where they lie on each other / on the perimeter's faces (plus/zfight/ZGeom.after;
    -- the collision keeps def.walls)
    local okZ, Z = pcall(require, "src.colosseum.plus.zfight.ZGeom")
    if okZ and def and def.x0 and def.z0 and def.x1 and def.z1 then
      local G = require("src.colosseum.plus.hm.HmGround")
      local h = def.wallH or G.WALL_H[def.kind or "hall"] or 34
      local P = def.perim or G.PERIM
      list = Z.after({ { def.x0 - P, def.z0 - P, def.x1 + P, def.z0, h }, { def.x0 - P, def.z0, def.x0, def.z1, h }, { def.x1, def.z0, def.x1 + P, def.z1, h } }, list, h)
    end
  end
  return list
end
function M.drawWalls8(def)
  local walls = def and def.walls or {}
  if not (def and def.camCut and def.x0 and def.z0 and def.z1) then return walls end
  local c = def._cut8
  if c and c.src == walls and c.n == #walls then return c.list end
  local list = M.cutWalls(def, def.camCut)
  def._cut8 = { src = walls, n = #walls, list = list }
  return list
end

-- decor mounted on a lowered block above its new top (carved panels, sconces, pipes on the old face) goes with it
function M.dropMounted(hall, low)
  if not (hall and low and #low > 0) then return 0 end
  local dropped = 0
  local function on(x0, y0, z0, x1, z1, y1)
    for _, w in ipairs(low) do
      if y0 > 0.5 and (y1 or y0) > w[5] + 1 and x1 >= w[1] - 2 and x0 <= w[3] + 2 and z1 >= w[2] - 2 and z0 <= w[4] + 2 then return true end
    end
    return false
  end
  if hall.boxes then
    local keep = {}
    for _, b in ipairs(hall.boxes) do
      if on(math.min(b[1], b[4]), math.min(b[2], b[5]), math.min(b[3], b[6]), math.max(b[1], b[4]), math.max(b[3], b[6]), math.max(b[2], b[5])) then dropped = dropped + 1 else keep[#keep + 1] = b end
    end
    hall.boxes = keep
  end
  if hall.posts then
    local keep = {}
    for _, p in ipairs(hall.posts) do
      local hw = (p.w or 10) / 2
      if on(p.x - hw, p.y or 0, p.z - hw, p.x + hw, p.z + hw, (p.y or 0) + (p.h or 40)) then dropped = dropped + 1 else keep[#keep + 1] = p end
    end
    hall.posts = keep
  end
  return dropped
end

-- apply a room's edge / camera-cut records (idempotent)
function M.apply(rec)
  pcall(function() require("src.colosseum.plus.polish.PolishPatch").apply(rec) end) -- polish10: look patches kept out of generated room files (polish/PolishPatch)
  pcall(function() require("src.colosseum.plus.polish.PolishStruct").apply(rec) end) -- polish11: structure passes (polish/PolishStruct)
  pcall(function() require("src.colosseum.plus.polish.PolishWater").apply(rec) end) -- polish12: natural pool / dive outlines (polish/PolishWater)
  pcall(function() require("src.colosseum.plus.polish.Declutter1").apply(rec) end) -- cpmap1: the strewn filler thinned out, room by room (polish/Declutter1)
  pcall(function() require("src.colosseum.plus.polish.RoomLook2").apply(rec) end) -- cpmap2: a room's own camera, light and materials (polish/RoomLook2)
  local g = rec and rec.ground
  if not g or g._edge8 or not (g.x0 and g.x1 and g.z1) then return false end
  local done = false
  if g.camCut then
    local w, n, low = M.cutWalls(g, g.camCut) -- (g.walls stay as they are: the collision and the layout signatures; drawing asks M.drawWalls)
    M.stats.cut = (M.stats.cut or 0) + n
    local hall = g.polish and g.polish.hall
    if type(hall) == "table" then local d = M.dropMounted(hall, low); g._dropped8 = d; M.stats.dropped = (M.stats.dropped or 0) + d end
    -- polish9: a built hall's cut shelf gets a coping (the disc's cut walls end in a capped parapet, not a sawn edge);
    -- caves / canyons get rubble instead (polish/PolishTerrain.rubbleList)
    local cope = type(g.camCut) == "table" and g.camCut.cope or nil
    if cope == nil then cope = not (g.kind == "cave" or g.kind == "canyon") end
    if cope and #low > 0 then
      local h2 = hallOf(g)
      h2.boxes = h2.boxes or {}
      local s = (type(cope) == "string" and cope) or "trim"
      if type(g.camCut) == "table" and g.camCut.capTex then h2.surfaces = h2.surfaces or {}; h2.surfaces[s] = h2.surfaces[s] or g.camCut.capTex end -- polishB r2: a cut wall's top in its own picture (camCut.capTex: the room's dark top, not the white band)
      local coped = low -- cpmap6: the coping follows the walls as drawn (an opened block: its 5 u walls)
      pcall(function() local C6 = require("src.colosseum.plus.polish.CellTop6"); if C6.ON and C6.ROOMS[rec.id] then g._cell6 = rec.id; C6.furnish(rec, h2, low, s); coped = C6.expand(g, low) end end)
      for _, w in ipairs(coped) do
        local y = w[5] or 12
        h2.boxes[#h2.boxes + 1] = { w[1] - 0.8, y, w[2] - 0.8, w[3] + 0.8, y + 1.6, w[4], s, cope9 = true }
        h2.boxes[#h2.boxes + 1] = { w[1] - 0.4, y - 2.2, w[2] - 1.2, w[3] + 0.4, y - 1.4, w[4], s, cope9 = true } -- (the drip band under it)
      end
      M.stats.coped = (M.stats.coped or 0) + #low
      if type(g.camCut) == "table" and g.camCut.capTint then for _, b in ipairs(h2.boxes) do if b.cope9 then b.tint = b.tint or g.camCut.capTint end end end -- polishB r2: the cut tops shaded down (camCut.capTint)
    end
    -- the lights / glows of mounted torches on a lowered face go too (a flame in mid-air over a low shelf)
    local function over(x, y, z)
      for _, w in ipairs(low) do if y > w[5] + 1 and x >= w[1] - 10 and x <= w[3] + 10 and z >= w[2] - 2 and z <= w[4] + 2 then return true end end
      return false
    end
    if g.light and g.light.pts then local keep = {}; for _, q in ipairs(g.light.pts) do if not over(q[1], q[2], q[3]) then keep[#keep + 1] = q end end; g.light.pts = keep end
    if rec.look and rec.look.glows then local keep = {}; for _, q in ipairs(rec.look.glows) do if not over(q[1], q[2], q[3]) then keep[#keep + 1] = q end end; rec.look.glows = keep end
    done = true
  end
  local e = g.polish and g.polish.edge
  if type(e) == "table" and not require("src.colosseum.plus.hm.HmGround").south(g) then -- (an interior's cut wall + porch: not this)
    local boxes, posts, apron = M.pieces(g, e)
    g.southH = e.lip or 1
    local hall = hallOf(g)
    hall.boxes = hall.boxes or {}
    for _, b in ipairs(boxes) do hall.boxes[#hall.boxes + 1] = b end
    hall.posts = hall.posts or {}
    for _, p in ipairs(posts) do hall.posts[#hall.posts + 1] = p end
    if not hall.apron then hall.apron = apron end
    if type(e.rim) == "table" and not hall.rim then hall.rim = e.rim end -- the side walls' tops carried outward (no sky past the corners zoomed out)
    if e.rim == nil and not hall.rim then -- polish9: by default too - the land beside the room at its wall tops, solid to the frame edge
      local at = apron.tint or { 190, 186, 180 }
      hall.rim = { w = apron.side or 260, s = e.rimS or "trim", face = e.face or "wall", solid = true, tint = e.rimTint or { math.floor(at[1] * 0.92), math.floor(at[2] * 0.92), math.floor(at[3] * 0.92) } }
    end
    if type(hall.rim) == "table" and hall.rim.solid == nil and apron.solid then hall.rim.solid = true end -- polish9 (an edge's own rim: solid as well)
    done = true
  end
  if done then g._edge8 = true; M.stats.applied = M.stats.applied + 1 end
  return done
end

-- BURIED PROPS (the sweep's flat class): PlusField snaps a + prop to the floor only within two steps of its own y; on a
-- relief knoll / dune more than 10 u high a prop placed at y 0 stays under the ground (low ferns, planks, flowers
-- vanished in Driftwood, Saltwind, the oasis, the market, the sea cave). Once per actor in a room with relief: when the
-- ground at its foot stands over it, it is lifted onto the ground (never lowered: hanging / raised pieces keep theirs).
function M.settle(f)
  local co = f and f.coll
  local base = co and (co.hmBase or co)
  if not (base and base.relief and f.npcs) then return 0 end
  local n = 0
  for _, a in ipairs(f.npcs) do
    if a.plus and a.plusKind == "props" and not a._settled8 and a.x then
      a._settled8 = true
      local ok, y = pcall(require("src.colosseum.plus.polish.PolishRelief").floorH, base.relief, a.x, a.z) -- (the relief alone: a level / lift never lifts anything)
      if ok and type(y) == "number" and y > (a.y or 0) + 0.5 then a.y = y; n = n + 1 end
    end
  end
  M.stats.settled = (M.stats.settled or 0) + n
  return n
end

return M
