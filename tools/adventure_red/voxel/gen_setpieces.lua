-- tools/adventure_red/voxel/gen_setpieces.lua   (headless; OUT = the profile dir)
--   OUT=mods/DRAMATIC_SHAPE/data/adventure_red  python tools/run_lua_headless.py <this>
-- Writes the Adventure Red set-piece profile:
--   <OUT>/setpieces.lua                      the pattern table (copied from
--                                            tools/adventure_red/voxel/setpiece_patterns.lua)
--   <OUT>/models/<name>.setpiece.lua         one model per pattern: the authored Blender model
--                                            when tools/blender/adventure_red_setpieces/models/ has it, else a placeholder
--
-- Phase 4 models are PLACEHOLDERS: a plain low-poly lathe ("blob") wearing the
-- tree's own art by front projection -- world x is the art column, height is
-- the art row -- so the shape is round and the texels are Adventure Red's.
-- Phase 5 replaces them with Blender models in the same format.
--
-- MODEL FORMAT:
--   { version = 1, name, footprint = { w, h },   -- cells; origin = NW cell
--     tris = { { {x,y,z, mt,px,py}, {..}, {..} }, ... } }
--   x east / y up / z south in world pixels from the footprint origin; each
--   vertex's texel is (Adventure Red metatile id, pixel x, pixel y) and all
--   three texels of a triangle lie in ONE 8x8 tile of ONE metatile (the atlas
--   does not store a metatile's four tiles side by side), so every triangle is
--   clipped on the 8 px art grid here.  No pixels are written.
package.path = './?.lua;./?/init.lua;' .. package.path
local OUT = assert(os.getenv('OUT'), 'set OUT'):gsub('\\', '/'):gsub('/*$', '')
local patterns = dofile('tools/adventure_red/voxel/setpiece_patterns.lua')

-- ---- serialisation --------------------------------------------------------
local function num(v)
  if v == math.floor(v) then return string.format('%d', v) end
  return (string.format('%.3f', v):gsub('0+$', ''):gsub('%.$', ''))
end
local function ser(v, ind)
  ind = ind or ''
  if type(v) == 'number' then return num(v) end
  if type(v) == 'string' then return string.format('%q', v) end
  if type(v) == 'boolean' then return tostring(v) end
  -- the sequence part only: `#` of a sparse id table may land past a hole
  local keys, n = {}, 0
  while v[n + 1] ~= nil do n = n + 1 end
  for k in pairs(v) do if not (type(k) == 'number' and k >= 1 and k <= n and k == math.floor(k)) then keys[#keys + 1] = k end end
  table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
  local flat = true
  for i = 1, n do if type(v[i]) == 'table' then flat = false end end
  if #keys == 0 and flat then
    local parts = {}
    for i = 1, n do parts[i] = ser(v[i]) end
    return '{ ' .. table.concat(parts, ', ') .. ' }'
  end
  local out, ni = { '{' }, ind .. '  '
  for i = 1, n do out[#out + 1] = ni .. ser(v[i], ni) .. ',' end
  for _, k in ipairs(keys) do
    local kk = type(k) == 'string' and k:match('^[%a_][%w_]*$') and k or ('[' .. ser(k) .. ']')
    out[#out + 1] = ni .. kk .. ' = ' .. ser(v[k], ni) .. ','
  end
  out[#out + 1] = ind .. '}'
  return table.concat(out, '\n')
end
local function write(path, header, value)
  local f = assert(io.open(path, 'w'))
  f:write(header, 'return ', ser(value), '\n')
  f:close()
end

-- ---- clipping on the 8 px art grid ---------------------------------------
-- A vertex is { x, y, z, u, v } with (u, v) in the art WINDOW's pixels.
local function lerp(a, b, t)
  local r = {}
  for i = 1, 5 do r[i] = a[i] + (b[i] - a[i]) * t end
  return r
end
-- split a convex polygon by the line (axis = 4 for u, 5 for v) == c
local function split(poly, axis, c)
  local lo, hi = {}, {}
  for i = 1, #poly do
    local a, b = poly[i], poly[i % #poly + 1]
    local da, db = a[axis] - c, b[axis] - c
    if da <= 0 then lo[#lo + 1] = a end
    if da >= 0 then hi[#hi + 1] = a end
    if (da < 0 and db > 0) or (da > 0 and db < 0) then
      local p = lerp(a, b, da / (da - db))
      p[axis] = c
      lo[#lo + 1] = p; hi[#hi + 1] = p
    end
  end
  return lo, hi
end
local function area3(a, b, c)
  local ux, uy, uz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
  local vx, vy, vz = c[1] - a[1], c[2] - a[2], c[3] - a[3]
  local nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
  return math.sqrt(nx * nx + ny * ny + nz * nz) / 2
end

local function newModel(name, fw, fh, window)
  local W, H = #window[1] * 16, #window * 16
  local m = { version = 1, name = name, footprint = { w = fw, h = fh }, tris = {} }
  -- add one triangle (three {x,y,z,u,v}), clipped and converted to texels
  function m.add(a, b, c)
    local polys = { { a, b, c } }
    local function cut(axis, lines)
      for _, cl in ipairs(lines) do
        local nxt = {}
        for _, p in ipairs(polys) do
          local lo, hi = split(p, axis, cl)
          if #lo >= 3 then nxt[#nxt + 1] = lo end
          if #hi >= 3 then nxt[#nxt + 1] = hi end
        end
        polys = nxt
      end
    end
    local ul, vl = {}, {}
    for c8 = 8, W - 8, 8 do ul[#ul + 1] = c8 end
    for c8 = 8, H - 8, 8 do vl[#vl + 1] = c8 end
    cut(4, ul); cut(5, vl)
    for _, p in ipairs(polys) do
      local cu, cv = 0, 0
      for _, q in ipairs(p) do cu, cv = cu + q[4], cv + q[5] end
      cu, cv = cu / #p, cv / #p
      local ta = math.min(W / 8 - 1, math.max(0, math.floor(cu / 8)))
      local tb = math.min(H / 8 - 1, math.max(0, math.floor(cv / 8)))
      local mcol, mrow = math.floor(ta / 2), math.floor(tb / 2)
      local mt = window[mrow + 1][mcol + 1]
      local function tex(q)
        local px = math.min(16, math.max(0, q[4] - mcol * 16))
        local py = math.min(16, math.max(0, q[5] - mrow * 16))
        -- snap into this tile's closed range (float noise at a cut line)
        px = math.min((ta % 2) * 8 + 8, math.max((ta % 2) * 8, px))
        py = math.min((tb % 2) * 8 + 8, math.max((tb % 2) * 8, py))
        return { q[1], q[2], q[3], mt, px, py }
      end
      for i = 2, #p - 1 do
        if area3(p[1], p[i], p[i + 1]) > 1e-4 then
          m.tris[#m.tris + 1] = { tex(p[1]), tex(p[i]), tex(p[i + 1]) }
        end
      end
    end
  end
  return m
end

-- A LATHE round the plan centre (cx, cz): `prof` is { {y, r}, ... } bottom to
-- top, `seg` segments, `vOf(y)` the art row for a height, `uOf(x)` the art
-- column for a world x.  Bottom cap when the first radius is > 0 (its texel
-- row `capV`); a final radius of 0 closes the top in a point.
local function lathe(m, cx, cz, prof, seg, uOf, vOf, capV)
  local ring = {}
  for i, pr in ipairs(prof) do
    ring[i] = {}
    for k = 0, seg - 1 do
      local th = (k + 0.5) / seg * 2 * math.pi
      local x, z = cx + pr[2] * math.cos(th), cz + pr[2] * math.sin(th)
      ring[i][k] = { x, pr[1], z, uOf(x), vOf(pr[1]) }
    end
  end
  for i = 1, #prof - 1 do
    for k = 0, seg - 1 do
      local k2 = (k + 1) % seg
      local a, b = ring[i][k], ring[i][k2]
      local c, d = ring[i + 1][k2], ring[i + 1][k]
      if prof[i + 1][2] > 0 then
        m.add(a, b, c); m.add(a, c, d)
      else
        m.add(a, b, c)
      end
    end
  end
  if prof[1][2] > 0 and capV then
    local y = prof[1][1]
    local mid = { cx, y, cz, uOf(cx), capV }
    for k = 0, seg - 1 do
      local a, b = ring[1][k], ring[1][(k + 1) % seg]
      m.add(mid, { b[1], b[2], b[3], b[4], capV }, { a[1], a[2], a[3], a[4], capV })
    end
  end
end

-- ---- the placeholders --------------------------------------------------------
-- TREE: art window 19/20 over 27/28 over 35/36 (the open-ground tree, 32x48).
-- Measured off the art: crown tip at row 2, widest (full 32 px) rows 23..25,
-- crown base row 39; trunk rows 40..42 in columns 13..18.  Rows above 4 are
-- mostly the tip's outline and the sky behind it, so the top never reads them.  The model stands
-- on its 2x2 footprint (the tree's MIDDLE and BOTTOM rows; its top row is the
-- crown's reach, not its ground), crown 1:1 in height (art row = 46 - y).
local function tree(window)
  local m = newModel('adventure red tree (placeholder)', 2, 2, window or { { 19, 20 }, { 27, 28 }, { 35, 36 } })
  -- pulled in from the silhouette: the art's own outline (navy, 1-2 px) would
  -- otherwise stretch over the side faces as dark stripes
  local uOf = function(x) return math.min(32, math.max(0, 16 + (x - 16) * 0.82)) end
  lathe(m, 16, 16, { { 0, 3 }, { 6, 3 } }, 8, uOf, function(y) return 42.9 - y * (2.8 / 6) end)
  lathe(m, 16, 16, { { 5, 9 }, { 12, 14.8 }, { 19, 15.6 }, { 28, 12 }, { 38, 5.6 }, { 46, 0 } },
        8, uOf, function(y) return math.min(39.9, math.max(3.2, 45.4 - y * 0.93)) end, 39.5)
  return m
end
-- BUSH: art window 18 over 26 (16x32).  Crown rows 0..23 (full width rows
-- 10..18), stump rows 24..29 in columns 5..10.  1x1 footprint.  Rows 0..2 are
-- the outline, which the cap would wear as a dark disc: the top reads row 3 down.
local function bush()
  local m = newModel('adventure red bush (placeholder)', 1, 1, { { 18 }, { 26 } })
  local uOf = function(x) return math.min(16, math.max(0, 8 + (x - 8) * 0.8)) end
  lathe(m, 8, 8, { { 0, 2.5 }, { 6, 2.5 } }, 6, uOf, function(y) return 29.9 - y * (5.8 / 6) end)
  lathe(m, 8, 8, { { 6, 4 }, { 9, 6.5 }, { 14, 7.5 }, { 22, 7.5 }, { 27, 5.5 }, { 30, 1.5 }, { 30.5, 0 } },
        8, uOf, function(y) return math.min(23.9, math.max(3.5, 30 - y)) end, 23.5)
  return m
end

-- GREENROOF: Viridian's green flat-roof buildings (primary 02D4A94 + secondary 02D4AC4): a 4 x 4 block of
-- metatiles, the roof (green, with its orange rooftop box) in PLAN view over rows 704..707 / 712..715, then the
-- facade rows 720..723 and 728 71 730 731 (window, door).  Art window: those 4 rows, 64 x 64 px; the roof is
-- art rows 0..39 (the grey of the wall begins at 39) and the facade rows 39..64.  The model stands the roof
-- as a flat top over the art's own depth (stretched to the wall plane) and the facade as the front wall 2 px
-- into the door row, as the Pallet house does, so the door cell stays walkable in front of it.
local function flatroof(name, window, VR, o)
  o = o or {}
  local m = newModel(name, o.fw or 4, o.fh or 4, window)
  local H, ZW, W = o.H or 28, o.ZW or 50, o.W or 64
  local function V(x, y, z, u, v) return { x, y, z, u, v } end
  -- roof, facing up
  if o.roofCrop then
    -- THE ART'S BACK BAND IS NOT ROOF: the top rows of the window carry what the GBA draws BEHIND the building (the tree that
    -- peeks over its back, the rooftop sign, the ground in the octagon's cut corners).  Painted flat on the roof plan they
    -- read as a dark card and a green slab cutting the building's back.  The band wears one clean roof row instead, stretched
    -- back over the same depth (the roof's stripes run front to back, so they simply carry on to the back edge).
    local zc = ZW * o.roofCrop / VR
    local A, B, C, D = V(0, H, 0, 0, o.roofCrop), V(W, H, 0, W, o.roofCrop), V(W, H, zc, W, o.roofCrop), V(0, H, zc, 0, o.roofCrop)
    m.add(A, D, C); m.add(A, C, B)
    A, B, C, D = V(0, H, zc, 0, o.roofCrop), V(W, H, zc, W, o.roofCrop), V(W, H, ZW, W, VR), V(0, H, ZW, 0, VR)
    m.add(A, D, C); m.add(A, C, B)
  else
    local A, B, C, D = V(0, H, 0, 0, 0), V(W, H, 0, W, 0), V(W, H, ZW, W, VR), V(0, H, ZW, 0, VR)
    m.add(A, D, C); m.add(A, C, B)
  end
  -- front wall (south), the facade art
  local AH = o.AH or 64   -- the art's height
  local function fv(y) return AH - (y / H) * (AH - VR) end
  local P1, P2, P3, P4 = V(W, 0, ZW, W, fv(0)), V(W, H, ZW, W, fv(H)), V(0, H, ZW, 0, fv(H)), V(0, 0, ZW, 0, fv(0))
  m.add(P1, P2, P3); m.add(P1, P3, P4)
  -- the two sides wear the roof's edge column (vertical green stripes), the back is never seen
  local function sv(y) return (o.svTop or 36) - (y / H) * (o.svSpan or 26) end
  local E1, E2, E3, E4 = V(W, 0, 0, W - 1, sv(0)), V(W, H, 0, W - 1, sv(H)), V(W, H, ZW, W - 1, sv(H)), V(W, 0, ZW, W - 1, sv(0))
  m.add(E1, E2, E3); m.add(E1, E3, E4)
  local F1, F2, F3, F4 = V(0, 0, 0, 1, sv(0)), V(0, H, 0, 1, sv(H)), V(0, H, ZW, 1, sv(H)), V(0, 0, ZW, 1, sv(0))
  m.add(F1, F3, F2); m.add(F1, F4, F3)
  -- the back wears the same column, 8 px at a time (the free camera goes round it)
  local n = math.floor(W / 8)
  for i = 0, n - 1 do local a, b = i * W / n, (i + 1) * W / n
    local p, q, r, t = V(a, 0, 0, 1, sv(0)), V(b, 0, 0, 1.6, sv(0)), V(b, H, 0, 1.6, sv(H)), V(a, H, 0, 1, sv(H))
    m.add(p, r, q); m.add(p, t, r) end
  return m
end
local function greenroof()
  return flatroof('adventure red green-roof building',
                  { { 704, 705, 706, 707 }, { 712, 713, 714, 715 }, { 720, 721, 722, 723 }, { 728, 71, 730, 731 } }, 39)
end
-- GYMHALL: the Viridian Gym building (Gym grounds MAP_G05_N06, pair 02D4A94 + 02D4AC4): the 7 x 5 block 436.. / 479 --
-- an octagonal roof in plan view (art rows 0..48, its top row carries the rooftop bush and sign) over the grey and blue
-- facade band with the door (rows 48..80).  Same box as the flat-roof buildings: roof stretched over the plan, facade as
-- the front wall 2 px into the door row.
-- the same house in the second outdoor primary: four wide or six, with a door (214) or a plain wall there (832)
local function greenroof2(wide, door)
  local w = wide and { { 704, 705, 706, 706, 706, 707 }, { 712, 713, 714, 714, 714, 715 }, { 804, 721, 722, 722, 722, 806 }, { 812, door, 730, 729, 730, 814 } }
    or { { 704, 705, 706, 707 }, { 712, 713, 714, 715 }, { 804, 721, 722, 806 }, { 812, door, 730, 814 } }
  return flatroof('adventure red green-roof building 2', w, 39, { fw = #w[1], W = #w[1] * 16 })
end
-- (built further down, round, with its dome: gymDome)
-- MARTROOF: the Poke Mart (primary tiles 156 143 138 151 / 139..142 / 147..150 / 155 8 157 158): a blue roof in
-- plan view over rows 0..38 of the art, the grey facade and glass door below it -- the same box as the green roofs
local function martroof()
  return flatroof('adventure red mart',
                  { { 156, 143, 138, 151 }, { 139, 140, 141, 142 }, { 147, 148, 149, 150 }, { 155, 8, 157, 158 } }, 38)
end

-- SHOWCASE: the Mart's glass display case, 3 rows of art (lid 670/671, glass front 678/679, base 686/687).
-- The 2D art is the cabinet seen from the front over three cells; laid as a LOW box (H 20: the original's cabinets are
-- tall, but a 32-high box showed a metre of plain grey lid and sides from the game's camera and the user asked for the
-- display cases lying down like the counter), 15 px deep on the
-- bottom row's cell and a half, its front wears the three art rows, its lid the grey top plate, its sides the
-- cabinet's edge column.  `cols` = 2 for the whole case, 1 for the left half that a map edge leaves alone.
local function showcase(cols)
  local window = { {}, {}, {} }
  local ids = { { 670, 671 }, { 678, 679 }, { 686, 687 } }
  for r = 1, 3 do for c = 1, cols do window[r][c] = ids[r][c] end end
  local m = newModel(cols == 2 and 'adventure red display case' or 'adventure red display case (left half)', cols, 3, window)
  local W, H, Z0, Z1 = cols * 16, 20, 31, 46
  local function V(x, y, z, u, v) return { x, y, z, u, v } end
  local function fv(y) return 47 - (y / H) * 44 end
  -- lid, facing up
  -- (the art's grey shelf bar, one tile at a time at a fixed texel so the lid is a flat grey)
  for c = 0, cols - 1 do
    local x0, x1 = c * 16, c * 16 + 16
    local u = cols == 2 and 16 or 11   -- the lid's white, off the outline
    local A, B, C, D = V(x0, H, Z0, u, 6), V(x1, H, Z0, u, 6), V(x1, H, Z1, u, 6.5), V(x0, H, Z1, u, 6.5)
    m.add(A, D, C); m.add(A, C, B)
  end
  -- front, facing south
  local P1, P2, P3, P4 = V(W, 0, Z1, W, fv(0)), V(W, H, Z1, W, fv(H)), V(0, H, Z1, 0, fv(H)), V(0, 0, Z1, 0, fv(0))
  m.add(P1, P2, P3); m.add(P1, P3, P4)
  -- the two sides wear the cabinet's edge column
  local ue = cols == 2 and W - 1 or 1   -- the left half has no right edge of its own: it wears the left one
  local E1, E2, E3, E4 = V(W, 0, Z0, ue, fv(0)), V(W, H, Z0, ue, fv(H)), V(W, H, Z1, ue, fv(H)), V(W, 0, Z1, ue, fv(0))
  m.add(E1, E2, E3); m.add(E1, E3, E4)
  local F1, F2, F3, F4 = V(0, 0, Z0, 1, fv(0)), V(0, H, Z0, 1, fv(H)), V(0, H, Z1, 1, fv(H)), V(0, 0, Z1, 1, fv(0))
  m.add(F1, F3, F2); m.add(F1, F4, F3)
  return m
end

-- MART COUNTERS (G05_N03, secondary 02D4BCC).  The 2D art draws a glass-topped counter LYING in the room: the glass top (art rows
-- zt0..zt1 of the window, a plan view with its green shine) then the yellow base's front (zt1..zb1).  It stands as a low box,
-- H high: the top plate wears the glass art flat, the front wears the base, the ends the black outline column.
local function counterbox(name, window, cols, rows, zt0, zt1, zb1, H)
  local m = newModel(name, cols, rows, window)
  local W = cols * 16
  local function V(x, y, z, u, v) return { x, y, z, u, v } end
  local X0, X1 = 1, W - 1
  -- top, facing up (v from zt0 at the back to zt1 at the front)
  local A, B, C, D = V(X0, H, zt0, X0, zt0), V(X1, H, zt0, X1, zt0), V(X1, H, zt1, X1, zt1), V(X0, H, zt1, X0, zt1)
  m.add(A, D, C); m.add(A, C, B)
  -- front: the base's art stretched over H
  local function fv(y) return zb1 - 0.5 - (y / H) * (zb1 - zt1 - 1) end
  local P1, P2, P3, P4 = V(X1, 0, zt1, X1, fv(0)), V(X1, H, zt1, X1, fv(H)), V(X0, H, zt1, X0, fv(H)), V(X0, 0, zt1, X0, fv(0))
  m.add(P1, P2, P3); m.add(P1, P3, P4)
  -- ends: the outline column
  local E1, E2, E3, E4 = V(X1, 0, zt0, X1 - 0.5, fv(0)), V(X1, H, zt0, X1 - 0.5, fv(H)), V(X1, H, zt1, X1 - 0.5, fv(H)), V(X1, 0, zt1, X1 - 0.5, fv(0))
  m.add(E1, E2, E3); m.add(E1, E3, E4)
  local F1, F2, F3, F4 = V(X0, 0, zt0, X0 + 0.5, fv(0)), V(X0, H, zt0, X0 + 0.5, fv(H)), V(X0, H, zt1, X0 + 0.5, fv(H)), V(X0, 0, zt1, X0 + 0.5, fv(0))
  m.add(F1, F3, F2); m.add(F1, F4, F3)
  return m
end
local function martcounter()
  return counterbox('adventure red mart counter', { { 699, 681, 682 }, { 688, 689, 690 } }, 3, 2, 9, 21, 27, 14)
end
local function martcase()
  return counterbox('adventure red mart low case', { { 680, 682 }, { 688, 690 } }, 2, 2, 8, 20, 27, 14)
end
-- the REGISTER END: the clerk's unit, 3 rows of art (register 669, blue body 677, grey foot 685), as a box
local function martregister()
  local m = newModel('adventure red mart register', 1, 3, { { 669 }, { 677 }, { 685 } })
  local function V(x, y, z, u, v) return { x, y, z, u, v } end
  local H, Z0, Z1 = 30, 22, 36
  local function fv(y) return 45 - (y / H) * 41 end
  local P1, P2, P3, P4 = V(15, 0, Z1, 15, fv(0)), V(15, H, Z1, 15, fv(H)), V(1, H, Z1, 1, fv(H)), V(1, 0, Z1, 1, fv(0))
  m.add(P1, P2, P3); m.add(P1, P3, P4)
  local E1, E2, E3, E4 = V(15, 0, Z0, 14, fv(0)), V(15, H, Z0, 14, fv(H)), V(15, H, Z1, 14, fv(H)), V(15, 0, Z1, 14, fv(0))
  m.add(E1, E2, E3); m.add(E1, E3, E4)
  local F1, F2, F3, F4 = V(1, 0, Z0, 2, fv(0)), V(1, H, Z0, 2, fv(H)), V(1, H, Z1, 2, fv(H)), V(1, 0, Z1, 2, fv(0))
  m.add(F1, F3, F2); m.add(F1, F4, F3)
  local A, B, C, D = V(1, H, Z0, 2, 22), V(15, H, Z0, 14, 22), V(15, H, Z1, 14, 23), V(1, H, Z1, 2, 23)
  m.add(A, D, C); m.add(A, C, B)
  return m
end

-- FOREST TREE (Viridian Forest, pair 02D4DC4): the forest's own tree is a fat round crown 3 tiles wide and 2 tall
-- (top row 643 640 644, base row 656 657 658; the top row's backdrop varies: 648..650, 651..653).  It stands as a
-- squat lathe of the same art by front projection, like the Phase 4 tree, on its 3 x 2 footprint.
local function foresttree()
  local m = newModel('adventure red forest tree', 3, 2, { { 643, 640, 644 }, { 656, 657, 658 } })
  -- the crown is 39 px wide in a 48 px span: stretch the art over a 30 px circle
  local uOf = function(x) return math.min(42, math.max(6, 24 + (x - 24) * 1.15)) end
  local vOf = function(y) return math.min(26, math.max(4, 31 - y * 0.8)) end
  lathe(m, 24, 16, { { 0, 9 }, { 5, 13 }, { 13, 15 }, { 21, 14.5 }, { 27, 12 }, { 31, 8 }, { 34, 3 }, { 35, 0 } }, 10, uOf, vOf, 5)
  return m
end

-- STATUES: three figures, each modelled as its own solid parts (body, head, ears, arms, feet, tail) on a plinth, all wearing
-- the statue's art by front projection.  Every room style has its own copy of the art, hence one model per style.
-- A rounded part: centre c, radii r; u and v of the art are held inside `box` {u0, u1, v0, v1} so no floor shows on it.
local function blob(m, c, r, box, vOf)
  local SEG, RINGS = 8, 5
  local function at(i, k)
    local p, t = (i / RINGS - 0.5) * math.pi, (k + 0.5) / SEG * 2 * math.pi
    local x, y, z = c[1] + r[1] * math.cos(p) * math.cos(t), c[2] + r[2] * math.sin(p), c[3] + r[3] * math.cos(p) * math.sin(t)
    return { x, y, z, math.min(box[2], math.max(box[1], x)), math.min(box[4], math.max(box[3], vOf(y))) }
  end
  for i = 0, RINGS - 1 do for k = 0, SEG - 1 do
    local a, b, d, e = at(i, k), at(i, k + 1), at(i + 1, k + 1), at(i + 1, k)
    if i > 0 then m.add(a, b, d) end
    if i < RINGS - 1 then m.add(a, d, e) end
  end end
end
-- the plinth: a box H high; its front is art rows v0..v1, its lid rows l0..l1, its sides the front's own frame
local function plinth(m, H, v0, v1, l0, l1)
  local function V(x, y, z, u, v) return { x, y, z, u, v } end
  local X0, X1, Z0, Z1 = 0.5, 15.5, 2, 15.5
  local function f(y) return v1 - (y / H) * (v1 - v0) end
  local function q(a, b, c, d) m.add(a, b, c); m.add(a, c, d) end
  q(V(X1, 0, Z1, X1, f(0)), V(X1, H, Z1, X1, f(H)), V(X0, H, Z1, X0, f(H)), V(X0, 0, Z1, X0, f(0)))
  q(V(X1, 0, Z0, 1.5, f(0)), V(X1, H, Z0, 1.5, f(H)), V(X1, H, Z1, 14.5, f(H)), V(X1, 0, Z1, 14.5, f(0)))
  q(V(X0, 0, Z1, 1.5, f(0)), V(X0, H, Z1, 1.5, f(H)), V(X0, H, Z0, 14.5, f(H)), V(X0, 0, Z0, 14.5, f(0)))
  q(V(X0, 0, Z0, 1.5, f(0)), V(X0, H, Z0, 1.5, f(H)), V(X1, H, Z0, 14.5, f(H)), V(X1, 0, Z0, 14.5, f(0)))
  q(V(X0, H, Z0, 2, l0), V(X0, H, Z1, 2, l1), V(X1, H, Z1, 14, l1), V(X1, H, Z0, 14, l0))
end
-- the sitting RHYDON of the gyms: ears at art row 13, eyes 20, paws 27, plinth from 29
local function rhydon(ids)
  local m = newModel('adventure red statue, rhydon', 1, 1, { { ids[1] }, { ids[2] }, { ids[3] } })
  local H = 15; plinth(m, H, 32, 47.5, 29.2, 31.4)
  local function v(y) return 28.2 - (y - H) * 0.86 end
  blob(m, { 8, H + 6, 8 }, { 6, 6.8, 5 }, { 1.5, 14.5, 19, 28 }, v)
  blob(m, { 8, H + 12, 9 }, { 4.6, 4.6, 4.4 }, { 3.6, 12.4, 14.5, 22 }, v)
  blob(m, { 8, H + 10.6, 13 }, { 2.4, 1.8, 2 }, { 5.6, 10.4, 17, 20.5 }, v)
  for _, d in ipairs({ -1, 1 }) do
    local function u(a, b) if d < 0 then return a, b end return 16 - b, 16 - a end
    local e0, e1 = u(3.4, 5.4); blob(m, { 8 + d * 3.8, H + 16.4, 8.2 }, { 1.4, 2.4, 1.2 }, { e0, e1, 14.4, 16.5 }, v)
    local a0, a1 = u(1.4, 4); blob(m, { 8 + d * 5.8, H + 6.8, 9.6 }, { 2, 4, 2.6 }, { a0, a1, 19, 25 }, v)
    local f0, f1 = u(2.6, 6); blob(m, { 8 + d * 3.8, H + 1.3, 12.4 }, { 2.4, 1.7, 2.6 }, { f0, f1, 26, 27.8 }, v)
  end
  blob(m, { 8, H + 2, 3.6 }, { 2.2, 2.2, 2.4 }, { 6, 10, 28.8, 29.2 }, v)
  return m
end
-- the BUST of Viridian's gym: shoulders, neck, a round head
local function bust(ids)
  local m = newModel('adventure red statue, bust', 1, 1, { { ids[1] }, { ids[2] }, { ids[3] } })
  local H = 15; plinth(m, H, 32, 47.5, 30.4, 31.6)
  local function v(y) return 29.5 - (y - H) end
  blob(m, { 8, H + 2.6, 8.4 }, { 7.2, 5, 4.4 }, { 2, 14, 23, 29.4 }, v)
  blob(m, { 8, H + 7, 8.4 }, { 3, 3.4, 2.8 }, { 5, 11, 20, 24 }, v)
  blob(m, { 8, H + 14.5, 8.8 }, { 5.4, 6.8, 5.2 }, { 3, 13, 10, 21.5 }, v)
  return m
end
-- the long-eared one of the ruined museum, two rows of art on a low plinth
local function eared(ids)
  local m = newModel('adventure red statue, eared', 1, 1, { { ids[1] }, { ids[2] } })
  local H = 7; plinth(m, H, 25.4, 31.5, 23.8, 24.8)
  local function v(y) return 23.4 - (y - H) * 0.95 end
  blob(m, { 8, H + 6, 8 }, { 4.8, 6.6, 4.4 }, { 3.6, 12.4, 12.5, 23 }, v)
  blob(m, { 8, H + 15, 9 }, { 5, 5, 4.6 }, { 3.6, 12.4, 4, 12 }, v)
  for _, d in ipairs({ -1, 1 }) do
    local function u(a, b) if d < 0 then return a, b end return 16 - b, 16 - a end
    local e0, e1 = u(3, 4.6); blob(m, { 8 + d * 4, H + 20.4, 8.4 }, { 1.4, 3.6, 1.2 }, { e0, e1, 1, 4 }, v)
    local a0, a1 = u(2.4, 5); blob(m, { 8 + d * 4.8, H + 7, 9.8 }, { 1.7, 3.6, 2.2 }, { a0, a1, 13, 19 }, v)
    local f0, f1 = u(3.4, 6.4); blob(m, { 8 + d * 3.2, H + 1.4, 11.8 }, { 2, 1.6, 2.8 }, { f0, f1, 20, 22.6 }, v)
  end
  blob(m, { 8, H + 2, 3.8 }, { 1.6, 1.8, 2 }, { 6, 10, 20, 22 }, v)
  return m
end

-- ==== THE SECOND OUTDOOR PRIMARY (08C7BF4) ================================================================
local function V(x, y, z, u, v) return { x, y, z, u, v } end
local function quad(m, a, b, c, d) m.add(a, b, c); m.add(a, c, d) end
local function both(m, a, b, c) m.add(a, b, c); m.add(a, c, b) end   -- thin leaves are seen from both sides
-- CONIFER (112 113 / 120 121 / 128 129): a fir in four skirts of branches, each flaring out over the one below, on a short trunk
local function conifer(window, vmax, trunkV)
  local m = newModel('adventure red conifer', 2, 2, window or { { 112, 113 }, { 120, 121 }, { 128, 129 } })
  vmax = vmax or 38
  local uOf = function(x) return math.min(28, math.max(4, 16 + (x - 16) * 0.72)) end
  lathe(m, 16, 16, { { 0, 3 }, { 7, 2.6 } }, 7, function(x) return 16 + (x - 16) * 0.5 end, function(y) return (trunkV or 44) - y * 0.3 end)
  local function v(y) return math.min(vmax, math.max(5, 45 - y)) end
  for _, t in ipairs({ { 6, 15, 19, 8 }, { 15, 12.5, 27, 6.5 }, { 23.5, 10, 35, 4.5 }, { 31, 7, 46, 0 } }) do
    -- the skirt's rim turns under a little, so its lower edge reads as branches and not as a disc
    lathe(m, 16, 16, { { t[1] + 1.5, t[2] * 0.55 }, { t[1], t[2] }, { t[1] + (t[3] - t[1]) * 0.45, t[2] * 0.68 + t[4] * 0.2 }, { t[3], t[4] } }, 9, uOf, v, vmax - 1)
  end
  return m
end
-- the same tree full of fruit (Grapefruit Island: 649 / 651): round fruit in the drawing's own orange, all round the skirts
local function conifer_fruit()
  local m = conifer({ { 112, 113 }, { 120, 121 }, { 128, 129 }, { 649, 651 } })
  for _, f in ipairs({ { 12, 11.5, 0.5 }, { 12, 11.5, 1.75 }, { 11, 12, 3.1 }, { 12, 11.5, 4.4 }, { 11, 12, 5.6 },
                       { 21, 9.2, 1.1 }, { 21, 9.2, 2.5 }, { 20, 9.6, 3.8 }, { 21, 9.2, 5.1 }, { 29, 7, 0.6 }, { 29, 7, 2 }, { 29, 7, 4.1 } }) do
    local cx, cz, prof = 16 + f[2] * math.cos(f[3]), 16 + f[2] * math.sin(f[3]), {}
    for i = 0, 4 do local a = -math.pi / 2 + i / 4 * math.pi; prof[#prof + 1] = { f[1] + 2.5 * math.sin(a), (i == 0 or i == 4) and 0 or 2.5 * math.cos(a) } end
    lathe(m, cx, cz, prof, 6, function(x) return 10.5 + (x - cx) * 0.5 end, function(y) return 58.5 - (y - f[1]) * 0.6 end)
  end
  return m
end
-- CYPRESS (122 over 130): the slim one-cell tree, a tapering flame on a stump
local function cypress()
  local m = newModel('adventure red cypress', 1, 1, { { 122 }, { 130 } })
  local uOf = function(x) return math.min(13, math.max(3, 8 + (x - 8) * 0.7)) end
  lathe(m, 8, 8, { { 0, 2.8 }, { 5, 2.4 } }, 7, uOf, function(y) return 29.5 - y * 0.6 end)
  lathe(m, 8, 8, { { 4.5, 4 }, { 7, 6.4 }, { 13, 7.4 }, { 19, 6.6 }, { 25, 4.4 }, { 30, 1.8 }, { 32, 0 } }, 9, uOf,
        function(y) return math.min(22.5, math.max(3, 27 - y * 0.8)) end, 21)
  return m
end
-- PALM (365 366 / 363 364 / 314 322): a bent, tapering trunk and nine drooping fronds, each folded along its rib
local function palm()
  local m = newModel('adventure red palm', 2, 3, { { 365, 366 }, { 363, 364 }, { 314, 322 } })
  local bx, bz, tx, tz, H = 16, 38, 17.5, 35, 32
  local N, S = 5, 7
  local function ring(i)
    local t = i / N; local cx, cz, r = bx + (tx - bx) * t * t, bz + (tz - bz) * t, (i == 0 and 3.6 or 2.3 - 0.7 * t)
    local o = {}
    for k = 0, S - 1 do local a = k / S * 2 * math.pi; o[k] = V(cx + r * math.cos(a), H * t, cz + r * math.sin(a), 16 + 1.6 * math.cos(a), 38 - 16 * t) end
    return o
  end
  for i = 0, N - 1 do local a, b = ring(i), ring(i + 1); for k = 0, S - 1 do local q = (k + 1) % S; quad(m, a[k], a[q], b[q], b[k]) end end
  -- texels inside the drawn leaves: shaded near the heart, bright along the blade
  local SHADE = { { 15, 11 }, { 23, 11 }, { 7, 10 }, { 9, 15 }, { 7, 10 } }
  for f = 0, 8 do
    local a = (f + 0.35) / 9 * 2 * math.pi; local ca, sa = math.cos(a), math.sin(a)
    local R, up = 15 + (f % 3) * 1.2, 3.5 + (f % 2) * 2
    local prev
    for i = 0, 4 do
      local t = i / 4; local r = R * t
      local y = H + up * math.sin(t * math.pi * 0.62) * 1.5 - 13 * t * t * (0.75 + (f % 2) * 0.25)
      local w = ({ 0.8, 3.0, 3.6, 2.6, 0 })[i + 1]
      local uv = SHADE[i + 1]
      local x, z = tx + ca * r, tz + sa * r
      local cur = { V(x, y, z, uv[1], uv[2]), V(x - sa * w, y - w * 0.55, z + ca * w, uv[1] + 0.4, uv[2]), V(x + sa * w, y - w * 0.55, z - ca * w, uv[1], uv[2] + 0.4) }
      if prev then
        for s = 2, 3 do both(m, prev[1], prev[s], cur[s]); both(m, prev[1], cur[s], cur[1]) end
      end
      prev = cur
    end
  end
  -- coconuts
  for k = 0, 2 do local a = k * 2.1; lathe(m, tx + 2.4 * math.cos(a), tz + 2.4 * math.sin(a), { { H - 4, 0.6 }, { H - 2.6, 1.7 }, { H - 1, 0 } }, 5,
      function() return 13.5 end, function() return 18.5 end, 18.5) end
  return m
end
-- A NATURAL ROCK from a 2 x 2 drawing: a lathe whose radius wanders with the angle, the drawing worn by front projection
local function rock(name, window, prof, H, vb, foam)
  local m = newModel(name, 2, 2, window)
  local S, ring = 12, {}
  for i, pr in ipairs(prof) do
    ring[i] = {}
    for k = 0, S - 1 do
      local th = (k + 0.5) / S * 2 * math.pi
      local wob = 1 + 0.09 * math.sin(3 * th + i * 0.9) + 0.06 * math.sin(5 * th + 1.3 + i * 0.5)
      local r = pr[2] * wob
      local x, z = 16 + r * math.cos(th), 17 + r * 0.92 * math.sin(th)
      ring[i][k] = V(x, pr[1], z, math.min(26, math.max(5, 16 + (x - 16) * 0.72)), math.min(vb, math.max(3.5, vb - pr[1] / H * (vb - 3))))
    end
  end
  for i = 1, #prof - 1 do for k = 0, S - 1 do local q = (k + 1) % S
    if prof[i + 1][2] > 0 then quad(m, ring[i][k], ring[i][q], ring[i + 1][q], ring[i + 1][k]) else m.add(ring[i][k], ring[i][q], ring[i + 1][k]) end end end
  if foam then   -- the white water round its foot
    for k = 0, S - 1 do local q = (k + 1) % S
      local function out(v, g) return V(16 + (v[1] - 16) * g, 0.6, 17 + (v[3] - 17) * g, 29.5, 21) end
      local a, b = ring[1][k], ring[1][q]
      quad(m, out(a, 0.95), out(b, 0.95), out(b, 1.1), out(a, 1.1)); quad(m, out(a, 0.95), out(a, 1.1), out(b, 1.1), out(b, 0.95))
    end
  end
  return m
end
local function searock()
  return rock('adventure red sea rock', { { 486, 487 }, { 494, 495 } }, { { 0, 13.6 }, { 5, 13.8 }, { 11, 12.2 }, { 17, 9.8 }, { 22, 7 }, { 26, 3.6 }, { 27.5, 0 } }, 27.5, 27, true)
end
local function mound()
  return rock('adventure red rock mound', { { 32, 33 }, { 312, 313 } }, { { 0, 14.6 }, { 4, 14.2 }, { 10, 12 }, { 16, 9 }, { 21, 6 }, { 24.5, 3 }, { 26, 0 } }, 26, 26, false)
end
-- RUBBLE (767): four broken stones lying about one cell, faceted, the biggest a hand high
local function rubble()
  local m = newModel('adventure red rubble', 1, 1, { { 767 } })
  for n, s in ipairs({ { 5, 6, 4.2, 4.6 }, { 11.3, 5, 3.3, 3.4 }, { 10, 11, 4.4, 5 }, { 4, 12, 3, 2.8 } }) do
    local cx, cz, r, h = s[1], s[2], s[3], s[4]
    local function P(k, y, q)
      local a = (k + n * 0.37) / 6 * 2 * math.pi
      local w = 1 + 0.16 * math.sin(k * 2.1 + n)
      return cx + r * q * w * math.cos(a), y, cz + r * 0.9 * q * w * math.sin(a)
    end
    -- (each stone wears the middle of a stone in the drawing, light on top and dark at the foot)
    local function T(x, y, z, k) return V(x, y, z, 5.5 + (k % 3) * 0.7, 6.5 - y / h * 2.2) end
    for k = 0, 5 do
      local function at(kk, y, q) local x, yy, z = P(kk % 6, y, q); return T(x, yy, z, kk) end
      quad(m, at(k + 1, 0, 1), at(k, 0, 1), at(k, h * 0.55, 0.92), at(k + 1, h * 0.55, 0.92))
      quad(m, at(k + 1, h * 0.55, 0.92), at(k, h * 0.55, 0.92), at(k, h, 0.45), at(k + 1, h, 0.45))
      both(m, at(k, h, 0.45), at(k + 1, h, 0.45), T(cx, h + 0.2, cz, k))
    end
  end
  return m
end
-- HOUSE 2 (299.. / 331 214 333 334), the later towns' house, 83 of them: timber walls, a steep gabled roof whose front end is clipped
-- into a small hip, eaves standing out over the walls. The drawing is the roof from above (rows 10..58) over the front (52..80).
local function house2()
  local m = newModel('adventure red steep-roofed house', 4, 5, { { 299, 300, 301, 302 }, { 307, 308, 309, 310 }, { 315, 316, 317, 318 }, { 323, 324, 325, 326 }, { 331, 214, 333, 334 } })
  local ZF, ZB, E, K, R = 66, 10, 21, 35, 47   -- wall planes; heights of the eaves, the hip's foot and the ridge
  -- front wall, then its gable up to the roof
  quad(m, V(61, 0, ZF, 61, 79.9), V(61, 24, ZF, 61, 61), V(3, 24, ZF, 3, 61), V(3, 0, ZF, 3, 79.9))
  quad(m, V(61, 24, ZF, 58, 61), V(42, K, ZF, 42, 56.5), V(22, K, ZF, 22, 56.5), V(3, 24, ZF, 6, 61))
  -- side walls: the plank wall beside the window, once per 16 px of depth; the back the same
  local function planks(x0, z0, x1, z1)
    local n = 4
    for i = 0, n - 1 do local a, b = i / n, (i + 1) / n
      local ax, az, cx, cz = x0 + (x1 - x0) * a, z0 + (z1 - z0) * a, x0 + (x1 - x0) * b, z0 + (z1 - z0) * b
      both(m, V(ax, 0, az, 47.5, 77), V(ax, 24, az, 47.5, 61), V(cx, 24, cz, 53.5, 61)); both(m, V(ax, 0, az, 47.5, 77), V(cx, 24, cz, 53.5, 61), V(cx, 0, cz, 53.5, 77))
    end
  end
  planks(61, ZB, 61, ZF); planks(3, ZB, 3, ZF); planks(3, ZB, 61, ZB)
  both(m, V(3, 24, ZB, 48, 66), V(61, 24, ZB, 53, 66), V(32, R - 2, ZB, 50, 62))
  -- roof: left and right slopes (three courses each so the shingles keep their rows), the front hip, a fascia under the eaves
  local z0, z1 = 5, 70
  local function vt(u) return 12 + math.abs(u - 32) * 0.24 end                   -- the drawing's upper and lower roof edges
  local function slope(sgn)
    local X = function(d) return 32 + sgn * d end
    local pts = { { 0, R, z1 - 15, 41 }, { 10, K + 2, z1 - 3, 50 }, { 32, E - 1, z1, 57 } }
    for i = 1, 2 do local a, b = pts[i], pts[i + 1]
      local function P(p, z, v) local u = X(math.min(p[1], 31.5)); return V(X(p[1]), p[2], z, math.min(63.5, math.max(0.5, u)), v) end
      local n = 3
      for j = 0, n - 1 do
        local f, g = j / n, (j + 1) / n
        local function at(p, t) return P(p, z0 + (p[3] - z0) * t, vt(X(p[1])) + (p[4] - vt(X(p[1]))) * t) end
        local A, B, C, D = at(a, f), at(b, f), at(b, g), at(a, g)
        both(m, A, B, C); both(m, A, C, D)
      end
    end
  end
  slope(1); slope(-1)
  both(m, V(32, R, z1 - 15, 32, 42), V(42, K + 2, z1 - 3, 42, 51), V(22, K + 2, z1 - 3, 22, 51))
  for _, q in ipairs({ { 0, E - 1, z1, 22, K + 2, z1 - 3 }, { 22, K + 2, z1 - 3, 42, K + 2, z1 - 3 }, { 42, K + 2, z1 - 3, 64, E - 1, z1 } }) do
    local function F(x, y, z, v) return V(x, y, z, 32, v) end
    local a, b, c, d = F(q[1], q[2], q[3], 52), F(q[4], q[5], q[6], 52), F(q[4], q[5] - 2.5, q[6], 53), F(q[1], q[2] - 2.5, q[3], 53)
    both(m, a, b, c); both(m, a, c, d)
  end
  return m
end

-- ==== CAVES, WOODS, ROOMS ======================================================================
-- a closed box: top art u0..u1 x v0..v1, the sides one art row band s0..s1 (bottom..top) over the same columns
local function box(m, x0, x1, y0, y1, z0, z1, t, sd)
  quad(m, V(x0, y1, z0, t[1], t[3]), V(x0, y1, z1, t[1], t[4]), V(x1, y1, z1, t[2], t[4]), V(x1, y1, z0, t[2], t[3]))
  local function side(ax, az, bx, bz)
    both(m, V(ax, y0, az, sd[1], sd[4]), V(bx, y0, bz, sd[2], sd[4]), V(bx, y1, bz, sd[2], sd[3]))
    both(m, V(ax, y0, az, sd[1], sd[4]), V(bx, y1, bz, sd[2], sd[3]), V(ax, y1, az, sd[1], sd[3]))
  end
  side(x0, z1, x1, z1); side(x1, z1, x1, z0); side(x1, z0, x0, z0); side(x0, z0, x0, z1)
end
-- SAFFRON'S BLUE RAILING: an arch of tube with a bar across it, on a kerb stone, its front laid on 1:1 from the drawing (685); `cx`, z0, z1:
-- the row of the same arches seen end-on along the cell's side
local function railing(arch, cx, z0, z1)
  -- each face once, turned up or to the front (a town has a hundred of these)
  local function both(m, a, b, c)
    local ux, uy, uz, vx, vy, vz = b[1] - a[1], b[2] - a[2], b[3] - a[3], c[1] - a[1], c[2] - a[2], c[3] - a[3]
    local ny, nz = uz * vx - ux * vz, ux * vy - uy * vx
    if ny < -0.01 or (math.abs(ny) <= 0.01 and nz < 0) then m.add(a, c, b) else m.add(a, b, c) end
  end
  local function box(m, x0, x1, y0, y1, z0, z1, t, sd)
    local function side(ax, az, bx, bz)
      both(m, V(ax, y0, az, sd[1], sd[4]), V(bx, y0, bz, sd[2], sd[4]), V(bx, y1, bz, sd[2], sd[3]))
      both(m, V(ax, y0, az, sd[1], sd[4]), V(bx, y1, bz, sd[2], sd[3]), V(ax, y1, az, sd[1], sd[3]))
    end
    both(m, V(x0, y1, z0, t[1], t[3]), V(x0, y1, z1, t[1], t[4]), V(x1, y1, z1, t[2], t[4])); both(m, V(x0, y1, z0, t[1], t[3]), V(x1, y1, z1, t[2], t[4]), V(x1, y1, z0, t[2], t[3]))
    side(x0, z1, x1, z1); side(x1, z1, x1, z0); side(x1, z0, x0, z0); side(x0, z0, x0, z1)
  end
  return function()
    local m = newModel('adventure red railing', 1, 1, { { 685 } })
    local BLUE, DARK = { 6.3, 9.7, 3.2, 3.8 }, { 6.3, 9.7, 7.2, 7.8 }
    if arch then
      local O = { { 0.1, 12.4 }, { 0.1, 5.2 }, { 1.2, 3 }, { 4, 1.1 }, { 12, 1.1 }, { 14.8, 3 }, { 15.9, 5.2 }, { 15.9, 12.4 } }
      local I = { { 3.9, 12.4 }, { 3.9, 7 }, { 4.6, 6 }, { 6, 4.95 }, { 10, 4.95 }, { 11.4, 6 }, { 12.1, 7 }, { 12.1, 12.4 } }
      local ZF, ZB = 13, 10.4
      local function P(p, z) return V(p[1], 13 - p[2], z, p[1], p[2]) end
      local function rim(p, q, c) local function R(a, z, u, v) return V(a[1], 13 - a[2], z, u, v) end
        both(m, R(p, ZF, c[1], c[3]), R(q, ZF, c[2], c[3]), R(q, ZB, c[2], c[4])); both(m, R(p, ZF, c[1], c[3]), R(q, ZB, c[2], c[4]), R(p, ZB, c[1], c[4])) end
      for i = 1, #O - 1 do
        for _, z in ipairs({ ZF, ZB }) do both(m, P(O[i], z), P(O[i + 1], z), P(I[i + 1], z)); both(m, P(O[i], z), P(I[i + 1], z), P(I[i], z)) end
        rim(O[i], O[i + 1], BLUE); rim(I[i], I[i + 1], DARK)
      end
      box(m, 3.9, 12.1, 3.1, 5.9, 11, 12.6, { 4.2, 11.8, 8.2, 8.8 }, { 4.1, 11.9, 7.1, 9.9 })
      box(m, 0.4, 15.6, 0, 1, 9, 15.4, { 4.5, 11.5, 13.9, 14.9 }, { 4.5, 11.5, 14.1, 14.9 })
    end
    if cx then
      local side = { 6.3, 9.7, 1.1, 4.9 }
      box(m, cx - 1.6, cx + 1.6, 9.2, 11.9, z0, z1, BLUE, side); box(m, cx - 0.9, cx + 0.9, 4.2, 6, z0, z1, { 6.3, 9.7, 8.2, 8.8 }, { 6.3, 9.7, 7.1, 9.9 })
      for _, z in ipairs({ 2, 10 }) do if z >= z0 and z <= z1 then box(m, cx - 1.3, cx + 1.3, 0, 9.4, z, z + 2.6, BLUE, { 0.1, 3.9, 8.1, 11.9 }) end end
      if z1 == 14 then box(m, cx - 1.3, cx + 1.3, 0, 9.4, 11.4, 14, BLUE, { 0.1, 3.9, 8.1, 11.9 }) end
    end
    return m
  end
end
-- PRISON BARS (880 over 888): two posts a cell and two cross rails, standing where the drawing's feet are; `side`: the same seen end-on, along
-- z0..z1 of the cell at x = `side` (`ids`: the drawing it takes its steel from, `r`: the row of it that is the long part of the posts)
local function jailbars(ids, r, front, side, z0, z1)
  return function()
    local m = newModel('adventure red prison bars', 1, #ids, ids)
    local TOP, POST, RAIL = { 3.1, 4.9, r + 2, r + 3 }, { 2.1, 5.9, r + 1, r + 7 }, { 2.1, 2.9, r + 1, r + 7 }
    if front then
      for _, x in ipairs({ 2.2, 10.2 }) do box(m, x, x + 3.6, 0, 22, 26.4, 29.6, TOP, POST) end
      for _, y in ipairs({ 5, 16.5 }) do box(m, 0, 16, y, y + 2.4, 27.2, 28.8, RAIL, RAIL) end
    end
    if side then
      for z = z0 + 1.4, z1 - 3, 8 do box(m, side - 1.7, side + 1.7, 0, 22, z, z + 3.6, TOP, POST) end
      for _, y in ipairs({ 5, 16.5 }) do box(m, side - 0.8, side + 0.8, y, y + 2.4, z0, z1, RAIL, RAIL) end
    end
    return m
  end
end
-- A BIG TABLE, one cell of it: the top lies on an apron, legs under the corners. `f` names its open edges (L R T B); a cell with B in it has the
-- table's front edge drawn in rows 7..9 and its feet below
local function tablecell(id, f)
  local L, R, T, B = f:find('L'), f:find('R'), f:find('T'), f:find('B')
  return function()
    local m = newModel('adventure red table cell', 1, 1, { { id } })
    local H, z1 = 10, B and 7 or 16
    quad(m, V(0, H, 0, 0.1, 0.1), V(0, H, z1, 0.1, z1 - 0.1), V(16, H, z1, 15.9, z1 - 0.1), V(16, H, 0, 15.9, 0.1))
    local function apron(ax, az, bx, bz, u0, u1, v0, v1)
      both(m, V(ax, H - 4, az, u0, v1), V(bx, H - 4, bz, u1, v1), V(bx, H, bz, u1, v0)); both(m, V(ax, H - 4, az, u0, v1), V(bx, H, bz, u1, v0), V(ax, H, az, u0, v0))
    end
    if B then apron(0, 7, 16, 7, 0.1, 15.9, 7.1, 9.9) end
    if T then apron(16, 0, 0, 0, 4.1, 11.9, 1.1, 2.9) end
    if L then apron(0, 0, 0, z1, 1.1, 3.9, 3.1, 6.5) end
    if R then apron(16, z1, 16, 0, 12.1, 14.9, 3.1, 6.5) end
    local function leg(x, z, s) box(m, x, x + 3, 0, H, z, z + 3, s, s) end
    if L and B then leg(0.6, 3.6, { 2.2, 4.8, 11.1, 13.8 }) end
    if R and B then leg(12.4, 3.6, { 11.2, 13.8, 11.1, 13.8 }) end
    if L and T then leg(0.6, 0.4, { 1.1, 3.9, 1.1, 2.9 }) end
    if R and T then leg(12.4, 0.4, { 12.1, 14.9, 1.1, 2.9 }) end
    return m
  end
end
-- the laboratory's long yellow desk against the wall: its top fills one cell, its front edge is drawn in the first rows of the floor below
local function deskcell(top, foot, l, r)
  return function()
    local m = newModel('adventure red desk cell', 1, 1, { { top }, { foot } })
    quad(m, V(0, 11, 0, 0.1, 0.1), V(0, 11, 17, 0.1, 16.4), V(16, 11, 17, 15.9, 16.4), V(16, 11, 0, 15.9, 0.1))
    quad(m, V(0, 6, 17, 0.1, 19.4), V(16, 6, 17, 15.9, 19.4), V(16, 11, 17, 15.9, 16.6), V(0, 11, 17, 0.1, 16.6))
    for _, q in ipairs({ l and 1 or false, r and 12 or false }) do if q then box(m, q, q + 3, 0, 11, 13, 16, { q + .1, q + 2.9, 16.6, 19.4 }, { q + .1, q + 2.9, 16.6, 19.4 }) end end
    for _, q in ipairs({ l and 0 or false, r and 16 or false }) do if q then
      both(m, V(q, 6, 0, 1.1, 17.1), V(q, 6, 17, 4.9, 17.1), V(q, 11, 17, 4.9, 18.9)); both(m, V(q, 6, 0, 1.1, 17.1), V(q, 11, 17, 4.9, 18.9), V(q, 11, 0, 1.1, 18.9)) end end
    return m
  end
end
-- THE LINER'S DECK, one drawing 24 cells wide (rows 4..20 of its two maps): the hull stands D over the sea, a rail round the deck, the crates, and
-- the upper deck with its pool.  x, z: the drawing's own pixels (z from its row 4); what is drawn S high stands S px further down the page.
local SHIP = { { 113, 113, 113, 113, 113, 113, 113, 113, 113, 113, 113, 113, 113, 113, 113, 113, 113, 787, 788, 788, 788, 788, 788, 788 }, { 113, 113, 113, 113, 113, 113, 113, 755, 808, 809, 808, 809, 757, 757, 757, 757, 786, 785, 789, 792, 792, 792, 792, 792 }, { 113, 113, 113, 113, 750, 751, 753, 754, 802, 803, 810, 811, 812, 813, 756, 795, 784, 782, 791, 794, 794, 794, 794, 794 }, { 113, 113, 745, 746, 748, 749, 752, 718, 802, 803, 814, 814, 810, 811, 814, 783, 781, 782, 791, 113, 113, 113, 113, 113 }, { 113, 742, 744, 743, 747, 718, 718, 718, 810, 811, 814, 718, 814, 814, 814, 797, 781, 782, 791, 113, 113, 113, 113, 113 }, { 113, 741, 718, 718, 718, 718, 718, 718, 814, 814, 814, 718, 718, 718, 718, 798, 781, 782, 791, 113, 113, 113, 113, 113 }, { 409, 739, 718, 718, 718, 718, 718, 718, 718, 718, 718, 718, 718, 718, 718, 799, 781, 782, 790, 793, 793, 793, 793, 793 }, { 408, 738, 737, 735, 718, 718, 718, 718, 718, 718, 718, 718, 718, 718, 718, 796, 778, 780, 779, 779, 779, 779, 779, 779 }, { 408, 769, 736, 734, 732, 733, 718, 718, 718, 804, 805, 718, 718, 804, 805, 775, 774, 776, 801, 801, 801, 801, 801, 801 }, { 408, 408, 768, 767, 731, 730, 729, 718, 718, 802, 803, 815, 805, 802, 803, 770, 772, 773, 773, 773, 773, 773, 773, 773 }, { 408, 408, 724, 766, 765, 763, 728, 726, 727, 806, 807, 806, 807, 806, 807, 800, 800, 800, 800, 800, 800, 800, 800, 800 }, { 408, 408, 408, 725, 764, 762, 761, 759, 723, 723, 723, 723, 723, 723, 723, 723, 723, 723, 723, 723, 723, 723, 723, 723 }, { 408, 408, 408, 724, 722, 722, 760, 758, 719, 719, 719, 719, 719, 719, 719, 719, 719, 719, 719, 719, 719, 719, 719, 719 }, { 417, 408, 408, 408, 725, 722, 722, 722, 723, 723, 723, 723, 723, 723, 723, 723, 723, 723, 723, 723, 723, 723, 723, 723 }, { 113, 408, 408, 408, 724, 722, 722, 722, 723, 801, 723, 801, 723, 801, 723, 801, 723, 801, 723, 801, 723, 801, 723, 801 }, { 113, 417, 408, 408, 408, 725, 722, 722, 723, 723, 723, 723, 723, 723, 723, 723, 723, 723, 723, 723, 723, 723, 723, 723 }, { 113, 113, 417, 408, 408, 724, 722, 722, 723, 723, 723, 723, 723, 723, 723, 723, 723, 723, 723, 723, 723, 723, 723, 723 } }
local function shipdeck(bare)
  local m = newModel('adventure red liner deck', 24, 17, SHIP)
  local D, S = 40, 36
  local function P(x, y, z, u, v) return V(x, y, z - 64, u, v - 64) end
  local function four(a, b, c, d) both(m, a, b, c); both(m, a, c, d) end
  local OUT = { { 128, 236 }, { 17, 177 }, { 17, 138 }, { 128, 91 }, { 383.9, 91 } }     -- the hull's edge, from the bow's near corner round
  local IN = { { 128, 231 }, { 25, 174 }, { 25, 142 }, { 128, 98 }, { 383.9, 98 } }
  -- the deck's planks: a clean stretch of them, repeated
  local function planks(x0, x1, z0, z1, za, zb)     -- a strip x0..x1 whose far edge runs z0 -> z1 and near edge za -> zb
    local n = 5
    for i = 0, n - 1 do
      local f, g = i / n, (i + 1) / n
      local function at(x, zt, zn, q) return P(x, D, zt + (zn - zt) * q, 178 + (x - x0) / (x1 - x0) * 28, 146 + 40 * ((i % 1) + (q - f) * n * 0.98)) end
      local a, b, cc, d = at(x0, z0, za, f), at(x1, z1, zb, f), at(x1, z1, zb, g), at(x0, z0, za, g)
      m.add(a, d, cc); m.add(a, cc, b)
    end
  end
  for i = 0, 3 do
    local f, g = i / 4, (i + 1) / 4
    planks(25 + 103 * f, 25 + 103 * g, 142 - 44 * f, 142 - 44 * g, 174 + 57 * f, 174 + 57 * g)
  end
  for i = 0, 7 do planks(128 + i * 32, 159.95 + i * 32, 98, 98, 231, 231) end
  -- the hull's side (stripe and portholes laid on 1:1 along it) and the rail: its outer face goes on up, a flat top, an inner face
  local function side(p, q, u0)
    local len = math.sqrt((q[1] - p[1]) ^ 2 + (q[2] - p[2]) ^ 2); local n = math.ceil(len / 64)
    for i = 0, n - 1 do
      local f, g = i / n, (i + 1) / n
      local ax, az, bx, bz = p[1] + (q[1] - p[1]) * f, p[2] + (q[2] - p[2]) * f, p[1] + (q[1] - p[1]) * g, p[2] + (q[2] - p[2]) * g
      four(P(ax, 0, az, u0, 303), P(bx, 0, bz, u0 + len / n, 303), P(bx, D, bz, u0 + len / n, 243), P(ax, D, az, u0, 243))
      four(P(ax, D, az, u0, 239), P(bx, D, bz, u0 + len / n, 239), P(bx, D + 8, bz, u0 + len / n, 233), P(ax, D + 8, az, u0, 233))
    end
  end
  side({ 128, 236 }, { 383.9, 236 }, 128)
  for i = 1, 4 do side(OUT[i], OUT[i + 1], 128) end
  local function rail(p, q, r, s)
    four(P(p[1], D + 8, p[2], 200, 234), P(q[1], D + 8, q[2], 215, 234), P(s[1], D + 8, s[2], 215, 238), P(r[1], D + 8, r[2], 200, 238))
    four(P(r[1], D, r[2], 200, 246), P(s[1], D, s[2], 215, 246), P(s[1], D + 8, s[2], 215, 242), P(r[1], D + 8, r[2], 200, 242))
  end
  for i = 1, 4 do rail(OUT[i], OUT[i + 1], IN[i], IN[i + 1]) end
  rail({ 128, 236 }, { 383.9, 236 }, { 128, 231 }, { 383.9, 231 })
  -- crates: { x, z of the near edge, how many deep }, 14 high
  local function crate(x, z, n)
    for i = 0, n - 1 do
      local z1, z0 = z - i * 16, z - i * 16 - 15.6
      four(P(x, D + 15, z0, 160.5, 84.2), P(x, D + 15, z1, 160.5, 99.4), P(x + 31.6, D + 15, z1, 191.5, 99.4), P(x + 31.6, D + 15, z0, 191.5, 84.2))
      local function face(ax, az, bx, bz, u0, u1) four(P(ax, D, az, u0, 111.8), P(bx, D, bz, u1, 111.8), P(bx, D + 15, bz, u1, 100.2), P(ax, D + 15, az, u0, 100.2)) end
      face(x, z1, x + 31.6, z1, 160.5, 191.5); face(x + 31.6, z0, x, z0, 160.5, 191.5); face(x, z0, x, z1, 160.5, 176); face(x + 31.6, z1, x + 31.6, z0, 160.5, 176)
    end
  end
  if not bare then
  crate(128, 144, 3); crate(160, 113, 1); crate(192, 128, 1); crate(144, 231, 2); crate(176, 231, 1); crate(208, 231, 2)
  end
  -- the upper deck: its roof with the pool let into it, the front with its row of portholes, the long slope towards the bow
  local T, zb, zf = D + S, 72 + S, 184 + S
  local function roof(x0, x1, v0, v1) four(P(x0, T, v0 + S, x0, v0), P(x0, T, v1 + S, x0, v1), P(x1, T, v1 + S, x1, v1), P(x1, T, v0 + S, x1, v0)) end
  roof(280, 383.9, 73, 87.5); roof(280, 296, 87.5, 168.5); roof(280, 383.9, 168.5, 184)
  local W0 = T - 6
  four(P(296, W0, 87.5 + S, 304, 104), P(296, W0, 168.5 + S, 304, 167), P(383.9, W0, 168.5 + S, 383.9, 167), P(383.9, W0, 87.5 + S, 383.9, 104))
  local function lip(ax, az, bx, bz) four(P(ax, W0, az, 300, 95), P(bx, W0, bz, 320, 95), P(bx, T, bz, 320, 89), P(ax, T, az, 300, 89)) end
  lip(296, 87.5 + S, 383.9, 87.5 + S); lip(296, 168.5 + S, 296, 87.5 + S); lip(383.9, 168.5 + S, 296, 168.5 + S)
  four(P(288, D, zf, 288, 221.5), P(383.9, D, zf, 383.9, 221.5), P(383.9, T, zf, 383.9, 185.5), P(288, T, zf, 288, 185.5))
  four(P(288, D, zb, 300, 189), P(383.9, D, zb, 380, 189), P(383.9, T, zb, 380, 186), P(288, T, zb, 300, 186))
  four(P(246, D, zb + 8, 258, 168), P(246, D, zf - 8, 258, 132), P(280, T, zf, 278, 132), P(280, T, zb, 278, 168))
  both(m, P(246, D, zf - 8, 262, 212), P(288, D, zf, 286, 212), P(280, T, zf, 280, 192)); both(m, P(288, D, zf, 286, 212), P(288, T, zf, 286, 192), P(280, T, zf, 280, 192))
  both(m, P(246, D, zb + 8, 262, 212), P(288, D, zb, 286, 212), P(280, T, zb, 280, 192)); both(m, P(288, D, zb, 286, 212), P(288, T, zb, 286, 192), P(280, T, zb, 280, 192))
  return m
end
-- a crystal: a leaning six-sided prism with a cut point; its facets go round light, mid, dark in the drawing's own three teals
local FACET = { { 10.5, 6.5 }, { 7.5, 2.8 }, { 7.6, 5.6 }, { 7.5, 14.6 }, { 10.5, 11.6 }, { 5.5, 3.5 } }
local function shard(m, cx, cz, r, h, lx, lz, facet)
  local function P(k, y, q) local a = (k + 0.3) / 6 * 2 * math.pi; local t = y / h; return cx + lx * t + r * q * math.cos(a), y, cz + lz * t + r * q * math.sin(a) end
  for k = 0, 5 do
    local f = (facet or FACET)[k + 1]
    local function W(kk, y, q, d) local x, yy, z = P(kk, y, q); return V(x, yy, z, f[1] + d, f[2]) end
    local a, b, c, d = W(k, 0, 0.85, 0), W(k + 1, 0, 0.85, .3), W(k + 1, h * 0.72, 1, .3), W(k, h * 0.72, 1, 0)
    both(m, a, b, c); both(m, a, c, d)
    both(m, d, c, V(cx + lx, h, cz + lz, f[1], f[2] + .3))
  end
end
local function crystal()
  local m = newModel('adventure red crystal', 1, 1, { { 663 } })
  shard(m, 8, 8, 3.2, 17, 0.5, -1); shard(m, 4.2, 9.5, 2.3, 11, -2.2, 1); shard(m, 12, 9.2, 2.4, 12.5, 2.2, 0.6); shard(m, 7, 12.6, 1.8, 7.5, -0.6, 2.2); shard(m, 10.6, 4.6, 1.9, 9, 1, -2.2)
  return m
end
local function crystal_big()
  local m = newModel('adventure red crystal cluster', 2, 2, { { 663 } })
  shard(m, 16, 15, 5.6, 40, 1.5, -2); shard(m, 8.5, 17, 4.2, 28, -4, 0.5); shard(m, 23.5, 17, 4.4, 31, 4.5, -0.5); shard(m, 12, 23, 3.2, 17, -2.5, 3.5)
  shard(m, 20.5, 23.5, 3, 14.5, 2, 3.6); shard(m, 5, 22.5, 2.4, 11, -2.6, 2); shard(m, 27.5, 22, 2.6, 13, 3, 1.6); shard(m, 15, 7, 3.6, 22, -1, -3)
  return m
end
-- CHERRY TREE: one big and four smaller clouds of blossom on a forked trunk
-- the posts: round-topped, 6 wide and 14 high, two to a cell
local function fence(posts)
  return function()
    local m = newModel('adventure red post fence', 1, 1, { { 41 } })
    for _, p in ipairs(posts) do
      local cx, cz = p[1] + 3, p[2] + 3
      lathe(m, cx, cz, { { 0, 3 }, { 11.5, 3 }, { 13.2, 2.3 }, { 14, 0 } }, 8, function(x) return 4 + (x - cx) * 0.95 end,
            function(y) return math.min(13.6, math.max(0.6, 14 - y)) end, 2.5)
    end
    return m
  end
end
local PINK = { { 8, 10 }, { 5.5, 8 }, { 3.2, 11 }, { 3, 13 }, { 10.5, 8 }, { 8, 12.5 } }
local function flame()
  local m = newModel('adventure red crystal flame', 1, 1, { { 704 } })
  shard(m, 8, 8, 4, 22, 0.4, -0.8, PINK); shard(m, 4, 9, 2.6, 14, -1.8, 0.6, PINK); shard(m, 12, 9, 2.6, 15.5, 1.8, 0.4, PINK)
  shard(m, 8, 12.4, 2.4, 10, 0, 1.8, PINK); shard(m, 8.6, 4, 2.2, 12, 0.6, -1.6, PINK)
  return m
end
local function cherry(window)
  local m = newModel('adventure red cherry tree', 3, 2, window or { { 784, 785, 786 }, { 836, 793, 838 }, { 800, 801, 802 } })
  lathe(m, 24, 17, { { 0, 4.4 }, { 4, 3 }, { 13, 2.6 }, { 17, 3.4 } }, 7, function(x) return 24 + (x - 24) * 0.3 end, function(y) return 41 - y * 0.05 end)
  local function cloud(cx, cy, cz, r, h, v0)
    local prof = {}
    for i = 0, 6 do local a = -0.42 * math.pi + i / 6 * 0.92 * math.pi; prof[#prof + 1] = { cy + h * math.sin(a), i == 6 and 0 or r * math.cos(a) } end
    -- the drawing's own light falls on every cloud: pale on top, wine red beneath
    lathe(m, cx, cz, prof, 9, function(x) return math.min(38, math.max(10, 24 + (x - cx) * 0.75)) end,
          function(y) return math.min(29.5, math.max(5, v0 - (y - cy) / h * 11)) end, 29)
  end
  cloud(24, 29, 15, 15, 13.5, 16); cloud(11.5, 22, 18, 9.5, 8, 19); cloud(36.5, 22.5, 18, 9.5, 8.2, 19); cloud(24, 20.5, 25, 9.5, 7, 20); cloud(24, 23, 6, 10, 8, 19)
  return m
end
-- GRAVE: a round-shouldered headstone, the carved face on its front, standing on a two-stepped base
local function grave(a, b)
  return function()
    local m = newModel('adventure red grave', 1, 2, { { a }, { b } })
    box(m, 0.5, 15.5, 0, 3, 12, 28, { 1, 15, 17, 18 }, { 1, 15, 26, 28 }); box(m, 2, 14, 3, 5.5, 14, 25, { 2, 14, 16, 17 }, { 2, 14, 20, 21 })
    local pts = { { 2.6, 5.5 }, { 2.6, 18 }, { 3.6, 21 }, { 5.8, 23 }, { 8, 23.6 }, { 10.2, 23 }, { 12.4, 21 }, { 13.4, 18 }, { 13.4, 5.5 } }
    local zf, zb = 21.5, 16.5
    local function F(p, z) return V(p[1], p[2], z, p[1], math.max(0.6, 15.4 - (p[2] - 5.5) * 0.82)) end
    for i = 2, #pts - 1 do both(m, F(pts[1], zf), F(pts[i], zf), F(pts[i + 1], zf)); both(m, F(pts[1], zb), F(pts[i], zb), F(pts[i + 1], zb)) end
    for i = 1, #pts - 1 do local p, q = pts[i], pts[i + 1]
      local A, B, C, D = V(p[1], p[2], zf, 5.5, 4.5), V(q[1], q[2], zf, 6, 4.5), V(q[1], q[2], zb, 6, 5), V(p[1], p[2], zb, 5.5, 5)
      both(m, A, B, C); both(m, A, C, D)
    end
    return m
  end
end
-- STALAGMITE: a lumpy cone of the cave's green stone; the tall one has a second spike at its side
local function stalagmite(id, tall)
  return function()
    local m = newModel('adventure red stalagmite', 1, 1, { { id } })
    local function cone(cx, cz, r, h, ph)
      local S, L, ring = 8, { { 0, 1 }, { 0.2, 0.86 }, { 0.5, 0.56 }, { 0.8, 0.26 }, { 1, 0 } }, {}
      for i, l in ipairs(L) do ring[i] = {}
        for k = 0, S - 1 do local a = k / S * 2 * math.pi; local rr = r * l[2] * (1 + 0.14 * math.sin(3 * a + i * 1.7 + ph))
          ring[i][k] = V(cx + rr * math.cos(a), h * l[1], cz + rr * math.sin(a), 8 + rr / r * 4.5 * math.cos(a), 13.5 - l[1] * 9) end
      end
      for i = 1, #L - 1 do for k = 0, S - 1 do local q = (k + 1) % S; quad(m, ring[i][k], ring[i][q], ring[i + 1][q], ring[i + 1][k]) end end
    end
    if tall then cone(7.4, 8, 6.8, 27, 0); cone(12, 11, 3.4, 13, 2) else cone(8, 8, 6.8, 14, 1); cone(12.2, 11, 2.8, 7, 2) end
    return m
  end
end
-- TABLE: the checked cloth on a wooden top with an apron and four legs
local function diningtable()
  local m = newModel('adventure red table', 2, 2, { { 72, 73 }, { 80, 81 } })
  box(m, 1, 31, 11, 13, 3, 27, { 1, 31, 1, 21.5 }, { 1, 31, 21.6, 23.4 })
  box(m, 3, 29, 8, 11, 5, 25, { 3, 29, 24, 25 }, { 3, 29, 24.1, 25.6 })
  for _, x in ipairs({ 3, 26 }) do for _, z in ipairs({ 5, 22 }) do box(m, x, x + 3, 0, 8, z, z + 3, { 3, 4, 26.5, 27 }, { 3, 4.5, 26.4, 28.4 }) end end
  return m
end
-- the long table of Trovita's hideout, six cells deep: the same table drawn out
local function longtable()
  local m, d = newModel('adventure red long table', 2, 6, { { 72, 73 }, { 197, 199 }, { 197, 199 }, { 197, 199 }, { 197, 199 }, { 80, 81 } }), 64
  box(m, 1, 31, 11, 13, 3, 27 + d, { 1, 31, 1, 21.5 + d }, { 1, 31, 21.6 + d, 23.4 + d })
  box(m, 3, 29, 8, 11, 5, 25 + d, { 3, 29, 24 + d, 25 + d }, { 3, 29, 24.1 + d, 25.6 + d })
  for _, x in ipairs({ 3, 26 }) do for _, z in ipairs({ 5, 22 + d / 2, 22 + d }) do box(m, x, x + 3, 0, 8, z, z + 3, { 3, 4, 26.5 + d, 27 + d }, { 3, 4.5, 26.4 + d, 28.4 + d }) end end
  return m
end
-- STOOL: a cushion on four short legs
local function stool(id)
  return function()
    local m = newModel('adventure red stool', 1, 1, { { id } })
    box(m, 2.5, 13.5, 5, 8, 3.5, 13, { 4, 12, 5.5, 8 }, { 4, 12, 11.2, 12.4 })
    for _, x in ipairs({ 3.5, 10.8 }) do for _, z in ipairs({ 4.5, 10.2 }) do box(m, x, x + 1.8, 0, 5, z, z + 1.8, { 3.4, 3.8, 13.4, 13.8 }, { 3.4, 3.9, 13.3, 14.2 }) end end
    return m
  end
end

-- the inns' red stool: a wider, lower cushion on four grey feet
local function redstool(id)
  return function()
    local m = newModel('adventure red inn stool', 1, 1, { { id } })
    box(m, 1.5, 14.5, 4.5, 7.5, 3.5, 13, { 3, 13, 6.5, 9.5 }, { 3, 13, 10.3, 11.7 })
    for _, x in ipairs({ 2.4, 11.8 }) do for _, z in ipairs({ 4.5, 10.4 }) do box(m, x, x + 1.8, 0, 4.5, z, z + 1.8, { 2.4, 2.8, 13.2, 13.6 }, { 2.4, 2.9, 13.1, 13.8 }) end end
    return m
  end
end

local HEADER = '-- GENERATED by tools/adventure_red/voxel/gen_setpieces.lua: edit its inputs,\n'
            .. '-- not this file. Geometry and metatile numbers only, no pixels.\n'
os.execute(('mkdir "%s" 2>nul'):format((OUT .. '/models'):gsub('/', '\\')))
-- Phase 12b: the INTERIOR labels travel in the same file, keyed by tileset PAIR
-- (an interior's secondary ids mean different things in each pair):
--   interiors = { [pair] = { [metatile] = kind } }   read by AdventureRedSetPieces.interior
-- A pair is an interior when its labels name a back wall.
do
  local labels = dofile('src/import/adventure_red_3d/TileLabels.lua')
  local interiors = {}
  for pair, t in pairs(labels) do
    local isInt = false
    for _, e in pairs(t) do if e.kind == 'back_wall' then isInt = true break end end
    if isInt then
      local k = {}
      for id, e in pairs(t) do k[id] = e.kind end
      interiors[pair] = k
    end
  end
  patterns.interiors = interiors
end
write(OUT .. '/setpieces.lua', HEADER, patterns)

-- Phase 5: the AUTHORED Blender models (tools/blender/adventure_red_setpieces/models/,
-- written by export_setpiece.py) are copied verbatim.  A model with no authored
-- file falls back to the Phase 4 placeholder, so the profile always builds.
local AUTHORED = 'tools/blender/adventure_red_setpieces/models/'
local function authored(name)
  local f = io.open(AUTHORED .. name .. '.setpiece.lua', 'rb')
  if not f then return nil end
  local src = f:read('*a'); f:close()
  return src
end
-- ==== GATEHOUSES ================================================================================
-- The building between a route and a town, in pieces that repeat for its length: its two ends and a one-cell middle.  Until now the volume
-- pass raised its drawing cell by cell, a broken shell at every town's edge.  Measures from the art (6 rows of cells): roof rows 0..45,
-- the wall under it 47..79, the green plinth 81..95.  E eaves, R ridge.
local GATE_E, GATE_R = 26, 42
-- one face, once: slopes and floors look up, walls look away from the building's middle (m.mid).  Drawn from both sides the two copies
-- fought over the same place and striped the roof with shade.
local function sheet3(m, a, b, c)
  local ux, uy, uz, vx, vy, vz = b[1] - a[1], b[2] - a[2], b[3] - a[3], c[1] - a[1], c[2] - a[2], c[3] - a[3]
  local nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
  local len = math.sqrt(nx * nx + ny * ny + nz * nz); if len < 1e-6 then return end
  local out = math.abs(ny) / len > 0.2 and ny or nx * (a[1] + b[1] + c[1] - 3 * m.mid[1]) + nz * (a[3] + b[3] + c[3] - 3 * m.mid[2])
  if out >= 0 then m.add(a, b, c) else m.add(a, c, b) end
end
local function sheet4(m, a, b, c, d) sheet3(m, a, b, c); sheet3(m, a, c, d) end
local function gateModel(name, w, h, rows) local m = newModel(name, w, h, rows); m.mid = { w * 8, h == 6 and 47 or 24 }; return m end
-- the stretch x0..x1 of a gatehouse that runs east-west; X flips it for an east end; u0 = the art column of x0
local function gateRun(m, X, x0, x1, u0, wallFrom)
  local E, R = GATE_E, GATE_R; local u1 = u0 + (x1 - x0)
  local function strip(ya, za, va, yb, zb, vb) sheet4(m, V(X(x0), ya, za, u0, va), V(X(x1), ya, za, u1, va), V(X(x1), yb, zb, u1, vb), V(X(x0), yb, zb, u0, vb)) end
  strip(E, 13, 1, R, 36, 12); strip(R, 36, 13, R, 48, 19); strip(R, 48, 20, E, 81, 44)
  strip(E, 81, 42, E - 3, 81, 44); strip(E, 13, 42, E - 3, 13, 44)
  strip(E, 78, 47, 0, 78, 79.5); strip(E, 16, 47, 0, 16, 79.5)
end
local function gatePlinth(m, X, x0, x1, z0, z1, u0, u1, west)
  local function P(x, y, z, u, v) return V(X(x), y, z, u, v) end
  sheet4(m, P(x0, 3, z0, u0, 82), P(x1, 3, z0, u1, 82), P(x1, 3, z1, u1, 87), P(x0, 3, z1, u0, 87))
  sheet4(m, P(x0, 3, z1, u0, 90), P(x1, 3, z1, u1, 90), P(x1, 0, z1, u1, 95), P(x0, 0, z1, u0, 95))
  if west then sheet4(m, P(x0, 3, z0, u0, 90), P(x0, 3, z1, u0 + 1, 90), P(x0, 0, z1, u0 + 1, 95), P(x0, 0, z0, u0, 95)) end
end
local function gateMid(rows)
  local m = gateModel('adventure red gatehouse, middle', 1, 6, rows); local function X(x) return x end
  gateRun(m, X, 0, 16, 0); gatePlinth(m, X, 0, 16, 78, 94, 2, 7)
  return m
end
-- an end with its door, awning and steps.  `rows`: 4 columns (porch, corner, hip, middle) of the drawing, then a row whose art at
-- v 98..102 is the dark of a doorway.  flip = the east end: the art and the geometry are mirrored together.
local function gateEnd(rows, flip, dark)
  local E, R = GATE_E, GATE_R
  local m = gateModel('adventure red gatehouse, ' .. (flip and 'east' or 'west') .. ' end', 3, 6, rows)
  local add = m.add
  if flip then m.add = function(a, b, c) local function f(p) return { p[1], p[2], p[3], 64 - p[4], p[5] } end add(f(a), f(b), f(c)) end end
  local function X(x) return flip and 48 - x or x end
  local function P(x, y, z, u, v) return V(X(x), y, z, u, v) end
  gateRun(m, X, 44, 48, 44)
  -- the hip over the door, and the two long slopes out to its corners
  sheet4(m, P(13, E, 13, 22.5, 1), P(44, R, 36, 44, 12), P(44, R, 48, 44, 20), P(13, E, 81, 22.5, 44))
  sheet3(m, P(13, E, 13, 22.5, 1), P(44, R, 36, 44, 12), P(44, E, 13, 44, 1))
  sheet3(m, P(13, E, 81, 22.5, 44), P(44, R, 48, 44, 20), P(44, E, 81, 44, 44))
  sheet4(m, P(13, E, 81, 23, 42), P(44, E, 81, 44, 42), P(44, E - 3, 81, 44, 44), P(13, E - 3, 81, 23, 44))
  sheet4(m, P(13, E, 13, 24, 42), P(13, E, 81, 44, 42), P(13, E - 3, 81, 44, 44), P(13, E - 3, 13, 24, 44))
  for _, z in ipairs({ 16, 78 }) do sheet4(m, P(17, E, z, 17, 47), P(44, E, z, 44, 47), P(44, 0, z, 44, 79.5), P(17, 0, z, 17, 79.5)) end
  -- the end wall: windows either side of the door
  local function wall(z0, z1, y0, y1, v0, v1) sheet4(m, P(17, y1, z0, 48.1, v0), P(17, y1, z1, 48.1 + (z1 - z0) * 0.98, v0), P(17, y0, z1, 48.1 + (z1 - z0) * 0.98, v1), P(17, y0, z0, 48.1, v1)) end
  wall(16, 32, 0, E, 47, 79.5); wall(32, 48, 0, E, 47, 79.5); wall(76, 78, 0, E, 47, 79.5); wall(48, 64, 18, E, 47, 56); wall(64, 76, 18, E, 47, 56)
  sheet4(m, P(17, 18, 48, 34, dark[1]), P(17, 18, 76, 46, dark[1]), P(17, 0, 76, 46, dark[2]), P(17, 0, 48, 34, dark[2]))
  -- awning, steps, plinth
  sheet4(m, P(17, 24, 45, 15, 41), P(17, 24, 79, 15, 57), P(5, 19, 79, 6, 57), P(5, 19, 45, 6, 41))
  sheet4(m, P(5, 19, 45, 9, 90), P(5, 19, 79, 15, 90), P(5, 16.5, 79, 15, 94), P(5, 16.5, 45, 9, 94))
  -- (the steps are two squares deep, one for each lane of the road; only art rows 65..71 of them are clear of the awning and the plinth)
  sheet4(m, P(0, 0.4, 48, 0, 65), P(17, 0.4, 48, 15.9, 65), P(17, 0.4, 77.5, 15.9, 71.5), P(0, 0.4, 77.5, 0, 71.5))
  sheet4(m, P(0, 0.4, 77.5, 0.5, 77.2), P(17, 0.4, 77.5, 7.5, 77.2), P(17, 0.4, 80, 7.5, 79.6), P(0, 0.4, 80, 0.5, 79.6))
  gatePlinth(m, X, 8, 17, 80, 94, 9, 15, true); gatePlinth(m, X, 17, 48, 78, 94, 57, 63)
  m.add = add
  return m
end
-- the same building running north-south.  Columns: plinth, four of building, plinth.
local GATE_NS = { { 267, 362, 368, 369, 363, 268 }, { 267, 256, 257, 257, 258, 268 }, { 267, 264, 265, 265, 266, 268 }, { 275, 283, 272, 273, 274, 276 },
                  { 236, 236, 280, 281, 261, 282 }, { 267, 362, 226, 234, 363, 268 }, { 257, 257, 257, 257, 257, 257 }, { 263, 263, 263, 263, 263, 263 }, { 345, 345, 345, 345, 345, 345 } }
-- (the second outdoor primary's drawing of it, row for row the same layout)
local GATE_NS2 = { { 258, 251, 260, 261, 254, 263 }, { 258, 259, 289, 289, 262, 263 }, { 258, 267, 268, 268, 269, 263 }, { 274, 275, 276, 277, 270, 271 },
                   { 282, 283, 284, 285, 283, 279 }, { 258, 251, 252, 253, 254, 263 }, { 289, 289, 289, 289, 289, 289 }, { 297, 297, 297, 297, 297, 297 }, { 305, 305, 305, 305, 305, 305 } }
local function gateLong(m, z0, z1, zr0, zr1, ze0, ze1)   -- walls z0..z1, ridge zr0..zr1, eaves ze0..ze1
  local E, R = GATE_E, GATE_R
  for _, s in ipairs({ 0, 1 }) do
    local function P(x, y, z, u, v) return V(s == 0 and x or 96 - x, y, z, s == 0 and u or 96 - u, v) end
    sheet4(m, P(13, E, ze0, 22.5, 88), P(44, R, zr0, 43.5, 88), P(44, R, zr1, 43.5, 89), P(13, E, ze1, 22.5, 89))
    sheet4(m, P(44, R, zr0, 45, 88), P(48, R, zr0, 48, 88), P(48, R, zr1, 48, 89), P(44, R, zr1, 45, 89))
    sheet4(m, P(13, E, ze0, 24, 26), P(13, E, ze1, 40, 26), P(13, E - 3, ze1, 40, 28), P(13, E - 3, ze0, 24, 28))
    local z = z0
    while z < z1 - 0.01 do local b = math.min(z1, z + 16); local w = (b - z) * 0.98
      sheet4(m, P(17, E, z, 16.1, 111), P(17, E, b, 16.1 + w, 111), P(17, 0, b, 16.1 + w, 143.5), P(17, 0, z, 16.1, 143.5)); z = b end
  end
end
local function gateSides(m, z0, z1, x1, front)
  for _, s in ipairs({ 0, 1 }) do
    local function P(x, y, z, u, v) return V(s == 0 and x or 96 - x, y, z, s == 0 and u or 96 - u, v) end
    sheet4(m, P(8, 3, z0, 10, 88), P(x1, 3, z0, 15, 88), P(x1, 3, z1, 15, 89), P(8, 3, z1, 10, 89))
    sheet4(m, P(8, 3, z0, 9, 66), P(8, 3, z1, 15, 66), P(8, 0, z1, 15, 71), P(8, 0, z0, 9, 71))
    if front then sheet4(m, P(8, 3, z1, 9, 66), P(x1, 3, z1, 15, 66), P(x1, 0, z1, 15, 71), P(8, 0, z1, 9, 71))
      local a, b, c, d = P(x1, 3, z0, 9, 66), P(x1, 3, z1, 15, 66), P(x1, 0, z1, 15, 71), P(x1, 0, z0, 9, 71)   -- (looks at the steps)
      both(m, a, b, c); both(m, a, c, d) end
  end
end
local function gateLongMid(art)
  local m = gateModel('adventure red gatehouse, middle north-south', 6, 1, art or GATE_NS)
  gateLong(m, 0, 16, 0, 16, 0, 16); gateSides(m, 0, 16, 17)
  return m
end
local function gateFront(m, z, eave, ridge)   -- an end: hip, fascia and the wall under it with its doorway
  local E, R = GATE_E, GATE_R
  sheet4(m, V(13, E, eave, 22.5, 28), V(83, E, eave, 73, 28), V(52, R, ridge, 52.5, 4), V(44, R, ridge, 43.5, 4))
  sheet4(m, V(13, E, eave, 24, 26), V(83, E, eave, 72, 26), V(83, E - 3, eave, 72, 28), V(13, E - 3, eave, 24, 28))
  sheet4(m, V(17, E, z, 17, 129), V(79, E, z, 79, 129), V(79, 0, z, 79, 143.5), V(17, 0, z, 17, 143.5))
  local d = z + (eave > z and 0.4 or -0.4)
  sheet4(m, V(33, 18, d, 34, 51), V(63, 18, d, 62, 51), V(63, 0, d, 62, 55), V(33, 0, d, 34, 55))
end
local function gateSouth(art)
  local m = gateModel('adventure red gatehouse, south end', 6, 5, art or GATE_NS)
  gateLong(m, 0, 48, 0, 22, 0, 51); gateSides(m, 0, 48, 17); gateFront(m, 48, 51, 22)
  -- the plinth's two front corners, the awning over the door, the steps
  gateSides(m, 48, 62, 24, true)
  sheet4(m, V(24, 24, 48, 26, 35), V(72, 24, 48, 70, 35), V(70, 19, 59, 68, 45), V(26, 19, 59, 28, 45))
  sheet4(m, V(26, 19, 59, 30, 47), V(70, 19, 59, 66, 47), V(70, 16.5, 59, 66, 49), V(26, 16.5, 59, 30, 49))
  sheet4(m, V(32, 0.4, 48, 33.5, 57), V(64, 0.4, 48, 63, 57), V(64, 0.4, 79, 63, 79), V(32, 0.4, 79, 33.5, 79))
  return m
end
local function gateNorth(art)
  local m = gateModel('adventure red gatehouse, north end', 6, 2, art or GATE_NS)
  gateLong(m, 4, 32, 30, 32, 1, 32); gateSides(m, 4, 32, 17); gateFront(m, 4, 1, 30)
  return m
end
local GATE_A = { { 251, 251, 360, 338 }, { 259, 259, 368, 337 }, { 353, 256, 257, 257 }, { 351, 284, 263, 263 }, { 347, 336, 345, 345 }, { 349, 357, 357, 357 }, { 273, 273, 273, 273 } }
local GATE_AE = { { 338, 361, 252, 252 }, { 337, 369, 260, 260 }, { 257, 257, 258, 356 }, { 263, 263, 285, 354 }, { 345, 345, 344, 348 }, { 357, 357, 357, 350 }, { 273, 273, 273, 273 } }
local GATE_B = { { 127, 243, 244, 273 }, { 250, 251, 260, 281 }, { 264, 259, 289, 289 }, { 272, 296, 297, 297 }, { 280, 304, 305, 305 }, { 290, 290, 290, 290 } }
local GATE_BE = { { 273, 245, 246, 127 }, { 281, 261, 254, 255 }, { 289, 289, 262, 278 }, { 297, 297, 298, 286 }, { 305, 305, 306, 235 }, { 292, 292, 292, 292 } }
-- ==== SIDE LEDGES AND LEDGE CORNERS =============================================================
-- The hop ledge (201) turns corners and runs north-south too; those cells had no model and stood as brown blobs and green cubes.
-- Same profile as the Blender ledge_m: { how far across the cell, height, art row }, so the pieces join it without a seam.
local LIP = { { 0, 0, 8.2 }, { 2.5, 0, 8.2 }, { 3.92, 0.32, 8.2 }, { 5.34, 1.26, 8.2 }, { 6.76, 2.72, 8.2 }, { 8.18, 4.56, 8.2 }, { 9.6, 6.6, 8.2 }, { 10.51, 6.53, 9.43 },
              { 11.43, 6.32, 10.46 }, { 12.34, 5.96, 11.49 }, { 13.26, 5.42, 12.51 }, { 14.17, 4.62, 13.54 }, { 15.09, 3.4, 14.57 }, { 16, 0, 15.6 } }
-- kind: 'side' falls east; 'top' the same with its north end; 'outer' the corner of a high south-east; 'inner' round low ground in the south-east
local function lipPiece(id, kind, flip)
  local m = newModel('adventure red ledge ' .. id, 1, 1, { { id } })
  local add = m.add
  if flip then m.add = function(a, b, c) local function f(p) return { 16 - p[1], p[2], p[3], 16 - p[4], p[5] } end add(f(a), f(b), f(c)) end end
  local zs = LIP
  if kind == 'side' then zs = { { 0 }, { 16 } } elseif kind == 'top' then zs = { { 0 }, { 1 }, { 2 }, { 3 }, { 16 } } end
  local function tri(a, b, c)   -- each { x index, z index }
    local cx, cz = LIP[a[1]][1] + LIP[b[1]][1] + LIP[c[1]][1], zs[a[2]][1] + zs[b[2]][1] + zs[c[2]][1]
    local byX = kind == 'side' or kind == 'top' or (kind == 'outer') == (cx > cz)
    local p, flat = {}, true
    for i, q in ipairs({ a, b, c }) do
      local X, Z = LIP[q[1]], zs[q[2]]
      local s = byX and X or Z
      local h = s[2]; if kind == 'top' then h = math.min(h, 6.6 * math.min(1, Z[1] / 3)) end
      if s[1] > 2.5 then flat = false end
      local u, v = X[1], Z[1]
      if byX then u = math.max(X[3], 9.6); v = kind == 'inner' and math.max(v, 9) or kind == 'top' and math.max(v, 1.5) or v
      else v = Z[3]; u = kind == 'inner' and math.max(u, 9) or u end
      p[i] = V(X[1], h, Z[1], math.min(math.max(u, 0.05), 15.9), math.min(math.max(v, 0.05), 15.9))
    end
    if not flat then sheet3(m, p[1], p[2], p[3]) end
  end
  m.mid = { 8, 8 }
  for i = 1, #LIP - 1 do for j = 1, #zs - 1 do tri({ i, j }, { i + 1, j }, { i + 1, j + 1 }); tri({ i, j }, { i + 1, j + 1 }, { i, j + 1 }) end end
  m.add = add
  return m
end
-- ==== THE DEPARTMENT STORE'S ESCALATORS =========================================================
-- one face looking towards (nx,ny,nz)
local function face(m, nx, ny, nz, a, b, c, d)
  local ux, uy, uz, vx, vy, vz = b[1] - a[1], b[2] - a[2], b[3] - a[3], c[1] - a[1], c[2] - a[2], c[3] - a[3]
  if (uy * vz - uz * vy) * nx + (uz * vx - ux * vz) * ny + (ux * vy - uy * vx) * nz >= 0 then m.add(a, b, c); m.add(a, c, d) else m.add(a, c, b); m.add(a, d, c) end
end
-- a rail from x0 to x1 whose foot climbs from y0 to y1, z0..z1 wide, h high.  t / s = art of its top and its side { u, v }
local function rail(m, x0, x1, y0, y1, z0, z1, h, t, s)
  local function P(x, y, z, a, k) return V(x, y, z, a[1] + (k or 0), a[2]) end
  face(m, 0, 1, 0, P(x0, y0 + h, z0, t), P(x1, y1 + h, z0, t, 0.5), P(x1, y1 + h, z1, t, 0.5), P(x0, y0 + h, z1, t))
  for _, z in ipairs({ z0, z1 }) do face(m, 0, 0, z == z0 and -1 or 1, P(x0, y0 + h, z, s), P(x1, y1 + h, z, s, 0.5), P(x1, y1, z, s, 0.5), P(x0, y0, z, s)) end
  face(m, -1, 0, 0, P(x0, y0 + h, z0, s), P(x0, y0 + h, z1, s, 0.5), P(x0, y0, z1, s, 0.5), P(x0, y0, z0, s))
  face(m, 1, 0, 0, P(x1, y1 + h, z0, s), P(x1, y1 + h, z1, s, 0.5), P(x1, y1, z1, s, 0.5), P(x1, y1, z0, s))
end
local function escalatorUp()
  local m = newModel('adventure red escalator up', 3, 4, { { 142, 142, 202 }, { 141, 209, 210 }, { 758, 757, 55 }, { 766, 765, 63 } })
  -- the wall behind it, low and deep as the store's other walls, then the mat
  face(m, 0, 1, 0, V(0, 14, 4, 0.2, 2), V(48, 14, 4, 15.8, 2), V(48, 14, 31, 15.8, 18), V(0, 14, 31, 0.2, 18))
  face(m, 0, 0, 1, V(0, 14, 31, 0.2, 18), V(48, 14, 31, 15.8, 18), V(48, 0, 31, 15.8, 31.5), V(0, 0, 31, 0.2, 31.5))
  face(m, -1, 0, 0, V(0, 14, 4, 1, 18), V(0, 14, 31, 2, 18), V(0, 0, 31, 2, 31.5), V(0, 0, 4, 1, 31.5))
  face(m, 0, 1, 0, V(0, 0.4, 32, 0.1, 32.1), V(16, 0.4, 32, 15.9, 32.1), V(16, 0.4, 64, 15.9, 63.9), V(0, 0.4, 64, 0.1, 63.9))
  local Y0, Y1 = 1, 21
  -- the moving steps: the band of the drawing, sheared as it is drawn
  face(m, 0, 1, 0, V(17, Y0, 38, 19, 42.6), V(48, Y1, 38, 47, 29.6), V(48, Y1, 57, 47, 32.4), V(17, Y0, 57, 19, 45.4))
  rail(m, 16, 48, Y0, Y1, 34, 38, 8, { 21, 27.5 }, { 23, 31.5 }); rail(m, 16, 48, Y0, Y1, 57, 61, 8, { 21, 50 }, { 23, 53 })
  face(m, 0, 0, 1, V(16, Y0, 60.5, 38, 57), V(48, Y1, 60.5, 42, 57), V(48, 0, 60.5, 42, 60), V(16, 0, 60.5, 38, 60))
  face(m, 1, 0, 0, V(47.8, Y1, 34.5, 38, 57), V(47.8, Y1, 60.5, 42, 57), V(47.8, 0, 60.5, 42, 60), V(47.8, 0, 34.5, 38, 60))
  return m
end
local function escalatorDown()
  local m = newModel('adventure red escalator down', 2, 2, { { 736, 737 }, { 744, 745 } })
  local t, s = { 10, 3 }, { 10, 6 }
  rail(m, 1, 5, 0, 0, 1, 30, 9, t, s); rail(m, 5, 31, 0, 0, 1, 6, 9, t, s); rail(m, 5, 31, 0, 0, 25, 30, 9, t, s)
  face(m, 0, 1, 0, V(5, 0.5, 6, 5.5, 7.5), V(31, 0.5, 6, 30.5, 7.5), V(31, 0.5, 25, 30.5, 23.5), V(5, 0.5, 25, 5.5, 23.5))
  return m
end
-- ==== BUILDINGS WITH A SHAPE OF THEIR OWN =================================================================
-- a box; each face names the art it wears as { u0, u1, v0, v1 } (v0 at the top / the back); its back wears the sides' piece
local function box(m, x0, x1, y0, y1, z0, z1, front, top, side)
  m.mid = { (x0 + x1) / 2, (z0 + z1) / 2 }
  local f, t, d = front, top, side
  sheet4(m, V(x0, y1, z1, f[1], f[3]), V(x1, y1, z1, f[2], f[3]), V(x1, y0, z1, f[2], f[4]), V(x0, y0, z1, f[1], f[4]))
  sheet4(m, V(x0, y1, z0, t[1], t[3]), V(x1, y1, z0, t[2], t[3]), V(x1, y1, z1, t[2], t[4]), V(x0, y1, z1, t[1], t[4]))
  -- the sides repeat their piece of art every `d[5]` px of depth (once over the whole depth without it)
  local z = z1
  while z > z0 + 0.01 do
    local b = math.max(z0, z - (d[5] or 1e6)); local uE = d[5] and d[1] + (d[2] - d[1]) * (z - b) / d[5] or d[2]
    for _, x in ipairs({ x0, x1 }) do sheet4(m, V(x, y1, z, d[1], d[3]), V(x, y1, b, uE, d[3]), V(x, y0, b, uE, d[4]), V(x, y0, z, d[1], d[4])) end
    z = b
  end
  local w = d[5] or math.max(8, d[2] - d[1]); local n = math.max(1, math.floor((x1 - x0) / w + 0.5))
  for i = 0, n - 1 do local a, b = x0 + (x1 - x0) * i / n, x0 + (x1 - x0) * (i + 1) / n
    sheet4(m, V(a, y1, z0, d[1], d[3]), V(b, y1, z0, d[2], d[3]), V(b, y0, z0, d[2], d[4]), V(a, y0, z0, d[1], d[4])) end
end
-- two outlines of the same number of points joined by a band, and an outline closed on top; points are { x, y, z, u, v }
local function band(m, A, B) for i = 1, #A do local j = i % #A + 1; sheet4(m, A[i], A[j], B[j], B[i]) end end
local function lid(m, A)
  local c = { 0, 0, 0, 0, 0 }
  for _, p in ipairs(A) do for i = 1, 5 do c[i] = c[i] + p[i] / #A end end
  for i = 1, #A do sheet3(m, c, A[i], A[i % #A + 1]) end
end
-- PEWTER'S HOUSE (4 x 5): one long slate roof, its ridge off the middle, a log chimney through it; the wall and the gable are the drawing 1:1
local function houseSlate(door)
  local m = newModel('adventure red slate-roofed house', 4, 5, { { 648, 649, 650, 651 }, { 656, 657, 658, 659 }, { 664, 665, 666, 667 }, { 672, 673, 674, 675 }, { 680, door or 71, 682, 683 } })
  local ZF, ZB, Z0, Z1, RX = 66, 10, 6, 70, 44
  m.mid = { 32, 38 }
  local function roofY(x) return x <= RX and 15.5 + x * 0.5 or 37.5 - (x - RX) * 0.5 end
  local function W(x, y, z) return V(x, y, z, x, math.max(43, 77.4 - y)) end
  for _, q in ipairs({ { 3.6, 12 }, { 12, 22 }, { 22, 32 }, { 32, RX }, { RX, 52 }, { 52, 60.4 } }) do
    local a, b = q[1], q[2]
    sheet4(m, W(a, roofY(a) - 2.4, ZF), W(b, roofY(b) - 2.4, ZF), W(b, 0, ZF), W(a, 0, ZF))
  end
  -- the plank wall of the sides and the back, once per 7 px
  local function planks(x0, z0, x1, z1, h0, h1)
    local n = math.max(1, math.floor((math.abs(x1 - x0) + math.abs(z1 - z0)) / 8))
    for i = 0, n - 1 do local a, b = i / n, (i + 1) / n
      local ax, az, bx, bz, ha, hb = x0 + (x1 - x0) * a, z0 + (z1 - z0) * a, x0 + (x1 - x0) * b, z0 + (z1 - z0) * b, h0 + (h1 - h0) * a, h0 + (h1 - h0) * b
      sheet4(m, V(ax, ha, az, 54, 54), V(bx, hb, bz, 60, 54), V(bx, 0, bz, 60, 77), V(ax, 0, az, 54, 77))
    end
  end
  planks(3.6, ZB, 3.6, ZF, roofY(3.6) - 1, roofY(3.6) - 1); planks(60.4, ZB, 60.4, ZF, roofY(60.4) - 1, roofY(60.4) - 1)
  planks(3.6, ZB, RX, ZB, roofY(3.6) - 1, roofY(RX) - 1); planks(RX, ZB, 60.4, ZB, roofY(RX) - 1, roofY(60.4) - 1)
  -- the roof: the drawing's own bands between its back and its front edge
  local function edge(x, r, l, e) return x <= RX and r + (RX - x) / RX * (l - r) or r + (x - RX) / (64 - RX) * (e - r) end
  local function R(x, t, tv) local u = math.min(63, math.max(1, x)); local v0, v1 = edge(x, 5.6, 26, 16), edge(x, 40.4, 61, 51); return V(x, roofY(x), Z0 + (Z1 - Z0) * t, u, v0 + (v1 - v0) * tv) end
  for _, q in ipairs({ { 0, 8.6 }, { 8.6, 24.4, true }, { 24.4, RX }, { RX, 64 } }) do
    local n = 4
    for i = 0, n - 1 do
      local a, b = i / n, (i + 1) / n; local va, vb = a, b
      if q[3] then va, vb = i % 2 == 0 and 0.5 or 0.75, i % 2 == 0 and 0.75 or 1 end      -- (the chimney is drawn in the upper half)
      sheet4(m, R(q[1], a, va), R(q[2], a, va), R(q[2], b, vb), R(q[1], b, vb))
    end
  end
  -- its pale edge board in front, dark ones along the eaves and behind
  local function board(x0, x1, z) local function B(x, d) return V(x, roofY(x) - d, z, math.min(63, math.max(1, x)), edge(x, 41.6, 62, 52) + d) end
    both(m, B(x0, 0), B(x1, 0), B(x1, 3)); both(m, B(x0, 0), B(x1, 3), B(x0, 3)) end
  board(0, RX, Z1); board(RX, 64, Z1); board(0, RX, Z0); board(RX, 64, Z0)
  for _, x in ipairs({ 0, 64 }) do local y = roofY(x); both(m, V(x, y, Z0, 5, 30), V(x, y, Z1, 5, 34), V(x, y - 3, Z1, 5, 34)); both(m, V(x, y, Z0, 5, 30), V(x, y - 3, Z1, 5, 34), V(x, y - 3, Z0, 5, 30)) end
  box(m, 10, 23, 17, 37, 20, 33, { 10.4, 22.6, 12.6, 28 }, { 10.2, 22.8, 12.6, 22.6 }, { 10.4, 22.6, 12.6, 28 })
  m.mid = { 32, 38 }
  return m
end
-- THE GYM of every Kanto city (primary 444..479, 7 x 5): a round hall, walls 23 high, a ribbed dome on it, a porch in front.  The art is
-- the hall seen from the front and above, so it is laid on by that same view: down the picture for depth, up it for height.
local function gymDome()
  local m = newModel('adventure red gym', 7, 5, { { 444, 445, 446, 447, 464, 465, 466 }, { 444, 445, 446, 447, 464, 465, 466 },
    { 452, 453, 454, 455, 472, 473, 474 }, { 460, 461, 462, 463, 471, 467, 476 }, { 468, 469, 470, 475, 477, 478, 479 } })
  local CX, CZ, RX, RZ, N = 56, 34, 50, 31, 24
  m.mid = { CX, CZ }
  local function P(y, k, i)
    local t = (i + 0.5) / N * 2 * math.pi
    local x, z = CX + RX * k * math.cos(t), CZ + RZ * k * math.sin(t)
    local u = math.min(105, math.max(7, x)); local e = math.min(u, 112 - u)
    local v = 60 + 0.58 * (z - CZ) - 1.12 * y
    return V(x, y, z, u, math.min(66 + math.min(11, e * 0.35), math.max(17 + math.max(0, 20 - e) * 0.8, v)))
  end
  local prof, prev = { { 0, 1 }, { 21, 1 }, { 23, 1.03 }, { 25, 0.97 }, { 32, 0.87 }, { 38, 0.7 }, { 42, 0.48 }, { 44, 0.22 } }, nil
  for _, p in ipairs(prof) do
    local ring = {}; for i = 0, N - 1 do ring[i + 1] = P(p[1], p[2], i) end
    if prev then band(m, prev, ring) end
    prev = ring
  end
  lid(m, prev)
  for _, x in ipairs({ 0, 105 }) do local u = x == 0 and 1 or 107; box(m, x, x + 7, 6, 18, 27, 41, { u, u + 4, 41, 62 }, { u, u + 4, 41, 44 }, { u, u + 4, 46, 50 }) end
  box(m, 43, 69, 0, 25, 56, 68, { 43.5, 68.5, 46, 79 }, { 46, 66, 46.5, 50 }, { 45, 47, 50, 60 })
  return m
end
-- THE ROUND-ROOFED FLATS of Celadon (secondary 02D4B3C, 9 x 5, two houses side by side): walls with their corners cut, a ribbed roof
-- with a rim, sloping up to a flat ridge
local function flats(single)
  local m = single and newModel('adventure red flat, one house', 5, 5, { { 797, 798, 806, 799, 807 }, { 812, 650, 651, 652, 813 }, { 820, 658, 659, 660, 821 }, { 828, 666, 667, 668, 829 }, { 811, 674, 675, 676, 805 } })
    or newModel('adventure red flats', 9, 5, { { 641, 642, 643, 644, 646, 642, 643, 644, 645 }, { 649, 650, 651, 652, 654, 650, 651, 652, 653 },
    { 657, 658, 659, 660, 662, 658, 659, 660, 661 }, { 665, 666, 667, 668, 670, 666, 667, 668, 669 }, { 673, 674, 675, 676, 678, 674, 71, 676, 677 } })
  for _, X in ipairs(single and { 8 } or { 8, 72 }) do
    m.mid = { X + 31.5, 36 }
    local function P(x, y, z, u, v) return V(X + x, y, z, X + u, v) end
    local H = 32
    for _, s in ipairs({ 0, 1 }) do
      local function Q(x, y, z, u, v) if s == 1 then return P(63 - x, y, z, 63 - u, v) end return P(x, y, z, u, v) end
      sheet4(m, Q(3, H, 8, 9, 46), Q(3, H, 54, 5, 46), Q(3, 0, 54, 5, 70), Q(3, 0, 8, 9, 70))
      sheet4(m, Q(3, H, 54, 4, 46), Q(11, H, 66, 10, 46), Q(11, 0, 66, 10, 72), Q(3, 0, 54, 4, 68))
    end
    sheet4(m, P(11, H, 66, 11, 37), P(52, H, 66, 52, 37), P(52, 0, 66, 52, 79), P(11, 0, 66, 11, 79))
    for i = 0, 6 do local a, b = 3 + i * 57 / 7, 3 + (i + 1) * 57 / 7; sheet4(m, P(a, H, 8, 9, 46), P(b, H, 8, 5, 46), P(b, 0, 8, 5, 70), P(a, 0, 8, 9, 70)) end
    local rim, top = { { 0, 6 }, { 0, 55 }, { 9, 69 }, { 54, 69 }, { 63, 55 }, { 63, 6 } }, { { 9, 13 }, { 9, 50 }, { 15, 58 }, { 48, 58 }, { 54, 50 }, { 54, 13 } }
    local V1, V2 = { 17, 31, 33.5, 33.5, 31, 17 }, { 13.5, 24, 26, 26, 24, 13.5 }
    local low, high, ridge = {}, {}, {}
    for i, p in ipairs(rim) do low[i] = P(p[1], H - 1, p[2], 5 + i * 0.1, 42.5); high[i] = P(p[1], H + 5, p[2], 5 + i * 0.1, 39.5) end
    band(m, low, high)
    for i, p in ipairs(rim) do high[i] = P(p[1], H + 5, p[2], math.min(61, math.max(2, p[1])), V1[i]) end
    for i, p in ipairs(top) do ridge[i] = P(p[1], H + 12, p[2], p[1], V2[i]) end
    band(m, high, ridge); lid(m, ridge)
  end
  return m
end
-- THE GYM'S SIGN in every Kanto city (primary 215 over 223): a grey board with a pale cap on two legs
local function gymsign()
  local m = newModel('adventure red gym sign', 1, 2, { { 215 }, { 223 } })
  for _, x in ipairs({ 2, 10 }) do box(m, x, x + 4, 0, 6, 23, 26, { x, x + 4, 24.2, 29.8 }, { x, x + 4, 28, 29 }, { x + 1, x + 2, 25, 29 }) end
  box(m, 0, 16, 5, 17, 22, 27, { 0, 16, 12.2, 24.8 }, { 1, 15, 13, 13.8 }, { 0.2, 0.8, 14, 24 })
  box(m, 1, 15, 17, 19, 21.5, 27.5, { 5, 11, 9.2, 11.8 }, { 5, 11, 9.2, 11.8 }, { 5, 6, 9.2, 11.8 })
  return m
end
-- THE WOODEN SIGN of the second primary (46 over 54): a board with a pale cap on one post
local function woodsign()
  local m = newModel('adventure red wooden sign', 1, 2, { { 46 }, { 54 } })
  box(m, 6.5, 9.5, 0, 5, 23.5, 25.5, { 6.5, 9.5, 25.8, 29.6 }, { 7, 9, 28, 29 }, { 7, 8, 26, 29 })
  box(m, 0, 16, 5, 18, 23, 26, { 0, 16, 12.6, 25.4 }, { 1, 15, 13.4, 15 }, { 0.2, 0.8, 14, 24 })
  box(m, 6.5, 9.5, 18, 21, 23.5, 25.5, { 6.5, 9.5, 9.4, 12.4 }, { 7, 9, 10, 11 }, { 7, 8, 9.6, 12 })
  return m
end
-- THE HOTEL beside them (6 x 7): a tall block with its balconies, a stair tower with the golden ball standing out of the front, a porch
local function hotel(second)
  local rows = {}; for r = 0, 6 do rows[r + 1] = {}; for c = 0, 5 do rows[r + 1][c + 1] = 680 + r * 8 + c end end
  rows[7][5] = 8
  if second then rows[7][1], rows[7][5], rows[7][6] = 837, 189, 831 end   -- (the second primary's own bottom row)
  local m = newModel('adventure red hotel', 6, 7, rows)
  box(m, 1, 95, 0, 48, 20, 98, { 1, 95, 47, 108 }, { 1, 95, 9, 46 }, { 4, 20, 49, 104, 20 })
  box(m, 20, 53, 0, 60, 48, 101, { 20.5, 52, 33, 109 }, { 22, 51, 10, 30 }, { 22, 24, 60, 100 })
  box(m, 55, 89, 0, 17, 98, 102, { 56, 88, 89, 110.5 }, { 58, 86, 90, 93 }, { 58, 60, 92, 105 })
  return m
end
-- THE GAME CORNER, its hall (7 x 5) and the small one beside it (4 x 4): glass roofs, neon round the walls, an arch over the door
local function arcade()
  local m = newModel('adventure red game corner', 7, 5, { { 744, 745, 746, 747, 748, 749, 750 }, { 752, 753, 754, 755, 756, 757, 758 },
    { 760, 761, 762, 763, 764, 765, 766 }, { 768, 769, 770, 771, 772, 773, 774 }, { 776, 777, 778, 8, 780, 781, 782 } })
  box(m, 3, 109, 0, 28, 8, 66, { 3, 109, 47, 75.5 }, { 3, 109, 4, 45 }, { 96, 109, 49, 75.5, 14.5 })
  box(m, 42, 70, 0, 30, 60, 69, { 42, 70, 45, 79 }, { 46, 66, 45.5, 48 }, { 43, 45, 60, 76 })
  return m
end
local function arcadeSmall()
  local m = newModel('adventure red game corner, small hall', 4, 4, { { 734, 745, 749, 750 }, { 760, 761, 765, 766 }, { 768, 769, 773, 774 }, { 776, 777, 777, 782 } })
  box(m, 3, 61, 0, 26, 8, 50, { 3, 61, 31, 59.5 }, { 3, 61, 4, 29 }, { 48, 61, 33, 59.5, 14 })
  return m
end

local placeholders = { ledge_side = function() return lipPiece(194, 'side') end, ledge_top = function() return lipPiece(186, 'top') end,
                      ledge_outer = function() return lipPiece(202, 'outer') end, ledge_inner = function() return lipPiece(203, 'inner') end,
                      ledge_innerw = function() return lipPiece(204, 'inner', true) end, ledge_sidew = function() return lipPiece(192, 'side', true) end,
                      ledge_outerw = function() return lipPiece(200, 'outer', true) end, escal_up = escalatorUp, escal_down = escalatorDown,
                      gate_w = function() return gateEnd(GATE_A, false, { 98, 102 }) end, gate_e = function() return gateEnd(GATE_AE, true, { 98, 102 }) end,
                      gate_m = function() return gateMid({ { 338 }, { 337 }, { 257 }, { 263 }, { 345 }, { 357 } }) end,
                      gate2_w = function() return gateEnd(GATE_B, false, { 57, 58 }) end, gate2_e = function() return gateEnd(GATE_BE, true, { 57, 58 }) end,
                      gate2_m = function() return gateMid({ { 273 }, { 281 }, { 289 }, { 297 }, { 305 }, { 292 } }) end,
                      gate_ns = function() return gateLongMid() end, gate_s = function() return gateSouth() end, gate_n = function() return gateNorth() end,
                      gate2_ns = function() return gateLongMid(GATE_NS2) end, gate2_s = function() return gateSouth(GATE_NS2) end, gate2_n = function() return gateNorth(GATE_NS2) end,
                      greenroof2 = function() return greenroof2(false, 214) end, greenroof2_shut = function() return greenroof2(false, 832) end,
                      greenroof2_wide = function() return greenroof2(true, 214) end, greenroof2_wide_shut = function() return greenroof2(true, 832) end,
                      gymsign = gymsign, woodsign = woodsign, flats = function() return flats() end, flats_one = function() return flats(true) end, hotel = function() return hotel() end, hotel2 = function() return hotel(true) end, arcade = arcade, arcade_small = arcadeSmall,
                      conifer = function() return conifer() end, conifer_fruit = conifer_fruit, conifer_snow = function() return conifer({ { 700, 701 }, { 708, 710 } }, 30.5, 31) end,
                      crystal = crystal, crystal_big = crystal_big, cherry = function() return cherry() end, autumn = function() return cherry({ { 641, 642, 643 }, { 649, 650, 651 }, { 657, 658, 659 } }) end, flame = flame,
                      fence_ew = fence({ { 1, 10 }, { 9, 10 } }), fence_w = fence({ { 1, 2 }, { 1, 10 } }), fence_e = fence({ { 9, 2 }, { 9, 10 } }),
                      fence_cw = fence({ { 1, 2 }, { 1, 10 }, { 9, 10 } }), fence_ce = fence({ { 9, 2 }, { 1, 10 }, { 9, 10 } }), grave = grave(644, 652), grave_out = grave(687, 695),
                      stalagmite = stalagmite(659), stalagmite_tall = stalagmite(666, true), table = diningtable, longtable = longtable, stool = stool(66), stool_blue = stool(75), stool_yellow = stool(653), stool_red = redstool(677), cypress = cypress, palm = palm, searock = searock, mound = mound, house2 = house2, rubble = rubble, tree = function() return tree() end, tree_paved = function() return tree({ { 832, 772 }, { 840, 841 }, { 848, 849 } }) end,
                      house_slate = function() return houseSlate() end, house_slate2 = function() return houseSlate(829) end, tree_slate = function() return tree({ { 752, 751 }, { 753, 754 }, { 779, 780 } }) end,
                      jail_front = jailbars({ { 880 }, { 888 } }, 16, true), jail_corner = jailbars({ { 912 }, { 888 } }, 16, true, 4, 0, 28), jail_side = jailbars({ { 915 } }, 0, false, 4, 0, 16), jail_row = jailbars({ { 888 } }, 0, false, 8, 0, 16),
                      nothing = function() local m = newModel('adventure red open water', 1, 1, { { 113 } }); m.add(V(8, -40, 8, 8, 8), V(9, -40, 8, 9, 8), V(8, -40, 9, 8, 9)); return m end, shipdeck = function() return shipdeck() end, shipdeck_bare = function() return shipdeck(true) end, rail_arch = railing(true), rail_arch_ld = railing(true, 2, 11.5, 16), rail_arch_rd = railing(true, 14, 11.5, 16), rail_arch_lu = railing(true, 2, 0, 11.5), rail_arch_ru = railing(true, 14, 0, 11.5),
                      rail_l = railing(false, 2, 0, 16), rail_l_top = railing(false, 2, 2, 16), rail_l_end = railing(false, 2, 0, 14), rail_r = railing(false, 14, 0, 16), rail_r_top = railing(false, 14, 2, 16), rail_r_end = railing(false, 14, 0, 14), bush = bush, greenroof = greenroof, martroof = martroof,
                      gymhall = gymDome, showcase = function() return showcase(2) end, showcase_half = function() return showcase(1) end,
                      foresttree = foresttree, martcounter = martcounter, martcase = martcase, martregister = martregister,
                      statue_ca4 = function() return rhydon({ 667, 655, 663 }) end,
                      statue_cbc = function() return rhydon({ 657, 665, 673 }) end,
                      statue_cec = function() return rhydon({ 698, 697, 696 }) end,
                      statue_d04 = function() return rhydon({ 654, 645, 653 }) end,
                      statue_d04b = function() return rhydon({ 689, 682, 690 }) end,
                      statue_d1c = function() return rhydon({ 720, 721, 722 }) end,
                      statue_d34 = function() return rhydon({ 696, 697, 698 }) end,
                      statue_d4c = function() return rhydon({ 701, 700, 699 }) end,
                      statue_d64 = function() return rhydon({ 658, 657, 665 }) end,
                      statue_d7c = function() return rhydon({ 657, 656, 664 }) end,
                      statue_e84 = function() return rhydon({ 647, 646, 645 }) end,
                      statue_0c4 = function() return rhydon({ 724, 723, 731 }) end,
                      statue_bust = function() return bust({ 659, 667, 673 }) end,
                      statue_bust2 = function() return bust({ 660, 668, 673 }) end,
                      statue_eared = function() return eared({ 720, 676 }) end,
                      statue_eared2 = function() return eared({ 670, 680 }) end }
do
  local tb = dofile('tools/adventure_red/voxel/tables.lua')
  for sec, ids in pairs(tb.white) do for id, f in pairs(ids) do placeholders['table_' .. sec:sub(-3):lower() .. '_' .. id] = tablecell(id, f) end end
  for _, d in ipairs(tb.desk) do placeholders['desk_c8c_' .. d[1]] = deskcell(d[1], d[2], d[3], d[4]) end
  for name, build in pairs(dofile('tools/adventure_red/voxel/furniture.lua').models(newModel, lathe)) do placeholders[name] = build end
end
-- THE POKEMON CENTER'S CUSHIONS (blue 748, yellow 749): they lay on the floor as a drawing
local function cushion(id)
  return function()
    local m = newModel('adventure red cushion', 1, 1, { { id } })
    box(m, 1.5, 14.5, 0, 6, 5, 15, { 2, 14, 12.3, 15.6 }, { 1.6, 14.4, 5.6, 12 }, { 1.2, 2, 12.3, 15.6 })
    return m
  end
end
-- THE BALCONY ABOVE THE NURSE (x 4..16, y 8..14 of the 17 x 24 Center): the upper floor ends in a panelled wall behind the booth and the
-- PC corner, with a glass parapet along its edge
local function balcony()
  local m = newModel('adventure red pokemon center balcony', 13, 7, { { 694, 695, 695, 695, 695, 695, 695, 704, 641, 641, 716, 717, 641 }, { 686, 703, 687, 703, 687, 703, 687, 705, 641, 749, 724, 725, 748 },
    { 686, 643, 644, 698, 699, 643, 644, 705, 641, 748, 732, 733, 749 }, { 686, 659, 684, 685, 652, 651, 647, 706, 695, 695, 695, 695, 695 }, { 658, 660, 682, 683, 642, 642, 754, 703, 687, 703, 687, 703, 687 },
    { 681, 667, 690, 692, 668, 668, 753, 643, 755, 756, 644, 643, 644 }, { 681, 675, 676, 676, 676, 676, 752, 747, 652, 651, 758, 766, 746 } })
  local U = 32
  -- walls: the clean panel of the drawing (643 over 651), a cell at a time
  local function panel(ax, az, bx, bz, mx, mz)
    m.mid = { mx, mz }
    local n = math.floor((math.abs(bx - ax) + math.abs(bz - az)) / 16 + 0.5)
    for i = 0, n - 1 do local s, t = i / n, (i + 1) / n
      local x0, z0, x1, z1 = ax + (bx - ax) * s, az + (bz - az) * s, ax + (bx - ax) * t, az + (bz - az) * t
      local u0, u1 = 80.2, 95.8; if i % 2 == 1 then u0, u1 = u1, u0 end
      sheet4(m, V(x0, U, z0, u0, 32.2), V(x1, U, z1, u1, 32.2), V(x1, 0, z1, u1, 63.8), V(x0, 0, z0, u0, 63.8))
    end
  end
  -- (half a pixel in front of the edge of the raised floor, which is cut on the same line)
  panel(16, 48.5, 112, 48.5, 64, 0); panel(112, 80.5, 208, 80.5, 160, 0)
  panel(16.5, 48, 16.5, 64, 0, 56); panel(111.5, 48, 111.5, 80, 160, 64)
  m.mid = { 64, 0 }
  sheet4(m, V(48, 31, 49, 48.3, 35.2), V(80, 31, 49, 79.7, 35.2), V(80, 18, 49, 79.7, 47.8), V(48, 18, 49, 48.3, 47.8))
  sheet4(m, V(130, 28, 81, 131, 83), V(156, 28, 81, 157, 83), V(156, 16, 81, 157, 94.8), V(130, 16, 81, 131, 94.8))
  -- the parapet: glass along the two long edges, a plain rail along the short ones
  local function glass(x0, x1, z, v0, v1, vt)
    m.mid = { (x0 + x1) / 2, z - 2 }
    for _, d in ipairs({ 0, -4 }) do sheet4(m, V(x0, U + 12, z + d, x0 + 0.2, v0), V(x1, U + 12, z + d, x1 - 0.2, v0), V(x1, U, z + d, x1 - 0.2, v1), V(x0, U, z + d, x0 + 0.2, v1)) end
    sheet4(m, V(x0, U + 12, z - 4, x0 + 0.2, vt), V(x1, U + 12, z - 4, x1 - 0.2, vt), V(x1, U + 12, z, x1 - 0.2, vt + 1.5), V(x0, U + 12, z, x0 + 0.2, vt + 1.5))
  end
  glass(16, 112, 48, 18.5, 31.5, 14); glass(112, 208, 80, 66.5, 79.5, 62)
  box(m, 12, 16, U, U + 12, 44, 64, { 9, 13, 20, 31 }, { 9, 13, 18, 38 }, { 9, 12, 20, 31, 6 })
  box(m, 112, 116, U, U + 12, 44, 76, { 9, 13, 20, 31 }, { 9, 13, 18, 50 }, { 9, 12, 20, 31, 6 })
  return m
end
-- THE NARROW FLIGHT of the Centers with one floor (3 x 5): six steps up to the dark doorway in the back wall, a red rail each side
local function slimstairs()
  local m = newModel('adventure red pokemon center narrow stairs', 3, 5, { { 644, 363, 643 }, { 680, 665, 681 }, { 680, 665, 681 }, { 664, 665, 666 }, { 672, 673, 674 } })
  local Z0, Z1, N, R = 16, 76, 6, 16
  m.mid = { 24, 0 }
  for i = 0, N - 1 do
    local za, zb, y = Z1 - (Z1 - Z0) * (i + 1) / N, Z1 - (Z1 - Z0) * i / N, R * (i + 1) / N
    for _, c in ipairs({ { 8, 16 }, { 16, 32 }, { 32, 40 } }) do
      sheet4(m, V(c[1], y, za, c[1], 40.2), V(c[2], y, za, c[2], 40.2), V(c[2], y, zb, c[2], 43.6), V(c[1], y, zb, c[1], 43.6))
      sheet4(m, V(c[1], y, zb, c[1], 44.4), V(c[2], y, zb, c[2], 44.4), V(c[2], y - R / N, zb, c[2], 47.4), V(c[1], y - R / N, zb, c[1], 47.4))
    end
    for _, x in ipairs({ 0, 40 }) do box(m, x, x + 8, 0, y + 7, za, zb, { x + 1, x + 7, 50, 58 }, { x + 1, x + 7, 34, 44 }, { x + 1, x + 7, 50, 58 }) end
  end
  for _, x in ipairs({ 0, 40 }) do box(m, x, x + 8, 0, 9, Z1, Z1 + 3, { x + 1, x + 7, 69, 75 }, { x + 1, x + 7, 69, 72 }, { x + 1, x + 7, 69, 75 }) end
  m.mid = { 24, 0 }
  sheet4(m, V(16, 32, 16, 16.2, 0.2), V(32, 32, 16, 31.8, 0.2), V(32, R, 16, 31.8, 12), V(16, R, 16, 16.2, 12))
  for _, x in ipairs({ 0, 32 }) do sheet4(m, V(x, 32, 16, x + 0.2, 0.2), V(x + 16, 32, 16, x + 15.8, 0.2), V(x + 16, 0, 16, x + 15.8, 15.8), V(x, 0, 16, x + 0.2, 15.8)) end
  return m
end
-- the counter's last cell behind the terminal (754): it stood up as a red pillar as tall as a wall
function placeholders.pccounterend()
  local m = newModel('adventure red pokemon center counter end', 1, 1, { { 754 } })
  box(m, 0.5, 15.2, 0, 16, 0, 16, { 2, 13, 6, 10 }, { 1, 14.5, 0.5, 11 }, { 14.2, 15.4, 2, 10 })
  return m
end
-- THE WIDE ROOM (MAP_G08_N14): a flight of four cells to a floor that runs the whole width
function placeholders.pcstairs_four()
  local m = newModel('adventure red pokemon center stairs, four wide', 4, 5, { { 656, 657, 657, 658 }, { 680, 665, 665, 681 }, { 680, 665, 665, 681 }, { 664, 665, 665, 666 }, { 672, 673, 673, 674 } })
  local Z0, Z1, N, R = 5, 77, 9, 32
  for i = 0, N - 1 do
    local za, zb, y = Z1 - (Z1 - Z0) * (i + 1) / N, Z1 - (Z1 - Z0) * i / N, R * (i + 1) / N
    m.mid = { 32, 0 }
    for x = 8, 48, 8 do
      sheet4(m, V(x, y, za, x, 40.2), V(x + 8, y, za, x + 8, 40.2), V(x + 8, y, zb, x + 8, 43.6), V(x, y, zb, x, 43.6))
      sheet4(m, V(x, y, zb, x, 44.4), V(x + 8, y, zb, x + 8, 44.4), V(x + 8, y - R / N, zb, x + 8, 47.4), V(x, y - R / N, zb, x, 47.4))
    end
    for _, x in ipairs({ 0, 56 }) do box(m, x, x + 8, 0, y + 8, za, zb, { x + 1, x + 7, 50, 60 }, { x + 1, x + 7, 34, 44 }, { x + 1, x + 7, 50, 60 }) end
  end
  for _, x in ipairs({ 0, 56 }) do box(m, x, x + 8, 0, 11, Z1, Z1 + 3, { x + 1, x + 7, 69, 75 }, { x + 1, x + 7, 69, 72 }, { x + 1, x + 7, 69, 75 }) end
  return m
end
function placeholders.pcbalcony_long()
  local m = newModel('adventure red pokemon center long balcony', 13, 4, { { 695, 695, 695, 695, 695, 695, 695, 695, 695, 695, 695, 695, 695 }, { 687, 687, 703, 687, 703, 687, 703, 687, 703, 687, 703, 687, 703 },
    { 643, 643, 644, 643, 644, 643, 644, 643, 644, 643, 644, 643, 644 }, { 651, 651, 652, 651, 652, 651, 652, 651, 652, 651, 652, 651, 652 } })
  local U = 32
  for i = 0, 12 do local x, k = i * 16, i == 0 and 1 or i
    m.mid = { x + 8, 0 }
    sheet4(m, V(x, U, 32.5, k * 16 + 0.2, 32.2), V(x + 16, U, 32.5, k * 16 + 15.8, 32.2), V(x + 16, 0, 32.5, k * 16 + 15.8, 63.8), V(x, 0, 32.5, k * 16 + 0.2, 63.8))
    for _, z in ipairs({ 32, 28 }) do m.mid = { x + 8, 30 }
      sheet4(m, V(x, U + 12, z, k * 16 + 0.2, 18.5), V(x + 16, U + 12, z, k * 16 + 15.8, 18.5), V(x + 16, U, z, k * 16 + 15.8, 31.5), V(x, U, z, k * 16 + 0.2, 31.5)) end
    sheet4(m, V(x, U + 12, 28, x + 0.2, 14), V(x + 16, U + 12, 28, x + 15.8, 14), V(x + 16, U + 12, 32, x + 15.8, 15.5), V(x, U + 12, 32, x + 0.2, 15.5))
  end
  return m
end
-- THE BIG HEALING MACHINE in front of that wall: a round white foot on four black legs, a column, a blue glass dome
function placeholders.pcmachine()
  local m = newModel('adventure red big healing machine', 3, 4, { { 768, 769, 770 }, { 776, 777, 778 }, { 784, 785, 786 }, { 792, 793, 794 } })
  local cx, cz = 22, 46
  local function turned(prof, r, u0, u1, v) lathe(m, cx, cz, prof, 14, function(x) return u0 + (u1 - u0) * math.max(0, math.min(1, (x - cx + r) / (2 * r))) end, v) end
  turned({ { 0, 15 }, { 5, 17 }, { 12, 17 }, { 16, 14 } }, 17, 10, 32, function(y) return 60 - y * 0.6 end)
  turned({ { 16, 14 }, { 17, 10 }, { 26, 10 } }, 14, 14.5, 29.5, function(y) return 41 - (y - 16) * 0.5 end)
  turned({ { 26, 10 }, { 28, 13 }, { 34, 13 } }, 13, 11, 34, function(y) return 28 - (y - 26) * 0.6 end)
  turned({ { 34, 12 }, { 40, 9.5 }, { 43, 5 }, { 44, 0 } }, 13, 14, 29, function(y) return 19 - (y - 34) * 1.4 end)
  for _, d in ipairs({ { -17, 9 }, { 17, 9 }, { -17, -9 }, { 17, -9 } }) do
    box(m, cx + d[1] - 3, cx + d[1] + 3, 0, 9, cz + d[2] - 3, cz + d[2] + 3, { 2.5, 6, 59, 63 }, { 2.5, 6, 58, 61 }, { 2.5, 6, 59, 63 })
  end
  return m
end
placeholders.pccushion_blue, placeholders.pccushion_yellow, placeholders.pcbalcony, placeholders.pcstairs_slim = cushion(748), cushion(749), balcony, slimstairs
-- A CAVE MOUTH (288 289 290 / 296 297 298): an arch of rock standing out of the cliff, a dark passage in it.  Its flanks carry on the
-- two terraces of the cliff beside it (the banks' own profile, so nothing opens at the joins).
placeholders.cavemouth = function()
  local m = newModel('adventure red cave mouth', 3, 2, { { 288, 289, 290 }, { 296, 297, 298 } }); m.mid = { 24, 12 }
  local prof = { { 0, 40 }, { 8, 40 }, { 16, 24 }, { 24, 24 }, { 32, 0 } }
  for _, f in ipairs({ { 0, 11 }, { 37, 48 } }) do
    for i = 1, #prof - 1 do
      local a, b = prof[i], prof[i + 1]
      sheet4(m, V(f[1], a[2], a[1], f[1], a[1]), V(f[2], a[2], a[1], f[2], a[1]), V(f[2], b[2], b[1], f[2], b[1]), V(f[1], b[2], b[1], f[1], b[1]))
      local x = f[1] == 0 and 0 or 48; local u, w = x == 0 and 1 or 41, x == 0 and 6 or 46      -- the outer side, seen where the cave stands free
      sheet4(m, V(x, a[2], a[1], u, 17), V(x, b[2], b[1], w, 17), V(x, 0, b[1], w, 27), V(x, 0, a[1], u, 27))
    end
  end
  for x = 0, 32, 16 do sheet4(m, V(x, 40, 0, 1, 16), V(x + 16, 40, 0, 9, 16), V(x + 16, 0, 0, 9, 27), V(x, 0, 0, 1, 27)) end
  local F, B, T = 27, 13, 36                         -- the front of the arch, the dark at its back, its crown
  local function Y(v) return T * (31 - v) / 31 end
  -- the crown runs back into the hill, its front edge rounded off
  sheet4(m, V(11, 40, 6, 17, 1), V(37, 40, 6, 31, 1), V(37, T, F - 4, 31, 5), V(11, T, F - 4, 17, 5))
  sheet4(m, V(11, T, F - 4, 11, 1), V(37, T, F - 4, 37, 1), V(35, Y(4), F, 35, 4), V(13, Y(4), F, 13, 4))
  for _, s in ipairs({ { 11, 13, 16, 20 }, { 37, 35, 32, 28 } }) do
    local o, e, i, c = s[1], s[2], s[3], s[4]
    sheet4(m, V(e, Y(4), F, e, 4), V(i, Y(4), F, i, 4), V(i, 0, F, i, 30), V(e, 0, F, e, 30))
    sheet4(m, V(o, T, F - 4, o, 1), V(e, Y(4), F, e, 4), V(e, 0, F, e, 30), V(o, 0, F - 4, o, 30))
    sheet4(m, V(o, T, F - 4, e, 3), V(o, 40, 6, i, 3), V(o, 0, 6, i, 28), V(o, 0, F - 4, e, 28))
    sheet3(m, V(i, Y(9), F, i, 8), V(c, Y(9), F, c, 8), V(i, Y(14), F, i, 8.9))
    -- the passage: its walls in the dark of the drawing's own outline
    local d = o == 11 and 14.2 or 33.2
    for _, z in ipairs({ F }) do both(m, V(i, Y(9), z, d, 24), V(i, 0, z, d, 27), V(i, 0, B, d + 0.6, 27)); both(m, V(i, Y(9), z, d, 24), V(i, 0, B, d + 0.6, 27), V(i, Y(9), B, d + 0.6, 24)) end
  end
  sheet4(m, V(16, Y(4), F, 16, 4), V(32, Y(4), F, 32, 4), V(32, Y(9), F, 32, 8), V(16, Y(9), F, 16, 8))
  sheet4(m, V(16, Y(9), B, 20, 13), V(32, Y(9), B, 28, 13), V(32, 0, B, 28, 22), V(16, 0, B, 20, 22))
  both(m, V(16, Y(9), F, 20, 13), V(32, Y(9), F, 28, 13), V(32, Y(9), B, 28, 18)); both(m, V(16, Y(9), F, 20, 13), V(32, Y(9), B, 28, 18), V(16, Y(9), B, 20, 18))
  sheet4(m, V(11, 0.4, B, 19, 25), V(37, 0.4, B, 29, 25), V(37, 0.4, 32, 29, 31), V(11, 0.4, 32, 19, 31))
  return m
end
-- A SMALL CAVE DOOR one cell wide (718 in the volcano's black rock, beside it the cliff 721; Seafoam's 758 and 753): a frame of the cliff
-- with the dark in it, its top running back into the hill
local function cavehole(cliff, door, dark)
  return function()
    local m = newModel('adventure red cave door', 1, 1, { { cliff, door } }); m.mid = { 8, 6 }
    local F, B, T, O = 15, 4, 21, 16
    sheet4(m, V(-1, 17, -1, 0, 0), V(17, 17, -1, 15.9, 0), V(16, T, 8, 15.9, 5), V(0, T, 8, 0, 5))
    sheet4(m, V(0, T, 8, 0, 1), V(16, T, 8, 15.9, 1), V(15, T - 2, F, 15.9, 4), V(1, T - 2, F, 0, 4))
    for _, q in ipairs({ { 0, 1, 3.5, 0, 3.5 }, { 16, 15, 12.5, 15.9, 12.5 } }) do
      local o, e, i, u, w = q[1], q[2], q[3], q[4], q[5]
      sheet4(m, V(e, T - 2, F, u, 2), V(i, T - 2, F, w, 2), V(i, 0, F + 0.5, w, 14), V(e, 0, F + 0.5, u, 14))
      sheet4(m, V(o, T, 8, u, 1), V(e, T - 2, F, w, 2), V(e, 0, F + 0.5, w, 14), V(o, 0, 8, u, 14))
      sheet4(m, V(o, 17, -1, u, 1), V(o, T, 8, w, 1), V(o, 0, 8, w, 14), V(o, 0, -1, u, 14))
      both(m, V(i, O, F, 20, dark), V(i, 0, F, 20, dark + 3), V(i, 0, B, 28, dark + 3)); both(m, V(i, O, F, 20, dark), V(i, 0, B, 28, dark + 3), V(i, O, B, 28, dark))
    end
    sheet4(m, V(3.5, T - 2, F, 3.5, 2), V(12.5, T - 2, F, 12.5, 2), V(12.5, O, F, 12.5, 6), V(3.5, O, F, 3.5, 6))
    sheet4(m, V(3.5, O, B, 20, dark), V(12.5, O, B, 28, dark), V(12.5, 0, B, 28, dark + 3), V(3.5, 0, B, 20, dark + 3))
    sheet4(m, V(0, 0.3, B, 18, dark), V(16, 0.3, B, 30, dark), V(16, 0.3, 16, 30, 15.5), V(0, 0.3, 16, 18, 15.5))
    return m
  end
end
placeholders.cavehole, placeholders.cavehole_snow = cavehole(721, 718, 3), cavehole(753, 758, 5)
-- the one-off buildings of Kanto's towns
for name, make in pairs(dofile('tools/adventure_red/voxel/buildings.lua').build({ newModel = newModel, V = V, sheet3 = sheet3, sheet4 = sheet4, band = band, lid = lid, box = box, both = both, lathe = lathe })) do placeholders[name] = make end
-- models with no placeholder (Phase 7): the authored file or nothing
for _, name in ipairs({ 'house', 'center', 'lab', 'boulder', 'ledge_w', 'ledge_m', 'ledge_e', 'mailbox', 'stairs', 'plaque',
                     'plant', 'tv', 'bed', 'stair_up', 'stairwell', 'pc', 'healer', 'pcdesk', 'pcstairs', 'pctable', 'pcterm' }) do
  local src = authored(name)
  if src then
    local f = assert(io.open(OUT .. '/models/' .. name .. '.setpiece.lua', 'wb'))
    f:write(src); f:close()
    print(('%s: authored model copied (%d bytes)'):format(name, #src))
  else
    print(('%s: NO authored model; patterns naming it place nothing'):format(name))
  end
end
for name, make in pairs(placeholders) do
  local src = name ~= 'tree' and authored(name)   -- (the tree of the drawing is a pointed fir: the older round one is left aside)
  if src then
    local f = assert(io.open(OUT .. '/models/' .. name .. '.setpiece.lua', 'wb'))
    f:write(src); f:close()
    print(('%s: authored model copied (%d bytes)'):format(name, #src))
  else
    local m = make()
    m.add, m.mid = nil, nil
    write(OUT .. '/models/' .. name .. '.setpiece.lua', HEADER, m)
    print(('%s: PLACEHOLDER, %d triangles'):format(name, #m.tris))
  end
end
-- THE SAME THING IN THE SECOND PRIMARY'S COLOURS: a model re-dressed tile for tile where both tilesets draw it in the same layout
local function redress(to, from, map, mirror)
  local f = assert(io.open(OUT .. '/models/' .. from .. '.setpiece.lua', 'rb')); local src = f:read('*a'); f:close()
  local m = assert(load(src))()
  for _, t in ipairs(m.tris) do for _, v in ipairs(t) do v[4] = assert(map[v[4]], from .. ' tile ' .. tostring(v[4])) end end
  if mirror then for _, t in ipairs(m.tris) do
    for _, v in ipairs(t) do v[1], v[5] = m.footprint.w * 16 - v[1], 16 - v[5] end
    t[2], t[3] = t[3], t[2]
  end end
  write(OUT .. '/models/' .. to .. '.setpiece.lua', HEADER, m)
  print(('%s: %s re-dressed, %d triangles'):format(to, from, #m.tris))
end
-- the flight of the gate houses' upper floors, and the ship's, which climbs the other way: the same drawing mirrored
redress('stair_gate', 'stair_up', { [46] = 694, [47] = 695, [54] = 697, [55] = 55, [62] = 698, [63] = 63 })
redress('stair_ship', 'stair_up', { [46] = 671, [47] = 670, [54] = 679, [55] = 678, [62] = 687, [63] = 686 }, true)
redress('boulder2', 'boulder', { [48] = 37, [56] = 29, [725] = 29 })
redress('cavemouth2', 'cavemouth', { [288] = 61, [289] = 62, [290] = 63, [296] = 69, [297] = 70, [298] = 71 })
redress('cavemouth_red', 'cavemouth', { [288] = 749, [289] = 750, [290] = 751, [296] = 757, [297] = 758, [298] = 759 })
redress('bed_cabin', 'bed', { [651] = 672, [652] = 674, [653] = 675, [659] = 680, [660] = 682, [661] = 684 })
redress('bed_inn', 'bed', { [651] = 691, [652] = 692, [653] = 693, [659] = 699, [660] = 700, [661] = 701 })
redress('bed_light', 'bed', { [651] = 680, [652] = 652, [653] = 682, [659] = 675, [660] = 676, [661] = 677 })
redress('mailbox2', 'mailbox', { [97] = 215, [96] = 223 })
redress('stairs2', 'stairs', { [307] = 232, [308] = 233, [309] = 234 })
redress('plaque2', 'plaque', { [88] = 332 })
redress('center2', 'center', { [144] = 123, [159] = 124, [146] = 125, [152] = 131, [153] = 132, [154] = 133, [160] = 139, [161] = 140, [162] = 140, [163] = 140, [164] = 141,
  [168] = 147, [169] = 148, [170] = 149, [171] = 150, [172] = 151, [176] = 155, [177] = 156, [178] = 157, [179] = 158, [180] = 159 })
redress('martroof2', 'martroof', { [156] = 164, [143] = 165, [138] = 166, [151] = 167, [139] = 172, [140] = 173, [141] = 174, [142] = 175, [147] = 180, [148] = 181,
  [149] = 182, [150] = 183, [155] = 188, [8] = 189, [157] = 190, [158] = 191 })
local function same(t) return setmetatable(t, { __index = function(_, k) return k end }) end
redress('searock_grey1', 'searock', { [486] = 317, [487] = 318, [494] = 325, [495] = 326 })
redress('searock_grey2', 'searock', { [486] = 278, [487] = 279, [494] = 286, [495] = 287 })
redress('mound_cliff', 'mound', { [32] = 5, [33] = 7, [312] = 21, [313] = 23 })
redress('house2_shut', 'house2', same({ [214] = 333 }))
redress('house_shut', 'house', same({ [457] = 458 }))
for name, id in pairs({ boulder_dark = 696, boulder_crystal = 656, boulder_fire = 670, boulder_tunnel = 663, boulder_moss = 671, boulder_snow = 704, boulder_ice = 802, boulder_teal = 846,
                        boulder_wood = 679, boulder_a = 679, boulder_b = 747, boulder_c = 680, boulder_gym = 605 }) do
  redress(name, 'boulder', { [48] = id, [56] = id, [725] = id })
end
