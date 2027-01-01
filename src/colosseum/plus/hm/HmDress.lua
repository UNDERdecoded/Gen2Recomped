-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 8: the ORRE LOOK for assembled rooms, CURATED per surface (COLOSSEUM_PLUS.md
-- 16.4 / 16.11). Round 7's automatic kit pick (hm/HmKit) chose a whole material of a disc room and
-- tiled it - but Colosseum's room materials sample ONE 1024 x 1024 ATLAS per room (a packed sheet of
-- many small textures: floor plates, rusty panels, crates, signs), so a tiled atlas came out as a
-- garbled patchwork. Here every surface of a new room names, BY REFERENCE, one disc room's material
-- (its atlas) AND the texel rectangle of the one sub-texture it wants, as the disc model's own UVs use
-- it:
--
--   ground.dress = {
--     floor = { room = "<disc room>", mat = <1-based material>, px = { x, y, w, h }, tile = <u> },
--     wall  = { ... , tile = <u> },   -- tile = the width (u) one copy of the rectangle covers
--     band  = { ... , h = <u> },       -- optional: a lower wall band (wainscot) of height h
--     trim  = { ... }, plate = { ... },-- optional: the wall tops / the plates (daises, mats)
--   }
--
-- The picture is the player's own cache (TexCache by the material's 32-character texture name);
-- nothing is copied, only the room name, the material number and four texel numbers are data.
-- Every face is cut into tiles that each show the rectangle once (a partial tile shows a partial
-- rectangle, so nothing stretches), with the rectangle pulled in by half a texel (no atlas bleed).
-- The editor's KIT picker (PlusKitPicker) chooses and exports these records.

local Models = require("src.colosseum.plus.hm.HmModels")

local M = {}
M.SURFACES = { "floor", "wall", "band", "trim", "plate" }
M.cache = {}       -- [room] = { list of { index, tex, count } } (the room's textured materials)
M.stats = { builds = 0, resolved = 0, missing = 0 }

-- ---- resolving a surface record against the player's cache ------------------------------------
-- the textured materials of a disc room: { { index = 1-based material, tex = name, count = tris } }
function M.materials(f, room, withTranslucent)
  if withTranslucent then
    -- (round 8: the water skin) every textured material, translucent ones marked
    local key = room .. "#all"
    if M.cache[key] ~= nil then return M.cache[key] or nil end
    local rec
    for _, r in ipairs(f and f.rooms or {}) do if r.name == room and not r.plusRoom then rec = r; break end end
    if not rec and f and f.index then for _, r in ipairs(f.index.rooms or {}) do if r.name == room then rec = r; break end end end -- polish3: a disc room with no collision file (Snagem's S2_out_1) is not in the field's room list: the import index has it
    local list = false
    if rec and rec.file and f.cache then
      local Cmdl = require("src.colosseum.CmdlFormat")
      local stored = f.cache:read(rec.file)
      local bytes = stored and Cmdl.decompress(stored)
      local m = bytes and Cmdl.parse(bytes)
      if m then
        list = {}
        for i, mat in ipairs(m.materials) do
          if mat.texture then list[#list + 1] = { index = i, tex = m.textures[mat.texture + 1], count = math.floor(mat.count / 3), translucent = mat.translucent } end
        end
      end
    end
    M.cache[key] = list
    return list or nil
  end
  if M.cache[room] ~= nil then return M.cache[room] or nil end
  local rec
  for _, r in ipairs(f and f.rooms or {}) do if r.name == room and not r.plusRoom then rec = r; break end end
  if not rec and f and f.index then for _, r in ipairs(f.index.rooms or {}) do if r.name == room then rec = r; break end end end -- polish3: (as above)
  local list = false
  if rec and rec.file and f.cache then
    local Cmdl = require("src.colosseum.CmdlFormat")
    local stored = f.cache:read(rec.file)
    local bytes = stored and Cmdl.decompress(stored)
    local m = bytes and Cmdl.parse(bytes)
    if m then
      list = {}
      for i, mat in ipairs(m.materials) do
        if mat.texture and not mat.translucent then
          list[#list + 1] = { index = i, tex = m.textures[mat.texture + 1], count = math.floor(mat.count / 3) }
        end
      end
    end
  end
  M.cache[room] = list
  return list or nil
end

-- the texture size (texels) of a cache texture name
function M.texSize(f, tex)
  local t = f and f.index and f.index.textures and f.index.textures[tex]
  if t and t.w and t.h then return t.w, t.h end
  return 1024, 1024
end

-- pure: a texel rectangle -> UV rect { u0, u1, v0, v1 }, pulled in by half a texel
function M.rectUV(px, w, h)
  local x, y, rw, rh = px[1], px[2], px[3], px[4]
  local inset = 0.5
  return { (x + inset) / w, (x + rw - inset) / w, (y + inset) / h, (y + rh - inset) / h }
end

-- a surface record -> { tex, rect, tile, h, aspect } or nil (+ why)
function M.resolve(f, s)
  if type(s) ~= "table" or not s.room then return nil, "no record" end
  local list = M.materials(f, s.room)
  if not list then M.stats.missing = M.stats.missing + 1; return nil, "room " .. tostring(s.room) .. " not in the cache" end
  local tex
  for _, m in ipairs(list) do if m.index == s.mat then tex = m.tex end end
  if not tex then M.stats.missing = M.stats.missing + 1; return nil, ("material %s of %s"):format(tostring(s.mat), s.room) end
  local w, h = M.texSize(f, tex)
  local px = s.px or { 0, 0, w, h }
  M.stats.resolved = M.stats.resolved + 1
  -- league4 (`mirror = true`, user: VR's ground "square, no smooth blending"): every other tile shows the rectangle
  -- flipped, so a crop that is not seamless meets itself edge-to-edge (no hard square seams); M.face reads rect.mirror
  local rect = M.rectUV(px, w, h)
  if s.mirror then rect.mirror = true end
  return { tex = tex, rect = rect, tile = s.tile or 32, h = s.h, aspect = (px[4] > 0) and px[3] / px[4] or 1, px = px, tw = w, th = h }
end

-- ---- tiled faces --------------------------------------------------------------------------------
local WHITE = { 236, 236, 236 }

-- one face from origin o along unit vectors U (length lu) and V (length lv), tiles tu x tv, each tile
-- showing rect once; normal n; the face's V runs "up" (walls) or "+z" (floors)
function M.face(B, o, U, V, lu, lv, tu, tv, rect, n, c)
  c = c or WHITE
  local nu, nv = math.max(1, math.ceil(lu / tu - 1e-6)), math.max(1, math.ceil(lv / tv - 1e-6))
  local r = rect
  for i = 0, nu - 1 do
    local a0, a1 = i * tu, math.min(lu, (i + 1) * tu)
    local fu = (a1 - a0) / tu
    for j = 0, nv - 1 do
      local b0, b1 = j * tv, math.min(lv, (j + 1) * tv)
      local fv = (b1 - b0) / tv
      local function P(a, b) return { o[1] + U[1] * a + V[1] * b, o[2] + U[2] * a + V[2] * b, o[3] + U[3] * a + V[3] * b } end
      local u0, u1 = r[1], r[1] + (r[2] - r[1]) * fu
      -- image v runs down: the tile's lower edge shows the rectangle's lower edge
      local vb, vt = r[4], r[4] - (r[4] - r[3]) * fv
      if r.mirror then -- league4: mirrored repeat (odd tiles flipped: edges meet their own copy)
        if i % 2 == 1 then u0, u1 = r[2], r[2] - (r[2] - r[1]) * fu end
        if j % 2 == 1 then vb, vt = r[3], r[3] + (r[4] - r[3]) * fv end
      end
      local p1, p2, p3, p4 = P(a0, b0), P(a1, b0), P(a1, b1), P(a0, b1)
      local uvs = { { u0, vb }, { u1, vb }, { u1, vt }, { u0, vt } }
      local pts = { p1, p2, p3, p4 }
      for _, k in ipairs({ 1, 2, 3, 1, 3, 4 }) do
        local p, uv, v, nn = pts[k], uvs[k], B.v, B.n
        v[nn + 1], v[nn + 2], v[nn + 3] = p[1], p[2], p[3]
        v[nn + 4], v[nn + 5] = uv[1], uv[2]
        v[nn + 6], v[nn + 7], v[nn + 8], v[nn + 9] = c[1], c[2], c[3], c[4] or 255
        v[nn + 10], v[nn + 11], v[nn + 12] = n[1], n[2], n[3]
        B.n = nn + 12
      end
    end
  end
end

-- the tile height of a wall surface: keeps the rectangle's own texel aspect
local function tileH(s) return s.tile / math.max(0.05, s.aspect) end

-- an axis box's four sides (walls) + top (trim), y0..y1; sides = { surface buffers }
function M.box(bufs, S, x0, z0, x1, z1, y0, y1, shade)
  local wall, band, trim = bufs.wall, bufs.band, bufs.trim or bufs.wall
  local sw, sb, st = S.wall, S.band, S.trim or S.wall
  local bh = (band and sb and sb.h) and math.min(sb.h, y1 - y0) or 0
  local sides = {
    { { x0, y0, z0 }, { 1, 0, 0 }, x1 - x0, { 0, 0, -1 } },
    { { x1, y0, z0 }, { 0, 0, 1 }, z1 - z0, { 1, 0, 0 } },
    { { x1, y0, z1 }, { -1, 0, 0 }, x1 - x0, { 0, 0, 1 } },
    { { x0, y0, z1 }, { 0, 0, -1 }, z1 - z0, { -1, 0, 0 } },
  }
  for k, sd in ipairs(sides) do
    local c = (k % 2 == 0) and { 220, 220, 220 } or WHITE
    if shade == false then c = WHITE end
    if bh > 0 then
      M.face(band, sd[1], sd[2], { 0, 1, 0 }, sd[3], bh, sb.tile, tileH(sb), sb.rect, sd[4], c)
    end
    local o = { sd[1][1], sd[1][2] + bh, sd[1][3] }
    if y1 - y0 - bh > 0.01 then M.face(wall, o, sd[2], { 0, 1, 0 }, sd[3], y1 - y0 - bh, sw.tile, tileH(sw), sw.rect, sd[4], c) end
  end
  -- the top
  M.face(trim, { x0, y1, z0 }, { 1, 0, 0 }, { 0, 0, 1 }, x1 - x0, z1 - z0, st.tile, st.tile / math.max(0.05, st.aspect), st.rect, { 0, 1, 0 }, { 200, 200, 200 })
end

-- ---- the room --------------------------------------------------------------------------------
-- build the meshes of an assembled room from its ground def: returns { { verts, tex } ... }, tris, why
function M.build(f, def)
  local dress = def.dress
  local S, why = {}, {}
  for _, k in ipairs(M.SURFACES) do
    if dress[k] then
      local r, w = M.resolve(f, dress[k])
      S[k] = r
      if not r then why[#why + 1] = k .. ": " .. tostring(w) end
    end
  end
  if not (S.floor and S.wall) then return nil, 0, table.concat(why, "; ") .. " (floor and wall are needed)" end
  local bufs = {}
  for _, k in ipairs(M.SURFACES) do if S[k] then bufs[k] = Models.buf() end end
  local x0, z0, x1, z1 = def.x0, def.z0, def.x1, def.z1
  -- floor: one face over the room, tiles of the floor's own size (square in texels)
  local sf = S.floor
  -- league4 (user: "a REFLECTIVE floor like Realgam Tower"): `gloss = { a = 0..1, depth = u, under = { r, g, b } }` draws
  -- the room's floor as a polished, see-through sheet (its own translucent part, vertex alpha a) over a dark UNDER-FLOOR
  -- `depth` below: the props' baked reflections (Realgam's pillars / fountains, sunk so their mirrored halves hang below
  -- y 0) show through it as in the tower. The collision floor is unchanged.
  local gl = type(def.gloss) == "table" and def.gloss or nil
  if gl then
    bufs.gloss = Models.buf()
    M.face(bufs.gloss, { x0, 0, z0 }, { 1, 0, 0 }, { 0, 0, 1 }, x1 - x0, z1 - z0, sf.tile, sf.tile / math.max(0.05, sf.aspect), sf.rect, { 0, 1, 0 }, { 255, 255, 255, math.floor(255 * (gl.a or 0.6)) })
    local u = gl.under or { 46, 40, 36 }
    M.face(bufs.floor, { x0, -(gl.depth or 70), z0 }, { 1, 0, 0 }, { 0, 0, 1 }, x1 - x0, z1 - z0, sf.tile, sf.tile / math.max(0.05, sf.aspect), sf.rect, { 0, 1, 0 }, { u[1], u[2], u[3] })
  else
  M.face(bufs.floor, { x0, 0, z0 }, { 1, 0, 0 }, { 0, 0, 1 }, x1 - x0, z1 - z0, sf.tile, sf.tile / math.max(0.05, sf.aspect), sf.rect, { 0, 1, 0 })
  end -- league4: gloss
  -- plates (daises / mats) { x0, z0, x1, z1, h }
  local plateBufs = { wall = bufs.plate or bufs.wall, band = nil, trim = bufs.plate or bufs.floor }
  local plateS = { wall = S.plate or S.wall, trim = S.plate or S.floor }
  for _, p in ipairs(def.plates or {}) do M.box(plateBufs, plateS, p[1], p[2], p[3], p[4], 0, p[5] or 0.6, false) end
  -- the perimeter + the inner walls
  local G = require("src.colosseum.plus.hm.HmGround")
  local h = def.wallH or G.WALL_H[def.kind or "hall"] or 34
  local P = def.perim or G.PERIM -- interiors1: a dressed interior's thin walls (drawn only; the collision keeps PERIM)
  local wb = { wall = bufs.wall, band = bufs.band, trim = bufs.trim }
  local open = def.openWalls == true -- im1: the room's four outer walls are a hall model of its own (assets/catalog/im1.lua); the collision keeps them
  if not open then M.box(wb, S, x0 - P, z0 - P, x1 + P, z0, 0, h) end
  local so = G.south(def)
  if so then
    -- round 9: the game's interiors - a LOW cut south wall (the camera side), open doorways, a porch floor
    for _, pc in ipairs(open and {} or (G.southPieces(def, so))) do M.box({ wall = bufs.wall, trim = bufs.trim }, { wall = S.wall, trim = S.trim or S.wall }, pc[1], z1, pc[2], z1 + P, 0, so.h) end
    for _, g in ipairs(so.gaps) do
      -- the porch runs into the dark (as the disc's doorways do): four strips, each darker
      local n = 4
      if so.up then -- cpmap6: a way UP (polish/RoomLook6 `up`): four treads rising toward the light, a pale edge on each (they read as steps down before)
        n = 0
        for k = 0, 3 do
          local za, zb, y, v = z1 + so.porch * k / 4, z1 + so.porch * (k + 1) / 4, 1.1 * (k + 1), 150 + 30 * k
          M.face(bufs.floor, { g[1], y, za }, { 1, 0, 0 }, { 0, 0, 1 }, g[2] - g[1], zb - za, sf.tile, sf.tile / math.max(0.05, sf.aspect), sf.rect, { 0, 1, 0 }, { v, v, math.floor(v * 0.94) })
          M.face(bufs.floor, { g[1], y + 0.08, za }, { 1, 0, 0 }, { 0, 0, 1 }, g[2] - g[1], 1.2, sf.tile, sf.tile / math.max(0.05, sf.aspect), sf.rect, { 0, 1, 0 }, { 255, 250, 226 })
          M.face(bufs.floor, { g[1], y + 0.06, zb - 1.4 }, { 1, 0, 0 }, { 0, 0, 1 }, g[2] - g[1], 1.4, sf.tile, sf.tile / math.max(0.05, sf.aspect), sf.rect, { 0, 1, 0 }, { 84, 80, 74 })
        end
      end
      for k = 0, n - 1 do
        local v = math.floor(236 * (1 - k / n) ^ 1.6)
        M.face(bufs.floor, { g[1], 0, z1 + so.porch * k / n }, { 1, 0, 0 }, { 0, 0, 1 }, g[2] - g[1], so.porch / n, sf.tile, sf.tile / math.max(0.05, sf.aspect), sf.rect, { 0, 1, 0 }, { v, v, v })
      end
    end
  else
    M.box(wb, S, x0 - P, z1, x1 + P, z1 + P, 0, def.southH or h) -- polish7: a lower camera-side wall (HmGround `southH`)
  end
  if not open then
    M.box(wb, S, x0 - P, z0, x0, z1, 0, h)
    M.box(wb, S, x1, z0, x1 + P, z1, 0, h)
  end
  for _, w in ipairs(require("src.colosseum.plus.polish.PolishEdge").drawWalls(def, true)) do M.box(wb, S, w[1], w[2], w[3], w[4], 0, w[5] or h) end -- polish8: drawn through the camera cut (polish/PolishEdge.drawWalls; zfight1: set apart there)
  -- round 9 (verticality): RAMPS drawn as flights of STAIRS (one step per ~8 u; the collision is the smooth ramp)
  for _, r in ipairs(def.ramps or {}) do
    local axis = r.axis or "z"
    local len = axis == "x" and (r[3] - r[1]) or (r[4] - r[2])
    local n = math.max(2, math.floor(len / 8 + 0.5))
    local h0, h1 = r[5] or 0, r[6] or 30
    for k = 0, n - 1 do
      local a0, a1 = len * k / n, len * (k + 1) / n
      local hk = h0 + (h1 - h0) * (k + 0.5) / n
      local bx0, bz0, bx1, bz1 = r[1], r[2], r[3], r[4]
      if axis == "x" then bx0, bx1 = r[1] + a0, r[1] + a1 else bz0, bz1 = r[2] + a0, r[2] + a1 end
      if hk > 0.3 and r.draw ~= false then -- cpol4: a ramp with draw = false is dressed by a stair model (ocean/OceanShape.snapRamp keeps the key)
        M.box({ wall = bufs.band or bufs.wall, trim = bufs.plate or bufs.floor }, { wall = S.band or S.wall, trim = S.plate or S.floor }, bx0, bz0, bx1, bz1, 0, hk, false)
      end
    end
  end
  -- round 9: raised levels (ledges / mesa tiers): the wall kit on the sides, the FLOOR surface on top
  local seamW = def.seamFree and not def.noLevelDraw and pcall(require("src.colosseum.plus.polish.LevelSeamW").draw, M, { wall = bufs.wall, band = bufs.band, floor = bufs.floor }, S, def.levels or {}) -- polishwrap1: seam-free tiers (polish/LevelSeamW)
  for _, l in ipairs(require("src.colosseum.plus.zfight.ZGeom").levels((def.noLevelDraw or seamW) and {} or def.levels or {})) do -- zfight1: a DRAW copy with coincident faces / tops set apart (plus/zfight/ZGeom); kyogre9: an ocean room's smooth tier tops draw instead (ocean/OceanShape smoothTops)
    M.box({ wall = bufs.wall, band = bufs.band, trim = bufs.floor }, { wall = S.wall, band = S.band, trim = S.floor }, l[1], l[2], l[3], l[4], 0, l[5] or 30)
  end
  local out, tris = {}, 0
  for _, k in ipairs(M.SURFACES) do
    local B = bufs[k]
    if B and B.n > 0 then out[#out + 1] = { verts = B.v, tex = S[k].tex, surface = k }; tris = tris + B.n / 36 end
  end
  if bufs.gloss then out[#out + 1] = { verts = bufs.gloss.v, tex = S.floor.tex, surface = "floor", translucent = true }; tris = tris + bufs.gloss.n / 36 end -- league4: the polished floor, drawn after the room
  M.stats.builds = M.stats.builds + 1
  return out, tris, #why > 0 and table.concat(why, "; ") or nil
end

-- the parts as one CmdlMesh (one material per surface)
function M.mesh(f, parts)
  local Cmdl = require("src.colosseum.CmdlFormat")
  local meshes = {}
  for _, p in ipairs(parts) do
    meshes[#meshes + 1] = { verts = p.verts, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = p.cull or 0, --[[ cptc1: polish/OneSide1 ]] texture = { name = p.tex, wrapS = p.wrap or 0, wrapT = p.wrap or 0 } } -- cpfloor1: p.wrap = 1 (repeat) on a ground sheet (polish/FloorTex1)
    if p.translucent then meshes[#meshes].translucent = true end -- polish2: soft-edged ground patches / foam (vertex alpha)
  end
  local bytes = Cmdl.build({ meshes = meshes }, function(t) return t and t.name or nil end)
  local cm, err = require("src.colosseum.render.CmdlMesh").fromBytes(bytes, f.texCache)
  if cm then cm._tc1bytes = bytes end -- cptc1: polish/CutAway1 makes its ray grid from these once, when first asked, and drops them
  if cm then pcall(function() require("src.colosseum.plus.zfight.ZBias").apply(cm, parts) end) end -- zfight1: layer ranks: a layer lying ON another wins its depth tie (plus/zfight/ZBias)
  return cm, err
end

return M
