-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ OPEN ROAD, ROAD round 7: VISIBLE ENTRANCES (user 2026-12-17: "many entrances (roadside caves ...) have no
-- visible door or opening; cave mouths don't read as enterable tunnels in the rock. Every enterable spot needs a clear
-- door or opening from the default camera and from the bike").
--
-- A road room's door into a CAVE (its `to.room` is a stop of kind "cave", or the room's own `cave` flag) gets a CAVE
-- MOUTH where the trigger is, opening toward the road: a rock hood and cheeks (ORIGINAL boxes in the road's rock colour)
-- around a mine-style timber frame (two posts, a lintel), a DARK TUNNEL set back behind the trigger (near-black, so the
-- opening reads as a hole into the rock), library boulders and a ledge heaped behind and beside it (the outcrop the cave
-- is cut into, by reference), a lantern post and a signpost by the way in. The mouth never covers the trigger (Wes walks
-- into the opening and the door takes him) and its boulders stand clear of it.
-- Outpost / building doors already wear the disc's own door panels (assets/Buildings, style.door: hm/HmDoor).

local M = {}
M.OFF = false
M.stats = { mouths = 0, pieces = 0 }
M.ROCK = { 150, 108, 78 }
M.ROCK_DARK = { 112, 80, 58 }
M.WOOD = { 104, 76, 52 }
M.DARK = { 14, 11, 9 }
M.MODEL = "road_pola.cave_mouth" -- polishA: the library mouth model (nil = round 7's coloured boxes)
M.CAVE_IDS = { to_desert_dugout = true, to_desert_ruin = true } -- polishA: R1's dugout / Sunken Shrine doors (added by quests/desert) get the cave mouth

-- the cave doors of a road room: { x, z, side (+1: the road lies at +x), id } (pure: tests)
function M.caveDoors(room, seg)
  local out = {}
  if not (room and seg) then return out end
  local caves = {}
  for _, s in ipairs((room.segment or {}).stops or {}) do if s.kind == "cave" then caves[#caves + 1] = s end end
  for _, d in ipairs(room.doors or {}) do
    local target = d.to and d.to.room
    local isCave = d.cave == true or M.CAVE_IDS[d.id] == true -- polishA: doors added by quests (desert) named here
    for _, c in ipairs(caves) do
      if (target and ("plus:" .. c.id) == target) or ((d.x - c.x) ^ 2 + (d.z - c.z) ^ 2 < 60 * 60) then isCave = true end
    end
    if isCave and d.x and d.z then
      local side = (seg.roadX(d.z) >= d.x) and 1 or -1
      out[#out + 1] = { x = d.x, z = d.z, side = side, id = d.id }
    end
  end
  return out
end

-- polishA round 2: decor already standing where a quest-added door's mouth goes (the rock hood, the tunnel behind it,
-- the walk-in in front) is taken away with its collider - the dugout's hoodoo pair stood through the tunnel, a rock slab
-- before the opening
M.CLEAR_R = 78
function M.clearAround(st, m)
  if not (st and st.decor and st.frame) then return 0 end
  local wx, wz = st.frame:toWorld(m.x - m.side * 20, m.z)
  local n = 0
  for i = #st.decor, 1, -1 do
    local a = st.decor[i]
    local ref = tostring(a.pieceRef)
    if a.x and (a.x - wx) ^ 2 + (a.z - wz) ^ 2 < M.CLEAR_R ^ 2 and not ref:find("lantern") and not ref:find("sign") and not ref:find("lamp") then
      table.remove(st.decor, i); n = n + 1
      local cs = st.coll and st.coll.circles
      for k = #(cs or {}), 1, -1 do if math.abs(cs[k].x - a.x) < 0.01 and math.abs(cs[k].z - a.z) < 0.01 then table.remove(cs, k) end end
    end
  end
  M.stats.cleared = (M.stats.cleared or 0) + n
  return n
end

-- the library pieces of every mouth (called before RoadMerge bakes the decor)
M.BOULDERS = { "desert.boulder_b", "desert.boulder_c", "desert.boulder_d", "desert.boulder_e" }
function M.pieces(st, f, session)
  if M.OFF then return end
  local room = st and st.rec and st.rec.plusRoom
  local content = session and session.watcher and session.watcher.content
  if not (room and content and st.seg) or st.seg.sea or st.seg.seabed then return end
  local Decor = require("src.colosseum.plus.road.RoadDecor")
  for _, m in ipairs(M.caveDoors(room, st.seg)) do if M.CAVE_IDS[m.id] then M.clearAround(st, m) end end -- polishA round 2: the quest-added doors' mouths stand clear (the dugout's hoodoo / slab)
  for _, m in ipairs(M.caveDoors(room, st.seg)) do
    local s = m.side
    local face = s > 0 and 90 or 270 -- the opening's facing (toward the road), degrees in road units
    local list = { -- (behind the rock hood, never over the opening; the desert boulders are big already at 1.0)
      { M.BOULDERS[1], m.x - s * 120, m.z - 60, 0.9, true }, { M.BOULDERS[2], m.x - s * 125, m.z + 58, 0.9, true },
      { M.BOULDERS[3], m.x - s * 160, m.z, 1.2, true }, { "desert.rock_stack", m.x - s * 175, m.z + 40, 1.2, false },
      { "original3.lantern_post", m.x + s * 18, m.z - 46, 1.0, false }, { "signage.signpost", m.x + s * 30, m.z + 52, 1.3, false },
    }
    if M.MODEL and Decor.place(st, f, content, M.MODEL, m.x - s * 6, m.z, face, 1.0, false) then M.stats.pieces = M.stats.pieces + 1; m.modelled = true end -- polishA: the mouth itself = an ORIGINAL model (rock outcrop, timber frame, dark tunnel; make_library_models_pola.py), not flat boxes
    for i, p in ipairs(list) do
      if Decor.place(st, f, content, p[1], p[2], p[3], face + (i % 3) * 23, p[4], p[5]) then M.stats.pieces = M.stats.pieces + 1 end
    end
  end
end

-- the mouths' own geometry: one opaque mesh per road (drawn with the gates)
function M.build(st)
  if M.OFF then return nil end
  local room = st and st.rec and st.rec.plusRoom
  local seg = st and st.seg
  if not (room and seg) or seg.sea or seg.seabed then return nil end
  local doors = M.caveDoors(room, seg)
  if #doors == 0 then return nil end
  local G = require("src.colosseum.plus.road.RoadGate")
  local fr = seg.frame
  local B = { v = {}, n = 0 }
  for _, m in ipairs(doors) do
    local s = m.side
    local y0 = seg.heightL(m.x, m.z) - 1
    local function bx(dx, dz, ya, yb, hw, hd, c) if M.MODEL then return end G.box(B, fr, m.x + s * dx, m.z + dz, y0 + ya, y0 + yb, hw, hd, c, 0) end -- polishA: no boxes under the library model
    -- the dark tunnel behind the trigger (its front face is the hole)
    bx(-38, 0, -2, 44, 18, 26, M.DARK)
    -- the rock cheeks and the hood over the opening
    bx(-30, -40, -4, 62, 24, 14, M.ROCK)
    bx(-30, 40, -4, 62, 24, 14, M.ROCK)
    bx(-34, 0, 44, 74, 28, 54, M.ROCK)
    bx(-46, 0, 70, 92, 22, 40, M.ROCK_DARK)
    -- the timber frame: two posts and the lintel, just in front of the rock
    bx(-12, -27, -1, 46, 3, 3, M.WOOD)
    bx(-12, 27, -1, 46, 3, 3, M.WOOD)
    bx(-12, 0, 42, 49, 4, 33, M.WOOD)
    -- the rock is solid: the cheeks and the tunnel's back (the trigger in front stays free)
    if st.coll and st.coll.addCircle then
      for _, c in ipairs({ { -30, -42, 15 }, { -30, 42, 15 }, { -56, 0, 20 } }) do
        local wx, wz = fr:toWorld(m.x + s * c[1], m.z + c[2])
        st.coll:addCircle(wx, wz, c[3])
      end
    end
    M.stats.mouths = M.stats.mouths + 1
  end
  if #B.v == 0 then return nil end -- polishA: the model draws the mouth (collision added above)
  local Cmdl = require("src.colosseum.CmdlFormat")
  local bytes = Cmdl.build({ meshes = { { verts = B.v, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0 } } }, function() return nil end)
  local ok, mesh = pcall(require("src.colosseum.render.CmdlMesh").fromBytes, bytes)
  if not ok then return nil end
  return { mesh = mesh, which = "mouths", style = "cave", tris = B.n / 36 }
end

return M
