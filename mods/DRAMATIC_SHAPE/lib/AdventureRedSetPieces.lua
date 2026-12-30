-- AdventureRedSetPieces: authored MODELS standing where Adventure Red draws a
-- recurring thing (a tree, a bush), in place of the slab the volume pass
-- would raise there.  ADVENTURE RED ONLY: every entry point answers nothing
-- unless `GameVersion.get() == "adventure_red"` and the Adventure Red profile
-- carries `setpieces.lua`, so FireRed and Emerald never reach a line of it.
--
-- THE PROFILE (mods/DRAMATIC_SHAPE/data/adventure_red/;
-- written by tools/adventure_red/voxel/gen_setpieces.lua):
--   setpieces.lua                 patterns, keyed by PRIMARY tileset hex
--   models/<name>.setpiece.lua    { footprint = {w,h}, tris = { {v,v,v}, ... } }
--                                 v = { x, y, z, metatile, px, py }
--
-- TWO PHASES, exactly the paling's (`Structures.buildGen3Palings`):
--   "claim"  early -- after the terrace passes, before the cylinders and the
--            region flood -- marks the placement's cells `S.setpiece`, `S.skip`
--            and paints them with the commonest flat ground beside them, so
--            neither the lathe nor `buildVolume` ever models them again;
--   "stand"  last -- after every pass that decides a height -- puts each model
--            on the floor the mesher paints under its footprint
--            (`Structures.stampGround`) and emits it into `S.objectQuads`.
-- Collision, warps, scripts and encounters are never read or written.
local V = ...
local M = {}

local function isAdventureRed()
  local ok, GameVersion = pcall(require, "src.core.GameVersion")
  return ok and GameVersion and GameVersion.get and GameVersion.get() == "adventure_red"
end

M.active = isAdventureRed

-- ---- profile ------------------------------------------------------------
local profile, profileTried = nil, false
local function loadProfile()
  if profileTried then return profile end
  profileTried = true
  if not isAdventureRed() then return nil end
  local ok, t = pcall(V.data, "setpieces")
  profile = (ok and type(t) == "table" and type(t.primaries) == "table") and t or nil
  return profile
end

local models = {}
--- Forget the profile and every model (a pack registered its own).
function M.reset()
  profile, profileTried = nil, false
  models = {}
end
local function loadModel(name)
  local hit = models[name]
  if hit ~= nil then return hit or nil end
  local rel = ("data/adventure_red/models/%s.setpiece.lua"):format(tostring(name))
  local src = (V.profileRead and V.profileRead(rel)) or (V.mod and V.mod:read(rel))
  local m = nil
  if src then
    local chunk = load(src, "@" .. tostring(V.path) .. "/" .. rel)
    local ok, t = pcall(chunk or error)
    if ok and M.validModel(t) then m = t end
  end
  models[name] = m or false
  return m
end

--- A model is usable when every triangle's three texels sit in ONE 8x8 tile
--- of ONE metatile (the baked atlas does not store a metatile's four tiles
--- side by side, so a triangle spanning two would smear an unrelated tile).
--- A malformed model is refused whole, never half drawn.  Pure; the headless
--- test asks it too.
function M.validModel(m)
  if type(m) ~= "table" or type(m.tris) ~= "table" or type(m.footprint) ~= "table" then
    return false, "shape"
  end
  for i, t in ipairs(m.tris) do
    if type(t) ~= "table" or #t ~= 3 then return false, "tri " .. i end
    local mt = t[1][4]
    local lo = { math.huge, math.huge }
    local hi = { -math.huge, -math.huge }
    for j = 1, 3 do
      local v = t[j]
      if type(v) ~= "table" or #v ~= 6 or v[4] ~= mt then return false, "tri " .. i end
      for a = 1, 2 do
        local p = v[4 + a]
        if type(p) ~= "number" or p < 0 or p > 16 then return false, "texel " .. i end
        lo[a], hi[a] = math.min(lo[a], p), math.max(hi[a], p)
      end
    end
    for a = 1, 2 do
      -- one 8px tile: the closed range [8q, 8q + 8] for some q
      local q = math.floor(lo[a] / 8)
      if q > 1 then q = 1 end
      if hi[a] > q * 8 + 8 + 1e-6 then return false, "crosses tile " .. i end
    end
  end
  return true
end

--- The patterns for a tileset pair id (`TILESET_<primary>_<secondary>`), and
--- the set of plain-meadow metatiles a claimed cell may be painted with (nil
--- when the profile states none).
function M.patternsFor(tilesetId, prof)
  prof = prof or loadProfile()
  if not (prof and tilesetId) then return nil end
  local hex, sec = tostring(tilesetId):match("^TILESET_(%x+)_(%x+)")
  local p = hex and prof.primaries[hex]
  if not (p and type(p.setpieces) == "table" and #p.setpieces > 0) then return nil end
  local floor = nil
  if type(p.floor) == "table" and #p.floor > 0 then
    floor = {}
    for _, id in ipairs(p.floor) do floor[id] = true end
  end
  -- a pattern naming `secondary` ids (an interior primary is shared by four pairs, whose
  -- secondary ids mean different things) applies only on the pairs it lists
  local list = p.setpieces
  for _, pat in ipairs(list) do
    if pat.secondary then
      list = {}
      for _, q in ipairs(p.setpieces) do
        local ok = q.secondary == nil
        for _, s in ipairs(q.secondary or {}) do if s == sec then ok = true end end
        if ok then list[#list + 1] = q end
      end
      break
    end
  end
  if #list == 0 then return nil end
  return list, floor, floor and p.floor[1] or nil
end

-- id list -> set, memoised on the list itself
local setOf = setmetatable({}, { __mode = "k" })
local function asSet(list)
  local s = setOf[list]
  if s then return s end
  s = {}
  for _, id in ipairs(list) do s[id] = true end
  setOf[list] = s
  return s
end

--- Every placement in the cell range [cx0..cx1] x [cy0..cy1].  PURE: no
--- engine, no pixels -- `metaAt(cx, cy)` answers the metatile id (nil off the
--- analysed range).  Scan order is north to south, west to east, patterns in
--- list order, and a cell claimed once is never claimed again, so claims
--- never overlap by construction (the test checks it anyway).
--- Returns { { pattern, ax, ay, ox, oy, cells = { {cx,cy}, ... } }, ... },
--- and the claim map { [cy * 8192 + cx] = placement index }.
--- A pattern marked `remnant` is swept only after every other pattern has
--- claimed what it can (a top row is scanned before its tree's anchor, so a
--- one-cell catch-all in the first sweep would steal it).
function M.find(list, metaAt, cx0, cx1, cy0, cy1)
  local out, owner = {}, {}
  local function matches(pat, cx, cy)
    for _, mc in ipairs(pat.match) do
      local m = metaAt(cx + mc[1], cy + mc[2])
      if not (m and asSet(mc[3])[m]) then return false end
    end
    -- `avoid`: cells that must NOT hold any of the ids (a ridge beside a terrace's
    -- flower edge keeps the volume pass: the terrace needs its wall)
    if pat.avoid then
      for _, ac in ipairs(pat.avoid) do
        local m = metaAt(cx + ac[1], cy + ac[2])
        if m and asSet(ac[3])[m] then return false end
      end
    end
    return true
  end
  for sweep = 1, 2 do
    for cy = cy0, cy1 do
      for cx = cx0, cx1 do
        for _, pat in ipairs(list) do
          if (sweep == 2) == (pat.remnant == true)
             and not (sweep == 2 and owner[cy * 8192 + cx] ~= nil)
             and matches(pat, cx, cy) then
            local p = { pattern = pat, ax = cx, ay = cy,
                        ox = cx + (pat.origin and pat.origin[1] or 0),
                        oy = cy + (pat.origin and pat.origin[2] or 0), cells = {} }
            out[#out + 1] = p
            for _, cc in ipairs(pat.claim) do
              local x, y = cx + cc[1], cy + cc[2]
              local k = y * 8192 + x
              local m = metaAt(x, y)
              if owner[k] == nil and m and asSet(cc[3])[m] then
                owner[k] = #out
                p.cells[#p.cells + 1] = { x, y }
              end
            end
            break
          end
        end
      end
    end
  end
  return out, owner
end

--- THE EDITOR HAS THE LAST WORD.  A placement is released -- dropped whole, its
--- cells back to the volume pass -- when the map editor's Voxels tab overrode any
--- of the cells it would claim: per cell (`def.voxelEdits["cx,cy"]`) or per 8px
--- tile (`def.voxelTileEdits["tx,ty"]`).  Pure.
function M.releaseEdited(placed, def)
  local cellEd = def and def.voxelEdits
  local tileEd = def and def.voxelTileEdits
  if not (cellEd or tileEd) then return placed, 0 end
  local kept, dropped = {}, 0
  for _, p in ipairs(placed) do
    local edited = false
    for _, c in ipairs(p.cells) do
      if cellEd and cellEd[c[1] .. "," .. c[2]] then edited = true; break end
      if tileEd then
        for dy = 0, 1 do
          for dx = 0, 1 do
            if tileEd[(c[1] * 2 + dx) .. "," .. (c[2] * 2 + dy)] then edited = true end
          end
        end
        if edited then break end
      end
    end
    if edited then dropped = dropped + 1 else kept[#kept + 1] = p end
  end
  return kept, dropped
end

-- ---- the build --------------------------------------------------------------
-- Shading by the face's normal, on the same scale as the paling's
-- (top 1.0, south 1.0, side 0.78, north 0.68) so a model sits in the same light.
local function shadeOf(a, b, c)
  local ux, uy, uz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
  local vx, vy, vz = c[1] - a[1], c[2] - a[2], c[3] - a[3]
  local nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
  local l = math.sqrt(nx * nx + ny * ny + nz * nz)
  if l <= 0 then return 0.85 end
  nx, ny, nz = nx / l, ny / l, nz / l
  -- a lathe's winding is not guaranteed outward; the lit side is the one
  -- facing up/south either way
  if ny < 0 then ny = -ny * 0.4 end
  local s = 0.78 + 0.22 * ny + 0.12 * nz - 0.04 * math.abs(nx)
  return math.max(0.6, math.min(1.0, s))
end

-- THE MODEL AS EMIT UNITS, worked out once per model.  The exporter clips
-- each triangle on the 8 px art grid and fans the piece from its first
-- corner, so a four-sided piece arrives as (a,b,c) then (a,c,d) -- which is
-- exactly the pair of triangles the mesher cuts a quad into.  Rejoined, the
-- piece rides the stream as ONE quad instead of two quads with a repeated
-- corner: half the vertices for the same surface.
local function sameV(a, b)
  for i = 1, 6 do if a[i] ~= b[i] then return false end end
  return true
end
local function tileOf(t)
  return math.min(1, math.floor(math.min(t[1][5], t[2][5], t[3][5]) / 8)),
         math.min(1, math.floor(math.min(t[1][6], t[2][6], t[3][6]) / 8))
end
local function unitsOf(m)
  if m._units then return m._units end
  local units, i, tris = {}, 1, m.tris
  while i <= #tris do
    local t = tris[i]
    local qx, qy = tileOf(t)
    local n = tris[i + 1]
    if n and sameV(n[1], t[1]) and sameV(n[2], t[3]) and n[1][4] == t[1][4] then
      local nx, ny = tileOf(n)
      if nx == qx and ny == qy then
        units[#units + 1] = { t[1], t[2], t[3], n[3], qx = qx, qy = qy }
        i = i + 2
        goto continue
      end
    end
    units[#units + 1] = { t[1], t[2], t[3], qx = qx, qy = qy }
    i = i + 1
    ::continue::
  end
  m._units = units
  return units
end

-- HILLS DRAWN AS CONTOURS WITH GROUND BETWEEN THEM (Seafoam's snow, Cinnabar's volcano).  `cfg`: `flat` the ground, `line` the cliffs,
-- `steps` the flights; every other tile is floor at 0.  Answers { [cy * 8192 + cx] = height }.
--   `count`: a cell is as high as the number of lines between it and the nearest floor (nested rings).
--   otherwise the lines fade out at one end, where the ground runs up: each says which side of it is the higher (`west`: a left wall, lower
--   to the west; `east`; `south`: a front), and the heights are the ones that agree with all of them best, evenly in between.
local NEAR4 = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
function M.hills(cfg, W, H, metaAt)
  local F, L, T = asSet(cfg.flat), asSet(cfg.line), asSet(cfg.steps or {})
  local STEP = cfg.step
  local kind, cells = {}, {}
  for y = 0, H - 1 do for x = 0, W - 1 do
    local m = metaAt(x, y)
    if F[m] or L[m] or T[m] then
      local k = y * 8192 + x
      kind[k] = F[m] and 1 or 2
      cells[#cells + 1] = k
    end
  end end
  local h = {}
  if cfg.count then
    local now, z = {}, {}
    for y = 0, H - 1 do for x = 0, W - 1 do if not kind[y * 8192 + x] then z[y * 8192 + x] = 0; now[#now + 1] = { x, y } end end end
    local lv = 0
    while #now > 0 do
      local nxt, i = {}, 1
      while now[i] do
        local x, y = now[i][1], now[i][2]; i = i + 1
        if z[y * 8192 + x] == lv then
          for dy = -1, 1 do for dx = -1, 1 do
            local ax, ay = x + dx, y + dy
            local nk = ay * 8192 + ax
            if ax >= 0 and ay >= 0 and kind[nk] then
              local c = kind[nk] == 1 and lv or lv + 1
              if z[nk] == nil or c < z[nk] then
                z[nk] = c
                if c == lv then now[#now + 1] = { ax, ay } else nxt[#nxt + 1] = { ax, ay } end
              end
            end
          end end
        end
      end
      now, lv = nxt, lv + 1
    end
    -- (a line with one level on both sides is a soft crest: see MOUNTAINS IN TERRACES)
    local function at(x, y) return z[math.max(0, math.min(H - 1, y)) * 8192 + math.max(0, math.min(W - 1, x))] or 0 end
    for _, k in ipairs(cells) do
      local x, y = k % 8192, math.floor(k / 8192)
      local own, held = at(x, y), 0
      for sy = -1, 1, 2 do for sx = -1, 1, 2 do held = math.max(held, math.min(own, at(x + sx, y), at(x, y + sy), at(x + sx, y + sy))) end end
      h[k] = math.min(cfg.top or 120, math.min(own, held + 0.5) * STEP)
    end
    return h, kind
  end
  local west, east, south = asSet(cfg.west), asSet(cfg.east), asSet(cfg.south)
  local function rise(m, dx, dy)
    return ((dx == -1 and west[m]) or (dx == 1 and east[m]) or (dy == 1 and south[m])) and STEP or 0
  end
  local nb = {}
  for i, k in ipairs(cells) do
    local x, y = k % 8192, math.floor(k / 8192)
    local l, m = {}, metaAt(x, y)
    for _, d in ipairs(NEAR4) do
      local ax, ay = x + d[1], y + d[2]
      if ax >= 0 and ay >= 0 and ax < W and ay < H then
        local nk = ay * 8192 + ax
        l[#l + 1] = nk
        l[#l + 1] = rise(m, d[1], d[2]) - (kind[nk] and rise(metaAt(ax, ay), -d[1], -d[2]) or 0)
        l[#l + 1] = (kind[k] == 2 or kind[nk] == 2) and 6 or 1
      end
    end
    nb[i], h[k] = l, 0
  end
  local n = #cells
  for it = 1, 160 do
    local a, b, st = 1, n, 1
    if it % 2 == 0 then a, b, st = n, 1, -1 end
    for i = a, b, st do
      local l, sum, w = nb[i], 0, 0
      for j = 1, #l, 3 do sum = sum + l[j + 2] * ((h[l[j]] or 0) + l[j + 1]); w = w + l[j + 2] end
      if w > 0 then local k = cells[i]; h[k] = h[k] + 1.7 * (math.max(0, sum / w) - h[k]) end
    end
  end
  for _, k in ipairs(cells) do h[k] = math.max(0, math.min(cfg.top or 120, h[k])) end
  return h, kind
end

-- THE ROCK OF EACH SHEET.  Both outdoor primaries draw the same mountains with their own numbers, and some secondaries add a rock of their own:
-- `flat` = rock that is no line (level with what it touches), `soft` = snow that may also lie on the plain ground, `top` = the flat rock of a
-- family (a line tile's own number tells which), `step` / `railL` / `railR` = the stone flights, `face` = plain rock for a flight's cheeks.
local rockMemo = {}
local function rockSheet(map)
  local id = tostring(map.tileset and map.tileset.id)
  if rockMemo[id] then return rockMemo[id] end
  local new, sec = id:find("TILESET_08C7BF4", 1, true) ~= nil, id:match("_(%x+)$")
  local r = new and { flat = { 14, 31 }, face = 14, step = { 233 }, railL = { 232 }, railR = { 234 } }
                or { flat = { 321, 77, 729 }, face = 321, step = { 308 }, railL = { 307 }, railR = { 309 } }
  local own = sec == "02D4D94" and 827 or new and (sec == "02D4B6C" and 739 or sec == "02D4E24" and 671) or nil
  local function add(k, l) for _, v in ipairs(l) do r[k][#r[k] + 1] = v end end
  r.soft = {}
  if sec == "02D4D94" then add("flat", new and { 827, 846, 871, 875, 879 } or { 827, 846 }); add("step", { 851 }); add("railL", { 850 }); add("railR", { 852 })
  elseif new and sec == "02D4B6C" then add("flat", { 739, 735 }); add("railL", { 760 }); add("railR", { 761 })
  elseif new and sec == "02D4E24" then r.soft = { 671, 672, 673, 680, 681, 690, 704, 759, 810, 811 }; add("flat", r.soft) end
  for _, k in ipairs({ "flat", "soft", "step", "railL", "railR" }) do r[k] = asSet(r[k]) end
  r.outdoor = new or id:find("TILESET_02D4A94", 1, true) ~= nil
  r.topOf = function(mt) if (mt or 0) < 640 then return r.face end; return own end
  rockMemo[id] = r
  return r
end

--- `S`, `map`, the build's 8px-tile range, and the phase ("claim" | "stand").
--- `ctx` carries the Structures helpers this module may not reach itself:
---   keyOf(tx, ty), geom = { perRow, atlasW, atlasH }, metaAt(cx, cy),
---   stampGround(tx, ty), dirs4, log(fmt, ...)
function M.build(S, map, x0, x1, y0, y1, phase, ctx)
  if not (S and S.isGen3) then return end
  local list, floor, floorFirst = M.patternsFor(map.tileset and map.tileset.id)
  if not list then return end
  local keyOf = ctx.keyOf
  if phase == "claim" then
    local cx0, cx1 = math.floor(x0 / 2), math.floor(x1 / 2)
    local cy0, cy1 = math.floor(y0 / 2), math.floor(y1 / 2)
    -- THE RING ONLY WHERE STRUCTURES BUILT ONE.  The border patch is tiled
    -- round a map whose border block the 2D renderer draws (every imported
    -- Adventure Red map, the INDOOR-typed scene MAP_G04_N04 included); where
    -- it is black void there are no ring shapes, and nothing is placed there.
    if S.shapeAt[keyOf(-1, -1)] == nil then
      cx0, cx1 = math.max(cx0, 0), math.min(cx1, map.def.width - 1)
      cy0, cy1 = math.max(cy0, 0), math.min(cy1, map.def.height - 1)
    end
    local function metaAt(cx, cy)
      if cx < cx0 or cx > cx1 or cy < cy0 or cy > cy1 then return nil end
      return ctx.metaAt(cx, cy)
    end
    -- the hills' own patterns are for the open air (the caves share the tiles)
    local hillCfg
    do
      local kept = {}
      for _, pat in ipairs(list) do
        if not pat.hills then kept[#kept + 1] = pat
        elseif S.outdoor then
          kept[#kept + 1] = pat
          if type(pat.hills) == "table" then hillCfg = pat.hills end
        end
      end
      list = kept
    end
    local hillAt = hillCfg and M.hills(hillCfg, map.def.width, map.def.height, ctx.metaAt) or {}
    -- (`dry`: grass read as water because a pool lies beside it: dry again before anything is matched, or its flowers drown)
    for _, q in ipairs(list) do
      if q.dry then
        local dry, land = asSet(q.dry), nil
        for _, sh in pairs(S.shapeAt) do if sh.class == "ground" and sh.flat and (sh.h or 0) == 0 and (sh.base or 0) == 0 then land = sh; break end end
        for y = 0, map.def.height - 1 do for x = 0, map.def.width - 1 do
          local k0 = keyOf(x * 2, y * 2)
          if land and dry[ctx.metaAt(x, y)] and S.shapeAt[k0] and S.shapeAt[k0].class == "water" then
            for d = 0, 3 do local tk = keyOf(x * 2 + d % 2, y * 2 + math.floor(d / 2)); S.shapeAt[tk] = land end
          end
        end end
      end
    end
    local placed = M.find(list, metaAt, cx0, cx1, cy0, cy1)
    placed = M.releaseEdited(placed, map.def)
    -- NO ROCK HIDES A FOOTBRIDGE.  A cliff that falls away under a deck was read as one that climbs in front of it, and stood 48 high
    -- between the eye and whoever crossed (Rind Island's nest).  In the later maps' sheet it lies level, the plank ends with it.
    local elev = map.def.elevationCells
    if elev and tostring(map.tileset and map.tileset.id):find("TILESET_08C7BF4", 1, true) then
      local W, H, coll = map.def.width, map.def.height, map.def.collisionCells or {}
      local ROCK, taken = asSet({ 506, 778, 15, 14, 13, 22, 21, 23, 293 }), {}
      for _, p in ipairs(placed) do for _, c in ipairs(p.cells) do taken[c[2] * 8192 + c[1]] = true end end
      local pat = { name = "deckrock", flat = true, shut = true }
      for i = 1, W * H do
        local m = elev[i] == 4 and coll[i] == 0 and ctx.metaAt((i - 1) % W, math.floor((i - 1) / W))
        if m == 504 or m == 505 then
          for j = #placed, 1, -1 do local p = placed[j]      -- (the mountain rule gives those cells up)
            if p.pattern.mass and #p.cells == 1 and p.ax == (i - 1) % W and p.ay > math.floor((i - 1) / W) then
              local free = true
              for y = math.floor((i - 1) / W) + 1, p.ay do free = free and coll[y * W + p.ax + 1] ~= 0 and ROCK[ctx.metaAt(p.ax, y)] end
              if free then taken[p.ay * 8192 + p.ax] = nil; table.remove(placed, j) end
            end
          end      -- (planks: a plateau of rock has the same level number)
          local x, y = (i - 1) % W, math.floor((i - 1) / W) + 1
          while y < H and coll[y * W + x + 1] ~= 0 and ROCK[ctx.metaAt(x, y)] and not taken[y * 8192 + x] do
            taken[y * 8192 + x] = true
            placed[#placed + 1] = { pattern = pat, ax = x, ay = y, ox = x, oy = y, cells = { { x, y } } }
            y = y + 1
          end
        end
      end
    end
    -- `upright` patterns (a flower bed the volume pass stood up as a wall): kept only
    -- where the cell was really built upright; a flat flower bed is left alone
    do
      local kept = {}
      for _, p in ipairs(placed) do
        local keep = true
        -- (`rows`: only on that map, and only from that row down)
        if p.pattern.rows and p.ay < (p.pattern.rows[tostring(map.id)] or math.huge) then goto next end
        if p.pattern.upright then
          local sh = S.shapeAt[keyOf(p.ax * 2, p.ay * 2)]
          if p.pattern.shut then
            local x, y = p.ax, p.ay
            if x < 0 or y < 0 or x >= map.def.width or y >= map.def.height or (map.def.collisionCells or {})[y * map.def.width + x + 1] == 0 then goto next end
          end
          keep = p.pattern.shut or sh ~= nil and (sh.flat ~= true or (p.pattern.open and (sh.h or 0) ~= 0)) and sh.class ~= "void" and sh.class ~= "water"
        end
        if keep and p.pattern.thin then
          -- a ridge, not a mountain: no 2 x 2 block of rock has this cell in it (rock off the map is the edge cell beside it)
          local MW, MH, coll = map.def.width, map.def.height, map.def.collisionCells or {}
          local ids = asSet(p.pattern.match[1][3])
          local function rock(x, y)
            x, y = math.max(0, math.min(MW - 1, x)), math.max(0, math.min(MH - 1, y))
            local m = ctx.metaAt(x, y)
            return m and (ids[m] or p.pattern.thin[m]) and coll[y * MW + x + 1] ~= 0
          end
          local x, y = p.ax, p.ay
          for _, d in ipairs({ { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do
            if rock(x + d[1], y) and rock(x, y + d[2]) and rock(x + d[1], y + d[2]) then keep = false end
          end
          if x < 0 or y < 0 or x >= MW or y >= MH then keep = false end
          -- (`mass`: the same tiles as a mountain, where they are no ridge: see MOUNTAINS IN TERRACES)
          if keep then p.low = not p.pattern.top[ctx.metaAt(x, y)] or nil end
          if p.pattern.mass and not p.low then keep = x >= 0 and y >= 0 and x < MW and y < MH end
        end
        if p.pattern.hills then
          local x, y = p.ax, p.ay
          p.z = x >= 0 and y >= 0 and x < map.def.width and y < map.def.height and (hillAt[y * 8192 + x] or (p.pattern.always and 0)) or nil
          -- (level ground at the foot of the hill stays ordinary ground)
          keep = p.z ~= nil and (p.z > 0.5 or p.pattern.rock or p.pattern.always or p.pattern.bank.steps) and true or false
        end
        if keep then kept[#kept + 1] = p end
        ::next::
      end
      placed = kept
    end
    S.setpiece = S.setpiece or {}
    S.setpieces = {}
    S.bankCells = {}      -- [cy * 8192 + cx] = { mt, lift }: the cliff-ridge cells (see "stand")
    local W, H = map.def.width, map.def.height
    local body, ring, cells = 0, 0, 0
    local likeMemo = {}
    -- EVERY CLAIM FIRST, THEN THE PAINT.  A claimed cell is painted with the
    -- ground beside it, and a tree's own top row is a FLAT cell drawn with
    -- the crown's tip: voted on while its neighbours were still unclaimed,
    -- the tip won and lay on the floor beside every tree as a flat patch of
    -- crown.  So the vote below never counts a claimed cell.
    local accepted = {}
    for _, p in ipairs(placed) do
      -- a pattern with no model (the edge remnant) claims and paints only;
      -- one whose model failed to load claims nothing, so the map keeps
      -- whatever it had rather than losing the tree altogether
      local m = p.pattern.model and loadModel(p.pattern.model) or nil
      if (m or not p.pattern.model) and #p.cells > 0 then
        accepted[#accepted + 1] = p
        for _, c in ipairs(p.cells) do
          for dy = 0, 1 do
            for dx = 0, 1 do
              local tk = keyOf(c[1] * 2 + dx, c[2] * 2 + dy)
              S.setpiece[tk] = p.pattern.name or true   -- (the pattern's name: Structures.stampGround tells trees from buildings)
              S.skip[tk] = true
            end
          end
          cells = cells + 1
        end
        if p.pattern.bank then
          -- a BANK pattern has no model: its cells become sloped ground in "stand"
          for _, c in ipairs(p.cells) do
            local blank
            if p.pattern.blank then
              -- (a tile the drawing leaves empty: the level ground beside it)
              local flat = asSet(hillCfg.flat)
              for _, d in ipairs({ { -1, 0 }, { 1, 0 }, { 0, 1 }, { 0, -1 } }) do
                local m2 = ctx.metaAt(c[1] + d[1], c[2] + d[2])
                if m2 and m2 ~= 0 and flat[m2] and (blank == nil or m2 == 671 or m2 == 651) then blank = m2 end
              end
            end
            S.bankCells[c[2] * 8192 + c[1]] = { mt = blank or p.pattern.bank.mt or (p.pattern.wet and p.pattern.wet[ctx.metaAt(c[1], c[2])]) or ctx.metaAt(c[1], c[2]), lift = p.pattern.bank.lift or 0,
                                                 ledge = p.pattern.bank.ledge, name = p.pattern.name,
                                                 mesa = p.pattern.bank.mesa, low = p.low, steps = p.pattern.bank.steps, side = p.pattern.bank.side,
                                                 mouth = p.pattern.bank.mouth, z = p.z, hill = p.z ~= nil }
          end
          -- (a drawn border stands on the ground: the wall it was read as is 48 or 64 high, and what lies past the map's edge took that)
          if p.low then
            for _, c in ipairs(p.cells) do for dy = 0, 1 do for dx = 0, 1 do
              local tk = keyOf(c[1] * 2 + dx, c[2] * 2 + dy)
              if S.shapeAt[tk] then
                local nu = {}
                for k2, v2 in pairs(S.shapeAt[tk]) do nu[k2] = v2 end
                nu.base, nu.h = 0, 0
                S.shapeAt[tk], S.runs[tk] = nu, nil
              end
            end end end
          end
          -- (`rock`: a loose rock lying on a plateau: the plateau's own cell, with the model on it)
          if p.pattern.rock and m then S.setpieces[#S.setpieces + 1] = { model = m, name = p.pattern.name, ox = p.ox, oy = p.oy, onMesa = p.pattern.bank.mesa, mouth = p.pattern.bank.mouth } end
          body = body + 1
        end
        if m and not p.pattern.rock then
          local inBody = p.ax >= 0 and p.ay >= 0 and p.ax < W and p.ay < H
          S.setpieces[#S.setpieces + 1] = { model = m, name = p.pattern.name,
                                            ox = p.ox, oy = p.oy, walk = p.pattern.walk, upper = p.pattern.upper,
                                            ring = not inBody }
          p.sp = S.setpieces[#S.setpieces]
          if inBody then body = body + 1 else ring = ring + 1 end
        end
      end
    end
    -- the flights on a hill run between the ground at their two ends
    for k, c in pairs(S.bankCells) do
      if c.hill and c.steps then
        local a, b = k, k
        while (S.bankCells[a - 8192] or {}).steps do a = a - 8192 end
        while (S.bankCells[b + 8192] or {}).steps do b = b + 8192 end
        c.ends = { hillAt[a - 8192] or 0, hillAt[b + 8192] or 0 }
        c.z = math.min(c.ends[1], c.ends[2])
      end
    end
    -- the map's own commonest flat ground, claims excluded: the last resort
    -- for a claimed cell with no flat ground near it (inside a forest)
    local mapGround, gn, gv = nil, 0, {}
    for k, s in pairs(S.shapeAt) do
      if s and s.flat and s.class == "ground" and not S.setpiece[k] then
        local t = S.tileAt[k]
        if t and (not floor or floor[math.floor(t / 4)]) then
          gv[t] = (gv[t] or 0) + 1
          if gv[t] > gn then mapGround, gn = t, gv[t] end
        end
      end
    end
    -- ...and where nothing on the map is plain ground (the cyber grids), its commonest walkable tile
    if not mapGround and not S.outdoor then
      for cy = 0, (map.def.height or 0) - 1 do for cx = 0, (map.def.width or 0) - 1 do
        local okW, wk = pcall(map.isWalkableCell, map, cx, cy)
        local t = okW and wk and not S.setpiece[keyOf(cx * 2, cy * 2)] and S.tileAt[keyOf(cx * 2, cy * 2)]
        if t then
          gv[t] = (gv[t] or 0) + 1
          if gv[t] > gn then mapGround, gn = t, gv[t] end
        end
      end end
    end
    -- a map with none of the primary's plain ground on it at all (an island of conifers on sand, Orange's shores) still
    -- grows its trees on meadow: the first id of the list.  Without it the cells had no floor and the sky showed through.
    local meadow = not mapGround and floorFirst
    -- A BOULDER, A STALAGMITE OR A CRYSTAL ON TOP OF A CAVE'S ROCK (the group it lies in is shut in by rock on every side): its cells are
    -- rock like the rest, and it stands on that. Claimed like one on the floor it became a pit in the rock with the thing at the bottom.
    if not S.outdoor then
      local ON_ROCK = { boulder = true, stalagmite = true, crystal = true }
      local rockAt = {}
      for _, p in ipairs(accepted) do if ON_ROCK[p.pattern.name] and p.sp then for _, c in ipairs(p.cells) do rockAt[c[2] * 8192 + c[1]] = p end end end
      local coll, seen = map.def.collisionCells or {}, {}
      for k0 in pairs(rockAt) do if not seen[k0] then
        local group, shut, from, i = { k0 }, true, nil, 1
        seen[k0] = true
        local function join(nk) if not seen[nk] then seen[nk] = true; group[#group + 1] = nk end end
        while group[i] do
          local x, y = group[i] % 8192, math.floor(group[i] / 8192)
          for _, c in ipairs(rockAt[group[i]].cells) do join(c[2] * 8192 + c[1]) end   -- (a thing of several cells goes up whole)
          for _, d in ipairs(ctx.dirs4) do
            local nx, ny = x + d[1], y + d[2]
            local nk, tk = ny * 8192 + nx, keyOf(nx * 2, ny * 2)
            local beyond = nx < 0 or ny < 0 or nx >= W or ny >= H   -- (the edge of the map says neither yes nor no)
            if beyond then
            elseif rockAt[nk] then join(nk)
            else
              local ns = S.shapeAt[tk]
              if coll[ny * W + nx + 1] == 0 or S.setpiece[tk] or not ns or ns.flat or ns.class == "void" or ns.class == "water" then shut = false
              elseif not from or ny * 8192 + nx < from[2] * 8192 + from[1] then from = { nx, ny } end   -- (the same cell every time, whatever order pairs() gives)
            end
          end
          i = i + 1
        end
        if shut and from then for _, k in ipairs(group) do
          local x, y, p = k % 8192, math.floor(k / 8192), rockAt[k]
          for dy = 0, 1 do for dx = 0, 1 do
            local tk, nk = keyOf(x * 2 + dx, y * 2 + dy), keyOf(from[1] * 2 + dx, from[2] * 2 + dy)
            S.shapeAt[tk], S.tileAt[tk], S.skip[tk], S.ground[tk], S.setpiece[tk] = S.shapeAt[nk], S.tileAt[nk], nil, nil, nil
          end end
          p.sp.onRock, p.onRock = from, true
        end end
      end end
    end
    for _, p in ipairs(accepted) do
      -- a pattern may say its floor is whatever lies beside it (`anyFloor`: a
      -- boulder on sand): then the vote counts every flat ground tile (the meadow
      -- fallback still applies when nothing is near)
      local fl = floor
      -- ... or one the pattern lists itself (`floor`: an interior's wood, or its rug)
      if type(p.pattern.floor) == "table" then fl = asSet(p.pattern.floor) end
      if p.pattern.anyFloor then fl = nil end
      -- A BUILDING'S GROUND, for the cells with none within reach: the commonest beside its whole footprint.  The map's own commonest
      -- laid sand under a house in the grass wherever the beach is large.
      local beside
      if S.outdoor and #p.cells >= 9 then
        local bv, bn = {}, 0
        for _, c in ipairs(p.cells) do for dy = -1, 1 do for dx = -1, 1 do
          local nk = keyOf((c[1] + dx) * 2, (c[2] + dy) * 2)
          local ns, t = S.shapeAt[nk], S.tileAt[nk]
          if t and ns and ns.flat and ns.class == "ground" and not S.setpiece[nk] and (not floor or floor[math.floor(t / 4)]) then
            bv[t] = (bv[t] or 0) + 1
            if bv[t] > bn then beside, bn = t, bv[t] end
          end
        end end end
      end
      for _, c in ipairs(p.onRock and {} or p.cells) do
        -- the paling's vote: the commonest flat tile within three tiles
        local votes, best, bestN = {}, nil, 0
        for r = 1, 3 do
          for dy = 0, 1 do
            for dx = 0, 1 do
              local btx, bty = c[1] * 2 + dx, c[2] * 2 + dy
              for _, dd in ipairs(ctx.dirs4) do
                local nk = keyOf(btx + dd[1] * r, bty + dd[2] * r)
                local ns = S.shapeAt[nk]
                if ns and ns.flat and ns.class ~= "void" and ns.class ~= "water"
                   and not S.setpiece[nk] then
                  local t = S.tileAt[nk]
                  if t and (not fl or fl[math.floor(t / 4)]) then
                    votes[t] = (votes[t] or 0) + 1
                    if votes[t] > bestN then best, bestN = t, votes[t] end
                  end
                end
              end
            end
          end
          if best then break end
        end
        -- A LOOSE ROCK LYING ON ROCK (`anyFloor`, a cliff top all round it) has no plain ground near: it keeps the stone
        -- beside it as its floor.  The map's commonest ground made it a box of grass on the sea floor's cliffs.
        if not best and p.pattern.anyFloor then
          local near, nearN = {}, 0
          for _, dd in ipairs(ctx.dirs4) do
            local nk = keyOf((c[1] + dd[1]) * 2, (c[2] + dd[2]) * 2)
            local ns, t = S.shapeAt[nk], S.tileAt[nk]
            if ns and t and ns.class ~= "void" and ns.class ~= "water" and not S.setpiece[nk] then
              near[t] = (near[t] or 0) + 1
              if near[t] > nearN then best, nearN = t, near[t] end
            end
          end
        end
        best = best or beside or mapGround   -- never leave the boulder's own water-backed art as the floor
        -- A ROCK IN THE SEA (`water`): its cells become the water beside them, surface and all, so the waves run up to its foot
        -- (painted as ground they stood as a square plinth of still water).
        local wt, ws
        if p.pattern.water then
          for r = 1, p.pattern.water == "deep" and 48 or 6 do
            for _, dd in ipairs(ctx.dirs4) do
              local nk = keyOf(c[1] * 2 + dd[1] * r, c[2] * 2 + dd[2] * r)
              local ns = S.shapeAt[nk]
              if not wt and ns and ns.class == "water" and not S.setpiece[nk] then wt, ws = S.tileAt[nk], ns end
            end
          end
        end
        -- LAVA AND ITS LIKE (`flat`): blocked ground the volume pass would raise into a wall. It keeps its own picture and lies level.
        -- (`level`: people walk that high over it, on the model itself: the liner's deck over the sea)
        if p.pattern.level then S.walkAt = S.walkAt or {}; S.walkAt[c[2] * 8192 + c[1]] = { flat = p.pattern.level } end
        if p.pattern.shut then S.arShut = S.arShut or {}; S.arShut[#S.arShut + 1] = c end
        if p.pattern.name == "matfoot" then
          S.arMat = S.arMat or {}
          for d = 0, 3 do S.arMat[keyOf(c[1] * 2 + d % 2, c[2] * 2 + math.floor(d / 2))] = true end
        end
        -- (`under`: what the thing is drawn in front of keeps standing, in its own clean picture: a plant before a machine)
        local under = p.pattern.under and p.pattern.under[ctx.metaAt(c[1], c[2])]
        if under then
          for dy = 0, 1 do for dx = 0, 1 do
            local tk = keyOf(c[1] * 2 + dx, c[2] * 2 + dy)
            S.tileAt[tk], S.skip[tk], S.ground[tk] = under * 4 + dy * 2 + dx, nil, nil
          end end
        elseif p.pattern.flat then
          local fs
          -- (`flat = "water"`: it lies in the water round it, at the water's own level)
          local wet = p.pattern.flat == "water"
          -- (`open`: only ground one can walk on counts, not the raised cell next door)
          local function bed(ns, x, y)
            if p.pattern.open and x and (x < 0 or y < 0 or x >= W or y >= H or (map.def.collisionCells or {})[y * W + x + 1] ~= 0) then return false end
            return ns and ((wet and ns.class == "water") or (not wet and ns.flat and ns.class == "ground"))
          end
          -- (`like`: shaped as the same tile is where one can walk on it: tall grass nobody may enter is tall grass)
          if p.pattern.like then
            local id, coll = ctx.metaAt(c[1], c[2]), map.def.collisionCells or {}
            fs = likeMemo[id]
            if fs == nil then
              for y = 0, H - 1 do for x = 0, W - 1 do
                if coll[y * W + x + 1] == 0 and ctx.metaAt(x, y) == id then
                  local o = S.shapeAt[keyOf(x * 2, y * 2)]
                  if o and o.flat and (not fs or (o.h or 0) < (fs.h or 0)) then fs = o end      -- (the lowest: not one on a terrace)
                end
              end end
              likeMemo[id] = fs or false
            end
            fs = fs or nil
          end
          for r = 1, 8 do for _, dd in ipairs(ctx.dirs4) do
            local nk = keyOf(c[1] * 2 + dd[1] * r, c[2] * 2 + dd[2] * r); local ns = S.shapeAt[nk]
            if not fs and bed(ns, math.floor((c[1] * 2 + dd[1] * r) / 2), math.floor((c[2] * 2 + dd[2] * r) / 2)) and not S.setpiece[nk] then fs = ns end
          end end
          if not fs then for _, ns in pairs(S.shapeAt) do if bed(ns) then fs = ns break end end end
          -- (a map with no plain ground on it at all, the cyber grids: level with its floor)
          if not fs and not wet then fs = { class = "ground", art = "flat", flat = true, h = 0, authored = true } end
          if fs then
            -- (`tread`: people walk on it too, at the level it is drawn at, not at the wall height its picture was read as)
            if p.pattern.tread then S.walkAt = S.walkAt or {}; S.walkAt[c[2] * 8192 + c[1]] = { flat = fs.h or 0 } end
            for dy = 0, 1 do for dx = 0, 1 do
              local tk = keyOf(c[1] * 2 + dx, c[2] * 2 + dy)
              -- (a border cell the map draws nothing in stays empty: given a shape and no picture, the whole build failed)
              S.shapeAt[tk], S.skip[tk], S.ground[tk] = S.tileAt[tk] and fs or S.shapeAt[tk], nil, nil
            end end
          end
        elseif ws then
          for dy = 0, 1 do for dx = 0, 1 do
            local tk = keyOf(c[1] * 2 + dx, c[2] * 2 + dy)
            S.shapeAt[tk], S.tileAt[tk], S.skip[tk], S.ground[tk] = ws, math.floor(wt / 4) * 4 + dy * 2 + dx, nil, nil
          end end
        else
        for dy = 0, 1 do
          for dx = 0, 1 do
            local tk = keyOf(c[1] * 2 + dx, c[2] * 2 + dy)
            -- (false, not nil: a floor found nowhere near is filled in with the map's commonest ground later; nil left a hole)
            -- (`home`: the metatile it is drawn standing on, whatever lies near)
            local home = p.pattern.home
            -- (`rowHome`: a tower too deep for one ground, a street behind and a lawn before: each row the ground beside it)
            if p.pattern.rowHome then
              local own = {}
              for _, o in ipairs(p.cells) do if o[2] == c[2] then own[o[1]] = true end end
              for _, d in ipairs({ -1, 1 }) do
                local x = c[1] + d
                while own[x] do x = x + d end
                local nk = keyOf(x * 2, c[2] * 2)
                local ns = S.shapeAt[nk]
                if type(home) ~= "table" and not S.setpiece[nk] and ns and ns.flat and ns.class == "ground" then home = { [ctx.metaAt(c[1], c[2])] = ctx.metaAt(x, c[2]) } end
              end
            end
            if type(home) == "table" then home = home[ctx.metaAt(c[1], c[2])] end
            -- (`home = "walk"`: the nearest floor one walks on, for a table many cells wide)
            if home == "walk" then
              home = nil
              for r = 1, 8 do
                for _, dd in ipairs(ctx.dirs4) do
                  local x, y = c[1] + dd[1] * r, c[2] + dd[2] * r; local ns = S.shapeAt[keyOf(x * 2, y * 2)]
                  if not home and x >= 0 and y >= 0 and x < W and y < H and map:isWalkableCell(x, y) and ns and ns.flat and ns.class == "ground" and not S.setpiece[keyOf(x * 2, y * 2)] then home = ctx.metaAt(x, y) end
                end
                if home then break end
              end
            end
            home = home and home * 4 + dy * 2 + dx
            S.ground[tk] = home or best or (meadow and meadow * 4 + dy * 2 + dx) or S.ground[tk] or false
          end
        end
        end
      end
    end
    S.setpieceCounts = { body = body, ring = ring, cells = cells }
    return
  end

  -- THE WAY OUT OF A CAVE (a warp one leaves by walking down, behaviour 0x65): the rock on the near side stood in front of it, so the
  -- way out could not be seen.  The two cells below it are opened, on the cave's own floor, as a passage through the rock.
  if map.def.mapType == "UNDERGROUND" and map.cellBehaviour then
    local W, H, coll = map.def.width, map.def.height, map.def.collisionCells or {}
    for _, w in ipairs(map.def.warps or {}) do
      if w.y > 0 and w.x < W and w.y < H and map:cellBehaviour(w.x, w.y) == 0x65 then
        local from = S.shapeAt[keyOf(w.x * 2, w.y * 2 - 2)]
        for y = w.y + 1, math.min(H - 1, w.y + 2) do
          local s0 = S.shapeAt[keyOf(w.x * 2, y * 2)]
          if coll[y * W + w.x + 1] == 0 or not (from and from.flat and from.class == "ground") or not s0 or s0.class == "void" then break end
          S.arShut = S.arShut or {}; S.arShut[#S.arShut + 1] = { w.x, y }
          S.arMat = S.arMat or {}
          for dy = 0, 1 do for dx = 0, 1 do
            local tk = keyOf(w.x * 2 + dx, y * 2 + dy)
            S.arMat[tk], S.tileAt[tk] = true, S.tileAt[keyOf(w.x * 2 + dx, w.y * 2 - 2 + dy)] or S.tileAt[tk]
          end end
        end
      end
    end
  end
  -- GRASS NOBODY MAY WALK ON LIES LEVEL with the ground beside it (`shut`): the passes between "claim" and here give enclosed ground
  -- a storey of its own, so it is settled now, from the nearest cell one can walk on.
  if S.arShut then
    local W, H, coll = map.def.width, map.def.height, map.def.collisionCells or {}
    -- (cells deep inside a patch take the level of the ones settled before them; what touches nothing at all lies at 0)
    local left, done, pass = S.arShut, {}, 0
    while #left > 0 and pass < 12 do
    pass = pass + 1
    local rest, before = {}, #left
    for _, c in ipairs(left) do
      local best
      for _, d in ipairs(ctx.dirs4) do best = best or done[(c[2] + d[2]) * 8192 + c[1] + d[1]] end
      for r = 1, 10 do for _, d in ipairs(ctx.dirs4) do
        local x, y = c[1] + d[1] * r, c[2] + d[2] * r
        if not best and x >= 0 and y >= 0 and x < W and y < H and coll[y * W + x + 1] == 0 and not (S.bankCells or {})[y * 8192 + x] then
          local ns = S.shapeAt[keyOf(x * 2, y * 2)]
          if ns and ns.flat and ns.class == "ground" and not S.setpiece[keyOf(x * 2, y * 2)] then best = ns end
        end
      end end
      if not best and pass == 12 then best = { class = "ground", art = "flat", flat = true, h = 0, authored = true } end
      if best then
        done[c[2] * 8192 + c[1]] = best
        if S.synthZ and S.synthZ[c[2] * 8192 + c[1]] then S.synthZ[c[2] * 8192 + c[1]] = best.h or 0 end
        for dy = 0, 1 do for dx = 0, 1 do
          local tk = keyOf(c[1] * 2 + dx, c[2] * 2 + dy)
          if S.tileAt[tk] then S.shapeAt[tk], S.runs[tk], S.skip[tk], S.ground[tk], S.setpiece[tk] = best, nil, nil, nil, nil end
        end end
      else rest[#rest + 1] = c end
    end
    left = rest
    if #left == before then pass = math.max(pass, 11) end
    end
    S.arShut = nil
  end
  -- "stand": every model on the floor the mesher paints under it
  if (not S.setpieces or #S.setpieces == 0) and not (S.bankCells and next(S.bankCells)) then return end
  -- WHERE EACH PIECE STANDS, before anything that needs the tile sheet: a map whose sheet is not in yet draws nothing here, but
  -- the battle lens still has to know where its trees are.
  -- THE CELLS A BUILDING STANDS ON.  The 2D art draws a tree behind a house with the crown's base on the
  -- roof's first row (the 773/775 middle row, then roof tiles 768/783).  Standing the whole 2 x 2 model
  -- there put its dome through the roof's north slope, so such a tree is stood one row north, whole behind
  -- the house.
  local BUILDING = { townhouse = true, flats = true, hotel = true, arcade = true, house = true, center = true, lab = true, greenroof = true, martroof = true, gymhall = true }
  local bldg = {}
  for _, sp in ipairs(S.setpieces) do
    if BUILDING[sp.name] then
      local fw, fh = sp.model.footprint.w or 1, sp.model.footprint.h or 1
      for cy = sp.oy, sp.oy + fh - 1 do
        for cx = sp.ox, sp.ox + fw - 1 do bldg[cy * 8192 + cx] = true end
      end
    end
  end
  -- MOUNTAINS IN TERRACES.  The drawing states a mountain by its contour lines: a row of cliff edge, flat rock, another row of edge.  Read
  -- as walls the lines came out as towers.  Each cell of a mountain stands `mesa` above the floor it rises from and one `STEP` higher for
  -- every further line between it and the nearest floor (S.bankCells[k].z); flat rock (`top`) stays level with what it touches.
  if S.bankCells and next(S.bankCells) then
    local STEP, TOP = 16, 104
    local W, H, coll = map.def.width, map.def.height, map.def.collisionCells or {}
    local SHEET = rockSheet(map)
    local FLAT = SHEET.flat
    local function isStep(id) return id and (SHEET.step[id] or SHEET.railL[id] or SHEET.railR[id]) and true or false end
    local floorMemo = {}
    S.arFloor = function(x, y)      -- the floor at a cell that is no rock: its own, or that of the nearest cell one can walk on
      x, y = math.max(0, math.min(W - 1, x)), math.max(0, math.min(H - 1, y))
      local k = y * 8192 + x
      if floorMemo[k] then return floorMemo[k] end
      local best
      for r = 0, 5 do
        for dy = -r, r do for dx = -r, r do
          if math.max(math.abs(dx), math.abs(dy)) == r then
            local ax, ay = x + dx, y + dy
            if ax >= 0 and ay >= 0 and ax < W and ay < H and coll[ay * W + ax + 1] == 0 and not S.bankCells[ay * 8192 + ax] then
              local sh = S.shapeAt[keyOf(ax * 2, ay * 2)]
              if sh and sh.class ~= "water" and sh.class ~= "void" then
                local ok, h = pcall(ctx.topAt, ax * 2, ay * 2)
                h = ok and tonumber(h) or nil
                if h and (best == nil or h < best) then best = h end
              end
            end
          end
        end end
        if best then break end
      end
      floorMemo[k] = math.max(0, math.min(64, best or 0))
      return floorMemo[k]
    end
    local function thick(x, y)
      local c = S.bankCells[y * 8192 + x]
      if not (c and c.mesa) or c.low or c.steps then return false end
      -- (a landing one row deep, a flight above it and a flight below it, is a terrace as well)
      local up, dn = ctx.metaAt(x, y - 1), ctx.metaAt(x, y + 1)
      if c.mt == SHEET.topOf(c.mt) and isStep(up) and isStep(dn) then return true end
      if c.mouth then return true end
      -- (part of the mountain wherever a block of two by two cells of rock has it in it; rock off the map is the edge cell beside it)
      local function rock(ax, ay)
        local b = S.bankCells[math.max(0, math.min(H - 1, ay)) * 8192 + math.max(0, math.min(W - 1, ax))]
        return b and not b.low and not b.steps
      end
      for sy = -1, 1, 2 do for sx = -1, 1, 2 do
        if rock(x + sx, y) and rock(x, y + sy) and rock(x + sx, y + sy) then return true end
      end end
      return false
    end
    local open, z = {}, {}          -- a queue for each height, in steps of 8
    local function put(x, y, h, c)
      h = math.min(TOP, h)
      local k = y * 8192 + x
      if z[k] == nil or h < z[k] then
        z[k] = h
        local b = math.floor(h / 8); open[b] = open[b] or {}; local q = open[b]; q[#q + 1] = { x, y, h }
      end
    end
    -- THE RIM OF A PLATEAU ONE CAN WALK ON is part of it, however thin: read as a ridge it lay 7 high round a floor standing at 24, and
    -- the meadow showed through the gap.
    do
      local rim = {}
      for k, c in pairs(S.bankCells) do
        if c.mesa and c.low then
          local x, y = k % 8192, math.floor(k / 8192)
          for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do
            local b = S.bankCells[(y + d[2]) * 8192 + x + d[1]]
            if b and b.mesa and not b.low and b.mt == SHEET.topOf(b.mt) and ctx.metaAt(x + d[1], y + d[2]) == b.mt then rim[#rim + 1] = c; break end
          end
        end
      end
      for _, c in ipairs(rim) do c.low = nil end
    end
    local mass = {}
    for k, c in pairs(S.bankCells) do
      local x, y = k % 8192, math.floor(k / 8192)
      if not c.hill and thick(x, y) then mass[k] = true end
    end
    -- (rock crossed by a sideways flight is a stand of low borders, not a mountain: the flight goes over it at ridge height)
    do
      local seen = {}
      for k0 in pairs(mass) do
        if not seen[k0] then
          local list, i, crossed = { k0 }, 1, false
          seen[k0] = true
          while list[i] do
            for _, d in ipairs({ 1, -1, 8192, -8192 }) do
              local n = list[i] + d
              if (S.bankCells[n] or {}).side then crossed = true end
              if mass[n] and not seen[n] then seen[n] = true; list[#list + 1] = n end
            end
            i = i + 1
          end
          if crossed and #list <= 90 then for _, k in ipairs(list) do mass[k] = nil; S.bankCells[k].low = true end end
        end
      end
    end
    for k in pairs(mass) do
      local x, y = k % 8192, math.floor(k / 8192)
      for dy = -1, 1 do for dx = -1, 1 do
        local nx, ny = x + dx, y + dy
        local id = ctx.metaAt(nx, ny)
        -- (a flight of steps in the rock is no floor the mountain rises from)
        local stepped = isStep(id) and S.setpiece[keyOf(nx * 2, ny * 2)]
        if nx >= 0 and ny >= 0 and nx < W and ny < H and not mass[ny * 8192 + nx] and not stepped then
          put(x, y, S.arFloor(nx, ny) + (SHEET.soft[S.bankCells[k].mt] and 0 or S.bankCells[k].mesa))
        end
      end end
    end
    for b = 0, math.ceil(TOP / 8) do
      local q, i = open[b] or {}, 1
      open[b] = q
      while q[i] do
        local x, y, h = q[i][1], q[i][2], q[i][3]; i = i + 1
        if z[y * 8192 + x] == h then
          for dy = -1, 1 do for dx = -1, 1 do
            local nk = (y + dy) * 8192 + x + dx
            if mass[nk] and (dx ~= 0 or dy ~= 0) then
              local c = S.bankCells[nk]
              put(x + dx, y + dy, h + ((FLAT[c.mt] or c.flatTop) and 0 or STEP))
            end
          end end
        end
      end
    end
    -- A line with the same level on both sides is no step: it stays a soft crest (8) on the flat, not a wall with a peak at its end.  A
    -- height counts in full only where a block of two by two cells holds it.
    local function hz(x, y) local k = math.max(0, math.min(H - 1, y)) * 8192 + math.max(0, math.min(W - 1, x)); return mass[k] and (z[k] or TOP) or 0 end
    for k in pairs(mass) do
      local x, y = k % 8192, math.floor(k / 8192)
      local own, held = hz(x, y), 0
      for sy = -1, 1, 2 do for sx = -1, 1, 2 do held = math.max(held, math.min(own, hz(x + sx, y), hz(x, y + sy), hz(x + sx, y + sy))) end end
      S.bankCells[k].z = math.min(own, held > 0 and held + 8 or own)
    end
    -- THE SUMMIT IS PLAIN ROCK.  Past the greatest height the lines that are still drawn step no further, and their art lay on the level
    -- top as a floor of long planks.
    for k in pairs(mass) do
      local c, x, y = S.bankCells[k], k % 8192, math.floor(k / 8192)
      if c.z == TOP and not c.mouth and not FLAT[c.mt] then
        local level = true
        for dy = -1, 1 do for dx = -1, 1 do if hz(x + dx, y + dy) < TOP then level = false end end end
        if level then c.mt = SHEET.topOf(c.mt) or c.mt end
      end
    end
  end
  -- STONE STEPS ON A HILL (rail, step, rail).  They stand at the level of the floor they lead to, and where that is one level below and
  -- another above they climb from the one to the other as the caves' flights do.  A flight in the rock found no plain ground beside it and
  -- stood at 0, at the bottom of a shaft in the hillside, or level at the top of a wall.
  -- (every flight of the drawing, two to four steps wide, with or without its rails)
  if S.bankCells and next(S.bankCells) and rockSheet(map).outdoor then
    local W, H, coll = map.def.width, map.def.height, map.def.collisionCells or {}
    local SHEET = rockSheet(map)
    local function run(x, y)          -- the steps' run beginning here: its last cell, or nil
      if y < 0 or y >= H or not SHEET.step[ctx.metaAt(x, y) or -1] or (x > 0 and SHEET.step[ctx.metaAt(x - 1, y) or -1]) then return nil end
      local x1 = x
      while x1 + 1 < W and SHEET.step[ctx.metaAt(x1 + 1, y) or -1] do x1 = x1 + 1 end
      return x1
    end
    local gone = {}
    for y0 = 0, H - 1 do for x0 = 0, W - 1 do
      local x1 = run(x0, y0)
      if x1 and run(x0, y0 - 1) ~= x1 then
        local y1 = y0
        while run(x0, y1 + 1) == x1 do y1 = y1 + 1 end
        local function level(y)
          if y < 0 or y >= H then return nil end
          local best, shut
          for x = x0, x1 do
            local c, open = S.bankCells[y * 8192 + x], coll[y * W + x + 1] == 0
            local h
            if c then h = (c.mesa and not c.low) and c.z or 0
            elseif open then
              local key = keyOf(x * 2, y * 2)
              if S.setpiece[key] or not S.shapeAt[key] then h = S.arFloor(x, y)
              else local ok, v = pcall(ctx.topAt, x * 2, y * 2); h = ok and tonumber(v) or nil end
            end
            if open and h and (best == nil or h < best) then best = h end
            if h and (shut == nil or h < shut) then shut = h end
          end
          return best or shut
        end
        local n, st = level(y0 - 1), level(y1 + 1)
        n, st = n or st, st or n
        if n and math.max(n, st) > 0.5 then
          for y = y0, y1 do
            local a = SHEET.railL[ctx.metaAt(x0 - 1, y) or -1] and x0 - 1 or x0
            local b = SHEET.railR[ctx.metaAt(x1 + 1, y) or -1] and x1 + 1 or x1
            for x = a, b do
              gone[y * 8192 + x] = true
              S.bankCells[y * 8192 + x] = { mt = ctx.metaAt(x, y), lift = 0, name = "stairs", steps = "ns", ends = { n, st } }
            end
          end
        else
          for y = y0, y1 do for x = x0 - 1, x1 + 1 do
            local c = S.bankCells[y * 8192 + x]
            if c and c.steps then c.ends = { n or 0, st or 0 } end
          end end
        end
      end
    end end
    if next(gone) then
      local kept = {}
      for _, sp in ipairs(S.setpieces) do
        if not (sp.name == "stairs" and (gone[sp.oy * 8192 + sp.ox] or gone[sp.oy * 8192 + sp.ox + 1])) then kept[#kept + 1] = sp end
      end
      S.setpieces = kept
    end
  end
  for _, sp in ipairs(S.setpieces) do
    if sp.onMesa then
      local c = S.bankCells[sp.oy * 8192 + sp.ox]
      sp.level = c and c.z or 0
      if sp.mouth then
        -- A CAVE MOUTH stands on the floor in front of it: the ground, or the terrace it opens onto; its doorway is that floor
        local mw, mh = sp.model.footprint.w, sp.model.footprint.h
        local dx, fy = sp.ox + math.floor(mw / 2), sp.oy + mh
        local f = S.bankCells[fy * 8192 + dx]
        sp.level = f and (f.z or (f.ends and f.ends[1])) or (c and c.hill and 0) or S.arFloor(dx, fy)
        S.walkAt = S.walkAt or {}
        S.walkAt[(fy - 1) * 8192 + dx] = { flat = sp.level }
        for ty = sp.oy * 2, fy * 2 - 1 do for tx = sp.ox * 2, (sp.ox + mw) * 2 - 1 do
          local old = S.shapeAt[keyOf(tx, ty)]
          if old then
            local nu = {}
            for k2, v2 in pairs(old) do nu[k2] = v2 end
            nu.base, nu.h = 0, 0
            S.shapeAt[keyOf(tx, ty)] = nu
          end
        end end
      end
    end
    local m = sp.model
    local fw, fh = m.footprint.w or 1, m.footprint.h or 1
    -- the LOWEST floor painted under the footprint: a model cannot step,
    -- and the low side is the one that never leaves it floating
    local base = nil
    for ty = sp.oy * 2, (sp.oy + fh) * 2 - 1 do
      for tx = sp.ox * 2, (sp.ox + fw) * 2 - 1 do
        local okG, gy = pcall(ctx.stampGround, tx, ty)
        gy = okG and tonumber(gy) or nil
        -- ...but never lower than the floor the upper-floor pass set for the cell: the shape heights stampGround reads
        -- from lag behind it during the build, and a model stood at the lower height is buried in the raised floor
        local cz = S.arUpperZ and S.arUpperZ[math.floor(ty / 2) * 8192 + math.floor(tx / 2)]
        if cz and (gy == nil or cz > gy) then gy = cz end
        if gy and (base == nil or gy < base) then base = gy end
      end
    end
    base = sp.level or base or 0
    local wx, wz = sp.ox * 16, sp.oy * 16
    if sp.name == "tree" then
      local nudged = false
      for cx = sp.ox, sp.ox + fw - 1 do
        if bldg[(sp.oy + fh - 1) * 8192 + cx] then wz = wz - 16; nudged = true; break end
      end
      -- A tree's bottom row beside walkable ground: the crown reads as hanging over the first row of the
      -- path or sand in front of it (it covered the boulders and the trainer on Pallet's sand patch), so the
      -- whole tree stands half a cell back.
      if not nudged and not sp.ring then
        local W, H = map.def.width, map.def.height
        local cy = sp.oy + fh
        if cy >= 0 and cy < H then
          for cx = sp.ox, sp.ox + fw - 1 do
            if cx >= 0 and cx < W then
              local okW, w = pcall(map.isWalkableCell, map, cx, cy)
              if okW and w then wz = wz - 8; break end
            end
          end
        end
      end
    end
    -- A BORDER TREE STANDS OUTSIDE THE MAP.  The tree model is three rows tall (its bottom row is the tip of
    -- the tree below), so a border tree whose middle row is the row outside the map has its lowest row INSIDE
    -- it -- where the cartridge draws the walkable row, not a tree.  It stood as a dome on the edge row, over
    -- Red in the Chapter 1 garden.  A border piece that straddles an edge is moved out whole, so the trees
    -- keep their shape and only overlap the tree beside them.  (A piece anchored in the map is left alone.)
    if sp.ring then
      local mw, mh = map.def.width or 0, map.def.height or 0
      local sx, sy = sp.ox, sp.oy
      if sx < 0 and sx + fw > 0 then sx = -fw end
      if sx < mw and sx + fw > mw and sx >= mw - fw then sx = mw end
      if sy < 0 and sy + fh > 0 then sy = -fh end
      if sy < mh and sy + fh > mh and sy >= mh - fh then sy = mh end
      wx, wz = sx * 16, sy * 16
    end
    if sp.onRock and ctx.topAt then
      local okT, h = pcall(ctx.topAt, sp.ox * 2, sp.oy * 2)
      base = okT and tonumber(h) or base
    end
    sp.wx, sp.wz, sp.base = wx, wz, base -- where it finally stands (BattleArena keeps the battle lens out of it)
  end
  local perRow, atlasW, atlasH = ctx.geom[1], ctx.geom[2], ctx.geom[3]
  if not (perRow and atlasW and atlasH and atlasW > 0 and atlasH > 0) then return end
  local quads = S.objectQuads
  -- texel -> atlas uv, inset a hair inside the tile so a triangle edge on the
  -- tile's own border never samples the unrelated tile beside it on the sheet
  local function uvOf(mt, px, py, qx, qy)
    local t = mt * 4 + qy * 2 + qx
    local lx = math.min(7.98, math.max(0.02, px - qx * 8))
    local ly = math.min(7.98, math.max(0.02, py - qy * 8))
    return ((t % perRow) * 8 + lx) / atlasW,
           (math.floor(t / perRow) * 8 + ly) / atlasH
  end
  -- NO BRIDGE CROSSES A HILL.  Some of Seafoam's snow carries a bridge's behaviour, and the deck pass laid planks and water 30 px over it.
  do
    local any = false
    for _, c in pairs(S.bankCells or {}) do if c.hill then any = true; break end end
    if any then
      local function onHill(q)
        local x = (q[1][1] + q[2][1] + q[3][1] + q[4][1]) / 64
        local z = (q[1][3] + q[2][3] + q[3][3] + q[4][3]) / 64
        local c = S.bankCells[math.floor(z) * 8192 + math.floor(x)]
        return c and c.hill
      end
      local n, total = 0, #quads
      for i = 1, total do
        local q = quads[i]
        if not (q.own and onHill(q)) then n = n + 1; quads[n] = q end
      end
      for i = n + 1, total do quads[i] = nil end
      if S.gen3DeckBank then
        for k, c in pairs(S.bankCells) do if c.hill then S.gen3DeckBank[k] = nil end end
      end
    end
  end
  local tris, counts = 0, {}
  for _, sp in ipairs(S.setpieces) do
    local m, wx, wz, base = sp.model, sp.wx, sp.wz, sp.base
    local fw, fh = m.footprint.w or 1, m.footprint.h or 1
    if sp.walk then
      -- the model's flight is walkable: every cell of its footprint answers the ramp (Structures.walkSurface)
      S.walkAt = S.walkAt or {}
      -- (and the row just north of it, where the surface runs back down to the floor)
      for cy = sp.oy - 1, sp.oy + fh - 1 do
        for cx = sp.ox, sp.ox + fw - 1 do
          S.walkAt[cy * 8192 + cx] = { oz = sp.oy * 16, base = base, z0 = sp.walk.z0, z1 = sp.walk.z1,
                                       steps = sp.walk.steps, rise = sp.walk.rise }
        end
      end
    end
    for _, u in ipairs(unitsOf(m)) do
      local qx, qy = u.qx, u.qy
      local c, uv = {}, {}
      for i, v in ipairs(u) do
        c[i] = { wx + v[1], base + v[2], wz + v[3] }
        local uu, vv = uvOf(v[4], v[5], v[6], qx, qy)
        uv[i] = { uu, vv }
      end
      -- a lone triangle rides the quad stream as a quad whose last corner
      -- repeats
      if #u == 3 then c[4], uv[4] = c[3], uv[3] end
      quads[#quads + 1] = { c[1], c[2], c[3], c[4], uv = uv, grp = sp,
                            shade = shadeOf(c[1], c[2], c[3]) }
      tris = tris + (#u == 4 and 2 or 1)
    end
    counts[sp.name] = (counts[sp.name] or 0) + 1
  end
  -- ---- THE BANKS: the brown ridge walls as SLOPED GROUND ----------------------------
  -- In the 2D game these tiles are the edge between a lower and a higher terrace:
  -- ground that slants up to the higher ground.  Each cell is a 3 x 3 grid of vertices
  -- over its four 8px tiles.  Along an edge whose neighbour is plain ground, the vertices
  -- take that neighbour's floor height, so the surface meets it exactly; along an edge
  -- shared with another bank cell they are interpolated, so a run is one continuous
  -- slope.  Where both sides are level the ridge is a low crest (`lift`) that runs
  -- through the bank neighbours and tapers off at ends.  The tile's own art lies on it,
  -- seen from above, as the 2D game draws it.
  local nbank = 0
  if S.bankCells and next(S.bankCells) then
    local function hAt(tx, ty)
      -- a claimed tile (a tree, a boulder) stands on its painted ground; anything
      -- else shows its own top (a raised flower bed is 16 up, a floor its height)
      local okG, g = pcall(ctx.stampGround, tx, ty)
      g = okG and tonumber(g) or nil
      if g then return g end
      if ctx.topAt then
        local okT, h = pcall(ctx.topAt, tx, ty)
        return okT and tonumber(h) or nil
      end
      return nil
    end
    local function across(cx, cy, tx0, ty0, tx1, ty1)
      -- the floor beside this cell across one edge: nil when that cell is a bank too
      local nk = cy * 8192 + cx
      if S.bankCells[nk] then return nil end
      local a, b = hAt(tx0, ty0), hAt(tx1, ty1)
      if a and b then return (a + b) / 2 end
      return a or b
    end
    local function avg(a, b)
      if a and b then return (a + b) / 2 end
      return a or b
    end
    -- A MOUNTAIN GOES ON PAST THE MAP'S EDGE: for the mesa rules a cell off the map is the edge cell beside it, so the
    -- edge columns of Route 22's and Route 2's mountains stand as plateau, not as a ramp down to the seam.
    local MW, MH = map.def.width or 0, map.def.height or 0
    local function bankAtC(x, y)
      if x < 0 then x = 0 elseif x >= MW then x = MW - 1 end
      if y < 0 then y = 0 elseif y >= MH then y = MH - 1 end
      return S.bankCells[y * 8192 + x]
    end
    -- STEPS BETWEEN TWO FLOORS (the caves' flights): `steps = "ns"` climbs along the column, "we" along the row.  The whole
    -- flight -- every step cell joined to this one -- goes evenly from the floor at one end to the floor at the other, in
    -- four treads a cell, and a walker climbs it (Structures.walkSurface).  The ends are read as the lowest across the
    -- flight's width, since its rails stand against rock.
    local function flight(cx, cy, dir)
      local function isS(x, y) local c = S.bankCells[y * 8192 + x]; return c and c.steps == dir end
      local ax, ay = dir == "ns" and 0 or 1, dir == "ns" and 1 or 0     -- along the flight
      local function endAt(x, y, sgn)
        while isS(x + ax * sgn, y + ay * sgn) do x, y = x + ax * sgn, y + ay * sgn end
        local nx, ny = x + ax * sgn, y + ay * sgn
        local h = nil
        for d = 0, 1 do
          local ux, uy = nx * 2 + (ax ~= 0 and (sgn < 0 and 1 or 0) or d), ny * 2 + (ay ~= 0 and (sgn < 0 and 1 or 0) or d)
          local v = hAt(ux, uy)
          if v and (h == nil or v < h) then h = v end
        end
        return h, (ax ~= 0) and x or y
      end
      local lo, hi, a, b = nil, nil, nil, nil
      for sgn = -1, 1, 2 do
        local d = sgn < 0 and 0 or 1
        while isS(cx + ay * d * sgn, cy + ax * d * sgn) do
          local x, y = cx + ay * d * sgn, cy + ax * d * sgn
          local h0, p0 = endAt(x, y, -1)
          local h1, p1 = endAt(x, y, 1)
          if h0 and (lo == nil or h0 < lo) then lo = h0 end
          if h1 and (hi == nil or h1 < hi) then hi = h1 end
          if d == 0 then a, b = p0, p1 end
          d = d + 1
        end
      end
      lo, hi = lo or hi or 0, hi or lo or 0
      return lo, hi, a, b                -- the height at the north / west end, at the south / east end, first and last cell
    end
    for k, cell in pairs(S.bankCells) do
     if cell.steps then
      local cx, cy = k % 8192, math.floor(k / 8192)
      local ns = cell.steps == "ns"
      local h0, h1, a, b = flight(cx, cy, cell.steps)
      if cell.ends then h0, h1 = cell.ends[1], cell.ends[2] end
      local at, n = (ns and cy or cx) - a, (b - a + 1) * 4
      local wx, wz = cx * 16, cy * 16
      local low = math.min(h0, h1)
      local function level(i) return h0 + (h1 - h0) * (i + 0.5) / n end      -- the i-th tread from the north / west end
      for t = 0, 3 do
        local i = at * 4 + t
        local h = level(i)
        local nxt = (i + 1 < n) and level(i + 1) or h1
        local prv = i == 0 and h0 or nil
        for half = 0, 1 do                       -- the art is addressed per 8 px tile, so a cell is two strips
          local e0, e1, s0, s1 = t * 4, t * 4 + 4, half * 8, half * 8 + 8
          local qx = ns and half or math.floor(t / 2)
          local qy = ns and math.floor(t / 2) or half
          local function P(e, s, y)
            local px, py = ns and s or e, ns and e or s
            return { wx + px, y, wz + py }, uvOf(cell.mt, px, py, qx, qy)
          end
          local function quad(p, q, shade)
            local c, uv = {}, {}
            for j, v in ipairs(p) do
              local cc, u, w = P(v[1], v[2], v[3])
              c[j], uv[j] = cc, { u, w }
            end
            quads[#quads + 1] = { c[1], c[2], c[3], c[4], uv = uv, shade = shade }
            tris = tris + 2
          end
          quad({ { e0, s0, h }, { e0, s1, h }, { e1, s1, h }, { e1, s0, h } }, nil, { 1, 1, 1, 1 })
          local function riser(e, yA, yB)
            if math.abs(yA - yB) < 0.01 then return end
            -- (it wears the tread's own four rows of art, stood up)
            local c, uv = {}, {}
            for j, v in ipairs({ { s0, yA, e0 }, { s1, yA, e0 }, { s1, yB, e1 }, { s0, yB, e1 } }) do
              local cc = P(e, v[1], v[2])
              local _, u, w = P(v[3], v[1], 0)
              c[j], uv[j] = cc, { u, w }
            end
            quads[#quads + 1] = { c[1], c[2], c[3], c[4], uv = uv, shade = 0.8 }
            tris = tris + 2
          end
          riser(e1, math.max(h, nxt), math.min(h, nxt))
          if prv then riser(e0, math.max(h, prv), math.min(h, prv)) end
        end
      end
      -- the sides of a flight cut into a hill: rock from its treads up to the hill's own front beside it
      if (cell.hill or math.max(h0, h1) > 0.5) and ns then
        for sgn = -1, 1, 2 do
          local side = S.bankCells[k + sgn]
          if side and not side.steps and side.z and not side.low then
            local X = sgn < 0 and wx or wx + 16
            local foot = math.min(h0, h1) - 4
            local face = cell.hill and side.mt or rockSheet(map).topOf(side.mt) or side.mt      -- (plain rock: the edge tiles have grass in their corners)
            for t = 0, 1 do
              local y0, y1 = side.z, (cy == b and t == 1) and h1 or side.z
              local ua, va = uvOf(face, t * 8, 1, t, 0)
              local ub, vb = uvOf(face, t * 8 + 8, 1, t, 0)
              local uc, vc = uvOf(face, t * 8 + 8, 7, t, 0)
              local ud, vd = uvOf(face, t * 8, 7, t, 0)
              quads[#quads + 1] = { { X, y0, wz + t * 8 }, { X, y1, wz + t * 8 + 8 }, { X, foot, wz + t * 8 + 8 }, { X, foot, wz + t * 8 },
                                    uv = { { ua, va }, { ub, vb }, { uc, vc }, { ud, vd } }, shade = 0.75 }
              tris = tris + 2
            end
          end
        end
      end
      for dy = 0, 1 do for dx = 0, 1 do
        local tk = keyOf(cx * 2 + dx, cy * 2 + dy)
        local old = S.shapeAt[tk]
        if old then
          local nu = {}
          for k2, v2 in pairs(old) do nu[k2] = v2 end
          nu.base, nu.h = low, low
          if h0 == h1 and low > 0.5 then nu.base, nu.h = low - 2, low - 2 end      -- (level treads: the ground's own art flickered through them)
          if cell.hill then
            nu.base, nu.h, S.runs[tk] = -4, -4, nil
            if S.synthZ then S.synthZ[k] = -4 end
          end
          S.shapeAt[tk] = nu
        end
      end end
      if h0 ~= h1 or cell.hill or cell.ends then
        S.walkAt = S.walkAt or {}
        if ns then
          S.walkAt[k] = { ramp = true, oz = a * 16, len = (b - a + 1) * 16, h0 = h0, h1 = h1 }
        else
          S.walkAt[k] = { flat = h0 + (h1 - h0) * (at + 0.5) / (b - a + 1) }
        end
      end
      nbank = nbank + 1
     end
    end
    for k, cell in pairs(S.bankCells) do
     if not cell.steps and not cell.side and not cell.mouth then
      local cx, cy = k % 8192, math.floor(k / 8192)
      local tx, ty = cx * 2, cy * 2
      -- A HOP LEDGE (south-facing 187 201 188) is a LIP in level ground: the grass
      -- half rises from the field to a crest at mid-cell and the brown face falls
      -- back to the ground south of it, so nothing opens at the edges.  The ends of
      -- a run taper to the ground so the rim rounds off as the art does.
      local ledgeH = nil
      if cell.ledge then
        local function isL(x, y) local c = S.bankCells[y * 8192 + x]; return c and c.ledge end
        local lf = cell.lift
        local wH = isL(cx - 1, cy) and lf or 0
        local eH = isL(cx + 1, cy) and lf or 0
        local nz = hAt(tx, ty - 1) or 0
        local sz = hAt(tx, ty + 2) or 0
        ledgeH = { { nz, nz, nz }, { nz + wH, nz + lf, nz + eH }, { sz, sz, sz } }
      end
      -- VIRIDIAN'S PAIR HAS NO TERRACES: the cartridge gives all its ground one elevation (the mountains are blocked mass,
      -- the ridges only a drawn border), so the floor beside a `mesa` cell is the ground, 0.  Reading it off the tiles beside
      -- it read the generic pass's raised cells and the claimed trees' wall heights (32): the one-cell ridge round a garden
      -- stood at 32 over a meadow at 0, a pale slab beside the path.
      local function beside(nx, ny, tx0, ty0, tx1, ty1)
        if cell.mesa and not ledgeH then
          local c = bankAtC(nx, ny)
          if c and c.ends and nx == cx then return ny > cy and c.ends[1] or c.ends[2] end      -- the top of a flight, or its foot
          return (not c) and (cell.hill and 0 or S.arFloor(nx, ny)) or nil
        end
        return across(nx, ny, tx0, ty0, tx1, ty1)
      end
      local hN = beside(cx, cy - 1, tx, ty - 1, tx + 1, ty - 1)
      local hS = beside(cx, cy + 1, tx, ty + 2, tx + 1, ty + 2)
      local hW = beside(cx - 1, cy, tx - 1, ty, tx - 1, ty + 1)
      local hE = beside(cx + 1, cy, tx + 2, ty, tx + 2, ty + 1)
      local all, n = 0, 0
      for _, h in ipairs({ hN or false, hS or false, hW or false, hE or false }) do
        if h then all, n = all + h, n + 1 end
      end
      local mean = n > 0 and all / n or 0
      local function corner(h1, h2) return avg(h1, h2) or mean end
      local NW, NE = corner(hN, hW), corner(hN, hE)
      local SW, SE = corner(hS, hW), corner(hS, hE)
      local Nm, Sm = hN or avg(NW, NE), hS or avg(SW, SE)
      local Wm, Em = hW or avg(NW, SW), hE or avg(NE, SE)
      local Cc = (Nm + Sm + Wm + Em) / 4
      -- level both sides: a crest through the bank neighbours
      local lo = math.min(NW, NE, SW, SE, Nm, Sm, Wm, Em)
      local hi = math.max(NW, NE, SW, SE, Nm, Sm, Wm, Em)
      local lift = (hi - lo <= 2) and cell.lift or 0
      local bN = S.bankCells[(cy - 1) * 8192 + cx]
      local bS = S.bankCells[(cy + 1) * 8192 + cx]
      local bW = S.bankCells[cy * 8192 + cx - 1]
      local bE = S.bankCells[cy * 8192 + cx + 1]
      if bN and bN.ends then bN = nil end      -- (no crest across the head of a flight)
      if bS and bS.ends then bS = nil end
      if bN then Nm = Nm + lift end
      if bS then Sm = Sm + lift end
      if bW then Wm = Wm + lift end
      if bE then Em = Em + lift end
      Cc = Cc + lift
      -- A RIDGE TWO CELLS WIDE IS ONE RIDGE: a corner with nothing but ridge round it is up with the crests beside it (left
      -- at the floor, Vermilion's double ridge ran as a row of teeth).
      local function inner(dx, dy)
        local v = S.bankCells[(cy + dy) * 8192 + cx]
        if v and v.ends then return false end
        return S.bankCells[cy * 8192 + cx + dx] and S.bankCells[(cy + dy) * 8192 + cx] and S.bankCells[(cy + dy) * 8192 + cx + dx]
      end
      if inner(-1, -1) then NW = NW + lift end
      if inner(1, -1) then NE = NE + lift end
      if inner(-1, 1) then SW = SW + lift end
      if inner(1, 1) then SE = SE + lift end
      -- rows are north to south, columns west to east
      local Hh = ledgeH or { { NW, Nm, NE }, { Wm, Cc, Em }, { SW, Sm, SE } }
      -- A MESA IS A PLATEAU.  A bank pattern with `mesa = P` stands the INSIDE of a wide mass of bank cells at P: a
      -- vertex touched only by bank cells that are themselves THICK (five or more of their eight neighbours are bank)
      -- is level at P, and the vertices on the rim keep the floor beside them, so the rim cell is the one-cell slope
      -- (a cliff) the 2D art draws, and a one-cell ridge (never thick) stays the low crest it was.
      if cell.mesa and not ledgeH then
        -- (each vertex as high as the lowest of the mountain cells that touch it; one that touches the floor stays on it)
        local function zAt(x, y)
          local c = bankAtC(x, y)
          if c and c.hill and c.steps then return math.max(cell.z or 0, c.z) end      -- (the hill stands beside a flight as it does elsewhere)
          return c and c.z or nil
        end
        for r = 0, 2 do
          for c = 0, 2 do
            local dr = r == 0 and -1 or (r == 2 and 1 or 0)
            local dc = c == 0 and -1 or (c == 2 and 1 or 0)
            local h = zAt(cx, cy)
            local top, sum, cnt = h, h, 1
            local function also(x, y)
              if h then
                local o = zAt(x, y)
                -- (a flight: level with it at its top and at its foot; beside it the rock keeps its own height)
                local st = bankAtC(x, y)
                if st and st.side and h > 7.5 then return end      -- (beside a sideways flight it stands up straight too)
                if st and st.steps and st.ends and not st.hill then
                  local here = bankAtC(x, cy)
                  if y == cy or (here and here.steps) then return end
                  o = y > cy and st.ends[1] or st.ends[2]
                end
                if o then top, sum, cnt = math.max(top, o), sum + o, cnt + 1 end
                h = o and math.min(h, o) or nil
              end
            end
            if dc ~= 0 then also(cx + dc, cy) end
            if dr ~= 0 then also(cx, cy + dr) end
            if dc ~= 0 and dr ~= 0 then also(cx + dc, cy + dr) end
            -- (ground that rises gently is one slope, not a row of little steps)
            if h and cell.hill and top - h < 6 then h = sum / cnt end
            if h then Hh[r + 1][c + 1] = h end
          end
        end
      end
      -- (a bed of flowers lies level with the ground beside it, however high the wall next to it was read)
      local bed = cell.lift == 0 and not cell.mesa and not ledgeH and not cell.hill
      if bed then
        local lo, hi = math.huge, -math.huge
        for r = 1, 3 do for c = 1, 3 do lo, hi = math.min(lo, Hh[r][c]), math.max(hi, Hh[r][c]) end end
        bed = hi - lo > 0.5
        if bed then local f = S.arFloor(cx, cy); for r = 1, 3 do for c = 1, 3 do Hh[r][c] = f end end end
        -- (and is no wall any more: its neighbours were shaded as if they stood at the foot of one)
        for dy = 0, 1 do for dx = 0, 1 do
          local tk = keyOf(tx + dx, ty + dy); local old = S.shapeAt[tk]
          if old and (S.runs[tk] or (old.h or 0) ~= Hh[2][2] or (old.base or Hh[2][2]) ~= Hh[2][2]) then
            local nu = {}
            for k2, v2 in pairs(old) do nu[k2] = v2 end
            nu.base, nu.h = Hh[2][2], Hh[2][2]
            S.shapeAt[tk], S.runs[tk] = nu, nil
          end
        end end
      end
      -- THE GROUND UNDER A MESA CELL IS THE GROUND.  The claim paints a meadow floor under every claimed cell and the cell
      -- kept the cliff's wall height as its base (32 on a ridge, 48 or 64 on Route 22's and Route 2's mountains), so the
      -- mesher drew a mint-green slab at that height over the sloped bank quads: a pale box beside the path, and mountains
      -- of plain green.  Under the bank's own surface the ground is 0.
      if cell.mesa and not ledgeH then
        for dy = 0, 1 do for dx = 0, 1 do
          local tk = keyOf(tx + dx, ty + dy)
          local old = S.shapeAt[tk]
          if old then
            local nu = {}
            for k2, v2 in pairs(old) do nu[k2] = v2 end
            nu.base = 0
            -- the height the map's border apron meets at a mountain edge: the plateau, not the cliff's wall height
            nu.h = cell.low and 0 or Hh[2][2]
            -- (a hill's own surface is the ground: the floor painted under it lies out of sight below)
            if cell.hill then
              nu.base, nu.h, S.runs[tk] = -4, -4, nil
              if S.synthZ then S.synthZ[k] = -4 end
            end
            S.shapeAt[tk] = nu
          end
        end end
      end
      -- a walker on a cell of the ridge or the plateau stands on the surface that is drawn there
      cell.grid = Hh
      if cell.hill then
        S.walkAt = S.walkAt or {}; S.walkAt[k] = { grid = Hh }
      elseif not ledgeH and math.max(Hh[2][1], Hh[2][2], Hh[2][3], Hh[1][2], Hh[3][2]) > 0.5 then
        local okW, wk = pcall(map.isWalkableCell, map, cx, cy)
        -- (people stand on the rock where the player may not go)
        if (okW and wk) or (cell.z or 0) > 0 then S.walkAt = S.walkAt or {}; S.walkAt[k] = { grid = Hh } end
      end
      local wx, wz = cx * 16, cy * 16
      for qy = 0, 1 do
        for qx = 0, 1 do
          local function vtx(r, c)
            return { wx + c * 8, Hh[r + 1][c + 1], wz + r * 8 }, uvOf(cell.mt, c * 8, r * 8, qx, qy)
          end
          local c1, u1, v1 = vtx(qy, qx)
          local c2, u2, v2 = vtx(qy, qx + 1)
          local c3, u3, v3 = vtx(qy + 1, qx + 1)
          local c4, u4, v4 = vtx(qy + 1, qx)
          local lift = math.max(c1[2], c2[2], c3[2], c4[2]) - math.min(c1[2], c2[2], c3[2], c4[2])
          local shade = lift == 0 and 1.0 or shadeOf(c1, c2, c3)
          if cell.hill then
            -- (a hill's gentle slopes are lit as level ground; a table: the mesher leaves it as it is, where it darkens a prop's foot)
            if lift < 8 then shade = 1 - 0.012 * lift end
          end
          if cell.hill or lift == 0 then shade = { shade, shade, shade, shade } end
          quads[#quads + 1] = { c1, c2, c3, c4, uv = { { u1, v1 }, { u2, v2 }, { u3, v3 }, { u4, v4 } },
                                -- (a level cell -- a flower bed -- is lit like the meadow round it, or the bed is a chequerboard)
                                shade = shade }
          tris = tris + 2
        end
      end
      nbank = nbank + 1
     end
    end
    -- ROCK STAIRS ACROSS A RIDGE (`side`): all the cells that touch are one flight, sloping evenly from the ground at its west side to
    -- the ground at its east side; where both are level it goes up and over a low hump.
    local seen = {}
    for k0, c0 in pairs(S.bankCells) do
      if c0.side and not seen[k0] then
        local comp, x0, x1 = { k0 }, math.huge, -math.huge
        seen[k0] = true
        local i = 1
        while comp[i] do
          local k = comp[i]; i = i + 1
          local cx = k % 8192
          x0, x1 = math.min(x0, cx), math.max(x1, cx)
          for _, d in ipairs({ 1, -1, 8192, -8192 }) do
            local n = S.bankCells[k + d]
            if n and n.side and not seen[k + d] then seen[k + d] = true; comp[#comp + 1] = k + d end
          end
        end
        -- the level at each side: the lowest walkable floor touching a cell of steps
        local function level(d)
          local best
          for _, k in ipairs(comp) do
            local cx, cy = k % 8192, math.floor(k / 8192)
            local nx, n = cx + d, S.bankCells[k + d]
            local okA, a = pcall(map.isWalkableCell, map, cx, cy)
            local okB, b = pcall(map.isWalkableCell, map, nx, cy)
            if okA and a and okB and b and not (n and n.side) and nx >= 0 and nx < MW then
              local h
              if n then h = (n.mesa and not n.low and n.z) or n.grid and n.grid[2][d < 0 and 3 or 1] or 0
              else local tx = nx * 2 + (d < 0 and 1 or 0); h = hAt(tx, cy * 2) or 0 end
              if best == nil or h < best then best = h end
            end
          end
          return best
        end
        local hw, he = level(-1), level(1)
        hw, he = hw or he or 0, he or hw or 0
        local n = x1 - x0 + 1
        local hump = math.abs(hw - he) < 1 and math.min(14, 2 + 3 * n) or 0
        local function at(px) local t = (px / 16 - x0) / n; return hw + (he - hw) * t + hump * (1 - math.abs(2 * t - 1)) end
        local low = math.min(hw, he)
        for _, k in ipairs(comp) do
          local cx, cy = k % 8192, math.floor(k / 8192)
          local cell = S.bankCells[k]
          for dy = 0, 1 do for dx = 0, 1 do
            local tk = keyOf(cx * 2 + dx, cy * 2 + dy)
            local old = S.shapeAt[tk]
            if old then
              local nu = {}
              for k2, v2 in pairs(old) do nu[k2] = v2 end
              nu.base, nu.h = low, low
              S.shapeAt[tk] = nu
            end
          end end
          S.walkAt = S.walkAt or {}
          S.walkAt[k] = { grid = { { at(cx * 16), at(cx * 16 + 8), at(cx * 16 + 16) }, { at(cx * 16), at(cx * 16 + 8), at(cx * 16 + 16) }, { at(cx * 16), at(cx * 16 + 8), at(cx * 16 + 16) } } }
          local function put(c, uv, shade) quads[#quads + 1] = { c[1], c[2], c[3], c[4], uv = uv, shade = shade }; tris = tris + 2 end
          for q = 0, 3 do
            local qx, qy = q % 2, math.floor(q / 2)
            local X0, X1, Z0, Z1 = cx * 16 + qx * 8, cx * 16 + qx * 8 + 8, cy * 16 + qy * 8, cy * 16 + qy * 8 + 8
            local function uv(px, pz) local u, v = uvOf(cell.mt, px - cx * 16, pz - cy * 16, qx, qy); return { u, v } end
            put({ { X0, at(X0), Z0 }, { X1, at(X1), Z0 }, { X1, at(X1), Z1 }, { X0, at(X0), Z1 } }, { uv(X0, Z0), uv(X1, Z0), uv(X1, Z1), uv(X0, Z1) }, 1.0)
            -- its cheeks, where the flight stands above the ground beside it
            local z, nk = qy == 0 and Z0 or Z1, k + (qy == 0 and -8192 or 8192)
            local nb = S.bankCells[nk]
            if nb and nb.z and not nb.low and not nb.side and nb.z > math.min(at(X0), at(X1)) + 0.5 then
              -- (cut into a mountain: rock from the treads up to the terrace beside it)
              local function rock(px, v) local u, w = uvOf(rockSheet(map).face, px - cx * 16, v, qx, 0); return { u, w } end
              local c = { { X0, at(X0), z }, { X1, at(X1), z }, { X1, nb.z, z }, { X0, nb.z, z } }
              local w = { rock(X0, 8), rock(X1, 8), rock(X1, 0), rock(X0, 0) }
              put(c, w, 0.75); put({ c[4], c[3], c[2], c[1] }, { w[4], w[3], w[2], w[1] }, 0.75)
            end
            if not (S.bankCells[nk] and S.bankCells[nk].side) and math.max(at(X0), at(X1)) > low + 0.5 then
              local c = { { X0, low, z }, { X1, low, z }, { X1, at(X1), z }, { X0, at(X0), z } }
              local w = { uv(X0, Z0), uv(X1, Z0), uv(X1, Z1), uv(X0, Z1) }
              put(c, w, 0.8); put({ c[4], c[3], c[2], c[1] }, { w[4], w[3], w[2], w[1] }, 0.8)
            end
          end
          nbank = nbank + 1
        end
      end
    end
    counts["bank"] = nbank
  end
  local names = {}
  for n, c in pairs(counts) do names[#names + 1] = n .. " " .. c end
  table.sort(names)
  local c = S.setpieceCounts or {}
  ctx.log("gen3 shapes: %s stood %d set piece(s) [%s] (body %d, ring %d) on %d claimed cell(s), %d triangle(s)",
          tostring(map.id), #S.setpieces, table.concat(names, ", "),
          c.body or 0, c.ring or 0, c.cells or 0, tris)
end

-- ==== INTERIORS (Phase 12b) ==================================================
-- A room's back wall stands LOW (24 px, its own bottom three rows of art at real
-- size, one flat colour on top); the furniture painted over the wall rows stands
-- in front of it as a shallow block at its own height, its art on the front face;
-- a TV on the floor stands as a block on the rug; the black outside the room
-- behind a back wall rises with the wall.  Driven by the interior labels
-- (src/import/adventure_red_3d/TileLabels.lua, copied into setpieces.lua as
-- `interiors` by gen_setpieces.lua), so it runs only on an Adventure Red interior
-- tileset pair the labels name.  Same two phases and the same claim as the
-- patterns above: "claim" takes the cells from every later pass and paints a floor
-- under them, "stand" emits the boxes into S.objectQuads.
local WALL_K = { back_wall = true, window = true, door = true }
local FRONT_K = { wall_furniture = true, furniture = true, machine = true, tv = true }
local WALL_H = 24
-- THIN WALLS (user, after 12c): a wall is a slab T px deep standing on the south edge of its last
-- wall row, not a block as deep as its rows; furniture in front of it is a slab too.  What lies
-- behind a wall is the black outside (map top, void) or the room's own floor (a partition).
local WALL_T = 8
-- A PARTITION (a wall with open floor above it: the nurse booth's back wall, a window wall across the room) is
-- seen from both sides and its top is seen from the camera, so it stands PART_T deep and wears the first art row
-- of its run (the lavender band with the glass panes) laid flat on its top at real size (12e)
local PART_T = 16
-- a run with a window or a wall-mounted TV on its face stands taller (the window is two rows of art
-- high) and the window columns are SET BACK WIN_R px into the wall (the user: a window brought
-- forward leaves an empty space behind it; it belongs inside the wall)
local WALL_H_WIN = 32
local WIN_R = 2
local FRONT_T = 16
-- the mesher's own face shades (Voxel3D.FACE_SHADE; the volume top is 0.85)
local SH = { top = 0.85, s = 0.90, e = 0.84, w = 0.72, n = 0.68 }

--- The interior kind table for a tileset pair id ({ [metatile] = kind }), or nil.
function M.interiorKinds(tilesetId, prof)
  prof = prof or loadProfile()
  local t = prof and type(prof.interiors) == "table" and prof.interiors[tostring(tilesetId)]
  return type(t) == "table" and t or nil
end

--- PURE: the room plan from `kindAt(cx, cy)` (a kind string, nil off the map).
--- walls  { cx, a, e, b, wl }  cells a..e of a column stand as back wall (b = the
---                             last wall-kind cell, wl = the wall line of its run)
--- fronts { cx, z0, z1, art0 } cells z0..z1 stand as one block whose art starts at
---                             cell row art0 (it may reach up into the wall rows)
--- objects{ x0, x1, y0, y1 }   a TV on the floor: its last row stands, the rest is floor
--- voids  { cx, cy }           black cells behind a back wall or between rooms, raised black as the wall's top
--- A back wall is a column of wall-kind cells whose cell above is the map top,
--- void or open floor; adjacent columns starting on the same row share one wall line (the
--- deepest of them), and wall furniture inside that line belongs to the wall.
function M.planInterior(kindAt, W, H)
  local taken = {}
  local function key(cx, cy) return cy * 8192 + cx end
  local function k(cx, cy) return kindAt(cx, cy) or "" end
  -- what may stand above a wall's top cell: the map top, the black outside, or
  -- open floor (a partition standing in the room, the nurse booth's back wall)
  local OPEN = { void = true, floor = true, rug = true, mat = true }
  local segs = {}
  for cx = 0, W - 1 do
    for cy = 0, H - 1 do
      if WALL_K[k(cx, cy)] and (cy == 0 or OPEN[k(cx, cy - 1)] or kindAt(cx, cy - 1) == nil) then
        local b = cy
        while b + 1 < H and WALL_K[k(cx, b + 1)] do b = b + 1 end
        segs[#segs + 1] = { cx = cx, a = cy, b = b }
      end
    end
  end
  table.sort(segs, function(p, q)
    if p.a ~= q.a then return p.a < q.a end
    return p.cx < q.cx
  end)
  local i = 1
  while i <= #segs do
    local j = i
    while segs[j + 1] and segs[j + 1].a == segs[i].a and segs[j + 1].cx == segs[j].cx + 1 do j = j + 1 end
    local wl = segs[i].b
    for n = i, j do wl = math.max(wl, segs[n].b) end
    for n = i, j do segs[n].wl = wl end
    i = j + 1
  end
  local plan = { walls = {}, fronts = {}, objects = {}, voids = {} }
  for _, s in ipairs(segs) do
    local e = s.b
    -- (a model a pattern stands in front of the wall -- a plant, a laptop -- does not shorten it:
    -- the wall line stays straight)
    while e < s.wl and (FRONT_K[k(s.cx, e + 1)] or WALL_K[k(s.cx, e + 1)] or k(s.cx, e + 1) == "claimed") do e = e + 1 end
    local e0 = e      -- the line the slab stands on: its neighbours' (the extension below only adds ART rows to its face)
    -- ...AND A WALL CELL RIGHT BELOW THE WALL IS THE WALL'S, WHEREVER ITS NEIGHBOURS STOP (12e).  The two cells under the
    -- framed map on the Pokemon Center's window wall are the wall's red skirting (back_wall); the columns beside them end
    -- earlier (a counter and a desk stand in front there), so the run's line stopped one row short and the skirting was left
    -- to the old pass as a stray block on the floor.
    -- (only for a PARTITION -- open floor above it -- where the neighbours' furniture decides the run's line; a wall against
    -- the map top or the black outside keeps the run's line, as Red's room needs)
    if s.a > 0 and (k(s.cx, s.a - 1) == "floor" or k(s.cx, s.a - 1) == "rug" or k(s.cx, s.a - 1) == "mat") then
      while e + 1 < H and WALL_K[k(s.cx, e + 1)] and not taken[key(s.cx, e + 1)] do e = e + 1 end
    end
    for r = s.a, e do taken[key(s.cx, r)] = true end
    plan.walls[#plan.walls + 1] = { cx = s.cx, a = s.a, e = e, b = s.b, wl = s.wl, ext = e > s.wl or nil, l0 = (e ~= e0) and e0 or nil }
    -- A COUNTER THAT ENDS AGAINST THE WALL (the nurse's booth) hid the wall's last row: its column stood one cell further back than its
    -- neighbours and left a black hole at each corner of the booth.  The slab stands on the run's line, in the art of the nearest whole column.
    if e < s.wl and k(s.cx, e + 1) == "counter" and not (plan.walls[#plan.walls].ext) then
      for d = 1, 4 do
        for _, q in ipairs(segs) do
          if q.a == s.a and q.wl == s.wl and q.b == q.wl and math.abs(q.cx - s.cx) == d and k(q.cx, q.wl) == "back_wall" and k(q.cx, q.a) == "back_wall" and not plan.walls[#plan.walls].artOf then
            plan.walls[#plan.walls].artOf, plan.walls[#plan.walls].l0 = q.cx, s.wl
          end
        end
      end
    end
    -- ONE cell deep: the row just in front of the wall line (a stool or a table
    -- further out is free-standing furniture, not the wall's)
    if e == s.wl then
      local c = e
      if c + 1 < H and FRONT_K[k(s.cx, c + 1)] and not taken[key(s.cx, c + 1)] then c = c + 1 end
      if c > e then
        for r = e + 1, c do taken[key(s.cx, r)] = true end
        plan.fronts[#plan.fronts + 1] = { cx = s.cx, z0 = e + 1, z1 = c, art0 = (e > s.b) and (s.b + 1) or (e + 1) }
      end
    end
    local r = s.a - 1
    while r >= 0 and k(s.cx, r) == "void" and not taken[key(s.cx, r)] do
      taken[key(s.cx, r)] = true
      plan.voids[#plan.voids + 1] = { cx = s.cx, cy = r }
      r = r - 1
    end
  end
  -- ...and the black BETWEEN rooms: a void cell with room on both sides of it,
  -- along its row or its column, is a partition (the user, 12b).  The outer
  -- border never has room on its far side, so it stays flat and hides nothing.
  local function room(cx, cy) local q = kindAt(cx, cy); return q ~= nil and q ~= "void" end
  local function sandwiched(cx, cy)
    local a, b = false, false
    for x = cx - 1, 0, -1 do if room(x, cy) then a = true break end end
    for x = cx + 1, W - 1 do if room(x, cy) then b = true break end end
    if a and b then return true end
    a, b = false, false
    for y = cy - 1, 0, -1 do if room(cx, y) then a = true break end end
    for y = cy + 1, H - 1 do if room(cx, y) then b = true break end end
    return a and b
  end
  for cy = 0, H - 1 do
    for cx = 0, W - 1 do
      if k(cx, cy) == "void" and not taken[key(cx, cy)] and sandwiched(cx, cy) then
        taken[key(cx, cy)] = true
        plan.voids[#plan.voids + 1] = { cx = cx, cy = cy }
      end
    end
  end
  for cy = 0, H - 1 do
    for cx = 0, W - 1 do
      if k(cx, cy) == "tv" and not taken[key(cx, cy)] then
        local o = { x0 = cx, x1 = cx, y0 = cy, y1 = cy }
        local stack = { { cx, cy } }
        taken[key(cx, cy)] = true
        while #stack > 0 do
          local c = table.remove(stack)
          o.x0, o.x1 = math.min(o.x0, c[1]), math.max(o.x1, c[1])
          o.y0, o.y1 = math.min(o.y0, c[2]), math.max(o.y1, c[2])
          for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
            local nx, ny = c[1] + d[1], c[2] + d[2]
            if nx >= 0 and ny >= 0 and nx < W and ny < H and k(nx, ny) == "tv" and not taken[key(nx, ny)] then
              taken[key(nx, ny)] = true
              stack[#stack + 1] = { nx, ny }
            end
          end
        end
        plan.objects[#plan.objects + 1] = o
      end
    end
  end
  return plan, taken
end

-- the floor a claimed cell is painted with: the commonest flat tile beside it
local function paintFloor(S, cells, keyOf, dirs4)
  local mapGround, gn, gv = nil, 0, {}
  for k, s in pairs(S.shapeAt) do
    if s and s.flat and s.class == "ground" and not S.setpiece[k] then
      local t = S.tileAt[k]
      if t then
        gv[t] = (gv[t] or 0) + 1
        if gv[t] > gn then mapGround, gn = t, gv[t] end
      end
    end
  end
  for _, c in ipairs(cells) do
    local votes, best, bestN = {}, nil, 0
    for r = 1, 3 do
      for dy = 0, 1 do
        for dx = 0, 1 do
          local btx, bty = c[1] * 2 + dx, c[2] * 2 + dy
          for _, dd in ipairs(dirs4) do
            local nk = keyOf(btx + dd[1] * r, bty + dd[2] * r)
            local ns = S.shapeAt[nk]
            if ns and ns.flat and ns.class ~= "void" and ns.class ~= "water" and not S.setpiece[nk] then
              local t = S.tileAt[nk]
              if t then
                votes[t] = (votes[t] or 0) + 1
                if votes[t] > bestN then best, bestN = t, votes[t] end
              end
            end
          end
        end
      end
      if best then break end
    end
    best = best or mapGround
    for dy = 0, 1 do
      for dx = 0, 1 do
        local tk = keyOf(c[1] * 2 + dx, c[2] * 2 + dy)
        S.ground[tk] = best or S.ground[tk]
      end
    end
  end
end

--- THE UPPER FLOOR (12e).  A set piece whose pattern carries `upper` ({ rise, rects }) leads to a floor `rise` px
--- above its own: the cells of the rectangles (relative to the piece's NW cell) take that height the way the synthetic
--- levels pass raises a terrace -- `S.synthZ` for everything that stands on them, the flat floor shapes for the mesher --
--- and a walker on a walkable one stands at it (`S.walkAt`, answered by Structures.walkSurface).  Runs right after the
--- synthetic levels pass, which resets `S.synthZ`, and before anything is stood.
function M.upperFloor(S, map, ctx)
  if not (S and S.isGen3) or S.outdoor then return end
  local W, H = map.def.width, map.def.height
  for _, sp in ipairs(S.setpieces or {}) do
    local up = sp.upper
    if up and up.rects then
      S.synthZ = S.synthZ or {}
      S.arUpperZ = S.arUpperZ or {}           -- only what THIS pass raised (other maps carry synthZ values of their own)
      S.walkAt = S.walkAt or {}
      local h, raised, walk = up.rise, 0, 0
      for _, r in ipairs(up.rects) do
        for cy = math.max(0, sp.oy + r[2]), math.min(H - 1, sp.oy + r[4]) do
          for cx = math.max(0, sp.ox + r[1]), math.min(W - 1, sp.ox + r[3]) do
            S.synthZ[cy * 8192 + cx] = h
            S.arUpperZ[cy * 8192 + cx] = h
            for dy = 0, 1 do
              for dx = 0, 1 do
                local kk = ctx.keyOf(cx * 2 + dx, cy * 2 + dy)
                local old = S.shapeAt[kk]
                -- A CLAIMED TILE (a plant's pot) keeps the shape it had as a wall, 16 px tall; lifted onto
                -- the upper floor by `synthZ` that column stood 16 px above the floor the model stands on.
                -- Its height is the floor's own.
                if old and S.skip[kk] and not old.override and (old.h or 0) < h then
                  local nu = {}
                  for k2, v2 in pairs(old) do nu[k2] = v2 end
                  nu.h = h
                  S.shapeAt[kk] = nu
                  S.runs[kk] = nil
                  old = nu
                end
                if old and not old.override and old.flat and old.class == "ground" and not S.skip[kk] and (old.h or 0) ~= h then
                  local nu = {}
                  for k2, v2 in pairs(old) do nu[k2] = v2 end
                  nu.h = h
                  nu.authored = true
                  S.shapeAt[kk] = nu
                  S.runs[kk] = nil
                  raised = raised + 1
                end
              end
            end
            local okW, walkable = pcall(map.isWalkableCell, map, cx, cy)
            if okW and walkable and not S.walkAt[cy * 8192 + cx] then
              S.walkAt[cy * 8192 + cx] = { flat = h }
              walk = walk + 1
            end
          end
        end
      end
      -- EVERY CLAIMED TILE SAYS WHAT IT STANDS ON.  A claimed cell with no base borrows one from its neighbours
      -- (Structures.stampGround), and the cells of a wall run next to the upper floor borrowed the upper floor's: the
      -- floor painted under them rose a storey and showed a floor-textured cliff across the wall's face.
      local based = 0
      for cy = 0, H - 1 do
        for cx = 0, W - 1 do
          local z = S.arUpperZ[cy * 8192 + cx] or 0
          for dy = 0, 1 do
            for dx = 0, 1 do
              local kk = ctx.keyOf(cx * 2 + dx, cy * 2 + dy)
              local old = S.shapeAt[kk]
              if old and S.skip[kk] and type(old.base) ~= "number" then
                local nu = {}
                for k2, v2 in pairs(old) do nu[k2] = v2 end
                nu.base = z
                S.shapeAt[kk] = nu
                based = based + 1
              end
            end
          end
        end
      end
      ctx.log("gen3 shapes: %s upper floor: %d px over %d rectangle(s), %d tile(s) raised, %d walkable cell(s), %d claimed tile(s) based",
              tostring(map.id), h, #up.rects, raised, walk, based)
    end
  end
end

function M.interior(S, map, x0, x1, y0, y1, phase, ctx)
  if not (S and S.isGen3) or S.outdoor then return end
  local kinds = M.interiorKinds(map.tileset and map.tileset.id)
  if not kinds then return end
  local keyOf = ctx.keyOf
  local W, H = map.def.width, map.def.height
  if phase == "claim" then
    local function metaAt(cx, cy)
      if cx < 0 or cy < 0 or cx >= W or cy >= H then return nil end
      return ctx.metaAt(cx, cy)
    end
    local function kindAt(cx, cy)
      local m = metaAt(cx, cy)
      if m == nil then return nil end
      -- a cell a pattern already took is nobody's wall
      local tk = keyOf(cx * 2, cy * 2)
      if S.setpiece and S.setpiece[tk] then return "claimed" end
      return kinds[m] or "unlabelled"
    end
    local plan = M.planInterior(kindAt, W, H)
    -- A NOTCH IN A ROOM'S TOP EDGE (user, N08): where a wall column stands 1-2 rows nearer the player
    -- than the wall column right beside it (the alcove window and the main wall), a short wall at 90
    -- degrees joins the two faces, so the lower wall does not read as a slab standing alone.  It
    -- stands inside the nearer column, on the side that touches the farther wall.
    plan.connectors = {}
    do
      local byCol = {}
      for _, w in ipairs(plan.walls) do byCol[w.cx] = byCol[w.cx] or {}; table.insert(byCol[w.cx], w) end
      for _, w in ipairs(plan.walls) do
        w.line = w.l0 or w.e     -- a column whose face wears extra rows below its slab keeps its neighbours' line
        for _, d in ipairs({ -1, 1 }) do
          for _, v in ipairs(byCol[w.cx + d] or {}) do
            if v.a < w.a and v.e < w.e and w.e - v.e <= 2 then
              plan.connectors[#plan.connectors + 1] = { w = w, v = v, side = d }
            end
          end
        end
      end
      if #plan.connectors > 0 then
        ctx.log("gen3 shapes: %s interior: %d wall connector(s) at a notch in the room's top edge", tostring(map.id), #plan.connectors)
      end
    end
    -- ---- pixels: colours and the furniture's own top, read off the art ----
    local data = ctx.atlas and ctx.atlas() or nil
    local perRow = ctx.geom[1]
    local function pix(cx, cy, px, py)        -- px, py in the cell's 16x16
      local mt = metaAt(cx, cy)
      if not (data and mt) then return nil end
      local t = mt * 4 + math.floor(py / 8) * 2 + math.floor(px / 8)
      local ax, ay = (t % perRow) * 8 + px % 8, math.floor(t / perRow) * 8 + py % 8
      local ok, r, g, b, a = pcall(data.getPixel, data, ax, ay)
      if not ok then return nil end
      return r, g, b, a
    end
    local function texel(cx, cy, px, py) return { metaAt(cx, cy), px + 0.5, py + 0.5 } end
    -- the commonest opaque colour of the cells, as one texel of it
    local function commonest(cells)
      local n, best, bestN = {}, nil, 0
      for _, c in ipairs(cells) do
        for py = 0, 15 do
          for px = 0, 15 do
            local r, g, b, a = pix(c[1], c[2], px, py)
            if r and a > 0.5 then
              local q = math.floor(r * 31 + 0.5) * 1024 + math.floor(g * 31 + 0.5) * 32 + math.floor(b * 31 + 0.5)
              n[q] = (n[q] or 0) + 1
              if n[q] > bestN then best, bestN = texel(c[1], c[2], px, py), n[q] end
            end
          end
        end
      end
      return best
    end
    -- the colour a block's top wears: the commonest opaque colour of the four art
    -- rows from map pixel row `y` down (its own top edge, not the whole cell)
    local function topColour(cx, y)
      local n, best, bestN = {}, nil, 0
      for yy = y, y + 3 do
        local cy, py = math.floor(yy / 16), yy % 16
        for px = 0, 15 do
          local r, g, b, a = pix(cx, cy, px, py)
          if r and a > 0.5 then
            local q = math.floor(r * 31 + 0.5) * 1024 + math.floor(g * 31 + 0.5) * 32 + math.floor(b * 31 + 0.5)
            n[q] = (n[q] or 0) + 1
            if n[q] > bestN then best, bestN = texel(cx, cy, px, py), n[q] end
          end
        end
      end
      return best
    end
    local function same(cx, cy, px, py, rx, ry)
      local r1, g1, b1, a1 = pix(cx, cy, px, py)
      local r2, g2, b2, a2 = pix(rx, ry, px, py)
      if not (r1 and r2) then return false end
      if a1 <= 0.5 then return true end
      return a2 > 0.5 and math.abs(r1 - r2) + math.abs(g1 - g2) + math.abs(b1 - b2) < 0.06
    end
    -- the wall top colour: the commonest colour of the back_wall cells of the
    -- wall run (windows and doors are not the wall's colour)
    local wallOf = {}
    for _, w in ipairs(plan.walls) do wallOf[w.a * 8192 + w.cx] = w end
    local runTop = {}
    for _, w in ipairs(plan.walls) do
      local id = w.a .. ":" .. w.wl
      if runTop[id] == nil then
        local cells = {}
        for _, v in ipairs(plan.walls) do
          if v.a == w.a and v.wl == w.wl then
            for r = v.a, v.b do
              if kindAt(v.cx, r) == "back_wall" then cells[#cells + 1] = { v.cx, r } end
            end
          end
        end
        if #cells == 0 then cells = { { w.cx, w.a } } end
        -- THE TOP IS THE WALL'S CAP COLOUR: the commonest colour of the top four art rows of the run's
        -- first row (teal under a yellow skirting, grey stripes), not of the whole art, which a skirting
        -- or a window frame can outvote
        local n, best, bestN = {}, nil, 0
        for _, c in ipairs(cells) do
          for yy = c[2] * 16, c[2] * 16 + 3 do
            for px = 0, 15 do
              local r, g, b, a = pix(c[1], math.floor(yy / 16), px, yy % 16)
              if r and a > 0.5 then
                local q = math.floor(r * 31 + 0.5) * 1024 + math.floor(g * 31 + 0.5) * 32 + math.floor(b * 31 + 0.5)
                n[q] = (n[q] or 0) + 1
                if n[q] > bestN then best, bestN = texel(c[1], math.floor(yy / 16), px, yy % 16), n[q] end
              end
            end
          end
        end
        runTop[id] = best or commonest(cells) or false
      end
      w.top = runTop[id] or nil
    end
    -- a windowed run stands WALL_H_WIN high; the window columns themselves stand WIN_R proud
    local runWin = {}
    for _, w in ipairs(plan.walls) do
      w.win = kindAt(w.cx, w.e) == "window" or (w.e - 1 >= w.a and kindAt(w.cx, w.e - 1) == "window")
      if w.win then runWin[w.a .. ":" .. w.wl] = true end
    end
    for _, w in ipairs(plan.walls) do w.h = runWin[w.a .. ":" .. w.wl] and WALL_H_WIN or WALL_H end
    -- a front block stands from the first art row that is not the wall drawn
    -- behind it (compared with the nearest pure back_wall cell on the same row)
    -- (12 cells each way: Trovita's library is 22 wide, a row of bookcases with bare wall only at its ends)
    local function refWall(cx, cy)
      for d = 1, 12 do
        for _, x in ipairs({ cx - d, cx + d }) do
          if kindAt(x, cy) == "back_wall" then return x end
        end
      end
      return nil
    end
    for _, f in ipairs(plan.fronts) do
      local top = f.art0 * 16
      local done = false
      for cy = f.art0, f.z1 do
        local rx = refWall(f.cx, cy)
        for py = 0, 15 do
          local wallRow = false
          if rx then
            local m = 0
            for px = 0, 15 do if same(f.cx, cy, px, py, rx, cy) then m = m + 1 end end
            wallRow = m >= 13
          else
            local m = 0
            for px = 0, 15 do
              local _, _, _, a = pix(f.cx, cy, px, py)
              if a and a <= 0.5 then m = m + 1 end
            end
            wallRow = m >= 16
          end
          if not wallRow then top = cy * 16 + py; done = true; break end
        end
        if done then break end
      end
      f.topY = top
      f.h = math.min(WALL_H, math.max(8, (f.z1 + 1) * 16 - top))
      f.topY = (f.z1 + 1) * 16 - f.h
      local ty, tc = math.floor(top / 16), top % 16
      f.top = topColour(f.cx, top) or commonest({ { f.cx, ty } }) or texel(f.cx, ty, 8, math.min(15, tc + 1))
    end
    -- a TV on the floor: its first opaque art row is its top
    for _, o in ipairs(plan.objects) do
      local top = (o.y1 + 1) * 16 - 8
      for y = o.y0 * 16, (o.y1 + 1) * 16 - 1 do
        local hit = false
        for cx = o.x0, o.x1 do
          for px = 0, 15 do
            local _, _, _, a = pix(cx, math.floor(y / 16), px, y % 16)
            if a and a > 0.5 then hit = true break end
          end
          if hit then break end
        end
        if hit then top = y break end
      end
      o.topY, o.h = top, (o.y1 + 1) * 16 - top
      o.top = topColour(o.x0, top) or commonest({ { o.x0, math.floor(top / 16) } })
    end
    -- a raised void keeps its own black: it is the top of the wall, as in 2D (the
    -- user, 12b review: wall-coloured partitions looked wrong and too large)
    for _, v in ipairs(plan.voids) do v.top = texel(v.cx, v.cy, 8, 8) end
    -- ---- claim ----
    local cells = {}
    local function claim(cx, cy)
      cells[#cells + 1] = { cx, cy }
      for dy = 0, 1 do
        for dx = 0, 1 do
          local tk = keyOf(cx * 2 + dx, cy * 2 + dy)
          S.setpiece[tk] = true
          S.skip[tk] = true
        end
      end
    end
    S.setpiece = S.setpiece or {}
    local blackMt = nil
    for id, kd in pairs(kinds) do
      if kd == "void" and id < 640 and (blackMt == nil or id < blackMt) then blackMt = id end
    end
    local function paintBlack(cx, cy)
      for dy = 0, 1 do
        for dx = 0, 1 do
          S.ground[keyOf(cx * 2 + dx, cy * 2 + dy)] = (blackMt or 8) * 4
        end
      end
    end
    -- a void cell stays FLAT, wearing its own art (black, the half-black edge of a room, the mat's
    -- lower sliver): the volume pass no longer builds the slivers up as little walls, and nothing
    -- is raised to hide a pit
    local voidCells = {}
    for cy = 0, H - 1 do
      for cx = 0, W - 1 do
        if kindAt(cx, cy) == "void" then
          claim(cx, cy)
          voidCells[#voidCells + 1] = { cx, cy }
        end
      end
    end
    for _, c in ipairs(voidCells) do
      local m = metaAt(c[1], c[2])
      for dy = 0, 1 do
        for dx = 0, 1 do
          S.ground[keyOf(c[1] * 2 + dx, c[2] * 2 + dy)] = m * 4 + dy * 2 + dx
        end
      end
    end
    cells = {}
    -- behind a wall: black where the wall backs on the outside, the floor of the room where it
    -- stands as a partition
    local blackBehind = {}
    for _, w in ipairs(plan.walls) do
      -- (the label of the cell above, not "claimed": the void cells were claimed a moment ago)
      local am = metaAt(w.cx, w.a - 1)
      local above = am and (kinds[am] or "unlabelled") or nil
      local black = (above == nil or above == "void" or above == "unlabelled")
      w.partition = not black
      for r = w.a, w.e do
        claim(w.cx, r)
        if black and r <= w.line then blackBehind[#blackBehind + 1] = { w.cx, r } end
      end
    end
    local wallFloor = {}
    do
      local isBlack = {}
      for _, c in ipairs(blackBehind) do isBlack[c[2] * 8192 + c[1]] = true end
      for _, c in ipairs(cells) do
        if not isBlack[c[2] * 8192 + c[1]] then wallFloor[#wallFloor + 1] = c end
      end
    end
    for _, c in ipairs(blackBehind) do paintBlack(c[1], c[2]) end
    -- THE FLOOR BEHIND A PARTITION IS THE ROOM'S PLAIN FLOOR.  The neighbour vote below picked metatile 695 (the pale
    -- floor with a lavender trim along its bottom edge) for the rows behind the nurse booth's wall, and every claimed
    -- row then showed that trim as a bar floating above the booth (12e).  Take the commonest floor metatile of the
    -- room instead and lay its four own tiles.
    do
      local isPart = {}
      for _, w in ipairs(plan.walls) do
        if w.partition then for r = w.a, w.e do isPart[r * 8192 + w.cx] = true end end
      end
      if next(isPart) then
        local n, plainMt, plainN = {}, nil, 0
        for cy = 0, H - 1 do
          for cx = 0, W - 1 do
            local m = metaAt(cx, cy)
            if m and kinds[m] == "floor" then
              n[m] = (n[m] or 0) + 1
              if n[m] > plainN then plainMt, plainN = m, n[m] end
            end
          end
        end
        local rest = {}
        for _, c in ipairs(wallFloor) do
          if plainMt and isPart[c[2] * 8192 + c[1]] then
            for dy = 0, 1 do
              for dx = 0, 1 do S.ground[keyOf(c[1] * 2 + dx, c[2] * 2 + dy)] = plainMt * 4 + dy * 2 + dx end
            end
          else
            rest[#rest + 1] = c
          end
        end
        wallFloor = rest
        -- ...and the floor row just north of a partition: a trim tile there (695: the pale floor with a lavender
        -- line along its bottom edge, drawn under a wall's base in 2D) now sits two rows away from the slab and
        -- reads as a stray bar, so it takes the plain floor too (the shaded 642 stays)
        if plainMt then
          for _, w in ipairs(plan.walls) do
            if w.partition then
              local am = metaAt(w.cx, w.a - 1)
              if am and kinds[am] == "floor" and am ~= plainMt and am ~= 642 then
                for dy = 0, 1 do
                  for dx = 0, 1 do S.ground[keyOf(w.cx * 2 + dx, (w.a - 1) * 2 + dy)] = plainMt * 4 + dy * 2 + dx end
                end
              end
            end
          end
        end
      end
    end
    cells = wallFloor
    for _, f in ipairs(plan.fronts) do for r = f.z0, f.z1 do claim(f.cx, r) end end
    for _, o in ipairs(plan.objects) do
      for cy = o.y0, o.y1 do for cx = o.x0, o.x1 do claim(cx, cy) end end
    end
    -- the floor under a partition, a block or an object is hidden; under the TV's back row it
    -- is the rug you see
    paintFloor(S, cells, keyOf, ctx.dirs4)
    S.arInterior = plan
    local fr = {}
    for _, f in ipairs(plan.fronts) do fr[#fr + 1] = ("%d:%d-%d h%d"):format(f.cx, f.z0, f.z1, f.h) end
    for _, o in ipairs(plan.objects) do fr[#fr + 1] = ("tv %d-%d,%d-%d h%d"):format(o.x0, o.x1, o.y0, o.y1, o.h) end
    local nPart = 0
    for _, w in ipairs(plan.walls) do if w.partition then nPart = nPart + 1 end end
    ctx.log("gen3 shapes: %s interior: %d wall column(s) (%d partition), %d front block(s), %d object(s), %d void cell(s) claimed [%s]",
            tostring(map.id), #plan.walls, nPart, #plan.fronts, #plan.objects, #plan.voids, table.concat(fr, " "))
    return
  end

  -- ---- stand ----
  local plan = S.arInterior
  if not plan then return end
  local perRow, atlasW, atlasH = ctx.geom[1], ctx.geom[2], ctx.geom[3]
  local quads = S.objectQuads
  -- (px, py) in the metatile's 16x16, inside quadrant (qx, qy): the quadrant is
  -- the tile the whole quad samples, never worked out per vertex (an edge at 8
  -- belongs to the tile on either side of it)
  local function uvOf(mt, px, py, qx, qy)
    qx = qx or math.min(1, math.floor(px / 8))
    qy = qy or math.min(1, math.floor(py / 8))
    local t = mt * 4 + qy * 2 + qx
    local lx = math.min(7.98, math.max(0.02, px - qx * 8))
    local ly = math.min(7.98, math.max(0.02, py - qy * 8))
    return { ((t % perRow) * 8 + lx) / atlasW, (math.floor(t / perRow) * 8 + ly) / atlasH }
  end
  local metaAt = ctx.metaAt
  -- the height of what this pass stands on each cell, for culling hidden faces
  local hAt = {}
  local function hk(cx, cy) return cy * 8192 + cx end
  for _, w in ipairs(plan.walls) do hAt[hk(w.cx, w.line or w.e)] = w.h or WALL_H end
  for _, f in ipairs(plan.fronts) do for r = f.z0, f.z1 do hAt[hk(f.cx, r)] = f.h end end
  for _, o in ipairs(plan.objects) do for cx = o.x0, o.x1 do hAt[hk(cx, o.y1)] = o.h end end
  local function baseAt(cx, cy)
    -- On a map with an UPPER FLOOR (see M.upperFloor) a cell stands at that height if it is one of its cells and on the
    -- lobby floor (0) if not: asking stampGround read the raised cells beside a wall cell and stood the booth's and the
    -- window wall's slabs on the upper floor, a whole storey too high.
    if S.arUpperZ then return S.arUpperZ[cy * 8192 + cx] or 0 end
    local okG, g = pcall(ctx.stampGround, cx * 2, cy * 2)
    return (okG and tonumber(g)) or 0
  end
  local nq = 0
  local function quad(c, uv, shade)
    quads[#quads + 1] = { c[1], c[2], c[3], c[4], uv = uv, shade = shade }
    nq = nq + 1
  end
  local function flatUV(t)
    local u = uvOf(t[1], t[2], t[3])
    return { u, u, u, u }
  end
  -- a cell column [x, x+16] x [z0, z1] up to `h` above `base`: a flat top and
  -- flat sides where nothing of this pass stands as high beside it
  local function column(cx, cy, z0, z1, base, h, top, south, forceSides, noTop)
    local x0, x1 = cx * 16, cx * 16 + 16
    local y1 = base + h
    local tuv = flatUV(top)
    if not noTop then quad({ { x0, y1, z0 }, { x1, y1, z0 }, { x1, y1, z1 }, { x0, y1, z1 } }, tuv, SH.top) end
    local function side(nh, c, shade)
      local lo = base + math.min(h, nh or 0)
      if y1 - lo < 0.25 then return end
      local cc = {}
      for i2, p in ipairs(c) do cc[i2] = { p[1], (p[2] == 0) and lo or y1, p[3] } end
      quad(cc, tuv, shade)
    end
    side(not forceSides and hAt[hk(cx - 1, cy)] or 0, { { x0, 0, z0 }, { x0, 0, z1 }, { x0, 1, z1 }, { x0, 1, z0 } }, SH.w)
    side(not forceSides and hAt[hk(cx + 1, cy)] or 0, { { x1, 0, z1 }, { x1, 0, z0 }, { x1, 1, z0 }, { x1, 1, z1 } }, SH.e)
    side(hAt[hk(cx, cy - 1)], { { x1, 0, z0 }, { x0, 0, z0 }, { x0, 1, z0 }, { x1, 1, z0 } }, SH.n)
    if south == nil then
      side(hAt[hk(cx, cy + 1)], { { x0, 0, z1 }, { x1, 0, z1 }, { x1, 1, z1 }, { x0, 1, z1 } }, SH.s)
    end
  end
  -- the south face of column cx at z, wearing the art rows [artTop, artBot) of
  -- that column 1:1 (artBot at the floor), cut on the 8 px tile grid
  local function artFace(cx, z, base, artTop, artBot, fromH, artOf)
    local x0 = cx * 16
    local hidden = artBot - (fromH or 0)       -- art rows at or below this are behind what stands in front
    local y = artTop
    while y < artBot and y < hidden do
      local yn = math.min(artBot, hidden, (math.floor(y / 8) + 1) * 8)
      local cy = math.floor(y / 16)
      local py0, py1 = y - cy * 16, yn - cy * 16
      local qy = math.floor(py0 / 8)
      local mt = metaAt(artOf or cx, cy)
      if mt then
        local hTop, hBot = base + (artBot - y), base + (artBot - yn)
        for q = 0, 1 do
          local px0, px1 = q * 8, q * 8 + 8
          quad({ { x0 + px0, hBot, z }, { x0 + px1, hBot, z }, { x0 + px1, hTop, z }, { x0 + px0, hTop, z } },
               { uvOf(mt, px0, py1, q, qy), uvOf(mt, px1, py1, q, qy),
                 uvOf(mt, px1, py0, q, qy), uvOf(mt, px0, py0, q, qy) }, SH.s)
        end
      end
      y = yn
    end
  end
  local nw = 0
  for _, w in ipairs(plan.walls) do
    if w.top then
      local line = w.line or w.e
      local base = baseAt(w.cx, w.e)
      local front = (line + 1) * 16                 -- where the wall's face stands
      local artFront = (w.e + 1) * 16               -- the art rows it wears: its own bottom rows
      local wh = w.h or WALL_H
      local rel = w.win and WIN_R or 0
      if w.partition then
        -- the first art row of the run (its band of glass panes) on the top face, 16 x 16 px 1:1, cut on the 8 px tile grid
        local mt = metaAt(w.cx, w.a)
        local zN = front - PART_T
        column(w.cx, line, zN, front, base, wh, w.top, true, nil, mt ~= nil)
        if mt then
          local x0, y1 = w.cx * 16, base + wh
          for qy = 0, 1 do
            for qx = 0, 1 do
              local xa, xb = x0 + qx * 8, x0 + qx * 8 + 8
              local za, zb = zN + qy * 8, zN + qy * 8 + 8
              quad({ { xa, y1, za }, { xb, y1, za }, { xb, y1, zb }, { xa, y1, zb } },
                   { uvOf(mt, qx * 8, qy * 8, qx, qy), uvOf(mt, qx * 8 + 8, qy * 8, qx, qy),
                     uvOf(mt, qx * 8 + 8, qy * 8 + 8, qx, qy), uvOf(mt, qx * 8, qy * 8 + 8, qx, qy) }, SH.top)
            end
          end
        end
        rel = 0
      else
        column(w.cx, line, front - WALL_T, front - rel, base, wh, w.top, true)
      end
      if w.artOf then artFront = front end
      artFace(w.cx, front - rel, base, artFront - wh, artFront, hAt[hk(w.cx, line + 1)] or 0, w.artOf)
      -- the returns of the recess: the neighbouring wall's side faces, 2 px deep, wearing the cap colour
      if rel > 0 then
        local x0, x1 = w.cx * 16, w.cx * 16 + 16
        local tuv = flatUV(w.top)
        local function isFlush(cx)
          for _, v in ipairs(plan.walls) do
            if v.cx == cx and (v.line or v.e) == (w.line or w.e) then return not v.win end
          end
          return false
        end
        if isFlush(w.cx - 1) then
          quad({ { x0, base, front - rel }, { x0, base, front }, { x0, base + wh, front }, { x0, base + wh, front - rel } }, tuv, SH.e)
        end
        if isFlush(w.cx + 1) then
          quad({ { x1, base, front }, { x1, base, front - rel }, { x1, base + wh, front - rel }, { x1, base + wh, front } }, tuv, SH.w)
        end
      end
      nw = nw + 1
    end
  end
  for _, c in ipairs(plan.connectors or {}) do
    local w, v = c.w, c.v
    if w.top then
      local base = baseAt(w.cx, w.e)
      local h = math.max(w.h or WALL_H, v.h or WALL_H)
      local zN, zS = (v.e + 1) * 16 - WALL_T, (w.e + 1) * 16 - WALL_T      -- from the far wall's slab to the near wall's slab
      local xb = (c.side > 0) and (w.cx * 16 + 16) or (w.cx * 16)          -- the boundary with the far wall's column
      local xa, xc = (c.side > 0) and (xb - WALL_T) or xb, (c.side > 0) and xb or (xb + WALL_T)
      local tuv = flatUV(w.top)
      local y1 = base + h
      quad({ { xa, y1, zN }, { xc, y1, zN }, { xc, y1, zS }, { xa, y1, zS } }, tuv, SH.top)
      -- the face towards the room (the side away from the far wall's column is the black outside)
      if c.side > 0 then
        quad({ { xc, base, zS }, { xc, base, zN }, { xc, y1, zN }, { xc, y1, zS } }, tuv, SH.e)
        quad({ { xa, base, zN }, { xa, base, zS }, { xa, y1, zS }, { xa, y1, zN } }, tuv, SH.w)
      else
        quad({ { xa, base, zN }, { xa, base, zS }, { xa, y1, zS }, { xa, y1, zN } }, tuv, SH.w)
        quad({ { xc, base, zS }, { xc, base, zN }, { xc, y1, zN }, { xc, y1, zS } }, tuv, SH.e)
      end
      quad({ { xc, base, zN }, { xa, base, zN }, { xa, y1, zN }, { xc, y1, zN } }, tuv, SH.n)
    end
  end
  for _, f in ipairs(plan.fronts) do
    local base = baseAt(f.cx, f.z1)
    local front = (f.z1 + 1) * 16
    column(f.cx, f.z1, front - FRONT_T, front, base, f.h, f.top, true)
    artFace(f.cx, front, base, f.topY, front, hAt[hk(f.cx, f.z1 + 1)] or 0)
  end
  for _, o in ipairs(plan.objects) do
    if o.top then
      local base = baseAt(o.x0, o.y1)
      for cx = o.x0, o.x1 do
        column(cx, o.y1, (o.y1 + 1) * 16 - FRONT_T, (o.y1 + 1) * 16, base, o.h, o.top, true)
        artFace(cx, (o.y1 + 1) * 16, base, o.topY, (o.y1 + 1) * 16, 0)
      end
    end
  end
  ctx.log("gen3 shapes: %s interior: stood %d wall column(s), %d front block(s), %d object(s), %d void cell(s) (%d quad(s))",
          tostring(map.id), nw, #plan.fronts, #plan.objects, #plan.voids, nq)
end

return M
