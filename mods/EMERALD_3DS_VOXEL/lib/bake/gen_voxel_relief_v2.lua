-- e3dsrel1: the Emerald 3DS dev 3410f93 additions to gen_voxel_relief.py,
-- installed by gen_voxel_relief.lua only when S.v2 (the shipping 3a1afea bake
-- never loads this file, so its relief.bin stays byte-identical).
--
--   * voxel_cable.plain over the analysis arts (layout_art, terrace_art,
--     own_art: a cable car's overlay tiles read as the ground they twin)
--   * caves read as the General's mountain (py 588-950): CAVE_* constants,
--     is_cave, CaveArt, and terrace_art / terrace_own_id's cave branches
--   * map_topology() -> links, alternates (py 1303-1341; voxel_terraces
--     3410f93 calls it: `local links, alt = gr.map_topology()`)
--   * the "UPRT" / "STEP" tail tables (py 4760-4990): upright_cells,
--     plain_face, riser_mask, step_cells, tail_blob, apply_tail_tables
--
-- Lua shapes (beside gen_voxel_relief.lua's):
--   * CaveArt:get_cells() -> {[pyx.xy(x, y)] = General metatile} (Python's
--     .cells dict, read with .get), CaveArt:get_lips() -> {[pyx.xy] = true},
--     art.back {[General metatile] = own metatile}, art.drawn {[m] = true}
--   * upright set / step dict keys: lay * 65536 + y * 256 + x (sorts as
--     Python's (lay, y, x) key)
-- (Python's _hash64 / set_order / commonest rewrites, map_topology's single
-- read, _gauss_seidel's active list, the summed-area vote, drawn_regions /
-- drawn_region_widths / drawn_drop_runs, _cut_mask's colour masks,
-- plain_ground's row index and image_pixels are speed-only: same results,
-- nothing to port.)

local V, S = ...
return function(M)
  local py = V.require("bake/py")
  local json = V.require("bake/json")
  local pyx = V.require("bake/gen_voxel_relief_pyx")
  local bit = require("bit")
  local band, rshift = bit.band, bit.rshift
  local tree = S.tree
  local vb = S.import("voxel_building")
  local vc = S.import("voxel_cells")
  local voxel_cable = S.import("voxel_cable")
  local vrf = S.import("voxel_relief_fixes")
  local xy, unxy = pyx.xy, pyx.unxy
  local NUM_PRIMARY = vb.NUM_PRIMARY

  -- ── the analysis arts, plain (py 540-575) ────────────────────────────
  function M.layout_art(lid)
    local a = M._ART[lid]
    if a == nil then
      local al = M.alias_of(lid)
      if al then a = M.AliasArt(lid, al) else a = vb.LayoutArt(lid) end
      a = voxel_cable.plain(a)
      M._ART[lid] = a
    end
    return a
  end

  function M.own_art(lid)
    local a = M._OWN_ART[lid]
    if a == nil then a = voxel_cable.plain(vb.LayoutArt(lid)); M._OWN_ART[lid] = a end
    return a
  end

  local TERRACE_LAYOUTS     -- ALIAS_LAYOUTS | ALIAS_TERRACES
  function M.terrace_art(lid)
    if M.is_cave(lid) then
      local a = M._TERRACE_ART[lid]
      if a == nil then a = M.CaveArt(lid); M._TERRACE_ART[lid] = a end
      return a
    end
    if not M.ALIAS_TERRACES[lid] then return M.layout_art(lid) end
    local a = M._TERRACE_ART[lid]
    if a == nil then
      local al = M.alias_of(lid, M.ALIAS_TERRACES)
      if al then a = M.AliasArt(lid, al) else a = vb.LayoutArt(lid) end
      a = voxel_cable.plain(a)
      M._TERRACE_ART[lid] = a
    end
    return a
  end

  function M.terrace_own_id(lid, m)
    if M.is_cave(lid) then
      local art = M.terrace_art(lid)
      art:get_cells()
      local b = art.back[m]
      if b ~= nil then return b end
      if m < NUM_PRIMARY and M.CAVE_WALLS[m] and not art.drawn[m] then
        local side
        if m == M.CAVE_BAND_W then side = M.CAVE_BAND_E elseif m == M.CAVE_BAND_E then side = M.CAVE_BAND_W end
        for _, g in ipairs({ side or false, M.CAVE_FACE, M.CAVE_BAND_W, M.CAVE_BAND_E }) do
          if g and art.back[g] ~= nil then return art.back[g] end
        end
      end
      return m
    end
    TERRACE_LAYOUTS = TERRACE_LAYOUTS or M._union(M.ALIAS_LAYOUTS, M.ALIAS_TERRACES)
    return M.own_id(lid, m, TERRACE_LAYOUTS)
  end

  -- ── caves read as the General's mountain (py 588-950) ────────────────
  M.CAVE_TILESETS = M._set_of({ "gTileset_Cave", "gTileset_MeteorFalls" })
  M.CAVE_BY_HAND = M._set_of({ "LAYOUT_METEOR_FALLS_1F_1R", "LAYOUT_RUSTURF_TUNNEL" })
  M.CAVE_TOP, M.CAVE_RIM, M.CAVE_FACE = 0x071, 0x06C, 0x07C
  M.CAVE_BAND_W, M.CAVE_BAND_E = 0x070, 0x072
  M.CAVE_STEPS = 0x0E8
  M.CAVE_LOOSE = 0x0DF
  M.CAVE_STAIRS = { gTileset_Cave = { [0x204] = true }, gTileset_MeteorFalls = { [0x202] = true } }
  M.BRIDGE_ELEVATION = 15
  M.CAVE_WALLS = M._set_of({ 0x07c, 0x0a9, 0x079, 0x091, 0x070, 0x072, 0x073, 0x075, 0x088, 0x08a,
                             0x06b, 0x06d, 0x080, 0x082, 0x083, 0x084, 0x068, 0x06a, 0x0a2, 0x0a4 })
  M.CAVE_DARK = 0.80
  M.CAVE_LUMPS = (os.getenv("VOXEL_CAVE_LUMPS") or "1") ~= "0"
  M.CAVE_REACH = tonumber(os.getenv("VOXEL_CAVE_REACH") or "8")
  local NOSTAIRS = {}

  local SECONDARY
  function M._secondary(lid)
    if SECONDARY == nil then
      SECONDARY = {}
      for _, e in ipairs(vb._layouts_json()) do
        if e.id ~= nil and SECONDARY[e.id] == nil then SECONDARY[e.id] = e.secondary_tileset or false end
      end
    end
    return SECONDARY[lid] or nil
  end

  local UNDERGROUND
  function M._underground()
    if UNDERGROUND == nil then
      local kinds = {}
      for _, name in ipairs(tree:listdir("data/maps")) do
        local m = vc.load_map(name)
        if m ~= nil then
          local lay = m.layout
          if lay == nil or lay == json.null then lay = "\0None" end
          local k = kinds[lay]
          if k == nil then k = {}; kinds[lay] = k end
          local t = m.map_type
          if t == nil or t == json.null then t = "\0None" end
          k[t] = true
        end
      end
      UNDERGROUND = {}
      for lay, k in pairs(kinds) do
        local only = k.MAP_TYPE_UNDERGROUND
        if only then
          for t in pairs(k) do if t ~= "MAP_TYPE_UNDERGROUND" then only = false; break end end
        end
        if only then UNDERGROUND[lay] = true end
      end
    end
    return UNDERGROUND
  end

  local IS_CAVE = {}
  function M.is_cave(lid)
    local v = IS_CAVE[lid]
    if v == nil then
      v = (not M.CAVE_BY_HAND[lid]) and M.CAVE_TILESETS[M._secondary(lid) or ""] == true
          and M._underground()[lid] == true
      IS_CAVE[lid] = v
    end
    return v
  end

  local function blocked(art, x, y)
    return band(rshift(art.blocks[y * art.w + x + 1], 10), 3) ~= 0
  end
  M._cave_blocked = blocked

  local function light(img)
    local rgb = img:convert("RGB")
    local s, n = 0, 0
    for j = 0, rgb.height - 1 do
      for i = 0, rgb.width - 1 do
        local r, g, b = rgb:get(i, j)
        if r ~= 0 or g ~= 0 or b ~= 0 then
          s = s + (0.299 * r + 0.587 * g + 0.114 * b)
          n = n + 1
        end
      end
    end
    if n == 0 then return 0.0 end
    return s / n
  end
  M._light = light

  local WATER_NAMES = { "MB_POND_WATER", "MB_INTERIOR_DEEP_WATER", "MB_DEEP_WATER",
                        "MB_WATERFALL", "MB_SOOTOPOLIS_DEEP_WATER", "MB_OCEAN_WATER" }
  function M._cave_floor(art)
    local beh = vc.behaviours()
    local water = {}
    for _, k in ipairs(WATER_NAMES) do if beh[k] ~= nil then water[beh[k]] = true end end
    local roles = M.open_roles(art.id)
    local count, order = {}, {}
    for y = 0, art.h - 1 do
      for x = 0, art.w - 1 do
        if not blocked(art, x, y) and not water[roles:behaviour(x, y)] then
          local m = art:own_metatile(x, y)
          if count[m] == nil then count[m] = 0; order[#order + 1] = m end
          count[m] = count[m] + 1
        end
      end
    end
    local m, best
    for _, k in ipairs(order) do
      if best == nil or count[k] > best then m, best = k, count[k] end
    end
    if m == nil then m = art:own_metatile(0, 0) end
    return light(vb.LayoutArt.cell_image(art, m))
  end

  local function cave_top(art, m, fl)
    return light(vb.LayoutArt.cell_image(art, m)) >= M.CAVE_DARK * fl
  end

  -- dark: {[xy] = true}; rock(x, y), holds(x, y) in-bounds tests
  function M._cave_loose(art, dark, rock, holds)
    local starts = {}
    for c in pairs(dark) do starts[#starts + 1] = c end
    table.sort(starts)          -- pyx.xy sorts as Python's (x, y)
    local loose, seen = {}, {}
    local w, h = art.w, art.h
    for _, start in ipairs(starts) do
      if not seen[start] then
        local patch, todo, hangs = {}, { start }, false
        seen[start] = true
        while #todo > 0 do
          local c = table.remove(todo)
          patch[#patch + 1] = c
          local x, y = unxy(c)
          for _, n in ipairs({ { x - 1, y }, { x + 1, y }, { x, y - 1 }, { x, y + 1 } }) do
            local nx, ny = n[1], n[2]
            local k = xy(nx, ny)
            if not (0 <= nx and nx < w and 0 <= ny and ny < h) then
              hangs = true
            elseif dark[k] then
              if not seen[k] then seen[k] = true; todo[#todo + 1] = k end
            elseif rock(nx, ny) or holds(nx, ny) then
              hangs = true
            end
          end
        end
        local x0, x1, y0, y1
        for _, c in ipairs(patch) do
          local x, y = unxy(c)
          if x0 == nil or x < x0 then x0 = x end
          if x1 == nil or x > x1 then x1 = x end
          if y0 == nil or y < y0 then y0 = y end
          if y1 == nil or y > y1 then y1 = y end
        end
        if not hangs and x1 - x0 < 3 and y1 - y0 < 3 then
          for _, c in ipairs(patch) do loose[c] = true end
        end
      end
    end
    return loose
  end

  function M._cave_long(dark, holds, x, y)
    local seen, todo = { [xy(x, y)] = true }, { { x, y } }
    local R = M.CAVE_REACH
    while #todo > 0 do
      local c = table.remove(todo)
      local i, j = c[1], c[2]
      for _, n in ipairs({ { i - 1, j }, { i + 1, j }, { i, j - 1 }, { i, j + 1 } }) do
        local nx, ny = n[1], n[2]
        if holds(nx, ny) then return true end
        local k = xy(nx, ny)
        if dark[k] and not seen[k] and math.abs(nx - x) < R and math.abs(ny - y) < R then
          seen[k] = true
          todo[#todo + 1] = n
        end
      end
    end
    return false
  end

  local function no_holds() return false end
  function M._cave_side(art, dark, x, y, dry, holds)
    holds = holds or no_holds
    local function run(dx, dy)
      local n, i, j = 0, x + dx, y + dy
      while dark[xy(i, j)] do n, i, j = n + 1, i + dx, j + dy end
      return n, i, j
    end
    local w, wx, wy = run(-1, 0)
    local e, ex, ey = run(1, 0)
    local n, nx, ny = run(0, -1)
    local s, sx, sy = run(0, 1)
    local hh, v = w + e + 1, n + s + 1
    local W, H = art.w, art.h
    local function walked(i, j)
      return 0 <= i and i < W and 0 <= j and j < H and not blocked(art, i, j)
    end
    local function lit(i, j)
      return 0 <= i and i < W and 0 <= j and j < H and not dark[xy(i, j)] and blocked(art, i, j)
    end
    if hh <= 2 and v <= 2 and ((walked(nx, ny) and dry(nx, ny)) or (lit(nx, ny) and lit(sx, sy)))
        and not (M.CAVE_LUMPS and M._cave_long(dark, holds, x, y)) then
      return M.CAVE_LOOSE
    end
    if v > hh then
      if walked(wx, wy) and not walked(ex, ey) then return M.CAVE_BAND_W end
      if walked(ex, ey) and not walked(wx, wy) then return M.CAVE_BAND_E end
    end
    return M.CAVE_FACE
  end

  local CaveArt = py.class("CaveArt", vb.LayoutArt)
  M.CaveArt = CaveArt

  function CaveArt:__init(layout_id)
    vb.LayoutArt.__init(self, layout_id)
    self.alias, self.colour = {}, {}
    self._cells = nil
  end

  function CaveArt:own_metatile(x, y)
    return vb.LayoutArt.metatile(self, x, y)
  end

  function CaveArt:_read()
    local W, H = self.w, self.h
    local fl = M._cave_floor(self)
    local roles = M.open_roles(self.id)
    local stairs = M.CAVE_STAIRS[self.secondary] or NOSTAIRS
    local function own(x, y) return self:own_metatile(x, y) >= NUM_PRIMARY end
    local role_memo = {}
    local function role(x, y)
      local k = xy(x, y)
      local r = role_memo[k]
      if r == nil then r = roles:role_at(x, y); role_memo[k] = r end
      return r
    end
    -- the floor walked, in one piece wherever it joins round a ledge
    local walk = {}
    for y = 0, H - 1 do
      for x = 0, W - 1 do
        local k = xy(x, y)
        if walk[k] == nil and not blocked(self, x, y) then
          local todo = { { x, y } }
          walk[k] = k
          while #todo > 0 do
            local c = table.remove(todo)
            local i, j = c[1], c[2]
            for _, n in ipairs({ { i - 1, j }, { i + 1, j }, { i, j - 1 }, { i, j + 1 } }) do
              local a, b = n[1], n[2]
              if 0 <= a and a < W and 0 <= b and b < H and walk[xy(a, b)] == nil and not blocked(self, a, b) then
                walk[xy(a, b)] = k
                todo[#todo + 1] = n
              end
            end
          end
        end
      end
    end
    local function curtain(x, y)
      if not (own(x, y) and role(x, y) == "ledge") then return false end
      local ends = {}
      for _, d in ipairs({ -1, 1 }) do
        local j = y + d
        while 0 <= j and j < H and own(x, j) and role(x, j) == "ledge" do j = j + d end
        ends[#ends + 1] = walk[xy(x, j)] or false
      end
      return ends[1] == false or ends[2] == false or ends[1] ~= ends[2]
    end
    local function dry(x, y) return role(x, y) ~= "water" end
    local function rock(x, y)
      if not (blocked(self, x, y) and own(x, y)) then return false end
      local r = role(x, y)
      return r ~= "ledge" and r ~= "water"
    end
    local dark = {}
    local tops = {}
    for y = 0, H - 1 do
      for x = 0, W - 1 do
        local m = self:own_metatile(x, y)
        if rock(x, y) and not stairs[m] then
          local t = tops[m]
          if t == nil then t = cave_top(self, m, fl); tops[m] = t end
          if not t then dark[xy(x, y)] = true end
        end
      end
    end
    local loose = M._cave_loose(self, dark, rock, function(x, y) return stairs[self:own_metatile(x, y)] == true end)
    local lipped = {}
    local function lip(x, y)
      local m = self:own_metatile(x, y)
      local v = lipped[m]
      if v == nil then
        local img = vb.LayoutArt.cell_image(self, m):convert("RGB")
        local rows = {}
        for j = 0, 15 do
          local s = 0
          for i = 0, 15 do
            local r, g, b = img:get(i, j)
            s = s + (0.299 * r + 0.587 * g + 0.114 * b)
          end
          rows[j + 1] = s / 16
        end
        local rest = 0
        for j = 5, 16 do rest = rest + rows[j] end
        v = rows[1] < 0.7 * fl and rest / 12 >= 0.85 * fl
        lipped[m] = v
      end
      return v
    end
    local lips = {}
    for y = 1, H - 1 do
      local x = 0
      while x < W do
        if not (lip(x, y) and role(x, y) ~= "water") then
          x = x + 1
        else
          local run = { x }
          while x + 1 < W and lip(x + 1, y) and role(x + 1, y) ~= "water" do
            x = x + 1
            run[#run + 1] = x
          end
          x = x + 1
          local function side(i)
            return dark[xy(i, y)] == true or (0 <= i and i < W and rock(i, y) and not lip(i, y))
          end
          if side(run[1] - 1) or side(run[#run] + 1) then
            local all = {}
            for _, i in ipairs(run) do all[#all + 1] = i end
            for _, i in ipairs({ run[1] - 1, run[#run] + 1 }) do
              if not dark[xy(i, y)] and side(i) then all[#all + 1] = i end
            end
            for _, i in ipairs(all) do
              if blocked(self, i, y - 1) and dry(i, y - 1) then lips[xy(i, y)] = true end
            end
          end
        end
      end
    end
    self._lips = lips
    local function holds(i, j)
      return 0 <= i and i < W and 0 <= j and j < H and stairs[self:own_metatile(i, j)] == true
    end
    local cells, order = {}, {}
    for y = 0, H - 1 do
      for x = 0, W - 1 do
        local m = self:own_metatile(x, y)
        local k = xy(x, y)
        local g
        if stairs[m] then
          g = M.CAVE_STEPS
        elseif curtain(x, y) then
          g = M.CAVE_FACE
        elseif not rock(x, y) then
          g = nil
        elseif loose[k] then
          g = M.CAVE_LOOSE
        elseif dark[k] then
          g = M._cave_side(self, dark, x, y, dry, holds)
        else
          local round = true
          for _, n in ipairs({ { x - 1, y }, { x + 1, y }, { x, y - 1 }, { x, y + 1 } }) do
            local i, j = n[1], n[2]
            if not (0 <= i and i < W and 0 <= j and j < H and not blocked(self, i, j) and dry(i, j)) then
              round = false
              break
            end
          end
          if round then
            g = M.CAVE_LOOSE
          elseif y > 0 and (not blocked(self, x, y - 1) or lips[k]) then
            g = M.CAVE_RIM
          else
            g = M.CAVE_TOP
          end
        end
        if g ~= nil then
          cells[k] = g
          order[#order + 1] = k
        end
      end
    end
    -- a tile is drawn as one side of the rock wherever it stands
    local BW, BE, FACE = M.CAVE_BAND_W, M.CAVE_BAND_E, M.CAVE_FACE
    local sides, side_order = {}, {}
    for _, k in ipairs(order) do
      local g = cells[k]
      if g == BW or g == BE or g == FACE then
        local m = self:own_metatile(unxy(k))
        local c = sides[m]
        if c == nil then c = { [BW] = 0, [BE] = 0, [FACE] = 0, n = 0 }; sides[m] = c; side_order[#side_order + 1] = m end
        c[g] = c[g] + 1
        c.n = c.n + 1
      end
    end
    for _, m in ipairs(side_order) do
      local seen = sides[m]
      local w, e = seen[BW], seen[BE]
      local bandg = w > e and BW or BE
      if math.max(w, e) >= 2 * math.min(w, e) + 2 and 4 * math.max(w, e) >= seen.n then
        for _, k in ipairs(order) do
          local g = cells[k]
          if (g == FACE or g == BW or g == BE) and dark[k] and self:own_metatile(unxy(k)) == m then
            cells[k] = bandg
          end
        end
      end
    end
    local used, used_order = {}, {}
    for _, k in ipairs(order) do
      local g = cells[k]
      local u = used[g]
      if u == nil then u = { count = {}, order = {} }; used[g] = u; used_order[#used_order + 1] = g end
      local m = self:own_metatile(unxy(k))
      if u.count[m] == nil then u.count[m] = 0; u.order[#u.order + 1] = m end
      u.count[m] = u.count[m] + 1
    end
    self._cells = cells
    self._cell_order = order
    local back = {}
    for _, g in ipairs(used_order) do
      local u = used[g]
      local best, bn
      for _, m in ipairs(u.order) do
        if bn == nil or u.count[m] > bn then best, bn = m, u.count[m] end
      end
      back[g] = best
    end
    self.back = back
    local drawn = {}
    for y = 0, H - 1 do
      for x = 0, W - 1 do drawn[self:own_metatile(x, y)] = true end
    end
    self.drawn = drawn
  end

  function CaveArt:get_cells()
    if self._cells == nil then self:_read() end
    return self._cells
  end

  function CaveArt:get_lips()
    self:get_cells()
    return self._lips
  end

  function CaveArt:metatile(x, y)
    local g = self:get_cells()[xy(x, y)]
    if g ~= nil then return g end
    return vb.LayoutArt.metatile(self, x, y)
  end

  -- ── map topology (py 1303-1341) ──────────────────────────────────────
  -- -> links (sorted array of {a, b, direction, offset}), alternates
  -- (plain table alt -> base, vc.alternate_layouts of the maps' layouts)
  function M.map_topology()
    local layout_of, found, outdoor, used = {}, {}, {}, {}
    for _, name in ipairs(tree:listdir("data/maps")) do
      local m = vc.load_map(name)
      if m ~= nil then
        local layout = m.layout
        if layout == json.null then layout = nil end
        local id = m.id
        if id ~= nil and id ~= json.null then layout_of[id] = layout or false end
        found[#found + 1] = m
        if layout ~= nil then
          used[layout] = true
          if layout ~= "" and vc.OUTDOOR_MAP_TYPES[m.map_type] then outdoor[layout] = true end
        end
      end
    end
    local alternates = vc.alternate_layouts(used)
    for alt, base in pairs(alternates) do
      if outdoor[base] then outdoor[alt] = true end
    end
    local links, have = {}, {}
    local function add(a, b, d, off)
      local k = a .. "|" .. b .. "|" .. d .. "|" .. off
      if not have[k] then
        have[k] = true
        links[#links + 1] = { a, b, d, off }
      end
    end
    local DIRS = { up = true, down = true, left = true, right = true }
    for _, m in ipairs(found) do
      local a = m.layout
      if a ~= nil and a ~= json.null and outdoor[a] then
        local conns = m.connections
        if conns == nil or conns == json.null then conns = {} end
        for _, c in ipairs(conns) do
          local b = layout_of[c.map]
          if b and outdoor[b] and b ~= a and DIRS[c.direction] then
            local off = c.offset
            if off == nil or off == json.null then off = 0 end
            add(a, b, c.direction, off)
          end
        end
      end
    end
    local alts = {}
    for alt, base in pairs(alternates) do alts[#alts + 1] = { alt, base } end
    table.sort(alts, function(p, q) return p[1] < q[1] end)
    for _, ab in ipairs(alts) do
      local alt, base = ab[1], ab[2]
      if outdoor[alt] then
        local snapshot = {}
        for i = 1, #links do snapshot[i] = links[i] end
        for _, l in ipairs(snapshot) do
          if l[1] == base then add(alt, l[2], l[3], l[4]) end
          if l[2] == base then add(l[1], alt, l[3], l[4]) end
        end
      end
    end
    return py.sorted(links), alternates
  end

  function M.map_links()
    return (M.map_topology())
  end

  -- ── the doors and cave mouths upright, the stairs as steps (py 4760-4990)
  M.UPRIGHT_TAG = "UPRT"
  M.UPRIGHT_DARK_FOOT = 64
  M.UPRIGHT_COLUMNS = 12
  M.STEP_TAG = "STEP"
  M.STEP_EDGE = 3
  M.STEP_UNIFORM = 20
  M.STEP_AGREE = 16
  M.STEP_GAP = 24
  M._STEP_MASKS = {}
  M._STEP_ROLES = {}

  local function tkey(lay, x, y) return lay * 65536 + y * 256 + x end
  local function untkey(k) return math.floor(k / 65536), k % 256, math.floor(k / 256) % 256 end
  M._tkey, M._untkey = tkey, untkey

  -- grid: Python's 25-point lattice, 1-based (grid[i + 1] is Python's grid[i])
  function M._falls_south(grid)
    local fall
    for i = 1, 5 do
      local f = grid[i] - grid[20 + i]
      if fall == nil then fall = f elseif f ~= fall then return 0 end
    end
    return fall > 0 and fall or 0
  end

  -- _BEHAVIOUR_NAMES = {v: k for k, v in vc.MB.items()}: the header's last
  -- name of each value (dict order = the header's)
  local BEHAVIOUR_NAMES
  local function behaviour_names()
    if BEHAVIOUR_NAMES == nil then
      BEHAVIOUR_NAMES = {}
      local text = tree:must("include/constants/metatile_behaviors.h")
      local body = text:sub(text:find("{", 1, true) + 1, text:find("}", 1, true) - 1)
      local value = 0
      for item in (body .. ","):gmatch("([^,]*),") do
        item = item:gsub("//[^\n]*", ""):match("^%s*(.-)%s*$")
        if item ~= "" then
          local name, rest = item:match("^([%w_]+)%s*(.*)$")
          local num = rest and rest:match("^=%s*([%w_]+)")
          if num then value = tonumber(num) or tonumber(num:gsub("^0[xX]", ""), 16) end
          BEHAVIOUR_NAMES[value] = name
          value = value + 1
        end
      end
    end
    return BEHAVIOUR_NAMES
  end

  function M._is_opening_door(roles, x, y)
    if roles:blocked(x, y) then return false end
    local name = behaviour_names()[roles:behaviour(x, y)] or ""
    return name:sub(-5) == "_DOOR" or name:sub(-14) == "_CAVE_ENTRANCE"
  end

  local function lum3(r, g, b) return 0.3 * r + 0.59 * g + 0.11 * b end

  function M._opening_continues(art, roles, x, y)
    local foot = art:cell_image(roles:metatile(x, y)):convert("RGB")
    local above = art:cell_image(roles:metatile(x, y - 1)):convert("RGB")
    local row = {}
    for c = 0, 15 do row[c + 1] = foot:getrgb(c, 0) end
    local inside = pyx.commonest_rgb(row)
    local cols = {}
    local r, g, b = math.floor(inside / 65536), math.floor(inside / 256) % 256, inside % 256
    if lum3(r, g, b) < M.UPRIGHT_DARK_FOOT then
      for c = 0, 15 do if row[c + 1] == inside then cols[#cols + 1] = c end end
    end
    if #cols < M.UPRIGHT_COLUMNS then return false end
    local first = above:getrgb(cols[1], 15)
    for _, c in ipairs(cols) do
      if above:getrgb(c, 15) ~= first then return false end
    end
    return true
  end

  local function layout_names()
    local names = {}
    for i, e in ipairs(vb._layouts_json()) do
      if e.id ~= nil and e.id ~= json.null and e.id ~= "" then names[i] = e.id end
    end
    return names
  end

  local function sorted_layout_indices(relief)
    local idx = {}
    for index in pairs(relief.layouts) do idx[#idx + 1] = index end
    table.sort(idx)
    return idx
  end

  -- relief: voxel_relief_fixes.parse; -> {[tkey(lay, x, y)] = true}
  function M.upright_cells(relief)
    local names = layout_names()
    local events = vc.MapEvents()
    local found = {}
    for _, index in ipairs(sorted_layout_indices(relief)) do
      local cells = relief.layouts[index].cells
      local lid = names[index]
      local warps = lid and events.warps[lid]
      if warps and next(warps) ~= nil then
        local ws = {}
        for k in pairs(warps) do
          local x, y = vc.unpk(k)
          ws[#ws + 1] = { x, y }
        end
        ws = py.sorted(ws)
        local roles
        for _, w in ipairs(ws) do
          local x, y = w[1], w[2]
          local grid = (x >= 0 and y >= 0 and x < 256 and y < 256) and cells[vrf.ck(x, y)] or nil
          if grid ~= nil and M._falls_south(grid) > 0 then
            if roles == nil then roles = M.open_roles(lid, false) end
            if M._is_opening_door(roles, x, y) then
              found[tkey(index, x, y)] = true
              local above = y >= 1 and cells[vrf.ck(x, y - 1)] or nil
              if above ~= nil and M._falls_south(above) > 0 then
                local meets = true
                for i = 1, 5 do if above[20 + i] ~= grid[i] then meets = false; break end end
                if meets and M._opening_continues(M.layout_art(lid), roles, x, y) then
                  found[tkey(index, x, y - 1)] = true
                end
              end
            end
          end
        end
      end
    end
    return found
  end

  function M.plain_face(grid)
    local fall = grid[1] - grid[21]
    if fall <= 0 then return 0 end
    local rows = {}
    for j = 0, 4 do rows[j + 1] = grid[5 * j + 1] end
    for j = 0, 4 do
      for i = 0, 4 do
        if grid[5 * j + i + 1] ~= rows[j + 1] then return 0 end
      end
    end
    for i = 1, 5 do if grid[i] - grid[20 + i] ~= fall then return 0 end end
    local d = rows[1] - rows[2]
    for j = 2, 4 do if rows[j] - rows[j + 1] ~= d then return 0 end end
    return fall
  end

  -- -> mask (0 when not clean), {spread, agree, gap} (unrounded)
  function M.riser_mask(img)
    local E = M.STEP_EDGE
    local lum, mean = {}, {}
    for r = 0, 15 do
      local row, s = {}, 0
      for c = E, 15 - E do
        local R, G, B = img:get(c, r)
        local v = 0.3 * R + 0.59 * G + 0.11 * B
        row[#row + 1] = v
        s = s + v
      end
      lum[r] = row
      mean[r] = s / #row
    end
    local spread
    for r = 0, 15 do
      local s = 0
      for _, v in ipairs(lum[r]) do s = s + (v - mean[r]) ^ 2 end
      local sd = (s / #lum[r]) ^ 0.5
      if spread == nil or sd > spread then spread = sd end
    end
    local agree
    for r = 0, 7 do
      local a = math.abs(mean[r] - mean[r + 8])
      if agree == nil or a > agree then agree = a end
    end
    local fold = {}
    for r = 0, 7 do fold[r] = (mean[r] + mean[r + 8]) / 2 end
    local start, best
    for s = 0, 7 do
      local t = 0 + fold[s % 8] + fold[(s + 1) % 8] + fold[(s + 2) % 8]
      if best == nil or t < best then start, best = s, t end
    end
    local riser = { [start % 8] = true, [(start + 1) % 8] = true, [(start + 2) % 8] = true }
    local tread_min, riser_max
    for r = 0, 7 do
      if riser[r] then
        if riser_max == nil or fold[r] > riser_max then riser_max = fold[r] end
      elseif tread_min == nil or fold[r] < tread_min then
        tread_min = fold[r]
      end
    end
    local gap = tread_min - riser_max
    local mask = 0
    for r in pairs(riser) do mask = mask + 2 ^ r + 2 ^ (r + 8) end
    local clean = spread <= M.STEP_UNIFORM and agree <= M.STEP_AGREE and gap >= M.STEP_GAP
    return clean and mask or 0, { spread, agree, gap }
  end

  -- -> {[tkey] = riser mask}
  function M.step_cells(relief, upright)
    local names = layout_names()
    local found = {}
    for _, index in ipairs(sorted_layout_indices(relief)) do
      local lid = names[index]
      local plain = {}
      for c, grid in pairs(relief.layouts[index].cells) do
        if M.plain_face(grid) ~= 0 then
          local x, y = vrf.unck(c)
          if not upright[tkey(index, x, y)] then plain[#plain + 1] = { x, y } end
        end
      end
      if lid ~= nil and #plain > 0 then
        local roles = M._STEP_ROLES[lid]
        if roles == nil then roles = M.open_roles(lid, false); M._STEP_ROLES[lid] = roles end
        local art
        for _, p in ipairs(plain) do
          local x, y = p[1], p[2]
          if roles:role_at(x, y) == "stair" then
            art = art or M.layout_art(lid)
            local m = roles:metatile(x, y)
            local key = tostring(art.primary) .. "|" .. tostring(art.secondary) .. "|" .. m .. "|" .. M.reading_key(art)
            local mk = M._STEP_MASKS[key]
            if mk == nil then
              mk = (M.riser_mask(art:cell_image(m):convert("RGB")))
              M._STEP_MASKS[key] = mk
            end
            if mk ~= 0 then found[tkey(index, x, y)] = mk end
          end
        end
      end
    end
    return found
  end

  local reliefbin = S.import("reliefbin")

  function M.tail_blob(blob)
    local start, e = reliefbin.tail_start(blob)
    local keep_end = start
    local tables = reliefbin.tail_tables(blob)
    for i = 1, tables.n do
      local tag = tables.keys[i]
      local t = tables.vals[tag]
      if tag ~= M.UPRIGHT_TAG and tag ~= M.STEP_TAG then keep_end = t[1] + #t[2] end
    end
    local relief = vrf.parse(blob)
    local upright = M.upright_cells(relief)
    local parts = {}
    local ups = {}
    for k in pairs(upright) do ups[#ups + 1] = k end
    table.sort(ups)
    if #ups > 0 then
      parts[#parts + 1] = M.UPRIGHT_TAG .. py.pack("<HH", #ups, 0)
      for _, k in ipairs(ups) do
        local lay, x, y = untkey(k)
        parts[#parts + 1] = py.pack("<HBB", lay, x, y)
      end
    end
    local steps = M.step_cells(relief, upright)
    local sk = {}
    for k in pairs(steps) do sk[#sk + 1] = k end
    table.sort(sk)
    if #sk > 0 then
      parts[#parts + 1] = M.STEP_TAG .. py.pack("<HH", #sk, 0)
      for _, k in ipairs(sk) do
        local lay, x, y = untkey(k)
        parts[#parts + 1] = py.pack("<HBBH", lay, x, y, steps[k])
      end
    end
    return blob:sub(1, keep_end) .. table.concat(parts) .. blob:sub(e + 1)
  end

  function M.apply_tail_tables(path, quiet)
    local out = M.tail_blob(tree:must(path))
    if not quiet and V.log then
      V.log("relief tail: %d upright, %d steps", (function()
        local n = 0; for _ in pairs(reliefbin.load_upright_blob(out)) do n = n + 1 end; return n end)(),
        reliefbin.load_steps_blob(out).n or 0)
    end
    tree:write(path, out)
  end
  M.apply_upright = M.apply_tail_tables
end
